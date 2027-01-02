# 线 7：头发 / 服装 / 皮肤 / 动态 — 取/舍清单与台账

阶段：P0 盘点 + P1 转写（广度优先）。未编译、未运行参考代码、未动 git。
许可：humanoit MIT 代码只学组织与算法，Rattle 重实现；资产、固定拓扑
索引、SAFE-Hair 等受限数据一律不拿（COPYPLAN §0/线 7）。

## P0 盘点（源：`~/workspace/refs/humanoit/src/`，实际目录为准）

| 源目录 | 文件数 | 行数 | 取 | 舍 / 后置 |
|---|---:|---:|---|---|
| hair-studio/（含 locks/ design/） | 132 | 21,266 | guides→lock→strand 数据模型、schema 范围、预算、verlet 动态核 | cards/optics/render shader（bob 侧）、浏览器 worker、SAFE-Hair、资产、编辑器面板 |
| clothing/（含 night/） | 173 | 30,619 | mhclo 式贴合、模板注册表、ease 标量规则 | 版型/布料登记后置（见下）、night/ 具体款式几何（资产性）、shader GLSL、面板 |
| wardrobe/ | 7 | 1,185 | ease 概念、textile 材质标量 | tailor/wrap/satin 求解后置、Three.js 几何/纹理生成 |
| skin/ | 28 | 2,945 | 103 标量参数清单、色阶、finish 预设、校验语义 | 光谱/扩散求解、微观 relief 生成、贴图烘焙、面板、creator-presets.json 资产 |
| dynamics/ | 44 | 5,495 | profile 参数清单与钳制语义 | 软组织/足部/手掌求解（归线 4/5 身体动态）、接触求解 |
| skirt/ | 2 | 409 | 裙摆 = 链环概念（verlet 链承载） | waist fit basis 随后置布料 |
| 合计 | 386 | 61,919 | | |

与 bob 重叠：bob 已有 fur/coat、材质、渲染、蒙皮——不重抄；本线只交
参数面与数据模型，Extract 时映射到 bob 材质/几何（线 8）。

## P1 转写落码（全 Rattle、无 Python、禁反射、单文件 ≤2000 行）

目标 crate 按任务指定为 `hb_plugins_hair` / `hb_plugins_clothing` /
`hb_plugins_material`（COPYPLAN 原写 `hb_plugins/{hair,clothing,material}`，
命名差异上报主线裁决）。三 crate 各自自带 `scalar.rt`（MaybeNan 版
Real + V3，仿 slabob real.rt/math.rt 组织）；hb_math 是 f32 组件层，
本线 f64 几何/参数层与之在 Extract 转换，不重复抄 bob 数学。

### crates/hb_plugins_clothing/（752 行）
- `src/mhclo.rt`（298）：mhclo 式贴合先行。Anchor = 身体三角 +
  重心权重 + 三角局部系（切/副切/法）偏移；最近三角绑定
  （Ericson closest-point）、重姿应用、delete-verts 隐藏掩码、
  ease_limit 标量规则（wardrobe/ease.js 的 0.32×gap、地板 0.16mm）。
  学 clothing/fitted.js + fitted-grip.js 的最近壳面/重心组织。
- `src/garment.rt`（225）：服装模板 X-macro 注册表 15 条
  （slot/surface/fabric/fit，definitions.js 组织）；版型布料后置
  登记表 23 条（源模块/角色/前置门）；dynamics profile 参数清单
  16 标量 + 4 开关与钳制语义（dynamics/engine.js）。
- `src/lib.rt`（90）：selftest + 负向探针（空身体、NaN、delete 越界、
  未知动态参数、绑定-应用往返）。

### crates/hb_plugins_hair/（892 行）
- `src/groom.rt`（446）：guides→lock→strand 数据模型。Family 9+1、
  Fringe/Tuck、Region 分类（curves.js 阈值）、Curl 全字段与
  schema.js 范围、Guide/Lock/Strand、GroomSettings 默认值
  （curves.js settings）、名字规则、弧长重采样（24 点/guide）、
  splitmix64 确定性 strand 生成（椭圆截面偏移、梢部收拢、frizz）、
  预算 149k/249k 超限大声失败。
