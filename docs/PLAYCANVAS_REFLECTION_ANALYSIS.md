# PlayCanvas 反射写法分析（线1，2026-12-31）

> 来源与许可：playcanvas/engine（MIT，Copyright PlayCanvas
> Ltd.）本地浅克隆 `~/workspace/refs/playcanvas`（c76b6ff，
> 仓外不入仓）。本文只分析算法、参数与接线，注明出处，
> **不抄代码、不抄资产**（env atlas PNG、车/展厅 glTF 均
> 未使用）；humanoc 实现是语义复刻，bob traced 仍是唯一
> 验收真相，fast/GPU 帧不进 preview/台账（AGENTS GPU 节）。
>
> 证据面：`examples/src/examples/demos/welcome/example.mjs`、
> `demos/car-showcase/example.mjs`；引擎
> `src/scene/scene.js`、`src/scene/graphics/env-lighting.js`、
> `src/scene/materials/standard-material*.js` 与 shader chunk
> `glsl/chunks/{common/frag/envAtlas,envProc,decode,
> lit/frag/ambient,reflectionEnv,reflectionEnvHQ,
> reflectionPlanar,cubeMapProject,reflDir,combine,
> pass-forward/litForwardBackend}.js`（WGSL 侧同构，未逐行核）。
> **残余**：`scripts/esm/planar-renderer.mjs` 不在本地
> sparse-checkout 树内，其内部（镜像相机细节、mipmap 生成）
> 依据两例 example 的用法/注释、引擎材质侧契约与官方文档
> Environment Lighting 页
> （developer.playcanvas.com/user-manual/graphics/
> physical-rendering/environment-lighting/）交叉核对，
> 未逐行验脚本源码，见 §7。

## 0. 总览：三条反射路，一套合成

PlayCanvas 的反射不是一个开关，而是三条可叠加/互斥的路，
最后都汇进同一套 lit backend 合成（Fresnel × specularity
× reflectivity，§1.7）：

| 路 | 载体 | 解决什么 | welcome | car-showcase |
|---|---|---|---|---|
| 全局 envAtlas | 预过滤 RGBP atlas 一张 512² 纹理 | ambient 环境光 + 粗糙度分级镜面反射（IBL） | studio-env-atlas，强度 0.25 | 空展厅 env atlas，强度 2.6，盒投影 |
| CUBEPROJ_BOX | 材质级 AABB + 反射方向求交 | 让 env 反射的视差对齐真实房间几何 | 不用（无穷远） | 全材质（车+展厅）同一房间盒 |
| planar | 镜像相机每帧重渲场景到 HDR 纹理 + 投影矩阵 | 地面映出站在其上的物体本身（env 做不到） | 地板 gloss 0.93 映立方/软盒 | 地板+展台映车/条灯 |

关键分工一句话：**envAtlas 给「环境长什么样」（静态、
单点捕获、含 ambient），planar 给「场景里有什么」（动态、
逐帧、只有镜面反射一路）**；盒投影是给 env 路补视差的
修正项，不产生新反射源。两例都是 env + planar 同开，
地板材质上 planar 替换 env 的镜面路、保留 env 的
ambient 路（§4 是本文核心关系）。

## 1. 全局 scene.envAtlas

### 1.1 资产形态：预过滤 RGBP atlas，不是原始 HDR

- 两例都以 texture asset 加载一张 PNG，声明
  `TEXTURETYPE_RGBP`、`mipmaps:false`：welcome 是
  `studio-env-atlas.png`（小尺寸预过滤影棚环境），car 是
  `car-showroom-env-atlas.png`（**空展厅从房间中心渲染、
  不含天花板条灯**——条灯在场景里是真 area light，
  若 env 里也含条灯，车会把条灯反射两次；这是 car 例
  最重要的防双计设计）。
- `scene.envAtlas` setter 强制纹理参数：双轴 clamp、
  线性过滤、关 mipmaps（atlas 内部自带分级区，硬件
  mip 反而会串区），并清掉 prefiltered cubemap 数组、
  重置 sky mesh。setter 的文档明说：裸 HDR 纹理直接赋
  envAtlas 不会正确打光——必须是预过滤 atlas 形态，
  生成路径是 `EnvLighting.generateLightingSource` →
  `generateAtlas`（或 Editor 的 cubemap Prefilter）。
