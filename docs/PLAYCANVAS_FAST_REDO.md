# PlayCanvas welcome / car fast 重做台账（线8，2026-12-31）

对象：`examples/playcanvas_welcome/`（上游
playcanvas/engine `demos/welcome`）与
`examples/playcanvas_car/`（上游 `demos/car-showcase`，
任务口径 "car"）。底层能力评估见
[PLAYCANVAS_EVAL.md](PLAYCANVAS_EVAL.md)，fast 管线
清单见 [FAST_PIPELINE.md](FAST_PIPELINE.md)，相似度
台账见 [SIMILARITY.md](SIMILARITY.md) 非 bevy 节。
本文只登记 **fast 重做口径、残余、与 PlayCanvas
差异**，不改分数、不冒充已重做。

## 1. 现行口径（重做前，HEAD 7d1c88b；fast 进度见 §3/§6 更新）

- 两例均为 main.rt ECS + Extract 等价 ok，注册
  **bob traced spp4**（`tools/preview/
  traced_examples.txt` 单一登记）：`--fast` 探针实测
  **无地面反射**（welcome 方块/软盒、car 车体/面板
  均不反射），上游靠 planar reflection，traced
  金属地面/展台真反射代偿。preview 静帧为 traced
  spp4 入仓，150 帧交 GitHub Action。
- 相似度（目检 ±5，非 bevy 不入 275 分母）：
  welcome **90 恰线**（36/27/27）、car **91**
  （38/27/26，89→91 攻坚后）。这是 traced 帧的
  分数，不是 fast 帧分数。
- 2D UI 排除只做 3D（用户 2026-12-31）：HUD/按钮/
  配置器界面不做、不扣分、不做 stand-in。

## 2. fast 重做口径（目标与验收门）

目标（AGENTS.md「fast 尽量不要光追，画质接近
PlayCanvas」）：两例在 GPU/fast 面以 PlayCanvas
形态确定性重做——planar 反射相机、shadow atlas、
env 图集/探针、屏幕空间步进、TAA/FXAA——速度与
画面干净优先，不用 Monte Carlo 光追换画质。

验收门（逐项满足才登记「fast 重做完成」，缺一
只登记进度）：

1. **反射真出现**：fast 帧（854×480）中 welcome
   地面反射方块+双软盒、car 地面/展台反射车体+
   面板可读——正是现行 `--fast` 探针缺失项；
   机制须为 planar 反射相机（半分辨率，FAST_
   PIPELINE §2 pass 3）或登记在案的等价确定性
   机制，不许镜像几何冒充、不许 traced 帧冒充。
2. **确定性干净帧**：无 MC 噪点、无 denoise 糊；
   同输入双跑逐字节一致（SSR/SSAO/fog 探针先例
   口径）；步进定步长+确定性 jitter，无 RNG。
3. **对照登记**：fast 帧与上游 thumbnail、bob
   traced 帧并排对照，差异逐项写入 §4 表；
   fast 帧**不打相似度分**、不进 preview/画廊/
   台账/verify（`tools/gpu_truth_guard.ml` 守卫）。
4. **双真相不变**：bob traced 仍是唯一验收真相。
   fast 重做完成**不自动摘除** traced 登记、**不
   换 preview 来源**；摘登记/换口径须用户另定。
   调参终值只认 bob 帧，fast 侧校准值单独登记、
   不回写 traced 工程参数冒充等价。
5. **帧时如实**：真 GPU fps 未验前登记 blocked，
   SwiftShader CPU 证据不报 fps、不宣称实时收益。

## 3. 残余清单（按 pass，未落不冒充）

共通（FAST_PIPELINE §2 状态，HEAD 时点）：

