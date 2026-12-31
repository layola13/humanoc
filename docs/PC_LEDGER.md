# PlayCanvas 全量清单台账（线7复算，playcanvas 分支）

2026-12-31 复算，基线 HEAD `92399cb`（前轮 `4d26b2d`）。
对象：本地只读参考
`~/workspace/refs/playcanvas`（PLAYCANVAS_EVAL 登记
c76b6ff / 2.26.0-beta.5，浅克隆+稀疏检出）。清点工具
`tools/pc_ledger.ml`（OCaml，只读文本计数，不执行/不导入/
不构建上游代码）本轮复跑：

```
ocaml tools/pc_ledger.ml src      ~/workspace/refs/playcanvas/src
ocaml tools/pc_ledger.ml examples ~/workspace/refs/playcanvas/examples/src/examples
```

上游总量与首版台账逐数一致（1434 文件 / 283817 行 /
export 2860 / class 959；examples 88 文件，见
PC_EXAMPLES.md）。变化在本地侧：首版落笔时（7e6711e）
「已抄 0」已过期——七个 `hb_pc_*` crate 已落地并接线
hb_cli selftest（cff89fa），welcome/car 两例已真接框架面
（4d26b2d，PC_DEMOS.md）。本轮逐 crate 实数文件/行数、
实跑 hb_cli selftest、对照各 PC_*.md 残余节重定状态。
4d26b2d→92399cb 增量：framework typed 行残余 15→0
（23/23 kind）、graphics GLSL chunk body 94→170/170、
material 落 bob mat() 片段+map 名落地、两例共享 World
（同一 HumanApp，welcome alive53/car alive240）、未抄
22 模块线4/线5 认领（认领≠已抄，见文末）。守卫本轮
实跑：gpu_truth_guard 自测修红后 5/5、真仓 ok
（preview_png=297、violations=0），env_ibl_probe 自测
29/真仓 25 ok；fast/GPU 帧不进 preview/台账。

## 口径（不注水）

- **语义抄入（子面）** = 该模块某个子面已按 PlayCanvas
  语义在 `hb_pc_*` Rattle 重实现，有落点文件 + selftest
  探针。**不等于整模块抄完**：模块总行数不是落地行数，
  残余逐行登记，禁止按模块行数算完成率/覆盖率。
  执行面 blocked 的（graphics Null 后端、post 无 GPU、
  material chunk_plan `executed=false` 等）在状态里点名，
  语义抄入永不冒充已执行/已渲染。
- **形态落地（未抄）** = 子面以 PC 形态在自有 crate
  （hb_gpu/hb_gizmos 等）落地，无语义抄码落点。
- **未抄** = 无落点。**blocked** = 浏览器/DOM/WebAudio/
  XR/物理 wasm/UI 等本仓无面或铁律排除，登记不冒充。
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
- 复算时他线在建未提交文件（如 hb_pc_graphics 新增
  chunk_bodies_*）不计数、不预支，提交后再复算入账。

## 本地落点实数（HEAD 92399cb，本轮实测）

`ocaml tools/build.ml hb_cli build/hb_cli_ledger7b` 构建
（`--unproved`，预编译 std .rti）后 `./build/hb_cli_ledger7b
selftest` 全绿，hb_pc_* 七行实数如下。行数 = crate 内
全部 `.rt` 文本行（含 selftest/main），单文件均 ≤1000。

