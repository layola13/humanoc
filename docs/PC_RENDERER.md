# PlayCanvas scene/renderer + lighting 组织（hb_pc_renderer）

2026-12-31，playcanvas 分支线 4。参考 playcanvas/engine（MIT）
c76b6ff（2.26.0-beta.5）只读克隆 `~/workspace/refs/playcanvas`：
`src/scene/renderer/`、`src/scene/lighting/`、`src/scene/camera.js`、
`src/scene/constants.js`。新 crate `crates/hb_pc_renderer/` 为
Rattle 重实现组织语义，不抄 JS、不执行 GPU、不含 shader。
bob traced 为唯一验收渲染；fast 帧不进 preview/台账。首节只新增
该 crate 与本文；`tools/build.ml` / `hb_cli` 接线已由协调者
cff89fa 落地，selftest 51 已并入 hb_cli 口径（线7复算实跑）。

## 模块映射

| hb_pc_renderer | 上游 | 内容 |
|---|---|---|
| `frame.rt` | `renderer/forward-renderer.js` `buildFrameGraph/update`、`render-pass-forward.js`、`frame-pass-update-clustered.js`、`layer-render-step.js`、`camera.js` | frame pass 顺序规划、camera 清除默认值/默认 layers、step clear 规则、update CPU 阶段序 |
| `lighting.rt` | `lighting/lighting-params.js`、`constants.js` | LightingParams 默认值/clamp/dirty 规则、SHADOW_* 码表与 shadowTypeInfo、LIGHTSHAPE_* |
| `atlas.rt` | `lighting/light-texture-atlas.js` | shadow/cookie atlas 分槽（自动/显式 split、二级细分）、两遍 slot 分配与同尺寸保留、omni cube 面 rect、spot scissor 内缩 |
| `clusters.rt` | `lighting/world-clusters.js` | clustered 灯光过滤、bounds 并集、cell 分配（floor/ceil、clamp 到 cells-1）、per-cell 上限 |
| `error.rt` | — | 大声失败错误型（同 hb_light 形态） |

## Frame pass 顺序（buildFrameGraph 抄录）

1. clustered 开：`FramePassUpdateClustered` 最先，其 before-passes
   依次 cookie atlas（cookiesEnabled 时）、local shadow atlas
   （shadowsEnabled 时），execute 上传 world clusters。
   clustered 关：non-clustered local shadow passes 最先、全 camera
   共享（上游注「not entirely correctly」，照录）。
2. render actions 按「同 camera + 同 render target」分 block；
   下一 action 换 target/camera、其 camera 首次需要方向阴影、或
   涉及 depth-layer grab 时 block 提前结束。
3. 每 block：方向阴影 passes + camera before-passes（仅该 camera
   第一个 forward pass）作为 forward pass 的 internal
   before-passes 先行；depth-only block 不发 forward pass，只触发
   grab。方向阴影每灯每帧只发一次（首个需要的 camera）。
4. block 后：color grab → depth grab（depth layer 且 camera 开
   scene color/depth map）→ postprocessing（action trigger 且
   camera 有 onPostprocessing）→ camera after-passes（last use）。
5. `useCameraPasses` 的 camera：framePasses 原样执行 + after-passes，
   替代 2–4；挂了 post-effects 时上游忽略并警告，本 crate 记入
   `warnings`。
6. clear 规则（LayerRenderStep.setupClears）：forward pass 首个
   step 为 camera||layer，其后仅 layer。Camera 默认 clear
   (0.75,0.75,0.75,1)/depth 1/stencil 0、三 buffer 全清、layers
   [WORLD, DEPTH, SKYBOX, UI, IMMEDIATE]（id 0,1,2,4,3）。

`ForwardRenderer.update()` CPU 阶段序（frameUpdate → shadow
frameUpdate → sky mesh → layer composition → collectLights →
beginFrame → scene constants → gsplat → light visibility/atlas
分配 → buildFrameGraph → cull → gpuUpdate → consume one-shot
shadows）记为 `UPDATE_PHASES` 常量。

## Lighting / atlas / clustered 语义要点

- LightingParams 默认：cells 10×3×10、maxLightsPerCell 255、
  maxLights 255、shadows 开、shadowType PCF3_32F、shadow/cookie
  atlas 2048、cookies 关、area lights 关（rect/disk/sphere 形状
  预开，`areaLightShapes` mask 在 area 关时为 0）。
