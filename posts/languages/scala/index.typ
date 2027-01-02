#import "@preview/tablem:0.3.0": *
#import "/src/typst/site.typ": template
#show: template.with(
  title: "Scala",
  description: "Scala 个人语法笔记。",
  date: datetime(year: 2026, month: 8, day: 14),
  modified: datetime(year: 2027, month: 1, day: 2),
  category: "language",
  lang: "zh",
)

= Scala

安装：https://docs.scala-lang.org/getting-started/install-scala.html\
文档：https://scala-lang.org/\
风格：https://docs.scala-lang.org/style/index.html\
工具包：https://docs.scala-lang.org/toolkit/introduction.html\
本文主要资料来源为：《Programming in Scala, 5th ed》\

下文按“基础规范与包机制 → 类型与集合 → 函数与控制流 → 模式匹配 → 类与特质 → 泛型与上下文机制 → 扩展方法与枚举 → 断言、异常与测试”的顺序展开。

== 语法糖

一些速记的语法糖：
- 如果函数是一个接受单个参数的语句，那就不用给出参数名和参数。例如 `args.foreach(println)`，另外 `foreach` 内部可以直接使用 `case`
- 如果一个方法只接收一个参数，则在调用它的时候，可以不使用英文句点或圆括号，例如 `1.+(2)`
- 无论是函数还是对象，Scala 都允许你在使用的时候直接定义一个，属于匿名。

== 编写规范
=== 语言风格

命名规范：
- 包命名应该遵守 java 命名规范
- 常量应该用大驼峰，变量和值应该用小驼峰。这里的常量不是指 `val`，而是指类似 `object` 的成员这种
- `object`，`class`，`trait` 应该大驼峰
- 方法和函数应该用小驼峰
- 方法带有括号代表改方法有副作用，即使没有参数
- `@volatile` 这种修饰应该用小驼峰

=== 代码结构

Scala3 允许圆括号控制流结构，花括号代码块，分号断句，基本像 C 一样的情况；也允许 Python 一样的缩进语法，可以混用。

=== 注意事项

- Scala 所有运算符本质上都是方法
- Scala 在每一个 Scala 源码文件中都隐式地引入了 java.lang 和 scala 包，不用申明
- Scala 不可变变量赋值，如果不是值语义的话，都是引用

=== 语言要求

要运行一个 Scala 程序，必须提供一个独立对象的名称，而这个独立对象需要包含一个main方法。

该方法接收一个 `Array[String]` 作为参数，结果类型为 `Unit` 。任何带有满足正确签名的 main 方法的独立对象都能被用作应用程序的入口。

它也可以写脚本，只需要你写一个函数即可，例如：`@main def main() = println("hello,world!")`

== 包
=== 包声明与可见性

```scala
package 123.123 // 在文件顶部声明package子句，意思就是把文件放在指定包
package 123.123: // 或者当成命名空间一样使用
  class xxx
```

不嵌套时，包之间不会自动互相可见。

嵌套包允许：
- 同一个包内的名称可直接使用。
- 内层包可用简单名称访问外层包的成员（仅在使用嵌套语法时有效）。
- 顶层包不会因名称遮挡而无法访问，可以用 `_root_` 访问。

=== 包成员与包对象

包可存放对象：
- 一个包下不仅可放类/特质/对象，还可以放任意定义（如函数、类型别名）。
- 包对象可以包含包级别的函数及值。
- 能在整个包内被引入使用。

普通包可以直接容纳类、特质、对象以及包级别的函数和类型别名；如果需要给包本身挂载带状态的成员或方法，则使用包对象（`package object`）。

=== 导入

引入规则：
- import 可以放在任意地方（局部或全局）。
- 可以引入包，也可以引入对象（包括普通对象）的成员。
- 支持选择性引入：
  - 只引入指定成员
  - 用 `as` 重命名成员
  - 用 `as \_` 隐藏成员
  - 用 `*` 引入所有成员（最后位置）
- 引入选择器支持任意组合：选、重命名、隐藏、通配。
- 引入包名本身也是允许的（引入嵌套包以缩短路径）。

=== 导出

与 `import` 把外部名称引入当前作用域不同，`export` 用于把其他对象或组合进来的成员“转发”暴露为当前类的成员，从而让组合获得类似继承的使用体验。

让组合像继承一样方便，通过自动生成“转调方法”：
- `export 对象.*` 会把该对象的方法以“同名方法”形式导出到当前类。
- 导出会生成 final 重载方法（export alias）。
- 导出支持所有 import 的选择器语法：
  - 指定导出
  - 重命名
  - 排除（as \_）
  - 通配
- 可用于隐藏某些方法，也可用于只暴露部分方法。

== 类型
=== 基本类型

类型后置，支持隐式转化，类型来自 java.lang。

可以直接同一个初始值可以赋给多个变量。

#tablem[
| 类型      | 位数          | 说明                       | Java 对应 |
| :-------: | :-----------: | :------------------------: | :-------: |
| `Byte`    | 8-bit         | 有符号整数                 | `byte`    |
| `Short`   | 16-bit        | 有符号整数                 | `short`   |
| `Int`     | 32-bit        | 整数（默认整数类型）       | `int`     |
| `Long`    | 64-bit        | 长整数                     | `long`    |
| `Float`   | 32-bit        | 单精度浮点                 | `float`   |
| `Double`  | 64-bit        | 双精度浮点（默认小数类型） | `double`  |
| `Char`    | 16-bit        | Unicode 字符               | `char`    |
| `Boolean` | 1-bit（逻辑） | true / false               | `boolean` |
| `Unit`    | -             | 类似 Java void             | 无        |
]

=== 类型层级

Scala 的类型系统统一在 `Any` 之下，值类型与引用类型分别收敛到 `AnyVal` 和 `AnyRef`：
- *Any* 是所有类型的根类，提供通用方法（==、!=、equals、hashCode、toString）。
- *AnyVal*：所有值类型（Int、Double、Boolean 等）及用户定义的值类。
- *AnyRef*：所有引用类型的基类（在 JVM 上等同于 java.lang.Object）。
- *Null*：所有引用类型的子类型（null 的类型），不能赋给值类型。
- *Nothing*：所有类型的子类型，但没有值，用于表示不会正常返回的表达式（如 error）。
- 值类之间没有继承关系，且用隐式转换提供更多功能（如 Int → RichInt）。
- 可以定义自己的值类型（继承 AnyVal，只有一个 val 参数）。

=== 类型组合

交集：
- A & B 表示对象同时是 A 和 B 的实例。
- 对交集类型可以访问两个类型的所有成员。

交集类型 `A & B` 常见于要求一个对象同时具备多种能力（例如同时继承两个特质）的场景。

并集：
- A | B 表示对象可能是 A 或 B 类型。
- 只能访问它们的共同父类型成员，额外成员要通过模式匹配访问。
- 并集类型与交集类型让 Scala 类型系统满足数学上的“格”结构。

使用并集类型时，由于事先不知道运行时是 `A` 还是 `B`，非共有成员需要结合后文的模式匹配来安全访问。

`transparent` 用于修饰只作为混入能力、不希望干扰编译器类型推断的特质：
- 用于“混入行为用的特质”，不希望它们出现在推断类型中。
- 用 transparent 修饰后，编译器不再推断为这些特质的交集类型。
- 仍可显式使用这些特质作为类型。

