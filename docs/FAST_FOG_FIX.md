# fast 雾洗白修复：PlayCanvas 对照校准目标与验收门槛（线7，2026-12-31）

> 依据：`docs/PLAYCANVAS_FOG_ANALYSIS.md`（上游算法/参数实读，
> 只学方法与参数语义、**不抄代码不抄资产**）、
> `docs/FOG_CHANNEL.md` §10–§18（当前实现状态）、
> `docs/FOG_CALIBRATION.md`（σ 恒等、相位探针）、
> `docs/GPU_SPIKE.md`「fast 去光追效果对比图」（当前洗白图）。
> 本文只定**目标参数与验收门槛**，不改代码、不改台账分。
> bob traced 仍是表面/反射唯一验收真相；fast/GPU 帧永不进
> preview/画廊/相似度/verify。目标值与实测值分开写，
> 未实测的一律标「目标」，不冒充已达标。

## 0. 当前洗白图：量测与根因排序

当前同场景 fast 帧（volumetric_fog scene 包，SwiftShader，
FOG_CHANNEL §13）：干净无蒙特卡洛噪点是真，洗白也是真——

| 量 | 实测（当前） | 说明 |
|---|---|---|
| 帧均值 fog 开 / 无雾包帧 | **192 / 107 字节（+85，≈+0.84 档）** | 洗白的主量测 |
| lights-on vs off delta | **108.74 字节** | 灯 inscatter 无遮挡全场注入 |
| σ 闭式误差 / 截断分离 | 0.25 字节 / 46.2（预测 46.4） | 步进数学与深度截断**没坏** |
| 包灯 shadow | **全 disabled**，atlas 是 producer-clear | 遮挡恒 1，板条/墙不挡雾光 |
| 呈现 | 无 tonemap 校准，composite 直出 | 高光无肩部、暗部被 inscatter 抬平 |
| g / albedo | 0.5 / 0.5（呈现默认值） | 未按例登记（shafts 应 0.6） |
| 包帧分辨率 | 几何/march/composite 同在 scale 0.5 | 双边上采样+TAA 只接了探针链（§18），包帧未接 |

根因排序（修复顺序即此序，**不许跳序调参**——在无遮挡、
无 tonemap 的帧上调 gain/g，调出的数在 shadow 接通后全废）：

1. **无 shadow**：PlayCanvas 光柱的「柱」来自 shadow atlas
   把孔外 inscatter 杀掉；我们包帧遮挡恒 1，等于每盏灯
   在全场均匀点雾，柱间谷底与背景一起涨（§2）。
2. **曝光/tonemap 缺位**：inscatter 线性叠加后无肩部压缩，
   均值 +0.84 档直接进 8bit（§3）。
3. **HG g 与散射增益未按例**：g=0.5 默认对 shafts（0.6）
   侧向散射偏高约 33%（§4 表），且无 per-light
   volumetricScattering 分离，omni/point 摊薄不了。
4. **半分辨率/TAA 未接包帧**：不致洗白，但决定柱缘锐度与
   banding，是画质最后一公里（§5）。

σ 本身不是根因：σ=amount 恒等已实测 ±2%（FOG_CALIBRATION），
洗白帧 σ 闭式误差 0.25 字节。**禁止用降 σ 治洗白**——那会
同时杀掉透射率消光（T 偏离 exp(-σd)），把物理量调成呈现量；
治洗白只许动遮挡、曝光、albedo/gain 分离（§4.2）。

## 1. 参数映射原则（对照校准的口径）

PlayCanvas 数值不能原样搬：场景尺度、灯功率单位、增益面都不同。
可搬的是**无量纲量与语义**，逐项映射如下：

