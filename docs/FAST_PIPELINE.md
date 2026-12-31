# fast 去光追管线清单（线5，2026-12-31）

用户目标：**fast 尽量不要光追、画质接近 PlayCanvas**
（AGENTS.md GPU 节）。本文盘点 `--fast` 当前仍走路径
追踪/降噪的面，给出去光追管线清单与 PlayCanvas 画质
锚点登记。雾/反射步进定版在 `docs/FOG_CHANNEL.md`，
本文不重复，只登记其在 fast 管线中的位置。
**bob traced 仍是唯一验收真相**：fast/GPU 帧永不进
preview/画廊/相似度台账/verify，近似差异如实登记。

## 1. 盘点：--fast 现在是什么

- bob `--fast` 本身已是**绘制模式、非光追**（bob README：
  "draws instead of tracing, on the CPU: shadows,
  reflections of the sky and lamps, glass and fur, without
  motion blur, lens blur, snow and rain"）。
  humanoc 侧已钉死：`--fast` 与 `--spp` 互斥大声失败
  （tools/humanoc.ml「--fast draws without sampling」、
  hb_render backend 同钉），fast argv 不带 spp。
- 仍走路径追踪的面只有三处：
  1. **注册 traced 的 23 例**（`tools/preview/
     traced_examples.txt` 单一登记，`ocaml
     tools/fast_probe.ml` 审计分类，未分类新条目大声
     失败）。其余示例默认 --fast 绘制。
  2. **默认 render / --preview**：render 默认 traced，
     --preview 是 bob 400px/8spp 草稿（路径追踪+降噪），
     不是 fast 面；fast 目标不改其口径，只登记。
  3. **.pipe 内的 spp/denoise/bounces 标量**：pipe_writer
     照发，--fast 下 bob 忽略采样面；denoise 在 fast 下
     仍有残留伪影（见下 denoise-artifact 桶），是 bob
     绘制内部行为，仓内无开关面，登记 blocked。
- 23 例按「什么效果逼它光追」分桶（fast_probe 实测）：

| 桶 | 例数 | 例 | 去光追形态 | 状态 |
|---|---|---|---|---|
| fog-inscatter | 5 | volumetric_fog, fog, fog_volumes, scrolling_fog, playcanvas_volumetric_fog_shafts | 确定性步进+屏幕空间 raymarch（FOG_CHANNEL 定版） | GPU 探针/场景包深度/per-light quad/反射段已真跑（线1/2/7）；shadow atlas 生产者、双边上采样、场景合成进 fast 帧未落 |
| reflection | 7 | ssr, reflection_probes, pccm, rotate_environment_map, playcanvas_welcome, playcanvas_car, solari_reflections | SSR 屏幕空间 raymarch + planar 反射相机 + probe cubemap | SSR GPU pass 已真跑（线3，hb_gpu ssr_*，--ssr 探针）；planar 地板已真跑接 welcome 场景包（线3，§8）；probe 未落 |
| fast-denoise-artifact | 3 | pan_orbit_camera_cad, pan_orbit_camera_custom_input_plugin, skybox | fast 绘制内 denoise 伪影（白方块/暗三角），非缺效果 | blocked：bob fast 内部，无仓内开关；GPU fast 路径自有 AA（TAA/FXAA）绕开 |
| shadow | 2 | shadow_caster_receiver, light_textures | shadow atlas + PCF（PlayCanvas 软盒 PCF5 形） | atlas 采样契约已落（fog 线）；atlas 生产者（阴影渲染 pass）未落；gobo alpha 贴图进 atlas 未落 |
| ao | 1 | ssao | 屏幕空间 AO（半分辨率+双边上采样） | 半分辨率 AO GPU 真跑（线8，§6）；双边上采样/场景 G-buffer 生产者未落 |
| sss | 1 | sheen_subsurface | wrap lighting + 厚度近似 | 未落 |
| lens | 2 | depth_of_field, motion_blur | CoC gather / velocity gather | 未落（config 已抄 hb_post_process，执行 blocked 登记不变） |
| specular-disc | 1 | spherical_area_lights | 解析 area 高光（LTC/球面近似） | 未落 |
| env-metal | 1 | pan_orbit_camera_minimal | env cubemap/图集反射 | 未落（env 图集无项目键，PLAYCANVAS_EVAL 登记） |

## 2. fast 管线清单（目标形态，PlayCanvas 形）

顺序即执行序；每 pass 标注分辨率与成本口径（样本数
可探针计数，毫秒须实测回填、不预估）。

