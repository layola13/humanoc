# EEVEE post CPU+GPU 执行面（线6，eevee 分支）

语义重实现（GPL 上游只读参考、一行不抄）。原 plan/math 面
（params/dof/film/ambient_occlusion/chain 等）不变，其上
CPU 真执行：DOF gather/scatter、TAA 历史重投影+clamp、
GTAO 式 AO 求值、motion blur tile-dilate gather；
再其上 GPU 真执行（下节）：自有 GLSL
经 hb_pc_spirv lowering、hb_gpu Vulkan fragment draw
（SwiftShader），readback 与 CPU 执行器逐像素对拍；
其上场景接线：bob traced welcome 真帧 + 解析重建场景
深度/法线过 GTAO→DOF→TAA 全链（下节）；再其上合成
全帧后期段：GTAO→composite→DOF→motion→bloom→
TAA→film 串成单一 post chain 入口消费合成帧
color+depth+velocity（末节）。
chain 集成 GPU pass（上游形态：渲染器缓冲/hiz/tile/
overscan/cryptomatte）仍全部 loud BLOCKED
（`chain::BLOCKED_REGISTRY` 8 项，理由已注明全帧链面）；
CPU/GPU 执行图不进 preview/台账，bob traced 唯一验收。

## 模块（crates/hb_eevee_post/src/）

| 文件 | 内容 |
|---|---|
| `image.rt` | 线性 RGB f64 图像、双线性采样、P6 PPM（gamma 1/2.2）、像素统计（mean/min/max/gradient energy、区域均值、MAE） |
| `exec_dof.rt` | DOF gather（fg/bg 分层）+ scatter（亮部 bokeh sprite） |
| `exec_taa.rt` | TAA 历史：运动矢量重投影 + 3×3 邻域盒 clamp + EMA 累积 + 深度遮挡重置 |
| `exec_ao.rt` | GTAO 式地平线扫描 AO（slice/step、距离 falloff、angle_bias） |
| `exec_scene.rt` | 合成场景、解析断言（23 项，进 selftest）、256×144 demo 出 PPM + 统计 |

入口：`ocaml -I tools crates/hb_eevee_post/exec.ml [out_dir]`
（默认 `build/eevee-post-exec/`，gitignored；Rattle `--unproved`，
std `.rti` 复用）。selftest：
`ocaml -I tools crates/hb_eevee_post/probe.ml`，121 → **144**
（+23 执行面断言）。

## 语义口径（与上游的异同，明说）

- **DOF**：CoC 为带符号像素半径（>0 背景、<0 前景、0 锐利，
  本 CPU 面约定）。Gather 权重 = 样本圆盘对中心像素的覆盖
  `clamp(|coc|-dist+0.5,0,1)`，黄金角螺旋核（默认半径 12、
  128 样本）；背景层排除前景样本，前景单独 gather 成层，
  alpha = 前景权重和 / 全覆盖权重和（实心前景 alpha=1、
  直边处 ≈0.5、边外软衰减）。Scatter 只处理
  `|coc| > scatter_coc_threshold`（上游硬编码 4.0）且亮度超
  `scatter_color_threshold` 的像素的超额部分，按 CoC 圆盘
  （blades≥3 时多边形，复用 `dof::circle_to_polygon_radius`）
  归一化泼洒：内部源能量守恒、边界裁剪。
- **TAA**：运动矢量为当前帧→上一帧像素偏移；历史双线性
  重投影后 clamp 进当前帧 3×3 邻域 min/max 盒（逐通道），
  故场景切换/遮挡后历史不可能离开当前帧局部色域。
  alpha = max(min_alpha=0.1, 1/(帧数+1))：静止场景先是精确
  滑动平均、后转 EMA。出帧或深度差超容差 → 重置（alpha=1）。
- **AO**：逐像素 slice 方向（复用
  `ambient_occlusion::slice_angle_turns` + 确定性像素噪声）
  双向步进位置缓冲，地平线仰角 = 切平面上高度角，距离
  falloff `1/(1+(d/distance)^2)` 衰减，`angle_bias` 展宽
  遮挡锥，可见度 = cos(地平线角) 逐 slice 平均。与上游差异：
  上游是 hiz 步进存地平线 bitmask、着色时对投影法线弧积分；
  本面直 march 位置缓冲、cos 可见度——是 GTAO 式近似，
  不是上游 bitmask 的等价复刻。

## 解析断言（exec_scene::run_exec_checks，23 项）

- DOF：常数图任意 CoC 场不变（MAE<1e-9）；锐利带内部恒等；
  梯度能量下降 >35%；前景向锐利带溢出、实心前景不透明；
  scatter 脉冲能量守恒（>99%）且峰值摊开（4.0→<0.5）；
  CoC 低于阈值不 scatter（负向探针）；参数非法 loud。
- TAA：静止噪声 32 帧 MAE 单调下降且 <首帧 35%；
  平移场景重投影 MAE < 无重投影 60%（关 clamp 隔离变量：
  开 clamp 时邻域盒已替无重投影兜底，实测比值 ~0.65；
  关 clamp 隔离后 ~0.22）；场景切换 clamp 后一帧精确归零、
  关 clamp 残影 MAE>0.5（负向探针）；深度跳变全帧重置。
- AO：平面 AO>0.999 且零遮挡像素；墙角折线比墙面暗 >0.08、
  min<0.87、均值合理、离折线单调恢复；strength=0 关闭；
  angle_bias 单调；参数非法 loud。

## Demo 实测（256×144，2027-01-01）

```
dof: grad_energy 0.036226 -> 0.005719  mean_lum 0.5362 -> 0.5287  max_lum 3.642 -> 1.071
dof: fg=12288 bg=12288 sharp=12288 scatter_sources=116 scatter_energy 306.4395 -> 306.4395
dof: bg_band_mean 0.4804 -> 0.5203  sharp_band_mean 0.6570 -> 0.6570  fg_band_mean 0.4968 -> 0.4968
taa mae vs clean: f1=0.07455 f2=0.04851 f4=0.03367 f8=0.02389 f16=0.01863 f32=0.01722
taa: grad_energy input 0.015046 -> output 0.001062
ao: mean 0.9799 min 0.8132 max 0.9995 occluded_px 14935 crease 0.8872 wall 0.9977
ao: albedo_mean_lum 0.6942 -> shaded 0.6803
```

产物 PPM（build/eevee-post-exec/）：dof_input/output、
taa_input/output、ao_albedo/output/map。目检：背景棋盘虚化
+bokeh 光斑可辨、锐利条纹带清晰、前景色块边缘软溢出；
TAA 输出噪声基本消除；AO 折线/地面交界暗角可辨。
TAA reset=144/帧 = 最右一列（mv=+1 出帧），非异常。

## GPU 执行面（2027-01-01，fragment 真 draw）

模块（`crates/hb_eevee_post/src/`，独立 root 不进 lib/main，
CPU crate 仍 core,std、hb_cli 不链 libvulkan；extern 只在
hb_gpu::sys）：

| 文件 | 内容 |
|---|---|
| `gpu_shaders.rt` | 自有 GLSL（GPL 一行不抄）：全屏 vertex + DOF/TAA/AO/AO-composite/film fragment，texelFetch 精确取样，uniform 三 vec4；hb_pc_spirv lowering，子集外 loud |
| `gpu_pass.rt` | 通用 pass runner：上传 sampled image、descriptor/pipeline、RGBA16F attachment draw、readback、输出图可作下 pass 输入（TAA ping-pong GPU 常驻）；half 编解码 |
| `gpu_scene.rt` | 合成场景 + CPU/GPU 对拍指标（MAE/max/梯度能量）+ 断言收集 |
| `gpu_run.rt` | 合成 pass 编排（DOF/TAA/AO/film 对拍）与断言、证据 PPM/report |
| `frame_png.rt` | 自有 DEFLATE inflate + PNG unfilter（8bit 灰/RGB/RGBA、非隔行，其余 loud），sRGB→linear |
| `welcome_scene.rt` | welcome 场景解析重建：相机/圆角立方 SDF/地板/softbox OBB raycast → depth/CoC/view pos+normal/class 掩膜 |
| `gpu_chain.rt` | 合成全帧 post chain 单入口：color+depth（+pos/normal）→ GTAO→composite→DOF（CoC 从 depth 派生）→TAA→film 累积/resolve，来源 loud 守卫 |
| `gpu_welcome.rt` | welcome 场景接线：解析缓冲对齐 + 分段区域指标 + 对 traced 量化（基线对照）与断言，chain 机制在 gpu_chain |
| `gpu_main.rt` + `gpu.ml` | 独立二进制 root + OCaml 驱动（imports/image/link 链、std .rti、ICD pin SwiftShader、exit 3 = BLOCKED） |

入口：`ocaml -I tools crates/hb_eevee_post/gpu.ml [out_dir]
[welcome_png]`（默认证据 `build/eevee-post-gpu-evidence/`，
welcome_png 默认 `preview/png/playcanvas_welcome.png`，
二进制 `build/eevee-post-gpu`，中间物
`build/eevee-post-gpu-obj/`，均 gitignored、不进 preview/）。

语义与 CPU 执行器同公式同参数对拍：DOF 128×72
（max_radius 8、64 样本；scatter 为 CPU splat 的逆 gather
形：源盘覆盖求和、盘像素数归一，圆盘 only）；TAA 96×54
16 帧历史 ping-pong（alpha 通道带上一帧深度）+ 场景切换
探针（运动 1.5,0.5、clamp 开/关、右半深度遮挡重置）；
AO 128×72 墙角+平面（位置/法线 RGBA32F，hash/slice 公式
与 CPU 同）。输入 RGBA16F/R32F 上传，输出 RGBA16F
readback，故对拍容差含 half 量化。

合成对拍实测（SwiftShader Device (Subzero)，loader
1.3.275，SPIR-V words vertex 205 / dof 2788（含 scatter
enable 门）/ taa 1600 / ao 1878 / ao_composite 370；
合成面 20 draws，含 welcome 链共 30 draws、34/34 checks）：

```
dof gpu-vs-cpu mae=0.000090 max=0.001070 grad in=0.036998 gpu=0.011993 cpu=0.011997 sharp_mae=0.000070 scatter_sources=22 energy 58.1178->58.1178
taa 16f gpu-vs-cpu mae=0.000183 max=0.001077 mae-vs-clean first=0.073453 cpu=0.017665 gpu=0.017664
taa-cut clamp gpu-vs-cpu mae=0.000025 max=0.000049 no-clamp mae=0.000236 mean_lum clamp=0.1992 no-clamp=1.1685 depth-reset mae=0.000024
ao-corner gpu-vs-cpu mae=0.001099 max=0.052255 mean gpu=0.9801 cpu=0.9803 min gpu=0.8359 cpu=0.8301 occluded_cpu=4390 argmax=(64,69) gpu=0.8823 cpu=0.8301
ao-flat gpu-vs-cpu mae=0.000000 max=0.000000 mean gpu=1.0000 cpu=1.0000 min gpu=1.0000 cpu=1.0000 occluded_cpu=0
```

AO max 为折线 kink 单像素（f32 slice 方向跨 march 样本
界），MAE 为主判据、max<0.06 为 sanity bound，argmax 入
报告。目检：DOF 背景棋盘虚化+bokeh 圆盘、锐利条纹清晰、
前景色块软边；AO 折线/地面交界暗线可辨（ao 0.83..1，
图淡属实）。负向探针：compute-stage lowering 仍 loud
BLOCKED（断言内）、DOF polygon blades 登记 CPU-only、
clamp 关时残影均值亮度 1.1685 vs 开 0.1992。
CPU selftest 回归 144 不变。