- `src/dynamics.rt`（187）：verlet 链（发丝/裙摆共用）、距离约束
  迭代、pin、固定 dt 校验；动态标量清单宏 7 条。
- `src/lib.rt`（120）：selftest + 负向探针（reference 无 lock、
  宽度越界、预算超限、dt=0、确定性生成）。

### crates/hb_plugins_material/（622 行）
- `src/skin_params.rt`（270）：程序化皮肤标量清单宏。103 条 =
  parameters.js 66 + identity.js 37（identity 图案 7 + 8 局部
  accent×3 + 雀斑色 6），含组/标签/默认/范围/步长/单位/整数标记；
  宏生成枚举 + 描述表 + 计数；严格校验（未知/NaN/越界/分数索引
  大声失败）与宽松 live read（钳制+取整）双语义；16 级色阶；
  7 个 finish 预设稀疏覆盖。
- `src/material_params.rt`（112）：头发/布料/皮肤通道标量清单宏
  20 条（schema.js 设计标量、wardrobe textile 默认值、satin 覆盖）。
- `src/lib.rt`（101）：selftest + 负向探针（计数=103、默认值全过
  严格校验、枚举/表一致、finish 预设合法性）。

## 台账（口径：源文件为分母，不跨线求和）

- 源条目总数：386 文件 / 61,919 行。
- P1 已转写（语义落码）：mhclo 贴合、groom 数据模型+生成、verlet
  动态核、皮肤 103 参数、材质 20 参数、服装模板 15、动态 profile
  16+4 —— 对应源文件约 12 个核心文件（fitted/fitted-grip/ease/
  definitions/engine/schema/curves/strand-budget/parameters/identity/
  core(textile 部分)/dynamics+skirt 概念）。
- 登记后置（blocked，注明门）：版型布料 23 模块（garment.rt 登记表，
  PLAN P4）；头发 cards/optics/render/contact/worker；皮肤光谱求解/
  relief/烘焙；dynamics 软组织求解（线 4/5）。其余源文件多为编辑器
  面板、具体款式几何、浏览器求解细节——按 COPYPLAN 舍，P2 扫描时
  逐文件归类复核，不在此冒充已清。
- 真差异 / 回退：P2 未开始，均为 0（未扫，不等于无差异）。
- 「抄完」≠「一致」≠「能跑」：本轮只交 P0 清单 + P1 落码；
  未编译（任务禁令），selftest 未运行，P3 再验。

## 接口上报主线
1. crate 命名：任务指定 `hb_plugins_hair/clothing/material`，与
   COPYPLAN `hb_plugins/{hair,clothing,material}` 及 PLAN 的
   `hb_plugins/src/{hair,clothing,material}.rt` 三处不一致，请裁决。
2. `scalar.rt` 三份重复（每 crate 一份）：待 hb_math/hb_domain 定型
   后合并为共享几何层，或接受插件自带。
3. BodyMesh 为本线临时类型，待线 5 基模类型落地后替换；拓扑版本
   锁定（mpfb-base/1）校验归线 3/5。
4. 皮肤/材质参数如何进线 3 参数注册表（清单宏跨 crate 限制，
   PLAN 已注：注册宏与清单同 crate）——本线清单已是单一数据源，
   注册表侧消费描述表即可。

## P2 扫描不同（2026-12-29，未编译、未 commit）

对照 refs/humanoit 只读源逐项核 P1 落码；P0 盘点数复核无误
（386 文件 / 61,919 行）。真差异已修、重分类/blocked 登记如下，
各口径分开报，不跨线求和。

### 真差异（已修，代码内负向探针同步补）
1. 皮肤：单位 ASCII 化（deg/um/x）改回源 °/µm/×；finish 只有数据
   无 applyFinish 规则——补 `apply_skin_finish`（Blood/Oil/Pores/
   Freckles 组重置为覆盖或默认，其余组不动；未知 finish 大声失败，
   源为静默重置）；补源形 `validate_skin_identity_value`（只查
   identity 37 条）。
2. 材质：hairRootLength 单位 mm→%（设计标量 0..100，非每 lock
   0..120mm）；5 个 SkinChannel id 是自创通道名非源控件，注释改明。
