# Vivado 2018.2 部署指南

## 准备环境

- Windows，Vivado 2018.2，Spartan-7 器件包及 USB Cable Drivers。
- Real Digital Boolean，FPGA 为 `xc7s50csga324-1`，板载输入时钟 100 MHz。
- HDMI 显示器、USB/JTAG 线、PS/2 键盘及合适的电平转换接口。
- 将整个仓库解压到自己的目录，避免只下载单个 RTL 文件。建议短英文路径。

Vivado 可直接按器件创建工程，不要求另装 Boolean board files。工程不使用外部生成的 XCI 或 Block Design。HDMI 通过仓库中四个原始 HDL 文件和 Xilinx 7 系列原语实现。

## 创建与打开工程

在 Vivado Tcl Console 中运行以下命令，先将路径替换为本机位置。

```tcl
cd {D:/FPGA/boolean-forest-game}
source scripts/create_2018.tcl
open_project vivado2018/andigan_2018.xpr
```

以后只需 `open_project`。若提示工程已存在，请直接打开它。若必须从头创建，先关闭工程，将生成目录 `vivado2018` 改名留存，再运行创建脚本。源码始终在根目录的 `rtl`、`sim` 等目录中。

检查工程配置。

| 项目 | 值 |
| --- | --- |
| 器件 | xc7s50csga324-1 |
| 综合顶层 | boolean_top |
| 板级约束 | constraints/boolean.xdc |
| 默认仿真 | sim_1 / tb_game |
| 第二关集成入口 | rtl/level2.v 中的 game_scene |
| 设计语言 | Verilog |
| 测试台语言 | SystemVerilog，静态视频测试为 Verilog |

添加或删除源文件后，请同时更新 `scripts/common_2018.tcl` 的文件清单和现有工程的 Sources。创建脚本不会自动更新已经创建过的工程。

## 仿真与构建

批处理和 GUI 不应同时写入同一工程。关闭 GUI 后，在 Vivado Tcl Shell 或命令行用以下命令运行。`vivado.bat` 可替换为其完整路径。

```powershell
vivado.bat -mode batch -notrace -nojournal -source scripts/run_sim_2018.tcl
vivado.bat -mode batch -notrace -nojournal -source scripts/build_2018.tcl
```

只运行第二关回归。

```powershell
vivado.bat -mode batch -notrace -nojournal -source scripts/run_sim_2018.tcl -tclargs tb_level2
```

当前版本已知 `tb_level2` 路线失败，全部运行会返回非零状态，并继续报告其余测试结果。请参阅[验证记录](VALIDATION_2018.md)。指定其余七个测试台运行并通过时显示 `REGRESSION_SUITE_PASS 7`。构建通过时显示 `BUILD_2018_PASS`。脚本会自动创建尚不存在的工程，日志和报告位于 `outputs/validation/`。

GUI 中可在 Simulation Sources 上右键选中对应仿真集，设为活动集后运行 Behavioral Simulation。运行到测试台正常结束即可。批处理脚本已设置 runtime 为 all，请勿在 `$finish` 后再次继续运行，否则可能触发测试看门狗。

GUI 的 **Generate Bitstream** 会生成工程内 bit。批处理 `build_2018.tcl` 还会将成功的 bit 复制到 `outputs/boolean_top_2018.bit`。重新构建得到的 bit 可能因构建时间等元数据与随附文件哈希不同。

若实现和 bit 生成已经完成，只需重新导出报告和检查已有产物，可单独运行以下命令。它要求实现仍为完成状态，不会替换需要重新综合的逻辑。

```powershell
vivado.bat -mode batch -notrace -nojournal -source scripts/export_2018.tcl
Get-FileHash .\outputs\boolean_top_2018.bit -Algorithm SHA256
```

随附文件的预期哈希位于 `outputs/boolean_top_2018.bit.sha256`。修改源码并重新构建后，应使用本次新生成文件的哈希。

## PS/2 与板级接线

断电后接线。Pmod B 1 脚对应 PS/2 时钟 B15，2 脚对应数据 A15，地线共地。请结合 [Boolean 官方页面](https://www.realdigital.org/hardware/boolean)、本板原理图和实际适配器核对引脚方向。

传统 PS/2 键盘可能使用 5 V。选择支持开漏信号的双向 5 V ↔ 3.3 V 电平转换，低压侧接 FPGA，按转换器要求配置两侧上拉并共地。键盘供电按其额定值连接，禁止将 5 V 信号或电源直连 FPGA IO。只有确认键盘支持 PS/2 协议时，USB 转 PS/2 被动转接头才有可能工作。

板载管脚、数码管与 HDMI 的具体分配以 `constraints/boolean.xdc` 为准。更换板卡时，必须重新核对 IO 标准、供电、封装管脚、时钟频率和 HDMI 差分输出。

## 下载到 FPGA

1. 连接板卡编程口，在 Windows 设备管理器中检查驱动与设备是否正常。
2. Vivado 打开 Hardware Manager，选择 Open Target → Auto Connect。
3. 确认设备为 XC7S50，选择 Program Device，加载 `outputs/boolean_top_2018.bit` 或本机刚生成的工程内 bit。
4. HDMI 应显示三关菜单。数字选关与 Enter 需要键盘，不能仅靠板载移动开关完成选关。
5. 测试三关的红蓝移动、跳跃、合作机关、胜负及按钮。BTN0 重开当前关卡，BTN1 返回关卡选择界面。第二关增加暂停、继续和超时测试。

这是 JTAG 加载，断电后配置丢失。未验证 Flash 烧写，勿将易失性加载成功视为固化成功。

## 常见问题

- 找不到器件时，在 Vivado 安装器中补装 Spartan-7 支持。
- 找不到 `vivado.bat` 时，通过 `Invoke-Vivado2018.ps1 -VivadoBat` 指定完整安装路径，或使用 Vivado 自带 Tcl Shell。
- 中文或超长路径报错时，将整个仓库复制到短英文路径后重新创建工程。
- 键盘无反应时，核对 PS/2 协议、电平、地线、上拉和时钟数据顺序，并关闭 SW0 至 SW5。
- HDMI 无图像时，检查烧录目标、线缆、显示器输入源和兼容性。当前为 640×480 有效区、800×525 总时序，25 MHz 像素时钟，约 59.524 Hz。
- 综合顶层错误时，设回 `boolean_top`。`static_level_top` 仅供静态测试。
- 出现 DRC 管脚或电压错误时，修正源头配置，保留检查项。

## 实板验收边界

发布前未操作实体板。请记录显示器与键盘型号、三关试玩、按键冲突、复位、长时间运行和断电重载结果。另有 13 个输出端口无 output delay，9 个异步输入被 false path 排除，当前报告只覆盖其余已约束路径。
