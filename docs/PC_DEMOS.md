# PC_DEMOS — welcome / car demos 对齐 hb_pc_* 框架面（线8）

2026-12-31，分支 `playcanvas`。对象（只读对照，不抄资产/代码文本）：
`~/workspace/refs/playcanvas/examples/src/examples/demos/welcome/example.mjs`
（540 行）与 `demos/car-showcase/{example,camera-path,configurator-ui,material-sweep}.mjs`
（1155+147+403+280 行），PlayCanvas MIT。落点：
`examples/playcanvas_welcome/`（main.rt 776 行）、
`examples/playcanvas_car/`（main.rt 841 行 + FAST.md）。
上游清点总表见 `docs/PC_EXAMPLES.md`，视觉/代偿口径见
`docs/PLAYCANVAS_EVAL.md` 与两例 `.humanoc` 头；本文只做一件事：
把两例每个上游构造对齐到已落地的 `hb_pc_*` 七 crate 框架面，
并登记缺口。**bob traced 仍是唯一验收真相；fast 帧不进
preview/画廊/相似度/verify**（car 的 fast 链见其 FAST.md）。

## 诚实口径：已接线 ≠ 已执行（G0 已接，执行面仍 blocked）

两例已真接 `hb_pc_*`（welcome 线1、car 线2，2026-12-31）：
`examples_rattle/build_example.ml` 对两例条件加七 crate 依赖图
（其余示例保持瘦图），setup 先建 `PcApp::with_systems`
四系统 + typed 行 + 材质/资产/post/renderer 校验声明，
再走 `hb_example_host` spawn → Extract `.humanoc` → bob traced。
host bundle attach 到 PcApp 实体本身（同 Entity 载 pc.* +
host 组件），Extract 前同实体对应校验（含未知 kind 等负探针）；能由 typed 行/校验面派生的 host
值已派生（防双真相），标定代偿值仍是命名常量并逐行登记。
**接线不等于执行**：共享 World 已落（线4）：ExampleScene
注册进 PcApp 的 HumanApp，host attach 同实体、PcApp-only 结构
foreign 登记、Extract 读同一 World，全局 host shim 两例不用；资产真抓取、
script 执行、planar/LTC/PCF/post GPU 执行仍 blocked，
bob traced 仍是唯一验收，下表逐行登记。

状态词：`已接` = 示例真调用该面且校验/探针在 setup 内真跑；
`声明` = 值/语义已在例中声明且 host/bob 有对应物；
`blocked` = 面或 bob 无对应，登记不假修；
`排除` = UI/DOM（用户 2026-12-31：3D only）。

## 框架面总览（七 crate 对两例的覆盖）

| hb_pc_* | 上游面 | 两例用到的部分 | 状态 |
|---|---|---|---|
| hb_pc_core | core/math（Vec2/3/4、Quat、Mat4、Color、math、Curve、Rng） | 坐标/颜色/lerpAngle/随机 hop 间隔 | welcome 已接 Color hex 解析；坐标仍字面量 |
| hb_pc_framework | AppBase/AppOptions/Entity/ComponentSystemRegistry（23 kind，ecs id 2000 段） | 仅 render/camera/light/script 四系统；root/层级/enabled | 两例已接 presence+typed 行；host Extract 并行 |
| hb_pc_graphics | platform/graphics（device/buffer/texture/shader/state，Null 后端 executed=false） | createGraphicsDevice、Mesh.fromGeometry、TEXTURETYPE_RGBP | blocked 执行（真 GPU 在 hb_gpu，未接此面） |
| hb_pc_material | StandardMaterial 279 参数注册表 + chunk 登记 + env 解析 + typed 值存储 | diffuse/gloss→roughness/metalness/clearCoat/emissive/opacity/blend/cull、envAtlas+skyboxIntensity+box 投影 | 两例已接 typed 值物化 + env 解析 + bob_lower 片段 host 真消费（线3：welcome 派生值全由片段解析，car 片段与 gen.ml 声明对账）；vertexColorGamma/bumpiness 无 typed 槽 loud 残余 |
| hb_pc_renderer | forward frame pass 序、LightingParams、shadow/cookie atlas、world clusters | areaLightsEnabled、shadowType/atlas、shadowsEnabled=false、layers/floorLayer、light mask | welcome 已接 LightingParams/layer composition 声明；无 atlas/cluster pass |
| hb_pc_asset | Asset/AssetListLoader/AssetRegistry、handler 清单、glTF 扩展注册表（23）+加载计划 | envAtlas/luts/car/room 四资产、container 实例化、Draco/WebP | 两例已接登记+ListLoader；fetch/真解析 blocked |
| hb_pc_post | CameraFrame pass 链（阶段序+compose 槽+内置注册序） | TONEMAP_NEUTRAL、bloom、vignette、TAA、volumetricFog（car） | 两例已接 CameraFrame 声明+链序探针；无 GPU 执行 |

