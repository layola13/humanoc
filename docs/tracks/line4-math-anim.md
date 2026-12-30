# 线4 台账：数学 / Transform / Curve / Animation

阶段：P0 取/舍 + P1 转写 + P2 扫描不同（2026-12-29，见 §4）。
未编译、未运行参考代码（按任务令），
「抄完」≠「一致」≠「能跑」：P3 编译自测未做。

许可：bevy_math / bevy_transform / bevy_curve / bevy_animation 为
MIT OR Apache-2.0；本线转写语义并保留此归属声明。bob 为 submodule 只读对表。

## 0. bob 对表（bob 有的不重抄）

| bob 已有（只读盘点） | 位置 | 本线处置 |
|---|---|---|
| V3 f64 几何向量、Mat 3x4、Rng/hash、排序 | bob/src/math.rt (760行) | 不抄；hb_math 只做 ECS 侧 f32 Vec3 组件型 |
| Quat (w+v, 度)、Bone/Rig、蒙皮 settle/reach | bob/src/rig.rt (764行) | 不抄；hb_math Quat 为 f32 xyzw/弧度（bevy 形），与 bob 转换归线8 Mount |
| shape() easing 名、Path 样条、MOVES 步态周期、Spring 骨骼弹簧、stand/moved | bob/src/anim.rt (359行) | 不抄；hb_anim easing 为类型化枚举供过渡/权重，弹簧为标量版 |
| SDF blend (CSG) | bob/src/blend.rt (262行) | 与动画混合无关，不抄 |
| clips() 骨骼动画、glTF 导出 | bob 导出侧 | 不抄（COPYPLAN 线4 舍）；骨骼动画走 bob，标量通道走 hb_anim |
| Real (MaybeNan f64) | bob/src/real.rt | 不抄；hb_* 用 f32（PLAN 组件面 f32），证明债 P3 登记 |

缺口（bob 无、ECS 侧需要）= 本线全部产出：Transform 层级传播、
human-curves/1 标量轨道、动画层混合、FixedUpdate 动力学工具
（时钟本体归线2 hb_app，见 #24 裁决）。

## 1. 取/舍清单（源 → 目标）

源总量（只读 wc）：bevy_math 7,382 行 / bevy_transform 2,738 行 /
bevy_curve 8,841 行 / bevy_animation 6,059 行，合计 25,020 行。
分母 = 下表映射条目 24 条（不是源行数；行数只作盘点）。

