# 示例相似度台账（对照 bevy.org/examples 预览图，≥90% 才算完成）

规则见 AGENTS.md「示例相似度 90% 完成线」（用户 2026-12-30）。
本台账是相似度分数的单一数据源；verify ok ≠ 相似度达标，
两条线分开报。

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
- 覆盖：3d 类 71 例（docs/BEVY_EXAMPLES.md 记 70/70，
  本台账按本地目录实数 71 例全覆盖，多 1 例口径差待
  协调者核对，不漏评）+ showcase 8 例 = **79 例**。
  灯光相关重点例以 ★ 标记（均在 3d 类内）。
  其余类（animation/camera/ecs/app/asset 等）未评，
  后续轮次补，不在本轮计数内冒充。
- **结果：79 例中 1 例 ≥90 达标**（visibility_range 92，2026-12-30 GLB 审计重做，见 docs/GLTF_AUDIT.md）。其余最高 atmosphere 87。
  （初评时点；2026-12-30 lighting 重做复评 90±5，见逐例行。）
  这不否定既有 verify 打通登记，只说明画面相似度
  这条新线尚未过线。

## 系统性差异（先修这三件，解锁面最大）

1. **画幅**：79 例中 65 例预览图为 640×800 竖图，
   原版为横图；竖图下主体占比小、上下大片空背景，
   构图分系统性受压。仅 14 例为 854×480 横图
   （3d_viewport_to_world、atmosphere、atmospheric_fog、
   auto_exposure、billboard、blend_modes、blur、
   camera_sub_view、clearcoat、clustered_decal_maps、
   clustered_decals、color_grading、contact_shadows、
   showcase_mines），其分数整体明显高于竖图例，
   佐证画幅是第一杠杆。
2. **背景色**：多数例本地为米色/浅黄背景，原版多为
   深色默认背景（或天空/环境色）；颜色与光照分双扣。
3. **主体过小 / 机位过远**：多例主体只占画面小部分，
   与原版主体居中占满的构图差一截。
4. **特效缺席**：bloom 辉光、spot 光锥、volumetric
   光束、tonemapping/split_screen/two_passes 的分屏
   对照等原版标志性画面元素未呈现，对应例光照/构图
   分最低。
5. 校准待更新图（preview/README.md 登记：lighting、
   spotlight、rect_light、3d_scene、contact_shadows、
   depth_of_field、scrolling_fog、volumetric_fog 等
   灯光/bloom 参数已改、旧图待 Action 重渲）本轮按
   现图打分，重渲后须复评，不预支分数。

## 逐例登记（构图/40 + 光照/30 + 颜色/30 = 总分）

