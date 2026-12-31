# PC_MATERIAL — PlayCanvas scene/material + shader chunks（线3）

分支 `playcanvas`。参考 `~/workspace/refs/playcanvas`（MIT）：
`src/scene/materials/`、`src/scene/shader-lib/`、`src/scene/scene.js`。
新 crate `crates/hb_pc_material/`（Rattle，`--unproved`，无 Python、
无反射、单文件 ≤1000 行）。**bob traced 是唯一验收**；本 crate 是
PlayCanvas 参数面/组织面登记，不驱动 bob、不冒充渲染完成。

## 落了什么

| 文件 | 内容 |
|---|---|
| `src/params.rt`（~810 行） | StandardMaterial 参数注册表：X-macro 清单 `pc_params!` 一处声明，展开枚举 `PcParam` + 描述表 `PC_PARAMS`（name/kind/default）+ 查找 |
| `src/chunks.rt`（~870 行） | shader chunk 登记：X-macro 清单 `pc_chunks!`（name/stage/collection/lang）+ `ChunkMap`/`ShaderChunks` override 语义 |
| `src/env.rt` | envAtlas / skyboxIntensity / useSkybox 解析（`resolve_env`） |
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

## 自测

独立 probe（/tmp，不进仓）以 `rattle build --unproved` 编
`hb_pc_material` + probe main 并运行：

```
hb_pc_material selftest ok 22
```

22 = error 1 + params 5 + chunks 7 + env 9，含负探针（removed/未知
参数、未知 chunk、useSkybox=false、材质 env 不吃 skyboxIntensity、
负 intensity、同值 set 不 dirty、delete 缺失不 dirty）。
注：本线只 add 本 crate 与本文档，未改 `tools/build.ml` /
`hb_cli` 接线（任务边界），故 probe 独立编译；接进 hb_cli selftest
汇总是后续线/协调者事。

## 残余（登记，不假修）

- 参数**值**存储/序列化（load/save、map transforms 合并、uniform
  上传）未做：本 crate 只有注册表与查找。
- chunk **body** 与 lit shader 组装（`lit-shader.js` options→defines）
  未抄；chunk validation（deprecation 回调）未登记。
- env 解析未带 encoding（只定 source 选择；encoding 选 decode chunk
  是组装层事）、refraction 源、skybox 旋转矩阵本体未做。
- 与 fast 路径现有 env IBL（`docs/ENV_IBL_GUARD.md` 等）的对接未做；
  本登记供其对齐 `useSkybox` 默认开、scene intensity 语义。
- `hb_cli`/`tools/build.ml` 未接线（见上）。