| # | pass | 形态 | 分辨率 | 状态 |
|---|---|---|---|---|
| 1 | shadow atlas | 每灯 slot 渲染深度，PCF/螺旋单 tap 采样 | atlas | 采样契约落、生产者未落 |
| 2 | 几何/不透明 | 前向 PBR（GGX、env IBL、解析 area 高光） | 全 | hb_gpu scene 包 draw 已真跑；全局 env IBL 已落（线3 §9 + 线6 真 atlas RGBP 采样 binding4：烘焙 studio 分布入 PlayCanvas 布局 atlas、level mix、useSkybox 默认开、env_intensity/box projection，welcome 量化见 ENV_IBL_GUARD §4）；emissive 全链接包（§11）、texture GPU atlas 采样 binding5（FAST_TEXTURE.md）、clearcoat 数据面+shader lobe（FAST_CLEARCOAT.md）已落，area sizeY 包面 pending（非方形大声拒）；GGX 直射仍 Blinn 形、解析 area 高光半（rect/strip 近似） |
| 3 | planar 反射 | 镜像相机渲 World 层（地板排除）+ HDR mip planarReflectionMap/Matrix 赋 floor 材质 gloss0.93 + Fresnel composite 并入 fast 主帧（welcome） | 半 | welcome 已真接默认主帧（线4，FAST_PLANAR_MAIN.md）：镜像相机半分辨率、真 RGBA16F RT 直绑+oblique clip、HDR 9 级 mip、投影采样、橙色倒影 269px@env0.25（env 落地后口径，presented 源基线 175）、非地板移动 0、复跑逐字节一致；car 双 slab 线5 planar_main 已落（--planar-main） |
| 4 | SSR | 屏幕空间确定性 raymarch，edge fade、Fresnel、roughness blur | 半（反射 mask 内） | GPU pass 真跑（线3）：32 步+4 二分精修、thickness 拒穿、edge fade、Schlick Fresnel、5-tap roughness blur、env 回退，SwiftShader 854x480 三案例（wall-hit/sky-env/thin-reject）mirror mean err 0.000B、wall bad px 23、复跑逐字节一致；探针 G-buffer 为 CPU 上传，场景包 depth/normal 生产者链入未落，半分辨率/mask 调度未落 |
| 5 | SSAO | 半分辨率深度/法线 AO + 双边上采样 | 半 | AO pass GPU 真跑（线8，§6）；上采样未落 |
| 6 | 雾 raymarch | 主 pass + per-light quad + 独立 composite（FOG_CHANNEL §5） | 半 | GPU 探针链落，场景合成残余见 FOG_CHANNEL §13 |
| 7 | 透明/玻璃 | 前向 alpha，折射用屏幕空间偏移近似 | 全 | 包 draw blend 残余登记 |
| 8 | TAA | 历史累积 + jitter 轮换（雾/SSR 低步数换质量） | 全 | 未落（config 抄、执行 blocked） |
| 9 | bloom | 阈值+多级降采样（雾在 bloom 前） | 1/4 起 | bob bloom= 标量真通；GPU 形未落 |
| 10 | tonemap/曝光 | neutral/AgX + vignette（PlayCanvas 锚 bloom 0.03–0.04、vignette 0.25–0.3） | 全 | bob tonemap 面部分真通，GPU 形未落 |
| 11 | FXAA | tonemap 后 | 全 | 未落 |

原则：无 Monte Carlo、无逐样本阴影射线树、无随机
散射；遮挡只查 atlas/解析形；所有步进定步长+确定性
jitter（IGN/黄金比轮换），同输入同输出可探针。

## 3. PlayCanvas 画质锚点登记

锚点只登记目标形与可测数，不冒充已达标：

- 干净帧：无噪点、无 denoise 糊——确定性步进的直接
  结果，探针以解析式误差字节数验收（fog 链门 2.5B、
  实测 ≤0.5B 先例）。
- 雾：主 steps 24 / localSteps 12（shafts 形 32）、
  scale 0.5（FOG_CHANNEL §6 预算表）。
- 阴影：软盒 PCF5 形（PLAYCANVAS_EVAL welcome 例）；
  car 例上游无阴影，不拿它当阴影锚。
- 反射：planar 地面反射（welcome/car）+ env 图集
  （studio-env-atlas）；SSR 本节预算：32 步、半分辨率、
  25% 反射 mask 下 819,840 样本/帧（fast_probe 实测
  计数，<1M 门）。
- 后期：neutral tonemap、bloom 0.03–0.04、vignette
  0.25–0.3、TAA（car 例）。
- 帧时：真 GPU 未验（SwiftShader CPU 证据不报 fps），
  锚点待真设备实测回填，登记 blocked 不预填。

## 4. 首切片（本节落地）

`tools/fast_probe.ml`（OCaml，`ocaml tools/fast_probe.ml .`
全过）：

- 审计：23 例分桶计数钉死（reflection 7 / fog 5 /
  denoise-artifact 3 / shadow 2 / lens 2 / ao·sss·
  specular-disc·env-metal 各 1），新 traced 条目未
  分类即大声失败——fast 残余光追面从此可数、防回潮。
- SSR 确定性 raymarch CPU 参考：定步长 32 + 二分精修
  4、thickness 拒穿薄遮挡、edge fade、Schlick Fresnel、
  朝相机射线 miss 走 env 回退、坏参数大声拒绝、
  双跑逐值全等（无 RNG）。探针实测：墙面命中
  z=10.056（解析 10）、weight 1.0、6 步命中。
- 探针抓到的真问题：thickness < 步长时交叉可整段
  落在采样间漏检——有效厚度下限改为一步长，登记
  为 GPU pass 契约（thickness 须 ≥ step_len）。