| PlayCanvas 面 | 语义 | humanoc 目标面 | 映射 |
|---|---|---|---|
| density | 消光 σ（1/世界单位） | σ（=bob amount） | 尺度不变性：σ·L 恒定。shafts 上游 density 0.0015@球半径 90 → 1/100 尺度 σ=0.15（τ=σ·直径=0.27 两边同）；当前 bob 例 fog=0.068 是为 bob 相位/denoise 调的呈现值，fast 形须重登记，不得默认沿用 |
| extinction | 消光独立缩放 | σ_ext 与 σ_scat 分离 | σ_scat=albedo·σ_ext；extinction≠1 时只动 T 不动 inscatter，探针分开验（§4.2） |
| anisotropy g | HG 前向瓣 | anisotropy_g | 无量纲直搬：shafts 0.6、local-lights 0.55、fog demo 0.62、Bevy volumetric 0.5；钳 [0,0.95] |
| localIntensity（shafts 22） | 局部灯散射总增益 | march intensity/gain | **数值不搬**（灯功率单位不同：上游 intensity 15 vs 我们 998 校准功率）；只搬语义——一个独立于灯表面功率的散射增益面，按 §4.2 探针解出 |
| light.volumetricScattering | 逐灯散射系数 | per-light 系数 | 直搬语义与相对值：shafts 中心 omni 0.2、spot 1.0；理由（全向摊薄、近灯辉光先涨）同上游 |
| ambientColor×Intensity | 阴影区雾底 | ambient 项 | shafts (0.3,0.45,0.8)×0.004 量级：**近黑**。目标：ambient inscatter 渐近 ≤ clear 色 +0.01 线性，不许用 ambient 抬暗部 |
| tint | 雾反照率色 | tint | shafts (0.9,0.94,1) 近白微蓝；与 ambient 色分开登记 |
| scale / steps / localSteps | 呈现成本 | 同名面 | 直搬：scale 0.5；主 24、local 16；shafts 形主 10（无方向光）/ local 32 |
| shadowAtlas 4096 | 孔锐度 | atlas 尺寸/slot | 见 §2.1，按 slot 有效分辨率对齐而非总尺寸照抄 |
| bloom 0.015 / neutral tonemap | 呈现 | bloom/tonemap 面 | tonemap 形态直搬（neutral）；bloom 数值不搬（bob bloom 标量尺度不同，shafts 例现 0.16），按 §3.2 贡献量门槛定 |
| bias 0.06 / normalOffset 0.03 | 表面阴影 | march tap bias | **不搬**：那是表面面；雾无表面法线、无 normal offset，march bias 是归一化深度量（现 0.001），按 §2.3 扫 |

## 2. shadow atlas 喂 march + 灯 shadow

### 2.1 目标形态与参数

现状：producer depth pass 已真跑（§17）、主 march binding2
单 tap 螺旋已真跑（§15）、per-light quad 已真跑（§12），
但**包帧 atlas 是 clear、包灯全 disabled**——三件套没在
包场景上合流。本节目标就是合流，参数定版：

| 项 | 目标 | 依据 |
|---|---|---|
| 每灯 VP | 由包灯位/向/锥角派生（spot 透视、sun 正交级联、omni 立方体面），不再手写探针 VP | §17 残余「包灯 per-light VP 未派生」 |
| slot 分配 | 每盏 shadow 灯一 slot，slot 矩形进 uniform appendix，tap 钳 slot 内缩半 texel（已实现，保留） | §15 |
| atlas 总尺寸 | 默认 2048×2048；shafts 形 4096×4096（对齐上游） | 上游大 atlas 保小孔锐利 |
| slot 有效分辨率下限 | spot ≥1024×1024、sun 级联 ≥2048×2048（单级联起步，多级联后加）、omni 每面 ≥512×512；灯数超预算时**大声拒绝或降级登记**，不许静默缩 slot 到下限以下 | 孔/缝在柱内的锐度由 slot texel 决定 |
| 深度格式 | D32 比较采样（已实现）；nearest 单 tap + 螺旋偏移为当前定版，硬件 PCF 为后加项（加时须过 §2.2 条纹门，不得以 PCF 模糊冒充分柱） | §12/§15 |
| 螺旋偏移 | 半径 1 texel、黄金角 2.39996 rad/步（已实现，保留）；步数与之配套：shafts localSteps 32、volumetric 主步 ≥24 | 上游：texel 沿光束挤压，靠步数平均 |
| shadowIntensity | **1.0**（全遮挡）。<1 只许作逐例登记的呈现偏离，不许用它掩盖 atlas 没接通 | 上游语义 |
| castShadow 面 | 包几何默认 cast；墙/板条/壳必须 cast（光柱成形者）；发光标记球、灯位代理不 cast。cast=false 须逐件登记理由 | shafts 球 cast+receive |
| ambient | 不 shadow（已实现，保留）；ambient 量级按 §1 近黑 | §15 探针 wall delta 0.00 |

### 2.2 灯 shadow 开关目标（逐例）