## Welcome 场景接线（2027-01-01，真帧+真深度对照）

输入分工明说：**color 是真帧**——bob traced
`preview/png/playcanvas_welcome.png`（854×480，frame_png
解码 sRGB→linear）；**depth/position/normal 是解析重建**
——welcome_scene 按示例声明常数 raycast（相机
0.85,-3.6,1.25→-0.12,0,0.48 fov34、圆角立方中心
(0,0,0.48) 半边 0.5 圆角 0.18 SDF、地板 z=0、softbox
OBB），不是渲染器 GBuffer（bob/eevee 尚无 depth/motion
缓冲出口，BLOCKED 见下）。对齐量化不假设：解析立方掩膜
52792px vs traced 橙色掩膜 37229px，IoU 0.6444、
orange_recall 0.9476（IoU 受橙色阈值漏检立方阴影面/
眼睛/logo 限制，recall 证明掩膜盖住主体；深度图目检
立方/softbox 位置与 traced 吻合）。class 计数
bg 95022 / cube 52792 / floor 249572 / softbox 12534；
CoC fg 94004 / sharp 65159 / bg 250757（focus 3.45、
coc=clamp(8(1-focus/depth),±5)，立方前脸 ≈-0.4px 锐、
softbox ≈+3.6px、背景/近地板 ±5px cap）。

链（全 854×480，pass 间 GPU 常驻传递，10 draws）：
GTAO（slice4/step12/radius48px/distance0.9）→ AO
composite（color×ao 新 fragment）→ DOF gather
（64 样本、max_radius 5；scatter 先 CPU 数源：LDR traced
max_lum 0.9994、lum>1 且 |coc|>3 源 = 0，故
scatter_enable=0 关断并登记，HDR scatter 在 LDR 帧上
无超额可泼）→ TAA 8 帧亚像素 jitter 累积（jitter 帧为
DOF 帧双线性重采样 + hash 噪声 0.01、motion 向量精确
= cur-prev jitter、depth=场景深度；渲染器 jitter/motion
缓冲 BLOCKED，双线性重采样低估真点采样锯齿，明说）。

实测（SwiftShader，34/34 checks 含本链 13 项）：

```
welcome-post: traced mean_lum=0.1164 grad=0.000329 IoU=0.6444 orange_recall=0.9476
welcome-post: gtao mean=0.9915 min=0.7661 contact_floor=0.9646 open_floor=0.9988 cube_bottom=0.8875 cube=0.9857 corner_gap=0.0342
welcome-post: ao-composite vs traced mae=0.000785 mean_lum ratio=0.9933
welcome-post: dof mae cube=0.003732 cube_interior=0.000624 softbox=0.002852 bg+softbox=0.003273 floor=0.002544 grad 0.000327->0.000169
welcome-post: taa 8f jitter_mae=0.005627 shimmer=0.007977 taa_mae=0.001768 grad ref=0.000169 jitter=0.000205 taa=0.000116
welcome-post: final vs bob-traced mae=0.004540 psnr_lum=33.48dB mean_lum ratio=0.9934 grad ratio=0.3538
```

判读：AO 角落成立——接触环带地板（立方 footprint 外
0.35 内，n=24334）0.9646 vs 开阔地板 0.9988（gap
0.0342），立方底带 0.8875 vs 立方均值 0.9857；但
traced 已含光追 GI/阴影，GTAO 叠加是二次压暗
（composite 均值亮度 -0.67%），不宣称优于 traced。
DOF 主体锐（内缩区 MAE 0.000624 ≪ softbox 0.002852，
全立方 0.003732 主要为轮廓渗色）背景虚（梯度能量
-48%）。TAA 锯齿/闪烁：jitter 单帧 MAE 0.005627、
帧间 shimmer 0.007977 → 累积后 0.001768（-69% vs
单帧），梯度能量 jitter 0.000205（噪声抬升）→ TAA
0.000116。终帧 vs traced MAE 0.00454、PSNR 33.48dB、
均值亮度比 0.9934、梯度比 0.3538（DOF+TAA 平滑的
代价，量化登记非验收）。目检终帧：立方锐利、softbox/
背景虚化、立方下接触暗角可辨、地平线无 AO 细线
（背景壳 depth30 在地板 cap25 之后，修过倒置伪影）。
证据 PPM（build/eevee-post-gpu-evidence/）：
welcome-post-{traced,ao-map,ao-composite,dof,final,
depth,coc,diff-x4}.ppm，不进 preview/台账。负向探针：
welcome PNG 缺失 loud exit1、320×180 错尺寸 loud
exit1（854×480 规格守卫）。

## 合成全帧后期段 post chain（2027-01-01，五段串联）

单一入口 `gpu_chain::run_post_chain` 消费合成帧
color + depth（+ view position/normal 供 GTAO），
854×480 全程 GPU 常驻串联五段：GTAO → AO composite
→ DOF（CoC 由 chain 内从 depth 派生，不再吃预计算
CoC）→ TAA 8 帧 jitter 历史累积 → film 加权累积 +
resolve（新 fragment，SPIR-V 732w）。welcome 接线
（gpu_welcome）只剩场景知识：解析缓冲对齐（IoU）、
分段区域指标、对 traced 量化；chain 机制与场景解耦，
真渲染器帧到位时只换输入来源、chain 不变。

film 语义明说：上游 film 累积与 TAA 历史整流是同一
film 系统的两种模式、不是两次串联累积；本链按
GTAO/composite/DOF/TAA/film 段序串联，film 累积
TAA 输出流（样本0=首 jitter 帧、样本k=TAA 第 k 帧
状态），权重 = `film::film_filter_weight`（filter
radius 1.5 = FilmParams 默认，jitter 偏移处求值，
权重和 4.6415），resolve = 归一化 × exposure
（2^exposure，welcome exposure=0 恒等）+ mist 值
pass 入 alpha（`film::mist_factor` 语义，mist 不混入
rgb；mist_start=2.5/distance=10 为探针参数，welcome
场景未声明 mist）。双重累积的早期样本偏置量化登记
（下），不隐藏。合成面新增 film 对拍（96×54，8 样本
+0.5EV + 定深 mist）：GPU-vs-CPU MAE 0.000265、
max 0.002025、mist 0.2500=期望、收敛 0.0735→0.0257。

来源 loud 守卫进代码：`PostChainParams.depth_source/
jitter_source` 声明 `RendererGBuffer`/`RendererSamples`
时 `validate_post_chain` 直接 BLOCKED 报错（负向探针
2 项进 checks），不静默降级模拟；现用
`AnalyticReconstruction`（解析深度）+
`ResampleSimulated`（双线性重采样 jitter）如实命名。

实测（SwiftShader，46/46 checks、48 draws，chain 本身
19 draws = GTAO1+composite1+DOF1+TAA7+film 累积8+
resolve1；CPU selftest 144 不变）：

```
post-chain: gtao mean=0.9915 min=0.7661 scatter_sources=0 jitter_mae_vs_dof=0.005627 shimmer=0.007977 taa_mae_vs_dof=0.001768 film_weight_sum=4.6406 (expected 4.6415) mist_mean=0.4347 mist_range=[0,1] draws=19
welcome-post: chain coc-from-depth mae=0.000000000
welcome-post: taa-stage vs bob-traced mae=0.004540 psnr_lum=33.48dB (baseline mae=0.004540 psnr=33.48dB, delta mae -0.000000)
welcome-post: film-final vs bob-traced mae=0.004681 psnr_lum=33.80dB mean_lum ratio=0.9928 grad ratio=0.3951 film_vs_taa_mae=0.001859 mist mean=0.4347 cube=0.0828 bg+softbox=0.9267
film 8f gpu-vs-cpu mae=0.000265 max=0.002025 weight_sum=4.6415 mae-vs-clean first=0.073453 gpu=0.025690 mist mean=0.2500 expected=0.2500
```

判读：chain 重构精确——TAA 段 MAE/PSNR 与上轮基线
0.004540/33.48dB 逐位复现（delta -0.000000，断言
|delta|<0.0005），GTAO/composite/DOF 区域数与上轮
全同（接触环 0.9646 vs 开阔 0.9988、DOF 内缩
0.000624 等）。film 终帧 vs traced MAE 0.004681
（基线 +0.000141，早期样本偏置的代价）但 PSNR
33.80dB（+0.32dB，大误差/噪声被加权平均压低）、
梯度比 0.3951（TAA 段 0.3538，过平滑减轻）、均值
亮度比 0.9928——MAE 与 PSNR 方向相反，如实并报，
不挑好看的。mist 值 pass 深度有序（立方 0.0828 vs
bg+softbox 0.9267，均值 0.4347）。目检终帧：立方锐、
softbox/背景虚、接触暗角可辨；mist 图立方暗、背景
白、地板渐变、softbox 灰，深度序成立。证据 PPM
新增 welcome-post-{taa,mist}.ppm 与 film 合成三图，
仍只进 build/。负向探针：welcome PNG 缺失 loud
exit1（复验）、renderer 来源声明 BLOCKED（上）。

## Bloom + 真 deferred GBuffer provenance（2027-01-01）

用户优先项 bloom 真 pass 入链，段序更新为 GTAO →
composite → DOF → **bloom** → TAA → film（chain
35 draws/链）。bloom：软阈值（threshold 0.8/knee
0.5，`params::bloom_threshold_factor` CPU 镜像 +
GLSL 同式）2×2 downsample → 3 级 plain downsample
（427×240→214×120→107×60→54×30）→ 每级可分离
9-tap 二项 blur H/V → 每级双线性 upsample-add
composite（权重 0.4/0.3/0.2/0.1 × intensity）。
intensity=0.5 为 LDR traced 帧探针值明说（上游
0.05 假设 HDR radiance≫1；本帧 max_lum 0.9994）。
新 GLSL fragment lowering 真 draw（SwiftShader）。

GBuffer provenance 攻坚：post chain 新增第二条
welcome 链消费 **hb_eevee_deferred 真 raster
GBuffer**（只读复用其 build 产物契约，勿改他线）：
`build/eevee-deferred-welcome-{depth,normal}.ppm`
+ stats txt，`gbuffer_artifact` 解码（depth
byte=round((1-depth01)*255)，depth01 线性
near0.5/far80；normal (n+1)/2、deferred z-forward
翻 post z-toward-camera；pos 由 focal 785px 重建）。
来源守卫：`DepthSource::RendererGBuffer` 须带
provenance 描述符（coverage + depth quant step）
否则 validate loud BLOCKED（负向探针保留）；产物
缺失 loud BLOCKED exit3、无解析回退（负向探针
实测）。velocity/jitter 真来源：静态相机/场景下
`velocity::camera_has_motion` 判定几何 velocity
恒 0（真值，非模拟），TAA motion = jitter delta；
jitter 偏移来自 `film::pixel_jitter`（filter
radius 1.5）+ Halton(2,3) FILTER rng 的 film
sample 表。仍 BLOCKED：renderer 重渲染 jittered
color（deferred 二进制无 jitter 输入；双线性
重采样低估锯齿，nearest 点采样亚像素偏移恒等
实测 jitter_mae=0 故不用）、float GBuffer dump
（现 8bit 证据编码）、moving-camera velocity
prepass。

实测（SwiftShader，59/59 checks、99 draws；CPU
selftest 144→155，+8 GBuffer 契约 +3 bloom）：

