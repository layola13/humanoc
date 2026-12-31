# PlayCanvas examples 映射台账（线8，线7复算，playcanvas 分支）

2026-12-31，线7台账复算（基线 5a28ee7，线7/8 复算）：examples 清点
复跑与首版逐数一致；welcome/car 已真接 hb_pc_* 框架面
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
| camera-frame/anti-aliasing | 4 | 365 | examples/playcanvas_anti_aliasing | 已建例（下表，线6 第4例 2026-12-31） |
| camera-frame/auto-exposure | 4 | 464 | — | 未映射 |
| camera-frame/custom-compose-shader | 4 | 341 | — | 未映射 |
| camera-frame/depth-of-field | 4 | 399 | — | 未映射 |
| camera-frame/dynamic-sky | 4 | 433 | — | 未映射 |
| camera-frame/hdr | 4 | 412 | — | 未映射（HDR present 形态有） |
| camera-frame/ink-outline | 4 | 671 | — | 未映射 |
| camera-frame/lens-flare | 4 | 553 | — | 未映射 |
| camera-frame/post-processing | 4 | 1057 | — | 未映射（bloom 标量面有） |
| camera-frame/taa | 4 | 302 | examples/playcanvas_taa | 已建例（下表，线7第5例） |
| camera-frame/volumetric-fog | 4 | 418 | examples/playcanvas_volumetric_fog | 线5认领建第7例（2026-01-01，与线4第6例不同例；terrain.glb 真资产 pinned fetch 不进仓，hb_volumetric_fog 形态面已有）；认领≠已建 |
| camera-frame/volumetric-fog-local-lights | 4 | 485 | hb_volumetric_fog local_light | 形态落地，未建独立例 |
| camera-frame/volumetric-fog-shafts | 4 | 478 | examples/playcanvas_volumetric_fog_shafts | 已建例（下表） |
| demos/car-showcase | 6 | 1985 | examples/playcanvas_car | 已建例（下表） |
| demos/catapult | 4 | 2539 | — | 未映射（物理/VAT 面 blocked） |
| demos/ocean-assault | 6 | 1905 | — | 未映射（音频/游戏逻辑面） |
| demos/splash-one | 9 | 13258 | — | 未映射（地形/音频/HUD 面） |
| demos/villa-sales | 4 | 1561 | — | 未映射 |
| demos/welcome | 3 | 540 | examples/playcanvas_welcome | 已建例（下表） |

已建例 5/20，未映射 15/20（另 volumetric-fog 两例仅
crate 形态面，不算建例）。已建例是形态重建（main.rt +
gen.ml + .humanoc），不是上游 example.mjs 抄码；其中
五例均已真接 hb_pc_* 校验/声明面（Extract 等价
56/246/20/20/831 语义行）；相似度/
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
89±5 估（36/27/26，不硬报）。backdrop 程序天空/
山景/日晕代偿 env-atlas skybox（bob 无 env 天空采样）。
残余：TAA jitter/history/upscale 执行、cube 轨道/
旋转动画、CameraControls 输入、env IBL 真采样
blocked；待协调者整合：build_example.ml pc_example
名单加 playcanvas_taa（线7 未碰共享文件，本地按同
规格手动编译验证）+ preview 画廊行。

## anti-aliasing（camera-frame/anti-aliasing → examples/playcanvas_anti_aliasing）

上游：example.mjs 365 行。humanoc：main.rt 677 +
gen.ml 677 + .humanoc 886 行（线6 第4例，2026-12-31；
靠前例 ambient-occlusion 因 laboratory.glb Draco loud
blocked 换例，见总表）。依赖面：AppBase/AppOptions/
Asset/AssetListLoader/CameraFrame/Entity/
StandardMaterial/Color/Vec3、Render/Camera/Light/Script
四系统、Texture/Container/Script handler、CameraControls
script（存在性+属性逐字，输入 blocked）。资产真载：
pbr-house.glb（House 03 PBR，Sketchfab CC BY 4.0）+
playcanvas-cube.glb + table-mountain-env-atlas.png，
pinned size+md5 fetch 不进仓。

映射/残余：PcApp 四系统 + house 716 render 实体
（defaultMaterial[_N]）+ cube canvas/play + pattern
标牌真程序几何（panel+13 bars，bar 宽 x2 登记）+
directional light/camera typed 行逐字上游（fov80
ACES）+ CameraFrame 声明（bloom 0.02、9 AA methods
表作数据探针）+ LightingParams shadow atlas 4096，
共享 World matched=723、probes=16、Extract 等价
831 语义行，bob traced spp4 854x480 verify ok
766 parts/3 lights，相似度 86±5（构37/光24/色25，
未达 90 如实报）。bob 不应用 house baseColorTexture
（多变体探针全灰），gen.ml 以 OCaml baseline JPEG
DC 解码采样真贴图逐 part UV 均色派生
house_colored.glb（几何段逐字节同、逐 part 平色
登记偏差，非程序化代理）。env-atlas IBL 无 bob 面：
32 sky bands+双层山影+area fills 代偿。残余 blocked：
SMAA 执行（hb_pc_post 无 slot）/AA 方法切换/debug
views、CameraControls 输入、cube orbit/rotate 动画
（静态 t=2.37s 缩略图姿态，标牌/cube 缩略图构图
移位登记）、env-atlas 真采样、house 逐纹素贴图；
150 帧 verify 交 GitHub Action 不冒充。

## 残余

- 15/20 未映射；camera-frame 其余 9 例多有形态子面
  （SSAO/HDR/bloom）但无独立例与对照帧，不计完成。
>>>>>>> 29f0d1b (line6 pc examples #4 camera-frame/anti-aliasing built: true pbr-house 716 parts + playcanvas-cube + pattern sign, pinned fetch size+md5 never committed, hb_pc_* PcApp 4 systems typed rows + 3 assets ListLoader Loading + LightingParams4096 + CameraFrame ACES/bloom0.02/9 AA methods declared, shared World matched=723 probes=16 Extract equiv 831 lines, bob traced spp4 854x480 preview verify ok 766 parts/3 lights, similarity 86+-5 (37/24/25) below 90 honest; bob ignores house baseColorTexture (probed grey) so gen.ml OCaml JPEG DC decode samples true texture per-part UV mean colour into derived house_colored.glb (geometry byte-identical, flat-colour deviation registered); env-atlas compensated sky bands/mountains/fills, SMAA exec/AA switching/CameraControls input/cube animation blocked, ambient-occlusion Draco loud blocked swapped; tools/humanoc.ml staging dedup per distinct file (716 parts one GLB), traced registry +pan_orbit_camera_ortho drift line; 150f verify to Action, bob traced sole acceptance)
- scripts/esm 与 examples/assets 补检出后，须复跑
  pc_ledger 并更新依赖面；CameraControls/PlanarRenderer
  至今只有用面登记、无源码清点。
- 五例均非 bevy 自有节，不入 bevy 275 分母；bob traced
  唯一验收，fast/GPU 帧不进 preview/相似度/verify。
