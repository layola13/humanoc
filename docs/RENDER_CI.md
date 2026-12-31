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
  渲染超时缺省 1800 秒（注册表例外：scrolling_fog
  2700 秒、pan_orbit_camera_ortho 3600 秒，见下表与
  文末线6节）、预览静帧 600 秒，超时按失败登记。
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
- mpfb2 CC0 数据：sparse（`--no-cone '/src/mpfb/data/'`，
  只落 CC0 数据树、工作区零 `.py`、GPL 代码不进渲染路径）
  + shallow fetch pinned commit
  `74b8ef2fde85032d874160f626a8ea36b0980753`
  （本地参考 clone `~/workspace/refs/mpfb2` 的 HEAD，
  人体例校准所据版本）到 `.ci/mpfb2`，每 run 校验
  HEAD 精确 + 哨兵文件（`3dobjs/base.obj`、
  `rigs/standard/rig.default.json`），缓存命中也验。
  逐例循环内仅对 clothing / human / human_full /
  human_rig / human_skin / human_white 六例 export
  `MPFB_DATA=<workspace>/.ci/mpfb2/src/mpfb/data`
  （其 gen.ml 读此 env，缺省回退
  `~/workspace/refs/mpfb2/src/mpfb/data`，runner 上不存在，
  即 run 24 六例全 fail 的根因），其余例 unset，
  不让其他例静默吃到数据。
- 逐例：`ocaml examples_rattle/build_example.ml <name>
  --render --size 854x480 --frames 150 --fps 30 [注册口径]
  --bob … --hb-cli … --out artifact/video/<name>`
  （编译 main.rt → Extract 等价 → gen.ml 再生 GLB →
  bob eval gif → verify），成功后再
  `ocaml tools/humanoc.ml render --project
  build/examples_rattle/<name>/<name>.humanoc --out
  artifact/preview [注册口径] --size 854x480 --frames 1
  --render <name>.png` 出同 Extract 工程的预览静帧。
  gif 与 png 都在、且两段退出码为 0 才记 ok；任一段失败
  登记 `fail` + 退出码 + 秒数进 results TSV，日志留
  `artifact/logs/<name>.log`，整批不中断。
- 逐例渲染口径注册表（workflow 循环内 `case`，日志首行
  记录实际 args）：

  | 例 | 视频 | 预览静帧 | 依据 |
  |---|---|---|---|
  | motion_blur | traced `--no-fast --spp 2` | traced `--spp 2` | `--fast` 无运动模糊面，verify fail-close |
  | depth_of_field | traced `--no-fast --spp 2` | traced `--spp 2` | `--fast` 不画镜头模糊（build_example.ml 注册注释） |
  | volumetric_fog | traced `--no-fast --spp 2` | traced `--spp 2` | fog 光束只在 path tracer 存在（docs/FOG_CALIBRATION.md：traced 束/背景 4.5×，`--fast` 0.42× 无束）；预览同 traced |
  | ssao / ssr | traced `--no-fast --spp 2` | traced `--spp 2` | `--fast` 无遮蔽/反射面（不 fail-close 但图无主体，preview traced 登记同表） |
  | fog / fog_volumes | traced `--no-fast --spp 2` | traced `--spp 2` | `--fast` 无 fog inscatter/SSS（fog 类重做 2026-12-30，docs/FOG_CALIBRATION.md 重做节；preview traced 登记同表） |
  | spherical_area_lights | traced `--no-fast --spp 2` | traced `--spp 2` | `--fast` 只有针尖高光、无镜面盘（半径递增看不见） |
  | scrolling_fog | `--fast` + 视频超时 2700 秒（超时治理，见文末线6节） | traced `--spp 2` | `--fast` 只有雾消光、无 inscatter；traced spp2 本地实测约 72–104 秒/帧（spp1 36 秒/帧），150 帧远超单例超时（run 241/274 rc=124），视频改 `--fast`（治理时本地约 5.4 秒/帧、5 张 alpha 密度切片落地后线6复测 trace 6–11 秒/帧，切片为主成本；画质残余登记：柱体过曝、halo 盘可见），预览静帧保持 traced spp2（相似度帧，600 秒超时内） |
  | pan_orbit_camera_ortho | `--fast` + 视频超时 3600 秒（超时治理，见文末线6节） | `--fast` | 27 台真 PlaneEngine × 46 图元 = 1243 parts / 7,491,918 tris；本地 2 帧 `--fast` trace 43.3 秒（21.6 秒/帧，共享 CPU）、bvh 17.1 秒、load/verify 约 94 秒/次；run 256 同口径 ok、run 274 rc=124 属临界超时；`--spp 4` 与减至 1 盏 area 灯实测无 trace 收益（drawn 模式），traced 只会更慢；场景与 `--fast` 预览不变，不切真资产阵列，part 合并/抽稀登记残余 |
| skybox | traced `--no-fast --spp 2` | traced `--spp 2` | `--fast` denoise 在真 Ryfjallet 纹理背景板留暗对角三角（线6 2026-12-31 实测，traced 干净） |
  | pan_orbit_camera_cad / pan_orbit_camera_custom_input_plugin / pan_orbit_camera_minimal | traced `--no-fast --spp 8` | traced `--spp 8` | `--fast` denoise 在 PlaneEngine 叶片留白方块（线7 批3 实测）；minimal `--fast` 金属发动机近黑、env stand-in 需 traced 反弹（线3 2026-12-31 实测注册四处同步） |
  | reflection_probes | traced `--no-fast --spp 4` | traced `--spp 4` | `--fast` 铬球 pale、无真立方反射（线3 2026-12-31 实测注册） |
| light_textures | traced `--no-fast --spp 2` | traced `--spp 2` | `--fast` alpha 纹理 gobo 阴影不生效、光束无图案；traced 真投 torch 图案（线4 2026-12-31 实测注册） |
| rotate_environment_map | traced `--no-fast --spp 2` | traced `--spp 2` | `--fast` 金球无真 pisa 面板反射（线6 2026-12-31 实测注册，真 ktx2 解码贴面） |
  | 其余全部 | `--fast`（缺省） | `--fast` | 既有口径不变 |

  形态注：`build_example.ml` 的 `--spp` 本身即关 fast，
  workflow 显式带 `--no-fast` 使日志自明；
  `humanoc.ml render` 缺省 traced 且拒绝 `--fast`+`--spp`
  组合，故 traced 预览只带 `--spp 2`、去掉 `--fast`。
  volumetric_fog 画廊回仓静帧曾用 traced 640×800 spp16
  （FOG_CALIBRATION.md），CI 预览为统一规格
  854×480 spp2 traced，噪声口径不同，回仓时按 AGENTS.md
  注明来源 run 与口径，不冒充 spp16 图。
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
- 预编译 std（`build/rattle-std/`，每 crate
  `.rti/.rtc/.rtg/.rts` 四件同目录，`tools/rattle_std.ml`
  一次性预编译、build 传 `.rti` 复用，用户 2026-12-31）：
  随工具链 cache 一并存取（key 升 v3，旧 v2 条目无
  此目录且 cache 不更新已有 key）；每片先跑
  `ocaml tools/build.ml std` 验内容指纹 stamp，不符
  才重预编译，之后 hb_cli/bob/示例构建只调用 `.rti`。
