# 线 3 台账：Asset / Scene / 序列化（hb_asset）

> 阶段：P0 取/舍 + P1 转写 + P2 扫描不同（2026-12-29，见 §6）
> + 热重载状态机小节（2026-12-29，见 §8，blocked 16→14）
> + LoadedFolder 文件夹资产小节（2026-12-29，见 §9，blocked 14→13）。
> 未编译（任务令）、未运行参考代码。「抄完 / 一致 / 能跑」三口径分开：
> §1–§5 报抄完口径，§6 报 P2 一致性扫描，能跑是 P3 编译+自测+smoke。
>
> **证明债（用户铁律补充）**：Rattle 编译禁止验证，oracle 一律
> `--unproved`，不查证明。本线代码按 confined 写（只有 cli 层做 IO），
> 证明债在此登记，不为证明改写法；补证明顺序按 PLAN §11 风险序，
> hb_asset 侧优先参数校验与 scene codec 索引安全。

## 0. 参考与许可

| 参考 | 位置 | 规模（实测） | 许可 |
|---|---|---|---|
| bevy_asset | `~/workspace/refs/bevy/crates/bevy_asset/src/` | 39 文件 / 25,209 行 | MIT OR Apache-2.0，保留归属（lib.rt 头注） |
| bevy_scene | `~/workspace/refs/bevy/crates/bevy_scene/src/` | 9 文件 / 6,839 行 | 同上 |
| bevy_world_serialization | `~/workspace/refs/bevy/crates/bevy_world_serialization/src/` | 10 文件 / 4,553 行 | 同上 |
| 合计（分母） | | **58 文件 / 36,601 行** | |

语法依据只读 `~/workspace/slabob/src/*.rt`（macro_rules、derive
Clone/Copy/PartialEq/Debug/Drop、Vec/String/Arc/Mutex、Result/?）。
slabob 未出现的 std 表面（`Arc::strong_count`、`std::mem::replace`、
`Vec::swap`、元组序比较）在代码中使用，P3 编译时核对，登记于 §5。

## 1. 产出（crates/hb_asset/src/，全 Rattle，无 Python，禁反射）

| 文件 | 行数 | 内容 |
|---|---:|---|
| lib.rt | 83 | 模块与再导出、归属声明 |
| util.rt | 236 | confined 辅助：整数/十六进制文本、FNV-1a、注册表 id 校验 |
| error.rt | 129 | AssetError（15 类大声失败） |
| handle.rt | 465 | `Handle<T>`（Strong/Uuid）、`AssetId<T>`、UntypedHandle、AssetPath（label、拒 `..`/绝对路径）、Asset trait（packed decode/encode） |
| metadata.rt | 402 | 资产元数据：来源/许可/版本/校验和/拓扑版本/依赖/大小/外置，必填校验 |
| loader.rt | 618 | AssetLoader、LoadContext（依赖+labeled 子资产）、`loaders!`/`asset_types!` 清单宏、14 资产类型、13 packed loader（loaded-folder 无 file loader，§9） |
| assets_store.rt | 415 | `Assets<T>`（generation 槽位）、AssetEvent<T> 五型 |
| server.rt | 866 | AssetServer：目录、load/load_untyped/add/add_with_uuid、provide_bytes、ReloadState（拆分后） |
| server_pump.rt | 868 | pump 确定性加载（含热重载落地）、依赖解析、labeled 解析、失败保留旧 payload |
| server_query.rt | 267 | LoadState/依赖/递归状态查询（环大声失败）、poll_unused、Doctor 行（含 reload 状态/代数、folder members） |
| server_reload.rt | 414 | 热重载状态机：reload/notify_source_modified/provide_reload_bytes/cancel/pending、依赖者排队（folder 不排队，§9） |
| folder.rt | 759 | LoadedFolder（type 14）+ `load_folder` typed manifest、规范排序、刷新 Modified/代数、严格 id-snapshot codec（§9） |
| params.rt | 702 | `params!` 参数注册表描述符（替代反射）：校验/默认值/ParamSet/迁移/spec_text；内置 PLAN 明名 9 参数 |
| scene.rt | 569 | Scene 存档=参数+结构：human-scene/1 确定性文本 codec（发射+校验）、拒烘焙网格 |
| scene_parse.rt | 773 | 严格解析器 + codec 辅助（escape/排序/lookup） |
| selftest.rt | 757 | 负向探针与自测，`run_all()` 158 项检查（61 + P2 新增 10 + 热重载 39 + folder 48） |
| selftest_reload.rt | 327 | 热重载状态机自测与负向探针（run_all 调用，39 项） |
| selftest_folder.rt | 487 | LoadedFolder 自测与负向探针（run_all 调用，48 项） |
| **合计** | **9,137** | 单文件 ≤1,000 ✓（AGENTS.md 现行上限），语义文件名 ✓ |

