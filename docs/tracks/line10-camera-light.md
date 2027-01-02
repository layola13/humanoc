# 线10 Camera / Light（Bevy 全抄扩线）— 取/舍 + 落码台账

> 阶段：接口语义转写 + bob 底层映射。未编译、未运行、未动 git、未碰
> `build.ml`（协调者挂图）。参考只读：
> `~/workspace/refs/bevy/crates/{bevy_camera,bevy_camera_controller,bevy_light}`
> （MIT/Apache-2.0，接口与语义照抄、保留归属；wgpu/渲染后端/窗口面不抄，
> 执行降为 bob `.pipe` 片段，AGENTS.md 铁律）。
> bob 表面只读 `bob/src/spec.txt` @scene，submodule 零改动。

## 1. 盘点（分母）

| 源 | 规模 | 本线取什么 |
|---|---|---|
| bevy_camera（camera/projection/components/clear_color/primitives/visibility） | 6 文件 + visibility 3 文件 | Camera/Viewport/Projection(Perspective/Orthographic/ScalingMode)/ClearColorConfig/ClearColor/Exposure/PhysicalCameraParameters/CameraOutputMode/MsaaWriteback |
| bevy_camera_controller（free/pan/pan_orbit） | 3 文件 + pan_orbit 13 文件 | PanOrbit 状态数学（target/radius/yaw/pitch、zoom/pitch clamp）、free-camera 基向量；输入/窗口面不抄 |
| bevy_light（directional/point/spot/ambient/rect/cascade 等） | 11 文件 + cluster 3 文件 | Directional/Point/Spot/Ambient/GlobalAmbient/Rect + SunDisk + shadow 配置面（ShadowConfig/ShadowMapSize/Cascade builder） |
| bob spec @scene | `camera(at,look,fov=,aperture=,focus=,ortho=)`、`light(kind,at=,dir=\|look=,color=,power=,radius=,angle=,blend=,size=)`、`world(color=,strength=)` | 底层映射目标，产片段文本 |

三参考 crate 合计约 15,005 行（含未取的 visibility/cluster/atmosphere/
probe/volumetric/gizmos 等，见 §3 舍清单）。

## 2. 落码映射

新建 `crates/hb_camera/`（6 文件 1,403 行）+ `crates/hb_light/`
（5 文件 1,231 行），合计 11 文件 2,634 行，单文件最大 415 行（≤1000 ✓）。
两 crate 均只依赖 core/std（协调者挂 `build.ml` 时再接 hb_math/hb_ecs；
`fmt_num`/error 形状与 hb_render、hb_plugins_bob 同构，挂图时可去重）。

| 文件 | 行数 | 内容 |
|---|---|---|
| hb_camera/src/error.rt | 115 | CameraError + identifier/有限/单位区间校验（NaN 大声失败） |
| hb_camera/src/projection.rt | 348 | Perspective（默认 fov π/4、near 0.1、far 1000）、Orthographic default_3d + ScalingMode 六模式 update 语义、Projection 枚举（含 Custom 具名） |
| hb_camera/src/camera.rt | 348 | Camera（bevy 默认值）、Viewport、ClearColorConfig resolve、Exposure 常量（15/12/7/9.7）、PhysicalCameraParameters、at/look placement、相机集不变量 |
| hb_camera/src/controller.rt | 230 | PanOrbitCamera（Z-up 约定、pitch/zoom clamp、yaw wrap）、free_camera_basis |
| hb_camera/src/bob_pipe.rt | 324 | `camera(at, look, fov=deg)` / `ortho=true` 片段 + dropped/notes 诚实清单 |
| hb_camera/src/lib.rt | 38 | 导出 + selftest 汇总（28 项） |
| hb_light/src/error.rt | 115 | LightError，同构校验 |
| hb_light/src/shadow.rt | 270 | ShadowConfig（dir bias 0.02/1.8、point 0.08/0.6/near_z 0.1）、ShadowMapSize（2048/1024）、CascadeShadowConfigBuilder（默认 4 级 10→150 几何间距、overlap 0.2） |
| hb_light/src/lights.rt | 415 | Directional（10000 lux）/Point/Spot（1e6 lumens、range 20、outer π/4）/Ambient（brightness 80，global 标记）/Rect/SunDisk::EARTH + 灯集不变量 |
| hb_light/src/bob_pipe.rt | 395 | `light("sun"\|"point"\|"spot"\|"area", …)`、`world(color=,strength=)` 片段 + dropped/notes |
| hb_light/src/lib.rt | 36 | 导出 + selftest 汇总（20 项） |

## 3. 取/舍清单

取（转写为 Rattle）：上表全部接口语义与 bevy 默认值；投影 update 语义
（aspect 跟随、ortho area 按 ScalingMode 重算）；cascade 几何间距公式；
controller clamp 语义（clamp 本身是 bevy 规格，不是静默修正）。

