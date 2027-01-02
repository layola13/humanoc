# hb_eevee_shader 执行记录（线8）

台账总口径见 `docs/EEVEE_LEDGER.md`（语义抄入 0、未抄 0 ≠
抄完；执行面单独计数）。本文件只记本线 shader 执行增量。
铁律：Rattle `.rt`、`--unproved`、std `.rti` 复用、无
Python、无反射、文件 ≤1000 行、GPL/BSL body 一行不抄、
bob traced 唯一验收、帧只落 `build/`、SwiftShader 为
软件 Vulkan 非真显卡、blocked 大声登记。

## envAtlas 场景烘焙（2027-01-01，blocked #12 出清一项）

- 之前：binding 1 envAtlas 纹理是解析生成渐变
  （`channels::env_color` 方位/高度函数），非场景烘焙。
- 现在：`crates/hb_eevee_shader/src/envbake.rt` 真烘焙——
  八面体 128² texel × 4×4 子采样射线，从捕获点
  (0,0,0.5) 打 welcome frame 值组成的捕获场景：glow
  双盘（spot 位、半径 0.9、emission x3）、地板平面
  y=-1.5（双 spot 真着色）、背景板 z=-1、world 背景
  miss，exp2 fog 距离混合，线性积分后 clamp RGBA8
  （clamp 计数不静默）。解析渐变降为 CPU 对照参考，
  不再上传。
- 实测（probe.ml，SwiftShader 软件 Vulkan）：
  texels 16384、射线 262144、命中 glow 7383 / floor
  67862 / backdrop 66320 / world 120579、clamp
  483 texel、mean rgb 0.1465/0.1794/0.1918、
  max_linear 2.961；严格门 floor+env 2259 words/
  483 instr、sampler envAtlas set0/binding1/used；
  通道五带 854×480 真 draw，env lum 24.7（none
  17.5，+7.2；生成渐变时 +13.2，烘焙更暗如实）、
  all 当时 42.5（+25.0），后经 `270c601` 过冲
  收敛为 27.9（+10.4，见下节）。帧只落
  `build/eevee-shader-gpu/`。
- selftest 50→58（envbake 8：形状/确定性、命中记账、
  glow 线性色相+RGBA8 饱和、地板/背景/world 三区、
  HDR clamp 记账、盘缘部分 texel、与生成渐变差异、
  严格门绑定）。
- 残余 blocked（台账 #12）：捕获几何是烘焙 setup 非
  welcome Extract 几何（body/logo 不在烘焙场景、无
  Eevee sphere-probe pass）；RGBA8 丢 x3 glow HDR
  色相；单 mip 层、roughness lod clamp（后已由
  GGX 预滤波链出清，见末节）；
  planar/shadow 纹理仍生成数据，planar pass / shadow
  atlas 未接。bloom blur/composite 后已自有金字塔
  真执行（合成输入，见下节），场景 HDR 接线仍 blocked。

## bloom 金字塔 + 过冲收敛（`3ddace3`/`92b347f`/`270c601`）

语义面：extract（thr 0.28/knee 0.18/int 1.30）→
4× 9-tap tent down（427×240..26×15）→ 4× up-add
（权重 1.0/0.9/0.8/0.7）→ composite（int
0.60→0.52、sat 1.20→1.15，`270c601` 回敛；
extract 不动）。通道侧 planar 强度 0.5→0.25 对齐
env 尺度 + 双反射能量分配（planar 0.65/env 0.35）
+ PCF 半径 1→2 texel。合成 welcome 向量场景，
非 Eevee bloom pass 接线；RGBA8/no-HDR、Karis、
dirt、temporal、scene-HDR loud blocked。

## compose 复测（HEAD `72dcda9`，2027-01-01）

语义面：无新语义抄入（仍 0，未抄 0 ≠ 抄完）；
本轮只复跑既有发射/分配/双边带钉，未改 shader
语义。执行面（单独计数，SwiftShader 软件 Vulkan
非真显卡，854×480，帧只落 `build/`）：
`probe.ml` + `bloom_probe.ml` 双 exit 0，
selftest 69；通道五带 lum none/env/planar/
shadow/all = 17.5/24.7/26.7/16.2/27.9（delta
+7.2/+9.2/-1.3/+10.4，求和口径 15.1，shadow
中心 4.3/边缘 18.5），与 `270c601` 逐数复现、
无回归；严格门 words 五带 1663/2259/2105/
2988/3742、bloom extract/down/up/composite
613/1466/1557/539，sampler binding/used 全核；
bloom extract 全帧 mean lum 5.3/max 85/暗部
86.3%，金字塔 10 draw halo_gain GPU 5.08/255
（CPU 0.0199）、corner 0.00、glow_px 36492、
core_px 10774（CPU 10776）、core_gain
54.40/255 GPU=CPU、max_gain 107.0/255、final
mean 26.25（scene 21.32）、GPU-vs-CPU mae
0.002B/max 1B/within2 100%，corrupted
composite 被拒。收敛 ≠ 与 bob traced 对齐
（本线无场景帧对照），bob traced 唯一验收。

## envAtlas GGX convolve 预滤波 mip 链（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：`envbake::prefilter_ggx` 自有重实现——
烘焙保留线性 pre-clamp radiance，split-sum
第一项 GGX 重要性采样（V=N、alpha=roughness²、
Hammersley 256 样本/texel、NdotL 加权）卷积
5 级 mip 128/64/32/16/8，roughness=level/4
对齐 fragment lod=roughness×4，level0 与锐
烘焙逐字节相同。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`）：max_linear/级
2.961/2.490/0.923/0.470/0.389 单调降，
mean_linear 均值 0.216→0.223（+3%，不称精确
守恒），clamp texel 483/145/0/0/0，lum std
0.155→0.180→0.148→0.100→0.084。mipmapped
image 87296B 真上传绑定 1（sampler mip
LINEAR、maxLod 4），五带 lum
17.5/25.2/26.7/16.2/28.1（单层
24.7/27.9，lod 0.28 入 level1 如实变亮，
过冲门仍过）；严格门 words 不变（env
2259/483）。负向探针 `HB_ENV_MAX_LOD=0`
逐数复现单层 24.7/27.9，证 mip>0 真采样且
level0 未动；selftest 69→75（envbake +6：
形状/确定性/峰值摊开/std 双边/能量/lod
映射），probe+bloom_probe 双 exit 0、bloom
数字不变。残余 blocked #12：RGBA16F atlas
（各级仍 RGBA8，后已出清见下节）、BRDF
LUT/多重散射、Extract 几何 probe 烘焙；
bob traced 唯一验收。

## envAtlas RGBA16F HDR atlas（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：`envhdr.rt` 自有 f32↔f16 编解码
（round-to-nearest-even、双向 subnormal、
inf/nan 保留；自 envbake 拆分守 1000 行），
`prefilter_ggx` 每级产 RGBA16F HDR level +
RGBA8 clamped 参考 level，`sample_mip_hdr`
为 textureLod 的 HDR CPU 镜像。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`）：174592B 真上传
绑定 1（fmt 97 R16G16B16A16_SFLOAT、mips 5），
stored peak 2.961/2.490/0.923/0.470/0.389
逐级对齐线性峰，RGBA8 would-clamp
483/145/0/0/0 降为计数参考。五带 lum
17.5/26.5/26.7/16.2/28.6（RGBA8 时代
25.2/28.1），env delta +7.7→+9.0、all
+10.6→+11.0，none/planar/shadow 不变。
负向探针：HDR 门 env delta>8.0；
`HB_ENV_MAX_LOD=0` env 26.3（level0 HDR
delta +8.7，mip>0 另证）；坏 ICD exit 3；
selftest 75→78（codec/stored 峰/HDR 采样），
probe+bloom_probe 双 exit 0、bloom 数字不变。
残余 blocked #12：Extract 几何 probe 烘焙、
BRDF LUT（后已出清见下节）/多重散射、planar
pass、shadow atlas/tilemap/VSM、bloom 金字塔
RGBA8/no-HDR 仍 blocked；bob traced 唯一验收。

## split-sum BRDF LUT（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：`brdflut.rt` 自有 GGX 积分 split-sum
第二因子，64²（NdotV×roughness）× Hammersley
1024 样本/texel，A=∫(1-Fc)Gvis、B=∫Fc·Gvis
（Smith GGX G），表积分生成非上游数据搬运；
env 项 ad-hoc Schlick×(1-0.5r) → prefiltered×
(F0*A+B)，planar 保持 Schlick，双反射分配不变。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`）：RGBA16F 32768B
绑定 4（fmt 97）真上传采样，env samplers
1→2、all 3→4 严格门核 binding/used，env
words 2259→2343、all 3742→3826。max A+B
1.0000、head 1.0000/0.0000、floor(0.5,0.07)
0.9687/0.0314、graze 0.1105/0.8446、rough1
head 0.3164/0.0000。五带 lum
17.5/26.2/26.7/16.2/28.5，env delta
+9.0→+8.7、all +11.0→+10.9，余带不变。
负向探针：清零 LUT env delta 0.0 exit 1 被门
抓住；`HB_ENV_MAX_LOD=0` delta +8.5；坏 ICD
exit 3。selftest 78→84，probe+bloom_probe 双
exit 0。残余 blocked #12：多重散射能量补偿、
sheen/clearcoat/transmission LUT、Extract
几何 probe 烘焙、planar pass、shadow
atlas/tilemap/VSM、bloom RGBA8/no-HDR；
bob traced 唯一验收。

## multi-scatter compensation + 专家求助文档（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：`brdflut` 补 Kulla-Conty 多重散射能量
补偿自有重实现（公开公式、非上游 body/LUT 数据）：
Eavg(roughness)=2∫E(μ)μdμ 自 LUT 行 texel 导出、
打包进 RGBA16F B 通道（原 0），env 因子
F0*A+B → F0*A+B+ms，
ms=(1-E)*Favg^2*Eavg/(1-Favg(1-Eavg))，
Favg=F0+(1-F0)/21；GLSL 单源 `env_term_glsl`
（channels 预lude 改调用，守 1000 行）与 CPU
`specular_factor_ms` 同式，channels CPU 镜像
签名带 eavg。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`）：eavg_r0 1.0000、
eavg_r1 0.3843、rough1 单散射 A+B 0.3164、
白炉补偿 furnace_rough1 1.0000（自测六点
ndv/r 网格 ±0.02、介电份额 <0.02、零 Eavg
exact no-op、GLSL pin）；env/all words
2343/3826 → 2551/4034（+208，严格门 sampler
binding/used 不变）；五带 lum
17.5/26.2/26.7/16.2/28.5 逐数不变——通道场景
低粗糙介电 ms 量级 <0.1 lum 舍入，如实登记，
执行证据为 words/严格门/白炉自测非画面增亮。
负向探针 `HB_ENV_MAX_LOD=0` env 26.0/delta
+8.5 复现 mip 证伪臂；selftest 84→86，
probe+bloom_probe 双 exit 0、bloom 数字不变
（halo_gain 5.08/255、core_px 10774）。
残余 blocked #12：常数环境积分极限（无方向性
多 bounce）、sheen/clearcoat/transmission LUT、
Extract 几何 probe 烘焙、planar pass、shadow
atlas/tilemap/VSM、bloom RGBA8/no-HDR；
bob traced 唯一验收。

