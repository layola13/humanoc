# Bevy crates 覆盖清单

用户定（2026-12-29）：全部抄 Bevy 所有模块，除了 UI、2D
之类，其他 3D 一律照抄，接口与 Bevy 一致，底层用 bob 替换。
指定补抄：animation、audio、camera、camera_controller、
gizmos、gizmos_render、light、material、scene、render。

状态：✅ 已落码 / 🔨 在途线 / 📋 排队 / 🚫 排除（注明理由）。
bevy 共 67 crates（refs/bevy/crates 盘点）。

## 3D / 引擎核心（照抄）

| bevy crate | hb 映射 | 状态 |
|---|---|---|
| bevy_ecs | hb_ecs（线1） | ✅ |
| bevy_app | hb_app（线2） | ✅ |
| bevy_state | hb_app state（线2） | ✅ |
| bevy_time | hb_app clock（线2） | ✅ |
| bevy_asset | hb_asset（线3） | ✅ |
| bevy_world_serialization | hb_asset scene（线3） | ✅ |
| bevy_math | hb_math（线4） | ✅ |
| bevy_transform | hb_math transform（线4） | ✅ |
| bevy_curve | hb_anim curve（线4） | ✅ |
| bevy_animation | hb_anim（线4） | ✅ |
| bevy_render | hb_render（线9） | ✅ |
| bevy_camera | hb_camera（线10） | ✅ |
| bevy_camera_controller | hb_camera controller（线10） | ✅ |
| bevy_light | hb_light（线10） | ✅ |
| bevy_mesh | hb_mesh（线11） | 🔨 |
| bevy_material | hb_material（线11） | 🔨 |
| bevy_pbr | hb_pbr（线11） | 🔨 |
| bevy_core_pipeline | hb_core_pipeline（线12） | 🔨 |
| bevy_post_process | hb_post_process（线12） | 🔨 |
| bevy_anti_alias | hb_post_process（线12） | 🔨 |
| bevy_scene | hb_scene（线13） | 🔨 |
| bevy_gltf | hb_gltf（线13） | 🔨 |
| bevy_image | hb_image（线13） | 🔨 |
| bevy_color | hb_color（线13） | 🔨 |
| bevy_shader | hb_shader（线13） | 🔨 |
| bevy_gizmos | hb_gizmos（线14） | 🔨 |
| bevy_gizmos_render | hb_gizmos（线14） | 🔨 |
| bevy_picking | hb_picking（线14） | 🔨 |
| bevy_shape | hb_shape（线14） | 🔨 |
| bevy_solari | hb_shape/线14 登记 | 🔨 |
| bevy_extract | hb_render extract（线9） | ✅ |
| bevy_audio | hb_audio（线15） | ✅ 接口，执行 blocked（bob 无音频） |
| bevy_input | hb_input（线15） | ✅ 事件面，采集归驱动 |
| bevy_tasks | hb_tasks（线5） | ✅ TaskPool/Task/Scope/三全局池，单线程确定性执行器；并行/async/panic 传播 blocked 登记 docs/tracks/line5-tasks.md |
| bevy_diagnostic | hb_diagnostic | ✅ store/path/EMA/FrameCount，log/sysinfo 插件登记残余 |
| bevy_log | hb_log | ✅ level/EnvFilter 形，tracing layer 登记残余 |
| bevy_settings | hb_settings | 📋 |
| bevy_annotations | hb_annotations | 📋 |
| bevy_bsn | hb_bsn | 📋 |
| bevy_fuzzy | hb_fuzzy | 📋 |
| bevy_remote | hb_remote（MCP 面对接） | 📋 |
| bevy_dev_tools | hb_dev_tools | 📋 |
| bevy_inspector | hb_plugins_bob editor（线8） | ✅ 部分 |
| bevy_internal | hb_cli 组装 | ✅ |
| bevy_platform | 内部面，std 替代登记 | 📋 |
| bevy_utils | 内部面，各 crate util | 📋 |
| bevy_ptr | 内部面，Rattle 语言替代登记 | 📋 |

## 排除（UI / 2D / 平台 / proc-macro / 反射）

| bevy crate | 理由 |
|---|---|
| bevy_ui / ui_render / ui_widgets / feathers | UI |
| bevy_text | UI 文本 |
| bevy_a11y / input_focus | UI 无障碍/焦点 |
| bevy_sprite / sprite_render | 2D |
| bevy_window / winit / android | 平台窗口（驱动层 OCaml） |
| bevy_clipboard / gilrs | 平台外设 |
| bevy_derive / macro_utils / encase_derive / dylib | proc-macro（Rattle 无，清单宏替代） |
| bevy_reflect / reflect2 | 禁反射铁律（清单宏注册替代） |

## 人体域（非 bevy，本仓自有）

hb_domain/hb_tools（mpfb2 CC0 数据）、hb_plugins_eye/hair/
clothing/material（humanoit 算法）、hb_plugins_bob（bob 挂载）。
