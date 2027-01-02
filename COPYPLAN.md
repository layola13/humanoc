# 8 线并发抄袭计划（COPYPLAN）

> 配套 `PLAN.md`（架构与铁律）。本文件只定**怎么抄**：分线、顺序、
> 计数口径、验收。抄袭开工等用户确认后执行；确认前只做计划与盘点。
>
> 方法（用户定）：**先抄完 → 再扫描不同 → 最后编译**。
> 8 线并发抄袭，编译低并发。广度优先，全部抄完再垂直深度。

---

## 0. 参考仓（浅克隆，depth 1，只读）

| 参考 | 位置 | HEAD | 大小 | 抄什么 | 不抄什么 |
|---|---|---|---|---|---|
| bevyengine/bevy | `~/workspace/refs/bevy` | `2aa7890` | 154M | App/Plugin/ECS/System/Schedule/Asset 架构与语义（MIT/Apache，保留归属声明） | 渲染器/窗口/输入/物理/UI 全家桶；`bevy_reflect` 反射体系（铁律禁反射） |
| azakhary/humanoit | `~/workspace/refs/humanoit` | `b802c2a` | 62M | 眼球/面部/唇齿/头发/服装/皮肤算法与参数组织、automation/MCP 组织（MIT 代码学算法，Rattle 重实现） | 全部角色资产（83MB 下载包不在仓内，Unreal/Meta/SAFE-Hair 等条款）；固定拓扑索引 |
| makehumancommunity/mpfb2 | `~/workspace/refs/mpfb2` | `74b8ef2` | 107M | CC0 数据：`src/mpfb/data/`（3dobjs/targets/mesh_metadata/rigs/poses/expressions/textures/uv_layers） | GPL 代码一行不抄（services/entities/ui 只学概念）；Blender 绑定层 |
| bndrwe/bob（官方） | 本仓 `bob/` submodule | submodule 指针 | — | core：建模/CSG/骨骼/蒙皮/动画/材质/渲染/导出，`.pipe`+`bob eval`+`bob spec` 接入 | 零改动，submodule 内不做本地提交 |

参考仓纪律：只读文本盘点，不运行其代码/构建/测试，不改其文件；
同步参考 = 重新浅克隆或 fetch 后更新上表 HEAD，并重跑差异扫描。

## 1. 铁律（继承 PLAN.md §0，此处只列抄袭相关）

1. 全 Rattle 实现，无 Python/JS；离线数据工具同样 Rattle 独立 crate。
2. 禁止一切反射：注册信息由 X-macro 清单宏单一数据源展开；
   Bevy 的 `#[derive(Component/Reflect)]` 形态不照搬，改清单宏。
3. Entity 是空逻辑部件、纯 ID（+generation）；人体是带 ID 的
   Character Entity，部件为子 Entity 经关系 Component 挂接。
4. Rust 风格 crates 分层，架构抄 Bevy；单文件与函数均 ≤1000 行（AGENTS.md），
   语义化文件名，禁止序号命名。
5. 许可红线见上表；每线开工前先交「取/舍清单」再动代码。
6. 不静默降级；未知键/越界/哈希不一致/版本不匹配大声失败。
7. 编译低并发（`-j 2` 或以下）、`--unproved` 先行，证明债登记。
8. 修复不破坏已一致项；回退先修回退再报新进展。
9. 并发 agent 只提交自己线路径；主线核对后统一 push。

## 2. 八线分工

每线产出：①取/舍清单（源文件→目标 crate/模块映射、行数、许可标注）
②Rattle 转写代码 ③本线计数台账（见 §4）④负向探针与自测。

### 线 1：ECS 内核 ← bevy_ecs
- 源：`crates/bevy_ecs/src/`（entity/component/query/system/commands/
  message/observer/storage/change_detection）。
- 目标：`hb_ecs` crate。Entity 纯 ID、Component 纯数据、Query
  （With/Without/Added/Changed）、Commands 延迟结构变更、Resource、
  Message/Observer、Dirty 传播。
- 舍：proc-macro derive、反射注册、并行执行器（接口预留，第一版
  确定性串行）、archetype 性能优化（接口按 Bevy 方向，存储先简单）。

