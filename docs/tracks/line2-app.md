# 线 2 台账：App / Plugin / Schedule（hb_app）

阶段：P0 取/舍清单 + P1 转写（同批交付）。未编译、未运行参考代码
（COPYPLAN 方法：先抄完 → 再扫描不同 → 最后编译）。自测已写未跑，
不冒充绿。

## 计数口径（台账头，分母定义）

- 源条目分母 = 下表「取」语义条目数（逐项枚举，非源行数）。
  源行数只作盘点参考，不作分母。
- 已转写 = 条目已落码到 `crates/hb_app/src/*.rt`。
- blocked = 条目依赖未定接口/未验语法，登记原因，未假装实现。
- 舍 = 显式登记的舍弃项，不进分母（COPYPLAN 线 2 舍单 + 铁律）。
- 真差异 / 重分类 / 回退：P2 已扫 9 / 5 / 0；其后直接写小节
  再修真差异 4（同态转换钩子集 1 + 候选 1 余项三项 3，文末
  两小节），累计 13 / 5；
  本节未编译未跑，回退未验（不沿用 P2 的 0 冒充本节结论）。

| 口径 | 数 |
|---|---|
| 源文件盘点 | 36 文件 / 15,146 行（bevy_app 13/6,654；bevy_state 13/4,645；bevy_time 10/3,847） |
| 取（语义条目，分母） | 46 |
| 已转写 | 42 |
| blocked | 4 |
| 舍（登记，不进分母） | 18 |
| 真差异修掉 / 重分类 / 回退 | 13 / 5 / 未验（P2 修 9 + 同态小节修 1 + 候选1余项修 3；未编译未跑，协调者统一编测时验回退） |
| 产出 | 9 文件 / 4,629 行 Rattle，单文件最大 949 行（≤1000 ✓，app.rt） |
| 负向探针/自测 | selftest.rt 27 组探针（已写未跑，协调者统一编测） |

许可：Bevy MIT/Apache-2.0，语义重实现，文件头保留归属声明；
未复制源文本。无反射：注册全走清单宏/显式字符串 id。

## 取/舍清单（源文件 → 目标）

### bevy_app（6,654 行）

| 源文件 | 行 | 取/舍 | 目标 |
|---|---|---|---|
| app.rs | 2110 | 取：App 容器、add_plugins/add_systems、update/run、AppExit、should_exit、is_plugin_added、finish/cleanup 驱动、重复插件大声失败。舍：register_type/reflect 注册、SubApp 访问器、observer/error-handler（线1）、required-components（线1） | app.rt, error.rt |
| plugin.rs | 187 | 取：Plugin build/ready/finish/cleanup/name/is_unique、PluginsState 四态、Placeholder 语义（默认 no-op）。舍：Fn 插件、TypeId 身份、Plugins 元组密封 trait | plugin.rt |
| plugin_group.rs | 1287 | 取：GroupBuilder add/set/add_before/add_after/enable/disable/add_group/finish、目标缺失大声失败、Noop 组语义。舍：TypeId 键、try_* 返回原插件形态（改 Result） | plugin.rt |
| main_schedule.rs | 498 | 取：Schedule 标签分层、Main 顺序、FixedMain 循环。改：标签换 PLAN 十一层（Startup..Last），无 Pre/PostStartup/First | schedule.rt, app.rt |
| schedule_runner.rs | 174 | 取：RunMode Once/Loop 语义。改：扩为 PLAN 四型 Runner（Headless/Mcp/Editor/Batch） | app.rt |
| lib.rs | 71 | 取：crate 表面组织 | lib.rt |
| sub_app.rs | 646 | 舍：SubApp 多 World（COPYPLAN：单 World + Extract 快照） | — |
| hierarchy.rs | 137 | 舍：层级传播（线1/线4 Transform 域） | — |
| propagate.rs | 967 | 舍：Inherited 组件传播（线1/线4） | — |
| task_pool_plugin.rs | 297 | 舍：并行任务池（铁律7 串行优先，接口后置） | — |
| hotpatch.rs | 60 | 舍：热补丁 | — |
| panic_handler.rs | 118 | 舍：panic 钩子（CLI 层） | — |
| terminal_ctrl_c_handler.rs | 102 | 舍：终端信号（CLI 层） | — |

