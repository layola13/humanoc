# PlayCanvas asset + glTF（线6）

2026-12-31，playcanvas 分支。对象：PlayCanvas engine 上游
`src/framework/asset/`（asset / asset-file / asset-registry /
asset-list-loader / constants）、`src/framework/handlers/`
（loader / handler / container / model）、
`src/framework/parsers/`（glb-parser / glb-container-parser /
glb-model + `glb/extensions/*`）。本地参考
`~/workspace/refs/playcanvas`（2.26.0-beta.5，MIT），只读源码，
未运行其 JS。任务口径里的 `src/scene/gltf` 上游不存在，
glTF 解析面实际在 `src/framework/parsers/glb*`，按实际路径登记。

落地：`crates/hb_pc_asset/`（Rattle，`--unproved`，无 Python、
无反射、单文件 ≤1000 行）。渲染几何仍归 bob `load("*.glb")`
+ 既有 `hb_gltf`；本 crate 拥有注册/加载状态机、glTF
材质/灯光/相机参数面，以及 accessor/skin/animation 的
字节级解码面（对照 `parsers/glb/gltf-accessor.js` +
`glb-parser.js` createVertexBuffer/createMesh/createSkin/
createAnimation + `glb-animation.js`），不冒充 GPU 渲染。

## 模块

| 文件 | 面 |
|---|---|
| `src/asset.rt` | Asset 记录、AssetType 清单宏（28 型）、AssetFile、getFileUrl（prefix + `?t=hash`，script 例外）、tags、localized、生命周期派生状态 |
| `src/loader.rt` | ResourceLoader：handler 注册（load+open 必备、patch/openBinary 可选）、`${url}-${type}` 缓存与请求去重、retry/concurrency/credentials 参数 |
| `src/registry.rt` | AssetRegistry：id/url/name/tag 索引、add/remove/destroy、load 状态机、loadFromUrl、preload、unload/reload、set_file/set_data/set_preload、事件队列 |
| `src/list_loader.rt` | AssetListLoader 跟踪状态（waiting/loading/failed/done） |
| `src/gltf.rt` | GLB 默认形态分类、扩展注册表（23 项）、材质/灯光/相机参数面、container 子资产清单、确定性加载计划 |
| `src/gltf_json.rt` | 最小严格 JSON 解析（线7）：保序 object、重复键/尾随内容/非有限数/孤代理/超深嵌套大声失败 |
| `src/gltf_doc.rt` + `src/gltf_doc_parts.rt` | glTF JSON → 描述符（线7）：buffer/bufferView/accessor（含 sparse）/image/sampler/texture/material/mesh primitive/morph/node/scene/camera/KHR_lights_punctual/skin/animation，跨引用全校验，外部 uri 只登记 |
| `src/gltf_glb.rt` | GLB chunk 切分（header/JSON/BIN 校验）+ `parse_glb`/`parse_gltf_bytes` + buffer 物化 + 接既有 decode 面（primitive plan/morph/skin/animation） |
| `src/accessor.rt` | accessor/bufferView 真解码：componentType 5120..5126、SCALAR..MAT4、stride 展平、sparse 打补丁、normalized 去量化、bbox、14 属性语义表、primitive mode、index format、vertex-buffer 缓存键 |
| `src/primitive.rt` | createVertexBuffer 属性选择/sourceDesc、morph target delta 解码（targetNames/默认权重）、createMesh primitive 计划（indexed/count/flat-shaded/aabb） |
| `src/skin.rt` | createSkin：inverseBindMatrices 解码/单位阵回退、骨名 + `#` 缓存键去重、linkSkins、JOINTS/WEIGHTS 校验、骨骼调色板 CPU 数据（inverse(root)·boneWorld·IBM + 4x3 palette 布局 + CPU skinning 探针） |
| `src/animation.rt` | createAnimation：sampler/channel → AnimTrack 数据（input/output 按 accessor 去重、morph weights 拆曲线、四元数绕向翻转、duration）+ AnimTrack 求值（AnimCache step/linear/cubic Hermite、rotation slerp、morph weights、AnimClip loop/clamp） |
| `src/selftest.rt` + `src/selftest_decode.rt` + `src/selftest_gltf_json.rt` | 正向 + 负向探针，`run_all()` 返回检查数 |
| `src/main.rt` + `probe.ml` | 独立自测入口（OCaml 驱动，预编译 std） |

