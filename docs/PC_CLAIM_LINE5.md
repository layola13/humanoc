# PlayCanvas 未抄模块认领登记（线5）

2026-12-31，基线 `docs/PC_LEDGER.md` 未抄 22 模块。
分工：按台账表序对半分，前 11 个归线4，后 11 个归线5，
不重叠。线5认领（台账序第 12–22）：

| # | 模块 | 上游文件/行 | 落点计划 |
|---:|---|---:|---|
| 12 | framework/gsplat | 1 / 501 | crates/hb_pc_scene_ext/src/gsplat_processor.rt |
| 13 | framework/input | 1 / 1245 | crates/hb_pc_scene_ext/src/element_input.rt |
| 14 | framework/lightmapper | 7 / 1581 | crates/hb_pc_scene_ext/src/lightmapper.rt |
| 15 | scene/animation | 2 / 391 | crates/hb_pc_scene_ext/src/animation.rt |
| 16 | scene/batching | 4 / 1202 | crates/hb_pc_scene_ext/src/batching.rt |
| 17 | scene/compress | 2 / 141 | crates/hb_pc_scene_ext/src/compress.rt |
| 18 | scene/features | 10 / 544 | crates/hb_pc_scene_ext/src/features.rt |
| 19 | scene/gsplat | 15 / 4742 | crates/hb_pc_scene_ext/src/gsplat.rt |
| 20 | scene/gsplat-unified | 34 / 14925 | crates/hb_pc_scene_ext/src/gsplat_unified.rt |
| 21 | scene/immediate | 4 / 757 | crates/hb_pc_scene_ext/src/immediate.rt |
| 22 | scene/particle-system | 4 / 1822 | crates/hb_pc_scene_ext/src/particle_system.rt |

口径（不注水）：逐模块语义抄入子面 = 常量/枚举/默认值/
纯逻辑计划与校验按上游语义在 Rattle 重实现 + selftest
探针（含负向探针）；GPU/DOM/Worker/wasm 执行面 loud
blocked 登记，语义抄入不冒充已执行/已渲染；bob traced
是唯一验收真相。残余逐模块在各文件头与本文档更新登记，
不按模块行数算完成率。

铁律：无 Python/JS、Rattle `--unproved`、std 预编译
`.rti`（tools/rattle_std.ml）、单文件 ≤1000 行、只提交
自己路径（本文件 + crates/hb_pc_scene_ext/）。

## 提交事故登记

2026-12-31 `5f2f5f9`（lightmapper 小节）：共享 index 中他线
（hb_pc_graphics preprocessor/runtime_chunks + PC_GRAPHICS.md）
已暂存文件被一并提交推送。内容完整保留、未改写已推送历史
（避免 force-push 扰动他线）；此后线5提交一律用 pathspec
限定自己路径。归属以文件路径为准，不以该提交信息为准。

## 完成登记（2026-12-31）

11 模块全部语义抄入子面落地 `crates/hb_pc_scene_ext/`
（probe 自测 106 探针绿，`ocaml -I tools
crates/hb_pc_scene_ext/probe.ml`，--unproved + 预编译 std）：

| 模块 | 文件 | 提交 |
|---|---|---|
| scene/compress + scene/animation | compress.rt / animation.rt | 178495a |
| scene/features + scene/immediate | features.rt / immediate.rt | b2326c3 |
| scene/batching | batching.rt | be33abb |
| scene/particle-system | particle_system.rt | fcbb3ce |
| framework/input | element_input.rt | 48db4de |
| framework/lightmapper | lightmapper.rt | 5f2f5f9（混提交见上） |
| scene/gsplat + framework/gsplat | gsplat.rt / gsplat_processor.rt | 2ceec43+3bbe981 |
| scene/gsplat-unified | gsplat_unified.rt | 本提交 |

残余（不注水）：各模块 GPU/DOM/Worker/wasm 执行面 loud
blocked 登记在文件头；hb_cli/tools/build.ml 接线已做
（线4合并：build 注册 + hb_cli deps + selftest 一行，
hb_cli selftest 面实跑绿）；语义子面 ≠ 整模块抄完，
台账状态升级待线7复算。bob traced 唯一验收。
