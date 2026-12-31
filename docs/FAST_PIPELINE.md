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
| reflection | 7 | ssr, reflection_probes, pccm, rotate_environment_map, playcanvas_welcome, playcanvas_car, solari_reflections | SSR 屏幕空间 raymarch + planar 反射相机 + probe cubemap | SSR GPU pass 已真跑（线3，hb_gpu ssr_*，--ssr 探针）；planar/probe 未落 |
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
| 2 | 几何/不透明 | 前向 PBR（GGX、env IBL、解析 area 高光） | 全 | hb_gpu scene 包 draw 已真跑（解析雾标志清零形） |
| 3 | planar 反射 | 反射相机重渲镜面面（welcome/car 地面） | 半 | 未落（两例 fast 重做口径/残余/PlayCanvas 差异台账见 PLAYCANVAS_FAST_REDO.md） |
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
- planar 反射相机、probe cubemap、SSAO 上采样与场景
  G-buffer 生产者（§6）、SSS wrap、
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
