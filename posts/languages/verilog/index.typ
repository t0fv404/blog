# 写法提醒

不要在wire直接用三元运算符，因为wire和logic在这种情况下不同，一个是赋值，一个是电路，避免搞混

固定位数和不固定位数，可以采用位移和拼接的方式

时序逻辑要注意阻塞赋值和非堵塞赋值，一定要非阻塞`<=`

# 类型

## 整形

形式：[+/-]\[位宽]['[s|S]进制]值

注意：下划线分割不影响，无符号自动向高位填0，自动推导失败就退化成32位整形

下例：

```systemverilog
2'b11
8'hdf
1_300_023 // 32位有符号十进制数1300023
'd32      // 自动位宽 十进制数32
‘1        // 自动位宽 所有位的值都是1
```

## 常用类型

| 类别           | 类型                            | 用途          |
| -------------- | ------------------------------- | ------------- |
| 传统硬件类型   | `wire` `reg`                    | 兼容 Verilog  |
| 新推荐硬件类型 | `logic`                         | ✅ 强烈推荐    |
| 数值类型       | `bit` `byte` `int` `longint`    | 存数据        |
| 高级类型       | `struct` `enum` `union` `class` | 高级建模      |
| 容器类型       | 数组、队列、动态数组、关联数组  | testbench常用 |

四态就是有0，1，x（未知），z(断路)，下面的三个都是四态。

wire 相当于物理连线，只能由 assign 或模块端口驱动

reg 不一定是寄存器（名字骗人），可以在 always 块里赋值

logic 可以是触发器也可以是组合逻辑输出结果，看具体代码，可以用 always 和 assign 

变量也可以当成线网，wire 默认就是 wire logic

## 常量

常量 parameter用来完成模块参数化 localparam 模块内常量

# 数据对象定义

+ 压缩数组位宽 = [左索引：右索引]，字面意义的数组
+ 非压缩数组长度 =  [左索引：右索引]\[长度]，本质上就是大向量
+ 数据声明 = 类型[压缩数组位宽]标识符[非压缩数组长度]\[=初始值]

```systemverilog
logic [7:0] a;          // 8位向量
logic [0:7] a;          // 可左索引低位，不推荐
logic [7:0] b[8];       // 8非压缩数组 x 8位向量
logic [7:0][3:0] c;     // 32位向量
wire d = A[2];  		// 1位wire信号，连线到A的第2位
wire [3:0] e = A[3:0];  // 连线到低4位
```

# 复合结构

## 数组

数组可以像 C 语言数组位选择，可以向 python 一样切片，但是注意索引顺序

压缩数组和非压缩数组不能直接赋值，因为概念不一样

非压缩数组不能整体赋值，因为它们不是向量

## 枚举

 

## 结构体

# 运算符

算术左移和逻辑左移是一样的

拼接运算{A,B,...,C}，重复拼接{N{A}}

其他的自行搜索

# 系统函数



# 行为语句

## 赋值行为

assign 连续赋值，只用于组合逻辑，实时生效，意思就是连了一根线，右边一变直接传数值

always 过程赋值，带有时序逻辑

反正理解为时序和组合就行，这个概念比较迷

## 细分

行为语句中所有语块都是并行工作的，模拟真实电路

initial 上电时工作，可以用来赋值初始值

always_comb 描述组合逻辑电路，也会在上电（仿真开始）时工作。

always_ff @(posedge xxx, negedge xxx)  触发器电路，posedge上升沿，negedge下降沿

# 控制流

```systemverilog
// if-else
always_comb begin
	if xxx; else if xxx; else xxx;
end
// 如果 if 后面有多个语句要加上 begin...end

// case
always_comb begin
    unique case (key)
        xxxx: xxx;
        default: xxx;
    endcase
end

// for 需要注意，for在编译期就要确认，这里仍然是并行运算电路，不存在逐级运算
logic [9:0] key;
logic [3:0] bcd8421;
always_comb begin
    bcd8421 = 4'd15
    for (int i = 0; i < 10; ++i)
        if (key[i]) begin
            bcd8421 = i[3:0];
            break;
        end
	end
end
```

# 接口，模块和包

一般习惯在文件开头定义模块，在模块里写上端口

```systemverilog
module Encoder#(
    parameter bit [3:0] ERROR_CODE
)(
    input [9:0] key,
    output logic [3:0] bcd8421
);
    xxxx
endmodule
```

在顶层实例化

```systemverilog
module Top (
    xxx
)
    Encoder u_Encoder (.*); // 省略名字，综合器会连接相同信号
    Encoder u_Encoder1 (
        .key	(key),
        .bcd8421() // 如果不需要可以留空
    );
    Encoder #(.ERROR_CODE(4'hE))
```

