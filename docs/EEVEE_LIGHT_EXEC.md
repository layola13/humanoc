# EEVEE light/shadow 执行面（线3，eevee 分支）

语义面见 `crates/hb_eevee_light/src/{light,culling,shadow,cascade}.rt`；
本轮把三条执行链在 CPU 上真跑起来（GPU compute/采样仍大声 blocked，
`lib.rt` 的 `gpu_execute_culling/shadow` 不变）。GPL 参考只读
（`~/workspace/refs/blender`），语义重实现、一行未抄。bob traced
仍是唯一验收真相：本轮产物不进 `preview/`、不进相似度台账。

## 跑法

```sh
ocaml -I tools crates/hb_eevee_light/probe.ml   # 仓根执行
```

probe.ml 用 `--unproved` + 预编译 std `.rti`（`tools/rattle_std.ml`）
独立编译 `src/main.rt`，跑 selftest（35 项，语义 31 + 执行 4）、
打印 key=value 执行统计、写 `build/eevee_light_shadow.ppm`，并在
OCaml 侧独立断言数字与 PPM 字节（头/尺寸/三色像素计数）。

## 1. Tiled + Z-bin 光源剔除真执行（`src/exec_culling.rt`）

确定性合成场景：512 个 local（omni/spot/rect 混合，视锥内散布，
半径 1.5–7）+ 2 个 sun（绕过 2.5D 剔除）。植入剔除例：32 个远平面
外、16 个零影响半径、8 个 spot 金字塔错过视锥（三类不交）。
真跑 select → sort（Z 序）→ zbin（4096 bin）→ tile bitmap
（854×480，tile 32，27×15=405 tile），再以 iterator
（tile bitmap ∩ zbin 区间）对 38160 个片段样本（像素网格 × 几何
深度梯）逐个与 3D 影响球真值 brute-force 对照。

实测（2027-01-01 本机 probe）：

| 项 | 值 |
|---|---|
| visible / select 剔除 | 456 / 56（=32+16+8，精确） |
| tile 列表 avg / max / 空 tile | 48.34 / 80 / 0 |
| 样本漏光 leaks | **0 / 38160** |
| iterator 候选 avg / 真值 avg / max | 12.42 / 5.20 / 44 |
| 剔除率 1 − avg候选/visible | 0.9728 |

屏幕圆盘是上游逐 tile frustum/cone 测试的 CPU 保守替身
（角半径 asin(r/d) × 离轴 sec² 放大 ×1.1+2px）；保守性由
leaks=0 实证，不靠断言。候选/真值 ≈ 2.39 是 2.5D 模型的固有
保守余量，如实登记、不冒充 GPU 精确 frustum 测试。

## 2. 虚拟阴影 atlas page 分配真执行（`src/exec_atlas.rt`）

`PageAtlas` 真跑 heap+cache 语义：used tile 分页、未用 allocated
页降入 cache、cached 页再被用 = hit 免重渲、新 tile 先取 free 页、
耗尽时淘汰最旧 cached 页（FIFO，GPU cache ring 的确定性替身）、
新分配/内容变更 tile 为 dirty 直到 `mark_rendered`；认领顺序为
先 claim hit 再分配新页（新 tile 不得淘汰本帧要用的 cached 页，
此顺序由场景实测抓出并修正）。超订（全页 allocated 仍有请求）
大声计数 `failed`，绝不别名到他人页。

64 页 atlas、5 帧确定性场景（冷填 48 → 滑窗 → 跳变 → 滑回
16 hit 其中 4 变更 → 超订 80>64）实测与手算精确一致：
new=160、hits=16、evictions=96、demoted=112、failed=16，
终局 allocated=64/cached=0/free=0，不变式 `validate()` 通过
（状态划分、owner 唯一、cache 队列与 cached 集一致、dirty 仅
allocated）。`dirty_regions()` 给出脏页 atlas 坐标（x,y,layer）。

## 3. CPU shadow map 光栅小图（`src/exec_shadowmap.rt`）

正交深度图 256×256 真光栅 18 个遮挡三角形（4×5×4 盒 + 底 3×3
高 4.5 金字塔，重心插值、深度 = dot(p, light_dir)），地面接收
面 320×240 俯视图单 tap + bias 0.06 采样着色，输出 P6 PPM 到
`build/eevee_light_shadow.ppm`（230415 字节，生成物不进仓）。

实测像素统计（probe.ml 逐字节复核一致）：lit 66076（86.0%）、
shadow 4324（5.6%）、遮挡足迹 6400（8.3%），深度图填充
4842/65536 texel。阴影质心 (1.62, 1.74) 相对足迹质心沿
−light_xz 方向投影对齐值 0.523 > 0，投影方向正确；目检阴影
为足迹右上方清晰深蓝区，棋盘格在阴影内可辨。

## Blocked（如实登记，不假修）

- GPU compute 四相 dispatch、GPU tile tagging / page 渲染、
  PCF/jitter/ray 采样：无执行器，`gpu_execute_*` 大声 Err。
- tile 测试为保守屏幕圆盘，非上游逐 tile frustum/cone 精确
  测试（候选余量 2.39× 已登记）。
- atlas 淘汰为 FIFO 最旧优先，非 GPU heap/cache ring 精确
  顺序；超订时上游的粗 LOD tile 回退未执行（只大声计数）。
- shadow map 为单页正交 + 单 tap；clipmap/cascade 多级、
  cube face 六面、LOD mip 页采样未执行（语义面已落）。
- DNA/BKE 输入（功率/颜色/可见性）仍为普通参数，未接场景。
