# EEVEE material 执行面（线2 / hb_eevee_material）

状态：BxDF 真求值 CPU 参考已落码并出图验证。bob traced 仍是唯一
验收真相；本线所有帧/图不进 `preview/`、不进相似度台账。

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

## 验证数字（2027-01-01 本机实测）

- crate selftest 37 项全绿（probe 独立二进制）；hb_cli 全量编译
  通过。hb_cli selftest 当轮先挂在 hb_eevee_light 他线进行中改动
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
- 节点图 codegen（GPU_material → shader）、GPU 执行编译后
  material/world shader：`nodetree_codegen_blocked` /
  `gpu_execute_blocked` 维持原样。CPU 参考求值不等于 Eevee GPU
  管线（gbuffer bin、灯光剔除、probe 积分归各自线）。
- 多重散射 GGX 能量补偿未做（粗糙金属反照率 <1 已如实登记）。
- 环境项为常数近似，未接球谐/atlas probe 采样。