### bevy_state（4,645 行）

| 源文件 | 行 | 取/舍 | 目标 |
|---|---|---|---|
| state/transitions.rs | 310 | 取：OnEnter/OnExit 钩子序（exit 先于 enter）、StateTransitionEvent 记录 | state.rt, app.rt |
| state/resources.rs | 234 | 取：State 当前值 + NextState 待定值、边界应用 | state.rt |
| condition.rs | 198 | 取：in_state / state_changed run 条件 | state.rt, schedule.rt（state_mask） |
| state/states.rs | 69 | 取：状态集合概念。改：具体 AppState 十态（PLAN 4.3），无泛型 States | state.rt |
| app.rs | 463 | 取：状态钩子注册面。改：add_state_hook 显式命名注册 | app.rt |
| lib.rs | 155 | 取：表面组织 | lib.rt |
| state/mod.rs | 977 | 部分取：转换应用时机。舍：泛型状态机基础设施、StateSet 组合 | state.rt |
| state/state_set.rs | 392 | 舍：多状态组合集（第一版单状态机） | — |
| state/computed_states.rs | 142 | 舍：派生状态 | — |
| state/freely_mutable_state.rs | 70 | 舍：任意转换（改显式转换表，非法大声失败） | state.rt（反向取） |
| state/sub_states.rs | 175 | 舍：子状态 | — |
| commands.rs | 49 | 舍：Commands 设状态（线1 Commands 落地后接） | — |
| reflect.rs | 186 | 舍：反射（铁律2） | — |
| state_scoped.rs | 961 | 舍：状态域实体自动销毁（线1 ECS 落地后评估） | — |
| state_scoped_events.rs | 264 | 舍：状态域事件 | — |

### bevy_time（3,847 行）

| 源文件 | 行 | 取/舍 | 目标 |
|---|---|---|---|
| time.rs | 573 | 取：Time delta/elapsed/advance_by/advance_to/wrap。改：整数微秒 | clock.rt Clock |
| virt.rs | 482 | 取：Virtual pause/relative_speed/max_delta/was_paused。改：千分比整数速度 | clock.rt VirtualClock |
| fixed.rs | 367 | 取：Fixed timestep/overstep accumulate/discard/fraction、默认 64Hz。加：每 update 步数上限 8 + 丢弃记账；FixedStepBatch 步数/步时交接（任务C 时钟归属裁决：本文件为全仓唯一权威时钟，hb_anim 已删第二套 ns 累加器、只消费 batch 纯值，单位换算只此一处） | clock.rt FixedClock/FixedStepBatch |
| real.rs | 251 | 取：Real 时钟概念。改：宿主不读墙钟，CLI 喂 delta（confined） | clock.rt Clocks.real |
| timer.rs | 760 | 取：Timer Once/Repeating/just_finished/余数携带/pause/reset | clock.rt Timer |
| stopwatch.rs | 210 | 取：Stopwatch | clock.rt Stopwatch |
| common_conditions.rs | 254 | 取：on_timer 式间隔门 | clock.rt IntervalGate |
| lib.rs | 423 | 取：TimePlugin 组织、三时钟资源形态。舍：TimeSender/Receiver 通道、TimeUpdateStrategy 枚举（只留手动喂） | clock.rt Clocks |
| moment.rs | 295 | 舍：Moment 快照（曲线层线4 需要时再取） | — |
| delayed_commands.rs | 232 | 舍：延迟命令（线1 Commands） | — |

## 取条目枚举（46 = 已转写 42 + blocked 4）

已转写（42）：HumanApp 容器；add_plugin 立即 build；插件生命周期
build/ready/finish/cleanup；PluginsState 四态；is_unique 重复拒绝；
依赖缺失大声失败；api_version 校验；topology 校验；命名空间前缀
重叠拒绝；权限声明与审计；PluginGroupBuilder add/set/add_before/
add_after/enable/disable/add_group/finish；五插件组清单
（Minimal/HumanDefault/DeepParam/Editor/Headless 成员 id 表）；
四型 Runner；AppExit；request_exit/should_exit；Schedule 十一层；
SystemSet 十四集链序；systems! 清单宏（名表+注册函数单源）；
SystemDescriptor 元数据（reads/writes/before/after/state_mask/
exclusive）；显式顺序拓扑解析（确定性 tie-break）；顺序环大声失败；
未知顺序目标大声失败；歧义检测；exclusive 串行链；注册冲突注册表
（11 命名空间）；非法名拒绝；AppState 十态；显式转换表；
NextState 边界应用；OnEnter/OnExit 钩子；in_state/state_changed；
状态门跳过计数；Clock；VirtualClock；FixedClock+步数上限记账
+FixedStepBatch 交接（唯一权威时钟，动力学侧无累加器）；
Timer；Stopwatch；IntervalGate；Diagnostics/Doctor 行输出；
系统失败强制 Error；生命周期阶段守卫。

