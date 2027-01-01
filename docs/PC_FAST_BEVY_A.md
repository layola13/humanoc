# PC_FAST_BEVY_A — bevy 例子字母序前半（a–m）pc fast census

线：bevy pc fast 前半，2027-01-01。用户口径：bevy 所有例子支持
pc fast（275 例，恰 90 池 261±5 不变）；**批量渲染丢 GitHub
Action，本地只测特性拿几张，通过后批量 Action**。本文件是
a–m 半区的本地特性抽样结果 + 通用卡点修复 + 全量 Action
census 的范围清单；**未跑的例子不冒充 pass**，全量逐例
pass/blocked 以 Action `pc-fast-census` 的 shard TSV 为准。

pc fast 帧非验收：不进 preview/画廊/相似度台账/verify；
bob traced 仍是唯一验收真相；下文 MAE/RMSE 是像素统计，
不是相似度分。本地 Vulkan 是 SwiftShader 软件 Vulkan
（`VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json`），
Action 上是 Mesa lavapipe 软件 Vulkan，均非真 GPU、无帧率宣称。

## 范围（以 examples 目录为准）

`examples/*/main.rt`、排除 `playcanvas_*`、首字母 ≤ m
（数字开头计入 a 前）：**179 例**。其中 humanoc 自有附加例
13 个（clothing/cornell/eye/face_parts/fur/hair/human/
human_anim/human_expression/human_full/human_rig/human_skin/
human_white）不在 bevy 275 计数内，但同走 pc fast 通道、
一并 census，不静默剔除。n–z 半区 111 例归另一线。
全量清单见文末；Action 全量 census（308+ 例含 pc demos，
16 分片）覆盖本半区，也可用 `only_examples` 输入只跑 a–m。

## 本地特性抽样（12 例，854×480，fastpl 单帧）

抽样覆盖：基础 mesh/灯/相机、GLB 蒙皮真资产、纹理、广告牌、
bloom、贴花、fog、gizmo 线框、gltf 加载、多灯、morph、
meshlet 大几何。命令：
`ocaml tools/pc_fast_census.ml --out build/pc-fast-bevy-a
--only <12 例> --hb-cli build/hb_cli`（共享 census 工具，
pass = exit 0 + PPM 854×480 + 非平坦 lum_std≥1）。

首轮 1/12 pass。通用卡点修复（下节）后复跑受影响 4 例，
3 例转 pass：**抽样现 4/12 pass**，余 8 例 blocked 于
gpu-scene 包材质/资产面（通用墙，非逐例问题）。

| 例 | 特性 | 结果 | 卡点/量化 |
|---|---|---|---|
| 3d_scene | 基础 mesh/灯 | pass | mean 85.4/86.6/90.0 lum_std 68.2；对 bob preview MAE 54.3/54.7/56.2 RMSE 57.6（bob mean 139.6/141.1/146.0，pc 帧系统性偏暗） |
| animated_mesh | GLB 蒙皮 Fox | pass（修后） | 首轮 probe 拒缺 NORMAL；修后 mean 6.7/8.8/5.6，MAE 68.7/109.6/51.2 RMSE 85.9——轮廓/构图对，但近黑：GLB 纹理材质未消费、包材质为纯色、背景未带入（残余登记） |
| gizmos_3d_gizmos | gizmo 线框 | pass（修后） | 首轮 reversed-order 校验 6/1639680 字节差判死；修后 mean 35.9/37.3/36.5，MAE 22.8/23.3/21.8 RMSE 53.5 |
| meshlet | 大几何 66774 verts | pass（修后） | 首轮 reversed-order 3 字节差判死；修后 mean 31.4/30.9/30.4，MAE 72.1/78.2/78.5 RMSE 95.9（偏暗同上） |
| billboard | 纹理卡 | blocked | 包面：`material channel has no Extract face: texture: card_r0_0` |
| clustered_decals | 贴花纹理 | blocked | 包面 texture: decal_a_patch |
| asset_repeated_texture | 重复纹理 | blocked | 包面 texture: cube_repeat（首轮另有 hb_cli 并发替换竞态 127，复跑确认真卡点为 texture） |
| bloom_3d | emissive+bloom | blocked | 包面 emissive: s_m5_m4 |
| fog | emissive+fog | blocked | 包面 emissive: orb（fogSigma 链未及验证） |
| lighting | 多灯+emissive | blocked | 包面 emissive: logo_plate |
| gltf_load_gltf | .gltf 文本资产 | blocked | 包面：part file is not a binary GLB: hose |
| morph_targets | .gltf+morph | blocked | 包面：part file is not a binary GLB: main |

