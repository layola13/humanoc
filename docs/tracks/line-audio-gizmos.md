# 线4 audio + gizmos examples 台账

范围：Bevy `examples/audio/` 8 例 + `examples/gizmos/` 9 例
（MIT/Apache 上游）。仓内无 `refs/bevy/`（盘点文档提及但本机
未落盘），例清单按上游 examples README 核对：audio =
audio / audio_control / decodable / pitch / play_sound_effect /
soundtrack / spatial_audio_2d / spatial_audio_3d；gizmos =
2d_gizmos / 3d_gizmos / anchored_text_gizmos / axes /
light_gizmos / text_gizmos_2d / text_gizmos_3d /
text_gizmos_font / transform_gizmo。

形态：每例 `examples/<类>_<例>/gen.ml` + `<类>_<例>.humanoc`
（rig=none，GLB 部件经 `tools/glb.ml`，生成 .glb gitignore
不进仓），线框/条形几何部件真经 pipe_writer 进 bob
`eval --fast --render`，854×480、150 帧、30fps gif，
verify ok 才登记完成。命令形态见各 .humanoc 头注释：
`ocaml tools/humanoc.ml render --project examples/<例>/<例>.humanoc
--out build/examples/<例> --fast --size 854x480 --frames 150
--fps 30 --render <例>.gif`。

## 诚实边界（全线）

- **audio：bob / project 形无任何音频面**——无
  AudioPlayer/AudioSink/SpatialAudioSink、无 ogg 解码、无
  Pitch 合成、无 Decodable、无播放/暂停/音量/声像/衰减。
  8 例全部是**无声画面可视化**（声源、波形、空间几何、
  音高/控制语义），**绝不冒充出声**；上游音频资产不抄，
  键盘/UI 交互面不抄，发射体运动以静态轨道/包络表示
  （project 形无动画面，不假造运动）。
- **gizmos：bob / project 形无 Gizmos immediate-mode 面**、
  无 1px 线宽、无 gizmo 深度偏置/置顶通道；线框以
  0.03–0.05 世界单位 neon 条形几何部件真驱动 bob
  （480p 可读），近似已在各例头注释登记。
- **文字 gizmo：无字体面**——anchored_text_gizmos /
  text_gizmos_3d / text_gizmos_font 的文字是笔画字体条形
  几何近似（gen.ml 内 stroke-font），不是上游字体字形，
  不冒充真文字渲染；锚点布局在 gen.ml 计算。
- 场景为 unlit neon 几何（gizmo 上游本就是 unlit overlay；
  audio 为示意图），无真光，唯 `gizmos_light_gizmos` 带
  point/area/sun 真光进 bob。部件一原语一 part（相交
  组件同 part 会被 bob verify 以负 genus 拒），.humanoc
  部件清单由 gen.ml 确定性写出。
- **2D 排除**：`gizmos/2d_gizmos`、`gizmos/text_gizmos_2d`
  按 UI/2D 排除表登记不抄（见下）。`audio/spatial_audio_2d`
  是音频例，上游 2D 场景以俯视地面平面可视化，2D
  sprite/UI 不抄。

## audio（8 例，全部无声可视化 + blocked 登记）

| 上游例 | 工程 | 视频 | verify | blocked / 近似 |
|---|---|---|---|---|
| audio/audio | examples/audio_audio/ | build/examples/audio_audio/audio_audio.gif，5319351 B | ✅ verify ok（39 parts, 0 lights） | 无 AudioPlayer/解码/播放；扬声器+声弧+均衡条+循环环可视化 LOOP 语义 |
| audio/audio_control | examples/audio_audio_control/ | build/examples/audio_audio_control/audio_audio_control.gif，5113251 B | ✅ verify ok（56 parts, 0 lights） | 无 AudioSink 暂停/静音/音量/速度/位置；波形+播放头+滑杆+速度表+静音叉可视化 |
| audio/decodable | examples/audio_decodable/ | build/examples/audio_decodable/audio_decodable.gif，4231101 B | ✅ verify ok（101 parts, 0 lights） | 无 Decodable trait/采样生成；采样点→解码盒→扬声器管线可视化 |
| audio/pitch | examples/audio_pitch/ | build/examples/audio_pitch/audio_pitch.gif，5061801 B | ✅ verify ok（74 parts, 0 lights） | 无 Pitch 合成；220/440/880/1760Hz 四行倍频正弦可视化 |
| audio/play_sound_effect | examples/audio_play_sound_effect/ | build/examples/audio_play_sound_effect/audio_play_sound_effect.gif，4768551 B | ✅ verify ok（46 parts, 0 lights） | 无事件触发 one-shot 播放；事件按钮+冲击星芒+扩散环可视化 |
| audio/soundtrack | examples/audio_soundtrack/ | build/examples/audio_soundtrack/audio_soundtrack.gif，5096901 B | ✅ verify ok（75 parts, 0 lights） | 无状态驱动播放/淡入淡出；双轨波形+交叉淡化包络可视化 |
| audio/spatial_audio_2d | examples/audio_spatial_audio_2d/ | build/examples/audio_spatial_audio_2d/audio_spatial_audio_2d.gif，5874351 B | ✅ verify ok（66 parts, 0 lights） | 无 SpatialListener/声像/衰减；俯视平面+双耳标记+轨道+距离环可视化 |
| audio/spatial_audio_3d | examples/audio_spatial_audio_3d/ | build/examples/audio_spatial_audio_3d/audio_spatial_audio_3d.gif，4029651 B | ✅ verify ok（47 parts, 0 lights） | 无空间音频；gap=4 双耳方块+倾斜轨道环+发射球可视化 |

