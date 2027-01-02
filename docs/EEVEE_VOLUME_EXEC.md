# EEVEE volume / SSS 执行面（线5，eevee 分支）

语义面（grid/depth/properties/occupancy/integration/module）
+ CPU 真执行面已落；本轮补 GPU compute 真执行接线。
bob traced 仍是唯一验收真相，eevee/GPU 帧不进
preview/相似度台账。GPL 一行不抄：公式语义重实现，
GLSL 自有，LUT 数据表不抄（见 blocked）。

## CPU 落点（上一轮）

- `src/exec.rt`（599 行）：froxel 体积积分 CPU 真执行
  occupancy → properties → scattering → integration →
  resolve，合成雾场景 320×180、tile 4、64 slices →
  froxel 80×45×64，确定性。
- `src/sss_kernel.rt`（245 行）：SSS Burley 扩散核
  公式生成（无 LUT）+ 盘采样 gather CPU 求值。
- `probe.ml` + selftest：PPM 字节独立复核、SSS 解析式
  对拍（selftest 现 107，含本轮 GPU 计划/SPIR-V 5 项）。

## GPU compute 落点（本轮，只动 crates/hb_eevee_volume/ + 本文档）

五阶段真 dispatch（SSBO float 缓冲、阶段间 memory
barrier、local_size 64），与 CPU 参考逐式镜像：

- `src/gpu_plan.rt`（360 行）：自有 GLSL compute 源码
  （prelude + occupancy/scatter/integrate/resolve/
  sss_gather 五 body）、stage/dispatch 计划、params
  缓冲布局（depth mapping 经语义模块解析，不重推）。
  occupancy 逐 froxel 写 flag（1=雾盒+2=浓雾球）；
  scatter 写 source RGB + extinction RGB + thickness
  （密度场/spot 锥/遮挡软阴影/HG 相位）；integrate
  逐列 64 slice 前缀积分（scatter RGB + T RGB）；
  resolve 逐像素棋盘 floor/back-wall + 场景深度采样
  混合（线性 RGB 回读，tonemap 留 CPU 侧对拍）；
  sss_gather 128 盘采样（64 对）阶跃边缘 32 tap +
  常量场 32 tap。
- `src/gpu_spirv.rt`（665 行）：自有 SPIR-V 1.0
  compute 发射器（标量 DSL，vec3 三 lane、OpSelect
  分支、locals 循环）。为何手发：hb_pc_spirv 的 GLSL
  前端大声 blocked compute stage 与 SSBO buffer block
  （其 blocked 注册表），hb_gpu sys 面无 compute
  pipeline/dispatch 声明；本线只许改本 crate，故按
  hb_gpu 手写模块模式在本 crate 发射，GLSL 文本为
  可审计源形态（同公式同常量）。
- `src/gpu_kernels.rt`（645 行）：五 kernel 发射体，
  与 gpu_plan GLSL 逐一对应。
- `src/gpu_sys.rt`（309 行）+ `src/gpu_device.rt`
  （520 行）+ `src/gpu_run.rt`（578 行）+
  `src/gpu_main.rt`（84 行）：Vulkan 1.0 薄绑定
  （compute queue、SSBO、compute pipeline、
  vkCmdDispatch、fence、host-visible coherent 回读）、
  sentinel 预填（-777，死 dispatch 不能冒充零）、
  readback 统计与 CPU 对拍断言、PPM/report 写出。
  **偏差大声登记**：AGENTS.md 把 foreign 声明保留给
  hb_gpu::sys，但该面无 compute 入口且本线只许改本
  crate；gpu_sys 只被 gpu_main 独立二进制根引用，
  lib/main/hb_cli 永不包含、永不链 libvulkan。
  协调者合并路径：把声明移入 hb_gpu::sys 后删此文件。
- `gpu_probe.ml`（252 行）：hb_gpu 式
  interface/bodies/object → rattle imports → cc image
  (-l:libvulkan.so.1) → rattle link --image --unproved
  链（std 走预编译 .rti 缓存），SwiftShader ICD
  （/opt/meta-chromium/vk_swiftshader_icd.json，
  软件 ICD，非真 GPU、不报帧率）真跑 + OCaml 断言
  readback 数字与 PPM 字节。

## 验证（本机实测）

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest hb_eevee_volume: 107（原 102，+5 GPU 计划/
  params/GLSL 形态/SPIR-V 确定性/负探针）；probe 全 ok。
- GPU 设备 SwiftShader Device (Subzero) type=4；
  dispatch groups occupancy/scatter 3600、integrate
  57、resolve 900、sss_gather 1；SPIR-V words
  565/1695/878/1137/449；sentinel 残留 0。
- readback 对 CPU：occupied 76411 = CPU 76411
  （diff 0）；shaft/off 线性比 GPU 1.8289 = CPU
  1.8289（shaft 0.1318 / off 0.0721）；meanT GPU
  0.522993 vs CPU 0.522992；minT 0.039140 vs
  0.039139；mean byte (83.25, 86.11, 92.89) 与 CPU
  一致；SSS 阶跃 gather 32 tap 最大差 0.0，常量场
  最大差 8.3e-7。断言门槛：occupancy 差 ≤0.5%、
  shaft 比 >1.5 且离 CPU ≤10%、meanT ≤0.02、
  minT ≤0.05、SSS ≤1e-4，任一不过二进制 exit 1。
- 证据 `build/eevee-volume-gpu.ppm`（320×180，
  172815 B，与 CPU fog PPM 仅 19 字节浮点舍入差）+
  `build/eevee-volume-gpu.txt`（key=value 全统计）+
  二进制 `build/eevee-volume-gpu-bin`，均不进仓、
  不进 preview/。
- 负探针：无 ICD（VK_ICD_FILENAMES 指向不存在文件）
  → BLOCKED vkCreateInstance VK_ERROR_INCOMPATIBLE_
  DRIVER，exit 3，不回退 CPU 冒充 GPU。
- hb_cli 构建核查：`ocaml tools/build.ml hb_cli
  build/hb_cli-volume-gpu-check` ok（lib 新增
  gpu_plan/gpu_spirv/gpu_kernels 纯模块不破主构建）。

## Blocked / 残余（大声登记，不假修）

- `VolumeModule::execute` 仍恒 error（`GPU_BLOCKED`）：
  GPU 执行面在独立 gpu_main 二进制，尚未接回语义
  module 的 execute 入口（lib 不能链 libvulkan；
  接回需协调者把 compute 面并入 hb_gpu 或定
  跨 crate 形态）。
- SSS transmit LUT（上游 64 项表）数据不抄、未公式
  生成：`SSS_TRANSMIT_BLOCKED` 登记。
- SSS object-id/depth 拒绝 gather、真实场景 G-buffer
  输入：未接；本轮 gather 为合成阶跃/常量场真
  dispatch，非场景 convolve pass 冒充。
- scatter pass 内 light probe / shadow atlas 真采样：
  解析 spot + 遮挡球阴影，非 shadow map 执行。
- temporal history reprojection 真执行：语义决策表
  已在 integration.rt，GPU/CPU 执行均未接。
- 真 GPU 帧率/真显卡行为未验（SwiftShader 软件
  Vulkan 证据）；froxel 纹理（3D image）形态未做，
  本轮为 SSBO 形态（语义等价、非上游纹理布局冒充）。
- hb_pc_spirv GLSL 前端 compute/SSBO 仍 blocked：
  本轮绕行手发 SPIR-V，未改该 crate（不在本线路径）。

## 场景接线 welcome 对照（本轮，只动本 crate + 本文档）

welcome **有雾、非零通道**（不假装、也不登记为零）：
上游 exp2 fog density 0.035、背景 #263034、camera
fov 34、双 rect-spot softbox（intensity 6、range 10、
cone 40/60°、teal (0.75,1,0.95) / warm (1,0.86,0.72)、
glow emissiveIntensity 3），数据只读自
examples/playcanvas_welcome/main.rt 与 .humanoc 头，
未改 welcome 任何文件。welcome 无 SSS 材质（clearcoat
塑料身 + matte logo/cheek）：SSS 场景通道登记为
**恰好 0**（WELCOME_SSS_CHANNEL），SSS gather 仍走
同一 dispatch 入口跑合成阶跃/常量 tap，不冒充
welcome SSS。

同一接线入口：`src/scene.rt`（716 行）SceneDesc 描述符
+ 通用 CPU froxel 渲染器；GPU params 扩为 84 float
场景布局（gpu_plan::gpu_params_scene），五 kernel
（GLSL 镜像 + 手发 SPIR-V）全部改读 params、双灯、
analytic cube/softbox panel resolve——synthetic 与
welcome 只差描述符值。synthetic 描述符 CPU 渲染与
exec.rt oracle 逐项对拍（occupied/meanT/mean_rgb/
shaft 1e-6 内，selftest 钉住），GPU synthetic 数字
与上一轮逐位一致（shaft 1.8289、meanT 0.522993、
occupied 76411），参数化未回退。

welcome 映射（大声登记近似）：exp2 均匀雾 →
均匀 froxel 密度 sigma=0.035²×8=0.0098，在校准
深度 8 m 处 T 与 exp2 同为 0.9246；雾色 in-scatter
作 ambient 源 sigma×bg（复现 exp2 向背景色混合）；
softbox 为 scatter 源（HG g=0.3 上游未声明、假设
登记；range 10 截断未接）；lookAt 基预计算 view
空间位置；resolve 为 analytic 平色（cube 盒、softbox
高椭球 panel、floor/backdrop 平面），**不是 bob
shading**，构图对照 bob preview
（preview/png/playcanvas_welcome.png，854×480 traced）
仅 cube 居中 + 双 softbox + 深色 floor/backdrop
成立，圆角/五官/反射/渐变均不在本通道。

验证（本机实测，SwiftShader 软件 Vulkan，非真 GPU）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml
    build/eevee-volume-gpu-bin --scene welcome \
      --out build/eevee-volume-welcome-gpu.ppm \
      --report build/eevee-volume-welcome-gpu.txt

- selftest 107→113（+6：synthetic 描述符=oracle、
  sigma/exp2 T 对拍 + SSS 零通道、welcome CPU band、
  density=0 清空负探针、welcome params 布局、确定性）。
- welcome GPU vs CPU：occupied 173760=173760
  （230400 froxel 的 75.4%，diff 0）；meanT GPU
  0.924627 vs CPU 0.924628（清空孪生恰 1.0）；
  minT 0.885220 vs 0.885221；mean RGB
  (0.248358,0.231252,0.204324) GPU=CPU 6 位；
  glow band/off 比 32.9124 vs CPU 32.9125；
  sentinel 残留 0；SSS tap 同 synthetic
  （max diff 0 / 常量 8.3e-7）。
- 体积通道量化（CPU fog 孪生 − density=0 清空孪生）：
  mean RGB delta (−0.008471,−0.007127,−0.005943)，
  即薄雾净衰减大于 in-scatter，量级约 mean 的 3%；
  meanT 0.9246 与 exp2@8m 校准点吻合。
- 证据 build/eevee-volume-welcome-gpu.ppm（320×180，
  172815 B）+ .txt 全统计，不进仓、不进 preview/、
  不进相似度台账；bob traced 唯一验收。
- 负探针：无 ICD → BLOCKED exit 3 不回退 CPU；
  --scene car → loud Failed exit 1（不静默换
  synthetic；car volumetric 数据未接本入口，登记
  残余）。
- hb_cli 构建核查 ok（scene 纯模块不破主构建、
  不链 libvulkan）。

残余追加：car/fog 场景（vol density 0.04、
anisotropy 0.5、local spot）未接同一入口（welcome
已验证入口，car 待下一节）；analytic resolve 非
真实 G-buffer/shading；softbox range 截断、rect
形状、env IBL in-scatter 未接；其余 blocked 同上
（module execute、SSS LUT/transmit、temporal、
shadow atlas 真采样、真 GPU）。

## 合成全帧体积段 welcome 854×480（本轮）

体积段进合成帧参数链：新增 `src/composite.rt`
FrameDesc（preview 320×180 / full 854×480，tile 4、
samples 64；tile 保持上一段每像素 froxel 密度使
meanT/glow 与 320 段可比，上游默认 tile 8 是质量
旋钮、大声登记为有意选择）。帧 extent/tex/counts/
tile 与 SSS 通道权重进 GPU params 链（84→92 float，
槽位 81 宽、82 高、83–85 tex x/y/z、86 tile、
87 froxels、88 pixels、89 columns、90 SSS channel）；
五 kernel（GLSL 镜像 + 手发 SPIR-V，guard/loop 动态
limit）全部改读 params，**同一模块集**跑 preview
与 full，只差 params + dispatch 组数 + buffer 尺寸。
CPU `scene::render_scene_frame` 同帧对拍（统计 glow
band 按帧缩放，preview 恒等、数字不变）；byte 和改
u64 精确累加（f32 累加 41 万像素漂移约 0.05 mean
byte，实测抓出后修，非放宽门槛）。

