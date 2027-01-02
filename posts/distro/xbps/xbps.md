这是一篇非常详尽的 Void Linux `xbps-src` 打包教程。以下是全文的中文翻译：

---

# 打包 j4-dmenu-desktop

**目录**

*   我们为什么要关心包管理？
*   更好的方法
*   到底什么是软件包？
*   在开始之前……
    *   质量要求
    *   是否已经被打包了？
*   xbps-src
    *   void-packages 的结构
    *   xbps-src 的基本用法
    *   模板简介（又名 j4-dmenu-desktop 的回归）
        *   一些进展
    *   构建阶段
        *   一些进展
    *   当前工作目录 (CWD)
        *   wrksrc
    *   Destdir (目标目录)
    *   Prefix (前缀)
    *   总结
*   改进模板
    *   什么是交叉编译？
    *   交叉编译是如何工作的？
    *   构建风格 (Build styles)
    *   如何交叉编译？
        *   一些进展
    *   下载源码
    *   distfiles (分发文件)
    *   依赖关系
        *   一些进展
    *   版本和 distfiles
    *   检查 (Checks)
    *   当构建系统损坏时……
        *   vsed
        *   补丁 (Patches)
    *   代码规范检查 (Linting)
    *   总结
    *   下一步？

---

### 注意

本节 `xbps-src` 打包教程重点介绍如何打包 `j4-dmenu-desktop` 的 **r2.18** 版本。在编写本教程时，这是最新发布的版本，但此后它已被 r3.0 版本取代，新版本解决了本教程中讨论的许多问题。

正如本教程介绍中所述，当你阅读本文时，教程中讨论的具体软件包可能已经过时。但是，这里**故意**选择打包 r2.18 版本。这个版本展示了 `xbps-src` 的许多有用功能，这些功能有助于修复上游软件包的问题。

---

你听说过一个很酷的程序叫 `j4-dmenu-desktop`，这是一个使用 `dmenu` 的桌面菜单，你想试用一下。为此，你必须：

1.  下载它，
2.  构建它，以及
3.  安装它。

你阅读了他们的 README，并得出了以下流程来完成此操作：

```bash
git clone https://github.com/enkore/j4-dmenu-desktop.git
cd j4-dmenu-desktop
# 设置构建目录 (这是 CMake 特有的步骤)
mkdir build
cd build
# 配置 j4-dmenu-desktop
cmake ..
# 构建
make
# 将 j4-dmenu-desktop 安装到系统目录
sudo make install
```

一切顺利，一切正常。但是这种方法有一些缺点。

### 我们为什么要关心包管理？

`sudo make install` 可以做很多事情。它可以将可执行文件安装到系统中（这就是我们运行它的原因），它可以安装 `j4-dmenu-desktop` 所需的一些库，它可以安装配置文件、文档、Shell补全脚本、示例等。你应该跟踪所有已安装的文件。

为什么要跟踪它们？假设你试用了 `j4-dmenu-desktop`，但对它的功能不满意，所以你想卸载它。你必须对每个已安装的文件运行 `sudo rm`。如果你不太在乎彻底卸载，你可能只会选择 `rm` 可执行文件。`j4-dmenu-desktop` 的其余文件将留在那里。它们仍将被安装，但未被使用。这会浪费你的存储空间，例如，如果 `j4-dmenu-desktop` 像某些程序一样包含大量预生成的文档集合。

但是，假设你很勤奋，知道要删除哪些文件。尽管如此，在系统目录中使用 `sudo rm` 到处乱逛并不是最好的主意。一个拼写错误，一个考虑不周的通配符，你就可能搞坏你的系统。

让我们考虑另一种情况。你试用了 `j4-dmenu-desktop`，并对其功能感到敬畏，所以你甚至没想过要卸载它。但是新版本发布了。你毫不犹豫地克隆了新版本，并重新执行了上面的下载、构建和安装过程。

但是新版本安装到系统的文件集可能与旧版本不同。可能会增加一些文件，也可能缺少一些文件。这意味着你也必须跟踪这些文件。你还应该删除旧版本中有但新版本中不再有的文件。这些文件不会被新安装覆盖，所以它们还是会坐在那里。

如果你是一个更有知识的 Linux 用户，你可以为 `j4-dmenu-desktop` 设置一个单独的 `destdir`（安装目标目录）。你必须将其添加到 `$PATH` 并可能需要处理共享库。这很麻烦。

假设你对 `j4-dmenu-desktop` 感到非常惊讶，以至于你急于告诉你的朋友和同事。他们自然也想尝试一下。但是程序可能很大，构建可能需要几个小时，其构建系统可能复杂且繁琐。所有这些问题都是可以避免的，因为你的朋友只需要可执行文件（以及共享库 + 可能的一些补充数据文件，如 `/etc/` 配置）。你已经拥有了所有这些，你只需要把它们发送给他们。他们不需要源代码。

这意味着你（再次）必须知道 `j4-dmenu-desktop` 安装了哪些文件才能知道要发送什么，并且出于同样的原因，他们也必须跟踪它。

但是他们设法用你提供的构建安装了它。但是有一个小问题：它无法运行！它缺少依赖项。但是缺哪些呢？没人知道。

如果有一个更好的方法就好了……

### 更好的方法

这就是我们需要包管理的原因。每个软件包都拥有自己的文件并跟踪它们。这意味着完全删除一个软件包就像运行以下命令一样简单：

```bash
sudo xbps-remove j4-dmenu-desktop
```

因为软件包拥有它的文件，它可以验证它们的状态。假设你意外修改了一些 `j4-dmenu-desktop` 文件。如果你注意到了，你可以卸载并重新安装它。但是，你可能甚至没有注意到。

包管理器可以检查软件包的状态，并且可以打印所有与软件包不匹配的文件名。这是通过 `xbps-pkgdb` 完成的。它还可以检测丢失的文件。

你可以使用 `xbps-query -f` 查看软件包提供了哪些文件：

```bash
> xbps-query -Rf j4-dmenu-desktop
/usr/bin/j4-dmenu-desktop
/usr/share/man/man1/j4-dmenu-desktop.1
```

到目前为止我部分忽略的包管理的另一个非常重要的方面是依赖关系。每个软件包都维护着它的依赖列表。你可以使用 `xbps-query -x` 查询它们：

```bash
> xbps-query -Rx j4-dmenu-desktop
libstdc++>=4.4.0_1
libgcc>=4.4.0_1
glibc>=2.32_1
```

你无法<sup>1</sup>在没有依赖项的情况下安装软件包，因此不会发生损坏。

---

### 到底什么是软件包？

要能够打包，你不一定非要了解 XBPS 的内部结构，但了解一下还是很有趣的。随意跳过本节。

XBPS 软件包通常是一个以 `.xbps` 结尾的文件。它们由 `xbps-*` 实用程序管理，主要是 `xbps-install`。软件包被下载到 `/var/cache/xbps`。

软件包经过签名和校验和计算，以防止篡改并验证真实性。签名通常包含在与软件包同名但末尾添加了 `.sig` 或较新的 `.sig2` 的文件中。

`.xbps` 文件（像大多数其他“复杂”的文件格式一样）只是一个伪装的归档文件。在撰写本教程时，主要使用的是 `tar zstd` 归档，但 XBPS 支持多种格式。你可以简单地运行 `tar -xf /var/cache/xbps/j4-dmenu-desktop-2.18_3.x86_64.xbps`（如果你已经下载了它）。

例如，`j4-dmenu-desktop` 的软件包看起来像这样：

