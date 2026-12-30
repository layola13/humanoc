# 线 5：人体数据管线（mpfb2 CC0 数据）台账

> 阶段：P0 盘点完成 + P1 转写骨架落码（未编译、未运行参考代码，
> 按任务约束）。参考只读 `~/workspace/refs/mpfb2/src/mpfb/data/`
> （HEAD `74b8ef2`，见 COPYPLAN §0）；GPL 代码一行未读、未抄，
> macro 概念只从 CC0 数据布局（文件名网格 + `macro.json` 数据表）
> 推导。大资产不进仓：产物是外置资产包格式 + 打包工具骨架。

## 1. P0 全量盘点（分母定义）

分母 = `src/mpfb/data/` 全部文件：**1,538 文件 / 72,980,252 字节**。
计数方法：文件系统遍历 + 数据文件内容计数（OBJ 行型、`.target.gz`
解压后行数、JSON 键结构），未运行任何参考代码。

| 目录 | 文件 | 字节 | 内容形态 |
|---|---:|---:|---|
| 3dobjs | 1 | 1,749,303 | `base.obj` 基模 |
| targets | 1,477 | 38,662,831 | 1,258 `.target.gz` + `target.json` + `macro.json` + 217 `_images` |
| rigs | 18 | 29,509,468 | standard 15 + rigify 3（rig/weights JSON） |
| mesh_metadata | 6 | 609,473 | 顶点组/面表/镜像/hm08 配置 |
| textures | 12 | 1,676,255 | 10 jpg 细节图 + `sss.png` + `notfound.thumb` |
| uv_layers | 13 | 547,104 | `.json.gz` 逐面角 UV 覆盖层 |
| node_trees | 3 | 213,001 | Blender 着色节点图 JSON |
| poses | 5 | 7,247 | 5 种骨架的 t-pose JSON |
| settings | 2 | 4,862 | Blender 材质默认值 JSON |
| expressions | 1 | 708 | 只有 README，目录按设计为空 |
| **合计** | **1,538** | **72,980,252** | |

### 1.1 基模与拓扑 `mpfb-base/1`（锁定）

`base.obj`：**19,158 顶点** / 18,486 面（全部四边形）/ 21,334 vt /
172 组（`g`）。分区锚点（`hm08_config.json` groups_by_range）：
body 0–13379、helper-tongue、joint cubes、helper-l/r-eye、
eyelashes、teeth、helper-genital、helper-tights、helper-skirt、
helper-hair。顶点组 144 个（`basemesh_vertex_groups.json`，区间表）；
镜像表 `hm08.mirror` 19,158 行；面→顶点表 18,486 行、顶点→面表
19,158 行（`.json.gz`）。所有 target/weights/mirror/UV 索引都只对
这套顶点序有意义——拓扑版本锁定、计数不等即大声失败。

人模口径（AGENTS.md，2026-12-30 用户确认）：此基模是整身
一张皮（头 / 脸 / 躯干 / 四肢同一拓扑），禁止切分、禁止
CSG 拼头 / 拼脸 / 拼五官；形变只走 morph 位移（macro +
targets）+ 纹理，五官在皮上成形。上述 helper 分组
（helper-tongue / helper-eye / eyelashes / teeth 等）只是
拓扑内作用域标记，不授权拆皮或开独立五官槽位；独立元件
槽位仅眼球（左 / 右）、牙（上下牙列）、头发（发型 / groom，
含胡须）三类。

### 1.2 targets：1,258 个稀疏 delta 文件

形态：gzip 文本，行 = `vertex dx dy dz`。全量 **6,079,585 条**
稀疏条目，其中 **35,326 条恰为零**（打包时丢弃并计数，台账可核）；
最大顶点索引 19157（覆盖全拓扑）。

| 类别 | 文件 | 稀疏条目 | 说明 |
|---|---:|---:|---|
| macrodetails | 348 | 5,183,873 | macro 角点网格（见 §2） |
| breast | 228 | 139,213 | 12 detail + 216 cup/firmness 组合 |
| expression/units | 102 | 37,558 | 34 名 × african/asian/caucasian |
| detail 其余 20 类 | 580 | 718,941 | arms50 asym62 buttocks2 cheek16 chin15 ears44 eyebrows6 eyes68 feet30 forehead8 genitals6 hands22 head27 hip14 legs58 mouth44 neck20 nose42 pelvis4 stomach8 torso34 |
| **合计** | **1,258** | **6,079,585** | detail 合计 592（=target.json 声明数） |