设计要点（与 PLAN 对齐）：

- 注册信息单一数据源：`asset_types!`（14 型，id 显式稳定、尾部追加）、
  `loaders!`、`params!` 一条清单展开描述符表+id 常量+查表。
  运行时不存在发现参数/类型/loader 这回事，表外一律未知键大声失败。
- 资产载荷是 packed 字节（PLAN §2）：loader 产出 packed bytes，
  `Asset::decode` 转 typed 值；无 erased `Any` 盒、无反射。
- 加载确定性串行：cli（唯一 IO 层）`provide_bytes` 供字节，
  `pump()` 按目录序跑 loader；同输入同序同事件（铁律 7）。
- 热重载同分工：cli watcher 报变更路径（`reload`/
  `notify_source_modified`）→ server 状态机排队目标+依赖者 →
  cli `provide_reload_bytes` 供新字节（可带新 metadata，成功才换）
  → `pump` 原子换 payload 并发 Modified；失败保留旧 payload/
  旧 metadata、记 ReloadState::Failed，不假绿（§8）。
- 文件夹同分工：cli 递归枚举目录（IO）→ typed manifest
  （路径+类型名）→ `load_folder` 校验/排序/启动成员加载，
  LoadedFolder 条目依赖全体成员，递归状态等全体（§9）。
- 角色存档 = 参数向量 + Entity/Component 结构 + 资产引用 +
  可选 morph 权重，非烘焙网格；f32 以位模式存档，round-trip 无损；
  规范形排序，同一存档逐字节一致。
- 元数据六必填（来源/许可/版本/校验和/拓扑/依赖）+ 大小/外置；
  拓扑锁 `mpfb-base/1`，不匹配拒绝运行。

## 2. 取/舍清单（分母 = 58 源文件，逐项登记）

类别：**转写**=语义落码；**概念**=形态/概念转写、实现按 HumanBuild
约束重做；**舍**=显式不抄（注明理由/归属）；**blocked**=后置登记（§5）。

### bevy_asset（39）

| 源文件 | 类别 | 目标 / 理由 |
|---|---|---|
| assets.rs | 转写 | assets_store.rt `Assets<T>` |
| event.rs | 转写 | AssetEvent<T> / UntypedAssetEvent |
| handle.rs | 转写 | handle.rt `Handle<T>` Strong/Uuid（bevy 现行亦无 Weak） |
| id.rs | 转写 | AssetId<T>/UntypedAssetId/AssetIndex generation |
| lib.rs | 概念 | Asset trait/注册形态→清单宏；AssetPlugin 接线归线 2 hb_app |
| loader.rs | 转写 | AssetLoader/LoadContext/LoadedAsset/labeled |
| loader_builders.rs | 概念 | NestedLoadBuilder→LoadContext::depend_on；builder API 不照搬 |
| meta.rs | 概念 | AssetMeta 形态→metadata.rt（字段集按 PLAN §6） |
| path.rs | 转写 | AssetPath+label；绝对/`..` 路径大声拒绝（不做 unapproved 模式） |
| server/mod.rs | 转写 | server.rt AssetServer/load 状态/依赖状态 |
| server/info.rs | 转写 | 目录条目/Doctor 行 |
| server/loaders.rs | 转写 | loader 注册与冲突检查 |
| io/mod.rs | 概念 | AssetSource→cli 供字节 provide_bytes（confined） |
| io/memory.rs | 概念 | 内存字节源→provide_bytes/add |
| asset_changed.rs | 舍 | AssetChanged Query 过滤归线 1 ECS；Modified 事件在本线 |
| common_loaders/mod.rs | 舍 | RON loader 不引入 |
| common_loaders/ron.rs | 舍 | RON 格式不引入；packed+scene 文本 codec 替代 |
| direct_access_ext.rs | 舍 | ECS 直达扩展归线 1 |
| io/android.rs | 舍 | 平台 IO 归 cli 层 |
| io/embedded/mod.rs | 舍 | 嵌入资产归 cli/打包线 |
| io/embedded/embedded_watcher.rs | 概念 | watcher IO 归 cli；server 侧热重载状态机→server_reload.rt（§8） |
| io/file/mod.rs | 舍 | 文件 IO 归 cli 层 |
| io/file/file_asset.rs | 舍 | 同上 |
| io/file/sync_file_asset.rs | 舍 | 同上 |
| io/file/file_watcher.rs | 概念 | 同上：cli 监听文件、调 notify_source_modified，本线状态机落地 |
| io/gated.rs | 舍 | 异步门控源，随异步加载 blocked |
| io/processor_gated.rs | 舍 | 处理器门控，随 processor blocked |
| io/source.rs | 舍 | 多源注册表归 cli/资产包线；本线单目录 |
| io/wasm.rs | 舍 | 平台 IO |
| io/web.rs | 舍 | 平台 IO/网络 |
| reflect.rs | 舍 | 反射铁律禁止；清单宏描述符替代 |
| render_asset.rs | 舍 | 渲染资产归渲染侧（不抄渲染器） |
| folder.rs | 概念 | LoadedFolder→folder.rt；目录枚举 IO 归 cli，typed manifest 入 server（§9） |
| processor/log.rs | blocked | 资产处理管线后置 |
| processor/mod.rs | blocked | 同上 |
| processor/process.rs | blocked | 同上 |
| processor/tests.rs | blocked | 同上（其测试随管线） |
| saver.rs | blocked | 通用 AssetSaver 后置；scene serialize 是本线存档 saver |
| transformer.rs | blocked | AssetTransformer 后置 |

