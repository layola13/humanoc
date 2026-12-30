# 灯光校准表（Bevy 物理单位 → bob power）

2026-12-30 bob 1.4 复验重测（探针工具
`tools/calibration_probe.ml`，OCaml 胶水驱动真 bob）。
**更正**：同日首版校准的除数 276（ambient 820）是错的——
首版探针平板被光以 cos≈0.28 斜打而未计入，直接光因此
偏亮 3.6×。本次正对探针（白 matte 板法线正对光源、
中心 20×20 像素均值、`render(exposure=0, tonemap=none)`、
sRGB 解码线性）测得 bob power 本身就是物理单位
（lux/lumens），换算除数 = Bevy 默认曝光因子倒数
998 = 1.2·2^9.7。bob 1.3.3 官方二进制同探针数值逐位
相同，确认不是 bob 1.4 变更，是首版探针几何错误。
旧系数（猜的 3333/10000/80）约 10× 过暗/过亮，
首版 276 约 3.6× 过亮，本表为现行依据，代码在
`crates/hb_light/src/bob_pipe.rt`（常量
`LUX_PER_BOB_SUN_POWER` / `LUMENS_PER_BOB_WATT` /
`AMBIENT_BRIGHTNESS_PER_WORLD_STRENGTH`，均为 998）。

## Bevy 侧（原版参考 ~/workspace/refs/bevy）

- DirectionalLight.illuminance：lux，默认
  `lux::AMBIENT_DAYLIGHT = 10000`（direct sunlight 100000，
  overcast 1000，office 320）。
- PointLight/SpotLight/RectLight.intensity：lumens，默认
  `lumens::VERY_LARGE_CINEMA_LIGHT = 1_000_000`；range 默认
  20（硬截断 + 平滑衰减），radius 默认 0（只影响高光/软影
  半影，不影响漫反射）。
- SpotLight inner/outer 默认 0 / π/4；shader 里 spot =
  point 公式（lumens/(4πd²)）× cone attenuation²，强度不因
  锥角集中。
- RectLight：radiance = intensity/(width·height·π)，远场
  照度 ≈ lumens/(πd²)，即同 lumens 约为 point 的 4×
  （半球发射 vs 全向）。
- AmbientLight/GlobalAmbientLight.brightness：默认 80
  （cd/m² 量级，color×brightness 直接进 ambient 项）。
- 相机曝光：Exposure 默认 BLENDER ev100=9.7，
  exposure = 2^-9.7/1.2 ≈ 1.002e-3；tonemapping 默认
  TonyMcMapface。白漫反射正对光源的 tonemap 前线性值
  = illuminance/π × exposure ≈ 3.19e-4 × lux。

## bob 侧实测（bob 1.4 正对像素探针，2026-12-30 复验）

| bob 光源 | 参数 | 线性值 | 拟合 |
|---|---|---|---|
| （关） | — | 0.0000 | 黑底真黑 ✓ |
| sun | power=0.3 / 1 / 3 | 0.0915 / 0.3158 / 0.9323 | ≈ power/π（0.316·p） |
| point @2m | power=3 / 10 / 30 / 100 | 0.0143 / 0.0581 / 0.1855 / 0.6175 | ≈ power/(4π²d²)（0.00618·p） |
| spot @2m | power=30 | 0.1846 | 与 point 中心一致 ✓ |
| area 1×1 @2m | power=10 / 30 | 0.2294 / 0.6834 | ≈3.7× point（Bevy 理论 4，有限尺寸差） |
| world | strength=0.03 / 0.098 / 0.3 | 0.0265 / 0.0987 / 0.3112 | ≈1.01·strength |

即 bob 在 exposure=0 时 power 即物理量：sun 线性 =
lux/π、point 线性 = lumens/(4π²d²)（= E/π，E =
lumens/(4πd²)），与 Bevy 公式同形，差的只是 Bevy
默认曝光因子 1.002e-3。强度梯度全程线性（饱和端
字节截断除外），开/关探针真黑。

