# EEVEE material 执行面（线2 / hb_eevee_material）

状态：BxDF 真求值 CPU 参考已落码并出图验证；自有 GLSL BxDF
fragment 已接真 GPU 执行（hb_pc_spirv lowering + hb_gpu pass
helper + SwiftShader Vulkan 真 draw + readback 与 CPU 对拍，
见下）。bob traced 仍是唯一验收真相；本线所有帧/图不进
`preview/`、不进相似度台账。

## GPL 红线

Eevee 为 GPL-2.0-or-later，一行不抄。`bxdf.rt` 全部公式来自公开
文献，语义形状对齐本 crate 已有的 closure 表（`closure.rt`）：

| 闭包/层 | 模型 | 出处 |
|---|---|---|
| Diffuse | Lambert `albedo/pi` | 经典 |
| Oren-Nayar | 定性 A/B 形，`sigma = roughness*pi/2` | Oren & Nayar 1994 |
| GGX reflection | Trowbridge-Reitz D，`alpha = roughness^2` | Walter et al. 2007 |
| 几何项 | Smith 高度相关 G | Heitz 2014 |
| Fresnel | Schlick 近似，F0 由 IOR `((n-1)/(n+1))^2` | Schlick 1994 |
| Clearcoat | 独立 GGX 层，F0=0.04（IOR 1.5），下层按 `1-coat*F` 衰减 | principled 分层通例 |
| Sheen | Charlie NDF + 可见性近似 `1/(4(NoL+NoV-NoLNoV))` | Estevez & Kulla 2017 |
| Translucent | wrap-diffuse 背光项（标注近似，非透射求解） | — |

分层（`MaterialBxdf`）：metallic 把 F0 从电介质值混向 base color、
杀 diffuse；diffuse/clearcoat 衰减取 `F(NoL)` 与 `F(NoV)` 平均，
保 BRDF 互易性（单边 view 衰减是经典互易破坏点，selftest 钉住）。

## 执行面

- `crates/hb_eevee_material/src/bxdf.rt`（677 行）：上述求值 +
  `eval_closure` 按 `ClosureSurfaceParams` 分发 + 半球方向反照率
  积分（确定性中点求积，能量守恒探针）。
- `crates/hb_eevee_material/src/ball.rt`（254 行）：材质球 probe
  渲染，方向光 + 环境常数近似（非 probe 积分，那是
  hb_eevee_probe 的面），PPM P6 + 线性亮度像素统计。
- `src/main.rt` + `probe.ml`：standalone 探针（照 volume 线形态），
  Rattle `--unproved` + std `.rti` 复用；OCaml 侧独立解析断言
  （解析 oracle + 独立重解析 PPM 验中心/环带/角像素）。

跑法（仓根）：`ocaml -I tools crates/hb_eevee_material/probe.ml`
产物：`build/eevee_material_ball.ppm`（160x160，76815 字节，不进仓）。

## GPU 执行面（自有 GLSL → SPIR-V → SwiftShader 真 draw）

- `src/glsl.rt`（649 行，纯模块，进 lib）：自有 GLSL 全屏三角
  vertex + BxDF fragment（Lambert/Oren-Nayar 分支、GGX D +
  Smith 高度相关 G + Schlick、clearcoat GGX 层、Charlie
  sheen，逐运算镜像 `bxdf.rt`/`ball.rt`；GPL 代码一行不抄），
  std140 uniform 打包（9 个 vec4，144 字节）、CPU mirror
  shade/render、readback 对拍统计。diffuse 粗糙度 uniform
  =0 走 Lambert（与 ball.rt 同场景），>0 走 Oren-Nayar
  分层（CPU mirror 同步换 diffuse 瓣，其余层不变）。
- `src/gpu_main.rt`（575 行，standalone 根，不进 lib，
  hb_cli 不链 foreign code）：`hb_pc_spirv::lower_glsl_subset`
  lowering + 结构 validate + uniform layout 断言（1 block、
  set0/binding0、9 member offset 0..128 步长 16、144 字节，
  与打包口径逐项核对，不盲信）；`hb_gpu` 既有 helper
  （fog_device bring-up、fog_depth pass/descriptor/pipeline/
  submit、geometry uniform/readback buffer、resources
  shader module；extern 只在 hb_gpu::sys）建真 graphics
  pipeline，全屏三角 draw 160x160 材质球，transfer copy
  readback 后逐像素对 CPU mirror 断言（mean≤1B、max≤4B、
  >4B 像素=0；UNORM 舍入 vs CPU 截断本身差 ≤1B）。
  Lambert、Oren-Nayar（粗糙度 0.85）两配置 + Lambert
  重跑字节一致 + 两配置 readback 必须不同（防瓣未执行）。