TODO

=== 类型族

TODO

== 字面量
=== 数值字面量

数值字面量可以通过后缀指定位宽类型、通过前缀指定进制，并支持下划线分隔和长整型/浮点格式。

另外三个双引号 `"""` 之间是多行原始字符串，不处理普通反斜杠转义；配合 `|` 书写并调用 `.stripMargin` 可以去掉每行 `|` 之前的缩进。

和一般语言类似不做举例。

=== 字符串字面量

Scala 字符与字符串采用 Unicode 编码。

转义字符：
#tablem[
| 写法 | 含义   |
| :--: | :----: |
| `\n` | 换行   |
| `\t` | 制表符 |
| `\r` | 回车   |
| `\\` | 反斜杠 |
| `\"` | 双引号 |
| `\'` | 单引号 |
| `\b` | 退格   |
| `\f` | 换页   |
]

=== 字符串插值

```scala
// s 插值
val name = "Tom"
val age = 20
println(s"My name is $name, I am $age years old")

// f 插值，类似 C 的 printf
val height = 1.756
println(f"My height is $height%.2f meters")

// raw 插值，不转义
println(raw"Hello\nWorld")
```

三种插值前缀的区别在于：`s` 只做变量/表达式替换并处理转义；`f` 额外支持 `%.2f` 这类格式化说明符；`raw` 保留原始反斜杠序列不做转义。若表达式较复杂（如方法调用或成员访问），建议写成 `${expr}` 明确边界。

== 集合

Scala 标准库同时提供不可变集合（默认导入，修改后返回新集合）和可变集合（位于 `scala.collection.mutable` 包下，原地修改）。下面按常用数据结构分别整理。

=== List

链表结构，*不可变*，单类型。

`List` 是单链表结构，头部插入（`::`）为常数时间，尾部追加成本较高，因此构建长列表时常用“头部累积再反转”或可变缓冲区。

```scala
val oneTwo = List(1, 2)
val twoThree = List(2, 3)
val oneTwoTwoThree = oneTwo ::: twoThree  // 列表拼接，O(长度左侧)
val oneTwoThree = 1 :: twoThree           // cons，O(1)，在头部添加

// :: 是右操作元方法，实际上为	twoThree.::(1)
// 建议：需要尾部添加时，先逆序构建再 reverse，或用 ListBuffer
```

#tablem[
| 特性/方法   | 说明                                       |
| :---------: | :----------------------------------------: |
| `:::`       | List 特有的拼接操作（比 `++` 更特化）      |
| `::` (cons) | 在头部添加元素，O(1)                       |
| `+:`, `:+`  | 在头部/尾部添加元素（`:+` 需要遍历，O(n)） |
| `addString` | 追加到 StringBuilder                       |
]

#tablem[
| 方法                           | 说明                 | 示例                                      |
| :----------------------------: | :------------------: | :---------------------------------------: |
| `List(a, b, c)`                | 创建列表             | `List(1, 2, 3)`                           |
| `List.range(start, end)`       | 数值区间（不含 end） | `List.range(1, 5)` → `List(1,2,3,4)`      |
| `List.range(start, end, step)` | 带步长               | `List.range(1, 10, 2)`                    |
| `List.fill(n)(elem)`           | 重复元素             | `List.fill(3)("a")` → `List("a","a","a")` |
| `List.fill(n, m)(elem)`        | 多维                 | `List.fill(2,3)(0)`                       |
| `List.tabulate(n)(f)`          | 按函数生成           | `List.tabulate(5)(n => n * n)`            |
| `List.concat(xs, ys, zs)`      | 拼接多个列表         | -                                         |
| `List.empty[A]`                | 空列表               | -                                         |
]

与不可变列表配套使用的可变缓冲集合（如 `ListBuffer`）还支持直接修改内容，最后通过 `result` 等方法取出结果：
#tablem[
| 方法                                 | 说明           |
| :----------------------------------: | :------------: |
| `+=`                                 | 尾部追加，O(1) |
| `+=:`                                | 头部追加，O(1) |
| `++=`                                | 追加集合       |
| `++=:`                               | 头部追加集合   |
| `insert(idx, elems)`                 | 指定位置插入   |
| `remove(idx)` / `remove(idx, count)` | 移除元素       |
| `trimStart(n)` / `trimEnd(n)`        | 去掉前/后 n 个 |
| `clear`                              | 清空           |
| `clone`                              | 复制           |
| `result`                             | 返回不可变集合 |
]

=== Array

JVM 数组包装，*可变*，单类型，长度固定。

``` scala
// 创建方式
val arr1 = new Array[Int](3)           // 3个0
val arr2 = Array("zero", "one")        // 调用 Array.apply
val arr3 = Array.apply("zero", "one")  // 同上

// 访问与修改
arr2(0) = 1        // 语法糖，实际调用 arr2.update(0, 1)
arr2(0)            // 语法糖，实际调用 arr2.apply(0)
```

注意上面示例里 `arr2` 初始化为字符串数组（`Array("zero", "one")`），随后执行 `arr2(0) = 1` 在严格静态类型下会因元素类型不匹配报错；这里主要是演示 `apply`/`update` 的索引语法糖。

#tablem[
| 特性/方法      | 说明                    |
| :------------: | :---------------------: |
| `update(i, x)` | 修改索引 i 处的值，O(1) |
| `apply(i)`     | 获取索引 i 处的值，O(1) |
| `clone`        | 浅拷贝数组              |
]

#tablem[
| 方法                            | 说明         | 示例                          |
| :-----------------------------: | :----------: | :---------------------------: |
| `Array.apply(elems)`            | 变参创建     | `Array(1, 2, 3)`              |
| `Array.empty[T]`                | 空数组       | `Array.empty[Int]`            |
| `Array.fill(n)(elem)`           | 重复元素     | `Array.fill(3)("a")`          |
| `Array.fill(n, m)(elem)`        | 多维重复     | `Array.fill(2,3)(0)`          |
| `Array.tabulate(n)(f)`          | 按函数生成   | `Array.tabulate(5)(i => i*i)` |
| `Array.range(start, end)`       | 数值区间     | `Array.range(1, 5)`           |
| `Array.range(start, end, step)` | 带步长区间   | `Array.range(1, 10, 2)`       |
| `Array.concat(arrays)`          | 拼接多个数组 | `Array.concat(arr1, arr2)`    |
]

=== ArrayBuffer

`ArrayBuffer` 是 `scala.collection.mutable` 包下常用的可变数组缓冲区，支持高效的尾部追加以及按位置插入、删除。

```scala
import scala.collection.mutable.ArrayBuffer

val buf = ArrayBuffer[Int]()
buf += 1          // 追加元素
buf += (2, 3)     // 追加多个
buf ++= Array(4, 5)  // 追加集合
buf.insert(0, 0)  // 在位置 0 插入
buf.remove(0)     // 移除位置 0
buf.toArray       // 转为 Array
```

#tablem[
| 方法                                 | 说明                         |
| :----------------------------------: | :--------------------------: |
| `+=`                                 | 追加单个元素                 |
| `+=:`                                | 在头部添加                   |
| `++=`                                | 追加集合                     |
| `insert(idx, elems)`                 | 在指定位置插入               |
| `remove(idx)` / `remove(idx, count)` | 移除元素                     |
| `trimStart(n)` / `trimEnd(n)`        | 去掉前/后 n 个               |
| `clear`                              | 清空                         |
| `result`                             | 返回不可变集合（构建器模式） |
]

