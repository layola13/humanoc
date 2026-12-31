# hb_volumetric_fog — 屏幕空间 raymarch 体积雾（线6）

2026-12-31。依据 `docs/GPU_EVAL.md` §3 方案 (i) 屏幕空间
raymarch（Bevy 同法）+ PlayCanvas demos 真实参数对照。
**bob 路径追踪 fog 仍是唯一验收真相**：本 crate 是 GPU 实时
预览近似，不产 preview/png、不进相似度台账、不冒充 verify
（GPU_EVAL §2.1/§2.3）。GPU 后端本体未接（决策点 D1/D2/D6
待用户拍板、Extract environment 面未扩），本节只落
shader + CPU 参考 + 数值探针，接线口径见文末。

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
  早退）；`src/upsample.rt` 半分辨率双边上采样+时域累积；
  `src/probe.rt` 数值场景；`src/selftest.rt` 自测+负向探针；
  `src/lib.rt` / `src/main.rt` 双根（lib 已接 build.ml
  + hb_cli selftest，main 仍可独立编跑探针）。
- `shaders/` **GLSL+WGSL 双份手写登记**（march+composite
  各一对）：非单一源生成，靠 `probe.ml` 常量 parity 探针
  锁共享常量（EARLY_EXIT_T、1/4π、IGN 四常量、双边权重式）
  防双份漂移；公式与 Rattle CPU 参考逐行同式。
  **shader 未编译未运行**：本机无 glslangValidator/WGSL
  工具链、无 Vulkan ICD（GPU_EVAL §1.2），编译验证等 GPU
  spike，不冒充已验。
- CPU 与 shader 的登记差异：CPU 阴影为解析 AABB（精确 0/1，
  三灯全遮），shader 为方向光 shadow map 单 tap 硬件 PCF、
  点/spot 暂无阴影；CPU 直传 scene_distance，shader 由
  线性前向深度纹理重建。march 算术本身同式。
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