小计：转写 11 / 概念 8 / 舍 14 / blocked 6 = 39 ✓

### bevy_scene（9）

| 源文件 | 类别 | 目标 / 理由 |
|---|---|---|
| scene.rs | 概念 | Scene 依赖/结构形态→SceneArchive（参数+结构） |
| scene_component.rs | 概念 | SceneComponentInfo→ComponentDescriptor/FieldDescriptor |
| lib.rs | 概念 | Scene/模板体系不照搬（反射/模板）；依赖概念入存档校验 |
| macro_utils.rs | 舍 | bevy 宏工具，Rattle 清单宏自备 |
| resolved_scene.rs | blocked | Scene patch 解析/应用后置（需 World，线 1/2） |
| scene_list.rs | blocked | SceneList 后置 |
| scene_patch.rs | blocked | ScenePatch 后置 |
| spawn.rs | blocked | spawn 进 World 归线 1/2 接线 |
| spawn_system.rs | blocked | 同上 |

小计：概念 3 / 舍 1 / blocked 5 = 9 ✓

### bevy_world_serialization（10）

| 源文件 | 类别 | 目标 / 理由 |
|---|---|---|
| dynamic_world.rs | 概念 | DynamicWorld/DynamicEntity 形态→SceneArchive/SceneEntity |
| lib.rs | 概念 | 序列化插件形态；接线归线 2 |
| serde.rs | 概念 | 序列化器形态→scene.rt 严格文本 codec（非 RON/反射） |
| world_asset.rs | 概念 | WorldAsset→SceneArchiveAsset 资产类型（id 13） |
| world_asset_loader.rs | 概念 | WorldAssetLoader→scene-archive-packed loader |
| components.rs | 舍 | 反射组件注册，清单宏替代 |
| dynamic_world_builder.rs | 舍 | 反射提取 World，禁止；存档由描述符表驱动构建 |
| reflect_utils.rs | 舍 | 反射铁律禁止 |
| world_asset_spawner.rs | blocked | 实例 spawn/InstanceId 归线 1/2 接线后置 |
| world_filter.rs | blocked | WorldFilter 后置（随 spawn） |

小计：概念 5 / 舍 3 / blocked 2 = 10 ✓

### 总账（不跨线求和，仅本线分母）

| 类别 | 文件数 | 占比（本线分母 58） |
|---|---:|---:|
| 转写 | 11 | 19% |
| 概念转写 | 16 | 28% |
| 舍（显式登记） | 18 | 31% |
| blocked（后置登记） | 13 | 22% |
| **合计** | **58** | 100% |

口径声明：分母是源文件数，不是源行数；「转写+概念」= 映射条目落码
（P1 抄完口径）。一致性（P2 差分）与能跑（P3 `--unproved` 编译+
自测）尚未进行，不冒充。

## 3. 自测与负向探针（selftest.rt + selftest_reload.rt + selftest_folder.rt，158 项）

