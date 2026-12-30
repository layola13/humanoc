# 线 1 ECS 内核：取/舍清单 + 台账（P0+P1）

> 源：`~/workspace/refs/bevy/crates/bevy_ecs/src/`（只读盘点，未运行
> 参考代码）。许可：bevy 为 MIT OR Apache-2.0，归属声明保留在
> `crates/hb_ecs/src/lib.rt` 与本文件；转写的是架构与语义，代码为
> Rattle 重实现。目标：`crates/hb_ecs/`（只写此目录与本文件）。
> 阶段：P0 盘点 + P1 转写。未编译、未运行自测（P3 低并发编译时验证），
> 「抄完」≠「一致」≠「能跑」，三者分开报（COPYPLAN §4）。

## 1. 源盘点（bevy_ecs/src，153 文件 / 127,372 行）

| 源目录 | 文件 | 行数 | 取/舍 |
|---|---:|---:|---|
| （根文件：lib/archetype/batching/entity_disabling/hierarchy/intern/label/lifecycle/name/resource/spawn/template/traversal） | 13 | 8,259 | 取 hierarchy/lifecycle/resource/name 语义；archetype 物理布局后置；intern/label/template 舍（线 2/领域层） |
| bundle/ | 8 | 3,071 | 后置：Bundle 清单归 hb_domain，内核先给 payload-slot 通道 |
| change_detection/ | 5 | 4,028 | 取 Tick 公式与 ComponentTicks；Ref/Mut 包装后置 |
| component/ | 6 | 3,997 | 取 Component/StorageType/注册表语义；derive/TypeId 舍（铁律禁反射），改清单宏 |
| entity/ | 13 | 14,814 | 取 Entity+Allocator；entity 集合/哈希容器舍（性能件）；clone/remote 后置/舍 |
| error/ | 5 | 1,680 | 取大声失败方向，缩为内核错误枚举 |
| event/ | 2 | 1,733 | 后置：无缓冲 Event/trigger，Message+Observer 先行 |
| message/ | 11 | 2,284 | 取双缓冲 + cursor；parallel writer 舍（串行第一版） |
| observer/ | 7 | 3,391 | 取 Add/Insert/Remove/Despawn 语义；回调式 observer 系统 blocked（见 §5），改内置反应 + 日志分发 |
| query/ | 11 | 19,371 | 取 With/Without/Added/Changed/Removed/Spawned 过滤语义；类型化 fetch 后置到列层；par_iter 舍 |
| reflect/ | 9 | 2,087 | **全舍**（铁律 2 禁反射），不计入分母 |
| relationship/ | 4 | 4,235 | 取 Parent/Children 内置关系；泛型 relationship 后置 |
| schedule/ | 17 | 16,545 | **不属线 1**（线 2 hb_app），不计入分母 |
| storage/ | 7 | 4,081 | 取 SparseSet 原语；table/blob 物理布局后置/舍（类型擦除与禁反射冲突） |
| system/ | 18 | 20,370 | 大部分属线 2；仅 Commands 语义归线 1（system/commands/） |
| world/ | 17 | 17,426 | 取 World 结构权威面；EntityRef/Mut/Entry 与 unsafe cell 后置/舍 |

## 2. 目标映射（源 → hb_ecs）

| 源语义 | 目标文件 | 说明 |
|---|---|---|
| entity/mod.rs Entity/Allocator | `src/entity.rt` | 纯 ID + generation（首代 = 1，0 永不指活实体）；free-list LIFO 复用；reserve/activate 供 Commands |
| change_detection/tick.rs | `src/tick.rt` | `is_newer_than` 环绕公式与 MAX_CHANGE_AGE 常量 1:1 抄 |
| component/ + resource.rs + message/mod.rs trait | `src/component.rt` | Component/Resource/Message trait、StorageType、描述符 Registry；重名/重 ID/保留 ID 大声失败 |
| storage/sparse_set.rs | `src/storage.rt` | SparseSetU32（swap-fill）；泛型存储结构 blocked（§5） |
| world/mod.rs + hierarchy.rs | `src/world.rt` | 结构权威：presence+ticks、Resource presence、Parent/Children、Dirty 标记与子树传播、removed 日志、observer 触发 |
| query/filter.rs | `src/query.rt` | QuerySpec 过滤器链，index 序确定性结果，single 大声失败 |
| system/commands/ + world/command_queue.rs | `src/commands.rt` | 延迟队列、sync 点 apply、ApplyReport（失败停、尾部保留、despawn 移除清单回报告） |
| message/ | `src/message.rt` | 双缓冲轮换 + MessageCursor（超前回钳、missed 计数，§9）；payload 在清单 staging，队列只带 id/target/slot |
| observer/ + lifecycle.rs | `src/observer.rt` | 事件/反应/注册表；内置反应即时执行（MarkDirty/SendMessage，深度上限 8）+ 触发日志供宿主分发 |
| （PLAN 3.3/3.4 清单宏，替代 derive+反射） | `src/macros.rt` | `components!`/`resources!`/`messages!`：struct+impl+闭合值枚举+类型化列+描述符注册一处展开 |
| （自证清单） | `src/fixture.rt` | 领域无关示例清单（Label/Weight/Selected/NeedsSolve/FixtureClock/FixturePing，id 自 100） |
| （负向探针与自测） | `src/selftest.rt` + `src/selftest_probes.rt` | `run_selftests()` 138 项检查（核心 62 + 直接写探针 76，§9 拆文件保行数上限），未运行（协调者编测验证） |
| error/ | `src/error.rt` | EcsError 枚举 + 稳定机器名 |
| lib.rs | `src/lib.rt` | 模块图 + 公开面 re-export + 许可归属 |

关键形态决定（与 Bevy 的有意偏离，P2 扫描时按此口径核对）：

1. **值不在 World 里**。Bevy 用类型擦除 blob 列存值，与禁反射冲突；
   本内核 World 只管结构（存在性/ticks/层级/Dirty），类型化值在
   清单宏生成的闭合枚举列里，insert/remove 两边同步，Commands apply
   回报告供列层搬运 staged 值。无 Any、无 downcast、无运行时发现。
2. **Dirty/Parent/Children 是内核内置 presence 组件**（id 0/1/2，
   清单 id ≥ 16），值（reason/父链）内核持有，使 Query/Observer 能
   按普通组件过滤。Dirty 本身是 PLAN 要求、Bevy 无对应物。