blocked（4）：
1. Resource 值存储与 World 接入 — 依赖线1 hb_ecs 接口；当前只注册
   resource 名做冲突检查，app.rt 头部已标注，未假装存值。
2. systems! 跨 crate 调用 — Rattle 宏导出规则未验（PLAN 3.3 宏契约
   限制）；同 crate 已用（selftest），跨 crate 待 P3 编译验证。
3. EditorRunner 窗口/事件源 — 线8 编辑器域；当前有界循环真实跑
   Schedule，无界运行大声拒绝，不假装窗口循环。
4. 插件 doctor() 逐插件报告 — PLAN 4.4 接口面；当前 Doctor 为宿主
   汇总，逐插件回调待 hb_plugins 描述符落地后接。

## 与 PLAN 的偏差登记（P2 扫描时核对）

- Schedule 层含 Verifying 状态对应 Mount→Verify→Export；AppState
  比 PLAN 4.3 多 Verifying/Shutdown 两态（PLAN 流水线含 Verify 层，
  状态表未列，补齐并登记）。
- ready() 不就绪即大声失败（Bevy 跨帧轮询；无头宿主无帧，改失败）。
- FixedUpdate 每 update 上限 8 步、超额丢弃记账（Bevy 无上限）。
- 时间全整数微秒、速度千分比（Bevy f32/f64 Duration）。
- 时钟归属裁决（任务C）：clock.rt 为全仓唯一权威时钟（微秒、
  Fixed timestep 调度、cap 丢弃记账、微秒→秒换算单点）；
  hb_anim/fixed.rt 原整数 ns FixedClock 累加器已删除，改为消费
  FixedStepBatch 传入的步数/步时/dt（StepContext 纯值）；HumanApp
  以 fixed_batch + fixed_step_ordinal 把当前步递给 FixedUpdate
  系统。双份时间源（ns/us、60/64Hz 默认）消除。
- 插件身份为字符串 id（Bevy TypeId）；组操作失败返回 Result
  （Bevy panic），语义同为大声失败。

## 产出文件

- crates/hb_app/src/lib.rt（50）— crate 表面与归属声明
- crates/hb_app/src/error.rt（382）— AppError/Registry/冲突检查
- crates/hb_app/src/clock.rt（654）— Clock/Virtual/Fixed/FixedStepBatch/Timer/Stopwatch/Gate（唯一权威时钟）
- crates/hb_app/src/state.rt（433）— AppState/转换表/StateMachine/NextStateKind/PreviousState
- crates/hb_app/src/schedule.rt（629）— 十一层/十四集/systems!/顺序/歧义
- crates/hb_app/src/plugin.rt（498）— 描述符/生命周期/五组/GroupBuilder
- crates/hb_app/src/app.rt（949）— HumanApp/四 Runner/串行执行器/Doctor
- crates/hb_app/src/runner.rt（122）— AppPhase/RunnerKind/AppExit/Batch/Diagnostics（P2 拆出）
- crates/hb_app/src/selftest.rt（912）— 27 组探针（含负向、batch 平铺/丢弃不重编号、同态钩子集、候选1余项）
- docs/tracks/line2-app.md — 本台账

下一步（非本批）：P3 低并发编译（--unproved）+ 跑 selftest；线1 接口落地后解 blocked 1。

## P2 扫描不同（2026-12-29，对 bevy_app/bevy_state/bevy_time 源核）

