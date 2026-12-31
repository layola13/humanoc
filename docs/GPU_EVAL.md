# GPU 实时后端评估（WebGPU vs Vulkan，未接入，先评估后接）

2026-12-31，用户批准重新开 GPU 评估。本节只出评估，不接线、
不改引擎、不动 bob 路径。前置文档 `docs/FANG_EVAL.md`（结论：
fangvk 本体 Vulkan 有条件 GO 先 spike、其 WebGPU 为 JS 垫片暂
NO-GO、替代 bob 验收 NO-GO；用户当时选暂不接 Fang）。本文在
其基础上把路线对比扩到「自有 GPU 后端」全选项，并补 fog 体积
实时近似与防双真相机制；与 FANG_EVAL 冲突处以本文为准，
FANG_EVAL 的 fangvk 接口映射/拆分成本仍有效、本文不重复。

**诚实口径**：静态评估。仓内现状为实读核实（hb_render/Extract、
hb_pbr/fog.rt、LIGHT/FOG/BLOOM 校准文档、AGENTS.md 铁律、
本机库文件清单）；WebGPU/Vulkan 生态判断为通用知识，未在本机
构建或运行任何 GPU 代码。性能数字一律标「估」，接入前须过
spike 门槛（文末）。

## 结论先行

| 路线 | 结论 | 一句话理由 |
|---|---|---|
| A. 原生 Vulkan（自有薄绑定或抄改 fangvk 子集）作实时预览后端 | **推荐，先 spike** | 唯一同时满足全 Rattle、无 JS、无 Python、OCaml 胶水的路线；SPIR-V 预编译进仓、运行时只链 libvulkan |
| B. 原生 WebGPU（wgpu-native / Dawn 的 C API，经 FFI） | **不推荐** | 绑定面比 Vulkan 薄一层但引入一个 C++ 级第三方运行时（Dawn/wgpu-native 二进制数 MB 级、版本追更），且 Rattle FFI 先例为零，省下的绑定成本被运行时维护面吃掉 |
| C. 浏览器 WebGPU（wasm + JS 宿主，含 fangvk vkweb 路径） | **暂 NO-GO**（同 FANG_EVAL） | JS 宿主 + rustc wasm 工具链与铁律直接冲突；除非用户批 JS 例外并定隔离口径 |
| D. GPU 替代 bob 做验收渲染/相似度打分 | **NO-GO**（同 FANG_EVAL） | bob 路径追踪是唯一验收真相；GPU 光栅化+近似体积与 bob 系统性不同源，台账口径不变 |

推荐形态不变：**同一场景源、两个后端**——bob 离线（验收真相）
+ GPU 实时（交互预览/参数 scrub），预览永不产出验收证据。
但「同一场景源」目前**还不成立**，是接入前必须先补的接缝
（见 §2，这是本次核实的新发现）。

## 1. WebGPU vs Vulkan 路线对比

### 1.1 约束面（仓内铁律，AGENTS.md）

- 全 Rattle 实现，无 Python/JS；脚本/胶水 OCaml 4.14.1；
  Rattle 一律 `--unproved`、禁证明验证；禁反射（X-macro 清单）；
  类文件/函数 ≤1000 行；生成物不进仓（preview 图唯一例外）；
  bob submodule 只读零改动；bevy 接口语义抄、wgpu/窗口后端
  **明确不抄**（AGENTS.md 许可红线节原文：执行降为 bob
  `.pipe`/`eval --fast`）——即 GPU 后端若做，是**新增执行面**，
  不是「把抄了一半的 wgpu 补完」，须用户批准后改 AGENTS.md
  该条口径（决策点 D1）。
- Rattle 工具链现状：预编译 3237c1496（CI 固定、SHA 校验），
  `tools/build.ml` 以 `rattle build --unproved` 逐 crate 编译；
  仓内**无任何 FFI/extern 先例**（grep `extern` 只有
  "external" 词面），hb_render 自述「spawns nothing and does
  no IO」，执行一律 OCaml 驱动外部进程（bob eval）。GPU 后端
  是仓内第一个进程内原生库链接 + unsafe 面，spike 必须先验
  Rattle 能否声明 extern 并链接 `-lvulkan`（fangvk 自述其
  Linux 原生可用 Rattle 编译、unsafe 集中在 fangvk——是其
  自述，本仓工具链未验，FANG_EVAL 已登记）。

