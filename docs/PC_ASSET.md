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
| `src/accessor.rt` | accessor/bufferView 真解码：componentType 5120..5126、SCALAR..MAT4、stride 展平、sparse 打补丁、normalized 去量化、bbox、14 属性语义表、primitive mode、index format、vertex-buffer 缓存键 |
| `src/primitive.rt` | createVertexBuffer 属性选择/sourceDesc、morph target delta 解码（targetNames/默认权重）、createMesh primitive 计划（indexed/count/flat-shaded/aabb） |
| `src/skin.rt` | createSkin：inverseBindMatrices 解码/单位阵回退、骨名 + `#` 缓存键去重、linkSkins、JOINTS/WEIGHTS 校验 |
| `src/animation.rt` | createAnimation：sampler/channel → AnimTrack 数据（input/output 按 accessor 去重、morph weights 拆曲线、四元数绕向翻转、duration） |
| `src/selftest.rt` + `src/selftest_decode.rt` | 正向 + 负向探针，`run_all()` 返回检查数 |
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

## 自测

```sh
ocaml crates/hb_pc_asset/probe.ml
# selftest hb_pc_asset: 340
# probe ok: hb_pc_asset selftest 340 checks
```

probe.ml 先 `ocaml tools/build.ml std` 确保预编译 std，
再 `rattle build --unproved` 编 `src/main.rt` 并断言
检查数 ≥100。340 = 原 177 + 解码面 163
（`selftest_decode.rt`：accessor/primitive/skin/
animation 正向 + 负向探针，含 strided/sparse/
normalized、四元数翻转、morph 拆曲线实字节用例）。
lib 根 pub 面另以独立 bin 链 `hb_pc_asset` lib 验过
（`lib selftest: 340`）；hb_cli 已接本 crate selftest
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
- glTF JSON → 描述符未做：accessor/skin/animation 解码
  吃调用方给的 `AccessorDesc`/`SkinDesc`/`SamplerDesc`
  等结构，glTF JSON 文本解析成这些描述符（及 buffer
  外部 uri 抓取、GLB chunk 切分接线）未接；Draco/
  meshopt 解码仍 BobBlocked，texture transform 数值、
  材质扩展逐项参数（clearcoat/specular/transmission 等
  只登记扩展名与顺序，数值面在 hb_gltf 既有登记）。
- 解码后真资源未做：GPU vertex/index buffer 上传、
  generateNormals 算法本体（只登记
  `needs_generated_normals`）、Skin 骨骼调色板/骨纹理、
  AnimTrack 求值与 AnimEvents 挂载、morph 的
  Morph/MorphTarget GPU 对象，归 graphics/anim 线或
  bob 路径；本 crate 只出数据与计划。
- model `.json` 的 mapping 依赖加载（先抓 mapping 再
  载材质/贴图）只登记计划步骤，未接状态机依赖边。
- 与 hb_asset（Bevy 形 AssetServer）/ hb_gltf 的接线
  未做：两套注册表并存，统一口径待协调者定。