## gizmos（9 例：7 例落地 + 2 例 2D 排除）

| 上游例 | 工程 | 视频 | verify | blocked / 近似 |
|---|---|---|---|---|
| gizmos/2d_gizmos | — | — | — | **排除**：2D 类，按排除表登记不抄 |
| gizmos/3d_gizmos | examples/gizmos_3d_gizmos/ | build/examples/gizmos_3d_gizmos/gizmos_3d_gizmos.gif，5459001 B | ✅ verify ok（81 parts, 0 lights） | 无 Gizmos 面/1px 线；立方体/球三圆/圆/弧/箭头/轴/矩形/叉/网格线框几何 |
| gizmos/anchored_text_gizmos | examples/gizmos_anchored_text_gizmos/ | build/examples/gizmos_anchored_text_gizmos/gizmos_anchored_text_gizmos.gif，4536351 B | ✅ verify ok（146 parts, 0 lights） | 无字体/锚点布局面；笔画字几何近似+锚点十字+包围框 |
| gizmos/axes | examples/gizmos_axes/ | build/examples/gizmos_axes/gizmos_axes.gif，4456251 B | ✅ verify ok（78 parts, 0 lights） | 无 Gizmos 面；多位置/长度/旋转的 XYZ 轴三元组条+锥几何 |
| gizmos/light_gizmos | examples/gizmos_light_gizmos/ | build/examples/gizmos_light_gizmos/gizmos_light_gizmos.gif，4835151 B | ✅ verify ok（123 parts, 3 lights） | spot 锥仅线框、照明以 area 近似不冒充 spot；point/area/sun 真光进 bob |
| gizmos/text_gizmos_2d | — | — | — | **排除**：2D 类，按排除表登记不抄 |
| gizmos/text_gizmos_3d | examples/gizmos_text_gizmos_3d/ | build/examples/gizmos_text_gizmos_3d/gizmos_text_gizmos_3d.gif，4347801 B | ✅ verify ok（108 parts, 0 lights） | 无字体面；三平面（墙/地/侧）笔画字几何近似 |
| gizmos/text_gizmos_font | examples/gizmos_text_gizmos_font/ | build/examples/gizmos_text_gizmos_font/gizmos_text_gizmos_font.gif，4496451 B | ✅ verify ok（175 parts, 0 lights） | 上游 gizmo 字体本身无面可示；A–Z/0–9 笔画字样本格近似，非上游字形 |
| gizmos/transform_gizmo | examples/gizmos_transform_gizmo/ | build/examples/gizmos_transform_gizmo/gizmos_transform_gizmo.gif，5400501 B | ✅ verify ok（102 parts, 0 lights） | 无 picking/拖拽交互；平移箭头+旋转三环+缩放手柄静态几何，不冒充可拖 |

## 验证记录

- gen.ml：15 例逐例 `ocaml gen.ml` 全过（一原语一 part，
  39–175 parts/例），GLB 部件生成物 gitignore、不进仓；
  gen.ml 同时确定性写出 .humanoc 部件清单。
- render：15 例逐例真跑 854×480 / 150 帧 / 30fps /
  `--fast`，全部 verify ok，gif 落
  `build/examples/<例>/<例>.gif`（大小见上表，4.0–5.9 MB）。
  首版按颜色合并部件被 bob verify 以负 genus 拒
  （相交组件同 part），改一原语一 part + tube 化折线后
  全过——此为真失败记录，不算完成数。