3. **despawn 默认孤儿化子实体**（清其 Parent），子树拆除用显式
   `despawn_recursive`；Bevy 靠 relationship 级联，语义差异已登记。
4. **observer 无回调**：内置反应即时执行 + 日志分发（回调字段类型
   无 bob 先例，blocked 不假写）。
5. **失败是返回值不是 panic**：Query::single、Commands apply、
   注册冲突等全部 `EcsError`/`ApplyReport` 大声返回。
6. tick 节奏、message staging 清理时机归宿主（hb_app 调度层），
   内核只给计数器与轮换原语，时机可见且确定。

## 3. 台账（分母定义与计数）

**分母定义**：线 1 范围内的语义条目数，逐项枚举如下（不按行数计，
行数含大量性能/unsafe/泛型样板，与语义覆盖不可比）。reflect/ 与
schedule/、system/ 非 Commands 部分按 §1 排除在分母外并显式登记，
不藏进「已转写」。口径变更须声明并重述历史数（COPYPLAN §4）。

| # | 条目 | 状态 |
|---:|---|---|
| 1 | Entity 纯 ID + generation | 已转写 |
| 2 | Allocator 复用 + generation bump | 已转写 |
| 3 | Entity reserve/activate（Commands 预留） | 已转写 |
| 4 | Entity bits 往返 | 已转写 |
| 5 | Entity 集合/哈希容器（entity_set/map/hash…） | 舍（性能件） |
| 6 | Clone entities | 后置 |
| 7 | Remote allocator | 舍 |
| 8 | Component trait + StorageType | 已转写 |
| 9 | 组件注册表 + 描述符（替代反射） | 已转写 |
| 10 | `components!` 清单宏 | 已转写 |
| 11 | Required components | 后置 |
| 12 | Component clone | 后置 |
| 13 | Mutability（Immutable/Mutable） | 后置 |
| 14 | SparseSet 存储原语 | 已转写 |
| 15 | Archetype/table 物理布局 | 后置（接口先行，存储先简单） |
| 16 | Blob 列 / non-send 存储 | 舍（类型擦除） |
| 17 | World spawn/despawn | 已转写 |
| 18 | Insert/remove presence + ticks | 已转写 |
| 19 | Resource presence + ticks | 已转写 |
| 20 | Hierarchy Parent/Children | 已转写 |
| 21 | Despawn recursive | 已转写 |
| 22 | Clear trackers / check change ticks | 已转写 |
| 23 | EntityRef/Mut/Entry 访问面 | 后置 |
| 24 | 类型化 spawn_batch / bundle spawn | 后置（空 spawn_batch 已有） |
| 25 | Query With/Without | 已转写 |
| 26 | Query Added/Changed | 已转写 |
| 27 | Query Removed | 已转写 |
| 28 | Query Spawned | 已转写 |
| 29 | Query Or/Allow 过滤 | 后置 |
| 30 | 类型化 Query fetch 元组 | 后置（列层 typed get 先行） |
| 31 | Parallel query iter | 舍（确定性串行） |
| 32 | Tick 环绕比较公式 | 已转写 |
| 33 | ComponentTicks | 已转写 |
| 34 | Ref/Mut 变更包装 | 后置 |
| 35 | Commands 队列 + apply 报告 | 已转写 |
| 36 | Commands spawn 预留句柄 | 已转写 |
| 37 | EntityCommands builder | 已转写 |
| 38 | 类型化 bundle commands | 后置（payload slot 通道先行） |
| 39 | Message 双缓冲 | 已转写 |
| 40 | Message cursor | 已转写 |
| 41 | Message writer（World/Commands） | 已转写 |
| 42 | Parallel message writer | 舍 |
| 43 | Observer Add/Insert/Discard/Remove/Despawn（P2 补 Discard） | 已转写 |
| 44 | Message observer | 已转写 |
| 45 | Observer 内置反应 + 分发日志 | 已转写 |
| 46 | Observer 回调式系统 | **blocked**（语法未证，§5） |
| 47 | Event/trigger 无缓冲事件 | 后置 |
| 48 | Component hooks（on_add 等） | 后置（observer 先覆盖） |
| 49 | Entity disabling | 后置 |
| 50 | Bundle 清单 | 后置（hb_domain） |
| 51 | 泛型 relationship | 后置 |
| 52 | Name 组件 | 后置（领域清单） |
| 53 | 大声失败错误类型 | 已转写 |
| 54 | Dirty 标记 + 子树传播（PLAN 要求） | 已转写 |
| 55 | `resources!`/`messages!` 清单宏（PLAN 要求） | 已转写 |
| 56 | Query single/first/count | 已转写 |

**计数**：源条目 56 / 已转写 33 / 后置 17 / 舍 5 / blocked 1。
P2 扫描已做（见 §6）：真差异修掉 8 / 重分类 4 / 新增 blocked 0 /
回退 0（未编译、自测未跑，回退只能 P3 验，不冒充已验）。
自测 138 项已写未跑（§9 后）；编译未做（任务约束，协调者串行
编测），语法不确定项见 §5。

## 4. 产出文件清单

`crates/hb_ecs/src/` 共 15 文件、4,917 行（§9 后，单文件 ≤ 999 行，
语义命名，无序号命名，全 Rattle 无 Python）：

| 文件 | 行数 |
|---|---:|
| lib.rt | 58 |
| error.rt | 74 |
| entity.rt | 235 |
| tick.rt | 98 |
| component.rt | 263 |
| storage.rt | 149 |
| world.rt | 999 |
| query.rt | 230 |
| commands.rt | 363 |
| message.rt | 213 |
| observer.rt | 196 |
| macros.rt | 752 |
| fixture.rt | 35 |
| selftest.rt | 516 |
| selftest_probes.rt | 736 |

另本台账 `docs/tracks/line1-ecs.md`。未运行 git、未编译、未运行
参考代码；只写了上述两处路径。

## 5. Blocked / 语法不确定登记（不假写，P3 编译销账）

Rattle 语法以 bob 源码（`~/workspace/slabob/src/*.rt`，只读）为据；
下列写法在 bob 中无先例，已避开或显式登记，未编造：

