# 第 2 关更新说明与使用方法

适用分支：`main`（已由 `feature/level2-temple-fix` 合并）

## 一、更新内容

### 1. 平台修正

- 左侧角色站台恢复原长，碰撞范围保持 `x = 16..68`，不再把左平台向右延长。
- 右上红宝石下方的砖砌低台阶左端从 `x = 152` 向左延伸到 `x = 136`，只延长 16 px，目标位置与红笔标记一致；右端 `x = 624` 不变。
- 低台阶上方凸起砖块保持 `x = 168..228` 不变，渲染和碰撞仍共用 `rtl/level2_map.vh` 的 `rock()`。

### 2. 第 2 关倒计时改为 3 分钟

- 第 2 关总时长改为 180 秒，计时归零判负。
- HDMI 画面的屏幕 HUD 显示 `03:00 → 00:00`。
- 倒计时每秒减 1 秒，归零判负。

### 3. 板载四位七段数码管显示“分.秒”

- 第 2 关激活时，板载数码管从左到右显示四位“分.秒”，例如：
  - 开局：`03.00`
  - 1 秒后：`02.59`
  - 到 2 分钟：`02.00`，随后 `01.59`
  - 最后 1 分钟：`01.00 → 00.59 → 00.00`
- 小数点作为分秒分隔符，位于分钟个位后面。
- 第 1 关仍保留原来的两位秒数显示，不受第 2 关格式影响。
- 修复了实板开局显示 `13:00` 的问题：Vivado 2018.2 综合 `minute/10` 时会把 3 分钟、2 分钟的分钟十位错误综合成 `1`。现在 0～3 分钟的分钟十位直接固定为 `0`，分钟个位直接取分钟值。

### 4. 调试版支持

- `rtl/level2.v` 中保留 `` `ifdef LEVEL2_DEBUG `` 钩子；新增 `rtl/level2_debug.vh`，提供 VIO 调参、ILA 和帧级 trace 缓存。
- 调试核的 VIO/ILA 使用说明见 [第 2 关调试说明](LEVEL2_DEBUG.md)。

## 二、使用方法

### 1. 获取本分支

```powershell
git clone https://github.com/FANSHUHANG/boolean-forest-game.git
Set-Location boolean-forest-game
```

也可以在 GitHub 仓库页面点击 **Code → Download ZIP** 下载当前分支压缩包。

### 2. 烧录正式版 bit

1. 连接 Boolean 板供电、USB/JTAG 与 HDMI，确认 PS/2 键盘接线电平兼容（Pmod B 的 2、1 脚，禁止 5 V 直接接 FPGA）。
2. 打开 Vivado 2018.2 → **Hardware Manager → Open Target → Auto Connect**，确认识别到 `xc7s50csga324-1`。
3. 右键 **Program Device**，选择仓库里的正式版文件：

   `outputs/boolean_top_2018.bit`

4. 这是易失性 JTAG 配置，断电后需要重新烧录。
5. 核对 SHA256（应与 `outputs/boolean_top_2018.bit.sha256` 一致）：

```powershell
Get-FileHash .\outputs\boolean_top_2018.bit -Algorithm SHA256
```

当前正式版 SHA256：

```text
572BCBCE21A26CB53ABC3DBADB6294B2CE3DC36483B37B6A7ECD4772A0143C21
```

### 3. 运行第 2 关并检查显示

1. 上电后按数字键 `2` 选择第二关，按 `Enter` 开始。
2. 红方操作：`A` / `D` / `W`；蓝方操作：`←` / `→` / `↑`；`Enter` 暂停/继续；`BTN0` 重开或返回菜单。
3. 开局时检查：
   - HDMI 画面倒计时从 `03:00` 开始；
   - 板载四位七段数码管显示 `03.00`；
   - 1 秒后数码管应显示 `02.59`，不应出现 `13:00` 或 `12:59`；
   - 到 1 分钟附近应显示 `01.59`，不是 `11:59`。
4. 右上红宝石下方的低台阶左端应延伸到原标记位置，左侧出生站台保持原长。

### 4. 自行重新构建

按仓库根目录 [README](../README.md) 的 Vivado 2018.2 部署步骤操作，或运行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Invoke-Vivado2018.ps1 -Action Build -VivadoBat 'D:\Xilinx\Vivado\2018.2\bin\vivado.bat'
```

## 三、验证记录

- 平台边界仿真：左侧站台 `rock(67,114)=1`、`rock(68,114)=0`；右侧低台阶 `rock(135,94)=0`、`rock(136,94)=1`、`rock(150,94)=1`；凸起砖块 `x=168` 边界不变。
- 倒计时仿真：复位 `time_left=180`，屏幕显示 `3:00`；连续 10715 帧倒计时到 0。
- 七段模块 RTL 仿真：`SEVENSEG_MMSS_PASS`。
- 综合后网表复核结果：

| `seconds` | 板载四位显示码 | 实际显示 |
|---:|---|---|
| 180 | `c0 30 c0 c0` | `03.00` |
| 179 | `c0 24 92 90` | `02.59` |
| 120 | `c0 24 c0 c0` | `02.00` |
| 119 | `c0 79 92 90` | `01.59` |
| 60 | `c0 79 c0 c0` | `01.00` |
| 59 | `c0 40 92 90` | `00.59` |

- 正式版构建结果：时序 WNS = `8.515 ns`，TNS = `0`，WHS = `0.073 ns`，WPWS = `3.000 ns`，DRC 违规 `0`。
- 调试版构建结果：时序 WNS = `9.753 ns`，TNS = `0`，WHS = `0.049 ns`；DRC 仅保留 1 条 `dbg_hub` 的 `RTSTAT-10` 警告，不影响功能。
