# PC_SPIRV — SPIR-V emitter 核心台账（playcanvas 分支 SPIR-V 轮线1）

背景：PlayCanvas chunk body + lit assembly 已产出 GLSL/WGSL 文本
（`hb_pc_graphics`，见 PC_GRAPHICS.md / PC_LEDGER.md），但 shader
编译 blocked：本机无 glslang/tint/naga/spirv-val，SwiftShader 只
执行 SPIR-V，Mesa llvmpipe 仅 GLSL 验证 oracle 不产 SPIR-V。
本线落地缺失的 emitter 层：`crates/hb_pc_spirv/`（core/std，
零 hb 依赖、零 extern；extern 隔离仍只在 hb_gpu）。

**口径：emitter ≠ compiler；子集 frontend ≠ 完整 compiler。**
GLSL 子集 lowering 已落地（文末线3节）：lit 形态真降
SPIR-V，子集外构造大声 `blocked=true` 并点名；WGSL lowering
仍未做。**`hb_pc_graphics` 的 `Shader.ready` 已真接本
lowering（2027-01-01 线8）**：`Shader.compile()` 过
contract 门，ready 仅限确切子集源码（lit default 变体
整降 VS580/FS3031），子集外/WGSL 仍 blocked、ready 不
表示执行/link。bob traced 仍是唯一验收真相，GPU/fastpl
帧永不进 preview/画廊/台账/verify。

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

- **完整 GLSL → SPIR-V lowering 未做**：子集 frontend 已落地
  （文末线3节），但 uniform block 布局/mat4/texture+builtin
  函数库/控制流/数组/struct 仍逐项 blocked，lit 全程序文本
  仍喂不了 hb_gpu Vulkan 面；lowered lit-minimal 对已过
  hb_gpu 消费门并真 draw 回读（下条更新）。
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
  更新（线6，2027-01-01）：lowered lit-minimal 对
  （221w/b39 + 132w/b20）经 contract 门降低后喂同一
  消费门（plan/字节往返/双校验/对手写 differing
  203/119 与对 emitter 证明对 differing 208/119 双
  word-diff 登记），`--spirv-module` SwiftShader
  七模块真创建 + lowered 对进 pipeline draw(3)
  回读 854x480 全 409920 像素验过，无 ICD exit 3；
  hb_gpu selftest 756→783，旧 void-main blocked
  探针已换新口径。emitter 证明模块本身仍只验
  module 创建；完整 lit/WGSL 仍 blocked，
  Shader.ready 仍 false。细节见 GPU_SPIKE.md
  「lowered lit-minimal 对过门 + draw 回读」节。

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

## GLSL 子集 → SPIR-V lowering 最小真链（线3）

`src/glsl_lex.rt`（词法+预处理指令收集）+ `src/glsl_lower.rt`
（驱动/类型/builtin，`lower_glsl_subset` /
`compile_glsl_to_spirv`）+ `src/glsl_global.rt`（全局声明）+
`src/glsl_stmt.rt`（语句/赋值）+ `src/glsl_expr.rt`（表达式，
优先级爬升单遍发射，无 AST）+ `src/selftest_glsl.rt`。
自测 153→213（+60：正向降低+校验+disasm 钉形、blocked 点名
负探针、类型错误负探针）；`--unproved` + 预编译 std `.rti`
standalone probe 全绿。