- setter clamp 照抄上游：maxLightsPerCell [1,255]、maxLights
  [1, min(65535, maxTextureSize-1)]（index 0 为 unused 槽）、atlas
  分辨率 [32, maxTextureSize]。maxLights>255 时 cluster grid 切
  16-bit index。dirty lit shaders 仅 shadowType/cookies/area
  及形状/shadows 且真变化时。
- `Scene.clusteredLightingEnabled` 字段默认 true，但
  `applySettings` 取 `render.clusteredLightingEnabled ?? false`；
  两口径以命名常量分开，调用方须声明用哪个。
- Atlas：自动 split = ceil(sqrt(n)) 等分网格；显式 atlasSplit
  可二级细分；slots 按 size=floor(w*1024) 降序。灯按
  maxScreenSize 降序取槽；第一遍保留同版本同尺寸旧槽（仅
  castShadows 灯，上游如此），第二遍顺序填充。omni 六面在槽内
  3×3 子格 offsets [(0,0),(0,1),(1,0),(1,1),(2,0),(2,1)]；spot
  viewport 每边内缩 4/resolution；shadowEdgePixels=3。
- Clusters：过滤 enabled/非 directional/visible/intensity>0/
  runtime mask/非零角 spot；bounds 为灯 AABB 并集（空场景单位
  立方）；cell 范围 min floor、max ceil、双双 clamp [0, cells-1]
  （上游 max clamp 到 cellsLimit 而非 cells，照录）；cell index
  `x + divX*(z + y*divZ)`；index 0 unused。

## bob 状态（不冒充）

| pass | bob 状态 |
|---|---|
| forward（主 pass） | **bob-backed**：bob traced 整场景求值，唯一验收 |
| update_clustered | config-only：灯光配置面，bob 在 traced 求值内算光，无 atlas/cluster pass |
| cookie/local/directional shadow、camera before/after/frame、color/depth grab、postprocessing | blocked：bob 无对应面，登记不假装运行 |

welcome/car 的 planar reflection、bloom、fog 等效果面不在本
crate（他线 fast/traced 代偿口径见 PLAYCANVAS_EVAL.md 与各
FAST_* 文档）；本 crate 只给组织顺序与参数语义，供后续把
PlayCanvas 形态场景映射到 bob/pipe 时对齐 pass 次序与灯光上限。

## 与上游的偏差（登记）

- cells <1、atlasSplit 非法、重复 camera/light id、反转 AABB、
  NaN：大声失败（上游多为静默或下游崩）。
- area lights 在不支持设备上开启：大声失败（上游静默忽略）。
- atlas 槽不够、cluster maxLights/per-cell 超限：结果中报告
  `dropped`/`overflow_insertions`（上游静默/warnOnce）。
- cluster 某轴 bounds delta=0：该轴收至 cell 0（上游 NaN）。
- 未抄：lights-buffer/light-slot-uniforms 的 GPU 纹理布局、
  shadow-renderer 的 cascade 拟合与 VSM blur、culler 的视锥
  裁剪、mesh-instance-sorter、picker、XR multiview 复制
  （`_isMultiview` 仅 WebGPU stereo）、gsplat director 执行。
  均为 GPU 执行面，bob 无对应，blocked 登记。

## 自测

独立 harness（/tmp，预编译 std `.rti` 根，`rattle build
--unproved`）调用 `hb_pc_renderer::selftest()`：27 项全过，
含负向探针（未知/重复 camera、重复灯 id、反转 AABB、NaN、
非法 shadow 码、area 不支持开启、atlas/cluster 超限报告）。
文件行数均 ≤1000。接线残余：`tools/build.ml` crate 表与
`hb_cli selftest` 未加本 crate（本节只许新增 crate+文档），
协调者接线后自测数并入 hb_cli 口径。

## 深化轮（2026-12-31 线 4 第二节）

对照 `src/scene/composition/`、`src/scene/layer.js`、
`renderer/{mesh-instance-sorter,shadow-renderer-directional,
shadow-map-cache}.js`、`src/scene/light.js`、
`src/scene/graphics/env-lighting.js` 与
`materials/standard-material{,-options-builder}.js` 新增三模块
（只改本 crate + 本文；hb_cli 接线已由协调者 cff89fa 落地，
selftest 数自动并入）：

