# EEVEE probe/GI CPU 执行面（线4 exec 轮）

`crates/hb_eevee_probe/` 语义面（sphere/planar/volume/
lightcache/registry）之上新增真执行面：反射像素真算出来，
不是登记。GPL 参考只读、语义重实现，一行未抄。bob traced
仍是唯一验收；本面帧不进 preview/相似度台账。GPU
capture/remap/convolve/select/planar capture shader 仍
loud blocked（`execution_blocked`），本面是 CPU 参考执行。

## 落地

- `src/exec.rt`（698 行）
  - sphere probe 八面体 atlas：解析环境（天空梯度+太阳盘+
    红/蓝/绿方向瓣，HDR）逐 texel 中心 decode 捕获进
    128×128 八面体 tile；2×2 box 下采样建 5 级 mip 链
    （128→8，`SPHERE_PROBE_MIPMAP_LEVELS`）；fold-aware
    双线性采样（越界 texel 经 decode→re-encode 折回，
    -z 极点/赤道缝连续）；roughness→lod 三线性采样；
    roughness≥0.7 起按 `roughness_mix_factor` 混向 SH
    diffuse（irradiance/π），0.9 纯 SH。
  - SH L0+L1 投影/求值：Fibonacci 球求积经
    `sh_accumulate` 投影解析环境，与闭式系数/irradiance
    断言（常数环境 c0=L·2√π、E=πL；线性梯度
    L=base+slope·z 的 c_z=slope·SH_L1·4π/3、
    E(±z)=π·base±(2π/3)·slope）；基正交归一数值验；
    capture→SH→irradiance 闭环；low-freq 主方向。
- `src/mirror.rt`（423 行）
  - planar mirror CPU 参考渲染 320×180：z=0 光泽棋盘
    地板即同步的 planar probe 平面，反射光线走
    `reflect_direction` 真追踪镜像场景（红/蓝球、绿盒、
    黄柱在地板中镜像可辨）；球体/盒着色采样 sphere
    probe atlas 做 env 反射（welcome 反射缺失痛点面）；
    背景亦 atlas 采样。PPM 写出（tonemap c/(1+c)+gamma）。
- 入口：`ocaml -I tools crates/hb_eevee_probe/probe.ml`
  （rattle `--unproved`，std `.rti` 复用）→ selftest
  含 exec 断言，另写 `build/eevee-probe-planar.ppm` 与
  `build/eevee-probe-atlas.ppm`（5 级 mip 并排条）并
  打印像素统计。生成图不进仓。

## 实测（2027-01-01 本地）

- selftest 62（语义 45 + exec 17）全过。
- 八面体 encode/decode 往返最大方向误差 3.331e-16
  （4096 Fibonacci 方向 + 六轴）。
- 太阳峰值亮度随 roughness 单调下降：r=0 → 21.070，
  r=0.35 → 13.490，r=0.7 → 1.074（mip convolve 真模糊）。
- SH irradiance 闭式误差：常数环境 1.726e-7，梯度
  环境 6.827e-10。
- planar 帧 320×180：地板 32102 px，其中反射命中物体
  6321 px（红 2821 / 蓝 1451 / 绿 1540 / 其余黄柱），
  物体 7966 px，背景 17532 px；地板平均亮度 0.4288，
  反射贡献均值 +0.2080（相对纯 diffuse 地板），物体
  env 反射采样亮度均值 0.4076，全图平均亮度 0.5075。
  目检：红/蓝球、绿盒、黄柱镜像在地板中清晰可辨。

## Blocked / 残余（如实登记）

- GPU 执行全 blocked：cubemap capture、octahedral
  remap/convolve shader、SH extraction/sum shader、
  probe select、planar capture pass/framebuffer、
  irradiance atlas 上传、surfel bake。本面 CPU 参考
  不冒充 GPU 等价。
- convolve 为 2×2 box 下采样，非上游 GGX 重要性采样
  convolve；roughness→lod 沿用语义面共享常数映射，
  shader 精确 lod bias 未对 GLSL 核（语义面已登记）。
- planar 反射为单次镜像追踪 + Schlick 形 fresnel
  权重（0.55 基底的光泽地板），无 roughness 模糊反射、
  无 clip plane 裁剪场景、无 parallax 采样偏移执行。
- 环境为解析函数捕获，非真实场景 cubemap capture；
  sphere probe parallax/influence 选择未进本面渲染
  （语义面已有公式，未接执行）。
- volume probe（irradiance grid）执行面未做：brick
  采样/trilinear 求值仍只有语义面公式，登记待下一轮。