舍（显式登记，未假装实现）：
- bevy_camera：RenderTarget/纹理句柄、ComputedCameraValues clip 矩阵、
  SubCameraView、primitives/visibility（Frustum/RenderLayers，归
  render/extract 线）、Camera2d（2D 排除）、Hdr/Tonemapping 标记
  （post_process 线）、near_clip_plane 斜裁剪、CustomProjection trait
  对象（改具名 `Projection::Custom(name)`，发射大声失败）。
- bevy_camera_controller：输入/窗口/手势面（平台排除）、momentum/
  smoothing/anchor/dolly-zoom 等扩展（状态数学先行，扩展待登记轮次）。
- bevy_light：atmosphere、volumetric、probe（环境光探针）、cluster
  分配、gizmos、纹理 gobo（Directional/Point/SpotLightTexture）、
  lightmapped 实际求解（仅保留 affects_* 标志位并报 dropped）。
- 通用：反射 derive 一律不抄（禁反射铁律）；f32 Y-up 改 f64 Z-up 米制
  （bob 世界）；Transform 改显式 at/look/direction（hb_math 负责变换，
  宿主解析后喂入）；颜色 sRGB 三元组 [0,1]，alpha 不携带。

偏差（与 bevy 行为不同，已登记）：shadow map 非 2 的幂 bevy 自动修正
+警告，本线大声失败（不静默降级铁律）；projection update 非正尺寸
bevy panic，本线返回错误（同为大声失败）。

## 4. bob 映射与诚实清单

片段文本 only：hb_plugins_bob pipe_writer 仍是唯一整脚本 .pipe 写者，
协调者按 Mount 顺序拼接（parts → lights/camera → render）。
`PipeFragment { text, dropped, notes }`：
- `dropped`：非默认且 bob 无对应参数的字段逐项具名（perspective
  near/far、ortho area/scaling_mode、viewport、order、clear_color、
  exposure、physical 参数、range、shadow_config、cascade、sun_disk、
  affects_* 等），绝不静默丢弃；ortho 恒报 area/scaling_mode。
- `notes`：已校准映射（2026-12-30 bob 1.4 正对像素探针
  复验，docs/LIGHT_CALIBRATION.md）——lumens→bob watts
  （`LUMENS_PER_BOB_WATT=998`，1e6 lm→1002 W）、lux→sun power
  （`LUX_PER_BOB_SUN_POWER=998`，10000 lux→10.02）、ambient
  brightness→world strength（998，80→0.0802）、spot inner→blend
  （近似）、ortho 取景。首版除数 276/820 因探针平板斜打
  cos≈0.28 未计入、直射光偏亮 3.6×，已更正废弃；
  更早猜值 10000/3333/80 约 10× 过暗/过亮。
- bob `camera(aperture=,focus=)` 单位未核实与 f-stop/米等价，
  PhysicalCameraParameters 只校验+报 dropped，不猜映射。
- 集合不变量大声失败：bob `camera()`/`world()` 单数——多个 active
  Write 相机、多个 ambient、重名一律报错；inactive/Skip 相机发射
  显式注释行（可核账，不用 del）。

## 5. 负向探针（selftest 内，编译后跑）

hb_camera 28 项 + hb_light 20 项 = 48 项（本线独立计数，不跨线求和）。
负向覆盖：NaN/∞ 标量、fov 越界、near≥far、ortho scale=0/origin 越界、
viewport 零尺寸/depth 倒置、at=look、双 active 相机、Custom 投影
update/far/发射拒绝、controller 非有限 delta/pole pitch、shadow 非
2 幂/负 bias、cascade 几何非法/overlap 越界、spot inner>outer/
outer>π/2、零方向、负强度、双 ambient、重名灯、不可发射灯/相机。
正向钉：默认值（45°、10000 lux→power=3、1e6 lm→100 W、ambient→
strength=1）、ortho FixedVertical/AutoMin、cascade 10→150 几何比、
orbit 前/侧位、片段文本逐字与确定性（同输入同字节）。

## 6. 未验 / 待协调者

- 未编译（任务指令）：Rattle 语法按仓内已见证习语写（struct/enum/
  match/while/Option/Vec、f64 tan/sin/cos/sqrt/powf、元组字段），
  编译问题靠协调者挂图轮次当场暴露。
- `build.ml` 未碰：两 crate 待挂图（建议 deps 仅 core/std 起步）。
- 单位校准（§4 notes）待 bob 真渲染对拍；校准前片段可生成、
  不可宣称亮度一致。
- 与 hb_render ExtractedCamera/ExtractedLight 的字段对齐（name/at/
  look/fov_deg/ortho、kind/power/size）已按其形状预留，Extract
  接线归 render 线协调。

## 7. 真发射探针 + 修复（2026-12-30，线6）