```text
.
├── files.plist
├── props.plist
└── usr
    ├── bin
    │   └── j4-dmenu-desktop
    └── share
        └── man
            └── man1
                └── j4-dmenu-desktop.1
```

`files.plist` 包含软件包中的文件列表，`props.plist` 包含软件包元数据（版本、主页……）。它们都是 plist 格式，源自 XML。

如果你想检查软件包的单个文件，你不必解压它们。你可以使用：

```bash
xbps-query -R --cat /usr/share/man/man1/j4-dmenu-desktop.1 j4-dmenu-desktop
```

归档文件可以包含额外的特殊文件，如 `INSTALL` 和 `REMOVE`。我不涵盖这些，请阅读手册以获取更多信息。

软件包的集合称为仓库 (Repository)。官方仓库在这里描述。

仓库由其 `repodata` 文件特征化。它被命名为 `<架构>-repodata`。Repodata 文件本地保存在 `/var/db/xbps/`。它们包含仓库中所有软件包的元数据。

它们（再次）是 `tar zstd` 归档。它们包含两个文件：`index.plist` 和 `index-meta.plist`。`index-meta.plist` 包含公钥。`index.plist` 包含仓库中所有软件包的元数据。

Repodata 由 `xbps-rindex` 管理。

---

### 在开始之前……

#### 质量要求

本节主要针对想要将软件包贡献给 `void-packages` 的人。如果你只想自己使用软件包而不打算发布，可以忽略本节。

在我开始描述 `xbps-src` 之前，我必须提到质量要求。并非所有的软件包都会被接受。所有新软件包必须满足软件包要求。

软件包要求可以在 CONTRIBUTING 文件的“软件包要求”部分找到。

即：没有发布版本或标签的软件、加密货币软件包、浏览器分叉、简单的 Shell 脚本、主题、预构建的二进制包等很可能不会被接受。我建议你完整阅读上面链接的要求。

#### 是否已经被打包了？

你应该检查它是否已经被打包，是否已经有一个提供该软件包的 Pull Request (PR) 正在开启，或者是否有人已经打包过但被拒绝或放弃了。如果已经有一个 PR 但被放弃了，你可以基于它来构建你的软件包，这将节省你的时间。

---

### xbps-src

现在，我们真正开始了。

首先，你需要克隆 `void-packages` 仓库。CONTRIBUTING 推荐使用 SSH。这需要设置好才能工作。如果你设置了 SSH，你可以使用以下命令克隆仓库：

```bash
git clone git@github.com:void-linux/void-packages.git
```

如果你不想设置 SSH 密钥，可以使用 HTTPS 克隆：

```bash
git clone https://github.com/void-linux/void-packages.git
```

这个 git 仓库包含构建 XBPS 软件包<sup>2</sup>所需的一切，以及官方仓库中软件包的模板集合。

如果你有其他包管理器的经验，我要指出 `void-packages` 将所有软件包模板保存在一个仓库中（不像 AUR 那样每个软件包一个仓库）。

因此仓库非常大。在撰写本文时，有 189,334 次提交历史。这是一个巨大的提交量。

在写这篇教程时，克隆这个仓库在我的笔记本上花了 15 分钟。它有 626 MB。

有更快的克隆方法，但这种方法应该是首选。

在等待克隆时，你可以了解更多关于 `void-packages` 的信息：

#### void-packages 结构

这是 `void-packages` 的目录层级结构：

```text
 /void-packages
    |- xbps-src
    |- common
    |- etc
    |- srcpkgs
    |  |- <软件包名称>
    |     |- template (模板)
    |
    |- hostdir
    |  |- binpkgs ...
    |  |- ccache ...
    |  |- distcc-<架构> ...
    |  |- repocache ...
    |  |- sources ...
    |
    |- masterdir-<架构>
    |  |- builddir -> ...
    |  |- destdir -> ...
    |  |- host -> 绑定挂载自 <hostdir>
    |  |- void-packages -> 绑定挂载自 <void-packages>
```

这里有一个更图形化和简化的版本，展示了 `j4-dmenu-desktop`, `bat`, `oniguruma` 和 `rofimoji` 软件包：
*(此处省略原文的 ASCII 树状图，文字描述已涵盖关键结构)*

最重要的部分是 `xbps-src`。它是一个 Bash 脚本，使用 XBPS 来构建和打包程序。

`srcpkgs` 目录包含 `xbps-src` 用来构建软件包的所有模板。模板包含软件包的元数据和构建说明。

`hostdir` 目录有两个主要用途：它存储源码归档（或其他必须为软件包下载的文件），并且它存储构建好的 `.xbps` 软件包。

源码归档存储在 `hostdir/sources/<软件包名称>-<版本>/` 中。这受 `distfiles` 变量影响（稍后解释）。

生成的 `.xbps` 软件包将最终出现在 `hostdir/binpkgs` 中，或者如果你处于自定义 git 分支（非 master）上，则出现在 `hostdir/binpkgs/<分支名>` 中。

但最重要的目录是 `masterdir-<架构>`（从现在起，我将假设你的计算机是 x86_64，并像上面的图表一样将其称为 `masterdir-x86_64`<sup>3</sup>）。软件包是在其中构建的。它与计算机的其余部分隔离。它包含一个适用于 chroot 的小型 Void Linux 安装（不包含内核，不包含固件，不包含用户实用程序）。它安装了 `base-chroot` 基础包<sup>4</sup>（普通的 Void Linux 系统安装的是 `base-system`）。

软件包的源码将被解压（或通过其他方式放入）到 `masterdir-x86_64/builddir/<软件包名称>-<版本>/`，它会将构建的可执行文件和补充文件安装到 `masterdir-x86_64/destdir/<软件包名称>-<版本>`，就像安装到 `/` 一样。这被称为“伪目标目录 (fake destdir)”，大多数主要构建系统都支持它。例如，如果一个程序通常安装到 `/usr/bin/j4-dmenu-desktop`，它将被安装到 `builddir/destdir/j4-dmenu-desktop-2.18/usr/bin/j4-dmenu-desktop`（相对于 `masterdir-x86_64/`）。

`xbps-src` 要求安装的文件位于 masterdir 中，以便知道哪些文件属于该软件包。

这信息量很大。吸收这些信息的最好方法是练习编写模板。但首先，我们需要知道如何构建一个软件包：

#### xbps-src 的基本用法

要构建软件包，必须安装 masterdir。你可以使用此命令引导 (bootstrap) masterdir：

```bash
./xbps-src binary-bootstrap
```

这会在 `masterdir-x86_64` 中安装一个最小版本的 Void Linux。在我的笔记本上这大约需要两分钟。

然后你可以在 `void-packages` 中构建软件包：

```bash
./xbps-src pkg <软件包名称>
```

你可以使用以下命令安装构建好的软件包：

```bash
sudo xi -f <软件包名称>
```

（`xi` 实用程序由 `xtools` 软件包提供。）

> **信息**
>
> 当以普通用户身份运行 `xi` 时，它会使用 `sudo`、`doas` 或 `su`（按此顺序）提升自身权限。这意味着你可以省略上面的 `sudo`。

如果软件包构建失败，文件仍会保留在原处以供检查。你应该运行：

```bash
./xbps-src clean
```

以清理 `builddir`、`destdir` 并从 masterdir 中删除已安装的依赖项。

正如故障排除页面中所述，在调试失败的构建时，你应该经常运行 `./xbps-src clean`。

> **提示**
>
> 顺便说一句，这非常有用。如果 `xbps-src` 构建失败，你总是可以查看 `masterdir-x86_64/builddir/<软件包名称>-<版本>`，找到处于 `xbps-src` 失败时状态的软件包。

