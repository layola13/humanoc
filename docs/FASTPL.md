# `--fastpl` 契约（humanoc 自有 GPU fast 入口）

线4，2026-12-31。`--fastpl` 是 humanoc 自有 fast 路径的入口名
（AGENTS.md「GPU 实时预览后端」节、README「`--fastpl`」节）：
PlayCanvas 式实时近似——确定性步进 / 屏幕空间 raymarch、
shadow atlas、planar 反射等，尽量不用光线追踪，目标是干净
的实时画面，不是逼近 bob traced 的物理真值。

**现状（如实登记）**：链路各段已各自存在——`--gpu-scene-out`
产 `humanoc-gpu-scene/2` 包、`hb_gpu_probe --scene-package
[+--fog]` 消费包出帧（`examples/playcanvas_car/FAST.md` 有
手工两步实测）——但驱动 flag `--fastpl` 本身尚未接线
（2026-12-31 全仓 grep 仅 AGENTS.md / README 提及，
`tools/humanoc.ml` 无此 flag）。本文件是实现线落地的契约，
落地前不得声称 `--fastpl` 可用；手工两步链不等于
`--fastpl` 已通。

## 1. 与 `--fast` / traced 的区别（不要混读）

| | `--fastpl` | `--fast` | traced |
|---|---|---|---|
| 是什么 | humanoc 自有 GPU fast 管线（`crates/hb_gpu/` 原生 Vulkan 薄绑定） | **bob 原生** drawn 绘制模式，无采样 | bob 路径追踪（`--spp N` / `--no-fast`，或 `tools/preview/traced_examples.txt` 注册口径） |
| 谁画帧 | `hb_gpu_probe --scene-package` | `bob eval --fast` | `bob eval`（不带 `--fast`） |
| bob 是否参与 | **不编译、不 spawn**（Extract / 包导出不经 bob eval） | 是，帧是 bob 画的 | 是 |
| 验收地位 | **非验收**：永不进 `preview/`、画廊、相似度台账、verify；不作调参终值 | bob 帧；非 traced 注册例的 preview 默认口径（`tools/preview/render_png.sh`） | **唯一验收真相**（或各例注册口径）；preview / 画廊 / 相似度 / verify 只认它 |
| 画质口径 | 实时近似，与 bob 的差异如实登记，不冒充等价 | bob drawn 近似；主题在 drawn 下不存在的例（fog 光束、SSAO、SSR 等）已注册 traced，`render_png.sh --fast` 对其拒绝 | 物理真值 |

铁律：`--fast` 的语义、默认值与行为一律保持 bob 原生，
不得改名、劫持或以 `--fastpl` 逻辑替换；`--fastpl` 不是
bob 开关，永不透传给 bob（本模式根本不 spawn bob）。
`--fastpl` 帧再像也不升级为验收证据——注册 traced 的例
跑 `--fastpl` 只是诊断帧，不满足其 traced 注册，preview
仍须 bob traced 重渲。

## 2. 入口与链路

两个入口，与 `--gpu-scene-out` 的适用面一致（`example` /
`render`），`--out` 是**目录**（与 render/example 现行语义
一致，不是 `gpu` 命令的 `--out FILE.ppm`）：

```
ocaml tools/humanoc.ml example <name> --fastpl [--fog] [--size WxH] [--out DIR] [--skip-build] [--hb-cli PATH]
ocaml tools/humanoc.ml render --project X.humanoc --fastpl [--fog] [--size WxH] [--out DIR] [--hb-cli PATH]
```

- `--size` 缺省 854x480（example 现行缺省、render
  `--gpu-scene-out` 现行缺省）。
- `--out` 缺省：example 为 `build/fastpl/<name>/`，render
  为 `build/fastpl/<project-stem>/`。
- `--fog` 是 `--fastpl` 的从属 flag：转发为 probe 的
  `--fog`（包几何深度截断的 fog march + composite）。
  无 `--fastpl` 单独出现 `--fog` → exit 2（见冲突表）。
- 单帧 only：无视频、无 spp 语义（见冲突表）。

链路（每段打印、大声失败，任一段红停在原地，不产假帧）：