=== 元组（Tuple）

固定长度，*不可变*，*多类型*，最多 22 个元素（Scala 2）/ 任意长度（Scala 3）。

```scala
val pair = (1, "xyz")
val triple = (1, 3.14, "Fred")
```

元组可以把不同类型的值打包在一起（如 `(1, "xyz")`），访问单个元素常用 `_1`、`_2` 等下标方法（从 1 开始），也可以用模式匹配整体解构。

=== Set

无序集合，*元素唯一*，有可变和不可变两种版本。

```scala
// 不可变（默认）
val jetSet = Set("Boeing", "Airbus")

// 可变
import scala.collection.mutable
val movieSet = mutable.Set("Spotlight", "Moonlight")
```

特殊类型：
#tablem[
| 类型            | 说明                           |
| :-------------: | :----------------------------: |
| `SortedSet`     | 有序集合（基于树）             |
| `LinkedHashSet` | 保持插入顺序                   |
| `BitSet`        | 位集合，存储非负整数，空间高效 |
| `HashSet`       | 哈希实现，默认                 |
]

=== Map

键值对集合，*键唯一*，有可变和不可变两种版本。

```scala
// 不可变
val scores = Map("Alice" -> 10, "Bob" -> 3)

// 可变
import scala.collection.mutable
val mutableScores = mutable.Map("Alice" -> 10)
```

特殊类型：
#tablem[
| 类型            | 说明                 |
| :-------------: | :------------------: |
| `SortedMap`     | 按键排序（仅不可变） |
| `LinkedHashMap` | 保持插入顺序（可变） |
| `TreeMap`       | 红黑树实现           |
| `HashMap`       | 哈希实现，默认       |
| `WeakHashMap`   | 弱引用键             |
| `ConcurrentMap` | 线程安全（并发包）   |
]

=== String 与 StringOps

Scala 的 `String` 就是 Java 的 `String`（`java.lang.String`），但 Scala 通过*隐式转换*提供了 `StringOps`，让 String 拥有集合操作能力。

`StringBuilder` 是可变字符串。

```scala
val s = "Hello"

// 这些操作来自 StringOps，不是 String 本身的方法
s.map(_.toUpper)        // "HELLO"
s.filter(_.isLetter)    // "Hello"
s.head                  // 'H'
s.tail                  // "ello"
s.reverse               // "olleH"
s.take(3)               // "Hel"
s.drop(2)               // "llo"
```

如果需要频繁拼接或修改字符串，可以使用可变的 `StringBuilder` 减少中间对象分配；而 `map`、`filter`、`take` 等不可变操作则借助 `StringOps` 完成。

=== 富包装类

上面 `String` 借助 `StringOps` 获得额外方法的现象，正是“富包装类”模式的典型应用：

富包装类 = 通过隐式转换（或隐式类）给原类型“增强方法”的包装类

比如 Int 和 Rich Int

```scala
int x = 1; // java中int没有方法
1.to(10)   // scala却可以调用方法

// 因为标准库写了富包装类
extension (x: Int)
  def double: Int = x * 2
```

在标准库中，类似于 `Int` 到 `RichInt` 的隐式包装让值类型也能调用 `to`、`until` 等丰富方法。

== 函数

Scala 中函数是一等公民，方法（`def`）与函数值（function literal）可以相互转换。

=== 函数格式

```scala
def mux(x: Int, y: Int): Int = if x > y then x else y // 结果推断可以去掉类型，但是有些时候不行，比如递归
// 函数即使不写return也可以，默认最后一行结果当返回值，官方推荐这个办法，进而让函数变成小函数
```

定义方法时返回类型通常可以省略（编译器推断），但递归方法或需要重载的方法往往需要显式标出返回类型。官方风格更推荐利用函数体最后一个表达式的值作为返回值，而不是显式写 `return`。

Scala 接受重载。另外由于 Scala 中所有都是方法，直接所以运算符可以直接明明同名方法重载。

=== 参数

函数参数支持重复参数、默认参数、命名参数、传名参数以及匿名参数/占位符等写法，下面分别说明。

==== 可变参数

```scala
def echo(args: String*) = for s <- args do println(s) // 类型后面有星号 * 表示“这个参数可以重复出现，函数体拿到的是 Seq[String]
echo("a", "b", "c", "d") // args 在函数内部的类型其实是 Seq[String]（可以当成 List）
val list = List("a", "b", "c")
echo(list: _*) // 传入时要解包
```

==== 指定参数和默认参数

```scala
def speed(time: Int = 10, distance: Int = 100)
speed(time = 10, distance = 100) // 如果用命名参数，顺序可以打乱，没有命名的按顺序走
```

==== 传名参数

```scala
assetionsEnabled = true
def byNameAssert(predicate: ()  => Boolean) =
	if assertionsEnabled && ! predicate() then
		throw new AssetionError
// 我们肯定希望少写点东西，但是下面语句是不合法的
byNameAssert(5 > 3)
// 所以需要改写
def byNameAsset(predicate: => Boolean ) = // predicate: => Boolea 就是传名参数，意思就是把 “5>3” 不计算直接传入，等到用到再计算
	if assettionsEnabled && !predicate then
		throw new AsssetionError
```

`predicate: () => Boolean` 接收的是一个零参数函数值，调用时要写 `predicate()`，且传入前外部表达式往往已经求值；而 `predicate: => Boolean` 是传名参数，调用方直接写 `byNameAssert(5 > 3)` 时表达式不会立即求值，而是每次在函数体内引用 `predicate` 时才计算，从而实现“短路”。

==== 匿名参数与函数字面量

```scala
参数 => 结果
(参数: 类型) => 结果 // 可省略括号，可省略类型，可用下划线代替变量
(x: Int) => x > 0

_ > 0 // _本身就是一个占位符号，代表参数，所以可以直接去掉参数本身

(a, b) => a + b
_ + _ // 第一个代表第一个变量，第二个代表第二个变量
```

=== 部分应用函数

```scala
def sum(a: Int, b: Int, c: Int) = a + b + c // 完整函数
val f = sum _ // 方法转函数，等于 f = (a: Int, b: Int, c: Int) => sum(a,b,c)
val g = sum(1, _, 3) // 部分应用参数
```

=== 柯里化

```scala
def plainOldSum(x: Int, y: Int) = x + y
def currideSum(x: Int)(y：Int) = x + y
curriedSum(1)(2)
def first = currideSum(1)
first(2)
```

=== 闭包

闭包 = 函数字面量 + 它捕获的自由变量

```scala
var more = 1
val add = (x: Int) => x + more // 捕获的是变量本身的引用，不是值。如果 more 发生变化，闭包能看到
val addmore = (x: Int) => more += x // 闭包也可以修改外层变量（尤其 var）
```

闭包捕获的是外层变量本身。由于 `more` 是 `var`，外部修改 `more` 后闭包能读到最新值，闭包内部的 `+=` 也会修改同一个外层变量。

=== 尾递归和嵌套函数

函数内部可定义函数。

但是函数的尾递归只能优化自己的这个函数，不能两个函数相互优化，这是因为 jvm 字节码无法实现导致的

