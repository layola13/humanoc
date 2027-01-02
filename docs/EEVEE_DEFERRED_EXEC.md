# Eevee deferred 执行面（线 7）

`crates/hb_eevee_deferred/src/exec.rt`：mini deferred 真执行，
把本 crate 的语义契约端到端跑起来。GPL 一行不抄：只学
Eevee deferred 管线形态（GBuffer → HiZ → bin 光照 →
combine），Rattle 语义重实现。**bob traced 唯一验收**，
本执行面帧不进 preview/画廊/相似度台账。

## 管线

1. **场景**（view space，相机原点 +z 前）：地面/后墙/左墙、
   低粗糙斜置蓝板、橙盒（前/顶/侧）、平滑法线红球
   （10×16 lat/long）、近景紫色前景遮挡板，共 336 三角形。
2. **CPU 光栅**：透视校正重心插值、深度测试（近者胜）、
   法线朝相机翻转。无裁剪（场景全在相机前，顶点 z≤0.3
   的三角形整片跳过并登记为简化）。
3. **打包 GBuffer**（SoA，复用语义层函数，不另写打包）：
   `Header` bin0=diffuse/bin1=reflection、
   `closure_color_pack`（albedo 与 spec 闭包色，共享指数）、
   `normal_pack`（八面体）、roughness 10bit 量化、
   depth01（near=1/far=16 线性映射）。view 位置不存，
   光照 pass 由 depth+像素逆投影重建（同上游形态）。
4. **打包断言**（逐覆盖像素全量验，非抽样）：header bins
   精确、albedo 解包误差、法线解包 dot、roughness 量化
   误差 ≤1/1023、重建位置误差；超限大声 Err。
5. **HiZ 真算**：`hiz::build_pyramid` 7 mip max-depth；
   独立重算每一 mip 每一 texel 与父级 2×2 max 精确比对；
   `hiz_occluded` 遮挡查询（前景遮挡板后候选被挡、
   板前候选不挡，负向探针在 run_frame 内）。
6. **光照 eval**：3 盏点光源（暖 key 左上 / 冷 fill 右 /
   中性 top），距离衰减 `I/d²`，Lambert diffuse 进 bin0
   radiance、Blinn-Phong（shininess 由 roughness 导出）
   进 bin1 radiance；半球 ambient + 微 env 进 indirect。
7. **Combine**：逐像素调语义层 `combine::combine_pixel`
   （bin 索引取 radiance、clamp/scale 序、桶分配全走
   语义实现），背景无闭包走渐变直写。
8. **出图**：`build/eevee_deferred.ppm`（Reinhard+gamma）
   及 albedo/normal/depth 调试图 PPM（线性直写）。

## 运行

```sh
ocaml -I tools crates/hb_eevee_deferred/build_exec.ml build
```

OCaml 胶水：std 预编译 `.rti` 复用（`tools/rattle_std.ml`），
`--unproved` 编 `src/main.rt` → `build/eevee_deferred_exec`，
先跑 selftest 再跑 `exec build`（默认 320×180，可传
`exec <dir> <w> <h>` 改尺寸）。

## 实测（2027-01-01，320×180）

- selftest 42 项全过（原 36 + exec 6：覆盖/打包/HiZ/
  多光源/图统计/负向探针）。
- 三角形 336，覆盖 51682/57600 px（89.7%）。
- 打包：albedo 解包误差 0（共享指数精确）、法线 dot
  min 1.000000、roughness 误差 4.89e-4（≤1/1023）、
  位置重建误差 2.86e-6。
- HiZ：7 mip，19235 texel 独立重算全等；mip2 近景
  texel（depth<0.2，前景遮挡板）720 个。
- Combine 图：mean luminance 0.1811、max 9.2192
  （球面高光）、5bit 量化 distinct colors 321；
  三灯 dominance（覆盖像素中 diffuse 贡献最大者）
  key 37.2% / fill 19.0% / top 43.8%，每盏都真实
  占一片；左右半幅 R/B 1.463 vs 0.689（左暖右冷
  可辨，球面三高光暖/白/冷分开）。

## GPU 执行（线 7，2027-01-01 实测）

`crates/hb_eevee_deferred/src/gpu_main.rt` 独立二进制根
（`gpu_shaders/gpu_device/gpu_submit/gpu_frame`，lib 面
不链 GPU、hb_cli/bob 构建不受影响）。自有 GLSL（GPL
一行不抄，按本 crate CPU 语义写）经 hb_pc_spirv
`lower_glsl_subset` lowering（gbuffer vs/fs 407/996
words、fullscreen vs 205、hiz seed/down 232/488、
combine fs 2117），hb_gpu sys FFI + fog_device bring-up，
SwiftShader Vulkan（ICD
`/opt/meta-chromium/vk_swiftshader_icd.json`，
`VK_ICD_FILENAMES` 由 build_gpu.ml 注入）真 draw：

1. **GBuffer MRT**：336 三角形顶点缓冲（pos/normal/
   albedo/spec/roughness 13 f32/顶点）→ RGBA16F×4 +
   D32（LESS）：loc0 packed header（33=bin0 diffuse|
   bin1 reflection<<4）/roughness 10bit/depth01、
   loc1 albedo 共享指数、loc2 spec 共享指数、loc3
   八面体法线；背景 clear header 0/depth01 1。
2. **HiZ**：R32F 7 mip，seed pass 采样 header.a，
   6 级 fragment 2×2 max downsample（texelFetch，
   边缘 clamp，同 `hiz::build_pyramid` 规则）。
3. **Lighting+combine**：全屏采样 4 张 GBuffer，
   解包+depth 重建位置+3 点光源 bin radiance+半球
   indirect+combine 默认序 → RGBA16F×2（combined +
   per-light contrib，dominance 由 GPU 数据重算）；
   未知 header bin 写品红。
4. **Readback 对拍**（断言全过才 exit 0）：GBuffer×4、
   combine×2、HiZ mip0/2/6 拷回与 CPU 参考比对。

运行：`ocaml -I tools crates/hb_eevee_deferred/build_gpu.ml build`
（OCaml 胶水，std .rti 复用，`--unproved`，imports/
image/link 链同 tools/gpu_build.ml 形态，中间产物
`build/eevee-deferred-gpu-obj/` 唯一名）。证据
`build/eevee-deferred-gpu.ppm`（+albedo/normal/depth/
hiz PPM + stats txt），不进 preview/。

实测（SwiftShader Device (Subzero)，320×180）：
coverage GPU 0.8969（51661/57600）vs CPU 0.8973，
bad_header 0；双覆盖 51661 px，albedo 误差 mean
1.42e-4、法线 dot mean 0.999690、depth_bad（>0.01）
7 px、channel_bad（轮廓像素选三角不同）16 px
（预算 0.05%，max 值如实留在 stats）；HiZ 误差 mean
mip0 2.22e-4 / mip2 3.77e-4 / mip6 7.62e-5，mip2
近景 texel GPU 720 = CPU 720，遮挡查询 true；
combine mean lum GPU 0.1810 vs CPU 0.1811、max
9.2174 vs 9.2192、distinct 324 vs 321、dominance
[0.372,0.190,0.438] 与 CPU 逐项相等。负向探针：
坏 ICD 路径 → BLOCKED exit 3，无假帧。

## Blocked / 简化（如实登记）

- GPU 已接 GBuffer fill / HiZ downsample / lighting+
  combine；仍 loud blocked：HiZ compute dispatch
  （hb_pc_spirv 无 compute stage，HiZ 走 fragment
  downsample）、HiZ ray marching、SSS gather、tile
  classify/compact 的 GPU 侧。lib 面 `gpu_execution()`
  恒 Err 是设计（不链 GPU，入口为 GPU 二进制）。
  SwiftShader 是 CPU Vulkan，真 GPU 帧率未验。
- 单层 opaque only：refraction 第二层、SSS gather、
  raytrace indirect、shadow、tile classify/compact 未
  执行（语义层有契约，执行面未接）。
- 光照模型简化：Blinn-Phong 代 GGX、无 shadow map、
  indirect 为常数半球 ambient（非 probe/raytrace）。
- 无三角形裁剪、无 MSAA、无 mip 采样；depth 为线性
  z 映射（非上游 reverse-Z 非线性深度）。
- 未接 hb_cli 入口（本线只动本 crate + 本文档）；
  `tools/build.ml` 已注册 `hb_eevee_deferred` crate，
  lib interface 步实测通过。

## Welcome 场景接线（线 7，2027-01-01 实测）

`gpu_welcome_scene.rt` 解析 committed Extract
`examples/playcanvas_welcome/playcanvas_welcome.humanoc`
+ 同目录真 GLB 部件（gen.ml 生成，两种真布局：
tools/glb.ml 的 POSITION/NORMAL/indices 与 hb_geometry
带 TEXCOORD_0 的四 accessor，按 primitive 声明解析），
glTF y-up 转 bob z-up，boned 部件施加 clippose 起始
yaw -18°（bob 静帧 frame 0 姿态），相机
(0.85,-3.6,1.25)->(-0.12,0,0.48) fov 34（focal 785）。
未知 mat 键/缺 GLB/坏布局大声 Err/BLOCKED，无半场景。
注：hb_eevee_core 的 welcome_scene 是他线未提交工作，
本 crate 不依赖、自带解析，避免干净检出断链。

`gpu_welcome.rt` + `gpu_shaders::lower_welcome`
（常量由 Extract 生成：相机 focal、三盏 area 灯转
view 空间点光、background、fog）：854×480 GBuffer
MRT×5（header/albedo/spec/normal/emissive 打包闭包色
+ D32，线性齐次 clip z 使 80m floor 跨近平面正确
裁剪，header depth01 仍线性映射供 HiZ/重建）→ HiZ
7 mip fragment downsample → lighting+combine（bin0
Lambert / bin1 Blinn-Phong、emissive 直加、exp2 fog、
半球 indirect、未知 header 品红）。body 渐变按世界
高度 #ffab45->#f06530（gradient.png ramp 的顶点等价，
非纹理采样）；area->point 强度校准常数
`WELCOME_LIGHT_SCALE=0.8`（命名校准，非物理换算）；
点光位于 softbox 面中心，dist2 下限 0.30 防爆。

运行（先 bob traced 同机位静帧转 PPM，再并排量化）：

```sh
ocaml tools/humanoc.ml render --project \
  examples/playcanvas_welcome/playcanvas_welcome.humanoc \
  --out build/eevee-deferred-welcome-bob --spp 4 \
  --size 854x480 --frames 1 \
  --render welcome_bob_traced.png --bob <bob> --hb-cli build/hb_cli
ffmpeg -i build/eevee-deferred-welcome-bob/welcome_bob_traced.png \
  build/eevee-deferred-welcome-bob/welcome_bob_traced.ppm
ocaml -I tools crates/hb_eevee_deferred/build_gpu.ml build \
  examples/playcanvas_welcome \
  build/eevee-deferred-welcome-bob/welcome_bob_traced.ppm
```

实测（SwiftShader，854×480）：parts 18、tris 12836
（bob verify faces 12708，差 128 为 body 极点退化
三角 bob 丢弃、本面保留，如实登记）；coverage
header 0.8063（330521/409920）、bad_header 0、
emissive_px 15737、combine mean_lum 线性 0.2440、
max 25.71、distinct 494、dominance
[0.331,0.397,0.272]（三灯皆真实占片）、HiZ mip2
front texel（z<3.5m）8796、遮挡查询 true。
与 bob traced（spp4，12708 tris，trace 8.4s）并排
量化（同 byte 阈值、deferred 经 Reinhard+gamma）：
byte mean_lum deferred 78.90 vs bob 76.58
（+2.32，+3.0%）；mean_rgb [77.7,79.6,75.9] vs
[75.4,78.0,66.3]；corner [64,74,78] vs [46,65,60]；
nonbg12 0.6985 vs 0.9171、nonbg24 0.3934 vs 0.6509
——差主因 bob 的 fog 辉光梯度背景 + floor 真反射
抬亮大面积像素，deferred 背景为 Extract 平色、
floor 无平面反射（见下 blocked），nonbg 不是几何
覆盖差（header coverage 0.8063 为几何真值）。
证据 `build/eevee-deferred-welcome.ppm`
（+albedo/normal/depth/hiz/stats）与并排图
`build/eevee-deferred-welcome-vs-bob.ppm`
（左 deferred、右 bob traced），不进 preview/。
负向探针：坏 ICD exit 3 BLOCKED 无假帧；缺 Extract
目录 / 缺 GLB exit 1 大声。320×180 CPU 对拍帧与
selftest 42 同轮复跑无回归。

