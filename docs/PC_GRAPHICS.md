# PC_GRAPHICS — PlayCanvas platform/graphics 底层面（线2）

分支 `playcanvas`，crate `crates/hb_pc_graphics/`。
参考：`~/workspace/refs/playcanvas/src/platform/graphics`
（PlayCanvas MIT，只读参考，语义转写、代码重写）。

## 定位与诚实口径

本 crate 是 PlayCanvas graphics **抽象面**：接口 + 状态机。
真 GPU 执行在 `hb_gpu`（native Vulkan、独立二进制、extern 隔离，
见 `tools/gpu_build.ml`），**尚未接线**。因此：

- 唯一后端是 `BackendKind::Null`：校验、记录、不执行。
  `BackendKind::VulkanHbGpu` 构造 device 直接 loud blocked。
- `draw()` 校验后记录 `DrawRecord { executed: false }`；
  `submit()` / present / 纹理上传 / shader 编译 / mip 生成
  全部是带 `blocked=true` 的 loud error，绝不冒充成功。
- `Shader.ready` 恒为 false，`compile_blocked=true`。
- buffer `unlock()` 校验 PlayCanvas range 规则并记录
  `UploadRecord { executed: false }`，字节只在 CPU storage。
- RenderTarget `initialized` 只表示描述符校验通过，不是
  GPU framebuffer 已建。
- bob traced 仍是唯一验收真相；本 crate 不产出验收证据、
  不进 preview、不进相似度台账。

blocked 清单单一数据源：`backend.rt` 的 `BLOCKED_ITEMS`（10 项），
每项写明 reason 与 next_step。离开清单的条件是真执行路径 +
负向探针齐备，不许改名出清。

## 模块面

| 模块 | PlayCanvas 源 | 落地内容 |
|---|---|---|
| `constants.rt` | constants.js | ADDRESS/BLENDMODE/BLENDEQUATION/BUFFER/CULLFACE/FRONTFACE/FILTER/FUNC/INDEXFORMAT/PRIMITIVE/STENCILOP/TYPE 枚举（数值码 1:1）、CLEARFLAG/BUFFERUSAGE/CUBEFACE/TEXTURELOCK/TEXHINT 位标志、TEXTURETYPE/DIMENSION/PROJECTION、SHADERLANGUAGE、MIPMAPFILTER、RENDERTARGET_ORIGIN、DEPTHRESOLVE 字符串词汇、SEMANTIC 清单 |
| `pixel_format.rt` | constants.js + texture-utils.js | PIXELFORMAT 清单 72 格式（码 57–60 上游不存在，loud）、size/blockSize/sRGB/整数/深度/MSAA 标志、linear↔gamma 配对、calcLevelDimension/calcMipLevelsCount/calcLevelGpuSize/calcGpuSize（含 PVRTC 2bpp 半宽） |
| `state.rt` | blend-state.js / depth-state.js / stencil-parameters.js | BlendState/DepthState/StencilParameters 默认值与预设（NOBLEND/NOWRITE/ALPHABLEND/ADDBLEND、DEFAULT/NODEPTH/WRITEDEPTH）、packed key/equals、DepthState test 开关语义、reverse-Z 镜像 |
| `vertex_format.rt` | vertex-format.js | interleaved（元素 4 字节向上取整 stride/offset）与 non-interleaved（vertexCount 平面布局）两种布局、uv_mask、has_color/has_tangents、batching/rendering hash 字符串、默认 instancing 格式（ATTR11/12/14/15） |
| `buffer.rt` | vertex-buffer.js / index-buffer.js | CPU storage、lock/unlock range 校验（4 字节对齐、partial 规则、零长 no-op、首传全量标记）、setData 定长、IndexBuffer writeData/readData 小端编解码、lose/restore context、destroy 后 loud |
| `texture.rt` | texture.js | 构造默认值（4×4 RGBA8、mipmaps 开、min LINEAR_MIPMAP_LINEAR、mag LINEAR、address REPEAT×3、anisotropy 1、compareFunc LESS）、srgb 格式转换、整数格式强制 NEAREST、MSAA 纹理规则（1-or-max samples、单 mip、格式能力）、numLevels 计算、gpu_size 记账、resize、sampler setter dirty 标记 |
| `render_target.rt` | render-target.js | 附件尺寸一致性、depth/stencil 由 depth buffer 格式推导、samples clamp（1-or-max）、autoResolve/depthResolveMode=MIN、origin/flipY 默认（WebGL top / WebGPU bottom）、mipLevel 尺寸、init 只一次 |
| `shader.rt` | shader.js / shader-definition-utils.js | 定义校验（compute 与 graphics 互斥、空源码 loud）、GLSL attribute 提取（已知名字→semantic、未知→ATTR0..15、跳过 `#` 行）、label、ready/failed/compile_blocked 生命周期 |
| `device.rt` | graphics-device.js | initOptions 默认值、保守 caps、render-state cache（initializeRenderState 默认 CULLFACE_BACK/DepthState() 与 setDrawStates 默认 NOBLEND/NODEPTH/CULLFACE_NONE 两套都转写）、资源注册表 + VRAM 记账、绑定状态、frame 计数、draw 校验+记录、uniform 命名值存储、context lost/restore 全资源传播、destroy |
| `backend.rt` | —（本仓诚实面） | BackendKind + BLOCKED_ITEMS 注册表 |
| `selftest.rt` / `main.rt` | — | 112 项自测（含负向探针）；main.rt 独立自测二进制根 |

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
6. **BlendState key 打包位**：自有打包，相等语义与上游一致，
   位布局不承诺与 attachment0 相同。
