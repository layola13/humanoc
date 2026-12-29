# Bevy examples 验收清单

用户定（2026-12-29）：原版 Bevy examples 全抄，一律 5 秒
视频，底层 bob。examples 作为验收面逐个打通。

验收形态（每例）：humanoc 工程（ECS/App 组装 + 接口 crate）
→ pipe_writer 发射 bob 原语 → OCaml 驱动真跑
`bob eval --fast --render <例>.gif --frames 150 --fps 30`
854×480 → verify ok → 视频落 `build/examples/<例>.gif`。
静态例也出 5 秒视频（相机缓推/环绕或光照动画由例的
System 驱动，不交静帧冒充）。

盘点：bevy examples 共 477 个 .rs（refs/bevy/examples）。

## 队列（按类，3D 优先）

| 类 | 数量 | 状态 |
|---|---|---|
| cornell_box（本仓里程碑，非 bevy 例） | 1 | 🔨 bob 直跑已验，humanoc 管线接线中 |
| 3d | 70 | 📋 首批：3d_scene/3d_shapes/lighting/pbr/spotlight/rect_light |
| animation | 13 | 📋 |
| camera | 13 | 📋 |
| gizmos | 9 | 📋 |
| gltf | 9 | 📋 |
| scene | 2 | 📋 |
| shader | 19 | 📋 |
| shader_advanced | 13 | 📋 |
| transforms | 5 | 📋 |
| picking | 7 | 📋 |
| movement | 2 | 📋 |
| showcase | 8 | 📋 |
| large_scenes | 11 | 📋 资产外置登记 |
| stress_tests | 21 | 📋 |
| testbed | 6 | 📋 |
| ecs | 35 | 📋 无画面例以场景可视化出视频 |
| app | 18 | 📋 同上 |
| asset | 19 | 📋 |
| audio | 8 | 📋 bob 无音频，画面+计划登记 |
| input | 13 | 📋 脚本化输入回放出视频 |
| math | 5 | 📋 |
| state | 4 | 📋 |
| time | 3 | 📋 |
| diagnostics | 3 | 📋 |
| dev_tools | 5 | 📋 |
| inspector | 3 | 📋 |
| remote | 4 | 📋 |
| async_tasks | 3 | 📋 |
| tools | 5 | 📋 |
| usage | 5 | 📋 |
| helpers | 6 | 📋 辅助非独立例 |
| hello_world | 1 | 📋 |

## 排除（登记不抄）

| 类 | 数量 | 理由 |
|---|---|---|
| 2d | 28 | 2D |
| ui | 72 | UI |
| window | 14 | 平台窗口 |
| mobile | 2 | 平台 |
| reflection | 12 | 禁反射 |
| no_std | 1 | 平台 |
| wasm | 0 | 平台 |

逐例打通后在本表对应类下登记：例名、工程路径、视频
路径/大小、verify 结果、bob 无对应面的 blocked 项。