3. 头发：validate_groom 原不查 settings 范围、不查 lock 点/宽/深、
   不查 lock 重名——按 curves.js validateGroom 补 settings 全范围
   （density 1..20000、length 35..160、hold 0..98、damping 1..100
   等）、lock 2..64 点与宽深范围、lock 名大小写不敏感唯一；
   valid_name 改 trim 语义（任意首尾空白拒绝）；frizz 振幅由
   frizz%/100 mm 改源式 0.12mm×frizz%×(t+0.24)；补
   `generate_strands_budget` 使 portrait 预算 149k 可用（原只有
   moving 249k）。
4. 动态：DYN_PARAMS 范围纠偏（damping 下限 1、friction 上限 150、
   hold 上限 98，源 validateGroom）；Chain::step 原静默钳制
   damping/stiffness 且不查 gravity/wind/iterations——改大声
   BadParam；注明 +Y up（hb_math 约定，bob Z-up 在 Mount 转换）。
5. 服装贴合：ease_limit 漏源式侧向项——补 `ease_room(gap,d2)` 精确
   式 max(0.00016, 0.32·gap+6·max(0,d2−gap²))，ease_limit 为其
   正对特例；身体顶点 NaN 原被静默跳过（全 NaN 误报 EmptyBody）
   改 NonFiniteVertex；ease 非有限、delete_verts 重复、
   bind_distance 负/非有限均大声失败。
6. 服装模板：slot/fit 多处自创（stocking/ribbon/shirt/dress 等源无
   slot 却填了具体 slot；sweater/jacket 源 fitted:true 填 Pattern；
   skirt/shirt/dress 填 Stretch；suntunic/sunveil draped 填
   Pattern）——加 Slot::Unspecified、FitKind::Fitted/Draped 按源
   slot/legacySlots 与 fitted/stretchFit/draped 标志纠偏；补漏
   custom 模板，注册表 15→16 条。

### 重分类（非真差异，口径纠正）
- validate_skin_value 查全 103 条严于源 validateSkinIdentity
  （只查 identity 37 条、缺键跳过）；read_skin 为平行数组，
  源 keyed map 的「缺键回默认」在此不可表达，长度不符大声失败。
  注释已改明，不冒充源语义。
- clamp_dynamics 未知/非有限大声失败，源 profile() 为回默认/忽略；
  按 AGENTS 不静默降级保留，注释改明。
- 服装模板 16 条只是 definitions.js 手写核心子集；源注册表另 spread
  nightTemplates 26 个具体 night 类型（slot 含 coat/hat/eyes/
  collar/neck/belt）与 jewelry 内容设计——具体款式/资产性，
  登记后置，不计入已转写。
- resample 为弧长重采样通用核，非 curves.js resample（guide 索引
  插值+头皮抬升）；generate_strands 的椭圆截面偏移/梢部收拢/
  thickness/tint 为自创生成模型，非源 children() 分布。形态保留，
  不冒充 1:1。

### Blocked / 后置（登记，不假修）
- designSchema 全表面未落：Groom 缺 name/variation/part/ends/
  lift/wave/period/spread/forward/colors/front/profile/cheek/
  opening/turnIn/tipFullness/width/strandDepth/omit，Guide 缺
  curled/variation，Curl 缺 preset/direction/groups；choices 名称
  与 identity pattern 参数（seed/spacing 等）未落。门：设计导入
  格式定型后整表补。
- strand 偏移仍在世界 x/y 平面，未按中心线切线建标架；spanBudget
  缩放曲线（scale^0.58）未落，只有两档预算常数。
- ease 的 0.055 初始上限与一环压力传播是场运算，随 contact 求解
  后置；mhclo 退化三角仅在为最近时报错，非最近退化面静默跳过
  （真实网格容忍与大声失败的取舍待主线裁决）。
- P1 后置 23 版型布料模块复核：源文件均存在，登记无误，仍后置。
- 未编译（任务禁令）：新增探针均为代码内断言，P3 验证。

## P2 第二轮（2026-12-29，中途改打法停扫）

用户改打法（AGENTS.md 169a69a：不用扫描、直接写直接编译直接
测试）；本轮停开新扫描项，在途修复收尾保完整即停。编译/测试由
协调者统一串行做，本线未编译、未 git。scalar 全程 hb_math
canonical，无自带副本；单文件均 ≤1000 行（groom.rt 757 最长）。