- hb_cli/bob 二进制：actions/cache，key 为
  `crates/**/*.rt` + `tools/build.ml` + bob 三棵源码树
  的 hashFiles 精确 key，**无 restore-keys 回退**——
  源码一变必重编，旧二进制永不渲染新源码。16 片同
  key 并发写缓存由 Actions 自身仲裁，先到者胜。
- mpfb2 CC0 数据（`.ci/mpfb2`，约 95MB 含 .git）：
  actions/cache，key 含 pinned commit；命中后仍跑
  HEAD + 哨兵校验，坏缓存大声失败、不静默降级。
- OCaml 4.14.1 每片 apt 安装（无缓存，包小）。

## 已知口径与未验项

- 逐例渲染口径注册表已落地 workflow 循环内 `case`
  （见上表）：motion_blur / depth_of_field /
  volumetric_fog traced `--spp 2`（视频 + 预览），
  其余 `--fast`。新例若注册 traced 口径，须同步改
  workflow `case` 与上表，缺一即口径漂移。
  traced 三例 150 帧 854×480 spp2 的实际耗时未验，
  单例 1800 秒超时未放宽，超时仍按失败登记。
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
  8 fail 修复登记（2026-12-30，线8，未跑 Action 验证）：
  人体六例 = runner 无 mpfb2 CC0 数据、gen.ml 回退路径
  不存在 → workflow 新增 pinned sparse fetch +
  逐例 `MPFB_DATA`（见上）；motion_blur /
  depth_of_field = 统一 `--fast` 与注册 traced 口径
  冲突 → 注册表落地 traced `--spp 2`，volumetric_fog
  同表（run 24 未 fail，但 `--fast` 无光束、画面与
  FOG_CALIBRATION.md 注册口径不符，一并修正）。
  本地等价已验：YAML 解析、render/fetch/verify 步
  `bash -n`、注册表 case 模拟、mpfb2 fetch 序列对
  GitHub 实跑（HEAD 精确、哨兵齐、零 `.py`）。
  8 例是否转 ok 待下个 Action run，不预先计数。
- 残余：失败例根因在各线（日志需 artifact 下载/
  admin 权限，公开 API 只能看注解）；fetch/verify
  诊断注解保留（公开 API 唯一日志通道）；单片最长
  约 25 分钟，330 分钟上限充足；artifact 约
  687MB/run、保留 14 天，注意配额。deploy key 无
  Actions 日志读权限，run 状态走公开 API。

## run 25 / 33 台账（2026-12-30，线1跟进）

- run 25（176440f，8 例修复 f287d9a/6b64ea1 之前 head）：
  15/16 分片 success，注解逐例 fail 仍是同一 8 例
  （motion_blur / depth_of_field / clothing / human /
  human_full / human_rig / human_skin / human_white，
  rc=1），与修复前口径一致，不作修复证据。注解通道
  （check-runs annotations）可读逐例 fail + 分片
  ok/fail 计数，无需 artifact 即可定 8 例状态。
- run 25 shard 2 卡死：apt 装 OCaml 步自 10:48:49 UTC
  起 24+ 分钟无进展（其余 15 片已完），该步无超时、
  job 超时 330 分钟，`cancel-in-progress: false` 下
  一片卡死堵住整个并发队列（run 26-32 pending 逐个
  被替换取消）。已修：apt 步 `timeout-minutes: 10` +
  `Acquire::Retries=3` / http(s) Timeout=30，卡死片
  快速失败登记红、不再堵队列（随 8084a7b 入仓，
  YAML 本地解析过）。run 25 本身仍按旧 workflow
  跑，shard 2 何时自愈/超时以 API 为准。
- 含 8 例修复的验证 run = run 33（8084a7b，含
  f287d9a MPFB_DATA 供给 + traced 注册表 + apt 超时
  + human_anim 入 MPFB 清单），pending 排在 run 25
  后；8 例转 ok 与否以 run 33 注解为准，未跑完
  不预先计数。本地等价核查：六人体例 gen.ml 均读
  `$MPFB_DATA`（human/human_rig 带哨兵校验），
  workflow case 清单与 traced case 清单齐。

## run 38 台账（2026-12-30，线1跟进，8 例转 ok 判定）

- 并发组改名 `render-examples-v2-`（36fcc6f）逃逸 run 25
  僵尸 shard 后，run 38（36fcc6f）立即启动，16/16 分片
  success、summary 红（有失败例）：**288 ok / 2 fail /
  290 例**（注解逐片计数求和）。run 24 的 8 失败例中
  **7 例转 ok**：depth_of_field、clothing、human、
  human_full、human_rig、human_skin、human_white
  （MPFB_DATA 供给 + traced 注册表生效）；motion_blur
  仍 rc=1；另新增 human_expression rc=1（新例，非
  run 24 八例，归其线）。run 37 仍 pending 在旧并发组
  排 run 25 后，僵尸 shard 自愈/330 分钟超时后会
  重复渲染一遍，无害。
- motion_blur 根因（本地同口径复现）：`part is not
  watertight: car12_wheel0`，hb_cli verify-check
  fail-close。轮毂 cylinder（hb_geometry capped_tube）
  接缝顶点 theta=TAU 生成，f32 sin(TAU)≈-8.7e-8≠0，
  basis 变换+平移后在场景量级舍入成 1-ulp 裂缝
  （GLB 唯一顶点 35 vs 正常轮 34），bob 水密判定
  失败；其余 79 个轮角度下恰好舍入重合。修复：
  `ring_point` 把 theta>=TAU 回绕到 0，接缝顶点与
  theta=0 位级一致（sphere/capsule/cone/cylinder/
  frustum 共用此函数一并受益），hb_geometry selftest
  加接缝位级相等探针。本地等价已验：hb_cli selftest
  全绿（hb_geometry 53）；motion_blur 同 CI 口径
  traced --spp 2、854x480/150 帧/30fps 视频 +
  预览静帧均 verify ok（441 parts, 2 lights）。
  Action 转 ok 已由 run 39 确认（见下）。
