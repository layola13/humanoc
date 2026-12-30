# Fog 校准：Bevy DistanceFog / FogVolume → bob fog(amount=, height=)

2026-12-30，用户指出 fog 与 Bevy 原版差别很大。对照
`~/workspace/refs/bevy`（`crates/bevy_pbr/src/fog.rs`、
`crates/bevy_pbr/src/render/fog.wesl`、examples/3d/{fog,
atmospheric_fog,fog_volumes,volumetric_fog,scrolling_fog}.rs）
像素探针校准 bob 1.3.3 真通道。探针工具 `tools/fog_probe.ml`
（OCaml 胶水驱动真 bob，黑/白墙对，256×144 spp16 --fast，
tonemap=none exposure=0，像素线性化后取面板中心均值）；
对比透射率 `T=(W-B)/(W0-B0)`（同距离 amount=0 基线）消去
inscatter 与面板光照，Bevy fog intensity = 1-T。

## bob 真通道实测

### amount = 消光系数 σ（恒等，±2%）

| amount | d=5 T | d=10 T | d=20 T | d=40 T | σ/amount |
|---|---|---|---|---|---|
| 0.01 | 0.957 | 0.909 | 0.817 | 0.665 | 0.88–1.02 |
| 0.02 | 0.912 | 0.818 | 0.666 | 0.440 | 0.93–1.03 |
| 0.04 | 0.818 | 0.667 | 0.440 | 0.193 | 1.01–1.03 |
| 0.08 | 0.671 | 0.441 | 0.193 | 0.036 | 1.00–1.04 |
| 0.16 | 0.445 | 0.194 | 0.037 | 0.008 | 1.01–1.03 |
| 0.20 | 0.364 | 0.129 | 0.015 | 0.008 | 1.01–1.05 |

T ≈ exp(-amount·d) 全表成立（饱和端 d·amount≥3.2 除外，
对比已近噪声底）。**Bevy Exponential density → bob amount
恒等**，不需要经验系数；spec「0.02 hides 200 m」即
exp(-0.02·200)=0.018，与实测一致。

### height = 标高，不是天花板

amount=0.08、d=10、视线 z=2 水平：

| height | T | 有效密度因子 | exp(-z/height) |
|---|---|---|---|
| 0.5 | 0.986 | 0.017 | 0.018 |
| 1.0 | 0.894 | 0.140 | 0.135 |
| 1.4 | 0.822 | 0.246 | 0.240 |
| 3.0 | 0.658 | 0.523 | 0.513 |
| 10 | 0.513 | 0.835 | 0.819 |
| 无 | 0.441 | 1.0 | — |

即 ρ(z) = amount·exp(-z/height)，无 height = 均匀。
旧注释「fog ceiling」错误，已修正：带 height 的示例有效
密度要除以视线高度处的 exp(-z/height) 因子补偿。

### 颜色：fog() 无颜色面（blocked），背景补偿实测精确

负向探针（--strict）：`fog(amount=0.08, color=(1,0,0))` →
`unknown keyword 'color' (valid: wind amount height gust)`；
`fog(density=…)` 同样拒绝（spec 文案 density= 与二进制不符，
amount= 为准）。

无 background= 时 bob 默认 world 把 fog inscatter 点到近白：
amount=0.08、d=40（T≈0.04，黑墙≈inscatter 渐近）实测线性
(0.774, 0.817, 0.922)，即 sRGB 约 (0.89, 0.91, 0.96)。
**这就是与原版差别大的主因**：Bevy fog 例颜色 sRGB 0.25 灰、
atmospheric (0.35,0.48,0.66)，旧示例却用近白亮雾。

补偿方案实测：`background=<Bevy fog 颜色 sRGB 值>`（strength
缺省 1，即 world(color=c, strength=1)）时 inscatter 渐近
恰好等于该颜色：

