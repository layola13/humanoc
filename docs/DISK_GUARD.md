# 磁盘守卫（可再生缓存清理）

用户 2027-01-01 定：本机磁盘满了及时清理缓存。本文是规则层，
执行面是 OCaml 工具 `tools/disk_guard.ml`（无 .py/.js）。

## 阈值与触发

| 级别 | 条件（任一） | 动作 |
|---|---|---|
| ok | use < 85% 且 free ≥ 15 GiB | 只盘点，不清（`--clean` 无 `--force` 时 no-op） |
| CLEAN | use ≥ 85% 或 free < 15 GiB | `ocaml tools/disk_guard.ml --clean` 清 tier1+tier2 |
| CRITICAL | use ≥ 92% 或 free < 8 GiB | 同上且含 tier3（或显式 `--critical`） |

每条线开工/收尾各跑一次盘点
`ocaml tools/disk_guard.ml`（缺省仓根、只读）；verdict 不是
ok 时按上表清，清完把 freed 量写进当节 commit 说明。
单线只清自己/陈旧生成物时用 `--only <relpath>` 限定，
不整扫其他线正在用的 build 树。

## 可再生清单（allowlist，工具内单一数据源）

- tier1 tmp/staging：`build/**/.staging`、`build/*.tmp-*`、
  `build/**` 下 `.tmp/.gif/.mp4/.y4m/.webm/.mov/.pipe`、
  `preview/glb_work/`、`preview/**/.staging`、`preview/**`
  下 stray `.glb/.gltf/.obj/.tmp/.gif/.mp4/.y4m/.webm/.mov/
  .pipe`（线7 复核补，见下）。中间物，随时可清。
- tier2 build 产物：`build/examples`、`build/examples_rattle`
  及 `build/` 下其余目录（keep 名单除外）。gen.ml/驱动
  重跑再生；清前确认没有其他线正在该树渲染。
- tier3 生成/抓取网格：`examples/**` 下 `.glb/.gltf/.obj`
  （全部 gitignored）。gen.ml 再生或 pinned fetch 重抓，
  但重抓耗网络、其他线可能正用，只在 CRITICAL 清。

## 永不清（fail-closed，工具硬拒）

- 源码：`crates/`、`examples/*/main.rt`、`gen.ml`、`tools/`、
  `docs/`；git tracked 文件一律不删（候选树含 tracked
  文件整棵拒绝并大声报）。
- `preview/` 验收面（png/画廊/logs）：bob traced 唯一验收
  真相，清缓存不得动预览图；仅中间物例外（`glb_work/`、
  `.staging/`、stray 网格/媒体/pipe 文件，tier1）。
- `build/rattle-std/`（std 预编译 .rti 复用，用户
  2026-12-31）与 `build/hb_cli`（当前驱动二进制）。
- `bob/` submodule；仓外路径、symlink 指向一律拒绝，
  不跟随 symlink 删除。
- 其他线的 worktree：只登记大小、不代删；`git worktree
  prune` 只清目录已消失的 prunable 元数据。

## 负向探针（`--selftest`，fixture 在 /tmp）

非仓根拒绝、--only preview/源码拒绝且不扩散成整扫、
阈值下 clean no-op、阈值上 clean 无 --force 触发、
tier3 无 --critical 保留、keep 名单保留、symlink
逃逸目标不动、preview .staging/pipe 入 tier1 且清后
png 保留。16 项 ok（2027-01-01 线7 复核实测）。

## 2027-01-01 线8 盘点与清理实测

- 盘点时点：150G 盘 use=58%、free=62.7GiB，verdict=ok
  （未达阈值）；`build/` 约 617M。
  tier1 14 路径 137.2 MiB（两处 `.staging` 69.0+68.0）、
  tier2 13 路径 562.4 MiB（examples_rattle 290.9、
  examples 137.6、ledger8-head 110.2、gpu-obj 14.7、
  各线 probe 约 9.5）、tier3 96 文件 283.9 MiB
  （examples 下生成/抓取 GLB，最大 house/pbr-house
  约 66.5 MiB×3）。tier1 与 tier2 重叠（.staging 在
  build/examples 内），合计不可直接相加；freed 按
  删除时实测、不双计。
- 本节实际清理（--only 限定自己/陈旧项，未整扫）：
  `build/ledger8-head` 110.2 MiB（线8 旧台账构建）+
  anti_aliasing/taa 两处 `.staging` 137.0 MiB +
  `build/rattle-std.tmp-16919` 0，合计 freed 247.2 MiB；
  `build/` 617M → 366M（其间其他线自删 probe 目录
  一处，差额不全归本节）。use 仍 58%（247 MiB 对
  150G 盘不改变百分比整数位，如实登记）。
- worktree 残留登记（未代删）：humanoc 主树约 1.2G、
  humanoc-playcanvas 约 901M、pc-aa 411M、pc-taa
  343M、wt-env*/wt-line* 等十余棵 62–205M，多为
  其他线在用/待协调者回收；本节只 `git worktree
  prune` 清掉 3 条目录已消失的 prunable 元数据
  （bloom_wt、humanoc-gpu-eval、wt）。
- 残余：tier2 的 examples_rattle/examples 与 tier3
  GLB 本节未清（未达阈值且其他线在用），阈值触发时
  按上表清；worktree 回收归协调者/各线自清。

## 2027-01-01 线7 复核（磁盘守卫 + truth_guard）

- OCaml 工具链又消失（`ocaml: command not found`），经
  `~/workspace/occx-toolchain/restore-toolchain.sh` 离线缓存
  恢复 4.14.1 + dune 3.14 后复核。
- 盘点：use=59%、free=61.8GiB，verdict=ok，未达阈值不整扫。
  tier1 22 路径 0.2MiB、tier2 14 路径 378.5MiB
  （examples_rattle 347.5）、tier3 111 文件 333.3MiB
  （复核期间他线新增 depth_of_field 资产后 114/348.7）。
  `~/workspace/refs` 1.4G 在仓外、守卫不覆盖，只登记；
  18 棵 worktree 他线在用，不代删。
- 真缺口（复核抓到）：`preview/png/.staging/` 下 2 个 GLB
  （2.3MiB）+ `preview/png/mount.pipe`（01:36 UTC 陈旧
  中间物）两守卫都不管——disk_guard tier1 只认
  `preview/glb_work`，gpu_truth_guard 只认 PPM 类与带
  GPU 标记 PNG；与 AGENTS「GLB/pipe/.staging 不进
  preview、中间物提交前清理」脱节。
- 补齐：disk_guard tier1 扩 `preview/**/.staging` 与 stray
  网格/媒体/pipe 文件（tracked fail-closed 不变）；
  gpu_truth_guard 新增 preview 中间物违规类。自测：
  disk_guard 16 项 ok（+2 preview 中间物探针）、
  truth_guard 6/6（+1 staging 中间物探针）。
- 清理：`--clean --force --only preview/png/.staging
  --only preview/png/mount.pipe` freed 2.3MiB（verdict ok
  故 --only 限定、不整扫）；清后 truth_guard 真仓
  preview_png=305、violations=0。bob traced 唯一验收，
  fast/fastpl 不进 preview/台账口径不变。