默认 render()（无 exposure=）自动压暗复测：sun
power 1/3 中心字节与 exposure=0 相同（164/222），
power 10 起压暗（234 vs 248）、30（249 vs 255）——
自动压暗只咬线性 >~3 的高光，中调校准锚点不受影响。

## 换算（等 tonemap 前线性辐射率，Bevy 默认曝光）

| Bevy 值 | bob 值 | 首版（错） | 猜测旧值 |
|---|---|---|---|
| illuminance lux | sun power = lux / 998 | lux / 276（3.6× 亮） | lux / 3333 |
| intensity lumens（point/spot/rect） | power = lumens / 998 | lumens / 276 | lumens / 10000 |
| ambient brightness | world strength = brightness / 998 | brightness / 820（1.2× 亮） | brightness / 80 |

锚点对照（白面正对、默认曝光）：

| 场景 | Bevy 线性 | bob 参数 | bob 线性 |
|---|---|---|---|
| Directional 默认 10000 lux | 3.19 | sun power=10.02 | 3.19（自动压暗/tonemap 后更暗） |
| Directional overcast 1000 lux | 0.319 | sun power=1.002 | 0.316（实测 p=1） |
| Point 默认 1e6 lm @2m | 6.36 | power=1002 | ≈6.2 |
| Point 100000 lm @2m | 0.636 | power=100.2 | 0.62（实测 p=100） |
| Ambient 默认 80 | 0.080 | world strength=0.0802 | ≈0.081 |

非默认曝光：Bevy Exposure ev100 每降 1 档全场 ×2，
bob 侧等价于所有 power ×2^(9.7-ev100)，或 project
`exposure=` 加 (9.7-ev100) 档（如 lighting 例物理相机
f/1、1/125、ISO100 → ev100=6.97 → exposure=2.73，
power 仍按 /998）。

已按 998 修正的示例：lighting（100.2 W / sun 1.002 /
ambient 0.2004）、spotlight（40.08 W / 0.02）、
rect_light（100.2/801.6 W / 0.0802）、3d_scene
（1002 W / 0.0802）；Extract 等价逐例复验。

## 已知残差 / blocked（不冒充）

- 高光：bob 默认 tonemap（ACES）+ 自动曝光压缩强于
  TonyMcMapface，>~10000 lux 或近距离 cinema 灯在 bob
  里不会像 Bevy 那样冲白；中调量级一致。project
  `exposure=` 定档可关自动压暗（lighting 例已用）。
- range 硬截断：bob light() 无 range 参数，>range 处
  bob 仍有 1/d² 尾巴（hb_light 以 dropped 登记）。
- radius：bob radius= 是光源球半径（软影/高光），与
  Bevy radius 语义接近但漫反射在 bob 会受影响，近似。
- ambient 与背景色在 bob 是同一个 world()：用
  background=color:strength 承载 ambient 时背景色被
  ambient 色污染（Bevy ClearColor 与 ambient 分离），
  近似登记；不设 background 时 bob 默认 world
  （strength≈1）相当于 ambient brightness≈998，
  比 Bevy 默认 80 亮约 12×，凡 Bevy 例无 ambient
  说明的都应显式给 background。
- spot cone：blend=(outer-inner)/outer 近似 Bevy 的
  attenuation² 曲线，锥形不完全一致。
- SunDisk / gobos / volumetric / light probe 强度：
  bob 无对应面，blocked（hb_light dropped 登记）。
- 其余示例的硬编码灯功率多为 bob 原生手调值（非
  Bevy 物理量换算），未逐例按 998 重算；只有上列
  四例与 hb_light 换算层是校准口径。

## 负向探针

hb_light validate 大声拒绝：负 illuminance/intensity/
brightness、NaN、超物理上限（illuminance>2e6 lux、
intensity>1e9 lm、brightness>1e5、range>1000、
radius>10、rect 边>100）。project 形 power 上限
1e6 W（scene_spec MAX_LIGHT_POWER）不变。探针关灯
（无 light 行 + 黑 world）中心线性 0.0000。
