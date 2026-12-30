# HumanBuild Engine 开发清单

> 定位：叠在 Bob Core 之上的 Bevy 式简化游戏引擎（角色构建引擎）。
> Bob 是 core，HumanBuild 是 engine 插件层，其上长框架层。
> 本清单是开发执行的单一依据；与 `DESIGN.md` 冲突时以本清单为准
> （`DESIGN.md` 的 Python 骨架方案已被下述铁律取代，`humanbuild.py`
> 在 E1 完成时删除，不保留双实现）。
>
> 仓库形态：本仓 `layola13/humanoc` 即 HumanBuild 工程根；
> Bob 以 git submodule 形式链接官方仓库 `bndrwe/bob` 于 `bob/`
> 目录（只读引用、零改动，同步 = 更新 submodule 指针，见 §9）。
> HumanBuild 自身按 Rust 风格 crates 分层、架构抄 Bevy
> （App / Plugin / ECS / System / Schedule），全部 Rattle 实现。

---

## 0. 铁律（不可违反，违反即停工上报）

1. **全 Rattle 实现，无 Python。** App / ECS / Plugin / Schedule / 资产管线 /
   参数系统 / CLI / MCP 全部 `.rt` 模块，用 Rattle 编译器
   （`~/workspace/rattle/rattle`，标准库源码 `~/workspace/rattle-src`）
   编译。离线数据转换工具同样用 Rattle 写（独立 crate），不引入
   Python / JS / shell 脚本做逻辑（构建脚本只做参数传递）。
2. **禁止一切反射。** 无运行时类型内省、无 derive 自动反射、无
   proc-macro 式生成（Rattle 本就没有 proc-macro）。所有注册信息
   （Component / System / 参数 / 材质通道 / 资产类型）一律由
   **X-macro 清单宏**在编译期从单一数据源展开：清单里写什么，
   就有什么；清单外不存在的东西，运行时也查不到。
3. **Bob 引擎零改动。** Bob 以 git submodule 链接官方
   `bndrwe/bob`（`bob/` 目录），不改其 `src/*.rt`、不改 `.pipe`
   语义、不塞 human 语义进 Bob，submodule 内不做任何本地提交。
   只通过 `.pipe` 生成 + `bob eval` + `bob spec` 接入。Bob 每天
   同步上游 = 更新 submodule 指针到官方最新并跑对拍（见 §9），
   同步失败停旧指针报警，不静默漂移。
4. **许可红线。** mpfb2 只用 CC0 数据（基模 / targets / macro /
   rig / poses / expression units / textures），GPL 代码一行不抄、
   只学概念；humanoit 只学算法与参数组织（眼球 / 面部 / 发 / 衣），
   其角色资产（83MB 下载包、Unreal 等条款）一概不用；Muse 深度
   参数模块只消费其注册表生成物与哈希，不复制其实现。
5. **编译免校验先行，证明后补。** `--unproved` 编译跑通优先；
   新模块从第一天按 confined 写（只有 cli 层做 IO），后补
   theorem 的成本最低。证明债登记在 §11，不假装已证明。
6. **不静默降级。** 未知参数键、越界、哈希不一致、契约版本不
   匹配、资产缺失、插件依赖缺失、注册重名——全部大声失败并
   说明原因。约束类能力缺失 fail-closed，观察类跳过必须可见提示。
7. **确定性优先。** 第一版串行执行器、固定步长动态、可复现构建：
   同一参数向量 + 同一资产包 + 同一 Bob 版本，产物逐字节一致
   （时间戳类字段除外且须声明）。并行是后置优化，不改语义。

---

## 1. 架构分层

```text
Applications（应用层，只是插件组合不同）
  CLI build / MCP server / Editor / Batch variants / Preview
        │
Frameworks（框架层，长在 HumanBuild 之上）
  Editor Framework      参数面板 / 标记点 / Inspector / Undo-Redo
  Animation Framework   曲线 / 图层混合 / TTS 双轨 / 眼动节律
  Asset Framework       资产包安装 / 版本校验 / 热重载 / 许可清单
  Plugin SDK            插件清单 / 注册 API / 契约测试工具
  Sync / QA Framework   Bob 每日同步 / 对拍 / 兼容矩阵
        │
HumanBuild Engine（本清单主体，全部 Rattle）
  HumanApp              App 宿主 / Runner / 生命周期 / 状态机
  Plugin Registry       插件注册 / 依赖 / 能力 / 冲突检测
  ECS World             Entity / Component / Resource / Query / Commands
  System Scheduler      Schedule / SystemSet / 确定性执行器
  Asset Server          Handle / Loader / 加载状态 / 依赖图
  Parameter Registry    参数描述符（清单宏生成，非反射）
        │
Domain Plugins（领域插件，内部插件随引擎发布）
  MpfbDataPlugin        CC0 数据资产
  HumanCorePlugin       macro 求解 / morph 混合 / 身体构建
  EyePlugin             眼球生成 / 眼动节律（humanoit 算法重实现）
  HairPlugin            发型预设 / strand groom 承载
  ClothingPlugin        mhclo 式贴合（版型布料后置）
  MaterialPlugin        材质通道注册表 / 标量映射
  DeepParamPlugin       Muse 深度参数接入（表情 112/123、元件、TTS）
  BobCorePlugin         唯一碰 Bob 的插件：生成 .pipe / 调 bob eval
        │
Bob Core（零改动，每天同步）
  mesh / csg / rig / anim / material / render / export
  接入面：.pipe + bob eval + bob spec，仅此三样
```

分层规则：

- 上层可依赖下层，下层不知上层存在；Bob 不知 human 存在。
- **只有 `BobCorePlugin` 能写 `.pipe`、能调用 Bob。** 其他插件
  永不直接写 `.pipe`、永不假设 Bob 原语不变。
- Human 语义只存在于 HumanBuild 插件层；框架层只认参数注册表
  与 ECS，不认具体人体部位。
- Muse 深度参数定位为**参数求解插件**（DeepParamPlugin 的内芯），
  不与 HumanBuild 平行竞争：它管参数语义与动态算法，HumanBuild
  管数据与挂载，Bob 管建模 / 渲染 / 骨骼蒙皮 / 动画 / 导出。

---

## 2. 仓库与模块清单

工程根即 humanoc 仓根。按 Rust 风格 crates 分层、架构抄 Bevy：
每个 crate 对应 Bevy 的一个子系统边界（ecs / app / domain /
systems / plugins / cli），crate 间只经公开接口依赖，参照 Bob 的
crate 图组织（`tools/build-rattle.sh` 已验证的构建方式）由 Rattle
编译器按 crate 图编译。Bob 不在本仓源码内，是 `bob/` submodule。