覆盖子集（lit 最简形态）：`#version`、PlayCanvas device
chunk 的 `#define gl_FragColor pcFragColor0` 别名、precision；
全局 in/out（`layout(location=N)` 或确定性 auto-location 并
计数暴露）、attribute/varying 旧拼写、flat/smooth/
noperspective/centroid/invariant、const 全局（常量初始化）；
仅 `void main()`，局部声明（const/逗号/嵌套块作用域）、
普通+复合赋值（含 swizzle/index 左值）、return、discard；
表达式：字面量、标识符、向量/标量构造（splat/拼接/单宽
向量截断）、swizzle/index 读、一元 - + ! ~、算术 + - * / %、
比较/相等、逻辑 && ||、位运算 & | ^ << >>、三元 ?:、隐式
int→float/uint→float/int→uint、二元标量-向量广播；builtin：
gl_Position/gl_PointSize/gl_VertexID/gl_InstanceID（vertex）、
gl_FragColor（location 0）/gl_FragCoord/gl_FrontFacing/
gl_PointCoord/gl_FragDepth（fragment）。局部为 SSA 重绑定
（无控制流/取址，精确非近似）；接口变量为真 OpVariable，
entry point 只列静态使用全局（SPIR-V 1.0 规则）。

不支持构造一律大声 blocked 并点名（`blocked=true`，含行号）：
uniform/buffer/shared 全局（无 block-layout 映射）、mat*/
sampler*/texture*/image* 类型、数组、struct、用户函数与
一切 builtin 函数调用（normalize/texture2D/…）、控制流
if/for/while/do/switch、++/--、其它预处理指令、compute
stage、非 main entry（contract 门）。类型错误（vec4 入
vec3、写 input、未知标识符、location 重复、swizzle 越界/
混集、const 非常量初始化等）大声 error，不冒充 blocked
也不静默接受。blocked 注册表保持 6 项，首项改为「子集外
完整 GLSL lowering」。

contract 真接线：`lower_assembled` 的 GLSL 路径经子集
frontend 真降，成为 `LoweredFromAssembly` 唯一构造点
（provenance + source hash 对钉 + validate）；子集内源
`ShaderCompileUnit.try_lower` 后 ready=true、executed 恒
false，子集外（uniform 形态即今日 lit 全程序）/WGSL/
compute/非 main entry 仍 blocked 且 unit 状态不变。
`from_words` 认领 LoweredFromAssembly 仍 blocked。
`hb_pc_graphics` Shader.ready 不变、未碰其 WIP。

SwiftShader 真加载（probe.ml，exit 0）：emitter 证明对
（144w/78w）与 GLSL 子集降低对（glsl.vert 221w：gl_VertexID
三元定位 + vec4 构造 + vColor out；glsl.frag 132w：vColor
in + swizzle 拼接 + pcFragColor0 out）均
`vkCreateShaderModule` 返回 0、`vkCreateGraphicsPipelines`
返回 0，损坏模块负探针照旧拒绝。该探针只验
module+pipeline 创建；draw/回读已由线6在 hb_gpu
`--spirv-module` 补上（lowered 对 854x480 全像素
验，探针帧不进 preview/台账）；加载/绘制成功 ≠
画面验收，bob traced 唯一验收。

残余：完整 lit 仍降不了（uniform block 映射、mat4、
texture/builtin 函数库、控制流、数组/struct 是下一批墙，
逐项 blocked 登记未假降）；mediump 精度放宽未建模（一律
f32/i32）；auto-location 须调用方对齐 vertex input/varying
（计数暴露）；WGSL frontend 未做；spirv-val/spirv-opt 仍
缺；hb_gpu spirv_emitter_gate 自测的旧 blocked 探针
（`void main(){}` 期望 blocked）已被真 lowering 推翻，
已由线6按新口径更新（空 main 真降过门、uniform 仍
blocked 命名、lowered 对过门 + draw 回读，见上）。

## uniform block 布局 + mat4/mat3 lowering（线1，2027-01-01）

`src/glsl_uniform.rt` + `src/glsl_matrix.rt`（+ 拆分
`glsl_type.rt`/`glsl_convert.rt` 保 1000 行规则，
`src/selftest_uniform.rt`）。自测 213→284（+71）。