1. **泛型结构体**（`SparseSet<T>`/`Column<T>`）：bob 只有泛型函数与
   trait，无泛型 struct 定义 → 存储用闭合枚举列 + u32 payload 原语。
2. **函数指针回调字段**（observer handler）：bob 只有
   `&dyn Fn + Unconditional` 参数 → observer 改内置反应 + 日志分发
   （台账 #46）。
3. **`stringify!`**：无先例 → 清单里名字/类型名写显式字面量。
4. **跨 crate 宏路径（`$crate`）**：展开引用 `crate::...`，清单与
   宏须同 crate（与 PLAN 3.3「注册宏与清单同 crate」一致）；
   hb_domain 接入前须验证或在该 crate 内置宏定义。
5. **`#[macro_use] mod`**：bob 是 crate 根直接定义宏；本 crate 宏在
   macros.rt、lib.rt 以 `#[macro_use]` 引入，未证。
6. **`#[derive(Drop)]` 于纯 Copy 字段结构体**（如 fixture Weight）：
   bob 的 Drop 派生都伴随堆字段；清单宏统一派生 Drop，未证。
7. **trait 关联函数**（`Component::component_id()` 无 self）：bob
   trait 均为方法式；未证。
8. **`&'static [FieldInfo]` 字面量提升**（描述符字段表）：未证。
9. **`#[test]` harness**：bob 无先例 → 自测为普通函数
   `run_selftests()`，宿主调用。
10. **标识符拼接**（macro_rules 无 paste）：列字段名/typed 函数名
    无法由组件名生成 → 用 `TypedComponentColumn<T>` trait 分发；
    一模块一份清单（生成类型名固定）。
11. **清单宏 Clone/Copy 派生**：字段类型未必支持 → 生成结构体只
    派生 Drop，值按 move 语义；需要克隆的组件由领域层自理。

其余写法均有 bob 先例：macro_rules 清单式重复、derive(Drop/Clone/
Copy/PartialEq/Debug)、`Vec::push/pop/remove/insert`、`.get()` 检查
式索引、`checked/saturating/wrapping` 算术、`panic!`/`assert!`、
`matches!`、turbofish、`std::mem::replace`、`map_err`、闭包与
`while let`。索引与算术已按证明义务写（不用裸 `v[i]`、不用裸 `+`
做计数累加），但未经编译器验证，不声称可编译。

## 6. P2 扫描不同（2026-12-29，对 bevy_ecs 源逐项核）

计数（本线独立，不跨线求和）：真差异修掉 **8** / 重分类 **4** /
新增 blocked **0**（原 blocked 1 不变）/ 回退 **0**（未编译未跑，
P3 验）。分母不变：56 / 已转写 33 / 后置 17 / 舍 5 / blocked 1
（Discard 并入 #43，不新增条目）。产出更新：14 文件 / 3,828 行，
单文件最大 world.rt 997 行（≤1000 ✓；ComponentSlot/RemovedRecord
移 component.rt 并由 world 重导出，API 不变）。自测 52→62 项。

真差异（已修，附源依据）：
1. 生命周期缺 Discard 事件且序错：bevy lifecycle.rs 五事件，
   despawn 序 Despawn（全组件）→Discard→Remove，Remove/Discard 在
   移除前、replace 时 Discard 先于 Insert。P1 无 Discard、Remove
   在移除后、Despawn 为实体级一次。已按源改（observer.rt/world.rt）。
2. clear_trackers：bevy 旋转 removed 双缓冲 + tick 前进并记
   last_change_tick；P1 全清且不动 tick。已改双缓冲+last_change_tick。
3. check_change_ticks：bevy 有 CHECK_TICK_THRESHOLD 门槛（未到
   返回 None 不扫）且钳 resource/spawn ticks；P1 无门槛只扫组件
   槽。已改（返回 bool 表示是否扫）。
4. builtin 组件（Dirty/Parent/Children）可被 insert/remove 直改
   presence，与 dirty_reasons/parent_of 侧表脱 sync。已拒绝直改
   （ReservedComponentId），内部走 _inner，外部用 mark_dirty/
   set_parent。
5. Commands Remove 未 present 也报 removed_components。已只报真移除。
6. reserved 实体无释放路径（队列清除即槽泄漏）。已加
   release_reserved（allocator+World），generation bump。
7. Message seq 1 起；bevy MessageId 0 起。已改 0 起（cursor 同步）。
8. 类型化列按 index 存值无 generation，despawn 后 stale 值可被
   复用 index 的新实体读到。已加 generation 平行列，mismatch 读空/
   take 丢弃。

重分类（登记，不假修）：
1. #27 Removed：bevy 无 Removed query filter，只有
   RemovedComponents 流（removed_since）；query.rt 的 Removed 是
   便利形式且只匹配活实体，despawn 移除只在流里看。
2. despawn 孤儿化 vs bevy relationship 级联：§2.3 有意偏离，复核保留。
3. generation 首代 1 vs bevy FIRST=0：有意（0 永不指活实体），保留。
4. DespawnRecursive 的 ApplyReport.removed_components 为空
   （只有 despawned_entities 清单，逐实体组件清单现结构装不下）：
   列层须按 despawned_entities 逐个 clear_entity，登记为 seam。

核过无差异（抽样）：Tick is_newer_than/check_tick 公式与常量、
World 初始 tick=1、Entity to_bits 方向、insert replace 保留
added tick、message 双缓冲过期、SparseSet swap-fill、StorageType
默认 Table。

## 7. P2 第二轮（2026-12-29，中途停扫）

用户改打法（AGENTS.md 169a69a）：不用扫描，直接写、直接编译、
直接测试，写一小节编一小节测一小节提交推送。本轮在候选扫描
阶段即停，未落任何代码改动，无在途半成品；编译/测试由协调者
统一串行做。本轮计数（本线独立）：真差异修 **0** / 重分类 **0** /
新增 blocked **0**（原 blocked 1 与 §5 十一项语法不确定不变）/
回退 **0**（零代码改动）。分母不变：56 / 已转写 33 / 后置 17 /
舍 5 / blocked 1。产出不变：14 文件 / 3,828 行。

停扫前已触及、尚未修/未定性的候选（供直接写阶段逐项处理，
不计入真差异已修数）：