| # | 源 | 处置 | 目标 |
|---|---|---|---|
| 1 | bevy_math Vec3 (glam 转发) | 取（缩减至 Transform/曲线所需；angle_between/rotate_towards §7） | hb_math/vec3.rt |
| 2 | bevy_math Quat (glam 转发) | 取（axis-angle/euler XYZ/mul/slerp/nlerp/from_rotation_arc/basis→quat §6、angle_between/rotate_towards §7） | hb_math/quat.rt |
| 3 | bevy_math Mat3/Mat4/Affine3A | 舍（bob Mat 已有几何侧；ECS 侧 TRS 分解形） | — 残余见 §3 |
| 4 | bevy_math Dir2/3/4、Rotation2d、compass、rects、aspect_ratio | 舍（渲染/UI 向，人体域不用） | — |
| 5 | bevy_math common_traits VectorSpace/StableInterpolate | 舍（泛型 trait 面；标量/Vec3/Quat 具体实现替代，禁反射同理不做动态分发） | — |
| 6 | bevy_math sampling、float_ord、ops | 舍（bob hash/Rng 已有；ops 为 glam 转发） | — |
| 7 | bevy_transform Transform (TRS/rotate/axes/mul_transform/point/vector/look_at/look_to/align，§6) | 取 | hb_math/transform.rt |
| 8 | bevy_transform GlobalTransform + reparented_to | 取（分解 TRS 形，非 Affine3A，差异登记 §3） | hb_math/transform.rt |
| 9 | bevy_transform systems.rs propagate + change detection | 取语义（父先子后、dirty 子树）；舍 bitset 优化实现 | hb_math/transform.rt propagate/mark_dirty_subtree |
| 10 | bevy_transform commands/helper/traits/plugins | 舍（ECS 命令归线1、插件归线2；本线只交纯函数体） | — |
| 11 | bevy_curve Interval | 取语义并入 Track 时间域校验（负时/非有限大声失败） | hb_anim/curve.rt |
| 12 | bevy_curve cores UnevenCore/EvenCore | 取 Uneven（不等距键二分）；舍 Even（等距为其特例） | hb_anim/curve.rt sample |
| 13 | bevy_curve adaptors (repeat/pingpong/reverse/chain/zip/map…) | 取 Repeat/PingPong/Once 时间映射；舍组合子泛型面（层混合替代 chain/zip 用途） | hb_anim/curve.rt map_time |
| 14 | bevy_curve cubic_splines (Hermite/Bezier/Catmull-Rom…) | 取 Cubic Hermite（glTF CUBICSPLINE 形）；舍其余样条族（bob Path 样条已有） | hb_anim/curve.rt Interp::Cubic |
| 15 | bevy_curve easing EaseFunction 全集 | 取（标量形，含 Steps/Back/Elastic/Bounce） | hb_anim/easing.rt |
| 16 | bevy_curve derivatives、iterable/sample_curves | 舍（导数/采样迭代器无消费方；bake_track 覆盖采样需求） | hb_anim/human_curves.rt bake_track |
| 17 | bevy_animation blendable (BlendInput weight+additive) | 取语义 → PLAN 层模式 override/add/max + blend_weighted | hb_anim/layers.rt |
| 18 | bevy_animation AnimationClip/Player/ActiveAnimation/RepeatAnimation | 取 Repeat 语义；舍 Player 状态机（调度与播放时钟归线2 hb_app 唯一权威时钟） | hb_anim/curve.rt Repeat |
| 19 | bevy_animation graph BlendGraph（节点图混合） | 舍（PLAN 定层栈序，非图；图编辑归编辑器线后置） | — 残余见 §3 |
| 20 | bevy_animation transition AnimationTransitions | 取（标量 crossfade 权重） | hb_anim/layers.rt Transition |
| 21 | bevy_animation morph WeightsCurve | 取语义（标量权重通道即 morph 通道） | hb_anim/curve.rt Track |
| 22 | bevy_animation gltf_curves、animation_event | 舍（glTF 导入 bob 已有；事件归线1 Message） | — |
| 23 | PLAN 5.4 human-curves/1 格式 | 取（校验+确定性 JSON 发射+bake；解析归线3 loader） | hb_anim/human_curves.rt |
| 24 | bevy_time Fixed 语义（经 COPYPLAN 线2 引用） | 任务C 时钟归属裁决：时钟本体与调度全归线2 hb_app/clock.rt（整数微秒、唯一累加器、换算单点）；本线原整数 ns FixedClock 累加器已删除，只消费 hb_app 传入的步数/步时（StepContext 纯值）+ 保留 SplitMix64 RNG/阻尼/弹簧动力学工具 | hb_anim/fixed.rt（消费侧） |

## 2. 产出与计数

| 文件 | 行数 |
|---|---|
| crates/hb_math/src/lib.rt（含 selftest） | 767 |
| crates/hb_math/src/vec3.rt | 212 |
| crates/hb_math/src/quat.rt | 388 |
| crates/hb_math/src/scalar.rt | 320 |
| crates/hb_math/src/transform.rt | 686 |
| crates/hb_anim/src/lib.rt（含 selftest） | 389 |
| crates/hb_anim/src/curve.rt | 237 |
| crates/hb_anim/src/easing.rt | 275 |
| crates/hb_anim/src/layers.rt | 334 |
| crates/hb_anim/src/human_curves.rt | 213 |
| crates/hb_anim/src/fixed.rt | 145 |
| 合计 | 3,966 |

scalar.rt 为 canonical 合并件（四插件本地 scalar 副本合并，eye 为超集：
Real f64/MaybeNan、trig/exp、sat/clamp/lerp/smooth/bell/hypot2、LCG、
Invalid、V3），非 bevy 转写，P2 一并扫描（见 §4）。

台账（分母 24 条映射条目）：取 15 条（#1,2,7,8,9,11,12,13,14,15,17,20,
21,23,24，其中 #11/#21 为语义并入）、部分取 1 条（#18 Repeat 取/Player 舍）、
舍 8 条（#3,4,5,6,10,16,19,22）。blocked 见 §3/§4，
真差异/回退见 §4/§5/§6/§7。单文件最大 767 行 ≤1000（AGENTS.md 现行上限）。
全 Rattle、无 Python、无反射（通道/层以名字符串
+ 注册表解析，无类型内省、无动态分发）。

自测（协调者编译环执行）：hb_math::selftest 32 检查（13 + P2 新增 3
+ P2 第二轮新增 4 + §6 新增 6 + §7 新增 6）、hb_anim::selftest 20 检查（13 + P2 新增 4
+ P2 第二轮新增 3），含负向探针：零缩放、
非单位轴、非均匀缩放逆、层级环、父越界、重复键时、未知 blend、坏 schema、
零 dt/负步时（StepContext）、mask 泄漏、未烘焙轨道发射、repeat 层发射。