```text
humanoc/                   工程根（layola13/humanoc）
  bob/                     git submodule → 官方 bndrwe/bob（只读，零改动）
  PLAN.md                  本清单
  DESIGN.md                历史设计（Python 骨架部分已作废，见卷首）
  plugin.json              插件清单：兼容 Bob 版本 / engine_changes=none
                           / MCP tools / 资产许可
  README.md
  build.sh                 构建入口（只传参：RATTLE / RATTLE_SRC / BOB）
  crates/
    hb_ecs/                ECS 内核（无领域知识）
      src/lib.rt           World / Entity / Component 存储
      src/query.rt         Query / 过滤器 / Changed 检测
      src/commands.rt      Commands 延迟结构变更
      src/message.rt       Message / Observer
      src/macros.rt        components! / systems! 清单宏定义
    hb_app/                App 宿主
      src/lib.rt           HumanApp / Runner 四型 / 生命周期
      src/plugin.rt        Plugin 接口 / Registry / Groups
      src/schedule.rt      Schedule / SystemSet / 串行执行器
      src/assets.rt        AssetServer / Handle / Loader
      src/params.rt        参数注册表（清单宏展开的描述符表）
      src/diagnostics.rt   Doctor / 诊断汇总
    hb_domain/             人体域（Component / Bundle / Resource 定义）
      src/components.rt    components! 清单（单一数据源）
      src/bundles.rt       CharacterBundle / EyeBundle / … 清单
      src/resources.rt     ProjectConfig / TopologyRegistry / …
      src/params_table.rt  参数清单（id/type/range/default/unit/ui）
      src/materials_table.rt 材质通道清单
    hb_systems/            System 实现（行为层）
      src/validate.rt      参数校验 / 钳制 / 越界报告
      src/macro_solve.rt   macro 高层参数 → morph 权重
      src/morph_bake.rt    morph 混合 / deltas 叠加 / 身体网格
      src/expression.rt    112/123 权重消费 / sidecar 落地
      src/eye_build.rt     眼球几何 / 虹膜巩膜贴图程序化生成
      src/eye_motion.rt    扫视 / 微扫视 / 眨眼 / 辐辏 / 眼睑联动
      src/material_solve.rt 标量通道 → Bob 材质参数映射
      src/hair_fit.rt      发型预设 / 引导线承载
      src/wear_fit.rt      mhclo 顶点匹配贴合
      src/extract.rt       主 World → BuildSnapshot 不可变快照
      src/mount_bob.rt     生成 .pipe（仅 BobCorePlugin 调用）
      src/verify.rt        检查回路 / 哈希 / 许可清单校验
      src/export.rt        GLB / OBJ / 棚拍 / CSV / sidecar 包
    hb_plugins_<name>/     领域插件扁平 crate（注册层，只声明不做重活）
      hb_plugins_eye/      EyePlugin
      hb_plugins_hair/     HairPlugin
      hb_plugins_clothing/ ClothingPlugin
      hb_plugins_material/ MaterialPlugin
      hb_plugins_bob/      BobCorePlugin（唯一 Bob 接入）
      （mpfb_data / human_core / deep_param / mcp / editor
        插件按此扁平命名随阶段落地）
    hb_cli/                二进制入口
      src/main.rt          组装 App + 插件组 + Runner 分发（唯一 IO 层）
    hb_tools/              离线工具（Rattle 独立 crate，不进主二进制）
      src/pack_assets.rt   mpfb2 CC0 数据 → packed 资产包转换
      src/index_export.rt  索引清单导出（供 DeepParam 求解）
  assets/
    README.md              CC0 资产外置说明（不进仓、不进 Bob 二进制）
  skills/humanbuild/SKILL.md
  examples/                参数向量样例 / golden fixture
  tests/                   契约测试 / 负向探针 / 对拍 fixture
```

模块纪律：

- crate 依赖单向：`hb_cli → hb_plugins_* → hb_systems → hb_domain
  → hb_app → hb_ecs`；`hb_ecs` 不依赖任何领域 crate。
- 只有 `hb_cli` 与 `hb_plugins_bob` 做 IO / 起进程；
  其余模块 confined，为后补证明留路。
- 新文件语义命名，禁止序列号文件名；单文件不超 1000 行，
  超了按职责拆分。
- 资产数据以 packed 二进制读入，不在 Rattle 里解析 OBJ/JSON
  大文件；文本解析只允许参数向量、manifest、注册表生成物
  这类小文件，且解析器须有负向测试（畸形输入大声失败）。

---

## 3. ECS 设计（hb_ecs）

### 3.1 概念映射（Bevy → HumanBuild）

| Bevy | HumanBuild | 说明 |
|---|---|---|
| World | 参数化人体世界 | 存 Entity / Component / Resource |
| Entity | 空的逻辑部件 | 纯 ID（+ generation 防悬垂），不含任何数据与行为 |
| Component | 纯数据结构 | 清单宏声明，无行为 |
| System | 求解 / 烘焙 / 挂载函数 | 声明 reads / writes / 顺序 |
| Query | 按 Component 组合取数 | 含 Added / Changed / With / Without |
| Commands | 延迟结构变更 | spawn / despawn / insert / remove |
| Resource | 全局单例 | 配置 / 注册表 / 时钟 / 诊断 |
| Message / Observer | 跨系统通知 | 参数变化 / 资产就绪 / 漂移报警 |
| Schedule | 阶段管线 | 见 §5 |
| Bundle | 部件预组装 | CharacterBundle 等清单声明 |
| Reflect | **不用** | 清单宏描述符表替代（§3.4） |

### 3.2 Entity 粒度

**Entity 是空的逻辑部件，纯 ID。** 它不存数据、不带行为、
没有类型层级；一个 Entity 是什么，完全由挂在它身上的
Component 组合决定（Bevy 原义）。行为全在 System，数据全在
Component，Entity 只负责把两者对上号。

**人体本身就是一个带 ID 的 Entity**（Character Entity），
其参数、身份、拓扑引用都是它的 Component；身体各部件是它的
子 Entity，经 `Parent` / `PartOfCharacter` 关系 Component
挂接。多个角色 = 多个 Character Entity 及其部件树，互不干扰；
存档、复制、删除角色都是对这棵 Entity 树的序列化 / 克隆 /
despawn，不存在全局单例人体。

**顶点不进 ECS。** 基模 19,158 顶点是 Component 内部的 dense
array，不是 Entity。Entity 粒度按 AGENTS.md 人模口径定：
人体本体是整身一张皮（禁止切 / CSG、五官在皮上 morph +
纹理），独立元件仅眼球 / 牙 / 头发三类；头 / 脸 / 鼻 / 耳 /
唇 / 眉 / 睫 / 舌 / 眼睑不是子 Entity、没有部件槽位，只是
皮面 morph 作用域与纹理区：

```text
Character            ← 人体 Entity（带 ID，空逻辑部件 + Component 组合）
  Body               ← 子 Entity：整身一张皮（含头/脸/五官，mpfb-base/1）
  Eye.L / Eye.R      ← 独立槽位：眼球
  Teeth              ← 独立槽位：上下牙列
  Hair               ← 独立槽位：发型/groom（含胡须）
  Wear.*            （每件服装一个 Entity，非人体本体）
  Accessory.*       （每件配饰一个 Entity）
  Rig
  ExpressionRig
  GazeDriver
  TtsDriver
  MaterialSlot.*    （每个材质槽一个 Entity）
  Camera / Light    （预览用，E6 后置）
```

