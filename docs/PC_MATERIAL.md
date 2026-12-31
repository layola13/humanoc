# PC_MATERIAL — PlayCanvas scene/material + shader chunks（线3+线4+线5落bob）

分支 `playcanvas`。参考 `~/workspace/refs/playcanvas`（MIT）：
`src/scene/materials/`、`src/scene/shader-lib/`、`src/scene/scene.js`。
新 crate `crates/hb_pc_material/`（Rattle，`--unproved`，无 Python、
无反射、单文件 ≤1000 行）。**bob traced 是唯一验收**；本 crate 是
PlayCanvas 参数面/组织面登记 + 线5 的 bob 落地降级（`bob_lower.rt`
产 `mat()` 片段，pipe_writer 仍是唯一 .pipe 写者），不冒充渲染完成。

## 落了什么

| 文件 | 内容 |
|---|---|
| `src/params.rt`（~810 行） | StandardMaterial 参数注册表：X-macro 清单 `pc_params!` 一处声明，展开枚举 `PcParam` + 描述表 `PC_PARAMS`（name/kind/default）+ 查找 |
| `src/chunks.rt`（~870 行） | shader chunk 登记：X-macro 清单 `pc_chunks!`（name/stage/collection/lang）+ `ChunkMap`/`ShaderChunks` override 语义 |
| `src/env.rt` | envAtlas / skyboxIntensity / useSkybox 解析（`resolve_env`） |
| `src/options.rt`（~585 行） | 参数状态 → shader options 派生（`derive_options`）、clearcoat/planar 细节、dirty 规则、validator 枚举集 |
| `src/values.rt`（990 行，线4） | `StandardMaterialValues` typed 值面（两例用面）+ setter 校验/dirty 语义 + 注册表校验的字符串键写（G2） |
| `src/chunk_plan.rt`（425 行，线4） | options+env → 有序 chunk 名消费计划（`plan_chunks`，只计划不编译，`executed=false`） |
| `src/bob_lower.rt`（845 行，线5） | 值面 → bob `mat()` 链片段（`bob_material_fragment`/`_with_maps`，精确或大声拒绝 + dropped/notes 登记） |
| `src/bob_fragment.rt`（线3） | 片段文本 → host 结构化值（`parse_bob_material_fragment`，未知/重复键、畸形数、越界 loud 拒绝；welcome/car host 真消费面） |
| `src/error.rt` / `src/lib.rt` | loud error + `selftest()` 聚合 |

### 参数面（params.rt）

- 来源：`standard-material-parameters.js` 的
  `standardMaterialParameterTypes`，含 `_textureParameter` 展开
  （每贴图槽：`Map/MapTiling/MapOffset/MapRotation/MapUv`，按槽再加
  `MapChannel/VertexColor/VertexColorChannel`）。展开后 **279** 个参数，
  其中 texture 型 **28**（含 `envAtlas`、`sphereMap`）、cubemap 型 **1**
  （`cubeMap`）。自测钉死计数与逐项唯一/往返/查找一致，防清单漂移。
- `default` 为上游默认值文本（`standard-material.js`
  `_defineMaterialProps/_defineTex2D/_defineFlag`、`material.js`
  cull/depth）；`""` 表示上游在此表无 plain 默认（enum/string 状态归
  Material 基类或 options builder），不编造。
- 已移除参数 `standardMaterialRemovedParameters` **23** 个单独登记
  `REMOVED_PARAMS`，查找时 loud 拒绝（注明 removed），不静默吞。
- 运行时存在但不在序列化表里的属性登记 `RUNTIME_ONLY_PROPS`（10 个：
  `planarReflectionMap/Matrix`、`prefilteredCubemaps`、`ambientSH`、
  `occludeDirect`、`occludeSpecularIntensity`、`forceUv1`、`pixelSnap`、
  `nineSlicedMode`、`msdfTextAttribute`），不冒充参数表即全对象。
