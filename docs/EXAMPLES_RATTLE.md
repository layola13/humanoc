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
tools/humanoc.ml example         统一入口：编译框架+bob -> 下两行 -> verify
tools/build.ml hb_cli|bob        OCaml 直接编译 Bevy 框架与 bob 本体
examples_rattle/build_example.ml 编译 main.rt -> Extract -> 等价 diff -> 暂存 GLB
tools/humanoc.ml render          hb_cli build-pipe -> bob eval（视频参数）-> verify
```

旗舰例：`examples/3d_scene/main.rt`、`examples/cornell/main.rt`、
`examples/bloom_3d/main.rt`（100 细胞 + backdrop + bloom）。

## 一条命令验收（OCaml 驱动链）

统一入口是 `tools/humanoc.ml example`：OCaml 直接编译 Bevy
框架与 bob 本体、编译示例 `main.rt`、运行 Extract、spawn bob
并传递视频参数、verify，一条链走完，不假设任何预编译二进制：

```sh
ocaml tools/humanoc.ml example 3d_scene --size 854x480 --frames 150 --fps 30
ocaml tools/humanoc.ml example cornell            # 默认即 854x480/150/30
ocaml tools/humanoc.ml example bloom_3d --out build/examples_rattle_render/bloom_3d
```

链上三段（每段打印、fail-loud，任一段红即停，不拿旧二进制/
旧 gif 冒充新证据）：

1. `ocaml tools/build.ml hb_cli` — Rattle `--unproved` 编译全部
   hb Bevy 框架 crate → `build/hb_cli`；
2. `ocaml tools/build.ml bob` — 同样直接编译 `bob/` submodule
   （`bob/src/main.rt` + `kernel` + `heap:pool`，即其
   BUILD.bazel 的依赖图）→ `build/bob`，不用预编译 slabob；
3. `ocaml examples_rattle/build_example.ml <name> --render
   --size/--frames/--fps …` — 编译 `main.rt` → 运行示例
   （Startup spawn、Extract 写
   `build/examples_rattle/<name>/<name>.humanoc` 与
   `mount.pipe`）→ Extract 与仓内已提交 `.humanoc` 非注释行
   逐行等价 diff（顺序敏感）→ `gen.ml` 再生 GLB 并暂存到
   Extract 旁 → `tools/humanoc.ml render` 渲染 **Extract 出的**
   项目（不是仓内那份），把 `--size/--frames/--fps` 传给
   `bob eval`，driver 的 `verify ok` 为 bob 证据，gif 落
   `build/examples_rattle_render/<name>/<name>.gif`（或 `--out`）。

视频参数在编译前校验（坏尺寸/帧数/fps 大声失败、退出码非零，
不进渲染才发现）；`--frames` 必须 >1（example 产视频）。
显式 `--bob PATH`/`--hb-cli PATH` 是覆盖：该组件不编译且
打印跳过，不静默；`--skip-build` 跳过两段编译用预编译二进制
（隔离验证时用，须明示）。`build_example.ml` 单独跑仍可用
（`--render/--selftest/--size/--frames/--fps/--bob/--hb-cli/
--out`），但不编译框架/bob——验收口径以统一入口为准。
生成物（hb_cli、bob、Extract `.humanoc`、`.pipe`、GLB、gif）
全在 `build/`，不进仓（AGENTS.md）。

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
4. 预览图与画廊（AGENTS.md「示例预览图与画廊」永久规则；
   产出口径 2026-12-30 起改为 GitHub Action，见 AGENTS.md
   「效果渲染走 GitHub Action」与 docs/RENDER_CI.md：本地
   只做编译 + Extract 等价，verify 视频与预览静帧由
   Action 产出 artifact，下载回仓更新画廊并注 run 来源；
   下面命令是 Action 内同款口径，本地跑不算验收证据）：
   verify ok 后用同一 Extract 工程经 OCaml 驱动 bob
   真渲染 854×480 静帧 `preview/<name>.png`
   （`ocaml tools/humanoc.ml render --project
   build/examples_rattle/<name>/<name>.humanoc --out preview
   --fast --size 854x480 --frames 1 --render <name>.png`，
   注册 --spp/--no-fast 的例沿用其口径；与画廊既有图
   同规格 / 同命名 / 同平铺目录，禁模型生成图冒充），
   并更新画廊入口 `preview/README.md` 该例行（例名链接、
   预览图、来源命令、verify 口径）。新例 / 改几何同此；
   verify 未过则画廊登记「预览图待补（verify 未过）」
   无图一行，不放占位 / 旧图冒充。`preview/` 预览图
   png/jpg + README 进仓（生成物不进仓的唯一例外），
   GLB/gif/mp4/`.pipe` 等仍不进仓。
5. 提交只 add 自己路径：`examples/<name>/main.rt`（+ 必要的
   host 扩展）与 `preview/<name>.png`、`preview/README.md`。
   已提交 `.humanoc`/`gen.ml` 本轮保留作等价基准；
   全量迁移后 `.humanoc` 转生成物、移出仓是独立决策，不在本规范
   预设。
6. 示例用到的 project 键若 host 尚不支持（mat=/fur=/texture=/
   fog/tonemap/exposure/ortho/clip/rig 等），先在 host 加组件/
   SceneSettings 字段 + Extract 行 + 负向探针，再迁该例；禁止在
   示例里拼字符串绕过 Extract。

## 缺口登记（crates 侧，本轮不改 crates）

- **G1 清单宏不可跨 crate（已销账，host 清单手写残余登记）**：
  原状 `components!`/`resources!`/`messages!` 未
  `#[macro_export]` 且展开引用 `crate::` 路径，host 手写等价
  清单。2026-12-30 线7/8 修复（eea2f4b）：三宏
  `#[macro_export]` + 展开全 `$crate` 路径 + 生成
  `component_infos()/resource_infos()/message_infos()` 行表；
  跨 crate 探针 crate 与 hb_app selftest 组 31 内清单双证真通，
  示例/插件 crate 现可自带组件并注册进同一 World。host 手写
  清单（单一数据源 `COMPONENTS` 表）换宏展开是 host 侧后续
  小节，未换前不冒充已换（宏结构体无 Clone/Copy derive，
  host 现有 Clone/Copy 用法须先核）。
