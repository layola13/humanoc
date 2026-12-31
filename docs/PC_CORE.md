# PC_CORE — PlayCanvas core 底层台账（线1）

2026-12-31，playcanvas 分支。对象：playcanvas/engine
`src/core/math/*` + `src/core/shape/*` + `src/core/*.js`
纯逻辑面（本地只读参考 `~/workspace/refs/playcanvas`，
MIT，PlayCanvas contributors；只学算法/接口组织，
Rattle 重实现，不抄资产）。深化轮（线1）逐模块补齐
mat3/packing/kernel/event/tags/collections/path/uri/
string/constants/shape。
落地：`crates/hb_pc_core/src/*.rt`（7329 行，单文件
≤753 行，selftest 按域拆三文件）。
bob traced 仍是唯一验收真相；本 crate 是纯数学/类型层，
不产帧，fast 帧不进 preview/台账的规矩不受影响。

## 语义口径（与 PlayCanvas 对齐的决定）

- **f64 全程**（JS number）；角度在 API 面是**度**
  （Quat/Mat4/Vec2.rotate），欧拉 XYZ 上游闭式公式；
  Mat4 **列主序** data[16]、平移在 [12..15]、右手 Y-up、
  forward = -Z、投影 GL clip depth [-1,1]、fov 度。
- **值语义**替代上游原地修改：`v.add2(a,b)` 上游 ==
  `a.add(b)` 这里；Copy 类型无别名问题。
- 上游静默约定保留并登记：零向量 normalize 返回零
  （lookAt 等上游回退建在其上）、Quat.invert =
  conjugate().normalize()（ZERO 的 invert 是 ZERO）、
  getScale 丢符号、getAxisAngle 任一轴分量为负时轴与角
  同翻号、Curve 空求值 0 / 区间外钳端值 / closest 并列
  取后键、Color 不跟踪色彩空间（gamma=linear→sRGB、
  linear=sRGB→linear，精确 sRGB 分段传递）。
- **loud 化差异**（不静默降级铁律优先，逐项登记）：
  奇异矩阵 `try_invert -> None`（上游除零出 Inf/NaN）、
  非法 hex `from_string -> None`（上游 parseInt 静默黑）、
  未知 curve code `from_code -> None`（上游落 spline 分支）、
  `power_of_two(>31) = 0`（上游 JS 移位模 32 回绕）、
  round_up 非正 multiple 返回 NaN；另有 try_normalize /
  try_invert / guid_is_valid 等 loud 伴随面。
- **确定性差异**：Math.random 面（math.random、
  random.circlePoint、guid.create）改为种子 xorshift64*
  `Rng` 驱动同分布，同种子同序列；deterministic 采样
  （radicalInverse、Vogel 圆、Fibonacci 球）上游精确。
- Mat4 上游存 Float32Array，这里 f64；GPU/bob 边界处 cast。
  Curve.quantize 上游 Float32Array，这里 Vec<f64>。
  hash_code 上游按 UTF-16 code unit，这里按 Unicode 标量
  （ASCII/BMP 无代理对时一致，星平面字符不同）。

## 已抄（核心面）