- `gpu_probe.ml`（324 行）：rattle imports/image/link 链
  （gpu_build.ml 形态，std .rti 预编译复用，中间物缓存
  `build/eevee-material-gpu-obj/`），pin
  `VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json`，
  独立断言 device/SPIR-V 词数/layout/对拍指标并重解析
  证据 PPM。跑法（仓根）：
  `ocaml -I tools crates/hb_eevee_material/gpu_probe.ml`
  产物：`build/eevee-material-gpu-lambert.ppm`、
  `build/eevee-material-gpu-oren-nayar.ppm`
  （160x160，各 76815 字节，不进仓、不进 preview/）。
  无 ICD/无设备大声 BLOCKED exit 3，不出帧、不回退 CPU
  冒充（负向探针实测：坏 ICD 路径 exit 3）。
- lowering 子集坑登记：`hb_pc_spirv` 的 blocked_type_name
  按 `mat` 前缀判类型名，GLSL 用户函数名不得以 `mat`
  开头（原 `material_f0`/`eval_material` 被误判 constructor
  loud blocked，已改 `surface_fzero`/`eval_surface`）。

### GPU 验证数字（2027-01-01 本机实测）

- device：SwiftShader Device (Subzero)，type=cpu，
  api=1.3.0，loader libvulkan 1.3.275，graphics queue
  family 0；SPIR-V vertex 233 词 / fragment 4391 词，
  uniform block 144 字节 9 member，pipeline 真创建。
- readback vs CPU（25600 像素/配置）：Lambert mean
  0.2496B、max 1B、bad 0；Oren-Nayar mean 0.2515B、
  max 1B、bad 0；Lambert 重跑 mean/max 同值且与首跑
  字节一致；两配置 readback 不同。误差量级即 UNORM
  舍入差，线性值实质一致。
- GPU PPM 独立重解析：中心 137.3 > 环带 105.6 > 角
  29.0（显示域均值），与 CPU 球同形。
- crate selftest 42 项（lib 口径，含 glsl 4 项）全绿；
  CPU probe 与 gpu_probe 均全绿。

## 验证数字（2027-01-01 本机实测）

- crate selftest 当轮 37 项全绿（probe 独立二进制；GPU 面
  落地后 42 项，见上）；hb_cli 全量编译通过。hb_cli
  selftest 当轮先挂在 hb_eevee_light 他线进行中改动
  （`exec atlas scenario`），未跑到 material，非本线回归。
- Fresnel：F0(IOR 1.5)=0.040000，Schlick 掠射端点=1.000000。
- GGX D 峰（NoH=1, roughness 0.5）=5.092958 = `1/(pi*0.25^2)` 解析值。
- 能量（方向反照率，V=N）：白 diffuse 0.976021（≤1，近 1）；
  白金属 roughness 0.5 为 0.916211（单次散射能量损失，如实报，
  不补多重散射冒充）；clearcoat/sheen/掠射视角均 ≤1.05–1.1 界内
  （selftest 钉住）。
- 材质球（红电介质 + clearcoat 0.6 + sheen 0.35，左上前光）：
  中心亮度 0.373159，边缘环带均值 0.228989，盘面均值 0.307729，
  峰值 22.958622 位于 (61,58)（左上高光），角背景 0.008144，
  盘面像素 17016/25600。OCaml 独立解析 PPM：中心 136.3 >
  环带 105.1 > 角 29.0（显示域均值）。
- roughness 趋势：GGX 峰随 roughness 0.1→0.9 单调降、离峰瓣变宽；
  渲染球 roughness 0.08 峰值 > 0.85 峰值 2 倍（selftest 钉住）。

## Blocked（大声拒绝，不假执行）

- GGX refraction / thin glass / BSSRDF Burley 闭包求值：
  `eval_closure` 返回 blocked 错误（透射/次表面求解未做）。
- 节点图 codegen（GPU_material → shader）、GPU 执行
  Eevee 编译出的 material/world shader（nodetree 产物、
  surf_world、gbuffer bin/灯光剔除/probe 积分管线）：
  `nodetree_codegen_blocked` / `gpu_execute_blocked`
  维持 loud blocked。自有 GLSL BxDF 球真 GPU 执行
  （上节）不等于 Eevee GPU 管线，各自线面不冒充。
- 真显卡帧率/驱动差异未验（SwiftShader 软件 Vulkan）；
  GPU 面只证 fragment 真执行 + readback 与 CPU 一致。
- 多重散射 GGX 能量补偿未做（粗糙金属反照率 <1 已如实登记）。
- 环境项为常数近似，未接球谐/atlas probe 采样。
