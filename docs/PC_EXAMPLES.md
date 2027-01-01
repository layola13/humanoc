# PlayCanvas examples 映射台账（线8，线7复算，playcanvas 分支）

## 2027-01-01 复算（线8，tip `389940b`，本节取代下文旧基线计数）

当前树逐目录实点 `examples/playcanvas_*` 共 15 例，
与下表已建行逐行对齐：**已建 15/20、未建 5/20**
（ambient-occlusion/dynamic-sky/
ocean-assault/splash-one/villa-sales）。
分数逐例（bob traced 对照上游 thumbnail，±5 目检
估计不硬报；与 SIMILARITY.md 对应行逐行对齐）：

| 例 | 分数 | 状态 |
|---|---|---|
| welcome | 90 恰线±5（36/27/27） | 恰线不硬报达标 |
| car | 91（38/27/26） | ≥90 |
| volumetric-fog-shafts | 91±5（36/27/28） | 估不硬报 |
| anti-aliasing | 90 恰线±5（37/27/26） | 恰线不硬报达标 |
| taa | 90 恰线±5（37/27/26） | 恰线不硬报达标 |
| volumetric-fog | 90 恰线±5（35/28/27） | 恰线不硬报达标（线6攻90轮3去洗白） |
| volumetric-fog-local-lights | 90 恰线±5（35/28/27） | 恰线不硬报达标 |
| ink-outline | 90 恰线±5（37/27/26） | 恰线不硬报达标 |
| auto-exposure | 90 恰线±5（37/27/26） | 恰线不硬报达标 |
| lens-flare | 90 恰线±5（37/26/27） | 恰线不硬报达标 |
| custom-compose-shader | 90 恰线±5（37/27/26） | 恰线不硬报达标 |
| hdr | 90 恰线±5（36/28/26） | 恰线不硬报达标 |
| depth-of-field | 90 恰线±5（37/27/26） | 恰线不硬报达标 |
| post-processing | 88±5（36/26/26） | 未达 90 如实（线4第14例） |
| catapult | 82±5（34/24/24） | 未达 90 如实（线5第15例） |

恰 90 共 11 例 ±5 不硬报达标/不硬报 >90；
depth-of-field 线3攻90 88→90 恰线±5。15 例
preview/png/ 图均在仓（逐文件实点）；
local-lights 图在仓但 preview/README.md 画廊行
仍缺失（grep 0 行），登记残余待协调者/画廊线补，
本线只改台账不碰画廊。各例 main.rt/gen.ml
行数本轮 `wc -l` 实测：welcome 1000/163、
car 1000/841、shafts 577/256、anti-aliasing
617/847、taa 516/626、volumetric-fog 544/409、
local-lights 674/168、ink-outline 549/679、
auto-exposure 519/447、lens-flare 634/643、
custom-compose-shader 635/648、hdr 684/661、
depth-of-field 657/773、post-processing
740/946、catapult 547/832（后两例本轮实测；
前 13 例行数沿用 ed9e80a 轮实测、树未变
不冒充重测）。守卫本轮实跑：
disk_guard ok（use=59% free=61.5GiB
total=150GiB，warn85/critical92 未触发
不清理；tier1 0.2/tier2 632.7/tier3
435.7 MiB）+ selftest ok、gpu_truth_guard
ok（preview_png=309 pc_render_ppm=7
violations=0）+ selftest 8/8。GitHub
Action 状态本轮查不到（gh 未认证、无
GH_TOKEN），如实登记不编数。150 帧
verify 交 Action，bob traced
唯一验收，fast/fastpl/GPU 帧永不进
preview/台账/相似度。

---

## 历史基线（2026-12-31，496dbce，下文计数已被上节取代）

2026-12-31，线8台账复算（基线 496dbce，实测导出
717f93f；前轮 5a28ee7）：examples 清点复跑与首版
逐数一致（88 文件/28546 行/40 二进制）；已建例仍
3/20（welcome/car/shafts main.rt 1000/1000/577 行
不变），线6 anti-aliasing、线7 taa 认领第4/5例
（496dbce/8b45d35，认领 ≠ 已建，认领行以他线为准
本轮不覆盖）；welcome/car 已真接 hb_pc_* 框架面
（4d26b2d，详 PC_DEMOS.md，接线≠执行），shafts 线6
已真接（见下 shafts 节）。清点工具 `tools/pc_ledger.ml examples
~/workspace/refs/playcanvas/examples/src/examples`（只读文本）。
本地参考仓为稀疏检出：examples 只有 **camera-frame（14 例）
+ demos（6 例）= 20 例**，88 文件 / 28546 文本行 / 40 二进制
（thumbnail webp）。上游其余类别 examples 与
`examples/assets/`、`scripts/esm/` 不在本地，未清点、登记
残余，不冒充上游全量。controls.jsx 为 React/pcui UI 面，
按 UI 排除登记，不计依赖面完成度。

## 20 例总表