## 通用卡点修复（本线已落，非逐例特判）

1. **probe 启动自测过期（全例卡死）**：struct lowering
   （b52527a）后 clustered FS 已整段 lower（10213 words），
   `spirv_lit_gate_selftest` 仍期望 blocked naming
   type 'struct'，`hb_gpu_probe` 每次启动自测失败 →
   所有 pc fast 例在 probe 启动即死。已按实测更新 pin：
   clustered FS (10213,50,0,2,1,2,2,3)、gated 模块
   15→16（总 words 35207→45420）、link pair 6→7
   （clustered shape 实测 pin）、lit_draw pair 数 6→7。
   probe 自测 901 checks 全绿。
2. **GLB 缺 NORMAL**（`scene_glb.rt`）：NORMAL 缺失是合法
   glTF（Fox 等 flat 资产）；原 loader 硬拒。现按三角形
   面积加权计算平滑法线，并在 unconsumed_attributes
   登记 `NORMAL absent: computed`（计算着色具名，不冒充
   资产法线）；退化三角形零法线仍由下游校验大声拒绝。
3. **reversed-order 校验过严**（`package_frame.rt`）：
   共面/z-fight 边缘像素的胜者合法地顺序相关（gizmos
   6 字节、meshlet 3 字节 / 1639680）；原字节全等判据
   把真场景判死。现仅批量差异 >0.1% 字节判死（画家
   顺序/depth 关闭的量级），diff 数两种情况都打印。

## blocked 分类（抽样 8 例，均为通用墙）

| 类别 | 抽样数 | 墙 | 解法方向（通用，非逐例） |
|---|---|---|---|
| 包材质 texture 面 | 3 | gpu-scene/2 `ExtractedMaterial` 无 texture 通道，exporter 大声拒绝 | 包加 texture 通道 + 纹理资产随包 + probe/hb_pc_fast 采样（TEXCOORD_0 消费） |
| 包材质 emissive 面 | 3 | 同上无 emissive/emission 通道 | 包加 emissive 通道 + fragment emissive 项（bloom 后处理另计） |
| .gltf 文本资产 | 2 | 包只收 binary GLB，.gltf+外部 .bin 拒绝 | exporter 侧 .gltf→GLB 归一或 loader 收文本 glTF+bin |
| 帧偏暗/背景 | pass 例普遍 | pc 帧 mean 系统性低于 bob（MAE 23–78），animated_mesh 近黑 | 曝光/环境/背景面校准归 hb_pc_fast 通用路线；调参终值只认 bob |

texture 线跟进（2027-01-01，上表为抽样时点记录不改）：
包材质 texture 面与 .gltf 文本资产两堵墙已接通全链
（Extract→包→consumer→采样含 GLB baseColorTexture；
.gltf exporter 归一 GLB）。本地复抽 SwiftShader
854x480：billboard pass（draws21 textured18uv
mean26/26/21，alpha cutout 成立）、gltf_load_gltf
pass（draws6 textured6uv glb_material6 mean40/40/42，
FlightHelmet 归一 7159660B；normal/metallicRoughness/
occlusion 图计数未消费）、animated_mesh pass
（draws2 textured1uv mean5/5/2，Fox 纹理可见，
近黑残余为曝光/灯校准+env IBL）、
asset_repeated_texture pass（boxed3 mean41/41/41）。
clustered_decals/morph_targets 未本地复抽（morph
primitive 仍为独立墙）；全量以 Action census 为准。

其余已知墙（抽样未覆盖、Action census 会逐例登记）：
clearcoat/sheen/subsurface/aniso/transmission/ior/
rough_tex/bump_tex/normal_tex 通道、fur/bind/rig/clips、
相机 aperture/focus、morph targets primitive、非
TRIANGLES mode、probe 每调用全量自测的批量成本。

