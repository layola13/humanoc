# Eevee 全量台账（eevee 分支，线8/8）

快照：上游 Blender main `0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a`
（2026-12-31，"Refactor: Port some compositor shaders into BSL"），
清点面 `source/blender/draw/engines/eevee/` 全部文件（只读，
2027-01-01 实测）。行数口径：文件物理行（末行无换行也计 1）。
上游许可 GPL-2.0-or-later（文件头 SPDX 实测）：按 AGENTS.md
许可红线，GPL 代码一行不抄——语义重实现，数据表/LUT 另行决策
（见 blocked #5/#6）。本台账只登记，不转写任何上游 body。

## 状态口径（不注水）

- 清点登记：**219 文件 / 115724 行**（下表逐文件）。
- 语义抄入：**0**（本线口径；他线 crate 进度各自台账，不在此代报）。
  登记 ≠ 抄入，抄入 ≠ 执行完成。未抄 0 ≠ 抄完。
- 执行面（单独计数，不与抄入混算）：本线 variant 选择真执行 +
  自有 GLSL lit fragment 发射 + 仓内 hb_pc_spirv 严格门 7/7 +
  SwiftShader vkCreateShaderModule 7/7 与 pipeline link 7/7
  （3 回归 + 4 welcome 新增，welcome lit 复用 base），
  welcome 全帧 shader 段 5 variant uniform 真绑定 + 真 draw
  854×480 五带；reflect/shadow/bloom 发射：envAtlas
  八面体真采样 + planar 反射真采样 + shadow map PCF 三通道
  进自有 lit 发射（feature 位真改变接口、严格门核 sampler
  binding/used）+ SwiftShader 通道五带真 draw + bloom
  extract 发射真 draw（见「通道」节）。本轮补 blocked 一项
  真执行：envAtlas 纹理改为场景烘焙（envbake 八面体
  128² texel ×16 子采样射线打 welcome frame 值组成的
  捕获场景）替代解析生成渐变，绑定 1 真采样（见
  「envAtlas 场景烘焙」节）；planar/shadow 纹理仍生成数据。
  本轮再补 blocked #12 一项真执行：envAtlas GGX convolve
  预滤波 mip 链（线性 HDR 烘焙值 Hammersley 重要性采样
  256/ texel，5 级 128→8、roughness=level/4 对齐
  fragment lod=roughness×4，mipmapped image 真上传
  SwiftShader 五带真采样，env lum 24.7→25.2、all
  27.9→28.1，maxLod=0 负向探针逐数回到 24.7/27.9
  证 mip>0 真被采样；见「envAtlas GGX 预滤波」节）。
  本轮再出清 #12 一项：envAtlas 改 RGBA16F HDR 存储/
  上传/采样（自有 f16 编解码，fmt 97，174592B，
  stored peak 2.961/2.490/0.923/0.470/0.389 与线性
  峰逐级对齐，RGBA8 would-clamp 483/145/0/0/0 只作
  计数参考；五带 env 25.2→26.5、all 28.1→28.6，
  env delta +7.7→+9.0，HDR 门钉 >8.0；见
  「envAtlas RGBA16F」节）。本轮再出清 #12 一项：
  split-sum BRDF LUT 真执行（brdflut 自有 GGX
  积分 64²×1024 样本、RGBA16F 绑定 4 真采样，
  env 项由 ad-hoc Schlick×(1-0.5r) 改
  F0*A+B，env delta +9.0→+8.7、all
  +11.0→+10.9，清零 LUT 负向探针 delta 0.0
  被门抓住；见「BRDF LUT」节）。本轮再出清
  #12 一项：multi-scatter compensation 真执行
  （Kulla-Conty 自有重实现，Eavg 自 LUT 行导出
  打包 B 通道，env 因子 F0*A+B+ms，白炉
  rough1 0.3164→1.0000，env/all words
  2343/3826→2551/4034，五带逐数不变如实登记
  低粗糙介电量级；见 EEVEE_SHADER_EXEC 末节）。
  同轮交付 docs/EEVEE_EXPERT_HELP.md 专家求助
  需求说明（背景/实测/难点/负结果/Q1–Q18/
  约束/验收判据，数据以仓内 docs 与 git log
  为准）。后续轮：convolve 源双线性八面体采样
  （envsample，selftest 87）；本轮 pdf
  source-mip 真执行（GGX pdf solid-angle 选源
  lod 0..7、源金字塔 128→1 三线性读源，
  src_lod_mean 0/0.678/2.025/2.633/3.000，
  envmip peak L4 0.395→0.383、五带逐数不变，
  selftest 88，HB_ENV_MAX_LOD=0 证伪臂 +
  坏 ICD exit 3；见 EEVEE_SHADER_EXEC 末节），
  专家文档快照刷新至 HEAD `4758b81`。后续轮：
  convolve 逐级采样预算（256/512/1024/2048，
  selftest 89，`34e9ef5`）；本轮 convolve 精确
  八面体 texel 立体角 Ω=4(Σ|dᵢ|)³/size² 替均值
  4π/size² 等面积近似（极点/对角比 5.196、
  全图积分 4π、源金字塔立体角加权、rough1
  lod spread 0→1.181、五带逐数不变、selftest
  90，见 EEVEE_SHADER_EXEC 末节），专家文档
  快照刷新至 HEAD `487732f`。后续轮：
  sheen/clearcoat shader sampling 真接线
  （消费线2 LUT 语义、本线 `lobelut` 自有求积
  重积分 17×9 RGBA16F binding 5、env prelude
  lobe 项 + 嵌套衰减、行绑定 lobeParams、
  selftest 95、五带逐数不变 floor 权重 0，
  见 EEVEE_SHADER_EXEC 末节）。后续轮：
  transmission LUT 真接线（`lobelut` A 通道自有
  求积单界面 IOR1.5 方向透射率、能量分配口径
  光滑 1−F_exact、eta²/厚度/多散射登记残余、
  env prelude 第三 fetch + albedo 染色项 +
  嵌套衰减、行绑定 transmissionParams 权重 0、
  selftest 96、五带逐数不变，见
  EEVEE_SHADER_EXEC 末节）。后续轮：per-lobe
  方向 envAtlas 真采样（三 lobe 不再共用基 env
  反射向采样：sheen 法线向 lod 2+2r 辐照度口径、
  coat 反射向 coat 粗糙度 lod、transmission
  折射向 refract(-v,n,1/1.5) 自身 lod；常数环境
  与旧式逐数等价、合成方向环境对拍 sheen
  1.0/trans 0.0 vs 旧共享 0.2、selftest 97、
  env/all words 3274/4753→3998/5473、五带逐数
  不变权重 0，见 EEVEE_SHADER_EXEC 末节）。
  后续轮：shadow PCF 圆盘边缘权重真接线（3×3
  均匀盒/2-texel 间距→5×5 可分离圆盘边缘权重
  `sqrt(1-(i/2.5)^2)`/1-texel 间距，半平面
  oracle mae 0.0627→0.0308、阶跃 1/3→0.248，
  支撑 3→2.5 texel 变窄登记取舍；`shadowpcf`
  自 channels 语义拆分、CPU/GLSL 同权重单源、
  selftest 98、shadow/all words 2988/5473→
  4652/7141、五带逐数不变（半影带窄、量级小
  如实），见 EEVEE_SHADER_EXEC 末节）。
  本轮：BRDF LUT sqrt 节点轴真接线（线性轴
  centre-clamp→mu/roughness=(i/63)² 节点、
  端点精确、GLSL sqrt uv、Eavg u³ 梯形权重；
  离线 8192 样本 oracle 插值 mae/max
  0.00227/0.02472→0.00137/0.00839，仓内审计
  0.00024/0.00229，selftest 99、env/all words
  3998/7141→4037/7180、五带逐数不变如实，
  见 EEVEE_SHADER_EXEC 末节）。后续轮：BRDF
  LUT VNDF 可见法线采样真接线（H 分布采样
  Gvis 掠射无界权重→VNDF 权重化简 G1(L)≤1；
  离线 524288 参考 oracle 1024 样本 mae/max
  0.00151/0.01016→0.00040/0.00138，两估计量
  524288 交叉一致 max diff 0.00015，仓内
  estimator 审计 0.00054/0.00149 门
  mae<0.001/max<0.004，selftest 100、words
  不变、五带逐数不变如实，见 EEVEE_SHADER_EXEC
  末节）。后续轮：shadow PCSS blocker search
  真接线（同 depth 图 binding 6 plain-depth
  第二 view、5×5 blocker 平均、penumbra
  scale clamp[0.5,4]；oracle partial 步数
  固定 PCF 恒 16→PCSS 8/39/43 随接收深度
  0.32/0.45/0.70，selftest 101、sampler
  shadow 1→2/all 5→6、shadow/all words
  4652/7141→8412/10920、五带逐数不变如实，
  半径 0 证伪臂 shadow 带 4226px 差，见
  EEVEE_SHADER_EXEC 末节）。后续轮：bloom
  金字塔 RGBA16F HDR 中间层真接线（5 级 +
  4 accum 目标 format 97、CPU f32 镜像级间
  不 clamp、scene/final 仍 RGBA8；core_peak
  clamp 界 1.000→真值 2.287，GPU halo
  5.08→5.11/255、core_px 10774→10952 核扩张
  如实未调参掩盖、final mean 26.25→26.17
  逐级量化上偏消除、mae 0.002→0.001B，
  selftest 101 门钉 core_peak∈[2.0,2.6]、
  恢复 clamp 负向探针当场挂，五带不变，见
  EEVEE_SHADER_EXEC 末节）。后续轮：planar
  pass 真渲染（`planarpass` 接收面 z=0.5 每
  texel 2×2 反射射线打 welcome 捕获场景
  glow 双盘/body 球代理/backdrop/world，
  替生成 softbox blob 纹理作 binding 2 上传；
  命中 glow 68865/body 14115/backdrop
  179164/world 0、mean 0.376/0.405/0.416、
  max_linear 2.996、clamp 17300 texel 计数、
  peak_uv 0.002/0.998 几何落点非旧 blob
  中心，selftest 101→105、words 不变 GLSL
  未动；五带 planar 26.7→31.4 delta
  +9.2→+13.9、all 28.5→33.2，真纹理比
  生成 blob 亮、planar/env 两估计量分歧与
  强度标定债如实登记未调参掩盖，去
  glow/body 负向探针 + 坏 ICD exit 3，见
  EEVEE_SHADER_EXEC 末节）。后续轮：planar
  RGBA16F HDR mip 链（5 级 256..16 box 下
  采样）+ roughness textureLod 与 env 同形，
  强度能量守恒重标 0.25→0.1203（clamp/
  linear mean lum 0.4810；只上 HDR 不重标
  planar delta +28.8 过冲门当场挂、未弱化
  门）；selftest 105→107、planar words
  2105→2129、all 10920→10944，五带 planar
  31.4→31.5 delta +14.0、all 33.2 delta
  +15.7 不变、bloom halo 5.11 不变，mip
  maxima 近平（glow 宽平台）如实登记，
  planar/env 估计量分歧待 bob compose 重标，
  见 EEVEE_SHADER_EXEC 末节）。后续轮：
  shadow PCSS 半影截断修复（blocker 搜索
  5×5/支撑 7.5 texel 小于光半径 12.8 texel
  窗外漏光 + scale clamp 4 封顶核支撑
  10 texel；搜索 9×9/81 taps 支撑 12.5
  texel、clamp 8 支撑 20 texel，CPU/GLSL
  单源；精确圆盘可见度 oracle MAE 深度
  0.45 逐数不变 0.0130、0.70
  0.0651→0.0286、0.90 0.1348→0.0609，
  partial 步数 8/39/43→8/39/61，selftest
  107→108、shadow/all words
  8412/10944→15856/18380 成本如实，五带
  逐数不变 welcome 深度本不截断，见
  EEVEE_SHADER_EXEC 末节）。后续轮：
  shadow PCSS 搜索支撑覆盖半影伸展 +
  7-tap 圆盘核（搜索间距 3→6 texel 同
  81 taps 支撑 12.5→24.5 texel、核 5→7
  taps 支撑 3.5 texel、物理支撑 clamp
  [1.25,30] texel 深度 1 最大半影不截断，
  CPU/GLSL 单源；oracle MAE 深度 0.45
  0.0130→0.0103、0.70 0.0286→0.0201、
  0.90 0.0609→0.0323、0.98
  0.0847→0.0346，远端漏光 uv(0.80,0.5)
  深度 0.90 factor 1→0.952，selftest
  108→109、shadow/all words
  15856/18380→18560/21092，五带逐数不变
  welcome 半影本在旧窗内；6-texel 间距
  薄 blocker/平均偏差与深度约 0.93 以远
  残余漏光登记，见 EEVEE_SHADER_EXEC
  末节）。后续轮：sheen env 质心方向 +
  lod4（旧法线向 lod 2+2r 辐照度近似出清：
  Charlie lobe 一阶矩向视线方位倾 51°（r
  0.25/mu 0.1）/26°（0.5/0.1）/9°（1/0.1），
  同一分层求积单源出 E+质心、LUT
  17×9→17×18 质心块、GLSL 质心向采样
  envAtlas lod4，CPU 同形镜像；210 例合成
  环境 oracle MAE 0.2345→0.1227，质心配旧
  lod 0.1448 拒绝，低粗糙亮盘过冲登记；
  selftest 109→110、env/all words
  4037/21092→4189/21244，五带逐数不变
  sheen 权重 0，见 EEVEE_SHADER_EXEC 末节）。
  后续轮：sheen 直接光 Charlie BRDF（selftest
  110→111，见 EEVEE_SHADER_EXEC 末节前节）。
  本轮：transmission 直接光 BTDF + eta² 辐射
  口径（背光闭包直接项恒 0、env 响应通量 E
  2.25× 过亮同源出清：单界面微面 BTDF
  h=normalize(-(1.5l+v)) 接通 emit/frame 双
  直接路径、门 NoL<0 正面光精确 0，下半球
  求积对 E/eta² 三点差 ≤0.0055，env 响应改
  E/2.25、嵌套保留通量 E；selftest 111→112、
  env/all words 4841/21888→6994/24041，五带
  逐数不变 transmission 权重 0，见
  EEVEE_SHADER_EXEC 末节前节）。
  本轮：coat 直接光 Blinn→GGX（env coat 是
  GGX F0=0.04+Smith、E 入 lobeLut G，直接 coat
  却仍 pow(ndh,mix(256,16,r)) 峰值恒 1，积分
  albedo 离线求积 r1/mu0.5 为 0.388 vs E 0.021
  过 18×、r0.25/mu0.1 为 0.0024 vs E 0.404
  欠 168×；新 crate::coatdirect 自有重实现
  f=F·D_ggx·G/(4NoLNoV)，alpha/Smith 与
  lobelut 同源共享，接通 emit/frame 双直接
  路径，L 半球求积对 coat E 三点差 ≤0.005、
  r0.1 正入射镜面峰 f=31.8 如实不做增益校准；
  selftest 112→113、welcome body words
  874/192→1423/314、frame body 1895/404→
  2969/642，通道五带逐数不变（floor coat
  权重 0），frame body 带真执行 coat 0.6/r0.1
  mean rgb 66.7/76.8/75.8→67.6/77.7/76.7，
  见 EEVEE_SHADER_EXEC 末节）。BSL body
  134/134 loud blocked 如实（语义抄入 0、
  未抄 0 ≠ 抄完）；pc 青光缺失保留登记待
  eevee 正确后回修。
  台账快照刷新：
  诊断时点 eevee HEAD `ec27e20c`（线5
  exact partial-slice froxel density，
  2027-01-02 深夜），线8
  本轮在此之上本地提交不 push；他线数字以各自
  commit 自报为准不代报、本轮未复测他线。
  语义抄入
  仍 0，未抄 0 ≠ 抄完。本线 bloom 已从
  extract 单项扩到自有 GLSL 金字塔真执行
  （extract→4×down tent→4×up-add→composite，
  10 draw，合成 welcome 向量场景、非场景 pass
  接线），bright core 校准（`92b347f`，thr
  0.35→0.28/knee 0.25→0.18/composite
  0.50→0.60/sat 1.15→1.20）后本轮过冲收敛
  标定：planar 强度对齐 env 尺度 0.5→0.25 +
  双反射能量分配（planar 占 0.65、env 残余
  0.35，不再双计求和）+ PCF 半径 1→2 texel，
  通道五带 lum 17.5/24.7/36.6/16.2/42.5 →
  17.5/24.7/26.7/16.2/27.9（planar delta
  +19.0→+9.2=1.28×env，all delta +25.0→+10.4，
  求和口径 15.1）；bloom composite 回敛
  0.60→0.52/sat 1.20→1.15（extract 不动），
  GPU halo_gain 5.81→5.08/255、core_px
  11434→10774、core_gain 54.40/255 不变
  （clamp 饱和证据，过冲买的是钳位非实测核），
  仍高于 bright 前 3.94/9742（见「通道」与
  「bloom」节）。语义抄入仍 0，未抄 0 ≠
  抄完；bloom 执行面 ≠ Eevee bloom pass 接通。
  过冲收敛口径：语义面（反射同源分配/同尺度/
  PCF 梯度/bloom 双边带）与执行面（五带 lum/
  halo/core 实测）分开登记，收敛 ≠ 与 bob
  traced 对齐（本线无场景帧对照），bob 仍唯一
  验收。
  Eevee pass 真跑仍为
  **0**：该帧是自有 shader 段的带状合成、非场景几何/pass
  执行，只落 build/，无预览、不进相似度/verify 台账；
  bob traced 仍是唯一验收真相。