计数（本线独立，不跨线求和）：真差异修掉 **9** / 重分类 **5** /
新增 blocked **0**（原 blocked 4 不变）/ 回退 **0**（未编译未跑，
P3 验）。分母不变：取 46 / 已转写 42 / blocked 4 / 舍 18。
产出更新：9 文件 / 4,160 行，最大 app.rt 945 行（≤1000 ✓；
AppPhase/RunnerKind/AppExit/Batch*/Diagnostics 拆 runner.rt，
app.rt 重导出，API 不变）。自测仍 24 组，组内探针已更新/新增。

真差异（已修，附源依据）：
1. VirtualClock 钳制序：bevy virt.rs 先按 relative_speed 缩放、
   再钳 scaled 到 max_delta；P1 先钳后缩放，2x 速可超 max。
   已改，自测期望 500ms→250ms。
2. Timer Repeating finished：bevy 只在 elapse 那 tick 为真
   （paused tick 也清）；P1 首次 elapse 后永真。已改。
3. PluginGroup add/add_before/add_after/add_group：bevy 是
   upsert（替换+重新启用+移到新位置）；P1 误作重复报错。已改
   upsert（含 add_before/after 自身位置保持、add_group 带入
   enabled 状态）。
4. PluginGroup enabled(缺席)：bevy 返回 false；P1 报错。
   已改返回 bool（API 变更，仓内无其他调用方）。
5. finish/cleanup 迭代范围：bevy 快照长度，finish 中新增插件
   不补跑 finish/cleanup；P1 重读长度且注释声称补跑（代码与
   注释还不一致：ready 从未对新插件查）。已改快照。
6. 初始状态：bevy 首帧 OnEnter(initial)（PreStartup 前）且
   state_changed 首帧为真；P1 两者皆无。已加 take_initial_enter
   （host 在 Startup 前交付）+ changed 初值 true。
7. state_changed 被抹掉：P1 apply_pending 清 flag 且 host 在
   Last 后 apply 再 clear，系统永远观察不到。已改 apply 不清、
   host 在末次 apply 前 clear，flag 贯穿下一整个 update。
8. OnTransition 钩子实际不可达：P1 称同名注册两次可表示，
   但 Registry 拒重名。已实现 HookKind::OnTransition +
   add_transition_hook（exit→transition→enter 序）与
   request_allow_same（bevy NextState::set 同态跑 transition；
   request = set_if_different）。
9. 系统 before/after 自身被静默忽略；已作 OrderingCycle 报错。

重分类（登记，不假修）：
1. relative_speed=0 禁止（bevy 允许，effective_speed=0）：
   有意大声失败，暂停走 pause()。
2. Schedule 序 Update→FixedUpdate vs bevy Fixed 循环在 Update
   前：PLAN 5.1 定序，有意偏离。
3. 歧义检测无条件报错 vs bevy 默认 LogLevel::Ignore：
   确定性铁律有意收紧。
4. finish 中新增插件只跑 build（依赖/ready 未查）：与 bevy
   一致后的 seam，登记；其系统注册仍进 prepare 的顺序解析。
5. 状态转换边界：bevy PreUpdate 后，hb PreUpdate 前 + Last
   后（PLAN 流水线边界），有意偏离，登记。

核过无差异（抽样）：max_delta 默认 250ms、Fixed 默认 15625us、
wrap 默认 1 小时、AppExit from_code(0)=Success、set 保 enabled
与序、enable/disable 缺席报错、OnExit 先于 OnEnter、Timer
余数携带/times_finished、Stopwatch pause/reset 保 paused。

## P2 第二轮（2026-12-29，中途按新打法停止）

用户改打法（AGENTS.md 169a69a）：不再做差分扫描轮次，改
写一小节 → 编一小节 → 测一小节 → 提交推送。本轮在深扫中途
停止：**未落任何代码改动**，计数不变（取 46 / 已转写 42 /
blocked 4 / 舍 18；第一轮真差异修 9 / 重分类 5 / 回退 0）。
编译测试由协调者统一串行做，本线不自行编译。

停止前已对照 bevy 源核到、但**未修未计数**的候选问题，留作
后续写-编-测小节逐个处理（处理时以测试暴露为准，不预先
计入真差异）：

