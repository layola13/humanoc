# EEVEE core 执行面（线1，eevee 分支）

`crates/hb_eevee_core/` 在语义面（defines/camera/film/instance/passes）
之上新增真执行面：pass 调度状态机 + film 累积真计算 + CPU 参考出图，
以及 film accumulate/resolve/display 的 **GPU 真执行面**（自有 GLSL
经仓内 hb_pc_spirv lowering、hb_gpu Vulkan draw、SwiftShader 软件
Vulkan 真 dispatch/draw + readback，与 CPU reference 数值对拍）。
Blender Eevee 为 GPL-2.0-or-later：**一行不抄、shader body 不转写**，
只语义重实现算法原理/参数/流程，参考 `~/workspace/refs/blender` 只读。
bob traced 仍是唯一验收真相；eevee 帧不进 preview/画廊/相似度台账。

分工诚实标注：每 sample 的 shading/capture/postfx 步仍走 CPU 参考
场景（`CpuReference`），GPU 面只接管 film accumulate/resolve/display；
GPU shading 仍大声 BLOCKED（`GpuStrict` 在第一个 backend 步失败，
`passes::execute_plan` 不变）。

## 新增模块

| 文件 | 行数 | 内容 |
|---|---|---|
| `src/executor.rt` | 859 | frame executor 状态机（含 welcome 场景接线分支） |
| `src/executor_spec.rt` | 248 | per-step 资源契约表（自 executor 拆出保 1000 行上限，API re-export 不变） |
| `src/welcome_scene.rt` | 998 | welcome Extract 解析 + CPU 光栅/着色（平面反射） |
| `src/welcome_glb.rt` | 265 | 真 GLB 部件 attach/encode（glb.ml/hb_geometry 布局） |
| `src/film_accum.rt` | 420 | film 累积 + 显示变换 CPU 参考 |
| `src/cpu_scene.rt` | 458 | 解析式 CPU 参考场景（非 Eevee 着色） |
| `src/exec_selftest.rt` | 689 | 执行面解析断言自测（含 GPU film 纯面 + welcome 接线） |
| `src/gpu_film.rt` | 457 | GPU film 纯面：capture 驱动 + 自有 GLSL + 打包 + 对拍统计（lib 内，core/std only） |
| `src/gpu_main.rt` | 311 | 独立 GPU probe root（唯一链 hb_pc_spirv+hb_gpu 的入口，含 --welcome 模式） |
| `src/gpu_device.rt` | 691 | lowering/描述符契约 + 资源编排 |
| `src/gpu_device_resources.rt` | 299 | Vulkan handle 所有权 + image/buffer 创建 |
| `src/gpu_device_pipeline.rt` | 177 | graphics pipeline 创建 |
| `src/gpu_device_submit.rt` | 282 | 上传 barrier/copy + draw + readback 提交 |
| `probe.ml` | 898 | CPU probe + GPU 构建链/运行/PPM 校验 + welcome/compose/car 对照含 bands 与 bloom/reflect present 门（OCaml） |
| `src/compose.rt` | 797 | 合成编排契约：阶段表/blocked 登记（含 car 表）/trace 状态机/delta 与帧量化（lib 内） |
| `src/compose_bloom.rt` | 352 | bloom glare 纯面：soft-knee bright-pass + 六级金字塔 + 源衰减重分配（自 compose 拆分，lib 内） |
| `src/compose_stages.rt` | 917 | 各阶段 apply 面 + ComposeConfig 场景标定（只读复用 sibling 公开面；不进 lib） |
| `src/compose_volume_post.rt` | 486 | volume froxel + post GTAO/背景辉光/bloom/vignette 阶段（自 compose_stages 拆出） |
| `src/compose_background.rt` | 368 | 背景辉光梯度（miss 像素）+ 全帧 vignette 纯面（lib 内） |
| `src/car_scene.rt` | 444 | car Extract 解析（118 part @node/area+spot/env box，lib 内纯面） |
| `src/compose_car.rt` | 619 | car 真 GLB attach（hb_gpu scene_glb 公共面）+ 材质扩展/纹理（不进 lib） |
| `src/compose_car_raster.rt` | 428 | car UV 光栅 + metallic reflector 反射层（不进 lib） |
| `src/welcome_post.rt` | 82 | welcome background/AO/fog 步（自 welcome_scene 拆出） |
| `src/compose_main.rt` | 759 | 合成独立 root：八 crate 链接 + 双场景 + GPU film + trace/blocked 打印 |

`gpu_device*.rt`/`gpu_main.rt` 不进 `lib.rt`：`hb_eevee_core` 库保持
core/std only（hb_cli 依赖不变），extern 声明仍只在 `hb_gpu::sys`
（AGENTS.md extern 隔离，本 crate 只调 hb_gpu 公开面，同
hb_pc_render_exec 纪律）。

## executor：pass 调度真执行

- 按 `passes.rt` 的 `build_frame_plan` 顺序 dispatch：init/sync 前缀
  一次 + sample plan 重复 N 次（每 sample 一次 jitter + film 累积）+
  finish 后缀；嵌入的 sample 段与 `build_sample_plan` 逐项核对，
  不一致大声失败。trace 记录每步 index/sample/step/outcome。
  前缀/sample/后缀切分单源于 `passes::split_frame_plan`，executor
  与 GPU film capture 驱动共用，顺序不可能漂移。
- 每步有资源契约表 `step_spec`（reads/writes/acquires/releases）：
  读未分配/未写入资源、写未分配资源、double acquire、release 未
  acquire、plan 结束泄漏 acquire，全部大声失败并锁存 `Failed`。
  依赖真实成立：capture 写 probe ambient → deferred 消费；
  deferred 写 depth/gbuffer → background 按 depth 门控填充；
  volume/AO/forward/postfx 读 gbuffer 纹理（framebuffer release 后
  纹理仍可读）；film accumulate 读 combined 写 film 累积。
- 跳过：只有 optional 步（DebugDraws/LightShapeDisplay）可 skip 并
  记 trace；跳必需步大声失败。乱序 dispatch、失败后继续 dispatch、
  backend 失败注入（`fail_at`）均大声失败锁存。
- 两种模式诚实标注：`CpuReference` 真执行解析场景与累积；
  `GpuStrict` 在第一个 backend 步大声 `BLOCKED`（trace 前缀保留）。

## film 累积真计算（CPU 参考 = GPU 对拍 oracle）

- Halton(2,3) 确定性 rng → `pixel_jitter` → `update_sample_table`
  高斯滤波表 gather 累积（边缘 replicate），resolve 按权重归一。
- 常数图任意 sample/jitter/滤波表 resolve 精确等于常数（1e-12）；
  权重均值精确；indicator(Halton<0.3) 累积均值收敛到解析值 0.3；
  jitter 场景图均值随 sample 数收敛（64 vs 512 距离 < 4 vs 512）。
- GPU 算权重的表（scaled/panoramic，weight_total≤0）大声 BLOCKED，
  不伪造。零 sample resolve、非有限像素、零权重全部大声失败。
- 显示变换 CPU 参考：曝光 `2^EV`（与 `film_layout` 同式）+
  Reinhard `x/(1+x)` + sRGB 编码。**不是** Blender AgX/Filmic，
  该色彩管理面登记 blocked，不冒名近似。

## GPU film 执行面（真 draw + readback 对拍）

链路：executor 逐步 dispatch，在每个 `FilmAccumulate` 步快照
combined 图 + sample table（`gpu_film::run_frame_capturing`，与
`run_frame` 同 plan 顺序、CPU film 并行累积作 oracle）→ 自有 GLSL
（`gpu_film.rt` 内从零写：sample atlas + sample-table 纹理
texelFetch gather、边缘 replicate、weight/weight_total、resolve
除 sample 数、曝光+Reinhard+sRGB 显示，与 CPU 同式）→
hb_pc_spirv `lower_glsl_subset` lowering + 结构 validate +
hb_gpu `spirv_consume` create gate → Vulkan 描述符
（atlas/table 两 sampler + loose-uniform block，binding 从
lowering 结果读、不假设）→ 全屏三角 draw → RGBA8 readback →
与 CPU oracle 逐字节对拍（门限 max≤2 且 mean≤0.05，超限 exit 1；
无 ICD/设备 exit 3 大声 BLOCKED，不伪造帧、不回退 bob）。

```
ocaml -I tools crates/hb_eevee_core/probe.ml
```

probe 先跑 CPU 面（selftest + 320×240/64 samples 参考帧），再经
imports/image/link 链（同 tools/pc_render_exec_build.ml 形态，
std 预编译 `.rti` 复用，中间物 `build/eevee-core-gpu-obj/`、
二进制 `build/eevee-core-gpu`，唯一命名不与他线冲突）在
SwiftShader ICD（`/opt/meta-chromium/vk_swiftshader_icd.json`，
软件 Vulkan，`$EEVEE_GPU_ICD` 可覆盖）下跑 GPU 面
160×120、16 samples 全特性 config，产出
`build/eevee-core-gpu.ppm`（GPU）、`build/eevee-core-gpu-cpu.ppm`
（CPU oracle）、`build/eevee-core-gpu-diff.ppm`（差 ×16 放大），
OCaml 侧验 P6 头/字节数/非常数/均值。实测（2027-01-01）：

- selftest `hb_eevee_core: 139`（执行面 25 + GPU film 纯面 6 项：
  capture==run_frame oracle、atlas/table 打包、uniform、对拍统计、
  GLSL 形态、超 64 samples 大声 blocked）
- device `SwiftShader Device (Subzero)` type=cpu api=1.3.0
  （loader 1.3.275，queue family 0 flags 0x7）——软件 Vulkan，
  证明 module/描述符/pipeline/draw 契约与累积算术，
  不是真 GPU 帧率
- steps 600（全特性 sample plan ×16 + 前后缀），draws 1，
  descriptors 3，vertex SPIR-V 114 words，fragment 1131 words，
  atlas 307200 texel（160×1920 RGBA32F），readback 76800 bytes
- 对拍 19200 像素：exact 19199（99.99%），max_byte_diff 1，
  mean_abs_byte_diff 1.7e-5，over_1 0，over_2 0
  （f32 GPU vs f64 CPU 累积 + pow 的量化差）
- 加压复核 320×240、64 samples、EV +1.0：steps 2376，
  atlas 4915200 texel，对拍 76800 像素 exact 76794（99.99%），
  max_byte_diff 1，mean_abs 2.6e-5
  （`build/eevee-core-gpu64*.ppm`）
- 负例：`VK_ICD_FILENAMES=/nonexistent.json` →
  `BLOCKED: vkCreateInstance VK_ERROR_INCOMPATIBLE_DRIVER`，
  exit 3，无帧产出
- CPU 参考帧不变：320×240/64 checksum `c7ddc98712d9046b`
  （split_frame_plan 重构无回归），图只在 `build/`，不进 preview

## welcome 场景接线（真 Extract + 真 GLB，854×480）

executor 不再只喂解析式 cpu_scene：`attach_welcome` 接真实
welcome 场景数据——已提交 Extract
`examples/playcanvas_welcome/playcanvas_welcome.humanoc`
（camera/lights/background/fog/environment/18 parts 材质，
与 main.rt 物化、bob traced preview 同一声明集）+ gen.ml
再生的真 GLB 部件（`welcome_glb` 按 primitive 属性名解析
POSITION/NORMAL/indices accessor，兼容 tools/glb.ml 与
hb_geometry 的 TEXCOORD_0 布局，y-up→bob z-up）。
缺任一部件几何 attach 时大声 BLOCKED，不用代理场景；
gpu_main `--welcome` 缺 GLB 文件 exit 3（负例已验）。

pass 步真实分工（顺序/资源契约不变）：CaptureWorld ambient
取 Extract environment 声明（studio 0.25，真 envAtlas 采样
仍 BLOCKED）；DeferredRender CPU 光栅真几何（近平面裁剪、
z-buffer、透视校正插值、Lambert+Blinn+clearcoat、emissive、
area 灯点光源近似+命名标定 `WELCOME_LIGHT_SCALE`、body
渐变、地板平面反射=非地板几何镜像 z→-z 同相机渲染+
Fresnel 混合）；BackgroundRender 填 Extract 背景；
AmbientOcclusionPass 接触暗化；VolumeResolve exp2 fog；
ForwardRender 无透明面（emissive 已在 deferred，报
emissive texel 数不额外混合）；raycast/postfx 面无 welcome
输入，config 关闭并在此登记。film accumulate/resolve/
display 走既有 GPU film 面（SwiftShader 真 draw）。

```text
ocaml -I tools crates/hb_eevee_core/probe.ml   # 含 welcome 阶段
build/eevee-core-gpu --welcome examples/playcanvas_welcome \
  build/eevee-welcome 16 0.0                  # VK_ICD 钉 SwiftShader
```

产物只在 `build/`：`eevee-welcome.ppm`（GPU film）、
`-cpu.ppm`（CPU oracle）、`-diff.ppm`、
`eevee-welcome-side-by-side.png`（左 bob traced preview /
右 eevee）、`eevee-welcome-stats.txt`。不进 preview/画廊/
相似度台账，bob traced 仍唯一验收。

实测（2027-01-01，SwiftShader 软件 Vulkan，16 samples，
steps 552，atlas 6558720 texel，GPU/CPU 对拍 409920 像素
exact 100.00%、max_byte_diff 1）：

- 场景：18 parts / 3 area lights / 12836 triangles /
  7234 vertices，camera (0.85,-3.6,1.25) fov 34
- 几何 coverage 0.8065（330587/409920，含 80×80 地板），
  floor_px 267513，reflection_px 39468（帧 0.0963、
  地板 0.1475），emissive_px 14535
- selftest `hb_eevee_core: 144`（139 + welcome 5 项：
  Extract 解析、负例大声、缺几何 attach 拒绝、GLB
  往返 z-up、executor 小帧 coverage+reflection）
- 与 bob traced preview 量化对照（byte 单位，差异报告
  不是相似度分）：mean_rgb bob (70.4,71.4,60.1) vs
  eevee (61.8,61.2,57.8)，delta (-8.6,-10.2,-2.2)；
  coverage_proxy（lum>角落+12）bob 0.3580 vs eevee
  0.1644（bob 的 fog/softbox 辉光抬高大面积亮度，
  eevee 背景平坦）；反射区（底部 38% 行）mean_lum
  bob 40.0 vs eevee 45.8（delta +5.8），bright_frac
  bob 0.2152 vs eevee 0.1662；MAE (30.7,32.0,32.4)，
  RMSE 52.8
- 目检差异（如实登记）：构图/主体位置/眼睛腮红/logo/
  左 softbox/地板反射对位；eevee 背景无 teal/warm 辉光
  梯度、body 更暗偏红、反射未模糊（softbox 反射整块）、
  无 bloom/vignette、无阴影

## 合成全帧管线编排（八 crate 一帧，854×480）

welcome 真场景（Extract + 18 GLB parts）按 Eevee 顺序串成一帧：
sync→shadow→GBuffer/deferred→lighting→probe/planar→volume→
post→film。跨 crate 链接不能进 lib（core/std only、共享
build 图不由本线改），故执行面是独立 root
`compose_main.rt`+`compose_stages.rt`（同 gpu_main 纪律），
只读调用 sibling crate 公开面、不改他线 crate；lib 内
`compose.rt` 是共享契约：阶段表（owner/anchors/mode）、
blocked 登记（15 条，root 逐字打印）、trace 状态机
（乱序/缺阶段大声失败锁存）、delta/帧量化。anchors 全部
在 passes 全特性 frame plan 内校验（25 个）。
GBufferPixel 扩通道（world/roughness/clearcoat/emissive/
part_index），welcome 光栅另出 reflection layer
（`rasterize_welcome_layers`，combined 与原函数逐像素同式），
合成 lighting 从 GBuffer 真重打光、core 融合着色被取代、
仅 reflection layer 保留（core shade_pixel、未模糊，登记）。