- run 39（549d950，含接缝修复）：shard 0 ok=19
  fail=0，**motion_blur 转 ok**；clothing / human /
  human_full / human_rig / human_skin / human_white
  所在分片（3/12/15/0/1/2）同 run 亦 fail=0，
  depth_of_field 已在 run 38 转 ok。**run 24 八例
  至此全部 Action verify ok**。run 39 其余分片
  15/16 fail=0，shard 14（depth_of_field +
  human_expression）收尾时 API 限额撞 403，未取到
  该片最终计数与 summary 结论，不预先计数；
  human_expression 在 run 38 为 rc=1，归其线。
- 公开 API 限额：未认证 60 次/小时，轮询+注解易撞
  403 rate limit；跟进 run 时省着用（注解只查目标
  分片、轮询间隔拉长）。
- human_expression rc=1 根因与修复（线5，2026-12-30）：
  workflow 硬编码 MPFB_DATA 供给名单（7 例）漏了后加的
  human_expression，其 gen.ml 未得 $MPFB_DATA 回退到
  runner 不存在的 ~/workspace/refs/mpfb2 路径，
  solve-human 读 base.obj NotFound rc=1（本地同口径
  复现：无 MPFB_DATA + HOME 无 refs）。修复：供给名单
  改为按 gen.ml 是否读 MPFB_DATA 动态派生（单一数据源，
  新人体例自动供给、其余 unset；本地扫 290 例恰 8 例
  得供给），human_expression gen.ml 加 base.obj 哨兵
  （缺数据大声报 $MPFB_DATA，不再 hb_cli 文件未找到）。
  本地已验：gen FIT a/b 过、Extract 等价 ok（37 语义
  行）、host selftest 36 探针、单帧 verify ok（27
  parts 全 watertight）；负向探针无数据/坏 MPFB_DATA/
  空串均 rc=1 哨兵报错。Action 150 帧 verify 待含
  本修复的 run 确认，不冒充已过。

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

## run 39–59 跟进台账（2026-12-30 线8，网页核查）

- 公开 API 未认证限额 403（rate limit），本轮改走
  github.com Actions 网页核查（2026-12-30 12:57 UTC
  抓取），不轮询 API。
- 最新 run 59（78dbe5c）状态 Waiting，页面注明等
  run 39 完成；run 39（549d950）仍在跑、占并发组，
  其注解可见失败例仅 human_expression rc=1
  （与 run 38 同例；根因与修复见上节线5登记，
  修复 3c25e28 已推 main，待含修复的 run 确认
  转 ok，不预先计数）。
- run 40–58 多为 pending 被更新 push 替换取消
  （抽查 run 41/56/58 注解均为 higher priority
  waiting request 取消、artifacts 无），不是渲染
  失败，不登记为失败例；其 commit 的渲染验证
  顺延到后续真正跑完的 run，不冒充已验。
- 最近完整跑完的全量 run 仍是 run 38
  （288 ok / 2 fail / 290 例，失败 motion_blur +
  human_expression；motion_blur 已在 run 39
  shard 0 转 ok，见上）。run 39 全部 shard 计数
  与 summary 结论待其跑完后补登，本轮不预先计数。
- 本地例数 291 目录 / 290 main.rt；workflow 按
  main.rt 遍历，下个全量 run 分母 290 例，与
  run 38 同口径（human_expression 当时已在
  workflow 例内、只是画廊清单未收录，本轮已补，
  见 preview/README.md）。

## run 87/88 台账（2026-12-30 线8，公开 API 核查）

- 来源：未认证公开 API（actions runs/jobs +
  check-runs annotations，2026-12-30 15:47–16:04 UTC
  抓取）；gh 未登录、deploy key 无 Action 日志/artifact
  读权限，逐例日志不可读，失败根因靠注解 + 本地同口径
  复现，不编造日志内容。未认证限额间歇 403（出口 IP
  轮换），缺片注解重试补齐。
- run 87（8ca66e1，14:05–14:41 UTC）completed/failure：
  270 ok / 1 fail / 19 未跑（分母 290）。shard 1 整片
  未跑：apt 装 OCaml 步 failure（14:19:59–14:30:11，
  撞 10 分钟步超时，infra 抖动；run 88 shard 1 正常
  ok=19）。唯一真失败 shader_advanced_mesh_shader_intro
  rc=1（shard 9，17 ok / 1 fail）。
- run 88（135d85c，15:25–15:57 UTC）completed/failure：
  **289 ok / 1 fail / 290 例**，16/16 分片 success、
  summary 红，失败仍仅 shader_advanced_mesh_shader_intro
  rc=1。run 89–106/111–113 为 pending 被更新 push
  替换取消（非渲染失败）；16:04 UTC 时 run 110
  in_progress、run 114 pending，后续结果待验不预先计数。
- human_expression 转 ok：run 87 与 88 shard 14 均
  ok=18 fail=0（含 human_expression / depth_of_field /
  ssr），MPFB_DATA 派生供给修复（线5）经 Action 确认。
- traced 例无超时：motion_blur（shard 0）、
  volumetric_fog（2）、fog（7）、fog_volumes（8）、
  spherical_area_lights（10）、ssao（13）、
  depth_of_field + ssr（14）在 run 87/88 全部 ok，
  无 rc=124；shard 14 两 traced 例同片最慢
  （run 88 15:25:08–15:57:34，约 32 分钟），仍远低于
  单例 video timeout 1800s / job 330 分钟。
- shader_advanced_mesh_shader_intro 根因与修复（线8）：
  相似度重做把 9 立方合并成一行 part（components=9），
  verify-check fail-close `part pieces != 1: ms_0_0`
  （本地 frames=2 同口径复现 rc=1；Extract 等价与
  gen 本身 ok）。修法按仓内惯例一立方一 part
  （ms_x_y_z，730 parts，几何/颜色不变、画面不变），
  gen.ml 颜色改 %.10g 对齐 Extract 全精度；本地
  Extract 等价 ok（739 语义行）、frames=2 verify ok
  （730 parts）、854×480 预览静帧 verify ok。
  150 帧 Action 转 ok 待含修复的 run 确认，不预先计数。
- workflow 可诊断性：example failed 注解加日志尾
  3 行（注解公开 API 可读、日志/artifact 不可读，
  rc 单独无法定根因，runs 87/88 实证）。

## run 213/222/240 台账（2026-12-31 线8，公开 API 核查）

- 来源：未认证公开 API（actions runs/jobs +
  check-runs annotations，2026-12-31 04:16 UTC
  抓取）；gh 未登录。run 88 之后最近完整跑完的
  全量 run 为 run 213，其后多为 pending 被更新
  push 替换取消（214–221、223–239 抽查口径同
  前，非渲染失败）。