同轮交付 `docs/EEVEE_EXPERT_HELP.md` 专家求助
需求说明（用户问「文档呢」优先交付）：背景
（Rattle+Vulkan/SwiftShader、bob traced 唯一
验收、PlayCanvas 卡 device 层、Eevee 语义重
实现 GPL 不抄）、当前实测数（welcome/car
mean/bright/core/halo/dark vs bob、bloom/
reflect、floor zone、五带与本轮 ms）、难点
（源面积/env 双计/tonemap/floor zone 超额/
G 缺口/car 反射 core 等）、已试方法与负结果表、
Q1–Q18 逐条求助问题、约束与验收判据；数据
以仓内 docs 与 git log 实测为准不编数。

## envAtlas GGX convolve 双线性源采样 + 专家文档更新（2027-01-01）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：convolve 源采样最近 texel → 双线性八面体
采样，新 `envsample.rt`（70 行，自 envbake 拆分守
1000 行，envbake 987 行）——边 tap 镜像折叠+翻轴
（八面体缝等同）、权重和 1、texel 中心精确；
`sample_linear` 公开形态不变。最近采样使 GGX
重要性样本吸附 texel 中心，低粗糙 mip 级继承锐
glow 盘 texel 台阶/firefly。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`，同树基线先逐数复现
selftest 86/五带/envmip 后对照）：envmip peak
2.961/2.490→2.491/0.923/0.470→0.467/0.389→0.395，
mean_linear 各级变化 ≤0.0002，五带 lum
17.5/26.2/26.7/16.2/28.5 逐数不变——量级小如实
登记，收益为采样正确性非画面数字。selftest
86→87（常数 bake 全级均值 0.7±0.002 + texel 界
连续性臂；注 Rattle `.all`/iter_mut 语义与预期
不符，改显式循环/索引赋值），probe+bloom_probe
双 exit 0，负向臂 `HB_ENV_MAX_LOD=0` env
26.0/delta +8.5 复现。残余 blocked #12：256
样本/texel 固定、源单级 level0 无 pdf 选源 mip、
Extract 几何 probe 烘焙、sheen/clearcoat/
transmission LUT、planar pass、shadow
atlas/tilemap/VSM、bloom RGBA8/no-HDR；bob
traced 唯一验收。

同轮更新 `docs/EEVEE_EXPERT_HELP.md` 至
`ce5d8a2` 快照：调度快照数（welcome core 6.41 vs
4.69、bright 11.86 vs 14.95、地板 zone 52.19 vs
39.59，与仓内轮次口径不同处并列标注不混算）、
各线最新真执行清单、地板区 capture 归一
43.88 vs 39.59、负结果表追加五项、Q19–Q22
（ACES/AgX/Filmic、VSM、temporal/Karis、GGX
convolve 采样预算）、约束追加独立不依赖
Blender/PlayCanvas 与 pc 青光缺失待后修。

## envAtlas convolve pdf source-mip 真执行（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：二选一选 pdf source-mip（sheen/clearcoat/
transmission LUT 仍 blocked 登记）。此前 256
Hammersley 样本/texel 全读源 level0：尾部样本代表
大立体角却取一个锐 texel，glow 亮 texel 以
firefly 形式进粗糙级，峰由采样方差而非 lobe
积分决定。现 `envsample.rt` 自有重实现公开
solid-angle 选级：GGX pdf（V=N，pdf_L=D/4）→
样本立体角 1/(N·pdf)、源 texel 立体角
4π/128²（八面体 texel 非等面积，取均值登记为
近似）、源 lod=0.5·log2(Ωs/Ωp) clamp 0..7；
源金字塔 128→1（dest texel 四子中心双线性
tent 下采样、缝折叠继承、常数场精确），样本
三线性读源。峰样本 lod 0、尾样本读模糊源级。
envbake 自测拆 `envbake_selftest.rt` 守 1000 行
（envbake 658 行，公开 API 不变）。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`，同树基线先逐数复现
selftest 87/五带/envmip 后对照）：src_lod_mean
各级 0/0.678/2.025/2.633/3.000、src_lod_max
0/6.003/4.046/3.223/3.000（rough1 全样本
lod≈3 即 Ω 比 64，公式自洽）；envmip peak
2.961/2.491→2.496/0.923→0.931/0.467→0.466/
0.395→0.383，mean_linear 粗糙级微升（L4
0.1971/0.2341/0.2373→0.2002/0.2375/0.2403，
尾样本模糊源把 glow 能量摊回暗 texel 而非
单 texel 命中/错过），五带 lum
17.5/26.2/26.7/16.2/28.5 逐数不变（0.1 lum
舍入内，如实登记量级小；收益为尾样本积分
正确性与 lod 统计证据非画面数字）。selftest
87→88（峰 lod0/尾 lod 单调/rough1 峰 lod≈3/
金字塔形状/常数场任意 lod 精确/glow 峰随 lod
摊降/chain lod 统计随粗糙升，固定 level0 全零
会被抓住），probe+bloom_probe 双 exit 0
（bloom halo_gain 0.0199、core_px 10776、
GPU-vs-CPU mae 0.002B/max 1B 不变）。负向探针：
`HB_ENV_MAX_LOD=0` env 26.0/delta +8.5 复现
证伪臂（level0 未动）；坏 ICD harness exit 3
BLOCKED vkCreateInstance、channel 帧 mtime
不变无假帧。残余 blocked #12：256 样本/texel
固定（逐级预算未缩放）、八面体 texel 等面积
近似、Extract 几何 probe 烘焙、sheen/
clearcoat/transmission LUT、planar pass、shadow
atlas/tilemap/VSM、bloom RGBA8/no-HDR；bob
traced 唯一验收。

同轮刷新 `docs/EEVEE_EXPERT_HELP.md` 快照基线至
HEAD `4758b81` 及各线最新轮（线1 bloom 四次
源衰减、线2 thin/BSSRDF、线3 mirror-ray/LTC
cone/VSM LOD、线4 planar coverage、线5 PCSS/
SH/SSS entry、线6 scene-linear HDR AgX/Filmic+
Karis、线7 HiZ raymarch、线8 本轮 pdf
source-mip），口径分开不混算，pc 青光缺失待修
保留登记。

