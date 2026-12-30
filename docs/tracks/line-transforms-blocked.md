# 线6 transforms + blocked 接线

日期：2026-12-30。范围：`examples/transforms_*/`、本文档、
接线所需最小共享面 `crates/hb_plugins_bob`（snapshot /
pipe_writer / project_material）。不 commit 不 push（协调者统一）。

## transforms 五例（refs/bevy/examples/transforms/）

每例 gen.ml（GLB，tools/glb.ml）+ .humanoc，bob 真渲染
854×480、150 帧 30fps（5 s）`--fast`，verify ok。
Bevy y-up -> bob z-up `(x,y,z)->(x,-z,y)`；
`background=0.12,0.12,0.14:0.6` 近似 bevy 默认暗清屏色
（bob world() 同时缩放环境光，近似登记）。

| 例 | 工程 | 视频 | verify | 形态 |
|---|---|---|---|---|
| 3d_rotation | examples/transforms_3d_rotation/ | build/examples/transforms_3d_rotation/transforms_3d_rotation.gif（620703 B）| ok（1 parts, 1 lights） | 白立方 rig=custom 竖骨 clippose 0->180° 真转 |
| translation | examples/transforms_translation/ | build/examples/transforms_translation/transforms_translation.gif（619443 B）| ok（1 parts, 1 lights） | 25 m 杠杆骨摆 ±11.54°，立方 x∈[-5,5] 浅弧巡逻 |
| scale | examples/transforms_scale/ | build/examples/transforms_scale/transforms_scale.gif（655551 B）| ok（1 parts, 1 lights） | rig=none，hb_geometry 单位 cube + transform= scale(3,1,1)+rotZ45（per-part transform 线更新，视频同字节数） |
| transform | examples/transforms_transform/ | build/examples/transforms_transform/transforms_transform.gif（1564382 B）| ok（2 parts, 1 lights） | 黄球 r=3 静骨 + 白立方轨道骨 r=10 摆 0->180° |
| align | examples/transforms_align/ | build/examples/transforms_align/transforms_align.gif（4564551 B）| ok（8 parts, 2 lights） | align 数学 gen.ml 真算，程序化飞船替身+四轴箭头+绿平面 |

### blocked / 近似（登记，不假接）

- 3d_rotation：连续 0.3 转/秒无 bob 面；clip swing
  余弦往返 180° 后反向，非 5 s 内 1.5 圈无缝。
- translation：无逐 part 平移面；直线匀速 2 m/s + ±5
  反弹未复现，为浅弧（极端处 0.5 m 弧垂）余弦往返，
  起点 x=-5。
- scale：逐 part scale 面已接通（transform= -> bob
  scale()|rot()|move()，见 transform_spec.rt；
  examples/part_transforms 为同 cube 多 part 验收例）；
  X->Y->Z 循环缩放动画仍不能跑（transform= 为静态 TRS，
  无时间面），(3,1,1) 中间姿态静帧 5 s。
- transform：forward+lerp 转向的连续圆轨道 -> 余弦
  半圆往返；中心球随行程缩小（1->0.1）无 scale 面，
  保持 r=3（t=0）；ico 球 -> UV 球。
- align：craft_speederD.gltf 外部资产 -> 程序化替身；
  ChaCha8 种子 Dir3 目标轴未复现，用确定性代表轴
  first=norm(0.55,0.45,-0.70)、second=norm(-0.75,0.35,-0.20)
  （bevy 帧，align 数学真算）；R/T/H 键、鼠标轨道、
  smooth_nudge 动画交互/静态工程 blocked，烘焙对齐终姿；
  说明 Text UI 排除。
- 通用：DirectionalLight illuminance 无 bob 单位，
  sun power=3（bob 默认）；align 点光功率为 bob 瓦特标定，
  shadow map 为 bob 路径追踪软影。

## blocked 接线：mat aniso / transmission / ior（3 项）

从既有例头注释挑 bob 有面、project 形未接者。任务举例的
spot 锥角 / emissive 数值 / metallic·roughness 数值 /
ambient(background) 查证**已接通且已有例在用**
（light=spot、mat=、background=，见 project.rt /
project_material.rt），故改接仍登记 blocked 的三项：

| 项 | 登记出处 | bob 面 | project 形 |
|---|---|---|---|
| anisotropy_strength | examples/anisotropy 头注释「bob mat aniso= is not reachable」 | mat(aniso=0..1) | `mat=<part>;aniso=0..1` |
| specular_transmission | examples/transmission 头注释「numeric specular/diffuse transmission, thickness, ior, roughness have no project surface」 | mat(transmission=0..1) | `mat=<part>;transmission=0..1` |
| ior | 同上（玻璃球 ior 1.5） | mat(ior=) | `mat=<part>;ior=1..3` |

