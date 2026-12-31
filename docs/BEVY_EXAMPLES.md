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
| playcanvas_welcome / playcanvas_car（非 bevy 自有，2026-12-31 用户确认追加，2D UI 排除只做 3D） | 2 | ✅ main.rt ECS + Extract 等价 ok + bob traced spp4 单帧 preview 入仓（welcome 90 恰线 ±5，car 89→91 攻坚达线，见 docs/SIMILARITY.md 非 bevy 节、docs/PLAYCANVAS_EVAL.md 与 fast 重做台账 docs/PLAYCANVAS_FAST_REDO.md）；150 帧交 Action |
| 3d | 70 | ✅ 70/70 全部打通（2026-12-30 剩余 13 例两批清完，逐例登记见各 examples/<例>/<例>.humanoc 头注释与 git log） |
| animation | 13 | ✅ 12/12 非UI打通（animated_ui UI排除） |
| camera | 13 | ✅ 10/10 非2D打通（2d_* 3例排除） |
| gizmos | 9 | ✅ 7/9 非2D打通（2d_gizmos/text_gizmos_2d排除） |
| gltf | 9 | ✅ 8/8 非2D打通（extension_mesh_2d排除；custom_vertex_attribute上游2D作3D等价登记） |
| scene | 2 | ✅ 2/2 打通 |
| shader | 19 | ✅ 14/14 非2D打通（5例2D/sprite排除） |
| shader_advanced | 13 | ✅ 13/13 打通 |
| transforms | 5 | ✅ 5/5 打通 |
| picking | 7 | ✅ 6/6 非2D打通（sprite_picking排除） |
| movement | 2 | ✅ 2/2 打通 |
| showcase | 8 | ✅ 8/8 打通（UI部排除登记） |
| large_scenes | 11 | 📋 资产外置登记 |
| stress_tests | 21 | 📋 |
| testbed | 6 | 📋 |
| ecs | 35 | ✅ 35/35 场景可视化打通 |
| app | 18 | ✅ 18/18 打通 |
| asset | 19 | ✅ 18/18 非2D打通（alter_sprite排除） |
| audio | 8 | ✅ 8/8 画面可视化打通（bob无音频面，blocked登记不冒充出声） |
| input | 13 | ✅ 13/13 脚本回放打通 |
| math | 5 | ✅ 4/4 非2D打通（bounding_2d排除登记） |
| state | 4 | ✅ 4/4 打通 |
| time | 3 | ✅ 3/3 打通 |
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
| window | 14 | ✅ 14/14 非UI可视部打通（平台窗口面逐例排除登记） |
| mobile | 2 | 平台 |
| reflection | 12 | 禁反射 |
| no_std | 1 | 平台 |
| wasm | 0 | 平台 |

逐例打通后在本表对应类下登记：例名、工程路径、视频
路径/大小、verify 结果、bob 无对应面的 blocked 项。

## 已打通登记

