# 线9 hb_render 渲染接口层 — 取/舍 + 台账

> 本节交付接口层（用户定：渲染接口学 Bevy、底层用 bob 的 fast 渲染）。
> 未编译、未 git（协调者串行编测）；bob submodule 零改动。
> 参考只读：`~/workspace/refs/bevy/crates/bevy_render`（MIT/Apache-2.0，
> 学架构与语义、保留归属，不抄 wgpu 渲染器实现）、bob spec @cli/@scene
> 与真二进制 `~/workspace/slabob/build-daxiong/bob` 1.3.3 `eval --help`
> 实测形态。驱动 render 命令（hb_cli 接线 + OCaml spawn）下一节。

## 1. 取（Bevy 组织 → hb_render）

| Bevy（bevy_render） | hb_render | 说明 |
|---|---|---|
| RenderApp 子 App + ExtractSchedule | `app::RenderApp` | 无第二 World：持 RenderGraph、逐帧消费一份不可变 ExtractedScene |
| RenderSystems 链（ExtractCommands→Prepare*→Queue→PhaseSort→Prepare→Render→Cleanup→PostCleanup） | `RenderSet` 6 阶段：Extract→Prepare→Queue→PhaseSort→RenderGraph→Cleanup | 折叠 GPU 专用子集（PrepareMeshes/CreateViews/Specialize/PrepareViews/PrepareResources*）；清单宏 `render_sets!` 单一数据源展开枚举+名表+顺序，禁反射 |
| ExtractedCamera/ExtractedView/ExtractedLights | `extract::ExtractedScene{views,cameras,lights,parts,materials}` + ExtractedView/Camera/Light/Part/Material | 与主 World、hb_plugins_bob BuildSnapshot 全解耦的快照值；米制 Z-up f64（bob 世界，非 bevy Y-up f32）；只读借用贯穿全程（字段 pub 沿 BuildSnapshot 先例，构造后不 mutate） |
| RenderGraph（根图节点跑子图，如 camera_driver→Core3d） | `graph::RenderGraph` 节点/边/子图 | 默认节点清单宏 `render_nodes!` 注册；拓扑排序确定性（就绪节点按注册序）；子图内联展开 `sub/node`；环/未知端点/未知子图/重复注册/自边/重复边一律大声失败，环错误点名卡住节点 |
| Opaque3d/AlphaMask3d（binned）+ Transparent3d（sorted，distance） | `phase::RenderPhase{Shadow,Opaque,AlphaMask,Transparent,Overlay}` | Queue 从快照生成 PhaseItem（cast_shadow 另排 Shadow 项）；PhaseSort 稳定排序：opaque/mask/shadow 前→后、transparent 后→前、overlay 保注册序；NaN/负距离大声失败。bob 路径追踪不靠此序出像素，它是 Queue 的可查/可 diff 意图契约，未来 fast 光栅路径同序消费 |
| wgpu 渲染后端 | `backend::BobFastBackend` | 降为 bob eval argv 数据：`--fast/--preview/--render f.png\|.gif\|.y4m/--spp/--size WxH/--frames/--fps`（+`--json/--strict/--scene`）；只产 argv 不 spawn，spawn 归 OCaml 驱动（Rattle std 无子进程 API，线8 已实证） |

## 2. 舍（显式登记）

- wgpu/窗口/交换链/管线缓存/bind group/纹理与网格 GPU 资产、pipelined
  rendering、GPU readback、诊断插件：不抄，bob 拥有全部像素工作。
- bevy_reflect / derive 注册：禁反射铁律，注册全走清单宏
  （`render_sets!` / `render_nodes!`）。
- 第二 World / ExtractSchedule 系统注册面：本节只有快照类型与校验，
  从 ECS/工程文件填充快照的 Extract 系统归下一节 hb_cli 接线。
- UI/2D 相位（bevy_ui/sprite）：Overlay 相位只留意图位，无 UI 系统。
- bob `render` 独立命令与 `--draw/--merge/--variant/--set`：不用
  （线8 既定 render=eval --render）；需要时在 backend 加字段，不另开面。

## 3. Bob 参数规则（fail-closed，backend::validate）

- 形态实测（bob 1.3.3 `eval --help`，与 spec @cli 一致）：
  `bob eval [--json] [--strict] [--scene] [--fast|--preview]
  --render f.png|.gif|.y4m [--spp N] [--size WxH] [--frames N]
  [--fps F] script.pipe`；`--preview`=400px/8spp，`--fast`=绘制无光追。