## 全量批量（Action）

`.github/workflows/pc-fast-census.yml`（workflow_dispatch，
16 分片，lavapipe 软件 Vulkan，shard TSV + 帧 artifact）：
全量跑含本半区 179 例；逐例 pass/blocked 清单以该 run
artifact 为准回填本文件，不在本地全渲。本地抽样帧在
`build/pc-fast-bevy-a{,2}/frames/`（不进仓）。

## a–m 范围清单（179 例，Action census 待逐例登记）

3d_scene 3d_shapes 3d_viewport_to_world animated_material animated_mesh animated_mesh_control 
animated_mesh_events animated_transform animation_events animation_masks anisotropy anti_aliasing 
app_custom_loop app_drag_and_drop app_empty app_empty_defaults 
app_externally_driven_headless_renderer app_headless app_headless_renderer app_log_layers 
app_log_layers_ecs app_logs app_no_renderer app_plugin app_plugin_group app_render_recovery 
app_return_after_run app_settings app_thread_pool_resources app_without_winit asset_alter_mesh 
asset_asset_decompression asset_asset_loading asset_asset_processing asset_asset_saving 
asset_asset_saving_with_subassets asset_asset_settings asset_compressed_image_saver 
asset_custom_asset asset_custom_asset_loader asset_custom_asset_reader asset_embedded_asset 
asset_extra_source asset_generated_assets asset_hot_asset_reloading asset_multi_asset_sync 
asset_repeated_texture asset_web_asset atmosphere atmospheric_fog audio_audio audio_audio_control 
audio_decodable audio_pitch audio_play_sound_effect audio_soundtrack audio_spatial_audio_2d 
audio_spatial_audio_3d auto_exposure billboard blend_graph blend_modes bloom_3d blur camera_orbit 
camera_sub_view clearcoat clothing clustered_decal_maps clustered_decals color_animation 
color_grading contact_shadows cornell custom_projection custom_skinned_mesh decal 
deferred_rendering depth_of_field eased_motion easing_functions ecs_callbacks ecs_change_detection 
ecs_component_hooks ecs_contiguous_query ecs_custom_executor ecs_custom_query_param 
ecs_custom_schedule ecs_delayed_commands ecs_dynamic ecs_ecs_guide ecs_entity_disabling 
ecs_error_handling ecs_extraction ecs_fallible_params ecs_fixed_timestep ecs_generic_system 
ecs_hierarchy ecs_hotpatching_systems ecs_immutable_components ecs_iter_combinations ecs_message 
ecs_nondeterministic_system_order ecs_observer_propagation ecs_observers ecs_one_shot_systems 
ecs_parallel_query ecs_relationships ecs_removal_detection ecs_run_conditions ecs_startup_system 
ecs_state_scoped ecs_system_closure ecs_system_param ecs_system_piping ecs_system_stepping eye 
face_parts first_person_view_model fog fog_volumes free_camera_controller fur generate_custom_mesh 
gizmos_3d_gizmos gizmos_anchored_text_gizmos gizmos_axes gizmos_light_gizmos gizmos_text_gizmos_3d 
gizmos_text_gizmos_font gizmos_transform_gizmo gltf_custom_gltf_vertex_attribute 
gltf_edit_material_on_gltf gltf_gltf_extension_blend_graph gltf_gltf_skinned_mesh gltf_load_gltf 
gltf_load_gltf_extras gltf_query_gltf_primitives gltf_update_gltf_scene hair human human_anim 
human_expression human_full human_rig human_skin human_white input_char_input_events 
input_gamepad_input input_gamepad_input_events input_gamepad_rumble input_input_timestamps 
input_keyboard_input input_keyboard_input_events input_keyboard_modifiers input_mouse_grab 
input_mouse_input input_mouse_input_events input_touch_input input_touch_input_events 
irradiance_volumes light_probe_blending light_textures lighting lightmaps lines math_bounding_2d 
math_cubic_splines math_custom_primitives math_random_sampling math_render_primitives mesh_ray_cast 
meshlet mirror mixed_lighting morph_targets motion_blur movement_physics_in_fixed_timestep 
movement_smooth_follow
