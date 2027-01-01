# PC_RENDER — PlayCanvas 底层 render 真执行出图（线 R2，2027-01-01）

用户要求：playcanvas 底层 render 真执行出图，不要只 bob preview。
本线把 welcome 例经 `hb_pc_*` 场景/材质/灯 → lowered lit →
`hb_gpu` SwiftShader 真 draw 出图 854×480，与 bob traced 并排对照。
**bob traced 仍是唯一验收真相**；pc-render 帧不进 preview/画廊/
相似度台账/verify，像素统计不是相似度分。

## 链路（全真执行，无假帧）

```
crates/hb_pc_render/src/scene.rt
  PcApp typed rows（2 rect spot 灯、camera fov34/neutral/exp2 fog）
  + 9 StandardMaterials（hb_pc_material registry-checked setters，
    与 examples/playcanvas_welcome/main.rt 同一声明集）
  + 18 GLB parts（gen.ml 产物，glTF y-up = PlayCanvas 帧）
crates/hb_pc_render/src/program.rt
  两类材质程序 body（clearcoat+diffuse vertex colour 渐变）/
  standard（其余 part，per-part uniforms）
  hb_pc_graphics standard frontend（stdDeclarationPS+stdFrontEndPS）
  + lit assembly（TONEMAP=NEUTRAL/FOG=EXP2/GAMMA=SRGB，
    env-atlas reflection/ambient，2 SPOT）
  -> hb_pc_spirv contract 门 lowering（ready，executed=false）
  -> hb_gpu spirv_consume 门（plan+create-version）
  -> hb_gpu spirv_lit_link 程序 link（varyings 对钉、binding 重映射）
crates/hb_pc_render/src/device*.rt
  hb_gpu fog_device bring-up + sys externs，colour+depth
  framebuffer，2 pipeline，18 indexed draws，readback
tools/pc_render_welcome.ml
  OCaml 驱动：foreign 链构建（同 gpu_build 形态，--unproved，
  std 预编译 .rti）+ VK_ICD_FILENAMES 钉 SwiftShader 运行
  + bob 并排图/像素统计
```

运行：`ocaml tools/pc_render_welcome.ml`（仓根）。
产物（build/ 不进仓）：

- `build/pc-render/playcanvas_welcome_pc.png`（854×480 RGBA）
- `build/pc-render/playcanvas_welcome_side_by_side.png`
  （左 bob traced preview，右 pc-render）
- `build/pc-render/playcanvas_welcome_stats.txt`

## 实测（2027-01-01，SwiftShader Device (Subzero) type=cpu）

先在隔离 HEAD `a1afa4f` worktree 构建运行（当时主仓 hb_gpu
他线 WIP 未碰），后在主仓 HEAD `b5558df` 重跑驱动复现同数。

- program body：vertex 1217w / fragment 10473w，descriptors 17，
  varyings 4，remapped 14，attributes 4
- program standard：vertex 982w / fragment 9776w，descriptors 15，
  varyings 3，remapped 12，attributes 3
- 18 draws 全 rasterize：covered 330521/409920（80.6%，含大地板），
  centre (165,132,108)，corner (38,48,52) = clear #263034
- 像素统计：bob mean_rgb (70.4,71.4,60.1) std (58.0,58.0,57.5)；
  pc mean_rgb (53.8,57.3,53.5) std (54.0,48.7,46.9)；
  diff MAE (31.19,35.32,36.05) RMSE 55.49（字节单位，
  不同渲染器/光照模型，不是相似度分）
- 目检：橙色圆角立方（渐变+clearcoat）、眼睛/腮红、顶部与侧面
  logo chevron 发光、左 softbox 发光板、地板地平线+雾均真出图；
  正面偏棕灰（见残余 env/rect），地板近黑（无 planar 反射）。

## blocked / 补偿登记（具名，不假装）

