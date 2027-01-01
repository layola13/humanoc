# hb_eevee_shader 执行记录（线8）

台账总口径见 `docs/EEVEE_LEDGER.md`（语义抄入 0、未抄 0 ≠
抄完；执行面单独计数）。本文件只记本线 shader 执行增量。
铁律：Rattle `.rt`、`--unproved`、std `.rti` 复用、无
Python、无反射、文件 ≤1000 行、GPL/BSL body 一行不抄、
bob traced 唯一验收、帧只落 `build/`、SwiftShader 为
软件 Vulkan 非真显卡、blocked 大声登记。

## envAtlas 场景烘焙（2027-01-01，blocked #12 出清一项）

- 之前：binding 1 envAtlas 纹理是解析生成渐变
  （`channels::env_color` 方位/高度函数），非场景烘焙。
- 现在：`crates/hb_eevee_shader/src/envbake.rt` 真烘焙——
  八面体 128² texel × 4×4 子采样射线，从捕获点
  (0,0,0.5) 打 welcome frame 值组成的捕获场景：glow
  双盘（spot 位、半径 0.9、emission x3）、地板平面
  y=-1.5（双 spot 真着色）、背景板 z=-1、world 背景
  miss，exp2 fog 距离混合，线性积分后 clamp RGBA8
  （clamp 计数不静默）。解析渐变降为 CPU 对照参考，
  不再上传。
- 实测（probe.ml，SwiftShader 软件 Vulkan）：
  texels 16384、射线 262144、命中 glow 7383 / floor
  67862 / backdrop 66320 / world 120579、clamp
  483 texel、mean rgb 0.1465/0.1794/0.1918、
  max_linear 2.961；严格门 floor+env 2259 words/
  483 instr、sampler envAtlas set0/binding1/used；
  通道五带 854×480 真 draw，env lum 24.7（none
  17.5，+7.2；生成渐变时 +13.2，烘焙更暗如实）、
  all 42.5（+25.0）。帧只落 `build/eevee-shader-gpu/`。
- selftest 50→58（envbake 8：形状/确定性、命中记账、
  glow 线性色相+RGBA8 饱和、地板/背景/world 三区、
  HDR clamp 记账、盘缘部分 texel、与生成渐变差异、
  严格门绑定）。
- 残余 blocked（台账 #12）：捕获几何是烘焙 setup 非
  welcome Extract 几何（body/logo 不在烘焙场景、无
  Eevee sphere-probe pass）；RGBA8 丢 x3 glow HDR
  色相；单 mip 层、roughness lod clamp、无预滤波链；
  planar/shadow 纹理仍生成数据，planar pass / shadow
  atlas / bloom blur-composite 未接。
