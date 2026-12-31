# PC_DEMOS — welcome / car demos 对齐 hb_pc_* 框架面（线8）

2026-12-31，分支 `playcanvas`。对象（只读对照，不抄资产/代码文本）：
`~/workspace/refs/playcanvas/examples/src/examples/demos/welcome/example.mjs`
（540 行）与 `demos/car-showcase/{example,camera-path,configurator-ui,material-sweep}.mjs`
（1155+147+403+280 行），PlayCanvas MIT。落点：
`examples/playcanvas_welcome/`（main.rt 260 行）、
`examples/playcanvas_car/`（main.rt 679 行 + FAST.md）。
上游清点总表见 `docs/PC_EXAMPLES.md`，视觉/代偿口径见
`docs/PLAYCANVAS_EVAL.md` 与两例 `.humanoc` 头；本文只做一件事：
把两例每个上游构造对齐到已落地的 `hb_pc_*` 七 crate 框架面，
并登记缺口。**bob traced 仍是唯一验收真相；fast 帧不进
preview/画廊/相似度/verify**（car 的 fast 链见其 FAST.md）。

## 诚实口径：声明对齐 ≠ 已接线（头号缺口 G0）

两例当前**零 `hb_pc_*` 调用**：入口是 `hb_app::HumanApp` +
`hb_example_host` spawn API → Extract `.humanoc` → bob traced。
本线边界只许改本文 + 示例声明（main.rt 头注释），而示例 crate
依赖图写死在 `examples_rattle/build_example.ml`
（`core,std,hb_ecs,hb_app,hb_example_host`），`main.rt` 里写
`use hb_pc_framework::…` 会直接编译失败。所以本线交付的是
**声明层重做对齐**：两例头注释新增 hb_pc_* 映射声明块，
下表逐项给出上游构造 → hb_pc_* 面 → 现例 host 对应物 → 状态。
真接线（G0）需要协调者线改 `build_example.ml` 依赖图 +
host↔PcApp 桥（见文末接线清单），不在本线冒充完成。

状态词：`声明` = 值/语义已在例中声明且 host/bob 有对应物；
`面有未接` = hb_pc_* 面已落地（hb_cli selftest 绿，cff89fa：
core42/graphics112/material22/renderer27/framework430/
asset177/post35）但示例未调用；`blocked` = 面或 bob 无对应，
登记不假修；`排除` = UI/DOM（用户 2026-12-31：3D only）。

## 框架面总览（七 crate 对两例的覆盖）

| hb_pc_* | 上游面 | 两例用到的部分 | 状态 |
|---|---|---|---|
| hb_pc_core | core/math（Vec2/3/4、Quat、Mat4、Color、math、Curve、Rng） | 坐标/颜色/lerpAngle/随机 hop 间隔 | 面有未接（例中为字面量元组） |
| hb_pc_framework | AppBase/AppOptions/Entity/ComponentSystemRegistry（23 kind，ecs id 2000 段） | 仅 render/camera/light/script 四系统；root/层级/enabled | 面有未接（HumanApp+host 代行，typed 组件数据未落） |
| hb_pc_graphics | platform/graphics（device/buffer/texture/shader/state，Null 后端 executed=false） | createGraphicsDevice、Mesh.fromGeometry、TEXTURETYPE_RGBP | blocked 执行（真 GPU 在 hb_gpu，未接此面） |
| hb_pc_material | StandardMaterial 279 参数注册表 + chunk 登记 + env 解析 | diffuse/gloss→roughness/metalness/clearCoat/emissive/opacity/blend/cull、envAtlas+skyboxIntensity+box 投影 | 面有未接（参数值存储/序列化未做，例中 host override） |
| hb_pc_renderer | forward frame pass 序、LightingParams、shadow/cookie atlas、world clusters | areaLightsEnabled、shadowType/atlas、shadowsEnabled=false、layers/floorLayer、light mask | 面有未接（bob traced 整场景求值，无 atlas/cluster pass） |
| hb_pc_asset | Asset/AssetListLoader/AssetRegistry、handler 清单、glTF 扩展注册表（23）+加载计划 | envAtlas/luts/car/room 四资产、container 实例化、Draco/WebP | 面有未接（fetch/handler 真解析/container 子资产 spawn 未做） |
| hb_pc_post | CameraFrame pass 链（阶段序+compose 槽+内置注册序） | TONEMAP_NEUTRAL、bloom、vignette、TAA、volumetricFog（car） | 面有未接（无 GPU 执行；bob 侧只有 bloom/tonemap/exposure 标量） |

## welcome（demos/welcome → examples/playcanvas_welcome）