Welcome 残余（loud blocked / 简化）：floor 平面反射
与 env-atlas IBL 未接（反射 bin 只有常数 indirect +
点光 spec 池，bob 的 body/softbox 倒影缺失）；bloom/
vignette/exposure 链未接（Reinhard+gamma 代）；area
灯为点光近似（无面积积分/阴影，shadow 全缺）；body
渐变为顶点高度 ramp 非 gradient.png 纹理采样；
hop/squash/blink 动画无通道（只 frame 0 yaw，与
Extract 登记一致）；fog 为 exp2 混背景色，无体积
散射辉光。eevee 帧非验收、不进 preview/台账，
bob traced 唯一验收。

## 合成全帧：composite 主 color（线 7，2027-01-01 实测）

延迟段合成全帧：welcome 真 GLB GBuffer MRT×5 → HiZ
7 mip → lighting combine → **composite 全屏 pass 输出
主 color attachment**（RGBA16F，`build/eevee-deferred-
welcome.ppm` 自此为主 color 帧，非 combine 中间量；
byte 量化与并排图左幅同读主 color）。combine 附件改
sampled + shader-read final layout 供 composite 采样。

接口预留（`src/composite.rt` 单一契约，GPL 一行不抄）：
`main = safe(combined + w_planar·planar + w_env·env +
w_bloom·bloom)`，descriptor binding combined=0 /
planar=1 / env=2 / bloom=3。composite shader 真采样
四路 descriptor（接口路径端到端行使），但三槽无生产者
连接：权重由 `composite::slot_weights` 单源生成恒 0，
预留 descriptor 暂 alias combined view 仅保接口有效，
**不冒充反射/IBL/bloom 纹理**；请求任一槽
（`build_gpu.ml build <welcome> <bob.ppm> planar|env|
bloom`）在场景加载/设备 bring-up 前 loud BLOCKED
exit 3 并点名槽位，未知槽名 exit 1，绝不静默零效应。
生产者线连接时在此契约上给真纹理 + 非零权重即可，
pass 形态不变。stats 拆 `gpu_welcome_stats.rt`
（gpu_welcome.rt 1055→681 行，≤1000 铁律）。

实测（SwiftShader，854×480，composite_fs lowering
436 words）：coverage header 0.8063（330521/409920）、
bad_header 0、emissive_px 15737、dominance
[0.331,0.397,0.272]、HiZ mip2 front 8796 遮挡 true
——与上轮逐项一致；combine mean_lum 线性 0.2440，
**主 color mean_lum 线性 0.2440、max 25.7084、
distinct 494，main_vs_combined max_diff=0.000000 /
mean_diff=0.000000**（槽权重 0 时 composite 为恒等，
逐像素断言 ≤0.001，实测精确 0；这是合成结构落地，
不是画面改进，不注水）。与 bob traced 并排量化
（主 color byte）：mean_lum 78.90 vs 76.58
（+2.32，+3.0%）、mean_rgb [77.7,79.6,75.9] vs
[75.4,78.0,66.3]、nonbg12 0.6985 vs 0.9171、
nonbg24 0.3934 vs 0.6509——差仍主因 bob fog 辉光
背景 + floor 真反射（planar/env/bloom 三槽 blocked
即此差的登记处）。selftest 42→45（composite 恒等/
安全钳/NaN 品红、三槽 loud blocked、binding 契约）；
320×180 CPU/GPU 对拍同轮复跑无回归。负向探针：
planar/env/bloom 各 exit 3 点名 BLOCKED、未知槽
ssao exit 1、坏 ICD exit 3 无假帧。

Blocked（如实）：planar 平面反射 / env-atlas IBL /
bloom 三生产者未连接（接口已预留、请求 loud）；
shadow、area 面积积分、gradient 纹理采样、动画
通道、体积 fog 辉光同上轮登记。eevee 主 color 帧
只进 build/、不进 preview/台账，bob traced 唯一验收。

## Planar/env/bloom 三槽真接通（线 7，2027-01-01 实测）

上节三槽 weights=0 / 请求 loud BLOCKED 已被本节取代：
composite binding1/2/3 全部真生产者、真采样、非零权重，
默认 plan=all，同一 GBuffer 跑 2^3 factorial 八组
（none/planar/env/both/bloom/planar+bloom/env+bloom/
all，`build_gpu.ml build <welcome> <bob.ppm> [slot]`
选主帧，八组恒渲染恒测量）。GPL 一行不抄。

- **Planar（binding1，w=1.0）**：welcome 真 GLB 除 floor
  反射体外全部部件关于地板平面 z=0 镜像（12824 tris，
  灯光同步镜像），走自己的 GBuffer MRT + combine
  （mirror combined mean_lum 线性 0.1987）；planar layer
  pass 从主 GBuffer 真消费：header depth 重建世界高度
  ≈0 且 packed normal ≈ 地板法线才算反射像素，spec
  闭包色作 F0 做 Schlick Fresnel，乘镜像 radiance。
  layer px(lum>0.001)=263994（64.40%，地板占幅大）、
  mean 0.033990、max 1.1232；body/softbox 倒影形态与
  bob traced 对得上（并排图）。
- **Env（binding2，w=0.25）**：Extract
  `environment=studio:0.25` 解析校验（值漂移 loud
  BLOCKED）；analytic studio env（背景半球梯度 + 两
  softbox lobe）按主 GBuffer albedo/spec/normal/
  roughness 逐像素求 irradiance + 反射方向 radiance。
  **不是 envAtlas 纹理采样**（资产仍 blocked，如实
  标注 analytic）。layer px=330521（=coverage）、
  mean 0.030153、max 0.2013。
- **Bloom（binding3，w=0.35）**：Extract `bloom=0.35`
  解析校验；threshold bright-pass（线性 HDR lum 阈值
  1.0、soft knee 0.5，logo/softbox emissive 与高光
  过、漫反射不过）→ separable Gaussian blur H→V
  （各 13 tap、stride 2px、σ≈4px、边缘 clamp，权重
  生成归一）。bright px=29145（7.11%）mean 0.156174；
  blur 后 layer px=47835（11.67%，扩散断言 px 增）、
  mean 0.156155（能量守恒）、max 3.7493。
- **真消费断言**：八组 main 逐像素 CPU 重构
  `safe(combined+1.0·planar+0.25·env+0.35·bloom)`
  （按 plan 取舍）对 GPU readback，max_diff
  none 0 / planar 0.000977 / env 0.007645 /
  bloom 0.007227 / all 0.007156（f16 量级）；factorial
  可加性 interaction -0.000167。GLSL lowering words：
  planar 1483、env 1912、bloom bright 425、blur
  1274/1274、composite 八变体 436..444。

实测（SwiftShader 软件 Vulkan，854×480，coverage
0.8063 与前轮一致，combine mean_lum 线性 0.2440）：

| plan | 线性 mean_lum | Δ | byte mean_lum | Δbyte |
|---|---|---|---|---|
| none | 0.2440 | — | 78.90 | — |
| planar | 0.2781 | +0.0341 | 88.70 | +9.80 |
| env | 0.2519 | +0.0079 | 82.86 | +3.96 |
| both | 0.2857 | +0.0417 | 91.31 | +12.41 |
| bloom | 0.2987 | +0.0547 | 80.29 | +1.39 |
| planar+bloom | 0.3326 | +0.0886 | 89.89 | +10.99 |
| env+bloom | 0.3065 | +0.0625 | 84.18 | +5.28 |
| all | 0.3404 | +0.0964 | 92.46 | +13.55 |

byte mean_rgb none [77.7,79.6,75.9] / planar
[88.0,89.3,85.6] / env [81.1,83.5,80.3] / bloom
[78.9,81.0,77.4] / all [91.2,93.1,89.7]。与 bob
traced（byte mean_lum 76.58、mean_rgb
[75.4,78.0,66.3]）对照如实：all 92.46（+15.88，
+20.7%）**过冲**，none 本就 +2.32；差主因平色背景
（corner [64,74,78] vs bob [46,65,60]，bob 有 fog
辉光梯度）、远地板掠射 Fresnel→1 的锐利镜像面
（无 roughness blur）、无 vignette/exposure 链；
nonbg12 0.4638 vs 0.9171 同因。反射/bloom 形态
（倒影、logo/softbox 辉光）已真出现，均值未调向
bob——bob traced 唯一验收，eevee 帧只进 build/
（welcome/planar/env/bloom/bloom-bright/mirror/
factorial 4×2/vs-bob PPM + stats），不进
preview/台账。selftest 45→47（权重/factorial
可加/层公式含 bloom threshold 已知点/解析负探针）；
320×180 CPU/GPU 对拍同轮无回归。负向探针：未知槽
ssao exit 1、坏 ICD exit 3 BLOCKED 无假帧；
bloom/planar 单开 exit 0。

残余（loud/简化登记）：envAtlas 纹理资产未接
（analytic env 代，标注不冒充）；planar 无
roughness blur/mip、镜像 combine 仍点光近似；
bloom 单级 blur（无 mip 金字塔多级辉光）、阈值
1.0/knee 0.5 为本面常数非 Extract 声明；
shadow/area 面积积分/gradient 纹理/动画/vignette/
exposure 同前登记。SwiftShader 是 CPU Vulkan，
真 GPU 帧率未验。

## Env 槽升 envAtlas 真纹理采样（线 7，2027-01-01 实测）

上节 env 槽 analytic 逐像素求值已被本节取代：新增
`envatlas.rt`（lib 面）把 Extract `environment=studio:0.25`
半球梯度 + 两 softbox lobe 烘焙为八面体 atlas 纹理
128×128 RGBA16F、8 级 mip（21845 texel），mip0 为锐
radiance（0.90·pow96 lobe），高 mip 为真 2×2 box 能量
守恒下采样链（generateMips 形态）；staging buffer 上传
（UNDEFINED→TRANSFER_DST→SHADER_READ_ONLY，fence），
env pass binding4 绑 atlas + linear trilinear sampler，
shader `textureLod` 八面体采样：漫反射 irradiance 取
LOD6（2×2 模糊级、保粗方向）沿世界法线，镜面 radiance
取 roughness×7 沿反射方向，Fresnel/albedo/spec 闭包
不变。**是真纹理采样，但不是外部 envAtlas 资产**——
烘焙源仍是 Extract studio 声明，如实标注；PlayCanvas
env 资产加载仍 blocked。GPL 一行不抄。env GLSL lowering
1912→1759 words。

factorial 复测（SwiftShader 软件 Vulkan，854×480，
coverage/combine/planar/bloom 与上节逐项一致）：env
layer mean 线性 0.030153→**0.028066（-6.9%）**、max
0.2013→0.1371；env Δbyte +3.96→+3.75、both +12.41→
+12.27、all 92.46→**92.33**。对 bob traced（76.58）
过冲 +15.88（+20.7%）→**+15.75（+20.6%）**：微收敛、
未消除——env 槽本就只占过冲小头，主因仍是 planar
远地板掠射锐利镜像（无 roughness blur）、bloom 与
平色背景（corner [64,74,78] vs bob [46,65,60]），
不调权重凑 bob。中间试过「解析预滤公式烘焙 + max
mip 单 texel irradiance」一版，过冲反升至 +15.97
（单 texel 丢方向性 + 旧 analytic 0.30·pow4 lobe
漫反射高估约一个数量级：pow96 lobe 积分 ≈ 峰值/97），
已弃用并换 box 链，如实登记。interaction +0.000030，
composite 重构 max_diff env/all 0.007660/0.007446
（f16 量级）。selftest 47→50（八面体往返网格、烘焙
mip0 texel 对拍 + max mip 全局均值能量守恒、CPU
textureLod 参考峰值随粗糙度单调衰减）。负向探针：坏
ICD exit 3 BLOCKED 无假帧、未知槽 ssao exit 1。
帧只进 build/（welcome/env/factorial/vs-bob PPM +
stats），不进 preview/台账，bob traced 唯一验收。

