# 线 8 人体域：teeth / brow / lash / tongue / beard 台账

> **口径变更（2026-12-30，用户确认，见 AGENTS.md「人模
> 口径」）**：人模禁止切、禁止 CSG，整身一张皮 MPFB2 白模
> + morph 位移 + 纹理，五官在皮上，仅眼球 / 牙 / 头发独立。
> 本台账的 `face_parts` 独立拼装路线（独立 tongue / brow /
> lash 等部件贴到人台 / human_full）作为人头方案**已废弃、
> 仅历史实验**，代码与记录保留不删、不再沿此推进；新方法
> = 皮上 morph + 纹理塑五官 + 眼球 / 牙 / 头发三槽位。
> 本线资产按新口径归类：teeth → 牙槽位，beard / moustache
> → 头发类，brow / lash / tongue 独立几何不再沿用（改皮面
> 纹理 / morph）。`human_full` 中已并入的 face_parts 部件
> 是待重组残余，未重组前不算按新口径完成。

阶段：晋升 `hb_plugins_face` Rattle crate + beard/moustache
落地 + face_parts 并入 human_full，bob 真渲染验收。
未 commit / 未 push（协调者统一核对提交）。
许可：全部程序化自创几何与参数，未用 mpfb2 数据（human_full
身体/rig 沿用其 CC0 数据路径）、未拿 humanoit 资产；
brow/lash/beard 沿用本仓 hair groom 的 guides→strands 思路，
teeth 齿型序列/宽度为通用牙科常识量级（中切牙 8.0mm 等）。

## 落地形态

- `crates/hb_plugins_face/`（新 Rattle crate，仿
  hb_plugins_eye/hair）：`face_params.rt` 参数清单宏
  `params!` 单一数据源（37 键，见下表，展开参数 struct /
  描述表 / key 查找 / 大声校验 / get/set，无反射）；
  `solve.rt` 求解/bake 语义（齿型序/弧长拟合比/尖端剖面、
  brow/lash 长度剖面、舌椭球半径、beard 区域半角
  25–90°/strand 布局/灰白分流计数、moustache 布局、
  15 部件清单+head/jaw 绑定、跨字段校验：齿数 12/14/16、
  舌宽≤弓宽−4、strand 总预算 4200）；`lib.rt` selftest
  16 项（含负向探针：未知键/NaN/分数整数/拒绝 set 不改
  值/奇数齿/舌过宽/预算与索引越界）。`tools/build.ml`
  注册 crate 并入 hb_cli deps，`crates/hb_cli/src/main.rt`
  selftest 接线（`selftest hb_plugins_face: 16`，全量
  selftest ok，编译输出 `build/hb_cli_face`，--unproved）。
- `examples/face_parts/gen.ml`（979 行）：镜像 crate 注册表
  烘焙几何（eye/hb_plugins_eye 同型），新增 tongue 参数
  消费与 beard/moustache。52 个 GLB 部件（每脸 26，新增
  beard/beard_grey/moustache/moustache_grey），生成物
  .gitignore 不进仓。A/B 对照：A beard 900 根长 18mm
  coverage 70 grey 10%（实烘 90 根灰）、moustache 180；
  B beard 1400 根长 32mm coverage 90 grey 35%（484 灰）、
  moustache 260。beard 绑 jaw 骨随 jaw_open 开合，
  moustache 绑 head。
- `examples/human_full/` 并入 face_parts A 的 15 部件
  （teeth/gum×2、tongue、brow×2、lash 上下×2、beard、
  beard_grey、moustache、moustache_grey，kind 用既有
  teeth/tongue/brow/lash/beard，绑 head 骨）：gen.ml 跑
  face_parts sibling 后按拟合 IPD 缩放（x/z 绕拟合眼心），
  y 用实测 body 正面深度网格（8mm raycast）+ 顶点相对
  人台面板的深度偏移 skin-projection，strand 根贴实测
  皮肤；teeth/gum/tongue 内收 14mm 在闭合口内。
  `HUMANOC_FACE_A` 覆盖透传。人台 face/nose/lips/eyes/
  cavity 不取（body+eye 已有），B 变体删除。

## 参数面（37 键，A 默认 / B 默认）