| pass | 状态 | 与两例关系 |
|---|---|---|
| planar 反射相机 | **welcome+car 均已落进 fast 主帧**：welcome 线4 b269491（[FAST_PLANAR_MAIN.md](FAST_PLANAR_MAIN.md)：镜像相机渲 World 层地板排除、HDR 9 级 mip map + planarReflectionMatrix 每帧赋 floor 材质 gloss0.93 lod0.560、specular Fresnel composite 并入默认主帧，橙色倒影像素 528 vs 主帧 0 @env0.25、212761 像素 delta>=2、非地板 moved 0）；car 线5 652b81c `--planar-main`（镜像相机渲 World 116 draws、oblique 近平面 y=0.12、共享 RGBA16F 线性 HDR planar map 427×240+9 级 mip、主帧 fragment 运行时 SPIR-V patch 按 slab 材质 metalness/roughness 加权 Floor 0.7/0.16 PlatformTop 0.85/0.12、roughness mip lod、线性 HDR 混合后单次 ACES，changed 37.0%、红倒影 45217px、mean luma 31.21→40.87） | 两例地面/展台反射已真出现；welcome cube 本体仍暗红（「welcome 黑」残余，env/area/exposure 校准归灯光线）、map 源 presented RGBA8 unpresent 量化（真 RGBA16F RT bind 待）、welcome 无 oblique clip、mask mutation 非 MRT、derived package 剥 rig/clip 待 export 面（emissive/texture/clearcoat 已接包）；car 无 normal perturbation、roughness-linear lod 非 GGX prefilter、半分辨率 map、metallic>=0.5 slab 门。fast 帧不进 preview/台账/verify，bob traced 唯一验收 |
| env 图集/探针 cubemap | **声明+数据面+EnvDecl 接线+真 atlas 采样已落**：线6 工程声明（welcome studio 0.25、car showroom 2.6+box (0,2.5,0)/(9,2.5,11) y-up）；线2 数据面三门 + EnvDecl→exporter 逐值进包（welcome 0.25 无旗标真达包面、逐字节同旗标帧）；线3 useSkybox 默认开 fragment + 线6 真 RGBP atlas 纹理采样 binding4（烘焙 studio 分布入 PlayCanvas 布局、不抄上游资产，welcome floor luma 93.42 vs 程序化 92.60） | 残余：showroom 独立分布未烘（暂共用烘焙 atlas）、文件形态 atlas 解码、per-material useSkybox=false、代偿灯回收（traced 面仍代偿）；car 全量包真帧待 sizeY 包面同步复跑。守卫 env_ibl_probe 29/29+仓 25/25、gpu_truth_guard violations=0（线8 58fa8af 复跑，ENV_IBL_GUARD） |
| 导出包面（emissive/texture/clearcoat/sizeY） | **emissive/texture/clearcoat 已接包，sizeY pending**：emissive 全链（FAST_PIPELINE §11）、texture exporter+consumer+GPU atlas 采样 binding5（FAST_TEXTURE）、clearcoat 数据面+shader lobe（FAST_CLEARCOAT）；area sizeY 仍一维方形、非方形大声拒 | GLB emissiveFactor/emissiveTexture 未读、texture 无 mipmaps、coat maps 残余登记；welcome 全量导出首拒 rig/clip，car 全量包待 sizeY 同步，不预填 |
| shadow atlas+PCF | 生产者/采样已真跑（f5f6545、ae4adac、6f1a486，fog/包面） | welcome 软盒 PCF5 阴影可接；car 上游无阴影（shadowsEnabled=false），**不许给 car 加阴影**冒充更真 |
| SSR | GPU pass 已真跑（71b8394，探针 G-buffer） | 场景包 depth/normal 生产者链入、半分辨率/mask 调度未落；SSR 是 planar 的补充不是替代（地面镜面主反射认 planar） |
| SSAO | 半分辨率 pass 已真跑（e0faa9c） | 双边上采样、场景 G-buffer 生产者、ambient 合成未落；两例接地感收益项，非验收门 |
| 雾 raymarch | 链已真跑（7d1c88b 双边+TAA 上采样） | welcome exp2 雾 0.035、car 大灯体积光束 density 0.04 的 fast 形；场景合成残余见 FOG_CHANNEL |
| HDR present | ACES/sRGB 链已落（967b479） | neutral tonemap 的 fast 近似面；vignette（welcome 0.25/car 0.3）仍未落 |
| TAA/FXAA | 执行未落（fog 链内 TAA 形除外） | car 上游 TAA；fast 帧抗锯齿残余 |
| bloom | bob 标量真通，GPU 形未落 | 上游 welcome 0.03/car 0.04 与工程 bloom=0.35/0.3 标量语义不同，是校准代偿不是等值（见 §4） |

welcome 专属残余：hop 平移、squash/眨眼缩放无
动画通道 blocked（clip 只有骨骼旋转，yaw 转身
真）；顶点色渐变以 gradient.png 贴图代偿；
拖拽轨道输入 blocked；软盒矩形 spot 以 area 灯
同位姿代偿（LTC 形状高光近似）。

car 专属残余：配置器交互/材质扫掠/座舱飞行/
idle 轨道 blocked（UI 排除部不扣分，3D 部登记）；
门/盖铰链动画未做（默认关闭姿态对 thumbnail）；
iridescence 无材质轴 blocked；展厅 WebP 烘焙
lightmap bob 丢弃，gen.ml 重写暖奶油面板渐变+
地面砖反射代偿（面板无石纹残差）；大灯体积
光束 traced 可见、fast 待雾链接入。

## 4. 与 PlayCanvas 的差异（机制对照）

