# 使用自己的 AI 继续开发

任意能读取本地文件并编辑代码的 AI 编程工具都可以使用本仓库。将完整仓库下载到电脑，在工具中打开仓库根目录。无需作者的 AI 账号、历史会话或插件。能否自动调用 Vivado 取决于你的工具权限和本机安装环境。

## 可直接复制的提示词

将下方文本交给自己的 AI，并填写最后一行的需求。

```text
请先阅读本仓库 AGENTS.md、README.md、DEVELOPMENT.md、docs/VALIDATION_2018.md。
这是面向 Windows Vivado 2018.2 的 Real Digital Boolean 三关双人 FPGA 游戏。
硬件顶层是 boolean_top，器件 xc7s50csga324-1，完整三关入口是 game_scene。
保留当前 Vivado 2018.2 兼容性、已有玩法与 HDMI 第三方版权声明。
不要修改 sources/ 参考材料，也不要把生成目录当作源代码修改。
先检查本机 Vivado 路径与已有工作区改动，再定位相关 RTL、地图和测试。
完成代码修改后补充回归，用 scripts/run_sim_2018.tcl 运行测试，
涉及综合逻辑、约束或时钟时再用 scripts/build_2018.tcl 验证构建。
如无法执行工具，请明确列出未执行的测试与原因，给出可手动运行的命令。
区分行为仿真、时序检查和实体板验证，不要把一种结果当作另一种结果。
未经我明确授权不要推送远端仓库，也不要修改无关的本地改动。
我的需求是【在这里填写具体需求】。
```

## 提需求时补充的信息

- 需要修改的关卡、角色、地图、机关或画面。
- 期望行为和可以重现的问题，最好附截图或按键步骤。
- 本机 Vivado 具体版本、开发板型号和安装路径。
- 可否运行长时间构建，可否连接实体板。

如果是更换开发板，还要提供器件完整型号、原理图、时钟、引脚和接口电气信息。随附 bit 不能直接用于其他型号的板卡。

## 已知问题优先项

当前第二关自动路线在毒液跳跃处失败。水平速度和短跳变更后，原单人路线尚未通过完整回归。请先复现，并结合用户提出的玩法目标决定如何调整路线、合作方式、地图或物理参数。不要删除失败断言来制造通过结果。

## 建议的修改流程

1. 阅读模块表，记录现有 Git 改动并创建功能分支。
2. 第二关地图改 `rtl/level2_map.vh`，第二关物理与机关改 `rtl/level2.v`，显示改 `rtl/level2_view.v`。第一关现在是 `forest`：地图改 `rtl/level1_map.vh`，物理与机关改 `rtl/level1.v`，显示改 `rtl/level1_view.v`（说明见 `docs/LEVEL1.md`）。第三关请从 `game.v`、`player_phys.v`、`map_rom.v`、`render.v` 查找。
3. 修改相关测试台，用定向断言说明预期，再运行全部九组回归。`tb_level2` 的已知路线失败需要单独记录。
4. 通过 Vivado 2018.2 构建，检查 DRC、时序、方法学和综合告警。保留现有边界说明，不能仅凭正 WNS 宣称全部接口签核。
5. 实板试玩并记录结果。如果没有实体硬件，标明未验证。
6. 更新说明与验证记录，由仓库所有者决定是否更新发布 bit 和推送。

## 常用验证命令

```powershell
# 全部回归
vivado.bat -mode batch -notrace -nojournal -source scripts/run_sim_2018.tcl

# 只跑第二关
vivado.bat -mode batch -notrace -nojournal -source scripts/run_sim_2018.tcl -tclargs tb_level2

# 综合、实现、bit 生成
vivado.bat -mode batch -notrace -nojournal -source scripts/build_2018.tcl
```

若命令不在 PATH 中，使用根目录 PowerShell 启动器并传入 `-VivadoBat`。同一工程的 GUI 和批处理应避免并发写入。

创建脚本使用显式文件清单。新增源码或测试时需更新 `scripts/common_2018.tcl` 以及相应创建逻辑。工程已存在时，应同步修改 Sources 或关闭后备份生成目录再重建。

当前仓库没有授予全部自有源码的统一开源许可证。公开下载和查看仓库不等于获得任意再许可或商业分发权，涉及再分发时请与作者确认，并保留第三方原有授权。
