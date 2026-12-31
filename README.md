# 并肩通关 · Boolean FPGA 双人合作游戏

当前默认版本面向 **Windows + Vivado 2018.2**，包含三个可选关卡。项目使用 Verilog RTL、PS/2 键盘和 HDMI 输出，目标板为 Real Digital Boolean，器件为 **xc7s50csga324-1**。

**已知回归问题**　第二关自动按键路线仍有一项回归失败（当前仿真在 `crate shelf` 断言处失败，毒液跳跃段已通过），不能声称三关完整回归全部通过；详见[验证记录](docs/VALIDATION_2018.md)。

**当前主线更新（`main`）**　第 2 关右侧低台阶已修正到红笔标记位置，倒计时改为 180 秒，板载四位数码管按“分.秒”显示（开局 `03.00`，修复了 `13:00` 的显示问题），见 [第 2 关更新说明](docs/LEVEL2_UPDATE.md)。新版第一关“森林神庙”也已并入主线：真跷跷板配重、石箱垫脚石与缺口滑梯、按板闸门与空门洞渲染，见 [第一关说明](docs/LEVEL1.md)。

![游戏菜单](outputs/game/menu.png)

## 下载最新版

- 点击仓库绿色 **Code → Download ZIP**，解压整个压缩包。也可直接[下载 main 分支 ZIP](https://github.com/FANSHUHANG/boolean-forest-game/archive/refs/heads/main.zip)。
- 使用 Git 的下载者可运行下方命令，之后用 `git pull --ff-only` 更新。更新前先提交或备份自己的修改。

```powershell
git clone https://github.com/FANSHUHANG/boolean-forest-game.git
Set-Location boolean-forest-game
```

建议解压到短的英文路径，例如 `D:/FPGA/boolean-forest-game`，以减少旧版工具的路径问题。所有命令均在仓库根目录执行。无需 WSL，也无需安装本仓库作者使用的 AI 插件。

## 在自己的 Vivado 中部署

安装 Vivado 2018.2，并勾选 Spartan-7 器件支持。其他 Vivado 版本尚未验证，2018.1 和 2018.3 也需要各自复测。更换开发板需要适配器件、时钟与 XDC，随附 bit 仅适用于上述 Boolean 板。

### 方法一 · 使用 Vivado 图形界面

1. 启动 Vivado 2018.2，先关闭其他工程。
2. 在底部 **Tcl Console** 执行以下命令，将目录替换为自己的解压位置。

```tcl
cd {D:/FPGA/boolean-forest-game}
source scripts/create_2018.tcl
open_project vivado2018/andigan_2018.xpr
```

3. 确认设计顶层为 `boolean_top`，器件为 `xc7s50csga324-1`，约束文件为 `constraints/boolean.xdc`。
4. 点击 **Generate Bitstream**，同意运行综合和实现。生成文件位于 `vivado2018/andigan_2018.runs/impl_1/boolean_top.bit`。
5. 后续直接打开本机生成的 `vivado2018/andigan_2018.xpr`。创建脚本会保留已有工程，不会覆盖它。

仓库按源码分发，由脚本创建本机 `.xpr`。旧版 2025 工程保留在 Git 历史中，当前不再作为入口。

### 方法二 · 使用 PowerShell

将下方示例中的 Vivado 路径改为自己的安装位置。若 `vivado.bat` 已在 PATH 中，可以省略 `-VivadoBat`。

```powershell
# 创建工程并打开 GUI
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Invoke-Vivado2018.ps1 -Action Open -VivadoBat 'D:\Xilinx\Vivado\2018.2\bin\vivado.bat'

# 关闭同一工程的 GUI 后，运行全部九组仿真（其中 tb_level2 保留已知失败）
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Invoke-Vivado2018.ps1 -Action Test -VivadoBat 'D:\Xilinx\Vivado\2018.2\bin\vivado.bat'

# 综合、实现、生成 bit，并检查已约束路径和 DRC
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Invoke-Vivado2018.ps1 -Action Build -VivadoBat 'D:\Xilinx\Vivado\2018.2\bin\vivado.bat'
```

`Build` 成功后，将 bit 复制到 `outputs/boolean_top_2018.bit`，报告写入 `outputs/validation/`。只想试玩且硬件完全一致时，可使用仓库随附的[已生成 bit 文件](outputs/boolean_top_2018.bit)，打开文件页后点击下载按钮。

## 烧录与操作

1. 连接 Boolean 板的 USB/JTAG 与 HDMI，安装 Xilinx USB Cable Drivers。
2. 在 Vivado 中打开 **Hardware Manager → Open Target → Auto Connect**，确认发现 XC7S50。
3. 右键 **Program Device**，选择上方生成或随附的 `boolean_top_2018.bit`。这是易失性 JTAG 配置，断电后需要重载。此仓库未提供 Flash 固化流程。
4. PS/2 键盘数据和时钟接 Pmod B 的 2、1 脚。**必须先确认电平兼容，禁止将 5 V 直接接入 FPGA。** 接线与排错见[完整部署指南](docs/DEPLOY_VIVADO2018.md)。
5. 按数字 `1`、`2`、`3` 选关，再按 Enter 开始。红方使用 **A / D / W**，蓝方使用 **← / → / ↑**。BTN0 重开当前关卡，BTN1 返回同一个关卡选择界面。第二关支持 Enter 暂停。

| 关卡 | 合作目标 |
| --- | --- |
| 第一关 | 森林神庙：双人推石箱压按板开闸、斜坡跷跷板、水梯拉杆、红蓝双门 |
| [第二关](LEVEL2.md) | 通过液池、黄紫升降台与踏板机关，进入各自颜色的门 |
| 第三关 | 站在“+”按钮上将角色放大到 48×48 像素，托举队友登上上层平台并操作升降台。离开按钮后放大暂停。上层平台比原位置高 16 像素 |

![第三关角色在加号按钮处放大后的仿真画面](outputs/game/level3.png)

键盘参与菜单选关，SW0 至 SW5 可作为游戏内移动替代输入。使用键盘时先将这些开关置低。

## 让自己的 AI 继续修改

将完整仓库放进你的 AI 编程工具工作区，让它先读 [AGENTS.md](AGENTS.md)、[AI 开发指南](docs/AI_DEVELOPMENT.md) 和 [DEVELOPMENT.md](DEVELOPMENT.md)。指南提供可复制的提示词、模块定位、测试命令和兼容性要求。无需接入作者的账号或聊天记录。

## 验证与边界

本次构建的准确工具版本、九组回归结果、bit 哈希及报告见[验证记录](docs/VALIDATION_2018.md)。八组测试通过，`tb_level2` 已越过毒液跳跃段，仍在 `crate shelf` 断言处失败。第一关重做为 `forest` 森林神庙场景，第三关的放大按钮、48×48 上限、升高的平台和完整合作路线均通过仿真。工程已在 Windows Vivado 2018.2 中完成综合、实现和 bit 生成。实板 HDMI、键盘多键冲突和关卡操作仍需下载者在自己的硬件上确认。

已有 13 个输出端口未指定输出延迟，9 个异步输入使用 false path。已约束路径的时序结果不能作为完整板外接口时序签核。请保留报告中的告警并按需求评估。

历史 2025 文档与脚本已归档到 [docs/history](docs/history/README.md) 和 `scripts/legacy_2025/`，仅供追溯。HDMI 第三方源码和 bit 分发声明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
