#import "/src/typst/site.typ": template
#import "@preview/tablem:0.3.0": *
#show: template.with(
  title: "全盘加密+安全启动+全 LLVM+全局 lto+全局 O3 优化+musl 的 Gentoo 安装教程",
  description: "太酷潮了，完美符合我对操作系统的性幻想",
  date: datetime(year: 2027, month: 1, day: 2),
  // modified: datetime(year: 2027, month: 1, day: 2),
  category: "distro",
  lang: "zh",
)

= 全盘加密+安全启动+全 LLVM+全局 lto+全局 O3 优化+musl 的 Gentoo 安装教程

本教程只针对我个人，如果你要参考请着重注意文章发布时间和修改时间，以及以官方文档为准。
参考文档：
- #link("https://www.zhihu.com/question/550951106")[类似方案的 overlay]
- #link("https://kagaranakaki.top/posts/gentoo-musl-llvm-pc-migration/gentoo-musl-llvm-pc-migration/")[类似方案的配置博客]

== stage1
=== 准备

使用喜欢的 liveCD 环境启动，并且按照自己的想法分区和挂载。

=== 下载 stage3 并解压

如果想从 stage1 编译到 stage3，请查阅官方文档。

下载并解压 stage3：
```bash
cd /mnt/gentoo # 仿照官方做法将磁盘挂载在 /mnt/gentoo 上
# 根据官方文档下载 stage3 包，并验证签名和校验哈希
tar xpvf stage3-*.tar.xz --xattrs-include='*.*' --numeric-owner -C /mnt/gentoo # 解压
```

后续是否 chroot 请自行判断，如果使用 gentoo 的 liveCD 使用下列命令 chroot:
```bash
cp --dereference /etc/resolv.conf /mnt/gentoo/etc/ # 复制 DNS 配置
mount --types proc /proc /mnt/gentoo/proc          # 挂载进程信息
mount --rbind /sys /mnt/gentoo/sys                 # 绑定挂载系统信息
mount --rbind /dev /mnt/gentoo/dev                 # 绑定挂载设备节点
mount --rbind /run /mnt/gentoo/run                 # 绑定挂载运行时信息
mount --make-rslave /mnt/gentoo/sys                # 设置为从属挂载 (防止卸载时影响宿主)
mount --make-rslave /mnt/gentoo/dev
mount --make-rslave /mnt/gentoo/run
chroot /mnt/gentoo /bin/bash # 切换根目录到新系统
```

在 chroot 环境下执行：
```bash
source /etc/profile             # 加载环境变量
export PS1="(chroot) ${PS1}"    # 修改提示符以区分环境
```

== stage2
=== 配置 make.conf

*特殊优化说明：*
- 内存足够大时可以配置 #link("https://wiki.gentoo.org/wiki/Tmpfs")[tmpfs] 加速编译和减少硬盘损耗。
- #link("https://wiki.gentoo.org/wiki/Ccache")[ccache] 和 #link("https://wiki.gentoo.org/wiki/Sccache")[sccache] 可以和 portage 配置，请自行查看官方 wiki。
- pgo 编译优化是根据你的运行情况的优化编译两次，必须严格遵守 pgo 步骤，否则达不成好效果还破坏正常编译流程。除非软件本身有 pgo 标志，否则不建议使用。
- lto 编译会增加较多时间，请酌情使用。clang 强烈推荐使用 thinlto

==== glibc+gcc

