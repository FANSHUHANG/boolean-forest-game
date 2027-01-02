# Vivado 2018.2 发布验证记录

> 2027-01-01 第 3 关双门改为“倒角门框 + 火焰/水滴徽记”风格（保留第 2 关门的金框、橙火黄芯、青水滴白芯与短横条）后重新构建：本轮重跑 `tb_visual`（新增金框、内凹底、火焰侧焰/焰心、水滴/白芯与横条断言）与 `tb_game` 均通过；实际 RTL 首帧与确认的预览图逐像素一致（差异 0），已更新 `outputs/game/level3.png`；正式版 bit SHA-256 为 `E61B69BBC5EB9332B5BE1149EDA571B4611E189CC86F0863224BBCA03A6F29A5`，时序 WNS `7.873 ns`、WHS `0.039 ns`，DRC 0 违规、方法学 0 违规、布线错误 0，Slice LUTs `10738`、Registers `967`、Block RAM Tile `11.5`、DSP `0`。下方早先记录为历史值。

> 2027-01-01 第 3 关补上左上角宝石计数（计时器右侧两枚 `9×8` 计数槽，拾取后变米白）并把双门改为统一倒角浮雕格式后重新构建：本轮只改动渲染层，重跑 `tb_visual`（新增门倒角与宝石计数槽断言）与 `tb_game`（完整按键通关、宝石拾取/重置）均通过；实际 RTL 首帧已更新 `outputs/game/level3.png`；正式版 bit SHA-256 为 `70AB7F7BC2E06238F9FA70546DC8726D80980DC690AD84726AED368DF01AC280`，时序 WNS `6.507 ns`、WHS `0.055 ns`，DRC 0 违规、方法学 0 违规、布线错误 0，Slice LUTs `10900`、Registers `963`、Block RAM Tile `11.5`、DSP `0`。下方早先记录为历史值。

> 2027-01-01 第 3 关加入红/蓝可选宝石、左上角倒计时与统一倒角浮雕机关后重新构建：`tb_game`（含红/蓝宝石分别拾取、重开清空和完整按键通关）、`tb_resize`、`tb_visual`、`tb_controls`、`tb_feel`、`tb_static_level` 通过；`tb_level2` 仍复现既有 `crate shelf` 失败（frame=2729），`tb_navigation` 因本地工程缺少 `sim_navigation` 仿真集未能启动。实际 RTL 首帧已更新 `outputs/game/level3.png`；正式版 bit SHA-256 为 `D577349362BAD580D4993AD7C3B7A392C21F5C7C6A7DEEC1CF9B1388369AB929`，时序 WNS `8.215 ns`、WHS `0.082 ns`，DRC 0 违规、方法学 0 违规、布线错误 0，Slice LUTs `10722`、Registers `963`、Block RAM Tile `11.5`、DSP `0`。下方早先记录为历史值。

> 2027-01-01 第 2 关背景改为分层丛林古庙壁画（v5）后完成块 RAM 瓦片化并重新构建：`rtl/level2_bg_v5.vh` 仅保留固定调色板、程序化墙面底色 `bg_v5_base_idx` 与 `temple_bg_pixel`，装饰层改为 `rtl/level2_bg_map.hex`（80×60 瓦片地图）与 `rtl/level2_bg_tiles0.hex` / `rtl/level2_bg_tiles1.hex`（714 个 8×8 唯一瓦片，拆为 32K 与 16K 两个存储体）；`temple_view` 增加 `clk` 并改用三块同步读 Block RAM，流水线地址寄存器加 `DONT_TOUCH` 以阻止被 RAMB 输出寄存器吸收。实际 RTL 首帧与确认的 v5 预览全帧逐像素差异为 0（231,320 个背景像素 + 75,880 个前景遮罩像素）；正式版 bit SHA-256 为 `3F24C388224F56CCF86E727E922817339B450028E26EC0AFA22746EF772888ED`，时序 WNS `9.681 ns`、WHS `0.037 ns`，DRC 0 违规、方法学 0 违规、布线错误 0，Slice LUTs `10202`（原组合查表版 `17851`，约 -42.9%）、Registers `950`、Block RAM Tile `11.5`（11×RAMB36 + 1×RAMB18，占 75 的 15.33%）、DSP `0`。本轮未重跑完整 `tb_level2` 回归。下方早先记录为历史值。

> 2027-01-01 第 2 关背景改为丛林古庙像素浮雕后再次构建：实际 RTL 首帧与确认的 v4 背景预览逐像素一致（全部 231,320 个可见背景像素差异为 0，75,880 个前景遮罩像素与旧帧差异为 0）；正式版 bit SHA-256 为 `7B62C3ECBE14703E89DFDF2B2BEF94E8D78563BE155F5FF80C29E52F2D22FCBA`，时序 WNS `7.824 ns`、WHS `0.079 ns`，DRC 0 违规，Slice LUTs `10537`、Registers `919`。下方早先记录为历史值。

