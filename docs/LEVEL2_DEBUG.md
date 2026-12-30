# 第 2 关运行时调参调试版说明（Vivado 2018.2）

这份调试版用于烧录后通过 Vivado Hardware Manager 的 **VIO** 实时修改第 2 关角色的起跳初速度、上升/下落重力、终端速度、横向步长，并通过 **ILA** 与 **帧级 trace 缓存** 观察实际物理结果。调试逻辑只在第 2 关内部用 `` `ifdef LEVEL2_DEBUG `` 打开；正式发布工程不定义该宏，不依赖 VIO/ILA。

## 1. 文件在哪里

- 调试 bit：`D:\DOUBAOwork\level2_debug\boolean_top_level2_debug.bit`
- SHA256：`88040136E8C3840D817663CF558E3E74DDCCB004752E1608B4BE385BCD8817EE`
- 独立调试工程：`D:\DOUBAOwork\level2_debug\vivado2018_debug_fix\boolean_forest_level2_debug_fix.xpr`
- 生成/构建脚本：`D:\DOUBAOwork\level2_debug\create_level2_debug.tcl`、`build_level2_debug.tcl`
- 验证报告：`D:\DOUBAOwork\level2_debug\reports\timing_summary.rpt`、`utilization.rpt`、`drc.rpt`
- smoke 测试台与日志：`D:\DOUBAOwork\level2_debug\tb_level2_debug_smoke.sv`、`sim_smoke\run_out.txt`

本次改动集中在：

- `rtl/level2.v`、`rtl/level2_map.vh`、`rtl/level2_view.v`：第 2 关地图、180 秒计时与屏幕 HUD。
- `rtl/boolean_top.v`：秒数输出扩展到 8 位，第 2 关激活时驱动板载四位七段数码管显示“分.秒”；分钟十位直接固定为 0，避免综合器对 `minute/10` 的错误优化。
- `rtl/level2_debug.vh`：新增，仅调试工程包含，内含 VIO/ILA 封装与 trace 缓存。

未改动第 1/3 关、`player_phys`、XDC、HDMI 和时钟架构。调试 bit 不是发布 bit；正式 bit 已重新生成并覆盖 `outputs/boolean_top_2018.bit`。

当前版本另行包含：右上带红宝石的砖砌低台阶左端从 `x=152` 向左延伸到 `x=136`（16 px，与截图红笔标记对齐），左侧角色站台保持原始 `x=16..68`；倒计时改为 180 秒，屏幕显示 `03:00` 并倒计时到 `00:00`。第 2 关激活时，板载四位七段数码管按“分.秒”显示（如 `03.00`、`02.59`），第 1 关仍沿用原两位秒数显示。分钟十位在 0～3 分钟范围内恒为 0，已直接按常量输出，避免 Vivado 2018.2 把 `minute/10` 误综合成 `minute>>1`（实板曾因此在 3 分钟、2 分钟时显示 `13:00`、`12:59`）。

## 2. 烧录与打开调试界面

1. Vivado 2018.2 → `Open Hardware Manager` → `Open Target` → `Auto Connect`。
2. `Program Device`，选择 `D:\DOUBAOwork\level2_debug\boolean_top_level2_debug.bit`。
3. 在 Hardware / Debug Probes 面板展开设备调试核，双击 `hw_vio_1`（或实际识别到的 VIO 核）打开 VIO Dashboard；双击 `hw_ila_1` 打开 ILA Dashboard。
4. VIO 输出默认值是：`dbg_enable=1`，直接使用当前默认参数（launch=-1568、上升重力=112、下落重力=32、终端速度=2048、横向步长=2）；即为 `0xF9E0 / 0x0070 / 0x0020 / 0x0800 / 0x2`。若把 `probe_out0` 改为 0，则关闭在线覆盖，改用 `rtl/level2.v` 内部默认值（数值相同）。

VIO 值修改后实时生效；重力/终端速度在下一物理子步生效，横向步长在下一帧水平阶段生效。VIO 没有复位端，按 FPGA 复位不会把 VIO 输出恢复默认值。

## 3. VIO 控制输出（probe_out）

| 输出探针 | 位宽 | 含义 | 默认值 | 说明 |
|---|---:|---|---|---|
| `probe_out0` | 1 | `dbg_enable` | 1 | 1=启用下面 5 个覆盖值；0=用代码内部默认参数 |
| `probe_out1` | 16 | `dbg_launch` | `-1568` = `0xF9E0` | 起跳初速度，signed Q8.8；负值用 16 位补码 |
| `probe_out2` | 16 | `dbg_g_up` | `112` = `0x0070` | 上升阶段每帧重力增量，正数 |
| `probe_out3` | 16 | `dbg_g_down` | `32` = `0x0020` | 下落阶段每帧重力增量，正数 |
| `probe_out4` | 16 | `dbg_terminal` | `2048` = `0x0800` | 终端速度上限；代码在 `prior>=1946` 时切到该值 |
| `probe_out5` | 2 | `dbg_dx` | `2`（二进制 `10`） | 横向每帧步长，仅支持 1/2/3 px/帧；写 0 会回退到 2 |
| `probe_out6` | 6 | `trace_addr` | 0 | trace 缓存读地址 0..63 |
| `probe_out7` | 3 | `trace_word` | 0 | trace 缓存字选择 0..5 |

### launch 常用值速查

| 十进制 | 16 进制（写入 probe_out1） | 说明 |
|---:|---|---|
| -1568 | `0xF9E0` | 当前 `main` 默认值；smoke 仿真实测最高约 51 px |
| -1792 | `0xF900` | 更高一些 |
| -1920 | `0xF880` | smoke 仿真实测最高约 75 px |
| -2048 | `0xF800` | 原版起跳速度 |

signed 16 位换算：如果读到的十六进制值 ≥ `0x8000`，按十进制值 `raw - 65536` 解读，例如 `0xF880 = 63616 - 65536 = -1920`。

### 重力与横向速度建议范围

- `probe_out2` 建议保持 `64..128`（默认 `112` = `0x0070`）。
- `probe_out3` 建议 `32..102`（默认 `32` = `0x0020`，不要用接近 0 的值）。
- `probe_out4` 建议 `1024..2048`（默认 `2048` = `0x0800`）。
- `probe_out5` 只能取 `1/2/3`。VIO 无法直接产生 2.5 px/帧的平均横向速度；若要分数横向速度，需要另外在第 2 关内部加水平累加器，本调试版未改物理路径。

## 4. VIO 状态回读（probe_in）

| 输入探针 | 位宽 | 含义 | 解读 |
|---|---:|---|---|
| `probe_in0` | 9 | `{state[2:0], phase[5:0]}` | 高 3 位 state（READY=1, PLAY=2, DEAD=3, WIN=4, LOST=5, HOLD=7）；低 6 位 phase（0=帧间空闲，1..32=帧内物理子步） |
| `probe_in1` | 10 | `ax` 角色 A 的 x | 像素 |
| `probe_in2` | 9 | `ay` 角色 A 的 y | 像素（角色顶边坐标） |
| `probe_in3` | 16 | `vy0` 角色 A 竖直速度 | signed Q8.8；px/帧 = 有符号值 / 256 |
| `probe_in4` | 8 | `frac0` 角色 A 竖直分数余量 | 竖直位移累加余数 |
| `probe_in5` | 2 | `grounded[1:0]` | bit0=A，bit1=B；1=着地/受支撑 |
| `probe_in6` | 10 | `bx` 角色 B 的 x | 像素 |
| `probe_in7` | 9 | `by` 角色 B 的 y | 像素 |
| `probe_in8` | 16 | `vy1` 角色 B 竖直速度 | signed Q8.8 |
| `probe_in9` | 8 | `frac1` 角色 B 竖直分数余量 | 同上 |
| `probe_in10` | 10 | `box_x` 石块 x | 像素 |
| `probe_in11` | 9 | `box_y` 石块 y | 像素 |
| `probe_in12` | 6 | 状态标志 | bit5=dbg_enable, bit4=launch, bit3=supported, bit2=horizontal, bit1=setup_actor, bit0=id |
| `probe_in13` | 6 | `dy` 当前帧剩余竖直位移 | signed 6 位补码，负值向上 |
| `probe_in14` | 16 | 被选中的 trace 数据字 | 由 probe_out6/probe_out7 选择 |
| `probe_in15` | 6 | `trace_wr` | trace 缓存下一次写入位置 |

VIO 输入是被 JTAG 低速采样的；游戏物理每帧只有约 32 个 25 MHz 周期，帧周期约 420,000 个周期（约 16.8 ms），所以直接用 VIO 看实时 `ay/vy` 只能看到“某个瞬间值”，不适合还原完整跳跃轨迹。精确轨迹请用 ILA（帧内逐周期）或 trace 缓存（逐帧）。

## 5. ILA 抓单帧物理子步

ILA 配置：6 个 probe，深度 1024，采样时钟为第 2 关的 25 MHz 像素时钟。

- 1024 个采样 × 40 ns = 40.96 µs。
- 一帧物理计算只有 32 个 25 MHz 周期（1.28 µs），而两帧相隔约 16.8 ms。
- 因此一次触发抓到的是**一帧内的物理子步**，不会跨多帧；跨帧轨迹请读 trace 缓存。

### 触发

在 ILA Dashboard 的 Trigger Setup 中设置：

- `probe0[18] == 1`（即 `probe0 == 0x40000`，表示 `setup_actor && launch`，角色起跳启动的那一拍）
- 点击 `Run Trigger`，回到游戏按跳跃键，触发后查看波形。

### ILA Probe 位段布局

| Probe | 位宽 | 位段含义 |
|---|---:|---|
| `probe0` | 19 | bit18=`jump_trig`；bits17:12=`phase[5:0]`；bits11:9=`state[2:0]`；bit8=`id`；bit7=`setup_actor`；bit6=`horizontal`；bit5=`launch`；bit4=`supported`；bits3:2=`grounded[1:0]`；bits1:0=`dx[1:0]` |
| `probe1` | 19 | bits18:9=`ax[9:0]`；bits8:0=`ay[8:0]` |
| `probe2` | 24 | bits23:8=`vy0[15:0]`（signed Q8.8）；bits7:0=`frac0[7:0]` |
| `probe3` | 19 | bits18:9=`bx[9:0]`；bits8:0=`by[8:0]` |
| `probe4` | 24 | bits23:8=`vy1[15:0]`；bits7:0=`frac1[7:0]` |
| `probe5` | 6 | `dy[5:0]`（signed 6 位补码） |

在波形窗口中可把 `probe1[8:0]` 当作角色 A 的 y、`probe2[23:8]` 按有符号数解释为 vy0；每个物理子步的竖直位移看 `probe5`（或 `probe1` 的相邻差值）。

## 6. 帧级 trace 缓存（64 帧循环）

每个完成帧的帧边界采样一次，深度 64 条，循环覆盖；每次第 2 关复位时清空写指针。条目内容为 6 个 16 位字：

| trace_word | 位段 | 含义 |
|---:|---|---|
| 0 | [8:0] | `ay` |
| 1 | [15:0] | `vy0` signed Q8.8 |
| 2 | [7:0] / [8] / [9] | `frac0` / `grounded[0]` / `launch_seen`（本帧发生过起跳） |
| 3 | [8:0] | `by` |
| 4 | [15:0] | `vy1` signed Q8.8 |
| 5 | [7:0] / [8] / [11:9] | `frac1` / `grounded[1]` / `state[2:0]` |

### 读取方法

1. 先读 `probe_in15`（`trace_wr`），最新一条记录的地址是 `(trace_wr - 1) & 0x3F`。
2. 在 VIO Dashboard 把 `probe_out6`（`trace_addr`）设为要读的 0..63。
3. 把 `probe_out7`（`trace_word`）设为 0..5。
4. 读 `probe_in14`（16 位十六进制），按上表解码；重复 6 次得到一条完整帧记录。
5. 想找起跳帧，可读每条记录的 word2，看 bit9（`launch_seen`）是否为 1。

例如把 `trace_addr=0`、`trace_word=0` 后读到 `probe_in14=0x01B8`，则 `ay=0x1B8=440`。

## 7. 本次验证结果

### 编译、实现与时序

- Vivado 2018.2 综合：`0 errors, 0 critical warnings, 20 warnings`。
- 实现与写 bit：`write_bitstream completed successfully`。
- 时序：WNS = `10.172 ns`，WHS = `0.036 ns`，所有用户时序约束满足。
- DRC：0 Error，1 Warning（`RTSTAT-10`，来自 Xilinx `dbg_hub`/ILA 内部未连接负载网络，属于调试核自动插入告警，不是第 2 关逻辑错误）。
- 资源（含 VIO/ILA/dbg_hub）：
  - LUT：11125 / 32600（约 34.1%），正式版为 8887（27.26%）
  - FF：4521 / 65200（约 6.9%），正式版为 876（1.34%）
  - BRAM：RAMB36 3 个 + RAMB18 1 个，正式版 0

### 定向 smoke 仿真（XSim，`LEVEL2_DEBUG`）

运行 `tb_level2_debug_smoke.sv` 结果：

- `dbg_enable=0`（参数 -1568/+112/+32/2048/dx=2）：起跳最高点从 y=448 下降到 y=397，高度 **51 px**。
- VIO 覆盖 `probe_out0=1`、`probe_out1=0xF880`（-1920），其余不变：起跳最高点 y=373，高度 **75 px**。
- VIO 覆盖 `probe_out5=1`（dx=1）并同时按跳跃+右移：第一帧 x 从 548 变为 **549**（移动 1 px）。
- trace 缓存：第二帧边界记录成功（`trace_wr=1`），word0 读回 `0x01B8`，与 `trace_mem[0][8:0]` 一致。
- 结论：`LEVEL2_DEBUG_SMOKE_PASS`。

说明：这是按第 2 关 `temple` 的定向调参 smoke 测试，不等同于完整通关路线回归。当前仓库 `b557203` 本身在 README 中标有“第二关自动按键路线在毒液跳跃处失败”的已知问题；本调试版沿用当前 `main` 的默认游戏物理，没有修复该路线问题，也没有改动其他关卡。烧录调试版后默认 `dbg_enable=0`，行为与当前代码一致。

## 8. 重建命令

```powershell
# 仅首次：创建独立调试工程（脚本在工程已存在时会报错退出）
& 'D:\Xilinx\Vivado\2018.2\bin\vivado.bat' -mode batch -source 'D:\DOUBAOwork\level2_debug\create_level2_debug.tcl'

# 重新综合/实现/写 bit 并刷新报告
& 'D:\Xilinx\Vivado\2018.2\bin\vivado.bat' -mode batch -source 'D:\DOUBAOwork\level2_debug\build_level2_debug.tcl'
```

## 9. 使用提醒

- 调试完成后建议重新烧回正式 bit `outputs/boolean_top_2018.bit`；调试 bit 含 VIO/ILA，资源更大且不是发布版本。
- 修改 `probe_out1..5` 前先确认 `probe_out0=1`，否则覆盖值不会生效。
- 改 `probe_out1/2/3/4` 时注意 16 位格式：`probe_out1` 负数是补码，其余重力/终端速度是正数十六进制。
- 在线调参只改运行时行为，不会改仓库源码；确认最终参数后再改 `rtl/level2.v` 并重跑第 2 关路线与回归。