状态更正：两 crate 已挂 `tools/build.ml` 并由 hb_cli selftest 执行
（§6「未编译」已过期）。本轮编译 `--unproved` + selftest：
hb_camera 30、hb_light 23（独立 probe crate 只依赖两 crate 编译
通过；全仓 hb_cli 构建本轮两次被并发线中间态打断——hb_ecs/
hb_asset 缺 selftest 文件，非本线；改动前全仓 selftest 全绿
camera 29/light 22）。真探针对齐 App/ECS 渲染旅程形状：
box part + mat + world + 本线发射片段 + camera + render(64×64,
spp=16)，bob 1.3.3 `eval --json --strict --scene --visibility
--render`，像素均值 gm identify。片段由 Rattle probe 程序调用
`camera_fragment`/`light_fragment` 真发射，非手写。

| 变体 | 结果 |
|---|---|
| persp fov45 + sun(10000 lux→power=3) | ok, lights=1, bbox [21,21,43,43], mean 0.419 |
| persp fov10 + sun | bbox 满幅 [0,0,64,64], mean 0.711 |
| ortho + sun | bbox [15,15,49,49], mean 0.200 |
| sun 1000 lux→power=0.3 | mean 0.104（≈1/4，单调） |
| point 1e6 lm→100W | mean 0.188 |
| spot outer π/4 angle=90 blend=1 | mean 0.082 |
| spot outer 0.1/inner 0.05 angle=11.46 blend=0.5 | mean 0.005 |
| area(Rect 1×1) 100W | mean 0.261 |
| ambient 80→world strength=1 | mean 0.738 |
| ambient 8→strength=0.1 | mean 0.273 |
| sun+point+spot+area 同场 | ok, lights=4, mean 0.466 |

bob 语义探针（手写 .pipe 核实后落码）：
- `light("sun",dir=)` dir = 光行方向（spec「shines along dir」；
  dir=(0,0,-1) mean 0.359 vs (0,0,1) mean 0.000），与 bevy
  DirectionalLight direction 同向，不翻转。
- `camera(fov=)` = 垂直度数，与 bevy 一致（128×64、fov=45、
  1m box@4m 高 22px = 垂直预测；水平预测 44px）。
- `ortho=true` 自动适配场景 bbox：距离 4/8、box 1m/2m、双 box
  拉开均同取景。bevy area/scale/viewport_origin 无 bob 参数，
  dropped + note（note 已按探针改写）。
- spot `blend=` 省略默认仅微软（地板 mean：blend=0→0.261、
  省略→0.219、0.25→0.196、0.9→0.129）。bevy inner=0 是全渐变
  （blend=1）非硬边——旧码 inner=0 时省略 blend 会静默变硬，
  本轮改恒发射 `blend=(outer-inner)/outer`。
- `camera(aperture=,focus=)` 存在且改变像素（aperture 0 vs 2
  md5 不同），但单位与 f-stop/米等价未核实，physical 参数
  继续 dropped，不猜映射。

本轮修复（只动 hb_camera/hb_light + 本台账）：
- `Camera` 挂 `camera3d: Camera3d` 字段（原 Camera3d 组件游离、
  未校验未记账）；非默认 dropped；validate 串联。
- `msaa_writeback` 非 Auto 原静默丢失 → dropped。
- perspective aspect≠1 → note（aspect 归 render(size=)，拼接方
  须保持一致）；ortho scale/viewport_origin 非默认具名 dropped。
- spot blend 恒发射（上）；range 截断、bob 恒光追阴影 vs bevy
  shadow_maps 开关面 → 每片段 notes（非默认仍 dropped）；
  per-camera AmbientLight → dropped `ambient.per_camera_scope`
  （world 是场景全局，作用域变宽明说）。
- 校准常量 LUMENS_PER_BOB_WATT/LUX_PER_BOB_SUN_POWER/
  AMBIENT_BRIGHTNESS_PER_WORLD_STRENGTH 从 lib 导出。

blocked / 残余（不冒充已驱动）：
- 片段尚无生产消费者：全仓 grep `camera_fragment`/
  `light_fragment` 除本线 selftest 外零调用，pipe_writer 拼接
  归协调者/App-ECS 线；本线证据是片段真发射 + 真 bob 渲染，
  不是 ECS 实体已自动驱动。
- 单位校准已实测（2026-12-30，docs/LIGHT_CALIBRATION.md）：
  中调量级一致；残差为 bob tonemap/自动曝光高光压缩强于
  TonyMcMapface、range 无 bob 参数、ambient 与背景共用
  world()。
- bob 无面：near/far、viewport、order、clear_color（world 归
  ambient 片段、冲突未解）、exposure（render(exposure=) 归
  render 线）、physical aperture/focus 单位、shadow/cascade/
  range/sun_disk/lightmapped、Custom 投影（大声失败）。
- 全仓 hb_cli 复跑待并发线中间态恢复后由协调者确认。