#### 模板简介（又名 j4-dmenu-desktop 的回归）

> **警告**
>
> `j4-dmenu-desktop` 已经在 `void-packages` 中打包了。如果你想跟着做，你必须删除它。你可以通过运行以下命令删除它：
>
> `rm -r srcpkgs/j4-dmenu-desktop`

让我们来打包 `j4-dmenu-desktop`。

你可能还记得之前的构建步骤：

```bash
git clone https://github.com/enkore/j4-dmenu-desktop.git
cd j4-dmenu-desktop
# 设置构建目录 (这是 CMake 特有的步骤)
mkdir build
cd build
# 配置 j4-dmenu-desktop
cmake ..
# 构建
make
# 将 j4-dmenu-desktop 安装到系统目录
sudo make install
```

我们只需要把它放进一个模板里，我们就完成了<sup>5</sup>。

模板包含软件包的元数据和 `xbps-src` 构建软件包的指令。

`xnew` 用于制作新模板。`xnew` 不是 `void-packages` 的一部分，它来自 `xtools` 软件包。`xtools` 包含许多用于构建软件包和使用 Void Linux 的有用实用程序。安装它：

```bash
sudo xbps-install -S xtools
```

像这样创建一个新模板：

```bash
xnew j4-dmenu-desktop
```

如果你想跟着打包 `j4-dmenu-desktop`，请确保你已经如本节开头所述删除了 `srcpkgs/j4-dmenu-desktop`。

`xnew` 将在你的编辑器中打开 `srcpkgs/j4-dmenu-desktop/template`（你可以用 `$EDITOR` 或 `$VISUAL` 设置你的编辑器）并预填一些变量：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=
revision=1
#archs="i686 x86_64"
#build_wrksrc=
build_style=gnu-configure
#configure_args=""
#make_build_args=""
#make_install_args=""
#conf_files=""
#make_dirs="/var/log/dir 0755 root root"
hostmakedepends=""
makedepends=""
depends=""
short_desc=""
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage=""
#changelog=""
distfiles=""
checksum=badbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadb
```

此模板将包含 `xbps-src` 构建你的软件包的指令。

模板（像 `xbps-src` 一样）是一个 Bash 脚本。模板由 `xbps-src` source（加载），所以它们不包含 shebang。

`xbps-src` 期望在模板中设置一些变量。所有模板都应包含 `pkgname`、`version`、`revision`、`short_desc`、`maintainer`、`license` 和 `homepage`。

大多数这些变量包含软件包的元数据。这是它们的解释：

*   **pkgname** = 软件包的名称
    *   为软件包选择名称有时很棘手。它应遵循上游名称。如果你不确定，请阅读 Void 的软件包命名约定。

*   **version** = 软件包的版本；它不能包含连字符或下划线，并且至少需要一个数字。
    *   版本不应包含不必要的字符：
        *   **坏**: `version=r2.18` 或 `version=v0.24.0`
        *   **好**: `version=2.18` 或 `version=0.24.0`
    *   但所有规则都有例外。我最近看到一个软件包使用字母作为版本控制（1.6.2, 1.6.2b, 1.6.2c...）。对于这个特定的软件包，字母当然应该包含在版本中，因为它们对于区分版本是必要的。还有传说中的 `font-adobe-source-code-pro-2.038R~ro+1.058R~it+1.018R~VAR_1`。这个包的 `pkgver` 太长了，以至于破坏了一些 XBPS 实用程序的 UI（但这只是视觉上的）。

*   **revision** = 软件包的修订版；有时可能需要在不更改版本的情况下更新软件包（这就是所谓的“revbump”）；当当前打包的程序版本需要修复时，这很有用。
    *   软件包的 `pkgver` 由 `${pkgname}-${version}_${revision}` 组成。例如 `j4-dmenu-desktop-2.18_3`。你可以看到，`revision` 是与 `version` 一起指定的。
    *   新软件包应始终为 `revision=1`。

*   **build_style** = 我们稍后再谈这个。

*   **hostmakedepends, makedepends, depends** = 软件包的不同类型的依赖项；我们稍后再谈这个。

*   **short_desc** = 软件包的简短描述；最多 72 个字符，不得以冠词开头，并且应该以大写字母开头：
    *   **坏**: `short_desc="A desktop menu"` 或 `short_desc="desktop menu"`
    *   **好**: `short_desc="Desktop menu"`
    *   描述应该简洁（这就是它被称为 `short_desc` 的原因）：
        *   **坏**: `short_desc="This is a desktop menu"`
        *   **坏**: `short_desc="Desktop menu with support for dmenu-compatible menu programs"`
    *   `short_desc` 的一个好选择是 GitHub 简短描述（如果打包的项目有的话）：
    *   (这里的“A”冠词必须被删除。)

*   **maintainer** = 你；`xnew` 使用 git 预填此字段，所以你不需要更改它。

*   **license** = 这必须是一个 SPDX 标识符。
    *   **提示**: 识别许可证有时很困难。有一些程序专门用于识别项目的许可证。其中一些可以返回 SPDX 标识符。你可以在 `awesome-ospo` 找到列表。
    *   `j4-dmenu-desktop` 根据 GNU General Public License version 3 or later 许可，这对应于 `GPL-3.0-or-later` SPDX 标识符。
    *   如果你不想在线查找许可证，Void Linux 提供了 `spdx-licenses-html`、`spdx-licenses-json`、`spdx-licenses-list` 和 `spdx-licenses-text` 软件包。`spdx-licenses-list` 是 `xtools` 的依赖项，所以你已经安装了它。
    *   **读者练习**: `spdx-licenses-list` 把许可证列表放在哪里？
    *   **答案**: (通常在 `/usr/share/spdx-licenses-list/`)
    *   一个项目可以有多个许可证。发生这种情况时，应使用 SPDX 许可证表达式。（例如：`MIT OR Apache-2.0`, `MIT AND (LGPL-2.1-or-later OR BSD-3-Clause)`）。
    *   **注意**: `void-packages` 过去使用逗号（“, ”）来分隔许可证。现在不鼓励这样做。遇到旧的逗号分隔格式应将其转换（旧示例：`GPL-3.0-or-later, custom:Hugware`）。

*   **homepage** = 项目的主页；通常链接到 GitHub/GitLab 等仓库就足够了（如果项目没有自定义网站）。

*   **distfiles** = 项目源码；我们稍后再谈这个。

*   **checksum** = `distfiles` 的 sha256sum。

*   **changelog** = 项目的（最好是纯文本）变更日志；它是可选的，并非所有软件包都有。
    *   如果项目在其仓库中有 `CHANGELOG` 或 `CHANGELOG.md`（或类似的东西），你应该在 `changelog` 中链接它，但你应该链接到纯文本版本。GitHub 有一个按钮可以做到这一点：“Raw”按钮。
    *   然后你可以复制链接。
    *   **坏**: `https://github.com/enkore/j4-dmenu-desktop/blob/develop/CHANGELOG`
    *   **好**: `https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG`

我们需要收集关于 `j4-dmenu-desktop` 的所有这些信息才能打包它。

我们将打包 `j4-dmenu-desktop` 的 **2.18** 版本（见前注）。它的 `short_desc` 是 `Fast desktop menu`，`maintainer` 已预填，`j4-dmenu-desktop` 的 `license` 是 `GPL-3.0-or-later`，它的 `homepage` 是 `https://github.com/enkore/j4-dmenu-desktop`，它的 `changelog` 是 `https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG`。这是我们要的全部信息。