| 场景 | 灯 | shadow | volumetric 系数 | 备注 |
|---|---|---|---|---|
| volumetric_fog 包 | sun 55 | **开**（级联/正交 slot） | 1.0 | 板条缝分柱靠它；当前洗白第一修复点 |
| | spot 150 | **开**（透视 slot） | 1.0 | 锥内 inscatter 被厅几何裁 |
| | point 5（红） | **开（cube 六面 slot，线5 已真跑 FOG_CHANNEL §20：sun+spot+point 占满 8 条目预算、面 512×512、A/B 负向 −2.17 字节）**；系数先压（下行） | 0.2–0.5 登记值 | 红晕是 halo 不是全场红雾；多 omni 超预算命名降级 OmniCubeSlotBudget |
| shafts 包 | 双 spot | **开**，slot ≥1024²（4096 atlas 内） | 1.0 | 孔洞塑形光柱，锥宽覆盖整球（inner/outer 14°/23° 上游形） |
| | 中心 omni | 开（默认关灯、开关登记同上游） | **0.2** | 上游原值与理由直搬 |
| 通用 | area 灯 | march 无 area kind，现 area→point 近似登记不变；其 shadow 按 point 形或 loud 拒绝，不静默无影 | 登记 | §13 残余 |

### 2.3 bias 目标

现 march bias=0.001（归一化深度，合法域 [0,0.1]）。
目标：以 {0.0005, 0.001, 0.002, 0.005} 四点扫，选
**漏光（柱外 inscatter 残留）与 acne 条纹（柱内周期性
暗带）同时过门**的最小值，逐场景形态登记（spot 透视
slot 与 sun 正交 slot 分开扫，深度分布不同）。
raster slope bias 未做（§17）维持登记，bias 扫不过门时
先加 slope bias 再动 shadowIntensity。

### 2.4 验收门槛（shadow）

沿用已有探针门并补包帧门，全部量化、缺一不算接通：

1. 探针形（已达，回归不许退）：occluded gain ≤35%×clear
   （实测 +3.2/+23.8=13%）、遮断子区 gain ≈0（实测 +0.0）、
   lit 子区 ≥70%×clear（实测 +8.7/+12.9）、wall/control
   delta ≤0.5 字节（实测 0.00）。
2. 包帧形（新门）：volumetric_fog 包 sun shadow 开/关
   对照——离柱区 inscatter 增益下降 **≥40%**（板条+屋面
   遮住大部分厅体），同时光柱区峰值保留 **≥80%**；
   两数同帧同曝光量测。达不到 40% 先查 cast 面/VP，
   不许调 gain 凑。
3. 分柱门：扫描线峰数与谷深比（口径同 FOG_CALIBRATION
   columns 探针：峰间距 ≥20px、谷深比=峰间最小/较低峰），
   volumetric 目标 **4 缝分柱（无横肋）、谷深比 ≤0.7**
   （FOG_CHANNEL §8.5 既定门）；shafts 目标双扇条纹
   谷深比 ≤0.7。横肋偏离只在 fast 形过此门后才谈撤。
4. 负向：slot 逃逸、enabled 指向不存在的灯、bias/
   intensity 越界 loud 拒绝（已实现，回归保留）；
   灯数超 slot 预算 loud，不静默降分辨率。

## 3. 曝光与 tonemap

### 3.1 目标形态

现状病灶：包帧 composite 线性直出 8bit、无 tonemap；
曝光 exp2(e) 由 march 源携带、表面侧 clamp-after-exposure
（fog_package 登记）——曝光施加点不统一、clamp 在
tonemap 之前，高光先截断再叠雾，肩部不存在。

目标定版（对齐 PlayCanvas effect 序与 FOG_CHANNEL §3）：

```
L_surf（线性 HDR，未曝光未 clamp）
  → march（L_ins, T 线性 HDR，RGBA16F）
  → composite: L = L_surf·T + L_ins（线性）
  → 曝光 exp2(e) 施加恰一次
  → neutral tonemap
  → bloom（雾在 bloom 前，光柱进 bloom）
  → sRGB/8bit
```

- 曝光**恰一次**：表面与 inscatter 同乘 exp2(e)，
  任一侧单独携带/单独 clamp 即 fail（负向探针 §3.3.1）。
- 中间缓冲 RGBA16F（march 已是；history 与 composite
  输出待升，§5），8bit 只在最后一步。