| crate | .rt 文件 | 行 | selftest 实跑 | 上游面 / 文档 |
|---|---:|---:|---:|---|
| hb_pc_core | 24 | 7329 | 115 | core/math+shape+core 纯逻辑；PC_CORE.md |
| hb_pc_graphics | 29 | 14970 | 214 | platform/graphics 抽象面（Null，执行 blocked）+ GLSL chunk body 170/170（158 非空+12 空钩子）；PC_GRAPHICS.md |
| hb_pc_material | 9 | 5007 | 70 | scene/materials 参数/值/options/env + chunk 登记 237 名 + bob mat() 片段/map 名落地（exact-or-loud）；PC_MATERIAL.md |
| hb_pc_renderer | 9 | 3795 | 51 | scene/renderer+lighting+composition 组织面；PC_RENDERER.md |
| hb_pc_framework | 44 | 13770 | 944 | framework app/entity/组件系统（23/23 kind typed 行，残余 0；执行面 blocked 逐 kind 登记）+ 共享 World with_systems_on/adopt_entity；PC_FRAMEWORK.md |
| hb_pc_asset | 19 | 10758 | 507 | framework/asset+handlers 注册面+parsers glTF 解码；PC_ASSET.md |
| hb_pc_post | 6 | 1559 | 63 | extras/render-passes CameraFrame 链 + effects 参数/计划面（无 GPU 执行）；PC_POST.md |

两例接线（PC_DEMOS.md）：welcome main.rt 975 行、car
main.rt 999 行，真调用 hb_pc_* 校验/声明面并注册进
PcApp 同一 HumanApp/World（welcome alive53、car
alive240，host 探针 welcome75/car196），Extract
等价 welcome 56 / car 246 语义行不变；接线 ≠ 执行，
资产抓取/script 执行/planar/LTC/PCF/post GPU 仍 blocked。

## 总量（上游，复跑一致）

| 面 | 文件 | 行 | export-lines | class-decls |
|---|---:|---:|---:|---:|
| src 全量 | 1434 | 283817 | 2860 | 959 |

模块状态计数（55 模块，只数个数不折行数）：
语义抄入（子面）21、形态落地（未抄）2、未抄 22、
blocked 10。首版口径（已抄 0 / 形态 16 / 未抄 28 /
blocked 11）作废：platform/graphics 由 blocked 改
「抽象面语义抄入、GPU 执行 blocked」，其余升级均有
hb_pc_* 落点 + selftest 为据，逐行见下表。

顶层分布：core 57 文件/14178 行、deprecated 1/523、
extras 214/47156、framework 275/84756、platform
148/43862、scene 738/92902、src 根 index.js 1/440
（329 export 行，公开 API 总表）。

## 逐模块台账（55 模块，两级路径粒度）