#### 一些进展

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
#archs="i686 x86_64"
#build_wrksrc=
build_style=gnu-configure
#configure_args=""
#make_build_args=""
#make_install_args=""
#conf_files=""
#make_dirs="/var/log/dir 0755 root root"
hostmakedepends=""
makedepends=""
depends=""
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
# 我们已经取消注释 changelog 变量。
changelog="https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG"
distfiles=""
checksum=badbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadbadb
```

我们不需要任何注释掉的变量。我们也不需要 `build-style`、`distfiles` 和 `checksum`（或者我们需要吗？伏笔）。

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
hostmakedepends=""
makedepends=""
depends=""
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
changelog="https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG"
```

我保留了 `hostmakedepends`、`makedepends` 和 `depends` 变量。我们稍后会填写这些。

看起来很简洁。现在，我们只需要添加构建指令。为此，我们需要构建阶段。

#### 构建阶段

一个 `xbps-src` 构建有 10 个阶段：
`setup` -> `fetch` -> `extract` -> `patch` -> `configure` -> `build` -> `clean` -> `check` -> `install` -> `pkg`

（斜体阶段对于编写模板不太重要。）

几乎所有阶段都有一个 `pre_<阶段>()` 和一个 `post_<阶段>()` 函数。这些在所述阶段之前和之后执行。阶段本身是 `do_<阶段>()` 函数。以下是可以在模板中覆盖的所有阶段：

`pre_fetch()`, `do_fetch()`, `post_fetch()`
`pre_extract()`, `do_extract()`, `post_extract()`
`pre_patch()`, `do_patch()`, `post_patch()`
`pre_configure()`, `do_configure()`, `post_configure()`
`pre_build()`, `do_build()`, `post_build()`
`do_clean()`
`pre_check()`, `do_check()`, `post_check()`
`pre_install()`, `do_install()`, `post_install()`

只有 `do_install()` 函数是强制性的，所有其他函数都是可选的。

我总结一下重要的几个：

*   **fetch** - 下载源码归档
*   **extract** - 解压它
*   **patch** - 应用补丁
*   **configure** - 运行构建的配置阶段（并非所有构建系统都有）
*   **build** - 运行构建的构建阶段
*   **check** - 检查程序
*   **install** - 将项目安装到 `destdir`

你可以在手册这里和这里阅读其余内容。

#### 一些进展

这是最初的构建步骤：

```bash
git clone https://github.com/enkore/j4-dmenu-desktop.git
cd j4-dmenu-desktop
# 设置构建目录 (这是 CMake 特有的步骤)
mkdir build
cd build
# 配置 j4-dmenu-desktop
cmake ..
# 构建
make
# 将 j4-dmenu-desktop 安装到系统目录
sudo make install
```

现在，我们将它们合并到模板中：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
hostmakedepends=""
makedepends=""
depends=""
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
changelog="https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG"

do_fetch() {
    git clone https://github.com/enkore/j4-dmenu-desktop.git
    cd j4-dmenu-desktop
}

do_configure() {
    mkdir build
    cd build
    cmake ..
}

do_build() {
    make
}

do_install() {
    sudo make install
}
```

这是一个很好的开始，但需要一些修改。首先，masterdir 是一个隔离的系统。其默认用户已经拥有所需的权限，因此不需要 `sudo`。

其次，此模板失败了，因为 `git` 和 `cmake` 没有安装在 `masterdir-x86_64` 中。正如我之前提到的，masterdir 是最小化的，开箱即用的东西很少。两者都必须作为依赖项添加到 `hostmakedepends` 中。（为什么是 `hostmakedepends` 而不是 `makedepends` 或 `depends`，稍后解释。）

第三，`$CWD`（当前工作目录）可以更好地利用。你可能想知道模板的当前工作目录在哪里。答案取决于函数。

#### CWD (当前工作目录)

以下是用于演示的重要目录：

```text
void-packages
├── srcpkgs
│   └── j4-dmenu-desktop
│       └── template
├── masterdir-x86_64
│   ├── builddir
│   │   └── j4-dmenu-desktop-2.18
│   │       ├── CMakeLists.txt
│   │       ├── README.md
│   │       ├── src
│   │       └── ...
│   └── destdir
│       └── j4-dmenu-desktop-2.18
│           ├── rdeps
│           ├── shlib-requires
│           └── usr
│               └── ...
...
```

*   `pre_fetch()`、`pre_extract()` 和 `do_clean()` 在 `<masterdir>` 即 `masterdir-x86_64/destdir/` 中执行。
*   `do_fetch()` 和 `post_fetch()` 在 `XBPS_BUILDDIR` 中执行。`XBPS_BUILDDIR` 是由 `xbps-src` 设置的特殊变量，不应被覆盖。它被设置为 `<masterdir>/builddir`，这里是 `masterdir-x86_64/builddir/`。
*   `do_extract()` 到 `do_patch()`（4 个阶段）在 `wrksrc` 中执行。
*   `post_patch()` 到 `post_install()`（14 个阶段）如果定义了 `build_wrksrc` 则在其中执行，否则在 `wrksrc` 中执行。

我们可以看到，大多数阶段都是在 `$CWD` 为 `$wrksrc` 的情况下执行的。

#### wrksrc

`xbps-src` 还为我们定义了一些变量以供使用。其中之一是 `wrksrc`。

软件包的 `wrksrc` 定义为 `<masterdir>/builddir/${pkgname}-${version}`。对于 `j4-dmenu-desktop`，它是 `masterdir-x86_64/builddir/j4-dmenu-desktop-2.18`。`xbps-src` 期望文件在 `$wrksrc` 中，但 `git` 将它们放入 `j4-dmenu-desktop`（没有版本部分 `-2.18`）。这必须修复。

现在我们知道当前工作目录由 `xbps-src` 管理，所以 `do_fetch()` 中的 `cd` 调用是不必要的。但在 `do_build()` 和 `do_install()` 中是必要的，因为它们的 CWD 将被设置为 `$wrksrc` 而不是 `$wrksrc/build`。这是更新后的模板：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
hostmakedepends="git cmake"
makedepends=""
depends=""
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
changelog="https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG"

do_fetch() {
    git clone https://github.com/enkore/j4-dmenu-desktop.git "$wrksrc"
}

do_configure() {
    mkdir build
    cd build
    cmake ..
}

do_build() {
    cd build
    make
}

do_install() {
    # sudo 被移除了
    cd build
    make install
}
```

等一下，为什么我们不需要安装 `make`？我们不必将 `make` 添加到依赖项中，因为它是 `base-chroot` 的基本依赖项之一，所以 `make` 会自动安装在每个 masterdir 中。

现在，只有两个问题阻碍 `j4-dmenu-desktop` 的构建：

#### Destdir (目标目录)

还记得我提到过的“伪目标目录 (fake destdir)”吗？所有文件必须安装到伪目标目录而不是 `/`。当前的模板将它安装到 `/`（因为这是 CMake 的默认位置）。

当前的模板不会将它安装到你计算机的 root，而是 masterdir 的 root，因为 masterdir 是隔离的。

将东西安装到 masterdir 在模板中是**不可容忍的**。它污染了 masterdir，之后就无法安全使用了<sup>6</sup>。

在 CMake 中，这可以通过像这样调用 `make install` 来解决：

```bash
make DESTDIR=$DESTDIR install
```

`$DESTDIR`，像 `$wrksrc` 一样，是 `xbps-src` 定义的一个变量。在这种情况下，它指向 `destdir/j4-dmenu-desktop-2.18`（相对于 masterdir）。

#### Prefix (前缀)

