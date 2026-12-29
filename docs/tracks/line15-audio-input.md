# 线15 Audio / Input（Bevy 全抄补齐）— 取/舍 + 落码台账

> 阶段：接口语义转写 + 播放计划/事件状态机。未编译、未运行、未动 git、
> 未碰 `build.ml`（协调者挂图）。参考只读：
> `~/workspace/refs/bevy/crates/{bevy_audio,bevy_input}`
> （MIT/Apache-2.0，接口与语义照抄、保留归属）。
> **执行面诚实登记（AGENTS.md 接口 crate 铁律）**：bob 无音频面、无输入面，
> 本线不冒充已驱动——audio 产播放计划数据 + 校验，执行面逐项 blocked；
> input 抄事件面 + 状态机，窗口/设备采集归 OCaml 驱动，逐项登记。
> 计划/事件数据 ≠ 出声/采集，抄完 ≠ 一致 ≠ 能跑。

## 1. 盘点（分母）

| 源 | 规模 | 本线取什么 |
|---|---|---|
| bevy_audio（audio/audio_output/audio_source/pitch/sinks/volume） | 7 文件 1,930 行 | PlaybackMode/PlaybackSettings（ONCE/LOOP/DESPAWN/REMOVE + builder）、SpatialListener（默认 gap 4）、SpatialScale/DefaultSpatialScale、AudioPlayer、AudioSource/AudioLoader 扩展表/Pitch/Decodable 组织、Volume/GlobalVolume 全运算、AudioSink/SpatialAudioSink 状态机、AudioPlugin 配置、play/cleanup 系统语义转计划构建 |
| bevy_input（axis/button_input/common_conditions/gamepad/gestures/keyboard/mouse/timestamp/touch/unified） | 11 文件 7,346 行 | ButtonInput\<T\>/Axis\<T\> 状态机、KeyboardInput/KeyCode（195 变体）/Key（309 变体）/焦点丢失、MouseButton/MouseMotion/MouseWheel/累积量/像素行换算、GamepadButton（19+Other）/GamepadAxis（6+Other）/Gamepad/三类 settings+过滤数学/raw→processed 处理、Touch/Touches、gestures、unified、timestamp、common_conditions |

两参考 crate 合计 9,276 行（含测试与文档注释）。

## 2. 落码映射

新建 `crates/hb_audio/`（7 文件 2,110 行）+ `crates/hb_input/`
（14 文件 5,684 行），合计 21 文件 7,794 行，单文件最大 994 行
（logical_key.rt，≤1000 ✓）。两 crate 均只依赖 core/std（协调者挂
`build.ml` 时再接 hb_asset/hb_ecs；error 形状与 hb_camera/hb_light 同构）。
KeyCode/Key 变体表由参考源机械提取（防转写错），顺序为上游顺序，
并生成 name()/from_name() 驱动边界表。