各阶段真执行面：sync=plan 校验+shader 5 variant
select/emit/lower（2645 words）+material 9 surfaces 与
Extract roughness 对拍+post chain plan（5 stages/
blocked 8）；shadow=light cull（visible 3/tiles 405/
leaks 0）+解析 body-box shadow factor（floor 0.15 命名
标定，lighting 内采样）；GBuffer=CPU 光栅+deferred
header/normal pack（roundtrip max err 3.16e-7）+HiZ
7 mip；lighting=material GGX/clearcoat + deferred
two-bin combine（diffuse×albedo、reflection 预乘、
emissive seed、clamp 16；辐照度标定 power×0.13×π/d²
使 Lambert 1/π 落回 core 尺度，cone 用 PC 40/60）；
probe/planar=常数 env（0.25×0.55=0.1375）octahedral
capture+SH（sample max err 8.47e-7）ambient/env-spec
（ENV_SPEC_SCALE 0.30 命名标定）+planar 数学校验
（reflect err 0）+reflection layer 混合；volume=
froxel grid 214×120×64（σ=0.0098，mean T 0.8956，
SSS 通道 0 登记）CPU integrate/resolve，per-froxel
解析 shadow+cone+HG scatter；post=post GTAO
（slices2/steps8，mean AO 0.9973/min 0.2967/
occluded 12520）；film=8 samples jitter 累积+
SwiftShader GPU accumulate/resolve/display，CPU oracle
对拍 exact 100.00%、max_byte_diff 1。

```text
ocaml -I tools crates/hb_eevee_core/probe.ml   # 含 compose 阶段
build/eevee-compose examples/playcanvas_welcome \
  build/eevee-compose 8 0.0                    # VK_ICD 钉 SwiftShader
```

产物只在 `build/`：`eevee-compose.ppm`（GPU film）、
`-cpu.ppm`、`-diff.ppm`、`eevee-compose-side-by-side.png`
（左 bob traced / 右 compose）、`eevee-compose-stats.txt`。
不进 preview/画廊/相似度台账，bob traced 仍唯一验收。
负例已验：缺 GLB exit 3、无 ICD exit 3，均无帧产出。

实测（2027-01-01，SwiftShader 软件 Vulkan，8 samples）：
selftests core 151（144+compose 7）light 39 deferred 45
material 53 probe 62 volume 120 post 144 shader 41；
coverage 0.8070，reflection_px 39542，linear mean
(0.1909,0.1999,0.1830)，cpu checksum f86ff709a987e010。
阶段 delta（sample0 线性 combined mean_abs/changed）：
sync 0/0、shadow (0.0002,0.0003,0.0004)/0.2729、
gbuffer albedo (0.140,0.082,0.059)/0.8060、lighting
(0.146,0.160,0.149)/0.9997、probe/planar
(0.050,0.045,0.039)/0.8060、volume
(0.013,0.015,0.015)/1.0、post (0.0019,0.0016,0.0015)/
0.1670、film 为 resolved 线性均值（非 delta，登记）。
与 bob traced 量化对照（byte 单位，差异报告不是
相似度分）：mean_rgb bob (70.4,71.4,60.1) vs compose
(73.4,70.3,65.7)，delta (+3.0,-1.1,+5.6)；
coverage_proxy bob 0.3580 vs 0.1679（背景平坦无
softbox 辉光梯度）；反射区 mean_lum bob 40.0 vs
58.2（+18.2，未模糊反射+env 掠射高估），bright_frac
0.2152 vs 0.2223；MAE (32.0,34.7,35.9)，RMSE 51.4。
目检：构图/主体/眼睛腮红/softbox/地板反射对位，
body 更暗偏红、背景无 teal/warm 辉光、无 bloom/
vignette、阴影仅解析 factor（地板影弱）。

合成 blocked（15 条全表在 compose.rt COMPOSE_BLOCKED，
root 逐字打印）：depsgraph/object_sync 执行与
nodetree codegen、BSL body 执行、VSM GPU/PCF 与
圆角/logo/眼/腮 caster（box proxy）、GPU GBuffer
MRT/tile classify、area LTC、diffuse Fresnel 与
clearcoat 层衰减、envAtlas 资产 capture、planar
GPU capture/模糊、froxel GPU compute、welcome SSS
（无声明，零通道）、motion blur/DOF（静态帧无
velocity/focus 输入）、GPU compositor 背景辉光/vignette
（CPU 面已真执行，见下节）、AgX/Filmic、
>64 samples。缺口大声登记，不假装执行。

## bloom + reflect 真阶段（用户优先，2027-01-01）

他线无 bloom producer（hb_eevee_deferred composite
binding 3 大声 BLOCKED、hb_eevee_post chain 无 bloom
阶段），故 bloom 在 core composition 内真执行，不
假冒他线面：`compose::bloom_glare`（lib 纯面）=
soft-knee bright-pass（线性 luminance，阈值+
0.5 膝）+ 三级 box 金字塔 + bilinear 上采样求和 +
additive strength（Extract bloom × 场景标定），
post 阶段 GTAO 后、film 前逐 sample 执行，root
打印 bright_px/mean_added/max_added 与
`bloom present: true/false`。reflect = probe/planar
阶段镜像层真混合，root 打印 reflected_px/
reflection_gain 与 `planar layer present`。GPU
compositor glare pass 与 planar GPU capture/模糊
仍登记 blocked（下表），CPU 面不冒名。

welcome 实测（bloom 后）：strength 0.350、阈值
0.60、bright_px 24964、mean_added
(0.0358,0.0469,0.0439)、max_added 4.2391；
reflect reflected_px 39379、gain 0.75。welcome
compose 帧随之更新：mean_rgb (74.1,71.1,66.5) vs
bob (70.4,71.4,60.1)，MAE (32.1,34.6,36.1)，
RMSE 51.4，coverage_proxy 0.1743 vs 0.3580，
linear mean (0.2267,0.2467,0.2268)，cpu checksum
b32e517636d492c6，post delta (0.0351,0.0462,
0.0431)/0.2424（上节 bloom 前数字为历史口径）。
selftest core 151→155（car Extract 2 + car
blocked 注册 1 + bloom 解析 1）。

## 背景辉光梯度 + vignette 真 pass（2027-01-01）

平坦背景是 coverage_proxy 0.1679 vs bob 0.3580 的已知差
（bloom 前口径），vignette 原在 blocked 表。本节真执行：
`compose_background` 纯面（语义重实现，GPL 代码/shader/LUT
一行不抄）= miss 像素加性辉光（场景灯投影到帧 UV 作
Gaussian 源、声明颜色、sqrt(power/max) 权重、中心钳制到
帧内 inset 防角落峰值 + Extract 背景垂直梯度，hit 像素
永不触碰）+ 全帧 vignette（smoothstep 径向、声明强度
welcome 0.25 / car 0.3、inner 0.35/outer 1.0 命名标定）。
post 链序 GTAO→背景辉光→bloom→vignette→film，root 打印
sources/miss_px/glow_px/mean_added/max_added 与
mean_factor/min_factor/darkened_px 及 present 布尔。
GPU compositor 节点执行仍登记 blocked（CPU 面不冒名）；
blocked 表 vignette 条目改为该 GPU 面，car 表改为
TAA+neutral。

welcome 实测（SwiftShader 软件 Vulkan，854×480，8
samples，selftest core 155→158）：bg_glow sources 2
（teal/warm softbox，前 fill 在相机后排除）、miss_px
79541、glow_px 63983、mean_added
(0.00611,0.00664,0.00614)、max_added 0.0727
（present: true）；vignette mean_factor 0.9221、
min_factor 0.7500、darkened_px 291848（present:
true）。帧更新：mean_rgb (74.3,71.0,66.1) vs bob
(70.4,71.4,60.1)，MAE (31.49,33.89,35.06)（bloom 后
(32.1,34.6,36.1)），RMSE 50.53（51.4），
coverage_proxy 0.2654（bloom 后 0.1743，bob 0.3580，
差 -0.1837→-0.0926），linear mean
(0.2179,0.2339,0.2144)，GPU/CPU film exact 100%、
max_byte_diff 1。标定 strength 0.07/radius
0.22/gradient 0.15 为命名常数（初版 0.16/0.42 使角落
峰值、coverage 反降 0.1199，已如实迭代修正）。
car 同链：sources 5、miss_px 0（展厅全覆盖）、glow
mean_added 0（present: false，如实不假装）、vignette
0.3 mean_factor 0.9065/min 0.7000/darkened_px
295704；帧 mean_rgb (59.2,49.7,45.1) vs bob
(63.6,50.8,40.3)，MAE (38.88,33.60,30.21)，RMSE
47.90，coverage_proxy 0.1840（0.1618，bob 0.4552；
角落墙面压暗使 proxy 回升，口径不变）。
产物只在 `build/`（eevee-compose{,-car}.ppm +
side-by-side + stats），不进 preview/台账，bob traced
唯一验收。残余：辉光是屏幕空间 Gaussian 近似、非
froxel 散射真值（地板反射区辉光仍缺，zone_lum 差
+16.1 主因未模糊反射）；GPU compositor 面 blocked。

## car 第二场景全帧 composition（854×480）

同一 compose root 按目录内 Extract 选择场景：
`examples/playcanvas_car`（118 part
file.glb@Node:gltf、5 area + 2 spot、showroom env
2.6 box 声明、bloom 0.3、ACES/exposure -3.3 声明、
无 fog）经 sync→shadow→GBuffer/deferred→lighting→
probe/planar reflect→volume→post GTAO+bloom→film。
真 GLB attach 复用 hb_gpu 公共面
`scene_glb::parse_glb_node`（node 选择、祖先变换
烘焙、PBR factor + baseColorTexture 解码、
unconsumed 通道命名）只读；emissiveStrength/
clearcoat/transmission/emissiveTexture 经 hb_gpu
`scene_package::parse_json` + `scene_image::
decode_image` 公共面读同一 GLB。光栅为 welcome
形状扩展：UV base/emissive 纹理采样、双面法线、
metallic F0/漫反射抑制、room_floor/
room_platformtop metallic reflector 镜像层。
场景标定为命名常数（非物理换算）：
CAR_LIGHT_SCALE 0.0036、CAR_ENV_SCALE 0.10、
CAR_EMISSIVE_SCALE 0.075、bloom scale 1.2/阈值
0.35、reflection_gain 0.35；shadow 为 car 几何
包围盒解析遮挡（hb_eevee_light culling
plan_tiles/select/sort 真跑），volume froxel
σ=0 真跑（car 无 fog，headlight 体积光束登记
blocked），sync 为 plan/anchors/post 校验 + GLB
材质 census（shader/material variant 需求登记
blocked，不拿 welcome variant 冒充）。

```text
ocaml -I tools crates/hb_eevee_core/probe.ml   # 含 car 阶段
build/eevee-compose examples/playcanvas_car \
  build/eevee-compose-car 8 0.0   # VK_ICD 钉 SwiftShader
```

产物只在 `build/`：`eevee-compose-car.ppm`（GPU
film）、`-cpu.ppm`、`-diff.ppm`、
`eevee-compose-car-side-by-side.png`（左 bob
traced / 右 eevee）、`eevee-compose-car-stats.txt`。
不进 preview/画廊/相似度台账，bob traced 仍唯一
验收。负例已验：缺 GLB exit 3、无 ICD exit 3，
均无帧产出。

实测（2027-01-01，SwiftShader 软件 Vulkan，8
samples，selftests core 155 light 39 deferred 47
material 58 probe 67 volume 130 post 155 shader
50，他线计数随其未提交面浮动）：118 parts / 7
lights / 214197 triangles / 164466 vertices，32
materials，base_textured 10、emissive_textured
27、emissive_tex_undecodable 0、transmission 5、
alpha_blend 0，shadow_box
[-1.27,-2.42,0.12]..[1.27,1.94,1.27]；coverage
1.0000（展厅全覆盖），floor/reflector_px
153958，reflection_px 154394，emissive_px
341631；reflect reflected_px 153958、gain 0.35
（present: true）；bloom strength 0.360、阈值
0.35、bright_px 6918、mean_added
(0.0042,0.0008,0.0007)、max_added 5.0781
（present: true）；volume σ=0、mean
transmittance 1.0000；GPU/CPU film exact
100.00%、max_byte_diff 1，linear mean
(0.0922,0.0580,0.0434)，cpu checksum
af29db1ddbf4bc22。阶段 delta（sample0）：
shadow (0.0008,0.0008,0.0007)/0.2388、gbuffer
albedo (0.0903,0.0337,0.0358)/0.8194、lighting
(0.0719,0.0460,0.0322)/0.9999、probe/planar
(0.0176,0.0125,0.0115)/1.0、volume ~0/0.3944
（σ=0，f32 舍入）、post (0.0054,0.0018,
0.0015)/0.3957。
与 bob traced car 量化对照（byte 单位，差异报告
不是相似度分）：mean_rgb bob (63.6,50.8,40.3)
vs eevee (62.0,52.3,47.5)，delta
(-1.6,+1.5,+7.2)；MAE (38.9,33.9,31.1)，RMSE
47.9；coverage_proxy bob 0.4552 vs 0.1618（角落
像素口径：eevee 角落墙面更亮，proxy 被压低，
如实登记不换口径）；反射区 mean_lum bob 39.3
vs 36.6（-2.7），bright_frac 0.1770 vs 0.0590。
目检：构图/车身/展厅面板/天花灯带/地板反射
对位，bloom 在灯带/车灯处可见；差异为车漆更
饱和、面板渐变更平、墙面偏灰、反射未模糊且
镜像车底成片、地板砖纹可见、无体积光束、
玻璃为不透明深色调。

car blocked（8 条全表在 compose.rt
COMPOSE_CAR_BLOCKED，root 与 COMPOSE_BLOCKED
一并逐字打印）：car shader/material variant
需求、car-box 外 caster、transmission 玻璃/
alpha 排序、MR/normal/AO 纹理通道、box 投影
envAtlas、platform 平面偏移/反射模糊、体积
车灯光束、TAA/neutral tonemap（ACES
声明以 Reinhard 参考站位，不冒名；vignette/背景辉光
CPU 面已真执行，见上节）。

## 过冲收敛（线1 core/compose，2027-01-01）

welcome 显示过冲（bob traced 对照）：core>200
7.34% vs 4.69%、halo 带 96-128 9.15% vs 6.19%、
mean (75.4,70.0,63.8) vs (70.4,71.4,60.1)。
诊断：EV factorial -0.1/-0.2/-0.3 使 halo
6.05/4.04/3.57、dark<32 28.42/32.52/36.61
（bob 28.29）先收敛/过冲，core 只
7.18/7.02/6.81——饱和面板/反射面积过宽，
曝光压不动；ACES 反演离线模拟证 display-only
强压 core 到 4.69% 须 cap max_lum ~220，
会杀亮核，拒绝。收敛参数单源
（compose cfg -> DisplayTransform -> GPU
uShoulder，CPU/GPU 同式 exact 100%
max_byte_diff 1）：welcome shoulder_exposure
0.75->0.71、core_gain 0.5->0.15、新增
highlight softcap knee 0.85（hue 保持标量
(1+(lum_x/knee)^2)^-0.25，指数常数
HIGHLIGHT_SOFTCAP_EXPO，knee 0=关；car core
2.43% 已低于 bob 2.63%，knee 保持 0 不回退，
car 帧逐字不变）。compose 新增
shoulder_exposure/highlight_knee 覆盖参数做
factorial：before 格（0.75/0.5/knee0）复现
基线逐项、knee-off 格 core 7.18%、gain0 格
core 6.55%（bright/halo 与 after 相同）。
SwiftShader 软件 Vulkan（非真 GPU）854x480
after：core 6.87%、halo 6.54%、mean
(72.1,66.9,60.8)、dark 27.62%、bright>128
10.89%（bob 14.95%，缺口略宽如实登记）、
max_lum 249.3（bob 254.9）。bloom/reflect
未修没：线性阶段统计 before/after 逐字相同
（bloom halo_px 64652 mean_added
(0.05163,0.06750,0.06310) present、reflect
reflected_px 39379 gain 0.75 present），byte
halo 6.54% / bright 10.89% 仍显著 >0。
selftest core 160->161，probe 全绿
（core161 light46 deferred53 material82
probe86 volume166 post171 shader69）。
三联图 build/eevee-overshoot-welcome-3panel.png
（before|after|bob），eevee 帧只落 build/，
不进 preview/台账，bob traced 唯一验收。
残余：core 面积残余 6.87% vs 4.69% 属
light/material/probe 源面积（显示层已证
压不动），mean G 通道 -4.5 为色相残余，
bright>128 缺口同源；AgX/Filmic、GPU
compositor glare/TAA 仍 loud blocked。

