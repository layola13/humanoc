# GPU spike 实测登记（原生 Vulkan，2026-12-31）

用户批准 GPU 按 PlayCanvas 做法接近（能力探测、干净降级、速度
与画面干净优先），路线 A 原生 Vulkan（docs/GPU_EVAL.md）。
本节是 spike 四问（GPU_EVAL §4.1-1）的实测证据，不是完成
宣称：场景渲染未接 Extract，bob 仍是唯一验收真相，GPU 帧
永不进 preview/台账/verify。

## 落地形态

- `crates/hb_gpu/`：薄绑定骨架。`sys.rt` 是自有树内唯一
  extern "C" 声明处（Vulkan 1.0 子集，repr(C) 镜像 +
  大属性结构体偏移读），`probe.rt` 能力探测 + offscreen
  清屏帧 + 回读校验，`selftest.rt` 纯策略/布局 pin
  （38 checks，无设备可跑），`probe_main.rt` 独立二进制入口。
  每文件 ≤1000 行，无 py/js，`--unproved`。
- hb_gpu **不链入 hb_cli**：foreign 代码的链接链与普通
  `rattle build` 不同（下条），独立二进制 `build/hb_gpu_probe`
  隔离这条链，hb_cli/bob 构建零改动。
- 入口：`ocaml tools/humanoc.ml gpu [--size WxH] [--out FILE.ppm]`
  （构建 + 探针，exit code 透传）。注意与既有
  `render --gpu` 区分：后者是 WebGPU 导出面别名
  （docs/WEBGPU.md，JS host 缺口 exit 3），本入口是原生
  Vulkan。`gpu --project/--fast/...` 大声失败 exit 2。

## 四问实测

### (b) Rattle extern 链接 libvulkan：通，链形态已钉

- plain `rattle build` 含 extern "C" 直接拒：
  `the program calls foreign code through ..., so it needs an
  --image`。`build` 不吃 `--image`，只有 `link`/`verdict` 吃。
- 通链（tools/gpu_build.ml，OCaml 胶水，串行低并发）：
  逐 crate `interface`/`bodies`/`object` → `rattle imports`
  出命名 foreign 符号的 ELF object → 系统 cc 链
  `imports.o -l:libvulkan.so.1` 成 image（本机只有
  runtime 库、无 libvulkan.so 开发链接，故 `-l:` 形态；
  有 .so 时自动 `-lvulkan`，`$VULKAN_LIB` 可覆盖）→
  `rattle link --image --unproved`。无 rustc/bazel。
- 产物 `build/hb_gpu_probe` ldd 见 `libvulkan.so.1`；
  逐 crate mtime 缓存（build/gpu-obj/），冷构建约 47s
  （stdlib 逐 crate），热构建约 4s。

### (a) 本机 ICD：系统无，SwiftShader 可逆指向可出帧

- 本机现状（复核）：libvulkan.so.1 1.3.275 在，
  无 `/usr/share/vulkan/icd.d/`、无 `/dev/dri`、
  无 vulkaninfo/glslangValidator。apt 无候选源
  （mesa-vulkan-drivers 无 candidate），未装系统包。
- 无 ICD 时探针如实登记：loader 1.3.275、instance
  extensions 4，随后 `vkCreateInstance:
  VK_ERROR_INCOMPATIBLE_DRIVER (-9)` → BLOCKED exit 3，
  不出帧、不回退 bob、不静默。
- llvmpipe 不可用，但本机 Chromium 自带 SwiftShader ICD
  （`/opt/meta-chromium/vk_swiftshader_icd.json` +
  libvk_swiftshader.so，api 1.0.5）。以
  `VK_ICD_FILENAMES=` 可逆指向（不装包、不改系统）实测：
  device[0] `SwiftShader Device (Subzero)` type=cpu
  api=1.3.0，queue family 0 flags=0x7，memory types 1。
  这是本机探针证据，不是仓内依赖：CI/真机口径仍按
  GPU_EVAL D7（llvmpipe 形态预检 / 真 GPU 验帧率），
  SwiftShader 不进仓、不写进构建。

### (c) 自写薄绑定一帧：通（清屏 + 回读全像素校验）

- 854x480 offscreen：instance → physical device →
  logical device → R8G8B8A8_UNORM image（transfer src/dst）
  → barrier → vkCmdClearColorImage → barrier →
  copy to host buffer → fence → map 回读，逐像素校验
  clear rgba(13,140,191,255) ±1，全对才写 PPM
  （build/gpu-clear.ppm，1229775 bytes）。
- 过程抓到一个真 bug 并已修：format 44 是
  B8G8R8A8_UNORM（回读首像素 191,140,13 暴露），
  R8G8B8A8_UNORM 是 37。回读校验存在的意义即此。
- 速度（SwiftShader CPU，非真 GPU，不宣称帧率）：
  含进程启动 + instance + 清屏 + 回读 5 连跑共 891ms，
  约 178ms/跑。
- 负向探针：未知参数/坏 size exit 2 大声失败；
  无 ICD exit 3 登记降级；selftest 38/38。
- fangvk 子集对照（§1.3 另一半）本节未做：自写薄绑定
  已证明行数可控（sys 514 + probe 777 行含注释/清理
  路径），抄改收益不再需要纸面比；登记为未做，不冒充。

### (d) GLSL→SPIR-V 预编译链：未做，登记 blocked

glslangValidator 本机未装、apt 无候选源。清屏帧不需要
shader；下一节 PBR-lite 管线开工前须先定 SPIR-V 生成物
进仓口径（GPU_EVAL 成本项）并验工具链，本节不冒充。

## 本轮进展登记框架（2026-12-31，线8 守卫+文档整合）

各线进展只按实测回填下表：状态列写实测结论，证据列写
commit + 命令 + exit/帧证据，残余列写未做/未验项。未回填
即未登记，不预填「完成」，不以计划代替证据。登记纪律
（GPU_EVAL §2.3 五机制）：单一场景源（Extract 同 frame id
对账）、校准常量共用（998/σ 恒等/bloom 0.3，GPU 侧新增
呈现近似逐项登记）、bob/GPU 差异只登记不打分、未知面大声
失败、调参终值只认 bob 帧。GPU 帧永不进 preview/画廊/
台账/verify。

