https://gpo.zugaina.org/

== 仓库和包

=== overlay

=== ebuild

=== 打包流程和工具

== 包管理器
=== 标志

- N: 新软件包（尚未安装）
- S: 安装到新 SLOT（多个版本并存）
- U: 更新（到另一版本）
- D: 降级（最佳版本似乎是较低的版本）
- r: 重新安装（因某种原因强制执行，可能是出于槽位或子槽位的原因）
- R: 替换（重新合并同一版本）
- F: 获取受限（必须手动下载）
- f: 获取受限（已经下载）
- g: 远程二进制软件包（自动从二进制软件包服务器下载）
- I: 交互式（需要用户输入）
- B: 被另一软件包阻塞（冲突尚未解决）
- b: 被另一软件包阻塞（冲突已自动解决）
- \#: package.mask
- \*: 缺少关键字
- \~: 不稳定关键字

=== 文件

记录配置之外的比较有用的文件位置：
- 仓库位置：/var/db/repos
- distfile 下载位置：/var/cache/distfile
- 默认配置：/usr/share/portage/config/sets/
- 用户指定的所有软件包列表：/var/lib/portage/world
- 用户指定的所有软件包集合：/var/lib/portage/world_sets
- 任务待恢复列表：/var/cache/edb/mtimedb
- 自动更新和备份配置文件的设置：/etc/dispatch-conf.conf
- 记录已合并的软件包及 emerge 的调用情况：/var/log/emerge.log
- 记录上一次调用 emerge 时的所有获取操作：/var/log/emerge-fetch.log

=== 其余工具

- emerge-webrsync: 拉取快照，方便快速安装
- emaint: 维护和检查的工具
- glsa-check: 安全公告
- fixpackages: 对已安装的包根据配置迁移和更新
- etc-update: 用于更新 etc 配置，其配置文件放在 /etc/etc-update.conf
- env-update: 读取 /etc/env.d 后自动生成 /etc/profile.env 和 /etc/ld.so.conf，接着使用 ldconfig 更新 /etc/ld.so.cache。变更只对新进程有效
- dispatch-conf: u 替换，z 删除，n 跳过，e 编辑，m 交互式合并，l 查看差异，t 切换新旧版本。配置文件在 /etc/dispatch-conf.conf
- regenworld: 根据 emerge.log 和已安装软件包，来重建 world

=== emerge

并不是严格按照 man 文档的格式说明操作和选项，只是按照我的习惯理解写。

==== 仓库同步和缓存维护

`--sync`: 更新在 repos.conf 合法的仓库
`--regen`: 检查并更新仓库中所有 ebuild 的依赖缓存，rsync 用户通常通过 `--sync` 更新缓存

==== 安装和更新
===== 操作

`--resume/-r`: 继续执行最近中止的安装，恢复好一个后可以继续使用恢复更早的，可以添加其他选项
`--update/-u`: 将软件包更新到可用的最佳版本

===== 选项
====== 安装行为

`--deep/-D`: 强制 emerge 考虑软件包的整个依赖树，并更新里面所有包
`--oneshot/-1`: 照常安装/升级指定软件包，但不把它登记为 @world 的直接目标
`--select/-w`: 将指定的软件包添加到 world 集合
`--noreplace/-n`: 跳过指定目标中已安装的软件包，可用于将软件包加入 world 而不重新安装
`--skipfirst`: 此选项仅在与 `--resume` 一起使用时有效。它会从待继续处理的列表中移除第一个软件包。将重新计算剩余软件包的依赖，并自动舍弃依赖未得到满足或被屏蔽的软件包。

====== 重新安装

`--changed-deps`: 如果一个安装包的依赖声明发生改变则重新安装
`--changed-deps-report`: 只报告依赖声明的改变不重装
`--changed-slot`: 如果已安装包构建后，其 ebuild 的 SLOT 元数据变了，就重新安装该包
`--changed-use/-U`: 让 emerge 替换那些构建完成后相应 ebuild 的依赖已发生变化的已安装软件包
`--emptytree/-e`: 重新安装目标软件包及其完整依赖树中的所有软件包，就好像当前没有安装任何软件包一样
`--newrepo`: 让 emerge 在软件包改由其他仓库提供时重新编译它
`--newuse/-N`: 让 emerge 将编译后 USE 标志发生变化的已安装软件包纳入处理范围
`--reinstall-atoms ATOMS`: 将匹配的软件包视为未安装，必要时重新安装，以空格分隔包名或槽位原子

