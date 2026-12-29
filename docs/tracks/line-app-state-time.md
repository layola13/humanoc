# 线2 examples 台账：app + state + time

范围：`refs/bevy/examples/{app,state,time}`（~/workspace/refs/bevy）
逐例语义抄为 3D 可视化场景。只改 `examples/app_*/`、
`examples/state_*/`、`examples/time_*/` 与本台账；不改共享代码，
协调者统一 commit/push。

形态（每例）：`gen.ml`（OCaml 胶水，`#use "../../tools/glb.ml"`，
GLB 部件，生成物 gitignore）+ `<dir>.humanoc`（头注释登记语义与
blocked）。块 = 系统/状态/插件/资源，条 = 流向/时间轴，颜色与
高度编码语义；每部件在 gen.ml/.humanoc 有语义标签。真实 3D 场景
例（headless_renderer / externally_driven / render_recovery）
保留上游 Circle/Cuboid 尺寸与 srgb(124,144,255) 颜色（圆盘以
薄板近似，登记在头注释）。

验证命令（每例真跑）：
`ocaml tools/humanoc.ml render --project examples/<dir>/<dir>.humanoc
--out build/examples/<dir> --fast --size 854x480 --frames 150
--fps 30 --render <dir>.gif`，verify ok 才计完成。

## 计数（本线独立，不跨线求和）

| 口径 | 数 |
|---|---|
| 上游分母 | app 18 + state 4 + time 3 = 25 |
| 已落场景（gen.ml + .humanoc） | 25 |
| 真跑 verify ok | 25/25 |
| blocked/排除登记 | 25 例均有头注释登记（见下） |
| 文件 | 50（25 gen.ml + 25 .humanoc），单文件 ≤76 行 |

## 逐例