7. **caps 保守值**：Null 后端不声称任何执行能力
   （compute/instancing/MRT/float 能力全 false）；
   max_samples=4 只用于 MSAA 校验规则（WebGPU 1-or-4）。
8. **WGSL attribute 提取**：上游 GLSL 才 collectAttributes；
   WGSL 走 bind-group 面，未落地（见残余）。
9. **deprecated 面**：boneLimit/webgl2 等 deprecated getter
   未转写；individual state setter（setBlending 等）保留。

## 残余 / blocked（与 BLOCKED_ITEMS 同步）

- draw 执行、buffer/纹理 GPU 上传、RT framebuffer、shader
  编译（GLSL/WGSL→SPIR-V）、compute dispatch、present：
  等 hb_gpu Vulkan 面接线（geometry_upload/pipeline/render
  pass 面已在 hb_gpu 存在，但跨 crate 链接需协调者定
  extern 隔离方案，本线不擅自改构建图）。
- per-attachment blend overrides（MRT）：`set_attachment_override`
  loud blocked。
- uniform/bind-group 上传（ScopeSpace、uniform-buffer-format、
  bind-group-format）：device 只存命名 uniform 值。
- 未转写文件面：bind-group(-format)、uniform-buffer(-format)、
  storage-buffer、dynamic-buffer(s)、draw-commands、
  frame-pass/render-pass、compute(-pass)、transform-feedback、
  shader-chunk(s)/shader-processor、built-in-textures、
  texture-view、scope-id/scope-space（值存储已最小落地）、
  gpu-profiler、debug-graphics、device-cache、versioned-object、
  xr-bridge、webgl/、webgpu/、null/ impl 文件夹。
  上层线（scene/renderer/material）需要哪块再按需开小节，
  不预先空壳。
- `tools/build.ml` 未碰（只 add 本线路径）：协调者登记
  `hb_pc_graphics` 进构建图时，deps 为 core+std；自测入口
  `selftest::run_all()`，或独立根 `src/main.rt`。

## 自测

独立根编译（预编译 std，`--unproved`）：

```
rattle build --crate-name hb_pc_graphics --unproved \
  --library-crates core,os,global,access,alloc,heap,std \
  <std .rti specs> \
  hb_pc_graphics=crates/hb_pc_graphics/src/main.rt,core,std
# => selftest hb_pc_graphics: 112
```

lib 根另以外部 probe crate 引用验证公开面可链接。
覆盖：常量码往返与未知 loud、像素格式清单/间隙码/sRGB 配对/
尺寸数学、draw state 预设与 key、vertex 布局两种形态与
padding、buffer range 规则与 typed index 编解码、纹理默认/
整数/MSAA 规则、RT 推导与尺寸校验、shader attribute 提取、
device 状态默认两套、draw 记录 executed=false、instancing/
submit/mipmap blocked、context lost/restore、destroy 后 loud。