由于此前我也使用过 glibc+gcc 的配置并且写下教程，故而相关教程就直接放在这里面了。
`/etc/portage/make.conf`:
```bash
# 这些警告指示 LTO 可能导致的运行时问题，将其提升为错误
# -Werror=odr: One Definition Rule 违规（多次定义同一符号）
# -Werror=lto-type-mismatch: LTO 类型不匹配
# -Werror=strict-aliasing: 严格别名违规
WARNING_FLAGS="-Werror=odr -Werror=lto-type-mismatch -Werror=strict-aliasing"

# -march=native: 针对当前 CPU 优化，也可以直接指明架构
# -O3: 优化级别 3，默认开启许多优化选项
# -pipe: 使用管道而非临时文件加速编译
# -fno-semantic-interposition: 避免动态链接器插入符号影响进一步优化
# -fno-plt: 改变外部函数调用方式，可能降低调用开销
# -flto: 启用链接时优化，最高强度
# -floop-block -fgraphite-identity -floop-parallelize-all: 分析环路成本，需要重新编译 gcc
COMMON_FLAGS="-march=native -O3 -pipe -fno-semantic-interposition -fno-plt"
GCC_FLAGS="${COMMON_FLAGS} ${WARNING_FLAGS} -flto -floop-block -fgraphite-identity -floop-parallelize-all"
CFLAGS="${GCC_FLAGS}"                         # C
CXXFLAGS="${GCC_FLAGS}"                       # Cpp
FCFLAGS="${GCC_FLAGS}"                        # Fortran
FFLAGS="${GCC_FLAGS}"                         # Fortran 77
RUSTFLAGS="${RUSTFLAGS} -C target-cpu=native" # Rust
CARGO_PROFILE_RELEASE_LTO="fat"               # Cargo release profile 下开启 full lto
COMMON_LDFLAGS="${LDFLAGS}"                   # 默认 ld 设置，供 env 下配置使用
LDFLAGS="${COMMON_LDFLAGS} ${GCC_FLAGS}"      # ld

LC_MESSAGES=C.utf8
MAKEOPTS="-j16 -l17" # 设置编译线程数和负荷，保守是以一个线程 2GB 内存的负荷计算

# 没有开启 secureboot，因为后续使用 sbctl 来签名
USE="
lto pgo openmp graphite
modules-sign dist-kernel
nls cjk dbus policykit wayland
-elogind -systemd -gnome -gnome-keyring -kde -plasma -X -xwayland
-gtk-doc -doc -test -examples
"
ACCEPT_LICENSE="* -@EULA" # 接受除专有软件包外的所有许可
ACCEPT_KEYWORDS="~amd64" # 接受不稳定包
GENTOO_MIRRORS="https://mirrors.cernet.edu.cn/gentoo https://mirrors.cernet.edu.cn/gentoo-zh"

# --ask: 安装前询问确认
# --ask-enter-invalid: 避免误按回车自动接受
# --verbose: 显示详细 USE 变更/依赖信息
# --changed-use: 使用的 USE 发生变化时重建
# --alert: 依赖计算完成时响铃提示
EMERGE_DEFAULT_OPTS="--ask --ask-enter-invalid --verbose --changed-use --alert --jobs=2"

# candy: 彩色进度条
# parallel-install: 并行安装
# mount-sandbox: 在原有的沙箱上更强的隔离
# binpkg-request-signature: 要求 GPG 签名
# sfperms: 收紧权限
# getbinpkg: 默认安装二进制包，不启用，可以使用 --getbinpkg 来临时安装二进制包
FEATURES="candy parallel-install mount-sandbox binpkg-request-signature sfperms"
```

`/etc/portage/env/llvm-lto.conf`:
```bash
WARNING_FLAGS="-Werror=odr -Werror=strict-aliasing"
LLVM_FLAGS="${COMMON_FLAGS} ${WARNING_FLAGS} -flto=thin"
CFLAGS="${LLVM_FLAGS}"
CXXFLAGS="${LLVM_FLAGS}"
FCFLAGS="${LLVM_FLAGS}"
FFLAGS="${LLVM_FLAGS}"
# -C link-arg=-flto=thin Rust 调用链接器不会使用我们的 LDFLAGS，所以需要我们主动传递
RUSTFLAGS="${RUSTFLAGS} -C linker-plugin-lto -C linker=clang -C link-arg=-flto=thin -C link-arg=-fuse-ld=lld"
CARGO_PROFILE_RELEASE_LTO="thin"
LDFLAGS="${COMMON_LDFLAGS} ${LLVM_FLAGS} -fuse-ld=lld"

CC="clang"
CXX="clang++"
CPP="clang-cpp"
AR="llvm-ar"
NM="llvm-nm"
RANLIB="llvm-ranlib"
```

==== musl+llvm