- tonemap 形态 neutral（shafts 上游）；Bevy 例
  TonyMcMapface 无面时以 neutral 近似登记，不冒充。
- clear/背景近黑（shafts (0.01,0.012,0.02) 形；
  volumetric background 0.035 登记值）：背景不洗白
  靠低密度+近黑底+ambient 近黑三件套，不是靠压曝光。

### 3.2 目标参数

| 项 | volumetric_fog 包 | shafts 包 | 通用默认 |
|---|---|---|---|
| exposure e | 0.2（例登记值，bob 形同值起步） | 0.95（例登记值起步） | 0，逐例登记 |
| tonemap | neutral（近似登记） | neutral | neutral |
| bloom | 例值 0.6 起步，按贡献门调 | 例值 0.16 起步（上游 0.015 数值不搬） | 弱 bloom |
| bloom 贡献门 | bloom 开/关帧均值差 ≤6 字节、光柱峰值增益 ≤15% | 同左 | 同左 |

曝光终值在 shadow 接通（§2）之后才许定版扫：
扫 e∈{登记值-0.5, 登记值, 登记值+0.5}，以 §3.3.2/3.3.3
两门夹选，不许单看均值。

### 3.3 验收门槛（曝光）

1. **单次施加探针**：同场景 e 与 e+1 两帧，tonemap 前
   线性回读（或关 tonemap 探针形）逐像素比值 =2.0±2%
   （饱和像素除外并计数登记）；fog 区与表面区比值
   一致 ±2%——不一致即曝光施加了两次/一侧 clamp。
2. **洗白量门**（同场景 fog 开/关、shadow 开、曝光定版后）：
   帧均值比 ≤**1.35×**（当前 1.79×）；离柱区均值增益
   ≤**15 字节**；背景区 p50 增益 ≤8 字节。
3. **对比门**：shaft/off 亮度比 ≥**2.0**（bob traced
   landscape 实测 2.20 为锚，fast 形不许低于其九成）；
   饱和像素（任一通道 ≥250）占比 <**2%**（灯盘/缝口
   直射斑除外区登记，区外计数）。
4. σ 闭式门不回退：双 σ 误差 ≤2.5 字节、截断分离
   ≥预测 50%（现门保留，曝光改动不许动 σ 面）。

## 4. HG 相位与散射增益分离

### 4.1 g 目标与量测锚

归一化 HG，g 钳 [0,0.95]。逐例 g 定版（§1 表）：
shafts **0.6**、local-lights 形 0.55、fog demo 形 0.62、
Bevy volumetric **0.5**（Bevy scattering_asymmetry 默认）。
当前呈现默认 g=0.5 对 shafts 是错位，须逐例登记覆盖。

相位比锚（解析值，探针门 ±5%，FOG_CHANNEL §8.4 既定）：

| g | forward/side | side/back | 4π·p(side)（侧向相对各向同性） |
|---|---|---|---|
| 0.5 | 11.2 | 2.41 | 0.537 |
| 0.55 | 16.3 | 2.51 | 0.469 |
| 0.6 | 24.8 | 2.58 | 0.404 |
| 0.62 | 29.7 | 2.61 | 0.378 |

读法：g 0.5→0.6 时侧向 inscatter 在同增益下 ×0.75、
前向 ×1.67。shafts 相机侧看光柱主要是侧向散射——
g 改对后柱会变暗约 25%，**补偿只许走散射增益（§4.2），
不许降 g 回 0.5 凑亮度**，否则前向瓣形错、迎光机位过曝。
对照 bob 实测相位 forward/side/back=218/62/59
（side≈back）是 bob 无 HG 面的登记差异，fast 形按 HG
走是有意偏离（FOG_CHANNEL §4），不冒充 bob 等价。

### 4.2 σ / albedo / gain 三分离（治洗白的正确旋钮）

| 量 | 管什么 | 目标 |
|---|---|---|
| σ_ext（=amount） | 消光 T=exp(-σd) | 恒等不调（§0 禁令）；shafts fast 形按 τ 对齐重登记（σ≈0.15 形起步探针，与 bob 例 0.068 分开登记、互不冒充） |
| albedo=σ_scat/σ_ext | inscatter 占消光比例 | 默认 0.5（Bevy 0.03/0.06）；洗白帧若 §2/§3 过门后仍亮，先降 albedo 扫 {0.5,0.4,0.3}，T 不受影响可独立验 |
| gain（localIntensity 语义） | 局部灯散射总增益 | 独立面、逐例解：以 shaft 峰值/离柱比（§3.3.3）为目标函数扫，解出值登记；方向光 gain 与局部灯 gain 分开（上游主/局部两 pass 同理） |
| per-light 系数 | 逐灯摊薄 | omni 0.2（shafts）、point 0.2–0.5、spot/sun 1.0（§2.2） |