- 场景接线口径（语义面 vs 执行面分开）：welcome 场景需求
  已登记为可执行需求表（9 材质 + world → 5 个 distinct
  variant key，语义映射见「场景接线」节），5/5 variant
  形状真 lowering + SwiftShader pipeline link（执行面）；
  本轮 10 行材质值 + 双 spot 光 + world 参数真绑定进
  发射并真 draw 一帧五带（执行面）。这**不等于** welcome
  已接通 Eevee：无场景几何/相机/Extract 进 Eevee pass、
  envAtlas 为 frame 值捕获场景烘焙（非 Extract 几何
  sphere-probe 烘焙）、planar 为正交接收面 pass
  真渲染（非 projective mirrored-camera pass）、
  shadow 深度仍生成圆盘数据（非 shadow
  atlas/tilemap/VSM，blocked #12）、
  backdrop cull FRONT 与 vertexColorGamma 未表示、五带
  帧不是 welcome 场景帧。未接通不报完成，welcome 验收
  仍只认 bob traced。
- 不给完成率百分比；各线独立计数，不跨线求和冒充进度。
- `eevee_lut.cc` 一文件 55554 行（LTC/sheen 等数据表），
  占总行数 48%；剔除它后 60170 行。
  行数对比一律标注含/不含 lut，不拿数据表撑工作量。

## 总量（按面拆）

