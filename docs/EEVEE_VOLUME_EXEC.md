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
