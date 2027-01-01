# Eevee deferred 执行面（线 7）

`crates/hb_eevee_deferred/src/exec.rt`：mini deferred 真执行，
把本 crate 的语义契约端到端跑起来。GPL 一行不抄：只学
Eevee deferred 管线形态（GBuffer → HiZ → bin 光照 →
combine），Rattle 语义重实现。**bob traced 唯一验收**，
本执行面帧不进 preview/画廊/相似度台账。

## 管线

1. **场景**（view space，相机原点 +z 前）：地面/后墙/左墙、
   低粗糙斜置蓝板、橙盒（前/顶/侧）、平滑法线红球
   （10×16 lat/long）、近景紫色前景遮挡板，共 336 三角形。
2. **CPU 光栅**：透视校正重心插值、深度测试（近者胜）、
   法线朝相机翻转。无裁剪（场景全在相机前，顶点 z≤0.3
   的三角形整片跳过并登记为简化）。
3. **打包 GBuffer**（SoA，复用语义层函数，不另写打包）：
   `Header` bin0=diffuse/bin1=reflection、
   `closure_color_pack`（albedo 与 spec 闭包色，共享指数）、
   `normal_pack`（八面体）、roughness 10bit 量化、
   depth01（near=1/far=16 线性映射）。view 位置不存，
   光照 pass 由 depth+像素逆投影重建（同上游形态）。
4. **打包断言**（逐覆盖像素全量验，非抽样）：header bins
   精确、albedo 解包误差、法线解包 dot、roughness 量化
   误差 ≤1/1023、重建位置误差；超限大声 Err。
5. **HiZ 真算**：`hiz::build_pyramid` 7 mip max-depth；
   独立重算每一 mip 每一 texel 与父级 2×2 max 精确比对；
   `hiz_occluded` 遮挡查询（前景遮挡板后候选被挡、
   板前候选不挡，负向探针在 run_frame 内）。
6. **光照 eval**：3 盏点光源（暖 key 左上 / 冷 fill 右 /
   中性 top），距离衰减 `I/d²`，Lambert diffuse 进 bin0
   radiance、Blinn-Phong（shininess 由 roughness 导出）
   进 bin1 radiance；半球 ambient + 微 env 进 indirect。
7. **Combine**：逐像素调语义层 `combine::combine_pixel`
   （bin 索引取 radiance、clamp/scale 序、桶分配全走
   语义实现），背景无闭包走渐变直写。
8. **出图**：`build/eevee_deferred.ppm`（Reinhard+gamma）
   及 albedo/normal/depth 调试图 PPM（线性直写）。

## 运行

```sh
ocaml -I tools crates/hb_eevee_deferred/build_exec.ml build
```

OCaml 胶水：std 预编译 `.rti` 复用（`tools/rattle_std.ml`），
`--unproved` 编 `src/main.rt` → `build/eevee_deferred_exec`，
先跑 selftest 再跑 `exec build`（默认 320×180，可传
`exec <dir> <w> <h>` 改尺寸）。

## 实测（2027-01-01，320×180）

- selftest 42 项全过（原 36 + exec 6：覆盖/打包/HiZ/
  多光源/图统计/负向探针）。
- 三角形 336，覆盖 51682/57600 px（89.7%）。
- 打包：albedo 解包误差 0（共享指数精确）、法线 dot
  min 1.000000、roughness 误差 4.89e-4（≤1/1023）、
  位置重建误差 2.86e-6。
- HiZ：7 mip，19235 texel 独立重算全等；mip2 近景
  texel（depth<0.2，前景遮挡板）720 个。
- Combine 图：mean luminance 0.1811、max 9.2192
  （球面高光）、5bit 量化 distinct colors 321；
  三灯 dominance（覆盖像素中 diffuse 贡献最大者）
  key 37.2% / fill 19.0% / top 43.8%，每盏都真实
  占一片；左右半幅 R/B 1.463 vs 0.689（左暖右冷
  可辨，球面三高光暖/白/冷分开）。

## GPU 执行（线 7，2027-01-01 实测）