## 语义口径（照上游）

- 自动 id 从 -1 递减（`assetIdCounter--`），与编辑器正 id 不撞。
- `loaded` = 已结束加载尝试，不是资源可用：失败后
  `loaded=true, loading=false`，错误保留（loadFromUrlError）；
  上游 `ready()` 因此失败后也会立即回调。本 crate 保留该
  语义并命名 `ready_immediate()`，可用性看 `is_usable()`。
- `load()` 在 loading/loaded 时 no-op（force 除外）；
  无 file 资产经 handler 直接 open，cubemap 与
  container-backed render 走 loader 路径，后者等 container
  注册并加载完才完成。
- 事件三形：`load` / `load:<id>` / `load:url:<url>`
  （load:start 的 id 形为上游的 `load:<id>:start`）。
  实现为确定性事件队列由调用方 drain，不用回调。
- 进度事件只对二进制抓取型：animation(GLB)/audio/binary/
  container/gsplat/model/texture。
- loadFromUrl 按 URL 复用已注册资产、basename 命名、
  重放已存失败；model `.json`/`.glb` 的 `.mapping.json`
  映射路径已登记（`model_mapping_url`）。
- AssetListLoader：未知 id 等 add()，已知未加载自动开载，
  完成时带 failed 清单。
- glTF 材质：metalness/roughness（glossInvert）、
  metallicRoughness 通道 B=metalness/G=gloss、occlusion R、
  baseColor RGB+A、alphaMode（MASK 默认 cutoff 0.5、
  BLEND 关 depthWrite）、doubleSided → cull None +
  twoSidedLighting、13 个材质扩展按源序登记。
- glTF 灯光（KHR_lights_punctual）：point→omni、range 缺省
  9999、intensity 原值保留 + 上游 0..2 clamp 面、spot 锥
  弧度→度（缺省 0/45）、组件初始 disabled、实体 +90° X 旋转。
- glTF 相机：初始 disabled、yfov→fov 度、orthoHeight=ymag、
  aspect 缺省 auto、声明时 manual（perspective aspectRatio /
  ortho xmag/ymag）。
- accessor 解码（`GltfAccessor.getData/getDataFloat32`）：
  值统一进 `Vec<f64>`（i32/u32/f32 在 f64 均精确），
  index/joint 走 `decode_u32`；strided bufferView 展平为
  紧凑数据（上游 flatten 路径；非 flatten 的别名视图不
  复刻，拷贝不可观察）；无 bufferView = 零填充，sparse
  在 base 拷贝（或零）上打补丁；normalized 整数去量化
  照 `getDequantizeFunc`（i8/i16 负端 clamp 到 -1，
  u8/u16 缩放到 [0,1]），未 normalized 不转换；
  bbox = min/max 中心 + 半幅，normalized 先去量化，
  无 min/max 返回 None（上游 null）。
- 属性语义表 14 项照 `gltfToEngineSemanticMap`
  （JOINTS_0→BLENDINDICES、WEIGHTS_0→BLENDWEIGHT、
  COLOR_0→COLOR、TEXCOORD_n→TEXCOORDn）；表外属性
  （JOINTS_1/COLOR_1/自定义）上游静默丢弃，这里进
  `dropped` 名单。vertex-buffer 缓存键照上游：保留属性
  的 `NAME:accessorIndex` 排序后逗号连接。
- primitive：mode 缺省 TRIANGLES、码 0..6 与上游
  PRIMITIVE_* 同值；index format 由 index accessor 型别
  定，WebGPU 下 u8 拓宽 u16（上游静默拓宽，这里显式
  `for_device`）；无 NORMAL 的三角形 primitive 标
  flat-shaded（applyFlatShading）且需生成法线。
- morph target：delta POSITION/NORMAL 经
  getDataFloat32 解码，名取 mesh extras.targetNames
  缺省用序号，默认权重取 mesh.weights；TANGENT delta
  上游忽略，这里不接收。
