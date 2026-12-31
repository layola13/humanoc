# area light sizeY 全链（线1，2026-12-31）

bob traced 唯一验收真相；fast 帧不进 preview/台账/verify。

## 链

- Extract `ExtractedLight.size_y: Option<f64>`：area 第二边长，
  None = 方形声明（边长 = size）/ 非 area。validate 门：stated
  仅 area、双边 (0,100]（bob 面板 guard），0/超限/NaN/非 area
  stated 大声拒绝。
- 快照 `build_snapshot::light_spec`：`size=(size, size_y|size)`
  双边原样进 bob `light("area", size=(w,h))`，不再平方化。
- gpu-scene/2 包 writer 恒发 `"sizeY"`（null = 未声明）；
  checker（hb_render）与 consumer（hb_gpu scene_package）同门：
  sizeY 为 additive 可选键——旧包缺键读未声明（解 car/welcome
  包 sizeY 版本差），stated 须 area 且双边 (0,100]，未知键仍拒。
- exporter（hb_cli gpu_scene_export）：project `light=area:…:w,h`
  双边原样，非方不再拒绝。
- consumer uniform light size vec4 按 kind：area
  `(size, sizeY|size, aspect, 1)` 双边原样，spot
  `(radius, angleDeg, blend, cone_stated)` 不变，point/sun
  `(size,0,0,0)`。
- shader（package + package_fog 双 fragment，
  `tools/area_sizey_patch.ml` 锚点 patch，+11 words 各，
  5088→5099 / 4821→4832）：`factor = area ? size.y : size.x`，
  atten 分母 `d2+size.x*factor`、rect `r2=size.x*factor/d2`。
  area 即面板乘积 size*sizeY，数值等于旧等效方边
  sqrt(size*sizeY) 的平方，校准帧不移；point/spot/sun 仍
  size.x^2。CPU 镜像 package_verify 同步。aspect（size.z）
  已载未消费：包内无面板轴向，条灯展宽仍各向同性（登记）。

## 实测（SwiftShader 854×480，VK_ICD_FILENAMES 指向
Chromium SwiftShader ICD）

- hb_cli selftest ok（hb_render 140）；hb_gpu selftest 721 ok。
- car 真包重导出（playcanvas_car 工程）：area
  0.14×19 ×4 + 6×3 + spot×2，exporter 不再拒非方、
  consumer gate 写+回读过（246 entities）；帧消费被
  材质 uniform cap 64 拒绝（exporter 材质合并未落
  本基线，他线残余，非 sizeY）。旧基线 WIP 树同包帧
  exit 0 mean 31.29 复跑逐字节一致。
- welcome：真工程导出仍被 rig/clip 包面拒绝（他线残余，
  非 sizeY）；derived 包恢复真灯 0.5×2 ×2 + 3×2 后导出过门，
  与平方化 derived 包（1×1、2.4495²）A/B：planar 主帧日志
  逐项相同（floor mean rgb (30.0,33.3,36.8)、changed
  197904、mean delta 1.48B），fog 路径 presented mean 同
  28.19。derived 包 planar orange 门仍失败（暗包口径，
  非 sizeY 回退）。
- rect_light 真包（2×1、1.5×4、6×4）帧 exit 0
  mean 30.68（新基线 unstated-env-off 口径）；旧基线
  剥 sizeY 键旧包 exit 0 mean 108.16 vs 真包 108.14。
- 负向：patcher 重跑 exit 1；无 ICD BLOCKED exit 3；
  sizeY=0 包 consumer exit 1 点名 light0；Extract/checker/
  consumer 自测含 sizeY 0/>100/NaN/非 area/size=0 探针。

## 残余

- aspect 未消费、面板轴向/LTC 未落（登记近似不变）。
- welcome 真工程 rig/clip 包面、derived 包亮度校准、
  car exporter 材质合并（cap 64）在他线。
- 真 GPU 帧时未验（SwiftShader CPU 证据）。