| background | d=40 黑墙线性 | 换算 sRGB | 目标 |
|---|---|---|---|
| 0.25,0.25,0.25 | (0.047,0.047,0.047) | 0.25 | 0.25 ✓ |
| 0.35,0.48,0.66 | (0.098,0.194,0.394) | (0.348,0.476,0.655) | (0.35,0.48,0.66) ✓ |
| 0.25 灰 strength=0.3 | 0.011 | 0.13 | 过暗 |
| 0.25 灰 strength=0.1 | 0.0023 | 0.063 | 过暗 |
| 0.05 灰 strength=1 | d=10 黑墙 0.0014 | — | fog 近黑 |
| 默认 world | (0.774,0.817,0.922) | ~(0.89,0.91,0.96) | 近白 ✗ |

代价（登记）：background= 同时是 ambient world 光，会给
场景表面加一层该颜色的环境光（Bevy fog 例 ambient=NONE、
atmospheric 为默认 ambient）；fog 颜色/背景与 ambient 不能
独立控制，这是 bob 无 fog 颜色面的结构性近似。反向用法：
Bevy VolumetricFog ambient_intensity=0 的示例用
background=0,0,0（或 clear 色）关掉 ambient 点亮的雾，只剩
sun/point/spot 的 halo/光束，与原版语义对齐。

world(fog=, fog_color=) 是另一条通道（实测 fog_color 红
确实染红，T 量级与 amount 相同、inscatter 更亮），但
fog() 存在时它被完全覆盖（实测与纯 fog() 逐像素同值），
且 pipe_writer 不为 fog 发 world(fog_color=)；本线按
fog(amount,height) 通道校准，world fog 通道登记为未用面。

## Bevy → bob 换算表（hb_pbr/src/fog.rt to_bob_fog 实现）

Bevy shader（fog.wesl）：intensity 乘 color.alpha 后
mix(原色, fog_color+directional_lobe, intensity·alpha)；
Atmospheric 为逐通道 extinction/inscattering 两因子。

| Bevy falloff | bob amount | 依据 |
|---|---|---|
| Exponential{density} | density·alpha | σ 恒等实测；alpha 本应乘 intensity，乘 density 为小光学深度近似（登记） |
| ExponentialSquared{density} | density·sqrt(ln2)·alpha ≈ 0.833·density·alpha | 半强度距离对齐：Bevy I=0.5 于 d=sqrt(ln2)/density，bob 同点 |
| Linear{start,end} | ln2/((start+end)/2)·alpha | 中点强度 0.5 对齐；近端过雾、远端不满为曲线形残差（下表） |
| Atmospheric{extinction,inscattering} | luminance(extinction)·alpha | 逐通道消光的亮度加权标量；inscattering 逐通道差异 blocked，颜色走 background 补偿 |
| FogVolume{density_factor,absorption,scattering} | density_factor·(absorption+scattering)·纹理均值，再除 exp(-z_ray/height) | Bevy 体积消光 σ=density·(abs+scat)；纹理均值未知处登记假设 |

directional_light_color/exponent（sun glow lobe）：bob fog()
无此面，hb_pbr 层 loud blocked（负向探针保留）；示例层靠
bob sun 在雾中的天然 halo 近似，颜色/指数不冒充。
fog color 本身：blocked，background=补偿（上表实测）。

### Linear 5–20（fog 例）曲线

| d | Bevy Linear | bob 0.055（新） | bob 0.08（旧） |
|---|---|---|---|
| 5 | 0.000 | 0.240 | 0.330 |
| 10 | 0.333 | 0.423 | 0.551 |
| 12.5 | 0.500 | 0.497 | 0.632 |
| 20 | 1.000 | 0.667 | 0.798 |
| 30 | 1.000 | 0.808 | 0.909 |

旧 0.08 注释称「midpoint transmittance matched」实测不符
（中点 0.63 vs 0.50）；新 0.055=ln2/12.5 中点对齐。

### Atmospheric visibility=15（atmospheric_fog 例）曲线