顺序：σ 定 → g 定 → shadow 开 → 曝光定 → albedo/gain
最后扫。前一步未过门不许动后一步的数。

### 4.3 验收门槛（HG/增益）

1. 三向相位比对解析 ±5%（§4.1 表，g 逐例值）。
2. albedo 分离探针：albedo 0.5→0.25 时 T 通道逐像素
   不变（≤1 字节）、inscatter 减半 ±3%——证明消光与
   散射真分离，不是同一个旋钮。
3. per-light 系数探针：omni 系数 1.0→0.2 时其 inscatter
   贡献 ×0.2±3%、他灯贡献不变（逐灯开关差分量测）；
   近灯辉光区/远柱区比值随系数下降而下降（上游理由的
   可测形）。
4. gain 扫登记：每例 gain 定版值 + 扫点表进例头注或
   本文回填，不许只留终值无据。

## 5. 半分辨率 + TAA

### 5.1 目标参数

现状：探针链已真接（§18：427×240 march RGBA16F 直绑
双边 composite、EMA history、IGN 黄金比轮换），包帧已
接同一条链（FOG_CHANNEL §19，线6：全分辨率几何 +
半分辨率 jitter march 双边+TAA 上采样 854×480、
history RGBA16F、present 曝光恰一次；均值差 0.05
字节、收敛差 0.021、transition lag/recovered 过门；
scale 1.0 同跑对照与 reprojection 仍残余）。参数定版：

| 项 | 目标 | 依据 |
|---|---|---|
| scale | **0.5**（854×480→427×240），钳 [0.25,1] | PlayCanvas 默认；样本 ÷4 |
| 主步数 | 24（方向光+ambient）；无方向光形 10 | 上游默认/shafts 形 |
| localSteps | 16（默认形）；shafts 形 **32**（平均 texel 挤压） | 上游 local-lights 16、shafts 32 |
| 局部灯形态 | 每灯包围 quad 单独 march、只加 inscatter 不动 T（已真跑 §12，须并入包链；并入前主 march 全灯步进为登记残余） | 上游 §3.4 形 |
| jitter | IGN 逐像素偏移；TAA 开时每帧黄金比轮换（frameIndex mod 16 ×0.618034） | 上游形；§16/§18 已实现 |
| TAA α | 首帧/切镜 α=1（history 失效形），稳态 α=**0.2** EMA | §16/§18 实测形 |
| history 格式 | **RGBA16F**（现 RGBA8 探针形为残余，升格式后重过 §5.2 门） | HDR 光柱不截断 |
| 上采样 | 深度感知双边 2×2 tap（已真跑）；权重形 exp(-\|Δdepth\|/σ_d)，σ_d 现固定 1m——目标改相对量 σ_d=max(0.5m, 0.05×像素深度) 并探针对比后定版登记 | §16 残余 |
| 顺序 | 雾在 TAA 与 bloom 之前（composite→曝光→tonemap→bloom，§3.1） | 上游 effect 序 |
| 相机运动 | reprojection/历史失效未做为登记残余；静态/慢 orbit 形先行，运动形过 §5.2.4 前不宣称 | §16 残余 |

成本预算（854×480 基准，样本数可探针计数）：
主 pass 102k px×24≈2.46M 步/帧；shafts 形主 10 步
≈1.02M + 局部 quad 按屏幕面积。真 GPU 帧时未验，
SwiftShader 墙钟不冒充帧率（既定口径）。

### 5.2 验收门槛（半分辨率/TAA）

沿用 §16/§18 已达门为回归下限，补包帧与运动门：

1. 条纹 RMSE：bilateral+TAA16 ≤0.55×单帧且 <0.02
   （实测 0.01065 vs 0.03201）；signed 边缘渗漏
   |值|<0.003 且 <0.3×双线性（实测 -0.00203 vs +0.01106）。
2. 边缘带：剪影内 1–3px 带对截断闭式误差 ≤2.5 字节、
   分离 B ≥6 字节（实测误差 ≤0.37、分离 +9.8）。