关键语义钉死：
- Transform 复合右至左（parent * child），forward=-Z，弧度（bob 度在
  线8 边界转换）；propagate 按深度升序+下标稳定序，整表先校验后传播，
  坏层级整批失败不半传播。
- 层序 = 声明序（idle→expr→viseme→gaze），通道输出首见序，无哈希迭代；
  override=lerp、add=累加、max=max(cur, v*w)；mask 按通道名前缀排除。
- human-curves/1 只发 [t,v] 线性对；stepped/cubic 须 bake_track 显式烘焙；
  weight≠1 才发 weight 键；未知 blend/schema 大声失败。
- FixedUpdate：本线无时钟、无累加器（任务C 裁决）；步数/步时/dt/alpha
  全由 hb_app FixedStepBatch 传入（整数微秒、步时=index*timestep
  精确、超 cap 丢弃在 hb_app 记账、alpha 仅供渲染插值），本线以
  StepContext 纯值消费并积分；SplitMix64 同种子同流。

## 3. 残余 / blocked / 待裁决

1. GlobalTransform 分解 TRS 丢剪切（非均匀父缩放+旋转子）：bevy 用
   Affine3A。人体部件均匀缩放下无损；若线6/7 需要剪切，P2 升级 Affine
   形（接口 mul_transform/transform_point 不变）。
2. BlendGraph 节点图未抄（PLAN 层栈定案）；编辑器若要图混合另开线。
3. human-curves/1 解析器未写：归线3 asset loader（未知键拒绝单点化）；
   本线交 check_schema + blend_mode_from_name 供其调用。
4. f32 运算证明债：Rattle 浮点 NaN 证明目标未处理，P3 --unproved 先行
   并登记（与 bob Real 方案不同，本线不抄 Real）。
5. 接口待对齐：hb_ecs Entity 与 TransformNode 下标的映射（线1）、
   通道名注册表校验（线2/3）——本线以纯函数/下标/字符串解耦，
   冲突上报主线裁决。（时钟接口已由任务C 裁决落地：hb_app
   FixedStepBatch → StepContext，无第二累加器；插件胶水层把
   app.fixed_batch+fixed_step_ordinal 组装成 StepContext，归线6-8
   接线时做，本线不持有时钟状态。）
6. ~~easing 名表只覆盖常用子集~~ P2 已补全：非参数形 37 名全覆盖，
   参数形 Steps(n,JumpAt)/Elastic(omega) 无名-only 拼写（见 §4）。

## 4. P2 扫描不同（2026-12-29，对照 bevy_math/transform/curve/animation）

口径：真差异修 / 重分类 / blocked / 回退分开报，不跨线求和。未编译
（任务令），自测只增不删，P3 执行。hb_anim 时钟已删改 StepContext
（任务 C 裁决）复核无误：fixed.rt 无累加器、无第二时间基。

### 回退先修（1 项）

- hb_math 自测原以非均匀缩放 (2,0.5,1.5)+旋转验逆变换往返，该
  期望数学上不成立（见真差异 1）；自测改均匀缩放 + 非均匀负向探针。

### 真差异修（10 项）

1. **非均匀缩放逆变换静默算错**：`try_inverse` 的 TRS 公式对
   R*S（S 非均匀）不成立（逆需剪切，bevy 用 Affine3A），
   `reparented_to` 同病。现大声 `NonUniformScale` 拒绝；Affine 形
   仍为 §3.1 残余。`mul_transform` 公式与 bevy 一致（已核对），不改。
2. **easing 公式多处非 bevy**：SmoothStepIn/Out 原为二次 in/out，
   现为 bevy smoothstep 半形；Exponential 原 Penner 形+端点特判，
   现 bevy 重缩放式；BackInOut c2 原 c1*1.525，现 bevy c1+1.525；
   ElasticIn/Out/InOut 去端点特判（bevy 原式端点非精确 0/1）。
3. **easing 变体缺失**：补 SmootherStepIn/Out、StepsNone/StepsBoth
   （JumpAt 四形齐）、Elastic(omega)。Steps 改 bevy JumpAt::eval
   公式（n=0 不再回退线性）。ease_from_name 补全 37 个非参数名。
   Ease 现 42 形（bevy EaseFunction 39 变体，Steps 一变体四 JumpAt
   在本线展开为四形）。
4. **层 repeat 按轨道映射**：短轨道在长层内自行循环。现按层
   （clip）时长统一映射一次（bevy clip duration = max 曲线终点），
   短轨道保持终值。