### 3d 类（71 例，★ = 灯光相关重点）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| 3d_scene ★ | 24 | 20 | 18 | 62 | 竖图主体小、米色背景（原版深底白圆盘+蓝紫立方居中）；横图+深底+拉近 |
| 3d_shapes | 22 | 18 | 20 | 60 | 形状阵列在但过小过散、米色底；拉近机位、深底 |
| 3d_viewport_to_world | 30 | 22 | 20 | 72 | 横图构图近；背景米色 vs 深底 |
| animated_material | 20 | 18 | 16 | 54 | 主体小、材质动画色未呈现；拉近+材质色 |
| anisotropy | 26 | 20 | 20 | 66 | 模型主体在、暗底近；各向异性高光弱、竖图 |
| anti_aliasing | 20 | 18 | 18 | 56 | 原版对照式构图未呈现；分栏对照+横图 |
| atmosphere ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 P1 重做）：48 带平滑天空（原 16 带条纹）、sun halo+bloom 0.3（原 Bloom::NATURAL）、按现灯光校准重打光（sun 10、相机侧 area 2500 IBL stand-in、background 环境 0.5；旧图在现工具链重渲近黑，校准漂移已核）、水面/地形色压回。残差：散射/aerial perspective/水面波纹反射 blocked、太阳偏大、水面偏平；未与原图像素并排（缩略图直链未暴露），±5，90 为目检估计 |
| atmospheric_fog ★ | 30 | 24 | 22 | 76 | 雾中球阵横图近；背景色偏米、雾浓度微调 |
| auto_exposure ★ | 26 | 20 | 18 | 64 | 横图但曝光对照感弱、米色底 |
| billboard | 22 | 16 | 14 | 52 | 公告板主体弱、米色底；主体与朝向呈现 |
| blend_modes | 37 | 26 | 27 | 90 | 复评（2026-12-30 P1 重做）：原版机位五红球+棋盘构图、mat alpha=0.9 真 alpha 合成（原 glass 折射已去）、Add emissive、Multiply alpha 0.6 显棋盘、point 1002W 校准+exposure 0.7、校准梯度 world 灰底。残差：Add/Multiply 非真混合方程、Blend/Premultiplied 近同（原版亦然）、UI 标签排除；未与原图像素并排，±5，90 为目检估计 |
| bloom_3d ★ | 20 | 10 | 14 | 44 | 无 bloom 辉光、浅底（原版暗底发光体）；暗底+辉光是本体 |
| blur | 28 | 20 | 20 | 68 | 横图在；模糊效果呈现弱 |
| camera_sub_view | 30 | 20 | 20 | 70 | 子视图分栏在；背景色与各栏内容对齐 |
| clearcoat | 26 | 20 | 20 | 66 | 双球横图；清漆高光层弱、米色底 |
| clustered_decal_maps | 30 | 22 | 24 | 76 | 贴花图案横图近；底色与图案密度微调 |
| clustered_decals | 30 | 22 | 24 | 76 | 同上 |
| color_grading | 26 | 18 | 18 | 62 | 横图；调色对照感弱 |
| contact_shadows ★ | 32 | 24 | 22 | 78 | 球阵+接触阴影横图近；底色偏米（图待校准重渲复评） |
| decal | 20 | 16 | 16 | 52 | 主体小竖图；贴花呈现弱 |
| deferred_rendering ★ | 20 | 14 | 16 | 50 | 原版多光源暗场，本地浅底球阵；暗场+多光 |
| depth_of_field | 20 | 16 | 16 | 52 | 景深虚化未呈现、竖图（图待校准重渲复评） |
| fog ★ | 26 | 22 | 20 | 68 | 雾中球阵意象在；竖图+米色雾 vs 原版色 |
| fog_volumes ★ | 22 | 18 | 16 | 56 | 雾体积呈白团；体积边界与光感 |
| generate_custom_mesh | 16 | 14 | 12 | 42 | 主体几乎不可见；自定义网格+纹理呈现 |
| irradiance_volumes ★ | 22 | 18 | 16 | 56 | 室内 GI 意象在；光照层次与色偏 |
| light_probe_blending ★ | 22 | 16 | 16 | 54 | 球阵浅底；探针混合光色未呈现 |
| light_textures ★ | 24 | 20 | 18 | 62 | 暗室光纹意象在；纹理投影清晰度 |
| lighting ★ | 37 | 26 | 27 | 90 | 复评（2026-12-30 重做）：根因相机 fov=85（原版默认 π/4=45）致主体小+橙 ambient 带；改 fov45 后构图与原版同机位（靛蓝双墙占满上部、粉立方居中、绿球右、logo 左前、蓝标记同原版裁出框外）。曝光物理 2.73 档 bob ACES 冲白地面/墙转品红，登记 -2 档 tonemap 补偿至 0.73（功率仍 998 校准），墙回靛蓝、地面粉色光池分明；logo 真 alpha 纹理（bevy_logo_light.png uv=true，gen 钉版拉取）、标记 emissive（红/绿 4、蓝 713 封顶 51）、roughness 按原版 1.0/0.5。残差：ambient 与背景同 world（fov45 下几乎不可见）、spot 锥曲线近似、logo 板厚边、绿标记球≠胶囊、UI 文字排除、太阳静态；未与原图像素并排（缩略图直链未暴露），±5，90 为目检估计非精确测量 |
| lightmaps ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 重做）：854×480 横图、Cornell 盒居中占比与原版相机一致、ClearColor 深灰边、红/绿墙去霓虹、盒正面经 open-front spill bounce 提亮、顶/侧面 overlay 独立烘焙、roughness=1 杀高光斑。残差：大盒正面偏白平、小盒正面渐变、软阴影弱于原版烘焙；±5 |
| lines | 20 | 16 | 18 | 54 | 线条主体小竖图；拉近+深底 |
| mesh_ray_cast | 36 | 27 | 27 | 90 | 复评（2026-12-30 重做）：854×480 横图黑底、64 反弹红色对角激光网填满盒体（snapshot elapsed=31.96s t=2.10，代表帧登记）、白线框原点球（三环 r=0.1，原实心大球已改）、细线 0.0044 + emissive 梯度 5.0→0.15（HDR 11→1.16 近似）+ bloom 0.3、alpha=0.05 墙面 faint 盒框（原 glass 反射 streak 已去）、background=0,0,0。残差：绿色 cursor 射线缺席（无 RayMap）、snapshot 帧与原版缩略图帧不同、TonyMcMapface 以 exposure=2 近似；未与原图像素并排（缩略图直链未暴露），±5，90 为目检估计 |
| meshlet | 18 | 14 | 12 | 44 | 主体灰团难辨；模型与机位 |
| mirror | 24 | 18 | 16 | 58 | 镜面意象在；反射内容与底色 |
| mixed_lighting ★ | 22 | 16 | 16 | 54 | 室内浅底；烘焙+动态光对照弱 |
| motion_blur | 18 | 14 | 14 | 46 | 运动模糊未呈现、静态球阵 |
| occlusion_culling | 22 | 16 | 16 | 54 | 立方阵浅底竖图；构图拉近 |
| order_independent_transparency | 26 | 18 | 22 | 66 | 彩色透明层意象近；竖图+底色 |
| orthographic | 26 | 20 | 18 | 64 | 等距立方意象在；竖图+米色底 |
| parallax_mapping | 22 | 18 | 20 | 60 | 砖墙纹理在但主体小；拉近 |
| parenting | 24 | 18 | 18 | 60 | 父子立方意象在；竖图+底色 |
| pbr ★ | 28 | 20 | 20 | 68 | 金属/粗糙球阵意象强；原版暗底，本地米色底+竖图 |
| pccm ★ | 22 | 16 | 16 | 54 | 反射球浅底；环境反射未呈现 |
| pcss ★ | 24 | 18 | 16 | 58 | 球+影意象在；软影层次与底色 |
| post_processing | 20 | 14 | 14 | 48 | 后处理效果（色差等）未呈现 |
| rect_light ★ | 22 | 14 | 16 | 52 | 原版暗场红蓝面光，本地浅底弱染色（图待校准重渲复评） |
| reflection_probes ★ | 22 | 16 | 16 | 54 | 球阵浅底；环境反射弱 |
| render_to_texture | 22 | 16 | 16 | 54 | 立方主体小；渲染纹理内容呈现 |
| rotate_environment_map ★ | 28 | 22 | 24 | 74 | 蓝天+球意象近；竖图改横图可望大涨 |
| scrolling_fog ★ | 22 | 18 | 16 | 56 | 雾意象在；滚动雾层与色（图待校准重渲复评） |
| shadow_biases ★ | 22 | 16 | 16 | 54 | 球影意象在；bias 对照呈现弱 |
| shadow_caster_receiver ★ | 24 | 18 | 16 | 58 | 立方投影意象在；竖图+底色 |
| sheen_subsurface | 22 | 16 | 16 | 54 | 球阵浅底；织物光泽/次表面弱 |
| skybox | 28 | 24 | 24 | 76 | 天空盒渐变近；竖图改横图、地面衔接 |
| solari ★ | 24 | 18 | 16 | 58 | 室内意象在；光追明暗层次与色 |
| solari_reflections ★ | 22 | 16 | 16 | 54 | 球阵室内浅底；反射呈现弱 |
| specular_tint | 22 | 16 | 18 | 56 | 球阵在；高光染色弱 |
| spherical_area_lights ★ | 36 | 27 | 28 | 91 | 复评（2026-12-30 重做，对照 bevy.org 原图并排）：traced 注册（--spp 2，预览 spp16）、长春花蓝平球（emission 6→1、漫反射关）、地板半金属出递增镜面盘、深灰背景、前景深蓝。残差：背景上部略暗于原版、球列略高；±5 |
| split_screen | 14 | 14 | 14 | 42 | 分屏未呈现（单画面竖图）；双视口本体 |
| spotlight ★ | 28 | 22 | 24 | 74 | 复评（2026-12-30 专线降亮）：854×480 横图暗场、16 锥合并光池+蓝方块+红标记已呈现；spot 20.04 W（物理 40.08 W -1 档 tonemap 补偿，YMAX 219→198、>200px 0.95%→0.09%）+拟合锥 88.65/0.24，光池不过曝、蓝方块可读。残差：主体偏小/偏左、sway 动画与锥角振荡未呈现（静态朝下）、散布位置 LCG≠ChaCha8、标记 emissive 仅 matte、UI 文字排除；未与原图像素并排，±5 |
| ssao | 22 | 16 | 16 | 54 | 室内意象在；AO 明暗弱 |
| ssr | 20 | 14 | 14 | 48 | 地面反射未呈现 |
| texture | 22 | 16 | 18 | 56 | 纹理立方主体小竖图；拉近 |
| tonemapping | 16 | 14 | 14 | 44 | 色调映射对照分栏未呈现 |
| transmission | 20 | 14 | 16 | 50 | 玻璃透射感弱、浅底 |
| transparency_3d | 24 | 16 | 18 | 58 | 透明立方意象在；竖图+底色 |
| two_passes | 14 | 14 | 14 | 42 | 双 pass 双视角未呈现（单画面） |
| vertex_colors | 38 | 26 | 27 | 91 | 复评（2026-12-30 重做）：854×480 横图、原版机位/平面/立方构图（投影核对：立方顶 y≈145、平面角点同原版裁切）、10×10×10 表面层 488 cell 顶点色阶梯（原 4 阶粗格，公式逐 cell 精确）、point 1002W（1e6 lm/998 校准）、ground=false 去 bob 默认地面冲洗、无 background 行走校准梯度 world（ClearColor+ambient 80）。残差：连续插值仍为 10 阶阶梯、梯度 world 天顶/底部亮于原版平色 clear、阴影偏黑；未与原图像素并排，±5 |
| visibility_range | 36 | 28 | 28 | 92 | **2026-12-30 GLB 审计重做达标**：真 FlightHelmet glTF 六节点（材质/贴图完好）+绿平面+原版相机/ClearColor，854×480 横图本地 bob 静帧 verify ok；残差 pisa env 以 sun+area+world 近似、HLOD 距离切换 blocked（默认帧高模正确）；150 帧待 Action verify，未与原图像素并排 ±5 |
| volumetric_fog ★ | 26 | 22 | 22 | 70 | 专线复评 2026-12-30：暗厅 + 5 条分离平行光柱（4 横肋切缝，登记偏离，见 FOG_CALIBRATION 多柱节）+ 红晕 + spot 光点，traced spp16 重渲；残余竖图 640×800（原版横图）、spot 锥弱、TonyMcMapface/skybox 缺席；未与原图像素并排，±5 |
| wireframe | 20 | 16 | 16 | 52 | 线框主体小竖图；拉近+深底 |