实现（最小共享面，bloom= 先例同形：解析->snapshot 守卫
->pipe_writer 发射，自测正/负例）：

- `crates/hb_plugins_bob/src/snapshot.rt` +
  `scene_spec.rt`：MaterialSpec 新增
  aniso/transmission/ior（Option，plain() 为 None）；
  validate 守卫 aniso/transmission ∈[0,1]、ior ∈[1,3]
  （bob 静默接受 aniso=2/-1、transmission=2/-1、ior=0.5/3，
  已探针；守卫大声失败，不静默降级）。snapshot.rt 因此
  超 1000 行上限，MaterialSpec 按既有先例语义拆入
  scene_spec.rt 并由 snapshot re-export（公开 API 不变，
  snapshot 943 行 / scene_spec 298 行）。
- `crates/hb_plugins_bob/src/pipe_writer.rt`：
  material_chain opts 6->9 发射 aniso=/transmission=/ior=；
  自测期望串更新（含三项）。
- `crates/hb_plugins_bob/src/project_material.rt`：
  MatLine/parse_mat/apply_mats 新增三键（未知/重复键大声
  失败）；PROJECT_MAT_FORMAT 更新（MCP discovery 同源）；
  自测正例（aniso=1;transmission=0.9;ior=1.5 落 snapshot、
  未声明 part 保持 None）+ 负例（aniso=2/-1、
  transmission=-1/2、ior=0.5/3.5、ior 重复键全拒）。

验证：

- `ocaml tools/build.ml build/hb_cli-line6transforms`
  （Rattle `--unproved`）编译绿；
  `ocaml tools/humanoc.ml selftest --hb-cli
  build/hb_cli-line6transforms` 全绿（hb_plugins_bob ok，
  其余各 crate ok，`selftest: ok`）。
- bob 直探（/tmp 小 pipe，320×180）：transmission=0.9
  ior=1.5 aniso=1 真渲染 ok；越界值 bob 静默接受
  （故守卫在 snapshot）。
- 一例重渲染验证：examples/anisotropy 的 /tmp 副本追加
  `mat=aniso_sphere;aniso=1;roughness=0.1`（上游
  anisotropy_strength=1、r=0.1 球）、
  `mat=lamp_shade;aniso=1`、
  `mat=lamp_bulb;transmission=0.9;ior=1.5;roughness=0.12`
  （玻璃数值取 transmission 例玻璃球），854×480 150 帧
  真渲染 verify ok。仓内 anisotropy 例未改（范围外），
  其头注释 blocked 登记待协调者/后续线按新面更新；
  transmission 例同理可用 mat= 数值化玻璃球。

### 仍 blocked（bob 真无面 / 本轮未接，登记不假接）

- anisotropy_rotation / anisotropy 纹理
  （KHR_materials_anisotropy）：bob aniso= 只有强度标量，
  无旋转/纹理面。
- diffuse_transmission、thickness（bob depth= 是水体
  衰减深度，非 bevy thickness，语义不等，不冒充）；
  transmitted-shadow receiver、ScreenSpaceTransmission。
- sheen（mixed_lighting 登记）：bob mat(sheen=) 有面，
  本轮 3 项已满，未接，下一轮候选。
- subsurface：snapshot/pipe_writer 已有，project mat=
  未暴露，本轮未接，下一轮候选（与 sheen 同为一行键）。
- fog 颜色：world(fog_color=) 有面，但发 world() 会替换
  默认环境光（fog/atmospheric_fog 头注释已登记），
  需与 background= 合并设计，未接。
- spot/emissive/metallic/roughness/ambient：已接通
  （见上），旧例头注释（spotlight/pbr/lighting 等）
  登记已过期，更新属各例线范围，本轮未改。

## 文件

- 新增：examples/transforms_{3d_rotation,translation,
  scale,transform,align}/{gen.ml,<例>.humanoc}（10 文件）、
  docs/tracks/line-transforms-blocked.md（本文）。
- 改共享面：crates/hb_plugins_bob/src/{snapshot,
  scene_spec,pipe_writer,project_material}.rt。
- 生成物不进仓：examples/transforms_*/*.glb 已 gitignore
  形态（驱动每次重跑 gen.ml）；视频在 build/examples/。