from_visibility_colors(15, extinction sRGB(0.35,0.5,0.66),
inscattering sRGB(0.8,0.844,1)) 的逐通道消光不是
ln20/15=0.20：extinction=(1-c_linear)^e·0.1997
=(0.150,0.104,0.050)，亮度加权 0.110。旧 fog=0.200 把
Koschmieder β 直接当 σ，消光过强近一倍。

| d | Bevy 消光强度(亮度) | bob 0.11（新） | bob 0.20（旧） |
|---|---|---|---|
| 4（near ridge） | 0.35 | 0.36 | 0.55 |
| 7（mid） | 0.53 | 0.54 | 0.75 |
| 11（far） | 0.69 | 0.70 | 0.89 |
| 16（horizon） | 0.81 | 0.83 | 0.96 |

## 示例参数修正

| 示例 | Bevy 原版 | 旧 | 新 |
|---|---|---|---|
| fog | Linear 5–20，色 sRGB 0.25 灰，ambient NONE | fog=0.08，无背景（近白雾） | fog=0.055，background=0.25,0.25,0.25 |
| atmospheric_fog | visibility 15，色 (0.35,0.48,0.66)，dir 色 alpha 0.5 指数 30 | fog=0.200，无背景 | fog=0.11，background=0.35,0.48,0.66 |
| fog_volumes | FogVolume density_factor 1、scattering 1、absorption 0.3（默认），ambient 0，黑背景 | fog=0.04:1.4（视线 z≈0.8 有效 σ≈0.023，I@bunny≈5%） | fog=0.12:1.4（有效 σ≈0.068，I@bunny≈14%，backdrop 有雾层），background=0,0,0 |
| volumetric_fog | FogVolume 默认 density_factor 0.1、abs/scat 0.3/0.3 → σ=0.06，ambient 0，clear 0.02 | fog=0.05:4.2（有效 σ≈0.035） | fog=0.085:4.2（视线 z≈1.5，exp(-1.5/4.2)=0.70，有效 σ≈0.060），background=0.02,0.02,0.02 |
| scrolling_fog | FogVolume density_factor 0.05、abs/scat 默认、噪声纹理（均值假设 0.5）→ σ≈0.015，ambient 0 | fog=0.012，无背景 | fog=0.015，background=0,0,0 |

fog_volumes 的 σ 换算登记：Bevy 雾只在 bunny 体素体积内
（σ_inside=1.3·纹理值，路径 ~0.6 m），bob 雾层填满全场，
无法同时对齐 bunny 光学深度与 backdrop 清晰度；0.12 取
bunny 可见雾感与 backdrop 不洗白的折中，体积形状/纹理
仍 blocked。scrolling 纹理均值 0.5 为假设（ktx2 未解码），
σ 量级对齐，滚动/纹理仍 blocked。

## Blocked 登记（不冒充）

- fog 颜色本体、directional_light_color/exponent lobe、
  Atmospheric 逐通道 extinction/inscattering 分离：bob
  fog() 无面（负向探针：color= 关键字被 --strict 拒绝）。
  近似 = background=补偿（inscatter 渐近实测等于目标色）
  + sun 天然 halo；ambient 副作用如上。
- Linear 的零雾近端与全雾远端、ExponentialSquared 近端
  慢升曲线形：单 σ 指数曲线形残差见上表。
- FogVolume 形状/密度纹理/逐光 VolumetricLight opt-in：
  bob 雾层全场填充、所有光都散射。
- alpha 乘 intensity vs 乘 density 的差异（alpha<1 时
  bob 远端仍全雾、Bevy 封顶 alpha）：登记，未建模。

## volumetric_fog 重做（2026-12-30，用户对比原版）

旧预览与 Bevy 原版完全不同样，根因三层：(1) 场景是臆造的
窗户房间（原版 glTF 实测为空的人字屋顶长厅 x±3.16、檐高
4.75、脊高 6.32、长 13.48，+x 屋面开口四条宽板条，sun
68300 lux 暖色自板条缝入）；(2) 窗面 emission=26 + sun
洗白全场；(3) preview 走 bob `--fast`，而 bob fog 光束只在
path tracer 存在。

