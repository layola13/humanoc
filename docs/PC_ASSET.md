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
无反射、单文件 ≤1000 行）。几何解码仍归 bob `load("*.glb")`
+ 既有 `hb_gltf`；本 crate 只拥有注册/加载状态机与 glTF
材质/灯光/相机参数面登记，不解析顶点、不冒充渲染。

## 模块

| 文件 | 面 |
|---|---|
| `src/asset.rt` | Asset 记录、AssetType 清单宏（28 型）、AssetFile、getFileUrl（prefix + `?t=hash`，script 例外）、tags、localized、生命周期派生状态 |
| `src/loader.rt` | ResourceLoader：handler 注册（load+open 必备、patch/openBinary 可选）、`${url}-${type}` 缓存与请求去重、retry/concurrency/credentials 参数 |
| `src/registry.rt` | AssetRegistry：id/url/name/tag 索引、add/remove/destroy、load 状态机、loadFromUrl、preload、unload/reload、set_file/set_data/set_preload、事件队列 |
| `src/list_loader.rt` | AssetListLoader 跟踪状态（waiting/loading/failed/done） |
| `src/gltf.rt` | GLB 默认形态分类、扩展注册表（23 项）、材质/灯光/相机参数面、container 子资产清单、确定性加载计划 |
| `src/selftest.rt` | 正向 + 负向探针，`run_all()` 返回检查数 |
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

## 自测

```sh
ocaml crates/hb_pc_asset/probe.ml
# selftest hb_pc_asset: 177
# probe ok: hb_pc_asset selftest 177 checks
```

probe.ml 先 `ocaml tools/build.ml std` 确保预编译 std，
再 `rattle build --unproved` 编 `src/main.rt` 并断言
检查数 ≥100。lib 根另以 `rattle interface` 验过 pub 面
可编译（exit 0）。本节未接 `tools/build.ml` / hb_cli
（本线只 add `crates/hb_pc_asset` 与本文档），接入是后续节。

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
- glTF 真解析未做：accessor/bufferView/skin/animation
  通道、Draco/meshopt 解码、texture transform 数值、
  材质扩展逐项参数（clearcoat/specular/transmission 等
  只登记扩展名与顺序，数值面在 hb_gltf 既有登记）。
- model `.json` 的 mapping 依赖加载（先抓 mapping 再
  载材质/贴图）只登记计划步骤，未接状态机依赖边。
- 与 hb_asset（Bevy 形 AssetServer）/ hb_gltf 的接线
  未做：两套注册表并存，统一口径待协调者定。