| 组 | 键数 | 键 |
|---|---:|---|
| teeth | 10 | teeth_per_arch 16/14（12/14/16）、arch_width_mm 54/58、arch_depth_mm 48/50、crown_height_mm 10/11.5、gum_height_mm 5/5、gap_depth_mm 1.6/1.2、canine_point 55/70、cusp_depth 50/65、overbite_mm 2.5/2.0、mouth_open_mm 6/7 |
| brow | 7 | brow_strands 110/150（每侧）、brow_length_mm 9/10.5、brow_span_mm 40/43、brow_arch_mm 4.5/7、brow_angle_deg 4/10、brow_sweep 65/75、brow_thickness 105/150 |
| lash | 6 | lash_strands_upper 70/90、lash_strands_lower 36/48（0=隐藏占位）、lash_length_mm 9/12.5、lash_curl 45/80、lash_flare 40/65、lash_thickness 95/120 |
| tongue | 4 | tongue_length_mm 52/54、tongue_width_mm 38/40、tongue_thickness_mm 17/18、tongue_protrusion_mm 0/2 |
| beard | 9 | beard_strands 900/1400（0=占位）、beard_length_mm 18/32、beard_density 65/85（带宽填充）、beard_coverage 70/90（区域半角 70°/84°）、beard_thickness 110/140、beard_curl 30/55、beard_grey 10/35（灰根比例，独立部件+颜色）、moustache_strands 180/260、moustache_length_mm 9/13 |
| shared | 1 | seed 7101/7202 |
| 颜色 | — | .humanoc part= 值（beard A 深棕/grey 灰，B 近黑/grey 浅灰等），改色改 .humanoc；grey 比例是参数 |

## 几何语义（真驱动部分）

- Teeth/Brow/Lash：同前轮（齿型弧长拟合 A 0.94/B 1.14、
  尖端剖面、齿间沟、龈缘扇贝、overbite；brow guide→
  strand 带；lash 眼睑弧 strand 上下排 curl/flare）。
- Tongue：参数化椭球（长/宽/厚半径=参数/2，protrusion
  前移），绑 jaw。
- Beard/Moustache：jaw 线 guide（coverage 半角定区域，
  中心在下唇下、两侧升至脸颊）→ strand 带状面，每根
  独占 guide band 一段（brow/lash 机器；2D 根网格会
  共段/三面共享边破水密，实测失败后改此形），长度
  剖面（下巴最长、两侧短）+确定性抖动，density/
  thickness 定带宽，curl 梢部前弯外张，grey 根分流到
  beard_grey/moustache_grey 独立部件（颜色独立）。
  moustache 沿上唇 guide 向嘴角扫、越外越长。

## 验证

- hb_cli selftest：`hb_plugins_face: 16`，全量 ok。
- face_parts build：verify ok（52 parts, 3 lights），
  全部 watertight=true（含 beard A 32404 面、B 36644 面）。
  途中真失败：2D base grid 版 beard 非水密
  （non_manifold_edges 1408）→ 改 guide-band 版修复。
- 负向探针：gen.ml 越界 beard_length_mm、未知键、
  tongue 过宽均大声失败；beard_strands=0/grey=0/
  moustache=0 占位件正常生成。
- human_full 5s 视频：真跑 bob 854×480 150 帧 30fps
  （`render --fast --size 854x480 --frames 150 --fps 30
  --render human_full.gif`，HB_CLI=build/hb_cli_face），
  verify ok（35 parts, 2 lights，全部 watertight=true），
  gif 3.19MB，ffprobe 实测 854×480/150 帧/30fps；
  抽第 75 帧目视 brow/moustache/beard（下巴带状）贴合
  头部、无明显漂浮，wave clip 摆臂正常。多线并发
  墙钟约 70min（gen+渲染）。

## 近似 / blocked（明示，不冒充）

1. **blocked（bake 命令）**：注册表+求解已进 Rattle
   crate，但 hb_cli 尚无 face-bake 命令，Extract 不消费
   face 参数烘焙；几何 bake 仍在 gen.ml OCaml 胶水镜像
   注册表（与 eye 同型）。晋升路径：hb_cli face-bake
   （仿 groom-bake），gen.ml 退化薄胶水。
2. **blocked（bob fur）**：project/pipe 不能发 fur()
   （load|bind|mat only），brow/lash/beard 只能 strand
   带状面烘焙。
3. **blocked（纹理）**：mat= 无 texture= 键，釉质/虹膜
   纹理到不了 bob；齿面 clearcoat+roughness。
4. **blocked（human_full jaw）**：human_full rig 无 jaw/
   face 骨，face 部件绑 head，jaw_open 不能在 human_full
   播放；teeth/tongue 已组装但被闭合口遮挡（无张口
   morph 面），可见性靠 face_parts A/B 对照验。
5. **近似（齿冠/strand）**：齿冠前壳增厚均匀板（无牙根/
   舌侧解剖/半透，齿间是沟）；strand 收窄带非圆管，
   单色无根梢色差/动态；beard 根在 jaw guide 线上、
   靠 strand 体覆盖下颌（非满布根植面）。
6. **近似（贴合）**：face_parts 人台地标手写常数；
   human_full skin-projection 8mm 网格+面板深度偏移，
   法线未重算，strand 根贴合精度约数 mm；jaw 单骨
   刚性旋转，唇颊不变形。
