# 恰90并排复核（线8，2026-12-31，lighting/gltf/3d 下一批12例）

只读审计：不改 examples / preview / 台账行，本文件为唯一产出，
维持/下调为建议，交协调裁定入账。

## 口径与选例

- 基线：任务给定 main 83fcde7；审计时仓内 HEAD 已被他线推进，
  本批 12 张 `preview/png/<example>.png` 与 `docs/SIMILARITY.md`
  在工作区无未提交改动（已核），目检对象即仓内现行图，
  均为 854×480 横图。
- 避开：本轮攻坚/抽查下调 6 例（mixed_lighting /
  reflection_probes / scrolling_fog / shadow_biases /
  shadow_caster_receiver / skybox）与竖图 8 例
  （clothing / human / human_anim / human_expression /
  human_full / human_rig / human_skin / human_white，
  640×800，非 bevy 例）。
- 选例：台账总分列恰 90、此前未见恰90抽查注记的
  3d/lighting（★）/gltf 例 12 个：lighting、auto_exposure、
  ssr、solari、atmosphere、3d_scene、transmission、
  camera_sub_view、wireframe、two_passes、transparency_3d、
  gltf_gltf_extension_blend_graph。
- 对照基准：bevy.org/examples 原版源码参数（子页源码可读，
  如 lighting 子页；各例 main.rt 头注亦登记上游参数）+
  本地 preview 目检。**原版预览图直链未暴露**（索引页与子页
  均未给出图片直链），未与原图像素并排；分数为目检估计
  ±5，恰90不确定，不硬报精确过线。
- 打分：构图/40 + 光照/30 + 颜色/30。台账现行分多为
  36/27/27=90（lighting 35/28/27）。

## 台账不一致登记（先于逐例）

lighting / auto_exposure / camera_sub_view 三行总分列为 90，
但行尾注末段分别为 85→89 / 84→88 / 84→88，未见后续
→90 注记；协调复算按总分列计入 269 达标。本审计按
总分列恰90对象审，建议协调核对行尾注与总分列何者为准。

## 结论汇总

- 维持 90（恰90±5不确定）2 例：3d_scene、transmission。
- 建议下调 10 例：lighting 90→87、auto_exposure 90→85、
  ssr 90→88、solari 90→87、atmosphere 90→88、
  camera_sub_view 90→86、wireframe 90→88、
  two_passes 90→85、transparency_3d 90→88、
  gltf_gltf_extension_blend_graph 90→88。
- 若协调全采纳：达标 269→259、未达标 6→16（计数交协调
  复算，本线不改台账）。

## 逐例（构/光/色 = 建议分）

### lighting ★ 90→87（34/26/27）

原版：白地面 10×10、靛蓝双墙、DEEP_PINK 立方、
LIMEGREEN 球、bevy_logo_light alpha 牌（-2.2,0.5,1）、
红 point/绿 spot/蓝 point 各 100000、橙红 ambient 200、
相机 (-2,2.5,5) fov45、物理曝光。
本地：构图同机位、粉立方居中绿球右、红/绿标记在位；
但 logo 牌呈黑色镜像团（原版浅色 logo 可读），地面大面积
粉紫冲洗（原版白地面+分明彩色光池），双墙近黑靛蓝、
左上灰背景块入画。logo 黑团+地面粉洗为主要扣分；
ambient 未驱动、spot 锥近似为已登记残差。

### auto_exposure ★ 90→85（32/26/27）

原版：暗彩盒内 11 面彩墙（srgb 公式分级）、+Z 亮槽通
pisa skybox（DIRECT_SUNLIGHT）、PointLight 2000、
AutoExposure 测光适应、相机 (1,0,0) 朝原点。
本地：画面为三条横贯全幅的绿带+左缘白槽，无盒体纵深、
无彩墙分级可辨，曝光对照主体不可读，近抽象色带；
测光适应/pisa ktx2 blocked 已登记，但构图可读性
不足以支撑恰90。

### ssr 90→88（35/26/27）

原版：icon 立方 (0,0.5,0)、黑水面 roughness 0.09
水波 shader、pisa 环境 5000、SSR+TAA+SSAO、
相机 (-1.25,2.25,4.5)。
本地：真 icon 立方居中、pisa 真反射可读为加分项；
但前景大块平蓝梯形（反射天空色区）占下幅、水面反射
过镜面无波纹、右部面板接缝与格栅反射块突兀。
SSR pass/水波 blocked 已登记，建议 88。

### solari ★ 90→87（34/26/27）

原版：pica_pica 微缩景 scale10+robot scale2 巡逻
（黄胸灯 emissive）、FULL_DAYLIGHT 20000 lux、
相机 (0.219,2.576,6.972) 探入景内、黑 clear。
本地：真资产室内可读（粉箱/控制台/时钟/储物柜），
但上下黑带占幅、景体呈平卡通粉彩、robot 不可辨
（巡逻位主体缺席感）、GI 暖感弱于原版光追。
ReSTIR GI blocked 已登记，建议 87。