- run 213（d75c1e3，02:47–03:47 UTC）
  completed/failure：**262 ok / 10 fail /
  18 未跑 / 290 例**。shard 12 整片未跑：apt
  装 OCaml 步撞 10 分钟步超时（infra 抖动，
  同 run 87 shard 1 型）；其余 15 片 success、
  summary 红。10 失败例：two_passes /
  specular_tint / ssr / texture（part not
  watertight）、occlusion_culling（part pieces
  != 1）、mesh_ray_cast（gseg_59 volume<=0）、
  pan_orbit_camera_cad /
  pan_orbit_camera_custom_input_plugin /
  pan_orbit_camera_minimal /
  pan_orbit_camera_ortho（asset source file
  not found，注解尾截断；线8 本地同口径复现
  ortho 定根因：build_example 只暂存 example
  顶层文件，asset=textures/AppC7_baseColor.jpeg
  子目录资产漏暂存，四例同病，归恰90第6批修）。
  多数 watertight/pieces/volume 失败例在
  run 213 后已被各细节批修复，待新 run 确认，
  不预先计数。
- **shader_advanced_mesh_shader_intro 转 ok
  确认**：run 213 分片表（d75c1e3 的 290 例
  main.rt 字母序取模 16）该例在 shard 9，
  shard 9 注解 ok=16 fail=2（失败仅
  specular_tint / pan_orbit_camera_minimal），
  故其 150 帧 verify 在 run 213 已 ok，run 88
  的唯一失败已由含修复 run 确认关闭。
- 04:16 UTC 时 run 222（d4f9235）in_progress、
  run 240（503ebb9）pending；两者结果待验，
  不预先计数。本地单帧不冒充 Action verify。
- run 222（d4f9235，03:47–04:24 UTC）completed/
  failure：**281 ok / 11 fail / 292 例**，16/16
  分片 success、summary 红（04:16 台账时
  in_progress，04:24 完成，线8 补登）。11 失败：
  texture / specular_tint / ssr（watertight
  backdrop/quad）、mesh_ray_cast（gseg_59）、
  split_screen（q0_plane watertight）、
  occlusion_culling（pieces!=1）、meshlet
  （front0 partly doubled）、pan_orbit 四例
  （asset 子目录暂存，同 run 213 根因）。
  two_passes 已转 ok。上述多例在 d4f9235 后已
  被各细节批修复（含线8 第6批 pan_orbit 暂存
  修复、meshlet 重复面去重 3851→3768；meshlet
  去重后 front0 仍非水密 boundary125/
  non-manifold113，zipper 源固有，登记未假修），
  待含修复新 run 确认，不预先计数。04:31 UTC
  时 run 247 queued、246 pending、243–245
  pending 替换取消。
- run 222 的 11 fail 后续核查（线3，2026-12-31
  05:45 UTC，公开 API 无凭证）：最新完成 run 仍为
  run 241（9718fec，completed/failure，16 分片
  success、summary 红）；run 256（747e056）
  in_progress，run 257–262 被新 push 取消，run 263
  （51025be）pending。公开 API 只能见 run/job
  状态，logs 403、artifact 下载需凭证，逐例名单
  不冒充已查。本地同口径（example 2 帧 Extract
  等价 + bob verify，150 帧仍交 Action）复核 11
  例：ssr / mesh_ray_cast / pan_orbit_camera_cad /
  pan_orbit_camera_custom_input_plugin 已转 ok；
  meshlet 本批水密修复后 verify ok（36 parts，
  见 SIMILARITY meshlet 行）；texture
  （quad_normal 开放 quad 非水密）/ split_screen
  （q0_plane 非水密）/ occlusion_culling
  （small_cubes pieces!=1）本地仍 fail，登记未
  假修；specular_tint / pan_orbit_camera_minimal /
  pan_orbit_camera_ortho 本地因 workspace 磁盘
  配额（asset fetch/staging 写满）未能验完，
  Extract 等价 ok，不计转 ok。待含本批修复的
  新 run 完成确认，不预先计数。

## run 241 台账（2026-12-31 线7，公开 API 注解核查）

- 来源：未认证公开 API（actions runs/jobs +
  check-runs annotations，2026-12-31 05:47–05:48 UTC
  抓取）；artifact 下载需凭证、不可达，逐例状态靠
  注解通道（shard done 计数 + example failed 尾行），
  不编造日志。时点状态：run 256（747e056）
  in_progress（04:59 UTC 起）、run 264（be408dc）
  pending，257–263 为 pending 被更新 push 替换
  取消（非渲染失败）；in_progress/pending 不报完成。
- run 241（9718fec，04:16 创建、04:24–05:18 UTC
  执行）completed/failure，是 run 222 后最近完整
  跑完的全量 run：16/16 分片 success、summary 红，
  **282 ok / 10 fail / 0 未跑 / 292 例**（注解逐片
  计数求和，分母与该 head 的 main.rt 数 292 一致）。
- 与 run 222（281 ok / 11 fail / 292）对账：
  ssr / mesh_ray_cast 两例已转 ok（修复 38c4a5b /
  503ebb9 均在 9718fec 之前，Action 确认关闭）；
  新增失败 scrolling_fog rc=124（traced `--spp 2`
  注册口径下 150 帧视频撞单例 1800 秒超时，shard 1
  全 run 最慢 04:24–05:17；其后 590dc54 只有
  fog/bloom 参数微调、无超时修复，仍红待治，
  不预先计数）。
- run 241 其余 9 失败与 run 222 同例同因：
  texture（quad_normal 非水密）、specular_tint
  （backdrop 非水密）、split_screen（q0_plane
  非水密）、occlusion_culling（small_cubes
  pieces!=1）、meshlet（front0 partly doubled）、
  pan_orbit 四例（cad / custom_input_plugin /
  minimal / ortho，注解尾行只见 render 命令、
  根因同前 asset 子目录暂存）。
- 失败例后续修复状态（以 origin/main be408dc 为
  时点）：pan_orbit 暂存修复 cf6212e 在 9718fec
  之后、已含于在跑的 run 256（747e056），本地
  cad/custom verify ok（线3 登记，minimal/ortho
  本地未验完），Action 转 ok 待 run 256 完成；
  meshlet 去重 576f654 同含于 run 256，但水密
  修复 6be8a81 在 747e056 之后、只含于 pending
  的 run 264，run 256 的 meshlet 预计仍红，
  转 ok 待 run 264 或其后完整 run；texture /
  split_screen / occlusion_culling 线3 本地复核
  仍 fail、无修复提交，登记未假修；specular_tint
  无修复提交（仅 review no-change），仍红。
  本地等价/单帧不冒充 Action verify，上述转 ok
  一律待含修复的完整 run 注解确认。

