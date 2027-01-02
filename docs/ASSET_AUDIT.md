# 真资产审计（Asset Audit）

2026-12-30 用户要求全面复查：真资产例不得以程序化代理冒充，
逐例真加载。本文件汇总逐例清单，分三线：

- **A 线（3d 类）= 复查B**：2026-12-31 协调收尾入账，
  71 例已核完（见「复查B（3d 类 71 例）」节）。
- **B 线（gltf + animation 类）**：由他线负责，本文件占位，待其填入。
  （注意与「复查B」命名不同：复查B 指 3d 类复查批次，
  本文 B 线指 gltf+animation 审计线，勿混。）
- **C 线（其余类）**：本文下表，185 例逐例核完。

## 口径（C 线）

- **真**：上游资产文件本身被 bob 加载——glTF 逐 primitive
  `preset=gltf`，或纹理 `texture=` 真采样。整例仍可有
  diagram/blocked 面，逐例登记在残余列，不报成上游语义全实现。
- **真（纹理）/真（部分）**：资产已真加载采样，但上游机制
  （.wesl shader、binding array、多通道贴图等）bob 无面，
  登记 blocked。
- **blocked**：bob 无对应面（.wesl、.ogg 音频、.ktx2 env-map、
  .ron/.custom/.txt 数据资产、光标），不冒充。
- **排除**：UI/2D（Sprite/ImageNode/字体）按 AGENTS.md 排除，
  本地 stroke diagram 编码机制。
- **无资产**：上游无外部资产，程序化即原版形态。
- 派生变体（上游替换材质/采样格式限制）：共享色烘焙为 glTF
  `baseColorFactor`（线性色）的 `*_shared.gltf`、橙/ghost torus、
  panel-border palette 无损转码 RGB8；几何/像素保持上游，
  逐例登记。
- 外部资产一律钉版抓取 + size/MD5 校验、缓存命中离线复用、
  校验不过大声失败、不入仓（preview/png 除外）：
  bevy 仓 commit `dcba42879860faf8513a4b53c1cc2b8b04567c04`
  （tools/bevy_asset.ml）；bevy_asset_files commit
  `086f0304449817e55d93ca25aeaac10554d6b9d5`
  （tools/plane_engine_asset.ml、tools/bevy_asset_files.ml）。
  各资产 size/MD5 表在对应 gen.ml 内。
- 许可：Kenney 系列 CC0（AlienCake tile/alien/cake、ship
  craft_speederD、fantasy_ui_borders）；Fox PixelMannen CC0 +
  tomkranis/AsoboStudio/scurest CC-BY-4.0；FlightHelmet CC0
  （Microsoft/Gary Hsu）；RPG tiles Generic RPG Pack CC0；
  其余 bevy 仓资产（torus/cube/sphere/GolfBall/branding/
  uv_checker/array_texture）CREDITS.md 无独立行，按 bevy
  MIT/Apache 登记、未逐文件独立核实。PlaneEngine 与
  GroundSand005 来自 bevy_asset_files，该仓根目录与
  PlaneEngine/ 下未找到许可文件（2026-12-30 核），登记为
  许可未核实、不再分发（仅钉版抓取本地渲染）。
- 验收：改例均 Extract 等价 diff ok + bob 真渲染 854×480
  preview verify ok；150 帧视频交 GitHub Action。
  相似度分保持台账原分（目检 ±5，未做像素并排复评），
  残差文本已更新真资产注记。

## C 线结论（各类独立计数，不跨类求和冒充）

真加载改例 23 例（asset 6、camera 5、showcase 2、transforms 1、
window 1、shader 8 纹理、shader_advanced 1 部分；另 scene 1 与
shader_advanced manual_material 1 为审计前既有真加载）。
其余为无资产 / 排除 / blocked 登记，无剩余程序化代理冒充
3D 模型或 3D 纹理的例。

## 复查B（3d 类 71 例，已核完，2026-12-31 协调收尾入账）

口径同 C 线（真 = 上游资产文件本身被 bob 加载，glTF 逐
primitive `preset=gltf`/`:gltf:` 或纹理 `texture=` 真采样，
钉版抓取 size+MD5、不入仓；原版程序化 = 上游无外部资产、
程序化即原版形态；blocked = 上游资产/机制 bob 无面、
代理或近似残余登记不冒充）。真例仍可有 blocked 残余
（ktx2 env、wesl、机制面），逐例残余见 SIMILARITY.md
逐例行与各例 .humanoc 头注；下表只计主形态一类，
不重复计数。分类逐例核 gen.ml 抓取/preset/texture
证据后实算，非推算。

