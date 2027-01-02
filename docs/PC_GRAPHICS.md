# PC_GRAPHICS — PlayCanvas platform/graphics 底层面（线2）

分支 `playcanvas`，crate `crates/hb_pc_graphics/`。
参考：`~/workspace/refs/playcanvas/src/platform/graphics`
与 scene shader chunk body 的
`src/scene/shader-lib/glsl/`（PlayCanvas MIT，只读参考；
抽象面语义转写、代码重写，GLSL chunk body 逐字转写并
逐条注源）。

## 定位与诚实口径

本 crate 是 PlayCanvas graphics **抽象面**：接口 + 状态机。
真 GPU 执行在 `hb_gpu`（native Vulkan、独立二进制、extern 隔离，
见 `tools/gpu_build.ml`），**尚未接线**。因此：

- 唯一后端是 `BackendKind::Null`：校验、记录、不执行。
  `BackendKind::VulkanHbGpu` 构造 device 直接 loud blocked。
- `draw()` 校验后记录 `DrawRecord { executed: false }`；
  `submit()` / present / 纹理上传 / mip 生成
  全部是带 `blocked=true` 的 loud error，绝不冒充成功。
- **shader 编译已真接（2027-01-01 线8）**：本 crate 依赖
  `hb_pc_spirv`（core/std only、无环），`Shader.compile()`
  把存下的确切源码逐 stage 过 contract 门
  （`AssembledShader` + `ShaderCompileUnit::try_lower`，
  唯一 `LoweredFromAssembly` 构造点）真 lowering +
  结构校验，编译单元存回 Shader 本体。
  `Shader.ready=true` **仅**表示「这份确切源码经 GLSL
  子集前端编译成 SPIR-V」，不表示 GPU 执行或 pipeline
  link；子集外构造 loud blocked
  点名（`ready=false, compile_blocked=true, failed=false`，
  已降的 stage 存着但程序不 ready）、无效源码
  `failed=true`、WGSL/transform-feedback loud blocked。
  `truth_guard()`/`is_ready()` 从存下源码 hash + 编译单元
  重算，伪造 ready loud。`device.compile_shader(id)` 同门；
  注册本身不 ready。`compile_lit_program` 同步真接返回
  编译好的 Shader（lit default 变体 + caller frontend 整降，
  VS 580 / FS 3031 words 钉住）。**standard frontend 已接
  lit assembly（2027-01-01 线1）**：`standard_frontend.rt`
  按 standard.js（prepareFragmentDefines + _addMapDefines +
  createShaderDefinition map 门控）算 STD_* fragment defines
  进 `LitAssemblyOptions.frontend_defines`，并把真
  stdDeclarationPS/stdFrontEndPS body 以 #include 接进
  frontend_decl/frontend_code（上游直传 body，include 展开
  同 body 且进 plan 闭包清单）；rich 变体（clearcoat/sheen/
  iridescence/metalness/anisotropy/normals/heights/ao/ssao/
  skin + spot shadow cookie + omni）原卡 frontend 声明的
  `dAnisotropy` 已闭合、整程序真装配，下一个具名卡点是
  device header 宏 `SHADOWMAP_ACCEPT`（PCF shadow sampling
  chunk，device header 不在 lit include 闭包，见残余）；
  同 rich 形去掉两个 device-header 宏消费方（shadow cookie
  灯 + ssao 的 texture2DLod）后整降 ready，VS 2525 /
  FS 13235 words 钉住。clustered/refraction 变体仍在点名
  缺口 loud blocked（TEXTURE_ACCEPT / getGrabScreenPos，
  同 device header 族）。hb_gpu lit gate 的 rich 变体仍是
  caller frontend 形，切 standard frontend + 登记
  SHADOWMAP_ACCEPT verdict 属 hb_gpu 线文件、本线未动，
  rich words 的 SwiftShader vkCreateShaderModule 真加载
  待该 gate 注册后做。
- buffer `unlock()` 校验 PlayCanvas range 规则并记录
  `UploadRecord { executed: false }`，字节只在 CPU storage。
- RenderTarget `initialized` 只表示描述符校验通过，不是
  GPU framebuffer 已建。
- bob traced 仍是唯一验收真相；本 crate 不产出验收证据、
  不进 preview、不进相似度台账。

blocked 清单单一数据源：`backend.rt` 的 `BLOCKED_ITEMS`（10 项），
每项写明 reason 与 next_step。离开清单的条件是真执行路径 +
负向探针齐备，不许改名出清。

## shader 编译路径实测（2026-12-31，线5）

条件预处理（#if/#ifdef/#define/count include）此前已落地
（`preprocessor.rt`/`preprocessor_eval.rt` + 48 项探针），
残余是 shader 编译本身。本机路径逐条实测（复跑：
`ocaml tools/pc_glsl_probe.ml`，注册表单一数据源
`backend.rt` 的 `COMPILE_PATHS`，自测 9 项钉住注册表）：

| 路径 | 实测 | 结论 |
|---|---|---|
| glslangValidator / glslc / spirv-val | PATH 无 | GLSL→SPIR-V 路由缺失；装不装是工具链决定，不臆测 |
| tint / naga | PATH 无 | WGSL→SPIR-V 无路径，WGSL chunk 仍是文本 |
| SwiftShader Vulkan ICD（`/opt/meta-chromium/vk_swiftshader_icd.json`） | 在 | 只执行 SPIR-V（hb_gpu 手写 SPIR-V 已在跑），不编译 GLSL |
| Chromium ANGLE `libEGL.so`/`libGLESv2.so` | 在但 dlopen 无 `eglInitialize`/`glCompileShader` 导出 | Chromium 内部构建，不可作独立 GLSL 编译器链接 |
| **Mesa GLX GLES（llvmpipe + Xvfb）** | **真编译**：OpenGL ES 3.2 Mesa 25.2.8-0ubuntu0.24.04.5、llvmpipe (LLVM 20.1.2)、GLSL ES 3.20；vertex + fragment GLSL ES 3.00（PlayCanvas 形：`vertex_position`/matrix uniform/gamma 形 fragment）`GL_COMPILE_STATUS=1`，坏 fragment 被拒并出驱动日志（负向探针） | 唯一可用路径，但只是**校验 oracle** |