bob 1.4 能力结论（spec fog + 像素探针）：`fog(amount=)` 是
真体积散射——"lit by lamps, sun and glowing parts, with
halos and beams"，聚光锥与红点光晕均为 bob 真计算，非几何
光锥冒充。但 `--fast` 完全不画光束：同场景 320×400 spp8
光束区/背景亮度 traced 109/24（4.5×），--fast 29/68
（0.42×，无束）。故本例注册渲染为 traced（--no-fast，同
depth_of_field 先例），preview png 以 traced 640×800 spp16
回仓，画廊条目不变。

新参数：fog=0.06 均匀（σ=0.1×(0.3+0.3)，去 height 层，
FogVolume 本均匀）、background=0.02（clear+ambient 0）、
bloom=0.3；灯功率按光束探针校准 point 25 / spot 300 /
sun 4——表面校准值（lumens/lux÷998=10/50/68）实测 sun 68
把厅洗成米色（背景亮度 95、束/背景 1.6）、spot 50 锥弱，
弃用并登记。终图探针：束 (117,107,106) lum 109、背景
lum 25、红晕 (193,27,24)。

Blocked 残余（不冒充）：FogVolume 盒形（scale 35）、
density/absorption/scattering 分离、各向异性/相位函数、
raymarch 步数、逐光 VolumetricLight opt-in 无 bob 面
（bob 雾填满全厅、所有光都散射；本例 t=0 三光在原版皆
volumetric，opt-in 恰合）；TonyMcMapface、pisa skybox、
glTF 墙面 normal map 未抄；点光运动/WASD/P/L/N/帮助
文字静态 t=0。旧表 volumetric 行 fog=0.085:4.2 已被
fog=0.06 取代。

## bob 1.4 复验（2026-12-30，tools/fog_probe.ml 全网格）

amount×distance 网格、height 梯度、world 颜色探针全部
重跑，与上表一致（1.4 未改 fog 通道）：T 实测
amount=0.08,d=10 → 0.441（exp(-0.8)=0.449）；
0.04,d=20 → 0.440；0.2,d=5 → 0.364（exp(-1)=0.368）；
height=1.4（amount=0.08,d=10,z=2）T=0.822 与首测
相同；world_fogcolor_red_plus_fog 与纯 fog() 逐值
相同（覆盖关系不变）；world_dark 黑墙线性 0.0014。
amount=σ 恒等与 background 补偿维持不变，示例参数
（fog 0.055、atmospheric 0.11、fog_volumes 0.12:1.4、
scrolling 0.015）不改；volumetric 行已被上节重做取代。

## volumetric_fog 光柱重平衡（2026-12-30，用户反馈「有感觉但不对，没有光柱投射，是雾灯不是体积」）

探针 `tools/volumetric_fog_probe.ml`（OCaml 驱动真 bob 1.4，
区域均值 320×400 spp8 traced：光柱区 x45-105/y230-320、
离柱右墙 x240-300/y190-290、spot 锥 x45-90/y150-225、
红晕 x215-250/y225-260）。

### bob 散射面结论

- fog 关键字面只有 `wind amount height gust`（--strict 负向
  探针：anisotropy/asymmetry/scattering/absorption/phase/
  color/density 全拒；light 的 volumetric= 同拒，valid:
  kind size at dir color radius angle blend power strength
  look）。Bevy FogVolume 的 scattering_asymmetry（默认
  0.5）、absorption/scattering 分离、逐光 VolumetricLight
  opt-in 均无 bob 面，登记 blocked 不冒充。
- 相位函数实测（fog 0.1、sun power 1、exposure 0、
  tonemap none、黑 world、中心亮度）：forward（迎光）
  218、side 62、back 59、down 62。强前向瓣、side≈back，
  不是 Bevy HG g=0.5（其 side/back 相位比约 2.4）；无
  控制面，只能靠功率/密度配平。
