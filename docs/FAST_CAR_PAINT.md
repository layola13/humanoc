# fast 车漆 / 展厅光（线4，2026-12-31）

用户追加「墙明暗度还有差距」一并处理。只改材质/fast 小面：
`crates/hb_gpu/src/package_shader.rt` +
`package_fog_shader.rt`（同 patch）+ CPU 镜像
`package_verify::shade_package_pixel` + 两处 word-count pin。
**bob traced 仍是唯一验收真相**；fast 帧不进 preview/画廊/
相似度台账/verify。

## 1. 病灶

- **墙暗且灰**：fast 包 draw 的 area 灯按 point 算
  （`power*POINT_ATTEN/(d2+size^2)` × facing），注释自登记
  「bob/Bevy rect 约 4× point，area underlit」。展厅墙/板
  靠暖色条灯（1, 0.9, 0.78）照明，point 近似把墙压暗，
  灰色 background 环境项占比上升 → 墙又暗又灰。bob 预览
  `preview/png/playcanvas_car.png` 分区量测（854×480）：
  左墙 lum 84.9、右墙 58.5、左板 99.5、右板 83.6，
  R−B ≈ +29（暖）。
- **条灯反射成点**：area 高光用 point 的 Blinn 指数，
  条形面板在车漆上应拉成长条，fast 是圆点。
- **无 clearcoat**：包无 clearcoat 通道（Extract 无此面，
  `gpu-scene-export` 对 clearcoat 通道大声拒绝，实测
  clearcoat 例 `material channel has no Extract face:
  clearcoat: car_paint`；playcanvas_car 包导出另被
  `glb emissiveTexture not consumed` 拒绝，暖板 emissive
  贴图是 line3 纹理面，未在本线冒充）。CarConcept 车漆
  真值 `KHR_materials_clearcoat clearcoatFactor=1`，
  展厅 Panel emissive (1, 0.78, 0.5)×7.5、Wall emissive
  (0.055, 0.042, 0.028)（GLB 材质实查）。

## 2. 修法（注册近似，公式单一数据源在 package_shader 头）

1. **Rect 因子（墙亮度校准）**：area 灯
   `atten *= 3.9*(1+r2)/(1+0.28*r2)`，`r2=size^2/max(d2,eps)`。
   拟合 `docs/LIGHT_CALIBRATION.md` bob 实测：area 中心
   对 point 公式 3.87×（size0.1@d2）/ 3.6×（size1）/
   1.73×（size4），有限尺寸衰减同向。暖条灯占比上升，
   墙同时变亮变暖；板面 emissive 仍走 emissive 项。
2. **条灯反射拉伸**：area 灯高光指数
   `shininess/(1+6*r2)`。面板轴向不在 uniform 里，
   各向同性展宽是登记近似，不是 LTC 面板积分。
3. **Clearcoat 近似**：真通道 blocked（上），权重由
   已声明 roughness 派生、spec_on 门控：
   `cc_w=max(0.6-roughness,0)`，紧致白色 Schlick
   Fresnel（F0 0.04）瓣，指数 `(shininess*4+24)/broad`，
   峰值归一 24（≈GGX D 峰，coat roughness ~0.115；
   Blinn pow 峰为 1）。独立 phi 累加，不被 f0 金属
   色染。未声明 PBR 的材质不发明涂层。

SPIR-V：OCaml patcher 对两 fragment 同 patch（共享 loop
id）：全局段加 5 常量（3.9/0.28/6.0/0.6/24.0）、spec phi
旁加 clearcoat phi、irr 累加前 rect 因子、spec 累加前
条灯+clearcoat 块、emissive 前 `col += clearcoat`。
1918→2184 words（package）、1647→1913（fog MRT）。

## 3. SwiftShader 量化（854×480，A/B 同包）

基线 probe = 改前树构建，改后 probe = 本线构建；
`VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json`。

| 包 | 指标 | 改前 | 改后 | bob 对照 |
|---|---|---|---|---|
| rect_light 真包 | 全图 lum | 7.7 | 28.2 | 88.7（preview） |
| rect_light 真包 | lights-off delta | 9.29B | 43.83B | — |
| 合成展厅包* | 全图 lum | 7.2 | 27.7 | — |
| 合成展厅包* | 地面/墙面 lum，R−B | 11.9，+12.9 | 49.3，+39.9 | bob 墙 lum 58–100，R−B≈+29 |
| 合成展厅包* | 车漆球区 lum | 18.3 | 65.3 | — |
| volumetric_fog 包 --fog | presented mean / sigma err | 82.39（HEAD 记录） | 79.86 / 0.22B | bob 73.35（HEAD 记录） |

\* 合成展厅包 = rect_light 包改材质/灯：暖条灯
(1,0.9,0.78) area、奶油墙面 (0.92,0.85,0.72) rough0.6、
红车漆 (0.67,0.02,0.02) metallic0.9 rough0.3；真
playcanvas_car 包导出仍被 emissiveTexture 拒绝（上），
不拿合成包冒充真车帧。rect 全图仍低于 bob：剩余差距
主要是曝光 trim 与无 shadow/env IBL，不在本线小面内
冒充校准完。

selftest 556 checks ok（改前同数，pin 更新为新 word 数）。

## 4. 残余登记

- 真 clearcoat 通道（clearcoatFactor/roughness/normal）
  待 Extract 面；派生权重对 rough>0.6 的涂层（如
  clearcoat 例 rough0.5 金属漆只得 cc_w=0.1）偏弱。
- 面板轴向/LTC、box-projected env 反射、planar 地面
  反射未落；条灯拉伸为各向同性展宽。
- 暖板 emissiveTexture 消费在 line3 纹理面；本线只
  校准 area 照明面，板面自发光亮度待该面落地后复量。
- 墙亮度与 bob 仍有差（rect lum 28.2 vs 88.7）：
  曝光 trim（line2 fog 校准）与 env IBL 缺失是大头，
  登记不假修。