- 两例都**只设 envAtlas、不设 scene.skybox cubemap**，
  且主相机 layers = [World, Floor, UI]、反射相机 =
  [World]，都不含 skybox layer：env 只打光/反射，
  **背景不可见**（welcome 背景是雾色 + 大球 backdrop，
  car 背景是展厅几何本身）。这也是反射源走
  `REFLECTIONSRC_ENVATLAS` 而非 HQ 版的原因（§1.7）。

### 1.2 atlas 布局：512² 内三套预过滤区

shader 侧 `envAtlas.js` 把 atlasSize 写死为 512（生成端
`generateAtlas` 默认 size 也是 512），每个 equirect 区
带 1px seam 内缩采样防串色。布局（像素坐标，生成端
`env-lighting.js` 与采样端 rect 逐一对齐核过）：

| 区 | 位置/尺寸 | 内容 | 生成参数 |
|---|---|---|---|
| shiny 链 | 对角线 512×256 → 256×128 → … → 16×8，共 6 级 | 未模糊的镜面环境 + 手工 mip 链（抗锯齿用） | 每级 1 sample 直接重投影 |
| roughness 链 | 左列 x=0，256×128 起逐级减半至 8×4，共 6 级（y=256 起向下堆） | GGX 预过滤的粗糙反射 | 1024 samples，specularPower 512→128→32→8→2→1 |
| ambient 区 | (128,384) 处 64×32 | Lambert 余弦加权的环境辐照度 | 2048 samples，lambert 分布 |

即一张纹理同时装下「锐反射 + 糊反射 + 漫反射环境光」
三档预过滤，运行时零预计算、每像素 2–3 次采样。
roughness 链与 ambient 区在同一行带相邻排布
（ambient x=128 起，恰接在第二级 roughness 区右侧），
空间利用是手工打包的，不是通用 mip 链。

### 1.3 RGBP 编码

atlas 是 RGBA8 纹理装 HDR：RGB 存颜色、A 存打包指数，
解码形如 `c = rgb × (8 − 7a)` 后平方（`decodeRGBP`）。
动态范围靠平方拉开，代价是暗部量化粗——对预过滤后
的低频环境光可接受。采样端按纹理 encoding 选解码
函数（`{ambientDecode}` / `{reflectionDecode}` 模板
槽），planar 纹理 hdr 时则走 linear 直通（§3.3）。

### 1.4 useSkybox 默认开，材质自带 env 整体替换场景 env

- `StandardMaterial.useSkybox` **默认 true**
  （`_defineFlag('useSkybox', true)`），`reflectivity`
  默认 1，`cubeMapProjection` 默认 `CUBEPROJ_NONE`，
  `gloss` 默认 0.25，`glossInvert` 默认 false。
  两例没有一处显式设 useSkybox——全靠默认接上全局 env。
- 反射源选择（`standard-material-options-builder.js`
  的 `_updateEnvOptions`，优先级从高到低）：
  planarReflectionMap > 材质 envAtlas+cubeMap（HQ）>
  材质 envAtlas > 材质 cubeMap > 材质 sphereMap >
  场景 envAtlas+skybox（HQ）> 场景 envAtlas >
  场景 skybox > 无。且 `useSceneEnv` 要求 useSkybox
  为真**且材质无任何自有 env**：材质一旦自带
  envAtlas/cubeMap/sphereMap，场景 env 对它整体失效
  （反射、ambient、折射全换），scene 的强度/旋转也
  不再作用于它。useSkybox=false 且无自有 env 时：
  无反射，ambient 退化为场景平坦 Ambient Color。
- ambient 源选择与反射源**分开判**：ambientSH >
  （材质 envAtlas 或 useSceneEnv 时的场景 envAtlas）>
  平坦色。正是这个分离判定使 planar 能只换反射、
  不动 ambient（§4）。

