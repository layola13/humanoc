# PlayCanvas 全量清单台账（线7/8复算，playcanvas 分支）

2026-12-31 复算，基线 HEAD `5a28ee7`（前轮 `92399cb`）。
对象：本地只读参考
`~/workspace/refs/playcanvas`（PLAYCANVAS_EVAL 登记
c76b6ff / 2.26.0-beta.5，浅克隆+稀疏检出）。清点工具
`tools/pc_ledger.ml`（OCaml，只读文本计数，不执行/不导入/
不构建上游代码）本轮复跑 src：上游总量与前轮逐数一致
（1434 文件 / 283817 行 / export 2860 / class 959；
examples 88 文件，见 PC_EXAMPLES.md）。

92399cb→5a28ee7 增量（逐提交核）：未抄 22 模块线4/线5
全部落地语义子面（hb_pc_extras 11 模块 24cb689/3e224b1、
hb_pc_scene_ext 11 模块 178495a→ae2e012，scene_ext 接线
5a28ee7）；graphics WGSL chunk body 173/173 清零
（565f18b/f2cff38/e5425cd）+ device header 14/14
（ec05922）+ preprocessor/runtime_chunks 文本装配面
（5f2f5f9 混提交内，归属以路径为准）；framework CPU
粒子模拟 + 刚体步进子集（f40f5cd，Ammo/GPU 仍 blocked）；
material bob_lower 片段 host 真消费（67e9639）；
shafts 例真接框架面（45214e3）。本轮在 HEAD 干净导出
（git archive）实建 hb_cli 并实跑 selftest 全绿
（`--unproved`，预编译 std .rti），九 crate 数见下表；
复算时他线未提交 feature chunk 文件不计数、不预支。

## 口径（不注水）

- **语义抄入（子面）** = 该模块某个子面已按 PlayCanvas
  语义在 `hb_pc_*` Rattle 重实现，有落点文件 + selftest
  探针。**不等于整模块抄完**：模块总行数不是落地行数，
  残余逐行登记，禁止按模块行数算完成率/覆盖率。
  执行面 blocked 的（graphics Null 后端、post 无 GPU、
  material chunk_plan `executed=false`、Ammo 求解器等）
  在状态里点名，语义抄入永不冒充已执行/已渲染，
  执行 blocked 不因语义抄入出清。
- **形态落地（未抄）** = 子面以 PC 形态在自有 crate
  （hb_gpu/hb_gizmos 等）落地，无语义抄码落点，不计已抄。
- **未抄** = 无落点。**blocked** = 浏览器/DOM/WebAudio/
  XR/UI 等本仓无面或铁律排除，登记不冒充。
- 行数 = 文本行（工具逐行读）；export-lines = 行首
  `export` 行数、class-decls = `class` 声明行数，均为
  API 面近似清点，不是精确符号数。src 内全部 1434 文件
  均为 `.js`，无二进制文件。
- 稀疏检出残余：参考仓无 `scripts/`（CameraControls/
  PlanarRenderer 等 esm 脚本源不在本地）、无
  `examples/assets/`、examples 只有 camera-frame+demos
  两类（见 PC_EXAMPLES.md）。本台账的「全量」= 本地检出
  的全量，上游其余 examples/scripts 未清点，登记残余。
- 各线独立计数，不跨线求和：下表 selftest 逐 crate 报，
  不给总和；模块状态只数模块个数，不折算行数完成率。
- 复算时他线在建未提交文件（如 hb_pc_graphics feature
  chunk_bodies_*）不计数、不预支，提交后再复算入账。

## 本地落点实数（HEAD 5a28ee7，本轮实测）

HEAD 干净导出构建 hb_cli 后 `selftest` 全绿，hb_pc_*
九行实数如下。行数 = crate `src/` 内全部 `.rt` 文本行
（含 selftest/main），单文件均 ≤1000（最大 995）。

