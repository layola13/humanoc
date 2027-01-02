# 线14 台账：Gizmos / Picking / Shape（Bevy 全抄扩线）

阶段：P0 取/舍 + P1 转写（2026-12-29）。未编译、未 git、未碰
build.ml（按任务令，协调者统一注册/提交）。
「抄完」≠「一致」≠「能跑」：P3 编译自测未做。

许可：bevy_gizmos / bevy_gizmos_render / bevy_picking / bevy_shape /
bevy_solari / bevy_extract 为 MIT OR Apache-2.0；本线转写接口语义
并保留此归属声明。bob 为 submodule 只读对表。

## 0. bob 对表（底层几何原语映射）

| 本线概念 | bob 原语 | 精确/近似 |
|---|---|---|
| Sphere/Cuboid/Cylinder/Cone/Torus/Plane | sphere/box/cyl/cone/torus/plane | 精确（hb_shape/bob_map） |
| Extrusion | extrude2d（bob sketch profile） | 精确（profile 归 bob） |
| Capsule3d | pipe | 近似（端帽形态不同，approx=true） |
| ConicalFrustum | revolve | 近似（需合成 profile） |
| Segment3d / gizmo 线段 | pipe（细圆柱） | 近似（世界宽度、无 depth bias/虚线/joints，style_lost/gradient_lost 明报） |
| Triangle/Tetrahedron/InfinitePlane | 无 | 不降级冒充：bob_primitive 返回空名，网格走 load/decimate |
| Picking 射线 | 无 raycast 查询 | CPU 三角求交（hb_shape/raycast），bob 只供网格来源 |
| Solari 光追 | bob path tracer（.pipe/eval --fast） | 语义替代，不抄 wgpu 实现 |

注：torus 参数序（major,minor）按 bevy 序携带，Mount 发射时需对
bob spec 复核（残余 §3）。

## 1. 取/舍清单（源 → 目标）

源总量（只读 wc）：bevy_gizmos 8,849 / bevy_gizmos_render 2,043 /
bevy_picking 5,232 / bevy_shape 11,585 / bevy_solari 6,282 /
bevy_extract 2,096，合计 36,087 行。分母 = 下表条目 32 条。