### 1.5 skyboxIntensity：一钮同时缩放 ambient + 镜面

- `scene.skyboxIntensity` 默认 1，经
  `processEnvironment(color) = color × skyboxIntensity`
  作用于**两路**：ambient chunk 与 reflectionEnv chunk
  的返回值都过它。但它只在材质实际使用场景 env 时
  编译进 shader（`usingSceneEnv` 标志决定
  `LIT_SKYBOX_INTENSITY`）；材质自有 env 不受此钮控制。
- welcome：0.25。影棚主光是双矩形 area softbox，
  env 只作低强度填充 + 材质反射底，压到 1/4 防洗掉
  暗色影棚的明暗分离。
- car：`ENV_INTENSITY = 2 × STUDIO_BRIGHTNESS(1.3)
  = 2.6`。展厅几何靠烘焙 emissive 贴图自亮（且其
  材质 ambient 被置黑，§1.6），env 主要打车，
  拉高到 2.6 让车从暗房间里跳出来。studio 调暗时
  skyboxIntensity 随 `studioLevel` 线性降到 0.26
  （2.6×0.1），与烘焙 emissive 的调暗同步——env
  强度在这里是「影棚灯光总闸」的一部分，不是静态值。
- 注意 planar 反射**不过 processEnvironment**：
  skyboxIntensity 不缩放 planar 路（§4）。

### 1.6 ambient 路：法线方向采 64×32 辐照区

`ambient.js` 的 ENVALATLAS 分支：以世界法线（经
skybox 旋转、x 轴翻转对齐 equirect 约定）转球面 UV，
采 ambient 区（rect = (128,384,64,32)/512），RGBP
解码 → processEnvironment → 进 `dDiffuseLight`。
随后 backend 做三步调制：乘 `(1 − specularity)`
（镜面拿走的能量不进漫反射）、乘材质 `ambient`
染色、乘 AO（`occludeDiffuse`）。最终
`albedo × dDiffuseLight` 进合成。

- 方向性是这条路的全部价值：朝上的面吃天光、
  朝下的面吃地面反光，物体「属于这个房间」靠它，
  平坦 Ambient Color 给不了。
- car 的展厅材质（Wall/Ceiling/Floor/PlatformTop/
  Panel）凡有 emissiveMap 者 `ambient = Color.BLACK`：
  烘焙光照已经含环境贡献，再吃 env ambient 就是
  双计。车材质不置黑，全额吃 2.6 强度的 env ambient。
  同一场景内 env ambient 的取舍是逐材质的。
- 盒投影**不作用于 ambient**（ambient chunk 只做
  cubeMapRotate，不做 cubeMapProject）：ambient 是
  方向辐照、无视差概念，投影修正只对镜面路有意义。

### 1.7 specular 路：roughness 选 atlas 区 + 手工 mip

`reflectionEnv.js` 的 calcReflection（gloss =
1 − roughness；glTF 材质 glossInvert=true 时 gloss
槽里存的本身就是 roughness、shader 内取反，car 例
给车灯材质赋值时注释明示此约定）：

1. 反射方向 `dReflDirW = normalize(−reflect(viewDir,
   worldNormal))`（reflDir chunk），经 cubeMapProject
   （NONE 时直通、BOX 时 §2 修正）+ x 翻转转球面 UV。
2. `level = saturate(1 − gloss) × 5`，即 roughness
   线性映射到 0–5 级；`ilevel = floor(level)`，
   小数部在相邻两级间 mix——roughness 连续变化时
   反射模糊度连续，无跳级。
3. `ilevel == 0`（近镜面）走 shiny 链：用 UV 的
   屏幕空间导数（dFdx/dFdy，并处理方位角接缝的
   不连续、取两组导数较小者）算手工 mip level，
   钳 0–5，在 shiny 链相邻两级间 mix。这是给
   高光反射的抗锯齿：远处/掠射时像素足迹大，
   自动采更糊的 shiny 级，防 env 高光闪烁。
4. `ilevel > 0` 走 roughness 链：采 ilevel 与
   ilevel+1 两级 GGX 预过滤区 mix（ilevel=0 时
   第二采样点也是 roughness 链第 1 级，与 shiny
   结果按 level 小数部混合，保证 gloss→1 时
   平滑过渡到锐反射）。