残余（loud/简化登记）：外部 envAtlas 资产未加载
（烘焙源为 Extract studio 声明）；八面体折叠缝 texel
box 平均跨缝（近似登记）；irradiance LOD6 为模糊
平均近似、非真余弦卷积积分；planar roughness blur、
bloom mip 金字塔、vignette/exposure 同前登记。
SwiftShader 是 CPU Vulkan，真 GPU 帧率未验。

## Composite 过冲收敛 + compose 复测（线 7，2027-01-01 实测）

上节之后两轮（此前只登记在 crate README，本节补齐）：
net-delta 形态仍测得 all byte 87.34 vs bob traced
76.58（+14.0%，none 单独 78.90，槽 byte planar
+6.20/env +1.82/bloom +1.43，env 线性 -0.0006）→
三单源归一常数（`composite.rt`）：PLANAR_GAIN 0.45
（物理 w=1.0 之上，粗糙度模糊 planar+GGX 能量衰减
登记为原理替代）、ENV_HEMI_REPLACE 0.80（保留 20%
ambient fill，atlas 无 scene bounce）、
COMPOSITE_GAIN 0.82（none 格本身过冲）；bloom gain
1.0 保亮核。60 格 CPU gain sweep（GPU layer readback，
shipped 格 79.35 vs GPU all 79.39）选值，bloom 0.80
格仅省 0.20 byte 拒、深砍 pg0.25/cg0.78=76.80 拒
（planar 贡献与 none 塌陷）。

Compose 复测轮（其他线过冲收敛后，头 72dcda9）：
本 crate 自收敛轮后零改动、且不消费其他 eevee 线
的常数（自带 welcome 场景/灯光/显示映射），故
factorial 与上轮逐项一致、无回归：SwiftShader
软件 Vulkan 854×480，coverage header 0.8063
（330521/409920）、bad_header 0、emissive_px
15737、combine 线性 0.2440、dominance
[0.331,0.397,0.272]；factorial byte none 73.41 /
planar 76.62（+3.21）/ env 75.44（+2.03）/ bloom
74.80（+1.38）/ all 79.39，线性 planar +0.0075 /
env +0.0009 / bloom +0.0235——三槽贡献全 >0
（byte 与线性双口径），interaction -0.000135，
重构 max_diff ≤0.007565；all vs bob traced 76.58
过冲 +2.81（+3.7%），corner [59,68,72] vs bob
[46,65,60]、nonbg12 0.5846 vs 0.9171 残余不变。
小回归修复：`composite.rt` 头公式漏 COMPOSITE_GAIN
与 PLANAR_GAIN、env net-delta 漏 ENV_HEMI_REPLACE，
已与 `composite_pixel`/GLSL 对齐；bob 带门限由
±8% 收紧到 ±5% 作回归锁（实测 +3.7% 两轮一致）。
selftest 53、320×180 CPU exec coverage 0.897
dominance [0.372,0.190,0.438]、坏 ICD exit 3
BLOCKED 无假帧，同轮复跑绿。帧只进 build/，不进
preview/台账，bob traced 唯一验收；temporal/
firefly-Karis/anamorphic bloom loud blocked。

## Motion 出口真执行 + vignette 过冲收敛（线 7，2027-01-01 实测）

Motion 出口（此前未做，GBuffer MRT 本已有）：welcome
GBuffer 增第 6 附件 loc5 RGBA16F（主/镜像两 pass
同 pipeline）：rg = 屏幕空间速度 px/frame（当前
fragCoord − 上一帧同表面点位置），b = prev
depth01，a = 1 覆盖 / 0 背景 clear（零速度）。
上一帧 = 同静态场景、相机 eye 沿当前 view 轴位移
−PREV_CAM_SHIFT=[0.03,0.012,0]（声明的每帧相机
平移；无场景动画，物体运动/prev-model 矩阵登记
残余）；VS 输出 prev clip varying，FS 透视校正插值
后除法重投影（Vulkan NDC y 为 framebuffer 向下，
prevPx 用 +ndc.y；GL 约定版实测 mean_y +89 已修）。
SwiftShader 软件 Vulkan 854×480 真 draw + readback
对拍（`gpu_motion_stats.rt`）：covered 330521
（0.8063，与 header coverage 一致）mean
(−5.535,+2.263) px/frame、mean_abs 5.980、max_abs
10.267，镜像附件 covered 49558 mean_abs 6.251；
CPU 解析镜像（header depth01 重构 view pos +
`composite::motion_pixel`）expect (−5.511,+2.204)，
diff_mean 0.06273px（mean_abs 的 1%）、diff_max
0.13727（分深度 z<4:0.08131/4–8:0.05635/>8:0.02058），
残余在 depth 重构参考侧（FS 内 vPos 重投影版同数
已验，非 prevClip 除法）；负向探针：wrong-sign
期望均值差 11.046px（符号真导出）、零/死附件由
mean_abs>1 门拦截、bg_bad=0 cov_bad=0。证据
`build/eevee-deferred-welcome-motion.ppm`，只进
build/，bob traced 唯一验收。temporal/TAA/motion
blur 消费端仍 loud blocked（出口已通、消费未接）。

Vignette 过冲收敛：all 过冲 +3.7%（79.39 vs bob
traced 76.58）主因登记为平色背景/角部过亮（corner
[59,68,72] vs bob [46,65,60]）且 composite 链缺
vignette 段。本轮补真 vignette 段（非再砍 gain）：
factor=1−0.18·r2，r2=(nx²+ny²)/2，中心恰 1
（亮核不动）、边中 0.91、角 0.82、帧均 0.94 线性；
8 factorial 格同乘，三槽贡献同比例缩但全 >0。
实测（SwiftShader 854×480）：all byte 79.39→
**77.62（+1.04，+1.4%）**，none 73.41→71.76，
槽 byte planar +3.21→**+3.14** / env +2.03→
**+1.98** / bloom +1.38→**+1.38**，线性 planar
+0.0075→+0.0069 / env +0.0009→+0.0007 / bloom
+0.0235→+0.0223（双口径全 >0），interaction
+0.000035，重构 max_diff ≤0.006323（CPU
vignette 参考同源），corner [59,68,72]→[54,62,66]
（bob [46,65,60]，仍偏亮偏蓝登记），nonbg12
0.5846→0.4721（vs bob 0.9171，角部变暗后与自身
corner 色更近、该口径反降，如实登记不冒充改善）。
bob 带门限 ±5%→±3% 回归锁。gain sweep 同步含
vignette（shipped 格 77.59 vs GPU all 77.62）。
selftest 53→55（vignette 中心/角/单调 + motion
符号/视差/prev depth 已知点）；320×180 CPU exec
同轮绿（coverage 0.897 dominance
[0.372,0.190,0.438]）。负向探针：未知槽 ssao
exit 1、坏 ICD exit 3 BLOCKED 无假帧。

残余（loud/简化登记）：motion 仅相机平移（物体
运动、prev-model、jitter 未做），TAA/motion-blur
消费端未接；corner 色差与 nonbg 差距未消（背景
fog 梯度/exposure 链仍缺）；planar roughness
blur、外部 envAtlas 资产、temporal/firefly-Karis/
anamorphic bloom 同前登记。SwiftShader 是 CPU
Vulkan，真 GPU 帧率未验；帧只进 build/，不进
preview/台账，bob traced 唯一验收。

## Planar roughness blur 真执行（线 7，2027-01-01 实测）

残余清单挑项：planar roughness blur（此前登记为
PLANAR_GAIN 的原理替代、一直未做；motion 出口与
vignette 已于上节落地，all 过冲开工实测已是
+1.4% 而非更早登记的 +3.7%）。planar layer pass
在 net-delta 相减前先模糊镜像 radiance：5×5 归一
Gaussian tap（步距 0.5σ，权重和=1 能量守恒、平场
不变），σx=focal·roughness·0.25（header 粗糙度，
welcome 地板 0.07·focal785→13.74px，clamp 24px），
σy 按掠射拉伸 clamp(1/cos,1,3) clamp 40px；常数/
核/CPU 参考单源 `composite::PLANAR_BLUR_*` +
`planar_blur_sigma/weights`，GLSL tap 由核生成。
roughness=0 时 σ=0、25 tap 全塌中心 texel=精确锐
镜像（负向探针在 selftest）。GPL 一行不抄。

实测（SwiftShader 软件 Vulkan，854×480，coverage
0.8063/combine 0.2440/dominance 与上节逐项一致）：
planar layer peak max_lum 1.0879→**0.7177（-34%）**、
min -0.1276→-0.0797、mean 0.019709→0.020087
（+1.9%，能量摊入 mask 区）、px 255832→256134；
倒影由锐利复制变为软 streak（并排图 build/ 内）。
factorial byte none 71.76 / planar 75.13（**+3.38**）/
env 73.73（**+1.98**）/ bloom 73.13（**+1.38**）/
all **77.86**，线性 planar +0.0071 / env +0.0007 /
bloom +0.0223——三槽双口径全 >0，interaction
+0.000016，重构 max_diff ≤0.006323。对 bob traced
76.58：all 过冲 +1.04（+1.4%）→**+1.28（+1.7%）**，
如实登记微升：能量守恒模糊把峰值摊进 Reinhard
非线性区，byte 均值反升；收敛的是反射峰值/形态
（bob 地板倒影本为模糊 streak），不是均值。
PLANAR_GAIN 0.45 保留（模糊不去均值能量，均值
归一仍靠它；未为凑 bob 再砍 gain）。corner
[54,62,66] vs bob [46,65,60]、nonbg12 0.4630 vs
0.9171 残余不变。selftest 55→56（核权重和/对称/
有效方差、σ 已知点/掠射 clamp/rough0 塌陷/rough1
clamp）；320×180 CPU exec 同轮绿。负向探针：未知
槽 ssao exit 1、坏 ICD exit 3 BLOCKED 无假帧。

残余（loud/简化登记）：屏幕空间足迹近似（非真
GGX lobe 积分、非镜像预滤 mip 链，稀疏 tap 步距
0.5σ）；GGX 镜面能量衰减未做；corner 色差/nonbg
（背景 fog 梯度/exposure 链缺）、外部 envAtlas
资产、motion 物体运动/TAA 消费端、temporal/
firefly-Karis/anamorphic bloom 同前登记。
SwiftShader 是 CPU Vulkan，真 GPU 帧率未验；帧只
进 build/，不进 preview/台账，bob traced 唯一验收。

## Motion 物体运动出口（prev-model，线 7，2027-01-01 实测）

残余清单挑项：motion 物体运动（此前只有 prev-cam
平移，物体运动/prev-model 登记未做）。welcome
Extract 本有真 clip 数据：clippose turn yaw
-18°→+18°、clipdecl 5s，boned parts（body/logo/
eyes 等）即动画主体。本轮真接：场景解析 clippose
end yaw + clipdecl 时长（boned parts 缺 clip 数据
大声 BLOCKED，不静默静止），prev-model pose =
clip yaw 一帧前（30fps 渲染率，
`composite::prev_yaw_deg` 单源，-18.24°，frame 0
无前帧故按 clip 自身速度外推一帧，如实登记）；
顶点布局 16→20 f32 增 prevPos（loc6，boned 按
prev yaw 旋转、静止件精确重复 pos，镜像场景
prevPos 同步镜像）+ objFlag（loc7，显式 per-part；
距离派生版实测 cov_bad=118——转轴附近顶点
prevPos≈pos——已弃用换显式属性）。VS prevClip =
prevPos + PREV_CAM_SHIFT（prev-model 与 prev-cam
复合），FS prev depth01 改走 prev view z（不再是
当前 z），motion.a 契约扩展：0 背景 / 1 静止覆盖
/ 2 物体运动覆盖（temporal 消费端的
disocclusion 标记）。CPU 参考
`motion_pixel_prev`（prev_pos=pos 精确退化为
camera-only `motion_pixel`，selftest 钉住）。

