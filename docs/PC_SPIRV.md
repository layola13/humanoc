# PC_SPIRV — SPIR-V emitter 核心台账（playcanvas 分支 SPIR-V 轮线1）

背景：PlayCanvas chunk body + lit assembly 已产出 GLSL/WGSL 文本
（`hb_pc_graphics`，见 PC_GRAPHICS.md / PC_LEDGER.md），但 shader
编译 blocked：本机无 glslang/tint/naga/spirv-val，SwiftShader 只
执行 SPIR-V，Mesa llvmpipe 仅 GLSL 验证 oracle 不产 SPIR-V。
本线落地缺失的 emitter 层：`crates/hb_pc_spirv/`（core/std，
零 hb 依赖、零 extern；extern 隔离仍只在 hb_gpu）。

**口径：emitter ≠ compiler。** GLSL/WGSL → SPIR-V lowering 未做，
`compile_glsl_to_spirv` / `compile_wgsl_to_spirv` 大声
`blocked=true`，不产空模块、不程序化冒充；`hb_pc_graphics` 的
`Shader.ready=false / compile_blocked=true` 不变。bob traced 仍是
唯一验收真相，GPU/fastpl 帧永不进 preview/画廊/台账/verify。

## 落地内容

| 文件 | 内容 |
|---|---|
| `src/opcodes.rt` | X-macro 单一数据源：opcode 清单 227（图形子集，含 result 形态/最小词数/逻辑布局 section rank）+ Capability/ExecutionModel/AddressingModel/MemoryModel/ExecutionMode/StorageClass/Dim/Sampler/ImageFormat/BuiltIn/Decoration/SourceLanguage 枚举，spec 码 1:1，未知码大声失败 |
| `src/builder.rt` | `ModuleBuilder`：section 缓冲发射（capability→extension→ext-inst import→memory model→entry point→execution mode→debug name→annotation→types/constants/globals→functions），header（magic/version/generator=0 不冒充工具/bound/schema）、id 分配与 reserve/define、entry point 接口变量校验、decoration arity、finish 自校验 |
| `src/builder_types.rt` | type（void/bool/int/float/vector/matrix/array/runtime array/struct/pointer/function/sampler/image/sampled image）与 constant（bool/i32/u32/i64/f32/f64/null/composite/sampler/undef），(opcode,operands) 去重，composite arity 校验；global/local variable 存储类状态机 |
| `src/builder_fn.rt` | function/label（reserve+label_at 前向分支）、通用 `emit`（result 形态取自 opcode 清单）+ typed helpers（load/store/access chain/composite/vector shuffle/binop/unop/select/call/ext-inst/branch/merge/return/kill） |
| `src/validate.rt` | 结构校验：header/版本 1.0–1.6/framing/未知 opcode 大声/最小词数/section 顺序/result id 唯一与 bound/函数-label 结构/entry+interface+execution mode 引用。**不是 spirv-val**：不做 operand 类型兼容检查 |
| `src/disasm.rt` | spirv-dis 形态文本：枚举名（固定 operand 位）、字面量字符串解码、未知 opcode 大声 |
| `src/shaders.rt` | 证明模块（经 emitter 生成，非手写词流）：fullscreen triangle vertex（gl_VertexIndex select 链，-1/-1、3/-1、-1/3）、triangle vertex（与 hb_gpu 手写模块同常量 ±0.75）、solid colour fragment（Location 0 + OriginUpperLeft，非有限颜色大声） |
| `src/blocked.rt` | blocked 注册表（单一数据源）+ GLSL/WGSL lowering 大声 blocked 入口 |
| `src/selftest.rt` | 120 检查：正向 + 负探针（改词流：bad magic/版本/bound/schema/截断/零词数/未知 opcode/重复 result id/迟到 capability/无 entry；builder 误用：重复 entry、接口非 global、未闭合函数、悬空 reserve id、arity、状态机） |
| `probe.ml` | OCaml 胶水探针：standalone 编译（`--unproved` + 预编译 std `.rti`）跑自测 → emit `.spv` 到 `build/pc-spirv-probe/`（生成物不进仓）→ 生成 Vulkan C harness 到 build/（不进仓，同 pc_glsl_probe 形态）→ SwiftShader ICD 加载验证 |

接线：`tools/build.ml` 注册 `hb_pc_spirv`（core,std）并入 hb_cli
依赖；`crates/hb_cli/src/main.rt` selftest 注册
`run_dbg!("hb_pc_spirv", hb_pc_spirv::selftest())`。

## SwiftShader 加载证据（2026-12-31 实测）

`ocaml -I tools crates/hb_pc_spirv/probe.ml` exit 0：

- selftest 120 检查全过；emit fullscreen vertex 144 words、
  solid fragment 78 words，disasm 结构完整。
- census：cc 在、`/usr/lib/x86_64-linux-gnu/libvulkan.so.1` 在、
  SwiftShader ICD `/opt/meta-chromium/vk_swiftshader_icd.json` 在。
- `VK_ICD_FILENAMES` 钉 SwiftShader：1 physical device，
  `vkCreateShaderModule` vert/frag 均返回 0，
  `vkCreateGraphicsPipelines`（空 vertex input、triangle list、
  单 color attachment render pass）返回 0——emitter 词流可被
  真 SPIR-V 执行器加载并链接成管线。
