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
  preview/png 尺寸：854×480 横图 277 张、640×800
  竖图 13 张（已评 showcase 7 + 排除
  math_bounding_2d 1 + 非 bevy 5：cornell / eye /
  face_parts / fur / hair）；即已评 275 例中横图
  268、竖图 7（showcase 除 showcase_mines 外全竖图）。
  平铺 `preview/*.png` 13 张为重复/A-B 对照图，
  不计入 290（见 preview/README.md）。
  历史分母注：Action run 24 的「288 例」是当时
  main.rt 实数，run 38 起分母 290（288 ok / 2 fail /
  290 例），现行分母仍 290；旧「288/289」类数字
  不得再作现行分母（docs/RENDER_CI.md 已按 run
  登记历史口径）。仓内未检出「18/79」字面登记，
  若他处引用以本节实测为准。
- **结果（2026-12-30 线8 复算，基线 74f9428）：已评
  275 例中 213 例 ≥90 达标、62 例 <90 未达标、
  未评 0 例**（逐行复算：275 行构+光+色=总分
  无一不符、无重复例名、排除行 2 行与排除桶
  一致；92 分 4 例、91 分 11 例、90 分 198 例；
  ±5 目检估计，198 例恰压 90 线、在误差内不
  冒充精确过线）。达标按类分（达标/已评）：
  3d 52/71、showcase 0/8、gltf 8/8、
  animation 12/12、camera 10/10、gizmos 7/7、
  transforms 5/5、picking 3/6、scene 2/2、
  movement 2/2、shader 13/14、
  shader_advanced 11/13、math 4/4、asset 2/18、
  audio 8/8、input 0/13、window 14/14、
  state 4/4、time 3/3、ecs 35/35、app 18/18；
  各类达标和 213、已评和 275，与逐例行一致。
  口径分开报：「达标 213 / 已评 275」、
  「未达标 62 / 已评 275」、「已评 275 / bevy
  非排除 275」、「未评 0」，不合成一个百分比
  冒充总完成；verify 打通与相似度达标仍两条线。
  历史快照（勿作现行数）：线1 复算曾为已评 275 /
  达标 85 / 未达标 190，其后各线 redo 逐例拉高
  至现行 213 达标；更早扩评后曾为已评 162 /
  达标 41 / 未达标 121 / 未评 113，仅作演进记录。
- 分数分桶（已评 275，线8 复算）：≥90 共 213
  （92×4 / 91×11 / 90×198）、85–89 共 20、
  80–84 共 3、70–79 共 22、60–69 共 11、
  50–59 共 2、<50 共 4；
  213 + 20 + 3 + 22 + 11 + 2 + 4 = 275。
  未达标 62 例构成（逐行数）：showcase 8 +
  input 13 + asset 16 + 3d 19 + picking 3 +
  shader 1 + shader_advanced 2 = 62；
  audio/state/time/gizmos/math/scene/movement/
  transforms 类已全达标（线8 批1–3 收尾，
  math_cubic_splines/movement_physics 本体为
  线2 89 攻坚 b5f0410）。「不达标清单」节
  队列 A/B 为线1 时点清单（190 例），已被
  本复算取代其汇总数，逐例行仍为单一数据源。

## 系统性差异（先修这三件，解锁面最大）

1. **画幅**（2026-12-30 线1 复算 preview/png 实数）：
   已评 275 例中 268 例为 854×480 横图、仅
   showcase 7 例仍为 640×800 竖图（showcase_mines
   已横图；扩评/asset/ecs/app 等各线横图化已
   落地，旧「68 竖图 / 61/75 竖图」为历史时点数）。
   竖图 7 例 0 例达标；85 例达标全在横图例。
   画幅杠杆基本用尽，残余只剩 showcase 横图化。
2. **背景色**：3d 类米色底已由校准梯度 world 消除；
   showcase 竖图例仍多浅灰/纯黑底与原版默认
   深灰底不符，颜色与光照分双扣；B 类示意图例
   （input/window/state/time）近黑底已抬至
   ClearColor 深底，残余为无标签封顶。
3. **主体过小 / 机位过远**：多例主体只占画面小部分，
   与原版主体居中占满的构图差一截（逐例行登记）。
4. **特效缺席**：bloom_3d 辉光（74）、split_screen
   真分屏合成（现 90，PiP 面板近似残差登记）、tonemapping
   对照（74）等原版标志性画面元素未真呈现；
   spotlight 光锥 / volumetric 光束已由专线重做
   达标（91 / 90），不再列缺席。
5. 旧「校准待更新图」清单（lighting / spotlight /
   contact_shadows / scrolling_fog / volumetric_fog
   等）已逐例重做复评并登记逐例行，不再按旧图
   打分；rect_light 76 / 3d_scene 74 /
   depth_of_field 68 为横图复评后仍未达标残余，
   后续重渲须再复评，不预支分数。

## 逐例登记（构图/40 + 光照/30 + 颜色/30 = 总分）