## compose 复测（线1，八线过冲收敛后，2027-01-01）

welcome+car 全帧重跑（probe 全链，SwiftShader 软件
Vulkan 非真 GPU，854x480，8 samples）：双帧与复测前
逐字节相同（welcome md5 7ed776fb…、car ea6c15b8…），
无数值回归。welcome：mean (72.1,66.9,60.8) vs bob
traced (70.4,71.4,60.1)，bright>128 10.89% vs
14.95%、core>200 6.87% vs 4.69%、halo96-128 6.54%
vs 6.19%、dark<32 27.62% vs 28.29%、max_lum 249.3
vs 254.9；bloom present（bright_px 28919、halo_px
64652、mean_added (0.05163,0.06750,0.06310)、
max_added 1.4187）、reflect present（reflected_px
39379、gain 0.75），均非零可见。car：mean
(65.5,51.0,42.8) vs bob (63.6,50.8,40.3)，
bright>128 12.08% vs 15.81%、core>200 2.43% vs
2.63%、halo96-128 5.17% vs 7.91%、dark<32 50.73%
vs 62.21%、max_lum 254.9 vs 255.0；bloom present
（bright_px 74646、halo_px 47183、mean_added
(0.04456,0.02691,0.01807)、max_added 3.4376）、
reflect present（reflected_px 153958、gain 0.35）。
CPU/GPU mirror 双场景 exact 100.00%、
max_byte_diff 1、mean_abs 0.0000；selftests core161
light46 deferred53 material84 probe86 volume166
post171 shader69 全绿。缺陷不在数字在门：probe
stats 原缺 core/halo/dark/max 口径（复测靠 build/
scratch 脚本）、bloom/reflect present 只打印不断言
（阶段静默死亡 probe 仍绿）——已修：frame_stats
单源输出 bands 三处 stats 同口径、eevee bands
非零可见断言、compose 双场景日志落
build/eevee-compose-{welcome,car}.log 并断言
bloom/planar present，负向探针（core=0、
bloom present:false）均 exit 2 触发。残余同上节
（welcome core 面积/mean G/bright 缺口、car dark
与 halo 差、反射区 zone_lum welcome +8.6 / car
-17.0），AgX/Filmic、GPU compositor glare/TAA、
planar GPU capture/模糊、envAtlas 资产采样仍 loud
blocked；eevee 帧只落 build/，不进 preview/台账，
bob traced 唯一验收。

## 源面积/softbox 几何真修（线1，2027-01-01）

welcome core>200 6.87% vs bob traced 4.69%、bright>128
10.89% vs 14.95%、mean G 66.9 vs 71.4 的根因定位：
Extract 声明的 area 灯带真实尺寸（softbox 0.5x2、fill
3x2、car 灯条 0.14x19、面板 6x3），但 compose lighting
与 core shade_pixel 都把每盏灯塌缩成中心点——高光能量
浓缩成过宽饱和核心、有限源应抬起的亮围边反而暗；且
地板平面反射是完美镜面，把 teal 面板核心原样复制进
地板（bob 底行 core=0，eevee 底行 core 格 41%/13%）。
真修（不靠全局曝光、bloom/reflect 不修没）：

- `area_light.rt`：矩形源几何单一数据源——声明位姿的
  rect 帧（法线朝 target、高轴世界 Z 投影、头顶灯条
  回退 Y）+ 按长宽比分层采样（预算 16，softbox 2x8、
  fill 5x3、car 灯条 1x16、面板 6x3）；辐射度
  L=Phi/(pi*A) 分层估计 mean(cos_r*cos_e/d^2)，远场
  与旧点式差 cos_e、近场能量摊到源面积；specular 逐
  样本方向算 GGX，峰值稀释、足迹变宽。spot/点光是
  N=1、cos_e=1 退化项同式。compose lighting（拆
  `compose_lighting.rt`）与 shade_pixel_full 共用；
  shadow/cone 仍中心评估（逐样本软阴影登记未做）。
- `reflection_blur.rt`：glossy 反射足迹扩散——sigma 由
  反射体 roughness x 焦距导出（welcome 地板 0.07、
  fov34、480p -> sigma_x 约 13.7px），y 向按掠射
  1/ndv 拉长（上限 3x/40px）；premultiplied RGBA
  滑动窗 box 模糊、能量守恒、边缘不重归一化。welcome
  与 car 两处 layer 构建单点模糊，executor 与 compose
  同口径；各向同性近似，真 GGX lobe 形状/各向异性
  拉伸方向仍登记 blocked。
- 语义拆分守 1000 行：welcome_parse.rt（Extract 解析）、
  compose_lighting.rt（direct lighting），API 不变。

真编译真跑全 probe（SwiftShader 软件 Vulkan 非真 GPU，
854x480，8 samples；期间兄弟线 material/volume/post/
probe/light 各轮已提交，数字含其新基线，归因不独占）：
welcome mean (71.0,66.3,60.8) vs bob (70.4,71.4,60.1)、
bright 11.07% vs 14.95%（复测 10.89）、core 6.63% vs
4.69%（复测 6.87）、halo 4.63% vs 6.19%、dark 30.31%
vs 28.29%、max 249.3 vs 254.9、zone_lum +7.3（复测
+8.6）；executor welcome（无 compose 叠加）core
6.43% -> 4.34%（bob 4.69）。car mean (66.7,49.4,41.2)
vs bob (63.6,50.8,40.3)、bright 12.07% vs 15.81%、
core 2.45% vs 2.63%、dark 53.27% vs 62.21%（复测
50.73，向 bob 收）。bloom/reflect 双场景非零可见：
welcome bloom bright_px 28077 halo_px 66627
mean_added (0.05408,0.07064,0.06627)、reflect
reflected_px 39379 gain 0.75；car bloom bright_px
77613 halo_px 57216、reflect 153958 gain 0.35。
selftests core 161 -> 184（area_light 16 +
reflection_blur 7：网格形状、帧正交、远场点式、近场
摊开、掠射抬升、面板背后零泄漏、模糊能量守恒/峰值
稀释/围边抬升、亚阈值 sigma no-op 负向探针），compose
selftests core184 light47 deferred55 material86
probe91 volume176 post176 shader75 全绿；坏 ICD
负向探针 exit 3 loud BLOCKED 不产帧。残余：welcome
core 仍高（面板直射核心面积 + bloom 叠加，面板位置/
宽度与 bob 预览差登记）、mean G/bright/halo 缺口未闭
（背景辉光/volume 散射围边），LTC 解析积分、逐样本
软阴影、真 GGX lobe 反射、planar GPU capture、
envAtlas 仍 loud blocked；eevee 帧只落 build/，不进
preview/台账，bob traced 唯一验收。

## bloom 源衰减重分配（线1，2027-01-01）

welcome 残余 core>200 6.63% vs bob traced 4.69%、
bright>128 11.07% vs 14.95%、halo 4.63% vs 6.19%、
mean G 66.3 vs 71.4 的空间分解：左面板/地板反射
core 过宽、body G 低、围边中间调缺。bloom 金字塔
辉光场把大份额能量还回已饱和源 texel 本身（细层
+ 双线性中心权重），加宽饱和 core，围边反而抬不
到 bright/halo 带。真修（bloom/reflect 不削没）：
`compose_bloom.rt`（自 compose 语义拆分守 1000 行，
API re-export 不变）辉光合成加源衰减
`1/(1+(lum/0.35)^2)`（绝对饱和亮度尺度：welcome
面板 lum~2.9 衰减到 ~0.014、car 面板 lum~0.2 保留
~0.75）+ 亮度能量比重归一、围边抬升上限 1.35。
factorial 如实登记：无上限线性守恒 scale 3.19 使
welcome mean/bright/core 全过冲（core 8.38%）——
能量从显示饱和区移到中间调会在显示变换中扩张，
守恒须按显示域；上限 1.8 时 core 环带
（lum~0.25，衰减~0.66）factor>1 仍扩 core 到
7.03%；上限 1.35 使环带 factor<1、halo/暗围边
factor>1，car scale 1.325 在上限下不变。

真编译真跑全 probe（SwiftShader 软件 Vulkan 非真
GPU，854x480，8 samples，selftest core 184->185：
衰减精确值/car-welcome 面板保留率/impulse 能量有界/
常数场精确/黑场 scale=1 负向探针；坏 ICD exit 3
loud BLOCKED 不产帧）：welcome mean (71.0,66.3,60.8)
-> (72.0,67.5,62.0) vs bob (70.4,71.4,60.1)、
bright 11.07% -> 11.86%（bob 14.95）、core 6.63%
-> 6.41%（4.69）、halo 4.63% -> 5.11%（6.19）、
dark 30.31% -> 29.63%（28.29）、max 248.4；
bloom bright_px 28077 halo_px 66627 -> 74330
mean_added (0.05408,0.07064,0.06627) ->
(0.02236,0.02784,0.02612) redistribute_scale 1.350
present，reflect reflected_px 39379 gain 0.75
present。car mean (66.7,49.4,41.2) -> (69.3,50.8,
42.2) vs bob (63.6,50.8,40.3)、bright 12.07% ->
12.61%（15.81）、halo 5.44% -> 5.95%（7.91）、
mean G 到 bob 值；但 core 2.45% -> 1.06%（2.63）、
dark 53.27% -> 50.78%（62.21）回退如实登记——
car core 原靠 bloom 尖峰补偿地板反射条纹缺失
（反射区 zone_lum -13.0），源衰减暴露真缺口，
不拿 bloom 尖峰冒充反射 core。compose selftests
core185 light48 deferred56 material88 probe95
volume179 post178 shader78 全绿（兄弟线计数随其
提交浮动），GPU/CPU film exact 100%、max_byte_diff
1。残余：welcome core/bright/halo/G 缺口未闭
（面板位置与 bob 预览差、env 常数灰无方向 IBL、
body 间接 bounce 缺），car 反射 core/dark 缺口，
LTC/逐样本软阴影/真 GGX lobe/envAtlas/GPU
compositor glare 仍 loud blocked；eevee 帧只落
build/，不进 preview/台账，bob traced 唯一验收。

## 方向性 IBL + body bounce（线1，2027-01-01）

welcome mean G 67.5 vs bob traced 71.4（R/B 已过 bob）、
body-orange 代理区 G -5.9 的根因：compose probe 与 core
raster 的 env 都是常数灰 ambient（0.25x0.55），无任何
间接 bounce——灰 ambient 抬 G 必同抬 R/B。真修
（`directional_ibl.rt` 新 lib 纯面 + `welcome_indirect.rt`
场景描述符构建，welcome_scene 守 1000 行拆分）：
方向性 env = 声明灯的逐通道 L1 方向矩（功率加权颜色
质心方向）+ 半球项 + 功率加权灯色 tint，球面均值精确
等于原 env 预算（线性项球面积分零、矩幅封顶保正）；
diffuse 按法线、specular 沿反射方向且粗糙度衰减方向性
（env mip 模糊）。一次 bounce = body 漫反射（投影面积
form factor A/(pi d^2) x 接收余弦，body radiance 由其
albedo x 中心直射+env 辐照度导出）+ 地板漫反射（无限
平面 view factor (1-n_z)/2）+ 光泽地板镜面 bounce（声明
灯跨 z=0 镜像，命名反射率 0.18，仅地板上方接收）；
自项几何排除（body 半径内/地板平面上为零），无
body/floor 声明的 car 不发明 bounce（bounce_mean_added
精确 0）。compose probe stage 与 core shade_pixel 同字段
真执行，常数 capture 保留作 SH 闭合证据且 apply 时校验
方向性均值不漂移预算；probe.ml 新增 welcome
`(indirect present: true)` 门，bloom/reflect 非零门不变。
factorial 如实登记：beta 0.85/hemi 0.30/mirror 0.18
原 env scale 时 G 缺口 -3.9 -> -0.9，但 R +4.0/B +3.8、
dark 22.69（bob 28.29）、halo 7.13 过冲，car R +2.0
回退——可见法线偏上/偏后 + bounce 新能量与旧灰补偿
叠加。定版 beta 0.50/hemi 0.15/mirror 0.18，env scale
重标定 welcome 0.55 -> 0.52、car 0.10 -> 0.09 使
indirect 替代部分旧补偿而非叠加。

真编译真跑全 probe（SwiftShader 软件 Vulkan 非真
GPU，854x480，8 samples，selftest core 185 -> 205：
球面均值守恒/正性、teal/warm lobe G/R 分离、粗糙度
衰减、零 env/无灯/头顶灯负向探针、body bounce 橙色
衰减/地板自项零/空场零/无地板无镜像）：welcome mean
(72.0,67.5,62.0) -> (73.0,69.0,62.4) vs bob
(70.4,71.4,60.1)，G 缺口 -3.9 -> -2.4；bright
11.86% -> 12.02%（14.95）、core 6.41% -> 6.43%
（4.69）、halo 5.11% -> 7.26%（6.19，过冲登记）、
dark 29.63% -> 27.07%（28.29）、max 248.4；env_tint
(0.1304,0.1356,0.1240) G 最高、env_mean_added
(0.03380,0.02580,0.02054)、bounce_mean_added
(0.00647,0.00389,0.00223) indirect present，bloom
bright_px 28547 halo_px 74323 mean_added
(0.02260,0.02803,0.02616)、reflect 39379 gain 0.75
双非零未削。car mean (69.3,50.8,42.2) ->
(69.7,50.6,41.1) vs bob (63.6,50.8,40.3)：R +0.4
小回退如实登记，G/B/dark 向 bob 收；bloom/reflect
present 不变。compose selftests core205 light49
deferred57 material89 probe103 volume183 post186
shader84 全绿（兄弟线计数随其提交浮动），GPU/CPU
film exact 100%、max_byte_diff 1。残余：welcome
G 缺口 -2.4 未闭（bright 区主因面板位置位移，cell
分解登记；L1 单 lobe 无 envAtlas 资产/L2+、bounce
一次解析无遮挡/多 bounce），core/halo 过冲、car
反射 core/dark，LTC/逐样本软阴影/真 GGX lobe/
envAtlas/GPU compositor glare 仍 loud blocked；
eevee 帧只落 build/，不进 preview/台账，bob traced
唯一验收。

## bloom 眩光 PSF 八度权重（线1，2027-01-01）

welcome halo 7.26% vs bob traced 6.19% 过冲、bright
12.02% vs 14.95% 缺、car R 69.7 vs 63.6 回退的共同
根因：bloom 金字塔层权重是居中于声明半径（welcome
28px）的 log-normal 钟形，53% 辉光能量落在 32/64px
层、2px 层仅 1%——等效 PSF 在源外 ~28px 处成环峰，
真实眩光核单调衰减不存在环峰；远场倾倒抬 halo 带、
近场环带缺光压 bright 带。真修（`compose_bloom.rt`
bloom_level_weights，公开眩光模型自有形式，Eevee
GPL 一行不抄）：CIE 式 1/r^2 尾 PSF
L(r)~1/(r^2+core^2)（core=2px 最细层），每层权重 =
其八度环带 [s/√2,s√2] 内 PSF 能量
0.5·ln((hi²+core²)/(lo²+core²))，截断于声明 halo
reach 2·radius；权重和 1，常数场/冲激总能量不变，
只改空间分布。重分配守恒 factorial 如实登记：
旧 cap1.35 下 PSF 近场辉光被源衰减咬掉三成
（mean_added G 0.028->0.018、bright 10.31%、mean G
缺口 -2.4->-6.6）；显示域加权守恒
Σatt·glow/Σatt²·glow scale1.272 掉得更多
（0.0173）——眩光守恒的是辐射能量、显示扩张是
真实的，源衰减是合成中心权重修正不是能量汇；
定版线性守恒 Σglow/Σatt·glow + 守卫 cap2.0
（att·cap≤1 于环带 lum0.35，退化全饱和场守卫）。
extent 3·radius 格 mean G/bright 回升但 halo
7.57% 过冲更重、MAE 更差，不取。

