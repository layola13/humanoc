# 线11 台账：Mesh / Material / PBR（Bevy 全抄扩线）

阶段：接口语义转写（2026-12-29）。按任务令未 git、未编译、未碰
build.ml；「抄完」≠「一致」≠「能跑」，编译自测归协调者串行环
（新 crate 需协调者把 hb_mesh/hb_material/hb_pbr 接入构建清单，
本线不碰 build.ml）。

许可：bevy_mesh / bevy_material / bevy_pbr 为 MIT OR Apache-2.0；
本线转写接口语义并保留此归属声明。bob 为 submodule 只读对表
（spec.txt @materials/@scene）。

## 0. 边界（先说清，不混）

- **hb_plugins_material（线7）是人体皮肤域**：103 控皮肤 schema、
  hair/fabric 标量。它解析（resolve）成 StandardMaterial 值在
  Extract 交接，**不**在本线注册为 material kind，两 crate 不互引。
- **.pipe 文本唯一写者是 hb_plugins_bob/pipe_writer**（PLAN 铁律3）。
  本线只交结构化 spec（LoadSpec / BobMat）+ 校验，不拼 pipe 文本；
  pipe_writer 的 MaterialSpec 目前只有
  preset/color/metallic/roughness/clearcoat/subsurface/texture，
  扩字段承接 BobMat 全集是协调者接线项（§3）。
- hb_render 已有 3 变体 phase 侧 AlphaMode 与 ExtractedMaterial；
  本线 AlphaMode 是 bevy 全集 7 变体，`phase_name()` 为桥，
  无 phase 的模式大声拒绝，不折进 Blend。两处 AlphaMode 合并
  与否归协调者裁决（§3）。
- 资产身份本层用注册名（String，标识符校验）；hb_asset 的类型化
  Handle 接入是接线项，不在本线假装完成。

## 1. 取/舍清单（源 → 目标）

源总量（只读 wc）：bevy_mesh 9,797 行（含 primitives）/
bevy_material 1,289 行 / bevy_pbr 41,739 行，合计 52,825 行。
分母 = 下表映射条目 26 条（不是源行数；行数只作盘点）。

