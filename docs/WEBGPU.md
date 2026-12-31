# WebGPU 选项面（--gpu / --webgpu，选项先行、宿主缺口登记）

2026-12-31，用户要 `--gpu`/`--webgpu` 选项、按 PlayCanvas 接近、
速度与画面干净；仓内禁 JS（AGENTS.md 铁律不变）。本节落地的是
**选项面**：WGSL shader 资产进仓登记、场景导出格式、CLI 入口；
浏览器 JS 宿主不存在，入口大声登记缺口、不静默降级、不写 JS。
与 `docs/GPU_EVAL.md` 的关系：其路线 C（浏览器 WebGPU）暂
NO-GO 的理由正是 JS 宿主与铁律冲突——本选项面不推翻该结论，
只是把「宿主之外的全部」先做完并登记；宿主落地须用户另批
JS 例外（隔离口径）或仓外宿主，届时只补宿主、不改格式。
bob 仍是唯一验收真相（GPU_EVAL §2）：本路径永不产出
preview/台账/相似度证据，预览画错比不画更误导调参。

## 入口形态（现有 CLI 接入）

```sh
ocaml tools/humanoc.ml render --project X.humanoc --webgpu [--out DIR]
ocaml tools/humanoc.ml render --project X.humanoc --gpu    # 同义别名
```

- 与 bob 旗标互斥且大声拒绝：`--fast/--preview/--spp/--size/
  --frames/--fps/--render` 与 `--webgpu` 同给即拒绝；
  `--webgpu` 只属于 `render`，其他命令给即拒绝；重复给
  （含 `--webgpu --gpu`、`--gpu --gpu`）拒绝；`--webgpu=1`、
  `--GPU` 等变体是未知旗标拒绝；`--selftest` 不得与
  `--webgpu/--gpu` 或 `webgpu-export` 同给（selftest 短路
  派发，同给会绿退出却什么都没导出/渲染）。驱动侧拒绝
  exit 2，hb_cli 直跑拒绝/派发 exit 1，规矩同一份
  （`crates/hb_cli/src/args.rt` render_webgpu 负向探针表
  钉住，内部命令 `webgpu-export` 由驱动以 stdin 项目文本
  调用，同 playcanvas-project 形态；其自身 exit 0 只表示
  导出写完并打印 BLOCKED 登记，驱动随即 exit 3——该绿
  退出不是 GPU 出过帧）。
- 导出成功后驱动打印 BLOCKED 登记并 **exit 3**：导出物在
  `--out`（默认 `build/human`），但没有渲染任何一帧、没有
  回落 bob。绿退出会冒充 GPU 出过帧，故故意非零。
- 导出内容：`scene.json` + `shaders.json` + `README-WEBGPU.md`
  + 每 part 一个 GLB（+ asset= sidecar）+ 两份 WGSL
  （驱动从 `webgpu/shaders/` 原样拷贝并核 vs_main/fs_main
  入口点，缺失即大声失败）。场景源与 bob `.pipe`、PlayCanvas
  导出同一 BuildSnapshot 单一解析，不二次读项目文本。

## WGSL 资产登记（单一数据源 webgpu/shaders/）

| 资产 | pass | 入口 | 目标 | 绑定 |
|---|---|---|---|---|
| `webgpu/shaders/pbr_lite.wgsl` | 前向 PBR-lite | vs_main/fs_main | rgba16float HDR + depth32float，MSAA×4 | 0:0 FrameUniforms、0:1 array\<Light,16\>、1:0 DrawUniforms、1:1 base texture、1:2 sampler |
| `webgpu/shaders/fog_raymarch.wgsl` | fog raymarch + composite | vs_main/fs_main | canvas（可半分辨率） | 0:0 FogUniforms、0:1 array\<Light,16\>、0:2 HDR、0:3 depth、0:4 shadow depth、0:5 linear sampler、0:6 comparison sampler |

导出目录的 `shaders.json`（`humanoc-webgpu-shaders/1`）是这张
表的机器可读版，宿主按它建管线；uniform 布局以 WGSL 头注释
为准。顶点属性：location 0 position、1 normal、2 uv、
3 colour（宿主从 part GLB 填充，glTF Y-up 帧）。

### PlayCanvas 接近面（形态对齐、非抄代码）