真编译真跑全 probe（SwiftShader 软件 Vulkan 非真
GPU，854x480，8 samples，同树基线复测逐数复现
d1b4986，selftest core 205->206：PSF 近场权重/
无层主导/尾部滚降/小半径粗层精确零负向探针；
坏 ICD exit3 loud BLOCKED 不产帧）：welcome mean
(73.0,69.0,62.4)->(71.6,67.1,60.6) vs bob
(70.4,71.4,60.1)，R/B 收、G 缺口 -2.4->-4.3
回退登记；halo 7.26%->6.15%（6.19）过冲闭合、
dark 27.07%->28.72%（28.29）收，bright
12.02%->11.41%（14.95）、core 6.43%->6.77%
（4.69）回退登记；bloom bright_px28537
halo_px74352->54730 mean_added
(0.02261,0.02806,0.02618)->(0.02220,0.02716,
0.02534) scale2.000 present，reflect 39379
gain0.75 present 未削。car mean (69.7,50.6,41.1)
->(65.1,48.3,39.6) vs bob (63.6,50.8,40.3)：
R 回退闭合、core 1.06%->2.01%（2.63）、dark
51.03%->57.45%（62.21）、bright 12.60%->
12.88%（15.81）收，G/halo 回退登记；bloom/
reflect present。compose selftests core206
light49 deferred58 material94 probe105
volume189 post190 shader86 全绿（兄弟线计数
随其提交浮动，归因不独占），GPU/CPU exact
100%、max_byte_diff1。残余：welcome G/bright/
core 缺口未闭（面板位置、env L1 单 lobe、
bounce 一次解析），car 反射 zone/dark，LTC/
逐样本软阴影/真 GGX lobe/envAtlas/GPU
compositor glare 仍 loud blocked；eevee 帧只落
build/，不进 preview/台账，bob traced 唯一验收。

## bloom 源衰减四次形 + car 反射/env 对冲（线1，2027-01-01）

welcome core>200 6.77% vs bob traced 4.69% 过宽、bright>128
11.41% vs 14.95% 缺、halo 6.15% vs 6.19% 已贴、mean G 缺口
-4.3 的共同形态：饱和源面积过大而亮带环绕缺光，halo/dark
已贴 bob 说明全局抬升必过冲（factorial 实测：redistribute
cap 2.0->2.8 bright 12.70% 但 core 7.27%/halo 6.68%/R+3.0
过冲否决；radius 28->40 bright 12.42% 但 halo 7.59%/dark
26.92% 否决；shoulder 0.71->0.76+knee 0.85->0.65 bright
11.98% 但 halo 8.63%/dark 24.77% 否决）。真修只动辉光落点
分布：`bloom_source_attenuation` 二次形 1/(1+r²) 改四次形
1/(1+r⁴)，半点 BLOOM_SOURCE_LUM 不变，lum0.2 环绕 att
0.75->0.90、lum0.7 饱和环 att 0.20->0.059——贴合 display
肩部斜率在 knee 上方塌陷、knee 下方近线性的形态；线性
能量守恒重分配不变（scale 仍 cap2.0），自有形式 Eevee GPL
一行不抄。car 反射区 mean lum 24.9 vs bob 39.3：reflection
gain 0.35->0.55 抬区至 28.7、bright/halo 向 bob，dark 代价
由 CAR_ENV_SCALE 0.09->0.055 对冲（env ambient 是 dark 带
泄漏源）；car bloom scale3.6/radius30 格 core 2.98% 过冲
bob 2.63%、dark 55.83% 否决登记。

真编译真跑全 probe（SwiftShader 软件 Vulkan 非真 GPU，
854x480，8 samples，隔离 worktree 同树基线逐数复现
ce5d8a2，selftest core206 不变新增四次形过渡断言并入既有
检查，compose 八线 selftest 全绿，GPU/CPU exact 100%
max_byte_diff1）：welcome mean (71.6,67.1,60.6)->(71.6,67.3,
60.7) vs bob (70.4,71.4,60.1) G 缺口 -4.3->-4.1，bright
11.41%->11.59%、core 6.77%->6.45%、halo 6.15%->6.22%、
dark 28.72%->28.71%（bob 14.95/4.69/6.19/28.29）四带全向
bob；car mean (65.1,48.3,39.6)->(63.3,47.2,38.2) vs bob
(63.6,50.8,40.3) R 过冲闭合、G/B 缺口扩大登记，bright
12.88%->12.92%、dark 57.45%->59.10%（bob 15.81/62.21）
向 bob，core 2.01%->1.86%、halo 5.07%->4.86%（bob
2.63/7.91）回退登记；bloom/reflect present 未削。残余：
welcome bright/core/G 缺口未闭（源面积/面板位置、env L1
单 lobe、一次 bounce 解析，bloom/display 全局格已证伪）、
car 反射 zone/core/halo、LTC/真 GGX/envAtlas/GPU glare
loud blocked；eevee 帧只落 build/，不进 preview/台账，
bob traced 唯一验收。

## fog in-scatter glow + 反射方向反照率 + 多 lobe env（线1，2027-01-01）

空间/通道诊断先行（隔离 worktree 同树基线逐数复现
4758b81：welcome mean (71.6,67.3,60.7) vs bob traced
(70.4,71.4,60.1)、bright 11.59/core 6.45/halo 6.22/
dark 28.71 vs 14.95/4.69/6.19/28.29）：G 缺口集中在
bob-teal 左半帧（占帧 31.88%，delta G -6.9/R +10.4；
右 teal delta G +9.7 是分离缺失不是电平缺失）、
halo 带 delta G -18.4、左下 cell +37.5/+35.1（地板
反射过亮）、底行 core 4.5-5.5% vs bob 0-0.6%（近
地板镜面条纹）、顶行 bright 13.8% vs bob 25.7%
（面板辉光面积缺）。并排图确认：bob 左背景+地板
有大面积 teal 体积辉光，我们 miss-only bg_glow
mean_added G 仅 0.0066 且 hit texel 全不沾，froxel
volume 源在声明 sigma 下低一个量级。

三机制真执行（非全局曝光/非 bloom 全局增益，
Eevee GPL 一行不抄，公开辐射度形式自有语义）：
(1) fog in-scatter glow（`compose_background::
apply_fog_glow`）：投影光源高斯落点不变，新增深度
门 gate=(1-exp(-sigma*depth))/(1-exp(-sigma*ref))
（均匀雾单次散射路径积分，sigma=声明 fog 消光，
miss texel gate 精确 1 回到背景形，相机深度 hit
精确 0），welcome strength 0.07->0.06（门控覆盖
hit 后重标定），car sigma=0 保 miss-only 逐位不变；
(2) 平面反射方向反照率权重（`reflection_blur::
planar_reflection_weight`）：w=0.75*F_schlick(ndv,
0.04+0.5*rough^2) 替代常数 base 0.22+0.40*Fresnel，
近地板 ndv0.9 w 0.22->0.03、掠射 ndv0.05 w
0.52->0.59，反射能量移到电介质真反射的方向；
(3) 多 lobe env + 逐通道 bounce（`directional_ibl`）：
每声明灯一 lobe（权重和精确=tint，球面均值守恒）
替代单 L1 质心（teal 左/warm 右互相抵消），bounce
辐照度逐通道（灰形把 teal 地板 bounce 洗向中性）。

factorial 如实登记：cell1 仅 (3) 中性（mean/bands
逐数不变、halo -0.04，env 量级太小，保留为分离
正确性不冒充收敛）；cell2 (1)+(3) strength 0.16
否决（mean (81.3,76.8,69.4)、halo 15.30%、dark
23.44% 全过冲）；定版 strength 0.06+(2)+(3)。

真编译真跑（SwiftShader 软件 Vulkan 非真 GPU，
854x480，8 samples，selftest core 206->211：lobe
分离/权重和、bounce teal tint、fog gate miss 全量/
浅 hit 折减/相机深度零/sigma<=0 loud、反射权重
近零掠射强单调；坏 ICD exit3 loud BLOCKED 不产帧；
关机制精确回落由 gate/权重负向探针与 car sigma=0
逐位不变钉住）：welcome mean (71.6,67.3,60.7)->
(71.7,68.3,62.2) vs bob (70.4,71.4,60.1) G 缺口
-4.1->-3.1，core 6.45%->5.82%（4.69）、halo
6.22%->6.21%（6.19）、zone lum 47.6->43.8（bob
40.0）向 bob，bright 11.59%->11.57%（14.95）平、
dark 28.71%->29.31%（28.29）与 B +0.6->+2.1 回退
登记；bob-teal 左 delta G -6.9->-4.9、halo 带
delta G -18.4->-14.4。car mean (63.3,47.2,38.2)
不变 vs bob (63.6,50.8,40.3)，bright 12.92/core
1.86/dark 59.10 不变、halo 4.86%->4.88%（7.91）；
bloom/reflect present 未削。残余：welcome bright
顶行面板辉光面积、core 仍 +1.13、G 缺口 -3.1、
dark/B 回退，car 反射 zone/core/halo，env lobe
线性形无 envAtlas 采样、bounce 一次解析无遮挡、
fog glow 高斯落点非逐射线散射积分、LTC/真 GGX/
GPU glare loud blocked；eevee 帧只落 build/，不进
preview/台账，bob traced 唯一验收。

## 2027-01-01 core 收敛：各向异性 fog glow 足迹 + 方向性 env 背景（线1）

诊断先行（基线帧 band 转移/hue 类/空间剖面）：
bob bright(128-200) 10.26% vs eevee 5.76%、core
4.69 vs 5.82；G 缺口不在 teal 区（teal 类 delta G
+3.2）而在 warm/neutral 区（-5.6/+10.2 且 B 全帧
过剩、去饱和偏蓝白）；core 过冲集中左下地板条纹
（r2c0/r3c0 core 9.4/8.6% vs bob 0，约占帧 1.13%
≈ 全部过冲），反射归因格（reflection_gain 0.75->0）
证条纹主因是直接 GGX specular 非平面反射层；
panel core 位置偏移（bob x270-337 vs eevee
x137-213）为既有登记残余，本节不靠挪面板/相机。

机制（真分布、非全局曝光）：(1) fog glow 各向异性
足迹（`compose_background` GlowSource 新增
radius_y，0=各向同性精确旧形，负值 loud；
`compose_volume_post` 按声明 softbox size 纵横比
shape=sqrt(size_y/size_x) clamp[0.67,1.5]、
radius=r/shape、radius_y=r*shape，足迹面积守恒；
帧边裁剪使 delivered mean_added G 下降，welcome
strength 0.06->0.07 恢复 0.0114）；(2) 方向性 env
背景（`welcome_post::apply_welcome_background`
miss texel 沿视线求 directional_ibl env 辐射，
Extract bg 为球面均值、逐灯 lobe 分离 teal 左/
warm 右/天顶亮，球面平均扣除守恒，无灯/零均值
精确回落平坦形）。

factorial 否决登记（均真跑 welcome，勿重试）：
hue-preserving 亮度肩部（B/halo 过冲、core 不变）；
display softcap 变体（core 最多 -0.34 且 mean/halo
同步退）；area sample 立体角 lobe widening
（core 5.82->8.29，窄 lobe 点采样 miss 已被
light_scale 校准 priced，widening 恢复全积分即
过冲，面积灯辐射度校准 L≈9.1 vs panel emissive
3）；widening+帧总量能量守恒重分配（core 7.50，
窄能量在饱和不可见区、宽能量在可见带，帧总量
口径不对）；窄 specular 层足迹空间扩散（clamp 后
core 8.51、bright 16.63 过冲，已落窄 specular
总能量显示口径过量）；bloom PSF 尾指数 1.25
（bright 11.65->10.23，近场辉光被源衰减吃掉）；
bloom threshold 0.18/0.24（bright +0.4/+0.16 但
core +0.30/+0.16）；volume sigma 0.016（G 缺口
闭合但 R/B/dark/halo 全过冲）及 sigma 0.013+
glow 0.04 整合（mean/bright 同退）；aniso 极端
shape[0.5,2.0]（G/halo 退，仅 dark 收）。

真编译真跑（SwiftShader 软件 Vulkan 非真 GPU，
854x480，8 samples，selftest core 211->213：
aniso 竖向拉长/ry=radius 等价/负 ry loud、方向
背景 teal-warm 分离/hit 不动/无灯近均值；坏 ICD
exit3 loud BLOCKED 不产帧，GPU/CPU exact 100%
max_byte_diff 1）：welcome mean (71.7,68.3,62.2)->
(72.1,68.7,62.6) vs bob (70.4,71.4,60.1)，G 缺口
-3.1->-2.7、bright 11.57%->11.65%（14.95）、halo
6.21%->6.13%（6.19）、dark 29.31%->28.02%
（28.29）向 bob，core 5.82%->5.83%（4.69）平、
R/B 过冲 +1.3/+2.1->+1.7/+2.5 与 G MAE
29.35->29.79 回退登记。car 逐数不变 mean
(63.3,47.2,38.2) vs bob (63.6,50.8,40.3)，bright
12.92/core 1.86/halo 4.88/dark 59.10。残余：
welcome bright 顶行面板辉光面积、core 仍 +1.14
（地板条纹直接 specular 校准差，LTC/真 GGX
blocked）、G 缺口 -2.7、panel 位置偏移，car 反射
zone/core/halo，env lobe 线性形无 envAtlas 采样、
bounce 一次解析无遮挡、fog glow 高斯落点非逐
射线散射积分、GPU glare loud blocked；eevee 帧
只落 build/，不进 preview/台账，bob traced
唯一验收。

## rect specular 辐射度界 + 粗糙度门控标定（线1，2027-01-01）

诊断先行（同树基线逐数复现 487732f：welcome mean
(72.1,68.8,62.6) vs bob traced (70.4,71.4,60.1)、
bright 11.65/core 5.83/halo 6.13/dark 28.02 vs
14.95/4.69/6.19/28.29）：core 过冲在左地板条纹
r2c0/r3c0 core 9.5/8.6% vs bob 0（直接 GGX
specular，反射归因已证）；bright 缺口主因面板围边
辉光面积（顶行 bright 宽 eevee ~118px vs bob
~220px，面板 core 面积已同量级）；G 缺口 -2.7
在 teal/warm/neutral 全类（-4.1/-5.0/-0.8），B
全帧过剩。地板 roughness 0.07（alpha 0.0049）
的 GGX lobe 远窄于 0.5x2 softbox 的 2x8 分层采样
间距：点采样是 spike 估计器，命中 lobe 的样本
BRDF 高出 rect 积分几个量级，deferred clamp 16
把 spike 变成饱和 core 条纹；且 Extract 同一
softbox 双声明（面板 emissive 3 与 area power
70），area 隐含帧尺度源辐射度
pi*power*light_scale/area=28.6 为面板 9.5 倍，
bob 侧 area 辐射度x曝光 5.6 对面板 0.75 为
7.4 倍——近镜面 rect 积分量级本身过高。