**实算：真 32 + 原版程序化 28 + blocked 11 = 71。**

### 真（32 例）

anisotropy（AnisotropyBarnLamp glTF，ktx2 残余 blocked）、
anti_aliasing（FlightHelmet）、atmosphere（terrain.glb +
water_normals）、atmospheric_fog（Mountains.gltf）、
billboard（icon/bird/hat-guy 贴图）、clearcoat（GolfBall +
法线贴图）、clustered_decal_maps（bird/logo 贴图 +
ScratchedGold 法线）、clustered_decals（icon.png）、
color_grading（FlightHelmet）、contact_shadows
（FlightHelmet）、decal（uv_checker_bw）、
deferred_rendering（parallax 三贴图）、depth_of_field
（DepthOfFieldExample.glb）、generate_custom_mesh
（array_texture UV）、irradiance_volumes
（IrradianceVolumeExample.glb，ktx2 残余 blocked）、
lighting（bevy_logo_light 贴图）、lightmaps
（CornellBox.glb，ktx2 lightmap 残余 blocked）、mirror
（Fox.glb）、motion_blur（icon 轮纹）、occlusion_culling
（icon.png）、parallax_mapping（cube_color）、pccm
（outer_cube.glb）、pcss（PalmTree.gltf）、post_processing
（TonemappingTest + FlightHelmet）、reflection_probes
（Cubes.glb，ktx2 残余 blocked）、solari（pica_pica +
robot）、solari_reflections（FlightHelmet）、ssr
（icon.png，SSR/ktx2 残余 blocked）、texture
（bevy_logo_dark）、tonemapping（FlightHelmet）、
visibility_range（FlightHelmet）、volumetric_fog
（VolumetricFogExample.glb，ktx2 残余 blocked）。

本轮翻真 21 例（此前程序化代理 → 真加载）：
clustered_decals、deferred_rendering、clearcoat、
anisotropy、atmosphere、clustered_decal_maps、decal、
generate_custom_mesh、irradiance_volumes、lightmaps、
motion_blur、occlusion_culling、parallax_mapping、pccm、
pcss、post_processing、solari_reflections、
reflection_probes、solari、volumetric_fog、ssr；
相似度分变化见 SIMILARITY.md 协调收尾节。

### 原版程序化（28 例）

3d_scene、3d_shapes、3d_viewport_to_world、
animated_material、blend_modes、bloom_3d、blur、
camera_sub_view、fog、lines、mesh_ray_cast、
order_independent_transparency、orthographic、parenting、
pbr、rect_light、render_to_texture、shadow_biases、
shadow_caster_receiver、sheen_subsurface（本地多出例，
上游 refs 无此例）、spherical_area_lights、spotlight、
ssao、transmission、transparency_3d、two_passes、
vertex_colors、wireframe。上游场景即程序化几何/材质，
无外部资产被代理；机制面 blocked（后处理 pass、投影、
动画等）逐例登记在 .humanoc 头注，不计入资产 blocked。

### blocked（11 例，主形态）

- **ktx2**：auto_exposure（pisa skybox ktx2 + metering
  mask）、fog_volumes（bunny.ktx2 体素密度）、
  rotate_environment_map（pisa env ktx2）、scrolling_fog
  （fog_noise.ktx2 密度纹理）、skybox（Ryfjallet cubemap
  ktx2）、specular_tint（pisa env ktx2）。bob 无 ktx2 面
  （.ktx2 不 staging、.gitignore 覆盖，2026-12-31
  基础设施节登记）；画面以程序立面/均匀雾/椭球兔近似，
  不冒充真资产。
- **meshlet**：meshlet（bunny.meshlet_mesh + meshlet
  管线，程序椭球兔 stand-in）。
- **上游 glTF 未真加载（程序重建残余）**：
  light_probe_blending（two_rooms.glb 程序双房 +
  probe cubemap blocked）、mixed_lighting
  （MixedLightingExample.gltf 椅 bbox 内程序重建 +
  lightmap/模式 blocked）。
- **光纹理面缺失**：light_textures（torch_spotlight_
  texture.png 无 bob 光纹理面，gobo 网格物理近似）。
- **viewport 合成**：split_screen（真 Fox 加载存在
  ——mirror preset=gltf 先例——但四象限真狐需 viewport
  合成 blocked，平面剪影残余；2026-12-31 blocked
  登记修正 76e344e）。