## 5. Blocked / 残余（如实登记）

- GPU SSR pass 已落（线3，hb_gpu ssr_pass/ssr_spirv/
  ssr_pipeline/ssr_frame，probe --ssr）：depth+normal
  G-buffer 喂 origin/dir、env 回退合成真跑；残余：
  G-buffer 生产者是 CPU 上传探针场景（场景包几何
  depth/normal 链入未落）、roughness blur 是 5-tap
  十字近似非 mip 链、半分辨率/mask 调度未落、
  refine 在 loop 后一次（CPU loop 内精修失败续 march，
  GPU 回退 env，登记偏差，mirror 门钉净效应）。
- planar 反射地板已落（§8）；probe cubemap、SSAO
  上采样与场景 G-buffer 生产者（§6）、SSS wrap、
  LTC area 高光、TAA/FXAA 执行、shadow atlas 生产者
  均未落（清单 §2 逐项状态）。
- bob fast 内 denoise 伪影 3 例无仓内开关，靠 GPU
  fast 自有 AA 绕开前仍注册 traced，不假修。
- 真 GPU 帧时/画质并排对 PlayCanvas 未验；fast 帧
  永不进验收面，bob traced 唯一真相不变。

## 6. SSAO 切片（线8，2026-12-31）

选型：SSAO 收益面大于 planar（全场景接地感 + ssao 例
去光追面；planar 只 welcome/car 地面且需反射相机
重渲）。PlayCanvas built-in ssao 形：半分辨率
depth+normal、16 tap 确定性半球核（黄金角螺旋、
加速半径缩放）+ IGN hash 逐像素旋转（fog ign 常量，
无 RNG）、tangent frame、bias + range check
smoothstep、pow 强度曲线。`hb_gpu_probe --ssao`
（crates/hb_gpu/src/ssao*.rt，手 SPIR-V 5461w，
binding0 uniform / 1 depth R32F / 2 normal RGBA8）。

SwiftShader 854×480 真跑（427×240 半分辨率，
102,480 texel × 16 tap =
1,639,680 tap/帧）：flat 墙区 min AO 1.0000、
occluder 盒旁 band min 0.7373 / 远角 min 1.0000 /
mean 0.9859、off（intensity 0）min 1.0000、
repeat 逐字节全等；CPU 镜像 mean err 0.000B，
102,480 texel 中 2–3 个边缘 texel 6–10B（tap 落
深度边缘 texel 边界、GLSL/CPU sin/cos 翻转最近
texel，门 mean≤0.05B + over2≤16 + max≤16B 登记）。
墙/地凹角真遮蔽 flat 全图 min 0.68，min 门只 gate
墙区 v≤0.60。无 ICD BLOCKED exit 3；fog/fog-upsample
回归 ok；selftest 含 ssao +21。

残余：depth/normal 生产者是 CPU 上传探针场景，
场景包 G-buffer（package MRT 写 normal）未接；
半→全双边上采样未落（fog_upsample composite 形
可复用）；AO 合成进 fast 帧（乘 ambient）未落；
真 GPU 帧时未验。bob traced 唯一验收真相不变，
GPU/fast 帧永不进 preview/台账。

## 7. welcome 立方动画帧序列（线5，2026-12-31）

`tools/welcome_anim.ml`（OCaml）：PlayCanvas demos/welcome
立方程序动画的确定性采样器 + 逐帧工程生成器，只分析上游
参数、不抄代码资产。welcome 此前只有 clip yaw 转身
（骨骼旋转通道），hop 位移 / squash 缩放 / 眨眼登记
blocked；本节以 fast 帧序列绕开该通道：每帧一份独立
`.humanoc`，立方 15 部件（body、8 logo、双眼、双
sparkle、双颊）带扁平化 `transform=` TRS，clip 行移除，
逐帧 `bob --fast` 绘制（无光追）。traced 验收面不变：
preview/画廊/相似度/verify 不喂 fast 帧，welcome 仍注册
traced（fast 地面无 planar 反射，§1 reflection 桶残余
不变）。

参数对齐上游 demo 源码（`examples/src/examples/demos/
welcome`，行为重推导）：

| 项 | 上游参数 |
|---|---|
| hop | 时长 0.55 s，抛物线 `4t(1-t)·0.55 m`；每第 4 跳（`hopCount%4=0`）双倍高 1.1 m + 额外 +360° spin |
| rest/crouch | 首 rest 1.0 s，其后均匀 0.6–1.8 s；rest 末 0.18 s crouch |
| squash 弹簧 | 静长 crouch 0.8 / 否则 1.0，刚度 320，阻尼 14；起跳冲量 +5（spin 跳 +7），落地 −5；`width=1/sqrt(squash)` 保体积 |
| yaw | 空中 smoothstep `t²(3−2t)` 最短弧转向相机方位角 ±30° 均匀偏移 |
| blink | 首眨 2.0 s，其后每均匀 2–5 s 一次，0.15 s 三角波，眼缩放下限 0.1 |
| 步长 | dt 钳制 ≤1/30 s |

