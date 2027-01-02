python逆向越来越多，得记一下笔记。原本只是想贴文章链接的，想了想有可能要遇到不出网的情况下，稍微记录一些东西

## 链接
https://xz.aliyun.com/news/12245
https://www.52pojie.cn/thread-2066492-1-1.html
https://www.cnblogs.com/msjs/p/18889561

https://github.com/zrax/pycdc
https://github.com/syssec-utd/pylingual
https://github.com/extremecoders-re/pyinstxtractor

## 文件类型
-   **py:** python 脚本文件（source code）
-   **pyc:** 脚本文件编译得到的字节码, 二进制文件，python文件经过编译器编译之后的文件。可以提高文件加载速度。(py的汇编)
-   **pyo:** 脚本文件开启优化编译选项（-O）编译得到的字节码,二进制文件，优化编译后的文件。可以通过python -O file.py生成。
-   **pyd:** 基本的Windows DLL文件，python的动态链接库。本质上是python文件翻译成c，然后编译成库。

## pyc magic
从pycdc项目抄过来的：
```c
enum PycMagic {
    MAGIC_1_0 = 0x00999902,
    MAGIC_1_1 = 0x00999903, /* Also covers 1.2 */
    MAGIC_1_3 = 0x0A0D2E89,
    MAGIC_1_4 = 0x0A0D1704,
    MAGIC_1_5 = 0x0A0D4E99,
    MAGIC_1_6 = 0x0A0DC4FC,

    MAGIC_2_0 = 0x0A0DC687,
    MAGIC_2_1 = 0x0A0DEB2A,
    MAGIC_2_2 = 0x0A0DED2D,
    MAGIC_2_3 = 0x0A0DF23B,
    MAGIC_2_4 = 0x0A0DF26D,
    MAGIC_2_5 = 0x0A0DF2B3,
    MAGIC_2_6 = 0x0A0DF2D1,
    MAGIC_2_7 = 0x0A0DF303,

    MAGIC_3_0 = 0x0A0D0C3A,
    MAGIC_3_1 = 0x0A0D0C4E,
    MAGIC_3_2 = 0x0A0D0C6C,
    MAGIC_3_3 = 0x0A0D0C9E,
    MAGIC_3_4 = 0x0A0D0CEE,
    MAGIC_3_5 = 0x0A0D0D16,
    MAGIC_3_5_3 = 0x0A0D0D17,
    MAGIC_3_6 = 0x0A0D0D33,
    MAGIC_3_7 = 0x0A0D0D42,
    MAGIC_3_8 = 0x0A0D0D55,
    MAGIC_3_9 = 0x0A0D0D61,
    MAGIC_3_10 = 0x0A0D0D6F,
    MAGIC_3_11 = 0x0A0D0DA7,
    MAGIC_3_12 = 0x0A0D0DCB,
    MAGIC_3_13 = 0x0A0D0DF3,

    INVALID = 0,
};
```

## python字节码
要讲一下机制，python虚拟机是一个栈机制的，通过上图可以看出它是有三个区域：co_consts（常量表），co_names（名称表），本地变量表和字节码指令流。然后我们看字节码总是后面总是会有数字，比如LOAD，这个就是这些表的序号。

用一些例子说明如何运转：
```python
LOAD_CONST 0: 0 #把常量池中的 0 放到栈顶。
STORE_NAME 7: j #将栈顶的值存入名称表索引 7 的名字，也就是j，等效于j=0

LOAD_NAME 5: range
LOAD_CONST 6: 256
CALL_FUNCTION 1 #从栈顶pop1个参数，pop并call函数，最后push函数对象。

GET_ITER
FOR_ITER 62 (to 128) 
#把栈顶对象转成迭代器 (GET_ITER)并进入循环，每次循环回到 FOR_ITER 检查是否有下一个元素，如果没有，跳转到行 128（循环结束）。
```

表格：
| 分类 | 指令 | 作用 | 示例/说明 |
|------|------|------|-----------|
| **常量与变量操作** | LOAD_CONST | 将常量压入栈顶 | `x = 10` 加载 `10` |
| | LOAD_FAST | 加载局部变量到栈顶 | 在函数内部访问局部变量 |
| | STORE_FAST | 将栈顶保存为局部变量 | `a = 5` |
| | LOAD_NAME | 从当前作用域加载名称 | 模块级变量、函数 |
| | STORE_NAME | 保存值到当前作用域 | `y = 20` |
| | LOAD_GLOBAL | 从全局或内建加载变量 | `print()` |
| | STORE_GLOBAL | 将值保存为全局变量 | 操作模块级全局变量 |
| | DELETE_NAME | 删除一个名称 | `del x` |
| | DELETE_FAST | 删除局部变量 | `del x` 在函数内 |
| | LOAD_DEREF | 加载闭包变量 | 内层函数访问外层变量 |
| | STORE_DEREF | 储存闭包变量 | 修改外层闭包变量 |

