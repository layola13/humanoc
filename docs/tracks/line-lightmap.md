# lightmap 专线台账（2026-12-30）

用户发现 lightmap 没有（旧 lightmaps 例是 bob 实时 GI
area light 等价，无烘焙纹理）。对照 Bevy 原版评估后结论：
**最小真路径可实现，已实现**；bob 原生 lightmap 槽仍
blocked，残余逐项登记，不冒充。

## Bevy 原版面（refs/bevy）

- `Lightmap` 组件（crates/bevy_pbr/src/lightmap/mod.rs）：
  `image` + `uv_rect`（atlas 打包）+ `bicubic_sampling`；
  采样走第二 UV 层 `ATTRIBUTE_UV_1`，结果作为间接漫反射
  辐照度叠加，`StandardMaterial.lightmap_exposure` 缩放。
- **Bevy 本身不烘焙**：examples/3d/lightmaps.rs 加载外部
  预烘焙的 `CornellBox-{Box,Large,Small}.zstd.ktx2`，
  GlobalAmbientLight::NONE、无任何灯实体，
  lightmap_exposure=250（HDR ktx2 尺度），可选
  --deferred/--bicubic。
- 即：烘焙器在引擎外，引擎面 = 纹理 + UV1 + 曝光 + 叠加。

## bob 面评估（探针实测，build/lm_probe）

- bob 无 lightmap 槽、无 UV1 通道选择：`mat(texture=,
  uv=true)` 采样 UV0（hb_geometry cuboid UV0 每面 0..1，
  主可见面可得整幅 lightmap）；无 emissive_tex 专用面，
  但 `mat(emissive=, emission=, texture=, uv=true)` 中
  emissive 乘纹理（探针 A：零灯、background=0,0,0:0 黑
  世界，渐变+红带纹理自发光完整显示，PNG 行 0 = v 0）。
- 负探针 B：只有 texture、无 emissive → 全黑（纹理是
  albedo，不是光源）。探针 C：background 白 ambient 也能
  照亮纹理，但污染背景且非 NONE 语义，不用。
- 探针 D：part 漫反射色 0,0,0 时 emissive 纹理不变 →
  可关漫反射避免 bob GI 与烘焙重复计数。
- bob PT 本身是实时 GI（旧例等价说明成立），但那不是
  lightmap 存储机制；本线按用户要求补真烘焙路径。

## 实现（examples/lightmaps）

- 烘焙器在 gen.ml（OCaml 胶水，texture_png 先例）：每
  part 96×96 PNG，天花板面光源 6×5 采样积分
  cos_i·cos_l/d²、两盒 OBB 遮挡软阴影、五面一跳颜色
  出血（红/绿墙）、×albedo、曝光+gamma 编码。生成物
  gitignored（examples/*/*.png），每渲染再生。
- 工程形：无 light= 行、background=0,0,0:0、ground=
  false；7 个 part 各 texture=<part>_lightmap.png;uv=true
  + mat=…;emissive=1,1,1;emission=1（lightmap_exposure
  对应物，烘焙侧曝光在 gen.ml），漫反射色 0,0,0；
  emitter neon+emissive 1.2（非运行时灯，其效果已烘入）。
- pipe_writer 发射 `mat("matte", color=(0,0,0), emission=1,
  emissive=(1,1,1), texture="…_lightmap.png", uv=true)`，
  #hb-asset 清单暂存纹理，bob 真渲染 lights=0。
- main.rt 同步 spawn_texture_override/spawn_mat_override/
  set_background_with_strength(0)/set_ground(false)，
  Extract 与提交 .humanoc 等价。

## 残余 blocked / 近似（不冒充）

- bob 原生 lightmap 槽、UV1、uv_rect atlas、bicubic
  采样、HDR ktx2：blocked。UV0 代 UV1；盒侧/顶面共用
  正面烘焙（主可见面真、其余面近似）。
- --deferred + Depth/MotionVector/Deferred prepass、
  Msaa::Off：renderer 内部，blocked。
- bob PT 仍让 emissive lightmap 面互相 bounce（烘焙之
  上额外软 GI，Bevy 无此项）；漫反射清零只去掉直接
  重复计数，去不掉 emissive 出射。
- 烘焙器是一跳近似（面光源积分+软阴影真、一跳出血为
  形式因子近似），非多跳 radiosity/PT 烘焙；分辨率
  96² 受 gen.ml 解释执行与并发节流限制。
- hb_pbr 层 lightmap_exposure 非默认仍按名拒绝
  （line11 台账），本线走 project 形 emission= 对应，
  未改共享 crate。

## 证据

- 探针 A/B/C/D（build/lm_probe/out_{a,b,c,d}）：见上。
- 场景 1 帧 bob 真渲染 verify ok (9 parts, 0 lights)，
  Cornell 红/绿墙、盒软阴影、颜色出血全由烘焙纹理
  呈现（build/lm_probe/scene1/scene1.png，曝光调参前）。
- 150 帧 verify + preview/lightmaps.png + 画廊：见
  git log 本线提交（完成后回填 hash 于汇报）。

## 2026-12-30 续节：hb_pbr Lightmap 层落地

`crates/hb_pbr/src/lightmap.rt`：Bevy Lightmap 组件形
（image/uv_rect/bicubic_sampling）+ `to_bob_mat_lightmapped`
——lightmap_exposure 不再按名拒绝（有 Lightmap 时载为 bob
emission=，texture= lightmap 图、emissive=(1,1,1)、漫反射
清零，与 examples/lightmaps project 形同口径）；无 Lightmap
的孤儿 lightmap_exposure 仍拒绝；uv_rect atlas、bicubic、
base_color_texture/emissive 槽位冲突、空图全部按名拒绝。
UV0 代 UV1、烘焙图须含 albedo、bob emissive bounce 三项
差异在模块头明示。hb_pbr selftest 49→56 全绿。

## bob 1.4 复验（2026-12-30，tools/calibration_probe.ml lightmap）

渐变+红带烘焙纹理、零灯黑 world、exposure=0
tonemap=none 像素探针：texture-only（无 emissive）
全黑 0.0000（负向 ✓，纹理是 albedo 不是光源）；
emission=0 全黑；emission 0.5/1/2 右半线性
0.397/0.783/0.952（梯度单调、2 档近饱和），左半
0.005/0.013/0.029，红带 R 线性 0.233/0.464/0.648。
emission= 即 lightmap_exposure 线性缩放成立，1.4
通道不变。残余同上（UV0 代 UV1、uv_rect/bicubic/
HDR ktx2 blocked、emissive bounce、一跳烘焙）。