唯一偏差：上游 `Math.random` 换种子 LCG（同均匀区间），
同种子逐字节复现（确定性铁律）；相机方位角默认取
humanoc 例补偿相机 `atan2(0.85,3.6)=13.28°`（上游相机
`atan2(1.1,5)=12.41°`，`--camera-yaw` 可切）。层级扁平化：
上游 cube 根（height+yaw）→ body（底部 pivot 缩放
width/squash/width）→ logo/眼/颊；humanoc 部件烘焙在
bob z-up 世界坐标且 pivot 在原点，故每部件一条
`scale=(width,width,squash) rot=(0,0,yaw) pos=(0,0,height)`
精确等价（`(x,y,z)->(x,-z,y)` 为真旋转，yaw 符号不变）。
眼/sparkle 另绕眼心 z=0.58 眨眼缩放：
`scale_z=squash·blink`、`pos_z=height+squash·0.58·(1−blink)`，
眼心留在 squash 后的体面上、瞳孔压扁。floor/softbox
非立方子件，无 transform。

用法（默认 360 帧 @30 fps = 12 s，任意种子 spin 跳都
在序列内落地：最坏 rest 下起跳 ≤8.6 s、落地 ≤9.15 s；
帧 i 为 i+1 步积分后状态）：

```
ocaml tools/welcome_anim.ml --selftest
ocaml tools/welcome_anim.ml \
  --project-in examples/playcanvas_welcome/playcanvas_welcome.humanoc \
  --out-dir build/welcome_anim
ocaml tools/humanoc.ml render \
  --project build/welcome_anim/frame_0206.humanoc \
  --out build/welcome_anim/render_0206 --fast \
  --size 854x480 --frames 1 --render frame_0206.png
```

实测（seed 20261231）：selftest 21 项全过（首起跳帧 30、
普通跳 apex 0.5495 m 帧 38、spin 跳 apex 1.0990 m
帧 206 且 yaw 扫过 +360°、crouch squash 0.774 帧 29、
squash 范围 0.758–1.072、blink 下限 0.100 帧 184、
体积 `width²·squash=1`、dt 钳制、双跑全等、异种子
分叉、transform 串钉死）；360 帧工程 + `frames.tsv`
生成，每帧 15 条 transform、0 条 clip。关键帧
0/29/38/184/206 逐帧 `--fast` 854×480 真渲 verify ok
（18 parts、3 lights，bob 报告 `drawn (--fast)`）：
bbox 证据——apex 体底 z=0.530（height 0.5495−沉底
0.02）、spin apex 体底 z=1.079 且眼转至背面
（yaw≈198°，chevron 朝镜头）、眨眼帧眼高 0.017
（常态 0.17 的 0.1 倍、眼心 z=0.58 不动）、crouch
帧体宽 1.137×、高 0.774×。目检：浮空、压扁、眨眼缝、
spin 背面 chevron 均成立。

残余（如实登记）：fast 地面仍无 planar 反射（§2 第 3
项未落，welcome traced 注册不变）；补偿相机（距 3.6，
上游 5）使 spin apex 顶出画幅上沿——不动验收相机/
预览图，登记不假修；drag orbit 输入无通道（原登记
不变）；逐帧 bob fast 单帧实测约 6.7–16.4 s（CPU 绘制
+逐帧重载场景），360 帧全渲未在本地跑，属批处理/
Action 面，不冒充已出全序列 png；traced clip 通道
仍只有 yaw，hop/squash/blink 只在 fast 帧序列成立。

## 8. Planar 反射地板切片（线3，2026-12-31）

形态（PlayCanvas welcome 原版即 planar，SSR 留非平面
反射面）：场景包主绘制全分辨率 → 地板 mask 绘制
（地板材质黑 base + magenta emissive mutation，探针形
生产者，距离无关）→ 镜像几何半分辨率重渲
（MVP=P·V·M，M 为地板平面反射，model 槽保持 identity
使 fragment 着色是未镜像点的自身着色，cull NONE、
地板 draw 剔除）→ GPU composite
（`hb_gpu_probe --scene-package X.json --planar-floor`，
crates/hb_gpu/src/planar_floor*.rt，手 SPIR-V 759w）：
mask 内 Schlick Fresnel（真视线 cos、F0=mix(0.04,
base_linear, metallic)、strength 2.0 PlayCanvas
planar 强度校准、权重 cap 0.85）+ 5-tap roughness
blur（半径 roughness×8 半分辨率 texel）+ gamma-2.2
线性混合；mask 外逐字节直通。地板识别几何+材质双门
（薄板 + stated metallic≥0.5 + roughness≤0.35，恰一个
候选），零/多候选大声失败，不按名字猜。无 Monte
Carlo、无 RNG、无时序状态：干净/无噪口径 =
composite 复跑逐字节一致 + CPU mirror 误差门。