1. 同态转换语义与第一轮理解不同：bevy `Pending` 同态跑
   OnExit+OnTransition+OnEnter 三者；`PendingIfDifferent`
   同态只跑 OnTransition（state/mod.rs 测试
   same_state_transition_*）。现实现同态 allow_same 只跑
   OnTransition、非 allow_same 全不跑。另 `set_if_different`
   在已有同目标 Pending 时保留 allow_same；PreviousState
   与 NextState::reset 现实现缺失。
   （同态钩子集与本条余项——set_if_different 保留已有
   Pending、PreviousState、NextState::reset——均已于文末
   两小节修掉并计数，候选 1 清账。）
2. `add_plugins` 在 cleanup 期应拒绝（bevy plugins_state
   Finished/Cleaned 时 panic；finish 期可加、且 finish 期
   新增插件会跑 cleanup——第一轮台账「不补跑 cleanup」
   表述不准）。现实现 Finishing 期全程可加。
3. `should_exit` 错误优先（首个 Error 胜过 Success）；
   现实现单槽覆盖，后写 Success 可盖掉先写 Error。
4. 回调重入无守卫：plugin build 内调 runner 会递归
   prepare；system 内调 run_*/update/run_schedule 可递归
   或把 phase 打成 Done。bevy 以 plugin_build_depth 在
   update/run 时 panic。
5. VirtualClock effective_speed：bevy 是本帧实际生效速度
   （钳制后降低、pause 下一帧才变 0）；现实现即时返回
   relative_speed/0。was_paused 由 effective==0 派生。
6. Timer times_finished_this_tick 溢出：bevy 饱和
   u32::MAX，现实现 `as u32` 截断。Timer/Stopwatch 的
   set_elapsed/set_duration/set_mode/finish 等面未转写；
   common_conditions 的 once_after_delay /
   repeating_after_delay（闩锁）未转写，IntervalGate
   只覆盖 on_timer。
7. Clock set_wrap_period bevy 下一帧生效（缓存
   elapsed_wrapped），现实现即时生效。
8. 内部声明与实现不符两处：clock.rt 称 fixed timestep
   中途改「HumanApp 强制」但无强制（bevy 本就允许即时
   改，overstep 按新步长处理；batch 快照使本帧不跟随）；
   plugin.rt 称宿主按组校验权限（如 Headless 组禁
   Network）但无此校验。另非 unique 插件 id 未走
   validate_name；依赖自指/成环 prepare 不检；注册
   owner 不验存在性/命名空间归属；Namespace::SystemSet
   / Schedule 无注册入口、Doctor 不报此两类。
9. runner 边角：batch 忽略 exit_requested 且
   continue_on_error 后在 Error 态续跑；shutdown_mcp
   任意 phase 可调且 pending Shutdown 不应用；
   run_editor(0) 拒绝时把 app 打成 Done 不可复用；
   hook 报错不 force_error（与 system 报错不一致）；
   force_error 不跑 OnExit/OnEnter(Error) 钩子。
10. schedule 边角：system before/after 自身所属 set
    现实现只排同集他人（bevy 应成环）；system 名与
    set 名重名时排序目标歧义未拒；state_mask 互斥的
    系统仍报歧义（bevy 歧义检测不看 run 条件，待定性）。

blocked 4 项本轮未动，状态同前：Resource 值存储待线1
接口接入、systems! 跨 crate 待编译验证（仓内尚无跨
crate 调用点）、EditorRunner 窗口/事件源待线8、插件
doctor() 逐插件回调未接（hb_plugins 描述符与 hb_app
描述符尚未对接）。

## 直接写小节：同态转换钩子集（2026-12-29）

处理 P2 第二轮候选 1 的同态钩子集部分（源依据同候选条：
bevy state/mod.rs 测试 same_state_transition_*）。本节只改
`crates/hb_app/` 与本台账；未编译、未跑自测（协调者统一
串行编测），不冒充绿，回退未验。

改动：
- state.rt：新增 `NextStateKind::{Pending, PendingIfDifferent}`
  镜像 bevy NextState 两变体，替代 `pending_allow_same` 布尔；
  `StateTransition` 带 `kind`，`runs_exit_enter()` 选钩子集
  （仅 PendingIfDifferent 同态为假）。`apply_pending` 同态
  两变体都返回转换记录（旧：allow_same 只跑 OnTransition、
  非 allow_same 返回 None 全不跑，与 bevy 错位）；sequence
  照增，`changed_this_update` 仍只在真变态时置位（旧行为
  保留，本节未动）。公开名不变：`request` =
  PendingIfDifferent（set_if_different），`request_allow_same`
  = Pending（set）；lib.rt 导出 NextStateKind。