| 文件 | 行数 | 内容 |
|---|---|---|
| hb_audio/src/error.rt | 109 | AudioError + identifier/有限/正数校验（NaN 大声失败） |
| hb_audio/src/volume.rt | 258 | Volume Linear/Decibels 互转、equals/compare（bevy PartialEq/Ord 语义）、百分比/scale/fade、mul/div 左右表示规则、GlobalVolume |
| hb_audio/src/source.rt | 371 | AudioFormat 六扩展、AudioSource（字节携带不解码）、Pitch、SourceKind/DecoderPlan、AudioSourceRegistry（AddAudioSource 数据面）、AudioPlayer |
| hb_audio/src/playback.rt | 384 | PlaybackMode、PlaybackSettings 四常量+builder+校验、SpatialListener/SpatialScale/DefaultSpatialScale |
| hb_audio/src/sink.rt | 422 | SinkState 状态机（mute managed_volume 语义、play/pause/stop/seek、advance 计划时钟、Loop 回绕/Once 排空）、AudioSink/SpatialAudioSink 耳位/发射位 |
| hb_audio/src/plan.rt | 519 | AudioPlugin、QueuedAudio→PlaybackPlan（有效音量=settings×global、空间缩放几何、deferred 未加载、FinishAction 清理语义）、blocked 清单、plan_text 确定性渲染 |
| hb_audio/src/lib.rt | 47 | 导出 + selftest 汇总（23 项） |
| hb_input/src/error.rt | 89 | InputError + 有限/区间校验 |
| hb_input/src/button_input.rt | 314 | ButtonState、ButtonInput\<T\> 全状态机（press/repeat 不重触发、release_all、clear/reset） |
| hb_input/src/axis.rt | 147 | Axis\<T\> MIN/MAX clamp、set 返回旧值、remove |
| hb_input/src/key_code.rt | 656 | NativeKeyCode + KeyCode 195 变体 + name/from_name |
| hb_input/src/logical_key.rt | 994 | NativeKey + Key 309 变体（Character/Unidentified/Dead 载荷）+ name/from_name |
| hb_input/src/keyboard.rt | 231 | KeyboardInput/KeyboardFocusLost、KeyboardState 双资源帧更新（焦点丢失只 release_all KeyCode，保留上游不对称并注明） |
| hb_input/src/mouse.rt | 375 | MouseButton/Input/Motion/Wheel、Accumulated*、MouseScrollPixelsPerLine（默认 100）、MouseState 帧累积（scroll 单位 last-wins 保留上游语义） |
| hb_input/src/touch.rt | 453 | TouchPhase/ForceTouch/TouchInput/Touch/Touches 全状态机（Moved 未知 id 忽略、Ended/Canceled 未知 id 仍记录，皆上游语义） |
| hb_input/src/gamepad_settings.rt | 535 | ButtonSettings（0.75/0.65 滞回）、AxisSettings（死区/活区/阈值+重缩放过滤）、ButtonAxisSettings（0.05/0.95）、GamepadSettings 覆盖表 |
| hb_input/src/gamepad.rt | 737 | GamepadButton/Axis/Input、raw/processed 事件全套、连接事件、Gamepad 状态（默认全按钮/轴预注册 0.0）、摇杆/dpad、rumble 请求数据 |
| hb_input/src/gamepad_process.rt | 410 | 连接系统+事件处理系统转数据变换（阈值抑制、raw 存储/scaled 发射、数字翻转事件、未知 id 计数 dropped_unknown 不静默） |
| hb_input/src/gestures_unified.rt | 339 | Pinch/Rotation/DoubleTap/Pan 手势值、InputTimestamp、unified Control/InputValue/InputMessage+一致性校验、common_conditions（ToggleCondition+自由函数） |
| hb_input/src/driver.rt | 328 | InputPlugin 特性开关、FrameInput/InputState 聚合帧（插件顺序）、rumble 队列、blocked_capture 清单 |
| hb_input/src/lib.rt | 76 | 导出 + selftest 汇总（45 项） |

## 3. 取/舍清单

取（转写为 Rattle）：上表全部接口语义与 bevy 默认值；Volume 互转与
运算规则；sink mute/排空/回绕语义；ButtonInput/Axis/Touches 状态机；
gamepad 过滤数学（clamp→重缩放→阈值抑制，含 bevy 测试表数值）；
raw→processed 事件流顺序与滞回；scroll 累积单位规则；焦点丢失语义。

舍 / blocked（显式登记，未假装实现）：
- **audio 执行面全 blocked**（每份 PlaybackPlan 的 `blocked` 恒非空，
  5 项）：`audio_output_device`（无 rodio/cpal 设备层，bob 无音频）、
  `decoder_execution`（字节只携带不解码）、`pitch_synthesis`、
  `spatial_panning_execution`（耳/发射几何只规划）、`sample_mixing`。
  bob 无对应面，按 AGENTS.md 铁律逐项登记，不冒充已驱动；将来真驱动
  需 OCaml 驱动侧音频后端，届时以 PlanEntry 为输入。
- **input 采集面全归 OCaml 驱动**（`blocked_capture()` 8 项）：
  window_event_capture（winit 排除）、keyboard_layout_mapping、
  gamepad_device_enumeration（gilrs 排除）、touch_device_capture、
  gesture_recognition、focus_detection、rumble_motor_execution、
  clipboard。本 crate 只收驱动已解码事件。
- 通用：反射 derive 不抄（禁反射铁律）；ECS Component/Resource/Message
  标记不抄，资源改为普通 struct + apply_frame 帧步进；rodio 类型
  （Player/SpatialPlayer/SeekError/Source）不抄，SeekError 扁平为
  BeyondEnd/Empty 两形；Decodable 关联类型扁平为 SourceKind+DecoderPlan。

偏差（与 bevy 行为不同，已登记）：
- f32→f64、Vec2/Vec3→元组（bob 米制 Z-up）、Duration→整数微秒、
  Entity→u64 id、Handle\<Source\>→注册表名、SmolStr→String、
  HashSet/HashMap→插入序 Vec（确定性迭代，bevy 顺序任意）。
- 大声失败替代静默/警告：NaN/∞ 音量与轴值、speed≤0、零时长、
  未知扩展名/源名/重复注册、kind 不匹配、spatial 无发射位
  （bevy 警告用零）、多 SpatialListener（bevy 警告用第一个）、
  emitter 给了但 spatial=false、scale 给了但 spatial=false、
  start≥源长、空 sink play（bevy 静默无操作）、禁用族喂事件、
  unified control/value kind 不一致、repeat/文本挂在 release 上、
  帧内时间戳递减。批次校验先于变更（原子帧，bevy 边读边应用）。