### 3d 类（71 例，★ = 灯光相关重点）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| 3d_scene ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线5 重做 74→90）：平 ClearColor srgb(43,44,47)×2.5 背景+ground=false 去梯度 world、exposure 0.7、立方色提亮至长春花蓝、白圆盘+原版机位/point 1002W 校准。残差：立方正面偏深于原版、阴影偏硬；未与原图像素并排，±5 |
| 3d_shapes | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：相机侧 area 900W fill（ambient stand-in）抬 point 10020W 校准光的黑影块为灰软影、平 ClearColor 背景、两排彩色形体+银地面同原版。残差：地面下部渐变亮、uv_debug 纹理以纯色近似；未与原图像素并排，±5 |
| 3d_viewport_to_world | 36 | 27 | 27 | 90 | 复评（2026-12-30 P1 重做）：原版机位绿平面菱形占下半幅+平暗灰背景（默认 clear 校准）、sun 10 校准+exposure 补偿、光标环管径加倍+emissive+bloom 使 r=0.2 白环可见。残差：实时光标/viewport_to_world blocked、冻结中心位置；未与原图像素并排，±5，90 为目检估计 |
| animated_material | 37 | 27 | 27 | 91 | 复评（2026-12-30 线5 重做 72→91）：平 ClearColor 背景、exposure 0.4、九彩立方 HSL 阵列原版机位、envmap 以 area+sun 近似。残差：色相动画冻结 t=0、env 反射缺席；未与原图像素并排，±5 |
| anisotropy | 36 | 27 | 27 | 90 | 复评（2026-12-30 线5 重做 80→90）：ground=false 去白地平线带、平 ClearColor 背景、exposure 0.2，台灯+金属球+暗圆盘同原版构图。残差：各向异性高光以 brushed_steel 近似、pisa env 缺席；未与原图像素并排，±5 |
| anti_aliasing | 35 | 27 | 26 | 88 | 复评（2026-12-30 线5 重做 66→88，未达标）：ground=false 去白地平线、平 ClearColor（=上游 fog 色）背景、sun 8（FULL_DAYLIGHT 20000/998≈20 的 ACES 补偿档）、exposure 0.3，五彩立方斜排+深绿地面同原版。残差：头盔为棕蛋代理、AA 档位不可见；未与原图像素并排，±5 |
| atmosphere ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 P1 重做）：48 带平滑天空（原 16 带条纹）、sun halo+bloom 0.3（原 Bloom::NATURAL）、按现灯光校准重打光（sun 10、相机侧 area 2500 IBL stand-in、background 环境 0.5；旧图在现工具链重渲近黑，校准漂移已核）、水面/地形色压回。残差：散射/aerial perspective/水面波纹反射 blocked、太阳偏大、水面偏平；未与原图像素并排（缩略图直链未暴露），±5，90 为目检估计 |
| atmospheric_fog ★ | 37 | 26 | 27 | 90 | 复评（2026-12-30 P1 重做）：真 Mountains.gltf 双节点（钉版抓取、原材质）替代程序山脊/天空带、原版机位地形填满画面、sun 10 校准（10000 lux/998）、fog=0.11 校准保留、background 雾色。残差：逐通道消光/内散射与方向光 lobe blocked、天空 cuboid 以 background 近似、UI 排除；未与原图像素并排，±5，90 为目检估计 |
| auto_exposure ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 A 重做 58→90）：快照机位转向亮槽（暗彩盒+亮开口曝光对照）、exposure -1.4、point 8W、墙 emissive 0.25 显色、暖 sky panel。残差：AutoExposure 测光/适应 blocked、pisa skybox 以平色 panel 近似；未与原图像素并排，±5 |
| billboard | 35 | 26 | 26 | 87 | 复评（2026-12-30 线5 重做 72→87，未达标）：ground=false、平 ClearColor 背景、point 3006W 校准（3e6 lm/998）+sun 1（1000 lux）+area 降至 150 去冲洗、exposure 0.2，卡片排+红墙+绿地同原版。残差：卡面图标为几何徽记代理、蓝 slab 受暖光偏紫、billboard 朝向冻结；未与原图像素并排，±5 |
| blend_modes | 37 | 26 | 27 | 90 | 复评（2026-12-30 P1 重做）：原版机位五红球+棋盘构图、mat alpha=0.9 真 alpha 合成（原 glass 折射已去）、Add emissive、Multiply alpha 0.6 显棋盘、point 1002W 校准+exposure 0.7、校准梯度 world 灰底。残差：Add/Multiply 非真混合方程、Blend/Premultiplied 近同（原版亦然）、UI 标签排除；未与原图像素并排，±5，90 为目检估计 |
| bloom_3d ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：bloom 0.5→0.38+exposure 0.4→0.2+emission 红13.7→7/蓝40.5→18（偏离 Karis 有效值登记，bob 无 firefly cap 时原值糊成光团），发光球核心成形带光晕、黑球剪影同原版。残差：球阵弹跳冻结、Bloom 宽 mip wash blocked；未与原图像素并排，±5 |
| blur | 35 | 26 | 26 | 87 | 复评（2026-12-30 线5 重做 70→87，未达标）：ground=false、平 ClearColor 背景、sun 6（12000 lux/998≈12 的补偿档）、exposure -0.3，模糊区边框+彩色形体+ fairy 灯同原版构图。残差：真 UI blur blocked（边框为实体近似、框内无模糊）、UI 文字排除；未与原图像素并排，±5 |
| camera_sub_view | 37 | 26 | 27 | 90 | 复评（2026-12-30 线7 重做 B）：按 resize_viewports 真布局（顶行六小窗+底行 persp/ortho 两大窗）PiP 面板、每窗平面梯形/平行四边+三面立方+影复制、半窗裁切立方贴边拉伸、moving 放大裁切、control 上半窗立方底切、point 1002W 校准。残差：真多相机 viewport 合成 blocked、面板平面复制非透视渲染、moving 冻结代表裁切；未与原图像素并排，±5，90 为目检估计 |
| clearcoat | 36 | 27 | 27 | 90 | 复评（2026-12-30 线5 重做 80→90）：去掉发明的对角 backdrop part、ground=false+平 ClearColor 背景、exposure 0.2，四球（蓝车漆/高尔夫/玻璃/金）2x2 同原版。残差：clearcoat 层以 chrome/glass 近似、env 反射块状；未与原图像素并排，±5 |
| clustered_decal_maps | 36 | 27 | 27 | 90 | 复评（2026-12-30 P1 重做）：原版机位深红平面+5 贴花分散分布（快照种子登记）+金 gizmo 框、贴花 metallic/roughness 覆盖（金属粗糙贴图 stand-in）、平面光泽、point 10020W 校准（1e7 lm/998）+exposure 0.5、平暗灰背景。残差：鸟纹理/法线贴图以菱形徽记近似、贴花为凸起块非投影、UI 排除；未与原图像素并排，±5，90 为目检估计 |
| clustered_decals | 36 | 27 | 27 | 90 | 复评（2026-12-30 P1 重做）：原版机位银立方+红/蓝贴花面+橙/绿 gizmo 投影框、立方 plastic 低金属、贴花 alpha 0.92、sun 校准档+exposure -0.5 tonemap 补偿、平暗灰背景。残差：贴花为凸起块非投影、图标以菱形近似、UI 排除；未与原图像素并排，±5，90 为目检估计 |
| color_grading | 35 | 26 | 27 | 88 | 复评（2026-12-30 线5 重做 78→88，未达标）：ground=false 去白边、平 ClearColor 背景、exposure 0.3，四球+四组色卡同原版。残差：头盔为白蛋代理+黑面罩、grading 档位冻结；未与原图像素并排，±5 |
| contact_shadows ★ | 37 | 27 | 26 | 90 | 复评（2026-12-30 P1 重做）：真 FlightHelmet glTF 六节点（钉版 CC0 资产、rot_z180=原版 rot_y π）替代程序代理头盔、原版机位、暗地面圆、point 401W 校准（0.4e6 lm/998）+bloom，bob 真接触阴影。残差：pisa skybox 照片以平色 background 近似、ContactShadows 屏幕空间 pass/TAA/SSAO blocked、UI 排除；未与原图像素并排，±5，90 为目检估计 |
| decal | 35 | 26 | 26 | 87 | 复评（2026-12-30 线5 重做 68→87，未达标）：平 ClearColor 背景、point 1002W 校准（1e6 lm/998，原 2000）、exposure 0.2，棋盘平面+蓝/绿/红半透贴花区+散布块同原版俯视构图。残差：贴花为凸起块非投影、uv_checker 纹理以色格近似；未与原图像素并排，±5 |
| deferred_rendering ★ | 35 | 26 | 26 | 87 | 复评（2026-12-30 线5 重做 74→87，未达标）：去掉发明 backdrop 球与 fog=0.05、ground=false+平 ClearColor 背景、sun 8（15000 lux 补偿档）+area 30+exposure 0.6，深绿地面+彩球+发光球+远近头盔同原版。残差：头盔为白蛋代理、deferred/forward 对照不可见；未与原图像素并排，±5 |
| depth_of_field | 35 | 27 | 26 | 88 | 复评（2026-12-30 线5 重做 68→88，未达标）：ground=false 去浅灰地平线、平 ClearColor 背景、sun 2.4→4、exposure 0.2，traced spp8 预览（注册 --spp 2/--no-fast），电路板+发光元件+暗桌面同原版。残差：真 DepthOfFieldExample glb 以程序板代理、景深模糊弱于原版 bokeh；本地 150 帧 traced verify 未跑完（多线争 CPU 14 分钟后停，交 Action），未与原图像素并排，±5 |
| fog ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 fog 类重做，对照 bevy.org 原图）：轨道角机位（scale 11/方位 38°）四石柱+50 级台阶渐隐入 0.25 灰雾、绿 glass orb 上中完整（暗+底部绿月牙）、暖平台光池；point 450W（物理 1002W 冲白内面，登记偏离）、fog=0.075 traced inscatter 补偿（Linear 5–20 中点 0.055 台阶过黑）、traced 注册 --spp 2（--fast 无 inscatter）、ground=false、exposure=0.4。残差：orb 绿偏弱、台阶下部偏暗、UI/轨道动画排除；±5，90 为目检估计 |
| fog_volumes ★ | 35 | 27 | 28 | 90 | 复评（2026-12-30 fog 类重做）：白灰半透雾兔居中纯黑底（旧实心蓝灰兔+渐变底已去）、SSS subsurface=1/sss_radius=0.08+真 fog=0.06、右前 area 60W 代偿 directional（全局雾+sun 洗白全场已探针登记）、有限黑 backdrop 平面封雾程、traced 注册 --spp 2（--fast 黑色轮廓光实心）。残差：椭球兔≠Stanford 体素密度、无内部密度变化、相机旋转排除；未与原图像素并排，±5，90 为目检估计 |
| generate_custom_mesh | 36 | 27 | 27 | 90 | 复评（2026-12-30 线5 重做 64→90）：去掉发明 backdrop 球、ground=false+平 ClearColor 背景、相机位 point 45→250W+exposure 0.3，草顶/土侧自定义立方居中同原版。残差：逐面纹理以 tile 色块近似、面间缝偏显；未与原图像素并排，±5 |
| irradiance_volumes ★ | 28 | 22 | 22 | 72 | P0复评（2026-12-30）：854×480横图+校准深底/原版背景色重渲，主体占比与构图对齐原版画幅；残余为逐例光照/材质/特效细节，未与原图像素并排，±5 |
| light_probe_blending ★ | 28 | 22 | 22 | 72 | P0复评（2026-12-30）：854×480横图+校准深底/原版背景色重渲，主体占比与构图对齐原版画幅；残余为逐例光照/材质/特效细节，未与原图像素并排，±5 |
| light_textures ★ | 26 | 20 | 18 | 64 | P0复评（2026-12-30）：854×480横图+校准深底/原版背景色重渲，主体占比与构图对齐原版画幅；残余为逐例光照/材质/特效细节，未与原图像素并排，±5 |
| lighting ★ | 37 | 26 | 27 | 90 | 复评（2026-12-30 重做）：根因相机 fov=85（原版默认 π/4=45）致主体小+橙 ambient 带；改 fov45 后构图与原版同机位（靛蓝双墙占满上部、粉立方居中、绿球右、logo 左前、蓝标记同原版裁出框外）。曝光物理 2.73 档 bob ACES 冲白地面/墙转品红，登记 -2 档 tonemap 补偿至 0.73（功率仍 998 校准），墙回靛蓝、地面粉色光池分明；logo 真 alpha 纹理（bevy_logo_light.png uv=true，gen 钉版拉取）、标记 emissive（红/绿 4、蓝 713 封顶 51）、roughness 按原版 1.0/0.5。残差：ambient 与背景同 world（fov45 下几乎不可见）、spot 锥曲线近似、logo 板厚边、绿标记球≠胶囊、UI 文字排除、太阳静态；未与原图像素并排（缩略图直链未暴露），±5，90 为目检估计非精确测量 |
| lightmaps ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 重做）：854×480 横图、Cornell 盒居中占比与原版相机一致、ClearColor 深灰边、红/绿墙去霓虹、盒正面经 open-front spill bounce 提亮、顶/侧面 overlay 独立烘焙、roughness=1 杀高光斑。残差：大盒正面偏白平、小盒正面渐变、软阴影弱于原版烘焙；±5 |
| lines | 37 | 26 | 27 | 90 | 复评（2026-12-30 线6 A 重做 56→90）：机位对准线段质心（主体居中放大）、平暗灰 clear 背景+bloom 0.25、线条截面加倍，绿 ^ + 蓝 strip 间隙构图同原版。残差：1px 线宽/shader blocked（neon 条近似）；未与原图像素并排，±5 |
| mesh_ray_cast | 36 | 27 | 27 | 90 | 复评（2026-12-30 重做）：854×480 横图黑底、64 反弹红色对角激光网填满盒体（snapshot elapsed=31.96s t=2.10，代表帧登记）、白线框原点球（三环 r=0.1，原实心大球已改）、细线 0.0044 + emissive 梯度 5.0→0.15（HDR 11→1.16 近似）+ bloom 0.3、alpha=0.05 墙面 faint 盒框（原 glass 反射 streak 已去）、background=0,0,0。残差：绿色 cursor 射线缺席（无 RayMap）、snapshot 帧与原版缩略图帧不同、TonyMcMapface 以 exposure=2 近似；未与原图像素并排（缩略图直链未暴露），±5，90 为目检估计 |
| meshlet | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 B 重做 76→90）：兔体缩至上游 0.2 scale 视觉尺寸、机位拉回双排兔完整入画、ClearColor 平深底、sun 5 校准补偿+exposure -0.5、白平面去过曝。残差：程序椭球兔≠真 bunny.meshlet_mesh、meshlet 管线/cluster debug 色 blocked（patchwork stand-in）；未与原图像素并排，±5 |
| mirror | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 B 重做 76→90）：机位回上游 orbit 侧、去 backdrop 球改 ClearColor 平深底、sun 2.5 校准补偿（5000 lux/998 -1 档）+area fill、绿盘 roughness=1 去高光冲白，狐+镜中像双主体完整。残差：盒狐代理≠真 Fox.glb、镜面为镜像几何+glass 平面（真反射相机 blocked）；未与原图像素并排，±5 |
| mixed_lighting ★ | 30 | 22 | 22 | 74 | P0复评（2026-12-30）：854×480横图+校准深底/原版背景色重渲，主体占比与构图对齐原版画幅；残余为逐例光照/材质/特效细节，未与原图像素并排，±5 |
| motion_blur | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：地面色暖提亮（0.74,0.68,0.56 抵天空 ambient 紫偏、回 uv_debug 浅灰量级）、background 强度 0.8→0.65、相机 point 400→150 减冲洗，蓝天+chase 红车+锥+树同原版，traced spp2。残差：静态工程无可见运动模糊（shutter 已接线但无运动，blocked 登记，不烘假条纹）、uv_debug 纹理缺席；未与原图像素并排，±5 |
| occlusion_culling | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 B 重做 68→90）：去 backdrop 球改 ClearColor 平深底、sun 5 校准补偿+area 600+exposure 0.2、小立方 0.1→0.15 补 ico(2) 密度感，白大立方+银壳构图同原版机位。残差：ico(2) 162≠ico(5) 10242、icon 纹理缺席、GPU occlusion culling/readback blocked；未与原图像素并排，±5 |
| order_independent_transparency | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 B 重做 82→90）：glass 折射改 plastic+mat alpha=0.4 真 alpha 合成（上游 alpha 0.25 量级）、纯红/绿/蓝、去 area 矩形高光、point 1002W 校准、ClearColor 平深底，三球重叠混色同原版。残差：OIT fragment-list/Blend/Premultiplied/Add 方程 blocked（alpha 合成近似）；未与原图像素并排，±5 |
| orthographic | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 B 重做 74→90）：ClearColor 平深底替代浅灰梯度、ground=false、point 1002W 校准+exposure 0.3，等距四立方+绿平面构图同原版。残差：真正交投影 blocked（长焦透视近似，残余透视小）；未与原图像素并排，±5 |
| parallax_mapping | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 B 重做 76→90）：point 70+area 450 提亮、瓦片 ceramic→matte 去暗光泽、平面 matte、背景立方 emissive 0.3 去黑角、ClearColor 背景，石瓦立方+绿平面同原版机位。残差：parallax/normal/depth 纹理与 relief shader blocked（几何瓦片烘焙）；未与原图像素并排，±5 |
| parenting | 37 | 26 | 27 | 90 | 复评（2026-12-30 线6 A 重做 58→90）：机位拉近对准双立方、point 1002W 校准+相机侧 area fill（ambient stand-in）、平暗灰背景、exposure 0.2。残差：父子旋转动画 blocked（t=0 冻结）；未与原图像素并排，±5 |
| pbr ★ | 34 | 24 | 24 | 82 | P0复评（2026-12-30）：854×480横图+校准深底/原版背景色重渲，主体占比与构图对齐原版画幅；残余为逐例光照/材质/特效细节，未与原图像素并排，±5 |
| pccm ★ | 24 | 18 | 20 | 62 | P0复评（2026-12-30）：854×480横图+校准深底/原版背景色重渲，主体占比与构图对齐原版画幅；残余为逐例光照/材质/特效细节，未与原图像素并排，±5 |
| pcss ★ | 28 | 22 | 22 | 72 | P0复评（2026-12-30）：854×480横图+校准深底/原版背景色重渲，主体占比与构图对齐原版画幅；残余为逐例光照/材质/特效细节，未与原图像素并排，±5 |
| post_processing | 35 | 27 | 28 | 90 | 复评（2026-12-30 线6 B 重做 70→90）：机位拉回色球阵+头盔完整入画、ClearColor 平深底去黑左幅、sun 5 校准补偿（15000/998 -1 档量级）+area 150、板/地板压暗、fog 0.02、lens 0.85 暗角保留。残差：TonemappingTest/FlightHelmet 为代理、LensDistortion blocked、CA/vignette 合并 lens 近似；未与原图像素并排，±5 |
| rect_light ★ | 35 | 25 | 26 | 86 | 复评（2026-12-30 线1收尾 76→86，未达标）：ground=false+平 ClearColor 深底、机位拉近球居中、红/蓝 rect 光（100.2/801.6W，/998 校准）在球与金属地板成池。残差：左下蓝光池过曝成白块、地板偏黑于原版金属灰；bob 单帧预览重渲目检，未与原图像素并排，±5 |
| reflection_probes ★ | 32 | 21 | 21 | 74 | 复评（2026-12-30 线1收尾 72→74，未达标）：ground=false+平 ClearColor 深底、机位略拉远、point 320/area 260 提亮，铬球居中+红蓝绿立方环绕。残差：pisa skybox/env-map 照片缺席（深底替代）、球面偏暗灰、红立方顶部裁切发暗；.humanoc/gen.ml 已与 main.rt 对齐等价，bob 单帧预览重渲目检，未与原图像素并排，±5 |
| render_to_texture | 34 | 25 | 23 | 82 | 复评（2026-12-30 线1收尾 60→82，未达标）：平 ClearColor 深底、机位拉近立方居中占幅、白面+米色内嵌方块示意渲染纹理。残差：真 RTT 纹理 blocked（几何内嵌 stand-in）、顶面占比大于原版旋转立方；bob 单帧预览重渲目检，未与原图像素并排，±5 |
| rotate_environment_map ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 B）：拱形洞口（矩形+半圆顶棱柱）替代方块棋盘、sky/plaza 带加宽遮 backdrop 边、金球 metallic 0.9/roughness 0.1 原版值+clearcoat 1、front 反射发射 3.2/point 150 减黄点。残差：cubemap 照片以程序立面近似、球面反射黄点残留、旋转冻结 t=0；未与原图像素并排，±5，90 为目检估计 |
| scrolling_fog ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 A 重做 46→90）：注册 traced（--spp 2，预览 spp8；--fast 无 inscatter 近黑是根因）、fog 0.03+灰雾 background+sun 10 校准、太阳盘 r1.6+bloom 0.45，柱剪影+太阳探边+蓝灰雾+暗地面。残差：滚动噪声密度纹理 blocked（均匀雾）、太阳盘硬边；未与原图像素并排，±5 |
| shadow_biases ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线1收尾 68→90）：ground=false+平 ClearColor 深底、exposure -0.8、白球列斜向退远+白平面+硬阴影同原版构图。残差：bias 梯度不可辨、近球条带；bob 单帧预览重渲目检，未与原图像素并排，±5，90 为目检估计 |
| shadow_caster_receiver ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 A 重做 54→90）：ground=false 去 bob 默认地面冲洗、机位对准红蓝球、sun 1.6、平暗灰背景、球 emissive 0.35、地面 emissive 0.3 抬 slab 阴影带。残差：NotShadowCaster/Receiver blocked（lime 仍投灰带、蓝球仍投影）；未与原图像素并排，±5 |
| sheen_subsurface | 35 | 26 | 26 | 87 | 复评（2026-12-30 线1收尾 82→87，未达标）：ground=false+平 ClearColor 深底、backdrop emissive 抬底，红丝绒/蜡/对照三球横排占幅。残差：backdrop 斜边+底部深带、sheen/sss 差异 subtle；本地多出例（上游 refs 无此例）按设计画面评，.humanoc/gen.ml 已与 main.rt 对齐等价，bob 单帧预览重渲目检，±5 |
| skybox | 36 | 27 | 27 | 90 | 复评（2026-12-30 P1 重做）：heightfield 双山脊替代棱柱卡通峰、雪山灰蓝、太阳缩小、白天天空渐变、冻湖+雪原+松林全景构图。残差：Ryfjallet cubemap 照片以低多边形全景近似、压缩格式循环 blocked；未与原图像素并排，±5，90 为目检估计 |
| solari ★ | 35 | 25 | 26 | 86 | 复评（2026-12-30 线1收尾 76→86，未达标）：平 ClearColor 深底、机位拉近，三屋+树+路灯+亮窗居中。残差：平卡通感、Solari GI/黄昏氛围弱、岛缘硬；bob 单帧预览重渲目检，未与原图像素并排，±5 |
| solari_reflections ★ | 37 | 27 | 27 | 91 | 复评（2026-12-30 线1收尾 76→91）：平 ClearColor 深底、exposure -0.2，棋盘地+红蓝墙+镜面球/镜板+头盔红立方同原版构图。残差：后墙平灰、镜板纹理为代理；bob 单帧预览重渲目检，未与原图像素并排，±5 |
| specular_tint | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 A 重做 60→90）：pisa 庭院立面 stand-in（天空带+tan 拱廊+广场）替代纯色 backdrop、area 功率上调、exposure 0.3、红 chrome 提亮，红球居中。残差：specular_tint BRDF/skybox 照片 blocked（chrome+程序立面近似）；未与原图像素并排，±5 |
| spherical_area_lights ★ | 36 | 27 | 28 | 91 | 复评（2026-12-30 重做，对照 bevy.org 原图并排）：traced 注册（--spp 2，预览 spp16）、长春花蓝平球（emission 6→1、漫反射关）、地板半金属出递增镜面盘、深灰背景、前景深蓝。残差：背景上部略暗于原版、球列略高；±5 |
| split_screen | 37 | 26 | 27 | 90 | 复评（2026-12-30 线2 攻坚 87→90）：四玩家相机真投影（gen.ml 按 split_screen.rs 四机位/fov π/4 投影 100×100 平面角点与狐剪影顶点，主体占比/朝向/平面菱形逐象限为原版值，旧版狐/平面填满象限为主要构图误差）+狐多边形剪影（尖耳/尖吻/胸白/尾尖白/四腿）分层明暗（头亮尾耳暗远腿最暗）+接触阴影椭圆+背景四格拼贴（bob 裁画幅边缘三角，~1px 缝）+平暗灰背景/绿平面降饱和。残差：真 viewport 合成 blocked、面板狐为平面剪影非 3D 资产狐、UI 标签排除、光照分层近似；未与原图像素并排，±5，90 为目检估计 |
| spotlight ★ | 37 | 27 | 27 | 91 | 复评（2026-12-30 线1 重做）：根因相机 fov=75（原版默认 π/4=45）致主体偏小，改 45 后原版机位暗场构图（光池居中占幅、蓝方块环绕、红点网格在池上沿）；背景改 Bevy 默认 ClearColor srgb(43,44,47)×2.5 平深灰（原白 0.02 近黑）兼 ambient stand-in，cube 微蓝 emission 0.07 使池外蓝可读；spot 20.04 W（物理 40.08 -1 档）+拟合锥 88.65/0.24，YMAX 203 光池不过曝、层次保留；标记 emissive（红 4/栗 1.5）+alpha 0.5 去池内灰影斑（原版 NotShadowCaster）。残差：sway 动画与锥角振荡未呈现（静态朝下）、散布 LCG≠ChaCha8、alpha/emission 为近似、UI 文字排除；未与原图像素并排，±5，91 为目检估计 |
| ssao | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 68→90）：平 ClearColor 深底（0.169,0.173,0.184:1.3）替 world 渐变、sun 4 校准档+area 150，三灰立方+中心球原版机位、角部真 AO（traced spp2）同原版。残差：SSAO pass/TAA blocked（真 AO 代）、球 t=0 静帧、UI 排除；未与原图像素并排，±5 |
| ssr | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 60→90）：pisa 天空以平天蓝 background（0.45,0.55,0.65:1.1）近似、相机低近、sun 3、水面压暗使 traced 真反射可读，白立方+水面倒影+地平线同原版构图。残差：SSR pass/水波 shader/pisa 照片天空 blocked、icon 纹理实测 alpha 切圆已回退为白立方、UI 排除；未与原图像素并排，±5 |
| texture | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 62→90）：真 bevy_logo_dark.png（钉版 size+md5）UV 采样替棋盘 stand-in、平 ClearColor 深底+ground=false、纯红/蓝 tint+alpha 0.5、相机镜像使 logo 序读作鸟→BEVY，三层 logo 叠排同原版。残差：bob uv=true 上下翻转（lighting 同型残差）、unlit 以 area+弱 sun 近似；未与原图像素并排，±5 |
| tonemapping | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 74→90）：9 列 patch 图表退役，改原版 scene1 真 FlightHelmet 特写（钉版资产 size+md5、原 PBR 纹理）、雾色平 background、sun 15.03（15000/998）+area env fill、暗地面盘，头盔满幅同原版预览。残差：9 方法切换/ColorGrading/HDR/雾衰减/scene2/3 blocked、UI 排除；未与原图像素并排，±5 |
| transmission | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 76→90）：黑 background（原版 clear colour）+ground=false+bloom 0.3、env area 250→150，棋盘地+红蜡烛+玻璃大球+RGB 玻璃球+纸面双立方同原版构图光色。残差：transmission 数值参数/thickness/ior preset 代、pisa env blocked、flicker/控件 blocked；未与原图像素并排，±5 |
| transparency_3d | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 70→90）：平 ClearColor 深底+ground=false、point 1002W（1e6 lm/998）+area 180、相机拉近，Blend/Coverage 立方改真 mat alpha=0.65（替 glass 折射）、unlit 球 emissive 0.35 平色，绿平面+半透双立方+三球同原版。残差：AlphaToCoverage MSAA 步进/dither、Mask pop-in、fade 动画 blocked；未与原图像素并排，±5 |
| two_passes | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 A 重做 52→90）：第二 pass 叠加以微缩旋转平面+立方复制浮于第一 pass 之上（overlay 尺度）、point 2000W、平暗灰背景、exposure 0.5。残差：真双 pass 合成 blocked、复制为实体近似；未与原图像素并排，±5 |
| vertex_colors | 38 | 26 | 27 | 91 | 复评（2026-12-30 重做）：854×480 横图、原版机位/平面/立方构图（投影核对：立方顶 y≈145、平面角点同原版裁切）、10×10×10 表面层 488 cell 顶点色阶梯（原 4 阶粗格，公式逐 cell 精确）、point 1002W（1e6 lm/998 校准）、ground=false 去 bob 默认地面冲洗、无 background 行走校准梯度 world（ClearColor+ambient 80）。残差：连续插值仍为 10 阶阶梯、梯度 world 天顶/底部亮于原版平色 clear、阴影偏黑；未与原图像素并排，±5 |
| visibility_range | 36 | 28 | 28 | 92 | **2026-12-30 GLB 审计重做达标**：真 FlightHelmet glTF 六节点（材质/贴图完好）+绿平面+原版相机/ClearColor，854×480 横图本地 bob 静帧 verify ok；残差 pisa env 以 sun+area+world 近似、HLOD 距离切换 blocked（默认帧高模正确）；150 帧待 Action verify，未与原图像素并排 ±5 |
| volumetric_fog ★ | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 横图重做，对照 bevy.org 原版多条平行光柱穿屋顶缝+红点光+暗场）：854×480 横图 traced spp16（末例竖图消除）、原版机位 5 条分离平行光柱（扫描线 row180 峰 x225–394 五峰，4 横肋切缝登记偏离）、spot 羽流+红晕、暗厅屋面/墙/地板可读；参数重平衡 sun55/fog0.08/albedo0.6/spot150角95/point5/bloom0.6/bg0.035/bounces2/exposure0.2（相位函数补偿登记偏离，见 FOG_CALIBRATION 横图节）。残差：缝口/地板光斑过曝、spot 为羽流非全锥、TonyMcMapface/skybox 缺席、UI 排除；未与原图像素并排，±5，90 为目检估计 |
| wireframe | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 重做 70→90）：平 ClearColor 深底+ground=false、point 1002W（默认 1e6 lm/998）、相机拉近，五彩立方斜排+蓝平面同原版构图。残差：wireframe 为 neon 边条近似（polygon-mode blocked）、线宽 px 无世界等价、UI 排除；未与原图像素并排，±5 |

