# 控制流混淆

控制流混淆有很多，目前的主要是OLLVM，所以我主要讲的是OLLVM（实际上OLLVM本身也可以涵盖所有控制流混淆，至少我感觉是这样的）。这里的解决方法类似技术应该也可以使用，因为我打算尽可能广泛。
那OLLVM是什么呢？是逆向的两座大山。
主要有以下几种搞法：fla（控制流平坦化），bcf（虚假控制流），sub（指令替换），split（基本块分割）。

## fla

平坦化基本特征：
![img](./assets/6bde431eaee5463ca33f3229073905ef.png)

1. 函数的开始地址为序言的地址
2. 序言的后继为主分发器
3. 后继为主分发器的块为预处理器
4. 后继为预处理器的块为真实块
5. 无后继的块为 retn 块
6. 剩下的为无用块

掌握了组件定义，识别它们就跟给小动物分类一样简单，抓住关键特征即可：

序言块：函数的第一个块，无可争议的 Entry。
返回块：没有后继（Successors）的块，执行到这就结束了。
预分发块：拥有**最多前驱（Predecessors）**的块，因为几乎所有真实块都指向它。
主分发块：通常是预分发块的唯一后继，负责做 switch 跳转。
真实块：所有指向预分发块的那些前驱块。
虚假块：剩下的都是。

一句话总结：以“预分发块”为突破口，先抓大佬（分发器），再揪小弟（真实块），剩下的杂鱼（虚假块）直接忽略。

我们实际上就是做3件事，第一件找到所有真实块，第二件找到真实块关系，第三件连在一起。

目前已经有些脚本和工具了，D810，deflat脚本，卡巴斯基的hstring插件。

其实重点就是第二步，这个不可能去手工分析，用简单的idapython脚本也难搞，目前有三个方式，第一个靠编译器优化，第二个靠frida或者unicorn这些工具执行，但是实践下来首先环境问题很痛苦，另外效果也一般。目前最好的就是符号执行的angr，非要说问题就是路径爆炸。

参考代码：
```python
import angr
import logging
 
logging.getLogger('angr').setLevel('ERROR')
 
elf_path = "path/to/your/binary"
fun_addr = 0x401000  # 混淆函数的起始地址
dispatcher_addr = 0x401080 # dispatcher 的地址
 
proj = angr.Project(elf_path, load_options={'auto_load_libs': False})
state = proj.factory.entry_state(addr=fun_addr)
simgr = proj.factory.simulation_manager(state)
 
print(f"[*] 开始探索函数 0x{fun_addr:x}...")
# 让 angr 跑到 dispatcher 的位置
simgr.explore(find=dispatcher_addr)
 
if not simgr.found:
    print(f"[!] 没能跑到 dispatcher at 0x{dispatcher_addr:x}，检查下地址？")
else:
    found_state = simgr.found[0]
    print(f"[*] 成功抵达 dispatcher！当前状态：{found_state}")
 
    # 从 dispatcher 开始，继续单步执行，直到发生分支
    successors = found_state.step()
     
    # 再次步进，穿过复杂的计算，直到 br 指令
    while len(successors.successors) == 1:
        successors = successors.successors[0].step()
 
    if len(successors.successors) > 1:
        print("
[+] 抓到你了！发现分支：")
        for i, succ_state in enumerate(successors.successors):
            branch_target = succ_state.addr
            # 我们可以让 angr 帮我们求解出触发这个分支的条件
            condition = succ_state.solver.constraints
            print(f"    - 分支 {i+1}: 跳转到 -> 0x{branch_target:x}")
            # print(f"      触发条件: {condition}") # 如果需要，可以打印具体约束
             
        print("
[*] 搞定！这两个地址就是你要找的真实块。现在可以去写patch脚本了。")
    else:
        print("[!] 奇怪，dispatcher 之后没有发现分支，可能混淆逻辑更复杂。")
```


## bcf

虚假控制流，就是不可达块和不透明谓语（为啥叫这个名字），也就是判断永远跳不过去。

## sub

正常做，感觉除了动调后patch没有办法。但是下面参考的文章中给了个方法：代码IR化 + 优化器。
 二进制指令 -> VEX IR / LLVM IR -> 运行一系列优化Pass（如常量折叠、代数化简） -> 优化后的IR -> 反编译回C代码
angr本身就干了第一步，它把机器码转成了VEX IR。我们可以写脚本遍历VEX IR，做一些模式匹配和替换。更高级的玩法是使用rev.ng或mcsema这类工具，它们能把二进制完整地翻译成LLVM IR，然后你就可以用法力无边的LLVM优化Pass去处理了。

## split

这里核心问题就是，将地址的计算放在过程中，基于此间接跳转，进而把各个块拆开，就很丑很恶心。
可以使用frida stalker、unidbg、angr等框架批量提取出对应的寄存器的值，最后把这些值使用idapython统一去patch修复

参考代码：
```python
def symbolic_execution(project, Br_addr, start_addr, hook_addrs=None, modify_value=None, inspect=False):
 
    def retn_procedure(state):
        """hook 用：遇到 call/bl 直接‘ret’，防止路径跑飞到库/外部"""
        ip = state.solver.eval(state.regs.ip)
        project.unhook(ip)
        return
 
    def statement_inspect(state):
        expressions = list(
            state.scratch.irsb.statements[state.inspect.statement].expressions)
        if len(expressions) != 0 and isinstance(expressions[0], pyvex.expr.ITE):
            state.scratch.temps[expressions[0].cond.tmp] = modify_value
            state.inspect._breakpoints['statement'] = []
 
 
    if hook_addrs is not None:
        skip_length = 4      # ARM/ARM64 指令 4 字节
 
 
        for hook_addr in hook_addrs:
            project.hook(hook_addr, retn_procedure, length=skip_length)
 
 
    state = project.factory.blank_state(addr=start_addr, remove_options={
                                        angr.sim_options.LAZY_SOLVES})
    if inspect:
        state.inspect.b(
            'statement', when=angr.state_plugins.inspect.BP_BEFORE, action=statement_inspect)
    sm = project.factory.simulation_manager(state)
 
    sm.explore(find=Br_addr)
 
    if len(sm.found) > 0:
        found = sm.found[0]
        return found.solver.eval(found.regs.x8)
 
    return None  # 未命中
```

# 做题思路
如果打算去平坦化，那就找上面方式去平坦化，把无用指令nop，交给ai简化，获得核心逻辑。
或者直接采取动调了解控制流。
或者hook和模拟执行获取变化和返回值，特别是那种块被拆开就适合做。

# 参考
https://bbs.kanxue.com/thread-288667.htm 这篇最好，通俗易懂，扩展刚好。
https://www.52pojie.cn/thread-1484714-1-1.html
https://bbs.kanxue.com/thread-287262.htm
https://bbs.kanxue.com/thread-286151.htm
https://bbs.kanxue.com/thread-286549.htm
https://1ens.github.io/2024/12/04/OLLVM%E5%8F%8D%E6%B7%B7%E6%B7%86/
https://1ens.github.io/2024/11/30/OLLVM/
https://1ens.github.io/2024/12/08/%E7%AC%A6%E5%8F%B7%E6%89%A7%E8%A1%8C%E4%B8%8Eangr/