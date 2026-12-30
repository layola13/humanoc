# 线 6 台账：眼球 / 面部 / 唇齿（P0 取/舍 + P1 转写）

> 参考：humanoit `b802c2a`，只读 `src/{portrait,head,lips}/` 学算法与
> 参数组织（MIT，Rattle 重实现）。资产与固定拓扑索引不拿（见舍弃）。
> 产出只写 `crates/hb_plugins_eye/` 与本文件；未运行 git、未编译、
> 未运行参考代码。阶段：P0+P1（广度转写），P2 差分扫描未开始。
>
> **口径变更（2026-12-30，见 AGENTS.md「人模口径」）**：
> 整身一张皮、禁止切 / CSG、五官在皮上（morph + 纹理），
> 独立元件仅眼球 / 牙 / 头发三类。本线眼球算法归眼球
> 槽位；面部 / 唇 / 眉肌 / 颊等参数的落点是皮面 morph
> 权重 / delta 或纹理，不生成独立五官部件、不设五官槽位。

## P0 盘点（分母）

| 源目录 | JS 文件 | JS 行数 | 其它 |
|---|---:|---:|---|
| `src/portrait/` | 78 | 11,673 | creator-character-data.json（资产数据，舍） |
| `src/head/` | 56 | 6,680 | `tissue/` 6 文件 956 行（见舍/缓） |
| `src/lips/` | 17 | 2,096 | 3 个 .css（UI，舍） |
| 合计 | 151 | 20,449 | |

## 取（P1 已转写，19 文件 / 2,644 行源 → 参数与算法）

| 源文件 | 行 | 取什么 | 落点 |
|---|---:|---|---|
| portrait/eye-defaults.js | 65 | 四层限值/重置/12 预设/材质常数 | eye_params.rt |
| portrait/eye-settings.js | 78 | 程序化字段/光学键/双侧覆盖组织 | eye_params.rt |
| portrait/complexion.js | 189 | 仅 Eyes 组 8 控件（其余皮肤归线 7） | eye_params.rt |
| portrait/eye-motion.js | 98 | 扫视/微扫视/眨眼/hippus/眼睑跟随全常数 | eye_motion.rt |
| portrait/iris.js | 291 | stroma 9 通道系数/瞳孔响应/血管/半径公式 | iris_procedural.rt |
| portrait/sclera.js | 155 | 巩膜噪声八度/着色/壳尺寸 | iris_procedural.rt |
| portrait/cornea.js | 358 | 仅光学常数与组织（Three.js shader 舍，映射 bob 材质） | iris_procedural.rt |
| portrait/eye-atlas.js | 207 | 仅 tile 尺寸/烘焙组织（图集资产舍） | iris_procedural.rt |
| portrait/iris-fibres.js | 128 | 仅 fibre field 尺寸组织 | iris_procedural.rt |
| portrait/iris-palette.js | 41 | 仅调色板尺寸组织 | iris_procedural.rt |
| head/ocular.js | 108 | 眼周 16 控件/眼球平移增益（场权重绑定基模） | face_params.rt |
| head/lip-shape.js | 126 | 唇剖面 13 场 pad 系数/限幅/截面门控（rim 索引舍） | face_params.rt |
| head/catalog.js | 137 | 比例 37/表情 29/齿模式组织（顶点索引舍） | face_params.rt |
| head/jaw.js | 91 | 颌结构 6 参（关节索引舍） | face_params.rt |
| head/teeth.js | 29 | 齿权重 23 槽组织 | face_params.rt |
| head/dental-color.js | 41 | 牙龈/牙菌斑风险场/美白 | face_params.rt |
| head/anatomy.js | 257 | 解剖 106 场 id/分组（模板坐标舍） | face_params.rt |
| head/brow-muscles.js | 135 | 眉肌 6 组组织 | face_params.rt |
| head/cheek-volume.js | 110 | 颊容积 4 控件 | face_params.rt |

## 缓（P2/深度，未转写，登记不假装）

- 眼几何与贴图烘焙：portrait/eyes.js、lid-surface.js、periocular.js、
  eye-graph.js、eye-materials.js、creator-eyes.js、paint-eyes.js、
  eye-accessories.js、lash-*（睫毛归 groom 承载，线 7 协调）。
- 面部求解：head/{rig,coupling,smile,lip-contact,landmarks,regions,
  sculpt,relax,smoothing,fairing,identity,face-donor,projection,
  picking,performance,precision,support,weld,neck,archive,library,
  catalog 其余,handle-math,part-offsets,eye-migration,lash-guides,
  brow-muscles 力学,tissue/}——依赖 mpfb 基模与线 4/5 接口，P1 只
  落参数组织，求解器待接口裁决。
