# Bloom 校准表（Bevy → bob 单强度通道）

2026-12-30。用户发现 bloom 与原版差别很大，本线对照 Bevy
原版（`~/workspace/refs/bevy/crates/bevy_post_process/src/bloom/`）
与 bob 实现（`bob/src/render.rt` 的 `bloom()`，只读核对，
submodule 不动）做像素探针校准。结论先行：**旧换算
`bloom = intensity`（NATURAL → 0.15）错在三处**——bob 只散射
阈值以上的 excess、bob 光晕支撑半径 ≤42px 而 Bevy 是全屏
mip 洗、且 bloom_3d 根本没用 HDR emissive（neon 预设
emission_strength=5、颜色带偏色，对原版 50/150/1000）。
校准后 NATURAL → `bloom=0.3`，bloom_3d 用 mat= 真 HDR
emissive（Karis 有效值）+ 黑底。

## Bevy 原版（settings.rs / mod.rs / bloom.wesl）

| 预设 | intensity | lf_boost | curvature | high_pass | prefilter thr/soft | composite | scale |
|---|---|---|---|---|---|---|---|
| NATURAL（默认） | 0.15 | 0.7 | 0.95 | 1.0 | 0 / 0 | EnergyConserving | (1,1) |
| ANAMORPHIC | 0.15 | 0.7 | 0.95 | 1.0 | 0 / 0 | EnergyConserving | (4,1)，mip 1024 |
| OLD_SCHOOL | 0.05 | 0.7 | 0.95 | 1.0 | 0.6 / 0.2 | Additive | (1,1) |
| SCREEN_BLUR | 1.0 | 0 | 0 | 1/3 | 0 / 0 | EnergyConserving | (1,1) |

机制：HDR 目标 → 8 级 mip 链（`mip_count =
max_mip_dimension.ilog2()-1`，512 → 8；纹理高缩到 512）→
逐级 upsample 按 `compute_blend_factor(mip)` 混合回原图。
首级 downsample 带 Karis firefly 抑制
（权重 `1/(1+luma/4)`，Rec.709 luma），prefilter 开启时
再过 soft-threshold（`soft_threshold`，二次 knee）。
EnergyConserving 混合为 `src*const + dst*(1-const)`，
Additive 为 `src*const + dst`。

各 mip 有效权重（NATURAL，解析计算）：原图保留 0.85，
D0=0.0423、D1=0.0275、D2=0.0204、D3=0.0152、D4=0.0113、
D5=0.0084、D6=0.0063、D7=0.0184。即散射总量 = intensity
= 0.15，其中 53% 在 D2 以下的宽 mip（全屏洗）。
OLD_SCHOOL Additive 总添加量 = 权重和 0.174（不是
intensity 0.05）；SCREEN_BLUR 原图权重 0、全模糊。

## bob 真通道（render.rt bloom()）

单参数 `render(bloom=k)`，k∈[0,1]，`auto` = 暗夜自动 0.15。
算法：`thr = 1/exposure_gain`；每像素只取 excess
`b = v * max(max_comp - thr, 0)/max_comp`；源像素扣
`k*b`（能量守恒式），再加回三档 box blur：
权重 0.55/0.30/0.15，半径 r/4r/16r（r = max(h/360,1)，
480p 时 1/4/16px，每档双轴各 2 趟），**支撑半径上限约
2*(1+4+16) = 42px**。无 threshold/softness/composite/
scale/lf 参数面；tonemap 默认 ACES（无 TonyMcMapface）。

## 像素探针（实测）

单发光球（r≈24px，黑底，854×480，`--fast`，bob 真渲染）
扫 emission × k，量蓝通道字节均值（core<25px /
halo 25–45 / 45–90 / 90–180px）：

| emission | k | core | halo25–45 | halo45–90 | halo90–180 |
|---|---|---|---|---|---|
| 0.5 | 0–1 任意 | 170 | 0 | 0 | 0 |
| 1 | 0–1 任意 | 198 | 0 | 0 | 0 |
| 2 | 0.15 / 0.3 / 1 | 219/222/229 | 3.7/8.1/27.5 | ~0/0.1/0.3 | 0 |
| 5 | 0.15 / 0.3 / 1 | 236/242/248 | 17.4/33.1/81.1 | 0.2/0.4/1.7 | 0 |
| 50 | 0.15 / 0.3 / 1 | 253/254/255 | 115/157/217 | 3.4/6.6/17.2 | 0 |
| 150 | 0.15 / 0.3 / 1 | 255 | 181/214/244 | 9.5/16.2/32.2 | 0 |
| 1000 | 0.15 / 0.3 / 1 | 255 | 244/251/255 | 32.3/42.3/58.9 | 0 |

负向探针结论：**emission ≤ 1 时任何 k 都零 bloom**
（阈值 thr 在 1–2 之间，暗部不溢 ✓ 但中亮部也不散射，
与 NATURAL threshold=0 全图散射不同）；90px 以外恒 0
（宽洗缺失，k 补不回来）。

Bevy 链解析模拟（同盘面、8 mip、Karis、blend 权重，
ACES+sRGB 字节近似；原版 TonyMcMapface 另有去饱和差异）：