覆盖：三注册表校验与计数（13 loader / 14 资产类型 / 9 参数）；
AssetPath 拒 `..`/绝对/空段/空 label；Handle 类型标签不匹配；
元数据缺字段、校验和不一致、拓扑版本不匹配；Assets<T> 事件序、
remove 后 stale id、槽位复用 generation；Server typed load→
provide→pump→decode、依赖递归状态、labeled 子资产、依赖环；
missing loader、untyped 扩展名歧义、重复目录、未知资产类型、
reload 未知路径；poll_unused；热重载状态机 39 项（selftest_reload：
目标+依赖者排队、旧 payload 保留、Modified 非 Added、代数只在成功
时涨、陈旧 metadata 校验和拒绝、普通 provide_bytes 拒绝已加载、
重复供字节/在途 reload/无请求供字节/空取消大声失败、loader 失败
与 labeled 消失原子保留、容器+labeled 同步更新、watcher 通知入口）；
LoadedFolder 48 项（selftest_folder：manifest 加载+规范排序+预登记
成员复用、递归状态等全体、相同刷新静默/变更刷新 Modified+代数+
移除成员 unused、空文件夹、内存 add、坏 manifest 七类原子拒绝、
folder 唯一入口守卫、codec uuid round-trip 与五类畸形拒绝）；
参数未知键/越界/错型、默认值、
迁移 rename/add；Scene round-trip 无损+规范形稳定、篡改校验和、
未知关键字、烘焙组件、未知参数、非存档字段。
全部为返回 Result 的检查函数，无测试框架假设，P3 由 hb_cli/测试
运行器调用 `selftest::run_all()`。

## 4. 与其他线的接口面（冲突上报主线裁决）

- 线 1（hb_ecs）：SceneEntityId 是存档形 Entity id（index+generation）；
  spawn 映射 saved id→live id 归线 1/2。ComponentDescriptor 表由
  hb_domain 的 components! 清单生成，本线只定形状。
- 线 2（hb_app）：AssetServer/Assets<T>/参数注册表作为 Resource 的
  接线、Plugin::build 注册、PreUpdate pump/poll_unused 调度归线 2。
- cli（IO 层）：文件 watcher 归 cli；变更时调
  `notify_source_modified(path)`，按返回/pending_reloads 路径重读
  文件并 `provide_reload_bytes`（新 metadata 一并给），再 pump。
  本线不做 IO、不假装已监听。文件夹同理：cli 递归枚举目录、
  按 pack manifest 给每个成员命名类型，调
  `load_folder(folder, members)`；目录增删时重新枚举再调一次
  即刷新（§9），成员字节仍走 provide_bytes + pump。
- 线 5（hb_domain）：完整参数表与各资产类型 payload 语义归 domain；
  本线 14 型是 packed 载体+注册表（loaded-folder 除外，§9），domain 以同 type id/name 接管
  decode 语义。内置 9 参数仅 PLAN 明名者，domain 表用同一描述符 API。
- DeepParam：消费其注册表生成物+哈希（PLAN §3.4），本线只提供
  描述符/校验/spec 面，不复制其实现。

## 5. blocked / 残余登记（不假修）

1. **热重载残余**：server 状态机已落地（§8）；文件监听 IO 本身归
   cli（confined），cli 尚未接 watcher 时热重载只能由调用方手动
   `reload` 触发。同路径多类型条目 reload 大声 DuplicateId（字节
   无法按路径路由，不猜）；LoadedFolder 文件夹级刷新已落地
   （§9，重新枚举 manifest），成员内容重载不排 folder。
   失败保留旧 payload 是与 bevy 的有意偏差（§8）。
2. **异步加载**：无执行器在范围内；确定性同步 pump 替代（铁律 7）。
   bevy 的 async add/load builder 形态未转写。
3. **资产处理管线**（processor/transformer/saver）：后置。
4. **Scene patch/list/spawn**：需 live World，线 1/2 接线后做。
5. **loader 自定义 Settings**：erased 边界只用默认 settings；
   per-load settings 文本需描述符驱动解析，随 params 注册表扩展。
6. **校验和算法**：仅 FNV-1a-64（算法名随值走，格式可升级）；
   SHA-256 需 slabob 未用的 std 表面，登记待 P3 核对。
7. **跨 crate 清单宏调用**：slabob 宏均为同 crate；`params!`/
   `loaders!`/`asset_types!` 跨 crate 展开未验证。消费 API 全部
   收 `&[Descriptor]`，其他 crate 可先手建描述符表，P3 核对宏导出面。