### 1.2 四条路线逐项

| 面 | A. 原生 Vulkan（自有/抄改） | B. 原生 WebGPU（wgpu-native/Dawn C API） | C. 浏览器 WebGPU |
|---|---|---|---|
| 语言/铁律 | Rattle + 手写薄绑定（fangvk sys.rs 先例）或抄改其子集；shader GLSL→SPIR-V 预编译，生成脚本 OCaml 驱动 | Rattle FFI 调 C API；shader WGSL 运行时编译（naga/Tint 在运行时内） | JS 宿主整套 + rustc wasm，踩铁律，需例外 |
| 绑定成本 | Vulkan 1.0 子集约需数十个入口（instance/device/queue/swapchain 或 offscreen、buffer/image、pipeline、descriptor、command、sync）；fangvk 已证明 Rattle 可写，但其 gpu.rs 5354 行须拆 ≤1000 行模块（FANG_EVAL 成本 1） | C API 面小一个数量级（device/queue/pipeline/bindgroup 约数十个函数），但每个结构体仍需 Rattle 侧镜像布局，FFI 布局错误无证明兜底（--unproved） | 绑定成本转移为 JS 垫片维护（vkweb 32 位字流协议） |
| 运行时依赖 | 系统 libvulkan.so.1 + 驱动 ICD；无第三方运行时进仓 | wgpu-native（Rust 构建产物）或 Dawn（C++ 构建产物）二进制须随仓/随 CI 分发，版本与 WGSL 方言追更 | 浏览器即运行时，但场景序列化进 wasm + 浏览器内 GLB 解析全要新写 |
| 本机可用性（实测 2026-12-31） | **半可用**：`/usr/lib/x86_64-linux-gnu/libvulkan.so.1`（1.3.275）在，但**无 ICD**（无 `/usr/share/vulkan/icd.d/`）、无 `/dev/dri`、无 vulkaninfo/glslangValidator——当前本机跑不了任何 Vulkan 程序，须装 mesa-vulkan-drivers（llvmpipe 软件光栅）或等真 GPU 环境；spike 第一步就是验这条 | 同左且更差：wgpu-native/Dawn 本机未装，其 Vulkan 后端同样要 ICD；走 GL 后端则要 EGL/GL 驱动，本机同样未验 | 本机浏览器可跑 WebGPU 与否未验；且与本地编辑器视口形态不合 |
| CI 可用性 | render-examples.yml 现为 ubuntu-24.04、只 apt 装 ocaml-nox；加 mesa-vulkan-drivers（llvmpipe）是 apt 一行量级（估，未验包名/体积/耗时），offscreen 回读可做冒烟帧；但 CI 软件光栅帧率不代表真机，只验「能出帧不错位」 | 同左再加 wgpu-native/Dawn 产物下载与缓存（类 Rattle 预编译的 SHA 校验流程要再来一套） | CI 无浏览器 GPU 面，不做 |
| shader 工具链 | glslangValidator 预编译 SPIR-V 进仓（生成物口径须定：FANG_EVAL 成本 3）；hb_shader 现有 WGSL/WESL/SPIR-V 注册面（from_wgsl/from_spirv、magic 校验）可承接登记，但不编译 | WGSL 源码进仓、运行时编译，省预编译口径之争；代价是编译错误运行时才暴露、与「直接编直接测」节奏相悖 | WGSL/GLSL 转译在 JS 垫片内 |
| 维护面 | 自有代码、自有节奏；Vulkan 1.0 核心 API 已冻结多年，不追更；驱动差异（llvmpipe vs 真 GPU）是主要变量 | 上游活跃（wgpu/Dawn 双实现、WGSL 规范仍在演进），追更或钉版二选一，钉版则安全/驱动适配自担 | 浏览器实现差异 + JS 宿主 + wasm 工具链三面追更 |
| 能力上限 | 全：compute、storage image、ray query（需扩展+真 GPU，本机/CI 无） | WebGPU 子集：无几何着色器、无 tessellation、compute 有但限制多；对预览+体积近似够用 | 同 B 再减浏览器限制 |
| 与 Bevy 语义距离 | 远：管线/描述符全自写，hb_render 的 RenderGraph/phase 只提供队列语义 | 近：WebGPU 即 wgpu 的 API 形状，bevy_render 的管线语义映射损耗最小——但 AGENTS.md 明文不抄 wgpu 后端，语义近不等于可抄代码 | 同 B |