### 线 2：App / Plugin / Schedule ← bevy_app + bevy_state + bevy_time
- 源：`crates/bevy_app/src/`（App/Plugin/PluginGroup/Runner/Schedule
  标签）、`bevy_state`（状态机）、`bevy_time`（Clock/FixedUpdate）。
- 目标：`hb_app` crate。HumanApp 宿主、四型 Runner
  （Headless/Mcp/Editor/Batch）、插件生命周期
  （build/ready/finish/cleanup）、Plugin Groups
  （Minimal/HumanDefault/DeepParam/Editor/Headless）、Schedule 分层
  （Startup/PreUpdate/Update/FixedUpdate/PostUpdate/Extract/Bake/
  Mount/Verify/Export/Last）、SystemSet 显式顺序、注册冲突大声失败。
- 舍：窗口/输入事件源、SubApp 多 World（第一版单 World+Extract 快照）。

### 线 3：Asset / Scene / 序列化 ← bevy_asset + bevy_scene
- 源：`crates/bevy_asset/src/`（AssetServer/Handle/Loader/加载状态）、
  `bevy_scene`、`bevy_world_serialization`（Scene 序列化形态）。
- 目标：`hb_asset` crate。类型化 Handle、Loader 注册（清单宏）、
  资产元数据（来源/许可/版本/校验和/拓扑版本/依赖）、角色存档 =
  ECS Scene 序列化（参数与结构，非烘焙网格）、参数注册表描述符
  （清单宏生成，替代反射，驱动校验/Inspector/MCP spec/存档迁移）。
- 舍：热重载文件监听（后置）、反射驱动的动态场景。

### 线 4：数学 / Transform / Curve / Animation ← bevy_math 等
- 源：`bevy_math`、`bevy_transform`、`bevy_curve`、`bevy_animation`
  （曲线/图层/混合语义）。
- 目标：`hb_math` + `hb_anim`。先与 bob 已有数学/动画能力对表，
  **bob 有的不重抄**，只补 ECS 侧需要的：Transform 层级、曲线轨道
  （human-curves/1）、动画层混合、FixedUpdate 确定性动态。
- 舍：渲染侧动画求值、glTF 动画导入（bob 导出侧已有）。

### 线 5：人体数据管线 ← mpfb2 CC0 数据
- 源：`src/mpfb/data/` 全量盘点（3dobjs 基模 19,158 顶点、targets
  20+ 类、mesh_metadata、rigs standard/rigify、poses、expressions
  units、textures、uv_layers）；`services/targetservice.py` 等只学
  macro 求解概念，不抄代码。
- 目标：`hb_domain`（macro 求解/morph 混合）+ `hb_tools/pack_assets`
  （Rattle 离线打包：CC0 数据 → 外置资产包 + 索引 + 校验和，
  拓扑版本 `mpfb-base/1` 锁定）。
- 舍：GPL 代码、Blender node_trees、UI 面板逻辑。

### 线 6：眼球 / 面部 / 唇齿 ← humanoit portrait/head/lips
- 源：`src/portrait/`（eyes/cornea/iris/sclera/lid/eye-motion/
  eye-atlas/iris-fibres）、`src/head/`、`src/lips/`；参数组织与
  算法 Rattle 重实现，几何在 mpfb 基模上生成。
- 目标：`hb_plugins_eye` + `hb_systems`（眼动 FixedUpdate：
  注视-扫视/微扫视/眨眼节律/瞳孔 hippus/眼睑跟随，**补双眼辐辏**）。
- 舍：其固定拓扑索引、资产、Three.js 材质节点（映射到 bob 材质/
  sidecar 标量）。

### 线 7：头发 / 服装 / 皮肤 / 动态 ← humanoit hair/clothing/skin
- 源：`src/hair-studio/`、`src/clothing/`、`src/wardrobe/`、
  `src/skin/`、`src/dynamics/`、`src/skirt/`；学 guides→lock→strand
  组织、版型/贴合概念、程序化皮肤参数。
- 目标：`hb_plugins_hair`、`hb_plugins_clothing`、
  `hb_plugins_material`。顺序：mhclo 式贴合先行，strand groom
  承载次之，版型布料最后（PLAN P4）。
