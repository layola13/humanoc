# EEVEE core 执行面（线1，eevee 分支）

`crates/hb_eevee_core/` 在语义面（defines/camera/film/instance/passes）
之上新增真执行面：pass 调度状态机 + film 累积真计算 + CPU 参考出图，
以及 film accumulate/resolve/display 的 **GPU 真执行面**（自有 GLSL
经仓内 hb_pc_spirv lowering、hb_gpu Vulkan draw、SwiftShader 软件
Vulkan 真 dispatch/draw + readback，与 CPU reference 数值对拍）。
Blender Eevee 为 GPL-2.0-or-later：**一行不抄、shader body 不转写**，
只语义重实现算法原理/参数/流程，参考 `~/workspace/refs/blender` 只读。
bob traced 仍是唯一验收真相；eevee 帧不进 preview/画廊/相似度台账。

分工诚实标注：每 sample 的 shading/capture/postfx 步仍走 CPU 参考
场景（`CpuReference`），GPU 面只接管 film accumulate/resolve/display；
GPU shading 仍大声 BLOCKED（`GpuStrict` 在第一个 backend 步失败，
`passes::execute_plan` 不变）。

## 新增模块

| 文件 | 行数 | 内容 |
|---|---|---|
| `src/executor.rt` | 977 | frame executor 状态机 |
| `src/film_accum.rt` | 420 | film 累积 + 显示变换 CPU 参考 |
| `src/cpu_scene.rt` | 458 | 解析式 CPU 参考场景（非 Eevee 着色） |
| `src/exec_selftest.rt` | 581 | 执行面解析断言自测（含 GPU film 纯面） |
| `src/gpu_film.rt` | 457 | GPU film 纯面：capture 驱动 + 自有 GLSL + 打包 + 对拍统计（lib 内，core/std only） |
| `src/gpu_main.rt` | 187 | 独立 GPU probe root（唯一链 hb_pc_spirv+hb_gpu 的入口） |
| `src/gpu_device.rt` | 691 | lowering/描述符契约 + 资源编排 |
| `src/gpu_device_resources.rt` | 299 | Vulkan handle 所有权 + image/buffer 创建 |
| `src/gpu_device_pipeline.rt` | 177 | graphics pipeline 创建 |
| `src/gpu_device_submit.rt` | 282 | 上传 barrier/copy + draw + readback 提交 |
| `probe.ml` | 233 | CPU probe + GPU 构建链/运行/PPM 校验（OCaml） |

`gpu_device*.rt`/`gpu_main.rt` 不进 `lib.rt`：`hb_eevee_core` 库保持
core/std only（hb_cli 依赖不变），extern 声明仍只在 `hb_gpu::sys`
（AGENTS.md extern 隔离，本 crate 只调 hb_gpu 公开面，同
hb_pc_render_exec 纪律）。

## executor：pass 调度真执行

- 按 `passes.rt` 的 `build_frame_plan` 顺序 dispatch：init/sync 前缀
  一次 + sample plan 重复 N 次（每 sample 一次 jitter + film 累积）+
  finish 后缀；嵌入的 sample 段与 `build_sample_plan` 逐项核对，
  不一致大声失败。trace 记录每步 index/sample/step/outcome。
  前缀/sample/后缀切分单源于 `passes::split_frame_plan`，executor
  与 GPU film capture 驱动共用，顺序不可能漂移。
- 每步有资源契约表 `step_spec`（reads/writes/acquires/releases）：
  读未分配/未写入资源、写未分配资源、double acquire、release 未
  acquire、plan 结束泄漏 acquire，全部大声失败并锁存 `Failed`。
  依赖真实成立：capture 写 probe ambient → deferred 消费；
  deferred 写 depth/gbuffer → background 按 depth 门控填充；
  volume/AO/forward/postfx 读 gbuffer 纹理（framebuffer release 后
  纹理仍可读）；film accumulate 读 combined 写 film 累积。
- 跳过：只有 optional 步（DebugDraws/LightShapeDisplay）可 skip 并
  记 trace；跳必需步大声失败。乱序 dispatch、失败后继续 dispatch、
  backend 失败注入（`fail_at`）均大声失败锁存。
- 两种模式诚实标注：`CpuReference` 真执行解析场景与累积；
  `GpuStrict` 在第一个 backend 步大声 `BLOCKED`（trace 前缀保留）。

## film 累积真计算（CPU 参考 = GPU 对拍 oracle）

- Halton(2,3) 确定性 rng → `pixel_jitter` → `update_sample_table`
  高斯滤波表 gather 累积（边缘 replicate），resolve 按权重归一。
- 常数图任意 sample/jitter/滤波表 resolve 精确等于常数（1e-12）；
  权重均值精确；indicator(Halton<0.3) 累积均值收敛到解析值 0.3；
  jitter 场景图均值随 sample 数收敛（64 vs 512 距离 < 4 vs 512）。
- GPU 算权重的表（scaled/panoramic，weight_total≤0）大声 BLOCKED，
  不伪造。零 sample resolve、非有限像素、零权重全部大声失败。
