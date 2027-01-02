# Eevee 语义重实现：专家求助需求说明（线8 shader/台账）

> 用途：把当前真实状态、实测数字、已试方法与负结果、具体卡点
> 一次说清，请渲染专家逐条回答第 5 节的问题清单（Q1–Q25）。
> 数据口径：全部取自本仓 `docs/EEVEE_*_EXEC.md`、
> `docs/EEVEE_LEDGER.md`、`docs/PC_LEDGER.md` 与 git log 实测，
> 不编数；不同线的数字口径（HDR/LDR、场景、阈值标度）互不相同，
> 不跨线求和、不互比冒充同一进度。快照基线：eevee 分支
> HEAD `ec27e20c`（线5 exact partial-slice
> froxel density，2027-01-02 深夜本地提交、
> 未 push）及线8 本轮 sheen env 质心方向 +
> lod4（见 §2.4 末）；
> §2.5 他线 selftest 数仍为 `e810abc` 时点
> 自报、本轮未复测他线不代报新数，线8 已
> 更新至 110。§2.1 另列调度快照数（与仓内
> 轮次口径不同处已标注，不混算）。
> 日期 2027-01-02。

---

## 1. 背景

### 1.1 我们在做什么

humanoc 是一个自有游戏引擎工程：底层渲染真相是 **bob**
（git submodule 直连官方 `bndrwe/bob`，只读零改动），其上是
Bevy 式 App/ECS/System 语义层（Rattle 实现）。验收铁律：
**bob traced 是唯一验收真相**——preview/画廊/相似度/verify
只认 bob 真渲染帧；一切实时近似帧（fast/fastpl/GPU/Eevee）
只落 `build/`，永不进验收面，调参终值只认 bob 帧。

当前分支 `eevee` 的任务：**语义重实现 Blender Eevee 的实时
渲染模型**，作为 bob 之外的实时预览/近似执行面，目标是在
两个标杆场景（welcome、car，均源自 PlayCanvas 示例、经
Extract 物化）上逼近 bob traced 的画面分布。8 条线并行：
线1 core/compose、线2 material、线3 light/shadow、
线4 probe/GI、线5 volume/SSS、线6 post/film、
线7 deferred/GBuffer、线8 shader/台账（本文作者）。

许可红线：上游 Eevee 为 GPL-2.0-or-later，**GPL/BSL body
一行不抄、数据表/LUT 不搬运**——只做语义重实现（公开论文
公式如 split-sum、Kulla-Conty 可用自有代码实现并注明）。
上游清点面（`docs/EEVEE_LEDGER.md` 实测）：
`source/blender/draw/engines/eevee/` 共 **219 文件 /
115724 行**，其中 `eevee_lut.cc` 数据表一文件 55554 行
（占 48%，剔除后 60170 行）；BSL shader 134 文件 /
31850 行，`#include` 682 条（内部 416、外部 `gpu_*` 196、
`draw_*` 70，外部面是依赖缺口）。台账口径不注水：
**语义抄入 0、未抄 0 ≠ 抄完**，执行面单独计数，blocked
大声登记不假修。

### 1.2 自有技术栈（约束专家方案的形态）

- **语言**：全部自有代码为 Rattle（`.rt`，Rust 风格），
  编译一律 `--unproved`（禁证明验证）；Rattle std 独立
  预编译一次、经 `.rti` 复用。脚本/胶水只用 OCaml 4.14.1。
  **自有树内禁止 Python/JS、禁止一切反射**（注册走
  X-macro 清单宏）；文件与函数 **≤1000 行**，超限按语义拆分。
- **GPU 面**：自有薄 Vulkan 绑定 `crates/hb_gpu/`（foreign
  声明只许在此 crate），不链入主二进制。当前所有 GPU 实测
  在 **SwiftShader 软件 Vulkan** 上（CPU 实现，非真显卡），
  854×480；真 GPU 帧率/驱动差异未验。无 ICD/无设备大声
  BLOCKED（exit 3），不静默降级、不回退 CPU 冒充。
- **Shader 面**：自有 GLSL 发射 + 自有 GLSL 子集 lowering
  到 SPIR-V（`hb_pc_spirv` 严格门：接口/绑定/used 交叉核对，
  漂移 loud 失败），再经 SwiftShader
  `vkCreateShaderModule`/pipeline link/真 draw 验证。
  子集外构造（struct、SSBO、sampler 数组等）loud blocked
  点名，不替代、不冒充。
- **确定性**：同输入同输出；采样序列确定性（Hammersley/
  分层/Weyl），无 RNG 抖动冒充收敛。CPU 参考与 GPU 镜像
  同公式，逐像素对拍（见 §2 的 exact/max_byte_diff）。
- **诚实口径**：bloom/reflect 不许削没凑数（present 非零
  门钉死）；不拿显示层压暗冒充源头修复；代理几何/合成输入
  必须标注，不冒充真资产/真 pass；回退如实登记。

### 1.3 为什么 PlayCanvas 路线卡在 device 层（转 Eevee 的原因）

此前主线是完整抄 PlayCanvas（playcanvas 分支，
`docs/PC_LEDGER.md` 复算）：上游 1434 文件，55 模块 =
语义抄入（子面）44 / 形态落地 2 / 未抄 0 / blocked 9
（未抄 0 ≠ 抄完，44 均为子面）。shader chunk body 转写
清零、lit 程序文本装配、GLSL 子集 lowering 大幅扩面
（uniform std140、mat 全运算、sampler 全家、结构化控制流、
用户函数、91 个 math builtin）、装配 lit 整降过严格门、
`Shader.ready` 子集真接线、lit pipeline link/draw、
pc-render welcome/hdr 真图 SwiftShader draw——这些都通了。

卡点在 **device/执行层**：`platform/graphics` 抽象面
（131 文件 / 37432 行上游面）唯一后端是 Null
（`executed=false`，BLOCKED_ITEMS 10 项），draw/上传/
编译/present 全 loud blocked，**真 GPU（hb_gpu）未接此面**；
残余还有 struct lowering（clustered 光照缓冲）、
device-grab（grab pass 屏幕拷贝）、WGSL 前端、
envAtlas 真采样、shadow pass、post（bloom/vignette/LUT）、
alpha 玻璃、MSAA。也就是说：PlayCanvas 的 shader 语义
抄到了、能降 SPIR-V、能 draw 合成帧，但其 device 抽象
（GraphicsDevice/buffer/texture/render-target 的真实
生命周期与提交模型）没有接到自有 Vulkan 执行面，
完整引擎帧跑不起来。Eevee 路线因此改为：不抄任何引擎
的 device 层语义，只借 Eevee 的**渲染模型语义**
（光探针/平面反射/LTC/体积/film 等）自有重实现，
直接落在自有 hb_gpu + CPU 参考双面上。专家若对
「device 层该怎么接」有判断，见 Q17。

### 1.4 标杆场景与度量口径

- **welcome**：PlayCanvas welcome 示例物化场景（9 个
  StandardMaterial + world 背景、双 spot/softbox 面板、
  body/logo/glow 盘、地板平面反射、exp2 fog）。
