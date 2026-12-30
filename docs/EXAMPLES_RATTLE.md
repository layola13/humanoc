# Rattle 示例入口形态与迁移规范（P0 旗舰切片）

2026-12-30。现状审计：256 个 `.humanoc` + 256 个 `gen.ml` + 0 个
Rattle 示例源码——示例绕过 HumanApp/ECS 框架，场景构成只存在于
手写/OCaml 生成的项目文件里。本规范建立示例的 Rattle 入口形态，
并以 3 个旗舰例打通真链路：

```
examples/<name>/main.rt          示例源码（Bevy main.rs 对应物）
  HumanApp + systems! 清单
  Startup system  spawn Entity+Component（mesh/material/light/camera）
  Extract system  冻结 World -> .humanoc + mount.pipe
        │ 消费
examples_rattle/hb_example_host/  示例侧共享 host crate
  组件清单 / typed columns / spawn API / Extract
        │ 消费现有 API（不改 crates）
crates/hb_ecs  World/Registry    crates/hb_app  HumanApp/schedule
crates/hb_plugins_bob            parse_project / pipe_writer（唯一 .pipe 写者）
        │ OCaml 胶水（Rattle 无 subprocess API）
examples_rattle/build_example.ml 编译 -> Extract -> 等价 diff -> 暂存 GLB
tools/humanoc.ml render          hb_cli build-pipe -> bob eval -> verify
```

旗舰例：`examples/3d_scene/main.rt`、`examples/cornell/main.rt`、
`examples/bloom_3d/main.rt`（100 细胞 + backdrop + bloom）。

## 一条命令验收

```sh
ocaml examples_rattle/build_example.ml 3d_scene --render
ocaml examples_rattle/build_example.ml cornell --render
ocaml examples_rattle/build_example.ml bloom_3d --render
ocaml examples_rattle/build_example.ml 3d_scene --selftest   # 负向探针
```

每步 fail-loud：rattle `--unproved` 编译示例 crate → 运行示例
（Startup spawn、Extract 写 `build/examples_rattle/<name>/<name>.humanoc`
与 `mount.pipe`）→ Extract 与仓内已提交 `.humanoc` 非注释行逐行
等价 diff（顺序敏感）→ `gen.ml` 再生 GLB 并暂存到 Extract 旁 →
`tools/humanoc.ml render` 渲染 **Extract 出的**项目（不是仓内那份）
854x480、150 帧、30fps，driver 的 `verify ok` 为 bob 证据。
生成物（`.humanoc` Extract、`.pipe`、GLB、gif）全在 `build/`，
不进仓（AGENTS.md）。

## 示例形态（迁移模板）

每个示例一个 `examples/<name>/main.rt`，结构固定：

1. `META: ProjectMeta` — character_id/topology/params_hash，与已
   提交 `.humanoc` 头一致（等价 diff 的一部分）。
2. `setup` system（`ScheduleLabel::Startup`）— 用 host spawn API
   建场景：`spawn_part(name, file, preset, color)`（MeshPart+
   Material+Transform3 bundle）、`spawn_camera`、
   `spawn_point_light` / `spawn_area_light` / `spawn_sun_light` /
   `spawn_spot_light`、`set_bloom` / `set_background`。坐标一律
   bob 空间（z-up）；Bevy y-up 换算在注释里写明
   `(x,y,z)->(x,-z,y)`，几何烘焙在 `gen.ml` 的 GLB 里。
3. `extract` system（`ScheduleLabel::Extract` / `SystemSet::Extract`）
   — `host::extract_project` + `host::extract_pipe` 写 argv 给的
   `--out/--pipe` 路径。
4. `hb_app::systems!` 清单注册（reads/writes 写真实组件名，
   ambiguity 检查生效）；`main` 注册组件名到 HumanApp、
   `run_headless`、打印 app log 与 system 名表，失败非零退出。
5. `--selftest` 跑 host 负向探针（无 camera Extract、重名 part、
   `../` 文件、非零 Transform、双 camera 全部必须大声失败）。

host 组件清单（`examples_rattle/hb_example_host/src/lib.rt`，
id 500+，单一数据源 `COMPONENTS` 表）：MeshPart、Material、
Transform3、Camera3d、PointLight、AreaLight、SunLight、SpotLight、
SceneSettings。Extract 行序与已提交 `.humanoc` 一致（schema、id、
rig=none、camera、lights、bloom、background、parts，parts/lights
按 spawn 序），Extract 结果立即经
`hb_plugins_bob::project::parse_project` + snapshot `validate()`
复验，`.pipe` 经 `pipe_writer::render_pipe` 生成——Extract 不可能
产出真管线会拒绝的项目。

## 迁移一个存量示例的步骤

