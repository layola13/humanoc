# 雾通道设计定版：确定性步进 + 屏幕空间 raymarch 混合管线

2026-12-31 用户定版。本文是雾通道的**设计真相**；参数校准
实测仍在 `docs/FOG_CALIBRATION.md`（σ 恒等、height 标高、
background 补偿），PlayCanvas 上游实读在
`docs/PLAYCANVAS_FOG_ANALYSIS.md`，GPU 方案对比在
`docs/GPU_EVAL.md` §3。本文不重复三者，只定通道形态、
数据流、接口、合成公式、性能预算与验收探针。

一句话：**雾退出蒙特卡洛估计器**。表面与反射仍由 bob
路径追踪（雾关），雾由确定性光线步进（symplect3d 形
+HG 相位）单独算 inscatter 与透射率，再按深度合成；
实时形态是同一套步进数学的 PlayCanvas 式屏幕空间
raymarch（半分辨率 + 每灯包围 quad + shadow atlas 单
tap + TAA 噪声轮换 + 深度感知上采样，**非 froxel**）。
不做真实光线追踪式体积采样：无随机散射事件、无逐样本
阴影射线树，遮挡只查 shadow atlas / 解析遮挡。

## 1. 糊的根源：蒙特卡洛方差 + 降噪

bob 现行雾是路径追踪体积散射：每条相机射线以随机自由程
采样散射事件，估计量方差 ∝ 1/spp。注册口径 spp2、预览
spp16 下雾区（光柱、halo）信噪比最低，bob denoise 只能
空间低通换干净，结果是**糊**而非噪：

- volumetric_fog 四缝光柱投影重叠后被 denoise 再合并，
  逐缝不分离，最后靠横肋几何偏离才分出 5 柱
  （FOG_CALIBRATION 多光柱分离节）；denoise=false spp8
  是纯噪点，峰形不靠它、也救不回。
- 互反射（bounces）把暗厅洗亮、柱间谷底抬高，与方差
  糊叠加成「雾灯不是体积」（shaft/off 1.23 → bounces=1
  后 3.58）。
- PlayCanvas shafts 例同理登记：bob denoise + 相位差使
  光柱条纹分离度弱于上游 raymarch（相似度 84±5）。

结论：加 spp 是线性买方差、denoise 是拿分辨率换方差，
两者都不治本。雾的单次散射积分本身是光滑的确定性
积分——沿射线定步长求积即可**无噪声**（误差只剩步长
离散化，可探针定量），这正是 Bevy / PlayCanvas 实时雾
画面干净的原因。表面 BRDF、反射、GI 的方差由 bob
继续承担，那部分 denoise 的代价可接受且已有校准。

## 2. 通道划分（定版）

| 通道 | 执行者 | 算什么 | 不算什么 |
|---|---|---|---|
| 表面/反射 | bob 路径追踪（`fog` 不发、amount=0） | 表面辐亮度 `L_surf`、反射/折射命中辐亮度、阴影、GI（bounces 按例登记） | 任何体积散射、雾消光 |
| 雾（离线/验收形） | symplect3d 确定性步进 | 沿主射线与反射射线的单次散射 inscatter `L_ins` + 透射率 `T`，HG 相位 | 表面着色、多重散射（ambient 项近似，见 §7） |
| 雾（实时/预览形） | GPU 屏幕空间 raymarch（PlayCanvas 形） | 同上数学，半分辨率雾缓冲 + 上采样合成 | 同上；且不进相似度台账（GPU_EVAL §2.1 不变） |

两形共用同一参数面与同一求积公式（§4），仓内算术参考
是 `crates/hb_volumetric_fog/src/raymarch.rt`（CPU 参考，
与 GLSL/WGSL shader 逐行同式）。离线形与实时形是
**执行形态**之别，不是两套雾：参数、σ、g、步数口径
单源，探针对拍（§8）。

与旧口径的关系（明说，不悄悄改）：FOG_CALIBRATION /
GPU_EVAL 旧文「bob traced 是雾形态与光度唯一验收真相」
自本文起**只对表面通道成立**；雾通道验收真相改为
确定性步进 + §8 探针（解析解、σ 恒等表、HG 比值、
分柱谷深）。旧文档回填登记为待办（§9），在回填前冲突
以本文为准。bob 仍是表面/反射唯一验收真相，GPU 帧
仍不进台账。

## 3. 数据流与接口

```
Extract environment（单源）
  sigma, height, tint/ambient(=background 补偿色), g, albedo
        │
场景几何/灯 ──► bob（fog 关）──► L_surf（线性 HDR，未雾化）
        │                              │
        └──► 深度 d_surf（每像素场景距离，天空 = max_distance）
        │                              │
灯表 + shadow atlas ──► 确定性步进 ──► 雾缓冲 (L_ins, T, d)
                                       │
合成：L = L_surf · T + L_ins ──► tonemap/bloom（雾在 bloom 前）
```

接口契约（实现方照此接，不许各自发明）：

- **参数单源**：σ = bob `fog(amount=)` 原样（消光系数
  /m，T=exp(-σ·d) 实测 ±2%，FOG_CALIBRATION）；height
  为标高 h，ρ(z)=σ·exp(-z/h)，无 height = 均匀；
  ambient/tint 取 background 补偿色同一数据源；
  albedo=σ_scat/σ_ext 默认 0.5（Bevy 0.03/0.06，bob
  无此面，登记近似）；g 默认 0.5（Bevy 默认，PlayCanvas
  shafts 0.6，逐例登记）。呈现参数（步数、分辨率
  scale、jitter）不写回场景。
- **深度**：步进终点 = 每像素场景距离 `d_surf`，钳到
  `max_distance`；天空像素 d=max_distance，T 在该处
  截断（成本界，不是雾墙）。深度来源见 §9 blocked：
  bob 深度 AOV 面未验，候选为 symplect3d 自有几何
  求交 / hb_gpu 深度缓冲，二选一须探针定版，不许用
  颜色反推深度冒充。
- **灯表**：方向/点/spot 全光散射为默认（对齐 bob
  语义，GPU_EVAL §3.2）；逐光 `volumetric` 开关只作
  调试/语义对齐 Bevy opt-in，默认开。灯功率用既有
  998 校准值，不在雾通道另设系数。
- **遮挡**：每步每灯只查一次 shadow atlas 单 tap
  （方向光级联、spot 透视槽位、omni 立方体面+归一化
  距离），无 normal offset（雾无表面法线）；tap 位置
  按步序在半径 1 texel 螺旋上偏移（黄金角
  2.39996 rad/步），平均阴影 texel 沿光束的挤压
  条纹——这是 PlayCanvas 分柱干净的关键技巧，定版
  必带。离线形可用解析遮挡（AABB/几何求交，精确
  0/1）替代 atlas，公式其余部分逐字相同，差异登记。
- **输出**：雾缓冲 RGBA16F，rgb=预乘 inscatter、
  a=transmittance，附每 texel 步进深度供上采样；
  合成在线性 HDR、tonemap/bloom 之前（光柱进 bloom，
  对齐 PlayCanvas effect 序）。

## 4. 步进与合成公式

沿射线 `o + s·ω`，s∈[0, d]，定步长 Δs=d/N（或按
光学深度自适应，§6），样本在段内固定偏移
`jitter·Δs`（IGN 逐像素确定性偏移，§5）。每段：

```
σ_i   = ρ(z_i)                          // 标高密度
dT    = exp(-σ_i · Δs)
S_i   = ambient + Σ_lights  C_l · I_l · att_l(x_i)
              · shadow_l(x_i) · p_HG(cosθ_l)
L_ins += T · albedo · tint · S_i · (1 - dT)
T     *= dT
```