- **car**：CarConcept 真 GLB 展厅场景（灯条、地板反射、
  玻璃、车漆 clearcoat）。
- 度量：854×480、8 samples，显示变换后 byte 域统计——
  mean RGB、bright（lum>128 占比）、core（lum>200）、
  halo（96–128 带）、dark（lum<32）、max_lum；
  bloom/reflect 用 present 门（bright_px/halo_px/
  reflected_px/gain 非零）防削没。对照基准恒为同场景
  **bob traced** 帧同口径统计。Eevee 帧只落 `build/`。

---

## 2. 当前实测数（vs bob traced）

### 2.1 welcome（仓内最新轮 HEAD `487732f` + 调度快照）

调度快照（旧任务面数字，口径与下表仓内轮次不完全
同源、并列登记不混算）：**core 6.41 vs bob 4.69、
bright 11.86 vs 14.95、地板 zone 52.19 vs 39.59**。
仓内 `487732f`（线1：fog in-scatter glow 各向异性
足迹（softbox 尺寸形状、面积守恒）+ 方向性 env
背景（miss texel 沿视线求 directional_ibl、球面
均值扣除守恒）；factorial 拒绝 hue 肩部/display
softcap/area-sample lobe 加宽（core 5.82→8.29）/
bloom PSF 尾指数等全局格并登记；SwiftShader 软件
Vulkan 854×480）：mean (71.7,68.3,62.2)→
**(72.1,68.7,62.6)** vs bob (70.4,71.4,60.1)，
**G 缺口 −3.1→−2.7**；bright 11.57→**11.65 vs
14.95**、core 5.82→**5.83 vs 4.69**（左地板条纹
直射 GGX specular 标定缺口、面板位置偏移登记不追）、
halo 6.21→**6.13 vs 6.19**、dark 29.31→**28.02 vs
28.29**；R/B 过冲 +1.7/+2.5 与 G MAE 29.35→29.79
回退登记。形态不变：**bright 缺、core 过、G 缺**——
分布形状问题非曝光问题。

| 量 | Eevee（`487732f`） | bob traced | 差 |
|---|---|---|---|
| mean RGB | (72.1, 68.7, 62.6) | (70.4, 71.4, 60.1) | R +1.7 / **G −2.7** / B +2.5 |
| bright >128 | 11.65% | 14.95% | −3.30 |
| core >200 | 5.83% | 4.69% | +1.14（过冲） |
| halo 96–128 | 6.13% | 6.19% | −0.06 |
| dark <32 | 28.02% | 28.29% | −0.27 |

CPU/GPU exact 100%、max_byte_diff 1（线1轮）。
他线同场景不同口径并列不混算：线3 `8f3f504` SH
L0+L1 env irradiance 替 ambient+fill rect diffuse，
线性域 mean 0.2657→0.2755 vs bob 0.2761（缺口
−3.8%→−0.2%）、bright 14.92 vs 15.05、dark 15.59
vs 16.98、core 3.33 vs 3.54；线2 `d003226` sheen/
clearcoat 方向反照率 LUT 自有重生成（上游 GPL 表
不抄）+ sheen 能量归一，比值 body 0.879/floor
1.127/backdrop 1.072/logo 0.959/softbox 0.899 不变。

### 2.2 car（仓内最新轮 `487732f`，本轮未动）

| 量 | Eevee | bob traced | 差 |
|---|---|---|---|
| mean RGB | (63.3, 47.2, 38.2) | (63.6, 50.8, 40.3) | R −0.3（过冲闭合）/ **G −3.6** / B −2.1 |
| bright >128 | 12.92% | 15.81% | −2.89 |
| core >200 | 1.86% | 2.63% | **−0.77（反射 core 缺）** |
| halo 96–128 | 4.88% | 7.91% | −3.03（回退登记） |
| dark <32 | 59.10% | 62.21% | −3.11（向 bob） |

线1本轮：反射区 mean lum 24.9 vs bob 39.3 →
reflection_gain 0.35→0.55 抬区至 28.7，dark
代价以 CAR_ENV_SCALE 0.09→0.055 对冲（env
ambient 是暗带泄漏）；core/halo 回退如实登记，
残余 LTC/真 GGX/envAtlas/GPU glare blocked。
bloom/reflect present 未削。

### 2.3 地板区专项（线4 probe，planar coverage 轮 `041709f`）

byte 地板区 reflect+bloom 均值 43.88→**42.61 vs
bob 39.59，超额 +4.29→+3.02（−30%，两轮前
52.19）**。根因：clamp-to-edge sampler 把
capture 边缘 texel 抹到镜像视锥外地板 + env
spec gain 0.12 叠 planar 双计。真修：
planar_coverage fade + coverage 加权各向异性
GGX taps（区外 tap 置零、全权归一）、Smith G1
lobe 因子、aniso 间距由 alpha/tan_half/taps
派生、4×4 GGX 核 planar mip 卷积替 box、env
spec 只补未覆盖份额且物理增益 1.0（selftest
钉 ≤1.0）。分解 on 43.03→41.80、planar
+14.49、env +2.73、interaction +2.03；前景
bright>100 4110→3203 vs bob 3218；反射
plainly visible 未削。残余 +3.02 = 左面板条纹
在 coverage 内比 bob 漫射 teal lobe 更亮更窄
+ 证据 tonemap；单 probe 无 parallax、SH/
select/volume bake blocked。注：调度快照地板
zone 52.19 vs 39.59（§2.1）与本节 probe 口径
42.61 不同源，两数并列不混算。

### 2.4 shader 线（线8）通道面与本轮 pdf source-mip

通道五带（合成 welcome 向量场景、非场景 pass 接线，
SwiftShader 854×480）：none/env/planar/shadow/all lum =
**17.5 / 26.2 / 26.7 / 16.2 / 28.5**（delta env +8.7、
planar +9.2、shadow −1.3、all +10.9，求和口径 15.1
证分区非叠加）。envAtlas 为场景烘焙八面体 128²×16
子采样 + GGX 预滤波 5 级 mip + RGBA16F HDR
（stored peak 2.961/2.490/0.923/0.470/0.389）；
BRDF LUT 64²×1024 Hammersley 自有积分、RGBA16F
绑定 4 真采样。

本轮（线8）补 **multi-scatter compensation** 真执行：
Eavg(roughness)=2∫E(μ)μdμ 自 LUT 行 texel 导出、打包
进 LUT B 通道；env 因子 F0·A+B → F0·A+B+ms，
ms=(1−E)·Favg²·Eavg/(1−Favg(1−Eavg))，
Favg=F0+(1−F0)/21，GLSL/CPU 同式。实测：
eavg_r0 1.0000、eavg_r1 0.3843、rough1 单散射
A+B=0.3164、**白炉补偿后 furnace_rough1 1.0000**；
selftest 84→86（白炉六点、介电份额、零 Eavg no-op、
GLSL pin）；env/all words 2343/3826 → 2551/4034；
五带 lum 逐数不变（通道场景为低粗糙介电，ms 量级
<0.1 lum 舍入，如实登记——执行证据是 words/严格门/
白炉自测，不是画面增亮）；`HB_ENV_MAX_LOD=0` 负向探针
env 26.0/delta +8.5 复现 mip 证伪臂；bloom_probe
全绿数字不变（halo_gain 5.08/255、core_px 10774、
GPU-vs-CPU mae 0.002B/max 1B）。