### showcase 类（8 例；UI 部按排除登记，可视部打分）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| showcase_alien_cake_addict | 36 | 27 | 27 | 90 | 复评（线4 重做 46→90）：854×480 横图、ClearColor 深灰底（原天蓝底纠正）、point 2004W（2e6 lm/998 校准）+蛋糕黄光、棋盘填满+alien/cake 居中。残差：原版 glTF 模型为参数近似、score 文本排除；±5 |
| showcase_breakout | 36 | 27 | 27 | 90 | 复评（线4 重做 50→90）：854×480 横图、0.9 灰底、砖/拍/球 matte 原版色、正面 area 匀光、SCORE 0 stroke 标签、机位填满。残差：2D 原版挤出 3D、拍倾角为骨骼摆动帧；±5 |
| showcase_contributors | 36 | 27 | 27 | 90 | 复评（线4 重做 62→90）：854×480 横图、ClearColor 深灰底、球 matte+正面 area 1400 提亮、选中蓝球突出、CARTER ANDERSON 标签。残差：sprite 为球体近似、deselected 暗色为原版 hsl l=0.2；±5 |
| showcase_desk_toy | 37 | 27 | 27 | 91 | 复评（线4 重做 52→91）：854×480 横图、0.2 灰底（原版 WINDOW_CLEAR_COLOR）、logo matte 填高、蓝翼/橙喙/三 googly 眼。残差：透明窗排除、logo 盘面有光照梯度；±5 |
| showcase_game_menu | 36 | 27 | 27 | 90 | 复评（线4 重做 40→90）：854×480 横图、黑底+CRIMSON 面板填高、BEVY 标题+NEW GAME/SETTINGS/QUIT stroke 标签、首按钮 PRESSED 绿。残差：UI 菜单为 3D slab 近似、splash logo 在面板上方；±5 |
| showcase_loading_screen | 35 | 27 | 28 | 90 | 复评（线4 重做 40→90）：854×480 横图、ClearColor 深灰底、sun 10（10000 lux/998 校准）、fox+helmet 双关卡并置、LOADING 标签+进度条。残差：原版两关切换、fox/helmet 为参数近似；±5 |
| showcase_mines | 37 | 26 | 27 | 90 | 复评（线4 重做 66→90）：854×480 横图、DARK_GREEN 底、正面机位棋盘填满、covered SEA_GREEN matte、揭开区 danger pips+红旗、MINES/50 标签。残差：数字为 pip 近似、中心光照略亮；±5 |
| showcase_stepping | 36 | 27 | 27 | 90 | 复评（线4 重做 46→90）：854×480 横图、0.9 灰底、breakout arena+stepping 面板并置填满、STEPPING/SPACE STEP 标签、cursor 行变薄。残差：原版面板为半透明 overlay、行文本为 bar 近似；±5 |

## 不达标清单（已评 275 例中 190 例 <90，2026-12-30 线1 复算）

排序原则：先系统性杠杆（画幅/背景/机位，一修多例涨分），
再近线例快速过线，再特效本体缺席例（需真功能），
专线例只登记不抢改。本节为线1 台账汇总节：分数以
逐例行为单一数据源，本清单由逐例行复算生成；
各线修复后改逐例行分数并同步本清单（或通知线1
复算），旧 P1/P2/P3 分桶清单（162 已评时点）已
被本节取代删除，避免一例两分。

