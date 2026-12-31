# playcanvas_welcome fast 场景包（线1，2026-12-31）

fast（无光追）管线重做：`main.rt` HumanApp ECS Startup
spawn → Extract（等价校验 vs committed
`playcanvas_welcome.humanoc` 55 行）→ `fast.ml` 静态降低
→ `hb_cli gpu-scene-export` 出 `humanoc-gpu-scene/2` 包
（18 draws / 7234 verts / 38508 idx / 3 lights）→
`hb_gpu_probe --scene-package` SwiftShader 854×480 出帧。
2D UI 不做（用户 2026-12-31）。**bob traced spp4 preview
仍是唯一验收真相；fast 帧不进 preview/画廊/台账/verify。**

跑（仓根）：

```
VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json \
  ocaml examples/playcanvas_welcome/fast.ml
```

产物在 `build/fast/playcanvas_welcome/`（fast.humanoc、
scene.json + GLB、fast.ppm、bob_traced.ppm），不进仓。
SwiftShader 是 CPU ICD 探针证据，不报真 GPU 帧率。

## 静态降低（producer 无 rig/clip/clearcoat/emissive/
texture 面，大声拒绝，故 fast 包明示近似）

- clip turn 烘焙 frame 0（yaw −18°，preview 帧）：
  boned part 去 bone + `transform=…;rot=0,0,-18`；
  logo_b/眼/颊/高光沿外法线微抬 4mm（共面/交线 depth
  tie，逆序读回曾差 5–6 字节，微抬后逐字节一致）。
  hop/squash/blink 仍 blocked（无通道）。
- body 渐变贴图 → 均值橙 albedo ×0.75，clearcoat 丢弃
  （roughness 保留）；顶点渐变回归是残余。
- emissive logo/高光/青光板 → albedo（包无 emissive
  面；同位 area 灯保留，板为受光漫反射非自发光）。
  emissive 面是残余（他线在做 texture/emissive 通道）。
- area 灯非方板 → 方边 sqrt(w·h)（Extract 单 extent；
  consumer area→point 近似登记在 FAST_PIPELINE）。
- 地板 metallic 0.9/roughness 0.06 保留，albedo ×0.28：
  fast 无 planar 反射 pass，镜面反射以高光 sheen 近似，
  地板带均值校准到 bob（下）。

## 墙/地板亮度校准（用户追加：墙明暗度差距）

校准前（降低后原值，light_gain=1）：fast mean rgb(0,0,0)
subject、整帧 mean 24.3（材质 stride 修复前）/ 墙
wallL 0.05、wallR 0.06、floor 5.67，bob 为 131.89 /
55.39 / 34.71。根因三条：(1) consumer 材质 uniform
stride 48B 与 shader 材质 struct 64B（含 emissive vec4）
错位，material i>0 读移位字节——地板/青光板（index
15–17）读到零区全黑，眼/颊/logo 串色；已修
`scene_consume` stride 64B。(2) fast area→point 衰减 +
present trim 使 bob area 功率欠光约两个数量级。
(3) 解析雾/清屏无 traced 雾辉光体积，墙面亮度须写进
background 色。

校准旋钮（fast.ml 默认值）：light_gain 42、
bg_color_gain 10、fog_gain 2.5、exposure 0.85 stops、
body_gain 0.75、floor_gain 0.28。量化（luminance 字节，
同尺：bob preview PNG vs fast PPM，区域带定义在
fast.ml stats）：

| 指标 | bob traced spp4 | fast 校准后 | Δ |
|---|---|---|---|
| mean | 70.40 | 66.75 | −3.65 |
| p50 | 52.8 | 44.4 | −8.4 |
| p90 | 157.6 | 150.9 | −6.6 |
| dark<16 | 0.088 | 0.000 | −0.088 |
| bright>200 | 0.047 | 0.059 | +0.012 |
| wallL（左上墙/青光） | 131.89 | 103.56 | −28.33 |
| wallR（右上墙） | 55.39 | 69.36 | +13.97 |
| floor 带 | 34.71 | 43.35 | +8.64 |
| orange 均值/占比 | 126.6/0.033 | 143.7/0.112 | +17.1 |
| teal 均值/占比 | 144.6/0.137 | 167.4/0.022 | +22.7 |

读回证明：逆序逐字节一致；lights-off mutation 动
279924/330520 subject 像素、env-darken 动
330521/330521、materials-invert 动 330519/330521；hb_gpu selftest 559。

## 残余（如实登记）

- wallL −27：左墙青色雾辉光 + 地板 planar 反射无
  fast 对应面（雾 raymarch/planar 未接场景包）；teal
  占比 0.022 vs bob 0.137 同因。wallR +13：背景色
  抬墙的副作用，左右墙梯度 fast 只有 104/69，
  bob 132/55。地板带 +8.6：area rect 因子
  落地后地板高光 sheen 偏亮，压 albedo 换均值。
- dark<16 归零：无阴影遮挡（cube 下无接触影、显
  悬浮）+ 背景抬升洗掉暗部；shadow atlas 未接包面。
- 地平线硬边（地板远边/雾收敛线可见）；cube/青光板
  无地板镜像反射；右青光板不在画内/暗（emissive 面
  缺失）；body 无渐变、无 clearcoat 高光层。
- bounds_delta：body 0.0606、logo_t 0.0917、眼/颊
  0.008–0.013（producer 旋转 AABB 角点近似 vs
  consumer 真顶点 bbox，只报告不门控）。
- 真 GPU 帧时未验（SwiftShader CPU 证据）。