- 齿列几何：head/{dentition,dental-*,occlusal,occlusion,gingival-
  contact,oral-placement,tongue-fit}、portrait/dentition.js、
  oral-aperture.js、vermilion.js、lip-relief.js。
- 唇拟合：lips/{fit,fit-projection,surface,detect,registration,
  recipe,map,seam,export,preview,portrait,nano}——照片拟合管线，
  参数组织已由 lip profile 覆盖，拟合算法 P2 再议。

## 舍（显式登记）

- 全部角色资产、图集/贴图数据、creator-character-data.json、
  head/tissue/atlas（固定拓扑/模板数据）。
- 固定拓扑索引：catalog 顶点号、lipRims 顶点环、jaw 关节号、
  ocular 关节区间、surface follower 顶点号等一律不拿；字段改由
  基模坐标/权重绑定（线 5）。
- Three.js 材质节点与 GLSL（cornea/lid/lip/aperture shader）：
  映射到 bob 材质/sidecar 标量，不直译。
- anime-*（动漫风）、hair/beard/brows/fiber-*/groom/facial-*
  （线 7）、makeup/paint-skin/paint-lips/complexion 其余（线 7）、
  lips/{dialog,panel,trace-editor,library*} 与全部 .css（编辑器 UI，
  线 8 学组织）。

## P1 产出计数（crates/hb_plugins_eye/）

| 文件 | 行 | 内容 |
|---|---:|---|
| src/lib.rt | 51 | 插件描述符/模块声明 |
| src/scalar.rt | 182 | Real/sat/lerp/smooth/bell/LCG/Invalid |
| src/eye_params.rt | 279 | 眼球四层+程序化参数清单宏 |
| src/iris_procedural.rt | 290 | 虹膜 stroma/巩膜血管/瞳孔/球面 UV |
| src/eye_motion.rt | 331 | FixedUpdate 眼动+辐辏+眼睑跟随 |
| src/face_params.rt | 573 | 面部/唇/齿参数组织+唇场求值 |
| src/selftest.rt | 145 | 自测与负向探针 |
| 合计 | 1,851 | 单文件均 ≤1000（AGENTS.md），全 Rattle，无 Python，禁反射 |

参数清单计数（清单宏单一数据源，key 全局无重复）：

- 眼球四层 20（Iris 12 / Pupil 2 / Cornea 2 / Sclera 4）+ 非标量
  颜色/图案/混合 8 项 + 12 预设行 + 材质常数 4。
- 程序化虹膜 16 标量 + 2 颜色 + 光学键 3。
- 面部 232：比例 37 / 表情 29 / 眼周 16 / 眉肌 6 / 颊 4 /
  唇剖面 13 / 颌 6 / 齿 12 / 牙色 3 / 解剖 106。
- 合计注册参数 268（20+16+232）。

眼动补辐辏（参考所无）：`vergence_channel(ipd_mm, distance_m)` =
atan((ipd/2)/distance) 换算通道单位，左眼 +、右眼 −，叠加 authored
convergence；无穷远为 0，坏输入（距离≤0、ipd≤0、NaN）大声失败。

## 残余 / blocked / 待裁决

- 未编译（任务禁令）：Rattle 语法按 slabob `src/*.rt` 形态书写，
  证明债与编译验证归 P3；宏展开未抽查。
- 眼动通道单位→弧度换算 `VERGENCE_CHANNEL_PER_RAD = 1.0` 为估值，
  待线 4 rig 通道标定后钉死。
- stroma 噪声表由 LCG 重建（256 格），与参考 65536 格表的逐值
  一致性未验（P2 差分项）；通道系数已逐项转写。
- 面部/唇齿求解器（缓列表）依赖线 4/5 基模接口，未落码不计数。
- 与 bob 重叠：材质/贴图烘焙不重抄，只出标量场（线 8 挂载）。

## P2 扫描不同（本轮，未编译、未 commit）

对照 humanoit 已取源文件逐项复核（学算法、不拿资产/固定索引）：
眼四层限值/重置/12 预设/材质常数、程序化 16+2 颜色+光学键 3、
眼动全常数与 lid 跟随、唇剖面 13 场与限幅分组、比例 37 /
表情 29 / 眼周 16 增益、颊 4、颌 6、齿槽位布局、牙菌斑风险场、
巩膜八度/壳尺寸、atlas/fibre/palette 尺寸——复核一致。
注册键 268 唯一无重复。真差异已修（本线口径）：