- **loose uniform 合成块**：PlayCanvas lit 的
  `uniform mat4 matrix_model; uniform mat3 matrix_normal;`
  等 loose uniform 按声明序 gather 进合成 std140 块
  `pcLooseUniforms`（Vulkan SPIR-V 无 free uniform
  变量），`layout(binding/set)` 可钉、否则确定性
  auto-assign 并在 `LoweredGlsl.uniform_blocks` 计数
  暴露（name/set/binding/push/auto/size + 每 member
  offset/size/array_stride/matrix_stride/row_major），
  调用方按此填 UBO。冲突 binding、重复 binding 大声。
- **显式块**：`layout(std140,binding,set) uniform B
  {…} inst;` / 无 instance（member 全局）/
  `layout(push_constant) uniform Push {…} push;`；
  member `layout(offset=)`（对齐/重叠校验）、
  `row_major`/`column_major`（member 级覆盖块级）。
  std140 布局：scalar4/vec2 8/vec3 16对齐12长/vec4 16，
  矩阵列向量 stride16（mat3=48、mat4=64、mat2x3=32、
  row_major mat3x2=32），数组元素 stride 向上取整
  vec4（float[3]=48、vec3[4]=64、vec4[8]=128）。
  bool/bvec member 存 uint/uvec、load 时转回（Vulkan
  禁 bool 入 UBO）。member load = OpAccessChain+OpLoad，
  数组元素/矩阵列索引折进 access chain（动态索引真
  lower）。装饰：Block/Offset/MatrixStride/ColMajor|
  RowMajor/ArrayStride/DescriptorSet/Binding 全落。
- **矩阵类型与运算**：mat2/3/4 + 矩形 matCxR（float，
  列主序），构造（对角/列向量/标量列主序拼接/
  vec+scalar 混合/mat3↔mat4 截断嵌入）、
  `A*B`/`A*v`/`v*A`/`A*s`/`s*A`
  （OpMatrixTimesMatrix/Vector/VectorTimesMatrix/
  MatrixTimesScalar）、逐列分解 `A±B`/`-A`/`A/s`/
  `s/A`/`A±s`、`A==B`/`A!=B` 标量 bool、
  `m[i]`/`m[i][j]`/`m[i].xy` 读与赋值/复合赋值
  （动态列 select-chain splice）、const mat 全局、
  三元 mat、mat varying（location 按列跨占）。
  维度不匹配/矩阵 swizzle/构造元数大声 error。
- **仍 blocked 具名**：buffer(SSBO) 块、std430
  uniform、shared、sampler/image uniform 与 block
  member、struct member、block 数组、uniform
  initializer、本地数组、括号数组值动态索引；
  texture/builtin 调用、控制流、用户函数照旧。
  旧探针「uniform float/mat4 blocked」已被真 lowering
  推翻，contract/selftest 探针改 sampler+texture2D
  形态（full lit 仍 blocked，Shader.ready 不变）。
- **SwiftShader 真加载**（probe.ml，exit 0）：lit 对
  lit.vert 408w（loose 块 176B：viewProjection@0+64
  model@64+64 normal@128+48；push 块 80B mvp@0+64
  tint@64+16）/ lit.frag 384w（loose 块 96B：
  mesh_color@0+16 exposure@16+4 palette@32+64；
  explicit 块 binding1 32B gain@0+4 ambient@16+12），
  harness lit 模式带匹配 descriptor set layout
  （binding0/1 UBO）+ 80B push range + vertex input，
  `vkCreateShaderModule`/`vkCreateDescriptorSetLayout`/
  `vkCreateGraphicsPipelines` 均返回 0，损坏模块负
  探针照旧拒绝。诚实登记：SwiftShader 无 validation
  layer，空 layout 喂 lit 对管线创建也返回 0——驱动
  不校验 descriptor 兼容，证据口径仅 module+pipeline
  真加载链接，布局正确性靠 std140 自测钉值。未
  draw/回读，bob traced 唯一验收，fast/fastpl 帧不
  进 preview/台账。

