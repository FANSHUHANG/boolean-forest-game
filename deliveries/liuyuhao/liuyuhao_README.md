# liuyuhao 月夜城堡独立关卡交付说明

本包为liuyuhao关卡最新版（动态绘图优化版），尚未合并仓库三关主线，不覆盖其源码。剧情动画尚未接入。

## 环境与烧录
Vivado2018.2，Real Digital Boolean，xc7s50csga324-1，HDMI显示与原PS/2键盘电平转换接法；引脚见constraints/boolean.xdc，顶层boolean_top。
Hardware Manager中Program Device选择outputs/liuyuhao_mooncastle.bit。SW0–SW5拨低。

## 操作与玩法
红方A/D/W，蓝方方向键，BTN0或BTN1重开。首次移动或跳跃开始正向计时，屏幕与数码管显示分秒；两人同时到顶部各自颜色出口通关。红蓝宝石各8颗，收集可选。结算显示红蓝数量，松开再按Enter触发NEXT，暂时重开本关。
L1→P1金黄桥；L2→P5米白平台；L3→G2绿竖门；L4→G3/G4紫色双门。B1→P2紫平台；B2/B4任一踩下同时控制P3/P4橙平台；B3→G1青蓝竖门。拉杆仅落地对应方向推动，按钮从上方踩下。原载人、推人规则保留。六只静态蝙蝠，左下(202,410)一只互动蝙蝠，无伤害碰撞。

## 工程打开与重建
完整解压到短英文路径，例如D:/FPGA/liuyuhao_mooncastle_vivado2018。保留assets/*.mem，这是必需素材。
可打开vivado2018/forest_standalone.xpr。如搬动路径后找不到文件，关闭工程，在Vivado Tcl Console执行：

```tcl
cd {D:/FPGA/liuyuhao_mooncastle_vivado2018}
source scripts/create.tcl
open_project vivado2018/forest_standalone.xpr
```

create.tcl会重建同名生成工程，勿覆盖自己已修改的生成工程。
推荐在包根目录执行：

```powershell
& 'D:/Xilinx/Vivado/2018.2/bin/vivado.bat' -mode batch -source scripts/build_direct.tcl
```

Vivado安装路径按本机修改，生成outputs/forest_standalone.bit。GUI也可Generate Bitstream。创建后用scripts/test_decor.tcl运行本关回归；test_bats.tcl测蝙蝠。

## 资源与验证
正式实现LUT12417/32600（38.09%）、寄存器699、BRAM36为12/75、DSP0。WNS11.843ns、WHS0.115ns、TNS/THS0，仅覆盖现有约束，不代表全部外部接口时序签核。DRC及方法学0项。
build_dynamic_final.log中BUILD_PASS；test_dynamic_game.log中FOREST_MECHANISMS_PASS。开局和结算完整画面与前版像素一致；三种状态230400抽样像素比较通过。日志是本机交付前记录，本包不含临时像素参考测试工程。最新版本尚未实板烧录试玩。
保留层级诊断总量12827，核心7245（碰撞/物理/机关/收集等合计），绘图总计5123（含静态ROM814、蝙蝠520、平台门材质780、人物72）。与正式布局口径不同，不重复相加。详见动态绘图优化报告.md；历史报告路径仅为本机测量记录。

## 目录与后续整合
rtl源码、assets静态图块、constraints引脚、ip第三方HDMI HDL、sim测试、scripts构建、outputs烧录与验证记录。第三方声明见THIRD_PARTY_NOTICES.md。
静态画面BRAM读取保持原像素，动态机关共享绘图。未改核心物理与机关。整合时共用顶层输入输出和显示，不要同时实例化四套boolean_top。NEXT需改为切关请求，目前为本地重开。
排除缓存、检查点和旧发布文件。包内liuyuhao_manifest.json记录文件哈希；外部liuyuhao_checksums.sha256记录ZIP和BIT哈希。
