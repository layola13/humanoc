# 效果渲染 CI（GitHub Action）

用户 2026-12-30 定：效果渲染放 GitHub Action，本地只做等价
校验。本文是 `.github/workflows/render-examples.yml` 的形态
与口径登记；规则层以 AGENTS.md「效果渲染走 GitHub Action」
为准。

## 分工口径

| 面 | 本地 | GitHub Action |
|---|---|---|
| hb_cli / bob / main.rt 编译（Rattle `--unproved`） | 等价校验 | 每片编译（或精确缓存命中） |
| Extract 等价 diff | 等价校验 | 渲染链内同样执行 |
| 854×480/150 帧/30fps 视频 + verify | 不做批量；单例冒烟不算验收 | 验收面，逐例登记 ok/fail |
| 854×480 预览静帧 | 不产出 | artifact 产出，下载回仓更新画廊 |

汇报口径：本地等价已验 ≠ 渲染 verify 已过。Action 未跑完 /
未过时如实写 run 状态，不拿本地冒烟图或旧图冒充。

## workflow 形态

- 触发：push `main`（`paths-ignore` docs/preview/*.md，
  纯文档与预览图回仓不重渲，混合推送仍跑）；
  `workflow_dispatch` 可填
  `only_examples`（逗号分隔例名，空 = 全部
  `examples/*/main.rt`，冒烟时填单例如 `cornell`）。
- 并发：`cancel-in-progress: false`。原「新 push 取消旧
  run」在 8 线每分钟推送下饿死渲染：run 1-3、5-10 全被
  取消、无一跑完（setup-ocaml 单步约 4 分钟）。现口径：
  正在跑的跑完，最多一个新 run pending，更新的 push
  替换 pending、不堆队列。汇总 job 在 render 被取消时
  不再误报红（报告注明 superseded）。
- 矩阵：16 分片并行，例名排序后按下标取模分片，
  `fail-fast: false`；单 job 超时 330 分钟，单例视频
  渲染超时 1800 秒、预览静帧 600 秒，超时按失败登记。
- 环境：ubuntu-24.04，OCaml 4.14.1（apt ocaml-nox，
  noble 包版本正是 4.14.1-1ubuntu1，装后断言版本；
  ocaml/setup-ocaml@v3 在本仓未把 ocaml 放上 PATH，
  run 17 诊断注解实证，已弃用）；bob 以 submodule
  只读 checkout（不改指针）。
- Rattle：预编译 Abreto/rattle-prebuilt release
  `build-3237c1496` 的 `.tar.gz` 资产（经 GitHub API 按
  tag 解析资产 URL，不硬编码资产名），解出编译器二进制
  必须匹配 SHA-256
  `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`
  （仓内 BUILD-INFO 记录值），否则 job 失败；标准库源码
  clone anthropics/rattle 并校验 HEAD =
  `3237c1496bb7566637d2bacf51c67d8c984d4e56`。
  `RATTLE` / `RATTLE_SRC` 环境变量指向上述两处，与
  `tools/build.ml`、`examples_rattle/build_example.ml`
  的既有约定一致。编译一律 `--unproved`（驱动内写死），
  禁证明验证。workflow 内无 Python：shell + OCaml。
- 编译：`ocaml tools/build.ml all` 出 `build/hb_cli` +
  `build/bob`（串行单次调用，低并发口径不变）。
- 逐例：`ocaml examples_rattle/build_example.ml <name>
  --render --size 854x480 --frames 150 --fps 30 --bob …
  --hb-cli … --out artifact/video/<name>`（编译 main.rt →
  Extract 等价 → gen.ml 再生 GLB → bob eval gif → verify），
  成功后再 `ocaml tools/humanoc.ml render --project
  build/examples_rattle/<name>/<name>.humanoc --out
  artifact/preview --fast --size 854x480 --frames 1
  --render <name>.png` 出同 Extract 工程的预览静帧。
  gif 与 png 都在、且两段退出码为 0 才记 ok；任一段失败
  登记 `fail` + 退出码 + 秒数进 results TSV，日志留
  `artifact/logs/<name>.log`，整批不中断。
- 汇总 job（`if: always()`）：合并各片 artifact，生成
  `summary.md`（commit、run 链接、total/ok/fail、失败
  清单、全例表）写入 step summary；有失败或零例时
  run 变红（报告先上传，不被红吞掉）。

## artifact 与保留期

| artifact | 内容 | 保留 |
|---|---|---|
| `render-shard-<n>-attempt-<a>` | `preview/<example>.png`、`video/<example>.gif`、`logs/<example>.log`、`results-shard-<n>.tsv` | 14 天 |
| `render-summary-attempt-<a>` | `summary.md`、`results.tsv`、全部 `logs/` | 30 天 |

GLB / gif / mp4 不进仓（AGENTS.md 生成物口径不变），
artifact 是视频唯一交付面；预览 png 经 artifact 下载
回仓是唯一例外路径，画廊行须注 Action run 来源。

## 缓存（ccache 等价物）

- Rattle 工具链（预编译二进制 + 标准库源码）：
  actions/cache，key 含版本与二进制 SHA-256。
- hb_cli/bob 二进制：actions/cache，key 为
  `crates/**/*.rt` + `tools/build.ml` + bob 三棵源码树
  的 hashFiles 精确 key，**无 restore-keys 回退**——
  源码一变必重编，旧二进制永不渲染新源码。16 片同
  key 并发写缓存由 Actions 自身仲裁，先到者胜。
- OCaml 4.14.1 每片 apt 安装（无缓存，包小）。

## 已知口径与未验项

- 注册 `--spp` / `--no-fast` 的例（如 depth_of_field
  类全路径追踪口径）仓内无注册表文件，workflow 统一
  `--fast`；这类例 verify fail-close 时按失败登记，
  不静默降级、不冒充通过。注册表落地后在 workflow
  逐例口径表里补。
- 视频为 gif（bob 原生 `--render *.gif`）；mp4 需额外
  转码工具，未引入，登记为未做。
- 首跑台账（2026-12-30，公开 API 核查，gh 未登录）：
  run 4（2ae23ff）16 片全在 pin verify 失败——stdlib
  clone 的是移动 HEAD 而非 pinned commit，cd8ff56 已加
  fetch+checkout pinned commit，本地等价模拟该序列
  通过（HEAD 精确、rattle/library 齐全）；fetch/解包/
  资产解析在 run 4 已成功（约 3 秒），setup-ocaml 约
  3 分 50 秒/片。run 1-3、5-10 全因并发取消饿死，
  已改 cancel-in-progress: false + paths-ignore +
  汇总取消不误红 + 工具链缓存 key 升 v2。run 11
  （1f1ce2a，含 cd8ff56）未被后续 push 取消（新并发
  口径生效）、run 12 pending；但 run 11 分片 pin verify
  仍失败（fetch 步成功、缓存未命中），日志需 admin
  权限不可读。本地等价核查：release 资产内 rattle
  二进制 SHA-256 与 pin 精确一致，stdlib fetch 序列
  本地模拟 HEAD 精确。已改 fetch 为 --no-checkout +
  直接 checkout pinned SHA 并当场断言，verify 全部
  不匹配项以 ::error 注解上报（公开 annotations API
  可见）。run 16/17 诊断注解定位真根因：rattle
  SHA-256 与 stdlib HEAD 均与 pin 精确一致，失败是
  `ocaml: command not found`（exit 127）——
  setup-ocaml 未把 ocaml 放上 PATH。已改 apt 装
  ocaml-nox（4.14.1）+ 版本断言。run 21（c4add65）
  首次过 pin verify + hb_cli/bob 编译、进入逐例渲染；
  新暴露：runner shell 为 bash -e，首个失败例直接杀
  整片（shard 3，rc=$? 登记来不及），已给 render/
  summary 步加 set +e + 片末 ok/fail 计数注解。
  run 21（c4add65）完成：11 成功 / 6 失败（失败片
  死于首个失败例），约 27 分钟，15 个 shard artifact
  已产（5-53MB/片）。run 24（405cedb，含 set +e）
  首个全量跑完：16/16 分片 success，280 ok / 8 fail
  / 288 例，summary 按口径变红，17 个 artifact
  （16 shard + summary）共约 687MB。8 个失败例：
  motion_blur、depth_of_field（已知 --spp/--no-fast
  注册表未落地）、clothing、human、human_full、
  human_rig、human_skin、human_white（日志在
  artifact/logs/，归各线修，CI 侧已如实登记不中断）。
- 残余：失败例根因在各线（日志需 artifact 下载/
  admin 权限，公开 API 只能看注解）；fetch/verify
  诊断注解保留（公开 API 唯一日志通道）；单片最长
  约 25 分钟，330 分钟上限充足；artifact 约
  687MB/run、保留 14 天，注意配额。deploy key 无
  Actions 日志读权限，run 状态走公开 API。

## 校准例本地等价台账（2026-12-30，bob 1.4 后）

灯光 / bloom / fog 校准（docs/LIGHT_CALIBRATION.md、
docs/BLOOM_CALIBRATION.md、docs/FOG_CALIBRATION.md）与
lightmap（docs/tracks/line-lightmap.md）涉及的 11 例，
本地编译 + Extract 等价全过（渲染 verify 交 Action，
本地等价不等于 verify 已过）：

| 例 | 等价语义行 |
|---|---|
| bloom_3d | 158 |
| lighting | 21 |
| spotlight | 96 |
| rect_light | 11 |
| 3d_scene | 10 |
| fog | 64 |
| atmospheric_fog | 27 |
| fog_volumes | 22 |
| volumetric_fog | 33 |
| scrolling_fog | 15 |
| lightmaps | 32 |

同轮 main.rt 迁移收尾：3d_viewport_to_world（10 行）、
part_transforms（18 行）等价过，examples 下仅
gltf_gltf_extension_mesh_2d 为 EXCLUDED 登记、无 main.rt。