- skin：inverseBindMatrices 为 MAT4 accessor 展平解码，
  缺省单位阵；骨名取 joint 节点名，缓存键为骨名 `#`
  连接去重（createSkins）；linkSkins 只连同时带
  mesh+skin 的节点，mesh-less skin 计数不静默。
  调色板（skin-instance `_updateMatrices`）：
  palette = inverse(rootWorld)·boneWorld·inverseBind，
  root 缺省单位阵；`palette_texture_data` 照
  `updateMatrixPalette` 转置成每骨 12 float 的 4x3
  布局；`skin_point` 是 CPU 蒙皮探针。骨纹理上传是
  GPU 活，blocked 登记在残余。上游 mulAffine2 假设
  affine 并强制底行 (0,0,0,1)，这里全 4x4 乘，affine
  输入结果一致、不静默丢投影底行；奇异 root 上游
  invert 静默换单位阵，这里大声失败。
- animation：input/output 按 accessor index 去重，顺序
  照上游 JS 对象整数键升序（非 sampler 序），morph
  拆出的 output 按创建序追加；一 sampler 一 curve、
  channel 追加 path；weights channel 按 target 拆曲线
  （`weight.name.<targetName>` 或 `weight.<序号>`），
  原 curve 不进结果；rotation 非 cubic 曲线做四元数
  绕向翻转（相邻 dot<0 翻后一键，同一 output 只翻
  一次）；duration = 最大末 key 时间；名缺省
  `animation_<序号>`；cubic 输出为 in/value/out 三倍。
  未被 channel 引用的 sampler 仍产出空 path curve
  （照上游）。`asset.data.events` 只登记名字段
  （`DecodedAnimation.events`），AnimEvents 挂载归调用方。
- AnimTrack 求值（anim-cache `AnimCache.update/eval` +
  anim-track `eval`）：首 key 前/末 key 起 clamp 到端
  key；STEP 持左 key；LINEAR 逐分量 lerp（`eval_curve`
  照上游，四元数也 lerp、靠解码绕向翻转）；CUBIC 为
  Hermite，in/value/out 三元组、切线乘段长。rotation
  曲线（`eval_curve_quat`/`eval_track`）LINEAR 改真
  slerp（glTF 旋转语义，上游曲线求值 lerp、slerp 只在
  blending）、CUBIC 结果归一化（glTF），两处故意偏离
  已 pin 对照；morph weights 是标量曲线同路求值。
  loop/clamp 照 anim-clip `_update`：越 duration 时
  loop 取 `time % duration`、clamp 停 duration 并
  pause；负向 loop 取 `duration + (time % duration)`、
  clamp 停 0 并 pause；恰等于 duration 不 wrap
  （上游判 `>`），duration 0 wrap 到 0。slerp 照
  `Quat.slerp` 最短弧；近 180° 上游固定 0.5 blend
  不看 alpha，这里按 alpha lerp+归一化；alpha 越
  [0,1]、零四元数、非有限时间/负 duration、空或
  非严格递增 key、output 形状不合一律大声失败。

- glTF JSON → 描述符（线7，`parse_gltf_document` /
  `parse_glb` / `parse_gltf_bytes`）：仓内既有 JSON 面
  不可复用（hb_asset `glb_json` 是 pub(crate)，且本
  crate 在 tools/build.ml 只链 core+std），故自写最小
  严格解析。字段缺省照上游 createMaterial/createNode/
  getSamplerState：材质缺省名 defaultGlbMaterial、
  metalness/roughness 1、alphaMode 缺省 OPAQUE（MASK
  cutoff 缺省 0.5）、节点缺名 `node_<序号>`、sampler
  缺省 minFilter 9987/magFilter 9729/wrap REPEAT；
  灯光/相机走既有 `PcGltfLight::from_gltf` /
  `PcGltfCamera` 校验。primitive 属性与材质扩展保
  源序；morph targetNames/weights 与 target 数对账；
  节点父表由 children 推导（`node_parents` /
  `anim_node_infos` 供 animation 解码）。外部
  buffer/image uri 只登记（`external_uris()`），
  `materialize_buffers` 吃 BIN chunk + 调用方供的
  外部字节，缺失时大声报 uri，不抓取、不空数据解码。