机制（真分布、非全局曝光，Eevee GPL 一行不抄，
公开辐射度形式自有语义）：(1) rect specular
源辐射度界 `area_light::specular_radiance_cap`：
逐灯 specular 积分上限 pi*E(ndv,roughness)*L*color
（L=power*light_scale/area，E 取 material 线
GGX 方向反照率 LUT、F0 缩放、Schlick F 兜底、
clearcoat 层 E 叠加，cone/shadow 中心因子折入）；
退化尺寸（点/spot）无界不发明，负/非有限输入
None 不静默清零。(2) 粗糙度门控辐射度标定
`rect_specular_scale` welcome 0.40（roughness
<=0.10 全量、>=0.20 豁免 smoothstep，car 1.0
仅 cap）：只压近镜面 rect 积分，body 0.25+
clearcoat 的 bright 面积不动，diffuse/面板/
logo/env 不动。(3) bloom scale 1.3->1.7（源衰减
护 core，辉光落 bright 围边）+ fog glow
0.07->0.078（teal 云 G 最高，买回 specular
标定的 G 成本）。另落近场 fog glow 分量机制
（`fog_glow_near_*`，同中心 0.4x 足迹第二高斯，
strength 0 精确旧形）但定版关（见否决）。

factorial 否决登记（均真跑 welcome 854x480
8 samples，勿重试）：cap-only（scale 1.0）core
5.80/bright 11.50/G 缺口 -2.9——积分界本身仍
core 亮，spike 已被 clamp/bloom firefly cap
吃掉大半；flat scale 0.55（无门控）core 5.38
但 bright 10.87/G -4.2（body specular 被误伤）；
门控 0.30+fog 双分量（wide 0.045+near 0.10）
bright 10.96/G -5.5/halo 7.23/dark 30.67（远场
切暗 teal 云、近峰落饱和面板）；门控 0.30+
bloom 1.7 core 5.47/bright 11.71 但 G -3.5/
dark 29.36；env 0.60+门控 0.40+bloom 1.5
G -2.2 但 halo 7.60/R/B 过冲；fog 0.085（+
门控 0.30+bloom 1.7）bright 11.77/G -2.5 但
halo 7.01；bloom radius 18+scale 1.9 bright
10.88/G -5.5/halo 5.00/dark 30.53。

真编译真跑（SwiftShader 软件 Vulkan 非真 GPU，
854x480，8 samples，selftest core 213->216：
cap 已知点/面积减半/零功率/退化与负输入负向
探针；compose 八线 selftest 全绿，GPU/CPU exact
100% max_byte_diff 1，bloom/reflect 双 present
未削）：welcome mean (72.1,68.8,62.6)->
(72.2,68.9,62.7) vs bob (70.4,71.4,60.1)，G
缺口 -2.7->-2.5、bright 11.65%->11.84%
（14.95）、core 5.83%->5.66%（4.69）、halo
6.13%->6.47%（6.19）、dark 28.02%->28.74%
（28.29），halo/dark 小回退如实登记；左地板
条纹 r2c0/r3c0 core 9.5/8.6%->6.5/5.2%。car
（仅 cap）mean (63.3,47.2,38.2)->(62.7,47.0,
38.1) vs bob (63.6,50.8,40.3)，bright 12.92->
12.87/core 1.86->1.81/halo 4.88->4.84/dark
59.10->59.30，R 小回退登记。残余：welcome
bright 仍 -3.11（面板位置偏移+围边辉光面积，
LTC/真 GGX/envAtlas blocked）、core 仍 +0.97
（地板条纹积分量级标定差）、G 缺口 -2.5、
halo/dark 回退，car 反射 zone/core/halo；
eevee 帧只落 build/，不进 preview/台账，bob
traced 唯一验收。

## bloom PSF 尾指数 + 半径/标定再分配（线1，2027-01-01）

诊断先行（同树基线逐数复现 47be69d：welcome mean
(72.2,68.9,62.7) vs bob traced (70.4,71.4,60.1)、
bright 11.84/core 5.66/halo 6.47/dark 28.74 vs
14.95/4.69/6.19/28.29）：4x4 网格+色类诊断——teal
类（占帧 34.2%）delta G -14.7、类内 bright 26.8%
vs bob 34.4%，顶行 bright 宽 eevee x120-239 vs bob
x118-333（左缘齐、右尾缺）；core 过冲仍在左地板
r2c0/r3c0 6.5/5.2% vs bob 0；右上 r0c3 delta
+13.0/+24.9/+34.4 全通道过剩（warm softbox 投影
u~1.17 在帧外、glow 中心被 clamp 到 0.92 在帧内
造峰），但右中 r2c3 dark 已靠该假峰补偿 env/地板
右部缺光（见否决 A/B）。bloom redistribute_scale
顶 cap 2.000，投递能量被截。

机制（真分布、非全局曝光，Eevee GPL 一行不抄）：
(1) bloom glare PSF 尾指数 `BLOOM_PSF_TAIL`
1.0->1.12（`compose_bloom::bloom_level_weights`
annulus 能量闭式 ((lo²+core²)^(1-p)-
(hi²+core²)^(1-p))/(2(p-1))，p=1 回到 ln 形，
权重和恒 1、总冲量能量守恒）：纯 1/r² 尾把面板
围边能量过多落进 halo 带，traced 围边是近面板
集中的体积 in-scatter 云；(2) welcome bloom
radius 28->34 + scale 1.7->2.0（尾陡化把能量移
入源衰减近场、投递量下降，scale 恢复投递，
radius 扩围边 reach）；(3) rect specular scale
0.40->0.32（粗糙度门控不变，地板条纹再压，
bright/G 成本由 (1)(2) 买回）。另落 off-frame
glow 中心负向探针自测（帧外源只落 falloff、
不造帧内峰），caller clamp 保留为 env/地板
右部缺光的已登记补偿（否决 A/B 实测）。

factorial 否决登记（welcome 854x480，筛选格
4 samples、定版 8 samples 复核，勿重试）：A 去
glow 中心 clamp mean (68.6,65.9,60.1) bright
11.84/dark 31.93/G 缺口 -5.5（右部 env/地板
缺光暴露）；B A+fog 0.11 bright 12.00/halo
6.93/dark 31.37/G -4.6；C bloom radius 40
bright 12.96/G -0.2 但 halo 8.58/MAE 全退；
D radius34+rect0.32（尾 1.0）bright 12.33/core
5.60/G -1.6 但 halo 7.38；E 尾 1.25+scale1.7
MAE 三通道全降、core 5.15/halo 6.00 但 bright
10.75/G -4.6（近场被源衰减吃）；F 尾1.25+
scale2.2 bright 11.39/core 5.50/halo 6.30/G
-3.4；G 尾1.25+scale2.6 bright 11.83/core
5.83；I 尾1.18+scale2.1 bright 11.74/G -2.7/
halo 6.63；J 定版+fog radius 0.26 bright
12.10/G -0.6 但 halo 7.28/dark 26.88 过冲；
K fog radius 0.24 bright 12.06/halo 7.09/dark
27.66。

真编译真跑全 probe（SwiftShader 软件 Vulkan 非
真 GPU，854x480，8 samples，selftest core
216->218：PSF 陡尾近场份额/权重和/尾单调、
off-frame glow falloff 负向探针；compose 八线
selftest 全绿，GPU/CPU exact 100% max_byte_diff
1，bloom/reflect 双 present 未削）：welcome
mean (72.2,68.9,62.7)->(72.4,69.2,63.0) vs bob
(70.4,71.4,60.1)，G 缺口 -2.5->-2.2、bright
11.84%->12.00%（14.95）、core 5.66%->5.62%
（4.69）、dark 28.74%->28.48%（28.29）向 bob，
halo 6.47%->6.93%（6.19）回退如实登记；MAE
(29.26,28.74,29.40)->(29.04,28.29,29.06) 三
通道全降，zone lum 41.6->41.2（bob 40.0）。
car（仅 PSF 尾共享，rect/bloom 标定未动）mean
(62.7,47.0,38.1)->(61.9,46.6,37.8) vs bob
(63.6,50.8,40.3)，bright 12.87->12.90/core
1.81->2.09/halo 4.84->4.65/dark 59.30->60.48
（bob 15.81/2.63/7.91/62.21），MAE 三通道全降；
坏 ICD exit3 loud BLOCKED 不产帧。残余：
welcome bright 仍 -2.95（面板位置偏移+围边
辉光面积，LTC/真 GGX/envAtlas blocked）、core
仍 +0.93（地板条纹积分量级）、G 缺口 -2.2、
halo 回退 +0.46、右部 env/地板缺光靠 glow
clamp 补偿（真 env 背景/地板反射未闭），car
反射 zone/core/halo；eevee 帧只落 build/，
不进 preview/台账，bob traced 唯一验收。

## rect 分层采样 per-pixel 抖动 + rect scale 再标定（线1，2027-01-01）

诊断先行（基线 c1c12ff 统计复现：welcome mean
(72.4,69.2,63.0) vs bob traced (70.4,71.4,60.1)、
bright 12.00/core 5.62/halo 6.93/dark 28.48 vs
14.95/4.69/6.19/28.29，4-sample 筛选格基线
12.01/5.61/6.93/28.45）：core 过冲与 bright 缺口
同源于左地板条纹——rect 分层采样点是全像素、全
film sample 共享的固定 cell-centre 格阵，地板
roughness 0.07 的 GGX lobe 远窄于 softbox 2x8
strata，样本行扫过 lobe 的行饱和成点阵 core
（r2c0/r3c0 core 6.1/4.6% vs bob 0，图上点状
条纹），行间 miss lobe 保持暗，traced 条纹是
平滑亮柱。格阵 miss 的能量此前被 rect scale
0.32 一并 priced。

机制（真估计量、非全局曝光，Eevee GPL 一行
不抄）：`area_light::sample_point_jittered` +
`strata_jitter`/`jitter_seed`/`receiver_salt`
（确定性 hash 抖动，seed=像素+灯+stratum+接收点
世界坐标量化 salt）：样本仍在同一 stratum 内、
权重不变、估计无偏，但格阵在像素与 jittered
film sample 间去相关，film 累积把 spike/miss
平均向 source-radiance cap 已界定的 rect 积分。
compose_lighting 与 welcome_scene shade_pixel
双接（car 同机制，rect scale car 仍 1.0）。
ju=jv=0.5 精确回落 cell-centre 旧形；越界/NaN
抖动 clamp 到 cell 内，样本永不逃出声明 extent。

factorial（welcome 854x480，筛选格 4 samples，
定版 8 samples 全 probe 复核，勿重试）：抖动
单独（scale 0.32）bright 12.43/core 6.14/halo
6.88/dark 28.29/G 缺口 -1.4——无偏估计揭示格阵
此前 miss 的真积分能量，core 过冲（r2c0 core
13.3%），否决单独上；抖动+scale 0.22 定版
bright 12.26/core 5.37/halo 6.86/dark 28.93/
G 缺口 -2.1，四带向 bob、dark 回退登记。

真编译真跑全 probe（SwiftShader 软件 Vulkan 非
真 GPU，854x480，8 samples，selftest core
218->221：jitter centre 精确旧形/样本不逃
extent/越界 NaN clamp/确定性+去相关负向探针；
compose 八线 selftest 全绿，GPU/CPU exact 100%
max_byte_diff 1，bloom/reflect 双 present 未削）：
welcome mean (72.4,69.2,63.0)->(72.5,69.3,63.1)
vs bob (70.4,71.4,60.1)，bright 12.00%->12.27%
（14.95）、core 5.62%->5.38%（4.69）、halo
6.93%->6.87%（6.19）向 bob，dark 28.48%->
28.95%（28.29）与 MAE (29.04,28.29,29.06)->
(29.11,28.37,29.14) 小回退如实登记（条纹落点
仍在 bob 暗区左侧，面板位置偏移主导 MAE），
G 缺口 -2.2 基本平，zone lum 41.2->41.3
（bob 40.0）。car（抖动共享，rect scale 仍
1.0；同树含他线同期提交，差分不全归本节）
mean (61.9,46.6,37.8)->(62.1,46.8,38.0) vs bob
(63.6,50.8,40.3)，bright 12.90->12.88/core
2.09->2.03/halo 4.65->4.91/dark 60.48->60.26
（bob 15.81/2.63/7.91/62.21），MAE 三通道全降；
坏 ICD exit3 loud BLOCKED 帧 mtime 不变。残余：
welcome bright 仍 -2.68
（面板位置偏移+围边辉光面积，LTC/真 GGX/
envAtlas blocked）、core 仍 +0.69、halo +0.68、
G 缺口 -2.2、dark 回退，右部 env/地板缺光靠
glow clamp 补偿；eevee 帧只落 build/，不进
preview/台账，bob traced 唯一验收。

## fog glow 有限面板 segment 积分（线1，2027-01-01）

诊断先行（基线 c5fee0a 统计复现：welcome mean
(72.5,69.3,63.1) vs bob traced (70.4,71.4,60.1)、
bright 12.27/core 5.38/halo 6.87/dark 28.95 vs
14.95/4.69/6.19/28.29，4-sample 筛选格基线
12.26/5.37/6.86/28.93）：直方图压缩形态——
lum 64-96 过剩 +5.74pp、96-110 +1.05，128-200
缺 -3.37，core +0.69；4x4 网格 bright 缺口在
c1 列（bob 面板/云落点，面板位置偏移登记不追）、
halo 过冲在 body/地板中段、dark 过冲在左列与
底行。fog in-scatter 云的源是整块 0.5x2 面板，
旧形却是中心点高斯（各向异性 sigma 只拉长
足迹、峰仍在面板中高）：云能量堆在中段 halo 带，
面板两端外的围边（bright 带）与底行尾部
（dark 带）同缺。点源形态与有限源不符，是
分布缺陷不是增益缺陷，勿全局曝光凑数。

机制（真分布、Eevee GPL 一行不抄）：
`compose_background::glow_segment_falloff` 把
垂直 falloff 换成高斯在有限 segment
[-half,half] 上的平均积分闭式
sqrt(2pi)*ry/(2*half)*(Phi((dy+half)/ry)-
Phi((dy-half)/ry))，Phi 经自有 erf 近似
（Abramowitz-Stegun 7.1.26 公开式，erf(0)
精确 0、奇函数、尾饱和）；dy 积分恒等于点
高斯 sqrt(2pi)*ry（能量守恒，峰降至 ~0.81、
端外尾升）。`GlowSource.segment_half` 0 =
点高斯精确旧形（car/退化尺寸不变），负/非
有限 loud。caller（compose_volume_post）投影
rect 长轴两端（pos+-up*half[1]）取 v 中点/
半长接线，u clamp 保留为右部 env/地板缺光
已登记补偿（segment 半长是 extent 不 clamp）。
strength 0.078->0.088 回补：segment 尾越过
面板端后被帧边裁掉，投递 mean_added G
0.01263->0.01153，0.088 恢复投递量而峰仍为
点形 0.91 倍。

factorial（welcome 854x480，筛选格 4 samples，
定版 8 samples 全 probe 复核，勿重试）：
segment 单独（strength 0.078）bright 12.24/
core 5.37/halo 6.76/dark 28.74、mean
(72.0,68.9,62.7)、MAE 三通道全降但 bright/G
回退（投递能量被帧边裁）；segment+0.088
bright 12.29/core 5.38/halo 6.87/dark 28.44、
mean (72.6,69.4,63.2)；再加 strength 只会把
dark 压到 bob 以下（28.44 已近 28.29）并抬
halo，否决。