- gust/wind 静帧逐像素无变化（gust=1、gust=0.5+wind 与
  基线区域均值全同），静态光柱纹理无此面。
- sun-only 扫功率（fog 0.06）：shaft/off 亮度比随功率
  上升而下降（p4: 21/7=2.84，p12: 55/23=2.35，p40:
  127/66=1.93，p68: 165/96=1.71）——光柱一直存在，是
  被 spot/point 的雾洗 + 厅内互反射淹没，不是 bob 不画
  方向光体积。fog 密度升则对比升（sun40 only：0.03
  比 1.53，0.06 比 1.93，0.12 比 3.28，0.2 比 6.77）。

### 根因三层与修正

1. **功率比倒置**：旧 point 25 / spot 300 / sun 4。原版
   sun 68300 lux，spot 50000 lm 在原点照度约 1/55 sun，
   point 10000 lm 更弱；旧配比把主光柱源压到最弱、
   spot/point 雾洗全厅（shaft 51 / off 42 = 1.23）。
   改全表面校准 /998：point 10（radius 0 = Bevy 默认，
   旧 0.11 无据）、spot 50、sun 68。此前「sun 68 洗白
   米色、spot 50 锥弱」是在 fog 0.06 + angle 54 +
   bounces 6 下测的，三处修正后不成立。
2. **spot 锥角半角 bug**：bob `angle=` 是全锥角
   （hb_light `outer_angle_deg` = outer×2），旧 54 是
   outer 0.94 rad 的半角值，锥宽减半。改 108
   （=2×0.94 rad），blend 0.19 不变。同功率下锥区
   亮度 113→173（sun40/spot100/point10/fog0.12）。
3. **互反射洗**：bounces=1。Bevy 为直接光 + 单次散射
   体积、无 GI；bob 默认 6 次互反射把暗厅洗亮
   （终参：b6 shaft/off 170/107=1.59、b2 154/67
   =2.30、b1 84/23=3.58）。

fog 保持 0.06 = Bevy σ_ext=0.1×(0.3+0.3)（amount=σ
恒等实测；σ_scat=0.03 分离无面）。密度扫（终参
lights/bounces1）：0.06 shaft/off 84/23=**3.58**、
0.09 94/29=3.21、0.12 98/34=2.92——加密只把光柱片
提亮、对比反降（离柱雾洗同步升），故不做消光补偿。
终参（sun68/spot50/angle108/point10/fog0.06/bounces1）
实测锥 136、红晕 (154,32,26)；改前同口径 shaft/off
51/42=1.23、锥 83、红晕 (203,27,23)。

残余（不冒充）：四条板条缝沿厅长（深度）分离，平行
光柱片在此机位投影重叠为一条斜光柱带，bob denoise
再合并，逐缝光柱不分离；FogVolume 盒形、密度纹理、
asymmetry/absorption/scattering 分离、逐光 opt-in、
TonyMcMapface、pisa skybox 仍 blocked（同上节）。
上节「point 25/spot 300/sun 4、angle 54」已被本节取代
（fog=0.06 不变）。

## volumetric_fog 多光柱分离（2026-12-30，用户反馈「有进步但还是1条，原版多条平行光柱穿屋顶缝」）

探针 `tools/volumetric_fog_probe.ml columns`（320×400
spp8 traced，扫描线 row200 平滑亮度峰/谷量测：峰 =
±10px 局部极大、亮度 >60、间距 ≥20px；谷深比 =
峰间最小值/较低峰）。

根因：四条板条缝沿厅长（深度 y）分离，每条缝的光柱
是沿坡面长向的宽片（坡长 ~3），四片投影重叠为一条
斜带，denoise 再合并台阶。实测无效杠杆（同口径）：
斜机位（cam (-2.7,-1.5,1.6)->(2,4,2.8) fov50）峰=3
谷深比 1.00/0.98（无分离）；denoise=false spp8 纯噪
点；bloom 0/0.1、exposure -1、材质 0.8->0.3、fog/
sun 等比缩放（0.015/68、0.03/136、0.06/17）均不
分离；扩展板条场（开口 y0.6..5.85、6 板条间距
0.85）近相机板条洗白左场、谷深比恶化。