## envAtlas convolve 逐级采样预算真执行（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：此前 convolve 每级固定 256 样本/texel，
粗糙级 lobe 立体角大却与锐级同预算。现
`envbake::prefilter_samples(level)` 逐级缩放：
level0 锐拷贝 0、level1..4 为 256/512/1024/2048
（粗糙度每升一级样本翻倍）；texel 数逐级 1/4，
总工作量 1,966,080 样本 vs 固定 256 的
1,392,640（+41%，有界）。预算真进 Hammersley
序列与 pdf source-lod 公式（N 越大每样本立体角
越小、读源越锐），`EnvMipChain.samples` 记录
实际花费，main.rt envmip 行打印。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`，基线为上一节
`da0208e` 逐数）：level1 预算不变逐数复现
（peak 2.496、src_lod_mean/max 0.678/6.003）；
level2 peak 0.931→0.920、src_lod_mean
2.025→1.528（降 0.497≈0.5·log2(2) 理论值）、
max 4.046→3.568；level3 peak 0.466→0.465、
src_lod_mean 2.633→1.634（降 0.999≈1.0 理论
值）；level4 peak 0.383 不变（3 位小数）、
mean_linear 0.2002/0.2375/0.2403→
0.1999/0.2370/0.2399（源更锐、glow 向暗 texel
摊布略减）、src_lod_mean/max 3.000→1.500 精确
（rough1 时 alpha=1、D 为常数，全样本同 lod，
2048 样本恰降 0.5·log2(8)=1.5）。五带 lum
17.5/26.2/26.7/16.2/28.5 不变，量级小如实
登记（收益为粗糙级积分预算与 lod 自洽，非画面
数字）。selftest 88→89（调度精确
0/256/512/1024/2048、总工作量 1,966,080、
level4 lod 均值/最大值 ≈1.5——只贴调度标签
不接线时 lod 均值停在 3.0 会被抓住），
probe+bloom_probe 双 exit 0（bloom halo_gain
0.0199、core_px 10776、GPU-vs-CPU mae
0.002B/max 1B 不变）。残余 blocked #12：八面体
texel 等面积近似、Extract 几何 probe 烘焙、
sheen/clearcoat/transmission LUT、planar pass、
shadow atlas/tilemap/VSM、bloom RGBA8/no-HDR；
bob traced 唯一验收。

## envAtlas convolve 精确八面体 texel 立体角（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：二选一选 envAtlas GGX convolve 真 lobe
（sheen/clearcoat/transmission LUT 本线仍 blocked；
线2 已在 material crate 重生成 sheen/clearcoat
方向反照率 LUT `d003226`，本线 shader 采样接线
未做、transmission LUT 未做，分开登记不代报）。
此前 pdf source-lod 的源 texel 立体角取均值
4π/128²（等面积近似登记残余），源金字塔下采样
为 uv 面积 tent 均值。八面体 texel 实际非等面积：
decode 的未归一 q(p) 在中央菱形与折叠角区均为
p 的仿射形、|q|₁=1、det(q,q_px,q_py)=±1，故
dΩ=4/|q|³·du·dv，单位方向 d 下一 texel 立体角
Ω=4(Σ|dᵢ|)³/size²——极点/轴 4/size²、体对角
4·3√3/size²、比 5.196、全图积分恰 4π。均值形
把 lod 在极点误设 −0.83、对角 +0.36。现
`envsample::octa_texel_solid_angle` 精确式进
`ggx_source_lod(alpha, ndoth, dir, ...)`（dir 为
反射样本方向），源金字塔 4 tap 改立体角加权均值
（dest texel = 区域立体角平均辐射、非常数 uv
平均；权重归一、常数场仍精确），
`EnvMipChain.source_lod_min` 新增统计、main.rt
envmip 行打印。残余：texel 立体角中心求值
（极点 texel 与 texel 积分差约 2%）、split-sum
V=N lobe 无视角依赖、Extract 几何 probe 烘焙。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`，同树基线先逐数复现
selftest 89/五带/envmip 后对照）：src_lod_mean
0/0.678→0.696/1.528→1.507/1.634→1.595/
1.500→1.461，src_lod_min 0/0/0.139/0.811/1.137、
src_lod_max 0/6.003→6.776/3.568→4.321/
2.225→2.972/1.500→2.318——rough1 旧形全样本
同 lod 1.500，精确形 spread 1.181（理论极点
2.326/对角 1.137，实测 max 2.318、min 1.137
逐数对上）；envmip peak
2.961/2.496→2.497/0.920/0.465/0.383，
mean_linear 各级微降 ≤0.0002（L4
0.1999/0.2370/0.2399→0.1997/0.2368/0.2397），
五带 lum 17.5/26.2/26.7/16.2/28.5 逐数不变
（量级小如实登记，收益为 lobe 积分的源级选择
与金字塔均值口径正确性，非画面数字）。
selftest 89→90（极点/对角 Ω 锚点、比 5.196、
texel 中心 Ω 和=4π、rough1 lod 极点−对角差
1.189、chain L4 spread>0.8；均值面积形比 1、
lod 差 0、spread 0 全被抓住），probe+
bloom_probe 双 exit 0（bloom halo_gain
0.0199、core_px 10776、GPU-vs-CPU mae
0.002B/max 1B 不变）。负向探针：
`HB_ENV_MAX_LOD=0` env 26.0/delta +8.5 复现
证伪臂；坏 ICD harness exit 3 BLOCKED
vkCreateInstance、channel 帧 mtime 不变无假帧。
残余 blocked #12：Extract 几何 probe 烘焙、
sheen/clearcoat 本线采样接线 + transmission
LUT、planar pass、shadow atlas/tilemap/VSM、
bloom RGBA8/no-HDR；bob traced 唯一验收。
pc 青光缺失待 eevee 正确后回修，保留登记
（见 EEVEE_EXPERT_HELP §6.8）。

## sheen/clearcoat shader sampling 真接线（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：消费线2 LUT 语义（`d003226` 重生成、
`41dd607` 纹理绑定）——E(mu, roughness) 方向
反照率、17×9 网格 mu=(i/16)²/rough=(j/8)²、
sqrt 坐标双线性、Charlie sheen 原始 lobe 掠射
E>1 故执行层带 1/max(1.02E,1) 归一、clearcoat
GGX F0=0.04 高度相关 Smith。表值不抄线2 更不抄
上游 GPL `eevee_lut.cc`：本线新模块 `lobelut`
以确定性分层半向量求积（逆 CDF、128×64
strata/texel）自有重积分两 lobe。存储一张
RGBA16F 17×9（1224B）binding 5：R=原始 sheen
E、G=coat E、B=归一 sheen env E（≤0.99）、A=1；
fragment 按 sheen/coat 两 roughness 各 fetch
一次，uv=(sqrt(mu)·16+0.5)/17、
(sqrt(rough)·8+0.5)/9 使节点落 texel 中心，
硬件 linear 与 CPU 节点双线性权重逐数一致。
接线进 channels env prelude（split-sum env 项
之后）：lobe 项 = envSample·envIntensity·
(sheenColor·sheenW·sheenEnvE + coatW·coatE)，
基 env 项乘嵌套衰减 (1−sheenW·sheenEnvE)·
(1−coatW·coatE)。lobeParams/sheenColor 由
frame 按行绑定（welcome 行有 coat 0.6/0.1、
无 sheen closure 故 sheenW=0 登记不发明）；
零权重精确 no-op。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`，同树基线先复现五带
17.5/26.2/26.7/16.2/28.5）：selftest 90→95
（形状/确定性重烘 byte 一致、原始 sheen
max E 17.5082 掠射 mu0.02/r0.1 E 2.8098>2
归一后 0.9804、coat max 0.9727≤1 头向光滑
0.04、body coat E(mu0.5,r0.1) 0.0719、节点
精确/单调、越界饱和负向、f16 存储回读、
零权重 no-op/coat 项/归一 sheen 项 CPU 镜像、
GLSL 双 fetch pin；frame body 行 lobeParams
打包 0/0.5/0.6/0.1 探针）。strict gate：
env sampler 2→3（envAtlas1/brdfLut4/lobeLut5
全 used）、all 4→5，env words 2551→3068、
all 4034→4547。probe+bloom_probe 双 exit 0，
五带逐数不变（floor coat/sheen 权重 0，
fetch 真执行但项为零，如实登记非画面收益；
非零路径证据为 body 打包探针 + CPU 镜像 +
gate used）。负向探针：`HB_ENV_MAX_LOD=0`
env 26.0/delta +8.5 证伪臂复现；坏 ICD
harness exit 3 BLOCKED vkCreateInstance、
channel 帧 mtime 不变无假帧。残余 blocked
#12：transmission LUT、split-sum V=N 无视角
依赖 lobe、Extract 几何 probe 烘焙、planar
pass、shadow atlas/tilemap/VSM、bloom
RGBA8/no-HDR、本线 sheen 直接光项（welcome
无 sheen closure）；bob traced 唯一验收。
pc 青光缺失待 eevee 正确后回修，保留登记。

## transmission LUT 真接线（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：`lobelut` A 通道（原常数 1）改为自有
求积 transmission E——单界面 IOR 1.5 方向透射
率，能量分配口径（入射通量透射份额，光滑极限
1−F_exact(mu)、与 exact-F 反射 E 之和为白单散射
反照率 ≤1；eta² 辐射/立体角压缩因子未折入，
登记残余——离线 brute L 空间 Walter BTDF 积分
= E/eta²，roughness≥0.25 差 ≤2.4% 对拍）。
估计量同 coat 分层 GGX 半向量（128×64
strata/texel）：权重 (1−F_exact(V·H))·G·(V·H)/
(NoV·NoH)，G 在折射方向 |NoL| 处求值、折射线
不从表面下方离开的面元贡献 0；多散射透射回收
未含（粗糙头向掩蔽损失如实）。表值不抄上游
GPL。接线进 channels env prelude 第三 fetch
（`.a`）：transmission 项 =
envSample·envIntensity·albedo·transW·transE
（albedo 染色、薄面口径，无厚度/衰减/折射
偏移），基 env 项嵌套衰减再乘
(1−transW·transE)。transmissionParams
(weight, roughness, 0, 0) 新 loose uniform 由
frame 按行绑定（welcome 无 transmission
closure 故 weight 0 登记不发明、roughness 取
行值）；零权重精确 no-op。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`，基线上一节五带
17.5/26.2/26.7/16.2/28.5）：selftest 95→96
（transmission 锚点：光滑 head 0.9600/mid
0.9096/graze 0.1117 对 1−F_exact
0.96/0.9108/0.1089、max_trans_e 0.9600≤1
被动、rough1 head 0.8808 掩蔽损失、rough1
graze 0.7790>mid 0.7081 面元朝向升、f16 A
通道回读、transmission CPU 项精确式、GLSL
三 fetch pin；frame body transmissionParams
打包 0/0.25/0/0 探针）。strict gate sampler
不变（env 3/all 5 全 used），env words
3068→3274、all 4547→4753，uniforms env
17→18/all 21→22、block 256B/416B。probe+
bloom_probe 双 exit 0（bloom halo_gain
0.0199、core_px 10776、mae 0.002B 不变），
五带逐数不变（floor transmission 权重 0，
fetch 真执行但项为零，如实登记非画面收益；
非零证据为 CPU 镜像 + 打包探针 + gate
used）。负向探针：`HB_ENV_MAX_LOD=0` env
26.0/delta +8.5 证伪臂复现；坏 ICD harness
exit 3 BLOCKED vkCreateInstance、channel 帧
mtime 不变无假帧。残余 blocked #12：
transmission eta² 辐射因子/厚度衰减/多散射
回收、split-sum V=N 无视角依赖 lobe、Extract
几何 probe 烘焙、planar pass、shadow
atlas/tilemap/VSM、bloom RGBA8/no-HDR、本线
sheen/transmission 直接光项（welcome 无对应
closure）；bob traced 唯一验收。pc 青光缺失
待 eevee 正确后回修，保留登记。

