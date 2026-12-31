# hb_volumetric_fog — 屏幕空间 raymarch 体积雾（线6）

2026-12-31。依据 `docs/GPU_EVAL.md` §3 方案 (i) 屏幕空间
raymarch（Bevy 同法）+ PlayCanvas demos 真实参数对照。
**bob 路径追踪 fog 仍是唯一验收真相**：本 crate 是 GPU 实时
预览近似，不产 preview/png、不进相似度台账、不冒充 verify
（GPU_EVAL §2.1/§2.3）。GPU 后端本体未接通雾帧（blocked 环节见文末登记），
Extract environment 面已扩（hb_render
ExtractedEnvironment），雾 pass 契约+shader 登记已接
hb_gpu 执行面可达形态（文末）。

## PlayCanvas 对照（真实参数，速度/干净两条都按它调）

来源：本地 `~/workspace/refs/playcanvas` c76b6ff
（2.26.0-beta.5）examples 源码实读；线8 的
`docs/PLAYCANVAS_FOG_ANALYSIS.md` 落地后须按其结论复核
本表（引擎本体 shader 的 jitter/时域细节以该文为准，
本节只引用 demo 层公开参数与注释，未运行其 JS）。

| 面 | PlayCanvas 实况 | 本实现 |
|---|---|---|
| 步数 | 引擎默认 24，接受域 4–128（catapult 注释）；薄而均匀的雾 12（catapult FOG_STEPS_DEFAULT，注释明说条纹不显才敢减半）；局部 spot 光束 localSteps 16（car-showcase） | 默认 24，校验域 4..=128 越界大声失败；预设 catapult 12 / car 16 |
| 分辨率 | march 在半分辨率上再叠步数（catapult scale=0.5，注释：每步是 fog buffer 每像素一次 shadow map tap） | scale 默认 0.5，composite 双边上采样（深度感知）回全分辨率 |
| 密度/标高 | car density 0.04、heightFalloff 0（均匀）、maxDistance 30、ambientIntensity 0；catapult density 0.0017、heightBase 26、heightFalloff 0.014（标高≈71.4m）、maxDistance 340 | density 按 σ 原样（登记假设：demo 层无独立消光面，强度由 intensity 承担）；height_base>0 时 base 以下钳到 σ（PlayCanvas 式），base=0 时逐字 bob `ρ(z)=σ·exp(-z/h)` |
| 相位 | car anisotropy 0.5（注释：比引擎默认更少前向，免正对大灯洗白）；catapult 0.6 | HG g 默认 0.5（与 Bevy 默认同值），预设照抄两例 |
| 强度/色 | car localIntensity 0.24（亮场）/2（暗场）；catapult intensity 1.25、tint (1,0.72,0.42)、ambient (0.9,0.42,0.2)×0.04 | intensity/tint/ambient 三面同名同义；ambient 同时承接 bob background= 补偿色（同一数据源，不另设系数） |
| 逐光 | car 仅 spot 光束（localSpotLights）；catapult 仅一盏方向光进体积（注释明说其他光不发光进雾） | **默认全光散射对齐 bob**（GPU_EVAL §3.2），逐光 volumetric 标志默认开、只作 opt-out 调试开关——与 PlayCanvas/Bevy opt-in 的登记差异 |
| 合成 | CameraFrame 后处理链内（bloom/vignette 同链） | 独立 composite pass：`out = scene·T + inscatter`，fog buffer 存预乘 (inscatter, T)，时域历史第二输出 |

Bevy 锚点（GPU_EVAL §3.1）：volumetric_fog σ_ext=0.06、
σ_scat=0.03 → albedo 0.5、g=0.5、ambient 0，预设
`bevy_volumetric()`。bob 锚点：σ=amount 原样、
T=exp(-σd)、height=标高（FOG_CALIBRATION），本层零缩放。

## 文件与登记形态

- `src/params.rt` 参数面+三预设+大声校验；`src/raymarch.rt`
  CPU 参考 march（方向/点/spot 三灯、HG、标高、IGN jitter、
  早退）；`src/reflection.rt` 反射段步进（见文末节）；
  `src/upsample.rt` 半分辨率双边上采样+时域累积；
  `src/probe.rt` 数值场景；`src/selftest.rt` 自测+负向探针；
  `src/lib.rt` / `src/main.rt` 双根（lib 已接 build.ml
  + hb_cli selftest，main 仍可独立编跑探针）。