| 线 | 状态（实测回填） | 证据（commit/命令/exit） | 残余 |
|---|---|---|---|
| 管线（SPIR-V 生成链 + pipeline/descriptor） | 未登记，待该线实测回填 | — | glslangValidator 未装（上节 (d)），生成物进仓口径未定 |
| 几何/相机（线4 buffer/camera/depth/descriptor） | 上传层实测通过，无帧（下条） | --geometry SwiftShader exit 0 / 无 ICD exit 3 / selftest +47 | 管线 vertex-input+uniform shader+深度附件集成未落，立方体未真画 |
| 场景（Extract environment 面 D2 + GPU 消费） | scene 包真 draw 实测通过（下条，线2；消费端线5） | --scene-package SwiftShader 854x480 exit 0（subject 47793/409920、逆序字节等同、三 mutation 全 subject 像素动）/ 无 ICD exit 3 / selftest 200 | fog march 轴向/998 校准、bloom post、blend 真混合 |
| fog（raymarch 体积，σ 原样映射，线3+线1 深度真绑+包几何+shadow atlas 喂主 march） | 真雾帧实测通过（探针场景 §10 + scene 包真几何 §13，docs/FOG_CHANNEL.md） | --fog SwiftShader exit 0（双 σ 误差 ≤0.46、截断分离 B +9.9）；--scene-package volumetric_fog 包 --fog SwiftShader exit 0（427×240，包 draw MRT 线性深度→march binding1 截断→composite，σ0.08/0.24 误差 0.25 字节、截断分离 46.2 vs 预测 46.4、前景 102227px 深度均值 7.12m）/ 无 ICD exit 3 / 无 σ 包 exit 1 | shadow atlas 已喂主 march（binding2 单 tap 螺旋，探针遮断实测 §15；producer GPU depth render pass 已落地 §17、包帧 per-light VP/slot 真渲染 atlas 喂 march 且表面 fragment 同采样 3x3 PCF（左墙 192.8→21.1 字节、地板窗格光斑对 bob、帧均值叠加校准后 36.4 待 gain 重扫，FAST_FOG_FIX §9））、双边上采样+TAA history 已真跑（§16 单元探针）且 march 输出已真接链（§18 --fog-chain，零 CPU fog/scene/depth 上传）、area→point 近似、bloom 未消费；呈现近似 g=0.5/albedo=0.5 登记，bob 唯一验收真相 |
| shafts（多光柱/spot 锥形态） | 未登记，待该线实测回填 | — | 预览分柱≠验收分柱，须明示（GPU_EVAL §3.2） |
| 防双真相守卫（线8） | 已落可执行守卫，收尾复跑实测通过（下条） | 真仓 violations=0（preview_png=297、ledger_lines=2334）/ 自测负向 4/4 / 入口负向 exit 2 | 见下条残余（zTXt 不解码、无标记冒充测不出） |
| sys 拆分（线8） | sys.rt 998→643 行，管线类型拆出；gpu_build stale 清单已补 sys/pipeline_types.rt 并实证触发重编（下条） | selftest 200 / touch pipeline_types 后 hb_gpu 非 cached 重编 exit 0 | 无（本项残余关闭） |
| fast 画质目标（用户 2026-12-31） | 目标登记，未验数字不预填（下条框架） | —（待各线实测回填：帧时/分辨率/步数/与 bob traced 差异登记） | 确定性步进/屏幕空间 raymarch 近似优先、不用真光追换画质；bob traced 仍验收真相 |
| 真 GPU / llvmpipe 帧率 | 未验 | — | D7：形态预检与帧率宣称分开 |

### 防双真相守卫实测（线8）

- `tools/gpu_truth_guard.ml`（OCaml）：扫 preview/ 全部文件
  ——PPM/PGM/BMP/TGA 在 preview/ 即违规（探针出 PPM、bob
  预览是 PNG），PNG 的 tEXt/iTXt/zTXt 文本块带 GPU 来源
  标记（hb_gpu/swiftshader/vulkan/gpu-clear/gpu 帧）即违规
  （shader_gpu_* 例名是 bob 渲染，不误报）；扫台账/画廊面
  （docs/SIMILARITY.md、preview/README.md、gallery.html、
  index.html、examples_list.txt）——行内以 GPU 帧/渲染/预览
  为来源即违规（陈述禁令本身的行豁免）；并校验
  tools/humanoc.ml 的 gpu 入口拒绝与 build/ 默认输出仍在。
- 真仓实跑：`ocaml tools/gpu_truth_guard.ml` → ok，
  preview_png=297、preview_files=814、ledger_lines=2332、
  violations=0，exit 0。
- 负向探针（守卫自带）：`--selftest` 4/4——干净夹具通过，
  PPM 入 preview、PNG 文本块 hb_gpu 标记、台账 swiftshader
  来源行各恰触发 1 条违规。
- 负向探针（入口）：`ocaml tools/humanoc.ml gpu --out
  preview/x.ppm` 及 `./preview/png/x.ppm`、
  `preview/../preview/x.ppm`、仓内绝对路径、`/tmp/preview/
  x.ppm`、指向 preview/ 的符号链接路径，全部在构建前大声
  失败 exit 2（`gpu --out must not land in preview/`），
  preview/ 无文件落入。正向对照 `--out
  build/gpu-guard-probe.ppm` 不被守卫拦，探针如实 BLOCKED
  exit 3（本机无 ICD），无帧产生、不回退 bob。
- 守卫残余（如实登记）：zTXt 压缩载荷不解码（只扫明文
  keyword）；无来源标记的 GPU 帧改名冒充 PNG 机械上测不出
  ——主防线是入口拒绝 + 来源纪律，守卫是第二道；台账以
  无标记措辞记 GPU 来源测不出。verify 面未加 GPU 检查
  （GPU 帧不进 verify 靠入口/守卫前置拦截）。

### sys.rt 拆分 + 守卫复核（线8，2026-12-31）

- 拆分：`sys.rt` 998/1000 行（距上限 2 行）→ 643 行；图形
  管线常量 + repr(C) create-info 镜像（ComponentMapping …
  RenderPassBeginInfo）移至语义子模块
  `crates/hb_gpu/src/sys/pipeline_types.rt`（372 行），
  `sys.rt` 内 `pub mod pipeline_types; pub use
  pipeline_types::*;` 门面 re-export，调用方
  `use crate::sys::*` 与全部公开名不变（拆分前后公开
  const/struct/fn/type 名单 diff 为空）。extern 声明仍只在
  `sys.rt` 一处（新文件纯类型/常量，AGENTS extern 隔离
  口径不变）；未动 lib.rt/probe_main.rt（他线 fog 接线
  未提交改动在树上，保留未覆盖、未误提交）。
- 实测：`ocaml tools/gpu_build.ml`（--unproved）构建 ok，
  `--selftest` 188 checks ok；SwiftShader ICD 可逆指向
  五模式回归 exit 0——clear 854x480 回读
  rgba(13,140,191,255)、triangle 回读 inside 108228、
  scene 双序 byte-identical（深度 LESS）、geometry 上传
  48v/72i 逐字节、fog 427x240 双 σ 误差 ≤0.44 字节；
  无 ICD `--triangle` BLOCKED exit 3 大声登记。GPU 帧只落
  build/，不进 preview/台账，bob 唯一验收真相。
- 守卫复跑：`ocaml tools/gpu_truth_guard.ml` 真仓 ok，
  preview_png=297、preview_files=814、ledger_lines=2333、
  violations=0，exit 0；`--selftest` 负向 4/4（PPM 入
  preview、PNG hb_gpu 文本标记、台账 swiftshader 来源行
  各恰 1 条）；入口负向 `gpu --out preview/x.ppm` 构建前
  exit 2，preview/ 无文件落入。
