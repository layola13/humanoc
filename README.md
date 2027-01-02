# rtaengine

Rattle RT -> SLA -> SA -> JS + HTML. PlayCanvas examples.
0 wrapper: logic only in RT, JS host only registers externs.
No custom generator, no py generator.

## Chain (welcome, verified 2027-01-02)

    host/pc.rt + crates/hb_pc_bevy/src/lib.rt
      + examples/demos/welcome/main.rt --cat--> assembled.rt
    assembled.rt --rt2sla_rt --p0--> main.sla
    main.sla --xiaomao-sla frontend build --dump-sa--> main.sa
    main.sa --sa_utf8--> main.sa --sa build-js --lib--> logic.mjs

    ./build.sh examples/demos/welcome
    ./build.sh examples/demos/car-showcase
    node test/mock.mjs        # fake pc + real host + real logic, init+120 ticks

## Bevy encapsulation (rattle-engine = playcanvas merged in)

This branch merged humanoc `playcanvas` (crates/ hb_app/hb_ecs/
hb_pc_* etc; the `playcanvas` branch itself is untouched).
Examples are written bevy-style over the pc bottom:
`crates/hb_pc_bevy/src/lib.rt` is the rt2sa-subset surface with
hb_app/hb_ecs shapes — App + `app_add_plugins_pc()`, Startup
system `setup()`, Update system `animate(dt_micros)`, PostUpdate
Transform sync, `commands_spawn(parent)`,
`commands_insert_transform(e,x,y,z)`, `transform_set_*`.
Exported `init`/`tick` only run the schedules. Full hb_app/
hb_ecs are complete Rattle and do not pass the rt2sa subset.
Preview: `node serve.mjs` (no .py in own tree, per AGENTS.md);
local `assets/*` symlinks to the PlayCanvas engine assets and
`vendor/` stay out of git.

## Coordinates

- rt2sa: layola13/ocaml-sci branch rt2sa-handover @ f3b6b700
  (rt2sla_rt / sa_utf8 prebuilt binaries from that branch)
- SLA frontend: layola13/ocaml-sci branch xiaomao-sla.
  Pinned 3bcdffe has no `build --dump-sa` CLI for rattle_compat
  input, so built epoch125 @ 75e9f52d (dune build bin/main.exe).
- sa build-js: kit-sart-js (0466e2a, base 8ef0e09) rebased onto
  sart @ 41d6418 (next14) -> b3091ea1, one conflict in
  sa_sla/p07.rt (need_io + need_global both kept), cold build
  17/17, bin 11,119,728B.
- welcome main.rt: static mut globals (rt2sa/xiaomao shape),
  extern declarations in host/pc.rt (210 pc_*, one PlayCanvas
  API expression each), host/pc_host.mjs registers them via
  sa_set_host (+ __rt2sa_bits alias for f64 externs).

Toolchain paths in build.sh are env-overridable
(RT2SLA / SA_UTF8 / SLA_FRONTEND / SA).
vendor/ (playcanvas.mjs) and assets/ are not in git.

---

# humanoc (playcanvas branch, merged into rattle-engine)

# humanbuild

Bob 的 human 参数化建模插件：独立包，装在 bob 旁边，引擎零改动。

- 身体底座：mpfb2 的 CC0 数据（基模/morph/macro/rig/poses/表情），代码不抄。
- 眼球/头面：学 humanoit 的算法组织（角膜/虹膜/泪膜/眼睑联动/运动节律），
  在插件侧按 mpfb 基模重实现，其资产不用。
- 建模/渲染/骨骼蒙皮/动画/导出：全部用 bob 内核（.pipe + load + skeleton + bind + clips）。

设计与阶段见 [DESIGN.md](DESIGN.md)，清单见 [plugin.json](plugin.json)。