| crate | .rt 文件 | 行 | selftest 实跑 | 上游面 / 文档 |
|---|---:|---:|---:|---|
| hb_pc_core | 24 | 7329 | 115 | core/math+shape+core 纯逻辑；PC_CORE.md |
| hb_pc_graphics | 45 | 25728 | 274 | platform/graphics 抽象面（Null，执行 blocked）+ chunk body：scene GLSL 170/170、scene WGSL 173/173、device header 14/14（均含上游空钩子）+ preprocessor/runtime 文本装配；feature collection 未转写残余；PC_GRAPHICS.md |
| hb_pc_material | 10 | 5447 | 83 | scene/materials 参数/值/options/env + chunk 登记 237 名 + bob mat() 片段/map 名落地 + bob_fragment 解析 host 真消费（exact-or-loud）；PC_MATERIAL.md |
| hb_pc_renderer | 9 | 3795 | 51 | scene/renderer+lighting+composition 组织面；PC_RENDERER.md |
| hb_pc_framework | 47 | 15170 | 981 | framework app/entity/组件系统（23/23 kind typed 行，残余 0）+ 共享 World + CPU 粒子模拟/刚体步进子集（Ammo/GPU blocked）；PC_FRAMEWORK.md |
| hb_pc_asset | 19 | 10758 | 507 | framework/asset+handlers 注册面+parsers glTF 解码；PC_ASSET.md |
| hb_pc_post | 6 | 1559 | 63 | extras/render-passes CameraFrame 链 + effects 参数/计划面（无 GPU 执行）；PC_POST.md |
| hb_pc_extras | 15 | 3510 | 132 | 线4 前半 11 模块语义子面（root/extras index、debug、exporters、grid、probe-volume、renderers、voxel、fw bundle/features/graphics）；PC_CLAIM_LINE4.md |
| hb_pc_scene_ext | 16 | 6483 | 106 | 线5 后半 11 模块语义子面（fw gsplat/input/lightmapper、scene animation/batching/compress/features/gsplat/gsplat-unified/immediate/particle-system）；PC_CLAIM_LINE5.md |

三例接线（PC_DEMOS.md / PC_EXAMPLES.md）：welcome
main.rt 1000 行、car main.rt 1000 行、shafts main.rt
577 行，真调用 hb_pc_* 校验/声明面并注册进 PcApp 同一
HumanApp/World（alive welcome53/car240/shafts11，探针
welcome87/car207/shafts20），Extract 等价 welcome56 /
car246 / shafts20 语义行不变；welcome/car host 材质值
经 bob_fragment 解析真消费（67e9639，bob traced 片段
探针 + 两例 Extract 渲染 verify ok）。接线 ≠ 执行，
资产抓取/script 执行/planar/LTC/PCF/post GPU 仍 blocked；
examples 映射 3/20 已建例、17/20 未映射（PC_EXAMPLES.md）。

## 总量（上游，复跑一致）

| 面 | 文件 | 行 | export-lines | class-decls |
|---|---:|---:|---:|---:|
| src 全量 | 1434 | 283817 | 2860 | 959 |

模块状态计数（55 模块，只数个数不折行数）：
语义抄入（子面）44、形态落地（未抄）2、未抄 0、
blocked 9。前轮（21/2/22/10）变化：未抄 22 全部升
语义子面（线4/线5 落点+selftest 为据，逐行见下表），
framework/physics 由 blocked 升「CPU 步进子集语义
抄入、Ammo 求解器 blocked」（f40f5cd）；形态 2 不变、
不计已抄。未抄清零 ≠ 抄完：44 个均为子面，残余逐行
登记，执行 blocked 面（GPU/DOM/Worker/wasm/Ammo 等）
一律不出清。

顶层分布：core 57 文件/14178 行、deprecated 1/523、
extras 214/47156、framework 275/84756、platform
148/43862、scene 738/92902、src 根 index.js 1/440
（329 export 行，公开 API 总表）。