尾递归优化的前提是递归调用位于函数返回前的最后一步，且函数是自递归。在 JVM 上编译器通常只把这类自尾递归改写成循环；加上 `@tailrec` 注解还能让编译器在无法优化时直接报错。把辅助递归函数定义在外层函数内部（嵌套函数），可以隐藏辅助参数并复用外层局部变量。

== 控制流

scala 的控制流结构基本都可以返回值。所以很多场景可以直接写 `val x = if ... then ... else ...` 而无需先声明 `var` 再分支赋值。

=== 条件、循环与分支

```scala
if 条件 then 结果1 else 结果2
while 条件 do 结果
for 条件 do 结果 // 用来执行副作用
for 条件 if 条件 ... do 结果 // 中间也可以创造新量，准确来说，if 只是添加过滤器
for 条件 yield 结果 // 如同 x.map()，本质上就是这个方法
xxx match
	case xxx => xxx // scala 没有 break，在这里是隐式的
```

Scala 没有 continue 和 break，故而更推荐用递归实现函数。

=== 数值范围

构造数值范围需要说明

```scala
1 to 4
1 until 4 // 不包含上界
```

`1 to 4` 生成包含首尾两端的 `Range`（即 `1, 2, 3, 4`），`1 until 4` 不包含上界（即 `1, 2, 3`）；需要自定义步长时还可以链式调用 `.by(n)`。

=== 模式匹配

模式匹配是 Scala 处理分支、解构和数据类型的核心机制，既可作为 `match` 表达式使用，也可出现在 `val` 定义、`for` 循环和函数字面量中。

基本结构：
```scala
selector match {
  case pattern1 => expression1
  case pattern2 => expression2
  case _ => defaultExpression // 兜底
}
```

特点：
- *顺序执行*：从上到下尝试，匹配到第一个后停止（不会贯穿/Fall through）。
- *表达式性质*：`match` 是表达式，会返回结果值。
- *MatchError*：如果没有匹配到任何 case，抛出 `scala.MatchError` 异常。

==== 模式类型

这是模式匹配的核心，共有 8 种主要形式。

#table(
  columns: 3,
  table.header(
    [模式名称],
    [语法示例],
    [说明与注意点],
  ),

  [*通配模式*],
  [`case _ =>`],
  [匹配任何对象，*不绑定变量*。],

  [*变量模式*],
  [`case x =>`],
  [匹配任何对象，并将对象*绑定*给变量 `x`。],

  [*常量模式*],
  [
    `case 5 =>` \
    `case "hello" =>` \
    `case Nil =>` \
    `case Pi =>`
  ],
  [匹配值相等 (`==`) 的字面量、单例对象或常量。],

  [*构造方法模式*],
  [`case BinOp("+", e, Num(0)) =>`],
  [*深度匹配*。检查对象类型及其构造参数。支持嵌套（如 `Num(0)` 在内部）。],

  [*序列模式*],
  [
    `case List(0, _, _) =>` \
    `case List(0, _*) =>`
  ],
  [匹配 List 或 Array。`_` 匹配单个元素；`_*` 匹配任意数量（0到多个）的剩余元素。],

  [*元组模式*],
  [`case (a, b, c) =>`],
  [匹配元组。常用于同时处理多个值。],

  [*带类型的模式*],
  [
    `case s: String =>` \
    `case m: Map[_, _] =>`
  ],
  [
    替代 `instanceof`。\
    *重要限制：类型擦除*，除了 Array，泛型参数在运行时被擦除。`Map[Int, Int]` 和 `Map[String, String]` 在运行时是一样的，只能匹配到 `Map`。
  ],

  [*变量绑定模式*],
  [`case e @ UnOp("abs", _) =>`],
  [*`变量名 @ 模式`*。既匹配模式，又将整个匹配对象赋值给变量 `e`。],
)

编译器根据首字母大小写区分变量模式和常量模式：
- *小写开头*（如 `pi`）：被视为*变量模式*（会匹配任何值并赋值给 `pi`）。
- *大写开头*（如 `Pi`）：被视为*常量模式*（引用已有的常量 `Pi` 进行比较）。
- *强制指定*：如果常量是小写（如 `this.pi` 或局部变量），需使用反引号 \` 或限定名 `obj.pi` 来强制作为常量匹配。

==== 模式守卫

在模式之后添加 `if` 进行逻辑判断。

```scala
case BinOp("+", x, y) if x == y => // 仅当 x == y 时匹配
```

守卫条件 `if ...` 写在模式之后、`=>` 之前。只有当模式匹配成功且守卫表达式为真时，该分支才会被选中，否则继续尝试后面的 `case`。

==== 模式匹配的其他应用

除了 `match` 表达式，模式匹配还可用在以下地方：

===== 变量定义（解构赋值）

```scala
val (number, string) = (1, "abc") // 拆解元组
val BinOp(op, left, right) = expr // 拆解样例类
```

只要右侧类型支持对应的拆解（例如元组本身、或样例类生成的 `unapply`），就可以在左侧 `val` 后直接解构出各个分量。

===== for 表达式
```scala
for ((country, city) <- capitals) // 遍历 Map 时直接解构成元组，遍历

val results = List(Some("apple"), None, Some("banana"))
for (Some(fruit) <- results)      // 只匹配 Some(x)
```

`for` 左侧使用模式还有“过滤”效果：像 `for (Some(fruit) <- results)` 只会处理匹配成功的 `Some`，不会匹配的 `None` 会被自动跳过，而不会抛出 `MatchError`。

===== 偏函数（PartialFunction）

用花括号包围的一组 case，可作为函数字面量：

```scala
val withDefault: Option[Int] => Int = {
  case Some(x) => x
  case None => 0
}
```

编译器将其翻译为 `PartialFunction`，包含 `apply` 和 `isDefinedAt` 方法。

== 类和对象
=== 普通类

```scala
// [] 为可选
class GenshinImpact:
	val version [= 1.1.1] // 可以直接在类定义写值，初始化等于
	private/protect var fuck // 默认为public，显式添加为私有
	def xxxx(): xxxx // 定义方法，官方建议写出返回值
	override def xxxx // 重写继承对象的方法或者变量
```

=== 构造器

```scala
// 可以不带 new
class Person(name: String, age: Int) // 圆括号传参数，参数化不用new。但是这个传入的参数只是一个临时变量，而非类的字段，无法像访问字段一样访问这个参数。它的作用域是只有位于类体内可以访问。
class Person(val name: String, var age: Int) // 就可以当成字段了

class Person(val name: String, val age: Int):
  require(age >= 0, "Age must be non-negative") // 使用require(条件)方法，可以用作构造的检查。条件为假抛出错误IllegalArgumentException