相比 glibc+gcc 去除 `/etc/portage/env/llvm-lto.conf`，并且修改 USE 以下值：
```bash
WARNING_FLAGS="-Werror=odr -Werror=strict-aliasing"
COMMON_FLAGS="-march=native -O3 -pipe -fno-semantic-interposition -fno-plt"
LLVM_FLAGS="${COMMON_FLAGS} ${WARNING_FLAGS} -flto=thin"
RUSTFLAGS="${RUSTFLAGS} -C target-cpu=native -C linker-plugin-lto -C linker=clang -C link-arg=-flto=thin -C link-arg=-fuse-ld=lld" # Rust
CARGO_PROFILE_RELEASE_LTO="thin" # Cargo release profile 下开启 full lto
LDFLAGS="${LDFLAGS} ${LLVM_FLAGS} -fuse-ld=lld"
```

=== 其余编译配置

`/etc/portage/package.use/00video_cards`：
```bash
*/* VIDEO_CARDS: -* amdgpu radeonsi # 去掉其他显卡支持，写上自己显卡
```

执行：
```bash
emerge-webrsync # 务必用这个，直接从 distfile 源拉去快照，快很多
emerge --oneshot app-portage/cpuid2cpuflags
echo "*/* $(cpuid2cpuflags)" >> /etc/portage/package.use/00cpu-flags
```

=== 配置 binpkgs

`/etc/portage/binrepos.conf/gentoo.conf`：
```bash
[gentoo]
priority = 1
sync-uri = https://mirrors.cernet.edu.cn/gentoo/releases/amd64/binpackages/23.0/x86-64-v3
location = /var/cache/binhost/gentoo
verify-signature = true
```

`/etc/portage/binrepos.conf/gentoo-zh.conf`
```bash
[gentoo-zh]
priority = 10
sync-uri = https://mirrors.cernet.edu.cn/gentoo-zh/unstable/binpkgs/x86-64
location = /var/cache/binhost/gentoo-zh
verify-signature = true
```

=== 导入签名
```bash
emerge sec-keys/openpgp-keys-gentoozh # 下载 gentoozh 公钥
getuto # 导入二进制包签名公钥
# 下面导入 gentoo-zh 的公钥
gpg --homedir /etc/portage/gnupg --import /usr/share/openpgp-keys/gentoozh.asc
gpg --homedir /etc/portage/gnupg --batch --yes --pinentry-mode loopback \
    --passphrase-file /etc/portage/gnupg/pass \
    --lsign-key 6A0726AF1476A2F382C6AC6638A0234EC16AD42E
gpg --homedir /etc/portage/gnupg --check-trustdb
eselect news read # 清理一下新闻
```

=== 编译套件
==== mold

#quote(block: true)[TODO: musl 的 128kb栈大小对于 mold 编译 curl 会爆，需要修改一下。]

mold 是当前最高效的链接器，我们使用它：
```sh
emerge --ask sys-devel/mold
```

接下来修改 portage 使用的链接器。

`/etc/portage/make.conf`:
```bash
COMMON_LDFLAGS="${LDFLAGS} -fuse-ld=mold"
```

`/etc/portage/env/llvm-lto`:
```bash
RUSTFLAGS="${RUSTFLAGS} -C linker-plugin-lto -C linker=clang -C link-arg=-fuse-ld=mold"
```

==== gcc

如果选择 gcc，由于开启了 graphite，需要重新编译一下。如果赶时间，请去掉相应编译选项：
```bash
emerge -1 sys-devel/gcc
```

==== llvm

llvm 需要先重新编译，执行：
```bash
echo 'llvm-core/llvm binutils-plugin' > /etc/portage/package.use/llvm
emerge --ask llvm-core/llvm llvm-core/clang
```

=== 配置 portage 源

配置 portage 的 git 源，相比 rsync 更快，虽然我要不知道为什么，明明 git 有历史记录而 rsync 是差异传输：
```bash
emerge --ask app-eselect/eselect-repository
eselect repository add gentoo git https://mirrors.cernet.edu.cn/gentoo-portage.git
eselect repository add guru git https://github.com/gentoo/guru.git
eselect repository add gentoo-zh git https://mirrors.cernet.edu.cn/gentoo-zh.git
eselect repository add msul git https://github.com/12101111/overlay.git # 如果使用 musl+llvm 请执行
emaint sync -r gentoo guru gentoo-zh msul
emerge --sync
```