| # | 上游 | 目录 | 部件 | 语义要点 | blocked/排除 | verify |
|---|---|---|---|---|---|---|
| 1 | app/custom_loop.rs | app_custom_loop | 16 | 自定义 runner：finish/cleanup→stdin 行→Input 资源→update，print/exit 两系统，exit 返回 AppExit | stdin/控制台打印无 bob 面 | verify ok |
| 2 | app/drag_and_drop.rs | app_drag_and_drop | 12 | DefaultPlugins+Update 读 FileDragAndDrop 消息并 info! | winit/OS 拖放事件平台面排除 | verify ok |
| 3 | app/empty.rs | app_empty | 2 | App::new().run() 孤块 | 无内容可渲染 | verify ok |
| 4 | app/empty_defaults.rs | app_empty_defaults | 10 | App+DefaultPlugins 弧形插件块 | 窗口/winit/render 排除；插件数示意 | verify ok |
| 5 | app/externally_driven_headless_renderer.rs | app_externally_driven_headless_renderer | 24 | 无 winit 手动泵：500×500 target、真场景立方体2、10 次 screenshot+update+2 次 readback、相机轨道 | SubApps/wgpu poll/Screenshot 落盘无 bob 面 | verify ok |
| 6 | app/headless.rs | app_headless | 18 | run_once 一次 + run_loop(1/60) counter 每60打印、第二 app 禁 LogPlugin | Cargo feature 门不渲染 | verify ok |
| 7 | app/headless_renderer.rs | app_headless_renderer | 15 | 1920×1080 single_image、真场景立方体1、GPU image→buffer→channel→save→exit 管线 | wgpu RenderGraph/buffer map/channel 无 bob 面 | verify ok |
| 8 | app/log_layers.rs | app_log_layers | 10 | custom_layer(fmt+CustomLayer)+fmt_layer 覆盖，五级日志条 | tracing subscriber/stderr 格式无 bob 面 | verify ok |
| 9 | app/log_layers_ecs.rs | app_log_layers_ecs | 17 | CaptureLayer→mpsc→CapturedLogMessages→transfer→LogMessage→viewer，tailwind 400 级别色 | tracing/mpsc/UI viewer 排除 | verify ok |
| 10 | app/logs.rs | app_logs | 23 | 五级（trace/debug 默认过滤）+ *_once + 10×info_once + once! + P panic | 日志输出/RUST_LOG/键盘/UI 排除 | verify ok |
| 11 | app/no_renderer.rs | app_no_renderer | 13 | 空窗口 + RenderPlugin backends=None 划叉 | winit/wgpu 后端选择排除 | verify ok |
| 12 | app/plugin.rs | app_plugin | 18 | PrintMessagePlugin build 注入 state 资源+Update 系统，1s Repeating Timer 五 tick | 日志文本无 bob 面 | verify ok |
| 13 | app/plugin_group.rs | app_plugin_group | 11 | HelloWorldPlugins=hello+world 两插件 beside DefaultPlugins，注释 disable 幽灵块 | 日志文本；注释变体未执行 | verify ok |
| 14 | app/render_recovery.rs | app_render_recovery | 13 | 真场景立方体2 + O/V/D/L 四触发 + 1..5 五策略 Ignore/Panic/Exit/Stop/Recover | wgpu device loss/OOM/键盘/help UI 排除 | verify ok |
| 15 | app/return_after_run.rs | app_return_after_run | 10 | run 前 println→窗口 app→关窗返回→run 后 println | winit 事件循环、iOS/Web 不返回注记 | verify ok |
| 16 | app/settings.rs | app_settings | 15 | Counter+OtherSettings 同组 counter 合并 TOML、Space±、deferred 0.1s/sync 保存 | Reflect 铁律禁用、TOML/偏好目录/窗口 UI 键盘 blocked | verify ok |
| 17 | app/thread_pool_resources.rs | app_thread_pool_resources | 7 | TaskPoolPlugin with_num_threads(4) 四线程柱 | 线程池无 bob 面（串行优先） | verify ok |
| 18 | app/without_winit.rs | app_without_winit | 10 | disable WinitPlugin 划叉、单 tick、spawn Camera3d | winit 事件循环按上游设计排除 | verify ok |
| 19 | state/computed_states.rs | state_computed_states | 15 | Menu+InGame{paused,turbo} 四组合 2×2、四个 ComputedStates 派生块、SPEED100/TURBO300 | UI/键盘/sprite 排除 | verify ok |
| 20 | state/custom_transitions.rs | state_custom_transitions | 12 | OnReenter/OnReexit 身份转换回路、restart 同态 teardown/setup | UI/sprite/键盘排除 | verify ok |
| 21 | state/states.rs | state_states | 9 | Menu(0.15 按钮)→InGame、OnEnter/OnExit、run_if 门、hover 0.25 | UI/picking/sprite/键盘排除 | verify ok |
| 22 | state/sub_states.rs | state_sub_states | 13 | InGame 内嵌 IsPaused Running/Paused 子状态、Space toggle、DespawnOnExit | UI/text/sprite/键盘排除 | verify ok |
| 23 | time/time.rs | time_time | 9 | Real/Fixed 1s/Virtual max_delta 5s 三时钟、速度 0.5/1/2、pause、stdin runner | stdin/控制台打印无 bob 面 | verify ok |
| 24 | time/timers.rs | time_timers | 10 | main 20s Once 比例条、percent 4s Repeating 四 tick、entity 5s Once、末尾 pause | 日志文本无 bob 面 | verify ok |
| 25 | time/virtual_time.rs | time_virtual_time | 21 | Real 白 / Virtual GOLD 双 lane sin 采样、virtual 2× 相位、pause/速度 clamp 0.25..5、250ms info | sprite/UI/键盘排除 | verify ok |

## blocked 汇总（诚实登记，不冒充）

- 平台/窗口面（AGENTS.md 排除）：winit、OS 拖放、窗口关闭事件、
  iOS/Web run 不返回 —— drag_and_drop / return_after_run /
  without_winit / settings / no_renderer。
- 日志面无 bob 对应：tracing layers、LogPlugin 过滤、info! 文本
  —— logs / log_layers / log_layers_ecs / plugin / plugin_group /
  custom_loop / time / timers。
- wgpu/渲染管线面：SubApps、device poll、Screenshot readback、
  RenderGraph copy、device loss/OOM 恢复 —— headless_renderer /
  externally_driven_headless_renderer / render_recovery。
- 线程池：thread_pool_resources（4 线程仅示意）。
- 反射：settings 的 ReflectSettingsGroup 按铁律禁用，持久化
  TOML/偏好目录 blocked。
- UI/2D/键盘/sprite：state 四例、virtual_time、logs、settings
  的按钮/文本/输入按排除表登记，场景只保留状态机/时间语义。
- 静态视频：项目形态无逐帧系统执行，150 帧为同一语义场景
  （timer tick/泵次/相位以空间标记编码，不假装实时运行）。