- 残余（如实登记）：tools/gpu_build.ml 的 hb_gpu stale
  清单未含 `sys/pipeline_types.rt`——该文件当前有他线
  未提交改动，本线未碰；单独改 pipeline_types.rt 时
  缓存可能不重编，待该文件 owner/协调者补清单一行。
  守卫残余同上条（zTXt 不解码、无标记冒充测不出）。

### 几何/相机层实测（线4，2026-12-31）

- `camera.rt`：Extract 相机口径单源——at/look 为 bob Z-up 米、
  fov_deg 垂直度（hb_camera 实测口径），转 GPU Y-up 右手系
  `(x,z,-y)`（旋转 det+1，位置与法线同映射）；Vulkan clip
  Y 翻 + 深度 0..1（near=0/far=1），列主序 MVP uniform
  std140 144B（mvp@0/model@64/camera_pos@128）。Y 翻使世界
  CCW 三角在 framebuffer 变 CW：culling 管线 frontFace 须
  CLOCKWISE（camera.rt 头注钉死）。near/far Extract 无此面，
  用 hb_camera 默认 0.1/1000 登记，不逐调用点发明。
- `geometry.rt`：顶点布局 stride36（pos@0/normal@12/color@24
  vec3 f32，loc0/1/2）、index UINT32、面色+法线着色 CPU 参考
  `shade_face`（ambient 0.25 + diffuse，shader 须同常量）；
  立方体 24v/36i CCW 向外（selftest 逐面 cross·normal>0）；
  遮挡探针场景红前/绿后两立方体合并一 mesh 两 draw range，
  投影 bbox 重叠、中心深度前<后 selftest pin。上传
  host-visible 先行登记：HOST_VISIBLE|HOST_COHERENT 优先
  （must HOST_VISIBLE，非 coherent 显式 flush/invalidate），
  映射写后逐字节 readback 比对；device-local+staging 是管线
  真画场景后的实测升级项，未做不冒充。深度附件规格
  D32_SFLOAT/DEPTH_STENCIL_ATTACHMENT/aspect DEPTH/clear 1.0/
  compare LESS/write on；MVP descriptor set0 binding0
  uniform buffer vertex stage，layout/pool/set 真创建+update。
  descriptor repr(C) 结构体在 geometry.rt（sys.rt 与管线段
  合计逼近 1000 行上限，extern 声明仍只在 sys.rt，指针
  `*const u8` 调用点 cast，布局 selftest pin）。
- 实测（SwiftShader ICD 可逆指向，同 spike 口径）：
  `hb_gpu_probe --geometry --size 854x480` exit 0——48 verts/
  72 idx（1728+288B）+ uniform 144B 上传逐字节验过，深度
  854x480 D32 分配 1639680B，上传内存 flags=0xf；无 ICD
  `--geometry` BLOCKED exit 3；`--geometry --triangle` 互斥
  exit 2。selftest 本线新增 47 项（独立树 85 checks ok，与线3合并树 134；含 MVP 已知点/绕向/
  遮挡深度/布局 pin；合并树顺手修线3 两处 stale pin：
  fragment SPIR-V 80→76 words、截断点 100 恰在指令边界改
  102）。clear 帧回归 exit 0。
- 集成残余（如实登记，不冒充出帧）：管线线当前是
  gl_VertexIndex 硬编码三角（pipeline.rt：vertex-input 空、
  无 descriptor、depth attachment 空、depth test 关），
  立方体真画还差：带 attribute+uniform 的 vertex/fragment
  shader（手写 SPIR-V 或生成链）、vertex input descriptions、
  render pass/framebuffer 加深度附件、bind vertex/index/
  descriptor + drawIndexed 两 range。届时 readback 判据已
  登记在 geometry.rt：主体非 clear 像素比 (0.03,0.60)、
  重叠中心红占优（前后两种 draw 顺序都须成立，证深度非
  画家序）、后方独占像素绿占优。本节无 GPU 帧产生。
  另登记：`--triangle` 本机 SwiftShader 实跑 segfault
  （SPIR-V OpName word count 报错，线3 shader 在修中），
  非本线改动面，clear/geometry 两模式不受影响。

### scene.json 消费端实测（线5，2026-12-31）

- 形态：`scene_package.rt` 严格解析 humanoc-gpu-scene/2
  （规则逐条镜像 hb_render gpu_scene_check：缺/未知/重复键、
  悬空引用、孤儿 env 修饰、越界、尾随垃圾全大声失败；
  null 保持 None、stated 0 与 null 区分、坐标已 Y-up 不再
  转换、σ 原样、sun at/look 语义不混 webgpu-scene/1）；
  `scene_glb.rt` 真读 part GLB（POSITION/NORMAL/index，
  byteStride/accessor offset honoured；sparse/外部 buffer/
  node TRS/skins/animations 大声拒，TEXCOORD 等未消费属性
  具名登记不静默丢，GLB material 不读、scene.json 为单源）；
  `scene_consume.rt` 降级：可见 part TRS（Euler XYZ Y-up
  同 producer 矩阵约定）+ 法线逆转置 + material baseColor
  入顶点色、draw range/material/shadow/lod、camera verbatim
  入 GpuCamera+MVP uniform、light/material/environment/
  clear/counts 入 scene uniform 4192B（null=0+stated flag 0，
  power 原样未发明 998 校准，material cap 64 大声拒）、
  environment verbatim 入 fog plan（σ/1/h/exposure/bloom）。
  上传经 geometry_upload 通用链（geometry.rt 拆分守 1000
  行）host-visible 逐字节 readback + depth + MVP descriptor。
- 实测：selftest 171 checks ok（本线 scene_selftest 36：
  样本包=producer sample_convertible 值逐字段、visor TRS/
  法线、uniform readback pin、null/stated-zero、12 包负向
  + GLB/消费负向）；fixture 包（frame7，tools/glb.ml 真
  GLB）`--scene-package` SwiftShader exit 0：draws 2
  （hat invisible 跳过且不读其 GLB）48 verts/72 idx、
  uniform 4336B、depth 854x480；无 ICD exit 3 BLOCKED；
  缺文件/未知 view exit 1。--geometry/--triangle 回归
  exit 0。无帧宣称，bob 唯一验收真相。
- 残余（如实登记）：pipeline draw 与 fragment
  light/material/environment 真消费未接（scene uniform
  已上传待 shader 绑定）；fog march uniform 未打包
  （fog_pass 相机/高度轴 Z-up 约定 vs 本世界 Y-up、fog
  lights 需 998 校准单源 + volumetric 子集规则，>8 不截断）；
  material preset 字符串无 shader 面、只入 draw 报告；
  bounds_delta 只报告（Extract bounds 非保证 GLB 派生）；
  producer CLI 出口后由线7 落（下条）；near/far/ortho 半高用
  camera.rt 登记默认（包内无此面）。

### scene 包真 draw 实测（线2，2026-12-31）