=== 选择 profile

根据自己想法选择相应 Profile，本教程选择个人认为最小的桌面环境：
```bash
eselect profile list # 列出所有可用 Profile
eselect profile set <相应数字> # 选择 Profile
emerge -avuDN @world # 更新系统以匹配新 Profile (a:询问 v:详细 u:升级 D:深层依赖 N:新USE)
```

=== 配置内核

这部分过于复杂，强烈建议自行查看 wiki 确认需求：https://wiki.gentoo.org/wiki/Handbook:AMD64/Installation/Kernel

==== bootloader

`/etc/portage/package.use/systemd-boot`:
```txt
sys-apps/systemd boot
sys-apps/systemd-utils boot kernel-install
sys-kernel/installkernel systemd systemd-boot
```

```sh
mkdir -p /etc/cmdline.d
ln -s /etc/kernel/cmdline /etc/cmdline.d/00-installkernel.conf # 虽然我们使用 uki，但是万一以后不用了呢？所以这里还是配置一下
```

==== secureboot&modules-sign

```sh
cd /root
openssl req -new -noenc -utf8 -sha256 -x509 -outform PEM -out kernel_key.pem -keyout kernel_key.pem
chown root:root kernel_key.pem
chmod 400 kernel_key.pem
```

在 `/etc/portage/make.conf` 中添加:
```bash
# Optionally, to use custom signing keys.
MODULES_SIGN_KEY="/root/kernel_key.pem"
MODULES_SIGN_CERT="/root/kernel_key.pem" # Only required if the MODULES_SIGN_KEY does not also contain the certificate.
MODULES_SIGN_HASH="sha512" # Defaults to sha512.
# Optionally, to boot with secureboot enabled, may be the same or different signing key.
SECUREBOOT_SIGN_KEY="/root/kernel_key.pem"
SECUREBOOT_SIGN_CERT="/root/kernel_key.pem"
```

在 `/etc/dracut.conf.d/uki.conf` 添加:
```ini
uefi_secureboot_key="/root/kernel_key.pem"
uefi_secureboot_cert="/root/kernel_key.pem"
```

==== uki

`/etc/portage/package.use/dist-uki`:
```txt
sys-apps/systemd-utils boot kernel-install # systemd-stub
sys-kernel/installkernel dracut uki
```

`/etc/dracut.conf.d/uki.conf`:
```ini
uefi="yes"

hostonly="yes" # 生成针对当前机器的 initramfs
hostonly_mode=strict # 严格优化
hostonly_cmdline="no" # 不管其他地方 cmdline
use_fstab="yes" # 生成 initramfs 时使用 fstab 信息
early_microcode="yes"

kernel_cmdline="rd.luks.allow-discards rd.luks.uuid=UUID rd.luks.name=UUID=NAME root=/dev/mapper/NAME resume=/dev/mapper/NAME resume_offset=OFFSET quiet loglevel=3"
add_dracutmodules+=" crypt resume "
omit_dracutmodules+=" usrmount "
```

```bash
emerge --ask sys-apps/systemd-utils sys-kernel/installkernel sys-kernel/gentoo-kernel sys-kernel/linux-firmware sys-firmware/sof-firmware sys-fs/cryptsetup
emerge --ask sys-firmware/intel-microcode # 可选，amd 微码默认在 linux-firmware
bootctl install --esp-path=/efi --no-variables
### 若你的系统不支持导入密钥，请执行下面命令
emerge --ask sys-boot/shim sys-boot/mokutil sys-boot/efibootmgr
cp /usr/share/shim/BOOTX64.EFI /efi/EFI/systemd/shimx64.efi
cp /usr/share/shim/mmx64.efi /efi/EFI/systemd/mmx64.efi
echo "systemd-bootx64.efi," | iconv -f us-ascii -t utf-16le > /efi/EFI/systemd/options.csv
openssl x509 -in /root/kernel_key.pem -inform PEM -out /root/kernel_key.der -outform DER
mokutil --import /root/kernel_key.der
efibootmgr --create --disk /dev/boot-disk --part boot-partition-id --loader '\EFI\systemd\shimx64.efi' --label 'Systemd-boot via Shim' --unicode '\EFI\systemd\systemd-bootx64.efi'
### 结束
bootctl list # 确认内核可启动
```