welcome 全帧：exp2 fog sigma 0.0098 + 双 softbox
scatter（teal/warm、intensity 6、cone 40/60°、glow
gain 3）经 froxel compute 真 dispatch；tex
214×120×64（854/4 上取整、pad 到 856，coord_scale
854/856 同 grid 语义），froxels 1,643,520、columns
25,680、pixels 409,920；dispatch 组 occupancy/
scatter 25,680、integrate 402、resolve 6,405、
sss_gather 1；SPIR-V words 734/2930/906/2530/449。
SSS 通道登记：welcome 无 SSS 材质，params 槽 90
`sss_channel=0.000000` 与 `welcome_sss_channel=0`
双登记，gather 仍跑合成阶跃/常量 tap（max diff
0 / 8.3e-7），不冒充 welcome SSS。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml
    build/eevee-volume-gpu-bin --scene welcome \
      --frame full \
      --out build/eevee-volume-welcome-full-gpu.ppm \
      --report build/eevee-volume-welcome-full-gpu.txt

- selftest 113→120（+7 composite：帧描述符/params
  链/组数/GLSL 链/全帧 CPU band/clear 负探针/未知
  帧与 SSS 负权重 loud；新文件 selftest_composite.rt
  拆分守 1000 行）。
- welcome full GPU vs CPU：occupied
  1,240,344=1,240,344（75.5%，diff 0）；meanT GPU
  0.924560 vs CPU 0.924561（preview 0.924627，连续）；
  minT 0.884923 vs 0.884924；mean RGB GPU
  (0.247254,0.230713,0.203926)；glow band/off GPU
  32.8640 vs CPU 32.8641（shaft 0.765465 / off
  0.023292；preview 32.9124）；sentinel 残留 0。
- 体积通道量化（全帧 fog − density=0 清空孪生）：
  mean RGB delta (−0.007856,−0.008146,−0.005754)，
  清空 meanT 恰 1.0；薄雾净衰减约 mean 的 3%。
- 不回退：synthetic preview shaft 1.8289、meanT
  0.522993、occupied 76,411 不变；welcome preview
  glow 32.9124、meanT 0.924627 不变（gpu_probe
  36 项 ok，含三跑 PPM 字节 mean 对拍）。
- 证据 build/eevee-volume-welcome-full-gpu.ppm
  （854×480，1,229,775 B）+ .txt，只在 build/，
  不进仓、不进 preview/、不进相似度台账；bob
  traced 唯一验收。
- 负探针：无 ICD → BLOCKED exit 3；--frame huge →
  loud Failed exit 1；--scene car → loud Failed
  exit 1（均不静默替代）。
- hb_cli 构建核查 ok（composite/scene/gpu_plan 纯
  模块不破主构建、不链 libvulkan）。

残余（大声登记，不假修）：resolve 仍 analytic 平色
（cube 盒/softbox 椭球 panel/floor-backdrop），非
bob shading、非真实 G-buffer 深度输入，合成帧
参数链已通但与 core/deferred 的真几何帧尚未合并
（跨线接线待协调者）；其余同上（module execute
GPU_BLOCKED、SSS transmit LUT 不抄未公式生成、
SSS object-id/depth 拒绝、shadow atlas/light probe
真采样、temporal reprojection、car 场景、softbox
range/rect/env IBL、froxel 3D 纹理形态、真 GPU
帧率未验）。

## SSS 解析 LUT + car 体积光全帧（本轮）

攻两项 blocked：SSS transmit LUT 与 car volumetric。

**SSS LUT 解析重生成（不搬表）**：上游 64 项表数据
一行不抄。`sss_kernel` 由 Burley 径向 CDF 生存函数
解析导出 transmit `T(u)=exp(-u)/4+3exp(-u/3)/4`
（u=thickness/d，扩散至少 u 的能量分数），64 项
二次 warp `u=16t²` 公式生成 LUT + 线性插值查表；
4097 点扫查表 vs 解析最大误差 **0.00047195**
（门槛 0.002，selftest/probe/gpu 报告三处断言）。
CPU resolve 查生成的 Vec LUT；GPU resolve 按同一
公式重生成相邻两项再插值（两侧都不存表、不抄表）。

**SSS 解析散射通道真消费**：`channel × albedo ×
T(thickness/d) × incident`（d 由 Burley setup，
incident = 描述符灯 colour×intensity/dist² 在车身
代理中心求和，无 cone/shadow，登记近似）。params
扩 92→98 float：槽 90 SSS channel、91 thickness、
92..94 radius RGB、95..97 albedo RGB；槽 90 必须
等于场景描述符登记值，不符 loud（防漂移）。
welcome/synthetic 通道恰 0（帧逐像素不变，selftest
钉住）；car 通道 **0.65 非零**——上游 car 无 SSS
材质声明，这是登记在案的解析测试材质（红深
radius 0.55/0.32/0.22、albedo 0.85/0.45/0.35、
thickness 0.18），不冒充上游真值。SSS-off 孪生
量化：全帧 mean RGB delta
(+0.004879, +0.000142, +0.000047)，红深序成立。

**car 体积光真参数**（只读
examples/playcanvas_car/main.rt + .humanoc 头）：
vol density **0.04**、anisotropy **0.5**、height
falloff 0、ambient intensity **0**（ambient 源恰
零，只剩双头灯光束）、max distance 30、local spot、
local intensity **0.24**（BEAMS_LIT）、头灯 colour
(0.85,0.92,1) intensity 10（froxel 有效强度
10×0.24=2.4）cone 12/28°、host 相机 fov 39
lookAt 基预计算 view 空间位置、背景
(0.02,0.02,0.025)。density 映射为均匀 froxel
sigma；resolve 车身为红色 analytic cube 代理 +
floor/backdrop 平色，**不是 bob shading、不是
CarConcept GLB**；strip area light / env IBL 非
volumetric 源（local spot only）不进 scatter。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml
    build/eevee-volume-gpu-bin --scene car --frame full \
      --out build/eevee-volume-car-full-gpu.ppm \
      --report build/eevee-volume-car-full-gpu.txt

- selftest 120→**130**（+10 selftest_car_sss：
  transmit 解析点/LUT 形状误差/散射通道/car 真
  参数/params 链/GLSL+SPIR-V 消费/beam band/SSS
  孪生/clear 孪生/全帧 CPU；probe 另加 OCaml 独立
  解析对拍 T(1)=0.62936831、LUT 查表 0.62938893）。
- car full GPU vs CPU：occupied
  **975,346=975,346**（diff 0）；meanT GPU
  **0.547655** vs CPU 0.547654；minT 0.287313 vs
  0.287312；beam/off GPU **6.7365** = CPU 6.7365
  （beam 0.108510 / off 0.016108）；mean RGB GPU
  (0.044054,0.018055,0.020889) = CPU 六位一致
  （SSS 两侧真消费）；sentinel 残留 0；resolve
  SPIR-V 2530→3744 words；SSS gather tap 同前
  （max diff 0 / 常量 8.3e-7）。
- 体积通道量化（fog − density=0 清空孪生）：
  mean RGB delta (−0.015840,−0.009542,−0.011525)，
  清空 meanT 恰 1.0；密度 0.04 下净衰减为主，
  光束为局部增亮（beam band 6.74×）。
- 不回退：synthetic shaft 1.8289 / meanT 0.522993 /
  occupied 76,411 不变；welcome preview glow
  32.9124、welcome full glow 32.8640 / meanT
  0.924560 不变（gpu_probe 全 ok，含未知场景
  loud exit 1 负探针；无 ICD → BLOCKED exit 3
  口径不变）。
- 证据 build/eevee-volume-car-full-gpu.ppm
  （854×480，1,229,775 B）+ .txt 全统计，只在
  build/，不进仓、不进 preview/、不进相似度台账；
  bob traced 唯一验收。图面如实：暗展厅棋盘
  backdrop/floor + 左侧双头灯 panel 与 faint 光束
  + 红色车身 cube 代理（SSS 增亮），非真车模。

残余（大声登记，不假修）：SSS object-id/depth
拒绝 gather 与真实 G-buffer 输入未接（gather 仍
合成阶跃/常量 tap）；SSS incident 无 cone/shadow/
法线项；car resolve analytic 代理非 GLB/shading，
strip/env/planar/bloom 未进本通道；其余同上
（module execute GPU_BLOCKED、shadow atlas/light
probe 真采样、temporal reprojection、froxel 3D
纹理形态、真 GPU 帧率未验）。SSS transmit LUT
与 car volumetric 两项 blocked 本轮解除。

## froxel × shadow atlas 耦合（本轮）

攻 blocked「scatter pass 内 shadow atlas 真采样」：
welcome/car 的 froxel scatter 不再用解析遮挡球软影，
改采样真烘焙的 per-light 深度 shadow atlas。

**形态**：新模块 `src/shadow_map.rt`（372 行）。每灯
一张 128×128 深度 tile、双灯并排一个 SSBO
（32768 float），texel = 灯到最近遮挡物的欧氏距离；
shadow frustum = 灯的真外锥（welcome softbox 60°、
car 头灯 28°，tan 由描述符 cone cos 导出）；遮挡物
= 解析 cube/车身 box（welcome cube_half 0.42、car
0.8）+ 地板平面，**不是真 GLB 几何的 shadow map**
（与 resolve 同一代理，登记残余）；cube 与球代理同体
不双计。scatter 逐 froxel 投影进灯帧、3×3 PCF 比较
stored+bias(0.03) 与 froxel 距离，lit 分数经 0.08
floor 映射（与旧解析影同 floor）。模式链：
SceneDesc.shadow_mode 0=off（量化孪生）/1=解析球
（synthetic，exec oracle 钉住不变）/2=atlas
（welcome/car）；未知模式 params/render 双大声。
params 扩 98→118 float（98 mode、99 res、100 bias、
101 floor、102+li*8 right/up/tan/far）；scatter
binding 3 = atlas buffer（stage bindings 3→4），
GLSL 镜像 + 手发 SPIR-V（scatter 5007 words）与 CPU
`sample_atlas` 逐式镜像，同一烘焙 atlas 两侧共用。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 130→**138**（+8 selftest_shadow：模式登记/
  灯帧正交+真锥 tan/烘焙占用+确定性/采样 lit-shadowed/
  PCF 边分数/car 地板影/params 链+坏模式大声/双场景
  孪生量化）；probe 全 ok，gpu_probe 50 项 ok。
- welcome full 854×480 GPU=CPU 六位一致：occupied
  1,240,344 diff 0、meanT 0.924560/0.924561、glow
  32.9406/32.9407（解析球时代 32.8640）、mean RGB
  (0.247220,0.230760,0.203914)；atlas 占用
  9866/9580 texel（/16384）、min_depth 1.755/1.549。
  shadow 孪生量化（on−off）：mean RGB delta
  (−0.000093,−0.000290,−0.000077)，meanT 孪生恒等
  0.924561——薄雾 sigma 0.0098 下遮挡量级如实小。
- car full 854×480 GPU=CPU 六位一致：occupied
  975,346、meanT 0.547655/0.547654、beam 6.7378
  （解析球 6.7365）、mean RGB
  (0.044052,0.018052,0.020886)；atlas 占用
  11136/11264、min_depth 1.050/0.841。孪生 delta
  (−0.000002,−0.000003,−0.000003)：如实登记——车身
  在头灯后方、光束向前，真实遮挡只有地板切光束
  下缘，耦合量级本就微小，不注水放大。
- 不回退：synthetic shaft 1.8289、meanT 0.522993、
  occupied 76,411 逐位不变（mode 1 解析球）；welcome
  preview glow 32.982（原 32.9124，atlas 换影的真
  变化）；SSS gather/LUT 数字不变；sentinel 0。
- 证据 build/eevee-volume-{welcome,car}-full-gpu.ppm
  （854×480，1,229,775 B）+ .txt（含 shadow_* 全
  统计），只在 build/，不进仓/preview/台账；bob
  traced 唯一验收。负探针：无 ICD → BLOCKED exit 3
  不回退 CPU。hb_cli 构建核查 ok（shadow_map 纯
  模块不破主构建、不链 libvulkan）。

残余（大声登记，不假修）：遮挡物是解析 box+地板
代理、非真 GLB shadow map（真几何深度渲染待跨线
几何帧合并）；light probe 真采样仍未接（本轮只解
shadow atlas）；其余同上（module execute
GPU_BLOCKED、SSS object-id/depth 拒绝、temporal
reprojection、froxel 3D 纹理形态、真 GPU 帧率
未验）。scatter shadow atlas 一项 blocked 本轮解除。