1. `Commands::clear` 不释放队列中 Spawn 的 reserved 句柄
   （§6.6 的 release_reserved 未接到 clear 这条主路径）。
2. `add_observer` 不校验 component/message id 与反应目标，
   未知 id 的 observer 静默永不触发；Message 事件带 component
   过滤同样永不匹配。
3. `QuerySpec` 未知 component id 静默：With 恒空、Without 恒全
   匹配，无 validate 入口。
4. `despawn_recursive` 实际为 preorder 逆序（兄弟逆 index），
   与其文档「children in index order」不符。
5. MessageCursor 超前于队列时不回钳（bevy 读时重置到尾），
   后续消息会被静默错过；无 missed_messages 计数面。
6. 列层 `remove_by_id`（组件/资源）在 presence 不存在时仍返回
   stale 列值；Commands Insert apply 后无「只同步列值、不重触发
   presence/observer」的 set_value 入口。
7. Registry 不校验空名/字段重名；`register_builtin_component`
   为 pub，外部可注册保留区假 builtin。
8. observer 反应失败（Err）时触发方已部分生效（insert/send
   先落、后报错），无回滚语义登记。
9. message seq 为全队列全局序，bevy MessageId 为每类型序；
   单队列设计是否保留待定性。

blocked 销账尝试：查 bob submodule 与 slabob 源码，
stringify! / $crate / #[macro_use] / #[test] / 泛型 struct /
函数指针字段仍无先例；其他 crate 有同类未证写法，不算先例，
不销账。§5 全部保留，待 P3 编译逐项验。

## 8. 直接写小节（2026-12-29，§7 候选 1–3）

不扫描、直接写；本节只改 `crates/hb_ecs/` 与本台账，未 git、
未编译、未跑自测（协调者串行编测提交）。三候选均为既有条目
（#35 Commands / #43–45 Observer / #25–28、56 Query）的静默
降级硬化，不新增源条目：分母不变 56 / 已转写 33 / 后置 17 /
舍 5 / blocked 1。自测 62→98 项（+36 负向/正向探针，已写未跑）。
产出 14 文件 / 4,262 行，单文件最大 world.rt 998 行（≤1000 ✓）。

1. **候选 1 已修**：`Commands::clear(&mut World) -> EcsResult<usize>`
   （旧无参签名删除；仓内无其他调用者）。按队列序释放仍 reserved
   的 Spawn 句柄并返回释放数；重复 Spawn 只释放一次；已 alive 的
   Spawn 条目不释放不报错；既非 reserved 又非 alive 的 Spawn 条目
   大声 `EntityNotReserved`，且出错时队列仍清空、其余 reserved
   仍释放（不把泄漏留在错误后面），只返回首个错误。非 Spawn
   命令只丢弃不 apply。
2. **候选 2 已修**：`World::add_observer(...) -> EcsResult<u32>`，
   注册前经 `observer::validate_observer`（lib 重导出）校验全部
   id：component 过滤须已注册（builtin Dirty/Parent/Children
   已注册、可观察）；`Message(id)` 须已注册且不得带 component
   过滤（新错误 `ObserverComponentFilterOnMessage(id)`，否则永
   不匹配）；`SendMessage(id)` 反应须已注册（不再触发中途才
   失败）。`MarkDirty(reason)` 无注册表不校验（领域词汇）。
   校验失败不注册、不消耗 observer id。低层
   `ObserverRegistry::add` 保留但文档明示须先 validate。
3. **候选 3 已修**：`QuerySpec::validate(&World) -> EcsResult<()>`
   新增（可注册期 fail-fast），且全部入口先 validate：
   `matches/run/count/is_empty/first` 改返回 `EcsResult<...>`，
   `single` 未知 id 报 `UnknownComponentId` 而非
   `QueryNotSingle`。With/Without/Added/Changed/Removed 未知 id
   一律大声失败，不再 With 恒空 / Without 恒全匹配；builtin
   过滤 id 合法。仓内调用者仅 selftest，已同步新签名。

§7 候选 4–9 未动，仍为后续小节候选。§5 blocked/语法不确定
不变；本节新写法均沿用既有先例（`if let` 枚举解构、`.get()`
检查式索引、saturating 计数），未引入新语法形态。

## 9. 直接写小节（2026-12-29，§7 候选 4–6）

不扫描、直接写；本节只改 `crates/hb_ecs/` 与本台账，未 git、
未编译、未跑自测（协调者串行编测提交）。三候选均为既有条目
（#21 Despawn recursive / #39–40 Message 双缓冲与 cursor /
#10、55 清单宏列层与 #35 Commands 同步面）的顺序与静默降级
硬化，不新增源条目：分母不变 56 / 已转写 33 / 后置 17 /
舍 5 / blocked 1。自测 98→138 项（+40 负向/正向探针，已写
未跑）。产出 15 文件 / 4,917 行，单文件最大 world.rt 999 行
（≤1000 ✓；world.rt 为容纳本节压缩了若干文档注释，语义不变）。
自测超行数上限，按语义拆分：§8+§9 直接写探针（76 项）移
`src/selftest_probes.rt`（`run_direct_write_probes`，计数并入
`run_selftests` 总数，helper 改 pub），核心 62 项留 selftest.rt。

1. **候选 4 已修**：`despawn_recursive` 改真 postorder——子实体
   index 序、每个子子树先于下一兄弟、根最后，返回值与 Despawn
   observer 触发序一致（旧实现 preorder 逆序，兄弟逆 index，
   与其文档不符）。实现为栈快照（子按 index 序入栈、弹出逆序）
   后逆序 despawn，恰恢复每组兄弟 index 序；先快照再拆，
   observer 反应中途 despawn 的成员仍按 `is_alive` 跳过。
   Commands `DespawnRecursive` 同序（同一入口，已探针）。
2. **候选 5 已修**：`MessageCursor` 新增累计
   `missed_messages: u64`（构造器初始化 0；仓内无字面量构造者）。
   `MessageQueue::read`：cursor 超前于尾（异队列/手写值）回钳到
   尾（bevy 读时重置），后续消息不再被静默错过，回钳不计
   missed（该 seq 不曾存在）；cursor 落后于最老缓冲记录时跳到
   该记录、缺口计入累计 missed（双缓冲全过期、缓冲为空时跳到
   尾），不再静默。新增 peek 面 `MessageQueue::missed_messages`
   与 `World::missed_messages`：只报当前缺口，不移 cursor、
   不入累计，`read` 才入账且不重复计。