## per-lobe 方向 envAtlas 真采样（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：此前 sheen/clearcoat/transmission 三 lobe
共用基 env 的 `envSample`（反射向、基粗糙度 lod）
乘各自方向反照率 E——方向与 lod 双错：sheen 是宽
逆反射 lobe，掠射时反射向贴地平线/暗地面，恰在
sheen E 峰值处系统性低估（专家文档 Q23）；coat
粗糙度 0.1 却读基粗糙度 0.25 的 lod，env 过模糊；
transmission 光自表面后方透入，反射向采样读的是
env 的错误半球。本轮三 lobe 各自方向/lod 真采样
envAtlas（`lobelut::lobe_env_dirs_cpu` /
`lobe_env_lods_cpu`，GLSL 镜像）：sheen 法线向、
lod 2+2·roughness（辐照度口径近似，宽半球积分，
无 SH/Charlie 加权 env 积分，登记残余）；coat
反射向（复用 `envUv`）、lod coatRoughness·4；
transmission 折射向 `refract(-v, n, 1/1.5)`、lod
transmissionRoughness·4（eta<1 入射密介质，k 恒
正不返零向量）。嵌套衰减与 E 表不变；常数环境下
三采样相等、项与旧共享式逐数等价（能量不变，
selftest 精确式钉住）。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`，同树基线先复现五带
17.5/26.2/26.7/16.2/28.5、selftest 96）：selftest
96→97（头向 dirs 塌缩 n/n/−n、掠射 transmission
dir z −0.7572 低于表面/coat z +0.2000/sheen z
1.0000、lods sheen 3.00/coat 0.40/trans 1.00 于
roughness 0.5/0.1/0.25、合成亮上暗下环境对拍
sheen 1.0000/coat 0.2000/trans 0.0000 vs 旧共享
0.2000、GLSL 三方向采样 pin + 旧
`envSample * envIntensity` 形负向断言不存在）。
strict gate sampler 不变（env 3/all 5 全 used），
env words 3274→3998、all 4753→5473（两处八面体
编码 + 三次 textureLod 真 lowering）。probe+
bloom_probe 双 exit 0（bloom halo_gain 0.0199、
core_px 10776、mae 0.002B 不变），五带逐数不变
17.5/26.2/26.7/16.2/28.5（floor 三 lobe 权重 0、
body 带无 env 通道，fetch 真执行但项为零，如实
登记非画面收益；非零证据为 CPU 方向对拍 +
GLSL pin + gate words）。负向探针：
`HB_ENV_MAX_LOD=0` env 26.0/delta +8.5 证伪臂
复现；坏 ICD harness exit 3 BLOCKED
vkCreateInstance、channel 帧 mtime 不变无假帧。
残余 blocked #12：sheen 法线向 lod 映射为辐照度
近似（无 SH 积分）、transmission eta² 辐射因子/
厚度衰减/多散射回收、split-sum V=N 无视角依赖
lobe、Extract 几何 probe 烘焙、planar pass、
shadow atlas/tilemap/VSM、bloom RGBA8/no-HDR、
本线 sheen/transmission 直接光项（welcome 无
对应 closure）；bob traced 唯一验收。pc 青光
缺失待 eevee 正确后回修，保留登记。

## shadow PCF 圆盘边缘权重真接线（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：此前 shadow 通道是 3×3 均匀盒 PCF、tap
间距 2 texel（支撑半径 3 texel）：半平面边缘
oracle（圆盘光源精确可见度=圆弓形面积）诊断
mae 0.0627、max 0.2238、最大阶跃 1/3——盒核
阶跃与方形支撑各向异性是半影锯齿来源，非增益
问题。本轮换 5×5 可分离圆盘边缘权重
`sqrt(1-(i/2.5)^2)` 归一化、tap 间距 1 texel、
支撑半径 2.5 texel（`crate::shadowpcf` 自
channels 按行数上限语义拆分，公开名 wrapper
保持；CPU `pcf_cpu` 与 GLSL prelude 同权重单源
`PCF_WEIGHTS`，归一化 1.000006）。oracle：
mae 0.0627→0.0308、max 0.2238→0.1240、阶跃
1/3→0.248；对旧支撑 3 圆盘 mae 仍 0.0390。
支撑 3→2.5 texel 变窄是登记取舍（半影略窄
换梯度保真），全影 0 精确、全亮 1（f32 舍入
1e-6 内）。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`，同树基线先复现五带
17.5/26.2/26.7/16.2/28.5、selftest 97）：
selftest 97→98（权重和 1/对称/比值 0.6 与
0.9165 圆盘边缘、梯度 partial ≥16 步且阶跃
≤0.25、GLSL 25 tap + 中心权重 pin + 旧
`shadowSum / 9.0` 与 2-texel 间距负向断言
不存在）。strict gate sampler 不变（shadow 1/
all 5 全 used），shadow words 2988→4652、all
5473→7141（25 tap 成本如实登记）。probe+
bloom_probe 双 exit 0（bloom halo_gain 5.08/
255、core_px 10774、mae 0.002B 不变），五带
逐数不变 17.5/26.2/26.7/16.2/28.5（半影带
窄、带均值 0.1 lum 分辨率下量级小，如实登记
非画面收益；非零证据为 oracle + CPU 梯度
审计 + gate words）。负向探针：
`HB_ENV_MAX_LOD=0` env 26.0/delta +8.5 证伪臂
复现；坏 ICD harness exit 3 BLOCKED
vkCreateInstance、channel 帧 mtime 不变无假帧。
残余 blocked #12：生成圆盘深度非 shadow
atlas/tilemap/VSM、非 Extract 几何 shadow
pass、nearest 比较采样（无硬件线性 compare
filtering）、固定半径无 blocker-search/PCSS
半影缩放、sheen 法线向 lod 辐照度近似、
transmission eta²/厚度/多散射、split-sum
V=N、Extract 几何 probe 烘焙、planar pass、
bloom RGBA8/no-HDR、直接光 sheen/transmission
项；bob traced 唯一验收。pc 青光缺失待 eevee
正确后回修，保留登记。

## BRDF LUT sqrt 节点轴真接线（2027-01-01，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：split-sum BRDF LUT 此前线性轴
（u=NdotV、v=roughness、texel 中心
(i+0.5)/64），掠射/低粗糙角 B 陡峭区插值
欠分辨，且端点 mu=1/r=0 只能 clamp 到
(0.992, 0.008) texel。离线 oracle（同估计量
8192 样本直接积分对拍 12×9 掠射加权探针
网格）：线性轴插值 mae 0.00227/max 0.02472。
本轮换 sqrt 节点轴（同 lobelut 口径）：
mu=(i/63)²、roughness=(j/63)² 节点落 texel
中心、双端点精确节点，GLSL uv=
(sqrt(vec2(NdotV,roughness))*63+0.5)/64，
CPU `sample_cpu`/`sample_eavg_cpu` 节点空间
双线性镜像；Eavg 改 u=sqrt(mu) 代换
4∫E(u²)u³du 节点梯形（非均匀 mu 节点权重
真改，非只贴标签）。oracle 同网格 sqrt 节点
mae 0.00137/max 0.00839（max 约 1/3）；
仓内 `interp_error_audit`（共享 1024 样本
估计量、只隔离插值误差）mae 0.00024/max
0.00229，main.rt 打印、selftest 门
mae<0.003/max<0.015 + GLSL sqrt pin/旧线性
uv 负向断言。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`，同树基线先复现
selftest 98/五带 17.5/26.2/26.7/16.2/28.5）：
selftest 98→99；锚点 head_ab 1.0000/0.0000
（端点精确节点）、floor 0.9686/0.0314、
graze 0.1089/0.8546（旧 0.1105/0.8446）、
rough1 0.3073/0.0000（旧 centre-clamp
0.3164，真值 H 求积 0.3068）、eavg_r0
1.0003/eavg_r1 0.3768（旧 1.0000/0.3843，
r=1 行真节点 + u³ 权重）、furnace_rough1
1.0000、max_a_plus_b 1.0001。strict gate
sampler 不变（env 3/all 5 全 used），env/all
words 3998/7141→4037/7180（sqrt lowering
+39）。probe+bloom_probe 双 exit 0（bloom
halo_gain 0.0199、core_px 10776 不变），五带
逐数不变 17.5/26.2/26.7/16.2/28.5（floor
ndv/roughness 落点插值变化在 0.1 lum 舍入
内，如实登记非画面收益；收益为 LUT 采样
精度与端点真值）。负向探针：
`HB_ENV_MAX_LOD=0` env 26.0/delta +8.5
证伪臂复现；坏 ICD harness exit 3 BLOCKED
vkCreateInstance、channel 帧 mtime 不变无
假帧。残余 blocked #12：1024 样本/texel
估计量噪声（掠射 texel 与 524288 样本差
约 0.008）、split-sum V=N 无视角依赖 lobe、
sheen 法线向 lod 辐照度近似、transmission
eta²/厚度/多散射、Extract 几何 probe 烘焙、
planar pass、shadow atlas/tilemap/VSM、
bloom RGBA8/no-HDR、直接光 sheen/
transmission 项；bob traced 唯一验收。
pc 青光缺失待 eevee 正确后回修，保留登记。

## BRDF LUT VNDF 可见法线采样真接线（2027-01-02，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：split-sum LUT texel 积分此前按 H 分布
重要性采样，估计量权重 Gvis=G·VdotH/(NdotH·
NdotV) 在掠射视角无界，是 texel 噪声主源
（上轮登记残余：1024 样本/texel 掠射 texel 与
524288 样本差约 0.008）。本轮换可见法线分布
（VNDF）采样（已发表 Heitz 2018 采样形态自有
重实现，Eevee GPL/BSL body 一行不抄）：拉伸 V
入半球构型、采样可见法线球冠、反拉伸得 H；
D_v(H)=G1(V)·max(0,VdotH)·D(H)/NdotV 使估计量
权重化简为 G1(L)≤1（可分离 Smith），无掠射
firefly texel。离线 oracle（OCaml，掠射加权
12×9 探针网格对 524288 样本参考）：1024 样本
旧 H 采样 mae 0.00151/max 0.01016 → VNDF mae
0.00040/max 0.00138（mae 约 1/4、max 约 1/7）；
两估计量在 524288 样本交叉一致 max diff
0.00015，是方差改进非模型变更。仓内新增
`estimator_error_audit`（12 掠射探针、1024 对
65536 样本）main.rt 打印 est_mae/est_max、
selftest 门 mae<0.001/max<0.004（旧估计量离线
数会双双触发）。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`，同树基线先复现
selftest 99/五带 17.5/26.2/26.7/16.2/28.5）：
selftest 99→100；est_mae 0.00054/est_max
0.00149；锚点 graze 0.1089/0.8546→
0.1097/0.8562（524288 真值 0.10963/0.85584，
向真值靠拢）、head 1.0000/0.0000、floor
0.9686/0.0314、rough1 0.3073 不变、eavg_r0
1.0003/eavg_r1 0.3768→0.3772、furnace_rough1
1.0000、max_a_plus_b 1.0001→1.0000；interp
审计 mae 0.00024 不变、max 0.00229→0.00284
（如实登记，共享估计量相关误差减小后插值
误差更显形，仍远低于门 0.015）。strict gate
sampler/words 不变（env 4037/all 7180，GLSL
未动），probe+bloom_probe 双 exit 0，五带逐数
不变 17.5/26.2/26.7/16.2/28.5（floor 落点
LUT 变化在 0.1 lum 舍入内，如实登记非画面
收益；收益为 LUT texel 真值精度）。负向探针：
`HB_ENV_MAX_LOD=0` env 26.0/delta +8.5 证伪臂
复现；坏 ICD harness exit 3 BLOCKED
vkCreateInstance、channel 帧 mtime 不变无假帧。
残余 blocked #12：1024 样本估计量残余噪声
（mae 0.00040 量级）、split-sum V=N 无视角依赖
lobe、sheen 法线向 lod 辐照度近似、transmission
eta²/厚度/多散射、Extract 几何 probe 烘焙、
planar pass、shadow atlas/tilemap/VSM、bloom
RGBA8/no-HDR、直接光 sheen/transmission 项；
bob traced 唯一验收。pc 青光缺失待 eevee
正确后回修，保留登记。