| 上游 | 落地 | 面 |
|---|---|---|
| math.js | scalar.rt | clamp/clamp01、lerp（alpha 钳）/lerp_unclamped、lerp_angle、smoothstep/smootherstep、between、round_up、is/next/nearest/power_of_two、int↔bytes24/32、DEG_TO_RAD/RAD_TO_DEG |
| vec2/3/4.js | vec.rt | add/sub/mul/div（分量）、*_scalar、add_scaled、dot、cross（Vec2 标量）、length(_sq)、distance(_sq)、normalize/try_normalize、lerp、min/max、floor/ceil/round、equals(_approx)、Vec3.project、Vec2.angle/angle_to/angle_rad/rotate、常量 ZERO/HALF/ONE/UP/DOWN/LEFT/RIGHT/FORWARD/BACK、to/from_array、to_string（"[x, y, …]"） |
| quat.js | quat.rt | mul/mul_scalar、conjugate、dot、length(_sq)、normalize、invert/try_invert、from_axis_angle（度）、from/get_euler_angles（XYZ 度、万向节分支）、get_axis_angle、from_directions（含反向分支）、from_mat4_data（剥缩放、负行列式翻 X、零列→identity）、transform_vector、lerp（nlerp 最短路）、slerp（含 sinHalf<0.001 中点回退）、to_string |
| mat4.js | mat4.rt | add、mul、mul_affine、transpose、determinant、try_invert、from_translation/scale/axis_angle/euler/trs、get_translation/x/y/z/scale/euler、to_quat、transform_point/vector/vec4、frustum/perspective（fov 度、横/竖）/perspective_half_size/ortho、look_at（相机→世界，非 view）、reflection、viewport、is_identity/equals(_approx)、to_string |
| mat3.js | mat3.rt | 列主序 data[9]、IDENTITY/ZERO、from_data/from_mat4（左上 3x3）/from_quat、get_x/y/z、transpose、transform_vector、invert_mat4（上游静默：奇异→identity）+ try_invert_mat4/try_invert（loud）、determinant/mul/equals_approx（额外）、to_string；法线矩阵 = invert_mat4(m).transpose() |
| bit-packing.js/float-packing.js | packing.rt | bit_set/get/all/any（u32，value 不掩码的溢出怪癖保留；shift≥32 loud 守卫不回绕）、float_to_half（上游舍入算法，f32 位面）、float_to_rgba8；half_to_float/rgba8_to_float 精确逆（额外） |
| kernel.js | sampling.rt | kernel_concentric（中心+同心环平铺 [x,y,…]，rings=0 只中心、points=0 每环 1 点的上游行为保留）+ Vec2 形 |
| color.js | color.rt | 常量 9 色、lerp、mul_scalar、linear/gamma（sRGB 精确分段）、from_string（#RGB/#RGBA/#RRGGBB/#RRGGBBAA，loud）、to_hex/to_string(alpha,as_array)（HDR/as_array 出 "r, g, b, a" 三位小数形）、to/from_array、equals(_approx) |
| curve.js/curve-set.js/curve-evaluator.js/constants.js | curve.rt | CurveType 码 0/1/4/5、from_data（平铺键对、尾奇元丢弃）、add（保序插入）、get/remove（按索引）/clear/sort/closest、value（linear/smoothstep/spline cardinal 张力/step）、quantize/quantize_clamped、Clone=clone；CurveSet from_data/add_curve（继承 set kind）/remove_curve/clear_keys/clear/get/kind/set_type、value/quantize(_clamped)（quantize 为 Vec<Vec> 非上游平铺交织 Float32Array，登记；空 set set_type 不记忆，登记） |
| random.js | random.rt | Rng（种子、next_f64 [0,1)、range、circle_point、sphere_point）、radical_inverse、circle/sphere_point_deterministic、hammersley_point（额外） |
| hash.js/guid.js | types.rt | hash_code、hash32_fnv1a、guid_create（种子、v4 形）、guid_is_valid |
| event-handler.js/event-handle.js | event.rt | EventHandler on/once（scoped 形）、off_all/off_name/off_callback(name,cb,Option scope)/off_by_handle、fire 返回派发表（注册序快照：派发中新增不进本表、移除仍在本表、once 先消费防嵌套重入）、has_event/listener_count；闭包不存，callback/scope 为调用方 u64 id（0=无效/自身），空名或 cb=0 loud 拒绝（上游仅 debug 警告） |
| indexed-list/object-pool/sorted-loop-array/numeric-ids/string-ids/array-utils/set-utils/map-utils/sort/ref-counted-*.js | collections.rt | IndexedList<T>（重复 key loud false，上游 throw；remove 移位）、ObjectPool 槽位分配（倍增、free_all 复用、0 尺寸长到 1 修正上游 0*2 不长）、SortedLoopArray (key,item)（等键后插、loop_index 随 insert/remove/sort 跟随）、NumericIds/StringIds、array_equals/set_equals/map_merge（后覆前、首见序）/sort_priority（稳定）、RefCount（负数保留上游）、RefCountedCache（dec 到 0 返 destroy 信号）、RefCountedKeyCache（set 起始 1、get 自增、release 三态、重复 set loud false 不覆盖） |
| path.js/uri.js | path_uri.rt | path_join（'/' 开头节丢弃前文怪癖）/normalize（'..' token 算法含 "/a/.."→""、多余 '..' 保留）/split/basename/directory/extension（剥 '?' 不剥 '#'）/is_relative/extract；Uri parse（RFC2396 切分）/to_string/get_query（整串先解码、'=' 截断、畸形 % loud None）/set_query（encodeURIComponent）/create_uri（冲突 loud None）+ percent_encode/decode |
| string.js | text.rt | string_format（{i} 仅首替换）、get_code_point（UTF-16 索引语义，代理对内索引返低代理）/get_code_points/get_symbols（旗帜对/肤色/变体/变音/ZWJ 不拆）、from_code_points（非法标量 loud None）、ASCII 常量 |
| constants.js/math/constants.js | constants.rt | TRACEID_* 26 个字符串逐字 + ALL_TRACE_IDS 枚举、CURVE_* 码 0/1/4/5 |
| shape/{ray,plane,bounding-sphere,bounding-box,oriented-box,frustum,tri}.js | shape.rt | Ray/Plane（线段/射线求交、平行不交）/BoundingSphere（严格 contains、内含出射点、非单位方向 overshoot 怪癖保留）/BoundingBox（union、inclusive contains、closest、slab 求交+fast SAT、transformed Aabb、compute 顶点、expand、sphere 距离）/OrientedBox（try_new 奇异 loud）/Frustum（Gribb-Hartmann、平面序 R L B T F N、contains_point 严格/contains_sphere 0-1-2/contains_aabb、add 角点外推）/Tri（Möller–Trumbore 双面）；求交点 Option<Vec3> |
| read-stream.js | stream.rt | ReadStream LE 游标 read_u8/char/chars/u16/u32/u64（精确 u64，上游 JS number 丢精度）/u32be/array/line（'\r' 保留）/align（非 2 幂 loud）/skip/reset/remaining；越界 None 且 offset 不变（上游 throw）；i8/i16/i32/f32/f64 为额外同约定 |
| tracing.js/debug.js | diagnostics.rt | Tracing 通道集（实例态非全局 static）set/get/trace_header（20 宽填充）；DebugLog once 注册表跨 deprecated/removed/log/warn/error 共享（上游单 _loggedMessages），返 Some(格式化) 决策不做 console IO，assert/assert_destroyed 形态 |
| tags.js/tags-cache.js | tags.rt | Tags 有序去重集 add/remove/clear（返 changed，add/remove 逐 tag 事件+change，空 clear 静默）、has_query（OR 组/AND 组）/has_any/has_all、list/size、事件订阅委托内嵌 EventHandler、drain_events 队列（顺序/payload 同上游同步 fire，派发推迟到 drain 点，登记）；TagsCache u64 item 索引 add/remove/add_item/remove_item/find（AND 组最小表优先、去重、缺 tag 组跳过；item tags 为快照，登记） |