## 逐模块台账（55 模块，两级路径粒度）

| 模块 | 文件 | 行 | export | class | 状态 | 落点子面 / 残余 |
|---|---:|---:|---:|---:|---|---|
| (root) index.js | 1 | 440 | 329 | 0 | 语义抄入（子面） | hb_pc_extras root_index.rt：具名导出 330 + star 路径 24 登记表；star 展开名未展开，登记 ≠ 实现，无对应导出面执行 |
| core/(root) | 33 | 5332 | 58 | 34 | 语义抄入（子面） | hb_pc_core：event/tags/collections/path/uri/string/constants/hash/guid/read-stream/tracing/debug；残余 platform/wasm-module/zip/block-allocator/preprocessor/core/time/secure-context（PC_CORE 残余节；shader preprocessor 在 hb_pc_graphics） |
| core/math | 17 | 7269 | 20 | 20 | 语义抄入（子面） | hb_pc_core scalar/vec/quat/mat3/mat4/color/curve/random/packing/kernel，f64/角度度/列主序；blue-noise 内嵌资产 blocked 不伪造；与 hb_math 互转桥未做 |
| core/shape | 7 | 1577 | 7 | 9 | 语义抄入（子面） | hb_pc_core shape.rt：Ray/Plane/BoundingSphere/Box/OrientedBox/Frustum/Tri 求交，怪癖钉住 |
| deprecated/(root) | 1 | 523 | 75 | 1 | blocked | 废弃别名面，铁律不抄废弃 API |
| extras/(root) | 1 | 123 | 70 | 1 | 语义抄入（子面） | hb_pc_extras extras_index.rt：具名导出 102 + star 路径 2 登记表；star 展开名未展开，登记 ≠ 实现 |
| extras/debug | 1 | 318 | 1 | 1 | 语义抄入（子面） | hb_pc_extras debug_clusters.rt：网格线/占用格立方体计划全 CPU；draw BLOCKED |
| extras/effects | 120 | 15641 | 120 | 38 | 语义抄入（子面） | hb_pc_post：taa/bloom/volumetric-fog/ssao 参数+pass 计划（Halton jitter/历史 ping-pong、bloom mip 链+软膝、fog 三 pass）；fringing/cas/dof/grading/colorLUT/vignette 仅 enable 保序；无 GPU 执行，其余 effect 未抄 |
| extras/exporters | 3 | 2128 | 3 | 5 | 语义抄入（子面） | hb_pc_extras exporters.rt：映射表/calcTextureSize/GLB 容器字节/USDZ 文件 id 与材质表；场景遍历、canvas 纹理、USD 模板、zip 未抄，build(实体) BLOCKED（hb_cli playcanvas-project 是反向导出，非此面） |
| extras/gizmo | 42 | 12380 | 61 | 42 | 形态落地（未抄） | hb_gizmos transform gizmo（Bevy 系）；PC gizmo 面未对齐，不计已抄 |
| extras/grid | 2 | 1097 | 5 | 1 | 语义抄入（子面） | hb_pc_extras grid.rt：参数默认/钳制/uniform 与双实例计划；shader body 未转写，draw BLOCKED |
| extras/input | 14 | 2259 | 16 | 18 | blocked | DOM 输入设备面 |
| extras/mini-stats | 7 | 1628 | 7 | 7 | blocked | DOM UI 统计面 |
| extras/probe-volume | 5 | 3665 | 6 | 2 | 语义抄入（子面） | hb_pc_extras probe_volume.rt：状态/探针位/serialize+deserialize 往返/half 转换；baker 捕获与 chunk body、GPU 上传 BLOCKED/未转写（env IBL 是全局面，非 probe volume） |
| extras/render-passes | 12 | 3673 | 27 | 11 | 语义抄入（子面） | hb_pc_post CameraFrame 阶段序/compose 槽/内置注册序/链构建，三例已接声明；GPU 执行 blocked |
| extras/renderers | 6 | 3629 | 6 | 5 | 语义抄入（子面） | hb_pc_extras renderers.rt：WideLine 数据+校验、renderer 布局计划、TextureRenderer 通道/资格、Outline 计划、Wire 角点/边/basis/circle；GPU 提交与 shader body BLOCKED；planar renderer 本体在上游 scripts/esm（本地无源） |
| extras/voxel | 1 | 615 | 1 | 1 | 语义抄入（子面） | hb_pc_extras voxel.rt：octree CPU（findBlock/readBlock/isSolid/raycast DDA/decodeBlocks）；体积纹理上传 BLOCKED |
| framework/(root) | 11 | 4998 | 15 | 18 | 语义抄入（子面） | hb_pc_framework PcApp/root/Entity 侧表/系统注册/帧阶段序 + 共享 World（with_systems_on/new_on 建在调用方 HumanApp、adopt_entity，三例同 World 实证）；残余 canvas/device/assets/scene/input/XR/preload/loadScene 等归各线，runner-shell/typed-row side-table 残余登记 |
| framework/anim | 25 | 3754 | 54 | 23 | 语义抄入（子面） | hb_pc_framework anim typed 行+animationUpdate 相位/parameters/layers 数据面；stateGraph 加载/layer controller/轨道绑定未抄（AnimTrack 求值在 hb_pc_asset） |
| framework/asset | 7 | 2703 | 22 | 7 | 语义抄入（子面） | hb_pc_asset Asset/Registry/ListLoader 状态机+事件队列，三例已接登记；fetch/bundle/variants/localized 选择未接 |
| framework/bundle | 2 | 495 | 2 | 2 | 语义抄入（子面） | hb_pc_extras fw_bundle.rt：Bundle + Registry 索引/请求队列逻辑；活 AssetRegistry 接线与 handler 抓取未抄 |
| framework/components | 77 | 41068 | 123 | 100 | 语义抄入（子面） | 23 kind 注册序+presence 全落；typed 行 23/23 kind（clone-key/property 列表逐字、默认值、loud 校验、clone 拷贝/entity-ref 重映射、active lists，残余 0）；执行子集：CPU 粒子模拟（spawn/graphs/wrap/sort/prewarm）+ 刚体步进子集（f40f5cd）；UI 交互/音频播放/sprite 渲染/layout reflow/gsplat streaming/GPU 粒子/Ammo/joints 执行 blocked 登记，不冒充已执行 |
| framework/features | 3 | 80 | 4 | 0 | 语义抄入（子面） | hb_pc_extras fw_features.rt：两 feature 名与 install 计划；i18n install BLOCKED（台账 blocked 面） |
| framework/font | 3 | 628 | 4 | 3 | blocked | text/UI 排除面 |
| framework/graphics | 4 | 1412 | 4 | 6 | 语义抄入（子面） | hb_pc_extras fw_graphics.rt：Picker 矩形/解码/NDC/计划、primitive-cache 面积表与缓存、depth 有效性；RenderPassPicker/SceneDepthReader GPU 面 BLOCKED |
| framework/gsplat | 1 | 501 | 1 | 1 | 语义抄入（子面） | hb_pc_scene_ext gsplat_processor.rt：binding 解析、dst 校验、同资源 input 排除、defines SH_BANDS=0、includes/unique name/hash input、uniform 计划、parameter map；GPU processor 执行 BLOCKED |
| framework/handlers | 34 | 5454 | 34 | 41 | 语义抄入（子面） | hb_pc_asset ResourceLoader handler 注册/缓存/请求去重+handler 清单；各类型 load/open/patch 真解析未接，Draco/WebP blocked |
| framework/i18n | 4 | 734 | 6 | 2 | blocked | UI 本地化面 |
| framework/input | 1 | 1245 | 1 | 5 | 语义抄入（子面） | hb_pc_scene_ext element_input.rt：ElementInput 状态机/ElementMouseEvent/intersectLineQuad/hover-pressed-click-touch 序/camera-rect ray 数学；DOM/XR 事件执行 BLOCKED（hb_input 自有面另计） |
| framework/lightmapper | 7 | 1581 | 7 | 10 | 语义抄入（子面） | hb_pc_scene_ext lightmapper.rt：calculateLightmapSize 精确式/collectModels uv1 门/BakeLight 状态/虚拟光计数/gamma 分拆/shadow camera 拟合/denoise 15-tap 核；GPU bake BLOCKED |
| framework/parsers | 59 | 8903 | 59 | 35 | 语义抄入（子面） | hb_pc_asset glTF JSON/GLB→描述符+accessor/primitive/skin/animation 字节级解码+AnimTrack 求值+skin 调色板 CPU（CarConcept 109 prims 实证）；外部 uri 抓取/data uri/Draco/meshopt/GPU 上传/generateNormals 本体 blocked 或未做 |
| framework/physics | 9 | 2473 | 16 | 13 | 语义抄入（子面，执行 blocked） | hb_pc_framework physics_sim.rt：gravity 默认 (0,-9.81,0)/group-mask 过滤/body 类型 + CPU 刚体步进子集（半隐式积分、damping/factors、球 vs 静态 plane/AABB 接触）；Ammo/Bullet wasm 求解器、capsule/compound/mesh 接触、动-动接触、joints、CCD、sleeping/islands 全 BLOCKED 登记，不冒充 |
| framework/script | 7 | 1514 | 17 | 57 | 语义抄入（子面） | hb_pc_framework ScriptRegistry/属性 schema/实例生命周期/dispatch 序/clone entity-ref 重映射；JS 脚本运行时铁律排除，脚本资产加载/scriptsOrder 未抄 |
| framework/xr | 21 | 7213 | 45 | 23 | blocked | WebXR 设备面 |
| platform/graphics | 131 | 37432 | 469 | 161 | 语义抄入（子面，执行 blocked） | hb_pc_graphics 抽象面：constants/pixel-format 72/state/vertex-format/buffer/texture/render-target/shader 定义/device 记录/uniform std140/bind-group + device header body 14/14 转写，唯一后端 Null（executed=false，BLOCKED_ITEMS 10 项）；真 GPU 在 hb_gpu 未接此面，draw/上传/编译/present 全 loud blocked |
| platform/input | 10 | 3889 | 155 | 13 | blocked | DOM mouse/touch/keyboard/gamepad 面 |
| platform/net | 1 | 732 | 1 | 1 | blocked | 浏览器网络面 |
| platform/sound | 6 | 1809 | 8 | 6 | blocked | WebAudio 面 |
| scene/(root) | 27 | 15390 | 262 | 46 | 语义抄入（子面） | camera/light/layer/constants/fog-params 子面经 hb_pc_renderer/material/post 声明与组织面落点；graph-node 变换数学归 hb_math/hb_scene，morph/skin/sprite/mesh-instance 真重建未抄 |
| scene/animation | 2 | 391 | 2 | 5 | 语义抄入（子面） | hb_pc_scene_ext animation.rt：legacy nodes/dict last-wins、Skeleton addTime wrap/clamp 怪癖、lerp/slerp、blend；graph 写回 host 残余（AnimTrack 求值在 hb_pc_asset） |
| scene/batching | 4 | 1202 | 4 | 4 | 语义抄入（子面） | hb_pc_scene_ext batching.rt：BatchGroup/BatchManager 注册表、filterBatchable 排除、prepare() 贪心拆分序、index merge/bone stream/静态变换；mesh/layer GPU BLOCKED |
| scene/composition | 2 | 865 | 2 | 2 | 语义抄入（子面） | hb_pc_renderer layer.rt：sublayer 组合/render action 生成/clear 规则/五 sort mode（CUSTOM 回调 loud）；真渲染执行归 bob/hb_gpu |
| scene/compress | 2 | 141 | 2 | 2 | 语义抄入（子面） | hb_pc_scene_ext compress.rt：key 解码（one/mult char fold、len 规则怪癖）+ PRS single/triple lookup loud OOB；纹理压缩执行面未做 |
| scene/features | 10 | 544 | 23 | 1 | 语义抄入（子面） | hb_pc_scene_ext features.rt：feature 注册表 20（6 code + webgl/webgpu 对）+ installFeatures 遍历（mark-before-requires 环守卫、去重、后序）；GPU chunk 注入 BLOCKED |
| scene/geometry | 13 | 1791 | 13 | 13 | 形态落地（未抄） | RoundedBoxGeometry 等原语子面 hb_geometry/gen.ml 真几何；Geometry 类面未抄，不计已抄 |
| scene/graphics | 17 | 4190 | 17 | 20 | 语义抄入（子面） | 仅 env-lighting 布局/源选择（hb_pc_renderer env_planar.rt）；fisheye/frame-pass grab/light-cube/lightmap-cache/noise/post-effect 类面未抄 |
| scene/gsplat | 15 | 4742 | 15 | 20 | 语义抄入（子面） | hb_pc_scene_ext gsplat.rt：splat 激活（exp scale/SH DC/alpha）、AABB/focal、shBands、Morton 序、compressed unpack、format stream 注册表、CPU sort worker 算法进程内；GPU/Worker/SOG 解码 BLOCKED |
| scene/gsplat-unified | 34 | 14925 | 35 | 41 | 语义抄入（子面） | hb_pc_scene_ext gsplat_unified.rt：params 默认 + renderer resolve（AUTO/GPU-sort fallback）、work-buffer 流、LOD debug 色钳制、octree 节点球、sort bin 权重、budget balancer tree-cut；GPU/streaming BLOCKED |
| scene/immediate | 4 | 757 | 4 | 6 | 语义抄入（子面） | hb_pc_scene_ext immediate.rt：CPU line 存储（256 起倍增/峰值收缩）、LineWriter loud overflow、layer/depth 路由、wire box/sphere 生成；GPU 注入 BLOCKED |
| scene/lighting | 6 | 2162 | 6 | 13 | 语义抄入（子面） | hb_pc_renderer LightingParams/atlas 分槽/world clusters/shadow cascade 组织面 + area LTC 形态（sizeY 全链）；lights-buffer GPU 布局/cascade 拟合/VSM blur blocked |
| scene/materials | 16 | 6718 | 16 | 15 | 语义抄入（子面） | hb_pc_material：279 参数注册表（removed 23 loud 拒）/typed 值面/options 派生/env 解析/chunk 名计划（executed=false）+ StandardMaterialValues→bob mat() 片段 exact-or-loud + map 名落地 + bob_fragment 解析、welcome/car host 真消费（颜色舍入/emissive 校准/拒绝面 loud，67e9639）；其余参数无 typed 槽、序列化/uniform 上传/lit-shader 组装未做，iridescence 无 bob 轴 blocked |
| scene/particle-system | 4 | 1822 | 4 | 4 | 语义抄入（子面） | hb_pc_scene_ext particle_system.rt：emitter 选项默认全表、useCpu 决策、tex 尺寸、spawn/prewarm 计划、packers、graph 归一、CPU life step/sort keys；GPU sim/upload BLOCKED（framework CPU 粒子模拟另在 components 行） |
| scene/renderer | 21 | 6778 | 21 | 25 | 语义抄入（子面） | hb_pc_renderer frame pass 序/layer composition/mesh-instance sort/shadow 组织/env-planar 选择；forward 执行归 bob，shadow/envAtlas 烘焙/planar RT/culler/picker blocked，fast 帧非验收 |
| scene/shader-lib | 558 | 29948 | 572 | 16 | 语义抄入（子面） | chunk 名登记 237（双语 230/GLSL-only 2/WGSL-only 5，hb_pc_material）；body 转写（hb_pc_graphics，OCaml 校验器逐字节比对 bad=0）：scene GLSL 170/170（158 非空+12 空钩子）、scene WGSL 173/173（161 非空+12 空钩子，173/173/12/0 清零）、device header 14/14；preprocessor（#if/#define/count）+ runtime_chunks 生成安装已落文本装配面；残余：feature collection（shadow/area/local/directional/particle/gsplat，GLSL+WGSL 各 7）body 未转写（含 litShadowMainPS），不在上述台账口径内不冒充清零；shader 编译 blocked，装配 ≠ 编译 |
| scene/skybox | 3 | 536 | 3 | 3 | 语义抄入（子面） | envAtlas/skyboxIntensity/box 投影解析与源选择已落（welcome 0.25/car 2.6 两例接声明）；atlas 真采样残差（ENV_IBL_GUARD），skybox 旋转矩阵本体未做 |

