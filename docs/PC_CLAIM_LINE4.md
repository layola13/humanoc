# PlayCanvas 未抄模块认领登记（线4）

2026-12-31，基线 `docs/PC_LEDGER.md` 未抄 22 模块。
分工：按台账表序对半分，前 11 个归线4，后 11 个归线5
（线5见 `docs/PC_CLAIM_LINE5.md`），不重叠。线4认领
（台账序第 1–11）：

| # | 模块 | 上游文件/行 | 落点计划 |
|---:|---|---:|---|
| 1 | (root) index.js | 1 / 440 | crates/hb_pc_extras/src/root_index.rt |
| 2 | extras/(root) index.js | 1 / 123 | crates/hb_pc_extras/src/extras_index.rt |
| 3 | extras/debug | 1 / 318 | crates/hb_pc_extras/src/debug_clusters.rt |
| 4 | extras/exporters | 3 / 2128 | crates/hb_pc_extras/src/exporters.rt |
| 5 | extras/grid | 2 / 1097 | crates/hb_pc_extras/src/grid.rt |
| 6 | extras/probe-volume | 5 / 3665 | crates/hb_pc_extras/src/probe_volume.rt |
| 7 | extras/renderers | 6 / 3629 | crates/hb_pc_extras/src/renderers.rt |
| 8 | extras/voxel | 1 / 615 | crates/hb_pc_extras/src/voxel.rt |
| 9 | framework/bundle | 2 / 495 | crates/hb_pc_extras/src/fw_bundle.rt |
| 10 | framework/features | 3 / 80 | crates/hb_pc_extras/src/fw_features.rt |
| 11 | framework/graphics | 4 / 1412 | crates/hb_pc_extras/src/fw_graphics.rt |

口径（不注水）：逐模块语义抄入子面 = 常量/枚举/默认值/
纯逻辑计划与校验按上游语义在 Rattle 重实现 + selftest
探针（含负向探针）；GPU/DOM/Worker/wasm 执行面 loud
blocked 登记，语义抄入不冒充已执行/已渲染，形态落地
不计已抄；bob traced 是唯一验收真相。残余逐模块在各
文件头与本文档更新登记，不按模块行数算完成率。

铁律：无 Python/JS、Rattle `--unproved`、std 预编译
`.rti`（tools/rattle_std.ml）、单文件 ≤1000 行、只提交
自己路径（本文件 + docs/PC_LEDGER.md 认领节 +
crates/hb_pc_extras/ + build/hb_cli 接线行）。
只有用户能叫停，禁止停止。