== stage3
=== 磁盘分区配置

如果需要 fstrim，对相应的加密分区添加 discard 挂载属性

=== 本地化

```bash
ln -sf ../usr/share/zoneinfo/Asia/Shanghai /etc/localtime
echo "en_US.UTF-8 UTF-8" > /etc/locale.gen
echo "zh_CN.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
eselect locale set en_US.utf8   # 设置系统默认语言 (建议用英文以免乱码) 可以在 bashrc 修改以达到桌面环境中文的效果
env-update && source /etc/profile && export PS1="(chroot) ${PS1}"
```

=== openrc

我十分不理解为什么 openrc 有配置网络的功能，所以我打算去除：
`/etc/portage/package.use/openrc`:
```txt
sys-apps/openrc sysv-utils -sysvinit -netifrc -newnet
```

改 sysvinit 为 openrc-init 并且重新编译：
```bash
echo kernel_cmdline+=" init=/sbin/openrc-init " > /etc/dracut.conf.d/openrc-init.conf
cd /etc/init.d
for n in $(seq 1 6); do ln -s agetty agetty.tty$n; rc-update add agetty.tty$n default; done
emerge --deselect sys-apps/sysvinit
emerge --ask --oneshot --newuse --verbose sys-apps/openrc
```

=== 系统配置

```bash
nano /etc/rc.conf # 配置系统服务
nano /etc/conf.d/keymaps # 键盘
nano /etc/conf.d/hwclock # 时钟选项
echo "gentoo" > /etc/hostname # 主机名
nano /etc/hosts # 网络名
dbus-uuidgen --ensure=/etc/machine-id # dbus
```

=== 网络和蓝牙配置
```bash
echo "net-wireless/iwd -standalone" > /etc/portage/package.use/iwd
emerge --ask net-misc/dhcpcd net-wireless/iwd net-wireless/bluez net-wireless/bluez-tools
rc-update add dhcpcd default
rc-update add iwd default
rc-update add bluetooth default
```

=== 添加用户和密码
```bash
USER=<用户名>
passwd
useradd -m -G wheel -s /bin/bash $USER # 记得修改这个Username
passwd $USER # 还有这个
echo "app-admin/doas persist" > /etc/portage/package.use/doas
emerge -a app-admin/doas # 使用doas，习惯sudo可以用sudo
touch /etc/doas.conf
chown -c root:root /etc/doas.conf
chmod -c 0400 /etc/doas.conf
echo "permit persist :wheel" > /etc/doas.conf
```

=== 添加软件
```bash
# TODO mlocate?
emerge --ask app-admin/sysklogd sys-process/dcron sys-apps/mlocate app-shells/bash-completion net-misc/openntpd app-editors/helix app-portage/gentoolkit
emerge --unmerge nano # 不喜欢nano
# 日志 cron bash补全 时钟调准 编辑用
crontab /etc/crontab # 初始化
rc-update add sysklogd default
rc-update add sshd default
rc-update add openntpd default
```

cronie 脚本：
```tab
0 */6 * * *     /usr/bin/modprobed-db store &> /dev/null
fstrim ......
```

添加文件系统工具：
```bash
emerge --ask sys-fs/e2fsprogs sys-fs/xfsprogs sys-fs/dosfstools sys-fs/btrfs-progs sys-fs/f2fs-tools sys-fs/ntfs3g sys-block/io-scheduler-udev-rules
```

=== 重启系统尝试登陆

chroot:
```bash
cd /
rm /stage3-*.tar.*
emerge --depclean
exit
```

liveCD:
```bash
cd
umount -l /mnt/gentoo/dev{/shm,/pts,}
umount -R /mnt/gentoo
reboot
```

== new world


gentoo 已经通过 pambase 依赖 xdg_pam 创建 xdg 相关环境变量，在用户模式下启动 dbus 提供会话总线，在用户模式下启动 pipewire 相关服务。添加用户在 audio，video，seatd 来获得 seatd 支持