## run 256 台账（2026-12-31 线1，公开 API 注解核查，未跑完）

- 来源：未认证公开 API（actions runs/jobs +
  check-runs annotations，2026-12-31 06:00 UTC
  抓取）；gh 未登录、artifact/日志不可读，逐例
  状态靠注解（shard done 计数 + example failed
  尾行）+ 该 head（747e056）292 例 main.rt
  字母序取模 16 的分片表对账，不编造日志。
  时点状态：run 256（747e056，04:59 创建、
  05:18 起跑）in_progress；run 257–270 为
  pending 被更新 push 替换取消（非渲染失败），
  run 271（c84996c）pending。in_progress/
  pending 不报完成，下述为已完分片的实测计数，
  不预先计数未完片。
- 已完 14/16 片（0、2–9、11–15）success：
  **250 ok / 5 fail / 255 例**。5 失败与
  run 241 同例同因：texture（quad_normal
  非水密，shard 5）、specular_tint（backdrop
  非水密，11）、split_screen（q0_plane
  非水密，13）、occlusion_culling（small_cubes
  pieces!=1，3）、meshlet（front0 非水密，
  12；水密修复 6be8a81 在 747e056 之后、
  未含于本 run，仍红符合预期，转 ok 待含
  修复的完整 run）。
- shard 1 整片未跑（19 例）：apt 装 OCaml 步
  撞 10 分钟步超时 failure（05:18:19–
  05:28:32 UTC，注解明示 timed out，infra
  抖动同 run 87/213 型），其余步 skipped、
  无 artifact。scrolling_fog 在此片：run 241
  的 rc=124（traced spp2 150 帧撞 1800 秒
  超时）本 run 未验、不计转 ok；two_passes /
  human_skin 等同片 19 例一并未跑。
- shard 10（18 例）06:00 UTC 仍 in_progress
  （渲染步 05:18:44 起），pan_orbit_camera_ortho
  在此片，结果待其跑完补登，不预先计数。
- **pan_orbit 转 ok 确认（3/4）**：cad
  （shard 7 fail=0）、custom_input_plugin
  （8 fail=0）、minimal（9 fail=0）150 帧
  verify 在 run 256 已 ok，asset 子目录暂存
  修复 cf6212e（含于 747e056）经 Action
  确认；ortho 待 shard 10。
- run 222 的 11 fail 对账（至 run 256 已完片）：
  转 ok 5 例 = ssr / mesh_ray_cast（run 241
  已确认，本 run shard 0/11 亦 ok）+
  pan_orbit cad / custom_input_plugin /
  minimal（本 run 确认）；仍 fail 5 例 =
  texture / specular_tint / split_screen /
  occlusion_culling / meshlet（同上）；
  待定 1 例 = pan_orbit_camera_ortho
  （shard 10 未完）。另 run 241 新增的
  scrolling_fog rc=124 因 shard 1 未跑仍
  未定。本地等价/单帧不冒充 Action verify。

## run 256 定版台账（2026-12-31 线4，公开 API 注解核查）

- 来源：未认证公开 API（actions runs/jobs +
  check-runs annotations，2026-12-31 06:15 UTC
  抓取）；gh 未登录、无凭证，日志/artifact 不可读，
  逐例状态靠注解（shard done 计数 + example failed
  尾行），不冒充日志定位。时点状态：run 274
  （83250d7）in_progress、run 276（c9ad981）
  pending，run 257–273、275 为 pending 被更新
  push 替换取消（非渲染失败）；in_progress/
  pending 不报完成、不预先计数。
- run 256（747e056，05:18–06:08 UTC）completed/
  failure，是最近完整跑完的全量 run：15/16 分片
  success、shard 1 apt 步 10 分钟超时 failure、
  summary 红，**268 ok / 5 fail / 19 未跑 /
  292 例**（上节 14 片 250 ok / 5 fail + shard 10
  注解 ok=18 fail=0 求和）。
- **pan_orbit 四例全部转 ok**：shard 10
  （05:18–06:08 UTC，全 run 最慢片）ok=18
  fail=0，pan_orbit_camera_ortho 150 帧 verify
  ok；cad / custom_input_plugin / minimal 上节
  已确认。asset 子目录暂存修复 cf6212e 经
  Action 全确认。
- 仍 fail 5 例（同 run 241 同因）：texture
  （quad_normal 开放 quad 非水密）、specular_tint
  （backdrop 非水密）、split_screen（q0_plane
  非水密）、occlusion_culling（small_cubes
  pieces!=1）、meshlet（front0 非水密；水密修复
  6be8a81 不在 747e056 内、含于在跑的 run 274，
  转 ok 待 run 274 或其后完整 run 注解确认）。
- scrolling_fog 仍未定：shard 1 整片未跑
  （apt 超时 infra 抖动，19 例未跑），run 241
  的 rc=124（traced `--spp 2` 150 帧撞单例
  1800 秒超时）本 run 未验、不计转 ok，
  超时治理待治（traced 注册口径，见下）。
- run 222 的 11 fail 对账至 run 256：转 ok
  6 例 = ssr / mesh_ray_cast（run 241 确认）+
  pan_orbit 四例（run 256 确认）；仍 fail 5 例
  同上；本地等价/单帧不冒充 Action verify，
  meshlet/scrolling_fog 待含修复/治理的完整
  run 确认。

## run 256 失败例修复登记（2026-12-31 线4，本地等价/2 帧）

- texture（b10581f）：开放 UV quad 改薄水密 slab
  （正面角点/UV 不变、沿 -n 挤出 0.01、背面/侧面
  UV 塌到 logo 透明角、无镜像鬼影）；本地 Extract
  等价 ok、bob 854×480 2 帧 verify ok（3 parts
  全水密）+ 单帧预览重渲。150 帧待含修复 run
  确认，不预先计数。
- specular_tint（5f86de3）：pisa backdrop 开放
  quad 同法 slab 化（挤出 0.05）；本地等价 ok、
  2 帧 verify ok（7 parts 全水密）+ 单帧预览。
  150 帧待确认。
- split_screen（e0faa9c）：平面色组多边形改一
  多边形一水密棱柱 part（981 parts，正面不变、
  背面沿相机射线 depth+2、轮廓不变）；本地等价
  ok（990 语义行）、2 帧 verify ok（981 parts
  全水密）+ 单帧预览四象限完整。150 帧待确认。
- meshlet：水密修复 6be8a81（线3）含于 run 274
  （in_progress），转 ok 待其注解确认。