====== 依赖重建

`--rebuild-if-new-slot`: 默认启用，安装较新槽位时重建可改用该槽位的 := 依赖包，以便清理旧槽位，同时启用 `--complete-graph`，不控制仅由子槽位变化触发的重建
`--rebuild-if-new-rev`: 从源码构建构建时依赖时，若尚未安装相同版本和修订号的依赖包，则重建依赖它的软件包
`--rebuild-if-new-ver`: 从源码构建构建时依赖时，若尚未安装相同版本的依赖包，则重建依赖它的软件包，忽略修订号
`--rebuild-if-unbuilt`: 构建时依赖从源码构建时，重建依赖它的软件包
`--rebuild-exclude ATOMS`: 不因构建时依赖重建规则而重建匹配的软件包，以空格分隔包名或槽位原子
`--rebuild-ignore ATOMS`: 构建时依赖重建规则不因匹配的依赖包而触发其他包重建，以空格分隔包名或槽位原子

====== 依赖选择

`--cycle-break`: 出现环形依赖后先临时改变 USE 标志构建一次打破环形依赖后用当前 USE 重新构建
`--onlydeps/-o`: 只安装指定软件包的依赖，跳过目标软件包本身
`--onlydeps-with-rdeps`: 使用 `--onlydeps` 时纳入运行时依赖，默认启用，设为 n 时只纳入构建时依赖
`--onlydeps-with-ideps`: 同时使用 `--onlydeps` 和 `--onlydeps-with-rdeps=n` 时纳入安装时依赖，默认禁用
`--with-test-deps`: 为指定目标纳入 test USE 条件下的依赖，即使 FEATURES 没有启用 test
`--accept-properties=ACCEPT_PROPERTIES`: 临时追加 ACCEPT_PROPERTIES 设置，使用 `-*` 可清除原有设置
`--accept-restrict=ACCEPT_RESTRICT`: 临时追加 ACCEPT_RESTRICT 设置，使用 `-*` 可清除原有设置
`--ignore-world`: 忽略 `@world` 及其依赖，`--complete-graph` 只检查指定目标的深层依赖，可能破坏其他已安装包的依赖，建议配合 `--ask`

====== autounmask

`--autounmask`: 根据需要自动解除对软件包的屏蔽并生成 package.use 设置的点文件
`--autounmask-backtrack`: 当 Portage 发现需要修改配置时，仍允许依赖求解器回溯，尝试其他方案
`--autounmask-write`: 将更改写入配置文件末尾或者目录字典序最后一个文件末尾
`--autounmask-continue` `--autounmask-wirte` 后继续安装，隐含 `--autounmask-backtrack=y`，建议和 `--ask` 使用避免系统损坏
`--autounmask-only`: 预览 autounmask 配置更改，不安装
`--autounmask-unrestricted-atoms`: 让 package.accept_keywords 和 package.unmask 规则尽可能使用 `>=` 而非 `=`。USE 和许可证默认使用 `>=`
`--autounmask-keep-{keepwords,masks}`: 禁止 autounmask 对 accept_keywords/unmask 的修改
`--autounmask-{license,use}`: 允许修改 license/use

====== 非安装

`--noconfmem`: 忽略受 CONFIG_PROTECT 保护的配置文件已处理记录，使相同配置每次都重新进入合并处理
`--quiet-build`: 构建输出只重定向到日志
`--keep-going`: 出错后尽可能继续执行
`--fail-clean`: 清理临时文件，不建议开启，方便查看失败原因
`--fetchonly/-f`: 只下载 USE 设置的内容，不安装
`--fetch-all-url/-F`: 只下载软件包所有内容，不安装
`--read-news`: 如果有未读新闻，则提示通过 eselect 阅读。除非启用了 `--ask`，否则此选项 不起作用。

==== 卸载和清理