## welcome（demos/welcome → examples/playcanvas_welcome）

线1真接（2026-12-31）：setup 先跑 `build_pc_scene()`——
`PcApp::with_systems([Render,Camera,Light,Script])` 建 30 实体
（root + 上游结构；host 18 part + camera + 3 light 共 22 guid
一一对应，PcApp-only 8 个为 root/cube/backdrop/eye 与 softbox
父级/reflection camera）、presence + typed camera/light/render/
script 行、9 材质 typed 值物化（线6：StandardMaterialValues
by-name setter 存储+读回，host 派生值改读存储值）、env/luts
登记 + ListLoader、renderer lighting/layer 与 post
CameraFrame 声明，75 探针（线6 前 60）
（含未知 kind/未注册系统/重复组件/未知与已移除材质参数/
未知资产类型/重复资产/post 越界等负探针）Extract 前真跑。
host 派生值：camera fov、light/glow 色、roughness=1-gloss、
clearcoat、metallic、glow emission、env intensity；
标定代偿（area power70、fog0.02、bloom0.35、exposure0.25、
logo emissive 强度2.5 等）为 `HOST_*` 常量并与上游声明
approx 对账。Extract 语义行不变（56 行等价绿）。

| 上游构造 | hb_pc_* 面 | 现例对应物 | 状态/缺口 |
|---|---|---|---|
| AppBase+AppOptions（Render/Camera/Light/Script 四系统，Texture/Json handler） | hb_pc_framework `PcApp::with_systems` 子集注册 + hb_pc_asset handler 清单 | PcApp 真建四系统；ResourceLoader 只注册 texture/json handler 并探针 container 不在集内；host 场景并行 | 已接 G0；handler 真解析 blocked |
| createGraphicsDevice + FILLMODE_FILL_WINDOW/RESOLUTION_AUTO/maxPixelRatio | hb_pc_graphics device 描述（Null） | 固定 854x480 Extract 渲染；graphics crate 在依赖图内但例中未调用 device 面 | blocked 执行；canvas/DOM 排除 |
| Mouse/TouchDevice + CameraControls（orbit/zoom、pitch/zoom range、fitFov） | framework script typed 行（类型注册+实例+属性） | CameraControls 类型/实例真建（focusPoint/enableFly/enablePan/pitchRange/zoomRange 属性）；静态相机 (0.85,-3.6,1.25)→(-0.12,0,0.48) 代偿，fov 由 typed 行派生 | script presence 已接；输入+执行 blocked |
| Asset env-atlas（texture, RGBP, mipmaps:false）+ luts（json）+ AssetListLoader | hb_pc_asset Asset/ListLoader 状态机；hb_pc_material `resolve_env` | 两资产真登记（上游 url/type，env data 记 RGBP/mipmaps:false）+ ListLoader tracker；无本地文件，状态机停在 Loading（探针钉死，不假 complete） | 已接 G3 登记；真抓取/解码 blocked |
| scene.envAtlas + skyboxIntensity 0.25 | hb_pc_material env 面（resolve_env/process_environment） | env 解析探针（reflection/ambient=EnvAtlas、intensity 适用）后派生 host `set_environment("studio",0.25,None)`；environment=studio:0.25 + area fill 代偿 | 已接校验+派生；bob 无 env 真采样 |
| scene.fog FOG_EXP2 density 0.035 color #263034 | framework PcFogData typed 行（camera fog） | exp2/色/密度真落 typed 行并读回探针；host `set_fog(0.02)` 标量代偿 | typed 已接；bob 无 exp2 型/色键 |
| Layer Floor（insert 1）+ render.layers / camera.layers（含 LAYERID_UI） | framework typed layers + hb_pc_renderer Composition/LayerDef/render actions | Floor layer（例内 id1000，上游自动分配只位置语义）composition insert 探针；floor render layers=[Floor]、主相机 [World,Floor,UI]、反射相机 [World]、light [World,Floor] 真落行；render actions 反射相机先行探针 | 已接 typed+声明；UI layer 排除，bob 无 layer 执行 |
| StandardMaterial createMaterial（diffuse/useMetalness/metalness0/gloss） | hb_pc_material StandardMaterialValues by-name setter | 9 材质逐字段物化存储+读回+dirty/update 探针（G2，线6）；host roughness/metallic/clearcoat/glow 改读存储值（round6 保 Extract 拼写） | 已接存储+派生；落 bob 未做，vertexColorGamma 无槽 loud 残余 |
| body：RoundedBoxGeometry+顶点色渐变 #ffab45→#f06530、diffuseVertexColor、clearCoat0.6/clearCoatGloss0.9、gloss0.75 | material clearCoat/clearCoatGloss/diffuseVertexColor/vertexColorGamma 参数校验；render typed 行 | gen.ml 真几何 GLB + gradient.png 代偿顶点色；override clearcoat/roughness 由声明派生 | 已校验代偿；顶点色通道无 host 键 |
| logo chevron Mesh.fromGeometry ×4、emissive #fff2e6 intensity8 | material emissive/emissiveIntensity 校验；render typed 行 ×8 | 上游 4 logo 实体 host 拆 8 part，PcApp 8 实体 guid 对应；emissive 色 approx 对账、强度 host 2.5 标定（非上游 8） | 已校验；强度标定非 1:1 |
| eyes/sparkle/cheeks（sphere 缩放、useLighting=false、emissive WHITE） | material useLighting/emissive 校验；render typed 行（sphere，sparkle cast=false） | boned part + override（sparkle emission2.0 标定）；pupil/cheek 色 approx 对账、roughness 派生 | 已校验代偿 |
| backdrop sphere（cull CULLFACE_FRONT、useLighting=false、scale120）+ floor plane scale200 castShadows=false | material cull enum 校验；render typed 行 | backdrop 实体真建（render sphere/cast=false），host 无 part（background+fog 代偿）；floor gloss0.93→roughness0.07 派生 | 已接实体+校验代偿 |
| cube.forEach receiveShadows=false | framework render typed 行 | cube 子树（body/logo/eye/sparkle/cheek）receive=false 真落行；floor/glow receive=true | typed 已接；bob 无阴影开关对应物 |
| setAreaLightLuts + lighting.areaLightsEnabled、disk/sphere 关、shadowType SHADOW_PCF5_32F、shadowAtlasResolution 2048 | hb_pc_renderer LightingParams | LightingParams 真声明（area 开、rect 独占形状掩码、disk/sphere 关、PCF5、atlas2048）+ 无支持设备负探针；host 两盏 area 灯 power70 (0.5x2.0) | 已声明校验；LTC LUT/PCF 阴影 bob 无对应 blocked |
| softbox：light spot+LIGHTSHAPE_RECT+INVERSESQUARED intensity6 range10 cone40/60 shadowBias0.2 | framework PcLightData typed 行 | spot/shape/falloff/色/intensity/range/cone/layers/cast/shadowBias/normalOffsetBias/shadowType 真落行 ×2，色派生 host area/glow；env fill 为 host 代偿实体（无 typed 行，不发明上游语义） | typed 已接；cone/bias 无 bob 键，power 标定 |
| camera fov34 near0.1 far100 + reflection camera priority-1 | framework PcCameraData typed 行 + active_cameras | 双相机 typed 行真落（layers/fog/neutral/priority），active 序反射在前探针；host 单相机 Extract，fov 派生 | typed 已接；near/far/priority 无 host 键 |
| CameraFrame：samples4、TONEMAP_NEUTRAL、bloom0.03/blur6、vignette0.25/0.5/1.4 | hb_pc_post CameraFrameConfig + build_chain | 真声明（samples4/neutral/bloom0.03+blur6/vignette aux 标志，0.25/0.5/1.4 例内常量范围校验）+ 链序/BloomBlur/无 notes 探针；host bloom0.35+exposure0.25 代偿 | 已声明校验；vignette 参数面未抄全，neutral/vignette/samples 无 bob 键 |
| PlanarRenderer script（scale1/mipmaps/hdr、plane y=0）+ floorMaterial.planarReflectionMap/Matrix | framework script typed 行；material RUNTIME_ONLY_PROPS + planar env 解析 | PlanarRenderer 类型/实例/属性真建；planarReflectionMap runtime-only 与 floor planar reflection 解析探针；traced 介电地板真反射（--spp4） | presence+解析已接；planar pass 本体 blocked |
| app.on update：hop/squash 弹簧/blink/yaw turn（math.lerpAngle、Math.random） | hb_pc_core math/Rng 面；framework PcApp::update 阶段序 | clip yaw turn 真动画；hop/squash/blink 无通道，静息姿态；PcApp 未 start/update（资产未载+script 执行 blocked，不冒充生命周期已跑） | blocked（平移/缩放动画通道）；随机面未接 |

