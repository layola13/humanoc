# PC_DRACO — Draco 解码面台账（KHR_draco_mesh_compression）

2027-01-01。本线在 `crates/hb_pc_asset` 内用 Rattle 实现
Draco bitstream 2.2 子集解码，入口
`decode_draco_mesh(data: &[u8]) -> PcAssetResult<DracoMesh>`
（`draco.rt` / `draco_connectivity.rt` / `draco_bits.rt`，
自测 `selftest_draco.rt` 合成单三角形 fixture + 负向探针，
probe 全绿 533 checks）。子集外一律
`draco blocked:...` 大声失败，不静默降级、不代理冒充。

注意口径：解码面已落地 ≠ example 已接线。
`gltf_doc_parts.rt` 仍对 Draco primitive loud blocked、
`gltf.rt` 仍登记 Draco 为 BobBlocked（bob 本体拒载
Draco-required GLB 是事实）；dynamic-sky /
ambient-occlusion / car 的主体接线由接线线消费
`decode_draco_mesh`（按 unique id 绑定属性，生成 bob
可消费几何），本线未改 example 文件，相似度未验、
未提升，不报已修复。

## 真资产 census 与对账（refs/playcanvas 全克隆，资产不进仓）

含 Draco 的 PlayCanvas 模型共 12 个。Rattle 解码器
真跑全部 prim（临时 harness，已删），与 glTF accessor
点数/索引数对账如下；已解 prim 的 Draco stream 均
精确消费到 bufferView 末尾（OCaml 原型同口径验证，
法线与面法线平均 dot 0.91–0.99、正向比例
0.997–1.000，bbox 与 accessor min/max 对齐）。

| 资产 | prim | 点数（解出 / accessor） | 索引数 | 备注 |
|---|---|---|---|---|
| tropical-island | 20/20 | 66,411 / 66,411 | 290,772 精确 | dynamic-sky 主体可接 |
| laboratory | 58/58 | 117,400 / 117,400 | 256,632 精确 | ambient-occlusion 可接 |
| stanford-dragon-draco | 1/1 | 104,399 / 104,399 | 603,093 精确 | |
| cave | 1/1 | 297,679 / 297,679 | 1,786,230 精确 | POSITION only |
| cave-collision | 1/1 | 29,811 / 29,811 | 178,620 精确 | POSITION only |
| carbon-sphere | 3/3 | 161,012 / 161,012 | 646,737 精确 | |
| chess-board | 8/8 | 105,523 / 105,523 | 536,544 精确 | |
| jet-fighter | 9/9 | 40,559 / 40,559 | 109,338 精确 | |
| robot-arm | 64/64 | 57,173 / 57,173 | 218,871 精确 | |
| turbofan | 35/35 | 119,282 / 119,282 | 517,992 精确 | |
| car-concept | 93/109 点数精确 | 163,562 / 163,601 | 640,041 精确 | 见残余 |
| concrete-pavilion | 0/26 | — | — | 见残余，全部 loud blocked |

全部已查流：bitstream 2.2、encoder_type=1 三角网格、
encoder_method=1 Edgebreaker、flags=0。除
concrete-pavilion 外 309 prim 均为 standard
traversal；属性均为 float32（POSITION/NORMAL VEC3、
TEXCOORD VEC2、TANGENT 以 GENERIC VEC4 出现）。
unique id 顺序不固定（多数 NORMAL=0/POSITION=1，
stanford/turbofan 等 POSITION=0/NORMAL=1），必须按
unique id 绑定（`attribute_by_unique_id` /
`position_attribute`），不能按槽位猜。
`car-showroom.glb` 无 Draco prim。

## 支持子集

- Header `"DRACO"` 2.2、triangular mesh、Edgebreaker、
  flags=0；standard traversal only。
- Topology splits、C/S/L/R/E replay（symbol 后缀
  ReadBits(2) LSB-first）、interior/start faces、
  attribute seams（rABS）。
- Vertex（type0）/ corner（type1）attribute decoder、
  depth-first traversal（method 0）、seam-cut corner
  table、point = 各 decoder 属性顶点 tuple 唯一组合。
- Prediction：0 difference、1 parallelogram（不可用
  时 fallback 前一 entry）。
- Transform：1 wrap、3 canonicalized octahedron。
- Symbol scheme：0 tagged（连续 bitstream，无
  per-entry 对齐）、1 raw；rANS/rABS entropy。
- Sequential decoder：2 quantization float32、
  3 octahedral normals。
- 属性类型 0–4（POSITION/NORMAL/COLOR/TEX_COORD/
  GENERIC）；每 decoder 恰 1 属性；data type 仅
  float32；normalized 必须 0。
- 输出 point-major values + point indices。

## Loud blocked（不近似）

非 2.2、encoder_type≠1（point cloud）、
encoder_method≠1（sequential）、flags≠0（metadata）、
traversal_type≠0（predictive=1 / valence=2）、
attribute traversal method≠0、每 decoder 属性数≠1、
属性类型>4、data type 非 float32、normalized、
prediction scheme∉{0,1}（含 -2 none、2 multi、
3 deprecated tex、4 constrained multi、
5 portable tex、6 geometric normal）、
transform∉{1,3}（0 delta、2 uncanonized octahedron）、
compressed flag≠1、sequential decoder∉{2,3}、
decoder type∉{0,1}。Corrupt stream（bad magic、
截断、trailing bytes、prob 表和不符、face/vertex
数不符、DFS 未访全、vertex 属性有 interior seam
等）同样大声失败。

## 残余登记

- car-concept 16/109 prim 点数比 accessor 少 1–10
  （总差 39，如 prim0 828/832、prim86 3387/3397），
  索引总数精确、stream 精确消费、bbox/法线正常。
  原因未证实（疑原 accessor 有未被面引用的孤立点或
  属性 tuple 全同的独立重复点），不报点数全对；
  接线以解码 points/indices 为准通常不缺面，须
  接线线确认。
- concrete-pavilion 26 prim 全 blocked：17 prim
  valence traversal、9 prim standard 但 NORMAL 用
  geometric normal prediction。valence +
  geometric normal 未实现，不是 dynamic-sky /
  laboratory / car 的前置。
- example 接线未做：dynamic-sky（tropical-island
  20/20、66,411 点 / 290,772 索引可接）、
  ambient-occlusion（laboratory 58/58、117,400 /
  256,632 可接）、car（109 prim stream 全解、索引
  精确，16 prim 点数差见上）均待接线线消费解码面；
  视觉相似度未验。