另一个问题是前缀。大多数处理 C 或 C++ 的构建系统默认假设你想将东西安装到 `/usr/local` 而不是 `/usr`。例如，这是 FreeBSD 上的目录模型。`/usr` 用于系统程序，`/usr/local` 用于用户程序。当你想要手动安装东西（不使用包管理器）时这很好，但现在，我们在打包。我们的软件包是一个系统软件包。我们必须告诉 `cmake` 前缀是 `/usr`。这在 CMake 中通过 `-DCMAKE_INSTALL_PREFIX=/usr` 完成。这是修复后的模板：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
hostmakedepends="git cmake"
makedepends=""
depends=""
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
changelog="https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG"

do_fetch() {
    git clone https://github.com/enkore/j4-dmenu-desktop.git "$wrksrc"
}

do_configure() {
    mkdir build
    cd build
    cmake -DCMAKE_INSTALL_PREFIX=/usr ..
}

do_build() {
    cd build
    make
}

do_install() {
    cd build
    # DESTDIR 已添加
    make DESTDIR="$DESTDIR" install
}
```

我们做到了！这个模板是可以构建的。你可以运行：

```bash
./xbps-src pkg j4-dmenu-desktop
```

软件包将输出到 `hostdir/binpkgs`。

但这个软件包不会被 `void-packages` 接受，因为模板写得很糟糕。在我们改进它之前，让我们总结一下我们所知道的：

#### 总结

我们使用：

```bash
./xbps-src pkg j4-dmenu-desktop
```

来构建模板。

我们使用：

```bash
sudo xi -f j4-dmenu-desktop
```

来安装模板。

模板必须包含这些内容：

```bash
pkgname=name
version=1234
revision=1
short_desc="Description"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://example.com/"
```

模板分阶段构建。

软件包的源必须放入 `$wrksrc`，它位于 `masterdir-x86_64/builddir/<pkgname>-<version>`。

软件包文件必须安装到 `$DESTDIR`，它位于 `masterdir-x86_64/destdir/<pkgname>-<version>`。

阶段通常在 `$wrksrc` 中执行。

---

### 改进模板

#### 什么是交叉编译？

> **注意**
>
> 这里描述的概念适用于编译型软件包和库。它们不适用于非编译型软件包（如 Python 软件包<sup>7</sup>）。这在打包 `rofimoji` 中有进一步描述。
>
> 如果你打算打包非编译型软件包，你仍然应该阅读以下部分，但可以少关注一些细节。

交叉编译是使用交叉编译器编译代码。

什么是交叉编译器？让我们问问维基百科：

> 交叉编译器是一种能够为与编译器运行的平台不同的平台创建可执行代码的编译器。例如，在 PC 上运行但生成在 Android 智能手机上运行的代码的编译器就是交叉编译器。
>
> 交叉编译器对于从一个开发主机为多个平台编译代码非常有用。

通常，当你在 x86_64 架构上编译时，你在 x86_64 上运行程序。但 Void Linux 支持除 x86_64 之外的更多架构，它支持许多架构，甚至两种 libc 实现：glibc 和 musl。默认情况下，所有这些都是互不兼容的。

Void Linux 如何支持所有这些？它是否为每种架构都有专门的构建服务器？

不！它只有 x86_64，并且它将代码**交叉编译**到所有其他架构。

请注意，有些特定的架构你不需要（也不应该）进行交叉编译。

交叉编译的一条规则是**你不能执行你构建的内容**。当你的主机（你的计算机）是 x86_64 并且你正在交叉编译到例如 armv6l 时，编译结果只能在 armv6l 上执行，而不能在 x86_64 上执行（除非你使用 QEMU，但这种方法不能随处使用）。

有时软件包的构建系统试图运行它编译的内容。使用此类构建系统的软件对交叉编译不友好。必须修补此类构建系统以允许交叉编译。这需要了解软件包的构建系统和程序结构的基本知识。解决这个问题并不简单，它取决于程序的大小及其构建系统的复杂性，但这是可以做到的。

#### 交叉编译是如何工作的？

这描述了 C/C++ 代码的交叉编译。其他编程语言可能有不同的做法，但你很快就会了解到，在 `xbps-src` 中这实际上并不重要。

交叉编译的工作原理与普通编译几乎相同，但必须使用交叉编译器而不是普通编译器。Void Linux 在 `cross-*` 软件包中提供了许多交叉编译器（例如 `cross-armv7l-linux-gnueabihf` 将 glibc libc 交叉编译到 armv7l）。

你可能想知道如何修改 `j4-dmenu-desktop` 模板以支持这些 `cross-` 软件包。但你不需要，如果你允许的话，`xbps-src` 会为你做这件事。它由构建风格 (Build styles) 处理。

#### 构建风格 (Build styles)

大多数程序使用构建系统，如 CMake、Meson、Make、Cargo 等。所有这些都提供了构建和安装东西的方法。

所有使用 CMake 的软件包都遵循几乎相同的构建过程。创建一个 `builddir`，运行 `cmake -DCMAKE_INSTALL_PREFIX=/usr ..`，然后 `make` 构建项目，`make install` 安装它。

因为它是重复的，`xbps-src` 提供了一种为你做这件事的方法。这是使用构建风格处理的。

构建风格通过 `build_style` 变量设置。所有可用的构建风格都在 `common/build-style/`。它们在手册中有描述。

构建脚本通过提供适当的 `do_<阶段>()` 函数来覆盖几个构建阶段。

但并非每个 CMake 软件包的构建过程都是相同的。有一些细微的差别。要调整构建风格，你可以设置构建风格提供的变量。每个构建风格都可以提供一些配置变量。它们在手册的相应部分有描述。

如果这还不够，你总是可以覆盖 `pre_<阶段>()` 和 `post_<阶段>()` 函数。如果你选择定义自己的 `do_<阶段>()` 函数，该函数会与构建风格提供的函数冲突，则模板中定义的函数优先。

这些构建风格所做的不仅仅是 `cmake ...`。它们处理上述的 `/usr` 前缀，甚至处理交叉编译。还有一些 Void 特有的东西，多亏了构建风格，你甚至不需要知道也不需要关心，因为构建风格为你处理了它们。

构建风格还会添加它们运行所需的必要依赖项<sup>8</sup>。这意味着我们可以从 `hostmakedepends` 中删除 `cmake`。

#### 如何交叉编译？

不是运行：

```bash
./xbps-src pkg j4-dmenu-desktop
```

而是运行：

```bash
./xbps-src -a <架构> pkg j4-dmenu-desktop
```

这将下载适当的 `cross-*` 交叉编译器，并设置一些 `xbps-src` 配置变量。然后构建风格将适应它们。

如果你想格外勤奋，你不仅应该测试你的模板是否可以用 `./xbps-src pkg <软件包>` 编译，还应该测试它是否可以交叉编译，例如运行 `./xbps-src pkg -a aarch64 <pkg>`。测试单个目标的交叉编译通常就足够了。如果模板可以交叉编译到一个目标，它很可能可以交叉编译到所有目标（但这要视情况而定）。

GitHub PR 检查让所有架构的测试变得简单。

#### 一些进展

这是旧的模板：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
hostmakedepends="git"
makedepends=""
depends=""
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
changelog="https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG"

do_fetch() {
    git clone https://github.com/enkore/j4-dmenu-desktop.git "$wrksrc"
}

do_configure() {
    mkdir build
    cd build
    cmake -DCMAKE_INSTALL_PREFIX=/usr ..
}

do_build() {
    cd build
    make
}

do_install() {
    cd build
    # DESTDIR 已添加
    make DESTDIR="$DESTDIR" install
}
```

这是带有 `build_style=cmake` 的模板：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
hostmakedepends="git cmake"
build_style=cmake
makedepends=""
depends=""
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
changelog="https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG"