| 上游例 | 文件 | 行 | humanoc 落点 | 状态 |
|---|---:|---:|---|---|
| camera-frame/ambient-occlusion | 4 | 380 | — | 未映射 loud blocked（laboratory.glb Draco 压缩 bob 拒载、资产不在本地，真资产禁程序化代理冒充；线6第4例因此换例，SSAO 形态 hb_gpu 有） |
| camera-frame/anti-aliasing | 4 | 365 | examples/playcanvas_anti_aliasing | 已建例（下表，线6第4例，2027-01-01 整合入本树攻90，线5 攻90轮 90 恰线±5 不硬报） |
| camera-frame/auto-exposure | 4 | 464 | examples/playcanvas_auto_exposure | 已建例（下表，线4第9例，线5攻90 90 恰线±5） |
| camera-frame/custom-compose-shader | 4 | 341 | examples/playcanvas_custom_compose_shader | 已建例（下表，线3第11例，线5攻90 90 恰线±5） |
| camera-frame/depth-of-field | 4 | 399 | examples/playcanvas_depth_of_field | 已建例（下表，线4第13例，线3攻90 90恰线±5） |
| camera-frame/dynamic-sky | 4 | 433 | examples/playcanvas_dynamic_sky | 已建例（下表，线4第17例，56±5 未达90，岛 Draco loud-blocked 不代理） |
| camera-frame/hdr | 4 | 412 | examples/playcanvas_hdr | 已建例（下表，线3第12例，线5攻90 90 恰线±5） |
| camera-frame/ink-outline | 4 | 671 | examples/playcanvas_ink_outline | 已建例（下表，线4第8例，线5攻90轮 90 恰线±5） |
| camera-frame/lens-flare | 4 | 553 | examples/playcanvas_lens_flare | 已建例（下表，线4第10例，线5攻90 90 恰线±5） |
| camera-frame/post-processing | 4 | 1057 | examples/playcanvas_post_processing | 已建例（下表，线4第14例，88±5 未达90） |
| camera-frame/taa | 4 | 302 | examples/playcanvas_taa | 已建例（下表，线7第5例，90 恰线±5） |
| camera-frame/volumetric-fog | 4 | 418 | examples/playcanvas_volumetric_fog | 已建例（下表，线5第7例，线5 攻90轮2 90 恰线±5） |
| camera-frame/volumetric-fog-local-lights | 4 | 485 | examples/playcanvas_volumetric_fog_local_lights | 已建例（线4第6例，线5 攻90轮2 90 恰线±5） |
| camera-frame/volumetric-fog-shafts | 4 | 478 | examples/playcanvas_volumetric_fog_shafts | 已建例（下表，91±5） |
| demos/car-showcase | 6 | 1985 | examples/playcanvas_car | 已建例（下表，91） |
| demos/catapult | 4 | 2539 | examples/playcanvas_catapult | 已建例（下表，线5第15例，82±5 未达90） |
| demos/ocean-assault | 6 | 1905 | examples/playcanvas_ocean_assault | 已建例（下表，线4第16例，91±5 估不硬报） |
| demos/splash-one | 9 | 13258 | examples/playcanvas_splash_one | 已建例（下表，线5第16例，81±5 未达90；ocean 撞线4让出后改选） |
| demos/villa-sales | 4 | 1561 | examples/playcanvas_villa_sales | 已建例（下表，线5第17例，78±5 未达90） |
| demos/welcome | 3 | 540 | examples/playcanvas_welcome | 已建例（下表，90 恰线±5） |

已建例 15/20（welcome/car/shafts/anti-aliasing/taa/
volumetric-fog/volumetric-fog-local-lights/ink-outline/
auto-exposure/lens-flare/custom-compose-shader/hdr/
depth-of-field/post-processing/catapult），未建 5/20。
已建例是形态重建（main.rt + gen.ml + .humanoc），不是
上游 example.mjs 抄码；其中各例均已真接 hb_pc_* 校验/
声明面（Extract 等价 welcome 56/car 246/shafts 20/
anti-aliasing 764/taa 20/volumetric-fog 24/local-lights
109/ink-outline 23/auto-exposure 25/lens-flare 61/
custom-compose-shader 64/hdr 64/depth-of-field 67/post-processing 39/catapult 48
语义行）；相似度/
verify 口径见 SIMILARITY/BEVY_EXAMPLES 与 PLAYCANVAS_EVAL，
fast 帧永不进验收。

## welcome（demos/welcome → examples/playcanvas_welcome）

上游：example.mjs 540 行（含 thumbnail 2 文件共 3 文件）。
humanoc：main.rt 1000（真接 hb_pc_* + bob_fragment host 消费后，PC_DEMOS.md）+
gen.ml 163 + .humanoc 92 行。

依赖面（pc_ledger 清点 import 标识 36 个）：
AppBase/AppOptions/Asset/AssetListLoader/CameraFrame/Entity/
Layer/Mesh/MeshInstance/Geometry/RoundedBoxGeometry/
StandardMaterial/Color/Vec2/Vec3/math、组件系统
Camera/Light/Render/ScriptComponentSystem、handler
Texture/JsonHandler、常量 CULLFACE_FRONT/FILLMODE_FILL_WINDOW/
FOG_EXP2/LAYERID_UI/LAYERID_WORLD/LIGHTFALLOFF_INVERSESQUARED/
LIGHTSHAPE_RECT/RESOLUTION_AUTO/SHADOW_PCF5_32F/
TEXTURETYPE_RGBP/TONEMAP_NEUTRAL、createGraphicsDevice、
Mouse/TouchDevice（DOM，blocked）。
scripts/esm：CameraControls、PlanarRenderer（本地无源）。
资产：studio-env-atlas.png、area-light-luts.json（本地无资产）。
组件用面：render/light/camera/script。

映射/残余：程序几何真几何、area 软盒灯+sizeY、envAtlas
0.25 声明、planar 地面反射形态、fog exp2、bloom 标量已落；
hop/squash/眨眼平移缩放动画通道 blocked（静息姿态+clip
yaw 代偿）、轨道相机代偿、env atlas 真采样残差、
TONEMAP_NEUTRAL/vignette/TAA 无项目键。详 PLAYCANVAS_EVAL。

## car（demos/car-showcase → examples/playcanvas_car）

上游：example.mjs+camera-path+configurator-ui+material-sweep
1985 行。humanoc：main.rt 1000（真接 hb_pc_* + bob_fragment host 消费后，
PC_DEMOS.md）+ gen.ml 841 + .humanoc 319 + FAST.md 171 行。

依赖面（import 标识 36 个 + material-sweep 的 MeshInstance/
SHADERLANGUAGE_GLSL/WGSL、camera-path 的 Vec3）：
welcome 同款 App/组件系统/handler 面，另 ContainerHandler、
BoundingBox、Quat、CUBEPROJ_BOX、BLEND_NORMAL、
MASK_AFFECT_DYNAMIC/LIGHTMAPPED、WasmModule。
scripts/esm：CameraControls、PlanarRenderer（本地无源）。
资产：car-concept.glb（Draco+WebP，bob 拒绝→换 Khronos
原版 CarConcept 真载 109 节点）、car-showroom.glb（WebP
烘焙图残差）、car-showroom-env-atlas.png、area-light-luts.json。
组件用面：light/camera/script（车体为 container 节点铰链）。

映射/残余：真车+真展厅 GLB、条形 area 灯、envAtlas 2.6+
box-projection 声明、planar 地面/展台反射形态、无阴影
（shadowsEnabled=false）已登记；配置器 UI 排除、材质扫掠/
座舱飞行/门盖默认关闭、iridescence 无轴、WebP 烘焙图与
env 真采样残差。详 PLAYCANVAS_EVAL / FAST_PIPELINE。

## shafts（camera-frame/volumetric-fog-shafts → examples/playcanvas_volumetric_fog_shafts）

