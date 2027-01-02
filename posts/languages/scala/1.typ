
==== sealed 与完备性检查

用于限制类的继承结构，辅助编译器进行完备性检查。

- *语法*：在父类前加 `sealed`。
- *限制*：所有子类必须在*同一个文件*中定义。
- *作用*：若 `match` 未覆盖所有子类，编译器会发出警告。
- *压制警告*：` (selector: @unchecked) match { ... }`。

加上 `sealed` 后编译器能枚举出所有合法子类，从而检查 `match` 是否遗漏分支；不建议轻易用 `@unchecked` 压制警告，以免遗漏分支时只在运行时抛出 `MatchError`。
=== 作用域与变量遮挡

变量的可见范围由所在块决定，同时 Scala 允许内层作用域声明与外层同名的变量（遮挡，shadowing）。下面四条笔记分别说明了块作用域、遮挡、REPL 隐式作用域和函数局部变量的生命周期：

+ 定义在块里的变量只在该块中有效，内层块能访问外层变量，反之不行
+ 同一块里不能重复定义同名变量，内层可以定义与外层同名变量 → 叫做“遮挡”（shadowing），Scala 允许遮挡，但 Java 不允许
+ REPL 每行都是新的隐式作用域
+ 每次调用函数，局部变量都会重新创建，局部变量只属于当前调用，不共享

= 工具链

scalac 编译器

scala 官方repl

#link("https://ammonite.io/")[amm] 更好的repl

sbt、mill 构建工具

scalafmt 代码格式化

metals 语言服务器

== 编译器

=== jvm

#tablem[
| 选项                             | 说明                           |
| :------------------------------: | :----------------------------: |
| `-java-output-version 8/9/10/11` | 指定生成兼容的 Java 版本字节码 |
| `-usejavacp`                     | 使用 Java 的 classpath         |
| `-J<flag>`                       | 传递参数给 JVM                 |
| `-D<key=value>`                  | 传递系统属性给 JVM             |
]

=== 语言特性控制

#tablem[
| 选项                                 | 作用                               | 典型用途                  |
| :----------------------------------: | :--------------------------------: | :-----------------------: |
| `noAutoTupling`                      | 禁止自动元组化                     | 强制函数参数匹配更严格    |
| `dynamics`                           | 允许继承 `scala.Dynamic`           | 实现动态调用（如 DSL）    |
| `unsafeNulls`                        | 启用不安全 null（弱化 null 安全）  | 与 Java 互操作            |
| `postfixOps`                         | 允许后缀操作符（如 `x toString`）  | 兼容旧代码（不推荐）      |
| `strictEquality`                     | 启用严格相等类型检查               | 提高类型安全              |
| `implicitConversions`                | 允许隐式转换（无警告）             | 旧库兼容                  |
| `adhocExtensions`                    | 允许临时扩展方法                   | 扩展已有类型              |
| `experimental.namedTypeArguments`    | 允许命名类型参数                   | 提高泛型可读性            |
| `experimental.genericNumberLiterals` | 允许泛型数字字面量                 | 数值库开发                |
| `experimental.macros`                | 允许 Scala 2 宏                    | 兼容旧宏                  |
| `experimental.dependent`             | 启用依赖方法类型                   | 高级类型编程              |
| `experimental.erasedDefinitions`     | 允许 erased 定义                   | 性能优化                  |
| `deprecated.symbolLiterals`          | 允许 `'symbol` 语法                | 旧 Scala 2 代码（已弃用） |
| `experimental.saferExceptions`       | 更安全异常机制                     | 类型安全异常              |
| `experimental.pureFunctions`         | 启用纯函数检查                     | 捕获检查                  |
| `experimental.captureChecking`       | 启用捕获检查                       | 资源安全                  |
| `experimental.separationChecking`    | 启用分离检查（需 captureChecking） | 更严格安全模型            |
| `experimental.into`                  | 允许 `into` 参数修饰符             | 类型转换控制              |
| `experimental.modularity`            | 启用模块化实验特性                 | 模块系统探索              |
| `experimental.packageObjectValues`   | 允许 package object 作为值         | 高级元编程                |
]

推荐开启：strictEquality，adhocExtensions

=== Scala3 和 2

#tablem[
| 选项          | 说明                    |
| :-----------: | :---------------------: |
| `-new-syntax` | 强制使用 Scala 3 新语法 |
| `-old-syntax` | 强制使用旧语法          |
| `-indent`     | 使用缩进语法            |
| `-no-indent`  | 使用传统 `{}` 语法      |
]

=== 版本和代码来源

#tablem[
| 选项                    | 作用                       |
| :---------------------: | :------------------------: |
| `-source 3.x`           | 指定语法版本，注意feture   |
| `-source 3.x-migration` | 升级提示模式               |
| `-rewrite`              | 自动改代码，配合-migration |
| `-sourcepath`           | 指定源码目录               |
| `-sourceroot`           | 指定项目根目录             |
]

=== 去符号

TASTy = Typed Abstract Syntax Tree（带类型的抽象语法树），它是 Scala 3 编译器保存的“带完整类型信息的程序结构”。Scala 3 会把 *带完整类型信息的 AST 保存到 class 文件中*。

`-from-tasty` 可以从 `.tasty` 文件重新编译。

=== 输出

#tablem[
| 选项              | 说明                                                 |
| :---------------: | :--------------------------------------------------: |
| `-explain`        | 更详细的错误解释                                     |
| `-explain-cyclic` | 更详细地解释循环引用错误                             |
| `-print-lines`    | 显示源码行号                                         |
| `-print-tasty`    | 打印 tasty 信息                                      |
| `-color`          | 彩色输出（always / never）                           |
| `@file`           | 从文件读取参数                                       |
| `-feature`        | 当使用需要显式导入的语言特性时，发出警告并显示位置。 |
]

=== 神秘用法

scalac 可以开启实验性语言特性

scalac 可以把 scala 编译成 js

== mill

=== 声明式配置 (YAML)

简单项目，仅需设置依赖和版本

```yaml
# build.mill.yaml
= build.mill.yaml
extends: ScalaModule
scalaVersion: 3.8.1
mvnDeps:
  - com.lihaoyi::scalatags:0.13.1  # :: 表示 Scala 依赖
  - com.lihaoyi::mainargs:0.7.8

# 子模块
# test/package.mill.yaml
= 瀛愭ā鍧?// # test/package.mill.yaml
extends: [build.ScalaTests, TestModule.Utest]
mvnDeps:
  - com.lihaoyi::utest:0.9.1
```

#tablem[
| 配置键         | 说明                               | 示例                                                         |
| :------------: | :--------------------------------: | :----------------------------------------------------------: |
| `extends`      | 继承的模块类型                     | `ScalaModule`, `SbtModule`, `ScalaTests`, `TestModule.Utest` |
| `scalaVersion` | Scala 版本                         | `"3.8.1"`, `"2.13.16"`                                       |
| `mvnDeps`      | Maven 依赖（支持 `::` Scala 语法） | `com.lihaoyi::scalatags:0.13.1`                              |
| `moduleDeps`   | 模块间依赖（同项目）               | `[bar]`, `[build.bar]`                                       |
| `jvmVersion`   | 指定 JVM 版本运行                  | `zulu:21`, `system`                                          |
]



=== 可编程配置

mill 用 scala 做配置语言。

Mill 的一切构建于两个概念之上：

1. *Tasks（任务）*：对应 Scala 中的 `def` 方法
2. *Modules（模块）*：对应 Scala 中的 `object` 对象

用到相关功能记录
