# hb_eevee_deferred

Eevee deferred 面语义 crate（eevee 分支线 4/8）。上游只读参考：
`~/workspace/refs/blender/source/blender/draw/engines/eevee/`
（Blender Authors，GPL-2.0-or-later；语义学习后 Rattle 重实现，
无上游代码逐字复制）。

## 覆盖

| 模块 | 上游 | 内容 |
|---|---|---|
| `gbuffer` | `eevee_gbuffer.hh`、`eevee_material.hh`、`eevee_defines.hh`、`shaders/eevee_gbuffer_types/write/read.bsl.hh` | closure bits、bin 槽共享（diffuse+translucent 特例）、3 bin/4bit header 位段、tangent-space id、几何法线 6bit、object-id 位、header/closure/normal 层数与 FB 下限、格式与槽位、八面体法线、IOR/厚度/颜色共享指数/SSS 半径打包、stencil 位 |
| `layers` | `eevee_pipeline.hh/.cc` DeferredLayer/Pipeline | opaque→refraction 两层（SS refraction 路由）、空层跳过、end_sync 决策（raytracing/split/screen transmission/reflection/feedback）、单层步序（prepass→HiZ swap→shadow→GBuffer→raytrace→eval→SSS→combine，feedback copy 位置）、eval-light 降序 |
| `hiz` | `eevee_hizbuffer.hh/.cc`、`eevee_hizbuffer_shared.hh`、`shaders/eevee_hiz*.bsl.hh` | 7 mip max-depth 金字塔、64 对齐 padding、dispatch、uv_scale、front/back swap 状态机、dummy max-depth |
| `raytrace` | `eevee_raytrace.hh/.cc`、`eevee_raytrace_shared.hh` | screen-space HiZ 追踪步序（classify→per-bin compact/generate/planar/screen 或 fallback→spatial/temporal/bilateral）、fast GI 门控、quality、roughness mask（未追踪比例）、厚度参数、backface、history 有效性 |
| `subsurface` | `eevee_subsurface.hh/.cc`、`eevee_subsurface_shared.hh` | Burley setup/eval/pdf/sample、16 样本黄金角预计算、min_radius、split radiance 决策、setup→convolve、SSS 门控 |
| `combine` | `shaders/eevee_deferred_combine.bsl.hh`、colorspace/sampling clamp | per-pixel CPU 参考：bin 索引取 radiance、exit color 平方、diffuse/specular/transmission 桶、feedback 先于 clamp、clamp 后 scale、NaN 品红/feedback 黑、平均法线/粗糙度 |
| `exec` | deferred 管线形态（线 7 执行面，`docs/EEVEE_DEFERRED_EXEC.md`） | mini deferred 真执行：CPU 光栅 336 三角形场景 → 打包 GBuffer（header/albedo/spec/八面体法线/10bit roughness/depth，逐像素解包断言）→ HiZ 7 mip 真算+逐 texel 独立重算+遮挡查询 → 3 点光源 bin radiance → `combine_pixel` 合成 → PPM（+albedo/normal/depth 调试图） |

## 残余 / loud blocked

- GPU 执行全部 loud blocked（`gpu_execution()` 恒 Err）：GBuffer
  fill、HiZ downsample dispatch、HiZ ray marching、SSS gather、
  combine shader、tile classify/compact 的 GPU 侧均未执行；
  `exec` 是 CPU 参考执行器，不是 GPU 渲染器，帧不进
  preview/台账（bob traced 唯一验收）。
- 执行面简化：单层 opaque（refraction/SSS/raytrace/shadow/
  tile classify 未执行）、Blinn-Phong 代 GGX、indirect 常数
  半球 ambient、无裁剪/MSAA、线性 depth。详见
  `docs/EEVEE_DEFERRED_EXEC.md`。
- 未接线：`tools/build.ml` 已注册本 crate，但未接 hb_cli
  入口；与 bob/pc-fast 的消费关系未定。
- 简化：combine 未含 render-pass specialization 开关与
  albedo/roughness weighting 的 denoising albedo 分配（平均
  法线/粗糙度已含）；raytrace 未含 tile mask 位布局与
  fast-GI SH 系数布局；SSS convolve 的深度/对象拒绝在 GPU 侧。
- 上游 TODO 原样登记：anisotropic reflection、simple
  car-paint/glass 特殊布局、object-id f16 仅精确到 1024。

## 验证

standalone probe（std 预编译 .rti 复用，`--unproved`）：
`src/main.rt` selftest 42 项全过（语义 36 + exec 6）；
`src/lib.rt` interface 步通过。执行面：
`ocaml -I tools crates/hb_eevee_deferred/build_exec.ml build`
出 `build/eevee_deferred.ppm`（320×180，覆盖 89.7%，
三灯 dominance 37.2%/19.0%/43.8%，图统计见
`docs/EEVEE_DEFERRED_EXEC.md`）。