本轮（线8）推进 **envAtlas GGX convolve 真采样**：
convolve 源由最近 texel 改**双线性八面体采样**
（新 `envsample.rt`，边 tap 镜像折叠+翻轴即八面体缝
等同，不 clamp 不 plain wrap；权重和 1、texel 中心
精确）。此前 GGX 重要性样本吸附 texel 中心，低粗糙
mip 级继承锐 glow 盘的 texel 台阶/firefly 而非 lobe
积分的连续辐射。实测（SwiftShader 软件 Vulkan
854×480，同树基线先逐数复现）：envmip peak
2.961/**2.490→2.491**/0.923/0.470→**0.467**/
0.389→**0.395**，mean_linear 各级变化 ≤0.0002，
五带 lum 17.5/26.2/26.7/16.2/28.5 逐数不变——
如实登记：本场景 convolve 源台阶误差量级小，收益
是采样正确性（常数场全级精确保持、texel 界连续）
非画面数字；selftest 86→87（常数 bake 全级均值
0.7±0.002 f32 累积容差 + 连续性臂），probe+
bloom_probe 双 exit 0，`HB_ENV_MAX_LOD=0` env
26.0/delta +8.5 证伪臂复现。残余当时：256 样本/
texel 固定、源单级 level0、Extract 几何 probe
烘焙未接（§3.7）。

本轮（线8）补 **convolve pdf source-mip** 真执行
（二选一选此项，sheen/clearcoat/transmission
LUT 仍 blocked）：GGX pdf（V=N，pdf_L=D/4）→
样本立体角 1/(N·pdf)、源 texel 立体角 4π/128²
（八面体非等面积取均值，登记近似）、源
lod=0.5·log2(Ωs/Ωp) clamp 0..7，源金字塔
128→1 三线性读源；此前尾样本代表大立体角却取
锐 texel，峰由采样方差决定。实测（SwiftShader
软件 Vulkan 854×480，同树基线逐数复现后）：
src_lod_mean 0/0.678/2.025/2.633/3.000、
src_lod_max 0/6.003/4.046/3.223/3.000；envmip
peak 2.961/2.491→2.496/0.923→0.931/0.467→
0.466/0.395→0.383，mean_linear 粗糙级微升，
五带逐数不变（0.1 lum 舍入内，量级小如实
登记）；selftest 87→88，probe+bloom_probe 双
exit 0，`HB_ENV_MAX_LOD=0` env 26.0/delta
+8.5 证伪臂、坏 ICD exit 3 BLOCKED 无假帧。
残余当时：256 样本/texel 固定、等面积近似、
Extract 几何 probe 烘焙、sheen/clearcoat/
transmission LUT。

后续轮（线8）：convolve 逐级采样预算
256/512/1024/2048（`34e9ef5`，selftest 89）；
本轮补 **convolve 精确八面体 texel 立体角**
真执行（二选一选此项，sheen/clearcoat 本线
采样接线 + transmission LUT 仍 blocked；线2
已重生成 sheen/clearcoat LUT 不代报）：源 texel
立体角由均值 4π/128² 改精确式
Ω=4(Σ|dᵢ|)³/size²（极点 4/size²、体对角
4·3√3/size²、比 5.196、全图积分 4π；均值形
lod 极点误设 −0.83/对角 +0.36），源金字塔改
立体角加权均值。实测（SwiftShader 软件 Vulkan
854×480，同树基线逐数复现后）：src_lod_mean
0/0.696/1.507/1.595/1.461、min
0/0/0.139/0.811/1.137、max
0/6.776/4.321/2.972/2.318（rough1 旧形全样本
同 lod 1.500，精确形 spread 1.181 对理论
极点 2.326/对角 1.137），envmip peak
2.961/2.497/0.920/0.465/0.383，五带逐数不变
（量级小如实登记）；selftest 89→90，
probe+bloom_probe 双 exit 0，
`HB_ENV_MAX_LOD=0` env 26.0/delta +8.5
证伪臂、坏 ICD exit 3 BLOCKED 无假帧。残余：
texel 立体角中心求值（极点约 2%）、split-sum
V=N 无视角 lobe、Extract 几何 probe 烘焙、
sheen/clearcoat 采样接线/transmission LUT。

后续轮（线8）：sheen/clearcoat shader sampling
真接线（`11d021e`，自有求积 lobelut RGBA16F
binding 5、selftest 95）、transmission LUT 真
接线（`71287f7`，A 通道单界面 IOR1.5 方向透射
率、selftest 96）；本轮补 **per-lobe 方向
envAtlas 真采样**：三 lobe 不再共用基 env 反射向
采样——sheen 法线向 lod 2+2r（辐照度口径）、
coat 反射向 coat 粗糙度 lod、transmission 折射
向 refract(-v,n,1/1.5) 自身 lod。实测（SwiftShader
软件 Vulkan 854×480，同树基线逐数复现后）：
掠射 dirs sheen_z 1.0000/coat_z 0.2000/trans_z
−0.7572、lods 3.00/0.40/1.00、合成亮上暗下环境
sheen 1.0000/coat 0.2000/trans 0.0000 vs 旧共享
0.2000；常数环境与旧式逐数等价；env/all words
3274/4753→3998/5473；五带逐数不变（floor 权重
0，如实登记）；selftest 96→97，probe+bloom_probe
双 exit 0，`HB_ENV_MAX_LOD=0` env 26.0/delta
+8.5 证伪臂、坏 ICD exit 3 BLOCKED 无假帧。
残余：sheen 法线向 lod 为辐照度近似（无 SH
积分）、transmission eta²/厚度/多散射、split-sum
V=N、Extract 几何 probe 烘焙。

后续轮（线8）：shadow PCF 圆盘边缘权重
（`05d3b0c`，5×5 disc-marginal、半平面 oracle
mae 0.0627→0.0308、selftest 98）；本轮补
**BRDF LUT sqrt 节点轴采样**：线性轴
centre-clamp 掠射/低粗糙插值欠分辨（离线
8192 样本 oracle mae/max 0.00227/0.02472），
换 mu/roughness=(i/63)² 节点轴（端点精确、
GLSL sqrt uv、Eavg 改 4∫E(u²)u³du 梯形）后
mae/max 0.00137/0.00839，rough1 head
0.3164→0.3073（H 求积真值 0.3068）、
eavg_r1 0.3843→0.3768、furnace 1.0000；
env/all words 3998/7141→4037/7180，五带
逐数不变（如实登记非画面收益），selftest
98→99，probe+bloom_probe 双 exit 0，
`HB_ENV_MAX_LOD=0` env 26.0/delta +8.5
证伪臂、坏 ICD exit 3 BLOCKED 无假帧。
残余：1024 样本/texel 估计量噪声、split-sum
V=N、sheen SH/Charlie 加权积分、transmission
eta²/厚度/多散射、Extract 几何 probe 烘焙；
pc 青光缺失保留登记待 eevee 正确后回修。

