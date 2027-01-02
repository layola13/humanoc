# PlayCanvas welcome / car 底层支持评估

2026-12-31。对象：playcanvas/engine 上游
`examples/src/examples/demos/welcome` 与 `demos/car-showcase`
（任务口径 "car"；上游现行目录名 car-showcase，无 demos/car）。
本地浅克隆 `~/workspace/refs/playcanvas`（c76b6ff，
2.26.0-beta.5），只读源码与 thumbnail 对照，未运行其 JS。

## 先纠正前提：两例都不是物理/驾驶例

- **welcome**：橙色圆角方块（PlayCanvas logo 双 chevron + 眼睛/
  腮红）在暗色影棚里程序化跳跃/挤压弹簧/眨眼/转身，拖拽轨道
  相机。无刚体、无碰撞、无车辆。
- **car-showcase**：展厅配置器。真车 glTF（Khronos CarConcept）
  + 真展厅 glTF（烘焙 emissive 光照贴图）+ 环境图集 + 天花板
  条形面光源 + 车漆/轮毂/卡钳/内饰切换（材质扫掠动画）+
  蝴蝶门/前后盖铰链开合 + 相机轨道/飞入座舱 + 大灯光束体积雾。
  车静止在展台上：无驾驶、无悬挂、无转向、无车轮转动。

所以"物理/车辆"对这两例是**不需要**，不是缺口。下表按
"两例实际所需"逐项核 bob 本体（bob/src/spec.txt + 真探针）
与 humanbuild 项目形态（.humanoc 键 + pipe_writer +
hb_example_host spawn API）。关键分层：bob 本体能力
（t 表达式动画、drop() 物理、follow() 相机路径、gradient
shader、world(hdri=)）**大于** humanoc 项目形态可达面——
项目形态只有静态 camera=/light=/part=/mat=/texture=/
transform= + rig bone/clippose（骨骼旋转插值）+ fog/bloom/
exposure 等标量键，未知键大声拒绝。评估以项目形态为准，
bob 本体有但项目形态够不着的记"代偿/blocked"，不冒充真支持。

三档：**真** = 项目形态直达且有先例实证；**代偿** = 机制不同
但画面可等价（先例同款）；**blocked** = 无面，登记不冒充。

## 逐项评估

| 能力 | welcome 需 | car 需 | bob/humanbuild 实况 | 档 |
|---|---|---|---|---|
| 刚体/碰撞/悬挂/转向 | 无 | 无 | bob 本体有 drop()（落体/堆叠/滚动），项目形态无物理键；movement_physics_in_fixed_timestep 先例即登记 input/物理 blocked。两例不需要 | 不需要（项目形态 blocked，登记） |
| 车辆驾驶/车轮转动/输入回放 | 无 | 无（车静止；配置器 UI 切换） | 无输入面；脚本回放先例 camera_orbit 用 clip 反摆场景代偿轨道。配置器 UI 按 UI 排除登记，默认配置（Carmine 红漆/默认轮毂）静态呈现 | 不需要；UI 排除 |
| 程序动画（跳跃/挤压/眨眼） | 核心：hop 高度、squash 弹簧缩放、yaw 转身、眨眼缩放 | 门/盖铰链旋转、材质扫掠、灯光渐变、指示灯闪烁 | clippose 只有骨骼**旋转**插值（clip=5s 循环），无平移/缩放通道，pose_move 静态。yaw 转身/门盖铰链旋转可真做（绑骨）；hop 平移、squash/眨眼缩放、材质扫掠、灯光渐变无通道 | 旋转真；平移/缩放/材质动画 blocked，静帧取静息姿态代偿画面 |
| 骨骼/clip（glTF skin） | 无 | 无（车无 skin，节点铰链） | bob load() 不导入 skin/clip（animated_mesh Fox bind pose 先例）；自有 rig+clippose 真通 | 本例不需要；skin blocked 已知 |
| PBR 材质数值轴 | gloss 0.93 地面/0.75 体/clearcoat 0.6 | 车漆 clearcoat/iridescence、玻璃 opacity 0.35、金属/粗糙 | mat= 数值轴 metallic/roughness/clearcoat/alpha/emissive/emission 真通（clearcoat 例先例）；iridescence 无轴 | 真（iridescence blocked） |
| 顶点色渐变 | 体橙渐变 #ffab45→#f06530 顶点色 | 无 | tools/glb.ml 无 COLOR_0；bob gradient shader 项目形态够不着；texture= 盒式映射可贴渐变图（texture 例先例，轴向须探针） | 代偿（渐变贴图）或单色登记残差 |
| 贴图/env | studio-env-atlas 环境照明+反射 | 展厅烘焙 emissive 贴图、env 图集、box-projected 反射 | texture=/normal= 真通（PNG/JPEG）；env 图集（RGBP atlas）无项目键，world(hdri=) 够不着；env 照明以 area 灯阵代偿（gltf_load_gltf/clearcoat 先例） | 贴图真；env 代偿 |
| 透明/玻璃 | 无 | 车窗 tinted glass opacity 0.35 blend | mat alpha= + glass preset 真通（clearcoat 玻璃泡先例）；blend 排序/折射近似 | 真（近似登记） |
| 相机轨道/跟随/投影 | 轨道（拖拽）、fov 34 | 轨道+飞入座舱路径、fov 随座舱变化 | 静态 camera=at:look:fov 真通；轨道以 clip 反摆场景代偿（camera_orbit 先例，灯光不随摆残差）；飞入路径/fov 动画无面 | 静态真；轨道代偿；路径 blocked |
| glTF 真加载 | 无外部资产（程序几何） | **核心**：car-concept.glb + car-showroom.glb | 见下探针：PlayCanvas 版车体 Draco 必需，bob 大声拒绝；Khronos 原版未压缩 GLB bob 真载 109 节点。展厅 GLB bob 真载 9 节点（WebP 贴图 bob 只认 PNG/JPEG，烘焙图大概率丢，须渲染探针确认） | 真（换 Khronos 原版源）；Draco blocked、WebP 残差 |
| 灯光 | 双矩形面光软盒（spot rect shape）+ 环境 | 4 条天花板矩形面光 + 双大灯 spot + 烘焙光 | area/spot/point/sun 真通（spot angle/blend）；矩形 spot 形状以 area 灯代偿；LTC 形状高光近似 | 真/代偿 |
| 阴影 | 软盒 PCF5 阴影 | **无阴影**（shadowsEnabled=false） | bob 路径追踪真阴影（traced）；--fast 绘制阴影近似。car 无阴影反而简单 | 真（traced） |
| 平面反射 | 地面 planar reflection（反射相机） | 地面/展台 planar reflection | 无反射相机面；mirror 先例：镜像真几何 + 玻璃面代偿，或 traced 金属地面真反射（ssr/reflection_probes 先例，traced spp 登记） | 代偿（traced 真反射或镜像几何） |
| 雾/体积光 | exp2 雾 density 0.035 背景色 | 大灯体积雾光束 density 0.04 | fog= 标量真通（fog 例 traced 先例）；光束体积散射 traced 可见、--fast 无（volumetric_fog 先例） | 真（traced 登记） |
| bloom/色调/暗角 | neutral tonemap、bloom 0.03、vignette 0.25 | neutral、bloom 0.04、vignette 0.3、TAA | bloom= 标量真通；tonemap/vignette/TAA 无项目键，exposure 代偿曝光 | bloom 真；其余 blocked/代偿 |