8. **slabob 未见 std 表面**：`Arc::strong_count`、`std::mem::replace`、
   `Vec::swap`、元组序比较——P3 `--unproved` 编译时逐项核对，
   不为证明改写法（证明债见卷首）。
9. **Unused 语义偏差**：bevy 靠 Handle Drop 通道即时通知；本线
   `poll_unused()` 轮询（PreUpdate 调用），排序确定，时机差一帧内。
10. **Server id 偏差**：目录 id 全局单调不复用；槽位复用+generation
    只在 Assets<T>。与 bevy 两处 id 空间不完全同构，P2 差分时复核。
11. **证明债**：全模块 `--unproved` 先行，confined 纪律已守
    （本 crate 无 IO）；未证明不冒充已证明，Doctor 须明示。

## 6. P2 扫描不同（2026-12-29，对照 bevy_asset/scene/world_serialization）

口径：真差异修 / 重分类 / blocked / 回退分开报，不跨线求和。未编译
（任务令），自测只增不删（61→71 项），P3 执行。

### 回退先修（拆分引入，1 项）

- server 拆 server_pump、scene 拆 scene_parse 后三处 import 缺失
  （`Arc`/`asset_type_by_name`/`UntypedAssetEvent`、
  `TopologyVersion`、`lookup_component`/`lookup_field`）：补齐并清
  无用 import。拆分本身语义不变。

### 真差异修（18 项）

1. **pump 静默停滞**：目录/metadata 依赖创建的条目无 `loader_name`，
   provide_bytes 后 pump 跳过、永停 Loading 且返回 Ok（原自测依赖链
   实际走不通）。pump 现按扩展名+类型补派 loader，无 loader 大声
   MissingLoader 并置 Failed。
2. **provide_bytes 路由猜测**：同路径多类型时取最后一个条目。现歧义
   大声 DuplicateId；labeled 路径供字节大声 Malformed；pump 前重复
   供字节不再静默覆盖。
3. **poll_unused 误报**：从未发出强句柄的目录/依赖条目与 uuid 条目
   （uuid 句柄不持强引用）被报 Unused。现以 `handle_issued` 门控，
   重新发句柄重新武装报告。
4. **依赖丢失**：`erased_load` 丢弃 `LoadedAsset::dependencies`
   （handle 形依赖），`add_with_uuid` 丢弃 `Asset::dependencies`。
   现以 `dependency_ids` 穿过 erased 边界并入依赖图。
5. **labeled 类型未校验**：loader 产出未注册类型的 labeled 子资产
   现大声 UnknownId。
6. **ensure_dependency 猜测/停滞**：同路径多类型原取第一个，现歧义
   大声；labeled 依赖无容器原永停 Loading，现大声 MissingAsset。
7. **loader 描述符无校验**：空名/空扩展名/带点扩展名/重复扩展名、
   type_id 与 type_name 不一致，现注册时大声拒绝
   （`validate_loader_descriptor`）。
8. **Assets\<T\> uuid 身份**：`ids()` 原报槽位 index、Added 事件原报
   index id、`get_strong_handle(uuid)` 原返回强句柄；现分别报 uuid、
   uuid、None（bevy 形）。补 `remove_untracked`。
9. **Handle 相等**：补 `Handle`/`UntypedHandle` 按 id 的 PartialEq。
10. **参数迁移非原子**：Rename 校验失败原已删源值；现先校验后删。
11. **I64 范围 f64 漏检**：2^53+1 经 f64 舍入可越过 max=2^53；现
    i64 精确比较。
12. **fmt_decimal 边角**：-0.0 渲染 "-0"、极小值、超 u64 饱和；现
    分别归一/走 Display。
13. **许可红线只靠 pack 工具**：`License::Other("GPL-3.0")` 原可过
    validate；现 GPL/AGPL/LGPL 家族在 validate 大声拒绝。topology
    前导零与结构体字面量绕过 parse 的畸形一并拒绝。
14. **scene serialize 静默改 schema**：原恒写 `human-scene/1` 常量，
    外来 schema 被悄悄"修复"；现写存档自身 schema，parse/validate
    大声拒绝不匹配。
15. **scene 规范形不全**：组件/字段顺序原不排序；现规范排序。
16. **scene 实体寻址丢 generation**：component/field 行原只写 index，
    同 index 异 generation 的合法存档 serialize 后不可 parse；现写
    `index:generation`（human-scene/1 内格式修正，尚无外部存档）。
