# 线5 hb_tasks 台账（bevy_tasks）

形态：`crates/hb_tasks/src/{lib,task,pool,usages,selftest}.rt`，
build.ml 注册 + hb_cli selftest 注册（`hb_tasks::selftest::selftest()`）。

## 已落地（真实现，自测 12）

- `TaskPool` / `TaskPoolBuilder`（num_threads/stack_size/thread_name/
  on_thread_spawn/on_thread_destroy）/ `ThreadExecutor`
  （try_tick/tick/run_until_idle）/ `with_local_executor` /
  `get_thread_executor` / `thread_num` / `pending_count` / `stats`。
- `spawn` / `spawn_local` → `Task<T>`：`poll`（驱动一格 FIFO 后报
  Poll）/ `cancel` / `detach` / `is_finished` / `is_cancelled` /
  drop 取消（Bevy 规则）；`block_on` / `now_or_never` / `check_ready`
  / `available_parallelism` / prelude。
- `scope` / `scope_with_executor` + `Scope::spawn/spawn_on_scope/
  spawn_on_external`：结果按 spawn 序，body 可借环境（'env），
  嵌套 scope（task body 内再 scope）真测。
- `ComputeTaskPool` / `AsyncComputeTaskPool` / `IoTaskPool`：
  `task_pools!` X-macro 清单单一数据源展开 OnceLock 全局 +
  get_or_init/try_get/get + Deref<TaskPool>；
  `tick_global_task_pools_on_main_thread`（每池至多 100 格）。

## 执行模型与 Bevy 语义差（标注，不冒充）

- 单线程确定性 FIFO 执行器（AGENTS 确定性优先、串行执行器先行），
  形似 bevy single_threaded_task_pool 变体但 lazy：spawn 只入队，
  poll/tick/block_on/scope 驱动。`thread_num()==1`；
  builder 的 num_threads 只记录（`requested_threads()`）不产生并行。
- Rattle std 线程面已探明可用：`std::thread::spawn`/JoinHandle、
  `Arc`/`Mutex`（lock 直接给 guard，无 poison Result）、`Condvar`、
  `OnceLock`、`available_parallelism` 均真跑通；job/state 类型已
  Send 化，后续换 worker 后端不动 API。真并行执行 = blocked
  （确定性口径未放行），不是能力缺失。
- body 是 `FnOnce() -> T` 同步闭包，不是 async future：一次 tick
  跑完，无 await 点，故 cancel 只在 body 启动前生效（启动后
  cancel 返回 false，body 跑完给结果）。Bevy 在 await 点取消。
- `Scope::spawn` 取 `&mut self`（Bevy `&self` 内部可变）。
- 全局池 `get()` 未初始化返回 loud Err（Bevy panic）；
  tick_global 跳过未初始化池（Bevy panic）；
  poll 后再 poll 返回 `TaskError::AlreadyPolled`（Bevy panic）。

## Blocked 登记（不假装）

- 真多线程并行执行 / work-stealing / ThreadExecutor 跨线程 tick：
  等确定性口径放行后以现有 Send job 面接 worker。
- async future body / `Task<T>: Future` / BoxedFuture /
  ConditionalSend(Future)：Rattle core 有 Future/Poll/Waker，
  但 level/pin 面未探通，本轮不假装；同步闭包等价面已落地。
- panic 传播：Rattle `std::panic::catch_unwind` 实测不捕获
  （panic 直接 illegal-instruction abort），body panic 会带崩进程；
  错误传播走 `Result<T, E>` 输出（真测）。等 std 修复再接。
- `ParallelIterator` / `ParallelSlice(Mut)`（rayon 形并行迭代）：
  未做；可用 scope 分块等价表达，需要时再抄接口。
- `task_scope` / `TaskRunner` / `TaskWorker`（ECS 并行 system
  调度面）：归 hb_ecs schedule 线对接时再定，未做。
- `edge_executor` waker 唤醒面：无 async 即无此面，随 async 一起。