- 形态：`package_shader.rt` 手写 SPIR-V（vertex 214 words：
  attribute loc0/1 + MVP uniform set0/binding0 → world
  pos/normal varying；fragment 1600 words：scene uniform
  set0/binding1 4192B + push constant {material_index,
  camera_pos} 32B 逐 drawIndexed 写）。fragment 真消费：
  lights[16] 四种（sun 998 校准因子 ~1/π、point/area/spot
  /(4π) 逆平方、area facing、spot 真 cone——包 v2
  angleDeg/blend smoothstep，unstated 回退 facing 不发明）、
  materials[64]（baseColor/alpha、mask discard 真执行、
  blend alpha 写出但混合关登记、metallic+roughness 双
  stated 才开 specular、unstated 不发明默认）、environment
  （background×strength ambient、σ 原样解析距离雾+高度
  falloff、exposure stops；bloom 需 post pass 未消费登记）。
  `scene_setup::setup_package` 与 occlusion 立方体共用
  setup_common（colour+depth D32 附件、vertex input
  stride36、depth LESS+write、cull BACK/double-sided 时
  NONE 单管线登记），`scene_frame::submit_frame` 共用提交
  （bind vertex/index/descriptor + push + drawIndexed +
  barrier + copy readback）。`package_verify.rt` 纯判据 +
  CPU shade mirror + 三 mutation（lights-off/env-darken
  -3 stops/materials-invert）。
- 实测（SwiftShader ICD 可逆指向）：fixture 包（frame42，
  红前/绿后两真 GLB 立方体重叠、sun/area/point/spot 四灯、
  双 stated PBR、fog env）`--scene-package --size 854x480`
  exit 0：subject 47793/409920、mean rgb(99,143,43)、中心
  rgb(213,33,23) 红占优（前立方体遮挡）、后独占
  rgb(34,207,56)、角 clear (13,13,20) 精确、红/绿占优
  17424/30369 px；逆序 draw 帧字节等同（depth 非画家序）；
  三 mutation 各 47793/47793 subject 像素动、mean channel
  delta 80.19/83.51/165.49、clear 不动（fragment 真读
  灯/环境/材质）。无 ICD exit 3 BLOCKED 大声登记；
  未知 view/缺文件 exit 1、模式互斥 exit 2；selftest
  200 checks（本线 +12：spirv pin/shade mirror/mutation/
  synthetic verify+diff/负向）；--scene/--triangle/clear/
  --geometry 回归 exit 0。GPU 帧不进 preview/台账，bob
  唯一验收真相。
- 残余（如实登记）：bloom post pass 未落（env3 只入
  uniform 不消费）；blend 材质 alpha 写出但管线混合关
  （真混合+排序未落）；double-sided 全场景 cull NONE
  单管线（逐 draw 管线切换未落）；shadow 只报告不采样
  （无 shadow map）；fog 是解析距离雾，raymarch 体积是
  fog 线帧不重复；producer CLI 出口后由线7 落（下条）；真 GPU/llvmpipe 帧率未验（D7）。

### producer CLI 出口实测（线7，2026-12-31）

- 形态：包升 `humanoc-gpu-scene/2`（spot angleDeg/blend +
  part node 进包，旧 /1 大声拒）；`ocaml tools/humanoc.ml
  example <name> --gpu-scene-out FILE.json [--size WxH]`：
  main.rt ECS+Extract→等价校验→hb_cli `gpu-scene-export`
  （BuildSnapshot→ExtractedScene→hb_render 写出器→消费门
  写前+回读双过）→scene.json+GLB 并排；`render --project`
  同形。bounds 真 GLB POSITION min/max 派生（@node 含 node
  TRS），无 Extract 面通道/fur/rig/clips 大声拒，bob-only
  knobs 与 clearColor 缺省 note 明示。preview/ 路径、坏
  路径、未知/冲突 flag exit 2，不回落 bob。
- 实测：cornell 真链 exit 0（18 entities，env 全 null，
  camera/area/颜色逐字段核对），hb_gpu --scene-package
  SwiftShader exit 0（draws 7、bounds_delta 全 0.0000、
  subject 129431/409920、逆序字节等同），无 ICD exit 3；
  volumetric_fog 真链 exit 0（8 entities，σ0.08、spot
  angleDeg95/blend0.19、sun at Y-up [0.544,0.838,-0.044]、
  hall node Cube bounds x±3.16/y0.016..6.32 逐字段核对），
  hb_gpu 消费大声拒 node TRS exit 1（消费残余，包真值）；
  hb_cli selftest ok、hb_gpu selftest 200。GPU 帧不进
  preview/台账，bob 唯一验收真相。
- 残余：消费端 node TRS 应用未落（下条已落）；材质
  clearcoat/sheen/贴图等无 Extract 面（producer 拒）；
  frameId 静态 0。

### 消费端 GLB node TRS 实测（线5，2026-12-31）

- 形态：新增 `scene_node.rt`（scene_glb 拆分守 1000 行）：
  node 世界变换 = 祖先链 root->leaf 合成，每 node 或
  column-major matrix 或 T*R*S（translation、单位四元数
  rotation、scale，glTF 序、互斥）；烘焙进 position、
  法线逆转置、镜像（负行列式）翻绕向保 front face。
  消费端世界变换 = 包 TRS ∘ node TRS（与 producer
  bounds 同序：node 在内、part 在外，不双套）。@node
  只读该 node mesh+祖先链（子/兄弟几何不拉入，同
  producer @node bounds；无关 node 如灯的变换不解析）；
  无 node 名遍历默认 scene、每 mesh node 一实例（同
  mesh 两 node = 两实例），scene 外 node 不消费；无
  nodes 时全 mesh identity。畸形大声拒：数组长度错/
  非有限/四元数非单位/scale 零分量/matrix+TRS 并存/
  matrix 投影或奇异/children 越界·共享·环/skin·morph
  面。draw 报告加 node_instances/node_trs。
  package_verify subject 上限 0.95 取消（只留 >0.005）：
  构图是场景真相非正确性，室内场景合法填满画面；
  证明力在三 mutation+逆序字节等同+clear 不动，不变。
- 实测：volumetric_fog 包真链重生成（8 entities）后
  hb_gpu `--scene-package` SwiftShader 854x480 exit 0
  （此前拒 node TRS exit 1）：hall 456 verts/1080 idx、
  node_instances 1、node_trs true、bounds_delta 0.000000
  （包 bounds 含 Cube scale [3.16,2.37,6.74]+translation
  y2.38，消费烘焙后逐分量吻合）；subject 408923/409920
  （0.9976，相机在 hall 内、clear 仅 997px）、mean
  rgb(107,107,107)、三 mutation 分别动 350326/396004/
  408923 subject 像素且 clear 不动、逆序字节等同。
  selftest 227（本线 +27：祖先链合成/遍历等同/双实例/
  scene 外不消费/matrix/镜像翻绕向/无关畸形 node 选中
  放行而遍历拒/13 畸形 TRS 负向/环·共享·未知·无 mesh/
  包∘node 顺序/全 subject 室内帧接受）。
