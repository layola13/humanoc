# PlayCanvas 全量清单台账（线8，playcanvas 分支）

2026-12-31。对象：本地只读参考 `~/workspace/refs/playcanvas`
（PLAYCANVAS_EVAL 登记 c76b6ff / 2.26.0-beta.5，浅克隆+稀疏检出）。
清点工具 `tools/pc_ledger.ml`（OCaml，只读文本计数，不执行/
不导入/不构建上游代码）：

```
ocaml tools/pc_ledger.ml src      ~/workspace/refs/playcanvas/src
ocaml tools/pc_ledger.ml examples ~/workspace/refs/playcanvas/examples/src/examples
```

## 口径（不注水）

- **已抄** = PlayCanvas 源码逐行/语义 1:1 抄入 Rattle 并可指认
  落点文件。**当前 0 个模块、0 行。** 本分支至今做的是
  PlayCanvas *形态*（planar 反射、envAtlas IBL、体积雾、area
  灯、CameraFrame 式 pass）在 hb_gpu/hb_volumetric_fog 等自有
  代码里落地，形态 ≠ 抄码，永不计入已抄。
- **形态落地（未抄）** = 该模块的某个子面已以 PC 形态在自有
  crate 落地并有探针/帧证据；模块总行数**不是**落地行数，
  落地子面与残余逐行登记，禁止按模块行数算完成率。
- **未抄** = 无落点。**blocked** = 浏览器/DOM/WebAudio/XR/
  物理 wasm/UI 等本仓无面或铁律排除，登记不冒充。
- 行数 = 文本行（工具逐行读）；export-lines = 行首 `export`
  行数、class-decls = `class` 声明行数，均为 API 面近似清点，
  不是精确符号数。src 内全部 1434 文件均为 `.js`（shader
  chunk 亦为 JS 模板串），无二进制文件。
- 稀疏检出残余：参考仓无 `scripts/`（CameraControls/
  PlanarRenderer 等 esm 脚本源不在本地）、无
  `examples/assets/`、examples 只有 camera-frame+demos 两类
  （见 PC_EXAMPLES.md）。本台账的「全量」= 本地检出的全量，
  上游其余 examples/scripts 未清点，登记为残余不冒充全仓。

## 总量

| 面 | 文件 | 行 | export-lines | class-decls |
|---|---:|---:|---:|---:|
| src 全量 | 1434 | 283817 | 2860 | 959 |
| 已抄 | 0 | 0 | — | — |
| 形态落地（未抄，16 模块） | — | 165412（模块总量，非落地量） | — | — |
| 未抄（28 模块） | — | 59085 | — | — |
| blocked（11 模块） | — | 59320 | — | — |

顶层分布：core 57 文件/14178 行、deprecated 1/523、
extras 214/47156、framework 275/84756、platform 148/43862、
scene 738/92902、src 根 index.js 1/440（329 export 行，
公开 API 总表）。依赖层级 core→platform→scene→framework
（上游 AGENTS 登记），抄码顺序应自 core 起，platform 设备面
blocked 先行登记。

## 逐模块台账（55 模块，两级路径粒度）