一句话：**B 省的是绑定行数，付的是第三方运行时 + 追更；
A 付的是一次性绑定/拆分，换的是零运行时依赖与铁律全合规。**
本仓已有「抄改不链接、底层自有」的既有口径（bevy/bob/fang
皆然），A 与之一致，B 与之相悖。C 维持 NO-GO 除非用户批例外。

### 1.3 A 路线内部：自写薄绑定 vs 抄改 fangvk 子集

- 抄改 fangvk：省 Vulkan 样板（swapchain/xcb/阴影/post 已有），
  付拆分+裁剪成本（FANG_EVAL 成本 1/2：gpu.rs 5354 行拆模块、
  游戏专用 pass 裁剪逐个核对），且其顶点格式无 UV/无切线、
  灯光只有单方向光+环境（FANG_EVAL 接口映射表）——预览要看
  皮肤纹理/多灯，仍须自写管线，抄改收益打折。
- 自写薄绑定：只写预览需要的子集（offscreen 先行、窗口后置；
  带 UV 的 PBR-lite 管线、多灯 uniform、体积 pass），行数
  可控、每模块 ≤1000 行从第一天成立；付 Vulkan 样板全自担
  （同步/内存/描述符的坑要自己踩，--unproved 无兜底）。
- 评估建议：spike 阶段两条都试一帧（见 §4），用实测行数/
  坑数定，不在纸面定。

## 2. 与 bob 验收真相关系：防双真相漂移

### 2.1 分工（不变）

| | bob（现有） | GPU 实时预览（拟） |
|---|---|---|
| 角色 | 验收真相：preview/png、150 帧 verify、相似度台账、Action 渲染 | 交互视口：轨道相机、人体参数 scrub、构图预检、fog 光柱形态预检 |
| 证据效力 | 唯一可进画廊/台账 | 永不进画廊、永不打分、永不冒充 verify；UI 明示「构图/形态预览，非验收画面」 |
| 相似度台账 | docs/SIMILARITY.md 单一数据源，构图40/光照30/颜色30，≥90 完成线 | 口径不变；预览只能帮构图与粗形态，光照/颜色分在 GPU 上看不作数（FANG_EVAL 已述） |

### 2.2 核实发现：「同一 Extract 场景源」目前不成立

实读 `crates/hb_render/src/extract.rt`：`ExtractedScene`
（frame/views/cameras/lights/parts/materials）**没有
fog/bloom/exposure/background 字段**。这些量在
`hb_plugins_bob::snapshot::BuildSnapshot` 侧（FogSpec
amount/height、render bloom/exposure），且
`build_snapshot.rt` 把 fog/exposure/bloom 填 `None`
（「caller's seam」），即 Extract→bob 这条链上它们靠
project/.humanoc 层另行注入。若 GPU 后端只消费
ExtractedScene，它看到的场景**没有雾、没有曝光、没有背景**，
与 bob 画面从源头就不是同一场景——双真相漂移不是风险，
是默认结果。接入前必须二选一（决策点 D2）：

1. **扩 Extract**：给 ExtractedScene 加 environment 面
   （fog σ/height、background 色+strength、exposure、
   bloom 强度），extract_world 从 World 组件填、build_snapshot
   改为透传（消掉 None 接缝）；bob 与 GPU 消费同一快照。
   改动面：hb_render + hb_pbr（DistanceFog→σ 已有
   to_bob_fog）+ 示例等价校验全量重跑一遍 Extract 等价。
2. **GPU 消费 BuildSnapshot**：与 pipe_writer 同一输入，
   fog 等现成；但 BuildSnapshot 是 bob 词汇（mat 预设名、
   .pipe 语义），GPU 适配层要反解 bob 语义，且人体
   morph scrub 的动态顶点不在 BuildSnapshot 形态内。

