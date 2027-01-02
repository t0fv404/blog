#import "/src/typst/site.typ": template
#show: template.with(
  title: "Rcore 项目阶段",
  description: "超级不喜欢操作系统",
  date: datetime(year: 2026, month: 12, day: 4),
  // modified: datetime(year: 2026, month: 11, day: 12),
  category: "从 0 到 1 的计算机之旅/Rcore",
  lang: "zh",
)

= Rcore 项目阶段

资料：
项目4：https://opencamp.cn/os2edu/camp/2026fall/stage/10
项目先导：https://opencamp.cn/os2edu/camp/2026fall/stage/5
arceos：https://rcore-os.cn/arceos-tutorial-book/
tgoskit：https://rcore-os.cn/tgoskits/docs/
Rust on Esp：https://docs.espressif.com/projects/rust/
esp32-p4：https://docs.espressif.com/projects/esp-dev-kits/zh_CN/latest/esp32p4/esp32-p4x-c5-function-ev-board/index.html

镜像命令：
```sh
# 原镜像
podman run -it --rm \
  -v "$(pwd)":/workspace \
  -w /workspace \
  ghcr.io/rcore-os/tgoskits-container:latest

# 添加了 qemu-system-riscv32
podman run -it --rm --pull=never \
  -v "$(pwd)":/workspace \
  -w /workspace \
  -e RUSTUP_TOOLCHAIN=nightly-2026-11-13 \
  localhost/tgoskits-container:rv32 \
```

== 编译
=== axbuild
==== xtask

Cargo 首先根据 .cargo/config.toml 的 xtask 别名，也就是 tg-xtask 启动了 axbuild 程序，这里就是构建程序。

在 axbuild 中建立解析命令参数为枚举量，最后运行 `ArceOS::new()?.execute(command).await` 进入 ArceOS 子命令。

==== 配置参数

在 `arceos/mod.rs` 中会先调用 `AppContext::prepare_arceos_request`，然后再调用 `self.resolve_arceos_request` 去处理参数。

我们可以用类似于 `cargo xtask arceos config show --package arceos-helloworld --arch aarch64` 来查看配置。

顺序：
+ 项目默认值的设置，它会先确认环境变量是否存在，并且读入，比如 SMP 设置的数字之类的。
+ 确认是否有被显式设置的选项，没有则从快照中读取配置。
+ 有设置则展开设置，有 `--config` 则读文件并叠加，如果 CLI 和文件的指定有冲突则报错。否则使用结构体默认值。
+ 返回一个 `ResolvedBuildRequest` 执行用的变量和 `ArceosCommandSnapshot` 下次用的快照。

比较重要的有以下设置：
- arch: CPU 架构
- target: Rust 编译目标
- preset: 内置构建方案
- package: 目标 APP
- FEATURES: 传递给 Cargo features
- 各类操作系统参数：比如 SMP，运行配置路径等等
- app-c：c 语言程序

各类配置文件：
- 命令快照 `tmp/axbuild/.arceos.toml`: 配置快照。
- 构建配置 `build-*.toml`: 普通应用使用 `--config` 获取，可以使用 `defconfig <预设>` 导出到 `tmp/axbuild/config/<package>/build-<target>.toml`，并更新快照。
- QEMU 运行配置 `qemu-*.toml`: 普通 arceos qemu 用 `--qemu-config`，其次用可继承的旧路径，最后回退到 `os/arceos/configs/qemu/qemu-<arch>.toml`。
- 生成的 Cargo 配置 `config-*-dynamic.toml`: 普通 Rust std 路径生成在 `<Cargo target 目录>/axbuild/std/` 下，由底层 Cargo 用 `--config` 读取

==== 参数转化

使用 `--plan` 可以确切地查看转化的参数和使用的 json 文件

使用 `run_build_request` 转化参数为 cargo 参数并且尝试编译，进入后会分成两个分支，一个是 Rust 程序分支，另一个 C 程序分支。

共同路线：
+ 设置 debug/release
Rust:
+ 在 `build/cargo_config.rs` 读取 workspace metadata（可以理解为工作区目录索引和编译开关索引）。这里需要它是因为要确认相应应用哪里需要开启对应 feature。
+ 如果我们前面的 config 设置了 freestanding （目前所有预设 toml 默认为 false）如果为 false，则使用 Rust std 应用，否则用来编译裸机程序。
+ 根据不同路线选择去读取 scripts/targets 内的 json 文件，并且合并前面的配置，生成 Cargo 配置。具体步骤需要时再看。

