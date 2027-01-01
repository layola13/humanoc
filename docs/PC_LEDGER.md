# PlayCanvas 全量清单台账（线7复算，playcanvas 分支）

## 2027-01-01 复算（线8，tip `389940b`，本节取代下文旧基线计数）

快照：playcanvas 分支 HEAD `389940b`（ed9e80a 后
11 提交：examples #14 post-processing/#15
catapult 建例 + fog/dof 攻90；standard frontend
入 lit（1586785）、clustered/shadow 入 lowering
（013a21a）、lit link/draw+sampler 面（1749b12）；
pc-render 真图三线：exec（78ca9a2）、welcome
（64b445a）、hdr（58925f8））。
crate 文件/行本轮工作树实测（他线未跟踪资产
2 文件不计数）；模块状态逐行点下文 55 行
台账表；examples 逐目录点
`examples/playcanvas_*` 共 15 例。
selftest 数：graphics 411 / spirv 480
（013a21a 提交实跑登记）、hb_gpu 884
（1749b12 实跑登记）、hb_pc_render_exec 9
（78ca9a2 登记）；hb_pc_render 新 crate
selftest 数未在提交登记，不编数；其余 crate
树未变，selftest 沿用前轮实跑数并标注，
不冒充本轮重跑。守卫本轮实跑：
disk_guard verdict=ok（use=59% free=61.5GiB
total=150GiB，阈值 warn85/critical92 未触发
不清理；tier1 0.2/tier2 632.7/tier3 435.7 MiB
可再生登记，硬拒源码/preview/rattle-std）、
disk_guard selftest ok、gpu_truth_guard 真仓
ok（preview_png=309、pc_render_ppm=7、
violations=0）、truth_guard selftest 8/8。
GitHub Action 状态本轮查不到（gh 未认证，
无 GH_TOKEN），如实登记不编数；150 帧
verify 仍交 Action，未验不冒充。

模块状态不变：**55 = 语义抄入（子面）44（含
执行 blocked 标注 2：framework/physics、
platform/graphics）/ 形态落地（未抄）2 / 未抄
0 / blocked 9**。本轮全是已语义子面内深化 +
examples 建例，无模块状态升级，执行 blocked
一项未出清。未抄 0 ≠ 抄完：44 均为子面。
数字不跨类/跨线求和，不给完成率。

crate 实数（HEAD 389940b 工作树实测，.rt 文件 /
行 / selftest）：

| crate | 文件 / 行 | selftest |
|---|---|---:|
| hb_pc_core | 24 / 7329 | 115（前轮实跑，树未变） |
| hb_pc_graphics | 69 / 38934 | 411（013a21a 实跑，391→403→411） |
| hb_pc_material | 10 / 5447 | 83（前轮实跑，树未变） |
| hb_pc_renderer | 13 / 6816 | 81（前轮实跑，树未变） |
| hb_pc_framework | 47 / 16019 | 1010（前轮实跑，树未变） |
| hb_pc_asset | 19 / 10758 | 507（前轮实跑，树未变） |
| hb_pc_post | 9 / 3652 | 113（前轮实跑，树未变） |
| hb_pc_extras | 16 / 4853 | 162（前轮实跑，树未变） |
| hb_pc_scene_ext | 16 / 6483 | 106（前轮实跑，树未变） |
| hb_pc_spirv | 40 / 18530 | 480（013a21a 实跑，467→480） |
| hb_pc_render | 8 / 3108 | 未登记（64b445a/58925f8 新 crate，不编数） |
| hb_pc_render_exec | 7 / 2822 | 9（78ca9a2 实跑登记） |
| hb_gpu（非 hb_pc_*，pc-render 消费面） | 104 / 59797 | 884（1749b12 实跑登记） |

上游清点（tools/pc_ledger.ml，只读文本；
前轮复跑、本轮未重跑）：src 1434 文件 /
283817 行 / export 2860 / class 959。**稀疏检出残余
本轮出清（清点面）**：参考仓
`~/workspace/refs/playcanvas`（c76b6ff，
2.26.0-beta.5）已扩 sparse-checkout 至
`examples/assets` + `examples/src` 全类 +
`scripts`（用户 2027-01-01 指示全量克隆资产、
不用逐项审查提问）。examples 全量：25 类 /
322 例 / 1324 文件 / 147950 行 / 644 二进制
（thumbnail）；scripts 80 文件 / 48092 行
（esm 48 / 26685）。本地 20 例口径不变
（camera-frame 14 + demos 6），其余 302 例
只清点登记、未建不冒充。