wesl 类 blocked 主要在 shader/shader_advanced（C 线表），
3d 类内 wesl 残余（atmosphere 水面、clustered_decals
tag 等）登记在各例头注，主形态已按真计、不重复计数。

## B 线（gltf + animation）

占位：由 B 线负责填入。

## C 线逐例表（185 例）

### app（18 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| app_custom_loop | — | 无资产 | 程序化即原版形态 |
| app_drag_and_drop | — | 无资产 | 程序化即原版形态 |
| app_empty | — | 无资产 | 程序化即原版形态 |
| app_empty_defaults | — | 无资产 | 程序化即原版形态 |
| app_externally_driven_headless_renderer | 输出 screenshot png | 无资产 | 输出非资产 |
| app_headless | — | 无资产 | 程序化即原版形态 |
| app_headless_renderer | 输出 screenshot png | 无资产 | 输出非资产 |
| app_log_layers | — | 无资产 | 程序化即原版形态 |
| app_log_layers_ecs | — | 无资产 | 程序化即原版形态 |
| app_logs | — | 无资产 | 程序化即原版形态 |
| app_no_renderer | — | 无资产 | 程序化即原版形态 |
| app_plugin | — | 无资产 | 程序化即原版形态 |
| app_plugin_group | — | 无资产 | 程序化即原版形态 |
| app_render_recovery | — | 无资产 | 程序化即原版形态 |
| app_return_after_run | — | 无资产 | 程序化即原版形态 |
| app_settings | — | 无资产 | 程序化即原版形态 |
| app_thread_pool_resources | — | 无资产 | 程序化即原版形态 |
| app_without_winit | — | 无资产 | 程序化即原版形态 |

app 小计：无资产 18；