关系用关系 Component 表达：`Parent` / `Children` /
`AnchoredTo` / `PartOfCharacter` / `MaterialSlotOf` / `DrivenBy`。
换发型、换衣服 = despawn / spawn 对应 Entity，不改全局变量。

### 3.3 Component 清单（单一数据源）

全部 Component 在 `hb_domain/src/components.rt` 用一条
`components!` 清单声明。清单是唯一数据源，一条宏同时展开：

1. struct 定义；
2. `impl Component`（稳定 ID、名字、存储类别）；
3. World 存储表注册；
4. 默认值构造；
5. 描述符条目（字段名 / 类型 / 是否进存档 / 是否 Dirty 传播 /
   编辑器可见性）——供 Inspector、MCP spec、存档序列化消费，
   **这是编译期展开的静态表，不是反射**。

清单形态示意（字段与默认值在清单里写全，宏不内省类型）：

```rust
components! {
    // 身份与拓扑
    CharacterId      { value: u64 }
    PartKind         { kind: PartKindTag }
    TopologyRef      { version: TopologyVersion }
    Side             { side: SideTag }            // Left / Right / Center
    Provenance       { source: Text, license: Text }
    // 参数（高层语义，编辑层写入）
    MacroParams      { age: f32 = 0.5, sex: f32 = 0.5, weight: f32 = 0.5,
                       muscle: f32 = 0.5, height: f32 = 0.5 }
    BodyParams       { /* 部位滑杆，逐项在清单展开 */ }
    FaceParams       { /* … */ }
    EyeParams        { iris_fibres: f32 = 0.65, pupil_response: f32 = 0.5,
                       wetness: f32 = 0.5, seed: u64 = 0 /* 左右独立 */ }
    HairParams       { preset: AssetId, /* … */ }
    WearParams       { preset: AssetId, /* … */ }
    MaterialParams   { /* 标量通道值，见 materials_table */ }
    ExpressionParams { /* 表情库选择 / 强度 / 不对称 */ }
    // 求解结果（System 写入，编辑层只读）
    MorphWeights     { weights: DenseWeights }
    VertexDeltas     { deltas: SparseDeltas }
    ExpressionWeights123 { weights: [f32; 123] }
    ContactScalars   { values: [f32; 11] }
    MaterialChannels { values: DenseScalars }
    CurveTracks      { tracks: CurveSet }
    PoseParams       { pose: AssetId, blend: f32 = 1.0 }
    // 网格与资产句柄
    MeshHandle       { handle: Handle<Mesh> }
    MorphTargetSetHandle { handle: Handle<MorphTargetSet> }
    TextureHandle    { handle: Handle<Texture> }
    RigHandle        { handle: Handle<RigData> }
    // 组装
    Anchor           { target: AnchorTarget }  // 骨骼名或三角面重心坐标
    Transform        { /* 平移 / 旋转 / 缩放 */ }
    Visibility       { visible: bool = true }
    Lod              { level: u32 = 0 }
    SkinBinding      { mode: SkinMode }        // 自动权重 / 显式权重文件
    MorphBinding     { set: AssetId }
    MaterialSlot     { slot: Text }
    // 动态状态
    EyeMotionState   { /* 扫视 / 注视 / 眨眼相位 */ }
    GazeTarget       { point: Vec3 }
    BlinkState       { phase: f32 }
    BreathState      { phase: f32 }
    TtsState         { played_sample_index: u64 }
    AnimationLayerState { /* 图层权重 */ }
    // 编辑与增量（sparse 存储）
    Dirty            { reason: DirtyReason }
    Selected         { }
    PreviewOnly      { }
    VersionStamp     { stamp: u64 }
    SolveState       { state: SolveTag }
}
```

规则：

- Component 只存数据，不写行为；行为全在 System。
- 大数组（MorphWeights / VertexDeltas / CurveTracks）是
  Component 内部的 dense 结构，不拆 Entity。
- 稳定 Component 用 table 式存储；临时标记（Dirty / Selected /
  PreviewOnly / SolveState）用 sparse 存储。第一版实现可以是
  简单确定性结构，接口按此方向定，性能后优化。
- Component ID 一经发布不重排、不改名；新增尾部追加；
  废弃保留占位一版并标记 deprecated。
- 清单宏在同 crate 内调用（Rattle 宏写契约的限制：不能跨
  crate 写、不能给传入 item 写契约——注册宏与清单同 crate，
  满足约束）。

### 3.4 参数注册表（反射的替代物）

参数描述符同样清单宏生成，`hb_domain/src/params_table.rt`：

```rust
params! {
    "macro.age"         : f32 [0.0, 1.0] = 0.5 unit "normalized"
                          domain macro side both owner human_core
                          ui { label "Age" group "Macro" widget slider }
    "eye.iris.fibres"   : f32 [0.0, 1.0] = 0.65 unit "normalized"
                          domain eye side both owner eye
                          ui { label "Iris fibres" group "Eye / Iris" widget slider }
    // … 全部参数逐项声明，无一例外
}
```

一条清单展开：参数 ID 常量、描述符静态表、校验函数、默认值表、
MCP `human_spec` 输出、CLI help、编辑器 Inspector 元数据、
存档迁移表。**运行时不存在"发现参数"这回事**——表里有什么，
系统就认识什么；表外键一律未知键大声失败。

参数命名空间归属：DeepParam 域的参数（表情 / 元件 / 动态）
命名权威在 Muse 侧，HumanBuild 消费其注册表生成物并在清单中
以生成文件形式纳入（生成物带哈希，见 §8）；HumanBuild 自有域
（macro / eye 基础 / material）命名权威在 HumanBuild。
两边不另起同义名，不双份 spec。

### 3.5 Query / Commands / Message

- Query 声明 reads / writes，过滤器：`With<T>` / `Without<T>` /
  `Added<T>` / `Changed<T>` / `Removed<T>` / 关系过滤
  （某 Character 的子部件）/ 侧别过滤（Left / Right）。
- 增量求解靠 Changed 检测：眼参数变只重跑 Eye 系统；换衣只
  重跑贴合；macro 变才重跑身体 morph；表情权重变不重烘焙
  身份网格。
- 结构变更一律走 Commands，在同步点 apply；System 运行中不
  直接改 World 结构，避免 Query 失效与顺序不确定。
- Message 类型清单声明：`ParamChanged` / `AssetLoaded` /
  `AssetFailed` / `SolveRequested` / `BakeCompleted` /
  `ExportRequested` / `RegistryDriftDetected` /
  `BobCapabilityChanged`。Observer 做即时反应（标 Dirty、
  安排 Bake、拓扑不匹配进 Error）。

### 3.6 Resource 清单