5. 解码 → processEnvironment（× skyboxIntensity）
   → `dReflection = vec4(color, reflectivity)`。

HQ 变体（`reflectionEnvHQ.js`）：场景同时有
envAtlas + skybox cubemap 时，锐反射改采真 cubemap
（硬件 mip），粗糙部分仍采 atlas，按 `min(level,1)`
混合。两例无 skybox cubemap，不走 HQ——锐反射上限
就是 atlas shiny 链的 512×256，这也是两例 env 反射
不追求像素级锐利、锐反射交给 planar/area light 的
原因之一。

合成端（litForwardBackend + combine）：addReflection
后 `dReflection.rgb ×= getFresnel(cosθ, gloss,
specularity)`（Schlick，F0 由 metalness 调制：
电介质约 0.04、金属取 albedo 色），再乘反射遮蔽
（AO 相关），combine 时 `+= dReflection.rgb ×
dReflection.a`（a 即 reflectivity）。clearcoat 是
独立一瓣：`addReflectionCC` 用 clearcoat 法线/ gloss
调**同一个 calcReflection**——即反射源（env/planar/
cube）对主瓣与清漆瓣一致，welcome 立方体
clearCoat 0.6 / clearCoatGloss 0.9 的清漆反射走的
就是 envAtlas shiny 区。

## 2. car 的 CUBEPROJ_BOX 盒投影

- 设置：展厅与车**全部材质**逐个设
  `cubeMapProjection = CUBEPROJ_BOX` +
  `cubeMapProjectionBox = BoundingBox(center
  (0,2.5,0), halfExtents (9,2.5,11))`，即房间的
  世界 AABB（x ±9、y 0–5、z ±11）。env atlas 是
  从该盒中心（0,2.5,0）捕获的，盒与捕获点严格对应。
- 算法（cubeMapProject chunk，语义）：反射射线从
  表面点出发与 AABB 求交，取最近交点，
  新采样方向 = 交点 − 盒中心，归一化后采 env。
  无投影时方向只由法线/视线决定（环境在无穷远），
  车身不同位置反射的墙面/面板位置全错位；盒投影后
  反射中的发光面板落在它真实所在的墙面上，
  车漆反射与房间几何对齐——example 注释原话即
  「reflections of its lights are where the lights are」。
- 只修正镜面（含折射）方向，不修正 ambient（§1.6）；
  地板/展台虽也设了盒投影，但其镜面路被 planar
  替换（§3），盒投影对它们实际不生效，属全材质
  统一设置的副产品。
- 局限：单 AABB、轴对齐、捕获点固定盒中心；
  盒外表面点/非盒形房间会失真。它是视差近似，
  不是真反射——车身映不出自己、映不出展台，
  那些靠 planar（地面）与 area light 高光补。

welcome 不用盒投影：影棚无明确房间盒、env 强度
只有 0.25 且主要作填充，无穷远假设的误差不可见，
锐反射全由 planar 地板 + softbox 高光承担。

## 3. 地板 planarReflectionMap + Matrix

### 3.1 接线形态（两例同构）

| 项 | welcome | car |
|---|---|---|
| 反射平面 | y=0（planePoint 原点、normal +Y） | y=0.12 展台面（PLATFORM_HEIGHT）；周围地板共用同一反射 |
| 反射相机 | Entity + camera（layers=[World]，priority −1 先于主相机渲染）+ PlanarRenderer script | 同左 |
| script 属性 | sceneCameraEntity=主相机、scale 1、mipmaps true、hdr true | 同左（scale 1 注释：锐反射不像素化） |
| 地板层 | 新建 Layer 'Floor' 插入 layers[1]；地板 render.layers=[Floor] | 同左；Floor 与 PlatformTop 两实体进 Floor 层 |
| 主相机层 | [World, Floor, UI] | 同左 |
| 地板材质 | diffuse #263034、metalness 0、gloss 0.93 | diffuse (0.5,0.5,0.52)、metalness 地板 0.7 / 展台 0.85（gloss 取 glTF 原值，未改） |
| 每帧赋值 | update 末尾：frameUpdate() → floorMaterial.planarReflectionMap/Matrix → update() | 同左，两个 reflectiveMaterials 逐个赋同一纹理+矩阵 |