上游：example.mjs+controls.jsx 478 行。humanoc：main.rt 577
（线6 真接 hb_pc_* 后）+ gen.ml 256 + .humanoc 111 行。

依赖面（import 标识 29 个）：AppBase/AppOptions/Asset/
AssetListLoader/CameraFrame/Entity/StandardMaterial/Texture/
Color/Vec2/Vec3、Camera/Light/Render/ScriptComponentSystem、
Container/TextureHandler、ADDRESS_CLAMP_TO_EDGE/FILTER_LINEAR/
LIGHTFALLOFF_LINEAR/PIXELFORMAT_RGBA8/SHADOW_PCF3_32F/
TONEMAP_NEUTRAL、WasmModule、createGraphicsDevice、
Mouse/TouchDevice（blocked）；controls.jsx 的 @playcanvas/
pcui/react UI 面排除。scripts/esm：CameraControls（本地无源）。
资产：carbon-sphere.glb（本地无资产）。组件用面：
light（spot+omni）/render/camera/script。

映射/残余：体积雾光束形态 hb_volumetric_fog raymarch+
shadow atlas+upsample 已落（traced 可见、fast 近似登记）；
线6 真接 hb_pc_*（详 PC_DEMOS.md shafts 节）：PcApp 四
系统 + typed camera/light/render/script 行、bulb 材质
typed 值物化、carbon-sphere container 登记+ListLoader
停 Loading、Draco classify（used=bob-blocked/required
loud 拒，WasmModule 为 Draco 解码配置面）、LightingParams
atlas 4096/2048、CameraFrame 全参声明，共享 World
matched=7/foreign=1/alive=11，probes=20、Extract 等价
20 行不变，相似度 91±5 估不硬报。残余：上游
localIntensity 22 超 hb_pc_post validate 上限 16（loud
探针钉死、链按上限声明不冒充 1:1）、video cookie/
orbit+tumble/CameraControls 输入 blocked、controls UI
排除、真资产 carbon-sphere 未本地核验（程序几何/代偿
以 gen.ml 登记为准，不冒充真载）。

## anti-aliasing（camera-frame/anti-aliasing → examples/playcanvas_anti_aliasing）

上游：example.mjs 365 行。humanoc：main.rt 617 + gen.ml 847 +
.humanoc（线6 第4例，2026-12-31 pc-aa worktree 建成
86±5，2027-01-01 线6 整合入本树攻90 → 89±5，线5 攻90轮 → 90 恰线±5
37/27/26，恰线不硬报；ambient-occlusion 因
laboratory.glb Draco loud blocked 换例）。资产真载：
pbr-house.glb（House 03 PBR，Sketchfab CC BY 4.0）+
playcanvas-cube.glb + table-mountain-env-atlas.png，
pinned size+md5 fetch 不进仓。

映射/残余：PcApp 四系统 + house 716 render 实体
（defaultMaterial[_N]）+ cube canvas/play + pattern
标牌真程序几何（panel+13 bars）+ directional
light/camera typed 行 + CameraFrame 声明（ACES、
bloom、9 AA methods 表）+ LightingParams shadow
atlas 4096，共享 World matched=723、probes=16、
Extract 等价 764 语义行，bob traced spp4 854x480
verify ok 733 parts/3 lights。派生 house_colored.glb
保留真 images/samplers/textures 段、逐 part material
指回原 baseColorTexture（bob 1.4 真贴图；采样均色
降为 tint，slabob 1.3.3 忽略贴图须主树 bob）；
env-atlas 以模糊 backdrop 纹理面代偿。残余 blocked：
SMAA 执行（hb_pc_post 无 slot）/AA 方法切换/debug
views、CameraControls 输入、cube 动画（静态缩略图
姿态）、env-atlas IBL 真采样；150 帧交 Action。
build_example/gallery/traced 注册表已整合。

## taa（camera-frame/taa → examples/playcanvas_taa）

上游：example.mjs+controls.jsx 302 行。humanoc：main.rt
516（线7 真接 hb_pc_*）+ gen.ml 624 + .humanoc 69 行。

依赖面：AppBase/AppOptions/Asset/AssetListLoader/
CameraFrame/Entity/Color/Vec2/Vec3、Camera/Light/
Render/ScriptComponentSystem、Container/Texture/Script
handler、TEXTURETYPE_RGBP/TONEMAP_ACES/
FILLMODE_FILL_WINDOW/RESOLUTION_AUTO、
createGraphicsDevice、Mouse/TouchDevice（blocked）；
controls.jsx UI 面排除。scripts/esm：CameraControls
（本地无源）。资产：pbr-house.glb（House 03 PBR，
Sketchfab CC BY 4.0，716 primitive/2 材质/6 纹理，
无 Draco/WebP）、playcanvas-cube.glb、
table-mountain-env-atlas.png。组件用面：
render/light/camera/script。

映射/残余：house/cube 真资产 pinned fetch（size+md5，
不进仓）；house 按材质合并为 house_mat0/1（顶点/纹理
字节原样、根矩阵净恒等校验、10 个精确重复面去重使
bob verify 过；716 个 part=@node 会重解析 70MB GLB
716 次，实测 >4 分钟杀掉）；cube canvas/play 节点
patch scale 0.003+t=0 轨道位（屋后，同 thumbnail）。
线7 真接 hb_pc_*：PcApp 四系统 + typed
camera/light/render/script 行、三资产登记+ListLoader
停 Loading、env atlas 解析探针、LightingParams
atlas 4096、CameraFrame ACES/bloom0.02/TAA
jitter1/sharpness1/scale1 声明+链序探针，共享 World
matched=8/foreign=1，probes=16、Extract 等价 20 行，
bob traced spp8 preview 入 preview/png/，相似度
90 恰线±5（37/27/26，不硬报>90；2027-01-01 线6 攻90轮：机位回上游真值、backdrop 淡蓝天空+日晕右上+山脊提亮+前景 tan-olive+平面延 z[-18,20] 消底边带、bloom 0.04，AA 光照移植试弃白爆）。backdrop 程序天空/
山景/日晕代偿 env-atlas skybox（bob 无 env 天空采样）。
残余：TAA jitter/history/upscale 执行、cube 轨道/
旋转动画、CameraControls 输入、env IBL 真采样
blocked。整合已完成（8863b57：build_example 名单/
gallery/traced 注册表入树），旧「待协调者整合」
登记作废。

## volumetric-fog（camera-frame/volumetric-fog → examples/playcanvas_volumetric_fog）

