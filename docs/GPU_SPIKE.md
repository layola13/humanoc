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
| 场景（Extract environment 面 D2 + GPU 消费） | 未登记，待该线实测回填 | — | D2 未落前 GPU 不消费场景（AGENTS.md） |
| fog（raymarch 体积，σ 原样映射） | 未登记，待该线实测回填 | — | 步数/相位 g 等呈现近似须逐项登记 |
| shafts（多光柱/spot 锥形态） | 未登记，待该线实测回填 | — | 预览分柱≠验收分柱，须明示（GPU_EVAL §3.2） |
| 防双真相守卫（线8） | 已落可执行守卫，实测通过（下条） | 本节守卫证据 | 见下条残余 |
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