- GLB chunk 切分（线7，`split_glb`）：magic
  0x46546C67、version 2、首 chunk JSON、次 chunk
  BIN、至多两 chunk，照 parseGlb；`parse_gltf_bytes`
  照 parseChunk 以 magic 嗅探分流 .glb/.gltf 文本。
  BIN 与 buffer0 互证：有 BIN 则 buffer0 必须无 uri
  且 byteLength 不超 BIN；无 BIN 则 buffer0 不得无
  uri。真 GLB 对账：examples/playcanvas_car/
  CarConcept.glb（只读，11,784,232 字节）解析出
  buffers 1 / bufferViews 532 / accessors 586 /
  images 14 / samplers 2 / textures 15 / materials
  29 / meshes 109 / nodes 113 / scenes 1，与独立
  OCaml 深度扫描计数一致；109 个 primitive 全部经
  `plan_document_primitive` 真 plan + index 解码
  （顶点合计 162,766、索引合计 640,041）。

## GLB 默认与扩展处置

- container = `.glb`（默认，含 magic 嗅探）或 `.gltf`；
  model = `.glb` 或 legacy `.json`；animation = GLB。
  `.obj` 不是上游内置形态（独立 scripts parser），按
  GLB 默认铁律大声拒绝。
- 扩展注册表 23 项：13 材质扩展 + lights_punctual /
  variants / texture_transform / gpu_instancing /
  gaussian_splatting 为 Supported；Draco、meshopt（EXT/KHR）、
  EXT_texture_webp、KHR_texture_basisu 上游可解析但 bob
  `load()` 不消费（见 PLAYCANVAS_EVAL 探针：Draco/WebP
  必需时 bob 大声拒绝），登记 BobBlocked：
  required 时大声失败，used 时进报告不静默吞。
  未知扩展 used 进 `unsupported_used` 报告，required 失败。

## 故意偏离（大声/防挂，AGENTS.md）

- add() 重复 id 或重复 file url 报错（上游静默覆盖索引）。
- loadFromUrl 类型与已注册资产不一致报错（上游照样复用，
  上游 issue #8489）。
- 未知类型字符串只经 `parse_custom` 进 Custom，
  `parse_builtin` 大声拒绝拼写错误。
- 加载完成带 generation token：unload/reload/换 file 后
  的迟到完成被拒绝（上游无此防护，可复活已卸载资产）。
- container 加载失败时等待中的 render 一并失败；
  list 中 loading 资产被 remove 记 failed（上游两种情况
  都可能永久挂起）。
- handler 重复注册、加载无 handler 类型、进度倒退/超总、
  材质纹理索引越界、灯光锥序错误、相机 znear/zfar/yfov
  越界一律大声失败，不 clamp、不静默降级（灯光 intensity
  的 0..2 是上游既有 clamp，单独命名保留原值）。
- 解码面大声偏离（上游默认/信任/越界静默处）：
  未知 componentType/accessor type/primitive mode/
  interpolation/channel path 报错（上游默认 0/VEC3/
  TRIANGLES/LINEAR/undefined 属性）；所有字节范围做
  bounds + overflow 检查，accessor offset 须分量对齐，
  byteStride 须 4..252 的 4 倍数且不小于元素；
  sparse index 越界或非严格递增报错；normalized 只许
  8/16 位整数；index/joint 负值、float、越顶点数报错；
  属性 count 不一致、无 POSITION、JOINTS_0/WEIGHTS_0
  不成对、语义形状不合 spec 表、morph delta count
  不等于顶点数报错；skin IBM 须 MAT4 float 且与 joint
  数相等，joint 重复/越界报错，缓存键命中但 bind 数据
  不同（骨名含 `#` 碰撞）报错而非复用首个 skin；
  JOINTS/WEIGHTS 校验 joint 在 skin 内、权重非负且
  和在容差内为 1；animation channel 无 node、key 时间
  非严格递增/为负、output 分量数或个数与 path/interp
  不合、morph output 不能整除 target 或与 mesh target
  数不合报错；cubic morph weights 上游拆分数学会错切，
  这里大声拒绝；sampler 被 weights+transform 共用时
  上游整 curve 丢弃（含 transform），这里报错。
- JSON/文档/GLB 大声偏离（线7）：JSON 重复键（上游
  JSON.parse 留末值）、尾随内容、前导零、非有限数、
  孤代理、原始控制字节、嵌套超 128 层报错；文档
  asset/version 缺失或 version <2.0、字段类型错、
  必填缺失、索引/计数非整数或负数、跨引用越界、
  节点多父/自环/成环、scene 根已有父、matrix 与
  TRS 同现、mesh 各 primitive morph target 数不合、
  未知 alphaMode/灯型/相机型/filter/wrap 码报错
  （上游多为默认或信任）；Draco primitive 与 meshopt
  buffer/bufferView 即使只是 used 也大声 blocked
  （字节不可解，冒充普通数据会坏几何），required
  的 Draco/meshopt/未知扩展经 classify_extensions
  在建描述符前失败；GLB header length 必须与字节
  长相等、chunk 长须 4 对齐且严密铺满容器（上游
  容忍短 length 忽略尾部、坏 chunk 长只回调仍继续
  解析）。

