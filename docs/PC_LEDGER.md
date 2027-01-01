# PlayCanvas 全量清单台账（线7复算，playcanvas 分支）

## 2027-01-01 复算（线7，本节取代下文旧基线计数）

快照：本地 HEAD `f08d5d3`、origin/playcanvas tip
`9a85495`，merge-base `f05cb4b`，分叉本地 14 /
远端 13。两树用 `git archive` 导出实数（不碰工作树
hb_pc_graphics WIP，WIP 不计数、不预支；db53089
台账复算对远端 tip 已过期，本节为其后继复算）。
**两树未合并，下列分口径报，禁止把两树独有项拼成
「当前树已具备」**：真本地独有 = hb_gpu SPIR-V 消费
门 `738ff95` + 本台账线；真远端独有 = feature
shadow/area + particle/gsplat body + examples
#4/#5 建例。其余 renderer/framework/post/spirv 等
两树 crate 树逐文件一致（导出 diff 实证，仅
hb_gpu 消费门文件与 hb_pc_graphics feature 文件
不同），等价提交不重复计数。rebase/推送归协调者，
本线只提交不推送。

模块状态不变：**55 = 语义抄入（子面）44 / 形态
落地（未抄）2 / 未抄 0 / blocked 9**。未抄 0 ≠
抄完：44 均为子面，执行 blocked 一项未因本轮
深化出清。数字不跨类/跨线求和，不给完成率。

crate 实数（本地 / 远端，.rt 文件 / 行 / selftest
提交实跑数，逐 crate 报不求和）：

| crate | 本地 | 远端 | selftest |
|---|---|---|---:|
| hb_pc_core | 24 / 7329 | 同左 | 115 |
| hb_pc_graphics | 51 / 28418 | 67 / 36549 | 本地 314 / 远端 334 |
| hb_pc_material | 10 / 5447 | 同左 | 83 |
| hb_pc_renderer | 13 / 6816 | 同左 | 81（51→81，CPU 执行计划层 79d1106） |
| hb_pc_framework | 47 / 16019 | 同左 | 1010（981→1010，球-球接触/睡眠/script 生命周期 0f1d737） |
| hb_pc_asset | 19 / 10758 | 同左 | 507 |
| hb_pc_post | 9 / 3652 | 同左 | 113（63→113，exec-plan/uniforms/CPU 参考 c641937，executed=false） |
| hb_pc_extras | 16 / 4853 | 同左 | 162 |
| hb_pc_scene_ext | 16 / 6483 | 同左 | 106 |
| hb_pc_spirv | 14 / 4331 | 12 / 3671 | 本地 153 / 远端 120（emitter 核心等价 + 本地 contract guard f08d5d3） |

feature chunk body：远端已清零——shadow 8/8 +
areaLight 2/2（GLSL/WGSL 各一份，20 条）+
localShadow 2/1 + directionalShadow 1/1 +
directionalPcss 1/1（7 条）+ particle 41/41
（82 条）+ gsplat 25/26（51 条），逐 collection
台账未转写 0、OCaml 校验器逐字节 bad=0；上游
WGSL 无 shadowPCSSPS loud unknown 不冒充，
gsplat compute 源与 gsplatUser hook 非 collection
成员 loud 登记。**本地已提交树只有
local/directional/pcss 7 条**，shadow/area/
particle/gsplat 在本地是未提交 WIP（与远端多为
逐字节同），提交/rebase 前本地口径不清零。
转写清零 ≠ 编译/执行：shader 编译仍 blocked。

SPIR-V：emitter 核心两树均有（builder/validator/
disasm，SwiftShader vkCreateShaderModule+pipeline
返回 0，PC_SPIRV.md），本地另有 compile-face
contract guard（f08d5d3，lower_assembled 三阶段
GLSL/WGSL 全 blocked、ready 正路径无 frontend
不可达、伪造 ready/executed 负探针）；hb_gpu 消费门仅本地
（`738ff95`，spirv_consume 严格词流校验 +
HAND_MODULES 23 手写模块 + --spirv-module 真
vkCreateShaderModule 最小对，hb_gpu selftest
646→717）。残余：emitter 词流尚未被消费门
消费/比对、GLSL/WGSL→SPIR-V lowering 未做
（compile_*_to_spirv loud blocked）、无
spirv-val 类型检查、SPIR-V>1.0 create 被
Vulkan 1.0 pin 挡、extension opcode>332 loud
不支持。emitter+消费门 ≠ shader 编译出清，
Shader.ready 仍 false。