## shadow PCSS blocker search 真接线（2027-01-02，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：此前 shadow 通道固定半径 PCF（5×5 圆盘
边缘权重、1 texel 间距），半影宽与接收面深度
无关——接触处过软、远处过硬。诊断先行：离线
OCaml oracle（圆盘深度、0.001 uv 步进跨盘缘）
固定 PCF partial 步数在接收深度 0.32/0.45/0.70
恒 16。本轮 PCSS 自有重实现（Eevee GPL/BSL body
一行不抄）：同一 depth 图第二 view 非 compare
采样（binding 6 shadowDepth，plain depth .r；
compare tap 仍 binding 3 shadowMap），5×5
blocker search（3 texel 间距、支撑 7.5 texel）
平均遮挡深度，penumbra = lightRadiusUv(0.05,
shadowParams.w) × (zRecv−zBlocker)/zBlocker，
PCF 间距 scale = clamp(penumbra/支撑, 0.5, 4)，
无 blocker 时 min scale。CPU/GLSL 单源
`crate::shadowpcf`（prelude 自 channels 移入，
channels 974 行守上限），branchless step 累积
镜像 CPU blocker_avg。oracle：scale 盘缘
0.5（接触钳）/2.526/4.0（上限钳），partial
步数 8→39→43（contact hardening），中心 0/
角 1 各深度精确，max jump 仍 0.248（nearest
texel 阶跃未变，如实）。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 `build/`，同树基线先复现
selftest 100/五带 17.5/26.2/26.7/16.2/28.5）：
selftest 100→101（blocker avg 中心 0.30/25 tap、
角 count 0、scale 三深度、partial 8/39/43、
GLSL 25 blocker tap + 旧固定间距形负向断言）；
strict gate sampler shadow 1→2、all 5→6 全 used
（binding 6 shadowDepth），shadow/all words
4652/7141→8412/10920（25 blocker tap 成本如实
登记）。probe+bloom_probe 双 exit 0（bloom
halo_gain 5.08/255、core_px 10774、mae 0.002B
不变），五带逐数不变 17.5/26.2/26.7/16.2/28.5、
shadow 中心 4.3/边缘 18.5 不变（半影区占带
面积小、0.1 lum 分辨率下量级小，如实登记非
画面收益）。GPU 真活证伪臂：lightRadius 临时
置 0（scale 恒 min）重跑，shadow 带 4226px 与
正式帧不同、max 4/255，all 带 4406px/max 5，
其余三带 0 差；半径 0 且不改自测期望时
selftest 门 pcss scale 当场触发。负向探针：
`HB_ENV_MAX_LOD=0` env 26.0/delta +8.5 证伪臂
复现；坏 ICD harness exit 3 BLOCKED
vkCreateInstance、channel 帧 mtime 不变无假帧。
残余 blocked #12：生成圆盘深度非 shadow
atlas/tilemap/VSM、非 Extract 几何 shadow
pass、nearest 比较采样（无硬件线性 compare
filtering）、blocker search 窗口 7.5 texel
支撑外 blocker 漏检（超宽半影边缘偏硬）、
light radius 为绑定常数非场景光源尺寸、
1024 样本估计量残余噪声、split-sum V=N、
sheen 法线向 lod 辐照度近似、transmission
eta²/厚度/多散射、Extract 几何 probe 烘焙、
planar pass、bloom RGBA8/no-HDR、直接光
sheen/transmission 项；bob traced 唯一验收。
pc 青光缺失待 eevee 正确后回修，保留登记。

## bloom 金字塔 RGBA16F HDR 中间层真接线（2027-01-02，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：诊断先行——同树基线复现 selftest 101、
bloom halo 5.08/255、core_px 10774、core_gain
54.40/255、gpu-vs-cpu mae 0.002B；accum 峰
core_peak 恒 1.000 是 RGBA8 clamp 界、非实测核
（extract 峰 0.936 未钳，up-chain 加权和本应
>1），且每级 RGBA8 量化 +0.5/255 舍入偏差逐级
累积进 halo/final mean。本轮金字塔 5 级 +
4 个 accum 目标改 RGBA16F（format 97 =
R16G16B16A16_SFLOAT，probe render pass 分
HDR 中间/RGBA8 final 两形，scene 输入与
composite 输出仍 RGBA8），CPU 镜像 Img 改 f32
HDR 存储、级间不 clamp、仅 scene/final 出口
rgba_bytes() 量化（统计在量化 final 上算，与
readback 同口径）；参数全不动（机制隔离）。
Eevee GPL/BSL body 一行不抄。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 build/）：selftest 101 不变
（bright-core 门改钉 core_peak ∈ [2.0,2.6]，
实测真值 2.287）；level_max
0.936/0.936/0.924/0.775/0.439、halo_gain CPU
0.0200、glow_px CPU 36326、max_gain 0.420、
core_gain 0.2134。probe+bloom_probe 双 exit 0：
GPU halo 5.08→5.11/255、core_px 10774→10952
（+178，HDR accum 不再钳 1.0 的核扩张如实
登记、未调参掩盖）、core_gain 54.40/255
不变、final mean 26.25→26.17（逐级量化上偏
消除）、glow_px 36492→36564、corner 0.00、
gpu-vs-cpu mae 0.002→0.001B/max 1B（f16 舍入
~1e-3 未镜像、差门覆盖）；五带逐数不变
17.5/26.2/26.7/16.2/28.5、shadow 中心 4.3/
边缘 18.5 不变，strict gate words 不变
（GLSL 未动，shadow/all 8412/10920）。
负向探针：临时恢复级间 clamp01 重跑，
selftest 当场 FAILED bloom bright core
（exit 1）；HB_ENV_MAX_LOD=0 env 26.0/delta
+8.5 证伪臂复现；坏 ICD harness exit 3
BLOCKED vkCreateInstance、channel 帧 mtime
不变无假帧；corrupted composite 仍被拒。
残余 blocked #12：scene 输入/final 输出仍
RGBA8（无 HDR scene-linear 输入、合成场景
非 scene pass）、Karis/firefly/dirt/temporal
缺、1024 样本估计量残余噪声、split-sum
V=N、sheen 法线向 lod 近似、transmission
eta²/厚度/多散射、Extract 几何 probe 烘焙、
planar pass、shadow atlas/tilemap/VSM、直接光
sheen/transmission 项；bob traced 唯一验收。
pc 青光缺失待 eevee 正确后回修，保留登记。