最后使用 ostool 启动一个新 cargo 编译相应软件。

=== 个人修改

// TODO

== 操作系统初始化

我们跟着 RV64 的入口查看，大致确认一下目前的启动方式。首先我们要去 someboot 模块去查看源码。

=== 构建

// TODO 链接脚本和编译方式

=== 初始化
==== 基本初始化

首先是入口函数 `_head` 和 `kernel_entry`:
```rust
#[unsafe(naked)] // 不生成函数初始和收尾代码
#[unsafe(no_mangle)]
#[unsafe(link_section = ".head.text")]
pub unsafe extern "C" fn _head() -> ! {
    naked_asm!(
        ".option push", // 保存当前汇编选项
        ".option norvc", // 禁止编码成 16 位压缩指令
        ".option norelax", // 禁止链接器把这对指令松弛成别的形式
        "2: auipc t0, %pcrel_hi({kernel_entry})", // 计算 kernel_entry 到 t0
        "jalr zero, %pcrel_lo(2b)(t0)", // 跳转到 t0 地址
        ".option pop", // 恢复汇编选项
        // 下面的都是镜像头数据
        // text_offset
        ".quad {text_offset}",
        // image_size ".quad __kernel_load_end - _head",
        // flags
        ".quad {flags}",
        // version + reserved
        ".word {version}",
        ".word 0",
        // reserved
        ".quad 0",
        // magic + magic2 + reserved
        ".quad {magic}",
        ".word {magic2}",
        ".word 0",
        kernel_entry = sym kernel_entry,
        text_offset = const RISCV_LINUX_IMAGE_TEXT_OFFSET,
        flags = const RISCV_LINUX_IMAGE_FLAGS,
        version = const RISCV_LINUX_IMAGE_VERSION,
        magic = const RISCV_LINUX_IMAGE_MAGIC,
        magic2 = const RISCV_LINUX_IMAGE_MAGIC2,
    )
}
```

`_header` 这里单独设置两个命令，是因为 RISC-V Linux Image 头的前两个指令槽合计必须占 8 字节。这样加载器就能固定偏移读取镜像头，所以这里本质是设置镜像头。

```rust
// 因为上电时 a0 默认为 hart ID（硬件线程编号），a1 为设备数 FDT 地址，故而这里有参数
#[unsafe(naked)]
pub unsafe extern "C" fn kernel_entry(_hart_id: usize, _fdt_addr: usize) -> ! {
    naked_asm!(
        ".option push",
        ".option norelax", // 防止生成依赖 gp 已经有效的形式
        // gp 是寄存器 x3，表示全局变量的地址基准，类似于 bp
        "lla gp, __global_pointer$", // 按链接给的地址建立 gp
        ".option pop",
        "mv t2, a1",
        "lla sp, __cpu0_stack_top", // a0 保存链接脚本预留的栈顶地址
        "addi sp, sp, -{boot_info_stack_size}", // 开辟栈空间
        // 下面指令分别在栈上存放下列数据
        // AXBI 标记
        // 版本号
        // 存放空间的总长度
        // hart ID
        // 早期异常原因字段置 0
        // 早期异常 pc 字段置 0
        // 早期异常附加值字段置 0
        "li t0, {abi_magic}",
        "sw t0, {abi_magic_offset}(sp)",
        "li t0, {abi_version}",
        "sh t0, {abi_version_offset}(sp)",
        "li t0, {record_size}",
        "sh t0, {record_size_offset}(sp)",
        "sd a0, {hart_id_offset}(sp)",
        "sd zero, {cpu_meta_paddr_offset}(sp)",
        "sd zero, {early_trap_cause_offset}(sp)",
        "sd zero, {early_trap_pc_offset}(sp)",
        "sd zero, {early_trap_value_offset}(sp)",
        "csrw sscratch, sp", // 把启动记录的地址放入 sscratch
        "mv tp, zero",
        "mv a0, t2", // 把 FDT 放回第一个参数寄存器
        "lla t1, {primary_head_entry}",
        "jr t1", // 调用 primary_head_entry
        primary_head_entry = sym primary_head_entry,
        abi_magic = const super::boot::ABI_MAGIC_VALUE,
        abi_version = const super::boot::ABI_VERSION_VALUE,
        record_size = const super::boot::RECORD_SIZE,
        boot_info_stack_size = const super::boot::STACK_SIZE,
        abi_magic_offset = const super::boot::ABI_MAGIC_OFFSET,
        abi_version_offset = const super::boot::ABI_VERSION_OFFSET,
        record_size_offset = const super::boot::RECORD_SIZE_OFFSET,
        hart_id_offset = const super::boot::HART_ID_OFFSET,
        cpu_meta_paddr_offset = const super::boot::CPU_META_PADDR_OFFSET,
        early_trap_cause_offset = const super::boot::EARLY_TRAP_CAUSE_OFFSET,
        early_trap_pc_offset = const super::boot::EARLY_TRAP_PC_OFFSET,
        early_trap_value_offset = const super::boot::EARLY_TRAP_VALUE_OFFSET,
    )
}
```