评估推荐 1：Extract 本就是「渲染相关状态的不可变快照」
（extract.rt 头注释），environment 属于渲染状态，缺位是
历史接缝不是设计意图；且 1 顺带把 bob 侧 fog 注入从
project 层收回单一数据源，bob 验收链本身也受益。

### 2.3 防漂移机制（接入时一并落地，缺一不接）

1. **单一场景源**：§2.2 方案 1 落地前 GPU 后端不许开工；
   两后端输入同为 ExtractedScene 同一 frame id，预览帧
   标注 frame id 可与 bob 帧对账。
2. **参数校准表共用**：灯光除数 998（LIGHT_CALIBRATION，
   hb_light 常量 LUX_PER_BOB_SUN_POWER 等）、fog amount=σ
   恒等（FOG_CALIBRATION，hb_pbr to_bob_fog）、bloom
   NATURAL→0.3（BLOOM_CALIBRATION）是**场景语义→物理量**
   的校准，GPU 后端必须消费同一组常量/同一换算函数，
   禁止在 GPU 适配层另写一份「看起来差不多」的系数。
   GPU 侧新增的只能是**呈现近似参数**（如体积步数、相位
   g 值），且逐项登记为近似、不回写场景源。
3. **差异登记不打分**：同机位 bob/GPU 并排帧只登记差异
   清单（哪类材质/灯光/雾形态不一致），不进 SIMILARITY
   台账、不产生任何分数；台账行尾注来源仍只认 bob/Action。
4. **负向探针**：GPU 后端对未知材质预设/灯光种类/超限
   参数大声失败或显式登记降级（仓规「不静默降级」），
   不许悄悄画错还像回事——预览画错比不画更误导调参。
5. **调参纪律**：灯光/材质/fog 密度等验收相关参数的
   最终值只认 bob 帧；GPU 预览调出的值进仓前须经 bob
   单帧或 Action 复核（现行 preview 回仓口径不变）。

## 3. fog 体积实时近似

### 3.1 参数语义锚点（已校准，不重测）

- bob `fog(amount=σ, height=h)` 是真体积散射（路径追踪，
  光束/halo 真计算；`--fast` 不画光束，FOG_CALIBRATION
  volumetric 节实测束/背景 traced 4.5× vs --fast 0.42×）。
  amount = 消光系数 σ（/m），T=exp(-σ·d) 实测 ±2%；
  height 是标高 ρ(z)=σ·exp(-z/h)，无 height=均匀。
- bob fog 无颜色面、无 absorption/scattering 分离、无
  asymmetry 面（--strict 负向探针全拒）；颜色靠
  background= 补偿（inscatter 渐近实测=目标色），相位
  实测强前向瓣、side≈back（非 HG g=0.5，其 side/back
  比约 2.4）；所有光都散射，无逐光 opt-in。
- Bevy volumetric_fog 原版：FogVolume density_factor 0.1、
  absorption/scattering 0.3/0.3 → σ_ext=0.06、σ_scat=0.03、
  asymmetry 默认 0.5、ambient 0；实现为屏幕空间 raymarch
  + shadow map 采样 + HG 相位（refs/bevy volumetric_fog
  mod.rs 自述），逐光 VolumetricLight opt-in（且当时仅
  带 shadow map 的方向光）。现台账 volumetric_fog 90±5
  （bob traced + 横肋切缝的登记偏离换来的多柱分离）。

### 3.2 三种实时方案对比