`target.json`：23 组 / 234 滑杆类别 / 592 detail target，与文件数
逐项吻合（`measure` 组 0 类别，显式记零）。每类别声明
positive/negative × left/right/unsided 对偶槽位；个别槽位为空
（如 chin 15 文件/8 类别），解析到空槽是大声错误、不是静默零。
`targets/_images` 217 文件是 UI 滑杆图标（216 png + README）。

### 1.3 rigs / poses / uv / textures / metadata

- rigs standard 8 套：default 163 骨、default_no_toes 137、
  game_engine 53、game_engine_with_breast 55、cmu_mb 31、
  mixamo 52、mixamo_unity 64、openpose 24；weights 7 文件
  （default 58,388 条权重条目等，文件内自标 CC0）。
- rigs rigify 2 套：human 185 骨、human_toes 213 骨 +
  weights 209 骨/69,658 条。含 Blender 约束/集合字段，打包时
  剥离并登记剥离项（不假装全保真）。
- poses 5：cmu_mb/default/game_engine/game_engine_with_breast/
  mixamo_unity 的 t-pose（骨旋转/平移 + skeleton_type）。
- uv_layers 13 层：face/eyes×5/eyelids×2/lips×2/neck×2/scalp，
  逐面角 UV（face_solid 1,970 面/7,880 角等）。
- textures 11 取：10 jpg（face/lips/ears/eyelids/nails 等细节图）
  + `sss.png` 1.45MB；`notfound.thumb` 是 UI 占位，舍。
- mesh_metadata 6 全取（含 `proxy_corrective.json` 105B）。
- expressions/ 顶层为空（README 明示）；表情单元实际在
  `targets/expression/units/`（102），已计入 targets。

## 2. macro 概念（只学数据布局）

`macro.json` 数据表声明 8 轴（gender/age/muscle/weight/height/
proportions/cupsize/firmness）各自的锚点段（lowest/highest +
low/high 标签），和 5 个组合族。求解 = 参数点所在网格单元的
多线性插值，权重按族归一：

| 族 | 网格 | 文件 |
|---|---|---:|
| racegenderage | 3 race × 2 gender × 4 age | 24 |
| genderagemuscleweight | universal- 2×4×3×3 | 72 |
| +proportions | 2×3(age 无 baby)×3×3×2 | 108 |
| +height | 2×4×3×3×2 | 144 |
| +cupsize+firmness | female 3×3×3×(3×3−1) | 216 |

数据事实（不糊弄）：height/proportions 中心锚点标签为空 = 恒等
（无文件）；proportions 无 baby 角、breast 无 baby/male 角且无
averagecup+averagefirmness 中心文件——这些角点的权重质量记为
`identity_mass` 明示上报，**不重归一化掩盖**。
假设 A1（P2 差分扫描须确认）：段端点即锚点位置，权重 =
clamp((v−lowest)/(highest−lowest))；数据里 ±0.01 填充与此一致，
但未运行参考代码验证，登记为假设不是事实。

## 3. 取/舍清单（1,538 = 取 1,314 + 舍 224）

取（进外置资产包）：base.obj 1；targets 1,258 + target.json +
macro.json；mesh_metadata 6；rigs 18；poses 5；textures 11；
uv_layers 13。合计 **1,314**。

舍（显式登记，分类函数逐项判定，未知文件使盘点校验失败）：
node_trees 3（Blender 着色图，材质系统重导）、settings 2
（Blender 材质默认值，线 7 归口）、targets/_images 217
（UI 图标非运行时数据）、expressions/README 1（空目录说明）、
textures/notfound.thumb 1（UI 占位）。合计 **224**。

## 4. P1 转写落码（全 Rattle，无 Python，禁反射，单文件 ≤1000 行（AGENTS.md，P2 修正口径））