- 残余（如实登记）：producer bounds 无 @node 时仍是全
  mesh 原始并集（不含 node TRS），与消费端默认 scene
  遍历口径不同，差只进 bounds_delta 报告；GLB material
  （doubleSided/baseColorFactor/法线贴图）仍不读，
  scene.json 为单源（preset=gltf 的 hall 包内
  doubleSided=false、baseColor 白，与 GLB 0.8 灰不一致，
  属 producer/Extract 面残余）；TEXCOORD 等未消费属性
  具名登记不变。GPU 帧不进 preview/台账，bob 唯一
  验收真相。

### 收尾守卫 + fast 目标框架（线8，2026-12-31）

- stale 清单补齐：`tools/gpu_build.ml` hb_gpu stale 清单
  补 `sys/pipeline_types.rt`（上轮线8残余关闭）。实证：
  touch 该文件后 `ocaml tools/gpu_build.ml`（--unproved）
  hb_gpu 非 cached 真重编、exit 0，`hb_gpu_probe
  --selftest` 200 checks ok。清单其余新模块由各 owner
  线同步登记，本线不代填。
- truth_guard 复跑：`ocaml tools/gpu_truth_guard.ml`
  真仓 ok，preview_png=297、preview_files=755（本地
  清理生成物 staging 后）、ledger_lines=2334、
  violations=0，exit 0；`--selftest` 负向 4/4（PPM 入
  preview、PNG hb_gpu 文本标记、台账 swiftshader 来源
  行各恰 1 条）；入口负向 `gpu --out preview/x.ppm`
  构建前 exit 2、preview/ 无文件落入。守卫残余不变：
  zTXt 压缩载荷不解码、无来源标记的 GPU 帧改名冒充
  PNG 机械上测不出，主防线是入口拒绝 + 来源纪律。
- **fast 目标（用户 2026-12-31）**：fast 尽量不要光追，
  画质接近 PlayCanvas。GPU/fast 路径确定性步进 /
  屏幕空间 raymarch 近似优先（半分辨率 march、几何
  深度截断、独立 composite、逐灯 bounding quad、
  shadow atlas 螺旋采样、时域/双边上采样等 PlayCanvas
  形态），速度与画面干净优先，不用真实光线追踪
  （Monte Carlo 路径追踪）换画质；近似参数（步数、
  分辨率、相位函数、albedo 等呈现近似）逐项登记，
  与 bob 的差异不冒充等价。**bob traced 仍是唯一
  验收真相**：preview/画廊/相似度台账/verify 只认
  bob traced（或注册口径）帧，fast/GPU 帧永不进
  验收面，调参终值只认 bob 帧。
- 本轮前进展回填框架（不预填未验数字）：各线回填时
  按上表格式登记——状态（实测/未验分开）、证据
  （commit + 命令 + exit/帧证据）、残余（未做/未验
  项）；fast 画质回填须含帧时口径（设备/分辨率/
  步数，SwiftShader CPU 证据不宣称真 GPU 帧率）、
  近似清单与 bob traced 差异登记。未实测项写
  「未登记，待该线实测回填」，不写推算数字。

### scene 包几何雾深度实测（线1，2026-12-31）

- 形态：`--scene-package scene.json --fog`，包 draw MRT
  写 L_surf + R32F 线性 forward 深度（package_fog_shader
  为包 fragment 五处机械补丁：out1/push forward 48B/
  深度 compute-store，1673 词自测钉），march 在 Z-up
  帧采样 binding1 深度截断（包 Y-up 经 (x,-z,y) 旋转，
  高度=包 Y 精确），独立 composite L_surf·T+L_ins。
  确定性 32 步屏幕空间 raymarch + HG，无真光追
  （fast 目标口径）；解析雾标志在几何 uniform 副本
  清除，雾只施加一次。细节/口径 docs/FOG_CHANNEL.md §13。
- 证据：producer 出口 volumetric_fog 包（σ0.08、3 灯、
  hall 1 draw）SwiftShader 427×240 exit 0；双 σ
  lights-off 闭式（对回读深度纹理）误差 0.25 字节
  （门 2.5，σ0.08 场景原样 + σ0.24 ×3 探针登记）；
  遮挡截断 67083px 分离 46.2 vs 预测 46.4 字节；
  前景 102227px/深度均值 7.12m、sky 253px；
  lights delta 108.74 字节。无 ICD BLOCKED exit 3，
  无 σ 包 loud exit 1，探针 --fog 回归 exit 0。
- 残余：无 shadow atlas 致 sun/spot inscatter 无遮挡
  （帧均值 192 vs 无雾包帧 107，含无 tonemap 呈现
  校准，未冒充 PlayCanvas 画质）；同分辨率 composite
  无双边/history；area→point 近似；>8 灯 loud 拒绝；
  bloom/blend 既有残余；真 GPU 帧率未验。bob traced
  唯一验收真相，GPU 帧不进 preview/台账/verify。

### 反射段雾步进 GPU 实测（线7，2026-12-31）

- 形态：`--fog-reflection` 全屏 pass（雾分辨率
  scale 0.5），手写 SPIR-V 1675 词确定性步进反射段
  （同主 march 积分器、HG 以反射方向为视线方向、
  高度密度、dir/point/spot、IGN jitter、early exit、
  截断 max_distance），不用真实光线追踪（fast 目标
  口径）；descriptor binding0 FogParams 720B +
  binding2 segment 48B（binding1 阴影未绑残余），
  输出 vec4(L_refl_fogged, T) 回读。细节
  docs/FOG_CHANNEL.md §14。
- 证据：SwiftShader 427×240 exit 0，9 案例回读
  误差 ≤0.50 字节（门 2.5）：镜面映雾解析式
  mean (43,43,48,104)、无雾 σ=0/d2=0 恒等
  (26,20,15,255)、截断 d2=1000→30
  (51,52,62,42)、环境、point/spot+高度 CPU 镜像、
  glossy/非单位哨兵全零。无 ICD BLOCKED exit 3；
  --fog 回归 exit 0；fog 自测 82（registry 10 条）、
  reflection 自测 31（hb_gpu 总数含他线在途，不单报）。
- 残余：glossy 路径长 blocked（bob 无 per-bounce
  路径长度，CPU loud 拒绝 + shader 哨兵，不假修）；
  逐像素反射段 G-buffer 与双段合成未落；binding1
  阴影未绑；RGBA8 回读（RGBA16F 生产缓冲未落）；
  GLSL/WGSL 源未编译、真跑手写 SPIR-V 等价形。
  bob traced 唯一验收真相，GPU 帧不进
  preview/台账/verify。

### 消费端 TRS 合成硬化（线8，2026-12-31）

- 背景：node TRS 本体已由线5 落地（上「消费端 GLB node
  TRS 实测」，volumetric_fog 包 exit 1→0）；本节复核真链
  并补合成层两处真缺口，不重复造轮子。
