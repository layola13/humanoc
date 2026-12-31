# welcome/car fast 全链干净树复现台账（线6，2026-12-31）

口径：`git archive origin/main` 干净树（无他线未提交
WIP、无手工旗标），链 = `ocaml tools/humanoc.ml example
<name> --gpu-scene-out build/gpu-scene/<name>/scene.json
--size 854x480`（main.rt 编译 → Extract 等价 → gen.ml →
hb_cli gpu-scene-export）→ `ocaml tools/gpu_build.ml` →
`VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json
./build/hb_gpu_probe --scene-package .../scene.json --size
854x480 --out .../fast.ppm`。**bob traced 唯一验收，fast
帧永不进 preview/画廊/台账/verify。** 本地工作树 HEAD
曾落后远端（b351f20 vs origin/main），干净树以
origin/main 为准，本地脏树数不作数。

## env 声明自动接包（已验）

welcome `environment=studio:0.25` / car
`environment=showroom:2.6:0,0,2.5:9,11,2.5` 经
EnvDecl → BuildSnapshot.environment → exporter 写进包
env 组（intensity + box，z-up→包 Y-up），probe 自带
消费，零 `--env-intensity/--env-box` 手工旗标；hb_cli
selftest（含 welcome 0.25 无 box / car 2.6+box 包文本
consumer gate）干净树全过。atlas 真采样面见
FAST_PIPELINE §8 / env atlas 节。

## 干净树实测（origin/main e1e1b26）

- welcome：Extract 等价 ok（56 semantic lines）→
  gpu-scene-export 大声拒绝 exit 1：
  `rig/clips have no gpu-scene package face; refusing to
  export the bind pose as the scene`（turn clip
  -18°→18°/5s，包 schema 无 clip/animation 面，Extract/
  writer/checker/consumer/probe pose 求值全链新面，非
  小修，登记待排）。其后还卡 area 非方形（0.5×2、3×2，
  sizeY 面）。clearcoat/texture/emissive 面已落，不再
  是阻塞。派生包（剥 rig）不冒充全量包。
- car：Extract 等价 ok（246 semantic lines）→ gen.ml
  真拉 CarConcept + car-showroom GLB（pinned fetch）→
  gpu-scene-export 大声拒绝 exit 1：
  `area light panel is not square; Extract size is one
  extent: light0`（strip 灯 0.14×19）。**sizeY 是线1
  在途面（版本差登记，不重复大改）**；贴图/emissive/
  clearcoat 面已落，car 干净出包只差 sizeY 一面。
- 链本身干净可跑对照（cornell，同命令全链零手工
  旗标）：包 18 entities consumer gate 写+读回双过，
  SwiftShader 854×480 fast 帧 exit 0，selftest 708，
  subject 90088/409920，mean rgb(18,14,11)，逆序逐
  字节一致，env-darken mutation 全 subject 像素动
  mean delta 13.45。welcome/car mean 待 rig 面 +
  sizeY 落齐后同链量化，不拿派生包数冒充。

## 复跑门

sizeY（线1）+ rig/clip 包面提交后，同两条命令（零
手工旗标）须 welcome/car 双双出包 + SwiftShader 帧 +
mean 量化；env 面已自带（0.25 / 2.6+box），若复跑
仍需 `--env-*` 旗标即回归。