| 文件 | 行数 | 内容 |
|---|---:|---|
| `crates/hb_domain/src/topology.rt` | 182 | `mpfb-base/1` 契约：计数/分区/选择组/校验门 |
| `crates/hb_domain/src/macro_solve.rt` | 494 | 8 轴段表（macro.json 数据转写）+ 5 族多线性求解 + identity_mass 账 |
| `crates/hb_domain/src/morph_blend.rt` | ~240 | 稀疏 delta、target 集（名排序二分查找）、混合/累积、权重策略 |
| `crates/hb_domain/src/target_index.rt` | 217 | 234 滑杆对偶解析（侧别/空槽大声失败）+ 期望计数台账 |
| `crates/hb_domain/src/asset_pack.rt` | ~430 | 资产包格式：header/section/manifest/校验和/结构校验 |
| `crates/hb_domain/src/sha256.rt` | ~170 | 纯 Rattle SHA-256（流式），标准向量钉死 |
| `crates/hb_domain/src/selftest.rt` | 238 | 自测 + 负向探针（未知/越界/篡改/空槽/外推） |
| `crates/hb_domain/src/lib.rt` | ~20 | crate 入口（线 5 模块声明） |
| `crates/hb_tools/src/pack_assets.rt` | 440 | 取/舍分类、盘点校验、.target/base.obj 文本解析、确定性组装 |
| `crates/hb_tools/src/index_export.rt` | ~70 | 滑杆索引导出（DeepParam 握手：拓扑+manifest 哈希） |
| `crates/hb_tools/src/selftest.rt` | 147 | 工具侧自测 + 负向探针 |
| `crates/hb_tools/src/lib.rt` | ~15 | crate 入口 |

资产包设计：单文件 `[header 32B][sections][manifest]
[manifest_len][manifest sha256][footer]`；section 闭枚举
（BaseMesh/MorphTargets/TargetIndex/MeshMetadata/Rigs/
SkinWeights/Poses/ExpressionUnits/UvLayers/Textures/License），
每 section 带 offset/len/record_count/SHA-256；解码校验
magic/格式版本/拓扑 id/重名/越界/重叠，`verify_payloads`
逐 section 重哈希；组装按 (kind,name) 排序保证同源字节可复现。
索引导出为确定性 TSV 文本（`human-target-index/1`），带拓扑与
pack manifest 哈希防错配。

## 5. 台账计数（本线口径，不跨线求和）

- P0 盘点：1,538/1,538 文件已分类（取 1,314 / 舍 224 / 未知 0）。
- P1 落码：12 文件；macro 5 族、detail 592、expression 102 的
  求解/解析/校验骨架齐。**未编译、未运行**（任务约束），
  「抄完」≠「一致」≠「能跑」，三者分开报。
- 自测探针：hb_domain 24 处 check、hb_tools 21 处 check（含负向）（写在 selftest，P3 跑）。

## 6. Blocked / 假设 / 接口冲突上报

- B1：Rattle 标准库是否提供 gzip inflate / JSON / 文件遍历
  未确立。pack_assets 把 IO 注入为 `SourceReader` trait，
  转换核心纯函数；二进制壳待主线确认 std 能力后接。
  JSON 结构（target.json/macro.json/rigs/poses/uv）已盘点，
  解码器未写（不假装）。
- B2：section payload 的二进制编码（base mesh / morph deltas /
  rigs 的 packed 布局）只定 manifest 层，payload 编码待与
  线 3（hb_asset Loader）/线 8（bob 挂载）对表后冻结。
- A1：macro 段端点=锚点假设（§2），P2 差分确认。
- A2：breast 族按 female 权重缩放、male 份额记 identity，
  是本线语义决定，P2 与参考行为对拍。
- 接口：`hb_domain/src/lib.rt`、`hb_tools/src/lib.rt` 由本线
  先建；其他线往 hb_domain 加模块时在 lib.rt 追加声明。
  hb_tools 以 `use hb_domain::...` 跨 crate 引用，crate 名
  约定待主线在构建图里确认。
- rigify 约束字段剥离清单、textures 解码归口（线 7）待对表。

## 7. P2 扫描不同（本轮，未编译、未 commit）

对照 CC0 数据复核（GPL 代码未读）：macro.json 8 轴段表逐值一致；
base.obj 计数、稀疏条目 6,079,585 / 零条目 35,326 / 最大索引
19157、mirror 19,158 行、顶点组 144、文件总数 1,538 / 字节
72,980,252 全部复核一致。真差异已修（本线口径）：

1. topology：分区范围实为 12 段（非 13），两处间隙是 joint
   cubes（13606–14597、19150–19157）；新增 `JOINT_CUBE_RANGES`，
   注释不再声称 12 段自成分区。自测探针钉覆盖总数。
2. target_index：8 个类别（chin-triangle + 7 个 head-* 形状）
   无 `opposites` 键、只有单 `targets` 条目——原模型解析必
   MissingSlot。新增 `single_target` 字段 + 形状校验
   （`MalformedCategory`），正值解析、负值大声失败；
   584 对偶槽 + 8 单目标 = 592 账目闭合。index_export 加
   single 列。