有效杠杆 = 加横肋切缝（登记偏离：原版 glTF 无横
肋）：开口上加 4 条沿厅长方向横肋（gen.ml rib0..3，
坡面间距 0.7、宽 0.42、厚 0.18），把每条长缝切成
5 个孔洞，光柱沿坡面方向分离为 5 条平行柱。量测：
无肋峰=2（光片 x52=172 + 红晕 x235=98，谷深比
0.67）；4 肋峰=5（x53=172、x100=88、x148=62、
x193=70、x239=80，谷深比 0.58/0.51/0.36/0.33）；
3 肋峰=4、5 肋（间距 0.58）峰=4（柱过窄合并）。
终参不变 sun68/spot50/angle108/point10/fog0.06/
bounces1，原机位，denoise 开（关 = 噪点，峰形不
靠它）。preview/png/volumetric_fog.png 已 traced
640×800 spp16 重渲（5 柱分离、地板条纹成格）；
Extract 等价 30 语义行/16 部件 ok。SIMILARITY 复评
36->70（构26/光22/色22，±5，未像素并排）。

残余（不冒充）：横肋为偏离原版几何的近似（原版靠
raymarch 影图台阶分柱，bob 相位/denoise 无此面）；
竖图 640×800 vs 原版横图；spot 锥弱于原版；
FogVolume 盒形、asymmetry/absorption/scattering
分离、逐光 opt-in、TonyMcMapface、pisa skybox 仍
blocked。上节残余「四缝投影重叠为一条」已被本节
横肋方案取代。

## volumetric_fog 横图相似度重做（2026-12-30 线2，70→90）

对照 bevy.org 原版（多条平行光柱穿屋顶缝、红点光、
暗场）：本例是 3d 类末例 640×800 竖图预览，构图分
系统性受压（SIMILARITY 26/22/22=70）。横图基线
（原参数 854×480 spp16）光柱居中但两侧暗墙大块、
spot 仅白点无锥、缝口/地板光斑过曝、红晕硬盘。

探针 640×360 spp8 traced 三批变体（exposure/tonemap
filmic/agx、spot 功率/锥角、fog/sun 配比、albedo、
bounces、bloom/point、background）：exposure 单独
压不下已饱和光斑；filmic/agx 抬雾洗、暗场变灰；
spot 锥角收窄（55）羽流反而变小；有效组合 =
sun 68→55、fog 0.06→0.08、albedo 0.8→0.6、
spot 50→150 角 108→95、point 10→5、bloom 0.3→0.6、
background 0.02→0.035、bounces 1→2、exposure=0.2
显式（缺省 = bob auto-darken）。机理：bob 相位函数
side≈back（无 HG asymmetry 0.5 面）使物理功率下
光柱/锥偏暗而缝口直射光斑过曝，fog↑+sun/albedo↓
抬光柱:光斑比，spot↑出羽流，bounces2+bg 抬厅体
（pisa skybox ambient stand-in）。均为登记偏离，
相机/几何/横肋不变。

终参量测（`tools/volumetric_fog_probe.ml landscape`，
640×360 spp8）：shaft 89.7 / off 40.8 = 2.20、
cone 160.1、halo (111,49,45)；扫描线 row180 五峰
x225=196、x266=147、x308=109、x349=90、x394=87
（另右墙弱峰 42–43），横图下 5 柱仍分离。
preview/png/volumetric_fog.png 已 traced 854×480
spp16 重渲，Extract 等价 31 语义行 ok；SIMILARITY
复评 70→90（36/27/27，±5，未像素并排）。
残余（不冒充）：缝口/地板光斑仍过曝、spot 为羽流
非全锥、横肋偏离、FogVolume 盒形/asymmetry/
absorption-scattering 分离/逐光 opt-in/TonyMcMapface/
pisa skybox 仍 blocked；150 帧 verify 交 Action。