- 负探针：`skyboxIntensity` 不是材质参数（scene 级），查找必须拒绝；
  空名/带空格名拒绝。

### Chunk 组织（chunks.rt）

- 来源：`shader-lib/{glsl,wgsl}/collections/*.js` 的 import 名合并。
  共 **237** 个 chunk：双语 **230**、GLSL-only **2**（`cookiePS`、
  `shadowPCSSPS`）、WGSL-only **5**（`fogMathPS`、`gsplatHybridVS`、
  `indirectCoreCS`、`meshInstanceStorageVS`、`sortIndirectArgsCS`）。
  语言不对称是上游事实，自测钉死。stage 由后缀 PS/VS/CS 定。
- **只登记名/组织，不抄 chunk body**：fast 路径自有 shader 文本，
  bob traced 唯一验收。
- `ChunkMap` = `ShaderChunkMap` 语义：`set` 仅值真变才 dirty；
  `delete/clear` dirty；`key` = 按名排序的 `name=hashCode(code)`
  逗号连接（`hashCode` 按 `core/hash.js` i32 wrap 复刻，自测钉值）。
- `ShaderChunks` = 双语 map + `version`；`use_wgsl` 上游规则：
  无 GLSL override 或有任一 WGSL override；`key` 形如
  `GLSL:...|WGSL:...|API:<version>`。

### env 语义（env.rt）——三名三层，不可混

- `material.useSkybox`（bool，默认 **true**）：材质能否用**场景**环境。
- `material.envAtlas/cubeMap/sphereMap`（贴图，默认 null）：材质自有
  环境**整层替代**场景环境（reflection/ambient/refraction 全角色）；
  场景环境仅当三者皆无且 `useSkybox` 时才用。
- `scene.skyboxIntensity`（number，默认 **1**）：scene 级逐帧 uniform，
  **不是材质参数、不触发 shader 重建**；仅当材质真解析到场景环境
  （`usingSceneEnv`）时才进其 shader（`LIT_SKYBOX_INTENSITY` /
  `processEnvironment` 乘色）。`physicalUnits` 时改用
  `scene.skyboxLuminance`（默认 20000 lux）。
- `resolve_env` 逐分支复刻 `standard-material-options-builder.js`
  `_updateEnvOptions`：reflection 优先级
  `planar > mat envAtlas+cubeMap(HQ) > mat envAtlas > mat cubeMap >
  mat sphereMap > scene envAtlas+skybox(HQ) > scene envAtlas >
  scene skybox > none`；ambient：`ambientSH > (mat 或 scene) envAtlas >
  constant`。planar 只替 reflection，ambient 仍可来自场景 atlas，
  此时 `skyboxIntensity` 经 ambient 单独生效——自测覆盖。
- env 贴图换绑 dirty 规则（`dirtyShaderOnEnvTexture`）：存在性变化或
  encoding 变化才 dirty shader；同 encoding 换贴图只是 uniform。
  `envAtlas` 贴图固定 512px（`ENV_ATLAS_SIZE`）。
- 本层对负/NaN `skyboxIntensity` loud 拒绝（上游接受任意数；登记面
  不做静默 clamp，负环境缩放视为调用方 bug）。

### options 派生（options.rt）——参数状态决定什么开

来源 `standard-material-options-builder.js`
`_updateMaterialOptions/_updateTexOptions/_updateUVOptions` +
`standard-material.js` scalar setter + validator 枚举集，逐分支复刻：

- `useSpecular` 七路或（metalness/specularMap/sphereMap/cubeMap/
  planar/非黑 specular/GGX/`clearCoat > 0`）；`useClearCoat` 却是
  `!!clearCoat`——**负 clearCoat 开层但不开 specular**，不对称钉死。
- planar 强制 specular 且**堵 cube refraction**（planar 纹理只有镜像
  场景），refraction 此时须 `useDynamicRefraction`；env/none 同理判定。
  `planar_uniforms` 登记 map/matrix/mipmaps 三 uniform，matrix 未设
  时是 identity 默认（陷阱显式标记，不静默）。