> 2027-01-01 第 2 关压力按钮判定框收紧至 `21 px` 并重新构建：判定边界专项仿真通过（按钮 1 `[177,198)`、按钮 2 `[493,514)`），`tb_level2` 仍复现原有 `crate shelf` 断言失败（frame=2729）；正式版 bit SHA-256 为 `E212B8C235FE48F1051CA5FD7FBFE9157AFBE26FCC92E7319291E842383E4877`，时序 WNS `8.601 ns`、WHS `0.083 ns`，DRC 0 违规，Slice LUTs `10079`、Registers `915`。下方早先记录为历史值。

> 2027-01-01 第 2 关火池、水池、毒池改为“细波分层”美术后再次构建：实际 RTL 首帧与方案 A 预览逐像素一致，液池区域外像素变化为 0；正式版 bit SHA-256 为 `30B17F988891A57383E36D1D521B4C1DB69A176CE0C25E87B81711CCDC225096`，时序 WNS `8.978 ns`、WHS `0.122 ns`，DRC 0 违规，Slice LUTs `10046`、Registers `915`。`tb_level2` 仍复现原有 `crate shelf` 断言失败（frame=2729）。下方 2026-12-31 及更早的仿真统计与旧 bit 数值为历史记录。

> 2026-12-31 第 2 关按钮改为 `21×7`、拉杆缩到 `3/4` 后再次构建：实际 RTL 首帧与确认预览逐像素一致，另已仿真核对按钮踩下到 `5 px` 高及拉杆拉下镜像状态；正式版 bit SHA-256 为 `94E0E954FD851D924557108D784238069265079B9E4BB3C311B3A5B5D3D761B3`，时序 WNS `8.276 ns`、WHS `0.122 ns`，DRC 0 违规。`tb_level2` 复现原有 `crate shelf` 断言失败（frame=2729）；本轮未重跑其余回归。下方 2026-12-30 的仿真统计与旧 bit 数值为历史记录。

验证日期为 2026-12-30，工具为 Windows Vivado 2018.2，SW Build 2258646，IP Build 2256618。测试与构建在独立发布工作副本中进行，未覆盖原开发目录的未提交修改。

## 结论与已知问题

**当前八组回归中七组通过，第二关自动路线仍在毒液跳跃处失败。**

本轮统一第三关门与平台的神庙石砖外观，补足橙青实体墙面、内外门框、亮色平台顶沿、分段石砖侧面和底部阴影。另保留角色放大和平台高度调整。放大上限从 32×32 提高到 48×48 像素，即原始 16×16 角色的三倍。只有角色脚底持续压住“+”按钮时才增长，离开按钮后立即暂停，回到按钮会继续增长。上层平台、出口地面和升降终点均上移 16 像素，相关碰撞、渲染及按键路线同步更新。缩小按钮仍可将角色恢复到正常尺寸。

2026-12-30 使用 Windows Vivado 2018.2 重跑全部八组回归。`tb_game`、`tb_resize`、`tb_visual`、`tb_controls`、`tb_feel`、`tb_static_level` 和 `tb_navigation` 通过。`tb_level2` 保留原有失败断言，并在毒液跳跃段复现失败。新增断言覆盖角色放大上限、离开按钮时暂停、回到按钮后继续增长、上层平台渲染和升降平台的新终点高度。本次视觉回归还检查了橙色与青色实体门墙、门框颜色层次，以及平台顶沿、砖石侧面和底部阴影。

`tb_level2` 从菜单选择第二关，经 PS/2 串行按键驱动。在当前测试的第 441 帧，红方从低层右侧尝试向左跨越毒液时触发死亡，测试以 `route death/timeout` 失败。此前红方到达 x=416、y=376，跳跃后在 x=344、y=375 附近仍未跨出毒液碰撞区域，随后回到出生点。完整路线没有使用坐标注入。

该现象需要结合最新短跳参数、地图与合作玩法目标继续修复或重新设计路线。尚未证明所有可能的合作路线都不可通关。测试在此中止，因此本次未执行到第二关后续机关定向断言及完整 90 秒超时段，不能将旧版 2025 的相关结果沿用为本次通过证据。

## 仿真结果