- 材质：StandardMaterial 通道形状——baseColor / metalness /
  roughness（gloss 互补）/ clearcoat / emissive+intensity /
  opacity；GGX Cook-Torrance + Schlick Fresnel + Smith 几何，
  clearcoat 第二瓣。
- 灯光：directional(sun) / omni(point) / spot（outer cone +
  blend）/ area；world colour → ambient（scene.ambientLight
  形状）；neutral tonemap（Khronos 近似）+ exposure。
- 雾：exp 距离衰减与体积散射合一 pass；σ=bob fog amount
  原样（T=exp(-σd)）、height 标高 ρ=σ·exp(-y/h)、inscatter
  色=world/background 色、HG 相位 g=0.5、scattering albedo
  0.5（后两项为呈现近似，GPU_EVAL §3.2 登记）；全光散射
  对齐 bob（非 Bevy 逐光 opt-in）；方向光 shadow map 采样
  分柱（宿主绑 1×1 无影纹理时全亮，登记）。
- 速度/干净：单前向 pass、无噪声采样、不依赖 TAA（无鬼影）、
  MSAA×4 抗锯齿、HDR 线性中间面、fog pass 可半分辨率、
  步数 uniform（默认 48、上限 128）、固定像素 jitter 破
  banding、transmittance<0.003 早停、点光 1/d² 带半径下限
  防爆白。帧率未测（无宿主），不宣称实时数字。

## 场景导出格式 humanoc-webgpu-scene/1

`scene.json`（hb_cli `webgpu.rt` 写出，确定性 6 位小数）：

```json
{
  "format": "humanoc-webgpu-scene/1",
  "frame": "gltf-y-up",
  "paramsHash": "...",
  "camera": {"at": [x,y,z], "look": [x,y,z], "fovDeg": 35,
             "ortho": false, "aperture": null, "focus": null},
  "world":  {"color": [r,g,b], "strength": 1} ,
  "fog":    {"sigma": 0.06, "height": null,
             "scatteringAlbedo": 0.5, "phaseG": 0.5},
  "render": {"width": 854, "height": 480,
             "exposure": null, "bloom": null},
  "environment": {"fogSigma": 0.06, "fogHeight": null,
             "background": [r,g,b], "backgroundStrength": null,
             "exposure": null, "bloom": null},
  "lights": [{"kind": "sun|point|spot|area", "vector": [x,y,z],
              "look": null, "color": [r,g,b], "power": 3,
              "radius": null, "size": null,
              "angleDeg": null, "blend": null, "range": null, "shadow": true}],
  "parts":  [{"name": "body", "file": "body.glb", "visible": true,
              "translation": [x,y,z], "rotationDeg": [x,y,z],
              "scale": [x,y,z],
              "material": {"preset": "skin", "baseColor": [r,g,b],
                "metallic": null, "roughness": null,
                "clearcoat": null, "sheen": null,
                "transmission": null, "ior": null, "alpha": null,
                "emissive": null, "emission": null,
                "subsurface": null, "texture": null,
                "roughTex": null, "bumpTex": null,
                "normalTex": null},
              "fur": false}],
  "assets": ["textures/a.png"],
  "host":   {"status": "missing", "gap": "JS host missing: ..."}
}
```

口径：坐标 glTF Y-up（场景 Z-up 经 (x,z,-y) 换算，同
playcanvas 导出；part GLB 本就 Y-up，TRS 已换算，rotation 为
XYZ Euler 度）；sun 的 vector 是指向太阳的方向（快照里是
bob dir= 光行进方向，导出层取负一次），其余灯是世界位置；
spot 无 look 时朝向原点（同 playcanvas 导出），area 的 look
是面板朝向点；`power` 为项目原值（光度校准未做，998 校准是
bob 侧场景语义、GPU 呈现系数须宿主落地时对 bob 帧登记，
不许在导出层偷改）；null = 项目未声明，宿主取登记默认值
（roughness 0.6 / metallic 0 / alpha 1 / exposure 1），不许
把 null 当 0 画黑；灯 >16 大声失败（shader 数组上限），
不静默截断；无 camera 大声失败。`environment` 块是 Extract
environment 语义在 project 出口的同形投影（下节契约）：
fogSigma=bob fog(amount=) σ 原样不换算、fogHeight 标高、
background/backgroundStrength=bob world()、exposure/bloom=
bob render()；project 未声明的字段为 null（后端缺省成立，
不发明 0），与 world/fog/render 旧块同源同值、同一函数写出。

