# 灯光校准表（Bevy 物理单位 → bob power）

2026-12-30 实测校准。旧系数是猜的：sun/point/spot/rect 约
36× 过暗、ambient 约 10× 过亮，用户肉眼可见与 Bevy 原版
差别很大。本表是新系数的依据，代码在
`crates/hb_light/src/bob_pipe.rt`（常量
`LUX_PER_BOB_SUN_POWER` / `LUMENS_PER_BOB_WATT` /
`AMBIENT_BRIGHTNESS_PER_WORLD_STRENGTH`）。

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

## bob 侧实测（bob 1.3.3 像素探针）

白 matte 平板、中心 20×20 像素均值、
`render(exposure=0, tonemap="none")`、sRGB 解码为线性：

| bob 光源 | 参数 | 中心像素 | 线性值 | 线性/参数 |
|---|---|---|---|---|
| sun | power=0.1 | 27.2 | 0.0111 | 0.111 |
| sun | power=0.3 | 47.8 | 0.0293 | 0.098 |
| sun | power=1 | 84.4 | 0.0895 | 0.090 |
| sun | power=3 | 137.1 | 0.2506 | 0.084 |
| point @2m | power=3 | 20.0 | 0.0070 | 0.00233 |
| point @2m | power=10 | 37.8 | 0.0192 | 0.00192 |
| point @2m | power=30 | 64.5 | 0.0521 | 0.00174 |
| point @2m | power=100 | 112.3 | 0.1630 | 0.00163 |
| area 1×1 @2m | power=3 | 39.7 | 0.0209 | 0.00698 |
| area 1×1 @2m | power=10 | 70.9 | 0.0628 | 0.00628 |
| area 1×1 @2m | power=30 | 117.4 | 0.1792 | 0.00597 |
| world | strength=0.03 | 41.1 | 0.0223 | 0.742 |
| world | strength=0.1 | 77.2 | 0.0746 | 0.746 |
| world | strength=0.3 | 129.3 | 0.2206 | 0.735 |

拟合：sun 线性 ≈ 0.088·power；point/spot 线性 ≈
0.0070·power/d²（spot 中心与 point 实测一致：30W@2m
68.4 vs 68.5 像素）；area 同 power/d 约 point 的 3.5×
（与 Bevy rect/point 理论比 4 接近，差为有限尺寸）；
world 线性 ≈ 0.74·strength。

默认 render()（无 exposure=）的自动压暗另测：sun
power 3/10/30/100/300 → 115/122/147/187/221 像素，
高光被压得比 Bevy TonyMcMapface 狠得多。

## 换算（等线性辐射率）

| Bevy 值 | bob 值 | 旧（错）值 |
|---|---|---|
| illuminance lux | sun power = lux / 276 | lux / 3333 |
| intensity lumens（point/spot/rect） | power = lumens / 276 | lumens / 10000 |
| ambient brightness | world strength = brightness / 820 | brightness / 80 |

锚点对照（白面正对、默认曝光）：

| 场景 | Bevy 线性 | bob 参数 | bob 线性 |
|---|---|---|---|
| Directional 默认 10000 lux | 3.19 | sun power=36.2 | ≈3.19（tonemap 后 bob 更暗，高光压缩差） |
| Directional overcast 1000 lux | 0.319 | sun power=3.62 | ≈0.32 |
| Point 默认 1e6 lm @2m | 6.36 | power=3623 | ≈6.3 |
| Point 100000 lm @2m | 0.636 | power=362 | ≈0.63 |
| Ambient 默认 80 | ≈0.072 | world strength=0.098 | ≈0.072 |

非默认曝光：Bevy Exposure ev100 每降 1 档全场 ×2，
bob 侧等价于所有 power ×2^(9.7-ev100)，或 project
`exposure=` 加 (9.7-ev100) 档（如 lighting 例物理相机
f/1、1/125、ISO100 → ev100=6.97 → exposure=2.73）。

## 已知残差 / blocked（不冒充）

- 高光：bob 默认 tonemap + 自动曝光压缩远强于
  TonyMcMapface，>~3000 lux 或近距离 cinema 灯在 bob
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
  （strength≈1）相当于 ambient brightness≈820，
  比 Bevy 默认 80 亮约 10×，凡 Bevy 例无 ambient
  说明的都应显式给 background。
- spot cone：blend=(outer-inner)/outer 近似 Bevy 的
  attenuation² 曲线，锥形不完全一致。
- SunDisk / gobos / volumetric / light probe 强度：
  bob 无对应面，blocked（hb_light dropped 登记）。

## 负向探针

hb_light validate 大声拒绝：负 illuminance/intensity/
brightness、NaN、超物理上限（illuminance>2e6 lux、
intensity>1e9 lm、brightness>1e5、range>1000、
radius>10、rect 边>100）。project 形 power 上限
1e6 W（scene_spec MAX_LIGHT_POWER）不变。