## 自测

```sh
ocaml crates/hb_pc_asset/probe.ml
# selftest hb_pc_asset: 507
# probe ok: hb_pc_asset selftest 507 checks
```

probe.ml 先 `ocaml tools/build.ml std` 确保预编译 std，
再 `rattle build --unproved` 编 `src/main.rt` 并断言
检查数 ≥100。507 = 原 340 + 求值/调色板 54（线8）
+ glTF JSON 接线 113（线7，`selftest_gltf_json.rt`：
构造全文档 + 276 字节 BIN 的 GLB 夹具端到端进
primitive plan/morph/skin/animation 解码，JSON/
文档/GLB 畸形负向探针；真 CarConcept.glb 对账见
语义口径条，临时探针已删、不进仓）。求值/调色板
54 在 `selftest_decode.rt`（accessor/primitive/skin/
animation 正向 + 负向探针，含 strided/sparse/
normalized、四元数翻转、morph 拆曲线实字节用例，
及 linear/step/cubic 中点 pin、slerp 45° pin、
loop/clamp 边界、palette 单位骨骼恒等/平移抵消/
root 相对/4x3 布局、负例 loud）。
lib 根 pub 面另以独立 bin 链 `hb_pc_asset` lib 验过
（`lib selftest: 507`，线7 新符号已进 lib 根
re-export；求值面新符号已由协调者节补进）；
hb_cli 已接本 crate selftest
（协调者节），全量 hb_cli 构建不在本线验证范围。

## 残余（登记，不冒充）

- 真抓取层未接：fetch/HTTP、bundle、variants（pvr/dxt/
  etc/basis 纹理变体选择）、localized 资产的 locale 解析
  与切换只登记 id 映射，未做选择逻辑。
- handler 真实现未接：各类型 load/open/patch 的真解析
  （texture/material/model/container 等）归各自线；
  本 crate 的 resource 是不透明 handle id + count。
- container 子资产真生成（render/material/texture/
  animation 资产 spawn、instantiateModel/RenderEntity、
  material variants 应用）未做，只登记 inventory 计数面。
- glTF JSON → 描述符已接（线7，见语义口径条）；
  仍未做：buffer/image 外部 uri 真抓取（只登记，
  物化吃调用方供的字节）、data: uri 解码、Draco/
  meshopt 解码（仍 BobBlocked，required 与
  primitive/bufferView 级 used 均大声失败）、
  texture transform 数值、材质扩展逐项参数
  （clearcoat/specular/transmission 等只登记扩展名
  与顺序，数值面在 hb_gltf 既有登记）、
  KHR_materials_variants mappings 与
  EXT_mesh_gpu_instancing 属性数据（只登记扩展名）、
  image 真解码与 texture/sampler GPU 对象、
  node matrix 分解为 TRS（原样登记 16 数）。
- 解码后真资源未做：GPU vertex/index buffer 上传、
  generateNormals 算法本体（只登记
  `needs_generated_normals`）、Skin 骨纹理 GPU 上传
  （blocked：调色板 CPU 数据已出，见 skin 语义条，
  上传归 graphics/renderer 线）、AnimEvents 挂载与
  事件触发、AnimEvaluator/Blend/StateGraph 层、
  骨骼层级世界矩阵求值（palette 吃调用方给的
  bone world）、morph 的 Morph/MorphTarget GPU 对象，
  归 graphics/anim 线或 bob 路径；本 crate 只出数据
  与计划。AnimTrack 求值与 Skin 调色板 CPU 面已落
  （线8），不在此残余内。
- model `.json` 的 mapping 依赖加载（先抓 mapping 再
  载材质/贴图）只登记计划步骤，未接状态机依赖边。
- 与 hb_asset（Bevy 形 AssetServer）/ hb_gltf 的接线
  未做：两套注册表并存，统一口径待协调者定。