`--deselect/-W`: 从 world 文件删除，下面的删除操作都包含这一步，可与使用 `--deselect=n` 阻止
`--clean`: 移除带有 slot 软件包中除最近安装之外的所有软件包
`--prune/-P`: 从系统中移除某个软件包除已安装的最高版本之外的所有版本
`--depclean/-c`: 根据 @world 集合构建完整依赖树，清理之外的软件包
`--unmerge/-C`: 强制删除
`--rage-clean`: 跳过倒计时的 `--unmerge`

==== 搜索

操作：
`--search/-s`: 在 ebuild 仓库搜索，默认不区分大小写，可以使用 `%` 来启用正则搜索
`--searchdesc/-S`: `-s` 之外还搜索描述字段，默认当成正则表达式

选项（以下均默认启用）：
`--fuzzy-search`: 启用模糊搜索，不支持正则
`--regex-search-auto`: 如果搜索字符串是有效正则表达式且符合 emerge 要求，自动启用正则表达式
`--search-index`: 开启索引搜索
`--search-similarity RERCENTAGE`: 模糊搜索最低相似度，默认 80

==== 本地操作

`--info`: 显示系统和软件包信息，供提交缺陷报告使用，可用 `--verbose` 显示更多信息
`--status`: 查看当前 emerge 进程正在构建的软件包状态
`--config`: 执行软件包安装后脚本
`--list-sets`: 列出可用的软件包集合

=== 选项

部分默认启用的选项不写入，放一些独立性比较高的选项。

==== root

`--config-root=DIR`: 设置 PORTAGE_CONFIGROOT 环境变量。
`--root=DIR`: 设置 ROOT 环境变量。
`--sysroot=DIR`: 设置 SYSROOT 环境变量。

==== 默认参数

`--ignore-default-opts`: 忽略 EMERGE_DEFAULT_OPTS

==== 交互和任务控制

`--ask/-a`: 询问是否确认执行
`--alert/-A`: 在计算好依赖后输出终端响铃字符提醒
`--ask-enter-invalid`: Enter 不当成合法输入
`--jobs/-j [JOBS]`: 指定同时构建或者卸载的软件包数量。如果给出此选项但不带参数，emerge 将不限制可同时运行的任务数；如果给出的参数为 0，emerge 会将任务数限制为处理器数量
`--load/-l [LOAD]`: 指定 emerge 平均载荷
`--jobs-tmpdir-require-free-gb[=GB]`: 指定启动额外的 emerge 任务前，PORTAGE_TMPDIR 必须具备的剩余容量。默认为 18 GiB
`--pretend/-p`: 不实际执行

==== 输出显示

`--alphabetical`: 把已启用的和未启用的 USE 分好组再排序显示
`--color`: 启用或禁用彩色输出。此选项会覆盖 NO_COLOR 和 NOCOLOR
`--columns`: 与 `--pretend` 一起使用时，将软件包名称、新版本和旧版本分列对齐显示，以便剪切和粘贴
`--circular-deps-report [ text | json ]`: 选择循环依赖报告的格式
`--quiet/-q`: 简化输出
`--verbose/-v`: 详情输出
`--nospinner`: 禁用依赖计算时的旋转进度指示器

==== 筛选和依赖

`--exclude/-X`: emerge 不会安装匹配的软件，用空格间隔选择多个软件包
`--nodeps/-O`: 不处理依赖，安装时隐含 `--backtrack=0`，也可与 `--prune` 一起跳过依赖检查
`--with-bdeps`: 将非必需的构建时依赖纳入依赖计算，源码安装时自动启用，使用二进制包时需显式启用，`--depclean` 默认启用以保留这些依赖，可用 n 覆盖

===== 二进制包
====== 安装