`S_i` 段内取常数时均匀密度+常 S 精确望远镜化为解析
解、与步数无关（raymarch.rt 已探针验）；步数只为
shadow/height 沿射线的变化付费。T<0.005 早退。

HG 相位（归一化，g 钳 [0, 0.95]）：

```
p_HG(cosθ) = (1 - g²) / (4π (1 + g² - 2g·cosθ)^(3/2))
```

cosθ = ω 与「样本→灯」方向夹角余弦。g=0.5 时
side/back 相位比约 2.4（Bevy 语义）；bob 实测相位
side≈back、强前向瓣——新通道按 HG 走是**有意偏离
bob 相位、向 Bevy/PlayCanvas 对齐**，登记在案，
不冒充 bob 等价。

主射线合成（深度/透射率合成定版式）：

```
L_pixel = L_surf · T(d_surf) + L_ins(d_surf)
```

即表面辐亮度只被全程透射率衰减，inscatter 沿途累积；
不许用 `mix(L_surf, fog_color, 1-T)` 的距离雾近似
替代（那是 --fast 的消光-only 形态，无光柱）。

### 反射光线也步进

反射命中辐亮度同样穿雾。反射段起点为反射点、方向
为反射方向、长度 d₂（到反射命中面），其雾化为：

```
L_refl_fogged = L_ins_refl(d₂) + T(d₂) · L_hit
L_pixel = L_ins(d₁) + T(d₁) · [ 表面项 + 权重 · L_refl_fogged ]
```

即两段各自步进、透射率连乘、inscatter 按段顺序
衰减后相加——与主射线同一求积器，只是射线不同。
适用范围与 blocked 分开登记：

- 平面镜/解析反射、环境反射（d₂=max_distance）：
  反射射线与命中距离可知，全式成立，定版必做。
- bob 内部 glossy/多弹反射：bob 不暴露逐弹射线与
  路径长度，无法逐段步进；近似 = 对反射贡献按
  有效程长（d₁ + 登记的 d₂ 估计）做单段
  `T` 衰减 + inscatter，逐例登记，不冒充逐段真步进。
  bob 若日后出路径长度/AOV 面，再升级全式。

## 5. 实时形：PlayCanvas 屏幕空间 raymarch（非 froxel）

无 3D 体素网格、无 froxel 注入/积分 pass。三 pass：

| pass | 形态 | 分辨率 |
|---|---|---|
| 主 raymarch | 全屏 quad 沿视线步进方向光+ambient，输出 (L_ins, T) | scale×场景，默认 0.5，钳 [0.25, 1] |
| 局部灯 raymarch | 每盏 omni/spot 一个屏幕包围 quad，只在其体积内步进，**只加 inscatter、不动 T**（加色混合） | 同雾缓冲 |
| combine | 深度感知上采样 + `scene·T + L_ins` 写回场景 RT | 全分辨率 |

要点（PlayCanvas 实读，PLAYCANVAS_FOG_ANALYSIS §3）：

- 局部灯单独 march 的原因：辐亮度沿射线变化快
  （1/d²、锥衰减），共享步进需极多步；射线先与灯
  包围球/锥求交裁区间，每步都落在被照体积内；其
  inscatter 乘相机→样本的**解析透射率**（高度雾
  光学深度闭式积分），因局部样本不连续、不能递推。
- 步进抖动：IGN 逐像素偏移隐藏 banding；TAA 开时
  偏移每帧按黄金比轮换（frameIndex mod 16 ×
  0.618034），时域累积成平滑解——低步数换质量。
  离线形关时域、固定种子：同输入逐像素可复现
  （确定性探针 §8），抖动只是段内样本位置、不是
  随机估计。
- 上采样：最近 4 texel，权重 = 双线性 /
  (1 + 16·|深度差|/像素深度)（仓内 CPU 参考用
  exp(-|Δdepth|/σ_d) 形，probe 量 RMSE；二形择一
  以探针对拍定版，登记）。防雾跨几何边缘泄漏
  （近物光晕/背景串雾）。
- 顺序：雾在 TAA 与 bloom 之前；无方向光且无局部
  灯、或非透视相机时 effect 自动禁用（fail-close，
  不许静默出无雾帧冒充）。

## 6. 性能预算（步数 / 分辨率 / 采样数）

预算以**每帧步进样本数**计（可探针数、可跨实现
对拍），毫秒数须实测回填、不预估冒充。

| 档 | 分辨率 | 主步数 | 局部步数 | 样本/帧（854×480 基准） |
|---|---|---|---|---|
| 实时默认 | scale 0.5（427×240≈102k px） | 24 | 16/灯（包围 quad 内） | 主 ≈2.46M + 局部按 quad 面积占比 |
| 实时光柱例 | scale 0.5 | 10（无方向光时主 pass 只累 ambient+消光） | 32（平均 shadow texel 挤压，shafts 例） | 主 ≈1.02M + 局部 |
| 离线验收 | scale 1.0（410k px） | 64 | 32/灯 | 主 ≈26M + 局部 |
| 薄均匀雾 | scale 0.5 | 12 | 12 | 主 ≈1.23M |

锚点来源：PlayCanvas 主 steps 默认 24（钳 4–128）、
localSteps 默认 12（钳 2–64），catapult scale 0.5、
薄雾 12 步，shafts 主 10 / local 32。离线 64 步为
本设计定版值（探针验步数收敛后可调，调须改本文）。

省成本三件套（定版必带）：半分辨率（样本 ÷4）、
T<0.005 早退、max_distance 钳制。局部灯成本随
包围 quad 屏幕面积缩放，不随全屏。真 GPU 上
2.46M 步/帧量级 trivial、llvmpipe 软件光栅个位数
fps（GPU_EVAL 估，未验）——实时形帧率探针实测前
不许报 fps 数。

## 7. 已知近似（登记，不冒充）

- **单次散射**：多重散射缺失，暗部雾偏黑，ambient
  项补偿（对齐一个点）；bob 旧雾含多重散射+bounces
  洗白，新通道画面更「干净」部分来自于此，逐例
  相似度复评时登记，不拿旧分直接沿用。
- albedo 分离、g、tint 均为 bob 无面参数，按
  Bevy/PlayCanvas 语义取值登记（§3）；σ 与 height
  是唯一与 bob 校准恒等的量。
- FogVolume 盒形/密度纹理：步进器可加体积区间裁剪
  与密度纹理采样（接口预留：ρ(x) 逐点求值），
  未实现前 fog_volumes/scrolling_fog 仍是全场雾
  近似，blocked 登记不变。
- 高度雾 base>0 的 PlayCanvas 形（base 以下密度
  钳 σ）偏离 bob ρ(z) 公式，只在显式设置时可达，
  登记（params.rt 已注）。

## 8. 验收探针

实现落地时逐项出数，缺一不算通道接通：

1. **解析望远镜**：均匀密度+常 S，任意步数
   L_ins = albedo·tint·S·(1-exp(-σd)) 误差 <1e-4
   相对（raymarch.rt 已有此探针形态）。
2. **σ 恒等对拍**：黑/白墙对 T=(W-B)/(W0-B0) 复跑
   FOG_CALIBRATION 网格（amount 0.01–0.20 × d
   5–40），T 与 exp(-σd) 偏差 ≤2%；height 梯度
   复跑同表。
3. **确定性**：同输入连跑两次逐像素全等（离线形）；
   spp 变化不改变雾缓冲（雾与 bob spp 解耦的
   负向探针：bob 侧仍发 fog 关键字即 fail，双雾
   检测）。
4. **HG 比值**：forward/side/back 三向中心亮度比
   与 p_HG(g) 解析比偏差 ≤5%（对照 bob 实测
   218/62/59 的 side≈back，确认新相位真生效）。