- 舍：资产、SAFE-Hair 等受限数据、浏览器求解器实现细节。

### 线 8：Bob 挂载 / 编辑器 / Automation ← bob + humanoit 组织
- 源：本仓 `bob/`（`.pipe` 语义、`bob spec` 表面、skills/bob）、
  humanoit `src/automation/`、`mcp/`、`.humanoit` 工程文件组织、
  `src/studio/` 编辑器分工（学组织不抄 JS）。
- 目标：`hb_plugins_bob`（唯一能写 `.pipe` 的插件：Extract
  快照→Bake→Mount→Verify→Export）、`hb_cli`（CLI/MCP 入口）、
  Editor Framework 骨架（Selection/Inspector 清单宏生成/Undo-Redo）。
- 舍：humanoit companion 原生求解器、部署/账号体系。

> Muse 深度参数（表情 112/123、元件、TTS）不在八线抄袭范围内：
> 按已对齐接口草案以 DeepParamPlugin 消费其注册表生成物与哈希，
> 接口面归线 2/3 的注册表与线 4 的曲线承载，不复制其实现。

## 3. 阶段顺序

### P0 盘点（8 线并行，只读）
每线交取/舍清单：源文件清单与行数、目标映射、许可标注、与 bob
重叠项、预计转写量。主线汇总成总映射表，用户确认后开抄。
验收：八份清单齐、总映射无重叠归属冲突、舍弃项全部显式登记。

### P1 抄袭转写（8 线并行，广度优先）
按映射表把语义转写为 Rattle：先全覆盖后深度；清单宏注册表先行
（components!/systems!/params! 单一数据源）；每线自带台账与自测，
不跨线改文件，接口冲突上报主线裁决。
验收：每线映射表条目全部落码或登记 blocked（注明原因），
台账计数可核查（见 §4）。

### P2 扫描不同（差分循环）
逐线对照源语义扫差异：API 表面、参数范围/默认值、求解顺序
（如表情 viseme→唇封→拮抗→矫正串行钉死）、错误行为、负向探针
（禁止的事拦不拦、未知键/越界/重名是否大声失败）、接线可达性
（每个注册点有调用者、每个 System 在 Schedule 中可达）。
差异分类：真差异 / 重分类 / 新发现 / blocked / 回退，分开计数；
循环到真差异收敛或边际收益明显下降时上报用户转向。
验收：每线差异台账清零或残余显式登记（口径分开，不凑数）。

### P3 编译与验证（低并发）
`rattle build --unproved -O3`，编译并发 `-j 2` 或以下；
crate 图顺序编译（hb_ecs→hb_app→hb_asset/hb_math→hb_domain→
hb_systems→hb_plugins→hb_cli）；自测全跑；bob smoke：
`bob spec` 快照 diff、plate 示例 eval、human fixture 角色 eval
出带 skin+clip 的 GLB 并过 bob 检查（watertight/bbox/volume）。
验收：编译通过、自测绿、smoke 产物可核查；失败项登记不假绿。

### P4 收敛汇报
按线给进度百分比与收敛曲线（每线独立口径，不跨线求和）；
残余/blocked/证明债清单摆在明面；同步对拍进日常
（bob submodule 指针更新 + spec/golden pipe diff，红停旧指针）。

## 4. 计数口径（防凑数）

- 每线独立台账：源条目总数 / 已转写 / 真差异 / blocked / 回退，
  分母定义写在台账头，口径变更须声明并重述历史数。
- 不跨线求和、不拿净减数冒充修复数；重分类与真修复分开报。
- 「抄完」= 映射表条目落码；「一致」= P2 扫描无真差异；
  「能跑」= P3 编译+自测+smoke。三者分开报，不互相冒充。
- 统计汇报带收敛曲线与各线百分比图，标明当前阶段（P0–P4）。

## 5. 开工门

1. 用户确认本计划（分线/顺序/口径）；
2. P0 八份取/舍清单先行汇总确认，再进 P1 代码转写；
3. 编译环境：Rattle 编译器与标准库源码就绪（PLAN §0.1），
   bob submodule 已在位。
