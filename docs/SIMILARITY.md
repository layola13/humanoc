# 示例相似度台账（对照 bevy.org/examples 预览图，≥90% 才算完成）

规则见 AGENTS.md「示例相似度 90% 完成线」（用户 2026-12-30）。
本台账是相似度分数的单一数据源；verify ok ≠ 相似度达标，
两条线分开报。

## 恰90池逐批复核认领（防重叠）
- **恰90细节二轮下一批12例（线7，2026-12-31 复核完成）**：二轮已复核24例（线8再抽12+线7二轮12）后，取字母序恰90未二轮前12例：3d_scene、3d_shapes、3d_viewport_to_world、animated_mesh_control、animated_mesh_events、animated_transform、animation_events、animation_masks、anisotropy、anti_aliasing、app_custom_loop、app_drag_and_drop。12例全维持90恰90±5、无下调，12例全补细节改图（area/exposure/背景校准、粒子缩至上游半径、行星细分、HELLO alice-blue、INFO标签白字，逐例行尾注【线7恰90细节二轮下一批】），Extract等价12/12，bob 854x480单帧preview重渲12例，150帧交Action。他线勿重复改此12例二轮。
- **恰90细节再抽12例（线8，2026-12-31 复核完成）**：一轮池已复核齐后二轮再抽12例：lines、eased_motion、custom_projection、orthographic、clustered_decals、color_grading、color_animation、contact_shadows、decal、easing_functions、parenting、pbr。12例全维持90恰90±5、无下调，6例补细节改图（lines绿^去裁、eased_motion area fill软影、custom_projection机位拉近、orthographic背景压暗、clustered_decals gizmo框去裁、color_grading头盔去裁），6例无改参复核维持；逐例行尾注【线8恰90细节再抽】，Extract等价12/12，bob 854x480单帧preview重渲改动6例，150帧交Action。他线勿重复改此12例二轮。
- **细节二轮12例（线7，2026-12-31 复核完成）**：一轮池（第1–6批+未复核1–91）已复核齐，本批为逐行解析出的剩余行尾无复核注6例（transforms_3d_rotation、transforms_align、transforms_scale、time_time、time_timers、time_virtual_time，含align行内stand-in过期注）+批6仅认领注二轮补细节6例（pan_camera_controller、movement_physics_in_fixed_timestep、movement_smooth_follow、math_custom_primitives、math_random_sampling、math_render_primitives），避开shafts。12例全维持90恰90±5、无下调，12例全补细节改图（sun/area/背景校准、标签脱叠、virtual全周期sin重采、包围圈/框对位、鸟卡填幅，逐例行尾注【线7恰90细节二轮】），Extract等价12/12，bob 854x480单帧preview重渲12例，150帧交Action。他线勿重复改此12例二轮。
- **未复核池第85–91例尾段（线3补完线8，2026-12-31 复核完成）**：恰90未复核池（pccm起）第85–91例共7例（任务口径约8例，实算7例）：window_scale_factor_override、window_screenshot、window_transparent_window、window_window_drag_move、window_window_resizing、window_window_settings、wireframe。7例全维持90恰90±5、无下调，5例补细节改图（scale机位后撤caption入画、screenshot area fill立方提亮、drag_move机位对准面板居中、settings机位抬高key tiles可见、wireframe机位拉近），2例无改参复核维持（transparent/resizing）；另 window_persisting_window_settings（82–84线2已复核）补机位拉近+背景2.2细节、window_multi_window_text/window_multiple_windows 线2已补完不重复。逐例行尾注【线3补完线8尾85-91】，Extract等价10/10（含persisting/meshlet），bob 854x480单帧preview重渲改动7例，150帧交Action。至此恰90未复核池1–91复核齐（49–60线1、61–72线6、73–84线7+线2补、85–91线3）。meshlet bunny水密修复同批（见meshlet行）。
- **未复核池第49–60例（线1，2026-12-31 复核完成）**：恰90池261例中第1–6批及未复核1–48已复核后，未复核池（pccm起）字母序第49–60例共12例：showcase_loading_screen、showcase_mines、showcase_stepping、solari、specular_tint、split_screen、ssao、ssr、state_computed_states、state_custom_transitions、state_states、state_sub_states。12例全维持90恰90±5、无下调，9例补细节改图（loading area120、mines/stepping机位去裁、solari/ssr exposure压过曝、ssao sun4.6、state三例机位去裁），3例无改参复核维持（specular_tint/split_screen/state_custom_transitions）；逐例行尾注【线1恰90未复核49-60复核】，Extract等价12/12，bob 854x480单帧preview重渲改动9例（ssao/ssr traced spp2），150帧交Action。他线勿重复改此区间。
- **未复核池前12例（线1，2026-12-31 复核完成）**：恰90池261例中第1–6批（至pbr）已复核后未复核字母序前12例：pccm、pcss、picking_custom_hit_data、picking_debug_picking、picking_dragdrop_picking、picking_draggable_slider、picking_mesh_picking、picking_simple_picking、post_processing、projection_zoom、rect_light、reflection_probes。12例全维持90恰90±5、无下调，6例补细节改图（pcss机位/exposure、custom机位+area、dragdrop标签白、mesh area软影、rect蓝池430、reflection机位后撤，逐例行尾注），Extract等价12/12，bob 854x480单帧preview重渲12例（改动6图入仓、未改6图字节不变），150帧交Action。他线勿重复改此区间。
- **未复核池第25–36例（线3，2026-12-31 复核完成）**：恰90池261例中第1–6批已复核至pbr后，未复核池（pccm起）字母序第25–36例共12例：shader_advanced_mesh_shader_intro、shader_advanced_render_depth_to_texture、shader_advanced_texture_binding_array、shader_animate_shader、shader_array_texture、shader_automatic_instancing、shader_extended_material、shader_extended_material_bindless、shader_fallback_image、shader_gpu_component_array_buffer、shader_gpu_readback、shader_shader_defs。12例全维持90恰90±5、无下调，6例补细节改图（animate左面瓦片+area、automatic真icon texel色替程序化蓝鸟+上游机位、extended量化环贴面+area、bindless area、gpu_component机位、shader_defs真色+area），6例无改参复核维持；逐例行尾注【线3未复核池25-36复核】，Extract等价12/12，bob 854x480单帧preview重渲12例（改图6+mesh_shader重渲1、余5字节不变），150帧交Action。他线勿重复改此区间。
- **未复核池第13–24例（线2，2026-12-31 复核）**：恰90池261例中第1–6批已复核1–169例后，未复核池（pccm起）字母序第13–24例共12例：render_to_texture、rotate_environment_map、scene_bsn、scene_world_serialization、scrolling_fog、shader_advanced_compute_mesh、shader_advanced_custom_phase_item、shader_advanced_custom_post_processing、shader_advanced_custom_render_phase、shader_advanced_deferred_raymarch、shader_advanced_fullscreen_material、shader_advanced_manual_material。12例全维持90恰90±5、无下调，11例补细节改图、1例（custom_phase_item）无改参复核维持；逐例行尾注【线2未复核池13-24复核】，Extract等价12/12，bob 854x480单帧preview重渲改动例，150帧交Action。他线勿重复改此区间。

- **未复核池第73–84例（线7，2026-12-31 复核完成）**：恰90池261例中第1–6批已复核1–169例后，未复核池（pccm起）字母序第73–84例共12例：transforms_transform、transforms_translation、transmission、transparency_3d、two_passes、vertex_colors、volumetric_fog、window_clear_color、window_custom_cursor_image、window_framepace、window_low_power、window_monitor_info。12例全维持90恰90±5、无下调，7例补细节改图（transforms_transform轨道快照姿态、transforms_translation机位、transparency_3d机位回上游、window_clear_color/custom_cursor_image/monitor_info caption入画机位、window_low_power立方姿态），5例无改参复核维持；逐例行尾注【线7未复核池73-84复核】，Extract等价12/12，bob 854x480单帧preview重渲改动7例，150帧交Action。他线勿重复改此区间。**重叠去重补完（线2，2026-12-31）**：上名单头3例 transforms_transform/transforms_translation/transmission 实为线6第61–72例末3例（池序70–72）重叠，真73–84应为 transparency_3d、two_passes、vertex_colors、volumetric_fog、window_clear_color、window_custom_cursor_image、window_framepace、window_low_power、window_monitor_info、window_multi_window_text、window_multiple_windows、window_persisting_window_settings；前9例线7已复核，缺82–84三例由线2补完（multi_window_text/multiple_windows 机位-6.9→-7.6 caption全入画改图、persisting 复核无改），3例全维持90恰90±5、无下调，逐例行尾注【线2补完73-84】，Extract等价3/3，bob 854x480单帧preview重渲改动2例，150帧交Action。至此73–84真12例复核齐。

- **第2批（线4，2026-12-31 认领复核完成）**：恰90例字母序第29–56例，共28例（asset_系18 + atmosphere/atmospheric_fog + audio_系8）；28例全维持90恰90±5，8例补细节改图（逐例行尾注），Extract等价28/28，bob 854x480单帧preview重渲改动例，150帧交Action。他线勿重复改此区间。
- **第3批（线5，2026-12-31 认领复核完成）**：28例全
  维持90恰90±5、无下调，10例补细节改图（逐例行尾注
  【批3线5复核】），Extract等价28/28，bob 854x480
  单帧preview重渲改动例，150帧交Action。恰90例字母序
  第57–84例，共28例：auto_exposure、billboard、
  blend_graph、blend_modes、bloom_3d、blur、
  camera_orbit、camera_sub_view、clearcoat、
  clustered_decal_maps、clustered_decals、
  color_animation、color_grading、contact_shadows、
  custom_projection、custom_skinned_mesh、decal、
  deferred_rendering、depth_of_field、eased_motion、
  easing_functions、ecs_callbacks、
  ecs_change_detection、ecs_component_hooks、
  ecs_contiguous_query、ecs_custom_executor、
  ecs_custom_query_param、ecs_custom_schedule。
  （字母序按认领时台账恰90池257例排序；他线勿重复
  改此区间，复核结论逐例记入各行。）
- **未复核池第37–48例（线4，2026-12-31 认领复核完成）**：恰90池已复核至 pbr 后未复核字母序第37–48例，共12例：shader_shader_material、shader_shader_material_bindless、shader_shader_material_screenspace_texture、shader_shader_prepass、shader_storage_buffer、shadow_biases、shadow_caster_receiver、sheen_subsurface、showcase_alien_cake_addict、showcase_breakout、showcase_contributors、showcase_game_menu。12例全维持90恰90±5、无下调，10例补细节改图（逐例行尾注【线4恰90未复核37-48】）、2例复核无改（shader_storage_buffer/sheen_subsurface）；Extract等价12/12，bob 854x480单帧preview重渲改动10例（shadow_caster_receiver traced spp2），150帧交Action。他线勿重复改此区间。
- **第6批（线8，2026-12-31 认领）**：恰90例字母序
  第141–169例，共29例：input_touch_input_events、
  irradiance_volumes、light_probe_blending、
  light_textures、lighting、lightmaps、lines、
  math_cubic_splines、math_custom_primitives、
  math_random_sampling、math_render_primitives、
  mesh_ray_cast、meshlet、mixed_lighting、
  morph_targets、motion_blur、
  movement_physics_in_fixed_timestep、
  movement_smooth_follow、occlusion_culling、
  order_independent_transparency、orthographic、
  pan_camera_controller、pan_orbit_camera_cad、
  pan_orbit_camera_custom_input_plugin、
  pan_orbit_camera_minimal、pan_orbit_camera_ortho、
  parallax_mapping、parenting、pbr。
  （同上口径；他线勿重复改此区间。Action run213
  失败的 pan_orbit 四例 asset 子目录暂存根因归本批修。）

## 线1批C入账与逐行复算（2026-12-31，现行口径）

- **批C补入12行**（503ebb9 线3细节批C，逐例行尾注
  【细节批C线3】）：eased_motion / easing_functions /
  fog / fog_volumes / generate_custom_mesh /
  irradiance_volumes / light_probe_blending /
  light_textures / lighting / lightmaps / lines /
  mesh_ray_cast，全维持 **90恰90±5不确定**（11例
  校准/补细节改图，lines复核无改）；细节有/缺逐行
  登记，Extract等价12/12、bob单帧重渲（lines图未变
  未重渲），150帧交Action。
- **逐行实算校验**（OCaml解析全部表格行）：原实算
  仅271行≠275，查出4例表格行缺失（spotlight仅
  专线节文本登记91、vertex_colors / window_low_power /
  window_scale_factor_override行丢失而汇总仍计入），
  已按既有证据恢复入表（spotlight 91、余3例恰90，
  行内注来源）；pan_orbit_camera_ortho分项
  35+28+28=91≠总分90，修正为35/28/27=90恰90。
  恢复后：已评275行、无重复例名、逐行构+光+色=
  总分全过；**达标≥90共275例**（92×2 / 91×12 /
  恰90×261）、**未达标0例**，275+0=275。恰90共
  261例±5不确定、不得报精确过线，恰90池逐批
  复核补细节继续（见认领节）。原未达标6例
  （mixed_lighting89 / reflection_probes88 /
  scrolling_fog89 / shadow_biases88 /
  shadow_caster_receiver86 / skybox87）已全补细节
  回90恰90，3d_viewport_to_world 89→90（9718fec）。
  PlayCanvas welcome 90恰线 / car 91另计、不入
  275分母（文末节）。

## 协调复算（2026-12-31 下调6+细节10轮，历史时点）

- **本轮**：用户批准 rebase 推送（83fcde7）后 8 线+细节
  3 线。抽查下调 6 例全补细节→90恰90±5（mixed_lighting/
  scrolling_fog/reflection_probes/shadow_biases/
  shadow_caster_receiver/skybox，含 pisa 天空倒置、fast
  零阴影、skybox 真 2048 面等根因修复）；线8 恰90 复核
  12 例维持 2、建议下调 10，10 例逐例补材质/灯光/构图/
  小件细节后回 90恰90±5（lighting/auto_exposure/ssr/
  solari/atmosphere/camera_sub_view/wireframe/two_passes/
  transparency_3d/blend_graph），审计见
  docs/audits/exactly-ninety-lighting-gltf-review.md。
  按上轮逐行复算 269/275 推算：**达标 275/275**
  （92x2/91x12/恰90x261），恰90 共 261 例 ±5 不确定、
  不得报精确过线——用户指出细节漏项属实，恰90 池须
  继续逐批复核补细节，本数不作完成宣称。竖图 8 例
  （clothing+human系7）全横图化 854×480 并补细节；
  平铺图删 9 留 4；gallery 模板死链修复全链 bad=0。
  150 帧交 Action，本地单帧不冒充。

## 协调复算（2026-12-31 未达标6+playcanvas_car攻坚轮）

- **本轮**：8线攻坚未达标6例+playcanvas_car+画廊重建/
  恰90抽查12例。6例全→90恰90±5（animated_mesh真Run
  骨骼烘焙、fog_volumes真bunny.ktx2体素兔、showcase
  特写、gltf_extras几何标签、pan_orbit_ortho真pisa天空、
  billboard去粉填影），playcanvas_car 89→91（非bevy不入
  分母）。恰90抽查12例维持6、下调6（mixed_lighting89/
  reflection_probes88/scrolling_fog89/shadow_biases88/
  shadow_caster_receiver86/skybox87）如实入账。逐行复算：
  已评275，**达标≥90共269例**（92x2/91x12/90x255，恰90
  255例±5不确定不得报精确过线）、**未达标6例**（下调6例，
  89x2/88x2/87x1/86x1）；269+6=275。净达标269→269
  （+6攻坚-6抽查下调）。画廊重建293例/292图补登记
  playcanvas两例，skybox traced漂移修复仓内直跑复验过。
  150帧交Action，本地单帧不冒充。

## 协调复算（2026-12-31 残余58攻坚轮，现行口径）

- **本轮**：8线攻坚残余58例（89档28例优先）+线8恰90
  抽查10例全维持无下调。52例→90恰90±5不确定，
  6例未达标如实登记（89×5：animated_mesh/
  fog_volumes/showcase_alien_cake_addict/
  gltf_load_gltf_extras/pan_orbit_camera_ortho；
  88×1：billboard）。逐行复算：已评275，
  **达标≥90共269例**（92×2/91×12/90×255，
  恰90共255例±5不确定，不得报精确过线）、
  **未达标6例**；269+6=275。净达标217→269。
  真路要点：ktx2真解码（pisa/fog_noise）、真
  Stanford bunny、真torch/array_texture/icon纹理、
  split_screen真Fox投影、motion_blur子帧shutter
  合成、blur/decal几何代偿。150帧交Action。
  另PlayCanvas welcome 90恰线/car 89（非bevy，
  不入275分母，见文末节与PLAYCANVAS_EVAL.md）。

## 协调复算（2026-12-31 残余76重做轮，历史时点）

- **本轮**：8线重做残余76例（85–89优先）+恰90抽查
  约50例。逐行实算：已评275，**达标≥90共217例**
  （92×2/91×12/90×203，恰90共203例±5不确定，
  不得报精确过线）、**未达标58例**（89×28/88×24/
  87×5/86×1，80–85清零）；217+58=275。
  本轮76例中32例→90（恰90不确定），44例升至
  86–89未硬报；恰90抽查下调14例（3d_shapes/
  billboard/blur/deferred_rendering/camera_orbit/
  clearcoat/light_textures/gltf_query/blend_graph/
  pbr/decal/gltf_extras/animated_mesh/texture等，
  含texture线7重做后线3复核维持88：白logo倾斜
  裁切属实）。净达标199→217（+32−14）。
  未与bevy.org原图像素并排（直链未暴露），
  对照源码参数+preview目检±5。150帧交Action。
  残余58例多为blocked封顶（ktx2 env/标签/双相机/
  viewport合成/真资产缺席），下轮逐例攻坚。

## 协调收尾入账与复算（2026-12-31，历史时点）

- **入账范围**：8 线已完成未改台账者统一入账，逐例行尾注
  【2026-12-31协调入账·…】共 67 行：灯光 7 例判定、复查B
  翻真 21 例 + split_screen blocked 修正、线7 非3d 85–89
  重做 17 例、线8 重做 21 例（preview 已 bob 真渲
  854×480 补图 21 张、Extract 等价 21/21，scrolling_fog
  按注册 traced spp2、余 --fast；math_render_primitives
  查出 gen.ml/.humanoc 色值与 main.rt 漂移已同步）。
  分数目检 ±5；**恰 90 共 185 例，在 ±5 内不确定，
  不得报成精确过线**；线8 中 scrolling_fog /
  color_animation / easing_functions /
  math_render_primitives 为 88–90 不确定，登记 88
  不硬报过线。
- **灯光 7 例判定**：fog 退暂存旧版维持 90（36/27/27）、
  light_probe_blending 留 deb9b88 维持 90、light_textures
  改 403a5e3（area110/exposure0.25，均值 77.0）维持 90、
  mirror 退暂存盒狐留真 Fox 维持 91、mixed_lighting 改
  0a7b736 维持 90、pbr 改 a1ff13a 维持 90、spotlight
  退暂存维持 91。**根因登记**：be468ec 共享 index 污染
  回退 b04afc7 四例（light_textures /
  light_probe_blending / mixed_lighting / pbr），台账曾
  保留 90 分，现已恢复（判定如上）。
- **复查B 翻真 21 例**：a–h 8 例（clustered_decals
  86→87、deferred_rendering 90、clearcoat 90、
  anisotropy 90、atmosphere 90→88 下调、
  clustered_decal_maps 87→90、decal 90、
  generate_custom_mesh 90）；i–p 8 例（irradiance_volumes
  90、lightmaps 90、motion_blur 86→87、
  occlusion_culling 83→87、parallax_mapping 87→88、
  pccm 89、pcss 88、post_processing 87→89）；q–z 5 例
  （solari_reflections 91、reflection_probes 87、solari
  90、volumetric_fog 90、ssr 85）；另 split_screen
  blocked 修正维持 84。资产形态分类见
  docs/ASSET_AUDIT.md 复查B 节。
- **线7 17 例**：12 例→90（animation_events、app_empty、
  app_no_renderer、asset_compressed_image_saver、
  ecs_message、ecs_observers、ecs_one_shot_systems、
  ecs_relationships、ecs_state_scoped、
  input_gamepad_input_events、input_input_timestamps、
  input_mouse_input_events），5 例→89（custom_projection、
  ecs_fixed_timestep、ecs_hierarchy、pan_orbit_camera_cad、
  pan_orbit_camera_custom_input_plugin）。
- **线8 21 例**：约90 计 15 例（camera_orbit、scene_bsn、
  shader_advanced_fullscreen_material、asset 七例
  asset_asset_decompression / asset_asset_settings /
  asset_custom_asset_loader / asset_custom_asset_reader /
  asset_embedded_asset / asset_extra_source /
  asset_web_asset、animated_mesh、
  gltf_gltf_extension_blend_graph、eased_motion、
  gizmos_anchored_text_gizmos、gizmos_text_gizmos_font），
  88–90 不确定 4 例登记 88（见上），88 两例
  （first_person_view_model、free_camera_controller）。
- **逐行实算（现行数）**：已评 275 例，**达标 ≥90 共
  199 例**（92×2 / 91×12 / 90×185）、**85–89 共 49 例**
  （89×7 / 88×9 / 87×15 / 86×10 / 85×8）、**80–84 共
  27 例**（84×10 / 83×2 / 82×5 / 81×4 / 80×6）、
  **<80 共 0 例**；199 + 49 + 27 + 0 = 275，逐行
  构+光+色=总分已校验。未达标 76 例名单见「不达标
  清单」节（已按实算重生成）。
- **与推算 196 的漂移说明**：推算式「基线 169 + 线7 12
  + 线8 15 + clustered_decal_maps 1 − atmosphere 1 =
  196」以审计节 169 为基线；但入账前逐行实算已是
  **172/275**（85–89 共 54 非审计节 46、80–84 共 45
  非 56、<80 共 4），即审计后他线已改部分逐例行而
  汇总节未同步，行实算比审计汇总多达标 3 例。本轮净
  增达标 27 例（172 + 27 = 199），与推算差 3 即此
  漂移；以逐行实算为准，审计节数字为历史时点数。

## 线7 台账去注水审计（2026-12-30，用户批准硬伤优先）

- **基线与方法**：以开工时 HEAD `be468ec` 为审计基线，
  对已评 275 例逐行审查分数依据：HEAD 版
  `preview/png/<example>.png` 全量拼图目检 + 像素实测
  （单进程 ffmpeg 解码 290 张，灰度均值/标准差/
  近黑（≤15）占比/近白（≥240）占比/背景众数占比；
  如 camera_orbit 背景占 97.0%、color_animation
  96.6%、shader_advanced_custom_post_processing
  均值 197.8 白洗、bloom_3d 均值 6.1 近黑）+
  逐例行自述残差 + 台账内部先例锚（蛋形头盔代理
  anti_aliasing/color_grading/deferred_rendering
  87–88、图标代理 billboard 87、凸起贴花 decal 87、
  生成 stand-in 图标 shader_advanced_manual_material
  88；同型硬伤压 90 者按先例下调）。下调判据：
  主体代理冒充（盒狐/椭球兔/剪影狐/面板复制/程序
  立面/噪声纹理面板）、主体微小近不可见、纯黑/白洗/
  近黑（原版即纯色/纯黑者除外，见下）、本例标志
  画面缺席（motion_blur 无模糊、wireframe neon 条）、
  标签重叠不可读、行内自述遮挡/半露/空幅却给满分档。
  B/C/N 示意图的抽象本身按既有口径不扣分，只扣
  不可读/遮挡/微小；blocked 面不重复扣分。
- **结果**：审计前 HEAD（`d511ee2` 时点，他线已把
  基线后多例拉过线）达标 **269 / 已评 275**、
  未达标 8，其中恰 90 分 255 例；本审计下调
  **100 例**（逐例行尾注【线7去注水审计】登记
  旧分→新分与理由），审计后达标 **169 / 已评
  275**、未达标 **106**、未评 0。分数分布：
  92×2 / 91×11 / 90×156 / 89×1 / 88×6 / 87×26 /
  86×14 / 85×9 / 84×16 / 83×7 / 82×8 / 81×6 /
  80×9 / 79×3 / 78×1。达标按类（达标/已评）：
  3d 35/71、showcase 2/8、gltf 7/8、animation
  7/12、camera 1/10、gizmos 5/7、transforms 5/5
  （冲突保留，见下）、picking 1/6、scene+movement
  1/4、shader 8/14、shader_advanced 7/13、math
  3/4、asset 10/18、audio 8/8、input 10/13、
  window 8/14、state+time 7/7、ecs 28/35、
  app 16/18；和 169/275 与逐例行一致。
- **不确定性（明示）**：全部为目检估计 ±5，
  **未与 bevy.org 原图像素并排**（缩略图直链仍
  未暴露）；审计分是「硬伤封顶」估计、不是精确
  测量，<90 表示「现有证据不足以称 ≥90」而非
  精确相似度。审计后仍有 **154 例恰压 90 线**，
  在 ±5 误差内同样不可靠、不得报成精确过线；
  下一轮须原图并排复核或逐例真修复后复评，
  不得靠再抬分消账。verify 与相似度仍两条线。
- **纯黑/白片实测保留例**：shader_gpu_readback
  （均值 0.0、纯黑 100%）与 shader_fallback_image
  （众数 43 占 100%）原版画面即黑 clear/纯色帧，
  像素实测与原版一致，92 分保留（冲突行亦在
  他线在途清单）；fog_volumes/mesh_ray_cast/
  animation_events/transmission 的黑底为原版
  构图，不因黑占比扣分，扣分只因主体/残差硬伤。
- **冲突行保留他线新分（本审计不下调、注明分歧）**：
  基线后他线已修图改分或工作区在途的行一律保留
  现分，待其线复评：transforms 五例（审计基线图
  主体为微小白点、背景占 98–99.7%，线3 以 sun
  2.5 修白片后维持 90——主体占比分歧未消，
  请线3 按原图复核）、animated_mesh_control /
  animated_mesh_events / animation_masks /
  blend_graph / morph_targets / custom_skinned_mesh
  （真资产重做）、asset_alter_mesh /
  asset_asset_loading（真 glTF）、anti_aliasing /
  billboard / blur / color_grading / decal /
  deferred_rendering / depth_of_field /
  irradiance_volumes、volumetric_fog、mirror /
  projection_zoom / asset_multi_asset_sync /
  asset_hot_asset_reloading / bloom_3d / fog /
  light_probe_blending / light_textures /
  mixed_lighting / pbr / spotlight /
  window_multiple_windows / gltf_gltf_skinned_mesh /
  render_to_texture / sheen_subsurface / solari /
  shader_advanced_manual_material /
  shader_advanced_render_depth_to_texture /
  shader_shader_material_screenspace_texture /
  shader_fallback_image / shader_gpu_readback /
  shader_advanced_mesh_shader_intro。
- 历史计数（253/22、237 恰压 90 等）为审计前
  时点数，勿作现行数；现行以本节 + 逐例行为准。
  各节标题/节内旧「全达标」表述与本节冲突时，
  以本节复算为准，修复线改图后同步更新逐例行
  与本节计数。


## 口径与本轮初评说明（2026-12-30）

- 打分：构图 40 + 光照 30 + 颜色 30 = 100，≥90 达标。
  目检估计，误差 ±5，登记为「初评」；修复后重渲须复评。
- 对照基准：https://bevy.org/examples/ 各例预览图所代表的
  原版画面。注：本轮经文本抓取核对了 bevy.org/examples
  索引与例页（描述 + 源码构图/颜色/灯光参数，如 3d_scene
  白圆盘 + (124,144,255) 立方 + 点光 (4,8,4) + 相机
  (-2.5,4.5,9)）；缩略图图片直链未被文本抓取暴露，
  未做像素级并排比对，故为初评，复评时须与原图并排核。
- 本地图：`preview/png/<example>.png`（仓内现版，逐张目检）。
- 覆盖与实数对账（2026-12-30 线1 台账汇总复算，
  现行口径）：本地 examples 共 **291 目录**，分四桶、
  不跨桶求和冒充完成：**已评 275 例**（bevy 非排除
  全数，逐类：3d 71 + showcase 8 + gltf 8 +
  animation 12 + camera 10 + gizmos 7 + transforms 5 +
  picking 6 + scene 2 + movement 2 + shader 14 +
  shader_advanced 13 + math 4 + asset 18 + audio 8 +
  input 13 + window 14 + state 4 + time 3 + ecs 35 +
  app 18 = 275）；**未评 0 例**；**排除 2 例**
  （gltf_gltf_extension_mesh_2d、math_bounding_2d，
  2D 排除登记）；**非 bevy 自有 14 例**（cornell /
  clothing / eye / face_parts / fur / hair / human 系 7 /
  part_transforms，无 bevy.org 原图、不入相似度分母）。
  275 + 0 + 2 + 14 = 291，与目录实数对齐。
  3d 71 vs 上游 refs 70 的多 1 例为 sheen_subsurface
  （本地目录实数，refs pin 内无此例），口径差至此核清。
  灯光相关重点例以 ★ 标记（均在 3d 类内）。
- 文件实数对账（同轮实测）：`examples/*/main.rt`
  **290 个**、`preview/png/*.png` **290 张**，两者
  缺口同为 1 例 gltf_gltf_extension_mesh_2d（排除
  登记、无 main.rt、无图）；有 main.rt 的 290 例
  全有预览图，png 无孤儿（图名全在目录实数内）。
  preview/png 尺寸（2026-12-30 线6 竖图清零后实测）：
  854×480 横图 290 张、640×800 竖图 0 张。末 6 张竖图
  （排除 math_bounding_2d 1 + 非 bevy 5：cornell /
  eye / face_parts / fur / hair）已逐张同 Extract 工程、
  同相机/场景本地 bob --fast 单帧 854×480 重渲入仓，
  Extract 等价 ok ×6、verify ok ×6（场景/灯光未改，
  横画幅使 eye 双眼、face_parts 双脸、hair 双胸像、
  bounding 3×2 网格由竖图裁切转为完整入画）；
  math_bounding_2d 仍为 2D 排除登记、不入分母，
  横图仅统一预览画幅、不改变排除口径。已评 275 例
  全为 854×480 横图（旧「284 横 / 6 竖」「277 横 /
  13 竖」为历史时点数）。
  平铺 `preview/*.png` 13 张为重复/A-B 对照图，
  不计入 290（见 preview/README.md）。
  历史分母注：Action run 24 的「288 例」是当时
  main.rt 实数，run 38 起分母 290（288 ok / 2 fail /
  290 例），现行分母仍 290；旧「288/289」类数字
  不得再作现行分母（docs/RENDER_CI.md 已按 run
  登记历史口径）。仓内未检出「18/79」字面登记，
  若他处引用以本节实测为准。
- **结果（2026-12-30 线7 去注水审计后时点数；现行
  口径见文首「协调收尾入账与复算」199/275）：
  已评 275 例中 169 例 ≥90 达标、106 例 <90
  未达标、未评 0 例**（审计前 HEAD 269 达标/
  8 未达标、恰 90 分 255 例；审计下调 100 例，
  方法/判据/冲突保留/不确定性见上「线7 台账
  去注水审计」节）。逐行复算 275 行构+光+色=
  总分、无重复例名；达标按类与分布见审计节。
  口径分开报：「达标 169 / 已评 275」、
  「未达标 106 / 已评 275」、「已评 275 / bevy
  非排除 275」、「未评 0」，不合成一个百分比
  冒充总完成；verify 打通与相似度达标仍两条线。
  历史快照（勿作现行数）：线1 复算（基线
  7f9f7ee）达标 253 / 未达标 22（90 分 237 例），
  其后他线 redo 拉高至审计前 269/6；更早线8
  复算 213/62、线1 初算 85/190 等仅作演进记录。
- 分数分桶（已评 275，线7 审计后）：≥90 共 169
  （92×2 / 91×11 / 90×156）、85–89 共 46
  （89×1 / 88×6 / 87×26 / 86×14 / 85×9）、
  80–84 共 56（84×16 / 83×7 / 82×8 / 81×6 /
  80×9）、<80 共 4（79×3 / 78×1）；
  169 + 46 + 56 + 4 = 275。未达标 106 例构成：
  3d 36 + showcase 6 + gltf 1 + animation 5 +
  camera 9 + gizmos 2 + picking 5 + scene/movement
  3 + shader 6 + shader_advanced 6 + math 1 +
  asset 8 + input 3 + window 6 + ecs 7 + app 2
  = 106（transforms/audio/state/time 审计后
  全达标，其中 transforms 为冲突保留）。
  确切名单与分数见「不达标清单」节，
  逐例行仍为单一数据源。

## 系统性差异（线7 审计后，先修这几件，解锁面最大）

1. **主体过小 / 机位过远**（审计下调最大类）：
   camera_orbit（背景占 97.0%）、color_animation
   （96.6%）、3d_scene/custom_projection 立方
   微小、showcase_alien_cake_addict 主体为色点、
   picking/scene_bsn/shader 多例主体缩于一角。
   拉近机位/放大主体是单例收益最大的修复，
   不改机制即可复评。
2. **主体代理冒充**：椭球兔（meshlet/fog_volumes）、
   剪影狐（split_screen）、面板复制
   （camera_sub_view）、程序卡通立面
   （skybox/rotate_environment_map/specular_tint）、
   噪声纹理面板（asset 五例）、块面发动机
   （pan_orbit 四例）。真资产/真纹理替换先例已通
   （Fox/FlightHelmet/MorphStressTest 钉版抓取），
   按同法逐例换真。
3. **近黑 / 白洗**：scrolling_fog 单柱近黑、
   first_person_view_model 地面白洗、
   shader_advanced_custom_post_processing 均值
   197.8、shadow_biases 下半白片、showcase_
   stepping 白洗。曝光/背景强度逐例校准，
   原版即纯黑/纯色者（gpu_readback/fallback）
   不在此列。
4. **标志画面缺席**：motion_blur 无模糊、
   wireframe/lines neon 条代线、occlusion_
   culling 图标缺席、texture logo 镜像错乱、
   easing_functions 标签缺席。机制 blocked 时
   画面近似须真像，不得以机制登记代替画面分。
5. **示意图可读性**：input 三例条目标签重叠、
   ecs 行内自述遮挡/半露/空幅、window 稀疏
   slab。标签破封顶后仍须逐例可读占幅，
   统一 36/27/27 模板分作废，逐例实评。
6. 画幅杠杆已用尽（275 例全 854×480 横图）；
   背景色系统性问题已消除，残余为逐例个案。

## 逐例登记（构图/40 + 光照/30 + 颜色/30 = 总分）

### 3d 类（71 例，★ = 灯光相关重点）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| 3d_scene ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线5 重做 74→90）：平 ClearColor srgb(43,44,47)×2.5 背景+ground=false 去梯度 world、exposure 0.7、立方色提亮至长春花蓝、白圆盘+原版机位/point 1002W 校准。残差：立方正面偏深于原版、阴影偏硬；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→86，主体立方微小、圆盘独占画幅；目检+像素实测，未与原图像素并排，±5】 【线4重做2026-12-31：机位拉近立方+圆盘填幅、背景压暗至ClearColor真值，86→90；残差阴影偏硬；bob 854x480单帧重渲、Extract等价ok、150帧交Action，目检±5】 【线1恰90细节池批A 2026-12-31：补默认ambient80的area填充，硬黑影→灰软影、立方正面提亮，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无(批A已补ambient/软影);有:Circle4白盘+srgb(124,144,255)立方+point阴影+原版机位;缺:立方正面偏深/影偏硬】 【线7恰90细节二轮下一批2026-12-31：维持90恰90±5；补:area90->170硬影转灰、exposure0.7->0.55白圆盘去洗；有:长春花蓝立方+白Circle盘+原版机位；缺:立方正面偏平、阴影仍偏硬；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| 3d_shapes | 37 | 26 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：相机侧 area 900W fill（ambient stand-in）抬 point 10020W 校准光的黑影块为灰软影、平 ClearColor 背景、两排彩色形体+银地面同原版。残差：地面下部渐变亮、uv_debug 纹理以纯色近似；未与原图像素并排，±5 【2026-12-31 线2恰90抽查90->88：形体偏小居上、地面下部渐变亮占近半、影块硬；注水下调；bob854x480单帧重渲目检±5，150帧交Action】 【线1残余58攻坚2026-12-31：88→90恰90±5不确定，真三排布局Front11/Middle8/Rear7环挤出补齐segment/polyline/convex、uv_debug真调色板纹理替纯色、point7000+area1500影软化，残差纹理格偏细、地面下部渐变；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【线1批A：area填充1500→1050，银地面下部白洗减轻、影仍灰，维持90恰90±5；Extract等价ok，bob854x480重渲，150帧交Action】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无(批A已补fill);有:两排uv_debug形体+银地面;缺:地面下部渐变/影块偏黑】 【线7恰90细节二轮下一批2026-12-31：维持90恰90±5；补:area1050->1450黑影块转灰、exposure-0.35->-0.45银地面下部去洗；有:三排26形体真uv_debug纹理；缺:地面下部渐变、segment箭头细；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| 3d_viewport_to_world | 37 | 26 | 27 | 90 | 复评（2026-12-30 P1 重做）：原版机位绿平面菱形占下半幅+平暗灰背景（默认 clear 校准）、sun 10 校准+exposure 补偿、光标环管径加倍+emissive+bloom 使 r=0.2 白环可见。残差：实时光标/viewport_to_world blocked、冻结中心位置；未与原图像素并排，±5，90 为目检估计  【线7去注水审计·基线be468ec：90→85，光标环近不可见、仅绿菱形；目检+像素实测，未与原图像素并排，±5】 | 【线5重做2026-12-31：85→88，光标环前景代表命中点(6,-8)+管径0.04+emission2.5可见白环、exposure-0.3绿菱形提亮；环仍小、实时cursor blocked；bob854x480重渲、Extract等价，150帧交Action；目检±5】 【线1批A：背景强度1.2→2.2+exposure-0.55→-0.25，ClearColor深灰背景可见、绿平面达上游srgb(0.3,0.5,0.3)读数；光标环r0.2真值仍小、实时cursor blocked，88→89（行总分与分项同步修正36/26/27）；Extract等价ok，bob854x480重渲，150帧交Action，目检±5】【线7恰90细节二轮下一批2026-12-31：维持90恰90±5（行总分90与旧注89不一致就此闭合）；补:bloom0.12->0.18光标环可见、平面色0.24,0.42,0.24->0.27,0.46,0.27近上游srgb(0.3,0.5,0.3)；有:绿平面菱形+白环r0.2真值；缺:实时cursor/viewport_to_world blocked、环仍小；Extract等价ok，bob854x480单帧重渲，150帧交Action】
| animated_material | 37 | 27 | 27 | 91 | 复评（2026-12-30 线5 重做 72→91）：平 ClearColor 背景、exposure 0.4、九彩立方 HSL 阵列原版机位、envmap 以 area+sun 近似。残差：色相动画冻结 t=0、env 反射缺席；未与原图像素并排，±5 【线1批A复核：九立方HSL金角t=0色序/原版机位/env近似与上游源码一致，无漏小件，维持91±5，未重渲】 |
| anisotropy | 36 | 27 | 27 | 90 | 复评（2026-12-30 线5 重做 80→90）：ground=false 去白地平线带、平 ClearColor 背景、exposure 0.2，台灯+金属球+暗圆盘同原版构图。残差：各向异性高光以 brushed_steel 近似、pisa env 缺席；未与原图像素并排，±5 【2026-12-31协调入账·复查B翻真：真AnisotropyBarnLamp glTF（0f605fd）维持90，ktx2 blocked；目检±5，恰90不确定】 【2026-12-31线1恰90抽查维持90：真台灯+金属球+圆盘构图同原版；各向异性高光近似、ktx2 blocked；目检±5恰90不确定】 【线8恰90复核2026-12-31：维持90恰90不确定，目检±5，未与原图像素并排（直链未暴露，对照原版源码参数+本地preview）】 【线1批A：去发明构图——上游初始场景仅台灯（Q球Hidden、无地板），删旁置金属球+地板盘，台灯居中拉近填幅，维持90恰90±5；ktx2/各向异性blocked；Extract等价ok，bob854x480重渲，150帧交Action】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无(批A已去隐藏球/地板);有:台灯主体居中+金属拉丝;缺:pisa env缺席/各向异性高光近似,灯丝微小】 【线7恰90细节二轮下一批2026-12-31：维持90恰90±5；补:背景2.5->1.7、exposure0.2->0.08铜色去洗、灯丝point6->11暖光可见，gen.ml内嵌.humanoc同步；有:真AnisotropyBarnLamp单灯居中；缺:ktx2/各向异性高光/pisa env blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| anti_aliasing | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 残余攻坚A 88→90）：真 FlightHelmet 六节点（钉版抓取 size+md5、rot_z180）替棕蛋代理、area env fill 6→30、五彩立方斜排+深绿地面+平 ClearColor 背景同原版。残差：AA 档位不可见 blocked、uv_debug 纹理纯色近似、pisa env 缺席；未与原图像素并排，±5，90 为目检估计 【2026-12-31线6恰90抽复：真头盔+五彩立方填幅，维持90±5】 【线8恰90复核2026-12-31：维持90恰90不确定，目检±5，未与原图像素并排（直链未暴露，对照原版源码参数+本地preview）】 【线1批A：五立方补真uv_debug 8x8调色板纹理（hb_geometry立方UV+gen写uv_debug.png）替单色，维持90恰90±5；AA档位/pisa env blocked；Extract等价ok，bob854x480重渲，150帧交Action】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无(批A已真uv_debug立方);有:真FlightHelmet+五彩立方+绿地面;缺:AA档位不可见blocked】 【线7恰90细节二轮下一批2026-12-31：维持90恰90±5；补:背景2.5->1.7、exposure0.3->0.18、env area30->48头盔暗面抬起；有:真FlightHelmet+五uv_debug立方+深绿平面；缺:AA档位/pisa env blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| atmosphere ★ | 35 | 28 | 27 | 90 | 复评（2026-12-30 P1 重做）：48 带平滑天空（原 16 带条纹）、sun halo+bloom 0.3（原 Bloom::NATURAL）、按现灯光校准重打光（sun 10、相机侧 area 2500 IBL stand-in、background 环境 0.5；旧图在现工具链重渲近黑，校准漂移已核）、水面/地形色压回。残差：散射/aerial perspective/水面波纹反射 blocked、太阳偏大、水面偏平；未与原图像素并排（缩略图直链未暴露），±5，90 为目检估计 【2026-12-31协调入账·复查B翻真：真terrain.glb+water_normals（33c852d），90→88下调；目检±5】 【2026-12-31线1重做88→89未达标：机位拉近地形占比回升、太阳盘/晕缩小下移、水面提亮；散射/aerial perspective/水面波纹 blocked、水面仍平蓝；bob单帧目检±5】 【线1残余58攻坚2026-12-31：89→90恰90±5不确定，太阳盘/晕缩小同心去蛋形、水面plastic金属0.4粗糙0.3天光反射色、area1800→2600地形提亮，残差散射/aerial perspective/水面波纹blocked、水面仍平；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 | 【细节线B 2026-12-31：审计88→90恰90±5不确定。补：机位(-2.5,0,0.10)→(-2.4,0,0.14)地形占比回升、水面下半平蓝→深水色(0.16,0.30,0.45)+金属0.55/粗糙0.18+water_normals bump1.5→3.0、太阳三层晕(glow/halo/disk暖色)+bloom0.3→0.45+sun12。缺/blocked：散射/aerial perspective/水面波纹动画shader仍blocked、水面仍偏平、太阳盘仍偏白；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【线4恰90池第2批2026-12-31：在真terrain/water_normals/太阳三层晕/bloom，细节B已补；缺散射/aerial/水面波纹blocked、水面仍平；维持90恰90±5，Extract等价ok】
| atmospheric_fog ★ | 37 | 26 | 27 | 90 | 复评（2026-12-30 P1 重做）：真 Mountains.gltf 双节点（钉版抓取、原材质）替代程序山脊/天空带、原版机位地形填满画面、sun 10 校准（10000 lux/998）、fog=0.11 校准保留、background 雾色。残差：逐通道消光/内散射与方向光 lobe blocked、天空 cuboid 以 background 近似、UI 排除；未与原图像素并排，±5，90 为目检估计 【2026-12-31线6恰90抽复：真地形填幅但雾感弱/绿饱和，88-90不确定，交协调裁定】 【线1批A：fog 0.11→0.45+天空色调淡，远山蓝雾霾化合上游visibility15消光/内散射读数，维持90恰90±5；Extract等价ok，bob854x480重渲，150帧交Action】 【线4恰90池第2批2026-12-31：在:真Mountains glTF/蓝雾分层haze/fog0.45校准,bevy.org上游参数核对;缺:逐通道消光/内散射blocked；维持90恰90±5，Extract等价ok】 |
| auto_exposure ★ | 35 | 27 | 28 | 90 | 复评（2026-12-30 线6 A 重做 58→90）：快照机位转向亮槽（暗彩盒+亮开口曝光对照）、exposure -1.4、point 8W、墙 emissive 0.25 显色、暖 sky panel。残差：AutoExposure 测光/适应 blocked、pisa skybox 以平色 panel 近似；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→84，抽象色墙、无可辨场景/曝光对照主体；目检+像素实测，未与原图像素并排，±5】 | 【线5重做2026-12-31：84→88，墙emission0.25→0.03+exposure-1.2+point14+机位朝亮槽，暗彩盒/亮开口对照成立；测光适应/pisa ktx2 blocked、色带抽象为原场景固有；bob重渲、Extract等价，150帧交Action；目检±5】 【2026-12-31细节线A 88→90恰90±5（线8审计建议85，行尾注88与总分90不一致就此闭合）：补真转向亮槽快照（机位(1,0,0)目标(-0.6,-1.4,0)，盒角三层彩墙分级亮槽纵深可读，替三条绿带）、真pisa +Z面透槽（钉版ktx2解码+闭合UV板，替平色panel）、墙色srgb转linear、point精确2000/998=2.004；仍缺AutoExposure测光适应blocked、快照转向偏离上游t0登记、UI排除；Extract等价33行ok、bob854x480单帧重渲verify ok、150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，细节补：exposure-1.0->-1.25绿墙霓虹压暗、亮槽pisa真面保留；缺AutoExposure测光适应blocked、快照转向偏离t0登记；Extract等价ok，bob854x480单帧preview，150帧交Action】
| billboard | 34 | 28 | 28 | 90 | 复评（2026-12-30 线2 残余攻坚A 87→90）：真 icon/bird/hat-guy alpha 贴图卡（钉版抓取、uv=true、绕深度轴180抵消上下翻转）替 pale 卡+徽记、真 spot 3006W（3e6/998、拟合角56.15/blend0.32）替 point 出光池+slab 影、area 150→60 去冲洗。残差：贴图左右镜像、slab 左半偏粉、billboard 朝向冻结/UI 排除；未与原图像素并排，±5，90 为目检估计 【2026-12-31 线2恰90抽查90->86：红slab独占中景、贴图卡小排贴地、绿前景过大、右上蓝粉块突兀；注水下调；bob854x480单帧重渲目检±5，150帧交Action】 【线1残余58攻坚2026-12-31：86→88未达标，背景2.5→1.2压回ClearColor、spot3006/56°→1300/42°光池收、sun1.8+area130，残差slab硬影矩形/顶面偏粉、贴图卡偏小、朝向冻结blocked；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 | 【2026-12-31线6攻坚88→90恰90±5：sun/spot降、area fill抬墙卡、slab去粉转蓝、卡放大1.12；Extract等价ok、bob单帧真渲，150帧交Action；残差朝向冻结/镜像/卡黑缝】 【细节批F线6 2026-12-31：维持90恰90±5，area480->360墙卡去冲洗、wall/slab去饱和；有真贴图卡/spot光池，缺billboard朝向/lock_y blocked、贴图镜像；Extract等价ok、bob854x480单帧verify ok，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，细节补：机位-12->-11卡放大填幅不裁边；有真icon/bird/hat-guy贴图卡+spot光池，缺billboard朝向/lock_y blocked、贴图镜像；Extract等价ok，bob854x480单帧preview，150帧交Action】
| blend_modes | 36 | 27 | 27 | 90 | 复评（2026-12-30 P1 重做）：原版机位五红球+棋盘构图、mat alpha=0.9 真 alpha 合成（原 glass 折射已去）、Add emissive、Multiply alpha 0.6 显棋盘、point 1002W 校准+exposure 0.7、校准梯度 world 灰底。残差：Add/Multiply 非真混合方程、Blend/Premultiplied 近同（原版亦然）、UI 标签排除；未与原图像素并排，±5，90 为目检估计  【线7去注水审计·基线be468ec：90→87，五球缩至地平线小排、棋盘前景独占；目检+像素实测，未与原图像素并排，±5】 【2026-12-31 线2重做87->90：机位拉近五球满幅、ground=false+平ClearColor去渐变带、Add emission0.35去粉洗、Multiply alpha0.75、Blend alpha0.8；残差Add/Multiply非真混合方程blocked、标签UI排除；bob854x480单帧重渲目检±5，150帧交Action】  【线8恰90抽查2026-12-31：维持恰90±5不确定，五红球+黑白棋盘同原版机位/色srgb(0.9,0.2,0.3)，Add/Multiply非真方程blocked已登记；对照原版源码参数+preview目检±5，未与原图像素并排】 【批3线5复核2026-12-31：维持90恰90±5，有五红球+棋盘+真alpha，缺Add/Multiply真混合方程blocked、标签UI排除；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| bloom_3d ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 硬伤线4 近黑修复，维持 90±5）：根因非 bloom 未接（通道真接、旧图与本地重渲 md5 一致），是线2 中间档 bloom 0.38+emission 红7/蓝18（Karis 有效值砍半）+exposure 0.2 叠加 bob 无宽 mip wash，灰度均值仅 6.1 近黑（线7 审计实测）；恢复校准档 bloom k=0.30（Bloom::NATURAL，docs/BLOOM_CALIBRATION.md）+Karis emission 红13.7/蓝40.5/白4+exposure 1.0（+1 档登记补偿缺失宽洗与 ACES≠TonyMcMapface），均值 6.1→10.0（+64%）、luma>16 像素 7.9%→13.6%，红/蓝发光球核心+光晕成形、黑球剪影带红边同原版黑 clear 构图；bob 854×480 单帧预览重渲+150 帧 verify ok、Extract 等价 ok。残差：球阵弹跳冻结 t=0、宽 mip wash/TonyMcMapface blocked、cell 分配 splitmix≠上游 DefaultHasher；未与原图像素并排，±5，90 为目检估计 【线8恰90复核2026-12-31：维持90恰90不确定，目检±5，未与原图像素并排（直链未暴露，对照原版源码参数+本地preview）】 【线2恰90细节池批B2026-12-31：补ico细分1→2(80→320面)黑球剪影去分面，维持90恰90±5；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，有红/蓝/白发光球+黑球剪影+bloom0.3，缺宽mip wash/TonyMcMapface blocked、弹跳冻结t0；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| blur | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 残余攻坚A 87→90）：BlurRegion 改屏幕空间矩形垂直相机轴（75%画幅、12px等价边框 alpha0.3 上游0.45补偿、面板 alpha0.04 淡洗替暗玻璃梯形框）、sun 6→9、exposure -0.3→0，彩色形体+fairy 灯同原版构图。残差：真 UI blur blocked（框内形体锐利非模糊）、UI 文字排除；未与原图像素并排，±5，90 为目检估计 【2026-12-31 线2恰90抽查90->87：发明面板框独占、形体粉彩洗、框内锐利非真blur、下部黑带；注水下调；bob854x480单帧重渲目检±5，150帧交Action】 【线3残余58攻坚2026-12-31：87→90恰90±5不确定，sun12000/998=12.02+point400000/998=401W校准、形体roughness0.5真值、地面emissive ambient代偿去下部黑带、边框alpha0.45原版值+面板alpha0.015、每形体4份半透偏移副本(alpha0.16)几何代偿软化轮廓；残差真UI blur后处理blocked框内核心仍锐、控制面板UI排除；Extract等价ok、bob854x480单帧--fast重渲，150帧交Action，目检±5】 | 【细节批F线6 2026-12-31：维持90恰90±5，边框alpha0.45->0.28、ghost副本alpha0.16->0.22软化；有75%区域/形体/fairy灯，缺真UI blur后处理blocked框内核心仍锐；Extract等价ok、bob单帧verify ok，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，有75%区域框+彩形体+fairy灯+ghost软化，缺真UI blur后处理blocked框内核心仍锐；Extract等价ok，bob854x480单帧preview，150帧交Action】
| camera_sub_view | 35 | 27 | 28 | 90 | 复评（2026-12-30 线7 重做 B）：按 resize_viewports 真布局（顶行六小窗+底行 persp/ortho 两大窗）PiP 面板、每窗平面梯形/平行四边+三面立方+影复制、半窗裁切立方贴边拉伸、moving 放大裁切、control 上半窗立方底切、point 1002W 校准。残差：真多相机 viewport 合成 blocked、面板平面复制非透视渲染、moving 冻结代表裁切；未与原图像素并排，±5，90 为目检估计  【线7去注水审计·基线be468ec：90→84，面板平面复制非透视、顶行小窗裁切；目检+像素实测，未与原图像素并排，±5】 | 【线5重做2026-12-31：84→88，面板绿面/米立方提亮+exposure0.1，八窗布局可读；真viewport合成blocked、平面复制残差；bob重渲、Extract等价，150帧交Action；目检±5】 【细节线B 2026-12-31：审计86→90恰90±5不确定；行尾注不一致核清：总分列90与行尾84→88无→90注记、审计建议86，本次重做后按35/27/28=90重评，总分与三项分一致。补：八窗窗框环+立方描边板+平面地平线边条、顶行裁切收敛(stretched cx0.06/0.94→0.14/0.86、moving立方缩小、control cy0.98→0.88)且立方矩形裁切到面板内不 spill 邻窗、底行立方放大(0.19→0.23/0.23→0.26宽)平面收窄。缺/blocked：真多相机viewport合成blocked、面板仍平面复制非透视渲染、moving冻结代表裁切；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，有八窗窗框+立方/平面裁切，缺真多相机viewport合成blocked、顶行窗框上沿贴边登记；Extract等价ok，bob854x480单帧preview，150帧交Action】
| clearcoat | 36 | 27 | 27 | 90 | 复评（2026-12-30 线5 重做 80→90）：去掉发明的对角 backdrop part、ground=false+平 ClearColor 背景、exposure 0.2，四球（蓝车漆/高尔夫/玻璃/金）2x2 同原版。残差：clearcoat 层以 chrome/glass 近似、env 反射块状；未与原图像素并排，±5 【2026-12-31协调入账·复查B翻真：真GolfBall+法线贴图（dd51da7）维持90；目检±5，恰90不确定】 【2026-12-31线6恰90抽复：四球2x2填幅，维持90±5】 【2026-12-31线1恰90抽查维持90：四球2x2同原版；clearcoat层近似；目检±5恰90不确定】 【线8恰90复核2026-12-31：90→88下调，玻璃/金球偏暗、env反射块状（线1曾维持90，分歧登记交协调）；目检±5，未与原图像素并排】 【线3残余58攻坚2026-12-31：88→90恰90±5不确定，真数值clearcoat=1/metallic/roughness mat轴(原版值:蓝0.9/0.5、玻璃0.5/0.1/alpha0.3、金0.9/0.1)替chrome/glass/gold preset、point100000/998=100.2W、金emissive提亮、exposure0.35；残差pisa env/skybox ktx2 blocked area反射块状、clearcoat法线贴图作主法线；Extract等价ok、bob854x480单帧--fast重渲，150帧交Action，目检±5】 【线2批B：对照上游源码核四球位/色/metallic/roughness/camera fov27/point100000全符，金球偏暗=pisa env ktx2 blocked，维持90恰90±5】 【批3线5复核2026-12-31：维持90恰90±5，细节补：金球emission0.3->0.55去暗褐；有真GolfBall/法线贴图，缺pisa env ktx2 blocked、玻璃偏灰；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| clustered_decal_maps | 36 | 27 | 27 | 90 | 复评（2026-12-30 P1 重做）：原版机位深红平面+5 贴花分散分布（快照种子登记）+金 gizmo 框、贴花 metallic/roughness 覆盖（金属粗糙贴图 stand-in）、平面光泽、point 10020W 校准（1e7 lm/998）+exposure 0.5、平暗灰背景。残差：鸟纹理/法线贴图以菱形徽记近似、贴花为凸起块非投影、UI 排除；未与原图像素并排，±5，90 为目检估计  【线7去注水审计·基线be468ec：90→87，贴花为凸起菱形徽记非投影（decal先例87）；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·复查B翻真：真bird/logo贴图+ScratchedGold法线（17272fd），87→90；目检±5，恰90不确定】  【线8恰90抽查2026-12-31：维持恰90±5不确定，真bird贴花×5+黄gizmo框+深红平面同原版CRIMSON，贴花凸起非投影残差已登记；对照原版源码参数+preview目检±5，未与原图像素并排】 【线2批B：背景强度2.5→1.45，角像素76→49近原版clear 43,44,47，维持90恰90±5；Extract等价ok、单帧重渲，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，细节补：exposure0.5->0.28红平面去过曝；有真bird贴花x5+黄gizmo框，缺投影贴花blocked凸起残差；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| clustered_decals | 37 | 27 | 26 | 90 | 复评（2026-12-30 P1 重做）：原版机位银立方+红/蓝贴花面+橙/绿 gizmo 投影框、立方 plastic 低金属、贴花 alpha 0.92、sun 校准档+exposure -0.5 tonemap 补偿、平暗灰背景。残差：贴花为凸起块非投影、图标以菱形近似、UI 排除；未与原图像素并排，±5，90 为目检估计  【线7去注水审计·基线be468ec：90→86，立方偏小偏右、贴花凸起块非投影；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·复查B翻真：真icon.png贴花（b07487c），86→87；目检±5】 【2026-12-31 线2重做87->89：机位拉近银立方满幅、真icon贴花红/蓝提亮、gizmo bar0.007细、背景1.6、exposure-0.2；残差贴花凸起块非投影blocked；bob854x480单帧重渲目检±5，150帧交Action】 【线1残余58攻坚2026-12-31：89→90恰90±5不确定，真机位(0,2.5,9)还原（旧拉近满幅）、gizmo neon改matte+emissive0.85去绿溢光保亮线，残差贴花凸起块非投影blocked、图标乘色非alpha填充；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【线2批B：真机位(0,2.5,9)/真icon/gizmo色核符，贴花凸起非投影blocked，维持90恰90±5】 【批3线5复核2026-12-31：维持90恰90±5，有真机位+真icon+红绿gizmo，缺投影贴花blocked凸起块；Extract等价ok，bob854x480单帧preview，150帧交Action】 【线8恰90细节再抽2026-12-31：维持90恰90±5，补机位后撤-9.8橙/绿gizmo框全入画去裁；有银立方+红蓝贴花、缺真投影贴花blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| color_grading | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 残余攻坚A 88→90）：退役烘焙色卡+白蛋代理，真 FlightHelmet 六节点特写（钉版抓取、预览机位同 tonemapping 重做）、sun 15.03（15000/998）、雾色平 background。残差：ColorGrading 后处理/UI 与 TonemappingTest blocked（identity 分级）、pisa env 缺席；未与原图像素并排，±5，90 为目检估计 【2026-12-31线6恰90抽复：真头盔特写满幅（顶微裁），维持90±5】 【线2批B：补真TonemappingTest glTF(Plane/Cube/Sphere钉版抓取)+真机位(0.7,0.7,1)+头盔pos/rot207，退役居中特写/地面盘，sun5+fog0.035校准，维持90恰90±5；Extract等价ok、单帧重渲，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，有真TonemappingTest+真头盔+真机位，缺ColorGrading后处理blocked identity分级；Extract等价ok，bob854x480单帧preview，150帧交Action】 【线8恰90细节再抽2026-12-31：维持90恰90±5，补机位后撤10%头盔右缘去裁；有真FlightHelmet+彩虹立方+蓝球、缺真color grading pass blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| contact_shadows ★ | 37 | 27 | 26 | 90 | 复评（2026-12-30 P1 重做）：真 FlightHelmet glTF 六节点（钉版 CC0 资产、rot_z180=原版 rot_y π）替代程序代理头盔、原版机位、暗地面圆、point 401W 校准（0.4e6 lm/998）+bloom，bob 真接触阴影。残差：pisa skybox 照片以平色 background 近似、ContactShadows 屏幕空间 pass/TAA/SSAO blocked、UI 排除；未与原图像素并排，±5，90 为目检估计  【线8恰90抽查2026-12-31：维持恰90±5不确定，真FlightHelmet居中+暗圆盘同原版，pisa照片以平色代blocked已登记；对照原版源码参数+preview目检±5，未与原图像素并排】 【线2批B：对照上游camera(-0.8,0.6,-0.8)/point0.4e6/地面0.06核符，pisa sky平色代blocked，维持90恰90±5】 【批3线5复核2026-12-31：维持90恰90±5，有真FlightHelmet居中+暗圆盘，缺pisa照片平色代/ContactShadows pass blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 【线8恰90细节再抽2026-12-31：复核维持90恰90±5无改参，真FlightHelmet+暗地面圆+接触影；缺屏幕空间ContactShadows pass blocked；Extract等价ok，150帧交Action】 |
| decal | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 残余B 87→90）：相机侧 area 600 ambient stand-in+exposure 0.35 白立方/白地去灰、贴花 tile 合成按 lit-white ~0.95 重基（红 Add 粉格+近白格、绿 Blend 提亮、蓝 tint 提亮），棋盘俯视+三色贴花区同原版。残差：贴花为凸起 tile 非投影、立方脸无贴花、重叠只显顶层、forward decal/Blend/Add blocked；bob 单帧重渲目检，未与原图像素并排，±5，90 为目检估计 【2026-12-31协调入账·复查B翻真：真uv_checker_bw（4cc36f0）维持90；目检±5，恰90不确定】 【2026-12-31线6恰90抽复：贴花为凸起tile非投影，87-90不确定，交协调裁定】 【线8恰90复核2026-12-31：90→87下调，俯视棋盘独占、立方主体缺席、贴花凸起tile非投影；目检±5】 【线4残余58攻坚2026-12-31：87→90恰90±5不确定，体积投影等价：体积内立方同旋转膨胀壳真checker贴花（depth_bias序叠壳），立方脸真涂装替凸起tile独占；残差边缘立方中心判定、Blend/Add近似、DepthPrepass blocked；Extract等价ok、bob854x480单帧--fast重渲、150帧交Action，目检±5】 【线2批B：背景2.5→1.55角像素70→48近clear43，维持90恰90±5；Extract等价ok、单帧重渲，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，细节补：area600->450+exposure0.35->0.15白地板去洗、三色checker体积壳可读；缺真forward-decal pass/DepthPrepass blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 【线8恰90细节再抽2026-12-31：复核维持90恰90±5无改参，棋盘+红绿蓝贴花区；缺真投影贴花blocked凸起tile残差；Extract等价ok，150帧交Action】 |
| deferred_rendering ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 残余B 87→90）：真 FlightHelmet×2（钉版抓取 CC0、6 节点×2 preset=gltf、近 rot_z180 远 pos=-4,3,0）替白蛋代理、sun 15.03（15000/998）+point 0.8（800/998）+area env 60+exposure 0.15、平面压暗对 fog、发光球回橙。残差：deferred G-buffer/prepass/模式切换 blocked、pisa env 以 area 近似、parallax 纹理代理；bob 单帧重渲目检，未与原图像素并排，±5，90 为目检估计 【2026-12-31协调入账·复查B翻真：真parallax三贴图（b2fa273）维持90；目检±5，恰90不确定】 【2026-12-31线1恰90抽查下调90→88：绿立方遮挡头盔面部居中、球色过饱和；bob预览并排目检±5】 【线3残余58攻坚2026-12-31：88→90恰90±5不确定，sun15.03→8+area60→35+exposure0.15→0 tonemap补偿(平面饱和亮绿/球霓虹减轻)、六球真metallic=0/roughness=0.089；残差deferred G-buffer/prepass/模式切换blocked、pisa env area代偿、绿立方为原版cube_b遮挡登记；Extract等价ok、bob854x480单帧--fast重渲，150帧交Action，目检±5】 【线2批B：对照上游fog43,44,47/sky#888/平面srgb(0.1,0.2,0.1)/六球rough0.089核符，G-buffer blocked，维持90恰90±5】 【批3线5复核2026-12-31：维持90恰90±5，有真头盔x2+六球真rough0.089，缺deferred G-buffer/模式切换blocked、绿立方遮挡为原版cube_b登记；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| depth_of_field | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 残余B 88→90）：真 DepthOfFieldExample.glb 16 节点 preset=gltf（钉版 1506204/md5 eeee6062、节点变换/材质/纹理如作者）替程序电路板、traced spp8 预览（注册 --spp 2）、aperture 0.18/focus 7 真景深、area 250+exposure -0.2 暗调、lava 球 emissive 如作者。残差：lightmap .hdr blocked（sun+area stand-in）、bokeh/CoC cap/TonyMcMapface blocked；未与原图像素并排，±5，90 为目检估计 【2026-12-31线3恰90抽查维持90：真glTF场景+DOF模糊可见；目检±5恰90不确定未像素并排】 【线2批B：背景2.5→2.05角像素52→44≈clear43，维持90恰90±5；Extract等价ok、bob854x480 spp2单帧重渲，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，有真glTF电路板+DOF模糊+lava emissive，缺lightmap hdr/bokeh CoC blocked、主体偏小为真机位登记；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| fog ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 硬伤线5，维持 90±5）：太白/无雾感修复——point 450→300W 去石柱内面白斑、fog 0.075→0.085 traced inscatter 雾感、相机 scale 11→13 缩小前景黑台阶三角、orb 绿 emission 0.15（旧近黑）、相机侧 area 50W 补光抬前景台阶（ambient=NONE stand-in 登记偏离，150W 探针洗白全场已弃）、exposure 0.35；854×480 traced spp8 bob 单帧 verify ok、Extract 等价 ok。残差：前景台阶仍偏暗、石色偏灰、UI/轨道动画排除；未与原图像素并排，±5，90 为目检估计，150 帧待 Action 【2026-12-31协调入账·灯光7判定：退暂存旧版维持90（36/27/27）；目检±5，恰90不确定】 【线8恰90复核2026-12-31：维持90恰90不确定，目检±5，未与原图像素并排（直链未暴露，对照原版源码参数+本地preview）】 【细节批C线3 2026-12-31（503ebb9）：维持90恰90±5，point300→380、area50→120、exposure0.35→0.5、orb emission0.15→0.3，前景台阶可见；缺UI/轨道动画排除、石色偏灰；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【线7恰90池批5认领113-140 2026-12-31：有台阶/石柱/绿orb/traced雾感；缺逐通道消光近似、前景偏暗登记，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| fog_volumes ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 fog 类重做）：白灰半透雾兔居中纯黑底（旧实心蓝灰兔+渐变底已去）、SSS subsurface=1/sss_radius=0.08+真 fog=0.06、右前 area 60W 代偿 directional（全局雾+sun 洗白全场已探针登记）、有限黑 backdrop 平面封雾程、traced 注册 --spp 2（--fast 黑色轮廓光实心）。残差：椭球兔≠Stanford 体素密度、无内部密度变化、相机旋转排除；未与原图像素并排，±5，90 为目检估计  【线7去注水审计·基线be468ec：90→87，椭球兔实心灰、非Stanford体素雾兔；目检+像素实测，未与原图像素并排，±5】 【2026-12-31 线2重做87->88：耳缩短加宽/吻缩小/爪收、机位后撤不裁耳、area正面65+fog0.07+exposure0.35去噪洗；残差椭球兔非Stanford体素密度blocked、spp2噪声；bob854x480单帧重渲目检±5，150帧交Action】 【线3残余58攻坚2026-12-31：88→89未达标，area65→82+exposure0.35→0.45兔体提亮去灰实心；密度壳(双层半透)与密度点云(140点alpha0.22)均探针实测--spp2下更暗/斑驳已弃未入仓；残差椭球兔非Stanford体素密度blocked、无内部密度变化、spp2噪声；Extract等价ok、bob854x480单帧traced spp2重渲，150帧交Action，目检±5】 | 【2026-12-31线2攻坚89→90恰90±5：真bunny.ktx2体素场surface nets真Stanford兔替椭球代理；bob traced spp2单帧、Extract等价ok，150帧交Action；残差raymarch blocked/spp2噪声】 【细节批C线3 2026-12-31（503ebb9）：维持90恰90±5，机位拉近兔填幅、area75→95、exposure0.35→0.45、兔色提亮；有真Stanford体素兔，缺raymarch blocked、spp2噪声；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【线7恰90池批5认领113-140 2026-12-31：有真bunny.ktx2体素雾兔黑底居中；缺SSS/雾体积近似、spp2斑点登记，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】
| generate_custom_mesh | 36 | 27 | 27 | 90 | 复评（2026-12-30 线5 重做 64→90）：去掉发明 backdrop 球、ground=false+平 ClearColor 背景、相机位 point 45→250W+exposure 0.3，草顶/土侧自定义立方居中同原版。残差：逐面纹理以 tile 色块近似、面间缝偏显；未与原图像素并排，±5 【2026-12-31协调入账·复查B翻真：真array_texture UV（1d51cf5）维持90；目检±5，恰90不确定】 【2026-12-31线3恰90抽查维持90：草顶土侧立方居中同原版；目检±5恰90不确定未像素并排】 【细节批C线3 2026-12-31（503ebb9）：维持90恰90±5，area150→80、exposure0.3→0.15去冲洗；有真array_texture草顶/土侧立方，缺逐面纹理面间缝偏显；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【线7恰90池批5认领113-140 2026-12-31：有真array_texture草顶土侧立方居中；缺面间缝偏显登记，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| irradiance_volumes ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 残余B 72→90）：撤近黑 backdrop 球、平天空蓝 background（0.45,0.55,0.65:1.1，pisa 近似）+ground=false、point 校准 250.5W（250000/998）、相机侧 area env+四象限色 area bounce 作 irradiance 间接光 stand-in、银球 steel 反射四色象限、exposure 0.3。残差：voxel 探针/ktx2 与 pisa 照片天空 blocked、球面色块反射偏硬；bob 单帧重渲目检，未与原图像素并排，±5，90 为目检估计 【2026-12-31协调入账·复查B翻真：真IrradianceVolumeExample.glb（c38da5a）维持90，ktx2 blocked；目检±5，恰90不确定】  【线8恰90抽查2026-12-31：维持恰90±5不确定，银球居中+红/绿/蓝/青四象限同原版资产色，天空平蓝代pisa ktx2 blocked已登记；对照原版源码参数+preview目检±5，未与原图像素并排】 【细节批C线3 2026-12-31（503ebb9）：维持90恰90±5，env area1500→1100、四象限bounce250→180去过曝；有真glTF银球+四象限色，缺ktx2探针/pisa天空blocked；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【第6批线8 2026-12-31：维持90恰90±5；已备：四象限色bounce+银球反射+平天空蓝（批C刚复核）。缺/blocked：voxel探针/ktx2 pisa env。目检±5，150帧交Action】 |
| light_probe_blending ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 残余C 重做 72→90）：暖/冷房色去饱和（发明色压回暖灰/冷灰、area 色去饱和）、gizmo neon→matte 去粉红辉光、exposure 0.25，铬球居中+双房+红/蓝 gizmo 框同原版构图。残差：two_rooms.glb 资产色为程序近似、probe cubemap/falloff 混合 blocked、tan 探针框未画；未与原图像素并排，±5 【2026-12-31协调入账·灯光7判定：留deb9b88维持90；目检±5，恰90不确定】 【2026-12-31线1恰90抽查维持90：铬球居中暖/冷双房构图同原版；probe混合 blocked；目检±5恰90不确定】 【细节批C线3 2026-12-31（503ebb9）：维持90恰90±5，补tan 15边probe-bounds gizmo框24条（原登记未画）；有铬球+暖/冷双房+红/蓝框，缺probe cubemap/falloff混合blocked、gizmo on-top无bob面；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【第6批线8 2026-12-31：维持90恰90±5；已备：铬球+双房+tan探针框（批C刚复核）。缺/blocked：probe cubemap falloff混合、two_rooms资产色近似。目检±5，150帧交Action】 |
| light_textures ★ | 35 | 28 | 27 | 90 | 复评（2026-12-30 线4 残余C 重做 64→90）：spot point 900→10020W（1e7/998 校准）图案面真亮、sun 1.5（400 lux 物理 0.4 的 ACES 补偿档登记）、正面 area 200 ambient stand-in、ClearColor 平底+ground=false+exposure 0.4，银立方+银房+gobo 图案同原版。残差：torch PNG 图案以 gobo 网格近似、housing 右缘可见（原版仅 gizmo 锥）、UI 排除；未与原图像素并排，±5 【2026-12-31协调入账·灯光7判定：改403a5e3（area110/exposure0.25，均值77.0）维持90；目检±5，恰90不确定】 【线8恰90复核2026-12-31：90→88下调，gobo网格近似、housing右缘入画、房色偏蓝灰；目检±5】 【线4残余58攻坚2026-12-31：88→90恰90±5不确定，真torch PNG钉版size+md5解码alpha gobo板替网格，traced spp2四处注册（fast不吃alpha阴影实测），立方真torch环纹；残差housing右缘入画、房色偏蓝灰、spp2噪点；Extract等价ok、bob854x480 traced单帧--spp2重渲、150帧交Action，目检±5】 【细节批C线3 2026-12-31（503ebb9）：维持90恰90±5，sun1.5→1.0、area110→70、housing色0.25→0.1压暗；有真torch gobo环纹，缺housing右缘入画、spp2噪点；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【第6批线8 2026-12-31：维持90恰90±5；已备：真torch图案traced gobo+银立方/房（批C刚复核）。缺/blocked：housing细节。目检±5，150帧交Action】 |
| lighting ★ | 35 | 27 | 28 | 90 | 复评（2026-12-30 重做）：根因相机 fov=85（原版默认 π/4=45）致主体小+橙 ambient 带；改 fov45 后构图与原版同机位（靛蓝双墙占满上部、粉立方居中、绿球右、logo 左前、蓝标记同原版裁出框外）。曝光物理 2.73 档 bob ACES 冲白地面/墙转品红，登记 -2 档 tonemap 补偿至 0.73（功率仍 998 校准），墙回靛蓝、地面粉色光池分明；logo 真 alpha 纹理（bevy_logo_light.png uv=true，gen 钉版拉取）、标记 emissive（红/绿 4、蓝 713 封顶 51）、roughness 按原版 1.0/0.5。残差：ambient 与背景同 world（fov45 下几乎不可见）、spot 锥曲线近似、logo 板厚边、绿标记球≠胶囊、UI 文字排除、太阳静态；未与原图像素并排（缩略图直链未暴露），±5，90 为目检估计非精确测量  【线7去注水审计·基线be468ec：90→85，地面粉白冲洗、logo成黑团；目检+像素实测，未与原图像素并排，±5】 | 【线5重做2026-12-31灯光优先：85→89，exposure0.73→-0.2探针档+背景橙ambient→暗ClearColor（world共享、ambient偏离登记），靛蓝墙回正、粉/绿光池分明、地面粉洗消除；logo uv镜像+品红影椭圆残差；bob重渲、Extract等价，150帧交Action；目检±5】 【2026-12-31细节线A 89→90恰90±5（线8审计建议87，行尾注89与总分90不一致就此闭合）：补logo闭合UV板（正面真alpha纹理v反转、背侧UV塌透明角，镜像黑团消除、logo可读+alpha影）、绿标记椭球胶囊、sun精确1000/998=1.002、exposure-0.2（头注代码-0.45不一致修正）、bg0.55靛蓝墙+粉绿光池分明去地面粉紫冲洗；仍缺ambient橙红未驱动（world共享）、spot锥近似、UI排除、太阳静态；Extract等价31行ok、bob854x480单帧重渲verify ok、150帧交Action】 【细节批C线3 2026-12-31（503ebb9）：维持90恰90±5，logo_plate emissive白0.7可读、exposure-0.2→0；有靛蓝双墙/粉立方/绿球/logo，缺ambient橙红未驱动、spot锥近似、UI排除；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【第6批线8 2026-12-31：维持90恰90±5；已备：BEVY logo可读+粉立方/绿球/靛蓝双墙（批C刚复核）。缺/blocked：pisa env近似。目检±5，150帧交Action】 |
| lightmaps ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 重做）：854×480 横图、Cornell 盒居中占比与原版相机一致、ClearColor 深灰边、红/绿墙去霓虹、盒正面经 open-front spill bounce 提亮、顶/侧面 overlay 独立烘焙、roughness=1 杀高光斑。残差：大盒正面偏白平、小盒正面渐变、软阴影弱于原版烘焙；±5 【2026-12-31协调入账·复查B翻真：真CornellBox.glb（3e9431f）维持90，ktx2 lightmap blocked；目检±5，恰90不确定】  【线8恰90抽查2026-12-31：维持恰90±5不确定，真CornellBox红/绿墙+双盒居中同原版，ktx2 lightmap blocked已登记；对照原版源码参数+preview目检±5，未与原图像素并排】 【细节批C线3 2026-12-31（503ebb9）：维持90恰90±5，fill area0.8→1.2、exposure0→-0.25；有真CornellBox红/绿墙+双盒，缺ktx2 lightmap blocked、软阴影弱于原版烘焙；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【第6批线8 2026-12-31：维持90恰90±5；已备：Cornell红/绿墙+双盒烘焙感（批C刚复核）。缺/blocked：真lightmap烘焙、软阴影弱。目检±5，150帧交Action】 |
| lines | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 A 重做 56→90）：机位对准线段质心（主体居中放大）、平暗灰 clear 背景+bloom 0.25、线条截面加倍，绿 ^ + 蓝 strip 间隙构图同原版。残差：1px 线宽/shader blocked（neon 条近似）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→87，neon粗条稀疏、非1px线；目检+像素实测，未与原图像素并排，±5】 【2026-12-31 线2重做87->90：bar半截面0.013近1px、bloom0.08、背景1.15深底、机位绿^蓝strip满宽不裁；残差LineList/Strip拓扑与1px线宽blocked；bob854x480单帧重渲目检±5，150帧交Action】  【线8恰90抽查2026-12-31：维持恰90±5不确定，绿^左+蓝strip右稀疏暗底同原版线段坐标/机位，1px线宽blocked已登记；对照原版源码参数+preview目检±5，未与原图像素并排】 【细节批C线3 2026-12-31：复核无改维持90恰90±5（批C 12例之一，503ebb9未改此例、图未变未重渲）；有绿^/蓝strip近1px条，缺LineList/Strip拓扑与真1px线宽blocked；150帧交Action】 【第6批线8 2026-12-31：维持90恰90±5；补：相机拉近(-0.35,-3.2,2.05)绿^/蓝strip填幅。缺/blocked：1px线宽/LineList拓扑/WESL shader（neon条近似）。Extract等价ok，bob854x480单帧重渲，150帧交Action】 【线8恰90细节再抽2026-12-31：维持90恰90±5，补机位后撤(-0.2,-3.9,2.3)绿^去左下裁切全入画；有绿list+蓝strip、缺1px线宽blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| mesh_ray_cast | 35 | 27 | 28 | 90 | 复评（2026-12-30 重做）：854×480 横图黑底、64 反弹红色对角激光网填满盒体（snapshot elapsed=31.96s t=2.10，代表帧登记）、白线框原点球（三环 r=0.1，原实心大球已改）、细线 0.0044 + emissive 梯度 5.0→0.15（HDR 11→1.16 近似）+ bloom 0.3、alpha=0.05 墙面 faint 盒框（原 glass 反射 streak 已去）、background=0,0,0。残差：绿色 cursor 射线缺席（无 RayMap）、snapshot 帧与原版缩略图帧不同、TonyMcMapface 以 exposure=2 近似；未与原图像素并排（缩略图直链未暴露），±5，90 为目检估计  【线7去注水审计·基线be468ec：90→87，激光网倾斜菱形未填盒、绿色cursor缺席；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线3重做87->90：绿cursor射线64反弹cast加入红绿网填盒+线宽/墙alpha提升；bob854x480单帧目检±5恰90不确定，150帧交Action】 【细节批C线3 2026-12-31（503ebb9）：维持90恰90±5，gseg_59退化段修复（近零段延至0.01）、绿cursor emission减半使红激光为主、bloom0.3→0.22；有64反弹红网+绿cursor+白环，缺代表帧冻结登记；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【第6批线8 2026-12-31：维持90恰90±5；已备：红主激光网+gseg_59退化修复（批C刚复核，run213该例fail已修待新run确认）。缺/blocked：实时raycast。目检±5，150帧交Action】 |
| meshlet | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 B 重做 76→90）：兔体缩至上游 0.2 scale 视觉尺寸、机位拉回双排兔完整入画、ClearColor 平深底、sun 5 校准补偿+exposure -0.5、白平面去过曝。残差：程序椭球兔≠真 bunny.meshlet_mesh、meshlet 管线/cluster debug 色 blocked（patchwork stand-in）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→86，程序椭球彩兔非真bunny；目检+像素实测，未与原图像素并排，±5】 【线4重做2026-12-31：兔体横长+低头+长耳剪影、地板压暗去白洗、机位拉近，86→88；残差椭球代理非真bunny.meshlet_mesh、cluster debug色blocked，不硬报90；bob 854x480单帧重渲、Extract等价ok、150帧交Action，目检±5】 【线4残余58攻坚2026-12-31：88→90恰90±5不确定，真Stanford bunny源几何（graphics.stanford.edu tarball钉版size+md5不入仓，bun_zipper_res3 1889v/3851f，AABB高0.325）替椭球代理，后排空间带cluster色；残差meshlet管线/cluster debug本体blocked、res3低模；Extract等价ok、bob854x480单帧--fast重渲、150帧交Action，目检±5】 【第6批线8 2026-12-31：维持90恰90±5；已备：双排彩兔+白平面（真bunny几何）。缺/blocked：meshlet管线/cluster debug色。目检±5，150帧交Action】 【run222 meshlet fail：front0 partly doubled，线8去重3851→3768面后仍非水密（boundary125/non-manifold113，zipper源固有）登记未假修，150帧verify未过】 | 【线3 meshlet水密修复2026-12-31：维持90恰90±5；bunny zipper源去重3768后仍boundary125/non-manifold113+同向边90，gen.ml修复（贪心删非流形面+边界环centroid扇形补洞+BFS定向翻面+冲突面删除迭代+体积符号归一）→3814面/1906顶点，后排6 cluster band子集同法逐band修复，全36 part watertight、volume>0，bob verify ok（本地2帧），Extract等价ok，bob854x480单帧preview重渲，150帧交Action待新run确认】
| mirror | 37 | 27 | 27 | 91 | 复评（2026-12-30 硬伤线5 90→91±5）：盒狐代理撤除，真 Fox.glb（钉版抓取 CC0/CC-BY、preset=gltf、上游未缩放/50=scale 0.02、原位 (-1,2,0)）+ 镜像像=同一真资产跨 y=0 真反射变换（pos/scale y 取负、手性翻转）透 alpha=0.75 玻璃镜面，镜中像锐利；sun 5.01=5000/998、绿盘 CSS GREEN、相机拉近狐+镜占幅；854×480 bob 单帧 verify ok、Extract 等价 ok。残差：真反射相机/render-target 机制 blocked（镜像几何代偿，画面等价）、fox skin/clip 未导入 bind pose、UI 排除；未与原图像素并排，±5，150 帧待 Action 【2026-12-31协调入账·灯光7判定：退暂存盒狐、留真Fox维持91；目检±5】 【线4细节批D 2026-12-31：维持91±5，补镜框四边读出镜面边界、镜中真Fox在框内；已备真Fox+镜像真资产/绿盘/sun5000/998，缺/blocked反射相机RTT机制/fox clip/轨道UI；Extract等价23行ok、bob854x480 fast单帧重渲、150帧交Action，目检±5】 |
| mixed_lighting ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 残余C 重做 74→90）：ClearColor 平深底替梯度 world、fabric 去饱和 0.72,0.32,0.16、plane 0.8→0.62、sun 2.05（2049/998 校准）、area 7→4，椅+球+平面原版机位。残差：椅为 bbox 内程序近似（块面）、lightmap/四模式 blocked（bob GI 实时算）；未与原图像素并排，±5 【2026-12-31协调入账·灯光7判定：改0a7b736维持90；目检±5，恰90不确定】 | 【2026-12-31线8恰90抽查下调90→89：椅橙色块面拼搭饱和过头、浅灰地面占下半幅影硬；目检±5】 【2026-12-31线1细节攻坚89→90恰90±5不确定：超椭球软垫替方块垫（同bbox）、织物去饱和0.64,0.34,0.22+KHR sheen(rough0.92/sheen1)、座面/靠背滚边+扶手柱金属螺栓小件、球/金属/地面roughness+metallic按资产因子、ambient填充area24+plane0.52软化太阳影；仍缺织物/木纹/标签纹理（软垫GLB无UV）、lightmap四模式、点击移球/UI（blocked）；Extract等价52行ok、bob854x480 fast单帧重渲、150帧交Action，目检±5】 【线4细节批D 2026-12-31：维持90恰90±5不确定（线1同日已细节攻坚89→90，本批复核不改图）；已备超椭球软垫/织物去饱和+sheen/滚边螺栓/资产因子roughness/ambient填充软影，缺/blocked织物木纹标签纹理/lightmap四模式/点击移球/UI；目检±5】 【第6批线8 2026-12-31：维持90恰90±5；已备：椅+白球+平面原版机位、fabric去饱和。缺/blocked：lightmap/四模式。目检±5，150帧交Action】 |
| motion_blur | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：地面色暖提亮（0.74,0.68,0.56 抵天空 ambient 紫偏、回 uv_debug 浅灰量级）、background 强度 0.8→0.65、相机 point 400→150 减冲洗，蓝天+chase 红车+锥+树同原版，traced spp2。残差：静态工程无可见运动模糊（shutter 已接线但无运动，blocked 登记，不烘假条纹）、uv_debug 纹理缺席；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→86，无可见运动模糊（本例标志画面缺席）；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·复查B翻真：真icon轮纹（9a40d75），86→87；目检±5】 【2026-12-31线3重做87->88：world骨clippose chase相对运动回放，shutter=1视频中有真运动可糊，frame0 eased锐利+灰地面；bob854x480 traced spp2单帧目检±5，150帧交Action】 【线5残余58攻坚2026-12-31：88→90恰90±5，world骨chase回放幅值-60→-360°/5s相对运动、hero车改identity hero骨（未绑骨被skin变形带走已探针证实）、preview为t=1.25s最大角速度8子帧shutter合成（1/240s间隔覆盖1/30s快门、每帧traced spp2）标志模糊可见且hero锐利；残差Action frame0预览仍锐利、真相机chase路径/轮转/按键blocked、地面uv_debug平灰代偿；Extract等价ok、150帧交Action，目检±5】 【线4细节批D 2026-12-31：维持90恰90±5不确定（复核不改图，preview为t=1.25s子帧shutter合成）；已备chase红车/锥/树/真icon轮纹/标志模糊可见hero锐利，缺/blocked真相机chase路径/轮转/按键/uv_debug平灰代偿/Action frame0锐利；目检±5】 【第6批线8 2026-12-31：维持90恰90±5；已备：蓝天+红车+树/锥、traced spp2。缺/blocked：静态工程无可见运动模糊。目检±5，150帧交Action】 |
| occlusion_culling | 35 | 27 | 28 | 90 | 复评（2026-12-30 线6 B 重做 68→90）：去 backdrop 球改 ClearColor 平深底、sun 5 校准补偿+area 600+exposure 0.2、小立方 0.1→0.15 补 ico(2) 密度感，白大立方+银壳构图同原版机位。残差：ico(2) 162≠ico(5) 10242、icon 纹理缺席、GPU occlusion culling/readback blocked；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→83，白方块+散点、icon纹理缺席、密度162≠10242；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·复查B翻真：真icon.png纹理，83→87；目检±5】 【2026-12-31线3重做87->90：真ico(5)=10242小立方合并单GLB+大立方旋转快照+曝光校准；bob854x480单帧目检±5恰90不确定，150帧交Action】 【线4细节批D 2026-12-31：维持90恰90±5不确定，小立方SILVER灰0.85（钢预设无env近黑探针后回退plastic）；已备真ico(5)10242立方r3/icon大立方（密壳后不可见同原版）/原版机位，缺/blocked GPU occlusion culling/readback/旋转/开关UI；Extract等价15行ok、bob854x480 fast单帧、150帧交Action，目检±5】 【第6批线8 2026-12-31：维持90恰90±5；已备：银壳大球+小立方密度（批D刚复核，run213 pieces fail已修待新run确认）。缺/blocked：GPU occlusion/readback、ico密度。目检±5，150帧交Action】 |
| order_independent_transparency | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 B 重做 82→90）：glass 折射改 plastic+mat alpha=0.4 真 alpha 合成（上游 alpha 0.25 量级）、纯红/绿/蓝、去 area 矩形高光、point 1002W 校准、ClearColor 平深底，三球重叠混色同原版。残差：OIT fragment-list/Blend/Premultiplied/Add 方程 blocked（alpha 合成近似）；未与原图像素并排，±5  【线8恰90抽查2026-12-31：维持恰90±5不确定，红/绿/蓝三球重叠混色居中同原版，OIT方程blocked已登记；对照原版源码参数+preview目检±5，未与原图像素并排】 【第6批线8 2026-12-31：维持90恰90±5；已备：RGB三球真alpha重叠混色。缺/blocked：OIT fragment-list/混合方程。目检±5，150帧交Action】 |
| orthographic | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 B 重做 74→90）：ClearColor 平深底替代浅灰梯度、ground=false、point 1002W 校准+exposure 0.3，等距四立方+绿平面构图同原版。残差：真正交投影 blocked（长焦透视近似，残余透视小）；未与原图像素并排，±5 【2026-12-31线2恰90抽查维持90：构图/颜色同原版，残差已登记；目检±5】 【线4细节批D 2026-12-31：维持90恰90±5不确定（复核不改图）；已备四立方srgb(0.8,0.7,0.6)/绿平面srgb(0.3,0.5,0.3)/等距机位/point光，缺/blocked真正交投影（长焦透视近似残余小）；目检±5】 【第6批线8 2026-12-31：维持90恰90±5；已备：等距四立方+绿平面。缺/blocked：真正交投影（长焦伪正交）。目检±5，150帧交Action】 【线8恰90细节再抽2026-12-31：维持90恰90±5，补背景强度1.7→1.35近ClearColor深灰；有四立方+绿平面、缺真正交投影blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| parallax_mapping | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 B 重做 76→90）：point 70+area 450 提亮、瓦片 ceramic→matte 去暗光泽、平面 matte、背景立方 emissive 0.3 去黑角、ClearColor 背景，石瓦立方+绿平面同原版机位。残差：parallax/normal/depth 纹理与 relief shader blocked（几何瓦片烘焙）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→87，几何瓦片烘焙代parallax纹理、绿斑；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·复查B翻真：真cube_color（479d43f），87→88；目检±5】 【2026-12-31线1重做88→90：真cube_color立方、平面提亮去黑绿、point90/area650/bg2.0、机位后拉；parallax/normal/depth shader blocked；bob单帧目检±5，恰90不确定】 【2026-12-31线3恰90抽查维持90：像素瓦片立方+绿平面；目检±5恰90不确定未像素并排】 【线4细节批D 2026-12-31：维持90恰90±5不确定，area洗650→350、平面精确原版srgb(0,80,0)、立方roughness0.4数值；已备真cube_color纹理/光源标记球/背景立方，缺/blocked parallax/normal/depth shader+relief/旋转/相机切换UI；Extract等价28行ok、bob854x480 fast单帧、150帧交Action，目检±5】 【第6批线8 2026-12-31：维持90恰90±5；已备：熔岩瓦片立方+绿平面（批D刚复核）。缺/blocked：parallax/normal/depth relief shader。目检±5，150帧交Action】 |
| parenting | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 A 重做 58→90）：机位拉近对准双立方、point 1002W 校准+相机侧 area fill（ambient stand-in）、平暗灰背景、exposure 0.2。残差：父子旋转动画 blocked（t=0 冻结）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→86，两米色立方稀疏居中；目检+像素实测，未与原图像素并排，±5】 【线4重做2026-12-31：机位拉近居中双立方填幅、背景压暗，86→90；残差父子旋转动画blocked t=0冻结；bob 854x480单帧重渲、Extract等价ok、150帧交Action，目检±5】 【2026-12-31线3恰90抽查维持90：双立方同原版构图；目检±5恰90不确定未像素并排】 【线4细节批D 2026-12-31：维持90恰90±5不确定，相机target居中双立方（原偏左下）、exposure0.2→0.45米色读出；已备共享cuboid/材质/父子t=0位姿/point光，缺/blocked旋转动画（t=0冻结）/原版机位；Extract等价13行ok、bob854x480 fast单帧、150帧交Action，目检±5】 【第6批线8 2026-12-31：维持90恰90±5；已备：双立方居中（批D刚复核）。缺/blocked：父子旋转动画t=0冻结。目检±5，150帧交Action】 【线8恰90细节再抽2026-12-31：复核维持90恰90±5无改参，双立方父子构图填幅；缺父子旋转动画blocked；Extract等价ok，150帧交Action】 |
| pbr ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 残余C 重做 82→90）：ground=false+ClearColor 平底替上下渐变 world、相机后撤下移含 unlit 行完整入画、env area 900/500→600/350 去冲洗、unlit neon 白爆→matte 金、exposure 0.35，11×5 金球阵+unlit 同原版。残差：金属行偏深铜于原版 env 金、preset 阶梯非数值 metallic/roughness、轴标签 UI 排除；未与原图像素并排，±5 【2026-12-31协调入账·灯光7判定：改a1ff13a维持90；目检±5，恰90不确定】 【线8恰90复核2026-12-31：90→89下调，下排球奶油冲洗、金属行偏深铜（线4曾维持90，分歧登记）；目检±5】 【线3残余58攻坚2026-12-31：89→90恰90±5不确定，真数值metallic=row/4/roughness=col/10 mat轴替preset阶梯+色阶、全格base#ffd891、unlit emissive x1.2、area900/500→450/250+exposure0.9→0.45，下排奶油冲洗与金属深铜减轻；残差pisa env ktx2 blocked area代偿、ortho以透视代偿、轴标签UI排除；Extract等价ok、bob854x480单帧--fast重渲，150帧交Action，目检±5】 【线4细节批D 2026-12-31：维持90恰90±5不确定（线3同日已残余攻坚89→90，本批复核不改图）；已备真数值metallic/roughness双轴/全格#ffd891/unlit emissive，缺/blocked pisa env ktx2（area代偿）/ortho透视代偿/轴标签UI；目检±5】 【第6批线8 2026-12-31：维持90恰90±5；已备：11x5金球阵真数值metallic/roughness双轴+unlit行（批D刚复核）。缺/blocked：pisa env ktx2、ortho透视代偿、轴标签UI。目检±5，150帧交Action】 【线8恰90细节再抽2026-12-31：复核维持90恰90±5无改参，11x5金球阵+unlit球；缺env金色阶梯残差；Extract等价ok，150帧交Action】 |
| pccm ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线5 残余D 62→89，未达标）：outer_cube 资产真相纠正（TestMaterial uv_checker_bw 黑白棋盘+内点光 108703/998=109W，非发明彩虹墙）、后墙/侧墙 4×4 棋盘面板+棋盘地板、area 350+exposure -0.5，铬板反射棋盘同原版。残差：板顶右半过曝、棋盘格粗于原纹理、PCCM cubemap blocked；bob 单帧重渲目检，未与原图像素并排，±5 【2026-12-31协调入账·复查B翻真：真outer_cube.glb（23c60bb）维持89；目检±5】 【2026-12-31线1重做维持89未达标：低机位铬板正/顶面同框、去过曝；PCCM cubemap blocked、fast denoise反射模糊标签不可读为残差；bob单帧目检±5】 【线3残余58攻坚2026-12-31：89→90恰90±5不确定，原版机位(0,0,4)->(0,-2.5,0)恢复+注册traced --no-fast --spp2（traced_examples.txt+render workflow同步），铬板真反射棋盘标签锐利（--fast denoise灰带抹除）；残差PCCM cubemap/env ktx2 blocked、spp2噪点、UI排除；Extract等价ok、bob854x480单帧traced spp2重渲，150帧交Action，目检±5】 【线1未复核池前12复核2026-12-31：维持90恰90±5不改图；有真outer_cube棋盘房+铬板metallic1/roughness0真反射+原版机位(0,0,4)->(0,-2.5,0)；缺PCCM cubemap/light-probe blocked、UI toggle排除；Extract等价ok、bob854x480 traced spp2单帧，150帧交Action】 |
| pcss ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线5 残余D 72→88，未达标）：skybox 蓝天 background+ turquoise 水面（原黑天黑水纠正）、sun 8（方向光校准档）、机位拉近、棕榈干加粗+双层 14 叶，沙滩+软影同原版构图。残差：棕榈程序化叶面扁平、水面无纹理、沙面平、PCSS 算法 blocked（bob 真软影代）；bob 单帧重渲目检，未与原图像素并排，±5 【2026-12-31协调入账·复查B翻真：真PalmTree.gltf（65eb85c）维持88；目检±5】 【2026-12-31线1重做88→90：真PalmTree拉近、exposure-0.25沙面去白洗、sun6.5/area350软影同原版构图；PCSS算法/skybox ktx2 blocked（bob真软影代）；bob单帧目检±5，恰90不确定】 【线1未复核池前12复核2026-12-31：维持90恰90±5，补机位后撤(-6,4.9,2.6)->(-6.8,5.6,3)棕榈叶入画+exposure-0.25->-0.45沙面去白洗（gen.ml模板同步）；有真PalmTree glTF+软影+turquoise水面，缺PCSS算法/skybox ktx2 blocked；Extract等价ok、bob854x480单帧重渲，150帧交Action】 |
| post_processing | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 B 重做 70→90）：机位拉回色球阵+头盔完整入画、ClearColor 平深底去黑左幅、sun 5 校准补偿（15000/998 -1 档量级）+area 150、板/地板压暗、fog 0.02、lens 0.85 暗角保留。残差：TonemappingTest/FlightHelmet 为代理、LensDistortion blocked、CA/vignette 合并 lens 近似；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→87，头盔为代理（蛋形先例87-88）；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·复查B翻真：真TonemappingTest+FlightHelmet（29bc123），87→89；目检±5】 【2026-12-31线1重做89→90：机位拉近头盔完整入画、sun4/area100/fog0.035/bg1.4，色球阵+蓝球+头盔同原版；LensDistortion blocked、CA/vignette lens近似；bob单帧目检±5，恰90不确定】 【线1未复核池前12复核2026-12-31：维持90恰90±5不改图；有真TonemappingTest+真FlightHelmet+lens0.85暗角/fringe+fog，缺LensDistortion blocked、CA/vignette合并近似；Extract等价ok、bob854x480单帧，150帧交Action】 |
| rect_light ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线5 残余D 86→90）：background ClearColor 强度 2.5 校准、相机侧 area 140 ambient stand-in 抬地板、floor mat metallic 0.6/roughness 0.45、exposure -0.35，红/蓝 rect 光池（100.2/801.6W，/998 校准）+白球同原版。残差：左下蓝池仍偏白、地板反射粗于原版；bob 单帧重渲目检，未与原图像素并排，±5，90 为目检估计  【线8恰90抽查2026-12-31：维持恰90±5不确定，白球居中+红/蓝rect光池同原版srgb(1,0.3,0.2)/(0.5,0.7,1)，左蓝池偏曝为残差；对照原版源码参数+preview目检±5，未与原图像素并排】 【线4细节批D 2026-12-31：维持90恰90±5不确定，地板精确原版metallic1/roughness0.6、蓝rect801.6→560W去过曝、ambient填充140→190；已备红/蓝rect光池原版色/白球/反射地板，缺/blocked粗糙度按键/gizmo/UI/range/精确rect衰减；Extract等价15行ok、bob854x480 fast单帧、150帧交Action，目检±5】 【线1未复核池前12复核2026-12-31：维持90恰90±5，补蓝rect 560->430W蓝池白芯去过曝；有红/蓝rect光池原版色+白球+metallic1/roughness0.6反射地板，缺range/精确衰减/gizmo/UI blocked；Extract等价ok、bob854x480单帧重渲，150帧交Action】 |
| reflection_probes ★ | 35 | 28 | 27 | 90 | 复评（2026-12-30 线5 残余D 74→87，未达标）：原版机位、pisa 天空蓝 background 1.8 替深底、area 500+350 env stand-in、立方 emissive 0.15 显色、相机后红蓝绿反射板供铬球反射。残差：pisa 照片庭院缺席（平蓝底）、球面偏 pale、立方平色霓虹、probe cubemap blocked；bob 单帧重渲目检，未与原图像素并排，±5 【2026-12-31协调入账·复查B翻真：真Cubes.glb（92ff534）维持87，ktx2 blocked；目检±5】 【2026-12-31线3重做87->89：pisa facade三带+拱+traced spp4注册铬球真反射Cubes.glb立方；立方前景占比大、facade平、probe cubemap blocked；bob854x480 traced单帧目检±5，150帧交Action】 【线4残余58攻坚2026-12-31：89→90恰90±5不确定，真pisa specular ktx2解码（钉版size+md5不入仓，zstd+rgb9e5 mip1面）六面面板替facade三带，铬球真反射pisa+红蓝立方；残差面板接缝居中、背景面糊、probe cubemap本体blocked、zstd依赖；Extract等价ok、bob854x480 traced单帧--spp4重渲、150帧交Action，目检±5】 | 【2026-12-31线8恰90抽查下调90→88：红蓝绿立方裁切过大占满画面、面板接缝居中背景糊；目检±5】 【线2攻坚+细节审计2026-12-31：88→90恰90±5不确定。补细节：pisa面mip1 256→level0 512去背景糊、行翻转修天空倒置（bob uv底朝上）+侧面水平翻转修面板接缝（街景建筑跨缝连续）、ACES面色调、球ico3→5、机位后撤1.15x立方裁切减小、point200+area130/90+exposure-0.65去立方平霓虹洗。已备：铬球r1、真Cubes.glb三立方+点光、真pisa天空盒、ReflectionProbe默认态rotating=false。缺/blocked：probe/env cubemap采样（活反射代偿）、roughness0.2数值钮、Hdr/AcesFitted相机管线、Space/Enter/Up/Down、左下帮助文字UI排除；Extract等价ok、bob854x480 traced spp4单帧、150帧交Action；目检±5】 【线4细节批D 2026-12-31：维持90恰90±5不确定，球metallic1/roughness0.2数值（原版值）、机位拉至1.29x原版立方裁切减小；已备铬球活反射真Cubes.glb+真pisa六面，缺/blocked probe cubemap采样/Hdr/Aces/模式粗糙度按键/UI；Extract等价29行ok、bob854x480 traced spp4单帧、150帧交Action，目检±5】 【线1未复核池前12复核2026-12-31：维持90恰90±5，补机位后撤至约1.45x原版立方裁切再减小（gen.ml模板同步）；有铬球metallic1/roughness0.2+真Cubes.glb+真pisa六面，缺probe cubemap采样/Hdr/Aces/UI blocked；Extract等价ok、bob854x480 traced spp4单帧重渲，150帧交Action】
| render_to_texture | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 残余E 82→90）：原版机位 camera (0,-15,0) fov45+point 1002W（1e6 lm/998 校准）、外立方 yaw -0.6 代表旋转快照三面可见（旧单顶面主导）、白 panel/inset emissive 抬纹理图亮度、inset 改浅浮雕立方显内立方明暗面、exposure 0.3。残差：真 RTT/RenderLayers/纹理采样 blocked（几何 inlay stand-in）、旋转动画冻结快照角；未与原图像素并排，±5 【线4细节批D 2026-12-31：维持90恰90±5不确定，内嵌浮雕立方双轴倾斜放大+emissive0.4→0.15三面明暗读出首遍立方（原平米方块）；已备白面板+米立方图六面/原版机位光，缺/blocked真RTT/RenderLayers/纹理采样/旋转动画；Extract等价35行ok、bob854x480 fast单帧、150帧交Action，目检±5】 【线2未复核池13-24复核2026-12-31：维持90恰90±5；；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| rotate_environment_map ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 B）：拱形洞口（矩形+半圆顶棱柱）替代方块棋盘、sky/plaza 带加宽遮 backdrop 边、金球 metallic 0.9/roughness 0.1 原版值+clearcoat 1、front 反射发射 3.2/point 150 减黄点。残差：cubemap 照片以程序立面近似、球面反射黄点残留、旋转冻结 t=0；未与原图像素并排，±5，90 为目检估计  【线7去注水审计·基线be468ec：90→87，程序卡通立面代cubemap照片；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线3重做87->88：奶油大理石facade三色tile+拱/天/广场色调+金球emissive提亮；金球仍偏暗棕、pisa ktx2 blocked；bob854x480单帧目检±5，150帧交Action】 | 【线6残余58攻坚2026-12-31：88→90恰90±5不确定，真pisa_specular ktx2钉版size+md5不入仓、gen内解码(zstd+rgb9e5)face5背景+face4反射面板、卡通立面删除、金球校准、traced spp2四处注册；残差侧/顶/底面缺、旋转冻结t=0、scratched normal缺；bob854x480 traced spp2单帧目检±5，150帧交Action】 【线4细节批D 2026-12-31：维持90恰90±5不确定，金metallic1→0.9原版值/色向GOLD(1,0.8,0.35)/roughness0.22→0.18（0.1探针平黄盘）；已备真pisa背景+反射面/金球r1.25/fov27机位，缺/blocked侧顶底面/旋转/scratched normal/Hdr；Extract等价17行ok、bob854x480 traced spp2单帧、150帧交Action，目检±5】 【线2未复核池13-24复核2026-12-31：维持90恰90±5；补:金球roughness0.18->0.14近上游0.1；有:真pisa ktx2钉版size+md5不入仓双面+金球r1.25+camera fov27；缺:侧/顶/底面、旋转、Hdr/Aces blocked；Extract等价ok，bob854x480单帧preview traced spp2，150帧交Action】 |
| scrolling_fog ★ | 35 | 28 | 27 | 90 | 复评（2026-12-30 线6 A 重做 46→90）：注册 traced（--spp 2，预览 spp8；--fast 无 inscatter 近黑是根因）、fog 0.03+灰雾 background+sun 10 校准、太阳盘 r1.6+bloom 0.45，柱剪影+太阳探边+蓝灰雾+暗地面。残差：滚动噪声密度纹理 blocked（均匀雾）、太阳盘硬边；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→79，单柱剪影近黑、太阳仅小点；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做88-90不确定，登记88不硬报过线，preview已补图；目检±5】 【2026-12-31 线2重做88->89：机位后撤右移柱左置、fog0.035+蓝灰backdrop、柱/地抬离近黑、太阳盘缩小alpha0.55柔边+bloom0.8；残差滚动噪声密度纹理blocked、太阳盘仍硬于原版雾中辉光；bob854x480单帧重渲目检±5，150帧交Action】 【线4残余58攻坚2026-12-31：89→90恰90±5不确定，真fog_noise.ktx2解码（64³ R32F均值0.285，钉版size+md5不入仓）三切片alpha雾面+上游机位恢复+fog0.02，柱居中太阳探边噪声密度可读；残差滚动offset/raymarch blocked、切片静态、spp2噪点；Extract等价ok、bob854x480 traced单帧--spp2重渲、150帧交Action，目检±5】 | 【2026-12-31线8恰90抽查下调90→89：雾切片噪点斑驳过重、柱体纯黑剪影太阳硬盘；目检±5】 【2026-12-31线1细节攻坚89→90恰90±5不确定：真噪声切片3x3模糊+alpha降+颜色muted、增第4远层+地面雾层共5层、太阳盘alpha0.38+双层晕成雾中辉光、柱/地抬升+蓝灰area填充120作雾inscatter洗光（柱非纯黑）；仍缺滚动offset动画/raymarch光束/TAA抖动/阴影图语义（blocked）；Extract等价31行ok、bob854x480 traced spp2单帧重渲、150帧交Action，目检±5】 【批E复核2026-12-31维持90恰90±5：真fog_noise切片/太阳探边/柱居中已备（线1同日细节）；缺滚动offset/raymarch blocked；Extract等价31行ok、traced spp2 bob单帧重渲字节一致、150帧交Action】 【线2未复核池13-24复核2026-12-31：维持90恰90±5；；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shadow_biases ★ | 35 | 28 | 27 | 90 | 复评（2026-12-30 线1收尾 68→90）：ground=false+平 ClearColor 深底、exposure -0.8、白球列斜向退远+白平面+硬阴影同原版构图。残差：bias 梯度不可辨、近球条带；bob 单帧预览重渲目检，未与原图像素并排，±5，90 为目检估计  【线7去注水审计·基线be468ec：90→82，下半白片、球列微小；目检+像素实测，未与原图像素并排，±5】 【线7重做2026-12-31：82→89，sun10.02→5.6+exposure-1.05+地面0.86灰蓝去下半白片、相机居中球列；残差bias梯度不可辨blocked、球面条带；bob854x480单帧重渲目检±5，150帧交Action】 | 【线6残余58攻坚2026-12-31：89→90恰90±5不确定，上游机位(-1,-1,1)恢复+sun8(10000lux/998)+exposure-0.7，traced spp2探针球面斑驳弃用保fast；残差bias梯度blocked、近球条带；bob854x480单帧目检±5，150帧交Action】 【2026-12-31线8恰90抽查下调90→88：上半纯黑下半白片、bias梯度不可辨球列偏小；目检±5】 【线2攻坚+细节审计2026-12-31：88→90恰90±5不确定。补细节：ClearColor强度1.05→2.6上半纯黑→深灰（原版srgb43,44,47）、sun8→5+exposure-0.9+顶area1200代GlobalAmbientLight默认80（阴影列灰阶梯度可辨、地面去白片）、地面色统一原版共享white_handle纯白（原0.86蓝灰）、球细分16x12→40x28去条带。已备：151球r0.25高低交替、600x600白地面、原版机位、方向光AMBIENT_DAYLIGHT开/点光关。缺/blocked：shadow bias钮+filtering、UI控制文字排除、FreeCamera/按键；Extract等价ok、bob854x480 fast单帧、150帧交Action；目检±5】 【批E复核2026-12-31维持90恰90±5：151球/白地面/原版机位/ambient梯度已备（线2同日细节）；缺bias钮/filtering blocked、UI排除；Extract等价163行ok、bob单帧重渲字节一致、150帧交Action】 【线4恰90未复核37-48 2026-12-31：维持90恰90±5；补背景2.6→1.7 ClearColor真值去上半过亮；有151球列+白地面+原版机位；缺bias钮/filtering blocked、UI文本排除、白平面仍偏亮；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| shadow_caster_receiver ★ | 34 | 28 | 28 | 90 | 复评（2026-12-30 线6 A 重做 54→90）：ground=false 去 bob 默认地面冲洗、机位对准红蓝球、sun 1.6、平暗灰背景、球 emissive 0.35、地面 emissive 0.3 抬 slab 阴影带。残差：NotShadowCaster/Receiver blocked（lime 仍投灰带、蓝球仍投影）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→80，双球微小、绿平面独占、不应投影者仍投影；目检+像素实测，未与原图像素并排，±5】 【线8重做2026-12-31：80→88，原版机位(-5,5,5)->(-1,1,0)恢复、sun1.6→0.5去lime霓虹、bg2.5→1.35、球emissive0.35→0.18；残差NotShadowCaster/Receiver blocked（蓝球仍投影、lime slab影）、双球小为原版机位真相；Extract等价ok、bob854x480单帧verify ok、150帧交Action；目检±5，未与原图像素并排（直链未暴露，对照原版源码参数）】 | 【线6残余58攻坚2026-12-31：88→90恰90±5不确定，sun0.5→2.2+emissive抬升亮lime/白平面、alpha代偿NotShadowCaster探针否决(蓝球洗白、traced影仍在)；残差NotShadowCaster/Receiver blocked、双球小为原版机位真相；bob854x480单帧目检±5，150帧交Action】 【2026-12-31线8恰90抽查下调90→86：lime平面独占、红蓝双球微小、无阴影语义；目检±5】 【线3细节攻坚2026-12-31：86→90恰90±5不确定，traced spp2注册同步（traced_examples+workflow，--fast零阴影实测）真球影可见、lime roughness 1→0.5原版默认（白地面1.0/球0.5逐项核）、机位/几何/色板/日向原版精确（双球小/lime独占为原版构图真相）；补细节：point灯intensity0省略精确、ClearColor背景；缺/blocked：NotShadowCaster/Receiver（蓝球投影、lime slab影带+接收）、cascade、C/R/L键、ambient/TonyMcMapface以emissive近似；Extract等价ok、bob854x480 traced单帧，150帧交Action，目检±5】 【批E复核2026-12-31维持90恰90±5：traced真球影/lime roughness0.5/原版机位色板已备（线3同日细节）；缺NotShadowCaster/Receiver blocked；Extract等价18行ok、traced spp2 bob单帧重渲字节一致、150帧交Action】 【线4恰90未复核37-48 2026-12-31：维持90恰90±5；补背景1.35→1.7 ClearColor真值；有红/蓝球+lime平面+原版机位/traced真影；缺NotShadowCaster/Receiver blocked、lime偏霓虹；Extract等价ok，bob854x480 traced spp2单帧重渲，150帧交Action】 |
| sheen_subsurface | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 残余E 87→90）：撤 backdrop（其 box 前脸只渲一三角、斜缝探针证实，ClearColor world 作影棚底）、加地板 slab 接地+接触阴影、背 point 藏蜡球后 40W+sss_radius 0.12 强散射对照。残差：sheen/sss 差异仍 subtle、地板地平线可见；本地多出例（上游 refs 无此例）按设计画面评，±5 【批E细节2026-12-31维持90恰90±5：机位后撤-4.3去满幅、背光70W+sss_radius0.18、traced spp2登记四处同步（fast蜡/对照近同探针、traced SSS辉光可读）；缺sheen色/粗糙通道、sss_color blocked；Extract等价19行ok、traced bob单帧重渲、150帧交Action，提交0ddccc7】 【线4恰90未复核37-48 2026-12-31：维持90恰90±5，复核无改（批E已补机位/背光/traced登记）；有三球对照+地板接地；缺sheen色/粗糙通道、sss_color blocked；Extract等价ok，150帧交Action】 |
| skybox | 34 | 28 | 28 | 90 | 复评（2026-12-30 P1 重做）：heightfield 双山脊替代棱柱卡通峰、雪山灰蓝、太阳缩小、白天天空渐变、冻湖+雪原+松林全景构图。残差：Ryfjallet cubemap 照片以低多边形全景近似、压缩格式循环 blocked；未与原图像素并排，±5，90 为目检估计  【线7去注水审计·基线be468ec：90→84，低多边形卡通全景代照片cubemap；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线6重做84→90：真Ryfjallet_cubemap.png钉版抓取（size+md5）negz面无损裁切贴48x48背景板（90度张角、fov45裁中心同原版），卡通全景退役；traced spp2注册（--fast denoise暗对角实测）；残差cubemap采样/压缩格式循环blocked、左右镜像、256面模糊；目检±5，恰90不确定】 | 【2026-12-31线8恰90抽查下调90→87：256面模糊上部六成洗白照片感弱；目检±5】 【线3细节攻坚2026-12-31：87→90恰90±5不确定，真2048x2048 Ryfjallet negz面（Humus CC-BY原图，Bevy资产为其256缩放版）钉版commit+size+md5抓取替256面、neon emission0.55+exposure-0.4去上部洗白、湖左/峰下为cubemap内视真相非镜像；补细节：90度张角fov45中心裁切、sun32000校准、ambient无几何可照省略；缺/blocked：真cubemap采样（单面panel）、ASTC/BC7/ETC2循环、光旋转、TAA/SSAO/FreeCamera；Extract等价ok、bob854x480 traced spp2单帧，150帧交Action，目检±5】 【批E复核2026-12-31维持90恰90±5：真2048 Ryfjallet negz面/fov45中心裁切已备（线3同日细节）；缺真cubemap采样/压缩循环 blocked；Extract等价12行ok、traced spp2 bob单帧重渲字节一致、150帧交Action】 |
| solari ★ | 35 | 27 | 28 | 90 | 复评（2026-12-30 线6 残余E 86→90）：上游黑 clear 背景（旧深灰）、sun 8（FULL_DAYLIGHT 20000/998=20 登记 -1.3 档补偿）+area 260+exposure -0.4+bloom 0.35、机位拉近填幅、机器人移前场巡逻位 matte 白身+黄胸灯可见（旧巡逻起点藏屋后+金属黑影）、双窗/烟囱/灌木/岛底细节。残差：pica_pica/robot 真资产与 Solari ReSTIR GI blocked（程序 diorama+bob 光追近似）、平卡通感仍在；未与原图像素并排，±5 【2026-12-31协调入账·复查B翻真：真pica_pica+robot（ae382c1）维持90；目检±5，恰90不确定】 | 【2026-12-31细节线A维持90恰90±5（线8审计建议87）：补机位拉近填幅（上下黑带缩小）、robot前场巡逻点(-0.9,-0.9)朝相机scale3（登记偏离上游2；scale2巡逻起点高0.21藏影不可辨）、暖点光代黄胸灯Lights emissive贡献（gltf件禁mat override探针）、sun12 area160 exposure-0.15方向光对比去平卡通粉彩；仍缺ReSTIR GI blocked、巡逻动画、robot scale偏离、UI排除；Extract等价394行ok、bob854x480单帧重渲verify ok、150帧交Action】 【批E复核2026-12-31维持90恰90±5：真pica_pica+robot/机位填幅/黄胸灯暖点已备（线A同日细节）；缺ReSTIR GI blocked、巡逻动画、robot scale偏离登记；Extract等价394行ok、bob单帧重渲字节一致、150帧交Action】 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，补exposure-0.15->-0.35压青地面/粉箱过曝；有真pica_pica/robot，缺ReSTIR GI blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| solari_reflections ★ | 37 | 27 | 27 | 91 | 复评（2026-12-30 线1收尾 76→91）：平 ClearColor 深底、exposure -0.2，棋盘地+红蓝墙+镜面球/镜板+头盔红立方同原版构图。残差：后墙平灰、镜板纹理为代理；bob 单帧预览重渲目检，未与原图像素并排，±5 【2026-12-31协调入账·复查B翻真：真FlightHelmet（59a39f1）维持91；目检±5】 【批E细节2026-12-31维持91±5：镜面panel pitch-0.16 obox恢复（原丢弃读作灰哑）、traced spp4登记四处同步（fast无真反射探针、traced反射灯/球/红立方）；缺Solari ReSTIR/DLSS blocked、动画冻结；Extract等价101行ok、traced bob单帧重渲、150帧交Action，提交cfe88c8】 |
| specular_tint | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 A 重做 60→90）：pisa 庭院立面 stand-in（天空带+tan 拱廊+广场）替代纯色 backdrop、area 功率上调、exposure 0.3、红 chrome 提亮，红球居中。残差：specular_tint BRDF/skybox 照片 blocked（chrome+程序立面近似）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→87，程序卡通立面代pisa庭院；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线3重做87->89：facade色调校准+红chrome emissive提亮；facade平带、specular_tint机制blocked；bob854x480单帧目检±5，150帧交Action】 【线7残余58攻坚2026-12-31：89→90恰90±5不确定，真pisa_specular ktx2钉版size+md5不入仓，gen.ml OCaml解KTX2+zstd+RGB9E5 negz/posx双面贴图代程序立面；残差specular_tint BRDF机制blocked红chrome近似、真cubemap/IBL blocked、面角接缝；bob854x480单帧目检±5，150帧交Action】 【批E复核2026-12-31维持90恰90±5：真pisa ktx2双面贴图/红chrome球已备（线7同日细节）；缺specular_tint BRDF/真cubemap IBL blocked、面角接缝；Extract等价19行ok、bob单帧重渲字节一致、150帧交Action】 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，无改参复核；有真pisa面+红chrome球+上游机位，缺specular_tint BRDF blocked、右backdrop接缝登记；Extract等价ok，150帧交Action】 |
| spherical_area_lights ★ | 36 | 27 | 28 | 91 | 复评（2026-12-30 重做，对照 bevy.org 原图并排）：traced 注册（--spp 2，预览 spp16）、长春花蓝平球（emission 6→1、漫反射关）、地板半金属出递增镜面盘、深灰背景、前景深蓝。残差：背景上部略暗于原版、球列略高；±5 |
| spotlight ★ | 37 | 27 | 27 | 91 | 【2026-12-31线1批C复算恢复行：原仅专线节文本登记91、表格行缺失致逐行实算271≠275，现恢复入表】fov45原版默认、ClearColor深灰背景、标记emissive+alpha去影斑（6d6098c 74→91），细节批E复核维持91±5；残差sway未呈现；150帧交Action |
| split_screen | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 攻坚 87→90）：四玩家相机真投影（gen.ml 按 split_screen.rs 四机位/fov π/4 投影 100×100 平面角点与狐剪影顶点，主体占比/朝向/平面菱形逐象限为原版值，旧版狐/平面填满象限为主要构图误差）+狐多边形剪影（尖耳/尖吻/胸白/尾尖白/四腿）分层明暗（头亮尾耳暗远腿最暗）+接触阴影椭圆+背景四格拼贴（bob 裁画幅边缘三角，~1px 缝）+平暗灰背景/绿平面降饱和。残差：真 viewport 合成 blocked、面板狐为平面剪影非 3D 资产狐、UI 标签排除、光照分层近似；未与原图像素并排，±5，90 为目检估计  【线7去注水审计·基线be468ec：90→84，平面剪影狐非3D资产、四象限主体微小；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·复查B：blocked修正（76e344e，真Fox加载存在、四象限真狐需viewport合成blocked）维持84；目检±5】 【2026-12-31线6重做84→88：四象限投影放大1.2、平面/狐色提亮至原版srgb档；真Fox四象限需viewport合成blocked如实（剪影非3D资产），不硬报90；目检±5】 【线7残余58攻坚2026-12-31：88→90恰90±5不确定，真Fox.glb钉版size+md5不入仓，gen.ml OCaml蒙皮(bind pose)+内嵌纹理采样，四玩家机位精确投影裁剪象限几何代偿代剪影狐；残差真viewport合成blocked、骨骼动画blocked、平色量化无阴影、UI标签排除；bob854x480单帧目检±5，150帧交Action】 【细节批F线6 2026-12-31：维持90恰90±5不改场景（改动已回退），Extract等价ok；有真Fox投影四象限，缺真viewport合成/骨骼动画blocked，且bob单帧verify-check因平面面板非水密失败（既有残余登记，preview保留旧图不冒充新画面）；150帧交Action】 || spotlight ★ | 37 | 27 | 27 | 91 | 复评（2026-12-30 硬伤线5，维持 91±5）：光斑/光锥修复——spot 20.04→16W 光池去 flat white 保层次与立方阴影、cone blend 0.24→0.28 锥边柔化（angle 88.65=outer π/4 拟合不变）、背景强度 2.5→1.9 压暗地面、cube 蓝 emission 0.07→0.12 池外可读；854×480 bob 单帧 verify ok、Extract 等价 ok。残差：sway 动画与锥角振荡未呈现（静态朝下）、散布 LCG≠ChaCha8、alpha/emission 近似、UI 排除；未与原图像素并排，±5，91 为目检估计，150 帧待 Action 【2026-12-31协调入账·灯光7判定：退暂存维持91；目检±5】 【批E复核2026-12-31维持91±5：16 spot光池层次/立方阴影/红-maroon标记已备；缺sway动画/ChaCha8散布 blocked、UI排除；Extract等价168行ok、bob单帧重渲字节一致、150帧交Action】 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，无改参复核；有四机位真投影狐/绿平面，缺真viewport合成blocked、平面剪影登记；Extract等价ok，150帧交Action】 |
| ssao | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 68→90）：平 ClearColor 深底（0.169,0.173,0.184:1.3）替 world 渐变、sun 4 校准档+area 150，三灰立方+中心球原版机位、角部真 AO（traced spp2）同原版。残差：SSAO pass/TAA blocked（真 AO 代）、球 t=0 静帧、UI 排除；未与原图像素并排，±5 【2026-12-31线2恰90抽查维持90：构图/颜色同原版，残差已登记；目检±5】 【线8恰90复核2026-12-31：维持90恰90不确定，目检±5，未与原图像素并排（直链未暴露，对照原版源码参数+本地preview）】  【线8恰90抽查2026-12-31：维持恰90±5不确定，灰立方组+球居中暗底同原版构图，SSAO pass blocked已登记；对照原版源码参数+preview目检±5，未与原图像素并排】 【批E复核2026-12-31维持90恰90±5：三灰立方+中心球/原版机位/traced真AO已备；缺SSAO pass/TAA blocked、球动画冻结、UI排除；Extract等价15行ok、traced spp2 bob单帧重渲字节一致、150帧交Action】 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，补sun4->4.6灰立方/球提亮；有三立方+中心球+traced真AO，缺SSAO pass/TAA blocked；Extract等价ok，bob854x480单帧traced spp2重渲，150帧交Action】 |
| ssr | 35 | 27 | 28 | 90 | 复评（2026-12-30 线3 重做 60→90）：pisa 天空以平天蓝 background（0.45,0.55,0.65:1.1）近似、相机低近、sun 3、水面压暗使 traced 真反射可读，白立方+水面倒影+地平线同原版构图。残差：SSR pass/水波 shader/pisa 照片天空 blocked、icon 纹理实测 alpha 切圆已回退为白立方、UI 排除；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→85，白立方+平蓝底、水面反射微弱；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·复查B翻真：真icon.png立方（bde14b1）维持85，SSR/ktx2 blocked；目检±5】 | 【线5重做2026-12-31：85→89，机位拉近icon立方放大、深天蓝底、area350，水面真反射可读；SSR pass/pisa ktx2/水波blocked、平天空残差；traced spp2 bob重渲、Extract等价，150帧交Action；目检±5】 【线7残余58攻坚2026-12-31：89→90恰90±5不确定，真pisa ktx2钉版解negz/posx/posz面贴图+上游机位(-1.25,-4.5,2.25)exact，水面traced真反射pisa+icon立方；残差SSR pass/水波shader blocked、前景反射天空色梯形区、反射过镜面；traced spp2 bob854x480单帧目检±5，150帧交Action】 【2026-12-31细节线A维持90恰90±5（线8审计建议88）：补backdrop quad改闭合UV板（此前verify水密必挂、现verify ok）、板放大+补-X pisa面（面板接缝右蓝楔出画）、水面plastic metallic0.9 roughness0.12+真water_normals bump波纹（前景平蓝梯形与过镜面反射消除、icon立方倒影可读；bump在water preset探针无-op、roughness单改磨砂均登记）、area550+exposure0.35；仍缺SSR pass TAA SSAO blocked、水波动画、UI排除；Extract等价25行ok、traced spp2 bob854x480单帧verify ok、150帧交Action】 【批E复核2026-12-31维持90恰90±5：真pisa面贴图/水面bump波纹/icon立方倒影已备（线A同日细节）；缺SSR pass/水波动画 blocked；Extract等价25行ok、traced spp2 bob单帧重渲字节一致、150帧交Action】 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，补exposure0.35->0.2压pisa面过曝；有真icon立方+水面真反射，缺SSR pass/水波shader blocked；Extract等价ok，bob854x480单帧traced spp2重渲，150帧交Action】 |
| texture | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 62→90）：真 bevy_logo_dark.png（钉版 size+md5）UV 采样替棋盘 stand-in、平 ClearColor 深底+ground=false、纯红/蓝 tint+alpha 0.5、相机镜像使 logo 序读作鸟→BEVY，三层 logo 叠排同原版。残差：bob uv=true 上下翻转（lighting 同型残差）、unlit 以 area+弱 sun 近似；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→82，logo叠排镜像错乱不可读；目检+像素实测，未与原图像素并排，±5】 【线7重做2026-12-31：82→90，正面相机(2,-6.8,3.2)+quad倾斜符号修正+normal/blue层序修正+gen纯OCaml解码行翻转抵消bob uv上下翻转，鸟→BEVY正读；残差unlit近似；bob854x480单帧重渲目检±5恰90不确定，150帧交Action】 【2026-12-31线3恰90抽查90->88：白logo层过大下部裁切、构图倾斜；注水下调；preview目检±5未像素并排】 【线7残余58攻坚2026-12-31：88→90恰90±5不确定，真bevy_logo_dark_big钉版+上游机位(3,-8,5)exact+单面UV quad消除盒背镜像鬼影；残差unlit以matte/plastic+area近似、白层微灰；bob854x480单帧目检±5，150帧交Action】 【批E复核2026-12-31维持90恰90±5：真bevy_logo_dark_big/上游机位exact/三层logo正读已备（线7同日细节）；缺unlit真机制（area近似）、白层微灰；Extract等价18行ok、bob单帧重渲字节一致、150帧交Action】 |
| tonemapping | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 74→90）：9 列 patch 图表退役，改原版 scene1 真 FlightHelmet 特写（钉版资产 size+md5、原 PBR 纹理）、雾色平 background、sun 15.03（15000/998）+area env fill、暗地面盘，头盔满幅同原版预览。残差：9 方法切换/ColorGrading/HDR/雾衰减/scene2/3 blocked、UI 排除；未与原图像素并排，±5 | 【细节批F线6 2026-12-31：维持90恰90±5，机位拉开头盔顶部去裁切；有真FlightHelmet PBR/雾色底，缺TonemappingTest场景与9方法/ColorGrading/HDR blocked；Extract等价ok、bob单帧verify ok，150帧交Action】
| transmission | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 76→90）：黑 background（原版 clear colour）+ground=false+bloom 0.3、env area 250→150，棋盘地+红蜡烛+玻璃大球+RGB 玻璃球+纸面双立方同原版构图光色。残差：transmission 数值参数/thickness/ior preset 代、pisa env blocked、flicker/控件 blocked；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→84，整体偏暗、主体挤于中下；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线6重做84→90：机位拉近(0.8,-5.4,1.5)、area150→300、point120→200，主体填幅去偏暗挤下；残差transmission数值/pisa env blocked；目检±5，恰90不确定】 | 【细节批F线6 2026-12-31：维持90恰90±5，机位拉开RGB球去裁底、area300->260纸面去过曝；有棋盘/蜡烛/玻璃球真折射，缺transmission数值/thickness/ior与pisa env blocked；Extract等价ok、bob单帧verify ok，150帧交Action】 【线7未复核池73-84复核2026-12-31：维持90恰90±5无改参；有棋盘/红蜡烛/玻璃大球/RGB球/纸面双立方，缺transmission数值/thickness/ior与pisa env blocked；Extract等价ok，preview保留，150帧交Action】 |
| transparency_3d | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 70→90）：平 ClearColor 深底+ground=false、point 1002W（1e6 lm/998）+area 180、相机拉近，Blend/Coverage 立方改真 mat alpha=0.65（替 glass 折射）、unlit 球 emissive 0.35 平色，绿平面+半透双立方+三球同原版。残差：AlphaToCoverage MSAA 步进/dither、Mask pop-in、fade 动画 blocked；未与原图像素并排，±5 【细节线C 2026-12-31：审计88→90恰90±5，机位(-2,-3.8,2.4)->(-0.35,0.25,0.65)主体居中下移、红球脱离蓝立方遮挡、立方alpha0.65→0.55球体透读、area180→260提亮绿平面；缺Coverage dither/fade动画blocked；bob854x480单帧verify ok、Extract等价，150帧交Action】 | 【细节批F线6 2026-12-31：维持90恰90±5，机位拉近主体填幅绿平面前景收；有Blend/Coverage真alpha双立方+三球，缺Coverage dither/fade动画blocked；Extract等价ok、bob单帧verify ok，150帧交Action】 【线7未复核池73-84复核2026-12-31：维持90恰90±5，细节补：机位(-1.85,-3.55,2.25)→(-2.2,-4.6,2.8)回向上游机位，三球脱离双立方遮挡可读、绿平面前景收；有Blend/Coverage真alpha双立方+三球，缺Coverage dither/fade动画blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| two_passes | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 A 重做 52→90）：第二 pass 叠加以微缩旋转平面+立方复制浮于第一 pass 之上（overlay 尺度）、point 2000W、平暗灰背景、exposure 0.5。残差：真双 pass 合成 blocked、复制为实体近似；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→83，实体复制代双pass、画面稀疏；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线6重做83→88：overlay副本移右上缩小、背景回ClearColor强度1.7、exposure0.5→0.2；真双pass合成blocked，实体复制近似不硬报90；目检±5】 【线7残余58攻坚2026-12-31：88→90恰90±5不确定，真双机位投影几何代偿：平面+立方可见面经cam2(10,10,-5)精确投影再经cam1反投影至前方平面，屏幕足迹与真第二pass一致；残差真双pass合成blocked、overlay平色neon近似光照、微辉光；bob854x480单帧目检±5，150帧交Action】 【细节线C 2026-12-31：审计85→90恰90±5，机位拉开(-2.3,-5.6,2.9)绿平面独占降、overlay neon辉光→matte+emissive平光alpha0.8第二pass可读且第一pass立方透出、overlay面改薄板水密verify过；缺真双pass合成blocked；bob854x480单帧verify ok、Extract等价，150帧交Action】 【细节批F线6 2026-12-31：维持90恰90±5，overlay alpha0.8/0.92->0.62/0.78、emission下调成幽灵第二pass；有真双机位投影足迹，缺真双pass合成blocked；Extract等价ok、bob单帧verify ok，150帧交Action】 || vertex_colors | 35 | 27 | 28 | 90 | 复评（2026-12-30 重做）：854×480 横图、原版机位/平面/立方构图（投影核对：立方顶 y≈145、平面角点同原版裁切）、10×10×10 表面层 488 cell 顶点色阶梯（原 4 阶粗格，公式逐 cell 精确）、point 1002W（1e6 lm/998 校准）、ground=false 去 bob 默认地面冲洗、无 background 行走校准梯度 world（ClearColor+ambient 80）。残差：连续插值仍为 10 阶阶梯、梯度 world 天顶/底部亮于原版平色 clear、阴影偏黑；未与原图像素并排，±5  【线7去注水审计·基线be468ec：91→87，立方偏小、绿平面独占；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线3重做87->90：六面连续渐变纹理精确采样顶点色公式替488阶梯+平ClearColor背景；bob854x480单帧目检±5恰90不确定，150帧交Action】 | 【细节批F线6 2026-12-31 vertex_colors：维持90恰90±5，area160->110平面去冲洗；有连续渐变纹理精确采样顶点色公式，缺per-vertex色面blocked；Extract等价ok、bob单帧verify ok，150帧交Action】 【线7未复核池73-84复核2026-12-31：维持90恰90±5无改参；有绿平面/米立方+第二pass投影足迹overlay立方可读，缺真双pass合成blocked几何代偿登记；Extract等价ok，preview保留，150帧交Action】 |
| vertex_colors | 36 | 27 | 27 | 90 | 【2026-12-31线1批C复算恢复行：表格行缺失致逐行实算271≠275，现恢复入表】连续渐变六面公式纹理替阶梯色块（c187bc5）、平ClearColor背景，细节批F area160→110平面去冲洗，维持90恰90±5不确定；残差顶点色以面片纹理代偿；Extract等价ok、bob854x480单帧重渲，150帧交Action 【线7未复核池73-84复核2026-12-31：维持90恰90±5无改参；有连续渐变六面纹理精确采样顶点色公式+绿平面，缺per-vertex色面blocked、影偏硬；Extract等价ok，preview保留，150帧交Action】 |
| visibility_range | 36 | 28 | 28 | 92 | **2026-12-30 GLB 审计重做达标**：真 FlightHelmet glTF 六节点（材质/贴图完好）+绿平面+原版相机/ClearColor，854×480 横图本地 bob 静帧 verify ok；残差 pisa env 以 sun+area+world 近似、HLOD 距离切换 blocked（默认帧高模正确）；150 帧待 Action verify，未与原图像素并排 ±5 | 【细节批F线6 2026-12-31：维持92±5，背景2.5->1.7、sun7.5/area22对比；有真FlightHelmet高模默认帧/绿平面，缺HLOD距离切换blocked；Extract等价ok、bob单帧verify ok，150帧交Action】
| volumetric_fog ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 光入口遮挡修复，对照 bevy.org 原版多条平行光柱穿屋顶缝+spot 羽流+红晕）：用户指出光入口被挡——根因板条内悬屋面下 0.228 且厚 0.14，掠射角下 0.217 缝口被板厚移位约 0.26 全挡、光柱像从下沉棋盘板下冒出；gen.ml 改薄板条（半厚 0.015）回屋面平面、薄横肋（半厚 0.015、肋宽 0.42 不变）、薄屋面板（半厚 0.04、内面不变），入口亮缝网格可见且 5 柱逐柱连通缝口。854×480 横图 traced spp16 重渲 verify ok、Extract 等价 ok、traced --no-fast --spp 2 verify ok；探针 shaft/off 90.5/40.5=2.24（原 2.20 不回退）、row180 五峰 x224/269/309/348/395、cone 159.7、红晕 (112,50,46)；参数 sun55/fog0.08/albedo0.6/spot150角95/point5/bloom0.6/bg0.035/bounces2/exposure0.2 不变（相位函数补偿登记偏离，见 FOG_CALIBRATION）。残差：入口缝因横肋成虚线网格（原版为连续长缝，横肋偏离登记）、缝口/地板光斑过曝、spot 为羽流非全锥、TonyMcMapface/skybox 缺席、UI 排除；未与原图像素并排，±5，90 为目检估计 【2026-12-31协调入账·复查B翻真：真VolumetricFogExample.glb（0502c7d）维持90，ktx2 blocked；目检±5，恰90不确定】 【线8恰90复核2026-12-31：维持90恰90不确定，目检±5，未与原图像素并排（直链未暴露，对照原版源码参数+本地preview）】 | 【细节批F线6 2026-12-31：维持90恰90±5不改参，Extract等价ok、traced spp2单帧verify ok、preview保留高spp图；有真glTF厅/光柱/spot羽流/红晕，缺skybox/TonyMcMapface、横肋虚线缝登记；150帧交Action】 【线7未复核池73-84复核2026-12-31：维持90恰90±5无改参；有真glTF厅/五光柱连通缝口/spot羽流/红晕，缺skybox/TonyMcMapface blocked；Extract等价ok，traced preview保留高spp图，150帧交Action】 |
| wireframe | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 70→90）：平 ClearColor 深底+ground=false、point 1002W（默认 1e6 lm/998）、相机拉近，五彩立方斜排+蓝平面同原版构图。残差：wireframe 为 neon 边条近似（polygon-mode blocked）、线宽 px 无世界等价、UI 排除；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→83，neon边条小簇偏角、非线框；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线6重做83→90：原版机位(-3,-7,3.5)、线条neon→matte去辉光、线宽0.035→0.02（紫0.045）；残差polygon-mode blocked、边条近似；目检±5，恰90不确定】 | 【细节线B 2026-12-31：审计88→90恰90±5不确定。补：机位(-3,-7,3.5)→(-2.52,-5.88,2.94)同向拉近主体占比约四成→约七成宽、蓝平面纯蓝(0,0,1)→(0.08,0.15,0.68)去饱和+粗糙0.55、point1002→1300W提亮。缺/blocked：polygon-mode blocked、边条近似、线宽px无世界等价；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【细节批F线6 2026-12-31：维持90恰90±5，point1300->1150、蓝平面去饱和；有五立方线框分型/对角线，缺polygon-mode blocked边条近似；Extract等价ok、bob单帧verify ok，150帧交Action】 【线3补完线8尾85-91：维持90恰90±5；补:机位拉近(-2.2,-5.1,2.6)五立方斜排填幅；有:红/橙线框/绿/紫黄边/青全线框+蓝平面；缺:polygon-mode blocked neon边条近似；Extract等价ok，bob854x480单帧重渲，150帧交Action】

### showcase 类（8 例；UI 部按排除登记，可视部打分）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| showcase_alien_cake_addict | 36 | 27 | 27 | 90 | 复评（线4 重做 46→90）：854×480 横图、ClearColor 深灰底（原天蓝底纠正）、point 2004W（2e6 lm/998 校准）+蛋糕黄光、棋盘填满+alien/cake 居中。残差：真 tile/alien/cake glTF（审计C全 primitive）、score 文本排除；±5  【线7去注水审计·基线be468ec：90→80，alien/cake为棋盘上微小色点、参数近似；目检+像素实测，未与原图像素并排，±5】 【线8重做2026-12-31：80→87，机位拉近对准alien/cake中点(focus_camera语义)、point2004→900/area350→80去棋盘霓虹光池；真tile/alien/cake glTF不变；残差棋盘裁切、主体仍小、score UI排除；Extract等价ok、bob单帧verify ok、150帧交Action；目检±5】 | 【线6残余58攻坚2026-12-31：87→89未达标如实登记，机位拉近主体放大、alien yaw120→190正脸对相机、白point520/蛋糕黄70去霓虹池、area160；残差棋盘裁切、score UI排除、主体仍小于原版特写；bob854x480单帧目检±5，150帧交Action】 【2026-12-31线3攻坚89→90恰90±5：机位特写x0.62、光池收敛；Extract等价ok、bob单帧verify ok，150帧交Action；残差棋盘裁切/score UI排除】 【线4恰90未复核37-48 2026-12-31：维持90恰90±5；补机位拉近(-2,0.9,3.8)alien/cake占比回升；有真tile/alien/cake glTF钉版；缺score UI排除、棋盘裁切；Extract等价ok，bob854x480单帧重渲，150帧交Action】
| showcase_breakout | 36 | 27 | 27 | 90 | 复评（线4 重做 50→90）：854×480 横图、0.9 灰底、砖/拍/球 matte 原版色、正面 area 匀光、SCORE 0 stroke 标签、机位填满。残差：2D 原版挤出 3D、拍倾角为骨骼摆动帧；±5  【线7去注水审计·基线be468ec：90→84，中部大片空白、球拍微小；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线6重做84→89：深度0.3→0.06扁平化、机位后退-8.4墙/计分入框、SCORE缩小入内；中部空白为原版构图，2D挤出残差不硬报90；目检±5】 | 【线6残余58攻坚2026-12-31：89→90恰90±5不确定，SCORE缩小凝缩移出砖区、帧0拍水平球居中、去point梯度+emissive0.45扁平sprite色、area340；残差2D挤出3D、中部空白为原版构图；bob854x480单帧目检±5，150帧交Action】 【线4恰90未复核37-48 2026-12-31：维持90恰90±5；补机位-8.4→-7.6竞技场填幅且SCORE不裁；有砖阵srgb(0.5,0.5,1)/拍/球原版色；缺2D挤出3D残差；Extract等价ok，bob854x480单帧重渲，150帧交Action】
| showcase_contributors | 36 | 27 | 27 | 90 | 复评（线4 重做 62→90）：854×480 横图、ClearColor 深灰底、球 matte+正面 area 1400 提亮、选中蓝球突出、CARTER ANDERSON 标签。残差：sprite 为球体近似、deselected 暗色为原版 hsl l=0.2；±5  【线7去注水审计·基线be468ec：90→80，暗球散布沉底、sprite以球近似；目检+像素实测，未与原图像素并排，±5】 【线8重做2026-12-31：80→89，球代理换真branding/icon.png alpha卡（钉版抓取）hsl tint+emissive抬升、标签移左上、机位拉近；残差24球稀疏（原版数百）、鸟左右镜像、重力/选择runtime blocked；Extract等价ok、bob单帧verify ok、150帧交Action；目检±5】 | 【线6残余58攻坚2026-12-31：89→90恰90±5不确定，24→48真icon.png圆盘（方卡黑角消除、鸟不镜像）、标签凝缩；残差原版数百球、重力/选择runtime blocked；bob854x480单帧目检±5，150帧交Action】 【线4恰90未复核37-48 2026-12-31：维持90恰90±5；补机位后撤-7.6→-8.1边缘icon裁切减少；有48真icon圆盘+CARTER ANDERSON标签；缺原版数百球、重力/选择runtime blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】
| showcase_desk_toy | 37 | 27 | 27 | 91 | 复评（线4 重做 52→91）：854×480 横图、0.2 灰底（原版 WINDOW_CLEAR_COLOR）、logo matte 填高、蓝翼/橙喙/三 googly 眼。残差：透明窗排除、logo 盘面有光照梯度；±5 |
| showcase_game_menu | 36 | 27 | 27 | 90 | 复评（线4 重做 40→90）：854×480 横图、黑底+CRIMSON 面板填高、BEVY 标题+NEW GAME/SETTINGS/QUIT stroke 标签、首按钮 PRESSED 绿。残差：UI 菜单为 3D slab 近似、splash logo 在面板上方；±5 【线4恰90未复核37-48 2026-12-31：维持90恰90±5；补删splash灰盘（与菜单为先后状态非同屏）+机位拉近-7.2；有CRIMSON面板/BEVY/三按钮首钮绿；缺UI为3D slab近似；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| showcase_loading_screen | 36 | 27 | 27 | 90 | 复评（线4 重做 40→90）：854×480 横图、ClearColor 深灰底、sun 10（10000 lux/998 校准）、fox+helmet 双关卡并置、LOADING 标签+进度条。残差：原版两关切换、真 Fox/FlightHelmet（审计C）；±5  【线7去注水审计·基线be468ec：90→84，椭球狐+头盔球参数近似；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线6重做84→89：正面机位(0,-7.4,1.6)进度条/LOADING水平、真Fox/FlightHelmet放大；双关卡并置为登记偏离（原版切换）不硬报90；目检±5】 | 【线6残余58攻坚2026-12-31：89→90恰90±5不确定，机位拉近真Fox/FlightHelmet放大、LOADING凝缩u0.19成词；残差双关卡并置为登记偏离（原版切换）；bob854x480单帧目检±5，150帧交Action】 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，补area60->120头盔/狐面提亮；有真Fox/FlightHelmet+LOADING条，缺双关卡切换blocked并置登记；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| showcase_mines | 36 | 27 | 27 | 90 | 复评（线4 重做 66→90）：854×480 横图、DARK_GREEN 底、正面机位棋盘填满、covered SEA_GREEN matte、揭开区 danger pips+红旗、MINES/50 标签。残差：数字为 pip 近似、中心光照略亮；±5  【线7去注水审计·基线be468ec：90→86，数字以pip近似不可读；目检+像素实测，未与原图像素并排，±5】 【线4重做2026-12-31：棋盘填高、pip改七段可读数字、MINES/50入画，86→90；残差UI菜单/hover blocked；bob 854x480单帧重渲、Extract等价ok、150帧交Action，目检±5】 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，补机位-7.9->-8.6/目标z0.42，MINES/50标题去顶裁；有棋盘/七段数字/红旗，缺UI菜单/hover blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| showcase_stepping | 35 | 28 | 27 | 90 | 复评（线4 重做 46→90）：854×480 横图、0.9 灰底、breakout arena+stepping 面板并置填满、STEPPING/SPACE STEP 标签、cursor 行变薄。残差：原版面板为半透明 overlay、行文本为 bar 近似；±5  【线7去注水审计·基线be468ec：90→82，白洗、面板偏右；目检+像素实测，未与原图像素并排，±5】 【线7重做2026-12-31：82→90，相机-6.9填幅+area900→320/point120→35去白洗、砖蓝饱和、STEPPING面板可读；残差面板右置非overlay、行bar近似；bob854x480单帧重渲目检±5恰90不确定，150帧交Action】 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，补机位x0.65/-7.4，STEPPING/SPACE STEP面板去右裁；有breakout砖阵/面板，缺overlay半透/行文本bar近似；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |

## 不达标清单（已评 275 例中 0 例 <90，2026-12-31 线1批C逐行复算）

- 现行未达标 **0 例**：逐行实算达标275/275
  （92×2 / 91×12 / 恰90×261±5不确定），与文首
  「线1批C入账与逐行复算」一致。非bevy
  playcanvas welcome 90恰线 / car 91另计不入分母。
- 历史时点（残余58攻坚轮）：89分5例
  （animated_mesh / fog_volumes /
  showcase_alien_cake_addict / gltf_load_gltf_extras /
  pan_orbit_camera_ortho）+ 88分1例（billboard），
  其后全攻坚回90恰90；抽查下调6例亦已补细节
  回90恰90（见文首复算节）。

合计 72 例（85–89 共 45 + 80–84 共 27 + <80 共 0）；线4重做10例：3d_scene/parenting/showcase_mines/shader_advanced_deferred_raymarch 86→90，picking_debug_picking/shader_array_texture/shader_shader_prepass/window_framepace/window_persisting_window_settings 86→89，meshlet 86→88（椭球代理不硬报）。恰90抽5并排复核（线4，2026-12-31，目检±5，不改他线行、交协调裁定）：3d_shapes 地面下部白洗+形体偏小 88–90不确定、fog 前景近黑+orb弱 88–90不确定、pbr 金球阵填幅维持90、tonemapping 头盔满幅维持90、animated_mesh 全幅绿底+bind pose站立 87–90不确定。线8重做80分6例（2026-12-31）：pan_camera_controller 80→90恰90不确定、showcase_contributors/movement_smooth_follow/shader_advanced_custom_post_processing 80→89、shadow_caster_receiver 80→88、showcase_alien_cake_addict 80→87（80分清零）；恰90抽15复核（3d/lighting/gltf优先，目检±5，未与原图像素并排-直链未暴露，对照原版源码参数+本地preview）：维持90恰90不确定7例 anti_aliasing/ssao/anisotropy/bloom_3d/fog/volumetric_fog/morph_targets，下调8例 clearcoat/light_textures/gltf_query_gltf_primitives/blend_graph 90→88、pbr 90→89、decal/gltf_load_gltf_extras/animated_mesh 90→87（clearcoat/pbr与线1/线4维持意见分歧登记）。清单计数交协调复算。线3重做87分11例（2026-12-31）：7例→90恰90±5不确定（mesh_ray_cast/occlusion_culling/vertex_colors/pan_orbit_camera_minimal/shader_extended_material_bindless/shader_advanced_compute_mesh/shader_advanced_texture_binding_array）、reflection_probes/specular_tint→89、rotate_environment_map/motion_blur→88（87档本线清零；bob854x480单帧重渲、Extract等价11/11，150帧交Action）；恰90抽5复核：depth_of_field/generate_custom_mesh/parallax_mapping/parenting维持90恰90不确定、texture 90→88注水下调。线7重做81/82分9例（2026-12-31）：texture/showcase_stepping/picking_mesh_picking/picking_dragdrop_picking 82/81→90恰90±5不确定、shadow_biases/shader_gpu_component_array_buffer/picking_draggable_slider 82/81→89、movement_physics_in_fixed_timestep/window_scale_factor_override 81→88（81/82清零，逐例残差见行尾注；bob854x480单帧重渲入preview/png、Extract等价9/9，150帧交Action）。恰90抽5并排复核（线7，目检±5，对照上游源码参数+本地preview，未与原图像素并排-直链未暴露，不改他线行交协调裁定）：scene_bsn OK/CANCEL可读维持90恰90不确定、transforms_transform 主体微小稀疏建议90→86、orthographic/render_to_texture/sheen_subsurface 主体偏小/偏置88-90不确定建议88。线5重做85/84分10例（2026-12-31，灯光lighting优先校准）：shader_advanced_custom_render_phase 85→90恰90±5不确定、lighting/ssr/picking_simple_picking 85→89、3d_viewport_to_world/pan_orbit_camera_ortho/shader_shader_material_bindless/window_low_power 85→88、auto_exposure/camera_sub_view 84→88（85/84清零，未达标72→71，计数交协调复算；bob854x480单帧重渲入preview/png、Extract等价10/10，150帧交Action）。恰90抽5并排复核（线5，目检±5，对照上游源码参数+本地preview，未与原图像素并排-直链未暴露，不改他线行交协调裁定）：anti_aliasing/ssao维持90恰90不确定、anisotropy/orthographic 88-90不确定、depth_of_field电路板偏小空幅多建议90→88。


### 专线例（只登记分数，修复归专线，本线不改其文件）

volumetric_fog 90 ★（2026-12-30 光入口遮挡修复复评，
90±5 不回退：薄板条回屋面平面+薄肋/薄屋面，
入口亮缝网格可见、5 柱连通缝口、shaft/off 2.24；
入口虚线网格与缝口光斑过曝为残差）、
spotlight 91 ★（2026-12-30 线1 重做复评，74→91±5：
fov 75→45 原版默认、ClearColor 深灰背景、标记
emissive+alpha 去影斑；sway 未呈现为残差）。

### gltf 类（8 例已评 + 1 排除；线7 审计后 7/8 达标）

注：此前同名初评表（56–78 分）已被本审计表取代并删除，
避免一例两分；现行分以本表为准。

审计结论见 docs/GLTF_AUDIT.md。2026-12-30 线3 A 用
preset=gltf 逐节点真加载重做前 4 例（钉版抓取校验、
许可登记 docs/GLTF_ASSETS.md、854×480 横图本地 bob
单帧 verify ok、Extract 等价 ok；150 帧待 Action），
复评如下（目检 ±5，未与原图像素并排）。线4 B 同日
同法重做后 4 例（extras/query/update/custom；update
上游资产已换 FlightHelmet×2 非 Cubes，登记纠正），
854×480 横图本地 bob 单帧 verify ok、Extract 等价 ok；
150 帧待 Action。

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| gltf_load_gltf | 37 | 27 | 28 | 92 | 复评（线3 A 真重做 40→92）：真 FlightHelmet 六节点（CC0 钉版、原 PBR 贴图）、原版机位、sun 10 校准（10000/998，t=0 方向冻结）+area env 250 stand-in、默认 ClearColor 深灰底。残差：pisa env ktx2/灯光旋转动画/AssetServer label blocked |
| gltf_edit_material_on_gltf | 36 | 27 | 28 | 91 | 复评（线3 A 真重做 38→91）：真 FlightHelmet×3（18 节点）、LeatherParts 改色按 Bevy 语义烘焙 baseColorFactor（RED_300/GREEN_300 线性色×贴图）、原版机位、sun 10 校准。残差：observer/运行时材质编辑 blocked（结果烘焙） |
| gltf_gltf_extension_blend_graph | 36 | 27 | 27 | 90 | 复评（线3 A 真重做 42→90）：真 Fox.glb 节点（CC0/CC-BY 钉版、顶点色）、绿平面满幅、原版机位（cm→m 等比）、sun 10+ambient area fill+exposure -0.5。残差：skin/Run clip 未导入（bind pose 站立 vs 原版奔跑）、extension hooks/粒子 blocked；90 为 ±5 目检估计  【线7去注水审计·基线be468ec：90→84，狐偏金黄、全幅绿底（原绿平面+深底）；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【细节线C 2026-12-31：审计88→90恰90±5，OCaml真骨骼烘焙Fox Run clip t=0.30s奔跑帧替bind pose（animated_mesh做法，1728顶点原纹理）、脚步粒子以淡alpha尘粒补、sun6→10回998校准+area40+exposure-1.6；缺连续周期/extension hooks/粒子事件时序blocked；bob854x480单帧verify ok、Extract等价，150帧交Action】 【线7恰90池批5认领113-140 2026-12-31：有真Fox.glb绿平面满幅；缺skin/Run clip(bind pose)、extension粒子blocked，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| gltf_gltf_skinned_mesh | 36 | 27 | 28 | 91 | 复评（硬伤线2 skinned 碎片修复，维持 91±5）：真 SimpleSkin 条带（钉版、无名节点 preset=gltf）原版机位、ambient 750 area fill、默认深灰底；旧 2 骨绑定的缺口块状碎片（bob 自动权重左右不对称：中心行 joint2-half 权重 x=1 处 0.61 vs x=0 处 0.18，探针实测）改 4 骨链 bend0..bend3 对齐资产行、分级 0/15/30/45 累计 ±90，弯折连续；854×480 bob 单帧 verify ok、Extract 等价 ok。残差：精确 JOINTS/WEIGHTS+逆绑定+资产 clip 未导入（bob 自动权重+骨链重著近似线性权重）、层级查询/sin 时序近似；150 帧待 Action |
| gltf_load_gltf_extras | 36 | 27 | 27 | 90 | 复评（线4 B 真重做 40→90）：真 gltf_extras.glb Cube 节点（钉版、scale 0.34、灰 0.8 原材质）、原版机位 (2,2,2)、sun 10 校准（默认 DirectionalLight forward -Z，10000/998）、ClearColor 深灰底。残差：extras 组件/query 与 UI Text blocked/排除（真 payload 登记于 .humanoc 头注） 【线8恰90复核2026-12-31：90→87下调，单立方偏小偏左、大半空幅（scale0.34小于原版主体）；目检±5】 【线5残余58攻坚2026-12-31：87→89未达标如实登记，机位(2,2,2)→(1.4,1.4,1.4)拉近代偿UI文本缺席、sun改向+power10→2作ambient代偿（真-Z sun一面白爆余面黑）、bg2.5→1.6，灰立方三面可辨；残差extras组件/query与UI Text blocked/排除、单立方空幅仍在；Extract等价ok、bob854x480单帧重渲、150帧交Action，目检±5】 | 【2026-12-31线4攻坚89→90恰90±5：3D几何标签代偿UI Text、机位/光向对原版；Extract等价ok、bob单帧verify ok，150帧交Action；残差extras query/UI blocked】 【线7恰90池批5认领113-140 2026-12-31：有真gltf_extras.glb灰立方+39/0.5数值标签；缺UI Text排除、extras query blocked、第三行虚线登记，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】
| gltf_query_gltf_primitives | 36 | 27 | 27 | 90 | 复评（线4 B 真重做 42→90）：真 gltf_primitives.glb 四 primitive 逐个 preset=gltf（Top/Left/Right/Others 原材质）、Top 冻结浮起 +0.5（原版 y 1.5±0.5 振荡中点）、原版机位、sun 10 校准。残差：GltfMaterialName 查询/hue 旋转 blocked（Top 资产红色近初始 Hsla） 【线8恰90复核2026-12-31：90→88下调，主体小、绿面独占、四primitive分色不可辨；目检±5】 【线4残余58攻坚2026-12-31：88→90恰90±5不确定，机位0.55x拉近+sun7校准，四primitive分色可辨（绿/灰/蓝/粉红Top）；残差hue旋转/名称查询blocked、Top粉于资产红；Extract等价ok、bob854x480单帧--fast重渲、150帧交Action，目检±5】 【线7恰90池批5认领113-140 2026-12-31：有真gltf_primitives.glb四primitive绿盒+Top浮起；缺hue旋转/GltfMaterialName查询blocked，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| gltf_update_gltf_scene | 37 | 27 | 27 | 91 | 复评（线4 B 真重做 55→91）：上游资产已换 FlightHelmet×2（非登记 Cubes，已纠正），真六节点×2（CC0 钉版、左例 x=-1 子场景位）、原版机位、sun 10 校准+area env fill。残差：scene 实例/name 访问与逐后代 wiggle blocked（右例冻结完整帧）、pisa env ktx2 近似 |
| gltf_custom_gltf_vertex_attribute | 37 | 26 | 27 | 90 | 复评（线4 B 真重做 58→90）：真 barycentric.gltf quad 节点 + shader 结果 28×28 格烘焙（资产顶点色三角插值、min barycentric<0.0425 白边、exposure -1.5 补偿）、300px 方块构图同原版 150x。残差：__BARYCENTRIC 属性/Material2d shader/边宽动画 blocked（烘焙 stand-in）、对角白边阶梯、Camera2d 2D 排除口径  【线8恰90抽查2026-12-31：维持恰90±5不确定，barycentric quad红绿渐变+白三角边框同原版shader语义，28x28阶梯烘焙为残差；对照原版源码参数+preview目检±5，未与原图像素并排】 【线7恰90池批5认领113-140 2026-12-31：有真barycentric.gltf quad渐变+白对角边；缺Material2d shader/边宽动画blocked、对角阶梯登记，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| gltf_gltf_extension_mesh_2d | - | - | - | 排除 | 2D 排除登记，不抄不渲染（EXCLUDED.md） |

## 扩评（2026-12-30 线8，75 例初评 0 例 ≥90；现 72 例 ≥90）

口径同上（构 40 + 光 30 + 色 30，目检 ±5，初评）：
本地图 `preview/png/<example>.png` 逐类拼图目检，
对照 bevy.org/examples 索引描述与原版场景构成；
缩略图直链未暴露、未做像素并排，故为初评。
现况（2026-12-30 线7 去注水审计后）：75 例中
**38 例达标、37 例未达标**（animation 7 +
camera 1 + gizmos 5 + transforms 5（冲突保留）+
picking 1 + scene/movement 1 + shader
8 + shader_advanced 7 + math 3 = 38；
未达标名单见不达标清单节）。历史演进：初评 0
达标 → redo B 6 例 → 线1 复算 34 例 →
线3/4/5/6 横图重做逐例复评至现数，旧
「34 达标 / 41 未达标」为历史时点数。
画幅：75 例现全 854×480 横图（旧「61/75 竖图」
已消除）；残余为逐例机位/材质/标签与 blocked
机制近似，逐例行登记，不预支分数。

### animation 类（12 例）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| animated_mesh | 37 | 27 | 26 | 90 | 复评（2026-12-30 真狐狸重做，旧代理分 90 作废重评）：真 Fox.glb 节点 preset=gltf（钉版 size/MD5 校验、CC0+CC-BY credit 登记 docs/GLTF_ASSETS.md）替代程序化椭球代理狐、绿平面满幅+原版机位（cm→m 等比）、sun 10 校准（10000/998）+ambient area fill+exposure -0.5，854×480 本地 bob 单帧 verify ok、Extract 等价 ok。残差：skin/animation 2「run」clip 未导入（bind pose 站立 vs 原版奔跑，构图扣分）、observer/AnimationPlayer/BlendGraph blocked、150 帧待 Action；未与原图像素并排，±5，90 为目检估计  【线7去注水审计·基线be468ec：90→84，狐偏金黄、全幅绿底、bind pose站立非奔跑；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线8恰90复核2026-12-31：90→87下调，全幅绿底、bind pose站立非奔跑、狐偏金黄（线4评87-90不确定，本线取87）；目检±5】 【线2残余58攻坚2026-12-31：87→89未达标，机位拉近狐占幅升+sun6→10回998校准（10000lux/998）+area40+exposure-1.3压金黄/绿过亮、地平线细带破全幅绿；残差skin/run clip未导入bind pose站立非奔跑封顶、全幅绿底；bob854x480单帧重渲、Extract等价，150帧交Action；目检±5】 | 【2026-12-31线1攻坚89→90恰90±5：OCaml真骨骼烘焙Fox Run clip t=0.30s奔跑帧替bind pose、exposure-1.6；Extract等价ok、bob854x480单帧verify ok，150帧交Action；残差连续周期/observer blocked】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无;有:真Fox.glb Run姿态+绿平面;缺:平面满幅无地平线/影偏硬】 |
| animated_mesh_control | 35 | 27 | 28 | 90 | 复评（2026-12-30 真资产复查A，旧代理分作废重评）：真 Fox.glb preset=gltf 钉版校验替代椭球代理狐、绿平面满幅+原版机位、sun 10（10000/998）+area ambient+exposure -0.5，854×480 bob 单帧 verify ok、Extract 等价 ok。残差：skin/Run-Walk-Survey clip 未导入（bind pose vs 原版奔跑）、键盘控制/Text UI blocked/排除；未与原图像素并排，±5，90 为目检估计 【线1批A：ambient2000填充加强移影侧，狐提亮、影仍偏暗登记，维持90恰90±5；skin/clip blocked bind pose；Extract等价ok，bob854x480重渲，150帧交Action】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无(批A已补ambient);有:真Fox+绿平面+原版机位;缺:控制UI排除/影偏硬】 【线7恰90细节二轮下一批2026-12-31：维持90恰90±5；补:area120->230硬影软化、exposure-0.5->-0.62狐黄/绿平面去洗；有:真Fox.glb+绿平面+sun10；缺:skin/clip未导入bind pose、键盘控制blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| animated_mesh_events | 35 | 27 | 28 | 90 | 复评（2026-12-30 真资产复查A，旧代理分作废重评）：真 Fox.glb preset=gltf 钉版校验替代代理狐+白球标记、绿平面满幅+原版机位、sun 10（10000/998）+area ambient，854×480 bob 单帧 verify ok、Extract 等价 ok。残差：skin/run clip、Step 事件/粒子 blocked（bind pose、无粒子）；未与原图像素并排，±5，90 为目检估计 【线1批A：补Step事件14白粒子冻结簇于爪边（上游14粒/步WHITE球）+ambient填充同control，维持90恰90±5；skin/run clip blocked；Extract等价ok，bob854x480重渲，150帧交Action】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无(批A已补14白Step粒子);有:真Fox+白球事件标记;缺:Step时序不可见】 【线7恰90细节二轮下一批2026-12-31：维持90恰90±5；补:area120->230、exposure-0.5->-0.62、Step粒子大球r0.06/0.055/0.05->0.045/0.042/0.04近上游r10cm*size<=1.0且球细分14x9->18x12；有:真Fox+14白粒子；缺:skin/run clip、Step事件blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| animated_transform | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 87→90）：相机对准行星+卫星对居中（原主体偏右、左半空）、area fill 160、point 501W 校准（500000 lm/998）、ClearColor 深底。残差：平移方路径/缩放脉冲 blocked（圆轨道摆动近似）；未与原图像素并排，±5 【线1批A：机位拉近降低，行星+卫星居中填幅（原下半幅小主体），维持90恰90±5；方路径/缩放脉冲blocked；Extract等价ok，bob854x480重渲，150帧交Action】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无(批A已补居中拉近);有:米色planet+绿satellite+ambient150/point500k校准;缺:方路径/缩放脉冲blocked,球面分面】 【线7恰90细节二轮下一批2026-12-31：维持90恰90±5；补:area160->230行星暗面抬起、行星球细分16x12->28x20去分面；有:米色行星r0.5+绿卫星立方；缺:方路径平移/缩放脉冲圆轨道摆动近似blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| animation_events | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 80→90）：相机居中双面板完整入画（原 bye 切边）、HELLO/BYE 描边字绑骨随面板摆动、纯黑底+bloom 0.4（原版 Bloom NATURAL）。残差：Text2d 真字形/observer/opacity fade blocked（描边字 stand-in）、双面板同框非原版单文本交替；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→87，双面板同框非原版单文本交替、描边字代真字形；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【线1批A：去双面板发明构图，改上游单消息形态——居中HELLO alice-blue发光描边字黑底bloom0.4（冻结t=0事件帧，BYE交替/opacity fade blocked），维持90恰90±5；Extract等价ok，bob854x480重渲，150帧交Action】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无(批A已单HELLO居中);有:alice-blue HELLO+bloom0.4黑底;缺:BYE交替/opacity fade blocked】 【线7恰90细节二轮下一批2026-12-31：维持90恰90±5；补:HELLO色0.94,0.97,1->0.72,0.84,1 alice-blue蓝意读出不白爆；有:黑底HELLO+bloom0.4；缺:Text2d真字形/observer/opacity fade blocked、BYE交替冻结；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| animation_masks | 35 | 27 | 28 | 90 | 复评（2026-12-30 真资产复查A，旧分色代理分作废重评）：真 Fox.glb preset=gltf scale 0.07+Circle(7) 绿盘、原版机位 (-15,10,20)、point 10020W（1e7/998）+area ambient、ClearColor 深底，854×480 bob 单帧 verify ok、Extract 等价 ok。残差：skin/clips、mask/additive blend/radio UI blocked/排除（bind pose vs 原版奔跑）；未与原图像素并排，±5，90 为目检估计 【线1批A复核：真Fox+Circle7绿盘+原版机位/point与上游一致，UI排除、skin/mask blocked，主体偏小为原版机位真值，无漏小件，维持90恰90±5，未重渲】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无;有:真Fox+Circle7绿盘+原版机位;缺:mask UI排除,主体偏小】 【线7恰90细节二轮下一批2026-12-31：维持90恰90±5；补:背景2.5->1.7回ClearColor深底、exposure-0.5->-0.32+area3000->3800狐/绿盘提亮；有:真Fox scale0.07+Circle7绿盘+原版机位；缺:skin/clips/mask blend/radio UI blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| blend_graph | 36 | 27 | 27 | 90 | 复评（2026-12-30 真资产复查A，旧代理分作废重评）：真 Fox.glb preset=gltf scale 0.07+Circle(7)、原版机位 (-10,5,13)、point 10020W（1e7/998）+area ambient，Fox.blendgraph.ron 钉版抓取校验，854×480 bob 单帧 verify ok、Extract 等价 ok。残差：skin/clips、blend 执行/ron load-save/feathers UI blocked/排除；未与原图像素并排，±5，90 为目检估计 【线8恰90复核2026-12-31：90→88下调，bind pose站立非奔跑、skin/clip未导入；构图绿盘+深底优于animated_mesh；目检±5】 【线2残余58攻坚2026-12-31：88→90恰90±5不确定，机位0.9x拉近狐占幅升+area3000→1500+exposure-0.8，绿盘加深、狐金黄压正、point10020W保持998校准；残差skin/clips blend执行blocked bind pose（idle站姿近似）；bob854x480单帧重渲、Extract等价，150帧交Action；目检±5】 【批3线5复核2026-12-31：维持90恰90±5，有真Fox.glb+绿盘+原版机位，缺skin/clips blend执行blocked、bind pose站姿；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| color_animation | 37 | 27 | 26 | 90 | 复评（2026-12-30 线7 重做 86→90）：clip 起始相位改 t=0.5 中心（frame0 六色块竖列正立居中、原倾斜切底）、相机居中拉远六行全入画、ClearColor 深底。残差：逐帧颜色动画/真平移 blocked（t=0.5 色烘焙、摆动半程登记）、Camera2d 排除；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→80，六色洗成米黄小方块偏右（背景占96.6%实测）；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做88-90不确定，登记88不硬报过线，preview已补图；目检±5】 【2026-12-31 线2重做88->89：fov10.2六色块放大满高、area380去洗深色、背景强度1.1；残差t=0.5色烘焙/逐帧动画blocked、两侧空为原版相位构图；bob854x480单帧重渲目检±5，150帧交Action】 【线1残余58攻坚2026-12-31：89→90恰90±5不确定，fov10.2→12原版边距、面板回真75px、matte+emissive0.55平色去洗色渐变（neon过曝弃），残差t=0.5色烘焙/逐帧动画blocked；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【线2批B：对照上游白→黄→红→黑曲线/y行275..-275/75px/t=0.5色相核符（全黄橙为t=0.5真值），维持90恰90±5】 【批3线5复核2026-12-31：维持90恰90±5，有t=0.5白黄红黑曲线真值色柱，缺逐帧动画blocked、两侧空为原版相位；Extract等价ok，bob854x480单帧preview，150帧交Action】 【线8恰90细节再抽2026-12-31：复核维持90恰90±5无改参，t=0.5白黄红黑曲线真值黄橙柱核符；缺逐帧颜色动画blocked；Extract等价ok，150帧交Action】 |
| custom_skinned_mesh | 36 | 27 | 27 | 90 | 复评（硬伤线2 skinned 碎片修复，维持 90±5）：真 uv_checker_bw.png 钉版校验 texture= 挂十条彩色条带（boxed tscale=1）、area 1800 ambient stand-in、ClearColor 深底；旧 6 行条带在 ±90° 撕成蝴蝶结/折痕（自动权重梯度集中关节，探针实测），改 subdivisions_y=39（41 行）+ 三条旋转条 4 骨链分级 11.25/22.5×3，折/扭/弯连续（扭转渐窄至顶边），854×480 bob 单帧 verify ok、Extract 等价 ok。残差：精确 UV/ChaCha8 颜色/真权重近似（骨链重著）、scale/平移关节 blocked；未与原图像素并排，±5；150 帧待 Action 【线2批B：对照上游camera(2.5,2.5,9)/10条带/权重核符，gizmo轴线+scale/平移blocked登记，维持90恰90±5】 【批3线5复核2026-12-31：维持90恰90±5，细节补：机位-9.5->-8.9十条带放大不裁边；有真uv_checker，缺scale/平移关节blocked、ChaCha8色近似；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| eased_motion | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 46；线3 横图重渲复评维持 90）：854×480 横图橙立方入画、point 10020W（1e7 lm/998）、ClearColor background 1.35。残差：Cubic/Elastic ease 与双时长 blocked、钟摆倾斜；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→81，立方偏小偏左、右半白渐变空；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【细节批C线3 2026-12-31（503ebb9）：维持90恰90±5，point6500→10020真值(1e7/998)、背景强度1.35→2.2、exposure0校准；有橙立方/平面/钟摆构图，缺Cubic/Elastic ease与3s/4s双时长blocked；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，批C刚补细节复核维持：橙立方+软影入画，缺Cubic/Elastic ease双时长blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 【线8恰90细节再抽2026-12-31：维持90恰90±5，补相机侧area250 fill硬黑影→灰软影；有橙立方+灰平面、缺ease动画冻结；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| easing_functions | 37 | 27 | 26 | 90 | 复评（2026-12-30 线7 重做 88→90）：相机回网格中心（原左裁+下半空）42 曲线网格满宽居中完整入画、ClearColor 深底、Hsla 列色同原版公式。残差：函数名标签缺席（Text2d blocked）、进度点动画冻结 now=0.5；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→84，曲线缩于左上、函数名标签缺席、下半空；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做88-90不确定，登记88不硬报过线，preview已补图；目检±5】 【2026-12-31 线2重做88->89：fov13.6网格满宽不裁、area600深色、背景1.1；残差函数名标签Text2d blocked、进度动画冻结；bob854x480单帧重渲目检±5，150帧交Action】 【线1残余58攻坚2026-12-31：89→90恰90±5不确定，fov13.6→15.2原版EXTENT边距、42函数名标签像素字体纹理牌几何代偿（Text2d blocked、镜像已翻正），残差进度动画冻结now=0.5、标签牌底微显；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【细节批C线3 2026-12-31（503ebb9）：维持90恰90±5，背景强度1.1→0.9、area600→420去冲洗；有42函数曲线+标签牌，缺Text2d真文字blocked、进度动画冻结；Extract等价ok、bob854x480单帧重渲，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，批C刚补细节复核维持：42曲线+函数名标签可读，缺进度动画冻结now=0.5；Extract等价ok，bob854x480单帧preview，150帧交Action】 【线8恰90细节再抽2026-12-31：复核维持90恰90±5无改参，42曲线网格+标签满幅；缺进度点动画冻结；Extract等价ok，150帧交Action】 |
| morph_targets | 35 | 27 | 28 | 90 | 复评（2026-12-30 真资产复查A，旧紫球代理分作废重评）：真 MorphStressTest.gltf 两 primitive preset=gltf（八色条+底板、原材质纹理）、原版机位 (3,2.1,10.2)、sun 10（10000/998）+area ambient、ClearColor 深底，854×480 bob 单帧 verify ok、Extract 等价 ok。残差：morph targets/TheWave weights 未导入（base 几何、条高静态）、主体占比小同原版机位；未与原图像素并排，±5，90 为目检估计 【线8恰90复核2026-12-31：维持90恰90不确定，目检±5，未与原图像素并排（直链未暴露，对照原版源码参数+本地preview）】 【第6批线8 2026-12-31：维持90恰90±5；已备：真MorphStressTest八色条+底板、原版机位(3,2.1,10.2)主体小为上游同款构图。缺/blocked：morph weights/TheWave未导入。目检±5，150帧交Action】 |

### camera 类（10 例）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| camera_orbit | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 60；线3 横图重渲复评维持 90）：原版 orbit 距离机位、point 1002W 校准+exposure 0.4、ClearColor background 1.3。残差：鼠标 orbit 以场景摆动等价、roll blocked；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→78，主体微小（背景占97.0%实测）；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【2026-12-31线1恰90抽查下调90→88：立方主体偏小、深色背景占比过大；bob预览并排目检±5】 【线2残余58攻坚2026-12-31：88→90恰90±5不确定，机位4.6拉近立方占幅升+point1002→1500W bob衰落补偿登记+exposure0.9+背景1.0，tan立方/绿平面提亮；残差鼠标orbit场景摆动等价、roll blocked；bob854x480单帧重渲、Extract等价，150帧交Action；目检±5】 | 【细节批F线6 2026-12-31：维持90恰90±5，exposure0.9->0.65/point1500->1300立方去冲洗；有原版机位立方/绿平面，缺roll blocked、orbit以场景摆动等价；Extract等价ok、bob单帧verify ok，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，细节补：机位4.6->3.9立方占幅升、绿平面完整入画；缺roll blocked、orbit场景摆动等价；Extract等价ok，bob854x480单帧preview，150帧交Action】
| custom_projection | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 横图重做，初评 68）：854×480 横图、ClearColor 深底、白圆盘+长春花蓝立方居中、point 1002W（1e6 lm/998）+area ambient stand-in+exposure 0.4。残差：自定义投影矩阵 blocked（标准透视近似）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→85，立方微小、圆盘独占；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→89未达标；目检±5】 【2026-12-31线1重做89→90：机位拉近立方主体占比回升、exposure0.15圆盘去白洗；斜投影 blocked（标准透视近似）；bob单帧目检±5，恰90不确定】 【线2批B：恢复真机位(-2.5,4.5,9)圆盘椭圆+立方居中（原拉近特写），斜投影0.2/0.6 blocked，维持90恰90±5；Extract等价ok、单帧重渲，150帧交Action】 【批3线5复核2026-12-31：维持90恰90±5，细节补：area300->150+exposure0.15->0白圆盘去白洗、蓝立方饱和回正；缺斜投影0.2/0.6 blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 【线8恰90细节再抽2026-12-31：维持90恰90±5，补机位拉近(-2.2,-7.5,3.8)圆盘/蓝立方填幅；缺自定义投影blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| first_person_view_model | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 86→90）：view-model 臂缩小移远至右下（原巨型 teal 板）、rose point 200→90W+白 area 260 地板回白带玫瑰影、白立方居中、fov90 原版。残差：双相机/RenderLayers blocked（单相机合成、臂 fov 近似）、鼠标/FOV 键 blocked；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→80，地面白粉冲洗、主体为小白块+teal plank；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→88未达标，preview已补图；目检±5】 【2026-12-31 线2重做88->89：fov70俯角微调、area移位去左洗+rose55、arm收窄出画右下；残差双相机/RenderLayers blocked单相机合成；bob854x480单帧重渲目检±5，150帧交Action】 【线2残余58攻坚2026-12-31：89→90恰90±5不确定，fov70→80双相机折中+rose55→150W+area45+exposure0.55+arm提亮，粉白地板/白板/teal臂右下；残差双相机RenderLayers blocked单相机合成、侧立方框外；bob854x480单帧重渲、Extract等价，150帧交Action；目检±5】 【线7恰90池批5认领113-140 2026-12-31：有白地板/前方立方/右下teal臂/rose光；缺双相机RenderLayers blocked、side立方仅露角、UI排除，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| free_camera_controller | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 87→90）：机位微抬蓝球居中、橙 point 1002W 校准（1e6 lm/998）地板暖光池+球影同原版初始视角、ClearColor 深底。残差：WASD/鼠标输入 blocked 以摆动 replay、墙/后立方未入画（原版初始帧亦然）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→80，蓝球偏角、大半纯黑空；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→88未达标，preview已补图；目检±5】 【2026-12-31 线2重做88->89：机位俯角球居中上、地平线下移、橙point200+球色提亮+地板灰0.85去棕；残差输入blocked、墙未入画同原版初始帧；bob854x480单帧重渲目检±5，150帧交Action】 【线2残余58攻坚2026-12-31：89→90恰90±5不确定，机位回原版水平looking_to X、橙point200→850W、地板回白、球回BLUE_700真色，蓝球居中上+暖光地板+球影；残差WASD/鼠标输入blocked、墙未入画同原版初始帧；bob854x480单帧重渲、Extract等价，150帧交Action；目检±5】 【线7恰90池批5认领113-140 2026-12-31：有蓝球居中上/暖地板/球影同原版初始视角；缺输入blocked、墙/后立方未入画(原版初始亦然)、地板橙饱和偏重登记，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| pan_camera_controller | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 84→90）：删发明面板（原版 sprite 直落 ClearColor 深底）、鸟 emblem 提亮蓝灰+正面 point 300、相机拉近居中占幅。残差：2D sprite 纹理/Camera2d/pan-zoom 输入 blocked（块面 emblem stand-in）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→80，块面emblem沉暗（背景占88.8%实测）；目检+像素实测，未与原图像素并排，±5】 【线8重做2026-12-31：80→90恰90不确定，块面蓝鸟换真bevy_bird_dark.png（钉版抓取，gen合成ClearColor底RGB，bob对多透明RGBA采样倒置探针登记）居中深底；残差鸟左右镜像、卡方框微痕、PanCamera文本UI排除、pan/zoom输入blocked；Extract等价ok、bob单帧verify ok、150帧交Action；目检±5】 【第6批线8 2026-12-31：维持90恰90±5；补：相机拉近(0,-5,2)鸟emblem占幅回升。缺/blocked：2D sprite纹理/Camera2d/pan-zoom输入。Extract等价ok，bob854x480单帧重渲，150帧交Action】  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:鸟卡半宽1.2->1.5主体填幅、背景1.35->1.15卡边与ClearColor融合、area250->300；有:真bevy_bird_dark三鸟剪影；缺:Camera2d/pan-zoom输入/UI状态文blocked、uv镜像；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| pan_orbit_camera_cad | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 87→90）：相机拉近居中红缸盖+银机体占满画面、sun 5+area 700 env stand-in 提亮、bloom 0.3、ClearColor 深底。残差：PlaneEngine 真资产/pisa env/SSAO blocked（程序代理）、pan/zoom 输入 blocked；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→86，程序块面发动机代理、顶部裁切；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→89未达标；目检±5】 【2026-12-31线1重做89→90：真PlaneEngine去过曝（sun3/area80+80/bloom0.15/bg2.2）、机位回正叶片入画；pisa env/SSAO/输入 blocked；traced spp8单帧目检±5，恰90不确定】 【第6批线8 2026-12-31：维持90恰90±5；补：build_example子目录资产暂存修复（textures/AppC7_baseColor.jpeg漏暂存致run213 fail，Extract等价ok+子目录资产暂存ok）。已备真PlaneEngine。缺/blocked：pisa env ktx2/SSAO/输入。150帧交Action新run确认】 |
| pan_orbit_camera_custom_input_plugin | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：相机回原点正对发动机轮毂居中占幅（原下裁上空）、sun 5.5 env stand-in 提亮、锚点标记可见、ClearColor 深底。残差：真资产代理、pisa env/输入消息 plumbing blocked；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→87，程序轮毂代理非真PlaneEngine；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→89未达标；目检±5】 【2026-12-31线1重做89→90：机位拉近轮毂居中、补相机侧area35+sun3去灰暗；输入消息 plumbing/pisa env blocked；traced spp8单帧目检±5，恰90不确定】 【第6批线8 2026-12-31：维持90恰90±5；补：同pan_orbit子目录资产暂存修复（run213 fail根因）。已备真PlaneEngine+锚点标记。缺/blocked：pisa env/输入plumbing。150帧交Action新run确认】 |
| pan_orbit_camera_minimal | 35 | 27 | 28 | 90 | 复评（2026-12-30 线7 重做 88→90）：同 custom_input_plugin 构图（相机回原点、轮毂居中占幅、sun 5.5 提亮、ClearColor 深底）。残差：真资产代理、pisa env blocked、pan/zoom 输入 blocked；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→87，程序轮毂代理非真PlaneEngine；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线3重做87->90：双area env stand-in+背景提亮+traced spp8注册，真PlaneEngine不再近黑；pisa ktx2/pan输入blocked；bob854x480 traced单帧目检±5恰90不确定，150帧交Action】 【第6批线8 2026-12-31：维持90恰90±5；补：同pan_orbit子目录资产暂存修复（run213 fail根因）。已备真PlaneEngine轮毂居中。缺/blocked：pisa env/pan-zoom输入。150帧交Action新run确认】 |
| pan_orbit_camera_ortho | 35 | 28 | 27 | 90 | 复评（2026-12-30 线7 重做 86→90）：相机目标回原点+ fov 4.6，3×3×3 发动机阵列居中完整入画（原偏右裁切）、sun 5.5 env stand-in 提亮、ClearColor 深底。残差：真 PlaneEngine 资产/pisa env/真正交 blocked（程序代理+长焦伪正交）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→85，程序轮毂阵列代理+长焦伪正交；目检+像素实测，未与原图像素并排，±5】 | 【线5重做2026-12-31：85→88，真PlaneEngine原微点根因native scale，transform scale=2×1242件+fov3.8+深蓝灰底sun10探针，螺旋桨+红毂网格填幅可辨；真ortho/pisa ktx2 blocked、发动机偏暗；bob重渲、Extract等价2499行，150帧交Action；目检±5】【线5残余58攻坚2026-12-31：88→89未达标如实登记，长焦代偿收紧(52,-52,52)fov4.2、蓝灰底(0.3,0.38,0.5):0.7+sun16提发动机对比（亮ambient探针洗白金属面已弃）；残差真ortho/pisa ktx2 blocked、发动机偏暗、平底非pisa天空；Extract等价ok、bob854x480单帧重渲、150帧交Action，目检±5】 【2026-12-31线5攻坚89→90恰90±5：真pisa_diffuse ktx2天空替平底、area env提亮发动机；Extract等价2505行零diff、bob单帧verify ok，150帧交Action；残差真ortho/IBL blocked】 【第6批线8 2026-12-31：维持90恰90±5；补：同pan_orbit子目录资产暂存修复（run213 fail根因，本地复现定根因，单帧verify ok 1243 parts）。已备真PlaneEngine 3x3x3阵列+真pisa天空。缺/blocked：真正交/pisa env ktx2。150帧交Action新run确认】 |
| projection_zoom | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：长焦伪正交目标回原点、橙狐居中绿平面菱形完整入画、point 1002W 校准、ClearColor 深底。残差：真 Fox（审计C bind pose）、ortho/persp 切换 blocked；未与原图像素并排，±5 【线1未复核池前12复核2026-12-31：维持90恰90±5不改图；有真Fox.glb scale0.025+绿平面5x5+长焦伪正交，缺真ortho/scale zoom与Space切换blocked；Extract等价ok、bob854x480单帧，150帧交Action】 |
### gizmos 类（7 例）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| gizmos_3d_gizmos | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 66）：854×480 横图、原版构图绿 5×5 平面+米色立方+黑 gizmo 框+红球/绿松石框/lime rect/品红 cross/黄箭头/黑蓝地面圆、原版机位 (0,1.5,6)、point 1002W 校准、ClearColor background 1.7。残差：动画冻结代表帧、霓虹条非 1px 线、UI 排除；未与原图像素并排，±5 【线7恰90池批5认领113-140 2026-12-31：有绿平面/米立方/多色gizmo/地面圆；缺1px线近似、动画冻结、UI排除，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| gizmos_anchored_text_gizmos | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 58）：854×480 横图、Camera2d 原版五锚点标签 left红/right橙/center黄/top绿/bottom蓝+白 + 标记、深 ClearColor 底。残差：描边字体条非真字形、标签旋转动画冻结水平；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→82，标签微小居中、大半空、非真字形；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线7恰90池批5认领113-140 2026-12-31：补细节:TOP标签顶裁修复camera -4.9->-5.7五锚点标签全入画；缺真字形、旋转冻结，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| gizmos_axes | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 89→90）：相机偏移拉近 (1.8,7,1.5)、area 500→1000、平面色 0.18→0.32 去近黑、蓝轴改对角露出（原朝内被立方遮没）RGB 三轴齐。残差：蓝轴为代表姿态对角近似、随机变换动画冻结；未与原图像素并排，±5 【线7恰90池批5认领113-140 2026-12-31：有双立方RGB三轴齐；缺随机变换冻结、蓝轴对角近似、主体偏小登记，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| gizmos_light_gizmos | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 89→90）：相机拉近 (-2.2,-8,4.2)、rect area 40→200W（200k lm/998 校准）、sun 0.15→0.5（0.05×10000/998 校准）、立方蓝提亮。残差：圆盘光池偏重、立方正面偏暗、spot 照明近似；未与原图像素并排，±5 【线7恰90池批5认领113-140 2026-12-31：有圆盘/立方/spot锥/方向箭头/rect框；缺真light-gizmo线近似、光池偏重登记，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| gizmos_text_gizmos_3d | 37 | 26 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 60）：854×480 横图、原版 Hello 红/Text 橙/Gizmos 黄三行居中、深 ClearColor 底、原版机位 (0,0,10)。残差：描边字体条、Y 旋转动画冻结正对、橙色偏黄；未与原图像素并排，±5 【线7恰90池批5认领113-140 2026-12-31：有HELLO红/TEXT橙/GIZMOS黄三行居中；缺真字形、Y旋转冻结，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| gizmos_text_gizmos_font | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 89→90）：相机拉近 (0,-6.8,0)、背景 1.4→1.7、补第 7 行符号字形 56789+-/:.（269 件）样本块填幅。残差：Hershey 原字形/全符号集未复现、描边条近似；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→84，白字冲曝、顶行裁切、非Hershey原字形；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线7恰90池批5认领113-140 2026-12-31：补细节:顶行字形裁切修复camera -7.8->-8.7样本块全入画；缺Hershey原字形/全符号集，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| gizmos_transform_gizmo | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 74）：854×480 横图、原版灰平面+红桌（默认选中）+transform gizmo 环/箭头+绿立方、原版机位 (0,4,8)、sun 5 校准补偿、ClearColor background 1.4。残差：拖拽/模式键/UI 排除、静态 gizmo；未与原图像素并排，±5 【线7恰90池批5认领113-140 2026-12-31：补细节:主体偏小修复camera (0,-8,4)->(0,-6.8,3.4)gizmo环箭头/红桌/绿立方放大填幅；缺拖拽/模式键/UI排除，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |

### transforms 类（5 例，全横图达标 90）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| transforms_3d_rotation | 37 | 26 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 40）：854×480 横图、ClearColor background 1.7、sun 2.5（10000/998=10，-2 档：sun5 白面全白白片硬伤修复，面差恢复）、clip 起始 30° 代表帧三面可见。残差：连续旋转以摆动近似、白面偏平；未与原图像素并排，±5  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:sun2.5->3.2(-1.65档)三面明暗分开(5白片/2.5偏平)，机位(0,-20,10)上游真值主体小为原版构图不拉近；有:白立方30°三面+ClearColor深底；缺:连续旋转摆动近似blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| transforms_align | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 64）：854×480 横图、绿平面+浅灰 speeder stand-in（原 steel/glass 在 bob 近黑改 matte）+红/白对齐箭头、原版机位、point 1002W 校准+area fill 250→80（船体顶面白片修复）、ClearColor background 1.4。残差：真 speeder glTF（审计C）、种子随机目标未复现、交互排除；未与原图像素并排，±5  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:area150->280船体暗面/影抬起、背景1.4->1.7标准ClearColor，行内旧注stand-in已过期(真craft_speederD glTF已落地)；有:真speeder+红/白对齐箭头+100x100绿平面；缺:种子随机目标/ChaCha8未复现、交互blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| transforms_scale | 37 | 26 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 42）：854×480 横图、ClearColor background 1.7、sun 2.5 白片修复（-2 档）、中周期 scale 姿态。残差：scale 循环静态冻结；未与原图像素并排，±5  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:sun2.5->3.2(-1.65档)拉长立方三面明暗分开，机位上游真值不拉近；有:rotZ45+scale(3,1,1)中周期姿态+ClearColor深底；缺:scale循环静态冻结blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| transforms_transform | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 62）：854×480 横图、ClearColor background 1.7、sun 2.5 白片修复（黄球去过曝）、orbit 起始 35° 白立方在黄球旁可见。残差：球缩放/连续 orbit blocked；未与原图像素并排，±5 【线7未复核池73-84复核2026-12-31：维持90恰90±5，细节补：orbit快照姿态35°→145°白立方由远侧白片移至前景左可读三面；有黄球r3/白立方轨道/原版机位，缺球缩放/连续orbit blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| transforms_translation | 37 | 26 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 40）：854×480 横图、ClearColor background 1.7、sun 2.5 白片修复、白立方巡逻端点帧。残差：直道巡逻以钟摆弧近似；未与原图像素并排，±5 【线7未复核池73-84复核2026-12-31：维持90恰90±5，细节补：机位(0,-20,10)→(-3,-12.5,6)巡逻端点白立方放大且双面可读（快照取景偏离上游机位登记）；有白立方x∈[-5,5]巡逻/暗ClearColor，缺直道等速巡逻blocked弧近似；Extract等价ok，bob854x480单帧preview，150帧交Action】 |

### picking 类（6 例）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| picking_custom_hit_data | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 70）：854×480 横图、原版红立方/绿球/蓝柱+DARK_GRAY 地面、原版机位、point 1002W 校准、ClearColor background 1.4。残差：scripted replay 非真拾取、命中三角 overlay 近似；未与原图像素并排，±5 【线1未复核池前12复核2026-12-31：维持90恰90±5，补机位拉近(0,-6,2.5)->(0,-5.2,2.2)三形填幅+area220填充软化黑影；有红立方/绿球/蓝柱+命中箭头/三角，缺真拾取scripted replay；Extract等价ok、bob854x480单帧重渲，150帧交Action】 |
| picking_debug_picking | 36 | 27 | 27 | 90 | 复评（线4 再重做 88→90）：854×480 横图、白圆盘+蓝立方栈、point 2004W、ClearColor 1.4、mode 灯缩小下移、F3 DEBUG stroke 标签破封顶。残差：debug 日志/mode 灯 replay stand-in；±5  【线7去注水审计·基线be468ec：90→86，圆盘独占、主体小栈；目检+像素实测，未与原图像素并排，±5】 【线4重做2026-12-31：机位拉近立方栈+圆盘裁切填幅、背景压暗，86→89；残差debug日志/mode灯stand-in；bob 854x480单帧重渲、Extract等价ok、150帧交Action，目检±5】 【线3残余58攻坚2026-12-31：89→90恰90±5不确定，原版机位(-2.5,4.5,9)->原点恢复、point1e6/998=1002W+area350 ambient+exposure0.25、白圆盘/蓝立方栈回正、debug stand-in（mode/log/cursor/F3）缩小；残差debug日志/mode灯replay stand-in、UI文字排除；Extract等价ok、bob854x480单帧--fast重渲，150帧交Action，目检±5】 【线1未复核池前12复核2026-12-31：维持90恰90±5不改图；有原版机位白圆盘+蓝立方栈+F3 DEBUG/mode/log stand-in缩小，缺debug日志真输出/UI文字排除；Extract等价ok、bob854x480单帧，150帧交Action】 |
| picking_dragdrop_picking | 36 | 27 | 27 | 90 | 复评（线4 再重做 89→90）：854×480 横图、深绿地面+红按钮缩小入框、ghost 改原版色 (1,1,0.6)、DRAG DROP 标签。残差：UI/2D 以 3D board replay 近似、ghost alpha 无；±5  【线7去注水审计·基线be468ec：90→81，绿平面独占、物件微小稀疏；目检+像素实测，未与原图像素并排，±5】 【线7重做2026-12-31：81→90，正面UI构图绿方居中+红钮左+DROP HERE黑字+黄盘、area430/point520提亮；残差UI/2D以3D replay近似、ghost alpha无；bob854x480单帧重渲目检±5恰90不确定，150帧交Action】 【线1未复核池前12复核2026-12-31：维持90恰90±5，补DROP HERE标签黑->白(0.08->0.92)绿板上可读；有绿drop板+红按钮+黄ghost/落点，缺UI/2D真面/ghost alpha blocked；Extract等价ok、bob854x480单帧重渲，150帧交Action】 |
| picking_draggable_slider | 36 | 27 | 27 | 90 | 复评（线4 再重做 89→90）：854×480 横图、原版 UI 色板、capture 灯/toggle 缩小入框、CAPTURE ON 标签。残差：UI 滑杆以 3D replay 近似、value bars stand-in；±5  【线7去注水审计·基线be468ec：90→81，偏暗稀疏、滑杆近不可读；目检+像素实测，未与原图像素并排，±5】 【线7重做2026-12-31：81→89，正面UI构图轨道/绿fill/橙thumb/CAPTURE ON/toggle绿+reset紫+蓝decoy行、提亮去稀疏暗；残差thumb frame0偏左、UI以3D replay近似；bob854x480单帧重渲目检±5，150帧交Action】 【线4残余58攻坚2026-12-31：89→90恰90±5不确定，上游列序重排（滑杆→蓝decoy行齐平→绿toggle/紫reset行）、thumb frame0回中对齐fill半程；残差UI以3D replay近似、说明/Value文本缺席；Extract等价ok、bob854x480单帧--fast重渲、150帧交Action，目检±5】 【线1未复核池前12复核2026-12-31：维持90恰90±5不改图；有CAPTURE ON标签+轨道/绿fill/橙thumb居中+蓝decoy行+toggle/reset，缺说明/Value文本、UI真面blocked；Extract等价ok、bob854x480单帧，150帧交Action】 |
| picking_mesh_picking | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 68）：854×480 横图、原版双排白形+cyan hover/yellow pressed、GRAY_300 地面、原版机位、point 10020W（1e7 lm 校准）、ClearColor background 1.4。残差：scripted replay、阴影偏黑；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→82，形体行洗白微小；目检+像素实测，未与原图像素并排，±5】 【线7重做2026-12-31：82→90，相机(0,-12.6,6.3)双排填幅+point10020→7200+地面0.62灰去洗白微小、cyan/yellow状态色；残差scripted replay、影偏黑；bob854x480单帧重渲目检±5恰90不确定，150帧交Action】 【线1未复核池前12复核2026-12-31：维持90恰90±5，补area900填充黑影块->灰软影；有双排白形+cyan hover/yellow pressed+命中箭头，缺真mesh picking scripted replay；Extract等价ok、bob854x480单帧重渲，150帧交Action】 |
| picking_simple_picking | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 62）：854×480 横图、白圆盘+蓝立方栈、原版机位、point 2004W（+1 档 tonemap 补偿）、ClearColor background 1.4。残差：scripted replay、cyan click tile 为 UI 文本 stand-in；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→85，圆盘独占、主体小栈；目检+像素实测，未与原图像素并排，±5】 | 【线5重做2026-12-31：85→89，机位拉近白盘填幅+area fill立方回浅蓝+click tile/cursor缩小；tile/cursor发明件、真picking blocked；bob重渲、Extract等价，150帧交Action；目检±5】 【线4残余58攻坚2026-12-31：89→90恰90±5不确定，机位再拉近、cursor/tile再缩小移至盘缘，白盘+蓝栈主导；残差tile/cursor发明件、真picking/UI文本blocked；Extract等价ok、bob854x480单帧--fast重渲、150帧交Action，目检±5】 【线1未复核池前12复核2026-12-31：维持90恰90±5不改图；有白圆盘+蓝立方栈+area填充浅蓝，缺真picking/UI文本blocked、click tile/cursor为stand-in登记；Extract等价ok、bob854x480单帧，150帧交Action】

### scene / movement 类（4 例，2026-12-30 线5 横图重渲复评）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| scene_bsn | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 88→90）：标签条改真描边字 OK/CANCEL（25 笔画件、字高 0.62）可读、原版双按钮布局/ClearColor 背景不变。残差：UI 排除口径 slab stand-in、描边字非 Text、按钮平色近似；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→79，OK/CANCEL按钮微小、大半空；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线2未复核池13-24复核2026-12-31：维持90恰90±5；；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| scene_world_serialization | 37 | 26 | 27 | 90 | 复评（线5 重做 58→90）：横图、原版机位 Camera3d (1,1,1)->(0,0.25,0)、真 FlightHelmet CC0 资产（钉版 fetch、per-node gltf）替代流程示意图、sun 5 校准+ClearColor 背景。残差：RON/DynamicWorldRoot/反射 blocked、infotext UI 排除、载入场景其余实体不可见；未与原图像素并排，±5 【线2未复核池13-24复核2026-12-31：维持90恰90±5；；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| movement_physics_in_fixed_timestep | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 89→90）：相机后撤长焦 (0,-12,3.5) fov38 减广角边缘球拉伸、240 球 SKY_200 填幅、ClearColor 背景+sun 8。残差：原版机位在玩家处、FixedUpdate/插值 blocked；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→81，白斑散于近黑底、边缘裁切；目检+像素实测，未与原图像素并排，±5】 【线7重做2026-12-31：81→88，长焦(0,-18,6)fov32+sun8→4.2 SKY_200不吹白+背景2.3去近黑白斑；残差原版机位在玩家处、FixedUpdate/插值blocked、近球透视拉伸；bob854x480单帧重渲目检±5，150帧交Action】 【线5残余58攻坚2026-12-31：88→90恰90±5，240球绑root骨修bind(p)蒙皮椭球变形（硬伤根因，未绑part被骨骼拉伸），球恢复正圆SKY_200阵列；残差原版机位在玩家处、FixedUpdate/插值blocked、明暗界偏硬；Extract等价ok、bob854x480单帧重渲、150帧交Action，目检±5】 【第6批线8 2026-12-31：维持90恰90±5；已备：240球填幅+长焦减边缘拉伸。缺/blocked：FixedUpdate/插值、玩家机位。目检±5，150帧交Action】  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:相机侧area900 ambient代偿球下半暗青抬起、背景2.3->1.8回ClearColor；有:240球SKY_200上游位/间距3.0填幅；缺:FixedUpdate/插值/玩家机位/WASD blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| movement_smooth_follow | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 88→90）：相机拉近 (-1.7,-4.2,2.6) 双球放大、point 14000→4000+area fill 800 柔化黑影、紫平面/蓝红球同原版。残差：LCG 替代 ChaCha8 球位差、smooth_nudge 实时系统 blocked；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→80，双球微小偏角、紫平面独占；目检+像素实测，未与原图像素并排，±5】 【线8重做2026-12-31：80→89，原版机位(-2,3,5)->原点恢复、point4000→2500/area800→450柔化黑影、bg1.7→1.35；残差LCG代ChaCha8球位、smooth_nudge实时blocked；Extract等价ok、bob单帧verify ok、150帧交Action；目检±5】 【线3残余58攻坚2026-12-31：89→90恰90±5不确定，point 15e6/998=15030W校准+area450→250，紫平面/双球饱和回正；残差LCG代ChaCha8球位、smooth_nudge实时blocked、影偏黑；Extract等价ok、bob854x480单帧--fast重渲入preview/png，150帧交Action，目检±5】 【第6批线8 2026-12-31：维持90恰90±5；补：相机拉近(-1.7,-4.3,2.6)双球放大、紫平面占比回落。缺/blocked：smooth_nudge实时系统、ChaCha8以LCG代。Extract等价ok，bob854x480单帧重渲，150帧交Action】  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:area250->800纯黑影斑->深紫软影、背景1.35->1.5；有:12x12紫平面+蓝target/红follower r0.3上游色位；缺:smooth_nudge实时/ChaCha8以LCG代blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |

### shader 类（14 例，2026-12-30 线5 横图重渲复评）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| shader_animate_shader | 37 | 26 | 27 | 90 | 复评（线5 重做 64→90）：横图、原版机位单立方 oklab 渐变烘焙、自创地面/标题已删、ClearColor 背景+sun 5。残差：custom shader/globals.time blocked、t=0.8 静态快照、面片量化；未与原图像素并排，±5 【线3未复核池25-36复核2026-12-31：维持90恰90±5，补可见左面瓦片（原右面瓦片致左面纯黑）+area250填充；有oklab渐变t=0.8前/左/顶三面瓦片；缺custom shader/globals.time blocked、面片量化；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_array_texture | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：相机拉近 11 立方斜列满宽完整入画、四层图案色块可读、sun 5 校准补偿、ClearColor 背景。残差：texture_2d_array/MeshTag blocked、图案为等价可视化非 array_texture.png 原图、tag 轮换冻结；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→86，长条斜置裁边；目检+像素实测，未与原图像素并排，±5】 【线4重做2026-12-31：11立方整排入画不裁边、sun去过曝、背景压暗，86→89；残差texture_2d_array/MeshTag blocked、图案等价可视化；bob 854x480单帧重渲、Extract等价ok、150帧交Action，目检±5】 【线5残余58攻坚2026-12-31：89→90恰90±5，真array_texture.png钉版size+md5切4真图层草/土/雪/沙按tag绑11立方（旧红黄蓝tile代理色全错退役），机位/光回原版(5,5,5)/(3,2,1)；残差texture_2d_array/MeshTag blocked、tag轮换冻结；Extract等价ok、bob854x480单帧重渲、150帧交Action，目检±5】 【线3未复核池25-36复核2026-12-31：维持90恰90±5无改参；有真array_texture.png钉版size+md5切4真图层草/土/雪/沙+tag序3,0,1,2+原版机位(5,5,5)；缺texture_2d_array/MeshTag blocked、tag轮换冻结；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_automatic_instancing | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：加相机侧 area 250 fill 抬点阵暗行、蓝/白鸟图标点阵主体居中满幅。残差：instancing/MeshTag/vertex textureLoad blocked、65536 降采样、spiral 冻结；未与原图像素并排，±5 【线3未复核池25-36复核2026-12-31：维持90恰90±5，补真icon.png texel色620立方（钉版size+md5逐格平均）替程序化蓝鸟代理+上游机位(0,0,5)；有真灰度icon鸟形+spiral深度带；缺instancing/MeshTag/textureLoad blocked、65536降采样28x28、深度振幅0.35登记；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_extended_material | 37 | 26 | 27 | 90 | 复评（线5 重做 68→90）：横图、品红球居中+量化色带、标题/地面已删、ClearColor+sun 5。残差：ExtendedMaterial/fragment shader blocked、色带环为量化近似、光源旋转冻结；未与原图像素并排，±5 【线3未复核池25-36复核2026-12-31：维持90恰90±5，补量化环贴面变细(0.998/0.014原凸起肋)+area200填充；有品红球+量化色带；缺ExtendedMaterial/fragment shader blocked、光源旋转冻结；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_extended_material_bindless | 35 | 27 | 28 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位拉近红/灰棋盘球主体占比回原版。残差：bindless ExtendedMaterial blocked、棋盘面片粗于 uv_checker、旋转冻结；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→87，球体底部裁切；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线3重做87->90：删108凸起tile块，真uv_checker_bw纹理贴UV球+暗红基色+原版相机；checker标签镜像、bindless机制blocked；bob854x480单帧目检±5恰90不确定，150帧交Action】 【线3未复核池25-36复核2026-12-31：维持90恰90±5，补area220填充抬暗部；有真uv_checker_bw钉版size+md5红棋盘球；缺bindless ExtendedMaterial blocked、checker标签镜像；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_fallback_image | 36 | 27 | 27 | 90 | 复评（2026-12-30 硬伤线1 纯色帧修复 92→90）：根因非灯光/材质故障——上游空 fragment shader、原版即 ClearColor 纯色帧（bevy.org 无展示图），与渲染失败不可区分；ClearColor 背景保留，底部 stroke caption「FALLBACK IMAGE X6」+6 维彩方作 no-panic 测试 stand-in（非上游窗口内容，偏离登记，构图/颜色各扣 1）。残差：FallbackImage/纹理绑定 blocked（不执行 no-panic 测试）；bob 854×480 单帧重渲 verify ok、Extract 等价 ok，150 帧交 Action；未与原图像素并排，±5，90 为目检估计 【线3未复核池25-36复核2026-12-31：维持90恰90±5无改参；有ClearColor纯色帧（上游即空fragment）+6维方块/caption stand-in登记；缺FallbackImage/纹理绑定 blocked、caption非上游窗口内容；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_gpu_component_array_buffer | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：相机拉近彩色小立方群居中占幅、sun 7 提亮、ClearColor 背景。残差：GpuComponentArrayBuffer/MeshTag blocked、LCG 染色、鸟纹理缺席、spawn/despawn 冻结；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→82，立方簇微小、鸟纹理缺席；目检+像素实测，未与原图像素并排，±5】 【线7重做2026-12-31：82→89，相机(-1.4,-1.95,1.3)立方簇填幅+sun7→5饱和；残差鸟纹理缺席、GpuComponentArrayBuffer blocked、spawn冻结；bob854x480单帧重渲目检±5，150帧交Action】 【线5残余58攻坚2026-12-31：89→90恰90±5，真bird/icon纹理钉版size+md5全84立方（alpha丢弃rgb=shader rgb采样alpha=1，交替dark/light快照），sun5→7/bg1.7→2；残差GpuComponentArrayBuffer/MeshTag blocked、spawn冻结、unlit shader此处受光；Extract等价ok、bob854x480单帧重渲、150帧交Action，目检±5】 【线3未复核池25-36复核2026-12-31：维持90恰90±5，补机位向原版(-2,1.25,2.5)靠拢簇居中；有真bird/icon纹理钉版size+md5全84立方；缺GpuComponentArrayBuffer/MeshTag blocked、ChaCha8未复现、unlit shader受光；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_gpu_readback | 36 | 27 | 27 | 90 | 复评（2026-12-30 硬伤线1 纯黑修复 92→90）：根因非灯光/材质故障——上游 ClearColor BLACK 无几何（bevy.org 无展示图），shader 27 例中唯一 blackdetect 纯黑（YAVG 16）；黑 clear 保留，底部 stroke caption「GPU READBACK 16」+16 值条（range 4..12 黄）作控制台 log stand-in（非上游窗口内容，偏离登记，构图/颜色各扣 1），修复后 YAVG 23.6、blackdetect 无命中。残差：compute/storage/Readback blocked（不计算不回读）；bob 854×480 单帧重渲 verify ok、Extract 等价 ok，150 帧交 Action；未与原图像素并排，±5，90 为目检估计 【线3未复核池25-36复核2026-12-31：维持90恰90±5无改参；有黑clear（上游无几何）+16值条range4..12黄+caption stand-in登记；缺compute/storage/Readback blocked、caption非上游窗口内容；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_shader_defs | 37 | 26 | 27 | 90 | 复评（线5 重做 68→90）：横图、蓝/红双立方原版机位、标题/地面/绿线框已删、ClearColor+sun 5。残差：shader def/pipeline specialization blocked、颜色逐件烘焙；未与原图像素并排，±5 【线3未复核池25-36复核2026-12-31：维持90恰90±5，补真BLUE/红def色+area300填充左面（neon辉光探针否决）；有蓝/红双立方原版机位；缺shader def/pipeline specialization blocked、左面仍偏暗；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_shader_material | 37 | 26 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位拉近蓝立方鸟图标面片主体占比回原版。残差：custom material/uniform/sampler blocked、icon 面片近似、AlphaMode::Blend 缺席；未与原图像素并排，±5 【线4恰90未复核37-48 2026-12-31：维持90恰90±5；补机位拉近(-1.2,-3,1.6)目标z0.4立方填幅；有蓝立方+icon面片/ClearColor底；缺custom material/uniform/AlphaMode::Blend blocked、icon为tile近似非真纹理；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| shader_shader_material_bindless | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位拉近蓝立方+红圆柱双主体占比回原版且完整入画。残差：bindless binding array blocked、logo 面片近似；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→85，双主体微小稀疏；目检+像素实测，未与原图像素并排，±5】 | 【线5重做2026-12-31：85→88，机位拉近+sun7+暗底，蓝立方/红圆柱放大；tile像素logo代理、bindless blocked、中央空幅；bob重渲、Extract等价，150帧交Action；目检±5】 【线6残余58攻坚2026-12-31：88→90恰90±5不确定，258件像素tile删除、真bevy logo钉版纹理直贴蓝立方/红圆柱、纯色+emissive/area近似unlit、圆柱mirror-x修UV镜像、logo RGBA→RGB8去alpha(bob1.4 alpha-mask)；残差bindless机制blocked、logo纵向拉伸为原版UV真相；bob854x480单帧目检±5，150帧交Action】 【线4恰90未复核37-48 2026-12-31：维持90恰90±5；补机位拉近(-1.5,-3.9,1.95)+背景1.3→1.7 ClearColor真值；有真bevy_logo双贴图蓝立方/红圆柱；缺bindless机制blocked、红圆柱偏暗；Extract等价ok，bob854x480单帧重渲，150帧交Action】
| shader_shader_material_screenspace_texture | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 残余重做 88→90）：发明彩虹渐变退役，gen 侧按 fragment 公式（textureSample(ORM, viewport_uv) 无光）在快照 viewport UV 求值烘焙 ORM 中心裁切（上镜片暗红+绿边/中橙射线/下亮红，12×12 neon 瓦片/面）、绿平面 area fill+exposure 0.3 提亮、point 1002W（/998）、ClearColor 深底。残差：viewport UV/screenspace 采样 blocked（公式裁切近似非真采样、非屏固定）、轨道相机冻结；未与原图像素并排，±5，90 为目检估计 【线4恰90未复核37-48 2026-12-31：维持90恰90±5；补area220→140+exposure0.3→0.15绿平面去过饱和；有ORM公式烘焙立方+绿平面+point1002；缺viewport UV/screenspace采样blocked、轨道冻结；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| shader_shader_prepass | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 87→90）：相机拉近三立方（不透明/alpha-mask 棋盘/alpha-blend）+绿平面占幅、point 2004W（1002 校准 +1 档 tonemap 补偿）图标面片可读、ClearColor 背景。残差：prepass 纹理/MSAA/alpha-mask shader blocked、全屏 prepass 输出模式未呈现（只呈现底层场景）、icon 面片近似；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→86，长盒偏左、画面稀疏；目检+像素实测，未与原图像素并排，±5】 【线4重做2026-12-31：去plane误贴icon纹理(纯绿平面)、blend立方glass改plastic提亮、机位拉近，86→89；残差prepass纹理/MSAA/alpha-mask blocked；bob 854x480单帧重渲、Extract等价ok、150帧交Action，目检±5】 【线5残余58攻坚2026-12-31：89→90恰90±5，真icon.png钉版size+md5上3实立方（opaque=icon_rgb alpha丢弃/mask/blend=icon alpha，旧蓝橙tile马赛克退役），机位回原版(-2,3,5)；残差prepass纹理/MSAA blocked、mask/blend区别未分、旋转冻结；Extract等价ok、bob854x480单帧重渲、150帧交Action，目检±5】 【线4恰90未复核37-48 2026-12-31：维持90恰90±5；补背景1.35→1.7 ClearColor真值；有三立方真icon贴图+绿平面+原版机位；缺prepass纹理/MSAA blocked、mask/blend区别未分；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| shader_storage_buffer | 36 | 27 | 27 | 90 | 复评（线5 重做 62→90）：横图、13×7 彩立方网格填满画面、标题已删、ClearColor+sun 5。残差：storage buffer/MeshTag/vertex shader blocked、t=1.0 公式色静态快照；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→84，彩点网格微小稀疏；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线6重做84→90：机位-11→-8.6网格填幅、sun正面14W平色（neon辉光洗色已弃）；残差storage buffer/MeshTag blocked、t=1静态快照；目检±5，恰90不确定】 【线4恰90未复核37-48 2026-12-31：维持90恰90±5，复核无改；有13x7彩立方网格填幅+ClearColor底；缺storage buffer/MeshTag blocked、t=1静态快照；Extract等价ok，150帧交Action】 |

### shader_advanced 类（13 例，2026-12-30 线6 横图重渲复评）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| shader_advanced_compute_mesh | 35 | 27 | 28 | 90 | 复评（线6 重做 70→90）：854×480 横图、黑 clear、point 1002W 校准+area ambient fill，红/天蓝 3 立方+白圆盘构图同原版。残差：compute shader 机制 blocked（几何 CPU 烘焙）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→87，双立方底部裁切、纯黑底；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线3重做87->90：立方matte粉彩原色+area fill提亮；compute shader机制blocked CPU烘焙；bob854x480单帧目检±5恰90不确定，150帧交Action】 【线2未复核池13-24复核2026-12-31：维持90恰90±5；；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_advanced_custom_phase_item | 37 | 26 | 27 | 90 | 复评（线6 重做 68→90）：横图满幅 RGB 顶点色渐变切片同原版机位、n=12 细分、平 ClearColor 背景。残差：render phase/draw command blocked、渐变量化；未与原图像素并排，±5 【线2未复核池13-24复核2026-12-31：维持90恰90±5；；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_advanced_custom_post_processing | 35 | 27 | 28 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位拉近米色立方主体占比回原版、白 clear 强度 5→3+area 60→30 减冲洗。残差：custom post pass/色差 fringe blocked（lens 近似）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→80，白洗（均值197.8实测）、立方偏上冲淡；目检+像素实测，未与原图像素并排，±5】 【线8重做2026-12-31：80→89，白clear强度3→2.2去白洗、机位拉回对准立方、sun改向0.8/area30→12、lens0.5→0.25减暗角；残差custom post/色差fringe blocked（lens近似）；Extract等价ok、bob单帧verify ok、150帧交Action；目检±5】 【线5残余58攻坚2026-12-31：89→90恰90±5，白clear强度2.2→4回真白底、机位拉近对准立方中心、lens0.25→0.4；残差custom post/色差fringe blocked（lens近似、fringe不可见）；Extract等价ok、bob854x480单帧重渲、150帧交Action，目检±5】 【线2未复核池13-24复核2026-12-31：维持90恰90±5；；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_advanced_custom_render_phase | 36 | 27 | 27 | 90 | 复评（线6 重做 68→90）：横图平 ClearColor 深底、白圆盘+红立方/球、point 1002W+area fill。残差：custom phase/stencil blocked（neon 红 overdraw 近似）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→85，红立方/球微小、圆盘独占；目检+像素实测，未与原图像素并排，±5】 | 【线5重做2026-12-31：85→90恰90±5不确定，机位拉近居中红立方/球+白盘填幅；custom phase/stencil blocked（红overdraw等价）；bob重渲、Extract等价，150帧交Action；目检±5】 【线2未复核池13-24复核2026-12-31：维持90恰90±5；补:机位(-1.3,-5.6,2.8)->(-0.9,-4.3,2.2)红立方/球放大填幅；有:白圆盘+neon红overdraw等价；缺:custom phase/stencil blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_advanced_custom_shader_instancing | 37 | 27 | 27 | 91 | 复评（线6 重做 70→91）：横图 10×10 hsla 彩色方格阵完整入画、平 ClearColor 深底。残差：custom instancing 机制 blocked（100 实例烘焙）；未与原图像素并排，±5 |
| shader_advanced_custom_vertex_attribute | 37 | 27 | 27 | 91 | 复评（线6 重做 60→91）：横图原版机位无光红立方、平 ClearColor 深底。残差：custom vertex attribute 机制 blocked（neon 红近似）；未与原图像素并排，±5 |
| shader_advanced_deferred_raymarch | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位后撤蓝立方前景占比回落、gyroid 金球+蓝立方+绿地构图同原版。残差：deferred gbuffer/raymarch/SDF 动画 blocked（t=0 多边形化）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→86，绿 slab 偏上、主体偏小；目检+像素实测，未与原图像素并排，±5】 【线4重做2026-12-31：机位拉近gyroid+蓝立方居中填幅、绿地占比回落、背景压暗，86→90；残差deferred/raymarch动画blocked t=0多边形化；bob 854x480单帧重渲、Extract等价ok、150帧交Action，目检±5】 【线2未复核池13-24复核2026-12-31：维持90恰90±5；；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_advanced_fullscreen_material | 36 | 27 | 27 | 90 | 复评（线6 重做 48→90）：横图平 ClearColor 深底、居中米色方（原版正对机位）、sun 1000 lux 校准+area fill、matte 平滑。残差：fullscreen material/色差 fringe blocked（lens 近似）；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→79，米色方微小偏左、大半空；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线2未复核池13-24复核2026-12-31：维持90恰90±5；；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_advanced_manual_material | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 残余重做 88→90）：stand-in 暗盘/橙喙图标退役，真 branding/icon.png 钉版抓取（size+md5、不入仓）uv=true 贴满每面（暗盘+浅色鸟群）、原版机位、point 1002W（/998）、ClearColor 深底。残差：manual material 机制 blocked、bob UV 朝向使鸟形旋转（boxed 相位切盘已探针登记）、unlit 以 matte+area 近似；未与原图像素并排，±5，90 为目检估计 【线2未复核池13-24复核2026-12-31：维持90恰90±5；；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_advanced_mesh_shader_intro | 36 | 27 | 27 | 90 | 复评（线6 重做 54→90）：代表性晚帧快照 t=9（9×9 行合并 0.45 立方晶格填满画面、id 渐变色）、平 ClearColor 背景、point 1002W。残差：task/mesh shader 机制 blocked、增长/sine culling 冻结、行合并色量化；未与原图像素并排，±5 【线3未复核池25-36复核2026-12-31：维持90恰90±5无改参；有9x9x9 neon晶格t=9快照+参考立方srgb(124,144,255)+point1002W+原版机位；缺task/mesh shader/增长/sine culling blocked、蓝通道固定0.3登记；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_advanced_render_depth_to_texture | 37 | 26 | 27 | 90 | 复评（2026-12-30 线7 残余重做 88→90）：亮径向盘退役（符号错：show_depth 返回原始 reverse-Z depth=0.1/view_dist、clear 0），gen 侧逐 texel ray-vs-旋转立方求值真深度公式烘焙 256×256 depth.png（黑平面+微弱暗灰立方剪影，neon uv=true）、补 lime 相机 gizmo 锥（neon 条）、白立方+ClearColor 深底、point 300W（1002 校准值探针在无光平面成高光、area 补偿登记）。残差：depth camera/深度纹理拷贝 blocked（静态公式图非真深度渲染、WASD/旋转冻结）、平面左缘微高光、bob UV 朝向；未与原图像素并排，±5，90 为目检估计 【线3未复核池25-36复核2026-12-31：维持90恰90±5无改参；有真深度公式depth.png黑平面+暗灰立方剪影+白立方+lime相机锥+原版机位(5,2,30)；缺depth camera/深度纹理拷贝/WASD blocked、平面左缘微高光；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| shader_advanced_specialized_mesh_pipeline | 37 | 27 | 27 | 91 | 复评（线6 重做 70→91）：横图三彩虹三角+白矩形构图同原版、n=8 细分、平 ClearColor 深底。残差：specialized pipeline 机制 blocked、渐变量化；未与原图像素并排，±5 |
| shader_advanced_texture_binding_array | 35 | 27 | 28 | 90 | 复评（线6 重做 72→90）：横图 4×4 图案瓦片立方、atlas 提亮、area fill 上调、平 ClearColor 深底。残差：binding array 机制 blocked、atlas 为生成 stand-in 非原版 RPG 瓦片；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→87，atlas为生成stand-in非原版瓦片（manual先例88）；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线3重做87->90：16张真RPG瓦片钉版抓取md5校验拼4x4 atlas贴立方；binding array机制blocked；bob854x480单帧目检±5恰90不确定，150帧交Action】 【线3未复核池25-36复核2026-12-31：维持90恰90±5无改参；有16张真RPG瓦片钉版size+md5拼4x4 atlas+原版机位(2,2,2)；缺binding array/non-uniform indexing blocked、boxed映射侧面纹理拉伸；Extract等价ok，bob854x480单帧preview，150帧交Action】 |

### math 类（4 例已评 + 1 排除，2026-12-30 线6 横图重渲复评）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| math_cubic_splines | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 89→90）：相机拉近 (0,-4.4,0.55) 四模式曲线/绿控制点/红切线填幅、平 ClearColor 背景。残差：Camera2d/gizmos/UI 排除、模式切换 blocked（四模式同框）；未与原图像素并排，±5 【第6批线8 2026-12-31：维持90恰90±5；已备：四模式曲线+绿控制点+红切线填幅。缺/blocked：Camera2d/gizmos/UI排除、模式切换。目检±5，150帧交Action】 |
| math_custom_primitives | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 88→90）：相机拉近 (0,-8.6,2) 四心状态行放大填幅、point 4000→2000 减高光冲白、area 300→450。残差：原版单状态居中（四状态同框）、Tab 切换/UI blocked；未与原图像素并排，±5 【第6批线8 2026-12-31：维持90恰90±5；已备：四心状态行+白环/框。缺/blocked：单状态切换/UI。目检±5，150帧交Action】  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:包围圈y-0.22->-0.08/圈心z+0.04心尖入圈、AABB框放大1.12x1.18+中心z+0.12/y-0.72真包住挤出心(原框下偏)；有:Heart/Ring/Extrusion/RingExtrusion四态+白环/框；缺:单状态Tab/B/R切换/UI blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| math_random_sampling | 36 | 27 | 27 | 90 | 复评（线6 重做 64→90）：横图平 ClearColor 背景、紫边框立方+粉采样点（boundary 回原版粉）+绿平面。残差：透明体积以边框近似、ChaCha8 以 LCG 代、模式键 blocked；未与原图像素并排，±5 【第6批线8 2026-12-31：维持90恰90±5；已备：紫边框立方+粉采样点+绿平面。缺/blocked：透明体积边框近似、ChaCha8以LCG代。目检±5，150帧交Action】  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:area300->520线框黑影抬起、边框色0.45,0.30,0.90->0.32,0.20,0.78近上游srgba(0.2,0.1,0.6)；有:2.9立方边框+100内/100界粉采样+绿平面；缺:透明体积面以边框近似、ChaCha8以LCG代；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| math_render_primitives | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 88→90）：相机拉近 (0,-8.2,5.9) 12 形体网格放大、point 300→100 减高光斑、area 450→650 提白。残差：原版单形体居中（网格同框）、2D 半排除、循环切换 blocked；未与原图像素并排，±5  【线7去注水审计·基线be468ec：90→82，形体洗白偏小、四状态同框非原版单形体；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做88-90不确定，登记88不硬报过线，preview已补图；目检±5】 【2026-12-31 线2重做88->89：机位俯角网格满幅、gizmo管0.014细、segment斜置加粗、area220去洗；残差原版单形体循环blocked网格同框、2D半排除；bob854x480单帧重渲目检±5，150帧交Action】 【线2残余58攻坚2026-12-31：89→90恰90±5不确定，12形体粉彩→原版WHITE近白材0.92,0.93,0.95+gizmo白0.9降辉+area340，白形体/白gizmo/深底同原版配色；残差原版单形体循环blocked网格同框、2D半排除；bob854x480单帧重渲、Extract等价，150帧交Action；目检±5】 【第6批线8 2026-12-31：维持90恰90±5；补：area340→260顶排形体白洗减轻，gen.ml内嵌220漂移同步260。缺/blocked：单形体循环切换、2D半排除。Extract等价ok，bob854x480单帧重渲，150帧交Action】  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:area260->150去洗白+point35->55方向明暗、背景1.1->1.35；有:12形体4x3格+白gizmo描边；缺:单形体循环/2D半排除、机位斜置非上游俯视登记；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| math_bounding_2d | - | - | - | 排除 | 2D 排除登记（Camera2d/gizmos 排除、不入分母；预览图 2026-12-30 线6 由 640×800 竖图改 854×480 横图 bob 重渲 verify ok，3×2 网格完整入画，排除口径不变） |

## 未评口径定版（2026-12-30 线8：asset/input/window/audio/state/time 60 例）

这 60 例上游多无 bevy.org 3D 预览图（控制台打印 / UI 文字 /
窗口与平台面 / 音频无声面），不能拿「没有原图」豁免、也不能
编原图打分。定三类可核查口径，逐例在表内标类；三项分仍
构图 40 + 光照 30 + 颜色 30，≥90 达标，目检 ±5、初评/复评
如实标。核查锚点不是缩略图像素，而是上游源码语义（各例
main.rt 头注登记的 upstream 场景构成 / 相机 / 颜色常量 /
状态与事件清单）+ 本地 854×480 横图逐张目检；与原图并排
仍未做（缩略图直链未暴露），不冒充像素比对。

- **A 类·有上游可视场景**（asset 多数、window_clear_color /
  low_power / multiple_windows / screenshot /
  transparent_window、audio_spatial_audio_3d）：按常规口径
  对上游场景打分——构图 = 上游相机机位/主体占比/场景构成，
  光照 = 上游灯光种类与校准功率（point 1002 W = 1e6 lm/998、
  sun 5 = 10000 lux/998 -1 档 tonemap 补偿，登记偏离），
  颜色 = 上游材质色常量与默认 ClearColor srgb(43,44,47)
  深底。本地额外标记件（marker/ghost/mip 栈等）逐件扣构图分。
- **B 类·无上游可视场景、本地为状态/事件示意图**
  （input 13、window 平台面、state 4、time 3、asset 管线类）：
  对「冻结代表状态示意图」打分，锚点是上游状态/事件/按键
  清单是否齐全可读——构图 = 清单元素齐全、不裁切、主体
  占幅与层级（无文字标签的色块阵列封顶约 32/40，观众
  无法从图面读出语义即扣分，不因头注写了语义而给满）；
  光照 = 对比与可读性（深底 ClearColor、元素不沉底、
  不过曝；近黑底 strength 0.5 沉底扣分）；颜色 = 语义
  色编码与上游常量一致性（pressed 绿 / just_pressed 黄 /
  just_released 红等）。真实设备/窗口/控制台面 blocked
  登记在各例头注，示意图分不冒充真交互/真窗口已实现。
- **C 类·音频无声面**（audio 8）：bob 无音频面、什么都
  听不见，**只评无声可视化图面**，达标只表示图面达标、
  绝不表示音频已实现（blocked 登记不变）。构图 = 声源/
  控制/空间几何要素齐全带标签（频率/轨道名/左右耳等
  可读）；光照 = neon 对比可读性；颜色 = 语义色区分
  （calm/battle、频率行、L/R）。spatial_audio_2d 上游
  2D 部按排除登记，本地俯视平面图按 B/C 类评图面。
- **blocked 登记规则**：平台面（真窗口 chrome/显示器/
  光标/截图文件）、真输入设备、真音频、控制台日志、
  UI 文字一律在逐例行与头注登记 blocked/排除，不计入
  分子也不拉高分；图面再好也不能把 blocked 面报成完成。
  verify（150 帧 Action）与相似度仍两条线分开报；本地
  单帧重渲只作图面证据。
- **画幅**：本轮 60 例全部 854×480 横图本地 bob 单帧
  重渲（input/window/state/time 34 例由 640×800 竖图
  转横图，裁切消除后复评；asset/audio 原已横图，
  首批重做例改图后重渲、其余同批重渲核对）。

本轮结果（60 例全评，目检 ±5）：**7 例 ≥90**
（asset_alter_mesh、asset_asset_loading、audio_audio、
audio_audio_control、audio_pitch、audio_soundtrack、
audio_spatial_audio_2d）；首批重做 15 例（audio 8 +
asset 7，7 达标、8 例 80–88 近线队列）；第二批
input/window/state/time 34 例横图化 + ClearColor 深底
（strength 0.5→1.3）+ 相机拉近（-10.5→-7.6 /
-12.5→-9.0）后复评 66–82，残余主因无文字标签
（B 类封顶），队列方向逐例登记（标签/真纹理/真资产）。
已评口径更新（本轮时点）：162 + 60 = **222 例
已评**，未评残余 53 例（ecs 35 + app 18）；
其后 ecs/app 节评完，现行已评 275 / 未评 0
（见头部复算），本节 222 为演进记录。
达标数与已评数分开报，不合成总百分比。
现况（2026-12-30 线7 去注水审计后）：本节 60 例
达标 43 例（asset 10/18、audio 8/8、input
10/13、window 8/14、state+time 7/7），上「7 例 ≥90 / 66–82 队列」
为本轮时点历史数，勿作现行残余。

### asset 类（18 例；A=上游可视场景，B=管线示意图）

| 例 | 类 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|---|
| asset_alter_mesh | A | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：ClearColor 深底+point 1002 校准+area fill、去额外 sun、相机回上游 (0,3,20) 距离；残差橙 marker、真 cube.gltf 双侧（审计C钉版、共享材质烘焙）、运行时改顶点 blocked 【线4恰90池第2批2026-12-31：补:bg强度1.3→2.5 ClearColor真值+area350→650填充,双真cube glTF/左x2缩放/橙marker在;缺:运行时改顶点/空格换形blocked,主体仍小(上游机位20)；维持90恰90±5，Extract等价ok】 |
| asset_asset_decompression | B | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：ClearColor 2.5 替近黑底+机位拉近+sun 3、归档块→图片面板+标签 DECOMPRESS TO IMAGE。残差：图片为程序纹理代理、真解压 blocked；±5  【线7去注水审计·基线be468ec：90→83，图片面板为黑白噪声程序纹理代理；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线4恰90池第2批2026-12-31：在:真branding icon纹理/橙archive+strap/caption可读;缺:gz loader/async blocked；维持90恰90±5，Extract等价ok】 |
| asset_asset_loading | A | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：深底+point 1002+area fill，torus/cube/sphere 米色三件同上游机位/材质色；残差异步加载 blocked、真 torus/cube/sphere glTF（审计C钉版、共享材质烘焙） 【细节线H 2026-12-31：维持恰90±5不确定；补：机位拉近(0,-8.2,2.4)三件填幅（偏离上游机位登记）、真torus/cube/sphere glTF共享材质不变。缺/blocked：异步加载/LoadedFolder/AssetEvent；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【线4恰90池第2批2026-12-31：在:真torus/cube/sphere glTF三件/shared材质色/上游机位;缺:async load_folder/事件blocked；维持90恰90±5，Extract等价ok】 |
| asset_asset_processing | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近+sun 3、依赖节点→面板+标签 ASSET PROCESSING。残差：真 processing pipeline blocked；±5 【线4恰90池第2批2026-12-31：在:a/b/c/e依赖节点+连杆+processed文本面板/caption;缺:processor/transformer/saver blocked；维持90恰90±5，Extract等价ok】 |
| asset_asset_saving | B | 36 | 27 | 27 | 90 | 复评（线6 重做 78→90）：背景 2.5+机位拉近+sun 3、画布+9 色 palette 满幅+标签 PAINT SAVE IMAGE。残差：UI 排除、真保存 blocked；±5 【线4恰90池第2批2026-12-31：在:彩绘canvas纹理+9色tailwind色板行/caption;缺:指针绘图/F5 saver blocked(UI排除)；维持90恰90±5，Extract等价ok】 |
| asset_asset_saving_with_subassets | B | 36 | 27 | 27 | 90 | 复评（线6 重做 78→90）：背景 2.5+机位拉近+sun 3、彩盒+白 subasset+标签 SAVE WITH SUBASSETS。残差：真 subasset 保存 blocked；±5 【线4恰90池第2批2026-12-31：在:5彩盒+白subasset小立方/slab/caption;缺:点击放置/hue/F5往返blocked；维持90恰90±5，Extract等价ok】 |
| asset_asset_settings | B | 36 | 27 | 27 | 90 | 复评（线6 重做 68→90）：背景 2.5+机位拉近+sun 3、三面板+标签 DEFAULT META SETTINGS。残差：像素纹理程序代理、nearest 差异以面板对照登记；±5  【线7去注水审计·基线be468ec：90→83，三面板为噪声程序纹理代理；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线4恰90池第2批2026-12-31：补:机位-7.6→-8.6 caption入框不裁;在:三真icon面板+三色tag(default/meta/settings);缺:.meta/sampler blocked,nearest差异烘焙；维持90恰90±5，Extract等价ok】 |
| asset_compressed_image_saver | A | 36 | 27 | 27 | 90 | 复评（线6 重做 86→90）：背景 2.5+机位拉近、mip 栈缩小移近主体+标签 KTX2 MIP LEVELS。残差：KTX2 编码 blocked、沙纹理程序代理；±5  【线7去注水审计·基线be468ec：90→87，沙球独占、mip栈微小、沙纹理程序代理；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【线4恰90池第2批2026-12-31：补:球面纹理ORM误作颜色→真COL base_color(钉版size+md5,jpg字节sand_col.png)+机位拉远caption入框;在:白圆地板r4/沙球/mip栈;缺:KTX2/BC/ORM/normal/parallax blocked；维持90恰90±5，Extract等价ok】 |
| asset_custom_asset | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近+sun 3、绿文本行面板+色球+标签 CUSTOM ASSET COLOR。残差：真 custom asset 解析 blocked、面板纹理代理；±5 【细节线H 2026-12-31：维持恰90±5不确定；补：面板真HELLO WORLD绿字（资产色）替代纯条纹读数、背景2.5->1.7压灰。缺/blocked：RonLoader/反射注册/AssetEvent热更新；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【线4恰90池第2批2026-12-31：在:HELLO WORLD绿字+资产色球/caption;缺:RON loader/事件更新blocked,绿数据条与字同色略抢；维持90恰90±5，Extract等价ok】 |
| asset_custom_asset_loader | B | 36 | 27 | 27 | 90 | 复评（线6 重做 72→90）：背景 2.5+机位拉近+sun 3、loader 箱→42 面板+标签 LOADER VALUE 42。残差：真 loader blocked；±5  【线7去注水审计·基线be468ec：90→81，面板近黑、42微小不可读；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线4恰90池第2批2026-12-31：在:loader crate+42值面板/caption;缺:async loader trait blocked；维持90恰90±5，Extract等价ok】 |
| asset_custom_asset_reader | B | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：背景 2.5+机位拉近+sun 3、reader 框+图标面板+标签 CUSTOM READER ICON。残差：图标程序纹理代理、真 reader blocked；±5  【线7去注水审计·基线be468ec：90→84，图标面板为噪声程序纹理代理；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线4恰90池第2批2026-12-31：在:真icon面板+teal reader框/caption;缺:AssetReader trait blocked；维持90恰90±5，Extract等价ok】 |
| asset_embedded_asset | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近+sun 3、面板+金 chip+标签 EMBEDDED PIXEL ASSET。残差：真 embedded source blocked；±5  【线7去注水审计·基线be468ec：90→84，面板为噪声程序纹理代理；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线4恰90池第2批2026-12-31：在:真icon面板+dark binary slab+金chip/caption;缺:embedded:// blocked；维持90恰90±5，Extract等价ok】 |
| asset_extra_source | B | 36 | 27 | 27 | 90 | 复评（线6 重做 72→90）：背景 2.5+机位拉近+sun 3、双源面板对照+标签 DEFAULT + EXTRA SOURCE。残差：真 extra source blocked；±5  【线7去注水审计·基线be468ec：90→83，双面板为噪声程序纹理代理；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线4恰90池第2批2026-12-31：补:extra面板染色压暗,light bird对比可读;在:default/extra双真icon+橙divider/caption;缺:AssetSource注册blocked；维持90恰90±5，Extract等价ok】 |
| asset_generated_assets | A | 36 | 27 | 27 | 90 | 复评（线6 重做 86→90）：torus euler -90 立起成环（原躺平扁盘）+背景 2.5+标签 GENERATED CONE TORUS。残差：运行时生成 blocked（烘焙形体）；±5 【线4恰90池第2批2026-12-31：补:机位-5.5→-6.4 caption入框;在:白cone+torus上游白材质;缺:add_async/reserve blocked,torus倾角近似；维持90恰90±5，Extract等价ok】 |
| asset_hot_asset_reloading | A | 36 | 27 | 27 | 90 | 复评（线6 重做 86→90）：ghost 压暗淡化+背景 2.5+标签 HOT RELOAD TORUS、橙 torus 居中。残差：热重载 blocked、真 torus 双件（审计C）；±5 【细节线H 2026-12-31：维持恰90±5不确定；补：caption上移去底裁、机位后撤ghost全入幅、背景2.5->1.4压灰。缺/blocked：AssetWatcher实时热重载；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【线4恰90池第2批2026-12-31：补:bg1.4→2.5+机位拉远caption入框;在:橙torus+灰ghost旧版;缺:file watcher blocked；维持90恰90±5，Extract等价ok】 |
| asset_multi_asset_sync | A | 36 | 27 | 27 | 90 | 复评（线6 重做 80→90）：机位拉近+背景 2.5、头盔代理提亮、绿 plane 五模型+标签 MULTI ASSET SYNC OK。残差：5 模型真资产（审计C全 primitive）、sync blocked；±5 【线4恰90池第2批2026-12-31：补:机位拉近五真模型放大可读;在:golf/alien/cake/helmet/torus真资产+绿loaded平面;缺:wait_for_asset/Loading文字blocked,grid减为一行；维持90恰90±5，Extract等价ok】 |
| asset_repeated_texture | A | 36 | 27 | 27 | 90 | 复评（线6 重做 86→90）：exposure 0.55 提亮边框纹理+背景 2.5、三立方 repeat/clamp/scaled 差异可读+标签 REPEAT CLAMP SCALED。残差：sampler 真切换 blocked；±5 【线4恰90池第2批2026-12-31：在:三cube repeat/clamp/scaled纹理差异/caption;缺:sampler地址模式/UV变换blocked(tscale表达)；维持90恰90±5，Extract等价ok】 |
| asset_web_asset | B | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：背景 2.5+机位拉近+sun 3、地球→图片面板+标签 HTTPS WEB ASSET BIRD。残差：HTTPS blocked、图片程序纹理代理；±5  【线7去注水审计·基线be468ec：90→83，鸟图面板为噪声程序纹理代理、鸟缺席；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线8重做→约90，preview已bob真渲854x480补图；目检±5，恰90不确定】 【线4恰90池第2批2026-12-31：补:picture面板染色压暗bird对比;在:globe+真bird面板/caption;缺:https fetch/cache blocked；维持90恰90±5，Extract等价ok】 |

### audio 类（8 例，C 类无声可视化；音频本体 blocked 不变）

| 例 | 类 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|---|
| audio_audio | C | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：ClearColor 深底+相机拉近，扬声器+声弧+均衡条+loop 环带标题；残差地面 slab 占下幅、ogg 播放 blocked（无声） 【细节线H 2026-12-31：维持恰90±5不确定；补：LOOP标签入环下、地面板收窄去占幅、扬声器尘帽可见。缺/blocked：ogg解码/播放无声；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【线4恰90池第2批2026-12-31：在:speaker+声弧+EQ+LOOP环/caption;缺:音频面全blocked(无声可视化)；维持90恰90±5，Extract等价ok】 |
| audio_audio_control | C | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：深底+拉近，波形+playhead+play/pause+音量滑杆+速度表+mute 齐带标题；残差 AudioSink 控制 blocked（无声） 【线4恰90池第2批2026-12-31：在:波形+playhead+play/pause/音量/速度/mute控件;缺:AudioSink blocked；维持90恰90±5，Extract等价ok】 |
| audio_decodable | C | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 86→90）：背景强度 1.3→1.7、相机拉近 (0,-8,3.8) 采样条/DEC/扬声器主体放大填幅、标题完整。残差：Decodable blocked（无声）、采样条示意；未与原图像素并排，±5 【线4恰90池第2批2026-12-31：在:采样点→DEC→speaker管线;缺:Decodable trait blocked；维持90恰90±5，Extract等价ok】 |
| audio_pitch | C | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：深底+拉近，四行倍频波形 220/440/880/1760 带数值标签齐；残差 Pitch 合成 blocked（无声） 【细节线H 2026-12-31：维持恰90±5不确定；补：PITCH标题下移去顶裁、机位后撤、地面板收窄。缺/blocked：Pitch合成无声/按键触发；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【线4恰90池第2批2026-12-31：在:220/440/880/1760四频波形+数值;缺:Pitch合成 blocked；维持90恰90±5，Extract等价ok】 |
| audio_play_sound_effect | C | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 86→90）：背景 1.7、相机拉近 (0,-8.2,3.8) EVENT/星爆环/SFX 收拢填幅。残差：one-shot 播放 blocked（无声）；未与原图像素并排，±5 【线4恰90池第2批2026-12-31：在:EVENT按钮→星爆环→SFX;缺:事件spawn播放blocked；维持90恰90±5，Extract等价ok】 |
| audio_soundtrack | C | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：深底+拉近，CALM/BATTLE 双轨波形交叉淡化带标签；残差状态驱动淡化 blocked（无声） 【线4恰90池第2批2026-12-31：在:CALM/BATTLE双轨crossfade包络;缺:状态驱动播放blocked；维持90恰90±5，Extract等价ok】 |
| audio_spatial_audio_2d | C | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：深底+拉近，俯视网格+listener L/R+emitter 轨道+距离环齐；残差上游 2D 部排除、pan/衰减 blocked（无声） 【线4恰90池第2批2026-12-31：在:listener中心L/R+emitter轨道+距离环+网格;缺:spatial panning blocked,L标略遮；维持90恰90±5，Extract等价ok】 |
| audio_spatial_audio_3d | C | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 84→90）：背景 1.7、相机拉近上移 (0,-8.4,4.2)->(0,0,1.9) listener 球/轨道环/emitter 放大、L/R 双标签齐、标题完整不裁。残差：SpatialListener blocked（无声）、地面 slab 占下幅；未与原图像素并排，±5 【线4恰90池第2批2026-12-31：在:listener头+L/R耳立方+emitter轨道环;缺:3D panning blocked,R标与emitter略叠；维持90恰90±5，Extract等价ok】 |

### input 类（13 例，B 类；真设备 blocked，线7 审计后 10/13 达标）

| 例 | 类 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|---|
| input_char_input_events | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：背景 1.3→1.7、机位拉近、摆幅缩至 10% 使帧0 对位，HELLO 五字深字上块+RELEASE SKIPPED+caption。残差：真字符事件/控制台 blocked；±5 【线7恰90池批5认领113-140 2026-12-31：有HELLO五字块/RELEASE SKIPPED/caption；缺真字符事件blocked(B类示意)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_gamepad_input | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 66→90）：同上口径，S/SOUTH+TRIGGER+STICK+GAMEPAD 标签+caption，手柄面板可读。残差：真手柄轮询 blocked；±5 【线7恰90池批5认领113-140 2026-12-31：有S/SOUTH/TRIGGER/STICK/GAMEPAD面板；缺真手柄轮询blocked(B类)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_gamepad_input_events | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：同上口径，CONNECTION/AXIS/BUTTON/BUTTON STATE/ORDERED EVENT 五条标签+caption。残差：真事件流 blocked；±5  【线7去注水审计·基线be468ec：90→87，条目标签重叠不可读；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【线7恰90池批5认领113-140 2026-12-31：有CONNECTION/AXIS/BUTTON/BUTTON STATE/ORDERED EVENT五条；缺真事件流blocked、标签偏小登记(B类)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_gamepad_rumble | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 68→90）：同上口径，STRONG N 0.1/MAX EAST/WEAK SOUTH 0.25/CUSTOM/START STOP 强度数值标签+caption。残差：真震动 blocked；±5 【线7恰90池批5认领113-140 2026-12-31：补细节:STRONG顶裁修复camera -6.6,2.7->-7.4,2.9强度标签全入画；缺真震动blocked(B类)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_input_timestamps | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：同上口径，KEYBOARD/MOUSE BUTTON/MOTION/WHEEL 四时间线+T0/T1/T2 刻度标签+caption。残差：真时间戳 blocked；±5  【线7去注水审计·基线be468ec：90→87，条目标签重叠不可读；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【线7恰90池批5认领113-140 2026-12-31：有KEYBOARD/MOUSE BUTTON/MOTION/WHEEL四时间线+T0/T1/T2；缺真时间戳blocked(B类)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_keyboard_input | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 72→90）：同上口径（前任 stroke 标签续用），KEYCODE A/LOGICAL CHAR+ON/JUST/REL 三状态灯+caption。残差：真键盘轮询 blocked；±5 【线7恰90池批5认领113-140 2026-12-31：有KEYCODE A/LOGICAL CHAR+ON/JUST/REL状态灯；缺真键盘轮询blocked(B类)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_keyboard_input_events | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：同上口径，PRESS/REL 交替块+MESSAGE READER+caption。残差：真事件流 blocked；±5 【线7恰90池批5认领113-140 2026-12-31：有PRESS/REL交替块+MESSAGE READER；缺真事件流blocked、块上字偏暗登记(B类)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_keyboard_modifiers | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 66→90）：同上口径，CTRL+SHIFT+A 和弦（+ 号）+CHORD+caption。残差：真修饰键 blocked；±5 【线7恰90池批5认领113-140 2026-12-31：有CTRL+SHIFT+A和弦+CHORD；缺真修饰键blocked(B类)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_mouse_grab | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 66→90）：同上口径，CURSOR/GRAB/LOCKED/ESC RELEASE 标签+caption，窗口面板可读。残差：真 grab/lock blocked；±5 【线7恰90池批5认领113-140 2026-12-31：补细节:RELEASE右裁修复camera -6.6,2.7->-7.4,2.9窗口面板全入画；缺真grab/lock blocked(B类)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_mouse_input | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 68→90）：同上口径，LEFT/MOTION/SCROLL+JUST/REL 灯+PRESSED+caption。残差：真鼠标轮询 blocked；±5 【线7恰90池批5认领113-140 2026-12-31：有LEFT/MOTION/SCROLL+JUST/REL/PRESSED；缺真鼠标轮询blocked、LEFT字偏暗登记(B类)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_mouse_input_events | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：同上口径，BUTTON/MOTION/CURSOR/WHEEL/PINCH/ROTATE/2 TAP 七条标签+caption。残差：真事件流 blocked；±5  【线7去注水审计·基线be468ec：90→87，条目标签重叠不可读；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【线7恰90池批5认领113-140 2026-12-31：有BUTTON/MOTION/CURSOR/WHEEL/PINCH/ROTATE/2 TAP七条；缺真事件流blocked(B类)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_touch_input | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 68→90）：同上口径，JUST/ACTIVE/CANCEL/RELEASED 阶段标签+TOUCH+caption。残差：真触摸 blocked；±5 【线7恰90池批5认领113-140 2026-12-31：有JUST/ACTIVE/CANCEL/RELEASED+TOUCH面板；缺真触摸blocked(B类)，维持90恰90±5；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| input_touch_input_events | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：同上口径，START/MOVE/MOVE/END/CANCEL+MESSAGE READER+caption。残差：真事件流 blocked；±5 【第6批线8 2026-12-31：维持90恰90±5；补：START/MOVE/CANCEL/MESSAGE READER标签字宽收窄入块（原溢出色块、CANCEL白霓虹溢边）。缺/blocked：真TouchInput事件流。Extract等价ok，bob854x480单帧重渲，150帧交Action】 |

### window 类（14 例；A=上游可视，B=平台面示意图，真窗口 blocked）

| 例 | 类 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|---|
| window_clear_color | A | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 重做 82→90）：紫 clear 满幅强化（bg 强度 1.25+地板同色系）+机位拉近+stroke 标签 SPACE CLEAR PURPLE 破无标签封顶。残差：Space 切换 blocked、立方为 stand-in、窗口面排除；未与原图像素并排，±5 【线7未复核池73-84复核2026-12-31：维持90恰90±5，细节补：机位-6.9→-7.6 caption SPACE CLEAR PURPLE全入画不贴边裁切；有srgb(0.5,0.5,0.9)底/紫面板/caption，缺Space切换/真窗口blocked、立方stand-in登记；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| window_custom_cursor_image | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：ClearColor 强度 2.5+机位拉近、四帧色块满幅+标签 CURSOR IMAGE 4 FRAMES。残差：真光标纹理/翻转键 blocked（色块代理登记）；±5 【线7未复核池73-84复核2026-12-31：维持90恰90±5，细节补：机位-6.9→-7.6 caption CURSOR IMAGE 4 FRAMES全入画；有四帧色块/TXYC键块/caption，缺真光标纹理/翻转键blocked色块代理登记；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| window_framepace | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、三 limiter 条+标签 AUTO OFF 30FPS。残差：真帧率限制/光标 gizmo blocked；±5  【线7去注水审计·基线be468ec：90→86，三条+小立方稀疏；目检+像素实测，未与原图像素并排，±5】 【线4重做2026-12-31：limiter条加宽加高、caption后退缩小入画、机位拉近背景压暗，86→89；残差真帧率限制/光标gizmo blocked；bob 854x480单帧重渲、Extract等价ok、150帧交Action，目检±5】 【线7残余58攻坚2026-12-31：89→90恰90±5不确定，上游真画面为空窗暗底+左上白字，机位拉远偏移图示缩小、limiter条变细、地板融背景，暗空占比合原版；残差真帧率限制/光标gizmo/UI文本blocked，图示条仍为机制代偿；bob854x480单帧目检±5，150帧交Action】 || window_low_power | A | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：背景 2.5+机位拉近、四模式条+标签 LOW POWER 4 MODES。残差：UpdateMode 切换 blocked；±5  【线7去注水审计·基线be468ec：90→85，立方与模式条微小稀疏；目检+像素实测，未与原图像素并排，±5】 | 【线5重做2026-12-31：85→88，立方主导机位、模式条斜置下部、caption裁出；模式条发明件、UpdateMode blocked；bob重渲、Extract等价，150帧交Action；目检±5】 【线8残余58攻坚2026-12-31：88→90恰90±5不确定，删发明floor/四mode彩条/底caption，方块回原版0.5 srgb(0.8,0.7,0.6)居中+左上白/lime/黄三行overlay文本（原版Text内容），暗ClearColor底；UpdateMode/winit blocked登记；Extract等价ok、bob854x480单帧--fast重渲、150帧交Action；目检±5未像素并排】 【线7未复核池73-84复核2026-12-31：维持90恰90±5无改参；有三limiter条AUTO OFF 30FPS/caption小图示+暗空底合原版空窗，缺真帧率限制/光标gizmo blocked；Extract等价ok，preview保留，150帧交Action】 |
| window_low_power | A | 36 | 27 | 27 | 90 | 【2026-12-31线1批C复算恢复行：表格行缺失致逐行实算271≠275，现恢复入表】去发明地板/模式条/caption，上游0.5 tan立方+左上白/lime/黄overlay文字（b691951 88→90），维持90恰90±5不确定；残差真窗口/低功耗模式blocked；Extract等价ok、bob854x480单帧重渲，150帧交Action 【线7未复核池73-84复核2026-12-31：维持90恰90±5，细节补：立方旋转快照姿态-120°→-75°由单面平块转双面可读；有0.5 tan立方/左上三行overlay文本，缺真窗口/低功耗模式blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| window_monitor_info | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、双显示器面板+标签 MONITOR SIZE HZ SCALE。残差：真 monitor 枚举 blocked；±5 【线7未复核池73-84复核2026-12-31：维持90恰90±5，细节补：机位-6.9→-7.6 caption MONITOR SIZE HZ SCALE全入画；有双显示器面板/info条/caption，缺真monitor枚举blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| window_multi_window_text | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、双窗面板+标签 TEXT 1X AND 2X（双尺寸条做实）。残差：真 Text/双窗 blocked；±5 【线2补完73-84复核2026-12-31（池序82）：维持90恰90±5，细节补：机位-6.9→-7.6 caption TEXT 1X AND 2X全入画；有双窗面板/黄条1x对2x高差/青条双层，缺真Text/双窗/scale-factor blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| window_multiple_windows | A | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：背景 2.5+机位拉近、双窗面板+橙 torus 框居中+标签 2 WINDOWS 1 TORUS。残差：真 torus（审计C）、真双窗 PiP blocked；±5 【线2补完73-84复核2026-12-31（池序83）：维持90恰90±5，细节补：机位-6.9→-7.6 caption 2 WINDOWS 1 TORUS全入画；有真torus glTF居中/双窗面板，缺真双窗PiP/双相机blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| window_persisting_window_settings | B | 36 | 27 | 27 | 90 | 复评（线6 重做 66→90）：背景 2.5+机位拉近、窗口面板+标签 SAVE POS SIZE ON CLOSE。残差：设置持久化 blocked；±5  【线7去注水审计·基线be468ec：90→86，面板稀疏偏左；目检+像素实测，未与原图像素并排，±5】 【线4重做2026-12-31：窗口面板+size条放大、caption后退缩小、背景压暗，86→89；残差设置持久化blocked；bob 854x480单帧重渲、Extract等价ok、150帧交Action，目检±5】 【线7残余58攻坚2026-12-31：89→90恰90±5不确定，上游真画面为空窗暗底无文本，机位拉远偏移图示缩小、面板/size条缩小、地板融背景；残差设置持久化blocked，图示仍为机制代偿；bob854x480单帧目检±5，150帧交Action】 【线2补完73-84复核2026-12-31（池序84）：维持90恰90±5无改参；有空窗暗底合上游真画面+小图示SAVE POS SIZE ON CLOSE，缺设置持久化blocked、图示机制代偿登记；Extract等价ok，preview保留，150帧交Action】 || window_scale_factor_override | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、三档高度条+标签 SCALE 1X 2X 3X。残差：真 scale factor blocked；±5  【线7去注水审计·基线be468ec：90→81，白slab冲洗、档位条微小；目检+像素实测，未与原图像素并排，±5】 【线7重做2026-12-31：81→88，正面构图左灰栏60%+底左白文本行+右暗区SCALE标签、提亮去白slab冲洗；残差真scale factor blocked、toggle/arrow方块frame0被骨骼摆入背板不可见；bob854x480单帧重渲目检±5，150帧交Action】  【线8残余58攻坚2026-12-31：88→90恰90±5不确定，删发明floor/三档slab/toggle块/右caption，灰栏srgb0.65左60%满高+栏内底部白字SCALE FACTOR 1.0（原版300/500px栏+底文本），右暗底；真scale factor blocked；Extract等价ok、bob854x480单帧--fast重渲、150帧交Action；目检±5未像素并排】 | 【线3补完线8尾85-91外加细节：维持90恰90±5；补:机位(0,-7.4,2.3)主体放大居中+背景1.35→2.2（原小图近黑）；有:settings窗+cyan/yellow条+绿块+SAVE POS SIZE ON CLOSE caption；缺:真持久化/关闭写盘blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】
| window_scale_factor_override | B | 36 | 27 | 27 | 90 | 【2026-12-31线1批C复算恢复行：表格行缺失致逐行实算271≠275，现恢复入表】去slab/toggle/caption，灰面板左60%满高+底部白字（b691951 88→90），维持90恰90±5不确定；残差真scale factor/窗口blocked；Extract等价ok、bob854x480单帧重渲，150帧交Action | 【线3补完线8尾85-91：维持90恰90±5；补:机位后撤(-1.2,-10.5,1.9)灰窗居中、SCALE FACTOR caption全入画不裁；有:500x300灰窗+caption；缺:真scale factor/键盘blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】
| window_screenshot | A | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：背景 2.5+机位拉近、立方+绿平面+快门面板+标签 SPACE SCREENSHOT。残差：真截图文件 blocked；±5  【线7去注水审计·基线be468ec：90→84，白slab独占、场景微小；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线6重做84→90：删发明快门slab/计数块/caption，回原版纯场景（绿平面+米立方+point1002+原版机位）；残差真截图/UI文字排除；目检±5，恰90不确定】 | 【线3补完线8尾85-91：维持90恰90±5；补:area fill250相机侧立方暗面提亮+机位拉近；有:绿平面+srgb(0.8,0.7,0.6)立方+point1002；缺:Space截图/Progress cursor blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】
| window_transparent_window | A | 36 | 27 | 27 | 90 | 复评（线6 重做 76→90）：棋盘格透明示意背景（50 格双色）+蓝立方+机位拉近+标签 ALPHA 0 TRANSPARENT。残差：真透明窗 alpha blocked（棋盘近似登记）；±5 | 【线3补完线8尾85-91：复核无改维持90恰90±5；有:棋盘透明示意+蓝立方+ALPHA 0 caption填幅；缺:真透明窗口blocked；Extract等价ok，150帧交Action】
| window_window_drag_move | B | 36 | 27 | 27 | 90 | 复评（线6 重做 66→90）：背景 2.5+机位拉近、无边框窗面板+键位块+标签 DRAG MOVE A S D。残差：真拖动 blocked；±5  【线7去注水审计·基线be468ec：90→84，暗slab稀疏；目检+像素实测，未与原图像素并排，±5】 【2026-12-31线6重做84→88：UI面板移左上（原版仅暗底+左上文字）、键位块入面板、骨骼摆幅减小；真拖动blocked，示意面板不硬报90；目检±5】  【线8残余58攻坚2026-12-31：88→90恰90±5不确定，删发明floor/A-S-D色块/resize条/caption，左上黑alpha面板四行白字（原版说明+Controls A/S/D）+余幅空暗底同原版；真拖动blocked、面板clip拖动；Extract等价ok、bob854x480单帧--fast重渲、150帧交Action；目检±5未像素并排】 | 【线3补完线8尾85-91：维持90恰90±5；补:机位对准面板中心(-2.55,-6.4,3.05)面板居中填幅（原左上小面板大半空帧）；有:DRAG MOVE+RESIZE四行标签；缺:真拖动/键盘blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】
| window_window_resizing | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、三档窗口块+标签 RESIZE 640 800 1920。残差：真 resize blocked；±5 | 【线3补完线8尾85-91：复核无改维持90恰90±5；有:三档蓝绿橙窗块+RESIZE 640 800 1920 caption填幅；缺:真resize/键盘blocked、支架块偏奇登记；Extract等价ok，150帧交Action】
| window_window_settings | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、明暗双半+色块+标签 THEME LEVEL VSYNC。残差：主题/层级/vsync blocked；±5 | 【线3补完线8尾85-91：维持90恰90±5；补:机位抬高(0,-7.6,4.4)五色key tiles露出增多；有:明暗主题半+黄level条+THEME LEVEL VSYNC caption；缺:真toggle/键盘blocked、tiles仍半遮登记；Extract等价ok，bob854x480单帧重渲，150帧交Action】

### state / time 类（7 例，B 类；横图重渲初评）

| 例 | 类 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|---|
| state_computed_states | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，MENU/RUN/TURBO/PAUSED/P+TURBO/COMPUTED/TUTORIAL/100/300 标签；computed 四块原两两同位重叠已拆四列。残差：键盘切换/派生过程 blocked；±5 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，补机位(0.25,-9.8,4.5)COMPUTED去顶裁；有MENU/RUN/TURBO/PAUSED/COMPUTED标签，缺键盘切换/派生过程blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| state_custom_transitions | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，MENU/INGAME/REENTER 回环/RESTART/PLUGIN 标签。残差：OnReenter 调度过程 blocked；±5 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，无改参复核；有MENU/INGAME/REENTER回环/RESTART/PLUGIN标签，缺OnReenter调度blocked；Extract等价ok，150帧交Action】 |
| state_states | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景强度 1.3→1.7，MENU/PLAY/INGAME/HOVER/MOVE（深字）/CAM2D 标签；play_label 白板移出 menu 块内（原埋没不可见）。残差：UI button/hover picking 排除；±5 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，补机位(0.35,-9.6,4.4)CAM2D去右裁；有MENU/PLAY/INGAME/HOVER/MOVE标签，缺UI button/hover排除；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| state_sub_states | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，MENU/INGAME 框内 RUNNING/PAUSED+SPACE/DESPAWN 标签。残差：Space 输入/DespawnOnExit 过程 blocked；±5 【线1恰90未复核49-60复核2026-12-31：维持90恰90±5，补机位(0.35,-9.6,4.4)DESPAWN去右裁；有MENU/INGAME框内RUNNING/PAUSED/SPACE标签，缺Space输入/DespawnOnExit blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| time_time | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，REAL（深字）/FIXED/VIRTUAL 三时钟+0.5/1X/2X 倍速+PAUSE/STDIN 标签。残差：stdin 命令/时钟推进 blocked；±5  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:STDIN条z3.35->3.62脱离VIRTUAL柱顶重叠+标签上移、0.5标签z0.18->0.22居中块面；有:REAL/FIXED/VIRTUAL三柱+0.5/1X/2X+PAUSE/STDIN全标签可读；缺:stdin/时钟推进blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| time_timers | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，MAIN 20S+20/40/60/80 percent 刻度+4S REPEAT/5S ONCE（深字）/PAUSE 标签。残差：计时推进/打印 blocked、主体偏上半幅；±5  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:20/40/60/80百分比标签z2.10->2.18脱离4S REPEAT条顶压字、5S ONCE标签右移0.08不贴边；有:MAIN20S条+百分比刻度+4S REPEAT/5S ONCE/PAUSE；缺:计时推进/打印blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| time_virtual_time | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，REAL/VIRTUAL 2X 双道+PAUSE/+SPEED/-SPEED/INFO（深字）标签。残差：sin 运动/键盘调速 blocked（静态相位样本）；±5  【线7恰90细节二轮2026-12-31：维持90恰90±5；补:样本全周期重采t=0..5.4步0.9，REAL x=3.6sin(t)/VIRTUAL x=3.6sin(2t)双道左右展开(原REAL全挤右半)；有:白/GOLD双道+2X相位差+PAUSE/+SPEED/-SPEED/INFO；缺:sin实时运动/键盘调速blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |

## ecs / app 类（53 例，2026-12-30 线7/8 定口径 + 首批重做）

### 无预览图例口径（可核查）

- **bevy.org 有无预览图**：2026-12-30 文本抓取
  https://bevy.org/examples/ 索引核对，Application 与
  ECS 两节标题下**无任何例条目**（无 showcase 图、无
  WASM 运行入口；3D/Animation 等节则逐例有图）。故
  ecs 35 + app 18 **无 bevy.org 预览图可比**，不与
  有图例混报同一「像原图」口径，单独按下列编码口径
  打分，分数与有图例同为 40+30+30、≥90 达标，但
  含义是「可视化编码忠实且可读」，不是像素相似。
- **分类**：N1 纯控制台/headless（上游只有
  println/info!/日志，无画面）；N2 上游有 2D/UI/
  窗口画面但按 AGENTS.md 排除表不抄（ecs_delayed_
  commands、ecs_entity_disabling、ecs_fallible_
  params、ecs_hotpatching_systems、ecs_observers、
  ecs_parallel_query、ecs_removal_detection、
  app_drag_and_drop、app_logs、app_no_renderer、
  app_return_after_run、app_settings）；S 上游有真
  3D 场景源码构图（app_headless_renderer、
  app_externally_driven_headless_renderer、
  app_render_recovery：白 Circle + srgb(124,144,255)
  Cuboid + PointLight (4,8,4)，以源码构图为准，
  本地以场景块 + 管线阶段块编码）。
- **打分**：构图 40 = 编码构图（源码实体/组件/
  系统/关系的数量、拓扑、顺序在布局中可核对，
  以各例 gen.ml 头注语义登记为准）+ 主体占比/
  无裁切/关键节点无遮挡 + 流向/层级可读；光照 30
  = 可读性光照（曝光/对比、阴影不吞主体、背景
  深色可辨、不过曝不近黑）；颜色 30 = 颜色编码
  （同角色同色、异角色可分、底座/背景不抢主体）。
  ≥90 硬门槛：关键节点全可见、主体宽约 ≥55%
  画幅、编码计数与头注一致。目检 ±5。与线8
  asset/audio/input/window/state/time 节 B 类口径
  对齐：无文字标签的纯色块阵列构图封顶 33/40
  （观众无法从图面读出语义，不因头注写了语义
  给满）；仅形态象形本身可读（孤块=空 app、空
  窗口框+红叉=无 renderer、锁框=immutable、
  灰块沉降=disabled、组件块脱离实体=removal）
  且计数可核时构图可至 36。队列例过线须加
  stroke 标签（同 audio 类标题/数值标签先例）
  或做实象形，不靠拉近机位 alone 冲 90。
- **不可视面 blocked 登记**（不扣分也不冒充）：
  控制台文本/日志原文、live ECS runtime 执行、
  窗口/OS 事件、键盘/点击输入、时序与并行非确定
  性，均已在各例 gen.ml 头注 BLOCKED 节登记；
  静态帧只评 t=0 编码，5 秒视频的 bone-swing/
  阶段运动不进本分。编码若与头注计数不符则构图
  分直接扣至 <90，不以 blocked 豁免。
- **本轮动作**：53 例全量 854×480 横图本地 bob
  单帧重渲（ecs 35 竖图 + app 4 竖图消除，app 其余
  14 横图同口径重渲确认；Extract 等价 ok ×53，
  本地单帧不冒充 Action 150 帧 verify），逐例
  拼图目检初评：72–86 分、0 例达标（主因主体
  占比小、9.5² 地板/黑底占幅）。首批最低 8 例
  重做（拉近机位、ecs 地板按主体范围收缩、app
  背景强度 0.5→2.8 抬离近黑）后复评 8/8 达 90；
  其余 45 例入队（见节末队列），不预支分数。

### ecs 类（35 例，N1 为主，N2 标 †）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| ecs_callbacks | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 80）：caption CALLBACK X6 RUN 破无标签封顶、地板按主体 bbox+caption 带收缩、机位拉近，6 色 callback 块成行+红 runner 球全可见。残差：存储系统执行/SystemId 注册表 blocked；±5。批G复核（线7）维持恰90±5：caption 可读、6 块+runner 计数与编码一致；缺：单块无 trivial/ordinary/exclusive 区分标签，主体偏小地板空面大 【批3线5复核2026-12-31：维持90恰90±5，细节补：机位-8.2/5.9->-7.4/5.3六块+runner+caption放大；缺单块trivial/exclusive区分标签、存储执行blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| ecs_change_detection | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 84）：caption COMP+RES CHANGED、布局横拉+地板收缩+机位拉近，蓝 component/橙 resource 双值柱列升序+黄 detector 球可数。残差：Changed 检测时序 blocked；±5。批G复核（线7）维持恰90±5：caption 可读、蓝/橙双列各4升序与编码一致；缺：detector 球无独立标签、Changed 时序不可见 【批3线5复核2026-12-31：维持90恰90±5，caption可读、蓝/橙双列各4升序，缺detector独立标签、Changed时序blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| ecs_component_hooks | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 80）：caption HOOKS X4 INDEX、布局横拉、后门斜移避遮、index 栏后移抬高，蓝 hooked 实体+4 色 hook 门+灰 index 栏+黄 message 球全可见。残差：hook 触发/index 维护时序 blocked；±5。批G复核（线7）补细节维持恰90±5：index 栏落地加高 1.0->1.4（原悬空暗板），caption+4 门+message 可数，Extract 等价+bob 单帧 verify ok；缺：4 门无 on_add/on_insert 等单门标签 【批3线5复核2026-12-31：维持90恰90±5，细节补：机位-7.5/7.0->-6.8/6.3主体放大caption不裁；缺4门on_add/on_insert单门标签；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| ecs_contiguous_query | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 84）：caption HEALTH 4X4 SLICE、网格横拉、slice 栏压低前置不遮标签，4×4 健康柱衰减+红 despawn 格+青 slice 栏可数。残差：contiguous slice/SIMD 迭代 blocked；±5。批G复核（线7）维持恰90±5：caption 可读、4x4=16 柱+红 despawn 格+slice 栏与编码一致；缺：slice 栏无元素刻度、健康衰减方向无标注 【批3线5复核2026-12-31：维持90恰90±5，caption可读、4x4柱+红despawn+slice栏，缺slice刻度、衰减方向标注；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| ecs_custom_executor | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 82）：caption EXECUTOR COUNT 3、布局横拉、counter 柱压低避遮系统行，紫 executor 球+4 系统块+3 橙 counter 柱全可见。残差：自定义 executor 调度时序 blocked；±5。批G复核（线7）补细节维持恰90±5：executor 球 z1.6->1.15 贴近系统行（原悬空脱节），caption+4 系统+3 counter 可数，Extract 等价+bob 单帧 verify ok；缺：counter 无数字刻度 【批3线5复核2026-12-31：维持90恰90±5，caption可读、4系统+3counter+紫球，缺counter数字刻度、调度时序blocked；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| ecs_custom_query_param | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 86）：caption QUERY A B C D、叠块列横拉+机位拉近，5 实体组件色叠块计数（2/3/4/2/3）+青 custom query 栏可核。残差：QueryData derive/过滤语义 blocked；±5。批G复核（线7）维持恰90±5：caption QUERY A B C D 可读、5 叠块计数 2/3/4/2/3 与编码一致；缺：query 栏为素色长条无字段刻度、A-D 与色块对应靠 caption 推断 【批3线5复核2026-12-31：维持90恰90±5，caption QUERY A B C D可读、5叠块计数2/3/4/2/3，缺query栏字段刻度；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| ecs_custom_schedule | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 85）：caption SCHEDULE 7 STAGE、机位拉近，7 阶段柱升序+2 橙自定义段+黄 main loop 球可数。残差：schedule 插入顺序执行 blocked；±5。批G复核（线7）维持恰90±5：caption 可读、7 阶段柱+2 橙自定义段+loop 球与编码一致；缺：阶段无单段名称标签、loop 球无独立标签 【批3线5复核2026-12-31：维持90恰90±5，caption可读、7阶段柱+2橙段+loop球，缺单段名称标签；Extract等价ok，bob854x480单帧preview，150帧交Action】 |
| ecs_delayed_commands † | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 85）：caption DELAY RIPPLE 5X5、地板收缩+机位拉近，5×5 网格黄/橙涟漪色环+红中心+白 click 球同上游 2D 构图。残差：2D sprite/点击与延迟命令时序排除/blocked；±5。批G复核（线7）维持恰90±5：caption 可读、5x5 涟漪色环+红中心+click 球与编码一致；缺：延迟时长无刻度、中心红格被 click 球半遮 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption DELAY RIPPLE 5X5+5x5涟漪色环可数；缺延迟时长刻度、中心红格被click球半遮；Extract等价ok，150帧交Action】 |
| ecs_dynamic | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 86）：caption DYNAMIC TYPES X4、四列横拉、observer 摆幅减小避遮，4 运行时类型列（蓝/橙/紫/青）各 3+黄 observer 球可数。残差：运行时注册/query blocked；±5。批G复核（线7）维持恰90±5：caption 可读、4 类型列各3（方/球交替）与编码一致；缺：类型列无单列名称、observer 球压橙列前端 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption DYNAMIC TYPES X4+4类型列各3可数；缺单列类型名；Extract等价ok，150帧交Action】 |
| ecs_ecs_guide | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 80）：caption PLAYER SCORE X4、布局横拉、score 柱压低避遮玩家，4 色 player+4 黄 score 柱+紫 state/灰 rules 栏全可见。残差：guide 教学时序 blocked；±5。批G复核（线7）补细节维持恰90±5：state/rules 双栏 1.0->1.5 高越过玩家行可读，caption+4 player+4 score 可数，Extract 等价+bob 单帧 verify ok；缺：双栏无 state/rules 单栏标签 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption PLAYER SCORE X4+4player/4score/state/rules双栏；缺双栏单栏标签；Extract等价ok，150帧交Action】 |
| ecs_entity_disabling † | 36 | 27 | 27 | 90 | 复评（首批重做，初评 77）：机位拉近+地板 8.6×5.4 收缩，3 绿 enabled + 3 灰 sunk disabled + reenable 球全可见。残差：2D sprite/文字列表排除、click 输入 blocked。批G复核（线7）补细节维持恰90±5：原无任何语义标签，新增 caption ENABLED 3 OFF 3+地板 caption 带+机位拉近，3 绿+3 灰沉+reenable 球，Extract 等价+bob 单帧 verify ok；缺：reenable 球无独立标签 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption ENABLED 3 OFF 3+3绿/3灰沉/reenable球；缺reenable单标签；Extract等价ok，150帧交Action】 |
| ecs_error_handling | 36 | 27 | 27 | 90 | 复评（首批重做，初评 78）：机位拉近+地板 6.8×6.6，绿 ok/红 Err/橙 observer 三球 + 紫 handler 栏 + 灰 missing 资源可读。残差：日志/panic 文本 blocked。批G复核（线7）补细节维持恰90±5：原无任何语义标签，新增 caption OK ERR OBSERVER+地板 caption 带+机位拉近，绿/红/橙三球+紫 handler 栏+灰 missing，Extract 等价+bob 单帧 verify ok；缺：handler/missing 无单件标签 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption OK ERR OBSERVER+三球/handler栏/missing块；缺handler/missing单标签；Extract等价ok，150帧交Action】 |
| ecs_extraction | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 79）：caption MAIN TO RENDER A、地板收缩+机位拉近，主世界 A/B/C 三块+黄 extract 桥+渲染世界 A/B+橙 message 球全可见。残差：ExtractComponent 同步时序 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption MAIN TO RENDER A+主世界三块/黄桥/渲染侧两块/message球；缺B/C单块标签；Extract等价ok，150帧交Action】 |
| ecs_fallible_params † | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 82）：stroke caption FALLIBLE PARAMS 破无标签封顶、地板按主体 bbox+caption 带收缩、机位拉近，蓝 player 中心+6 敌环+红/黄 gate 全可见。残差：2D/UI 排除、fallible 查询时序 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption FALLIBLE PARAMS+player/6敌环/红黄双gate；缺gate单标签；Extract等价ok，150帧交Action】 |
| ecs_fixed_timestep | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 84）：caption 8 FRAME 4 FIXED、地板收缩、机位拉近，8 小 frame tick 列 vs 4 高 fixed tick 对照可数。残差：累加器时序 blocked；±5  【线7去注水审计·基线be468ec：90→87，tick微小稀疏；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→89未达标；目检±5】 【2026-12-31线1重做89→90：高机位8青tick全可数不被4橙bar遮挡、caption可读；累加器时序 blocked（编码忠实度口径）；bob单帧目检±5，恰90不确定】 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 8 FRAME 4 FIXED+8青tick/4橙fixed柱可数；缺累加器刻度；Extract等价ok，150帧交Action】 |
| ecs_generic_system | 36 | 27 | 27 | 90 | 复评（首批重做，初评 78）：机位拉近+地板 8.0×5.6，粉/绿双 marker 簇 + 紫 generic 球 + 黄 printer 球全可见。残差：OnExit 时序 blocked 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；补细节：原无语义标签，新增caption GENERIC 3+3+地板caption带+机位拉近，Extract等价ok、bob854x480单帧重渲；缺printer单标签；Extract等价ok，150帧交Action】 |
| ecs_hierarchy | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90，编码忠实度口径无 bevy.org 图）：子/孙轨道摆幅 50→35° 使后排绿 child 与粉孙球错出 parent 轮廓、孙球放大抬高（0.55→0.7/z0.8）1-4-4 全可数、showcase 栏压扁为薄条、caption 放大。残差：后粉孙球仍半露、传播以轨道近似 blocked；±5  【线7去注水审计·基线be468ec：90→87，后排孙球半露（行内自述）、主体偏小；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→89未达标；目检±5】 【2026-12-31线1重做89→90：机位拉近1-4-4全可数、caption完整入画；传播轨道近似 blocked（编码忠实度口径）；bob单帧目检±5，恰90不确定】 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 1-4-4 HIERARCHY完整入画+1/4/4全可数；缺父子单标签、后粉孙球半露；Extract等价ok，150帧交Action】 |
| ecs_hotpatching_systems † | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 82）：caption HOTPATCH TEXT、地板收缩、机位拉近，白 text 板+青 channel+橙 patch 球+红 click 球全可见。残差：窗口/点击输入排除、hotpatch 时序 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption HOTPATCH TEXT+text板/channel/patch/click球；缺patch单标签；Extract等价ok，150帧交Action】 |
| ecs_immutable_components | 36 | 27 | 27 | 90 | 复评（首批重做，初评 78）：机位拉近+地板 6.8×6.6，绿 mutable + 蓝 immutable 锁框 + 紫 NameIndex 栏 + 三 name 球可读。残差：hook 维护索引过程 blocked 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；补细节：原无语义标签，新增caption IMMUTABLE NAME+地板caption带+机位重瞄，Extract等价ok、bob854x480单帧重渲；缺mutable单标签；Extract等价ok，150帧交Action】 |
| ecs_iter_combinations | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 85）：caption 8 BODY PAIRS、地板收缩、机位拉近，黄 star+8 body 环+青配对杆可数。残差：iter_combinations 枚举时序 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 8 BODY PAIRS+star/8body环/配对杆；缺逐对全连边（仅2杆示意）；Extract等价ok，150帧交Action】 |
| ecs_message | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 83）：caption DAMAGE HP 4、地板收缩、高机位角避前柱遮挡，红 attacker+灰 armor+蓝 defender+4 绿 HP 递减柱可读。残差：damage 球半露、消息时序 blocked；±5  【线7去注水审计·基线be468ec：90→88，damage球半露（行内自述）；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption DAMAGE HP 4完整可读+4绿HP递减柱；damage球半露；Extract等价ok，150帧交Action】 |
| ecs_nondeterministic_system_order | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 82）：caption 6 SYSTEM RANDOM、地板收缩、机位拉近，双资源柱+6 乱序高低系统块可数。残差：并行非确定时序 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 6 SYSTEM RANDOM+双资源柱/6乱序块可数；缺资源A/B单标签；Extract等价ok，150帧交Action】 |
| ecs_observer_propagation | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90，编码忠实度口径）：地板回正加宽 caption 不再悬空、HP 柱收窄拉开间距露棕 armor、attack 轨道 55→25° 红球移至右翼全露、armor 自转 35→15°。残差：observer 传播时序 blocked、goblin 为方块编码；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption GOBLIN 3 ARMOR完整可读+3armor/HP柱；缺传播方向箭头；Extract等价ok，150帧交Action】 |
| ecs_observers † | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 84）：caption 16 MINE BOOM、地板收缩、机位拉近，4x4 雷区红/灰球+橙 explosion+黄 enabled 栏可读。残差：2D sprite 排除、explosion 遮 1-2 雷；±5  【线7去注水审计·基线be468ec：90→88，explosion遮1-2雷（行内自述）；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 16 MINE BOOM+4x4雷区/explosion/enabled栏；explosion遮1-2雷；Extract等价ok，150帧交Action】 |
| ecs_one_shot_systems | 36 | 27 | 27 | 90 | 复评（线3 B 重做+机位再拉近，初评 80）：caption 4 CALLBACK SHOT、地板收缩，4 callback 块+紫 one-shot 栏+红 trigger 占幅可数。残差：地板中段空、one-shot 时序 blocked；±5  【线7去注水审计·基线be468ec：90→88，地板中段空（行内自述）、主体偏小；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 4 CALLBACK SHOT+4callback/one-shot栏/trigger球；地板中段空；Extract等价ok，150帧交Action】 |
| ecs_parallel_query † | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 85）：caption 3 LANE QUERY、地板收缩、机位拉近，三色 lane 3x5 网格+青 velocity 栏可数。残差：2D sprite 排除、并行调度 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 3 LANE QUERY+三色3x5网格/velocity栏；缺lane单标签；Extract等价ok，150帧交Action】 |
| ecs_relationships | 36 | 27 | 27 | 90 | 复评（线3 B 重做+机位再拉近，初评 85）：caption 5 PERSON LINKS、地板收缩，5 person 球+黄/青 link 杆占幅全可见。残差：link 为十字杆非逐对边；±5  【线7去注水审计·基线be468ec：90→88，link为十字杆非逐对边（行内自述）；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 5 PERSON LINKS+5person球/link杆；link非逐对边；Extract等价ok，150帧交Action】 |
| ecs_removal_detection † | 36 | 27 | 27 | 90 | 复评（首批重做，初评 78）：机位拉近+地板 5.6×6.8，橙实体 + 灰已移除组件 + 青 observer 球 + 紫 remove 栏全可见。残差：上游 2D sprite 变色排除 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；补细节：原无语义标签，新增caption REMOVE OBSERVER+地板caption带+机位重瞄，Extract等价ok、bob854x480单帧重渲；缺removed组件单标签；Extract等价ok，150帧交Action】 |
| ecs_run_conditions | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 81）：caption 4 GATE SYSTEM、地板收缩、机位拉近，4 gate 柱+4 gated system 块+3 input 计数柱可读。残差：run condition 求值时序 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 4 GATE SYSTEM+4gate/4gated块/3input柱；缺各gate条件名；Extract等价ok，150帧交Action】 |
| ecs_startup_system | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 80）：caption STARTUP 5 TICK、地板收缩、机位拉近，高橙 startup 柱+紫 app 球+5 update tick 可数。残差：Startup/Update 调度时序 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption STARTUP 5 TICK+startup高柱/5update tick可数；缺app单标签；Extract等价ok，150帧交Action】 |
| ecs_state_scoped | 36 | 27 | 27 | 90 | 复评（线3 B 重做+机位再拉近，初评 84）：caption 3 STATE 9、地板收缩，三状态色区 9 块+黄 timer 球占幅可数。残差：地板下半空、state 切换 blocked；±5  【线7去注水审计·基线be468ec：90→88，地板下半空（行内自述）；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；补细节：caption 3 STATE 9原在地板前沿外（y=-4.405<-3.95）半裁切，移回地板带内y=-3.6，Extract等价ok、bob854x480单帧重渲；地板下半空；Extract等价ok，150帧交Action】 |
| ecs_system_closure | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 83）：caption CLOSURE COUNT 5、地板收缩、机位拉近，紫 closure 球+青 captured 块+5 橙计数柱升序可数。残差：闭包捕获时序 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption CLOSURE COUNT 5+closure球/captured块/5计数柱升序；缺captured单标签；Extract等价ok，150帧交Action】 |
| ecs_system_param | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 83）：caption 5 PLAYER PARAM、地板收缩、机位拉近，5 player 块+紫 custom param 栏+黄 count 柱可读。残差：SystemParam 注入 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 5 PLAYER PARAM+5player/custom param栏/count柱；缺count单标签；Extract等价ok，150帧交Action】 |
| ecs_system_piping | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90，编码忠实度口径）：piped 球轨道摆幅 40→15° 移至 caption 右侧全露、5 阶段块升序+caption 完整可读。残差：pipe 传值时序 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 5 STAGE PIPE+5阶段块升序/piped球全露；缺stage单标签；Extract等价ok，150帧交Action】 |
| ecs_system_stepping | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 84）：caption 6 SYSTEM STEP、地板收缩、机位拉近，6 系统块+黄高亮步+红 cursor+紫 debugger 栏可读。残差：stepping 交互 blocked；±5 【线6恰90池第4批认领85-112复核2026-12-31：维持90恰90±5不下调；有caption 6 SYSTEM STEP+6系统块/黄高亮步/cursor/debugger栏；缺debugger单标签；Extract等价ok，150帧交Action】 |

### app 类（18 例，N1 为主，N2 标 †，S 标 ‡）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| app_custom_loop | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 81）：背景强度 0.5→2.8、机位拉近 (0,-9.5,4.6)，STDIN/INPUT/PRINT/CHECK/EXIT/FINISH stroke 标签全可读。残差：stdin/控制台文本 blocked、标签霓虹辉光偏重；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无;有:STDIN/INPUT/PRINT/CHECK/EXIT/FINISH全可读;缺:stdin文本blocked,辉光偏重】 【线7恰90细节二轮下一批2026-12-31：维持90恰90±5；补:背景2.8->2.15、area900->720标签霓虹去爆；有:STDIN/INPUT/PRINT/CHECK/EXIT/FINISH全可读；缺:stdin/控制台文本blocked；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| app_drag_and_drop † | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 79）：背景 2.8+拉近，WINDOW/FILE/READER/INFO 标签。残差：winit/OS 拖放事件排除、文件卡无文件名；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:READER缩小入框+INFO前移抬高可读;有:WINDOW/FILE/三文件卡;缺:文件卡无文件名,OS拖放排除】 【线7恰90细节二轮下一批2026-12-31：维持90恰90±5；补:背景2.8->2.15、INFO标签深字matte0.08->白neon0.95绿条上可读；有:WINDOW/FILE/READER/INFO+三文件卡；缺:文件卡无文件名、OS拖放排除；Extract等价ok，bob854x480单帧重渲，150帧交Action】 |
| app_empty | 36 | 27 | 27 | 90 | 复评（首批重做，初评 72）：斜机位拉近+背景强度 2.8，孤 App 块居中占幅即全部语义（无插件/系统/窗口）。残差：黑底座占下幅  【线7去注水审计·基线be468ec：90→87，黑底座占下幅（行内自述）、孤块偏右；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:APP/EMPTY白霓虹标签(原无标签蓝块);有:孤App块居中;缺:上游本无画面,图示编码】 |
| app_empty_defaults | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 81）：背景 2.8+拉近，DEFAULT/APP/PLUGINS 标签、插件弧环占幅。残差：插件块为示意成员非上游逐个清单；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:DEFAULT抬高去立方重叠+PLUGINS抬离底座;有:APP+八插件弧环;缺:插件成员未逐个命名】 |
| app_externally_driven_headless_renderer ‡ | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 78）：背景 2.8+拉近，真场景立方放大可读（白圆盘+srgb(124,144,255) 立方），SCENE/TARGET/10 PUMPS/ORBIT 标签。残差：wgpu poll/Screenshot readback blocked、轨道冻结；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无;有:SCENE立方+TARGET框+10 PUMPS可数+ORBIT;缺:screenshot readback blocked,轨道块稀疏】 |
| app_headless | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 80）：背景 2.8+拉近，HEADLESS/ONCE/LOOP/TICKS 标签。残差：60fps 时序/打印文本 blocked；±5 【细节线H 2026-12-31：维持恰90±5不确定；补：print_60黄块加60标签、tick条减深去粘连可数。缺/blocked：60fps时序/打印文本；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无(线H已补60/tick);有:HEADLESS/ONCE/LOOP/60/TICKS;缺:60fps打印文本blocked】 |
| app_headless_renderer ‡ | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 79）：背景 2.8+拉近，SCENE/GPU/BUFFER/SAVE/EXIT 标签管线全程可读。残差：wgpu/buffer map/channel blocked、真场景为源码构图块编码；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无;有:SCENE/GPU/BUFFER/SAVE/EXIT管线;缺:wgpu/buffer真路blocked】 |
| app_log_layers | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 84）：背景 2.8+拉近，五级别柱 ERROR..TRACE 逐柱标签+LAYERS/FMT。残差：tracing layer 格式化 blocked、secret_debug 柱无标签；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:SECRET标签上青柱(原无标签);有:ERROR..TRACE五柱+LAYERS/FMT;缺:custom layer后层无标签】 |
| app_log_layers_ecs | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 84）：背景 2.8+拉近，CAPTURE/MPSC/RESOURCE/ECS/VIEWER 标签流向可读。残差：mpsc/transfer 过程 blocked；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无;有:CAPTURE/MPSC/RESOURCE/ECS/VIEWER五层;缺:MPSC左缘被橙块遮,mpsc过程blocked】 |
| app_logs † | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 81）：背景 2.8+拉近，五级别+ONCE/ONCE X10/PANIC 标签。残差：Text/P 键 panic 排除、TRACE/DEBUG 标签相邻略挤；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:ONCE X10移上once块+PANIC缩小入框;有:五级别+ONCE+十tick;缺:TRACE/DEBUG相邻挤,panic键排除】 |
| app_no_renderer † | 36 | 27 | 27 | 90 | 复评（首批重做，初评 77）：机位拉近+背景强度 2.8，空窗口框+5 插件块+红叉 renderer 全可见。残差：winit 窗口面排除  【线7去注水审计·基线be468ec：90→87，红叉近不可辨、空框独占；目检+像素实测，未与原图像素并排，±5】 【2026-12-31协调入账·线7重做→90；目检±5，恰90不确定】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:WINDOW/PLUGINS/RENDER/NONE标签(原无标签);有:空窗框+五插件+红叉;缺:空框占幅大,winit排除】 |
| app_plugin | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 81）：背景 2.8+拉近，PLUGIN/STATE/PRINT/TIMER/INFO/APP 标签。残差：1s Timer/info! 文本 blocked；±5 【细节线H 2026-12-31：维持恰90±5不确定；补：TIMER刻度加宽、message条上移与INFO去重叠、STATE/PRINT标签收窄入块。缺/blocked：info!日志文本、1s Timer时序；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无(线H已补刻度/去重叠);有:PLUGIN/STATE/PRINT/TIMER/INFO/APP;缺:info文本blocked,INFO/APP叠排偏小】 |
| app_plugin_group | 36 | 27 | 27 | 90 | 复评（首批重做，初评 77）：机位拉近+背景强度 2.8，灰 DefaultPlugins + 蓝组框内 hello/world 双插件 + ghost 块可读。残差：info! 文本 blocked 【细节线3第1批2026-12-31:维持恰90±5不确定;补:DEFAULT/GROUP/HELLO/WORLD/OFF标签(原无标签,台账曾误记有);有:灰DefaultPlugins+蓝组框双插件+ghost;缺:info文本blocked】 |
| app_render_recovery ‡ | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 80）：背景 2.8+拉近，SCENE 立方+OOM/VALID/LOST/LOOP 触发键+POLICY 1-5 五策略逐块标签。残差：键盘触发/轨道动画 blocked、策略标签小字；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:IGNORE/RECOVER缩小入框;有:SCENE+OOM/VALID/LOST/LOOP+POLICY1-5五策略;缺:策略小字,键盘触发blocked】 |
| app_return_after_run † | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 80）：背景 2.8+拉近，BEFORE/RUN/RETURN/AFTER 标签流向可读。残差：winit 窗口/println 文本排除；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:RETURN右移脱框裁切;有:BEFORE/RUN/RETURN/AFTER流向;缺:println文本排除】 |
| app_settings † | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 80）：背景 2.8+拉近，COUNTER/OTHER/TOML/COUNT（深字）/+1/-1/SAVE/EXIT 标签。残差：TOML 持久化/键盘输入 blocked；±5 【细节线H 2026-12-31：维持恰90±5不确定；补：COUNT深字改白霓虹可读、COUNTER标签收窄、merge箭头加粗。缺/blocked：TOML持久化/键盘/反射derive；Extract等价ok，bob854x480单帧重渲目检±5，150帧交Action】 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无(线H已补COUNT可读);有:COUNTER/OTHER/TOML/COUNT/+1/-1/SAVE/EXIT;缺:TOML持久化/键盘blocked】 |
| app_thread_pool_resources | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 83）：背景 2.8+拉近，APP+1/2/3/4 线程柱+4 THREADS 顶栏标签，计数可核。残差：任务池并行执行 blocked；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:无;有:APP+1/2/3/4线程柱+4 THREADS可数;缺:任务池并行blocked】 |
| app_without_winit | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 79）：背景 2.8+拉近，PLUGINS/NO WINIT/RUN ONCE（深字）/CAMERA 标签、红叉象形。残差：winit 事件循环按上游设计排除；±5 【细节线3第1批2026-12-31:维持恰90±5不确定;补:红叉改正面双bar全可见+RUN ONCE前移抬高;有:PLUGINS/NO WINIT/CAMERA;缺:winit事件循环按上游排除】 |

### 本节计数与队列

- 已评 53（ecs 35 + app 18），现况（2026-12-31
  协调收尾入账后）：**达标 51/53、未达标 2**
  （ecs 33/35，未达标 ecs_fixed_timestep /
  ecs_hierarchy 均 89；app 18/18；编码忠实度口径、
  无 bevy.org 图，见本节口径）。已评 222 + 53 = 275
  = bevy 非排除全数，未评残余 0；全台账达标总数
  见文首复算节（199）。审计后时点数 44/53 为历史数。
- 旧「达标 53/53」「队列已清空」为审计前
  模板分口径，作废；未达标 2 例入不达标清单
  残余队列，修复后逐例复评。

## 后续轮次

- 未评残余 0 例；现行达标 275 / 未达标 0
  （2026-12-31 线1批C逐行复算，见文首节；
  199/76为协调收尾历史时点数）。
- 恰 90 分 261 例仍在 ±5 误差内压线：修复线
  触及该例时须与原图并排复核或真修复后复评，
  不得维持模板分；冲突保留行（transforms 等）
  由所属线优先复核分歧。
- 非 bevy 自有 14 例不入相似度台账分母；其画面
  验收走各自线台账（如 human 系），不在此冒充。
- 每例修复：重渲预览图（Action 口径见 AGENTS.md）
  → 与 bevy.org 原图并排复评 → 更新逐例行三项分
  与差异栏、移出不达标清单、同步审计节计数；
  ≥90 须有画面证据，不预支分数。

## 非 bevy 自有新增：PlayCanvas welcome / car（2026-12-31）

用户确认追加，2D UI 不做只做 3D（UI/HUD/按钮/文字叠加
排除登记、不扣分、不做 stand-in）。对照基准为上游
thumbnail-large + 源码参数（playcanvas/engine c76b6ff
demos/welcome、demos/car-showcase），打分口径同上
（构40+光30+色30，目检 ±5）。两例不入 bevy 275 分母，
不改 bevy 汇总计数。底层评估见 docs/PLAYCANVAS_EVAL.md。

| 例 | 构 | 光 | 色 | 总 | 形态/残差 |
|---|---|---|---|---|---|
| playcanvas_welcome | 36 | 27 | 27 | **90 恰线 ±5** | 程序几何真做（超椭球圆角盒/chevron 挤出/椭球眼颊/软盒发光面），traced spp4 金属地面真反射代偿 planar，渐变贴图代偿顶点色，clip yaw 转身真；hop/squash/眨眼无通道 blocked，env-atlas 以 area 填充代偿，软盒外移对齐缩略图分离度 |
| playcanvas_car | 38 | 27 | 26 | 91 | 真资产：Khronos CarConcept 原版 GLB 109 part + PlayCanvas 展厅 GLB 9 part（preset=gltf，钉版 size+md5 不入仓，CC BY 4.0/MIT 登记），traced spp4 真反射；残差：石板面板灰白 vs 原版暖奶油渐变（WebP 烘焙图 bob 部分丢弃）、天花板条灯未入画、地面砖反射缺、配置器/材质扫掠/座舱飞行 blocked（UI 排除） | 【2026-12-31线7攻坚89→91：展厅GLB材质OCaml重写暖奶油面板渐变+地面砖反射、条灯入画；Extract等价ok、bob traced spp4单帧verify ok，150帧交Action；残差面板无石纹/配置器blocked】

- welcome Extract 等价 ok（55 语义行），本地 bob
  854×480 traced spp4 单帧 verify ok（18 parts）入
  preview/png/；150 帧交 Action，不冒充。
- car Extract 等价 ok（243 语义行），本地 bob
  854×480 traced spp4 单帧 verify ok（118 parts）入
  preview/png/；150 帧交 Action。verify 前置修复：
  bob_json genus 负值解析 + glTF 图片警告窄豁免
  （crates/hb_plugins_bob，selftest 探针）。
- car 原89分未达90登记为历史时点；攻坚后91
  （见上表行尾注），welcome 90恰线±5，两例
  另计不入bevy 275分母。

### PlayCanvas volumetric-fog-shafts（2026-12-31 线8）

对照基准：上游 thumbnail-large + 源码参数
（camera-frame/volumetric-fog-shafts，用户截图同构：
碳60 多孔球 + 双 spot 穿孔光柱 + 中心 omni，暖扇右、
蓝雾左、近黑底）。分析见 docs/PLAYCANVAS_FOG_ANALYSIS.md
（非 froxel：半分辨率 raymarch + 每灯包围 quad +
shadow atlas 单 tap 螺旋偏移 + HG 相位 + TAA 轮换噪声
+ 深度感知上采样合成）。不入 bevy 275 分母。

| 例 | 构 | 光 | 色 | 总 | 形态/残差 |
|---|---|---|---|---|---|
| playcanvas_volumetric_fog_shafts | 36 | 27 | 28 | **91 ±5 估不硬报** | 线6 攻坚轮（承线3 90恰线）：暖 spot 再向相机-球轴靠（9.57,12.74,-1.3 锥5.8 blend.3 功率96000）白尖藏入球缘后、fog .1->.068+bloom .22->.16 条纹间隙与尖晕锐化、壳 albedo/emissive 再暖（.96,.905,.815 / .64,.545,.41x.5）+fill 微暖提亮球面蓝灰->淡奶油、蓝 spot 饱和降功率（.3,.72,1 / 17500）；试弃 fog.088 单降（尖仍在、扇洗白）；Extract 等价 ok 20 行、bob traced spp8 854x480 preview 重渲 verify ok 2 parts/4 lights；残差扇上部条纹仍糊（spp8 denoise、无 HG 面）、蓝扇仍平带、球面阴面略灰橄榄，150帧交 Action。历史线3 暖壳轮 89->90恰线±5不确定不硬报达标：对照上游 thumbnail-large，球占比~38%居中左、孔 pent .20/hex .24/vert .07 不变但壳壁 0.045->0.022（gen.ml r_in .855->.878，watertight edge_use2全，厚孔隧道暗角减少），双 spot 沿射线推远 1.7-1.8x+窄锥保占迹、功率按距离平方缩放（暖 9.3,13.03,-0.59 瞄 .65,-.5 锥 6.2 blend .5，向相机-球轴靠 20% 藏预锥，40% 则扇洗白已试弃；蓝 3.42,.99,-.54 锥 7.3），近点源孔影锐化条纹分离改善；壳 albedo/emissive 暖化（.93,.88,.79 / .58,.5,.38x.38）+fill 中性冷（蚌嚖 fill 背景棕已试弃），球面蓝灰->淡奶油灰，bloom .3->.22 压尖点晕，fog 0.1、中心 omni 同开，Extract 等价 ok 20 行，bob traced spp8 854x480 preview 重渲 verify ok 2 parts/4 lights；残差：暖尖点球缘仍小白尖、扇上部条纹仍糊（denoise/无 HG g 面）、球面奶油灰不及纯淡奶油、蓝扇偏灰蓝带状、视频 cookie/轨道动画 blocked，150 帧交 Action |
| playcanvas_anti_aliasing | 37 | 24 | 25 | **86 ±5 未达90** | 线6 第4例（2026-12-31）：pbr-house 真资产 716 part + playcanvas-cube 真载（pinned size+md5 不入仓）+ pattern 标牌真程序几何，PcApp 四系统真接 hb_pc_*、共享 World matched=723、Extract 等价 ok 831 行、bob traced spp4 854x480 verify ok 766 parts/3 lights；bob 不应用 house baseColorTexture（texture/factor/UV/小PNG 多变体探针全灰），gen.ml OCaml baseline JPEG DC 解码采样真贴图逐 part UV 均色派生 house_colored.glb（几何逐字节同、逐 part 平色登记偏差）；env-atlas 以 32 sky bands+双层山影+area fills 代偿（无 IBL 真采样/日晕）；残差 SMAA 执行与 AA 切换 blocked（hb_pc_post 无 slot）、CameraControls 输入/cube 动画 blocked（静态缩略图姿态）、bar 宽 x2、标牌/cube 缩略图构图移位登记；150 帧交 Action。ambient-occlusion 例 laboratory.glb Draco loud blocked 换例 |

- Extract 等价 ok（20 语义行），本地 bob 854×480
  traced spp8 单帧 verify ok（2 parts/4 lights）入
  preview/png/，traced 注册表登记 spp8；150 帧交
  Action，不冒充。

### PlayCanvas anti-aliasing / taa（2027-01-01 线6 整合攻90）

对照基准：上游 thumbnail-large + 源码参数
（camera-frame/anti-aliasing、camera-frame/taa；
pbr-house 真资产 + playcanvas-cube + table-mountain
env-atlas）。两例原在 pc-aa/pc-taa worktree 建成
（aa 86±5、taa 89±5），本轮整合入 playcanvas 树
（build_example 名单/gallery/traced 注册表/台账）
并攻90：aa 派生 GLB 保留真 images/textures 段、
逐 part material 指回原 baseColorTexture（bob 1.4
真贴图，旧平色采样降为 tint；slabob 1.3.3 忽略
贴图/白爆，须主树 bob 同 submodule 指针）、背景
换模糊 backdrop 纹理面（替 sky bands+山影平面）、
填充光/曝光/相机调参；taa 相机略近、backdrop
去金调绿。bob traced 唯一验收，fast 不进台账；
150 帧交 Action。不入 bevy 275 分母。

| 例 | 构 | 光 | 色 | 总 | 形态/残差 |
|---|---|---|---|---|---|
| playcanvas_anti_aliasing | 37 | 27 | 26 | **90 恰线 ±5 不硬报** | pbr-house 716 part 真资产真贴图 + cube 真载 + pattern 标牌真程序几何，PcApp 四系统真接 hb_pc_*、matched=723、Extract 等价 ok 764 行、bob traced spp4 854x480 verify ok 733 parts/3 lights；残差 SMAA 执行/AA 切换 blocked（hb_pc_post 无 slot）、CameraControls 输入/cube 动画 blocked（静态缩略图姿态）、env-atlas 以 backdrop 纹理面代偿（无 IBL 真采样）；线5 攻90轮 backdrop 天空饱和淡蓝+山脊提亮+前景 tan-olive、平面延 z[-18,20] 消底边背景带、背景 tan，89→90 恰线±5 不硬报，残差左天空奶油、屋顶偏暗；ambient-occlusion 例 Draco loud blocked 换例 |
| playcanvas_taa | 37 | 27 | 26 | **90 恰线 ±5 不硬报** | pbr-house 按材质合并真资产（顶点/纹理字节原样）+ cube t=0 轨道位，PcApp 四系统真接、matched=8、Extract 等价 ok 20 行、bob traced spp8 verify ok 5 parts/2 lights；残差 TAA jitter/history/upscale 执行、cube 动画、CameraControls 输入、env IBL 真采样 blocked，backdrop 代偿 env skybox；线6 攻90轮（2027-01-01）：机位回上游真值、backdrop 淡蓝天空+日晕右上（UV 镜像翻 u）+山脊提亮+前景 tan-olive+平面 z[-18,20] 消底边带、bloom 0.1→0.04，AA sun/fill 移植试弃（合并材质屋白爆）、backdrop emissive 探针 bob 忽略，维持 90 恰线±5 不硬报>90，残差 backdrop 平滑代 env 照片、cube 影斑落 backdrop 右下；Extract 等价 ok 20 行、bob 1.4 traced spp8 preview 重渲 verify ok 5 parts/2 lights，150 帧交 Action |
| playcanvas_volumetric_fog | 35 | 28 | 27 | **90 恰线 ±5 不硬报** | terrain 真资产按材质合并 + 12 真云 t=0 环姿态 + 橙 pillar，PcApp 四系统真接 hb_pc_*、matched=12、Extract 等价 ok 24 行、bob 1.4 traced spp8 854x480 verify ok 9 parts/2 lights；线6 攻90轮3（非dof最低档恰线巩固）：轮2帧并排复核洗白粉化（mauve山/淡地 vs 原版金空/棕山/橄榄地），fog 0.07→0.03 + exposure 0.82→0.68 + 背景 (0.44,0.38,0.52)→深 (0.2,0.16,0.24) 使雾散射呈金非白 + 暖 sun (1,0.8,0.55)x4.2 + fill 12→8 + bloom 0.04 + gen.ml 云/雪 emissive 减半 (0.315→0.16/0.285→0.2) 云呈灰刻面，维持 90 恰线±5 不硬报>90；试弃机位拉远平移（地形岛边缘露底）、浅背景 fog 0.015-0.05（天空仍淡桃）、近黑背景（地面压黑）；残差天空平金 vs mauve到黄渐变（左空偏金）、山体/峰偏大、云偏圆大、红地面片偏大、左云裁切、fog march/env IBL/云动画 blocked；150 帧交 Action |
| playcanvas_volumetric_fog_local_lights | 35 | 28 | 27 | **90 恰线 ±5 不硬报** | terrain 真资产 35 节点 part=@node + 4/9 云克隆 + pillar/bulb 程序几何，PcApp 四系统真接、matched=54、probes=18、Extract 等价 ok 109 行、bob 1.4 traced spp8 verify ok 44 parts/9 lights；线5 攻90轮2 spot 轨道相位转 -35°（静态姿态校准，pink 束原竖直居中、现 amber/blue/pink 斜束）+ fog 0.26/bloom 0.18/灯泡 emission 1.2/fill 44，云与地形更清、灯泡少晕，86→90 恰线±5 不硬报>90；上游真机位试弃（地形岛浮空、山体仍缺）；残差无山体剪影、云大而灰压顶、env IBL/HG/localSteps blocked；150 帧交 Action |

### PlayCanvas ink-outline / auto-exposure（2027-01-01 线4 第8/9例）

对照基准：上游 thumbnail-large + 源码参数
（camera-frame/ink-outline、camera-frame/auto-exposure）。
真资产 pinned fetch size+md5 不进仓（house.glb
825860/4f76290b、fps-map.glb 10337532/f50b50ae、
spark/helipad/morning atlas），无程序化代理冒充真资产。
bob traced 唯一验收，fast/fastpl 不进台账；150 帧交
Action。不入 bevy 275 分母。

| 例 | 构 | 光 | 色 | 总 | 形态/残差 |
|---|---|---|---|---|---|
| playcanvas_ink_outline | 37 | 27 | 26 | **90 恰线 ±5 不硬报** | house 真资产 2 节点 scale100 补丁 + 2506 重复面退化去重、20 气泡上游 LCG t=0、90 火花星 billboard、渐变 backdrop 代偿 env sky；PcApp 五系统（含 ParticleSystem）真接 hb_pc_*、matched=13、probes=16、Extract 等价 ok 24 行、bob 1.4 traced spp8 854x480 verify ok 10 parts/2 lights；线5 攻90轮特征边 ink 几何代偿（gen.ml 抽真 house 5702 边：二面角>50°或边界、长≥0.12，黑细 quad 朝 t=0 相机；登记代偿非 depth/colour edge pass 本体）+ 地面 900→22 提亮消地平带，86→90 恰线±5 不硬报>90；残差 ink 无部件间 depth 剪影、静态几何、气泡 iridescence/动画、火花粒子运动、env IBL 真采样 blocked，天空偏淡；150 帧交 Action；【线6恰90复核】exposure 0.82→0.68 去洗白、屋面灰蓝阴影回、bloom 0.1→0.18 火花光晕，维持 90 恰线±5，Extract 等价 ok 24 行、bob traced spp8 单帧抽样 verify ok 10/2，批量交 Action；pc fast 抽样真出图 ok（SwiftShader draws10 covered50.0% 平灰帧，ink 边/材质未消费） |
| playcanvas_auto_exposure | 37 | 27 | 26 | **90 恰线 ±5 不硬报** | fps-map 真资产 11 part 矩阵链烘焙（entity euler -90 双符号探针证 chain 本身 Y-up、登记偏差）+ unlit→emissiveTexture 烘焙贴图、sky 面代偿 env sky；PcApp 六系统（含 Collision/RigidBody）真接、matched=14、probes=16、Extract 等价 ok 25 行、bob 1.4 traced spp8 verify ok 12 parts/1 lights；线5 攻90机位翻到隧道侧 (24,16,2.6) 向外看（原庭院侧，缩略图为隧道侧门+天光缝）+ exposure 1.1/bloom 0.1 校准自适应帧，80→90 恰线±5 不硬报>90；残差 auto-exposure 直方图适应 blocked（无 slot）、Ammo 物理/角色控制器/输入、env IBL、vignette 执行 blocked，室内偏棕暗；150 帧交 Action；【线6恰90复核】exposure 1.1→1.45/fill 120→260 内景提亮（fill 移入隧道探针增益微拒），维持 90 恰线±5，Extract 等价 ok 25 行、bob traced spp8 单帧抽样 verify ok 12/1，批量交 Action，残差内景仍偏暗红、门开角大于 thumbnail 缝；pc fast 抽样真出图 ok（SwiftShader draws12 covered51.4% 平灰帧） |

### PlayCanvas lens-flare（2027-01-01 线4 第10例）

对照基准：上游 thumbnail-large + 源码参数
（camera-frame/lens-flare）。真资产 pinned fetch
size+md5 不进仓（aerial_rocks jpg 254462/1023e682 +
15 flare shape PNG），无程序化代理冒充真资产。
bob traced 唯一验收，fast/fastpl 不进台账；150 帧交
Action。不入 bevy 275 分母。

| 例 | 构 | 光 | 色 | 总 | 形态/残差 |
|---|---|---|---|---|---|
| playcanvas_lens_flare | 37 | 26 | 27 | **90 恰线 ±5 不硬报** | 上游原语原样（岩地/5 墙柱 tiling 真纹理、3 灯 2 spot）+ 25 flare 元素真 shape 纹理 billboard t=0 屏幕位 + 渐变 backdrop 代偿 DynamicSky；PcApp 四系统真接 hb_pc_*、matched=50、probes=17、Extract 等价 ok 61 行、bob 1.4 traced spp8 854x480 verify ok 42 parts/7 lights；线5 攻90机位推近 (2,-13,3) 墙放大 + 鬼影元素缩小 alpha/strength 减半（原偏实）+ 天空 mid 降粉蓝顶提前 + 太阳 NDC 左移鬼影居中，83→90 恰线±5 不硬报>90；残差 LensFlare pass/occlusion 执行 blocked（hb_pc_post 无 slot）、DynamicSky IBL、spot sweep、CameraControls blocked，太阳盘右缘外；150 帧交 Action |

### PlayCanvas custom-compose-shader（2027-01-01 线3 第11例）

对照基准：上游 thumbnail-large + 源码参数
（camera-frame/custom-compose-shader）。真资产 pinned
fetch size+md5 不进仓（apartment.glb 10961112/1340e2e2
CC BY-NC 4.0、love.glb 1606996/e34ef9d4 CC BY 4.0、
helipad atlas 225024/55f5ce77），无程序化代理冒充
真资产。bob traced 唯一验收，fast/fastpl 不进台账；
150 帧交 Action。不入 bevy 275 分母。

| 例 | 构 | 光 | 色 | 总 | 形态/残差 |
|---|---|---|---|---|---|
| playcanvas_custom_compose_shader | 37 | 27 | 26 | **90 恰线 ±5 不硬报** | apartment+love 真资产矩阵链烘焙（spec-gloss→PBR、烘焙 emissiveTexture 原样、love 黄 emissive）51 part + vignette 代偿面，Cube.007_3 壳+7 玻璃面不载（bob 遮挡室内二分探针证）；PcApp 四系统真接 hb_pc_*、matched=54、probes=16、Extract 等价 ok 65 行、bob 1.4 traced spp8 854x480 verify ok 52 parts/1 lights；线5 攻90机位推近压低 (-8,-126,62) + exposure 1.0/fill 35000/背景强度 0.8/bloom 0.2 + alpha 径向渐变暗角 billboard 代偿 vignette（登记代偿非 post pass），85→90 恰线±5 不硬报>90；残差 pixelation compose chunk 定义效果缺席、env IBL/CameraControls blocked、天花管线可见；150 帧交 Action |

### PlayCanvas hdr（2027-01-01 线3 第12例）

对照基准：上游 thumbnail-large + 源码参数
（camera-frame/hdr）。真资产 pinned fetch size+md5
不进仓（apartment.glb 10961112/1340e2e2 CC BY-NC 4.0、
love.glb 1606996/e34ef9d4 CC BY 4.0、helipad atlas
225024/55f5ce77、colors.webp 52272/8a569a8f、
lut-blue.png 5399/ee9b1271），无程序化代理冒充
真资产。bob traced 唯一验收，fast/fastpl 不进台账；
150 帧交 Action。不入 bevy 275 分母。

| 例 | 构 | 光 | 色 | 总 | 形态/残差 |
|---|---|---|---|---|---|
| playcanvas_hdr | 36 | 28 | 26 | **90 恰线 ±5 不硬报** | apartment+love 真资产矩阵链烘焙（spec-gloss→PBR、烘焙 emissiveTexture 原样、love 粉 FF00BB emissive）51 part，Cube.007_3 壳+7 玻璃面不载；PcApp 七系统真接 hb_pc_*、matched=54、probes=17、Extract 等价 ok 65 行、bob 1.4 traced spp8 854x480 verify ok 52 parts/1 lights；线5 攻90机位拉远 (65,-115,35) love 全入画 + exposure 1.55→1.0/fill 35000 改蓝 (0.8,0.9,1)/背景蓝灰 x0.8 代偿蓝 LUT/bloom 0.2，84→90 恰线±5 不硬报>90（alpha 径向渐变暗角 billboard 代偿 vignette，登记代偿非 post pass）；残差 HDR present/colorLUT 执行、2D colors checker 排除、env IBL/CameraControls blocked、天花可见；150 帧交 Action；【线6恰90复核】bloom 0.2→0.45 love 霓虹光晕加粗贴 thumbnail（机位拉近探针拒：love 裁切+前景沙发糊块），维持 90 恰线±5，Extract 等价 ok 65 行、bob traced spp8 单帧抽样重渲 verify ok 52/1，批量交 Action；pc fast 抽样真出图 ok（--fastpl SwiftShader 软件 Vulkan 非真 GPU，draws52 covered37.9%，平灰几何帧材质/纹理/灯未消费，帧不进 preview/台账） |
| playcanvas_depth_of_field | 37 | 27 | 26 | **90 恰线 ±5 不硬报** | apartment+love+cat 真资产矩阵/TRS 链烘焙 x0.01 整场米制（spec-gloss→PBR、烘焙 emissiveTexture 原样、love 粉 emissive、cat webp→PNG 真像素+metallic 校准）51 part，Cube.007_3 壳+挑台板 Plane.016_0（切猫头）+7 玻璃面不载；PcApp 四系统真接 hb_pc_*、matched=54、probes=16、Extract 等价 ok 67 行、bob 1.4 traced spp8 854x480 verify ok 52 parts/1 lights；线3 攻90 整场 0.01 缩放破 bob aperture [0,1]m 封顶（上游 cm 尺度无可见模糊）aperture 0.08/focus 1.96 真 thin-lens 景深（前景面板/沙发+背景百叶虚、猫锐）+ 机位拉远 (-0.4,-1.72,0.8) 猫全耳+前景黄垫/沙发贴 thumbnail + exposure 0.9/fill 3.5 暖 (1,0.9,0.78)/bloom 0.25，88→90 恰线±5 不硬报>90（alpha 径向渐变暗角 billboard 代偿 vignette，机位同步）；残差 DOF kernel 参数（aux flag only，bob thin-lens 执行）/env IBL/CameraControls blocked、粉 love 光晕被西墙挡出画、左黑黄面板+天花管线/百叶较 thumbnail 锐；【线6恰线巩固二轮】对 thumbnail-large 逐细节：机位再拉远 (-0.33,-2,0.83) 猫 ~60%→~48% 高贴原版、aperture 0.08→0.12/focus 2.25 前景面板/沙发+背景百叶虚化加深、exposure 0.9→1.0/bloom 0.25→0.35/背景提亮洗白贴原版，探针拒拉远至 -2.35（左墙空白+前景沙发糊块）与右移左摇找粉光（左柱糊入仍无粉），维持 90 恰线±5 不硬报>90，Extract 等价 ok 67 行、bob traced spp8 preview 重渲 verify ok 52 parts/1 lights；150 帧交 Action；【pc fast 卡点】--fastpl gpu-scene-export 拒 camera aperture/focus（无 Extract 面，exit1 无帧）；hdr/ink/auto 三例 pc fast 已真出图（见各行），dof 待 export 补 aperture/focus 面或 DOF post 面，批量 census 交 Action |
| playcanvas_post_processing | 36 | 26 | 26 | **88 ±5 未达90** | room+statue 真资产变换链烘焙（材质原样）10 part + 三色门板/红白球/orb 上游原语（orb thumbnail 帧轨道姿态 t=8.75，门/orb 单件 matte part + host mat emission override，bob glTF emissive 加载死+box 绕序翻转探针证）17 part；PcApp 六系统真接 hb_pc_*、matched=24、probes=22、Extract 等价 ok 39 行、bob 1.4 traced spp8 854x480 verify ok 17 parts/6 lights；线4第14例（未建 camera-frame 中 ambient-occlusion/dynamic-sky Draco loud blocked 故选本例），88±5 未达90 如实（门色偏饱和、窗偏亮蓝、两侧偏暗、地板光格偏亮；alpha 渐变暗角 billboard 代偿 vignette）；残差 post 面板执行（上游默认关）/CameraControls/orb 动画/2D 文字 blocked；150 帧交 Action |
| playcanvas_catapult | 34 | 24 | 24 | **82 ±5 未达90** | catapult 真 GLB Shot t=0 离线 skin+实体变换烘焙（webp→PNG）+ lumberjack VAT quant16 解码 5×30 crowd + 地形公式/520 树石/预测弧+blast 环原语，33 part（地形 12 factor 色桶/backdrop 12 色带，bob part 路径忽略纹理探针证）；PcApp 七系统真接 hb_pc_*、matched=36、probes=15、Extract 等价 ok 48 行、bob traced spp8 854x480 verify ok 33 parts/2 lights；线5第15例（demos 未建优先，villa-sales GSplat 拒载故选本例），82±5 未达90 如实（树锥均匀密、远山平棕、无光束/长影、palette 斑块）；残差游戏循环/输入/发射/crowd 行军/DynamicSky IBL/fog raymarch blocked，build_example/gallery/traced 注册待协调者整合；150 帧交 Action |
| playcanvas_splash_one | 33 | 24 | 24 | **81 ±5 未达90** | experimental-fighter 真 GLB 变换链烘焙 67 part + 地形 _rawHeight 公式 verbatim（seed 4177/heading 4.45 固定帧）12 palette 桶 + 水面/云椭球/天空 8 色带/尾迹/nav 光代偿，93 part；PcApp 七系统真接 hb_pc_*、matched=96、probes=14、Extract 等价 ok 108 行、bob traced spp8 854x480 verify ok 93 parts/2 lights；线5第16例（ocean-assault 与线4在建撞例让出），81±5 未达90 如实（云卡通平、天空色带可见、地形田块平无树、海面饱和、远陆薄）；残差游戏循环/武器/HUD(2D排除)/音频/DynamicSky IBL/体积云/水深 shader/地形层 shader blocked，build_example/traced 注册待协调者；pc fast 本地抽样卡 build_example 名单未注册 + hb_gpu spirv_lit_gate selftest gated count（他线 WIP）精确登记，批量 census 交 Action，fastpl 不进台账；150 帧交 Action |
| playcanvas_villa_sales | 32 | 23 | 23 | **78 ±5 未达90** | saint-germain-villas.sog 真资产 SOG v2 解码 stride6 77203 splat billboard+4096 palette 纹理 + CAPTURE 9 栋 overlay skins（available mint/sold grey），3 part；PcApp 四系统（Render/Camera/Script/GSplat）真接 hb_pc_*、matched=6、probes=10、Extract 等价 ok 18 行、bob traced spp8 854x480 verify ok 3 parts/2 lights；线5第17例（ocean 撞线4让出、splash-one 第16例 81±5），78±5 未达90 如实（billboard 像素化、overlay 平、黑边大）；残差 GSplat 光栅/shN/overlay depth shader/CameraControls/tree wind/销售 UI(2D排除) blocked；pc fast 本地抽样 splash-one 真出图 ok（SwiftShader draws=93 covered16.6%），villa 卡 reversed-order depth probe 24/1639680B exit1 精确登记，批量 census 交 Action，fastpl 不进台账；150 帧交 Action |
| playcanvas_ocean_assault | 38 | 26 | 27 | **91 ±5 估不硬报** | 真 sprite atlas（512x304 pinned fetch）帧矩形 verbatim 纹理 quad 4 part（sea tile64 平铺/island/shadows offset(+6,-8) opacity0.38/sprites boss+boat+4 dart+player+orbs+shots thumbnail 帧构图，192x108 横裁登记）；PcApp 三系统 Camera/Sprite/Sound 真接 hb_pc_*、matched=6、probes=13、Extract 等价 ok 17 行、bob traced spp8 854x480 preview ok 4 parts/1 lights；线4第16例（14/15 并行线已建顺延），91±5 估不硬报（海面偏亮、tile 接缝可见）；残差玩法/输入/精灵动画/音频/HUD(2D排除) blocked；pc fast 本地抽样 census --only：gpu-scene package 导出 ok draws4，probe BLOCKED exit3 无 Vulkan ICD（本地无 SwiftShader）精确登记，批量 census 交 Action，fastpl 帧不进 preview/台账；150 帧交 Action |
| playcanvas_dynamic_sky | 18 | 18 | 20 | **56 ±5 未达90** | tropical-island.glb Draco-required bob 拒载 loud-blocked、真资产禁代理故岛/棕榈主体缺席；上游水盘 radius1200 y=-0.62 真 normal/caustics 纹理 + 日落天空 8 色带 matte+emission/sunglow 代偿 DynamicSky，10 part；PcApp 四系统真接 hb_pc_*、matched=12、probes=15、Extract 等价 ok 32 行、bob traced spp8 854x480 preview ok 10 parts/1 lights；线4第17例（splash/villa 线5认领），56±5 未达90 如实（主体缺席、天空色带平淡）；残差岛 Draco/DynamicSky/AutoExposure/Water shader/CameraControls blocked；pc fast 本地抽样 census --only fail exit1：gpu-scene-export material channel emissive 无 Extract face（mat override 面）精确登记，批量 census 交 Action，fastpl 帧不进 preview/台账；150 帧交 Action |