### atmosphere ★ 90→88（34/27/27）

原版：terrain.glb scale0.5+黑水面 scale100 波纹、
RAW_SUNLIGHT+SunDisk、ev100 13、Bloom::NATURAL、
大气散射+aerial perspective、相机 (-2.8,0.045,0)。
本地：真地形山脊+太阳盘在位；但地形压成中部薄带、
下半幅为平蓝水面无波纹反射、天空平渐变无散射层次、
太阳偏小如月。散射 blocked 已登记；本例刚由残余58
攻坚 89→90，本审计独立目检建议 88，分歧交协调。

### 3d_scene ★ 维持 90（36/27/27）恰90±5不确定

原版：白圆盘 r=4、立方 srgb(124,144,255) y=0.5、
PointLight (4,8,4)、相机 (-2.5,4.5,9) fov45。
本地：长春花蓝立方居右中、白圆盘填下幅、暗灰
ClearColor 背景，构图/光色同原版；残差阴影偏硬黑。
维持恰90，不确定性在 ±5 内。

### transmission 维持 90（36/27/27）恰90±5不确定

原版：红蜡烛+火焰、玻璃大球、RGB 玻璃球 r=0.45、
7×7 棋盘、纸面双立方、黑 clear、pisa env 25、
相机 (1,1.8,7)。
本地：棋盘地+红蜡烛+玻璃球+RGB 球+双立方全在位
填幅，透射/折射可读，黑底同原版；残差 transmission
数值参数/pisa env blocked。维持恰90，±5 不确定。

### camera_sub_view 90→86（33/26/27）

原版：绿平面 5×5 srgb(0.3,0.5,0.3)、米立方
srgb(0.8,0.7,0.6)、八相机 viewport（顶行小窗+
底行 persp/ortho 大窗）、PointLight (4,8,4)。
本地：八窗布局可辨，但顶行小窗立方裁切/贴边、
面板为平面复制无透视纵深、底行绿平面占比过大。
真 viewport 合成 blocked 已登记，建议 86。

### wireframe 90→88（35/26/27）

原版：五立方斜排（红 NoWireframe/橙全局/绿 LIME
线/紫黄线宽3/青无填充笼）、蓝平面 5×5 黑线框、
相机 (-3,3.5,7)。
本地：五立方形态与线框语义齐全；但主体偏小居中
（约四成画幅宽）、蓝平面饱和独占下幅、整体偏暗。
polygon-mode blocked、边条近似已登记，建议 88。

### two_passes 90→85（32/26/27）

原版：绿平面+米立方、第一相机 (-2,2.5,5)、第二
相机 (10,10,-5) order=1 无 clear 叠加 pass 全幅。
本地：绿平面独占大半幅，主体立方被微缩 inset
平面+小立方遮挡居中偏小，第二 pass 叠加语义
不可读（近似为贴图式小窗）。双相机合成 blocked
已登记，但画面与原版叠加构图差距大，建议 85。

### transparency_3d 90→88（35/26/27）

原版：绿平面 6×6、Mask 双球、Blend 蓝立方、
AlphaToCoverage 绿立方、红球、相机 (-2,3,5)、
alpha sin 淡入淡出。
本地：半透双立方+三球在位、alpha 合成可读；
但主体挤于左上、绿平面下半幅空置、红球被立方
遮挡大半。Coverage dither/淡入动画 blocked
已登记，建议 88。

### gltf_gltf_extension_blend_graph 90→88（35/26/27）

原版：真 Fox.glb BlendGraph 播 Run clip（脚步粒子
事件）、绿地面 srgb(0.3,0.5,0.3) 巨幅、方向光
10000 lux、ambient 2000、相机 (100,100,150) cm。
本地：真 Fox 居左大主体、绿底满幅与原版巨幅地面
一致（不扣背景分）；但 bind pose 站立 vs 原版奔跑
姿态、粒子事件缺席、影硬黑。skin/Run clip 未导入
已登记，建议 88。

## 方法与残差

- 目检对象为仓内 preview/png 现行图（bob 真渲染
  854×480），未重渲、未改任何 example/preview/台账行。
- 原版对照为源码参数（bevy.org 子页源码+main.rt
  头注登记的上游值）；原版预览图直链未暴露，未像素
  并排，如实注明。分数 ±5，维持例亦为恰90不确定。
- 下调主因归类：主体可读性不足（auto_exposure/
  two_passes/camera_sub_view）、标志元素失效或缺席
  （lighting logo 黑团、solari robot、blend_graph
  Run 姿态）、平面/背景独占画幅（wireframe/
  transparency_3d/atmosphere 水面）、面板接缝与
  过镜面（ssr）。多为已登记 blocked 的画面后果，
  本审计只建议分数，不提修复方案归属。