3. morph_blend：未知 target 在 epsilon 以下原被静默跳过，现
   先验名后跳过；epsilon 非有限/负数新增 `InvalidPolicy`
   大声失败；`BaseLength` 报告改为浮点数口径（原 /3 截断
   掩盖非 3 倍数长度）。
4. asset_pack：section offset+len 的 u64 回绕原可绕过越界
   检查，现 checked_add；`verify_payloads` 同；`open_pack`
   新增保留头非零拒绝（原注释声称拒绝、代码未做）与
   manifest 压头拒绝。MorphTargets section 注释计数修正
   1,156（+expression 102 = 1,258，原写 1,258 双计）。
5. pack_assets classify：原前缀匹配使已知目录内改名/新增
   文件被静默 Take/Skip。小目录改精确文件表（metadata 6 /
   rig 10 / weights 8 / poses 5 / uv 13 / textures 11 /
   node_trees 3 / settings 2），targets 只认已知类别目录
   且不嵌套；全 1,538 真实文件仍全部分类（脚本核对）。
   字符串助手改字节比较，非 ASCII 未知路径不再 panic。
6. validate_inventory：新增重名路径检测（原可掩盖缺文件）
   与 macro/expression 分族计数（race 24 / universal 72 /
   height 144 / proportions 108 / breast 216 / expression
   34×3，原只查 detail+总数，族间搬文件不报）。
7. parse_target_text：重复顶点含零条目（零+非零）原被零
   丢弃掩盖，现 seen 表全程查重复并报行号。

重分类 / blocked（不假修）：
- A1/A2 仍为假设（段端点=锚点、breast female 缩放）：无
  参考行为可对拍（GPL 代码不读），维持登记；其后果如
  gender=1 时 female 份额约 0.98% 非零，明示不掩盖。
- B1/B2 不变（std gzip/JSON/遍历、payload 编码待对表）。
- assemble_pack 重名 section 不在组装期报错、open_pack 期
  大声拒绝：属 loud-at-open，重分类登记，不改签名。
- 单文件上限口径按 AGENTS.md 改 ≤1000 行（原台账 ≤2000
  过期）；本线文件现最大 pack_assets 640 行。
- 自测探针现 hb_domain 30 处、hb_tools 26 处 check 调用
  （含新增负向探针，P3 跑，未编译）。

## 8. P2 第二轮（中途停扫登记，未改代码、未编译）

用户改打法（直接写/编/测小节推进，编译测试协调者统一串行）：
本轮停开新扫描项、无代码改动（回退风险为零），以下为停扫时
已核事实与待修真差异，供直接写阶段逐小节修+探针+编译。

已核一致（数据面）：macro/breast 角点名按求解器命名规则全枚举
564（race24+universal72+height144+proportions108+breast216）
与文件逐一吻合、无多无缺；target.json 引用 592 与 detail 文件
逐一吻合、引用零重复、类别名零重复；sided 66 类×4 槽 +
unsided 配对 160 类×2 槽 = 584 槽全满（sided 缺槽 0、unsided
缺符号 0、sided 带 unsided 槽 0、左右同名 0），单目标 8 类；
chin 15 文件 = 7 配对×2 + 1 单目标（非缺槽，第一轮注释口径
待改，MissingSlot 配对路径仅防御）；表情三族名集完全相等
各 34；全部 target 文本行恰 4 字段，无空行/tab/CR/科学计数/
-0，delta 范围 [-10.67, 7.214]；base.obj 行型仅 #16/s off/
v/vt/f/g，v/vt/f/g 字段数全对、面索引 a/b 格式且 v∈[1,19158]
vt∈[1,21334]、vt 值∈[0,1]；hm08 select_groups 与
SELECT_GROUPS 逐项一致，JointCubes [[13606,14597],
[19150,19157]] 与 JOINT_CUBE_RANGES 一致；小目录精确表与
实际文件清单一致。8 个 universal 平均肌/平均重角文件为空
文件（恒等角），空 deltas 合法、不得拒绝（重分类）。

待修真差异（已定位、未修）：
1. macro_solve axis_weights：age/muscle/weight/cupsize/
   firmness 段间微间隙（如 muscle 0.49998–0.49999）落入
   纯 identity 1.0，锚点两侧本为同一标签，形成不连续尖峰；
   height/proportions 间隙恒等连续、非此 bug。修法：间隙且
   前段 high == 后段 low 非空时给该标签权重 1。
