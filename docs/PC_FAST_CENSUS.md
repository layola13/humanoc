# PC_FAST_CENSUS — pc fast 全量 census（Action 批量，本地抽样）

用户指令（2027-01-01）：之前完成的 pc demo 全部支持
pc fast 真出图，包括 bevy 所有例子；**批量渲染丢
GitHub Action，本地只测特性拿几张，通过后批量
Action**。本线落地全量 census 的批量面：本地特性
抽样验证 + Action 16 分片逐例 census。**pc fast /
fastpl 帧非验收**，不进 preview/画廊/相似度台账/
verify；bob traced 仍是唯一验收真相。本地设备
SwiftShader（软件 Vulkan，非真 GPU），Action 设备
Mesa lavapipe（软件 Vulkan，非真 GPU），均不宣称
帧率。

## 入口与形态

- 通用入口：`ocaml tools/humanoc.ml example <name>
  --fastpl`（gpu-scene package → `hb_gpu_probe
  --scene-package`，854×480 单帧 PPM；不是 bob
  `--fast`，bob 原生语义不动）。
- census 驱动：`tools/pc_fast_census.ml`（OCaml
  glue，零 Python/JS）。枚举全部
  `examples/*/main.rt`（pc demo + bevy 例），按名
  排序取模分片（`--shard/--shards`），逐例超时
  运行、捕获日志、登记 TSV 一行：
  `name/kind(pc|bevy)/status/exit/seconds/
  ppm_bytes/stats/reason`。
- pass 判据（不注水）：exit 0 **且** PPM 存在、
  P6 解析、尺寸 854×480、亮度 std ≥ 1（平涂帧
  判 fail）；exit 3 = blocked（无 ICD/设备，大声，
  不回退 bob）；其余 fail 并登记日志里具名原因。
  stats = mean_rgb/lum_std/颜色桶数，量化帧面，
  不是相似度分。
- Action：`.github/workflows/pc-fast-census.yml`，
  `workflow_dispatch` 手动触发（可填
  `only_examples` 逗号清单抽跑），16 分片矩阵，
  每片装 OCaml 4.14.1 + ffmpeg + lavapipe、钉版
  Rattle（sha 校验）+ std `.rti` 预编译缓存、
  编 hb_cli、mpfb2 CC0 数据（`$MPFB_DATA`），
  跑 census 分片；汇总 job 出 summary.md +
  census.tsv（pc/bevy 分开计数，不跨类冒充），
  artifact 保留 14/30 天。blocked/fail 是登记
  结果不使 run 变红；仅 census 为空（setup 坏）
  才红。**全量结果以 Action run 为准，本地不
  冒充全量数。**
- 与他线分工：pc-lit-census Action 验通用 lit
  路线（hb_cli selftest）；本 census 验逐例真
  出图。通用化修复（材质通道/上限等）归通用化
  线，本线只登记精确卡点。

## 本地特性抽样（2027-01-01 实测，SwiftShader）

抽样存 `~/workspace/proactivity/pc-fast-census/`
（仓外，不进 preview）。每例含 main.rt 编译 +
Extract + package + probe 构建/运行全链计时，
非纯 draw 计时。

| 例 | 路径 | 结果 | 计时 | 量化/卡点 |
|---|---|---|---:|---|
| playcanvas_welcome | pc_render 专用链（hb_pc_render） | 真图 pass（既有，envAtlas 真采样轮） | — | mean_rgb(40.8,40.8,37.4) centre(138,99,71)，covered 330521/409920；残余 planar/rect 灯形/post，见 PC_RENDER.md |
| playcanvas_hdr | pc_render 专用链（examples/playcanvas_hdr/pc_render） | 真图 pass（既有复跑） | 全驱动 11.3s，draw 1.0–1.2s | 对 bob MAE avg 13.41/RMSE 19.51（非相似度）；残余 env 真采样/post/MSAA |
| 3d_scene（bevy） | 通用 fastpl | **pass 真出图** | 41.4s 全链 | mean_rgb(85.4,86.6,90.0) lum_std 68.2 buckets 10，854×480 PPM→PNG 存档 |
| playcanvas_car | 通用 fastpl | fail（具名） | 68.5s | probe：`materials exceed uniform array cap 64; refusing to truncate`（env/planar 未到，先卡材质上限） |
| playcanvas_volumetric_fog_shafts | 通用 fastpl | fail（具名） | 23.6s | gpu-scene export：`material channel has no Extract face: emissive: shell`（fog 链未到，先卡 emissive 通道） |
| playcanvas_post_processing | 通用 fastpl | fail（具名） | 33.6s | 同上 emissive: door_panel_0（post 链未到） |
| bloom_3d（bevy） | 通用 fastpl | fail（具名） | 25.5s | 同上 emissive: s_m5_m4 |

抽样结论：通用链本身已通（3d_scene 真图，
package→probe→PPM 全链）；pc 例当前卡在通用
卡点而非逐例问题，分类登记如下。welcome/hdr
专用 pc_render 链真图不等于通用入口已通，
两口径分开报。

## 通用卡点登记（分项，待通用化线）

| 卡点 | 证据 | 影响面 |
|---|---|---|
| emissive/emission 材质通道无 Extract 面 | gpu_scene_export refuse_channel 具名拒绝（shafts/post/bloom 实测）；ExtractedMaterial 无 emissive 字段，package/probe 消费面均缺 | 一切带 emissive 的 pc/bevy 例（发光件、霓虹、bloom 主体） |
| 材质数 uniform array cap 64 | probe consume 具名拒绝不截断（car 实测） | 多材质真资产例（car、house 类） |
| probe 启动 selftest 过时断言 | spirv_lit_gate 期望 clustered FS blocked 于 struct，struct lowering 落地后实降 10213w，probe 启动即 fail（干净 HEAD 7d190be 实测 3d_scene/car 同因）；他线 WIP 已在修，本线未碰其文件，修后 3d_scene 即 pass | 修复落地前全量 fastpl 假 fail，Action census 须在该修复入仓后跑才有意义 |
| fog 通道 | fogSigma>0 时 probe --fog 链存在（humanoc.ml 转发），但 fog 例先卡 emissive，未验到 fog composite | volumetric-fog/shafts/local-lights |
| post 通道 | CameraFrame post（bloom/vignette/tonemap 等）仍声明面，fastpl 无 post 执行面登记（PC_RENDER 残余同） | post-processing/aa/taa/dof/hdr 通用路径 |
| planar/env | envAtlas 真采样仅 welcome 专用链；通用 package fastpl atlas 绑定仍程序化 studio，planar 地板反射无 pass（PC_RENDER/FAST_PLANAR_MAIN 登记） | welcome/car 通用路径地板反射与环境光 |
| 资产面 | pc 例 gen.ml 资产多为仓外 pinned fetch，Action runner 需网络拉取；拉取失败将逐例登记 fail 原因，不冒充 pass | 带真资产 pc 例 |

## 全量口径

- 分母 = Action run 时 `examples/*/main.rt`
  实数（本地抽样时主树 309、干净 HEAD 306，
  他线建例中，数字随 run 冻结在 summary）。
- pc demo 已建口径以 docs/PC_EXAMPLES.md 为准
  （15/20 + 在建例）；census 按目录实数跑，
  未建例不在分母、不冒充。
- 触发方式：GitHub Actions → pc-fast-census →
  Run workflow（分支 playcanvas）；或
  `only_examples` 抽跑子集。结果看 summary
  artifact 与 step summary 的 pc/bevy 分开计数。