```
gbuffer-post: coverage=0.8063 depth_coverage=0.8063 stats_coverage=0.8063 depth_levels=88 depth_covered=[2.371,51.006]m depth_quant_step=0.3118m
gbuffer-post: vs analytic covered-nonbg n=314898 depth_mae=0.1362m depth_bias=-0.0202m normal_mean_dot=0.9668
welcome-post: bloom vs bob-traced mae=0.006016 psnr=32.35dB mean_delta_lum=+0.003887 max_delta_lum=0.096029 (dof mae=0.003445)
gbuffer-post: gtao mean=0.8845 min=0.4443 contact=0.8049 open=0.8764 corner_gap=+0.0715
gbuffer-post: vs bob-traced ao-composite mae=0.009780/31.49dB dof 0.012136/29.08 bloom 0.012739/29.18 taa 0.013559/28.94 film 0.013250/29.12
welcome-post: film-final mae=0.007109 psnr=32.21dB mean_lum ratio=1.0262 (pre-bloom 0.004681/33.80dB)
```

判读如实：coverage 与生产方 header 计数逐位
吻合（0.8063），depth MAE 0.136m < 半量化步长
0.156m、法线 dot 0.967，provenance 真且对齐。
但 8bit depth 量化步长 0.312m 造成深度台阶，
GTAO 误遮挡（mean 0.8845 vs 解析链 0.9915、
min 0.4443），同参不调参掩盖，GBuffer 链 film
MAE 0.013250/29.12dB 差于解析链 0.007109/
32.21dB——真来源、量化代价量化登记，float
dump 到位只换解码器。bloom 可测辉光（mean
+0.0039、max +0.096，softbox/logo 高光区），但
traced 已含光追辉光，bloom 叠加使 MAE 变差
（dof 0.003445→bloom 0.006016），不宣称优于
traced；pre-bloom TAA 基线 0.004540 只作 delta
参照、精确复现不再声称。证据 PPM 新增
welcome-post-bloom、gbuffer-post-{ao-map,
ao-composite,dof,bloom,taa,final,depth,diff-x4}，
只进 build/。

## Motion blur 真执行入链（2027-01-01）

blocked 清单中 motion blur 一项做实：段序更新为
GTAO → composite → DOF → **motion blur** → bloom →
TAA → film（chain 36 draws/链）。执行面三件：
`exec_motion.rt` CPU 执行器（tile flatten 32px 取
最大速度向量 → 3×3 tile dilate 搜索运动 →
17 tap directional gather，复用
`motion_blur::clamp_motion/dir_compare`，深度/扩散
交叉权重 + 残差中心权重=背景时间份额，公式与
口径见文件头）；`gpu_shaders` MOTION fragment
（SPIR-V 2034w，自有 GLSL，dilate 在 shader 内
3×3 tile 循环，gather 与 CPU 同式）；
`gpu_motion.rt` 段编排（flatten CPU、velocity+
depth 与 tile 纹理上传、1 draw、GPU 常驻喂 bloom）。

口径明说：velocity = 快门期位移 px、中心快门
（单向量，上游 prev/next 对的线性等价，方向门按
tap 侧符号求值）；depth 为米制视距，
depth_scale=2.0/m（上游默认 100 假设归一化深度，
米制下会饱和，明说不用）；gather 是近似不是快门
积分（上游 shutter-step 重渲染仍 BLOCKED）。
来源守卫 `MotionSource`：`StaticZero`（静态真零，
非零场声明 loud 报错）、`AnalyticObjectProbe`
（声明式探针）、`RendererVelocity` loud BLOCKED
（无 velocity prepass 出口）；探针声明配零场同样
loud。负向探针 2 项进 checks。

实测（SwiftShader，72/72 checks、103 draws；CPU
selftest 155→165，+10 motion 解析断言：双侧条纹
衰减、远场恒等、零速恒等、常数不变、方向门、
深度强弱、非法 loud）：

```
motion 128x64 gpu-vs-cpu mae=0.000021 max=0.000293 moving_px=512 active_tiles=4/8 streak left=0.3499 right=0.3499 far=0.0500 cpu mae_vs_input=0.021875 max_delta=0.4000
welcome-post: motion probe cube +24px/shutter moving_px=52792 (cube_px=52792) active_tiles=63/405 mae_vs_dof=0.002519 max_delta_lum=0.3589 vs bob-traced mae=0.005514 psnr_lum=32.02dB (dof mae=0.003445 psnr=34.04dB)
welcome-post: film-final mae=0.008362 psnr=31.10dB (pre-motion 0.007109/32.21dB)
gbuffer-post: motion static-zero identity mae_vs_dof=0.000000 moving_px=0; film-final mae=0.013250 psnr=29.12dB (unchanged)
```

判读如实：analytic 链 cube 类 +24px/快门是声明
探针（traced welcome 本身静态），条纹使 vs bob
MAE 变差（DOF 段 0.003445→motion 段 0.005514、
PSNR 34.04→32.02dB，终帧 0.007109→0.008362）——
这是探针代价的量化，不宣称优于 traced；价值在
gather 真执行（GPU/CPU MAE 2.1e-5、条纹双侧
0.3499 对称、远场恒等）。目检 welcome-post-motion：
立方左右缘水平条纹、眼睛横向微糊、softbox/地板
不动；合成图双侧梯度条纹对称。gbuffer 链静态
真零速度 motion 段精确恒等（mae_vs_dof=0），
其余段数字与上轮逐位不变（film 0.013250/29.12dB），
证明新段零速不扰动既有链。证据 PPM 新增
welcome-post-motion、gbuffer-post-motion、
eevee-post-gpu-motion-{input,output,cpu}，只进
build/。残余 BLOCKED：renderer velocity prepass
（moving camera/object 真速度场）、上游 compute
flatten/dilate 形态、shutter-step 场景重渲染、
prev/next 双向量（panoramic wrap 执行面后节
已做）。

## film ratio double-count 真修 + AgX 真执行（2027-01-01）

根因分解（welcome，additive 旧形）：traced mean_lum
0.1164，bloom mean_delta 0.015475 = +13.3%，其中
core 像素（lum≥0.70，14655px）core_mean_delta
0.3448 贡献 0.0123/0.0155 ≈ 80%——底图已是
display-referred（bob 已 tonemap、已含辉光），
additive 合成在已近白的核上重复加光，film ratio
1.1258、MAE 0.018530/23.23dB。降 intensity 是
被 factorial 否定的杠杆（core/halo 同降、回
bloom=0 形），不走。

真修：合成按 color provenance 分形
（`params::BloomComposite`）。scene-linear HDR
用 Additive（+ 下游 AgX 收肩，Blender 序）；
display-referred LDR 用 ScreenDisplay：
`out = base + glow*(1-clamp(base,0,1))` 逐通道
（screen blend 形），白核不再创能、暗部 halo
全保留。金字塔/threshold 0.62/knee 0.08/
intensity 0.21/scatter 0.55/levels 6 全不变；
glow 场单独 pass 量化并按旧 additive 数设门
（防修没），合成 delta 与 film ratio 按新实测
设门。additive-on-display 与 AgX-on-display 在
validate loud BLOCKED（负向探针进 checks），
chain 参数显式声明 `color_display_referred`。

实测（SwiftShader 软件 Vulkan，854×480，101/101
checks、134 draws；CPU selftest 171→176）：

```
welcome bloom glow_mean=0.015476 glow_max=0.3995 glow_core=0.3448 retention=0.9310 (unchanged)
welcome bloom composited mean_delta=0.002938 max=0.0900 halo=23989 strong=5218 core_mean=0.0351
welcome film-final mae=0.007501 psnr=31.59dB ratio=1.0180 (additive 0.018530/23.23dB/1.1258)
gbuffer bloom glow_mean=0.013277 glow_core=0.3395 composited mean_delta=0.002475 halo=20023
gbuffer film-final mae=0.012209 psnr=29.62dB ratio=0.9311 (additive 0.020342/23.74dB/1.0239)
factorial additive-ctl mean=0.015476 halo=26521 core=0.3448 noncore=0.003147
factorial shipped(screen) mean=0.002938 halo=23993 core=0.0351 noncore=0.001685
```

判读：mean delta 去 81%、core 过剩去 90%，halo
足迹保留 90%（23993/26521）、noncore wash 保留
54%——bloom 没修没，去的是不可见的白核过剩。
film ratio 门 [0.75,1.15]→welcome [0.90,1.06]、
gbuffer [0.85,1.06]（gbuffer ratio 0.9311 的
下偏来自 8bit depth GTAO 误遮挡，登记残余）；
残余 welcome +1.8% = halo wash + motion 探针
代价。证据 PPM 同前只进 build/。

AgX 真执行（`view_transform.rt` CPU +
`gpu_shaders` VIEW fragment + `gpu_view` 合成
探针，chain film resolve 后可选 pass，scene-
linear 才允许）：inset 矩阵→log2 窗口
[-12.47393,4.026069]EV→sigmoid 多项式→outset
（公开 AgX 常量、自有代码，GPL/OCIO 一行不抄）。
合成 HDR 160×90（中性 ramp 0..16 + 饱和
R8/G4/B2/橙块）GPU-vs-CPU MAE 0.000081、
max 0.000230；ramp_out 0→0、0.18→0.4968、
1→0.7870、8→0.9707、16→0.9979（单调、有界、
肩压缩）；红 8→(1.0000,0.5918,0.5918) 高光
去饱和不剪纯红；+1EV 中灰 0.4967→0.6211。
负向探针：AgX/additive-on-display BLOCKED、
NaN/Inf loud。残余：无 scene-linear HDR welcome
输入（bob/deferred 无 HDR 出口），AgX 链内
pass 已接但 welcome 不启用（启用即 BLOCKED，
如实）；temporal bloom 见后节。

## Filmic view transform 真执行（2027-01-01）

残余清单 Filmic 一项做实：`ViewTransform::Filmic`
入枚举，CPU `view_transform::filmic_rgb/image`
+ GPU VIEW fragment mode=1（u.a.w，0=AgX
1=Filmic，SPIR-V 1516w）+ chain film resolve
后可选 pass（scene-linear 才允许）三处同式。
形态明说：经典 Hable 有理 filmic 算子（公开
常量 A=0.15 B=0.50 C=0.10 D=0.20 E=0.02
F=0.30、exposure bias 2.0、white 11.2 归一，
自有代码）——**不是 Blender OCIO Filmic
config/LUT/look**，OCIO 精确形与 look 配置面
仍 BLOCKED，不冒充。逐通道有理曲线：硬白点
（scene ≥ white/2=5.6 钳 1）+ 饱和色保色相
（无 inset/outset 去饱和），与 AgX 的软渐近
+ 高光去饱和形成可量化对照，同 HDR 合成帧
（160×90 ramp 0..16 + 饱和块）双 pass 对拍。

实测（SwiftShader 软件 Vulkan，107/107 checks、
135 draws；CPU selftest 176→178）：

```
agx    gpu-vs-cpu mae=0.000081 max=0.000230 ramp 0.18->0.4968 1->0.7870 8->0.9707 16->0.9979 red8=(1.0000,0.5918,0.5918) midgray 0EV=0.4967 +1EV=0.6211
filmic gpu-vs-cpu mae=0.000038 max=0.000141 ramp 0.18->0.1284 1->0.4929 4->0.9180 8->1.0000 16->1.0000 red8=(1.0000,0.0000,0.0000) midgray 0EV=0.1283 +1EV=0.2343
welcome bloom glow_mean=0.015476 composited mean_delta=0.002938 halo=23989 film mae=0.007501 ratio=1.0180 (unchanged)
```