| 测试台 | 结果 | 本次范围 |
| --- | --- | --- |
| tb_game | PASS | 第一关和第三关按键合作路线，含放大、按钮、上层平台、升降机关 |
| tb_level2 | FAIL | 菜单与 PS/2 输入成功，毒液跳跃处失败，后续段未执行 |
| tb_resize | PASS | 48×48 放大上限、按钮按压门控、暂停与继续、角色支撑和固定种子随机输入 |
| tb_visual | PASS | 第三关角色映射、按钮、橙青门墙、石砖平台层次及升降轨道像素检查 |
| tb_controls | PASS | PS/2 接收、扩展键与译码相关断言 |
| tb_feel | PASS | 急停、跳跃缓冲、离台宽容等断言 |
| tb_static_level | PASS | 一帧 800×525 回绕与有效视频区域 |
| tb_navigation | PASS | BTN0 重开当前关卡，BTN1 返回关卡选择界面 |

[机器可读结果](validation/simulation_results.json) 记录各测试期望及实际通过标记，对应的 `.txt` 文件保存仿真输出。日志中的工作目录已替换为 `<repository>`。主测试使用缩短帧间隔，行为仿真并不验证真实 HDMI 电气输出。

复现全部测试或单独复现失败场景。

```powershell
vivado.bat -mode batch -notrace -nojournal -source scripts/run_sim_2018.tcl
vivado.bat -mode batch -notrace -nojournal -source scripts/run_sim_2018.tcl -tclargs tb_level2
```

脚本会继续执行其余选中的测试，在有失败时返回非零状态。请保留这个失败行为，以便后续 AI 修复后验证。

## 工程与 bit 构建

在 Vivado 2018.2 中重新完成综合、布局布线、报告导出和 bit 覆盖生成。构建使用 `scripts/build_2018.tcl` 与 `scripts/export_2018.tcl`。[阶段输出摘录](validation/build_stages.txt) 记录本次构建结果。

| 项目 | 结果 |
| --- | --- |
| 已约束路径 WNS / WHS | 7.945 ns / 0.122 ns |
| TNS / THS | 0 / 0 |
| 布线错误 | 0 |
| DRC / 方法学违规 | 0 / 0 |
| LUT / 寄存器 | 9284 / 910 |
| BRAM / DSP | 0 / 0 |
| BUFG / MMCM | 3 / 1 |
| bit 大小 | 2192119 字节 |
| bit SHA-256 | `bb99e5432db51c8eebf0625598ea39685bcfd5a9159afd6db2a4ea675938eb05` |

随附 [bit](../outputs/boolean_top_2018.bit)、[构建清单](validation/build_manifest.json)、[时序](validation/timing_summary_2018.rpt)、[DRC](validation/drc_2018.rpt)、[资源](validation/utilization_2018.rpt)、[布线](validation/route_status_2018.rpt)与[方法学报告](validation/methodology_2018.rpt)。

综合顶层为 `boolean_top`，器件为 `xc7s50csga324-1`，不依赖生成的 XCI 或 Block Design。重建前从已生成的迁移工程捕获结构清单，重建后使用 `verify_rebuild` 检查顶层、综合与实现运行、BD 和 IP 数量，并扫描最终导出会话日志中的 ERROR 行。

迁移阶段的结构检查结果为 `verify_rebuild: PASS`。本轮未重跑该辅助检查，其随附输出属于迁移基线。本轮构建结果以新的阶段输出和实现报告为准。

结构检查的范围有限，不代表仿真、网表功能等价或实板验证。[结构基线](validation/verification_manifest.tcl) 与[结构复核输出](validation/rebuild_verification.txt) 随附于仓库。

[构建输入哈希](validation/build_sources.sha256) 使用 Git 分发的 LF 换行形式，覆盖 RTL、地图头文件、HDMI HDL 与 XDC。报告中的本机路径与主机名已作替换，并清理行尾空白，测量数值保持不变。

## 时序与硬件边界

- 报告有 13 个输出端口未设置 output delay。
- 报告有 9 个未指定 input delay 的输入端口使用了用户 false path 约束。
- 正的已约束路径裕量不能作为完整板外接口签核。
- 综合中仍有未连接端口、位宽等告警，未逐项证明所有告警均可忽略。
- 本次没有连接实体板进行烧录。HDMI 显示、PS/2 电平与多键冲突、三关真实操作、复位和长时间运行仍需实测。
- 随附 bit 仅用于相同 Boolean 硬件。JTAG 加载断电后丢失，未验证 Flash 固化。
- 其他 Vivado 小版本及其他开发板均需独立验证。

## 历史证据

旧版 2025 报告位于 `outputs/bitstream_fix/` 与 `outputs/level2/`。它们的工具版本、源码和数值属于历史阶段。本轮从最新 `tb_game` 的 RTL 像素输出重新生成 `outputs/game/level1.png`、`level1_wall_open.png` 和 `ready.png`，本轮还从 RTL 重新生成第三关门墙与平台预览图 `outputs/game/level3.png`。其他 PNG 仍属于历史版本。历史资料入口见 [docs/history](history/README.md)。