残余：SSBO/std430、sampler+texture、builtin 函数库
（normalize 等）、控制流、struct、本地数组是下一批
墙；mediump 未建模照旧；WGSL frontend 未做；
spirv-val/opt 仍缺。

## GLSL math builtin lowering（线1，2027-01-01）

`src/glsl_math.rt` + `src/glsl_math_ops.rt`（+
`src/selftest_glsl_math.rt`）：非纹理 builtin 函数面真降，
自测 388→444（+56）。91 个 builtin 经
`OpExtInstImport "GLSL.std.450"`（首次使用懒导入，无 math
builtin 的模块词流不变）+ 核心 opcode 落地：

- 三角/指数/常用：radians/degrees/sin/cos/tan/asin/acos/
  atan（1/2 元）/sinh/cosh/tanh/asinh/acosh/atanh/pow/exp/
  log/exp2/log2/sqrt/inversesqrt/abs/sign（float+int 两形）/
  floor/ceil/fract/trunc/round/roundEven/mod（OpFMod）/
  min/max/clamp（float/int/uint 三形）/mix（float FMix +
  bool 选择形 OpSelect）/step/smoothstep/fma/isnan/isinf
  （OpIsNan/OpIsInf）/ldexp。
- 几何：length/distance/dot（OpDot）/cross/normalize/
  faceforward/reflect/refract（eta 标量不广播）。
- 矩阵：matrixCompMult（逐列 FMul）/outerProduct
  （OpOuterProduct）/transpose（OpTranspose）/determinant/
  inverse（方阵校验）。
- 向量关系：lessThan/lessThanEqual/greaterThan/
  greaterThanEqual/equal/notEqual（float/int/uint/bool 形，
  返回 bvec）/any/all（OpAny/OpAll）/not。
- 整数/位：bitCount/bitfieldReverse/bitfieldExtract/
  bitfieldInsert/findLSB/findMSB（int/uint 形）。
- pack/unpack 10 形 + floatBitsToInt/Uint、int/uintBitsToFloat
  （OpBitcast）；导数 dFdx/dFdy/fwidth 及 Fine/Coarse 形
  （fragment only，Fine/Coarse 声明 DerivativeControl）。

类型规则按 GLSL ES 3.00 genType + 隐式 int/uint→float，
外加一处文档化超集：标量参数广播到兄弟向量宽（GLSL 只对
min/max/clamp/mix/step/smoothstep/mod 拼了该重载；超集只
多接受、不改语义）。元数/分量数/bool/矩阵操作数/stage
错误大声 error；用户函数重定义 builtin 名大声拒绝
（同 texture 保留名规则）。自测钉词流：逐个
GLSL.std.450 指令号（Normalize 69/FClamp 43/FMix 46/
Cross 68/…）与核心 opcode 计数、懒导入负探针（无 math
无 OpExtInstImport）、确定性。

**SwiftShader 真加载**（probe.ml 新增 math 对，exit 0）：
math.vert 336w / math.frag 886w（normalize/dot/max/clamp/
pow/mix/smoothstep/cross/reflect/matrixCompMult/inverse/
determinant/packSnorm4x8/unpackSnorm4x8/fwidth/bool-mix
Select），`vkCreateShaderModule`/`vkCreateGraphicsPipelines`
均返回 0，损坏模块负探针照旧拒绝。证据口径同前：
module+pipeline 真加载链接，未 draw/回读，bob traced
唯一验收，fast/fastpl 帧不进 preview/台账。