判读：Filmic 中灰明显暗于 AgX（0.128 vs
0.497，display-linear 口径）、8/16 硬钳白丢
HDR 层次、红 8 保纯红（AgX 去饱和 g/b
0.5918）——两形取舍量化登记，不宣称谁优于
bob traced。welcome 链不变（view=None、
ScreenDisplay 合成）：bloom 非零可见且
double-count 不回潮（上行数字与上轮逐位
同）。负向探针：Filmic-on-display 在
validate 与 welcome chain 双处 loud BLOCKED
（进 checks）、NaN/Inf loud、坏 ICD exit3
BLOCKED 无 CPU 回退。证据 PPM 新增
eevee-post-gpu-filmic-{output,cpu}，只进
build/。残余：无 scene-linear HDR welcome
输入（Filmic/AgX welcome 启用即 BLOCKED，
如实）、OCIO Filmic 精确 LUT/look 未做；
temporal bloom 见下节。

## Temporal bloom 真执行（2027-01-01）

残余清单 temporal bloom 一项做实：只累积
**glow 场**（composite 前 tent(accum)×intensity），
不累积合成帧——底图永不 ghost，Additive/
ScreenDisplay 合成与 double-count 守卫不动。
三件：`exec_temporal_bloom.rt` CPU 执行器
（motion 重投影 + 邻域 rectification + EMA
alpha=0.25）、`gpu_shaders`
TEMPORAL_BLOOM fragment（SPIR-V 1634w，自有
GLSL）、`gpu_temporal_bloom.rt` 合成序列编排
（真 bloom 金字塔 glow = bloom_cpu Additive
减 base，GPU history ping-pong 常驻）。

rectification 口径是本节关键：glow 平台空间
平坦，TAA 式紧 3×3 盒会把历史处处 clamp 到
当前值，uniform flicker 下时域平滑恰好什么
都不做；加性 pad（∝当前值）又不对称——暗相
pad 小、亮相 pad 大，累积均值被压低（实测
rel=0.5 时 0.325 vs 真 0.4）。故用比率域扩宽
盒 [lo/(1+rel)-abs, hi*(1+rel)+abs]（rel=1.0、
abs=0.001）：相位对称保均值，cut 到黑时
hi*(1+rel)+abs≈0 仍一帧 rectify。探针教训
登记：dim 相 lum 低于 threshold-knee 时 glow
本就为零（on/off 非 flicker，均值守恒无从
谈起），序列双相须都在 threshold+knee 之上。

实测（SwiftShader 软件 Vulkan，112/112 checks、
151 draws；CPU selftest 178→186，+8 temporal
解析断言：常数不变、flicker swing/均值、
cut clamp vs clamp-off ghost、运动重投影、
alpha=1 恒等、非法 loud）：

```
temporal-bloom 16f 128x72 gpu-vs-cpu mae=0.000005 max=0.000648 glow_mean in=0.018609 out=0.018746 gpu=0.017940 swing in=0.010143 out=0.001640 clamped_last=0 mae_vs_glow reproj=0.004401 zero-motion=0.004977 cut_mean gpu=0.000413 cpu=0.000413
welcome bloom glow_mean=0.015476 composited mean_delta=0.002938 halo=23989 film mae=0.007501 ratio=1.0180 (unchanged)
```

判读：移动+flicker 圆盘（+2px/帧、lum
2.2/1.2 交替）glow 均值 swing 0.010143→
0.001640（-84%），均值 0.018609→0.018746
守恒（bloom 没修没）；重投影 MAE 0.004401
< 零运动拖尾 0.004977；cut 到黑一帧
0.000413（CPU clamp-off 对照 ghost>0.4 进
selftest）。clamped_last=0 如实：比率盒宽，
稳态历史在盒内，clamp 只在 cut/突变时咬合。
welcome 链数字逐位不变（上行）。证据 PPM
eevee-post-gpu-temporal-bloom-{glow,output,cpu}
只进 build/。负向探针：坏 ICD exit3 BLOCKED
无 CPU 回退。残余（下节已接真 velocity +
velocity-warped feed）：渲染器重渲染多帧
color 未有；AgX scene-linear HDR 链仍等 HDR
输入源（bob/deferred 无 HDR 出口）。

## Welcome 多帧 temporal bloom 真 velocity 接线（2027-01-01）

残余「welcome chain 多帧 glow feed/真 velocity
未接」拆开做实：真 velocity 已有——线7 deferred
motion attachment 导出（prev-cam 重投影 + prev-
model clip-yaw object motion，px/frame），
`velocity_artifact.rt` 解码其 build 产物契约
（`eevee-deferred-welcome-motion.ppm`，R/G =
clamp01(m/16+0.5)、B=prev_depth01、背景哨兵
(128,128,255)，m=当前−上一帧位置，temporal
mv=−m），与生产方 float stats 对拍；多帧 feed
由真 velocity 构造并明说形态：
`frame_{T-k}(y) ≈ traced(y + k·m(y))`，即 bob
traced welcome 帧沿真速度场逆 warp 出前 7 帧
+ 末帧 traced 原帧——**velocity-warped feed，
不是渲染器重渲染帧**，disocclusion/明暗变化
不恢复，渲染器多帧 color 导出仍 BLOCKED
（deferred 只渲一个姿态）。每帧 glow 走真
bloom 金字塔（同 welcome profile），GPU
temporal 累积（history ping-pong 常驻、真
velocity 只上传一次）vs CPU 执行器，零速与
错号同 feed 对照；glow-only 累积 +
ScreenDisplay 合成，double-count 守卫不动，
temporal 合成 delta/halo 对同 traced 底图
单帧 screen 合成设门。

编码代价量化：8bit 量化步长 0.0627px；
|m|≥8px 饱和 55510px = covered 的 16.79%
（近地板像素为主），解码 mean
(-5.350,+2.264) vs 生产方 float
(-5.473,+2.264) 偏差 +0.123px、mean_abs
5.810 vs 5.923，coverage 0.8063 逐位吻合、
object_px=53773（a=2 段只在 stats，PPM 不
携带，如实）。float dump 到位只换解码器。

实测（SwiftShader 软件 Vulkan，854×480，
119/119 checks、158 draws；CPU selftest
186→190，+4 velocity 契约断言）：

```
welcome-temporal: velocity coverage=0.8063 mean=(-5.350,+2.264) mean_abs=5.810 max_abs=8.909 saturated_px=55510 (0.1679) producer covered=330521 mean=(-5.473,+2.264) mean_abs=5.923 object_px=53773
welcome-temporal: 8f gpu-vs-cpu mae=0.000004 max=0.000485 glow_mean final=0.016495 temporal=0.015975 mae_vs_final_glow true-velocity=0.000858 zero-motion=0.002687 wrong-sign=0.003251 clamped_last=208 reset_last=2128
welcome-temporal: screen composite temporal mean_delta=0.002943 halo=23167 strong=5122 vs single-frame mean_delta=0.002997 halo=24580 strong=5075
welcome bloom glow_mean=0.015476 composited mean_delta=0.002938 halo=23989 film mae=0.007501 ratio=1.0180 (unchanged)
```

判读：真 velocity 重投影 MAE 0.000858 =
零速拖尾 0.002687 的 32%、错号 0.003251
的 26%（门 <50% 双对照）——速度场真在
对齐 history，不是摆设；glow 均值
0.015975 vs 末帧 0.016495 守恒 97%
（bloom 没修没）；temporal screen 合成
mean_delta 0.002943/halo 23167 vs 单帧
0.002997/24580，halo 足迹保留 94%、无
core 过剩回潮（double-count 不回归，上行
welcome 链数字逐位不变）。clamped_last=208
（比率盒稳态少咬合）、reset 2128（重投影
出帧边）。证据 PPM 新增
welcome-post-temporal-{bloom,glow,glow-single}
只进 build/。负向探针：motion 产物缺失
loud BLOCKED exit3 无模拟回退、错尺寸/
stats 不可解析 loud（进 checks）、错号
对照（上）、坏 ICD exit3。残余：渲染器
重渲染多帧 color、float velocity dump
（饱和尾巴 16.79%）、object/static 段
PPM 不携带；AgX/Filmic scene-linear HDR
链仍等 HDR 输入源。

## Camera jitter + TAA history 真多帧深执行（2027-01-01）

选 TAA 做深（anamorphic bloom 未做，登记残余）。
三件机制入 `exec_taa`（默认全关：box clamp +
bilinear fetch + plain EMA，既有链数字逐位不变，
welcome film mae0.007501/ratio1.0180、HDR AgX
0.029894/Filmic0.024409、bloom 非零门 glow0.006747
与 bloom=0 对照 glow0 全不变）：

- **Variance clipping**（Salvi 式公开技术、自有
  代码）：3×3 邻域 μ±γσ（γ=1）AABB 与 min/max 盒
  求交（永不宽于 box），历史沿朝向 μ 的线段裁剪
  （保色相方向）。孤亮邻居场景 box 放行陈旧亮
  历史 2.0 原样，variance 裁到 ~1.82（γ=0.5 更低，
  CPU checks）。
- **Karis 时域权重**：blend 权重带 1/(1+lum)，
  单帧 firefly 以 ~1/65 权重进历史而非 alpha；
  常数色精确恒等、持续变亮单调收敛（慢，登记）。
- **Catmull-Rom history fetch**（可分离 4×4，
  B=0 C=0.5 公开核）：分数速度重投影的平坦通带；
  过冲由随后的 rectification 钳制。GPU shader
  uniform u.b=(tol,rectify,gamma,karis)、u.c.x=
  filter，零值 = legacy 旧形（SPIR-V taa
  1600→3889w）。
- **Halton(2,3) camera jitter**（`halton_jitter`）+
  解析场景真点采样多帧（`gpu_taa_deep`：帧 t 在
  pixel+0.5+jitter_t 点采样连续场景，非双线性
  重采样；参考 = 8×8 超采样）。关键机理实测：
  **velocity 必须 unjittered**——jitter 只移当前
  采样点，历史按真速度重投影；把 jitter delta
  （任一符号）加进 history fetch 会逐帧随机游走
  重采样、细特征扩散洗灰（负对照臂 MAE 0.026428
  vs unjittered deep 0.002305，11×，进 checks 门
  >4×）。welcome 链重采样移位图模型下 curr−prev
  自洽（内容对齐），与真点采样模型不同，两模型
  分开登记、welcome 基线不动。

实测（SwiftShader 软件 Vulkan，非真 GPU；160×90，
CPU selftest 200→208，GPU checks 150→161、draws
260→276）：

```
taa-deep 16f halton point-sampled single_mae=0.005706 shimmer=0.006835 box=0.001180 variance=0.001925 deep_bilinear=0.002305 deep_catmull=0.002305 jitter-phase-ctl=0.026428 gpu_deep=0.002107 gpu-vs-cpu mae=0.000486 max=0.201871 clamped_last box=9832 var=9899 deep=4285
taa-deep moving vx=1.25 12f single=0.015902 reproj=0.015027 zero-motion=0.026802
taa-deep firefly lum64 peak plain=6.5080 deep=0.2926 gpu_deep=0.2927 after_clean=0.1200 suppression=0.045
```