上游：example.mjs+controls.jsx 418 行。humanoc：main.rt 544
+ gen.ml 409 + .humanoc 78 行（线5 第7例，2027-01-01，
与线4 第6例不同例；认领 e89d136）。

依赖面：AppBase/AppOptions/Asset/AssetListLoader/
CameraFrame/Entity/StandardMaterial/Color/Vec2/Vec3/Quat、
Camera/Light/Render/ScriptComponentSystem、
Container/Texture/ScriptHandler、SHADOW_PCF3_32F/
SHADOW_PCSS_32F/TEXTURETYPE_RGBP/TONEMAP_ACES、
createGraphicsDevice、Mouse/TouchDevice（blocked）；
controls.jsx UI 面排除。scripts/esm：CameraControls
（本地无源）。资产：terrain.glb（315176B md5
6dc8b7f4…，35 节点/8 材质/无纹理/无扩展）、
helipad-env-atlas.png（225024B md5 55f5ce77…），
pinned fetch 不进仓。组件用面：render/light/camera/script。

映射/残余：terrain 真资产按材质合并 terrain_mat0..7
（顶点/法线原样、节点平移烘焙、alpha0→1、mat4 504 个
精确重复三角去重使 bob verify 过）、12 朵真云 t=0
环姿态未洗牌、橙 pillar 程序盒；线5 真接 hb_pc_*：
PcApp 四系统 + typed camera/light/render/script 行、
两资产登记+ListLoader 停 Loading、env atlas 解析探针、
LightingParams PCSS atlas 2048、CameraFrame ACES/
sharpness0.5/bloom0.01/volumetric fog 全参声明+链序
探针，共享 World matched=12/foreign=1，probes=16、
Extract 等价 24 行，bob traced spp8 preview 入
preview/png/ verify ok 9 parts/2 lights，相似度
建例 88±5→现 90 恰线±5（35/28/27，线6攻90轮3去洗白：fog 0.03/exposure 0.68/深背景 (0.2,0.16,0.24) 雾散射呈金/暖 sun x4.2/fill 8/云雪 emissive 减半，恰线不硬报）。残余：fog
raymarch/HG/height/tint 分离、云轨道动画+洗牌、
CameraControls 输入、env IBL/天空真采样、PCSS 阴影
图、云 receiveShadows=false 逐节点 blocked；相机推近/
暖背景/填充/云雪 emissive 为登记校准。150 帧交 Action。

## volumetric-fog-local-lights（camera-frame/volumetric-fog-local-lights → examples/playcanvas_volumetric_fog_local_lights）

上游：example.mjs+controls.jsx 485 行。humanoc：main.rt 670
+ gen.ml 168 + .humanoc 162 行（线4 第6例，2027-01-01；
21469bb 注册进 build_example pc 名单）。

依赖面：AppBase/AppOptions/Asset/AssetListLoader/
CameraFrame/Entity/StandardMaterial/Color/Vec2/Vec3/Quat、
Camera/Light/Render/ScriptComponentSystem、
Container/Texture/ScriptHandler、SHADOW_PCF3_32F/
SHADOW_PCSS_32F/TEXTURETYPE_RGBP/TONEMAP_ACES、
createGraphicsDevice、Mouse/TouchDevice（blocked）；
controls.jsx UI 面排除。scripts/esm：CameraControls
（本地无源）。资产：terrain.glb（315176B md5
6dc8b7f4…，35 节点 part=@node scale0.3）+ 云
cloud 节点 4/9 克隆 + helipad-env-atlas.png，
pinned fetch 不进仓。组件用面：render/light/camera/script。

映射/残余：terrain 真资产 + pillar/bulb 程序几何；
线4 真接 hb_pc_*：PcApp 四系统 + typed
camera/light/render/script 行（moon/3 spots
volScat15/4 omnis）、两资产登记+ListLoader 停
Loading、LightingParams atlas 2048、CameraFrame
ACES/bloom0.015/TAA/volumetric fog local15/16
声明+链序探针，共享 World entities=55/
matched=54、probes=18、Extract 等价 109 行，
bob traced spp8 preview 入 preview/png/ verify
ok 44 parts/9 lights，相似度建例 86±5→现 90 恰线±5（35/28/27，线5攻90轮2 spot相位-35°，恰线不硬报；
低于 90 如实不硬报，pink 光束 t=0 姿态/无山体剪影）。残余：fog
raymarch/逐灯体积散射真执行、云动画、
CameraControls 输入、env IBL 真采样、PCSS
阴影图 blocked；preview/README.md 画廊行缺失登记待补；
SIMILARITY.md 分数行线5 攻90轮已补。150 帧交 Action。

## ink-outline（camera-frame/ink-outline → examples/playcanvas_ink_outline）

上游：example.mjs+controls.jsx 671 行。humanoc：main.rt
544 + gen.ml 560 + .humanoc（线4 第8例，2027-01-01）。
资产真载：house.glb（825860B md5 4f76290b…，2 节点/
White+WhiteAlpha MASK/无扩展）+ spark.png（7041B
39e243fe…）+ helipad-env-atlas.png，pinned fetch 不进仓。

映射/残余：house scale 100 节点补丁（字节原样）+
2506 精确重复三角退化去重使 bob verify 过；20 气泡
上游 LCG（seed 3）按调用序重放 t=0 姿态、4 tint
opacity 0.18（上游 0.3 校准）；120 火花粒子以 90
emissive 星 billboard 代偿 additive sprite；渐变
backdrop+雪地代偿 env sky。线4 真接 hb_pc_*：PcApp
五系统（Render/Camera/Light/ParticleSystem/Script，
上游原样）+ typed camera/light/render/script 行、
三资产登记+ListLoader 停 Loading、env atlas 解析
探针、LightingParams atlas 2048、CameraFrame
Neutral/bloom0.02/sceneColorGrab+depth 声明+链序
探针，共享 World matched=12/foreign=1，probes=16、
Extract 等价 23 行，bob traced spp8 preview 入
preview/png/ verify ok 9 parts/2 lights，相似度
建例 86±5→现 90 恰线±5（37/27/26，特征边ink几何代偿，恰线不硬报）。残余：ink 描边
pass 执行（hb_pc_post 无 slot，width3/depthThr0.002/
colorThr0.48 已登记）、气泡 iridescence/上升动画、
火花粒子运动、CameraControls 输入、env IBL 真采样
blocked。150 帧交 Action。

