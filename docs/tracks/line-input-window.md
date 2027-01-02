# 线5 Input + Window examples — 台账

> 范围：`refs/bevy/examples/input` 13 例 + `refs/bevy/examples/window`
> 14 例，落 `examples/input_*/`、`examples/window_*/`（每例
> `gen.ml` + `<例>.humanoc`，GLB 部件生成物不进仓）。
> 不 commit 不 push（协调者统一核对提交），未改共享代码，bob 零改动。
>
> **形态（诚实登记）**：input 例全部是**脚本化输入回放**——上游靠真
> 键盘/鼠标/手柄/触摸事件驱动，本仓 project 形式无输入面，故把固定
> 事件脚本回放为 clip 骨骼摆动（单摆枢轴、5 秒余弦缓动）：部件运动 +
> 烘焙颜色状态承载事件语义（pressed/just_pressed/just_released、
> 轴值、事件流顺序等），头注释逐例明示「回放非真交互」。window 例
> 做非 UI/2D 的可视部分（clear_color 背景、screenshot 上游 3D 场景、
> framepace limiter 态、low_power 旋转 cube、多窗口双视图等）；
> 平台窗口面（winit 窗口创建/装饰/全屏/光标抓取与图标/present
> mode/显示器枚举）按 AGENTS.md 排除并逐例登记理由，UI/Text/Text2d
> 排除，其信息量以彩色 3D 面板/条呈现。逐帧变色/缩放无对应面：
> 状态烘焙为独立彩色部件，运动承载转变，不冒充已驱动。

## 计数（本线独立，不跨线求和）

| 类 | 上游例数 | 做场景 | 整例排除 | 说明 |
|---|---|---|---|---|
| input | 13 | 13 | 0 | 全脚本化回放；真设备采集面逐例排除登记 |
| window | 14 | 14 | 0 | 全做可视部分；平台窗口/UI/2D 面逐例排除登记 |
| 合计 | 27 | 27 | 0 | 排除的是「面」不是「例」，见下表逐例登记 |

共同排除面（每例头注释都有，此处不重复计数）：
- input：真设备采集（winit/gilrs 平台面）、控制台 info!/println!
  日志（无文本面，事件序/状态改部件运动+颜色）、逐帧变色（无材质
  动画面，颜色烘焙）、UI 说明文本。
- window：平台窗口面（winit/装饰/全屏/光标/present mode/枚举）、
  UI/Text/Text2d、逐帧变色/缩放。

## input 13 例

| 例 | 回放语义（运动/颜色状态） | 额外排除/blocked | 验证 |
|---|---|---|---|
| input_char_input_events | 5 字符瓦片 x 滑动幅度递增=字符流到达序，灰条=被跳过的 release | — | ✅ verify ok（7 parts，gif 2.15 MiB） |
| input_gamepad_input | South 瓦片下压=just_pressed/released，橙条=RightTrigger2 模拟量，蓝钮 x 滑=LeftStickX | 手柄枚举（gilrs） | ✅ verify ok（5 parts，gif 2.27 MiB） |
| input_gamepad_input_events | 5 条事件流条（connection/axis/button/state/ordered）x 滑 | 手柄枚举（gilrs） | ✅ verify ok（6 parts，gif 2.24 MiB） |
| input_gamepad_rumble | N/E/S/W 四面键 x 抖幅度=震动强度（East MAX 最大、South weak 0.25 最小），白瓦=Start Stop | **震动电机执行 blocked**（bob 无触觉面），只可视化请求强度 | ✅ verify ok（6 parts，gif 2.02 MiB） |
| input_input_timestamps | 4 条时间线（keyboard/mouse button/motion/wheel）+刻度瓦 | 真时钟时间戳不测，clip 时间示意 | ✅ verify ok（8 parts，gif 2.57 MiB） |
| input_keyboard_input | KeyA（物理位）与 '?'（逻辑键）瓦下压，三状态灯 pressed 绿/just_pressed 黄/just_released 红 | — | ✅ verify ok（6 parts，gif 1.96 MiB） |
| input_keyboard_input_events | 按键事件瓦流，press 绿/release 灰交替 | — | ✅ verify ok（7 parts，gif 2.14 MiB） |
| input_keyboard_modifiers | Ctrl/Shift/A 三瓦向中心汇聚，绿灯=chord 触发 | — | ✅ verify ok（5 parts，gif 1.78 MiB） |
| input_mouse_grab | 光标瓦滑向中心锁定（红条=Locked），Escape 瓦下压=释放 | 光标抓取/隐藏（CursorOptions）平台面 | ✅ verify ok（5 parts，gif 2.53 MiB） |
| input_mouse_input | 左键瓦下压，绿条=AccumulatedMouseMotion，橙条=AccumulatedMouseScroll | — | ✅ verify ok（6 parts，gif 2.07 MiB） |
| input_mouse_input_events | 7 条流（button/motion/cursor/wheel/pinch/rotation/double-tap），手势三条暗色=平台门控 | 手势上游仅 macOS 触发，此处回放非感知 | ✅ verify ok（8 parts，gif 2.57 MiB） |
| input_touch_input | 触摸面三垫：just_pressed 绿/active 黄/just_canceled 红下压，灰条=just_released | — | ✅ verify ok（6 parts，gif 2.59 MiB） |
| input_touch_input_events | 触摸事件瓦流，阶段色 Started 绿/Moved 青/Ended 灰/Canceled 红 | — | ✅ verify ok（7 parts，gif 2.15 MiB） |

## window 14 例