5. **blend_weighted 误标 bevy**：bevy f32 Blendable 不归一化，为
   顺序 interpolate/add。新增 `blend_sequential` 为 bevy 形；
   blend_weighted 更正为 PLAN 工具口径。
6. **human-curves 发射静默有损**：stepped/cubic 轨道原按线性对
   发射，repeat/phase/mask 原被丢弃。现分别大声 UnbakedTrack /
   UnrepresentableLayer。bake_track 原从 0 烘焙发明保持段，现保留
   首键时间。
7. **Transition 过冲权重**：Back/Elastic easing 原可给出负/>1 权重
   （Layer::validate 会拒）。现钳制 [0,1]。
8. **NaN 静默钳制**：`ease(NaN)` 原经 f32::max 变 0、`map_time`
   Once 原变 duration；现 NaN 传播。
9. **scalar Real min/max NaN**：self 为 NaN 时原返回 NaN，现 f64
   语义忽略 NaN 操作数。scalar 其余（sat/smooth/bell/LCG/V3 零范数
   +Z 约定）复核与注释一致，补自测钉死。
10. **Euler XYZ 钉死**：qx*qy*qz 顺序经自测 pin（+X→+Y），与 glam
    intrinsic XYZ 一致，注释无误。

### 重分类（4 项）

- `Repeat` 为动画播放器形（t=duration 回 0、PingPong 周期），非
  bevy_curve RepeatCurve（整倍数取终值）/PingPongCurve（单次镜像）；
  curve.rt 注释已更正。
- `Transition` 为标量 crossfade 工具，非 bevy AnimationTransitions
  （线性衰减+贪心重归一）；layers.rt 注释已更正。#20 映射条目
  降为「概念借用」，不计转写一致。
- bevy_animation 新增源文件 animation_curves.rs/util.rs、
  bevy_math affine3.rs/isometry.rs、bevy_transform bitset_storage.rs
  未在 P1 分母内：animation_curves 的 Stepped/Linear/Cubic 语义已在
  curve.rt（#21 并入），util 的 step 归 bool 混合（舍），affine3/
  isometry 随 §3.1 剪切残余，bitset 为 §1#9 已舍优化。分母仍 24 条，
  此为盘点更正非新增取舍。
- `blend_weighted`、Max 层模式、mask 前缀为 PLAN 形，非 bevy
  Blendable/AnimationMask 转写（注释已标注）。

### blocked / 残余（新增登记，§3 原有不变）

- Affine3A 剪切形（§3.1）：非均匀缩放逆/reparent 现大声拒绝，
  升级 Affine 前不可用，不假修。
- RepeatAnimation::Count(n) 未转写（Repeat 只有 Once/Loop/PingPong）；
  播放状态机归线 2 时一并定。
- bevy_curve adaptors 组合子（chain/zip/reverse/map 等）、derivatives、
  EvenCore 仍舍（#13/#16），无消费方。
- Quat::nlerp 退化回退 self、Vec3::try_normalize 大值溢出为 None、
  spring/damp NaN 传播：纯函数口径登记，调用方校验（StepContext
  已校验步值）。

## 5. P2 第二轮（2026-12-29，深扫未覆盖区与 blocked）

口径同 §4，独立计数，不跨线求和。未编译（任务令，协调者统一
串行编译测试）；自测只增不删。本轮中途用户改打法（AGENTS.md
169a69a：停扫描、直接写编测），故停开新扫描项，在途修复收尾
保完整后即记账报告；未及深扫区见 blocked 末项，不假称扫完。

扫描面：transform/global_transform 全 API、systems propagate/
helper 错误形、animation_curves/gltf_curves（Stepped/Cubic）、
blendable 全类型、morph WeightsCurve、util step、curve cores
Uneven/Even、interval、adaptors 全表、easing 余项（bounce/
elastic(omega)/steps）、bevy_math lib 导出面（direction/compass/
rects/rotation2d/isometry/affine3/sampling/float_ord/ops）、
scalar canonical 消费方（eye sat/smooth/hypot2/norm 调用点）。
复核无误（不计数）：Cubic Hermite 与 bevy cubic_spline_
interpolation 代数等价；Stepped 精确键时取新值与 UnevenCore
Exact 一致；Bounce Penner 形与 bevy 有理式等价（121/16=7.5625
等）；Elastic(omega) 公式一致、负 omega 可用；hypot2 为欧氏长
（eye 消费方 sqrt(hypot2)=sqrt(distance) 注释钉死，非平方）；
human-curves JSON 数值/转义/重复键面无新差异；层时长取末键时
与 bevy clip duration 一致（首键迟到段保持）。