要点拆解：

- **镜像相机**：PlanarRenderer 按平面镜像主相机
  位姿（脚本内部实现未逐行核，见 §7），反射相机
  priority −1 保证每帧先于主相机把 World 层渲进
  反射纹理；主相机随后正常渲染，地板材质采样
  该纹理。场景因此每帧渲两遍，scale 是降分辨率
  的成本钮，两例都取 1（全分辨率）保锐反射质量。
- **floor layer 排除自身**：地板/展台只在 Floor 层，
  反射相机只渲 World 层，地板不进自己的反射
  （否则自反射/反馈）；主相机含 Floor 层正常看见
  地板。welcome 的 backdrop 大球、立方、softbox
  发光面都在 World 层，故都进反射；地板 castShadows
  =false 只收影。car 的车、墙、条灯发光面在 World
  层进反射，地板与展台互不进反射（展台映不出
  地板、地板映不出展台，是同层排除的已知取舍）。
  灯光侧 welcome softbox 与 car 大灯的 layers 含
  Floor 层，保证地板在主帧被照亮/有高光。
- **每帧 frameUpdate 赋材质**：update 回调末尾、
  主相机本帧移动之后调用 `planarRenderer.frameUpdate()`
  （同步镜像相机 + 返回纹理），把纹理赋
  `planarReflectionMap`、把 `viewProjectionMatrix`
  赋 `planarReflectionMatrix`，再 `material.update()`。
  每帧重赋而非只赋一次：矩阵逐帧变，纹理对象在
  resize 等情况下也可能换。car 两个材质共享同一
  纹理与矩阵（同一平面、同一反射相机），成本一份。

### 3.2 shader 采样：投影采样 + roughness 选 mip

`reflectionPlanar.js` 的 calcReflection 与 env 版
同签名（reflDir, gloss），backend 无感知替换：

1. 取表面世界点沿反射方向偏移 0.2 的点
   （`worldPosition + reflDir × 0.2`），用
   planarReflectionMatrix 投影到反射纹理 UV。
   平面上的点投影回自身像素；法线被法线贴图/倒角
   倾斜时采样点偏移，反射随之扭曲——湿地面/波纹
   效果由此而来，两例地板无法线贴图，反射是
   几何精确的镜像。
2. `lod = min((1 − gloss) × log2(纹理宽), maxLevel)`，
   maxLevel 为纹理最大 mip 级（无 mipmaps 时为 0）。
   gloss 越低采越小 mip、反射越糊。welcome 地板
   gloss 0.93：854 宽时 lod ≈ 0.07×9.7 ≈ 0.68，
   轻微模糊的锐反射，与「暗色光泽地板」定位一致。
3. level 0 双线性直采保镜面锐利；level ≥1 用
   **bicubic B-spline**（4 次双线性 tap 拼三次
   权重）采该级，避免小 mip 放大时的 texel 块感；
   lod 小数部在相邻两级间 mix。粗糙地板的模糊
   质量靠 mip 生成 + bicubic 两段共同保证。
4. 返回值**不过 processEnvironment**、不乘
   skyboxIntensity；随后与 env 路共用同一
   Fresnel × specularity × reflectivity 合成。
   welcome 地板是电介质（metalness 0）：F0≈0.04，
   正视反射弱、掠射趋近全反射，且反射不被 diffuse
   色染色；car 地板/展台金属度 0.7/0.85：
   F0 混入 0.5 灰 diffuse、正视也有明显反射，
   注释明说「mostly metallic, so the reflection
   shows clearly, and not only at grazing angles」，
   diffuse 本身只吃大灯光（烘焙光在 emissive 里）。

### 3.3 HDR + mip 的分工