## auto-exposure（camera-frame/auto-exposure → examples/playcanvas_auto_exposure）

上游：example.mjs+controls.jsx 464 行。humanoc：main.rt
519 + gen.ml 443 + .humanoc（线4 第9例，2027-01-01）。
资产真载：fps-map.glb（10337532B md5 f50b50ae…，
11 part/KHR_materials_unlit/JPEG 烘焙贴图/无
Draco/WebP）+ morning-env-atlas.png（205402B
68ea41da…），pinned fetch 不进仓。

映射/残余：矩阵链（entity scale2 × Sketchfab × fbx
× part）烘焙进 POSITION/NORMAL、节点矩阵补丁恒等、
unlit 改写 emissiveTexture=自身烘焙贴图；entity
euler (-90,0,0) 双符号探针均使地图侧倒、chain 本身
Y-up 与缩略图一致，登记偏差不烘焙。sky 面代偿 env
sky，机位庭院侧拱门（上游出生点+步行后帧，登记
校准）。线4 真接 hb_pc_*：PcApp 六系统（Render/
Camera/Light/Script/Collision/RigidBody，上游原样）+
typed camera/render/script 行、character
collision/rigidbody/script presence + camera 子实体、
11 map part 静态 rigidbody+mesh collision presence、
两资产登记+ListLoader 停 Loading、unlit classify
supported 探针、LightingParams、CameraFrame
ACES2/samples4/bloom0.01/vignette aux 声明+链序
探针，共享 World matched=14/foreign=2，probes=16、
Extract 等价 25 行，bob traced spp8 preview 入
preview/png/ verify ok 12 parts/1 lights，相似度
建例 80±5→现 90 恰线±5（37/27/26，机位翻隧道侧，恰线不硬报）。残余：
AutoExposureEffect 直方图适应（无 slot，参数已
登记）、Ammo 物理/角色控制器/输入、env IBL 真采样、
vignette 执行 blocked。150 帧交 Action。

## lens-flare（camera-frame/lens-flare → examples/playcanvas_lens_flare）

上游：example.mjs+controls.jsx 553 行。humanoc：main.rt
634 + gen.ml 643 + .humanoc 105 行（线4 第10例，
2027-01-01；与线3 在建 custom-compose-shader 不同例）。
资产真载：aerial_rocks_02_diff_1k.jpg（254462B md5
1023e682…）+ 15 张 lens-flare shape PNG（glow_soft/
disc/rim、halo、iris_hexagon/round/pentagon/triangle、
spike_6、burst_star、glint、anamorphic_streak/glow、
spectrum_arc/smudge，逐个 pinned size+md5 在 gen.ml），
fetch 不进仓（全量资产克隆缓存见资产线 pc_assets）。

映射/残余：上游原语原样（ground 120×1×120 tiling12、
5 岩墙/柱 tiling3、3 灯 pole+emissive bulb、2 spot
mast+fixture 球近似登记）；flare 元素以真 shape 纹理
emissive alpha billboard 落 t=0 屏幕位（sun 轴 offset
0..2.6、lamp glow/spike、spot glow/streak/glint，共
25 元素），渐变 backdrop 代偿 DynamicSky 日落。线4
真接 hb_pc_*：PcApp 四系统（Render/Camera/Light/
Script，上游原样）+ typed camera/light/render/script
行（sun shadow2048/60、3 omni intensity2/range14、2
spot intensity6/range40 cone outer25/20 inner0.6×）、
16 纹理资产登记+ListLoader 停 Loading、rock gloss0.3/
bulb emissiveIntensity12 material 值物化、
LightingParams atlas 2048、CameraFrame Neutral/
samples4/bloom0.02/depth map 声明+链序探针，共享
World matched=50/foreign=1，probes=17、Extract 等价
61 行，bob traced spp8 preview 入 preview/png/
verify ok 42 parts/7 lights，相似度建例 83±5→现
90 恰线±5（37/26/27，恰线不硬报）。残余：LensFlareEffect
屏幕空间 pass+occlusion fade 执行（hb_pc_post 无
slot，billboard 代偿）、DynamicSky IBL/天空真采样、
spot sweep 动画、CameraControls 输入 blocked。
150 帧交 Action。

## custom-compose-shader（camera-frame/custom-compose-shader → examples/playcanvas_custom_compose_shader）

上游：example.mjs+controls.jsx 341 行。humanoc：main.rt
634 + gen.ml 469 + .humanoc 105 行（线3 第11例，
2027-01-01）。资产真载：apartment.glb（10961112B md5
1340e2e2…，Mirror's Edge Apartment CC BY-NC 4.0）+
love.glb（1606996B md5 e34ef9d4…，Love neon sign
CC BY 4.0）+ helipad-env-atlas.png（225024B md5
55f5ce77…），pinned fetch 不进仓。

映射/残余：apartment scale30 + love pos(-80,30,-20)
scale130 rotate(0,-90,0) emissive 黄，矩阵链烘焙进
顶点、spec-gloss 重写 PBR、烘焙 emissiveTexture
原样；51 part 真载（Cube.007_3 混凝土壳 + 7 alpha
玻璃面不载：bob 下遮挡室内，part 二分探针证，登记
残余）；host 相机校准入室内贴 thumbnail 构图。线3
真接 hb_pc_*：PcApp 四系统 + typed camera/render/
script 行（fov80 far1500）、三资产登记+ListLoader
停 Loading、spec-gloss/transmission classify
Supported、LightingParams atlas 2048、CameraFrame
Neutral/samples4/bloom0.03 blurLevel7/vignette aux
声明+链序探针，共享 World matched=53、probes=16、
Extract 等价 64 行，bob traced spp8 preview 入
preview/png/ verify ok 51 parts/1 lights，相似度
建例 85±5→现 90 恰线±5（37/27/26，vignette代偿面，恰线不硬报）。残余：
PixelationEffect compose chunk 执行（hb_pc_post 无
custom-effect slot，tile8/intensity0.5/LDR 已登记）、
vignette 参数、CameraControls 输入、env IBL 真
采样、love transmission blocked。150 帧交 Action。

## hdr（camera-frame/hdr → examples/playcanvas_hdr）