examples：远端已建 **5/20**（welcome/car/shafts/
anti-aliasing/taa），本地已提交 4/20（缺
anti-aliasing，其文件在工作树已暂存未提交，
不计数）；合并后口径 5/20、未建 15/20。
anti-aliasing 相似度 86±5（37/24/25）、taa
89±5（36/27/26），**两例均未达 90，如实登记
未完成**，不因建例/verify ok 冒充达标；150 帧
verify 交 Action。认领行（#6/#7 等他线）以
PC_EXAMPLES.md 为准，本节不覆盖；远端
PC_EXAMPLES.md 残留一处冲突标记行（`>>>>>>>`
29f0d1b）登记待协调者清理，本线不碰他线暂存。

blocked 总表逐项出清条件（下文总表同口径，
本轮状态更新）：shader 编译——lowering 真编译
装配源 + 坏源负向探针 + hb_gpu 真执行，emitter/
消费门/Mesa oracle 均不出清；GPU 执行——
hb_pc_graphics Null 后端 BLOCKED_ITEMS 10 项，
hb_gpu 接线定版 + 逐项真执行/负向探针；feature
body——远端已清零，本地待 rebase 后复算入账
（出清仅指转写面）；Ammo——CPU 子集已扩
球-球接触/睡眠（0f1d737），island/joint/CCD/
非球接触/trigger/Ammo wasm 仍 blocked，
simulation_enabled 仍 false；GPU 粒子/gsplat
GPU·streaming·Worker/SOG——hb_gpu compute/上传
真执行；资产 fetch/Draco/WebP/meshopt——解码面
决策 + pinned fetch 逐例，禁代理冒充；exporters
活遍历/canvas/zip——活接线 + 面决策；post/
lightmapper/picker GPU——计划面已深化
（c641937 合同注册 6 项 executed_here 全
false，bloom/taa 无执行器 BLOCKED），真消费
对拍才出清；DOM/XR/WebAudio/UI/net 9 模块——
除非用户改口径；examples 未建 15/20（合并
口径）——逐例建例 + bob traced 对照 ≥90。
bob traced 唯一验收，fast/fastpl/GPU 帧永不进
preview/台账/相似度。

---

## 历史基线（2026-12-31，496dbce，下文计数已被上节取代）

2026-12-31 复算，基线 HEAD `496dbce`（实测导出
`717f93f`；其后 `8b45d35`/`496dbce` 仅 PC_EXAMPLES
线6/线7 认领行，crate 零变化；前轮 `5a28ee7`）。
对象：本地只读参考
`~/workspace/refs/playcanvas`（PLAYCANVAS_EVAL 登记
c76b6ff / 2.26.0-beta.5，浅克隆+稀疏检出）。清点工具
`tools/pc_ledger.ml`（OCaml，只读文本计数，不执行/不导入/
不构建上游代码）本轮复跑 src：上游总量与前轮逐数一致
（1434 文件 / 283817 行 / export 2860 / class 959；
examples 88 文件，见 PC_EXAMPLES.md）。

5a28ee7→496dbce 增量（逐提交核）：extras 深化
（f05cb4b，exporters 写侧纯逻辑/grid define 计划/
fw-graphics picker 生命周期，selftest 132→162，活遍历/
canvas/zip/GPU 仍 blocked）；graphics lit 程序装配
（c322086，LitAssemblyOptions→plan→assemble 完整
GLSL/WGSL VS/PS 文本，executed=false/validated=false/
compile_blocked=true，shadow pass loud 点名 feature
chunk）；shader 编译路径实测（4446c02，COMPILE_PATHS
注册表 + `tools/pc_glsl_probe.ml`，Mesa GLX 真编译
GLSL ES 仅作校验 oracle、不产 SPIR-V，glslang/glslc/
tint/naga/spirv-val 缺失，编译仍 blocked，详下
blocked 总表）；feature chunk local/directional/pcss
7 body 转写（717f93f，local_directional 台账 7/7/0/0，
上游 WGSL 无 shadowPCSSPS loud unknown 不冒充）；
examples 线6/线7 认领第4/5例（496dbce/8b45d35，
认领 ≠ 已建，仍 3/20）。本轮在 `717f93f` 干净导出
（git archive）实建 hb_cli 并实跑 selftest 全绿
（`--unproved`，预编译 std .rti），九 crate 数见下表；
复算时他线未提交 feature chunk WIP（shadow/area/
particle/gsplat body 等）不计数、不预支。模块状态
计数不变（44/2/0/9）：本轮全是已语义子面模块内深化，
无状态升级，执行 blocked 一项未出清。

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