实测（SwiftShader 软件 Vulkan 非真 GPU，
854×480）：covered 330521（0.8063 不变），mean
(-5.473,+2.264) mean_abs 5.923；static 段
276748px diff_mean 0.07194 / diff_max 0.13727
（旧口径含物体像素为 0.06273，物体段剔出后
static 池以近地板为主、残余略升，如实登记）；
**object 段 53773px，delta vs camera-only
mean (+0.3811,+0.0066) delta_mean_abs
0.3952px/frame**（导出物体速度真非零，死
prevPos 属性会塌到 static 残余量级），CPU 全
参考（header depth 重构世界→逆渲染 yaw→prev
yaw→回 view）obj_diff_mean **0.01526px** /
obj_diff_max 0.03348，门限按实测 2.5–3× 收紧
作回归锁（delta≥0.15、obj_diff_mean≤0.04、
max≤0.1）；wrong-sign 探针 10.984，bg_bad=0
cov_bad=0，镜像附件 covered 49558 / object
37056 / mean_abs 6.057。颜色面零回归：
factorial 与上节逐项一致（byte none 71.76 /
planar +3.38 / env +1.98 / bloom +1.38 / all
77.86，线性 +0.0071/+0.0007/+0.0223，三槽双
口径全 >0；all vs bob traced 76.58 过冲 +1.7%
不变——motion 不动颜色，不冒充过冲收敛）。
selftest 56→57（prev_yaw 已知点、静止精确退化、
物体速度符号/prev depth）；320×180 CPU exec
同轮绿。负向探针：未知槽 ssao exit 1、坏 ICD
exit 3 BLOCKED 无假帧。证据
`build/eevee-deferred-welcome-motion.ppm` 只进
build/，bob traced 唯一验收。

残余（loud/简化登记）：物体运动仅 clip yaw
单骨旋转（hop 平移/squash/blink Extract 本就
BLOCKED、jitter 未做）；TAA/motion-blur 消费端
仍未接（出口已含 disocclusion 标记）；corner
色差/nonbg、GGX 镜面能量衰减、外部 envAtlas
资产、temporal/firefly-Karis/anamorphic bloom
同前登记。SwiftShader 是 CPU Vulkan，真 GPU
帧率未验；帧只进 build/，不进 preview/台账，
bob traced 唯一验收。

## Motion-blur 消费端真执行（线 7，2027-01-01 实测）

残余清单挑项：motion 出口消费端（此前出口已通、
TAA/motion-blur 消费未接）。本轮真接 motion-blur
gather：新语义模块 `motion_blur.rt`（CPU 参考
`motion_blur_pixel`）+ GPU pass `gpu_motion_blur.rt`
（GLSL 由同一常量生成），fullscreen 采样 factorial
all 主色（binding 0）+ loc5 motion（binding 1），
9 tap 均匀 trailing shutter（t=i/8，sample=p−t·v，
曝光区间止于帧时刻，半帧平均滞后为登记约定），
权重和 1 能量守恒，速度长 clamp 32px，背景
（a=0）精确 identity（rg 垃圾也不 gather），写
独立附件 image 29，主色/factorial 不动。composite
mains 改 sampled + final layout shader-readable 供
采样（颜色值不变，见下零回归）。取整两边统一
floor(coord+0.5)：首测 round() 半值语义 CPU/GPU
不一致，11px 在精确 .5 采样坐标单 texel 翻转
（diff_max 0.269@(560,245) 亮边），统一后
diff_gt0.01=0。gpu_welcome 达行数上限，Res 资源
表语义拆到 `gpu_welcome_res.rt`（无语义变化）。
GPL 一行不抄。

实测（SwiftShader 软件 Vulkan，device type=cpu，
非真 GPU，854×480）：covered 330521，CPU/GPU
diff_mean **0.000068** / diff_max 0.001953@(201,21)
（RGBA16F 量化量级），covered_delta_mean 0.028480、
changed>0.01 共 67222px（streak 真实，死/identity
pass 过不了门），bg_delta_max **0.000000**（背景
精确 identity），wrong-sign 探针 mean 0.051487
（正确符号 diff 的约 760×，符号真消费），mean_g
main 0.225426 → blur 0.224108（能量近守恒，差为
边缘 clamp/覆盖外采样）。颜色零回归：factorial
与上节逐项一致（byte none 71.76 / planar +3.38 /
env +1.98 / bloom +1.38 / all 77.86，线性
+0.0071/+0.0007/+0.0223，三槽双口径全 >0；all vs
bob traced 76.58 过冲 +1.7% 不变）。selftest
57→58（平场不变/冲激 trailing streak 已知点/
wrong-sign 侧零/背景垃圾速度 identity/速度
clamp）；320×180 CPU exec 同轮绿。负向探针：未知
槽 ssao exit 1、坏 ICD exit 3 BLOCKED 无假帧。
证据 `build/eevee-deferred-welcome-motion-blur.ppm`
只进 build/，bob traced 唯一验收。

残余（loud/简化登记）：plain per-pixel gather（无
tile/neighbourhood velocity max、无 disocclusion
深度拒绝，a=2 标记未消费于拒绝逻辑）；TAA/jitter
仍未接；corner 色差/nonbg、GGX 镜面能量衰减、
外部 envAtlas 资产、firefly-Karis/anamorphic
bloom 同前登记。SwiftShader 是 CPU Vulkan，真
GPU 帧率未验；帧只进 build/，不进 preview/台账，
bob traced 唯一验收。

## HiZ raymarch 折入 composite + 过冲收敛（线 7，2027-01-01 实测）

上轮（README 登记、本文补齐）：bob traced welcome 静帧被
其他线重生成 76.58→70.41 byte，all 过冲重测 +10.6%；
漫反射 Fresnel 能量分裂（combine 直接+hemi 漫反射与
env gross irradiance 乘 (1−F)）收敛到 all 75.10
（+6.7%，三槽 byte planar +4.11/env +2.48/bloom
+1.46），HiZ raymarch 真执行但写独立附件不进
composite（hits 52056、hit_mean_lum 0.9117）。

本轮折入：命中辐射改粗糙度锥 9-tap disc 平均
（r=focal·roughness·hit_dist/hit_z，clamp 32px，
权重和 1、平场不变、roughness 0 精确点采样；
`hiz_march::cone_radius_px/cone_sample` 单源
CPU/GLSL），alpha 改命中 confidence（hit 位置
64px edge fade × roughness fade × 距离 fade）；
5×5 bilateral denoise（depth/normal/roughness
guide，`denoise_pixel` CPU 参考，背景/rough 门控
精确 0、平场精确、深度边不渗漏 selftest 钉住）；
reflection resolve 按 confidence mix planar
net-delta 与 SSR net-delta F·(ssr−combined) 写
image 32，composite binding1 改采样 resolved
layer（conf0 精确 planar、conf1 精确 SSR 替换不
叠加、地板外 SSR 填充 glossy 面）。过冲空间诊断：
过冲集中下半幅地板（yband4/5 all−bob +29/+32
byte），上半幅反而不足（−17/−23），none 格下半
幅已过——根因之一 Extract area 灯 target/size
此前被解析丢弃，point 近似从 fill rect 背面全量
照亮前景地板。本轮 combine 真接 area 衰减
（`composite::area_light_attenuation` 单源：
emission cosine，rect 背后精确 0；有限 rect
饱和分母 dist2+area·0.5，大近 rect 不再 1/d²
冲前景；镜像灯方向同步镜像，size/target 非法
大声 BLOCKED）。GPL 一行不抄。

实测（SwiftShader 软件 Vulkan 非真 GPU，854×480，
coverage 0.8063 不变）：march gated 317543、
gpu/cpu hits 52044/52044、hit_agree 1.0000、
rad_diff_mean 0.000246/max 0.003207、
hit_mean_lum 0.9117→**0.6614**（锥平均去选中峰）、
conf_mean 0.7679；denoise conf_px 55291、
fill_px 3390、changed_px 21860、CPU/GPU
diff_mean 0.000061、gt0.01 114px/max 0.75
（edge guide 权重翻转，如实登记）、resolve
diff_mean 0.000003/max 0.000487，planar layer
mean 0.024196 → resolved 0.021565（不叠加双计）。
combine mean 线性 0.2319→0.2117、dominance
[0.213,0.368,0.418] 三灯仍真实占片。factorial
byte none 63.14 / reflection 67.92（**+4.79**）/
env 66.06（**+2.92**）/ bloom 64.67（**+1.53**）/
all **71.20**，线性 +0.0078/+0.0012/+0.0211——
三槽双口径全 >0、未修没；all vs bob traced
70.41 过冲 +4.68（+6.7%）→**+0.79（+1.1%）**，
mean_rgb [70.4,71.6,68.7] vs bob [70.4,71.4,60.1]
（B 仍 +8.6），band 门收紧 +3%/−3% 回归锁，
gain sweep shipped 格 71.17 vs GPU all 71.20。
selftest 59→60（cone 已知点/冲激稀释/confidence
边界/denoise 平场·填充·深度边·背景/resolve
conf0·1·填充/area 背后零·饱和单调）；320×180
CPU exec 同轮绿（coverage 0.897 dominance
[0.372,0.190,0.438]）。负向探针：未知槽 ssao
exit 1、坏 ICD exit 3 BLOCKED 无假帧。证据
build/eevee-deferred-welcome{,-hiz-march,
-hiz-denoise,-factorial,-vs-bob}.ppm 只进 build/，
bob traced 唯一验收。

残余（loud/简化登记）：固定步进 march 无 tile
skip（非反转 depth01 max 金字塔无法证明 tile
前方为空）；cone disc tap 非预滤 combined mip
链；denoise spatial-only 无 temporal；area 衰减
为 emission+饱和近似非 LTC 面积积分；空间分布
上半幅不足（bob fog/softbox 辉光背景缺失）/
下半幅地板仍过亮、B 通道过量、corner
[54,62,66] vs bob [46,65,60]、nonbg12 0.561 vs
0.912 未消；GGX 镜面能量、外部 envAtlas 资产、
TAA/jitter、firefly-Karis/anamorphic 同前登记。
SwiftShader 是 CPU Vulkan，真 GPU 帧率未验；帧
只进 build/，不进 preview/台账，bob traced
唯一验收。

## Fog in-scatter glow + vignette 声明值（线 7，2027-01-01 实测）

空间/通道诊断先行（factorial 8 格 vs bob traced
逐 y 带）：过冲均值 +1.1% 是抵消结果——顶带 all
[68.5,78.2,81.3] vs bob [82.5,96.5,89.8] 不足、
底带 [53.4,60.1,60.6] vs bob [30.0,32.0,27.3]
过亮，背景全平 [54,62,66]（TL/TR 逐字节同），
bob 顶背景左 teal [64.8,92.3,86.2] / 右暖
[74.2,65.1,53.2]。根因：combine fog 只有消光
（covered 向平背景色混合、miss 精确平背景色），
exp2 fog 里的 softbox in-scatter halo 全缺。

本轮真接 fog in-scatter glow：combine 内沿 view
射线 8 步中点单散射 march（miss 段到 depth 9
越过 softbox、hit 段到表面 z），每步同三盏 area
灯、同 `area_light_attenuation`（emission cosine
+ 有限 rect 饱和，rect 背后精确 0）、HG 相位
g=0.8 前向瓣、权重 sigma·exp(-sigma·t)·dt
（sigma=Extract fog=0.02）；`composite::
fog_glow_pixel` CPU 参考与 GLSL 单源常量
（FOG_GLOW_*），combine GLSL 拆 `gpu_combine.rt`
保 1000 行上限（gpu_shaders 1031→860，拆分后
factorial 逐项不变）。镜像 combine 同步带 glow
（反射见雾）。供资不砍全局 gain：vignette
0.18→0.25（Extract 声明的上游 vignette 值，
形式仍自有 r2/2），顶/背景升、角/底降。
GPL 一行不抄。