2. race 分量可 >1（如 1.0009，sum 容差内），发出 >1 权重、
   族质量 ≠1，下游 strict blend 必拒；应逐分量 ≤1 大声失败。
3. MorphTargetSet 仅以 name 为键，装不下表情集（34 名×3
   种族重名，必 DuplicateTargetName），category 未入键；
   morph 段 1,156 stem 全局唯一、不受影响。键须含 category
   （表情 category 须含种族）或名字限定化。
4. TargetIndex 模型丢 group 元数据（label/include_per_
   default/unsorted）与 category label；现数据全为默认
   （label=键名/类别名、include=true、unsorted=[]）故今日
   无损，解码器须对非默认大声失败或扩模型。另 validate_
   counts 未查 584 槽/8 单目标/23 组（常量已定义未用），
   new() 放行 sided+unsided 槽并存、空 name/group。
5. validate_inventory 只查计数：角点文件改名（如
   universal-foo）仍过；564 角点精确名集与表情三族名集
   相等未查。classify 放行空 stem（`.target.gz`）为 Take。
6. count_base_obj 只计数：面索引/格式、v/vt 字段数与有限性、
   未知行型均未查，同计数错网格可过。
7. asset_pack：section 与 manifest 间隙字节被接受；空
   sections、license≠CC0、source 空被接受；require_kind
   多 section 同 kind（如 textures 逐文件）静默取首个；
   Reader::take 的 pos+n 与 manifest_len 先转 usize 后查界
   在 32 位可回绕。
8. morph_blend：epsilon>1 静默跳过全部权重；外推混合可产
   非有限输出未查；同名权重条目重复施加（语义决定待定，
   登记不擅改）。
9. index_export：manifest 哈希/名字含 tab/换行静默破坏
   TSV，无校验（现数据名字字符集 [a-z0-9-] 全合规）。

Blocked 复核（B1 细化）：rattle-src 标准库表面只读核查——
std::fs 有 read/read_to_string/read_dir，文件遍历可自递归
实现，不再 blocked；std 内无 gzip、无 JSON（library *.rt
全文零命中）；examples/zlib 是 RFC1950 zlib 示例、非 std、
非 gzip（RFC1952）包装，inflate 核心可作路径参考但本线
未抄。B2（payload 编码对表）不变，A1/A2 假设不变。

## 9. 直接写小节：§8 前三项已修（未编译、未 commit，协调者串行验证）

1. macro 段间微间隙（§8.1）：`axis_weights` 落入段间间隙时，
   若前段 high == 后段 low 且非空，给该共享锚点权重 1，不再
   纯 identity 尖峰；height/proportions 中心间隙两侧皆空，
   仍纯 identity（探针同表钉住，防误伤）。覆盖 age 两处、
   muscle/weight/cupsize/firmness 各一处微间隙。
2. race 分量 >1（§8.2）：`solve_macro` 逐分量查有限且
   ∈[0,1]，与 sum 容差分开；1.0009+0+0（sum 在容差内）
   现 `RaceMixInvalid` 大声失败，不再发出 >1 角点权重。
3. MorphTargetSet category 入键（§8.3）：键 = (category,
   name) 全线统一（morph 段 1,156 stem 虽全局唯一同规则）。
   排序/二分查找/`keys()`（原 `names()`）/`get(category,
   name)` 全按对键；`blend`/`accumulate_deltas` 权重改
   `&[MorphWeight{category,target,weight}]`，裸名不再能
   指代表情单元；错误 `DuplicateTargetName`→
   `DuplicateTarget{category,target}`，`UnknownTarget`/
   `WeightOutOfRange`/`MalformedTarget` 均带 category。
   表情 category 须含种族（如 `expression/units/asian`，
   hb_tools `parse_target_text` 文档已钉约定）；三族同名
   共存、按全键混合只取该族；把三族压成共享 `expression`
   category 时同名碰撞 `DuplicateTarget` 大声失败。空
   category/空 name 在 set 构造期 `MalformedTarget` 拒绝。

负向探针（hb_domain selftest）：check 调用点 30→39（+9），
其中 gap 探针 1 调用点循环 8 例（6 微间隙 + height/
proportions 恒等对照）；race>1、同名三 category 共存与
按族混合、错 category 未知、全键重复、共享 category
碰撞、空 category、空 name 均有探针。run_all 预期
passed=50（未编译未运行，待协调者验证，不冒充已跑）。
hb_tools check 26 不变（仅 parse 文档补 category 约定）。

