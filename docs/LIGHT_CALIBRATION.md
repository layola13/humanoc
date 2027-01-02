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
ambient 0.2004）、spotlight（物理 40.08 W，实装 -1 档
20.04 W / 0.02，见下专线降亮）、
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

## 全量响应曲线复验（2026-12-30 灯光优先线，bob 1.4）

探针工具 `tools/light_probe.ml`（OCaml 胶水驱动真 bob，正对白
matte 板、中心像素、sRGB 分段解码线性值；
`render(exposure=0, tonemap=none)` 除注明外）。首轮 gamma-2.2
解码在暗部造出假「颜色暗化」，已改 sRGB 分段解码重测。

| 光源 | 实测 | 结论 |
|---|---|---|
| sun power 0.1/0.3/1/3 | 0.031/0.093/0.310/0.930 | =power/π（97-98%），除数 998 成立 |
| sun 入射角 30/60/80° | 0.266/0.156/0.055 | =cos 精确 |
| point p30 d=1/2/4/8 | 0.715/0.183/0.046/0.012 | =p/(4π²d²)，1/d² 精确到 20m（d20 p1200: 0.074 vs 理论 0.076），无 range 截断（Bevy range=20 在 d=15 已衰减到 0.47，bob 同处亮 2.1×，blocked 登记） |
| point radius 0/0.1/0.5/1 | 全 0.183 | 漫反射不受 radius 影响，与 Bevy 一致（只影响高光/软影） |
| spot 中心 | 与同位 point 逐位相同 | 锥角不集中强度，与 Bevy 一致 |
| spot angle=30/60/90 | 截断于 15/30/45° | angle=全锥角；blend 软边始于 outer·(1-blend) |
| spot 锥形 | bob ≈ cos 线性衰减，Bevy = attenuation² | 几何 blend 使边缘带亮 ~2×；拟合 blend'=min(1,1.6·blend)、angle'=2·outer·(0.9+0.1·inner/outer)（hb_light `bob_blend`/`outer_angle_deg`，lighting 锥 91.67/0.25→89.38/0.4，中带误差 ~15% 内；inner=0 残差仍偏亮，登记） |
| area p30 d2 size 0.1/0.5/1/2/4 | 0.736/0.723/0.683/0.563/0.329 | 小尺寸 =4×point（Bevy rect 半球发射理论），有限尺寸降中心，与 LTC 同向；d4 size1: 0.184 vs 理论 Φ/(π²d²)=0.190 |
| ambient world strength 0.01/0.03/0.0802/0.3 | 0.007/0.027/0.082/0.311 | ≈1.02·strength，除数 998 成立 |
| 颜色灰阶 0.1/0.25/0.5/0.75（sun/world/mat） | 比值 0.010/0.052/0.215/0.523 | =sRGB→linear 精确，三处输入均为 sRGB 三元组，无额外暗化 |
| exposure -2/-1/+1 档 | 0.076/0.154/0.625（p1 基准 0.310） | 每档 ×2 精确 |
| 默认 render（ACES+自动压暗）sun p0.3/1/3/10/30 | 0.078/0.379/0.737/0.828/0.949 | 高光压缩强于 TonyMcMapface，中调一致（残差登记不变） |
| 无 world() 默认天空 | 面板线性 0.60、背景浅灰蓝 | ≈ambient brightness 600（Bevy 默认 80 的 7.5×）+ 背景远亮于 ClearColor srgb(43,44,47)——**严重错误主因**：137/290 例未声明 background，全被默认天空冲洗 |

### 默认 world 修复（pipe_writer）

未声明 background 时 pipe_writer 不再留空（bob 默认天空），改发
校准梯度 world：
`world(top=(1,1,1), horizon=(0.169,0.173,0.184), bottom=(1,1,1), strength=0.12)`
实测面板线性 0.078（ambient 80 目标 0.080）、horizon 背景
0.022（ClearColor 线性 0.024）；天顶背景 0.055 亮于 Bevy 平
色，登记残差。平色 world 无法同时对齐 ambient 与背景
（strength=0.0802 白：面板 0.082 但背景同亮 0.080），梯度是
解耦手段。3d_scene/rect_light 已删平白 background 行走默认
梯度；lighting 的橙红 ambient 仍平色（背景橙带残差登记）。

### 本轮重校示例（main.rt+.humanoc 同步，Extract 等价复验）

lighting spot 89.38/0.4；3d_scene、rect_light 去平背景；
pbr sun 2.5→1.503（1500 lux）；shadow_biases sun 2.6→10.02
（DirectionalLight 默认 10000 lux）；shadow_caster_receiver
sun 2.2→1.002（OVERCAST 1000）；spherical_area_lights point
14→1002 W（默认 1e6 lm，71× 偏暗）并删发明 area fill；
tonemapping sun 1.1→15.03（15000 lux，13.7× 偏暗）。
8 例预览图已本地 bob 1.4 单帧重渲入 `preview/png/`
（verify ok；150 帧视频仍交 Action）。

### 残差 / 待办（不冒充 90% 全覆盖）

- 其余示例 sun 功率多为手调 1-4（全仓 light=sun 分布
  0.25-4.0，无一例 10.02 默认值），point/area 发明 fill
  普遍；逐例对照原版 lux/lumens 重算是下一节，本轮只修
  灯光中心例 + 默认 world 根因。137 例无 background 例的
  预览图因默认 world 变更全部待 Action 重渲（本轮 8 例
  已本地重渲），旧图不代表新画面。
- spotlight 专线降亮已落地（2026-12-30，用户反馈光斑
  太亮）：拟合锥 angle=2·45·(0.9+0.1·0.85)=88.65、
  blend=1.6·0.15=0.24（上文 87.75 为笔误，以公式为准）；
  power 物理 40.08 W 时 16 锥叠加光池冲成平板白
  （854×480：YMAX 219、>200px 0.95%），降 -1 档至
  20.04 W 后 YMAX 198、>200px 0.09%、蓝方块可读、
  光池层次保留（-1.5 档 YMAX 183 光池发灰，-0.5 档
  YMAX 209 仍偏曝）。这是 bob ACES/锥曲线对 Bevy
  TonyMcMapface 的 tonemap 补偿，不改 998 除数口径；
  预览图已重渲、SIMILARITY 复评 40→74（仍 <90）。
  volumetric_fog 仍专线文件。
- range 截断、SunDisk/gobo/volumetric、per-camera ambient
  作用域、ACES 高光压缩：blocked/近似登记不变（见上）。
- lighting 重做（2026-12-30，用户指构图/颜色全错）：根因
  相机 fov=85（原版 Camera3d 默认 π/4=45），主体小、橙红
  ambient 平色背景成带；fov45 后地面/双墙填满画面、背景
  几乎不可见。物理曝光 2.73 档在 bob ACES 下地面冲白、
  靛蓝墙转品红（TonyMcMapface 压得住），登记 -2 档
  tonemap 补偿 exposure=0.73，灯功率仍 998 校准不变
  （同 spotlight -1 档先例）；logo alpha 纹理、标记
  emissive、roughness 原版值一并接通。预览图本地 bob
  --fast 单帧重渲 verify ok，SIMILARITY 复评 58→90±5
  （未与原图像素并排）。