## 残余与下一步口径

- 本轮复算只改台账口径与过期计数，不新抄代码：状态
  升级逐项有落点文件 + 本轮实跑 selftest 为据；任何
  「抄完/覆盖率」汇报仍须逐模块落点+自测，语义子面
  不升级为整模块完成，形态落地不升级为已抄，执行
  blocked 不因语义抄入而出清。未抄 0 只表示 55 模块
  均有落点或 blocked 登记，不表示抄完。
- 大残余面（按模块行数序，仅排优先级不算完成率）：
  framework/components 各 kind 执行面（UI/音频/sprite/
  gsplat streaming，物理/粒子仅 CPU 子集）、
  platform/graphics GPU 执行接 hb_gpu、scene/shader-lib
  feature collection body（GLSL+WGSL 各 7）+ shader 编译、
  extras/effects 其余 effect 参数面、framework/parsers
  抓取与 GPU 资源面、scene/gsplat+gsplat-unified GPU/
  streaming、extras/gizmo 对齐、examples 17/20 未映射。
  platform/input、xr、sound、font/i18n、extras/input、
  mini-stats、net、deprecated 维持 blocked（9），
  除非用户改口径。
- 参考仓稀疏残余：scripts/esm（camera-controls、
  planar-renderer、first-person-controller、vat 等）与
  examples/assets 未在本地，清点数不含之；补检出后用
  pc_ledger.ml 复跑并更新本表。
