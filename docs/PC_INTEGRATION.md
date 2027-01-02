# PC 分支整合审计（线1，2027-01-01）

审计对象：本地 `playcanvas` HEAD `98fbf7e` vs `origin/playcanvas`
`9a85495`，merge-base `f05cb4b`，本地 ahead 11 / behind 13。
方法：`git cherry`（patch-id）+ `git range-diff` + 树 diff +
WIP 文件逐个 hash 对比 origin。协调者统一整合，本文件只记录审计，
不构成 rebase/推送动作。铁律不变：Rattle `--unproved`、std `.rti`
预编译复用、无 py/js、文件 ≤1000 行、bob traced 唯一验收、
fast/fastpl 不进 preview/台账、blocked 如实登记不假装。

## 等价表（本地 11 ahead）

| 本地 | 远端对应 | 判定 |
|---|---|---|
| c322086 lit assembly | 3f8c438 | 语义等价（远端版基于 shadow/area 之上，自测 280→302 vs 本地 274→296） |
| 4446c02 shader compile paths | 9d21b83 | 语义等价（远端 302→311 vs 本地 296→305） |
| 717f93f local/directional chunks | 5756014 | 语义等价（远端 325→334、manifest 16→22 vs 本地 305→314） |
| 8b45d35 claim #5 taa | e539471 | patch-id 完全等价 |
| 496dbce claim #4 anti-aliasing | 6ece5e2 | patch-id 完全等价 |
| db53089 台账重算+blocked 注册表 | 无 | **本地真独有**（见下） |
| c641937 post exec-plan | c4dfd35 | patch-id 完全等价 |
| 738ff95 hb_gpu SPIR-V 消费门 | 无 | **本地真独有**（见下） |
| 0f1d737 framework 深化 | 4a0b3b5 | patch-id 完全等价 |
| 79d1106 renderer 深化 | 2c6ded3 | patch-id 完全等价 |
| 98fbf7e hb_pc_spirv emitter | 15c0e67 | patch-id 完全等价 |

## 真缺失

本地独有、远端没有（rebase 时必须保留，丢弃即真丢失）：

- `738ff95` hb_gpu SPIR-V 消费门：对象存在于本地仓（commit，
  parent c641937），7 文件 +1577 行（spirv_consume.rt 818、
  spirv_consume_selftest.rt 459、spirv_module_frame.rt 186、
  lib/probe_main/selftest 接线、docs/GPU_SPIKE.md）。远端树中
  这 3 个新文件不存在，lib/probe/selftest/GPU_SPIKE 为旧版。
  与远端无文件级冲突预期（远端未动 hb_gpu）。
- `db53089` 台账重算：对象存在（parent 496dbce），只改
  docs/PC_LEDGER.md + docs/PC_EXAMPLES.md。远端 PC_LEDGER 无此
  重算（44/2/0/9 + blocked 主表）；但其口径已过时（写于
  feature chunks 全转写与 examples #4/#5 建成之前，自称
  examples 3/20、shadow/area/particle/gsplat WIP 未计）。
  整合后必须按新 HEAD 重算，不得原样当现行台账，也不得丢弃
  blocked 主表。PC_EXAMPLES/PC_LEDGER 与远端 #4/#5 建成提交
  同文件，预计冲突，手工合并后重算。

远端独有、本地没有（behind 13 中真新增 4 个，其余 9 个为上表
等价对应）：

- `3941ebc` feature chunks shadow+area（20 bodies，自测 274→280）
- `ed946de` feature chunks particle+gsplat（133 bodies，311→325）
- `34103ae` examples #5 taa 建成（bob traced，89±5，低于 90 如实）
- `9a85495` examples #4 anti-aliasing 建成（bob traced，86±5，
  低于 90 如实；含 tools/humanoc.ml staging dedup、preview/
  gallery/SIMILARITY 更新）

## 工作树 WIP（他人，未动）

hb_pc_graphics feature chunk WIP 共 24 文件（8 改 + 16 未跟踪），
另有已暂存的 docs/PC_EXAMPLES.md 删除（11 行）——均未触碰。
逐文件 hash 对比 origin：22/24 与 origin 逐字节相同（含全部
16 个未跟踪 chunk body 文件）；仅 2 个不同：

- `shader_chunks.rt`：与 origin 差 22/22 行，纯 local/directional
  分支块位置不同（WIP 把 shadow/area 接到含 local/directional
  的本地 HEAD 上），语义等价。
- `docs/PC_GRAPHICS.md`：WIP 为 12 collection / 自测 280 的旧
  口径，origin 为 16 collection / 325（含 particle/gsplat），
  origin 更新。

结论：WIP 是远端 3941ebc（shadow+area）贴到本地 HEAD 的等价
副本，particle/gsplat body 文件虽在但未在 WIP 的
shader_chunks/PC_GRAPHICS 接线计数。rebase 后 WIP 应为空或仅剩
排序差异；但删除/stash 须 WIP 所有者或协调者确认，审计线不处置。

## 可执行整合顺序（协调者）

1. 先处置 WIP：向所有者确认后，按上表认定其与 origin 等价再
   清理工作树（含已暂存 PC_EXAMPLES 删除的去向确认）；未确认
   前不要 rebase，避免冲突误伤。
2. `git rebase origin/playcanvas`（用户已批准 rebase 并推送）。
   预期：9 个等价提交自动跳过（patch-id 相同 6 个；lit/compile/
   local-directional 3 个可能因计数/manifest 上下文冲突，
   一律以远端版为准——远端自测计数更高、含 feature chunks，
   本地版无独有内容）。
3. 保留并落在新 HEAD 之上：`738ff95`（预期干净应用；应用后跑
   hb_gpu selftest，口径 646→717，`--unproved` + std `.rti`）
   与 `db53089`（PC_LEDGER/PC_EXAMPLES 冲突手工合并，保留
   blocked 主表，随后按整合后 HEAD 重算台账：feature chunks
   全量、examples 5/20 且 #4 86±5 / #5 89±5 均低于 90、
   SPIR-V 消费门已落但 GLSL/WGSL→SPIR-V lowering 仍 blocked）。
4. 本文件（PC_INTEGRATION.md）随 rebase 一并保留，整合完成后
   由协调者更新本文件状态或归档。
5. 验证：hb_cli selftest 全绿（graphics 口径以远端 334 为准）、
   hb_gpu 717、truth_guard violations=0、preview 只含 bob
   traced（fast/fastpl 不进 preview/台账）；再推送
   origin/playcanvas，恢复 8 线。