3. 时域收敛与不粘滞：occluded seed 后 α=0.2 第 1 帧
   gain 近 EMA 预测 ±15%、15 帧后 recovered 近 clear
   ±10%（实测 lag +7.7/预测 7.6、recovered +20.5）；
   静态场景第 15→16 帧均值差 <1 字节（收敛），
   切镜 α=1 帧与无 history 帧逐像素差 ≤2 字节（失效真生效）。
4. 运动门（reprojection 落地后才启用）：orbit 0.25 rad/s
   （shafts 上游动画形）下光柱边缘 ghost 残影区增益
   ≤柱峰 10%；未落地前此门标 blocked，不以静态门冒充。
5. 包帧门：volumetric 包接链后 §2.4/§3.3/§4.3 全部
   重过（半分辨率不许把分柱谷深比推过 0.7、shaft/off
   压到 2.0 以下）；同场景 scale 0.5 vs 1.0 对照帧
   均值差 ≤3 字节、谷深比差 ≤0.05——半分辨率是成本
   形不是画质借口。

## 6. 修复顺序与总验收

顺序（每步过门才进下一步，步内参数扫点登记）：

1. **shadow 合流**：包灯 VP 派生 + slot 分配 + cast 面
   + 灯开关表（§2.2）→ 过 §2.4。
2. **曝光/tonemap 定版**：单次施加 + neutral + bloom
   贡献门 → 过 §3.3（此时洗白量门应基本达标）。
3. **HG/albedo/gain**：g 逐例、albedo/gain 扫 → 过 §4.3。
4. **半分辨率/TAA 接包帧** + history RGBA16F +
   局部 quad 并链 → 过 §5.2。
5. **同场景对照图重出**：shafts 同场景 fast 帧（当前
   待 OCaml 工具链恢复产包，GPU_SPIKE 登记）与
   volumetric 包帧并排 bob traced / PlayCanvas 形，
   标注 FAST 非验收；目检只作辅助，判定只认上面量测门。

总验收（一句话版）：shadow 开的包帧上，帧均值比
≤1.35×、离柱增益 ≤15 字节、shaft/off ≥2.0、谷深比
≤0.7、饱和 <2%、σ 闭式与相位比探针全过、半分辨率
对照差在门内。任一不过，登记残余与卡点，不调 σ、
不降 shadowIntensity、不关 TAA 凑图。

## 7. Blocked / 不冒充

- omni 立方体面 slot 已真跑（§20，appendix 8 条目
  预算内；超预算 cube 命名降级、局部 quad pass
  omni 仍 CPU 契约）；sun 多级联、硬件 PCF、raster
  slope bias：登记残余，未真跑前逐项标 blocked。
- reprojection/运动历史失效、σ_d 相对量、history
  RGBA16F：§5.1 目标，未落前不宣称运动形达标。
- 真 GPU 帧率、与 PlayCanvas 真机并排画质：未验，
  SwiftShader 数不冒充。
- 视频 cookie、轨道/翻滚动画、拖拽 orbit：上游形
  登记 blocked 不变（PLAYCANVAS_FOG_ANALYSIS §5）。
- 本文目标值（40%/1.35×/15 字节等）是校准门槛的
  **定版提案**，首轮实测后如须调整，改本文并登记
  理由与实测数，不许静默放宽。

## 8. 光柱分离校准实测（线4，2026-12-31）

同场景同机位一根尺子（`tools/fast_fog_metrics.ml`，列带
y 0.10..0.75）：bob traced `preview/png/volumetric_fog.png`
mean 73.35、col p5/p50/p95 16.34/48.50/159.46、
peak_valley **9.760**、dark<32 0.284。fast 包帧
（SwiftShader，427×240，shadow 已喂 march 的 cfbd439 形）
mean 94.26、29.07/66.19/194.30、peak_valley **6.685**。

扫参（每行只动一项，包帧重跑实测；fast 帧不进
preview/台账，bob 仍唯一验收）：