真编译真跑全 probe（SwiftShader 软件 Vulkan 非
真 GPU，854x480，8 samples，selftest core
221->223：segment 能量守恒数值积分/峰<1<尾
相对点形/half=0 精确旧形/erf 已知点/负
segment loud、segment 过 pass 端外升中心降；
compose 八线 selftest 全绿 core 223 light 53
deferred 65 material 136 probe 123 volume 223
post 241 shader 97，GPU/CPU exact 100%
max_byte_diff 1，bloom/reflect 双 present
未削）：welcome mean (72.5,69.3,63.1)->
(72.6,69.4,63.2) vs bob (70.4,71.4,60.1)，
bright 12.27%->12.29%（14.95）、dark
28.95%->28.47%（28.29）、G 缺口 -2.2->-2.0
向 bob，halo 6.87% 平（6.19）、core
5.38%->5.39%（4.69）小回退登记，MAE
(29.11,28.37,29.14)->(28.93,28.29,29.16)
R/G 降 B +0.02，zone lum 41.3->41.6
（bob 40.0）回退登记。car 数值不变（miss~0，
segment 不落帧）mean (62.1,46.8,38.0)
bright 12.88/core 2.03/halo 4.91/dark 60.26；
坏 ICD exit3 loud BLOCKED 帧 mtime 不变。
残余：welcome bright 仍 -2.66（面板位置偏移+
围边辉光面积，LTC/真 GGX/envAtlas blocked）、
core +0.70、halo +0.68、G 缺口 -2.0，右部
env/地板缺光靠 glow clamp 补偿；eevee 帧只落
build/，不进 preview/台账，bob traced 唯一验收。

## fog glow 有限面板水平 segment（线1，2027-01-01）

诊断先行（基线 06182b1 统计复现，4-sample 筛选格：
welcome mean (72.6,69.4,63.2) vs bob traced
(70.4,71.4,60.1)、bright 12.29/core 5.38/halo
6.87/dark 28.44 vs 14.95/4.69/6.19/28.29，G 缺口
-2.0）：上一节 segment 只积分了垂直长轴，水平仍是
中心点高斯——面板是有限 rect 不是竖线段，投影半宽
（aspect 单位约 0.15，与 radius_x 0.147 同量级）
的云能量堆在面板中心列（帧边 halo/core 带），
向帧中心的围边（bright 带）与底行尾部（dark 带）
同缺。分布缺陷不是增益缺陷，勿全局曝光凑数。

机制（真分布、Eevee GPL 一行不抄）：
`GlowSource.segment_half_x`（aspect-corrected 单位，
0 = 点高斯精确旧形，负/非有限 loud），水平 falloff
换成同一 `glow_segment_falloff` 可分离积分（每轴
能量守恒，峰降、端外尾升）；caller
（compose_volume_post）投影 rect 右轴两端
（pos+-right*half[0]）取 u 中点/半长接线，u clamp
保留为右部 env/地板缺光已登记补偿（半长是 extent
不 clamp），近场分量同缩放。右轴在 v 方向的倾斜
交叉项未建模，可分离近似登记。strength
0.088->0.089 回补：水平 segment 尾越过面板侧边后
被帧边裁掉，投递 mean_added G 0.01291->0.01283，
0.089 恢复投递量而峰仍低于点形。

factorial（welcome 854x480，筛选格 4 samples，
定版 8 samples 复核，勿重试）：segment_x 单独
（strength 0.088）bright 12.28/core 5.38/halo
6.88/dark 28.36、G 缺口 -2.0、MAE 三通道全降
(28.93,28.28,29.16)->(28.87,28.21,29.09) 但
bright/G 投递被帧边裁；segment_x+0.089 bright
12.29/core 5.38/halo 6.89/dark 28.34、mean
(72.7,69.5,63.3)、G 缺口 -1.9、MAE
(28.87,28.22,29.10)；再加 strength 只会抬 halo
（已 +0.70 过冲）并把 dark 压到 bob 以下，否决。

真编译真跑（SwiftShader 软件 Vulkan 非真 GPU，
854x480，selftest core 223->224：segment_x 过 pass
侧尾升/中心降、负 segment_half_x loud；compose
八线 selftest 全绿，GPU/CPU exact 100%
max_byte_diff 1，bloom/reflect 双 present 未削）：
welcome 8 samples mean (72.6,69.4,63.2)->
(72.7,69.5,63.3) vs bob (70.4,71.4,60.1)，bright
12.29% 平（14.95）、core 5.39%->5.38%（4.69）、
dark 28.47%->28.37%（28.29）、G 缺口 -2.0->-1.9
向 bob，halo 6.87%->6.89%（6.19）与 zone lum
41.6->41.6（bob 40.0）小回退登记，MAE
(28.93,28.29,29.16)->(28.88,28.23,29.11) 三通道
全降。car 4-sample 筛选 mean (62.0,46.7,37.9)
bright 12.90/core 2.04/halo 4.84/dark 60.35
（bob 15.81/2.63/7.91/62.21），glow mean_added
精确 0（miss 0，segment_x 不落帧）；坏 ICD exit3
loud BLOCKED 帧 mtime 不变。残余：welcome
bright 仍 -2.66（面板位置
偏移+围边辉光面积，LTC/真 GGX/envAtlas
blocked）、core +0.69、halo +0.70、centre
body-mirror -17.6、右部 env/
地板缺光靠 glow clamp 补偿；eevee 帧只落 build/，
不进 preview/台账，bob traced 唯一验收。

## fog glow beam 尾（线1，2027-01-01）

诊断先行（基线 e810abc 全 probe 逐数复现：
welcome mean (72.7,69.5,63.3) vs bob traced
(70.4,71.4,60.1)、bright 12.29/core 5.38/halo
6.89/dark 28.37 vs 14.95/4.69/6.19/28.29，G 缺口
-1.9；4-sample 筛选基线 12.29/5.38/6.89/28.34）：
4x4 网格左列全行过亮（dG +9.4/+3.6/+24.4/+23.5）、
beam 穿过的 c1 列大缺（r0c1 dG -55.3、r2c1
-23.7、r3c1 -14.0，面板位置偏移登记不追）、右上
r0c3 dG +23.9 过剩而右中/右下地板缺光。fog
in-scatter 源不是面板本身而是面板到 target 的
受照雾锥体，对称 Gaussian 云把能量堆在帧边、
beam 路径上反而缺——分布缺陷不是增益缺陷，
勿全局曝光凑数。

机制（真分布、Eevee GPL 一行不抄）：
`GlowSource.beam_dir/beam_reach`
（compose_background）：beam_dir 为投影
panel->target 单位方向（aspect-corrected 空间，
caller compose_volume_post 投影 light.target
相对 clamp 后云心算，target 在相机后 = 无
beam），target 侧 texel（p=d·beam_dir>0）乘
有界尾因子 1+amp·(p/(p+ra))·exp(-p²/(2rb²))，
amp=reach/rb、rb=ra+reach（reach=0 精确旧形、
峰与反 beam 侧逐位不变、负 reach/非单位 dir
loud）。welcome reach = 0.3 x 投影
panel->target 距离（cfg.fog_glow_beam_reach，
car 0 不变），strength 0.089->0.082 对冲尾部
新增投递能量。glow 中心 clamp inset 亦 cfg 化
（bg_glow_clamp_inset，welcome/car 0.08 不变）。

factorial（welcome 854x480，同二进制 A/B
筛选 4 samples，beam0/glow0.089 格逐数复现
基线，勿重试）：加宽/base Gaussian 比值形
beam0.3+0.072 mean (75.4,72.1,65.7) halo
7.51/dark 23.89 远尾平台过冲否决，改有界形；
有界 beam0.3+0.089 mean (73.5,70.2,64.0)
bright 12.35/halo 7.04/dark 27.90；beam0.6+
0.082 bright 12.33/halo 6.99/dark 27.90；
beam0.3+0.078 与基线逐数同（12.29/5.38/
6.88/28.28，mean 同基线）；clamp inset 0
（beam0）mean (71.2,68.3,62.2) dark 29.32、
G 缺口扩大否决。定版 beam0.3+0.082。

真编译真跑（SwiftShader 软件 Vulkan 非真 GPU，
854x480，selftest core 224->225：beam 尾升/峰
与反侧精确不变/负 reach 与非单位 dir loud；
compose 八线 selftest 全绿 core225 light53
deferred67 material138 probe128 volume223
post248 shader99，GPU/CPU exact 100%
max_byte_diff 1，bloom/reflect 双 present
未削，坏 ICD exit3 loud BLOCKED 帧 mtime
不变，全 probe exit0）：同二进制 A/B 定版格
（4 samples）mean (72.7,69.5,63.3)->(73.0,
69.8,63.6) vs bob (70.4,71.4,60.1)，G 缺口
-1.9->-1.6、bright 12.29%->12.31%（14.95）
向 bob，core 5.38%->5.39%（4.69）、halo
6.89%->6.93%（6.19）、dark 28.34%->28.14%
（28.29）小回退如实登记。car beam reach 0、
glow mean_added 精确 0，数值不变（mean
(62.1,46.8,38.0) bright 12.88/core 2.03/halo
4.91/dark 60.26，8 samples probe）。残余：
welcome bright/core/halo/G 缺口未闭（面板
位置偏移+围边面积，LTC/真 GGX/envAtlas
blocked）、halo/dark 小回退、centre
body-mirror 缺光、右部 env/地板缺光靠 glow
clamp 补偿（beam 尾只部分替代）；eevee 帧
只落 build/，不进 preview/台账，bob traced
唯一验收。

## fog glow warp/shift 否决 + display core 收敛（线1，2027-01-02）

诊断先行（基线同二进制 4-sample 格逐数复现
登记：mean (73.0,69.8,63.6) bright 12.31/
core 5.39/halo 6.93/dark 28.14 vs bob traced
(70.4,71.4,60.1) 14.95/4.69/6.19/28.29，MAE
(28.99,28.40,29.29)；col8 dG 面板列 +42.4、
邻列 -46.2 偶极，左列过亮、beam 列缺光）：
试两族 glow 再分布机制，均否决登记勿重试——
(1) beam frustum warp（GlowSource.beam_
elongate，cfg/CLI 接通，0 精确旧形，负/无
dir loud）：全形（target 拉长+anti/垂直压）
k0.5 mean (74.1,70.9,64.6) halo 7.84、k1.0
halo 9.69，strength 对冲 k0.5+0.074 halo
7.66、k0.25+0.078 halo 7.21，MAE 全涨；
anti-only 形 k0.5 halo 6.78 但 G 缺口
-1.6->-2.7、dark 29.37，k0.25+0.088 与
k0.5+0.096 MAE 仍全涨。(2) in-scatter 质心
沿 beam 位移（cfg fog_glow_beam_shift，0
精确）：0.1/0.2/0.3 halo 7.22/7.70/8.52、
MAE 单调涨。结论：surround texel 多落在
halo 带，glow 再分布只喂 halo；bright 缺口
是面板位置/围边面积（偶极），非 glow 分布。
两机制 welcome/car 均 0（同 near_strength
先例，机制留、factorial 登记），Eevee GPL
一行不抄。

转 display core 收敛（同二进制 factorial，
4 samples）：knee 0.85->0.7 core 5.23、->0.6
core 5.08/halo 6.84；core gain 0.15->0 core
5.01；组合 gain0+knee0.7 core 4.88、gain0+
knee0.6 core 4.74（bob 4.69）halo 6.84
bright 12.24 dark 28.14 mean (72.4,69.2,
63.0) MAE (28.49,28.00,28.86) 三通道全降；
gain0+knee0.5 core 4.56 下穿否决。定版
welcome display_core_gain 0、highlight_knee
0.6（car gain 0.5/knee 0 不变）；G 缺口
-1.6->-2.2、bright -0.07 小回退如实登记。
selftest core 225->226（elongate warp/负/
无 dir loud）。真编译真跑（SwiftShader 软件
Vulkan 非真 GPU，854x480，八线 selftest 全绿
core226 light53 deferred68 material139
probe133 volume226 post251 shader100，GPU/
CPU exact 100% max_byte_diff 1，bloom/
reflect 双 present 未削）：welcome 8 samples
mean (73.0,69.8,63.5)->(72.4,69.2,63.0) vs
bob (70.4,71.4,60.1)，core 5.39->4.68%
（bob 4.69）halo 6.94->6.84%（6.19）dark
28.17%（28.29），bright 12.32->12.25%
（14.95）小回退登记；car glow mean_added
精确 0 不变；坏 ICD exit3 loud BLOCKED 帧
mtime 不变。残余：bright -2.70（面板
偶极）、halo +0.65、G -2.2、centre body-
mirror 缺光、右部 env/地板缺光、LTC/真
GGX/envAtlas/GPU glare loud blocked、真
GPU 未验；eevee 帧只落 build/，不进
preview/台账，bob traced 唯一验收。

## bloom cap 部分守恒 + glow clamp 退补偿（线1，2027-01-02）

诊断先行（同树基线 4-sample 复现：welcome mean
(72.4,69.2,63.0) bright 12.24/core 4.74/halo
6.84/dark 28.14 vs bob traced (70.4,71.4,60.1)
14.95/4.69/6.19/28.29，MAE (28.49,28.00,28.86)，
G 缺口 -2.2）：4x4 网格 bright 缺口是空间偶极
（左列 r2/r3 eevee bright 20.5/19.5% vs bob 0，
c1 列 bob 57.5/26.3/19.2/15.8 vs eevee
14.6/14.8/3.2/8.3，面板位置偏移登记不追）；
直方图 96-128 带过剩、128-160 带缺（eevee
2.86%）；bloom redistribute_scale 顶 cap 2.000，
线性能量守恒投递被截。glow 中心 clamp inset
0.08 是右部 env/地板缺光的旧补偿，方向 env +
bounce + indirect 落地后右列 dG 已转正过剩
（col11-14 +10.8/+9.6/+13.4/+10.7），假峰在
收 MAE 税。

机制（真分布、Eevee GPL 一行不抄）：(1)
`bloom_glare` 新增 redistribute_cap 参数 +
`ComposeConfig.bloom_redistribute_cap` 逐场景
（welcome 2.2，car 保持默认 2.0；非正/非有限
loud，cap=1 无 lift、放宽 scale 上升负向探针
入 selftest core 226->227）；(2) welcome glow
clamp inset 0.08->0.03（中心回向真帧外投影），
bg_glow_strength 0.082->0.092 回补投递 teal
云；(3) compose CLI factorial arg13/14/15
（bloom cap/threshold/scale，-1=cfg）与
HB_EEVEE_SKIP_SIBLING_SELFTEST=1 筛选开关
（core 自测恒跑、跳过兄弟套件大声打印，筛选
数不作 probe 证据，定版全 probe 不跳）。

factorial（welcome 854x480，同二进制 A/B 筛选
2 samples，base bright 12.18/core 4.82/halo
6.86/dark 28.21、MAE (28.47,27.97,28.82)，
勿重试）：cap 单独 2.4/2.8/3.2 bright
12.73/13.26/13.81 但 core 5.12/5.43/5.77、
halo 7.21/7.79/8.28、MAE 全涨否决；
threshold 0.24 bright 12.39 core 4.88 MAE 全涨
否决；bloom scale 2.3 bright 12.61 core 5.04
halo 7.11 MAE 全涨否决；beam 0.5+glow 0.078 /
beam 0.15+glow 0.086 与基线逐数近同否决；
shoulder 0.68+knee 0.75 halo 5.22/MAE 降但
bright 11.91/dark 29.24 否决；shoulder
0.74+knee 0.5 halo 8.32 否决；glow 0.09 单独
halo 7.00 MAE 涨否决；clamp 0.04 单独 MAE
(28.03,27.34,28.30) 全降、带平、G 缺口扩大；
clamp 0+glow 0.095 MAE (27.81,26.90,27.86)
最低但 dark 28.82/halo 7.08；clamp 0+cap
2.2+glow 0.095 bright 12.55 dark 28.62；
定版 clamp 0.03+cap 2.2+glow 0.092 筛选格
bright 12.53/core 4.98/halo 7.13/dark 28.24、
mean (72.5,69.6,63.4) G 缺口 -1.8、MAE
(28.26,27.49,28.61) 三通道全降。