- metalness/specularityFactor tint 链、anisotropy 须 GGX、
  iridescence 须 flag+非零、sheen 纯 flag、transmission/dispersion
  正值判定、fresnel 恒 Schlick(2)。
- 贴图门：opacity early-out（无 blend/alphaTest/A2C/dither 时 opacity
  map 根本不考虑）、map 须 mesh 有对应 UV 集、instance lightmap 跳过
  材质 light map、vertexColor 须 slot 支持（height/diffuseDetail/
  aoDetail 不支持）+ mesh 有 vcolor、parallax 自阴影三条件。
- dirty 规则：clearCoat 零性或正性翻转、iridescence 零穿越（且
  enabled）、diffuseTransmission 正性翻转、anisotropyIntensity 正性
  翻转（且 GGX 无 map）；同值/区间内变化只走 uniform。
- validator 枚举集（blendType 0–10/cull 0–3/depthFunc 0–7/
  occludeSpecular 0–2）loud 拒绝（上游 warn+drop，本层不静默吞）；
  scalar 不 clamp（上游 setter 也不 clamp），只拒非有限；UV 0–7。
- slot 默认 channel 表（`_defineTex2D`：clearCoat/clearCoatGloss=`g`、
  clearCoatNormal/anisotropy/normal=无、opacity=`a`…）+
  `_correctChannel` 截断/末字填充；packed normal = DXT5 或
  swizzleGGGR。clearcoat/planar chunk 名（`clearCoatPS` 等 4 +
  `reflectionPlanarPS`）与 chunks.rt 注册表互钉防漂移。

### 值面（values.rt，线4 / PC_DEMOS G2）

`StandardMaterialValues`：两例用面 typed 值（diffuse/ambient/specular/
emissive+emissiveIntensity、gloss/glossInvert（`roughness()` 换算、
shininess 别名）、useMetalness/metalness、clearCoat/clearCoatGloss/
clearCoatGlossInvert、opacity/opacityFadesSpecular、alphaTest/A2C、
blendType/cull/depthTest/depthWrite/depthFunc、useLighting/useSkybox/
useFog/useTonemap、reflectivity（材质侧 env intensity，`env_intensity()`
别名；scene `skyboxIntensity` 不是字段）、envAtlas/cubeMap/sphereMap/
planar 存在性+encoding、cubeMapProjection+box（center/halfExtents）、
相关 map 存在性、sheen/iridescence/refraction/transmission/dispersion/
anisotropy 等 options 输入）。字段私有，setter 是唯一写路径。

- **clamp 语义对齐上游：不 clamp**。gloss/metalness/clearCoat/opacity
  文档 0..1、颜色文档 0..1、emissiveIntensity/reflectivity 无界，
  上游 setter 一律原样存（clearCoat -0.5、emissiveIntensity 12 都是
  两例真值）；本面只 loud 拒非有限数与枚举集外值，不静默 clamp。
  唯一更严：box halfExtents < 0 拒绝（上游不查，登记为本面规则）。
- **dirty 判定接 options.rt 既有推导**：setter 返回
  `SetOutcome{changed, dirty_shader}` 并 OR 进材质 dirty 标志
  （初值 true，`update()` 消费）。uniform-only（diffuse/gloss/
  metalness/opacity/emissive/reflectivity/clearCoatGloss、blend/cull/
  depth 状态、box 值）永不 dirty；`_defineFlag` bool 与 map 存在性
  翻转 dirty；clearCoat/alphaTest/iridescence/diffuseTransmission/
  anisotropy/specularityFactor/refraction/dispersion 走零性/正性
  穿越规则；specular 黑/非黑翻转 dirty（上游在 `update()` 保守
  检查）；env 贴图存在性/encoding 翻转 dirty、同 encoding 换绑不
  dirty（env.rt）。同值 set 不 changed 不 dirty。