Mesa 路径的边界（不冒充接通）：编译目标是 GL context、
不产 SPIR-V，喂不了 hb_gpu Vulkan 面；需 Xvfb + cc 生成
harness（`tools/pc_glsl_probe.ml` 把 harness 生成到
gitignored 的 `build/pc-glsl-probe/`，仓内无 .c 文件；
`--vert/--frag` 可喂预处理装配出的真源码）；extern 隔离
（foreign 声明只许 hb_gpu）使它进不了本 crate；compute
stage 未探。**后续（2027-01-01 线8）**：仓内
`hb_pc_spirv` 子集前端已真接 `Shader.compile()`（见上
「定位与诚实口径」），`Shader.ready` 由它背书、范围限
子集源码；Mesa oracle 仍不背书 ready，BLOCKED_ITEMS 的
shader 项改为「子集外完整 GLSL / WGSL」继续在册。
探针退出码：0 编译+负向拒绝、3 BLOCKED
（cc/Xvfb/Mesa 缺失大声）、1 verdict 不符。bob traced
仍是唯一验收真相，探针帧/编译结果不进 preview。

## 模块面

| 模块 | PlayCanvas 源 | 落地内容 |
|---|---|---|
| `constants.rt` | constants.js | ADDRESS/BLENDMODE/BLENDEQUATION/BUFFER/CULLFACE/FRONTFACE/FILTER/FUNC/INDEXFORMAT/PRIMITIVE/STENCILOP/TYPE 枚举（数值码 1:1）、CLEARFLAG/BUFFERUSAGE/CUBEFACE/TEXTURELOCK/TEXHINT 位标志、TEXTURETYPE/DIMENSION/PROJECTION、SHADERLANGUAGE、MIPMAPFILTER、RENDERTARGET_ORIGIN、DEPTHRESOLVE 字符串词汇、SEMANTIC 清单、SHADERSTAGE 位标志、SAMPLETYPE、BINDGROUP 0..3 + 名、default slot/unused uniform/scene map uniform 名 |
| `pixel_format.rt` | constants.js + texture-utils.js | PIXELFORMAT 清单 72 格式（码 57–60 上游不存在，loud）、size/blockSize/sRGB/整数/深度/MSAA 标志、linear↔gamma 配对、calcLevelDimension/calcMipLevelsCount/calcLevelGpuSize/calcGpuSize（含 PVRTC 2bpp 半宽） |
| `state.rt` | blend-state.js / blend-state-utils.js / depth-state.js / stencil-parameters.js | BlendState/DepthState/StencilParameters 默认值与预设、上游 attachment0 packed 位布局（op/factor/write/blend shift 1:1）、per-attachment overrides（1..7、all-zero 源 loud、override-of-override loud、get/clear）、single-attachment 写掩码（dual-source 多附件 loud）、DepthState test 开关与 reverse-Z、stencil pipeline key 排除 ref（equals 含 ref）、字段级 equals |
| `vertex_format.rt` | vertex-format.js | interleaved（元素 4 字节向上取整 stride/offset）与 non-interleaved（vertexCount 平面布局）两种布局、uv_mask、has_color/has_tangents、batching/rendering hash 字符串、默认 instancing 格式（ATTR11/12/14/15） |
| `buffer.rt` | vertex-buffer.js / index-buffer.js | CPU storage、lock/unlock range 校验（4 字节对齐、partial 规则、零长 no-op、首传全量标记）、setData 定长、IndexBuffer writeData/readData 小端编解码、lose/restore context、destroy 后 loud |
| `texture.rt` | texture.js | 构造默认值（4×4 RGBA8、mipmaps 开、min LINEAR_MIPMAP_LINEAR、mag LINEAR、address REPEAT×3、anisotropy 1、compareFunc LESS）、srgb 格式转换、整数格式强制 NEAREST、MSAA 纹理规则（1-or-max samples、单 mip、格式能力）、numLevels 计算、gpu_size 记账、resize、sampler setter dirty 标记 |
| `render_target.rt` | render-target.js | 附件尺寸一致性、depth/stencil 由 depth buffer 格式推导、samples clamp（1-or-max）、autoResolve/depthResolveMode=MIN、origin/flipY 默认（WebGL top / WebGPU bottom）、mipLevel 尺寸、init 只一次 |
| `shader.rt` | shader.js / shader-definition-utils.js | 定义校验（compute 与 graphics 互斥、空源码 loud）、GLSL attribute 提取（已知名字→semantic、未知→ATTR0..15、跳过 `#` 行）、label、源码存留 + `compile()` 过 hb_pc_spirv contract 门真 lowering（ready 范围限确切子集源码、子集外 blocked 点名、无效 failed、WGSL/XFB blocked、部分降存单元不 ready、truth_guard 抓伪造、context loss 丢编译产物 restore 重编、compiled_words 供 hb_gpu 消费） |
| `device.rt` | graphics-device.js | initOptions 默认值、保守 caps、render-state cache（initializeRenderState 默认 CULLFACE_BACK/DepthState() 与 setDrawStates 默认 NOBLEND/NODEPTH/CULLFACE_NONE 两套都转写）、资源注册表 + VRAM 记账、绑定状态、frame 计数、draw 校验+记录、uniform 命名值存储、context lost/restore 全资源传播、destroy |
| `uniform.rt` | uniform-buffer-format.js / uniform-buffer.js / scope-id.js / scope-space.js / versioned-object.js | UNIFORMTYPE 清单 50 码（GLSL 名/分量数/storage 家族）、UniformFormat（array update type、mat2/mat3 数组 loud）、std140 布局（vec3 按 vec4 对齐、数组 vec4 stride、byteSize 16 对齐）+ packUniforms 排序、UniformBuffer CPU storage typed 写（mat2/mat3 列 padding、bool 存 int32、家族/长度 loud）、ScopeSpace resolve/revision/removeValue、update_from_scope 写 CPU 后 upload loud blocked 计数 |
| `bind_group.rt` | bind-group-format.js / bind-group.js / view-bind-group-format.js | BindFormat 四类（uniform/storage buffer、texture、storage texture）、visibility 校验、vertex storage 只读规则、multisampled 强制无 sampler + float→unfilterable、substitute white（uSceneDepthMap）/pink、slot 顺序分配（texture+sampler 占 2）、上游 key 形态、BindGroup 赋值/dirty（同值不脏、generation 变化脏、container 变化脏）、scope update 缺纹理 substitute 记录/缺 storage loud、commit 记录 executed=false、view format 排序 + key 缓存 |
| `shader_chunks.rt` | shader-chunk-collection.js / shader-chunks/*.js / scene/shader-lib/glsl/collections/ | 16 个 built-in collection 清单（4 个 device header + shaderChunksGLSL 159 名 + composeChunksGLSL 10 上游名与本地 composeBloomPS 键 + shadowChunksGLSL 8 名 + areaLightChunksGLSL 2 名 + particleChunksGLSL 41 名 + gsplatChunksGLSL 25 名 + shaderChunksWGSL 162 名 + composeChunksWGSL 10 上游名与本地 composeBloomPS 键 + shadowChunksWGSL 8 名 + areaLightChunksWGSL 2 名 + particleChunksWGSL 41 名 + gsplatChunksWGSL 26 名）、已转写名 get/include 返回真 body、未转写 loud blocked（不返回空串）、自定义 chunk 注册（重复 loud、填未转写 seeded 名允许）、merge_under 优先级（own include 胜）、#include 递归展开吃真 body（cycle/unknown loud；count 形 `"name, COUNT_DEFINE"` 在 expand_includes 入口 loud 指 preprocess）、set_chunk 覆盖安装（上游 Map.set）、preprocess 装配入口（defines code 前置 + 条件求值，seeded 未转写名 loud blocked、缺名 loud unknown）、conditional directive 检测、`transcribed_body`（scene GLSL 名作用域）/ `transcribed_body_in`（collection 作用域）/ `chunk_body_ledger` / `wgsl_chunk_body_ledger` / `device_header_ledger` / `feature_chunk_body_ledger` / `particle_chunk_body_ledger` / `gsplat_chunk_body_ledger` 台账；feature body 只在自身 collection 作用域解析，跨作用域 None loud |
| `preprocessor.rt` / `preprocessor_eval.rt` | core/preprocessor.js + shader-definition-utils.js getDefinesCode | Preprocessor.run 语义转写：#define/#undef/#ifdef/#ifndef/#if/#elif/#else/#endif/#extension 条件求值、count include（`{i}` 索引替换）、{NAME} 注入 define、整数 define 数组尺寸替换、注释剥离（`://` 保留）、空行折叠、stripDefines/stripUnusedColorAttachments；表达式求值含上游怪癖（define 值字符串比较 `"10" < "2"`、defined()/!defined()、&&/||/括号、数值/布尔字面量、+/- loud）；defines_code（caps + defines 两段） |
| `runtime_chunks.rt` | scene/shader-lib/programs/lit-shader.js + constants.js primitiveGlslToWgslTypeMap | 运行时生成 chunk：varyings_code（GLSL `varying type name;` / WGSL `varying name: type;` + VARYING_ define，重复/非法名/WGSL 无映射类型 loud）、install_lit_runtime_chunks 把 varyingsVS/varyingsPS/frontendDeclPS/frontendCodePS/lightBufferDefinesPS 以覆盖语义装入 collection（frontend 缺省空串是真 chunk；lightBufferDefinesPS 按 scene/lighting/lights-buffer.js 的 TextureIndexFloat+enums 逐字生成、双语同 body）；litShadowMainPS 非运行时 chunk（shadow feature collection 静态 body，lit 组装已 merge 五套 lit feature collection，shadow pass 真装配） |
| `lit_options.rt` / `lit_assembly.rt` | scene/shader-lib/programs/lit-shader.js + scene/constants.js 名表 | lit 程序组装计划面：LitAssemblyOptions（pass/灯/clustered/env/specular/refraction/clearcoat/uv/skin/morph/frontend/用户 chunk override，枚举名 X-macro 表校验 loud）→ plan_lit_program（lighting/reflections/needsNormal 推导、v/f defines、varyings、attributes、litMainVS/PS 静态 #include 闭包有序 chunk 清单 + missing_chunks 点名）→ assemble_lit_program（scene collection + 五套 lit feature collection（shadow/directional/local/directional-pcss/area-light，app-base 默认 installFeatures 集 post-order merge_under，plan.feature_collections 登记）+ runtime chunk + preprocessor 真装配完整 VS/PS 文本，executed=false/validated=false/compile_blocked=true 为装配时标志；clustered cookies/shadows/area/shapes/dynamic、AREA_LIGHTS、PCSS directional/local define 补齐，shadow type/kind 名表校验、默认 PCF3_32F/PCF3；particle/gsplat chunk 不进 lit merge、include 仍 loud 点名，WGSL 静态闭包 missing cookiePS 如实登记）；compile_lit_program 真接 Shader.compile 返回编译好的 Shader（default 变体整降 ready、WGSL/子集外 loud blocked）；validate_shader_text 外部校验仍 loud blocked（naga/tint/wgpu/glslangValidator/spirv-val/cargo/rustc 2026-12-31 `command -v` 实测全缺失，VALIDATOR_CANDIDATES 登记；仓内结构校验在 lowering 内做，不冒充 spirv-val） |
| `standard_frontend.rt` | scene/shader-lib/programs/standard.js | standard material frontend 装配面（线1）：StandardFrontendOptions/StandardMapOptions（27 map 属性 X-macro 表 prop/caps/chunk）→ standard_frontend_defines（prepareFragmentDefines：STD_LIGHTMAP/HEIGHT_MAP/PARALLAX/SPECULAR_COLOR+CONSTANT/AO/OPACITY_DITHER（forward 用 opacityDither、非 forward 用 opacityShadowDither）；_addMapDefines：STD_*_TEXTURE/UV/CHANNEL/NAME/ALLOCATE/DECODE（aaa 通道 passThrough）/VERTEX/DETAILMODE/CONSTANT/INVERT，sampler identifier 别名共享首个 sampler 不重复 ALLOCATE、caller sampler_name 恒 ALLOCATE，uv 表达式 nine-sliced/vUv/vUV_id + 非 height map 的 dUvOffset）→ apply_standard_frontend（frontend_decl/code 接 stdDeclarationPS/stdFrontEndPS 真 body、frontend_defines 进 plan f_defines（scene 后 program 前、program 胜）、lightingUv 按 normal/clearCoatNormal/height 优先无 parallax offset 推导）；map 门控逐条对 createShaderDefinition（forward 全表、非 forward 只 opacity）；builder tint 默认 gloss/ior/refraction/thickness/iridescence 开、metalness/specularityFactor 关；material 侧选项推导（options-builder）不在本模块、caller 供 map 存在/channel/uv/identifier；未知 prop/重复/坏 channel/parallax 名 loud。lit_options 同步补 opacity_shadow_dither（上游 lit options 字段）与 frontend_defines 面，prepass STD_OPACITY_DITHER 改 shadow 模式、LIT_DITHER_ID varying 非 forward 亦 gate |
| `chunk_bodies_wgsl_common_frag.rt` / `chunk_bodies_wgsl_common_vert.rt` / `chunk_bodies_wgsl_post.rt` | scene/shader-lib/wgsl/chunks/{common,skybox} + render-pass compose + extras bloom wgsl | WGSL 真 body 53 条（common frag 18 + common vert/compute/skybox 15 + tonemapping/compose/bloom 20，含 compose 空钩子 4） |
| `chunk_bodies_wgsl_lit_*.rt`（lighting_terms/reflection/clustered/lighting/pass） | scene/shader-lib/wgsl/chunks/lit | WGSL lit 真 body 78 条（lighting terms 27 + reflection 20 + clustered 3 与 litUser 空钩子 8 + lighting 5 + pass/vert/uv 15） |
| `chunk_bodies_wgsl_standard_surface.rt` / `chunk_bodies_wgsl_standard_frontend.rt` / `chunk_bodies_wgsl_internal.rt` | scene/shader-lib/wgsl/chunks/{standard,internal,lightmapper} | WGSL 真 body 42 条（standard surface 26 + standard frontend 5 + internal/lightmapper 11），scene WGSL 台账清零 |
| `chunk_bodies_device.rt` | platform/graphics/shader-chunks/{vert,frag,compute} | device header 真 body 14 条（webgl/webgpu GLSL + webgpu WGSL + compute WGSL，(collection,name,body) 三元组防同名串扰） |
| `chunk_bodies_fog_env.rt` | scene/shader-lib/glsl/chunks/{common,lit,skybox}（MIT） | fog/env/planar 等反射/skybox 真 GLSL body 16 个，逐字转写、每条注上游源文件 |
| `chunk_bodies_post.rt` | 同上 common/tonemapping + render-pass/compose + extras/effects/bloom/glsl | gamma/encode/decode/tonemapping×9/screenDepth/compose/bloom 真 body 23 个 + compose 空钩子 4 个 |
| `chunk_bodies_transform.rt` | 同上 common/vert + lit/vert | transform/normal/uv/skin 真 body 16 个 |
| `chunk_bodies_lighting.rt` | 同上 lit/frag | lighting 真 body 27 个 + litUser 空钩子 8 个 |
| `chunk_bodies_standard.rt` | 同上 standard/frag + common/frag + lit/frag（debug/iridescenceDiffraction）+ internal（immediateLine） | 残余 76 前半：standard 前端真 body 23 个（alphaTest/anisotropy/ao/clearCoat×3/clipPlanes/debug×2/detailModes/diffuse/diffuseTransmission×2/emissive/flatNormal/gloss/immediateLine×2/iridescence×3/ior/lightmap） |
| `chunk_bodies_clustered.rt` | 同上 lit/frag + lightmapper/frag + internal（cookie-blit） | 残余 76 前半：clustered/cookie/bake/nine-sliced 真 body 11 个（bake×2/baseNineSliced×2/clustered×3/cookieBlit×3/cookie） |
| `chunk_bodies_light_function.rt` | 同上 lit/frag/lighting + lit/frag/pass-forward | 残余 76 前半：lightFunctionLight/Shadow（{i} 模板体）+ lightmapAdd + litForwardBackend 真 body 4 个 |
| `chunk_bodies_lit_main.rt` | 同上 lit/frag + lit/vert + standard/frag（litShader） | 残余 76 后半：litForwardDeclaration/Main/PostCode/PreCode、litMainPS/VS、litOtherMain、litShaderArgs/Core、outline×2、output、reflectionSheen、refractionCube/Dynamic、startNineSliced×2 真 body 17 个 |
| `chunk_bodies_standard_surface.rt` | 同上 standard/frag | 残余 76 后半：metalness/normalMap/opacity/opacityDither/sheen/sheenGloss/parallax/specular/specularityFactor/thickness/transmission 真 body 11 个 |
| `chunk_bodies_std_frontend.rt` | 同上 standard/frag | 残余 76 后半：stdDeclaration/stdFrontEnd 真 body 2 个 |
| `chunk_bodies_internal.rt` | 同上 internal + common | 残余 76 后半：morphPS/VS、msdfPS/VS、pick、reprojectPS/VS、reversibleTonemap 真 body 8 个 |
| `chunk_bodies_feature_shadow.rt` / `chunk_bodies_feature_area.rt` / `chunk_bodies_wgsl_feature_shadow.rt` / `chunk_bodies_wgsl_feature_area.rt` | scene/shader-lib/{glsl,wgsl}/collections/{shadow,area-light}-chunks-*.js + chunks（MIT） | feature collection shadow+area 真 body 20 条（GLSL shadow 8 + area 2、WGSL shadow 8 + area 2，含 litShadowMainPS/ltcPS，逐字转写、每条注上游源文件），`feature_chunk_body_ledger()` = 20/20/0/0，collection 作用域解析、跨 scope 不泄漏 |
| `chunk_bodies_particle_{glsl,wgsl}_{frag,vert}.rt` | scene/shader-lib/{glsl,wgsl}/chunks/particle/{frag,vert} | particle feature 真 body 82 条（GLSL 41 + WGSL 41，frag 22 + vert 19 每语），逐字转写、每条注上游源文件，OCaml 校验器逐字节 bad=0 |
| `chunk_bodies_gsplat_{glsl,wgsl}_{frag,vert,formats}.rt` / `chunk_bodies_gsplat_wgsl_hybrid.rt` | scene/shader-lib/{glsl,wgsl}/chunks/gsplat/{frag,vert,vert/formats} | gsplat feature 真 body 51 条（GLSL 25 + WGSL 26，WGSL 独有 gsplatHybridVS 独立成表守 1000 行），逐字转写、OCaml 校验器逐字节 bad=0；上游 gsplat compute 源与 gsplatUser* hook 非 collection 成员、未转写 loud |
| `chunk_bodies_local_directional.rt` / `chunk_bodies_wgsl_local_directional.rt` | scene/shader-lib/{glsl,wgsl}/collections/{local-shadow,directional-shadow,directional-pcss}-chunks-*.js + chunks（MIT） | feature collection local+directional 真 body 7 条（GLSL local 2：clusteredLightShadowsPS/shadowPCSSPS + directional 1：shadowCascadesPS + directional-pcss 1：shadowSoftPS；WGSL local 1 + directional 1 + directional-pcss 1，上游 WGSL 无 shadowPCSSPS、查名 loud unknown 不冒充），(collection,name,body) 三元组 collection 作用域解析，`local_directional_chunk_body_ledger()` = 7/7/0/0，逐字转写、每条注上游源文件，独立 OCaml 校验器逐字节 bad=0 |
| `backend.rt` | —（本仓诚实面） | BackendKind + BLOCKED_ITEMS 注册表 |
| `selftest.rt` / `selftest_deep.rt` / `selftest_preprocess.rt` / `selftest_lit_assembly.rt` / `selftest_feature_chunks.rt` / `main.rt` | — | 325 项自测（含负向探针，深化段拆 selftest_deep、预处理段拆 selftest_preprocess、lit 组装段拆 selftest_lit_assembly、particle/gsplat feature 段拆 selftest_feature_chunks 守 1000 行）；main.rt 独立自测二进制根 |

词汇表全部 X-macro 清单宏单一数据源展开，禁反射（AGENTS.md）。
未知 code/name/semantic/format 一律 loud error。

## 与上游的已知差异（登记，不假修）

1. **loud vs 静默忽略**：上游对非法 unlock range、setData
   尺寸错误、重复 attribute 等只 debug-assert 后忽略/返回
   false；本 crate 返回 error。语义规则本身（对齐、范围、
   定长）与上游一致。
2. **重复 vertex semantic**：上游允许，本 crate loud
   （shader 属性绑定会歧义）。
3. **index 值溢出**：上游 typed-array 赋值静默截断，
   本 crate loud。
4. **零尺寸纹理/mip**：上游走 NaN/负数地带，本 crate loud。
5. **hash 数值**：batching/rendering hash 保留上游字符串
   形态，不复刻 JS StringIds 数值表。
6. **BlendState key**：attachment0 位布局与上游 1:1，无 override 时 key = attachment0（同上游）；有 override 时上游 intern 字符串 id，本 crate 用 FNV hash（最高位分区），相等语义一致、key 数值不承诺。DepthState key 同理 hash（上游 string id），且 reverse-Z 副本 key 不沿用源 key（上游 copyReversed 保留源 key 供 device 比较）。
7. **caps 保守值**：Null 后端不声称任何执行能力
   （compute/instancing/MRT/float 能力全 false）；
   max_samples=4 只用于 MSAA 校验规则（WebGPU 1-or-4）。
8. **WGSL attribute 提取**：上游 GLSL 才 collectAttributes；
   WGSL 走 bind-group 面，未落地（见残余）。
9. **deprecated 面**：boneLimit/webgl2 等 deprecated getter
   未转写；individual state setter（setBlending 等）保留。
10. **uniform/bind-group loud 面**：重复 uniform/bind 名、
    缺 scope 值（上游 warnOnce 跳过）、值家族/长度不符、
    非法 visibility、all-zero override 源一律 loud。
    MAT2 按 4 float 两列 padding 写（上游 update 函数写
    第三列对、超出自身 32B byteSize，疑上游 bug，不复刻
    越界写）。ScopeId global_id 为 per-space 计数（上游
    进程全局），保确定性。
11. **shader chunk body**：device header 4 collection
    14 条已全转写（chunk_bodies_device.rt，
    `device_header_ledger()` = 14/14/0/0；同名
    vertexHeader/fragmentHeader/shared 按 collection 作用域
    `transcribed_body_in` 解析，shared GLSL 与
    halfTypes/halfTypesCS 为上游别名、逐 collection 重复
    登记；webgpuChunksWGSL fragmentHeader 上游 body 为单个
    换行）。scene GLSL
    两 collection（shaderChunksGLSL 159 名 +
    composeChunksGLSL 10 上游名）已登记全清单，已转写
    真 body 170 条（158 非空 + 12 上游空钩子 `''`，空钩子
    返回空串是上游原值、不是未转写冒充；残余 76 前后两半
    各 38 条均已落地），scene GLSL 未转写 0 名。scene WGSL
    两 collection（shaderChunksWGSL 162 名 +
    composeChunksWGSL 10 上游名 + 本地 composeBloomPS 键）
    真 body 173 条（161 非空 + 12 空钩子）已全转写，
    `wgsl_chunk_body_ledger()` = 173/173/12/0。清单见下
    「chunk body 台账」。`composeBloomPS` 是本地键：上游
    bloom compose body（extras/effects/bloom/glsl/
    compose-ps.js 的 glslComposeBloomPS）无 chunk 键、运行时
    装配进 composeEffectDeclarationsPS，本 crate 以本地
    PS 惯例键登记以便 get/include 到达真 body，不冒充
    上游键名。#include 展开吃真 body（含嵌套）；
    上游 count 形 `#include "name, COUNT_DEFINE"`（第二
    标识符是重复次数 define，core/preprocessor.js）已由
    preprocessor.rt 真求值（重复展开 + `{i}` 索引替换，
    count 缺失/非整数 loud），expand_includes 入口无
    defines 故 loud 指 preprocess。#if/#define 条件求值
    已落地（preprocessor.rt，语义同上游含字符串比较
    怪癖）；登记偏差：空 #ifdef/#ifndef 表达式 loud
    （上游静默 false）、include 展开上限 10000 与 count
    上限 10000 loud（上游 cycle 无限循环）、重复 varying
    loud（上游 Map 静默覆盖）。装配结果只是文本，
    shader 编译仍 blocked，真 body + 真装配不等于
    能编译/能跑。

## chunk body 台账（scene GLSL，`chunk_body_ledger()` 扫描计数）

manifest 170 条目（159 + 10 上游名 + 1 本地 bloom 键）=
已转写 170（158 非空真 body + 12 上游空钩子）+ 未转写 0
（残余 76 前半 manifest 序 1–38、后半 39–76 均已落地）。
body 逐字转写自 `~/workspace/refs/playcanvas`（MIT，
Copyright (c) 2011-2026 PlayCanvas Ltd.，只读参考），
每条在 `chunk_bodies_*.rt` 注上游源文件；独立校验
153 条文件 body 与上游模板字面量逐字相等（后半 38 条
本轮 OCaml 校验器逐字节比对）、17 条字面量
（空钩子/slot 模板/debug 模板）与 collection 源一致、
manifest 名序与上游 object 序一致（+ 本地 bloom 键）。

已转写（按文件）：

- fog_env（16）：fogPS、envAtlasPS、envProcPS、sphericalPS、
  sceneTexturesPS、floatAsUintPS、reflectionEnvPS、
  reflectionEnvHQPS、reflectionPlanarPS、reflectionCubePS、
  reflectionSpherePS、reflectionCCPS、cubeMapProjectPS、
  cubeMapRotatePS、skyboxPS、skyboxVS
- post（27，含空钩子 4）：gammaPS、decodePS、encodePS、
  tonemappingPS、tonemappingAcesPS、tonemappingAces2PS、
  tonemappingAgxPS、tonemappingFilmicPS、tonemappingHejlPS、
  tonemappingLinearPS、tonemappingNeutralPS、
  tonemappingNonePS、screenDepthPS、linearizeDepthPS、
  bayerPS、outputTex2DPS、composePS、composeBloomPS（本地键）、
  composeDeclarationsPS、composeMainStartPS、composeMainEndPS、
  composeEffectDeclarationsPS、composeSlotSceneCallPS、
  composeSlotHdrCallPS、composeSlotLdrCallPS、
  composeSlotOutputCallPS、composeEffectDebugPS
- transform（16）：transformVS、transformCoreVS、
  transformInstancingVS、normalVS、normalCoreVS、uv0VS、uv1VS、
  uvSetVS、uvSetAttributeVS、uvSetVaryingVS、uvTransformVS、
  uvTransformUniformsPS、fullscreenQuadVS、quadVS、skinVS、
  skinBatchVS
- lighting（35，含空钩子 8）：ambientPS、ambientModifierPS、
  lightDiffuseLambertPS、lightDirPointPS、lightSpecularGGXPS、
  lightSpecularBlinnPS、lightSpecularAnisoGGXPS、lightSheenPS、
  fresnelSchlickPS、falloffLinearPS、falloffInvSquaredPS、
  spotPS、viewDirPS、reflDirPS、reflDirAnisoPS、TBNPS、
  twoSidedLightingPS、combinePS、basePS、endPS、outputAlphaPS、
  aoDiffuseOccPS、aoSpecOccPS、metalnessModulatePS、lightingPS、
  lightEvaluationPS、lightDeclarationPS、litUserDeclarationPS、
  litUserDeclarationVS、litUserCodePS、litUserCodeVS、
  litUserMainStartPS、litUserMainStartVS、litUserMainEndPS、
  litUserMainEndVS
- standard（23，残余 76 前半）：alphaTestPS、anisotropyPS、
  aoPS、clearCoatPS、clearCoatGlossPS、clearCoatNormalPS、
  clipPlanesPS、debugOutputPS、debugProcessFrontendPS、
  detailModesPS、diffusePS、diffuseTransmissionPS、
  diffuseTransmissionColorPS、emissivePS、flatNormalPS、
  glossPS、immediateLinePS、immediateLineVS、
  iridescenceDiffractionPS、iridescencePS、
  iridescenceThicknessPS、iorPS、lightmapPS
- clustered（11，残余 76 前半）：bakeDirLmEndPS、
  bakeLmEndPS、baseNineSlicedPS、baseNineSlicedTiledPS、
  clusteredLightCookiesPS、clusteredLightUtilsPS、
  clusteredLightPS、cookieBlit2DPS、cookieBlitCubePS、
  cookieBlitVS、cookiePS
- light_function（4，残余 76 前半）：lightFunctionLightPS、
  lightFunctionShadowPS、lightmapAddPS、litForwardBackendPS
- lit_main（17，残余 76 后半）：litForwardDeclarationPS、
  litForwardMainPS、litForwardPostCodePS、
  litForwardPreCodePS、litMainPS、litMainVS、litOtherMainPS、
  litShaderArgsPS、litShaderCorePS、outlineDeclarationPS、
  outlineOutputPS、outputPS（上游 body 为单个换行，非空钩子）、
  reflectionSheenPS、refractionCubePS、refractionDynamicPS、
  startNineSlicedPS、startNineSlicedTiledPS
- standard_surface（11，残余 76 后半）：metalnessPS、
  normalMapPS、opacityPS、opacityDitherPS、sheenPS、
  sheenGlossPS、parallaxPS、specularPS、specularityFactorPS、
  thicknessPS、transmissionPS
- std_frontend（2，残余 76 后半）：stdDeclarationPS、
  stdFrontEndPS
- internal（8，残余 76 后半）：morphPS、morphVS、msdfPS、
  msdfVS、pickPS、reprojectPS、reprojectVS、
  reversibleTonemapPS

未转写 0 名（scene GLSL 两 collection 全转写）。
feature particle/gsplat 四 collection 已全转写：
`particle_chunk_body_ledger()` = 82/82/0/0（GLSL 41 +
WGSL 41）、`gsplat_chunk_body_ledger()` = 51/51/0/0
（GLSL 25 + WGSL 26，gsplatHybridVS 为 WGSL 独有、
GLSL collection 问它 loud unknown），body 逐字转写、
OCaml 校验器逐字节比对 133 条 bad=0、无空钩子。
feature 全名单（glsl/wgsl collections/ 各 7 个）：
shadow 8/8、areaLight 2/2、localShadow 2/1、
directionalShadow 1/1、directionalPcss 1/1、
particle 41/41、gsplat 25/26；shadow/area 已转写
（见下），local/directional/pcss 由他线认领、本线未动。
device header
14/14 已转写（见上条 11）。scene WGSL 两 collection
（shaderChunksWGSL 162 名 + composeChunksWGSL 10 上游名 +
本地 composeBloomPS 键 = 173）已全转写：
`wgsl_chunk_body_ledger()` = 173/173/12/0（161 非空 +
12 上游空钩子；common/post 53 + lit 78 + standard/
internal/lightmapper 42；cookiePS 上游注释掉不在清单，
fogMathPS/indirectCoreCS/meshInstanceStorageVS/
sortIndirectArgsCS 为 WGSL 独有，outputPS 上游 body 为
单个换行）。body 逐字转写、每条注上游源文件，独立
OCaml 校验器逐字节比对 device 14 + WGSL 173 全相等。真 body 内的运行时生成 chunk #include
（litMainPS 的 varyingsPS/frontendDeclPS/frontendCodePS、
litMainVS 的 varyingsVS）已由 runtime_chunks.rt 生成安装，
litMainVS/litMainPS forward 与 composePS 可经 preprocess
端到端装配（自测覆盖，装配≠编译）。feature collection
shadow+area 已转写：shadowChunksGLSL/WGSL 各 8 名
（blurVSMPS、litShadowMainPS、shadowCasterPS、
shadowEVSMPS、shadowEVSMExponentPS、shadowPCF1PS、
shadowPCF3PS、shadowPCF5PS；WGSL 上游注释掉
shadowPCSSPS 不在清单）+ areaLightChunksGLSL/WGSL 各
2 名（clusteredLightAreaPS、ltcPS）= 20 条真 body，
`feature_chunk_body_ledger()` = 20/20/0/0，独立 OCaml
校验器逐字节比对上游模板字面量 bad=0、表序与上游
collection 序一致。litShadowMainPS 是 shadow feature
collection 静态 body、非运行时生成；lit 组装已把
shadow/directional/local/directional-pcss/area-light
五套 feature collection merge under scene collection
（线2，app-base 默认 installFeatures 集），shadow
pass / 定向 cascades / PCSS / clustered / area-light
均真装配（自测覆盖），particle/gsplat 不进 lit
merge、include 仍 loud。feature particle/gsplat
已全转写（见上）。

## 残余 / blocked（与 BLOCKED_ITEMS 同步）

- draw 执行、buffer/纹理 GPU 上传、RT framebuffer、shader
  编译（GLSL/WGSL→SPIR-V）、compute dispatch、present：
  等 hb_gpu Vulkan 面接线（geometry_upload/pipeline/render
  pass 面已在 hb_gpu 存在，但跨 crate 链接需协调者定
  extern 隔离方案，本线不擅自改构建图）。shader 编译路径
  已实测（见上「shader 编译路径实测」）：Mesa GLX 是唯一
  真编译 GLSL 的路径但只作校验 oracle、不产 SPIR-V，
  glslang/glslc/tint/naga 缺失，SwiftShader 只执行
  SPIR-V，ANGLE 无导出；编译项不离开 blocked 清单。
- MRT/independent blending 执行：per-attachment overrides 与
  single-attachment 掩码已落地为 state 面，无 pipeline/RT
  执行消费，caps 仍保守 false。
- uniform/bind-group GPU 上传：对象/CPU storage/scope 已落地，
  upload 与 GPU bind group 创建不执行（blocked 计数/记录
  executed=false）；non-persistent dynamic allocation
  （dynamic-buffer(s)）未落地 loud blocked；device.scope
  接线未做（device 仍命名 uniform 值存储）。
- shader chunk 残余：scene GLSL 未转写 0 名、scene WGSL
  未转写 0 名、device header 未转写 0 条、feature
  shadow+area 未转写 0 条（20/20，见台账）、feature
  particle 82/82 与 gsplat 51/51 已全转写（独立台账，
  不并入 scene 台账口径）；local/directional/pcss
  feature collection 已转写且已 merge 进 lit（线2），
  未登记 collection 的 builtin loud unknown、跨
  scope 查名 None，不返回空串；上游 gsplat compute 源
  （compute-gsplat-*.js）与 gsplatUser* hook chunk
  非 collection 成员，未转写、问到 loud unknown；
  运行时生成 chunk 与 #if/#define/count 条件求值已落地
  为文本装配面，真 body 的唯一消费方 shader 编译
  仍 blocked，装配不冒充编译。lit 程序组装计划面已落地
  （lit_options/lit_assembly：options→defines/varyings/
  有序 chunk 闭包→完整 VS/PS 文本，executed=false）；
  WGSL/GLSL 外部校验器实测不可用（naga/tint/wgpu/
  glslangValidator/spirv-val/cargo/rustc 2026-12-31
  `command -v` 全缺失），validate_shader_text loud
  blocked，装配文本不冒充外部校验；lit 组装已 merge
  五套 lit feature collection + 生成
  lightBufferDefinesPS，GLSL 静态闭包 missing 0，
  WGSL missing cookiePS（上游注释掉）plan 登记；
  device header/grab 宏（TEXTURE_ACCEPT /
  SHADOWMAP_ACCEPT / getGrabScreenPos / texture2DLod
  等 texture* 宏）不在 lit include 闭包，lowering 在此
  loud 点名（rich 真 standard frontend 后卡
  SHADOWMAP_ACCEPT、ssao 卡 texture2DLod、clustered 卡
  TEXTURE_ACCEPT、refraction 卡 getGrabScreenPos，同族；
  接 device header 须定 webgl/webgpu header 形且会动
  全部已钉 words/gate verdict，属协调者/hb_gpu 线决定，
  本线未擅自接）。standard frontend 的 material 侧
  选项推导（options-builder：map 存在/tint/encoding
  由材质属性算）未在本 crate，caller 供
  StandardFrontendOptions。
- 未转写文件面：storage-buffer（对象本体）、dynamic-
  buffer(s)、draw-commands、frame-pass/render-pass、
  compute(-pass)、transform-feedback、shader-processor
  （GLSL/WGSL 处理）、built-in-textures
  （substitute 只登记名、无真纹理）、texture-view、
  gpu-profiler、debug-graphics、device-cache（view format
  缓存已最小落地）、xr-bridge、webgl/、webgpu/、null/
  impl 文件夹。
  上层线（scene/renderer/material）需要哪块再按需开小节，
  不预先空壳。
- 构建图：`hb_pc_graphics` deps 为 core+std+hb_pc_spirv
  （2027-01-01 线8 Shader.ready 接线，spirv 注册在
  graphics 之前；`tools/gpu_build.ml` 同步）；自测入口
  `selftest::run_all()`，或独立根 `src/main.rt`。

## 自测

独立根编译（预编译 std，`--unproved`）：

```
rattle build --crate-name hb_pc_graphics --unproved \
  --library-crates core,os,global,access,alloc,heap,std \
  <std .rti specs> \
  hb_pc_spirv=crates/hb_pc_spirv/src/lib.rt,core,std \
  hb_pc_graphics=crates/hb_pc_graphics/src/main.rt,core,std,hb_pc_spirv
# => selftest hb_pc_graphics: 403
```

lib 根另以外部 probe crate 引用验证公开面可链接
（chunk_body_ledger / transcribed_body / builtin get）。
覆盖：常量码往返与未知 loud、像素格式清单/间隙码/sRGB 配对/
尺寸数学、draw state 预设与 key、vertex 布局两种形态与
padding、buffer range 规则与 typed index 编解码、纹理默认/
整数/MSAA 规则、RT 推导与尺寸校验、shader attribute 提取、
device 状态默认两套、draw 记录 executed=false、instancing/
submit/mipmap blocked、context lost/restore、destroy 后 loud；
深化段：UNIFORMTYPE 码/std140 offset/pack 排序/array stride/
mat padding/scope revision/upload blocked、bind slot/key/
multisampled coercion/substitute/dirty 三条件/view 缓存、
chunk 清单/include 递归与 cycle、
chunk body 台账 170/170/12/0、device header 台账
14/14/0/0 与同名 collection 作用域/别名相等、真 body 关键符号
（fog/planar/env/transform/normal/lighting/bloom/compose/
standard/clustered/light-function/backend/lit-main/
standard-surface/std-frontend/internal）、
空钩子原值、outputPS
单换行原值、stdFrontEnd 嵌套 include 展开、
litMain 运行时生成 chunk include loud unknown、
skybox 嵌套 include 展开含真 body、count-define 在
expand 入口 loud 指 preprocess、转写名唯一且皆在
manifest、blend packed/override/掩码/dual-source、
stencil key 排除 ref；预处理段（54 项）：表达式求值
（defined/&&/||/括号/值名比较/字符串比较怪癖/+-
loud）、条件分支/嵌套移除/undef/extension/stripDefines、
{NAME} 注入/数组尺寸/注释/空行/color attachment、
count include 重复与索引/零次/缺失与非整数 loud、
unknown/blocked/cycle include、畸形条件 loud、
varyings_code GLSL/WGSL 逐字与负向、runtime chunk
安装覆盖、litMainVS/litMainPS forward/composePS 真
装配、feature shadow+area 台账 20/20/0/0 与双语真 body
关键符号、未知 collection loud、跨 scope 查名 None、
shadow pass 未 merge loud 点名 litShadowMainPS、merge
shadowChunksGLSL 后真装配；lit 组装段：pass
码往返、默认 plan（无 lighting/normal、有序闭包入口序、
feature merge 登记、GLSL missing 0）、
lightBufferDefinesPS 逐字生成、GLSL/WGSL 完整文本
装配（无残留 #include、WGSL varying 语法与 PCF3 真
body、WGSL missing cookiePS 登记、确定性）、options
门控 defines/varyings、frontend+用户 override 进文本
（含 override feature chunk）、shadow pass/定向
cascades/PCSS directional+local/clustered 全开/area
真装配、particle chunk loud 点名、prepass defines、
非法枚举名/灯型/UV>8/decode/shadow 名/area shape
bits loud、validator loud blocked、compile 整降
ready 与 WGSL blocked；standard frontend 段（12 项）：
map 表、常量 frontend defines、textured map
ALLOCATE/别名/uv/channel/decode 注入 + lightingUv 推导
+ 真装配、parallax/prop/重复 loud、shadow pass
frontend（STD_OPACITY_DITHER=shadow 模式、getOpacity+
alphaTest 真装配）、rich 真 standard frontend 装配
（missing 0、dAnisotropy 声明+getAnisotropy 在文本）
且 compile 下一卡点点名 SHADOWMAP_ACCEPT 非
dAnisotropy、同 rich 去 shadow-cookie+ssao 整降 ready
VS 2525/FS 13235 words 钉住。