SwiftShader 854×480 真跑（线1 welcome fast 包
build/fast/playcanvas_welcome/scene.json，fast.ml
静态降低+亮度校准口径见 examples/playcanvas_welcome/
FAST.md）：地板 part floor plane_y 0、metallic 0.9、
roughness 0.06、F0 (0.007,0.008,0.008)（floor albedo
×0.28 校准后）；mask 地板像素 254,258/409,920
（62.03%）；反射 427×240、17 draws；composite 后
地板 changed 254,233/254,258（99.99%）、mean delta
24.58B、delta≥2B 253,846、地板 mean rgb
(47.7,69.9,76.5) vs 主帧 (28.0,44.4,50.8)、非地板
移动 0、CPU mirror mean err 0.000B / bad 0、复跑
逐字节一致、邻域差 out 0.37B vs main 0.31B。目检
反射清晰成立（镜像立方+双颊+logo chevron+软盒
光柱倒影）。负向：无 ICD BLOCKED exit 3；
--planar-floor 无场景包 / 与 --fog 同用 exit 2；
无反射地板包（floor metallic 改 0）大声失败
exit 1。SSR 回归 ok；selftest 585（planar +26）。

welcome 包口径（如实登记）：全量工程 gpu-scene-export
仍大声拒绝 rig/clip、area 非方形（无包面，他线
在途；emissive 面已落 §11、texture 已落线2、
clearcoat 已接包 docs/FAST_CLEARCOAT.md）；量化用
线1 fast 包（clip 烘焙 frame0、gradient→均值
albedo、emissive→albedo、area 方形化、亮度校准
旋钮），不进仓。
scene_consume 材质步长 48B 与 package fragment 材质
结构 64B（含 emissive 槽）错位真 bug 已由线1同节
修复（本线独立定位同根因，rebase 后只剩 planar 本体）。

残余：地平线两侧暗椭圆是软盒面板背面（emissive
剥离后 albedo 受光面）在掠射角的镜像，bob traced
为自发光亮柱——emissive 通道已落（§11），fast.ml
派生包仍 emissive→albedo 校准形、未切真通道，
切后应消（welcome 重校准节）；mask 是
mutation 绘制非 MRT material-id；主/mask/反射经
回读+上传进 composite，非 render-target 直绑；无
oblique clip 平面（平面下几何会漏入反射纹理）；
混合在 gamma-2.2 呈现空间非 HDR 线性；--fog 与
--planar-floor 未合链（互斥大声失败）；car 地板
未接（同命令待 car 包验证）；floor_gain 0.28 是
无 planar 时的 sheen 校准，接 planar 后地板带均值
须与线1联合重校准（本节未动其旋钮）。bob traced
唯一验收真相不变，fast 帧永不进 preview/台账/verify。

## 9. 全局 env IBL 切片（线3，2026-12-31）

形态（PlayCanvas useSkybox/skyboxIntensity 语义）：包
fragment 全局 env specular+diffuse irradiance，所有材质
默认吃 env（useSkybox 默认开），env_intensity 缩放
（env3.zw intensity+mode：0 未声明=默认 1、1 声明、
2 声明+box projection；intensity 0 为 env 关对照）。
env 源为程序化 studio（`crates/hb_gpu/src/env_ibl.rt`
契约 + CPU mirror，手 SPIR-V patch 两 fragment 同步：
package 2184→4089w、fog MRT 1913→3822w，uniform struct
加 envIbl0/1/2 尾成员）：反射向量按 roughness 弯向
法线（dominant-direction 预过滤近似），采样两块 overhead
软光箱面板（暖 key/冷 fill）+ 背 rim 面板 + 两条 Z 向
条灯 + horizon 带 + 暗地板/天花渐变背景；roughness
展宽 lobe（sharpness 1/(0.015+0.55r²)）并压峰
（1/(1+2.4r)，预过滤 mip 近似）；Karis Fmax Schlick
Fresnel over F0=mix(0.04, base, metallic)；diffuse =
base·(1−metallic)·studio irradiance(n)（同 studio
硬模糊形）。metallic 仅 PBR 对声明时生效（未声明
dielectric 0），roughness 未声明取注册默认 0.85，
clamp [0.03,1]。box projection：包声明 box
（uniform 尾 envIbl1/2，car roomBox centre [0,2.5,0]
half [9,2.5,11]）优先，未声明回退注册 studio box
（centre [0,1.2,0] half [7,3.2,7]，probe `--env-box`）。
数据面（useEnv/envKind/envAtlas/envIntensity/envBox
包组、gate 规则）归线2 scene_env；本节是着色面。
probe：`--env-intensity X`（0 关）/`--env-box`，仅
--scene-package，越界 exit 2。package_frame 加
env-boost mutation（intensity+8）作消费证明（car
曝光 −3.3 下诚实 on/off 差多为亚字节，证明形夸张，
与 env-darken −3 stops 同例）。

SwiftShader 854×480 真跑量化（env 关对照同包同帧）：

- car（默认 intensity 1）：mean luma 31.21→32.13
  （+0.92B），mean rgb (38.9,29.8,22.3)→(40.0,30.7,
  23.2)，p50 11→13；changed 280,943/409,920
  （68.5%），delta≥8B 反射区 8,331（2.03%），
  top-decile mean delta 6.09B，地板区 luma
  5.56→6.70，红车漆 mask luma 16.74→17.66。
  env 关帧与 env 落地前基线逐字节一致（关=精确零）。