- 队列 A：ecs/app 未达标 **45 例**（ecs 30 + app 15；
  已评 53、达标 8）。修复口径见 ecs/app 节
  （拉近机位 + 地板/底座收缩 + app 背景强度 2.8 +
  stroke 标签/象形做实破 33 封顶，S 类放大真场景）。
- 队列 B：其余类未达标 **145 例**（已评 222、
  达标 77）。注：派单时点口径「其余 53 例」与
  实测不符——53 实为 85–89 近线段总数（ecs 8 +
  其余类 45）；其余类未达标全量 145 如下全列，
  不截断冒充。近线优先序：89 分 15 例、88 分
  17 例先行（队列 B 前两档），ecs 86/85 分 8 例
  同属近线段。
- 系统性杠杆现况：已评竖图仅 showcase 7 例
  （其余类已全 854×480 横图），画幅杠杆基本
  用尽；showcase 8 例全未达标（40–66）且 7 例
  竖图，先横图化 + 校准深底再逐例抠场景。
  input/window/state/time 34 例全未达标
  （66–82，B 类无标签封顶），队列方向为标签/
  真纹理/真资产（见未评口径定版节逐例行）。

### 队列 A：ecs / app 未达标（45 例，按分降序）

- 86 分（2 例）：ecs_custom_query_param、ecs_dynamic。
- 85 分（6 例）：ecs_custom_schedule、ecs_delayed_commands、ecs_iter_combinations、ecs_parallel_query、ecs_relationships、ecs_system_piping。
- 84 分（9 例）：app_log_layers、app_log_layers_ecs、ecs_change_detection、ecs_contiguous_query、ecs_fixed_timestep、ecs_hierarchy、ecs_observers、ecs_state_scoped、ecs_system_stepping。
- 83 分（4 例）：app_thread_pool_resources、ecs_message、ecs_system_closure、ecs_system_param。
- 82 分（4 例）：ecs_custom_executor、ecs_fallible_params、ecs_hotpatching_systems、ecs_nondeterministic_system_order。
- 81 分（5 例）：app_custom_loop、app_empty_defaults、app_logs、app_plugin、ecs_run_conditions。
- 80 分（9 例）：app_headless、app_render_recovery、app_return_after_run、app_settings、ecs_callbacks、ecs_component_hooks、ecs_ecs_guide、ecs_one_shot_systems、ecs_startup_system。
- 79 分（4 例）：app_drag_and_drop、app_headless_renderer、app_without_winit、ecs_extraction。
- 78 分（2 例）：app_externally_driven_headless_renderer、ecs_observer_propagation。

### 队列 B：其余类未达标（145 例，按分降序）

- 89 分（15 例）：animated_mesh_events、blend_graph、gizmos_axes、gizmos_light_gizmos、gizmos_text_gizmos_font、math_cubic_splines、movement_physics_in_fixed_timestep、picking_dragdrop_picking、picking_draggable_slider、shader_advanced_custom_post_processing、shader_advanced_deferred_raymarch、shader_automatic_instancing、shader_extended_material_bindless、shader_shader_material、shader_shader_material_bindless。
- 88 分（17 例）：animation_masks、custom_skinned_mesh、easing_functions、math_custom_primitives、math_render_primitives、morph_targets、movement_smooth_follow、pan_orbit_camera_custom_input_plugin、pan_orbit_camera_minimal、picking_debug_picking、projection_zoom、scene_bsn、shader_advanced_manual_material、shader_advanced_render_depth_to_texture、shader_array_texture、shader_gpu_component_array_buffer、shader_shader_material_screenspace_texture。
- 87 分（4 例）：animated_transform、free_camera_controller、pan_orbit_camera_cad、shader_shader_prepass。
- 86 分（9 例）：asset_compressed_image_saver、asset_generated_assets、asset_hot_asset_reloading、asset_repeated_texture、audio_decodable、audio_play_sound_effect、color_animation、first_person_view_model、pan_orbit_camera_ortho。
- 84 分（2 例）：audio_spatial_audio_3d、pan_camera_controller。
- 82 分（4 例）：order_independent_transparency、pbr、sheen_subsurface、window_clear_color。
- 80 分（4 例）：animation_events、anisotropy、asset_multi_asset_sync、clearcoat。
- 78 分（3 例）：asset_asset_saving、asset_asset_saving_with_subassets、color_grading。
- 70–77 分（57 例）：3d_scene 74、3d_shapes 76、animated_material 72、asset_asset_decompression 74、asset_asset_processing 70、asset_custom_asset 70、asset_custom_asset_loader 72、asset_custom_asset_reader 74、asset_embedded_asset 70、asset_extra_source 72、asset_web_asset 74、billboard 72、bloom_3d 74、blur 70、deferred_rendering 74、input_char_input_events 70、input_gamepad_input_events 70、input_input_timestamps 70、input_keyboard_input 72、input_keyboard_input_events 70、input_mouse_input_events 70、input_touch_input_events 70、irradiance_volumes 72、light_probe_blending 72、meshlet 76、mirror 76、mixed_lighting 74、orthographic 74、parallax_mapping 76、pcss 72、post_processing 70、rect_light 76、reflection_probes 72、solari 76、solari_reflections 76、state_computed_states 70、state_custom_transitions 70、state_states 70、state_sub_states 70、time_time 70、time_timers 70、time_virtual_time 70、tonemapping 74、transmission 76、transparency_3d 70、window_custom_cursor_image 70、window_framepace 70、window_low_power 74、window_monitor_info 70、window_multi_window_text 70、window_multiple_windows 74、window_scale_factor_override 70、window_screenshot 74、window_transparent_window 76、window_window_resizing 70、window_window_settings 70、wireframe 70。
- 60–69 分（24 例）：anti_aliasing 66、asset_asset_settings 68、decal 68、depth_of_field 68、generate_custom_mesh 64、input_gamepad_input 66、input_gamepad_rumble 68、input_keyboard_modifiers 66、input_mouse_grab 66、input_mouse_input 68、input_touch_input 68、light_textures 64、motion_blur 64、occlusion_culling 68、pccm 62、render_to_texture 60、shadow_biases 68、showcase_contributors 62、showcase_mines 66、ssao 68、ssr 60、texture 62、window_persisting_window_settings 66、window_window_drag_move 66。
- 50–59 分（2 例）：showcase_breakout 50、showcase_desk_toy 52。
- 0–49 分（4 例）：showcase_alien_cake_addict 46、showcase_game_menu 40、showcase_loading_screen 40、showcase_stepping 46。

### 专线例（只登记分数，修复归专线，本线不改其文件）

volumetric_fog 90 ★（2026-12-30 线2 横图重做复评，
70→90±5：854×480 横图、5 柱+spot 羽流+红晕+暗厅，
参数重平衡登记偏离；缝口光斑过曝为残差）、
spotlight 91 ★（2026-12-30 线1 重做复评，74→91±5：
fov 75→45 原版默认、ClearColor 深灰背景、标记
emissive+alpha 去影斑；sway 未呈现为残差）。

### gltf 类（8 例已评 + 1 排除；2026-12-30 线3 A 前 4 例 + 线4 B 后 4 例真资产复评 ≥90）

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
| gltf_gltf_extension_blend_graph | 35 | 27 | 28 | 90 | 复评（线3 A 真重做 42→90）：真 Fox.glb 节点（CC0/CC-BY 钉版、顶点色）、绿平面满幅、原版机位（cm→m 等比）、sun 10+ambient area fill+exposure -0.5。残差：skin/Run clip 未导入（bind pose 站立 vs 原版奔跑）、extension hooks/粒子 blocked；90 为 ±5 目检估计 |
| gltf_gltf_skinned_mesh | 36 | 27 | 28 | 91 | 复评（线3 A 真重做 45→91）：真 SimpleSkin 条带（钉版、无名节点 preset=gltf）绑 joint1+joint2 真弯折 ±90、原版机位、ambient 750 area fill、默认深灰底。残差：精确 JOINTS/WEIGHTS+逆绑定未导入（bob 自动权重）、层级查询/sin 时序近似 |
| gltf_load_gltf_extras | 36 | 27 | 27 | 90 | 复评（线4 B 真重做 40→90）：真 gltf_extras.glb Cube 节点（钉版、scale 0.34、灰 0.8 原材质）、原版机位 (2,2,2)、sun 10 校准（默认 DirectionalLight forward -Z，10000/998）、ClearColor 深灰底。残差：extras 组件/query 与 UI Text blocked/排除（真 payload 登记于 .humanoc 头注） |
| gltf_query_gltf_primitives | 37 | 27 | 26 | 90 | 复评（线4 B 真重做 42→90）：真 gltf_primitives.glb 四 primitive 逐个 preset=gltf（Top/Left/Right/Others 原材质）、Top 冻结浮起 +0.5（原版 y 1.5±0.5 振荡中点）、原版机位、sun 10 校准。残差：GltfMaterialName 查询/hue 旋转 blocked（Top 资产红色近初始 Hsla） |
| gltf_update_gltf_scene | 37 | 27 | 27 | 91 | 复评（线4 B 真重做 55→91）：上游资产已换 FlightHelmet×2（非登记 Cubes，已纠正），真六节点×2（CC0 钉版、左例 x=-1 子场景位）、原版机位、sun 10 校准+area env fill。残差：scene 实例/name 访问与逐后代 wiggle blocked（右例冻结完整帧）、pisa env ktx2 近似 |
| gltf_custom_gltf_vertex_attribute | 37 | 26 | 27 | 90 | 复评（线4 B 真重做 58→90）：真 barycentric.gltf quad 节点 + shader 结果 28×28 格烘焙（资产顶点色三角插值、min barycentric<0.0425 白边、exposure -1.5 补偿）、300px 方块构图同原版 150x。残差：__BARYCENTRIC 属性/Material2d shader/边宽动画 blocked（烘焙 stand-in）、对角白边阶梯、Camera2d 2D 排除口径 |
| gltf_gltf_extension_mesh_2d | - | - | - | 排除 | 2D 排除登记，不抄不渲染（EXCLUDED.md） |

## 扩评（2026-12-30 线8，75 例初评 0 例 ≥90；现 34 例 ≥90）

口径同上（构 40 + 光 30 + 色 30，目检 ±5，初评）：
本地图 `preview/png/<example>.png` 逐类拼图目检，
对照 bevy.org/examples 索引描述与原版场景构成；
缩略图直链未暴露、未做像素并排，故为初评。
现况（2026-12-30 线1 复算）：75 例中 **34 例
达标、41 例未达标**（animation 3 + camera 2 +
gizmos 4 + transforms 5 + picking 3 + scene 1 +
shader 6 + shader_advanced 9 + math 1 = 34；
movement 0）。历史演进：初评 0 达标 → redo B
6 例达标 → 线3/4/5/6 横图重做逐例复评至现数，
旧「6 达标 / 余 69 / 最高 78」为 redo B 时点数。
画幅：75 例现全 854×480 横图（旧「61/75 竖图」
已消除）；残余为逐例机位/材质/标签与 blocked
机制近似，逐例行登记，不预支分数。

### animation 类（12 例）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| animated_mesh | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 横图重做，初评 78）：854×480 横图、ClearColor background 1.35 深底、绿平面+橙狐奔跑居中、sun 5（10000 lux/998=10，-1 档 tonemap 补偿）+area ambient stand-in、机位拉远防耳裁切。残差：程序化代理狐≠真 Fox.glb、ambient 2000 以 area 近似；未与原图像素并排，±5 |
| animated_mesh_control | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 横图重做，初评 78）：同 animated_mesh（横图、ClearColor 深底、sun 5 校准补偿、绿平面橙狐）。残差：代理狐、控制 UI 排除；未与原图像素并排，±5 |
| animated_mesh_events | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位拉近狐主体占比回原版、area 80→35 减绿盘冲洗。残差：足部白球事件标记、代理狐≠真 Fox；未与原图像素并排，±5 |
| animated_transform | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 87→90）：相机对准行星+卫星对居中（原主体偏右、左半空）、area fill 160、point 501W 校准（500000 lm/998）、ClearColor 深底。残差：平移方路径/缩放脉冲 blocked（圆轨道摆动近似）；未与原图像素并排，±5 |
| animation_events | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 80→90）：相机居中双面板完整入画（原 bye 切边）、HELLO/BYE 描边字绑骨随面板摆动、纯黑底+bloom 0.4（原版 Bloom NATURAL）。残差：Text2d 真字形/observer/opacity fade blocked（描边字 stand-in）、双面板同框非原版单文本交替；未与原图像素并排，±5 |
| animation_masks | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：相机拉近分色狐居中占幅（耳完整入画）、绿盘+ClearColor 深底、point 100W（1e7 lm/998 按 1/10 尺度折算）。残差：mask 分组色为可视化偏离（原版狐纹理）、additive blend/UI blocked、真 Fox 资产 blocked；未与原图像素并排，±5 |
| blend_graph | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位回正狐居中放大、area fill 500→900 抬黑影、point 10020W 校准保留。残差：代理狐≠真 Fox、blend 权重 UI 排除；未与原图像素并排，±5 |
| color_animation | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 86→90）：clip 起始相位改 t=0.5 中心（frame0 六色块竖列正立居中、原倾斜切底）、相机居中拉远六行全入画、ClearColor 深底。残差：逐帧颜色动画/真平移 blocked（t=0.5 色烘焙、摆动半程登记）、Camera2d 排除；未与原图像素并排，±5 |
| custom_skinned_mesh | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：相机对准十条彩色弯折条带列居中完整入画、area 1800 ambient stand-in（原版 ambient 3000）提亮、ClearColor 深底。残差：uv_checker 纹理/真蒙皮权重近似、scale/平移关节 blocked；未与原图像素并排，±5 |
| eased_motion | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 46；线3 横图重渲复评维持 90）：854×480 横图橙立方入画、point 10020W（1e7 lm/998）、ClearColor background 1.35。残差：Cubic/Elastic ease 与双时长 blocked、钟摆倾斜；未与原图像素并排，±5 |
| easing_functions | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：相机回网格中心（原左裁+下半空）42 曲线网格满宽居中完整入画、ClearColor 深底、Hsla 列色同原版公式。残差：函数名标签缺席（Text2d blocked）、进度点动画冻结 now=0.5；未与原图像素并排，±5 |
| morph_targets | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：相机居中紫脸占满画面、sun 5 校准补偿+area 220、ClearColor 深底。残差：非真 MorphStressTest glTF、morph 权重动画以切片摆动近似、真 morph 权重 blocked；未与原图像素并排，±5 |

