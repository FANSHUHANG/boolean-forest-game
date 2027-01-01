# Vivado 2018.2 发布验证记录

> 2027-01-01 合并版：当前团队主线（`FANSHUHANG/boolean-forest-game`）同时包含第一关工坊场景（原森林神庙重绘背景，逻辑不变）与第 2 关平台/180 秒倒计时修复。当前 bit SHA-256 为 `73787a4c25729d50d10562c9f8704d5be16667c2972d207f069903aeae25e4d4`（第一关背景改为工坊并启用 BRAM：砖墙与木构架仍为组合逻辑，四类 69×83 壁龛陈设存入 24 个 RAMB36 的 24 位块 ROM），时序 WNS `6.237 ns`、WHS `0.119 ns`，DRC 与方法学 0 违规（50 条 DRC 警告：29 条 DPIP-1、20 条 REQP-1839 块 RAM 异步控制检查且报告上限 20、1 条 CHECK-3 上限提示；7 条 DPIR-1 方法学警告）。九组回归中八组通过；`tb_level2` 已越过旧毒液跳跃段，仍在 `crate shelf` 断言处失败（第 2551 帧）。

验证工具为 Windows Vivado 2018.2，SW Build 2258646，IP Build 2256618，器件 `xc7s50csga324-1`，顶层 `boolean_top`。

## 结论与已知问题（2027-01-01 合并版）

本轮将第一关背景由森林神庙改为工坊场景（其余画面、物理与关卡逻辑全部不动），重跑九组回归并重新综合实现生成 bit。

- 第一关背景（本轮改动，仅背景绘制与像素对齐）：`rtl/level1_view.v` 改为引入 `rtl/level1_bg.vh`。砖墙（16 px 错缝砖、上中下三段墙色与砖缝/上沿/下沿明暗）与木构架（每 128 px 竖柱、过梁、窗台梁，带钉头）保持组合逻辑；每 128×128 单元的壁龛（69×83 px，木板衬里）按 `(bay+band)&3` 轮换四类陈设（齿轮组、工具板、置物架 + 吊灯、锅炉与压力表），逐像素贴图存入 24 位块 ROM（`rtl/level1_bg_ram.vh` + `rtl/level1_bg_tiles.vh`，22,908 × 24 bit，初值来自 `initial`），用提前一个光栅像素的地址做同步读，使寄存后的 `bg_tile` 正好对应当前像素；吊灯 4 个光晕点仍由 `anim[4]` 翻转亮度。`forest_view` 新增 `clk` 端口，`rtl/level1.v` 与 `sim/tb_level1.sv`（预览抓帧按上一像素驱动一拍）随之适配。地形、门、机关外观、液体、宝石、HUD、石箱、角色与第二/三关未改；改前改后首帧逐像素比对：旧背景像素处按新工坊图 0 差异、其余（前景）像素 0 差异。
- 第一关 `forest`：地图、机关与画面按设计参考图及上板试玩反馈实现，菜单第一关槽位由 `game_scene` 交给它；旧第一关 RTL 保留在 `game.v`，`tb_game` 继续覆盖。上一版改动：删除起始黄门（起始台开放）；跷跷板改为定长 192 px 刚体（端点 (176,350)/(336,456)、水平跨度随倾角缩小），木板横向挡住钻入板下的身体，且板下有人时停止下摆与搬运，修复小人掉进跷跷板内部的问题；红方拿到右下红宝石（宝石 3）后获得 3 次强化跳（抬升约 96 px，可跳上中层台阶，隐藏彩蛋、外观不变）；水盆池底延长到砖柱并加厚，左侧加木护栏，左岸斜板只画到池沿。
- 第一关机关外观（上一版改动，仅 `rtl/level1_view.v` 与 `sim/tb_level1.sv`）：按团队《机关方案》“倒角浮雕像素风”重绘本关机关——跷跷板木板改用固定长度木色槽（8 px 厚、2 px 倒角、端部包角、内嵌加强板、每 16 px 一组 2×2 铆钉），30×8 水梯改为紫色槽倒角浮雕平台并配紫色导轨虚线；黄（20×9）/绿（19×9）按板改为浮雕按钮（顶高光、亮面与踏面暗槽、7 px 向下箭头、左右铆钉、前脸亮/暗边、底部阴影），压下时上沿下沉 2 px、高度 9→7 px、顶高光降一档且箭头保留两行；地面拉杆改为 24×27 逐行像素精灵（石座、转轴、紫色斜杆与倒角握头，底边贴地并对齐原触发中心），拉下（`elev_up=0`）时在同一框内左右镜像。门、墙、石箱、背景、毒池、角色配色与全部物理碰撞未改；方案文档中“先出预览再改代码”在本轮由首帧 RTL 预览直接完成核对（机关区以外像素变化为 0）。详细色槽与坐标见 [第一关文档](LEVEL1.md)。
- 第二关：保留上游的右侧低台阶修正与 180 秒倒计时；七段数码管仅在第二关激活时切到 `分.秒` 模式，第一关仍显示两位秒数。`game_scene` 的 `seconds` 位宽扩到 8 位并引出 `level2_active`。
- 第三关与菜单：保留神庙外观统一、48×48 放大、升降平台与 BTN0/BTN1 导航逻辑。
- 合并时仅做必要的接口与测试适配：`rtl/level2.v` 的 `game_scene` 同时保留 `level2_active`/8 位计时与 `forest` 槽位；`sim/tb_level1.sv` 与上游新增的 `sim/tb_navigation.sv` 同步 12 端口实例化。本关未修改第二关物理或断言。