- `shaders/` **GLSL+WGSL 双份手写登记**（march+composite+
  fullscreen vertex 各一对）：非单一源生成，靠 `probe.ml`
  常量 parity 探针 + hb_gpu `fog_shaders.rt` 登记校验
  （入口名/binding 号/公式 token，含变异负向探针）防双份
  漂移；公式与 Rattle CPU 参考逐项对齐见文末表。
  **shader 未编译未运行**：本机无 glslangValidator/WGSL
  工具链（`which` 实测无），不冒充已验。
- CPU 与 shader 的登记差异见文末对齐表（阴影/深度重建/
  灯数上限/depth_sigma 控制模式等逐项）。
- 无 Python/JS；全文件 ≤1000 行（探针逐个核）；Rattle
  一律 `--unproved`。

## 数值探针（2026-12-31 实测，`ocaml crates/hb_volumetric_fog/probe.ml`）

自测 45 项全过；OCaml 独立解析期望全对。关键数：

| 探针 | 结果 |
|---|---|
| T=exp(-σd) | σ0.06·d10 → 0.548812；σ0.04·d30（car maxDistance）→ 0.301194；σ0.0017·d340（catapult）→ 0.561019 |
| 均匀雾 march vs 解析式 albedo·S·(1-T) | 步数 4/12/16/24/64 全 = 0.349403，误差 ≤1.8e-7（分段积分望远镜式抵消：步数只为沿途阴影/标高变化付费，这正是 PlayCanvas 薄雾敢用 12 步的原因） |
| 标高雾竖直射线（σ0.06，h=5m，d=20） | 64 步 0.127532 vs 解析 0.127550（误差 1.8e-5）；12 步 0.127043（误差 5.1e-4）；T=0.744936 |
| HG 相位 g=0.5 | 前向 0.477465 / 侧向 0.042706 / 背向 0.017684，侧/背比 2.415（GPU_EVAL 登记的与 bob 实测 side≈back 的差异原样在册，预览侧向偏亮、不打分）；球面积分 g=0.5/0.6 均 =1.000001；g=0 → 1/4π |
| 条纹（阴影边、12 步、64 像素 vs 128 步参考） | 中心采样 RMSE 0.001065、相邻像素最大跳变 0.003875（阶梯条纹）；单帧 IGN jitter RMSE 0.001561（阶梯换噪声，如实登记：jitter 单独不降 RMSE）；jitter 逐帧旋转+8 帧时域累积 RMSE 0.000251（降 4.2×）、最大跳变 0.000484（降 8×）——**干净靠 jitter+时域成对**，composite 的 temporal_alpha 即此面 |
| 板条多柱（3 板条、背板 9m、24 步） | 峰 3 个（4 缝中边缘缝不计内峰）、缝内 inscatter ≥0.996114、板条后谷底 ≤0.237313，对比 4.2×（谷底被板条后雾填充是单次散射真行为）；原版几何即可分柱，不需 bob 侧横肋偏离（GPU_EVAL §3.2 登记的预览/验收形态差） |
| 半分辨率上采样（深度阶跃 5m/20m 合成图） | 双线性 RMSE 0.030936；深度双边 RMSE <1e-6（阶跃与半分辨率 texel 边界对齐的合成情形，真实场景为软化而非归零，登记） |
| 局部光 | spot 锥内 3.077562 / 锥外精确 0；point 近 0.229870 / 远 0.000177（1/d²） |
| 成本（854×480） | 半分辨率 24 步 = 2,459,520 shadow tap/帧；半分辨率 12 步 = 1,229,760；全分辨率 64 步 = 26,234,880。默认形态比全分辨率 64 步便宜 10.67×（估算口径为 tap 数，非帧率宣称；真 GPU/llvmpipe 帧率未验） |
| IGN jitter 分布 | 64×64 均值 0.500311，值域 [0,1) 自测全过 |

## 接线口径

已接（线1，2026-12-31）：`tools/build.ml` hb_crates 加
`hb_volumetric_fog`（deps core/std，无 hb 依赖、无 extern，
hb_gpu extern 隔离不受影响）+ hb_cli deps，hb_cli
selftest 面加 `run_dbg!("hb_volumetric_fog", ...)` 一行，
`hb_cli selftest` 真跑本 crate 自测（含越界参数负向探针）。
残余 blocked（如实登记，不冒充）：GPU 后端消费等
GPU_EVAL D2（Extract environment 单一数据源）/D6
（raymarch 方案）拍板与 spike；GLSL/WGSL shader 未编译
未运行（仅 probe.ml 常量 parity）；在此之前本 crate
不进任何验收链，bob 仍是唯一验收真相。

## GPU pass 接线（线5，2026-12-31，上节 D2 残余更新）

