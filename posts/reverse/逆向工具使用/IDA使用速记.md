# IDA

## ida.cfg配置(9.2)

```text
OPCODE_BYTES            = 6   // display this many instruction/data bytes:
                              //    0 = disable
                              //    N = up to N bytes on one line; go to next line to show remaining bytes
                              //   -N = up to N bytes on one line; truncate remaining bytes
                              // The 'default' configuration in the registry may
                              // override this value
INDENTION               = 0  // Indentation of instructions
                              // The 'default' configuration in the registry may
                              // override this value
COMMENTS_INDENTION      = 30  // Indentation of short comments
MAX_TAIL                = 16  // Tail depth (used to gather xref info)
MAX_XREF_LENGTH         = 80  // Right margin for cross-references
MAX_DATALINE_LENGTH     = 120  // Right margin for data directives (db,dw, etc)
SHOW_AUTOCOMMENTS       = NO  // Display comments for every instruction?
                              // Please   that there is another definition
                              // for IBM PC below
SHOW_BASIC_BLOCKS       = NO  // Generate an empty line at the end of a basic block
SHOW_BORDERS            = YES // Borders between data/code
SHOW_EMPTYLINES         = YES // Generate empty lines to make disassembly more readable
SHOW_LINEPREFIXES       = YES // Show line prefixes (like 1000:0000)
SHOW_SEGMENTS           = YES // Show segments in addresses
USE_SEGMENT_NAMES       = YES // Show segment names instead of numbers
SHOW_REPEATABLE_COMMENTS= YES // Show repeatable comments (disabling this increases IDA speed)
SHOW_SP                 = NO  // Show stack pointer at the start of lines
                              // The 'default' configuration in the registry may
                              // override this value
SHOW_SUSPICIOUS         = NO  // Show <void> marks (the red/orange color is bright enough)
SHOW_XREFS              = 15   // Show 2 cross-references (the rest is accessible by Ctrl-X)
SHOW_XREF_FUNC          = YES // Show function offsets in xrefs
SHOW_XREF_TYPES         = YES // Show xref type marks
SHOW_XREF_VALUES        = YES // If not, xrefs are displayed as "..."
SHOW_SEGXREFS           = YES // Show segment part of addresses in cross-references
SHOW_SOURCE_LINNUM      = NO  // Show source line numbers
SHOW_TRYBLOCKS          = YES // Show try block line information
SHOW_ASSUMES            = YES // Generate 'assume' directives
SHOW_ORIGINS            = YES // Generate 'org' directives
SHOW_REFCMTS            = 16  // Show some references to string literals or demangled names
                              // (the rest is accessible by Ctrl-J)

DEL_CODE_COMMENTS       = YES // Delete a comment attached to an instruction
                              // when the instruction is deleted
MAX_ITEM_LINES          = 25000 // Maximum number of lines for one item (one instruction or data)
```

## 配色

[zyantific/IDASkins: Advanced skinning plugin for IDA Pro](https://github.com/zyantific/IDASkins?tab=readme-ov-file)

## 快捷键

关闭掉的窗口可以在View中打开

;:注释汇编

/:注释伪代码

Alt+m:打上标签

Ctrl+m:跳转指定标签位置.

g:跳转

x:交叉引用

esc:往前翻 ctrl+enter:往后翻

n:重命名 

y:改类型

u:undefine

c:分析为code

p:创建函数

d:修改数据类型,db,dw,dd.在Option->data types中可以设置更多.

a:转化为字符串

Alt+a:修改字符串编码类型

*:数组编辑界面

m:修复枚举量

结构体,枚举量的建立可以用C文件,在ida导入即可,比手工建立方便.

菜单 [Search]->[Immediate Value]->“Find all”选上后搜索所有,搜索常数

菜单 [Search]->[Text]->“Find all”选上后搜索所有,搜索指令文本

菜单 [Search]->[Sequence of bytes] 搜索字节码

可以右键伪代码或者反编译代码可以让两个相关联，会有颜色显示，方便逆向

## 调试

F7 步进

F8 步过

F4 跳转到光标位置

Ctrl+F7 步出

F9 运行

Ctrl+F2 终止一个运行进程

F2 断点

SetIP(Ctrl + N): 强制代码从光标位置处开始执行

Debugger->Tracing->Instruction Tracing 跟踪记录地址,指令和寄存器

Debugger->Tracing->Function Tracing 跟踪call的调用.

API调试
方法1：IDA-View 窗口 -> G 键 -> 输入导出符号名
方法2：[Debugger] -> [Debugger Window] -> [Module List] -> 双击API所在的模块 -> 双击对应的函数
找到 API 函数所在的内存之后，直接用 F2 设置断点即可。

fork双进程调试法
将子进程的第一条指令 patch 为死循环
重新打开另外一个 IDA，附加子进程，恢复第一条指令，调试
这个技巧适用于所有无法直接启动调试，而只能附加的场景，比如 Android Native 某些极难调试的库。


## 脚本

[IDA Python 常用函数 | 4nsw3r's Blog](https://4nsw3r.top/2022/02/11/IDA%20Python%20%E5%B8%B8%E7%94%A8%E5%87%BD%E6%95%B0/)
[yanxxd/IDA](https://github.com/yanxxd/IDA/tree/master)
另外可以写条件断点

## 插件

主要讲讲要主动使用的，而且我经常忘记的
首先是我每次都会装但是没有用过一次的Lazyida，至少比Shift+e快啊，要记住。右键->dump
auto_emun 自动恢复Windows和Linux的API参数枚举名
bindiff 可以比较一些标准库恢复符号。
find-crypto ctrl+alt+f
[ScyllaHide Plugin For IDA9.0RC](https://bbs.kanxue.com/thread-284937.htm):Alt+x
然后是重头戏htring：
R可以直接把一个变量变成它等于的那个变量类型而不用转化
右键if-statement讲if和else上下转化
右键Collapse selection折叠
A可以构建数组字符串，并且支持运算解密
右键可以直接反ollvm混淆
T把offset转化为结构体指针
ctrl+n可以直接修改本函数名字