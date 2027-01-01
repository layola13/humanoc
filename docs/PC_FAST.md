# PC_FAST — 通用 PlayCanvas fast 入口（任意 example 一键真出图）

用户指令（2027-01-01）：之前完成的 pc demo 全部支持 pc
fast 真出图，包括 bevy 所有例子；批量渲染丢 GitHub
Action，本地只测特性拿几张。**pc fast / fastpl 帧非
验收**，不进 preview/画廊/相似度台账/verify；bob
traced 仍是唯一验收真相。本地 SwiftShader、Action
Mesa lavapipe 均为软件 Vulkan（非真 GPU），不宣称帧率。

## 入口（通用化，非逐例手写）

```
ocaml tools/humanoc.ml example <name> --fastpl [--size WxH] [--out DIR]
ocaml tools/humanoc.ml render --project X.humanoc --fastpl [--render x.png]
# 产物: <out>/<name>_fastpl.png + <name>_fastpl.ppm（同像素）
# 直接跑二进制:
ocaml tools/pc_fast_build.ml            # -> build/hb_pc_fast
./build/hb_pc_fast --scene-package DIR/scene.json \
    --out frame.png --ppm frame.ppm --size 854x480
```

链路（每段真执行，失败具名分类
`PCFAST-FAIL class=package|asset|assemble|lowering|gate|link|uniform|attribute|sampler|draw|io`）：

```
main.rt / X.humanoc
  -> Extract -> humanoc-gpu-scene/2 包 (scene.json + part GLB)
  -> hb_pc_fast (crates/hb_pc_fast): 包解析 (hb_gpu 消费门)
  -> hb_pc_graphics standard frontend + lit 组装
     (按 alpha 类 opaque/mask/blend 各一变体)
  -> hb_pc_spirv lowering (contract 门 + subset, 词相等)
  -> hb_gpu SPIR-V gate + spirv_lit_link
  -> hb_pc_render device 面 (lib.rt 共享) Vulkan draw
  -> PNG + PPM + 分段计时 (program/pack/draw/total ms)
```

`--fast` 保持 bob 原生不动；`--fastpl` 后端已由旧
hb_gpu_probe 包管线换为本 PlayCanvas lit 路径（probe
仍可经 `gpu` 命令到达）。无 ICD/设备 exit 3 大声
BLOCKED，不回退 bob、不出假帧；用法错误 exit 2。

## 包 -> PlayCanvas 映射（具名，非逐例调参）

- 灯：sun->DIRECTIONAL 颜色 `srgb_lin(color)*power/pi`；
  point->OMNI、spot->SPOT、area->SPOT 宽锥站位（RECT
  LTC lowering 仍 blocked，见 PC_RENDER.md），punctual
  颜色 `srgb_lin(color)*power/(4pi^2)/16`（PC
  getFalloffInvSquared 的 16/(d^2+1) 对包校准
  power/(4pi^2)/(d^2+size^2)），area 乘 rect 校准
  3.9（package_shader 同源）；radius=声明 range，
  未声明 1e4（window~1，登记近似）。
- 材质：baseColor sRGB->linear diffuse；gloss=
  1-roughness（未声明 roughness 0.6 / metallic 0，
  WEBGPU.md 登记缺省，不把 null 当 0 画黑）；
  metalness_tint 必开（否则 frontend metalness 常数
  1 杀 diffuse，实测定位）。
- 贴图（texture 线 2027-01-01 全链）：包材质
  texture/textureUv/textureTscale（Extract→gpu-scene/2
  →consumer，图片随包拷贝，缺图大声拒）；采样变体
  alpha 类 x {notex, uvtex, boxedtex}——uvtex 走
  TEXCOORD_0（uv tiling 1/tscale），boxedtex 为 bob
  世界空间 triplanar（textureUv 未声明/false，
  boxScale=1/tscale）；diffuse 图 decodeGamma 乘
  diffuse、alpha 作 opacity 图乘 dAlpha，opaque
  贴图 alpha-test 0.5（bob 图片 mask）。preset=gltf
  时 GLB primitive 材质为真相（逐 primitive draw）：
  baseColorFactor（linear）x baseColorTexture
  （PNG 解码、sampler wrap/filter、KHR_texture_
  transform）、metallic/roughness/emissive factor、
  alphaMode/cutoff；无 material index 用 glTF 缺省
  材质。PNG 解码在 hb_gpu scene_image（全色型/
  Adam7/CRC/Adler 校验）；JPEG 无解码器大声拒登记。
- .gltf 文本资产：exporter 侧归一为自包含 GLB
  （外部 .bin 拼接、外部/ data-URI 图片嵌入，
  包 part 改名 .glb，包永不引用 .gltf/ sidecar）；
  逃逸/远程/缺失 sidecar 大声拒。