5. **分柱**：volumetric_fog 原版几何（**无横肋**）
   扫描线峰数与谷深比（口径同 FOG_CALIBRATION
   columns 探针：峰间距 ≥20px、谷深比 =
   峰间最小/较低峰），目标 4 缝分柱、谷深比
   ≤0.7；横肋偏离在新通道下应可撤，撤后相似度
   复评登记。
6. **深度边缘**：合成深度阶跃场景，上采样开/关
   RMSE 对比（upsample.rt 探针形），边缘光晕
   量化登记。
7. **反射步进**：镜面走廊/铬球雾中场景，反射段
   inscatter 随 d₂ 单调、T 连乘与解析式对拍；
   关反射步进的差分图登记（证明反射雾真在算）。
8. **性能**：每档样本计数与 §6 预算对拍 + 实测
   ms/帧（离线形 CPU、实时形真 GPU 分开报；
   SwiftShader/llvmpipe 数不冒充真 GPU）。
9. **负向**：无灯/非透视相机 effect 禁用且 loud；
   σ<0、g 越界、scale 越界、深度缺失全部报错，
   不许静默默认出图。

## 9. Blocked / 待办（不假修）

- **symplect3d 本体未入仓**：仓内无源码/资产/接口
  记录，本文只定它须满足的契约（确定性定步长求积、
  HG、解析或 atlas 遮挡、(L_ins,T,d) 输出、反射
  射线同求积器）。本体来源/版本/接入形态待用户
  或协调线确认；确认前离线形以 hb_volumetric_fog
  CPU 参考为算术真相，不冒充 symplect3d 已接通。
- **深度来源未定版**：bob 深度 AOV 面未验（--strict
  探针待做）；symplect3d 自有求交与 hb_gpu 深度
  缓冲二选一，探针后回填本文。
- **真 GPU fog 帧**：探针帧已落（§10）；场景深度
  纹理、shadow atlas、独立 composite 上采样、逐灯
  包围 quad 仍未落，探针帧不冒充通道接通。
- **bob glossy 反射逐段步进**：路径长度面缺失，
  §4 近似登记，待 bob 面或 AOV。
- **旧文档回填**：FOG_CALIBRATION / GPU_EVAL /
  AGENTS GPU 节「bob traced 雾验收真相」表述按
  §2 修订；fog 类 5 例 + shafts 例在新通道下
  相似度复评（旧分不沿用），150 帧口径随通道
  切换重新注册。

## 10. 实现状态（2026-12-31 线3 探针帧 + 线1 深度真绑）

实时形已在 Vulkan 真跑：`hb_gpu_probe --fog`
（`crates/hb_gpu/src/fog_frame.rt` + `fog_depth.rt` +
`fog_pipeline.rt` + `fog_spirv.rt` + `fog_scene.rt`）。
线1 把解析深度换成真深度绑定合成：几何深度 pass
（探针墙 + 前景遮挡盒真三角形，D32 遮挡，MRT 写
L_surf + R32F 线性前向深度）→ march 采样
set0/binding1 深度纹理按真深度截断、输出
(L_ins, T) 到 RGBA16F 雾缓冲 → 独立 composite pass
`L = L_surf·T + L_ins`（不再 folded）。形态与本文
定版的对应关系，逐项登记不冒充：

- **确定性步进 + 屏幕空间 raymarch**：全屏三角形
  fragment 沿视线定步长步进（32 步、段中心规则、
  jitter 关），HG 相位、标高密度 ρ(z)=σ·exp(-z/h)、
  方向/点/spot 锥衰减+反平方、T<0.01 早退（本文
  §6 定版 0.005，探针帧沿用 CPU 参考 0.01，差异
  登记、待对拍统一）。无蒙特卡洛、无随机散射、
  无逐样本阴影射线——避免真实光追，速度与画面
  干净优先（用户 2026-12-31 追加口径）。
- **半分辨率雾缓冲 + 独立合成**：854×480 视口 →
  427×240（scale 0.5，PlayCanvas 形）；几何/march/
  composite 三 pass 同在雾分辨率，composite 独立
  pass 做 `L_surf·T + L_ins`；深度感知双边上采样/
  temporal history 未落（残余），帧仍是雾分辨率。
- **参数单源**：σ/height/background 经 fog_pass
  契约原样进 720B march uniform（set0/binding0
  真绑定 descriptor），σ 不缩放。
- **深度真绑**：几何 pass 真画墙（forward 18m）+
  前景遮挡盒（前脸 9.8m），线性深度 R32F 纹理
  binding1 真绑定采样（nearest/clamp，immutable
  sampler），march 终点 = 真深度截断、雾不穿透
  前景；解析深度已从 shader 删除（自测钉旧字面量
  不在 march 内）。深度来源仍是探针几何，场景包/
  Extract 几何喂同一 binding 是下一节，不冒充已接
  场景。
- **遮挡**：无 shadow atlas（shadow 因子恒 1），
  光柱为锥形 inscatter；atlas 单 tap + 螺旋偏移
  未落（残余）。局部灯未拆包围 quad，主 pass
  全灯步进（灯上限 8，超限 loud 拒绝）。
- **反射射线步进**：探针帧无反射面，未实现；
  §4 公式与 blocked 登记不变。

探针证据（SwiftShader CPU ICD 可逆指向，非真 GPU、
不报帧率；无 ICD loud BLOCKED exit 3）：双 σ 帧
（0.025 / 0.075，h=8）readback 对解析闭式逐通道
平均误差 ≤0.46 字节（门 2.5）；光柱区 R 增益
+13.1 / +23.8 字节（门 6）；深度截断负向探针：
遮挡盒内部对截断闭式（9.8m）误差
(0.11,0.22,0.27) 字节（门 2.5）、与墙距闭式
（18m）的 B 通道分离 +9.9 字节（门 6，深度被
忽略/雾穿透前景即落墙距形失败）、剪影对比
+24.1 字节。fog 自测 79 检查（SPIR-V 词数钉、
采样指令钉、解析字面量缺席钉、平帧/换 σ 负向
探针），hb_gpu 自测 200。GPU 帧仍不进 preview/
台账/verify，bob 仍是表面/反射验收真相；探针帧
证明步进数学、σ 映射、深度截断与分离合成在
GPU 上成立。

## 11. 反射段步进实现状态（2026-12-31 线6）

§4「反射光线也步进」第一小节落地：契约 + Rattle CPU
参考 `crates/hb_volumetric_fog/src/reflection.rt`
（与主射线同一求积器沿反射射线再跑一段）+ GLSL/WGSL
双 shader 登记 `shaders/volumetric_fog_reflection.*`
（未编译未运行、无 pipeline 消费，probe.ml token
parity；§10 GPU 探针帧仍无反射面，登记不变）。

契约：起点为反射点（调用方沿法线偏移 0.001m 登记值，
自交回避/反射体移出遮挡表归调用方）；方向为单位反射
方向（非单位大声拒绝，HG 相位以反射方向为视线方向）；
段长 d2 为起点到反射命中面距离，超 max_distance
截断并报告（截断外雾不宣称），环境反射 d2 恰等于
max_distance；合成 `L_refl_fogged = L_ins_refl(d2) +
T(d2)·L_hit`、`L_pixel = L_ins(d1) + T(d1)·[surface +
weight·L_refl_fogged]`（surface 不含反射防双计）。

