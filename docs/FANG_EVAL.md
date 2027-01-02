# FangEngine / fangvk 实时预览评估（结论先行，未接入）

> 后续：2026-12-31 用户批准重新开 GPU 评估，全路线对比
> （WebGPU vs Vulkan）、fog 体积近似与决策点见
> `docs/GPU_EVAL.md`；本文 fangvk 接口映射/拆分成本仍有效。

评估对象：`Amir-BK/FangEngine`（MIT，Copyright (c) 2026 Amir Ben-Kiki），
参考克隆 `~/workspace/refs/FangEngine`（depth 1，HEAD `0693fa8`）。
本节只出结论，不改代码、不接入、不动 bob 路径。

**诚实口径**：本次为静态文本阅读评估（README / fangvk README /
`fangvk/src/{lib,mesh,gpu,vkweb}.rs` 头部与接口面）。克隆内容未通过
系统执行风险检查，故**没有构建、没有运行** FangEngine；下文所有
性能/可编译判断均引其自述，未经本机验证，接入前须先过 spike 门槛
（见文末）。

## 结论

| 路线 | 结论 | 一句话理由 |
|---|---|---|
| A. 原生 Vulkan（fangvk 本体，Rattle 方言）作实时预览后端 | **有条件 GO，先 spike** | 与本仓同语言生态（Rattle 可编译的 Rust 方言）、接口面小、与 `ExtractedScene` 可对接；但材质/灯光模型远窄于 bob，只能做构图/交互预览 |
| B. 浏览器 WebGPU（fangvk 的 wasm 路径）作实时预览 | **暂 NO-GO** | 它不是独立 WebGPU 渲染器，而是 Vulkan→WebGPU 转译垫片 + JS 宿主，构建靠 rustc 而非 Rattle，与本仓「无 JS、全 Rattle、脚本 OCaml」铁律直接冲突，需用户先批例外 |
| C. 用 fangvk 替代 bob 做验收渲染/相似度打分 | **NO-GO** | 光照/材质模型不同源，画面与 bob 系统性不一致；相似度 90% 线（AGENTS.md）的对照物仍必须是 bob 真渲染 |

推荐形态：**同一份 `ExtractedScene` 快照、两个后端**——bob 离线
（验收真相）+ fangvk 实时（交互预览），预览永不产出验收证据。

## 它到底是什么（纠正一个常见误读）

- `fangvk` 本体是 **Vulkan 1.0 渲染器**：手写绑定（`sys.rs`）、
  4x MSAA + D32 reverse-Z、静态网格 `upload_mesh/draw_mesh/
  release_mesh`、动态网格 `draw_dynamic`（蒙皮）、实例化
  `horde_*`、compute、阴影/云/水/远景地形、post（AO/bloom/
  grade/FSR1）、offscreen 回读与 xcb/Win32 窗口 swapchain。
- 「WebGPU」是 `fangvk/src/vkweb.rs`：在 wasm32 上把同一套
  Vulkan 调用录成 32 位字流，交给 JS 侧 `web/gpu.mjs` 翻译成
  WebGPU 对象。**同一渲染器源码、换一层垫片**，不是第二套 API。
- 构建分工（其 README 自述）：Linux 原生可用 Rattle 编译；
  **Windows 与浏览器程序由 rustc 构建**，因为官方 Rattle 只
  目标 x86-64 Linux。浏览器宿主是 JS（`web/{main,gpu,input,
  wasi}.mjs` 等）。
- 许可 MIT，可抄可改，保留归属声明即可；其 `THIRD-PARTY-
  NOTICES.md` 里的适配代码若一并抄入须同步登记。

## 接口映射：humanbuild Render 层 → fangvk

对接点选 `crates/hb_render/src/extract.rt` 的 `ExtractedScene`
（不可变快照，bob 路径已在消费），新后端与 `backend.rt` 的
`BobFastBackend` 并列，不碰 ECS、不碰 `.pipe`。