- **字符串键写走注册表校验**（`set_number/bool/rgb/enum_by_name`）：
  先 `param_by_name`（拼写错误/removed/scene 级 `skyboxIntensity`
  loud 拒绝）+ kind 对账；已注册但尚无 typed 槽的参数（如
  `aoIntensity`、`attenuation`）同样 loud 拒绝，不静默吞——两例
  override 键可先经此面校验再落 host，防拼写漂移（G2 本面部分；
  示例真接线仍属 G0/协调者）。
- `to_material_state()` / `to_material_env()` 投影到 options/env
  既有输入，值面与推导面不各存一份状态。

### chunk 消费计划（chunk_plan.rt，线4）

`plan_chunks(values, scene_env) -> ChunkPlan{options, env, chunks,
executed}`：值 → `derive_options` + `resolve_env` → **有序 chunk 名
清单**。序按上游 `standard.js createShaderDefinition` forward 前端
序（std 声明 → opacity/alphaTest → diffuse → transmission →
refraction → iridescence → sheen/metalness/specularity/specular/
gloss → emissive → clearcoat → anisotropy）+ lit 后端（ambient →
envAtlas/envProc → reflection 源 chunk → cubeMapProject/Rotate →
fresnel/Blinn|GGX → combine/output）。只引用 chunks.rt 既有清单名，
计划生成时逐名 `chunk_by_name` 校验，漂移 loud 失败；去重保序。

- **只是生成计划，不冒充编译执行**：不读 chunk body、不组装、
  不编译，`executed` 恒 false（自测钉死）；body/执行归 graphics/
  fast 线，bob traced 唯一验收。
- 与 options 一致性自测钉死：clearCoat chunk 在场 ⟺ `use_clear_coat`
  （含负 clearCoat 开层但无 specular 块的不对称）、metalness/
  iridescence/transmission/alphaTest 同理、planar 出
  `reflectionPlanarPS` 且无 transmission（dynamic 才出）、box 投影
  仅当有 env reflection 才出 `cubeMapProjectPS`、car glass
  （BLEND_NORMAL+opacity0.35）出 `opacityPS` 而默认不透明不出
  （early-out 一致）、welcome body（clearCoat0.6+场景 env）全链序。

### 落 bob（bob_lower.rt，线5）

`bob_material_fragment(values) -> {text, dropped, notes}`：值面降级为
bob `mat()` 链片段（`| mat(color=…, metallic=…, roughness=…)\n`），
host 拼在 part 后，pipe_writer 仍是唯一整脚本写者。与 `hb_pbr::bob_mat`
同一契约：**精确或大声拒绝**，每字段要么进片段、要么证明惰性/默认、
要么具名进 `dropped`（bob 无对应旋钮的标量细化）、要么具名拒绝；
两处声明式近似进 `notes`。

- 进片段：diffuse→`color=`（调用方声明已是 bob sRGB 口径，不静默
  gamma 转换，同 hb_pbr）；useMetalness?metalness:0→`metallic=`；
  `roughness()`（1-gloss / glossInvert 时 gloss 本身）→`roughness=`；
  clearCoat>0→`clearcoat=`；emissive×emissiveIntensity 分解为
  `emissive=` 单位色 + `emission=` 峰值；BLEND_NORMAL 的
  opacity→`alpha=`；cull NONE→`double_sided=true`（bob 接受并忽略，
  notes 登记）；anisotropyIntensity→`aniso=`（bob brush 帧声明式
  近似，notes 登记，同 hb_pbr 先例）。
- 声明式近似：useLighting=false（welcome backdrop/sparkle/glow）bob
  无 unlit 旋钮，diffuse 以 emission 承载于黑底色，notes 登记。