- scrolling_fog 超时治理（本节）：traced spp2
  本地实测约 72 秒/帧（spp1 单帧 trace 35.8 秒），
  150 帧远超单例 1800 秒（run 241 rc=124）；
  workflow 注册表拆分：视频 `--fast`（本地 2 帧
  trace 10.9 秒、约 5.4 秒/帧，150 帧约 810 秒
  本地口径；画质残余登记：雾只有消光无
  inscatter、柱体过曝、halo 盘可见），预览静帧
  保持 traced `--spp 2`（相似度帧不变，600 秒
  超时内）。注册表三处同步：workflow case、
  本表、scrolling_fog.humanoc/main.rt 头注；
  tools/preview/traced_examples.txt 为预览注册表
  不变。本地 `--fast` 2 帧 verify ok（11 parts）；
  Action 150 帧转 ok 待含治理 run 确认。
- occlusion_culling 仍 fail、未假修：small_cubes
  合并 part pieces=10242（components 为拓扑计数，
  立方放大重叠探针仍 10242）；一立方一 part
  （10242 parts）本地 gen 写到 4729 个 GLB 即撞
  workspace 磁盘配额、无法本地验完，未提交未验
  形态；ico(4)=2562 一立方一 part 有密度/相似度
  代价；declared-components 精确计数通道
  （project 声明 + verify pieces==声明数、水密
  仍 fail-close）需跨 crate 改 verify 语义，
  登记待协调者定。run 256 后此例预计仍红。

## occlusion_culling declared-components 治理（2026-12-31 线6）

- 定版：declared-components 精确计数通道，不分片、不降
  密度、不开 blanket multi-piece 后门。project 新键
  `components=<part>:<n>`（n>=2，一 part 一行，未知/
  重复/preset=gltf 冲突大声失败，形状与应用在
  hb_plugins_bob declared_components.rt）；MountPart
  `allow_multi_piece` bool 删除、改
  `declared_components: Option<u64>`，snapshot validate
  同规则（>=2、非 gltf）；pipeline Verify 与 bob_json
  `verify_report_declared` 均要求 bob pieces == n
  精确相等，未声明 part 仍 pieces==1，水密/volume/
  faces/bbox/warnings/部件记账全部照旧 fail-close。
- 通道全程接线：Extract 宿主 MeshPart.declared_components
  + `spawn_declared_components`（未知/重复/n<2 大声
  失败）→ Extract 在 part= 行后发 components= 行 →
  build-pipe manifest `#hb-part <name> <file>
  components=<n>` → OCaml 驱动 parse_manifest 校验
  n>=2 并回传 → verify-check 解析（gltf+components
  同现/坏数/n<2 拒）→ verify_report_declared 判定。
- occlusion_culling：small_cubes 单合并 GLB 声明
  components=small_cubes:10242（真 ico(5)，不再
  10242 个一立方 part 文件撞磁盘配额）。本地实测：
  Extract 等价 ok（16 语义行）、bob 854x480 2 帧
  verify ok（2 parts/2 lights；small_cubes faces
  122904、watertight、components=10242、volume
  10.24）、preview 单帧重渲 verify ok 且与仓内图
  字节一致（几何未变，相似度维持 90 恰线±5）。
  负向探针：声明 10241/1/abc、gltf+components、
  无声明 pieces=10242 均 verify 拒；hb_cli selftest
  ok、宿主 selftest 37 probes ok；回归 cornell
  （无声明）与 anisotropy（preset=gltf）2 帧
  equivalence+verify ok。
- 残余：GPU occlusion culling/depth prepass/readback/
  旋转/开关 UI 仍 blocked（bob 无此面，未冒充）；
  150 帧 Action 转 ok 待含本治理的完整 run 注解
  确认，不预先计数。

## run 274 台账（2026-12-31 线3，公开 API + 网页注解核查）

- 来源：未认证公开 API（actions runs/jobs，
  2026-12-31 07:12–07:15 UTC 抓取，限额间歇
  403、重试补齐）+ github.com run 页注解
  （example failed 尾行）；gh 未登录、日志/
  artifact 不可读，不编造日志。时点状态：
  run 299（3d47aaa）in_progress、run 304
  （c994676）pending，run 275–298、300–303
  为 pending 被更新 push 替换取消（非渲染
  失败）；in_progress/pending 不报完成、
  不预先计数。