探针（§8.7，`ocaml crates/hb_volumetric_fog/probe.ml`，
自测 65 项）：镜面映雾（σ0.06、d1=5、d2=15、黑墙）
像素 0.349403 = 解析式 over d1+d2，无雾 0、仅主段
0.129591，T 连乘对拍；截断负向 d2=100/1000 同果、
effective=30、fogged 0.417351 = 解析式 over 30 且
低于未截断渐近。glossy 路径长仍 blocked：CPU 契约
大声拒绝、shader fail-close 哨兵 (0,0,0,−1)，有效
程长近似不实现成真步进，待 bob 路径长度/AOV 面。
CPU/GPU 参考帧不进 preview/台账，bob 仍表面/反射
唯一验收真相。

## 12. per-light quad + shadow atlas 实现状态（2026-12-31 线5）

§5 局部灯 pass 与 §3 遮挡契约落地为契约 + Rattle CPU
参考 + GLSL/WGSL 双 shader 登记（只学 PlayCanvas 方法、
不抄代码，PLAYCANVAS_FOG_ANALYSIS §3.4/3.5）：

- `crates/hb_volumetric_fog/src/local_light.rt`：每盏
  omni/spot 一个屏幕包围 quad（包围球投影、切线界、
  成本随 quad 面积）、射线先与包围球求交再 spot 锥面
  二次方程 + 轴向 slab 裁区间（每步落在被照体积内）、
  单独 march **只加 inscatter 不动 T**（结果类型无
  transmittance 字段、加色混合 alpha 不变自测钉死）、
  相机→样本衰减用高度雾光学深度闭式积分的解析
  transmittance（均匀/bob base=0/PlayCanvas base>0
  三形对数值积分 1e-4 内）、localSteps 2..=64 默认 12
  （shafts 形 32）、逐灯 volumetricScattering、linear/
  inverse-square 两种 falloff。主+局部拆分与主 pass
  全灯 march 对拍 2% 内（解析 T 加权与递推 march
  同式证据）。
- `crates/hb_volumetric_fog/src/shadow_atlas.rt`：
  shadow atlas 单 tap 契约——每步恰一 tap、tap 位置按
  步序在半径 1 texel 螺旋上偏移（黄金角 2.39996
  rad/步，平均阴影 texel 沿光束挤压条纹）、偏移钳在
  本灯 slot 内不串邻 slot、无 normal offset（雾无
  法线）、bias + shadowIntensity 折叠；slot 三形：
  方向光级联（view depth 选级联、splits 全表先校验）、
  spot 透视投影、omni 立方体面（面序/uv 契约钉死）+
  归一化距离深度。CPU 参考最近 texel 单 tap，shader
  比较采样器同偏移/同钳制（硬件 PCF 软化差异登记）。
- shader 登记：`shaders/volumetric_fog_local.{frag.glsl,
  wgsl}`（bounding quad draw、additive ONE/ONE、alpha
  写 0、atlas slot 变换 + 螺旋单 tap、解析 T、锥裁
  区间），hb_gpu `fog_shaders.rt` registry 6→8 条、
  `fog_selftest.rt` 黄金角/atlas slot 变异负向探针；
  registry 独立根实跑 8/8（fog_main 全根编译被他线
  fog_scene 在途脏改挡住，登记不冒充全绿）。

探针：`ocaml crates/hb_volumetric_fog/probe.ml` 自测
118 项全过（含本节 local/atlas 检查：球/锥区间端点、
quad 保守包含球影、解析 τ 对数值积分、螺旋单位半径
且逐 step 不同、checkerboard atlas 32 步螺旋平均、
slot 隔离、blocked atlas 精确杀 inscatter、clear
atlas = 无阴影 march、加色不动 T/depth、越界全 loud）。

残余 blocked（如实登记）：**GPU 真跑未落**——本机无
glslang/WGSL 编译器（实测无），local shader 未编译；
手写 SPIR-V 形需 atlas 纹理 + 比较采样 descriptor +
additive pipeline + bounding quad draw，且 hb_gpu 集成
文件（lib/probe_main/fog_scene/fog_spirv）他线在途
脏改、本线不碰。验收形定版：SwiftShader
`hb_gpu_probe --fog-local` 合成场景（半 slot 遮挡的
spot + 包围 quad），readback 断言 quad 内亮半 > 遮挡
半、quad 外 = 主 pass 原值、alpha/T 通道不变、无 ICD
loud BLOCKED exit 3；帧不进 preview/台账。omni cube
atlas 的 shader 形与 atlas 生产者（阴影渲染 pass）
同属此残余，CPU 契约已钉。bob 仍表面/反射唯一验收
真相，GPU/CPU 雾帧不进相似度台账。

**GPU 真跑已落（2026-12-31 线2，fast 不光追口径）**：
上段「GPU 真跑未落」残余由本段 supersede。手写 SPIR-V
（`fog_local_spirv.rt`，vertex 143 词 + fragment 12132
词，24 步展开）+ `fog_local_scene/pipeline/frame.rt`：
每灯一个包围 quad draw（切线射线精确界、非全屏）单独
march，只加 inscatter（ONE/ONE additive + RGB 写掩码，
alpha/T 物理不可写），shadow atlas D32 比较采样每步
恰一 tap（OpImageSampleDrefImplicitLod ×24 自测钉死）、
黄金角 2.39996 螺旋半径 1 texel、钳 slot 内、无 normal
offset。SwiftShader `hb_gpu_probe --fog-local` 854×480
→427×240 半分辨率 readback exit 0：关灯增益 0.0000、
单灯 L1 R +0.0886（L2 区 B +0.0000）、双灯 L2 B
+0.1164 且 L1 区不变 +0.0886、atlas 半 slot 遮挡后
L1 区增益 0.0000 而亮半区 +0.0624/0.0635、max|T−T0|
0.0001、quad 外偏差 0.0000；无 ICD loud BLOCKED
exit 3。hb_gpu 自测 240（本线 +40，含 quad 保守包含、
uniform/atlas 布局、螺旋钳 slot、合成四场景正负探针）。
探针形简化如实登记（不冒充全契约）：均匀密度（高度
衰减 0、解析 T=exp(−σs)）、球区间裁剪+逐样本锥（无锥
二次区间裁剪）、固定 24 步展开（localSteps 可变仍 CPU
参考形）、无深度纹理（主 march 已深度真绑、此处远端
max_distance）、atlas 生产者为 CPU 上传 D32（阴影渲染
pass 未落）、仅 spot slot（omni cube 仍 CPU 契约）、
nearest 比较采样（硬件 PCF 线性形未跑）。确定性步进/
屏幕空间 raymarch 近似、不用真实光线追踪换画质
（用户 2026-12-31 fast 口径）；bob 仍表面/反射唯一
验收真相，GPU 帧不进 preview/台账。

## 13. scene 包几何深度接 march（2026-12-31 线1）

§10 探针几何的下一节落地：深度来源换成 scene 包真
几何。入口 `hb_gpu_probe --scene-package scene.json
--fog`（包由 producer CLI `--gpu-scene-out` 出口，
gpu-scene/2）。链：包 draw MRT（out0 L_surf 包
fragment 原样着色、out1 R32F 线性 forward 深度
`dot(world-camera, forward)`，push 块扩
material/camera/forward 48B，mask discard 不写深度）
→ march binding1 采样该深度截断（32 步确定性步进、
HG、无 Monte Carlo/真光追，fast 目标口径）→ 独立
composite `L_surf·T+L_ins`。几何/march/composite
同在雾分辨率（scale 0.5），同分辨率 composite
残余不变。