| 模块 | 文件 | 行 | export | class | 状态 | 落点子面 / 残余 |
|---|---:|---:|---:|---:|---|---|
| (root) index.js | 1 | 440 | 329 | 0 | 未抄 | 公开 API 总表；无对应导出面 |
| core/(root) | 33 | 5332 | 58 | 34 | 未抄 | event/guid/hash/pool 等；wasm-module/zip 子面 blocked（无 wasm 面） |
| core/math | 17 | 7269 | 20 | 20 | 形态落地（未抄） | hb_math 有等价向量/矩阵/四元数（Bevy 系，非 PC 抄码）；PC math API 形态未对齐 |
| core/shape | 7 | 1577 | 7 | 9 | 未抄 | hb_geometry 有几何原语，非 shape 求交面 |
| deprecated/(root) | 1 | 523 | 75 | 1 | blocked | 废弃别名面，铁律不抄废弃 API |
| extras/(root) | 1 | 123 | 70 | 1 | 未抄 | extras 导出总表 |
| extras/debug | 1 | 318 | 1 | 1 | 未抄 | — |
| extras/effects | 120 | 15641 | 120 | 38 | 形态落地（未抄） | bloom 标量面真通（bob/hb_post_process）；其余 post effect 未抄 |
| extras/exporters | 3 | 2128 | 3 | 5 | 未抄 | hb_cli playcanvas-project 是反向导出（humanoc→PC 工程），非此面 |
| extras/gizmo | 42 | 12380 | 61 | 42 | 形态落地（未抄） | hb_gizmos transform gizmo（Bevy 系）；PC gizmo 面未对齐 |
| extras/grid | 2 | 1097 | 5 | 1 | 未抄 | — |
| extras/input | 14 | 2259 | 16 | 18 | blocked | DOM 输入设备面 |
| extras/mini-stats | 7 | 1628 | 7 | 7 | blocked | DOM UI 统计面 |
| extras/probe-volume | 5 | 3665 | 6 | 2 | 未抄 | env IBL 是全局面，非 probe volume |
| extras/render-passes | 12 | 3673 | 27 | 11 | 形态落地（未抄） | CameraFrame 式 pass 链形态在 hb_gpu（fog/planar/env/ssao/ssr）+ hb_pc_post chain 参数/顺序面（7e6711e，线7）；PC RenderPass 类面未抄 |
| extras/renderers | 6 | 3629 | 6 | 5 | 未抄 | planar renderer 在上游 scripts/esm（本地无源，见残余），hb_gpu planar 是自有形态 |
| extras/voxel | 1 | 615 | 1 | 1 | 未抄 | — |
| framework/(root) | 11 | 4998 | 15 | 18 | 形态落地（未抄） | AppBase/AppOptions/Entity 形态对应 hb_app+hb_ecs host；PC App API 未抄 |
| framework/anim | 25 | 3754 | 54 | 23 | 未抄 | hb_anim 是自有 rig/clip 面，非 PC anim 状态机 |
| framework/asset | 7 | 2703 | 22 | 7 | 形态落地（未抄） | hb_asset store/loader 形态；AssetListLoader 语义未对齐 |
| framework/bundle | 2 | 495 | 2 | 2 | 未抄 | — |
| framework/components | 77 | 41068 | 123 | 100 | 形态落地（未抄） | 仅 camera/light/render/script 四组件子面有 host spawn 形态（welcome/car/shafts 用面）；其余组件（anim/collision/rigid/element/sprite/sound/gsplat 等）未抄，物理/音频/UI 组件 blocked |
| framework/features | 3 | 80 | 4 | 0 | 未抄 | — |
| framework/font | 3 | 628 | 4 | 3 | blocked | text/UI 排除面 |
| framework/graphics | 4 | 1412 | 4 | 6 | 未抄 | — |
| framework/gsplat | 1 | 501 | 1 | 1 | 未抄 | — |
| framework/handlers | 34 | 5454 | 34 | 41 | 形态落地（未抄） | texture/json/container handler 子面对应 hb_asset/hb_gltf；Draco/WebP handler 面 blocked（bob 大声拒绝，PLAYCANVAS_EVAL 登记） |
| framework/i18n | 4 | 734 | 6 | 2 | blocked | UI 本地化面 |
| framework/input | 1 | 1245 | 1 | 5 | 未抄 | hb_input 自有面；PC input API 未对齐，DOM 设备部分 blocked |
| framework/lightmapper | 7 | 1581 | 7 | 10 | 未抄 | 烘焙光照贴图面；car 展厅烘焙图为资产残差 |
| framework/parsers | 59 | 8903 | 59 | 35 | 形态落地（未抄） | glTF 解析子面 hb_gltf 真载（Khronos 原版 109 节点实证）；Draco/WebP/iridescence 面 blocked/残差 |
| framework/physics | 9 | 2473 | 16 | 13 | blocked | ammo wasm 刚体面；welcome/car 不需要（PLAYCANVAS_EVAL） |
| framework/script | 7 | 1514 | 17 | 57 | 未抄 | ScriptComponent 形态仅 host 注册子面；JS 脚本运行时铁律排除 |
| framework/xr | 21 | 7213 | 45 | 23 | blocked | WebXR 设备面 |
| platform/graphics | 131 | 37432 | 469 | 161 | blocked | WebGL2/WebGPU GraphicsDevice 面；hb_gpu 是自有 Vulkan 薄绑定，非抄码、非等价 |
| platform/input | 10 | 3889 | 155 | 13 | blocked | DOM mouse/touch/keyboard/gamepad 面 |
| platform/net | 1 | 732 | 1 | 1 | blocked | 浏览器网络面 |
| platform/sound | 6 | 1809 | 8 | 6 | blocked | WebAudio 面 |
| scene/(root) | 27 | 15390 | 262 | 46 | 形态落地（未抄） | camera/light/layer/mesh-instance/scene/fog-params 子面有 Extract+hb_gpu 形态；graph-node/morph/skin/sprite 等未抄 |
| scene/animation | 2 | 391 | 2 | 5 | 未抄 | — |
| scene/batching | 4 | 1202 | 4 | 4 | 未抄 | — |
| scene/composition | 2 | 865 | 2 | 2 | 未抄 | layer composition 子面仅 LAYERID_WORLD/UI 常量用面 |
| scene/compress | 2 | 141 | 2 | 2 | 未抄 | 纹理压缩面 |
| scene/features | 10 | 544 | 23 | 1 | 未抄 | — |
| scene/geometry | 13 | 1791 | 13 | 13 | 形态落地（未抄） | RoundedBoxGeometry 等原语子面 hb_geometry/gen.ml 真几何；Geometry 类面未抄 |
| scene/graphics | 17 | 4190 | 17 | 20 | 未抄 | render-target/texture 形态在 hb_gpu 自有面，未对齐 PC 类面 |
| scene/gsplat | 15 | 4742 | 15 | 20 | 未抄 | gaussian splat 面 |
| scene/gsplat-unified | 34 | 14925 | 35 | 41 | 未抄 | 同上，统一渲染面 |
| scene/immediate | 4 | 757 | 4 | 6 | 未抄 | immediate 绘制面 |
| scene/lighting | 6 | 2162 | 6 | 13 | 形态落地（未抄） | area LTC/area-light-luts 子面：area 灯 sizeY 全链+LUT 资产用面已落；LTC 形状高光近似残差 |
| scene/materials | 16 | 6718 | 16 | 15 | 形态落地（未抄） | StandardMaterial 通道子面 mat= 数值轴+playcanvas 导出映射；iridescence 无轴 blocked、shader material 未抄 |
| scene/particle-system | 4 | 1822 | 4 | 4 | 未抄 | — |
| scene/renderer | 21 | 6778 | 21 | 25 | 形态落地（未抄） | planar 反射/体积雾/阴影 atlas 形态 hb_gpu+hb_volumetric_fog；forward renderer 类面未抄，fast 帧非验收 |
| scene/shader-lib | 558 | 29948 | 572 | 16 | 形态落地（未抄） | 仅 fog/env/planar/bloom 相关 chunk 语义以自有 SPIR-V/raymarch 形态落地，558 chunk 绝大多数未抄；GLSL/WGSL 双份 |
| scene/skybox | 3 | 536 | 3 | 3 | 形态落地（未抄） | envAtlas RGBP+skyboxIntensity+box-projection 声明面已落（welcome 0.25/car 2.6）；atlas 真采样残差（ENV_IBL_GUARD） |

## 残余与下一步口径

- 已抄 0 是本台账落笔时（HEAD 7e6711e）真值；同期其他线
  hb_pc_asset/core/framework/graphics/material/renderer
  在建未提交，不计数、不预支。任何「抄完/覆盖率」汇报必须
  先有逐模块落点文件+自测，再改本台账状态，形态落地不
  升级为已抄。
- 抄码若启动：顺序 core/math→core/(root)→scene/(root)+
  materials/lighting→framework/components 四组件子面；
  platform/graphics、xr、physics、sound、input 设备面维持
  blocked，除非用户改口径。
- 参考仓稀疏残余：scripts/esm（camera-controls、
  planar-renderer、first-person-controller、vat 等）与
  examples/assets 未在本地，清点数不含之；补检出后用
  pc_ledger.ml 复跑并更新本表。
- bob traced 仍是唯一验收真相；本台账的形态落地证据多为
  fast/GPU 帧与 CPU 探针，永不进 preview/相似度/verify。