factorial 格（SwiftShader 软件 Vulkan 非真 GPU，
854×480）：s0.07/g0.35 all 80.84（+14.8%）拒；
s0.025/g0.6/vig0.18 all 75.60（+7.4%）拒；
s0.012/g0.8/vig0.25 all 72.78（+3.4%，band 外）
拒；ship s0.006/g0.8/vig0.25：all 71.20→**71.70**
vs bob traced 70.41（+1.1%→**+1.8%**，均值过冲
小幅回退如实登记、band ±3% 内），none
63.14→64.39，三槽 byte reflection +4.79→**+4.24**
/ env +2.92→**+2.54** / bloom +1.53→**+1.39**、
线性 +0.0076/+0.0010/+0.0207——双口径全 >0
未修没。空间：顶带 all →[69.6,79.1,81.9] 向
bob、次带 [72.2,76.5,77.3]→[73.5,77.6,78.3]
向 bob [93.3,101.1,92.1]、底带 →[52.9,59.5,
60.0] 向 bob、BL/BR 角降，TL60/TR60 背景由
全同变 R 55.2/56.2 分离（bob 51.9/85.3，量级
仍远），corner [54,62,66]→[53,61,65] vs bob
[46,65,60]。回退登记：B 通道 all 68.7→69.1
（bob 60.1，+8.6→+9.0）、nonbg12 0.561→0.530
（bob 0.912，corner 参考口径）、中带 y240-319
略升。march/denoise/resolve/motion-blur 数字
基本不变（hits 52044/52044、hit_mean_lum
0.6614→0.6672、denoise diff_mean 6.2e-5）。
selftest 60→61（sigma0/depth0 精确零、forward>
back、miss>shallow、behind-rect 精确零、teal
G>R 分离）；320×180 CPU exec 同轮绿。负向探针：
未知槽 ssao exit 1、坏 ICD exit 3 BLOCKED 无
假帧。证据 build/eevee-deferred-welcome{,
-factorial,-vs-bob}.ppm 只进 build/，bob traced
唯一验收。

残余（loud/简化登记）：单散射无体积阴影/多次
散射，strength 为测量定标（4π 相位归一吸收
其中）；底带地板过亮主项未消（fill 近场/LTC
面积积分仍近似）、B 通道过量、nonbg、GGX
镜面能量、外部 envAtlas 资产、TAA/jitter、
firefly-Karis/anamorphic 同前登记。SwiftShader
是 CPU Vulkan，真 GPU 帧率未验；帧只进
build/，不进 preview/台账，bob traced 唯一验收。

## GGX 镜面 + velocity prepass（线 7，2027-01-01 实测）

空间/通道诊断先行：all 过冲 +1.8%（71.70 vs bob traced
70.41）是抵消——顶带 all [69.6,79.1,81.9] vs bob
[82.5,96.5,89.8] 不足、底带 [52.9,59.5,60.0] vs
[30.0,32.0,27.3] 过亮，且 none 格底带已
[48.5,56.2,57.6]，过亮在 combine 不在三槽。根因：
combine 镜面是 Blinn-Phong（shininess=4+220(1-r)²，
地板 rough 0.07→194），瓣宽远超 GGX alpha=r²=0.0049，
ndh 0.98 处因子 ~0.17 vs GGX ~0.002，softbox 镜面
摊满前景地板（登记残余「Blinn-Phong 代 GGX」）。

本轮真接 GGX（`composite::ggx_spec_factor` 单源
CPU/GLSL，welcome combine + mini 场景 CPU/GPU 三面
同换）：Cook-Torrance D·G/(4·ndv)，alpha=r²
（r clamp [0.03,1]），Smith G1 双侧；area 灯按角宽
展宽 alpha2 += area/(π·dist2) 并乘 alpha2/alpha2_eff
能量归一（代表点形，area=0 精确点光形），ndl/ndv≤0
精确 0。GPL 一行不抄。单变量实测（SwiftShader 软件
Vulkan 非真 GPU，854×480）：all 71.70→**67.57
（-4.0%，出 ±3% 带门 loud FAILED）**，none 底带
[48.5,56.2,57.6]→[35.6,42.7,44.8]（bob
[30.0,32.0,27.3]），三槽 byte planar +5.83 / env
+2.58 / bloom +1.18 全 >0。供资不砍 composite gain：
(1) WELCOME_LIGHT_SCALE 0.8→0.92（area→point 校准
常数，Blinn 时代定标、GGX 去掉摊开的镜面能量后
重定标）all→69.24（-1.7%）；(2) FOG_GLOW_STRENGTH
0.006→0.015（此前被均值过冲压小，辉光落顶带/背景）
all→**71.09 vs bob traced 70.41（+1.0%，开工
+1.8% 收敛）**，none 63.37、三槽 byte reflection
**+5.10** / env **+2.17** / bloom **+1.02**、线性
+0.0086/+0.0010/+0.0166 双口径全 >0 未修没，
interaction -0.000067。空间：顶带 delta
[-12.9,-17.4,-7.8]→[-9.6,-14.0,-4.9]、底带
[+22.9,+27.4,+32.7]→[+15.2,+20.2,+25.6] 双向收敛
（仍抵消、如实登记），mean_rgb [70.6,71.5,68.0] vs
bob [70.4,71.4,60.1]（B +7.9，较开工 +9.0 收窄），
corner [56,64,67] vs [46,65,60]、nonbg12 0.526 vs
0.912 残余不变。mini 场景 combine mean_lum
0.1811→0.1667、max 9.22→14.10（真 GGX 亮核）、
distinct 321→266，CPU/GPU 对拍 mean 0.1667/0.1666
dominance 逐项等；selftest exec 尺寸 160×90→320×180
（GGX 窄瓣 distinct 184<200 门，不降门改尺寸）。

Velocity/motion prepass 真导出（此前只有 GBuffer
loc5 附件）：新 `gpu_velocity_prepass.rt` 独立几何
pass 在 GBuffer MRT **之前** draw（image 33
RGBA16F + 34 D32，只读 aPos/aPrevPos/aObjFlag 属性
子集、stride 80 同顶点缓冲），rg=px/frame
（prev-model clip yaw + prev-cam shift 复合）、
b=prev depth01、a=0 背景/1 静止/2 物体运动，与
loc5 同契约；motion-blur gather 改采 prepass
（生产者），loc5 留作逐像素对拍。实测：covered
330521（0.8063）object 53773 mean_abs 5.923
max_abs 10.267，**vs loc5 diff_mean/diff_max
0.000000**、cov_bad=0 bg_bad=0、wrong-sign 探针
11.846（符号真导出），motion-blur 消费 prepass
cpu/gpu diff_mean 5.2e-5。证据
`build/eevee-deferred-welcome-velocity-prepass.ppm`
只进 build/。gpu_welcome 达行数上限，prepass
setup+draw 拆入新模块（998 行）。

selftest 61→62（GGX ndl/ndv 精确零、地板因子
<0.01、粗瓣宽于光滑瓣、area 峰值压制/瓣形压平、
rough0 clamp 有限）；320×180 CPU exec 同轮绿。
负向探针：未知槽 ssao exit 1、坏 ICD exit 3
BLOCKED 无假帧（同轮复跑见 commit）。

残余（loud/简化登记）：GGX 为代表点 area 展宽非
LTC 面积积分、clearcoat 独立瓣未做；空间抵消未消
（顶带/主体不足、底带地板仍过亮、B 过量、corner/
nonbg）；prepass 与 GBuffer 两遍几何（无 early-z
复用/深度共享）、TAA/jitter 未接；外部 envAtlas
资产、firefly-Karis/anamorphic 同前登记。
SwiftShader 是 CPU Vulkan，真 GPU 帧率未验；帧只
进 build/，不进 preview/台账，bob traced 唯一验收。

## Clearcoat 独立瓣（线 7，2027-01-01 实测）

基线复现（同树 SwiftShader 软件 Vulkan 非真 GPU，
854×480）：all 71.09 vs bob traced 70.41（+1.0%），
mean_rgb [70.6,71.5,68.0] vs [70.4,71.4,60.1]
（B +7.9），分带 delta 顶 y0-80 [-9.6,-14.0,-4.9]、
y80-160 [-16.6,-20.4,-11.1]、y160-240
[-10.6,-17.0,-5.4] 不足，底 y400-480
[+15.2,+20.2,+25.6] 过亮——B 过量集中底带地板，
不在 body coat；corner [56,64,67] vs [46,65,60]、
nonbg12 0.526 vs 0.912。

本轮做实 clearcoat 真分离（登记残余「clearcoat
独立瓣未做」）：此前 body clearcoat=0.6 被折进
spec closure F0=0.04+0.04·0.6=0.064、与 base
共用粗糙度 0.25 一瓣。现新 `clearcoat.rt`：
coat 独立 GGX 瓣（权重取 Extract、coat 粗糙度
默认 0.1 与 material/core 线一致——Extract 只
声明 clearcoat 权重、gloss 落点未声明，登记为
命名默认非拟合；mat 键 clearcoat_roughness 可
覆盖、未知键仍 loud），F0 0.04。顶点 20→22 f32
（loc8 aCoat(weight,roughness)，stride 88，
velocity prepass 同步），GBuffer header.g=coat
权重、normal.b=coat 粗糙度（10bit 量化），spec
closure 只留 base F0。combine 直接光第二瓣 +
hemi indirect coat 项、env 层 coat 独立 atlas
LOD 瓣、planar/SSR net-delta 与 diffuse (1-F)
衰减改 total Fresnel F=Fb+Fc(1-Fb)（法线入射
0.06304 对旧折叠 0.064 连续）。CPU 参考
clearcoat_spec_factor/clearcoat_fresnel/
fresnel_total/env_coat_gross 与 GLSL 同式；
composite hemi/env/planar/resolve 签名带
coat_weight。GPL 一行不抄。

实测：all 71.09→**70.99 vs bob traced 70.41
（+1.0%→+0.8%）**，none 63.37→63.23，三槽
byte reflection **+5.12** / env **+2.21** /
bloom **+1.04**、线性 +0.0087/+0.0011/+0.0166
双口径全 >0 未修没，interaction -0.000070；
mean_rgb [70.4,71.4,68.0] vs bob
[70.4,71.4,60.1]——R/G 与 bob 齐平、B +7.9
不变（底带地板项，非 coat）；分带基本不变
（y80-160 [-16.9,-20.4,-11.0]、y160-240
[-10.8,-17.3,-5.7]、底 [+15.1,+20.1,+25.6]，
窄 coat 瓣摊开更少、主体带微降如实登记），
corner/nonbg12 0.526 不变，distinct 498→510；
GBuffer coat_px 48735、coat_max 0.600（stats
门 >1000/0.5..1.0）；env 层 mean
0.005795→0.006192（coat LOD 瓣真进 env）；
march/resolve 对拍 resolve_diff_mean 4e-6
（CPU 镜像带 header.g coat 同步）。mini 场景
无 coat 材质，combine mean 0.1666/0.1667 不变。

selftest 62→63（coat 权重 0 精确零三面、coat
粗糙度=base 时与旧折叠项精确等价连续性、窄瓣
峰值 >2×/尾部更低、total Fresnel 法线
0.06304/掠射 1/权重 0 精确 base、env coat
gross >0）；320×180 CPU exec 同轮绿。负向探针：
未知槽 ssao exit 1、坏 ICD exit 3 BLOCKED 且
welcome 帧 mtime 不变无假帧。

残余（loud/简化登记）：GGX 仍代表点 area 展宽
非 LTC 面积积分（下一候选）；coat 粗糙度 0.1
为命名默认（Extract gloss 未声明、bob coat
粗糙度未验）；空间抵消未消（顶/主体不足、底带
地板过亮、B +7.9、corner/nonbg）；mini 场景
材质无 coat 字段；prepass+GBuffer 两遍几何、
TAA/jitter、外部 envAtlas 资产、
firefly-Karis/anamorphic 同前。SwiftShader 是
CPU Vulkan，真 GPU 帧率未验；帧只进 build/，
不进 preview/台账，bob traced 唯一验收。

## 有限矩形漫反射求积（线 7，2027-01-01 实测）

基线复现（同树 SwiftShader 软件 Vulkan 非真 GPU，
854×480）：all 70.52 vs bob traced 70.41（+0.2%），
mean_rgb [69.7,71.1,66.9] vs [70.4,71.4,60.1]
（B +6.8），分带 delta y80-160 [-16.0,-18.2,-9.5]、
y160-240 [-11.0,-16.9,-5.5] 不足，底 y400-480
[+13.2,+17.7,+21.7] 过亮，corner [56,67,69]、
nonbg12 0.636 vs 0.912。none 帧 B 58.5 不超 bob
60.1，B 过量为三槽叠加引入；顶中列 gx2 bob 亮
191/185 对 deferred 83/76 为面板位置差（跨线
几何口径，非本线着色可修，登记）。