后续轮（线8，2027-01-02 深夜）：VNDF BRDF
LUT 采样（selftest 100）；shadow PCSS
blocker search 真接线（binding 6 plain-depth
第二 view、selftest 101）；bloom 金字塔
RGBA16F HDR 中间层（core_peak 1.000→2.287
真值、halo 5.11/255）；planar pass 真渲染
（接收面反射射线替生成 blob、selftest 105、
planar delta +9.2→+13.9）+ planar RGBA16F
HDR mip 链/roughness lod/能量守恒重标
（selftest 107、planar delta +14.0、all
33.2）；shadow PCSS 半影截断修复（搜索
9×9/81 taps、clamp 8、selftest 108）。本轮
补 **shadow PCSS 搜索支撑覆盖半影伸展 +
7-tap 圆盘核**：搜索支撑 12.5 texel 只对齐
光半径、远接收（深度 0.90 半影 25.5 texel）
窗外 blocker 漏检漏光，搜索间距 3→6 texel
同 81 taps 支撑 24.5 texel、核 5→7 taps
支撑 3.5 texel、物理支撑 clamp [1.25,30]
texel；精确圆盘 oracle MAE 深度 0.45/0.70/
0.90/0.98 = 0.0130/0.0286/0.0609/0.0847
→ 0.0103/0.0201/0.0323/0.0346，selftest
108→109、shadow/all words 15856/18380→
18560/21092，五带 17.5/26.2/31.5/16.2/33.2
逐数不变（welcome 半影本在旧窗内，如实
登记非画面收益），probe+bloom_probe 双
exit 0、坏 ICD exit 3。残余：生成圆盘深度
非 shadow atlas/tilemap/VSM、6-texel 搜索
间距薄 blocker/平均偏差、深度约 0.93 以远
边缘仍可漏、Extract 几何 probe/planar
projective pass、split-sum V=N、sheen
法线向 lod、transmission eta²/厚度/
多散射；pc 青光缺失保留登记待 eevee
正确后回修。本轮补 **sheen env 质心方向 +
lod4**：旧法线向 lod 2+2r 辐照度近似出清
——Charlie lobe 一阶矩向视线方位倾
51°（r0.25/mu0.1）/26°（0.5/0.1）/
9°（1/0.1），同一分层求积单源出 E+质心、
LUT 17×9→17×18 质心块、GLSL 质心向采样
envAtlas lod4（|质心| 0.43..0.68 低于 GGX
lod4 mean-cos 地板 0.667）；210 例合成环境
oracle MAE 0.2345→0.1227，质心配旧 lod
0.1448 拒绝，低粗糙视线侧亮盘过冲登记
（disc_vside r0.1/mu0.05 精确 0.534 vs
1.247）；selftest 109→110、env/all words
4037/21092→4189/21244，五带
17.5/26.2/31.5/16.2/33.2 逐数不变
（sheen 权重 0，非画面收益），
probe+bloom_probe 双 exit 0、坏 ICD exit 3。
残余：sheen 核形仍 GGX 近似（无 SH/Charlie
加权积分）、split-sum V=N、transmission
eta²/厚度/多散射、planar projective/
shadow atlas；pc 青光缺失保留登记待 eevee
正确后回修。细节见 EEVEE_SHADER_EXEC 末节。
本轮补 **transmission 直接光 BTDF + eta²
辐射口径**（其间 sheen 直接光 Charlie BRDF
selftest 110→111）：背光 transmission 闭包
直接项恒 0（两直接路径 clamp NoL≥0）、env
响应通量 E 非辐射 E/eta² 过亮 2.25× 同源
出清——单界面微面 BTDF h=normalize(-(1.5l+v))
接通 emit/frame、门 NoL<0 正面光精确 0，
下半球求积对 E/eta² (0.5,0.25) 0.4038 vs
0.4031 等三点，env 响应 E/2.25、嵌套保留
通量 E；selftest 111→112、env/all words
4841/21888→6994/24041，五带逐数不变
（transmission 权重 0，非画面收益），
probe+bloom_probe 双 exit 0、坏 ICD exit 3。
残余：coat 直接 Blinn 非 GGX、transmission
厚度/多散射、sheen 核形 GGX 近似、split-sum
V=N、planar projective/shadow atlas、BSL
body 134/134；pc 青光缺失保留登记待 eevee
正确后回修。细节见 EEVEE_SHADER_EXEC 末节。
本轮补 **coat 直接光 Blinn→GGX**：env coat
GGX F0=0.04+Smith、E 入 lobeLut，直接 coat
仍 Blinn 峰值恒 1，积分 albedo r1/mu0.5
0.388 vs E 0.021 过 18×、r0.25/mu0.1
0.0024 vs E 0.404 欠 168×（离线求积）——
新 crate::coatdirect f=F·D_ggx·G/(4NoLNoV)，
alpha/Smith 与 lobelut 同源，接通 emit/frame
双直接路径，L 半球求积对 coat E 三点差
≤0.005、r0.1 镜面峰 f=31.8 不做增益校准；
selftest 112→113、welcome body words
874→1423、frame body 1895→2969，通道五带
逐数不变（floor coat 0），frame body 带
coat 0.6/r0.1 真执行 mean rgb
66.7/76.8/75.8→67.6/77.7/76.7，
probe+bloom_probe 双 exit 0（SwiftShader
软件 Vulkan）。三 lobe 直接光至此均与 env
同 lobe；残余：base 直接 specular 仍
Blinn、transmission 厚度/多散射、sheen
核形 GGX 近似、split-sum V=N、planar
projective/shadow atlas、BSL body
134/134 loud blocked（语义抄入 0、未抄 0
≠ 抄完）；pc 青光缺失保留登记待 eevee
正确后回修。细节见 EEVEE_SHADER_EXEC 末节。

### 2.5 各线 selftest（他线为 HEAD `e810abc` 时点自报未复测，线8 本轮更新）

core 224 / light 53 / deferred 66 / material
main 125 / probe 124 / volume 223 /
post 243 / shader 113（本轮），各线 commit
自报全绿，GPU/CPU exact 100%、
max_byte_diff 1（线1轮）。各线独立计数，
不求和。已真执行清单（各线最新轮）：
fog-glow 有限面板 segment（线1）、clearcoat
E_coat 直接衰减（线2）、LTC shape extension
（线3）、reflected-skybox split（线4）、PCSS
11-tap 双线性 PCF（线5）、temporal bloom
Catmull-Rom（线6）、body-AABB shadow
occlusion（线7）、envAtlas 烘焙/GGX
convolve/RGBA16F/BRDF LUT（含 sqrt 节点轴）/
multi-scatter/双线性源采样/pdf source-mip/
逐级预算/精确 texel 立体角/sheen-coat-
transmission LUT 采样/per-lobe 方向 envAtlas
采样/shadow PCF 圆盘边缘权重（线8）。

---

## 3. 难点（逐项：现象 → 已定位根因 → 未闭部分）

### 3.1 源面积 / 面板位置：bright 缺与 core/halo 过并存