| 面 | (i) 屏幕空间 raymarch（Bevy 同法） | (ii) froxel 体积（3D 纹理注入+积分） | (iii) 切片 billboard / 光锥几何 |
|---|---|---|---|
| 机制 | 深度重建每像素射线，定步长步进，采样 shadow map 判遮挡，HG 相位，单次散射积分 | 视锥分格（典型 160×90×64 量级，估），compute 注入光照、逐层积分，合成时按深度采样 | 雾盒/光锥做半透明几何，多层切片或锥面加色混合 |
| 与 σ 映射 | 直接：步进透射率 exp(-σ·Δs)，σ=bob amount 原样；σ_scat/σ_ext 比（albedo）bob 无面，取 Bevy 0.5 或按 background 补偿色反推，登记近似 | 同左，注入项含 σ_scat、积分含 σ_ext | 无物理映射：alpha 逐层手调，与 σ 只是单调关系，换场景即失效——**违反 §2.3 校准共用**，只可作占位不可作方案 |
| height 标高 | 步进点 z 代入 ρ(z)=σ·exp(-z/h)，逐字对应 | 注入时按 froxel 世界 z 同式 | 切片 alpha 渐变近似 |
| 颜色 | inscatter 色 = background 补偿色（同一数据源），ambient 项 = background strength | 同左 | 手调色，易漂移 |
| 多光柱复现 | **可行且是三者中唯一能真分柱的**：板条缝遮挡由 shadow map 决定，缝多窄柱多窄；bob 侧靠横肋偏离才分出的 5 柱，raymarch 在原版几何（无横肋）上即可分——预览形态甚至比 bob 验收帧更接近原版，须登记「预览分柱≠验收分柱」，防拿预览当验收预期 | 可行但受 froxel 分辨率限：横向 160 格对 854 宽约 5px/格（估），窄缝柱边缘糊、柱间谷深打折；深度分层对数分布，远柱更糊 | 不可行：锥几何是逐光源一根锥，板条缝的多柱形态无从产生，除非逐缝摆几何（即把横肋偏离搬进预览，形态造假） |
| 逐光 opt-in | 天然支持（只对标记光步进），与 Bevy 语义对齐、与 bob「所有光都散射」不一致——预览须默认全光散射对齐 bob，opt-in 只作调试开关登记 | 同左 | 逐锥即 opt-in 形态 |
| 成本（估） | 854×480、64 步、单方向光：约 26M 步进采样/帧，真 GPU  trivial、llvmpipe 软件光栅大概率个位数 fps（估，未验）；半分辨率步进+上采样可减 4× | compute 注入+积分约 1M froxel/帧量级（估），真 GPU 便宜；实现复杂度最高（3D 纹理、时域重投影防闪烁） | 最便宜，实现最简 |
| 主要伪影 | 步进条纹（jitter+时域累积缓解）、深度边缘漏光、无多重散射（暗部雾偏黑，ambient 项补偿） | 漏光/光晕渗透薄遮挡、分辨率糊、时域拖影 | 排序/相交硬边、视角依赖造假 |

### 3.3 与 volumetric_fog 原版差距预估

以 (i) raymarch 为准、参数按 §3.1 锚点原样映射
（σ=0.06、σ_scat=0.03、g=0.5、ambient 0、sun 68/spot 50/
point 10 的 998 校准功率）：

- **形态**：多柱分离、柱倾角、红点 halo（point 光步进
  含 1/d² 衰减）均可复现，形态差距小于当前 bob 验收帧
  （bob 靠横肋、竖图改横图、spot 羽流非全锥，均为登记
  残余）。这是 GPU 预览对 fog 类示例的真实价值：调柱
  形态/机位时不必等 traced 帧。
- **光度**：单次散射 vs bob 路径追踪多重散射+互反射
  （bob 终参 bounces=1/2 才压住洗白），暗部与柱间谷底
  亮度系统性偏低，ambient 补偿只能对齐一个点；相位
  g=0.5（Bevy）vs bob 实测 side≈back，侧向看柱亮度
  两后端不一致——按 §2.3 只登记不打分，调参仍认 bob。
- **spot/point 体积**：Bevy 原版当时仅方向光 volumetric，
  bob 全光散射；GPU 默认全光散射对齐 bob 后，spot 锥/
  红晕形态接近 bob 帧、偏离 Bevy 原版语义，登记即可。
- 预估结论：fog 类 5 例（fog/atmospheric_fog/fog_volumes/
  volumetric_fog/scrolling_fog）预览形态可达「构图+柱形
  可信、光度仅供参考」；距离雾（前两例）raymarch 退化为
  解析式 exp(-σd) 混合即可，不必步进。**不预估相似度
  分数**——预览不打分（§2.1），给分即双真相。

## 4. 推荐路线 + spike 范围 + 成本/风险 + 决策点

### 4.1 推荐

路线 A（原生 Vulkan）+ 方案 (i)（屏幕空间 raymarch 体积），
分三节推进，每节可独立停：