| 面 | humanoc 现状 | fangvk 对应 | 映射损耗 |
|---|---|---|---|
| Mesh | `ExtractedPart{source_file: GLB, transform, bounds, visible, cast_shadow, lod}` | `upload_mesh` 静态 / `draw_dynamic` 动态；顶点 20B：pos f32×3 + normal snorm8×3 + mat 字节 + color unorm8×4 | **无 UV、无切线**：纹理/法线贴图无处安放，颜色只能烘进顶点色；GLB→三角汤需自写展开（hb_gltf 可复用解析）；平滑法线可保留（其 Batch 有 smooth_normals） |
| Material | `ExtractedMaterial{color, alpha, alpha_mode, metallic, roughness, preset, double_sided}`，上层 `StandardMaterial` 更有 emissive/透射/clearcoat/各贴图通道 | 顶点色 + alpha + 5-bit material id（richer look 的程序化材质）；`draw_dynamic_blend` 常量 alpha 混合；玻璃专用管线 | metallic/roughness/preset/贴图/emissive/透射**全部丢失**，只剩颜色+透明度+粗分类；AlphaMode::Mask（发卡/睫毛）无现成 alpha-test 管线，需新写 shader 或近似为 Blend |
| Light | `ExtractedLight{Area/Point/Spot/Sun, at, look, color, power 瓦, size}` | `Environment{light_dir, ambient, fog_color/start/end, sky_top, sun_glow}`：**单方向光 + 环境光 + 雾 + 天空**；richer look 有 lamps/rooms 等游戏耦合光 | Point/Spot/Area 无一等对应；瓦数→ambient 标量无物理换算，须另做标定层（类 `docs/LIGHT_CALIBRATION.md` 的活）；阴影以太阳光为主 |
| Camera | `ExtractedCamera{at, look, fov_deg, ortho, active}` + `ExtractedView{width,height,clear_color}`，Z-up、米、f64 | `fang::camera::Camera` 透视相机，f32 | at/look/fov 直映射 + Z-up→其坐标系转换 + f64→f32；ortho 未见对应（未验）；clear_color 只能近似为 sky_top/fog_color，天空是渐变而非纯色 |
| 动画/蒙皮 | skeleton/bind/clips（hb_anim） | `push_skinned` CPU 蒙皮 + `draw_dynamic`；horde 实例化姿势桶 | CPU 蒙皮每帧重传顶点，人体单皮 19,158 顶点量级无压力；morph 位移同理走动态顶点 |
| 后处理 | hb_post_process / core_pipeline（bloom 等逐例对齐 Bevy） | post.rs：AO/bloom/grade/FSR1，参数为其游戏调校 | 有同名效果、无同参语义，预览可开、不可作对照 |

一句话：**几何与相机近乎无损，材质只剩颜色，灯光只剩一盏
方向光。** 这决定了它的定位上限。

## 与 bob 的分工（不许串线）

| | bob（现有） | fangvk 实时预览（拟） |
|---|---|---|
| 角色 | 验收真相：`preview/png`、150 帧 verify 视频、相似度打分、Action 渲染 | 交互视口：轨道相机、参数 scrub、构图/布局即时检查 |
| 输入 | `.pipe`（pipe_writer 唯一写者）→ `eval --fast/--render` | 同一 `ExtractedScene` 进程内直消费，无 .pipe |
| 光照/材质 | 物理灯光 + mat() 预设 + 纹理 | 方向光 + 顶点色 |
| 证据效力 | 唯一可进画廊/台账 | **永不**进画廊、永不打相似度分、永不冒充 verify |

相似度三项（构图 40 / 光照 30 / 颜色 30）里，预览只能帮
**构图**（机位、画幅、主体占比——恰是台账登记的系统性第一
杠杆）和粗查颜色大关系；光照分在 fangvk 上看毫无意义，
标定不一致反而会误导调参。调灯光/材质仍走 bob + Action 回仓。

实时预览的真实价值在**人体参数化**：morph/宏参数 scrub 时
bob 每帧离线渲染太慢，fangvk 动态顶点可 60fps 看形变与
眼球/牙/头发三槽位换件——这是编辑器视口的活，不是 examples
验收的活。examples 侧价值次之（构图预检省 Action 往返）。

## 接入成本（路线 A，原生 Vulkan）