## 形态
全 Rattle 实现（禁止 .py，见 AGENTS.md）：`hb_cli` 二进制组装
HumanApp（Bevy 式 App/Plugin/ECS/System），生成 .pipe 并判定 bob
输出，也可作 MCP server。Rattle std 无子进程 API，bob 由 OCaml
协助脚本 `tools/humanoc.ml` 驱动（纯进程/文件胶水，语义全在
Rattle 的 hb_cli 内部 stdin 协议里）。资产包外置下载，不进仓、
不进 bob 二进制。架构见 PLAN.md，抄袭计划见 COPYPLAN.md。

## Rattle 预编译编译器获取

本仓不自带编译器、也不从源码构建 Rattle，固定使用预编译
二进制（钉版，升级须与下节 std 同步，见 AGENTS.md 与
docs/RENDER_CI.md）：

- 来源：非官方预编译 `Abreto/rattle-prebuilt` 的 release
  `build-3237c1496`
  （https://github.com/Abreto/rattle-prebuilt/releases/tag/build-3237c1496），
  x86-64 Linux（AVX2）；对应上游官方
  `anthropics/rattle` commit
  `3237c1496bb7566637d2bacf51c67d8c984d4e56`。本机现装
  `~/workspace/rattle/` 内 `BUILD-INFO.txt` 记录的即此
  release / 上游 commit。
- 下载：到上述 release 页下载 `.tar.gz` 资产（资产文件名
  仓内未硬编码、以 release 页为准，待确认前不要写死；
  CI 是经 GitHub API 按 tag 解析 `.tar.gz` 资产 URL，
  见 `.github/workflows/render-examples.yml`）。解包后取
  其中名为 `rattle` 的二进制，连同 `notices/` 一起放到
  `~/workspace/rattle/`（BUILD-INFO 要求 notices 与
  可执行文件同放），`chmod +x ~/workspace/rattle/rattle`。
  放别处也可以，构建时用环境变量 `RATTLE=/path/to/rattle`
  指过去（`tools/build.ml` 与
  `examples_rattle/build_example.ml` 缺省均为
  `~/workspace/rattle/rattle`）。
- 校验（必做，不符不要用）：二进制 SHA-256 须为
  `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`：
  ```
  sha256sum ~/workspace/rattle/rattle
  ~/workspace/rattle/rattle --help   # 首行 usage: rattle STEP --crate-name NAME ...
  ```
  版本钉版靠 release tag + 上游 commit + 上述 SHA-256
  三者锁定（CI 校验不符即 job 失败）；仓内未记录
  `--version` 输出口径，不要拿它当版本判据。
- 用法：编译一律 `--unproved`、禁止证明验证（铁律，
  见 AGENTS.md）；`rattle --help` 亦明示 build / link
  需要 `--unproved`。日常不要手拼 rattle 命令行，
  `tools/build.ml` 已写死 `--unproved` 与
  `--library-crates core,os,global,access,alloc,heap,std`
  并组装 crate 图，直接 `ocaml tools/build.ml` 即可
  （见下节「用法」）。脚本/胶水只用 OCaml 4.14.1，
  本仓自有树无 Python。

## 拉取官方 std（标准库源码）

std 不随预编译包分发，取官方仓源码，且必须与编译器
同 commit 钉版（编译器 `build-3237c1496` ↔ std
`3237c1496bb7566637d2bacf51c67d8c984d4e56`；混版本
不受支持，CI 校验 HEAD 不符即失败）：

- 官方仓：https://github.com/anthropics/rattle
  （本机 `~/workspace/rattle-src` 的 origin 即此，
  HEAD 为 `3237c1496`）。