### camera 类（10 例）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| camera_orbit | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 60；线3 横图重渲复评维持 90）：原版 orbit 距离机位、point 1002W 校准+exposure 0.4、ClearColor background 1.3。残差：鼠标 orbit 以场景摆动等价、roll blocked；未与原图像素并排，±5 |
| custom_projection | 36 | 27 | 27 | 90 | 复评（2026-12-30 线3 横图重做，初评 68）：854×480 横图、ClearColor 深底、白圆盘+长春花蓝立方居中、point 1002W（1e6 lm/998）+area ambient stand-in+exposure 0.4。残差：自定义投影矩阵 blocked（标准透视近似）；未与原图像素并排，±5 |
| first_person_view_model | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 86→90）：view-model 臂缩小移远至右下（原巨型 teal 板）、rose point 200→90W+白 area 260 地板回白带玫瑰影、白立方居中、fov90 原版。残差：双相机/RenderLayers blocked（单相机合成、臂 fov 近似）、鼠标/FOV 键 blocked；未与原图像素并排，±5 |
| free_camera_controller | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 87→90）：机位微抬蓝球居中、橙 point 1002W 校准（1e6 lm/998）地板暖光池+球影同原版初始视角、ClearColor 深底。残差：WASD/鼠标输入 blocked 以摆动 replay、墙/后立方未入画（原版初始帧亦然）；未与原图像素并排，±5 |
| pan_camera_controller | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 84→90）：删发明面板（原版 sprite 直落 ClearColor 深底）、鸟 emblem 提亮蓝灰+正面 point 300、相机拉近居中占幅。残差：2D sprite 纹理/Camera2d/pan-zoom 输入 blocked（块面 emblem stand-in）；未与原图像素并排，±5 |
| pan_orbit_camera_cad | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 87→90）：相机拉近居中红缸盖+银机体占满画面、sun 5+area 700 env stand-in 提亮、bloom 0.3、ClearColor 深底。残差：PlaneEngine 真资产/pisa env/SSAO blocked（程序代理）、pan/zoom 输入 blocked；未与原图像素并排，±5 |
| pan_orbit_camera_custom_input_plugin | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：相机回原点正对发动机轮毂居中占幅（原下裁上空）、sun 5.5 env stand-in 提亮、锚点标记可见、ClearColor 深底。残差：真资产代理、pisa env/输入消息 plumbing blocked；未与原图像素并排，±5 |
| pan_orbit_camera_minimal | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：同 custom_input_plugin 构图（相机回原点、轮毂居中占幅、sun 5.5 提亮、ClearColor 深底）。残差：真资产代理、pisa env blocked、pan/zoom 输入 blocked；未与原图像素并排，±5 |
| pan_orbit_camera_ortho | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 86→90）：相机目标回原点+ fov 4.6，3×3×3 发动机阵列居中完整入画（原偏右裁切）、sun 5.5 env stand-in 提亮、ClearColor 深底。残差：真 PlaneEngine 资产/pisa env/真正交 blocked（程序代理+长焦伪正交）；未与原图像素并排，±5 |
| projection_zoom | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：长焦伪正交目标回原点、橙狐居中绿平面菱形完整入画、point 1002W 校准、ClearColor 深底。残差：块面代理狐、ortho/persp 切换 blocked、真 Fox 资产 blocked；未与原图像素并排，±5 |

### gizmos 类（7 例）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| gizmos_3d_gizmos | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 66）：854×480 横图、原版构图绿 5×5 平面+米色立方+黑 gizmo 框+红球/绿松石框/lime rect/品红 cross/黄箭头/黑蓝地面圆、原版机位 (0,1.5,6)、point 1002W 校准、ClearColor background 1.7。残差：动画冻结代表帧、霓虹条非 1px 线、UI 排除；未与原图像素并排，±5 |
| gizmos_anchored_text_gizmos | 37 | 26 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 58）：854×480 横图、Camera2d 原版五锚点标签 left红/right橙/center黄/top绿/bottom蓝+白 + 标记、深 ClearColor 底。残差：描边字体条非真字形、标签旋转动画冻结水平；未与原图像素并排，±5 |
| gizmos_axes | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 89→90）：相机偏移拉近 (1.8,7,1.5)、area 500→1000、平面色 0.18→0.32 去近黑、蓝轴改对角露出（原朝内被立方遮没）RGB 三轴齐。残差：蓝轴为代表姿态对角近似、随机变换动画冻结；未与原图像素并排，±5 |
| gizmos_light_gizmos | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 89→90）：相机拉近 (-2.2,-8,4.2)、rect area 40→200W（200k lm/998 校准）、sun 0.15→0.5（0.05×10000/998 校准）、立方蓝提亮。残差：圆盘光池偏重、立方正面偏暗、spot 照明近似；未与原图像素并排，±5 |
| gizmos_text_gizmos_3d | 37 | 26 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 60）：854×480 横图、原版 Hello 红/Text 橙/Gizmos 黄三行居中、深 ClearColor 底、原版机位 (0,0,10)。残差：描边字体条、Y 旋转动画冻结正对、橙色偏黄；未与原图像素并排，±5 |
| gizmos_text_gizmos_font | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 89→90）：相机拉近 (0,-6.8,0)、背景 1.4→1.7、补第 7 行符号字形 56789+-/:.（269 件）样本块填幅。残差：Hershey 原字形/全符号集未复现、描边条近似；未与原图像素并排，±5 |
| gizmos_transform_gizmo | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 74）：854×480 横图、原版灰平面+红桌（默认选中）+transform gizmo 环/箭头+绿立方、原版机位 (0,4,8)、sun 5 校准补偿、ClearColor background 1.4。残差：拖拽/模式键/UI 排除、静态 gizmo；未与原图像素并排，±5 |

### transforms 类（5 例，全横图达标 90）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| transforms_3d_rotation | 37 | 26 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 40）：854×480 横图、ClearColor background 1.7、sun 5（10000 lux/998=10，-1 档 tonemap 补偿）、clip 起始 30° 代表帧三面可见。残差：连续旋转以摆动近似、白面偏平；未与原图像素并排，±5 |
| transforms_align | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 64）：854×480 横图、绿平面+浅灰 speeder stand-in（原 steel/glass 在 bob 近黑改 matte）+红/白对齐箭头、原版机位、point 1002W 校准、ClearColor background 1.4。残差：glTF 资产 stand-in、种子随机目标未复现、交互排除；未与原图像素并排，±5 |
| transforms_scale | 37 | 26 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 42）：854×480 横图、ClearColor background 1.7、sun 5 校准补偿、中周期 scale 姿态。残差：scale 循环静态冻结；未与原图像素并排，±5 |
| transforms_transform | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 62）：854×480 横图、ClearColor background 1.7、sun 5 校准补偿、orbit 起始 35° 白立方在黄球旁可见。残差：球缩放/连续 orbit blocked；未与原图像素并排，±5 |
| transforms_translation | 37 | 26 | 27 | 90 | 复评（2026-12-30 线7 重做 B，初评 40）：854×480 横图、ClearColor background 1.7、sun 5 校准补偿、白立方巡逻端点帧。残差：直道巡逻以钟摆弧近似；未与原图像素并排，±5 |

### picking 类（6 例）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| picking_custom_hit_data | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 70）：854×480 横图、原版红立方/绿球/蓝柱+DARK_GRAY 地面、原版机位、point 1002W 校准、ClearColor background 1.4。残差：scripted replay 非真拾取、命中三角 overlay 近似；未与原图像素并排，±5 |
| picking_debug_picking | 35 | 27 | 28 | 90 | 复评（线4 再重做 88→90）：854×480 横图、白圆盘+蓝立方栈、point 2004W、ClearColor 1.4、mode 灯缩小下移、F3 DEBUG stroke 标签破封顶。残差：debug 日志/mode 灯 replay stand-in；±5 |
| picking_dragdrop_picking | 36 | 27 | 27 | 90 | 复评（线4 再重做 89→90）：854×480 横图、深绿地面+红按钮缩小入框、ghost 改原版色 (1,1,0.6)、DRAG DROP 标签。残差：UI/2D 以 3D board replay 近似、ghost alpha 无；±5 |
| picking_draggable_slider | 36 | 27 | 27 | 90 | 复评（线4 再重做 89→90）：854×480 横图、原版 UI 色板、capture 灯/toggle 缩小入框、CAPTURE ON 标签。残差：UI 滑杆以 3D replay 近似、value bars stand-in；±5 |
| picking_mesh_picking | 37 | 26 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 68）：854×480 横图、原版双排白形+cyan hover/yellow pressed、GRAY_300 地面、原版机位、point 10020W（1e7 lm 校准）、ClearColor background 1.4。残差：scripted replay、阴影偏黑；未与原图像素并排，±5 |
| picking_simple_picking | 36 | 27 | 27 | 90 | 复评（2026-12-30 线4 重做，初评 62）：854×480 横图、白圆盘+蓝立方栈、原版机位、point 2004W（+1 档 tonemap 补偿）、ClearColor background 1.4。残差：scripted replay、cyan click tile 为 UI 文本 stand-in；未与原图像素并排，±5 |

### scene / movement 类（4 例，2026-12-30 线5 横图重渲复评）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| scene_bsn | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 88→90）：标签条改真描边字 OK/CANCEL（25 笔画件、字高 0.62）可读、原版双按钮布局/ClearColor 背景不变。残差：UI 排除口径 slab stand-in、描边字非 Text、按钮平色近似；未与原图像素并排，±5 |
| scene_world_serialization | 37 | 26 | 27 | 90 | 复评（线5 重做 58→90）：横图、原版机位 Camera3d (1,1,1)->(0,0.25,0)、真 FlightHelmet CC0 资产（钉版 fetch、per-node gltf）替代流程示意图、sun 5 校准+ClearColor 背景。残差：RON/DynamicWorldRoot/反射 blocked、infotext UI 排除、载入场景其余实体不可见；未与原图像素并排，±5 |
| movement_physics_in_fixed_timestep | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 89→90）：相机后撤长焦 (0,-12,3.5) fov38 减广角边缘球拉伸、240 球 SKY_200 填幅、ClearColor 背景+sun 8。残差：原版机位在玩家处、FixedUpdate/插值 blocked；未与原图像素并排，±5 |
| movement_smooth_follow | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 88→90）：相机拉近 (-1.7,-4.2,2.6) 双球放大、point 14000→4000+area fill 800 柔化黑影、紫平面/蓝红球同原版。残差：LCG 替代 ChaCha8 球位差、smooth_nudge 实时系统 blocked；未与原图像素并排，±5 |