```text
ProjectConfig        项目配置（资产包路径 / Bob 路径 / 输出目录）
TopologyRegistry     拓扑版本表（mpfb-base/1 为当前根契约）
ParameterRegistry    参数描述符表（清单宏生成，只读）
MaterialChannelRegistry 材质通道表（只读）
TargetIndex          morph target 索引（名 / 部位 / 范围 / 默认）
AssetCatalog         资产目录与加载状态
BobCapabilities      bob spec 解析出的能力集
ContractVersions     契约版本三元组（§8）
Clock / TtsClock     固定步长时钟 / played_sample_index 唯一时钟
Diagnostics          诊断汇总（Doctor 数据源）
BuildProfile         构建档位（预览 / 导出 / 批量）
```

---

## 4. App 宿主与 Plugin 系统（hb_app）

### 4.1 HumanApp

App 是容器，不是业务逻辑：持有主 World、Schedules、Plugin
Registry、AssetServer、ParameterRegistry、Diagnostics，管理
Runner、状态机、插件生命周期，对外统一 CLI / MCP / Editor 入口。

```rust
let mut app = HumanApp::new();
app.add_plugins((
    MinimalPlugins,
    MpfbDataPlugin::new(asset_pack),
    EyePlugin::new(),
    HairPlugin::new(),
    ClothingPlugin::new(),
    DeepParamPlugin::new(),
    BobCorePlugin::new(bob_path),
));
app.insert_resource(ProjectConfig { /* … */ });
app.add_systems(Schedule::Update, solve_macro_params);
app.run();
```

### 4.2 Runner 四型（同一 App，不同跑法）

| Runner | 用途 | 行为 |
|---|---|---|
| HeadlessRunner | CLI build / export | 跑一次完整 Schedule 后退出 |
| McpRunner | MCP tools | 请求驱动，每请求跑一轮 update / build |
| EditorRunner | 图形编辑器 | 常驻循环，参数变化增量求解 + 预览 |
| BatchRunner | 批量变体 | 多参数向量依次构建（并行后置） |

CLI、MCP、编辑器不是三套逻辑，是同一 App 的不同 Runner。

### 4.3 生命周期与状态机

```text
HumanApp::new
  → add_plugins
  → Plugin::build        只声明：注册 Component/Resource/Message/
                         Asset 类型/System/Set/参数/材质通道/MCP tool
  → Plugin::ready        依赖与能力检查，不过则大声失败
  → Plugin::finish
  → Plugin::cleanup
  → Startup Schedule
  → Main Schedule（单次或循环，依 Runner）
  → Shutdown
```

注册阶段不做重活；资产加载、求解、烘焙、Bob 调用全进 Schedule。

App 状态机：`Loading → Ready → Editing → Solving → Baking →
Mounting → Exporting`，异常进 `Error`。System 声明可运行状态
（run_if），防资产未就绪就求解、导出中改参数。

### 4.4 Plugin 接口与注册冲突

```rust
trait HumanPlugin {
    const ID: &str;
    const VERSION: &str;
    const API_VERSION: &str;
    fn dependencies(&self) -> &[&str];
    fn capabilities(&self) -> &[&str];
    fn build(&self, app: &mut HumanApp);
    fn ready(&self, app: &HumanApp) -> Result<(), PluginError>;
    fn finish(&self, app: &mut HumanApp);
    fn cleanup(&self, app: &mut HumanApp);
    fn doctor(&self, app: &HumanApp) -> DoctorReport;
}
```

每个插件声明：id（全局唯一）、version、api_version、dependencies、
capabilities、permissions（读文件 / 写文件 / 起进程 / 网络）、
assets（来源 / 许可 / 校验和）、parameter_namespace、
component_namespace、system_namespace。

注册冲突显式失败，不静默覆盖：Component 重名、参数 ID 重名、
System 重名、Asset 类型重名、材质通道重名、依赖缺失、
API 版本不匹配、拓扑版本不匹配。

第一阶段只内部插件（随引擎发布）；外部插件后置，形态为独立
进程 + NDJSON / MCP + hash pin，不动态加载代码进进程
（安全边界、崩溃隔离、版本握手都清楚）。

### 4.5 插件组

| 组 | 成员 | 用途 |
|---|---|---|
| MinimalPlugins | Ecs / Schedule / Asset / Params / Diagnostics / Message | 引擎骨架 |
| HumanDefaultPlugins | MpfbData / HumanCore / Eye / Material / Rig / BobCore | 人体构建默认 |
| DeepParamPlugins | Expression / ComponentParam / EyeMotion / Tts / GenrePack | 深度参数 |
| EditorPlugins | Editor / Inspector / Selection / UndoRedo / Preview | 编辑器（E6） |
| HeadlessPlugins | Cli / Mcp / Batch / Export | 无界面构建 |

应用 = 插件组组合：CLI = Minimal + HumanDefault + DeepParam +
Headless；MCP = 同上换 Mcp；Editor = Minimal + HumanDefault +
DeepParam + Editor。

---

## 5. System 调度（hb_app/schedule + hb_systems）

### 5.1 Schedule 阶段

```text
Startup → PreUpdate → Update → FixedUpdate → PostUpdate
        → Extract → Bake → Mount → Verify → Export → Last
```

| 阶段 | 职责 |
|---|---|
| Startup | 加载注册表、校验插件与契约、发现 Bob 能力、初始化资产目录、建默认 Character 或加载存档 |
| PreUpdate | 接收 CLI/MCP/Editor 输入、应用参数变更、处理 Message、推进 Clock/TtsClock、资产加载状态推进 |
| Update | 参数求解：校验钳制、macro 求解、morph 权重、表情求解、材质标量、发/衣/眼参数求解 |
| FixedUpdate | 确定性动态（固定步长）：眼动、眨眼、呼吸、咀嚼、TTS viseme、表情过渡、微表情、动画层混合 |
| PostUpdate | Dirty 传播、关系一致性、越界报告、诊断汇总、决定本轮 Bake 范围 |
| Extract | 主 World → 不可变 BuildSnapshot；Bob 只看快照，不看 World |
| Bake | morph 混合、deltas 叠加、身体/眼球/牙齿/头发/服装网格生成、材质贴图、sidecar manifest |
| Mount | 生成 .pipe：load 部件、skeleton、bind、clips、材质；仅 BobCorePlugin |
| Verify | Bob 检查回路（watertight/bbox/volume）、哈希、参数范围、许可清单、导出完整性 |
| Export | GLB / OBJ / 棚拍 / 预览 / 测量 CSV / 角色表 / sidecar 包；先写 staging，成功后原子改名 |
| Last | 清理临时状态、写诊断报告、更新 Doctor、备下一轮 |

Extract 的意义：编辑器继续改参数不影响正在导出的构建；构建
可复现；失败不污染主 World；Bob 同步变化只影响 Mount 层。

### 5.2 SystemSet 与顺序