真编译真跑全 probe（SwiftShader 软件 Vulkan
非真 GPU，854x480，8 samples，selftest core
227、compose 八线全绿 core227 light53
deferred68 material144 probe135 volume230
post257 shader101，GPU/CPU exact 100%
max_byte_diff 1，bloom/reflect 双 present
未削，redistribute_scale 2.200、bloom
mean_added G 0.03329->0.03654、reflect
39379px；坏 ICD exit3 loud BLOCKED 帧 mtime
不变）：welcome mean (72.4,69.2,63.0)->
(72.6,69.6,63.5) vs bob (70.4,71.4,60.1)，
G 缺口 -2.2->-1.8、bright 12.25%->12.60%
（14.95）向 bob，MAE (28.27,27.51,28.64)
（2-sample 筛选格 MAE (28.47,27.97,28.82)->
(28.26,27.49,28.61) 三通道全降）；core
4.68%->4.86%（4.69）、halo 6.84%->7.11%
（6.19）回退如实登记，dark 28.21%（28.29）
近 bob。car 数值不变 mean (62.1,46.8,38.0)
bright 12.88/core 2.03/halo 4.91/dark 60.26，
glow mean_added 精确 0、bloom scale 1.299
未顶 cap。残余：bright -2.35（面板偶极）、
halo +0.92、core +0.17、G -1.8、centre
body-mirror 缺光、LTC/真 GGX/envAtlas/GPU
glare loud blocked、真 GPU 未验；eevee 帧只
落 build/，不进 preview/台账，bob traced
唯一验收。

## display 色度保持门控混合（线1，2027-01-02）

诊断先行（同树基线 2-sample 复现 bright
12.53/core 4.98/halo 7.13/dark 28.24、mean
(72.5,69.6,63.4)、MAE (28.26,27.49,28.61) vs
bob traced 14.95/4.69/6.19/28.29、(70.4,71.4,
60.1)）：饱和度系统性缺（bob lum 128-200 带
eevee 0.173 vs bob 0.299，96-128 带 0.373 vs
0.495），该带通道差 R +10.9/G -12.6——teal
面板被逐通道 ACES 肩部去饱和成暖灰（主导
通道压缩最重、弱通道追上），不是曝光问题，
全局曝光/洗白追数被禁且方向相反。

机制（真分布、Eevee GPL 一行不抄）：
`DisplayTransform.chroma_preserve`（[0,1]，
越界 loud）把逐通道肩部向亮度比形式混合
（ratio = x*f(lum)/lum，通道比保持、映射
亮度 f(lum) 精确），CPU film_accum 与 GPU
film GLSL（uChroma）同式；灰像素两式恒等、
k=0 逐位旧式、门控下暗 teal 逐位旧式，
入 selftest core 227->228。逐场景配置
`display_chroma_preserve`：welcome 0.5，
car 0（未做 car factorial 不外推）；compose
CLI factorial arg16。

factorial（welcome 854x480，同二进制 A/B
筛选 2 samples，勿重试）：无门控 k=0.25
halo 7.13->7.80、k=0.5 halo 8.48 否决（中调
teal 展宽把 80-96 推进已过剩的 96-128 带，
bright 仅 +0.06/+0.12）；故加高光门控
（post-gain lum knee 0.30/width 0.70
smoothstep，肩部斜率塌陷区才混合，中调
逐位不动）。门控 k=0.5：bright/core/halo/
dark 全不变（12.53/4.98/7.13/28.24），mean
(72.5,69.6,63.4)->(72.2,69.7,63.4) R/G 双向
bob，MAE R 28.26->27.97、B 不变、G
27.49->27.57 小回退登记；亮带饱和度
0.173->0.189（bob 0.299），该带 dR
+10.9->+8.2、dG -12.6->-11.8。门控 k=1.0
MAE R 27.66 更低但 G 27.66 回退更大，定版
k=0.5。k=0 与基线 PPM 逐位相同（负向探针）。

真编译真跑（SwiftShader 软件 Vulkan 非真
GPU，854x480，8 samples，八线自测全绿
core228 light53 deferred68 material144
probe135 volume230 post257 shader101，
GPU/CPU exact 100% max_byte_diff 1，
bloom mean_added G 0.03654、reflect
39379px 未削，坏 ICD exit3 loud BLOCKED
帧 mtime 不变）：welcome mean (72.6,69.6,
63.5)->(72.3,69.7,63.4) vs bob (70.4,71.4,
60.1)，G 缺口 -1.8->-1.7，bright/core/
halo/dark 全不变 12.60/4.86/7.11/28.21
（bob 14.95/4.69/6.19/28.29），MAE
(28.27,27.51,28.64)->(27.98,27.60,28.64)
R 降、G 小回退登记、B 不变。car k=0
与上一轮帧逐位相同。残余：bright -2.35（面板
偶极）、halo +0.92、core +0.17、G 缺口
约 -1.7、亮带饱和度仍缺 0.11、centre
body-mirror 缺光、LTC/真 GGX/envAtlas/GPU
glare loud blocked、真 GPU 未验；eevee 帧
只落 build/，不进 preview/台账，bob traced
唯一验收。

## planar 反射 gain 单源 + suppression 匹配 spread（线1 s36，2027-01-02）

诊断先行（同树同二进制 A/B 筛选 2 samples，
旧 spread 格 welcome mean (72.2,70.0,63.4)
bright 12.61/core 4.95/halo 9.05/dark 28.27、
MAE (27.85,27.57,28.61) vs bob traced
(70.4,71.4,60.1) 14.95/4.69/6.19/28.29；car
(61.5,46.3,37.5) 12.90/2.02/4.78/60.37、MAE
(33.73,25.55,21.88) vs bob (63.6,50.8,40.3)
15.81/2.63/7.91/62.21）：两个机制缺陷。
(1) planar 权重藏第二份 0.75（w=0.75*F）叠
apply gain 0.75，welcome 地板实际按 0.5625*F
反射而标定记录按 0.75 计价。(2) glossy spread
模糊预乘层后 apply 仍按本地全 w 压 diffuse：
镜像轮廓处反射能量已 spread 走（a_blur<<1）
diffuse 仍全压，轮廓暗缝；car 金属 reflector
w 大、该缝更重。

机制（Eevee GPL/BSL 一行不抄）：权重改纯
Schlick F（F0_eff=0.04+0.5r^2，grazing clamp
0.95 masking 界），gain 单源入 cfg（welcome
0.5625=旧标定乘积，raster blend 同值；car
raster stale 0.35 对齐 cfg 0.55）；
`glossy_blur_suppression` 模糊预乘层后
weight*=a_blur、层去预乘，apply =
lit*(1-w*a_blur)+gain*w*C_blur；reflector
mask 防 spread 落非地板 texel；compose CLI
factorial arg17 reflection_gain（0=塌陷探针）。

factorial 否决登记（勿重试）：gain 0.75 纯 F
welcome bright 13.70 向 bob 但 MAE
(29.50,29.42,30.49) 全涨、dark 26.69 远离、
G mean 过冲 +0.8（floor-left 面板偶极已 +29
过 bob，gain 抬升被偶极封顶）；贡献输运式
`glossy_blur_weighted`（C=w*a*Lr 与 S=w*a 同
模糊、落 w=0 texel）welcome MAE
(28.82,28.71,29.81) 全涨否决接线（函数+自测
保留登记），car 与 suppression 式近同。

真编译真跑（SwiftShader 软件 Vulkan 非真
GPU，854x480 2 samples 筛选、core selftest
230->235、GPU/CPU exact 100% max_byte_diff 1、
bloom mean_added G 0.03663 welcome / reflect
39379px、car reflect 153958px 双 present 未
削；全 probe 八线 selftest 全绿 core235
light53 deferred69 material151 probe147
volume235 post263 shader108，坏 ICD exit3
loud BLOCKED 帧 mtime 不变、gain0 塌陷
mean 72.3->69.7/dark 28.20->29.80）：
welcome (72.3,70.0,63.5)
bright 12.63/core 4.99/halo 9.06/dark 28.20、
MAE (27.92,27.65,28.70)，对旧 spread 格
MAE +0.07/+0.08/+0.09 小回退如实登记、G 缺口
-1.4 不变；car (62.1,46.8,38.0) bright
12.93/core 2.05/halo 4.80 向 bob、dark
59.43 远离登记、MAE (33.55,25.40,21.77)
三通道全降。残余：bright -2.32 面板偶极
（场景版本 skew 非 core）、halo +2.87、core
+0.30、G -1.4、top-right 蓝 +31.8、centre
body-mirror 仍暗（偶极封顶 gain）、LTC/真
GGX/envAtlas/GPU glare loud blocked、真 GPU
未验；eevee 帧只落 build/，不进 preview/台
账，bob traced 唯一验收。

## clearcoat 层衰减 + env share + 耦合（线1 s37，2027-01-02）

诊断先行（s36 帧 2-sample welcome mean
(72.3,70.0,63.5) bright 12.63/core 4.99/halo
9.06/dark 28.20、MAE (27.92,27.65,28.70) vs
bob traced (70.4,71.4,60.1) 14.95/4.69/6.19/
28.29；body 掩码 lum 101.5 vs bob 99.2、R
+8.2/G -0.3/B +9.6、47.5% body texel 落
96-128 halo 带）：coat 此前折入 reflection
bin 无层衰减（COMPOSE_BLOCKED 登记项）——base
diffuse/specular 穿 coat 不衰减、coat lobe 被
base/metal F0 染色、env 无 coat share、planar
反射层 shade_pixel 同缺。body clearcoat 0.6
掠射轮廓 F(0.2)~0.36 的反射份额从未扣 base。

机制（Eevee GPL/BSL 一行不抄）：新 lib 模块
`coat_layer`（COAT_F0 0.04 介电、COAT_ROUGHNESS
0.1 单源、Schlick 形供 lib 反射层）；compose
直射逐 sample base 衰减
(1-w*E_total(NoL))(1-w*E_total(NoV))（material
coat E_total 形）、coat lobe 介电 F0 + ms
recovery lobe、diffuse 下表面回耦合
1/(1-rho*w*sr)（白 diffuse 全 coat furnace）、
env 嵌套 share=w*E_total(NoV) 反射 env@coat
roughness 且 base env/bounce 出口衰减+耦合、
rect cap e_coat 改 E_total；反射层 shade_pixel
同式衰减/耦合（Schlick 近似登记）。cfg
coat_layer + compose CLI factorial arg18
（0=旧折叠形）；probe_planar_apply 语义拆
compose_indirect（1000 行上限）。Schlick E 入
compose 否决登记：与 E_total 近同（bright
12.40 vs 12.41），非过衰减主因，勿重试。

真编译真跑（SwiftShader 软件 Vulkan 非真
GPU，854x480 2 samples 筛选、同二进制
factorial、core selftest 235->240、GPU/CPU
exact 100% max_byte_diff 1 双场景、bloom/
reflect 双 present 未削 welcome bloom
mean_added G 0.03663->0.03659 reflect
39379px、car reflect 153958px）：welcome
coat-off (72.3,70.0,63.5) 12.63/4.99/9.06/
28.23 MAE (27.95,27.65,28.70) -> coat-on
(72.0,69.7,63.5) bright 12.41/core 4.99/halo
8.62/dark 28.26、MAE (28.04,27.68,28.66)：
halo/dark/mean R/body lum 101.4->99.8 向 bob，
bright -0.22 与 G 缺口 -1.4->-1.7、MAE R/G
小涨如实登记（标定此前补偿无 coat body，
不以全局 gain 追数）。car coat-off
(62.0,46.8,38.0) 12.93/2.05/4.80/59.44 MAE
(33.58,25.40,21.77) -> coat-on (60.2,47.5,
38.7) bright 13.01/core 2.07/halo 4.89/dark
59.59 向 bob、MAE R 32.69 降 G/B 25.93/22.29
涨登记。坏 ICD exit3 loud BLOCKED 帧 mtime
不变；全量八线 selftest 被他线 light WIP
（soft shadow per-sample）挡住登记，core
240 绿为筛选证据不冒充全 probe。残余：
bright -2.54 面板偶极、halo
+2.43、core +0.30、G -1.7、diffuse Fresnel
衰减仍 blocked、LTC/真 GGX/envAtlas/GPU
glare loud blocked、真 GPU 未验；eevee 帧只
落 build/，不进 preview/台账，bob traced
唯一验收。

## diffuse Fresnel 衰减 + 耦合 + env 出口（线1 s38，2027-01-02）

诊断先行（s37 帧 welcome halo 8.62% vs bob
6.19%、body texel 堆 96-128 带）：coat 已衰减
（s37），base specular 界面本身从未衰减 diffuse
（COMPOSE_BLOCKED 登记项）——diffuse 只有角度无关
的 glossy ramp + metallic kill；body 轮廓 ndv~0.2
界面 F~0.36 的反射份额从未扣 diffuse，轮廓
diffuse 高估 ~1/(1-F)。material bxdf eval 早已
执行 base_diffuse_attenuation+coupling，core
compose/shade_pixel 没接。另修 s37 遗留：
main.rt 漏 mod coat_layer（lib 绿 main root 红）；
welcome_scene 超 1000 行语义拆 welcome_shade
（re-export，API 不变，selftest 245 复绿）。

机制（Eevee GPL/BSL 一行不抄）：compose 直射逐
sample diffuse 乘 material env
base_diffuse_attenuation T_total(NoL)*T_total(NoV)
逐通道 + diffuse_coupling 下表面回耦合（白
diffuse furnace 精确）；env/bounce diffuse 出口乘
diffuse_env_factor T_total(NoV)*st × coupling；
反射层 shade_pixel 同式 Schlick 形（新 lib 模块
diffuse_fresnel，sr=0.085 注册近似）。cfg
diffuse_fresnel_mode + CLI factorial arg19
（0=旧 ramp only、1=Fresnel 叠 ramp、2=Fresnel
替 ramp）。mode2 否决登记：welcome halo
8.64->9.57、MAE 全涨（ramp 承载 floor glossy
抑制，Fresnel 单独不够，勿重试替 ramp）。

真编译真跑（SwiftShader 软件 Vulkan 非真 GPU，
854x480 2 samples 同二进制 factorial、core
selftest 240->245、GPU/CPU exact 100%
max_byte_diff 1、bloom mean_added G
0.03658->0.03630 welcome reflect 39379px、car
reflect 153958px 双 present 未削、坏 ICD exit3
loud BLOCKED 帧 mtime 不变）：welcome mode0
(71.9,69.7,63.4) 12.41/4.98/8.64/28.35 MAE
(28.07,27.68,28.65) -> mode1 (70.5,67.8,61.9)
bright 12.10/core 4.95/halo 5.87/dark 31.10 MAE
(28.34,27.72,27.96)：halo 8.64->5.87 向 bob
6.19（微过冲 -0.32）、mean R/B 向 bob、MAE B
降；bright -0.31、G 缺口 -1.7->-3.6、dark
+2.75、MAE R/G 小涨如实登记（标定此前补偿无
衰减 diffuse，不以全局 gain 追数）。car mode0
(60.1,47.5,38.6) 13.02/2.08/4.89/59.61 MAE
(32.77,25.97,22.32) -> mode1 (59.6,47.0,38.2)
13.01/2.07/4.88/60.16 向 bob dark、MAE 微涨
登记。mode0 与 s37 数小漂移（他线 WIP + post
AoExecParams thickness 0.5 接入 + shade_pixel
常开），factorial 同二进制内可比。全 probe 八线
selftest 被他线 WIP 编译挡住登记（light
gated_subdiv_terms 参数、post thickness 字段），
筛选口径 sibling SKIPPED 不冒充全 probe。残余：
bright -2.85 面板偶极、halo -0.32、core +0.26、
G -3.6、dark +2.81、base GGX ms lobe + sheen
层未接（COMPOSE_BLOCKED 更新）、LTC/真
GGX/envAtlas/GPU glare loud blocked、真 GPU
未验；eevee 帧只落 build/，不进 preview/台账，
bob traced 唯一验收。

## base GGX multiscatter 直射瓣 + rect cap E_total（线1 s39，2027-01-02）