- app.rt：`apply_state_transition` 按 `runs_exit_enter()`
  分发——Pending 同态跑 OnExit+OnTransition+OnEnter，
  PendingIfDifferent 同态只跑 OnTransition，真变态两变体
  皆三者；同态转换计入 transitions_applied 与日志。
- selftest.rt：组 15 同态断言改两变体 kind/钩子集；新增
  组 25 宿主级负向探针（MCP 三 update：到达 Ready →
  PendingIfDifferent 同态断言 OnExit/OnEnter 计数不增 →
  Pending 同态断言三钩子各增且序 exit<transition<enter）。

计数（本线独立）：真差异修掉 +1（累计 10 = P2 9 + 本节 1）/
重分类 +0（累计 5）/ 回退未验。分母不变：取 46 / 已转写
42 / blocked 4 / 舍 18（OnEnter/OnExit/OnTransition 条目
原已计数，本节是语义修正非新增条目）。产出 9 文件 /
4,351 行，最大 app.rt 949 行（≤1000 ✓）；自测 24→25 组。

未做（仍候选，不清账）：候选 1 余项 set_if_different 在
已有同目标 Pending 时保留 Pending、PreviousState、
NextState::reset；候选 2–10 与 blocked 4 均未动。

## 直接写小节：候选 1 余项（2026-12-29）

处理 P2 第二轮候选 1 余项三项（源依据 bevy_state
state/resources.rs NextState::set_if_different/reset、
PreviousState，及 state/transitions.rs
internal_apply_state_transition 记录 exited）。本节只改
`crates/hb_app/` 与本台账；未编译、未跑自测（协调者统一
串行编测），不冒充绿，回退未验。

改动：
- set_if_different 保留 Pending：state.rt `request`
  （PendingIfDifferent）遇已有同目标 Pending 时原样保留
  ——不降级、不计 replaced_requests（旧实现无条件覆盖
  为 PendingIfDifferent，同态钩子集会被静默缩小）；不同
  目标仍替换并计数，非法请求仍先校验报错且不触碰已
  排队请求。新增 `pending_kind()` 访问器（Unchanged 时
  None）供调用方/探针看变体。
- PreviousState：新增 `PreviousState` 类型（`get()`）与
  `StateMachine::previous_state() -> Option<PreviousState>`，
  lib.rt 导出。首转前缺席（初始 OnEnter 交付不创建）；
  每次 apply_pending 无条件记 exited，同态两变体皆然
  （Ready->Ready 后读 Ready，覆盖更早的 Loading）；
  排队/拒绝/reset 不动它。宿主适配登记：force_error
  真变态时记 previous、已在 Error 时不覆盖（无 bevy
  对应物，代码注释已标）。
- NextState::reset：`StateMachine::reset_next_state()`
  清 pending+kind 回 Unchanged，幂等；current、
  PreviousState、state_changed、sequence/replaced 计数
  皆不动，reset 后新请求照常排队应用。
- selftest.rt 新增组 26（状态级）+ 组 27（宿主级）负向
  探针：保留不降级/不计替换、非法请求不冲掉 Pending、
  排队与 reset 不移 PreviousState、同态覆盖 previous、
  re-force 不以 Error 覆盖 previous、不同目标确替换、
  宿主边界保留的 Pending 同态确跑 exit+enter（降级则
  两者不增）、reset 后三钩子皆不跑且 transitions_applied
  不增。

计数（本线独立）：真差异修掉 +3（三项各一：保留语义
错位、PreviousState 缺失、reset 缺失；累计 13 = P2 9 +
同态小节 1 + 本节 3）/ 重分类 +0（累计 5）/ 回退未验。
分母不变：取 46 / 已转写 42 / blocked 4 / 舍 18（三项
皆在已计数的 NextState/State 资源条目内补齐语义，非
新增条目）。产出 9 文件 / 4,629 行，最大 app.rt 949
行（≤1000 ✓）；自测 25→27 组。候选 1 至此清账。

未做（仍候选，不清账）：候选 2–10 与 blocked 4 均未动。