### 真差异修（12 项）

1. **Quat NaN 轴/NaN 本体被接受**：`try_from_axis_angle`、
   `try_inverse` 的长度比较对 NaN 为假，静默产 NaN quat。
   现先查 is_finite。
2. **try_normalize 大/小值误拒**：Vec3/Quat 长度溢出 inf 或
   下溢 0 时回 None（§4 登记项，本轮修）：先按最大分量缩放。
3. **clamp/sat 静默吞 NaN**：`clamp_f32`、scalar `sat/clamp/
   Real::clamp` 原经 max/min 把 NaN 变 lo/0（§4 #8 同类漏网）。
   现 NaN 传播；`smooth(a,a,x)` 退化为阶跃、x==a 处 NaN。
4. **scalar tanh 大值 NaN**：exp(2x) 溢出后 (inf-1)/(inf+1)=NaN，
   现稳定式饱和 ±1。`hypot2` 大值溢出 inf，现缩放计算。
5. **V3::norm 掩盖非有限**：NaN 输入原回 +Z、inf 回 NaN 分量、
   巨大有限向量 len 溢出回零向量。现非有限回 NaN 向量（零向量
   +Z 约定不变），并按最大分量缩放。
6. **propagate 剪切静默算错**：非均匀父缩放+旋转子原静默产
   丢剪切的 global（§3.1 残余的静默面）。现 `try_mul_transform`
   大声 NonUniformScale 拒绝（轴对齐 90° 等本可精确的情形亦
   保守拒绝，登记）；propagate 改先算后提交，失败整批不半传播；
   有限输入溢出（缩放积/平移和）亦整批拒绝。
7. **clean global 毒化子树**：validate 只查 local，clean 节点
   存的 NaN/inf global 被子节点当父系静默用。现 clean global
   一并 validate（dirty 豁免，待重算）。
8. **Transform/Global 轴与 orbit 缺项补齐**：left/down/back、
   translate_around/rotate_around、Global from_*/is_finite/六轴
   （bevy 对应面；look_at/align 仍 blocked，见下）。
9. **Track::sample(NaN) stepped 静默回值**、**map_time 非法
   duration 静默回 0**：现均 NaN 传播（零 duration 合法回 0）。
10. **层/base 静默面**：空 mask 前缀（starts_with("") 恒真，
    静默哑整层）现 EmptyMaskPrefix 拒绝；evaluate_layers 的
    base 重复通道/空名/非有限现大声拒绝（Max 原掩盖 NaN base）；
    混合结果溢出 inf/NaN 现整批 NonFinite，不产毒通道值。
11. **blend 溢出**：blend_weighted 大有限输入原 inf/inf=NaN，
    现按 max 权重/|值| 缩放；blend_sequential 溢出现 None
    （非 Some(inf/NaN)）。Transition NaN 时长/已耗时原静默
    (1,0)，现 (NaN,NaN) 传播（inf 时长为极限形，保留）。
12. **StepContext f32 视图越界**：f64 time 超 f32::MAX 原 cast
    成 inf、极小 dt cast 成 0 静默冻结。现构造时拒绝。
    bake_track 键数无上限（大 span×fps 饱和 cast 后近乎无限
    分配）现 >1e6 键 BakeTooLarge 拒绝。

### 重分类（3 项）

- UnevenCore 构造语义（过滤非有限/排序/去重/至少 2 键/负域）
  与本线 validate（大声拒绝乱序/重复/负时、单键 constant）
  为有意分歧：铁律不静默降级，不算差异债。
- Blendable 非 f32 面（Transform/Quat/Vec3/bool/color blend、
  interpolate）未转写：本线只交 f32 sequential，骨骼/变换混合
  归 bob/层栈，不计一致。
- morph WeightsCurve 为向量权重曲线，本线以每权重一标量通道
  近似（#21 并入口径），非转写。

### blocked / 残余（新增登记，§3/§4 原有不变）

- look_at/look_to/align、Quat::from_rotation_arc/angle_between/
  rotate_towards：需 Mat3→Quat 或弧旋转，未写（无编译验证下
  不加未测数学）；gaze/头部朝向若需，下一节直接写+测。
  （§6 已落地 look_at/look_to/align/from_rotation_arc；
  §7 已落地 angle_between/rotate_towards，本项清零。）
- mark_dirty_subtree 越界 root 回 0 与「全已 dirty」不可区分：
  签名 usize 无 Result，API 局限登记（propagate 侧已校验）。
- adaptors 余项（Constant=Track::constant 已覆盖；Function/
  Map/Reparam/Zip/Chain/Reverse/Forever/Continuation）、
  interval 全 API、direction/compass/rects/rotation2d/isometry/
  sampling/float_ord：维持舍，无消费方。