口径：包世界 Y-up、march 高度密度读 point.z
（Z-up），故 march 在 Extract Z-up 帧运行（相机基/
灯位/灯向经 (x,-z,y) 旋转，高度=包 Y 精确，屏幕
射线与 forward 深度旋转不变）。包灯 lowering：
sun→directional、point→point、spot→spot（v2 锥
inner=angle·(1-blend)，blend 未述/0 时 inner=
angle·0.999 登记）、area→point（march 无 area
kind，size/facing 丢弃登记近似）；>8 灯 loud
拒绝不截断。校准与包 fragment 共用 SUN_ATTEN
（998·3.19e-4，march 相位含 1/4π 落 POINT_ATTEN
尺度）；几何 pass 场景 uniform 副本清解析雾
stated 标志（雾只由 march 施加一次），exposure
由 march 源携带 exp2(e)。无 σ/ortho 相机 loud
拒绝，不发明雾。

证据（SwiftShader，volumetric_fog producer 包
σ0.08、3 灯、1 draw hall）：427×240 exit 0，
双 σ（场景 σ0.08 + ×3 探针 0.24，lights-off
闭式对回读深度纹理逐像素）误差
(0.25,0.25,0.25)/(0.25,0.25,0.25) 字节（门
2.5）；前景 102227px 深度均值 7.12m、sky
253px；遮挡截断探针 67083px 分离 46.2 字节
vs 预测 46.4（雾穿透包前景即落未截断形失败）；
lights-on vs off delta 108.74 字节。无 ICD
BLOCKED exit 3；无 σ 包 exit 1 loud。探针帧
--fog 回归 exit 0（双 σ 误差 ≤0.46、分离
B +9.9 不变）。

残余：无 shadow atlas（sun/spot inscatter 无遮挡，
本例 lights delta 大、帧均值 192 vs 无雾包帧
107，洗白含无 tonemap 呈现校准，未冒充
PlayCanvas 画质达标）；同分辨率 composite 无
双边上采样/history；area→point 近似；bloom
未消费；blend 真混合未落（包 draw 既有残余）；
真 GPU 帧率未验（SwiftShader CPU 证据）。
bob traced 仍唯一验收真相，GPU/fast 帧不进
preview/台账/verify。

## 14. 反射段步进 GPU 落地（2026-12-31 线7）

§11 契约的 GPU 小节落地：反射段与主射线同一确定性
步进积分器沿反射射线再跑一段，**不用真实光线追踪**
（用户 2026-12-31 fast 口径：尽量不要光追、画质接近
PlayCanvas、确定性步进/屏幕空间 raymarch 近似优先、
速度与画面干净）。手写 SPIR-V
`crates/hb_gpu/src/fog_reflection_spirv.rt`（1675 词，
OCaml 汇编器生成、词表进仓，公式逐式对登记 GLSL
`volumetric_fog_reflection.frag.glsl`：HG 相位以反射
方向为视线方向、高度密度、dir/point/spot 锥+平方反
比、IGN jitter 标志、early exit T<0.01、截断
max_distance、d2=0/σ=0 恒等、glossy/契约违规
fail-close 哨兵 vec4(0,0,0,−1)）。pipeline 消费：
`hb_gpu_probe --fog-reflection` 全屏 pass（雾分辨率
scale 0.5），descriptor set0/binding0=720B FogParams、
binding2=48B ReflectionSegment（binding1 方向阴影未
绑、shadow 因子 1，与主 march 同残余；编号保持登记
契约），输出 vec4(L_refl_fogged, T) RGBA8 回读。
契约/pack/解析式/CPU 镜像/探针案例在
`fog_reflection.rt`，自测 `fog_reflection_selftest.rt`
31 项（pack 偏移、glossy/非单位/负 d2/环境 d2 不符
loud 拒绝、CPU 镜像对解析式 telescoping、截断分离、
verify 负向探针、SPIR-V 词数钉）；registry 补
reflection 双 shader 8→10 条（fog 自测 82）。

探针证据（SwiftShader CPU ICD 可逆指向，非真 GPU、
不报帧率；无 ICD loud BLOCKED exit 3）：427×240
9 案例逐案例回读对解析式/CPU 镜像，平均误差
≤0.50 字节（门 2.5）——镜面映雾 σ0.06/d2=15
ambient+方向光 HG 闭式 mean (43,43,48,104)
err ≤0.49；无雾 σ=0 与 d2=0 恒等 mean
(26,20,15,255)=hit 原样、inscatter 零；截断
d2=1000 只 march max_distance=30，mean
(51,52,62,42) 对截断闭式 err ≤0.25（未截断渐近
分离 B 约 9 字节、alpha 约 42 字节，步过上限即
失败）；环境反射 d2=max_distance err ≤0.40；
point/spot+高度衰减对 CPU 镜像 err ≤0.45；glossy
与非单位方向哨兵回读全零（RGBA8 下 alpha −1 钳
0，全零形为门；有效案例 T 远离 0 不别名）。
结构化 CFG 教训登记：OpLoopMerge 必须紧邻其
branch，条件计算放其后使 SwiftShader 静默跳过
march loop（输出恒等形，被镜面探针抓出）。

残余 blocked（如实登记）：**glossy 路径长仍
blocked**——bob 无 per-bounce 路径长度/AOV 面，
CPU pack 大声拒绝为主门、shader 哨兵为纵深防御，
有效程长近似不实现成真步进；逐像素反射段
（反射面 depth/normal G-buffer 喂
origin/direction/d2）与双段合成
L_pixel=L_ins(d1)+T(d1)·[surface+weight·
L_refl_fogged] 未落（本节段均匀全屏探针，证积分器
在 GPU 成立）；binding1 阴影/atlas 未绑；回读
RGBA8，生产 RGBA16F 反射缓冲（哨兵 −1 原样保留）
未落；GLSL/WGSL 源本身仍未编译（无
glslang/WGSL 工具链），真跑的是手写 SPIR-V 等价
形。bob traced 仍表面/反射唯一验收真相，
GPU/fast 帧不进 preview/台账/verify。

## 15. shadow atlas 喂主 march（2026-12-31 线1）

§12 per-light quad 的 atlas 契约接进主 march 真跑：
march uniform 保持 720B 前缀字节兼容（reflection
pack 不变），尾部追加 shadow appendix 至 1376B——
atlas_params（宽/高/bias）+ 8 灯 ×{view_proj mat4,
slot vec4}（stride 80B），每灯 misc 改
[cos_inner, shadow_enable, shadow_intensity, 0]。
descriptor set0/binding2 真绑 D32 atlas + 比较
sampler（nearest、LESS_OR_EQUAL、clamp-to-edge，
layout depth-stencil-read-only）；手写 SPIR-V 主
march 2208 词，每灯每步恰一
OpImageSampleDrefImplicitLod tap：per-light
view-proj 投影、golden-angle 2.39996 rad/step
半径 1 texel 螺旋偏移、slot 变换后 clamp 内缩
半 texel（tap texel 不落邻 slot）、frustum 外
（uv/proj.z 出 [0,1] 或 clip.w≤0）与 disabled
精确 lit 1.0、intensity 折叠
1−i+i·lit；dir/point/spot 全可 shadow，ambient
不 shadow。契约/pack 校验（slot 逃逸、enabled
指向不存在灯、bias/intensity 越界 loud 拒绝）在
fog_pass.rt，探针 atlas/VP/texels + CPU 单 tap
mirror 在 fog_shadow.rt（纯探针 21）。descriptor
helper 扩 3 binding，immutable sampler 只套
binding≤1（binding2 比较 sampler 走 write，
不被深度 nearest 覆盖）。GLSL/WGSL march 源同步
同契约（shadow_atlas_tap），registry token 钉
GOLDEN_ANGLE/2.39996/atlas_params/shadow_lights；
源未编译（无 glslang/WGSL 工具链），真跑手写
SPIR-V。