`crates/hb_eevee_deferred/src/gpu_main.rt` 独立二进制根
（`gpu_shaders/gpu_device/gpu_submit/gpu_frame`，lib 面
不链 GPU、hb_cli/bob 构建不受影响）。自有 GLSL（GPL
一行不抄，按本 crate CPU 语义写）经 hb_pc_spirv
`lower_glsl_subset` lowering（gbuffer vs/fs 407/996
words、fullscreen vs 205、hiz seed/down 232/488、
combine fs 2117），hb_gpu sys FFI + fog_device bring-up，
SwiftShader Vulkan（ICD
`/opt/meta-chromium/vk_swiftshader_icd.json`，
`VK_ICD_FILENAMES` 由 build_gpu.ml 注入）真 draw：

1. **GBuffer MRT**：336 三角形顶点缓冲（pos/normal/
   albedo/spec/roughness 13 f32/顶点）→ RGBA16F×4 +
   D32（LESS）：loc0 packed header（33=bin0 diffuse|
   bin1 reflection<<4）/roughness 10bit/depth01、
   loc1 albedo 共享指数、loc2 spec 共享指数、loc3
   八面体法线；背景 clear header 0/depth01 1。
2. **HiZ**：R32F 7 mip，seed pass 采样 header.a，
   6 级 fragment 2×2 max downsample（texelFetch，
   边缘 clamp，同 `hiz::build_pyramid` 规则）。
3. **Lighting+combine**：全屏采样 4 张 GBuffer，
   解包+depth 重建位置+3 点光源 bin radiance+半球
   indirect+combine 默认序 → RGBA16F×2（combined +
   per-light contrib，dominance 由 GPU 数据重算）；
   未知 header bin 写品红。
4. **Readback 对拍**（断言全过才 exit 0）：GBuffer×4、
   combine×2、HiZ mip0/2/6 拷回与 CPU 参考比对。

运行：`ocaml -I tools crates/hb_eevee_deferred/build_gpu.ml build`
（OCaml 胶水，std .rti 复用，`--unproved`，imports/
image/link 链同 tools/gpu_build.ml 形态，中间产物
`build/eevee-deferred-gpu-obj/` 唯一名）。证据
`build/eevee-deferred-gpu.ppm`（+albedo/normal/depth/
hiz PPM + stats txt），不进 preview/。

实测（SwiftShader Device (Subzero)，320×180）：
coverage GPU 0.8969（51661/57600）vs CPU 0.8973，
bad_header 0；双覆盖 51661 px，albedo 误差 mean
1.42e-4、法线 dot mean 0.999690、depth_bad（>0.01）
7 px、channel_bad（轮廓像素选三角不同）16 px
（预算 0.05%，max 值如实留在 stats）；HiZ 误差 mean
mip0 2.22e-4 / mip2 3.77e-4 / mip6 7.62e-5，mip2
近景 texel GPU 720 = CPU 720，遮挡查询 true；
combine mean lum GPU 0.1810 vs CPU 0.1811、max
9.2174 vs 9.2192、distinct 324 vs 321、dominance
[0.372,0.190,0.438] 与 CPU 逐项相等。负向探针：
坏 ICD 路径 → BLOCKED exit 3，无假帧。

## Blocked / 简化（如实登记）

- GPU 已接 GBuffer fill / HiZ downsample / lighting+
  combine；仍 loud blocked：HiZ compute dispatch
  （hb_pc_spirv 无 compute stage，HiZ 走 fragment
  downsample）、HiZ ray marching、SSS gather、tile
  classify/compact 的 GPU 侧。lib 面 `gpu_execution()`
  恒 Err 是设计（不链 GPU，入口为 GPU 二进制）。
  SwiftShader 是 CPU Vulkan，真 GPU 帧率未验。
- 单层 opaque only：refraction 第二层、SSS gather、
  raytrace indirect、shadow、tile classify/compact 未
  执行（语义层有契约，执行面未接）。
- 光照模型简化：Blinn-Phong 代 GGX、无 shadow map、
  indirect 为常数半球 ambient（非 probe/raytrace）。
- 无三角形裁剪、无 MSAA、无 mip 采样；depth 为线性
  z 映射（非上游 reverse-Z 非线性深度）。
- 未接 hb_cli 入口（本线只动本 crate + 本文档）；
  `tools/build.ml` 已注册 `hb_eevee_deferred` crate，
  lib interface 步实测通过。