- 修复一（包级镜像绕向）：scene_consume 此前只在 node 层
  翻绕向，package scale 奇数负分量（det<0，包门放行）
  的镜像 part 绕向不翻、会被 backface culling 误杀。
  现按 scale 符号奇偶（不用乘积，防极小分量下溢丢号）
  翻绕向；node∘package 双镜像翻两次回原序。
- 修复二（断开环静默）：node_graph 此前不查全图环，
  与 scene roots / selected 链断开的 children 环（及
  self-child 孤儿）被静默忽略。现全图 parent 链戳记
  查环，与 shared child 同口径大声拒；无关 node 的 TRS
  值仍不解析（线5 口径不变）。
- 探针 +21（hb_gpu selftest 311→332）：同 node T*R*S 序
  （scale 先于 rotation，S*R 假序可区分）、剪切 matrix
  法线逆转置（naive m*n 可区分）、selected 子几何不
  拉入 vs 全场景双实例、断开环双形态拒 + self-child
  拒、祖先 skin/weights 拒、node scale/translation
  溢出拒、无 nodes identity、无 scenes 无父根、多
  scene 默认索引、重复 root/root 兼 child/scene 索引
  越界/空 roots 拒、包镜像绕向、双镜像回原序、包
  scale 溢出拒。
- 实测：producer 真链重生成两包（volumetric_fog 8
  entities、cornell 18 entities，消费门写前+回读过）
  后 SwiftShader 真跑——volumetric_fog 854×480 exit 0
  （hall node_trs true、bounds_delta 0.000000、subject
  408923/409920、mean 107、三 mutation 动
  350326/396004/408923 且 clear 不动）；cornell exit 0
  （7 draws、bounds_delta 全 0、subject 129431）；
  volumetric_fog --fog 427×240 exit 0（双 σ 误差 0.25
  字节、截断分离 46.2 vs 预测 46.4）；镜像探针包
  （hall package scale [-1,1,1]）exit 0、subject
  409920/409920、mean 107——绕向翻转后室内面不被
  cull 塌成 clear；无 ICD BLOCKED exit 3。
- 残余（如实登记）：producer bounds 无 @node 原始并集
  口径差、GLB material 不读（线5 残余不变）；TEXCOORD
  等未消费属性具名登记不变。GPU 帧不进 preview/台账，
  bob 唯一验收真相。

## shadow atlas 喂主 march（2026-12-31 线1）

- 形态：主 march uniform 720B 前缀字节兼容 + shadow
  appendix 至 1376B（atlas_params + 8×{view_proj,
  slot}，每灯 misc.y/z enable/intensity）；march
  set0/binding2 真绑 D32 atlas 比较采样（nearest
  LESS_OR_EQUAL），每灯每步恰一 tap、golden-angle
  2.39996 半径 1 texel 螺旋、slot 内缩半 texel clamp、
  frustum 外/disabled 精确 lit、intensity 折叠；
  dir/point/spot 全可 shadow（ambient 除外）。手写
  SPIR-V 2208 词（Dref tap 入主 march）。细节
  docs/FOG_CHANNEL.md §15。
- 实测（SwiftShader CPU ICD 可逆指向，非真 GPU、
  不报帧率）：--fog 三帧 exit 0，双 σ 误差 ≤0.46、
  shaft gain +13.1/+23.8、截断分离 B +9.9 不变；
  遮断帧 gain +3.2 vs clear +23.8、左 +0.0 vs +34.2、
  右 lit +8.7 vs +12.9、wall/control delta 0.00
  （CPU mirror 预估 3.0/左杀/右亮吻合）。包帧回归
  exit 0 数字不变（clear atlas+灯禁用）。无 ICD
  BLOCKED exit 3。hb_gpu selftest 353（本节
  fog_shadow 纯探针 +21）、fog 自测 95。
- 残余（如实登记）：atlas producer 仍 CPU 上传
  texels、无 shadow render pass，包 occluder 不
  shadow 包雾；omni cube-face/cascade 仍 CPU 契约
  未 GPU 真跑；nearest 单 tap 无硬件 PCF；前缀
  shadow_view_proj legacy 未用；GLSL/WGSL 源同步
  未编译（无工具链）。bob 唯一验收真相，GPU 帧
  不进 preview/台账/verify。
  （producer 残余已由下节 §17 落地替代。）

### shadow atlas producer render pass 实测（线2）

- 形态：`fog_shadow_producer.rt` depth-only render
  pass，场景几何从灯 view-proj 渲染进 atlas slot
  viewport（scissor=slot、D32 LESS、clear 1.0、
  final depth-stencil-read-only），喂主 march
  binding2，替代主 march 路径 CPU texel 上传；
  探针 occluded=occluder box range+cast-only caster
  quad，clear/包帧=producer clear-only。细节
  docs/FOG_CHANNEL.md §17。
- 实测（SwiftShader）：--fog exit 0 数字与 CPU
  上传基线逐项相同（occ gain +3.2 vs clear
  +23.8、左 +0.0 vs +34.2、右 +8.7 vs +12.9、
  wall/control delta 0.00）；包帧 exit 0 数字
  不变；--fog-local 回归 exit 0；无 ICD BLOCKED
  exit 3；fog_shadow 自测 +8。
- 残余：包灯 per-light VP 未派生（包 occluder
  仍不 shadow 包雾）；多灯逐 slot 编排、indexed
  包几何 caster、omni/cascade、硬件 PCF 未落。
  bob 唯一验收真相，GPU 帧不进 preview/台账。

### 雾双边上采样 + TAA 实测（线2）

- 形态：`--fog-upsample` 全分辨率 composite
  （854×480，雾缓冲 427×240 半分辨率）：手写
  SPIR-V 922 词，binding0 uniform + 1 scene +
  2 fog_half + 3 depth_full + 4 depth_half +
  5 fog_history，2×2 深度感知双边 tap
  exp(−|Δdepth|/σ_d)，MRT out0 colour +
  out1 history 双图 ping-pong，IGN jitter
  frame×0.61803399 黄金比轮换 + EMA α=0.2
  （首帧 α=1）。CPU 参考/探针判据
  fog_upsample.rt，细节 docs/FOG_CHANNEL.md §16。
- 实测（SwiftShader CPU ICD 可逆指向，非真
  GPU、不报帧率）：四案例 exit 0，signed 边缘
  渗漏双线性 +0.0115/+0.0111（单帧/TAA）→
  双边 −0.0015/−0.0020，条纹 RMSE 单帧
  0.03201 → TAA16 0.01065，回读 vs CPU
  mirror mean err ≤0.231B、max ≤2B。无 ICD
  BLOCKED exit 3；--fog/--fog-local 回归
  exit 0。fog_upsample 自测 +34。
- 残余（如实登记）：半分辨率雾生产者 CPU 上传
  探针 texel 已由 §18 真接链 supersede（本探针
  保留为 composite 数学单元探针）；history
  RGBA8 探针形（生产 RGBA16F 未落）；相机运动
  reprojection/历史失效未做；GLSL/WGSL
  composite 源未编译。bob 唯一验收真相，GPU
  帧不进 preview/台账/verify。