上游：example.mjs+controls.jsx 412 行。humanoc：main.rt
683 + gen.ml 483 + .humanoc 108 行（线3 第12例，
2027-01-01）。
资产真载：apartment.glb（10961112B md5 1340e2e2…，
CC BY-NC 4.0）+ love.glb（1606996B md5 e34ef9d4…，
CC BY 4.0）+ helipad-env-atlas.png（225024B md5
55f5ce77…）+ colors.webp（52272B md5 8a569a8f…）+
lut-blue.png（5399B md5 ee9b1271…，256x16 cube LUT），
pinned fetch 不进仓。

映射/残余：apartment scale30 + love pos(-80,30,-20)
scale130 rotate(0,-90,0) emissiveIntensity 200 粉
FF00BB，矩阵链烘焙、spec-gloss→PBR、烘焙
emissiveTexture 原样；51 part 真载（Cube.007_3 壳 +
7 玻璃面不载，同第11例探针）；host 低机位校准贴
thumbnail（上游原机位 bob 换算实测被立柱挡）。线3
真接 hb_pc_*：PcApp 七系统（Render/Camera/Light/
Script/Screen/Button/Element 上游原样）+ typed
camera/render/script 行（fov80 far1500、CameraControls
focus/sceneSize/move/zoom、PerspectiveCorrection）+
Screen/Element 实体声明（2D colors checker 不渲染，
UI 排除）+ 五资产登记/ListLoader 停 Loading +
spec-gloss/transmission classify + LightingParams
atlas 2048 + CameraFrame HDR/ACES/samples4/bloom0.03
blurLevel7/colorLUT+vignette aux 声明+链序探针，
共享 World matched=53、probes=17、Extract 等价
64 行，bob traced spp8 preview 入 preview/png/
verify ok 51 parts/1 lights，相似度建例 84±5→现
90 恰线±5（36/28/26，vignette代偿面，恰线不硬报）。残余：HDR present/
colorLUT（lut-blue intensity1.0）/vignette 执行、
2D checker、PerspectiveCorrection/CameraControls
输入、env IBL、love transmission blocked。
150 帧交 Action。

## depth-of-field（camera-frame/depth-of-field → examples/playcanvas_depth_of_field）

上游：example.mjs+controls.jsx 399 行。humanoc：main.rt
667 + gen.ml 789 + .humanoc 121 行（线4 第13例，
2027-01-01）。资产真载：apartment.glb（10961112B md5
1340e2e2…，CC BY-NC 4.0）+ love.glb（1606996B md5
e34ef9d4…，CC BY 4.0）+ cat.glb（3618192B md5
d8002cf3…，Egyptian Cat Statue CC BY 4.0，EXT_texture_webp
required、交错 stride-48 属性）+ helipad-env-atlas.png
（225024B md5 55f5ce77…），pinned fetch 不进仓。

映射/残余：apartment scale30 + love pos(-335,180,0)
scale130 emissiveIntensity 200 粉 FF00BB + cat
pos(-80,80,-20) scale80，矩阵/TRS 链烘焙 x0.01 整场
米制（线3：破 bob aperture [0,1]m 封顶、上游 cm 尺度
无可见景深）、spec-gloss→PBR、
烘焙 emissiveTexture 原样、cat webp 经 ffmpeg 转 PNG
真像素（bob 无 webp 轴，缺 ffmpeg 大声失败）、cat
metallic 1→0.2/roughness 0.55 校准（无 env 反射会黑金属）；
51 part 真载（Cube.007_3 壳 + 挑台板 Plane.016_0 切猫头
+ 7 玻璃面不载）；host 机位校准贴 thumbnail（上游原机位
bob 换算实测立柱挡猫）。线4 真接 hb_pc_*：PcApp 四系统
+ typed camera/render/script 行（fov80 far1500、
CameraControls focus 猫）+ 四资产登记/ListLoader 停
Loading + spec-gloss/transmission Supported、webp
BobBlocked classify + LightingParams atlas 2048 +
CameraFrame ACES/samples4（TAA 关）/bloom0.03 blurLevel7/
vignette+DOF aux 声明+链序探针，DOF 由 bob thin-lens
aperture 0.12/focus 2.25 真执行（线6二轮：前景/背景虚化加深、猫锐），
机位 (-0.33,-2,0.83) 猫 ~48% 高贴 thumbnail、exposure
1.0/fill 3.5 暖/bloom 0.35/背景 (0.38,0.36,0.34)，共享 World
matched=54、probes=16、Extract 等价 67 行，bob 1.4
traced spp8 preview 入 preview/png/ verify ok 52
parts/1 lights，相似度 80→88→现 90 恰线±5
（37/27/26，不硬报 >90）。
残余：DOF kernel 参数（aux flag only，bob thin-lens
执行）/vignette 执行（alpha billboard 代偿）、粉 love
光晕被西墙挡出画、左黑黄面板+天花管线/百叶偏锐、
CameraControls 输入、env IBL、love transmission blocked。
150 帧交 Action。

## post-processing（camera-frame/post-processing → examples/playcanvas_post_processing）

上游：example.mjs+controls.jsx 1057 行。humanoc：
main.rt 740 + gen.ml 946 + .humanoc 81 行（线4
第14例，2027-01-01；选例理由：未建 camera-frame
仅 ambient-occlusion/dynamic-sky/post-processing，
前两者 laboratory/tropical-island GLB Draco 压缩
bob 拒载 loud blocked，真资产禁代理，故选本例）。
资产真载：area-lights-room.glb（717712B md5
24b93bf4…，5 节点/5 材质/无扩展）+ statue.glb
（1333600B md5 d855acab…，8 节点/5 网格/1 材质/
2 jpeg）+ roboto-regular.json + 7 lens-flare
shape PNG + 5 cube-LUT PNG，pinned fetch 不进仓。

映射/残余：room 节点平移、statue 上游实体变换
（pos (-4,0.55,0.8)/euler Y25/scale 0.12） over
TRS 链烘焙，材质原样，精确重复三角去重；
三色门板/红白球/orb 上游原语原样（orb
thumbnail 帧轨道姿态 t=8.75 登记校准）；bob glTF
emissive 加载死（隔离探针 factor/texture/
strength 变体全黑）且 box/sphere 索引 prepend+rev
绕序翻转杀 emissive（探针证），门/orb 拆单件
matte part + host mat emission override
（emission 1.2/2），绕序已修；vignette alpha
渐变 billboard 代偿。线4 真接 hb_pc_*：PcApp
六系统（Render/Camera/Light/Script/Screen/
Element 上游原样）+ typed camera/light/render/
script 行（sun/3 door spots/orb omni 上游值）+
Screen/2 text Element presence（2D 不渲染）+
15 资产登记/ListLoader 停 Loading +
LightingParams atlas 2048 + CameraFrame ACES/
MSAA4/bloom0.03 blur6/vignette aux 声明、其余
面板（SSAO/DOF/fog/flare/auto-exposure/grading/
enhance/LUT/fringing/SMAA/TAA）上游默认关逐项
声明关+链序探针，共享 World matched=24/
foreign=4、probes=22、Extract 等价 39 行，bob
traced spp8 preview 入 preview/png/ verify ok
17 parts/6 lights，相似度 88±5 估（36/26/26，
低于 90 如实；门色偏饱和吹白、窗偏亮蓝、两侧
偏暗、地板光格偏亮）。残余：post 效果执行
（面板默认关）、vignette pass、CameraControls
输入、orb 轨道动画、2D 文字 blocked。150 帧
交 Action。