- dropped 具名（不静默丢）：ambient≠白、clearCoatGloss（welcome body
  0.9）、reflectivity≠1、enableGGXSpecular=false（bob 高光模型固定，
  默认材质即此项）、occludeSpecular、diffuseVertexColor、
  alphaToCoverage、depthWrite=false + opacityFadesSpecular=false
  （car glass 两项）、depthFunc、useFog/useTonemap=false、惰性
  metalness/specular/alphaTest<0/box、opacity 无 blend、blend NORMAL
  但 opacity=1。
- map 资产名（`bob_material_fragment_with_maps` + `BobMapNames`，
  资产面供名、标识符校验、文件 `<asset>.png` 旁 .pipe 并 notes
  登记）：diffuseMap→`texture=`、glossMap→`rough_tex=`（仅
  glossInvert 下 map 存 roughness 时；存 gloss 时拒绝、须 invert
  bake，notes 登记 bob 只读 roughness）、clearCoatMap→
  `clearcoat_tex=`（须 clearCoat>0，无 coat 时拒绝防 bob 凭空造层；
  bob 替换 vs PC 相乘 notes 登记）。名无存在性（孤儿名）拒绝；
  无名入口遇 map 存在仍拒绝。其余 map 槽（specular/metalness/
  emissive/opacity/clearCoatGloss/clearCoatNormal/
  specularityFactor/anisotropy/refraction）bob 无对应旋钮，
  具名拒绝不因供名放行。
- 具名拒绝：无名 map 存在（为此 values.rt 补齐 useFog/useTonemap/occludeSpecular/
  metalnessMap/glossMap/clearCoatMap/clearCoatGlossMap getter，
  防已设字段静默丢）、材质 env 贴图/planar/cubeMapProjection
  （bob 环境是 scene 级，归 env 线）、useSkybox=false、specular
  工作流 F0 色、specularityFactor≠1、sheen/iridescence/
  diffuseTransmission/dispersion/refraction/shadowCatcher、
  alphaTest>0（bob 无 cutout）、NONE/NORMAL 外 blend、depthTest=false、
  cull FRONT/FRONTANDBACK、clearCoat<0、unlit+clearCoat、负 emissive、
  以及任一承载标量出 bob [0,1]（PC setter 不 clamp，如 gloss 1.5
  → roughness -0.5 拒绝，不静默 clamp）。

## 自测

已接进 `tools/build.ml` + `hb_cli` selftest 汇总（协调者接线）。
线4 验证时 `hb_cli` 全编被 framework 线在途错误挡住（非本线文件，
未碰），改以预编译 std `.rti` 单编本 crate + 临时 driver
（`--unproved`）跑同一 `hb_pc_material::selftest()`：

```
selftest hb_pc_material: 46
```

46 = error 1 + params 5 + chunks 7 + env 9 + options 10 +
values 7 + chunk_plan 7，含负探针（removed/未知参数、未知 chunk、
useSkybox=false、材质 env 不吃 skyboxIntensity、负 intensity、
同值 set 不 dirty、delete 缺失不 dirty、负 clearCoat 不对称、
planar 堵 refraction、枚举/UV/channel 越界、非有限 setter、
box 负半 extents、字符串键拼写/kind/无槽拒绝、计划
`executed=false`）。hb_cli 全量 selftest 已接线
（cff89fa），线7台账复算实跑同为 46。

线5（bob_lower）后：`ocaml tools/build.ml hb_cli` 全编
`--unproved` 绿，`hb_cli selftest` 全量 exit 0，
`selftest hb_pc_material: 65`（46 + bob_lower 19：
默认片段逐字钉、welcome body clearcoat/clearCoatGloss
dropped、car glass alpha + 两项 dropped、logo emissive
分解、unlit emission 承载、glossInvert roughness，
及 13 负探针：diffuseMap/glossMap/envAtlas/useSkybox/
specular/specularityFactor/sheen/alphaTest/additive
blend/cull front/clearCoat<0/gloss 1.5/diffuse>1 全拒绝）。
map 供名节后 65→70（+5：三 map 落地+notes、无名仍拒绝、
孤儿名拒绝、存 gloss 的 glossMap 拒绝、无 coat 的
clearCoatMap 拒绝）；该节 hb_cli 全量自测被 graphics 线
在途失败（chunk body ledger）挡在 material 之前未碰其文件，
改以预编译 std 单编本 crate + 临时 driver 跑同一
selftest：70 ok。

