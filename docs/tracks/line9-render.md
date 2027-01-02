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

## 7. 线7 Extract 真接通（2026-12-30，App/ECS 真驱动 bob 验收）

用户优先项：App/ECS 真驱动 bob mesh/material/light/camera 渲染验收，
Extract 快照覆盖 mesh/material/light/camera 四类组件。本节只改
crates/hb_render/ + hb_core_pipeline/ + hb_post_process/ + 台账；
hb_ecs/hb_app 只消费不改，缺口登记于下。

### 落码

- `extract_world.rt`（733 行）：`render_components!` 清单宏单一数据源
  （id 400..=404 = RenderMesh/RenderMaterial/RenderLight/RenderCamera/
  RenderView，值类型即 ExtractedPart/Material/Light/Camera/View，
  impl hb_ecs `Component` + 字段描述符表）。`RenderColumns` typed
  列（generation 守卫，insert/remove 与 World presence 同步，另 impl
  hb_ecs `TypedComponentColumn<T>` 五类，含并发线新增的
  `get_mut_changed`）。`extract_scene(&World,&RenderColumns,frame)`
  经 hb_ecs `QuerySpec::with` 按 entity index 序抽四类+view 组件，
  clone 成不可变 `ExtractedScene` 并 fail-closed validate；presence
  无列值（绕列直插 World）大声 desync 失败，不跳过。`render_changed_
  since` 用 Changed 过滤五类。`register_with_app(&mut HumanApp)`
  注册五组件名 + `ExtractedScene` 资源名 + extract system 描述符
  （ScheduleLabel::Extract/SystemSet::Extract，reads 五组件、
  writes ExtractedScene），重复注册大声失败。
- `phase.rt`：Queue 改 per-view（bevy 每 view 一组 phase items，
  距离按该 view camera；PhaseItem 加 view/view_index，sort 以
  view 序为最外键，view 不交错）。
- `graph.rt`：边不得逆 RenderSet 链（Cleanup→Extract 注册期大声
  失败，hand-built 图 validate 同查）；BobRender 节点不在
  RenderGraph set 时 validate 失败。
- hb_core_pipeline/hb_post_process：显式 before/after 边表
  （core 10 边 + post 12 边，见 line12 台账追加节）+
  `validate_pass_order`/`validate_merged_pass_order`。

### 证据（真编译/真跑/真渲染，2026-12-30）

- 编译：Rattle `--unproved` 串行。探针 crate（/tmp，未入仓）deps
  hb_ecs/hb_app/hb_plugins_bob/hb_render/hb_core_pipeline/
  hb_post_process 编译过；全量 hb_cli 用 build.ml 等价副本（仅
  hb_render deps 加 hb_ecs/hb_app 一处）编译过，`selftest: ok`，
  其中 hb_render 59（基线 48 + extract_world 8 + phase per-view 1
  + graph 链序 2）、hb_core_pipeline 26、hb_post_process 28。
- App/ECS 探针：HumanApp 注册+prepare 后 Extract schedule 解析为
  `["hb_render.extract_scene"]`；World 5 entity（material/mesh/
  light/camera/view 各一）extract 得 meshes=1 materials=1 lights=1
  cameras=1 views=1；RenderApp 节点序 extract_scene→prepare_views→
  queue_parts→phase_sort→bob_fast_render→cleanup_frame；phase
  shadow+opaque 两项；BobFastBackend argv 为 bob eval --json
  --strict --scene --fast --render scene.png scene.pipe。
- bob 真渲染：探针显式组 hb_plugins_bob BuildSnapshot（见缺口 3），
  pipe_writer（唯一 .pipe 写者）出 scene.pipe，含
  `crate_box = load("crate_box.glb") | mat(color=(0.8,0.2,0.15),
  roughness=0.4)`、`light("area", at=(-2,-3,4), look=(0,0,0.5),
  power=600, size=(1,1))`、`camera((2.2,-2.8,1.8),(0,0,0.5),
  fov=35)`、`render(size=(320,240),spp=8,...)`；GLB 由 hb_cli
  bake-box 生成（1608 B，GLB 默认）。bob 1.3.3 eval --fast 真跑：
  ok:true、parts crate_box faces=12 watertight、lights=1、
  320x240 PNG 19657 B。材质颜色改蓝后同链路重渲染 PNG sha256
  变化（2d0e4fa2…→ab419512…），材质真驱动像素。
- 负向探针（selftest 内）：desync presence、未注册 World extract/
  insert、重复注册（World 与 App 两侧）、despawn 后 stale 列值
  不泄漏、快照不可变（改列+despawn light 后快照不变）、逆链边、
  BobRender 节点错位、逆序/未知/重复 pass 序。

### 缺口登记（不改 hb_ecs/hb_app/build.ml，协调者接线）

1. **build.ml 一处**：hb_render deps 须由 `["core";"std"]` 改为
   `["core";"std";"hb_ecs";"hb_app"]`，否则 stock build 报
   `nothing named hb_ecs is in scope`（已实测）。本线按任务只改
   三 crate+台账，未动 build.ml；等价副本全量编译/selftest 已验。
2. **hb_app SystemFn 够不到 World/列**：`SystemFn =
   fn(&mut HumanApp)`，注册的 extract system 体只能在 app log
   注明 host-driven 契约；真抽取由 host 在 Extract 槽调用
   `extract_scene(&world,&columns,frame)`。HumanApp 持 World 的
   world_host 面为并发线未提交工作，本线未依赖其 API 以免耦合
   未定面；其落地后 extract system 体可改真调用。
3. **ExtractedScene → hb_plugins_bob BuildSnapshot 转换未入仓**：
   需 character_id/topology_version/params_hash/part-kind/bind/
   rig 等 ECS render 组件不携带的字段，探针里显式组装验证了
   pipe_writer+bob 链路；入仓转换应由协调者定 MountMeta 形态，
   不在此编造默认值。hb_render 不依赖 hb_plugins_bob（保
   pipe_writer 唯一写者与无环组装）。
4. **hb_ecs components! 不能跨 crate 调用**（展开名 crate:: 路径，
   hb_ecs macros.rt 已登记）：render 组件清单为 hb_render 本地
   同纪律清单宏；$crate 面验证后可合并。World 只存 presence/
   ticks、typed 值在调用方列是既有架构，RenderColumns 照此。
5. **Transform/父子传播无**：ExtractedPart.center 为世界坐标
   预计算；人体部件为子 Entity 时父变换传播无组件面（hb_math
   Transform 未进 ECS），登记待 transform 线。Overlay 相位仍无
   生产者（UI 舍弃，见 §6）。

### 计数（线7独立口径）

- hb_render selftest 48→59（+11，真跑通过）；core_pipeline
  25→26、post_process 27→28（边表探针各 +1）。
- Extract 组件面 5/5（mesh/material/light/camera/view），
  四类验收真渲染 1 场景（320x240 fast PNG + 材质变色对照）。
- 文件均 ≤1000 行（最大 extract_world.rt 733）；无 .py、无反射
  （清单宏）、bob submodule 零改动、GLB 默认。回退 0（全量
  selftest ok，既有 48 项未破）。