## planar pass 真渲染（2027-01-02，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：诊断先行——同树基线复现 selftest 101、
五带 17.5/26.2/26.7/16.2/28.5、shadow/all
words 8412/10920；binding 2 planar 纹理此前是
解析生成 softbox blob（`channels::planar_color`
两团发明高斯），非 pass 渲染。本轮新增
`planarpass` 自有重实现（Eevee GPL/BSL body
一行不抄）：接收面 z=0.5（`planar_uv` 映射的
stage 平面 x∈[-2,2]、y∈[-1.5,1.5]）每 texel
2×2 接收点，相机 VIEW_POS 入射向关于法线 +z
反射，射线打 welcome frame 值捕获场景——glow
双盘（spot 位、半径 0.9、朝 light target、
emission x3）、body 球代理（中心 0,0,0.48
r0.5、白 diffuse 双 spot+ambient 真着色）、
backdrop y=3.5、world miss，exp2 fog 距离
混合，线性积分 clamp RGBA8 且 clamp 计数。
生成 blob 降为 CPU 对照参考、不再上传；
接口不变（binding 2、planarMatrix、强度
0.25、GLSL 未动，机制隔离不调参）。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 build/）：selftest 101→105
（接收逆映射/反射向、命中记账闭合、peak
几何落点、去 glow/body 负向探针）；pass
texels 65536、子采样命中 glow 68865/body
14115/backdrop 179164/world 0、mean_rgb
0.3759/0.4047/0.4159、max_linear 2.996、
clamped 17300 texel、peak_uv 0.002/0.998
（近接收角的 glow_l 镜像，非旧 blob 中心
0.30,0.62/0.72,0.58，门钉距离 >0.2）。
probe+bloom_probe 双 exit 0（bloom halo
5.11/255、core_px 10952、mae 0.001B 不变），
words 不变（planar 2105、shadow/all
8412/10920）；五带 none/env/shadow 逐数不变
17.5/26.2/16.2，planar 26.7→31.4（delta
+9.2→+13.9）、all 28.5→33.2（delta
+11.0→+15.7）：真纹理 mean ~0.40 比生成
blob ~0.26 亮，planar 与 env（delta +8.7）
两反射估计量分歧显形，强度 0.25 是对生成
纹理的标定、标定债如实登记，本轮不调参
掩盖（待与 bob 对照的 compose 轮重标）。
负向探针：去 glow 盘 max_linear ≤1/clamp
0/mean 降 >0.1、去 body 命中归零且纹理
变化（selftest 内）；`HB_ENV_MAX_LOD=0`
env 26.0/delta +8.5 证伪臂复现、planar
31.4 不变（单 mip 如实）；坏 ICD harness
exit 3 BLOCKED vkCreateInstance、channel
帧 mtime 不变无假帧。
残余 blocked #12：正交接收面 pass 非
projective mirrored-camera pass（无 oblique
clipping）、捕获几何非 Extract 几何（body
球代理非 superellipsoid、logo/pupil/cheek/
sparkle 缺、接收点在 body 球内无 body
命中）、planar RGBA8 clamp x3 glow HDR
（17300 texel，无 RGBA16F/mip 粗糙度模糊）、
planar/env 估计量分歧与强度重标、shadow
atlas/tilemap/VSM、Extract 几何 probe
烘焙、split-sum V=N、sheen 法线向 lod
近似、transmission eta²/厚度/多散射、直接
光 sheen/transmission 项；bob traced 唯一
验收。pc 青光缺失待 eevee 正确后回修，
保留登记。

## planar RGBA16F HDR mip 链 + roughness lod + 能量守恒重标（2027-01-02，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：诊断先行——同树基线复现 selftest 105、
五带 17.5/26.2/31.4/16.2/33.2（delta env
+8.7/planar +13.9/shadow -1.3/all +15.7）、
bloom halo 5.11/255、core_px 10952、mae
0.001B、shadow 中心 4.3/边缘 18.5；planar
上传仍 RGBA8 单 mip，clamp 17300 texel，
真 linear mean 0.742/0.895/0.851（lum
0.829）对 clamp mean lum 0.399——上传丢弃
过半反射能量，粗糙度只有标量 (1-0.5r)、无
lod 模糊，env 侧早已 RGBA16F+mip lod 两
通道采样口径不一致。本轮 binding 2 改
RGBA16F HDR mip 链（5 级 256..16、linear
box 下采样、自有 f16 codec，698368B），
GLSL 改 textureLod(roughness*4.0) 与 env
同形；强度按能量守恒重标 0.25→0.1203
（=0.25×clamp/linear mean lum 0.4810，
selftest 对新 bake 钉比值）：先只上 HDR
不重标实测 planar delta +13.9→+28.8、all
+30.6，过冲门当场挂（登记、未弱化门），
重标后总能量回到标定值、HDR 只重分配
峰值/模糊。Eevee GPL/BSL body 一行不抄。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 build/）：selftest 105→107
（mip 链字节数/各级 mean 能量守恒/存 f16
峰 >2 解码对 max_linear/no-glow 链无 HDR/
各级 maxima 严格递减）；mip maxima
2.996/2.995/2.995/2.995/2.993（glow 像是
宽平台、lod 模糊对峰值作用小，如实登记）。
probe+bloom_probe 双 exit 0（bloom halo
5.11/255、core_px 10952、mae 0.001B 不
变），planar words 2105→2129、all
10920→10944、shadow 8412 不变；五带
none/env/shadow 逐数不变 17.5/26.2/16.2，
planar 31.4→31.5（delta +13.9→+14.0）、
all 33.2 不变（delta +15.7）：能量守恒
成立，planar 色相由 clamp 的
(27.0,33.4,33.9) 变 (25.8,34.5,34.1)，
x3 glow 青峰不再被 clamp 压平。负向探针：
HB_PLANAR_MAX_LOD=0 五带打印精度不变
（floor roughness 0.07、lod 0.28 模糊本
就小，lod 作用由 selftest maxima 递减钉）；
HB_ENV_MAX_LOD=0 env 26.2→26.0/delta +8.5、
planar 31.5 真隔离不变（sampler lod 环境
变量按纹理分离）；no-glow 链 max≤1
（selftest 内）；坏 ICD harness exit 3
BLOCKED vkCreateInstance、channel 帧 mtime
不变无假帧。
残余 blocked #12：正交接收面 pass 非
projective mirrored-camera pass（无 oblique
clipping）、捕获几何非 Extract 几何（body
球代理、logo/pupil/cheek/sparkle 缺）、mip
为 box 下采样非 GGX 卷积预滤波、planar/env
估计量分歧（delta 1.6x）待 bob compose 轮
重标、shadow atlas/tilemap/VSM、Extract
几何 probe 烘焙、split-sum V=N、sheen
法线向 lod 近似、transmission eta²/厚度/
多散射、直接光 sheen/transmission 项；
bob traced 唯一验收。pc 青光缺失待 eevee
正确后回修，保留登记。

## shadow PCSS 半影截断修复：blocker 搜索窗 + scale clamp（2027-01-02，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：诊断先行——同树基线复现 selftest 107、
五带 17.5/26.2/31.5/16.2/33.2（delta env
+8.7/planar +14.0/shadow -1.3/all +15.7）、
envmip peak 2.961/2.497/0.920/0.465/0.383、
lobelut max_sheen_e 17.5082/max_trans_e
0.9600、shadow/all words 8412/10944。机制
缺陷在 shadow atlas 执行残余：PCSS blocker
搜索 5×5、3-texel 间距，支撑 7.5 texel 小于
光源半径 0.05uv=12.8 texel，能遮挡部分光源
的 blocker 落在窗外时搜索报无 blocker、scale
回落最小 0.5 漏光；且 scale clamp 4 把核支撑
封顶 10 texel，真半影在接收深度 0.70 为
17.0 texel、0.90 为 25.5 texel。精确圆盘
可见度 oracle（光盘半径=半影宽、半平面边、
x 0.62..0.82 步 0.001）基线 MAE 深度
0.45/0.70/0.90 = 0.0130/0.0651/0.1348。
拒绝登记：scale 除数 2.5（核支撑）改 2.0
（tap 到达）oracle MAE 0.0130→0.0198 变差；
5×5 间距翻倍扩窗在二值深度盘 oracle 上与
9×9 不可区分（平均深度同为 0.30），但真实
深度变化下稀疏搜索平均有偏/漏薄 blocker，
取 9×9 同间距。本轮 `shadowpcf` 搜索
5×5→9×9（81 taps、支撑 12.5 texel≈光半径）、
clamp 4→8（支撑 20 texel），CPU/GLSL 单源
镜像，Eevee GPL/BSL body 一行不抄。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 build/）：selftest 107→108
（中心 81 taps 全 blocker、scale 深度
0.32/0.45/0.70 = 0.5/2.526/6.793、partial
步数 8/39/61（旧 8/39/43）、窗外漏光回归
uv(0.755,0.5) 深度 0.70 旧 factor 1 漏光→
partial、深度 0.32 半影约 0.003uv 诚实保持
全亮、GLSL 81 blocker taps + clamp 8.0 钉）；
oracle MAE 深度 0.45 逐数不变 0.0130、0.70
0.0651→0.0286、0.90 0.1348→0.0609，远深度
最大阶跃 0.248→0.174。probe+bloom_probe 双
exit 0（bloom halo 5.11/255、core_px 10952、
mae 0.001B 不变）；五带逐数不变
17.5/26.2/31.5/16.2/33.2、shadow 中心/边缘
4.3/18.5 不变——welcome 接收深度 0.45 本就
不截断，如实登记非画面收益，收益为远接收
半影真值。成本如实：shadow words
8412→15856、all 10944→18380（81 taps 全
展开），SwiftShader module/pipeline 全 0。
负向探针：HB_ENV_MAX_LOD=0 env 26.2→26.0/
delta +8.5、shadow 16.2 真隔离不变；坏 ICD
harness exit 3 BLOCKED vkCreateInstance、
channel 帧 mtime 不变无假帧；搜索窗/clamp
回退由 selftest 81 taps/scale 6.793/漏光钉
当场抓。
残余 blocked #12：生成圆盘深度非 shadow
atlas/tilemap/VSM 或 Extract 几何 shadow
pass、clamp 8 仍截断接收深度约 0.78 以远
半影、搜索支撑 12.5 texel 仍差光半径
0.3 texel、大 scale tap 稀疏、光半径为绑定
常数非场景光源尺寸、正交 planar pass 非
projective、捕获几何非 Extract、split-sum
V=N、sheen 法线向 lod 近似、transmission
eta²/厚度/多散射、直接光 sheen/
transmission 项；bob traced 唯一验收。
pc 青光缺失待 eevee 正确后回修，保留登记。