### asset（18 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| asset_alter_mesh | models/cube/cube.gltf | 真 | 共享色烘焙派生 cube_shared.gltf；alter 机制 diagram |
| asset_asset_decompression | data/compressed_image.png.gz（Sprite） | 排除 | 2D Sprite 排除；解压机制 diagram |
| asset_asset_loading | models/{torus,cube,sphere}/*.gltf | 真 | 共享色烘焙派生 *_shared.gltf |
| asset_asset_saving | art_project.png（Sprite） | 排除 | 2D 排除；保存机制 diagram |
| asset_asset_saving_with_subassets | — | 无资产 | 程序化即原版形态 |
| asset_asset_settings | bevy_pixel_dark*.png（Sprite×3） | 排除 | 2D 排除 |
| asset_compressed_image_saver | GroundSand005 COL/NRM/DISP jpg + ORM png（bevy_asset_files） | 真（部分） | ORM png 真采样；COL/NRM/DISP jpg host 图片格式 blocked；ktx2 保存 blocked |
| asset_custom_asset | data/simple_data.ron | blocked | bob 无数据资产面 |
| asset_custom_asset_loader | data/asset.custom | blocked | bob 无自定义 loader 面 |
| asset_custom_asset_reader | branding/icon.png（Sprite） | 排除 | 2D 排除；reader 机制 diagram |
| asset_embedded_asset | bevy_pixel_light.png（Sprite） | 排除 | 2D 排除；embedded 机制 diagram |
| asset_extra_source | bevy_pixel_light.png（Sprite） | 排除 | 2D 排除 |
| asset_generated_assets | — | 无资产 | 程序化即原版形态 |
| asset_hot_asset_reloading | models/torus/torus.gltf | 真 | 橙/ghost 派生变体；hot-reload 机制 blocked |
| asset_multi_asset_sync | GolfBall/alien/cakeBirthday/FlightHelmet/torus | 真 | 56 primitive 全真；sync 机制 diagram |
| asset_processing | embedded e.txt | blocked | bob 无 asset processing 面 |
| asset_repeated_texture | textures/fantasy_ui_borders/panel-border-010.png | 真 | 1-bit palette 无损转码 RGB8 派生；repeat/clamp 采样模式 diagram |
| asset_web_asset | 远程 bevy_bird_dark.png（Sprite） | 排除 | 2D 排除；web 加载 diagram |

asset 小计：无资产 2；排除 7；真 5；真（部分） 1；blocked 3；

### audio（8 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| audio_audio | Windless Slopes.ogg | blocked | bob 无音频面 |
| audio_audio_control | Windless Slopes.ogg | blocked | bob 无音频面 |
| audio_decodable | — | 无资产 | 程序化即原版形态 |
| audio_pitch | — | 无资产 | 程序化即原版形态 |
| audio_play_sound_effect | breakout_collision.ogg | blocked | bob 无音频面 |
| audio_soundtrack | 两首 ogg（CC0/CC-BY） | blocked | bob 无音频面 |
| audio_spatial_audio_2d | Windless Slopes.ogg | blocked | bob 无音频面 |
| audio_spatial_audio_3d | Windless Slopes.ogg | blocked | bob 无音频面 |

audio 小计：无资产 2；blocked 6；

### camera（10 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| camera_orbit | — | 无资产 | 程序化即原版形态 |
| custom_projection | — | 无资产 | 程序化即原版形态 |
| first_person_view_model | — | 无资产 | 程序化即原版形态 |
| free_camera_controller | — | 无资产 | 程序化即原版形态 |
| pan_camera_controller | branding/bevy_bird_dark.png（Sprite） | 排除 | 2D 排除 |
| pan_orbit_camera_cad | PlaneEngine/scene.gltf scale2 | 真 | 同上；env/SSAO blocked |
| pan_orbit_camera_custom_input_plugin | PlaneEngine/scene.gltf（host 场景） | 真 | anchor 标记 diagram |
| pan_orbit_camera_minimal | PlaneEngine/scene.gltf（bevy_asset_files） | 真 | 46 primitive；pisa ktx2 blocked；许可未核实登记 |
| pan_orbit_camera_ortho | PlaneEngine/scene.gltf ×27 | 真 | 同上；真 ortho 投影 blocked（长焦近似） |
| projection_zoom | models/animated/Fox.glb | 真 | bind pose；投影机制 diagram |

camera 小计：无资产 4；真 5；排除 1；

### ecs（35 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| ecs_callbacks | — | 无资产 | 程序化即原版形态 |
| ecs_change_detection | — | 无资产 | 程序化即原版形态 |
| ecs_component_hooks | — | 无资产 | 程序化即原版形态 |
| ecs_contiguous_query | — | 无资产 | 程序化即原版形态 |
| ecs_custom_executor | — | 无资产 | 程序化即原版形态 |
| ecs_custom_query_param | — | 无资产 | 程序化即原版形态 |
| ecs_custom_schedule | — | 无资产 | 程序化即原版形态 |
| ecs_delayed_commands | — | 无资产 | 程序化即原版形态 |
| ecs_dynamic | — | 无资产 | 程序化即原版形态 |
| ecs_ecs_guide | — | 无资产 | 程序化即原版形态 |
| ecs_entity_disabling | — | 无资产 | 程序化即原版形态 |
| ecs_error_handling | — | 无资产 | 程序化即原版形态 |
| ecs_extraction | — | 无资产 | 程序化即原版形态 |
| ecs_fallible_params | textures/simplespace/{ship_C,enemy_A}.png（Sprite） | 排除 | 2D 排除 |
| ecs_fixed_timestep | — | 无资产 | 程序化即原版形态 |
| ecs_generic_system | — | 无资产 | 程序化即原版形态 |
| ecs_hierarchy | branding/icon.png（Sprite） | 排除 | 2D 排除 |
| ecs_hotpatching_systems | — | 无资产 | 程序化即原版形态 |
| ecs_immutable_components | — | 无资产 | 程序化即原版形态 |
| ecs_iter_combinations | — | 无资产 | 程序化即原版形态 |
| ecs_message | — | 无资产 | 程序化即原版形态 |
| ecs_nondeterministic_system_order | — | 无资产 | 程序化即原版形态 |
| ecs_observer_propagation | — | 无资产 | 程序化即原版形态 |
| ecs_observers | — | 无资产 | 程序化即原版形态 |
| ecs_one_shot_systems | — | 无资产 | 程序化即原版形态 |
| ecs_parallel_query | branding/icon.png（Sprite） | 排除 | 2D 排除 |
| ecs_relationships | — | 无资产 | 程序化即原版形态 |
| ecs_removal_detection | branding/icon.png（Sprite） | 排除 | 2D 排除 |
| ecs_run_conditions | — | 无资产 | 程序化即原版形态 |
| ecs_startup_system | — | 无资产 | 程序化即原版形态 |
| ecs_state_scoped | — | 无资产 | 程序化即原版形态 |
| ecs_system_closure | — | 无资产 | 程序化即原版形态 |
| ecs_system_param | — | 无资产 | 程序化即原版形态 |
| ecs_system_piping | — | 无资产 | 程序化即原版形态 |
| ecs_system_stepping | — | 无资产 | 程序化即原版形态 |

ecs 小计：无资产 31；排除 4；

### gizmos（7 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| gizmos_3d_gizmos | — | 无资产 | 程序化即原版形态 |
| gizmos_anchored_text_gizmos | — | 无资产 | 程序化即原版形态 |
| gizmos_axes | — | 无资产 | 程序化即原版形态 |
| gizmos_light_gizmos | — | 无资产 | 程序化即原版形态 |
| gizmos_text_gizmos_3d | — | 无资产 | 程序化即原版形态 |
| gizmos_text_gizmos_font | — | 无资产 | 程序化即原版形态 |
| gizmos_transform_gizmo | — | 无资产 | 程序化即原版形态 |

gizmos 小计：无资产 7；

### input（13 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| input_char_input_events | — | 无资产 | 程序化即原版形态 |
| input_gamepad_input | — | 无资产 | 程序化即原版形态 |
| input_gamepad_input_events | — | 无资产 | 程序化即原版形态 |
| input_gamepad_rumble | — | 无资产 | 程序化即原版形态 |
| input_input_timestamps | — | 无资产 | 程序化即原版形态 |
| input_keyboard_input | — | 无资产 | 程序化即原版形态 |
| input_keyboard_input_events | — | 无资产 | 程序化即原版形态 |
| input_keyboard_modifiers | — | 无资产 | 程序化即原版形态 |
| input_mouse_grab | — | 无资产 | 程序化即原版形态 |
| input_mouse_input | — | 无资产 | 程序化即原版形态 |
| input_mouse_input_events | — | 无资产 | 程序化即原版形态 |
| input_touch_input | — | 无资产 | 程序化即原版形态 |
| input_touch_input_events | — | 无资产 | 程序化即原版形态 |

input 小计：无资产 13；

### math（5 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| math_bounding_2d | — | 无资产 | 程序化即原版形态 |
| math_cubic_splines | — | 无资产 | 程序化即原版形态 |
| math_custom_primitives | — | 无资产 | 程序化即原版形态 |
| math_random_sampling | — | 无资产 | 程序化即原版形态 |
| math_render_primitives | — | 无资产 | 程序化即原版形态 |

math 小计：无资产 5；

### movement（2 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| movement_physics_in_fixed_timestep | — | 无资产 | 程序化即原版形态 |
| movement_smooth_follow | — | 无资产 | 程序化即原版形态 |

movement 小计：无资产 2；

### picking（6 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| picking_custom_hit_data | — | 无资产 | 程序化即原版形态 |
| picking_debug_picking | — | 无资产 | 程序化即原版形态 |
| picking_dragdrop_picking | — | 无资产 | 程序化即原版形态 |
| picking_draggable_slider | — | 无资产 | 程序化即原版形态 |
| picking_mesh_picking | — | 无资产 | 程序化即原版形态 |
| picking_simple_picking | — | 无资产 | 程序化即原版形态 |

picking 小计：无资产 6；

### scene（2 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| scene_bsn | fonts/FiraSans-Bold.ttf | 排除 | UI/text 排除 |
| scene_world_serialization | FlightHelmet.gltf | 真 | .scn.ron 序列化 blocked |

scene 小计：真 1；排除 1；

### shader（14 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| shader_animate_shader | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_array_texture | textures/array_texture.png + .wesl | 真（纹理） | array texture 采样 blocked |
| shader_automatic_instancing | branding/icon.png + .wesl | 真（纹理） | .wesl blocked |
| shader_extended_material | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_extended_material_bindless | textures/uv_checker_bw.png + .wesl | 真（纹理） | .wesl blocked |
| shader_fallback_image | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_gpu_component_array_buffer | bevy_bird_dark.png + icon.png + .wesl | 真（纹理） | .wesl blocked |
| shader_gpu_readback | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_shader_defs | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_shader_material | branding/icon.png + .wesl | 真（纹理） | .wesl/custom material blocked；split-tile diagram 保留 |
| shader_shader_material_bindless | bevy_logo_dark/light.png + .wesl | 真（纹理） | .wesl/bindless blocked |
| shader_shader_material_screenspace_texture | FlightHelmet LensesMat OcclusionRoughMetal.png + .wesl | 真（纹理） | screenspace/.wesl blocked |
| shader_shader_prepass | branding/icon.png + .wesl | 真（纹理） | prepass/.wesl blocked |
| shader_storage_buffer | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |

shader 小计：真（纹理） 8；blocked 6；

### shader_advanced（13 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| shader_advanced_compute_mesh | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_advanced_custom_phase_item | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_advanced_custom_post_processing | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_advanced_custom_render_phase | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_advanced_custom_shader_instancing | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_advanced_custom_vertex_attribute | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_advanced_deferred_raymarch | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_advanced_fullscreen_material | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_advanced_manual_material | branding/icon.png + .wesl | 真（纹理） | 审计前既有真加载；manual material blocked |
| shader_advanced_mesh_shader_intro | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_advanced_render_depth_to_texture | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_advanced_specialized_mesh_pipeline | .wesl shader | blocked | bob 无 shader 面；diagram 编码机制 |
| shader_advanced_texture_binding_array | textures/rpg/tiles/generic-rpg-tile19.png（16 张之一）+ .wesl | 真（部分） | bob 单纹理面，其余 15 张 binding array blocked |

shader_advanced 小计：真（部分） 1；真（纹理） 1；blocked 11；

### showcase（8 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| showcase_alien_cake_addict | models/AlienCake/{tile,alien,cakeBirthday}.glb | 真 | 294 格×2+18+30 primitive；alien/cake diagram scale 2.4/2.2；UI/状态机 blocked |
| showcase_breakout | sounds/breakout_collision.ogg | blocked | bob 无音频面 |
| showcase_contributors | branding/icon.png Sprite + 字体 | 排除 | 2D/UI 排除 |
| showcase_desk_toy | branding/icon.png Sprite + 字体 | 排除 | 2D/UI 排除 |
| showcase_game_menu | icon + Game Icons UI png | 排除 | UI 排除 |
| showcase_loading_screen | Fox.glb + FlightHelmet.gltf | 真 | 两关并置（上游切换）；loading UI blocked |
| showcase_mines | textures/flag.png（ImageNode UI） | 排除 | UI 排除 |
| showcase_stepping | 字体 | 排除 | UI/text 排除 |

showcase 小计：排除 5；真 2；blocked 1；

### state（4 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| state_computed_states | branding/icon.png（Sprite） | 排除 | 2D 排除 |
| state_custom_transitions | branding/icon.png（Sprite） | 排除 | 2D 排除 |
| state_states | branding/icon.png（Sprite） | 排除 | 2D 排除 |
| state_sub_states | branding/icon.png（Sprite） | 排除 | 2D 排除 |

state 小计：排除 4；

### time（3 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| time_time | — | 无资产 | 程序化即原版形态 |
| time_timers | — | 无资产 | 程序化即原版形态 |
| time_virtual_time | branding/icon.png（Sprite） | 排除 | 2D 排除 |

time 小计：无资产 2；排除 1；

### transforms（5 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| transforms_3d_rotation | — | 无资产 | 程序化即原版形态 |
| transforms_align | models/ship/craft_speederD.gltf | 真 | 4 primitive；箭头 diagram |
| transforms_scale | — | 无资产 | 程序化即原版形态 |
| transforms_transform | — | 无资产 | 程序化即原版形态 |
| transforms_translation | — | 无资产 | 程序化即原版形态 |

transforms 小计：无资产 4；真 1；

### window（14 例）

| 例 | 上游资产 | 形态 | 残余 |
|---|---|---|---|
| window_clear_color | — | 无资产 | 程序化即原版形态 |
| window_custom_cursor_image | cursors/kenney_crosshairPack tilesheet | blocked | bob 无光标面 |
| window_framepace | — | 无资产 | 程序化即原版形态 |
| window_low_power | — | 无资产 | 程序化即原版形态 |
| window_monitor_info | — | 无资产 | 程序化即原版形态 |
| window_multi_window_text | — | 无资产 | 程序化即原版形态 |
| window_multiple_windows | models/torus/torus.gltf | 真 | 橙派生变体；多窗口 diagram |
| window_persisting_window_settings | — | 无资产 | 程序化即原版形态 |
| window_scale_factor_override | — | 无资产 | 程序化即原版形态 |
| window_screenshot | 输出 screenshot png | 无资产 | 输出非资产 |
| window_transparent_window | branding/icon.png（Sprite） | 排除 | 2D 排除 |
| window_window_drag_move | — | 无资产 | 程序化即原版形态 |
| window_window_resizing | — | 无资产 | 程序化即原版形态 |
| window_window_settings | branding/icon.png（Sprite） | 排除 | 2D 排除 |

window 小计：无资产 10；排除 2；真 1；blocked 1；