### 雾 march→双边+TAA 真接链（线1）

- 形态：`--fog-chain` 几何 full+half 双深度 →
  march half-res RGBA16F 直绑 composite fog_half
  → 双边+TAA full-res，零 CPU fog/scene/depth/
  history 上传（history GPU clear）；三案例各
  16 帧（双 σ + occluded→clear TAA transition）。
  细节 docs/FOG_CHANNEL.md §18。
- 实测（SwiftShader）：854×480 exit 0，双 σ
  误差 ≤0.49B、边缘带分离 B +9.8、shadow occ
  gain +4.2 vs clear +21.1、TAA lag +7.7 /
  recovered +20.5 与 EMA 预测吻合；无 ICD
  BLOCKED exit 3；--fog/--fog-upsample 回归
  exit 0。selftest 399（chain +12）。
- 残余：包帧未接本链、history RGBA8、无
  reprojection、局部灯 quad 未并入、真 GPU
  帧率未验。bob 唯一验收真相，GPU/fast 帧
  不进 preview/台账/verify。

## 残余 / 下一节门槛

1. Extract environment 面（GPU_EVAL D2）未扩：GPU 场景
   渲染开工前先落，防双真相（§2.3 五机制缺一不接）。
2. 无窗口/swapchain、无 pipeline/descriptor/shader：
   骨架只有 instance/device/queue/image/buffer/command/
   fence 子集，够清屏不够画场景。
3. 真 GPU / llvmpipe CI 帧率未验；「实时/scrub」收益
   不许宣称（D7）。
4. 探针只取 device[0]、单队列、单帧：多设备选择、
   时域累积、raymarch 体积（D6）均未做。

### fast 去光追效果对比图（用户要看，2026-12-31 傍晚）

- 现跑（SwiftShader ICD 可逆指向，build/hb_gpu_probe，
  selftest 465）：--fog-chain / --fog-upsample / --fog /
  --ssr / --ssao / --scene 及 --scene-package
  volumetric_fog --fog、cornell 包，全部 exit 0 出帧。
- 对比图仓外 proactivity/2026-12-31-evening/
  fast_compare.png（1280x720 四宫格，标注 FAST 非验收）：
  bob traced volumetric_fog（噪点糊）vs fast 同场景包
  fog（干净无噪但洗白，producer-clear atlas+灯
  shadow-disabled 已登记残余）；fast fog-chain 光柱
  （干净锐、无噪，探针场景）vs bob traced shafts。
- 诚实口径：fast 帧无蒙特卡洛噪点是真，画质未达
  PlayCanvas 也是真（洗白、材质/纹理面未全接）；
  shafts 同场景 fast 帧未出（OCaml 工具链本机消失，
  producer 产不出 shafts scene 包，待恢复后补）。
  bob traced 仍唯一验收真相，fast 帧不进
  preview/台账/verify。

### SPIR-V 消费门 + 真创建（线2，2026-12-31）

- 形态：`spirv_consume.rt` 严格 word 流消费面，
  为 emitter（线1 hb_pc_spirv）输出进 hb_gpu 预备，
  手写模块同门：header（magic/字节序翻转单独报、
  version 1.0..=1.6 结构面、bound 1..=0x400000、
  schema 0）、截断（header 不足/零 wc/指令越界/
  字节流非 4 倍数不填充）、未知/不支持 opcode
  （核心集至 332 减 spec 空洞，扩展 opcode 如
  4416 大声拒、待登记 operand 形）、段序
  （capability→memory model→entry→debug/annotation/
  类型/全局→function）、entry 形（单 entry 契约、
  模型须 Vulkan stage、name NUL 终止 printable、
  interface id 界内不重复、fragment 须
  OriginUpperLeft、entry id 须 OpFunction 定义）、
  result id 非零/界内/SSA 不重复、Shader capability
  与 Logical+GLSL450/Vulkan memory model 必备。
  产出创建计划 SpirvPlan（stage flag/code_bytes/
  bound/entry 名与 id/指令与函数数）；字节流入口
  plan_spirv_bytes 同门。旧 validate_spirv 轻走查
  不动，帧路径照旧。
- 版本口径：结构面收 1.0..=1.6 并登记确切版本，
  创建门 require_create_version 只放 1.0（现
  Vulkan 1.0 instance pin）；1.3 模块计划通过、
  创建大声拒，不降级。instance pin 移动前此为
  登记残余。
- 等价/差异登记：HAND_MODULES 登记仓内 23 个手写
  const 模块（7 vertex + 16 fragment，generator 0、
  SPIR-V 1.0、entry main），运行时 patch 的 planar
  main fragment 另行严格计划；compare_spirv 给
  word 级差异报告（identical/first_diff/差异词数/
  bound/entry 同名/同 stage），任一侧非法大声 Err
  不做 diff。identical 只指字节等同，不宣称语义
  等价；emitter 首个模块落地后以此对登记表比对。
- 实测：selftest 646→717（+71：登记表 23 严格
  计划 + patch 模块 + 字节往返 + compare + 变异
  电池约 30 项逐项拒且理由命名），--unproved
  预编译 std .rti。`--spirv-module` SwiftShader
  ICD 可逆指向真创建最小对 exit 0（vertex 142 词
  bound 28、fragment 78 词 bound 14，未知 opcode
  变异体在驱动前被门拒 mutant_refused true）；
  无 ICD BLOCKED exit 3 不回落；--triangle 同对
  SwiftShader 64x64 readback 回归 exit 0。
  SwiftShader 是 CPU Vulkan，非真 GPU，帧率未验。
- 残余（如实登记）：emitter 模块尚未真过此门
  （线1 hb_pc_spirv 在建，未消费、未比对）；
  SPIR-V >1.0 创建被 Vulkan 1.0 pin 挡；扩展
  opcode >332 不支持大声拒；单 entry 契约（多
  entry 模块拒）；门不做类型检查（驱动
  vkCreateShaderModule 为类型校验者，本机无
  spirv-val）；GLSL/WGSL chunk 编译仍 blocked
  （Mesa 仅校验 oracle，无 SPIR-V 产出）；emitter
  模块进 pipeline 绘制未落（现绘制仍手写对）。
  bob traced 唯一验收真相，GPU/fast 帧不进
  preview/台账/verify。

### emitter 模块喂消费门 + word-diff 对账（线2，2027-01-01）

- 形态：`spirv_emitter_gate.rt` 把 hb_pc_spirv emitter
  运行时生成的三证明模块（fullscreen vertex /
  triangle vertex / solid fragment，色 = 手写
  TRIANGLE_RGBA）喂 spirv_consume 严格门：
  plan_spirv_module + require_create_version（1.0）+
  字节流往返（words_to_bytes→plan_spirv_bytes +
  words_from_bytes 逐词等同）+ 双校验对账（emitter
  validate_module 与消费门独立实现，version/
  generator/bound/词数/指令数/函数数/capability 数/
  entry model+name+id 全须一致，分歧即 Err）+
  compare_spirv 对 HAND_MODULES 最近手写模块
  word-diff 登记。接线：tools/gpu_build.ml 注册
  hb_pc_spirv crate（core/std 预编译 .rti 复用，
  --unproved），hb_gpu 依赖之；hb_cli/build.ml 不动。
