# Vivado 2018.2 发布验证记录

验证日期为 2026-12-30，工具为 Windows Vivado 2018.2，SW Build 2258646，IP Build 2256618。测试与构建在独立发布工作副本中进行，未覆盖原开发目录的未提交修改。

## 结论与已知问题

**当前结果为七组指定测试通过、第二关完整自动路线失败。不能声称全部三关回归通过。**

本轮将第一关背景、平台、角色和顶部数字倒计时统一为现有神庙风格。仅修改画面输出与视觉测试，保留第一关地图、碰撞、按键、推箱开墙和出口逻辑，HDMI HDL 与板级约束未变。迁移阶段曾为匹配第二关每帧 2 像素移动与短跳，调整测试台的移动帧数和右侧台阶路线，未更改游戏物理参数，也未删除失败断言。

2026-12-30 重新执行七组指定测试并通过，随后为第一关数字倒计时补充断言并单独复跑 `tb_visual` 通过。`tb_level2` 本轮未重跑，下述失败沿用此前已知结果。

`tb_level2` 从菜单选择第二关，经 PS/2 串行按键驱动。在当前测试的第 441 帧，红方从低层右侧尝试向左跨越毒液时触发死亡，测试以 `route death/timeout` 失败。此前红方到达 x=416、y=376，跳跃后在 x=344、y=375 附近仍未跨出毒液碰撞区域，随后回到出生点。完整路线没有使用坐标注入。

该现象需要结合最新短跳参数、地图与合作玩法目标继续修复或重新设计路线。尚未证明所有可能的合作路线都不可通关。测试在此中止，因此本次未执行到第二关后续机关定向断言及完整 90 秒超时段，不能将旧版 2025 的相关结果沿用为本次通过证据。

## 仿真结果

| 测试台 | 结果 | 本次范围 |
| --- | --- | --- |
| tb_game | PASS | 第一、三关按键路线、机关与主回归 |
| tb_level2 | FAIL | 菜单与 PS/2 输入成功，毒液跳跃处失败，后续段未执行 |
| tb_resize | PASS | 尺寸变化、载人平台和 3000 帧固定种子随机输入等断言 |
| tb_visual | PASS | 第一关神庙背景、平台、角色与倒计时，以及第三关缩放、按钮、升降台等像素断言 |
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

在独立发布工程中实际完成综合、布局布线和 bit 生成。迁移阶段的报告导出曾因 2018.2 不支持 `report_timing_summary -force` 而中止，已移除该参数。最终 `build_2018.tcl` 调用 `scripts/export_2018.tcl` 导出报告并检查结果。本次在第一关最终 RTL 修改后重新完成综合、布局布线、报告导出和 bit 覆盖生成。[阶段输出摘录](validation/build_stages.txt) 保存本次构建完成标记。

| 项目 | 结果 |
| --- | --- |
| 已约束路径 WNS / WHS | 6.803 ns / 0.098 ns |
| TNS / THS | 0 / 0 |
| 布线错误 | 0 |
| DRC / 方法学违规 | 0 / 0 |
| LUT / 寄存器 | 8980 / 899 |
| BRAM / DSP | 0 / 0 |
| BUFG / MMCM | 3 / 1 |
| bit 大小 | 2192119 字节 |
| bit SHA-256 | `7c8ae78b28467c7320608123231173b904a84a6b82a3c235d8e04690a66f60bf` |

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

旧版 2025 报告位于 `outputs/bitstream_fix/` 与 `outputs/level2/`。它们的工具版本、源码和数值属于历史阶段。本轮从最新 `tb_game` 的 RTL 像素输出重新生成 `outputs/game/level1.png`、`level1_wall_open.png` 和 `ready.png`，其余 PNG 仍属于历史版本。历史资料入口见 [docs/history](history/README.md)。