## shadow PCSS 搜索支撑覆盖半影伸展 + 7-tap 圆盘核（2027-01-02，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：诊断先行——同树基线复现 selftest 108、
五带 17.5/26.2/31.5/16.2/33.2（delta env
+8.7/planar +14.0/shadow -1.3/all +15.7）、
shadow/all words 15856/18380。机制缺陷在
shadow atlas 执行残余：blocker 搜索支撑
12.5 texel 只对齐光半径（12.8 texel），但
接收点在阴影边缘外一个半影宽内仍部分遮挡，
搜索窗须覆盖半影伸展——接收深度 0.90 半影
25.5 texel、0.98 为 29.0 texel，窗外
blocker 漏检、scale 回落最小、factor 漏光
到 1；且核支撑 clamp 8×2.5=20 texel 在深度
约 0.78 以远截断。本轮 `shadowpcf` 自有
重实现（Eevee GPL/BSL body 一行不抄）：
搜索间距 3→6 texel（同 81 taps、支撑
24.5 texel≈深度 0.90 半影）、PCF 核
5→7 taps 圆盘边缘权重 sqrt(1-(i/3.5)^2)
（支撑 3.5 texel、中心权重 0.248→0.179）、
物理支撑 clamp [1.25,30] texel（scale
[0.357143,8.571429]：接触支撑不变、远端
上限=深度 1 最大半影 29.9 texel 不截断），
CPU/GLSL 单源镜像。精确圆盘可见度 oracle
（光盘半径=半影宽、半平面边、x 0.62..0.82
步 0.001）MAE 深度 0.32/0.45/0.70/0.90/
0.98 = 0.0079/0.0130/0.0286/0.0609/0.0847
→ 0.0066/0.0103/0.0201/0.0323/0.0346，
最大阶跃 0.248→0.179。拒绝登记：9-tap 核
支撑 4.5（MAE 0.0078/0.0082/0.0160/0.0290/
0.0371，中段更好但 81 compare taps 对 49、
两端更差）；11×11 搜索 121 blocker taps
（二值深度上间距已买到同等收益、words
不值）；5-tap 只抬 clamp 到 12（深度 0.90
MAE 仅 0.0609→0.0597，绑定缺陷是搜索窗
非 clamp）。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 build/）：selftest 108→109
（81 blocker taps + 49 compare taps、clamp
8.571429 发射钉、标度深度 0.32/0.45/0.70/
0.90 = 0.357/1.804/4.852/7.290、partial
步数 8/40/61/61、远端漏光回归 uv(0.80,0.5)
深度 0.90 旧窗无 blocker 漏光 factor 1→
partial 0.952、深度 0.32 诚实全亮、中心 0/
角 1 exact）；probe+bloom_probe 双 exit 0
（bloom halo 5.11/255、core_px 10952、mae
0.001B 不变）；五带逐数不变
17.5/26.2/31.5/16.2/33.2、shadow 中心/边缘
4.3/18.5 不变——welcome 接收深度 0.45 半影
6.3 texel 本在旧窗内，如实登记非画面收益，
收益为远接收半影真值。成本如实：shadow
words 15856→18560、all 18380→21092（+24
compare taps 全展开），SwiftShader
module/pipeline 全 0。负向探针：
HB_ENV_MAX_LOD=0 env 26.2→26.0/delta +8.5、
shadow 16.2 真隔离不变；坏 ICD harness
exit 3 BLOCKED vkCreateInstance、channel
帧 mtime 不变无假帧；搜索间距/clamp 回退
由 selftest 远端漏光钉当场抓。
残余 blocked #12：生成圆盘深度非 shadow
atlas/tilemap/VSM 或 Extract 几何 shadow
pass、6-texel 搜索间距可漏薄 blocker 且
真实深度变化下 blocker 平均有偏（二值圆盘
平均处处 exact、oracle 测不出此项）、搜索
支撑 24.5 texel 仍小于最大半影 29.9 texel
（深度约 0.93 以远边缘仍可漏）、远标度
compare tap 间距 8.6 texel 稀疏、光半径为
绑定常数非场景光源尺寸、正交 planar pass
非 projective、捕获几何非 Extract、
split-sum V=N、sheen 法线向 lod 近似、
transmission eta²/厚度/多散射、直接光
sheen/transmission 项；bob traced 唯一
验收。pc 青光缺失待 eevee 正确后回修，
保留登记。

## sheen env 质心方向 + lod4（2027-01-02，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：诊断先行——同树基线复现 selftest 109、
五带 17.5/26.2/31.5/16.2/33.2（delta env
+8.7/planar +14.0/shadow -1.3/all +15.7）、
env/all words 4037/21092。机制缺陷在登记残余
「sheen 法线向 lod 辐照度近似」：Charlie lobe
是逆反射 lobe，一阶矩（质心）向视线方位硬倾
——离线半球求积 tilt 粗糙度 0.25/mu 0.1 为
51°、0.5/0.1 为 26°、1/0.1 为 9°，|质心|
0.43..0.68 低于 GGX 预滤波 lod4 的 mean-cos
地板 0.667，旧法线向 lod 2+2r 采样方向与核
宽双错。精确对近似 oracle（7 合成环境 ×
粗糙度 {0,.1,.25,.5,.75,1} × mu
{.5,.2,.1,.05,.02}，210 例）：MAE 旧
0.2345 → 质心向/lod4 0.1227；质心向配旧 lod
0.1448 拒绝登记（亮盘过冲）。本轮
`lobelut` 同一分层求积单源出 E + 质心
（tangent/normal 分量），LUT 17×9→17×18
RGBA16F（rows 9..17 质心块，2448B），GLSL
第四 fetch 质心块构造 normalize(cen_t*t +
cen_n*n) 采样 envAtlas lod4，CPU
sample_centroid_cpu/lobe_env_dirs_cpu/
lobe_env_lods_cpu 同形镜像；常数环境仍精确
（归一核、E_norm 不动）。selftest 拆
lobelut_selftest（1000 行上限，语义不变）。
Eevee GPL/BSL body 一行不抄。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 build/）：selftest 109→110
（质心锚点对 oracle：(0.1,0.25)
~(0.388,0.318)、(0.1,0.5) ~(0.226,0.461)、
(0.1,1) ~(0.088,0.534)，全节点 |c|≤1/
cen_t≥0，质心块 f16 解码对节点，零质心回退
n exact、越界饱和；GLSL pin 钉质心 fetch/
18 行映射/lod4 且旧法线向/2+2r/9 行形式
缺席）。probe+bloom_probe 双 exit 0（bloom
halo 5.11/255、core_px 10952、mae 0.001B
不变）；lobe-env 探针 sheen_z 1.0→0.8722、
cen 0.2678/0.4775（mu 0.2/r 0.5）、lods
4.00/0.40/1.00；env/all words
4037/21092→4189/21244（+152 质心
fetch/方向构造，成本如实）；五带逐数不变
17.5/26.2/31.5/16.2/33.2——welcome 行 sheen
权重 0，如实登记非画面收益，收益为方向环境
下 sheen env 积分真值。负向探针：
HB_ENV_MAX_LOD=0 env 26.2→26.0/delta +8.5、
planar/shadow 真隔离不变；坏 ICD harness
exit 3 BLOCKED vkCreateInstance、channel 帧
mtime 不变无假帧。
残余 blocked #12：sheen env 核形仍为质心向
GGX 预滤波（无 SH/Charlie 加权积分，低粗糙
方位环展宽使视线侧亮盘过冲 oracle
disc_vside r0.1/mu0.05 精确 0.534 vs 质心
1.247、旧 0.424，聚合 MAE 仍减半）、
transmission eta²/厚度/多散射、split-sum
V=N、planar projective pass/捕获几何非
Extract、shadow atlas/tilemap/VSM、直接光
sheen/transmission 项；bob traced 唯一验收。
pc 青光缺失待 eevee 正确后回修，保留登记。