### 仿真结果（2027-01-01，九组）

| 测试台 | 结果 | 本次范围 |
| --- | --- | --- |
| tb_game | PASS | 原第一关与第三关按键合作路线，含放大、按钮、上层平台、升降机关 |
| tb_level1 | PASS | 第一关按键路线（1749 帧、剩 61 秒、gems=68）、倒角浮雕机关外观像素点、定长木板与防掉入、水池护栏/池底、隐藏强化跳、实体碰撞与机关/液体/宝石/双门/水梯/暂停/90 秒超时断言（工坊背景改用 BRAM 读后路线与断言数值均未变） |
| tb_level2 | FAIL | 已越过毒液跳跃段，在 `crate shelf` 断言第 2551 帧失败，后续段未执行 |
| tb_resize | PASS | 48×48 放大上限、按钮按压门控、暂停与继续、角色支撑和固定种子随机输入 |
| tb_visual | PASS | 第三关角色映射、按钮、橙青门墙、石砖平台层次及升降轨道像素检查 |
| tb_controls | PASS | PS/2 接收、扩展键与译码相关断言 |
| tb_feel | PASS | 急停、跳跃缓冲、离台宽容等断言 |
| tb_static_level | PASS | 一帧 800×525 回绕与有效视频区域 |
| tb_navigation | PASS | BTN0 重开当前关卡，BTN1 返回关卡选择界面 |

`tb_level1` 输出 `FOREST_ROUTE_PASS frames=1749 remaining=61 gems=68`、`FOREST_MECHANISMS_PASS`、`FOREST_TIMEOUT_PASS`、`TEST_PASS`。路线纯用 PS/2 串行按键与按钮驱动，没有坐标注入。`tb_level1 -testplusarg preview` 抓出的 ready/plate/win 三帧与实际 RTL 输出一致，背景与工坊设计逐像素对齐（与改前帧比对：原背景像素按新背景图 0 差异，前景 0 差异）。

`tb_level2` 当前输出：`Fatal: crate shelf frame=2551 A=524,152 B=404,121 lifts=280,217 state=2 crate=362,128`。该失败属于第二关既有未决问题，第一关并线未改动其物理、地图或该断言；`tb_level2` 中检查第一关菜单入口的三行断言已随第一关重写改为检查 `forest` 启动与重开。测试在此中止，第二关后续机关与超时段没有本次通过证据。