3. **候选 6 已修**：列层 `remove_by_id`（组件/资源，含 typed
   形式）只在 presence 真被移除时返回列值；presence 已被直改/
   Commands Remove 绕过列层先行移除时，stale 列值被丢弃并
   返回 `None`，不再冒充一次活移除。新增同步入口
   `ComponentColumns::set_value` / `ResourceColumns::set_value`
   及 trait `set_typed`（两列同形）：只同步列值进已存在
   presence，签名取 `&World`，结构上不能动 presence/observer/
   ticks——Commands Insert/InsertResource apply 后用它搬 staged
   值，不再被迫走 `insert_value` 重触发 Discard/Insert 并移
   changed tick（commands.rt 头注释已指明此路径）。presence
   缺席/死实体/未知 id/builtin id 一律大声失败且不存值（不造
   无 presence 的值）；返回是否替换了同代列值，stale 上一代
   值被覆盖但不计 replaced。insert/set 共用私有 `store_value`。

§7 候选 7–9 未动，仍为后续小节候选。§5 blocked/语法不确定
不变；本节新写法均沿用既有先例（`while let` + `Vec::pop`、
数组字面量、`.get()` 检查式索引、saturating 计数、`u64::MAX`
同 `u32::MAX` 先例），未引入新语法形态。

## 10. 类型化 Query/Bundle P0（2026-12-30，直接写编测）

用户优先 Bevy+Bob 真联动旅程：App/ECS 真驱动 bob
mesh/material/light/camera。本节把 ECS 半边补齐到能支撑该旅程
（spawn 场景 Entity、Query 类型化取出），bob 驱动本身归
app/render 线，不在本线冒充。

新增/改动（只 `crates/hb_ecs/` + 本台账）：

1. **Query 组合过滤补全**（`query.rt` 230→411 行）：`Filter::Allow`
   （Bevy Allow 语义；本内核暂无默认禁用过滤，故恒匹配但 id 仍
   校验、未知大声失败）；`QuerySpec::any_of/or2` = Bevy `Or<(...)>`
   组（组内析取、组间与普通过滤合取，空组恒不匹配不静默丢弃）；
   类型化 builder `with_typed/without_typed/added_typed/
   changed_typed/removed_typed/allow_typed::<T>()` 与类型化标记
   `With<T>/Without<T>/Added<T>/Changed<T>/Removed<T>/Allow<T>`
   （`::filter()` 降为 plain-data Filter，供 Or 组类型化书写）。
   With/Without/Added/Changed 原有 id 形保留，全部入口仍先
   validate。台账 #29 Or/Allow 后置→已转写。
2. **类型化 fetch**（新 `typed_query.rt` 356 行）：`TypedQuery<A>` /
   `TypedQuery2<A,B>`，构造即隐含 `With<A>`（+`With<B>`，Bevy
   fetch 元组语义），与任意 QuerySpec 过滤组合；`entities/count/
   is_empty/get/single/for_each` 取真类型值，`single_mut/
   for_each_mut` 可变访问并标 World changed tick（Bevy Mut 语义，
   后续 `Changed<T>` 窗口可见）。presence 有而列值无（绕列直插
   presence 的 desync）大声 `ColumnValueMissing`，不静默跳过。
   台账 #30 后置→已转写；#34 Ref/Mut 包装类型仍后置（变更标记
   语义已落地：另有列层 `get_mut_changed`，`get_typed_mut` 明示为
   未标记逃生口）。
3. **Bundle**（新 `bundle.rt` 523 行）：`Bundle<V>`（V 为清单闭合
   `ComponentValue`，经新 trait `BundleValue`/`ComponentStore`，
   清单宏生成 impl）`spawn/insert_into/remove_from/extend`
   （嵌套 bundle 展平）+ `spawn_batch`。整包预检后才动 World：
   重复组件（Bevy panic → 大声 `DuplicateComponentInBundle`）、
   未知/保留 id、死目标一律零插入失败；batch 任一包坏则整批
   零 spawn；spawn 中途失败回滚 despawn 不留半成品。空 bundle =
   Bevy `()`。台账 #24/#50 后置→已转写。
4. **Commands 延迟类型化应用**（同 `bundle.rt`）：`TypedCommands<V>`
   自持 raw `Commands` + 类型化 staging，`spawn_bundle/
   insert_bundle/insert_value/remove_typed/despawn(_recursive)/
   set_parent/mark_dirty/clear`；enqueue 时整包校验 fail-fast；
   `apply(world, columns)` 在 sync 点按序应用并自同步列（Insert
   移 staged 值入列、Remove/Despawn/Recursive 清列），调用方不再
   手解 ApplyReport 同步（原 payload-slot seam 的 desync 面）。
   失败语义沿 raw Commands：已应用前缀同步、失败尾部+staging
   保留（slot 索引不变）；raw `commands_mut` 塞入的 bogus slot
   在 apply 前预检大声失败、零应用。台账 #38 后置→已转写。
   Resource/Message 类型化 staging 仍走 raw payload slot（残余，
   见下）。
5. **类型化存储列补面**（`macros.rt`）：`ComponentColumns::
   entities_with(world, component)` 活值实体 index 序（stale
   generation/绕过 presence 的残值不出现）；`BundleValue`/
   `ComponentStore` 生成 impl；`get_mut_changed` 生成 impl。
6. **场景旅程 fixture**（`fixture.rt`）：新增 MeshRef(104)/
   MaterialRef(105)/LightRef(106)/CameraRef(107)（asset handle id /
   intensity / fov），自测含完整旅程数据：TypedCommands 延迟
   spawn renderable(Mesh+Material+Label)/light/camera → apply 前
   不活 → apply 后 TypedQuery2/TypedQuery 类型化取出
   mesh_id/material_id/intensity/fov 逐值断言。真 bob 渲染验收
   归 app/render 线，本线只证 ECS 数据半边，不冒充已驱动 bob。