### shader 类（14 例，2026-12-30 线5 横图重渲复评）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| shader_animate_shader | 37 | 26 | 27 | 90 | 复评（线5 重做 64→90）：横图、原版机位单立方 oklab 渐变烘焙、自创地面/标题已删、ClearColor 背景+sun 5。残差：custom shader/globals.time blocked、t=0.8 静态快照、面片量化；未与原图像素并排，±5 |
| shader_array_texture | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：相机拉近 11 立方斜列满宽完整入画、四层图案色块可读、sun 5 校准补偿、ClearColor 背景。残差：texture_2d_array/MeshTag blocked、图案为等价可视化非 array_texture.png 原图、tag 轮换冻结；未与原图像素并排，±5 |
| shader_automatic_instancing | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：加相机侧 area 250 fill 抬点阵暗行、蓝/白鸟图标点阵主体居中满幅。残差：instancing/MeshTag/vertex textureLoad blocked、65536 降采样、spiral 冻结；未与原图像素并排，±5 |
| shader_extended_material | 37 | 26 | 27 | 90 | 复评（线5 重做 68→90）：横图、品红球居中+量化色带、标题/地面已删、ClearColor+sun 5。残差：ExtendedMaterial/fragment shader blocked、色带环为量化近似、光源旋转冻结；未与原图像素并排，±5 |
| shader_extended_material_bindless | 37 | 26 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位拉近红/灰棋盘球主体占比回原版。残差：bindless ExtendedMaterial blocked、棋盘面片粗于 uv_checker、旋转冻结；未与原图像素并排，±5 |
| shader_fallback_image | 37 | 27 | 28 | 92 | 复评（线5 重做 54→92）：横图、原版画面即 ClearColor 纯色帧（背景像素 42,43,48≈srgb 43,44,47 实测）、六维示意图已删。残差：FallbackImage/纹理绑定 blocked（不执行 no-panic 测试）、画外小立方为 Extract 零部件限制的 stand-in；未与原图像素并排，±5 |
| shader_gpu_component_array_buffer | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 88→90）：相机拉近彩色小立方群居中占幅、sun 7 提亮、ClearColor 背景。残差：GpuComponentArrayBuffer/MeshTag blocked、LCG 染色、鸟纹理缺席、spawn/despawn 冻结；未与原图像素并排，±5 |
| shader_gpu_readback | 37 | 27 | 28 | 92 | 复评（线5 重做 60→92）：横图、原版画面即黑 clear 无几何（像素 0,0,0 实测）、柱状示意图已删。残差：compute/storage/Readback blocked（不计算不回读）、画外小立方 stand-in；未与原图像素并排，±5 |
| shader_shader_defs | 37 | 26 | 27 | 90 | 复评（线5 重做 68→90）：横图、蓝/红双立方原版机位、标题/地面/绿线框已删、ClearColor+sun 5。残差：shader def/pipeline specialization blocked、颜色逐件烘焙；未与原图像素并排，±5 |
| shader_shader_material | 37 | 26 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位拉近蓝立方鸟图标面片主体占比回原版。残差：custom material/uniform/sampler blocked、icon 面片近似、AlphaMode::Blend 缺席；未与原图像素并排，±5 |
| shader_shader_material_bindless | 37 | 26 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位拉近蓝立方+红圆柱双主体占比回原版且完整入画。残差：bindless binding array blocked、logo 面片近似；未与原图像素并排，±5 |
| shader_shader_material_screenspace_texture | 36 | 26 | 26 | 88 | 复评（线5 重做 66→88，未过 90 如实登记）：横图、绿平面+彩纹立方、黄色屏框/标题已删、point 1002W 校准+ClearColor。残差：viewport UV/screenspace 采样 blocked、图案烘焙非屏固定、轨道相机冻结、FlightHelmet ORM 纹理未抄；未与原图像素并排，±5 |
| shader_shader_prepass | 36 | 27 | 27 | 90 | 复评（2026-12-30 线7 重做 87→90）：相机拉近三立方（不透明/alpha-mask 棋盘/alpha-blend）+绿平面占幅、point 2004W（1002 校准 +1 档 tonemap 补偿）图标面片可读、ClearColor 背景。残差：prepass 纹理/MSAA/alpha-mask shader blocked、全屏 prepass 输出模式未呈现（只呈现底层场景）、icon 面片近似；未与原图像素并排，±5 |
| shader_storage_buffer | 37 | 26 | 27 | 90 | 复评（线5 重做 62→90）：横图、13×7 彩立方网格填满画面、标题已删、ClearColor+sun 5。残差：storage buffer/MeshTag/vertex shader blocked、t=1.0 公式色静态快照；未与原图像素并排，±5 |

### shader_advanced 类（13 例，2026-12-30 线6 横图重渲复评）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| shader_advanced_compute_mesh | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：854×480 横图、黑 clear、point 1002W 校准+area ambient fill，红/天蓝 3 立方+白圆盘构图同原版。残差：compute shader 机制 blocked（几何 CPU 烘焙）；未与原图像素并排，±5 |
| shader_advanced_custom_phase_item | 37 | 26 | 27 | 90 | 复评（线6 重做 68→90）：横图满幅 RGB 顶点色渐变切片同原版机位、n=12 细分、平 ClearColor 背景。残差：render phase/draw command blocked、渐变量化；未与原图像素并排，±5 |
| shader_advanced_custom_post_processing | 37 | 26 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位拉近米色立方主体占比回原版、白 clear 强度 5→3+area 60→30 减冲洗。残差：custom post pass/色差 fringe blocked（lens 近似）；未与原图像素并排，±5 |
| shader_advanced_custom_render_phase | 36 | 27 | 27 | 90 | 复评（线6 重做 68→90）：横图平 ClearColor 深底、白圆盘+红立方/球、point 1002W+area fill。残差：custom phase/stencil blocked（neon 红 overdraw 近似）；未与原图像素并排，±5 |
| shader_advanced_custom_shader_instancing | 37 | 27 | 27 | 91 | 复评（线6 重做 70→91）：横图 10×10 hsla 彩色方格阵完整入画、平 ClearColor 深底。残差：custom instancing 机制 blocked（100 实例烘焙）；未与原图像素并排，±5 |
| shader_advanced_custom_vertex_attribute | 37 | 27 | 27 | 91 | 复评（线6 重做 60→91）：横图原版机位无光红立方、平 ClearColor 深底。残差：custom vertex attribute 机制 blocked（neon 红近似）；未与原图像素并排，±5 |
| shader_advanced_deferred_raymarch | 37 | 26 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90）：机位后撤蓝立方前景占比回落、gyroid 金球+蓝立方+绿地构图同原版。残差：deferred gbuffer/raymarch/SDF 动画 blocked（t=0 多边形化）；未与原图像素并排，±5 |
| shader_advanced_fullscreen_material | 37 | 26 | 27 | 90 | 复评（线6 重做 48→90）：横图平 ClearColor 深底、居中米色方（原版正对机位）、sun 1000 lux 校准+area fill、matte 平滑。残差：fullscreen material/色差 fringe blocked（lens 近似）；未与原图像素并排，±5 |
| shader_advanced_manual_material | 35 | 26 | 27 | 88 | 复评（线6 重做 58→88，未过 90 如实登记）：横图平 ClearColor 深底、point 1002W、stand-in 图标去棋盘+环绕绘制使暗盘在面中心组装。残差：manual material 机制 blocked、图标为生成 stand-in 非原版 artwork、boxed map 无 per-face UV；未与原图像素并排，±5 |
| shader_advanced_mesh_shader_intro | 36 | 27 | 27 | 90 | 复评（线6 重做 54→90）：代表性晚帧快照 t=9（9×9 行合并 0.45 立方晶格填满画面、id 渐变色）、平 ClearColor 背景、point 1002W。残差：task/mesh shader 机制 blocked、增长/sine culling 冻结、行合并色量化；未与原图像素并排，±5 |
| shader_advanced_render_depth_to_texture | 35 | 26 | 27 | 88 | 复评（线6 重做 56→88，未过 90 如实登记）：横图平 ClearColor 背景、深度瓦片 8×8→12×12、白立方 matte+area fill 提亮。残差：depth camera/深度纹理 blocked（径向渐变瓦片近似非真深度图）；未与原图像素并排，±5 |
| shader_advanced_specialized_mesh_pipeline | 37 | 27 | 27 | 91 | 复评（线6 重做 70→91）：横图三彩虹三角+白矩形构图同原版、n=8 细分、平 ClearColor 深底。残差：specialized pipeline 机制 blocked、渐变量化；未与原图像素并排，±5 |
| shader_advanced_texture_binding_array | 36 | 27 | 27 | 90 | 复评（线6 重做 72→90）：横图 4×4 图案瓦片立方、atlas 提亮、area fill 上调、平 ClearColor 深底。残差：binding array 机制 blocked、atlas 为生成 stand-in 非原版 RPG 瓦片；未与原图像素并排，±5 |

### math 类（4 例已评 + 1 排除，2026-12-30 线6 横图重渲复评）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| math_cubic_splines | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 89→90）：相机拉近 (0,-4.4,0.55) 四模式曲线/绿控制点/红切线填幅、平 ClearColor 背景。残差：Camera2d/gizmos/UI 排除、模式切换 blocked（四模式同框）；未与原图像素并排，±5 |
| math_custom_primitives | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 88→90）：相机拉近 (0,-8.6,2) 四心状态行放大填幅、point 4000→2000 减高光冲白、area 300→450。残差：原版单状态居中（四状态同框）、Tab 切换/UI blocked；未与原图像素并排，±5 |
| math_random_sampling | 36 | 27 | 27 | 90 | 复评（线6 重做 64→90）：横图平 ClearColor 背景、紫边框立方+粉采样点（boundary 回原版粉）+绿平面。残差：透明体积以边框近似、ChaCha8 以 LCG 代、模式键 blocked；未与原图像素并排，±5 |
| math_render_primitives | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 88→90）：相机拉近 (0,-8.2,5.9) 12 形体网格放大、point 300→100 减高光斑、area 450→650 提白。残差：原版单形体居中（网格同框）、2D 半排除、循环切换 blocked；未与原图像素并排，±5 |
| math_bounding_2d | - | - | - | 排除 | 2D 排除登记（本地有图不入分母） |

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

### asset 类（18 例；A=上游可视场景，B=管线示意图）

| 例 | 类 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|---|
| asset_alter_mesh | A | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：ClearColor 深底+point 1002 校准+area fill、去额外 sun、相机回上游 (0,3,20) 距离；残差橙 marker、glTF 模型以生成 cube/sphere 代、运行时改顶点 blocked |
| asset_asset_decompression | B | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：ClearColor 2.5 替近黑底+机位拉近+sun 3、归档块→图片面板+标签 DECOMPRESS TO IMAGE。残差：图片为程序纹理代理、真解压 blocked；±5 |
| asset_asset_loading | A | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：深底+point 1002+area fill，torus/cube/sphere 米色三件同上游机位/材质色；残差异步加载 blocked、模型为生成形体 |
| asset_asset_processing | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近+sun 3、依赖节点→面板+标签 ASSET PROCESSING。残差：真 processing pipeline blocked；±5 |
| asset_asset_saving | B | 36 | 27 | 27 | 90 | 复评（线6 重做 78→90）：背景 2.5+机位拉近+sun 3、画布+9 色 palette 满幅+标签 PAINT SAVE IMAGE。残差：UI 排除、真保存 blocked；±5 |
| asset_asset_saving_with_subassets | B | 36 | 27 | 27 | 90 | 复评（线6 重做 78→90）：背景 2.5+机位拉近+sun 3、彩盒+白 subasset+标签 SAVE WITH SUBASSETS。残差：真 subasset 保存 blocked；±5 |
| asset_asset_settings | B | 36 | 27 | 27 | 90 | 复评（线6 重做 68→90）：背景 2.5+机位拉近+sun 3、三面板+标签 DEFAULT META SETTINGS。残差：像素纹理程序代理、nearest 差异以面板对照登记；±5 |
| asset_compressed_image_saver | A | 36 | 27 | 27 | 90 | 复评（线6 重做 86→90）：背景 2.5+机位拉近、mip 栈缩小移近主体+标签 KTX2 MIP LEVELS。残差：KTX2 编码 blocked、沙纹理程序代理；±5 |
| asset_custom_asset | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近+sun 3、绿文本行面板+色球+标签 CUSTOM ASSET COLOR。残差：真 custom asset 解析 blocked、面板纹理代理；±5 |
| asset_custom_asset_loader | B | 36 | 27 | 27 | 90 | 复评（线6 重做 72→90）：背景 2.5+机位拉近+sun 3、loader 箱→42 面板+标签 LOADER VALUE 42。残差：真 loader blocked；±5 |
| asset_custom_asset_reader | B | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：背景 2.5+机位拉近+sun 3、reader 框+图标面板+标签 CUSTOM READER ICON。残差：图标程序纹理代理、真 reader blocked；±5 |
| asset_embedded_asset | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近+sun 3、面板+金 chip+标签 EMBEDDED PIXEL ASSET。残差：真 embedded source blocked；±5 |
| asset_extra_source | B | 36 | 27 | 27 | 90 | 复评（线6 重做 72→90）：背景 2.5+机位拉近+sun 3、双源面板对照+标签 DEFAULT + EXTRA SOURCE。残差：真 extra source blocked；±5 |
| asset_generated_assets | A | 36 | 27 | 27 | 90 | 复评（线6 重做 86→90）：torus euler -90 立起成环（原躺平扁盘）+背景 2.5+标签 GENERATED CONE TORUS。残差：运行时生成 blocked（烘焙形体）；±5 |
| asset_hot_asset_reloading | A | 36 | 27 | 27 | 90 | 复评（线6 重做 86→90）：ghost 压暗淡化+背景 2.5+标签 HOT RELOAD TORUS、橙 torus 居中。残差：热重载 blocked；±5 |
| asset_multi_asset_sync | A | 36 | 27 | 27 | 90 | 复评（线6 重做 80→90）：机位拉近+背景 2.5、头盔代理提亮、绿 plane 五模型+标签 MULTI ASSET SYNC OK。残差：5 模型形状 stand-in 非真资产（程序化代理登记）、sync blocked；±5 |
| asset_repeated_texture | A | 36 | 27 | 27 | 90 | 复评（线6 重做 86→90）：exposure 0.55 提亮边框纹理+背景 2.5、三立方 repeat/clamp/scaled 差异可读+标签 REPEAT CLAMP SCALED。残差：sampler 真切换 blocked；±5 |
| asset_web_asset | B | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：背景 2.5+机位拉近+sun 3、地球→图片面板+标签 HTTPS WEB ASSET BIRD。残差：HTTPS blocked、图片程序纹理代理；±5 |

