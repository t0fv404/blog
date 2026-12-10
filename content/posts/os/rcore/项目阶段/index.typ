#import "/typst/site.typ": template
#show: template.with(
  title: "Rcore 项目阶段",
  description: "超级不喜欢操作系统",
  date: datetime(year: 2026, month: 12, day: 4),
  // modified: datetime(year: 2026, month: 11, day: 12),
  category: "os",
  lang: "zh",
)

= Rcore 项目阶段

今年 Rcore 的项目阶段分成了五个选题：
+ Harness 支持自我迭代的操作系统
+ 移植 StarryOS 在 ESP-32 S31 最新板卡的 RISC-V32 移植
+ StarryOS 在应用的生态补全，ROS2 兼容移植和 AI 补全
+ 基于 TGOSKits / ArceOS 的实时调度扩展与 ESP32-P4 移植
+ 自由探索

我选择了项目四，因为我对第一个肯定不感兴趣，完全没有任何锻炼的说法。第三个虽然很新颖，很潮流，但是我不做具身智能。那么就剩 2 和 4 了。实际上就是分时操作系统和实时操作系统的选择，很明显第四个难度我觉得更大，而且我们去打比赛本身也要做分时操作系统，没必要重复学习。

== 准备资料

板卡：ESP32-P4

基线仓库：https://github.com/rcore-os/tgoskits

参考资料：
- 项目指南：https://opencamp.cn/os2edu/camp/2026fall/stage/10
- TGOSkit 文档：https://rcore-os.cn/tgoskits/docs/
- The Rust on ESP Book：https://narukara.github.io/rust-on-esp-book-zh-cn/
- esp-hal 1.0.0：https://developer.espressif.com/blog/2025/10/esp-hal-1/
- ESP32-P4X-C5-Function-EV-Board Docs：https://docs.espressif.com/projects/esp-dev-kits/zh_CN/latest/esp32p4/esp32-p4x-c5-function-ev-board/index.html
- 乐鑫官网：https://www.espressif.com/zh-hans/home
- ESPP4-A板卡官方仓库：https://github.com/SmartArduino/ESPP4-A

== 第一周

第一周主要是准备工作和阅读工作，我首先要把 arecOS 不懂的好好看看了解基线，学习 ESP32-P4 这个板卡的设计以及实时操作系统的内容。

=== 架构了解

它们把 ArceOS、StarryOS 和 Axvisor 放在 TGOSkit 一个工作项目，为了复用大量的 crate，但是 ArceOS 相对独立

我觉得应该从 rcore 学习方式去学习 arecos。同时把 arecos 前面的练习过一遍