残余 builtin 清单（34，`BLOCKED_MATH_BUILTINS` 单一数据源，
大声 blocked 点名不假降）：modf/frexp（out 参数形需指针
实参）、uaddCarry/usubBorrow/umulExtended/imulExtended、
interpolateAtCentroid/Sample/Offset（需 Input 指针 +
InterpolationFunction）、atomic* 11、memoryBarrier*/barrier/
groupMemoryBarrier 7、imageLoad/Store/Size、
EmitVertex/EndPrimitive/EmitStreamVertex/EndStreamPrimitive。
未知 builtin 名照旧 loud blocked 点名。Shader.ready 不变
（lit 全程序仍有 SSBO/struct/switch/本地数组等墙）；
WGSL frontend、spirv-val/opt 仍缺。旧探针「normalize
blocked」已被真 lowering 推翻，selftest_glsl/contract
探针改 modf 残余形。

## lit 程序喂门 census（line2，2027-01-01）

hb_pc_graphics lit 组装（options→defines/varyings/#include
闭包）经 contract 门 lowering 后喂 hb_gpu SPIR-V 消费门
（`spirv_lit_gate`，738ff95 消费门已以 8cb655e 整合）：
严格 plan + 1.0 create gate + byte round-trip + 双
validator 一致，`--spirv-module` 真
`vkCreateShaderModule`（SwiftShader CPU，无 ICD
BLOCKED exit 3）。调用方供给面如实标注：scene defines
`TONEMAP=NONE`/`FOG=NONE`/`GAMMA=NONE`（lit options
`scene_defines`；无 TONEMAP toneMap 未定义，无 FOG 时
预处理字面名比较使 `(FOG != NONE)` 真而 `(FOG == EXP)`
假——fog uniform 声明了、fog factor 钉死 0，draw 出
全 fog 色黑帧，线1 lit draw 实测后补齐此面）+ 最小
material frontend
（frontend_decl 含真 `litShaderArgsPS` chunk，
frontend_code 赋 litArgs）；standard-material frontend
组装（stdDeclarationPS/stdFrontEndPS 生成）未建，
是残余，不是已抄完。装配 executed/validated 仍
false；`Shader.ready` 已接同一 contract 门（子集内
exact text 才 ready、仍不执行），bob traced 唯一验收。
feature collection 已合并进 lit（线2）：shadow /
directional / local / directional-pcss / area-light 五套
（app-base 默认 installFeatures 集、post-order）merge
under scene collection，`lightBufferDefinesPS` 按
lights-buffer.js 逐字生成安装，clustered
cookies/shadows/area/shapes/dynamic 与 AREA_LIGHTS /
PCSS directional/local define 按 _setupLightingDefines
补齐，shadow 默认名改上游 `PCF3_32F`/`PCF3`（原
`PCF3`/`PCF` 不命中任何上游分支）；lexer 接受 float
`f` 后缀（shadow PCF chunk 的 `1.0f`，`1f`/`1.0ff`
仍 loud）。

| 变体 | VS | FS |
|---|---|---|
| default | 580w lower+gate+create | 2928w lower+gate+create（priv46） |
| dirlight（specular+uv+方向光） | 931w | 4746w |
| env-omni（ENVATLASHQ+GGX+tangent+vertexColor） | 1266w | 6773w（sampler2） |
| rich（clearcoat/sheen/iridescence/metalness/anisotropy/normals/heights/ao/ssao/skin/spot-shadow-cookie+omni） | 2525w | 卡 frontend 声明的 `dAnisotropy`（standard frontend 未建） |
| clustered（cookies） | 847w lower+gate | 组装成（21342B、missing 0），过 `TEXTURE_ACCEPT` 宏展开 + sampler 参数后卡 `struct` lowering |
| refraction（dynamic+dispersion+diffuseTransmission） | 1089w | 卡 `getGrabScreenPos()`（device grab chunk 不在 lit include 闭包） |
| morph-inst（morph pos/normal+instancing） | 983w | 2928w |
| shadow pass | 580w lower+gate | 650w lower+gate（litShadowMainPS 真 body） |
| dirshadow（方向光 cast_shadow，line7） | 931w lower+gate（同 dirlight VS） | 7450w lower+gate+create（sampler1，light0_shadowMap sampler2DShadow） |