| 旋钮 | mean | col p5/p50/p95 | peak_valley | 结论 |
|---|---|---|---|---|
| 基线（target 0.42） | 94.26 | 29.07/66.19/194.30 | 6.685 | — |
| steps 64 / 128 | 94.16/94.18 | 谷不变 | 6.685/6.685 | 影层 32 步已分辨，步数不分离，保留 32 |
| HG g 0.3 / 0.6 | 83.31/104.53 | 28.08/47.94/189.35；29.97/84.82/202.14 | 6.743/6.746 | 校准在参考点吸收相位尺度，g 只重分配；保留 Bevy 锚 0.5 |
| bias 0/0.0005/0.005、atlas 1024–4096 | ≈94.26 | 谷不变 | ≈6.685 | 谷不是 shadow 采样漏光 |
| ambient 归零（单项） | 92.90 | 27.39/64.99/193.51 | 7.064 | background≠雾 ambient；Bevy ambient_intensity 0 |
| point 系数 0.2（单项） | 93.62 | 28.80/65.20/194.21 | 6.744 | §2.2 omni 0.2 |
| spot 系数 0.5（单项） | 80.85 | 26.26/42.96/189.41 | 7.213 | 方向/局部 gain 分离（§4.2）；局部灯在 4π boost 尺度上淹谷 |
| target 0.14/0.22/0.30/0.34（单项） | 72.80/79.09/85.26/88.30 | 谷 20.82/25.22/26.77/27.64，峰 186.96–192.22 | 8.980/7.496/7.141/6.953 | 峰是表面主导、谷是 inscatter 主导；降 gain 抬比值但 col p50 塌（0.14 时 27.55，bob 48.50） |

定版组合（`fog_package.rt`）：ambient stated-only
（background_strength 未 stated 时 march ambient 恰 0，
stated 时保留曝光携带）、omni/area 系数 0.2、spot 系数
0.5、sun 1.0、SHAFT_TARGET_L 0.42→0.46（组合下
0.42/0.46/0.50 三点 peak_valley 7.896/7.751/7.696、
mean 78.44/80.01/81.57、col p50 40.03/43.23/46.42，
0.46 为平衡点）。定版帧 mean **80.01**（bob 1.09×）、
col p5/p50/p95 **24.36/43.23/188.84**、peak_valley
**7.751**（6.685→7.751，bob 9.760 的 0.79×）、
michelson 0.771（bob 0.814）、dark<32 0.407、
sat>250 0.002；双 σ 闭式误差 0.24/0.25 字节、截断分离
48.9 vs 预测 49.1、selftest 512。

残余登记：谷 24.36 vs bob 16.34 的剩余差不是 gain
（target→0 外推谷 ~16.7 但 mean ~62、p50 远低 bob），
是表面 L_surf·T 无 surface shadow occlusion（package
shader 既登记残余）+ 真被照亮的雾；峰 188.84 vs bob
159.46 同源（表面 Reinhard vs Tony、sun 表面无遮挡）。
这两项在表面/HDR 线，不许用降 σ、降 shadowIntensity
或关 TAA 凑（§6 总验收口径不变）。
## 9. 表面 shadow 落地（线1，2026-12-31 实测）

§2 的 atlas 此前只喂 march，表面直接光仍无遮挡：
volumetric_fog 包帧左墙/地板整片白爆、无窗格光斑
（用户追加验收点）。现 MRT 表面 fragment 同采样
producer atlas（binding2 atlas + binding3
SurfaceShadow uniform，producer Y-up VP 逐灯、
3×3 PCF、normal offset 约 1.5 texel 防 acne、
intensity 1.0、ambient/emissive 不遮；
package_surface_shadow.rt + package_fog_shader.rt）。
SwiftShader 同包同机位实测（427×240）：单加表面
shadow 时帧均值 94.3→50.7 字节、左墙区均值
192.8→26.6、地板出现与 bob 同位置的窗格光斑阵列
（目检对比图仓外）；与 §8 光柱校准叠加后均值
36.4、左墙 21.1、光斑仍清晰但整体偏暗（bob
traced 预览 73.4）——§8 的 ambient/系数是在无
表面 shadow 的帧上调的，按 §0 顺序应在 shadow
接通后重扫 gain/albedo 登记，不在此调 σ 凑亮。
σ 双闭式误差 0.24/0.25 字节不回退、截断分离
10.1 vs 预测 10.3、selftest 525。
残余：plain 非雾包帧表面仍无 shadow（producer/
descriptor 链未接）；omni point 灯表面不遮（同
march 口径）；spot 宽锥 slot 分辨率低、光斑边缘
靠 PCF 软化。bob traced 仍唯一验收真相，fast 帧
不进 preview/台账/verify。