## 本地落点实数（HEAD 717f93f 导出，本轮实测）

干净导出构建 hb_cli 后 `selftest` 全绿（exit 0），
hb_pc_* 九行实数如下。行数 = crate `src/` 内全部
`.rt` 文本行（含 selftest/main），单文件均 ≤1000
（最大 995）。truth_guard 本轮实跑：干净导出
`gpu_truth_guard.ml .` ok（preview_png=297、
violations=0）；`--selftest` 因 /tmp 被他线快照占满
（tmpfs 512M 100%，ENOSPC）本轮未跑成，登记不冒充
5/5，/tmp 释放后复跑。

| crate | .rt 文件 | 行 | selftest 实跑 | 上游面 / 文档 |
|---|---:|---:|---:|---|
| hb_pc_core | 24 | 7329 | 115 | core/math+shape+core 纯逻辑；PC_CORE.md |
| hb_pc_graphics | 51 | 28418 | 314 | platform/graphics 抽象面（Null，执行 blocked）+ chunk body：scene GLSL 170/170、scene WGSL 173/173、device header 14/14（均含上游空钩子）、feature local/directional/pcss 7/7 + preprocessor/runtime/lit 文本装配 + COMPILE_PATHS 编译路径注册表（编译 blocked）；feature shadow/area/particle/gsplat 未转写残余（WIP 不计）；PC_GRAPHICS.md |
| hb_pc_material | 10 | 5447 | 83 | scene/materials 参数/值/options/env + chunk 登记 237 名 + bob mat() 片段/map 名落地 + bob_fragment 解析 host 真消费（exact-or-loud）；PC_MATERIAL.md |
| hb_pc_renderer | 9 | 3795 | 51 | scene/renderer+lighting+composition 组织面；PC_RENDERER.md |
| hb_pc_framework | 47 | 15170 | 981 | framework app/entity/组件系统（23/23 kind typed 行，残余 0）+ 共享 World + CPU 粒子模拟/刚体步进子集（Ammo/GPU blocked）；PC_FRAMEWORK.md |
| hb_pc_asset | 19 | 10758 | 507 | framework/asset+handlers 注册面+parsers glTF 解码；PC_ASSET.md |
| hb_pc_post | 6 | 1559 | 63 | extras/render-passes CameraFrame 链 + effects 参数/计划面（无 GPU 执行）；PC_POST.md |
| hb_pc_extras | 16 | 4853 | 162 | 线4 前半 11 模块语义子面（root/extras index、debug、exporters 含写侧纯逻辑、grid define 计划、probe-volume、renderers、voxel、fw bundle/features/graphics picker 生命周期）；PC_CLAIM_LINE4.md |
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
examples 映射 3/20 已建例、17/20 未建（其中线6
anti-aliasing、线7 taa 已认领第4/5例，认领 ≠ 已建，
PC_EXAMPLES.md，冲突以他线认领行为准）。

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
| extras/exporters | 3 | 2128 | 3 | 5 | 语义抄入（子面） | hb_pc_extras exporters.rt + exporters_write.rt：映射表/calcTextureSize/GLB 容器字节/USDZ 文件 id 与材质表 + 写侧纯逻辑（collect 序/bufferView align 怪癖/writeCameras/通道拷贝决策/attachTexture offset-y 怪癖/标准材质省略表/skin joints 缺失 -1/skinVertices CPU 重归一，f05cb4b）；活场景遍历、canvas 纹理、USD 模板、zip 未抄，build(实体) BLOCKED（hb_cli playcanvas-project 是反向导出，非此面） |
| extras/gizmo | 42 | 12380 | 61 | 42 | 形态落地（未抄） | hb_gizmos transform gizmo（Bevy 系）；PC gizmo 面未对齐，不计已抄 |
| extras/grid | 2 | 1097 | 5 | 1 | 语义抄入（子面） | hb_pc_extras grid.rt：参数默认/钳制/uniform 与双实例计划 + contrast/depthDither/depthTest define 计划与 setter 目标（f05cb4b）；shader body 未转写，draw BLOCKED |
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
| framework/graphics | 4 | 1412 | 4 | 6 | 语义抄入（子面） | hb_pc_extras fw_graphics.rt：Picker 矩形/解码/NDC/计划 + 生命周期/async-error 规则、primitive-cache 面积表与缓存、depth 有效性 + depth-reader grow-only 目标/缓冲池/settle-infinity（f05cb4b）；RenderPassPicker/SceneDepthReader GPU 面 BLOCKED |
| framework/gsplat | 1 | 501 | 1 | 1 | 语义抄入（子面） | hb_pc_scene_ext gsplat_processor.rt：binding 解析、dst 校验、同资源 input 排除、defines SH_BANDS=0、includes/unique name/hash input、uniform 计划、parameter map；GPU processor 执行 BLOCKED |
| framework/handlers | 34 | 5454 | 34 | 41 | 语义抄入（子面） | hb_pc_asset ResourceLoader handler 注册/缓存/请求去重+handler 清单；各类型 load/open/patch 真解析未接，Draco/WebP blocked |
| framework/i18n | 4 | 734 | 6 | 2 | blocked | UI 本地化面 |
| framework/input | 1 | 1245 | 1 | 5 | 语义抄入（子面） | hb_pc_scene_ext element_input.rt：ElementInput 状态机/ElementMouseEvent/intersectLineQuad/hover-pressed-click-touch 序/camera-rect ray 数学；DOM/XR 事件执行 BLOCKED（hb_input 自有面另计） |
| framework/lightmapper | 7 | 1581 | 7 | 10 | 语义抄入（子面） | hb_pc_scene_ext lightmapper.rt：calculateLightmapSize 精确式/collectModels uv1 门/BakeLight 状态/虚拟光计数/gamma 分拆/shadow camera 拟合/denoise 15-tap 核；GPU bake BLOCKED |
| framework/parsers | 59 | 8903 | 59 | 35 | 语义抄入（子面） | hb_pc_asset glTF JSON/GLB→描述符+accessor/primitive/skin/animation 字节级解码+AnimTrack 求值+skin 调色板 CPU（CarConcept 109 prims 实证）；外部 uri 抓取/data uri/Draco/meshopt/GPU 上传/generateNormals 本体 blocked 或未做 |
| framework/physics | 9 | 2473 | 16 | 13 | 语义抄入（子面，执行 blocked） | hb_pc_framework physics_sim.rt：gravity 默认 (0,-9.81,0)/group-mask 过滤/body 类型 + CPU 刚体步进子集（半隐式积分、damping/factors、球 vs 静态 plane/AABB 接触）；球-球动-动接触 + Bullet sleeping 子集已落（0f1d737，framework 1010）；Ammo/Bullet wasm 求解器、capsule/compound/mesh 接触、joints、CCD、islands、trigger 全 BLOCKED 登记，simulation_enabled 仍 false，不冒充 |
| framework/script | 7 | 1514 | 17 | 57 | 语义抄入（子面） | hb_pc_framework ScriptRegistry/属性 schema/实例生命周期/dispatch 序/clone entity-ref 重映射；JS 脚本运行时铁律排除，脚本资产加载/scriptsOrder 未抄 |
| framework/xr | 21 | 7213 | 45 | 23 | blocked | WebXR 设备面 |
| platform/graphics | 131 | 37432 | 469 | 161 | 语义抄入（子面，执行 blocked） | hb_pc_graphics 抽象面：constants/pixel-format 72/state/vertex-format/buffer/texture/render-target/shader 定义/device 记录/uniform std140/bind-group + device header body 14/14 转写 + lit 程序文本装配（c322086）+ COMPILE_PATHS 编译路径注册表（4446c02），唯一后端 Null（executed=false，BLOCKED_ITEMS 10 项）；真 GPU 在 hb_gpu 未接此面，draw/上传/编译/present 全 loud blocked，Mesa 校验 oracle 不产 SPIR-V 不出清编译项 |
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
| scene/materials | 16 | 6718 | 16 | 15 | 语义抄入（子面） | hb_pc_material：279 参数注册表（removed 23 loud 拒）/typed 值面/options 派生/env 解析/chunk 名计划（executed=false）+ StandardMaterialValues→bob mat() 片段 exact-or-loud + map 名落地 + bob_fragment 解析、welcome/car host 真消费（颜色舍入/emissive 校准/拒绝面 loud，67e9639）；其余参数无 typed 槽、序列化/uniform 上传未做，lit-shader 文本装配已落 hb_pc_graphics（c322086，compile_blocked=true，装配 ≠ 编译/执行），iridescence 无 bob 轴 blocked |
| scene/particle-system | 4 | 1822 | 4 | 4 | 语义抄入（子面） | hb_pc_scene_ext particle_system.rt：emitter 选项默认全表、useCpu 决策、tex 尺寸、spawn/prewarm 计划、packers、graph 归一、CPU life step/sort keys；GPU sim/upload BLOCKED（framework CPU 粒子模拟另在 components 行） |
| scene/renderer | 21 | 6778 | 21 | 25 | 语义抄入（子面） | hb_pc_renderer frame pass 序/layer composition/mesh-instance sort/shadow 组织/env-planar 选择；forward 执行归 bob，shadow/envAtlas 烘焙/planar RT/culler/picker blocked，fast 帧非验收 |
| scene/shader-lib | 558 | 29948 | 572 | 16 | 语义抄入（子面） | chunk 名登记 237（双语 230/GLSL-only 2/WGSL-only 5，hb_pc_material）；body 转写（hb_pc_graphics，OCaml 校验器逐字节比对 bad=0）：scene GLSL 170/170（158 非空+12 空钩子）、scene WGSL 173/173（161 非空+12 空钩子，173/173/12/0 清零）、device header 14/14；preprocessor（#if/#define/count）+ runtime_chunks 生成安装 + lit 程序装配（litMainVS/PS 静态 include 闭包，c322086）已落文本装配面；feature local/directional/pcss 7 body 已转写（717f93f，台账 7/7/0/0，WGSL 无 shadowPCSSPS loud unknown）；残余（2027-01-01 更新）：feature 全 collection 远端已清零（shadow/area 20 + local/directional/pcss 7 + particle 82 + gsplat 51，见首节），本地已提交仅 7、其余 WIP 不计；shader 编译 blocked，装配 ≠ 编译 |
| scene/skybox | 3 | 536 | 3 | 3 | 语义抄入（子面） | envAtlas/skyboxIntensity/box 投影解析与源选择已落（welcome 0.25/car 2.6 两例接声明）；atlas 真采样残差（ENV_IBL_GUARD），skybox 旋转矩阵本体未做 |