判读如实：静态 jitter 序列 box 最优（0.001180，
−79% vs 单帧），variance 略逊（0.001925，紧 AABB
拒部分合法边缘历史——取舍登记，其收益在陈旧
历史拒绝：孤亮邻居/cut 一帧 rectify，CPU checks；
门为有界回归 ≤2×box 非优越性宣称）；deep
（variance+Karis+CR）0.002305 仍 −60% vs 单帧，
静态 CR 与 bilinear 同值（fetch 在整 texel，
CR 只在分数速度时起作用，移动臂即此形）；
移动场景真重投影 0.015027 < 单帧 0.015902 ≪
零运动 ghost 0.026802（门 <60%）；firefly 峰
6.508→0.293（抑制 0.045，GPU=CPU），次帧回
参考值；gpu-vs-cpu MAE 0.000486（max 0.202 为
HDR 盘边 half 量化+CR 过冲单像素，sanity 门
0.35、MAE 为主判据）。clamped_last 高（box
9832/14400）属实：jitter 帧邻域盒对累积均值
在边缘处处咬合。证据 PPM taa-deep-{ref,output,
cpu,box} 只进 build/。负向探针：jitter-phase
扩散对照、clamp-off ghost、gamma 非法 loud、
坏 ICD exit3、LDR 冒充 HDR 拒绝（既有 checks
不变）。残余 BLOCKED：renderer jittered color
+ velocity prepass（真场景多帧仍无，welcome
链仍重采样模拟、明说）、renderer HDR dump、
OCIO LUT 不抄（anamorphic bloom 下节已做）。

## Anamorphic bloom 真执行（2027-01-01）

各向异性 mip 金字塔（自有形式，GPL 一行不抄）：
宽度每级减半、高度只在每 stretch 级减半
（level l 各向同性 iff l % stretch == 0，否则
水平向 Karis downsample，bloom GLSL 新增 mode 3，
两对水平 pair + Karis 权重，firefly 沿 streak
仍抑制）；progressive tent 累积同 gpu_bloom，
但 tent 半径按轴上采样比 r=clamp(2*(dst/src-1),
0,1)——水平步 ry=0，tent 精确塌成水平 [1,2,1]/4，
不发明垂直模糊；ceil 双倍轴（45→23，ratio 1.96）
饱和到 1，否则 stretch=1 偏离已发布各向同性
tent（实测 mae 6.4e-5，饱和后精确 0）。
CPU 执行器 `anamorphic.rt`（params/level plan/
executor/stats/checks，lib+main 双根）+ GPU 编排
`gpu_anamorphic.rt`（plan 驱动 down/accum/glow/
composite 四段 draw，uniform c=(rx,composite,ry,
aniso_flag)，flag=0 为旧各向同性 shader 形态
逐字不变）。stretch=1 精确退化已发布 bloom
（对 bloom_cpu mae=0.000000000 有门），常量场
DC 增益 intensity*scatter_gain 在 stretch 1/2/4
精确相等（能量沿 x 重分配、不增不减有门）。

实测（SwiftShader 软件 Vulkan，非真 GPU；160×90
HDR 盘 r4 lum~5.2，thr0.8/knee0.5/int0.45/
scat0.7/levels6，CPU selftest 208→224，GPU
checks 161→171/171、draws 276→318，bloom SPIR-V
3226w）：

```
anamorphic stretch=1 levels=4 gpu-vs-cpu mae=0.000007 glow_mean=0.008862 glow_max=1.9898 aspect=1.049 extent_x=19 extent_y=18
anamorphic stretch=2 levels=5 gpu-vs-cpu mae=0.000007 glow_mean=0.010574 glow_max=2.6084 aspect=3.691 extent_x=29 extent_y=12
anamorphic stretch=4 levels=5 gpu-vs-cpu mae=0.000007 glow_mean=0.010807 glow_max=2.7328 aspect=4.829 extent_x=34 extent_y=7
anamorphic stretch1-vs-bloom_cpu mae=0.000000000
anamorphic intensity0 glow_max=0.000000 glow_mean=0.000000
```

判读如实：二阶矩 aspect 1.05→3.69→4.83，
0.05 强晕带 extent_x 19→34、extent_y 18→7
（横宽竖薄）；峰值不降反升 1.99→2.73（垂直
剖面从不被面积稀释，能量集中），glow_mean
0.00886→0.01081（+22%，重分配非增益，常量场
DC 精确守恒为据）；bloom 非零门每臂 glow_mean
>0.004/glow_max>1，welcome 链数不变（film mae
0.007501 ratio1.0180、bloom glow0.015476、HDR
glow0.006747，bloom/reflect 未修没）。证据 PPM
anamorphic-{input,s4,s4-glow} 只进 build/。
负向探针：stretch 0/9、levels 0、scatter>1、
NaN intensity loud（CPU checks），intensity0
GPU glow 精确 0，坏 ICD exit3 BLOCKED 无帧。
残余登记：未接 welcome 链（无 anamorphic
profile 声明，启用会移动 film ratio vs bob
traced，需 profile 决策，不冒充已接）；垂直
streak（stretch<1）loud 拒绝未做；ScreenDisplay
composite 未在本面执行（additive scene-linear
形态，screen 仍在 welcome/gbuffer 链）；真 GPU
帧率未验（SwiftShader 软件 Vulkan）。

## Temporal/Karis 全链入 welcome（2027-01-01）

此前 welcome temporal 只有 glow-only 平 EMA
（真 velocity + velocity-warped feed），deep TAA
（variance clipping + Karis 时域权重 +
Catmull-Rom fetch）只在解析小场景。本节把全链
接进 welcome 854×480：同一 8 帧 warped feed →
deep TAA 逐帧累积（depth = motion 产物 B 通道
prev_depth01，容差 0.05 depth01 单位，8bit 步长
0.0039、轮廓跳变 ≫ 容差触发 reset）→ 每帧 TAA
输出提 Karis 金字塔 glow（welcome profile）→
glow 历史 Karis 时域累积（`exec_temporal_bloom`
新增 `karis_weight`，默认关 = 旧平 EMA 精确，
GLSL uniform u.b.z，0 = 旧形）→ ScreenDisplay
合成到末帧 TAA 色。CPU+GPU 双跑，zero-motion /
wrong-sign / Karis-off 三对照臂，bloom 非零门
保留（glow 均值、合成 delta/halo 对单帧、
intensity0 glow 精确 0）。

实测（SwiftShader 软件 Vulkan，非真 GPU；CPU
selftest 224→227，GPU checks 171→178/178、
draws 318→332）：

```
welcome-chain: 8f deep-taa(variance+karis+catmull-rom, depth01 tol=0.05) mae_vs_traced true=0.001153 zero-motion=0.002264 wrong-sign=0.002075 karis-off-arm-delta=0.000026 alpha_last=0.1250 alpha_eff_mean=0.125024 (karis-off 0.125000) clamped_last=216632 reset_last=4996 gpu-vs-cpu mae=0.000035 max=0.075446 px_over_0.03=6
welcome-chain: karis temporal glow glow_mean final=0.016483 temporal=0.015936 alpha_eff_mean=0.2499 mae_vs_final_glow true=0.000882 zero-motion=0.002743 karis-off-arm-delta=0.000039 gpu-vs-cpu mae=0.000004 max=0.000492 screen composite on taa mean_delta=0.002929 halo=23280 strong=5031 vs single-frame mean_delta=0.002986 halo=24769 strong=4993 final mae_vs_traced=0.003757 intensity0_glow_mae=0.000000
welcome-temporal: 8f ... glow_mean final=0.016495 temporal=0.015975 mae_vs_final_glow true-velocity=0.000858 zero-motion=0.002687 wrong-sign=0.003251 (unchanged)
welcome-post: film-final mae=0.007501 ratio=1.0180, bloom glow_mean=0.015476, HDR glow=0.006747 (unchanged)
```

判读如实：真 velocity deep TAA MAE 0.001153 =
zero-motion 的 51%、wrong-sign 的 56%——速度场
在全链里真对齐 history；clamped_last 216632
（53% 像素，variance 紧 AABB 在边缘处处咬合，
与 taa-deep 解析场景同形）、reset 4996（出帧边
+ depth01 轮廓）。Karis 在收敛 LDR welcome 上
a_eff≈alpha（0.125024 vs 0.125，cur/hist lum
相近权重相消，构造使然），抑制证据在 firefly
臂：CPU checks lum-8 glow 帧平 EMA 峰 ~2.04 →
Karis ~0.35（a_eff<alpha/4）、常量 glow 恒等、
持续变亮单调收敛；welcome 内 Karis-off 臂
delta 0.000026/0.000039 非零证权重在链内活着，
不宣称 LDR 收敛帧优越性。GPU-vs-CPU TAA MAE
0.000035，max 0.075 为轮廓单像素（CR 过冲 /
half depth01 reset 翻转，px_over_0.03=6/409920
有门 <0.1%）。bloom 非零：temporal glow 0.015936
（末帧 0.016483 的 97%）、合成 delta 0.002929 /
halo 23280 对单帧 0.002986/24769（94%），
intensity0 精确 0 证门不空转；全链 final 对
bob traced MAE 0.003757。证据 PPM 新增
welcome-post-temporal-chain{,-taa,-glow} 只进
build/。负向探针：zero/wrong-sign/Karis-off
对照（上）、坏 ICD exit3 BLOCKED 无帧、motion
产物缺失 loud（既有）。残余：feed 仍是
velocity-warped（渲染器重渲染多帧 color +
jittered color BLOCKED）、float velocity/depth
dump 未有（8bit 饱和尾巴 16.79%，下节已接
float 通道 + 解析重建）、scene-linear
HDR 输入仍 analytic 重建标注（renderer HDR
dump BLOCKED，他线生产方）、真 GPU 帧率未验。

## Float velocity/depth 通道真执行（2027-01-01）

基线复现（改前同树）：selftest 227、GPU checks
178/178 draws 332、bloom glow 0.015476、deep TAA
mae_vs_traced true 0.001153 / zero 0.002264 /
wrong-sign 0.002075、饱和尾巴 55510px =
16.79% covered、8bit mean (-5.350,+2.264) 对
生产方 float mean (-5.473,+2.264) 偏差 +0.123。

落地 `velocity_float`（CPU+GPU 共用）+
`gpu_velocity_float`（welcome 接线）：

- HBVF v1 float 产物契约：头（magic/version/w/h）
  + 每像素 RGBA16F texel（mx, my, prev_depth01,
  covered 0/1），与 GPU 上传布局同形。half 范围
  ±65504，通道内不再有 ±8px 饱和；量化 vel
  ulp@8px 0.0039（8bit 步长 0.0627）、depth01
  ulp ~0.0005（8bit 0.0039）。解码 loud 校验：
  坏 magic/version/尺寸、截断/尾随、非有限
  texel、covered 非 0/1、depth01 越界全失败。
- 饱和尾巴解析重建（生产方 float dump 仍
  BLOCKED，他线）：静态几何 motion 为 prev-cam
  重投影 m=(-f*sx/z, +f*sy/z)，sx/sy 从生产方
  stats 文本解析（声明参数，非拟合常数），
  mx/my=-sx/sy 精确。welcome 饱和 px 全为
  x-only（my 未饱和），逐像素门：另一分量未
  饱和、重建值同号且幅值更大、my 隐含深度
  z=f*sy/my 与 prev_depth01 差 ≤0.01（实测
  最大 0.0031）；不过门保持截断并计数 skipped。
  这是 analytic 重建、非生产方 float attachment，
  报告逐行标注。