## catapult（demos/catapult → examples/playcanvas_catapult）

上游：example.mjs+controls.jsx 2539 行。humanoc：
main.rt 547 + gen.ml 832 + bake_catapult.ml 477 +
.humanoc 99 行（线5 第15例，2027-01-01；选例理由：
优先 demos 未建，villa-sales 为 GSplat .sog bob
拒载，故选 catapult 真 GLB+VAT）。资产真载：
catapult.glb（4233364B md5 2cac2308…，40 节点/
3 skinned 网格/3 材质/7 webp，EXT_texture_webp
required）+ lumberjack.vat（2202456B md5
ea3330f8…，PVAT 3068 顶点/77 帧 Walk），pinned
fetch 不进仓。

映射/残余：catapult Shot clip t=0 离线 skin
（JOINTS/WEIGHTS+IBM）+ 实体变换（pos (0,14,2)/
scale 0.026/yaw166 aimYaw14）烘焙、webp→PNG 真
像素；crowd VAT quant16 vertex-major 解码
（pos+oct normal）5 阵型×30 静态 Walk 帧；地形
terrainHeight 公式原样（232×170）+ 520 树/石
（seeded LCG 替 Math.random 登记）+ 预测弧/
blast 环 r18/impact 环 r2.2 emissive 管；
bob part 路径忽略 baseColorTexture（隔离探针证：
纹理地形/backdrop 渲白），地形 palette 量化 12
factor 色桶、backdrop 12 emissive 色带+sunglow、
crowd/catapult factor 色（纹理保留）。线5 真接
hb_pc_*：PcApp 七系统（Render/Camera/Light/
Script/Anim/Screen/Element 上游原样）+ typed
camera/light/render/script 行 + Anim/Screen/
Element presence（HUD 2D 不渲染）+ 两资产登记/
ListLoader 停 Loading + webp required BobBlocked
loud 探针/specular Supported + LightingParams
PCF3 atlas 2048 + CameraFrame Neutral/sharpness
0.4/bloom0.07 blur4/volumetric fog 全参声明+链序
探针，共享 World matched=36/foreign=3、probes=15、
Extract 等价 48 行，bob traced spp8 preview 入
preview/png/ verify ok 33 parts/2 lights，相似度
82±5 估（34/24/24，低于 90 如实；树锥均匀密、
远山平棕、无光束/长影、palette 斑块）。残余：
游戏循环/输入/瞄准/发射/爆炸、crowd 行军动画、
火球飞行+omni、DynamicSky IBL、fog raymarch
执行 blocked；build_example/gallery/traced 注册
待协调者整合（本线只改新例+preview+台账行）。
150 帧交 Action。

## splash-one（demos/splash-one → examples/playcanvas_splash_one）

上游：7 文件 13258 行。humanoc：main.rt 576 +
gen.ml 953 + .humanoc 151 行（线5 第16例，
2027-01-01；ocean-assault 原认领与线4在建撞例
让出后改选）。资产真载：experimental-fighter.glb
（5044052B md5 347654e0…，67 mesh 节点/7 材质/
3 jpeg 无扩展）变换链烘焙（jet (0,720,0) bank
-4°），pinned fetch 不进仓；frigate/地形纹理/
flare 资产登记 ListLoader 不解码。

映射/残余：地形 _rawHeight 公式 verbatim（imul
梯度噪声、continent/hills/ridged/massifs/ring，
seed 4177/heading 4.45 固定帧替上游随机登记，
140×135 网格 x[-7000,7000] z[-11000,2500] 截断
登记）12 palette 桶替层 shader、水面/云椭球/
天空 8 色带/尾迹/nav 光代偿。PcApp 七系统
（Render/Camera/Light/Script/Screen/Element/
Button 上游原样）+ typed camera（fov60 near3
far60000）/light（PCF3 2048/2400 bias0.4/0.6）
/render 行 + HUD presence（2D 排除）+ 25 资产
登记/ListLoader 停 Loading + LightingParams
PCF3 atlas2048 + CameraFrame ACES/MSAA4/
sceneDepth/sharpness0.25/bloom0.025 blur7/
vignette aux 声明+链序探针，共享 World
matched=96/foreign=2、probes=14、Extract 等价
108 行，bob traced spp8 preview 入 preview/png/
verify ok 93 parts/2 lights，相似度 81±5 估
（33/24/24，低于 90 如实；云卡通平、天空色带、
田块平无树、海面饱和）。pc fast 本地抽样卡
build_example pc 名单未注册（待协调者）+
render --fastpl 直验卡 hb_gpu spirv_lit_gate
selftest gated count（他线 WIP），精确登记；
批量 census/150 帧交 Action，fastpl 不进
preview/台账。残余：游戏循环/武器/HUD/音频/
DynamicSky IBL/体积云/水深 shader/地形层
shader blocked。

## ocean-assault（demos/ocean-assault → examples/playcanvas_ocean_assault）

上游：4 文件 1905 行。humanoc：main.rt 469 +
gen.ml 324 + .humanoc（线4 第16例，2027-01-01；
14/15 并行线已建顺延，线5 撞例让出）。资产真载：
ocean-assault.png atlas（11843B md5 5c443db3…，
512x304）+ ocean-assault.json 帧表 + sounds
mp3/json，pinned fetch 不进仓。