do_fetch() {
    git clone https://github.com/enkore/j4-dmenu-desktop.git "$wrksrc"
}
```

我们创建的许多函数现在都消失了。只剩下 `do_fetch()`。让我们也摆脱它。

#### 下载源码

在 99% 的情况下，使用 git 下载源码是不可接受的。正如在质量要求中提到的，只有已发布的、稳定的程序才会被打包。

如本页开头所述，本教程侧重于打包 `j4-dmenu-desktop` 版本 r2.18。但那不是我们目前一直在打包的版本。调用 `git clone https://github.com/enkore/j4-dmenu-desktop.git` 获取的是 `j4-dmenu-desktop`，它下载的是最新的开发版本<sup>9</sup>。这阻碍了可复现性，并使软件包不太可靠。

直接从 HEAD 拉取是错误的。应首选发布版本 (Releases) 或标签 (Tags)。

发布版本可以在 GitHub 的右侧面板找到。

向下滚动直到看到 r2.18。

有些项目在其发布版本中包含预构建的二进制文件（`j4-dmenu-desktop` 没有，但本教程下一章描述的 `bat` 有）。如果你希望你的软件包被包含在 `void-packages` 中，你**绝不能**使用它们。你应该选择 **Source code (tar.gz)** 选项。

然后你可以将其放入 `distfiles` 变量中。

#### distfiles (分发文件)

使用 `distfiles` 相比于在 `do_fetch()` 中手动下载归档的优势在于，`distfiles` 由 `xbps-src` 方便地管理。

它们被自动下载并解压到 `$wrksrc`。

`xbps-src` 将 distfiles 保存在 `hostdir/sources` 中。这意味着如果你多次构建软件包，distfile 只会被下载一次。

`distfiles` 的另一个特性是使用 `checksum` 模板变量进行校验和检查。这在 GitHub 上不常发生，但自托管的发布版本可能会被追溯更改。这不应该发生，版本化的发布应该始终相同，但这可能会意外发生。

不太可能的情况是，distfile 被恶意更改并添加了一些不需要的代码。

为了确保这两种情况都不会发生，每个 distfile 必须有一个附带的校验和。校验和在 `checksum` 变量中定义，顺序与 `distfiles` 相同（可以指定多个 distfile）。

校验和的类型是 sha256sum。你可以使用 `xtools` 软件包中的 `xgensum` 自动下载 distfile 并检索其校验和。

这是修改后的模板：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
# git 仍然是需要的
hostmakedepends="git"
build_style=cmake
makedepends=""
depends=""
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
changelog="https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG"
distfiles="https://github.com/enkore/j4-dmenu-desktop/archive/refs/tags/r2.18.tar.gz"
checksum=77c5605d0c1291bcf1e13b186ea3b32ddf4753de0d0e39127b4a7d2098393e25
```

你可能已经注意到 `git` 仍然是需要的。为什么？因为 `j4-dmenu-desktop` 的构建系统本身使用 git 来获取依赖项。这是不可取的，`xbps-src` 应该管理所有依赖项。要解决这个问题，我们首先需要了解更多关于依赖项的信息。

#### 依赖关系

有四种类型的依赖关系：`hostmakedepends`、`makedepends`、`depends` 和 `checkdepends`。

*   **hostmakedepends** 是交叉编译时必须在**主机**上运行的依赖项（通常是程序）。
*   **makedepends** 是交叉编译所需的依赖项（通常是库的 `-devel` 包）。它们是为**目标**架构编译的（不能在主机上使用）。
*   **depends** 是运行时依赖项。与 `hostmakedepends` 和 `makedepends` 相比，`xbps-src` 对 `depends` 不做任何事情，它只是将依赖项添加到软件包元数据中。`xbps-install` 随后将读取该数据并下载依赖项。
*   **checkdepends** 是检查阶段的（主机）依赖项。这将在下面描述。

`xbps-src` 尝试从远程仓库下载 `hostmakedepends` 和 `makedepends`。如果依赖项不存在，`xbps-src` 将使用 `srcpkgs` 中的模板构建它们。

#### 一些进展

`git` 和 `cmake` 需要在主机上运行，因此 `hostmakedepends` 是合适的。`j4-dmenu-desktop` 还有一个被遗忘的依赖项：`dmenu` 本身。`dmenu` 不需要用于编译，所以它属于 `depends`。

这是修改后的模板：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
hostmakedepends="git"
build_style=cmake
depends="dmenu"
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
changelog="https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG"
distfiles="https://github.com/enkore/j4-dmenu-desktop/archive/refs/tags/r2.18.tar.gz"
checksum=77c5605d0c1291bcf1e13b186ea3b32ddf4753de0d0e39127b4a7d2098393e25
```

还有一个缺失的依赖项，但很难发现。它是 **Catch2**。

`j4-dmenu-desktop` 在配置步骤中初始化 `cmake` 时会下载 Catch2。这对开发人员很方便，但对包管理器来说就不那么方便了。

如果可能，软件包的所有依赖项都应通过包管理器处理（这在某些语言如 Go 和 Rust 中是不可能的，它们的构建系统与编程语言的联系更紧密）。

`catch2` 已经被打包了，所以我们没有理由不使用它。Catch2 是一个库（需要在目标架构中），所以它属于 `makedepends`。

当你将 `catch2` 添加到 `makedepends` 并仔细观察构建输出时，你可能会注意到 Catch2 仍在被下载，而 `catch2` 依赖项被忽略了。这是因为 `j4-dmenu-desktop` 的 CMake 配置不理想，其构建系统并不完美。但它提供了一种使用系统 Catch2 的方法。如果你阅读他们的构建系统定义文件 `CMakeLists.txt`，你会注意到 `WITH_GIT_CATCH` 和 `CATCH_INCLUDE_DIR` 选项。

`WITH_GIT_CATCH` 是一个 YES/NO 选项。我们不想要通过 git 获取 Catch2，所以我们将它设置为 NO。这意味着我们将能够从 `hostmakedepends` 中摆脱 `git`。

但是 `CATCH_INCLUDE_DIR` 需要一个 Catch2 头文件。

要找到它，让我们看看 `catch2` 的文件：

```bash
> xbps-query -Rf catch2
/usr/include/catch2/benchmark/catch_benchmark.hpp
/usr/include/catch2/benchmark/catch_benchmark_all.hpp
/usr/include/catch2/benchmark/catch_chronometer.hpp
/usr/include/catch2/benchmark/catch_clock.hpp
/usr/include/catch2/benchmark/catch_constructor.hpp
/usr/include/catch2/benchmark/catch_environment.hpp
...
```

你可以看到它们在 `/usr/include/catch2` 中，所以 `CATCH_INCLUDE_DIR` 应该设置为 `/usr/include/catch2`。是吗？请记住，`catch2` 是目标架构的 `makedepends` 依赖项。它不会安装到 `masterdir-x86_64` 的 `/usr/include/` 中，因为那是主机东西去的地方。（如果 `j4-dmenu-desktop` 没有被交叉编译，`catch2` 将被安装到 `/usr/include/catch2`，因为在这种情况下主机 = 目标，但在其他情况下它将无法工作。）

目标依赖项去哪里了？`xbps-src` 提供了很多有用的全局变量，其中之一是 `$XBPS_CROSS_BASE`。关于它最好的一点是它在正常编译时也有效。当交叉编译时，它被设置为适当的目录（例如对于 aarch64 它是 `/usr/aarch64-linux-gnu`），当正常编译时它被设置为空。这意味着 `$XBPS_CROSS_BASE/usr/include/catch2` 将始终有效。这就是我们 `CATCH_INCLUDE_DIR` 的值。