- run 274（83250d7，06:09 起、58m02s）是
  run 256 后最近完整跑完的全量 run：
  16/16 分片 success、summary 红，
  **287 ok / 6 fail / 0 未跑 / 293 例**
  （分母 = 该 head examples/*/main.rt 数
  293，比 run 256 的 292 多 1；6 失败注解
  齐、无整片未跑，ok = 293 − 6）。
- 6 失败例：texture（quad_normal 非水密，
  shard 6）、specular_tint（backdrop 非
  水密，12）、split_screen（q0_plane 非
  水密，14）、occlusion_culling（small_cubes
  pieces!=1，3）四例与 run 241/256 同例
  同因，修复 b10581f / 5f86de3 / e0faa9c /
  a7134e8 均不在 83250d7 内（本地
  merge-base 核对），仍红符合预期；
  scrolling_fog rc=124（shard 2，traced
  `--spp 2` 150 帧撞单例 1800 秒超时，
  超时治理 a9b5dce 不在 83250d7 内）；
  pan_orbit_camera_ortho rc=124（shard 10，
  `--fast` 150 帧撞 1800 秒超时——run 256
  该例同口径 ok，本 run 超时回退，登记
  未假修；ortho 未注册 traced 口径）。
- **meshlet 转 ok 确认**：shard 12 注解
  失败仅 specular_tint，meshlet（同片）
  150 帧 verify ok，水密修复 6be8a81
  （含于 83250d7）经 Action 确认关闭。
- pan_orbit 其余三例 cad（shard 7）/
  custom_input_plugin（8）/ minimal（9）
  无失败注解、150 帧 verify ok（run 256
  转 ok 后本 run 无回退）；ortho 见上
  rc=124 超时回退，四例本 run 3 ok /
  1 fail。
- 此前 fail 对账至 run 274：转 ok =
  meshlet + pan_orbit cad/custom/minimal
  （run 256 已确认、本 run 复验）；
  仍 fail = texture / specular_tint /
  split_screen / occlusion_culling /
  scrolling_fog（修复/治理均在 83250d7
  之后、含于在跑的 run 299 head
  3d47aaa，转 ok 待 run 299 或其后完整
  run 注解确认）+ pan_orbit_camera_ortho
  （超时回退，待新 run 复验）；未跑 = 0。
  本地等价/单帧不冒充 Action verify。

## run 274 定版台账（2026-12-31 线4，网页注解核查）

- 来源：github.com Actions 网页注解（2026-12-31
  06:37–07:05 UTC 抓取）；公开 API 未认证限额
  403（rate limit，出口 IP 轮换均撞）、gh 未登录、
  日志/artifact 不可读，逐例状态靠注解（example
  failed 尾行 + verify diag 片数 + job 页状态），
  不编造日志。run 275–286 为 pending 被更新 push
  替换取消（非渲染失败）；06:37 时 run 287
  （a9b5dce）pending，其后 origin/main 已推进到
  3d47aaa（07:06 UTC），实际下一全量 run 的 head
  更新、run 号因 API 限额/列表页缓存未核实，不编
  号；其含下述全部修复，转 ok 待其注解确认，
  不预先计数。
- run 274（83250d7，06:09 起、shard 2 最慢
  55m43s）16 片注解齐（verify diag ×16，抽查
  shard 2/12 job succeeded）：**287 ok / 6 fail /
  0 未跑 / 293 例**（分母 = 该 head main.rt 数
  293，较 run 256 的 292 多 playcanvas_
  volumetric_fog_shafts 一例，该例无 fail 注解
  计 ok；ok 数 = 分母 − fail 注解数，shard done
  计数注解网页不展示、API 限额未取到，如实登记
  推导口径）。
- **meshlet 转 ok 确认**：shard 12 succeeded
  （16m12s，4 warnings），该片唯一 fail 注解为
  specular_tint，meshlet 同片无 fail 注解，150 帧
  verify ok；水密修复 6be8a81 经 Action 确认
  关闭（run 256 仍红、run 274 转 ok）。
- 仍 fail 4 例（修复均在 83250d7 之后、本 run
  红符合预期）：texture（quad_normal 非水密，
  修复 b10581f）、specular_tint（backdrop 非
  水密，5f86de3）、split_screen（q0_plane 非
  水密，e0faa9c）、occlusion_culling（small_
  cubes pieces!=1，declared-components 治理
  a7134e8 线6，见上节）。四例本地 2 帧 verify
  ok 已登记，150 帧转 ok 待下一全量 run。
- scrolling_fog rc=124 再现（shard 2，traced
  `--spp 2` 150 帧撞单例 1800 秒超时，同
  run 241）：视频改 `--fast` 治理 a9b5dce 不在
  本 run head 内，仍红符合预期；转 ok 待含治理
  的下一 run，不预先计数。
- **新增 fail：pan_orbit_camera_ortho rc=124**
  （shard 10，`--fast` 150 帧撞单例 1800 秒
  超时，注解尾行只见 render 命令）：该例
  run 256 shard 10 ok=18 fail=0 时为 ok，本 run
  超时是回退还是 runner 抖动未定位（日志不可
  读），登记未假修、未计数为 ok，下一 run 复核；
  若再 rc=124 需查该例 `--fast` 帧耗时（本地
  同口径计时）再定治理，不预先归因。
- 与 run 256（268 ok / 5 fail / 19 未跑 / 292）
  对账：meshlet fail→ok（+1 确认）；scrolling_
  fog 未跑→fail rc=124（治理待验）；
  pan_orbit_camera_ortho ok→fail rc=124（新增，
  待复核）；texture / specular_tint /
  split_screen / occlusion_culling 仍 fail（修复
  待下一 run）；分母 +1 新例计 ok。下一全量 run
  含 texture/specular_tint/split_screen 水密
  修复 + scrolling_fog `--fast` 治理 +
  occlusion_culling declared-components，五例
  转 ok 与 pan_orbit_camera_ortho 超时复核一律
  以其注解为准，未跑完不预先计数。

## 线6 超时治理定版（2026-12-31，pan_orbit_camera_ortho + scrolling_fog）

- 本地复现计时（854×480、Action 同口径
  `build_example.ml --render --frames 2`，本地共享
  CPU 约 1.5 核、bob threads=4，绝对值比 Action
  runner 慢且波动约 2 倍，只作量级与相对对照，
  150 帧结论仍交 Action、不冒充 verify）：
  - pan_orbit_camera_ortho `--fast` 2 帧 verify ok
    （1243 parts / 3 lights，Extract 等价 2505 行）：
    bob elapsed 160.1 秒，render 行 tris=7,491,918、
    bvh=17.1 秒、trace=43.3 秒（21.6 秒/帧）、
    denoise 15ms；elapsed 余量约 94 秒为 1243 个
    glTF part 的 load/verify 固定成本。根因不是
    spp/灯光：`--fast --spp 4` trace 42.1 秒、减至
    1 盏 area 灯 trace 57.2 秒，均无收益（drawn
    模式 spp 不采样）；成本 = 27 台真 PlaneEngine
    的三角量 + part 数。run 256 同口径 ok、run 274
    rc=124 为临界超时（两 run 间该例场景未改），
    不是新回退、也不是纯抖动可忽略。
  - scrolling_fog 视频 `--fast` 2 帧 verify ok
    （11 parts，Extract 等价 31 行）：bob elapsed
    42.1 秒、trace 20.5 秒（10.3 秒/帧），多次复测
    trace 6–11 秒/帧；预览 traced `--spp 2` 单帧
    trace 103.5 秒（preview/logs 实测，600 秒预览
    超时内），traced 150 帧必然超限、视频 `--fast`
    治理方向不变。`--fast` 成本主项是 5 张 alpha
    密度切片：去切片 2 帧 wall 约 28 秒→6 秒，
    3 切片 trace 10.1 秒、1 切片 7.6 秒（同批对照）；
    `--spp 1/4/16` 与 bounces=1 实测无收益。
    切片是相似度帧（traced 预览 90 恰90±5）的
    构成，不为视频超时删减。
- 治理（注册表参数，不动场景）：workflow 逐例
  注册表新增 `video_timeout`（缺省 1800 秒不变，
  日志首行记录实际值）：pan_orbit_camera_ortho
  3600 秒、scrolling_fog 2700 秒；其余例超时口径
  不变，单 job 330 分钟上限不变（两例分属不同
  分片，增量远小于 job 预算）。同步四处：
  workflow case、上表、两例 `.humanoc`/`main.rt`
  头注（scrolling_fog 头注陈旧的「150-frame video
  spp2」一并改正为 `--fast` 治理口径）；
  `tools/preview/traced_examples.txt` 不变
  （scrolling_fog 预览 traced spp2 已登记、
  ortho 预览 `--fast` 本就不在 traced 注册表）。
- preview 保质：两例场景参数、预览注册口径
  （ortho `--fast`、scrolling_fog traced `--spp 2`）
  与 `preview/png/` 现图均未改，相似度分不变，
  不重渲、不拿旧图冒充新画面（画面本就未变）。
- 残余登记（未假修）：ortho 的 part 合并
  （46 图元跨 27 阵列烘焙）/几何抽稀可降
  load/verify 与 trace，但涉及真资产材质/纹理
  复刻与相似度重验，本节未做；scrolling_fog
  视频 `--fast` 仍只有雾消光、无 inscatter
  （柱体过曝、halo 盘可见），滚动 offset/
  raymarch/TAA 仍 blocked。两例 150 帧转 ok
  待含本治理的完整 Action run 注解确认，
  不预先计数。

## run 299 台账（2026-12-31 线4，网页 job 页核查）

- 来源：github.com Actions 网页（2026-12-31
  07:48–08:12 UTC 抓取，run 列表 + run 页注解 +
  16 个 shard job 页逐片核对）；公开 API 未认证
  限额 403（rate limit，remaining=0，reset
  08:38 UTC）、gh 未登录、日志/artifact 不可读，
  不编造日志。run 页注解列表只展示先到的
  shard 1 错误 + 15 片 verify diag，逐例状态改
  由 job 页注解计数推导（口径见下），如实登记。
- run 299（3d47aaa，含 texture b10581f /
  specular_tint 5f86de3 / split_screen e0faa9c
  水密修复、occlusion_culling a7134e8
  declared-components、scrolling_fog a9b5dce
  视频 `--fast` 治理，本地 merge-base 核对齐）
  已跑完，总时长 49m01s：15/16 分片 success，
  shard 1 failed——apt 装 OCaml 步 10 分钟超时
  （job 10m21s，`No files were found` 无
  artifact），整片 19 例未跑（infra 抖动，
  同 run 256 shard 1 型）：3d_shapes /
  app_headless / asset_asset_processing /
  atmospheric_fog / camera_sub_view /
  ecs_callbacks / ecs_hierarchy /
  ecs_system_param / gizmos_text_gizmos_font /
  human_skin / light_probe_blending /
  movement_physics_in_fixed_timestep /
  picking_custom_hit_data /
  scene_world_serialization /
  shader_array_texture / showcase_alien_cake_
  addict / ssr / transparency_3d /
  window_window_drag_move。19 例本 run 未验、
  不计 ok，待下一完整 run 补验。
- 逐片 fail 推导口径：该 head workflow 每片
  固定 3 条 warning 注解（fetch diag / verify
  diag / shard done），每例 fail 另加 1 条
  `example failed` warning。15 个成功分片 job
  页均为恰 3 warnings，故逐片 fail=0。合计
  **274 ok / 0 fail / 19 未跑 / 293 例**
  （分母 = 该 head examples/*/main.rt 数
  293，ok = 293 − 19 未跑 − 0 fail）。
  最慢 shard 13（47m41s），其余 14m53s–
  44m02s。
