# Eevee 语义重实现：专家求助需求说明（线8 shader/台账）

> 用途：把当前真实状态、实测数字、已试方法与负结果、具体卡点
> 一次说清，请渲染专家逐条回答第 5 节的问题清单（Q1–Q22）。
> 数据口径：全部取自本仓 `docs/EEVEE_*_EXEC.md`、
> `docs/EEVEE_LEDGER.md`、`docs/PC_LEDGER.md` 与 git log 实测，
> 不编数；不同线的数字口径（HDR/LDR、场景、阈值标度）互不相同，
> 不跨线求和、不互比冒充同一进度。快照基线：eevee 分支
> `ce5d8a2`（线1 bloom glare-PSF 轮）及同日各线最新轮
> （线2 volume attenuation、线3 逐样本软阴影消费、
> 线4 capture 归一、线5 SSS 拒绝 gather、线6 temporal
> bloom 真 velocity、线7 motion-blur 消费、线8 本轮
> envAtlas GGX convolve 双线性源采样，见 §2.4）；
> §2.1 另列调度快照数（与仓内轮次口径不同处已标注，
> 不混算）。日期 2027-01-01。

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

### 2.1 welcome（仓内最新轮 `ce5d8a2` + 调度快照）

调度快照（线8任务面数字，口径与下表仓内轮次不完全
同源、并列登记不混算）：**core 6.41 vs bob 4.69、
bright 11.86 vs 14.95、地板 zone 52.19 vs 39.59**，
mean G 仍缺、car 反射 core/dark 仍缺（§2.2）。
仓内 `ce5d8a2`（bloom PSF 八度权重改 CIE 形
1/(r²+core²) 尾 + 线性守恒 cap 2.0，SwiftShader
854×480 同树基线逐数复现 `d1b4986` 后对照）：
mean (73.0,69.0,62.4)→**(71.6,67.1,60.6)** vs bob
(70.4,71.4,60.1)，R/B 向 bob、**G 缺口 −2.4→−4.3
回退登记**；halo 7.26→**6.15 vs 6.19**（过冲闭合）、
dark 27.07→28.72 vs 28.29；bright 12.02→**11.41 vs
14.95**、core 6.43→**6.77 vs 4.69**（回退登记）；
bloom bright_px 28537、halo_px 74352→54730、
mean_added (0.02220,0.02716,0.02534)、scale 2.000，
reflect 39379/gain 0.75 present 未削。car 同轮：
mean (69.7,50.6,41.1)→(65.1,48.3,39.6) vs
(63.6,50.8,40.3) R 回退闭合，core 1.06→2.01 vs 2.63、
dark 51.03→57.45 vs 62.21、bright 12.60→12.88 vs
15.81 向 bob，G/halo 回退登记。形态不变：**bright
缺、core 过、G 缺**——分布形状问题非曝光问题。

| 量 | Eevee | bob traced | 差 |
|---|---|---|---|
| mean RGB | (73.0, 69.0, 62.4) | (70.4, 71.4, 60.1) | R +2.6 / **G −2.4** / B +2.3 |
| bright >128 | 12.02% | 14.95% | −2.93 |
| core >200 | 6.43% | 4.69% | +1.74（过冲） |
| halo 96–128 | 7.26% | 6.19% | +1.07（过冲） |
| dark <32 | 27.07% | 28.29% | −1.22 |
| max | 248.4 | 254.9（复测轮） | — |

bloom present：bright_px 28547、halo_px 74323、
mean_added (0.02260, 0.02803, 0.02616)；reflect present：
reflected_px 39379、gain 0.75。方向性 env：
env_tint (0.1304, 0.1356, 0.1240)（G 最高）、
env_mean_added (0.03380, 0.02580, 0.02054)、
bounce_mean_added (0.00647, 0.00389, 0.00223)。
CPU/GPU film exact 100%、max_byte_diff 1。
注意形态：**bright 缺、core/halo 过、mean G 缺而 R/B 过**
——不是整体曝光问题，是能量空间/通道分布形状问题（§3）。

### 2.2 car（mean 为 `d1b4986`；band 为上一全量轮，标注轮次）

| 量 | Eevee | bob traced | 差 |
|---|---|---|---|
| mean RGB（`d1b4986`） | (69.7, 50.6, 41.1) | (63.6, 50.8, 40.3) | R +6.1（本轮 +0.4 回退登记）/ G −0.2 / B +0.8 |
| bright >128（bloom 源衰减轮） | 12.61% | 15.81% | −3.20 |
| core >200（同轮） | 1.06% | 2.63% | **−1.57（反射 core 缺）** |
| halo 96–128（同轮） | 5.95% | 7.91% | −1.96 |
| dark <32（同轮） | 50.78% | 62.21% | **−11.43（暗部太亮）** |