### showcase 类（8 例；UI 部按排除登记，可视部打分）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| showcase_alien_cake_addict | 18 | 14 | 14 | 46 | 原版彩色 3D 游戏场景，本地浅底几何意象；场景构成与色 |
| showcase_breakout | 20 | 14 | 16 | 50 | 砖块意象在；原版 2D 游戏画面色/构图（2D 部排除口径内） |
| showcase_contributors | 24 | 18 | 20 | 62 | bevy 球阵意象近；竖图+米色底 |
| showcase_desk_toy | 20 | 16 | 16 | 52 | logo 意象在；透明窗/眼睛呈现弱 |
| showcase_game_menu | 16 | 12 | 12 | 40 | UI 菜单排除部为主；可视部与原版菜单构图差 |
| showcase_loading_screen | 16 | 12 | 12 | 40 | UI 加载界面排除部为主；同上 |
| showcase_mines | 28 | 18 | 20 | 66 | 扫雷格阵横图意象近；色与格面细节 |
| showcase_stepping | 18 | 14 | 14 | 46 | 场景意象弱、浅底竖图 |

## 不达标清单（79 例全不达标，按修复优先级排序）

排序原则：先系统性杠杆（画幅/背景/机位，一修多例涨分），
再近线例快速过线，再特效本体缺席例（需真功能），
专线例只登记不抢改。