| 场景 | core | halo25–45 | halo45–90 | halo90–180 |
|---|---|---|---|---|
| 蓝 E=5 | 242 | 31.5 | 3.8 | 1.2 |
| 蓝 E=50 | 253 | 112 | 28.4 | 10.0 |
| 蓝 E=150 | 254 | 140 | 42.5 | 16.9 |
| 白 E=1000 | 246 | 30.4 | 3.4 | 1.1 |
| 红 E=50 | 251 | 76.4 | 14.7 | 4.4 |

对照读数：E=5 时 bob k=0.3 的近晕 33.1 ≈ Bevy 31.5
（k=0.15 只有 17.4，约一半）；E=150 未缩放时 bob
k=0.15 近晕已 181 > Bevy 140，白 1000 更是 244 ≫ 30
——Bevy 的 Karis 抑制把 HDR 输入压到
`E/(1+luma(E)/4)` 量级（蓝150→40.5、白1000→4.0、
红50→13.7），bob 无此抑制。

## 校准换算（已落地 hb_post_process::bob_bloom）

```
scattered = EC ? blend_factor(0) (= intensity)
               : Σ mip 权重（Additive 总添加量）
k = min(1, 2 * scattered)        // NATURAL 0.15 -> 0.30
HDR emissive 作者值先 Karis 缩放: E_bob = E / (1 + luma(E)/4)
```

| 预设 | scattered | k | 备注 |
|---|---|---|---|
| NATURAL | 0.15 | **0.30** | 近晕量级对齐（E≈5 参考点 + Karis 缩放后各色一致） |
| ANAMORPHIC | 0.15 | 0.30 | scale (4,1) blocked，严格降级拒绝 |
| OLD_SCHOOL | 0.174 | 0.349 | prefilter/composite blocked，严格降级拒绝；2× 因子为外推未探针 |
| SCREEN_BLUR | 1.0 | 1.0 | 全模糊近似（bob 仍保留 thr 以下部分） |

因子 2 的依据：bob 只散射阈值 excess 且权重集中在
紧 blur，Bevy 散射全图且权重偏宽 mip；以近晕
（25–45px）带字节量级对齐为准（远洗 bob 结构上缺失，
不拿 k 硬补，否则近晕爆）。Additive 总量需 k>1 时
拒绝（blocked），负向探针保留在 bloom.rt selftest：
无 HDR 拒绝、OLD_SCHOOL/ANAMORPHIC 严格拒绝、softness
越界拒绝、NaN 拒绝。

bloom_3d 已按此修正：`bloom=0.3`，mat= emissive
蓝 (0,0,1)/40.5、白 (1,1,1)/4、红 (1,0,0)/13.7，
基色黑（原版无光、纯 emissive），黑球/背景纯黑。

## blocked 登记（bob 无对应面，不假修）

- **宽 mip 洗**（45px 以外，NATURAL 散射的 ~53%）：
  bob 支撑 ≤42px，远晕恒 0（探针实测）。同场景观感
  仍比原版「紧」：近晕量级已对齐，远洗缺失。
- **threshold / threshold_softness**：bob 阈值被
  exposure gain 绑死（thr=1/gain），不可调；NATURAL 的
  0 阈值（中亮部也散射）做不到——emission≤1 零 bloom。
- **composite_mode**：bob 恒能量守恒式（源扣 k*b）；
  Additive 的「源不扣、纯叠加」做不到，k 只对齐添加量。
- **low_frequency_boost / curvature / high_pass_frequency
  的剖面形状**：只经 scattered 总量进入 k，空间剖面不变。
- **scale（anamorphic）/ max_mip_dimension**：无对应面
  （mip 数只影响 Additive 权重和的计算）。
- **TonyMcMapface tonemapping**：bob 无此曲线（默认
  ACES），高亮去饱和观感不同；bloom_3d 键盘调参、
  bounce 动画仍 blocked/static（既有登记）。
- **emissive 照亮邻居**：bob 路径追踪下 emissive 是
  真光源，Bevy emissive 不照亮他人；Karis 缩放同时
  把这项压小，`--fast` 验收口径下不显。

## bob 1.4 复验（2026-12-30，tools/calibration_probe.ml bloom）

同探针场景重测与上表逐项吻合（1.4 未改 bloom 通道）：
E=1 任意 k 零晕（core 198.4）；E=5 k=0/0.15/0.3/0.8
近晕 0/17.4/33.1/70.1；E=40.5（蓝 150 的 Karis 有效值）
k=0.3 近晕 144.1、45–90px 5.4；E=150 k=0.15/0.3 近晕
181.0/213.6；90px 以外恒 0。k=0 时 core 228.7（E=40.5）
为自动压暗，k>0 后 core 回升至 254——bloom 通道在
压暗前取 excess，登记为观感残差。NATURAL k=0.30
维持不变。

## 旧示例同步（2026-12-30 已改）

原登记的校准前旧值已全部同步（main.rt/gen.ml/.humanoc
三件套，Extract 等价复验；预览图待 Action 重渲回仓）：
contact_shadows、depth_of_field、pan_orbit_camera_cad、
scrolling_fog、volumetric_fog 由 0.15 → 0.3（原版
Bloom::default/NATURAL，intensity 0.15）；mesh_ray_cast
由 0.1 → 0.3（原版 Bloom::default）；animation_events
由 0.4 → 0.8（原版 intensity=0.4 的 NATURAL 变体，
k=2·0.4）。fog_volumes 原版无 Bloom、仓内亦无 bloom=
行，自登记表移除。
