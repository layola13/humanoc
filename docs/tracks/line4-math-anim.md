# 线4 台账：数学 / Transform / Curve / Animation

阶段：P0 取/舍 + P1 转写（同批交付）。未编译、未运行参考代码（按任务令），
「抄完」≠「一致」≠「能跑」：P2 差分扫描、P3 编译自测均未做。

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
| 1 | bevy_math Vec3 (glam 转发) | 取（缩减至 Transform/曲线所需） | hb_math/vec3.rt |
| 2 | bevy_math Quat (glam 转发) | 取（axis-angle/euler XYZ/mul/slerp/nlerp） | hb_math/quat.rt |
| 3 | bevy_math Mat3/Mat4/Affine3A | 舍（bob Mat 已有几何侧；ECS 侧 TRS 分解形） | — 残余见 §3 |
| 4 | bevy_math Dir2/3/4、Rotation2d、compass、rects、aspect_ratio | 舍（渲染/UI 向，人体域不用） | — |
| 5 | bevy_math common_traits VectorSpace/StableInterpolate | 舍（泛型 trait 面；标量/Vec3/Quat 具体实现替代，禁反射同理不做动态分发） | — |
| 6 | bevy_math sampling、float_ord、ops | 舍（bob hash/Rng 已有；ops 为 glam 转发） | — |
| 7 | bevy_transform Transform (TRS/rotate/axes/mul_transform/point/vector) | 取 | hb_math/transform.rt |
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
| crates/hb_math/src/lib.rt（含 selftest） | 138 |
| crates/hb_math/src/vec3.rt | 99 |
| crates/hb_math/src/quat.rt | 173 |
| crates/hb_math/src/transform.rt | 404 |
| crates/hb_anim/src/lib.rt（含 selftest） | 227 |
| crates/hb_anim/src/curve.rt | 204 |
| crates/hb_anim/src/easing.rt | 254 |
| crates/hb_anim/src/layers.rt | 243 |
| crates/hb_anim/src/human_curves.rt | 183 |
| crates/hb_anim/src/fixed.rt | 135 |
| 合计 | 2,060 |

台账（分母 24 条映射条目）：取 15 条（#1,2,7,8,9,11,12,13,14,15,17,20,
21,23,24，其中 #11/#21 为语义并入）、部分取 1 条（#18 Repeat 取/Player 舍）、
舍 8 条（#3,4,5,6,10,16,19,22）。blocked 0，
真差异未扫（P2 未做，不报 0 冒充一致），回退 0（无编译无基线）。
单文件最大 404 行 ≤2000。全 Rattle、无 Python、无反射（通道/层以名字符串
+ 注册表解析，无类型内省、无动态分发）。

自测（已写未跑，P3 执行）：hb_math::selftest 13 检查、hb_anim::selftest
13 检查，含负向探针：零缩放、非单位轴、层级环、父越界、重复键时、
未知 blend、坏 schema、零 dt/负步时（StepContext）、mask 泄漏。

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
6. easing 名表只覆盖常用子集（ease_from_name 16 名），枚举全集 37 变体
   已实现；补名表为 P2 小项。