- bob traced 仍是唯一验收真相；本台账的语义/形态证据
  多为 CPU 探针与 fast/GPU 帧，永不进 preview/相似度/
  verify。

## 未抄 22 模块认领落地登记（2026-12-31，线4/线5）

前轮未抄 22 按台账表序对半分：前 11 个（(root) index、
extras/(root)、extras/debug、extras/exporters、
extras/grid、extras/probe-volume、extras/renderers、
extras/voxel、framework/bundle、framework/features、
framework/graphics）归线4，落 `crates/hb_pc_extras/`
（24cb689/3e224b1，接线 7a92a7f，selftest 132），登记
`docs/PC_CLAIM_LINE4.md`；后 11 个（framework/gsplat、
framework/input、framework/lightmapper、scene/animation、
scene/batching、scene/compress、scene/features、
scene/gsplat、scene/gsplat-unified、scene/immediate、
scene/particle-system）归线5，落 `crates/hb_pc_scene_ext/`
（178495a→ae2e012，接线 5a28ee7，selftest 106），登记
`docs/PC_CLAIM_LINE5.md`。本轮复算已按落点 + 实跑
selftest 将 22 模块全部升语义抄入（子面）入上表；
认领/落地 ≠ 整模块抄完，形态落地不计已抄，执行
blocked 不出清，bob traced 唯一验收。