1. 读 `examples/<name>/<name>.humanoc` 与 `gen.ml`，确认场景构成
   （parts/preset/颜色、camera、lights、bloom 等键）与 Bevy 原例
   语义注释；gen.ml 若同时写 `.humanoc`（如 bloom_3d），注意
   Extract 等价后该写出成为冗余、但本轮不删（删 gen.ml 写出是
   后续小节，须单独验证）。
2. 按模板写 `main.rt`：META 头抄已提交值，setup 按 `.humanoc`
   行序 spawn（parts 序 = 已提交序），数值逐字对应（颜色三元组、
   灯功率、fov）。程序化场景（网格/哈希选材）在 setup 里用
   Rattle 复刻同一确定性算法（如 bloom_3d splitmix64）。
3. `ocaml examples_rattle/build_example.ml <name> --render`：
   等价 diff 必须为零、bob `verify ok`、480p 5s gif 产出。
   diff 非零先修 main.rt，不改已提交 `.humanoc` 迁就 Extract。
4. 提交只 add 自己路径：`examples/<name>/main.rt`（+ 必要的
   host 扩展）。已提交 `.humanoc`/`gen.ml` 本轮保留作等价基准；
   全量迁移后 `.humanoc` 转生成物、移出仓是独立决策，不在本规范
   预设。
5. 示例用到的 project 键若 host 尚不支持（mat=/fur=/texture=/
   fog/tonemap/exposure/ortho/clip/rig 等），先在 host 加组件/
   SceneSettings 字段 + Extract 行 + 负向探针，再迁该例；禁止在
   示例里拼字符串绕过 Extract。

## 缺口登记（crates 侧，本轮不改 crates）

- **G1 清单宏不可跨 crate**：`hb_ecs` 的 `components!`/
  `resources!`/`messages!` 未 `#[macro_export]`，且展开引用
  `crate::component`/`crate::error`/`crate::macros`。探针实证
  （2026-12-30）：示例 crate 调用报 `no macro named 'components'
  is in scope`。host 因此手写等价清单（结构体+Component impl+
  Registry 行+generation 校验 columns），单一数据源仍是
  `COMPONENTS` 表。crates 修复方向：宏 `#[macro_export]` +
  `$crate` 路径，之后 host 清单可换回宏展开、示例可自带组件。
- **G2 HumanApp 无 World**：`SystemFn = fn(&mut HumanApp)` 无捕获、
  HumanApp 不持有 World，system 无法经 app 触达 ECS 状态；
  `static mut` Rattle 不支持（探针实证）。host 以
  `Mutex<Option<ExampleWorld>>` 静态桥接（一进程一 app，恰是
  Bevy 示例形态），示例 argv 输出路径同理。crates 修复方向：
  HumanApp 持有 World 或 SystemFn 带 context，之后删静态桥。
- **G3 无 per-part transform**：`.humanoc`/`pipe_writer` 的 part
  无变换，位置烘焙在 GLB。`Transform3` 组件存在以便示例陈述
  放置，Extract 对非零值大声拒绝（不静默丢弃）。动画/移动类
  示例（animated_transform 等）迁移前须先有 project/pipe 的
  transform 或 clip 通道。
- **G4 AppError 无通用 system 失败变体**：host `system_error`
  借 `InvalidClock{detail}`（hb_app selftest 先例）带
  `example system:` 前缀。crates 修复方向：加
  `SystemFailed { system, detail }` 变体。
- **G5 几何仍在 gen.ml**：本轮只迁场景构成；GLB 生成仍是 OCaml
  `gen.ml`（AGENTS.md 允许的胶水语言），如 bloom_3d 的 cell
  哈希在 main.rt 与 gen.ml 双写。几何生成迁 Rattle（hb_mesh/
  hb_shape 驱动）是后续线，不与本规范混报。

## 残余与口径

- 已迁 3/256（旗舰），其余 253 例仍是 `.humanoc`+`gen.ml` 形态，
  按上节逐例迁；计数不跨线求和、不冒充全量。
- Extract 等价 = 与已提交 `.humanoc` 语义行逐行一致；注释头
  不同（Extract 头注明源头是 main.rt），不算差异。
- bob 渲染证据口径：`tools/humanoc.ml render` 对 Extract 项目
  的 `verify ok` 行 + gif 文件；`mount.pipe` 为 Extract 经
  pipe_writer 的直出，与 driver 内部 build-pipe 同源同写者。
- 并发线正在改 crates（hb_ecs bundle、hb_app world_host、
  hb_render extract_world 等，2026-12-30 观察到未提交改动）：
  G1/G2 可能被其修复；host 桥接在修复落地并验证后再拆，
  不预先假设新 API。