- 拉取（与 CI 同法：sparse 只取 `rattle/library`，
  这是构建实际引用的部分；放到缺省路径
  `~/workspace/rattle-src`）：
  ```
  git clone --depth 1 --filter=blob:none --sparse --no-checkout \
    https://github.com/anthropics/rattle.git ~/workspace/rattle-src
  git -C ~/workspace/rattle-src sparse-checkout set rattle/library
  git -C ~/workspace/rattle-src fetch --depth 1 origin \
    3237c1496bb7566637d2bacf51c67d8c984d4e56
  git -C ~/workspace/rattle-src checkout --detach \
    3237c1496bb7566637d2bacf51c67d8c984d4e56
  git -C ~/workspace/rattle-src rev-parse HEAD   # 须等于上行 commit
  ls ~/workspace/rattle-src/rattle/library       # core/os/global/access/alloc/heap/std 等
  ```
  需要全仓源码时可去掉 sparse 参数整仓 clone，但
  checkout 的 commit 仍须钉死上行值，不要跟随
  移动的默认分支 HEAD。
- 构建引用：`tools/build.ml`（及
  `examples_rattle/build_example.ml`）缺省
  `RATTLE_SRC=~/workspace/rattle-src/rattle`（注意带
  `/rattle` 后缀，不是 clone 根），再以
  `$RATTLE_SRC/library/<crate>/src/lib.rt` 组装
  core/os/global/access/alloc/heap/std 七个 stdlib
  crate 并传 `--library-crates`。std 放别处时设
  `RATTLE_SRC=/path/to/rattle-src/rattle` 覆盖；
  CI 则把两件套放在 `.ci/rattle/` 与
  `.ci/rattle-src/` 并以同名环境变量指向。
- 升级：编译器与 std 必须同 commit 一起升，并同步
  更新 AGENTS.md、docs/RENDER_CI.md 与 workflow 内的
  tag / commit / SHA-256 钉版，不单升一侧。
- std 独立预编译、调用即可（用户 2026-12-31）：七个
  stdlib crate 只预编译一次到 `build/rattle-std/`
  （`.rti/.rtc/.rtb/.rtg/.rts`，`tools/rattle_std.ml`
  以编译器二进制 + 全部 std `.rt` 源码内容指纹为
  stamp），之后 `tools/build.ml`、`tools/gpu_build.ml`、
  `examples_rattle/build_example.ml` 一律以 `.rti` 根
  调用预编译 std，不再每次重编 std。指纹不符或产物
  缺失自动重预编译；`RATTLE_STD_CACHE` 改缓存目录，
  `RATTLE_STD_PRECOMPILE=0` 强制源码慢路（调试用）。

## 用法
先编译 hb_cli（`--unproved`，见 AGENTS.md）：
```
ocaml tools/build.ml            # 产出 build/hb_cli
ocaml tools/humanoc.ml doctor   # bob 版本 + spec 能力漂移检查
ocaml tools/humanoc.ml spec rig # bob spec 透传（topic 由 Rattle 校验）
ocaml tools/humanoc.ml build --project examples/smoke.humanoc --out build/human
ocaml tools/humanoc.ml render --project examples/smoke.humanoc --out build/human --fast
ocaml tools/humanoc.ml render --project <cornell.humanoc> --out build/cornell --size 854x480 --frames 150 --fps 30 --spp 32 --render cornell.gif
ocaml tools/humanoc.ml selftest
ocaml tools/humanoc.ml mcp      # MCP stdio server
```
bob 定位：`--bob PATH` > `$BOB` > `~/workspace/slabob/build-daxiong/bob`
（存在时）> PATH 上的 `bob`。hb_cli 定位：`--hb-cli PATH` > `$HB_CLI`
> 仓根 `build/hb_cli`。MCP `tools/list` 与 `human_spec` 同源：
后者真返回工具目录（15）、部件 kind（11，eye 必须绑骨）、
`.humanoc` 工程格式（键/part/camera/light 形/网格后缀/默认值）、Inspector
种子参数（4，域参数尚未合并，摘要内明示）与 bob 原语台账
（149 = Used 14 / Known 106 / Never 29），全部由代码强制执行的
同一批表渲染，不另维护一份清单；其余 App 依赖工具仍大声
not-implemented，不假成功。

