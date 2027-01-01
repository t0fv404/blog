#import "/src/typst/site.typ": template
#import "@preview/tablem:0.3.0": *
#show: template.with(
  title: "回归 Arch",
  description: "错误的，systemd 是对的。",
  date: datetime(year: 2026, month: 9, day: 22),
  modified: datetime(year: 2026, month: 12, day: 12),
  category: "distro",
)

= 回归 Arch

我还是回到 Arch 了，因为我的 t480s 烧不了固件，不知道为什么，也许哪天我再试试。

总之为了打游戏和迅速开发，我很快地恢复了 Arch Linux。

总而言之还是记录一点需要的内容吧。

== 安装 Arch

推荐文章：
- Arch：https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide
- SecureBoot+TPM+Cryption：https://heylyle.com/posts/arch-secure-boot-fde-tpm2

== 注意

=== bash
需要修改 .bashrc .bash_profile .bash_logout 位置为 XDG_CONFIG_HOME/bash，那么就需要给系统默认的配置文件修改。

在 /etc/profile.d 添加脚本，里面添加命令：
```bash
# Only load this user's profile file in Bash, not sh/POSIX mode.
if test "$BASH" &&\
   test "$PS1" &&\
   test -z "$POSIXLY_CORRECT" &&\
   test "${0#-}" != sh &&\
   test -r /etc/bash.bashrc
then
    . "$HOME/.config/bash/profile"
fi
```
给 /etc/bash.bashrc 添加 `[[ -f $HOME/.config/bash/bashrc ]] &&  . $HOME/.config/bash/bashrc`
给 /etc/bash.bash_logout 添加 `[[ -f $HOME/.config/bash/logout ]] && . $HOME/.config/bash/logout`

=== systemd

开启 fstrim，plocate，gammastep

=== tlp 配置

移动 tlp 配置

=== nvidia 模块

```conf
options nvidia NVreg_EnableS0ixPowerManagement=1
```

开启 nvidia-powerd 和 nvidia 的休眠恢复服务。
