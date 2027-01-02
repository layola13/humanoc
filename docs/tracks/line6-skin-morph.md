# 线 6：整身白模深化（单皮 morph + 皮肤纹理）台账

> 口径（AGENTS.md 人模永久规则）：禁止切、禁止 CSG，整身一张皮
> MPFB2 白模 `mpfb-base/1` 19,158 顶点 + morph 位移 + 纹理，
> 五官在皮上，仅眼球/牙/头发独立（本节三槽位均未开）。

## morph 覆盖核查（2026-12-30 实测）

`hb_cli morph-audit --data $MPFB_DATA` 逐文件 inflate+解析校验
（顶点索引 ∈ mpfb-base/1、严格递增、delta 有限）：

- **total=1258 usable=1258（100%）**，entries=6,079,585，
  nonzero=6,044,259，max_abs_delta=10.670 dm（height 角点）。
- macro 五族+breast=576（macrodetails 96 + height 144 +
  proportions 108 + breast 228；race/universal 角点在
  macrodetails 96 内），detail=580，expression=102（34×3 族）。
- 面部皮上类别 facial_skin=290：cheek16 chin15 ears44
  eyebrows6 eyes68 forehead8 head27 mouth44 neck20 nose42。
- macro 五族由 `--params` 驱动（既有）；detail/expression
  本节起由 `--morph category/stem=weight` 驱动，同一稀疏
  delta 通道落皮面顶点。breast detail 与 cup/firmness 角点
  同目录，选角点 stem 会与 macro 叠加（调用方责任，登记）。

## 五官在皮上成形（实测 A/B）

`examples/human_skin`：A/B 各 7 个面部 morph 真驱动皮面：

- A（gender=0 muscle=0.15 weight=0.1 height=0.42）：
  nose-scale-vert-incr .8 / mouth-lowerlip-volume-incr .7 /
  chin-jaw-drop-incr .4 / l+r eye-eyefold-up .6 /
  l+r ear-scale-incr .5，morph_max_disp=5.42 mm。
- B（gender=1 muscle=0.9 weight=0.9 height=0.62）：
  nose-width1-incr .9 / mouth-upperlip-volume-incr .6 /
  chin-prominent-incr .8 / l+r eye-bag-incr .5 /
  l+r ear-flap-incr .7，morph_max_disp=11.62 mm。
- 鼻/唇/颌/眼睑（eyefold/eye-bag）/耳全部皮面位移，
  无独立网格、无槽位；targets=67（60 macro 角点+7 morph）。

## 皮肤纹理 / UV 通道

- `solve-human --uv`：base.obj vt（21,334 pin）+ body 面角
  vt 索引（缺 vt 大声失败）→ GLB TEXCOORD_0，UV 接缝按
  (vertex,vt) 分缝：焊接 13,380 → UV 14,517 顶点，
  tris 26,756 不变，拓扑/顶点序不变。V 按 glTF 翻转。
- `--skin-out skin.png [--skin-tone r,g,b]`：hb_cli 确定性
  烘焙 512×512 程序皮肤纹理（多尺度 value-noise 斑驳 +
  毛孔噪点，PNG stored-deflate 自写）；`--skin-out` 无
  `--uv` 大声失败。示例经 project `texture=part;file=
  skin.png;uv=true` 进 bob `mat(texture=, uv=true)`。
- 残余：纹理是肤色图，未画唇/眉/睫细节（五官细节纹理
  绘画未做）；CC0 detail 贴图（face/lips/ears/eyelids jpg）
  未接（uv_layers 覆盖层解码未做），登记不冒充。

## 负向探针

- 越界大声报不 clamp：`--morph ...=1.5/-0.1/nan`、
  `--params gender=2`、`--skin-tone 1.2,..` 均 exit 1 具名。
- 切分/CSG 无入口且具名拒绝：`nose/nose-csg-union`、
  `head/head-cut`、`nose/nose-part` → AGENTS 拒绝文案；
  路径穿越 `../`、macro 角点走 --morph、重复 morph、
  未知 morph 文件（具名路径）均大声失败。
- selftest：skin_morph 探针（解析/拒绝表/PNG 校验和/
  audit 解析）+ glb_bake UV 探针入 hb_cli selftest。

## 预览与残余

- 预览 `preview/human_skin.png`（854×480 bob 真渲染静帧，
  本地；Action 无 MPFB 数据，verify 待数据供给，画廊登记）。
- 残余：human_full 仍含 face_parts 待重组（AGENTS 登记，
  本节未动）；表情滑杆对偶解析（target.json 正/负槽）未接
  CLI，现为 stem 直选；皮肤细节纹理绘画/uv_layers 未接；
  眼球/牙/头发三槽位不在本节。

## 表情 morph 联动深化 A（2026-12-30）

- 预设展开（`skin_morph.rt`，提交 aab228f）：`--morph
  expression/<preset>=w` 展开眉+眼睑+唇联动组合（CC0
  expression units caucasian 集 + race-neutral detail morph，
  全稀疏 delta 落单皮，无切/CSG/五官部件）：smile 8 行、
  anger 8、surprise 6、sad 6、blink 3。实测 w=0.9
  morph_max_disp：smile 11.54mm / anger 6.68 / surprise
  31.66 / sad 6.09 / blink 14.32；未知预设、越界、预设分量
  重复命名均大声失败（selftest 探针）。残余：african/asian
  units 未按 race 参数选集，现固定 caucasian。
- A/B 例 `examples/human_expression`（character_id 804，
  27 parts）：同中性 macro，A smile=0.9 / B anger=0.9，
  眉/睑/唇差异同帧可读。眼球/牙/发三槽位按变形后皮面
  地标逐变体贴合（gen.ml FIT 打印、越界大声失败）：
  rim_l/r=-0.1409（A/B 同，眼睑 morph 不移 rim 窗前缘）、
  lip A=-0.1493 B=-0.1449（唇 morph 真移地标 4.4mm）、
  cornea_proud=0.0mm、teeth_gap=18.0mm（闭唇后，量测贴合
  非可见）、cranium 172x213mm、hair_shift=(0,-0.061,0.111)
  （groom 刚性移位+发帽 dome 遮冠，strand roots 未重解）。
- 本地等价已验：Extract 等价 diff 零、bob 真渲染
  854x480 静帧 verify ok（27 parts 全 watertight、2 lights、
  tris=289732），`preview/human_expression.png` 为本地帧；
  Action 150 帧 verify 待 push 后 run（MPFB 数据已由 CI
  供给，见 RENDER_CI），不冒充 Action 已过。
- 残余登记：眼球为地标球+虹膜/瞳孔透镜（非 human_full
  socket raycast 精度）、牙为连续弓带藏闭唇后（mouth-open
  可见性未验）、眉/睫纹理绘画未做、表情滑杆对偶
  （target.json 正/负槽）仍未接 CLI。