| **算术与逻辑操作** | BINARY_ADD | 加法 | `a + b` |
| | BINARY_SUBTRACT | 减法 | `a - b` |
| | BINARY_MULTIPLY | 乘法 | `a * b` |
| | BINARY_TRUE_DIVIDE | 真除法 | `/` |
| | BINARY_FLOOR_DIVIDE | 地板除 | `//` |
| | BINARY_MODULO | 取模 | `%` |
| | BINARY_LSHIFT | 左位移 | `a << b` |
| | BINARY_RSHIFT | 右位移 | `a >> b` |
| | BINARY_AND | 位与 | `a & b` |
| | BINARY_OR | 位或 | `a | b` |
| | BINARY_XOR | 按位异或 | `a ^ b` |
| | BINARY_POWER | 幂运算 | `a ** b` |
| | UNARY_NEGATIVE | 取负 | `-x` |
| | UNARY_POSITIVE | 正号 | `+x` |
| | UNARY_INVERT | 按位取反 | `~x` |
| | UNARY_NOT | 布尔取反 | `not x` |
| | INPLACE_ADD | 原地加法 | `a += b` |
| | INPLACE_SUBTRACT | 原地减法 | `a -= b` |
| | INPLACE_MULTIPLY | 原地乘法 | `a *= b` |
| | INPLACE_TRUE_DIVIDE | 原地除法 | `a /= b` |
| | COMPARE_OP | 比较操作 | `<, >, ==, !=, in, is` |

| **控制流与跳转** | POP_JUMP_IF_FALSE | 若栈顶为假则跳转 | `if not condition:` |
| | POP_JUMP_IF_TRUE | 若栈顶为真则跳转 | `if condition:` |
| | JUMP_FORWARD | 无条件向前跳 | 用于循环 |
| | JUMP_ABSOLUTE | 无条件绝对跳转 | 跳到指定偏移 |
| | JUMP_IF_NOT_EXC_MATCH | 异常匹配失败跳转 | `except ValueError:` |
| | RETURN_VALUE | 返回栈顶值 | `return x` |
| | BREAK_LOOP | 循环中断 | `break` |
| | CONTINUE_LOOP | 循环继续下一次 | `continue` |
| | RAISE_VARARGS | 抛出异常 | `raise` |

| **函数与调用** | CALL_FUNCTION | 调用函数 | `f(a, b)` |
| | CALL_METHOD | 调用对象方法 | `obj.method(x)` |
| | CALL_FUNCTION_KW | 调用带关键字参数函数 | `f(a=1, b=2)` |
| | CALL_FUNCTION_EX | 调用星号参数函数 | `f(*args, **kwargs)` |
| | MAKE_FUNCTION | 创建函数对象 | `def f(): ...` |
| | LOAD_CLOSURE | 加载闭包变量 | lambda 内嵌函数 |
| | LOAD_METHOD | 加载方法（Py3.7+） | 优化调用 `obj.m()` |

| **栈操作指令** | POP_TOP | 弹出栈顶丢弃 | 语句结束抛弃结果 |
| | DUP_TOP | 复制栈顶元素 | |
| | DUP_TOP_TWO | 复制栈顶两项 | |
| | ROT_TWO | 旋转栈顶两个值 | (a, b) → (b, a) |
| | ROT_THREE | 旋转栈顶三个值 | (a, b, c) → (c, a, b) |
| | ROT_FOUR | 旋转栈顶四个值 | |

| **对象、容器与属性** | BUILD_LIST | 构建列表 | `[1,2,3]` |
| | BUILD_TUPLE | 构建元组 | `(1,2)` |
| | BUILD_SET | 构建集合 | `{1,2}` |
| | BUILD_MAP | 构建字典 | `{'a':1}` |
| | LIST_APPEND | 添加列表元素 | 列表生成式内部 |
| | SET_ADD | 添加集合元素 | |
| | STORE_SUBSCR | 存储下标 | `a[b] = c` |
| | BINARY_SUBSCR | 获取下标 | `a[b]` |
| | DELETE_SUBSCR | 删除下标 | `del a[b]` |
| | LOAD_ATTR | 加载属性 | `obj.x` |
| | STORE_ATTR | 存储属性 | `obj.x = v` |
| | DELETE_ATTR | 删除属性 | `del obj.x` |
| | LOAD_SLICE | 加载切片 | `a[1:3]` （旧） |
| | STORE_SLICE | 存储切片 | `a[1:3]=b` （旧） |

| **循环与迭代** | GET_ITER | 获取迭代器 | `for x in y:` |
| | FOR_ITER | 迭代取值 | 循环体 |
| | BUILD_SLICE | 创建切片对象 | `a[1:10]` |
| | UNPACK_SEQUENCE | 解包 | `a,b = seq` |
| | UNPACK_EX | 带星号解包 | `a,*b,c = seq` |

| **模块导入** | IMPORT_NAME | 导入模块 | `import os` |
| | IMPORT_FROM | 从模块导入 | `from os import path` |