- 确定性跨平台面：sin/cos/exp/exp2 依赖 libm，位级一致只在
  同平台保证；RNG/层序/JSON/propagate 序为纯整数/声明序。
- 改打法时未及深扫：bevy_animation graph/transition/player
  全文、cubic_splines 样条族、derivatives——维持原舍/残余
  登记，不假称本轮扫完；后续按写编测节奏需要时再写。

### 回退风险

- sat/clamp NaN 改传播：eye 等 scalar 消费方若曾靠 NaN→0
  兜底，现改为 NaN 显形（有意大声化；消费方输入校验处应
  拦截，协调者编译测试时留意 eye 自测）。
- propagate 剪切拒绝：非均匀缩放+旋转子的层级原「能跑但错」，
  现整批 Err；人体均匀缩放不受影响，轴对齐旋转保守误拒已登记。
- evaluate_layers base 校验与混合溢出拒绝、bake 键数上限、
  StepContext 范围收紧：均为原静默/毒值路径改大声，正常输入
  不受影响。新增 CurveError 两变体（EmptyMaskPrefix/
  BakeTooLarge）：仓内无外部穷尽 match（已 grep 核），不破编译面。
- 本轮未编译未跑自测（任务令）：新增探针期望值均为手算，
  P3/协调者串行验证时若红，先修回退再报新进展。

## 6. look_at / align / from_rotation_arc（2026-12-29 直接写小节）

打法：直接写 + 数值探针，协调者编译环编测（本节未编译、未 git，
按任务令）。只动 hb_math（quat/transform/lib）与本台账，
hb_anim 无改动。分母仍 24 条映射条目（#2/#7 内补齐，非新增条目）。

产出（+491 行：quat.rt 194→319、transform.rt 524→686、
lib.rt 285→489；hb_math selftest 20→26 检查）：

- `Quat::try_from_rotation_arc(from, to) -> Option<Quat>`：
  最短弧，输入先归一化（模长忽略，glam 要求预归一化）；
  零/非有限 → None（glam 为未定义/NaN）。
- `Quat::try_from_basis(x, y, z) -> Option<Quat>`：Mat3→Quat
  等价步（列 = +X/+Y/+Z 的像），不抄 Mat3 类型；非有限/
  非近单位/非近正交/左手（反射，det=-1）→ None，不静默投影。
- `Transform::try_aligned/try_align(main_axis, main_direction,
  secondary_axis, secondary_direction)`：bevy align 语义
  （主轴精确对齐、次轴像落在两方向半平面内朝次方向）；
  正交基构造 e1=main、e2=次方向残差归一化、e3=e1×e2，
  R v = Σ f_i (e_i·v) 后 try_from_basis。只换 rotation，
  translation/scale 保留；self 先 validate。
- `try_looking_to/try_look_to(direction, up)` =
  align(NEG_Z, direction, Y, up)；`try_looking_at/try_look_at
  (target, up)` 以 target-translation 为 direction。
  In-place 形失败时 self 不变（先算后赋值）。

退化处置（与 bevy 的有意分歧，登记）：

- **大声失败** `TransformError::DegenerateDirection`（新增变体，
  仓内无外部穷尽 match，已 grep 核）：look target 与 translation
  重合、direction/up/任一 axis 零或非有限、up 与 direction
  平行/反平行、align 次轴与主轴（任一侧）平行/反平行
  （残差 ≤1e-6，f32 下方向噪声主导）。bevy 在这些情形静默
  替换 Dir3::Z/Y/任意正交轴或丢弃次约束；本线由调用方显式
  选回退（如 gaze 换 up）。target-translation 溢出非有限亦拒。
- **明确回退**（唯一）：from_rotation_arc 恰反向时最短弧轴
  不唯一，定版确定性回退 = 绕 `from × basis` 半转，basis 为
  from 中 |分量| 最小的坐标轴（并列优先 X→Y→Z）；探针钉死
  +X→-X 绕 +Z、+Z→-Z 绕 +Y。近反向（非恰反向）走
  (from×to, 1+from·to) 归一化式，探针验 0.001 偏角精度。

数值探针（新增 6 检查，期望值手算、协调者编译环验证）：
arc 四分之一/同向恒等/模长忽略；arc 反向回退钉死 + 近反向 +
零/NaN 拒；basis 恒等/循环/反射与缩放拒；look_at 前/上/右
钉死 + translation/scale 保留、45° 对角 forward/up、恒等朝向；
align 循环/非正交次轴像 (0.7071,0.5,0.5)/align≡look_to；
退化九情形大声拒 + 失败不改 self。