## car（demos/car-showroom → examples/playcanvas_car）

线2真接（2026-12-31）：`build_example.ml` 已加 hb_pc_* 七 crate 依赖（线1），
car `main.rt` setup 先跑 `pc_setup()`：PcApp 四系统 + typed camera/light/render
行、材质 override 注册表校验、四资产 + ListLoader、container 展开清单
（room9/car109 钉版计数+节点名长和）与 spawn 清单（guid=part 名）对账、
hb_pc_post CameraFrame 参数声明 + 链序探针。host spawn/Extract/bob traced
仍是场景真相；校验/声明不等于 bob 消费，代偿/blocked 行照旧登记。

| 上游构造 | hb_pc_* 面 | 现例对应物 | 状态/缺口 |
|---|---|---|---|
| AppBase/AppOptions（四系统 + Texture/Container/Json handler） | framework PcApp 子集 + asset handler 清单 | `PcApp::with_systems([Render,Camera,Light,Script])` 真建 + 第五系统负探针；host 场景并行 | 已接 G0（handler 真解析仍 blocked） |
| WasmModule DracoDecoderModule 配置 | hb_pc_asset glTF 扩展注册表（Draco 要求时 loud blocked） | `classify_extensions` 探针：Draco/WebP used 报 bob-blocked、required loud 拒；换 Khronos 原版 CarConcept GLB 真载 109 节点 | 代偿成立；Draco 解码 blocked |
| assets：car/room container、envAtlas RGBP、luts json + AssetListLoader | hb_pc_asset Asset/ListLoader；container 子资产清单面 | 四资产真登记；car/room 以 gen.ml 钉版文件 complete（resource_count=109/9），envAtlas/luts 无本地文件保持 loading、ListLoader 未 done；PARTS 清单驱动 spawn_part_gltf 并与钉版计数/名长对账、render 实体 guid=part | 已接 G3；fetch/真解析 blocked，instantiate 展开为 part 清单（非子资产 spawn） |
| envAtlas + skyboxIntensity 2.6（ENV_INTENSITY=2×1.3）+ CUBEPROJ_BOX roomBox (0,2.5,0)/(9,2.5,11) 全材质 | hb_pc_material env + cubeMapProjection 参数面 | cubeMapProjection=1/Box 参数注册表校验 + resolve_env/process_environment 2.6 探针；set_environment("showroom",2.6,box z-up) + strip/fill area 代偿 | 已校验声明；bob 无 env/box 投影真采样 |
| floorLayer + Floor/PlatformTop render.layers、metalness0.7/0.85、diffuse(0.5,0.5,0.52) | framework typed render layers；material 参数面 | Floor/PlatformTop render 行 layers=[5]（Floor layer 占位 id）、主相机 layers=[world,5]、反射相机 [world]；gen.ml 写 metalness + traced 反射 | 已接 typed 行；layer id 分配面未落（占位登记） |
| prepareRoomMaterial：emissiveMap→ambient BLACK、emissiveIntensity×boost（Panel1.5、其余1.3、LightStrip1.3²） | material emissive/ambient 参数面 | ambient/emissiveMap/emissiveIntensity 参数校验、boost 乘数（1.3/1.95/1.69）校验；gen.ml 改写材质（WebP 烘焙图 bob 丢弃→渐变 PNG/平均色代偿） | 已校验声明；WebP 解码 blocked，boost 未落 bob |
| room render mask MASK_AFFECT_LIGHTMAPPED；car Brake/Disc mask；aoMap→occludeDirect | renderer lighting/mask 面；material RUNTIME_ONLY occludeDirect 登记 | headlight typed light mask=dynamic\|lightmapped 真落行；render meshInstance mask 无 typed 行 | 部分已接；render mask/occludeDirect 残余 |
| strip area lights ×4（omni+RECT、intensity30、range12、INVERSESQUARED、scale 0.07×strip 深度）+ shadowsEnabled=false | framework typed light 行 | PcLightData omni/shape=RECT/intensity30/range12/falloff=1/castShadows=false ×4 真落行；host 4 盏 area 灯 power3000/1400 代偿 | 已接 typed 行；功率标定非 1:1，scale/位置在 host |
| glass：BLEND_NORMAL、opacity0.35、depthWrite false、refraction0、opacityFadesSpecular false | material StandardMaterialValues | 五字面量 by-name setter 存储+读回（线6）+ useDynamicRefraction 注册表校验；gen.ml glass normalization 代偿 | 已存储对账；blend/depthWrite 无 bob 键，代偿登记 |
| interior diffuse 改色 ×5（#2a2a2a/#222222/#1c1c1c） | material diffuse typed 值 | 三色字面量存储+读回（线6，host 未改色） | 值层已真；改色未落 bob（残余） |
| hinged doors/clamshells（angles、HINGE_TIME1.3、smoothstep swing） | framework entity 层级面；core Vec3 | 默认关闭静止（part transform 仅平台高 0.12） | blocked（铰链动画通道；同 welcome 平移/旋转 clip 外通道） |
| car lights emissive boost（Headlight5/Brakelight12/Dashboard1/Signallight12）+ hazard blink | material emissiveIntensity typed 值 | boost 逐项存储+读回（线6）+ gloss0.15 存储；bob 仍 glTF 原 emissive | 值层已真；boost/blink 未落 bob（残余） |
| headlight spot ×2（intensity10 range16 cone12/28 volumetricScattering1、mask 双开） | framework typed light 行；post volumetricFog localSpotLights | PcLightData spot/color/intensity10/range16/cone12/28/volumetricScattering1/mask 双开/layers[world,5] ×2 真落行；host spot power250 代偿 | 已接 typed 行；beam 效果靠 traced/fast 分别登记 |
| paints/flakes/film（iridescence、thickness）+ MaterialSweep（GLSL/WGSL shader）+ applyPaint/Wheels/Calipers/Trim | material 参数面；graphics Shader 面（compile blocked） | clearCoat=1e-9/clearCoatGloss(Invert)/iridescence=1e-9/bumpiness0.08 参数校验；默认红漆静态，配置器排除 | 参数已校验；sweep 执行/iridescence bob 轴 blocked/排除 |
| camera hFOV60→80 cabin blend、SHOTS/CameraPath flight、seat/door views、idle orbit、CameraControls ranges | framework typed camera 行 + script presence | PcCameraData hFOV60/near0.1/far50/neutral + script presence 真落行；host 静态标定机位 fov39 为场景真相 | typed 行已接；路径/交互/blend blocked |
| CameraFrame：TONEMAP_NEUTRAL、bloom blur7、vignette0.3、volumetricFog（density0.04/maxDist30/localSpot/localSteps16/anisotropy0.5/intensity0.24↔2）、TAA 开关 | hb_pc_post 链全参数面（volumetricFog 在链内） | CameraFrameConfig 真声明（neutral/bloom0.04+blur7/vignette aux 标志（0.3 无参数面）/volFog 全值/TAA+samples1+sharpness0.5）+ build_chain 链序/三 pass 探针；host bloom/exposure/aces 代偿 | 已声明校验；neutral/vignette 值/TAA/haze 无 bob 键（fast 侧另行登记） |
| PlanarRenderer 反射相机 + reflectiveMaterials planar map | framework typed camera（priority-1）+ script presence；material runtime-only 登记 | 反射相机实体真建（priority-1、world layer、script presence）；traced 地面/展台反射，fast planar 帧仅诊断 | 代偿成立（traced）；planar pass blocked，fast 不进 preview |
| ConfiguratorUI（403 行）+ settings 开关（lights/doors/studio/taa/bloom/beams）+ app.precompile | — | 排除；precompile 无对应物 | 排除（UI）；precompile 归 graphics blocked 面 |
| studio dimming（skyboxIntensity×studioLevel、emissive 同步）app.on update | material env 面 | 静态满亮 | blocked（逐帧参数动画通道） |