探针证据（SwiftShader CPU ICD 可逆指向，非真
GPU、不报帧率）：--fog 三帧——σ0.025/0.075
clear atlas 沿用双 σ 闭式/shaft/截断判据（误差
≤0.46、shaft gain +13.1/+23.8、截断分离
B +9.9，与接 atlas 前逐字不变），第三帧同
uniform 只换 occluded atlas descriptor（256×128
D32，左半 slot0 前 11 列 depth 0.2、余 clear
1.0，正交 probe VP 切 world x<−4.97）：shaft
gain +3.2 vs clear +23.8（门 ≤35%），左子区
+0.0 vs +34.2（遮断），右子区 lit +8.7 vs
+12.9（slot clamp 无 bleed），wall/control
delta 0.00（ambient 不动）；CPU mirror 预估
gain 3.0、左 66→32、右 45→40 吻合。包帧
--scene-package volumetric_fog --fog 回归 exit 0
数字不变（绑 clear atlas、包灯全 disabled）；
--fog-local/--fog-reflection 回归 exit 0；
无 ICD BLOCKED exit 3。hb_gpu selftest 353
（本节 +21）、fog 自测 95（appendix pack 钉、
Dref/golden/binding2 词钉、painted 遮断负向
探针）。

残余 blocked（如实登记）：atlas producer 仍
CPU 上传 texels，无 shadow render pass——包
occluder 不 shadow 包雾，包 inscatter 仍
unoccluded 洗白（§13 残余不变）；omni
cube-face slot 与 cascade 选择仍 §12 CPU 契约，
未在 GPU 主 march 真跑（真跑形为 spot/正交
slot 投影）；nearest 比较单 tap 无硬件 PCF；
前缀 shadow_view_proj 保留字节兼容、shader
不再用（legacy）；同分辨率 composite 无双边
上采样/history、area→point、bloom 未消费等
旧残余不变；真 GPU 帧率未验。bob traced 仍
唯一验收真相，GPU/fast 帧不进
preview/台账/verify。

## 16. 双边上采样 + TAA history（2026-12-31 线2）

§10/§13/§15 登记的「同分辨率 composite 无双边
上采样/history」残余本节真跑落地：半分辨率雾
缓冲（427×240）深度感知双边上采样到全分辨率
（854×480）+ IGN jitter 黄金比时域累积。手写
SPIR-V composite 922 词（fog_upsample_spirv.rt，
公式逐条对注册 GLSL volumetric_fog_composite：
binding0 uniform alpha_sigma_fogsize、1 scene、
2 fog_half、3 depth_full、4 depth_half、
5 fog_history，2×2 tap 权重=双线性×
exp(−|depth_tap−depth_full|/depth_sigma)，全 tap
深度拒绝走最近 texel（branchless select），
fog=history·(1−α)+upsampled·α 写 MRT out1、
colour=scene·T+L_ins 写 out0）；history 双图
ping-pong（out1 final layout shader-read-only，
下帧 binding5 采样），fog_half 逐帧重上传。
CPU 参考 + 探针判据 fog_upsample.rt（与
hb_volumetric_fog upsample.rt 同公式；RGBA8
量化逐帧建模进 mirror，history 生产形
RGBA16F 仍残余），6-binding descriptor/MRT
render pass/upload 在 fog_upsample_pipeline.rt
（fog_depth descriptor 上限 2 binding，本 pass
自有 builder），编排 fog_upsample_frame.rt，
入口 `--fog-upsample`。探针场景合成登记：竖直
深度阶跃（近 2m 遮挡 | 远 30m 墙，edge 对齐
条纹 trough 32k+24 使 signed 渗漏指标只量跨
深度串雾、不量条纹斜率，曲率地板 ~0.002 登记
进门限），解析真值 T=exp(−σd) σ=0.06、
L_ins 条纹周期 32px；半分辨率输入逐帧 =
texel 中心真值 × IGN dither（frame×0.61803399
黄金比轮换，L×(0.75+0.5·ign)、T×(0.92+0.16·ign)
均值 1）——量的是 jitter dither 被 TAA 平均、
双边 tap 不串边，不是 march 本体（march 已
§10 真绑）。教训登记：image type 须带 format
（Rgba8/R32f，Unknown 在 SwiftShader segfault）、
OpImageSampleImplicitLod 是 opcode 87（98 静默
采样零）。

探针证据（SwiftShader CPU ICD 可逆指向，非真
GPU、不报帧率）：--fog-upsample 854×480 四案例
exit 0——bilinear-single 条纹 RMSE 0.03201、
signed 渗漏 +0.01147；bilateral-single RMSE
0.03201、渗漏 −0.00154；bilinear-taa16（α 首帧
1 后 0.2×15）RMSE 0.01065、渗漏 +0.01106；
bilateral-taa16 RMSE 0.01065（单帧 0.33×，门
<0.55× 且 <0.02）、渗漏 −0.00203（双线性
0.18×，门 |渗漏|<0.003 且 <0.3×）。四案例
回读 vs CPU mirror mean err ≤0.231B、max ≤2B
（门 mean≤1、max≤4）。无 ICD BLOCKED exit 3；
小尺寸 loud 拒绝；--fog/--fog-local 回归
exit 0 数字不变。hb_gpu selftest 本节
fog_upsample 自测 34（IGN/黄金轮换、量化、
uniform 布局、CPU 四案例同门、α=1 history
恒等、负向门、SPIR-V 词数钉）。

残余 blocked（如实登记）：半分辨率雾生产者
CPU 上传探针 texel 一项已由 §18 真接链
supersede（本节探针保留为 composite 数学单元
探针）；history RGBA8
探针形，生产 RGBA16F 未落；相机运动
reprojection/历史失效（cut/disocclusion）未做，
α 固定 EMA；depth_sigma 固定 1m，未按深度
相对量调；GLSL/WGSL composite 源未编译（无
glslang/WGSL 工具链），真跑手写 SPIR-V；真
GPU 帧率未验。bob traced 仍唯一验收真相，
GPU/fast 帧不进 preview/台账/verify。

## 17. shadow atlas producer render pass（2026-12-31 线2）

§15 登记的「atlas producer 仍 CPU 上传 texels」残余
本节落地：GPU depth render pass
（`crates/hb_gpu/src/fog_shadow_producer.rt`）把场景
几何从灯 view-proj 渲染进 per-light atlas slot，
喂主 march binding2，替代主 march 路径的 CPU texel
上传。PlayCanvas 形：depth-only pass（无 colour
附件、空 fragment 手写 SPIR-V 32 词、vertex 复用
geometry depth vertex shader + 96B 灯 VP uniform）、
viewport+scissor=slot 矩形、D32 LESS test+write、
clear 1.0、final layout depth-stencil-read-only
（march 比较 sampler 布局）；draw list 为非索引
vertex range（pos+colour，stride 调用方定）。无
光线追踪、单 nearest tap 契约不变（fast 口径）。
GLSL/WGSL twin `volumetric_fog_shadow_depth.*`
登记 registry（12 条），源未编译、真跑 SPIR-V。

探针帧（--fog）：clear atlas=producer clear-only；
occluded atlas=producer 渲染场景几何进 slot0——
probe vertices 的 occluder box range（wall quad
cast=false 排除）+ cast-only caster quad
（y=8、proj.z=0.46、x[-6,-4.96875] 恰前 11 列、
z 全高，fog_shadow.rt；不进相机几何 pass，
castShadow 无可见面形）。包帧
（--scene-package --fog）：producer-clear atlas
替代 CPU clear 上传，包灯仍 shadow-disabled。