诊断先行（基线复现 s38：welcome (70.5,67.8,61.9)
bright 12.10/core 4.95/halo 5.87/dark 31.10 MAE
(28.34,27.72,27.96) vs bob traced (70.4,71.4,60.1)
14.95/4.69/6.19/28.29，checksum 与 s38 同）：
COMPOSE_BLOCKED 登记项 base GGX ms lobe 未消费
——compose 直射 spec 只有 ggx_brdf 单散射，
roughness 0.25+ 的 masked share D(NoL)D(NoV)
被丢弃，而 diffuse 已付界面透射（s38）、coat
已回收自身 ms 瓣（s37），能量账单边。material
bxdf eval 早已执行 env ggx_ms_brdf，core 没接；
rect cap 界亦为单散射 LUT 份额，ms 瓣即使加入
也会被旧界截掉。量级预估小（welcome rough
0.25 sr~0.079、D_avg~0.012），不以 gain 凑数。

机制（Eevee GPL/BSL 一行不抄）：compose 直射逐
sample spec += material env ggx_ms_brdf(NoL,NoV,
rough,f0,1)（积分 D(NoL)*sr、光滑精确 0、coat
衰减同单散射瓣），rect cap 界改 E_total
（specular_albedo_total 逐通道）。cfg
base_ms_mode + CLI factorial arg20（0=旧单散射
精确 legacy、1=直射 ms+cap E_total、2=+env
specular share E_total 替点 Schlick）。mode2
否决登记：welcome MAE (28.36,27.73,27.97) 全
高于 mode1（spec_weight 标定按 Schlick 定价），
勿重试 env E_total 除非重标 spec_weight。

真编译真跑（SwiftShader 软件 Vulkan 非真 GPU，
854x480 2 samples 同二进制 factorial、core
selftest 245->246、终帧全八线 selftest 绿
core246 light55 deferred69 material159
probe150 volume237 post270 shader110、
GPU/CPU exact 100% max_byte_diff 1 双场景、
bloom mean_added G 0.03630->0.03631 welcome
reflect 39379px car reflect 153958px 双
present 未削、mode0 checksum 与基线精确一致、
坏 ICD exit3 loud BLOCKED 帧 mtime 不变）：
welcome mode0 12.10/4.95/5.87/31.10 -> mode1
bright 12.11/halo 5.89/dark 31.08 MAE
(28.34,27.71,27.96) body lum 95.9->96.1 向
bob 99.2（小步、如实）；car mode0
(59.6,47.0,38.2) 13.01/2.07/4.88/60.16 MAE
(32.85,26.00,22.33) -> mode1 (60.3,47.5,38.7)
bright 13.24/core 2.13/halo 4.95 向 bob
15.81/2.63/7.91，dark 59.79 与 MAE
(33.18,26.26,22.63) 回退登记（标定此前补偿
无 ms 车漆）。默认 mode1 双场景。残余：
bright -2.84 面板偶极、core +0.26、halo
-0.30、G -3.6、dark +2.79、sheen 无 GBuffer
通道、env share Schlick 形、反射 shade_pixel
Blinn 无 ms 瓣、LTC/envAtlas/GPU glare loud
blocked、真 GPU 未验；eevee 帧只落 build/，
不进 preview/台账，bob traced 唯一验收。

## shade_pixel env specular share（线1 s40，2027-01-02）

诊断先行（基线复现 s39：welcome (70.5,67.8,61.9)
bright 12.11/core 4.95/halo 5.89/dark 31.08、MAE
(28.34,27.71,27.96) vs bob traced (70.4,71.4,60.1)
14.95/4.69/6.19/28.29，checksum 与 s39 同）：compose
indirect 在主 GBuffer 计 env specular（Schlick
F(ndv) 金属 F0 染色 x 镜像方向 directional
env_specular x ENV_SPEC_SCALE 粗糙阻尼、coat share
嵌套 s37/s39），lib shade_pixel 层（双场景携带的
平面反射层 + executor welcome 光栅）只有 env/bounce
diffuse 出口（s38），env specular 全缺。反射层里
body 轮廓 ndv~0.2 的 F~0.36 env 份额从未入层，
而 diffuse 出口已付 (1-F)，能量账单边（同 s39
base ms 形态）。量级预估小（env tint ~0.13、
weight ~0.26、reflection gain 0.5625），不以 gain
凑数。

机制（Eevee GPL/BSL 一行不抄）：新 lib 模块
`env_specular`（ENV_SPEC_SCALE 单源迁入、compose
re-export 主/反射层同价；env_spec_weight 粗糙阻尼、
base_f0 金属染色、schlick_rgb、env_specular_term
base 份额穿 coat 衰减 + coat share 嵌套，与 compose
indirect 同式，E_total env share 维持 s39 mode2
否决）；shade_pixel_view 接入（镜像方向
env_specular@roughness + coat@COAT_ROUGHNESS）；
WelcomeScene.shade_env_spec + cfg
shade_env_spec_mode + CLI factorial arg21（0=旧
diffuse-exit-only 精确 legacy、1=默认双场景）。

真编译真跑（SwiftShader 软件 Vulkan 非真 GPU，
854x480 2 samples 同二进制 factorial、core
selftest 246->253（env_specular 6 + exec 负向探针
on>off）、GPU/CPU exact 100% max_byte_diff 1
双场景、mode0 welcome checksum 与基线精确一致、
car mode0 与 s39 数精确一致、坏 ICD exit3 loud
BLOCKED 帧 mtime 不变）：welcome mode0
12.11/4.95/5.89/31.08 -> mode1 (70.6,67.8,61.9)
bright/core/halo 不变、dark 31.06 向 bob、MAE
(28.33,27.71,27.97) R 降 B 微涨登记，bloom
mean_added G 0.03631 不变非零、reflect 39484px；
car mode0 (60.3,47.5,38.7) 13.24/2.13/4.95/
59.79 MAE (33.18,26.26,22.63) -> mode1
(60.5,47.7,38.8) bright 13.25 向 bob 15.81、
dark 59.66 远离 bob 62.21 登记、MAE
(33.05,26.19,22.57) 三通道全降，bloom
mean_added G 0.02792 不变非零、reflect 154221px。
全量八线 selftest 被他线 deferred WIP
（composite weights/identity）挡住登记，筛选口径
sibling SKIPPED 不冒充全 probe。残余：bright
-2.84 面板偶极、G -3.6、dark +2.77、sheen 无
GBuffer 通道、反射 shade_pixel Blinn 无 ms 瓣、
shade_pixel 金属 diffuse 分区未消费（env specular
已金属染色、diffuse kill 未接，登记）、LTC/
envAtlas/GPU glare loud blocked、真 GPU 未验；
eevee 帧只落 build/，不进 preview/台账，bob
traced 唯一验收。

## shade_pixel 金属分区（线1 s41，2027-01-02）

诊断先行：s40 登记残余「shade_pixel 金属 diffuse
分区未消费」——compose lighting/indirect 在主
GBuffer 以 (1 - metallic) kill diffuse、F0 以
albedo 染色，反射层 shade_pixel 两者皆无
（diffuse 未 kill + 直接 Blinn spec 灰 0.04），
金属漆在反射层散射它不可能散射的 diffuse
能量。welcome metallic=0，welcome 帧构造上
位不变（bright -2.84/G -3.6/dark +2.77 缺口
不因此节移动，如实登记）；car 漆面是可测臂。

机制（Eevee GPL/BSL 一行不抄）：shade_pixel_view
metallic 分区——env/bounce 与直接 diffuse 同乘
(1 - metallic)，直接 spec F0 走 env_specular
base_f0（metallic=0 精确 0.04、原式分组不变）；
WelcomeScene.shade_metal + cfg shade_metal_mode
+ CLI factorial arg22（0=旧式精确 legacy、
1=默认双场景）；COMPOSE_BLOCKED 同步更新。

真编译真跑：core selftest 253->254（金属红
G 通道 diffuse kill <0.7x legacy、metallic=0
双臂精确相等负向探针）。compose factorial
双场景被他线 WIP 挡住登记不冒充：首跑
deferred selftest slab occluder boxes 失败，
deferred 落码后 volume WIP 编译红
（reproject_coords/TemporalBlend basis），
post thickness_far 新字段未落码故 core 调用点
适配未入本节。car 帧效应未测、bloom/reflect
非零门未在本节复验，待他线落码后同二进制
factorial 补测。残余：bright -2.84 面板偶极、
G -3.6、dark +2.77、sheen 无 GBuffer 通道、
反射 shade_pixel Blinn 无 ms 瓣、LTC/
envAtlas/GPU glare loud blocked、真 GPU 未验
（SwiftShader 软件 Vulkan）；eevee 帧只落
build/，不进 preview/台账，bob traced
唯一验收。

## fog glow beam 质心 + 逐源投递能量守恒（线1 s45，2027-01-02）

诊断先行（同二进制 shift0 格逐数复现 s44 定版：
welcome mean (70.81,68.19,62.28) bright 12.24/
core 5.00/halo 5.86/dark 30.87、MAE
(28.35,27.69,28.06) vs bob traced (70.41,71.45,
60.06) 14.95/4.69/6.19/28.29；3x4 网格面板偶极
r0c0 core +34.25pp dG +7.5、r0c1 bright
-39.94pp dG -54.6，左列过亮、中心列缺光）：
in-scatter 云对称压在面板上，bob 云团沿光束向
主体延伸。beam 质心位移机制（fog_glow_beam_
shift）早先在 halo 过剩 regime 否决（cfg 0）；
s44 后 halo 已低于 bob、dark 过剩，regime 翻转
复测。裸 shift 0.15：bright 12.36、G 缺口
-3.26->-1.63、dark 29.36、偶极改善，但位移把
帧外云质量拖入帧内、投递能量虚增，mean R/B
过冲、MAE 全涨——质心移动是再分布不是新光源。

机制（Eevee GPL/BSL 一行不抄）：新 lib 模块
`glow_conserve`——逐源投递能量守恒：每个云源
以未位移孪生集为参照，零缓冲同深度门干跑测
投递亮度能量，strength 按 E_ref/E_src 重标后
真跑；gradient 不入测量、真跑全量一次。逐源
非全局：暖云在帧外、位移拖入质量远多于帧内
青云，全局标定会税青云偶极修复去付暖云过冲
（全局形实测 bright 12.18/halo 6.19/dark
30.00、MAE (28.86,28.35,28.75) 更差，否决
登记）。welcome cfg shift 0.15（frustum 质心
位），car shift 0/sigma 0 精确旧形。shift
0.075 臂 bright 12.26/halo 6.05/dark 30.49、
MAE 回退减半，登记不取（质心位取机制值不
按 MAE 调参）。同轮否决登记勿重试：chroma
gate 拆除（解析像素探针：surround teal
[0.02,0.16,0.12] 显示饱和度 per-channel
0.708 -> ratio 0.490、G 降 R 升，ungated 在
surround 反去饱和，gate 保留）；chroma k=1
gated 仅 G +0.36、bright 不动，cfg 保持 0.5；
glow clamp inset 0（MAE 降但 dark +0.69、G
缺口扩大）。

真编译真跑（SwiftShader 软件 Vulkan 非真 GPU，
854x480 2 samples 同二进制 factorial、全 probe
exit0 八线 selftest 全绿 core 265->268
light59 deferred69 material170 probe168
volume267 post308 shader119、GPU/CPU exact
100% max_byte_diff 1、bloom bright_px 22592/
halo_px 68436、reflect 39484px 双 present
未削、glow mean_added 与基线逐数同
(0.01231,0.01371,0.01262) 守恒实证、坏 ICD
exit3 loud BLOCKED 无假帧）：welcome 定版
mean (71.23,68.62,62.68) bright 12.28/core
5.00/halo 6.30/dark 30.10、MAE (28.78,27.99,
28.37)：bright/G 缺口 -2.83/dark/偶极
（r0c1 bright -38.58、dG -48.9；r0c0 dG
+3.0）向 bob，halo +0.11 微过、mean R/B 与
MAE 三通道回退如实登记（能量移入显示斜率
更高的中间调）。car 逐数不变 bright 13.48/
core 2.20/halo 5.02/dark 58.57。残余：bright
-2.67 面板偶极、core +0.31、G -2.83、dark
+1.81、sheen 无 GBuffer 通道、LTC/envAtlas/
GPU glare loud blocked、真 GPU 未验；eevee
帧只落 build/，不进 preview/台账，bob traced
唯一验收。

## blocked 残余（不注水）

- GPU shading/capture/postfx 步执行（deferred/background/volume/
  AO/forward/probe capture 的 GPU 面）：BLOCKED，`GpuStrict` 与
  `execute_plan` 均大声失败；当前 GPU 面只有 film
  accumulate/resolve/display，输入 combined 来自 CPU 参考场景。
- film GPU 面边界：>64 samples（融合循环上限）、scaled/panoramic
  GPU 算权重表、finished-viewport redisplay 均大声 BLOCKED；
  逐 sample ping-pong 累积纹理形态未做（融合单 draw 寄存器累积，
  数学同式，已如实标注）。
- AgX/Filmic view transform：未实现，Reinhard 参考不冒名
  （CPU/GPU 同口径）。
- depsgraph sync/object_sync 执行、light bake、viewport
  compositor 写：仍 BLOCKED（lib.rt `BLOCKED_FACES`）。
- CPU 场景是解析式参考场景（球/地面/盘/雾），不是 Eevee 材质/
  灯光/阴影着色；与 bob traced 无可比性，不进任何验收台账。
- welcome 着色是 CPU 光栅近似，不是 Eevee GPU 着色也不是
  bob 光追：无阴影、无 envAtlas 资产采样（方向性多 lobe IBL
  + 一次 bounce 解析近似，见上节）、
  area 灯矩形分层积分（LTC 解析式未做）、平面反射各向同性
  粗糙度模糊近似、bloom/背景辉光/
  vignette 为 CPU 近似面（GPU compositor 节点 blocked）、
  raycast 面未接 welcome 输入。量化对照是差异报告，
  不进相似度台账。
- 真 GPU（非 SwiftShader）帧率/驱动差异未验。

## s48 volumetric_fog 第三场景 + 网格阴影图（线1，2027-01-02）

用户指 volumetric_fog 例子上 eevee、car 头灯光束补齐。
fog_scene 解析（f4467a6c 已推）+ compose_fog 接线：真
VolumetricFogExample.glb hall（gen.ml pinned 拉取不进仓）、
point/spot/sun 三灯（sun 远点编码 power×dist²、cone
70/0.3 入 froxel）、sigma_ext 0.06、ambient 0 如实。
诊断：无网格阴影时地板全日照 mean 115.9/core 32.5 vs
bob fog 78.9/2.5；落 compose_shadow_map（512² CPU
光栅、PCF 3x3、cone 灯、lighting+froxel 共用）后地板
光柱池成立；sun 体积散射被 car beam range 16 清零
（sun 远点 40m），cfg.volume_beam_range 按场景（car 16
exact/fog 无界）后光柱条纹成立。定版 2-sample screening
（sibling selftest 超时 900s 登记，非 probe 证据）：
mean (79.8,77.6,75.0) bright 12.9/core 3.4/halo
13.2/dark 17.5 vs bob (78.9,72.4,67.0) 21.5/2.5/
5.2/28.9；bloom bright_px 25335 非零、volume delta
0.043 非零、bad ICD exit3 帧 md5 不变。welcome 逐数
复现 s47（71.26,68.72,62.77 bright 12.15 halo 6.16
dark 30.36，bloom bright_px 22472、reflect 39379px
非零）无回退。car 头灯：线3 s49 spot-only froxel 接线
联合落码，density->extinction 0.25x 标定（sigma 0.04
mean 40.5/bright 4.6/dark 71.3 vs bob 63.6/15.8/62.2，
sigma 0.01 mean 61.3/13.5/58.6）；beam 散射 delta
~0.00001 可忽略、光束条纹未成立如实登记（gain
0/2.67/8 皆然，additive 形同）。残余：fog 墙面
normal/base 纹理 unconsumed、红 point 体积散射+
cube 阴影、halo/dark 分布、TonyMcMapface/skybox；
welcome bright -2.80 面板偶极/G -2.73/dark +2.07
不变；真 GPU 未验，SwiftShader 软件 Vulkan，eevee
帧只落 build/，bob traced 唯一验收。