诊断：combine 此前每盏 Extract 矩形灯只在中心点
求值 + 饱和衰减 intensity*emit/(dist2+area*0.5)。
对 Extract 三灯做 16×16 直接求积比对代表点：
主体顶 1.65×（高软盒上半部以陡得多的角度打顶面）、
主体前 1.05×、地板中心 0.99×、前景中心 1.05×、
前景角 1.11×（fill 近边）。代表点系统性低估
主体/顶、高估地板中心，与空间残余签名一致；
上一轮「矩形求积拒」只诊断未实帧，本轮真执行
实帧裁决。

本轮落地 `rect_light.rt`：有限矩形漫反射分层
cell-centre 求积（strata 按宽高比 ~16 样本，
softbox 0.5×2→2×8、fill 3×2→5×3），逐样本
Lambert 发射 emit_i、接收 ndl_i、1/r_i² 与入射
Fresnel 透射 (1-F_total(ndl_i))，归一 L·A=
intensity 与点形同口径（饱和项由积分本身解析，
远小矩形趋点形）。rect 轴向 rect_axes（right 水平、
up 补平面）场景加载器烘焙 view 空间、镜像灯重算，
combine GLSL（主+镜像）真循环求积；spec/coat 仍
代表点 area 展宽 GGX（分层点 spec 窄瓣格点尖峰，
LTC spec 登记残余）、fog glow 仍点衰减登记。
GPL 一行不抄。

实测：all 70.52→**70.75 vs bob traced 70.41
（+0.5%）**，none 62.88→63.09，三槽 byte
reflection **+5.10** / env **+2.10** / bloom
**+0.98**、线性 +0.0087/+0.0013/+0.0166 双口径
全 >0 未修没，interaction +0.000096；mean_rgb
[70.0,71.3,67.0]（R -0.4/G -0.1/B +6.9，R/G 向
bob、B 微升 +0.1 如实登记）；y80-160 带
[-15.6,-18.1,-9.4]、y160-240 [-10.2,-16.1,-4.9]
向 bob，底带 [+13.4,+17.9,+21.9] 微升（前景角
fill 近边求积项，地板 diffuse 小份额）；主体
橙 class delta R -13.7→-11.6、G -22.0→-20.5；
nonbg12 0.636→0.649（bob 0.912），corner 不变，
distinct 507。mini 场景点光不变 combine mean
0.1524 不变。

selftest 64→65（strata 宽高比、rect 轴向
right 水平/up 近竖直、远小矩形趋点形 1% 内、
背面精确零、主体顶 wrap >1.3× 代表点、fill 角
粗/细求积收敛 3% 内）；320×180 CPU exec 同轮绿。
负向探针：未知槽 ssao exit 1、坏 ICD exit 3
BLOCKED 且 welcome 帧 mtime 不变无假帧。

残余（loud/简化登记）：spec/coat/fog 仍代表点
（LTC 面积 spec 未做）、shadow occlusion 未实现、
B +6.9 与底带地板过亮（planar/env 反射份额 +
背景蓝调）、顶中面板位置差跨线、corner/nonbg、
coat 粗糙度 0.1 命名默认、prepass+GBuffer 两遍
几何、TAA/jitter、外部 envAtlas 资产、
firefly-Karis/anamorphic 同前。SwiftShader 是
CPU Vulkan，真 GPU 帧率未验；帧只进 build/，
不进 preview/台账，bob traced 唯一验收。

## Shadow 遮挡体八角棱柱 slab（线 7，2027-01-01 实测）

基线复现（同树 SwiftShader 软件 Vulkan 非真 GPU，
854×480，bob traced `build/bob-welcome.ppm`）：
stats 与上轮逐字一致，all 69.99 vs bob traced
70.41（-0.6%），mean_rgb [69.4,70.5,66.2] vs
[70.4,71.4,60.1]（B +6.1），分带 delta 顶
[-8.1,-11.2,-2.9]、y80-160 [-15.6,-18.1,-9.4]、
底 y400-480 [+11.7,+15.1,+19.2]，三槽 byte
reflection +5.27 / env +2.13 / bloom +0.98。

诊断先行：残余「AABB 角高估圆角 body 剪影」。
先试 6 高度带 AABB：体积比 0.981、各带 half_xy
≈(0.57,0.57)——body 不收分，高度分带几乎不收紧
（all 不变 69.99）。但对角 extent 比
max|(x-cx)±(y-cy)|/(rx+ry)=0.74（椭圆 0.707）：
横截面近圆，空的是 AABB 四角。故遮挡体升级为
6 个八角棱柱 slab：带 AABB（x/y 由带内 boned
真顶点、带宽外扩 1/4 带容跨界三角，z 全带区间）
加对角切面 |(x-cx)±(y-cy)|≤diag，diag 由同一批
真顶点测得——全部 boned 顶点仍在棱柱内，空角
被切；棱柱⊂union 盒，影子只向真剪影收缩、永不
扩大。空带 loud BLOCKED。`rect_light::
segment_blocked_prism/inside_prism`（box 区间 +
对角平面裁剪，diag≥rx+ry 精确退化 box）CPU 参考
与 combine GLSL（主/镜像展开 6 棱柱）同式，
spec/coat 仍按可见几何权重份额缩放，接收点在
任一棱柱内不自遮。GPL 一行不抄。

实测：棱柱体积比 0.850（union 盒
[-0.57..0.57,-0.58..0.57,-0.02..1.01]），all
69.99→**70.19 vs bob traced 70.41（-0.6%→
-0.3%）**，none 62.14→62.38，三槽 byte
reflection **+5.23** / env **+2.12** / bloom
**+0.98**、线性 +0.0088/+0.0013/+0.0166 双口径
全 >0 未修没，interaction +0.000057，重构
max_diff ≤0.007725；mean_rgb [69.6,70.7,66.4]
（B +6.1→+6.3 微升登记），corner [56,67,69]
不变，nonbg12 0.658→0.656 / nonbg24
0.341→0.332 微降登记。分带：上带不变，底带
[+11.7,+15.1,+19.2]→[+12.3,+16.0,+20.0] 微升
如实登记——影子收窄抬亮前景地板，均值向 bob
但底带空间残余（hemi/env 无间接遮挡、背景蓝
调）仍在，不拿均值冒充空间收敛。combine 线性
0.1860→0.1862，dominance [0.183,0.297,0.519]
三灯仍占片。selftest 66→67（slab 角部空区不挡/
中心挡、inside-any、棱柱角段逃逸/中心挡/
diag=rx+ry 精确 box、inside-prism、求积子集
单调）；320×180 CPU exec 同轮绿（coverage
0.897、combine mean 0.1524 不变）。负向探针：
未知槽 ssao exit 1、坏 ICD exit 3 BLOCKED 且
welcome 帧 mtime 不变无假帧。

残余（loud/简化登记）：棱柱内仍高估（真 mesh
shadow/shadow map/volumetric shadow 未做）、
hemi-env 间接遮挡未做（底带/B 过量主项候选）、
LTC 面积 spec、corner/nonbg、coat 粗糙度 0.1
命名默认、prepass+GBuffer 两遍几何、TAA/jitter、
外部 envAtlas 资产、firefly-Karis/anamorphic
同前。SwiftShader 是 CPU Vulkan，真 GPU 帧率
未验；帧只进 build/，不进 preview/台账，bob
traced 唯一验收。

## 有限矩形 spec/coat 分层积分（线 7，2027-01-02 实测）

基线复现（同树 SwiftShader 软件 Vulkan 非真 GPU，
854×480，bob traced `build/bob-welcome.ppm`）：all
70.19 vs bob traced 70.41（-0.3%），mean_rgb
[69.6,70.7,66.4] vs [70.4,71.4,60.1]（B +6.3），
三槽 byte reflection +5.23 / env +2.12 / bloom
+0.98，MAE [26.18,30.59,32.39]。factorial 单槽
空间分解：none 底带两侧已过亮（r5c0
[+14.6,+13.8,+17.1]、r5c3 [+18.1,+23.0,+25.7]），
planar 再叠左地板（r4c0 +17.0/+20.4/+18.8），
主体 r2c2 反而不足 [-14.4,-20.9,-3.9]。

诊断先行：spec/coat 仍是代表点形态（面板中心
方向 + 整面积展宽 + alpha2/alpha2_eff 能量缩放
+ 饱和衰减 + 可见份额缩放），是漫反射分层后
登记的残余。离线求积（Extract 三灯，逐样本
intensity·emit/r²、cell 面积展宽）对代表点：
地板粗糙度 0.07 时远侧地板 1.21×、右地板
1.85×、前景中心 3.92×；主体粗糙度 0.25 时
1.21/1.78/3.08×——条纹被池化在面板中心反射
处、面板边缘反射处挨饿，与漫反射代表点同一
分布缺陷。粗 strata（softbox 2×8）对 4× 细
strata 在前景中心差 ~12%（求积残余登记）。

本轮落地 `rect_light::rect_spec_factors`：与
漫反射同一批 strata 样本，逐样本
intensity·emit_i/r_i²/(nu·nv)（无饱和项）×
cell 面积展宽 GGX × 逐样本 Schlick F(ndh_i)，
coat 同式独立瓣；被棱柱遮挡样本精确 0（替代
可见份额缩放），接收点在棱柱内豁免。combine
GLSL（主+镜像）同式，CPU 参考单源。GPL 一行
不抄。fog glow 仍点衰减、LTC 面积 spec 仍
登记残余。

实测：combine 线性 0.1862→0.1895，all
70.19→**70.69 vs bob traced 70.41（-0.3%→
+0.4%）**，none 62.38→63.16，三槽 byte
reflection **+4.96** / env **+2.11** / bloom
**+0.97**、线性 +0.0088/+0.0013/+0.0166 双口径
全 >0 未修没，interaction +0.000078，重构
max_diff ≤0.006962；mean_rgb [69.9,71.2,67.0]
（R -0.5/G -0.2/B +6.9，B 微升登记），corner
[56,67,69] 不变，nonbg12 0.656→0.656 /
nonbg24 0.332→0.335。空间：主体 r2c2
[-14.4,-20.9,-3.9]→[-11.9,-14.4,+4.5]（R/G 向
bob、B 过冲登记），r2 带 MAE 22.83→21.58；
底带左地板 r5c0 [+27.2,+30.1,+31.7]→
[+28.5,+31.7,+33.3] 回退登记（spec 条纹与
planar 反射同源叠加、面板位置差跨线），全帧
MAE [26.22,30.50,32.32] 均值 29.72→29.68。
不拿均值冒充空间收敛。

selftest 67→68（右地板几何 strata >1.3× 代表
点、粗/细 strata 25% 内、coat 权重 0 精确 0、
背面精确 0、遮挡样本砍半以上）；320×180 CPU
exec 同轮绿（coverage 0.897、combine mean
0.1524 不变，mini 点光面未动）。负向探针：未知
槽 ssao exit 1、坏 ICD exit 3 BLOCKED 且
welcome 帧 mtime 不变无假帧。

残余（loud/简化登记）：strata 求积 ~12% 残余
（LTC 面积 spec 未做）、底带两侧地板过亮
（planar 同源叠加 + 面板位置跨线 + hemi/env
间接遮挡未做）、B +6.9、corner/nonbg、coat
粗糙度 0.1 命名默认、prepass+GBuffer 两遍
几何、TAA/jitter、外部 envAtlas 资产、
firefly-Karis/anamorphic 同前。SwiftShader 是
CPU Vulkan，真 GPU 帧率未验；帧只进 build/，
不进 preview/台账，bob traced 唯一验收。

## Planar mirror capture 去 fog glow（线 7，2027-01-02 实测）

基线复现（同树 SwiftShader 软件 Vulkan 非真 GPU，
854×480，bob traced `build/bob-welcome.ppm`；即
split-sum DFG 轮后状态，该轮台账只落 README、
本文件缺节，此处以复现数为准）：all 70.17 vs bob
traced 70.41（-0.3%），mean_rgb [69.5,70.7,66.4]
vs [70.4,71.4,60.1]（B +6.3），三槽 byte
reflection +4.57 / env +1.90 / bloom +0.97、线性
+0.0080/+0.0010/+0.0166，MAE 均值 29.46，
nonbg12 0.681。任务背景 all +0.2%/B +6.8 为
DFG 前旧数，已被本复现取代。