1. **Spike（一节，仓外或新 crate 骨架，不接 Extract）**：
   验四件事，任一红则停并回写本文——
   (a) 本机/CI 装 mesa-vulkan-drivers 后 llvmpipe 能否
   offscreen 出帧回读（本机当前无 ICD，§1.2 实测）；
   (b) Rattle `--unproved` 能否声明 extern 并链接
   libvulkan（仓内零先例）；
   (c) 自写薄绑定 vs 抄改 fangvk 子集各出一帧三角/立方，
   比行数与坑数定 §1.3；
   (d) GLSL→SPIR-V 预编译链（glslangValidator 本机未装，
   装后 OCaml 脚本驱动、生成物进仓口径定版）。
2. **最小后端（一至两节）**：先扩 Extract environment 面
   （§2.2 方案 1，含 bob 侧透传与等价校验），再新 crate
   （拟 `crates/hb_plugins_gpu/`，扁平命名从 AGENTS.md）
   消费 ExtractedScene：带 UV 的 PBR-lite（color/metallic/
   roughness/alpha 三模式）、Area/Point/Spot/Sun 四灯
   （998 校准共用）、解析距离雾 + raymarch 体积（σ 原样
   映射）；验 3d_scene + volumetric_fog + 人体单皮各一帧，
   与 bob 同机位并排登记差异（不打分）。
3. **再决定**：编辑器视口（轨道控制/morph scrub/窗口
   swapchain——spike 与最小后端都可 offscreen 先行，
   窗口面 xcb 自写或借 fangvk）、时域累积、froxel 是否
   值得（默认不做，raymarch 够预览）、浏览器路线是否
   批 JS 例外（默认不批）。

### 4.2 成本/风险登记

- 成本量级（估）：spike 一节；最小后端适配层约 pipe_writer
  量级（FANG_EVAL 估一半，含体积 pass 后上调）；Vulkan
  样板自写则再加一至两节。维护面：自有代码 + 驱动差异，
  不追上游（fangvk 抄改即分叉、只借鉴不追更，同 FANG_EVAL）。
- 风险：(1) llvmpipe 帧率使「实时」在本机/CI 名不副实——
  真机 GPU 环境未确认前，价值定位是「形态预检」不是
  「60fps 编辑器」，人体 scrub 的 60fps 收益要等真 GPU
  验过才许宣称；(2) unsafe/FFI 布局错误在 --unproved 下
  无兜底，靠负向探针+回读帧校验；(3) 双真相漂移——
  §2.3 五机制缺一不接；(4) 预览分柱优于 bob 验收帧
  造成的预期错位（§3.2），UI 与登记双明示；
  (5) AGENTS.md「wgpu/窗口后端不抄」口径与新增 GPU
  执行面的冲突须先改规矩再写代码（D1），不先斩后奏。

### 4.3 决策点清单（等用户拍板）

| # | 决策 | 评估推荐 | 不批的后果 |
|---|---|---|---|
| D1 | 是否批准新增 GPU 实时预览执行面，并改 AGENTS.md 后端口径（bob 仍唯一验收真相） | 批，口径按 §2.1 写死 | 不开工，维持纯 bob |
| D2 | Extract 扩 environment 面（fog/background/exposure/bloom 单一数据源） | 批（§2.2 方案 1），GPU 不开工前先落 | GPU 与 bob 场景源不一致，评估结论作废 |
| D3 | 路线 A 原生 Vulkan（vs B 原生 WebGPU / C 浏览器） | A；C 维持 NO-GO 除非另批 JS 例外 | B/C 须重估运行时/例外口径 |
| D4 | spike 范围 §4.1-1 四项（含本机/CI 装 llvmpipe） | 批一节，红则停 | 无实测依据，不许直接接后端 |
| D5 | 自写薄绑定 vs 抄改 fangvk 子集 | spike 实测后定（§1.3） | — |
| D6 | 体积方案 (i) raymarch、默认全光散射对齐 bob | 批；froxel/billboard 不做 | fog 预览形态不可信，GPU 价值减半 |
| D7 | 真 GPU 环境（本机无 ICD/无 /dev/dri 现状） | 先 llvmpipe 形态预检，真机到位再验帧率 | 「实时/scrub」收益不许宣称 |