bloom/reflect present 不变（reflect reflected_px 153958、
gain 0.35，复测轮）。反射区 zone_lum 差 −13.0（源衰减轮
登记）：地板反射条纹能量缺，core 此前靠 bloom 尖峰补偿、
源衰减后暴露真缺口（§3.6）。

### 2.3 地板区专项（线4 probe，capture 归一轮 `df72c01`）

byte 地板区 reflect+bloom 均值 49.57→**43.88 vs bob
39.59，超额 +9.98→+4.29（−57%）**。根因分解定位：
emissive 面板被远光以 direction-only lambert×1.15
全强 diffuse 照亮（约占 capture 面板辐射三分之一，
左 softbox 镜像带 x0-200 为 55.0 vs bob 27.5 而 body
镜像带已低于 bob）+ 地板 diffuse 无衰减无阴影。
真修：解析三条 area 灯声明、form factor
（weight×ndl×emitter-cosine×立体角衰减，aim 处归一
为 1、近场 clamp 2）、DIRECT_WEIGHTS 0.85/0.85/0.75
单源、删 ×1.15、body-box 遮挡可见性（登记为近似
非 shadow map）。分解：on 48.48→43.03、planar-off
33.32→27.83、env-off 45.56→39.71、both-off
32.11→26.61；贡献 planar +15.20、env +3.32、
interaction +2.09、bloom_planar +16.03；p999 gap
+49.5 反射仍 plainly visible 未削。残余 +4.29 =
面板镜像条纹宽于 bob GGX lobe 覆盖 + 证据 tonemap。
注：调度快照地板 zone 52.19 vs 39.59（§2.1）与本节
probe 口径 43.88 不同源（疑 compose 全帧 zone vs
probe 区），两数并列、待统一口径复测，不混算。

### 2.4 shader 线（线8）通道面与本轮 multi-scatter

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
26.0/delta +8.5 证伪臂复现。残余：256 样本/texel
固定、源仍单级 level0（无 pdf 选源 mip）、
Extract 几何 probe 烘焙未接（§3.7）。

### 2.5 各线 selftest（`ce5d8a2` compose 口径，线8 本轮更新）

core 206 / light 49 / deferred 58 / material 94 /
probe 105 / volume 189 / post 190 / shader 87（本轮），
全绿，GPU/CPU exact 100%、max_byte_diff 1（线1轮）。
各线独立计数，不求和。已真执行清单（各线最新轮）：
方向性 IBL + bloom PSF（线1）、KHR volume attenuation
Beer-Lambert（线2）、逐样本软阴影 deferred+welcome
消费（线3）、capture 归一 + body shadow（线4）、SSS
object-id/depth 拒绝 gather（线5）、temporal bloom
真 velocity 接线（线6）、motion-blur 消费（线7）、
envAtlas 烘焙/GGX convolve/RGBA16F/BRDF LUT/
multi-scatter/双线性源采样（线8）。

---

## 3. 难点（逐项：现象 → 已定位根因 → 未闭部分）

### 3.1 源面积 / 面板位置：bright 缺与 core/halo 过并存

welcome bright −2.93 而 core +1.74、halo +1.07。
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

### 3.3 tonemap / 显示变换：无 scene-linear HDR 链

compose 显示链为 Reinhard 参考 + shoulder_exposure +
highlight softcap（hue 保持标量 knee），**不是**
Blender AgX/Filmic，也不冒名。线6已真执行 AgX 与
Filmic（Hable 形，公开常量自有代码），但
**scene-linear HDR 帧输入未有**（bob/deferred 无 HDR
出口），welcome 链启用 view transform 即 loud BLOCKED；
Blender OCIO Filmic 精确 LUT/look 未做。已证显示层
压不动 core（§4 EV factorial + ACES 反演）。未闭：
bob 侧声明的 neutral/ACES 与 Eevee 侧 Reinhard 参考
之间的分布差有多少是 tonemap 形状、多少是线性域能量
分布，尚无同线性帧双 tonemap 对照分解。见 Q7。

### 3.4 floor zone 超额 +9.98 byte（§2.3）