## 执行 blocked 总登记（线8，2026-12-31 按 HEAD 复核）

口径：语义抄入/文本装配/探针证明均不出清执行
blocked；出清条件一律「真执行路径 + 负向探针」。
各行独立登记，不跨线求和、不给 blocked 总数折算
完成率。fast/fastpl/GPU 帧永不进 preview/台账，
bob traced 唯一验收。

| 面 | 现状（HEAD 实据） | 出清条件 / 预期落点 |
|---|---|---|
| shader 编译 GLSL/WGSL→SPIR-V | BLOCKED_ITEMS 在册，Shader.ready 恒 false、compile_blocked=true；COMPILE_PATHS 实测（4446c02）：glslangValidator/glslc/spirv-val/tint/naga PATH 无，SwiftShader 只执行 SPIR-V 不编译，ANGLE 无可用导出，Mesa GLX llvmpipe 真编译 GLSL ES 3.00 且拒坏源但只作校验 oracle（`tools/pc_glsl_probe.ml`，不产 SPIR-V、extern 隔离进不了 hb_pc_graphics）；lit 文本装配已通（c322086）≠ 编译 | **SPIR-V emitter 已落两树（98fbf7e/15c0e67，120 检查，SwiftShader 加载真证）+ hb_gpu 消费门仅本地（738ff95，717 检查）；emitter 词流未被消费门消费/比对，GLSL/WGSL lowering 未做 loud blocked**；仍须真编译装配源 + 坏源负向探针 + hb_gpu 真执行才出清；或 glslang 级工具决策。WGSL→SPIR-V 无路径同此 |
| GPU 执行（draw/buffer·纹理上传/RT framebuffer/compute/MRT/uniform·bind-group 上传/present） | hb_pc_graphics 唯一后端 Null、executed=false，BLOCKED_ITEMS 10 项（backend.rt 单一数据源）；hb_gpu Vulkan 面（geometry_upload/pipeline 等）存在但未接此面、extern 隔离 | hb_gpu 接线方案定版（协调者）+ 逐项真执行/负向探针；WebGL/WebGPU/XR bridge 除非用户重开 web 路线 |
| feature chunk body 残余 | 远端已清零（shadow/area 20 + local/directional/pcss 7 + particle 82 + gsplat 51，逐字节 bad=0）；本地已提交仅 7，其余未提交 WIP 不计数、不预支 | 本地 rebase/提交后复算入账；转写清零 ≠ 编译/执行 |
| Ammo/Bullet 物理 | CPU 刚体步进子集已落并扩球-球接触/睡眠（f40f5cd、0f1d737）；Ammo wasm 求解器、capsule/compound/mesh 接触、joints、CCD、islands、trigger 全 blocked，simulation_enabled=false | wasm/原生求解器决策 + 真步进对拍；子集不冒充 Ammo |
| GPU 粒子 / gsplat GPU·streaming·Worker / SOG | CPU 粒子模拟、CPU sort worker 算法进程内已落；GPU sim/upload、gsplat processor 执行、streaming、Worker、SOG 解码 blocked | hb_gpu compute/上传面 + 真执行探针 |
| 资产抓取与解码 | handler 注册/缓存/去重 + glTF 字节级解码已落；fetch/外部 uri/data uri、Draco、WebP、meshopt、GPU 上传 blocked（ambient-occlusion 例 laboratory.glb Draco 拒载登记，禁代理冒充）；examples/assets 与 scripts/esm 稀疏检出缺席 | pinned fetch 校验不进仓的既有口径逐例落地；Draco/WebP 解码面决策；补检出后 pc_ledger 复跑 |
| exporters 活面 / canvas / zip | 写侧纯逻辑已深化（f05cb4b）；活场景遍历、canvas 纹理、USD 模板、zip、build(实体) blocked | 活 Entity 遍历接线 + canvas/zip 面决策 |
| post/effects·lightmapper·picker GPU 面 | CameraFrame/effects 参数+计划、lightmapper 尺寸/状态/denoise 核、picker/depth-reader 计划与生命周期已落；GPU 执行、bake、RenderPassPicker/SceneDepthReader 真读回 blocked；planar/LTC/PCF/envAtlas 真采样残差在三例登记 | hb_gpu/bob 真消费逐项对拍；计划面不冒充执行 |
| DOM/XR/WebAudio/UI/net 等模块面 | blocked 9 模块不变：deprecated、extras/input、extras/mini-stats、framework/font、framework/i18n、framework/xr、platform/input、platform/net、platform/sound；JS script 运行时、controls.jsx/pcui UI 铁律排除 | 除非用户改口径；input 语义子面（framework/input）已抄不等于 DOM 执行 |
| examples 未建 | 远端 5/20 已建、本地已提交 4/20，合并口径未建 15/20；anti 86±5 / taa 89±5 均未达 90；catapult 物理/VAT、ocean-assault/splash-one 音频/HUD 等面 blocked 登记 | 逐例建例 + bob traced 对照 ≥90；±5 不硬报 |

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
  feature shadow/area/particle/gsplat body + shader
  编译（SPIR-V emitter 进行中不预支，见 blocked 总表）、
  extras/effects 其余 effect 参数面、framework/parsers
  抓取与 GPU 资源面、scene/gsplat+gsplat-unified GPU/
  streaming、extras/gizmo 对齐、examples 合并口径
  15/20 未建（anti/taa 已建未达 90）。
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