welcome bright −3.36 而 core +1.76、halo +0.03（`4758b81`）。
已定位：Extract 声明 area 灯真实尺寸（softbox 0.5×2、
fill 3×2、面板 6×3、car 灯条 0.14×19），早期 compose/
shade 把每盏灯塌缩成中心点——高光能量浓缩成过宽饱和
核心、有限源应抬起的亮围边反而暗；地板完美镜面把
teal 面板核心原样复制进地板（bob 底行 core=0，
Eevee 底行 core 格曾 41%/13%）。已真修：矩形源分层
采样（预算 16，L=Φ/(πA)，specular 逐样本 GGX）+
glossy 反射足迹扩散（sigma 由 roughness×焦距导出，
掠射拉长）。executor welcome core 6.43%→4.34%
（bob 4.69）证明方向对，但 compose 全帧 core 仍 6.43%：
残余登记为面板直射核心面积 + bloom 叠加、**面板位置/
宽度与 bob 预览差**（bright 区主因面板位置位移，
cell 分解登记）。未闭：LTC 解析积分未接 compose
（线3已有 LTC 面）、逐样本软阴影已真执行但帧仍中心
VSM PCF（接入需 tagging margin 扩 jitter tap）、
真 GGX lobe 反射形状/各向异性未做。

### 3.2 env 双计：反复出现的同类 bug 家族

已抓实例（全部真修并加门）：(a) planar 与 envAtlas
同估反射辐射却全强求和 → 分区 planar 0.65/env 0.35；
(b) body/panel env spec 漏乘场景 environment intensity
（studio 0.25）；(c) 直射光 per-light ambient floor
（0.08/0.25）与 atlas env diffuse 双计，且抬高 planar
capture 里 body 底面 → 直射改纯 lambert；
(d) film ratio 双计（bloom Additive-on-display 与
AgX-on-display 序）；(e) 常数灰 ambient 与方向性
indirect 叠加（beta factorial 见 §4）。未闭风险：
方向性 L1 IBL（线1）、envAtlas 场景烘焙（线8）、
真场景 cubemap atlas（线4）、SH L1/L2 探针网格（线5）、
planar capture、一次 bounce 解析——**多条 env/indirect
通路并存于不同线、不同场景面，尚无统一能量账本**
证明同一份入射能量只计一次。专家判断见 Q1/Q2。

### 3.3 tonemap / 显示变换：无 renderer scene-linear HDR 出口

compose 显示链为 Reinhard 参考 + shoulder_exposure +
highlight softcap（hue 保持标量 knee），**不是**
Blender AgX/Filmic，也不冒名。线6已真执行 AgX 与
Filmic（Hable 形，公开常量自有代码），但
**renderer scene-linear HDR 出口未有**（bob/deferred 无 HDR
出口；线6 `4c80dcd` 以解析重建 HDR（命名非 renderer，mean 0.1017/max 2.546）跑通 GTAO/DOF/Karis bloom/TAA/film/AgX|Filmic 全链，AgX MAE 0.029894/Filmic 0.024409，曲线+重建失配如实登记不称 bob 等价；LDR 冒充 HDR 被像素证据门抓住）；
Blender OCIO Filmic 精确 LUT/look 未做。已证显示层
压不动 core（§4 EV factorial + ACES 反演）。未闭：
bob 侧声明的 neutral/ACES 与 Eevee 侧 Reinhard 参考
之间的分布差有多少是 tonemap 形状、多少是线性域能量
分布，尚无同线性帧双 tonemap 对照分解。见 Q7。

### 3.4 floor zone 超额 +3.02 byte（§2.3）

GGX convolve 已把 panel 能量收回 lobe（scene atlas
mip4 peak box 0.735 → GGX 0.306），env 双计两项已修，
超额经 capture 归一 + planar coverage 两轮降至 +3.02（§2.3）。旧分解 planar +15.15 与
bloom_planar +16.23 是大项，env 仅 +2.91。
残余登记：capture body/background 亮度
（light×1.15 未归一、无阴影）+ env diffuse 系数
0.35 校准 + 证据 tonemap 分布；离线换 ACES+sRGB
重算区均值 71.0→83.4，证明 tonemap 在压不在抬。
未闭：planar capture 本身的亮度标定（capture 场景
着色 env 关、单次捕获无多 bounce、cubemap 单点无
parallax/influence 选择）与 bloom 对反射地板的
二次辉光是否应存在/量级。见 Q5/Q6。

### 3.5 G 通道缺口 −4.1（R/B 近 bob）

根因已定位一层：常数灰 ambient 抬 G 必同抬 R/B，
且无间接 bounce（body-orange 代理区 G 曾 −5.9）。
方向性 L1 IBL + 一次 bounce 后 G 缺口 −3.9→−2.4，bloom PSF/四次源衰减轮后 −4.3→−4.1（§2.1），
env_tint G 最高证明方向对；但 beta 0.85 强档把
G 闭到 −0.9 的同时 R +4.0/B +3.8、dark 22.69
（bob 28.29）、halo 过冲、car R 回退——可见法线
偏上/偏后 + bounce 新能量与旧灰补偿叠加，定版
beta 0.50 并下调 env scale 使 indirect 替代而非叠加。
未闭：L1 单 lobe 无 envAtlas 资产/L2+、bounce 一次
解析无遮挡/多 bounce、body 上部 band 均值低于 bob
（ambient 改走 env 项后 SH 尚未承载全部 ambient）。
见 Q4。

### 3.6 car 反射 core 缺 + dark 太亮

car core 1.86% vs bob 2.63%、dark 59.10% vs 62.21%（`4758b81`）、
反射区 zone_lum −13.0。bloom 源衰减前 core 2.45%
是 bloom 尖峰补偿地板反射条纹缺失的假象，衰减后
暴露真缺口（不拿 bloom 尖峰冒充反射 core，已立规）。
dark 缺口收至 −3.11，暗部仍被 ambient/env/
vignette 抬高。car blocked 面登记：transmission
玻璃/alpha 排序、MR/normal/AO 纹理通道、box 投影
envAtlas、platform 平面偏移/反射模糊、体积车灯
光束、TAA/neutral tonemap。线2 env-sample rough
blur 已真执行（透射 std −42%、反射 std −55%），
但固定 5×5 gather 核截断 ±2σ、非真 mip 链。
见 Q8/Q9。

### 3.7 probe 烘焙与 LUT 家族残余

线8 envbake 是 frame 值捕获场景烘焙（glow 双盘/地板/
背景板/world），**非 Extract 几何 sphere-probe 烘焙**
（body/logo 网格不在烘焙场景、无 Eevee probe pass）；
线4真场景 cubemap capture 已有（18 GLB parts 光栅），
但单点无 parallax、面着色 env 关。multi-scatter 已补
（常数环境积分极限）、convolve pdf source-mip 本轮已补；sheen/clearcoat/transmission
LUT 仍 blocked（线2 thin glass/BSSRDF Burley 闭包与体积衰减已真执行），多层
折射仍 blocked。见 Q10/Q11。

### 3.8 执行面残余（loud blocked 清单摘要）