映射/残余：192x256 正交精灵射击 thumbnail 帧构图
作 3D 平面纹理 quad（192x108 横裁登记），sea
tile64 平铺、island、shadows offset(+6,-8)
opacity 0.38、boss/boat/4 dart/player/orbs/shots
帧矩形 verbatim，emissiveTexture+baseColorTexture
alpha MASK。线4 真接 hb_pc_*：PcApp 三系统
（Camera/Sprite/Sound 上游原样）+ typed
camera（orthoHeight128 near1 far100 clear
#2659a8）/sprite（sea tiled animated waves 7fps）
行 + 三资产登记/ListLoader 停 Loading +
LightingParams + CameraFrame 默认声明+链序探针，
共享 World matched=6/foreign=1、probes=13、
Extract 等价 17 行，bob traced spp8 preview 入
preview/png/ 4 parts/1 lights，相似度 91±5 估
（38/26/27，估不硬报；海面偏亮、tile 接缝）。
pc fast 本地抽样 census --only：gpu-scene package
导出 ok draws4，probe BLOCKED exit3 无 Vulkan
ICD 精确登记，批量 census 交 Action，fastpl
帧不进 preview/台账。残余：玩法/输入/精灵动画/
音频/HUD(2D排除) blocked。150 帧交 Action。

## dynamic-sky（camera-frame/dynamic-sky → examples/playcanvas_dynamic_sky）

上游：example.mjs+controls.jsx 433 行。humanoc：
main.rt 509 + gen.ml 382 + .humanoc（线4 第17例，
2027-01-01；splash-one/villa-sales 线5认领）。
资产：tropical-island.glb（6202860B md5
2f3d0f94…，Draco-required bob 拒载 loud-blocked，
真资产禁程序化代理故岛主体缺席登记）+
normal-map.png/caustics.jpg 真纹理，pinned
fetch 不进仓。

映射/残余：上游水盘 radius1200 y=-0.62 真
normal/caustics 纹理 + 日落天空 8 色带
matte+mat emission/sunglow 代偿 DynamicSky，
相机上游原值。线4 真接 hb_pc_*：PcApp 四系统
（Render/Camera/Light/Script 上游原样）+ typed
camera（fov60 far3000）/light（shadow2048
distance120）/render/script 行 + 三资产登记/
ListLoader 停 Loading + Draco required classify
loud 拒探针 + LightingParams atlas2048 +
CameraFrame Neutral/bloom0.02 blur8 声明+链序
探针，共享 World matched=12/foreign=1、
probes=15、Extract 等价 32 行，bob traced spp8
preview 入 preview/png/ 10 parts/1 lights，
相似度 56±5 估（18/18/20，低于 90 如实；岛
主体缺席、天空色带平淡）。pc fast 本地抽样
census --only fail exit1：gpu-scene-export
material channel emissive 无 Extract face 精确
登记，批量 census 交 Action，fastpl 帧不进
preview/台账。残余：岛 Draco/DynamicSky/
AutoExposure/Water shader/CameraControls
blocked。150 帧交 Action。

## villa-sales（demos/villa-sales → examples/playcanvas_villa_sales）

上游：example.mjs+controls.jsx 1561 行。humanoc：
main.rt 394 + gen.ml 708 + .humanoc（线5 第17例，
2027-01-01；ocean-assault 与线4在建撞例让出，
splash-one 为第16例）。资产真载：
saint-germain-villas.sog（8713109B md5 c4564e07…，
SOG v2 500000 splats，SAINT GERMAIN - POMPERTUZAT
by Stephane Agullo CC BY-NC 4.0），pinned fetch
不进仓，gen.ml 按 gsplat-sog-data.js 解码
（means 16bit log 反量化 sign*(exp(|n|)-1)、
scales/sh0 codebook、entity euler (180,0,0) 翻转），
stride6 alpha>0.3 界内 77203 splat 相机朝向
billboard（尺寸=最大 scale 轴，4096 色 palette
纹理 emissive+base；抽样/billboard 代偿登记，
bob 无 GSplat 光栅器，shN 高阶带未解码）。
overlay skins 按 CAPTURE 9 栋 rects 建墙+gable
屋顶（available 2/4/6/7/9 mint、sold grey 半透明
emissive，外扩 0.4，groundY 1.6；depthTolerance
skin shader blocked）。相机上游 (-75.89,40.83,-20)
focus (-7.25,3,-0.75) fov38 near0.5 far500
clear 近黑 TONEMAP_LINEAR，host 机位拉近校准。
线5 真接 hb_pc_*：PcApp 四系统（Render/Camera/
Script/GSplat 上游原样）+ typed camera/gsplat
（asset 行）/render/script + 1 gsplat 资产登记
ListLoader 停 Loading + Texture/Script/GSplat
handlers + CameraFrame sceneDepth 声明，共享
World matched=6/foreign=1、probes=10、Extract
等价 18 行，bob traced spp8 preview 入
preview/png/ 3 parts/2 lights，相似度 78±5 估
（32/23/23，低于 90 如实；billboard 像素化、
overlay 平、黑边大、树/路粗）。pc fast 本地
抽样（VK_ICD_FILENAMES SwiftShader 软件 Vulkan）：
splash-one 真出图 ok 854x480 draws=93
covered=16.6% draw 4.29s（flat shading，非验收
帧不进 preview）；villa-sales 卡 reversed draw
order depth probe 24/1639680 bytes differ
（半透明 overlay 深度），exit1 精确登记，批量
census 交 Action。残余：GSplat 光栅/排序/shN、
overlay depth shader+picking、CameraControls、
tree wind、销售 UI(2D排除) blocked。150 帧交
Action。

## 残余

- 未建（ambient-occlusion Draco 拒载）；
  其余例多有形态子面但无独立例与对照帧，
  不计完成。已建 19/20（线4 ocean-assault
  第16例/dynamic-sky 第17例、线5 splash-one
  第16例并行编号撞号登记）。
- 已建未达 90：post-processing 88±5（线4第14例）、catapult 82±5（线5第15例）、splash-one 81±5（线5）、villa-sales 78±5（线5第17例）、dynamic-sky 56±5（线4第17例，岛 Draco 缺席）；ocean-assault 91±5 估不硬报；
  恰 90 十一例 ±5 不硬报达标/不硬报
  >90。local-lights
  的 preview/README.md 画廊行仍缺失，登记
  待补（本线只改台账）。
- scripts/esm 与 examples/assets 已补检出
  清点（PC_LEDGER/PC_ASSETS）；CameraControls/
  PlanarRenderer 执行仍 blocked。
- 各例均非 bevy 自有节，不入 bevy 275 分母；bob traced
  唯一验收，fast/GPU 帧不进 preview/相似度/verify。
