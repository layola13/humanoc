# PC_FAST_BEVY_B — bevy 例子字母序后半（n–z）pc fast census

线：bevy pc fast 后半，2027-01-01。用户口径：bevy 所有例子支持
pc fast；**批量渲染丢 GitHub Action，本地只测特性拿几张，
通过后批量 Action**。本文件是 n–z 半区的本地特性抽样结果 +
通用卡点修复 + 全量 Action census 的范围清单；**未跑的例子
不冒充 pass**，全量逐例 pass/blocked 以 Action
`pc-fast-census` 的 shard TSV 为准（与前半线
docs/PC_FAST_BEVY_A.md 同标准）。

pc fast 帧非验收：不进 preview/画廊/相似度台账/verify；
bob traced 仍是唯一验收真相；下文 MAE/RMSE 是像素统计，
不是相似度分。本地 Vulkan 是 SwiftShader 软件 Vulkan
（`VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json`），
Action 上是 Mesa lavapipe 软件 Vulkan，均非真 GPU、无帧率宣称。

## 范围（以 examples 目录为准）

`examples/*/main.rt`、排除 `playcanvas_*`、首字母 ≥ n
（实际 o–z，无 n 开头例）：**111 例**。全量清单见文末；
Action 全量 census（309 例含 pc demos，16 分片）覆盖本
半区，也可用 `only_examples` 输入只跑 n–z。

## 本地特性抽样（10 例，854×480，fastpl 单帧）

抽样覆盖：正交相机、PBR 材质、多灯 spot、纹理、alpha
blend、体积雾、skybox 环境、顶点色、后处理、window 面。
命令：`ocaml tools/pc_fast_census.ml --out
build/pc-fast-bevy-b2 --only <10 例> --hb-cli build/hb_cli`
（共享 census 工具，pass = exit 0 + PPM 854×480 + 非平坦
lum_std≥1）。

首轮（旧 hb_gpu_probe 路由、emissive 通道落地前）1/10
pass；emissive 全链（5249673，他线）+ 本线通用修复
（下节）后 5/10；材质 cap/去重（8ea7833/b3ad1a9）与
texture 包面 s2（b24ef6d，他线）落地后在 b3ad1a9+
本线修复基线复跑全抽样：**现 7/10 pass**，余 3 例
blocked/fail 于通用墙（下表），非逐例问题。

| 例 | 特性 | 结果 | 卡点/量化 |
|---|---|---|---|
| orthographic | 正交相机+基础 mesh | pass | mean 40.6/41.3/39.6 lum_std 8.5；对 bob preview（mean 45.2/49.8/46.2）MAE 7.9/10.2/6.7 RMSE 18.5 |
| pbr | PBR 材质+emissive unlit 球 | pass（emissive 链+本线消费修后） | mean 63.2/54.6/43.4 lum_std 16.0；bob mean 99.1/93.2/77.5，MAE 39.2/40.9/36.8 RMSE 53.6（pc 帧偏暗） |
| spotlight | 16 spot 灯+73 part | pass（本线三修后） | mean 68.5/63.7/62.0 lum_std 14.1；bob mean 50.2/51.9/67.9，MAE 28.8/23.3/19.0 RMSE 32.0 |
| transparency_3d | alpha blend+emissive | pass（本线修后） | mean 27.8/35.2/30.4 lum_std 14.2；bob mean 43.2/67.2/49.4，MAE 16.4/33.0/19.0 RMSE 35.8 |
| volumetric_fog | fog 链 | pass | mean 143.6/140.4/130.1 lum_std 74.9；bob mean 78.9/72.3/67.0，MAE 107.9/110.6/105.5 RMSE 125.8——帧过亮洗白，fog 近似与 bob 体积光束差异登记，不冒充像 |
| texture | 纹理材质 | pass（texture s2 后） | mean 48.9/44.9/47.8 lum_std 14.2 buckets 8（纹理采样真实程度未逐图核，不冒充） |
| skybox | skybox 环境纹理 | fail 平坦帧 | exit 0 但 lum_std 0.0、mean 91.0/87.0/82.0 单色——backdrop 纹理未采样成像，census 平坦判据判 fail，登记不冒充 pass |
| vertex_colors | 顶点色+纹理面 | pass（texture s2 后） | mean 33.7/37.8/35.1 lum_std 14.9 buckets 6 |
| post_processing | 后处理+.gltf 资产 | blocked | 包面：part file is not a binary GLB: tt_plane |
| window_clear_color | window 面 | blocked | 包面：rig/clips have no gpu-scene package face（拒绝导出 bind pose） |

## 通用卡点修复（本线已落，非逐例特判）

1. **材质 cap**（抽样定位、他线已落 8ea7833/b3ad1a9）：
   gen.ml 每 part 盖一个材质，spotlight 73 part 只有少数
   种材质却撞 consumer 64 材质 uniform cap。本线本地
   export 精确去重验证可通后，他线以 distinct-set 去重
   + uniform array 64→512 落地，本线不重复提交。
2. **两位数灯索引解析**（`crates/hb_pc_fast/src/program.rt`）：
   `member_values` 的 light{i}_* 解析守卫要求 `_` 在
   bytes[6]，`light10_color` 起全部落空大声失败
   （spotlight 16 灯）。现按一位/两位数字+`_` 解析
   0..=15，与包灯 cap 对齐。