线3（bob_fragment + host 真消费）后：70→83
（+13：默认/全键/供名 map 三往返 + 10 畸形负探针；
小数整数缩放解析，0.6/0.85 精确往返）。welcome host
材质值全部改由片段解析派生（颜色按 Extract 拼写取整、
metallic/roughness/clearcoat/emissive 片段 verbatim、
unlit sparkle/glow part 色 = 片段 emissive、logo
emission = 片段 8 × 命名标定 0.3125；backdrop cull
FRONT 拒绝降级），probes 75→87、Extract 等价 56 不变。
car host 片段值与 gen.ml 改写声明对账（platform
metallic 0.85 须先剥 cubeMapProjection、floor 0.7、
glass alpha 0.35 + 两项 dropped、interior 色、
headlight roughness 0.85；room emissiveMap 拒绝、
paint clearCoat 1e-9 落片段 clearcoat=0、boost 单独
无 emission），probes 196→207、等价 246 不变；car 不
spawn mat override，glTF/gen.ml 仍 traced 真相。
bob traced 真渲染验证（本地冒烟，非 preview/验收帧）：
9 片段原文（welcome body/logo/sparkle/glow/floor +
car platform/glass/interior/headlight）拼球场景
854x480 spp4 traced 渲染 ok（9 part WT ok，画面九球
材质可辨）；两例 Extract 同口径 2 帧 traced 渲染
verify ok（welcome 18 part/3 light、car 118/7）。
该节 car 编译被 graphics 线在途错误挡住，改隔离
worktree（HEAD + 本线文件）跑同命令绿，未碰其文件。

## 残余（登记，不假修）

- 值面只覆盖两例用面 + options 输入子集：279 参数中其余
  （ao/light/normal/height/detail 等 map 槽与标量）无 typed 槽，
  字符串键写 loud 拒绝；序列化（load/save、map transforms 合并、
  uniform 上传）未做，贴图本体不存（只存存在性/encoding，
  map type/format 变化 dirty 未建模）。
- chunk **body** 与 lit shader 组装（`lit-shader.js` options→defines）
  未抄；chunk validation（deprecation 回调）未登记。计划只到
  有序 chunk 名，未生成 defines/key 字符串，不编译不执行。
- blend 双源混合 variant 清除（上游 `clearVariants`）未建模：
  blendType 变更在本面不 dirty shader。
- env 解析未带 encoding（只定 source 选择；encoding 选 decode chunk
  是组装层事）、skybox 旋转矩阵本体未做。planar 只登记 uniform
  面，镜像相机渲染（PlanarRenderer）不在本 crate。
- 与 fast 路径现有 env IBL（`docs/ENV_IBL_GUARD.md` 等）的对接未做；
  本登记供其对齐 `useSkybox` 默认开、scene intensity 语义。
- bob 落地残余（线5）：normalMap 值面无存在槽（bob normal_tex=
  待值面扩槽 + channel/bump 审计）；map tiling/offset/rotation/UV
  集未建模（bob tscale/uv 未接）；材质 env/
  planar/useSkybox=false 待 env 线 scene 级对接；sheen 强度/色不在
  值面（useSheen 拒绝，bob sheen= 待值面扩槽）。示例 host
  已真消费片段（线3，见上）；残余：car 片段只到声明对账层
  （boost/recolour/room emissive 落 bob 仍 glTF/gen.ml 代偿，
  不 spawn override 保等价），welcome backdrop cull FRONT
  无 bob 对应（background+fog 代偿），body 顶点渐变仍
  gradient.png 纹理代偿（片段 dropped diffuseVertexColor
  具名），logo emission 标定非 1:1。