计数（本线独立）：分母 56 不变；已转写 33→**38**（#24/#29/#30/
#38/#50）、后置 17→**12**、舍 5、blocked 1（#46 observer 回调）。
产出 18 文件 / 6,646 行，单文件最大 world.rt 999 行（≤1000 ✓，
本节未动 world.rt）。自测 138→**191**（+53，`selftest_bundle.rt`
505 行：场景旅程 9 / bundle 增删替 9 / 负向重复·死目标·batch
原子 6 / Or·Allow·Added·Changed 8 / typed get·single·desync·
mut 标记 7 / typed commands 同步·clear·失败尾·bogus slot 12 /
recursive 清列 2）。

测试证据（真跑）：基线全量 `ocaml tools/build.ml build/hb_cli`
+ `hb_cli selftest` 全绿（hb_ecs 138）。改后全量 build 被并发线
在途文件挡住（hb_render `extract_world.rt` 未接 build.ml、后
hb_asset `selftest_glb.rt` 缺失，均非本线路径，未碰）；改用
/tmp 隔离入口只编 hb_ecs（同 build.ml 的 rattle `--unproved`
参数与 stdlib crate 规格）真跑：`selftest hb_ecs: 191` exit 0。
协调者合并后须复跑全量 hb_cli selftest 确认无跨线回归。

残余 blocked/后置（明示不假装）：#46 observer 回调 blocked 不变；
Resource/Message 无类型化 staging（raw slot）；TypedQuery 只到
2 元 fetch（3+ 元组未做）、for_each 为 fn 指针无捕获状态（需状态
走 entities+get）；Allow 无默认禁用过滤可绕（entity disabling
#49 后置，Allow 现为校验过的恒匹配）；archetype 物理布局 #15、
required components #11、泛型 relationship #51 等后置不变；
§5 语法不确定中泛型 struct/关联类型/泛型方法/turbofish 本节已
真编通过（bundle/typed_query 全用），其余条目不变。

## 2026-12-30 续节：Query 3 元 + observer entity/custom

- **TypedQuery3<A,B,C>**（typed_query.rt）：三元 fetch
  entities/count/is_empty/get/single/for_each，三 presence
  隐含 With，desync 大声 ColumnValueMissing；hb_app 侧
  **Query3 + query3_param** 同步落地。探针：mesh+material+
  label 三元 single 真值、换 LightRef 三元 count=0/get=None
  （三 presence 须同实体）。残余：4+ 元组仍未做，不嵌套冒充。
- **observer entity 目标 + Custom trigger**（observer.rt）：
  Observer 加 entity 过滤（generation 含，槽位复用不继承）、
  `add_observer_for_entity`（死实体大声 EntityNotAlive）、
  `ObserverEvent::Custom(id)` + `World::trigger_custom`
  （Bevy On<E>/world.trigger；全局触发不命中 entity 目标，
  component 过滤的 Custom observer 注册期拒绝，新错误
  ObserverComponentFilterOnCustom）。World 的 observer impl
  按语义拆入 observer.rt（world.rt 999→908 行）。
  #46 回调式 observer 仍 blocked 不变（内置反应+日志分发）。
- 测试证据：`ocaml tools/build.ml hb_cli` + `hb_cli selftest`
  全绿，hb_ecs 211、hb_app 32。

## 2026-12-30 续节：observer 回调落地（#46 解 blocked）

- **回调式 observer**（observer.rt，713 行）：`ObserverFn =
  fn(&mut World, ObserverTrigger, &mut Commands) -> EcsResult<()>`
  纯 fn 指针无捕获（同 hb_app SystemFn 约束，状态走 World）。
  注册三形态：`observers!` X-macro 清单（名字表 + register fn，
  镜像 systems!）、`World::register_observer(ObserverDescriptor)`、
  `add_observer_fn` / `add_observer_fn_for_entity`；hb_app 接线
  `HumanApp::add_observer` / `unregister_observer`。
- **语义**：OnAdd/OnInsert（含 replace）/OnDiscard/OnRemove/
  OnDespawn（逐组件）/Message/Custom 全事件可挂回调；全局与
  entity 目标（generation 含）并存，dispatch = 注册序、触发开始
  时快照（handler 内注册/注销下一次触发才生效，自注销探针
  真验）。内置反应（MarkDirty/SendMessage）与日志保留，回调在
  同 dispatch 位反应之后执行。
- **commands 延迟防重入**：handler 结构变更走 `&mut Commands`，
  World 持队列、仅最外层 dispatch 结束后 flush（结构变更永不
  落在 dispatch 中途）；flush 应用再触发 observer 时入同一队列
  循环，轮次上限 8（`ObserverDeferredLimit` 大声失败、尾部留
  队可 `pending_observer_commands` 查 / `clear_observer_commands`
  清）。dispatch 出错时队列不半应用、留 pending。顺序口径明示：
  insert 的 Add dispatch 后先 flush 延迟命令、再 Insert dispatch。
- **负向探针**（selftest_observer.rt，27 探针）：重复注册
  （同名+事件+过滤+目标，含整份清单重注册）`DuplicateObserver`
  拒且不增数；未知组件 9999 拒；死实体目标拒；注销未知/重复
  id `UnknownObserverId` 拒；deferred ping-pong 撞轮次上限。
  真旅程：spawn→insert Label→延迟 insert Selected→再触发延迟
  insert NeedsSolve 两轮链真应用且日志序真验；Insert replace
  双触发+handler 标 Dirty；entity 目标不误触发他实体且注册序
  真验；Remove 一次、Despawn/Remove 逐组件计数；Custom 延迟
  despawn / 延迟 spawn 子实体带组件+parent 真落地。
- **测试证据**：全量 hb_cli build 被并发线在途文件挡住
  （hb_cli `skin_morph` 未接线，非本线路径未碰）；/tmp 隔离
  入口同 rattle `--unproved` 参数真编真跑：hb_ecs 238
  （211+27）、hb_app 32，exit 0。协调者合并后须复跑全量
  hb_cli selftest。
- **残余（明示不假装）**：Bevy observer propagation/bubbling
  （父链冒泡）未做；trigger 载荷只有 id、无类型化组件值
  （handler 自行从 World/列读，禁反射口径）；handler 仍可经
  `&mut World` 直接结构写（深度上限兜底，文档明示应走
  Commands）；despawn 阶段延迟 insert 到将死实体，presence
  随 despawn 清除、不再补发 Remove。#46 由 blocked 转已转写。

## 2026-12-30 续节：TypedQuery 4/5/6 元 + 清单宏生成 + 重复槽位拒

