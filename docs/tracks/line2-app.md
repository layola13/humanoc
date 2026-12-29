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
- 真差异 / 回退：P2 扫描未开始，均为 0，不预填。

| 口径 | 数 |
|---|---|
| 源文件盘点 | 36 文件 / 15,146 行（bevy_app 13/6,654；bevy_state 13/4,645；bevy_time 10/3,847） |
| 取（语义条目，分母） | 46 |
| 已转写 | 42 |
| blocked | 4 |
| 舍（登记，不进分母） | 18 |
| 真差异 / 回退 | 0 / 0（P2 未开始） |
| 产出 | 8 文件 / 3,824 行 Rattle，单文件最大 961 行（≤2000 ✓） |
| 负向探针/自测 | selftest.rt 24 组探针（已写未跑，P3 执行） |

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

- crates/hb_app/src/lib.rt（47）— crate 表面与归属声明
- crates/hb_app/src/error.rt（382）— AppError/Registry/冲突检查
- crates/hb_app/src/clock.rt（645）— Clock/Virtual/Fixed/FixedStepBatch/Timer/Stopwatch/Gate（唯一权威时钟）
- crates/hb_app/src/state.rt（271）— AppState/转换表/StateMachine
- crates/hb_app/src/schedule.rt（614）— 十一层/十四集/systems!/顺序/歧义
- crates/hb_app/src/plugin.rt（491）— 描述符/生命周期/五组/GroupBuilder
- crates/hb_app/src/app.rt（972）— HumanApp/四 Runner/串行执行器/Doctor
- crates/hb_app/src/selftest.rt（534）— 24 组探针（含负向、batch 平铺/丢弃不重编号）
- docs/tracks/line2-app.md — 本台账

下一步（非本批）：P2 差分扫描（API 表面/默认值/错误行为逐项对
源）；P3 低并发编译 + 跑 selftest；线1 接口落地后解 blocked 1。
