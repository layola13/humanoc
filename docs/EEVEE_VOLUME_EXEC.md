# EEVEE volume / SSS 执行面（线5，eevee 分支）

语义面（grid/depth/properties/occupancy/integration/module）
已落；本轮补 CPU 真执行面。bob traced 仍是唯一验收真相，
eevee 帧不进 preview/相似度台账。GPL 一行不抄：公式语义
重实现，LUT 数据表不抄（见 blocked）。

## 落点（只动 crates/hb_eevee_volume/ + 本文档）

- `src/exec.rt`（599 行）：froxel 体积积分真执行。
  occupancy（ray/box + ray/sphere hit-list parity →
  1-bit OccupancyMap）→ properties（密度场：雾盒高度衰减
  + 浓雾球 → VolumeProperties）→ scattering（暖色 spot
  锥角 smoothstep + 距离平方衰减 + 遮挡球软阴影 + HG
  相位，`scattering_source`）→ integration（逐列
  `integrate_column` 前缀积分）→ resolve（逐像素按场景
  深度 floor/back-wall `sample_integrated` +
  `resolve_pixel`，Reinhard+sqrt tonemap）。
  合成雾场景 320×180、tile 4、64 slices → froxel
  80×45×64；确定性（同输入字节一致，selftest 断言）。
- `src/sss_kernel.rt`（245 行）：SSS 扩散核 CPU 求值。
  Christensen-Burley 归一化扩散剖面公式生成（无 LUT）：
  `s(A)=1.9-A+3.5(A-0.8)²`、`d=radius/(4πs)`、
  `R(r)=(e^{-r/d}+e^{-r/3d})/(8πd)` 截断 16d、
  radial pdf `=2πR`、CDF `1-e^{-r/d}/4-3e^{-r/3d}/4`、
  Newton 反演 CDF 生成 golden-angle 盘采样（±θ 成对，
  阶跃边缘 gather 中心严格 1/2）、常量场能量保持、
  Simpson 数值积分对解析 CDF。
- `src/selftest.rt` 扩 25 项（77→102）：exec 帧判据/
  确定性/PPM 编码/零密度清空气（T 恒 1）/零光纯衰减/
  密度单调衰减负探针；SSS s/d 值、剖面中心/衰减/截断/
  尺度不变、pdf=2πR、CDF 截断质量、数值积分、采样
  反演单调、RGB 通道展宽、gather 常量/阶跃/宽度。
- `probe.ml`：驱动二进制 `--out build/eevee-volume-fog.ppm`
  出图，OCaml 独立解析 PPM 字节复核（均值字节、光柱/
  离柱亮度、distinct buckets 与 Rattle 统计逐项对齐），
  SSS 点值对 OCaml 解析式复核。

## 验证（本机实测）

    ocaml -I tools crates/hb_eevee_volume/probe.ml

- selftest hb_eevee_volume: 102（原 77，+25）
- probe 全部 ok（含逐文件 ≤1000 行）
- 出图 `build/eevee-volume-fog.ppm`（320×180，172815 B，
  生成物不进仓）
- 图统计：occupied 76411/230400 = 33.2%；
  mean RGB 线性 (0.076, 0.082, 0.097)，mean byte
  (83.2, 86.1, 92.9)；max_lum 0.490；
  shaft_mean 0.1318 vs off_shaft 0.0721（线性比 1.83，
  字节比 107.3/81.2 = 1.32）；corner 0.0870，
  center 0.0667；mean_transmittance 0.523，
  min_transmittance 0.039（浓雾球衰减可辨）；
  distinct colour buckets 124。
- 目检：暖色光柱左中可辨，遮挡球在柱内切出暗带，
  浓雾球右侧棋盘格明显衰减变暗；tile=4 的 froxel
  块状可见（预期，非平滑冒充）。

## Blocked（大声登记，不假修）

- GPU 执行四阶段（voxelize/scatter/integrate/resolve
  compute+raster）无后端：`VolumeModule::execute` 仍
  恒 error（`GPU_BLOCKED`），本轮是 CPU 参考执行，
  不是 GPU 后端冒充。
- SSS transmit LUT（上游 64 项表）数据不抄、未公式
  生成：`SSS_TRANSMIT_BLOCKED` 登记，transmit 求值
  待公式推导登记后补。
- SSS GPU setup/convolve pass、object-id/depth 拒绝
  gather：无后端 blocked；本轮只 CPU 核求值 + 合成
  阶跃/常量 gather。
- scatter pass 内 light probe / shadow atlas 真采样：
  本轮为解析 spot + 遮挡球阴影，非 shadow map 执行。
- temporal history reprojection 真执行（矩阵重投影
  采样）：语义决策表已在 integration.rt，执行未接。