### 已落码真修（仅 groom.rt + hair lib 探针）
1. strand-budget 标量补全：surfaceCount（65%）、firstFiber、
   strandScale（0.28..2.4 钳制）、spanBudget（scale^0.58、上限
   moving 249k）、sameScale（18%）、groups/pixelsPerMetre/
   spatialBend 常数；非有限/负输入大声失败。
2. settings 未覆盖标量补全：renderMode、rootLength 0..120mm
   （默认 0）、rootFeather 1..80（14）、rootFade 0..24（0）、
   strandDepth（65）、strandChroma（0）、tipFullness（0）、
   strandDetail/adaptiveStrands、zones 三区五字段覆盖
   （length/curl/part/volume/hold，validateGroom limits 范围）
   + for_region 合并；for_cut 全 cut 默认（cascade/braid/tail/
   四短发，未知 cut 返回 None 不静默 waves）；retired_cut。
3. 名字规则拆分：schema title（无 trim）与 lock-group/author
   规则（trim+大小写不敏感唯一）原被混用，validate_guide 改
   title；Guide 补 variation/curled 与 authored 默认
   （width18/depth7/weight=width/stagger8）；Region::zone_key。
4. generate_strands 空 locks / per_lock=0 原静默返回空，改
   NoLocks 大声失败。负向探针同步补（预算、cut、title、zone
   越界、零生成）。

### 已扫未落（停扫指令下登记，下轮直接写+编+测，不计已修）
- mhclo：ease_room 无校验版；bandCoordinate/bandEdge、stack 层间
  clearance、grip plan/weight、influence/pullWeight 标量未落。
  （enrichPick 重心 clamp+归一、apply_garment 空 anchors/坏 ease、
  delete_mask 重复已落，见文末小节。）
- 服装模板：coverage/contact/side/slide/geometry/color 字段、
  conflicts/isTop 逻辑、damageHold、night slot 变体未落。
- 头发动态：源 gravity −5、dt=1/120、drag=1−damping·0.006、
  stiffness 为 rest 形变力、XPBD span 1/2/4 compliance、hold
  斜坡、wind 式、4 pass；Chain::step gravity 未查范围、
  damping 下限与参数表不一致、零 rest 长未拒。
- children 生成：clump 因子与根部 .48 斜坡、frizz sin/cos
  x/z 相位式+flyaway 2.6%×3、半径 rng^.55、shade 分布未对齐
  （椭圆截面仍自创，见第一轮重分类）；density 为总量非
  per_lock。
- 材质标量：hairRootLength 应 0/0..120mm（现 32% 混 roots）、
  strandDepth 默认 65（现 50）、tipFullness 默认 0（现 50），
  缺 rootFeather/rootFade/strandChroma；fabric 14 预设表、
  knitCoverage 式、sheenColor 未落。
- 皮肤标量：identity pattern/accent 参数表与 choices 名、
  posed 8 动作设置、skinMotion 四标量、views/validTone/
  libraryId 未落（103 条本体复核无误）。
- author 锁配方校验（点 ±2000、根长 50..150、点距 ≥1mm、
  mirror）与 schema 路径校验是两套，未拆。

### 重分类 / blocked / 回退风险
- 重分类：源 fitted 是身体表面切壳（支撑点重心+法向 offset），
  非最近三角绑定；mhclo 形态为经典 MakeHuman 式，不冒充源
  fitted。design rootLength 上限 100 与 groom 校验 120 并存，
  源内不一致，取 groom 口径并注明。
- Blocked：第一轮后置项不变（designSchema 余部、23 版型布料、
  contact/场运算）；spanBudget 已落，不再 blocked。
- 回退风险：GroomSettings/Guide 加字段，仓内字面量已同步
  （仅 hair lib 一处）；未编译，语法/类型风险待协调者串行
  编译暴露。已一致项（103 皮肤、16 模板、ease 式）未动。

## mhclo 重心 clamp+归一与 apply/delete_mask 校验（2026-12-29，未编译、未 git）

只改 `crates/hb_plugins_clothing/`（mhclo.rt 335→393 行、lib.rt
110→249 行，均 ≤1000）与本台账；hair/material 未动。