## 缺口登记（汇总，按接线顺序）

- **G0 示例真接线**：两例已接（welcome 线1、car 线2）：依赖图
  七 crate（线1，`build_example.ml` 对两例条件加）、
  `PcApp::with_systems([Render,Camera,Light,Script])`、typed
  camera/light/render/script 行、guid 一一对应、未知 kind 等
  负探针 Extract 前真跑。值口径：能派生的 host 值由 typed/
  校验面派生，标定代偿为命名常量并逐行登记，不冒充单真相；
  共享 World 已落（线4，见下验证）：同实体 attach +
  foreign 记账（alive = spawn_order ∪ foreign 不交），
  guid 只作查找键，不再是两 World 之间的桥。
- **G1 typed 组件数据**：五 kind typed 行已落 framework 并被
  两例真用；残余为 render meshInstances/mask 真值、script
  生命周期执行（welcome 未 start/update）、transform 通道。
- **G2 材质值面**：两例材质/override 已物化进
  StandardMaterialValues（线6），bob_lower 片段已被
  两例 host 真消费（线3）：welcome 颜色/metallic/
  roughness/clearcoat/emissive 全由片段解析派生
  （logo emission 标定缩放、backdrop 拒绝降级）；
  car 片段值与 gen.ml 改写声明对账（platform/floor
  metallic、glass alpha、interior 色、headlight
  roughness；room 拒绝、paint 1e-9 落 0、boost 无
  emission），不 spawn override，glTF/gen.ml 仍 traced
  真相，boost/recolour 落 bob 仍登记缺口；
  vertexColorGamma、bumpiness 无 typed 槽 loud 残余。