GPU shading/capture/postfx 步（deferred/background/
volume/AO/forward/probe capture 的 GPU 面）BLOCKED，
GPU 面只有 film accumulate/resolve/display + 各线
合成探针；compute 路径双缺（lowering + sys extern）；
shadow atlas/tilemap/VSM 为缩放形态（8×8 tile/64px 页，
非上游 32×32/256px/8192）；bloom 金字塔中间层已
RGBA16F HDR（线8，core_peak 真值 2.287、halo
5.11/255、core_px 10952），但 scene 输入/final
仍 RGBA8、合成输入与场景 HDR 接线未通；temporal bloom
已真执行且真 velocity 接线（线6），renderer 多帧 color/float velocity 出口仍 blocked；
真 GPU 未验。完整清单见各线 EXEC 文档 Blocked 节与
台账 blocked #1–#12。

---

## 4. 已试方法与负结果（不要重复建议这些）

| 方法 | 结果 | 结论 |
|---|---|---|
| 全局 EV −0.1/−0.2/−0.3 | halo 6.05/4.04/3.57、dark 28.42/32.52/36.61 先收敛/过冲，core 只 7.18/7.02/6.81 | 曝光压不动饱和面积，拒绝 |
| ACES 反演 display-only 强压 core→4.69% | 须 cap max_lum ~220，杀亮核 | 拒绝显示层冒充源头修复 |
| bloom composite 强度上调（bright-core 校准） | halo_gain 升、core_px 升、core_gain 不变（clamp 饱和） | 过冲买的是钳位非实测核，已回敛 |
| bloom 源衰减无上限线性守恒 scale 3.19 | welcome mean/bright/core 全过冲（core 8.38%） | 能量移入中间调在显示变换中扩张，守恒须按显示域 |
| bloom 源衰减上限 1.8 | core 环带 factor>1 仍扩 core 到 7.03% | 定版上限 1.35（环带 factor<1、围边 >1） |
| 方向性 IBL beta 0.85/hemi 0.30 | G 缺口→−0.9，但 R/B/dark/halo/car 全回退 | 定版 beta 0.50 + env scale 下调，indirect 替代旧补偿 |
| 常数灰 ambient 抬 G | R/B 同抬、body-orange G −5.9 不闭 | 必须方向性/逐通道 |
| env atlas box mip 链 | panel 能量摊满 texel 足迹，地板宽域抬升、正中稀释 | 已换 GGX 重要性预滤波 |
| per-light ambient floor | 与 env diffuse 双计、planar capture body 底面过亮 | 已删，ambient 只经 env 项 |
| planar+env 全强求和 | 五带 all delta +25.0（求和口径 15.1） | 已分区 0.65/0.35 |
| temporal bloom 紧 3×3 rectification 盒 | glow 平台平坦，历史处处 clamp 到当前，时域平滑恰好不做事 | 已换比率域扩宽盒 |
| temporal bloom 加性 pad（∝当前值） | 暗相 pad 小亮相 pad 大，均值被压低（0.325 vs 真 0.4） | 同上 |
| 距离派生 motion objFlag | cov_bad=118（转轴附近 prevPos≈pos） | 已换显式 per-part 属性 |
| 证据 tonemap 换 ACES+sRGB 离线重算 | 地板区均值 71.0→83.4 | tonemap 在压不在抬，超额不在显示层 |
| ad-hoc env 因子 Schlick×(1−0.5r) | 粗糙能量形状错（r=1 给 0.5，积分真值 A+B=0.3164） | 已换 split-sum LUT + multi-scatter |
| bloom log-normal 八度权重（半径居中） | 53% 辉光能量落 32/64px 级、2px 仅 1%，PSF 呈 ~28px 环峰；halo 过冲 + bright 饿死 | 已换 CIE 形 1/(r²+core²) 尾 PSF 八度环带能量（`ce5d8a2`） |
| bloom 旧 cap 1.35 / 显示加权守恒 scale 1.272 | 前者丢三分之一 added 能量（bright 10.31、G 缺口 −6.6）；后者丢更多（glare 守恒辐射能量，显示扩张是真的） | 定版线性守恒 cap 2.0；extent 3×radius 亦试，halo/MAE 更差拒绝 |
| capture 面板 direction-only lambert×1.15 | 面板被远光全强照亮、地板镜像带 55.0 vs bob 27.5 | 已换 area form factor + 单源权重（`df72c01`，§2.3） |
| SSS plain disk gather | 跨轮廓渗色（暗侧中心 tap 0.4375） | 已换 object-id/depth 拒绝 gather + 权重重归一（`9419dca`） |
| GGX convolve 最近 texel 源采样 | 重要性样本吸附 texel 中心、低粗糙级台阶/firefly | 已换双线性八面体采样（§2.4；数字量级小如实登记） |
| GGX convolve 源固定 level0 | 尾样本大立体角取锐 texel、峰由方差决定 | 已换 pdf solid-angle 选源 mip + 源金字塔三线性（§2.4；五带不变、lod 统计为据） |
| GGX convolve 等面积 texel 近似 | 源 texel 立体角取均值 4π/128²，lod 极点误设 −0.83/对角 +0.36、rough1 全样本同 lod | 已换精确 Ω=4(Σ|dᵢ|)³/size² + 金字塔立体角加权（本轮，§2.4；spread 1.181、五带不变） |
| bloom 全局抬升三格（cap 2.8/radius 40/shoulder+knee） | bright 升但 core/halo/dark 全过冲（线1 factorial） | 全局格证伪，定版四次源衰减 1/(1+r⁴)（`4758b81`） |
| planar clamp-to-edge + env spec 叠加 | 视锥外地板抹边、地板区超额（线4） | 已换 coverage fade + env 只补未覆盖份额增益 1.0（`041709f`） |
| LDR 帧翻 bool 冒充 HDR 输入 | additive/AgX 双计风险（线6） | 已换像素证据门（max lum>2 且 ≥0.1% px>1），冒充 loud BLOCKED（`4c80dcd`） |

---

## 5. 具体求助问题清单（请逐条回答，可只答有把握的）

回答格式建议：每条给「判断 → 公式/伪代码或参数推导 →
预期对 §2 数字的影响方向与量级 → 如何验证（负向探针/
factorial 分解）」。凡建议调参，请给参数的物理推导或
标定方法，不要只给魔数——本仓规矩是命名常数须有来源。

### 能量账本与 env 通路

**Q1（统一能量账本）**：方向性 L1 IBL、envAtlas 烘焙、
真场景 cubemap atlas、SH L1/L2 探针、planar capture、
一次 bounce 六条通路并存（§3.2）。在不抄 Eevee 代码的
前提下，你建议用什么结构保证同一份入射能量只计一次？
分区权重（如 planar 0.65/env 0.35）应如何从几何/
粗糙度推导而非标定？给出可落地的账本设计与审计探针。

**Q2（env diffuse 承载）**：ambient 改走 env 项后 body
上部 band 低于 bob、SH 尚未承载全部 ambient（§3.5）；
env diffuse 系数 0.35 是校准值。diffuse IBL 应走
SH 辐照度、atlas 采样还是探针网格？系数应由什么
归一化条件定死（白炉/常数环境复现）？

### 源面积、面板与分布形状