| # | 源 | 处置 | 目标 |
|---|---|---|---|
| 1 | bevy_mesh Mesh（topology+attributes+indices 组织） | 取 | hb_mesh/mesh.rt |
| 2 | PrimitiveTopology 五变体 | 取（分组校验大声化，bevy 静默丢尾） | hb_mesh/topology.rt |
| 3 | MeshVertexAttribute + 八个 ATTRIBUTE_*（名/id/格式原样）+ 自定义 id≥8 | 取 | hb_mesh/vertex.rt + mesh.rt 常量 |
| 4 | VertexFormat/VertexAttributeValues 全集（~40 wgpu 格式） | 部分取：Float32 家族/Uint16x4/Uint32 家族/Unorm8x4；packed/norm/half/64 位为 wgpu 编码面，舍（AGENTS：wgpu 后端不抄） | hb_mesh/vertex.rt |
| 5 | Indices U16/U32 | 取（不静默升/降宽，fits_u16 显式查） | hb_mesh/mesh.rt |
| 6 | compute_smooth/area_weighted_normals、invert_winding、AABB | 取（退化三角大声拒，bevy 产 NaN/零法线） | hb_mesh/mesh.rt |
| 7 | 属性压缩/量化、packed vertex buffer、raytracing flags、asset_usage | 舍（GPU 缓冲面） | — |
| 8 | morph targets 存储 | 部分取：只记 morph_target_names；delta 在 hb_domain 稀疏形，不在此重存 | hb_mesh/mesh.rt |
| 9 | mikktspace generate_tangents | 舍（bob 自算 shading frame；tangent 属性本身保留） | — |
| 10 | Mesh3d / SkinnedMesh 组件 | 取（Handle→注册名，joints 为实体槽位序；Mesh2d 为 2D 舍） | hb_mesh/components.rt |
| 11 | primitives dim3（cuboid/sphere/capsule/…）/dim2/extrusion | 舍（bob 几何原语底层，hb_shape 线14；dim2 为 2D） | — 残余 §3 |
| 12 | conversions.rs（Mesh↔其他几何表示） | 舍（无消费方；需要时按消费方写） | — |
| 13 | bevy_material AlphaMode 七变体 | 取全集 | hb_material/alpha.rt |
| 14 | MaterialProperties / OpaqueRendererMethod / RenderPhaseType | 取决策面；舍 bind-group layout/pipeline key/draw-function/shader 表/bindless/specialize（wgpu 面） | hb_material/properties.rt |
| 15 | bevy_pbr Material trait 组织（alpha/render_method/depth_bias/transmission/shadows/prepass/oit） | 取（trait 一方法 properties() + defaults()，Rattle 无 trait 默认方法见证面；shader 选择/specialize 舍） | hb_material/material.rt |
| 16 | 材料注册（bevy 类型擦除注册） | 取语义改形：MaterialRegistry 声明序行表，清单宏在插件接线处展开，禁反射 | hb_material/material.rt |
| 17 | StandardMaterial 全参数面（60 字段）+ Default 原值 + From<Color> alpha 规则 | 取全集（颜色为线性 f32 元组、纹理为资产名、uv_transform 为 Affine2 六元组；hb_color 线13 接入后换类型） | hb_pbr/standard_material.rt |
| 18 | MeshMaterial3d<M> | 取改形：kind 名 + 资产名（无泛型注册表） | hb_pbr/mesh_material.rt |
| 19 | ExtendedMaterial<B,E> 组织 | 取改形：base 值 + extension kind 名 | hb_pbr/mesh_material.rt |
| 20 | WireframeMaterial 参数面 | 取参数面；bob 无等价，映射大声拒 | hb_pbr/mesh_material.rt |
| 21 | bevy_pbr 其余：light/cluster/fog/atmosphere/decal/ssao/ssr/transmission 渲染/meshlet/prepass/deferred/render 管线 | 舍（渲染组织归 hb_light 线10 / hb_render 线9 / hb_core_pipeline 线12；本线只取材质参数面） | — |
| 22 | bob load() 映射（扩展名表/yup/part/属性存活表） | 取（本线新增映射层，非 bevy 转写） | hb_mesh/bob_load.rt |
| 23 | bob mat() alpha 映射 | 取（Opaque/Blend exact，其余大声拒） | hb_material/bob_alpha.rt |
| 24 | bob mat() 全映射（color/metallic/roughness/transmission/ior/depth/clearcoat/emissive+emission/texture/rough_tex/normal_tex+bump/clearcoat_tex） | 取（逐字段 exact-or-loud） | hb_pbr/bob_mat.rt |
| 25 | bob 独有面：sheen/subsurface/sss_*/shader 预设/color2/scale/wear/dirt/fur | 不在本线（皮肤域/preset 域拥有；StandardMaterial 无对应字段，不发明） | — |
| 26 | bevy_pbr gltf.rs 材质导入 | 舍（glTF 归线13 hb_gltf，bob load/导出底层） | — |

台账（分母 26 条）：取 15 条（#1,2,3,5,6,10,13,15,16,17,22,23,24
及 #18,19 改形取）、部分取 4 条（#4,8,14,20）、舍 7 条
（#7,9,11,12,21,25,26）。blocked/残余见 §3，真差异口径见 §2。

## 2. 产出与计数

| 文件 | 行数 |
|---|---|
| crates/hb_mesh/src/lib.rt | 38 |
| crates/hb_mesh/src/error.rt | 98 |
| crates/hb_mesh/src/topology.rt | 168 |
| crates/hb_mesh/src/vertex.rt | 325 |
| crates/hb_mesh/src/mesh.rt | 755 |
| crates/hb_mesh/src/bob_load.rt | 250 |
| crates/hb_mesh/src/components.rt | 118 |
| crates/hb_material/src/lib.rt | 39 |
| crates/hb_material/src/error.rt | 91 |
| crates/hb_material/src/alpha.rt | 162 |
| crates/hb_material/src/properties.rt | 218 |
| crates/hb_material/src/material.rt | 154 |
| crates/hb_material/src/bob_alpha.rt | 79 |
| crates/hb_pbr/src/lib.rt | 83 |
| crates/hb_pbr/src/error.rt | 97 |
| crates/hb_pbr/src/standard_material.rt | 436 |
| crates/hb_pbr/src/bob_mat.rt | 332 |
| crates/hb_pbr/src/mesh_material.rt | 184 |
| 合计 | 3,627 |

单文件最大 755 行 ≤1000（AGENTS.md 上限）。全 Rattle、无 Python、
无反射、无动态分发（注册表为声明序行表）。