def this(n: Int) = this(n, 1) // 如果使用this(...) 表示“调用同一个类的另一个构造方法”，第二个this表示调用主构造函数
```

主构造参数默认只在类体内部作为临时参数可见；加上 `val` 或 `var` 才会成为对象的字段。

`require` 用于在构造阶段校验参数合法性，而 `def this(...)` 定义辅助构造器，第一行必须调用同类另一个构造器 `this(...)`。

=== 访问控制

Scala 的可见性修饰符比 Java 更严格：
- private：
  - 仅在定义所在的类 / 对象内部可访问。
  - Scala 比 Java 更严格：外部类不能访问内部类的 private。
  - private[X]：可在“直到 X 的范围”访问，其中 X 可是包、类、对象。
- protected：
  - Scala 比 Java 更严格：只能被子类访问（同包不行）。
  - protected[X]：可在子类 + X 范围内访问。
- public 与默认可见性：
  - 默认，不写修饰符即为 public。
  - public var 自动生成 getter 和 setter。getter：`hour`，setter：`hour_=`（用于处理赋值）可以重写做检查和灵活设置读取

同时 Scala 提供 `private[X]` / `protected[X]` 这种细粒度的范围限定。其中 X 可以是：
- 包（实现包内可见）
- 类或对象（实现“内部类私有”等效果）
- 外层包的子包也能访问 private[外层包]

类与伴生对象之间的私有访问：
- 类可以访问伴生对象的私有成员
- 伴生对象可以访问类的私有成员
- protected 对伴生对象没意义（伴生对象不能被继承）

=== 组合和继承
==== 抽象类

抽象类是不能实例化的父类，用来定义“模板结构”，并强制子类实现部分行为。

```scala
abstract class Element:
	def contents: Vector[String]
	def height: Int = contents.length
	def width: Int = if height == 0 then 0 else contents(0).length
```

继承抽象类（或特质）时，子类必须实现未实现的抽象成员。

除了定义具名子类，也可以不预先声明新类，直接通过 `new` 加上成员块创建“匿名子类”实例。下例：
```scala
// 1
new RationalTrait {
  val numerArg = 1
  val denomArg = 2
}
// 2
val dog: Animal =
  new Animal:
    def speak() = "wang"
```

==== 扩展类

```scala
class VectorElement(conts: Vector[String]) extends Element:
	def contents: Vector[String] = conts
```

继承只继承公有成员，另外如果重写了相同函数，也不会继承。可以用`final`修饰避免继承相应方法，变量和类。

==== 统一访问原则

```scala
abstract class Element:
	def contents: Vector[String]
	def height: Int = contents.length
	def width: Int = if height == 0 then 0 else contents(0).length
```

这种无参方法（parameterless method）在Scala中很常见。与此对应，那些用空的圆括号定义的方法，如 `def height(): Int`，被称作空圆括号方法（empty-paren method）。

推荐的做法是对于没有参数且只通过读取所在对象字段的方式访问其状态（确切地说，并不改变状态）的情况，尽量使用无参方法。这样的做法支持所谓的统一访问原则（uniform access principle）：使用方代码不应受到某个属性是用字段还是用方法实现的影响。

唯一的区别是字段访问可能比方法调用的速度快一些，因为字段值在类初始化时就被预先计算好，而不是在每次方法调用时都重新计算。另一方面，字段需要每个 Element 对象为其分配额外的内存空间。因此属性实现为字段好还是方法好，这个问题取决于类的用法，而用法是可以随着时间变化而变化的。核心点在于 Element 类的使用方不应该被内部实现的变化所影响。

=== 单例对象与伴生对象

替换 `class` 关键字为 `object`，实现静态变量。常用在存放工具方法和一次性共享数据。

用 `object` 定义的单例对象在*第一次被访问时初始化*，且在整个程序中只有一个实例。

当单例对象与某个类共用同一个名称时，它被称作这个类的伴生对象。必须在同一个源码文件中定义类和类的伴生对象。同时，类又叫作这个单例对象的伴生类。

类和它的伴生对象可以互相访问对方的私有成员。

因此，Scala 没有 Java 式的 `static` 关键字，静态语义的成员通常放进 `object` 中；与类同名的伴生对象则常用来放工厂方法或类的共享工具方法。

=== 样例类（case class）

在 `class/object` 左边加个 `case`，编译器会自动生成模板代码，还能有模式匹配。
编译器自动生成的特性：
- 工厂方法：无需 `new` 关键字（如 `Var("x")`）。
- 字段访问：参数自动成为公开的 `val` 字段。
- 常用方法：自动实现 `toString`（结构化打印）、`hashCode`、`equals`（基于内容的结构化比较）。
- Copy 方法：`obj.copy(param = newValue)`，用于复制并修改部分属性。

=== 工厂对象

工厂对象包含创建其他对象的方法，使用方用这些工厂方法来构建对象，而不是直接用new来构建对象。

这种做法的好处是对象创建逻辑可以被集中起来，而对象是如何用具体的类表示的可以被隐藏起来。这样既可以让你的类库更容易被使用方理解，因为暴露的细节更少，又提供了更多的机会，可以让你在未来不破坏使用方代码的前提下改变类库的实现。

```scala
object Element:
	def elem(contents: Vector[String])
	def elem ...
	def elem ...

val e1 = Element.elem("hello")   // 可能内部用的是 LineElement
val e2 = Element.elem(Vector("a", "b"))  // 内部是 VectorElement
val e3 = Element.elem('x', 3, 5)         // 内部是 UniformElement
```

例如上面伴生对象 `Element` 可以针对 `Vector[String]`、`String` 或字符参数分别提供重载的工厂方法 `elem(...)`，返回统一的 `Element` 类型；调用方只看到统一的接口，内部具体用哪种子类实现可以后续调整。

== 特质
=== 定义与使用

```scala
trait Pp:
	def ppi = "zxcvqwer"
class Frog extends Pp

class Animal
trait Pet extends Animal // 特质可以继承超类，这样只有同样继承该超类的类才能使用该特质
class Peet extends Animal with Pet // 如果想要将特质混入一个显式继承自某个超类的类，则可以用extends关键字来给出这个超类，并用逗号（或with关键字）来混入特质。
```

Scala 特质可以写：

- 方法（已实现方法和抽象方法）
- 字段（变量）和 状态（var）和 抽象变量
- 构造代码
- 参数，如果父类已经给特质传了参数，子类不能再传

类通过 `extends` 继承超类并混入特质，多个特质之间可用 `with` 继续叠加。特质与 Java 接口相比能包含字段状态和实现代码，但 Scala 对特质构造参数有限制，超类已传过的参数不能重复传。

=== SAM 转换

如果只有一个抽象方法的接口（Single Abstract Method，SAM），可以直接用函数填写：
```scala
trait Increaser:
  def increase(x: Int): Int
val inc: Increaser = x => x + 1
```

=== 线性化

它解决了多重继承的问题。在典型的菱形调用情况下，如果要调用最开始的父类方法，那么特质会把所有父类和特质排成一条从左到右的队列（线性化），然后 super 就去找右边下一个。

=== 特质叠加

特质还能叠加效果

```scala
// 原始队列类（BasicIntQueue）有一个方法
def put(x: Int) = buffer += x
// 把 x 变成 2*x 再放进去。
trait Doubling extends IntQueue {
  abstract override def put(x: Int) = super.put(2 * x)
}

trait Incrementing extends IntQueue {
  abstract override def put(x: Int) = super.put(x + 1)
}

trait Filtering extends IntQueue {
  abstract override def put(x: Int) =
    if x >= 0 then super.put(x)
}

