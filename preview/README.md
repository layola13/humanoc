# preview/ — 示例预览画廊（bob 真渲染）

这里是 humanoc 全部示例的静态预览。当前计数（2026-12-30 线6
`human_full` 补图后核对）：examples 共 291 目录（290 例有 `main.rt`，
1 例 `gltf_gltf_extension_mesh_2d` 为 EXCLUDED 登记、无图）；
`png/<example>.png` 画廊图 290 张，有 `main.rt` 的例已全覆盖
（`human_full` 以 `MPFB_DATA` 指向 mpfb2 CC0 数据跑 gen.ml +
Extract 等价校验后本地 bob 1.4 真渲染单帧补齐，见下表）；
平铺 `preview/<example>.png` 图原 13 张，2026-12-31 线6
清理后余 4 张（去留登记见下「画廊重建」段）：
`human_full_a.png` / `human_full_b.png` 为线7 morph-fit 的
human_full A/B 对照图，非画廊例图、不计入画廊计数；
`human_expression.png` / `human_skin.png` 为 png/ 横图化
前的 854×480 横图，png/ 同名图已横图化，暂留作历史
对照（docs/tracks 引用）。预览图由 bob 真渲染生成，
不是截图拼贴，也不是外部模型渲染。
本轮补图来源：Action render-examples run 1–10 均被新 push
取消、无 artifact 可下载回仓，故 67 张缺图为本地 bob 1.4
真渲染单帧（已提交 `.humanoc` 工程，
`ocaml tools/humanoc.ml render --project examples/<ex>/<ex>.humanoc
--fast --size 854x480 --frames 1 --render <ex>.png`，
verify ok 后入 `png/`）；本地单帧不冒充 Action 150 帧
视频 verify，视频验收仍交 Action。画廊数据由
`ocaml tools/preview/gen_gallery.ml` 从 examples 目录与
png/ 实际文件重建（examples_list/gallery/index 同步）；
重建幂等（树未变不写文件、无时间戳 churn），并校验
孤儿 png 与 traced 注册表/头注漂移，异常大声失败。
2026-12-30 线8 重建校验：290 png / 1 missing
（`gltf_gltf_extension_mesh_2d`，EXCLUDED 登记）/ 291 例，
8 traced 注册，缺口清零口径为「有 main.rt 的 290 例全有图」。
同轮修复画廊不一致：`human_expression` 此前只有平铺
`preview/human_expression.png`、缺 `png/` 图且不在
examples_list/gallery 内，现将同一 bob 真渲染图
（854×480，下表登记 verify ok）补入
`preview/png/human_expression.png` 并重建画廊，
examples_list/gallery/index 三处同步至 291 例。