资产全量克隆（资产线，docs/PC_ASSETS.md +
tools/pc_assets.ml）：examples/assets **437
文件 / 556742696 字节（531.0 MiB）**，逐文件
size+md5+license+used-by 清单入仓，资产本体
仓外缓存不进仓。被本地 20 例引用 49 个，
20 例静态 `assets/...` 引用缺失 0。verify
实跑：437 行 md5 全对 bad=0；examples
playcanvas_*/gen.ml 的 size+md5 pin 与克隆
交叉核对 27 checked / 0 bad / 1 external
（car 的 CarConcept.glb 为 Khronos 源，非 PC
资产；dof/hdr 现已建例入仓，pin 口径不变）。2D UI 资产（fonts/sprites/ui）与音频
已克隆登记、不建 UI/不播放；wasm（ammo/
draco 等 18 文件）已克隆但不执行，bob 拒
Draco 口径不变。克隆 ≠ 解码/执行：Draco/
WebP/meshopt 解码、fetch 活接线仍 blocked。

feature chunk body：当前树已清零（同前轮，
shadow/area 20 + local/directional/pcss 7 +
particle 82 + gsplat 51，逐字节 bad=0）。
转写清零 ≠ 编译/执行。

SPIR-V / lit lowering 进展（如实分层，21469bb
后六轮 + 接线）：GLSL 子集大幅扩面——uniform
block std140 布局 + loose uniform 合成块 +
push_constant、mat2/3/4 全运算、combined
sampler 全家（2D/3D/Cube/Array/shadow）+
texture/textureLod/texelFetch/gather、结构化
控制流（if/for/while/do-while/break/continue/
短路真分支）、用户函数（重载/in-out 参数/
递归 loud）、Private 全局 + 常量初始化折叠 +
死代码计数、91 个 math builtin（GLSL.std.450
OpExtInst + core Dot/FMod/Transpose 等）。
子集外构造仍 loud blocked 点名（switch/
struct/局部数组/SSBO/sampler 数组/1D/MS/
textureOffset/modf 等 34+ 已知 builtin 登记）。
**装配 lit 程序真 lowering 已通（feb3f73）**：
hb_pc_graphics lit 装配（options→defines/
varyings/include 闭包）经 contract 门
lower_assembled（LoweredFromAssembly 唯一
构造门）整降：default VS580/FS3031、
dirlight 931/4851、env-omni 1266/6878、
morph-inst 983/3031；rich FS 停
dAnisotropy、refraction 停 getGrabScreenPos
（grab chunk 在 lit 闭包外）、clustered 拒
lightBufferDefinesPS、shadow 拒
litShadowMainPS，逐项点名不替代。10 个
lowered lit stage（25165w）经 hb_gpu 严格门
真 vkCreateShaderModule（SwiftShader CPU
软件 Vulkan，非真 GPU）返回 0 + 变异负向
拒绝；lowered draw 854x480 readback ok。
**Shader.ready 真接线（bc96b92）**：
hb_pc_graphics 依赖 hb_pc_spirv，Shader 存
精确源 + 每 stage ShaderCompileUnit，
compile() 经 contract 门 lowering——ready=true
仅限子集内精确 GLSL 源，永不等于 executed/
linked/standard 前端；子集外 loud blocked
（ready=false/compile_blocked=true/failed=
false，部分 lowered stage 不冒充 ready），
坏源 failed=true，WGSL/transform-feedback
blocked，伪造 ready 由源 hash+unit 重算
loud 拒，context loss 丢弃+restore 重编；
compile_lit_program 返回已编译 Shader
（lit default + caller frontend VS580/FS3031
pinned）。BLOCKED_ITEMS 仍 10 项（shader 项
重定界为子集外/WGSL）。**feature collections
合并入 lit（bcb286d）**：shadow/directional/
local/directional-pcss/area-light（app-base
default installFeatures 集、post-order）经
merge_under 并入 scene collection，particle/
gsplat 仍 loud 未合并；lightBufferDefinesPS
逐字节生成安装双语；clustered/shadow/area
装配自真 body、GLSL 闭包 missing 0；census
clustered VS847 降、FS 停 TEXTURE_ACCEPT，
shadow VS580/FS650 整降。**lit pipeline
link/draw 真接（a152a36）**：5 gated pairs
（default/dirlight/env-omni/morph-inst/
shadow）program-linked + drawn 854x480
SwiftShader（CPU 软件 Vulkan，非真 GPU）
readback 解析中心全覆盖；census 重基 FS
2928/4748/6775 words、13 stages 26830w；
hb_gpu selftest 862、hb_cli selftest ok
spirv 467。**ed9e80a 后**：standard frontend
入 lit 装配（1586785，rich missing0、停
SHADOWMAP_ACCEPT）；sampler 参数/device 宏
lowering（013a21a，clustered FS 停 struct
ClusterLightData、dirshadow VS931/FS7516、
rich shadow+cookie+ssao VS2525/FS17025 整降，
spirv 480/graphics 411）；lit link/draw 扩
dirshadow pair + sampler image 全形（1749b12，
census 15 stages/35207w、hb_gpu 884）；
pc-render 真图：ForwardRenderer 驱动一帧
（78ca9a2）、welcome（64b445a）与 hdr
（58925f8）真资产经 standard-frontend lit
装配→lowering→hb_gpu link→SwiftShader
（CPU 软件 Vulkan，非真 GPU）draw 854x480
PNG，bob traced 仅并排对照、pc 帧不进
preview/gallery/台账/verify。残余：struct
lowering（clustered）、device-grab、WGSL
前端、无 spirv-val、envAtlas 真采样/rect
area 形/shadow pass/post（bloom/vignette/
LUT）/alpha 玻璃/MSAA、SPIR-V>1.0 被
Vulkan 1.0 pin 挡。executed/validated
恒 false，bob traced 唯一验收，GPU 帧不进
preview/台账。

