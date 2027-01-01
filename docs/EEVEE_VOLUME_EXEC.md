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
