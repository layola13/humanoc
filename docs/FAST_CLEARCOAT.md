# fast clearcoat 真通道（线3，2026-12-31）

clearcoat 接包 exporter 全链落地：此前包无 clearcoat
通道，exporter 对 project `clearcoat=` 大声拒绝
（`material channel has no Extract face: clearcoat:
car_paint`），fast 帧只有派生权重近似
`cc_w=max(0.6-roughness,0)` spec_on 门控（线4 车漆
瓣 + 线3 env 瓣）。**bob traced 仍是唯一验收真相**；
fast 帧不进 preview/画廊/相似度台账/verify。

## 1. 数据面

- Extract：`ExtractedMaterial.clearcoat /
  clearcoat_roughness: Option<f64>`，validate 单位区间
  + coat roughness 无 factor 大声拒绝。bob 降级
  factor-only（`mat(clearcoat=)` 无 roughness 面），
  stated coat roughness 在 Extract→bob 路径大声拒绝
  不静默丢（preset=gltf 在 bob 渲染 GLB 自有涂层，
  不走此降级）。
- 包格式：material additive 组
  `clearcoat/clearcoatRoughness`（humanoc-gpu-scene/2
  内，env IBL 组纪律）：writer 恒写两键
  （null=未声明），checker+consumer 接受旧包两键
  全缺、拒绝 partial 组与 orphan roughness。
- exporter：project `clearcoat=` 直通（coat roughness
  未声明，project 无此键）；`preset=gltf` 从 GLB
  `KHR_materials_clearcoat` 解析 factor/roughness
  （`glb_bounds::glb_clearcoat`，KHR 默认值解析：
  扩展内缺 factor/roughness = 0 stated；coat 贴图
  与多材质 node 大声 note，factors 照带；gltf +
  project clearcoat override 拒绝，镜像 pipe_writer）。
  CarConcept 实查：Paint 1 Carmine factor=1（7 件）、
  Paint 2 Carmine factor=0.25（9 件），coat roughness
  均未声明 → KHR 默认 0。
- uniform：尾部追加 clearcoat 数组 64×vec4 @10384
  （texMaterials tail 之后；factor|stated,
  roughness|stated），既有偏移/material stride/
  planar runtime patch 锚点不变。

## 2. shader 面

`tools/clearcoat_patch.ml` 双 fragment 同 patch
（锚点 pattern 搜索 + old-shape assert，不符大声
失败不写文件），4043→4192 / 3776→3925 words
（+149，bound +27）：uniform struct member 11 =
clearcoat 数组，spec_on select 后 resolve 一次：

```
cc_w     = stated ? factor
         : max(0.6-roughness,0) * spec_on
cc_w_env = stated ? factor
         : max(0.6-roughness,0)/0.6 * spec_on
cc_exp   = stated ? pow(2,(1-coat_rough_eff)*8)
         : shininess*4+24
coat_rough_eff = roughness stated ? it : 0.1
```

stated factor 是真值、不受 spec_on 门控（电介质
玻璃上的涂层也算；stated 0 真关涂层、杀派生瓣）；
未声明保持派生近似。env 派生权重 /0.6 是线5
归一化（env 瓣无 peak norm，factor 1 涂层曾被
低读 1.67×）；stated factor 进 env 瓣 verbatim、
永不除 0.6，直接瓣派生权重不归一化（peak norm
24 吸收 0.6 上限）。coat roughness 未声明而
factor stated（project 形态）取登记呈现默认 0.1
（peak-norm 校准涂层粗糙度），包内仍 null。env
studio 仍按 material roughness 采样（无独立
coat lobe，登记）。`package_verify` CPU 镜像同
resolve（cc_w/cc_w_env 分开），`env_ibl_term` 改收
resolved cc_w_env。

## 3. car 漆面验证（SwiftShader 854×480）

真导出：playcanvas_car derived 项目（area 灯等面积
方化 sqrt(0.14×19)=1.631、sqrt(6×3)=4.243；area
sizeY 面未落 main、未在本线冒充）→ exporter 出包，
16 件漆面带真 clearcoat（7×factor 1、9×0.25、
102 null），consumer gate 写+读回双过。A/B derived
包（漆色/metallic/roughness 按 GLB Paint 真值折入
——exporter GLB 材质整体解析未落，本线只折漆面
三键并登记；118 材质同字段合并到 3 过 consumer
cap 64）：

| 版 | mean luma | 红漆像素 | vs off changed |
|---|---|---|---|
| 真 clearcoat（1/0.25, rough 0） | 86.03 | 16113 | 41122（ge2 30770） |
| 派生近似（null） | 85.76 | 15046 | 39913（ge2 25424） |
| stated 0（关） | 85.36 | 13938 | — |

真值 > 派生 > 关，单调；真涂层比派生多 1067 红漆
像素。cc vs derived changed 40655（ge2 21556，
mean |d| 0.326B）；派生版因线5 env 归一化比旧
基线更强、与真值差距收窄，如实登记。cc 版复跑
byte-identical。本 A/B 为 plain package 帧，不冒充
planar 帧。

clearcoat 例（Bevy）导出已越过 clearcoat 与
normal_tex（纹理通道已落），现卡 area 灯非方形
（sizeY 面未落）；playcanvas_car 真导出同卡
area 非方形。

## 4. 自测

- hb_cli selftest ok：project/GLB clearcoat 导出、
  gltf override/partial/orphan 负向。
- hb_gpu selftest 708 ok（基线 701 +7 clearcoat_selftest：
  旧包未声明 pack、stated parse/pack、shade 镜像
  stated 增亮、stated 0 杀派生、partial/orphan 拒绝）。

## 5. 残余登记

- coat 贴图（clearcoatTexture / roughness / normal）
  无包面，exporter loud note、factors 照带。
- env 瓣 studio 按 material roughness 采样，无
  coat-roughness 独立 env lobe。
- project 无 coat-roughness 键（host Extract 只发
  clearcoat 标量）；GLB 路径已带真 roughness。
- GLB 材质整体解析（baseColor/metallic/roughness/
  emissive）与 area sizeY 未落 main；car 真包
  （非 derived）待落地后复量漆面。texture/emissive
  通道已落，与 clearcoat 组三组共存（任意组合
  checker/consumer 均接受、partial/orphan 拒绝）。