- **G2 HumanApp 无 World（已销账，静态缩到最小 shim）**：
  原状 HumanApp 不持有 World、`SystemFn` 无捕获，host 以
  `Mutex<Option<ExampleWorld>>` 静态桥接（自有 World 与 App
  分离）。现 HumanApp 真持有 World（world_host.rt），参数
  注入真路径落地（baec285，hb_app params.rt）：
  `CommandsParam` 只凭 `&mut HumanApp` 构造、
  `Query/Query2/Res/ResMut` 参数绑定 App World 与声明 crate
  typed 列（desync 大声失败）、`insert_resource_typed` 存
  真值、清单批 `register_*_infos` 双注册零半注册。host 侧
  落地（858e9ab）：`ExampleScene`（scene.rt）方法显式吃
  `&mut HumanApp`（spawn_bundle 进 App World + typed 列、
  validate_sync、Query 参数 census、Extract、layout 在
  scene 上），`register_with_app` 双注册描述行进调用方
  World（不再 name-only）；legacy 自由函数 API 静态缩为
  一对 `(HumanApp, ExampleScene)` shim（无平行 World/第二
  注册表），因 SystemFn 无捕获且已迁示例在 system 内调
  `host::spawn_*`。残余登记：SystemFn 签名保持不变（兼容
  全部已注册 system），typed 列仍在声明 crate（移入 App
  需 type erasure，铁律禁止），示例 argv 输出路径静态
  仍在各 main.rt。host selftest 29 探针含 app-bound 真
  旅程（未注册 spawn 大声、重复注册大声、spawn
  mesh/material/light/camera → census → Extract、desync
  大声）；同节修 Extract 同 part 多 mat/texture/fur 行
  last-wins（HEAD 自测本就因 duplicate mat 红，/tmp HEAD
  快照实证）。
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

## 迁移台账：C 组（skybox / spotlight / tonemapping / rect_light）

2026-12-30。验收一律经 OCaml 驱动链（OCaml 直接编译 Bevy
框架 + bob 本体 + 示例 `main.rt`，Extract 后把视频参数
854x480 / 150 帧 / 30fps 传给 bob eval，verify 收尾），逐例
驱动命令：

```sh
ocaml tools/humanoc.ml example skybox      --size 854x480 --frames 150 --fps 30
ocaml tools/humanoc.ml example spotlight   --size 854x480 --frames 150 --fps 30
ocaml tools/humanoc.ml example tonemapping --size 854x480 --frames 150 --fps 30
ocaml tools/humanoc.ml example rect_light  --size 854x480 --frames 150 --fps 30
```

