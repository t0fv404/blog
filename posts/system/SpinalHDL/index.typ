#import "/src/typst/site.typ": template
#show: template.with(
  title: "SpinalHDL",
  description: "品味和文档都是一流水平，唯一可惜的是不打算支持 Scala3",
  date: datetime(year: 2027, month: 1, day: 2),
  // modified: datetime(year: 2027, month: 1, day: 2),
  lang: "zh",
  category: "System",
)

= SpinalHDL
== 资源

仓库：https://github.com/SpinalHDL/SpinalHDL\
文档：https://spinalhdl.github.io/SpinalDoc-RTD/zh_CN/master/index.html\
API：https://spinalhdl.github.io/SpinalHDL/dev/spinal/index.html\
风味：https://spinalhdl.github.io/SpinalDoc-RTD/zh_CN/master/SpinalHDL/Getting%20Started/Scala%20Guide/coding_conventions.html\
社区交流：https://app.gitter.im/#/room/#SpinalHDL-CN_community:gitter.im\
模板：https://github.com/SpinalHDL/SpinalTemplateSbt\
教程和在线运行环境：https://github.com/SpinalHDL/Spinal-bootcamp\

参考项目：
- VexRiscv：https://github.com/SpinalHDL/VexRiscv
- VexiiRiscv（VexRiscv 的改进版）：https://github.com/SpinalHDL/VexiiRiscv
- NaxRiscv（乱序）

SpinalHDL 的文档特别优秀，我原本写了一大堆内容，现在全部删除，感觉没有必要，可以直接看文档。

== 风格

定义一个 `Bundle` 或 `Component` 时，最好将其声明为 `case class`。

在样例类中对 `Component`/`Bundle` 的参数进行分组通常是受欢迎的：
```scala
case class RgbConfig(rWidth: Int, gWidth: Int, bWidth: Int) {
  def getWidth = rWidth + gWidth + bWidth
}

case class Rgb(c: RgbConfig) extends Bundle {
  val r = UInt(c.rWidth bits)
  val g = UInt(c.gWidth bits)
  val b = UInt(c.bWidth bits)
}
```

== 注意点

- 电路是并行的
- 对同一个信号，最后一个赋值生效
- if 是用来决定生成电路的，when 是用来生成电路，spinal 是电路描述语言生成器