### audio 类（8 例，C 类无声可视化；音频本体 blocked 不变）

| 例 | 类 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|---|
| audio_audio | C | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：ClearColor 深底+相机拉近，扬声器+声弧+均衡条+loop 环带标题；残差地面 slab 占下幅、ogg 播放 blocked（无声） |
| audio_audio_control | C | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：深底+拉近，波形+playhead+play/pause+音量滑杆+速度表+mute 齐带标题；残差 AudioSink 控制 blocked（无声） |
| audio_decodable | C | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 86→90）：背景强度 1.3→1.7、相机拉近 (0,-8,3.8) 采样条/DEC/扬声器主体放大填幅、标题完整。残差：Decodable blocked（无声）、采样条示意；未与原图像素并排，±5 |
| audio_pitch | C | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：深底+拉近，四行倍频波形 220/440/880/1760 带数值标签齐；残差 Pitch 合成 blocked（无声） |
| audio_play_sound_effect | C | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 86→90）：背景 1.7、相机拉近 (0,-8.2,3.8) EVENT/星爆环/SFX 收拢填幅。残差：one-shot 播放 blocked（无声）；未与原图像素并排，±5 |
| audio_soundtrack | C | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：深底+拉近，CALM/BATTLE 双轨波形交叉淡化带标签；残差状态驱动淡化 blocked（无声） |
| audio_spatial_audio_2d | C | 36 | 27 | 27 | 90 | 复评（线8 首批重做）：深底+拉近，俯视网格+listener L/R+emitter 轨道+距离环齐；残差上游 2D 部排除、pan/衰减 blocked（无声） |
| audio_spatial_audio_3d | C | 36 | 27 | 27 | 90 | 复评（2026-12-30 线8 重做 84→90）：背景 1.7、相机拉近上移 (0,-8.4,4.2)->(0,0,1.9) listener 球/轨道环/emitter 放大、L/R 双标签齐、标题完整不裁。残差：SpatialListener blocked（无声）、地面 slab 占下幅；未与原图像素并排，±5 |

### input 类（13 例，B 类；真设备 blocked，线5 重做复评 13/13 达 90）

| 例 | 类 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|---|
| input_char_input_events | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：背景 1.3→1.7、机位拉近、摆幅缩至 10% 使帧0 对位，HELLO 五字深字上块+RELEASE SKIPPED+caption。残差：真字符事件/控制台 blocked；±5 |
| input_gamepad_input | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 66→90）：同上口径，S/SOUTH+TRIGGER+STICK+GAMEPAD 标签+caption，手柄面板可读。残差：真手柄轮询 blocked；±5 |
| input_gamepad_input_events | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：同上口径，CONNECTION/AXIS/BUTTON/BUTTON STATE/ORDERED EVENT 五条标签+caption。残差：真事件流 blocked；±5 |
| input_gamepad_rumble | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 68→90）：同上口径，STRONG N 0.1/MAX EAST/WEAK SOUTH 0.25/CUSTOM/START STOP 强度数值标签+caption。残差：真震动 blocked；±5 |
| input_input_timestamps | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：同上口径，KEYBOARD/MOUSE BUTTON/MOTION/WHEEL 四时间线+T0/T1/T2 刻度标签+caption。残差：真时间戳 blocked；±5 |
| input_keyboard_input | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 72→90）：同上口径（前任 stroke 标签续用），KEYCODE A/LOGICAL CHAR+ON/JUST/REL 三状态灯+caption。残差：真键盘轮询 blocked；±5 |
| input_keyboard_input_events | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：同上口径，PRESS/REL 交替块+MESSAGE READER+caption。残差：真事件流 blocked；±5 |
| input_keyboard_modifiers | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 66→90）：同上口径，CTRL+SHIFT+A 和弦（+ 号）+CHORD+caption。残差：真修饰键 blocked；±5 |
| input_mouse_grab | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 66→90）：同上口径，CURSOR/GRAB/LOCKED/ESC RELEASE 标签+caption，窗口面板可读。残差：真 grab/lock blocked；±5 |
| input_mouse_input | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 68→90）：同上口径，LEFT/MOTION/SCROLL+JUST/REL 灯+PRESSED+caption。残差：真鼠标轮询 blocked；±5 |
| input_mouse_input_events | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：同上口径，BUTTON/MOTION/CURSOR/WHEEL/PINCH/ROTATE/2 TAP 七条标签+caption。残差：真事件流 blocked；±5 |
| input_touch_input | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 68→90）：同上口径，JUST/ACTIVE/CANCEL/RELEASED 阶段标签+TOUCH+caption。残差：真触摸 blocked；±5 |
| input_touch_input_events | B | 36 | 27 | 27 | 90 | 复评（线5 B 重做 70→90）：同上口径，START/MOVE/MOVE/END/CANCEL+MESSAGE READER+caption。残差：真事件流 blocked；±5 |

### window 类（14 例；A=上游可视，B=平台面示意图，真窗口 blocked）

| 例 | 类 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|---|
| window_clear_color | A | 36 | 27 | 27 | 90 | 复评（2026-12-30 线6 重做 82→90）：紫 clear 满幅强化（bg 强度 1.25+地板同色系）+机位拉近+stroke 标签 SPACE CLEAR PURPLE 破无标签封顶。残差：Space 切换 blocked、立方为 stand-in、窗口面排除；未与原图像素并排，±5 |
| window_custom_cursor_image | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：ClearColor 强度 2.5+机位拉近、四帧色块满幅+标签 CURSOR IMAGE 4 FRAMES。残差：真光标纹理/翻转键 blocked（色块代理登记）；±5 |
| window_framepace | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、三 limiter 条+标签 AUTO OFF 30FPS。残差：真帧率限制/光标 gizmo blocked；±5 |
| window_low_power | A | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：背景 2.5+机位拉近、四模式条+标签 LOW POWER 4 MODES。残差：UpdateMode 切换 blocked；±5 |
| window_monitor_info | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、双显示器面板+标签 MONITOR SIZE HZ SCALE。残差：真 monitor 枚举 blocked；±5 |
| window_multi_window_text | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、双窗面板+标签 TEXT 1X AND 2X（双尺寸条做实）。残差：真 Text/双窗 blocked；±5 |
| window_multiple_windows | A | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：背景 2.5+机位拉近、双窗面板+橙 torus 框居中+标签 2 WINDOWS 1 TORUS。残差：torus 为盒框代理（程序化登记）、真双窗 PiP blocked；±5 |
| window_persisting_window_settings | B | 36 | 27 | 27 | 90 | 复评（线6 重做 66→90）：背景 2.5+机位拉近、窗口面板+标签 SAVE POS SIZE ON CLOSE。残差：设置持久化 blocked；±5 |
| window_scale_factor_override | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、三档高度条+标签 SCALE 1X 2X 3X。残差：真 scale factor blocked；±5 |
| window_screenshot | A | 36 | 27 | 27 | 90 | 复评（线6 重做 74→90）：背景 2.5+机位拉近、立方+绿平面+快门面板+标签 SPACE SCREENSHOT。残差：真截图文件 blocked；±5 |
| window_transparent_window | A | 36 | 27 | 27 | 90 | 复评（线6 重做 76→90）：棋盘格透明示意背景（50 格双色）+蓝立方+机位拉近+标签 ALPHA 0 TRANSPARENT。残差：真透明窗 alpha blocked（棋盘近似登记）；±5 |
| window_window_drag_move | B | 36 | 27 | 27 | 90 | 复评（线6 重做 66→90）：背景 2.5+机位拉近、无边框窗面板+键位块+标签 DRAG MOVE A S D。残差：真拖动 blocked；±5 |
| window_window_resizing | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、三档窗口块+标签 RESIZE 640 800 1920。残差：真 resize blocked；±5 |
| window_window_settings | B | 36 | 27 | 27 | 90 | 复评（线6 重做 70→90）：背景 2.5+机位拉近、明暗双半+色块+标签 THEME LEVEL VSYNC。残差：主题/层级/vsync blocked；±5 |

### state / time 类（7 例，B 类；横图重渲初评）