| 上游构造 | hb_pc_* 面 | 现例对应物 | 状态/缺口 |
|---|---|---|---|
| AppBase+AppOptions（Render/Camera/Light/Script 四系统，Texture/Json handler） | hb_pc_framework `PcApp::with_systems`（子集注册）+ hb_pc_asset handler 清单 | HumanApp + host register；handler 无对应物 | 面有未接 G0；handler 真解析 blocked |
| createGraphicsDevice + FILLMODE_FILL_WINDOW/RESOLUTION_AUTO/maxPixelRatio | hb_pc_graphics device 描述（Null） | 固定 854x480 Extract 渲染 | blocked 执行；canvas/DOM 排除 |
| Mouse/TouchDevice + CameraControls（orbit/zoom、pitch/zoom range、fitFov） | framework script kind 只有 presence+系统钩子，无 script 实例面 | 静态相机 (0.85,-3.6,1.25)→(-0.12,0,0.48) fov34 代偿 | blocked（输入+script 实例面未落；scripts/esm 本地无源） |
| Asset env-atlas（texture, RGBP, mipmaps:false）+ luts（json）+ AssetListLoader | hb_pc_asset Asset/ListLoader 状态机；hb_pc_material `resolve_env` | `host::set_environment("studio",0.25,None)` 声明；luts 无对应物（area 灯走 bob） | 声明（env）；资产真抓取/解码 blocked，本地无资产文件 |
| scene.envAtlas + skyboxIntensity 0.25 | hb_pc_material env 面（scene 级，非材质参数，负探针已钉） | environment=studio:0.25 Extract 行 + 前置 area fill 代偿 | 声明；bob 无 env 面，真采样残差登记 |
| scene.fog FOG_EXP2 density 0.035 color #263034 | hb_pc_renderer/post 无 fog 参数面（fog 在 volumetricFog effect 面） | `host::set_fog(0.02)` 标量代偿 | 缺口：exp2 fog 型/色无 hb_pc_* 登记面 |
| Layer Floor（insert 1）+ render.layers / camera.layers（含 LAYERID_UI） | hb_pc_renderer frame/layer 步序面 | 无 layer 概念（floor 靠 traced 反射） | 面有未接；UI layer 排除 |
| StandardMaterial createMaterial（diffuse/useMetalness/metalness0/gloss） | hb_pc_material 参数注册表（gloss↔roughness 换算在例中手写） | host preset + spawn_mat_override（roughness=1-gloss） | 声明；参数值存储未做 |
| body：RoundedBoxGeometry+顶点色渐变 #ffab45→#f06530、diffuseVertexColor、clearCoat0.6/clearCoatGloss0.9、gloss0.75 | hb_pc_graphics Geometry/Mesh 面（描述）；material clearcoat 参数 | gen.ml 真几何 GLB + gradient.png 纹理代偿顶点色；override clearcoat0.6/roughness0.25 | 声明代偿；顶点色通道无 host 键 |
| logo chevron Mesh.fromGeometry ×4、emissive #fff2e6 intensity8 | 同上 | 8 个 logo GLB part + emissive override 2.5（标定值非上游 8） | 声明（强度经 traced 标定，非 1:1） |
| eyes/sparkle/cheeks（sphere 缩放、useLighting=false、emissive WHITE） | material useLighting/emissive 参数 | boned part + override（sparkle emissive 2.0） | 声明代偿 |
| backdrop sphere（cull CULLFACE_FRONT、useLighting=false、scale120）+ floor plane scale200 castShadows=false | hb_pc_graphics CULLFACE 常量面；renderer shadow 面 | background 色 + floor GLB（gloss0.93→roughness0.07，metalness0） | 声明代偿（backdrop 无实体） |
| cube.forEach receiveShadows=false | renderer/lighting 面 | 无阴影开关对应物（traced 自然求值） | 面有未接 |
| setAreaLightLuts + lighting.areaLightsEnabled、disk/sphere 关、shadowType SHADOW_PCF5_32F、shadowAtlasResolution 2048 | hb_pc_renderer LightingParams/atlas 面 | 两盏 area 灯 power70 (0.5x2.0) + 发光 softbox 面 | 面有未接；LTC LUT/PCF 阴影 bob 无对应 blocked |
| softbox：light spot+LIGHTSHAPE_RECT+INVERSESQUARED intensity6 range10 cone40/60 shadowBias0.2 | renderer lighting 参数面 | area 灯同位姿代偿（rect spot→area） | 声明代偿（cone/bias 无键） |
| camera fov34 near0.1 far100 + reflection camera priority-1 | framework camera kind presence；renderer camera 步序 | 单相机 Extract | 面有未接；near/far/priority 无 host 键 |
| CameraFrame：samples4、TONEMAP_NEUTRAL、bloom0.03/blur6、vignette0.25/0.5/1.4 | hb_pc_post 链（bloom/vignette 槽序；vignette 参数面未抄全） | set_bloom(0.35)+set_exposure(0.25) 标量代偿 | 缺口：neutral tonemap/vignette/MSAA samples 无 bob 键 |
| PlanarRenderer script（scale1/mipmaps/hdr、plane y=0）+ floorMaterial.planarReflectionMap/Matrix | hb_pc_material RUNTIME_ONLY_PROPS 登记 planarReflection*；renderer 无 planar pass | traced 介电地板真反射（--spp4） | 代偿成立（traced）；planar pass 本体 blocked |
| app.on update：hop/squash 弹簧/blink/yaw turn（math.lerpAngle、Math.random） | hb_pc_core math/Rng 面；framework PcApp::update 阶段序 | clip yaw turn 真动画；hop/squash/blink 无通道，静息姿态 | blocked（平移/缩放动画通道）；随机面应走种子 Rng 未接 |