## 未抄（登记，不冒充）

- `math/blue-noise.js`：内嵌 32x32 纹理资产 base64，
  资产不抄，blocked 于资产口径决定；不以种子伪造替代。
- `core/platform.js`、`wasm-module.js`、`zip-archive.js`、
  `block-allocator.js`（GPU 缓冲块分配+defrag，
  graphics 面）、`preprocessor.js`（shader 预处理）、
  `core.js`（version/revision 构建注入、extend 深拷贝
  JS 对象）、`time.js`（performance.now/Date.now 平台
  时钟）、`secure-context-warning.js`：平台/构建/IO 面，
  本 crate 纯逻辑不抄，登记残余（需要时归 platform 线）。
- CurveEvaluator 段缓存：不抄状态缓存，value() 纯函数
  同结果（改键无失效问题），登记为简化非缺口。

## blocked / 待接线

- **构建接线已落**（cff89fa，协调者）：hb_pc_core 已进
  构建图与 hb_cli selftest；本线深化仍以独立探针
  （预编译 std）逐小节验证，不改他线文件。
- 与 hb_math（f32 bevy 面）的互转桥未做：pc 线内部用
  f64 pc 类型，跨 bevy/ECS 面时再定 cast 桥，登记残余。

## 验证

独立探针（/tmp，不进仓）：rattle `--unproved` + 预编译
std（build/rattle-std .rti 根）编译 hb_pc_core + 探针
main 调用 `selftest::run_all()`，**115 项检查全过**
（exit 115 = 检查数；深化前基线 42；selftest 按 1000 行
规则拆 selftest/selftest_systems/selftest_shape）。
探针含负向项：奇异/零缩放矩阵
invert 为 None、非法 hex 四形拒绝、未知 curve code、
零向量 try_normalize/try_invert 拒绝、NaN clamp 不掩盖、
guid 非法形拒绝。已知点锚：yaw90 FORWARD→LEFT、
perspective near/far NDC z = -1/+1、sRGB 0.5→0.21404114、
spline 张力 0.5 锚点 0.625、radicalInverse 1/2/3 =
0.5/0.25/0.75、hash_code("abc")=96354、
fnv1a("a")=3826002220。