- welcome 全链改吃 float feed：8bit 解码 →
  重建 → HBVF 写 build/（3279376 bytes）→
  解码回 float buffers 供 warped feed / deep
  TAA / Karis glow / GPU 上传；8bit buffers 只
  留作旧臂对照。

实测（SwiftShader 软件 Vulkan，非真 GPU）：
饱和 legacy 55510（16.79%）→ float 0，
reconstructed 55510 skipped 0，
mean_correction 0.992px max 1.804px，HBVF
roundtrip vel_err 0.003830px depth_err
0.000191。mean (-5.350,+2.264) →
(-5.516,+2.264)，对生产方 float -5.473 偏差
+0.123 → -0.043；mean_abs 5.810 → 5.963 对
5.923 偏差 -0.113 → +0.040；max_abs 8.909 →
10.560 对生产方 10.267（过冲 +0.29，object
段残余登记：重建按静态比值，object-moving
px 的 delta 不在比值内）。门收紧：float mean/
mean_abs 对生产方 <0.08 且严格优于 8bit 臂。
旧臂对照：同 feed legacy 8bit TAA
mae_vs_traced 0.001236 = float 臂 0.001236，
float-vs-legacy final MAE 0.000257、最老帧
warp MAE 0.001024（通道真活）；deep TAA
mae_vs_traced 0.001153 → 0.001236 小幅变差
如实登记——feed 是 velocity-warped 合成帧，
真速度更大即旧帧更远，该指标不奖励速度
精度；zero 0.002264 / wrong-sign 0.002075
对照不变，true 仍胜约 45%。bloom 非零门
保留：glow 0.015476 不变、chain temporal
glow 0.015936（末帧 0.016483）、合成 delta
0.002929 / halo 23283、intensity0 精确 0。
selftest 227 → 232（half 位型、超 8bit clip
roundtrip 饱和消除对 8bit 臂误差 >2px、
重建恢复、wrong-sign/zero shift/深度不一致
负向门、坏产物 loud、shift 解析），GPU
checks 178 → 181/181 draws 332，坏 ICD
exit3 BLOCKED 无帧。残余：生产方 float
velocity/depth dump 仍 BLOCKED（落地后只换
legacy 解码+重建，HBVF 通道与下游不变）；
重建 object 段残余（上）；feed 仍
velocity-warped 非渲染器重渲多帧；scene-
linear HDR 仍 analytic 重建标注；真 GPU
帧率未验。帧只进 build/，bob traced 唯一验收。

## DOF polygon blades GPU 真执行（线6）

诊断：blades 此前 CPU-only（exec_dof scatter
polygon sprite），GPU scatter 恒圆形、gpu_run 只
登记不执行；且 blades∈(0,3)/负数在 CPU validate
静默落回圆形（假装 circular）。基线复现：
selftest 237、GPU 183/183 draws 341、dof
gpu-vs-cpu mae 0.000090 max 0.001070、welcome
bloom glow 0.015476。

落地：DOF GLSL 加 polyRadius/inBokeh 与 CPU
in_bokeh 同形（cos(pi/sides)/cos(theta-side*
floor((sides*theta+pi)/2pi))，theta=atan2(dy,dx)
-rotation 归一 [0,2pi)，gather 形测 deposit 偏移
(-dx,-dy)，disk count 同 polygon 偏移归一、能量
守恒）；uniform u.b.w=blades、u.c.x=rotation，
blades=0（chain/welcome 声明 profile）精确旧圆形
形、welcome/chain 数字不变。CPU validate 收紧：
blades 须 0 或 >=3，否则 loud（负向探针 CPU+GPU
臂）。Eevee GPL 一行不抄。

实测（SwiftShader 软件 Vulkan，非真 GPU）：
blades=6 rotation=0.3 同场景 gpu-vs-cpu mae
0.000090 max 0.001320（圆形臂 mae/max 不变），
shape_mae_vs_circular 0.001292（形状真变），
scatter energy 58.1178->58.1178 ratio 1.0000
（非零、守恒），dof spirv 3259w。bloom 非零门
保留：welcome glow 0.015476 不变、intensity0
glow 精确 0。selftest 237->241（hexagon 平边切/
顶点增亮、能量守恒、rotation 移顶点、blades 门
loud），GPU checks 183->187/187 draws 341->342，
坏 ICD exit3 BLOCKED 无帧 mtime 不变。残余：DOF
tile/half-res/hole-fill/slight-focus/jitter 累积/
bokeh LUT 预计算未做，blades 未接 welcome/chain
profile（无声明 aperture，不擅自改 film ratio），
生产方 HDR/float dump、OCIO LUT、真 GPU 帧率
仍 blocked。帧只进 build/，bob traced 唯一验收。

## Motion panoramic wrap 真执行（线6）

诊断：equirect 速度面已有周期 wrap 语义
（`velocity::equirect_motion_wrap`），但 motion
gather 执行面 seam 处三处断裂——tile dilate 不跨
tile x 边界、gather tap 出帧即弃、velocity.x 不
按帧周期归一——贴右缘的 mover 条纹在 seam 被
裁、左缘静止像素永远收不到。基线复现：
selftest 243、GPU 188/188 draws 342、welcome
bloom glow 0.015476、film mae 0.007501
ratio 1.0180、motion 合成 gpu-vs-cpu mae
0.000021。

落地 `MotionExecParams.panoramic_wrap`（默认关
= 旧裁剪形精确，welcome chain 显式传 false、
数字不变）：velocity.x 按周期 w 归一到
[-w/2,w/2]（flatten/上传/统计同源，vx 与 vx-w
同运动）、tile dilate wrap tile x、gather tap
wrap sample x；y 永不 wrap（极点非周期）。
CPU `exec_motion` + GLSL MOTION uniform u.b.w
（0=旧形）+ `gpu_motion` stage 同式；统计新增
`seam_wrapped_taps`（跨 seam 且有贡献的 tap
数）。loud 门：wrap 下 max_offset > w/2 拒绝
（tap 侧与 wrap 侧不可分辨），CPU 与 GPU stage
双处。Eevee GPL 一行不抄。

实测（SwiftShader 软件 Vulkan，非真 GPU；
128×64 mover 只贴右缘 x120..128、+24px/快门，
selftest 243->248，GPU checks 188->192/192
draws 342->344，motion SPIR-V 2034->2404w）：

```
motion-pano seam gpu-vs-cpu mae=0.000015 max=0.000146 seam_streak_x4=0.3499 legacy_clip_x4=0.0500 far=0.0500 cpu_seam_wrapped_taps=1536
motion 128x64 gpu-vs-cpu mae=0.000021 (unchanged) welcome bloom glow=0.015476 film mae=0.007501 ratio=1.0180 (unchanged)
```

判读：seam 左侧 x=4 条纹 0.3499（与非 seam
条纹同量级）vs legacy 对照精确背景 0.0500，
远场 0.0500 不变、跨 seam tap 1536 非零；
bloom 非零门保留（glow 0.015476、intensity0
精确 0 既有 checks 不变）。负向探针：legacy
clip 对照（上）、vx 周期等价 bit-exact、常量/
零速 wrap 下恒等、half-frame 门 loud（CPU
checks）、坏 ICD exit3 BLOCKED 报告 mtime
不变。证据 PPM eevee-post-gpu-motion-pano-
{output,cpu} 只进 build/。残余：prev/next 双
向量、shutter-step 重渲染、compute flatten/
dilate 形态、velocity prepass 仍 blocked；
panoramic 未接 welcome/chain profile（welcome
非 panoramic，不擅自启用）；真 GPU 帧率未验。
帧只进 build/，bob traced 唯一验收。

## Temporal bloom depth disocclusion reset（线6）

诊断：rectification 分不清 disoccluded 背景与
同表面 flicker——展开盒允许 history 停在
(1+expand_rel)*hi+expand_abs，亮 occluder 刚
离开、当前 glow 仍是中等 halo（hi=0.1）时
history 0.8 整流到 0.201、EMA 留 0.176 vs
当前 0.1，即从未亮过的表面上 +76% ghost halo。
基线复现：selftest 248、GPU 192/192 draws 344、
temporal_bloom SPIR-V 2931w、welcome chain glow
temporal mean 0.015940（final 0.016483）、
mae_vs_final_glow true 0.000876、screen
mean_delta 0.002920 halo 23198、final
mae_vs_traced 0.003831、welcome bloom glow
0.015476、film mae 0.007501 ratio 1.0180。

落地 `accumulate_depth`（旧 `accumulate` 精确
legacy 且使存 depth 失效、下一 depth 帧重种
不比 stale）：history 存 depth，重投影位置
nearest-texel history depth（depth 是表面
身份，bilinear 跨 silhouette 造假表面）与
当前 depth 差 > `depth_tolerance`（默认 0.05，
depth01 单位同 deep TAA）即精确 reset 到当前，
统计 `depth_reset_pixels`。GLSL 同式：motion
texel z=当前 depth、history texel a=存 depth、
u.c=(tol, enable)、输出 a 带当前 depth 供
ping-pong；enable 0 精确旧形。welcome chain
glow 接线（prev_depth01、tol 0.05；glow-only
臂与 plain/zero 对照留 legacy 基线）。Eevee
GPL 一行不抄。

实测（SwiftShader 软件 Vulkan，非真 GPU）：
合成 oracle 右半 disoccluded 精确当前
0.099976（half 量化）、左半同表面 0.175659
与 legacy 对照右半 ghost 0.175659 回归、
gpu-vs-cpu mae 0.000058、cpu depth_reset
4608=半帧；welcome chain depth_reset_last
2070，glow temporal mean 0.015940->0.016151
（final 0.016483）、mae_vs_final_glow true
0.000876->0.000645、screen mean_delta
0.002920->0.002940 halo 23198->23739 strong
4995->5002、gpu-vs-cpu mae 0.000004 max
0.000492 不变；final mae_vs_traced
0.003831->0.003849 小幅变差如实登记（traced
已含辉光，reset 回当前 glow 不奖励该指标，
同 float-velocity 臂口径）。bloom 非零门保留：
glow 0.015476、intensity0 精确 0、film mae
0.007501 不变。selftest 248->251（ghost 杀除+
同表面 bit-exact、tol 内/stale 重种不 reset、
负 tol/短 depth/NaN loud），GPU checks
192->194/194 draws 344->346、temporal_bloom
SPIR-V 2931->3181w，坏 ICD exit3 BLOCKED
帧 mtime 不变。残余：depth 为 prev_depth01
静态场（velocity-warped feed 非渲染器重渲，
真多帧 depth 未有）、生产方 float
velocity/depth dump、OCIO LUT、真 GPU 帧率
仍 blocked；glow 跨 silhouette 合法溢光被
reset 的 flicker 代价未在真多帧上量。帧只进
build/，bob traced 唯一验收。

## Temporal bloom per-pixel reset age（线6）

诊断：上节 alpha ramp 是全局 age——reset
（disocclusion / 出帧）像素只持有 1 个样本，
却在 settled 全局 age 以 alpha=0.25 重入：
reset 于 glow 0.1、次帧 step 到 0.5 读
0.75*0.1+0.25*0.5=0.2，真 2 样本平均 0.3，
即新露表面上 -33% 滞后；reset 样本 7 帧后
仍留 legacy 权重 0.1335。基线复现（同会话）：
selftest 254、GPU 194/194 draws 346、
temporal_bloom SPIR-V 3181w、welcome chain
glow temporal 0.016159（final 0.016483）
mae_vs_final 0.000627 alpha_eff 0.2499
screen delta 0.002941 halo 23725、welcome
glow-only temporal 0.015989 mae 0.000824、
bloom glow 0.015476、film mae 0.007501
ratio 1.0180。