// 效果依次叠加
new BasicIntQueue with Filtering with Incrementing
```

上面这种在特质里用 `abstract override` 调用 `super` 再叠加行为的写法称为可堆叠特质（stackable traits）。多个 `with` 混入时，通常是从最右边混入的特质先执行，再沿 `super` 链向左传递，所以交换 `Filtering`、`Incrementing`、`Doubling` 的顺序会改变最终处理结果。

=== 富接口

给类自动加一堆方便方法（富接口），也就是说有几个没有实现的方法，但是有好多个基于他们实现的方法，你只要实现了没有实现的方法，就可以获得好多方法。

```scala
trait IntQueue:
  def put(x: Int)
  def get(): Int

trait RichIntQueue extends IntQueue:
  def putTwice(x: Int) =
    put(x)
    put(x)
// 实现了IntQueue，就可以用RichIntQueue了
```

富接口（rich interface）的思路是：把少量核心抽象方法留给子类实现，在特质中基于这些方法写好一批通用便利方法。子类只需实现最小的抽象接口（这里是 `put` 和 `get`），就能免费获得 `putTwice` 等扩展能力。

== 类型参数化

泛型允许用类型参数（如 `[Content]`、`[Element]`）编写可复用的类和函数。当类型参数出现在子类型关系中时，还需要考虑变型（variance）：不变、协变或逆变。

=== 不变（默认）

```scala
class Box[Content](private val value: Content) { // 此处 Content是参数模板名
  def get: Content = value
}

class Animal
class Dog extends Animal // Dog 是 Animal 的子对象

val dogBox = new Box[Dog](new Dog)
val animalBox: Box[Animal] = dogBox  // error
```

正常情况为不变，意思就是Box[Dog]和Box[Animal]不同类型，所以不合法

代码中 `Dog` 虽然是 `Animal` 的子类，但默认情况下 `Box[Dog]` 与 `Box[Animal]` 互不兼容，这就是不变（invariant）。

=== 协变

```scala
class Box[+Content]

val dogBox = new Box[Dog](new Dog)
val animalBox: Box[Animal] = dogBox  // 合法
```

协变就可以合法实现。

在类型参数前加 `+` 表示协变（covariant）：`Dog <: Animal` 会推出 `Box[Dog] <: Box[Animal]`。协变适合“生产者”类型（只向外读取 `Content`），不适合把 `Content` 作为方法参数接收进来。

=== 逆变

```scala
class Printer[-Input]

val animalPrinter = new Printer[Animal]
val dogPrinter: Printer[Dog] = animalPrinter  // 合法
```

与协变相反，父类型的类型参数化变成子类型的类型参数化的子类型

在类型参数前加 `-` 表示逆变（contravariant）：如果 `Animal` 是 `Dog` 的父类，那么“能处理 `Animal` 的打印机”自然也能处理 `Dog`，因此 `Printer[Animal] <: Printer[Dog]`。

=== 变型限制与类型上下界

协变如果参数被用在方法里会出问题，比如在前面的例子如果 `animalBox.put(new Cat)`，这样实际上是 Dog 类型存放了 Cat 类型

```scala
class Queue[+Element] {
  def add[Super >: Element](item: Super): Queue[Super]
}
```

这样编译器就会找 Dog 和 Cat 的超集，避免出现问题，超集也就是 Animal。

下界也同理，符号是 `<:`。

== 上下文参数与 given

当某个参数（例如比较器、配置提示符、类型族实例）需要反复从调用链上层传给下层时，Scala 3 的上下文参数（`using` / `given`）允许把“按类型查找并传入”的工作交给编译器。

=== 上下文参数基础

为了避免多次传递模板变量或者函数，添加了上下文参数的这个机制

```scala
given prompt: PreferedPrompt = PreferePrompt("your wish>")