## froxel-glow bloom feed + core 收敛 + compose 复测（线5）

resolve 导出 integrated in-scatter 图单独喂 bloom stage
（scene/panel emissive 不进、不与 post/core bloom 双计）：
soft-threshold bright pass thr 0.014/knee 0.007 + 五级
ring-gather halo（半径 2..32px）+ centre bright-core
项（soft excess 高于 core thr 0.032/knee 0.007、gain
1.8 在 intensity 内、rational soft rolloff cap 0.012
收敛 linear-core 过冲、ring intensity 2.2→2.35 部分
恢复），HDR tonemap 前合成；CPU `bloom.rt` 单源常数 →
GPU bloom stage（params 126 float，bloom 链 118..125，
SPIR-V 10962w）。factorial legacy/lincut/rollonly/
core-off/glow-off 在 probe（lincut 压 mean/coverage，
已拒）。

compose 复测（各线 overshoot 收敛后，头 72dcda9 起，
SwiftShader 软件 Vulkan 非真 GPU、854×480，probe +
gpu_probe 全绿复跑）：

- welcome：occupied GPU=CPU=1,240,344 diff 0；meanT
  0.924560/0.924561；glow 32.9406/32.9407；bright
  43768、core 2460；halo mean_g GPU=CPU=0.002222、
  max 0.090934/0.090932（legacy linear 0.112840、
  pre-core 0.066007）、cover 38779/38777、halo
  max_diff 4.11e-6、byte_delta 0.6947、changed
  23701；glow-off byte_delta 0、changed 0。
- car：occupied GPU=CPU=975,346 diff 0；meanT
  0.547655/0.547654；beam 6.7378=CPU；bright 1232、
  core 240；halo mean_g GPU=CPU=0.000098、max
  0.094702=CPU（legacy 0.153921、pre-core
  0.063918）、cover 1371=CPU、halo max_diff
  8.2e-7、byte_delta 0.0779、changed 2245；
  glow-off byte_delta 0、changed 0。
- 小回归修复：gpu_probe halo max_diff 门 0.002 过松
  （实测 ≤4.11e-6），收紧至 1e-5 作回归锁；本节
  回填（此前 bloom/core 数字只在 README）。
- 证据 build/eevee-volume-{welcome,car}-full-gpu.ppm
  + .txt，只在 build/，不进 preview/台账；bob traced
  唯一验收。残余同上：ring gather 非 mip pyramid、
  light-probe/module-execute/temporal 大声 blocked、
  真 GPU 帧率未验。

## volume light-probe 执行（线5，本轮）

攻残余「scatter pass 内 light probe 真采样」：welcome
froxel scatter 的间接项不再是场景常数 ambient，改采样
烘焙辐照度探针网格。

**防双计契约**：探针**替换**常数 ambient、从不叠加；
探针不含直射能量（直射仍只有 shadow atlas × HG 一条
路）；bloom 喂入仍是 integrated in-scatter 图单独导出
（scatter-only，panel/scene emissive 归 post/core，
不双计）。烘焙逐通道均值归一（网格均值因子恰 1），
总 ambient 能量守恒、只改空间分布。

**形态**：新模块 `src/light_probe.rt`（5×3×5=75 探针，
覆盖 volume box）+ `src/gpu_light_probe.rt`（SPIR-V
三线性采样，gpu_kernels 1000 行上限拆分）。烘焙因子 =
地板反弹（近 floor_y 强）+ 背景梯度（scene_base/slope）
+ cube 代理体色反弹，逐通道归一。SceneDesc.probe_mode：
welcome=1 网格 / synthetic=0 常数（exec oracle 钉住）/
car=0（上游 ambient intensity 0，烘焙恰零网格、不
发明间接光）；未知模式 render/params 双大声。params
扩 126→352 float（126 mode、127..352 网格 RGB），
GLSL `probe_sample` 镜像 + 手发 SPIR-V 与 CPU
`sample_probes` 逐式同权同索引，同一烘焙网格两侧共用。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率，
854×480 全帧）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 166→**176**（+10 selftest_light_probe：模式
  登记/均值因子=1 能量守恒/空间变化/确定性/三线性
  节点精确+盒外 clamp/近 cube 橙色调+地板反弹/
  car 零网格/params 链+GLSL/SPIR-V sane/孪生量化/
  坏模式大声）；probe + gpu_probe 全绿（gpu 55 项 ok）。
- welcome 探针因子 min **0.880620** / max **1.398590** /
  mean **1.000000**；孪生（网格 − 常数 ambient，
  preview）max delta **0.000467**、mean delta G
  **+0.000131**（能量守恒下空间再分布的真量级，
  froxel 加权均值略升，如实登记不注水）。
- welcome full GPU=CPU 六位一致：occupied
  1,240,344 diff 0、meanT 0.924560/0.924561、mean RGB
  (0.247350,0.230901,0.204040) 双侧同、glow
  32.7737/32.7738（常数 ambient 时代 32.9406）；
  bloom 随 scatter 喂入更新：bright 45332、core 2520、
  halo mean_g GPU=CPU=0.002283、max 0.091299/0.091297
  （diff 4.1e-6）、cover 39984/39981、byte_delta
  0.7244；glow-off 仍恰 0（不双计门不变）。
- 不回退：synthetic shaft/meanT/occupied 不变（模式 0
  常数 ambient，oracle 钉住）；car 全数字逐位不变
  （beam 6.7378、mean RGB (0.044052,0.018052,0.020886)、
  bloom bright 1232/cover 1371）；SSS gather/LUT 不变；
  sentinel 0。
- 证据 build/eevee-volume-{welcome,car}-full-gpu.ppm
  + .txt，只在 build/，不进 preview/台账；bob traced
  唯一验收。负探针：无 ICD → BLOCKED exit 3 不回退
  CPU；probe_mode=7 render/bake/params 三处大声。

残余（大声登记，不假修）：探针烘焙自解析代理（地板/
背景/cube 体色），非捕获场景 cubemap / 真 GI 烘焙；
探针无方向性（标量辐照度，无 SH 系数）；其余同上
（module execute GPU_BLOCKED、SSS object-id/depth
拒绝、temporal reprojection、bloom ring 非 mip
pyramid、froxel 3D 纹理形态、真 GPU 帧率未验）。
scatter light-probe 一项残余本轮解除。

## volume light-probe SH L1 方向性执行（线5，本轮）

攻残余「探针无方向性（标量辐照度，无 SH 系数）」：
welcome froxel scatter 的间接项从标量网格升级为
方向 SH L1 网格，CPU/GPU/GLSL 三面同式真执行。

**形态与推导**：入射辐亮度 `L(u)=(DC + A·u)/4π`
（ambient 单位，u=指向间接源的单位方向，DC=原标量
网格值逐位不变，A=逐探针逐通道 L1 向量）。A 由与
DC 相同的解析项 share 加权烘焙：地板反弹自下方
(0,-1,0)、背景 env 自前方上方 (0,1/3,-√8/3)、
cube 体色反弹朝 cube 中心，0.52 基底各向同性；
`|A|≤DC`（三角界 + 0.95 钳）保证任意 u 下
`L(u)≥0`。scatter 消费 HG 相位精确卷积
`∫L(u)p(u·v)du=(DC+g·A·v)/4π`（HG 的 l=1
Legendre 系数恰为 g，v=视线方向与直射 cos 同
约定）：g=0 恰还原标量网格，球面平均能量不变，
方向性只再分布不增能。**防双计不变**：探针仍
替换常数 ambient、不含直射能量（直射仍 shadow
atlas × HG 一条路），bloom 喂入仍 integrated
in-scatter 单独导出、glow-off 恰 0。

**接线**：probe_mode 新增 2=SH（welcome 注册 2；
1=标量留作孪生对照；synthetic/car 0 不变，car
ambient 0 烘焙 DC+L1 恰零）。params 352→**1027**
float（DC 块 127..352 不动，L1 块 352..1027，
逐探针/通道 xyz 共 675）；CPU `sample_probes_sh`
（g 越界/非有限 view 大声）、GLSL `probe_sample`
与手发 SPIR-V `gpu_light_probe` 三线性同权同索引
镜像；scatter SPIR-V 8731 words。未知 mode
render/bake/params 三处大声（负探针）。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率，
854×480 全帧）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 176→**179**（+3：SH moment 界+逐探针
  |A|≤DC、g=0 恒等+反向反对称+前/下方向增亮+
  坏 g/view 大声、SH-vs-标量帧孪生）；probe +
  gpu_probe 全绿（gpu 新增 welcome SH chain /
  car 零 payload 两项）。
- welcome 探针 moment mean **0.183655** / max
  **0.294456**（≤0.95 界内）；中心点 DC_G
  0.430712、fwd(-z,g=0.3) 0.436797、back(+z)
  0.424627，反对称和=2·DC（能量守恒实测）；
  L1 payload max|A| **0.137492**。
- welcome full GPU=CPU 六位一致：occupied
  1,240,344 diff 0、meanT 0.924560/0.924561、
  mean RGB (0.247368,0.230944,0.204095) 双侧同
  （标量时代 (0.247350,0.230901,0.204040)）、
  glow 32.7336/32.7337（标量 32.7737）；bloom 随
  scatter 喂入更新：bright 45824、core 2524、
  halo mean_g GPU=CPU=0.002301、max
  0.091377/0.091374、cover 40344/40341、
  byte_delta 0.7335；sentinel 0。
- 孪生量化（preview，SH − 标量）：max delta
  **0.000112**、mean delta G **+0.000038**，
  occupied/meanT 恰不变——方向性真量级如实小
  （g=0.3 × moment ~0.18 × ambient 份额），不注水。
- 门重校登记：probe bloom cover 历史 pin
  （39415×1.02，常数 ambient 时代 scatter）被 SH
  喂入合法顶破（cover 39981 标量→40341 SH，
  同 feed core-off 孪生亦 40341）；cover 门改同
  feed core-off 孪生口径（测 core 吹胀而非喂入
  漂移），pre-core max pin 不变。
- 不回退：synthetic shaft 1.8289 / meanT 0.522993 /
  occupied 76,411 逐位不变（mode 0）；car 全数字
  逐位不变（beam 6.7378、mean RGB
  (0.044052,0.018052,0.020886)、bloom bright
  1232/cover 1371、SH payload 恰 0）；SSS
  gather/LUT 不变；glow-off 恰 0。
- 证据 build/eevee-volume-{welcome,car}-full-gpu.ppm
  + .txt（含 probe_mode/probe_sh_max_abs/
  probe_param_floats），只在 build/，不进
  preview/台账；bob traced 唯一验收。负探针：
  无 ICD → BLOCKED exit 3 不回退 CPU；mode=7
  render/bake/params 大声；g=1.5/view 非有限大声。
  hb_cli 构建核查 ok（light_probe 纯模块不破
  主构建、不链 libvulkan）。

残余（大声登记，不假修）：SH 只到 L1（无 L2+），
烘焙自解析代理非捕获 cubemap/真 GI；其余同上
（module execute GPU_BLOCKED、SSS object-id/depth
拒绝、temporal reprojection、bloom ring 非 mip
pyramid、froxel 3D 纹理形态、真 GPU 帧率未验）。
探针方向性一项残余本轮解除。

## volume light-probe SH L2 方向性执行（线5，本轮）

攻残余「SH 只到 L1（无 L2+）」：welcome froxel scatter
的间接项从 SH L1 网格升级为 SH L2 网格，CPU/GPU/GLSL
三面同式真执行；captured cubemap GI bake 仍残余（下）。

**形态与推导（非拟合旋钮）**：入射辐亮度
`L(u)=(DC + A·u + uᵀBu)/4π`，B 对称无迹四极
（存 5 分量 Bxx/Byy/Bxy/Byz/Bxz，Bzz=−Bxx−Byy）。
每个方向项（share s=term/raw、朝源单位方向 d）取
lobe `K(μ)=3/4(1+μ)²`（μ=d·u、球面平均 1）权重
2s/3 加各向同性余量 `1−Σ2s/3`。K 精确展开
（二次多项式、无截断）`1+3/2μ+1/2P₂(μ)`，故混合
逐项复现 DC 与 `A=DC·Σs·d`（L1 算术序不变、mode 2
孪生数字不变），新增 `Q(u)=DC/3·Σs·P₂(d·u)`，即
`B=DC/2·Σs(ddᵀ−I/3)`。底层混合 manifestly ≥0 故
L(u)≥0；share 离开 [0, 3/2] 和界（余量变负）bake
大声失败，不静默烘焙。scatter 消费 HG 精确卷积
l=2 系数 g²：`DC + g·A·v + g²·vᵀBv`；g=0 恰标量
网格、去 g² 项恰 L1，球面平均能量不变。**防双计
不变**：探针仍替换常数 ambient、不含直射能量（直射
仍 shadow atlas × HG 一条路），bloom 喂入仍
integrated in-scatter 单独导出、glow-off 恰 0（bloom
数字随 scatter 喂入微移，见下，非双计）。