- **TypedQuery4/5/6<A..F>**（typed_query.rt 528→683 行）：fetch
  真值（entities/count/is_empty/get/single/for_each，逐槽隐含
  With、index 序、缺任一 presence 即不匹配不部分元组、空世界
  single 大声 QueryNotSingle）、过滤组合（With/Without/Added/
  Changed/Removed/Allow/Or 全与 fetch 合取，隐含 With+Without
  同组件恒空不报错，未知过滤 id 大声 UnknownComponentId）、
  desync 大声 ColumnValueMissing 命名实体+组件。
- **清单宏生成**：2..=6 元全部由 `typed_query!` 一行一元清单
  生成（结构体名+列 trait 名+逐槽类型/槽名/三 mutable 方法名，
  无反射、无标识符粘贴故清单明写）；列 bound 收进生成 trait
  `TypedQuery{2..6}Columns`（blanket impl，调用方不手实现），
  因 macro_rules 不支持同变量嵌套重复、逐槽 mutable 方法须
  命名全槽 bound。手抄漂移顺带消除：2 元补 is_empty，2/3 元
  补 mutable 路径。1 元手写保留（fetch 为裸 &A 非 1-元组），
  补 get_mut/validate_fetch 与宏元同口径。hb_app Query2/Query3
  API 不变（hb_app 32 不回归）；hb_app 侧 Query4+ param 未做，
  归 app 线按需接（本线只交 hb_ecs 面）。
- **逐槽 Mut tick**：`get_<slot>_mut/single_<slot>_mut/
  for_each_<slot>_mut`（slot=a..f 位置名），一槽可变+其余
  presence/过滤门控（Bevy `Query<(&mut A, With<B>,…)>` 形），
  标 World changed tick、Changed 窗口只见被访实体；失败
  （重复槽/desync/非 single/非匹配）零标记零访问，校验先于
  标记。**同时多 &mut fetch 登记残余不假装**：单列对象上
  两 mutable 借用不交叠性无法经 TypedComponentColumn trait
  证明（借用检查真编探针确认拒绝），内核无 unsafe split 面；
  需列层 disjoint split 表面后另节做。
- **负向探针**（selftest_typed_query.rt 580 行，48 探针）：
  重复组件类型（Q4 中槽重复/Q6 末槽重复/Q2 重复）全入口
  `DuplicateComponentInQuery(id)` 大声拒（新错误变体，读/可变
  冲突同拒，mutable 拒后零标记零访问真验）；desync 绕列插
  presence 后 entities/get/for_each_a_mut 全拒且不部分标记、
  恢复后 count 回 1；未知过滤 id、single 0/2/3 匹配、死实体
  get=None、Added 窗口关闭、Removed 组合、Mut 只标被访槽/实体
  逐项真验。fetch 真值逐值断言（Label/Weight/Mesh/Material/
  Light/Camera 六值）。
- **测试证据**：基线 hb_ecs 211；本线 +48（observer 线并发
  +27 先落，合计 286）。共享树全量 hb_cli build 过、selftest
  红在 solve-human（他线在途 hb_cli，非本线路径未碰）；
  HEAD+本线文件 /tmp 隔离副本全量 `ocaml tools/build.ml hb_cli`
  --unproved + selftest exit 0（hb_ecs 286、hb_app 32、
  selftest: ok）。注：新错误变体 DuplicateComponentInQuery
  被 observer 线提交 7d7ebf3 顺带带入（同文件并发），本节
  提交只含本线其余路径。
- **残余（明示不假装）**：7+ 元未做（一行清单可扩，不嵌套
  冒充）；同时多 &mut / &mut+& 混合 fetch 未做（见上）；
  for_each 仍 fn 指针无捕获；hb_app Query4/5/6 param 未接。

## 2026-12-30 续节：TypedQuery 7/8 元，统一 2..=8 清单宏

- **TypedQuery7/8<A..H>**（typed_query.rt 683→704 行）：同一
  `typed_query!` 清单宏各加一行（槽 g/h + `TypedQuery7/8Columns`
  blanket 列 trait），2..=8 元同源生成、语义零漂移；lib.rt
  导出 7/8 + Columns。fetch 真值/隐含 With/过滤合取/逐槽 Mut
  tick（`get_g_mut/single_g_mut/for_each_g_mut`、
  `get_h_mut/single_h_mut/for_each_h_mut`）与 2..6 同口径，
  无手抄新体。
- **负向探针**（selftest_typed_query.rt 580→936 行，本节 +29）：
  Q7 重复非相邻槽（g==a）、Q8 重复末槽（h==g）全入口
  `DuplicateComponentInQuery(id)` 大声拒（validate/entities/
  get/for_each_g_mut/single_h_mut），拒后零标记零访问真验；
  Q8 第八槽 desync（绕列插 Selected presence）entities/get/
  for_each_a_mut 全拒命名实体+组件、不部分标记、恢复后
  count 回 1；Q7 未知过滤 id、Q8 隐含 With+Without 恒空、
  空世界 single 大声、缺第七/八 presence get=None 不部分
  元组、Mut 只标被访槽/实体逐项真验。fetch 真值逐值断言
  （Q7 七值/Q8 八值，fixture 八组件全用）。
- **测试证据**：`ocaml tools/build.ml hb_cli` --unproved 编过；
  `./build/hb_cli selftest` exit 0，hb_ecs 286→315（+29），
  hb_app 32 不回归，selftest: ok。
- **残余（明示不假装）**：9+ 元未做（一行清单可扩，不嵌套
  冒充）；同时多 &mut / &mut+& 混合 fetch 未做（同上节）；
  for_each 仍 fn 指针无捕获；hb_app Query4+ param 未接
  （归 app 线）。

## 2026-12-30 续节：observer propagation（父链冒泡 + stop + 载荷评估）

