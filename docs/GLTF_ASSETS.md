# glTF 外部真资产：获取 / 许可登记 / 保真审计

2026-12-30 审计结论：8 个已渲染 gltf 例**全部是程序化等价**
（gen.ml 自著几何 + 平色），上游真资产一个都没加载。main.rt
的 BLOCKED 行如实标注了这一点，没有冒充；但相似度因此封顶
（逐例分见 docs/SIMILARITY.md「gltf 类」节，0/8 ≥90）。
本文件登记真资产路径与许可，机器校验的单一数据源是
`crates/hb_gltf/src/external_asset.rt`（行形态校验：真资产
缺许可/credit 大声失败，程序化等价缺 blocked 理由大声失败；
翻真资产必须同提交翻登记行）。

## 逐例登记（形态 / 上游资产 / 许可）

| 例 | 形态 | 上游资产（bevy assets/） | 许可 | credit |
|---|---|---|---|---|
| gltf_load_gltf | 程序化等价 | models/FlightHelmet/FlightHelmet.gltf | CC0-1.0 | Microsoft / Gary Hsu 转换，Khronos glTF Sample Assets |
| gltf_edit_material_on_gltf | 程序化等价 | 同上 ×3 | CC0-1.0 | 同上 |
| gltf_gltf_extension_blend_graph | 程序化等价 | models/animated/Fox.glb | CC0-1.0 AND CC-BY-4.0 | 模型 PixelMannen (CC0)；绑定/动画 tomkranis (CC-BY 4.0)；转换 AsoboStudio、scurest (CC-BY 4.0) |
| gltf_gltf_skinned_mesh | 程序化等价 | models/SimpleSkin/SimpleSkin.gltf | MIT OR Apache-2.0（bevy 仓资产，逐文件 copyright 未核实） | bevyengine/bevy assets |
| gltf_custom_gltf_vertex_attribute | 程序化等价 | models/barycentric/barycentric.gltf | MIT OR Apache-2.0 | mk_bary_gltf（bevy CREDITS.md） |
| gltf_load_gltf_extras | 程序化等价 | models/extras/gltf_extras.glb | MIT OR Apache-2.0（同上未核实） | bevyengine/bevy assets |
| gltf_query_gltf_primitives | 程序化等价 | models/GltfPrimitives/gltf_primitives.glb | MIT OR Apache-2.0（同上未核实） | bevyengine/bevy assets |
| gltf_update_gltf_scene | 程序化等价 | models/cubes/Cubes.glb | MIT OR Apache-2.0（同上未核实） | bevyengine/bevy assets |
| gltf_gltf_extension_mesh_2d | 排除 | — | — | 2D 排除（AGENTS.md） |

许可核实来源（2026-12-30）：FlightHelmet CC0（Khronos
glTF Sample Assets，Microsoft/Gary Hsu）；Fox 三段许可
（bevy CREDITS.md + Khronos 模型页）；barycentric
MIT/Apache（bevy CREDITS.md）。SimpleSkin / Cubes /
gltf_extras / gltf_primitives 在 bevy CREDITS.md 无独立
行，按 bevy 仓 MIT/Apache 登记并标「逐文件 copyright
未核实」——真加载前须读文件内 asset.copyright 复核，
不得把未核实报成已核实。CC-BY 部分（Fox）要求 credit
随交付保留，本表 + external_asset.rt 即 credit 落点。

## 获取路径（真资产不进仓）

- gen.ml 在构建时按 **pin 住的 bevy commit** 下载上游文件
  （.gltf/.glb + .bin + 纹理 sidecar），逐文件校验
  size + MD5 后才交给 bob；校验不过大声失败，不渲染
  别的模型。缓存命中（size+md5 对）则离线复用。
- 下载物一律不进仓（.gitignore 覆盖 examples/*/*.gltf、
  *.bin 及纹理图），与「生成物不进仓」同口径；仓内只留
  gen.ml 的 pin + 校验表 + 本登记。
- 松散 .gltf 的 sidecar（.bin、纹理 PNG）经 .humanoc
  `asset=` 行 staging 到 .pipe 旁，bob load() 按相对
  路径解析；缺 sidecar 必须大声失败，不许静默丢纹理。

## 保真审计：变换 / 材质 / 纹理在哪里丢

| 面 | 现状 | 丢弃点 / 保真路径 |
|---|---|---|
| 节点变换 | bob load() 自带 Y-up→Z-up 转换，节点变换已烘进加载几何（hb_gltf bob_drive 登记），不二次施加 | 整场景 load 时层级变换在 bob 内；逐节点 part= 时节点自身变换是否保留须逐资产探针，未探针前不宣称保留 |
| 材质参数 | GLB 内 plain material 参数随 load 带入 | pipe_writer 的 mat() 覆盖会顶掉节点材质——真资产 part 必须走 preset=gltf（不发 mat()），颜色字段强制 1,1,1， tint 会丢故解析期大声失败 |
| 纹理 | 多材质整文件 load 会丢 pictures（bob 警告，2026-12-30 探针）；逐节点 load(part="<node>") 保留该节点材质+纹理 | 真资产一律逐节点 `file@node` + preset=gltf；整文件 load 只许用于无纹理资产并登记 |
| 蒙皮/动画 clip | bob load() 不导入 glTF clip/skin（bob_drive 登记 blocked） | Fox/SimpleSkin 真加载后几何/材质真、动画仍须重著 bob clip 并登记，不得宣称 clip 已导入 |
| extras / 自定义顶点属性 | 无查询/着色面 | load_gltf_extras、custom_vertex_attribute 即使真加载几何，extras/属性面仍 blocked 登记 |
| 材质运行时编辑 | 无 observer/查询面 | edit_material_on_gltf 真加载后 override 仍是烘焙结果，登记不冒充运行时编辑 |

注：hb_gltf bob_drive 头注旧登记「textures are not
imported」已被逐节点探针修正为上表口径（整文件丢、
逐节点保）；bob_drive 头注待真加载线落地后同步修正，
在此之前以本表为准并登记差异。

## 程序化等价标注纪律

- 程序化例的 main.rt BLOCKED 行、.humanoc 头注、本表、
  external_asset.rt 四处形态必须一致；任一处写「真资产」
  而登记行是程序化 = 冒充，审计即红。
- 相似度打分对程序化例按画面打，不因「等价」加分；
  真资产落地 + Action 重渲后才复评（docs/SIMILARITY.md）。
- 翻真资产的完成定义：pin 下载校验过 + 逐节点
  preset=gltf 加载 + sidecar staging + 登记行翻
  RealExternal（许可/credit 齐）+ 预览图重渲复评，
  缺一仍登记程序化/blocked。