1. iris stroma 前三通道系数原为自创近似，改源公式：
   light=.97+pigment+.24·ridge、amber=sat(.42−.88·band+
   .26·n(q,31,3r)+.14·bundles)、relief=.44+.28·ridge。
2. StromaNoise 原 256 格表且角度索引不包裹（turn 0/1 接缝
   不连续）；改源 65,536 格 LCG 表（hb_math Rng 常数与源
   random 一致）+ 索引 mod count 包裹。自测钉周期性。
   原「逐值一致性未验」残余由此关闭（同种子同流）。
3. globe_uv 原公式自创（cap 内外都错）；改源公式：cap 内
   平面比、cap 外切线匹配曲线、轴上点 (1,0.5)。
4. sclera_tint 新增：源 tint=shade+.06·sat(通道)，原只有
   shade 半成品。pupil_light_response 范围注释修正
   （因子 (−2,1]，原写 −1..1）。
5. eye_motion：authored_convergence 非有限原 NaN 污染帧，
   现大声失败；pointer 校验移到时钟推进前，失败步不改状态。
6. face anatomy 组名：archCant 实属 Skeleton、brow/hair
   21 行实属 Brows（原全写 Lips），已改。anatomy 106 id 集
   与源行集一致。
7. 眉肌计数口径：6 组但 11 通道（5 组双侧+procerus 不
   配对），新增 BROW_MUSCLE_CHANNEL_COUNT=11 并注明不得
   按侧复制 procerus。注册参数总数仍 268（组口径）。
8. tooth_weights 新增 explicit variant 保留路径
   `tooth_weights_with_variant`（源 legacy 显式选择钉单
   archetype 槽，原被静默 cross-fade）。
9. lip_section 负 x（带符号坐标误传）原静默算错侧，现
   门控返回 None。

重分类 / blocked（不假修）：
- scalar.rt 已不在本 crate（合并入 hb_math::scalar，其他线
  动作）；P1 产出表该行过期，本 crate 现 6 文件、合计
  1,765 行（lib 50 / eye_params 279 / iris 318 / eye_motion
  339 / face_params 616 / selftest 163），均 ≤1000。
- support controls 其余 34 个（Skeleton 21+Tissue 13）未
  注册，维持「缓」登记；archCant 单个已在 anatomy 内
  （组 Skeleton），不代表 support 已覆盖。
- VERGENCE_CHANNEL_PER_RAD=1.0 估值不变，待线 4 标定。
- 缓/舍清单不变（眼几何烘焙、面部求解器、齿列几何、唇
  拟合、资产/固定索引/Three.js shader）。
- 自测 check 调用现 43 处（P3 跑，未编译）。

## P2 第二轮（中途改打法，记到当前为止；未编译、未 commit）

用户改打法（AGENTS.md 169a69a 起：不用扫描、直接写编测）后停开
新扫描项，在途修复收尾。编译/测试由协调者统一串行做，本线未跑。
本轮已落码（真差异/未覆盖算法，独立口径）：

1. eye_params：共享值+左右覆盖组织（paintEye/eyeLook/
   applyMaterialPreset 语义）——paint both 只清该字段双侧覆盖、
   保留其它不对称；paint side 只写该侧；preset 应用左为共享、
   右仅差异处覆盖且先全校验后变异；颜色 >0xFFFFFF、未知 side
   大声失败；预设 format 双标签 + 名字 72 截断（UTF-16 vs
   Unicode scalar 差异登记）。
2. iris_procedural：pattern seed 派生（0 保模板、非零
   side+seed*7919）、rotation 整列移位 round(1024·deg/360)、
   径向重映射 r=sat((d-pupil)/(1-pupil)) 与 d>1.09 跳过界、
   Relief 滑杆真消费（relief alpha 编码，原注册但死）、
   虹膜 RGB 合成（瞳孔底色/色素系数/rim 增量）、巩膜底色、
   血管 taper/alpha 与 6.21..14.5mm 界、瞳孔响应 fidelity
   门控 + dilation 反解 0.75/(1-target)、sclera tint 门控
   （custom 胜出/无 fidelity 或无肤色为白，原无门控）。