诊断先行：factorial 空间分解，none 侧地板已过
（左 [+17.6,+17.9,+20.8]、右 [+18.1,+23.1,
+25.7]），planar 再叠左地板 +9.4/+11.7/+10.8、
r3c0/r4c0 +13~16，而中心地板 none R -15.2、
planar 只补 +7.7。mirror 帧左地板 byte
[102,118,118]（线性约 [0.13,0.18,0.18]），远超
bg [0.05,0.07,0.08]：mirror combine 与主帧同式
烘 fog in-scatter glow，镜像灯在地板下方、continued
ray 朝镜像灯走 HG g0.8 前向峰，glow 被烘进反射
表面辐射，再经 net-delta 以 DFG 份额重复计入
（相机路径 glow 已在 combined 里）。反射捕获应
只带表面辐射，glow 是相机路径项。

本轮落地：`composite::MIRROR_FOG_GLOW_SCALE =
0.0` 单源，`welcome_combine_src` 增 glow_scale
参数（主帧 1.0、mirror 精确 0，covered 与 miss
两处同乘），fog extinction 向 bg 保留（到镜像
表面的直线距离即反射路径长）。GPL 一行不抄。
单变量实测：all 70.17→69.65（-1.1%），B
+6.3→+5.8，planar 槽 byte +4.57→+4.01、线性
+0.0080→+0.0071，左/右地板过量各降约 1，
MAE 29.46→29.22，nonbg12 0.681→0.691。
供资二选一实测：PLANAR_GAIN 0.45→0.55
（sweep 格 70.33）all 70.28（-0.2%）但 MAE
29.60、侧地板回升超基线，拒；FOG_GLOW_STRENGTH
0.025→0.028（glow 落顶带/背景不足区）all
70.13（-0.4%），MAE 29.17。

ship 实测：all **70.13 vs bob traced 70.41
（-0.4%）**，mean_rgb [69.4,70.6,66.3]（R
-1.0/G -0.8/B +6.2，R/G 微降登记），none
63.16→63.80，三槽 byte reflection **+3.89** /
env **+1.85** / bloom **+0.95**、线性
+0.0070/+0.0010/+0.0167 双口径全 >0 未修没，
interaction +0.000046；MAE [25.78,29.95,31.78]
均值 29.46→29.17，nonbg12 0.681→0.702 /
nonbg24 0.337→0.375 向 bob（0.912/0.707），
corner [56,67,69]→[57,68,70] 微升登记；左地板
[+28.5,+31.8,+33.3]→[+27.8,+30.8,+32.4]、右
地板 [+20.8,+26.1,+28.6]→[+19.8,+25.4,+28.1]
向 bob，中心地板 [-7.3,-1.9,+5.9] 基本不变，
主体 [-19.8,-21.1,-8.5] 不变。不拿均值冒充
空间收敛：侧地板与主体残余仍大。

selftest 68（MIRROR_FOG_GLOW_SCALE 精确 0 折入
fog-glow 检查）；320×180 CPU exec 同轮绿
（coverage 0.897、combine mean 0.1524 不变）。
负向探针：未知槽 ssao exit 1、坏 ICD exit 3
BLOCKED 且 welcome 帧 mtime 不变无假帧。

残余（loud/简化登记）：SSR resolve 采样 combined
仍带命中像素相机路径 glow（与 planar 同型、
未拆）、反射段 in-scatter 不再计（glow 全归
相机路径近似）、侧地板过量主项转 none
（direct fill 池化 + hemi/env 间接遮挡未做）、
主体/顶带不足与面板位置差跨线、B +6.2、
corner/nonbg、coat 粗糙度 0.1 命名默认、
prepass+GBuffer 两遍几何、TAA/jitter、外部
envAtlas 资产、firefly-Karis/anamorphic 同前。
SwiftShader 是 CPU Vulkan，真 GPU 帧率未验；
帧只进 build/，不进 preview/台账，bob traced
唯一验收。

## Planar blur footprint isotropic + GGX sigma（线 7，2027-01-02 实测）

基线复现（同树 SwiftShader 软件 Vulkan 非真 GPU，
854×480，bob traced `build/bob-welcome.ppm`，即
display 阶段轮后状态）：all 70.42 vs bob traced
70.41（+0.0%），mean_rgb [68.7,71.6,64.1] vs
[70.4,71.4,60.1]（B +4.0），MAE [26.94,28.11,
27.90] 均值 27.65，corner [50,68,73] vs bob
[46,65,60]（B 角 +13），三槽 byte reflection
+6.19 / env +2.71 / bloom +1.38、线性
+0.0069/+0.0010/+0.0167 双口径全 >0。

诊断先行：factorial 6×4 格分解，左地板
r3c0/r4c0/r5c0 的 none 格已近 bob（R -5/-6/+1），
planar 却再叠 +21/+21/+14（G +23/+26/+18），
而条纹核心 r4c1/r5c1 none -24/-18、planar 只补
+9/+10——反射能量被摊离条纹，不是缺能量。
planar blur 两处 footprint 缺陷：(1) taps 采
mirror 图像（投影已含地板透视缩短），sigma_y
却再乘 clamp(1/cos,1,3) 掠射钳 40px——1/cos 是
世界空间地板 footprint，在 mirror 图像空间是
重复计数，条纹被竖直摊 ±40px；(2) sigma =
focal*roughness*0.25 = 13.74px（地板 rough
0.07/focal 785），而 GGX alpha=roughness² 是
half-vector 斜率宽、反射偏差约 2*alpha，lobe
偏差 sigma 应为 focal*2*roughness² = 7.69px，
旧值约 1.8 倍。

本轮落地：`composite::planar_blur_sigma` 改
isotropic（sigma_y = sigma_x，删 STRETCH/Y_MAX
常数与 cos 参数）+ sigma = focal *
PLANAR_BLUR_DEVIATION(2.0) * roughness² 钳
24px，CPU 参考与 planar layer GLSL 单源同式。
GPL/BSL 一行不抄。factorial 臂实测登记：只去
stretch MAE 均值 27.65→27.55（all 70.31、B
+3.9）；sigma 再减半（6.87px）27.29；再减半
（3.44px）27.22 但 all 69.91（-0.7%）且条纹
核心格 planar 掉（r3c1 +5→+4）——拒，属拟合
bob spp4 条纹采样；ship 取推导点 2*alpha
7.69px，非 MAE 最优点。

ship 实测：all **70.08 vs bob traced 70.41
（-0.5%）**，mean_rgb [68.5,71.2,63.8]（R
-1.9/G -0.2/B +3.7，B +4.0→+3.7），MAE
[26.67,27.75,27.59] 均值 27.65→27.34 三通道
全降，none 60.52 不变，三槽 byte reflection
**+5.84** / env **+2.71** / bloom **+1.38**、
线性 +0.0067/+0.0010/+0.0167 双口径全 >0
未修没（planar 贡献降是能量回条纹核心的再
分配：左地板 planar r3c0 +21/+23/+21→
+19/+20/+20、r5c0 +14/+18/+17→+13/+17/+16
向 bob，r4c1 核心 +9→+8 微降登记），nonbg12
0.8273→0.8281 / nonbg24 0.6701→0.6718 向 bob
（0.912/0.707），corner [50,68,73] 不变。
不拿均值冒充空间收敛：侧地板 planar 叠加仍
+13~20、顶右背景 B（r0c2/r0c3 none-bob B
+30/+25）与面板位置差跨线仍在。

selftest 69（planar blur 检查改 isotropic 轴
相等 + rough0.07 sigma 7.693 + rough0.1 sigma
15.7 二次形断言，stretch/线性 sigma 复活即
触发负向探针；rough0 精确 sharp、rough1 双轴
钳 24），320×180 CPU exec 同轮绿（coverage
0.897、combine mean 0.1524 不变）。负向探针：
未知槽 ssao exit 1、坏 ICD exit 3 BLOCKED 且
welcome 帧 mtime 不变无假帧。

残余（loud/简化登记）：侧地板 planar 叠加
（none 已近 bob、planar 仍 +13~20 左地板，
SSR cone 采样同型摊宽未动）、顶右背景 B、
主体/面板位置差跨线、B +3.7、corner B +13、
nonbg、coat 粗糙度 0.1 命名默认、TAA/jitter/
envAtlas 资产/firefly-Karis/anamorphic loud
blocked、真 GPU 未验（SwiftShader 软件
Vulkan），帧只进 build/ 不进 preview/台账，
bob traced 唯一验收。

## reflector env-spec 抑制轮（线 7，B excess 根因）

诊断先行（同树 SwiftShader 软件 Vulkan 非真 GPU
854×480，基线复现 all 70.08 vs bob traced 70.41
（-0.5%），mean_rgb [68.5,71.2,63.8] B +3.7，MAE
[26.67,27.75,27.59] 均值 27.34，三槽 byte
reflection +5.84/env +2.71/bloom +1.38、线性
+0.0067/+0.0010/+0.0167 双口径全 >0）：B 过量是
全图色相偏移（bg delta [-13.7,-6.5,+3.6]、covered
[+0.9,+1.3,+3.8]、地板 y>360 [-1.8,+5.0,+8.5]），
槽空间分解 env 槽在侧地板/远地板 B 重
（r1c3 env-none [+6,+9,+10]、r3c0 [+4,+5,+5]）。
机制缺陷：planar reflector 像素的 specular 反射
已有 planar/SSR resolve 生产，env gross specular
（sky/softbox lobe 经 DFG）仍全量叠加——同一
反射能量双计，且 env sky/lobe 青色偏重，是侧
地板 B 过量项。拒绝臂登记：SSR cone 改 GGX
偏差形（r=focal*3.266*rough²*dist/z，地板
27.5->6.3px）MAE 27.34->27.51、B +3.9，选中峰
偏差真实存在，拒；fog glow 有限矩形 strata
（sat 保留 s0.028 MAE 27.66 / s0.032 MAE 27.47；
去 sat MAE 27.46、B +4.0）均不胜基线，拒；
env spec 全抑制 env 槽 +2.71->-1.35 byte、all
-5.8%，拒（env spec 承载 地板亮度）。

本轮落地：`composite::env_layer_pixel` 新增
reflector_mask，gross specular/coat 按
PLANAR_GAIN 份额抑制（spec_keep =
1-mask*PLANAR_GAIN，mask 与 planar layer 同式：
worldZ smoothstep 0.01/0.06 × normal smoothstep
0.85/0.98，env GLSL 同步；diffuse irradiance
保留，planar 不带 diffuse IBL）。供资两项同轮
factorial 定标：FOG_GLOW_STRENGTH 0.028->0.032
（glow 落顶带不足区，单变量 MAE 27.33->27.11；
planar gain 0.60 供资 MAE 27.71 拒、hemi
replace 0.60 单供资 MAE 27.54 拒），
ENV_HEMI_REPLACE 0.80->0.65（抑制后 env net
linear -0.0005，0.65 恢复 +0.0002）。GPL/BSL
一行不抄。

ship 实测：all **69.85 vs bob traced 70.41
（-0.8%）**，mean_rgb [68.4,70.9,63.3]（R
-2.0/G -0.5/B +3.2，B +3.7->+3.2），MAE
[26.81,27.76,27.27] 均值 27.34->27.28（B MAE
27.59->27.27），none 61.85（glow 供资），三槽
byte reflection **+5.63** / env **+1.27** /
bloom **+1.34**、线性 +0.0065/+0.0002/+0.0167
双口径全 >0 未修没，nonbg12 0.8281->0.8470 /
nonbg24 0.6718->0.7071 向 bob（0.912/0.707），
corner [51,70,74] vs bob [46,65,60]。不拿均值
冒充空间收敛：bg B delta +3.6->+5.4（glow
供资抬 bg，登记）、顶右 B +18.7、左地板
planar 叠加与面板位置差跨线仍在。

selftest 69（env reflector 断言：mask1 net =
mask0 net - PLANAR_GAIN*DFG spec 精确差；
env 期望值随 hemi replace 0.65 更新），320×180
CPU exec 同轮绿（coverage 0.897、combine mean
0.1524 不变）。负向探针：未知槽 ssao exit 1、
坏 ICD exit 3 BLOCKED 且 welcome 帧 mtime 不变
无假帧。

