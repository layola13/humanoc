# 线7 整身白模深化 B：骨骼蒙皮权重导出 / 动画 clip 单皮验证

口径：AGENTS.md 人模口径——整身一张皮（mpfb-base/1，19,158 顶点）、
禁止切/CSG、五官在皮上、独立元件仅眼球/牙/头发。本节不动皮拓扑，
不新增独立部件；权重是皮上的作用域标记。

## 交付

1. **显式权重导出** `hb_cli skin-weights --data DIR --out BODY.skin.json`
   （`crates/hb_cli/src/skin_weights.rt`，提交 2ce52ac）：
   读 mpfb2 CC0 `rigs/standard/weights.default.json`（163 骨，含
   面部/手指/脚趾细节骨），按显式折叠表折到 36 核心骨
   （human_rig/human_anim 声明骨 + bob `_l→_r` 镜像）：
   finger/metacarpal→wrist、toe→foot、breast→spine02、
   eye/jaw/levator/oculi/orbicularis/oris/risorius/special/
   temporalis/tongue→head；未知骨大声失败不静默丢弃。
   每顶点 top-4 + 归一化（整数缩放，和恰为 1.000000），
   输出 `humanoc-skin-weights/1` JSON sidecar。
   实测（本地 CC0 数据）：163 源骨（127 折叠）→36 核心骨，
   58,388 条目，19,158/19,158 顶点全覆盖（0 uncovered），
   单顶点最大影响骨 8，折叠质量占比 0.4006，
   top-4 截断质量占比 0.005003，源权重和最大偏差 0.000200。
   selftest 合成探针：折叠/top-4/未覆盖导出 `[]` 正向 +
   非 CC0/未知骨/顶点越界/权重越界负向全大声失败，
   `hb_cli selftest` 全绿。
2. **单皮动画示例** `examples/human_anim/`：morph 烘焙单皮
   （muscle=0.65、weight=0.35、height 中性保关节对齐，
   `HUMANOC_HUMAN_ANIM` 可覆盖）整身 `bind(p)` 到 rig.default
   核心骨架；clip `wave`（2s，选中，左臂举起挥动）+
   `walk`（1s，声明，腿/臂反相摆动）；gen.ml 同时跑
   skin-weights 导出 `body.skin.json`（生成物不进仓）。
   CI render workflow 的 MPFB_DATA 清单已加 human_anim。

## bob 验证（本地等价 + 单帧/视频冒烟；Action verify 另计）

- 探针（中性 morph 单皮 + 同骨架 wave/walk）：bob build
  verify ok（2 parts，body watertight 26,756 faces），
  日志 `clip wave: 2 s` / `clip walk: 1 s, repeats`；
  导出 GLB 含 1 skin、72 joints、JOINTS_0/WEIGHTS_0、
  inverseBindMatrices、wave+walk 两条 animations。
  （72 = bob 对声明骨+镜像骨的关节展开数，非核心骨 36。）
- human_anim 例本体：main.rt 编译（--unproved）+ Extract
  等价 ok（48 语义行）；gen.ml 三命令全跑（solve-human
  morph 烘焙 verts=13,380/tris=26,756、skin-weights 上节
  数字、ground cuboid）；本地 bob 854x480/150 帧/30fps
  wave 视频 verify ok（2 parts, 2 lights, body watertight,
  bbox z 上限 1.78 举臂），preview 静帧
  `preview/png/human_anim.png` 同口径单帧 verify ok。
  walk 以 walk-only 探针工程单帧验姿势（跨步+反相摆臂，
  verify ok，bbox y[-0.506,0.530]）；注：.humanoc 的
  `clip=` 选择不改变 pipe_writer 发射，bob 渲染取首个
  clipdecl（wave），walk 在导出 GLB 中为命名 animation。
  本地冒烟不冒充 Action verify；CI 已加 MPFB_DATA 清单，
  Action 150 帧 verify 待 run。

## Blocked（显式权重进 bob）证据

- bob 1.4 `spec rig` 原文：`part | bind(pose): bends the part,
  modelled around the skeleton at rest, with automatic weights:
  best for one closed mesh`；`bind(pose,"head") or a list: with
  those bones only`。即 bind 只有自动权重与骨子集限制两种面，
  无逐顶点权重导入参数；`load()` 也不导入 glTF skin/动画
  （hb_anim `ANIMATION_BLOCKED` 已登记 explicit_skin_weights /
  gltf_animation_import）。
- 因此显式 MPFB 权重**不能驱动 bob 蒙皮**，不假装已接：
  bob 渲染/导出用自动权重（上节 GLB 证据），显式权重以
  sidecar 形式导出供下游 glTF 蒙皮。bob 若新增权重导入面，
  sidecar 即输入格式（骨序与 human_anim 骨架一致）。

## 残余

- sidecar 索引是全拓扑 mpfb-base/1（19,158，含 helper 区间）；
  solve-human 烘焙的 body GLB 是 body 组子集（13,380 顶点、
  重排索引）。下游把 sidecar 贴到该 GLB 前需要 body 组
  子集→全拓扑的顶点映射表，尚未导出；sidecar 本身对
  全拓扑完整（19,158/19,158 覆盖）。

- walk 为原地摆动（无 root 位移/足部 IK，bob cycle 的
  path/reach 面未接 .humanoc 语法）；wave/walk 均为手写
  swing 关键帧，非动作捕捉数据。
- morph 改变 height 时关节不对齐（骨架为 rig.default
  静态坐标）；height 覆盖需同步缩放骨架，未做。
- 眼球/牙/头发三槽位不在本节（human_full 线）；本例为
  裸单皮 + 骨骼。