examples：已建 **15/20**（welcome/car/
shafts/anti-aliasing/taa/volumetric-fog/
volumetric-fog-local-lights/ink-outline/
auto-exposure/lens-flare/custom-compose-
shader/hdr/depth-of-field/post-processing/
catapult），未建 5/20
（ambient-occlusion Draco 拒载、dynamic-sky/
ocean-assault/splash-one/villa-sales GSplat
.sog 拒载）。
分数（bob traced 对照上游 thumbnail，±5
目检不硬报，与 SIMILARITY.md 逐行对齐）：
welcome 90 恰线±5、car 91、shafts 91±5、
anti-aliasing/taa/volumetric-fog/local-
lights/ink-outline/auto-exposure/lens-flare/
custom-compose-shader/hdr/depth-of-field
均 90 恰线±5（恰 90 共 11 例，不硬报达标/
不硬报 >90）、post-processing 88±5、
catapult 82±5 低于 90 如实；150 帧
verify 交 Action（状态本轮查不到，见首节）。

blocked 总表状态更新（下文总表同口径）：
shader 编译——子集 lowering + 装配 lit 整降
+ Shader.ready 子集接线 + feature
collections 合并 + standard frontend +
clustered/shadow sampler lowering + lit
link/draw（dirshadow pair、census 15 stages）
已落，子集外/WGSL/device-grab/struct
（clustered）仍 blocked，executed 恒
false，不出清；
GPU 执行——hb_pc_graphics Null 后端
BLOCKED_ITEMS 10 项不变，hb_gpu SPIR-V 门
已消费 lowered lit stage（link+draw
readback）且 pc-render welcome/hdr 真图
SwiftShader draw 已落（非真 GPU、非验收），
graphics 面 draw/上传/present 仍未接；资产——全量克隆+清单+verify 已落
（清点/缓存面出清），Draco/WebP/meshopt
解码与 fetch 活接线仍 blocked；scripts/esm
与 examples 全类清点残余出清（源在本地，
CameraControls/PlanarRenderer 等脚本执行
仍 blocked/未抄）；Ammo/GPU 粒子/gsplat/
exporters/post·lightmapper·picker GPU/
DOM·XR·WebAudio·UI·net 9 模块——不变；
examples 未建 5/20、已建 post-processing
88±5/catapult 82±5 未达 90、恰 90 十一例
±5 不硬报——逐例
建例/攻坚 + bob traced 对照。bob traced
唯一验收，fast/
fastpl/GPU 帧永不进 preview/台账/相似度。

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
- 稀疏检出残余：2027-01-01 已扩检出至
  `examples/assets` + `examples/src` 全类 +
  `scripts`（见首节复算），清点残余出清；脚本
  执行/资产解码仍 blocked，不因源在本地出清。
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
| scene/shader-lib | 558 | 29948 | 572 | 16 | 语义抄入（子面） | chunk 名登记 237（双语 230/GLSL-only 2/WGSL-only 5，hb_pc_material）；body 转写（hb_pc_graphics，OCaml 校验器逐字节比对 bad=0）：scene GLSL 170/170（158 非空+12 空钩子）、scene WGSL 173/173（161 非空+12 空钩子，173/173/12/0 清零）、device header 14/14；preprocessor（#if/#define/count）+ runtime_chunks 生成安装 + lit 程序装配（litMainVS/PS 静态 include 闭包，c322086）已落文本装配面；feature local/directional/pcss 7 body 已转写（717f93f，台账 7/7/0/0，WGSL 无 shadowPCSSPS loud unknown）；残余（2027-01-01 tip 21469bb 更新）：feature 全 collection 当前树已清零（shadow/area 20 + local/directional/pcss 7 + particle 82 + gsplat 51，见首节）；shader 编译 blocked（GLSL 子集 lowering 已落、完整 lit/WGSL 未通，Shader.ready 仍 false），装配 ≠ 编译 |
| scene/skybox | 3 | 536 | 3 | 3 | 语义抄入（子面） | envAtlas/skyboxIntensity/box 投影解析与源选择已落（welcome 0.25/car 2.6 两例接声明）；atlas 真采样残差（ENV_IBL_GUARD），skybox 旋转矩阵本体未做 |