- 环境：ENVATLAS reflection/ambient 走共享 device
  的 cleared-neutral sampler（具名补偿，同 welcome
  A/B 面），skyboxIntensity=envIntensity（useEnv=
  false 时 0）；background*strength -> constant
  ambient；fogSigma>0 -> FOG=EXP2 density=sigma
  （bob exp(-sigma*d) vs PC exp(-(density*d)^2)，
  具名近似，无体积光束）；exposure stops ->
  exp2(stops)*EXPOSURE_TRIM（hdr_present 校准），
  TONEMAP=ACES/GAMMA=SRGB。
- 相机：包 view/camera 原样；near/far 包内无，由
  相机到 parts bounds 球距离派生并打印；ortho
  half-height 1.0 登记值（hb_gpu camera.rt）。
- 几何：part GLB 真资产（scene_glb，node TRS 烘焙），
  包 TRS 作 model 矩阵 T*R(euler XYZ)*S，法线逆转置，
  镜像 scale 翻 winding；invisible part 跳过计数。

## 本地特性抽测（2027-01-01，SwiftShader 854x480）

| 例 | 结果 |
|---|---|
| bevy 3d_scene | pass draws=2 covered=62.5% mean_rgb=[75,72,69] distinct=5 total~0.9-1.2s |
| pc playcanvas_hdr | pass draws=52 verts=93463 covered=37.9% mean_rgb=[84,87,96] distinct=6 total=818ms（贴图面缺失，平涂材质） |
| bevy animated_mesh | pass 出图 draws=2 mean_rgb=[6,8,5] distinct=10（Fox 剪影真几何，贴图/材质面缺失偏暗） |
| bevy billboard（texture 线复抽） | pass draws=21 textured=18uv mean_rgb=[26,26,21] distinct=46（icon/bird/hat-guy 图可见，alpha cutout 成立；整场偏暗为亮度校准残余） |
| bevy gltf_load_gltf（texture 线复抽） | pass draws=6 textured=6uv glb_material=6 mean_rgb=[40,40,42] distinct=34（FlightHelmet.gltf 归一 7159660B GLB，baseColor 图可见；normal/metallicRoughness/occlusion 图计数未消费） |
| bevy animated_mesh（texture 线复抽） | pass draws=2 textured=1uv glb_material=1 mean_rgb=[5,5,2] distinct=13（Fox 纹理橙/白斑可见，近黑主因已非纹理：exposure -1.6 + 灯校准 + env IBL 未真采样残余） |
| bevy asset_repeated_texture（texture 线复抽） | pass draws=63 textured=3boxed mean_rgb=[41,41,41] distinct=19（三档 tscale triplanar 可分） |
| bevy volumetric_fog | pass draws=1 covered=99.8% mean_rgb=[143,140,130] distinct=29 |
| pc playcanvas_welcome | pass（rig/clips 包面落地后）draws=18 covered=80.6% mean_rgb=[23,25,23] distinct=36 rig custom clip=turn t=1.25 bound=15 unbound_static=3 channels_unconsumed=[body:clearcoat] total=592ms |
| pc playcanvas_depth_of_field | pass draws=52 covered=38.5% mean_rgb=[106,100,93] dof_stated=true（aperture/focus 有包面，thin-lens DOF 未执行计数） |
| bevy animated_transform | pass draws=2 covered=3.7% mean_rgb=[42,44,45] rig custom clip=orbit t=1.25 bound=2 unbound_static=0 |

全量 pass/fail/blocked 清单以 Action census 为准
（tools/pc_fast_census.ml + pc-fast-census.yml，
16 分片、lavapipe ICD 钉版、std .rti 缓存复用、
playcanvas 分支相关路径 push 或 workflow_dispatch
触发；见 docs/PC_FAST_CENSUS.md）。

## 残余（登记，不假修）

- 贴图残余：JPEG 解码缺失（大声拒）；GLB
  normal/metallicRoughness/occlusion/emissive 图
  计数未消费；texCoord!=0 拒；无 mip（minification
  aliasing）；纹理上传未去重（逐 draw 拷贝）。
- rig/clips/bind/aperture/focus 与材质通道
  （clearcoat/sheen/sss/aniso/transmission/ior/
  rough/bump/normal maps）已有 Extract+gpu-scene/2
  additive 包面，导出不再拒；pc-fast 按 --time
  求值 custom rig 第一 clip（单骨刚体 bind），
  channels/DOF 只计数未执行。仍大声拒：fur、
  named-kind rig pose/cycle、multi-bone bind、
  mirrored 未声明骨、第一 clip 为 bob builtin
  cycle；whole-pose auto-weight skinning 未执行，
  unbound part 静态计数，不拿 bind pose 冒充。
- env atlas 真字节未上传（cleared-neutral 补偿）；
  阴影未执行（shadow 灯计数）；blend pipeline
  状态未开（opacity uniform 已喂）；double-sided
  仍 BACK cull（计数）；post/bloom/planar 未执行。
- 亮度校准为包校准常数直译，未逐例对 bob 调参；
  帧与 bob 的差异如实存在，不报相似度。