- **G3 资产面**：两例资产已登记 + ListLoader 状态机真跑
  （car container 展开清单对账；welcome env/luts 停 Loading
  探针钉死）；fetch/真解析/Draco/WebP 解码仍 blocked 代偿。
- **G4 post/scene 参数面**：exp2 fog（型/色/密度）、TONEMAP_NEUTRAL、
  vignette、TAA、MSAA samples、volumetricFog haze 参数在
  hb_pc_post/renderer 有链面但 bob 无键；例中 bloom/exposure/aces
  标量代偿须继续明示，不得把 post 链存在说成效果已落。
- **G5 动画/交互通道**：hop/squash/blink、hinge swing、camera path/
  idle orbit、studio dimming、hazard blink 均需平移/缩放/逐帧
  参数通道；现只有 welcome yaw clip 真动画，其余静息/静态机位。
- **G6 执行面**：hb_pc_graphics Null 后端、shader compile、
  planar pass、LTC/PCF/cluster 均为 blocked 登记；真执行归
  hb_gpu/fastpl 线，fast 帧永不进 preview/验收。
- **排除项**：DOM canvas/resize、Mouse/Touch、ConfiguratorUI 与
  全部 2D UI、LAYERID_UI——不建 stand-in，不计缺口完成度。

## 验证（本线）

