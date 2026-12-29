# AGENTS.md — humanoc 全局铁律

本文件是本仓所有 agent / 贡献者的全局规则，优先级高于 PLAN.md、
COPYPLAN.md 中的旧表述；冲突时以本文件为准，并顺手修正旧文档。

## 行数上限

- **所有新增的类文件（源码文件）禁止超过 1000 行。**
- **所有代码函数禁止超过 1000 行。**
- 超限按语义拆分模块（语义化文件名，禁止序号命名），保持公开 API
  不变；拆分不是改语义，计数口径不变。

## 提交与批准

- **所有提交默认批准，不要再次循环询问。** 改完直接 commit + push
  （push 用 `~/.ssh/humanoc_ed25519`，目标
  `git@github.com:layola13/humanoc.git` main）。
- **禁止停止：持续推进轮次。** 一节完成即开下一节，不因单节
  完成而停工等待；只有用户明确叫停、或真 blocked 且无可推进
  项时才停下汇报。
- **不用扫描了：直接写、直接编译、直接测试。** Rattle 编译快，
  写一小节 → 编一小节 → 测一小节 → 提交推送，循环推进；
  不再做差分扫描轮次，问题靠编译与测试当场暴露、当场修。
- **保持节奏：完成一小节就提交推送。** 不攒大包；每个可独立
  验证的小节（一条线一轮、一个卡点解开、一份文档定版）完成即
  commit + push，再继续下一节。
- 并发 agent 只改自己线路径；协调者统一核对、提交、push。

## 语言与架构

- 全 Rattle 实现，无 Python / JS；离线数据工具同样 Rattle crate。
- 脚本协助语言用 **OCaml 4.14.1**，与其他项目同步（构建/对拍/
  数据处理等辅助脚本写 OCaml，不写 Python/JS/shell 逻辑脚本）。
- **禁止出现 `.py` 文件**：本仓自有树内不得新增/保留任何 `.py`，
  入口是 Rattle 编译的 `hb_cli` 二进制。（`bob/` submodule 是
  上游官方仓、零改动铁律优先，其内文件不归本仓管。）
- 禁止一切反射：注册信息由 X-macro 清单宏单一数据源展开
  （`components!` / `systems!` / `params!` / `loaders!` 等）；
  不照搬 Bevy `#[derive(Component/Reflect)]` 形态。
- Entity 是空逻辑部件、纯 ID（+generation），不存数据不带行为；
  人体是带 ID 的 Character Entity，部件为子 Entity 经关系
  Component 挂接。
- Rust 风格 crates 分层，架构抄 Bevy（App / Plugin / ECS /
  System / Schedule / Asset）。插件 crate 扁平命名
  `crates/hb_plugins_<name>/`（如 `hb_plugins_eye`），
  不用 `hb_plugins/<name>` 旧路径表述。

## 编译

- Rattle 编译一律 `--unproved`，禁止验证、不查证明。
- 编译低并发：`-j 2` 或以下（单次串行调用即低并发）。
- 节奏：写一小节 → 编一小节 → 测一小节 → 提交推送；
  不攒大包、不先扫后编。

## 许可红线

- bob 以 git submodule 链接官方 `bndrwe/bob` 于 `bob/`，只读
  零改动，submodule 内不做本地提交；同步 = 更新 submodule 指针
  后对拍，红则回退旧指针。
- mpfb2 只抄 CC0 数据（`src/mpfb/data/`），GPL 代码一行不抄。
- humanoit 学算法与参数组织、Rattle 重实现，不拿其资产
  （83MB 下载包、Unreal/Meta/SAFE-Hair 等条款数据），不抄固定
  拓扑索引。