```text
InputSet → ValidateSet → ParamSolveSet → ExpressionSolveSet
→ DynamicsSet → MaterialSolveSet → AssetResolveSet
→ DirtyPropagationSet → ExtractSet → BakeSet → MountSet
→ VerifySet → ExportSet → DiagnosticsSet
```

顺序显式声明（before / after），不靠注册顺序猜。表情求解内部
严格串行并钉死在 Set 内：

```text
viseme max 叠加 → 唇封抑制 → 27 对拮抗阻尼
→ 20 矫正 sqrt 自动触发 → 11 接触标量
```

### 5.3 System 元数据与执行器

每个 System 注册时声明：name、schedule、set、reads、writes、
before、after、run_if、exclusive、fallible。System 清单同样
X-macro 单一数据源（`systems!` 清单展开注册表 + 调度表 +
顺序约束 + Doctor 列表）。

第一版**确定性串行执行器**：可复现、好调试、插件顺序问题
早暴露、Bob 调用本就是独占瓶颈。接口预留并行执行器
（读写不冲突可并行、exclusive 串行、Commands 同步点、
Bake 按部件并行、Batch 多进程），先做对语义再谈并行。

### 5.4 动画曲线格式（FixedUpdate 产物）

统一曲线结构承载全部动态，通道命名与参数命名空间一致：

```json
{
  "schema": "human-curves/1",
  "fps": 30,
  "layers": [
    {"id": "idle",   "blend": "add",      "channels": {"breath": [[0,0.0],[2.1,1.0]]}},
    {"id": "expr",   "blend": "override", "channels": {"mouth.smile.l": [[0,0.2]]}},
    {"id": "viseme", "blend": "max",      "channels": {"viseme.aa": [[0,0.0]]}},
    {"id": "gaze",   "blend": "override", "channels": {"eye.look.l": [[0,0.1]]}}
  ]
}
```

- 周期运动（眨眼 / 呼吸 / 咀嚼）由求解层按节律参数展开成
  关键帧下发；节律参数进参数向量，可复现。HumanBuild 不重
  实现 DeepParam 的节律算法，只消费曲线与参数。
- TTS 双轨：语义轨标签 + 声学轨 viseme；`played_sample_index`
  唯一时钟写进 sidecar；60ms 前瞻缓冲是播放层的事，不进
  导出格式；冲突仲裁（说话时嘴部情绪 ×0.35）在求解层完成，
  曲线只留结果。
- 骨骼动画走 Bob 现有 `clips()`；morph 权重曲线走 sidecar，
  GLB morph 通用钩子落地后同序写入 GLB（§10 待拍板）。
- 过渡状态机（眉先行、嘴滞后、头滞后）在求解层展开，
  导出层只见曲线。

---

## 6. Asset 管线（hb_app/assets）

- `AssetServer` 加载，`Handle<T>` 类型化引用，`Assets<T>` 存储，
  Loader 按类型清单注册，资产有加载状态与依赖追踪，
  编辑器可热重载（E6）。
- 资产类型清单：`BaseMesh` / `MorphTargetSet` / `MacroTable` /
  `RigData` / `PoseData` / `ExpressionRegistry` / `TextureSet` /
  `HairPreset` / `WearPreset` / `AccessoryPreset` /
  `CurvePreset` / `MaterialPreset`。
- 资产元数据必填：来源、许可、版本、校验和、拓扑版本、依赖、
  大小、是否外置下载。缺一项 Doctor 报错。
- **mpfb2 CC0 资产包外置**：不进仓大文件、不进 Bob 二进制，
  保住 Bob 小文件卖点；离线工具 `hb_tools/pack_assets` 把
  base.obj / targets（macro 348 + 各部位）/ rigs / poses /
  expression units 102 / uv / textures 转 packed 格式。
  启动校验版本与哈希，不匹配明确报错。
- DeepParam 只消费 HumanBuild 导出的**索引清单**（target 名 /
  部位 / 范围 / 默认、骨骼名、pose 名、表情通道名），不复制
  资产；索引清单随资产包版本走，启动握手校验。
- 权威数据只认 HumanBuild 资产包：DeepParam 的编辑预览网格
  不进存档、不进导出，防两份数据漂移。

---

## 7. 领域系统要点

### 7.1 身体（HumanCorePlugin）

- 数据模型 = MakeHuman 范式：固定拓扑基模（19,158 顶点）+
  稀疏 morph delta + macro 参数组合插值 + 顶点组 / 权重 +
  mhclo 服装顶点匹配。
- 核心运算三个：morph 混合（基模 + Σ wᵢ·deltaᵢ，稀疏）、
  macro 求解（高层参数 → target 权重，规则是数据）、服装贴合
  （服装顶点绑基模三角面重心坐标，体型变化自动跟随）。
- 求解分工：macro 求解（参数语义）归 DeepParam / 内置默认规则；
  morph 混合（数据执行）归 HumanBuild。DeepParam 不在场时
  HumanBuild 用内置默认 macro 规则独立可用，Doctor 明示降级。
- 身份类（macro / 体型 / 头形 / 面部 deltas）**baked** 进基模
  网格，Bob 检查回路可验；表情 112 / viseme / 接触标量
  **运行时权重**不烘焙。genre delta packs 外挂权重包运行时叠加。

### 7.2 眼球（EyePlugin，活人感分水岭）

学 humanoit 算法、Bob 侧自研实现，眼周形状用 mpfb2 eyes
targets 68（mpfb2 管眼眶，算法管眼球）：

1. **解剖几何**：巩膜球 + 角膜隆起壳 + 虹膜盘，程序化生成；
   角膜透射 / 前房厚度打包，clearcoat 承载，瞳孔开合不重绘
   纤维图集。
2. **程序化贴图**：虹膜纤维 / crypts / contraction furrows /
   fractal / inner pigment 参数化（fibres / crypts / furrows /
   fractal / relief / iris depth / wetness / pupil response /
   seed / rotation，左右独立）；巩膜血管噪声 + 肤色渗透染色；
   整球图集烘焙，眼球滚动时眼角血管不穿帮。
3. **眼睑联动与泪膜**：眼睑是整身皮的一部分（AGENTS.md
   人模口径：禁止切皮 / CSG、五官在皮上），联动走皮面
   morph（眨眼 / 眼睑跟随权重），不构建独立遮蔽片网格；
   泪膜走皮面材质标量（clearcoat）+ 接触阴影，水线跟随
   皮面眼睑边缘。眼周 16 参数 / 侧
   （globe spacing/height/depth、
   lid lift、crease、hood、tear trough、canthus 等）映射到
   mpfb2 eyes targets + deltas，通用面部雕刻 mask 掉眼周区。
4. **运动节律**（FixedUpdate）：注视-扫视节律、微扫视
   （0.27–1.03s、指数衰减）、眨眼独立流（1.63–6.48s、11%
   双眨、13% 不完全眨、快下慢放 0.39s 波形）、瞳孔微振荡、
   眼睑跟随视线、squeeze 通道；**补 humanoit 没做的双眼辐辏**
   （近距目标两眼内聚）。