- 线1 welcome 真接后复跑
  `ocaml examples_rattle/build_example.ml playcanvas_welcome
  --selftest --hb-cli <hb_cli>`（rattle `--unproved` 编译 +
  host/pc wiring selftest + Extract 等价 + gen/stage）绿：
  host selftest 38 probes、pc wiring entities=30 probes=60
  matched=22、setup entities45/parts18/lights3、等价 56
  语义行不变、staged 18 GLB + 1 texture；car 同命令复跑绿
  （probes=176、等价 246），新依赖图对两例均成立。
  `hb_cli selftest` 全绿（hb_pc_*：core115/graphics207/
  material46/renderer51/framework713/asset507/post63）。
  不渲染、不动 preview（Extract 语义未变，无需重渲）。
- 线2 car 真接后复跑同命令（rattle `--unproved` + Extract 等价）：
  setup 日志 hb_pc probes=176，Extract 语义行不变（246），
  不渲染、不动 preview（traced 验收帧未变，无需重渲；
  fast 帧不进 preview 规矩不变）。
- 线6 材质 typed 值物化后复跑两例同命令（隔离 worktree
  于已提交 HEAD + 本节三文件，因主工作区 host 线在途
  selftest 挂住、非本节文件）：welcome probes 60→75、
  等价 56 不变；car probes 176→196、等价 246 不变。
  不渲染、不动 preview（Extract 语义未变）。
