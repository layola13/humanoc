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
  --frames/--fps/--render` 与 `--webgpu` 同给即 exit 2；
  `--webgpu` 只属于 `render`，其他命令给即 exit 2；重复给
  （含 `--webgpu --gpu`）exit 2。hb_cli 侧同规矩
  （`crates/hb_cli/src/args.rt` render_webgpu，内部命令
  `webgpu-export` 由驱动以 stdin 项目文本调用，同
  playcanvas-project 形态）。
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
  "lights": [{"kind": "sun|point|spot|area", "vector": [x,y,z],
              "look": null, "color": [r,g,b], "power": 3,
              "radius": null, "size": null,
              "angleDeg": null, "blend": null}],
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
不静默截断；无 camera 大声失败。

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
| 真机帧率/画面 | 未测，无宿主不宣称 |
| area 灯形状 | shader 内 omni 近似，size 已导出（同 playcanvas 登记） |
| preset 名 | 导出；宿主 hint，bob preset 是权重混合表 |
| subsurface/sheen/transmission/ior | 导出，shader 未消费 |
| 贴图绑定 | 文件拷贝+命名导出；UV 采样待宿主 |
| fur/rig/clips | 标志导出，静态姿态 |
| bloom | 强度导出进 uniform；无 blur pass，不假发光 |
| shadow map | fog pass 已采样；生成 pass 待宿主 |
| 光度校准（998 等） | 未做；power 原值导出，宿主对 bob 帧登记 |
| Extract environment 面 | GPU_EVAL D2 未落；本导出走 BuildSnapshot（fog/world/exposure 现成），与 bob 同源但非 Extract 同源，登记 |