落地 `per_pixel_age`（默认开）：history 逐
像素 age（reset/seed=1，重投影 nearest texel
取 age，与 depth 同为表面身份不插值），
alpha_px=temporal_alpha(p, age)；均匀 age
场与全局 ramp bit-exact，`per_pixel_age=
false` 为全局 age 对照，`alpha_ramp=false`
仍精确 legacy EMA。统计新增 `age_mean`。
GPU history alpha 原带 depth，现指数打包
age+depth01：`2^age*(1+min(depth01,0.999))`
（mantissa 带 depth、half 相对精度保 depth
分辨率 ~2^-11；加法打包 age 大时 depth
量化超 0.05 tol，故不用），age cap 14，
alpha floor <1/15 时 GPU host loud 拒绝
（cap 处 alpha_px=max(alpha,1/15) 永不
settle、CPU 无 cap 会分叉，不静默）。
uniform 单源 `temporal_bloom_uniform`
（synth/welcome glow/chain 三 host 共用，
seed alpha 打包）；age 关断 = 全局 alpha +
plain depth alpha 精确旧形。Eevee GPL
一行不抄。代价登记：年轻像素头几帧平滑
更少——是正确样本权重，非注入 flicker。

实测（SwiftShader 软件 Vulkan，非真 GPU）：
CPU oracle 右半 reset step 精确 0.3、左
settled 0.2、全局对照右 0.2（滞后复现），
age_mean 6.0 alpha_eff 0.375；出帧 reset
age 重启同 oracle；pack roundtrip/cap/
远平面 clamp 0.999 不溢 age/loud 全过。
合成 16f gpu-vs-cpu mae 0.000005 不变、
swing out 0.001528->0.001527、mae_vs_glow
reproj 0.004366->0.004365、cut 0.000413
不变；disocclusion alpha 通道见证左
38.4062（pack(5,0.2)=38.4 half 量化）右
3.8008（reset pack(1,0.9)=3.8）legacy
1.0000、cpu_age_mean 3.0。welcome glow-only
打印精度不变（0.015989 / mae 0.000824，
reset 为出帧边缘像素）；welcome chain
glow temporal 0.016159->0.016190（final
0.016483 更近）、mae_vs_final_glow
0.000627->0.000590（-5.9%）、alpha_eff
0.2499->0.2533（年轻像素 alpha 高于
floor，旧 gate `<floor` 随之改双侧界并
登记）、age_mean 7.7188/8、screen delta
0.002941->0.002945 halo 23725->23876
strong 4996->5004、gpu-vs-cpu mae 0.000004
max 0.000480 不变；final mae_vs_traced
0.003849->0.003853 小幅变差如实登记
（traced 已含辉光，同 depth-reset 口径）。
bloom 非零门保留：glow 0.015476、
intensity0 精确 0、film mae 0.007501
不变。selftest 254->257（reset-age step/
出帧重启/pack roundtrip），GPU checks
194->195（alpha 通道 age 见证），draws
346 不变，temporal_bloom SPIR-V
3181->3547w，坏 ICD exit3 BLOCKED 帧
mtime 不变。残余：GPU age cap 14 +
depth01-only 打包（CPU age 无 cap、depth
任意单位；alpha floor <1/15 GPU loud）、
depth 为 prev_depth01 静态场、生产方
float velocity/depth dump、scene-linear
HDR、OCIO LUT、真 GPU 帧率仍 blocked。
帧只进 build/，bob traced 唯一验收。

## Deep TAA 入 AO/DOF/bloom/film 全链（线6）

诊断：deep TAA（variance rectify + Karis 时间
权重 + Catmull-Rom history fetch）已在 temporal/
pan/HDR-temporal 臂真执行，但全链
（GTAO→composite→DOF→motion→bloom→TAA→film，
welcome LDR 与 HDR AgX/Filmic 共用
`gpu_chain::run_post_chain`）的 TAA stage 仍是
legacy uniform：box clamp + bilinear fetch +
Karis 关（uniform b=(depth_tol,0,0,0) c=0），
是全链最后一个 legacy 形 stage。chain-config
CPU oracle（8 jitter 样本、motion=jitter delta、
min_alpha 0.1、depth tol 0.5，HDR 场 bg 0.2 +
lum6 disc + lum64 单 texel，truth=无 firefly
干净帧）：legacy mae 0.050613 swing 0.046401，
deep mae 0.037790（-25%）swing 0.046310，
disc 中心精确 6.0 两臂同。sustained firefly
中心 deep 16.65 > legacy 15.31 如实登记：每样本
都亮的 texel 对 chain feed 是合法小特征，
Karis 入口抑制针对单帧 firefly，deep 赢在
扩散/边缘 MAE 不在中心峰。

落地：`PostChainParams` 新增
`taa_rectify/taa_variance_gamma/taa_karis/
taa_history_filter`，`welcome()` 默认 deep
（Variance/1.0/true/CatmullRom，与
`TaaExecParams::deep()` 同形），uniform 布局与
`gpu_welcome_temporal::taa_uniform` 单源同形
（b=(depth_tol,rectify,gamma,karis)
c=(catmull,0,0,0)，同一 GLSL）；legacy
（Box/false/Bilinear）保留为对照臂、精确旧
uniform。validate 新增 gamma (0,8] /
min_alpha (0,1] / depth_tol >=0 loud 拒绝
（此前 chain 侧无此校验，NaN gamma 会静默进
uniform）。report 行新增 `taa_form=` 见证。
Eevee GPL 一行不抄。bloom stage 在 TAA 之前，
glow 统计/intensity0 精确零门不受影响。

实测（SwiftShader 软件 Vulkan，非真 GPU，
854x480）：welcome taa-stage mae
0.007342->0.007280、film-final mae
0.007501->0.007442、film ratio
1.0180->1.0179（bob traced 口径），bloom
glow 0.015476 不变（stage 在 TAA 前）；
gbuffer film mae 0.012209->0.012162 ratio
0.9311->0.9310；HDR AgX film mae
0.029893->0.029761、Filmic
0.024408->0.024351、bloom=0 对照 mae
0.029136->0.029012 且 glow 精确 0.000000
（非零门塌陷见证）、HDR glow 0.006747
halo 28613 不变、bloom display delta
+0.002313->+0.002319；temporal/pan 臂数字
不变（swing 0.2026 vs karis-off 10.6612、
pan mae true-mv 0.000923）。5 条 chain
report 均 `taa_form=deep(...)`。selftest
262->263（chain-config oracle），GPU checks
203/203 draws 362 不变，坏 ICD exit3
BLOCKED 帧 mtime 不变。基线 GPU 首跑在
8 线争用下 SwiftShader segfault（exit139，
登记；改后重跑 exit0，基线数字取 HEAD
提交实测口径）。残余：renderer 多帧
color/velocity/HDR dump 仍 BLOCKED（chain
jitter 为 resample 模拟、motion=jitter delta
声明在案）、film+TAA 双累积非上游单 film
双模式、OCIO Filmic LUT、真 GPU 帧率未验。
帧只进 build/，bob traced 唯一验收。

## 单 film 双模式：去串联双累积（线6）

诊断：上游 film 是单系统双模式（静态加权累积
vs 交互 history 重投影/整流），全链此前串联
两者（film 像素滤波加权和 over TAA 状态流）。
有效样本权重实测（`film::effective_sample_
weights`，welcome 配置 8 样本/radius 1.5/
min_alpha 0.1）：legacy double 样本 0 权重
0.3932（film 0.2154、TAA-final 0.1250），有效
样本量 ESS 4.43/8（film 7.22、TAA 8.00），
ramp 序号均值 1.716 vs 均匀 3.500——早期样本
偏置，不是额外平滑。基线复现 selftest 263；
基线 GPU 首跑 8 线争用下 SwiftShader segfault
exit139（登记，基线数字取上节提交实测）。

落地 `AccumulationMode` 三模式单选：
`TaaHistory`（默认，最终整流状态单次 weight 1
入 resolve）、`FilmAccumulate`（raw jitter 样本
像素滤波加权和，离线形态可选）、`LegacyDouble`
（旧串联形，仅对照臂）。`gpu_chain` film step
按模式选源，weight_expected 随模式（taa=1、
其余 sum(w)），report 行 `accumulation_mode=`
见证；参数面拆 `gpu_chain_params.rt`（1000 行
规则，re-export 公开面不变）。合成 oracle
`gpu_chain_modes`：160x120 平场 + 逐样本噪声
0.05 三模式全链（bloom=0 按设计隔离累积，
非零门在 welcome/HDR），truth=pre-jitter 帧。
Eevee GPL 一行不抄。

实测（SwiftShader 软件 Vulkan，非真 GPU，
854x480）：合成噪声 MAE taa-history 0.005728 <
legacy-double 0.007293 < film-accumulate
0.008762——double 的整流流胜过 raw film 加权
（ESS 收益抵不过整流缺失），故默认 taa 而非
film；film 默认试跑全链 film MAE 全面回退
（welcome 0.007442->0.007648、HDR AgX
0.029761->0.029999）如实登记、门改为 taa
最优 + film 差于 double 见证。taa 默认终值：
welcome film mae 0.007442->0.007280 ratio
1.0179->1.0185、HDR AgX 0.029761->0.029701、
Filmic 0.024351->0.024066、bloom=0 对照
0.029012->0.028924 且 glow 精确 0.000000；
gbuffer film mae 0.012162->0.012428 小幅变差
登记（film=taa 态，旧双累积在此臂恰好更近
traced）。bloom 非零门保留：welcome glow
0.015476、HDR glow 0.006747 halo 28613、
anamorphic vertical aspect 0.319 均不变。
selftest 263->266（手算权重/ramp/ESS/坏输入
loud），GPU checks 203->223/223、draws
362->413（模式 oracle +86、taa 默认每链 -7
共 -35），坏 ICD exit3 BLOCKED 报告 mtime
不变。残余：renderer 多帧 color/velocity/HDR
dump 仍 BLOCKED（chain jitter resample 模拟）、
film-accumulate 在真 renderer jitter feed 上
未验（无此 feed）、OCIO Filmic LUT、真 GPU
帧率未验。帧只进 build/，bob traced 唯一验收。

## Motion prev/next 双向量真执行（线6）

诊断：motion gather 此前单向量（快门位移 v、中心
快门），加速/转向运动被外推成均速直线——prev 半
快门位移 4px、next 20px（路径长同 24）的 mover，
单向量在接近侧 x=38 造出 0.1500 条纹（真路径
接近侧只伸 4px，该处应为精确背景 0.0500），
离开侧 x=84 只给 0.3499（真路径伸 20px 应更
强）。基线复现：selftest 270、GPU 224/224
draws 413、motion gpu-vs-cpu mae 0.000021、
welcome glow 0.015484、film mae 0.007291
ratio 1.0186、HDR glow 0.006749。