不是「加个依赖」：fangvk 与 `fang` 核心耦合（math/camera/
batch/skin/frame），且体量与本仓规矩冲突，须按抄改而非链接
估算（与 bevy/bob 的既有口径一致：接口语义抄、底层自有）：

1. **拆分成本**：`fangvk/src/gpu.rs` 单文件约 5,354 行，远超
   本仓 1000 行上限；`sys.rs/xcb.rs/vkweb.rs` 同为大文件。
   抄入须按语义拆模块并保持 API，工作量以「数个小节」计，
   不是一节。
2. **裁剪成本**：远景地形/街道/树木/夜晚/云/水/人群等是其
   游戏专用 pass（其 README 自认），预览后端只需 world/sky/
   hud/blend/shadow/post 子集；裁剪边界要逐 pass 核对，
   裁错即编译红——好在直接写直接编的节奏能当场暴露。
3. **shader 工具链**：GLSL→SPIR-V 由 `glslangValidator` 预编译
   进 `spv.rs`（生成物）；本仓需决定 spv 生成物进仓口径与
   再生成脚本（OCaml 驱动，禁 JS/Python 脚本），且新增
   alpha-test/纹理管线都要动 shader。
4. **FFI/unsafe**：`unsafe` 集中在 fangvk、链接 `libvulkan.so.1`
   (+`libxcb.so.1`)；本仓 Rattle `--unproved` 口径下不查证明，
   与其「Vulkan 后端未证明」自述不冲突。VM/Action 需有 Vulkan
   驱动（llvmpipe 即可，其自述）——本机未验。
5. **适配层**：新 crate（拟 `crates/hb_plugins_fang/` 或
   hb_render 内 backend）做 ExtractedScene→Vertex/Environment/
   Camera 转换、GLB 展开、顶点色烘焙、灯光标定表；这是
   本仓自有代码，量级约 pipe_writer 的一半。
6. **窗口/输入**：xcb 窗口 + 键鼠已在其内；编辑器级轨道控制
   需自写（其相机控制在游戏层 worldlib，不随引擎走）。

路线 B（浏览器 WebGPU）在此之上再加：rustc wasm 工具链、
JS 宿主整套（gpu.mjs/main.mjs/wasi.mjs）、场景序列化进 wasm、
浏览器内 GLB 解析——且每项都踩铁律。除非用户明确要「网页版
预览」并批 JS 例外，否则不做；要网页预览也应先评估把 JS 宿主
隔离在仓外/生成物口径，而不是混进自有树。

## 风险与未验项

- **未构建未运行**：Rattle 方言在其仓可编 ≠ 在本仓工具链
  （预编译 3237c1496）可编；llvmpipe 在本 VM/Action 是否
  可用未验。spike 第一件事就是这两项，红则路线 A 降级重估。
- **上游活跃度**：单人 + AI agent 高频迭代（depth1 快照
  `0693fa8`），接口可能漂移；抄改后即与上游分叉，同步成本
  按「只借鉴不追更」登记，不做 submodule（与 bob 的官方
  直连口径不同：bob 是验收真相，fangvk 只是视口）。
- **纹理缺口是结构性的**：人体皮肤/五官纹理（人模口径的
  两条形变路之一）在预览里看不见，预览只能看形不能看皮；
  若要看皮，须自写带 UV 的管线（其 sprite/picture 管线是
  纹理化形状的先例，可借鉴，成本另计）。
- **标定误导**：预览颜色/明暗与 bob 不一致时，调参者可能
  按预览调错方向；UI 上须明示「构图预览，非验收画面」。

## 建议的下一步（等用户拍板，不擅自大改）

1. **Spike（一节）**：仓外试编 fangvk 原生路径（Rattle
   `--unproved` + llvmpipe），跑其 offscreen 回读出一帧；
   过不了即停，结论回写本文。
2. **最小后端（一至两节）**：裁剪子集抄入新 crate（拆
   1000 行、MIT 归属登记），适配层只做 mesh+camera+单方向光，
   用 `3d_scene` 与人体单皮各验一帧，与 bob 同机位并排登记
   差异（只登记、不打分）。
3. **再决定**是否扩到编辑器视口（参数 scrub/轨道控制）与
   纹理管线；浏览器 WebGPU 路线单独等用户对 JS 例外的决定。
