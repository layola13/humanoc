# 线 7 人体域：teeth / brow / lash 台账

阶段：程序化部件落地（examples/face_parts/），A/B 双脸对照，
bob 真渲染验收。未 commit / 未 push（协调者统一核对提交）。
许可：全部程序化自创几何与参数，未用 mpfb2 数据、未拿
humanoit 资产；brow/lash 沿用本仓 hair groom 的
guides→strands 思路（线 7 自有实现），teeth 齿型序列/宽度
为通用牙科常识量级（中切牙 8.0mm 等），非任何资产数据。

## 落地形态

- `examples/face_parts/gen.ml`（OCaml 程序化生成，≤1000 行）：
  参数注册表 24 键（teeth 10 / brow 7 / lash 6 / seed），
  `HUMANOC_FACE_A/B="key=value,..."` 覆盖，未知键/越界/
  teeth_per_arch 奇数一律大声失败（负向探针已验：越界
  arch_depth 直接报错退出）。生成 44 个 GLB 部件
  （每脸 22：face/nose/cavity/lip×2/gum×2/teeth×2/tongue/
  sclera·iris·pupil×2/brow×2/lash 上下×2），生成物
  .gitignore 不进仓。
- `examples/face_parts/face_parts.humanoc`：既有 project
  形态（part= + mat=），rig=custom：root→head_a/b→jaw_a/b，
  下齿/下牙龈/舌/下唇绑 jaw 骨，clip jaw_open 5s 旋转
  13°，其余绑 head 骨。未改共享代码、未给 hb_cli 加新
  求解面（见 blocked 1）。

## 参数面（数量/可调项）

| 组 | 键数 | 键（A 默认 / B 默认） |
|---|---:|---|
| teeth | 10 | teeth_per_arch 16/14（12/14/16，臼齿自后删）、arch_width_mm 54/58、arch_depth_mm 48/50、crown_height_mm 10/11.5、gum_height_mm 5/5、gap_depth_mm 1.6/1.2、canine_point 55/70、cusp_depth 50/65、overbite_mm 2.5/2.0、mouth_open_mm 6/7 |
| brow | 7 | brow_strands 110/150（每侧）、brow_length_mm 9/10.5、brow_span_mm 40/43、brow_arch_mm 4.5/7、brow_angle_deg 4/10、brow_sweep 65/75、brow_thickness 105/150 |
| lash | 6 | lash_strands_upper 70/90、lash_strands_lower 36/48（0=隐藏占位件）、lash_length_mm 9/12.5、lash_curl 45/80、lash_flare 40/65、lash_thickness 95/120 |
| shared | 1 | seed 7101/7202（确定性抖动） |
| 颜色 | — | .humanoc part= 值（齿色 A 微黄/B 近白、眉睫深浅、虹膜棕/绿等），改色改 .humanoc |

## 几何语义（真驱动部分）

- Teeth：每象限齿型序列 central→lateral→canine→
  premolar×2→molar×3，型宽（8.0/6.2/7.2/6.8/6.8/9.6/
  9.2/8.4mm）按弧长拟合到 U 形齿弓曲线（宽/深参数，
  A 上弓弧长 117mm、拟合比 0.94）；每型冠高因子与尖端
  剖面（切牙平、犬牙尖、双尖牙/臼齿双尖）；齿间沟
  （gap_depth，边界列+邻列衰减）；唇面凸起；牙龈独立
  部件+扇贝龈缘；下弓 overbite 后缩、0.94 缩放；
  jaw clip 真开合（下弓+舌+下唇随骨转）。
- Brow：guide 曲线（span/arch/angle）→ strand 带状面，
  每根根植于隐藏 base band 的一段（face glue，与 eye
  veins / hair scalp cap 同法，保证 bob Verify 的
  watertight+单件+volume>0），向尾扫（sweep）、长度
  剖面+确定性抖动、梢部收窄下垂。
- Lash：眼睑弧 guide→strand，上下两排独立部件，长度
  剖面（中段最长）、curl 沿长旋转方向、flare 向外眼角
  扇开。复用 hair groom 的 guide→strand 组织，非圆管。
- 上下文件（非主体）：椭球脸面板（带口洞）、鼻、唇管、
  口腔暗壁、舌、简易 sclera/iris/pupil（完整眼见
  examples/eye）。

## 验证

- `ocaml tools/humanoc.ml build --project
  examples/face_parts/face_parts.humanoc`：verify ok
  （44 parts, 3 lights），全部部件 watertight=true。
  途中真失败两例已修：唇管两端开口 not watertight
  （taper 到点封口）、lip_lower volume≤0（orient 参考
  方向改径向）。
- 静帧 854×480 --fast：verify ok，目视 A/B 对照成立
  （B 眉更浓、睫更长卷、齿更大更白、14 齿）。
- 5s 视频：`render --fast --size 854x480 --frames 150
  --fps 30 --render face_parts.gif` 真跑 bob，
  verify ok（44 parts, 3 lights），gif 8.58MB，
  ffprobe 实测 854×480 / 30fps / 150 帧；抽第 59、149
  帧目视 jaw 向下开合、下齿/舌/下唇随骨、A/B 对照
  成立（多线并发渲染墙钟 93min，CPU 5m23s；首跑因
  VM 重启中断于约 63 帧后重跑完成）。

## 近似 / blocked（明示，不冒充）

1. **blocked（求解面）**：无 hb_plugins_face Rattle crate、
   hb_cli 无 teeth/brow/lash bake 命令，参数注册表只在
   gen.ml（OCaml 程序化生成，任务允许路径）；Extract
   不消费这些参数，human_full 不能按参数组装本部件。
   晋升路径：注册表进 Rattle crate + hb_cli bake
   （仿 groom-bake），gen.ml 退化为薄胶水。
2. **blocked（bob fur）**：project/pipe 形态不能发
   bob fur()（pipe_writer 只发 load|bind|mat，无 fur
   键，与 hair 同登记），brow/lash 只能 strand 带状面
   烘焙，不能用 bob 自带 fur 表面。
3. **blocked（纹理）**：mat= 无 texture= 键，釉质/虹膜
   纹理烘焙到不了 bob mat()；齿面只有 clearcoat+
   roughness。
4. **近似（齿冠）**：前表面壳向内增厚 7mm 均匀板，
   无牙根、无舌侧尖窝解剖、无釉质半透；齿间是沟不是
   真间隙（单件水密要求）。
5. **近似（strand）**：brow/lash 是收窄带状面非圆管，
   单色单 roughness，无根梢色差/动态。
6. **近似（下颌/脸）**：jaw 单骨刚性旋转+bob 自动
   权重（无 TMJ 平移、唇颊不变形）；脸是人台面板，
   眼窝/口部地标为手写常数，未拟合 mpfb2 头模。
7. **未做**：beard/moustache 本轮未生成（human_full
   仍缺 beard）；本 strand 机器为其预定基础。tongue
   已做（上下文件）。lash_strands_lower=0 发隐藏占位
   件保 part= 可加载（eye veins=0 同例，登记于
   .humanoc）。