15 个 lowered stage 共 35207w 经严格 gate，mutant
未知 opcode 门前拒绝。

## lit pipeline link/draw 真接（line1，2027-01-01）

双 stage 都 lower 的 5 对（default/dirlight/env-omni/
morph-inst/shadow）经 `spirv_lit_link` 程序级 link 后
`--lit-draw` 真画：varying 按名/location/类型对齐
（declared-but-unused 仍占 location，drop 不移位；
缺失/漂移 loud）；descriptor 程序级 binding 分配——
per-stage auto binding 两边 loose 块都落 set0/binding0
但布局不同（VS matrix_model@0 vs FS view_position@0），
linker 给 auto binding 分最小空位并重写词流 Binding
decoration（逐个验恰命中一个、重过严格 gate），
explicit binding 原样保留、撞且不兼容 loud 不静默
重编号。draw 面按 link plan 建 descriptor layout/
pool/set、uniform buffer 按 member 名填场景值
（未知 member/attribute loud 登记）、sampler 图
clear 已知色（envAtlas/skybox 灰、morph 黑、cube
6 面）、vertex input 按反射 attribute、全屏三角
854x480 回读：5 对全覆盖 409920px，中心色解析值
default 51（0.8×ambient0.25）/dirlight 102/env-omni
72/morph-inst 51/shadow 255，SwiftShader CPU exit 0，
无 ICD BLOCKED exit 3。lowering 新增 reflection 面
（`LoweredGlsl.interface_in/out` + sampler
`auto_binding`，词流不变）。残余逐项（line7 后更新）：
standard frontend 入 gate 注册（graphics 侧已落、
gate rich 仍 caller frontend）、device grab chunk
（getGrabScreenPos；header 参数宏已由 gate 展开，
见下节）、struct lowering（clustered FS 当前卡点）、
push-constant link/draw 面、cube-array sampler 真
draw（shape 已 pin，imageCubeArray feature 未在探针
device 启用）、WGSL frontend、spirv-val 缺失（结构
validator + SwiftShader 代替，非等价）。验收口径
（用户 2027-01-01）：bob traced preview 与
pc-render 出图双证据并列对照，pc-render 图入
build/pc-render 带 provenance sidecar，不进
preview/画廊/相似度台账冒充 bob。
WGSL 静态闭包 missing `cookiePS`（上游 WGSL scene
collection 注释掉该 chunk）如实登记、不拿 GLSL
body 冒充。

## lit shadow/3D/array sampler draw 面（line7，2027-01-01）