- **传播语义**（observer.rt 头部定版，派发拆 observer_dispatch.rt
  297 行，observer.rt 775 行）：Custom 实体事件沿 Parent 链冒泡，
  origin（global+实体定向，注册序）→ 最近祖先 → …；opt-in 按
  observer（`ObserverDescriptor::propagating()` /
  `add_observer_fn_for_entity_propagating` /
  `add_observer_for_entity_propagating` 反应型），因 Custom id 无
  事件类型注册表可挂 Bevy per-type `auto_propagate`。global 只在
  origin 触发一次、不逐跳重复；lifecycle/Message 永不冒泡。
  整份派发计划（祖先链+observer 表）触发时快照：handler 内
  reparent/注册只影响下次触发；中途被 despawn 的祖先跳过、链
  其余继续；deferred Commands 全程传播完才 flush、不在跳间落。
  跳数上限 `MAX_OBSERVER_PROPAGATION_HOPS=64`，超限在任何
  observer 触发前大声失败（无 propagating observer 时不走链、
  深层级普通触发不受影响）。
- **stop 语义**：`ObserverFn` 改收 `&mut ObserverTrigger`
  （全树 handler 仅 hb_ecs 自测，已同步）；handler 调
  `trigger.stop_propagation()` 后同节点其余 observer 照常跑、
  祖先不再收（Bevy `propagate(false)`/DOM stopPropagation，
  非 immediate）；origin 处 stop 则全不冒泡；嵌套触发 stop
  与外层互不干扰（stop 状态在 trigger 值内）。trigger 新增
  `original_entity`/`hops`，`entity` 为当前交付节点；log
  record 同步带 original/hops/payload。
- **类型化载荷评估**（结论登记 observer.rt 头部）：泛型
  `ObserverFn<T>` 需每载荷类型一份清单生成注册表+派发（fn
  指针、禁反射、无 trait object），可行但当前不成比例；采用
  `ObserverPayload{a,b,c: u32}` 三槽（id/标量/打包值，与
  message payload_slot、MarkDirty reason 同词汇），
  `trigger_custom_with_payload` 携带、handler 可读可改、修改
  对后续跳可见（同 Bevy `&mut` 事件）；富类型值仍由 handler
  按 `original_entity` 从类型列/resource 读。真类型化事件的
  扩展点是旁置 per-type 清单注册表，不做 type-erased 载荷。
- **负向探针**（selftest_observer.rt 902 行，本节 +22）：
  冒泡序/hops/original/载荷变异、global 不冒泡、lifecycle
  不冒泡、parent/origin stop、反应型冒泡标祖先 Dirty、
  reparent 快照链、祖先中途 despawn 跳过、deferred 跳间不落
  +传播后落、嵌套 stop 隔离；拒：无实体 propagating、lifecycle
  propagating（回调+反应型）、重复/孪生注册、死实体注册、
  70 深链超跳限全不触发 + 无 propagating 时深链正常。
- **测试证据**：/tmp 隔离入口同 build.ml rattle `--unproved`
  参数只编 hb_ecs 真跑：基线 315 → 337（+22），exit 0。
  共享树有他线在途文件（typed_query/macros 等），全量 hb_cli
  待协调者合并后复跑。
- **残余（明示不假装）**：#46 残余中 propagation/bubbling 已
  关闭；类型化载荷为三槽评估结论、非泛型 typed event（见上）；
  handler 仍可经 `&mut World` 直接结构写（深度上限兜底）；
  hb_app 未接 propagating 注册面（归 app 线按需接）。

## 2026-12-30 续节：Query 多 &mut fetch（*_mut_all，借用冲突大声拒）

- **形态**：TypedQuery2..8 新增 `get_mut_all/single_mut_all/
  for_each_mut_all`（清单宏生成，visitor 同时拿到全部槽位
  `&mut`，Bevy `Query<(&mut A, &mut B)>`/`iter_mut` 形，可跨槽
  互改：先改 Weight 再以新值派生 Label 真验）。不相交性无
  unsafe 证明：新分离借用面 `TypedComponentColumnTake`
  （macros.rt，take/restore 两半，presence/observer/tick 不动），
  query 把各槽值 take 成 owned locals（平凡不相交）→ 全槽标
  changed tick → visitor → restore 回原槽。清单宏
  ComponentColumns 与 TypedColumn<T> 均实现 take 面；bound 为
  生成 trait `TypedQuery{2..8}ColumnsMut`（blanket impl）。
  手写列（hb_anim/hb_render）未实现 take 面前不满足 bound，
  多 &mut 对其不可用、不假装，读/逐槽 mut 不受影响（新 trait
  而非给 TypedComponentColumn 加必填方法，故不破他线编译）。
- **借用冲突检测**：同组件双 mut（同类型两槽或两类型共用
  清单 id）在 take/标 tick/访问之前由 validate_fetch 大声拒
  `DuplicateComponentInQuery(id)`，get/single/for_each 三入口
  同拒（Q2 双 Label、Q4 末槽重复真验），拒后零标记零访问；
  不存在交出两个同组件 &mut 的路径。desync
  （ColumnValueMissing 命名实体+组件）、非 single、空 single
  同样校验先于标记；非匹配/死实体 get_mut_all 为 Ok(false)
  不标记。visitor panic 则该实体值未 restore，下次 query 以
  ColumnValueMissing 大声报 desync、不静默消失（登记残余）。
- **tick 标记**：被访实体每个被 fetch 槽位全标 changed，
  Changed 窗口逐组件只见被访集；未 fetch 槽不标、过滤
  （Without 等）门控访问与标记，presence 不因 take/restore
  移动，restore 后读 fetch 真值完整。
- **负向探针**（selftest_multi_mut.rt 535 行，+31）：跨槽互改
  链（Q2/Q3/Q4/Q6/Q8）、全槽标记/未 fetch 不标、single 过滤
  与非 single 零标记、双 mut 三入口大声拒、desync 零标记
  （含先行实体不部分访问）、空世界、TypedColumn
  take/restore（presence 留、缺槽 None）。
- **测试证据**：先走 HEAD+本线文件隔离副本全量编译 +
  selftest（hb_ecs 315→346，+31），后共享树他线落定再全量
  复跑 `ocaml tools/build.ml hb_cli` --unproved + selftest
  exit 0：hb_ecs 368（315 + observer 节 22 + 本节 31），
  hb_app 32/hb_anim 52/hb_render 89 不回归，selftest: ok。
- **残余（明示不假装）**：&mut+& 混合 fetch 未做（visitor
  全 mut 可读，混合形按需另节）；hb_anim/hb_render 手写列
  未接 take 面；hb_app Query param 未接 mut_all（归 app 线）；
  visitor panic 不 restore（上）；9+ 元仍一行清单可扩。