Extract environment 面已扩（hb_render
ExtractedEnvironment），契约在 hb_gpu 新增 `fog*.rt`
（不改线3/4 文件）：`fog_pass.rt`（单一数据源契约+校验+
uniform 打包）、`fog_shaders.rt`（shader 登记+校验）、
`fog_selftest.rt`/`fog_main.rt`（独立根自测，56 checks
实测绿，构建命令见 fog_main 头注）。

单一数据源映射（GPU_EVAL §2.3）：`fog_sigma`→σ **原样**
（bob amount 恒等，不发明换算；None/0 = pass 关闭，不
发明默认 σ）；`fog_height`→falloff=1/h（与 bob
ρ(z)=σ·exp(-z/h) 同式，height_base 钉 0，PlayCanvas
heightBase 钳制在 Extract 路径不可达）；`background`→
ambient 色原样、`background_strength`→ambient 强度
（缺省 1 = bob world 默认）；exposure/bloom 透传不消费
（雾在 bloom 前，PlayCanvas 链序）。HG g/steps/scale/
albedo 等为呈现近似参数（默认 g0.5、steps24、scale0.5，
校验域照 PlayCanvas 钳制），不回写场景源。uniform 布局
std140：march 720B（8 vec4+mat4+vec4+8 灯×64B）、
composite 16B，offset 自测回读钉死。灯 >8 大声拒绝不
截断；spot cos_inner≤cos_outer 拒绝（CPU smoothstep
除零/shader 未定义）。

CPU 参考 vs shader 逐项对齐（2026-12-31 核对）：

| 项 | 结论 |
|---|---|
| density/HG/IGN/分段积分/早退 0.01/ambient/tint 折叠 | 同式（常量登记校验锁） |
| jitter 关闭 | 本节补齐：light_count.y 使能位，关=0.5 中心规则（此前 shader 无关闭面、CPU 靠调用方传 0.5） |
| v_uv 原点 | 本节定版：顶左（Vulkan/WebGPU 纹理约定），march 重建 ndc 时 y 翻转（此前未定、且无 vertex shader；本节补 fullscreen 双份） |
| 阴影 | 差异登记：CPU 解析 AABB 三灯全遮精确 0/1；shader 仅方向光 shadow map 单 tap PCF+bias 0.0005，点/spot 无阴影；PlayCanvas 螺旋 tap 偏移未做 |
| 深度 | 差异登记：CPU 直传 scene_distance；shader 前向深度纹理重建（分母钳 1e-4）；half-res depth 生产方式（中心采样/最小值）未定，调用方供 |
| 灯数/逐灯 quad | shader 上限 8 灯单 pass 循环；PlayCanvas 逐灯包围 quad+锥裁剪未采（成本形态差异登记） |
| composite | 双边权重/最近回退/时域/composite 式同式；CPU depth_sigma≤0 纯双线性控制模式无 shader 形，契约要求 >0；sampler 须 linear+clamp-to-edge |
| ambient 色空间 | 残余：Extract background 为 sRGB、march 线性，现原样透传不发明换算，待线3/4 场景面定版 |
| 早退阈值 | 0.01（PlayCanvas 0.005，呈现参数差异登记） |

**真 GPU 雾帧 blocked 登记（不冒充）**：(1) SPIR-V 环：
本机无 glslangValidator/glslc/spirv 工具（实测），fog
march/composite 未手写 SPIR-V（线3 三角手写先例不覆盖
纹理/descriptor 级雾 shader）；(2) 执行面环：HEAD 上
hb_gpu sys 无 shader-module/pipeline/descriptor/draw 面，
线3/4 的 pipeline/shader 面在途未提交、本线不改其文件
也不依赖未提交物；lib.rt 的 fog mod 登记亦属线3/4。
两环通后验收形：SwiftShader 出帧、光柱区亮度>背景
回读断言（帧不进 preview/台账）。在此之前本 crate 与
fog 契约不进任何验收链，bob 仍唯一验收真相。

## 反射段步进（线6，2026-12-31，FOG_CHANNEL §4/§8 探针 7）

混合雾定版下表面/反射 bob 路径追踪 fog-off、雾确定性步进
合成；反射光线每段同样步进（symplect3d 没做、本节补）。
`src/reflection.rt` 是契约 + Rattle CPU 参考：与主射线
同一求积器 `raymarch::march` 沿反射射线再跑一段。