- car 声明面端到端（包 JSON 写 env 组 intensity
  2.6+roomBox，无 probe 旗标）：mean luma
  31.21→32.87（+1.66B），changed 87.1%，delta≥8B
  3.77%，地板区 5.56→7.90，红 mask 16.67→18.54；
  数据面→uniform→fragment 真消费。
- car box（studio box，intensity 1）：与无 box 比
  changed 41.8%、delta≥8B 1.05%、mean luma −0.22B
  （视差移面板，非整体提亮，形正确）。
- fog 包回归（volumetric_fog --fog，env 进 L_surf
  pre-march）：双帧 verify ok，presented mean
  env 关 81.13→env 开 88.56B（半分辨率口径）；
  室内 hall 无声明 env 也吃默认 studio，mean 抬升
  登记（use_env=false 包面可关，数据面 gate）。
- welcome（派生包，planar 主帧同管线三档 env，
  floor 主帧 mean rgb）：env 关 (1.2,2.1,2.0) →
  env 0.25 (8.0,9.8,10.8) → env 1 (28.5,32.0,35.1)；
  composite 后 floor mean (1.9,2.9,3.1)/(8.9,10.7,
  12.3)/(30.0,33.3,36.8)，橙色倒影像素 0/175/0
  （planar 门仅 0.25 过）。即默认 intensity 1 对
  welcome 过亮约 4×，上游声明 0.25 正是校准锚——
  exporter EnvDecl 接线已落（线2）：welcome 包自带
  envAtlas=studio/envIntensity=0.25，无旗标帧与
  `--env-intensity 0.25` 逐字节同（md5 3a10ce41…），
  旗标只作 A/B override；car 包自带 showroom/2.6+box
  （包面+uniform 自测钉版，car 帧待材质去重/area
  sizeY 面落 origin）。env 校准结论：
  studio 辐射尺度与 atlas intensity 锚同量级可用，
  逐例 intensity 必须走声明面、不能全局一值。

selftest 含 env_ibl +10（mode 解码/面板 vs 暗背景/
roughness 展宽压峰/条灯/irradiance 上>前>下/Fresnel
掠射>正对/metal 染色/intensity 关零与线性/box 弯曲
与 roomBox 差异/uniform 写位）。

残余（登记不假修）：程序化 studio 非上游 env atlas
（atlas kind 声明包仍采 studio，atlas 纹理绑定节未落；
welcome 0.25/car 2.6 为 atlas 尺度锚，本 studio 按包
灯光线性尺度校准 intensity 1）——此残余已被下方
线6 修订关闭（真 atlas 采样）；env 项无遮蔽/AO
（SSAO composite 未合链）；
per-material useSkybox=false 已落包面（线3
FAST_USESKYBOX.md：包键三态+mode.w 旗+shader
intensity 门，welcome 地板声明关 env 只吃
planar）；area 补偿灯回收
（env 落地后 welcome/car fill 灯）归校准线，未动。
bob traced 唯一验收真相不变，fast 帧永不进
preview/台账/verify。

### §9 修订（线3 car env pass，2026-12-31）

上文 v1 studio 校准结论已被 car 量化推翻：stated
2.6+roomBox 只抬红漆 +4B（mean 41.69 vs traced
52.75），studio 辐射低约 4×。修订（详
[FAST_CAR_ENV.md](FAST_CAR_ENV.md)）：studio 分布
v2 atlas 形展厅（暖 horizon 带/双 panel/条灯，
lobe 展宽）+ clearcoat env 瓣（cc_w 派生权重
spec_on 门控）+ **未声明 env 改关**（mode 0
intensity 0；v2 辐射默认开会灌爆未声明室内场景，
fog hall 120.78 vs traced 73.35）。car stated
2.6+box planar-main：mean 41.69→49.05、地板带
18.60→29.80、paintR 49.7→61.4、PSNR
14.48→14.63（traced 52.75/38.87/90.9，未达标
登记）；env0 与改前逐字节一致；welcome env0.25
橙倒影 562px gate 过；fog 未声明默认 = env0。
SPIR-V 由 committed patcher tools/env_studio_patch.ml
双 fragment 同 patch（4165/3898 words）。线5续：
planar blend mix→additive（mix 使地板带 on 18.57
低于 off 19.74）+ clearcoat env 权重归一 /0.6 +
horizon pow6→pow4，同包 A/B paintR 58.3→65.5、
地板带 18.57→29.47、PSNR 12.16→12.50（origin
可消费包口径，与上富包绝对值不混算；详
FAST_CAR_ENV.md 线5节），patcher
tools/env_paint_patch.ml（4174/3907 words）。

### §9 修订（线6 真 atlas RGBP 采样，2026-12-31）