17. **scene parse 不严**：重复实体/组件/字段、表头出现在 body 后、
    field 落入两个同名组件，现全部大声拒绝。
18. **LoadedWithDependencies 只在 pump 报**：`add`/`add_with_uuid`
    完成依赖树时现立即报告。

### 重分类（4 项，非缺陷，口径更正）

- `Assets::get_mut` 原地即时发 Modified（队列内去重），bevy 为
  AssetMut 在 DerefMut 后 Drop 时发；形态差异登记，不冒充同构。
- `add_with_uuid` 重复 uuid 大声拒绝，bevy `insert` 为替换+Modified；
  本线取大声（铁律），登记为有意偏差。
- AssetPath 比 bevy 严：无 `source://`、label 限注册表 id、拒
  `..`/绝对/空段。bevy 允许更宽 label；本线登记为有意收紧。
- `DependencyLoadState`/`RecursiveDependencyLoadState` 为 LoadState
  别名，bevy 为独立类型且 Failed 携 `Arc<AssetLoadError>`；本线
  Failed(String) 为渲染后原因，结构化错误已在 pump 返回。

### blocked / 残余（新增登记，§5 原有不变）

- `Assets::reserve_handle`、typed `AssetLoadFailedEvent` 未转写
  （server 侧 UntypedAssetEvent::LoadFailed 已有）。
- `add<T>`/`load<T>` 对未注册 TYPE_ID 的 Asset 实现：load 无 loader
  大声失败，add 仍建目录条目（Doctor 可见）；注册表门控待线 2 接线
  时定。
- P3 std 表面新增核对项：`drop(MutexGuard)`、`str::starts_with`
  （String 上）、`f64::ceil/floor/to_string`。

## 7. P2 第二轮叫停登记（2026-12-29）

用户改打法（AGENTS.md 169a69a）：不用扫描了，直接写直接编译
直接测试，写一小节编一小节测一小节提交推送；编译测试由协调者
统一串行做。本线第二轮深扫在落任何代码改动前叫停：在途修复
为零，无半成品需收尾；§1 行数表已校正到实测（合计 6,727 行）。
计数口径不变：第一轮真差异修 18 + 回退先修 1 / 重分类 4，
blocked 16 未销、自测 71 项未增删。后续按新打法以编译+测试
结果为准，不再以扫描计数推进本线。

## 8. 热重载状态机小节（2026-12-29，直接写）

选 blocked 中的热重载（embedded_watcher + file_watcher 两源文件）：
watcher IO 按 confined 归 cli，本节落地 server 侧完整状态机，
两文件由 blocked 重分类为概念转写，**blocked 16→14**（销账 2，
非假销：文件监听本身未在本 crate 实现，接口面见 §4 cli 条）。
未编译（任务令，协调者统一编测），自测 71→110 项（+39）。

状态机（server_reload.rt + server_pump 落地，ReloadState 与
LoadState 正交，重载中资产保持 Loaded、旧 payload 可用）：

- `Idle --reload()/notify_source_modified()--> AwaitingBytes`：
  仅 Loaded 可重载（未知路径/未加载/同路径多类型大声失败，
  bevy 的静默 no-op 不照搬）；目标 + 传递依赖者（Loaded、有
  自有路径、环安全、目录序）一并排队，返回待重读路径清单；
  labeled 路径重载其容器；AwaitingBytes 期重复请求合并
  （watcher 突发），Reloading 期重复请求大声失败。
- `AwaitingBytes --provide_reload_bytes(bytes, metadata?)-->
  Reloading`：新 metadata 先校验+验字节、成功才换入；不给
  新 metadata 则旧校验和必须仍验过，改内容配陈旧 metadata
  大声拒绝。普通 `provide_bytes` 对已加载资产仍拒绝并指向
  reload 通道。
- `Reloading --pump 成功--> Idle`：payload 原子换入、发
  Modified（非 Added）、reload_generation +1、依赖集整体
  替换、LoadedWithDependencies 重新报告；容器 labeled
  子资产同一步更新（各发 Modified、各涨代数）。
- `Reloading --pump 失败--> Failed(原因)`：loader 拒绝、
  labeled 消失/改型（落地前预校验）均保留旧 payload + 旧
  metadata、保持 Loaded、发 LoadFailed、代数不涨；再
  `reload()` 可重试。此为与 bevy 的有意偏差：磁盘上改坏
  文件不拖垮运行中的角色，失败不隐藏（状态+事件+Doctor
  `reload=`/`gen=`）。