**接线**：probe_mode 新增 3=SH L2（welcome 注册 3；
2=L1、1=标量留作孪生对照；synthetic/car 0 不变，car
ambient 0 烘焙 DC+L1+L2 恰零）。params 1027→**2152**
float（DC 127..352、L1 352..1027 不动，L2 块
1027..2152，逐探针/通道 5 分量共 1125）；CPU
`sample_probes_sh2`（g 越界/非有限 view 大声）、GLSL
`quad5`+`probe_sample` 与手发 SPIR-V
`gpu_light_probe` 三线性同权同索引镜像；scatter
SPIR-V 8731→13395 words。未知 mode（含 4）
render/bake/params 三处大声。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率，
854×480 全帧）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 179→**183**（+4：L2 quad 界+逐探针/通道
  16×9 方向扫 L(u)≥0、求值恒等 g=0 标量/L2−L1 偶
  函数 v 与 −v 同值/g 加倍差 ×4/坏 g·view 大声、
  L2-vs-L1 帧孪生、share 界负探针负 share 与
  share-sum>3/2 双大声）；probe + gpu_probe 全绿。
- welcome quad 比 |B|_F/DC mean **0.075103** / max
  **0.130613**（推导界 0.6124 内）；L2 payload
  max|B| **0.046092**（L1 max|A| 0.137492 不变）；
  中心点 DC_G 0.430712、L2 fwd(−z,g=0.3) 0.436128、
  back(+z) 0.423958，均值偏 DC −0.000669 恰偶 g²
  项（L1 fwd/back 0.436797/0.424627 均值=DC 不变）。
- welcome full GPU=CPU 六位一致：occupied
  1,240,344 diff 0、meanT 0.924560/0.924561、mean
  RGB (0.247365,0.230941,0.204094) 双侧同（L1 时代
  (0.247368,0.230944,0.204095)）、glow
  32.7373/32.7374（L1 32.7336）；bloom 随 scatter
  喂入更新：bright 45806、core 2523、halo mean_g
  GPU=CPU=0.002300、max 0.091372/0.091369（diff
  4.11e-6）、cover 40326/40321、byte_delta 0.7329；
  sentinel 0。
- 孪生量化（preview，L2 − L1）：max delta
  **0.000012**、mean delta G **−0.000002**，
  occupied/meanT 恰不变——g²=0.09 × quad 比 ~0.075
  的真量级如实小，不注水。
- 不回退：synthetic shaft 1.8289 / meanT 0.522993 /
  occupied 76,411 逐位不变（mode 0）；car 全数字
  逐位不变（beam 6.7378、mean RGB
  (0.044052,0.018052,0.020886)、bloom bright
  1232/cover 1371、L1+L2 payload 恰 0）；SSS
  gather/LUT 不变；glow-off 恰 0。
- 证据 build/eevee-volume-{welcome,car}-full-gpu.ppm
  + .txt（含 probe_mode/probe_sh_max_abs/
  probe_sh2_max_abs/probe_param_floats），只在
  build/，不进 preview/台账；bob traced 唯一验收。
  负探针：无 ICD → BLOCKED exit 3 不回退 CPU；
  mode=4/7 render/bake/params 大声；share 界大声。
  hb_cli 构建核查 ok（light_probe 纯模块不破主
  构建、不链 libvulkan）。

残余（大声登记，不假修）：SH 只到 L2（无 L3+），
烘焙自解析代理非捕获 cubemap/真 GI（cubemap GI
bake 仍未做，本轮攻的是 SH L2 一项）；其余同上
（module execute GPU_BLOCKED、SSS object-id/depth
拒绝、temporal reprojection、bloom ring 非 mip
pyramid、froxel 3D 纹理形态、真 GPU 帧率未验）。
探针 L2 方向性一项残余本轮解除。

## SSS object-id/depth rejection gather（线5，本轮）

攻残余「SSS object-id/depth 拒绝 gather 未接」：屏幕空间
SSS 盘采样不再跨轮廓渗光。样本接受条件 = 与中心像素
同 object-id 且 |depth 差| ≤ 阈值 0.5（自有登记值，
`SSS_REJECT_DEPTH_THRESHOLD` 单源）；拒绝样本辐射与权重
一并剔除、接受权重重归一——能量守恒：常量场无论拒绝
多少权重仍恰还原常量，阶跃边保持锐利；全拒绝时回退
中心辐射、accepted_fraction=0 可审计，永不 0/0。
语义按公开屏幕空间 SSS 模型重实现，GPL 一行不抄、
无 LUT 数据。**防双计不变**：拒绝只改 SSS gather 权重，
不新增能量源；bloom 喂入仍 integrated in-scatter 单独
导出（本轮 bloom 数字逐位不变，见下）。

**形态**：`sss_kernel` 新增 `gather_rejected`（显式
surface taps：radiance/object_id/depth）+ 合成 G-buffer
面 `gather_step_edge_surface`（亮侧 object 1/depth 2、
暗侧 object 2/depth 5；`object_split=false` 时同 id
只剩深度臂）与 `gather_constant_surface`（盘偏移符号
分中心/远物体）。GPU SSS taps 64→**128**（新模块
`gpu_sss.rt`，gpu_kernels 1000 行上限拆分）：0..32
plain 阶跃、32..64 plain 常量（算术序不变、逐位孪生）、
64..96 拒绝阶跃、96..128 拒绝常量；GLSL 镜像 +
手发 SPIR-V（625 words，dispatch groups 1→2）与 CPU
逐式同权。`gpu_sss::sss_tap_audit` 做四模式 CPU/GPU
对拍进 gpu_run 报告+断言。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率，
854×480 全帧 welcome/car 同跑）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 183→**189**（+6 selftest_sss_reject：锐边
  vs plain 渗光、id/深度双臂分离+宽阈值还原 plain、
  常量重归一、全拒绝回退+阈值边界含等号、负探针
  阈值负/NaN/长度不符/非有限 tap/坏 d 大声、GLSL/
  SPIR-V/stage 链）；probe 72 ok、gpu_probe 60 ok。
- CPU（256 对盘采样）：x=+0.1d 拒绝值 **0.000000**
  vs plain **0.437497** 渗光，accepted_fraction
  **0.562498**；常量 0.7 拒绝半盘后 **0.699997**
  （f32 权重和舍入，门 1e-5）、accepted **0.499998**。
- GPU=CPU 六位：reject tap max diff **0.00000000**、
  reject-const max diff **0.00000048**、bleed
  **0.00000000**、plain centre 0.437500、reject centre
  恰 0、accepted centre 0.562500；plain taps diff
  0 / const 8.3e-7 不变。
- 不回退：welcome occupied 1,240,344、meanT
  0.924560/0.924561、bloom bright 45806/cover 40326；
  car occupied 975,346、meanT 0.547655、bloom bright
  1232/cover 1371——与 SH L2 轮逐位一致（拒绝不进
  scatter/bloom 喂入，无双计）；sentinel 0。
- 证据 build/eevee-volume-{welcome,car}-full-gpu.ppm
  + .txt（含 gpu_sss_reject_* 全统计），只在 build/，
  不进 preview/台账；bob traced 唯一验收。负探针：
  无 ICD → BLOCKED exit 3 无帧不回退 CPU。hb_cli
  构建核查 ok（gpu_sss 纯模块不破主构建、不链
  libvulkan）。

残余（大声登记，不假修）：拒绝 gather 的 surface 面是
合成 G-buffer 替身，真场景 per-pixel object-id/depth
喂入未接（analytic resolve 无 G-buffer，待跨线几何帧
合并）；SH 只到 L2（无 L3+）、探针烘焙自解析代理非
捕获 cubemap/真 GI；其余同上（module execute
GPU_BLOCKED、temporal reprojection、bloom ring 非 mip
pyramid、froxel 3D 纹理形态、真 GPU 帧率未验）。
SSS rejection 执行一项残余本轮解除。

## SSS rejection 接真场景 G-buffer id/depth（线5，本轮）

攻残余「拒绝 gather 的 surface 面是合成 G-buffer 替身，
真场景 per-pixel object-id/depth 喂入未接」：新模块
`src/gbuffer.rt`（589 行）从同一 SceneDesc 几何物化
per-pixel id/depth/radiance 场——floor/backdrop/body
cube/双 emissive panel 最近命中、命中序与 flat radiance
与 composite resolve 逐式一致（含 car body 上 SSS
surface channel），id 分 backdrop0/floor1/body2/
panel3,4，depth=view depth。radiance 真值自证：
materialised rgb 与 density=0 清空孪生 hdr（scatter 0、
T 1，hdr 即 resolve scene colour）逐像素差 ≤1e-6
（selftest 钉住）。**口径大声登记**：这是本线 analytic
几何的真场（welcome cube/softbox、car 车身 cube 代理），
不是 GLB/deferred 跨线帧——跨线 G-buffer 合并仍残余，
body 仍 analytic 代理不冒充真车模。

**gather**：Burley 盘采样 scale 2px/d（外层半径 ~25px，
足以跨轮廓）、最近像素 tap、帧外 tap 拒绝不 clamp
（clamp 会在帧边发明同物体辐射）；接受 = 同 id 且
|depth 差| ≤ 0.5（既有单源阈值），拒绝辐射+权重同剔、
接受权重重归一，全拒绝回退中心。全场审计
`gather_audit`：每像素 rejected/plain/constant 三跑；
no-bleed 界 = rejected 值必须落在接受的同物体 tap
辐射区间 [same_min, same_max] 内（凸组合界，跨轮廓
漏光必破界），f32 舍入 overshoot 实测 ≤2.62e-6、
界门 1e-5。plain−rejected 于轮廓像素 = plain 跨轮廓
漏光量。GPU：SSS stage bindings 3→5（binding3 场
lum/id/depth、binding4 探针中心索引），输出
128 合成 tap（算术序不变）+ 256 场探针 + 256 常量孪生
= 640，探针半数轮廓像素半数内点网格（确定性选择）；
GLSL 镜像 + 手发 SPIR-V 1104w，groups 2→10。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率，
854×480 全帧 welcome/car）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 194→**202**（+8 selftest_gbuffer：welcome
  census/depth/panel>body 亮度、radiance=resolve 真值、
  welcome/car 全场审计、阈值双臂（宽阈值 depth 臂关
  id 臂仍守界、零阈值常量仍守恒）、探针选择、负探针
  阈值负/NaN/中心越界/探针数坏/坏 SSS 描述符大声、
  GPU chain）；probe 77 ok、gpu_probe 64 ok。
- welcome full 场：body 18906 / panel 30075 / floor
  164616 / backdrop 196323 px，depth 1.802723..11，
  轮廓像素（盘达异物体）85326；plain 漏光 max
  **1.351558** / mean **0.100829**，rejected 界违规
  **0**（overshoot max 2.62e-6），constant 场 max err
  **8.3e-7**，id 拒绝 tap 869290、depth 拒绝
  1106282，accepted mean 0.952947/min 0.257812。
- car full 场：body 31350 / panel 1347 / floor 168851 /
  backdrop 208372，depth 2.631718..30，轮廓 54650；
  plain 漏光 max **1.238574** / mean **0.028917**，
  界违规 **0**（overshoot 1.19e-6），constant err
  8.3e-7，id 拒绝 603430、depth 拒绝 2579304，
  accepted mean 0.929867。
- GPU=CPU：场探针 max diff **0.00000000**、常量探针
  diff 0、常量 err 8.3e-7（welcome/car 双场同）；
  探针 plain 漏光 max welcome 1.288191 / car 1.202513
  （GPU 拒绝的正是这些中心）。
- 不回退：welcome occupied GPU=CPU=1,240,344、meanT
  0.924560/0.924561、glow 32.7559/32.7560、bloom
  bright 45694/cover 40290；car occupied 975,346、
  meanT 0.547655/0.547654、beam 6.9341 双侧、bloom
  bright 1232/cover 1371——与上一轮逐位一致（gather
  不进 scatter/bloom 喂入，无双计）；sentinel 0。
- 证据 build/eevee-volume-{welcome,car}-full-gpu.ppm
  + .txt（含 gbuffer_* 全统计），只在 build/，不进
  preview/台账；bob traced 唯一验收。负探针：bad ICD
  → BLOCKED exit 3 无帧不回退 CPU；阈值负/NaN 大声。
  hb_cli 构建核查 ok（gbuffer 纯模块不链 libvulkan）。