draw 面 sampler 图像从 2D/cube 扩到全部反射形态
（`sampler_image_shape` 纯分类 + selftest pin）：
sampler2D/cube/3D/2DArray/cubeArray 彩色图（array
层数 caller 场景值 4 层/2 cube、整图 clear 已知色），
shadow 四形（2D/cube/2DArray/cubeArray）建 D32 depth
图 + comparison sampler（LESS_OR_EQUAL）+
`vkCmdClearDepthStencilImage` clear depth 1.0（远平面
全 lit），barrier/view 走 depth aspect；整数 sampler
同 shape 换整数 texel format；未知类型名 loud 不替
代。gate 侧补 caller device-header 面：上游 device
prepend header 后由 GLSL 编译器展开
`SHADOWMAP_ACCEPT(name)`/`TEXTURE_ACCEPT(name)`/
`TEXTURE_ACCEPT_HIGHP(name)` 参数宏，lit include
闭包不带 header、lowering preprocessor 不收
`#define`，gate 对组装文本做同一展开（
chunk_bodies_device 的 GLSL 行）再 lowering，其余
文本不改。dirshadow 变体（方向光 cast_shadow）入
census 并真 link+draw：VS 931w / FS 7450w（sampler
参数 lowering 线2 已落），descriptor 含
light0_shadowMap sampler2DShadow；caller 面另补
light-setup define `LIGHT0_SHADOW_SAMPLE_ORTHO`
（assembly 未设时 shadow ref z 算成 0、depth-0
clear 仍全 lit，实测后补齐）+ shadowMatrix z 平移
0.5 场景值（ref 0.5）。clustered FS 推进到
`struct` 卡点。cube/array shadow 与 3D/array 彩色
形无 lit pair 覆盖，以标注 synthetic 的 shadow
sampler probe pair 真验（非 lit 程序）：
sampler2DShadow+cubeShadow+2DArrayShadow（depth
1.0、ref 0.25、comparison 读 lit=1×3）+
sampler3D+2DArray 彩色（灰 0.5×2）均值 0.8，
中心 204 解析值精确；负探针 depth clear 改 0：
dirshadow 中心 102→51（ambient）、probe 204→51，
均被判据拒绝，证 comparison 真采样真衰减。
真出图（用户 2027-01-01 新口径）：draw 几何改
32x32 grid 真网格 + dome 法线（frontend 法线改读
dVertexNormalW），`--lit-draw` 默认把每 pair
854x480 PPM 写 `build/pc-render/lit-draw-<pair>.ppm`
+ `lit-draw.txt` provenance sidecar（device 名、
SwiftShader 软件 Vulkan 非真 GPU 如实标注、中心/
角/均值），`--out` 可改 stem，落 preview/ 直接
拒绝。实测 SwiftShader：6 lit 对 + 1 synthetic
probe 对全覆盖 409920px，中心 default/morph 51、
dirlight/dirshadow 102（角 83、dome 梯度判据）、
env-omni 72（角 54）、shadow 255、probe 204；
selftest 884，`--spirv-module` 15 stage/35207w 真
create，无 ICD BLOCKED exit 3。守卫口径同步
（gpu_truth_guard）：bob traced + pc-render 双证据
并列，pc-render PPM 无 sidecar 即违规，preview/
画廊/相似度仍 bob-only 不冒充。

## struct lowering（线1，2027-01-01）

clustered FS 的 `struct` 卡点已解（上节 census 为历史
记录）：`src/glsl_struct.rt` 落地用户 struct 类型
lowering，`GlslType.struct_idx` 指向 Lowerer 注册表。
子集：`struct Name { ... };` 声明（匿名 struct、
specifier 带 declarator、函数内声明均可；成员
scalar/vector/matrix/bool/先声明的嵌套 struct，
多 declarator 成员）、构造 `Name(args)`（成员数精确、
逐成员隐式转换）、成员读 `OpCompositeExtract`、成员写
load+`OpCompositeInsert`+store（lvalue Segment 枚举化：
Swizzle/Index/Member，`.member.swizzle`、`.member[i]`、
嵌套 `.member.member` 链均通）、整 struct 赋值、
`in`/`out`/`inout` 参数与返回（含 prototype、重载按
struct 类型分发、成员 lvalue 实参 temp copyback）、
struct `==`/`!=` 逐成员比较、struct ternary 逐成员
select（OpSelect 不收 struct 结果；有副作用臂走
branch temp）、Private struct 全局（无初始化器）、
const struct 全局/本地。`OpTypeStruct` 带
`OpName`/`OpMemberName`（disasm 同步解码 MemberName
字符串）；`LoweredGlsl.structs` 计数。struct 名
translation-unit 作用域（函数内声明注册全局、
重定义/遮蔽 loud，登记残余）。

仍 loud blocked 点名行号：array 成员、sampler/opaque
成员、struct interface（in/out）变量、struct loose
uniform、struct uniform/push block 成员（std140
struct 布局未做）、arrays of structs、struct Private
全局常量初始化器、嵌套 struct specifier。类型错误
loud error：未知成员、构造元数/成员类型、struct
算术、struct 赋值类型不符、递归/重复成员/空 struct、
struct 实参无重载。