- 线4 共享 World 后复跑两例同命令（rattle `--unproved` +
  Extract 等价）：framework `with_systems_on/new_on` +
  `adopt_entity`（selftest 713→729 隔离探针）、host
  `adopt_foreign/attach_bundle` + app-bound `*_in/attach_*`
  （host selftest 38→44）；welcome matched=22 同实体、
  foreign=8、alive=53 一 World，probes=75、等价 56 不变；
  car matched=125（118 part + camera + 4 strip + 2
  headlight）、foreign=4、alive=240，probes=196、等价
  246 不变。不渲染、不动 preview（Extract 语义未变，
  bob traced 仍唯一验收）。残余：runner HumanApp（系统
  调度壳）仍与共享 World 分开（host G2 shim 残余的
  示例形态），pc typed 行仍在 framework 侧表非 World
  列；帧序合并仍待协调者裁定（PC_FRAMEWORK 登记）。
- 线3 bob_lower 片段 host 真消费后复跑两例同命令：
  hb_pc_material selftest 70→83（bob_fragment 解析面），
  welcome probes 75→87、等价 56 不变，car probes
  196→207、等价 246 不变（car 隔离 worktree 跑，
  主工作区 graphics 线在途错误非本线）。bob traced
  真渲染验证：9 片段原文球场景 854x480 spp4 traced
  ok + 两例 Extract 2 帧 traced verify ok（本地冒烟，
  不进 preview，Extract 语义未变无需重渲画廊）。

## shafts（camera-frame/volumetric-fog-shafts → examples/playcanvas_volumetric_fog_shafts）

线6真接（2026-12-31）：`build_example.ml` pc 依赖图扩到
shafts；setup 先跑 `build_pc_scene()`——PcApp 四系统建
8 实体（root + shell/spot_blue/spot_warm/omni/bulb/
ambient_fill/camera，host 7 guid 同实体 matched、root
foreign、alive=11 一 World）、typed spot（15/600/
LINEAR/14/23/PCF3/cookie rgb·0）/omni（5/320/
volumetricScattering 0.2）/camera（fov45/near1/far2000/
clear/neutral）/render/script 行、bulb 材质 typed 值
物化（diffuse 黑 + emissive 存储读回派生 host）、
carbon-sphere container 登记 + ListLoader 停 Loading、
Draco classify（used bob-blocked / required loud 拒）、
LightingParams（shadow atlas 4096/cookie 2048/cookies
开/PCF3）、CameraFrame 声明（neutral/sharpness0.5/
bloom0.015/TAA/volFog density0.0015·extinction1·
anisotropy0.6·max2500·steps10·localSteps32·scale0.5·
tint/ambient 全参，localSpot 开/localOmni 关按上游
默认），20 探针（含未知 kind/未注册系统/重复组件/
未知材质参数/未知资产类型/anisotropy 越界/坏相机/
未知与重复 script 负探针）Extract 前真跑。host 派生：
camera fov、bulb emissive、omni 色（round6 保 Extract
拼写）；标定代偿（远 spot/壳奶油/fog0.068/bloom0.16/
exposure0.95、omni 上游默认关而 host 开）为 HOST_*
常量 approx 对账。Extract 语义行不变（20），相似度
91±5 估不硬报，不渲染不动 preview。

残余：上游 localIntensity 22 超 hb_pc_post validate
上限 16——loud 探针钉死、链按上限 16 声明，不冒充
1:1（hb_pc_post 范围面待其线扩）；video cookie 纹理、
orbit/tumble 动画、CameraControls 输入、资产真抓取/
Draco 解码 blocked；ambient_fill 为 host 代偿实体无
pc kind（不发明上游语义）；host 无 attach_point_light/
set_bounces_in，omni 走 attach_bundle、settings 单例
直 spawn（bounces=1），待 host 线补 app-bound 入口。

验证：隔离 worktree（已提交 HEAD + 本节文件，因主
工作区他线在途 material 未提交文件编译红、非本节）
复跑 `ocaml examples_rattle/build_example.ml
playcanvas_volumetric_fog_shafts --selftest --hb-cli
<hb_cli>` 绿：host selftest 44、pc wiring entities=8
probes=20 matched=7 shared_world=1、setup entities=11
parts=2 lights=4、等价 20 语义行、gen/stage 2 GLB。
