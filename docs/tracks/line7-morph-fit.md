# 线7 眼球/牙/头发 morph 联动贴合（单皮三槽位）

口径（AGENTS.md 人模）：整身一张皮，禁止切/CSG，五官在皮上；
独立元件仅眼球/牙/头发（胡须归头发）。`face_parts` 独立五官
路线已废弃，本轮 `human_full` 已按新口径重组：移除
lid/tongue/brow/lash 独立部件（眼睑/眉/睫/舌归皮 morph+纹理），
只保留眼球层（sclera/veins/iris/iris_inner/limbal/pupil/cornea
×2）、牙（上下牙列+牙龈）、头发+胡须/髭。部件 26 part
（ground/body/garment/hair 4 + 眼 14 + 牙 4 + 须 4，verify ok）。

## 联动数学（Rattle，selftest 内含负向探针）

- `crates/hb_plugins_eye/src/morph_fit.rt`：眼窝 landmark
  （开口质心/rim 深度/眉深，gen.ml 在 morph 后皮上射线实测）
  派生眼球中心、IPD、双眼汇聚 yaw（atan(半 IPD/注视距)）、
  cornea 凸出/眉后凹陷量；与 rig landmark 独立来源的拟合
  误差 mm。眼睑 = `lid_skin_weights` 皮 morph 权重，无 lid 网格。
- `crates/hb_plugins_face/src/morph_fit.rt`：颌 morph
  （jaw_width/dental_width/maxilla/mandible/bite，-100..100）
  派生牙弓 x 缩放/前后偏移；jaw_open 0..1 使下牙弓绕 TMJ
  pitch（满开 28°），incisor gap = 杠杆·sin(pitch)。
- `crates/hb_plugins_hair/src/morph_fit.rt`：scalp 椭球
  （实测颅骨半径+中心+clearance）根点放置、根距误差 mm
  （scaled-norm 距离，轴上精确）、guide 从 authored scalp
  重贴到 morph scalp（根全贴、尖部 falloff 保形）。

## human_full A/B 实测（gen.ml 每跑打印 FIT 行）

参数：A muscle=0.15 weight=0.1，B muscle=0.9 weight=0.9
（gender/age/height 同）；`HUMANOC_HUMAN_FULL_VARIANT=a|b`
切换 body/garment/hair/牙须源并全槽重贴；B 头发统一 A 预设
（length=55 density=3800），A/B 差异只来自 morph 与牙须参数。
`HUMANOC_JAW_OPEN=0..1` 下牙 TMJ pitch。

| 量测 | A | B |
|---|---|---|
| 眼中心 vs rig landmark 误差 | 2.08 mm | 1.86 mm |
| IPD / 汇聚 yaw @3.1m | 57.8 mm / 0.534° | 57.8 mm / 0.534° |
| cornea 凸出 rim / 凹于眉 | 2.0 / 5.8 mm | 2.0 / 5.6 mm |
| 眼中心 y,z | -112.8, 1450.7 mm | -112.4, 1449.5 mm |
| scalp 根距 median（目标 6.0） | 6.26 mm | 6.26 mm |
| scalp 根距 p10 / p90 | -6.49 / 12.66 mm | -6.47 / 12.64 mm |
| 上/下牙弓宽 | 50.9 / 48.0 mm | 54.2 / 51.1 mm |
| 下牙前点距唇后 | 8.2 mm | 9.0 mm |
| jaw_open=0.5 pitch/incisor drop | — | 14.0° / 19.9 mm |

scalp 根距带 = 上半球内距椭球 <25mm 的发丝顶点（n≈2 万）；
p10 为负 = 前额/鬓角发丝进入椭球内（椭球近似颅骨、前额
坡面内收），如实登记，不冒充全贴合。median 贴近 6mm
clearance 说明冠部根距基本达标。

预览：`preview/human_full_a.png` / `preview/human_full_b.png`
（bob 真渲染 854×480 静帧，wave clip 首帧）。

## 残余 / blocked（如实）

- gaze/blink：眼动通道与 lid 皮权重已有数学，无 project
  表面驱动（眼骨未声明、注视 fixation-aimed 非 rig 轴）。
- 显式蒙皮权重：bob 无导入表面，自动权重；槽位刚性绑 head。
- 张口：下牙 TMJ pitch 已通，但皮无嘴部张开 morph，
  张口时牙穿闭唇；舌归皮未做口内 morph/纹理。
- scalp 根未在皮面逐根重解（椭球拟合），p10 负根距残余。
- 眉/睫/唇纹理未贴（皮纹理通道未通），移除独立部件后
  面部五官细节靠皮 morph 本身，预览可见素面。
- hb_cli 整体 selftest 当前 exit=1 为线6 solve-human
  morph 在途自测（bad --morph accepted），非本线；
  本线三 crate：eye 0 failures、hair 30、face 17 全过。