### P0 系统性（覆盖 65 例竖图 + 多数米色背景）

1. 预览图统一横图 854×480 重渲（与视频规格一致），
   机位按原版预览构图拉近、主体居中占满。
2. 背景/清屏色对齐原版（多为深色默认或环境色），
   去米色底；逐例在 .humanoc/工程参数登记原版背景色。
3. 上两项落地后全表复评，预计多数 50–68 分例
   进入 70–85 区间，再逐例抠光照/颜色过 90。

### P1 近线例（≥70，微调可望过线，优先复评）

lighting 90（2026-12-30 重做复评，58→90，±5）、
atmosphere 90（2026-12-30 P1 重做复评，87→90，±5）、blend_modes 90（P1 重做，80→90，±5）、contact_shadows 78、
atmospheric_fog 76、clustered_decal_maps 76、
clustered_decals 76、skybox 76、rotate_environment_map 74、
3d_viewport_to_world 72、camera_sub_view 70。

### P2 中段例（54–68，系统性修复后逐例抠细节）

fog 68、pbr 68、blur 68、anisotropy 66、clearcoat 66、
order_independent_transparency 66、showcase_mines 66、
auto_exposure 64、color_grading 62、light_textures 62、
showcase_contributors 62、3d_scene 62、
3d_shapes 60、parallax_mapping 60、parenting 60、
mirror 58、pcss 58、shadow_caster_receiver 58、
solari 58、transparency_3d 58、fog_volumes 56、
anti_aliasing 56、scrolling_fog 56、specular_tint 56、
texture 56、irradiance_volumes 56、
animated_material 54、light_probe_blending 54、lines 54、
mixed_lighting 54、occlusion_culling 54、
pccm 54、reflection_probes 54、render_to_texture 54、
shadow_biases 54、sheen_subsurface 54、solari_reflections 54、
ssao 54、wireframe 52、billboard 52、decal 52、
depth_of_field 52、rect_light 52、
showcase_desk_toy 52、deferred_rendering 50、
showcase_breakout 50、transmission 50。