程序化 studio 采样退役：启动时把注册 studio v2
分布烘进 PlayCanvas RGBP 布局 atlas（512²，shiny
对角链 512×256→16×8、roughness 左列链
256×128→8×4、ambient 64×32@(128,384)；
env_atlas.rt 编解码/布局/烘焙/CPU 镜像采样，
粗糙链球面均值能量归一化 + 登记校准因子 0.92；
不抄上游 atlas 资产，studio 函数降为烘焙源），
RGBA8 上传（env_atlas_gpu.rt，linear/clamp/无 mip，
上游 envAtlas 采样参数）绑 set0 binding4 到全部
package-fragment pass（package/fog 几何/planar
main refl+main/planar HDR；2/3 仍 planar/shadow）。
双 fragment 程序化 spec+irradiance 段由 committed
patcher tools/env_atlas_patch.ml 删除、换真纹理
采样（level=roughness×5 相邻级 mix、1px seam
内缩、RGBP 解码 (rgb·(8−7a))²、ambient 沿法线），
4043/3776 words；上游 bend/box 与下游 Karis
Fresnel/clearcoat/diffuse/intensity 未动。注册名
studio/showroom 暂共用同一烘焙 atlas（保
0.25/2.6 锚点，showroom 独立分布登记残余）；
文件形态 envAtlas 无解码器，消费面大声拒。
welcome 校准包 SwiftShader A/B：floor luma
93.42 vs 程序化 92.60、main 73.88 vs 72.95、
orange 20065 vs 20516，frame ok（详
ENV_IBL_GUARD §4 执行记录；car 包版本差真帧
blocked 登记）。残余：shiny 导数 mip、文件
解码、代偿灯回收、env occlusion
（per-material useSkybox 已落，FAST_USESKYBOX.md）。
bob traced 唯一验收真相不变。

## 10. car planar 反射质量（线5，2026-12-31）

对象：car 双 slab planar_main（§3 pass 3）的三项质量
残余——半分辨率 map、无 normal perturbation、
roughness 线性 lod 非 GGX 预过滤。本节三项全落：
程序化微法线扰动 + roughness 预过滤近似为默认质量
形，全分辨率 map 为显式可选。**bob traced 仍是唯一
验收真相**：fast 帧永不进 preview/画廊/相似度台账/
verify。

形态（契约 `crates/hb_gpu/src/planar_main.rt`，
fragment patch `planar_main_spirv.rt`）：

1. **normal 扰动**：程序化微法线梯度
   g(world.xz)（两正弦倍频，波长约 3m/1.1m，确定性、
   无纹理、无 RNG、无闪烁），planar uv 偏移
   g·0.005·roughness，Fresnel 法线 xz 倾斜
   g·0.10·roughness（抛光混凝土地面起伏形，
   PlayCanvas distortion 形）。slab stated normal
   map 仍未被 package fragment 采样（纹理线通道），
   本形是登记的近似、不是冒充 map。幅值经目检
   校准：初版 0.016/0.30 成哈哈镜波纹，降至
   0.005/0.10 后面板倒影条直、地板无波带。
2. **roughness 预过滤近似**：5-tap 各向异性核
   （中心 0.40、环 0.15×4，权重和 1 能量守恒）
   替代 box mip 单 tap：base lod =
   clamp(roughness·max_lod − 0.5, 0, max_lod)
   （floor 1.28→0.78、platform 0.96→0.46），tap
   半径 0.65·2^lod texel，v 向按掠射拉长
   clamp(1/max(cos,0.25),1,1.8)——GGX lobe 形的
   各向异性核，登记为近似、非重要性积分。
3. **全分辨率可选**：`--planar-full` map 854×480
   （默认半分 427×240，4× 反射 texel）；
   `--planar-legacy` 质量 scale (0,0) 回旧形
   （单 tap roughness 线性 lod、无扰动，同管线
   A/B 对照）。uniform 扩 112B 带 quality vec4
   (perturb, prefilter, texel_u, texel_v)。
4. **速度形**：material+uv gate 前移后结构化分支，
   非 slab 像素跳过梯度与全部 5 tap（PlayCanvas
   按材质着色形）；slab 像素计算与契约逐字一致，
   legacy 帧与分支前逐字节相同实测。

量化（SwiftShader 854×480，car 包，env 2.6 声明值；
地板带 = 底部 34% 行，线8 同口径。派生包口径：
origin/main 的 exporter 仍拒绝 car 非方形 area 灯、
共享树包含未落 main 的 sizeY/emissive/texture 通道，
量化包在 build/ 内剥未知键、emissive 折进 baseColor
×0.045——相对 A/B 有效，绝对亮度非校准帧，
band luma 5.78 vs bob traced 38.87 即此因，
PSNR vs traced 11.01dB 只登记不作质量判据）：

| 形 | map | changed vs off | 红倒影 px | band luma | band 红 px | PSNR on/off (band) |
|---|---|---|---|---|---|---|
| legacy 半分 | 427×240 | 133357 | 31279 | 5.81 | 12536 | 35.41 (35.76) |
| quality 半分（默认） | 427×240 | 133846 | 29734 | 5.78 | 11127 | 35.48 (35.85) |
| quality 全分 | 854×480 | 132911 | 30017 | 5.78 | 11450 | 35.24 (35.48) |
| legacy 全分 | 854×480 | 132490 | 31496 | 5.81 | 12852 | 35.22 (35.51) |