接口残余（如实登记）：macro_solve 的 `MacroWeight` 与
target_index 的 resolve 仍产裸名，构造 `MorphWeight` 时
category 由调用方按 family/group 映射——该接线不在本节，
本节只保证 set/blend 能装、能按全键取表情集。§8 第
4–9 项未动，仍为待修登记。改动文件：macro_solve.rt
494→529 行、morph_blend.rt 255→322 行、hb_domain
selftest.rt 322→464 行、hb_tools pack_assets.rt
641→646 行、本台账。

## 10. 直接写小节：§8 第 4–6 项已修（未编译、未 commit，协调者串行验证）

4. TargetIndex group 元数据 / validate_counts（§8.4）：
   新增 `TargetGroup{name,label,include_per_default,unsorted}`
   与 `SliderCategory.label`，模型不再丢元数据（现数据全默认，
   非默认 label/include/unsorted 原样保留并经 index_export
   导出 group 行 + slider label 列）；`TargetIndex::new(groups,
   categories)` 形状校验：空 name/label/group、未声明 group
   （`UnknownGroup`）、sided+unsided 槽并存、重名 group
   （`DuplicateGroup`）、空 group label、unsorted 空/重/悬空
   条目（须为本组类别名）一律大声失败。`validate_counts`
   现全查 23 组 / 234 类别 / 584 槽 / 8 单目标 / 592 distinct
   引用名（重名槽掩盖未引用文件在此截获）/ 592 detail 文件。
   chin 注释口径已改（15 = 7 配对 + 1 单目标，非缺槽）。
5. validate_inventory 角点名（§8.5）：新模块
   `hb_tools/inventory_names.rt`（pack_assets 触 1000 行上限
   按语义拆分）——`expected_corner_paths` 由 macro_solve 段表
   标签派生 564 角点精确路径（race24+universal72+height144+
   proportions108+breast216，baby/中心角缺席同求解器
   identity 口径），`validate_corner_names` 集合比对并报
   缺失/多余路径名；`validate_expression_name_sets` 查三族
   名集相等。两者接入 `validate_inventory`（计数后查名集）。
   classify 空 stem（`.target.gz`/`.png`）现 Unknown。
   枚举规则已对真实 CC0 树核对：564 期望与实际逐一吻合、
   表情三族各 34 名集相等（只读清单核对，未运行参考代码）。
6. count_base_obj 同计数错网格（§8.6）：逐行严格形状——
   `#` 注释、`s off`、`v x y z` 有限、`vt u v` 有限且
   ∈[0,1]、`g <name>`（组名在源数据有重名，不查唯一）、
   四边形 `f v/vt×4` 索引 1 起且在拓扑内、面内顶点不重复；
   未知行型（vn/o/mtllib…）、空行、缩进、多余字段、相对/
   负索引、`v//vn`/`v/vt/vn` 均带行号 Parse 失败。计数门
   （19158/18486/21334/172）不变，在形状门之后。

负向探针：hb_domain check 调用点 39→54（+15：元数据保留、
9 形状负向、validate_counts 精确全量合成索引通过 + 组数/
槽数/distinct/文件数四负向），run_all 预期 passed=65；
hb_tools check 26→42（+16：空 stem×3、角点计数/五族样本/
identity 缺席/名集精确/等计数改名/缺失、表情等集/单族改名、
base.obj 合法行只卡计数 + v/vt 9 例、面角 9 例、未知行
8 例三组循环、导出元数据），预期 passed=42。均未编译
未运行，待协调者验证，不冒充已跑。

接口残余（如实登记）：`TargetIndex::new` 签名变更
（groups 前置），仓内构造点仅两处 selftest 已同步，仓外
无构造点（grep 核对）；index_export 格式仍
`human-target-index/1`（未发布，加 group 行与 label 列）；
detail target 名与文件名的逐名相等仍靠 pack 期 index
查名（本节只查 distinct 计数，§8 未列此项）；`unsorted`
条目语义按类别名解释，现数据全空，若上游语义不同将在
解码期大声失败后重盘。§8 第 7–9 项未动。改动文件：
target_index.rt 270→509 行、hb_domain selftest.rt
464→721 行、pack_assets.rt 646→801 行、inventory_names.rt
新增 272 行、index_export.rt 79→113 行、hb_tools
selftest.rt 172→388 行、hb_tools lib.rt +1 行、本台账。
全部单文件 ≤1000 行。