残余（不变/新增登记）：angle_between/rotate_towards 已于 §7
落地（§5 blocked 余项清零）；GlobalTransform 无 look/align 形
（bevy 亦只有 Transform 形，需要时经 compute_transform 转换）；
up 近平行但残差 >1e-6 时照常构造（精度随残差减小而降，
调用方对 gaze 极角应自设阈值）。

## 7. angle_between / rotate_towards（2026-12-29 直接写小节）

打法同 §6：直接写 + 数值探针，协调者编译环编测（本节未编译、
未 git，按任务令）。只动 hb_math（vec3/quat/lib）与本台账，
hb_anim 无改动。分母仍 24 条映射条目（#1/#2 内补齐，非新增
条目）；§5 blocked 末项 angle_between/rotate_towards 清零。

产出（+443 行：vec3.rt 116→212、quat.rt 319→388、
lib.rt 489→767；hb_math selftest 26→32 检查）：

- `Vec3::try_angle_between(o) -> Option<f32>` ∈ [0, π]：
  atan2(|cross|, dot)，非 glam 的 acos(dot)——f32 下 acos 在
  <~5e-4 rad 时 dot 舍入为 1.0 全失精度，atan2 在 0/π 两端
  均准。模长忽略（先归一化，巨大/极小有限向量亦可）。
- `Vec3::try_rotate_towards(to, max_angle_rad) -> Option<Vec3>`：
  方向形，模长忽略、结果单位长（gaze/头部朝向用，调用方
  自行缩放）；沿最短弧转 min(夹角, max)，到达即精确返回
  归一化 target，max=0 返回归一化 self。行进方向取残差
  target - from·cos 归一化，结果 from·cos(step)+travel·sin(step)。
- `Quat::try_angle_between(o) -> Option<f32>` ∈ [0, π]：
  相对旋转 self⁻¹·o 的 2·atan2(|vec|, |w|)，非 glam 的
  2·acos(|dot|)（同上小角精度）；q 与 -q 夹角 0，模长忽略。
- `Quat::try_rotate_towards(target, max_angle_rad) ->
  Option<Quat>`：相对旋转翻号取短路（-target 与 target 行进
  一致）后按步角缩放、右乘 self·step；到达精确返回归一化
  target（符号如给定），max=0 返回归一化 self。
- 反向回退轴抽为单一数据源 `Vec3::opposite_arc_axis`
  （pub(crate)，§6 的 from × basis 规则不变），
  try_from_rotation_arc 改调用之，行为不变、既有探针钉死。

退化处置（与 glam 的有意分歧，登记）：

- **大声失败** None：任一方向/quat 零或非有限（glam 为
  NaN）；max_angle 负或非有限（glam 负角反向转、NaN 出
  NaN）。max_angle = +∞ 亦拒（要全程到达传 π 即可，
  不接受无界步角掩盖调用方 bug）。
- **明确回退**：Vec3 恰反向行进方向不唯一，沿 §6 确定性
  回退轴转（+X 朝 -X 经 +Y、+Z 朝 -Z 经 +X，探针钉死）；
  距恰反向 ≤1e-6 rad 时残差方向为 f32 噪声，同走回退，
  路径偏离真最短弧 ≤1e-6 rad。Quat 恰 π 时短路不唯一，
  轴随 target 符号如给定（identity 朝 rotY(π) 经
  rotY(π/2)，朝 -rotY(π) 经 rotY(-π/2)），调用方以符号
  选半转方向。

数值探针（新增 6 检查，期望值手算、协调者编译环验证）：
Vec3 夹角四分之一/同向 0/反向 π/45°/小角 0.001（容差
1e-6）/巨大极小模长；Vec3 部分步 45°+余角 π/4、过冲到达、
零步归一化；Vec3 反向回退双钉死+全步到达+近反向真短路；
Quat 夹角四分之一/半转/q 与 -q 为 0/小角 0.002/模长忽略/
对称；Quat 部分步 0.25（+X→(cos.25,0,-sin.25)）+余角
0.75、过冲到达、零步、-target 同行进、半转符号钉死；
退化十五情形大声拒。

残余（不变）：Transform 无 rotate_towards 形（bevy 亦无，
朝向限速经 rotation.try_rotate_towards 或 forward 的 Vec3
形组合）；GlobalTransform look/align、Affine 剪切等 §3/§5
残余不变。lib.rt 已 767 行，后续小节探针若再增须先按语义
拆 selftest（如 selftest.rt），守 1000 行上限。