| 例 | 可视部分（真做） | 额外排除/blocked | 验证 |
|---|---|---|---|
| window_clear_color | background=0.5,0.5,0.9 即初始 ClearColor，紫面板滑入=Space 后 PURPLE 态，3D cube/plane 替 Camera2d 空场景 | clear colour 不能 clip 中途变（background 静态），两态同框、运动表转变 | ✅ verify ok（3 parts，gif 2.42 MiB） |
| window_custom_cursor_image | 精灵表帧格 + 光标瓦旋转（flip），T/X/Y/C 瓦下压 | OS 自定义光标图平台面；flip/rect 态以瓦呈现 | ✅ verify ok（11 parts，gif 2.92 MiB） |
| window_framepace | limiter 三态条 Auto 绿/Off 红/Manual 30fps 黄，绿光标圈瓦 x 巡游，cube 旋转 | **真帧 pacing/限帧不测**（渲染固定 150 帧 30fps），诊断日志排除 | ✅ verify ok（6 parts，gif 2.26 MiB） |
| window_low_power | 上游场景真做：0.5 cube srgb(0.8,0.7,0.6) 真旋转，四模式条=game/desktop_app/+RequestRedraw/+WakeUp 循环 | WinitSettings 反应式更新、RequestRedraw、PresentMode 平台面，功耗不测 | ✅ verify ok（6 parts，gif 1.88 MiB） |
| window_monitor_info | 双显示器面板 + 信息条（size/Hz/position/scale）滑入，红瓦=移除/Esc | 显示器枚举、全屏 WindowMode、OnMonitor 平台面，不读真显示器 | ✅ verify ok（6 parts，gif 2.86 MiB） |
| window_multi_window_text | 双窗口面板，文本条 1x vs 2x 高=scale override 1.0/2.0，青条横跨=layer[0,1] | 第二 OS 窗口、RenderLayers 路由、Text/Text2d 排除 | ✅ verify ok（6 parts，gif 3.18 MiB） |
| window_multiple_windows | 方框环替 torus 旋转于双视图面板（正面/侧面）之间 | 第二 OS 窗口+RenderTarget 路由排除；torus GLTF 资产未抄，方框环替 | ✅ verify ok（7 parts，gif 3.01 MiB） |
| window_persisting_window_settings | 窗口面板 x 滑=move，尺寸条=resize，绿瓦=关闭时写设置 | 设置落盘、WindowMoved/Resized/CloseRequested、全屏恢复平台面，不真保存 | ✅ verify ok（5 parts，gif 2.39 MiB） |
| window_scale_factor_override | 500x300 比例窗口面板，文本条 1x/2x/3x 高=override 步进，Enter/方向键瓦 | OS scale factor 及 override、窗口标题平台面；渲染分辨率固定 854x480 | ✅ verify ok（7 parts，gif 2.69 MiB） |
| window_screenshot | 上游 3D 场景真做（5x5 绿 plane、cube srgb(0.8,0.7,0.6)），白快门框扫过=捕获瞬间，计数瓦 0/1/2 | Screenshot 捕获/save_to_disk、Progress 光标平台面；gif 本身即捕获帧，不写 PNG | ✅ verify ok（6 parts，gif 1.94 MiB） |
| window_transparent_window | 浅色背景=桌面替身，icon cube 无框悬浮旋转（装饰关） | 窗口透明、CompositeAlphaMode、装饰平台面；alpha-0 clear 不能显真桌面；Sprite/icon.png 2D 排除 cube 替 | ✅ verify ok（3 parts，gif 1.77 MiB） |
| window_window_drag_move | 无装饰窗口面板 x 拖动，A/S/D 瓦，方向条=resize 方向循环 | start_drag_move/resize OS 拖动环平台面 | ✅ verify ok（6 parts，gif 2.46 MiB） |
| window_window_resizing | 三分辨率面板按 640x360/800x600/1920x1080 比例，1/2/3 键瓦 | 真窗口 resize+WindowResized 平台面；渲染尺寸不变 | ✅ verify ok（7 parts，gif 2.50 MiB） |
| window_window_settings | 窗口面板明暗两半=theme，顶层条=WindowLevel，V/T/1-2-3/Space/F 五开关瓦 | PresentMode/WindowLevel/enabled_buttons/theme/光标/标题全平台面，只呈状态瓦 | ✅ verify ok（9 parts，gif 2.97 MiB） |

## 验证

每例真跑（bob 真渲染，非静帧）：
`ocaml tools/humanoc.ml render --project examples/<例>/<例>.humanoc
--out build/examples/<例> --fast --size 854x480 --frames 150
--fps 30 --render <例>.gif`，要求输出 `verify ok` 且 gif 非空。
逐例结果见上表「验证」列：**27/27 verify ok**（input 13/13、
window 14/14），gif 均落 `build/examples/<例>/<例>.gif`
（854x480、150 帧、30fps；input_keyboard_input 已用 ffprobe
抽查 width=854 height=480 r_frame_rate=30/1 nb_read_frames=150）。
途中 3 例曾因部件近触间隙被 verify fail-closed 拦下
（input_mouse_input、input_mouse_input_events、
window_persisting_window_settings），调整部件间距/摆幅后重跑通过。

## 文件

- `examples/input_*/gen.ml` + `examples/input_*/*.humanoc`（13 例）
- `examples/window_*/gen.ml` + `examples/window_*/*.humanoc`（14 例）
- 本台账 `docs/tracks/line-input-window.md`
- 生成物 `examples/*/*.glb`、`build/examples/*/*.gif` 不进仓
  （.gitignore / build 目录）。