| 例 | 工程 | 视频（854×480，150 帧 30fps） | verify | blocked |
|---|---|---|---|---|
| 3d/3d_scene | examples/3d_scene/（.humanoc rig=none + gen.ml 生成 OBJ） | build/examples/3d_scene/3d_scene.gif，3051201 B | ✅ ok（2 parts, 1 lights） | 无；点光功率为 bob 瓦特标定，阴影为 bob 路径追踪软影 |
| 3d/3d_shapes | examples/3d_shapes/（.humanoc rig=none + gen.ml 生成 OBJ，9 形 + 7 挤出 + 地面） | build/examples/3d_shapes/3d_shapes.gif，5496951 B | ✅ ok（17 parts, 1 lights） | uv_debug_texture 材质以分部件 matte 色近似；空格线框切换 + UI 文本不抄 |
| 3d/pbr | examples/pbr/（.humanoc rig=none + gen.ml 生成 56 球 OBJ，11×5 metallic×roughness 网格 + unlit 球） | build/examples/pbr/pbr.gif，10827501 B | ✅ ok（56 parts, 3 lights） | 数值 metallic/roughness 无 project 形态，以 preset 阶梯（ceramic/plastic/rubber/clay→chrome/gold/brass/brushed_steel/steel）+ 颜色分级表达；unlit→neon；pisa 环境贴图 ktx2 blocked，以双 area 面板近似环境光；正交相机→透视 fov26；UI 轴标签不抄 |
| 3d/rect_light | examples/rect_light/（.humanoc rig=none + gen.ml 生成 floor/sphere OBJ，红 2×1 + 蓝 1.5×4 area 光） | build/examples/rect_light/rect_light.gif，5079951 B | ✅ ok（2 parts, 2 lights） | 地面 metallic=1/roughness=0.6→brushed_steel preset；RectLight intensity 100000/800000 保 1:8 比标定为 area 60/480 W，range 无形态 blocked；方向键调粗糙度/G gizmo/FreeCamera/UI 文本为交互面不抄 |
| 3d/lighting | examples/lighting/（.humanoc rig=none + OBJ：地面/双 indigo 墙/粉立方/绿球/logo 板/红绿蓝标记球） | build/examples/lighting/lighting.gif，4182951 B | ✅ ok（9 parts, 4 lights） | 绿 SpotLight→向下 area 近似，锥角 blocked；橙红 ambient 200 + 物理曝光 + UI/按键无形态 blocked；logo alpha-mask 纹理 blocked（素板）；emissive→matte；方向光动画/箭头移动为静态工程不抄 |
| 3d/spotlight | examples/spotlight/（.humanoc rig=none + OBJ：100×100 地面/40 蓝立方/16×2 标记球，逐件 part） | build/examples/spotlight/spotlight.gif，2400201 B | ✅ ok（73 parts, 17 lights） | **spot 工程形未落**：16 SpotLight→16 向下 area 近似，inner/outer 锥角 + sway 动画 blocked，不冒充 spot；ambient 20→微弱 sun 近似；立方散布为同范围确定性 LCG，ChaCha8 精确序列未复现；emissive/Hdr/UI/WASD 不抄 |

## 2026-12-30 批次登记（3d 剩余 13 例清完）

批次一（493899b）：3d_viewport_to_world、camera_sub_view、
light_probe_blending、mixed_lighting、pcss、
rotate_environment_map、scrolling_fog。
批次二（08c8df3）：meshlet、pccm、solari、solari_reflections、
spherical_area_lights、volumetric_fog。
每例 gen.ml（GLB）+ .humanoc，bob 真渲染 854×480 150 帧
30fps verify ok；算法面（meshlet/solari/PCCM/PCSS/探针混合等）
bob 无对应面的逐例头注释登记 blocked，语义近似不冒充。
人体域例子同轮：human（Rattle 求解器 hb_cli solve-human）、
human_rig（骨骼/姿势/clip）、eye、hair、clothing，均 verify ok。

## 2026-12-30 批次登记（剩余类 8 线清完）

ecs 35/35（54a1072）、app/state/time 25/25（e16d2e6）、
asset 18/18 非2D（2689c90）、audio 8/8 + gizmos 7/9 非2D
（f60fb17）、input/window 27/27（3c798c4）、transforms 5/5
+ mat aniso/transmission/ior 接线（63ae14c）。每例 gen.ml
（GLB）+ .humanoc，bob 真渲染 854×480 150 帧 30fps
verify ok；无画面例以 3D 场景可视化、input 脚本回放、
audio 无声可视化，bob 无对应面逐例头注释 + docs/tracks/
line-*.md 台账登记 blocked，不冒充。人体域同轮：眼位
landmark+眼窝拟合（d6635ef）、teeth/brow/lash face_parts
A/B（98b6e03），均 verify ok 480p 5s。（口径注 2026-12-30：
face_parts 独立拼装路线已废弃、仅历史实验，见 AGENTS.md
「人模口径」；人头改整身单皮 morph + 纹理塑五官 + 眼球 /
牙 / 头发三槽位，human_full 待按此重组、登记残余。）