自测（协调者编译环执行，本节未编译）：hb_mesh::selftest 32 检查、
hb_material::selftest 14 检查、hb_pbr::selftest 28 检查，含负向
探针：拓扑流分组不整、未知拓扑/格式名、自定义属性 id 冒充内置、
NaN 属性、属性长度/格式不一致、索引越界、退化三角法线、线网格
做三角操作、load 坏扩展名/逃逸路径/yup 双转换、uv_1 网格过 bob
检查、alpha cutoff 越界、Add/Premultiplied 等无 phase 模式、
registry 重复/未知/坏行、Auto+Auto render method、StandardMaterial
各字段越界、double_sided+cull_mode 矛盾、奇异 uv_transform、
bob 映射逐字段拒绝（anisotropy/reflectance/unlit/Mask/uv1/
孤儿 normal_map_scale/坏 preset）、wireframe 映射拒绝。

与 bevy 的有意分歧（全部大声化，登记不算差异债）：
- Opaque + base alpha<1：bevy 静默覆盖为 1，本线拒绝
  （与 hb_render ExtractedMaterial 既有规则一致）。
- double_sided + cull_mode=Some：bevy pipeline 静默让
  double_sided 赢，本线拒绝，要求 cull_mode=None 明示。
- 退化三角/无面顶点法线、未分组拓扑流、属性长度不一致：
  bevy panic 或静默上传 GPU，本线命名错误。
- oit_enabled=true + Opaque 是 bevy 自身默认形，记录不拒绝。
- deferred_lighting_pass_id 默认 1（bevy
  DEFAULT_PBR_DEFERRED_LIGHTING_PASS_ID 原值已核）。

bob 映射要点（exact-or-loud）：
- load()：扩展名 stl/obj/glb/gltf/3mf/ply/off；yup 对 glb/gltf
  拒绝（bob 自转，双转即错）；part 名标识符；属性存活表
  position/normal/uv0/color 全格式、tangent/joint 仅 glb、
  uv_1 与自定义属性不存活（bob_load_check 按名拒绝）。
- mat()：metallic/roughness 恒显式发；specular_transmission→
  transmission、thickness→depth、ior 非默认或透射时发；
  emissive 精确分解为 emissive 单位色 + emission 峰值强度；
  base_color_texture→texture、metallic_roughness_texture→
  rough_tex、normal_map_texture→normal_tex（scale≠1→bump）、
  clearcoat_texture→clearcoat_tex；其余非默认字段
  （reflectance/specular_tint/diffuse_transmission/dispersion/
  attenuation/clearcoat_roughness/anisotropy/unlit/fog 关/
  depth_bias/lightmap/emissive_exposure/flip_normal_map_y/
  uv_transform/occlusion/specular/emissive/transmission/thickness/
  clearcoat-roughness/clearcoat-normal/anisotropy 纹理/depth_map/
  uv1 通道）逐个按名拒绝。
- 颜色空间：bob color= 为 sRGB；本层声明 base_color 已是 bob
  sRGB 口径，线性→sRGB 转换归 hb_color（线13），不在此静默做。

## 3. 残余 / blocked / 待协调者接线

1. **构建接入**：三 crate 未入 build.ml（任务令不碰）；协调者
   接入后跑 selftest（32/14/28），红先修回退。hb_pbr 依赖
   hb_material（AlphaMode/OpaqueRendererMethod/Material trait），
   hb_mesh/hb_material 无跨 crate 依赖。
2. **pipe_writer 承接 BobMat/LoadSpec**：MaterialSpec 扩字段
   （alpha/transmission/ior/depth/emissive/emission/rough_tex/
   normal_tex/bump/clearcoat_tex）+ load part/yup 发射，归
   hb_plugins_bob 线；在此之前 BobMat 是已校验的结构化值，
   不是已发射的 pipe。
3. **Extract 接线**：StandardMaterial → hb_render
   ExtractedMaterial 的字段收窄（preset 由皮肤域给）与
   AlphaMode 两处定义合并，归协调者裁决；phase_name() 已备桥。
4. **hb_asset typed Handle**：Mesh3d/MeshMaterial3d/纹理名换
   Handle<T> 的时机归协调者；本层标识符校验不冒充句柄校验。
5. **primitives**（#11）：dim3 几何体生成归 hb_shape 线14 /
   bob 原语；若编辑器需要 CPU 侧 cuboid/sphere 网格，在那线写。
6. **sheen**：bevy 本版 StandardMaterial 无 sheen 字段，bob
   mat() 有 sheen=；皮肤/织物 sheen 由线7 域参数在 Extract
   直达 bob，不经 StandardMaterial（登记，防误以为漏抄）。