- `AwaitingBytes/Reloading --cancel_reload()--> Idle`：丢弃
  已供字节与 pending metadata；依赖者保持排队，逐个取消。
  `pending_reloads()` 给 cli 工作清单。

负向探针（selftest_reload.rt 39 项）：见 §3 热重载条。拆分：
server_pump 查询尾段→server_query.rt、自测热重载节→
selftest_reload.rt（1000 行上限），语义不变。

## 9. LoadedFolder 文件夹资产小节（2026-12-29，直接写）

选 blocked 中的 folder.rs（bevy 16 行类型 + server/mod.rs 的
load_folder）：目录递归枚举是 IO、按 confined 归 cli，本节落地
server 侧全部语义，folder.rs 由 blocked 重分类为概念转写，
**blocked 14→13**（销账 1，非假销：枚举本身未在本 crate 实现，
接口面见 §4 cli 条）。未编译（任务令，协调者统一编测），
自测 110→158 项（+48，selftest_folder.rt）。

形态（folder.rt + server/server_reload/server_query 接线）：

- `LoadedFolder { handles: Vec<UntypedHandle> }` 为资产 type 14
  `loaded-folder`（asset_types! 尾部追加，id 稳定），无 file
  loader（同 bevy init_asset-only）：`load()`/目录登记/注册
  loader 三个伪入口全部大声拒绝，入口只有 `load_folder` 与
  内存 `add`/`add_with_uuid`（后两者同样填充 live 成员句柄）。
- `load_folder(folder, members: &[FolderMember])`：cli 枚举后给
  typed manifest（路径+类型名）。与 bevy untyped 按扩展名走的
  偏差是有意的：本线 13 个 file 类型共用 `packed` 扩展名，
  untyped 必歧义；bevy 静默跳过无 loader 文件，本线整单大声
  失败。成员按路径规范排序（确定性），预登记成员复用条目
  并 NotLoaded→Loading，新成员建条目启动加载；folder 条目
  立即 Loaded 持全体成员句柄（目录强句柄克隆，保活成员），
  依赖集=成员集，递归状态等全体、LoadedWithDependencies
  在全体落地时报告（空文件夹立即完成）。
- 刷新 = 重新枚举再调 `load_folder`：成员集相同返回同一
  句柄、无事件、无代数；变更则原子换句柄/依赖/payload、
  发 Modified、reload_generation +1、新成员启动加载、移除
  成员保留目录条目但 folder 放手（无人持句柄时 poll_unused
  报告）。`reload(folder 路径)` 大声指向刷新；成员内容重载
  不排 folder 为依赖者（句柄集未变），与 bevy 文件夹 watcher
  只对增删/移动触发一致。
- payload 是严格文本 id 快照（`loaded-folder/1` + 计数 +
  每成员 type/index/generation 或 uuid hex）：decode 按 id
  重建句柄（相等按 id），live 句柄走 `loaded_folder(id)`；
  重复/嵌套 folder/未知类型/计数不符/坏表头全部大声拒绝。
  Doctor 行带 `members=`。
- 原子性：folder/member label、成员不在 folder 前缀内
  （含 `packs2` 前缀边界）、重复成员路径、未知/嵌套类型、
  成员已按他型登记、folder 路径已按文件资产登记、成员无
  (类型,扩展名) loader，全部在任何目录变更前校验失败，
  既有 folder 不受坏 manifest 影响（探针以 entry_count 与
  成员集不变核对）。

残余（不假修）：cli 枚举/watcher 未接时文件夹只能由调用方
手动给 manifest；成员 Failed 后刷新不自动重试（同 `load()`
口径，provide_bytes 重供才转 Loading）；folder 句柄全放手后
目录条目仍持成员句柄（全线 poll_unused 只报告不回收的既有
偏差，folder 继承之）。

## 10. 线4真接通：GLB 加载 + Scene 存档 loader（2026-12-30）

任务：AssetServer Handle/Loader 真加载 GLB、Scene 存档
round-trip（参数+结构）。此前缺口实测：hb_asset 无 glTF 资产
类型/loader（`load("x.glb")` 必 MissingLoader，hb_gltf 的信封
解析与 AssetServer 无接线）；SceneArchiveAsset 走通用 packed
loader，任意非空字节都"加载成功"，垃圾存档不拒。

落地（只改 crates/hb_asset/ + 本台账）：