[机器可读结果](validation/simulation_results.json) 记录各测试期望及实际通过标记，对应的 `.txt` 文件保存仿真输出。日志中的工作目录已替换为 `<repository>`。主测试使用缩短帧间隔，行为仿真并不验证真实 HDMI 电气输出。

复现全部测试或单独复现失败场景：

```powershell
vivado.bat -mode batch -notrace -nojournal -source scripts/run_sim_2018.tcl
vivado.bat -mode batch -notrace -nojournal -source scripts/run_sim_2018.tcl -tclargs tb_level2
```

脚本会继续执行其余选中的测试，在有失败时返回非零状态。请保留这个失败行为，以便后续修复后验证。

## 工程与 bit 构建（2027-01-01 合并版）

在 Vivado 2018.2 中重新完成综合、布局布线、报告导出和 bit 覆盖生成。构建使用 `scripts/build_2018.tcl` 与 `scripts/export_2018.tcl`，会话日志 0 条 ERROR。[阶段输出摘录](validation/build_stages.txt) 记录本次构建结果。

| 项目 | 结果 |
| --- | --- |
| 已约束路径 WNS / WHS | 6.237 ns / 0.119 ns（3134 个端点） |
| TNS / THS | 0 / 0 |
| WPWS / TPWS | 3.000 ns / 0 |
| 时序端点 | 3134（WPWS 1243） |
| 布线错误 | 0 |
| DRC / 方法学违规 | 0 错误（50 条 DRC 警告：29 条 DPIP-1、20 条 REQP-1839 块 RAM 异步控制检查（规则上限 20）、1 条 CHECK-3 上限提示；7 条方法学警告均为 DPIR-1） |
| LUT / 寄存器 | 15298 / 1167（LUT 46.93%，上版 15360） |
| BRAM / DSP | 24（RAMB36，32.00%） / 17 |
| BUFG / MMCM | 3 / 1 |
| bit 大小 | 2192119 字节 |
| bit SHA-256 | `73787a4c25729d50d10562c9f8704d5be16667c2972d207f069903aeae25e4d4` |

随附 [bit](../outputs/boolean_top_2018.bit)、[校验文件](../outputs/boolean_top_2018.bit.sha256)、[构建清单](validation/build_manifest.json)、[时序](validation/timing_summary_2018.rpt)、[DRC](validation/drc_2018.rpt)、[资源](validation/utilization_2018.rpt)、[布线](validation/route_status_2018.rpt)与[方法学报告](validation/methodology_2018.rpt)。

本轮构建把静态背景壁龛放进块 RAM：`bg_ram`（22,908 × 24 bit，四个 69×83 贴图）被推断为 24 个 RAMB36E1（32.00%），`Slice LUT as Memory` 仅 16 个（移位寄存器，与上一版相同），没有分布式 RAM。与上一版相比 LUT 从 15360 降至 15298、寄存器 1164 → 1167、BRAM 0 → 24、DSP 17 不变，WNS 3.684 → 6.237 ns。新增的 REQP-1839 警告（报告上限 20 条）来自块 RAM 地址由带异步复位的 `pixel_x/pixel_y` 光栅计数器驱动：该块 ROM 只读（初值固化，`clk` 同步读），输出只在有效视频的壁龛区域内使用，复位期间 `video_active=0`，不存在写入或复位破坏存储内容的路径。

综合顶层为 `boolean_top`，不依赖生成的 XCI 或 Block Design。迁移阶段捕获的结构清单与 `verify_rebuild` 检查仅属于历史基线（`verify_rebuild_scope` 已注明），本轮未重跑该辅助检查；本轮构建结果以新的阶段输出和实现报告为准。结构检查范围有限，不代表仿真、网表功能等价或实板验证。