```
main.rt / X.humanoc
  │  [1] 编译 hb_cli（--skip-build / 显式 --hb-cli 跳过并打印）
  │      编译 hb_gpu_probe（ocaml tools/gpu_build.ml）
  │      bob 不编译、不 spawn
  ▼
Extract（example: examples_rattle/build_example.ml 编 main.rt
  │      → build/examples_rattle/<name>/<name>.humanoc；
  │      render: 工程目录有 gen.ml 先跑 gen.ml，再读工程）
  ▼
gpu-scene/2 包（tools/gpu_scene_driver.ml →
  │      hb_cli gpu-scene-export --out <out>/scene.json --size WxH；
  │      humanoc-gpu-scene/2 + part GLB 在包旁，consumer gate
  │      写时 + 读回双验；掉落通道大声计数，rig/clips/fur/bind
  │      等无包面的面大声拒绝，不静默丢）
  ▼
hb_gpu_probe --scene-package <out>/scene.json [--fog]
  │      --size WxH --out <out>/fastpl.ppm
  │      （严格解析包、读包旁 GLB、绘制 + 回读校验；
  │        env IBL / planar 主帧等 probe 现行缺省行为不变，
  │        本契约不新增 probe flag）
  ▼
<out>/fastpl.ppm ──驱动无损转──▶ <out>/fastpl.png（并排同名）
```

产物（全部只落 `--out` 目录，普通构建目录）：

| 文件 | 说明 |
|---|---|
| `scene.json` + 包旁 part GLB | `humanoc-gpu-scene/2` 包，诊断中间物 |
| `fastpl.ppm` | probe 原始帧（回读校验过的那一帧） |
| `fastpl.png` | PPM 无损转出的查看帧；与 PPM 同像素，不另渲 |

- PPM 与 PNG 都是非验收诊断帧；PNG 转换失败 → exit 1
  大声失败（PPM 可留作诊断，但整跑不报 ok）。
- 跑前先删 `<out>/fastpl.ppm` / `fastpl.png` 旧帧：失败的
  跑不得留昨天的帧冒充新帧（同 `cmd_mount` 现行规矩）。
  `scene.json` 可留（包本身是可复查的中间物），但失败跑
  的包不得被当作已出帧证据。
- 成功打印一行带模式标的汇总，含设备名与尺寸，形如
  `fastpl ok (非验收): <out>/fastpl.png (854x480, <device>)`；
  SwiftShader 等软件 ICD 必须在设备名上如实呈现，不报
  真 GPU 帧率、不宣称实时收益。

## 3. 冲突表

全部在编译前校验，冲突一律 exit 2 并点名冲突 flag，
不静默取舍（bob 本会静默接受冲突组合，驱动现行规矩
就是大声拒绝，`--fastpl` 沿用）：

| 组合 | 结果 | 理由 |
|---|---|---|
| `--fastpl --fast` | exit 2 | 两个 fast 入口互斥；`--fast` 是 bob 原生 drawn |
| `--fastpl --preview` | exit 2 | `--preview` 是 bob 400px/8spp 口径 |
| `--fastpl --spp N` | exit 2 | 无采样语义；spp 是 traced |
| `--fastpl --no-fast` | exit 2 | `--no-fast` 选 bob path tracer，与本模式无关 |
| `--fastpl --frames N` / `--fps F` | exit 2 | 单帧 only，无视频 |
| `--fastpl --render NAME` | exit 2 | 产物名固定 `fastpl.ppm/.png` |
| `--fastpl --webgpu` / `--gpu`（render 别名） | exit 2 | WebGPU 是导出面（exit 3 登记缺口，docs/WEBGPU.md），不是本管线 |
| `--fastpl --gpu-scene-out FILE.json` | exit 2 | 包路径由 `--out` 目录决定；只要包用 `--gpu-scene-out` 单跑 |
| `--fastpl --bob PATH` | exit 2 | 本模式不 spawn bob，给了就是误解，大声纠正 |
| `--fog` 无 `--fastpl` | exit 2 | `--fog` 只是 probe 转发开关，无独立语义 |
| `--fastpl --fog` + planar | 不暴露 planar flag | probe 现行 `--fog` 与 `--planar-floor/--planar-main` 互斥（fog composite 链未并入 planar 主帧）；`--fog` 跑不加 planar，如实登记为残余，不假装两全。无 `--fog` 时 probe 缺省主帧的 planar 行为不变 |
| `--fastpl` 用在 `doctor/spec/build/selftest/mcp/playcanvas/gpu` | exit 2 | 只适用 `example` / `render` |
| 重复 `--fastpl` / `--fog` / `--size` / `--out` | exit 2 | 同驱动现行 duplicate flag 规矩 |
| 未知 flag | exit 2 | 同驱动现行规矩，不降级忽略 |
| `--out` 落入 `preview/` | exit 2，编译前 | 见 §5 |

允许共存：`--size`、`--out`、`--hb-cli`，example 的
`--skip-build`；render 的 `--project`（必填，同现行）。

## 4. Exit 码

与 probe（`crates/hb_gpu/src/probe_main.rt`）和驱动现行
口径对齐，子进程码原样透传，不重映射成 0/1 混淆：