| # | 源 | 处置 | 目标 |
|---|---|---|---|
| 1 | bevy_shape dim3 全部 15 原语 | 取（半尺寸语义、Measured3d 体积/面积公式） | hb_shape/primitives3d.rt |
| 2 | bevy_shape dim2 全部 2D 原语 | 舍（AGENTS 不抄 2D；Extrusion 只留 profile_id+half_depth 描述） | — |
| 3 | bevy_shape bounding Aabb3d/BoundingSphere/Bounded3d | 取（center+half_extents、merge/contains/intersects/transformed） | hb_shape/bounding.rt |
| 4 | bevy_shape bounding 2D（Aabb2d/BoundingCircle） | 舍（2D） | — |
| 5 | bevy_shape half_space + view_frustum | 取（normal·p+d>=0、六半空间、球/AABB 测试） | hb_shape/bounding.rt |
| 6 | bevy_shape ray Ray3d | 取（方向校验归一、intersect_plane）；Ray2d 舍 | hb_shape/ray.rt |
| 7 | bevy_shape raycast3d（AABB/球）+ picking 三角求交核 | 取（slab/二次/Möller–Trumbore、backface、max_distance） | hb_shape/raycast.rt |
| 8 | bevy_shape inset/polygon/sampling | 舍（Inset 泛型面、Polygon 2D、采样无消费方；bob scatter/noise 已有） | — 残余 §3 |
| 9 | bevy_gizmos GizmoBuffer/Storage（list+strip 双拓扑） | 取（strip 边界显式记长，不用 NaN 分隔哨兵） | hb_gizmos/buffer.rt |
| 10 | bevy_gizmos config（GizmoConfig/LineConfig/Style/Joint/Store） | 取语义；舍 Reflect/TypeId 键 → 名字键 Vec store、重名大声拒绝；RenderLayers→u32 mask | hb_gizmos/config.rt |
| 11 | bevy_gizmos line/gradient/ray/linestrip/lineloop/rect/cube/aabb_3d | 取 | hb_gizmos/draw.rt |
| 12 | bevy_gizmos circles/arcs（circle/ellipse/sphere/arc_3d） | 取（builder .resolution() → 显式参数，<3 拒绝）；short/long_arc_between 舍（arc_3d 覆盖） | hb_gizmos/draw.rt |
| 13 | bevy_gizmos arrows/axes/cross | 取（tip_length/double_end 显式参数） | hb_gizmos/draw.rt |
| 14 | bevy_gizmos grid/grid_3d | 取 grid（XZ 平面）；grid_3d 舍（三次 grid 组合可达） | hb_gizmos/draw.rt |
| 15 | bevy_gizmos primitives dim3（cuboid/cylinder/capsule/cone/torus 线框） | 取缩减形（侧线 4 条、torus 站点 4 个，明记） | hb_gizmos/draw.rt |
| 16 | bevy_gizmos curves curve_3d | 取语义（调用方供采样点，曲线类型归 hb_anim）；gradient 版舍 | hb_gizmos/draw.rt |
| 17 | bevy_gizmos frustum | 取 corners 线框（半空间→角点归 camera 线）；aabb.rs 已并 #11 | hb_gizmos/draw.rt |
| 18 | bevy_gizmos rounded_box | 舍（圆角盒线框无消费方） | — 残余 §3 |
| 19 | bevy_gizmos stroke_text/simplex_stroke_font | 舍（text 不抄） | — |
| 20 | bevy_gizmos retained（GizmoAsset 持久资产） | 舍（immediate-mode 先行；资产归 hb_asset 后置） | — 残余 §3 |
| 21 | bevy_gizmos global（全局 Gizmo facade） | 舍（显式 buffer 传递，无全局状态） | — |
| 22 | bevy_gizmos transform_gizmo（轴/平面拖拽数学） | 取纯几何（axis_direction/drag delta/rotation angle/point-segment） | hb_gizmos/transform_gizmo.rt |
| 23 | bevy_gizmos skinned_mesh_bounds | 舍（蒙皮归 bob rig） | — |
| 24 | bevy_gizmos_render 全部 pipeline | 舍（wgpu 不抄；降 bob pipe 或 hb_render Overlay 相位） | hb_gizmos/bob_map.rt |
| 25 | bevy_picking pointer（PointerId/Button/Location/Input/PressState） | 取（窗口实体→u32 target id） | hb_picking/pointer.rt |
| 26 | bevy_picking events 全部 15 事件 | 取闭合枚举（Pointer<E> 字段同形）；舍层级冒泡（调用方走 hb_ecs 关系） | hb_picking/events.rt |
| 27 | bevy_picking backend（HitData/PointerHits/Pickable/Settings） | 取；extra 的 Arc<dyn Any> → 闭合 HitExtra 枚举（禁反射/动态分发） | hb_picking/backend.rt |
| 28 | bevy_picking hover（HoverMap/blocking/capture/diff/Interaction） | 取（order desc → depth asc → blocking 截断；capture 单目标） | hb_picking/hover.rt |
| 29 | bevy_picking mesh_picking（MeshRayCast/Settings/SimplifiedMesh/cast） | 取（AABB 粗筛+三角精筛、visibility/backfaces）；RayMap 舍（pointer_ray 显式相机基） | hb_picking/mesh_raycast.rt |
| 30 | bevy_picking window/cursor/input 插件面 | 舍（平台窗口不抄；编辑器喂 PointerInput） | — |
| 31 | bevy_solari（pathtracer/realtime/scene BLAS/TLAS） | 舍实现（wgpu 光追）；语义由 bob path tracer 替代，不建 hb_solari | §0 |
| 32 | bevy_extract（ExtractComponent/Resource/SyncWorld） | 舍新 crate：语义已在 hb_render/extract.rt（ExtractedScene 快照）；derive 宏不抄（禁 proc-macro） | hb_render |

取 20 / 舍 12（条目口径，非源行数）。

## 2. 产出与计数

| 文件 | 行数 |
|---|---|
| crates/hb_shape/src/{lib,ray,primitives3d,bounding,raycast,bob_map}.rt | 233+106+367+308+228+76 = 1,318 |
| crates/hb_gizmos/src/{lib,config,buffer,draw,transform_gizmo,bob_map}.rt | 240+128+228+463+115+88 = 1,262 |
| crates/hb_picking/src/{lib,pointer,backend,events,hover,mesh_raycast}.rt | 266+133+136+78+227+228 = 1,068 |
| 合计 | 3,648（单文件均 <1000） |

selftest 探针（未运行）：hb_shape 8 组 / hb_gizmos 8 组 /
hb_picking 11 组，含负向：零/NaN 方向、负尺寸、倒置 AABB、
backface 剔除、max_distance、NaN 线段计数、disabled buffer、
resolution<3、零法线、重名/非法 config、bob 降级零宽度拒绝、
edge-on 拖拽平面、NaN/负 depth、placeholder 实体、双击 press、
非法网格计数、退化 pointer_ray。

## 3. 残余 / 待协调者

- build.ml 注册（本线未碰）：需加
  `("hb_shape", "crates/hb_shape/src/lib.rt", ["core";"std";"hb_math"])`、
  `("hb_gizmos", ..., ["core";"std";"hb_math";"hb_shape"])`、
  `("hb_picking", ..., ["core";"std";"hb_ecs";"hb_math";"hb_shape"])`，
  并把三者 selftest 接入 hb_cli/harness 后 P3 编译验证。
- torus bob 参数序待 Mount 发射时对 bob spec 复核。
- 舍项残余：inset/sampling、rounded_box、retained gizmo、
  short/long arc、grid_3d、curve gradient、事件冒泡、
  skinned_mesh_bounds——有消费方再开线，不假装已抄。
- 未验：全部代码未编译；Rattle 惯用法按 hb_math/hb_domain
  现有形态写（手动插入排序、闭合枚举、无 dyn），编译红点
  预计在闭包/数组字面量细节，P3 当场修。