- 登记实数（selftest pin，漂移大声、改 pin 须同
  commit 改本文与 PC_SPIRV.md）：fullscreen
  144w/bound27/iface2/35 指令 vs fog fullscreen
  vertex（189w/bound37，带 varying）differing 174、
  first_diff 词 3（bound）；triangle 144w/bound27
  vs 手写 triangle vertex（142w/bound28，同常量
  ±0.75）differing 98、first 3；solid fragment
  78w/bound13/iface1/21 指令 vs 手写 triangle
  fragment（78w/bound14，同色）differing 36、
  first 3。三者均非 byte-identical（id 分配/布局
  不同），same entry main、same stage；identical
  只指字节等同，不宣称语义等价或不等价。
- 自测：756（717→+39）：登记 pin、生成确定性
  （两次逐词等同）、gated 词与报告一致、变异电池
  （未知 opcode 4416/截断/字节序翻转/bound 缩小
  双校验同拒、奇数字节流拒不填充）、版本分裂
  （1.3 词流 plan+结构校验过、创建门大声拒不
  降级）、lowering blocked 面（compile_glsl/
  wgsl_to_spirv 恒 blocked=true Err、注册表 6 项
  含 GLSL/WGSL）。
- 实测：`--spirv-module` SwiftShader ICD 可逆指向
  exit 0：手写对（142w/b28 + 78w/b14）+ emitter
  三模块（144w/b27、144w/b27、78w/b13）全经门
  真 vkCreateShaderModule 创建销毁，
  mutant_refused 与 emitter_mutant_refused 均 true
  （变异体驱动前拒）；无 ICD BLOCKED exit 3 不
  回落；--triangle 854x480 readback 回归 exit 0。
  SwiftShader 是 CPU Vulkan，非真 GPU，帧率未验。
- 残余（如实登记）：GLSL/WGSL → SPIR-V lowering
  未做（emitter ≠ compiler，无 frontend；chunk
  文本仍喂不了此门，hb_pc_graphics Shader.ready
  仍 false / compile_blocked 仍 true）；emitter
  模块进 pipeline 绘制未落（只验 module 创建，
  绘制仍手写对）；SPIR-V >1.0 创建被 Vulkan 1.0
  pin 挡；扩展 opcode >332 大声拒；单 entry
  契约；门不做类型检查（无 spirv-val，驱动为
  类型校验者）；fullscreen diff 对手带 varying，
  非同接口等价对。bob traced 唯一验收真相，
  GPU/fast 帧不进 preview/台账/verify。

### lowered lit-minimal 对过门 + draw 回读（线6，2027-01-01）

- 形态：GLSL 子集 frontend（hb_pc_spirv glsl_lower，
  线3）落地后，`spirv_emitter_gate.rt` 新增 lowered
  lit-minimal 对：vertex（gl_VertexID 三元定位
  fullscreen 三角 + vColor out）/ fragment（vColor
  in + swizzle 拼接 + pcFragColor0 out，色 =
  TRIANGLE_RGBA），源文本与 hb_pc_spirv main.rt 探针
  对逐字同（该 root 是二进制非库导出，故复制登记，
  word pin 抓任一侧漂移）。降低只走 contract 门
  （AssembledShader + ShaderCompileUnit::try_lower，
  LoweredFromAssembly 唯一构造点，source hash 对钉）；
  产物喂同一消费门：strict plan + 1.0 创建门 + 字节
  往返 + 双校验对账 + word-diff 双登记（对手写
  HAND_MODULES 与对 emitter 证明对）。
- 登记实数（selftest pin）：lowered vertex
  236w/bound42/iface3 vs fog fullscreen vertex
  （189w/b37）differing 219、vs emitter fullscreen
  （144w/b27）differing 223；lowered fragment
  147w/bound23/iface2 vs 手写 triangle fragment
  （78w/b14）differing 133、vs emitter solid
  （78w/b13）differing 132；first_diff 均词 3，均非
  byte-identical，same entry main、same stage；
  identical 只指字节等同，不宣称语义等价。
  （2027-01-01 线1 math builtin 节刷新：前端
  uniform/matrix/sampler/ctrl 多轮落地后词流漂移，
  旧 pin 221w/132w 已过期，hb_gpu selftest 当时
  实红；按实测更新 pin 后 783 绿。）
- 旧探针更新：emitter-gate 自测原「void main(){}
  期望 blocked」已被真 lowering 推翻，换新口径——
  空 main 子集内真降且过门；modf out 参数形态
  （注册残余；uniform/texture/math builtin 已真降）
  仍 blocked=true 且命名 modf，
  其 compile unit 保持 ready=false /
  compile_blocked=true / 无半挂载；WGSL 仍 blocked。
  子集 unit ready=true 只作用域于其源文本，
  executed 在编译面恒 false；hb_pc_graphics
  Shader.ready 仍 false / compile_blocked 仍 true。
- 自测：756→783（+27）：lowered pin/contract
  ready+hash/确定性/gated 一致/变异电池（未知
  opcode 4416/截断/字节序翻转/bound 缩小双校验
  同拒）/readback 期望负探针（clear 色帧、单像素
  翻转、短 buffer 全拒），--unproved 预编译 std
  .rti。并发线 hb_pc_spirv 在途改动期间以 HEAD
  archive + 本线五文件隔离副本构建验证。
- 实测：`--spirv-module` SwiftShader ICD 可逆指向
  exit 0：手写对 + emitter 三模块 + lowered 对
  （236w/b42、147w/b23）共七模块全经门真
  vkCreateShaderModule，三类变异体
  （mutant/emitter_mutant/lowered_mutant_refused）
  均 true 驱动前拒；lowered 对进真 graphics
  pipeline draw(3)，64x64 回读 4096 像素、默认
  854x480 回读 409920 像素全验（每像素 =
  fullscreen 色 ±2，clear 色不同故死管线必红）；
  无 ICD BLOCKED exit 3 不回落 bob；--triangle
  64x64 readback 回归 exit 0。SwiftShader 是 CPU
  Vulkan，非真 GPU，帧率未验；探针帧不进
  preview/台账/verify。
- 残余（如实登记）：完整 lit 仍降不了（uniform
  block 布局/mat4/texture+builtin 函数库/控制流
  是下一批墙，chunk 文本仍喂不了此门）；WGSL
  frontend 未做；emitter 证明模块本身仍只验
  module 创建未进 pipeline（绘制的是 lowered 对）；
  SPIR-V >1.0 创建被 Vulkan 1.0 pin 挡；扩展
  opcode >332 大声拒；单 entry 契约；门不做类型
  检查（无 spirv-val，驱动为类型校验者）。
  bob traced 唯一验收真相，GPU/fast 帧不进
  preview/台账/verify。