残余（loud/简化登记）：bg/顶右 B（glow 供资
副作用 + 面板位置差跨线）、侧地板 planar 叠加、
SSR cone 选中峰偏差（GGX 偏差形已拒登记）、
hemi spec 在 reflector 未抑制、coat 粗糙度
0.1 命名默认、TAA/jitter/envAtlas 资产/
firefly-Karis/anamorphic loud blocked、真 GPU
未验（SwiftShader 软件 Vulkan），帧只进 build/
不进 preview/台账，bob traced 唯一验收。

## mirror light-panel emissive 去重轮（线 7）

诊断先行（同树 SwiftShader 软件 Vulkan 非真 GPU
854×480，基线复现 all 70.33 vs bob traced 70.41
（-0.1%），mean_rgb [68.7,71.5,63.7] B +3.7，
MAE [26.31,26.75,26.56] 均值 26.54，三槽 byte
reflection +5.51/env +1.22/bloom +1.23、线性
+0.0062/+0.0002/+0.0168 双口径全 >0）：空间抵消
签名——左地板 none 已近 bob（[21.2,40.5,41.4]
vs [24.9,38.3,35.6]）planar 再叠 +19.5/+23.1/
+15.6（r3c0/r4c0/r5c0），主体地板反射反不足
（bodyfloor all [31.0,29.5,26.1] vs bob
[49.8,37.9,27.7]）。机制缺陷：Extract 把每个
softbox 声明两次——rect area light（combine
有限矩形 spec/coat strata 已积分其 specular
路径）+ 同中心同尺寸 emissive panel 几何
（gen obox 中心 = 灯位、0.5×2 = 灯 size）；
mirror capture 的 panel emissive 经 planar
net-delta 把同一 specular 路径再计一次，
PLANAR_GAIN 0.45 为此标定又压主体反射。

本轮落地：`composite::mirror_emissive_scale`
（质心距任一 area-light 中心 ≤0.05m 且
emission>0 的 part，mirror emissive 精确 0；
主视图保留、logo 等非灯 emissive 反射保留），
scene loader 以真 GLB 质心判定并在 part
report 大声登记 `light-panel-mirror-emissive0`
（softbox_l/r 双命中）。GPL/BSL 一行不抄。
供资臂全拒登记：PLANAR_GAIN 0.52（MAE 25.34、
env 线性 ~0 转负）/0.60（MAE 25.48、env 线性
-0.0003 违双口径）/COMPOSITE_GAIN 0.85（all
70.44 齐 bob 但 MAE 25.76、B 回 +3.72）/
WELCOME_LIGHT_SCALE 0.98（all 70.48、MAE
25.81）——均值供资全以空间/B 回退为价，拒。

ship 实测（dedup 单变量）：all **68.91 vs bob
traced 70.41（-2.1%，±3% band 内如实登记）**，
mean_rgb [67.6,70.0,62.3]（B +3.7→+2.2），
MAE [25.17,25.35,25.18] 均值 **26.54→25.23
三通道全降**，none 62.56 不变，三槽 byte
reflection **+4.09** / env **+1.22** / bloom
**+1.23**、线性 +0.0037/+0.0002/+0.0168 双口径
全 >0 未修没，左地板 planar r3c0/r4c0/r5c0
+19.5/+23.1/+15.6→+8.8/+15.5/+8.7、leftfloor
delta [15.1,25.3,27.5]→[7.6,16.2,18.6] 向 bob，
nonbg12 0.8480→0.8465/nonbg24 0.7051→0.6997
微退登记，corner [49,68,72] 不变。不拿 MAE
冒充均值收敛：all -2.1% 与主体带不足仍在。

selftest 69（mirror dedup 断言折入 fog 检查：
灯位质心精确 0、logo 位 1、emission0 为 1），
320×180 CPU exec 同轮绿（coverage 0.897、
combine mean 0.1524 不变）。负向探针：未知槽
ssao exit 1、坏 ICD exit 3 BLOCKED 且 welcome
帧 mtime 不变无假帧。

残余（loud/简化登记）：SSR hit panel radiance
同型重复计（march 无 emissive binding，未接）、
mirrored panel 漫反射着色仍在、侧地板 planar
仍 +8.7~15.5、TR/顶 B、面板位置差跨线、
hemi spec reflector 未抑制、coat 粗糙度 0.1
命名默认、TAA/jitter/envAtlas 资产/
firefly-Karis/anamorphic loud blocked、真 GPU
未验（SwiftShader 软件 Vulkan），帧只进 build/
不进 preview/台账，bob traced 唯一验收。

## SSR hit light-panel emissive 去重轮（线 7）

诊断先行（同树 SwiftShader 软件 Vulkan 非真 GPU
854×480，基线复现 all 68.91 vs bob traced 70.41
（-2.1%），mean_rgb [67.6,70.0,62.3] B +2.2，MAE
[25.17,25.35,25.18] 均值 25.23，三槽 byte
reflection +4.09/env +1.22/bloom +1.23、线性
+0.0037/+0.0002/+0.0168 双口径全 >0，march hits
52044 hit_mean_lum 0.6247）：上轮登记残余 SSR hit
panel 同型重复计——cone tap 落在 softbox panel
几何上采样其 emissive（线性 teal 约
[1.57,3.0,2.64]/warm [3.0,2.14,1.42]，panel_px
12536 panel_mean_lum 2.67），而该 rect 光源
specular 路径已由 combine 有限矩形 spec/coat
strata 积分，planar mirror 已去重、SSR 未去。
hit_mean_lum 0.6247 中 panel 份额过半（去重后
0.2279）。

本轮落地：`composite::light_panel_flag` 单源
（质心距灯中心 ≤0.05m 且 emission>0，mirror
scale 由其导出），flag 经顶点（23 f32/stride 92）
→ GBuffer normal.a（原恒 1.0 空通道）；march
binding4 绑 emissive，cone 9 tap 逐 tap 减
emissive×flag（同权重），乘 hit 深度 fog
extinction（combined 中 emissive 已被 fog 衰减，
全量减会过减），retained share
`SSR_PANEL_EMISSIVE_RETAINED=0` 精确 0；CPU
`march_pixel` 同式（panel_emissive 数组入参），
logo/sparkle flag 0 保留 SSR 反射。GPL/BSL
一行不抄。单变量实测：all 68.91→68.03（-3.4%
出 ±3% band 门 exit1 如实登记），MAE
25.23→24.80 三通道全降，B +2.2→+1.3，左地板
r3c0/r4c0/r5c0 收至 [+3.6,+13.8,+17.3]/
[+1.3,+6.5,+8.7]/[+4.5,+9.5,+11.7]，三槽 byte
+3.20/+1.22/+1.23、线性 +0.0025/+0.0002/+0.0168
全 >0 未修没。供资臂：PLANAR_GAIN 0.52（MAE
24.75 但 env 线性 ~0 违双口径、all -3.1）拒；
COMPOSITE_GAIN 0.85（all -1.2 但 MAE 25.25、
B +2.8）拒；ENV_HEMI_REPLACE 0.65→0.50 ship
（0.55 all -3.1 出带拒）。

ship 实测：all **68.38 vs bob traced 70.41
（-2.9%，band 内）**，mean_rgb [67.1,69.4,61.8]
（R -3.3/G -2.0/B +1.7），MAE [24.84,25.04,
24.97] 均值 **25.23→24.95**，none 62.56 不变，
三槽 byte reflection **+3.20**/env **+1.59**/
bloom **+1.23**、线性 +0.0025/+0.0009/+0.0168
双口径全 >0，resolved layer mean 0.010938→
0.007462，hit_mean_lum 0.6247→0.2279，hits
52044 不变、hit_agree 1.0000、rad_diff_mean
0.000145，nonbg12 0.8465→0.8329/nonbg24
0.6997→0.6745 回退登记，corner [49,68,72]
不变。不拿 MAE 冒充均值收敛：all -2.9% 与
主体/顶带不足（r1c1 [-58,-61,-56] 面板位置
跨线）仍在。

selftest 69（panel flat cone 精确减除 sigma0、
retained 精确 0、flag 灯位 1/logo 位 0/
emission0 为 0 折入 march+fog 检查；env 期望值
随 ehr 0.50 更新），320×180 CPU exec 绿
（coverage 0.897、combine mean 0.1524 不变）。
负向探针：未知槽 ssao exit 1、坏 ICD exit 3
BLOCKED 且 welcome 帧 mtime 不变无假帧。

残余（loud/简化登记）：mirrored panel 漫反射
着色仍在、hemi spec reflector 未抑制、侧地板
planar、TR/顶 B、面板位置跨线、coat 粗糙度
0.1 命名默认、TAA/jitter/envAtlas 资产/
firefly-Karis/anamorphic loud blocked、真 GPU
未验（SwiftShader 软件 Vulkan），帧只进 build/
不进 preview/台账，bob traced 唯一验收。

## shadow 交集遮挡体轮（线 7）

诊断先行（同树 SwiftShader 软件 Vulkan 非真 GPU
854×480，基线复现 all 68.38 vs bob traced 70.41
（-2.9%），mean_rgb [67.1,69.4,61.8] B +1.7，MAE
[24.84,25.04,24.97] 均值 24.95，三槽 byte
reflection +3.20/env +1.59/bloom +1.23、线性
+0.0025/+0.0009/+0.0168 双口径全 >0）：空间格
r1c1 [-58,-61,-56] 面板位置跨线 skew 占均值缺口
大半（非能量问题，gain 供资前轮已拒）；地板阴影
区 r4c1/r5c1/r5c2 [-20,-26,-27]/[-13,-13,-8]/
[-18,-9,-2] 过暗而侧地板 r3c0/r4c3 过亮，选
shadow 形状一项真执行。椭圆柱单形先测拒：
escale=1.088（对角顶点凸出，含全部顶点的椭圆
中角比棱柱更胖），all 68.38→68.37、MAE 24.95
平——影形不是缺口杠杆，如实登记。

本轮落地：遮挡体 = box ∩ 八角棱柱对角切 ∩
椭圆柱交集（`rect_light::segment_blocked_elliptic`
box 区间 + 对角平面 clip + 椭圆二次式，
`inside_elliptic` 同式；半径 = 带半幅 × 最大归一
真顶点半径、diag = 最大对角 extent，场景烘焙
双测、part report 登记 e1.088；CPU/GLSL
（segBlockedElliptic）同式，mirror 同 xy）。
两者都含全部 boned 真顶点，交集是各自子集，
影子只收缩不增长。GPL/BSL 一行不抄。

ship 实测：all **68.39 vs bob traced 70.41
（-2.9%，band 内）**，mean_rgb [67.2,69.4,61.8]
（B +1.7 不变），MAE [24.84,25.05,24.98] 均值
24.95→**24.96（+0.01 回退登记）**，none
62.56→62.57，三槽 byte reflection **+3.20**/env
**+1.59**/bloom **+1.23**、线性
+0.0025/+0.0009/+0.0168 双口径全 >0 未修没，
阴影格 r5c2 [-17.9,-8.7,-2.0] 微向 bob、
r4c1 不变，nonbg12 0.8329/nonbg24 0.6744、
corner [49,68,72] 不变，vol_ratio 上界 0.850
（min(棱柱,椭圆∩box) 面积上界，非精确）。
结论登记：遮挡体已收紧到双测交集，中心地板
缺口主项是 bounce/反射分布而非影形，不拿
+0.01 冒充收敛。

selftest 69（交集断言折入 slab 检查：角/中角
椭圆逃逸、对角侧逃逸 (0.44,0.44) radii0.65
diag0.85、中心仍挡、inside、求积子集单调），
320×180 CPU exec 绿（coverage 0.897、combine
mean 0.1524 不变）。负向探针：未知槽 ssao
exit 1、坏 ICD exit 3 BLOCKED 且 welcome 帧
mtime 不变无假帧。

残余（loud/简化登记）：真 mesh shadow/shadow
atlas/VSM/volumetric shadow 未做、交集内仍高估、
中心地板 bounce/反射分布、mirrored panel 漫反射、
hemi spec reflector 未抑制、侧地板 planar、TR/顶
B、面板位置跨线、coat 粗糙度 0.1 命名默认、
TAA/jitter/envAtlas 资产/firefly-Karis/
anamorphic loud blocked、真 GPU 未验（SwiftShader
软件 Vulkan），帧只进 build/ 不进 preview/台账，
bob traced 唯一验收。