残余（大声登记，不假修）：场是 analytic 几何真场，
跨线 deferred/GLB G-buffer 合并未接（body cube 代理）；
GPU 只跑 256 探针中心（全场审计在 CPU，GPU 全场
gather 未做）；gather 只 lum 通道（RGB 三通道 convolve
未接 resolve 合成，SSS 通道仍 analytic transmit 项，
不双计）；SH 只到 L2、探针烘焙自解析代理非 cubemap
GI；其余同上（module execute GPU_BLOCKED、temporal
reprojection、froxel 3D 纹理形态、真 GPU 帧率未验）。
SSS rejection 真场景 G-buffer 一项残余本轮解除。

## SSS RGB convolve 表面耦合（线5，本轮）

攻残余「gather 只 lum 通道、RGB 三通道 convolve 未接
resolve 合成」：新模块 `src/sss_rgb.rt`（402 行）在真
场景 G-buffer 场上做 per-channel Burley 盘 gather，
通道盘尺度 `scale_c = 2 * radius_c / max(radius)`
（声明 radius 0.55/0.32/0.22 → 尺度 2/1.164/0.8 px/d，
红最宽保持原 lum 足迹 ~25px、蓝最窄），同 id +
|depth 差| ≤ 0.5 拒绝、逐通道重归一，常量 RGB 场
(0.7/0.35/0.175，逐通道不同值防通道串话) 恰守恒。
`resolve_scene_rgb` 是 resolve 阶段形态：场景色场
（gbuffer rgb，即 composite resolve 在体积混合前着色
的量）body 像素按场景 SSS channel 权重向 gather RGB
混合，非 body 像素逐位拷贝。body 辐射已含 analytic
SSS transmit 项，故这是扩散既有 SSS 辐射、不新增能量
源、不进 scatter/bloom 喂入（无双计）；登记限制：
本线 analytic resolve 未分离 diffuse 与 SSS 出射，
convolve 作用于二者之和（仅 body）。GPU：SSS stage
输出 640→2176（+256 RGB field 探针×3 +256 RGB 常量
孪生×3，groups 10→34），binding3 场 lum/id/depth
改 rgb/id/depth stride5，lum 臂由 rgb 按 lum_at 权重/
次序派生（旧数字逐位不变），GLSL 镜像 + 手发
SPIR-V 1104→1505w，通道尺度读 params radius 92..94。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率，
854×480 全帧 welcome/car）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 202→**208**（+6 selftest_sss_rgb：通道尺度/
  等半径、car 全 body 审计、welcome 零权重恒等+审计、
  radius 顺序 load-bearing 负探针、radius/权重/阈值/
  中心越界大声、GPU chain）；probe 80 ok、gpu_probe
  66 ok。
- welcome full：body 18906、轮廓 body 9614；plain
  RGB 漏光 max R **0.541438** / G 0.130059 / B
  0.012579（mean R 0.077556），rejected 界违规 **0**，
  常量 err R/G/B 8.3e-7/4.2e-7/2.1e-7，accepted mean
  R/G/B 0.955775/0.974165/0.982748（盘越宽拒绝越多，
  通道尺度真生效）；权重 0 → body changed **0**、
  nonbody changed 0（恒等，不发明 SSS）。
- car full：body 31350、轮廓 body 12774；plain 漏光
  max R **0.294465** / G 0.007853 / B 0.004854，界
  违规 0，常量 err 同上，accepted mean
  0.965433/0.979846/0.986528；权重 0.65 → body
  changed 31350/31350、nonbody changed **0**，body
  mean R 0.44429773→0.44429663（Δ−1.1e-6，能量近
  守恒如实小）、G 0.02681522→0.02681526，max delta
  R 0.002722。
- GPU=CPU：RGB field/const 探针 max diff 三通道
  **0.00000000**（welcome/car 双场），常量 err 同
  CPU；lum 臂 diff 0 不变。
- 不回退：welcome occupied GPU=CPU=1,240,344、meanT
  0.924560/0.924561、glow 32.7559/32.7560、bloom
  bright 45694/cover 40290；car occupied 975,346、
  meanT 0.547655/0.547654、beam 6.9341 双侧、bloom
  bright 1232/cover 1371——与上一轮逐位一致
  （convolve 不进 scatter/bloom 喂入）；sentinel 0。
- 证据 build/eevee-volume-{welcome,car}-full-gpu.ppm
  + .txt（含 sss_rgb_* 全统计），只在 build/，不进
  preview/台账；bob traced 唯一验收。负探针：bad ICD
  → BLOCKED exit 3 无帧不回退 CPU；radius 零/负/NaN、
  权重越界/NaN、阈值负大声。hb_cli 构建核查 ok
  （sss_rgb 纯模块不链 libvulkan）。

残余（大声登记，不假修）：convolve 已是 resolve
阶段形态并全 body CPU + GPU 探针真执行，但帧循环
接线未做（CPU scene resolve + GPU resolve kernel 需
消费 gbuffer/samples binding，下一节）；diffuse/SSS
出射未分离（lumped 辐射扩散）；场是 analytic 几何
真场，跨线 deferred/GLB G-buffer 合并未接；GPU 只
跑 256 探针中心（全 body 审计在 CPU）；SH 只到 L2、
探针烘焙自解析代理非 cubemap GI；其余同上（module
execute GPU_BLOCKED、temporal reprojection、froxel
3D 纹理形态、真 GPU 帧率未验）。SSS RGB convolve
一项残余本轮解除（帧接线登记为新残余）。

## SSS RGB convolve 帧循环接线（线5，本轮）

攻上轮残余「帧循环接线未做（CPU scene resolve + GPU
resolve kernel 需消费 gbuffer/samples binding）」：
convolve 不再只是全 body CPU 审计 + GPU 256 探针，
真进帧循环，CPU/GPU 同一 delta 形态。

**形态（delta 接线）**：新模块 `src/sss_frame.rt`
（142 行）物化 G-buffer → `resolve_scene_rgb`（场景
SSS channel 权重）→ delta = resolved − gbuffer rgb
（body-only，非 body 逐位 0）→
`scene::render_scene_frame_delta` 在体积混合**前**
把 delta 加到解析场景色（hdr = scatter +
(scene+delta)·T）。解析色与 gbuffer rgb 同一着色
（selftest_gbuffer 已证 ≤1e-6），故 delta 形态 =
resolved 场至该登记容差，且孪生精确：权重 0 时
delta 恰 0、帧与未接线 `render_scene_frame` 逐位
相同；scatter 图（bloom 喂入）/透射率/occupied
任意权重逐位不变，不进 scatter/bloom 双计，只扩散
既有 SSS 辐射（diffuse/SSS lumped 限制不变）。
channel >1 作 convolve 权重、delta 形状错/NaN 均
大声。scene 描述符拆 `scene_desc.rt`（311 行，
scene 重导出保 API，1000 行上限）。

**GPU**：新 stage `sss_resolve`（stage 3，resolve
之前，七 stage）：全帧逐像素 rejected RGB gather
（binding samples/delta/gbuffer，同盘采样/通道尺度/
同 id+深度拒绝），写 delta = p[90]·(gathered −
centre)，非 body/权重 0 恰 0；resolve 新增
binding 4 消费 delta（GLSL 镜像 + 手发 SPIR-V
sss_resolve 1447w、resolve 4208w，groups 全帧
6405）。gpu_run CPU 参考（cpu/clear/sss-off/
shadow-off）全切 `render_scene_sss_frame`，delta
buffer sentinel 预填 + 全帧对拍断言进报告。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率，
854×480 全帧 welcome/car）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 208→**212**（+4 selftest_sss_frame：
  welcome 恒等逐位、car body-only hdr/scatter/meanT
  精确、负探针、GPU chain）；probe 全绿（+1 delta
  census 检查），gpu_probe **71 ok**（+welcome/car
  delta 检查与 stage 组数）。
- welcome full：delta max/mean 三通道恰 **0**、
  body/nonbody changed 0、GPU−CPU delta diff 0；
  occupied GPU=CPU=1,240,344、meanT
  0.924560/0.924561、bloom bright 45694/cover
  40290——与上轮逐位一致（权重 0 不发明 SSS）。
- car full：delta max R **0.00272181** / G
  0.00003830 / B 0.00000884（红最宽序成立），mean
  R −1.5e-7（能量近守恒如实小），GPU body changed
  **31350/31350** = CPU、nonbody changed **0**，
  GPU−CPU delta max diff R **5e-8**/G/B 0；
  occupied 975,346、meanT 0.547655/0.547654、
  bloom bright 1232/cover 1371 不变（scatter 喂入
  未动）；GPU/CPU mean RGB 六位一致
  (0.043250, 0.018023, 0.020879)。
- preview delta census（probe）：car delta max
  0.007376/0.000105/0.000024、changed 4402。
- 证据 build/eevee-volume-{welcome,car}-full-gpu.ppm
  + .txt（含 sss_frame_* 全统计），只在 build/，
  不进 preview/台账；bob traced 唯一验收。负探针：
  bad ICD → BLOCKED exit 3 无帧不回退 CPU；delta
  形状/NaN、channel 1.5 大声。hb_cli 构建核查 ok
  （sss_frame/scene_desc 纯模块不链 libvulkan）。

残余（大声登记，不假修）：diffuse/SSS 出射未分离
（lumped 辐射扩散）；场是 analytic 几何真场，跨线
deferred/GLB G-buffer 合并未接（body cube 代理，
G-buffer 仍 CPU 物化上传，GPU 消费其 id/depth/rgb
做全帧 gather）；SH 只到 L2、探针烘焙自解析代理非
cubemap GI；其余同上（module execute GPU_BLOCKED、
temporal reprojection、froxel 3D 纹理形态、真 GPU
帧率未验）。SSS 帧循环接线一项残余本轮解除。

## diffuse/SSS 真分离（线5，本轮）

攻上轮残余「diffuse/SSS 出射未分离（lumped 辐射
扩散）」：convolve 不再卷 diffuse+SSS 之和，只卷
散射分量。基线先复现（HEAD e610861 后多线已推进，
本线文件未动）：welcome occupied GPU=CPU=1,240,344、
meanT 0.924560/0.924561、bloom bright 45694；car
occupied 975,346、meanT 0.547655/0.547654、delta max
R 0.00272181/G 0.00003830/B 0.00000884、bloom 1232。

**形态**：`GBuffer` 新增 `sss` 场（body 上 analytic
transmit 出射分量，非 body 与 channel 0 恰 0，panel
遮挡清零），分离不变量 rgb = diffuse + sss、diffuse
= rgb − sss（body 上 = cube_color）；上传 stride
5→8（rgb/sss/id/depth）。`sss_rgb` gather 只读 sss
场，resolve = rgb + w·(gather(sss) − sss)，diffuse
位级不动；`RgbAudit` 新增 SSS 分量 body mean
before/after（能量）与 diffuse_max_drift。GPU 双
kernel（sss_gather RGB 臂、sss_resolve）+ GLSL 镜像
同步 stride 8/sss 偏移 3..6，lum 臂仍读 rgb 不变；
buffer 尺寸 ×8。welcome sss 场恰零 → plain SSS
bleed 恰 0、weight 1 亦恒等（旧 lumped 口径 bleed
0.541 是 diffuse 阶跃被卷的证据，本轮消除）。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率，
854×480 全帧 welcome/car）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 212→**215**（+3 selftest_sss_split：合成
  diffuse 阶跃+常量 SSS weight1 最大移动 ≤2e-6
  常量舍入地板——lumped 会移动 ~0.1；SSS 阶跃+
  常量 diffuse 能量守恒/diffuse drift ≤1e-6/红最
  宽；场景分离不变量+stride8 布局+截断 sss 场
  loud）；probe 全绿，gpu_probe **72 ok**。
- welcome full：sss mean/drift/bleed/delta 全恰
  **0**，occupied/meanT/bloom bright 与基线逐位
  一致（weight0 bit-identical 负向臂成立）。
- car full：SSS 分量 body mean R
  0.06429812→0.06429577（Δ−2.4e-6，相对 3.7e-5，
  能量守恒）、G 0.00181523→0.00181521；diffuse
  max drift R **6e-8**/G/B 0（f32 舍入）；plain SSS
  bleed max R 0.073964（只剩散射分量跨轮廓漏光，
  拒绝臂界违规 0）；delta max 与基线逐位相同
  R 0.00272181/G 0.00003830/B 0.00000884（本场景
  diffuse 为常量色，分离不改变 delta 数值、改变
  其语义与可证性，如实登记），GPU−CPU delta diff
  R 3e-8/G/B 0，body changed 31350/31350、nonbody
  0，occupied/meanT/bloom 1232 不变；SPIR-V
  sss_resolve 1447→1459w、sss_gather 1505→1603w。