| **异常与上下文** | SETUP_FINALLY | 设置 finally 块 | `try...finally` |
| | SETUP_EXCEPT | 设置 except 块 | `try...except` |
| | POP_EXCEPT | 弹出异常处理 | |
| | END_FINALLY | 结束 finally | |
| | WITH_CLEANUP_START | 上下文管理开始 | `with ...` |
| | WITH_CLEANUP_FINISH | 上下文管理结束 | |

| **其他杂项指令** | LOAD_BUILD_CLASS | 创建类对象 | `class A:` |
| | STORE_ANNOTATION | 存储类型注解 | `x: int = 5` |
| | FORMAT_VALUE | 字符串格式化 | f-string 内部 |
| | BUILD_STRING | 构造字符串 | 拼接多个片段 |
| | LOAD_ASSERTION_ERROR | 加载断言异常 | `assert` |
| | POP_BLOCK | 弹出代码块 | 控制块结束 |
| | SETUP_LOOP | 设置循环块 | `for`、`while` |
| | YIELD_VALUE | 生成器产出值 | `yield x` |
| | YIELD_FROM | 从子生成器产出 | `yield from` |
| | BEFORE_ASYNC_WITH | 异步上下文准备 | `async with` |
| | GET_AWAITABLE | 获取可等待对象 | `await x` |
| | GET_AITER / GET_ANEXT | 异步迭代 | `async for` |

## pyc加密
从ISCC那里知道的，非常无趣的东西。
使用Pylnstaller（版本在V6之前）可以使用pyinstaller --key==xxxxxx xx.pyc来给生成的pyc加密，如果用pyinstxtractor解包，生成的PYZ-00.pyz_extracted文件夹里所有的pyc文件后面会加上.encrypted后缀。

如果在最新版本使用会提示：

```plaintext
> pyinstaller --key==mansu main.spec

Bytecode encryption was removed in PyInstaller v6.0. Please remove your --key=xxx argument. 
For the rationale and alternatives see https://github.com/pyinstaller/pyinstaller/pull/6999
```

使用pyinstxtractor解包后，主文件夹里会有一个名为pyimod00_crypto_key.pyc的文件，反编译一下，里面的内容就是密钥。

然后将这个脚本放在主文件下，打开cmd运行,之前那些被加密pyc文件就能正常反编译了
这个脚本只需要修改密钥和python版本两处即可
```python
import zlib
import sys
from pathlib import Path
import tinyaes  # 适用于 PyInstaller≥4.0 的 AES-CTR 模式

# 配置参数
CRYPT_BLOCK_SIZE = 16
KEY = b'key.pyc中的内容'  # 替换为实际密钥（字节类型）
PYTHON_VERSION = "打包用的python版本"  # 根据生成pyc的Python版本修改
MAGIC_HEADERS = {
    "3.8": b"\x55\x0d\x0d\x0a\0\0\0\0\0\0\0\0\0\0\0\0",
    "3.9": b"\x61\x0d\x0d\x0a\0\0\0\0\0\0\0\0\0\0\0\0",
    "3.10": b"\x6f\x0d\x0d\x0a\0\0\0\0\0\0\0\0\0\0\0\0"
}

def decrypt_pyc_encrypted(key, input_path, magic_header):
    """解密单个.pyc.encrypted文件并修复头部"""
    try:
        with open(input_path, 'rb') as f:
            iv = f.read(CRYPT_BLOCK_SIZE)  # 读取初始化向量
            cipher = tinyaes.AES(key, iv)
            encrypted_data = f.read()  # 读取加密数据
            decrypted_data = cipher.CTR_xcrypt_buffer(encrypted_data)  # AES-CTR解密

            # 处理可能的zlib压缩
            try:
                plaintext = zlib.decompress(decrypted_data)
            except zlib.error:
                plaintext = decrypted_data  # 未压缩时直接使用

            # 生成标准pyc文件
            output_path = input_path.with_suffix('')
            with open(output_path, 'wb') as out_file:
                out_file.write(magic_header)  # 写入对应版本的Magic头部
                out_file.write(plaintext)


            print(f"[+] 解密成功: {output_path}")
            return True
    except Exception as e:
        print(f"[-] 解密失败 {input_path}: {str(e)}")
        return False

def main():
    # 检查Magic头部配置
    if PYTHON_VERSION not in MAGIC_HEADERS:
        versions = ", ".join(MAGIC_HEADERS.keys())
        print(f"[-] 不支持的Python版本，可选版本: {versions}")
        sys.exit(1)
    magic_header = MAGIC_HEADERS[PYTHON_VERSION]

    # 遍历解包目录
    base_dir = Path("PYZ-00.pyz_extracted")
    if not base_dir.exists():
        print(f"[-] 目录不存在: {base_dir}")
        sys.exit(1)

    # 递归处理所有加密文件
    encrypted_files = list(base_dir.rglob("*.pyc.encrypted"))
    if not encrypted_files:
        print("[-] 未找到.pyc.encrypted文件")
        sys.exit(1)

    for file in encrypted_files:
        decrypt_pyc_encrypted(KEY, file, magic_header)

if __name__ == "__main__":
    main()
```

## pyd