| hb_pc_renderer | 上游 | 内容 |
|---|---|---|
| `layer.rt` | `composition/layer-composition.js` `_update/addRenderAction/propagateRenderTarget`、`render-action.js`、`layer.js`、`mesh-instance-sorter.js`、`core/sort.js` | sublayer 组合（push/insert/remove、重复大声失败）、camera priority 排序、render action 生成（depth 层不吃 RT、disablePostEffectsLayer 触发点与 RT 掉落、camera/layer clear 规则、first/last use、framePasses dummy、camera stacking RT 回溯传播）、五种 sort mode（MANUAL drawOrder、BACK/FRONT2BACK 的 bucket*1e9+zDist、MATERIALMESH material→mesh 双降序、NONE；CUSTOM 需回调大声失败），稳定序 |
| `shadow.rt` | `shadow-renderer-directional.js`、`shadow-map-cache.js`、`light.js`、`constants.js` SHADOWUPDATE_* | 灯 shadow 默认值（distance 40、resolution 1024、bias -0.0005、cascadeDistribution 0.5）、needsShadowRendering 门控、cascade viewport 表（1 全幅/2 左列/3 加右上/4 象限）、practical split 距离（linear/log 按 distribution 插值，n=3 牛顿立方根）、getCascadeMask（invalidated 全开、null overrides 全开）、directional pass 门控、THISFRAME 一次性消费/脏翻转、ShadowMapCache key（cube-type-resolution）与池复用记账 |
| `env_planar.rt` | `graphics/env-lighting.js`、`standard-material-options-builder.js`、`standard-material.js`、`constants.js` REFLECTIONSRC_*/CUBEPROJ_* | envAtlas 布局（6 级 mip 链 + 6 级 GGX reflection specularPower 512→1 + lambert ambient rect，尺寸缩放与采样默认 1024/2048）、skybox cubemap/lighting source 尺寸规则、reflection/ambient source 选择优先级（planar > envAtlas+cubeMap HQ > envAtlas > cubeMap > sphereMap > scene HQ/atlas/skybox > none；planar 只替 reflection、ambient 仍走环境、cube refraction 对 planar/none 关闭）、planar map+matrix 配对校验与 mipmaps uniform、cubeMapProjection box 校验 |

bob 状态不变：forward 主 pass 仍是唯一 bob-backed；shadow
pass、envAtlas 烘焙、planar 镜像 RT 均为 blocked/config-only，
只给组织/布局/选择语义，不冒充运行。偏差登记：重复 sublayer、
未知 layer、重复 camera、numCascades∉1..4、split near/far
非法、distribution∉[0,1]、atlas 非 2 幂、planar 有 map 无
matrix、投影 box 反转——大声失败（上游多静默/NaN/identity）。
仍未抄（blocked）：cascade 相机拟合与 caster 裁剪、VSM blur、
PCSS、culler 视锥裁剪、picker、envAtlas/planar 的 GPU 生成与
镜像渲染、lights-buffer GPU 布局。

自测：独立 harness（预编译 std `.rti` 根，`rattle build
--unproved`）`hb_pc_renderer::selftest()` 27→**51 项全过**
（新增 layer/shadow/env_planar 24 项，含负向探针）。本轮
hb_cli 全量构建被他线未提交的 `hb_pc_post`（passes.rt 重复
声明）挡住，非本 crate 问题；本 crate 独立 harness 绿。
文件行数：layer 736 / shadow 515 / env_planar 450，均 ≤1000。

## 执行计划深化轮（2026-12-31 线 4 第三节）

组织/布局面之上补 CPU 真算的执行计划面：能算的矩阵、打包、
计划全部真求值 + 探针，GPU 部分（shadow map 渲染、env
reproject 烘焙、planar 镜像场景渲染、uniform 上传）loud
blocked 登记，不冒充运行。bob traced 仍是唯一验收。对照
上游 `shadow-renderer-{directional,local}.js`、
`shadow-renderer.js` dispatchUniforms、`light-camera.js`、
`lighting/{lights-buffer,light-slot-uniforms}.js`、`light.js`
clustered flags/data/bias、`graphics/env-lighting.js`、
shader chunk `common/frag/{encode,decode,envAtlas,spherical,
envProc}.js`、`lit/frag/{reflectionEnv,cubeMapProject,
reflectionPlanar}.js`、`core/math/{mat4,float-packing}.js`。