证据：selftest 480→519（`selftest_struct.rt` +39：
clustered 13 成员 ClusterLightData decode/evaluate +
spot 构造返回、VogelDiskData out/inout、嵌套/相等/
ternary/const/匿名、Private/const 全局、vertex
prototype、8 blocked + 13 error 负探针）；probe 新增
struct pair（VS 360w struct Corner helper、FS 1309w
clustered 形态 + VogelDiskData out/inout）过
SwiftShader（软件 Vulkan，非真 GPU）
`vkCreateShaderModule`/`vkCreateGraphicsPipelines`
均返回 0，损坏模块负探针照旧拒绝。clustered lit
变体下一堵墙待 hb_gpu gate census 实测，本节不宣称
clustered 整降；bob traced 仍唯一验收，struct pair
帧不进 preview/台账。

## local array lowering（2027-01-01）

clustered area/full 变体的下一堵墙 LTC ltcPS 局部数组
（`vec3 coords[4]`、`vec3 L_[3]`）已解：新增
`src/glsl_array.rt`。子集：定长声明（逗号 declarator
各自后缀、const 本地、arrays of structs/matrices/
bools）、初始化（`vec3[4](...)` 构造、unsized
`vec3 a[] = vec3[](...)` 推断长度、brace list
`{ v0, v1, }`、整数组值）、数组构造表达式
（`Struct[2](...)` 含）、索引读/写（动态/常量索引、
`a[i] += v`、`a[i]++`、链式 `a[i].x`/`a[i][j]`/
`items[i].member`）、整数组赋值、`==`/`!=` 逐元素、
ternary 逐元素 select（副作用臂 branch temp）、
`.length()`、sized 数组 `in`/`out`/`inout` 参数与
`vec3[2] f()` 返回（重载按数组长度分发）、const
数组全局（构造/brace 两种初始化，逐函数 re-lower）、
Private 数组全局（无初始化器）。SPIR-V 形态：mutable
本地 = Function `OpVariable` of `OpTypeArray`；元素
访问把整数组值 spill 到 hoisted temp 再
`OpAccessChain`+load/store（SPIR-V 无动态 composite
extract/insert），本地/参数/Private/rvalue 同一形态，
未优化。`LoweredGlsl.arrays` 计本地数组声明数。

仍 loud blocked 点名行号：多维数组、unsized 无
初始化器声明、常量表达式数组尺寸（只收正整数字面
量）、interface 数组、sampler 数组、unsized 数组
参数/返回、Private 数组全局常量初始化器、struct
array 成员（上节 arrays of structs 口径作废，本地
arrays of structs 已通）。类型错误 loud error：长度
不符、构造元数、元素类型、float 索引、数组算术/
一元运算、const 元素写。

证据：selftest 519→549（`selftest_array.rt` +29：
LTC coords/L_ 形态、声明/初始化各形态、动态索引
循环/复合/链式、整数组赋值/相等/ternary 双臂、
参数/返回/重载、struct/matrix/bool 元素、const/
Private 全局、8 blocked + 8 error 负探针；另
parenthesized uniform 数组索引由 blocked 改整降
+1）；probe 新增 array pair（VS 372w 动态索引
corner 数组、FS 1761w LTC 形态 + 动态循环 + 数组
参数/返回）过 SwiftShader（软件 Vulkan，非真 GPU）
`vkCreateShaderModule`/`vkCreateGraphicsPipelines`
均返回 0，损坏模块负探针照旧拒绝。clustered
area/full 整降已验（hb_pc_graphics
selftest_lit_census 五变体全 ready 钉词数：VS 847，
FS base 9340 / cookies 10215 / shadows 12284 /
area 18829 / full 22441；本地 hb_cli selftest ok，
graphics 449 + spirv 549，全量 census 以
pc-lit-census GitHub Action 为准不本地冒充）；
bob traced 仍唯一验收，array pair 帧不进
preview/台账，pc fast 非验收。