- **rect_light**（`examples/rect_light/main.rt`）：统一入口
  exit 0；`equivalence ok`（10 语义行逐行一致）；
  `video params: --size 854x480 --frames 150 --fps 30 (5.00s)
  -> bob eval`；`verify ok (2 parts, 2 lights)`；gif
  `build/examples_rattle_render/rect_light/rect_light.gif`。
  host 负向探针 6/6。blocked 沿用已提交口径：RectLight
  range 20 无 area 形态、粗糙度键调/gizmo/FreeCamera/UI
  排除（见 main.rt 头注）。
- **spotlight**（`examples/spotlight/main.rt`，40 立方散布在
  setup 内复刻 gen.ml 的 MMIX LCG 同种子同抽取序，标记/灯
  4x4 网格循环）：统一入口 exit 0；`equivalence ok`
  （96 语义行）；同上 video params 行；
  `verify ok (73 parts, 17 lights)`；gif
  `build/examples_rattle_render/spotlight/spotlight.gif`。
  host 负向探针 9/9。blocked 沿用已提交口径：16 SpotLight
  锥角/sway/阴影图语义未落地（area 灯近似，不冒充 spot）、
  ChaCha8 精确序列未复刻、emissive/Hdr/UI/移动排除。
- **skybox**（`examples/skybox/main.rt`，28 渐变带
  horizon->zenith t^0.75 + 双山脊/雪帽/松树循环，色值按
  gen.ml 公式 round3）：统一入口 exit 1，停在等价 diff
  （65 行不同，见下 blocked）；数值等价核查（语义行按
  `:=,` 切 token、数值 token 按 float 比较）94 行
  numeric diff = 0。渲染证据经同一 OCaml 驱动的 render
  段对 Extract 项目取得：
  `ocaml tools/humanoc.ml render --project
  build/examples_rattle/skybox/skybox.humanoc --out
  build/examples_rattle_render/skybox --fast --size 854x480
  --frames 150 --fps 30 --render skybox.gif`
  -> `verify ok (86 parts, 2 lights)`，gif 同目录
  `skybox.gif`。host 负向探针 9/9。blocked：cubemap 照片/
  压缩格式轮换/TAA/SSAO/FreeCamera 沿用已提交口径；
  gen.ml 仍写 skybox.humanoc（冗余，删除是后续小节）。
- **tonemapping**（`examples/tonemapping/main.rt`，9 条曲线
  在 setup 内复刻 gen.ml 公式：Linear/Reinhard/
  ReinhardLuminance/Khronos 精确式、ACES Narkowicz、AgX/
  SomewhatBoring/Tony/BlenderFilmic sigmoid 近似，含推荐
  曝光与 AgX 饱和，色值 round3）：统一入口 exit 1，停在
  等价 diff（56 行不同，见下 blocked）；数值等价核查
  152 行 numeric diff = 0。渲染证据同 skybox 方式经
  `tools/humanoc.ml render`（同视频参数）对 Extract 项目：
  `verify ok (144 parts, 2 lights)`，gif
  `build/examples_rattle_render/tonemapping/tonemapping.gif`。
  host 负向探针 11/11。blocked：HDR 管线/自定义 shader/
  glTF 纹理/fog/按键切换/场景 3 沿用已提交口径；gen.ml
  仍写 tonemapping.humanoc（冗余，删除是后续小节）。

**C 组 blocked（等价 diff 形态，非语义差异）**：skybox /
tonemapping 的已提交 `.humanoc` 由 gen.ml 以 `%.3f` 写色值
（`0.840,0.890,0.950`、`1.000`），host Extract 的
`fmt_num` 去尾零（`0.84,0.89,0.95`、`1`），
`build_example.ml` 的逐行字符串 diff 因此红，统一入口在
渲染前停（fail-loud 正确，但挡住真等价例）。两例数值等价
已证（上），bob 真渲染 verify 已过。修复不在本组路径内，
候选：`build_example.ml` diff 做数值归一（推荐，gen.ml
再生仍写 `%.3f`，改已提交文件会被再生覆盖），或 host
`fmt_num` 改固定三位小数（会影响已迁例的等价面，须全量
复核）。修复后两例应以统一入口重跑验收再记 exit 0。

## 迁移台账：B 组（d–f，47 例）

