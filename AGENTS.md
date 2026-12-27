# AI 开发指引

本仓库为 Windows Vivado 2018.2 的 Boolean FPGA 双人三关游戏。

## 先读文档

阅读 README.md、DEVELOPMENT.md、docs/AI_DEVELOPMENT.md 与 docs/VALIDATION_2018.md。docs/history 与 scripts/legacy_2025 为历史资料，当前构建入口位于 scripts/*2018.tcl。

## 文件与兼容性

- sources/ 下所有文件均为只读参考材料，不编辑、不移动、不删除。
- 设计顶层 boolean_top，器件 xc7s50csga324-1，三关集成入口 game_scene。
- 修改根目录 rtl、sim、constraints 及创建脚本，避免编辑生成工程与缓存。
- 保持 Vivado 2018.2 可综合和可仿真，保留 HDMI 第三方版权与许可声明。
- 新增源文件或测试时同步 scripts/common_2018.tcl 和创建逻辑。
- 尊重已有本地修改，不覆盖用户尚未提交的工作。

## 验证与报告

- 当前 tb_level2 完整路线存在已知失败，先复现并报告，不删除失败断言。
- 使用 scripts/run_sim_2018.tcl 运行回归，scripts/build_2018.tcl 验证构建。
- 先探测本机 vivado.bat 或请用户提供安装位置，文档示例路径不是机器固定配置。
- 记录实际执行的工具版本、测试与失败。未执行的检查明确说明。
- 当前有 13 个输出端口无 output delay，9 个异步输入使用 false path。不要声称完整接口时序签核。
- 仿真通过与 bit 生成均不能替代实体板验收。未经验证不宣称实板通过。
- 更新发布 bit 时同步哈希、构建来源和验证记录。
- 推送远端或代发消息需用户授权。