5. 材质承载用 Bob 现有 SSS / clearcoat / transmission；
   不引入外部渲染器。

### 7.3 表情与深度参数（DeepParamPlugin）

消费 Muse 注册表生成物（112 blendshapes：眉6 / 眼18 / 鼻颊10 /
嘴26 / 颌颈12 / 舌8 / 矫正20 / viseme12，34 对左右；
123 出口 = 112 + 11 接触标量）：

- 注册表顺序冻结，GLB morph 命名同序；新增尾部追加，
  禁止重排 / 改名；注册表哈希进 manifest，导出可追溯。
- 求值顺序由求解层保证（§5.2），HumanBuild 负责 sidecar
  落地与导出一致性复验（2000 随机组合有界不穿帮在
  HumanBuild 侧复跑）。
- 表情库 / 过渡状态机 / 微表情 / 主播预设三层播放 / TTS
  双轨，全部展开为 §5.4 曲线消费。
- 元件参数面按 AGENTS.md 人模口径分流（整身一张皮、禁止
  切 / CSG、五官在皮上）：独立元件槽位仅三类——眼球
  （左 / 右）、牙（上下牙列，含逐牙 32 颗 352 控制）、头发
  （发型 / strand groom，胡须归头发类），每类独立 manifest
  条目、换体型锚点跟随、参数调整只重烘焙该件；其余参数
  （眉睫、唇上下半唇、皱纹十区、皮肤痣斑痘疤、舌、性别 /
  年龄 / 八族裔混血、光泽、视力等）不设部件槽位，落点是
  皮面 morph 权重 / delta 或纹理 / 材质标量。耳穿孔位点、
  口罩面纱等配饰 / 非人体本体按各自口径独立，不承载五官。
- 成人限定 / genre 等特殊包走独立 sidecar 包 + 自有 manifest
  声明，不进基座。

### 7.4 发与衣（HairPlugin / ClothingPlugin）

- 发：学 humanoit hair-studio 的股引导线组织，求解承载先用
  Bob fur / coat，strand groom（guide → lock → strand →
  cards）为目标形态；引导线格式独立版本化，P2 前只认预设
  ID + 参数，不认自由引导线（接口防膨胀）。
- 衣：先 mhclo 顶点匹配贴合（mpfb2 概念），2D 版型 → 缝合
  → 布料垂坠最后（humanoit clothing 工作流，求解在
  HumanBuild 侧），是否做看 E3–E5 反馈。布料产物若由
  DeepParam 求解，形态是烘焙网格序列，HumanBuild 只挂载；
  E5 前不开放此接口。

### 7.5 材质（MaterialPlugin）

标量通道注册表（清单宏）：每通道声明 ID、范围、单位、默认值、
绑定材质槽、映射到 Bob 材质参数的公式。口径示例：

- 光泽（发 / 皮肤 / 唇）→ `roughness = 1 - gloss`，唇 / 眼白
  水灵另加 clearcoat；
- 湿润（泪膜 / 唾液 / 皮肤）→ clearcoat + transmission，
  唾液标量同时驱动高光强度；
- 泛红（皮肤 / 耳 / 鼻尖）→ SSS 颜色与强度插值；
- 角膜 → transmission + IOR 直达，瞳孔脉动 → 虹膜贴图
  uniform / 缩放通道。

静态标量进 `materials/slots.json`；时变标量（泛红随情绪、
唾液随进食）进曲线通道。映射公式归 HumanBuild（贴 Bob 材质），
标量语义与范围归 DeepParam。程序化贴图（虹膜 / 巩膜）由
HumanBuild 生成进 textures/，参数仍走参数向量。

### 7.6 元件 sidecar 组装约定

每角色一个目录包，`manifest.json` 唯一入口：

```text
character/
  manifest.json
  params.json            参数向量存档（角色存档本体）
  meshes/    body.glb  eye-l.glb  eye-r.glb  teeth.glb  hair.glb  wear-*.glb
  morphs/    weights.json  deltas.bin
  materials/ slots.json  textures/
  curves/    gaze.json  blink.json  tts-viseme.json
```

manifest 每件声明：id、网格文件、锚点（骨骼名或基模三角面
重心坐标）、变换、材质槽、蒙皮方式（自动 / 显式权重）、
morph 集引用、可见性、LOD、校验和。

钉死四条：坐标系冻结（米、Y-up、原点地面中心、左右
`*.l / *.r`）；人模口径（AGENTS.md 永久规则）：整身一张皮
MPFB2 白模（`mpfb-base/1`，19,158 顶点）+ morph 位移 +
纹理，五官在皮上，禁止切皮、禁止 CSG 拼头 / 拼脸 / 拼
五官，独立元件槽位仅眼球（左 / 右）、牙（上下牙列）、
头发（发型 / groom，胡须归头发类）三类，鼻 / 耳 / 唇 /
眉 / 睫 / 舌 / 眼睑等不设独立槽位；服装等非人体本体不在
此规则内、各自独立网格，组装靠 manifest；拓扑版本
`mpfb-base/1` 钉死顶点数与索引序，升级 = 大版本 + 迁移
工具；权威数据只认资产包，预览网格不进存档 / 导出。
`face_parts` 独立拼装路线已废弃、仅历史实验（人头重启
换方法：皮上 morph + 纹理塑五官 + 三槽位）；`human_full`
按此重组未完成前登记残余，不冒充已完成。

---

## 8. 契约（两份，契约不变实现可换）

### 8.1 契约一：参数向量 JSON（编辑 → 求解）

```json
{
  "schema": "human-params/1",
  "topology": "mpfb-base/1",
  "params": {
    "macro.age": 0.42,
    "macro.sex": 0.7,
    "face.nose.width": 0.3,
    "eye.iris.fibres": 0.8,
    "eye.pupil.response": 0.5
  },
  "morph_weights": { "...": 0.0 },
  "deltas": [],
  "assets": { "hair": "hair/style-07", "wear": ["shirt-03"] },
  "materials": { "...": {} },
  "curves": { "...": {} }
}
```

- 参数 ID 全局唯一带域前缀；history 点分键原样保留，拍平
  变量名带映射表（双射校验）。
- 两级参数：高层语义参数必填；`morph_weights` 可选携带
  （带了直接混合快路径、可复现；不带走内置默认规则）。
- 面部标记点雕刻产物落成 morph 权重或稀疏 deltas（顶点索引
  + 位移，绑拓扑版本），不能是编辑器内部状态。
- 每参数声明 type / range / default / unit；编辑层钳制，
  挂载层防御性钳制并报告越界，不静默改值。
- 角色存档 = 这份 JSON（ECS Scene 序列化：entities /
  components / asset handles / 参数值 / 契约版本 / 拓扑版本），
  不是烘焙网格；存档 round-trip 必须无损。

### 8.2 契约二：烘焙产物包（求解 → 挂载）

即 §7.6 的 sidecar 目录包 + §5.4 曲线 + 材质 slots。
眼球参数 + 运动节律、面部 deltas、表情权重、发衣预设引用
都经此契约进入挂载层；DeepParam 永不直接写 `.pipe`。