3. iris_procedural 补组织：palette 7 色标采样公式、fibre
   9 图案表（seed/bundles/collar/depth/furrows/curl/contrast）
   + 32768 表纤维噪声与 tissue 采样（图案号越界大声失败）、
   atlas 标量（circle/瞳孔半径/边缘 legacy+fidelity/瞳孔洞/
   irritation/relief strength 门控）、cornea 光学标量（IOR
   1.336/1.41、chamber 1.05+3.1·depth、gloss、fresnel、
   portable roughness/clearcoat/transmission/mask 双通道）、
   巩膜壳 RGB 合成、泪膜法线八度与编码。
4. face_params：牙色全 RGB（负美白变暗、正美白去饱和+增亮、
   牙龈 tint 双向、plaque fidelity 膜色；原 whiten_shade 标量
   近似已注明）、philtrumSlope <-65 渐近限幅、表情预设 9 行、
   退休身份预设 7 行（稀疏比例滑杆）、眉肌可用上限
   （blink 门控 orbital ring）+ 求解迭代/刚度常数。

负向探针（selftest check 43→88 处，含循环内）：左右独立
（paint both 不清其它不对称、左不漏右）、范围/颜色/side
失败、seed/rotation 边界（0.1° 仍 0 列、360° 回 0）、
Relief 0 时 alpha=128、tint 门控、fibre 图案 0/10 失败、
纤维场周期性、负美白变暗、philtrum 限幅界、blink 门控、
同种子眼动 240 步逐帧确定性。辐辏探针沿第一轮。

计数：注册参数仍 268（本轮无新增注册项，预设/图案为数据表
不计入）；本 crate 6 文件 2,752 行（lib 51 / eye_params 453 /
iris 763 / eye_motion 340 / face_params 866 / selftest 279），
均 ≤1000。

未开/未完（停开新项，未假装）：眼周 ocular 场权重与位移、
颌场、颊容积求解、ageFolds 场、anatomy 特殊场
（cheekCurve/jawBorder/neckTaper/socket mask）、眉肌纤维求解
本体、lid 通道缺席掩码——均已识别为未覆盖，待新打法下
写编测小节逐个落。缓/舍清单与 VERGENCE_CHANNEL_PER_RAD
估值不变。回退风险：新代码未编译，语法/类型问题靠协调者
串行编译暴露；已一致项未改语义（whiten_shade 仅注释、
sclera_tint 本体未动、门控为新增函数）。

## lid 通道缺席掩码（本节，未编译、未 commit）

二选一取 lid 缺席掩码：ocular 场权重/位移依赖基模坐标/权重
绑定（线 5 接口），不自包含，维持未覆盖登记；lid 缺席是
eyeChannels 的纯标量门控，自包含。学算法/参数组织，不拿资产/
固定索引；rig 通道名 stem（`eye<stem><L|R>`）为组织转写，
rig 实际命名由线 4/5 绑定，改名时用 with/without/from_stem
构建掩码，不依赖名字解析。

落码（eye_motion.rt，lid_channels 改委托 all() 保等价）：

- `lid_channel_list!` X-macro 单源 12 通道（序同参考 lookup
  表与 LidBase 字段）：LookLeft/LookRight/LookDown/LookUp/
  Blink/Widen/Relax/LowerLidUp/CheekRaise/SquintInner/
  UpperLidUp/LowerLidDown；生成 LidChannel/LID_CHANNELS/
  LID_CHANNEL_STEMS/LID_CHANNEL_COUNT=12、stem/bit/from_stem
  （未知 stem 大声失败）。
- `LidChannelMask`（按眼，左右可不对称）：all/none/with/
  without/contains/present_count/from_rig_names（精确匹配
  `eye<stem><L|R>`；异侧/无后缀/长侧名/错大小写/未知名字
  均算缺席，重复幂等，同参考 indexOf 语义）。
- `lid_channels_masked` + `lid_pair_channels_masked`，语义
  逐条对参考：steer 对（左右/上下）任一缺席整对不写；
  Blink 缺席时 open=1（非 1−base.blink）且 Blink 槽不写；
  cheek/squint/lower-lid gather 与 widen/relax/upper/lower
  handoff 逐通道门控，handoff 仍用 frame.blink（与 Blink
  通道在否无关）；缺席通道输出保留 authored base 原值。
  系数提为常数：gaze drop .055、gather .12/.09/.16。
- lib.rt systems 登记 lid_channels_masked。

探针（selftest check 88→121 处，+33）：通道数/stem/未知
stem 失败、all/none/with/without 幂等、名字构建左右不对称
与四类近失、all()≡lid_channels、none()≡base 原样、steer
对原子（缺右冻左右、缺上冻上下）、Blink 缺席 open=1 数值
（look_right .2 vs 在席 .04、cheek .12 vs .024）+槽不写+
handoff 照常、逐通道门控（缺席 cheek/widen/lower-lid 保
authored、在席 relax/squint 照常）、双侧掩码不对称。

