# PC_CORE — PlayCanvas core 底层台账（线1）

2026-12-31，playcanvas 分支。对象：playcanvas/engine
`src/core/math/*` + `src/core/{hash,guid}.js`（本地只读参考
`~/workspace/refs/playcanvas`，MIT，PlayCanvas contributors；
只学算法/接口组织，Rattle 重实现，不抄资产）。
落地：`crates/hb_pc_core/src/{lib,scalar,vec,quat,mat4,color,
curve,random,types,selftest}.rt`（2557 行，单文件 ≤446 行）。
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
| vec2/3/4.js | vec.rt | add/sub/mul/div（分量）、*_scalar、add_scaled、dot、cross（Vec2 标量）、length(_sq)、distance(_sq)、normalize/try_normalize、lerp、min/max、floor/ceil/round、equals(_approx)、Vec3.project、Vec2.angle/angle_to/rotate、常量 ZERO/HALF/ONE/UP/DOWN/LEFT/RIGHT/FORWARD/BACK、to/from_array |
| quat.js | quat.rt | mul/mul_scalar、conjugate、dot、length(_sq)、normalize、invert/try_invert、from_axis_angle（度）、from/get_euler_angles（XYZ 度、万向节分支）、get_axis_angle、from_directions（含反向分支）、from_mat4_data（剥缩放、负行列式翻 X、零列→identity）、transform_vector、lerp（nlerp 最短路）、slerp（含 sinHalf<0.001 中点回退） |
| mat4.js | mat4.rt | add、mul、mul_affine、transpose、determinant、try_invert、from_translation/scale/axis_angle/euler/trs、get_translation/x/y/z/scale/euler、to_quat、transform_point/vector/vec4、frustum/perspective（fov 度、横/竖）/ortho、look_at（相机→世界，非 view）、reflection、viewport、is_identity/equals(_approx) |
| color.js | color.rt | 常量 9 色、lerp、mul_scalar、linear/gamma（sRGB 精确分段）、from_string（#RGB/#RGBA/#RRGGBB/#RRGGBBAA，loud）、to_hex（HDR 出 "r, g, b, a" 三位小数形）、to/from_array、equals(_approx) |
| curve.js/curve-set.js/curve-evaluator.js/constants.js | curve.rt | CurveType 码 0/1/4/5、add（保序插入）、remove（按索引）、clear、sort、closest、value（linear/smoothstep/spline cardinal 张力/ step）、quantize/quantize_clamped、CurveSet value/quantize(_clamped) |
| random.js | random.rt | Rng（种子、next_f64 [0,1)、range、circle_point、sphere_point）、radical_inverse、circle/sphere_point_deterministic、hammersley_point（额外） |
| hash.js/guid.js | types.rt | hash_code、hash32_fnv1a、guid_create（种子、v4 形）、guid_is_valid |

## 未抄（登记，不冒充）

- `math/mat3.js`：法线矩阵面，等 renderer/graphics 线
  需要时补（Mat4 逆转置可代偿，未做不冒充）。
- `math/bit-packing.js`、`float-packing.js`、`kernel.js`、
  `blue-noise.js`：打包/卷积核/蓝噪声纹理生成，归
  graphics/renderer 线面；本线只给了 hammersley 采样点。
- `core/event-handler.js`、`tags.js`、`indexed-list.js`、
  `object-pool.js`、`path.js`、`uri.js`、`string.js`、
  `constants.js`（寻址/混合等场景常量）、`platform.js`
  等 framework/platform 面：归 framework/scene 线，
  本线只做 math/types 核心。
- toString 的 Vec/Quat/Mat4 文本形：未抄（调试面，
  需要时按上游格式补）；Color.to_hex 已抄。
- CurveEvaluator 段缓存：不抄状态缓存，value() 纯函数
  同结果（改键无失效问题），登记为简化非缺口。

## blocked / 待接线

- **构建接线未落**：本线路径范围只含 `crates/hb_pc_core`
  与本文档，`tools/build.ml` 的 hb_crates 表与
  `crates/hb_cli` selftest 注册不在本线路径内，需协调者
  或后续小节把 `hb_pc_core` 加入构建图并在 hb_cli
  selftest 中调用 `hb_pc_core::selftest::run_all()`。
  在此之前以独立探针编译验证（见下），不冒充已进
  hb_cli。
- 与 hb_math（f32 bevy 面）的互转桥未做：pc 线内部用
  f64 pc 类型，跨 bevy/ECS 面时再定 cast 桥，登记残余。

## 验证

独立探针（/tmp，不进仓）：rattle `--unproved` + 预编译
std（build/rattle-std .rti 根）编译 hb_pc_core + 探针
main 调用 `selftest::run_all()`，**42 项检查全过**
（exit 42 = 检查数）。探针含负向项：奇异/零缩放矩阵
invert 为 None、非法 hex 四形拒绝、未知 curve code、
零向量 try_normalize/try_invert 拒绝、NaN clamp 不掩盖、
guid 非法形拒绝。已知点锚：yaw90 FORWARD→LEFT、
perspective near/far NDC z = -1/+1、sRGB 0.5→0.21404114、
spline 张力 0.5 锚点 0.625、radicalInverse 1/2/3 =
0.5/0.25/0.75、hash_code("abc")=96354、
fnv1a("a")=3826002220。
