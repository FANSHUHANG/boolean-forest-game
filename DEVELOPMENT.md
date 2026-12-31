# 开发与工程结构

当前入口为 Windows Vivado 2018.2。首次部署请读 [README](README.md) 和[部署指南](docs/DEPLOY_VIVADO2018.md)，接入自己的 AI 请读 [AI 开发指南](docs/AI_DEVELOPMENT.md)。

## 模块定位

| 文件 | 职责 |
| --- | --- |
| rtl/boolean_top.v | 板级顶层、MMCM 时钟、复位、输入同步、数码管及 HDMI 连接 |
| rtl/controls.v | PS/2 接收和键盘译码 |
| rtl/video_timing.v | 640×480 视频时序和帧 tick |
| rtl/level2.v | game_scene 三关整合入口，temple 第二关状态及物理 |
| rtl/level1.v | forest 第一关状态、物理、石箱、按板闸门、水梯与拉杆 |
| rtl/level1_map.vh | 第一关共享地图、坐标和碰撞定义 |
| rtl/level1_view.v | 第一关显示 |
| rtl/level2_map.vh | 第二关共享地图、坐标和碰撞定义 |
| rtl/level2_view.v | 第二关显示 |
| rtl/game.v | 原有菜单、第一关和第三关状态机 |
| rtl/player_phys.v | 原有角色运动与第三关缩放物理 |
| rtl/map_rom.v | 第一关和第三关地图 |
| rtl/render.v、rtl/player_sprite.v | 原有画面与角色绘制 |
| rtl/render_static.v、rtl/static_level_top.v | 静态视频测试 |
| ip/hdmi_tx_1.0/hdl/ | 四个 HDMI 原始 HDL，保留其授权声明 |
| constraints/boolean.xdc | Boolean 板级管脚与时钟约束 |
| scripts/*2018.tcl | 便携式创建、打开、仿真和构建 |
| sim/ | 九组回归测试台，其中第二关自动路线保留已知失败 |
| sources/ | 只读参考材料，不作为实际约束或生成工程的入口 |

集成修改应通过 `game_scene`。菜单第一关槽位已交给 `forest`，说明见 [第一关文档](docs/LEVEL1.md)；单独实例化 `game` 时仍保留旧的第一/三关与第二关占位逻辑。

## 修改后验证

在已配置 Vivado 命令环境的仓库根目录运行。

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Invoke-Vivado2018.ps1 -Action Test
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Invoke-Vivado2018.ps1 -Action Build
```

也可用 `-VivadoBat` 指定安装路径。新增模块、测试或头文件时更新创建清单，重建本机工程并确认测试覆盖。详细测试范围见[验证记录](docs/VALIDATION_2018.md)。

保持综合 RTL 的 Vivado 2018.2 兼容性。测试台可以使用已被本工具验证的 SystemVerilog。新增 `level1` 源文件或头文件时同步更新 `scripts/common_2018.tcl` 的清单。当前设计没有外部 IP 生成依赖，旧 HDMI 示例目录不参与工程，不应盲目导入其中的 XCI 和板级约束。

## 协作约定

- 建议为每次新功能创建分支，小步提交源码、测试及说明。
- 本机生成的 vivado2018 工程、缓存、日志与波形被 Git 忽略。
- `docs/validation/` 保存发布时基线报告，日常脚本写入 `outputs/validation/`。
- `outputs/boolean_top_2018.bit` 是随附发布产物。修改 RTL 后，先构建及验收，再有意识地更新 bit、哈希和验证记录。
- 旧版说明位于 `docs/history/`，旧工具脚本位于 `scripts/legacy_2025/`，它们含原机器路径，仅供历史追溯。
- 不要修改 `sources/` 中的参考材料。

原理图与原始约束依据为 [Real Digital Boolean 官方页面](https://www.realdigital.org/hardware/boolean)，本地只读副本位于 `sources/Boolean.pdf` 与 `sources/Boolean.txt`。
