# 线5 hb_tasks 台账（bevy_tasks）

形态：`crates/hb_tasks/src/{lib,task,pool,usages,selftest}.rt`，
build.ml 注册 + hb_cli selftest 注册（`hb_tasks::selftest::selftest()`）。

## 已落地（真实现，自测 18）

- `TaskPool` / `TaskPoolBuilder`（num_threads/stack_size/thread_name/
  on_thread_spawn/on_thread_destroy）/ `ThreadExecutor`
  （try_tick/tick/run_until_idle）/ `with_local_executor` /
  `get_thread_executor` / `thread_num` / `is_threaded` /
  `pending_count` / `stats`。
- `spawn` / `spawn_local` → `Task<T>`：`poll` / `cancel` / `detach` /
  `is_finished` / `is_cancelled` / drop 取消（Bevy 规则）；
  `block_on` / `now_or_never` / `check_ready` /
  `available_parallelism` / prelude。
- `scope` / `scope_with_executor` + `Scope::spawn/spawn_on_scope/
  spawn_on_external`：结果按 spawn 序，body 可借环境（'env），
  嵌套 scope（task body 内再 scope）真测。
- `ComputeTaskPool` / `AsyncComputeTaskPool` / `IoTaskPool`：
  `task_pools!` X-macro 清单单一数据源展开 OnceLock 全局 +
  get_or_init/try_get/get + Deref<TaskPool>；
  `tick_global_task_pools_on_main_thread`（每池至多 100 格）。

## 真多线程（2026-12-30 探针 + 接真池）

Rattle std 线程能力独立探针（仓外单 crate，`--unproved` 编译真跑，
exit 0）实测全过：

- `available_parallelism` = Ok(4)（本机）；`thread::spawn` + `join()`
  直返值（非 Result），子线程 `current().id()` 与主线程不同。
- `thread::Builder` name+stack_size(1MiB) spawn → `io::Result` Ok；
  **name 被 runtime 忽略**：worker 内 `current().name() == None`
  （std 源码 builder.rt 明示 "It is ignored"）。
- `Barrier::new(4)` 四线程会合：1 leader，真并行才可能完成。
- `Arc<Mutex>` 竞争计数 8 线程 × 10000 = 80000 精确。
- `Mutex<VecDeque> + Condvar` 生产者/消费者 100 项 sum=4950
  （池队列原语）；`Condvar::wait(guard)` 直返 guard，无 poison。
- `thread::scope` 借环境 spawn+join；`park_timeout`/`unpark`、
  `sleep`、`yield_now`、线程内嵌套 spawn 均真跑通。
- std 无 `sync::mpsc`（sync.rt 导出面无 channel），池队列用
  Condvar 自建，不依赖 channel。

结论：能接真池，已接。执行模型双驱动、同一 API：

- **默认确定性串行保留**：builder `num_threads` 0/1（默认）=
  单线程 FIFO lazy 执行器（spawn 只入队，poll/tick/block_on/scope
  驱动），AGENTS「串行执行器先行 / 确定性优先」不变；
  `thread_num()==1`、`is_threaded()==false`。
- **opt-in 真池**：`num_threads > 1` 起该数 `std::thread` worker
  （stack_size 逐 worker 传入，0=std 默认），共享
  `Mutex<VecDeque> + Condvar` FIFO 队列；spawn 入队 + notify_one，
  worker pop 执行；`poll` 只报状态不驱动，`block_on` 在 task
  Condvar 上等；`tick` 为 work-helping（与 worker 抢队头）；
  `scope` 在至多 thread_num 个 scoped 线程上并行拉队列（非池
  worker，worker body 内 scope 不饿死池），结果仍 spawn 序；
  on_thread_spawn/destroy 逐 worker 在该 worker 上触发；
  最后一把 TaskPool 句柄 drop → shutdown、排空队列中 detached
  job、join 全部 worker（drop 在 worker 自身时 detach 防自 join
  死锁）；worker spawn 失败 build loud panic（Bevy 同）。
- stats 在 job 内、结果可见前计数，block_on 返回后 stats 精确
  （连跑 50 次自测无竞态；修复前 stats 滞后完成可见性约 10% 概率）。

真池自测（13–18）：4 worker rendezvous 会合 + 4 个不同非主线程
id（串行会 loud 失败不挂死）；200 job 精确 sum/stats；
双 worker 门控下 cancel-before-start 竞态确定性胜出、body 不跑、
tombstone 计数；并行 scope 会合 + spawn 序结果；shutdown 排空
detached；worker body 内嵌套 spawn + block_on。

## 执行模型与 Bevy 语义差（标注，不冒充）

- 共享 FIFO 队列，**不是 work-stealing**；真池完成序 = 调度序，
  非 spawn 序（scope 结果收集仍 spawn 序）。
- worker 无名（std Builder::name 忽略，见探针）；thread_name
  只作池名记录。
- `spawn_local` 同队列、Send+'static 界，真池上可能跑在 worker
  而非调用线程（Bevy 本地执行器语义未做）。
- body 是 `FnOnce() -> T` 同步闭包，不是 async future：跑完才
  返回，无 await 点，故 cancel 只在 body 启动前生效（真池上是与
  worker 的真实竞态，状态锁裁决；启动后 cancel 返回 false，
  body 跑完给结果）。Bevy 在 await 点取消。
- worker 内 block_on 排在满池后的 task 可死锁（Bevy 同类），
  靠池大小规避；确定性池 block_on 无驱动者 loud Deadlock。
- `Scope::spawn` 取 `&mut self`（Bevy `&self` 内部可变）。
- 全局池 `get()` 未初始化返回 loud Err（Bevy panic）；
  tick_global 跳过未初始化池（Bevy panic）；
  poll 后再 poll 返回 `TaskError::AlreadyPolled`（Bevy panic）。
- 全局三池默认确定性驱动；调用方 get_or_init 传
  num_threads>1 的 builder 即真池（tick_global 对真池为
  work-helping tick）。

## Blocked 登记（不假装）

- work-stealing / 每 worker 本地队列：未做，共享队列已够用时
  不冒充；需要时在 QueueState 后换。
- async future body / `Task<T>: Future` / BoxedFuture /
  ConditionalSend(Future)：Rattle core 有 Future/Poll/Waker，
  但 level/pin 面未探通，本轮不假装；同步闭包等价面已落地。
- panic 传播：Rattle `std::panic::catch_unwind` 实测不捕获
  （panic 直接 illegal-instruction abort），body panic（真池上
  含 worker 线程）会带崩进程；错误传播走 `Result<T, E>` 输出
  （真测）。等 std 修复再接。
- `ParallelIterator` / `ParallelSlice(Mut)`（rayon 形并行迭代）：
  未做；可用并行 scope 分块等价表达，需要时再抄接口。
- `task_scope` / `TaskRunner` / `TaskWorker`（ECS 并行 system
  调度面）：归 hb_ecs schedule 线对接时再定，未做。
- `edge_executor` waker 唤醒面：无 async 即无此面，随 async 一起。