- **run 274 六 fail 全部转 ok 确认**（150 帧
  verify，所在分片 fail=0）：texture（shard 6，
  14m53s）、specular_tint（12，15m23s，
  meshlet 同片亦 ok 无回退）、split_screen
  （14，18m09s）、occlusion_culling（3，
  24m34s）、scrolling_fog（2，23m58s；
  run 274 同片 55m43s 且 rc=124，视频
  `--fast` 治理生效）、pan_orbit_camera_ortho
  （10，44m02s；旧 1800 秒单例超时下本 run
  未 rc=124，临界口径不变）。五例修复/治理
  经 Action 确认关闭，ortho 超时复核本 run
  过、但线6 `video_timeout` 治理 673b7d2
  不在 3d47aaa 内，其余量效果仍待含治理的
  完整 run 确认（见上节），不预先计数。
- 时点状态（08:11 UTC 列表页）：run 310
  （47479af）in_progress、run 317（673b7d2）
  pending，run 300–309、311–316 为 pending
  被更新 push 替换取消（非渲染失败）；
  in_progress/pending 不报完成、不预先计数。
  shard 1 的 19 例补验与 673b7d2 超时治理
  确认以 run 310/317 中先跑完的完整 run
  注解为准。

## run 319/322/337/343 台账（2026-12-31 线7，公开 API 核查）

- 来源：GitHub 公开 API（2026-12-31 13:00 UTC
  查，workflow runs 列表 + run 343/337/322 的
  jobs/artifacts + run 343 逐片 check-run 注解；
  未认证限额内，remaining 当时 48）。日志/
  artifact 内容不可读（需授权），逐例 ok 数按
  下口径推导，不编造日志。
- 推导口径：workflow summary job 在
  `FAILED_COUNT != 0` 或零例时 fail run
  （`Fail run if any example failed or none
  ran`）；每片固定 3 条 warning 注解，每例
  fail 另加 1 条。run success + 16/16 分片
  success + 逐片恰 3 注解 ⇒ fail=0；分母 =
  该 head `examples/*/main.rt` 数。
- **run 319（5a13504）success**，08:19–09:29
  UTC（1h09m36s）：首个完整全绿，
  **293 ok / 0 fail**（分母 293）。run 310
  （47479af）failure、311–318 cancelled
  （pending 被更新 push 替换，非渲染失败）。
- **run 322（cfbd439）success**，09:27–10:42
  UTC（1h14m17s）：16/16 分片 + verify
  summary 全 success，**293 ok / 0 fail**
  （分母 293，jobs API 核）。323–336
  cancelled（同上替换口径）。
- **run 337（f69ba59）failure**，10:35–11:28
  UTC：15/16 分片 success，shard 7 failure
  ——apt 装 OCaml 步 10 分钟超时（注解
  `The action 'OCaml 4.14.1' has timed out
  after 10 minutes` + `No files were found`
  无 artifact），整片未跑、未验，不计 ok
  也不计例 fail（infra 抖动，同 run 299
  shard 1 型）；verify summary success 只
  证明已跑片 fail=0，不冒充全量。338–342
  cancelled。
- **run 343（191e080）success——最新完整
  run**，11:09–12:35 UTC（1h26m50s，含
  排队至 11:28:49 开跑）：16/16 分片 +
  verify summary 全 success，16 片 artifact
  + summary artifact 齐，逐片注解恰 3 条
  （16/16 核）⇒ **293 ok / 0 fail / 0 未跑**
  （分母 293）。最慢 shard 10（66m43s），
  其余约 14–37 分钟。run 337 shard 7 未验
  例在本 run 全量补验通过。
- 时点状态（13:00 UTC）：run 351（42561ec）
  in_progress，352–368 cancelled（pending
  替换），run 369（58fa8af，当前 head）
  pending；in_progress/pending 不报完成、
  不预先计数。150 帧 verify 以 run 343 为
  最新完整证据，其后 push 的改动（含本节
  恰90细节批）待 351/369 中先跑完的完整
  run 确认。