## GPU 场景包契约（Extract 出口，humanoc-gpu-scene/2）

原生 Vulkan 后端（hb_gpu）与未来 WebGPU 宿主消费同一场景包
契约。包 = `scene.json` 文本（format `humanoc-gpu-scene/2`）
+ 每 part 一个 GLB 并排放置，与上节出口同文件角色、同
glTF Y-up 帧、同 (x,z,-y) 换算（单一数据源
`hb_render::gpu_scene::to_y_up/euler_to_y_up`，hb_cli webgpu
出口已改调同一份；playcanvas JS 出口仍自带一份，登记残余）、
同确定性 6 位小数。生产者两个、语义一份：project 出口
（BuildSnapshot，上节 /1）与 Extract 出口（本节）输入不同
（project 文本 vs ECS Extract），强行合并须发明对方没有的
字段（project 侧无 part bounds/alphaMode，Extract 侧无
clearcoat/贴图通道），故不合并、只统一 environment/帧/换算/
灯上限语义；environment 块两边同形同义。

Extract 包写出器 `hb_render::gpu_scene::gpu_scene_json`
（ExtractedScene 全字段，无一丢弃）：

```json
{
  "format": "humanoc-gpu-scene/2", "frame": "gltf-y-up",
  "source": "extract", "frameId": 7,
  "views":     [{"name": "main", "camera": "hero", "width": 854,
                 "height": 480, "clearColor": [r,g,b]}],
  "cameras":   [{"name": "hero", "at": [x,y,z], "look": [x,y,z],
                 "fovDeg": 35, "ortho": false, "active": true}],
  "lights":    [{"name": "key", "kind": "area|point|spot|sun",
                 "at": [x,y,z], "look": [x,y,z]|null,
                 "color": [r,g,b], "power": 600, "size": 1,
                 "angleDeg": null, "blend": null, "range": null, "shadow": true}],
  "materials": [{"name": "skin", "preset": "skin",
                 "baseColor": [r,g,b], "alpha": 1,
                 "alphaMode": "opaque|mask|blend",
                 "alphaCutoff": 0, "metallic": null,
                 "roughness": 0.6,
                 "emissive": [0.75, 1, 0.95]|null,
                 "emission": 3|null,
                 "doubleSided": false}],
  "parts":     [{"name": "body", "file": "body.glb",
                 "node": null, "material": "skin", "translation": [x,y,z],
                 "rotationDeg": [x,y,z], "scale": [x,y,z],
                 "center": [x,y,z], "boundsMin": [x,y,z],
                 "boundsMax": [x,y,z], "visible": true,
                 "castShadow": true, "lod": 0}],
  "environment": {"fogSigma": 0.08, "fogHeight": 3,
                 "background": [r,g,b], "backgroundStrength": 0.5,
                 "exposure": -0.3, "bloom": 0.15,
                 "useEnv": true,
                 "envKind": "procedural-studio|atlas"|null,
                 "envAtlas": "studio-env-atlas.png"|null,
                 "envIntensity": 0.25|null,
                 "envBoxCenter": [x,y,z]|null,
                 "envBoxHalfExtents": [x,y,z]|null}
}
```

口径（防双真相，GPU_EVAL §2.3）：

- **同源**：包是 bob 渲染所用同一 ExtractedScene 的逐字
  降低（build_snapshot 另一降低），frameId 随包对账；GPU
  帧永不进 preview/台账/verify，调参终值只认 bob。
- **environment 原样**：fogSigma=bob σ 恒等不换算（不乘
  albedo、不缩放）、fogHeight 标高、background/strength、
  exposure、bloom 全抄；未声明=null（后端缺省成立），
  声明 0 与 null 严格区分。呈现近似（scattering albedo、
  HG g、raymarch 步数）不进包，归后端登记、不回写场景源。