这里是建立 gp 和存放 Hart ID。

```rust
fn primary_head_entry(fdt_addr: usize) -> ! {
    super::relocate::apply();
    primary_entry(fdt_addr)
}
```

可以看到这里有两个函数，我们分开看看。

```rust
pub fn apply() {
    let load_offset = get_load_offset();
    unsafe {
        crate::elf::apply_reloc(
            load_offset,
            ext_sym_addr!(__rela_dyn_begin) as _,
            ext_sym_addr!(__rela_dyn_end) as _,
            R_RISCV_RELATIVE,
        );
        ax_cpu::cache::flush_icache_all();
    }
}

// 计算基质的偏移
fn get_load_offset() -> i128 {
    sym_addr!(_head) as i128 - VM_LOAD_ADDRESS as i128
}
```

由于 MMU 还没有开启，内核镜像需要修正重定位地址为当前装载空间能够使用的地址。这里通过计算基质偏移来重定向一遍函数地址。

```rust
fn primary_entry(fdt_addr: usize) -> ! {
    clear_bss(); // 清空 bss 空间和 cpu0_stack 空间
    early_trap_init(); // 初始化早期 trap
    unsafe {
        crate::fdt::FDT_ADDR = fdt_addr; // 把 fdt 地址登记在一个全局变量
    }

    // 开启 SBI 的输出接口
    <<super::Arch as crate::ArchTrait>::Console as crate::console::ArchConsoleOps>::init();
    println!("RISC-V64 SBI kernel entry.");

    // 表示内核占用的首尾地址
    let kernel_code_start_lma = ext_sym_addr!(_head);
    let kernel_code_end_lma = ext_sym_addr!(__kernel_code_end);

    // 保存内核占用和建立物理内存图
    crate::entry::primary_init_early(PrimaryCpuInitInfo {
        kernel_start: kernel_code_start_lma.into(),
        kernel_end: kernel_code_end_lma.into(),
        kernel_start_link: crate::consts::VM_LOAD_ADDRESS.into(),
    });
    // 从 SBI 中读取一秒走多少 tick，没有就设置默认值
    super::initialize_timebase();
    // 开启 mmu
    super::paging::enable_mmu(crate::console::early_mmio())
}
```

这里可以说是真正开始初始化，后续我们再看如何初始化的，我们只需要知道 MMU 启动后我们跳到了下面的函数：
```rust
#[unsafe(naked)]
pub(crate) unsafe extern "C" fn mmu_entry() -> ! {
    naked_asm!(
        ".option push",
        ".option norelax",
        "lla gp, __global_pointer$", // 重新设置 gp
        ".option pop",
        "lla t0, {mmu_entry_rust}", // 跳到 mmu_entry_rust
        "jr t0",
        mmu_entry_rust = sym mmu_entry_rust,
    )
}

fn mmu_entry_rust() -> ! {
    super::relocate::reset(); // 恢复重定向
    super::trap::setup();
    crate::prime_entry() // 最后入口
}
```

这里是做了启动 mmu 的准备处理，只有经过这两个函数，才能进入 main。

```rust
/// Entry point after enabling MMU
fn prime_entry() -> ! {
    // 保持中断关闭
    ax_cpu::interrupt::disable_irqs();
    // 结束控制台静默，如果使用 MMIO 串口就要修改地址
    unsafe { console::finish_relocation() };
    println!("MMU ok...");
    #[cfg(target_arch = "aarch64")]
    arch::prepare_power();

    println!("Trap vector at {:#x}", arch::Arch::trap_addr());

    // 更新内存图
    mem::memory_map_setup();
    mem::print_memory_map();

    // 跳转入口
    unsafe extern "C" {
        fn __someboot_main() -> !;
    }

    let entry = __someboot_main as *const () as usize;
    let sp = smp::primary_stack_top_virtual().expect("the primary boot stack is reserved");
    println!(
        "Jumping to main entry point at {:#x} with SP {:#p}",
        entry, sp as *const u8
    );
    arch::Arch::jump_to(entry, sp)
}
```