画廊重建（2026-12-31 线8，现行计数）：examples 293 目录
（条目 299 含 6 个根文件）、`png/` 292 张、缺图 1 例
`gltf_gltf_extension_mesh_2d`（EXCLUDED 登记、无图）、
孤儿 png 0；examples_list/gallery/index 由 291 例/290 图
重建至 293 例/292 图，补登记 playcanvas_car /
playcanvas_welcome 两例（图已在 png/、此前未入画廊），
human 系 7 例（human/human_anim/human_expression/
human_full/human_rig/human_skin/human_white）均已登记
且有图。重建二次运行幂等（md5 不变）。skybox traced
注册漂移已由协调者修复（skybox.humanoc/gen.ml 头注
--fast 改 --no-fast --spp 2 对齐注册表），仓内直跑
`ocaml tools/preview/gen_gallery.ml` 复验通过：
292 png、1 missing / 293 examples、19 traced。
残余缺口登记：human 系 7 张 + clothing 共 8 张竖图
已于 2026-12-31 线4/线5 全横图化 854×480 并补细节
（相机拉近整身入画、ClearColor 深底、材质/补光），
png/ 竖图清零；
平铺 preview/*.png 清理（2026-12-31 线6，逐张核
md5/尺寸/提交日期/全仓引用）：删 9 张过期重复
asset_web_asset、blend_graph、pan_camera_controller、
pan_orbit_camera_cad、parenting、picking_simple_picking、
reflection_probes、render_to_texture、
rotate_environment_map——png/ 同名图均为更新的
854×480 重渲（2026-12-30 午后至 12-31 相似度重做），
本表与 gallery/index 引用早已指 png/、无平铺引用残留；
保留 4 张：human_full_a/b 无 png/ 同名图、为线7
morph-fit 唯一 A/B 对照（docs/tracks/line7-morph-fit.md
引用，非画廊例图）；human_expression/human_skin 的
png/ 同名图当时为 640×800 竖图且主体裁切，平铺图
当时是唯一构图完整的 854×480 横图；png/ 已横图化
（双头/双臂完整入画），平铺暂留作历史对照。
gallery 模板两处失效链接已由线7 修复（2026-12-31）：
caption 的 `?model=<name>.glb`（preview/ 无 glb、
gallery.html 不处理该参数）改指 `../examples/<name>/`，
fail 例的 `../examples_logs/<name>.export.log`（目录
不存在）改指 `logs/<name>.export.log` 且仅当日志真
存在时才出链接（gen_gallery.ml 发 `log` 标志、唯一
缺图例无日志故不出链接）；模板源头
tools/preview/gallery_template.html + gen_gallery.ml
死链模式守卫（`?model=`/`examples_logs/` 出现即大声
失败），gen_index.sh 同步改 logs/ 与相对 cd；重建后
293 例/292 图/1 missing 不变，gallery/index/README
全部链接逐一验存在。

未评 60 例横图重渲与首批重做（2026-12-30 线8）：
asset 18 + input 13 + window 14 + audio 8 + state 4 +
time 3 共 60 例全部本地 bob 单帧 854×480 横图重渲入
png/（input/window/state/time 34 例由 640×800 竖图转
横图）；首批 15 例重做（audio 8 + asset 7：ClearColor
srgb(43,44,47) 深底 strength 1.3、point 1002 W / sun 5
校准光、相机回上游/拉近）后重渲，Extract 等价 ok。
口径与逐例分见 docs/SIMILARITY.md「未评口径定版」节
（A 上游可视场景 / B 状态示意图 / C 音频无声可视化，
blocked 面不冒充）。本地单帧不冒充 Action 150 帧 verify。

P0 系统性重渲（2026-12-30）：3d 类 60 例本地 bob 单帧
统一 854×480 横图 + 校准深底重渲入 png/（committed
.humanoc + gen.ml + hb_cli build-pipe + bob eval
--size 854x480 --frames 1，--fast，traced 注册例
--spp 2；docs/SIMILARITY.md P0 复评均分 57.5→68.8）。
3d 类现 71/71 为 854×480（volumetric_fog 末例竖图
已于 2026-12-30 线2 横图重做消除）。本地单帧不冒充 Action 150 帧 verify。
竖图清零（2026-12-30 线6）：仓内末 6 张 640×800 竖图
cornell / eye / face_parts / fur / hair（非 bevy 自有）
+ math_bounding_2d（2D 排除登记、不入相似度分母）
逐张同 Extract 工程、场景/相机/灯光未改，本地 bob
--fast 单帧 854×480 横图重渲入 png/，Extract 等价
ok ×6、verify ok ×6；eye 双眼、face_parts 双脸、
hair 双胸像、bounding 3×2 网格由竖图裁切转完整入画。
png/ 现 290 张全 854×480、竖图 0；本地单帧不冒充
Action 150 帧 verify，口径见 docs/SIMILARITY.md。
线7 相似度重做批3（2026-12-30）：morph_targets/pan_orbit_camera_custom_input_plugin/pan_orbit_camera_minimal/projection_zoom/shader_array_texture/shader_gpu_component_array_buffer 88→90，本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok x6；150 帧视频仍交 Action。
线7 相似度重做批2（2026-12-30）：free_camera_controller/pan_orbit_camera_cad/shader_shader_prepass 87→90、animation_masks/custom_skinned_mesh/easing_functions 88→90，本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok x6；150 帧视频仍交 Action。
线8 相似度重做批1（2026-12-30）：audio_spatial_audio_3d 84→90、audio_decodable/audio_play_sound_effect 86→90、gizmos_axes/gizmos_light_gizmos/gizmos_text_gizmos_font 89→90，本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok x6；150 帧视频仍交 Action，逐例分见 docs/SIMILARITY.md。
线7 81/82重做9例（2026-12-31）：shadow_biases/texture/showcase_stepping/picking_mesh_picking/shader_gpu_component_array_buffer/picking_dragdrop_picking/picking_draggable_slider/movement_physics_in_fixed_timestep/window_scale_factor_override 本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok x9；150 帧视频交 Action，逐例分见 docs/SIMILARITY.md。
线8 相似度重做批2（2026-12-30）：math_custom_primitives/math_render_primitives/scene_bsn/movement_smooth_follow 88→90（scene 标签改描边字 OK/CANCEL），本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok x4；150 帧视频仍交 Action，逐例分见 docs/SIMILARITY.md。
线8 相似度重做批3（2026-12-30）：math_cubic_splines/movement_physics_in_fixed_timestep 89→90（相机拉近/后撤长焦），本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok x2；150 帧视频仍交 Action，逐例分见 docs/SIMILARITY.md。
线4 残余攻坚C（2026-12-30）：3d 未达标字母序第9-12例 light_probe_blending 72→90、light_textures 64→90、mixed_lighting 74→90、pbr 82→90，本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok x4；150 帧视频仍交 Action，逐例分见 docs/SIMILARITY.md。
线7 相似度重做批1（2026-12-30）：animation_events 80→90、pan_camera_controller 84→90、color_animation/first_person_view_model/pan_orbit_camera_ortho 86→90、animated_transform 87→90，本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok x6；150 帧视频仍交 Action，逐例分见 docs/SIMILARITY.md。
transforms 白片硬伤修复（2026-12-30 线3）：3d_rotation/scale/transform/translation sun 5→2.5（10000/998=10，-2 档，白立方/黄球面差恢复）、align area fill 250→80（船体顶面去白片，point 1002W 不变），本地 bob 854×480 单帧重渲入 png/ verify ok x5、Extract 等价 ok x5，SIMILARITY 维持 90±5 x5；150 帧视频仍交 Action。
animated_mesh 真狐狸重做（2026-12-30）：程序化代理狐删除，真 Fox.glb（钉版 size/MD5 校验、CC0+CC-BY credit）preset=gltf 加载，本地 bob 854×480 单帧重渲入 png/animated_mesh.png verify ok、Extract 等价 ok；skin/run clip 未导入（bind pose）登记 blocked，150 帧视频仍交 Action，分数见 docs/SIMILARITY.md。
校准改动待更新（2026-12-30 线8）：下列例的灯光/bloom
参数已改，旧预览图不代表新画面，待 Action 重渲
artifact 回仓后替换：pan_orbit_camera_cad、
animation_events（bloom）。（rect_light、3d_scene、
depth_of_field、scrolling_fog 已由
上 P0 本地单帧重渲更新。）bloom_3d/fog/lightmaps
参数未变，图仍有效。spotlight 已于 2026-12-30 线1 重做
重渲（854×480 横图，本地 bob 1.4 --fast 单帧，verify ok、
Extract 等价 ok；150 帧视频仍交 Action）：相机 fov
75→45（原版默认 π/4，旧图主体偏小根因）、背景 ClearColor
srgb(43,44,47)×2.5 平深灰兼 ambient、16×20.04 W（物理
40.08 W -1 档，YMAX 203 光池不过曝保留层次）、拟合锥
angle 88.65/blend 0.24、标记 emissive+alpha 0.5 去池内
灰影斑、cube 微蓝 emission 0.07；SIMILARITY 74→91±5。volumetric_fog 已于
2026-12-30 线2 横图重做本地 bob traced 854×480
spp16 重渲（末例竖图消除；sun55/fog0.08/albedo0.6/
spot150角95/point5/bloom0.6/bg0.035/bounces2/
exposure0.2 相位补偿重平衡，4 横肋切缝 5 条分离
光柱+spot 羽流+红晕+暗厅，docs/FOG_CALIBRATION.md
横图节；SIMILARITY 70→90±5）；同日光入口遮挡修复
后 traced spp16 重渲（薄板条回屋面平面+薄肋/薄
屋面，入口亮缝网格可见、5 柱连通缝口，shaft/off
2.24，SIMILARITY 维持 90±5）；
150 帧视频 verify 仍交 Action。lighting 已于 2026-12-30
重做重渲（854×480 横图，本地 bob --fast 单帧，verify ok；
150 帧视频仍交 Action）：相机 fov 85→45（原版默认 π/4，
旧图构图/橙背景带根因）、曝光 2.73→0.73（-2 档 tonemap
补偿，功率仍 998 校准）、logo 真 alpha 纹理、标记
emissive、roughness 按原版；SIMILARITY 复评 58→90±5。
vertex_colors / mesh_ray_cast 已于 2026-12-30 重做重渲
（854×480 横图，本地 bob --fast 单帧，verify ok，Extract
等价 ok；150 帧视频仍交 Action）：vertex_colors 10 阶
表面层顶点色 + point 1002W + ground=false + 校准梯度
world，SIMILARITY 56→91±5；mesh_ray_cast 黑底 64 反弹
细线激光网（snapshot t=2.10）+ 白线框原点球 + emissive
梯度 + alpha 墙，SIMILARITY 54→90±5。
P1 近线例（SIMILARITY ≥70 十例）2026-12-30 逐例重做
重渲（854×480 横图，本地 bob --fast 单帧，verify ok，
Extract 等价 ok；150 帧视频仍交 Action）：
atmosphere 48 带平滑天空 + sun halo + bloom + 现校准
重打光，SIMILARITY 87→90±5；blend_modes 真 alpha 0.9 +
point 1002W 校准 + exposure 0.7，SIMILARITY 80→90±5；
contact_shadows 真 FlightHelmet glTF 六节点 + point
401W 校准，SIMILARITY 78→90±5；gltf 类前 4 例真资产
落地（线3 A：load/edit 真 FlightHelmet、blend_graph
真 Fox、skinned_mesh 真 SimpleSkin，preset=gltf 逐节点
load，本地 bob 单帧 verify ok），SIMILARITY 40/38/42/45
→92/91/90/91±5；gltf 类后 4 例真资产落地（线4 B：
load_gltf_extras 真 Cube、query_gltf_primitives 真四
primitive、update_gltf_scene 真 FlightHelmet×2（上游
已换非 Cubes）、custom_gltf_vertex_attribute 真 quad +
shader 烘焙格，preset=gltf load，本地 bob 单帧 verify
ok、Extract 等价 ok），SIMILARITY 40/42/55/58
→90/90/91/90±5；atmospheric_fog 真
Mountains.gltf 双节点 + sun 10 校准，SIMILARITY 76→90±5；
clustered_decal_maps 贴花分散+金属覆盖+point 校准，
SIMILARITY 76→90±5；clustered_decals 银立方+贴花
alpha+平暗灰背景，SIMILARITY 76→90±5；skybox
heightfield 双山脊全景，SIMILARITY 76→90±5；
rotate_environment_map pisa 立面+clearcoat，
SIMILARITY 74→88±5（未过线）；3d_viewport_to_world
sun 校准+光标环 emissive，SIMILARITY 72→90±5；
camera_sub_view PiP 子视图面板，
SIMILARITY 70→83±5（未过线）。

线6 A 最低分例重做（2026-12-30，854×480 横图，本地 bob
单帧，Extract 等价 ok；150 帧视频仍交 Action）：
scrolling_fog 注册 traced（--spp 2，预览 spp8）+ fog
0.03 + sun 10 校准，SIMILARITY 46→90±5；split_screen
四象限 PiP 面板（绿平面菱形+狐复制），52→87±5；
线2 攻坚四玩家相机真投影+狐剪影分层明暗，87→90±5
（平面剪影残差登记）；two_passes 叠加微缩
复制，52→90±5；shadow_caster_receiver ground=false +
机位/球 emissive，54→90±5；lines 质心机位+平暗底+
bloom，56→90±5；auto_exposure 转向亮槽+墙 emissive，
58→90±5；parenting 拉近+1002W+area fill，58→90±5；
specular_tint pisa 立面 stand-in，60→90±5。

ecs/app 无图例定口径+首批重做（2026-12-30 线7/8，
854×480 横图，本地 bob 单帧，Extract 等价 ok ×53；
150 帧视频仍交 Action）：bevy.org/examples 的
Application/ECS 两节无例条目、无预览图，按
docs/SIMILARITY.md ecs/app 节编码口径（N1 控制台/
N2 2D·UI 排除/S 真场景源码）全量横图重渲初评
53 例 72–86 分；首批最低 8 例重做（app_empty
72→90、ecs_entity_disabling 77→90、app_no_
renderer 77→90、app_plugin_group 77→90、
ecs_error_handling 78→90、ecs_generic_system
78→90、ecs_immutable_components 78→90、
ecs_removal_detection 78→90，拉近机位+地板收缩+
app 背景强度 2.8），其余 45 例队列登记台账。

window 类重做（2026-12-30 线6，854×480 横图，
本地 bob 单帧 verify ok ×14、Extract 等价 ok ×14；
150 帧视频交 Action）：window 14 例 66–82→90
（ClearColor 强度 2.5+机位拉近+stroke 标签条
命名机制破无标签封顶；transparent 棋盘格
透明示意、clear_color 紫 clear 满幅强化；
窗口面/UI 排除与 blocked 逐例登记
docs/SIMILARITY.md）。

asset 类重做（2026-12-30 线6，854×480 横图，
本地 bob 单帧 verify ok ×16、Extract 等价
ok ×16；150 帧视频交 Action）：asset 未达标
16 例 68–86→90，asset 18/18 ≥90（B 类近黑底
改 ClearColor 强度 2.5+机位拉近+sun 3+stroke
标签命名机制；generated torus 立起成环、
compressed mip 栈缩小、hot ghost 压暗、
repeated exposure 提亮；程序纹理/形状代理
与 blocked 逐例登记 docs/SIMILARITY.md）。

## 启动预览

在仓库根目录执行：

```sh
instabox-port serve preview --port 9101
```

然后在浏览器打开：

- <http://localhost:9101/> — 入口页 `index.html`（three.js 画廊，见下）
- <http://localhost:9101/gallery.html> — 图片画廊：290 张预览图按类别分组，
  可按名字过滤；不依赖 WebGL，是最稳的看图入口
- <http://localhost:9101/viewer.html> — 独立 GLB 查看器（拖放本地 `.glb`）

说明：

- 端口固定用 **9101**；被占用时换一个端口并同步改访问地址，例如
  `instabox-port serve preview --port 9102` 对应 <http://localhost:9102/>。
- 服务进程保持前台运行，`Ctrl-C` 停止。
- 必须走 HTTP 服务打开，不要用 `file://` 直接打开页面：画廊脚本要按相对
  路径加载 `png/` 图片与本地生成的 GLB，`file://` 下会被浏览器拦截。
- 等价备选（任选其一，效果相同，都是把 `preview/` 当静态目录托管）：
  - 在 `preview/` 目录内：`instabox-port serve . --port 9101`
  - Node：`npx --yes serve preview --listen 9101`
  - BusyBox：`busybox httpd -f -p 9101 -h preview`
  - 注意：自有树禁止 Python，不要用 Python 的 `http.server` 之类起服务。

## 内容

- `png/<example>.png` — 290 张 bob 预览图（291 例中 290 例，1 例无图见下）。
- `gallery.html` — 纯图片画廊（290 图 / 1 例无图），按类别分组、可过滤，
  无 WebGL 也能看。
- `index.html` + `gallery.js` — three.js 交互画廊：加载导出的场景 GLB，
  支持 orbit、动画播放、工程自带相机；无 WebGL 时回退到静态 PNG。
  注意 GLB 不进仓（见下），本地没生成 GLB 时此页列表显示 pending，
  看图请用 `gallery.html`。
- `viewer.html` + `viewer.js` — 独立拖放 GLB 查看器。
- `examples_list.txt` — 291 例清单（画廊生成的数据源）。
- `logs/` — 每例的抽取（export）与渲染（png）日志。

未出图 1 例（如实标注、不假造图）：
`gltf_gltf_extension_mesh_2d` 为 2D EXCLUDED 登记（无 main.rt）。
`human_full` 已补图：`MPFB_DATA` 指向 mpfb2 CC0 数据后 gen.ml
成功（此前 cannot open part body_a.glb 是缺数据供给），Extract
等价校验 ok（89 语义行），本地 bob 1.4 单帧真渲染 verify ok
（26 parts, 2 lights），入 `png/human_full.png`；150 帧视频
verify 仍交 Action（Action 无 MPFB 数据供给时该例登记待数据）。
`human`/`human_rig`/`human_white`/`human_skin`/`showcase_mines`
已于此前本地 bob 真渲染出图。

## 来源与 GLB 不进仓

- 预览图来源：bob 真渲染（默认 `build/bob eval --fast`，工程自身
  相机/分辨率，动画取第 0 帧），日志在 `logs/<example>.png.log` 可核；
  例外是下节登记的 8 例 traced 例，`--fast` 画不出其主体，必须走
  路径追踪（`--spp` / `--no-fast`），不得用 drawn 帧冒充。
- 场景 GLB 导出物**不进仓**（约 69 MB，生成产物不提交）；需要 three.js
  交互画廊时在本地用 `tools/preview/` 脚本重新生成到 `preview/*.glb`，
  生成后刷新 `index.html` 即可，GLB 本身不要提交。

## 新规：每例完成必须同步预览图

**每个示例完成（新增或改动到可验收）时，必须生成同款 bob 预览图放入
`preview/png/<example>.png`，并更新画廊后一起提交**，不许只交代码不交图：

```sh
tools/preview/render_png.sh <example>   # bob 渲染 -> preview/png/<example>.png
                                        # traced 例自动走路径追踪（见下节）
ocaml tools/preview/gen_gallery.ml      # 从 examples/ + preview/png 重建画廊
# （tools/preview/gen_gallery.sh 为同义包装；新示例由 gen_gallery.ml
#   从 examples/ 目录自动收录，不再手改 examples_list.txt；
#   本地生成了 GLB 时再跑 tools/preview/gen_index.sh 重建 index.html）
```

- 同款口径：bob `--fast`、工程自身相机与分辨率、动画第 0 帧，与现有
  290 张一致；不要用外部渲染、截图或占位图冒充。traced 例同款指
  相机/分辨率/帧号同款、渲染模式按注册口径走路径追踪（下节），
  不是强行 `--fast`。
- 出不了图的（缺外部数据、抽取不确定等）要在本文件「未出图」一节如实
  登记原因，画廊里标 failed，不要留空冒充完成。
- 改动已有示例导致画面变化时，同样重渲该例预览图并更新画廊。

## traced 例登记（须 `--no-fast` / `--spp`，非 `--fast`）

下列 11 例的注册渲染是 bob 路径追踪：`--fast`（drawn）画不出其
主体，drawn 预览图等于没图。注册口径的源头是各例
`examples/<example>/<example>.humanoc` 头注（与 `main.rt` 同步）；
`tools/preview/traced_examples.txt` 是其镜像注册表，
`tools/preview/render_png.sh` 据此自动选模式（`--list-traced`
可查清单；对登记例显式 `--fast` 会被脚本拒绝，不静默降级）。
新例若在 `.humanoc` 头注注册 `--spp`/`--no-fast`，必须同节登记
进注册表与本表；反之不得只登记注册表而头注未注册。

| 例 | `--fast` 缺什么 | 注册口径 | 现 `png/` 图状态（据 `logs/<example>.png.log`） |
|---|---|---|---|
| [depth_of_field](../examples/depth_of_field/) | 无镜头模糊，bob 警告、verify fail-close | `--spp 2` | drawn（`--fast`）旧帧，**待 traced 重渲** |
| [motion_blur](../examples/motion_blur/) | 无运动模糊，bob 警告、verify fail-close | `--spp 2` | drawn（`--fast`）旧帧，**待 traced 重渲** |
| [ssao](../examples/ssao/) | 无遮蔽（真 AO 是路径追踪的） | `--spp 2` | drawn（`--fast`）旧帧，**待 traced 重渲** |
| [ssr](../examples/ssr/) | 无反射（真反射是路径追踪的） | `--spp 2` | drawn（`--fast`）旧帧，**待 traced 重渲** |
| [volumetric_fog](../examples/volumetric_fog/) | 无雾光束（束区 = 背景） | `--no-fast`（无 `--spp`，bob 默认 spp） | traced 854×480 spp16 横图已本地重渲（2026-12-30 线2 横图重做，5 柱+spot 羽流+红晕，SIMILARITY 70→90±5）；150 帧视频 verify 交 Action |
| [spherical_area_lights](../examples/spherical_area_lights/) | 只有针尖高光，无镜面盘（半径递增看不见） | `--spp 2` | traced 854×480 spp16 图已本地重渲（2026-12-30，镜面盘递增+长春花蓝球）；150 帧视频 verify 交 Action |
| [fog](../examples/fog/) | 只有雾消光、无 inscatter（台阶近黑、无雾霾） | `--spp 2` | traced 854×480 spp16 图已本地重渲（2026-12-30 fog 类重做，角机位+glass orb）；150 帧视频 verify 交 Action |
| [fog_volumes](../examples/fog_volumes/) | 黑色轮廓光实心兔（无 SSS、无雾 inscatter） | `--spp 2` | traced 854×480 spp16 图已本地重渲（2026-12-30 fog 类重做，SSS 雾兔+黑背景）；150 帧视频 verify 交 Action |
| [scrolling_fog](../examples/scrolling_fog/) | 只有雾消光、无 inscatter（近黑无雾霾） | 预览 `--spp 2`；视频 `--fast` + 超时 2700 秒（线6治理，docs/RENDER_CI.md） | traced 854×480 spp2 图已本地重渲（2026-12-31 线8 重做后协调收尾补图），场景/预览口径未改不重渲；150 帧视频 verify 交 Action |
| [pan_orbit_camera_cad](../examples/pan_orbit_camera_cad/) | `--fast` denoise 叶片白方块 | `--spp 8` | traced spp8 预览（线7 批3）；2026-12-31 协调收尾正式注册四处同步，150 帧视频 verify 交 Action |
| [pan_orbit_camera_custom_input_plugin](../examples/pan_orbit_camera_custom_input_plugin/) | `--fast` denoise 叶片白方块 | `--spp 8` | traced spp8 预览（线7 批3）；2026-12-31 协调收尾正式注册四处同步，150 帧视频 verify 交 Action |
| [pan_orbit_camera_minimal](../examples/pan_orbit_camera_minimal/) | `--fast` 金属发动机近黑（env stand-in 需 traced 反弹） | `--spp 8` | traced spp8 预览（线3 2026-12-31）；150 帧视频 verify 交 Action |
| [reflection_probes](../examples/reflection_probes/) | `--fast` 铬球 pale、无真立方反射 | `--spp 4` | traced spp4 预览（线3 2026-12-31）；150 帧视频 verify 交 Action |
| [rotate_environment_map](../examples/rotate_environment_map/) | `--fast` 金球无真 pisa 面板反射 | `--spp 2` | traced spp2 预览（线6 2026-12-31，真 pisa ktx2 解码贴面）；150 帧视频 verify 交 Action |
| [sheen_subsurface](../examples/sheen_subsurface/) | `--fast` 蜡球/对照球近同、无 SSS 辉光 | `--spp 2` | traced spp2 预览（批E 2026-12-31，蜡球散射辉光 vs 对照可读）；150 帧视频 verify 交 Action |
| [solari_reflections](../examples/solari_reflections/) | `--fast` 镜面 panel 灰哑、无真反射 | `--spp 4` | traced spp4 预览（批E 2026-12-31，panel 反射灯/球/红立方）；150 帧视频 verify 交 Action |

重渲命令（预览静帧，画廊同款相机/分辨率/第 0 帧；`--force`
不可省，否则已有 png 会被 skip，drawn 旧帧换不掉）：

```sh
# 前置：Extract 工程在 build/examples_rattle/<example>/（缺则先抽取）
ocaml examples_rattle/build_example.ml <example>
# 预览静帧 -> preview/png/<example>.png（模式由注册表自动选）
tools/preview/render_png.sh --force depth_of_field
tools/preview/render_png.sh --force motion_blur
tools/preview/render_png.sh --force ssao
tools/preview/render_png.sh --force ssr
tools/preview/render_png.sh --force --spp 16 volumetric_fog
#   volumetric_fog 注册口径无 --spp（bob 默认）；--spp 16 是与现图
#   同款的质量档，省略则按注册口径默认 spp。先 --dry-run 可只看
#   模式与 bob argv 不渲染。
ocaml tools/preview/gen_gallery.ml   # 重渲后重建画廊并更新本表状态
```

150 帧视频 verify 同理沿用注册口径（`render` 子命令默认即非
`--fast`，切勿加 `--fast`；`example` 子命令默认 `--fast`，必须
显式 `--no-fast`/`--spp`）：

```sh
ocaml tools/humanoc.ml example depth_of_field --spp 2 --size 854x480 --frames 150 --fps 30
ocaml tools/humanoc.ml example motion_blur    --spp 2 --size 854x480 --frames 150 --fps 30
ocaml tools/humanoc.ml example ssao           --spp 2 --size 854x480 --frames 150 --fps 30
ocaml tools/humanoc.ml example ssr            --spp 2 --size 854x480 --frames 150 --fps 30
ocaml tools/humanoc.ml example volumetric_fog --no-fast --size 854x480 --frames 150 --fps 30
# 等价直渲（.humanoc 头注原命令）：ocaml tools/humanoc.ml render
#   --project examples/<example>/<example>.humanoc
#   --out build/examples/<example> --spp 2 --size 854x480
#   --frames 150 --fps 30 --render <example>.gif
#   （volumetric_fog 去掉 --spp 2）
```

Action 口径（2026-12-30 线8 核对）：render-examples workflow
循环内 `case` 已落地本注册表 5 例 traced 口径（f287d9a，
视频 `--no-fast --spp 2`、预览 `--spp 2`，表见
`docs/RENDER_CI.md` 逐例渲染口径注册表），与
`tools/preview/traced_examples.txt` 及各 `.humanoc` 头注三方
一致（`gen_gallery.ml` 重建时校验注册表与头注集合相等，
漂移大声失败；孤儿 png 同样大声失败）。按 AGENTS.md
「效果渲染走 GitHub Action」，上表 4 例 drawn 旧帧待 Action
run verify ok 后从 artifact 下载 854×480 spp2 traced 静帧回仓
替换并注 run 来源；volumetric_fog 本地 spp16 横图静帧已按
线2 横图重做更新，Action 854×480 静帧/视频仍待 run
回仓替换。本地 traced 重渲命令只作冒烟、不算
验收证据，不得冒充 Action verify 已过。新例注册 traced
口径须同节同步四处：`.humanoc` 头注、本注册表、本表、
workflow `case`（+ `docs/RENDER_CI.md` 表），缺一即漂移。

## 本地登记（main.rt 完成例）

|---|---|---|
| [parenting](../examples/parenting/) | ![parenting](png/parenting.png) | verify ok (2 parts, 1 lights) |
| [pan_camera_controller](../examples/pan_camera_controller/) | ![pan_camera_controller](png/pan_camera_controller.png) | verify ok (7 parts, 1 lights) |
| [pan_orbit_camera_cad](../examples/pan_orbit_camera_cad/) | ![pan_orbit_camera_cad](png/pan_orbit_camera_cad.png) | verify ok (10 parts, 2 lights) |
| [picking_simple_picking](../examples/picking_simple_picking/) | ![picking_simple_picking](png/picking_simple_picking.png) | verify ok (7 parts, 1 lights) |
| [rotate_environment_map](../examples/rotate_environment_map/) | ![rotate_environment_map](png/rotate_environment_map.png) | verify ok (11 parts, 2 lights) |
| [reflection_probes](../examples/reflection_probes/) | ![reflection_probes](png/reflection_probes.png) | verify ok (5 parts, 2 lights) |
| [render_to_texture](../examples/render_to_texture/) | ![render_to_texture](png/render_to_texture.png) | verify ok (13 parts, 1 lights) |
| [asset_web_asset](../examples/asset_web_asset/) | ![asset_web_asset](png/asset_web_asset.png) | verify ok (4 parts, 2 lights) |
| [blend_graph](../examples/blend_graph/) | ![blend_graph](png/blend_graph.png) | verify ok (18 parts, 2 lights) |
| [3d_viewport_to_world](../examples/3d_viewport_to_world/) | ![3d_viewport_to_world](png/3d_viewport_to_world.png) | 本地 bob 单帧真渲染 verify ok；150 帧视频 verify 交 Action |
| [part_transforms](../examples/part_transforms/) | ![part_transforms](png/part_transforms.png) | 本地 bob 单帧真渲染 verify ok；150 帧视频 verify 交 Action |
| [human_white](../examples/human_white/) | ![human_white](png/human_white.png) | 整身白模单皮，854x480 横图（640x800 竖图已消除）本地 bob 1.4 单帧真渲染 verify ok（7 parts, 3 lights）；补细节：冷色轮廓光、地面/台座圆盘/身高标尺（0.5/1.0/1.5m 刻度）、白模 clearcoat 0.25/roughness 0.45；缺：眼球/牙/发三槽位与皮肤纹理（白模本义不装）；Extract 等价 19 语义行；Action 无 MPFB 数据，150 帧交 Action |
| [human_anim](../examples/human_anim/) | ![human_anim](png/human_anim.png) | 单皮 morph+骨骼 wave/walk 双 clip，本地 bob 真渲染 854x480 verify ok（2 parts, 2 lights, body watertight；Extract 等价 48 语义行，150 帧本地冒烟 verify ok）；显式权重 sidecar 导出、bob 导入 blocked（docs/tracks/line7-human-anim.md）；150 帧 Action verify 待 run |
| [human_skin](../examples/human_skin/) | ![human_skin](png/human_skin.png) | A/B 单皮+面部 morph+皮肤纹理，854x480 横图（640x800 竖图已消除，双体整身入画）本地 bob 1.4 真渲染 verify ok（9 parts, 3 lights, 双体 watertight）；补细节：冷色轮廓光、双台座圆盘、共享身高标尺、皮肤 clearcoat 0.3/roughness 0.5；缺：眼球/牙/发三槽位（本例口径外）、服装；Extract 等价 25 语义行；Action 无 MPFB 数据，150 帧交 Action |
| [human_expression](../examples/human_expression/) | ![human_expression](png/human_expression.png) | A smile / B anger 表情预设（眉/眼睑/唇联动 morph 在皮上）+眼球/牙/发三槽位地标贴合，本地 bob 真渲染 854x480 verify ok（27 parts, 2 lights, 全 watertight）；Action 150 帧 verify 待 run |
| [human_full](../examples/human_full/) | ![human_full](png/human_full.png) | 单皮+眼球/牙/头发槽位，854x480 横图（640x800 竖图已消除）本地 bob 1.4 单帧真渲染 verify ok（27 parts, 3 lights）；补细节：冷色轮廓光、台座圆盘、皮肤/服装/头发 clearcoat+roughness 材质；缺：鞋（赤脚）、布料模拟、strand roots 重解、眼动/眨眼、显式权重（头注 BLOCKED）；Extract 等价 94 语义行；Action 无 MPFB 数据，150 帧交 Action |
| [human_rig](../examples/human_rig/) | ![human_rig](png/human_rig.png) | 骨骼椭球段+wave clip，854x480 横图（640x800 竖图已消除）本地 bob 1.4 单帧真渲染 verify ok（28 parts, 3 lights）；补细节：冷色轮廓光、台座圆盘、12 白色关节球（肩/肘/腕/髋/膝/踝绑骨）、段 clearcoat 0.45/roughness 0.35；缺：手指/脚趾/面骨、显式权重、真皮网格（椭球段本义）；Extract 等价 80 语义行；150 帧交 Action |

shader_advanced 13 + math 4（扩评 75 例之二类）2026-12-30
线6 横图重渲复评：17 例本地 bob --fast 单帧 854×480
重渲入 png/（Extract 等价 ok ×17；150 帧视频仍交
Action），平 ClearColor 背景/灯光校准/主体重做见
各 .humanoc 头注与 docs/SIMILARITY.md 逐例行。复评
10 例 ≥90（compute_mesh/custom_phase_item/custom_
render_phase/fullscreen_material/mesh_shader_intro/
texture_binding_array/random_sampling 90，custom_
shader_instancing/custom_vertex_attribute/specialized_
mesh_pipeline 91），7 例未过线如实登记（custom_post_
processing/deferred_raymarch/cubic_splines 89，
manual_material/render_depth_to_texture/custom_
primitives/render_primitives 88）；compute/post/
fullscreen/mesh shader 等机制面 blocked 登记于各例
头注，未冒充。

app/state/time 线4 重做第一批（2026-12-30）：app 9 例
（custom_loop/drag_and_drop/empty_defaults/externally_
driven_headless_renderer/headless/headless_renderer/
log_layers/log_layers_ecs/logs）+ state_states，本地 bob
--fast 单帧 854x480 重渲入 png/（Extract 等价 ok ×10；
150 帧视频仍交 Action）。无预览图口径（ecs/app 节）：
背景强度 app 0.5→2.8、state 1.3→1.7，机位拉近，stroke
标签破无标签构图封顶，复评 10/10 达 90±5，残差登记
docs/SIMILARITY.md 逐例行。

app/state/time 线4 重做第二批（2026-12-30）：app 6 例
（plugin/render_recovery/return_after_run/settings/
thread_pool_resources/without_winit）+ state 3 例
（computed_states/custom_transitions/sub_states）+
time 3 例（time/timers/virtual_time），本地 bob --fast
单帧 854x480 重渲入 png/（Extract 等价 ok ×12；150 帧
视频仍交 Action）。同第一批口径（背景提亮+拉近+
stroke 标签，浅色块用深字），computed 四块重叠拆列；
复评 12/12 达 90±5。至此 app 18/18、state 4/4、
time 3/3 全达标（app 首批 3 例 empty/no_renderer/
plugin_group 为线7/8 先行达标），残差登记
docs/SIMILARITY.md 逐例行。

showcase+picking 线4 重做（2026-12-30）：showcase 8 例
（alien_cake_addict/breakout/contributors/desk_toy/
game_menu/loading_screen/mines/stepping）+ picking
未达标 3 例（debug/dragdrop/draggable_slider），本地
bob --fast 单帧 854x480 重渲入 png/（Extract 等价
ok ×11；150 帧视频仍交 Action）。口径：竖图横图化、
原版背景（ClearColor/0.9 灰/DARK_GREEN/黑）、matte
平色+正面匀光、灯光 /998 校准（alien point 2004W、
loading sun 10）、机位填满、stroke 标签（BEVY 菜单/
SCORE/MINES/STEPPING/F3 DEBUG/DRAG DROP/CAPTURE ON
等）；复评 showcase 8/8、picking 6/6 达 90±5，残差
登记 docs/SIMILARITY.md 逐例行。

input 线5 B 重做（2026-12-30）：input 13 例全量，本地
bob --fast 单帧 854x480 重渲入 png/（Extract 等价
ok ×13；150 帧视频仍交 Action）。口径：无 bevy.org
图按编码忠实度+语义标签，背景强度 1.3→1.7
（ClearColor 深底）、机位拉近、clip 摆幅缩至 10%
使帧0 部件与静态标签对位、stroke 标签逐件命名
（深字上亮块/白霓虹其余）+caption；复评 13/13
达 90±5，残差登记 docs/SIMILARITY.md 逐例行。

3d 残余线5 D 重做（2026-12-30）：pccm/pcss/rect_light/
reflection_probes（3d 未达标字母序 13-16），本地 bob
--fast 单帧 854x480 重渲入 png/（Extract 等价 ok ×4；
150 帧视频仍交 Action）。pccm 按 outer_cube 资产真相
改黑白棋盘房、pcss 蓝天水面+双层棕榈叶、rect_light
抬地板光池、reflection_probes pisa 蓝底+反射板；复评
89/88/90/87±5，未达 90 三例残差登记
docs/SIMILARITY.md 逐例行，不冒充达标。

线3 残余攻坚B（2026-12-30）：3d 未达标字母序 5-8
decal 87→90、deferred_rendering 87→90、
depth_of_field 88→90、irradiance_volumes 72→90
（真 FlightHelmet×2 / 真 DepthOfFieldExample.glb 16 节点 /
贴花重基+area ambient / 天空蓝底+象限 bounce），本地 bob
854×480 单帧重渲入 png/（dof traced spp8，注册 spp2），
Extract 等价 ok ×4；150 帧视频仍交 Action，逐例分与
blocked 残差见 docs/SIMILARITY.md。

线2 残余攻坚A（2026-12-30）：3d 字母序前4 anti_aliasing 88→90、billboard 87→90、blur 87→90、color_grading 88→90（真 FlightHelmet/真贴图卡+spot/屏幕空间模糊区矩形），本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok x4；150 帧视频仍交 Action，逐例分见 docs/SIMILARITY.md。
线6 残余攻坚E（2026-12-30）：3d 未达标字母序 17-19
render_to_texture 82→90、sheen_subsurface 87→90、
solari 86→90，本地 bob 854×480 重渲入 png/（Extract
等价 ok ×3；150 帧 verify 本地跑，Action 仍为交付面）。
口径：rtt 原版机位+三面旋转快照+浮雕 inset，sheen
撤单三角 backdrop+地板接地，solari 黑 clear+机器人
前场+bloom；残差登记 docs/SIMILARITY.md 逐例行。

线7 shader残余（2026-12-30）：shader_shader_material_screenspace_texture / shader_advanced_manual_material / shader_advanced_render_depth_to_texture 三例 88→90，本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok ×3。口径：screenspace 按 fragment 公式烘焙 ORM 中心裁切、manual 真 icon.png 钉版抓取 uv 贴面、depth 真 reverse-Z 深度公式烘焙+lime 相机锥；GPU shader/depth camera/manual material 机制 blocked 登记 docs/SIMILARITY.md 逐例行。

硬伤线1 shader 纯黑（2026-12-30）：shader 27 例逐例量亮度（YAVG/blackdetect），唯一纯黑 shader_gpu_readback（上游 ClearColor BLACK 无几何）与纯色帧 shader_fallback_image（上游空 fragment、ClearColor 帧）根因为上游画面本身、非灯光/材质故障；保留黑/ClearColor 背景，加底部 stroke caption+语义条/方（控制台 log / no-panic 测试 stand-in，非上游窗口内容登记），本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok x2，相似度 92→90±5（docs/SIMILARITY.md）；150 帧视频仍交 Action。shader 其余 25 例非纯黑（黑底 compute_mesh 为上游 ClearColor BLACK、主体可见），manual_material/render_depth/screenspace 三例暗主体由线7 在途重做、本线未碰。

硬伤线2 skinned 碎片（2026-12-30）：gltf_gltf_skinned_mesh / custom_skinned_mesh 根因为 bob 自动权重梯度集中关节且左右不对称（探针权重实测），旧图条带撕成缺口块/蝴蝶结；SimpleSkin 改 bend0..bend3 四骨链分级累计 ±90，custom 改 41 行细分 + 三条旋转条四骨链，折/扭/弯连续。本地 bob 854×480 单帧重渲入 png/，Extract 等价 ok x2，相似度维持 91/90±5（docs/SIMILARITY.md）；精确 JOINTS/WEIGHTS/逆绑定/资产 clip 仍 blocked 未导入，150 帧视频仍交 Action。

硬伤线4 bloom 近黑（2026-12-30）：bloom_3d 根因为中间档参数（bloom 0.38+emission 红7/蓝18 砍半 Karis 值+exposure 0.2）叠加 bob 无宽 mip wash，非 bloom 未接；恢复 NATURAL 校准 k=0.30+Karis emission 红13.7/蓝40.5+exposure 1.0 登记补偿，灰度均值 6.1→10.0、luma>16 占比 7.9%→13.6%，本地 bob 854×480 单帧重渲入 png/bloom_3d.png、150 帧 verify ok、Extract 等价 ok，相似度维持 90±5（docs/SIMILARITY.md）；宽 mip wash/TonyMcMapface 仍 blocked。

PlayCanvas 新增线（2026-12-31）：playcanvas_welcome /
playcanvas_car 两例（非 bevy 自有，2D UI 排除只做 3D）
本地 bob 854×480 traced spp4 单帧入 png/（verify ok
18/118 parts，Extract 等价 ok x2）；150 帧交 Action。
welcome 90 恰线 ±5，car 89→91 攻坚达线（2026-12-31
线7，暖奶油面板渐变+地面砖反射+条灯入画），残差见
docs/SIMILARITY.md 非 bevy 节。画廊数据已于
2026-12-31 线8 重建同步 examples_list/gallery/index
至 293 例/292 图（两例已登记）；skybox traced 注册
漂移已修复、仓内直跑 gen_gallery.ml 复验通过，
残余缺口见文首「画廊重建」段。

PlayCanvas volumetric-fog-shafts（2026-12-31 线6 攻坚轮，承线3 暖壳轮）：
examples/playcanvas_volumetric_fog_shafts（碳60 多孔球
程序化真几何 + 双 spot 穿孔光柱 + 中心 omni，2D UI
排除），本地 bob 854×480 traced spp8 单帧入
png/playcanvas_volumetric_fog_shafts.png（verify ok
2 parts/4 lights，Extract 等价 ok 20 行，traced
注册表 spp8）；150 帧交 Action。相似度 91±5 估（36/27/28，不硬报达标；暖尖藏入球缘、球面淡奶油、fog/bloom 降锐化条纹）
登记 docs/SIMILARITY.md 非 bevy 节；上游 fog 做法
分析 docs/PLAYCANVAS_FOG_ANALYSIS.md。

PlayCanvas volumetric-fog（2027-01-01 线5 第7例）：
examples/playcanvas_volumetric_fog（terrain 真 GLB 按材质
合并 + 12 朵真云 t=0 环姿态 + 橙 pillar，2D UI 排除），
本地 bob 854×480 traced spp8 单帧入
png/playcanvas_volumetric_fog.png（verify ok 9 parts/2
lights，Extract 等价 ok 24 行，traced 注册表 spp8）；
150 帧交 Action。相似度 88±5 估（35/27/26，线5 攻90轮，低于 90
如实；天空淡奶油 vs 薰衣草渐变）。

PlayCanvas anti-aliasing（2027-01-01 线6 整合攻90）：
examples/playcanvas_anti_aliasing（pbr-house 716 part
真资产真贴图 + playcanvas-cube + pattern 斜纹标牌，
2D UI 排除），本地 bob 1.4（主树同 submodule 指针）
854×480 traced spp4 单帧入
png/playcanvas_anti_aliasing.png（verify ok 733
parts/3 lights，Extract 等价 ok 764 行，traced
注册表 spp4）；150 帧交 Action。相似度 90 恰线±5
（37/27/26，线5 攻90轮 backdrop 淡蓝天空+消底边带，恰线不硬报）登记 docs/SIMILARITY.md
非 bevy 节。

PlayCanvas taa（2027-01-01 线6 整合，线7 建例）：
examples/playcanvas_taa（pbr-house 按材质合并真资产
+ playcanvas-cube t=0 轨道位，2D UI 排除），本地
bob 1.4 854×480 traced spp8 单帧入
png/playcanvas_taa.png（verify ok 5 parts/2 lights，
Extract 等价 ok 20 行，traced 注册表 spp8）；
150 帧交 Action。相似度 90 恰线±5（37/27/26，
不硬报>90；线6 攻90轮机位回上游真值+backdrop
淡蓝天空/日晕右上/消底边带，preview 重渲）
登记 docs/SIMILARITY.md 非 bevy 节。

PlayCanvas ink-outline（2027-01-01 线4 第8例）：
examples/playcanvas_ink_outline（house 真 GLB scale100
节点补丁 + 20 气泡 LCG t=0 + 火花星 billboard +
渐变 backdrop/雪地，2D UI 排除），本地 bob 1.4
（主树同 submodule 指针）854×480 traced spp8 单帧入
png/playcanvas_ink_outline.png（verify ok 9 parts/2
lights，Extract 等价 ok 23 行，traced 注册表 spp8）；
150 帧交 Action。相似度 86±5（37/24/25，低于 90
如实；ink 描边 pass blocked 无线、天空偏淡）登记
docs/SIMILARITY.md 非 bevy 节。

PlayCanvas auto-exposure（2027-01-01 线4 第9例）：
examples/playcanvas_auto_exposure（fps-map 真 GLB
矩阵链烘焙 + unlit→emissive 贴图 + sky 面，2D UI
排除），本地 bob 1.4 854×480 traced spp8 单帧入
png/playcanvas_auto_exposure.png（verify ok 12 parts/1
lights，Extract 等价 ok 25 行，traced 注册表 spp8）；
150 帧交 Action。相似度 80±5（31/23/26，低于 90
如实；缩略图隧道侧门、我方庭院侧拱门偏亮）登记
docs/SIMILARITY.md 非 bevy 节。

PlayCanvas lens-flare（2027-01-01 线4 第10例）：
examples/playcanvas_lens_flare（真 rock 纹理原语场景
+ 15 真 flare shape 纹理 25 billboard 元素 + 渐变
backdrop 代偿 DynamicSky，2D UI 排除），本地 bob
854×480 traced spp8 单帧入 png/playcanvas_lens_flare.png
（verify ok 42 parts/7 lights，Extract 等价 ok 61 行，
traced 注册表 spp8）；150 帧交 Action。相似度 83±5
（34/24/25，低于 90 如实；flare pass blocked
billboard 代偿、天空偏粉、鬼影偏实）登记
docs/SIMILARITY.md 非 bevy 节。

PlayCanvas custom-compose-shader（2027-01-01 线3 第11例）：
examples/playcanvas_custom_compose_shader（apartment+love
真 GLB 矩阵链烘焙 + spec-gloss→PBR + 烘焙 emissive，
2D UI 排除），本地 bob 854×480 traced spp8 单帧入
png/playcanvas_custom_compose_shader.png（verify ok
51 parts/1 lights，Extract 等价 ok 64 行，traced
注册表 spp8）；150 帧交 Action。相似度 85±5
（35/25/25，低于 90 如实；pixelation compose
blocked 无圆点、偏亮偏宽）登记 docs/SIMILARITY.md
非 bevy 节。

PlayCanvas hdr（2027-01-01 线3 第12例）：
examples/playcanvas_hdr（apartment+love 真 GLB 矩阵链
烘焙 + spec-gloss→PBR + 粉 neon emissive，colors/
lut-blue 真资产登记，2D UI 排除），本地 bob
854×480 traced spp8 单帧入 png/playcanvas_hdr.png
（verify ok 51 parts/1 lights，Extract 等价 ok
64 行，traced 注册表 spp8）；150 帧交 Action。
相似度 84±5（34/25/25，低于 90 如实；HDR/LUT
执行 blocked、无 checker、偏亮）登记
docs/SIMILARITY.md 非 bevy 节。

PlayCanvas depth-of-field（2027-01-01 线4 第13例）：
examples/playcanvas_depth_of_field（apartment+love+cat
真 GLB 矩阵/TRS 链烘焙 + spec-gloss→PBR + cat webp→PNG
真像素，2D UI 排除），本地 bob 854×480 traced spp8
单帧入 png/playcanvas_depth_of_field.png（verify ok
52 parts/1 lights，Extract 等价 ok 67 行，traced
注册表 spp8）；150 帧交 Action。相似度 90 恰线±5
（37/27/26，恰线不硬报；线6二轮机位拉远猫~48%+aperture0.12虚化加深，粉 love
光晕出画）登记 docs/SIMILARITY.md 非 bevy 节。

PlayCanvas post-processing（2027-01-01 线4 第14例）：
examples/playcanvas_post_processing（room+statue
真 GLB 变换链烘焙 + 三色门板/红白球/orb 原语，
2D 文字排除），本地 bob 854×480 traced spp8
单帧入 png/playcanvas_post_processing.png
（verify ok 17 parts/6 lights，Extract 等价 ok
39 行，traced 注册表 spp8）；150 帧交 Action。
相似度 88±5（36/26/26，低于 90 如实；门色偏
饱和、窗偏亮蓝、两侧偏暗）登记
docs/SIMILARITY.md 非 bevy 节。

PlayCanvas catapult（2027-01-01 线5 第15例）：
examples/playcanvas_catapult（catapult 真 GLB
Shot t=0 skin 烘焙 + lumberjack VAT crowd 解码 +
地形/树石/reticle 公式重建，2D HUD 排除），本地
bob 854×480 traced spp8 单帧入
png/playcanvas_catapult.png（verify ok 33 parts/
2 lights，Extract 等价 ok 48 行）；150 帧交
Action。相似度 82±5（34/24/24，低于 90 如实；
树锥均匀、远山平棕、无光束）登记
docs/SIMILARITY.md 非 bevy 节。

PlayCanvas splash-one（2027-01-01 线5 第16例）：
examples/playcanvas_splash_one（experimental-fighter
真 GLB 变换烘焙 + 地形公式 verbatim 固定 seed/heading
+ 云/天空/水代偿，2D HUD 排除），本地 bob 854×480
traced spp8 单帧入 png/playcanvas_splash_one.png
（verify ok 93 parts/2 lights，Extract 等价 ok
108 行）；150 帧交 Action。相似度 81±5（33/24/24，
低于 90 如实；云卡通平、天空色带、地形田块平、
海面饱和）登记 docs/SIMILARITY.md 非 bevy 节。
pc fast（--fastpl）本地抽样：census --only 卡
build_example pc 名单未注册（待协调者），render
--fastpl 直验卡 hb_gpu spirv_lit_gate selftest
gated count（他线 WIP），精确登记未假报；批量
census 交 Action。fastpl 帧不进 preview/台账。

PlayCanvas ocean-assault（2027-01-01 线4 第16例）：
examples/playcanvas_ocean_assault（真 sprite atlas
帧矩形纹理 quad，HUD 2D 排除），本地 bob 854×480
traced spp8 单帧入 png/playcanvas_ocean_assault.png
（4 parts/1 lights，Extract 等价 ok 17 行，traced
注册表 spp8）；150 帧交 Action。相似度 91±5
（38/26/27，估不硬报；海面偏亮、tile 接缝）登记
docs/SIMILARITY.md 非 bevy 节。pc fast 本地抽样
census --only：package 导出 ok draws4，probe
BLOCKED exit3 无 Vulkan ICD，批量交 Action。

PlayCanvas dynamic-sky（2027-01-01 线4 第17例）：
examples/playcanvas_dynamic_sky（tropical-island
Draco-required bob 拒载 loud-blocked 不代理；
水盘真纹理 + 日落天空色带代偿），本地 bob
854×480 traced spp8 单帧入
png/playcanvas_dynamic_sky.png（10 parts/1 lights，
Extract 等价 ok 32 行，traced 注册表 spp8）；
150 帧交 Action。相似度 56±5（18/18/20，低于 90
如实；岛主体缺席）登记 docs/SIMILARITY.md 非
bevy 节。pc fast 本地抽样 census --only fail：
gpu-scene-export emissive 无 Extract face，批量
交 Action。

playcanvas_villa_sales（saint-germain-villas.sog
真 GSplat 解码 billboard + villa overlay skins，
线5第17例 78±5 未达90；bob traced spp8 单帧入
png/playcanvas_villa_sales.png，150 帧交 Action，
pc fast 帧不进画廊）。