| 模块 | 文件 | 行 | export | class | 状态 | 落点子面 / 残余 |
|---|---:|---:|---:|---:|---|---|
| (root) index.js | 1 | 440 | 329 | 0 | 未抄 | 公开 API 总表；无对应导出面 |
| core/(root) | 33 | 5332 | 58 | 34 | 语义抄入（子面） | hb_pc_core：event/tags/collections/path/uri/string/constants/hash/guid/read-stream/tracing/debug；残余 platform/wasm-module/zip/block-allocator/preprocessor/core/time/secure-context（PC_CORE 残余节） |
| core/math | 17 | 7269 | 20 | 20 | 语义抄入（子面） | hb_pc_core scalar/vec/quat/mat3/mat4/color/curve/random/packing/kernel，f64/角度度/列主序；blue-noise 内嵌资产 blocked 不伪造；与 hb_math 互转桥未做 |
| core/shape | 7 | 1577 | 7 | 9 | 语义抄入（子面） | hb_pc_core shape.rt：Ray/Plane/BoundingSphere/Box/OrientedBox/Frustum/Tri 求交，怪癖钉住 |
| deprecated/(root) | 1 | 523 | 75 | 1 | blocked | 废弃别名面，铁律不抄废弃 API |
| extras/(root) | 1 | 123 | 70 | 1 | 未抄 | extras 导出总表 |
| extras/debug | 1 | 318 | 1 | 1 | 未抄 | — |
| extras/effects | 120 | 15641 | 120 | 38 | 语义抄入（子面） | hb_pc_post：taa/bloom/volumetric-fog/ssao 参数+pass 计划（Halton jitter/历史 ping-pong、bloom mip 链+软膝、fog 三 pass）；fringing/cas/dof/grading/colorLUT/vignette 仅 enable 保序；无 GPU 执行，其余 effect 未抄 |
| extras/exporters | 3 | 2128 | 3 | 5 | 未抄 | hb_cli playcanvas-project 是反向导出（humanoc→PC 工程），非此面 |
| extras/gizmo | 42 | 12380 | 61 | 42 | 形态落地（未抄） | hb_gizmos transform gizmo（Bevy 系）；PC gizmo 面未对齐 |
| extras/grid | 2 | 1097 | 5 | 1 | 未抄 | — |
| extras/input | 14 | 2259 | 16 | 18 | blocked | DOM 输入设备面 |
| extras/mini-stats | 7 | 1628 | 7 | 7 | blocked | DOM UI 统计面 |
| extras/probe-volume | 5 | 3665 | 6 | 2 | 未抄 | env IBL 是全局面，非 probe volume |
| extras/render-passes | 12 | 3673 | 27 | 11 | 语义抄入（子面） | hb_pc_post CameraFrame 阶段序/compose 槽/内置注册序/链构建，两例已接声明；GPU 执行 blocked |
| extras/renderers | 6 | 3629 | 6 | 5 | 未抄 | planar renderer 在上游 scripts/esm（本地无源，见残余），hb_gpu planar 是自有形态 |
| extras/voxel | 1 | 615 | 1 | 1 | 未抄 | — |
| framework/(root) | 11 | 4998 | 15 | 18 | 语义抄入（子面） | hb_pc_framework PcApp/root/Entity 侧表/系统注册/帧阶段序 + 共享 World（with_systems_on/new_on 建在调用方 HumanApp、adopt_entity，welcome/car 同 World 实证）；残余 canvas/device/assets/scene/input/XR/lightmapper/batcher/preload/loadScene 等归各线，runner-shell/typed-row side-table 残余登记 |
| framework/anim | 25 | 3754 | 54 | 23 | 语义抄入（子面） | hb_pc_framework anim typed 行+animationUpdate 相位/parameters/layers 数据面；stateGraph 加载/layer controller/轨道绑定未抄（AnimTrack 求值在 hb_pc_asset） |
| framework/asset | 7 | 2703 | 22 | 7 | 语义抄入（子面） | hb_pc_asset Asset/Registry/ListLoader 状态机+事件队列，两例已接登记；fetch/bundle/variants/localized 选择未接 |
| framework/bundle | 2 | 495 | 2 | 2 | 未抄 | — |
| framework/components | 77 | 41068 | 123 | 100 | 语义抄入（子面） | 23 kind 注册序+presence 全落；typed 行 23/23 kind（clone-key/property 列表逐字、默认值、loud 校验、clone 拷贝/entity-ref 重映射、active lists，残余 0）；物理/UI 交互/音频播放/粒子模拟/sprite 渲染/layout reflow/gsplat streaming 执行 blocked 登记，不冒充已执行 |
| framework/features | 3 | 80 | 4 | 0 | 未抄 | — |
| framework/font | 3 | 628 | 4 | 3 | blocked | text/UI 排除面 |
| framework/graphics | 4 | 1412 | 4 | 6 | 未抄 | picker/primitive-cache/scene-depth-reader 未抄 |
| framework/gsplat | 1 | 501 | 1 | 1 | 未抄 | — |
| framework/handlers | 34 | 5454 | 34 | 41 | 语义抄入（子面） | hb_pc_asset ResourceLoader handler 注册/缓存/请求去重+handler 清单；各类型 load/open/patch 真解析未接，Draco/WebP blocked |
| framework/i18n | 4 | 734 | 6 | 2 | blocked | UI 本地化面 |
| framework/input | 1 | 1245 | 1 | 5 | 未抄 | hb_input 自有面；PC input API 未对齐，DOM 设备部分 blocked |
| framework/lightmapper | 7 | 1581 | 7 | 10 | 未抄 | 烘焙光照贴图面；car 展厅烘焙图为资产残差 |
| framework/parsers | 59 | 8903 | 59 | 35 | 语义抄入（子面） | hb_pc_asset glTF JSON/GLB→描述符+accessor/primitive/skin/animation 字节级解码+AnimTrack 求值+skin 调色板 CPU（CarConcept 109 prims 实证）；外部 uri 抓取/data uri/Draco/meshopt/GPU 上传/generateNormals 本体 blocked 或未做 |
| framework/physics | 9 | 2473 | 16 | 13 | blocked | ammo wasm 刚体面；collision/rigidbody 仅数据行（framework/components 行），执行 blocked |
| framework/script | 7 | 1514 | 17 | 57 | 语义抄入（子面） | hb_pc_framework ScriptRegistry/属性 schema/实例生命周期/dispatch 序/clone entity-ref 重映射；JS 脚本运行时铁律排除，脚本资产加载/scriptsOrder 未抄 |
| framework/xr | 21 | 7213 | 45 | 23 | blocked | WebXR 设备面 |
| platform/graphics | 131 | 37432 | 469 | 161 | 语义抄入（子面，执行 blocked） | hb_pc_graphics 抽象面：constants/pixel-format 72/state/vertex-format/buffer/texture/render-target/shader 定义/device 记录/uniform std140/bind-group，唯一后端 Null（executed=false，BLOCKED_ITEMS 10 项）；真 GPU 在 hb_gpu 未接此面，draw/上传/编译/present 全 loud blocked |
| platform/input | 10 | 3889 | 155 | 13 | blocked | DOM mouse/touch/keyboard/gamepad 面 |
| platform/net | 1 | 732 | 1 | 1 | blocked | 浏览器网络面 |
| platform/sound | 6 | 1809 | 8 | 6 | blocked | WebAudio 面 |
| scene/(root) | 27 | 15390 | 262 | 46 | 语义抄入（子面） | camera/light/layer/constants/fog-params 子面经 hb_pc_renderer/material/post 声明与组织面落点；graph-node 变换数学归 hb_math/hb_scene，morph/skin/sprite/mesh-instance 真重建未抄 |
| scene/animation | 2 | 391 | 2 | 5 | 未抄 | AnimTrack 求值在 hb_pc_asset（parsers 面），scene/animation 类面未抄 |
| scene/batching | 4 | 1202 | 4 | 4 | 未抄 | render batcher 入组未做 |
| scene/composition | 2 | 865 | 2 | 2 | 语义抄入（子面） | hb_pc_renderer layer.rt：sublayer 组合/render action 生成/clear 规则/五 sort mode（CUSTOM 回调 loud）；真渲染执行归 bob/hb_gpu |
| scene/compress | 2 | 141 | 2 | 2 | 未抄 | 纹理压缩面 |
| scene/features | 10 | 544 | 23 | 1 | 未抄 | — |
| scene/geometry | 13 | 1791 | 13 | 13 | 形态落地（未抄） | RoundedBoxGeometry 等原语子面 hb_geometry/gen.ml 真几何；Geometry 类面未抄 |
| scene/graphics | 17 | 4190 | 17 | 20 | 语义抄入（子面） | 仅 env-lighting 布局/源选择（hb_pc_renderer env_planar.rt）；fisheye/frame-pass grab/light-cube/lightmap-cache/noise/post-effect 类面未抄 |
| scene/gsplat | 15 | 4742 | 15 | 20 | 未抄 | gaussian splat 面 |
| scene/gsplat-unified | 34 | 14925 | 35 | 41 | 未抄 | 同上，统一渲染面 |
| scene/immediate | 4 | 757 | 4 | 6 | 未抄 | immediate 绘制面 |
| scene/lighting | 6 | 2162 | 6 | 13 | 语义抄入（子面） | hb_pc_renderer LightingParams/atlas 分槽/world clusters/shadow cascade 组织面 + area LTC 形态（sizeY 全链）；lights-buffer GPU 布局/cascade 拟合/VSM blur blocked |
| scene/materials | 16 | 6718 | 16 | 15 | 语义抄入（子面） | hb_pc_material：279 参数注册表（removed 23 loud 拒）/typed 值面（两例 9+ 材质字面量经 registry-checked setter 物化）/options 派生/env 解析/chunk 名计划（executed=false）+ StandardMaterialValues→bob mat() 片段 exact-or-loud + map 名落地（diffuse/gloss/clearCoat，其余 map 槽按名 loud 拒）；vertexColorGamma/bumpiness 无 typed 槽 loud 登记，其余参数无 typed 槽、序列化/uniform 上传/lit-shader 组装未做，iridescence 无 bob 轴 blocked |
| scene/particle-system | 4 | 1822 | 4 | 4 | 未抄 | — |
| scene/renderer | 21 | 6778 | 21 | 25 | 语义抄入（子面） | hb_pc_renderer frame pass 序/layer composition/mesh-instance sort/shadow 组织/env-planar 选择；forward 执行归 bob，shadow/envAtlas 烘焙/planar RT/culler/picker blocked，fast 帧非验收 |
| scene/shader-lib | 558 | 29948 | 572 | 16 | 语义抄入（子面） | chunk 名登记 237（双语 230/GLSL-only 2/WGSL-only 5，hb_pc_material）；GLSL body 转写 170/170 manifest（158 非空+12 上游空钩子，hb_pc_graphics，残余 76 前后两半各 38 条均落地），scene GLSL 未转写 0 名；WGSL/device header body 与运行时生成 chunk 全未转写，条件预处理未落地，shader 编译 blocked |
| scene/skybox | 3 | 536 | 3 | 3 | 语义抄入（子面） | envAtlas/skyboxIntensity/box 投影解析与源选择已落（welcome 0.25/car 2.6 两例接声明）；atlas 真采样残差（ENV_IBL_GUARD），skybox 旋转矩阵本体未做 |

