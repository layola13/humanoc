# EEVEE post CPU 执行面（线6，eevee 分支）

语义重实现（GPL 上游只读参考、一行不抄）。原 plan/math 面
（params/dof/film/ambient_occlusion/chain 等）不变，本轮在其上
加 CPU 真执行：DOF gather/scatter、TAA 历史重投影+clamp、
GTAO 式 AO 求值。GPU pass 仍全部 loud BLOCKED
（`chain::BLOCKED_REGISTRY` 8 项未动）；CPU 执行图不进
preview/台账，bob traced 唯一验收。

## 模块（crates/hb_eevee_post/src/）

| 文件 | 内容 |
|---|---|
| `image.rt` | 线性 RGB f64 图像、双线性采样、P6 PPM（gamma 1/2.2）、像素统计（mean/min/max/gradient energy、区域均值、MAE） |
| `exec_dof.rt` | DOF gather（fg/bg 分层）+ scatter（亮部 bokeh sprite） |
| `exec_taa.rt` | TAA 历史：运动矢量重投影 + 3×3 邻域盒 clamp + EMA 累积 + 深度遮挡重置 |
| `exec_ao.rt` | GTAO 式地平线扫描 AO（slice/step、距离 falloff、angle_bias） |
| `exec_scene.rt` | 合成场景、解析断言（23 项，进 selftest）、256×144 demo 出 PPM + 统计 |

入口：`ocaml -I tools crates/hb_eevee_post/exec.ml [out_dir]`
（默认 `build/eevee-post-exec/`，gitignored；Rattle `--unproved`，
std `.rti` 复用）。selftest：
`ocaml -I tools crates/hb_eevee_post/probe.ml`，121 → **144**
（+23 执行面断言）。

## 语义口径（与上游的异同，明说）

- **DOF**：CoC 为带符号像素半径（>0 背景、<0 前景、0 锐利，
  本 CPU 面约定）。Gather 权重 = 样本圆盘对中心像素的覆盖
  `clamp(|coc|-dist+0.5,0,1)`，黄金角螺旋核（默认半径 12、
  128 样本）；背景层排除前景样本，前景单独 gather 成层，
  alpha = 前景权重和 / 全覆盖权重和（实心前景 alpha=1、
  直边处 ≈0.5、边外软衰减）。Scatter 只处理
  `|coc| > scatter_coc_threshold`（上游硬编码 4.0）且亮度超
  `scatter_color_threshold` 的像素的超额部分，按 CoC 圆盘
  （blades≥3 时多边形，复用 `dof::circle_to_polygon_radius`）
  归一化泼洒：内部源能量守恒、边界裁剪。
- **TAA**：运动矢量为当前帧→上一帧像素偏移；历史双线性
  重投影后 clamp 进当前帧 3×3 邻域 min/max 盒（逐通道），
  故场景切换/遮挡后历史不可能离开当前帧局部色域。
  alpha = max(min_alpha=0.1, 1/(帧数+1))：静止场景先是精确
  滑动平均、后转 EMA。出帧或深度差超容差 → 重置（alpha=1）。
- **AO**：逐像素 slice 方向（复用
  `ambient_occlusion::slice_angle_turns` + 确定性像素噪声）
  双向步进位置缓冲，地平线仰角 = 切平面上高度角，距离
  falloff `1/(1+(d/distance)^2)` 衰减，`angle_bias` 展宽
  遮挡锥，可见度 = cos(地平线角) 逐 slice 平均。与上游差异：
  上游是 hiz 步进存地平线 bitmask、着色时对投影法线弧积分；
  本面直 march 位置缓冲、cos 可见度——是 GTAO 式近似，
  不是上游 bitmask 的等价复刻。

## 解析断言（exec_scene::run_exec_checks，23 项）

- DOF：常数图任意 CoC 场不变（MAE<1e-9）；锐利带内部恒等；
  梯度能量下降 >35%；前景向锐利带溢出、实心前景不透明；
  scatter 脉冲能量守恒（>99%）且峰值摊开（4.0→<0.5）；
  CoC 低于阈值不 scatter（负向探针）；参数非法 loud。
- TAA：静止噪声 32 帧 MAE 单调下降且 <首帧 35%；
  平移场景重投影 MAE < 无重投影 60%（关 clamp 隔离变量：
  开 clamp 时邻域盒已替无重投影兜底，实测比值 ~0.65；
  关 clamp 隔离后 ~0.22）；场景切换 clamp 后一帧精确归零、
  关 clamp 残影 MAE>0.5（负向探针）；深度跳变全帧重置。
- AO：平面 AO>0.999 且零遮挡像素；墙角折线比墙面暗 >0.08、
  min<0.87、均值合理、离折线单调恢复；strength=0 关闭；
  angle_bias 单调；参数非法 loud。

## Demo 实测（256×144，2027-01-01）

```
dof: grad_energy 0.036226 -> 0.005719  mean_lum 0.5362 -> 0.5287  max_lum 3.642 -> 1.071
dof: fg=12288 bg=12288 sharp=12288 scatter_sources=116 scatter_energy 306.4395 -> 306.4395
dof: bg_band_mean 0.4804 -> 0.5203  sharp_band_mean 0.6570 -> 0.6570  fg_band_mean 0.4968 -> 0.4968
taa mae vs clean: f1=0.07455 f2=0.04851 f4=0.03367 f8=0.02389 f16=0.01863 f32=0.01722
taa: grad_energy input 0.015046 -> output 0.001062
ao: mean 0.9799 min 0.8132 max 0.9995 occluded_px 14935 crease 0.8872 wall 0.9977
ao: albedo_mean_lum 0.6942 -> shaded 0.6803
```

产物 PPM（build/eevee-post-exec/）：dof_input/output、
taa_input/output、ao_albedo/output/map。目检：背景棋盘虚化
+bokeh 光斑可辨、锐利条纹带清晰、前景色块边缘软溢出；
TAA 输出噪声基本消除；AO 折线/地面交界暗角可辨。
TAA reset=144/帧 = 最右一列（mv=+1 出帧），非异常。

## Blocked（未假装完成）

- 全部 GPU pass：DOF gather/scatter/resolve 与 bokeh LUT、
  film accumulate/copy、TAA 历史整流、AO hiz 地平线扫描、
  motion blur、velocity prepass、cryptomatte（registry 8 项）。
- DOF：上游 tile dilate/flatten、half-res gather、hole fill、
  slight-focus 与 jitter 累积路径未做 CPU 等价；本面全分辨率
  单 pass gather+scatter。
- TAA：上游 film 像素滤波权重、overscan/scaling、panoramic
  历史未接；本面为邻域盒 clamp + EMA 的执行参考。
- AO：上游 bitmask 地平线 + 法线弧积分、fast-GI 辐照度、
  thickness 启发式未做；本面 cos 可见度近似。
- 与真实渲染管线的接线（从 bob/场景拿 color/depth/motion/
  normal 缓冲）不在本线范围；输入均为合成缓冲。