探针证据（SwiftShader CPU ICD 可逆指向，非真
GPU、不报帧率）：--fog 427×240 exit 0，数字与
CPU 上传基线逐项相同——双 σ 误差 ≤0.46、shaft
gain +13.1/+23.8、截断分离 B +9.9；producer
occluded gain +3.2 vs clear +23.8、左 +0.0 vs
+34.2、右 lit +8.7 vs +12.9、wall/control delta
0.00（光栅化 atlas 与 CPU texel 形 visibility
等价）。包帧 exit 0 数字不变（σ 误差 0.25、
截断分离 46.2、lights delta 108.74）；
--fog-local 回归 exit 0；无 ICD BLOCKED exit 3。
hb_gpu selftest 本节 fog_shadow +8（caster 列
边界/深度、producer 深度 visibility、uniform
pack 钉）；全量 selftest 当时被他线 SSR 自测红
挡（非本线），临时 skip 后 407 ok、已精确还原。

残余 blocked（如实登记）：包灯 per-light VP 未
从包灯派生——包 occluder 仍不 shadow 包雾、
包 inscatter unoccluded（§13 洗白残余不变）；
多灯 atlas 需逐灯 producer render 编排未落
（探针单灯、包帧 clear-only）；indexed 包几何
caster draw 未接（draw list 非索引 range）；
omni cube-face/cascade 仍 CPU 契约；nearest
单 tap 无硬件 PCF、raster slope bias 未做
（march tap 常量 bias）；真 GPU 帧率未验。
bob traced 仍唯一验收真相，GPU/fast 帧不进
preview/台账/verify。

## 18. march → 双边上采样 + TAA 真接链（2026-12-31 线1）

§16 残余「半分辨率雾生产者仍 CPU 上传探针 texel，
未与 fog_frame march 输出真接」本节 supersede：
`hb_gpu_probe --fog-chain` 一条链真跑——几何
full-res（scene L_surf + depth_full）+ 几何
half-res（depth_half）→ march half-res（427×240，
depth_half 截断、shadow atlas binding2 单 tap 螺旋、
IGN jitter 黄金比逐帧轮换、32 步确定性步进，无真
光追）输出 RGBA16F (L_ins, T) **直绑**双边
composite 的 fog_half（binding2，scene/depth_full/
depth_half/history 六 binding 注册形）→ 双边 2×2
深度感知 tap + EMA history 双图 ping-pong MRT →
full-res（854×480）colour。链内**零 CPU 上传
fog/scene/depth/history texel**（history 由 GPU
clear 初始化，clear_upsample_history）；CPU 上传只剩
uniform、探针顶点与 shadow atlas texel（producer
残余 §17 独立登记）。契约/判据 fog_chain.rt，编排
fog_chain_frame.rt，device bring-up 抽共享
fog_device.rt（旧探针帧保留私有副本，迁移残余）。
`--fog-upsample` 保留为 composite 数学单元探针
（合成 dither 输入量渗漏/RMSE），不再是生产者形；
`--fog` 保留为 march 单元探针（同分辨率 composite）。

判据（full-res 回读，fog_chain::verify_chain_pixels）：
双 σ 闭式、shaft、遮挡截断、shadow atlas 沿用
fog_scene 门；新增剪影边缘带（occluder 左缘内
1–3px 带对截断闭式， plain bilinear 会把远雾渗进
该带）与 TAA transition 门（occluded seed α=1 →
clear 帧 α=0.2 lag 须近 occluded gain、15 帧后
recovered 须近 clear gain；history 被忽略/stuck
双负向自测钉死）。三案例各 16 帧（seed α=1 +
15×EMA α=0.2），jitter 真开、EMA 平均真 march
dither。

探针证据（SwiftShader CPU ICD 可逆指向，非真
GPU、不报帧率；无 ICD loud BLOCKED exit 3）：
--fog-chain 854×480 exit 0——σ0.025 误差
(0.30,0.49,0.40)、σ0.075 (0.32,0.47,0.26) 字节
（门 2.5）；shaft gain +11.6/+21.1；遮挡截断误差
≤0.40、分离 B +10.0；边缘带误差 (0.26,0.37,0.25)、
分离 B +9.8（双边 tap 不串边）；shadow occ gain
+4.2 vs clear +21.1、左 +0.0 vs +22.1、右 lit
+11.6 vs +18.3、wall delta 0.34；TAA lag gain
+7.7（EMA 预测 occ+0.2·span=7.6）、recovered
+20.5（预测 20.5），history 真消费且真收敛。
RGBA16F march 缓冲直绑声明 Rgba8 的 composite
采样形在 SwiftShader 解码正确（闭式误差为证）；
真 GPU 上 SPIR-V image format 与 view format
一致性未验，登记。--fog/--fog-upsample 回归
exit 0 数字不变；小尺寸 loud 拒绝、模式互斥
exit 2。hb_gpu selftest 399（chain 纯探针 +12，
隔离 HEAD 构建验；共享树他线在途自测红非本线）。

残余 blocked（如实登记）：scene 包帧
（fog_package_frame）仍同分辨率 composite，未接
本链（包几何 full/half 双深度 + 包灯 march 喂
bilateral+TAA 是下一节）；history RGBA8（生产
RGBA16F 未落，§16 残余不变）；相机运动
reprojection/历史失效未做，α 固定 EMA、seed
α=1 即 cut 形；depth_sigma 固定 1m；局部灯
per-light quad（§12）未并入本链 march（主 march
全灯步进）；GLSL/WGSL 源未编译，真跑手写
SPIR-V；真 GPU 帧率未验（SwiftShader 48 帧
march+composite 约 58s 墙钟，CPU ICD 数不冒充
帧率）。bob traced 仍唯一验收真相，GPU/fast
帧不进 preview/台账/verify。

## 19. 包帧半分辨率双边上采样 + TAA 接链（2026-12-31 线6）

§18 残余「scene 包帧仍同分辨率 composite，未接本链」
本节 supersede，FAST_FOG_FIX §5/§6 第 4 步落地：
`--scene-package <pkg> --fog` 在半分辨率验证四案例
（σ=0 / 双 σ lights-off / lights-on，判据不变）之后
接上采样阶段——包几何全分辨率重绘（线性 HDR
L_surf + depth_full，HDR 几何 render pass）+ 半分辨率
depth_half 截断 march（包灯 + shadow atlas binding2，
IGN jitter 开、黄金比逐帧轮换）输出 RGBA16F
(L_ins, T) 直绑双边 composite 的 fog_half（六 binding
注册形，scene/depth_full/depth_half/history）→ 深度
感知双边 2×2 tap + EMA history 双图 ping-pong
（colour 与 history 均 RGBA16F，§5.1 history 格式
目标同节落地）→ 全分辨率线性 HDR colour；捕获帧经
HDR composite-present 呈现（曝光恰一次 → ACES →
sRGB，喂双边 colour 为 scene + GPU clear 常量雾
(0,0,0,T=1)，L=colour·1+0 形不变）。返回帧为呈现后
全分辨率（验收尺寸 854×480，march 427×240 scale
0.5）。链内零 CPU 上传 fog/scene/depth/history
texel（history 与常量雾 GPU clear）。契约/判据
fog_package_upsample.rt，编排
fog_package_upsample_frame.rt；双边 render pass 格式
参数化在 fog_upsample_pipeline.rt（探针 RGBA8 形
不变）。两案例各 16 帧（seed α=1 + 15×EMA α=0.2）：
scene lights-on（捕获 seed/frame14/final）与
lights-off seed → lights-on transition（捕获
seed/lag/recovered，history 真消费证明，fog_chain
形）。判据（呈现字节域，与半分辨率 scene 帧同尺）：
收敛 frame14→15 均值差 <1 字节、seed→final 差大于
收敛步（history 不粘 seed）、全帧均值对同场景半分辨
率 scene 帧差 ≤3 字节（§5.2.5 均值形；scale 1.0
同跑对照帧未做，登记残余）、transition lag 近 off
（≤off+0.45·span）且 recovered 近 on
（≥off+0.8·span）。