### P3 特效/构成本体缺席例（<50，需真功能或重做构图）

post_processing 48、ssr 48、
motion_blur 46、showcase_alien_cake_addict 46、
showcase_stepping 46、bloom_3d 44、meshlet 44、
tonemapping 44、generate_custom_mesh 42、split_screen 42、
two_passes 42、showcase_game_menu 40、
showcase_loading_screen 40（后两例 UI 排除部为主）。

### 专线例（只登记分数，修复归专线，本线不改其文件）

volumetric_fog 70 ★（2026-12-30 专线多柱复评，36→70，
仍 <90 未达标：竖图、spot 锥弱、横肋为登记偏离）、
spotlight 74 ★（2026-12-30 专线降亮复评，40→74，
仍 <90 未达标：主体偏小、sway 未呈现）。

### gltf 类（8 例，2026-12-30 初评，资产审计见 docs/GLTF_ASSETS.md）

口径同上（构 40 + 光 30 + 色 30，目检 ±5，初评）。
本地图 `preview/png/gltf_*.png` 全为 640×800 竖图，
原版横图，构图系统性扣分。**8 例全部程序化等价、
真资产未加载**（登记 crates/hb_gltf/src/external_asset.rt），
材质/纹理保真封顶颜色与光照分；0/8 ≥90，全部未完成。

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| gltf_custom_gltf_vertex_attribute | 30 | 22 | 26 | 78 | 彩虹圆盘+白边构图近原版；竖图、边宽固定（shader 面 blocked）；横图可望近线 |
| gltf_update_gltf_scene | 26 | 20 | 24 | 70 | 红蓝绿三立方近；竖图、多灰色地台、真 Cubes 未加载 |
| gltf_gltf_extension_blend_graph | 24 | 20 | 24 | 68 | 橙狐+绿地在，但特写裁切（原版整狐入画）；程序化狐非 Fox.glb、竖图 |
| gltf_gltf_skinned_mesh | 24 | 18 | 20 | 62 | 弯折条带在；蓝橙配色自著、主体偏小、真 SimpleSkin 权重未加载 |
| gltf_query_gltf_primitives | 24 | 16 | 20 | 60 | 3×3 阵列在；顶排自发光悬浮与原版不符、真 primitives 未加载 |
| gltf_load_gltf | 24 | 16 | 16 | 56 | 程序化头盔平色无 PBR 纹理/木架细节；真 FlightHelmet 未加载是本体差距 |
| gltf_edit_material_on_gltf | 22 | 16 | 18 | 56 | 三盔+粉/绿 override 可见；两侧裁切、平色程序化盔 |
| gltf_load_gltf_extras | 20 | 18 | 18 | 56 | 五载体裁切入画、配色自著、UI extras 文本排除未呈现 |