落地 `MotionPair{prev,next}`（半快门位移：开快门
在 p-prev、关快门在 p+next，分段线性 kink 在
中心）：tile flatten/dilate 按 speed=|prev|+|next|
选/钳，gather tap 走负路径（s<0 向 -next、s>0 向
+prev），spread/方向门按 tap 侧向量（长 2|side|）。
线性 prev=next=v/2 与单向量 CPU bit-exact（同
tap 偏移集同序同权重，checks 断言图+stats 全等），
单向量入口变 wrapper（panoramic 先 wrap 全 v 再
折半，vx 与 vx-w 仍 bit-exact）；pair 入口
panoramic 逐半位移 wrap。`pair_from_surface_
motion` 转上游 surface motion (prev-curr,
curr-next) px/frame + 中心快门分数，分数出
[0,2] loud（不外推过 prev/next 采样点），
start/end 快门位不是此转换。GPU 同式：tile 纹理
带 pair 四分量，prev 骑 velocity 纹理右半
（双宽 2w，hb_gpu descriptor 上限 4 binding 含
uniform 只剩 3 输入，texelFetch 精确不跨缝滤波；
首试 binding4 被 descriptor cap loud 拒绝后改此
形）。chain 仍单向量 feed（线性 pair，数字
不变）；renderer pair feed 无生产出口仍 BLOCKED。
Eevee GPL 一行不抄。

实测（SwiftShader 软件 Vulkan，非真 GPU）：
selftest 270->277（线性 bit-exact、加速不对称、
减速镜像、转向只离开侧条纹+右/上精确背景、
转换+门 loud、零 pair 恒等、pano seam+周期
等价），GPU checks 224->228/228、draws
413->415、motion SPIR-V 2404->2706w：

```
motion-pair accel prev4/next20 gpu-vs-cpu mae=0.000021 max=0.000293 streak right84=0.3999 left44=0.1500 left38=0.0500 legacy left38=0.1500 right84=0.3499
motion 128x64 gpu-vs-cpu mae=0.000021 max=0.000293 streak left=0.3499 right=0.3499 (unchanged)
welcome glow=0.015484 film mae=0.007291 ratio=1.0186 HDR glow=0.006749 intensity0 glow=0.000000 (unchanged, bloom nonzero gate kept)
```

负向探针：legacy 对照对称条纹（上）、接近侧
远场精确背景、转换越界/NaN loud、坏 ICD
exit3 BLOCKED 报告 mtime 不变无 CPU fallback。
残余：renderer surface-motion pair feed、
shutter-step 重渲染、compute flatten/dilate、
start/end 快门位 pair 形、真 GPU 帧率未验。
帧只进 build/，bob traced 唯一验收。

## Motion start/end 快门位真执行（线6）

诊断：prev/next pair 此前只有中心快门
（kink 0.5，区间 [-f/2,f/2] 帧）；start/end
快门位（上节残余，`shutter_time_to_scene_time`
偏移 0/-0.5/-1 即区间 [0,f]/[-f,0]）若硬写成
prev=0/next=24 的中心形，半数 gather tap 落在
零长 prev 段 offset 0 处、权重进 residual，
离开侧条纹被稀释：同场景（128x64 块
x48..80、+24px/frame、快门 1 帧）legacy 形
x=84 读 0.3999，真 start 应为 0.7500。
基线复现：selftest 277、GPU 228/228 draws 415、
motion SPIR-V 2706w、welcome glow 0.015484
film mae 0.007291 ratio 1.0186、HDR glow
0.006749。

落地 `MotionPair.kink`（中心瞬时在快门内的
时间分数：start 0 / center 0.5 / end 1，prev
段占 kink、next 段占 1-kink）+
`pair_from_surface_motion_position`（start:
prev=0、next=next 侧全量、快门 f>1 帧 loud
越过 next 采样；end 镜像；center 与旧
`pair_from_surface_motion` bit-exact，f 上限
2 不变）。gather tap 改 shutter 时间片
u in [0,1] 经 kink 映射（u>1-kink 走 prev 段、
否则 next 段），段 spread/dir 长度 = 段位移/
段时长（全快门等效速度，kink 0.5 时
=2|side| 精确、旧形 bit-exact，accel/pano/
welcome 数字全不变）；start/end 中间 tap 是
真时间片参与 gather（仅 kink 0.5 中间 tap
走 residual）。快门位是相机全局量：全场
moving pair 必须同 kink，mixed/越界 loud
（`pair_field_kink`，GPU 走 uniform c.x 单值，
tile 纹理无空通道故不做逐像素 kink）。
exec_motion 超 1000 行按语义拆 checks 至
`motion_checks.rt`。Eevee GPL 一行不抄。

实测（SwiftShader 软件 Vulkan，非真 GPU）：

```
motion-shutter start kink0 gpu-vs-cpu mae=0.000020 max=0.000293 start right84=0.7500 (cpu 0.7500) left44=0.0500 end kink1 left44=0.7500 right84=0.0500 legacy-form kink0.5 right84=0.3999
motion-pair accel prev4/next20 gpu-vs-cpu mae=0.000021 max=0.000293 streak right84=0.3999 left44=0.1500 left38=0.0500 (unchanged)
welcome glow=0.015484 film mae=0.007291 ratio=1.0186 HDR glow=0.006749 intensity0 glow=0.000000 (unchanged, bloom nonzero gate kept)
```

负向探针：start/end f=1.5 loud、mixed kink /
kink 1.5 loud、零快门零 pair、坏 ICD exit3
BLOCKED 报告 mtime 不变无 CPU fallback。
selftest 277->281（转换+门、start/end 单侧
条纹、legacy 形稀释对照、mixed/bad kink
loud），GPU checks 228->233/233、draws
415->418、motion SPIR-V 2706->2969w。残余：
renderer surface-motion pair feed（无生产
出口，含 start/end 真 feed）、shutter-step
重渲染、compute flatten/dilate、逐像素 kink
（快门位本为全局，不做）、真 GPU 帧率未验。
帧只进 build/，bob traced 唯一验收。

## AO thickness near/far 距离插值真执行（线6）

诊断：AOData 有 thickness_near/thickness_far 两端，
本面此前只有单一 thickness（uniform），远处遮挡体
与近处同厚，far 语义无出口（上节 AO 残余
「thickness near/far 距离插值未做」）。落地
`AoExecParams.thickness_far`（thickness 即 near 端）
+ `ao_thickness_at(near, far, dist, distance)`：
有效厚度按样本世界距离 |d|/distance（搜索半径）
钳制 [0,1] 线性插值 near->far，端点精确、超距钳
far；near == far 与旧 uniform 形 bit-exact（默认
0.5/0.5，welcome/chain 数字全不变）。GPU 同形：
uniform c.xy=(near, far)，shader 内
`thick = near + (far-near)*clamp(dist/distance)`；
chain 参数 `ao_thickness_far`（默认 0.5）+ validate
loud。Eevee GPL 一行不抄（自有插值语义）。

实测（SwiftShader 软件 Vulkan，非真 GPU）：

```
ao-corner gpu-vs-cpu mae=0.001630 max=0.054688 mean gpu=0.9822 cpu=0.9824 (legacy near==far)
ao-corner-interp gpu-vs-cpu mae=0.001965 max=0.062500 mean gpu=0.9844 cpu=0.9846 (near0.02->far0.25)
CPU corner mean: interp(0.02->0.25)=0.977456, uniform-near=0.990735, uniform-far=0.970594
welcome glow=0.015484 film mae=0.007291 ratio=1.0186 HDR glow=0.006749 intensity0 glow=0.000000 (unchanged, bloom nonzero gate kept)
```

注：corner 上 thickness>=0.5 已饱和（back 落切平面
下，interp 0.02->2.0 与 uniform-far/corner 三臂
mean 全 0.970048），故 interp 探针 far 取未饱和的
0.25；interp 场 crease kink 单像素 max=0.0625 恰
2/32 sector 量化，该场 max 界 0.07、legacy 场
0.06 不变，MAE 为绑定判据。负向探针：thickness_far
负值 loud（CPU validate + chain validate）；坏 ICD
exit3 BLOCKED、报告 mtime 不变、无 CPU fallback。
selftest 281->284（near/far oracle 端点/中点/钳制、
interp 介于两 uniform 臂、far 负值 loud），GPU
checks 233->237/237、draws 418->419、AO SPIR-V
2689w。残余：hiz march、投影法线弧积分、fast-GI
辐照度、sector 量化可见度误差 <=1/64、真 GPU
帧率未验。帧只进 build/，bob traced 唯一验收。

## Blocked（未假装完成）

- chain 集成 GPU pass（上游形态）全部：DOF tile/
  half-res/resolve 与 bokeh LUT、film overscan/
  scaling/copy、TAA 上游 film 历史整流、AO hiz
  地平线扫描、motion blur compute 形态与
  shutter-step 重渲染（fragment gather 已入链，
  prev/next pair 已真执行见末节）、velocity
  prepass（含 renderer pair feed，start/end
  快门位 pair 形已真执行见末节）、cryptomatte
  （registry 8 项；全帧 post chain 面 gpu_chain
  不等于上游集成接线）。
- compute 路径：hb_pc_spirv compute-stage lowering loud
  BLOCKED、hb_gpu::sys 无 vkCreateComputePipelines/
  vkCmdDispatch extern——本面 fragment，不绕。
- DOF：上游 tile dilate/flatten、half-res gather、hole fill、
  slight-focus 与 jitter 累积未做；polygon blades
  CPU+GPU 已真执行（上节，未接 welcome/chain
  profile）；本面全分辨率单 pass gather+scatter。
- TAA/film：film 像素滤波权重已接（gpu_chain 累积段），
  但上游 overscan/scaling/panoramic 历史、cryptomatte、
  sample table GPU 权重（本面权重 CPU 表 + uniform）未接；
  TAA 本面为邻域盒/variance clamp + Karis 权重 +
  Catmull-Rom fetch + EMA 的执行参考（上节），
  temporal/Karis 全链已入 welcome（上节），
  film+TAA 已改单选模式（上节，默认 taa-history，
  legacy double 仅对照）；
  renderer jittered color/velocity prepass 未有；
  anamorphic bloom 双轴已真执行，残余未接
  welcome 链（无 profile 声明）。
- AO：32-sector cosine-weighted horizon bitmask +
  thickness 区间遮挡 CPU+GPU 已真执行（a9c97e05），
  thickness near/far 距离插值已真执行（上节）；
  残余 hiz march、投影法线弧积分、fast-GI 辐照度，
  sector 量化可见度误差 ≤1/64。
- GBuffer 已接真 deferred raster（上节），残余：
  float GBuffer dump 未有（8bit 证据编码 depth
  步长 0.312m 台阶误遮挡）、renderer jittered
  color 未有（film 表偏移+静态零 velocity 真、
  color 双线性重采样）、moving-camera velocity
  prepass 未执行。解析链保留作基线对照。眼睛/腮红/logo
  贴花深度忽略（立方表面近似）、立方 turn clip 预览
  时刻姿态未记录（恒等姿态 + IoU 守卫）、HDR scatter
  在 LDR traced 帧源=0 关断。真 GPU 帧率未验
  （SwiftShader 软件 Vulkan）。
- view transform：AgX + Filmic（Hable 形）已
  真执行（上两节），但 scene-linear HDR 帧
  输入未有（bob/deferred 无 HDR 出口），
  welcome 链 view 启用即 loud BLOCKED；
  Blender OCIO Filmic 精确 LUT/look 配置面未做；
  temporal bloom 已真执行且 welcome 已接真
  velocity + velocity-warped 多帧 feed（上节），
  float velocity/depth 通道已真执行（上节，
  饱和尾巴解析重建 + RGBA16F feed），depth
  disocclusion reset 已真执行并接 welcome
  chain glow（上节），per-pixel reset age
  已真执行（上节，GPU age cap 14 +
  depth01-only 打包），残余渲染器重渲染
  多帧 color + 生产方 float velocity/depth
  dump（他线）+ 真多帧 depth。