2026-12-30 接替线核对：d–f 共 47 例 `main.rt` 已全部在仓
（`88df762` 46 例 decal..fur + fog 先行 `af9ee46`），无尚缺
例，不重做。`gen.ml` 全面改用 `hb_geometry`
（`4bcdd85` ecs_* 35 + eased/first_person/fur/free_camera、
`ec65cf1` decal/deferred/depth/easing/fog_volumes、
`f950b40` fog）；例外 eye/face_parts 参数化曲面
hb_geometry 原语不覆盖、保持 custom、Glb.write 只序列化
（`9657fd4` 登记）。

人模口径（AGENTS.md 整身一张皮禁切禁 CSG、仅眼球/牙/头发
独立）：eye 眼球归独立槽位、独立 lid 几何登记为待重组残余；
face_parts 独立拼装路线废弃、仅历史实验（teeth 归牙槽、
beard/moustache 归头发类，tongue/brow/lash/lip/nose 独立
几何不再沿用），登记于两例 `main.rt` 头（`11ae5c1`）。

验收（OCaml 驱动，854x480/150 帧/30fps）：编译
（Rattle `--unproved`）+ Extract 等价 **47/47 全过**
（`build_example.ml` equivalence ok，含 eye 44 行 /
face_parts 107 行语义行）。bob 渲染 verify 已过 3 例：
decal `verify ok (293 parts, 1 lights)`、easing_functions
`verify ok (210 parts, 1 lights)`、ecs_callbacks
`verify ok (8 parts, 2 lights)`，均 example ok 854x480/
150/30。**verify 残余登记（不冒充）**：其余 44 例渲染
verify 未完成——渲染队列拥堵（多线并发），前任 3 路
`build/df_render.ml` 车道仍在跑（已启动 9 例、完成 3 例，
日志 `build/df_logs/`），队列跑完后逐例以
`ocaml tools/humanoc.ml example <name> --size 854x480
--frames 150 --fps 30` 补 verify 再更新本台账；等价已过
不等于 verify 已过。

## 迁移台账：A 组（a–c，73 例）

2026-12-30 接替线核对：a–c 共 73 例，先行已提交 35 例
（batch1–14 等），在途未提交 38 例（app_plugin..
custom_skinned_mesh）本线接续完成：batch15–23
（`9fc19fc`/`87504a0`/`9664c99`/`f3b72ad`/`6c38ab9`/
`68aff7b`/`2fa3337`/`89e999c`/`58a9e86`），a–c
`main.rt` 73/73 在仓。`gen.ml` 全面改用 `hb_geometry`
（clothing 例外：hb_cli clothing-fit/bake 真链路、单皮
macro body + 独立 garment，符合人模口径整身一张皮禁切
禁 CSG、服装非人体本体独立）；blend_modes 同步
obj->glb；auto_exposure/color_animation 修 `#use` 路径。
每例头注释登记 blocked。

验收（OCaml 驱动）：38 例编译（Rattle `--unproved`）+
Extract 等价 + gen GLB staging **38/38 全过**
（equivalence ok）。框架+bob 由统一入口全链编译一次
（app_plugin 首跑 [1/3][2/3] build ok），其余例
`--skip-build` 明示复用。bob 150 帧渲染 verify 已过
2 例：asset_web_asset `verify ok (4 parts, 2 lights)`、
blend_graph `verify ok (18 parts, 2 lights)`，均
example ok 854x480/150/30；同款 bob 预览图已生成
`preview/png/{asset_web_asset,blend_graph}.png`
（`56e6f6d`，854x480 静帧 verify ok），画廊 README
正与 origin preview-gallery 合并中，合并后登记行。
**verify 残余登记（不冒充）**：其余 36 例 150 帧渲染
verify 未完成。用户新分工（2026-12-30）：效果渲染放
GitHub Action，本地只做等价校验——本地长时批量渲染
队列已停（3 路全杀，含在途 app_plugin_group/
audio_audio/blur/atmospheric_fog 子进程），不再本地
补渲染；36 例渲染 verify + 同款预览图 + 画廊行交
GitHub Action（命令口径
`ocaml tools/humanoc.ml example <name> --size 854x480
--frames 150 --fps 30`），Action 结果回来再更新本
台账。本地口径到此为止：编译+Extract 等价 38/38 过
即提交（batch15–23），等价已过不等于 verify 已过。
push 残余：本地 main 与
origin/main 分叉（本地领先含他组提交、origin 含
preview-gallery 合并 3 提交），共享工作树有他组
在途改动，本线未强行 rebase/push，候协调者合并推送。