### 已落码
1. `normalize_bary`（enrichPick，fitted-grip.js）：最小权重
   < −1e-4 拒绝；各权重 clamp 0..1；除 manhattan 和（clamp 后
   和）。存量 anchor 是 authored/imported 数据、非新鲜
   getBarycoord（源保证和=1），故粗坏大声失败不静默修：非有限、
   权重 < −1e-4、|和−1| > 1e-4 均 BarycentricInvalid；只修
   enrichPick 自身的 epsilon 级 overshoot。无显式上界（min 与
   和约束已界定 ≤1+3e-4）；与旧 validate_anchor 的一处行为
   变化：角点 overshoot（如 1.0002/−0.0001/−0.0001）旧拒、
   现 clamp 归一到角点，与源一致。
2. 接线：fit_anchor 存归一权重；validate_anchor 改走
   normalize_bary；apply_anchor 表面点用归一权重（原用原始
   权重，epsilon 外偏）。
3. apply_garment 守卫对齐 fit_garment：空 anchors →
   EmptyGarment、ease 非有限 → BadEase（前置查，不靠逐 anchor
   触发）、空身体 → EmptyBody（原为 AnchorOutOfRange，更精确）。
   delete_verts 不在此消费，仍由 delete_mask 校验。
4. delete_mask 复用抽出的 validate_delete_verts（fit_garment
   同源）：越界 → DeleteVertOutOfRange、重复 →
   DuplicateDeleteVert（原静默折进 mask）。lib 导出补 Bary /
   normalize_bary / apply_anchor / delete_mask / validate_anchor。

### 负向探针（lib.rt，新增 9，selftest 计数 8→17，未运行）
- bary_clamp_normalized（边 overshoot 归一、角点 clamp 精确）、
  bary_gross_rejected（<−1e-4 / 和 0.6 / 和 1.01 / NaN / Inf）、
  apply_uses_normalized_bary（落点为归一值非原始值）、
  apply_empty_anchors / apply_bad_ease（NaN+Inf）/
  apply_empty_body、delete_mask_duplicate / out_of_range /
  marks_verts（正向 mask [true,false,true]）。

### 计数 / 残余 / 回退风险
- 已扫未落 mhclo 条目本节清 3 项（clamp+归一、apply 空/坏
  ease、delete_mask 重复）；残余不变：ease_room 无校验版、
  bandCoordinate/bandEdge、stack clearance、grip plan/weight、
  influence/pullWeight。其余已扫未落（模板字段、头发动态、
  children、材质/皮肤标量、author 校验）未动。
- 真差异/重分类/blocked：无新增；normalize_bary 的和校验是
  对源的收紧（源输入由 getBarycoord 保证），已在代码注释与
  上文明示，不冒充源语义。
- 回退风险：fit_anchor 现对归一失败大声报错（极瘦三角的
  closest 权重若越 epsilon，原存原始权重、现 fit 期失败）；
  未编译（任务禁令），语法/类型与探针期望值待协调者串行
  编译+测试暴露。已一致项（ease 式、16 模板、103 皮肤）未动。

## 头发动态源参数与 Chain 校验缺口（2026-12-29，未编译、未 git）

只改 `crates/hb_plugins_hair/`（dynamics.rt 206→365 行、lib.rt
209→387 行，均 ≤1000）与本台账；clothing/material 未动。源：
hair-studio/dynamics.js + locks/motion.js + curves.js holds。

### 已落码
1. 源参数常量与公式（dynamics.rt，全部经 DYN_PARAMS 表校验、
   越界/非有限大声 BadParam，不钳制）：GUIDE_DT=1/120、
   LOCK_DT=1/60、SOURCE_GRAVITY=5（源 y=−5）、XPBD_SPANS=[1,2,4]、
   XPBD_PASSES=4；drag_factor=1−damping·(angular?0.0035:0.006)、
   lock_drag_factor=(1−damping·0.005)²、stiffness_force
   （rest 形变力，非角 0.002+s²·0.056+0.002(1−t)，角
   0.0016+s²·0.017+0.006(1−t)）、hold_weight=clamp((t−hold/100)·6)
   斜坡、xpbd_compliance（span1=0.0002，span2/4=(1−s)·0.18+0.002，
   其他 span 拒绝）、wind_accel（x=w(13+5sin(4t+9y))、
   z=4w·sin(6t+0.002·index)）、shake_force（t<1.65
   sin12t·sin(πt/1.65)·29，其后 0，负时拒绝）。