## 执行 blocked 总登记（线8，2026-12-31 按 HEAD 复核）

口径：语义抄入/文本装配/探针证明均不出清执行
blocked；出清条件一律「真执行路径 + 负向探针」。
各行独立登记，不跨线求和、不给 blocked 总数折算
完成率。fast/fastpl/GPU 帧永不进 preview/台账，
bob traced 唯一验收。

| 面 | 现状（HEAD 实据） | 出清条件 / 预期落点 |
|---|---|---|
| shader 编译 GLSL/WGSL→SPIR-V | BLOCKED_ITEMS 在册，hb_pc_graphics Shader.ready 恒 false、compile_blocked=true（lowering 未接此面）；COMPILE_PATHS 实测（4446c02）：glslangValidator/glslc/spirv-val/tint/naga PATH 无，SwiftShader 只执行 SPIR-V 不编译，ANGLE 无可用导出，Mesa GLX llvmpipe 真编译 GLSL ES 3.00 且拒坏源但只作校验 oracle（`tools/pc_glsl_probe.ml`，不产 SPIR-V）；lit 文本装配已通（c322086）≠ 编译 | **进展（tip 21469bb）：SPIR-V emitter + contract guard + GLSL 子集 lowering 最小真链已落（f2a71a4，spirv 213，子集内 ShaderCompileUnit ready=true/executed=false，子集外 loud blocked 点名；SwiftShader 真加载 lowered lit-minimal 对 vkCreateShaderModule+pipeline 返回 0 + 损坏拒绝）；hb_gpu 消费门已消费 emitter 证明模块（956b10a，hb_gpu 756）**；完整 lit（uniform block/mat4/texture+builtin 库/控制流）与 WGSL lowering 仍 blocked，仍须完整装配源真编译 + 坏源负向探针 + hb_gpu 真执行才出清。WGSL→SPIR-V 无前端同此 |
| GPU 执行（draw/buffer·纹理上传/RT framebuffer/compute/MRT/uniform·bind-group 上传/present） | hb_pc_graphics 唯一后端 Null、executed=false，BLOCKED_ITEMS 10 项（backend.rt 单一数据源）；hb_gpu Vulkan 面（geometry_upload/pipeline 等）存在但未接此面、extern 隔离 | hb_gpu 接线方案定版（协调者）+ 逐项真执行/负向探针；WebGL/WebGPU/XR bridge 除非用户重开 web 路线 |
| feature chunk body 残余 | 当前树已清零（shadow/area 20 + local/directional/pcss 7 + particle 82 + gsplat 51，逐字节 bad=0，tip 21469bb 复算入账） | 转写面出清；转写清零 ≠ 编译/执行，编译项见上行 |
| Ammo/Bullet 物理 | CPU 刚体步进子集已落并扩球-球接触/睡眠（f40f5cd、0f1d737）；Ammo wasm 求解器、capsule/compound/mesh 接触、joints、CCD、islands、trigger 全 blocked，simulation_enabled=false | wasm/原生求解器决策 + 真步进对拍；子集不冒充 Ammo |
| GPU 粒子 / gsplat GPU·streaming·Worker / SOG | CPU 粒子模拟、CPU sort worker 算法进程内已落；GPU sim/upload、gsplat processor 执行、streaming、Worker、SOG 解码 blocked | hb_gpu compute/上传面 + 真执行探针 |
| 资产抓取与解码 | handler 注册/缓存/去重 + glTF 字节级解码已落；fetch/外部 uri/data uri、Draco、WebP、meshopt、GPU 上传 blocked（ambient-occlusion 例 laboratory.glb Draco 拒载登记，禁代理冒充）；examples/assets 与 scripts/esm 稀疏检出缺席 | pinned fetch 校验不进仓的既有口径逐例落地；Draco/WebP 解码面决策；补检出后 pc_ledger 复跑 |
| exporters 活面 / canvas / zip | 写侧纯逻辑已深化（f05cb4b）；活场景遍历、canvas 纹理、USD 模板、zip、build(实体) blocked | 活 Entity 遍历接线 + canvas/zip 面决策 |
| post/effects·lightmapper·picker GPU 面 | CameraFrame/effects 参数+计划、lightmapper 尺寸/状态/denoise 核、picker/depth-reader 计划与生命周期已落；GPU 执行、bake、RenderPassPicker/SceneDepthReader 真读回 blocked；planar/LTC/PCF/envAtlas 真采样残差在三例登记 | hb_gpu/bob 真消费逐项对拍；计划面不冒充执行 |
| DOM/XR/WebAudio/UI/net 等模块面 | blocked 9 模块不变：deprecated、extras/input、extras/mini-stats、framework/font、framework/i18n、framework/xr、platform/input、platform/net、platform/sound；JS script 运行时、controls.jsx/pcui UI 铁律排除 | 除非用户改口径；input 语义子面（framework/input）已抄不等于 DOM 执行 |
| examples 未建 | 当前树 7/20 已建、未建 13/20（tip 21469bb）；分数 welcome 90 恰线±5 / car 91 / shafts 91±5 / anti 89±5 / taa 90 恰线±5 / fog 86±5 / local-lights 82±5，恰线与低于 90 不硬报达标；catapult 物理/VAT、ocean-assault/splash-one 音频/HUD 等面 blocked 登记 | 逐例建例 + bob traced 对照 ≥90；±5 不硬报 |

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
  shader 编译（feature body 转写已清零；GLSL 子集
  lowering 已落、完整 lit/WGSL 未通，见 blocked 总表）、
  extras/effects 其余 effect 参数面、framework/parsers
  抓取与 GPU 资源面、scene/gsplat+gsplat-unified GPU/
  streaming、extras/gizmo 对齐、examples 13/20 未建
  （anti 89±5/fog 86±5/local-lights 82±5 已建未达 90，
  welcome/taa 90 恰线±5 不硬报）。
  platform/input、xr、sound、font/i18n、extras/input、
  mini-stats、net、deprecated 维持 blocked（9），
  除非用户改口径。
- 参考仓稀疏残余：2027-01-01 已补检出
  scripts + examples 全类 + examples/assets，
  pc_ledger/pc_assets 复跑入首节与 PC_ASSETS.md。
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