def greet(name:String)(using prompt: PreferedPrompt) =
	println(s"Welcome, $name, prompt.perference)

greet("123")
```

只要在相同作用域用 `given` 关键字给一个类型的模板，后续函数用 `using` 就可以使用模板，编译器会找相同类型，如果类型不同要显式声明。

再看一个更贴近排序/比较场景的签名骨架：

```scala
def isort[T](xs: List[T])(using ord: Ord[T])
```

编译器根据 `T` 查找 `Ord[T]` 实例。

上面 `Ord[T]` 表示某个泛型类型 `T` 对应的排序能力实例（标准库中更常用的是 `Ordering[T]`）。这里同样只写了方法签名，具体实现时可省略方法体或用 `= ...` 补全。

=== given 的导入

普通 `import` 不会导入 given，下面的才是正确用法

```scala
import TomsPrefs.given // 全部引入
import TomsPrefs.given Ordering[?] // 按类型引入
import TomsPrefs.prefPromptOrd // 单独引入
```

Scala 3 中普通的 `import TomsPrefs.*` 不会把 `given` 实例带进隐式查找范围，必须像上面那样显式写 `.given`；还可以用 `given Ordering[?]` 只导入指定类型的给定实例，减少命名冲突。

=== 匿名 given 实例

`given` 定义实例时也可以不写实例名，直接写 `given 类型 with` 并提供成员实现，由编译器自动生成内部名称：

```scala
given Animal with
  def speak() = "wang"
```

=== 匿名上下文参数

函数参数列表中的上下文参数也可以不声明参数名，只写 `(using 类型)`，称为匿名上下文参数。函数体内若不需要显式引用名字，编译器仍可通过 `summon` 按类型取出该实例：

```scala
def isort[T](xs: List[T])(using Ordering[T])
```

=== 上下文边界

```scala
def maxList[T: Ordering](elements: List[T])
def maxList[T](elements: List[T])(using Ordering[T]) // 等价于

summon[Ordering[T]] // 自动获取given实例，隐式获取
```

`[T: Ordering]` 就是“上下文边界”（context bound），它是 `(using Ordering[T])` 的简写：声明该方法需要调用方提供一个 `Ordering[T]` 实例，但不给参数单独起名。函数体内用 `summon[Ordering[T]]` 即可取得编译器找到的那个实例。这也正好呼应了前面“类型族”按类型选择行为的思想。

== 抽象成员

类或特质中的抽象成员不只是方法，也可以是字段（`val`/`var`）和类型成员（`type`）。子类继承时需要为这些抽象成员给出具体定义或具体类型。

=== 基础用法

```scala
trait Abstract {
  type T
  def transform(x: T): T
  val initial: T
  var current: T
}

class Concrete extends Abstract:
  type T = String
```

如果类或者特质这样写，那这些就是抽象成员，子类继承要申明类型

=== 限制

```scala
class Abstract:
  type SuitableFood <: Food
```

抽象类型成员可以加上界限制：`type SuitableFood <: Food` 表示子类给 `SuitableFood` 指定的具体类型必须是 `Food` 的子类型，从而保证后续 `transform` 等操作只接受合法的食物类型。

=== 改良类型

```scala
class Animal {
  type SuitableFood <: Food
} // 普通写法

Animal { type SuitableFood = Grass } // 改良写法
```

这种在类型后面用 `{ type 成员 = 具体类型 }` 进一步收紧类型成员的写法称为精化/改良类型（refined type）。普通 `Animal` 只知道 `SuitableFood` 是 `Food` 的某种子类型，而第二种写法把类型精确到了 `Grass`，后续使用就能直接知道它接收和处理的是 `Grass`。

=== 路径依赖

```scala
class Outer {
  class Inner
}

val o1 = new Outer
val o2 = new Outer

o1.Inner  ≠  o2.Inner // 它们是不同的类型

val x: Outer#Inner = new o1.Inner // 这样就可以
val y: Outer#Inner = new o2.Inner
```

内部类的类型依赖于它所属的外部实例：`o1.Inner` 与 `o2.Inner` 是两个不同的路径依赖类型，不能随意互换。而 `Outer#Inner` 是类型投影（type projection），表示“任意 `Outer` 实例下的 `Inner`”，范围更宽，所以 `o1.Inner` 的值可以赋给 `Outer#Inner` 类型的变量（如示例中的 `x`、`y`），反过来把 `Outer#Inner` 赋给某个特定 `o1.Inner` 则需要额外保证来源一致。

=== 初始化

```scala
trait RationalTrait {
  val numerArg: Int
  val denomArg: Int

  require(denomArg != 0)
}
```

scala 初始化是先初始化特质本身，再初始化子类里的 val

也就是说require(denomArg != 0)初始化的时候，denomArg还没有赋值，默认为0，直接失败

解决办法为

```scala
trait RationalTrait(val numerArg: Int, val denomArg: Int) {
  require(denomArg != 0)
}

// or
trait RationalTrait {
  val numerArg: Int
  val denomArg: Int

  lazy val g = { // 不在初始化时计算，在第一次使用时才计算
    require(denomArg != 0)
    gcd(numerArg, denomArg)
  }
}
```

上面第一种解决方式把抽象 `val` 改为特质构造参数，在构造阶段直接传入确定值；第二种用 `lazy val` 把 `require` 检查推迟到第一次访问该字段时才执行，从而避开“父特质构造体先运行、子类字段尚未赋值”的初始化顺序陷阱。同理，特质中依赖子类字段的其他普通 `val` 初始化也要注意这一顺序问题。

== 扩展方法

扩展方法（extension method）让外部函数能够以 `对象.方法名` 的方式调用，写法上更贴近面向对象风格，但本质上仍是定义在当前作用域中的外部函数，不需要修改被扩展类型的源码。

=== 基础用法

```scala
extension (s: String)
  def singleSpace: String =
    s.trim.split("\\s+").mkString(" ")

" hello   world ".singleSpace
```

让函数调用更符合面向对象习惯，但实际上是外部函数

上面 `extension (s: String)` 中的 `s` 是接收者参数；定义后 `" hello   world ".singleSpace` 就会被编译器改写为对该扩展函数的调用。它与前面提到的富包装类作用相似，都是给已有类型增加新方法。

=== 泛型

```scala
extension [T](xs: List[T])
  def tailOption: Option[List[T]] =
    if xs.isEmpty then None else Some(xs.tail)

List(1,2,3).tailOption
```

扩展块也可以带类型参数，如 `extension [T](xs: List[T])` 表示针对任意元素类型的 `List[T]` 扩展 `tailOption` 方法，返回 `Option[List[T]]` 以安全表达空列表没有尾部的情况。

=== 兄弟函数

```scala
extension (n: Int)
  def isMinValue: Boolean =
    n == Int.MinValue

  def absOption: Option[Int] =
    if isMinValue then None else Some(n.abs)
```

编译器会改写为：

```scala
if n.isMinValue then ...
```

在同一个 `extension` 块里定义的多个扩展方法互为“兄弟函数”：像上面的 `absOption` 可以直接调用同块的 `isMinValue`，而不必重复写完整的接收者表达式。原笔记下面这条片段正是示意这种调用关系经编译器处理后的形态。

== 枚举与代数数据类型

=== 枚举（EDT）

EDT（Enumerated Data Type）就是：取值只能是固定几个命名值之一。也就是通常理解的枚举

```scala
enum Direction:
  case North, East, South, West

// 可以带参数
enum Direction(val degrees: Int):
  case North extends Direction(0)
  case East  extends Direction(90)
  case South extends Direction(180)
  case West  extends Direction(270)

// 可以带方法
  def invert: Direction =
    this match
      case North => South
      case South => North
      case East  => West
      case West  => East

// 可以自定义伴生对象
object Direction:
  def nearestTo(deg: Int): Direction =
    Direction.values.minBy(d =>
      Math.abs(d.degrees - deg)
    )
```

它等价于：

- 一个 `sealed class Direction`
- 四个 `val` 实例
- 一个伴生对象
- 自动生成 `values`，枚举类的所有枚举值组成一个数组
- 自动生成 `valueOf`，字符串转枚举
- 自动生成 `ordinal`，编号

与 Java 枚举兼容，不能为单个 case 定义专属方法

=== 代数数据类型（ADT）

ADT = 一组有限 case + 至少有一个 case 带参数。

也就是把case变成方法，强制带数值，而且编译器在模式匹配时有检查

```scala
enum Eastwood[+G, +B]:
    case Good(value: G)
    case Bad(value: B)
    case Ugly(exception: Exception)
// 只能在 enum 本身定义方法。
    def map[H](f: G => H): Eastwood[H, B] =
      this match
        case Good(v) => Good(f(v))
        case Bad(b)  => Bad(b)
        case Ugly(e) => Ugly(e)
```

每个带参数的 case 会生成：

- 一个样例类
- 一个工厂方法

`Eastwood` 中的每个 `case` 都可以携带不同类型的负载，并且整体用 `+G`、`+B` 声明了协变类型参数；由于枚举的 `case` 集合是有限的，配合 `match` 可以检查是否覆盖了所有分支。

=== 泛化代数数据类型（GADT）

```scala
enum Literal[T]:
  case IntLit(value: Int) extends Literal[Int]
  case BooleanLit(value: Boolean) extends Literal[Boolean]
```

GADT 与普通 ADT 的关键区别在于：普通 `case` 一般共享同一个外层类型参数，而上面 `IntLit` 明确继承 `Literal[Int]`、`BooleanLit` 继承 `Literal[Boolean]`，每个分支都可以把类型参数 `T` 收紧为各自对应的具体类型。这样在模式匹配时编译器能根据匹配到的分支推知精确的 `T`。

== 断言

断言是用来检查“程序员自己认为一定成立”的条件，处理代码逻辑错误

断言用于检查内部逻辑上“不可能发生”的情况；不要用它处理用户输入错误，因为生产环境可能关闭断言。

=== 基本用法

```scala
assert(condition) // 如果 condition 为 false，会抛出：java.lang.AssertionError
assert(condition, explanation) // AssertionError: explanation内容
```

断言可以在运行时开关：

#tablem[
| 参数 | 作用     |
| :--: | :------: |
| -ea  | 启用断言 |
| -da  | 禁用断言 |
]

注意 `-ea`（enable assertions）和 `-da`（disable assertions）是传给 JVM 运行时的参数（例如 `java -ea ...` 或 sbt/scalac 运行配置中的 JVM 参数），不是普通业务参数。

=== ensuring

```scala
def double(x: Int): Int = {
  val result = x * 2
  assert(result >= x)
  result
}

// 优雅写法
def double(x: Int): Int =
  (x * 2) ensuring (_ >= x)

// 真实原理
result ensuring (r => r >= x)
```

ensuring 做的事情：

1.  先算出 result
2.  把 result 传给函数
3.  如果函数返回 true → 正常返回
4.  如果 false → 抛 AssertionError

同时这也是推荐使用的断言方法，因为比起简单的布尔判断，它在断言禁用时后续不会调用比较逻辑，性能更好。

