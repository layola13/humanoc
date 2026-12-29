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
- `notes`：已发射但尺度未校准的映射——lumens→bob watts
  （`LUMENS_PER_BOB_WATT=10000`，1e6 lm→100 W）、lux→sun power
  （10000 lux→power=3，bob 规格默认值）、ambient brightness→world
  strength（80→1.0）、spot inner→blend、ortho 取景。均为具名常量，
  待 bob 真渲染对拍后校准；在此之前不得宣称已校准。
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