- 接口形态：Volume 的 Mul/Div 运算符→mul()/div() 方法、PartialEq→
  equals()/compare()（派生相等与 bevy 语义矛盾）；any_*/all_* 收切片
  而非 IntoIterator；get_* 返回 Vec 而非迭代器；Gamepad::get 拆
  get_axis/get_button/get_input；common_conditions 闭包→结构体+函数；
  settings 的非 try set_*（出错静默保留旧值）不抄，只留 try_set_*；
  typed settings error→InputError 消息；filter()/process_touch_event
  改 pub 供驱动边界测试。
- f64 阈值边沿：bevy f32 下 0.44−0.43<0.01 抑制，f64 下 ≥0.01 不抑制；
  selftest 已用 0.439 避开该边沿，语义公式本身未改。

## 4. 计划/驱动契约与诚实清单

- audio：`build_plan(plugin, registry, queue, listeners)` 全校验后才产出，
  一坏全拒、无部分计划；source 未加载进 `deferred_entities`（bevy 等资产）；
  有效音量 = settings×global（muted 由 sink managed_volume 承接）；
  空间几何已乘 spatial_scale（per-player 覆盖优先于插件默认）；
  无 listener 时用 bevy 的原点默认 listener（上游文档行为，几何中可见）；
  `PlanEntry::make_sink/make_spatial_sink` 物化计划侧状态机供实时控制；
  `advance(elapsed)` 是宿主时钟驱动的确定性计划时钟，不产生采样。
- input：`InputState::apply_frame(&FrameInput)` 按插件顺序
  keyboard→mouse→gamepad→touch 应用，gestures/unified 只校验透传；
  gamepad 处理返回 processed 事件流 + dropped_unknown/
  suppressed_by_threshold 计数（bevy 静默丢弃处全部计数）；
  rumble 只入队校验，执行归驱动。
- 两 crate 均无 IO、无反射、无 bob 调用（bob 无对应面，见 §3 blocked）；
  确定性：同输入同输出，plan_text 同计划同字节。

## 5. 负向探针（selftest 内，编译后跑）

hb_audio 23 项 + hb_input 45 项 = 68 项（本线独立计数，不跨线求和；
audio/input 分开报，不合并口径）。负向覆盖：
- audio：NaN/∞ 音量（-inf dB 静音合法）、除以静音后校验拒绝、
  未知扩展名、空字节、零频率/零时长 pitch、重复注册、未知源、
  kind 不匹配、重复 entity、spatial 无发射位/游离 emitter、
  双 listener、start 越界、零/NaN speed、scale 无 spatial、
  零向量 scale、耳重合、排空 sink play/seek、seek 越界。
- input：repeat 不重触发、同帧 press+release、NaN 轴值且存储不被污染、
  KeyCode/Key 未知/误大小写/载荷名不解析、repeat-release/文本挂
  release/时间戳递减且坏批次不变更状态、NaN motion/wheel 原子拒绝、
  混合 scroll 单位、零换算比、NaN touch/越界 force、settings 越界与
  倒置阈值、NaN raw gamepad 事件、未知 gamepad 计数、阈值抑制不更新
  存储、断开未知 id 计数、unified kind 不一致、禁用族喂事件、
  未知 gamepad rumble、NaN 手势。
正向钉：bevy 文档/测试数值（0.5 线性≈-6.0206dB、20dB=10×、axis/
button-axis 过滤表、0.75/0.65 滞回、100px/line、gap 4 耳位、
有效音量 0.8×0.5=0.4、空间缩放几何、Loop 回绕余数、dpad/摇杆合成）。

## 6. 未验 / 待协调者

- 未编译（任务指令）：Rattle 语法按仓内已见证习语写；未见证面需编译
  轮次当场暴露——f64::log10、u64::checked_add、元组相等、结构体变体
  模式 `{ .. }`、const 结构体常量、固有 `default()`、泛型
  `T: PartialEq + Clone` 约束、索引赋值、`let _ =`、char 字面量。
- `build.ml` 未碰：两 crate 待挂图（建议 deps 仅 core/std 起步；
  后续 hb_audio 接 hb_asset 句柄、hb_input 接 hb_ecs Entity 时，
  u64 id/注册表名是预留的替换点，语义不变）。
- BEVY_COVERAGE.md 中 bevy_audio/bevy_input 仍标 📋，待协调者核对
  本台账后改 🔨/✅（本线不改覆盖表，避免与并行线冲突）。
- 真驱动待办（非本线可完成）：OCaml 驱动音频后端消费 PlaybackPlan、
  窗口/设备采集喂 FrameInput；在此之前不得宣称出声或采集已通。