**Q3（bright 缺 + core/halo 过）**：§2.1/§3.1 的分布
形状矛盾，executor core 已 4.34% 而 compose 6.43%。
你判断残余主因排序：面板位置/宽度几何差、bloom 叠加、
LTC 未接、反射 lobe 形状、还是 tonemap 肩部？给一个
能逐项证伪的 factorial 实验设计（每格预期数字方向）。

**Q4（G 缺口）**：beta 强档闭 G 必伤 R/B/dark/halo
（§3.5）。逐通道方向矩之外，什么机制能只补 G 不抬
R/B——L2+ 方向项、body bounce 遮挡、面板 teal 色
的二次散射、还是材质 albedo/顶点色 gamma
（vertexColorGamma 无槽位登记）？量级估算？

**Q5（floor zone 超额）**：+9.98 byte，planar +15.15、
bloom_planar +16.23、env +2.91（§2.3/§3.4）。
planar capture 亮度标定（light×1.15、无阴影、env 关）
应如何归一？bloom 对已反射地板的二次辉光在物理上
应保留多少？p999 gap +61.9 与区均值超额如何同时收？

**Q6（反射模糊）**：现 glossy 反射为各向同性 sigma
扩散（掠射拉长上限 3×/40px）+ planar capture box mip。
真 GGX lobe 积分 / 镜像预滤 mip 链 / 屏幕空间足迹
三条路，在 SwiftShader 软件 Vulkan + 确定性约束下
你推荐哪条？sigma 与 roughness/焦距/掠射的正确关系？

### tonemap 与 HDR 链

**Q7（显示变换分解）**：无 scene-linear HDR 出口时，
如何量化 Reinhard 参考 vs bob neutral 声明的分布差？
若只能拿到 bob LDR 帧，反演线性域的可行边界在哪？
AgX/Filmic 已真执行但无 HDR 输入——你建议先补
deferred HDR 出口、还是先做同线性帧双 tonemap 对照？

**Q8（bloom 源衰减的原理化）**：现衰减
1/(1+(lum/0.35)²) + 显示域上限 1.35 是实测标定
（§4）。有无更原理化的源能量再分配（Karis 平均、
firefly clamp、能量守恒金字塔归一）能同时解释
welcome 面板 lum~2.9 与 car 面板 lum~0.2 的保留率差？
（线8金字塔已 RGBA16F：RGBA8 时代 accum 峰钳
1.000 vs 真值 2.287、core_px 少 178、final mean
逐级量化上偏 +0.08/255；scene/final RGBA8 与
合成输入的剩余误差量级？）

### car 专项

**Q9（car 反射 core + dark）**：core −1.57、dark
−11.43、zone_lum −13.0（§3.6）。地板反射条纹 core
应由 planar capture 分辨率/模糊、灯条源面积采样、
还是车漆 clearcoat lobe 补？dark 太亮先砍哪条通路
（ambient/env/vignette/背景辉光）而不伤 mean G 已对齐
的现状？transmission 玻璃不透明深色调的最低成本真修？

### probe / LUT 家族

**Q10（Extract 几何 probe 烘焙）**：envbake 现为
frame 值捕获场景，body/logo 不在内（§3.7）。sphere
probe 捕获点选择、parallax 校正（box 投影）、
influence 混合、capture 时 env 开/关（多 bounce
迭代次数）在本栈的落地顺序与每步验收数？

**Q11（multi-scatter 后续）**：本轮常数环境积分
Kulla-Conty 已白炉闭合（§2.4），但通道场景介电
低粗糙下量级 <0.1 lum。如何设计一个能实测 ms 贡献
的场景/探针（粗糙金属）验证 GPU 面真在工作？
sheen/clearcoat/transmission LUT 的优先级与
各自的能量审计方法？Favg=(F0+(1−F0)/21) 近似的
误差边界、是否值得换精确平均？

**Q12（软阴影消费）**：逐样本软阴影已真执行
（16 样本 rect emitter，penumbra L 4422/R 8227 px，
GPU/CPU 逐计数精确），但帧仍中心 VSM PCF。
tagging margin 扩 jitter tap vs 逐样本 atlas 重渲，
成本/质量判断？cone 中心值残余的影响量级？

### 验证方法学

**Q13（度量体系）**：mean/bright/core/halo/dark 五数
是否足够？建议补哪些可自动门控的量（分区 zone、
线性域能量、逐通道直方图距离、SSIM 类）？
「逼近 bob」的可接受阈值你建议定多少、为什么？
注意 bob traced 是唯一验收，Eevee 帧永不进台账。

**Q14（标定 vs 推导的边界）**：现有多处命名校准
（env scale 0.52/0.09、beta 0.50、planar share 0.65、
bloom 上限 1.35、env diffuse 0.35、light×1.15）。
哪些应被物理推导替换、哪些标定是正当的？
给一个「校准常数审计」清单格式。

**Q15（SwiftShader 风险）**：全部 GPU 实测在软件
Vulkan。哪些结论可能在真 GPU 上翻车（f16 存储、
textureLod 梯度、PCF compare、驱动对非法 SPIR-V
崩溃计拒绝）？上真卡前应补的最小验证集？

### 路线判断

**Q16（Eevee 语义优先级）**：blocked #1–#12 中，
你判断哪三项对 welcome/car 分布收敛收益最大？
（候选：LTC 接 compose、逐样本软阴影消费、
Extract probe 烘焙、HDR 链、planar pass 真渲染、
shadow atlas 真生成、GPU compositor glare。）
给排序理由与每项预期数字影响。

**Q17（PlayCanvas device 层）**：§1.3 的 device 层
卡点——hb_gpu 接 Null 后端、还是绕过 device 抽象
直连、还是维持 Eevee 语义路线？struct lowering
（clustered）与 device-grab 哪个先攻？

**Q18（自由补充）**：以上没问到、但你从 §2/§3 数字
里看出的根因或风险，请直接指出，并注明需要我们
补测什么数据你才能判断。

### 追加（2027-01-01 快照后）

**Q19（ACES/AgX/Filmic 选择）**：bob 侧声明
neutral/ACES、Eevee 侧 Reinhard 参考、线6 AgX/Filmic
已真执行、解析重建 HDR 全链已跑（§3.3，非 renderer 出口）。在
bright 缺 −3.36、core 过 +1.76、G 缺 −4.1 的分布下，
哪种显示变换的肩部形状最可能同时解释 bright 肩部
缺与 core 过？给同线性帧三变换对照的预期五数方向，
以及无 HDR 出口时用 LDR 反演做选择的误差边界。

**Q20（VSM vs 逐样本软阴影）**：逐样本软阴影已消费
（线3 `83e70dc`：16 分层 rect tap、penumbra
5212/7883 vs 解析 4422/8227、tagging margin 扩至
40.5、atlas 14 列）；线3 `24dba07` VSM LOD/clipmap 分配审计已真执行、线5 PCSS froxel shadow 已真执行，coarse-page GPU 采样/cube tilemap 仍 blocked。
继续逐样本路线还是补 VSM（方差/漏光/light-bleeding
抑制）在 SwiftShader + 确定性下更划算？tap cap 截断
最宽远地板 penumbra 的修法？