契约：起点 = 反射点（调用方已沿法线偏移
`hit + normal * 0.001`，`reflection_origin()` 为登记
偏移；几何求交自交回避与反射体移出遮挡表归调用方）；
方向 = 单位反射方向（`reflect_dir()`，非单位/入射背离
表面大声拒绝、不静默归一化；HG 相位以反射方向为视线
方向）；段长 d2 = 起点到反射命中面距离（米，≥0，
d2=0 精确恒等；平面段超 `max_distance` 截断并在结果
`truncated` 报告，截断外雾不宣称；环境反射 d2 必须
恰等于 `max_distance`、命中辐亮度为环境色）；命中
辐亮度 L_hit 为 bob fog-off 线性 HDR。合成定版式：
`L_refl_fogged = L_ins_refl(d2) + T(d2) * L_hit`，
`L_pixel = L_ins(d1) + T(d1) * [surface + weight *
L_refl_fogged]`（surface 不含反射贡献防双计，weight
∈[0,1] 越界大声失败）。透射率连乘、inscatter 按段序
衰减相加。

shader 登记：`shaders/volumetric_fog_reflection.
frag.glsl` + `.wgsl` 双份手写（与主 march 同 FogParams
布局、同一分段积分/HG/IGN/早退，输出
`(L_refl_fogged, T(d2))`；GLSL binding 0/1/2 =
params/shadow/segment，WGSL 因 texture/sampler 分离
为 0/1/2/3）。**未编译未运行、无 pipeline 消费**，
`probe.ml` 做公式/契约 token parity；CPU 参考是算术
真相，参考帧不进 preview/台账。

**glossy 路径长 blocked（如实登记）**：bob 不暴露逐弹
射线/路径长度面，glossy/多弹反射无法逐段步进；
`ReflectionKind::Glossy` 在 CPU 契约大声拒绝、shader
返回 fail-close 哨兵 `(0,0,0,-1)`（负透射率不可能
来自真步进，调用方须查），不冒充逐段真步进。
FOG_CHANNEL §4 的有效程长单段近似是调用方逐例登记的
估计，本 crate 不实现成真步进；待 bob 路径长度/AOV
面再升级全式。GPU 探针帧（FOG_CHANNEL §10）仍无反射
面，本节不改变该登记。

实测（`ocaml crates/hb_volumetric_fog/probe.ml`，
自测 45→65 项全过，OCaml 独立解析期望全对）：镜面映雾
探针（均匀 σ0.06、albedo 0.5、常源 S=1，主段 d1=5m
到镜面、反射段 d2=15m 到黑墙，weight=1）像素
0.349403 = 解析式 albedo·(1−exp(−σ(d1+d2)))，无雾
0.000000、仅主段雾 0.129591、反射段 inscatter
0.296715（有雾反射区亮于无雾且亮于不步进反射段）；
T1·T2 = exp(−1.2)。段长截断负向探针：
max_distance=30、d2=100 与 d2=1000 结果相同、
effective_length=30、fogged 0.417351 = 解析式
albedo·(1−exp(−σ·30)) 且 <0.49 未截断渐近（截断外
不宣称）。另有 d2 单调/T 下降、HG 随反射方向
（前向 inscatter > 背向 4×）、环境段、非单位方向/
负 d2/负命中/weight>1/glossy 全部大声拒绝探针。

## per-light quad + shadow atlas（线5，2026-12-31）

FOG_CHANNEL §5 局部灯 pass + §3 遮挡契约落地（方法学
PlayCanvas、不抄代码，分析见 PLAYCANVAS_FOG_ANALYSIS
§3.4/3.5）：`src/local_light.rt` 每盏 omni/spot 包围
quad 单独 march（球求交 + spot 锥二次方程/轴向 slab
裁区间、只加 inscatter 不动 T、解析 transmittance
加权、localSteps 2..=64 默认 12、逐灯
volumetricScattering、linear/inverse-square falloff）；
`src/shadow_atlas.rt` 单 tap 螺旋偏移（黄金角
2.39996、半径 1 texel、slot 内钳制、无 normal
offset、级联/spot 投影/omni 立方体面+归一化深度三
形）；`shaders/volumetric_fog_local.*` 双 shader 登记
（bounding quad draw、additive ONE/ONE、alpha 0），
hb_gpu registry 6→8 + 变异负向探针。实测
`ocaml crates/hb_volumetric_fog/probe.ml` 自测 118 项
全过、local parity 全过、registry 独立根 8/8。
GPU 真跑 blocked：无 shader 编译器、hb_gpu 集成文件
他线在途；验收形与残余见 FOG_CHANNEL §12。bob 仍
唯一验收真相，雾帧不进 preview/台账。