build 现为工程文件声明部件的烟雾形态：`.humanoc` 工程
（schema `humanoc-project/1`，行式 key=value）以多行
`part=name:file:preset:r,g,b[:bones[:kind]]` 声明部件网格文件
（bones 为 `bone[+bone...]` 或 `-` 整姿势绑定，kind 为部件类
body/eye/...，eye 必须绑骨；烟雾工程为 body + eye_l + eye_r
三部件），另可声明
`camera=ax,ay,az:lx,ly,lz:fov`（缺省为身高缩放取景）与多行
`light=sun:dx,dy,dz:r,g,b:power` /
`light=point:ax,ay,az:r,g,b:power:radius` /
`light=area:ax,ay,az:lx,ly,lz:r,g,b:power:w,h`（顶部面光源，
Cornell 形态）；`rig=none` 为无骨骼纯场景（部件不绑骨、
`clip` 须缺省或 `none`，绑骨部件大声失败）。未知/越界
camera/light 一律大声失败，不钳制不丢弃。
驱动生成 mount.pipe（pipe_writer 唯一写者真发射
load/bind/mat/skeleton/cycle|pose/clips/light/camera/render
原语行）、在 staging 跑 `bob eval --json --strict --scene`、
经 Rattle Verify（watertight/部件齐全/volume>0/警告清零，
且 bob 报告的 lights 数与工程声明一致、written 含目标文件）
通过后才把产物 + `mount.pipe` 移到 `--out`，失败无产出。
render 同流水线真跑 bob 渲染：缺省单帧 `render.png`，
`--fast|--preview`、`--spp N`、`--size WxH` 可选（冲突组合
大声失败，bob 本会静默接受）；`--frames N>1` 为视频，
`--render NAME.gif|.y4m`、`--fps F`（缺省 30），如
854x480、150 帧、30fps = 5 秒。驱动恒传 `--frames`，否则
clip 工程会被 bob 渲成整周期编号 png 序列而非单文件。
人体参数化构建（Extract 数据源）尚未接通，不冒充完成。

## GPU 实时预览（非验收面，bob 仍是唯一验收真相）

用户 2026-12-31 批准新增 GPU 实时预览执行面（原生 Vulkan
路线 A、PlayCanvas 做法：能力探测、干净降级、速度与画面干净
优先，见 AGENTS.md「GPU 实时预览后端」节）。**bob 路径追踪
仍是唯一验收真相**：GPU 帧永不进 `preview/`、画廊、相似度
台账与 verify，永不冒充验收证据，调参终值只认 bob 帧；
`tools/gpu_truth_guard.ml` 机械守卫这条线（入口拒绝 +
preview/台账来源扫描）。两个入口名字相近、形态完全不同，
不要混读：

| 入口 | 是什么 | 现状 |
|---|---|---|
| `ocaml tools/humanoc.ml gpu [--size WxH] [--out FILE.ppm]` | 原生 Vulkan 探针（`crates/hb_gpu/` 自有薄绑定，extern 只在 `sys.rt`，不链入 hb_cli） | offscreen 清屏帧回读校验已通（SwiftShader CPU ICD 可逆指向，非真 GPU）；`build/hb_gpu_probe --triangle` 图形管线三角帧、`--geometry` 几何/相机上传冒烟亦已实测。无 ICD/无设备大声 BLOCKED exit 3，不出帧、不回退 bob；`--out` 落入 `preview/` 构建前拒绝 exit 2 |
| `ocaml tools/humanoc.ml render --project X.humanoc --webgpu`（`--gpu` 同义别名） | WebGPU **选项/导出面**：导出 `scene.json` + WGSL 资产（`webgpu/shaders/`）+ part GLB | 浏览器 JS 宿主不存在（仓内禁 JS），导出后大声登记缺口 **exit 3**，没有渲染任何一帧、没有回落 bob。宿主落地须用户另批 JS 例外或仓外宿主，见 docs/WEBGPU.md |