探针证据（SwiftShader CPU ICD 可逆指向，非真 GPU、
不报帧率；无 ICD BLOCKED exit 3）：volumetric_fog 包
854×480 exit 0——半分辨率验证 err low
(0.24,0.21,0.15) high (0.28,0.24,0.13) 字节、截断
分离 173.7 vs 预测 174.1、lights delta 8.40；
上采样全帧均值 82.39 vs 半分辨率 scene 均值
82.44（差 0.05，门 3）、seed→final 差 0.095、
frame14→15 差 0.021（门 <1）、transition off
74.05 / lag 75.53 / recovered 82.11 / on 82.39
（span 8.34，lag 在 off+0.18·span 近 EMA 预测、
recovered 在 off+0.97·span）。fast_fog_metrics
全帧：mean 83.41、peak_valley 25.129、peaks 2
（呈现均值水平由 HDR 线曝光校准定版，本节只验
上采样不改水平）。256×144 小尺寸同链 exit 0
（均值差 0.17、收敛差 0.044、transition 同形，
校准前量测）；--fog-upsample 回归 exit 0 数字不变
（leak −0.00203、RMSE 0.01065）。hb_gpu
selftest 558（本节 +12：α 排程、jitter uniform 钉、
painted verify + stuck/ignored-history/均值漂移/
未收敛负向探针）。

残余 blocked（如实登记）：scale 1.0 同跑对照帧
（§5.2.5 谷深比差 ≤0.05 一半未验，均值一半以半分辨
率同 march 帧为尺）；相机运动 reprojection/历史失效
未做，α 固定 EMA、seed α=1 即 cut 形（§16 残余
不变）；depth_sigma 固定 1m，相对量形未落；局部灯
per-light quad（§12）未并入包链 march（主 march
全灯步进）；双边 SPIR-V 声明 Rgba8 采样形绑
RGBA16F view（scene_full/history/fog_half），
SwiftShader 解码正确（上数为证），真 GPU format
一致性未验；GLSL/WGSL 源未编译，真跑手写 SPIR-V；
真 GPU 帧率未验（SwiftShader 两案例 32 帧
march+composite+present 墙钟约 2 分钟含他线构建
争用，CPU ICD 数不冒充帧率）。bob traced 仍唯一
验收真相，GPU/fast 帧不进 preview/台账/verify。

## 20. point/area omni cube slot shadow（2026-12-31 线5）

形态：cube slot（dual paraboloid 否决：非线性投影
骑不了 producer 的 plain VP vertex 形、边缘深度
畸变）。point/area 六面 90° 透视 slot，面序 march
Z-up +X,-X,+Y,-Y,+Z,-Z，tap 按 point-light_pos 主轴
选面（tie x→y→z，fog_pass cube_face 为 CPU 形，
GLSL/WGSL/SPIR-V 三处同形；SPIR-V 手写 tap 插入
选面计算 160 词，2368 词）。appendix 预算 8 条目：
sun/spot 单 slot 先分配，cube 占连续 6 条目按包序
填（volumetric_fog sun+spot+point=8 恰满，2048×1024
atlas 网格按纵横比取方槽 4×2，面 512×512 达
FAST_FOG_FIX §2.1 下限）；填不下的 cube 命名降级
OmniCubeSlotBudget、仍无影 inscatter，不静默缩
slot。head/slot 分离：atlas.lights 为 per-light
head（misc.w=slot_base+cube?16:0），atlas.slots 为
appendix 条目，validate 查分配重叠/孤儿条目/越界
loud 拒绝。producer 按 plan.slots 逐 slot 渲染
casters（cube 六面各一遍）。near 下限
max(far·1e-4,1cm)（贴灯 occluder 漏光登记），far=
最远 caster 角+far extension 影体积形（past far
读 lit，1/d² 已小登记）；窄 slot 纵向 fov 放宽保
水平 90° 覆盖。area→point 近似不变、其 shadow
按 point cube 形。

实测（SwiftShader CPU ICD 可逆指向，非真 GPU）：
hb_gpu selftest 556 过（含 cube 面几何 producer
Y-up clip==march Z-up clip 六面、预算降级、分配
负向探针、CPU mirror 选面）；--fog 探针回归数字
不变（occ gain +3.2 vs clear +23.8、左 +0.0、右
lit +8.7、wall/control delta 0.00，单 slot tap
未回退）；volumetric_fog 包 --fog exit 0，shadow
lights 3/3 slots 8（point 红灯 cube 真接）、双 σ
误差 ≤0.88 字节、presented mean 168.73。负向
A/B（同包 point 功率 5→500、sun/spot shadow 关，
只变 point shadow）：cube 开 slots 6 presented
mean 69.61 vs 关 slots 0 mean 71.78（−2.17 字节，
occluder 真杀 point inscatter；原包 point 功率 5
时差仅 0.01 字节量级、slot 网格混杂，不冒充
量测）。无 ICD BLOCKED 口径不变。

残余 blocked（如实登记）：appendix 预算 8 条目
上限（多 omni 包只有第一个 cube，其余命名降级；
扩 appendix 须重生 march uniform/SPIR-V 布局）；
per-light quad 局部 pass（§12）omni 仍 CPU 契约、
未接 cube；sun 多级联、硬件 PCF、raster slope
bias 未落；GLSL/WGSL 源未编译（无工具链），真跑
手写 SPIR-V；真 GPU 帧率未验。bob traced 仍唯一
验收真相，GPU/fast 帧不进 preview/台账/verify。

## 21. HDR ACES/sRGB present 链（2026-12-31 线2）

FAST_FOG_FIX §3 落地（tonemap 形态按本线 brief 用
ACES fitted，非 neutral，偏离登记）：Reinhard 尾巴
退役。链：scene uniform 颜色三元组（clear/bg/灯/
材质 base，包内 sRGB）CPU 侧 sRGB→linear 解码一次
（scene_consume）→ 包 fragment 线性 HDR 着色 →
无雾路径 fragment 尾 present；雾路径 MRT 写
RGBA16F 线性 L_surf（无曝光无 tonemap）、march 源
不带曝光（灯/ambient 颜色 linear）、composite-
present（hdr_present 手写 SPIR-V，push 曝光因子）
算 L=L_surf·T+L_ins 后曝光 exp2(e)·trim 恰一次 →
ACES fitted → sRGB encode → RGBA8。inscatter 与
表面同乘曝光、同进 tonemap（旧链 inscatter 在
Reinhard 后叠加未 tonemap）。探针 fog/chain 帧保
线性闭式 composite（注册探针形，门不变）。bloom
仍未消费登记。

曝光校准对 bob 均值：trim=0.087（-3.52 档，
hdr_present::EXPOSURE_TRIM_FACTOR，package fragment
尾常量同值）。实测 SwiftShader volumetric_fog 包
雾帧（854×480，fast_fog_metrics）：trim 1.0 均值
168.65、0.08→70.32、0.087→72.64 字节，bob traced
preview 均值 73.35。分布仍差（fast p50 13 vs bob
52、dark<16 0.55 vs 0.11、sat>250 0 vs 0）：表面
无 shadow 遮挡/ambient 残余，trim 只对均值不掩盖
分布。双 σ 闭式改 presented 形（surf 字节
unpresent 回 linear 再 present）：err low
(0.22,0.18,0.15)/high (0.21,0.15,0.09) 字节（门
2.5），截断分离 140.8 vs 预测 141.2，lights delta
6.80。无雾包帧 mean rgb(78,77,71)、三 mutation 全
过、逆序字节等同。hb_gpu selftest 556（hdr 纯探针
+7）。bob traced 仍唯一验收真相，fast 帧不进
preview/台账/verify。