- **env IBL 数据面（线2，scene 级非逐例）**：`useEnv`
  默认 true 可关；`envKind`=`procedural-studio`（后端程序
  化 studio，无资产）/`atlas`（`envAtlas` 为注册名
  studio/showroom 或包旁相对 .png/.jpg 图集文件，两者
  iff 绑定，未注册裸名大声拒）/null（未声明 resolved=
  procedural-studio，PlayCanvas useSkybox 默认开形，
  与 hb_gpu env_ibl 程序化 studio 同源）；`envIntensity`
  对齐 PlayCanvas `scene.skyboxIntensity` 语义（env 照明/
  反射倍率，非 backgroundStrength、非 exposure、非可见
  skybox；welcome atlas 0.25 无 box，car atlas 2.6
  box-projected），未声明 resolved=1（PlayCanvas
  skyboxIntensity 缺省），声明 0/useEnv=false=恰零；`envBoxCenter`/
  `envBoxHalfExtents` 可选成对（单边拒，half∈(0,1000]），
  Extract Z-up→包 Y-up 换算（car 盒中心 [0,2.5,0]/half
  [9,2.5,11] 与上游 roomBox 逐值同）。`useEnv=false` 且
  kind/atlas/intensity/box 任一声明=矛盾大声拒。六键为
  /2 内加法组：旧包整组缺失读作缺省（useEnv=true、
  kind/intensity 未声明），半组/未知 kind/越界大声拒（writer 恒写
  全组；checker `hb_render::env_ibl` 与 consumer
  `hb_gpu::scene_env` 同规则，uniform 尾部 envIbl 槽
  resolved intensity/kind/box/active，env3.zw 同步
  stated intensity/mode 供线3 env_ibl fragment 消费，
  全未声明保持 0/0 mode0 默认 studio）。bob 无 env 面
  （world(hdri=) 项目键够不着）：声明 env IBL 的场景
  build_snapshot 大声拒、不静默丢；project/host
  environment= 声明（线6，welcome studio:0.25、car
  showroom:2.6+box）经 EnvDecl 落 BuildSnapshot、exporter
  逐值接进包 env 组（线2），consumer 无 CLI 旗标自动
  resolve（welcome 无旗标帧与 --env-intensity 0.25
  逐字节同；旗标只作 A/B override，日志 env_source
  标 package/flag-override/default）；atlas 真采样/RGBP
  解码已落（线6，binding4 烘焙 atlas，
  ENV_IBL_GUARD §1A/§4），代偿灯回收为登记残余。
- **几何/材质**：mesh 几何 = part GLB 文件（`file`，相对
  路径）+ TRS/center/bounds（bounds 已换 Y-up 并重取
  min/max，scale 轴序置换 (sx,sz,sy)；/1 出口 scale 未置换
  是已登记差异、不在此节静默改）；材质标量全字段含
  alphaMode/alphaCutoff/doubleSided（bob mount 拒绝的
  mask/double-sided 在 GPU 包里如实携带，不丢弃）。
- **emissive 面（线1）**：`emissive`（bob mat(emissive=)
  发光色 sRGB 三元组 [0,1]）+ `emission`（bob
  mat(emission=) 强度 [0,1000]）为 /2 内加法双键组
  （同 env 组先例）：writer 恒写、值各自可 null（未声明
  与声明 0 严格区分）；旧包双键整组缺失读作未声明，
  半组大声拒。`emission` 声明而 `emissive` null=孤儿
  大声拒（无发光色，不发明 baseColor 发光，Extract/
  checker/consumer 三门同规则）；`emissive` 声明而
  `emission` null=未声明强度，consumer resolved=1
  （glTF emissiveStrength/PlayCanvas emissiveIntensity
  缺省，登记；包内 null 仍可区分）。consumer pack 进
  材质 uniform 64B 的 emissive vec4（+48）：发光色
  sRGB→linear 一次解码（同 baseColor 规则）、w=resolved
  strength，未声明恰零（旧包帧逐字节不变）；fragment
  emissive 项不吃阴影/灯光。exporter 不再拒
  emissive/emission 通道（snapshot 原样进 Extract）；
  GLB 内材质 emissiveFactor/emissiveTexture
  （preset=gltf 的 car 展厅）仍不读——snapshot 材质是
  单一数据源，GLB 材质消费归 texture 面登记，不冒充。
- **灯**：at/look 保持 Extract 语义（sun 亦然：at=位置、
  look=瞄点），与 webgpu /1 的 sun vector=指向太阳方向不同
  拼写，以 format 标签区分、禁止混读。v2 起 spot 锥角
  angleDeg（全锥角，bob angle=）/blend 进包：spot 必须声明
  angleDeg∈(0,180)，非 spot 两字段必须 null（孤儿大声拒）。
  灯 >16 写出器大声失败（shader 数组上限，单一数据源
  `hb_render::MAX_GPU_LIGHTS`）。