- 新资产类型尾部追加（id 稳定）：15 `gltf`、16 `gltf-scene`、
  17 `gltf-mesh`（16/17 为 labeled 子资产、无 file loader，同
  loaded-folder 先例 carrier 只钉 id/name，真值类型在 glb.rt）、
  18 `raw-bytes`（外部 buffer/image 依赖载体）。类型 14→18，
  loader 13→15（gltf + raw-bytes；scene-archive 换真实现）。
- `glb.rt`（925 行）+ `glb_json.rt`（442，严格 JSON：重复键/
  尾随内容/非有限数/裸控制字节大声拒绝，深度上限 64）+
  `glb_loader.rt`（82）：GLB 信封（magic/version2/长度/JSON
  首块/BIN 次块/4 对齐/严密平铺）与 .gltf 文本双入口；
  asset.version 必须 "2.0"；extensionsRequired 不支持
  （draco/meshopt/未知）或未声明 used 大声拒绝（支持集镜像
  hb_gltf manifest required_ok，两 crate 无 build 依赖故转写，
  协调者接线时可去重）；节点层级单亲/无环/根非子、scene/
  mesh/skin/camera 索引界内、TRS 有限且旋转单位化（容差
  0.01 后归一）、node matrix 分解 TRS（镜像/剪切大声拒绝）；
  buffers/images 外部 URI 经 `depend_on_typed(.., "raw-bytes")`
  进依赖图（data: URI Blocked 大声、绝对/百分号/冒号 URI
  拒绝）；labeled 子资产 bevy 拼写 `#Scene{i}` / `#Mesh{i}`。
  encode 为原字节恒等，bob `load()` 消费同一 payload。
- `LoadContext::depend_on_typed(path, type_name)` 新增（bevy
  `load::<T>` 形）：扩展名歧义时按 pinned type 建条目，
  server_pump 与 metadata 依赖同路。未知类型/重复/双类型/
  自依赖大声拒绝。
- `scene_asset.rt`（136）：SceneArchiveLoader 替 packed 空壳——
  严格 UTF-8 + SceneArchive::parse（校验和/schema/结构）+
  参数对 params! 注册表校验（未知/越界/错型大声）+
  asset_ref 类型名对资产类型注册表校验 + asset_ref 逐条
  depend_on_typed 进依赖图（递归状态真门控）；存 canonical
  序列化，load→decode→serialize 逐字节稳定；扩展名
  `scene` + 兼容 `packed`。组件/字段描述符校验仍需
  hb_domain components! 表（线5），loader 不伪造描述符，
  该半边留在 spawn 时 SceneArchive::validate（残余登记）。
- 自测 `selftest_glb.rt`（398）+38 项：合成 GLB 全结构/
  matrix 分解、typed Handle load→provide→pump→Loaded→decode、
  同路径去重、untyped 按扩展名选 gltf、#Scene0/#Mesh0
  labeled、#Scene9 pump 失败且 Failed、外部 buf.bin/tex.png
  依赖递归状态 Loading→Loaded、存档经 server round-trip
  （参数+结构+morph+asset_ref 依赖递归 Loaded）、12 项负例
  （坏 magic/截断/version 1.0/缺 version/required draco/
  子索引越界/环/根亦子/非单位旋转/data URI/重复 JSON 键/
  垃圾存档）。hb_asset 自测 160→198。

验证证据：隔离编译（rattle --unproved，只含 hb_asset+
hb_scene+临时 main，避开并行线 hb_render 在途改动致全仓
hb_ecs 作用域红——非本线路径，未碰）自测 hb_asset 198 /
hb_scene 61 全绿；仓内真生成 GLB 经 AssetServer 真加载：
examples/3d_scene/base.glb（10144 B）scenes=1 nodes=1
meshes=1 bin=9264 state=loaded、cube.glb 同理 loaded。
全仓 hb_cli 编译待并行线 hb_render 接线修复后由协调者复跑
（基线时全仓 selftest 全绿，hb_asset 160 / hb_scene 35）。

残余 blocked（明示）：几何/材质/动画通道解码归 bob load 与
hb_gltf/hb_anim（本线只到资产图）；data: URI 不支持；
percent-encoded URI 不支持；labeled 只有 Scene/Mesh
（Material/Animation/Skin label 未做）；组件描述符校验待
hb_domain 表；文件 IO/watcher 仍归 cli（provide_bytes 供字节）；
异步加载仍 blocked（确定性 pump）。
