# glTF 外部真资产：获取 / 许可登记 / 保真审计

## 现行状态（2026-12-30 线8 复核）

gltf 类 8 例**已全部真加载上游资产**（0 例程序化等价冒充
整例），1 例 2D 排除。逐例：钉版抓取 size+MD5 校验、
`preset=gltf` 逐节点 `load(part=)`、854×480 预览图
`preview/png/<example>.png`、SIMILARITY 复评 90–92
（±5 目检，见 docs/SIMILARITY.md gltf 节）。机器校验的
单一数据源是 `crates/hb_gltf/src/external_asset.rt`
（8 RealExternal / 0 ProceduralEquivalent / 1 Excluded；
真资产缺许可/credit 大声失败，程序化等价缺 blocked
理由大声失败）。

历史（勿当现行状态读）：2026-12-30 审计时 8 例全部是
程序化等价（gen.ml 自著几何 + 平色），相似度 0/8 ≥90；
同日线3 A 翻前 4 例（load_gltf / edit_material_on_gltf /
gltf_extension_blend_graph / gltf_skinned_mesh），线4 B
翻后 4 例（load_gltf_extras / query_gltf_primitives /
update_gltf_scene / custom_gltf_vertex_attribute）。
审计原文见 docs/GLTF_AUDIT.md。

「真加载」只指上游资产文件本身被 bob 加载；各例仍有
程序化 stand-in / blocked 面（见逐例表「残余」列），
不得把整例报成上游语义全实现。典型：custom 的可见
画面是 28×28 程序化烘焙格（真 quad 在其后），blend_graph
是 bind pose（Run clip 未导入），skinned_mesh 是 bob
自动权重（精确 JOINTS/WEIGHTS 未导入）。

## 钉版与 hash

- 上游：bevyengine/bevy `assets/`，pin commit
  `dcba42879860faf8513a4b53c1cc2b8b04567c04`
  （`tools/bevy_asset.ml` 单一数据源，raw.githubusercontent
  按此 commit 抓取）。
- 每文件校验 size + MD5（非 SHA），校验不过大声失败、
  不渲染别的模型；缓存命中（size+MD5 对）离线复用。
- 下表 hash 为主资产文件 MD5；sidecar（.bin / 纹理 PNG）
  的逐文件 size+MD5 在各例 gen.ml 的 fetch 表内，
  同样逐文件校验。改 pin 必须同提交改 gen.ml 表与本表。