==== 异常初始化

```rust
fn early_trap_init() {
    // 清空本 hart sstatus.SIE
    super::disable_local_irqs();
    // 设置始终为最大值，避免初始化时时钟中断
    let _ = super::sbi::set_timer(u64::MAX);

    // 如果镜像的链接虚拟地址和构建时配置的物理装载地址一致
    // 则安装启动向量
    if crate::consts::VM_LOAD_ADDRESS == crate::consts::KERNEL_LOAD_ADDRESS {
        super::trap::setup();
    }
}
```

```rust
pub unsafe fn install_boot_vector() {
    // SAFETY: the owner retains the CPU vector and the supervisor stack contract.
    unsafe {
        core::arch::asm!("csrw stvec, {}", in(reg) boot_vector(), options(nostack));
    }
}
```

这里所谓的异常向量就是内核 trap 入口，并且由于地址低两位被对齐必然是 00，根据指令集来说等于启动了 Direct 模式。这样就会导致交给 S 模式的异常 和中断都先到同一个入口，软件再读 scause 区分原因。

==== 内存初始化

```rust
pub(crate) fn primary_init_early(params: PrimaryCpuInitInfo) {
    // 先登记镜像占用和地址差，再读取 FDT /chosen/bootargs 等启动信息放入全局变量。
    // 之前 relocate::apply() 用地址差修指针；这里把物理基址和链接基址的差保存下来，后面建映射、算跳转地址还要用。
    prepare_primary(params, None);
    // 从 fdt 中建立内存布局，实际上就是获得内存起始地址和大小。
    // 并且尝试选择早期串口，没有有效选择则沿用 SBI。
    // 最后在空闲 RAM 中创建早期分配器，保存一份 FDT 副本，预留逐核区域和栈。
    finish_primary();
}

pub(crate) fn finish_primary() {
    crate::mem::establish_boot_memory_map(); // 见下
    if let Err(reason) = select_boot_console() { // 从启动参数中查看是否要求换成直接访问串口寄存器
        crate::console::report_initialization_failure(reason);
    }
    if let Some(cmdline) = crate::cmdline::cmdline() {
        println!("{cmdline}");
    }
    println!("VM Load @PA:{:#x}", crate::mem::kimage_range().start);
    println!("VM Load Offset: {:#x}", crate::mem::vm_load_offset());

    crate::mem::start_boot_allocation(); // 初始分配
}

pub(crate) fn establish_boot_memory_map() {
    #[cfg(efi)]
    crate::efi_stub::init_boot_memory_map();
    #[cfg(not(efi))]
    // 设置内存大小、位置以及是否可分配的配置存入内存图
    // 如果 fdt 还传递了 initramfs，需要保留所在页
    crate::fdt::init_memory_map();

    // 设置内存镜像的位置
    let kernel_range = kimage_range();
    // 再一次更新内存图
    let result = add_memory_descriptor(MemoryDescriptor {
        physical_start: kernel_range.start,
        size_in_bytes: kernel_range.end - kernel_range.start,
        memory_type: MemoryType::KImage,
    });
    if let Err(error) = result {
        #[cfg(target_arch = "loongarch64")]
        println!(
            "KImage reservation failed: range={kernel_range:#x?}, entries={}, error={error:?}",
            memory_map().len(),
        );
        panic!("failed to add KImage memory descriptor {kernel_range:#x?}: {error:?}");
    }
    reserve_arch_early_ranges();
}

// 找到一个大于 8 MiB 的连续 Free 区间，否则报错
pub(crate) fn start_boot_allocation() {
    print_memory_map();

    let mut free_range = None;

    for desc in memory_map().iter() {
        if desc.memory_type == MemoryType::Free && desc.size_in_bytes > 8 * MB {
            free_range = Some(desc.physical_start..(desc.physical_start + desc.size_in_bytes));
            break;
        }
    }

    // 启动 bump_alloctor 分配器
    ram::init(free_range.expect("No free memory"));

    // 用分配器存放一份设备树
    crate::fdt::save_fdt();
    // 为每个 CPU 预留栈空间
    crate::smp::alloc_percpu();
}
```