| 码 | 含义 | 产物 |
|---|---|---|
| 0 | 包 gate 过 + probe 帧回读校验过 + PPM/PNG 双落盘 | `scene.json`、GLB、`fastpl.ppm`、`fastpl.png` |
| 2 | 用法错误：冲突表任一行、未知/重复 flag、坏 `--size`、`--out` 落 `preview/`、example 名非法 | 不编译、不出帧 |
| 3 | **BLOCKED**：无 Vulkan ICD / 无设备（probe exit 3 透传） | 无 PPM/PNG（旧帧已预删）；包可留；stderr 含 `BLOCKED` + 原因 |
| 1 | 其他失败：编译、Extract、gen.ml、包导出 gate、Vulkan/回读错误、PNG 转换、文件缺失 | 无新帧；哪段红哪段报错 |
| 128+n | 子进程被信号杀（同 `gpu_scene_driver.ml` 现行） | 无新帧 |

## 5. 无 ICD：BLOCKED，不回落

- 无 ICD / 无设备 → probe 大声 `gpu: BLOCKED <原因>`、
  exit 3，驱动原样透传 3。**不回落**：不改跑 bob
  `--fast`、不改跑 traced、不改跑 WebGPU 导出、不出
  CPU 假帧、不拿旧帧充数。回落帧冒充 `--fastpl` 帧
  比没帧更坏（双真相）。
- BLOCKED 是登记状态不是失败掩盖：stderr 必须含
  `BLOCKED` 与具体原因（如无 ICD），调用方（人 / CI /
  脚本）按 exit 3 区分「环境无 GPU」与 exit 1「真坏了」，
  不得把 3 当 0 跳过后宣称已验。
- 补救只有一条：给真 ICD 后重跑，如软件 ICD
  `VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json`
  （`examples/playcanvas_car/FAST.md` 实测形态）。软件
  ICD 出的帧仍是非验收诊断帧，设备名如实打印，不宣称
  真 GPU 性能。

## 6. 非验收：禁 `preview/`

- `--out` 解析后落入仓内 `preview/`（路径分量含
  `preview`、`..` 归一后落入、或父目录 realpath 在
  `preview/` 之下，含 symlink 绕道）→ 编译前 exit 2，
  同 `--gpu-scene-out` / `gpu --out` 现行守卫形态
  （`check_gpu_scene_out` / `reject_gpu_preview_out`）。
  包、PPM、PNG 三者同受此门（都在 `--out` 下，一门全挡）。
- 产物不得被事后拷入 `preview/`、画廊、相似度台账或
  verify 输入；`tools/gpu_truth_guard.ml` 的来源扫描
  是机械守卫，本契约不放松它。对比图（如 fast vs traced
  并排）只能落 `build/` 等普通目录并标明 fast 非验收。
- 调参终值只认 bob 帧：`--fastpl` 帧可用于发现问题、
  对比近似差异，校准结论必须回 bob traced（或注册
  口径）复核后才算数。

## 7. 实现线验收探针（落地时逐条实测，不许只报自测绿）

正向：

1. `example <name> --fastpl` exit 0，`scene.json` +
   `fastpl.ppm` + `fastpl.png` 齐全，PNG 与 PPM 同尺寸
   同像素，汇总行含设备名与「非验收」标。
2. `render --project X.humanoc --fastpl` 同上；带
   `gen.ml` 的工程先跑 gen.ml。
3. `--fastpl --fog` exit 0 且帧与无 `--fog` 有别
   （fog 真进了链，不是 flag 被吞）。
4. 同命令重跑帧字节一致（probe 确定性现行口径）。

负向（每条都要真拦）：

5. 冲突表逐行 exit 2，且不编译、不出帧。
6. `--out preview/...`、`--out build/../preview/...`、
   symlink 指向 `preview/` 三种形态均 exit 2。
7. 无 ICD 环境（清 `VK_ICD_FILENAMES` 且无系统 ICD）
   exit 3、stderr 含 `BLOCKED`、无 PPM/PNG 残留、
   且 bob 未被 spawn（无 bob 帧产物）。
8. 旧帧预删：先成功跑一遍，再以无 ICD 重跑，
   `fastpl.ppm/.png` 不得残留冒充新帧。
9. 包面不支持的场景（rig/clips 等）大声 exit 1，
   不静默丢面出帧。

残余登记（不假修）：单帧 only、无视频；`--fog` 与
planar 主帧未并链；包掉落通道（emissiveTexture、
occlusionTexture、clearcoat 等）以导出计数为准，帧
差异登记在各例 FAST 台账；真 GPU 帧率未验前不宣称
实时收益。管线 pass 级细节不在本文件展开。