- 下载物一律不进仓（.gitignore 覆盖 examples/*/*.gltf、
  *.glb、*.bin、*.png；2026-12-30 线8 核
  `git ls-files examples/gltf_*` 无资产文件入仓），
  仓内只留 gen.ml 的 pin + 校验表 + 本登记。
- 松散 .gltf 的 sidecar 经 .humanoc `asset=` 行 staging
  到 .pipe 旁，bob load() 按相对路径解析；缺 sidecar
  必须大声失败，不许静默丢纹理。

## 逐例登记（资产 / 许可 / 真加载 / 残余）

| 例 | 上游资产（bevy assets/） | 主文件 size / MD5 | 真加载形态 | 许可 / credit | 程序化 stand-in / blocked 残余 |
|---|---|---|---|---|---|
| gltf_load_gltf | models/FlightHelmet/FlightHelmet.gltf | 18511 / `4c28b942352dcfcf6c73fdd3d7023f7e`（+15 sidecar） | 6 节点 preset=gltf | CC0-1.0；Microsoft / Gary Hsu 转换，Khronos glTF Sample Assets | pisa env IBL 以 area fill 近似、灯光旋转冻结 t=0、AssetServer label spawn blocked |
| gltf_edit_material_on_gltf | 同上（抓取 1 份） | 同上 | 6 节点 ×3 实例：中为原文件，左/右为 gen.ml 派生的 FlightHelmet_red/green.gltf（LeatherPartsMat 注入 baseColorFactor，锚点校验） | CC0-1.0；同上 | observer / 运行时材质编辑 blocked，改色是构建期烘焙结果，不冒充运行时编辑 |
| gltf_gltf_extension_blend_graph | models/animated/Fox.glb | 162852 / `bb9a8a062c578f4e7531a979ab7d922d` | 节点 fox preset=gltf；地面为程序化 GLB | CC0-1.0 AND CC-BY-4.0；模型 PixelMannen (CC0)，绑定/动画 tomkranis (CC-BY 4.0)，转换 AsoboStudio、scurest (CC-BY 4.0) | skin / Run clip 未导入（bind pose 站立，非原版奔跑）、extension hooks / 粒子 blocked |
| gltf_gltf_skinned_mesh | models/SimpleSkin/SimpleSkin.gltf | 2982 / `b54c62670274adfe252df1be5d5bda8a`（buffer 内嵌，无 sidecar） | 节点 part preset=gltf，绑 bend0..bend3 四骨链真弯折（2026-12-30 碎片修复：旧 2 骨自动权重左右不对称剪成缺口块，骨链对齐资产行分级 0/15/30/45 累计 ±90） | MIT OR Apache-2.0（bevy 仓资产；文件内无 asset.copyright，2026-12-30 已核钉版字节）；bevyengine/bevy assets（Khronos glTF 教程 SimpleSkin） | 精确 JOINTS/WEIGHTS + 逆绑定 + 资产 animation clip 未导入（bob 自动权重 + 骨链重著近似线性权重 0/.25/.5/.75/1）、层级查询 / sin 时序近似 |
| gltf_load_gltf_extras | models/extras/gltf_extras.glb | 2200 / `b5cd9c654da3e06a594dbf6ba30dd519` | 节点 Cube preset=gltf | MIT OR Apache-2.0（bevy 仓资产；文件内无 copyright，2026-12-30 已核）；bevyengine/bevy assets | extras 组件 / query 与 UI Text blocked/排除（真 payload 登记于 .humanoc 头注） |
| gltf_query_gltf_primitives | models/GltfPrimitives/gltf_primitives.glb | 4316 / `fe24bacbde0714cf5fb3b5c409b86850` | 4 primitive 逐个 preset=gltf（Cube.001 / _1 / _2 / _3） | MIT OR Apache-2.0（bevy 仓资产；文件内无 copyright，2026-12-30 已核）；bevyengine/bevy assets | GltfMaterialName 查询 / hue 旋转 blocked（Top 冻结浮起、资产红色近初始 Hsla） |
| gltf_update_gltf_scene | models/FlightHelmet/FlightHelmet.gltf（抓取 1 份，2 实例；上游已由 Cubes.glb 换为 FlightHelmet，旧登记已纠正） | 18511 / `4c28b942352dcfcf6c73fdd3d7023f7e`（+15 sidecar） | 6 节点 ×2 preset=gltf，左例 x=-1 | CC0-1.0；Microsoft / Gary Hsu 转换，Khronos glTF Sample Assets | scene 实例 / name 访问 / 逐后代 wiggle blocked（右例冻结完整帧）、pisa env 近似 |
| gltf_custom_gltf_vertex_attribute | models/barycentric/barycentric.gltf | 1667 / `cd4ed6fa098975b5aa8013bae25da214`（buffer 内嵌，无 sidecar） | 节点 box preset=gltf（真 quad） | MIT OR Apache-2.0；mk_bary_gltf（bevy CREDITS.md） | **可见画面为程序化 stand-in**：shader 结果以 28×28 格烘焙于真 quad 前（资产顶点色三角插值）；__BARYCENTRIC 属性 / Material2d shader / 边宽动画 blocked，Camera2d 按 2D 排除口径以 3D quad 呈现 |
| gltf_gltf_extension_mesh_2d | — | — | 排除，不抄不渲染 | — | 2D 排除（AGENTS.md，EXCLUDED.md） |

许可核实来源（2026-12-30）：FlightHelmet CC0（Khronos
glTF Sample Assets，Microsoft/Gary Hsu）；Fox 三段许可
（bevy CREDITS.md + Khronos 模型页）；barycentric
MIT/Apache（bevy CREDITS.md）。SimpleSkin /
gltf_extras / gltf_primitives 在 bevy CREDITS.md 无独立
行，按 bevy 仓 MIT/Apache 登记；钉版文件内 asset 字段
已读（均无 copyright 字段），但这不等于逐文件独立许可
已核实，不得报成已核实。CC-BY 部分（Fox）要求 credit
随交付保留，本表 + external_asset.rt 即 credit 落点。

非 gltf 类复用登记（2026-12-30）：`animated_mesh`
（animation 类）同法真加载同一 Fox.glb——同 pin
`dcba42879860faf8513a4b53c1cc2b8b04567c04`、同
size 162852 / MD5 `bb9a8a062c578f4e7531a979ab7d922d`、
同许可/credit（PixelMannen CC0-1.0，tomkranis /
AsoboStudio / scurest CC-BY-4.0），节点 fox
preset=gltf、scale 0.01，gen.ml 钉版抓取校验不入仓，
程序化代理狐已删除。残余同 blend_graph：bob load()

非 gltf 类复用登记续（2026-12-30 线3 残余B）：
`deferred_rendering` 真加载 FlightHelmet×2（同上 pin/
size/MD5/许可，6 节点×2 preset=gltf，近 rot_z180、远
pos=-4,3,0+rot_z180，白蛋代理删除；deferred 管线/
pisa env blocked 登记于 .humanoc 头注）；
`depth_of_field` 真加载 models/DepthOfFieldExample/
DepthOfFieldExample.glb（同 pin，1506204 /
`eeee606287050eb3fc1b7d826fad4c7f`，16 网格节点
preset=gltf，节点变换/材质/纹理如作者；许可按 bevy
仓 MIT/Apache 登记，资产为上游 original，见
depth_of_field.rs 头注；CircuitBoardLightmap.hdr
lightmap blocked、sun+area stand-in）。两例 gen.ml
钉版抓取校验、不入仓，不计入上表 gltf 类 8 例计数。
不导入 skin 与 animation 2「run」clip（bind pose
站立），observer/AnimationPlayer/BlendGraph blocked。
不计入上表 gltf 类 8 例计数。

## animation 类真资产复查（2026-12-30 线A）

逐例核原版 Bevy 源码（钉版 commit 同上）是否
asset_server.load 外部资产、我方是否真加载。结论：
12 例中 7 例原版加载外部资产（Fox.glb×5、
MorphStressTest.gltf、uv_checker_bw.png，blend_graph
另加载 Fox.blendgraph.ron），复查前除 animated_mesh
外均为程序化代理（椭球狐/紫球/平色条带）；本轮全部
改真加载（钉版 size+MD5、preset=gltf / texture=、
许可登记下表、854×480 预览重渲、Extract 等价）。
5 例原版无外部资产（animated_transform、
animation_events、color_animation、eased_motion、
easing_functions：代码定义 clip/几何/颜色，字体为
默认内嵌），程序化几何即原版形态，非代理冒充；
其 Text2d/Camera2d 等排除/blocked 登记不变。

| 例 | 上游资产 | size / MD5 | 真加载形态 | 许可 / credit | 残余 blocked |
|---|---|---|---|---|---|
| animated_mesh | models/animated/Fox.glb | 162852 / `bb9a8a062c578f4e7531a979ab7d922d` | 节点 fox preset=gltf scale 0.01 | CC0-1.0 AND CC-BY-4.0；PixelMannen / tomkranis / AsoboStudio / scurest | skin/run clip 未导入（bind pose）、observer/BlendGraph |
| animated_mesh_control | 同上 | 同上 | 同上 | 同上 | skin/三 clip、键盘控制/过渡、Text UI 排除 |
| animated_mesh_events | 同上 | 同上 | 同上 | 同上 | skin/run clip、Step 事件/粒子模拟 |
| animation_masks | 同上 | 同上 | 节点 fox preset=gltf scale 0.07、Circle(7) disc | 同上 | skin/clips、mask 分组/additive blend、radio UI 排除 |
| blend_graph | 同上 + blend_graphs/Fox.blendgraph.ron | Fox 同上；ron 986 / `39e2ea35408aa6be2ff6fe4636cc444d` | 节点 fox preset=gltf scale 0.07；ron 钉版抓取校验（不执行） | Fox 同上；ron 按 bevy 仓 MIT/Apache | skin/clips、blend graph 执行/ron load-save、feathers UI 排除 |
| morph_targets | models/animated/MorphStressTest.gltf | 764797 / `525ad48eef5b3b95b4c7470c31759818`（buffer/纹理内嵌） | 节点 Main 两 primitive preset=gltf（Main + Main_1，12+2400 面） | CC-BY-4.0；Analytical Graphics, Inc，模型与纹理 Ed Mackey（bevy CREDITS.md） | morph targets/weights clip（TheWave）未导入（base 几何八色条+底板）、运行时 morph 名打印 |
| custom_skinned_mesh | textures/uv_checker_bw.png | 84853 / `23d0adf5c3f9028e7869b9c61b03a68b` | 十条 strip texture= 真纹理（tscale=1 boxed） | bevy 仓 MIT/Apache（CREDITS 无独立行，逐文件许可未独立核实） | 精确 per-strip UV（boxed stand-in）、ChaCha8 颜色、scale/平移关节、gizmo |

注：external_asset.rt 机器登记仍为 gltf 类 9 行口径，
animation 七例以本表为许可/credit 登记落点，不计入
gltf 类 8 例计数。本地单帧 verify 不冒充 Action
150 帧 verify。

2026-12-30 线8 复核记录：8 例 gen.ml 逐例重跑，
全部缓存 size+MD5 校验过（FlightHelmet 16 文件/例）；
8 张预览图均为 854×480；.humanoc 的 preset=gltf
part 数与上表一致（6/18/1/1/1/4/12/1）；SIMILARITY
gltf 8 行 90–92 与预览图同版。本地复核不冒充
GitHub Action 150 帧 verify（见 docs/RENDER_CI.md）。

## 保真审计：变换 / 材质 / 纹理在哪里丢

| 面 | 现状 | 丢弃点 / 保真路径 |
|---|---|---|
| 节点变换 | bob load() 自带 Y-up→Z-up 转换，节点变换已烘进加载几何（hb_gltf bob_drive 登记），不二次施加 | 整场景 load 时层级变换在 bob 内；逐节点 part= 时节点自身变换是否保留须逐资产探针，未探针前不宣称保留 |
| 材质参数 | GLB 内 plain material 参数随 load 带入 | pipe_writer 的 mat() 覆盖会顶掉节点材质——真资产 part 必须走 preset=gltf（不发 mat()），颜色字段强制 1,1,1，tint 会丢故解析期大声失败 |
| 纹理 | 多材质整文件 load 会丢 pictures（bob 警告，2026-12-30 探针）；逐节点 load(part="<node>") 保留该节点材质+纹理 | 真资产一律逐节点 `file@node` + preset=gltf；整文件 load 只许用于无纹理资产并登记 |
| 蒙皮/动画 clip | bob load() 不导入 glTF clip/skin（bob_drive 登记 blocked） | Fox/SimpleSkin 真加载后几何/材质真、动画仍须重著 bob clip 并登记，不得宣称 clip 已导入 |
| extras / 自定义顶点属性 | 无查询/着色面 | load_gltf_extras、custom_vertex_attribute 即使真加载几何，extras/属性面仍 blocked 登记 |
| 材质运行时编辑 | 无 observer/查询面 | edit_material_on_gltf 真加载后 override 仍是烘焙结果，登记不冒充运行时编辑 |

注：hb_gltf bob_drive 头注旧登记「textures are not
imported」已按逐节点探针修正为上表口径（整文件丢、
逐节点保）。

## 程序化等价标注纪律

- 程序化例的 main.rt BLOCKED 行、.humanoc 头注、本表、
  external_asset.rt 四处形态必须一致；任一处写「真资产」
  而登记行是程序化 = 冒充，审计即红。真资产例的
  程序化 stand-in 部分（烘焙格、派生变体、地面、env
  近似等）同样逐例登记在上表残余列，不因整例真加载
  而省略。
- 相似度打分按画面打，不因「真资产/等价」加分；
  改资产/几何/灯光/camera 后重渲预览图并同节复评
  （docs/SIMILARITY.md）。
- 翻真资产的完成定义：pin 下载校验过 + 逐节点
  preset=gltf 加载 + sidecar staging + 登记行翻
  RealExternal（许可/credit 齐）+ 预览图重渲复评，
  缺一仍登记程序化/blocked。
