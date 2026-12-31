# Planar 反射进 fast 主帧（线4，2026-12-31）

对象：welcome 地板 planar 反射。线3 切片
（[FAST_PIPELINE.md](FAST_PIPELINE.md) §7）是镜像几何 +
屏幕空间 composite、只在 `--planar-floor` 探针帧里；
本线按 PlayCanvas 写法真接进 welcome scene 包的
**fast 主帧**：默认 `--scene-package` 帧只要包里恰有一个
反射地板就自动带 planar composite，不再是探针孤帧，
`--planar-floor` 保留为同一链的别名（逐字节同帧实测）。
**bob traced 仍是唯一验收真相**：fast 帧永不进
preview/画廊/相似度台账/verify，帧文件标注 fast 非验收。

## 形态（PlayCanvas 形）

1. **镜像相机渲 World 层**：相机 eye/target 跨地板平面
   y=plane_y 镜像（proper rotation，winding/culling 与
   主相机同形，不用镜像几何），半分辨率渲全部 draw
   **除地板自身**（layer 排除），push-constant 相机位 =
   镜像 eye，view 相关着色是反射相机自己的。投影带
   **oblique 近平面**（Lengyel 形，近平面=地板平面），
   平面下几何硬件裁剪、不漏入 map；纹理矩阵仍 plain
   bias·P·V 投影形。
2. **真 RGBA16F RT + mip**（2026-12-31 本线优化）：
   镜像渲染经 fog-MRT package fragment 直写 linear
   HDR L_surf（无 exposure/tonemap、无 presented
   RGBA8 量化）进 mip 链 RGBA16F render target
   （427×240 → 9 级，linear blit 生成），该 RT 的
   view **直绑** composite 的 planarReflectionMap
   （render-target-as-texture，map 不经 CPU 上传）；
   level0 回读仅供 CPU mirror 判读与 HDR 统计
   （max/>1 像素数，presented 源陈述不了的范围）。
   analytic fog stated 旗在反射 uniform 副本清除
   （fog 只在主帧一次；保留 stated 实测更暗：
   env0.25 map mean luma 0.0275 vs 0.0303、橙色
   173 vs 269px，welcome fog 把 cube 倒影衰减向
   暗 fog 色）。
3. **每帧赋 floor 材质**：`FloorPlanarMaterial`
   （`crates/hb_gpu/src/planar_reflection.rt`）
   planarReflectionMap（上条 HDR mip 图）+
   planarReflectionMatrix（bias·P_refl·V_refl，地板点
   P 投影采样 uv=(M·vec4(P,1)).xy/w）+ **gloss 0.93**
   （上游 stated；包 roughness 0.07 是 bob 校准值不覆盖），
   gloss 选 mip lod=(1−0.93)·8=0.560。
4. **composite 并入主帧**：GPU fullscreen pass
   （`planar_reflection_spirv.rt` 手 SPIR-V 1169w）地板
   像素射线-平面重建地板点、投影采样 map、Schlick
   Fresnel（F0 按材质：dielectric 0.04 / 金属染色，
   strength 1.0 物理 Fresnel（线4 env v2 重校，
   原 2.0 暗图 boost 已退）、cap 0.85）以 **specular 项
   叠加**进 linear HDR（out=main+F·refl，不是 mix 替换：
   mix 形实测地板 mean 31.8→17.9B，env 地板光泽被 map
   暗背景吃掉），present 只做一次（exposure+ACES+sRGB）；
   非地板像素主帧字节直通。composite 复跑逐字节一致
   （确定性/无噪门），CPU mirror 判读回。
5. **地板识别**：薄板 + stated roughness≤0.35 +
   （stated metallic≥0.5 或 roughness≤0.10 gloss 形），
   恰一个候选、共享材质/相机在平面上双门，零/多候选
   大声失败。welcome 现行 dielectric 地板
   （metal0/rough0.07/gloss0.93）与旧 metallic 校准形
   都认。mask 生产者改为 emissive magenta + 关灯
   （diffuse magenta 形在 env IBL 落地后被洗色：magenta
   peak 116、0 像素过门；emissive 形 peak 420）。

## SwiftShader 量化（854×480，welcome 派生包）

派生包口径：全量 welcome 工程仍被 gpu-scene-export
拒绝（rig/clip、clearcoat、texture 无 UV 面），量化包为
build/ 内派生工程导出：几何/相机/灯位/地板材质
（metal0/rough0.07）/emissive/sizeY 原样，剥 rig/clip
（静态 bind pose）、clearcoat、gradient texture
（body base 取渐变中调 0.96,0.48,0.24）。派生包不进仓；
全量包待导出面补齐后同命令复跑。env 强度包内未带
声明值（envIntensity null，exporter 接线在途），两口径
都报：