- **消费门**：`hb_render::gpu_scene_check::
  validate_gpu_scene_json` 为参考校验器——缺字段/未知键/
  重复键/错类型/越界标量/悬空引用（part→material、
  view→camera）/孤儿修饰（fogHeight 无 fogSigma、
  backgroundStrength 无 background）/尾随垃圾一律大声失败
  并指名；范围与 ExtractedScene::validate 同常量。hb_gpu
  开始消费包时按此契约移植或调用，不另写一份漂移规则。
- **producer CLI 出口（线7 已落）**：`ocaml tools/humanoc.ml
  example <name> --gpu-scene-out FILE.json [--size WxH]`（main.rt
  ECS+Extract→等价校验→hb_cli gpu-scene-export）与 `render
  --project X.humanoc --gpu-scene-out FILE.json`。bounds 由真
  GLB POSITION min/max（@node 含 node TRS）派生不猜；无 Extract
  面的材质通道/fur/rig/clips/aperture 大声拒并指名；bob-only
  render knobs（bounces/ground 等）与 clearColor 缺省在报告
  note 明示不静默丢。写出前过消费门、写后回读再过门，GLB
  并排拷贝；preview/ 路径、坏路径、未知/冲突 flag 大声失败
  exit 2，不回落 bob 冒充。真例 cornell（18 entities，hb_gpu
  --scene-package SwiftShader exit 0、bounds_delta 全 0）与
  volumetric_fog（8 entities，σ0.08/spot 95°/blend0.19/sun
  逐字段核对）已验。
- **残余登记**：Extract 侧缺的材质通道（sheen/贴图
  等）不在包内（producer 大声拒；clearcoat 已接包
  additive 组，docs/FAST_CLEARCOAT.md）；hb_gpu 消费端拒 GLB node
  TRS（volumetric_fog Cube node scale/translation 大声拒，
  包本身真值），补齐须消费端应用 node TRS 且不与包 TRS 双叠。

## 宿主契约（缺口本体，仓内不写 JS）

宿主（仓外或用户批 JS 例外后）必须：① `navigator.gpu`
requestAdapter/Device，失败大声报（不回落 WebGL 冒充
WebGPU）；② 解析 scene.json + GLB（几何/UV/顶点色/贴图），
preset=gltf 的 part 保留 GLB 自有材质；③ 按 shaders.json
建两条管线、按 WGSL 头布局填 uniform（view_proj、
inv_view_proj、shadow_view_proj、灯数组、逐 part model+
material）；④ MSAA×4 HDR + depth 渲染 pbr_lite，再
fog_raymarch composite 到 canvas（sRGB 画布格式负责编码）；
⑤ 轨道相机/scrub 只改 uniform，不回写场景源；⑥ 界面明示
「构图/形态预览，非验收画面」+ frame/paramsHash 可对账。

## 缺口登记（不静默降级清单）

| 项 | 状态 |
|---|---|
| JS/浏览器宿主 | **缺失**（仓禁 JS）；入口 exit 3 大声登记 |
| `--bob PATH` 与 `render --webgpu` 同给 | 驱动接受但不使用（bob 不启动、路径不核）；登记残余，未改驱动 |
| 真机帧率/画面 | 未测，无宿主不宣称 |
| area 灯形状 | shader 内 omni 近似，size 已导出（同 playcanvas 登记） |
| preset 名 | 导出；宿主 hint，bob preset 是权重混合表 |
| subsurface/sheen/transmission/ior | 导出，shader 未消费 |
| 贴图绑定 | 文件拷贝+命名导出；UV 采样待宿主 |
| fur/rig/clips | 标志导出，静态姿态 |
| bloom | 强度导出进 uniform；无 blur pass，不假发光 |
| shadow map | fog pass 已采样；生成 pass 待宿主 |
| 光度校准（998 等） | 未做；power 原值导出，宿主对 bob 帧登记 |
| Extract environment 面 | D2 已落；gpu-scene/2 包 + producer CLI 出口已落（线7），hb_gpu 消费 cornell 真包 exit 0，volumetric node TRS 消费残余登记 |