这里就是构建内存布局，这时候的布局大致为：
+ 固件保留区
+ 内核映像
+ DTB 副本：固件给的硬件说明，被复制过来
+ 逻辑 CPU 0 的槽位：主核使用
+ 逻辑 CPU 1 的槽位：次核使用
+ 启动页表
+ 空闲空间

而 CPU 槽位数据：
+ 逐核数据空间：存放 CPU 数据
+ PerCpuMeta：填入 CPU 管理的硬件信息
+ 栈

另外讲讲串口和 SBI 的区别：串口是传字节的设备；SBI 是内核可以用来请固件代为输出的接口。
真实板子上，CPU 把字节放在 UART 上，而 QEMU 会直接把 UART 输出在终端中。

接下来看看启动 mmu：
```rust
pub fn enable_mmu(early_mmio: Option<MemoryDescriptor>) -> ! {
    // 使用刚才的分配器申请页表帧，建立启动映射
    let uart_mapping = setup_page_table(early_mmio).unwrap_or_else(|error| {
        crate::entry::abort_boot(format_args!(
            "failed to set up the RISC-V boot page table: {error}"
        ))
    });

    // 取跳转目标的 PA
    let mmu_entry_phys = super::entry::mmu_entry as *const () as usize;
    // 新栈顶位置，启动主核的栈位置
    let v_sp = crate::smp::primary_stack_top_virtual()
        .expect("primary reserved stack must be addressable before final per-CPU initialization");
    // 跳转目标的 VA
    let v_entry = __kimage_va(mmu_entry_phys) as usize;

    println!("MMU Entry point at physical address: {:#x}", mmu_entry_phys);
    println!("Enabling MMU and jumping to {v_entry:#x}, sp={v_sp:#x}");

    // 暂停早期控制台避免使用旧地址
    // SAFETY: the boot CPU owns the console and local interrupts are masked.
    unsafe { crate::entry::begin_mmu_switch(uart_mapping) };
    // 设置页表位置
    super::write_satp(crate::mem::mmu::boot_table_addr());

    // 调用目标函数
    unsafe {
        asm!(
            "mv sp, {sp}",
            "jr {entry}",
            sp = in(reg) v_sp,
            entry = in(reg) v_entry,
            options(noreturn)
        );
    }
}
```

=== `__someboot_main`

在 `platforms/axplat-dyn/src/boot.rs` 的 `main` 函数中，是通过宏导出为 `__someboot_main` 的函数。

先看看宏代码：
```rust
unsafe { somehal::initialize_primary_runtime() };
somehal::init(&Kernel);

pub unsafe fn initialize_primary_runtime() {
    // ...

    // 查找各个核心的预留空间
    let reserved = smp::reserved_percpu_layout().expect("someboot must reserve CPU areas");
    let region = ax_percpu::PerCpuRegion::new(
        NonNull::new(reserved.runtime_base as *mut u8).expect("CPU area base must be nonzero"),
        reserved.area_stride,
        NonZeroU32::new(reserved.area_count).expect("the primary CPU requires an area"),
    );
    // 写入逐核对象，也就是一个全局变量，但是每个 CPU 都有自己的副本。
    unsafe {
        ax_percpu::initialize_layout(region).expect("failed to initialize CPU areas");
        // 将早期控制台管理权交给 somehal
        console::initialize();
        someboot::initialize_primary_runtime();
    }
    #[cfg(target_arch = "x86_64")]
    timer::initialize_counter();
}
```

没有很具体查看，大致了解一番。

```rust
#[somehal::entry(Kernel)]
fn main() -> ! {
    let mut args = 0;
    if let Some(fdt) = somehal::fdt_addr_phys() {
        args = fdt;
    }

    // 查找主核 id
    let cpu_idx = somehal::smp::early_current_cpu_idx();
    // 绑定主核和它的逐核区
    bind_current_cpu(cpu_index(cpu_idx))
        .unwrap_or_else(|error| panic!("failed to bind the primary CPU-local area: {error}"));
    // 接受 someboot 的启动资源
    unsafe { somehal::initialize_boot_resources() };
    // ...
    // 跳转到 arceos 的 rust_main
    ax_plat::call_main(cpu_idx, args)
}
```

接下来就是 arceos 的 axruntime 的 bootstrap.rs 了，也就是说是真正的 rust_main。