| 口径 | 地板像素 | changed | mean delta | delta≥2 | 地板 mean rgb vs 主帧 | 橙色地板像素 vs 主帧 |
|---|---|---|---|---|---|---|
| 默认（env 1） | 267401/409920（65.23%） | 202232/267401 | 4.25B | 50869 | (36.1,39.5,43.1) vs (31.8,35.5,38.6) | 23 vs 0 |
| env 0.25（welcome 声明值） | 267401/409920 | 212761/267401 | 4.26B | 69691 | (12.9,14.9,16.4) vs (8.9,10.8,11.7) | **528 vs 0** |

上表为 env IBL 落地前口径。HDR RT 优化同包同机
before/after（env IBL 落地后基线，2026-12-31）：

| 口径 | map HDR 统计 | changed | mean delta | delta≥2 | 地板 luma vs 主帧 | 橙色地板像素 vs 主帧 |
|---|---|---|---|---|---|---|
| env 0.25 before（presented RGBA8 unpresent） | —（8-bit 量化） | 206353 | 1.11B | 66744 | 10.43 vs 9.51 | 175 vs 0 |
| env 0.25 after（真 RGBA16F RT+oblique） | max 53.844、mean luma 0.03033、>1 共 449/102480px | 162424 | **1.27B** | 37171 | **10.84** vs 9.51 | **269 vs 0（+54%）** |
| env 1 before | — | 197904 | 1.48B | 59493 | 32.37 vs 31.50 | 0 vs 0 |
| env 1 after | max 54.000、mean luma 0.04077、>1 共 861px | 136859 | **1.64B** | 40801 | **33.17** vs 31.50 | **5 vs 0** |

changed/delta≥2 下降是真 HDR 背景不再被 presented
fog/量化抬亮（全地板微动减少），结构像素（橙色、
mean delta、地板 luma）上升；非地板移动 0、CPU
mirror err 0.017B/bad 319（env0.25，blit mip vs CPU
box 形差）、composite 复跑逐字节一致、--planar-floor
别名逐字节同帧。

橙色像素口径：R≥24 且 2R≥3G 且 G≥B（cube 渐变
#ffab45→#f06530 色系 present 后形）。非地板移动 0、
CPU mirror mean err 0.001–0.002B / bad 0、composite
复跑逐字节一致。目检：软盒倒影 streak + cube 倒影
剪影在地板上可读（env 0.25 帧
`build/gpu-welcome-planar-fast.ppm` +
同名 `.png` 带 FAST 非验收标注，供拼图；生成物不进仓）。

负向：无 ICD BLOCKED exit 3；`--fog --planar-floor`
互斥 exit 2；HDR 门（map >1 像素 <10 或 max≤1 大声
失败，防静默回退 presented 量化）；selftest 643
checks ok（本轮 +2：welcome 镜像 view oblique
上/面/下符号、RGBA16F HDR 链解码+统计+尺寸拒）。

## mirror 门修（线4，env v2 后）

亮场景下 CPU mirror 与 GPU composite 漂移曾把门
（mean err ≤0.25B、bad>3B ≤1%）顶到边缘：welcome
校准帧 bad 4728/409920 exit 1（线1 登记），env v2
帧 bad 4092 贴门 4099，bg/env 降档反升 4278–4426。
根因不是 shader 漂移，是 mirror 的 mip 链与 GPU
不一致：GPU 是 vkCmdBlitImage linear（dst 中心映射
全 extent 双线性采样 + RGBA16F 存储），CPU 是 2×2
box（奇数尺寸 427→213 丢末列、f32 精度）；main
base 亦未做 main_hdr binding 的 f16 量化。修：
`blit_mip_level` 复刻 blit 采样+f16 存储、
cpu_composite main_lin f16 roundtrip。实测 welcome
env v2 帧 mirror err 0.105B/bad 4092 → **0.000B/
bad 0**（逐字节级对齐），selftest 660（+1 奇数
尺寸 blit 中心采样 pin）。门阈值未动。

## 残余（如实登记，不假修）

- **cube 本体仍暗红非橙**：主帧 cube 正面远暗于 bob
  traced（env/area/exposure 校准归他线）；倒影随之偏暗，
  env 1 口径橙色像素仅 23。cube 亮度修好后倒影自动跟上，
  本线不偷改曝光/灯光校准。
- ~~reflection map 源 presented RGBA8 量化~~ 已修：
  真 RGBA16F RT 直绑 + oblique clip（上）。仍
  presented 量化的是 composite 的 main-HDR 地板
  diffuse 基底（主帧回读 unpresent），specular 项
  已真 HDR；主帧 MRT HDR 直绑待后续。
- car 双 slab 组归线5 planar_main（fragment 形），
  本线路由只认恰一个候选，多候选包走普通 package
  frame 不冒充。
- mask 仍是 mutation 渲染非 MRT material-id；
  主/mask 经回读+上传进 composite（map 已 RT 直绑）；
  `--fog` 与 planar 未合链（互斥大声失败）。
- 真 GPU 帧时未验（SwiftShader CPU 证据不报 fps）。