| 面 | 文件 | 行 |
|---|---:|---:|
| 宿主 C++（根目录 .cc/.hh/.h） | 83 | 83697 |
| 其中 eevee_lut.cc 数据表 | 1 | 55554 |
| BSL shader（shaders/*.bsl.hh） | 134 | 31850 |
| shaders/ 构建+lint（CMakeLists.txt + bsl_shader_linting.cc） | 2 | 177 |
| **合计** | **219** | **115724** |

扩展名：`.cc` 32 文件 73742 行 / `.h` 1 文件 27 行 / `.hh` 185 文件 41916 行 / `.txt` 1 文件 39 行。
根目录 36 个模块组（同 stem 的 .cc/.hh/_shared.hh 归一组，见下）。

## BSL stage 拆分（入口属性实测）

stage 按文件内 `[[vertex]]`/`[[fragment]]`/`[[compute]]` 属性判定；
无入口属性 = lib chunk（被入口 shader include 的库面）。

| stage | 文件 | 行 |
|---|---:|---:|
| lib | 98 | 21097 |
| vertex | 9 | 1672 |
| fragment | 8 | 1334 |
| vertex+fragment | 14 | 4818 |
| compute | 5 | 2929 |

BSL `#include` 共 682 条：eevee 内部 416，外部 `gpu_*` 196、
`draw_*` 70——外部面不在本清点内，是 blocked #2 的依赖面。

## 8 线映射

crate 名为 2027-01-01 工作树实测的各线 crate（他线未提交文件
只作映射对齐，不代报其进度）。每上游文件恰归一线，无双计。

| 线 | 范围 | crate | 上游模块/域 | 文件 | 行 | 其中 BSL |
|---|---|---|---|---:|---:|---:|
| 1 | 核心/实例/同步/视图/相机 | hb_eevee_core | engine/instance/sync/view/camera/transform/defines/debug/uniform(shared) | 19 | 5486 | 4 |
| 2 | 材质/节点/BxDF | hb_eevee_material | material/world/lookdev/precompute | 41 | 7776 | 31 |
| 3 | 光照/阴影 | hb_eevee_light | light/shadow/lightcache | 32 | 9273 | 24 |
| 4 | 光探针/GI/光追 | hb_eevee_probe | lightprobe/lightprobe_planar/lightprobe_sphere/lightprobe_volume/raytrace | 34 | 11230 | 22 |
| 5 | 体积/次表面/LUT | hb_eevee_volume | volume/subsurface/lut | 14 | 58469 | 6 |
| 6 | 胶片/后期/采样/AO | hb_eevee_post | film/depth_of_field/motion_blur/velocity/cryptomatte/sampling/hizbuffer/ambient_occlusion | 41 | 11857 | 19 |
| 7 | 延迟管线/GBuffer/shader 宿主 | hb_eevee_deferred | pipeline/gbuffer/renderbuffers/shader + shaders/CMakeLists.txt + shaders/bsl_shader_linting.cc | 38 | 11633 | 28 |
| 8 | 台账 + BSL 清单登记（本线） | hb_eevee_shader | （无上游文件；own docs/EEVEE_LEDGER.md + crates/hb_eevee_shader/，登记全部 134 BSL） | 0 | 0 | 0 |

注：线5 行数含 lut 数据表 55554 行，剔除后线5 为 2915 行；
线8 无上游文件归属，登记面覆盖全部 134 BSL（不重复计数）。

## 根目录模块组（36 组）

| 模块 | 文件 | 行 | 线 |
|---|---:|---:|---:|
| eevee_ambient_occlusion | 2 | 164 | 6 |
| eevee_camera | 3 | 788 | 1 |
| eevee_cryptomatte | 2 | 222 | 6 |
| eevee_debug | 1 | 78 | 1 |
| eevee_defines | 1 | 327 | 1 |
| eevee_depth_of_field | 3 | 1143 | 6 |
| eevee_engine | 2 | 137 | 1 |
| eevee_film | 3 | 1749 | 6 |
| eevee_gbuffer | 1 | 254 | 7 |
| eevee_hizbuffer | 3 | 297 | 6 |
| eevee_instance | 2 | 1489 | 1 |
| eevee_light | 3 | 1228 | 3 |
| eevee_lightcache | 2 | 449 | 3 |
| eevee_lightprobe | 3 | 915 | 4 |
| eevee_lightprobe_planar | 2 | 325 | 4 |
| eevee_lightprobe_sphere | 2 | 613 | 4 |
| eevee_lightprobe_volume | 2 | 1785 | 4 |
| eevee_lookdev | 2 | 881 | 2 |
| eevee_lut | 2 | 55602 | 5 |
| eevee_material | 3 | 956 | 2 |
| eevee_motion_blur | 3 | 458 | 6 |
| eevee_pipeline | 2 | 2777 | 7 |
| eevee_precompute | 3 | 257 | 2 |
| eevee_raytrace | 3 | 1282 | 4 |
| eevee_renderbuffers | 3 | 329 | 7 |
| eevee_sampling | 3 | 830 | 6 |
| eevee_shader | 2 | 2243 | 7 |
| eevee_shadow | 3 | 2312 | 3 |
| eevee_subsurface | 3 | 381 | 5 |
| eevee_sync | 2 | 654 | 1 |
| eevee_transform | 1 | 117 | 1 |
| eevee_uniform | 1 | 125 | 1 |
| eevee_velocity | 3 | 725 | 6 |
| eevee_view | 2 | 695 | 1 |
| eevee_volume | 3 | 801 | 5 |
| eevee_world | 2 | 309 | 2 |

## BSL 域（按文件名前缀）

| 域 | 文件 | 行 | 线 |
|---|---:|---:|---:|
| attributes | 5 | 270 | 2 |
| bxdf | 7 | 2240 | 2 |
| camera | 1 | 325 | 1 |
| closure | 1 | 59 | 2 |
| colorspace | 1 | 99 | 2 |
| cryptomatte | 2 | 214 | 6 |
| debug | 1 | 675 | 1 |
| deferred | 4 | 1204 | 7 |
| depth_of_field | 9 | 3081 | 6 |
| fast_gi | 1 | 1138 | 4 |
| film | 1 | 1564 | 6 |
| filter | 1 | 66 | 6 |
| forward | 2 | 282 | 7 |
| gbuffer | 3 | 1315 | 7 |
| geom | 7 | 638 | 2 |
| hiz | 2 | 266 | 6 |
| light | 7 | 1860 | 3 |
| lightprobe | 9 | 2351 | 4 |
| lookdev | 2 | 227 | 2 |
| ltc | 2 | 638 | 5 |
| material | 1 | 92 | 2 |
| motion_blur | 1 | 603 | 6 |
| nodetree | 6 | 1661 | 2 |
| occupancy | 2 | 304 | 7 |
| pipeline | 1 | 44 | 7 |
| ray | 7 | 2173 | 4 |
| renderpass | 2 | 112 | 7 |
| reverse_z | 1 | 35 | 6 |
| sampling | 1 | 49 | 6 |
| shadow | 17 | 3424 | 3 |
| subsurface | 2 | 328 | 5 |
| surf | 9 | 1531 | 7 |
| surfel | 5 | 648 | 4 |
| test | 5 | 1061 | 7 |
| thickness | 1 | 87 | 2 |
| uniform | 1 | 17 | 1 |
| utility | 1 | 59 | 1 |
| velocity | 1 | 391 | 6 |
| volume | 2 | 719 | 5 |

## blocked 清单（登记，不假修）

1. **BSL body 未转写 134/134**：hb_eevee_shader 只登记名字/域/stage/行数/线；body() 一律 loud blocked（NotTranscribed/Unknown 区分），不返回空串、不程序化冒充。各线转写后逐个出清。
2. **BSL 前端/编译面缺失**：BSL 是类 C++ shader 语言，靠 Blender gpu/draw 的 BSL 基础设施（create-info、转译）编译；该面在 eevee/ 之外未清点。BSL 外部 include gpu_* 196 + draw_* 70 条。无前端则任何 BSL 都不能真编译/真执行，chunk 转写完也不等于抄完。
3. **GPU pass 执行未接**：无 Eevee pass 接 hb_gpu/bob 真跑；本线自有 lit fragment 的 SPIR-V 在 SwiftShader（软件 Vulkan，非真显卡）上 module/link + welcome 五带 + 通道五带（reflect/shadow 真采样）+ bloom extract 真 draw 854×480——仍非 Eevee pass/场景帧，真 GPU 帧率/行为未验。执行帧只落 build/，不进 preview/相似度/verify。
4. **材质节点树编译依赖**：nodetree_* BSL 由 Blender 节点系统生成/驱动，节点图、closure 展开在 eevee/ 之外；只抄 eevee/ 内文件接不通材质。
5. **LUT 数据表 55554 行**：eevee_lut.cc 是 LTC/sheen 等拟合数据表。GPL 数据整表搬入与许可红线冲突；重生成（bxdf_lut_gen/ltc 路径）或语义重拟合待决策，未决策前不搬、不计工作量。
6. **GPL-2.0-or-later 许可**：上游全 GPL。逐字转写 body 会污染本仓许可；路线定为语义重实现（同 mpfb2 GPL 代码一行不抄先例）。若要改路线须用户决策。
7. **eevee/ 外依赖未清点**：draw 引擎基础设施（DRW）、gpu 模块、DNA/RNA、depsgraph、compositor、OCIO 色彩、cryptomatte 库等均不在本清点面；接通 Eevee 的真实总量大于本台账 219 文件。
8. **烘焙/缓存持久化**：lightcache、lightprobe sphere/volume bake 的落盘与资产 IO 未接；lookdev HDRI 等资产未克隆/未登记。
9. **上游 test shader 无 harness**：eevee_test_* 5 文件 1061 行，上游 GPU test harness 不在本仓，登记不等于验过。
10. **验收口径未定**：Eevee 例/预览/相似度标准未定（Bevy 90% 口径不自动套用）；定版前不报任何达标数。
11. ~~**in-crate SPIR-V lowering 未接线**~~ **已出清
    （2027-01-01 本轮）**：tools/build.ml 已给 hb_eevee_shader
    加 hb_pc_spirv 依赖，emit::lower_lit_fragment 仓内真跑
    lower_glsl_subset(Fragment) + validate_module + 接口交叉
    核对（漂移 loud LoweringFailed），SwiftShader
    vkCreateShaderModule/pipeline link 实测见执行面节。
    出清的只是自有 lit fragment 的 lowering 接线；BSL body
    （#1）、BSL 前端（#2）、GPU pass 执行（#3）仍 blocked。
    （原 #11「未接 hb_cli/build.ml」已由 f3788a5 接线出清：
    8 个 hb_eevee_* crate 注册 + hb_cli selftest 表。）
12. **通道场景纹理/pass 部分出清、余项仍 blocked**：
    envAtlas 八面体采样、planar 反射采样、shadow
    PCF、bloom extract 的发射项已进自有 lit/extract
    fragment 并真 draw。本轮出清一项：envAtlas
    纹理由解析生成渐变换成场景烘焙（envbake，
    welcome frame 值捕获场景射线烘焙，绑定 1 真
    采样，见「envAtlas 场景烘焙」节）；再出清一项：
    roughness 预滤波 mip 链（GGX convolve 5 级，
    lod 不再 clamp 单层，见「envAtlas GGX 预滤波」
    节）；再出清一项：RGBA16F HDR atlas（自有 f16
    编解码、fmt 97 真上传采样，stored peak 与线性
    峰逐级对齐，见「envAtlas RGBA16F」节；RGBA8
    would-clamp 483/145/0/0/0 降为计数参考）；
    再出清一项：split-sum BRDF LUT（自有 GGX
    积分表、RGBA16F 绑定 4、env 项 F0*A+B，
    见「BRDF LUT」节）；再出清一项：convolve
    pdf source-mip（solid-angle 选源 lod +
    源金字塔三线性）；再出清一项：convolve
    逐级采样预算（level1..4 为
    256/512/1024/2048，总工作量 +41% 有界，
    pdf lod 随 N 自洽下降）；再出清一项：
    convolve 精确八面体 texel 立体角
    （Ω=4(Σ|dᵢ|)³/size² 替均值等面积近似，
    源金字塔立体角加权，rough1 lod spread
    1.181，中心求值约 2% 极点残余登记，
    见 EEVEE_SHADER_EXEC 末节）；再出清一项：
    BRDF LUT sqrt 节点轴采样（线性轴插值
    max 误差 0.02472→0.00839、端点精确节点、
    Eavg 非均匀节点权重，1024 样本/texel
    估计量噪声残余登记，见
    EEVEE_SHADER_EXEC 末节）。
    仍 blocked：
    Extract 几何 sphere-probe 烘焙（body/logo 网格
    不在烘焙场景、无 Eevee probe pass）、
    transmission 厚度衰减/多散射回收（eta²
    辐射口径 + 直接光 BTDF 已真执行，见
    EEVEE_SHADER_EXEC 末节）、sheen env 核形
    GGX 近似（质心向
    lod4 已真执行，无 SH/Charlie 加权 env
    积分、低粗糙亮盘过冲登记；sheen/clearcoat/
    transmission 本线采样接线已真执行：自有求积
    表 binding 5 + per-lobe 方向 envAtlas 采样
    （sheen 质心向 lod4/coat 反射向自身 lod/
    transmission 折射向），transmission 能量
    分配口径，见 EEVEE_SHADER_EXEC 末节；线2 表
    `d003226`/`41dd607` 语义消费、表值不抄；
    multi-scatter 补偿已真执行，常数环境积分
    极限、split-sum V=N 登记；sheen/transmission/
    coat 三 lobe 直接光均已与 env 同 lobe 真
    执行，base 直接 specular 仍 Blinn 登记）、
    projective mirrored-camera planar pass（oblique
    clipping、GGX 卷积预滤波 mip；正交接收面
    planar pass 已真渲染、RGBA16F HDR mip 链
    + roughness lod 已真采样，见
    EEVEE_SHADER_EXEC 末节）、shadow atlas/tilemap/
    VSM 生成与更新、welcome 行请求通道位与场景
    纹理绑定。bloom blur/composite 本线已自有
    金字塔真执行（合成输入，见 bloom 节），但
    场景 HDR 输入接线、RGBA8/no-HDR、Karis
    firefly、dirt/lens、temporal 仍 blocked。
    采样/金字塔落地 ≠ reflect/bloom 场景完成，
    未抄 0 ≠ 抄完。

## 执行面（单独计数，2027-01-01 实测）

各线已提交状态以 git log 实测为准（未提交工作不代报，
HEAD `72dcda9` 时，compose 复测轮；线1-4/6-8 已过
overshoot 收敛轮，线5 仍停 bright-core 轮）：线1
hb_eevee_core `72dcda9`、线2 hb_eevee_material
`8255bda`、线3 hb_eevee_light `deab8c2`、线4
hb_eevee_probe `5f46f1e`、线5 hb_eevee_volume
`9601a56`、线6 hb_eevee_post `431522b`、线7
hb_eevee_deferred `8a0c7e0`、线8 hb_eevee_shader
`270c601`（本轮 compose 复测在其上，见下）。
接线 `f3788a5`（build.ml + hb_cli selftest，454 checks
全绿，该数为接线时实测，总数待协调者复测）。
他线执行深度各自台账/提交说明；下表只转记各线
overshoot 收敛 commit 自报数字（线8 未复测他线、
不代报完成，语义面抄入仍 0、未抄 0 ≠ 抄完；
他线残余是其收敛输入，本线只登记不代修）：

| 线/commit | overshoot 收敛自报数字与残余（commit 原文口径） |
|---|---|
| 1 `72dcda9` | welcome core>200 7.34%→6.87%（bob 4.69，源面积残余自报）、halo96-128 9.15→6.54（bob 6.19）、mean (72.1,66.9,60.8)、dark<32 27.62、bright>128 10.89（bob 14.95 缺口登记）；bloom halo_px 64652/reflect 39379px 未被压死；car 帧 byte-identical |
| 2 `8255bda` | env 双计去除 + direct ×0.7：welcome 比值 vs bob body 1.302→0.939、floor 1.818→1.188、logo 0.968→0.960、backdrop 1.257（残余自报）；body peak 282.8→197.9 高光保留 |
| 3 `deab8c2` | spec soft-knee 0.8：welcome mean 0.2755（bob 0.2761）、bright 15.13（bob 15.05）、core 3.26（bob 3.54）、dark 13.42（bob 16.98 残余自报） |
| 4 `5f46f1e` | fresnel 2.7→2.4/env-spec 0.24→0.12：floor mean 0.1636→0.1239、bloom composite floor p999 4.490→3.540、byte floor bloom 82.3→73.0（bob 39.3，planar-off 独 48.3 残余归他线自报） |
| 5 `9601a56` | 未进 overshoot 轮（HEAD 时无新 commit）：froxel 中心 core 项 thr 0.032/gain 1.8、ring intensity 2.4→2.2，welcome max 0.066→0.113、cover 39415→36752；ring gather 非 mip 金字塔（blocked 自报） |
| 6 `431522b` | bloom rim-cut thr 0.62/knee 0.08 + concentrate：film ratio 1.139→1.126（bound 收紧 1.15）、halo 36222→26517、core_mean 0.328→0.345；ratio 仍 >1 double-count 残余自报 |
| 7 `8a0c7e0` | composite 归一化三常数：全帧 byte 87.34→79.39 vs bob 76.58（过冲 +14.0%→+3.7%）、slot byte planar +3.21/env +2.03/bloom +1.38 全 >0 |
| 8 `270c601`+复测 | 五带 lum 17.5/24.7/26.7/16.2/27.9、bloom halo 5.08/255/core_px 10774；compose 复测（HEAD `72dcda9`）probe+bloom_probe 双 exit 0 逐数复现无回归（见通道/bloom 节与 EEVEE_SHADER_EXEC 复测节）；非场景 pass 接线 |

各线数字口径互不相同（HDR/LDR、thr 标度、场景
不同），不跨线求和、不互比冒充同一进度；与 bob
traced 的差距各线自报如上，bob traced 仍唯一验收。

本线（线8）执行面，语义重实现、无上游 body 文本：

- **variant 选择真执行**（`variant.rt`）：ShaderOptions
  （pass 12 值/geometry 6 值与 hb_eevee_material 决策面同值、
  closure 位、feature 位）→ 校验（未知位/越界/volume 错配
  loud）→ variant key（版本化打包、可解码往返）→
  select_variant 注册表命中（vertex geom 入口 + fragment
  surf 入口经 lookup 解析并验 stage，漂移 loud）/缺失 loud，
  无默认 fallback。全枚举 12×6=72 组合实测计数：
  **命中 42 / 缺失 10 / 非法 20**。缺失 = prepass_overlap +
  prepass_planar 两 pass × 5 surface geometry（无可诚实映射的
  surf 入口，不借 depth 入口冒充）。
- **自有 GLSL 子集发射**（`emit.rt`）：语义重写的最小 lit
  fragment（单方向光 Blinn-Phong，非上游文本、非 surf body
  宣称），仅 forward pass（含 world geometry）；deferred/
  depth/shadow/capture/volume 等非 lit pass loud
  UnsupportedPass。已实现 closure 位：diffuse/glossy lit、
  emission、transparent、coat（第二白色高光瓣，
  coatWeight/coatRoughness uniform）、emission-only unlit
  （无 diffuse/glossy 时扁平 emissionColor、inputs=0）；
  FEATURE_VERTEX_COLOR 加 vColor 输入（location 2）调制
  diffuse。其余 closure/feature 位（subsurface/refract/
  holdout/displacement 等）loud UnsupportedClosure/
  UnsupportedFeature，不再静默丢项。emission/transparent
  真改变发射接口（uniform 7→9）与 body，key 随之移动；
  同 options 同字节（确定性自测），welcome 扩面未改
  base/rich/world-diffuse 发射字节（word pin 不变实测）。
- **hb_pc_spirv 严格门（仓内真接线，2027-01-01 本轮）**：
  tools/build.ml 给 hb_eevee_shader 加 hb_pc_spirv 依赖，
  `emit::lower_lit_fragment` 仓内真跑
  `lower_glsl_subset(Fragment)` + `validate_module` + 接口
  交叉核对（inputs/outputs/auto_locations/uniform_blocks/
  samplers/entry point 与发射形状对不上 loud
  LoweringFailed），7/7 通过——回归 3：forward-mesh-base
  706 words/157 instr、forward-mesh-emission+transparent
  769 words/169 instr、forward-world 706 words/157 instr；
  welcome 新增 4：unlit 164/40（in 0/uniform 1）、
  body-coat-vcolor 874/192（in 3/uniform 9）、
  logo-emission 737/163（in 2/uniform 8）、
  world-background 164/40（in 0/uniform 1，key 与 unlit
  不同、body 形状同）。outputs=1/auto_locations=0/
  uniform_blocks=1（loose uniforms 合成 std140 块）/
  samplers=0（无通道位时）全量成立，通道位时
  sampler 1..3 严格核对（通道节）。word/instr pin 在 emit +
  welcome selftest，lowering 漂移即 loud 失败待台账重数。
- **SwiftShader GPU 加载（probe.ml 实测）**：
  `ocaml -I tools crates/hb_eevee_shader/probe.ml` 编译
  standalone probe（`--unproved` + 预编译 std `.rti`，
  hb_pc_spirv 真依赖 spec）→ selftest → 七 variant +
  自有 vertex companion（206 words/51 instr，喂
  vNormal/vWorldPos/vColor）lower 写
  `build/eevee-shader-gpu/*.spv`
  → 生成 C harness（build/ 内，生产 Vulkan extern 仍只在
  hb_gpu）cc 链 libvulkan、VK_ICD_FILENAMES 钉
  `/opt/meta-chromium/vk_swiftshader_icd.json` 实跑：
  vkCreateShaderModule vertex + 7 fragment 全 -> 0，
  vkCreateGraphicsPipelines（descriptor set 0 binding 0
  uniform buffer/fragment stage + vertex 输入 vec3×3）
  7/7 -> 0。负向探针：损坏 fragment（未知 opcode）在
  module 创建阶段被驱动懒接受（-> 0，如实登记），
  pipeline 创建阶段被拒（子进程信号 11，驱动对非法
  SPIR-V 崩溃计拒绝，同 hb_pc_spirv probe 先例）。
  SwiftShader 是软件 Vulkan、非真显卡；module/link 过
  ≠ Eevee shader/pass 已跑：过的是自有最小 lit 文本，
  BSL 前端仍缺失（blocked #2），GPU pass 执行未接
  （blocked #3），body 仍 134/134 loud blocked
  （blocked #1），无预览，bob traced 唯一验收。
  （本轮全帧 draw 见场景接线节，帧只落 build/。）
- selftest 75 checks（registry 11 + variant 11 + emit 11 +
  welcome 4 + frame 7 + channels 8 + envbake 14 +
  bloom 9），`--unproved` + 预编译 std `.rti`
  实跑通过（本轮 GGX 预滤波：probe.ml +
  bloom_probe.ml 双 exit 0，五带 env/all
  25.2/28.1、halo/core/严格门 words 不变，
  compose 复测 HEAD `72dcda9` 时为 69 checks
  且五带与 `270c601` 逐数
  复现无回归，语义面仍 0 与执行面分开登记）。
  hb_cli 全量 selftest 本轮未复测（协调者复测
  口径不变）。

## 场景接线：welcome 对照（2027-01-01 本轮）

需求来源实测：`examples/playcanvas_welcome/main.rt` 物化
的 9 个 StandardMaterial + world 背景。语义面登记为
可执行需求表 `crates/hb_eevee_shader/src/welcome.rt`
（10 行 → 5 个 distinct variant key，slug/key 分区自测
钉死）；执行面为 5/5 形状真 lowering + SwiftShader
pipeline link（welcome lit = base，新增 4 见执行面节）。
语义映射 ≠ 场景接通，下表「未表示/残余」逐行如实。

| welcome 行 | 形状 | variant slug | 未表示/残余 |
|---|---|---|---|
| floor/pupil/cheek | diffuse+gloss, metalness 0 | lit | planar/envAtlas/shadow 已进 lit 发射（通道节），envAtlas 纹理已场景烘焙（envbake 节）；welcome 行本身未请求通道位、planar/shadow 场景纹理未接（#12） |
| body | diffuse+gloss+clearCoat 0.6/gloss 0.9+顶点色 | body-coat-vcolor | vertexColorGamma 无槽位 loud（hb_pc_material 同口径），vColor gamma 未处理 |
| logo | diffuse+gloss+emissive×8 | logo-emission | intensity 值侧预乘进 emissionColor，非 variant |
| sparkle/glow_l/glow_r | useLighting=false+emissive（glow×3） | unlit | 同上预乘 |
| backdrop | useLighting=false, cull FRONT, 无 emissive | unlit（形状） | 值来源不同（上游扁平 diffuse vs emissionColor uniform）；cull FRONT 是 pipeline state 未表示；host 以背景+fog 补偿，无 Eevee backdrop pass |
| world | 背景色+skyboxIntensity 0.25+envAtlas+exp2 fog 0.035 | world-background | envAtlas 采样在 lit 行（通道节），world 行请求通道仍 loud；world 带为扁平背景色 |

### 全帧 shader 段：uniform 真绑定 + 真 draw（本轮）

语义面（值来源，`crates/hb_eevee_shader/src/frame.rt`）：
10 行材质真值（diffuse/gloss→roughness=1-gloss/metalness
0/body coat 0.6+coatRoughness 0.1/logo emissive×8 预乘/
sparkle×2/glow×3/backdrop 绑 host 背景补偿值、值来源
差异如实登记）+ 双 rect spot（色 [0.75,1,0.95]/
[1,0.86,0.72]、intensity 6、range 10、cone 40°/60°、
host 位 (-2.7,2,1.3)/(2.8,1.7,1.3) 瞄 (0,0,0.5)）+
world（背景 #263034、skyboxIntensity 0.25→ambient、
exp2 fog 0.035、相机 (0.85,-3.6,1.25)），均读自
welcome main.rt 物化行。发射项：双 spot Blinn-Phong
（距离平方衰减+range falloff+cone 因子）+ world
ambient + exp2 fog mix；unlit 为 emission+fog；
world 为扁平背景。shadow/envAtlas/planar 三通道
本轮进 lit 发射（下「通道」节）；unlit/world 行请求
通道仍 MacroGap loud，不静默丢项；
vertexColorGamma、backdrop cull FRONT 仍未表示。

执行面（单独计数）：10/10 行 emit+hb_pc_spirv 严格门
lowering+std140 打包（offset 取 lowering 布局，未知
member loud；同 variant 不同行 words 相同、绑定字节
不同，自测钉死）；5 代表行（floor/glow_l/body/logo/
world）words/instr/block：lit 1663/357/192B（14
uniform）、unlit 391/88/48B（4）、body-coat-vcolor
1895/404/192B（16）、logo-emission 1701/365/208B
（15）、world-background 164/40/16B（1），set 0
binding 0 全量。SwiftShader 真 draw 一帧 854×480
五带（每带 854×96 全屏三角、frame vertex 把世界位
重构到舞台平面、uniform buffer 真绑定 descriptor）：
submit+fence wait -> 0，读回 PPM 只落
`build/eevee-shader-gpu/eevee-shader-gpu-frame.ppm`；
带均值 rgb 实测 lit/floor 13.9/19.3/19.4（lum
2..141）、unlit/glow_l 255/255/255、body 66.7/76.8/
75.8（lum 10..255）、logo 255/255/255、world 精确
38/48/52（=#263034）；像素判据（world=背景、emission
饱和、body 亮于 floor、带非黑）全过。SwiftShader 是
软件 Vulkan、非真显卡。

场景级未接通（不报完成）：几何/相机/Extract 未接
Eevee pass，五带帧是 shader 段合成、非 welcome 场景
帧，与 bob traced 的对照图不存在。welcome 验收仍
只认 bob traced（preview/相似度口径不变）。

### 通道：reflect/shadow/bloom 发射（本轮，用户优先 reflect）

语义面（`crates/hb_eevee_shader/src/channels.rt`，
自有重实现、无上游 body）：feature 位
FEATURE_ENV_ATLAS/PLANAR/SHADOW_PCF（variant key
真移动）进 emit 与 frame 两条 lit 发射——
envAtlas 八面体编码反射方向采样（sampler2D
binding 1、roughness lod、Schlick fresnel、
envIntensity=skyboxIntensity 0.25）；planar
planarMatrix 投影 uv 采样（binding 2、fresnel、
strength 本轮过冲收敛 0.5→0.25 对齐 env 尺度
+ 同 roughness 衰减；双通道同开时反射能量
分配 planar 占 0.65/env 残余 0.35，单开各全
强度——同源反射不再双计求和）；shadow
shadowMatrix 投影坐标 + 3×3 PCF compare 采样
（sampler2DShadow binding 3、bias 0.002、tap
半径本轮 1→2 texel 展宽半影梯度、只缩放
直射光/frame spot0）。每通道
sampler+uniform 真改变接口（env +1 uniform、
planar/shadow 各 +2，含 mat4 std140 打包）；
无通道位发射字节不变（既有 word pin 全过）。
unlit/world 请求通道 loud。bloom：shader 侧
extract 发射（软阈值 0.6/knee 0.2、sceneColor
binding 1、613 words/136 instr/16B block）；
blur/composite 已扩为本线自有金字塔（下节），
场景 pass 接线仍 blocked（#12）。

CPU 解析对照（channels selftest 真跑）：八面体
encode/decode 往返（含折叠半球/极点）、env atlas
CPU 采样对解析 env_color、planar uv/双 softbox
blob 采样、PCF 中心全影/角全亮/边缘部分/前方
接收面全亮、反射同尺度/分配数学（等采样等项、
合并严格介于单项与求和之间、GLSL 分配行仅
双开出现）、PCF 半影部分因子带宽（0.001 步长
扫描 ≥12 步，半径 1 时约 8 步）、bloom 暗部
零/亮部通过/单调。

执行面（单独计数）：floor 行五带 none/env/
planar/shadow/all 严格门 lowering（sampler
name/type/set/binding/used 全核）words：
1663、2259、2105（收敛前 2069）、2988
（2939）、3742（3645）。SwiftShader 真 draw
854×480 五带，纹理真上传绑定（env 128² RGBA
场景烘焙、planar 256² RGBA 生成、shadow 256²
D32 compare nearest 生成）：带 lum none 17.5、
env 24.7（+7.2 不变；生成渐变时 30.7/+13.2，
烘焙更暗如实）、planar 26.7（+9.2，收敛前
36.6/+19.0=2.6×env，现 1.28×env）、shadow
16.2（-1.3 不变，中心 lum 4.3 vs 边缘 18.5
不变，半影梯度展宽只在 CPU 带宽钉）、all
27.9（+10.4，收敛前 42.5/+25.0；env+planar+
shadow 求和口径 +15.1，分配省 4.7）；reflect
两通道真采样出图（均值 rgb env
20.0/26.8/27.4、planar 22.0/28.9/29.3）。
probe harness 新增过冲门（planar delta
<2×env、all delta <18 且 <求和-1、all>planar）。
bloom
extract 全帧 854×480 真 draw（生成亮 blob 纹理
作 sceneColor，合成输入非场景 bloom）：mean lum
5.3、max 85、暗部 86.3%。图只落
build/eevee-shader-gpu/eevee-shader-gpu-{channel,
bloom}.ppm，不进 preview/台账相似度；SwiftShader
软件 Vulkan；bob traced 唯一验收。planar/shadow
纹理仍生成数据：planar pass 渲染、shadow atlas/
tilemap/VSM 仍 blocked（#12），不报 reflect/
bloom 场景完成。

### envAtlas 场景烘焙（本轮，blocked #12 出清一项）

语义面（`crates/hb_eevee_shader/src/envbake.rt`，
自有重实现、无上游 body）：捕获点 = 双 spot 瞄准点
(0,0,0.5)，捕获场景全由 welcome frame 值组成——
glow 双盘（圆心 = spot 位 (-2.7,2,1.3)/(2.8,1.7,
1.3)、半径 0.9、朝向捕获点、glow_l/r emission
x3 预乘值）、地板平面 y=-1.5（floor diffuse 经
双 spot 距离/cone 衰减 + world ambient 真着色）、
背景板平面 z=-1（unlit 背景 #263034）、miss =
world 背景；命中色按 exp2 fog 0.035 距离混向背景。
八面体 128² texel × 4×4 子采样射线线性积分，
替代原解析生成渐变（env_color 降为 CPU 对照参考、
不再上传）。捕获几何摆放是烘焙 setup、非 welcome
Extract 几何：body/logo 网格不在烘焙场景（#12 残余）。

执行面（单独计数）：烘焙实测 texels 16384、子采样
射线 262144，命中 glow 7383（2.8%）/ floor 67862 /
backdrop 66320 / world 120579，RGBA8 clamp
483 texel（2.9%，x3 glow HDR 丢失计数、色相只在
线性射线可验），mean rgb 0.1465/0.1794/0.1918，
max_linear 2.961。严格门：floor+env 行 lowering
2259 words/483 instr，sampler envAtlas set0/
binding1/used 全核（envbake selftest 钉死）；
SwiftShader（软件 Vulkan）真 draw 通道五带，
烘焙纹理绑定 1 真采样，env 带 lum 24.7（none
17.5，+7.2）、all 本轮过冲收敛后 27.9
（+10.4，收敛前 42.5/+25.0），判据全过，帧只落
build/。selftest 新增 envbake 8 checks（形状/确定性、
命中记账、glow 色相/饱和、地板/背景/world 三区、
HDR clamp 记账、盘缘部分 texel、与生成渐变差异、
严格门绑定），总数 50→58。残余见 #12：Extract
几何 probe 烘焙、HDR atlas 仍 blocked（预滤波
mip 链后已出清，见下节）；语义抄入仍 0，
未抄 0 ≠ 抄完。

### envAtlas GGX 预滤波 mip 链（本轮，blocked #12 再出清一项）

语义面（`envbake::prefilter_ggx`，自有重实现、无
上游 body）：烘焙保留线性 pre-clamp radiance
（`EnvBake.linear`，x3 glow HDR 不再只剩计数），
split-sum 第一项 GGX 重要性采样卷积（V=N、
alpha=roughness²、Hammersley 确定性 256 样本/
texel、NdotL 加权、读线性源）出 5 级 mip
128/64/32/16/8，roughness=level/4 与 fragment
`textureLod(envAtlas, uv, roughness*4)` 全程
对齐；level0 字节与锐烘焙逐字节相同（lod0
不变）。CPU `sample_mip` 镜像 GPU lod 混合。

执行面（单独计数，SwiftShader 软件 Vulkan 非
真显卡，854×480，帧只落 build/）：每级
max_linear 2.961/2.490/0.923/0.470/0.389 单调
下降（glow 能量摊开）、mean_linear 均值
0.216→0.223（+3%，八面体 texel 非等立体角，
不称精确守恒）、RGBA8 clamp texel
483/145/0/0/0、lum std 0.155→0.180（HDR 摊出
clamp 的亮 texel 增多）后 0.148/0.100/0.084
严格下降。mipmapped image（87296B 拼接）真
上传绑定 1、sampler mip LINEAR/maxLod 4，五带
lum 17.5/25.2/26.7/16.2/28.1（env +7.7、all
+10.6；单层时 24.7/27.9、+7.2/+10.4，floor
roughness 0.07→lod 0.28 三线性入 level1 摊开
的 glow 如实变亮，过冲门仍过）。负向探针：
`HB_ENV_MAX_LOD=0` 钳 lod 回 level0，五带逐数
复现单层 24.7/27.9——证 mip>0 真被 GPU 采样、
且 level0 未被改动；selftest 双边钉峰值/std/
能量/lod 映射（roughness 互换即翻转不等式）。
selftest envbake 8→14、总数 69→75；probe.ml +
bloom_probe.ml 双 exit 0，bloom 数字不变
（halo 5.08/255、core_px 10774）。残余 #12：
RGBA16F atlas（各级仍 RGBA8，level0/1 clamp
如上，后已出清见下节）、split-sum BRDF
LUT/多重散射、Extract 几何 probe 烘焙仍
blocked；语义抄入仍 0，未抄 0 ≠ 抄完，
bob traced 唯一验收。

### envAtlas RGBA16F HDR atlas（本轮，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：`envhdr.rt` 自有 f32↔f16 编解码
（round-to-nearest-even、双向 subnormal、
inf/nan 保留；envbake 拆分守 1000 行上限），
`prefilter_ggx` 每级同时产 RGBA16F HDR level
（8B/texel、alpha=1.0）与 RGBA8 clamped 参考
level；`sample_mip_hdr` 为 GPU textureLod 的
HDR CPU 镜像。无上游 body。

执行面（单独计数，SwiftShader 软件 Vulkan 非
真显卡，854×480，帧只落 build/）：174592B
拼接真上传绑定 1（fmt 97 =
R16G16B16A16_SFLOAT、mips 5、sampler mip
LINEAR/maxLod 4），stored peak
2.961/2.490/0.923/0.470/0.389 与线性峰逐级
对齐（f16 量化内），RGBA8 would-clamp
483/145/0/0/0 只计数不再丢 HDR。五带 lum
17.5/26.5/26.7/16.2/28.6（RGBA8 时代
17.5/25.2/26.7/16.2/28.1），env delta
+7.7→+9.0、all +10.6→+11.0，planar/shadow/
none 逐数不变，过冲门仍过。负向探针：
probe HDR 门钉 env delta>8.0（回退 clamped
存储即挂，maxlod 探针时跳过）；
`HB_ENV_MAX_LOD=0` env 26.3/all 28.5（level0
HDR 单独 delta +8.7 仍超 RGBA8 时代 +7.7，
且与 mip 26.5 分开证 mip>0 真采样）；坏 ICD
harness exit 3 loud BLOCKED；f16 codec 已知值/
tie/subnormal/inf/nan、stored 峰、HDR 采样
色相三钉入 selftest 75→78，probe+bloom_probe
双 exit 0（bloom halo 5.08/255、core_px
10774 不变）。残余 #12：Extract 几何 probe
烘焙、BRDF LUT（后已出清见下节）/多重散射、
planar pass、shadow atlas/tilemap/VSM、bloom
金字塔 RGBA8/no-HDR（与 atlas HDR 分开记）仍
blocked；bob traced 唯一验收。

### split-sum BRDF LUT（本轮，blocked #12 再出清一项）

语义面（与执行面分开，语义抄入仍 0、未抄 0 ≠
抄完）：`brdflut.rt` 自有重实现 split-sum 第二
因子——64² texel（u=NdotV、v=roughness），每
texel GGX 重要性采样 Hammersley 1024 样本积分
A=∫(1-Fc)Gvis、B=∫Fc·Gvis（Smith GGX G、
Fc=(1-VdotH)^5），表由模型积分生成、非上游
LUT 数据搬运（GPL/BSL body 一行不抄）；env 项
由 ad-hoc Schlick-at-NdotV×(1-0.5r) 改
prefiltered×(F0*A+B)，planar 保持 Schlick
（锐镜面非预滤波），双反射分配不变。

执行面（SwiftShader 软件 Vulkan 非真显卡，
854×480，帧只落 build/）：RGBA16F 32768B 真
上传绑定 4（fmt 97、64×64、linear），严格门
env 通道 samplers 1→2（envAtlas binding1 +
brdfLut binding4 used）、all 3→4，env fragment
words 2259→2343、all 3742→3826。LUT 实测
max A+B=1.0000（能量界内、未 clamp）、
head(NdotV1,r0) A/B=1.0000/0.0000、
floor(0.5,0.07)=0.9687/0.0314、
graze(0.02,0.07)=0.1105/0.8446、
rough1 head=0.3164/0.0000（单散射缺额如实）。
五带 lum 17.5/26.2/26.7/16.2/28.5（LUT 前
26.5/28.6），env delta +9.0→+8.7、all
+11.0→+10.9，none/planar/shadow 逐数不变，
过冲/HDR 门仍过。负向探针：清零 LUT 文件重跑
harness env delta 恰 0.0、exit 1 被
env-brighter 门抓住（证 binding4 真采样）；
HB_ENV_MAX_LOD=0 env delta +8.5 exit 0；
坏 ICD exit 3。selftest 78→84（brdflut 6：
形状/确定性、能量界、head/graze 锚、粗糙度
能量损失、f16 stored、因子/双线性/clamp），
probe+bloom_probe 双 exit 0、bloom 数字不变。
残余 #12：多重散射能量补偿、sheen/clearcoat/
transmission LUT、Extract 几何 probe 烘焙、
planar pass、shadow atlas/tilemap/VSM、bloom
金字塔 RGBA8/no-HDR 仍 blocked；bob traced
唯一验收。

### bloom 金字塔 + bright core + 过冲收敛（`3ddace3`/`92b347f` + 本轮）

语义面（`crates/hb_eevee_shader/src/bloom.rt`，自有
GLSL 语义重写、无上游 body）：extract（channels
软膝项）→ 427×240，4× 9-tap tent down-blur
（213×120→26×15），4× upsample-add（权重
1.0/0.9/0.8/0.7），composite（scene + bloom×
intensity、saturation 控制）→ 854×480。输入是
合成 welcome 向量场景（冷/暖双 softbox 盘 +
橙条 + 地板反射纹，生成数据），**不是** welcome
Extract 场景帧、不是 Eevee bloom pass 接线；
场景 HDR 输入归各线 pass，本线只证 shader 项 +
金字塔执行。extract/composite 严格门 words/instr：
extract 613/136、down 1466/310、up 1557/329、
composite 539/119（校准只改 uniform 值、发射
字节不变）。

bright core 校准（`92b347f`，校准前基线同场景
实测）：thr 0.35→0.28、knee 0.25→0.18、
extract int 1.30 不变、composite int
0.50→0.60、sat 1.15→1.20。膝脚
thr−knee=0.10 仍高于背景 max 通道 ~0.09，
角落 extract 仍为零——增益不是全局洗亮。
lum 1.0 核贡献 (1−0.28)×1.30=0.936，故意压
在 RGBA8 clamp 之下，extract 峰是真测峰非钳
饱和；accum 峰校准前已钳 1.000、校准后仍
1.000（no-HDR 残余，core_gain 余量被 clamp
锁死，如实不报峰值提升）。

过冲收敛（本轮）：composite int 0.60→0.52、
sat 1.20→1.15，extract thr/knee/int 全不动
（核准入不变）。诊断：bright 轮 halo/core
增益一部分买的是 clamp 饱和——回敛后
core_gain 54.40/255 纹丝不变即证据；halo/
core_px 回落但仍明显高于 bright 前基线。
CPU factorial 三格同场景（pyramid_cpu_with
参数化）：过冲格（0.60/1.20）halo >校准格
×1.08 且 core_px 更高，bright 前格（thr
0.35/knee 0.25/composite 0.50）halo <校准格
×0.85，校准格居中；selftest 双边钉
halo 0.018..0.0215、glow 34000..41000、
core_px 10200..11800，两侧都挂。

执行面（单独计数，SwiftShader 软件 Vulkan、
非真显卡，`bloom_probe.ml` 10 true draw
854×480，图只落 build/eevee-shader-gpu/
eevee-shader-gpu-bloom-pyramid-{final,glow}.ppm）：

| 指标 | bright 前 | bright core | 过冲收敛后 |
|---|---:|---:|---:|
| extract 峰 level_max[0]（CPU） | 0.843 | 0.937 | 0.937（不动） |
| halo_gain GPU（60..120px 环） | 3.94/255 | 5.81/255 | 5.08/255 |
| halo_gain CPU | 0.0156 | 0.0228 | 0.0199 |
| corner_gain GPU | 0.00/255 | 0.00/255 | 0.00/255 |
| glow_px GPU（gain>10/255） | 31694 | 39445 | 36492（CPU 36318） |
| core_px GPU（通道≥250） | ~9742（CPU） | 11434（CPU 11436） | 10774（CPU 10776） |
| core_gain（r<24px 均值增益） | 0.2126（CPU） | 54.40/255 GPU=CPU | 54.40/255 GPU=CPU（不变=clamp） |
| max_gain GPU | 95.0/255 | 113.3/255 | 107.0/255 |
| final mean lum GPU | 25.38（scene 21.32） | 26.70 | 26.25 |
| GPU vs CPU mirror | mae 0.038B max 1B | mae 0.003B max 1B | mae 0.002B max 1B within2 100% |

负向探针：corrupted composite SPIR-V 被拒
（子进程，驱动对非法 opcode 崩溃计拒绝，同
先例）；selftest 双边钉见上（bright 前与过冲
两格都挂）。selftest 58→65（金字塔）→66
（bright core）→69（本轮 channels +2/bloom
factorial +1）。
残余 loud blocked：RGBA8 金字塔无 HDR
half-float（extract 钳在 LDR 场景、accum 峰
钳 1.0）、无 Karis/dual-filter firefly 钳、
无 dirt/lens 纹理、无 temporal 累积、合成
输入非场景帧。语义抄入仍 0，未抄 0 ≠ 抄完；
bob traced 唯一验收，帧不进 preview/相似度。

## 本线落地（线8）

- `crates/hb_eevee_shader/`：Rattle 登记 crate（lib +
  registry_surface 59 / registry_light 46 / registry_effects 29
  + variant + emit + welcome + frame（全帧 shader 段）+
  channels（envAtlas/planar/shadow/bloom 发射+CPU 解析+
  过冲收敛分配/PCF 半影）+
  envbake（envAtlas 场景烘焙 + GGX 预滤波 mip 链）+
  envhdr（f16 编解码，RGBA16F HDR atlas）+
  brdflut（split-sum BRDF LUT GGX 积分，绑定 4）+
  bloom（金字塔 + bright core + 过冲收敛 factorial）+
  selftest + main/probe.ml/bloom_probe.ml GPU 探针）。
  每行：name/domain/stage/lines/line。
- selftest 84 checks（census/stage/线拆/唯一性/body
  全量 loud + variant 全枚举/emit 通道 lowering 与
  负向探针/welcome 10 行→5 key/frame 绑定打包与
  通道五带形状/channels CPU 解析与过冲收敛钉/
  envbake 烘焙+GGX 卷积记账/brdflut 能量与锚点/
  bloom 双边带与 factorial），
  `--unproved` + 预编译 std `.rti` 实跑通过。
- 铁律：文件 ≤1000 行、无 .py/.js、无反射、std .rti 复用。

## 全量文件表（219，逐文件）

### 线1 核心/实例/同步/视图/相机（19 文件 / 5486 行）

| 文件 | 行 | 模块/域 | 类型/stage |
|---|---:|---|---|
| eevee_camera.cc | 504 | camera | cc |
| eevee_camera.hh | 191 | camera | hh |
| eevee_camera_shared.hh | 93 | camera | hh |
| eevee_debug_shared.hh | 78 | debug | hh |
| eevee_defines.hh | 327 | defines | hh |
| eevee_engine.cc | 110 | engine | cc |
| eevee_engine.h | 27 | engine | h |
| eevee_instance.cc | 1072 | instance | cc |
| eevee_instance.hh | 417 | instance | hh |
| eevee_sync.cc | 555 | sync | cc |
| eevee_sync.hh | 99 | sync | hh |
| eevee_transform.hh | 117 | transform | hh |
| eevee_uniform_shared.hh | 125 | uniform | hh |
| eevee_view.cc | 494 | view | cc |
| eevee_view.hh | 201 | view | hh |
| shaders/eevee_camera_lib.bsl.hh | 325 | camera | lib |
| shaders/eevee_debug.bsl.hh | 675 | debug | vertex+fragment |
| shaders/eevee_uniform.bsl.hh | 17 | uniform | lib |
| shaders/eevee_utility_tx.bsl.hh | 59 | utility | lib |

### 线2 材质/节点/BxDF（41 文件 / 7776 行）

| 文件 | 行 | 模块/域 | 类型/stage |
|---|---:|---|---|
| eevee_lookdev.cc | 653 | lookdev | cc |
| eevee_lookdev.hh | 228 | lookdev | hh |
| eevee_material.cc | 437 | material | cc |
| eevee_material.hh | 442 | material | hh |
| eevee_material_shared.hh | 77 | material | hh |
| eevee_precompute.cc | 52 | precompute | cc |
| eevee_precompute.hh | 173 | precompute | hh |
| eevee_precompute_shared.hh | 32 | precompute | hh |
| eevee_world.cc | 175 | world | cc |
| eevee_world.hh | 134 | world | hh |
| shaders/eevee_attributes_curves_lib.bsl.hh | 63 | attributes | lib |
| shaders/eevee_attributes_mesh_lib.bsl.hh | 59 | attributes | lib |
| shaders/eevee_attributes_pointcloud_lib.bsl.hh | 50 | attributes | lib |
| shaders/eevee_attributes_volume_lib.bsl.hh | 50 | attributes | lib |
| shaders/eevee_attributes_world_lib.bsl.hh | 48 | attributes | lib |
| shaders/eevee_bxdf.bsl.hh | 199 | bxdf | lib |
| shaders/eevee_bxdf_diffuse.bsl.hh | 304 | bxdf | lib |
| shaders/eevee_bxdf_lut_gen.bsl.hh | 732 | bxdf | compute |
| shaders/eevee_bxdf_lut_lib.bsl.hh | 177 | bxdf | lib |
| shaders/eevee_bxdf_microfacet.bsl.hh | 569 | bxdf | lib |
| shaders/eevee_bxdf_sheen.bsl.hh | 122 | bxdf | lib |
| shaders/eevee_bxdf_types.bsl.hh | 137 | bxdf | lib |
| shaders/eevee_closure.bsl.hh | 59 | closure | lib |
| shaders/eevee_colorspace_lib.bsl.hh | 99 | colorspace | lib |
| shaders/eevee_geom_curves.bsl.hh | 144 | geom | vertex |
| shaders/eevee_geom_gsplat.bsl.hh | 123 | geom | vertex |
| shaders/eevee_geom_mesh.bsl.hh | 104 | geom | vertex |
| shaders/eevee_geom_pointcloud.bsl.hh | 126 | geom | vertex |
| shaders/eevee_geom_types_lib.bsl.hh | 47 | geom | lib |
| shaders/eevee_geom_volume.bsl.hh | 52 | geom | vertex |
| shaders/eevee_geom_world.bsl.hh | 42 | geom | vertex |
| shaders/eevee_lookdev_copy_world.bsl.hh | 136 | lookdev | lib |
| shaders/eevee_lookdev_display.bsl.hh | 91 | lookdev | vertex+fragment |
| shaders/eevee_material_variants.bsl.hh | 92 | material | lib |
| shaders/eevee_nodetree.bsl.hh | 13 | nodetree | lib |
| shaders/eevee_nodetree_closures_lib.bsl.hh | 105 | nodetree | lib |
| shaders/eevee_nodetree_frag_lib.bsl.hh | 43 | nodetree | lib |
| shaders/eevee_nodetree_lib.bsl.hh | 1456 | nodetree | lib |
| shaders/eevee_nodetree_type.bsl.hh | 22 | nodetree | lib |
| shaders/eevee_nodetree_vert_lib.bsl.hh | 22 | nodetree | lib |
| shaders/eevee_thickness_lib.bsl.hh | 87 | thickness | lib |

### 线3 光照/阴影（32 文件 / 9273 行）

| 文件 | 行 | 模块/域 | 类型/stage |
|---|---:|---|---|
| eevee_light.cc | 695 | light | cc |
| eevee_light.hh | 224 | light | hh |
| eevee_light_shared.hh | 309 | light | hh |
| eevee_lightcache.cc | 367 | lightcache | cc |
| eevee_lightcache.hh | 82 | lightcache | hh |
| eevee_shadow.cc | 1436 | shadow | cc |
| eevee_shadow.hh | 500 | shadow | hh |
| eevee_shadow_shared.hh | 376 | shadow | hh |
| shaders/eevee_light_culling.bsl.hh | 563 | light | vertex+fragment |
| shaders/eevee_light_data.bsl.hh | 20 | light | lib |
| shaders/eevee_light_eval.bsl.hh | 190 | light | lib |
| shaders/eevee_light_iter.bsl.hh | 277 | light | lib |
| shaders/eevee_light_lib.bsl.hh | 283 | light | lib |
| shaders/eevee_light_shadow_setup.bsl.hh | 357 | light | lib |
| shaders/eevee_light_shape_display.bsl.hh | 170 | light | vertex+fragment |
| shaders/eevee_shadow.bsl.hh | 97 | shadow | lib |
| shaders/eevee_shadow_page_allocate.bsl.hh | 59 | shadow | lib |
| shaders/eevee_shadow_page_clear.bsl.hh | 37 | shadow | lib |
| shaders/eevee_shadow_page_defrag.bsl.hh | 65 | shadow | lib |
| shaders/eevee_shadow_page_free.bsl.hh | 70 | shadow | lib |
| shaders/eevee_shadow_page_mask.bsl.hh | 231 | shadow | lib |
| shaders/eevee_shadow_page_ops.bsl.hh | 235 | shadow | lib |
| shaders/eevee_shadow_tag_update.bsl.hh | 150 | shadow | vertex+fragment |
| shaders/eevee_shadow_tag_usage.bsl.hh | 378 | shadow | lib |
| shaders/eevee_shadow_tag_usage_transparent.bsl.hh | 295 | shadow | vertex+fragment |
| shaders/eevee_shadow_tilemap_amend.bsl.hh | 142 | shadow | lib |
| shaders/eevee_shadow_tilemap_bounds.bsl.hh | 160 | shadow | lib |
| shaders/eevee_shadow_tilemap_finalize.bsl.hh | 283 | shadow | lib |
| shaders/eevee_shadow_tilemap_init.bsl.hh | 136 | shadow | lib |
| shaders/eevee_shadow_tilemap_lib.bsl.hh | 413 | shadow | lib |
| shaders/eevee_shadow_tracing.bsl.hh | 557 | shadow | lib |
| shaders/eevee_shadow_visibility.bsl.hh | 116 | shadow | lib |

### 线4 光探针/GI/光追（34 文件 / 11230 行）

| 文件 | 行 | 模块/域 | 类型/stage |
|---|---:|---|---|
| eevee_lightprobe.cc | 373 | lightprobe | cc |
| eevee_lightprobe.hh | 255 | lightprobe | hh |
| eevee_lightprobe_planar.cc | 222 | lightprobe_planar | cc |
| eevee_lightprobe_planar.hh | 103 | lightprobe_planar | hh |
| eevee_lightprobe_shared.hh | 287 | lightprobe | hh |
| eevee_lightprobe_sphere.cc | 385 | lightprobe_sphere | cc |
| eevee_lightprobe_sphere.hh | 228 | lightprobe_sphere | hh |
| eevee_lightprobe_volume.cc | 1506 | lightprobe_volume | cc |
| eevee_lightprobe_volume.hh | 279 | lightprobe_volume | hh |
| eevee_raytrace.cc | 846 | raytrace | cc |
| eevee_raytrace.hh | 310 | raytrace | hh |
| eevee_raytrace_shared.hh | 126 | raytrace | hh |
| shaders/eevee_fast_gi.bsl.hh | 1138 | fast_gi | compute |
| shaders/eevee_lightprobe.bsl.hh | 83 | lightprobe | lib |
| shaders/eevee_lightprobe_display.bsl.hh | 302 | lightprobe | vertex+fragment |
| shaders/eevee_lightprobe_plane.bsl.hh | 67 | lightprobe | lib |
| shaders/eevee_lightprobe_sphere.bsl.hh | 259 | lightprobe | lib |
| shaders/eevee_lightprobe_sphere_bake.bsl.hh | 548 | lightprobe | lib |
| shaders/eevee_lightprobe_sphere_culling.bsl.hh | 52 | lightprobe | lib |
| shaders/eevee_lightprobe_volume.bsl.hh | 316 | lightprobe | lib |
| shaders/eevee_lightprobe_volume_bake.bsl.hh | 483 | lightprobe | compute |
| shaders/eevee_lightprobe_volume_load.bsl.hh | 241 | lightprobe | compute |
| shaders/eevee_ray_data_lib.bsl.hh | 36 | ray | lib |
| shaders/eevee_ray_denoise.bsl.hh | 779 | ray | lib |
| shaders/eevee_ray_generate.bsl.hh | 103 | ray | lib |
| shaders/eevee_ray_tile.bsl.hh | 199 | ray | lib |
| shaders/eevee_ray_trace.bsl.hh | 441 | ray | lib |
| shaders/eevee_ray_trace_screen_lib.bsl.hh | 440 | ray | lib |
| shaders/eevee_ray_types_lib.bsl.hh | 175 | ray | lib |
| shaders/eevee_surfel.bsl.hh | 24 | surfel | lib |
| shaders/eevee_surfel_cluster.bsl.hh | 46 | surfel | lib |
| shaders/eevee_surfel_light.bsl.hh | 93 | surfel | lib |
| shaders/eevee_surfel_list.bsl.hh | 335 | surfel | compute |
| shaders/eevee_surfel_ray.bsl.hh | 150 | surfel | lib |

### 线5 体积/次表面/LUT（14 文件 / 58469 行）

| 文件 | 行 | 模块/域 | 类型/stage |
|---|---:|---|---|
| eevee_lut.cc | 55554 | lut | cc |
| eevee_lut.hh | 48 | lut | hh |
| eevee_subsurface.cc | 212 | subsurface | cc |
| eevee_subsurface.hh | 91 | subsurface | hh |
| eevee_subsurface_shared.hh | 78 | subsurface | hh |
| eevee_volume.cc | 510 | volume | cc |
| eevee_volume.hh | 226 | volume | hh |
| eevee_volume_shared.hh | 65 | volume | hh |
| shaders/eevee_ltc_lib.bsl.hh | 434 | ltc | lib |
| shaders/eevee_ltc_lut_lib.bsl.hh | 204 | ltc | lib |
| shaders/eevee_subsurface.bsl.hh | 293 | subsurface | lib |
| shaders/eevee_subsurface_lib.bsl.hh | 35 | subsurface | lib |
| shaders/eevee_volume.bsl.hh | 453 | volume | vertex+fragment |
| shaders/eevee_volume_lib.bsl.hh | 266 | volume | lib |

### 线6 胶片/后期/采样/AO（41 文件 / 11857 行）

| 文件 | 行 | 模块/域 | 类型/stage |
|---|---:|---|---|
| eevee_ambient_occlusion.cc | 107 | ambient_occlusion | cc |
| eevee_ambient_occlusion.hh | 57 | ambient_occlusion | hh |
| eevee_cryptomatte.cc | 142 | cryptomatte | cc |
| eevee_cryptomatte.hh | 80 | cryptomatte | hh |
| eevee_depth_of_field.cc | 805 | depth_of_field | cc |
| eevee_depth_of_field.hh | 220 | depth_of_field | hh |
| eevee_depth_of_field_shared.hh | 118 | depth_of_field | hh |
| eevee_film.cc | 1164 | film | cc |
| eevee_film.hh | 422 | film | hh |
| eevee_film_shared.hh | 163 | film | hh |
| eevee_hizbuffer.cc | 133 | hizbuffer | cc |
| eevee_hizbuffer.hh | 136 | hizbuffer | hh |
| eevee_hizbuffer_shared.hh | 28 | hizbuffer | hh |
| eevee_motion_blur.cc | 271 | motion_blur | cc |
| eevee_motion_blur.hh | 136 | motion_blur | hh |
| eevee_motion_blur_shared.hh | 51 | motion_blur | hh |
| eevee_sampling.cc | 461 | sampling | cc |
| eevee_sampling.hh | 282 | sampling | hh |
| eevee_sampling_shared.hh | 87 | sampling | hh |
| eevee_velocity.cc | 470 | velocity | cc |
| eevee_velocity.hh | 192 | velocity | hh |
| eevee_velocity_shared.hh | 63 | velocity | hh |
| shaders/eevee_cryptomatte.bsl.hh | 119 | cryptomatte | lib |
| shaders/eevee_cryptomatte_sort.bsl.hh | 95 | cryptomatte | lib |
| shaders/eevee_depth_of_field_accumulator.bsl.hh | 757 | depth_of_field | lib |
| shaders/eevee_depth_of_field_bokeh_lut.bsl.hh | 77 | depth_of_field | lib |
| shaders/eevee_depth_of_field_filter.bsl.hh | 188 | depth_of_field | lib |
| shaders/eevee_depth_of_field_gather.bsl.hh | 246 | depth_of_field | lib |
| shaders/eevee_depth_of_field_lib.bsl.hh | 335 | depth_of_field | lib |
| shaders/eevee_depth_of_field_resolve.bsl.hh | 268 | depth_of_field | lib |
| shaders/eevee_depth_of_field_scatter.bsl.hh | 160 | depth_of_field | vertex+fragment |
| shaders/eevee_depth_of_field_setup.bsl.hh | 821 | depth_of_field | lib |
| shaders/eevee_depth_of_field_tiles.bsl.hh | 229 | depth_of_field | lib |
| shaders/eevee_film.bsl.hh | 1564 | film | vertex+fragment |
| shaders/eevee_filter.bsl.hh | 66 | filter | lib |
| shaders/eevee_hiz.bsl.hh | 39 | hiz | lib |
| shaders/eevee_hiz_update.bsl.hh | 227 | hiz | lib |
| shaders/eevee_motion_blur.bsl.hh | 603 | motion_blur | lib |
| shaders/eevee_reverse_z_lib.bsl.hh | 35 | reverse_z | lib |
| shaders/eevee_sampling_lib.bsl.hh | 49 | sampling | lib |
| shaders/eevee_velocity.bsl.hh | 391 | velocity | lib |

### 线7 延迟管线/GBuffer/shader 宿主（38 文件 / 11633 行）

| 文件 | 行 | 模块/域 | 类型/stage |
|---|---:|---|---|
| eevee_gbuffer.hh | 254 | gbuffer | hh |
| eevee_pipeline.cc | 1786 | pipeline | cc |
| eevee_pipeline.hh | 991 | pipeline | hh |
| eevee_renderbuffers.cc | 172 | renderbuffers | cc |
| eevee_renderbuffers.hh | 88 | renderbuffers | hh |
| eevee_renderbuffers_shared.hh | 69 | renderbuffers | hh |
| eevee_shader.cc | 1935 | shader | cc |
| eevee_shader.hh | 308 | shader | hh |
| shaders/CMakeLists.txt | 39 | shader-host | build/lint |
| shaders/bsl_shader_linting.cc | 138 | shader-host | build/lint |
| shaders/eevee_deferred_combine.bsl.hh | 329 | deferred | vertex |
| shaders/eevee_deferred_eval.bsl.hh | 629 | deferred | vertex |
| shaders/eevee_deferred_thickness_amend.bsl.hh | 174 | deferred | vertex+fragment |
| shaders/eevee_deferred_tile_classify.bsl.hh | 72 | deferred | vertex+fragment |
| shaders/eevee_forward_lib.bsl.hh | 197 | forward | lib |
| shaders/eevee_forward_resolve.bsl.hh | 85 | forward | vertex+fragment |
| shaders/eevee_gbuffer_read.bsl.hh | 225 | gbuffer | lib |
| shaders/eevee_gbuffer_types.bsl.hh | 684 | gbuffer | lib |
| shaders/eevee_gbuffer_write.bsl.hh | 406 | gbuffer | lib |
| shaders/eevee_occupancy_convert.bsl.hh | 123 | occupancy | vertex |
| shaders/eevee_occupancy_lib.bsl.hh | 181 | occupancy | lib |
| shaders/eevee_pipeline.bsl.hh | 44 | pipeline | lib |
| shaders/eevee_renderpass.bsl.hh | 48 | renderpass | lib |
| shaders/eevee_renderpass_clear.bsl.hh | 64 | renderpass | vertex+fragment |
| shaders/eevee_surf_capture.bsl.hh | 117 | surf | fragment |
| shaders/eevee_surf_common.bsl.hh | 197 | surf | lib |
| shaders/eevee_surf_deferred.bsl.hh | 336 | surf | fragment |
| shaders/eevee_surf_depth.bsl.hh | 163 | surf | fragment |
| shaders/eevee_surf_forward.bsl.hh | 175 | surf | fragment |
| shaders/eevee_surf_occupancy.bsl.hh | 95 | surf | fragment |
| shaders/eevee_surf_shadow.bsl.hh | 148 | surf | fragment |
| shaders/eevee_surf_volume.bsl.hh | 200 | surf | fragment |
| shaders/eevee_surf_world.bsl.hh | 100 | surf | fragment |
| shaders/eevee_test_fast_gi.bsl.hh | 52 | test | lib |
| shaders/eevee_test_gbuffer_closure.bsl.hh | 350 | test | lib |
| shaders/eevee_test_gbuffer_normal.bsl.hh | 208 | test | lib |
| shaders/eevee_test_occupancy.bsl.hh | 119 | test | lib |
| shaders/eevee_test_shadow.bsl.hh | 332 | test | lib |

线8：无上游文件（见 8 线映射注）。