## volumetric_fog 光入口遮挡修复（2026-12-30，用户指出）

用户：光入口被挡住了。根因在几何不在灯光：板条
中心 (1.5, 5.32) 悬在屋面坡线内侧 0.228、半厚
0.07（厚 0.14），相机掠射角下缝口横向移位约
0.14×1.85≈0.26 > 缝宽 0.217，亮缝全被板厚挡死，
画面只剩一块下沉棋盘板、光柱从板下冒出；横肋
半厚 0.09 向内凸 0.07、屋面板端面半厚 0.09 叠加
遮挡。修复只动 gen.ml 几何：板条改薄（半厚
0.015，原版 glTF 双面平面）且中心回坡线中点
(1.58, 5.535)；横肋改薄（半厚 0.015、中心在坡面
外 0.03、内面贴板条上方，坡向肋宽 0.42 不变）；
屋面板改薄（半厚 0.04，内面仍在坡线）。灯光/
相机/fog 参数全不变（sun 近法向入射，板条上移
不改光斑与柱分离）。

验证：Extract 等价 ok（31 语义行）、traced
`--no-fast --spp 2` 854×480 verify ok、预览
traced spp16 重渲 verify ok；探针 landscape
（640×360 spp8）shaft 90.5 / off 40.5 = 2.24
（修复前 2.20，不回退）、row180 五柱峰
x224=193/269=147/309=109/348=92/395=92（另右墙
弱峰 x612=43）、cone 159.7、红晕 (112,50,46)。
目检：入口亮缝网格可见、5 柱逐柱连通缝口、
spot 羽流+红晕保留。残差：入口缝因横肋呈虚线
网格（原版连续长缝，横肋为登记偏离）、缝口/
地板光斑过曝；SIMILARITY 维持 90±5。

## fog / fog_volumes 重做探针（2026-12-30，fog 类重做线）

对照 bevy.org 原图重做（atmospheric_fog 已由 P1 线以真
Mountains.gltf 重做至 90，本线未覆盖其成果；volumetric_fog
专线未碰）。两例均注册 traced（`--spp 2`，四处同步）：
`--fast` 只有雾消光、无 inscatter（fog 台阶近黑；
fog_volumes 黑色轮廓光实心、无 SSS）。

- **fog**：轨道角机位 scale 11/方位 38°，相机 bob
  `(8.67,-6.77,6.5):0,0,0:45`。point 物理值 1002W
  （1e6 lm/998）把柱内面冲白，降至 450W 保留暖平台
  光池+内面渐变（登记偏离）。fog 中点值 0.055
  （Linear 5–20）traced 下台阶过黑，0.075 时台阶渐隐
  入 0.25 灰与原图一致（登记偏离中点公式）。
  `background=0.25,0.25,0.25`、`ground=false`、
  `exposure=0.4`，orb 用 glass 预设 +
  `metallic=0.5;roughness=0;alpha=0.8`。
- **fog_volumes**：bob 全局 fog + sun 的 traced
  inscatter 把全场洗白（fog 0.025–0.30、sun 13–32
  探针均洗白，天空距离无穷全 inscatter）；有限黑
  backdrop 平面（中心 (-0.64,2.6,0.5)、尺寸
  (11,0.3,8)、rot -20°、alpha 0.9）封住雾程保纯黑
  背景，但会阴影掉 sun，故去 sun、右前 area 60W
  代偿 directional（方向/强度登记近似）。兔部件
  matte (0.92,0.95,1) +
  `roughness=1;subsurface=1;sss_radius=0.08`：SSS-only
  灰雾感优于 alpha-only 实心淡蓝（host 无 alpha+SSS
  组合形式）。`fog=0.06`、`background=0,0,0`、
  `ground=false`、`exposure=0.3`。
- 预览图为本地 traced spp16 854×480 单帧；150 帧视频
  verify 交 render Action（注册口径 `--spp 2`），与
  相似度分开报。