- preview car bleed rgb 0.074061/0.001770/0.000584、
  delta max 0.007376/0.000105/0.000024 不变。
- 证据 build/eevee-volume-{welcome,car}-full-gpu.ppm
  + .txt（含 cpu_sss_split_* 全统计），只在 build/，
  不进 preview/台账；bob traced 唯一验收。负探针：
  bad ICD → BLOCKED exit 3 无帧不回退 CPU；截断
  sss 场、radius/权重/阈值既有 loud 不变。

残余（大声登记，不假修）：场是 analytic 几何真场，
跨线 deferred/GLB G-buffer 合并未接（body cube
代理，diffuse 仍常量色——分离结构已真，纹理化
diffuse 阶跃只在合成负向臂证明）；SSS 入射仍
cone/shadow 未耦合；SH 只到 L2、探针烘焙自解析
代理非 cubemap GI；其余同上（module execute
GPU_BLOCKED、temporal reprojection、froxel 3D
纹理形态、真 GPU 帧率未验）。diffuse/SSS 分离
一项残余本轮解除。

## PCSS blocker 搜索足迹 + 圆盘加权 PCF（线5，本轮）

攻登记残余「occluder 在 blocker 搜索窗外、penumbra
却够得着 froxel」：旧 3x3 blocker 搜索在真 penumbra
内 1-2 texel 处 blocker_n=0 直接返回恰 lit，5x5 box
PCF 又高估 penumbra 尾部。基线先复现（同树）：
welcome occupied GPU=CPU=1,240,344、meanT
0.924560/0.924561、glow 32.7559/32.7560、bloom
bright 45694；car occupied 975,346、beam 6.9338、
bloom 1232；selftest 221、probe 87 ok、gpu_probe
72 ok。

**诊断 oracle**：新 `shadow_map::pcss_half_plane_audit`
——半平面 occluder + 圆盘 emitter，解析可见分数为
圆弓形公式 V=(acos(t)-t*sqrt(1-t^2))/pi，
t=-x*blocker/((dist-blocker)*emitter)，物化 atlas
tile 存半平面真欧氏 texel 深度，sample_atlas 走真
投影/搜索/PCF 路径，20 点 texel 步进扫描 lit 分数
mae/max/相邻跳变。旧形态实测：welcome-like
(e0.38/D4/b2/tan60) mae 0.0246/max **0.236**/跳变
**0.40**（0.6→1.0 悬崖），car-like (e0.07/D3/b1.5/
tan28) 0.0134/0.177/0.40，cap 几何（真半径 7
texel > cap 4）0.0725/0.365/0.40。