`--usepkgonly/--getbinpkgonly`: 只获取二进制包，会影响 `--binpkg` 开头的选项
`--usepkg/-k`: 有可用二进制包时优先使用 PKGDIR 中的包，隐含 `--with-bdeps=n`，可显式指定 y 纳入构建时依赖
`--usepkgonly/-K`: 只使用 PKGDIR 中的二进制包，所需二进制包不全则中止，依赖计算不使用 ebuild 仓库并忽略屏蔽信息，隐含 `--with-bdeps=n` 和 `--binpkg-respect-use=n`
`--getbinpkg/-g`: 从 binrepos.conf 或 PORTAGE_BINHOST 指定的服务器获取二进制包信息并用于依赖计算，隐含 `--usepkg/-k`
`--getbinpkgonly/-G`: 获取远程二进制包，本地与远程包不同时优先远程包，隐含 `--usepkgonly` 和 `--binpkg-respect-use=n`
`--nobindeps`: 启用 `--usepkg/-k` 时，仅对指定的原子或集合选用二进制包，依赖优先从源码构建，忽略命令行和 repos.conf 中的 usepkg-exclude/usepkg-include 设置
`--useoldpkg-atoms ATOMS`: 对匹配的软件包优先选用已有二进制包，即使存在更新的源码版本，以空格分隔包名或槽位原子
`--quickpkg-direct`: 直接将已安装包作为二进制包来源，来源为 / 时必须用 `--root=DIR` 指定目标根目录，来源目录在操作期间应保持不变，受保护配置文件由 QUICKPKG_DEFAULT_OPTS 控制，配置文件未被纳入时发出警告
`--quickpkg-direct-root=DIR`: 指定 `--quickpkg-direct` 的软件包来源根目录，默认为 /，操作期间应保持不变

====== 筛选

`--usepkg-exclude ATOMS`: 不使用匹配的二进制包，以空格分隔包名或槽位原子
`--usepkg-include ATOMS`: 只使用匹配的二进制包，以空格分隔包名或槽位
`--usepkg-exclude-live`: 不使用 live ebuild 的二进制包
`--getbinpkg-exclude ATOMS`: 不下载匹配的远程二进制包，本地包仍可使用，以空格分隔包名或槽位原子
`--getbinpkg-include ATOMS`: 只下载匹配的远程二进制包，本地包仍可使用，以空格分隔包名或槽位原子

====== 构建

`--buildpkg/-b`: 安装软件包的同时构建二进制软件包
`--buildpkgonly/-B`: 为所有处理的 ebuild 创建二进制软件包，而不实际合并这些软件包。前提构建时依赖已经在系统里了
`--buildpkg-exclude`: 以空格分隔的软件包原子列表，不为列表构建二进制软件包
`--pkg-format`: 指定生成二进制包的格式，可选 tar、rpm 或两者的组合

====== 重建

`--rebuilt-binaries`: 比较 BUILD_TIME，用重建过的二进制包替换已安装包，只使用二进制包并同时指定 `--update` 和 `--deep` 时自动启用
`--rebuilt-binaries-timestamp=TIMESTAMP`: 配合 `--rebuilt-binaries`，只考虑 BUILD_TIME 同时大于指定时间戳和已安装包构建时间的二进制包

=== gentoolkit

一个本地查找信息工具套件，非常好用。至少 `-h` 的输出比 emerge 像人类使用的工具了，所以我就在这里记录一下工具能干什么，不一一列举他们的选项

查询：
- equery: 对单个包的查询关系
- epkginfo: 等于 equery meta
- eshowkw: 显示软件包的不同架构的关键字状态
- euse: 查询 USE 标志和修改 USE

ebuild:
- ebump: 添加 ebuild 的修订号
- ekeywork: 修改 ebuild 的 KEYWORDS
- imlate: 比较架构之间或稳定与测试关键字覆盖情况
- merge-driver-ekeyword: Git 的专用合并驱动，帮助处理不同分支同时修改 ebuild KEYWORDS 时产生的合并冲突

杂项：
- eclean/eclean-dist/eclean-pkg: 清理缓存
- revdep-rebuild: 扫描可执行文件和共享库，找出缺失共享库导致的链接问题，确定所属软件包并使用 emerge 重建

=== portage-utils

第三个工具组了，由此可见 gentoo 包管理器前端设计的失败，真得一坨。

甚至有一堆功能都是十分相似的，不过 portage-utils 功能会更强大一点，不过我更喜欢 gentoolkit 的前端。所以我应该会两个都装，如果发现什么功能 gentoolkit 解决不了就是 portage-utils。

打包的话肯定要多使用 portage-utils 了。