## 资产探针实测（2026-12-31，build/bob inspect）

| 资产 | 来源 | size | md5 | bob |
|---|---|---|---|---|
| car-concept.glb（PlayCanvas 版） | playcanvas/engine main examples/assets/models | 2,529,100 | e7060d36a5d8306976ce27043def2f8a | **拒绝**：extensionsRequired 含 KHR_draco_mesh_compression + EXT_texture_webp，bob 明说不读 Draco |
| CarConcept.glb（Khronos 原版） | KhronosGroup/glTF-Sample-Assets Models/CarConcept/glTF-Binary | 11,778,688 | dee527d30d1989d6e5902e1c883b47b8 | **真载**：109 节点（车身/门/轮/内饰全），无 Draco/WebP，扩展仅 clearcoat/emissive_strength/iridescence/transmission/variants/texture_transform |
| car-showroom.glb | playcanvas/engine main examples/assets/models | 373,764 | 86442e10bd196239e180123e993834ab | **真载几何**：9 节点（Walls/Ceiling/Floor/Panels/Platform*/LightStrips），extensionsRequired=EXT_texture_webp，烘焙 emissive 贴图为 WebP，bob 贴图面只认 PNG/JPEG——画面残差待渲染探针定级，面板发光以自有 emissive 几何代偿 |
| studio-env-atlas.png | playcanvas/engine examples/assets/cubemaps | 126,774 | faca4a6a4842bf36a0150eb95f2d6036 | 不用：RGBP 环境图集无项目键，area 灯代偿（登记） |

许可：PlayCanvas engine MIT；CarConcept 车模 CC BY 4.0
（Eric Chadwick / Darmstadt Graphics Group GmbH，上游
example @credit 明示）；展厅资产随 playcanvas/engine 仓
（MIT 仓内资产，无独立 credit 行，按 MIT 登记并注明来源）。
资产一律 gen.ml 钉版 size+md5 抓取、不入仓（先例
tools/bevy_asset.ml 同款机制，PlayCanvas/Khronos 源另写抓取）。

## 结论

- **welcome：可做，画面可达 ≥90 预期。** 几何全程序化
  （圆角盒/chevron 挤出/椭球眼颊/软盒发光面均可 gen.ml
  真几何），材质/灯光/雾/bloom 真通；残差在动画通道
  （hop/squash/眨眼 blocked，静帧静息姿态 + clip yaw
  转身代偿）、planar 反射代偿、env 代偿、渐变代偿。
- **car：可做，真资产可达，≥90 有条件。** 车体必须换
  Khronos 原版未压缩 GLB 真加载（109 节点 preset=gltf，
  禁程序化代理）；展厅真几何 + WebP 烘焙图残差是最大
  不确定项，面板/条灯发光与地面反射代偿质量决定分数。
  配置器交互/材质扫掠/座舱飞行 blocked 登记，默认
  Carmine 配置 + paint 机位静态呈现，门盖可 clip 铰链
  旋转（默认关闭姿态与 thumbnail 一致）。
- 两例均登记非 bevy 自有节，不入 bevy 275 分母；
  traced 需求（反射/体积光/雾）按 tools/preview/
  traced_examples.txt 规矩登记，150 帧交 Action。