**形态**：(1) blocker 搜索扩到 cap penumbra 足迹
±4 texel 9x9（相似三角形：能挡住 emitter 圆盘任一
部分的 occluder 恰在 penumbra 半径内，搜索半径 =
penumbra 半径），点光孪生 lit 计数取内层 3x3 子集
逐位不变；(2) PCF 改圆盘边缘加权：tap i*radius/4
(i=-3..3，w_i=sqrt(1-(i/4)^2) 可分离，±radius tap
权重恰 0 故 -3..3 即全核），连续极限与圆弓形解析
可见分数恒等；(3) PCF tap 从连续接收点 texel 坐标
cx_f/cy_f 偏移（旧整数 cx+floor 有 -0.5 texel 系统
偏差，阴影侧 lit 系统性偏低，oracle 扫描定位：
中间形态 welcome max 0.155/跳变 0.329，改连续坐标
后 0.022/0.167）。CPU + GLSL（scatter 与 resolve
sss_shadow 两处）+ 手发 SPIR-V（gpu_shadow）三面
同步，权重常量单源 shadow_map。Eevee GPL 一行不抄。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报帧率，
854×480 全帧 welcome/car，gpu_probe 3m08s）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 221→**223**（+2：oracle 审计门 welcome
  mae<0.02/max<0.05/跳变<0.25、car mae<0.035/
  max<0.10/跳变<0.35、cap max<0.365、搜索半宽=cap
  恒等；disc 权重 sqrt 边缘形式负向探针，box 核/
  权重错位即 trip；旧 25ths 检查改加权值域）；
  probe 88 ok、gpu_probe 72 ok。
- oracle 实测：welcome mae 0.0246→**0.0047**、max
  0.236→**0.022**、跳变 0.40→**0.167**；car mae
  0.0134→0.0117、max 0.177→**0.067**、跳变
  0.40→0.306（r=2.81 texel tap 量化残余，如实）；
  cap mae 0.0725→0.0705、max 0.365→**0.196**、跳变
  0.40→0.167（cap 截断仍在，登记）。
- 帧（GPU=CPU）：welcome glow 32.7559→**32.6717**
  双侧一致（penumbra 内 froxel 不再恰 lit，阴影真
  移除更多散射 -0.26%），occupied/meanT 逐位不变，
  bloom bright 45694→45807/cover 40290→40339/halo
  mean_g 0.002298→0.002301（scatter 喂入重分布，
  如实登记）；car beam 6.9338→6.9336 双侧一致、
  SSS delta R 0.004080→0.004079（SSS 入射阴影同
  PCSS 路径）、occupied/meanT/bloom 1232 不变、
  mean RGB (0.043250,0.018023,0.020880) 双侧一致。
  SPIR-V scatter 35937w、resolve 29673w。
- 负向探针：bad ICD → BLOCKED exit 3、帧 mtime
  不变、无假帧不回退 CPU；点光孪生 ninths 精确性
  edge scan 保持；no-blocker 恰 lit、contact
  hardening 既有门保持。

残余（大声登记，不假修）：penumbra cap 4 texel 仍
截断更宽真 penumbra（cap 几何 oracle max 0.196）；
car 几何 tap 量化跳变 0.306；atlas 仍 analytic
occluder 代理非真 GLB 深度；SSS cone 入射未耦合
（car 头灯 cone 背向车身、耦合按构造清零测试通道，
既有登记）；SH 只到 L2、探针烘焙自解析代理非
cubemap GI；其余同上（module execute GPU_BLOCKED、
temporal reprojection、froxel 3D 纹理形态、真 GPU
帧率未验）。PCSS blocker 搜索足迹一项残余本轮解除。

## PCSS penumbra cap 4→8 + 稀疏外圈 blocker 搜索（线5，本轮）

攻登记残余「penumbra cap 4 texel 截断更宽真
penumbra（cap 几何 oracle mae/max/jump
0.0673/0.1763/0.1804）」。基线先复现（同树 probe
全绿）：selftest 223、welcome occupied 1,240,344
meanT 0.924561 glow 32.6837 bloom bright
45807/cover 40321、car occupied 975,346 meanT
0.547654 beam 6.9339 bloom 1232、oracle welcome
0.0027/0.0106/0.199 car 0.0015/0.0082/0.236。

**形态**：cap 4→8 texel；blocker 搜索 = 稠密 9x9
内窗 + 稀疏外圈（±8、步长 2、max(|dx|,|dy|)>4
共 56 tap、面积权重 4），外圈由稠密窗半径估计
r_est 门控（tap 距离² ≤ (r_est+1)²；稠密窗空时
全圈回退；r_est<5 整圈跳过）。CPU + GLSL
（scatter 与 resolve sss_shadow 两处）+ 手发
SPIR-V（gpu_shadow，新增 gpu_spirv if_begin/if_end
真分支、累加器走 local 变量跨 merge）三面同步。
Eevee GPL 一行不抄。拒绝臂实测登记：(1) 稠密
17x17 搜索 208 额外 tap，SPIR-V 展开成本拒绝；
(2) 外圈无门控：welcome oracle mae
0.0027→0.0048/max 0.0106→0.0229（圈外 blocker
把深度平均拉深、半径低估），加半径门后 welcome/
car oracle 与基线逐位一致；(3) 外圈 select 形
无分支 SPIR-V：全帧 SwiftShader dispatch 超 60s
fence 超时（负载下两次 VK_TIMEOUT），真分支跳过
后通过。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报
帧率，854×480 全帧 welcome/car）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 223（不变，门收紧：cap mae<0.012/
  max<0.025/jump<0.15、cap2 max<0.35、外圈半宽
  =cap 恒等、GLSL 外圈/clamp8 字符串负向探针——
  删外圈则 cap mae 回 cap-4 量级 trip）；probe
  全绿、gpu_probe **72 ok**。
- oracle：原 cap 几何（真半径 7.0 texel）mae
  0.0673→**0.0079**、max 0.1763→**0.0170**、跳变
  0.1804→**0.1089**（真最大斜率约 0.091）；welcome
  0.0027/0.0106/0.199、car 0.0015/0.0082/0.236
  与基线逐位一致（小 penumbra 不受外圈污染）。
- 帧 GPU=CPU 且与基线逐位一致（场景半径不触
  cap、r_est<5 外圈全跳过，如实登记非画面增益）：
  welcome occupied 1,240,344、meanT
  0.924560/0.924561、glow 32.6836/32.6837、bloom
  bright 45807/cover 40323；car occupied 975,346、
  mean RGB (0.043250,0.018023,0.020880) 双侧一致、
  SSS delta max R 0.002722、bloom 1232。SPIR-V
  scatter 114909→127097w、resolve
  108649→120837w（外圈展开成本，真分支运行时
  跳过）。
- 负向探针：bad ICD → BLOCKED exit 3、帧 mtime
  不变、无假帧不回退 CPU；点光孪生 ninths 精确性
  保持（外圈不入 lit3、emitter≤0 时 r_est=0 整圈
  跳过）；no-blocker 恰 lit 保持。

残余（大声登记，不假修）：penumbra cap 8 仍截断
更宽真 penumbra（新 cap2 几何真半径 14 texel
oracle mae/max/jump 0.1206/0.1769/0.1089）；
car 几何 tap 量化跳变 0.236（真斜率 0.227）；
atlas 仍 analytic occluder 代理非真 GLB 深度；
SSS cone 入射未耦合；SH 只到 L2、探针烘焙自解析
代理非 cubemap GI；其余同上（module execute
GPU_BLOCKED、temporal reprojection、froxel 3D
纹理形态、真 GPU 帧率未验）。penumbra cap 4
截断一项残余本轮解除（cap 8 截断登记为新残余）。

## Resolve 三线性采样（线5，本轮）

攻 resolve 采样形态缺陷：集成 froxel 网格只在 Z 向
线性插值，XY 取最近 tile 列（px/tile），scatter/
transmittance 在每个 4px tile 内分片常数。基线先
复现（同树 probe 全绿）：selftest 223、welcome
occupied 1,240,344 meanT 0.924561 glow 32.6837
bloom bright 45807/cover 40321、car occupied
975,346 meanT 0.547654 beam 6.9339 bloom 1232。
全帧相邻像素亮度跳变实测（build/ 帧）：x 向 tile
边界均值 welcome 0.5406 vs tile 内部 0.3356
（1.61x）、car 0.3242 vs 0.1383（2.34x）；y 向
welcome 0.2910/0.2809、car 0.2962/0.2181——边界
系统性更陡，场景边缘解释不了（边缘在边界/内部
同分布），是采样形态缺陷非增益。

**形态**：3D 线性过滤三线性采样
`integration::sample_integrated_trilinear`——XY 在
froxel 列中心间双线性（像素中心映射
((px+0.5)/width)*tex_x-0.5，fy 自底行同式）、Z
沿用 slice 中心线性、边缘 clamp（clamped texture
形态）；中心处与旧形逐位一致、线性场精确。
CPU scene/exec 两 resolve 面 + GLSL resolve +
手发 SPIR-V gpu_kernels resolve（8 tap host 展开）
三面同步。Eevee GPL 一行不抄。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报
帧率，854x480 全帧 welcome/car）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- 线性场 oracle（`trilinear_linear_audit`，场对
  (cx,cy,z) 恰线性、子列步进扫描）：mae 最近列
  0.014255 → 三线性 <1e-6（打印 0.000000）、
  相邻跳变 0.0300 → 0.0015（=斜率x步长）。
  selftest 223→**226**（+3 selftest_resolve：
  oracle 门、中心逐位/边缘 clamp/空与错形网格
  dummy、GLSL 三线性存在 + 最近列形缺席负向
  探针）；probe 全绿、gpu_probe **72 ok**。
- 帧 GPU=CPU（重分布非增益，如实登记）：welcome
  occupied/meanT 逐位不变（1,240,344/0.924561），
  mean RGB (0.247400,0.230946,0.204115)→
  (0.247386,0.230938,0.204112)，glow gpu 32.6834
  cpu 32.6835（基线 32.6837），scatter max lum
  0.045447→0.044517（峰被正确摊开），bloom
  bright 45807→45702/cover 40321→40286；car
  occupied/meanT 不变，mean RGB
  (0.043250,0.018023,0.020880)→(0.043252,0.018025,
  0.020882) GPU=CPU，beam 6.9339→6.9312 双侧
  一致，bloom bright 1232→1224/cover 1371→1306。
  resolve SPIR-V 120837→122064w（8 tap 展开成本）。
- tile 边界跳变复测：x 边界 welcome
  0.5406→0.4865（内部 0.3356→0.3533，比
  1.61→1.38）、car 0.3242→0.2491（内部
  0.1383→0.1617，比 2.34→1.54）；y 边界 welcome
  0.2910→0.2105、car 0.2962→0.1806（均已低于
  内部均值）。x 比仍 >1 登记（竖直场景边缘 +
  froxel 分辨率本身，非采样阶跃）。
- 负向探针：bad ICD → BLOCKED exit 3、帧 mtime
  不变、无假帧不回退 CPU；空/错形网格 dummy
  （scatter 0/T 1）自测门。

残余（大声登记，不假修）：froxel XY 分辨率本身
（tile 4）仍限 shaft 锐度，三线性只去阶跃不增
分辨率；penumbra cap 8 截断（cap2 oracle mae
0.1206）、car tap 量化跳变 0.236、atlas analytic
occluder 代理非真 GLB 深度、SSS cone 入射未
耦合、SH 只到 L2 解析代理烘焙；其余同上
（module execute GPU_BLOCKED、temporal
reprojection、froxel 3D 纹理形态、真 GPU 帧率
未验）。resolve 最近列采样一项残余本轮解除。

## Resolve XY 几何（tau 双线性）混（线5，本轮）

攻登记残余「XY trilinear 线性混」：Z 向已是精确
partial-slice 步（上一节 7d2f491f，exp_z oracle
linear mae 0.004412/max 0.0310 → exact <1e-6），
XY 却仍线性混 T/L。诊断：相邻 froxel 列间若
extinction 双线性变化，线性的是光学深度
tau=-ln T，不是 T 本身；线性混 T 在 unlike 列间
系统性高估（exp 凸），scatter 同理偏离平衡形。
基线先复现（同树 probe 全绿）：selftest 229、
welcome occupied 1,240,344 meanT 0.924561 glow
32.6835 bloom bright 45702/cover 40286 scatter
max 0.044525、car occupied 975,346 meanT
0.547654 beam 6.9314（probe 口径）bloom
1224/1306。

**形态**：`integration::slice_partial` 通用化为
partial 步/列混单源——r=T_b/T_a 可 >1（向更清列，
a=-ln r ∈ [-30,30]，级数 |a|<1e-3，端点精确，
不透明 a 向清 b 内点 factor 恰 0、T 恰 0，真空
r=1 恰线性）；resolve 四角先 Z exact 步，再 XY
顺序几何混（x 逐行、后 y），tau 双线性时 T 与
平衡 scatter L=L_inf(1-T) 逐点精确，真空列
scatter 恰线性（薄雾恒等不压暗）。CPU
scene/exec 两面共用 sample_integrated_trilinear
+ GLSL column_mix helper + 手发 SPIR-V
gpu_kernels slice_partial 三面同步。Eevee GPL
一行不抄。旧 linear-field oracle 随形态退役
（线性场不再是模型假设），换 exp_xy_audit。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报
帧率，854×480 全帧 welcome/car）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- oracle（tau=0.1+0.6cx+0.384cy 双线性、
  L_inf=0.6、子列扫描）：linear XY mae
  **0.003935**/max **0.0170** → 几何 mae
  <1e-6（打印 0.000000）、L mae <1e-6。
  selftest 229→**230**（+1 列混方向/不透明端/
  真空线性负向探针：r=4 中点 T 恰几何均值
  0.4 非线性 0.5、factor 1/3；exp_xy 门替换
  linear 门；GLSL column_mix 存在 + 线性 XY
  形缺席负向探针）；probe 全绿、gpu_probe
  **72 ok**。
- 帧 GPU=CPU（重分布量级小，如实登记非画面
  增益：welcome 薄雾列间 tau 差小、car 列差
  大但均值抵消）：welcome occupied/meanT 逐位
  不变（1,240,344、gpu 0.924560/cpu 0.924561），
  glow gpu 32.6834/cpu 32.6835 不变，scatter
  max gpu 0.044525→0.044526，bloom bright
  gpu 45703/cpu 45701、cover 40287；car
  occupied/meanT 不变（975,346、gpu
  0.547655/cpu 0.547654），beam 6.9312 双侧
  一致，mean RGB (0.043251,0.018024,0.020881)
  双侧一致（基线各 -1e-6），bloom 1224/1306
  不变。resolve SPIR-V 123571→126018w
  （每通道 +3 次 slice_partial 求值成本登记）。
- 负向探针：bad ICD → BLOCKED exit 3、帧
  mtime 不变、无假帧不回退 CPU；unknown
  scene loud exit 1（gpu_probe 内）；空/错形
  网格 dummy、中心精确、边缘 clamp 既有门保持。

残余（大声登记，不假修）：froxel XY 分辨率
本身（tile 4）仍限 shaft 锐度，几何混只去
形态误差不增分辨率；scatter 因子是平衡假设
（S/sigma 沿混段恒定），源强独立变化时非逐点
精确；penumbra cap 8 截断（cap2 oracle mae
0.1206）、atlas analytic occluder 代理非真
GLB 深度、SSS cone 入射未耦合、SH 只到 L2
解析代理烘焙；其余同上（module execute
GPU_BLOCKED、temporal reprojection、froxel
3D 纹理形态、真 GPU 帧率未验）。XY 线性混
一项残余本轮解除。

## T_light 路径密度闭式积分（线5，本轮）

攻登记残余「4-point quadrature 薄结构欠分辨」：
froxel scatter 与 SSS entry 共用的 T_light 路径平均
密度原为光源→接收段 4 点中点求积。诊断 oracle：
8m 段上 R=0.2 薄 blob（密度 0.85）真平均
0.85/30=0.028333，中点间漏检时旧形给 0（整段
不消光）、压中点时给 0.2125（7.5 倍过消光）；
部分支撑（box 覆盖段 70%、密度 0.5）真 0.35、
旧形量化到四分之三给 0.375。基线复现：selftest
234、welcome occupied 1,240,344 meanT 0.924561
glow 32.7820、car occupied 975,346 meanT 0.547654
beam 6.9412、bloom bright 43026/1188。

**形态**：密度场沿线段每因子对 t 初等（box：
base·exp(-falloff·(y-lo_y))·((1-amp)+amp·sin
(1.7x+0.9z))，blob：密度·(1-|q-c|²/R²)），故
积分闭式——`properties::path_average_density`
单源：box slab 区间 × exp/exp-sin 原函数（α/φ→0
级数臂）+ blob 弦区间 × 弦中心二次式（原多项式
形薄弦 f32 大数相消 9e-6，弦中心形消之）。
scene/exec CPU 共用、GPU SPIR-V
`gpu_shadow::path_transmittance` 无分支镜像、
GLSL prelude `path_avg_d` 镜像（scatter/resolve
两调用点，旧循环形负向探针缺席）。Eevee GPL
一行不抄。能量/无双计：box+blob 可加与密度场
定义一致，scatter/entry 不同接收者、view-path T
独立、ambient/probe 无 T_light 不变。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报
帧率，854×480 全帧 welcome/car）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- selftest 234→**235**（+1 oracle：薄 blob 漏检/
  压中点两形均 0.028333±1e-6、部分支撑 0.35
  精确、真空恰 0、均匀满支撑恰 density_base、
  synthetic 场与 100k 稠密中点积分差 <2e-5
  （实测 exact 0.23007059 / dense 0.23007067）；
  GLSL path_avg_d 存在 + 旧 avg_d 循环缺席）。
  probe 全绿、gpu_probe **72 ok**。
- 帧 GPU=CPU：welcome/car 均匀介质支撑分数本已
  精确，数字打印精度内不变（occupied
  1,240,344/975,346、meanT gpu 0.924560/cpu
  0.924561 与 0.547655/0.547654、glow
  32.7819/32.7820、beam 6.9410 双侧、SSS frame
  delta diff 3e-8、bloom bright 43026/1188
  cover 38064/1265 非零）；synthetic exec 真变
  （shaft 0.118852→0.118942、centre
  0.054139→0.054729、meanT 0.522992 不变）。
  resolve SPIR-V 129424→129056w。
- 负向探针：glow-off byte_delta 恰 0.0000/
  changed 0（welcome/car）；bad ICD → BLOCKED
  exit 3、帧 mtime 不变、无 CPU 回退。

残余（大声登记，不假修）：SSS cone 入射未耦合
（登记 test channel）、penumbra cap 8 截断
（cap2 oracle mae 0.1206）、atlas analytic
occluder 代理非真 GLB 深度、SH 只到 L2 解析
代理烘焙、froxel XY 分辨率本身（tile 4）；
其余同上（module execute GPU_BLOCKED、temporal
reprojection、froxel 3D 纹理形态、真 GPU 帧率
未验）。4-point quadrature 一项残余本轮解除。

## Froxel 部分切片精确密度（线5，本轮）

诊断：froxel 密度/占用此前按切片中心点采样
（centre parity）：边界切片整片计入或整片丢弃，
光学深度误差达半个切片（car 远切片厚数米、
sigma 0.04，单切片 tau 误差可达 ~0.08）；变化场
（synthetic falloff/wisp/blob）也是中心点求积。

落地：密度 = 切片自身射线段 [edge0, edge1] 上
密度场的闭式段平均（与 T_light 同一
path_average_density 积分，单一数据源），
CPU scene/exec + GLSL occupancy/scatter +
SPIR-V occupancy/scatter 三面；occupancy buffer
存段平均密度（occupied iff > 0，scatter 直接读，
不重复积分）；光照仍在切片中心求值（登记：
切片内源变化未积分）。均匀场
（falloff=wisp=blob_density=0，welcome/car）
GPU 走真分支 base×box 重叠分数（精确同值）：
branchless exp/sin 积分逐 froxel 使 welcome full
SwiftShader dispatch 超 60s fence（实测两次
VK_TIMEOUT），真分支后 gpu_probe 全绿。
Eevee GPL 未抄。

数字（SwiftShader 软件 Vulkan，非真 GPU，
854×480）：selftest 235→236（+1 oracle：3/4 入
支撑段 0.03 精确（旧中心式 0.04）、1/4 入支撑
段 0.01 精确（旧式恰 0）、GLSL occupancy/scatter
段形式 pin + 旧 in_box/flag==3.0 缺席负探针）；
CPU probe 91 ok、gpu_probe 72 ok。occupied
welcome 1,240,344→1,245,908、car
975,346→987,892、synthetic 76,411→82,011，
GPU=CPU 逐数相等；meanT welcome
0.924561→0.924557（gpu 0.924556）、car
0.547654→0.547169（gpu 0.547170）、synthetic
0.522992→0.520884；glow 32.7820→32.7850
GPU=CPU、beam 6.9412→6.9452（gpu 6.9450）；
bloom bright/cover 不回退 43026/38064 与
1188/1265 非零，SSS frame delta diff 3e-8。
负探针：glow-off byte_delta 恰 0.0000 双场景；
bad ICD BLOCKED exit 3、帧 mtime 不变、无 CPU
回退。帧只落 build/，bob traced 唯一验收。

残余（大声登记）：切片内光源/阴影/探针变化仍
中心点求值未段积分；SSS cone 入射未耦合
（登记 test channel）；penumbra cap 8 截断；
atlas analytic 代理非真 GLB 深度；SH L2 解析
代理；froxel XY tile 4；module execute
GPU_BLOCKED、temporal reprojection、3D 纹理
形态、真 GPU 帧率未验。centre-parity 密度一项
残余本轮解除。深夜本地提交不 push。

## SSS indirect/ambient entry（线5，本轮）

诊断：SSS 入射只有直射（cone+shadow+T_light），
ambient/probe 间接项登记未接。注册帧恰为零：
welcome SSS channel 0、car ambient 0，故接通后
注册帧逐位不变，非零覆盖走 welcome_sss 变体
（channel = car 测试值 0.65，test descriptor）。

**形态**：probe 辐射场 L(u)=(DC+A·u+uᵀBu)/4π 的
余弦半球积分精确矩 E(n)=DC/4+(A·n)/6+(nᵀBn)/16
（∫(u·n)=π、∫u(u·n)=2πn/3、无迹 B ∫(uᵀBu)(u·n)
=π(nᵀBn)/4），mode 门控同 scatter（1=DC、2=+L1、
3=+L2）；mode 0 常量 twin ambient/4（car 恰 0）。
probe 替代 ambient 且不带直射能量、scatter 是
不同接收者，无双计；无 T_light（已到达表面）。
CPU light_probe::sample_probes_irradiance +
scene::sss_indirect_at（frame/gbuffer 传已烘焙
grid，不逐像素烘焙；probe mode 无 grid 大声）+
GLSL probe_irradiance（gpu_light_probe 语义文件，
gpu_glsl stage4 拼接）+ SPIR-V probe_irradiance
（probe_weighted 权重通用化，scatter (1,g,g²,1)
逐位不变）四面同步。Eevee GPL 一行不抄。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报
帧率，854×480 welcome/car + preview 变体）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml

- oracle：常数场 mode1/2/3 恰 DC/4、+A·n/6、
  +nᵀBn/16（0.10/0.20/0.22，背向 0.02），独立
  半球数值求积对拍 <2e-5；mode0/零法线/mode4
  大声。selftest 237→**239**、probe **93 ok**、
  gpu_probe 73→**74 ok**（首跑 welcome full
  VK_TIMEOUT 争用、重跑全绿，登记）。
- 注册帧 GPU=CPU 逐位不变：welcome occupied
  1,245,908、meanT gpu 0.924556/cpu 0.924557、
  glow 32.7850 双侧、bloom bright 43026/cover
  38064；car occupied 987,892、meanT
  0.547170/0.547169、beam 7.0896 双侧、SSS
  delta 恰 0、bloom 1188/1265 非零。
- 变体 welcome_sss preview：indirect 面心
  (0.074526, 0.112045, 0.132508)，SSS delta
  mean r 0.000331/b 0.000007、frame delta max
  0.000036、GPU=CPU diff 3e-8、bloom bright
  6066 非零。量级小如实登记（welcome 间接场弱、
  transmit 衰减），非画面增益宣称。
- 负向探针：bad ICD → BLOCKED exit 3、帧 mtime
  不变、无 CPU 回退；unknown scene loud exit 1；
  probe mode 无 grid 大声（自测门）。

残余（大声登记，不假修）：切片内光源/阴影/探针
变化仍中心点求值；penumbra cap 8 截断（cap2
oracle mae 0.1206）；atlas analytic 代理非真
GLB 深度；SH L2 解析代理烘焙非真 GI；froxel
XY tile 4；module execute GPU_BLOCKED、temporal
reprojection、3D 纹理形态、真 GPU 帧率未验。
SSS indirect/ambient 一项残余本轮解除。帧只落
build/，bob traced 唯一验收。

## Temporal history reprojection 执行（线5，本轮）

攻登记残余「temporal reprojection 未接」：此前只有
integration 决策表（exponential_frame_count /
history_opacity / blend_history），无 history 网格
采样。基线先复现：selftest 239、probe 93 ok、
welcome full occupied 1,245,908 meanT
gpu 0.924556/cpu 0.924557 glow 32.7850 bloom
43026/38064、car occupied 987,892 meanT
0.547170/0.547169 beam 7.0896 bloom 1188/1265。

**形态**：新模块 `src/temporal.rt`（381 行）+
`src/gpu_temporal.rt`（250 行）。上一帧 blended
source/extinction 网格（stride 6，thickness 是当前
帧几何不混）按相机平移 shift=cam_cur−cam_prev
重投影进当前 froxel 格：当前中心 p → 上一帧
p+shift，透视除法得列分数坐标、深度映射逆得
slice 分数坐标，三线性采样，mix(current, history,
opacity) 在 integrate 前进 scatter；存回的 history
是 blended 网格（指数平均）。opacity 由决策表：
cap=exponential_frame_count（render/panoramic/无
reprojection/reset → 0），n=min(累积,cap)，
opacity=n/(n+1)，history 无效恰 0。上一帧描述符
= 当前描述符整体 +shift 平移（translate_desc）。
出上一帧视锥/深度范围的 froxel 是 disoccluded，
恰保留当前值（不 clamp 鬼影、不黑边）。防双计：
history 是 mix 替换不是叠加，bloom 喂入仍
integrated in-scatter 单独导出。CPU scene 帧循环
（render_scene_frame_temporal，导出 blended 网格+
census）+ sss_frame 同入口 + GPU stage 7
（dispatch 在 scatter 与 integrate 之间，binding
scatter/history，params 2152..2156 opacity/shift，
params 总 2152→2156）+ GLSL 镜像 + 手发 SPIR-V
2795w 四面同步。opacity 0 时 GPU kernel 真分支
整段跳过、CPU 不采样，注册帧逐位不变。非零覆盖
走 welcome_temporal 双帧变体（shift
(0.02,0.008,0) 亚列抖动量级、navigating cap 8
累积 1 帧 opacity 恰 0.5，test descriptor）。
Eevee GPL 一行不抄。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报
帧率）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml
    build/eevee-volume-gpu-bin --scene welcome_temporal \
      --frame full --out build/eevee-volume-welcome-temporal-full-gpu.ppm \
      --report build/eevee-volume-welcome-temporal-full-gpu.txt

- selftest 239→**249**（+10 selftest_temporal：
  决策表 opacity、线性场采样 oracle、blend 代数、
  重投影几何、translate、双帧 welcome、opacity 0
  恒等、静止收敛、负探针、GPU chain）；probe
  93→**97 ok**、gpu_probe 74→**78 ok**。
- oracle：线性 history 场三线性采样 mae
  0.00000000 / max 0.00000003、中心恰精确、
  出格 5/5 拒绝；静止自混网格 delta <1e-6；
  opacity 0 带真 history 与无 history 帧 hdr/pixels
  逐位相同。
- welcome_temporal preview GPU=CPU：valid
  228,594/230,400（99.2%）、max source delta
  0.23926878、delta mean G +0.00000162、mean G
  gpu=cpu 0.231296、bloom 非零、sentinel 0。
- welcome_temporal full 854×480 GPU=CPU 六位：
  valid 1,625,367/1,643,520（98.9%）、occupied
  1,245,908 双侧、mean RGB gpu
  (0.247229,0.230769,0.203986)/cpu
  (0.247230,0.230769,0.203986)、glow
  32.7822/32.7823（无 history 孪生 32.7850）、
  meanT 0.924554/0.924555（孪生
  0.924556/0.924557）、delta mean G +2.64e-6、
  bloom bright 43075/cover 38111 非零（孪生
  43026/38064，scatter 喂入随 blend 微移如实
  登记）、sentinel 0。量级小如实：亚列 shift +
  薄雾，temporal 是重分布不是增益宣称。
- 不回退：注册 welcome/car full 数字与基线逐位
  一致（上基线行；temporal stage 真 dispatch、
  opacity 恰 0、groups 25680）；synthetic/welcome
  preview、SSS/bloom 数字不变（gpu_probe 全绿）。
  首跑抓出 shadow-off 孪生未走 temporal 使
  meanT 断言误报，孪生改同走双帧后全绿（登记）。
- 负探针：bad ICD → BLOCKED exit 3、帧 mtime
  不变、无 CPU 回退；unknown scene loud exit 1
  （gpu_probe 内）；opacity 1.5/NaN、shift inf、
  history 形状/NaN/tex 不符大声。hb_cli 构建
  核查 ok（temporal/gpu_temporal 纯模块不链
  libvulkan）。证据 build/eevee-volume-welcome-
  temporal-{gpu,full-gpu}.ppm + .txt，只在
  build/，不进 preview/台账；bob traced 唯一验收。

残余（大声登记，不假修）：重投影只有相机平移、
无上一帧基旋转（描述符不带 previous basis）；
history 是 CPU 上传网格、非 GPU 常驻纹理跨帧
乒乓；切片内光源/阴影/探针变化仍中心点求值；
penumbra cap 8 截断（cap2 oracle mae 0.1206）；
atlas analytic 代理非真 GLB 深度；SH L2 解析
代理烘焙非真 GI；froxel XY tile 4；module
execute GPU_BLOCKED、3D 纹理形态、真 GPU 帧率
未验。temporal reprojection 一项残余本轮解除。

## Temporal previous-basis rotation 执行（线5，本轮）

攻登记残余「重投影只有相机平移、无上一帧基旋转」。
基线（上节登记 + 本轮 CPU 复现注册帧）：selftest
249、welcome full occupied 1,245,908 meanT cpu
0.924557 glow 32.7850 bloom bright 43026、car
occupied 987,892 meanT 0.547169 beam 7.0896 bloom
1188；welcome_temporal 平移版 preview valid
228,594/230,400 max source delta 0.23926878。

**形态**：TemporalBlend 携带 previous basis 行主序
旋转 R（R = R_prev^T R_cur）+ previous view 坐标
shift，重投影 q = R p + shift（identity R 逐位退化
旧平移式，translate_desc = previous_desc identity
孪生断言相等）。validate_blend 大声校验 proper
rotation：行单位正交 + det +1，反射/缩放/剪切/NaN
全拒。previous_desc 同映射构造上一帧描述符：点
q = R p + shift、光方向只旋 R、density box 取八角
映射 AABB（保守扩张登记）、floor_y 取映射点 y
（yaw 下地板平面不变恰精确，倾斜基为登记近似）、
cube 轴对齐小角形登记。注册变体 welcome_temporal
加 TEMPORAL_YAW = 0.01 rad（约 0.74 froxel 列位移，
一侧开 disoccluded 条）。CPU scene 重投影 + GLSL +
手发 SPIR-V（temporal stage 2795→2996w）四面同步，
params 2152..2165 opacity/shift/basis（总
2156→2165，注册帧默认 opacity/shift 恰 0 + identity
basis，kernel 整段分支跳过、帧逐位不变）。防双计
不变：history mix 替换非叠加，bloom 喂入仍
integrated in-scatter 单独导出。Eevee GPL 一行不抄。

验证（SwiftShader 软件 Vulkan，非真 GPU、不报
帧率）：

    ocaml -I tools crates/hb_eevee_volume/probe.ml
    ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml
    build/eevee-volume-gpu-bin --scene welcome_temporal \
      --frame full --out build/eevee-volume-welcome-temporal-full-gpu.ppm \
      --report build/eevee-volume-welcome-temporal-full-gpu.txt

- selftest 249→**250**（+1 basis rotation oracle：
  det/正交/转置往返、直前方解析映射、yaw 列位移、
  反射/缩放/剪切/NaN 大声；previous_desc 解析断言
  并入原 translate 项）；probe **97 ok**、gpu_probe
  **78 ok** 全绿。
- oracle：basis det 1.00000000、正交误差
  0.00000000、转置往返 max 0.00000048；线性
  history 场 mae 0 / max 3e-8、中心恰精确、出格
  5/5 拒绝（不变）；opacity 0 带真 history 帧
  hdr/pixels 逐位相同（不变）。
- welcome_temporal preview GPU=CPU：valid
  227,617/230,400（98.8%，平移版 228,594，yaw
  disoccluded 条如实）、max source delta
  0.62884426（平移版 0.23926878，旋转重分布更
  大）、delta mean G +2.98e-6、mean G gpu=cpu
  0.231297、bloom 非零、sentinel 0。
- welcome_temporal full 854×480 GPU=CPU 六位：
  valid 1,622,966/1,643,520（98.7%）、occupied
  1,245,908 双侧、mean RGB gpu=cpu
  (0.247231,0.230770,0.203987)、shaft ratio
  gpu=cpu 32.7831（无 history 孪生 32.7850）、
  meanT gpu 0.924554/cpu 0.924555、delta mean G
  +3.53e-6、bloom bright 43077/cover 38116 非零
  （孪生 43026/38064，blend 微移登记）、basis
  sin 0.00999983 det 1.00000000、sentinel 0。
- 不回退：注册 welcome/car full occupied/meanT/
  glow 32.7850/beam 7.0896/bloom 43026/1188 与
  基线逐位一致，temporal opacity 恰 0、basis
  identity（sin 恰 0、det 1）；unknown scene loud
  exit 1（gpu_probe 内）；bad ICD → BLOCKED exit 3、
  帧 mtime 不变、无 CPU 回退。证据 build/eevee-volume-
  welcome-temporal-{gpu,full-gpu}.ppm + .txt，只在
  build/，不进 preview/台账；bob traced 唯一验收。

残余（大声登记，不假修）：history 仍是 CPU 上传
网格、非 GPU 常驻纹理跨帧乒乓；previous_desc 的
box AABB/floor/cube 轴对齐形只在 yaw/小角恰/
近似，倾斜基真 OBB/地板平面描述符不带；切片内
光源/阴影/探针变化仍中心点求值；penumbra cap 8
截断（cap2 oracle mae 0.1206）；atlas analytic
代理非真 GLB 深度；SH L2 解析代理烘焙非真 GI；
froxel XY tile 4；module execute GPU_BLOCKED、
3D 纹理形态、真 GPU 帧率未验。previous-basis
rotation 一项残余本轮解除。