## 残余与下一步口径

- 本轮复算只改台账口径与过期计数，不新抄代码：状态
  升级逐项有落点文件 + 本轮实跑 selftest 为据；任何
  「抄完/覆盖率」汇报仍须逐模块落点+自测，语义子面
  不升级为整模块完成，形态落地不升级为已抄，执行
  blocked 不因语义抄入而出清。
- 大残余面（按模块行数序，仅排优先级不算完成率）：
  未抄 22 模块（线4/线5 已认领、未落地）、
  framework/components 各 kind 执行面（物理/UI/音频/
  粒子/sprite/gsplat）、platform/graphics GPU 执行接
  hb_gpu、scene/shader-lib
  WGSL/device header body + 运行时生成 chunk、extras/effects 其余 effect
  参数面、framework/parsers 抓取与 GPU 资源面、
  scene/gsplat+gsplat-unified、extras/gizmo 对齐。
  platform/input、xr、physics、sound、font/i18n  维持 blocked，除非用户改口径。
- 参考仓稀疏残余：scripts/esm（camera-controls、
  planar-renderer、first-person-controller、vat 等）与
  examples/assets 未在本地，清点数不含之；补检出后用
  pc_ledger.ml 复跑并更新本表。
- bob traced 仍是唯一验收真相；本台账的语义/形态证据
  多为 CPU 探针与 fast/GPU 帧，永不进 preview/相似度/
  verify。

## 未抄 22 模块认领（2026-12-31，线4/线5对半分）

按上表序：前 11 个（(root) index、extras/(root)、
extras/debug、extras/exporters、extras/grid、
extras/probe-volume、extras/renderers、extras/voxel、
framework/bundle、framework/features、framework/graphics）
归线4，落点 `crates/hb_pc_extras/`，登记
`docs/PC_CLAIM_LINE4.md`；后 11 个归线5，登记
`docs/PC_CLAIM_LINE5.md`。认领 ≠ 已抄：状态升级仍须
逐模块落点文件 + selftest 实跑为据，形态落地不计已抄。