7. f32 NaN 证明债与全仓一致，--unproved 先行（AGENTS.md）。

## 4. 2026-12-30 线5：组件→bob 真驱动 + 标量全映射核实

对齐 App/ECS 渲染验收旅程的组件形态：实体上 Mesh3d +
MeshMaterial3d(standard) 两组件，本线给出两条真降低：

- `hb_mesh::component_load_fragment(&Mesh3d)` →
  `asset = load("asset.glb")`（资产名→`<asset>.glb` 约定，
  GLB 默认；异文件/多部件 part 走 LoadSpec 直达，不猜）。
- `hb_pbr::mesh_material_fragment(&MeshMaterial3d,
  &StandardMaterial, preset)` → `| mat(...)` chain op，
  拼在 load 行后。非 standard kind 按名拒绝（归注册方降低）。
  此前 BobMat 只有结构化值、无 .pipe 降低（hb_material
  mat_fragment 只发 name/color/alpha），标量到不了 bob；
  新增 `hb_pbr/src/bob_pipe.rt` 补全，pipe_writer 仍是
  整脚本唯一写者，拼接归协调者 Extract。

StandardMaterial 60 字段逐字段核（exact-or-loud）：
- 直达 bob 键：base_color→color=、metallic、perceptual_
  roughness→roughness=、specular_transmission→transmission=、
  ior、thickness→depth=、clearcoat、emissive 分解为
  emissive=+emission=、alpha（Opaque/Blend）、base_color_
  texture→texture=、normal_map_texture→normal_tex=
  (+normal_map_scale→bump=)、clearcoat_texture→
  clearcoat_tex=、anisotropy_strength→aniso=、
  double_sided→double_sided=true。
- 声明非精确（fragment notes 明示，不静默）：aniso 是 bob
  brush 框非 bevy 切线空间各向异性；metallic_roughness_
  texture→rough_tex= 只读粗糙度，bevy 打包的 metallic
  通道需属主拆通道烘焙；clearcoat_tex 在 bob 是替换、
  bevy 是乘；double_sided bob 接受但忽略（闭合实体）；
  纹理资产→`<asset>.png` 文件约定（bob 渲染时读图、
  缺图大声失败，eval 不开图）；preset 名下未设键取 bob
  preset 值（故 metallic/roughness 恒显式发）。
- 本轮堵上的静默丢弃（此前非默认也放行）：全部 14 个
  UvChannel 字段的 uv1（此前只查 4 个）、cull_mode=Front/
  None 无 double_sided、parallax 三标量、opaque_render_
  method 非 Auto、deferred_lighting_pass_id 非 1、孤儿
  thickness（无透射时 depth= 是 bob 水深）、clearcoat=0
  的 clearcoat_texture（bob 会凭空生 coat）。
- blocked（bob 无对应面，非默认按名拒绝）：reflectance、
  specular_tint、diffuse_transmission、dispersion、
  attenuation、clearcoat_perceptual_roughness、
  anisotropy_rotation、unlit、fog_enabled=false、depth_
  bias、lightmap/emissive_exposure、flip_normal_map_y、
  uv_transform、occlusion/specular/specular_tint/emissive/
  diffuse/specular-transmission/thickness/clearcoat-
  roughness/clearcoat-normal/anisotropy 纹理、depth_map/
  parallax、AlphaMode Mask/Premultiplied/AlphaToCoverage/
  Add/Multiply、WireframeMaterial。Mesh 侧 blocked：
  SkinnedMesh 降低归 hb_anim 的 bob bind()/skeleton()；
  MeshTag/MorphWeights 无 load/mat 通道，属主在 bob 边界
  报 dropped，不折进材质名。

真 bob 探针（2026-12-30，slabob build-daxiong bob，
片段文本由本线代码真生成、非手写）：三实体旅程
body_mesh(skin preset)/lens_mesh(glass 全透射标量)/
plate_mesh(metallic/clearcoat/aniso/emissive/四纹理/
double_sided) 的 load|mat 片段 + light/camera 脚手架，
bob eval 3 parts WT=ok，--fast 854×480 真渲染出图目检
三材质可辨。负向实测：reflectance=/cull_mode=/alpha_
mode= bob 报 unknown keyword；normal_tex 无 UV 部件
bob 大声拒绝；纹理文件缺失渲染时大声失败。
自测：hb_mesh 35 / hb_material 17 / hb_pbr 49 全过
（三 crate 单独编译 --unproved；全仓 hb_cli 编译当时被
别线 hb_app 缺文件挡，非本线路径）。