### `--fastpl`：我们额外的 fast（非 bob 原生开关）

`--fastpl` 是 humanoc 自有 fast 路径的入口名：走 GPU
scene-package 管线（Extract 场景包 → GPU 实时绘制），
形态学 PlayCanvas 的实时近似（确定性步进 / 屏幕空间
raymarch、shadow atlas、planar 反射等），目标是干净的
实时画面、尽量不用光线追踪。它与另两个相近名字严格
分开，不要混读：

- `--fast` 仍是 **bob 原生 drawn**（绘制模式、无采样）：
  语义、默认值与行为一律保持 bob 原生，不改名、不劫持、
  不以 `--fastpl` 逻辑替换；`--fast` 帧是 bob 画的，
  不是 GPU scene-package 管线画的。
- **bob traced 仍是唯一验收真相**（或各例注册口径）：
  preview / 画廊 / 相似度台账 / verify 只认 bob traced
  帧，调参终值只认 bob 帧。
- **`--fastpl` 帧非验收**：永不进 `preview/`、画廊、
  相似度台账与 verify，永不冒充验收证据；与 bob 的
  近似差异如实登记，不冒充等价。输出只落普通构建
  目录（如 `build/`），不要指向 `preview/`。

用法示例（`render` 单工程 / `example` 单例两入口）：

```
ocaml tools/humanoc.ml render --project examples/smoke.humanoc --out build/human-fastpl --fastpl
ocaml tools/humanoc.ml example <name> --out build/example-fastpl --fastpl
```

现状边界（如实登记，不夸大）：Extract environment 面
（fog σ/height、background、exposure、bloom 单一数据源）与
GPU 场景包契约（`humanoc-gpu-scene/1` + 严格校验器）已落，
但 hb_gpu 尚未消费场景包画场景——无窗口/swapchain、无
PBR-lite 场景帧、立方体未真画（几何层只有上传+深度附件
规格）、真 GPU/llvmpipe 帧率未验，「实时/scrub」收益不
宣称。路线评估与决策点状态见 docs/GPU_EVAL.md，spike
实测证据见 docs/GPU_SPIKE.md。

PlayCanvas 两例 fast 重做台账：`playcanvas_welcome` /
`playcanvas_car` 现行注册 bob traced spp4（`--fast`
探针实测无地面反射，上游靠 planar reflection），
fast 重做口径（planar 反射相机等确定性机制、验收门、
双真相不变）、残余清单与 PlayCanvas 机制差异对照见
[docs/PLAYCANVAS_FAST_REDO.md](docs/PLAYCANVAS_FAST_REDO.md)；
底层评估见 docs/PLAYCANVAS_EVAL.md，管线清单见
docs/FAST_PIPELINE.md。

fog 口径：bob `fog(amount=σ)` 是真体积散射，但 `--fast`
完全不画光束（同场景光束区/背景亮度 traced 4.5× vs
`--fast` 0.42×，docs/FOG_CALIBRATION.md 实测），故 fog 类
示例注册渲染为 traced（`--no-fast`），preview/verify 认
bob traced 帧。PlayCanvas 的体积雾**不是 froxel**（无 3D
体素网格注入/积分），是半分辨率屏幕空间 raymarch + 每灯
包围 quad + shadow atlas 单 tap 螺旋偏移 + HG 相位 +
TAA 轮换噪声 + 深度感知上采样（docs/PLAYCANVAS_FOG_ANALYSIS.md）；
仓内 `hb_volumetric_fog`（GLSL/WGSL 双 shader + Rattle CPU
参考）与 hb_gpu `fog_pass` 契约按此形态、σ 原样映射，
但真 GPU fog 帧仍 BLOCKED（无 SPIR-V 生成链、管线集成
未落），不冒充已出帧。