**Q21（temporal / Karis）**：temporal bloom 已真
velocity 接线（线6 `bba9ed1`：真 velocity MAE 为
零运动 32%、错号 26%），motion blur 已消费（线7），
线6 Karis firefly 已真执行（抑制比 0.072），TAA/jitter、anamorphic 仍 blocked。
Karis 平均应放在 bloom extract、temporal 累积还是
两者？与 §4 源衰减标定的关系（替代还是叠加）？
temporal 历史拒绝（disocclusion/depth）在无 float
velocity 出口时做到什么程度够？

**Q22（GGX convolve 采样预算）**：双线性源采样 + pdf 选源 mip + 逐级预算
256/512/1024/2048 + 精确八面体 texel 立体角已真执行
（本轮 src_lod_mean 0/0.696/1.507/1.595/1.461、rough1
spread 1.181，五带不变），数字量级小（§2.4）。
128² atlas 分辨率、texel 立体角中心求值（极点约 2%）、
split-sum V=N 无视角 lobe 三者哪个是 envAtlas 精度
瓶颈？给可测的误差探针设计（与 4096 样本参考
convolve 对拍的预期量级）。

**Q23（sheen/clearcoat env lobe）**：线8 本轮
sheen/clearcoat sampling 真接线（自有求积
17×9 RGBA16F binding 5、归一 sheen env E
≤0.9804、coat E body 0.0719、嵌套衰减、
selftest 95、五带不变 floor 权重 0）。
uniform-env E 乘 envSample（反射向预滤波）
对 sheen 这种宽 lobe 是否系统性错估？
sheen 应否改走 diffuse SH/irradiance 而非
反射向 envAtlas？给可测探针（常数环境 vs
方向环境对拍量级）。transmission LUT、
split-sum V=N 仍 blocked；pc 青光缺失保留
登记待 eevee 正确后回修。

**Q24（transmission 口径）**：线8 本轮
transmission LUT 真接线（lobelut A 通道自有
求积、能量分配口径光滑 head 0.9600/mid
0.9096/graze 0.1117、rough1 head 0.8808/
graze 0.7790、selftest 96、五带不变权重 0）。
env transmission 项用能量分配 E 还是折入
eta² 辐射因子？薄面 albedo 染色 + uniform-env
对背光/env 透射的系统误差量级？厚度/衰减/
多散射回收的最小真执行形态与可测探针？
split-sum V=N 仍 blocked；pc 青光缺失保留
登记待 eevee 正确后回修。

**Q25（per-lobe 方向 env 采样）**：线8 本轮
三 lobe 各自方向/lod 采样 envAtlas（sheen 法线
向 lod 2+2r、coat 反射向 coat lod、transmission
折射向自身 lod；合成方向环境 sheen 1.0/trans
0.0 vs 旧共享 0.2、常数环境逐数等价、selftest
97、五带不变权重 0）。sheen 法线向 + lod 2+2r
对 Charlie 宽 lobe 的系统误差量级？改走 SH
辐照度或 Charlie 加权 env 积分的最小真执行
形态与可测探针？transmission 折射向单采样对
粗糙透射（宽 BTDF lobe）的误差与 lod 映射？
split-sum V=N 仍 blocked；pc 青光缺失保留
登记待 eevee 正确后回修。

---

## 6. 约束（专家方案必须满足，否则无法落地）

1. **独立实现**：不引入外部渲染器/引擎运行时；bob
   submodule 只读零改动；Eevee/PlayCanvas 上游代码
   不抄（GPL/BSL body、数据表、LUT 一行不搬），
   公开论文公式自有代码实现并注明来源。
2. **语言/形态**：Rattle `.rt` + OCaml 胶水；无
   Python/JS；无反射；文件/函数 ≤1000 行；编译
   `--unproved`、std `.rti` 复用、低并发。
3. **确定性与对拍**：采样确定性序列；CPU 参考与 GPU
   镜像同公式逐像素对拍；负向探针（关断/清零/坏 ICD）
   必须能证伪新通路真在工作。
4. **不削没凑数**：bloom/reflect present 非零门不撤；
   不拿显示层压暗、曝光下调冒充源头修复；回退登记。
5. **验收不变**：bob traced 唯一验收真相；Eevee/GPU
   帧只落 `build/`，不进 preview/画廊/相似度台账；
   SwiftShader 必须标注软件 Vulkan 非真显卡。
6. **全局机制优先**：反射/env/bloom 是全局机制，
   不接受逐场景/逐例硬编码调参冒充机制修复；
   场景声明值（Extract）可用，画面结果不可反推硬编码。
7. **blocked 大声**：做不到的面 loud BLOCKED 登记，
   不静默降级、不代理冒充真资产/真 pass。
8. **独立不依赖**：方案不得依赖 Blender/PlayCanvas
   运行时或其资产管线（语义借鉴只走公开公式自有
   重实现）；PlayCanvas 侧已知 **pc 青光（cyan）缺失**
   待后修，专家方案不要把 pc 帧当对照真相——对照
   恒为 bob traced。

## 7. 验收判据（我们如何判断建议有效）

- **数字收敛**：welcome/car 的 mean/bright/core/halo/
  dark 五数向 bob traced 同口径收敛，且 factorial
  分解能归因（哪条通路贡献多少），不靠单数凑齐；
  已对齐项（如 car mean G、bloom/reflect present）
  不回退，回退即先修回退。
- **能量审计**：新通路过白炉/常数环境复现/零输入
  no-op 等能量门；env 双计类问题有账本或探针证明
  只计一次。
- **真执行证据**：真编译（`--unproved` + `.rti`）、
  真跑（SwiftShader 标注软件 Vulkan，854×480）、
  CPU/GPU 对拍 exact/max_byte_diff 报告、负向探针
  （清零/关断/坏 ICD exit 3 无假帧）全过；
  selftest 计数与台账同步更新，语义面/执行面分开报。
- **形态合规**：≤1000 行、无 Python、无反射、
  无上游 body 文本；帧只落 `build/`。
- 阈值本身请专家在 Q13 建议——在专家阈值与用户
  确认之前，不自设「达标」宣称完成。

## 附录：仓内出处与复现

- 台账：`docs/EEVEE_LEDGER.md`（上游清点、blocked
  #1–#12、执行面计数）；各线执行记录
  `docs/EEVEE_{CORE,MATERIAL,LIGHT,PROBE,VOLUME,POST,DEFERRED,SHADER}_EXEC.md`；
  PlayCanvas 台账 `docs/PC_LEDGER.md`。
- 线8复现（仓根执行，帧只落 `build/`）：
  `ocaml -I tools crates/hb_eevee_shader/probe.ml`
  与 `ocaml -I tools crates/hb_eevee_shader/bloom_probe.ml`；
  负向臂 `HB_ENV_MAX_LOD=0` 同命令。
- 术语：bright/core/halo/dark 为显示 byte 域 lum
  分带占比（§1.4）；zone_lum 为反射区分区均值差；
  present 门为 bloom/reflect 非零可见断言；
  factorial 为逐通路开关分解实验。
