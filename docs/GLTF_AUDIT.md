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

下表为翻真资产后的现行状态；上文「结论」为审计时点
（翻转前）的历史记录，勿当现行状态读。

| 例 | 原资产 | 现状 | 处置 |
|---|---|---|---|
| gltf_load_gltf | FlightHelmet | 真资产 92 分（线3 A） | env IBL/灯光旋转/label blocked 登记 |
| gltf_edit_material_on_gltf | FlightHelmet×3 实例（抓取 1 份，红/绿为派生变体） | 真资产 91 分（线3 A） | 改色构建期烘焙 baseColorFactor；observer/运行时编辑 blocked |
| gltf_gltf_extension_blend_graph | Fox.glb clip2 | 真资产 90 分（线3 A） | skin/Run clip 未导入（bind pose），blocked 保留 |
| gltf_gltf_skinned_mesh | SimpleSkin | 真资产 91 分（线3 A） | 精确权重/逆绑定未导入（bob 自动权重），blocked 保留 |
| gltf_load_gltf_extras | gltf_extras.glb | 真资产 90 分（线4 B） | extras 查询/UI blocked 登记 |
| gltf_query_gltf_primitives | gltf_primitives.glb | 真资产 90 分（线4 B） | name 查询/hue 动画 blocked 登记 |
| gltf_update_gltf_scene | FlightHelmet.gltf×2（上游已换，非 Cubes） | 真资产 91 分（线4 B） | scene 实例/name 访问/wiggle blocked 登记 |
| gltf_custom_gltf_vertex_attribute | barycentric.gltf | 真资产 90 分（线4 B） | 2D 面排除口径；自定义属性/shader 烘焙格 stand-in 登记 |
| gltf_gltf_extension_mesh_2d | barycentric.gltf | 2D 排除登记 | 不抄不渲染（EXCLUDED.md） |

gltf 类 8 例已于 2026-12-30 线3 A / 线4 B 全部翻真资产
（逐例钉版 hash/许可/残余见 docs/GLTF_ASSETS.md，线8
复核）。其余外部资产引用例（animated_mesh*、mirror、
tonemapping 等，见上 28 例清单）不在 gltf 类登记内，
同处置：逐例真重做或登记 blocked，不得再以代理计
完成；各例资产许可逐个核对后再抓。