## car（demos/car-showroom → examples/playcanvas_car）

| 上游构造 | hb_pc_* 面 | 现例对应物 | 状态/缺口 |
|---|---|---|---|
| AppBase/AppOptions（四系统 + Texture/Container/Json handler） | framework PcApp 子集 + asset handler 清单 | HumanApp+host | 面有未接 G0 |
| WasmModule DracoDecoderModule 配置 | hb_pc_asset glTF 扩展注册表（Draco 要求时 loud blocked） | 换 Khronos 原版 CarConcept GLB 真载 109 节点（bob 拒 Draco 已探针） | 代偿成立；Draco 解码 blocked |
| assets：car/room container、envAtlas RGBP、luts json + AssetListLoader | hb_pc_asset Asset/ListLoader；container 子资产清单面 | gen.ml 钉版抓取 + spawn_part_gltf 逐节点（room 9 + car 109） | 声明；instantiateRenderEntity 真 spawn blocked（例中展开为 part 清单） |
| envAtlas + skyboxIntensity 2.6（ENV_INTENSITY=2×1.3）+ CUBEPROJ_BOX roomBox (0,2.5,0)/(9,2.5,11) 全材质 | hb_pc_material env + cubeMapProjection 参数面 | set_environment("showroom",2.6,box z-up) 声明 + strip/fill area 代偿 | 声明；bob 无 env/box 投影真采样 |
| floorLayer + Floor/PlatformTop render.layers、metalness0.7/0.85、diffuse(0.5,0.5,0.52) | renderer layer 面；material 参数面 | gen.ml 写 metalness + traced 地面/展台反射 | 声明代偿 |
| prepareRoomMaterial：emissiveMap→ambient BLACK、emissiveIntensity×boost（Panel1.5、其余1.3、LightStrip1.3²） | material emissive/ambient 参数面 | gen.ml 改写材质（WebP 烘焙图 bob 丢弃→渐变 PNG/平均色代偿） | 代偿登记；WebP 解码 blocked |
| room render mask MASK_AFFECT_LIGHTMAPPED；car Brake/Disc mask；aoMap→occludeDirect | renderer lighting/mask 面；material RUNTIME_ONLY occludeDirect 登记 | 无 mask 对应物（traced 全光照） | 面有未接 |
| strip area lights ×4（omni+RECT、intensity30、range12、INVERSESQUARED、scale 0.07×strip 深度）+ shadowsEnabled=false | renderer LightingParams（area 开、shadow 关） | 4 盏 area 灯 (x,0,4.7) power3000/1400 (0.14x19) | 声明代偿（功率标定非 1:1） |
| glass：BLEND_NORMAL、opacity0.35、depthWrite false、refraction0、opacityFadesSpecular false | material blend/opacity/depth 参数面；graphics BlendState/DepthState | gen.ml glass normalization（暗 tint、roughness0.05、bob transmission 保留） | 代偿登记；上游五参数未逐项对账（blend/depthWrite 无 bob 键） |
| interior diffuse 改色 ×5（#2a2a2a/#222222/#1c1c1c） | material diffuse 参数 | 未声明（glTF 原色） | 缺口：内饰改色未落例 |
| hinged doors/clamshells（angles、HINGE_TIME1.3、smoothstep swing） | framework entity 层级面；core Vec3 | 默认关闭静止（part transform 仅平台高 0.12） | blocked（铰链动画通道；同 welcome 平移/旋转 clip 外通道） |
| car lights emissive boost（Headlight5/Brakelight12/Dashboard1/Signallight12）+ hazard blink | material emissiveIntensity 参数 | 未逐项声明（glTF 原 emissive） | 缺口：车灯 boost/blink 未落例 |
| headlight spot ×2（intensity10 range16 cone12/28 volumetricScattering1、mask 双开） | renderer lighting 面；post volumetricFog localSpotLights | 2 盏 spot power250 angle24 代偿 | 声明代偿；volumetricScattering 无键（beam 靠 traced/fast 分别登记） |
| paints/flakes/film（iridescence、thickness）+ MaterialSweep（GLSL/WGSL shader）+ applyPaint/Wheels/Calipers/Trim | material 参数面（iridescence 轴登记）；graphics Shader 面（compile blocked） | 默认红漆静态；配置器排除 | blocked/排除（sweep shader 执行、iridescence 无 bob 轴） |
| camera hFOV60→80 cabin blend、SHOTS/CameraPath flight、seat/door views、idle orbit、CameraControls ranges | core Vec3/Quat/math 面；framework script presence | 静态标定机位 (4.55,-4.45,2.0)→(0,-0.05,0.95) fov39 | blocked（路径/交互面未落；camera-path 本地有源未抄） |
| CameraFrame：TONEMAP_NEUTRAL、bloom blur7、vignette0.3、volumetricFog（density0.04/maxDist30/localSpot/localSteps16/anisotropy0.5/intensity0.24↔2）、TAA 开关 | hb_pc_post 链全参数面（volumetricFog 在链内） | set_bloom(0.3)+exposure-3.3+tonemap aces 代偿；fog 无声明 | 缺口：neutral/vignette/TAA/volumetric haze 无 bob 键（fast 侧另行登记） |
| PlanarRenderer 反射相机 + reflectiveMaterials planar map | material runtime-only 登记 | traced 地面/展台反射；fast planar 帧仅诊断 | 代偿成立（traced）；fast 不进 preview |
| ConfiguratorUI（403 行）+ settings 开关（lights/doors/studio/taa/bloom/beams）+ app.precompile | — | 排除；precompile 无对应物 | 排除（UI）；precompile 归 graphics blocked 面 |
| studio dimming（skyboxIntensity×studioLevel、emissive 同步）app.on update | material env 面 | 静态满亮 | blocked（逐帧参数动画通道） |