- `hdr:true`：反射纹理存线性 HDR（官方文档：
  亮光源在反射中与场景同亮，tonemap 由主相机
  统一做一次）。welcome 注释同义：「reflection is
  tone mapped once, with the scene」。若非 HDR，
  反射先被 tonemap/量化再进主帧二次 tonemap，
  软盒/条灯倒影会发灰、丢 bloom 亮度。
- `mipmaps:true`：为粗糙模糊备 mip 链，官方文档
  称脚本以 Gaussian 滤波生成（`mipmapFilter:'box'`
  为廉价选项），相机移动时模糊反射保持平滑；
  材质侧以 `planarReflectionMipmaps` uniform
  （由纹理 mipmaps 标志在 update 时写入）决定
  shader 是否允许 lod>0。
- 成本：全分辨率场景重渲 + mip 生成 + 每地板像素
  1–8 次采样。两例都全开，属展示例的画质优先
  取舍；降 scale 是第一成本钮，代价是锐反射像素化。

## 4. planar 与 env 的关系（核心）

1. **planar 只替换镜面反射一路**。反射源优先级中
   planar 最高（§1.4），一旦材质有 planarReflectionMap，
   其 calcReflection 换成 planar 版，env 的镜面路
   对该材质完全关闭（不是叠加、不是混合）；
   clearcoat/sheen 瓣同源替换（共用 calcReflection）。
2. **ambient 保留 env**。ambient 源独立判定：
   地板材质无自有 env、useSkybox 默认开 →
   ambient 仍采场景 envAtlas 的 64×32 区，
   且 `usingSceneEnv` 因 ambient 仍为真，
   skyboxIntensity 继续作用于这条 ambient 路。
   引擎 options builder 注释与材质 API 文档均
   明示此例外（「a planar reflection replacing only
   the reflections, while the environment still
   provides the ambient lighting」）。
   例外中的例外：car 地板/展台 ambient 被置黑
   （烘焙光防双计），其 ambient 路实际为零，
   只剩 planar 反射 + emissive 烘焙 + 大灯 diffuse；
   welcome 地板 ambient 正常吃 0.25 强度 env，
   给暗地板一个带方向的环境底色。
3. **强度标尺不同源**。env 两路被 skyboxIntensity
   统一缩放；planar 路亮度来自被镜像渲染的场景
   本身（灯光/emissive 的真实 HDR 值），不被
   skyboxIntensity 缩放。调暗 studio 时 car 的
   env ambient/车反射随 skyboxIntensity 降，
   地板 planar 反射随场景 emissive/灯光调暗
   自然变暗——两条路在「调暗」语义下殊途同归，
   靠的是场景内容本身同步调暗，不是同一个钮。
4. **折射是 planar 的盲区**：planar 纹理只有镜像
   场景、无环境信息，材质有 planar 时折射被迫走
   dynamic refraction（场景颜色）或关闭
   （options builder 明示，car 玻璃
   useDynamicRefraction=false 且无 planar，
   走 env 折射路的配置与此相关）。
5. 分工总结：env 回答「房间的光从哪来、什么颜色」
   （ambient + 粗糙反射 + 盒投影对齐），planar
   回答「地板上站着什么」（逐帧真镜像）。缺 env
   则物体无环境归属感、粗糙面发死；缺 planar
   则地板映不出物体、接触点无倒影接地。两例的
   画面说服力是两路叠出来的，单路都达不到。

## 5. 两例参数对照（反射相关）

| 项 | welcome | car-showcase |
|---|---|---|
| envAtlas 资产 | studio-env-atlas（预过滤影棚） | car-showroom-env-atlas（空展厅、中心捕获、无条灯） |
| skyboxIntensity | 0.25 静态 | 2.6，调暗至 0.26 |
| 盒投影 | 无 | 全材质，盒 (0,2.5,0)±(9,2.5,11) |
| env ambient 取舍 | 全材质正常吃 | 展厅烘焙材质 ambient 置黑，车全额吃 |
| planar 平面 | y=0 | y=0.12（展台面，地板共用） |
| planar 材质 | 1 个：电介质 gloss 0.93 | 2 个：金属 0.7/0.85 |
| planar 配置 | scale 1 / mipmaps / hdr | 同左 |
| 锐反射主力 | planar 地板 + softbox area 高光 | planar 地板/展台 + 条灯 area 高光 + 盒投影 env |
| 背景 | 雾 + backdrop 球（env 不可见） | 展厅几何（env 不可见） |