### 8.3 版本线

三条独立版本线，契约居中：

| 版本线 | 内容 | 影响面 |
|---|---|---|
| Bob 版本 | tested 1.3.3 起，每日同步 | 只影响生成的 `.pipe` |
| 契约版本 | `human-params/1` + `topology mpfb-base/1` + `human-curves/1` | DeepParam 与 HumanBuild 共同遵守 |
| 实现版本 | 各自自由演进 | 启动握手互报契约版本 |

握手不匹配拒绝并说明，不带病运行。破坏性契约变更升大版本
并给迁移工具；参数只能尾部追加、禁止改名重排、废弃走
deprecation 保留一版。

### 8.4 对外接口

对外只有一个 MCP 入口（McpPlugin）：`human_spec`（参数表转发
注册表）/ `human_build`（参数向量 → 产物包）/ `human_doctor`
（插件在场 / 版本 / 契约 / 资产 / Bob 能力统一报告），
DeepParam 的 `human_params_validate` / `human_params_solve` /
`human_eye_motion` 并入同一 server。agent 只认一个插件面。

---

## 9. 每日同步对拍（Sync / QA Framework）

Bob 上游每天同步：`git submodule update --remote bob` 把
`bob/` 指针更新到官方 `bndrwe/bob` 最新（submodule 内不做
本地改动，指针提交即同步记录），同步后自动跑对拍套件，
任一红即回退到旧 submodule 指针并报警：

1. `bob spec` 快照 diff——原语增删改名第一时间可见；
2. 生成 `.pipe` golden 对比——同一参数向量生成的挂载脚本
   逐字比对；
3. 烟雾 eval：plate 示例 + human fixture 角色各一遍，
   Bob 检查回路全绿；
4. 契约测试：参数 spec diff（新增 / 改名 / 范围变化）、
   112/123 注册表哈希、索引清单版本校验；
5. 兼容矩阵（Bob 版本 × 契约版本）随 release 发布。

DeepParam 侧漂移同理：注册表生成物哈希三处校验（生成物 /
manifest / Doctor），不一致大声失败。若将来走 fbx 式 overlay
出 `bob-human`，锚点编辑恰一次否则大声失败，同步 = 重跑
overlay（E7 后评估，默认不走）。

负向探针常驻（不因修复删除）：未知键、越界、哈希不一致、
契约不匹配、资产缺失、DeepParam 缺席降级、注册重名、
畸形 JSON / packed 资产——全部断言大声失败且无产物残留。

---

## 10. 阶段任务拆解与验收（E0–E7）

每阶段小步交付：可跑、有测试、有对拍；报测试数、与源
（JS/MPFB/注册表）差分、残差清单。未验收不进下一阶段的
依赖项（无依赖的并行项标注）。

### E0 ECS 内核（hb_ecs）

- [ ] World / Entity（ID + generation）/ Component 存储
      （table + sparse 两类）
- [ ] `components!` 清单宏：struct + impl + 存储注册 +
      默认值 + 描述符表一处展开
- [ ] Query（With / Without / Added / Changed / Removed /
      关系 / 侧别过滤）
- [ ] Commands 延迟结构变更 + 同步点 apply
- [ ] Resource / Message / Observer
- [ ] Change detection（Changed 标记与清除时机）

验收：能 spawn Character 部件树、Query 增量标记 Dirty；
清单宏展开结果用 `rattle expand` 抽查；ECS 自测全绿；
无反射代码路径（grep 审计：无运行时类型查询）。

### E1 App + Plugin + Schedule（hb_app）

- [ ] HumanApp / Runner 四型（Headless / Mcp 先行，
      Editor / Batch 占位报错不假装）
- [ ] Plugin 接口 / Registry / Groups / 生命周期
- [ ] Schedule 阶段 + SystemSet + `systems!` 清单宏 +
      确定性串行执行器
- [ ] App 状态机 + run_if
- [ ] Diagnostics / Doctor 骨架
- [x] 删除 `humanbuild.py` 骨架，入口切 Rattle 二进制（2026-12-29，AGENTS.md 明禁 .py）

验收：插件注册冲突逐项报错（负向探针齐全）；System 顺序
可打印可测试；空 App 跑完整 Schedule 退出码正确。

### E2 Asset + 参数注册表（hb_app + hb_domain + hb_tools）

- [ ] AssetServer / Handle / Loader / 加载状态 / 依赖图
- [ ] `params!` 参数清单宏 + 描述符表 + 校验 / 默认 /
      spec 生成
- [ ] Component 描述符与 Scene 存档序列化 round-trip
- [ ] `hb_tools/pack_assets`：mpfb2 CC0 数据转 packed
      资产包（基模 / targets / macro / rig / poses /
      expression / uv / textures）+ 许可清单 + 校验和
- [ ] `hb_tools/index_export`：索引清单导出

验收：参数 spec 由清单生成且与清单逐项一致；存档
round-trip 无损；资产包校验和与许可清单齐全；索引清单
可被 DeepParam 消费并通过版本握手。

### E3 人体域插件（身体 MVP）

- [ ] MpfbDataPlugin / HumanCorePlugin / MaterialPlugin /
      BobCorePlugin 注册与能力声明
- [ ] macro 求解（内置默认规则）+ morph 混合 + deltas 叠加
- [ ] Extract / Bake / Mount / Verify / Export 全链
- [ ] rig 数据映射 Bob 骨骼、bind 自动蒙皮、clips 命名动画
- [ ] MCP 单入口三工具（spec / build / doctor）

验收：一份参数向量出带 skin + clip 的 GLB；改
age / sex / weight 体型正确变化（差分断言）；Bob 检查
回路全绿；DeepParam 缺席降级路径明确报错不假装；
同一输入两次构建产物一致。

### E4 眼球与动态（与 E3 并行，活人感分水岭）

- [ ] EyePlugin：巩膜球 + 角膜壳 + 虹膜盘程序化几何
- [ ] 虹膜 / 巩膜程序化贴图 + 整球图集烘焙
- [ ] 眼睑皮面 morph 联动（不做独立遮蔽片）/ 泪膜 /
      接触阴影材质承载
- [ ] 眼周 16 参数 / 侧映射 mpfb2 eyes targets
- [ ] eye-motion FixedUpdate：扫视 / 微扫视 / 眨眼 /
      瞳孔振荡 / 眼睑联动 / **双眼辐辏**
- [ ] 眼动曲线导出（human-curves/1）

验收：棚拍特写角膜透射 / 泪膜 / 眼睑接触阴影成立
（渲染图人工核 + 像素差分基线）；注视近距目标两眼内聚
（几何断言）；眨眼 / 扫视节律参数同种子可复现。

### E5 深度参数插件接入

- [ ] DeepParamPlugin：注册表生成物消费 + 哈希三处校验 +
      点分键映射表生成与双射校验
