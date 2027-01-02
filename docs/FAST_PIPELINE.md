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
| reflection | 7 | ssr, reflection_probes, pccm, rotate_environment_map, playcanvas_welcome, playcanvas_car, solari_reflections | SSR 屏幕空间 raymarch + planar 反射相机 + probe cubemap | SSR GPU pass 已真跑（线3，hb_gpu ssr_*，--ssr 探针）；planar 地板已真跑接 welcome 场景包（线3，§7）；probe 未落 |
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
| 2 | 几何/不透明 | 前向 PBR（GGX、env IBL、解析 area 高光） | 全 | hb_gpu scene 包 draw 已真跑；全局 env IBL 已落（线3，§8：程序化 studio specular+diffuse、useSkybox 默认开、env_intensity/box projection，car/welcome 量化）；GGX 直射仍 Blinn 形、解析 area 高光半（rect/strip 近似） |
| 3 | planar 反射 | 镜像相机渲 World 层（地板排除）+ HDR mip planarReflectionMap/Matrix 赋 floor 材质 gloss0.93 + Fresnel composite 并入 fast 主帧（welcome） | 半 | welcome 已真接默认主帧（线4，FAST_PLANAR_MAIN.md）：镜像相机半分辨率、HDR 9 级 mip、投影采样、橙色倒影 528px@env0.25、复跑逐字节一致；car 双 slab 线5 planar_main 已落（--planar-main） |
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
- planar 反射地板已落（§7）；probe cubemap、SSAO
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

## 7. Planar 反射地板切片（线3，2026-12-31）

形态（PlayCanvas welcome 原版即 planar，SSR 留非平面
反射面）：场景包主绘制全分辨率 → 地板 mask 绘制
（地板材质 magenta base + 曝光 +6 档 mutation，探针形
生产者）→ 镜像几何半分辨率重渲（MVP=P·V·M，M 为地板
平面反射，model 槽保持 identity 使 fragment 着色是
未镜像点的自身着色，cull NONE、地板 draw 剔除）→
GPU composite（`hb_gpu_probe --scene-package X.json
--planar-floor`，crates/hb_gpu/src/planar_floor*.rt，
手 SPIR-V 759w）：mask 内 Schlick Fresnel（真视线
cos、F0=mix(0.04, base_linear, metallic)、strength
2.0 PlayCanvas planar 强度校准、权重 cap 0.85）+
5-tap roughness blur（半径 roughness×8 半分辨率
texel）+ gamma-2.2 线性混合；mask 外逐字节直通。
地板识别几何+材质双门（薄板 + stated metallic≥0.5
+ roughness≤0.35，恰一个候选），零/多候选大声失败，
不按名字猜。无 Monte Carlo、无 RNG、无时序状态：
干净/无噪口径 = composite 复跑逐字节一致 + CPU
mirror 误差门。

SwiftShader 854×480 真跑（welcome 场景包，口径见下）：
地板 part floor plane_y 0、metallic 0.9、roughness
0.06、F0 (0.021,0.031,0.035)；mask 地板像素
201,782/409,920（49.22%）；反射 427×240、17 draws；
composite 后地板 changed 160,893/201,782（79.7%）、
mean delta 0.55B、delta≥2B 结构像素 29,338
（14.5%）、地板 mean rgb (0.7,0.3,0.8) vs 主帧
(0.0,0.1,0.0)、非地板移动 0、CPU mirror mean err
0.000B / bad 0、复跑逐字节一致、邻域差 out 0.02B
vs main 0.00B。提亮目检反射结构正确（镜像立方 +
logo chevron + 软盒倒影）。负向：无 ICD BLOCKED
exit 3；--planar-floor 无场景包 / 与 --fog 同用
exit 2；无反射地板包（floor metallic 改 0）大声
失败 exit 1。SSR 回归 ok；selftest 584（planar +26）。

welcome 包口径（如实登记，不冒充全量包）：HEAD 的
gpu-scene-export 对 welcome 全量工程大声拒绝——
rig/clip（yaw turn 无包面）、clearcoat、emissive/
emission、texture、area 灯非方形（size 一维）均无
包面（emissive/texture/sizeY 他线在途）。量化包为
build/ 内派生工程导出：几何/相机/灯位/地板材质
metallic-roughness 原样，剥 rig/clip（静态 bind
pose）、clearcoat、emissive（logo/软盒只剩 base
色）、gradient texture（body base 取渐变中调
0.96,0.48,0.24）、area 尺寸等面积方形化。派生包
不进仓；全量 welcome 包待导出面补齐后同命令复跑。

同节修复真 bug：scene_consume 材质步长 48B 与
package fragment 材质结构 64B（含 emissive 槽）
不一致，material≥1 在 shader 里读错位（welcome
地板读到零区、body emissive 槽读到 logo base 变
灰白）。步长改 64B、uniform 5216B（与他线在途
emissive 通道改动同值）。

残余：主帧近黑是既有包着色校准问题非反射问题——
area 灯 point 形衰减（rect 应约 4×）+ fog 校准
exposure trim 0.087，welcome 立方正面字节约 4 vs
bob traced 约 135，反射因此数值真但视觉弱；重校准
归 HDR/灯光线，不在本节偷改。mask 是 mutation
绘制非 MRT material-id；主/mask/反射经回读+上传进
composite，非 render-target 直绑；无 oblique clip
平面（平面下几何会漏入反射纹理，welcome 无此
几何）；混合在 gamma-2.2 呈现空间非 HDR 线性；
--fog 与 --planar-floor 未合链（互斥大声失败）；
car 地板未接（同命令待 car 包验证）；普通
--scene-package welcome 帧 verify 门仍失败（暗场景
clear/mutation 判据，planar 路径自有 verify）。
bob traced 唯一验收真相不变，fast 帧永不进
preview/台账/verify。

## 8. 全局 env IBL 切片（线3，2026-12-31）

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
  exporter EnvDecl 接线后 welcome 包自带 0.25 落地，
  在此之前 welcome fast 帧须 `--env-intensity 0.25`
  才对锚；car 反之声明 2.6（上条）。env 校准结论：
  studio 辐射尺度与 atlas intensity 锚同量级可用，
  逐例 intensity 必须走声明面、不能全局一值。

selftest 含 env_ibl +10（mode 解码/面板 vs 暗背景/
roughness 展宽压峰/条灯/irradiance 上>前>下/Fresnel
掠射>正对/metal 染色/intensity 关零与线性/box 弯曲
与 roomBox 差异/uniform 写位）。

残余（登记不假修）：程序化 studio 非上游 env atlas
（atlas kind 声明包仍采 studio，atlas 纹理绑定节未落；
welcome 0.25/car 2.6 为 atlas 尺度锚，本 studio 按包
灯光线性尺度校准 intensity 1）；exporter EnvDecl
接线未落（在途包仍 mode 0 默认 1，声明面靠包 JSON
直写验证）；env 项无遮蔽/AO（SSAO composite 未合链）；
per-material useSkybox=false 无包面；area 补偿灯回收
（env 落地后 welcome/car fill 灯）归校准线，未动。
bob traced 唯一验收真相不变，fast 帧永不进
preview/台账/verify。