GGX convolve 已把 panel 能量收回 lobe（scene atlas
mip4 peak box 0.735 → GGX 0.306），env 双计两项已修，
超额仍 +9.98。分解显示 planar +15.15 与
bloom_planar +16.23 是大项，env 仅 +2.91。
残余登记：capture body/background 亮度
（light×1.15 未归一、无阴影）+ env diffuse 系数
0.35 校准 + 证据 tonemap 分布；离线换 ACES+sRGB
重算区均值 71.0→83.4，证明 tonemap 在压不在抬。
未闭：planar capture 本身的亮度标定（capture 场景
着色 env 关、单次捕获无多 bounce、cubemap 单点无
parallax/influence 选择）与 bloom 对反射地板的
二次辉光是否应存在/量级。见 Q5/Q6。

### 3.5 G 通道缺口 −2.4（R/B 反超）

根因已定位一层：常数灰 ambient 抬 G 必同抬 R/B，
且无间接 bounce（body-orange 代理区 G 曾 −5.9）。
方向性 L1 IBL + 一次 bounce 后 G 缺口 −3.9→−2.4，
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

car core 1.06% vs bob 2.63%、dark 50.78% vs 62.21%、
反射区 zone_lum −13.0。bloom 源衰减前 core 2.45%
是 bloom 尖峰补偿地板反射条纹缺失的假象，衰减后
暴露真缺口（不拿 bloom 尖峰冒充反射 core，已立规）。
同时 dark 缺口 −11.4 说明暗部整体被 ambient/env/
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
但单点无 parallax、面着色 env 关。multi-scatter 本轮
已补（常数环境积分极限）；sheen/clearcoat/transmission
LUT、thin glass/BSSRDF Burley 闭包、体积衰减/多层
折射仍 blocked。见 Q10/Q11。

### 3.8 执行面残余（loud blocked 清单摘要）

GPU shading/capture/postfx 步（deferred/background/
volume/AO/forward/probe capture 的 GPU 面）BLOCKED，
GPU 面只有 film accumulate/resolve/display + 各线
合成探针；compute 路径双缺（lowering + sys extern）；
shadow atlas/tilemap/VSM 为缩放形态（8×8 tile/64px 页，
非上游 32×32/256px/8192）；bloom 金字塔 RGBA8/no-HDR
（线8合成输入）与场景 HDR 接线未通；temporal bloom
已真执行但 welcome 多帧 glow feed/真 velocity 未接；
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
| GGX convolve 最近 texel 源采样 | 重要性样本吸附 texel 中心、低粗糙级台阶/firefly | 已换双线性八面体采样（本轮，§2.4；数字量级小如实登记） |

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
RGBA8/no-HDR 金字塔的误差量级？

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
已真执行但无 scene-linear HDR 输入（§3.3）。在
bright 缺 −3、core 过 +2、G 缺 −4.3 的分布下，
哪种显示变换的肩部形状最可能同时解释 bright 肩部
缺与 core 过？给同线性帧三变换对照的预期五数方向，
以及无 HDR 出口时用 LDR 反演做选择的误差边界。

**Q20（VSM vs 逐样本软阴影）**：逐样本软阴影已消费
（线3 `83e70dc`：16 分层 rect tap、penumbra
5212/7883 vs 解析 4422/8227、tagging margin 扩至
40.5、atlas 14 列），VSM/LOD 仍 loud blocked。
继续逐样本路线还是补 VSM（方差/漏光/light-bleeding
抑制）在 SwiftShader + 确定性下更划算？tap cap 截断
最宽远地板 penumbra 的修法？

**Q21（temporal / Karis）**：temporal bloom 已真
velocity 接线（线6 `bba9ed1`：真 velocity MAE 为
零运动 32%、错号 26%），motion blur 已消费（线7），
TAA/jitter、firefly-Karis、anamorphic 仍 blocked。
Karis 平均应放在 bloom extract、temporal 累积还是
两者？与 §4 源衰减标定的关系（替代还是叠加）？
temporal 历史拒绝（disocclusion/depth）在无 float
velocity 出口时做到什么程度够？

**Q22（GGX convolve 采样预算）**：本轮双线性源采样
数字量级小（§2.4）。256 Hammersley/texel 固定、
源单级 level0——pdf 选源 mip（solid-angle 选级）、
逐级样本数缩放、128² atlas 分辨率三者哪个是
envAtlas 精度瓶颈？给可测的误差探针设计（与
4096 样本参考 convolve 对拍的预期量级）。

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