- [ ] 表情 112/123 权重 sidecar 落地 + 求值顺序复验
      （2000 随机组合有界不穿帮）
- [ ] 表情库 / 过渡 / 微表情 / TTS 双轨曲线接入
- [ ] 元件按人模口径接入（AGENTS.md：单皮 + morph + 纹理、
      禁止切 / CSG）：独立槽位仅牙 → 头发（胡须归头发类、
      strand groom）两类在此接入（眼球见 E4）；眉睫 / 唇 /
      舌等五官与皮肤皱纹走皮面 morph + 纹理，不开部件
      槽位；耳首饰 → 口罩面纱 → 服装贴合为非人体本体，
      按各自口径独立
- [ ] MCP 并入 validate / solve / eye_motion

验收：权重顺序 / 哈希 / sidecar 与导出一致；每件独立
manifest、换体型锚点跟随、只重烘焙该件；GLB morph 钩子
未落地前烘焙兜底标注诚实（「表情已烘焙 / 权重在
sidecar」），不假装运行时可用。

### E6 编辑器框架

- [ ] EditorRunner 常驻循环 + 增量求解（Changed 驱动）
- [ ] Inspector 由参数描述符表自动生成（非反射）
- [ ] Selection / 标记点拖拽 / Undo-Redo 命令日志
- [ ] 预览刷新（Bob fast 渲染回传）/ 资产热重载
- [ ] 测量 CSV / 角色表导出（学 humanoit 组织）

验收：拖滑杆只重跑受影响 System（调度日志断言）；
预览可刷新；Undo/Redo 后参数向量与存档一致。

### E7 同步自动化与优化

- [ ] Bob 每日同步 + §9 对拍套件进 CI
- [ ] Batch 并行 / Bake 按部件并行（语义不变差分验证）
- [ ] 热系统原生化评估（morph 混合 / 眼球贴图 / strand /
      布料）：接口仍由 System 调用，不改 ECS 架构
- [ ] 兼容矩阵发布；overlay `bob-human` 是否值得再评估

验收：连续一周每日同步对拍全绿，或红得明确（停旧版 +
报警），无静默漂移；并行产物与串行逐字节一致。

---

## 11. 明确不做 / 后置 / 证明债

不做：完整 Bevy 渲染器、窗口 / 输入 / 物理引擎、顶点做
Entity、动态加载代码进 Bob 或 HumanBuild 进程、插件直接
写 `.pipe`、第一版并行 ECS、自研人体基模拓扑、拿 humanoit
资产、抄 mpfb2 GPL 代码、任何反射。

后置：外部进程插件、Editor 多 SubApp（第一版单 World +
Extract 快照，接口预留）、版型布料求解、自由引导线头发、
overlay `bob-human`。

证明债：全部模块 `--unproved` 先行；confined 纪律从第一天
守（只有 cli / bob_core 做 IO）；债清单随阶段更新，补证明
顺序按风险：morph 混合索引安全 → 参数校验 → 曲线求值 →
其余。未证明不冒充已证明，Doctor 明示。

---

## 12. 待拍板（默认建议，审核时确认）

1. **GLB morph 通用钩子**：向 Bob 提通用 morph target 导出 +
   clip 权重（fbx 侧已有 shapes 先例，不带 human 语义）。
   默认：提。未落地前 sidecar + 烘焙兜底。
2. **显式蒙皮权重导入**：`bind(weights=…)` / load 读 GLB
   skin weights，mpfb 精确权重才用得上（当前只能自动权重，
   最大精度损失）。默认：提，同样通用钩子。
3. **拓扑锁定**：`mpfb-base/1` 绑定 MakeHuman 生态。
   默认：接受。
4. **宿主形态**：全 Rattle、单 World + Extract 快照、串行
   执行器、内部插件先行、Bob 零钩子先跑通。默认：按此。
5. 其余通用钩子候选（`.pipe include/import`、外部 spec
   topic、顶点色 / 自定义属性直通）排在 1、2 之后，
   有真实阻塞再提，不预先索取。

---

## 附：与既有工作的关系

- Bob Rattle 版已编通（1.3.3，`build-daxiong/bob`，
  `tools/build-rattle.sh` 可复现，免校验 `--unproved`）。
- 本仓根现有骨架（DESIGN.md / plugin.json /
  humanbuild.py / examples / skills / tests）为 Python 方案，
  按铁律 1 在 E1 切 Rattle 并删除 Python 实现；plugin.json
  的清单语义（兼容版本 / engine_changes=none / MCP tools /
  资产许可）保留并迁移。
- Muse 深度参数模块（112/123 注册表、表情库、眼动、TTS、
  元件参数面）已完成独立模块未集成；接入点为 E5，
  E0–E4 只留接口（参数清单占位、sidecar 槽位、曲线格式），
  不实现外挂功能，不堵路。
- 本清单不告知 Muse 侧新方向（Bevy ECS / engine 分层）；
  对外契约仍是 §8 两份，内部架构演进不改变契约面。

---

## 附2：Bevy 全模块覆盖（2026-12-29 用户定）

全部抄 Bevy 所有模块，除了 UI、2D 之类，其他 3D 一律照抄，
底层用 bob 替换（接口/语义抄 bevy，执行降为 bob `.pipe` +
`eval --fast/--preview/--render`，wgpu/窗口不抄）。

已覆盖映射：bevy_ecs→hb_ecs、bevy_app/state/time→hb_app、
bevy_asset/world_serialization→hb_asset、bevy_math/transform→
hb_math、bevy_animation/curve→hb_anim、bevy_render→hb_render
（线9，RenderApp/Extract/RenderGraph）。

扩线覆盖（新 crate，逐节直接写编测）：
- 线10 camera/light：bevy_camera/camera_controller/light →
  hb_camera、hb_light（bob camera()/light() 底层）
- 线11 mesh/material/pbr：bevy_mesh/material/pbr →
  hb_mesh、hb_material、hb_pbr（bob load()/mat() 底层；
  hb_plugins_material 为人体皮肤域，不混）
- 线12 pipeline：bevy_core_pipeline/post_process/anti_alias →
  hb_core_pipeline、hb_post_process（bob render spp/size/
  fast 底层，pass 组织抄 bevy）
- 线13 scene/gltf/image：bevy_scene/gltf/image/color/shader →
  hb_scene、hb_gltf、hb_image、hb_color、hb_shader
  （bob load/GLB 导出底层；shader 只抄组织与参数面，
  不抄 WGSL 执行）
- 线14 gizmos/picking/shape：bevy_gizmos/gizmos_render/
  picking/shape/solari/extract → hb_gizmos、hb_picking、
  hb_shape（bob 几何原语底层）
- 余项排队：audio/tasks/diagnostic/log/settings/annotations/
  bsn/fuzzy/internal/platform/utils/ptr/input（非 UI/2D 的
  逐个登记取舍，不静默漏）

不抄：UI 全家、2D sprite 全家、window/winit/android/
clipboard/gilrs、proc-macro 全家、bevy_reflect（禁反射）。