2. DYN_PARAMS 纠偏：gravity 默认 9.81→5.0（源固定 −5，非 9.81；
   0..30 是本 crate 校验包络、非源滑杆，注释明示）、iterations
   默认 3→4（源 XPBD pass 数）。
3. Chain 校验缺口：step 的 gravity 改查表范围 0..30（原只查
   有限）、damping 下限 0→1 与参数表一致（经 checked_param
   同源校验 gravity/stiffness/damping，表与求解器不再漂移）；
   Chain::new 拒绝零/退化 rest 长（新 DynError::ZeroRestLength，
   原约束环静默跳过）；step 前重验公开字段被改坏的状态
   （points<2、prev/pinned/rest_lengths 长度、points/prev 非
   有限、rest 非有限/≤1e-12），且校验在任何 mutation 之前、
   拒绝步不改链。step 速度保留改用源 drag_factor（damping16
   时 0.84→0.904）。

### 负向探针（lib.rt，新增 6 组，selftest 计数 16→22，未运行）
- source_params_values（常数/默认/drag/stiffness/hold/compliance/
  wind/shake 精确值）、source_params_rejected（16 条越界/NaN/
  span3/负时）、chain_build_rejected（零 rest/单点/长度不符/
  NaN 点）、step_params_rejected（gravity −1/31/NaN、damping
  0/101、stiffness −1、wind NaN、iterations 0/17 + 拒绝不
  mutation）、corrupted_state_rejected（rest 改 0、point NaN、
  prev Inf、rest_lengths 截短）、step_uses_source_drag
  （位移 0.01→0.00904 精确钉住源 drag）。

### 计数 / 残余 / 回退风险
- 已扫未落「头发动态」条目本节清：源 gravity/dt/drag/stiffness
  rest 力式/XPBD span compliance/hold 斜坡/wind 式/4 pass
  参数面、Chain gravity 范围、damping 下限不一致、零 rest 长。
- 残余（不冒充已接通）：Chain 约束环仍是 stiffness 松弛式，
  未升级为源 XPBD span1/2/4 求解（需 rest points + 逐站
  hold 权重 + lambda 状态）；stiffness_force/hold_weight/
  wind_accel/shake_force 已落参数面但 Chain 未消费（wind 仍
  由调用方组向量）；dt 未钉死 GUIDE_DT（hem 通用复用，drag
  按 guide 步长、已注释）；angular/inertia 驱动、contact/
  colliders/scalp 投影、lock 求解器本体（mass 斜坡/softness/
  bend/twist/sleep）未落，仅 lock_drag_factor/LOCK_DT。
- 行为变化（有意）：damping=0、gravity 越界、重复点链由
  接受改拒绝；step 轨迹因源 drag 改变；gravity/iterations
  默认值改。仓内 grep 无 hair 外 Chain/DYN_PARAMS 调用方。
- 真差异/重分类/blocked：无新增；gravity 0..30 包络与零
  rest 拒绝是对源的收紧（源静默跳过），已注释明示。
- 回退风险：未编译（任务禁令），语法/类型与探针期望值待
  协调者串行编译+测试暴露。已一致项（groom/103 皮肤/16
  模板/ease 式）未动。

## clothing 裤腿穿模修复（2026-12-30，用户截图）

症状：裤腿前踝开 slit 露皮、两侧垂到脚面如脚蹬、裤脚最低点
z=-0.012 m（地面以下）。根因不在 mhclo 锚点转移（mhclo.rt/
bake.rt 未动），在 hb_cli clothing.rt 的 authored shell 派生：
旧法把 helper-tights 顶点经身体 bbox 归一化（x 跨度由臂展
决定）再最近投影到绑定身体；绑定身体 A 腿距远窄于 base
（踝外侧 |x| 0.183 vs base helper 0.259，映射点落在腿外侧
约 60 mm），最近投影把腿管塌到外侧腿/脚面，前踝无覆盖、
侧面顶点沿脚垂到鞋底。helper 原壳在 base 上前踝本是覆盖的
（各高度带均有前侧顶点），是派生过程弄丢的。