所以正确的 cmake 命令行应该是这样构建的：

```bash
cmake -DWITH_GIT_CATCH=NO -DCATCH_INCLUDE_DIR=$XBPS_CROSS_BASE/usr/include/catch2 ..
```

但是有一个问题：我们不再执行 cmake 了，构建风格在执行。解决方案是使用 cmake 构建风格提供的配置变量之一，即 `configure_args`。

这是修改后的模板：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
# git 从 hostmakedepends 中移除
makedepends="catch2"
configure_args="-DWITH_GIT_CATCH=NO
 -DCATCH_INCLUDE_DIR=$XBPS_CROSS_BASE/usr/include/catch2"
build_style=cmake
depends="dmenu"
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
changelog="https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG"
distfiles="https://github.com/enkore/j4-dmenu-desktop/archive/refs/tags/r2.18.tar.gz"
checksum=77c5605d0c1291bcf1e13b186ea3b32ddf4753de0d0e39127b4a7d2098393e25
```

#### version 和 distfiles

软件包更新过程（顺便说一下，这里有专门的教程）通常包括两件事：

1.  更改 `version`
2.  更新 `checksum`

`distfiles` 应该依赖于 `version`，这样当 `version` 更新时，`distfiles` 也会更新。使用这种方法，很难出现软件包版本与 distfile 的实际版本不匹配的情况。

这是修改后的模板：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
makedepends="catch2"
configure_args="-DWITH_GIT_CATCH=NO
 -DCATCH_INCLUDE_DIR=$XBPS_CROSS_BASE/usr/include/catch2"
build_style=cmake
depends="dmenu"
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
changelog="https://raw.githubusercontent.com/enkore/j4-dmenu-desktop/develop/CHANGELOG"
distfiles="https://github.com/enkore/j4-dmenu-desktop/archive/refs/tags/r${version}.tar.gz"
checksum=77c5605d0c1291bcf1e13b186ea3b32ddf4753de0d0e39127b4a7d2098393e25
```

#### 检查 (Checks)

在描述构建步骤时，你可能已经注意到了一个 `check` 步骤。其目的是在软件包有任何检查或单元测试时运行软件包检查。

检查阶段应理想地验证软件包是否已安装在正确的环境中，并且没有任何依赖项丢失。

运行检查可能需要额外的依赖项。它们可以在 `checkdepends` 中指定。如果未启用检查，它们将不会安装到 destdir。

可以使用 `-Q` 或 `-K` 标志启用检查。`-Q` 启用“基本”检查，`-K` 启用所有检查。大多数软件包只有基本检查，所以这两个标志的作用通常相同。

检查可以像这样运行：

```bash
./xbps-src -Q pkg j4-dmenu-tests
```

`j4-dmenu-desktop` 有单元测试，cmake 构建风格会拾取它们（你不需要定义 `do_check()`，这是使用构建风格的另一个优势），但它们依赖于古老的 Catch1。这个版本的 Catch 早已弃用。因此应关闭检查。这意味着我们在搞清楚 `WITH_GIT_CATCH` 和 `CATCH_INCLUDE_DIR` 方面所做的所有工作都白费了，但现在我们知道了如果测试能工作的话该如何修复它们。现在必须指示 `j4-dmenu-desktop` 的构建系统不要构建检查。幸运的是，它们提供了另一个 CMake 选项 `WITH_TESTS`。这将完全摆脱 `catch2` 依赖。

应该在 `configure_args` 附近添加一条注释来解释这种情况，以向阅读模板的其他打包者展示良好的礼貌。

如果 `j4-dmenu-desktop` 的构建系统没有提供关闭检查的方法，我们可以告诉 `xbps-src` 跳过它们。可以使用 `make_check` 变量关闭检查。参见手册。“此选项必须附带注释，解释测试失败的原因。”

这是修改后的模板：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
# Tests depend on archaic Catch1 (测试依赖于古老的 Catch1)
configure_args="-DWITH_TESTS=NO"
build_style=cmake
depends=dmenu
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
distfiles="https://github.com/enkore/j4-dmenu-desktop/archive/refs/tags/r${version}.tar.gz"
checksum=77c5605d0c1291bcf1e13b186ea3b32ddf4753de0d0e39127b4a7d2098393e25
```

#### 当构建系统损坏时……

许多开发人员懒得在不同的架构或 libc 上测试他们的程序。他们的程序可能无法在这些平台上构建或运行。发生这种情况主要有两个原因：

1.  他们的程序在功能上与该架构不兼容，或者由于某种原因无法进行交叉编译。
2.  他们的程序完全可以交叉编译，但他们的代码或构建系统没有遵循最佳实践，只是无法在那上面构建。这可能是由于构建系统定义质量差，或者使用了非标准的语言或库结构。在完美的代码中，这两种情况都不应该发生，但生活中很少有完美的东西。

当 1 发生时，你无能为力。你可以使用 `nocross` 或 `archs` 变量，并附带一条注释，给出一个非常充分的理由说明为什么不可能支持交叉构建或其他架构。

> **警告**
>
> Void Linux 非常努力地支持其所有官方架构，你也应该如此。
>
> 仅仅因为你懒得在这些条件下测试软件包而使用 `nocross` 或 `archs`，可能会导致软件包在官方仓库中被拒绝。GitHub PR 检查让所有架构的测试变得简单。

当 2 发生时，你应该尝试修复它，或者至少通知上游开发人员（例如在仓库中创建一个 issue）。他们可能愿意也可能不愿意修复它。

有两种通常用于手动修复的机制：补丁 (patches) 和 `vsed`。

#### vsed

`vsed` 是 `sed` 的包装器，它确保指定的文件确实被修改了。它非常适合简单的更改或搜索和替换。

#### 补丁 (Patches)

补丁可以放在模板文件所在目录的 `patches/` 子目录中。如果模板文件在 `srcpkgs/j4-dmenu-desktop/template`，它将进入 `srcpkgs/j4-dmenu-desktop/patches/`。该目录中所有以 `.diff` 或 `.patch` 结尾的文件都将使用 `patch -Np1` 应用到 `$wrksrc`。这种机制可以修改（尽管并不常用），但这超出了本教程的范围。有关更多信息，请参阅手册。

当你尝试构建上面提供的模板时，你会注意到它在 `do_build()` 步骤失败。这是错误消息：

```text
=> j4-dmenu-desktop-2.18_1: running do_build ...
[1/2] Building CXX object CMakeFiles/j4-dmenu-desktop.dir/src/main.cc.o
FAILED: CMakeFiles/j4-dmenu-desktop.dir/src/main.cc.o
/usr/lib/ccache/bin/g++   -DNDEBUG -fstack-clash-protection -D_FORTIFY_SOURCE=2 -mtune=generic -O2    -ffile-prefix-map=/builddir/j4-dmenu-desktop-2.18/build=. -std=c++11 -Wall -Wextra -pedantic -O2 -D_WITH_GETLINE -MD -MT CMakeFiles/j4-dmenu-desktop.dir/src/main.cc.o -MF CMakeFiles/j4-dmenu-desktop.dir/src/main.cc.o.d -o CMakeFiles/j4-dmenu-desktop.dir/src/main.cc.o -c /builddir/j4-dmenu-desktop-2.18/src/main.cc
In file included from ../src/Main.hh:16,
                 from ../src/main.cc:2:
../src/Application.hh:31:25: error: 'uint32_t' does not name a type
   31 | static inline constexpr uint32_t make_istring(const char *s)
      |                         ^~~~~~~~