## 缺口登记（汇总，按接线顺序）

- **G0 示例真接线**：`build_example.ml` 依赖图加 hb_pc_* 七 crate
  （或至少 framework+core+material+asset+post），main.rt 以
  `PcApp::with_systems([Render,Camera,Light,Script])` 建 root/实体/
  组件 presence，host spawn 与 PcApp 实体一一对应（guid=part 名），
  Extract 前跑 framework selftest 式负探针（未知 kind loud）。
  前置：typed 组件数据（camera/light/render schema）未落，
  G0 第一阶段只能接 presence+层级+enabled，值仍走 host。
- **G1 typed 组件数据**：framework 残余——camera（fov/near/far/layers/
  priority）、light（type/shape/falloff/cone/bias/mask）、render
  （meshInstances/layers/cast/receiveShadows/mask）、script 实例
  （CameraControls/PlanarRenderer 生命周期）四 schema 未落，
  两例所有组件值目前只存在于 host 调用字面量。
- **G2 材质值面**：hb_pc_material 只有注册表；两例 override
  （clearcoat/emissive/opacity/blend/glass 五参数/内饰改色/
  车灯 boost）应改走 PcParam 查找校验后落 host，防拼写漂移；
  现例 spawn_mat_override_full 的字符串键无注册表校验。
- **G3 资产面**：envAtlas/luts/car/room 应登记为 hb_pc_asset
  Asset + ListLoader 状态机（哪怕 resource 是 gen.ml 钉版文件），
  container instantiate 展开清单与 spawn_part_gltf 清单对账；
  fetch/Draco/WebP 解码仍 blocked，维持代偿登记。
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

- 只改本文 + 两例 main.rt 头声明注释；Extract 非注释行不变，
  等价 diff 不受影响（注释不进 .humanoc 语义行）。
- 两例 `ocaml examples_rattle/build_example.ml <name>`
  （rattle `--unproved` 编译 + Extract + 等价 diff）复跑绿：
  welcome entities45/parts18/lights3、等价 56 语义行；
  car entities236/parts118/lights7、等价 246 语义行。
  不渲染、不动 preview（traced 验收帧未变，无需重渲；
  fast 帧不进 preview 规矩不变）。
