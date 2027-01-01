# EEVEE core 执行面（线1，eevee 分支）

`crates/hb_eevee_core/` 在语义面（defines/camera/film/instance/passes）
之上新增真执行面：pass 调度状态机 + film 累积真计算 + CPU 参考出图。
Blender Eevee 为 GPL-2.0-or-later：**一行不抄、shader body 不转写**，
只语义重实现算法原理/参数/流程，参考 `~/workspace/refs/blender` 只读。
bob traced 仍是唯一验收真相；eevee 帧不进 preview/画廊/相似度台账。
本面是 CPU 参考执行，**不是 GPU 执行**（无 SwiftShader/Vulkan 参与，
故无软件 Vulkan 标注问题；GPU 面仍大声 BLOCKED，见下）。

## 新增模块

| 文件 | 行数 | 内容 |
|---|---|---|
| `src/executor.rt` | 999 | frame executor 状态机 |
| `src/film_accum.rt` | 420 | film 累积 + 显示变换 CPU 参考 |
| `src/cpu_scene.rt` | 458 | 解析式 CPU 参考场景（非 Eevee 着色） |
| `src/exec_selftest.rt` | 488 | 执行面解析断言自测 |

## executor：pass 调度真执行

- 按 `passes.rt` 的 `build_frame_plan` 顺序 dispatch：init/sync 前缀
  一次 + sample plan 重复 N 次（每 sample 一次 jitter + film 累积）+
  finish 后缀；嵌入的 sample 段与 `build_sample_plan` 逐项核对，
  不一致大声失败。trace 记录每步 index/sample/step/outcome。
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
  `passes::execute_plan` 的 GPU BLOCKED 不变。

## film 累积真计算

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

## probe 出图（真像素，非验收）

```
ocaml -I tools crates/hb_eevee_core/probe.ml
```

编译（rattle `--unproved`，std 预编译 `.rti` 复用）→ selftest →
全特性 config（raycast+volume+motion blur+DOF+debug）执行
320×240、64 samples → `build/eevee_core_probe.ppm`，OCaml 侧验
P6 头/字节数/非常数/均值。实测（2027-01-01）：

- selftest `hb_eevee_core: 133`（执行面新增 25 项解析断言）
- steps 2376 = 前缀 6 + 64×37 + 后缀 2，skipped 0
- linear mean RGB [0.3867, 0.3841, 0.4486]，
  display mean [0.5397, 0.5506, 0.5713]，lum [0.3479, 0.6856]
- distinct colors 4153，checksum `c7ddc98712d9046b`（确定性，
  自测双跑同 checksum），forward disc blend 7676 texel
- PPM 230415 bytes，distinct byte values 116，mean 0.5539
- 目检：红球 + 棋盘地面 + 青色透明盘 + 天空渐变 + 雾/景深柔化，
  结构成立。图只在 `build/`，不进 preview。

## blocked 残余（不注水）

- GPU shader 编译/提交、render_sample GPU 执行：BLOCKED
  （`GpuStrict` 模式与 `execute_plan` 均大声失败）。
- film accumulate/display/readback 的 GPU 面：BLOCKED；
  CPU 参考累积已真算，但不冒充 GPU 面完成。
- AgX/Filmic view transform：未实现，Reinhard 参考不冒名。
- depsgraph sync/object_sync 执行、probe capture 的 GPU 面、
  light bake、viewport compositor 写：仍 BLOCKED（lib.rt
  `BLOCKED_FACES`）。
- CPU 场景是解析式参考场景（球/地面/盘/雾），不是 Eevee 材质/
  灯光/阴影着色；与 bob traced 无可比性，不进任何验收台账。
