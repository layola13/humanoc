# PlayCanvas 未抄模块认领登记（线4）

2026-12-31，基线 `docs/PC_LEDGER.md` 未抄 22 模块。
分工：按台账表序对半分，前 11 个归线4，后 11 个归线5
（线5见 `docs/PC_CLAIM_LINE5.md`），不重叠。线4认领
（台账序第 1–11）：

| # | 模块 | 上游文件/行 | 落点计划 |
|---:|---|---:|---|
| 1 | (root) index.js | 1 / 440 | crates/hb_pc_extras/src/root_index.rt |
| 2 | extras/(root) index.js | 1 / 123 | crates/hb_pc_extras/src/extras_index.rt |
| 3 | extras/debug | 1 / 318 | crates/hb_pc_extras/src/debug_clusters.rt |
| 4 | extras/exporters | 3 / 2128 | crates/hb_pc_extras/src/exporters.rt |
| 5 | extras/grid | 2 / 1097 | crates/hb_pc_extras/src/grid.rt |
| 6 | extras/probe-volume | 5 / 3665 | crates/hb_pc_extras/src/probe_volume.rt |
| 7 | extras/renderers | 6 / 3629 | crates/hb_pc_extras/src/renderers.rt |
| 8 | extras/voxel | 1 / 615 | crates/hb_pc_extras/src/voxel.rt |
| 9 | framework/bundle | 2 / 495 | crates/hb_pc_extras/src/fw_bundle.rt |
| 10 | framework/features | 3 / 80 | crates/hb_pc_extras/src/fw_features.rt |
| 11 | framework/graphics | 4 / 1412 | crates/hb_pc_extras/src/fw_graphics.rt |

口径（不注水）：逐模块语义抄入子面 = 常量/枚举/默认值/
纯逻辑计划与校验按上游语义在 Rattle 重实现 + selftest
探针（含负向探针）；GPU/DOM/Worker/wasm 执行面 loud
blocked 登记，语义抄入不冒充已执行/已渲染，形态落地
不计已抄；bob traced 是唯一验收真相。残余逐模块在各
文件头与本文档更新登记，不按模块行数算完成率。

铁律：无 Python/JS、Rattle `--unproved`、std 预编译
`.rti`（tools/rattle_std.ml）、单文件 ≤1000 行、只提交
自己路径（本文件 + docs/PC_LEDGER.md 认领节 +
crates/hb_pc_extras/ + build/hb_cli 接线行）。
只有用户能叫停，禁止停止。

## 落地登记（2026-12-31，线4）

`crates/hb_pc_extras/` 已落地并接线 tools/build.ml +
hb_cli selftest；独立 probe
`ocaml -I tools crates/hb_pc_extras/probe.ml` selftest
132 绿（--unproved、std 预编译 .rti）；hb_cli 全量
构建复跑通，selftest 内 hb_pc_extras: 132（构建一度
被他线 WIP 挡，已解）。
11 模块均为语义抄入（子面），非整模块抄完；逐模块
残余见各文件头，要点：

- root/extras index：具名导出 330/102 + star 路径 24/2
  登记表；star 展开名未展开，登记 ≠ 实现。
- extras/debug：网格线/占用格立方体计划全 CPU；draw
  BLOCKED。
- extras/exporters：映射表/calcTextureSize/GLB 容器
  字节/USDZ 文件 id 与材质表；场景遍历、canvas 纹理、
  USD 模板、zip 未抄，build(实体) BLOCKED。
- extras/grid：参数默认/钳制/uniform 与双实例计划；
  shader body 未转写，draw BLOCKED。
- extras/probe-volume：状态/探针位/serialize+deserialize
  往返/half 转换；baker 捕获与 chunk body、GPU 上传
  BLOCKED/未转写。
- extras/renderers：WideLine 数据+校验、renderer 布局
  计划、TextureRenderer 通道/资格、Outline 计划、Wire
  角点/边/basis/circle；GPU 提交与 shader body BLOCKED。
- extras/voxel：octree CPU 全面（findBlock/readBlock/
  isSolid/raycast DDA/decodeBlocks）；体积纹理上传
  BLOCKED。
- framework/bundle：Bundle + Registry 索引/请求队列
  逻辑；活 AssetRegistry 接线与 handler 抓取未抄。
- framework/features：两 feature 名与 install 计划；
  i18n install BLOCKED（台账 blocked 面）。
- framework/graphics：Picker 矩形/解码/NDC/计划、
  primitive-cache 面积表与缓存、depth 有效性；
  RenderPassPicker/SceneDepthReader GPU 面 BLOCKED。

形态落地不计已抄；执行 blocked 不因语义抄入出清；
bob traced 唯一验收。台账状态升级待复算线按落点+
自测统一入账，本登记不改台账计数。

## 线8深化登记（2026-12-31）

未抄 22 子面已全落地（线4/线5），线8认领前半残余深化
三模块（避 feature/hb_cli/shader/台账面），probe selftest
132→162 绿（--unproved、std 预编译 .rti）：

- extras/exporters：新增 `exporters_write.rt`（827 行，
  exporters.rt 超 1000 行按语义拆分）——collectResources
  buffer 序（vb unshift/ib push 去重）、writeBufferView
  对齐怪癖、writeCameras、getExportedTexture 通道拷贝
  决策+CPU 像素拷贝、attachTexture transform（offset.y
  -1+scale.y）、writeStandardMaterial/writeMaterials
  标量与扩展省略规则全表、writeNodes 省略规则、
  stripUnusedAttributes 保留决策、POSITION min/max、
  skin 关节名解析（缺失 -1 钉住）、纹理 mime 选择；
  USDZ getFileIds 修正（旧 category/name/ref.ext 形态
  与上游不符，已删旧函数）、buildArray2/3/buildMat4、
  skinVertices CPU 权重混合（重归一/零权重塌陷钉住）。
  残余：活实体遍历、canvas/blob/FileReader、USD 模板、
  zip 仍 BLOCKED/未抄。
- extras/grid：contrast/depthDither/depthTest material
  define 计划（单/双 material 面）、setter 触达面表、
  destroy/构造播种序。shader body 未转写、draw BLOCKED。
- framework/graphics：Picker 生命周期/释放/prepare 序、
  async 读错误吞没规则、SceneDepthReader grow-only
  target、buffer 池（精确尺寸 LIFO）、settle Infinity
  填充、far-limit 分数、destroy 序。GPU pass/readback
  仍 BLOCKED。

守卫：gpu_truth_guard 自测 5/5、真仓 ok（preview_png=297、
violations=0）；fast/GPU 帧不进 preview，bob traced
唯一验收。台账状态升级待复算线，本登记不改台账计数。