- quality vs legacy（同 map）：半分 changed
  64232/409920、ge2 16353、band changed 39688、
  mean|d| 0.118B、PSNR 54.43dB（band 52.21）；
  全分 changed 60210、PSNR 54.36dB（band 52.55）。
  扰动+预过滤是细腻化不是改画面：band luma
  5.81→5.78（能量基本守恒），band 红像素
  12536→11127（核扩散摊薄峰值红、阈值口径下
  减少，目检红车/轮倒影仍可读、面板条更干净）。
- 半分 vs 全分（同质量形）：changed 36372、
  mean|d| 0.107B、PSNR 51.87dB（band 48.68）；
  legacy 半/全 PSNR 51.08dB。半分已接近全分，
  全分只作可选质量档、不改默认（速度预算）。
- 确定性：quality 主帧复跑逐字节一致（链内门）；
  legacy 形与旧 binary 指标逐项相同、分支后帧
  逐字节相同。负向：`--planar-full` 无
  `--planar-main` exit 2；无 ICD BLOCKED exit 3。
- 速度（SwiftShader CPU 链时间，含 selftest+解析+
  反射+mip+3~4 次主帧提交，user 时间 2 跑）：
  旧 1-tap binary 7.8/8.0s，新 legacy（5-tap
  分支形）7.7/7.8s——分支跳过非 slab 后与旧形
  同速；quality 默认链 9.8/11.3s（多一次 legacy
  A/B 主帧提交，生产帧无此项）；全分链
  11.3/10.9s。真 GPU 帧时未验，不宣称 fps。
- selftest 658（rebase 后基线，本线 +12：质量契约 pin、预过滤
  lod/radius/拉长、梯度有界/平滑、uniform
  quality vec4、patch 5 采样+Sin/Cos、band
  luma/红/PSNR、quality delta 正负例）。

残余（登记不假修）：扰动是程序化梯度非 slab
normal map；预过滤是 5-tap 核近似非 GGX 积分；
car 包生成仍依赖未落 main 的 exporter 通道
（sizeY/texture；emissive 已落 §11），量化为派生包相对
A/B；真 GPU 帧时未验。bob traced 唯一验收
真相，fast 帧永不进 preview/台账/verify。

## 11. emissive 接包 exporter（线1，2026-12-31）

形态（全链，契约 docs/WEBGPU.md emissive 面）：
snapshot mat= emissive/emission → gpu-scene-export
原样进 ExtractedMaterial（新字段，validate：发光色
[0,1] 三元组、强度 [0,1000]、emission 无 emissive
孤儿大声拒）→ 包 JSON additive 双键组
`"emissive": [r,g,b]|null, "emission": n|null`
（旧包双键缺失读未声明、半组拒，env 组先例）→
checker 与 hb_gpu consumer 同规则三门 → scene_consume
pack 材质 uniform 64B emissive vec4（+48，发光色
sRGB→linear 一次解码、w=resolved strength：
emission 未声明 resolved=1 登记，未声明 emissive
恰零）→ package fragment 既有 emissive 项
（不吃阴影/灯光）。build_snapshot 回 bob 侧同字段
携带（pipe mat(emission=, emissive=) 真出），防双真相。
exporter 不再拒 emissive/emission（texture 面线2
已落 exporter，hb_gpu texture consumer 已落线2，stated texture 与 emissive 组共存自测过，fragment 采样待
consumer 节）；clearcoat 已接包（线3，
docs/FAST_CLEARCOAT.md）；仍拒 sheen/sub-surface/
aniso/transmission/ior/rig/clip（welcome 全量
导出首拒 rig/clip 实测）。

自测：hb_cli selftest ok（hb_render 132，含 Extract/
writer/checker/exporter emissive 正负例）；hb_gpu
selftest 699（解析/pack 回读 0.75→0.522522、
0.95→0.890005、w=3、旧包零、默认强度 1、半组/
孤儿/HDR/>1000 拒）。真导出探针（build/emissive-probe，
welcome softbox 形 emissive 0.75,1,0.95×3 面板+地板，
不进仓）：包文本逐值、消费门过；SwiftShader
854×480 on/off（同包 emissive 改 null/null）changed≥2
48932/409920（11.94%，恰面板像素）、mean|d| 17.87B、
max 168B、mean channel 18.90 vs 1.03，复跑逐字节
一致，mutation 门全过。fast 帧不进 preview/台账。

残余（登记不假修）：GLB 内材质 emissiveFactor/
emissiveTexture（preset=gltf car 展厅 Panel/Wall）
仍不读，归 texture/GLB 材质面，car 包该面未通；
clearcoat 通道已落（线3 FAST_CLEARCOAT）；welcome
fast.ml 派生包仍 emissive→albedo 校准形（panel/
logo gain），切真
emissive 通道须 welcome 重校准一节（软盒暗椭圆
残余同节消）；emission 未声明的 bob 默认强度
未实测，resolved=1 为 glTF/PlayCanvas 缺省登记。
bob traced 唯一验收真相，fast 帧永不进
preview/台账/verify。