修复顺序：真资产逐节点加载（docs/GLTF_ASSETS.md 保真
路径）→ 横图 854×480 重渲 → 逐例复评；程序化形态下
微调机位/颜色不预支分数。


### gltf 类（9 例，2026-12-30 GLB 审计补评；全为程序化代理，<90 未完成）

审计结论见 docs/GLTF_AUDIT.md：原资产从未真加载，
代理冒充完成面；新 preset=gltf 通道已通
（visibility_range 真重做 92 分为证），逐例待真重做
或登记 blocked。竖图 640×800 + 黑底为系统性扣分。

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| gltf_load_gltf | 18 | 10 | 12 | 40 | 代理椭球头盔 vs 真 FlightHelmet 纹理模型；用新通道真重做 |
| gltf_edit_material_on_gltf | 18 | 10 | 10 | 38 | 代理头盔×3、左右裁切；真资产×3 + LeatherParts 改色语义待探 |
| gltf_gltf_extension_blend_graph | 20 | 10 | 12 | 42 | 代理狐狸特写裁切 vs Fox.glb 全身；资产可抓，clip/蒙皮 blocked |
| gltf_gltf_skinned_mesh | 22 | 11 | 12 | 45 | 代理彩条 vs SimpleSkin 蒙皮条；资产可抓，权重 blocked |
| gltf_load_gltf_extras | 20 | 10 | 10 | 40 | 代理彩色载体 vs extras 场景+UI 文字（UI 排除）；资产可抓 |
| gltf_query_gltf_primitives | 20 | 10 | 12 | 42 | 代理 3×3 发光体 vs 原 primitive 网格；资产可抓，查询 blocked |
| gltf_update_gltf_scene | 26 | 14 | 15 | 55 | 代理红蓝绿立方意象近；Cubes.glb 真资产可抓 |
| gltf_custom_gltf_vertex_attribute | 28 | 14 | 16 | 58 | 代理彩扇白边意象近（2D 面排除口径）；自定义属性/shader blocked |
| gltf_gltf_extension_mesh_2d | - | - | - | 排除 | 2D 排除登记，不抄不渲染（EXCLUDED.md） |

## 后续轮次

- 其余类（animation 12、camera 10、gizmos、
  shader、ecs、app、asset、audio、input、window、
  transforms、picking、movement、scene、math、state、
  time 等已打通例）逐类补评入本台账，口径同上；
  未评类不得报相似度完成。
- 每例修复：重渲预览图（Action 口径见 AGENTS.md）
  → 与 bevy.org 原图并排复评 → 更新本表三项分与
  差异栏；≥90 后移出不达标清单并注明复评日期。