[构建输入哈希](validation/build_sources.sha256) 使用 LF 换行形式，覆盖 RTL（含 `rtl/level1.*`、`rtl/level1_bg*.vh`、`rtl/level2_debug.vh`）、地图头文件、HDMI HDL 与 XDC。报告中的本机路径与主机名已替换，并清理行尾空白，测量数值保持不变。

## 历史记录（合并前）

### 2026-12-31 · 第 2 关平台与倒计时修复（`FANSHUHANG` 分支，合并前记录）

- 左侧出生站台恢复 `x=16..68`；右上红宝石下方砖砌低台阶左端延伸到 `x=136`。倒计时改为 180 秒，HUD 显示 `03:00 → 00:00`；板载四位七段数码管在第二关显示 `分.秒`，第一关保留两位秒数。分钟十位固定为 0，修复实板 `13:00` 显示问题。
- 合并入新主线时正式版 bit SHA-256 `572BCBCE21A26CB53ABC3DBADB6294B2CE3DC36483B37B6A7ECD4772A0143C21`、WNS 8.515 ns / WHS 0.073 ns、DRC 0 违规；该 bit 仅含第二关修复与旧第一关，不含 `forest`，已被本节顶部的新 bit 取代。
- 说明见 [第 2 关更新说明](LEVEL2_UPDATE.md) 与 [第 2 关调试说明](LEVEL2_DEBUG.md)。

### 2026-12-30 · 第一关森林场景覆盖（独立开发记录）

- 新增 `forest`（`rtl/level1.v`、`rtl/level1_map.vh`、`rtl/level1_view.v`）与 `sim/tb_level1.sv`：真跷跷板配重、石箱重量 3 与垫脚石、48 px 缺口与滑梯、按板/闸门/黄门显示规则、斜坡单向薄面、90 秒倒计时。独立基线上 `tb_level1` 通过（1770 帧、剩 61 秒、gems=64），预览图 `outputs/game/forest_ready.png`、`forest_plate.png`、`forest_win.png` 由 RTL 生成。
- 当时构建（合并前）bit SHA-256 `dbdee0ba80d1e8f518ca66f15a5a3946822077337839b0a15d7535ac148668eb`，WNS 0.753 ns / WHS 0.122 ns，LUT 13756 / REG 1135 / DSP 25。该数值仅属历史阶段。

### 2026-12-30 · 第三关神庙外观统一与角色放大

- 第三关双门补齐橙青实体墙块、分层门框、门洞和门槛，平台补亮色顶边、砖石侧面与底部阴影；角色放大上限 48×48，离开“+”按钮暂停，上层平台/出口/升降终点上移 16 px。
- 当时八组回归中七组通过，`tb_level2` 在毒液跳跃处失败（第 441 帧）；该失败已在 2026-12-31 第 2 关修复后前移为 `crate shelf` 断言失败。

## 时序与硬件边界

- 报告有 13 个输出端口未设置 output delay。
- 报告有 9 个未指定 input delay 的输入端口使用了用户 false path 约束。
- 正的已约束路径裕量不能作为完整板外接口签核。
- 综合中仍有未连接端口、位宽等告警，未逐项证明所有告警均可忽略。
- 本次没有连接实体板进行烧录。HDMI 显示、PS/2 电平与多键冲突、三关真实操作、复位和长时间运行仍需实测。
- 随附 bit 仅用于相同 Boolean 硬件。JTAG 加载断电后丢失，未验证 Flash 固化。
- 其他 Vivado 小版本及其他开发板均需独立验证。

## 历史证据

旧版 2025 报告位于 `outputs/bitstream_fix/` 与 `outputs/level2/`。它们的工具版本、源码和数值属于历史阶段。`outputs/game/` 中第一关三张预览图与第三关门墙/平台预览图由 RTL 像素输出生成；其他 PNG 属于历史版本。历史资料入口见 [docs/history](history/README.md)。