- **bevy 全部模块照抄（MIT/Apache，保留归属声明），除了
  UI、2D 之类，其他 3D 一律照抄，底层用 bob 替换**（wgpu/
  渲染后端/窗口面不抄，接口与语义抄，执行降为 bob
  `.pipe`/`eval --fast`）。不抄：UI（bevy_ui/ui_render/
  ui_widgets/feathers/text/a11y/input_focus）、2D（sprite/
  sprite_render）、平台窗口（window/winit/android/clipboard/
  gilrs）、proc-macro（derive/macro_utils/encase_derive/
  dylib）、`bevy_reflect`（禁反射铁律优先，注册走清单宏）。
  3D 模块覆盖：render/pbr/core_pipeline/mesh/material/light/
  camera/animation/scene/gltf/image/color/shader/gizmos/
  picking/post_process/anti_alias/shape/solari/extract 等，
  一模块一 hb crate（或并入既有线 crate 并登记映射）。
- **原版 Bevy examples 全抄，一律 5 秒视频，底层 bob。**
  examples 作为验收面逐个打通（清单 docs/BEVY_EXAMPLES.md）：
  每例 humanoc 工程 + bob 真渲染 480p（854×480）5 秒视频
  （150 帧 30fps）验收，UI/2D/窗口/反射类按排除表登记。
  Cornell Box 为当前里程碑优先打通。
- **接口 crate 不做空壳：每个接口 crate 必须落地 bob 真调用
  并真跑验证。** 抄 Bevy 接口可以，底层要用 bob 真正驱动：
  mesh→load()、material/pbr→mat()、light→light()、
  camera→camera()、render/pipeline→eval --fast/--render、
  scene/gltf→load()/GLB、shape/gizmos→几何原语、animation→
  skeleton/bind/clips。只产数据/片段不算完成，必须经
  pipe_writer 唯一写者进 .pipe、OCaml 驱动真跑 bob eval、
  verify 通过才算落地；bob 无对应面的逐项登记 blocked，
  不冒充已驱动。

## 计数与诚实

- 各线独立计数，不跨线求和；真差异 / 重分类 / blocked / 回退
  分开报；抄完 ≠ 一致 ≠ 能跑。
- 不静默降级：未知键 / 越界 / 哈希不一致 / 版本不匹配 /
  注册冲突一律大声失败。
- 修复不破坏已一致项；回退先修回退再报新进展。
- 确定性优先：同输入同输出，串行执行器先行。
- **默认 GLB，不要 OBJ**：部件网格默认一律 GLB。gen.ml 用
  `tools/glb.ml`（`#use "../../tools/glb.ml"`，场景 Z-up 坐标
  内部转 glTF Y-up）写 `<part>.glb`，.humanoc 的 part= 指
  .glb，pipe_writer 发 `load("<part>.glb")` 由 bob 加载；
  新 example / 新部件禁止再写 .obj。存量 .obj 部件是待迁移
  登记项：驱动 build/render 时对 .obj 部件大声警告（不静默
  降级、也不硬断未迁移 example），迁移后警告消失。
  存量迁移已完成（2026-12-30）：smoke 的 body/eye_l/eye_r
  已由 `examples/gen.ml`（smoke.humanoc 在 examples/ 根，
  gen.ml 与之同目录，`#use "../tools/glb.ml"`）参数化等价
  生成 .glb，`examples/smoke.humanoc` 的 part= 与
  hb_plugins_bob 的默认值/单测字符串（snapshot/pipe_writer/
  project/project_knobs）已改指 .glb，原三个 .obj 文件已删、
  不保留 OBJ 副本。仓内其余 .obj 字面量均为有意保留并登记：
  bob 支持格式清单与 legacy 警告/负例路径（project 扩展名
  表、hb_anim/hb_scene 警告、hb_gltf/hb_mesh 负例与格式
  对照）、mpfb 上游 CC0 数据文件名（hb_domain/hb_tools 的
  base.obj）；这些不是部件默认值，不迁。
- **生成物不进仓**：examples/*/*.glb 与 examples/*.glb 等
  生成网格 .gitignore（examples/*/*.obj 忽略仅防 legacy
  生成物误入仓），只提交 gen.ml + .humanoc；驱动
  build/render 前自动跑 gen.ml 重新生成。提交前 git status
  核对无生成 glb/obj。
