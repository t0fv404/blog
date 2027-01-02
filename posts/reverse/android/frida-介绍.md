# frida介绍

感谢正己大佬开源:[安卓逆向这档事](https://github.com/ZJ595/AndroidReverse)

## 介绍

Frida 是一款开源的动态插桩工具，可以`插入`一些代码到原生App的内存空间去动态地监视和修改其行为，支持Windows、Mac、Linux、Android或者iOS，从安卓层面来讲，可以实现`Java`层和`Native`层`Hook`操作。
[项目地址](https://github.com/frida/frida)
[官网及使用文档](https://frida.re/)
[版本号对应关系](https://github.com/thelicato/frida-compatibility-matrix)

### 功能实现

frida注入的原理就是找到目标进程,使用ptrace跟踪目标进程获取mmap，dlpoen，dlsym等函数库的偏移获取mmap在目标进程申请一段内存空间将在目标进程中找到存放frida-agent-32/64.so的空间启动执行各种操作由agent去实现

| 组件名称     | 功能描述                                                     |
| :----------- | :----------------------------------------------------------- |
| frida-gum    | 提供了inline-hook的核心实现，还包含了代码跟踪模块Stalker，用于内存访问监控的MemoryAccessMonitor，以及符号查找、栈回溯实现、内存扫描、动态代码生成和重定位等功能 |
| frida-core   | fridahook的核心，具有进程注入、进程间通信、会话管理、脚本生命周期管理等功能，屏蔽部分底层的实现细节并给最终用户提供开箱即用的操作接口。包含了frida-server、frida-gadget、frida-agent、frida-helper、frida-inject等关键模块和组件，以及之间的互相通信底座 |
| frida-gadget | 本身是一个动态库，可以通过重打包修改动态库的依赖或者修改smali代码去实现向三方应用注入gadget，从而实现Frida的持久化或免root |
| frida-server | 本质上是一个二进制文件，类似于前面学习到的android_server，需要在目标设备上运行并转发端口，在Frida hook中起到关键作用 |

| 工具   | 优点                                                   | 缺点                                         |
| :----- | :----------------------------------------------------- | :------------------------------------------- |
| Xposed | 直接编写Java代码，Java层hook方便，可打包模块持久化hook | 环境配置繁琐，兼容性较差，难以Hook底层代码。 |
| Frida  | 配置简单，免重启hook。支持Java层和Native层的hook操作   | 持久化hook相对麻烦                           |

## frida安装

1.   `pip install frida-tools`(带最新的frida,建议用uv开一个新的环境)
2.   下载server(类似于ida的serve),版本一定要对应.[点击下载](https://github.com/frida/frida)
3.   把这个移动到安卓(一般建议data/local/tmp,不知道是约定还是必须),然后用`adb shell`打开,注意权限.
4.   注入

## frida注入

### 注入前的准备

```bash
frida-ps -U #查看当前手机运行的进程
frida-ps --help #查看help指令
```

### 注入模式与启动命令:

| 注入模式   | 描述                                                         | 命令或参数                                                   | 优点                                                         | 主要用途                                                    |
| :--------- | :----------------------------------------------------------- | :----------------------------------------------------------- | :----------------------------------------------------------- | :---------------------------------------------------------- |
| Spawn模式  | 将启动App的权利交由Frida来控制，即使目标App已经启动，在使用Frida注入程序时还是会重新启动App | 在CLI模式中，Frida通过加上 -f 参数指定包名以spawn模式操作App | 适合于需要在App启动时即进行注入的场景，可以在App启动时即捕获其行为 | 当需要监控App从启动开始的所有行为时使用                     |
| Attach模式 | 在目标App已经启动的情况下，Frida通过ptrace注入程序从而执行Hook的操作 | 在CLI模式中，如果不添加 -f 参数，则默认会通过attach模式注入App | 适合于已经运行的App，不会重新启动App，对用户体验影响较小     | 在App已经启动，或者我们只关心特定时刻或特定功能的行为时使用 |

Spawn模式

```bash
frida -U -f 进程名 -l hook.js
```

attach模式 ：

```bash
frida -U 进程名 -l hook.js
```

frida_server自定义端口

```avrasm
frida server 默认端口：27042

taimen:/ $ su
taimen:/ # cd data/local/tmp/
taimen:/data/local/tmp # ./fs1280 -l 0.0.0.0:6666
```

**注意端口转发**

### frida注入后的情况

```less
frida-ps --help
使用方式: frida-ps [选项]

选项:
  -h, --help            显示帮助信息并退出
  -D ID, --device ID    连接到具有给定ID的设备
  -U, --usb             连接到USB设备
  -R, --remote          连接到远程frida-server
  -H HOST, --host HOST  连接到HOST上的远程frida-server
  --certificate CERTIFICATE
                        与HOST进行TLS通信，期望的CERTIFICATE
  --origin ORIGIN       连接到设置了"Origin"头为ORIGIN的远程服务器
  --token TOKEN         使用TOKEN验证HOST
  --keepalive-interval INTERVAL
                        设置心跳包间隔(秒)，或设置为0以禁用(默认为-1，根据传输方式自动选择)
  --p2p                 与目标建立点对点连接
  --stun-server ADDRESS
                        设置与--p2p一起使用的STUN服务器地址
  --relay address,username,password,turn-{udp,tcp,tls}
                        添加与--p2p一起使用的中继
  -O FILE, --options-file FILE
                        包含额外命令行选项的文本文件
  --version             显示程序版本号并退出
  -a, --applications    只列出应用程序
  -i, --installed       包括所有已安装的应用程序
  -j, --json            以JSON格式输出结果
```

### 操作模式:

| 操作模式          | 描述                                                         | 优点                                                         | 主要用途                                             |
| :---------------- | :----------------------------------------------------------- | :----------------------------------------------------------- | :--------------------------------------------------- |
| CLI（命令行）模式 | 通过命令行直接将JavaScript脚本注入进程中，对进程进行操作     | 便于直接注入和操作                                           | 在较小规模的操作或者需求比较简单的场景中使用         |
| RPC模式           | 使用Python进行JavaScript脚本的注入工作，实际对进程进行操作的还是JavaScript脚本，可以通过RPC传输给Python脚本来进行复杂数据的处理 | 在对复杂数据的处理上可以通过RPC传输给Python脚本来进行，有利于减少被注入进程的性能损耗 | 在大规模调用中更加普遍，特别是对于复杂数据处理的需求 |

### 其他无关但常用的指令:

```bash
logcat |grep "D.zj2595"#日志捕获
adb connect 127.0.0.1:62001#模拟器端口转发
```

## 插件:

ida生成frida脚本(还可以改进,比如说jstring不能hook成功):[IDA&Frida 学习 - 吾爱破解 - 52pojie.cn](https://www.52pojie.cn/forum.php?mod=viewthread&tid=1759879&highlight=frida)

## 读写(常用脱壳):

```js
//一般写在app的私有目录里，不然会报错:failed to open file (Permission denied)(实际上就是权限不足)
var file_path = "/data/user/0/com.zj.wuaipojie/test.txt";
var file_handle = new File(file_path, "wb");
if (file_handle && file_handle != null) {
        file_handle.write(data); //写入数据
        file_handle.flush(); //刷新
        file_handle.close(); //关闭
}
```