计数：注册参数仍 268（lid 通道是 rig 通道非滑杆，不计入；
通道表 12/眼）；本 crate 6 文件 3,066 行（lib 52 /
eye_params 453 / iris 763 / eye_motion 540 / face_params 866 /
selftest 392），均 ≤1000。本节 +314 行（eye_motion +200、
selftest +113、lib +1）。

残余：未编译（任务禁令），语法/类型靠协调者串行编译暴露；
ocular 场权重与位移、颌场、颊容积求解、ageFolds、anatomy
特殊场、眉肌纤维求解本体仍未覆盖；VERGENCE_CHANNEL_PER_RAD
估值与缓/舍清单不变。lid 缺席掩码自未覆盖清单移除。

## ageFolds 标量组织（本节，未编译、未 commit）

二选一取 ageFolds：眉肌上限（brow_available）已落、纤维求解
本体依赖 rig landmark 列不自包含；ageFolds 是 head/anatomy.js
纯标量场，自包含。学算法/参数组织，不拿资产/固定索引；
坐标 mm 校准中性帧（x 横向带符号、内部折 |x| 同参考解剖层，
y 眼线起、z 向前），基模绑定与逆 fit 变换归领域线。

落码（新文件 src/age_folds.rt 语义拆分——塞进 face_params
会破 1000 行上限；lib.rt 登记模块与 system）：

- `age_fold_components!` X-macro 单源 5 分量（forehead/
  frown/smile/corner/outerEye）→ AgeFoldComponent/KEYS/
  COUNT=5、key/from_key（未知键大声失败）。
- `age_fold_groove(d)`=.42·bell((d−4)/4)−bell(d/2.4)：d=0
  深窄沟 + 4mm 外侧配对脊，逐字转写。
- `age_folds(x,y,z)`→AgeFoldSample（分量已含门控、和=total，
  单位权重 mm）：额三线随眉曲线（.85/.74/.52、z 与横向门）、
  眉间 frown .78、鼻唇 smile 1.93、口角 corner 1.51（三者
  共用正面门 ease((z−95)/16)）、外眼 outerEye .76/.51 双沟
  （横向/深度三门）。系数与曲线逐项对源。
- `age_fold_guard`：解剖层掩码同源——z<0 或 y∉[−155,130]
  为零、眼窝椭球排除、深度与下脸淡出（避眼睑缘/口内/鼻孔）。
- `age_fold_weight` = controlValue 限幅 ±100；
  `age_fold_apply_z(weight,x,y,z)` = 场×掩码×权重（参考
  apply 乘积，0.001 与逆 fit 变换前，slider-mm），非有限
  权重/坐标大声失败。权重是派生量非注册滑杆：参考
  character/age.js 给 100·max(0,age amount)（年轻不反转）、
  双侧共用一权重，年龄层本身不在本线。

探针（selftest check 121→158 处，+37）：分量数/键/未知键
失败、groove 沟心 −0.84549063/脊 +0.35782348/远场零、五族
沟心数值（额 −0.6859、frown −0.6595、smile −1.6318、corner
−1.2767、outer −0.6426，独立 awk 复算钉值）、分量和=total、
get()、左右对称、正面门/额深度门关闭、guard 眼窝心零/额
全通/界外零/左右对称、权重限幅、零权重恒等、负权重反转、
超限不超冲、眼窝点任意权重零、NaN/∞ 权重与坐标失败。

计数：注册参数仍 268（ageFolds 派生权重非滑杆，不计入；
分量表 5）；本 crate 7 文件 3,309 行（age_folds 163 /
eye_motion 540 / eye_params 453 / face_params 866 / iris 763 /
lib 54 / selftest 470），均 ≤1000。本节 +243 行（age_folds
+163、selftest +78、lib +2；face_params 未动）。

残余：未编译（任务禁令），语法/类型靠协调者串行编译暴露；
ocular 场权重与位移、颌场、颊容积求解、anatomy 特殊场
（cheekCurve/jawBorder/neckTaper/socket mask 本体）、眉肌
纤维求解本体仍未覆盖；age 年龄层（age amount/tissue/shape
偏移）归 character 线，本节只落场与权重限幅；
VERGENCE_CHANNEL_PER_RAD 估值与缓/舍清单不变。ageFolds
自未覆盖清单移除。