## 6. humanoc 对应与残余

现状（docs/FAST_PIPELINE.md §7、FAST_CAR_PAINT.md §4、
PLAYCANVAS_EVAL.md）：

- **bob traced（唯一验收）**：welcome/car 地面反射
  以 traced 金属地面真反射代偿 planar，env 以 area
  灯阵代偿——物理上成立，但与上游的能量分配不同
  （上游 welcome 地板是电介质 Fresnel 反射 + env
  ambient 底，traced 代偿是金属反射），相似度台账
  按此登记，不冒充同机制。
- **fast planar 已落（线3）**：镜像几何半分辨率重渲
  + mask + composite，与上游「镜像相机全分辨率重渲
  + 材质内投影采样」语义等价、形态不同。已知差异
  逐项登记：半分辨率（上游 scale 1）、5-tap roughness
  blur（上游 mip 链 + bicubic）、gamma 呈现空间混合
  （上游 HDR 线性 + tonemap 一次）、mask mutation
  绘制（上游 floor layer 排除）、strength 2.0 /
  cap 0.85 呈现校准（上游 Fresnel × reflectivity=1
  无额外强度钮）。**特别登记一处口径差**：humanoc
  welcome 包地板为 metallic 0.9 / roughness 0.06，
  上游原版是 metalness 0 / gloss 0.93 的电介质；
  fast 的 strength 校准建立在金属 F0 上，若包面
  改回电介质口径，Fresnel 曲线与校准常数须重测，
  不能直接沿用。
- **envAtlas / 盒投影未落**：fast 路径无 env IBL
  （FAST_CAR_PAINT 残余明示 box-projected env
  反射未落、env IBL 缺失是墙亮度差大头）。按本文
  拆解，落地顺序建议：先 ambient 路（64×32 区
  方向辐照，收益覆盖所有粗糙面）→ roughness 链
  镜面路（level=(1−gloss)×5 选区）→ 盒投影
  （仅 car 类室内场景需要）→ shiny 手工 mip
  （抗闪，最后）。资产侧：上游 atlas PNG 不入仓、
  不直接用（许可虽 MIT，仍按只分析不抄资产口径）；
  自有 env 需由 bob/自有渲染生成等价预过滤 atlas
  或等价方向辐照数据，生成管线未立项，登记残余。
- **planar 升级项**（按上游形态对齐）：HDR 线性
  composite（待 package 线性 MRT）、mip+bicubic
  替代 5-tap、floor layer 式排除替代 mask、
  car 双材质共用一份反射（现 fast 为单平面组
  合并、逐 slab 材质差登记残余）、oblique clip
  平面（现无，平面下几何会漏入反射）。
- 以上均为 fast 画质项：bob traced 仍是唯一验收
  真相，fast 帧永不进 preview/台账/verify。

## 7. 残余与未验项

- `scripts/esm/planar-renderer.mjs` 未在本地树内：
  镜像相机位姿推导、oblique near clip 有无、
  Gaussian mip 生成、TAA jitter 跟随（官方文档
  有述）均未逐行核源码；本文 planar 内部描述
  限于 example 用法 + 引擎材质/shader 契约 +
  官方文档三方一致的部分。
- 两张 env atlas PNG 的实际内容/分辨率未验
  （不抄资产口径下未下载比对）；512² 布局结论
  来自生成端与采样端代码对齐，非资产实测。
- car 地板/展台 gloss 取 glTF 原值，本文未读
  glTF 材质数值，故其 planar lod 具体值未登记；
  metalness 0.7/0.85 与 diffuse 为 example 明示值。
- WGSL chunk 与 GLSL 同构为目录级观察，未逐行
  对拍；anisotropy 反射（reflDirAniso）、sheen
  反射、sphereMap/cubeMap 单源路不在两例面内，
  本文只登记其在优先级链中的位置。