| 项 | 状态 |
|---|---|
| RECT area light shape | **blocked**：fragment lowering 停在 area-light `struct`（实测 line 666/790 type 'struct'）。灯按 PUNCTUAL spot 执行，typed colour/intensity/cone/range 照用；colour 带 intensity/16 具名补偿（punctual `getFalloffInvSquared` 的 16/(d²+1) vs rect 仅 range-window，intensity 6 是 rect LTC 校准值） |
| shadow（castShadow=true） | **blocked**：shadow-map sampler 在 hb_gpu resources 无 image 面，且本线未建 shadow pass；options cast_shadow=false，无阴影 |
| env-atlas 资产 | **已真采样**（线3，见下节）；无参数时清除中性色仅作 A/B 对照 |
| planar reflection 地板 | **blocked**：floor 反射源仍 env-atlas，无 planar pass；地板近黑、无立方倒影 |
| backdrop sphere（unlit, cull FRONT） | 未画：lit options 无 unlit 面；以 clear colour #263034 + exp2 fog 代替，具名 |
| useLighting=false（sparkle/glow） | lit options 无 unlit 面；standard 程序黑 diffuse + emissive 执行，具名近似 |
| diffuse texture map | **blocked**：textured diffuse 变体 lowering 报 GLSL error line 377（expected expression '{'）；body 渐变走上游真路径 diffuseVertexColor 逐顶点生成（#ffab45→#f06530），非贴图冒充 |
| TEXCOORD_0 | hb_gpu scene_glb 不消费（unconsumed_attrs 登记）；vUv0 fragment 未用，vertex_texCoord0 喂 0，具名 |
| bloom / vignette / CameraFrame post | 未执行（hb_pc_post 仍声明面）；无 bloom 光晕/暗角 |
| 相机/灯位 | PcApp entity 无 transform 面；位置取 main.rt host attach 校准值（bob z-up）经 (x,z,-y) 转 PlayCanvas y-up。host 机位与上游 camera (1.1,1.5,5) 不同，右 softbox 在画外；构图与 bob preview 左右关系不同（bob 相机约定），登记不冒充同机位 |
| 动画（hop/squash/blink/yaw） | 静态帧 t=0 姿态，未执行 script 动画 |

## 口径

- Shader.ready 只表示 lowering 子集内真降；executed 是本线
  draw 事实（SwiftShader CPU Vulkan），不表示真 GPU 帧率。
- 无 ICD/设备时驱动 exit 3 大声 BLOCKED，不回退 bob 冒充。
- 未知 uniform member / attribute / 材质参数 / 灯 shape
  一律大声失败，不静默零喂。
- 文件行数均 ≤1000；无 Python/JS；Rattle 一律 `--unproved`；
  extern 仍只在 hb_gpu（本 crate 只用其 pub 面）。

## envAtlas 真采样（线3，2027-01-01）

welcome 的 scene envAtlas（studio-env-atlas.png，512² RGBP）
已真上传 scene_envAtlas sampler：驱动 ffmpeg 解 PNG→raw
RGBA8（标注解码），`--env-atlas-raw/--env-atlas-size` 传入，
staging buffer→vkCmdCopyBufferToImage，linear/clamp/no-mips
（上游 scene.js setter 口径），row0=v0（flipY=false，无翻转）。
reflection 源由 ENVATLASHQ 改 ENVATLAS：scene 只有 envAtlas
无 skybox cubemap 时上游 resolve 为非 HQ（reflectionEnv），
descriptors body 17→16 / standard 15→14，fragment
10473→10834w / 9776→10137w（shiny rect 分支）。skyboxIntensity
0.25 uniform 不变。无 atlas 参数时仍清除暖亮中性色
[0.9,0.86,0.8,1] 作 A/B 对照（驱动双跑）。

实测（SwiftShader 软件 Vulkan，非真 GPU；854×480）：
真 atlas mean_rgb (40.8,40.8,37.4) centre (138,99,71)，
补偿对照 (53.8,57.3,53.5) centre (165,132,108)（与改前
登记数一致），A/B changed 315985/409920 px（77.1%）
mae_rgb (12.99,16.65,16.46)；对 bob traced MAE
(38.73,41.32,40.97) RMSE 60.85（补偿时 31.19/35.32/36.05，
真环境方向性强、地板 ambient 向下近黑，均匀补偿反而
均值更近 bob——像素统计非相似度，不冒充变好）。
重跑 byte-identical（md5 0f1ad407）；错 size 大声 exit1。
CPU 面公式与 welcome/car 量化见 hb_gpu::env_atlas +
tools/env_atlas_probe.ml。残余：package fastpl 绑定面
仍程序化 studio、cubeMapRotation、planar 地板、rect
灯形（见上表其余行）。