修复（衣物为外加 garment、不入皮；整身一张皮未动）：
1. `SolvedBody::all_pos`（solve_human.rt）：全 19,158 顶点
   morph 后位置（mpfb-base/1 索引、scene 帧）。helper 与身体
   同拓扑同 morph，authored shell 按原顶点索引直取 morph 后
   helper-tights，不再 bbox 归一化/投影塌管；仅 stand-off
   沿最近绑定三角法向钳制 [2,30] mm（clamp 54→17）。
2. 裤脚收口 `clip_hem`：腿管在裤脚平面 z=0.11 m（踝骨上方、
   脚背约 0.07 m 之上，正常裤长）Sutherland-Hodgman 裁剪，
   交点按壳边去重保流形环，solidify 缝合 boundary
   （50→122 边，含两裤脚环）；hem 以下顶点 compact 掉、
   不再带锚点。anchors 2674→2330，hem_cut_tris=864。
3. 负向探针进 clothing-bake（A/B 每 bake 必跑，大声失败）：
   裤脚最低点须在 [0.09,0.14] m；踝上 0.08 m 带内皮肤顶点
   距衣物壳 ≤20 mm 覆盖率须 ≥95%；穿模 signed_min 门槛
   -15 mm 收紧到 -4 mm。selftest 补 check_hem（旧 -0.012 与
   中胫裁剪 0.20 均拒）+ clip_hem 形状/共享交点/空衣物拒。
   实测负向：新 hb_cli bake 旧 fit 直接失败
   `garment hem lowest z=-0.0100 m outside [0.09, 0.14]`。

量测（A 瘦 muscle=0.15/weight=0.1，B 壮 0.9/0.9，同 ease
4 mm；旧数同参数旧 hb_cli 复现）：

| 量 | A 旧→新 | B 旧→新 |
|---|---|---|
| 裤脚最低 z (m) | -0.012→0.1098 | -0.012→0.1071 |
| 衣物-皮肤 signed min (mm) | -1.1→+1.1 | -1.3→+2.1 |
| signed mean (mm) | 9.6→9.9 | 9.5→9.9 |
| 踝带覆盖率 | 前踝 58–70%*→100% (120/120) | 同左口径→100% (120/120) |
| delete_verts | 3600→3892 | 3600→3892 |
| torso width (m) | 0.402→0.404 | 0.452→0.437（仍 widen 过门） |

*旧覆盖率为离线量测口径（recess 后身体顶点到最近衣物顶点
≤35 mm，z 0.08–0.14 前侧带）；新为 bake 探针口径（真皮肤
到最近衣物三角 ≤20 mm，z 0.11–0.19 带）。口径不同不冒充
同口径差值；旧 fit 在新探针下先被裤脚门拦下，未取得同口径
旧覆盖率。

验证：干净 worktree（HEAD 5ffa531）hb_cli --unproved 编译
ok、全量 selftest ok（含 hb_plugins_clothing 23、clothing
hem/clip 探针）；clothing-fit/bake A/B 全过探针；bob 真渲染
854x480 单帧 verify ok（5 parts, 2 lights，garment watertight
bbox zmin A 0.1097/B 0.107），preview/png/clothing.png 更新
（画廊 clothing 行已存在、指向该图，未重建画廊避免 stamp
churn）。注：本地共享树 HEAD（5ffa531）hb_cli 编译缺
hb_tasks 声明（他线 WIP），首验在隔离副本借其 WIP 编译；
提交已 cherry-pick 到远程 main（572c8f7，hb_tasks 已入仓）
并在该基线干净重编 + 全量 selftest ok，未带他线文件。

残余：裤脚高度为固定 0.11 m（未随身高参数缩放，height
参数大变时裤长比例漂移，探针带 [0.09,0.14] 兜底大声失败）；
衣物仍为 fitted shell 近似（无版型/缝/布料模拟、rig=none，
同既有登记）；袖口/领口无同类收口探针（本次只修裤脚，
helper 袖管未见同型塌管，signed min 全身已为正）。