## 8. hb_anim systems 真接通（2026-12-30，线8 Animation）

任务：AnimationPlayer/Clip/曲线轨道 System 在 ECS/App 调度下真跑、
驱动 bob clips/skeleton 真探针，接口抄 bevy_animation，缺面
blocked 登记。只动 crates/hb_anim/ 与本台账。

产出：新增 `crates/hb_anim/src/systems.rt`（837 行）+ player.rt
加 `active_animations()` 访问器 + lib.rt 导出/selftest 接入。
hb_anim selftest 41 检查（systems 新增 8）。

- `AnimationStore`：ECS 形组件列（entity 为 u64 id，与 AnimatedBy
  既有约定一致）——clip 资产表（Assets<AnimationClip> 形、重名
  大声失败）、AnimationPlayer 列（每 entity 一个、重复 insert
  大声失败）、(AnimationTargetId, AnimatedBy, ChannelValues)
  target 列（悬空 AnimatedBy/重复 target 大声失败）、
  remove_entity 同步清 player/target/被驱动 target/transition。
- 三个 System（plain fn、显式 system params、无反射）由
  `animation_systems!` X-macro 清单单一数据源声明（name/
  schedule/set/reads/writes，schedule/set 用 hb_app 标签原名
  FixedUpdate/PostUpdate/DynamicsSet），`run_animation_frame`
  按清单顺序串行真跑：advance_transitions（FixedUpdate，
  AnimationTransitions crossfade，权重归一、outgoing 到 0 stop）
  → advance_players（FixedUpdate，dt 由宿主固定步传入，本 crate
  无第二时钟；completion/finished 边入 AnimationEvent 队列）
  → animate_targets（PostUpdate，bevy animate_targets 形：
  按 active weight 归一混合标量通道写 target 列，无权重 active
  时清空不留 stale，资产缺失大声失败）。NaN/负 dt 大声失败且
  状态不动（tick/seek 探针钉死）。
- 与 bevy 的有意偏离：bevy animate_targets 在 PostUpdate 用
  virtual clock 推进；此处推进归 FixedUpdate/Dynamics（确定性
  固定步，PLAN 5），采样仍 PostUpdate。
- bob lowering：`bob_plan_for_player` 把 player 的 active clips
  降为 bob_rig plan（builtin cycle 按名、own clip 带资产时长、
  非 Forever 带 once），plan lines 经 pipe_writer 唯一写者进
  .pipe 的约定不变。

真探针证据（2026-12-30）：
- 编译+selftest：全仓 `ocaml tools/build.ml` 当时被并行线
  hb_app/hb_ecs WIP 挡住（apply_commands 缺失、后
  selftest_bundle.rt 未落盘，均非本线路径）；隔离探针 crate
  只链 hb_math+hb_anim（--unproved）编译通过，
  `hb_anim selftest ok: 41`。全仓构建待并行线落盘后由协调者复验。
- bob 真跑：探针程序由 systems 层生成 plan lines 原样进
  bob 1.3.3 `eval --fast --json --out plan.glb`：
  `clips("walk", spin=1.5, once=["spin"])` /
  `rig = skeleton("biped", 1.7)` /
  `p = cycle(rig, clip) if clip != "spin" else pose(rig)` /
  `body = load("body.glb") | bind(p)`，exit 0，bob log
  `clip walk: 1.1 s, repeats`、`clip spin: 1.5 s`，GLB 内含
  walk animation + hips/head 等骨骼节点。注意：spin 的 pose
  fallback 为静态 pose(rig) 时 bob 不导出 spin animation
  （GLB animations 只有 walk）——own clip 必须由调用方 .pipe
  供 pose 表达式才有动画，此为既有 blocked
  own_clip_pose_expression 的实证；手写 pose(rig, hips=
  (0,0,240*t)) 变体探针中 spin/idle/walk 三 clip 均导出。

blocked（`ANIMATION_BLOCKED` 常量 8 项，代码内登记）：
ecs_app_assembly（hb_anim 在 tools/build.ml 只链 core/std/
hb_math——改 build.ml 不在本线路径；HumanApp 不存组件/资源值；
hb_ecs components! 宏同 crate 限定。清单描述符已备，装配缝待
协调者接 hb_ecs World/hb_app 后本 store 列即值列）、
animation_graph_blend_tree、keyframed_animation_events（只有
completion/finished 边）、transform_bone_curves（骨骼归 bob
clips）、morph_weights_asset、gltf_animation_import、
scalar_channel_to_bob（breath/viseme 等标量通道 bob clips 无
对应面，调用方 pose 表达式消费）、parallel_executor（确定性
串行）。