- 上限沿线8 snapshot 口径：spp 1..65536、frames 1..10000、fps 1..1000、
  总像素 ≤8192×4096；越界大声失败不钳制。
- bob 会静默忽略的冲突一律大声失败：preview+显式 size/spp（与 400px/8spp
  打架）、fast+spp（绘制无采样）、单帧+fps、width/height 只设一半。
- 后缀/帧数对齐：frames=1 必须 .png，frames>1 必须 .gif/.y4m；
  pipe 必须 .pipe；argv 旗标顺序固定、pipe 最后（确定性）。
- 图无 `bob_fast_render` 节点（或 kind 不对）不能降 argv——接线错误
  大声失败，不产空 argv。`parse_size("800x600")` 供下一节 CLI 用，坏形大声失败。

## 4. 落码映射

| 文件 | 行数 | 内容 |
|---|---|---|
| `crates/hb_render/src/lib.rt` | 54 | 模块面 + re-export + selftest 汇总（返回通过数） |
| `crates/hb_render/src/error.rt` | 94 | RenderError/RenderResult、标识符/有限/单位区间校验 |
| `crates/hb_render/src/extract.rt` | 519 | ExtractedScene/View/Camera/Light/Part/Material、AlphaMode/LightKind、fail-closed validate、sample_scene |
| `crates/hb_render/src/phase.rt` | 265 | RenderPhase 5 相位、queue_from_extract、稳定 sort_phase_items |
| `crates/hb_render/src/app.rt` | 225 | render_sets! 清单宏（6 阶段）、RenderApp 子 App、run_frame→RenderFramePlan（失败不推进帧计数） |
| `crates/hb_render/src/graph.rt` | 513 | RenderGraph 节点/边/子图、render_nodes! 默认 6 节点、Kahn 拓扑、环点名失败 |
| `crates/hb_render/src/backend.rt` | 493 | BobFastBackend/BobRenderSettings/Mode、argv 降低、参数校验、parse_size |
| `tools/build.ml` | +3 行 | crate 图加 hb_render（core+std）并挂 hb_cli 依赖 |

合计 7 文件 2,163 行，单文件最大 519 行（≤1000 ✓）。依赖只 core+std：
快照类型本地化使 hb_cli 组装 hb_app/hb_plugins_bob/hb_render 无环；
未碰 hb_cli/hb_plugins_bob（驱动 render 命令下一节接）。全 Rattle、
无 .py、无反射。

## 5. 负向探针（selftest 内，待协调者编译真跑）

共 45 项（error 2 / extract 8 / phase 5 / graph 9 / app 5 / backend 16）：

- 环（a→b→a，错误点名 "a, b"）、未知边端点、未知子图、重复节点/
  重复边/重复子图注册、自边、空图、坏图名。
- 未知材质引用、重复部件、无 active camera、opaque 材质 alpha<1、
  倒置 bounds、逃逸 source 路径、无 look 的 area 光。
- NaN/负 phase 距离；坏快照 run_frame 不推进帧计数。
- 参数越界：spp>65536、8192×8192、frames>10000；冲突：
  preview+spp/size、fast+spp、单帧 fps、半设 size；后缀错位：
  单帧 .gif、多帧 .png；无 bob 渲染节点的图拒绝降低；parse_size 坏形。
- 正向钉：preview/final/fast 三种 argv 精确字符串、默认图执行序、
  子图展开序、phase 排序序（含 overlay 保序与等距稳定）。

## 6. 计数台账（线9独立口径，不跨线求和）

- 接口面：RenderSet 6/6、默认图节点 6/6、RenderPhase 5/5、
  Extract 类型 6（Scene/View/Camera/Light/Part/Material）、
  bob argv 旗标 9（--json/--strict/--scene/--fast/--preview/
  --render/--spp/--size/--frames，--fps 附带）。
- 自测探针 45 项已落码，**尚未编译运行**（本节禁令）：「抄完」=
  上表落码；「能跑」待协调者 `--unproved` 编译 + hb_cli selftest
  接线后真跑；真 bob 渲染（preview 出图）待下一节驱动接线实测。
- blocked：无新增。残余（下一节）：hb_cli render 命令 + Extract
  填充（工程文件/ECS→ExtractedScene）+ OCaml 驱动 spawn bob +
  selftest 汇总接线；Overlay 相位无生产者（UI 舍弃登记）。
- 真差异：本节新线无扫描（直接写）；回退 0。
