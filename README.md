# Nexys 4 DDR · FPGA 智能红绿灯系统 V4

**Verilog traffic light controller** · Adaptive signals, pedestrian requests and a VGA city traffic simulation on Artix-7.

从一个十字路口开始，观察车辆请求怎样改变下一轮绿灯时长，再切到城市路网，看车流、行人过街、救护车优先和交通统计怎样联动。适合数字电路与 FPGA 课程设计、有限状态机和 VGA 实验，仅用于教学。

| 单路口 | 城市路网 | 交通分析 |
|:---:|:---:|:---:|
| ![单路口](src/preview/single.png) | ![城市路网](src/preview/map.png) | ![交通分析](src/preview/data.png) |

[观看交通仿真动图](src/preview/城市交通演示.gif) · [查看夜景](src/preview/night.png)

**[下载完整工程 ZIP](https://github.com/Laurevia/nexys4ddr-traffic-light/archive/refs/heads/main.zip)** · [单独下载 BIT](https://github.com/Laurevia/nexys4ddr-traffic-light/raw/refs/heads/main/BIT/traffic_city_v4.bit) · [中文学习手册](学习手册.md) · [引脚对照](docs/引脚对照表.csv)

## 直接上板

1. 准备 **Digilent Nexys 4 DDR**（`xc7a100tcsg324-1`）、USB 数据线、VGA 显示器和装有 Vivado 线缆驱动的电脑。仅在对应型号上使用此位流。
2. 全部拨码向下，连接 USB 编程口和 VGA，接通电源。在 Vivado 2019.2 打开 **Hardware Manager → Open Target → Auto Connect**。
3. 右击 `xc7a100t`，选 **Program Device**，指定 [`BIT/traffic_city_v4.bit`](BIT/traffic_city_v4.bit)，Debug probes file 留空。点 Program，完成后轻按 **CPU RESET**。无需重新综合。JTAG 下载断电失效，不写 Flash。

## 一分钟看懂两种模式

复位后默认单路口，东西绿灯、南北红灯，数码管起始显示 20 / 25。按上键 BTNU 切到城市路网，LD6 亮，数码管熄灭。此时拨起 SW15 可以看约一分钟的循环演示。

| 想做的实验 | 操作 | 对应源码 |
|---|---|---|
| 比较配时 | 单路口拨起 SW5，按左右键模拟来车，观察下一轮绿灯时长 | [路口控制器](traffic_plus/traffic_controller.v) |
| 申请过街 | 按中键 BTNC，观察当前相位何时转入行人通行 | [面板输入](traffic_plus/panel_inputs.v) |
| 观察拥堵 | 城市模式拨下 SW15，用左右键增加来车，按下键切换统计页 | [城市控制器](src/city_controller.v) |
| 模拟警笛 | 城市模式拨下 SW7 和 SW15，靠近板载麦克风播放[样音](src/SirenDemo.wav) | [声音检测](src/city_audio.v) |

想追踪完整信号路径，从 [顶层](src/traffic_city_top.v) 进入 [系统核心](src/traffic_city_core.v)，再看 [画面生成](src/city_scene.v)。

## 打开工程与验证

完整解压到可写的短英文路径，如 `D:/FPGA/traffic_city_v4/`，保留目录结构。双击 `00_Start.html` 可离线阅读带行号的源码和实验说明。

- **查看工程**　用 Vivado 2019.2（含 Artix-7 支持）打开 [`Vivado/traffic_city_v4.xpr`](Vivado/traffic_city_v4.xpr)。顶层为 `traffic_city_top`，图形初始化文件已附带。
- **没有板卡**　选择 Run Behavioral Simulation，检查控制台的 `TRAFFIC_CITY_CONTROLLER_PASS` 和 `passed = 1`。上面的演示来自 RTL 仿真。
- **重新生成**　在独立副本中打开 Vivado Tcl Console，切到项目根目录，关闭其他工程后执行 `source ./Build.tcl`。详见[学习手册](学习手册.md)及[历史实现报告](src/reports)。
- **扩展回归**　使用 Bash、Python 3 和 Icarus Verilog 12，在根目录运行 `bash src/tests/verify.sh`。最后应看到 `ALL_TESTS_PASS`。

### 校验下载

首次打开 Vivado 前，在全新副本根目录执行 PowerShell 的 `./Verify.ps1` 或 Linux 的 `sha256sum --quiet -c SHA256SUMS.txt`。Vivado 打开后可能更新工程文件。

位流 SHA-256 为 `2e7c4988aaf279eb249693006fea3e761a2d255476b432aa5b7ddf443b524f0e`。

## 许可

原创部分采用 [MIT](LICENSE)。使用时请保留版权及许可声明。[第三方文件说明](NOTICE.md)