3. **hb_pc_fast emissive 真值消费**（同文件）：emissive
   通道落地（5249673）后 generic 路由仍喂黑
   （`material_emissive` 恒 0、intensity 恒 1）。现按
   scene_consume 同口径解析：颜色 sRGB 线性化、强度
   stated 胜/emissive-only 1/emission-only 底色发光/
   未声明恰 0。pbr mean 62.7→63.2、buckets 36→40。
4. **material_alphaDitherScale 注册**（同文件）：blend
   变体声明该 uniform、包无 alphaDither 面（上游默认
   null=off），transparency_3d 在此大声失败。注册
   identity 1.0 并具名，不静默零喂。

前半线已落的通用修复本半区同享：probe 自测 pin 更新、
GLB 缺 NORMAL 计算法线、reversed-order 批量判据
（docs/PC_FAST_BEVY_A.md）。

## blocked 分类（抽样 3 例，均为通用墙）

| 类别 | 抽样数 | 墙 | 解法方向（通用，非逐例） |
|---|---|---|---|
| skybox/backdrop 纹理成像 | 1 | 包面已通但帧平坦单色（lum_std 0） | hb_pc_fast backdrop/skybox 纹理采样真接（TEXCOORD_0 消费） |
| .gltf 文本资产 | 1 | 包只收 binary GLB，.gltf+外部 .bin 拒绝 | exporter 侧 .gltf→GLB 归一或 loader 收文本 glTF+bin |
| rig/clips 面 | 1 | 包无 rig/clips 面，拒绝导出 bind pose 冒充场景 | 包加 skeleton/clips 面或静态姿态具名降级（不冒充动画） |
| 帧偏暗/过亮 | pass 例普遍 | pbr/transparency 偏暗、volumetric_fog 过亮洗白（MAE 17–111） | 曝光/环境/fog 面校准归 hb_pc_fast 通用路线；调参终值只认 bob |

其余已知墙（抽样未覆盖、Action census 会逐例登记）：
clearcoat/sheen/subsurface/aniso/transmission/ior/
rough_tex/bump_tex/normal_tex 通道、fur/bind、相机
aperture/focus、灯数 >16、材质去重后仍 >64 种、
morph targets primitive、非 TRIANGLES mode。

## 全量批量（Action）

`.github/workflows/pc-fast-census.yml`（push
`crates/hb_pc_fast/**` 等路径自动触发本线提交的批量，
或 workflow_dispatch + `only_examples` 只跑 n–z，16 分片，
lavapipe 软件 Vulkan，shard TSV + 帧 artifact）：全量跑
含本半区 111 例；逐例 pass/blocked 清单以该 run artifact
为准回填本文件，不在本地全渲。本地抽样帧在
`build/pc-fast-bevy-b2/frames/`（不进仓）。

## n–z 范围清单（111 例，Action census 待逐例登记）

occlusion_culling order_independent_transparency orthographic pan_camera_controller
pan_orbit_camera_cad pan_orbit_camera_custom_input_plugin pan_orbit_camera_minimal
pan_orbit_camera_ortho parallax_mapping parenting part_transforms pbr pccm pcss
picking_custom_hit_data picking_debug_picking picking_dragdrop_picking picking_draggable_slider
picking_mesh_picking picking_simple_picking post_processing projection_zoom rect_light
reflection_probes render_to_texture rotate_environment_map scene_bsn scene_world_serialization
scrolling_fog shader_advanced_compute_mesh shader_advanced_custom_phase_item
shader_advanced_custom_post_processing shader_advanced_custom_render_phase
shader_advanced_custom_shader_instancing shader_advanced_custom_vertex_attribute
shader_advanced_deferred_raymarch shader_advanced_fullscreen_material
shader_advanced_manual_material shader_advanced_mesh_shader_intro
shader_advanced_render_depth_to_texture shader_advanced_specialized_mesh_pipeline
shader_advanced_texture_binding_array shader_animate_shader shader_array_texture
shader_automatic_instancing shader_extended_material shader_extended_material_bindless
shader_fallback_image shader_gpu_component_array_buffer shader_gpu_readback shader_shader_defs
shader_shader_material shader_shader_material_bindless shader_shader_material_screenspace_texture
shader_shader_prepass shader_storage_buffer shadow_biases shadow_caster_receiver sheen_subsurface
showcase_alien_cake_addict showcase_breakout showcase_contributors showcase_desk_toy
showcase_game_menu showcase_loading_screen showcase_mines showcase_stepping skybox solari
solari_reflections specular_tint spherical_area_lights split_screen spotlight ssao ssr
state_computed_states state_custom_transitions state_states state_sub_states texture time_time
time_timers time_virtual_time tonemapping transforms_3d_rotation transforms_align transforms_scale
transforms_transform transforms_translation transmission transparency_3d two_passes vertex_colors
visibility_range volumetric_fog window_clear_color window_custom_cursor_image window_framepace
window_low_power window_monitor_info window_multi_window_text window_multiple_windows
window_persisting_window_settings window_scale_factor_override window_screenshot
window_transparent_window window_window_drag_move window_window_resizing window_window_settings
wireframe