- 负探针：损坏 fragment（首指令 opcode 改 9999）
  `vkCreateShaderModule` 返回 0（SwiftShader 延迟校验），
  管线创建时驱动打印 `SPIR-V ERROR Invalid opcode: 9999` 后
  **segfault** 而非返回错误码。探针把损坏尝试放 fork 子进程，
  错误返回或信号死亡都判拒绝，父进程不把损坏词流喂驱动。
  这是驱动行为登记，不是 emitter 缺陷；也说明结构校验
  （validate.rt 在喂驱动前大声拒绝未知 opcode）是必需层。
- 缺 cc/libvulkan/ICD 时探针 exit 3 大声 BLOCKED，不静默跳过。

注：只验 module+pipeline 创建，未 draw/回读像素（hb_gpu 的
triangle 管线帧已做像素回读；本线证明模块与之同形态）。
加载成功 ≠ 画面验收，验收仍只认 bob traced。

## 残余 / blocked（与 blocked.rt BLOCKED_ITEMS 同步）

- **GLSL → SPIR-V lowering 未做**：无 GLSL frontend（词法/语法/
  类型检查/PlayCanvas chunk 语义映射全缺），emitter 只是其
  下层。lit assembly 文本仍喂不了 hb_gpu Vulkan 面。
- **WGSL → SPIR-V lowering 未做**：同上，WGSL chunk 仍是文本。
- **外部 spirv-val 缺失**：结构校验 + SwiftShader 加载是本地
  替代，不是等价物；operand 类型错误（如 vec3 存入 vec4 变量）
  结构校验查不出，靠驱动在管线创建时拒绝（或崩，见上）。
- **spirv-opt 缺失**：emitter 输出未优化，设计如此。
- **opcode 清单为图形子集**：kernel/group/ray-tracing 等 opcode
  不在清单，校验/disasm 对其大声未知，不跳过不猜测。
- **无 reflection**（铁律）：接口信息取自 builder 的
  EntryPointInfo，不从词流反推。
- SPIR-V 版本默认 1.0（与 hb_gpu instance apiVersion pin 一致）；
  builder 可设 1.3/1.6，校验接受 1.0–1.6，但 1.4+ 的 entry
  interface 收窄规则未单独建模（仍按 1.0 全局变量规则校验）。
- ~~未接 hb_gpu~~ 已接消费门（线2，2027-01-01）：
  `hb_gpu::spirv_emitter_gate` 把三证明模块喂
  spirv_consume 严格门（plan + 1.0 创建门 + 字节往返 +
  双校验对账 + 对手写模块 word-diff 登记：fullscreen
  144w/b27 vs fog fullscreen differing 174、triangle
  144w/b27 vs 手写 142w/b28 differing 98、solid
  78w/b13 vs 手写 78w/b14 differing 36，first_diff
  均词 3），`--spirv-module` SwiftShader 真
  vkCreateShaderModule 三模块全过、变异体驱动前拒，
  hb_gpu selftest 717→756。仍未落：emitter 模块进
  pipeline 绘制（只验 module 创建）、GLSL/WGSL
  lowering（上条，Shader.ready 仍 false）。细节见
  docs/GPU_SPIKE.md「emitter 模块喂消费门」节。

## lit 组装 → lowering 接口契约 + truth guard（线8 shader 编译面守卫）

`src/contract.rt`（+ `src/selftest_contract.rt` 负向探针，自测
120→153）：组装产物与 emitter/lowering 之间的唯一接口面，
`hb_pc_graphics` 的 lit VS/PS 文本组装后续按此形态喂入，本线
未改 graphics（其 feature chunk WIP 在途）。

- `AssembledShader`：name/stage/language(GLSL|WGSL)/entry_point/
  source + FNV-1a64 source hash，空字段大声失败。
- `CompiledModule::from_words`：唯一公开构造门——结构校验
  （validate.rt）+ stage/entry 与模块自身 OpEntryPoint 对钉，
  vertex 模块不能改标 fragment、错 entry 名大声、损坏词流大声；
  `LoweredFromAssembly` provenance 在此门大声 blocked（无
  frontend 能产出它，认领即造假）。
- `lower_assembled`：lowering 唯一入口，GLSL/WGSL ×
  vertex/fragment/compute 全 blocked；将来 frontend 落地时
  在此接线并成为 LoweredFromAssembly 唯一构造点，hash 钉
  随之启用——在此之前 ready=true 对 lit 组装不可达，这是
  真相不是占位。
- `ShaderCompileUnit`：ready 只能经 `attach_compiled` 且
  provenance 必须为 LoweredFromAssembly + stage/entry/hash
  全对钉；emitter proof / hand-written 模块是真 SPIR-V 但
  不是任何组装的 lowering，attach 大声 provenance mismatch，
  不冒充 ready。blocked 的 try_lower 不改 unit 状态。
- `executed` 在编译面恒 false：`mark_executed` 大声 blocked，
  执行证据只来自 hb_gpu，且 GPU/fastpl 帧永不进
  preview/台账，bob traced 唯一验收。
- `truth_guard()`（hb_pc_post exec-plan 同形态，字段 pub）：
  重算 source hash、重校验 compiled 词流、拒绝伪造
  ready/executed/compile_blocked=false/篡改 source/偷塞
  proof 模块；`is_ready()` 先过 guard，伪造 ready 是错误
  不是 true。

残余：frontend 仍缺（glslang/tint/naga 缺失，路线决策未做）；
ready 正向路径在 frontend 落地前不可达、未验（负向全验）；
graphics 侧 lit 组装尚未改喂 AssembledShader（等其 WIP 落地
后接线）；hash 为 FNV 非密码学，仅作对钉。