- 显示变换 CPU 参考：曝光 `2^EV`（与 `film_layout` 同式）+
  Reinhard `x/(1+x)` + sRGB 编码。**不是** Blender AgX/Filmic，
  该色彩管理面登记 blocked，不冒名近似。

## GPU film 执行面（真 draw + readback 对拍）

链路：executor 逐步 dispatch，在每个 `FilmAccumulate` 步快照
combined 图 + sample table（`gpu_film::run_frame_capturing`，与
`run_frame` 同 plan 顺序、CPU film 并行累积作 oracle）→ 自有 GLSL
（`gpu_film.rt` 内从零写：sample atlas + sample-table 纹理
texelFetch gather、边缘 replicate、weight/weight_total、resolve
除 sample 数、曝光+Reinhard+sRGB 显示，与 CPU 同式）→
hb_pc_spirv `lower_glsl_subset` lowering + 结构 validate +
hb_gpu `spirv_consume` create gate → Vulkan 描述符
（atlas/table 两 sampler + loose-uniform block，binding 从
lowering 结果读、不假设）→ 全屏三角 draw → RGBA8 readback →
与 CPU oracle 逐字节对拍（门限 max≤2 且 mean≤0.05，超限 exit 1；
无 ICD/设备 exit 3 大声 BLOCKED，不伪造帧、不回退 bob）。

```
ocaml -I tools crates/hb_eevee_core/probe.ml
```

probe 先跑 CPU 面（selftest + 320×240/64 samples 参考帧），再经
imports/image/link 链（同 tools/pc_render_exec_build.ml 形态，
std 预编译 `.rti` 复用，中间物 `build/eevee-core-gpu-obj/`、
二进制 `build/eevee-core-gpu`，唯一命名不与他线冲突）在
SwiftShader ICD（`/opt/meta-chromium/vk_swiftshader_icd.json`，
软件 Vulkan，`$EEVEE_GPU_ICD` 可覆盖）下跑 GPU 面
160×120、16 samples 全特性 config，产出
`build/eevee-core-gpu.ppm`（GPU）、`build/eevee-core-gpu-cpu.ppm`
（CPU oracle）、`build/eevee-core-gpu-diff.ppm`（差 ×16 放大），
OCaml 侧验 P6 头/字节数/非常数/均值。实测（2027-01-01）：

- selftest `hb_eevee_core: 139`（执行面 25 + GPU film 纯面 6 项：
  capture==run_frame oracle、atlas/table 打包、uniform、对拍统计、
  GLSL 形态、超 64 samples 大声 blocked）
- device `SwiftShader Device (Subzero)` type=cpu api=1.3.0
  （loader 1.3.275，queue family 0 flags 0x7）——软件 Vulkan，
  证明 module/描述符/pipeline/draw 契约与累积算术，
  不是真 GPU 帧率
- steps 600（全特性 sample plan ×16 + 前后缀），draws 1，
  descriptors 3，vertex SPIR-V 114 words，fragment 1131 words，
  atlas 307200 texel（160×1920 RGBA32F），readback 76800 bytes
- 对拍 19200 像素：exact 19199（99.99%），max_byte_diff 1，
  mean_abs_byte_diff 1.7e-5，over_1 0，over_2 0
  （f32 GPU vs f64 CPU 累积 + pow 的量化差）
- 加压复核 320×240、64 samples、EV +1.0：steps 2376，
  atlas 4915200 texel，对拍 76800 像素 exact 76794（99.99%），
  max_byte_diff 1，mean_abs 2.6e-5
  （`build/eevee-core-gpu64*.ppm`）
- 负例：`VK_ICD_FILENAMES=/nonexistent.json` →
  `BLOCKED: vkCreateInstance VK_ERROR_INCOMPATIBLE_DRIVER`，
  exit 3，无帧产出
- CPU 参考帧不变：320×240/64 checksum `c7ddc98712d9046b`
  （split_frame_plan 重构无回归），图只在 `build/`，不进 preview

## blocked 残余（不注水）

- GPU shading/capture/postfx 步执行（deferred/background/volume/
  AO/forward/probe capture 的 GPU 面）：BLOCKED，`GpuStrict` 与
  `execute_plan` 均大声失败；当前 GPU 面只有 film
  accumulate/resolve/display，输入 combined 来自 CPU 参考场景。
- film GPU 面边界：>64 samples（融合循环上限）、scaled/panoramic
  GPU 算权重表、finished-viewport redisplay 均大声 BLOCKED；
  逐 sample ping-pong 累积纹理形态未做（融合单 draw 寄存器累积，
  数学同式，已如实标注）。
- AgX/Filmic view transform：未实现，Reinhard 参考不冒名
  （CPU/GPU 同口径）。
- depsgraph sync/object_sync 执行、light bake、viewport
  compositor 写：仍 BLOCKED（lib.rt `BLOCKED_FACES`）。
- CPU 场景是解析式参考场景（球/地面/盘/雾），不是 Eevee 材质/
  灯光/阴影着色；与 bob traced 无可比性，不进任何验收台账。
- 真 GPU（非 SwiftShader）帧率/驱动差异未验。