`ensuring` 会在条件成立时原样返回计算结果 `result`，因此可以像表达式一样串在函数末尾作为后置条件；如果条件为假则抛出 `AssertionError`。它与 `assert` 一样受断言开关控制。

== 错误处理

错误处理是用来处理“正常可能发生的错误“，处理用户错误

对于除零、网络失败、文件不存在等正常业务中可能遇到的异常，Scala 在 JVM 上沿用异常抛出与捕获机制（同时函数式代码也常用 `Option`、`Either` 等显式类型表达可恢复错误）。

=== 抛出与捕获异常

要先new一个异常对象，然后throw

`throw new RuntimeException("n must be even")`

```scala
try
	xxxxx
catch
	case xx: 异常类型
	case ...
finally // 无论是否异常，都会执行
	xxxx
```

try-catch-finally 最后会返回一个值

上面 `try/catch` 是结构示意：`case xx: 异常类型` 在实际代码中需要写成 `case e: 异常类型 => 处理表达式`（每个分支用 `=>` 连接结果）。`try` 本身也是表达式，其结果类型通常是 `try` 块与各 `catch` 分支结果类型的共同父类型；`finally` 只用于释放资源等收尾副作用，一般不建议在 `finally` 里返回值。

== 测试

测试是在外部验证代码是否符合预期，大规模测试

Scala 生态常用 ScalaTest 与 ScalaCheck 编写测试。下面先给出测试层次与命名约定，再按不同测试风格分别给出示例（运行这些示例前需在构建工具中引入对应的 ScalaTest / ScalaCheck 依赖）。

=== 测试类型与基本约定

```
Unit Test        → 测函数
Integration Test → 测模块
API Test         → 测接口
Property Test    → 测规律
Performance Test → 测性能
```

一个类对应一个测试类

测试文件名一般加 Test 或 Spec

每个 public 方法都应该被测试

以上是常见的工程经验约定而非强制规则；实际项目中也可以按业务场景或行为模块组织测试类。

=== 传统测试（AnyFunSuite）

传统测试

```scala
class MyTest extends AnyFunSuite {

  test("1 + 1 should equal 2") {
    assert(1 + 1 == 2)
  }

}
```

`AnyFunSuite`（或继承 `org.scalatest.funsuite.AnyFunSuite`）使用 `test("描述") { ... }` 注册测试用例，测试名全局清晰、结构直观。

=== AnyFlatSpec（BDD风格）

```scala
class MySpec extends AnyFlatSpec {

  "A calculator" should "add numbers correctly" in {
    assert(1 + 1 == 2)
  }

}
```

`AnyFlatSpec` 属于行为驱动开发（BDD）风格：`"被测对象" should "应具备的行为" in { ... }` 读起来像一句规格说明。

=== AnyWordSpec

```scala
class MySpec extends AnyWordSpec {

  "Calculator" should {
    "add numbers" in {
      assert(1 + 1 == 2)
    }
  }
}
```

`AnyWordSpec` 允许用 `should`、`must` 或 `can` 以及花括号嵌套多级描述，适合把同一组件下的相关行为归组。

=== AnyFeatureSpec（需求驱动）

```scala
class TVSpec extends AnyFeatureSpec {

  Feature("TV power button") {

    Scenario("Turn on TV") {
      Given("TV is off")
      When("Press power button")
      Then("TV should turn on")
    }

  }
}
```

`AnyFeatureSpec` 更贴近需求与验收语言：`Feature`、`Scenario` 搭配 `Given`、`When`、`Then` 描述前置条件、操作步骤和预期结果。

=== Matchers DSL（更自然语言）

```scala
import org.scalatest.matchers.should.Matchers

1 + 1 should be (2)

an [IllegalArgumentException] should be thrownBy {
  divide(1, 0)
}
```

引入 `Matchers` 后可以用 `should be`、`shouldEqual` 等更贴近自然语言的断言 DSL。上面后半段还演示了用 `an [...] should be thrownBy { ... }` 断言代码块会抛出指定异常。

=== 异常抛出

```scala
assertThrows[IllegalArgumentException] {
  divide(1, 0)
}
```

期待抛出这个异常

`assertThrows[异常类型] { ... }` 与上面的 `should be thrownBy` 作用相同：若代码块没有抛出该异常则测试失败；若成功捕获，`assertThrows` 还会返回这个异常对象，方便继续断言它的错误消息等属性。

=== ScalaCheck

```scala
forAll { (a: Int, b: Int) =>
  a + b == b + a
}

forAll { (x: Int) =>
  whenever(x > 0) {
    double(x) > x
  }
}
```

属性测试（property-based testing）不手工列举固定输入，而是让 ScalaCheck 自动生成大量满足类型与前置条件的输入去验证规律。`forAll` 声明要验证的通用性质；`whenever(x > 0)` 表示只把前提条件成立的输入纳入检验（前提不满足的样本会被丢弃并重新生成）。

/*
============================================================================
原文件乱码标题行存档（按要求逐字保留原文，不参与 Typst 渲染）
以下行均直接取自原文件：它们原本因 UTF-8 字节被按 GBK 方式解码而产生乱码，并且被错位放置
在无关代码块上方（最后一行原本混在上下文参数代码块内部）。正文已在对应位置补充清晰标题，
这里保留原始行本身，以满足“原文不被修改和删减”的要求。
============================================================================

== 鍑芥暟鏍煎紡
=== 鍛藉悕
== 鍙傛暟
=== 鍙彉鍙傛暟
=== 鎸囧畾鍙傛暟鍜岄粯璁ゅ弬鏁?
=== 鍖垮悕鍙傛暟
=== 閮ㄥ垎搴旂敤鍑芥暟
=== 鏌噷鍖?
= 妯″紡鍖归厤
== 鍩烘湰缁撴瀯
=== 鍙橀噺瀹氫箟 (瑙ｆ瀯璧嬪€?
=== for 琛ㄨ揪寮?
= 绫诲拰瀵硅薄
== 鏋勯€?
== 缁勫悎鍜岀户鎵?
=== 鎶借薄绫?
=== 鎵╁睍绫?
=== 缁熶竴璁块棶鍘熷垯
== 鏅€氱被
== 鐗硅川
=== 浣跨敤
= 绫诲瀷鍙傛暟鍖?
== 鍗忓彉
== 閫嗗彉
== 娉涘瀷涓婁笅鏂囧弬鏁?
== 鍖垮悕涓婁笅鏂囧弬鏁?
== 涓婁笅鏂囩晫瀹?
= 鎶借薄鎴愬憳
== 鍩虹鐢ㄦ硶
== 闄愬埗
== 鏀硅壇绫诲瀷
== 璺緞渚濊禆
== 鍒濆鍖?
= 鎵╁睍鏂规硶
== 鍩虹鐢ㄦ硶
== 娉涘瀷
== 鍏勫紵鍑芥暟
== 娉涘寲浠ｆ暟鏁版嵁绫诲瀷锛圙ADT锛?
== 鏂█
=== 鍩烘湰鐢ㄦ硶
=== AnyFlatSpec锛圔DD椋庢牸锛?
=== AnyFeatureSpec锛堥渶姹傞┍鍔級
=== Matchers DSL锛堟洿鑷劧璇█锛?
=== 寮傚父鎶涘嚭
== 娴嬭瘯
*/
