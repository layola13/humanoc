# 线 3 台账：Asset / Scene / 序列化（hb_asset）

> 阶段：P0 取/舍 + P1 转写（COPYPLAN 线 3）。未编译、未运行参考代码、
> 未运行 git（按本线任务约束）。「抄完 / 一致 / 能跑」三口径分开：
> 本文件只报抄完口径；一致性是 P2 扫描，能跑是 P3 编译+自测+smoke。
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
| lib.rt | 66 | 模块与再导出、归属声明 |
| util.rt | 236 | confined 辅助：整数/十六进制文本、FNV-1a、注册表 id 校验 |
| error.rt | 128 | AssetError（14 类大声失败） |
| handle.rt | 444 | `Handle<T>`（Strong/Uuid）、`AssetId<T>`、UntypedHandle、AssetPath（label、拒 `..`/绝对路径）、Asset trait（packed decode/encode） |
| metadata.rt | 371 | 资产元数据：来源/许可/版本/校验和/拓扑版本/依赖/大小/外置，必填校验 |
| loader.rt | 540 | AssetLoader、LoadContext（依赖+labeled 子资产）、`loaders!`/`asset_types!` 清单宏、13 资产类型、13 packed loader |
| assets_store.rt | 385 | `Assets<T>`（generation 槽位）、AssetEvent<T> 五型 |
| server.rt | 1,420 | AssetServer：目录、load/load_untyped/add/add_with_uuid、provide_bytes+pump 确定性加载、LoadState/依赖/递归状态（环大声失败）、poll_unused、Doctor 行 |
| params.rt | 665 | `params!` 参数注册表描述符（替代反射）：校验/默认值/ParamSet/迁移/spec_text；内置 PLAN 明名 9 参数 |
| scene.rt | 1,222 | Scene 存档=参数+结构：human-scene/1 确定性文本 codec、尾校验和、组件/字段描述符校验、拒烘焙网格 |
| selftest.rt | 568 | 负向探针与自测，`run_all()` 61 项检查 |
| **合计** | **6,045** | 单文件 ≤2,000 ✓，语义文件名 ✓ |

设计要点（与 PLAN 对齐）：

- 注册信息单一数据源：`asset_types!`（13 型，id 显式稳定、尾部追加）、
  `loaders!`、`params!` 一条清单展开描述符表+id 常量+查表。
  运行时不存在发现参数/类型/loader 这回事，表外一律未知键大声失败。
- 资产载荷是 packed 字节（PLAN §2）：loader 产出 packed bytes，
  `Asset::decode` 转 typed 值；无 erased `Any` 盒、无反射。
- 加载确定性串行：cli（唯一 IO 层）`provide_bytes` 供字节，
  `pump()` 按目录序跑 loader；同输入同序同事件（铁律 7）。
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
| io/embedded/embedded_watcher.rs | blocked | 热重载文件监听（COPYPLAN 线 3 后置） |
| io/file/mod.rs | 舍 | 文件 IO 归 cli 层 |
| io/file/file_asset.rs | 舍 | 同上 |
| io/file/sync_file_asset.rs | 舍 | 同上 |
| io/file/file_watcher.rs | blocked | 热重载（同上） |
| io/gated.rs | 舍 | 异步门控源，随异步加载 blocked |
| io/processor_gated.rs | 舍 | 处理器门控，随 processor blocked |
| io/source.rs | 舍 | 多源注册表归 cli/资产包线；本线单目录 |
| io/wasm.rs | 舍 | 平台 IO |
| io/web.rs | 舍 | 平台 IO/网络 |
| reflect.rs | 舍 | 反射铁律禁止；清单宏描述符替代 |
| render_asset.rs | 舍 | 渲染资产归渲染侧（不抄渲染器） |
| folder.rs | blocked | LoadedFolder 文件夹加载后置 |
| processor/log.rs | blocked | 资产处理管线后置 |
| processor/mod.rs | blocked | 同上 |
| processor/process.rs | blocked | 同上 |
| processor/tests.rs | blocked | 同上（其测试随管线） |
| saver.rs | blocked | 通用 AssetSaver 后置；scene serialize 是本线存档 saver |
| transformer.rs | blocked | AssetTransformer 后置 |

小计：转写 11 / 概念 5 / 舍 14 / blocked 9 = 39 ✓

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
| 概念转写 | 13 | 22% |
| 舍（显式登记） | 18 | 31% |
| blocked（后置登记） | 16 | 28% |
| **合计** | **58** | 100% |

口径声明：分母是源文件数，不是源行数；「转写+概念」= 映射条目落码
（P1 抄完口径）。一致性（P2 差分）与能跑（P3 `--unproved` 编译+
自测）尚未进行，不冒充。

## 3. 自测与负向探针（selftest.rt，61 项）

覆盖：三注册表校验与计数（13 loader / 13 资产类型 / 9 参数）；
AssetPath 拒 `..`/绝对/空段/空 label；Handle 类型标签不匹配；
元数据缺字段、校验和不一致、拓扑版本不匹配；Assets<T> 事件序、
remove 后 stale id、槽位复用 generation；Server typed load→
provide→pump→decode、依赖递归状态、labeled 子资产、依赖环；
missing loader、untyped 扩展名歧义、重复目录、未知资产类型、
hot reload blocked；poll_unused；参数未知键/越界/错型、默认值、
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
- 线 5（hb_domain）：完整参数表与各资产类型 payload 语义归 domain；
  本线 13 型是 packed 载体+注册表，domain 以同 type id/name 接管
  decode 语义。内置 9 参数仅 PLAN 明名者，domain 表用同一描述符 API。
- DeepParam：消费其注册表生成物+哈希（PLAN §3.4），本线只提供
  描述符/校验/spec 面，不复制其实现。

## 5. blocked / 残余登记（不假修）

1. **热重载/文件监听**：COPYPLAN 线 3 后置；`AssetServer::reload`
   大声返回 Blocked。
2. **异步加载**：无执行器在范围内；确定性同步 pump 替代（铁律 7）。
   bevy 的 async add/load builder 形态未转写。
3. **资产处理管线**（processor/transformer/saver/folder）：后置。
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