| hb_pc_renderer | 内容 |
|---|---|
| `exec_math.rt` | Vec3/Mat4（列主序 [f64;16]，mul 序与 transformPoint 不除 w 照上游，除 w 版另名）；ortho/frustum/perspective/viewport/view/reflection 矩阵、frustum corners（上游角序）、AABB union/projectExtent/depthRange、camera basis 正交门控（镜像 basis 大声失败） |
| `cascade_fit.rt` | cascade 拟合真算：frustum 切片包围球中心/半径、texel snap（照抄上游 x↔up/y↔right 配对）、caster AABB union 深度收紧（pullback 1e6 → translateLocal 语义、far=range+0.2）、PCSS 跨 cascade union 收紧、无 caster 时 tightened=false 保上游远置相机（far 2e6）如实报告；fit_all_cascades（splits+viewports 接线）、shadowMatrixPalette（4×16 零填充）；shadow bounds 拟合（border texels、VSM border max(2,blur/2+1)、texel snap、caster near 收紧、projectionCompensation）；spot/omni local shadow camera（fov/near/far、clustered omni 边缘扩 fov）；shadow camera clear 规则；atlas slot/omni face/spot viewport 像素 rect |
| `reflection_exec.rt` | env 烘焙计划：lighting source（格式按 half/float renderable caps、mip 级数）+ 13 区 atlas 步序（分布/样本/specularPower/seam/每步 texel×samples 成本、每步 gpu_blocked=true）；prefiltered atlas 计划（10 级 mip、reflection 拷 sources[1..len-1]——6 源只拷 5 级照上游、legacy ambient）；RGBP 编解码真算 + 8bit 量化往返误差（>64 钳制如实报大误差）；spherical UV、atlas mapUv seam 内缩、roughness/shiny rect、gloss→level 采样计划；processEnvironment（skyboxIntensity 只缩放 scene env 两路、planar 不过此钮，welcome 0.25/car 2.6 探针）；CUBEPROJ_BOX 射线-AABB 真算（car 房间盒探针）；planar 镜像相机（pos/basis 镜像、winding_flip 登记）+ Lengyel 斜裁剪投影（平面点 NDC z=-1 探针；上游 planar 脚本不在本地树内，斜裁剪为我方执行计划非上游抄录，见 PLAYCANVAS_REFLECTION_ANALYSIS §7）+ planarReflectionMatrix、投影 UV（+reflDir×0.2、grab-screen UV、WebGPU y 翻转旗）、mip lod（welcome gloss 0.93@854 ≈0.68）、bicubic B-spline 权重 |
| `uniform_pack.rt` | float2Half/ half2float（RNE，含 denormal/溢出/NaN；f64 算术实现，与上游 f32 双重舍入差异登记）；clustered flags 常量位（spot30/shape29-28/falloff27/cookie 通道26-23/dynamic22/lightmapped21）+ 动态 shadow/cookie 强度字节；clusteredData16（颜色/100 half、锥角 0.99 收缩 versine 混合编码）+ u32 打包；_getUniformBiasValues 三型规则；lights-buffer 行打包（9 texel×4 word，position/range、direction/flags、color/angles/bias、spot proj 矩阵、omni atlas viewport z/3、area 半轴、不支持 area 形状清 shape 位）；slot uniform 格式表（appendFormats 序、palette MAT4×4）+ 方向光 slot 值（shadowParams、cascade distances/bounds 1e30、blend=1-cascadeBlend、PCSS camera/cascade params、search area）+ local shadowParams |

偏差登记：非正交 basis、反转 caster AABB、box 投影射线未命中、
planar 零法线、锥角非法、未知 cookie 通道——大声失败（上游多
静默/NaN/Inf）；lights-buffer 行未写 word 为 0（上游复用行留
stale 数据）；mat_reflection 的 distance 用 n·x=d 约定（上游
setReflection 为 n·x+d=0，符号差已在代码注明）。
仍 blocked（GPU/bob 无对应面）：shadow map 实际渲染与 caster
裁剪执行、VSM blur、PCSS 过滤、env reproject 烘焙、planar
镜像场景渲染与 mip 生成、uniform/texture 上传与 lit shader
采样、culler 视锥裁剪、picker。

自测：独立 harness（预编译 std `.rti` 根，`rattle build
--unproved`，harness 在 build/line4-harness 不入仓）
`hb_pc_renderer::selftest()` 51→**81 项全过**（新增
exec_math 6 / cascade_fit 7 / reflection_exec 9 /
uniform_pack 8，含负向探针与数值探针：cascade 半径 √267、
深度收紧 far 4.2、bounds border、斜裁剪平面 z=-1、RGBP
往返、half 已知值）。文件行数：exec_math 519 / cascade_fit
743 / reflection_exec 840 / uniform_pack 876，均 ≤1000。
未碰 tools/build.ml 与 hb_cli 注册（线1 独占）；新模块经
lib.rt 汇总，hb_cli 自测数随其接线自动并入。