## sheen 直接光 Charlie BRDF（2027-01-02，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：诊断先行——同树基线复现 selftest 110、
五带 17.5/26.2/31.5/16.2/33.2（delta env
+8.7/planar +14.0/shadow -1.3/all +15.7）、
env/all words 4189/21244、bloom halo 5.11/255。
机制缺陷在登记残余「直接光 sheen 项缺失」：
sheen 只有 env 项，方向 albedo E 在 mu 0.1/
粗糙度 0.25 为 0.854、mu 0.2/0.5 为 0.489
（离线 L 半球求积），直接光贡献恒 0——sheen
闭包在双 spot 下全黑，只剩环境反射。本轮
`lobelut` 自有重实现（Eevee GPL/BSL body 一行
不抄）：直接 BRDF f = D_charlie(NoH)·V_vis
(NoL,NoV)/max(1.02E(NoV),1)，D_charlie =
(2+1/alpha)·sin^(1/alpha)(theta_h)/(2pi)，
alpha=max(r,0.02)^2，V_vis 与 LUT 求积同式，
归一因子取 lobeLut R 通道 raw E（同 texel
vec4 fetch，新增 lobeSheenNorm）；方向 albedo
恰为归一 env albedo E/max(1.02E,1)，一 lobe
双面不漂移。CPU sheen_direct_brdf + GLSL
sheen_direct_glsl 单源镜像，接通两条直接光
路径：emit channel 发射（shadow 因子同乘）与
frame 双 spot（atten 含 shadow spot0），tint
sheenColor、权重 clamp(lobeParams.x)。拒绝
登记：planar 因子改 split-sum（channelF→
F0*A+B 会使 planar delta 塌缩、须重标
PLANAR_STRENGTH 属增益校准，不做）；coat 直接
Blinn→GGX（峰值 32x、atten 按 Blinn 峰值 1
校准，登记保留）；env 捕获加 body 球（捕获点
在 body 球内，加之错误）。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 build/）：selftest 110→111
（直接 BRDF 半球求积 128×128 对归一 env
albedo 四点 (0.5,0.5)/(0.2,0.5)/(0.1,0.25)/
(0.5,1) 容差 0.03、逆反射峰 mu0.1/r0.25
f≈3.48、正入射 f<0.001、GLSL pin Charlie D/
vis/norm/权重 clamp；channels prelude pin 同步
新 fetch 形）。probe+bloom_probe 双 exit 0
（bloom halo 5.11/255、core_px 10952、mae
0.001B 不变）；env/all words 4189/21244→
4841/21888（+652/+644 直接项真展开，成本
如实），SwiftShader module/pipeline 全 0、
真 draw 五带逐数不变 17.5/26.2/31.5/16.2/33.2
——welcome 行 sheen 权重 0，如实登记非画面
收益，收益为 sheen 闭包直接光真值（运行时
权重非零即执行）。负向探针：HB_ENV_MAX_LOD=0
env 26.2→26.0/delta +8.5、planar/shadow 真
隔离不变；坏 ICD harness exit 3 BLOCKED
vkCreateInstance、channel 帧 mtime 不变无
假帧；直接项回退由 selftest 求积/pin 当场抓。
残余 blocked #12：coat 直接仍 Blinn 非 GGX、
transmission 直接项缺失、sheen env 核形仍
质心向 GGX 预滤波、transmission eta²/厚度/
多散射、split-sum V=N、planar projective
pass/捕获几何非 Extract、shadow atlas/
tilemap/VSM；bob traced 唯一验收。pc 青光
缺失待 eevee 正确后回修，保留登记。

## transmission 直接光 BTDF + eta² 辐射口径（2027-01-02，blocked #12 再出清两项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：诊断先行——同树基线复现五带
17.5/26.2/31.5/16.2/33.2（delta env
+8.7/planar +14.0/shadow -1.3/all +15.7）、
env/all words 4841/21888、bloom halo 5.11/255。
机制缺陷在登记残余「transmission 直接项缺失」
+「eta² 辐射因子」同源：transmission 只有 env
项，通量 E 高达 0.96（光滑正入射）直接光贡献
恒 0，且两条直接光路径都 clamp NoL≥0，表面
背后的光对所有项不可见；同时 env 响应使用
通量口径 E 而非辐射口径 E/eta²，非零权重时
2.25× 过亮。离线 OCaml 求积验证单界面微面
BTDF（Walter et al. 2007 公开式、自有代码）：
h=normalize(-(1.5l+v))，f_t=|LoH||VoH|/(|NoL|NoV)
·(1-F_exact(VoH))·G·D_ggx(NoH)/(1.5LoH+VoH)²，
下半球 ∫f_t|NoL|dL 对 E/eta²：(mu0.5,r0.25)
0.4038 vs 0.4031、(0.2,0.5) 0.3472 vs
0.3423、(0.5,1) 0.3199 vs 0.3145。本轮
`lobelut` 自有重实现（Eevee GPL/BSL body 一行
不抄）：trans_direct_btdf CPU / trans_direct_glsl
逐光（emits 权重·f_t·|NoL|，门 NoL<0/NoH>0/
LoH<0/VoH>0，正面光精确 0 不漏），接通 emit
channel 发射与 frame 双 spot，albedo 染色、
shadow 因子同乘（shadow map 正面口径登记）；
env 响应改 E/2.25（transmission_radiance_e，
CPU/GLSL 同形），嵌套衰减保留通量 E——一
lobe 双面同辐射口径不漂移。拒绝登记：coat
直接 Blinn→GGX 峰值校准问题保留（上轮登记）。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 build/）：selftest 111→112
（BTDF 下半球求积 192×192 对 E/eta² 三点容差
0.012、背光正入射峰 r0.5 f≈19.6、负向探针
正面光/平面内光/背向视线精确 0、GLSL pin
facet 形/gate/权重 clamp，env 响应 /2.25 pin
与 CPU 精确式同步）。probe+bloom_probe 双
exit 0（bloom halo 5.11/255、core_px 10952、
mae 0.001B 不变）；env/all words
4841/21888→6994/24041（+2153 双 spot BTDF
真展开，成本如实），SwiftShader module/
pipeline 全 0、真 draw 五带逐数不变
17.5/26.2/31.5/16.2/33.2——welcome 行
transmission 权重 0，如实登记非画面收益，
收益为背光 transmission 闭包直接光真值 +
env 辐射口径（运行时权重非零即执行）。
负向探针：HB_ENV_MAX_LOD=0 env delta
+8.7→+8.5、planar/shadow 真隔离不变；坏 ICD
harness exit 3 BLOCKED vkCreateInstance、
channel 帧 mtime 不变无假帧。
残余 blocked #12：coat 直接仍 Blinn 非 GGX、
transmission 厚度衰减/多散射回收、sheen env
核形仍质心向 GGX 预滤波、split-sum V=N、
planar projective pass/捕获几何非 Extract、
shadow atlas/tilemap/VSM、BSL body 134/134
loud blocked；bob traced 唯一验收。pc 青光
缺失待 eevee 正确后回修，保留登记。

## coat 直接光 Blinn→GGX（2027-01-02，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：诊断先行——同树基线复现通道五带
17.5/26.2/31.5/16.2/33.2（delta env
+8.7/planar +14.0/shadow -1.3/all +15.7）、
env/all words 6994/24041、frame body 带 mean
rgb 66.7/76.8/75.8 lum 10..255、bloom halo
5.11/255。机制缺陷在登记残余「coat 直接仍
Blinn 非 GGX」：env coat 是 GGX F0=0.04 +
height-correlated Smith、方向 albedo E 入
lobeLut G，直接 coat 却仍
pow(ndh, mix(256,16,roughness))、峰值恒 1，
与 env 不是同一 lobe。离线 OCaml L 半球求积
量化 Blinn 积分 albedo 对 coat E：r1/mu0.5
0.388 vs 0.021（过 18×）、r0.25/mu0.1
0.0024 vs 0.404（欠 168×）、r0.1/mu1
0.106 vs 0.040——校准点外能量全错。本轮新
语义模块 `coatdirect` 自有重实现（Eevee
GPL/BSL body 一行不抄）：f = F_schlick(VoH,
0.04)·D_ggx(NoH)·G_smith(NoL,NoV)/(4·NoL·NoV)，
alpha/Smith 直接共享 lobelut 同源函数（pub
化，无复制漂移），CPU coat_direct_brdf +
GLSL coat_direct_glsl 单源镜像，接通 emit
channel 发射与 frame 双 spot，权重
clamp(coatWeight)、ndl/shadow/atten 同乘
与旧 Blinn 项同位。r0.1 正入射镜面峰
f=31.8（Blinn 峰 1）如实执行、不做增益
校准——窄而亮是登记 lobe 本身。拒绝登记：
base 直接 specular 同步 GGX 化（base lobe
口径与 split-sum env 项耦合、属另一小节，
登记保留）；coat 峰值软钳制（会使方向
albedo 偏离 E、双面漂移，不做）。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 build/）：selftest 112→113
（L 半球求积 256×256 对 coat_e_quadrature
三点 (0.5,0.25)/(0.2,0.5)/(0.5,1) 容差
0.005、镜面峰 31.83、负向探针背光/背视
精确 0、GLSL pin GGX D/F0 0.04/权重 clamp
且无 coatShininess 残留）。probe+bloom_probe
双 exit 0（bloom halo 5.11/255、core_px
10952、mae 0.001B 不变）；welcome body words
874/192→1423/314、frame body 1895/404→
2969/642（双 spot GGX 真展开，成本如实，
pin 同步重数），env/all words 6994/24041
不变，SwiftShader module/pipeline 全 0、
真 draw 通道五带逐数不变
17.5/26.2/31.5/16.2/33.2——floor 行 coat
权重 0；frame body 带 coat 0.6/r0.1 真执行，
mean rgb 66.7/76.8/75.8→67.6/77.7/76.7
（+0.9/通道，lum 10..255 不变），是本轮
真实画面量、非权重 0 空转。负向探针：
HB_ENV_MAX_LOD=0 env 26.2→26.0/delta +8.5、
planar/shadow 真隔离不变；coat 回退 Blinn
由 selftest 求积/峰值/pin 当场抓。残余
blocked #12：base 直接 specular 仍 Blinn、
transmission 厚度衰减/多散射回收、sheen env
核形仍质心向 GGX 预滤波、split-sum V=N、
planar projective pass/捕获几何非 Extract、
shadow atlas/tilemap/VSM、BSL body 134/134
loud blocked（语义抄入 0、未抄 0 ≠ 抄完）；
bob traced 唯一验收。pc 青光缺失待 eevee
正确后回修，保留登记。
