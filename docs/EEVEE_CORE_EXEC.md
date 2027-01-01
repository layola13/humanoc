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
| `src/welcome_scene.rt` | 948 | welcome Extract 解析 + CPU 光栅/着色（平面反射） |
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
| `probe.ml` | 698 | CPU probe + GPU 构建链/运行/PPM 校验 + welcome/compose 对照（OCaml） |
| `src/compose.rt` | 595 | 合成编排契约：阶段表/blocked 登记/trace 状态机/delta 与帧量化（lib 内纯面） |
| `src/compose_stages.rt` | 991 | 各阶段 apply 面（只读复用 sibling hb_eevee_* 公开面；不进 lib） |
| `src/compose_main.rt` | 602 | 合成独立 root：八 crate 链接 + GPU film + trace/blocked 打印 |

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
velocity/focus 输入）、bloom/vignette、AgX/Filmic、
>64 samples。缺口大声登记，不假装执行。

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
  bob 光追：无阴影、无 envAtlas IBL 采样（仅 ambient 项）、
  area 灯为点光源近似、平面反射未模糊、无 bloom/vignette、
  背景无 softbox 辉光梯度、raycast/postfx 面未接 welcome
  输入。量化对照是差异报告，不进相似度台账。
- 真 GPU（非 SwiftShader）帧率/驱动差异未验。