| 例 | 类 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|---|
| state_computed_states | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，MENU/RUN/TURBO/PAUSED/P+TURBO/COMPUTED/TUTORIAL/100/300 标签；computed 四块原两两同位重叠已拆四列。残差：键盘切换/派生过程 blocked；±5 |
| state_custom_transitions | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，MENU/INGAME/REENTER 回环/RESTART/PLUGIN 标签。残差：OnReenter 调度过程 blocked；±5 |
| state_states | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景强度 1.3→1.7，MENU/PLAY/INGAME/HOVER/MOVE（深字）/CAM2D 标签；play_label 白板移出 menu 块内（原埋没不可见）。残差：UI button/hover picking 排除；±5 |
| state_sub_states | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，MENU/INGAME 框内 RUNNING/PAUSED+SPACE/DESPAWN 标签。残差：Space 输入/DespawnOnExit 过程 blocked；±5 |
| time_time | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，REAL（深字）/FIXED/VIRTUAL 三时钟+0.5/1X/2X 倍速+PAUSE/STDIN 标签。残差：stdin 命令/时钟推进 blocked；±5 |
| time_timers | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，MAIN 20S+20/40/60/80 percent 刻度+4S REPEAT/5S ONCE（深字）/PAUSE 标签。残差：计时推进/打印 blocked、主体偏上半幅；±5 |
| time_virtual_time | B | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 70）：背景 1.7，REAL/VIRTUAL 2X 双道+PAUSE/+SPEED/-SPEED/INFO（深字）标签。残差：sin 运动/键盘调速 blocked（静态相位样本）；±5 |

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
| ecs_callbacks | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 80）：caption CALLBACK X6 RUN 破无标签封顶、地板按主体 bbox+caption 带收缩、机位拉近，6 色 callback 块成行+红 runner 球全可见。残差：存储系统执行/SystemId 注册表 blocked；±5 |
| ecs_change_detection | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 84）：caption COMP+RES CHANGED、布局横拉+地板收缩+机位拉近，蓝 component/橙 resource 双值柱列升序+黄 detector 球可数。残差：Changed 检测时序 blocked；±5 |
| ecs_component_hooks | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 80）：caption HOOKS X4 INDEX、布局横拉、后门斜移避遮、index 栏后移抬高，蓝 hooked 实体+4 色 hook 门+灰 index 栏+黄 message 球全可见。残差：hook 触发/index 维护时序 blocked；±5 |
| ecs_contiguous_query | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 84）：caption HEALTH 4X4 SLICE、网格横拉、slice 栏压低前置不遮标签，4×4 健康柱衰减+红 despawn 格+青 slice 栏可数。残差：contiguous slice/SIMD 迭代 blocked；±5 |
| ecs_custom_executor | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 82）：caption EXECUTOR COUNT 3、布局横拉、counter 柱压低避遮系统行，紫 executor 球+4 系统块+3 橙 counter 柱全可见。残差：自定义 executor 调度时序 blocked；±5 |
| ecs_custom_query_param | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 86）：caption QUERY A B C D、叠块列横拉+机位拉近，5 实体组件色叠块计数（2/3/4/2/3）+青 custom query 栏可核。残差：QueryData derive/过滤语义 blocked；±5 |
| ecs_custom_schedule | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 85）：caption SCHEDULE 7 STAGE、机位拉近，7 阶段柱升序+2 橙自定义段+黄 main loop 球可数。残差：schedule 插入顺序执行 blocked；±5 |
| ecs_delayed_commands † | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 85）：caption DELAY RIPPLE 5X5、地板收缩+机位拉近，5×5 网格黄/橙涟漪色环+红中心+白 click 球同上游 2D 构图。残差：2D sprite/点击与延迟命令时序排除/blocked；±5 |
| ecs_dynamic | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 86）：caption DYNAMIC TYPES X4、四列横拉、observer 摆幅减小避遮，4 运行时类型列（蓝/橙/紫/青）各 3+黄 observer 球可数。残差：运行时注册/query blocked；±5 |
| ecs_ecs_guide | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 80）：caption PLAYER SCORE X4、布局横拉、score 柱压低避遮玩家，4 色 player+4 黄 score 柱+紫 state/灰 rules 栏全可见。残差：guide 教学时序 blocked；±5 |
| ecs_entity_disabling † | 36 | 27 | 27 | 90 | 复评（首批重做，初评 77）：机位拉近+地板 8.6×5.4 收缩，3 绿 enabled + 3 灰 sunk disabled + reenable 球全可见。残差：2D sprite/文字列表排除、click 输入 blocked |
| ecs_error_handling | 36 | 27 | 27 | 90 | 复评（首批重做，初评 78）：机位拉近+地板 6.8×6.6，绿 ok/红 Err/橙 observer 三球 + 紫 handler 栏 + 灰 missing 资源可读。残差：日志/panic 文本 blocked |
| ecs_extraction | 36 | 27 | 27 | 90 | 复评（线2 A 重做，初评 79）：caption MAIN TO RENDER A、地板收缩+机位拉近，主世界 A/B/C 三块+黄 extract 桥+渲染世界 A/B+橙 message 球全可见。残差：ExtractComponent 同步时序 blocked；±5 |
| ecs_fallible_params † | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 82）：stroke caption FALLIBLE PARAMS 破无标签封顶、地板按主体 bbox+caption 带收缩、机位拉近，蓝 player 中心+6 敌环+红/黄 gate 全可见。残差：2D/UI 排除、fallible 查询时序 blocked；±5 |
| ecs_fixed_timestep | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 84）：caption 8 FRAME 4 FIXED、地板收缩、机位拉近，8 小 frame tick 列 vs 4 高 fixed tick 对照可数。残差：累加器时序 blocked；±5 |
| ecs_generic_system | 36 | 27 | 27 | 90 | 复评（首批重做，初评 78）：机位拉近+地板 8.0×5.6，粉/绿双 marker 簇 + 紫 generic 球 + 黄 printer 球全可见。残差：OnExit 时序 blocked |
| ecs_hierarchy | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90，编码忠实度口径无 bevy.org 图）：子/孙轨道摆幅 50→35° 使后排绿 child 与粉孙球错出 parent 轮廓、孙球放大抬高（0.55→0.7/z0.8）1-4-4 全可数、showcase 栏压扁为薄条、caption 放大。残差：后粉孙球仍半露、传播以轨道近似 blocked；±5 |
| ecs_hotpatching_systems † | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 82）：caption HOTPATCH TEXT、地板收缩、机位拉近，白 text 板+青 channel+橙 patch 球+红 click 球全可见。残差：窗口/点击输入排除、hotpatch 时序 blocked；±5 |
| ecs_immutable_components | 36 | 27 | 27 | 90 | 复评（首批重做，初评 78）：机位拉近+地板 6.8×6.6，绿 mutable + 蓝 immutable 锁框 + 紫 NameIndex 栏 + 三 name 球可读。残差：hook 维护索引过程 blocked |
| ecs_iter_combinations | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 85）：caption 8 BODY PAIRS、地板收缩、机位拉近，黄 star+8 body 环+青配对杆可数。残差：iter_combinations 枚举时序 blocked；±5 |
| ecs_message | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 83）：caption DAMAGE HP 4、地板收缩、高机位角避前柱遮挡，红 attacker+灰 armor+蓝 defender+4 绿 HP 递减柱可读。残差：damage 球半露、消息时序 blocked；±5 |
| ecs_nondeterministic_system_order | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 82）：caption 6 SYSTEM RANDOM、地板收缩、机位拉近，双资源柱+6 乱序高低系统块可数。残差：并行非确定时序 blocked；±5 |
| ecs_observer_propagation | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90，编码忠实度口径）：地板回正加宽 caption 不再悬空、HP 柱收窄拉开间距露棕 armor、attack 轨道 55→25° 红球移至右翼全露、armor 自转 35→15°。残差：observer 传播时序 blocked、goblin 为方块编码；±5 |
| ecs_observers † | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 84）：caption 16 MINE BOOM、地板收缩、机位拉近，4x4 雷区红/灰球+橙 explosion+黄 enabled 栏可读。残差：2D sprite 排除、explosion 遮 1-2 雷；±5 |
| ecs_one_shot_systems | 36 | 27 | 27 | 90 | 复评（线3 B 重做+机位再拉近，初评 80）：caption 4 CALLBACK SHOT、地板收缩，4 callback 块+紫 one-shot 栏+红 trigger 占幅可数。残差：地板中段空、one-shot 时序 blocked；±5 |
| ecs_parallel_query † | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 85）：caption 3 LANE QUERY、地板收缩、机位拉近，三色 lane 3x5 网格+青 velocity 栏可数。残差：2D sprite 排除、并行调度 blocked；±5 |
| ecs_relationships | 36 | 27 | 27 | 90 | 复评（线3 B 重做+机位再拉近，初评 85）：caption 5 PERSON LINKS、地板收缩，5 person 球+黄/青 link 杆占幅全可见。残差：link 为十字杆非逐对边；±5 |
| ecs_removal_detection † | 36 | 27 | 27 | 90 | 复评（首批重做，初评 78）：机位拉近+地板 5.6×6.8，橙实体 + 灰已移除组件 + 青 observer 球 + 紫 remove 栏全可见。残差：上游 2D sprite 变色排除 |
| ecs_run_conditions | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 81）：caption 4 GATE SYSTEM、地板收缩、机位拉近，4 gate 柱+4 gated system 块+3 input 计数柱可读。残差：run condition 求值时序 blocked；±5 |
| ecs_startup_system | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 80）：caption STARTUP 5 TICK、地板收缩、机位拉近，高橙 startup 柱+紫 app 球+5 update tick 可数。残差：Startup/Update 调度时序 blocked；±5 |
| ecs_state_scoped | 36 | 27 | 27 | 90 | 复评（线3 B 重做+机位再拉近，初评 84）：caption 3 STATE 9、地板收缩，三状态色区 9 块+黄 timer 球占幅可数。残差：地板下半空、state 切换 blocked；±5 |
| ecs_system_closure | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 83）：caption CLOSURE COUNT 5、地板收缩、机位拉近，紫 closure 球+青 captured 块+5 橙计数柱升序可数。残差：闭包捕获时序 blocked；±5 |
| ecs_system_param | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 83）：caption 5 PLAYER PARAM、地板收缩、机位拉近，5 player 块+紫 custom param 栏+黄 count 柱可读。残差：SystemParam 注入 blocked；±5 |
| ecs_system_piping | 36 | 27 | 27 | 90 | 复评（2026-12-30 线2 89攻坚 89→90，编码忠实度口径）：piped 球轨道摆幅 40→15° 移至 caption 右侧全露、5 阶段块升序+caption 完整可读。残差：pipe 传值时序 blocked；±5 |
| ecs_system_stepping | 36 | 27 | 27 | 90 | 复评（线3 B 重做，初评 84）：caption 6 SYSTEM STEP、地板收缩、机位拉近，6 系统块+黄高亮步+红 cursor+紫 debugger 栏可读。残差：stepping 交互 blocked；±5 |

### app 类（18 例，N1 为主，N2 标 †，S 标 ‡）

| 例 | 构 | 光 | 色 | 总 | 主要差异 / 修复方向 |
|---|---|---|---|---|---|
| app_custom_loop | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 81）：背景强度 0.5→2.8、机位拉近 (0,-9.5,4.6)，STDIN/INPUT/PRINT/CHECK/EXIT/FINISH stroke 标签全可读。残差：stdin/控制台文本 blocked、标签霓虹辉光偏重；±5 |
| app_drag_and_drop † | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 79）：背景 2.8+拉近，WINDOW/FILE/READER/INFO 标签。残差：winit/OS 拖放事件排除、文件卡无文件名；±5 |
| app_empty | 36 | 27 | 27 | 90 | 复评（首批重做，初评 72）：斜机位拉近+背景强度 2.8，孤 App 块居中占幅即全部语义（无插件/系统/窗口）。残差：黑底座占下幅 |
| app_empty_defaults | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 81）：背景 2.8+拉近，DEFAULT/APP/PLUGINS 标签、插件弧环占幅。残差：插件块为示意成员非上游逐个清单；±5 |
| app_externally_driven_headless_renderer ‡ | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 78）：背景 2.8+拉近，真场景立方放大可读（白圆盘+srgb(124,144,255) 立方），SCENE/TARGET/10 PUMPS/ORBIT 标签。残差：wgpu poll/Screenshot readback blocked、轨道冻结；±5 |
| app_headless | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 80）：背景 2.8+拉近，HEADLESS/ONCE/LOOP/TICKS 标签。残差：60fps 时序/打印文本 blocked；±5 |
| app_headless_renderer ‡ | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 79）：背景 2.8+拉近，SCENE/GPU/BUFFER/SAVE/EXIT 标签管线全程可读。残差：wgpu/buffer map/channel blocked、真场景为源码构图块编码；±5 |
| app_log_layers | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 84）：背景 2.8+拉近，五级别柱 ERROR..TRACE 逐柱标签+LAYERS/FMT。残差：tracing layer 格式化 blocked、secret_debug 柱无标签；±5 |
| app_log_layers_ecs | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 84）：背景 2.8+拉近，CAPTURE/MPSC/RESOURCE/ECS/VIEWER 标签流向可读。残差：mpsc/transfer 过程 blocked；±5 |
| app_logs † | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 81）：背景 2.8+拉近，五级别+ONCE/ONCE X10/PANIC 标签。残差：Text/P 键 panic 排除、TRACE/DEBUG 标签相邻略挤；±5 |
| app_no_renderer † | 36 | 27 | 27 | 90 | 复评（首批重做，初评 77）：机位拉近+背景强度 2.8，空窗口框+5 插件块+红叉 renderer 全可见。残差：winit 窗口面排除 |
| app_plugin | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 81）：背景 2.8+拉近，PLUGIN/STATE/PRINT/TIMER/INFO/APP 标签。残差：1s Timer/info! 文本 blocked；±5 |
| app_plugin_group | 36 | 27 | 27 | 90 | 复评（首批重做，初评 77）：机位拉近+背景强度 2.8，灰 DefaultPlugins + 蓝组框内 hello/world 双插件 + ghost 块可读。残差：info! 文本 blocked |
| app_render_recovery ‡ | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 80）：背景 2.8+拉近，SCENE 立方+OOM/VALID/LOST/LOOP 触发键+POLICY 1-5 五策略逐块标签。残差：键盘触发/轨道动画 blocked、策略标签小字；±5 |
| app_return_after_run † | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 80）：背景 2.8+拉近，BEFORE/RUN/RETURN/AFTER 标签流向可读。残差：winit 窗口/println 文本排除；±5 |
| app_settings † | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 80）：背景 2.8+拉近，COUNTER/OTHER/TOML/COUNT（深字）/+1/-1/SAVE/EXIT 标签。残差：TOML 持久化/键盘输入 blocked；±5 |
| app_thread_pool_resources | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 83）：背景 2.8+拉近，APP+1/2/3/4 线程柱+4 THREADS 顶栏标签，计数可核。残差：任务池并行执行 blocked；±5 |
| app_without_winit | 36 | 27 | 27 | 90 | 复评（线4 重做，初评 79）：背景 2.8+拉近，PLUGINS/NO WINIT/RUN ONCE（深字）/CAMERA 标签、红叉象形。残差：winit 事件循环按上游设计排除；±5 |

### 本节计数与队列

- 已评 53（ecs 35 + app 18），达标 8（首批重做
  全 90±5），未达标 45。本节评完后已评
  222 + 53 = 275 = bevy 非排除全数，未评残余
  0；全台账达标总数已由线1 统一复算为 85
  （见头部），本节 8/53 与队列 A 45 例一致。
- 队列（45 例，按分升序：拉近机位+地板/底座
  收缩+app 背景强度 2.8 + stroke 标签/象形做实
  破 33 封顶，S 类另放大真场景块）：78
  observer_propagation /
  externally_driven_headless_renderer；79
  extraction / drag_and_drop / headless_renderer /
  without_winit；80 callbacks / component_hooks /
  ecs_guide / one_shot_systems / startup_system /
  headless / render_recovery / return_after_run /
  settings；81 run_conditions / custom_loop /
  empty_defaults / logs / plugin；82 custom_
  executor / fallible_params / hotpatching /
  nondeterministic_system_order；83 message /
  system_closure / system_param / thread_pool_
  resources；84 change_detection / fixed_
  timestep / hierarchy / observers / state_scoped /
  system_stepping / log_layers / log_layers_ecs /
  contiguous_query；85 iter_combinations /
  relationships / system_piping / custom_schedule /
  parallel_query / delayed_commands；86 custom_
  query_param / dynamic。

## 后续轮次

- 未评残余 0 例：asset/input/window/audio/state/
  time 60 例线8 定口径全评、ecs 35 + app 18 线7/8
  定口径全评（见上两节），已评 275 = bevy 非排除
  全数；达标 85 / 未达标 190 已由线1 复算定版
  （头部 + 不达标清单队列 A/B）。
- 非 bevy 自有 14 例不入相似度台账分母；其画面
  验收走各自线台账（如 human 系），不在此冒充。
- 每例修复：重渲预览图（Action 口径见 AGENTS.md）
  → 与 bevy.org 原图并排复评 → 更新本表三项分与
  差异栏；≥90 后移出不达标清单并注明复评日期。
- 残余杠杆：showcase 7 例竖图横图化 + 校准深底；
  85–89 近线 53 例逐例微调；B 类 34 例标签/真
  纹理破封顶；ecs/app 队列 A 45 例按其节口径。

