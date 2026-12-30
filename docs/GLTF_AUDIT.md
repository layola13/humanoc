# GLB/glTF 加载全面审计（2026-12-30，用户指出 visibility_range 与原版完全不同）

## 结论：用户判断成立

疑「所有 GLB/glTF 加载不对」——审计确认三层问题叠加，
不是单例画错：

1. **外部资产从未入仓/抓取，程序化等价冒充完成。**
   gltf 类 8 例（+1 例 2D 排除）全部是 gen.ml 程序化代理
   （盒/椭球拼头盔、狐狸、立方等），原资产
   （FlightHelmet/Fox/SimpleSkin/Cubes/gltf_extras/
   gltf_primitives/barycentric）一个都没真加载。各例头
   注释登记了 BLOCKED，但 verify ok + 有预览图使它们在
   计数上与真完成无区别——这正是冒充面。
   全仓引用外部 glTF 资产的 example 共 28 例
   （animated_mesh*、animation_masks、anti_aliasing、
   blend_graph、color_grading、contact_shadows、
   deferred_rendering、gltf_* 8 例、mirror、
   post_processing、projection_zoom、reflection_probes、
   scene_world_serialization、
   shader_shader_material_screenspace_texture、
   showcase_loading_screen、solari_reflections、
   split_screen、tonemapping、visibility_range），
   全部同型：资产缺失 → 程序化代理。
2. **管线本身丢材质/纹理。** pipe_writer 对每个 part 无
   条件发 `load(...) | mat(preset, color=...)`，即使真
   glTF 文件喂进去，mat() 覆盖也会丢掉节点自带 PBR
   材质与贴图。且 bob 单 `load()` 多材质时丢图片
   （warning: "the pictures are left out... load(...,
   parts=true) or part= keeps them"，2026-12-30 实测），
   正确入口是逐节点 `load(file, part="<node>")`。
   hb_gltf 的 bob_drive_plan 早写了 part= 方案，但全仓
   无调用者（死代码），且其注释误判「textures are not
   imported」——实测 part=/parts=true 贴图完好。
3. **变换/材质/纹理丢失面。** 代理路线下节点变换、
   材质参数、UV/贴图、蒙皮权重、动画 clip 全部是
   作者手写近似；verify 的 watertight+单件硬门槛又与
   真 glTF 节点（FlightHelmet LeatherParts 13 件、
   Hose 非水密）冲突，反向逼着用代理过门槛。

## 本轮修复（管线 + visibility_range 先重做）

- **preset=gltf 保留材质通道**：project part=
  `name:file.gltf@Node:gltf:1,1,1`，pipe_writer 发
  `name = load("file.gltf", part="Node")` 且不发 mat()；
  mat/fur/texture 覆盖、非白颜色、无 @node 选择器一律
  大声失败，不静默丢图。host 新增
  `spawn_part_gltf[_boned]` + `declare_asset`。
- **asset= sidecar**：loose .gltf 的 .bin/贴图经
  asset= 行 + #hb-asset manifest staging 到 pipe 旁。
- **verify gltf 豁免**：manifest `#hb-part name file gltf`
  标记的部件免 watertight/单件检查（真节点常态），
  faces/volume/bbox/warning/部件清点仍 fail-closed。
- **资产抓取**：`tools/bevy_asset.ml` 按固定 bevy commit
  下载 + size/MD5 校验，缓存命中离线；抓取物 gitignore
  不进仓。FlightHelmet 为 CC0（Microsoft via Khronos）。
- **visibility_range 重做**：真 FlightHelmet 六节点
  （94,722 面，Hose/RubberWood/GlassPlastic/MetalParts/
  LeatherParts/Lenses 材质与贴图完好，verify 报告
  material=HoseMat 等）+ 50×50 绿平面 + 原版相机
  (0.7,0.7,1)->(0,0.3,0) + ClearColor 背景；
  Extract 等价 ok，本地 bob 854×480 静帧 verify ok
  （7 parts, 2 lights）。相似度 52 → 92（见
  docs/SIMILARITY.md）。HLOD 距离切换/cross-fade/
  culling/prepass 仍 blocked 登记，不冒充。
  150 帧视频本地未跑完（95k 面 spp16 约 8s/帧），
  待 GitHub Action render verify。

## gltf 类逐例登记（相似度见 SIMILARITY.md gltf 节）

| 例 | 原资产 | 现状 | 处置 |
|---|---|---|---|
| gltf_load_gltf | FlightHelmet | 代理头盔 40 分 | 可用新通道真重做（同 visibility 资产） |
| gltf_edit_material_on_gltf | FlightHelmet×3 | 代理×3 38 分 | 真重做；LeatherParts 改色需 mat 覆盖语义（丢贴图风险，须先探 bob tint） |
| gltf_gltf_extension_blend_graph | Fox.glb clip2 | 代理狐狸 42 分 | Fox 资产可抓；clip/蒙皮 bob load 不导入，blocked 部分保留 |
| gltf_gltf_skinned_mesh | SimpleSkin | 代理条带 45 分 | 资产可抓；权重/关节查询 blocked |
| gltf_load_gltf_extras | gltf_extras.glb | 真资产 90 分（线4 B） | extras 查询/UI blocked 登记 |
| gltf_query_gltf_primitives | gltf_primitives.glb | 真资产 90 分（线4 B） | name 查询/hue 动画 blocked 登记 |
| gltf_update_gltf_scene | FlightHelmet.gltf×2（上游已换，非 Cubes） | 真资产 91 分（线4 B） | scene 实例/name 访问/wiggle blocked 登记 |
| gltf_custom_gltf_vertex_attribute | barycentric.gltf | 真资产 90 分（线4 B） | 2D 面排除口径；自定义属性/shader 烘焙格 stand-in 登记 |
| gltf_gltf_extension_mesh_2d | barycentric.gltf | 2D 排除登记 | 不抄不渲染（EXCLUDED.md） |

其余 19 例外部资产引用（Fox/FlightHelmet/TonemappingTest
等）同处置：有新通道后逐例真重做或登记 blocked，
不得再以代理计完成。Fox.glb 等资产许可逐个核对后
再抓（FlightHelmet CC0 已核）。