../src/Application.hh:27:1: note: 'uint32_t' is defined in header '<cstdint>'; did you forget to '#include <cstdint>'?
   26 | #include "LocaleSuffixes.hh"
  +++ |+#include <cstdint>
   27 |
../src/Application.hh:36:11: error: 'uint32_t' does not name a type
   36 | constexpr uint32_t operator "" _istr(const char *s, size_t)
      |           ^~~~~~~~
../src/Application.hh:36:11: note: 'uint32_t' is defined in header '<cstdint>'; did you forget to '#include <cstdint>'?
../src/Application.hh: In member function 'bool Application::read(const char*, char**, size_t*)':
```

请注意，此错误甚至不是由交叉编译或在 Musl 上编译引起的，这只是糟糕的代码。

如果你有 C 或 C++ 的经验，你可以看到上游忘记包含头文件。发布版本可能在他们的计算机上工作，但现在无法工作，因为它依赖于非标准的头文件拉取，这不是良好 C++ 代码的标志。值得庆幸的是，解决方案非常简单。

如果你没有 C 或 C++ 的经验，你必须寻求帮助或尝试在其他地方寻找补丁。有时修复已经在上游的开发版本中实现了。然后你可以获得此补丁并恭敬地请求上游发布包含修复的新版本。

或者你可以从其他仓库（如官方 Arch 仓库、AUR、Alpine 仓库或其他地方）获得“灵感”。https://repology.org/ 是你的朋友。

我会给你正确的补丁：

```diff
--- a/src/Application.hh
+++ b/src/Application.hh
@@ -21,6 +21,7 @@
 #include <algorithm>
 #include <string.h>
 #include <unistd.h>
+#include <cstdint>

 #include "Utilities.hh"
 #include "LocaleSuffixes.hh"
```

你还应该在补丁中包含简明且信息丰富的标题（如果补丁还没有的话）：

```diff
Fixes failing build on missing header file. Fixed in master.
--- a/src/Application.hh
+++ b/src/Application.hh
@@ -21,6 +21,7 @@
 #include <algorithm>
 #include <string.h>
 #include <unistd.h>
+#include <cstdint>

 #include "Utilities.hh"
 #include "LocaleSuffixes.hh"
```

如果你从其他地方获得了补丁（例如如上所述从其他发行版的仓库获得“灵感”），你应该在标题中包含指向原始补丁的链接。

你可以将补丁放入 `srcpkgs/j4-dmenu-desktop/patches/fix_headers.patch`（你需要 `mkdir srcpkgs/j4-dmenu-desktop/patches/` 目录）。`j4-dmenu-desktop` 现在应该可以构建了。

#### 代码规范检查 (Linting)

这应该是每个打包会话的最后一步。

你应该运行 `xlint`。此脚本由 `xtools` 软件包提供。它检查常见错误并强制执行一些风格选择以使模板保持一致。当你对上面的模板运行 `xlint` 时，它会打印此内容：

```text
j4-dmenu-desktop:6: Place configure_args= after build_style=
```

移动变量不会改变模板的功能，但还是应该遵循此建议。

这是最终的模板：

```bash
# Template file for 'j4-dmenu-desktop'
pkgname=j4-dmenu-desktop
version=2.18
revision=1
build_style=cmake
configure_args="-DWITH_TESTS=NO"
depends=dmenu
short_desc="Fast desktop menu"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://github.com/enkore/j4-dmenu-desktop"
distfiles="https://github.com/enkore/j4-dmenu-desktop/archive/refs/tags/r${version}.tar.gz"
checksum=77c5605d0c1291bcf1e13b186ea3b32ddf4753de0d0e39127b4a7d2098393e25
```

配合以下补丁文件：

```diff
Fixes failing build on missing header file. Fixed in master.
--- a/src/Application.hh
+++ b/src/Application.hh
@@ -21,6 +21,7 @@
 #include <algorithm>
 #include <string.h>
 #include <unistd.h>
+#include <cstdint>

 #include "Utilities.hh"
 #include "LocaleSuffixes.hh"
```

无论是否有检查，它都应该构建成功，并且应该可以很好地进行交叉编译。如果情况并非如此，请考虑清理 masterdir。

#### 总结

我们使用

```bash
./xbps-src pkg j4-dmenu-desktop
```

来构建模板。

我们使用

```bash
./xbps-src -a <arch> pkg j4-dmenu-desktop
```

使用交叉编译为不同的架构构建模板。

我们使用

```bash
sudo xi -f j4-dmenu-desktop
```

来安装模板。

模板必须包含这些内容：

```bash
pkgname=name
version=1234
revision=1
short_desc="Description"
maintainer="meator <meator.dev@gmail.com>"
license="GPL-3.0-or-later"
homepage="https://example.com/"
```

模板分阶段构建。

软件包的源必须放入 `$wrksrc`，它位于 `masterdir-x86_64/builddir/<pkgname>-<version>`。

软件包文件必须安装到 `$DESTDIR`，它位于 `masterdir-x86_64/destdir/<pkgname>-<version>`。

阶段通常在 `$wrksrc` 中执行。

构建和安装应由构建风格 (build styles) 处理。

它们可以用 `configure_args` 等变量进行修改。

代码应该使用 `distfiles` 而不是 git 下载。应该选择 Source code (tar.gz) GitHub 归档。

`hostmakedepends` 用于主机，`makedepends` 用于目标，`depends` 是运行时依赖项。

`distfiles` 应始终引用 `${version}`。

你可以使用以下命令构建并运行检查：

```bash
./xbps-src -Q pkg <软件包>
```

补丁应位于 `patches/` 子目录中，并且应以 `.diff` 或 `.patch` 结尾。它们会自动应用，无需修改模板文件。

你应该对模板运行 `xlint`。

#### 下一步？

打包 `j4-dmenu-desktop` 展示了 `xbps-src` 最有用的功能，但并非全部。我写了另一篇（明显更短的）打包另一个程序 `bat` 的指南：

打包 bat

---

1.  我相信一定有办法在没有依赖项的情况下安装软件包，但你必须非常努力才能做到这一点。
2.  当然，你还需要 XBPS 和 README 的 Requirements 中提到的一些非常基本的依赖项，你可能已经安装了这些。
3.  你可以用 `uname -m` 检查。
4.  `base-chroot` 软件包不存在于普通仓库中。`void-packages` masterdirs 访问一个名为 `bootstrap` 的特殊仓库。
5.  或者不！
6.  如果 masterdir（执行所有构建的小型隔离 Void linux 安装）进入不一致状态，你可以按照故障排除中的描述将其清除 (zap)。
7.  Python 软件包在 Void 上是经过字节编译的，但那是另一回事。
8.  并非所有构建风格都这样做。
9.  `git` 可以使用 `--branch r2.18` 来打包正确的版本，但这也会拉取不需要的 git 历史记录，并且更难验证其状态（tarballs 使用 SHA256SUMs）。







# xdeb

https://github.com/xdeb-org/xdeb

1. Install dependencies: `xbps-install binutils tar curl xbps xz`
2. Download xdeb: `curl -LO github.com/xdeb-org/xdeb/releases/latest/download/xdeb`
3. Set executable bit: `chmod 0744 xdeb`
4. Convert: `./xdeb -Sedf <name>_<version>_<arch>.deb`
5. Install: `xbps-install -R ./binpkgs <name>`

把脚本复制到 `/usr/local/bin/`，并设置 `XDEB_PKGROOT=${HOME}/.config/xdeb` ，以避免给当前的工作目录带来杂乱。然后二进制将导出为 `${XDEB_PKGROOT-.}/binpkgs`。