| 面 | PlayCanvas 上游 | 现行 humanoc（traced 代偿） | fast 重做目标 | 残余差异登记 |
|---|---|---|---|---|
| 地面反射 | planar reflection 反射相机 | traced 金属地面/展台真反射（spp4） | planar 反射相机半分辨率 | welcome+car 均已落 fast 主帧（welcome 线4 b269491、car 线5 652b81c，量化见 §3）；welcome cube 暗红/map 8-bit 量化/无 oblique clip、car 无 normal perturbation/非 GGX lod 登记 |
| 环境照明 | studio-env-atlas IBL（welcome 0.25 / car 2.6 box-projected） | area 灯填充 / 条灯功率+exposure 校准 | env 图集/探针采样 | 声明+数据面+EnvDecl 接线+真 atlas RGBP 采样已落（useSkybox 默认开）；showroom 独立分布未烘、文件形态 atlas 解码、代偿灯未回收登记 |
| 阴影 | welcome 软盒 PCF5；car 无阴影 | bob 路径追踪真阴影 | shadow atlas+PCF（仅 welcome） | car 加阴影即违规登记 |
| 灯光形状 | 矩形 spot 软盒 / 天花板矩形条灯 | area 灯同位姿 | area/rect 解析高光（LTC 近似） | 形状高光近似，非上游 rect 采样 |
| 色调/后期 | neutral tonemap、bloom 0.03/0.04、vignette 0.25/0.3、car TAA | exposure 代偿、bloom 标量校准（0.35/0.3） | ACES present（已落）+bloom/vignette/TAA pass | 标量语义不同不得写等值；vignette/TAA 未落 |
| 雾 | welcome exp2 0.035；car 光束体积雾 0.04 | fog= 标量 traced（welcome 工程 0.02 校准值） | 确定性 raymarch+composite | σ/密度映射与校准值分开登记，不冒充同参 |
| 资产 | car Draco GLB + WebP 烘焙展厅 | Khronos 原版未压缩 CarConcept 真载 109 part + 展厅 GLB 9 part（钉版 size+md5 不入仓） | 同资产进场景包 | Draco/WebP 面 bob 不读，换源与材质重写是登记在案的差异，不是原样加载 |
| 动画/交互 | hop/squash/眨眼/转身、拖拽轨道；配置器/门盖/座舱飞行 | yaw clip 真，其余 blocked/静息姿态 | 通道补齐前维持 blocked 登记 | 不以静帧冒充动画完成 |
| 坐标/机位 | y-up，welcome 相机 (1.1,1.5,5) fov34、car paint 机位 fov~36 | z-up 变换 (x,y,z)->(x,-z,y)；机位按 thumbnail 构图校准（car fov40、条灯入画） | 同工程机位 | 机位校准值与上游原值差异已在各 .humanoc 头注释登记 |

## 5. 更新规矩

- 任一 pass 落地（planar/env/TAA 等）同节更新
  §3 状态与 FAST_PIPELINE §2，不攒批、不预支。
- fast 帧证据只登记命令/探针数/对照结论，帧
  本身不进 preview/画廊；验收门五项全满足前
  不得宣称两例 fast 重做完成。
- 相似度分数只随 traced preview 变更更新
  （SIMILARITY.md），fast 进度不改分。

## 6. 整合对账（线8，2026-12-31 夜）

共享树本地 main ahead 12 / behind 17（多等价异
哈希，共享树 WIP 未动）。逐提交核对：**10 个已
等价在 origin/main，不重复提交**——7d1c88b=
b4b3cff（fog bilateral+TAA）、55a8f8d=2dd5346
（本台账）、a8624b0=1cbe141（car 机位/墙校准）、
79bea49≈f69ba59（welcome planar 地板；origin 版
emissive mask 更新，本地版被取代不回灌）、
1f562df=5cea4e2（car 场景包）、7a5638f≈33a24a0
（env guard；仅 preview_files 计数 840/747 差）、
77fdf74=b744ab4（反射分析）、3eabab3=652b81c
（car planar 主帧）、2222038=b269491（welcome
planar 主帧）、b351f20=191e080（env IBL fragment）。
**真缺失 2 个已 cherry-pick 进 origin/main**：
c98643e→ad428a0（线6 env 声明）、76f7aec→
1bb271f（线2 env 数据面；与线3 fragment 冲突
仅 uniform 尾槽注释/layout——envIbl1/2 同为
centre/half 实兼容，union 解冲突、去重 const）。
验证：hb_gpu selftest 641 ok、env_ibl_probe
29/29+仓 25/25、hb_cli 全建+selftest ok（此前
c98643e 登记的 hb_cli 被 line2 WIP 挡已解除）。
GitHub Action（render-examples.yml）最新 run
状态：公开 API 未认证查询 rate limit exceeded
（2026-12-31 夜两次），**状态未核到，不编造**；
待限额恢复或带认证再查。bob traced 唯一验收，
fast 帧不进 preview/台账/verify 不变。
