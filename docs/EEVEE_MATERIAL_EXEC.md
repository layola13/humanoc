# EEVEE material 执行面（线2 / hb_eevee_material）

状态：BxDF 真求值 CPU 参考已落码并出图验证；自有 GLSL BxDF
fragment 已接真 GPU 执行（hb_pc_spirv lowering + hb_gpu pass
helper + SwiftShader Vulkan 真 draw + readback 与 CPU 对拍，
见下）。bob traced 仍是唯一验收真相；本线所有帧/图不进
`preview/`、不进相似度台账。

## GPL 红线

Eevee 为 GPL-2.0-or-later，一行不抄。`bxdf.rt` 全部公式来自公开
文献，语义形状对齐本 crate 已有的 closure 表（`closure.rt`）：

| 闭包/层 | 模型 | 出处 |
|---|---|---|
| Diffuse | Lambert `albedo/pi` | 经典 |
| Oren-Nayar | 定性 A/B 形，`sigma = roughness*pi/2` | Oren & Nayar 1994 |
| GGX reflection | Trowbridge-Reitz D，`alpha = roughness^2` | Walter et al. 2007 |
| 几何项 | Smith 高度相关 G | Heitz 2014 |
| Fresnel | Schlick 近似，F0 由 IOR `((n-1)/(n+1))^2` | Schlick 1994 |
| Clearcoat | 独立 GGX 层，F0=0.04（IOR 1.5），下层按 `1-coat*F` 衰减 | principled 分层通例 |
| Sheen | Charlie NDF + 可见性近似 `1/(4(NoL+NoV-NoLNoV))` | Estevez & Kulla 2017 |
| Translucent | wrap-diffuse 背光项（标注近似，非透射求解） | — |

分层（`MaterialBxdf`）：metallic 把 F0 从电介质值混向 base color、
杀 diffuse；diffuse/clearcoat 衰减取 `F(NoL)` 与 `F(NoV)` 平均，
保 BRDF 互易性（单边 view 衰减是经典互易破坏点，selftest 钉住）。

## 执行面

- `crates/hb_eevee_material/src/bxdf.rt`（677 行）：上述求值 +
  `eval_closure` 按 `ClosureSurfaceParams` 分发 + 半球方向反照率
  积分（确定性中点求积，能量守恒探针）。
- `crates/hb_eevee_material/src/ball.rt`（254 行）：材质球 probe
  渲染，方向光 + 环境常数近似（非 probe 积分，那是
  hb_eevee_probe 的面），PPM P6 + 线性亮度像素统计。
- `src/main.rt` + `probe.ml`：standalone 探针（照 volume 线形态），
  Rattle `--unproved` + std `.rti` 复用；OCaml 侧独立解析断言
  （解析 oracle + 独立重解析 PPM 验中心/环带/角像素）。

跑法（仓根）：`ocaml -I tools crates/hb_eevee_material/probe.ml`
产物：`build/eevee_material_ball.ppm`（160x160，76815 字节，不进仓）。

## GPU 执行面（自有 GLSL → SPIR-V → SwiftShader 真 draw）

- `src/glsl.rt`（649 行，纯模块，进 lib）：自有 GLSL 全屏三角
  vertex + BxDF fragment（Lambert/Oren-Nayar 分支、GGX D +
  Smith 高度相关 G + Schlick、clearcoat GGX 层、Charlie
  sheen，逐运算镜像 `bxdf.rt`/`ball.rt`；GPL 代码一行不抄），
  std140 uniform 打包（9 个 vec4，144 字节）、CPU mirror
  shade/render、readback 对拍统计。diffuse 粗糙度 uniform
  =0 走 Lambert（与 ball.rt 同场景），>0 走 Oren-Nayar
  分层（CPU mirror 同步换 diffuse 瓣，其余层不变）。
- `src/gpu_main.rt`（575 行，standalone 根，不进 lib，
  hb_cli 不链 foreign code）：`hb_pc_spirv::lower_glsl_subset`
  lowering + 结构 validate + uniform layout 断言（1 block、
  set0/binding0、9 member offset 0..128 步长 16、144 字节，
  与打包口径逐项核对，不盲信）；`hb_gpu` 既有 helper
  （fog_device bring-up、fog_depth pass/descriptor/pipeline/
  submit、geometry uniform/readback buffer、resources
  shader module；extern 只在 hb_gpu::sys）建真 graphics
  pipeline，全屏三角 draw 160x160 材质球，transfer copy
  readback 后逐像素对 CPU mirror 断言（mean≤1B、max≤4B、
  >4B 像素=0；UNORM 舍入 vs CPU 截断本身差 ≤1B）。
  Lambert、Oren-Nayar（粗糙度 0.85）两配置 + Lambert
  重跑字节一致 + 两配置 readback 必须不同（防瓣未执行）。
- `gpu_probe.ml`（324 行）：rattle imports/image/link 链
  （gpu_build.ml 形态，std .rti 预编译复用，中间物缓存
  `build/eevee-material-gpu-obj/`），pin
  `VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json`，
  独立断言 device/SPIR-V 词数/layout/对拍指标并重解析
  证据 PPM。跑法（仓根）：
  `ocaml -I tools crates/hb_eevee_material/gpu_probe.ml`
  产物：`build/eevee-material-gpu-lambert.ppm`、
  `build/eevee-material-gpu-oren-nayar.ppm`
  （160x160，各 76815 字节，不进仓、不进 preview/）。
  无 ICD/无设备大声 BLOCKED exit 3，不出帧、不回退 CPU
  冒充（负向探针实测：坏 ICD 路径 exit 3）。
- lowering 子集坑登记：`hb_pc_spirv` 的 blocked_type_name
  按 `mat` 前缀判类型名，GLSL 用户函数名不得以 `mat`
  开头（原 `material_f0`/`eval_material` 被误判 constructor
  loud blocked，已改 `surface_fzero`/`eval_surface`）。

### GPU 验证数字（2027-01-01 本机实测）

- device：SwiftShader Device (Subzero)，type=cpu，
  api=1.3.0，loader libvulkan 1.3.275，graphics queue
  family 0；SPIR-V vertex 233 词 / fragment 4391 词，
  uniform block 144 字节 9 member，pipeline 真创建。
- readback vs CPU（25600 像素/配置）：Lambert mean
  0.2496B、max 1B、bad 0；Oren-Nayar mean 0.2515B、
  max 1B、bad 0；Lambert 重跑 mean/max 同值且与首跑
  字节一致；两配置 readback 不同。误差量级即 UNORM
  舍入差，线性值实质一致。
- GPU PPM 独立重解析：中心 137.3 > 环带 105.6 > 角
  29.0（显示域均值），与 CPU 球同形。
- crate selftest 42 项（lib 口径，含 glsl 4 项）全绿；
  CPU probe 与 gpu_probe 均全绿。

## 验证数字（2027-01-01 本机实测）

- crate selftest 当轮 37 项全绿（probe 独立二进制；GPU 面
  落地后 42 项，见上）；hb_cli 全量编译通过。hb_cli
  selftest 当轮先挂在 hb_eevee_light 他线进行中改动
  （`exec atlas scenario`），未跑到 material，非本线回归。
- Fresnel：F0(IOR 1.5)=0.040000，Schlick 掠射端点=1.000000。
- GGX D 峰（NoH=1, roughness 0.5）=5.092958 = `1/(pi*0.25^2)` 解析值。
- 能量（方向反照率，V=N）：白 diffuse 0.976021（≤1，近 1）；
  白金属 roughness 0.5 为 0.916211（单次散射能量损失，如实报，
  不补多重散射冒充）；clearcoat/sheen/掠射视角均 ≤1.05–1.1 界内
  （selftest 钉住）。
- 材质球（红电介质 + clearcoat 0.6 + sheen 0.35，左上前光）：
  中心亮度 0.373159，边缘环带均值 0.228989，盘面均值 0.307729，
  峰值 22.958622 位于 (61,58)（左上高光），角背景 0.008144，
  盘面像素 17016/25600。OCaml 独立解析 PPM：中心 136.3 >
  环带 105.1 > 角 29.0（显示域均值）。
- roughness 趋势：GGX 峰随 roughness 0.1→0.9 单调降、离峰瓣变宽；
  渲染球 roughness 0.08 峰值 > 0.85 峰值 2 倍（selftest 钉住）。

## Blocked（大声拒绝，不假执行）

- GGX refraction 闭包求值：当轮 blocked，后已真执行
  （见文末 BTDF 节）；thin glass / BSSRDF Burley 仍
  `eval_closure` 返回 blocked 错误。
- 节点图 codegen（GPU_material → shader）、GPU 执行
  Eevee 编译出的 material/world shader（nodetree 产物、
  surf_world、gbuffer bin/灯光剔除/probe 积分管线）：
  `nodetree_codegen_blocked` / `gpu_execute_blocked`
  维持 loud blocked。自有 GLSL BxDF 球真 GPU 执行
  （上节）不等于 Eevee GPU 管线，各自线面不冒充。
- 真显卡帧率/驱动差异未验（SwiftShader 软件 Vulkan）；
  GPU 面只证 fragment 真执行 + readback 与 CPU 一致。
- 多重散射 GGX 能量补偿未做（粗糙金属反照率 <1 已如实登记）。
- 环境项为常数近似，未接球谐/atlas probe 采样。

## Welcome 场景接线（真材质参数 → BxDF 球，SwiftShader 真出图）

- 数据源（单一真值，本 crate 不做 IO、只转写一次并标出处）：
  `examples/playcanvas_welcome/main.rt` MatDecl 表 +
  `playcanvas_welcome.humanoc` Extract 行。Extract 颜色是
  sRGB byte/255 拼写（floor 0.149,0.188,0.204 = #263034），
  进 BxDF 前 sRGB 解码到线性；roughness/metallic/clearcoat/
  emission 逐字抄。
- `src/welcome.rt`（374 行）：8 表面——floor #263034
  roughness 0.07（gloss 0.93）、body 渐变 #ffab45→#f06530
  线性中点（纹理采样未做，标注近似）roughness 0.25 +
  clearcoat 0.6 / coat roughness 0.1（clearCoatGloss 0.9，
  bob fragment 丢弃此项、此处保留上游值）、logo #fffaf5
  roughness 0.3 + emissive #fff2e6×2.5（上游 8×校准
  0.3125 的 Extract 值）、pupil #2b2233 roughness 0.5、
  cheek #ff6f7d roughness 0.6、backdrop unlit（Extract
  background 0.05,0.07,0.08）、softbox_l/r unlit emissive
  3×灯色。**welcome 无金属、无受光墙**：全部 Extract
  mat 行 metallic=0、backdrop unlit，selftest 钉住，
  不发明金属球填位。
- 灯 rig 真值：area (-2.7,2,1.3) 青 (0.75,1,0.95) power 70、
  area (2.8,1.7,1.3) 暖 (1,0.86,0.72) power 70、env fill
  (0,-4,2.5) (1,0.97,0.94) power 42（bob z-up 坐标映射到
  球空间 (x,z,-y)），environment studio:0.25 作常数 env。
  area→方向光 irradiance=power/d² 是命名校准，不声称与
  bob area-power 语义等价；fog 0.02/bloom/exposure 0.25/
  neutral tonemap 未施加（显示 Reinhard+gamma 同 ball.rt）。
- GLSL 扩面：uniform 9→14 vec4（224 字节，前 9 个 offset
  不变），新增 light2/light3 方向光 + emissive/unlit 项，
  CPU mirror 同步；零额外光/零 emissive 时与原单光球逐字
  一致（selftest 钉住）。fragment SPIR-V 4391→4756 词。
  crate selftest 42→48（glsl +1、welcome +5）。
- GPU 真 draw（SwiftShader，160×160/球，readback 对 CPU
  mirror 逐像素）：8 球 mean err 0.41–0.67B、max 1B、
  bad 0；floor/backdrop、body/logo、softbox 对互不相同。
  产物 `build/eevee-material-welcome-<name>.ppm` ×8 +
  contact sheet `build/eevee-material-welcome-contact.ppm`
  （640×320，gpu_probe.ml 拼，不进仓、不进 preview/）。

### Welcome 量化（2027-01-01 本机实测）

线性 disc 均值亮度（CPU mirror，GPU 对拍一致）：floor
0.0390（峰 27.27，roughness 0.07 方向光针高光）、body
0.3537（峰 50.18，clearcoat 针高光）、logo 2.9989、
pupil 0.0691、cheek 0.2862、backdrop 0.0665、
softbox_l 2.8297、softbox_r 2.6390。排序
logo/softbox > body > cheek > pupil/backdrop > floor，
与 bob traced 画面明暗序一致。

与 bob traced welcome preview（`preview/png/
playcanvas_welcome.png` 854×480，gpu_probe.ml 经 ffmpeg
解码取区域均值）显示域对照（球 disc 均值 / bob 区域
均值亮度比，**不是相似度分数**：几何/灯模型/tonemap
皆不同）：

| 表面 | 球 disc RGB | bob 区域 RGB | 亮度比 球/bob |
|---|---|---|---|
| body | 161.1,109.1,58.5 | 131.7,79.4,29.8 | 1.339 |
| floor | 39.5,45.8,47.7 | 32.3,23.3,14.5 | 1.818 |
| backdrop/bg | 64.0,74.0,78.0 | 64.1,56.6,46.3 | 1.257 |
| softbox_l | 216.0,224.0,222.0 | 241.0,249.0,248.0 | 0.899 |
| logo | 225.5,222.9,219.9 | 242.2,229.1,211.1 | 0.968 |

判读：色相序全对（body 橙 r>g>b、floor 暗青 b≥r、logo/
softbox 近白）；球整体偏亮 1.26–1.82 倍（body/floor/
backdrop），主因是未施加 bob exposure 0.25/neutral
tonemap + 方向光 irradiance 校准 + env 常数项；emissive
面（logo/softbox）反偏暗 0.90–0.97（Reinhard 压缩
2.5–3.0 线性值，bob bloom 抬亮）。floor 比最高：
bob 区域是反射像+暗部混合，球 disc 含 env 常数项与
针高光，不可直接等同。调参终值只认 bob traced，
此处不回写任何 welcome 参数。

### Welcome 残余（blocked/近似，大声登记）

- body 渐变纹理未采样（线性中点近似）；vertexColorGamma
  无 typed slot（上游登记残余，非本线）。
- area 灯→方向光、envAtlas→常数 0.25、planar 反射→
  GGX 针高光（无场景反射像）、fog/bloom/vignette/
  neutral/exposure 未施加：场景级接线（真几何/真
  Extract 消费）不在本线，球面量化不冒充场景一致。
- 无金属/受光墙表面可接（welcome 本身没有），金属
  BxDF 仍只有参考球验证。

## 合成全帧材质 uniform 真绑定（9 材质一 buffer 一 draw）

为合成全帧补材质绑定面：welcome **9 材质**（main.rt MatDecl
表 floor/backdrop/body/logo/pupil/cheek/sparkle/glow_l/
glow_r；glow 面板保留 Extract part 名 softbox_l/r）真实值
baseColor/metallic/roughness/clearcoat/emission/unlit/
vcolor 全部经 uniform buffer 进自有 GLSL BxDF，SwiftShader
真 draw，CPU 逐像素对拍。bob traced 仍唯一验收；帧只进
`build/`，不进 preview/台账，不是相似度分数。

- 补齐第 9 材质 sparkle（上节 8 球缺它）：unlit emissive
  白 × Extract emission 2；glow_l/r base 改 MatDecl 真值
  黑（unlit 不改画面）。9 球逐个 draw 对拍 mean
  0.17–0.67B、max 1B、bad 0（25600px/球）。
- **vcolor 真通道**：ball uniform 14→15 vec4（240B，
  `vcolor_enable` offset 224）；body 改上游真形态白底
  diffuse (1,1,1) × vcolor，vcolor = 渐变 #ffab45→#f06530
  线性中点，GLSL `base_c` 与 CPU `effective_material`
  同步乘。负向探针：禁用忽略值、启用真改变、pack offset
  钉住（glsl selftest）；frame body vcolor 变异真移动该格
  （frame selftest）。body 球 disc 均值与改前一致
  （0.3537，数值等价、形态变真）。
- `src/frame.rt`（595 行）：合成全帧 480×480、3×3 球
  （160px/格，同 ball 几何/显示），**一个 1008B uniform
  buffer**（63 vec4：9 header = 双 softbox+fill 灯 rig/
  env/background/view + 9 材质 ×6 vec4，行取自
  `GpuBallParams::vec4s` 与 ball 打包同源防漂移）、
  **一次 draw**。uniform 数组在 lowering 子集外（loud
  blocked），故 9 材质为命名成员 m0..m8_* 按格选入
  Private globals；GLSL 由表生成，layout 与 lowering
  逐项断言（63 member、offset 0..992 步长 16）。
  readback 首行对应 gl_FragCoord.y 低端（ball w 项同
  约定，实测行置换后修正，frame main 按 fragY 分行）。
- 量化（2027-01-01 本机 SwiftShader 实测）：frame
  fragment SPIR-V 8547 词（ball fragment 4886 词）；
  frame readback vs CPU mirror 230400px mean 0.4354B、
  max 1B、bad 0；frame PPM 与逐球 contact sheet
  独立重解析逐字节最大差 **0B**（一 buffer 帧 =
  九次单球 draw）。格中心显示 RGB：floor 41,47,50、
  body 169,113,57、logo 226,223,220、pupil 59,54,62、
  cheek 174,98,105、backdrop 64,74,78、softbox_l
  216,224,222、softbox_r 224,220,215、sparkle
  212,212,212。产物 `build/eevee-material-welcome-
  frame.ppm`（691215B）+ contact 480×480（3×3）。
  crate selftest 48→53（glsl vcolor +1、frame +4）；
  CPU probe 与 gpu_probe 全绿；坏 ICD 负向探针
  BLOCKED exit 3、无帧。

### 缺口 loud 登记（不假执行）

- **gradient texture**：当时只绑 vcolor 中点——已被下节
  真采样取代；vertexColorGamma 无 typed slot 仍是
  上游登记残余。
- **area 灯**：方向光 power/d² 命名校准，非 area 积分、
  无 LTC/阴影；**envAtlas**：常数 studio 0.25 env 项，
  无 atlas 采样/IBL；planar 地板反射、fog/bloom/
  neutral/exposure 未施加。合成帧是材质球阵列、非场景
  几何帧，场景级合成（真几何/Extract 消费）不在本线。
- welcome 无金属（9 材质 metallic 全 0，selftest 钉住），
  金属 BxDF 仍只有参考球验证；真显卡未验（SwiftShader
  软件 Vulkan）。

## Gradient 纹理真采样（uniform 门 + sampler，SwiftShader 真 draw）

攻掉上一节的 gradient blocked：welcome body 不再用
vcolor 线性中点，改为真采样渐变纹理。bob traced 仍
唯一验收；帧只进 `build/`，不进 preview/台账。

- `src/gradient.rt`（305 行，纯模块进 lib）：texel
  **重生成不搬表**——端点 #f06530（row0 顶）/#ffab45
  （末行底），16×256、t=1-row/255 字节 lerp 舍入，
  与 welcome 生成器文档公式同语义，不读 PNG、本 crate
  不做 IO。CPU 解析采样 = Vulkan linear filtering
  （texel 中心、clamp-to-edge）+ sRGB 分段解码；
  球面梯度坐标 w=normal.y∈[-1,1]→v=0.5-0.5w
  （顶暗红橙、底亮黄橙，同 PNG 行序）。解析值：
  top 线性 (0.871367,0.130136,0.029557)、mid
  (0.934393,0.246201,0.043020)、bottom
  (1.000000,0.407240,0.059511)；mid 绿 0.246 ≠
  旧线性中点绿 0.269，采样均值与中点差由 selftest
  钉住（>0.001 且 <0.05）。texel 16384B。
- GLSL 通道：ball uniform 15→16 vec4（256B，
  `gradient_enable` offset 240）+ `layout(binding=1)
  uniform sampler2D gradient_tex`；frame 每材质
  6→7 vec4（63→72 vec4、1008→1152B，body gradient
  flag 在 frame offset 352）+ 同一 sampler。
  fragment 在 `base_tint` 里 texture() 采样→sRGB
  pow 解码（渐变通道全 ≥48/255 在分段膝点之上，
  与 CPU 分段式严格一致）→乘白底；vcolor 通道保留，
  body 的中点值留作对照记录、禁用。CPU mirror
  `effective_material_at(params, n.y)` 同步采样，
  ball/frame/welcome stats 全走同一路径。
- `src/gradient_gpu.rt`（363 行，standalone 根模块，
  不进 lib、hb_cli 不链）：staging buffer 真 copy
  上传（UNDEFINED→TRANSFER_DST→SHADER_READ_ONLY
  barrier + fence），linear/clamp sampler，ball 与
  frame descriptor 均绑 binding0 uniform + binding1
  combined sampler（immutable sampler 同绑）。
  失败 loud ProbeOutcome，不回退 CPU、不假绑。
- welcome body：`gradient_enable=true`（9 材质仅
  body，selftest 钉住），vcolor_enable=false。

### 量化（2027-01-01 本机 SwiftShader 软件 Vulkan 实测）

- device SwiftShader Device (Subzero)；ball fragment
  SPIR-V 4886→5209 词，frame fragment 8547→9192 词；
  uniform layout lowering 断言 256B/16 与 1152B/72
  全过。crate selftest 53→58（gradient +3、glsl
  gradient 门 +1、welcome 梯度变化 +1）。
- readback vs CPU 解析镜像逐像素：welcome_body
  mean 0.4184B、max 1B、bad 0（25600px）；frame
  mean 0.4353B、max 1B、bad 0（230400px），frame
  PPM vs 逐球 contact 最大差仍 0B；其余 8 球与
  lambert/ON 数值不变。负向探针：body gradient
  门关（白底）真 draw mean 0.4158B/max 1B/bad 0 且
  与采样版 readback 不同（sampler 真执行）；
  坏 ICD BLOCKED exit 3、无帧。
- body 量化变化（采样取代中点）：线性 disc 均值
  亮度 0.3537→0.3315，disc RGB 线性
  (0.706394,0.242435,0.109199)，显示 disc
  161.0,104.6,57.5（原 161.1,109.1,58.5），与 bob
  traced body 区域亮度比 1.339→1.302（仍偏亮，
  主因未施加 exposure/tonemap，非梯度本身；不是
  相似度分数）。frame body 格中心 170,109,56。
  产物 `build/eevee-material-welcome-body.ppm`、
  `...-body-gradient-off.ppm`、contact/frame PPM
  （+ 本地转 PNG 目检：顶暗红橙→底亮黄橙渐变
  可见），全在 build/ 不进仓。

### 残余（loud 登记，不假修）

- **area 灯**：仍方向光 power/d² 命名校准，非
  LTC/rect 积分、无阴影；`area_light_integration_
  blocked` 在 lib 显式拒绝（selftest 钉住）。
  接通属 light 线面，本线不冒充。
- **envAtlas**：仍常数 studio 0.25 env 项，无 atlas
  采样/IBL；`env_atlas_blocked` 显式拒绝。接通属
  probe 线面。
- 场景几何 UV/顶点色插值未做：球面以 disc 高度
  w 作顶点梯度类比坐标，真几何插值是合成线面；
  vertexColorGamma 无 typed slot（上游残余）；
  planar/fog/bloom/neutral/exposure 未施加；
  welcome 无金属；真显卡未验（SwiftShader）。

## Transmission 玻璃真采样/折射（car Glass，854×480 SwiftShader 真出图）

攻掉 material blocked 一项：car 玻璃 transmission
不再是登记项，改为真采样/折射执行。bob traced 仍
唯一验收；帧只进 `build/`，不进 preview/台账。

- 数据源（单一真值）：CarConcept GLB `Glass`
  材质 `KHR_materials_transmission`
  transmissionFactor=1、roughnessFactor=0.05、
  metallicFactor=0；无 `KHR_materials_ior` →
  glTF 默认 IOR 1.5（F0=0.04）；无 volume/thickness
  扩展。base 色取 Khronos 原版未声明
  baseColorFactor 的白；仓内 GLB 的暗 tint
  (0.015,0.015,0.02) 是 gen.ml 为 fast 面做的
  不透明归一化（"transmission has no fast
  face"），不是 transmission 输入，只出现在
  transmission-off 负向探针里。
- `src/transmission.rt`（747 行，纯模块进 lib）：
  单层屏幕空间折射——椭球 canopy 法线
  （合成轮廓，场景几何/Extract 消费是合成线面，
  不冒充）、Snell 定律折射视线（eta=1/IOR，
  TIR 返回 None 大声拒绝）、折射方向×命名
  thickness 标度 0.06 偏移 UV、真采样上传的
  backdrop 纹理（512×288 公式重生成 texel：
  展厅墙渐变/双 softbox 条/暖条/横光带/棋盘
  地面，不搬表不读文件）；Schlick Fresnel 在
  透射采样与反射方向采样（backdrop 作 env
  代理，envAtlas 本体仍 blocked）之间加权；
  roughness 0.05 GGX 高光。CPU 解析采样 =
  Vulkan linear/clamp 镜像，逐像素对拍。
- `src/transmission_main.rt`（722 行，standalone
  根不进 lib）+ `transmission_probe.ml`
  （362 行）：hb_pc_spirv lowering（fragment
  3099 词、uniform 96B/6 vec4 layout 逐项断言）
  + hb_gpu helper 真 pipeline，backdrop 经
  gradient 同一 staging 上传路径泛化
  （`upload_sampled_texture`，589824B texel）
  绑 binding1 combined sampler，854×480
  fullscreen draw + readback。跑法（仓根）：
  `ocaml -I tools crates/hb_eevee_material/transmission_probe.ml`
  产物 `build/eevee-material-transmission-{car,opaque,ior-one}.ppm`
  （各 1229775B，不进仓）。

### 量化（2027-01-01 本机 SwiftShader 软件 Vulkan 实测）

- readback vs CPU 镜像逐像素（409920px/配置）：
  car mean 0.3696B、opaque 0.3682B、ior-one
  0.3686B、car 重跑 0.3696B，max 全 1B、bad 0；
  重跑字节一致；opaque 与 ior-one 两负向探针
  readback 均与 car 不同（transmission 与
  Snell 弯折真执行）；坏 ICD BLOCKED exit 3、
  无帧。原 gpu_probe 回归全绿（gradient 上传
  泛化无回归）。crate selftest 58→64
  （transmission +6）。
- 折射量化（CPU）：canopy 135716px，采样偏移
  mean 12.54px / max 37.58px（右缘向内弯，
  selftest 钉住方向），透射采样与直通 backdrop
  线性亮度差 mean 0.0509；Fresnel 中心 0.0400、
  边缘 (cos=0.05) 0.7828；线性亮度均值 canopy
  内 0.1348 / 外 0.1903。Snell 解析钉住：
  45° 入射 eta=1/1.5 → 28.1255°，法线入射
  不弯，60° 出射 TIR 拒绝。显示域独立重解析：
  car 中心区 91.7 vs opaque 中心 40.3（透射
  真透光，非暗 tint 冒充），softbox 条 180.3
  vs 墙 97.4；目检暖条在 canopy 内弯折移位、
  棋盘地面扭曲、Fresnel 边缘亮环、高光点
  可见。

### 残余（loud 登记，不假修）

- **GGX refraction 闭包求值**当轮仍 blocked，
  后已真执行（文末 BTDF 节）；thin-glass 仍
  blocked。**体积衰减**
  （KHR_materials_volume attenuation/thickness
  物理厚度）、多层折射均未做；粗糙透射扩散
  当轮未做，后由 BTDF 背光瓣补（backdrop
  采样本身仍未按粗糙度模糊，见文末残余）。
- canopy 是合成椭球轮廓而非 car 真几何；
  thickness 0.06 是命名标度校准非物理厚度；
  反射采样以 backdrop 为 env 代理，**envAtlas**
  IBL 本体仍 `env_atlas_blocked`；**area 灯**
  仍方向光校准。真显卡未验（SwiftShader）。

## 材质侧过冲收敛（body/floor 亮度比，factorial 定因）

攻 welcome 球对 bob traced 区域的显示亮度比过冲
（body 1.339→gradient 真采样后 1.302、floor 1.818、
backdrop 1.257、emissive logo/softbox 0.90–0.97 不过冲）。
bob traced 仍唯一验收；帧只进 `build/`，不进
preview/台账，比值不是相似度分数。

- `src/overshoot.rt`（320 行）：10 臂 factorial，全部由
  校准前 baseline params 项开关构造（uniform 变体，
  CPU/GPU 同臂）：baseline / env_off / direct_pi /
  env_off_direct_pi / calibrated / specular_off /
  diffuse_off / coat_off / fill_off / softbox_off。
  定因（160px disc，显示均值）：body specular_off
  0.4437≈baseline 0.4440（disc 过冲与镜面无关）、
  diffuse_off 0.1276（过冲在 diffuse+env）；floor
  specular_off 0.1647/0.1749 同理。coat_off body
  0.4498>baseline（clearcoat 不是过冲源）。高光峰
  是镜面针（specular_off 峰 282.8→0.56 / 1241.9→
  0.044），压镜面只压高光不治过冲。
- 真缺陷一：env 双计。welcome_params 同时加了 host
  env-fill area 灯（power 42，envAtlas 补偿）与常数
  studio:0.25 env 项；traced 帧只有 fill。常数项移除
  （`WELCOME_ENV_SCALE=0`，fill 保留）。
- 真缺陷二：specular 天花板。旧 Schlick 只缩放 F0，
  specular=0 电介质掠射仍反射 100%，高光关不掉
  （factorial specular_off 臂暴露）。`bxdf.rt`
  `fresnel_schlick_scaled` 天花板 =
  mix(specular,1,metallic)，GLSL ball/frame 两份镜像
  同步；specular=1（全部 welcome 表面）逐字不变，
  selftest 钉住 0/1/金属三端点。
- 校准：direct irradiance ×0.7（命名拟合校准，与
  light 线 softbox 源 0.7 同因子；host power 70/42
  逐字不变，只缩放本 crate 方向光近似）+ env 常数
  项移除，单一数据源 `welcome.rt` 常量，CPU mirror /
  GPU uniform / factorial 臂同源。1/π 总功率臂实测
  拒绝：env_off+1/π 使 body 比值 0.69（对数距离比
  1.302 过冲更差），host power 是校准补偿非物理
  总功率。
- 量化（2027-01-01 本机 SwiftShader 软件 Vulkan，
  GPU readback vs CPU mean≤0.43B/max 1B/bad 0，
  baseline 两臂真 draw 对拍 mean 0.418/0.417B）：
  body 比值 **1.302→0.939**、floor **1.818→1.188**、
  logo 0.968→0.960、softbox 0.899 不变、backdrop
  1.257 不变（unlit，显示变换残余）。高光未压没：
  body 峰 282.8→197.9（显示峰 0.998→0.998）、floor
  峰 1241.9→869.3（显示峰 0.9995），峰/disc 对比
  上升。crate selftest 78→82，CPU probe / gpu_probe /
  transmission_probe 全绿，坏 ICD BLOCKED exit 3。
  证据 `build/eevee-material-overshoot-before-after.png`
  （body/floor before|after，不进仓）。
- 残余（loud 登记）：floor 1.188 / backdrop 1.257
  残余是几何（球 disc vs 场景区域：floor 区域混
  planar 反射+阴影暗部、body 是圆角立方前脸非球面）
  与显示变换（此处 Reinhard+gamma vs bob exposure
  0.25/neutral，core 线面），不再用材质增益追；
  area LTC 积分、envAtlas IBL 仍 blocked（light/probe
  线面）；真显卡未验（SwiftShader）。

## Compose 复测（core/light 显示面变更后，材质面）

core 线 shoulder/highlight softcap（72dcda9）与 light 线
specular soft-knee（deab8c2）落地后复测材质面：材质
自 8255bda 未改，复跑三 probe 数字与该轮逐项一致，
compose 变更未移动材质面。bob traced 仍唯一验收；
帧只进 `build/`，不进 preview/台账，比值不是相似度
分数。SwiftShader 软件 Vulkan，非真显卡。

- 亮度比（球 disc 显示亮度 / bob traced 区域，GPU
  readback PPM 独立重解析）：body **0.939**（球
  121.8,74.0,39.8 vs bob 131.7,79.4,29.8）、floor
  **1.188**（25.2,30.1,31.3 vs 32.3,23.3,14.5）、
  logo **0.960**（222.6,221.2,219.6 vs
  242.2,229.1,211.1）、softbox_l **0.899**
  （216.0,224.0,222.0 vs 241.0,249.0,248.0）、
  backdrop **1.257**（64.0,74.0,78.0 vs
  64.1,56.6,46.3）。before/after 仍 body
  1.302→0.939、floor 1.818→1.188。
- highlight peak 保留：线性峰 body 197.9（显示
  0.9977）、floor 869.3（显示 0.9995）；GPU disc
  显示峰（byte 亮度）floor 255.0、body 254.0、logo
  242.6、softbox_l 222.2、backdrop 72.2（unlit，
  等于 disc 均值）。
- CPU/GPU mirror 复跑（SwiftShader）：welcome 9 球
  mean 0.17–0.67B、max 1B、bad 0；overshoot
  baseline 两臂 0.418/0.417B；frame 0.4304B；
  lambert/ON 0.2496/0.2515B；HDR linear mirror
  mean 0.000046；transmission car/opaque/ior-one/
  rerun 0.3696/0.3682/0.3686/0.3696B max 1 bad 0；
  坏 ICD BLOCKED exit 3、无帧。
- 小回归/口径修复：`welcome_stats` 硬编码 96 网格、
  忽略 `params.size`，与 overshoot/GPU 球 160 网格
  双口径——同一 gpu_probe 输出 body 峰 35.0 vs
  197.9、floor 19.1 vs 869.3，针高光被粗网格欠采样，
  可掩盖 highlight 回归。改为 `params.size` 单一
  口径，overshoot selftest 钉 `welcome_stats` =
  calibrated 臂 disc/peak（selftest 82→84）。修复后
  线性 disc/峰：floor 0.086319/869.29、body
  0.192584/197.92、logo 2.772413/8.904、backdrop
  0.066466/0.066、softbox_l 2.829743/2.830；
  上文旧节 96 网格线性 disc/峰数字为旧口径，
  显示域比值不受影响。
- 门补齐：logo/softbox/backdrop 比值此前只打印
  不设门，body/floor 只有 0.8–1.4 宽带；gpu_probe
  新增五比值回归钉（实测 ±约 0.06）+ GPU disc
  峰值门（floor ≥250、body ≥248、logo ≥236、
  softbox_l ≥216）。bob 预览本身变更时大声失败
  提示重测，不静默放宽。
- 残余（loud 登记，未变）：floor 1.188 / backdrop
  1.257 与色相差（floor 球暗青 vs bob 暖暗反射区、
  backdrop 球冷 vs bob 暖辉光区、body 蓝通道
  39.8 vs 29.8）是几何/反射/显示变换残余
  （planar/env-atlas 属 probe 线、exposure/neutral
  属 core 线），不以材质增益追；area LTC、envAtlas
  IBL 仍 blocked；真显卡未验（SwiftShader）。

## 残余轮（floor 1.188 / backdrop 1.257，材质/env 双计真修）

攻 compose 复测残余 floor 1.188、backdrop 1.257（body
0.939、logo 0.960、softbox 0.899 不过冲）。先在
calibrated 参数上做 residual factorial
（`overshoot.rt residual_arms`，10 臂：live/spec_off/
diffuse_off/fill_off/softbox_off/rough_half/
rough_double/emissive_x07/direct_x07/env_bg，main.rt
打印五比值面），定因后再修。bob traced 仍唯一验收；
帧只进 `build/`，不进 preview/台账，比值不是相似度
分数。SwiftShader 软件 Vulkan，非真显卡。

- 定因：floor 显示域 disc 是 **diffuse 主导**——
  spec_off 显示 disc 0.1170 反高于 live（修前
  0.1143），diffuse_off 显示 disc 仅 0.0121：
  specular 线性占 disc 89%（0.0767/0.0863）但针高光
  Reinhard 饱和，显示均值由 diffuse 月牙带；
  fill diffuse 一项占显示 disc 约 58%
  （fill_off 0.0483/0.1143，修前口径）。压
  specular 只压高光峰不治 disc 过冲（与上轮
  factorial 一致）。backdrop unlit，只有 emissive
  一项可动（其余臂逐字不变，factorial 实测）。
- 真缺陷一：**diffuse/clearcoat 衰减平均式双计**。
  旧衰减 `1-(F(NoL)+F(NoV))/2`：掠射视角界面
  Fresnel→1（几乎全反射）时 diffuse 仍透过约一半。
  物理分层是透射进出乘积 `(1-F_l)(1-F_v)`
  （clearcoat 同理 `(1-coat*F_l)(1-coat*F_v)`），
  对称故互易性保留。`bxdf.rt` eval + `glsl.rt`
  GLSL/CPU mirror + `frame.rt` GLSL 四处同步；
  specular 针本身不动，高光峰保留。
- 真缺陷二：**host background 代偿未带校准**。
  backdrop emissive 与 scene background
  (0.05,0.07,0.08) 是 HOST_* 发明代偿值（同 area
  power），此前逐字进入无曝光显示，其余 host
  代偿都带 direct ×0.7。新增
  `WelcomeSurface.host_background`（仅 backdrop），
  `welcome_params_with` 对 backdrop emissive 与
  scene background 同乘 direct_scale；上游
  verbatim emission（softbox/logo/sparkle）不缩放，
  baseline 参数（scale 1）逐字不变作 before 对照。
- 量化（2027-01-01 本机 SwiftShader，GPU readback
  PPM 独立重解析，球 disc 显示亮度 / bob traced
  区域）：body **0.939→0.879**（114.6,69.0,37.5 vs
  131.7,79.4,29.8）、floor **1.188→1.127**
  （24.0,28.6,29.7 vs 32.3,23.3,14.5）、backdrop
  **1.257→1.072**（55.0,63.0,67.0 vs
  64.1,56.6,46.3）、logo 0.960→0.959、softbox_l
  0.899 不变。五面全在 0.88–1.13。
- highlight peak 保留：线性峰 floor 869.3、body
  197.5（修前 869.3/197.9）；GPU disc 显示峰 byte
  floor 255.0、body 254.0、logo 242.6、softbox_l
  222.2、backdrop 61.6（=disc 均值，unlit）。
  transmission 不动：car/opaque/ior-one/rerun
  mirror 0.3696/0.3682/0.3686/0.3696B max 1 bad 0
  与修前逐字一致。
- CPU/GPU mirror：welcome 9 球 mean 0.08–0.58B、
  max 1B、bad 0；frame 0.3284B、frame vs contact
  最大差 0B；lambert/ON 0.2483/0.2495B；HDR linear
  mirror mean 0.000044。crate selftest 84→86
  （welcome host-background 门 + overshoot residual
  钉：floor/backdrop display disc 低于修前实测、
  峰值保留、spec_off 显示 disc 高于 live 的
  diffuse 主导事实）；CPU probe selftest 77→79。
  负向探针：baseline backdrop/background 逐字
  不变、softbox emissive live=baseline（selftest
  钉）、坏 ICD BLOCKED exit 3 无帧。
- 口径变化登记：baseline factorial 臂同受乘积
  衰减影响，gpu_probe before/after 变为 body
  1.256→0.879、floor 1.766→1.127（历史
  1.302/1.818 是平均衰减口径，不再与新 before
  混报）。gpu_probe 五比值回归钉更新为新实测
  ±约 0.06（body [0.82,0.94]、floor [1.07,1.19]、
  backdrop [1.01,1.13]）。
- 残余（loud 登记）：floor 1.127 与色相差（球暗青
  diffuse 24,29,30 vs bob 暖反射区 32,23,15）是
  几何/planar 反射（probe 线）+ 显示变换
  （Reinhard+gamma vs bob exposure/neutral，core
  线）残余，不以材质增益追；body 0.879 为五面
  最低（clearcoat 乘积衰减 rim 压暗，如实报）；
  area LTC、envAtlas IBL 仍 blocked；真显卡未验
  （SwiftShader）。

## GGX refraction 闭包真求值（BTDF，854×480 SwiftShader）

攻掉 blocked 一项：GGX refraction 闭包不再大声拒绝，
Walter et al. 2007 microfacet BTDF 真求值，粗糙透射
扩散随之落地（此前 roughness 只进正面高光）。bob
traced 仍唯一验收；帧只进 `build/`，不进
preview/台账。bloom/reflect 未削（本节未动其面，
welcome 五比值 gpu_probe 复跑不变）。

- `bxdf.rt`（976 行）`ggx_btdf(tint, roughness, ior,
  n, l, v)`：L 在界面远侧（NoL<0，介质 IOR）、V 近侧
  （NoV>0，空气）；eta 加权半向量
  `h=normalize(-(ior*L+V))`，Jacobian 因子
  `ior²/(ior(L·h)+(V·h))²`——因子口径由能量积分
  钉住而非约定：透射方向反照率 `transmitted_albedo`
  （远半球中点求积）IOR 1.5 白 tint roughness 0.4
  =0.960≈1−F0、0.7→0.944、1.0→0.887（单次散射
  损失如实报），全程 ≤1；若用部分文献的 eta_o²
  标注（对应交换方向约定）积分只有 (1−F)/ior²
  ≈0.43。Fresnel Schlick 在 |V·h|、G 同高度相关
  Smith（|NoL|）。错半球（L 在正面/V 在背面）
  恰为 0。
- `eval_closure`：refraction 闭包真分发 BTDF
  （color=透射 tint、ior 取闭包 data）；缺 ior
  数据大声拒绝不发明；thin glass/BSSRDF/NONE
  继续 loud blocked（负向探针 selftest 钉住）。
- transmission 面接通：canopy 背后方向光
  （命名场景常量 BACK_LIGHT_DIR/COLOR，CPU/GLSL
  同值）经 BTDF 进 `shade_pixel` 与 GLSL 镜像
  （`ggx_btdf` GLSL 函数，fragment SPIR-V
  3099→4116 词）；backdrop 采样是玻璃后环境、
  与背光是两个源，不双计同一光。新增 rough
  配置（roughness 0.45，其余 car Glass 真值）。

### 量化（2027-01-01 本机 SwiftShader 软件 Vulkan）

- readback vs CPU 逐像素（409920px/配置，854×480）：
  car mean 0.3695B、opaque 0.3682B、ior-one
  0.3686B、**rough 0.3683B**、car 重跑 0.3695B，
  max 全 1B、bad 0；重跑字节一致；opaque/
  ior-one/rough 三探针 readback 均与 car 不同；
  坏 ICD BLOCKED exit 3、无帧。uniform 不变
  96B/6 member。产物
  `build/eevee-material-transmission-{car,opaque,ior-one,rough}.ppm`
  （各 1229775B，不进仓；rough 本地转 PNG 目检：
  BTDF 软瓣在 canopy 中左可见、暖条弯折保留）。
- BTDF 瓣扩散（CPU canopy 内）：smooth（0.05）
  峰 195.13 / 均值 0.002133，rough（0.45）峰
  **0.1269** / 均值 **0.002192**——峰降三个数量级、
  均值升，能量摊开而非压没；opaque 峰恰 0。
  canopy 内均亮 0.1354→0.1370（背光项加入）。
- crate selftest 86→88（bxdf BTDF +1、transmission
  瓣扩散 +1）；CPU probe / gpu_probe（welcome
  body 0.879/floor 1.127/backdrop 1.072/logo
  0.959/softbox 0.899 不变）/ transmission_probe
  全绿。

### 残余（loud 登记，不假修）

- thin glass / BSSRDF Burley 闭包仍 blocked；
  体积衰减（attenuation/物理厚度）、多层折射
  未做。backdrop 环境采样粗糙模糊已真执行
  （见下节 env-sample rough blur）。
- Fresnel 为 Schlick 近似（非精确 Fresnel，
  TIR 区以近似计）；近 delta 粗糙度透射反照率
  固定网格欠读（0.05 积分 0.167 是求积欠采样
  非能量丢失，门只用 roughness ≥0.2 档）。
- canopy 合成椭球、thickness 命名标度、
  envAtlas/area LTC 仍 blocked（probe/light
  线面）；真显卡未验（SwiftShader 软件 Vulkan）。

## env-sample rough blur 真执行（854×480 SwiftShader）

攻掉 blocked 一项：backdrop 环境采样按粗糙度模糊。
此前 roughness 只进正面高光与 BTDF 背光瓣，透射/
反射 backdrop 采样恒锐利——rough 玻璃后的棋盘/
灯条仍是针尖锐利，与磨砂玻璃不符。bob traced 仍
唯一验收；帧只进 `build/`，不进 preview/台账。
bloom/reflect 未动（本节未改其文件，welcome CPU
检查随 probe 全绿）。

- 新模块 `backdrop.rt`（179 行，自 transmission
  按语义拆分保 1000 行上限，transmission 再导出
  公开名、API 不变）：texels/线性采样器移入，
  新增 `env_blur_sigma(roughness, scale) =
  saturate(roughness) × scale`（感知粗糙度即方向
  扩散 sigma，实时预滤波链的线性 roughness→lod
  映射；透射 scale=thickness、反射
  scale=REFLECT_SCALE，UV 各向同性与既有折射
  偏移模型一致）与 `sample_backdrop_rough`：
  确定性 5×5 二项式 gather（权重 [1,4,6,4,1]/16
  可分离、和恰 1、单轴方差恰 sigma²，先 sRGB
  解码再线性域加权，如预滤波 mip）。硬件 mip
  链**不冒充**：上传面单级（gradient_gpu/hb_gpu
  不在本线范围），gather 即真执行的预滤波。
  sigma≤0（roughness 0/负）恰退化锐利采样
  bit-exact，roughness>1 饱和。
- 接通：`shade_pixel` 透射/反射两处环境采样与
  GLSL 镜像（`binomial5`/`sample_backdrop_rough`
  同公式同 tap 序 ky 外 kx 内）全走 rough 版；
  canopy 外背景不经材质、保持锐利。car 真值
  roughness 0.05 → sigma_t 0.003 UV（帧面约
  2.6px，玻璃后灯条轻微软化）、sigma_r 0.006；
  rough 配置 0.45 → 0.027/0.054。

### 量化（2027-01-01 本机 SwiftShader 软件 Vulkan）

- readback vs CPU 逐像素（409920px/配置，854×480）：
  car mean 0.3685B、opaque 0.3672B、ior-one
  0.3675B、rough 0.3678B、car 重跑 0.3685B，
  max 全 1B、bad 0；重跑字节一致；三负向探针
  readback 均与 car 不同；坏 ICD BLOCKED exit 3、
  无帧。fragment SPIR-V 4116→4606 词，uniform
  不变 96B/6 member。产物
  `build/eevee-material-transmission-{car,opaque,ior-one,rough}.ppm`
  （各 1229775B，不进仓）。
- 磨砂量化（canopy 内，CPU 统计、probe 驱动门）：
  sigma_t 0.0030→0.0270、sigma_r 0.0060→0.0540
  （car→rough，精确值门）；透射亮度 std
  **0.1050→0.0611**（−42%）、反射亮度 std
  **0.2761→0.1231**（−55%）——对比度真磨掉；
  透射均亮 0.1176→0.1238（+5.3%，能量守恒
  非压暗，门 0.85–1.15 倍）。BTDF 瓣不变
  （峰 195.13→0.1269、均值 0.002133→0.002192），
  canopy 内均亮 0.1371（car，含轻微模糊的
  透射/反射）、折射 offset mean 12.54px 不变。
- crate selftest 88→89（env blur sigma/权重和/
  sigma0 恒等/饱和/std 降 mean 守 +1）；CPU
  probe / transmission_probe 全绿（含 backdrop.rt
  行数门 179、transmission.rt 899）。

### 残余（loud 登记，不假修）

- thin glass / BSSRDF Burley 闭包仍 blocked；
  体积衰减、多层折射未做（下一候选 thin
  transmission）。
- gather 是固定 5×5 核：sigma 大时（roughness
  →1、反射 sigma 0.12 UV）核截断在 ±2sigma，
  非真 mip 链的无限支撑；envAtlas 真 IBL
  （probe 线）接入后应换预滤波 atlas 采样，
  本核只对 backdrop env proxy 成立，不冒充
  envAtlas 粗糙 IBL。
- canopy 合成椭球、thickness 命名标度、area
  LTC 仍 blocked；真显卡未验（SwiftShader
  软件 Vulkan，非真 GPU）。

## volume attenuation 真执行（Beer-Lambert，854×480 SwiftShader）

攻掉残余一项：体积衰减不再 blocked。公开公式
KHR_materials_volume 语义（Khronos glTF 扩展规格，
非 Eevee/GPL 代码）：透射率
`T(d) = attenuationColor^(d/attenuationDistance)`
逐通道，即 Beer-Lambert `exp(-sigma d)`。bob traced
仍唯一验收；帧只进 `build/`，不进 preview/台账。
welcome/car 材质比与 bloom/reflect 未动（见下）。

- 新模块 `src/attenuation.rt`（207 行）：
  `VolumeAttenuation{color,distance,thickness}` +
  `transmittance`（颜色 clamp [0,1] 防增能）+
  `chord_path = thickness * n.z / max(cos_t,0.05)`
  ——椭球弦长沿折射光线（n.z=sqrt(1-d2)，中心
  path=thickness、边缘→0，斜射拉长），自有几何
  语义（规格把几何留给渲染器）。distance≤0/
  thickness≤0 为缺席体积哨兵，恰恒等 [1,1,1]。
- 接通：`GlassParams.attenuation`，衰减只乘穿过
  体积的量（透射 backdrop 采样 + BTDF 背光），
  表面反射/GGX 高光不乘。car Glass GLB 无 volume
  扩展 → 缺席恒等，car 帧 bit-identical（volume_off
  负向探针与 car 逐字节一致，CPU+GPU 双证）。
  证据配置 `car_glass_volume`：命名青玻璃
  color (0.30,0.80,0.70)、distance 0.6、中心
  thickness 0.5（非 car GLB 值，如实标注）。
  GLSL 镜像 `volume_att` 同公式；uniform
  6→8 vec4（96→128B，layout 逐项断言）。
  `transmission_stats.rt`（175 行）自
  transmission.rt 按语义拆分保 1000 行上限
  （879 行），API 再导出不变。

### 量化（2027-01-01 本机 SwiftShader 软件 Vulkan，非真 GPU）

- readback vs CPU（409920px/配置）：car 0.3685B
  （与改前逐字一致）、opaque 0.3672、ior-one
  0.3675、rough 0.3678、**volume 0.3671**、
  volume_off 0.3685、car 重跑 0.3685，max 全 1B、
  bad 0；volume 与 car 不同、volume_off 与 car
  逐字节一致、重跑字节一致；坏 ICD BLOCKED
  exit 3、无帧。fragment SPIR-V 4606→4924 词。
  产物 `build/eevee-material-transmission-
  {volume,volume-off}.ppm`（各 1229775B，不进仓）。
- 衰减量化（CPU 统计、probe 门）：中心透射率
  **(0.3667, 0.8303, 0.7429)** = color^(0.5/0.6)
  解析值，红吸收最强；rim（d2=0.9）红 0.6869
  →边缘趋恒等；canopy 内平均透射亮度 0.7957，
  car 恰 1.000000；canopy 内均亮
  0.1371→**0.1145**（吸收真压暗透射，非 tint
  冒充：反射/高光未乘）。解析钉住：path=distance
  恰 color、2 倍恰平方、半程恰平方根；白/零
  path/无效 distance 恰恒等；超 1 颜色 clamp
  不增能；path 单调。
- crate selftest 89→94（attenuation +4、
  transmission volume +1）；CPU probe /
  transmission_probe / gpu_probe 全绿。welcome
  五比值不变 body 0.879 / floor 1.127 / backdrop
  1.072 / logo 0.959 / softbox 0.899，bloom 门
  不变（HDR glow bright 68064）；reflect 面未改
  文件、car 反射采样随 car 帧 bit-identical。

### 残余（loud 登记，不假修）

- thin glass / BSSRDF Burley / 多层折射仍
  blocked（下一候选 thin transmission）。
- 弦长是椭球解析近似：真实厚度应来自几何
  thickness 纹理/背面深度（KHR thicknessFactor
  纹理未接），canopy 合成椭球、thickness 命名
  标度非物理米制；散射（volume scattering/
  anisotropy）未做，只有吸收。envAtlas/area
  LTC 仍 blocked（probe/light 线面）；真显卡
  未验（SwiftShader 软件 Vulkan）。

## multi-layer refraction 真执行（嵌套 shell+core，854×480 SwiftShader）

二选一诊断：scene G-buffer SSS feed 依赖跨线
G-buffer（volume/deferred 面），本线自洽可深做的是
multi-layer refraction——攻掉残余一项，不再
blocked。（上一节 thin glass/BSSRDF 已落地，
commit 6ad5b28，本节不重复。）bob traced 仍唯一
验收；帧只进 `build/`，不进 preview/台账。
welcome 五比值未动、未靠 gain 追（见下）。

- 新模块 `src/multilayer.rt`（756 行）：嵌套双壳
  ——外椭球 shell（layer1）包 0.72 缩放内椭球
  core（layer2）。主光线 Snell 逐界面折射：
  air→L1 前表面、位移后位置的 L1→L2 内前表面、
  L2→L1 core 背面、L1→air shell 背面（背面与
  前面局部平行，薄壳 canopy 非实心球：出射方向
  近入射、横向位移累积）；边缘光线错过 core 时
  只遇 2 界面（interfaces mean 3.123，2/4 混合
  真几何）。界面权重 exact Fresnel（非 Schlick），
  TIR 时 F=1、透射分支恰 0。
- 能量：界面链非相干多次反射级数（packet 在
  界面间弹跳、每次穿越乘该层 Beer-Lambert 衰减、
  前出累 R、后出累 T），逐通道
  **R+T+absorbed+trapped=1** 构造守恒；trapped
  为弹跳上限后残余包权重，如实登记不静默丢。
  反向 Fresnel 复用主光线 F（平行界面互易精确；
  弯曲嵌套下为标注的非相干链近似）。
- roughness 摊开：每界面锥散布按剩余路径
  quadrature 求和（独立方差相加）得透射 sigma；
  反射 sigma 混外界面锥 + 内反射份额。BTDF 背光
  峰对准主光线出射方向（互易）、GGX 形、权重
  stack T 亮度（已含界面 Fresnel+体积吸收）/NoV、
  roughness 双层 quadrature。
- 接通：`GlassParams.stack`，car 为 count=0 关
  机制；证据配置 `car_glass_multilayer`（shell
  1.5/0.05、core 1.9/0.12 + 青体积
  (0.55,0.85,0.75)/0.6/0.4，非 car GLB 值如实
  标注）、`_rough`（双层 0.25）、`_tir`（空心
  core IOR 1.0，边缘带真 TIR）、`_off` 负向探针。
  GLSL 镜像（`transmission_glsl.rt` 自
  transmission.rt 按语义拆分保 1000 行上限，
  API 再导出不变）：uniform 8→12 vec4
  （128→192B，layout 逐项断言），bounce 级数
  展开镜像 CPU 同序。

### 量化（2027-01-01 本机 SwiftShader 软件 Vulkan，非真 GPU）

- readback vs CPU（409920px/配置，854×480）：
  car 0.3685B（与改前逐字一致）、multilayer
  **0.3673**、multilayer_off 0.3685、rough
  **0.3670**、tir **0.3672**、重跑 0.3685，max
  全 1B、bad 0；multilayer_off 与 car 逐字节
  一致（关机制 bit-identical，CPU+GPU 双证）、
  重跑字节一致；坏 ICD BLOCKED exit 3、无帧。
  fragment SPIR-V 5832→10145 词。产物
  `build/eevee-material-transmission-multilayer
  {,-off,-rough,-tir}.ppm`（各 1229775B，不进仓）。
- 能量审计（canopy 均值）：multilayer
  **R 0.1678 / T 0.7697 / absorbed 0.0623 /
  trapped 0.000001**（和 0.999896，f32 累加
  135k px 误差；逐光线审计 selftest 精确
  1e-6）；中心四界面 R/T 与独立 adding 公式
  递归对拍 1e-4 内，单层 stack 恰等于 thin
  slab R/T。空心 core：R 0.3680 / T 0.6319 /
  absorbed 0，**TIR 像素占比 0.1822**（边缘带
  真全反射、T 恰 0，中心透射），flint core
  TIR 占比恰 0。
- 折射/磨砂：multilayer 平均 offset 12.21px
  （car 单层 12.54px，嵌套弯折不同路）、canopy
  内均亮 0.1407（car 0.1370）；sigma_t 均值
  0.0135→rough **0.0428**，透射亮度 std
  **0.0966→0.0681**（−29% 双界面磨砂），透射
  均亮 0.1240→0.1271（能量守恒非压暗）。
- crate selftest 101→**110**（multilayer +8：
  off/IOR1 恒等、中心 adding 对拍、单层=thin
  slab、边缘错 core/中部穿 core、空心 TIR 带、
  吸收审计、roughness quadrature、审计扫掠；
  transmission +1）；CPU probe（98）/
  transmission_probe / gpu_probe 全绿。welcome
  五比值复测不变 body 0.879 / floor 1.127 /
  backdrop 1.072 / logo 0.959 / softbox 0.899
  （display shape 属 core 线，未靠 gain 追）。

### 残余（loud 登记，不假修）

- scene G-buffer SSS feed 仍 blocked（跨线
  G-buffer 面，本轮二选一未选）；envAtlas/area
  LTC 仍 blocked（probe/light 线面）。
- 嵌套几何是 screen-space 薄壳模型：背面局部
  平行、thickness 命名标度非物理米制、canopy
  合成椭球；非相干级数不含相干薄膜干涉
  （iridescence 未做）、偏振只取非偏振平均；
  反向 Fresnel 复用主光线 F 为标注近似。
  粗糙 gather 仍固定 5×5 核（sigma 大时截断
  ±2sigma），非真 mip 链。真显卡未验
  （SwiftShader 软件 Vulkan）。

## LUT 纹理绑定真执行（const array → binding-2 纹理，SwiftShader）

上一节 LUT（commit d003226：sheen/clearcoat 方向
albedo 表再生 + sheen 能量归一化）登记的残余
「LUT texture binding not done (const array)」本节
攻掉。bob traced 仍唯一验收；帧只进 `build/`，
不进 preview/台账；bloom/reflect 未动。

- 形态：单张 17×9 RGBA8 纹理（612B，binding 2），
  texel (i,j) = mu 节点 i × roughness 节点 j，
  双表同 texel：R,G = sheen E/18（最大节点
  17.490427<18）、B,A = clearcoat E（≤0.973），
  各为 16-bit 定点字节对。16-bit 而非 8-bit 通道：
  sheen 量化步 18/65535=2.7e-4（8-bit 为 0.07，
  在 E≈1 归一化边缘是 7% 误差）。shader
  texelFetch 四邻节点 + sqrt 坐标手工双线性
  （与 CPU `sample_lut` 同权重），不用硬件 linear
  过滤（会分别插值 hi/lo 字节、破坏进位）。
  解码 value=scale·(256·hi+lo)/65535。
- 接通：`lut.rt` 新增 `lut_texture_texels` /
  `lut_texture_sample`（CPU 镜像，selftest 扫掠
  对拍 CPU 表）/`lut_glsl` 改发 binding-2 sampler
  + texelFetch 采样（const 表全删，负向探针钉住
  `SHEEN_LUT[` 不得回潮）；`gradient_gpu.rt` 新增
  `upload_lut_texture`（复用 staging copy 路径）+
  `create_material_descriptor`（binding 0 uniform /
  1 gradient / 2 LUT 三处共用一构造点）；ball /
  frame / HDR 三 fragment 全走纹理。
- 量化（2027-01-01 本机 SwiftShader 软件 Vulkan，
  非真 GPU）：SPIR-V fragment **14939→6812 词
  （−54%）**、frame **19140→10705**、HDR frame
  **19056→10621**（const array 动态索引成本消除；
  gpu_probe 设词数上限 8000/12000/12000 钉住回潮）。
  纹理采样对 CPU 表扫掠最大差 sheen
  **0.000123** / coat **0.0000075**（量化界内）。
  GPU readback vs CPU mirror 均值误差与改前基本
  一致（lambert 0.2483、welcome body 0.3189、
  floor 0.3194、frame 0.3284B，max 1B，bad 0）；
  welcome 五比值不变 body 0.879 / floor 1.127 /
  backdrop 1.072 / softbox 0.899 / logo 0.959
  （未靠 gain 追）。selftest lib 117→**118**、
  main 105→**106**；CPU probe / gpu_probe 全绿；
  负向探针：mu<0/rough>1 边缘饱和与 CPU 一致、
  GLSL 无 const 表、坏 ICD BLOCKED exit 3 无帧。

### 残余（loud 登记，不假修）

- envAtlas 真采样 / base env probe integration
  仍 blocked（probe 线面；本线 base env 仍为标注
  的 rim heuristic，sheen/coat 层为 LUT 精确
  uniform-env 响应）；area LTC 仍 blocked
  （light 线面）；scene G-buffer SSS feed 仍
  blocked（跨线）。
- LUT 纹理为 RGBA8 16-bit 定点打包而非
  R16G16 float 纹理（避开 float linear 过滤
  能力依赖）；量化误差已量化登记（上），
  真显卡未验（SwiftShader 软件 Vulkan）。

## base env probe integration 真执行（rim heuristic → 方向积分，SwiftShader）

上一节残余「base env 仍为标注的 rim heuristic」本节攻掉
（二选一选此项；transmission LUT 真执行未选，登记残余）。
旧式 `(base*(1-m)+F0*0.4)*(0.35+0.65 NoV)` 发明 0.4
specular 份额 + 线性 rim 衰减，掠射 env 反射比正入射还
低，与 Fresnel 相反。bob traced 仍唯一验收；帧只进
`build/`；bloom/reflect 未动。基线先复现：welcome 五比值
body 0.879 / floor 1.127 / backdrop 1.072 / softbox
0.899 / logo 0.959（gpu_probe，改前全绿）。

- 形态（新 `env.rt`，CPU/GLSL 同式）：均匀 env 辐射
  Le 下出射 = Le·E(NoV)，E 为已执行 base BxDF 的方向
  albedo：`E = base*(1-m)*D + F0*A + ceiling*B`。
  specular split-sum A/B 表（F=F0(1-q)+ceiling·q，
  q=(1-V.H)^5）由分层半向量求积自再生（与 clearcoat
  同估计器；交叉验证 0.04A+B 逐节点复现
  CLEARCOAT_LUT，因 coat 即 F0=0.04/ceiling=1 的此
  lobe），骑 binding-2 LUT 纹理扩至 17×18（rows
  9..17，16-bit 定点对，1224B）。diffuse D：Lambert
  (1-F(NoL))(1-F(NoV)) 乘积闭式积分
  (1-F(NoV))(1-F0-(ceiling-F0)/21)（selftest 独立求积
  对拍）；Oren-Nayar（diffuse_roughness>0）12 strata
  mu 求积 + phi 积分解析（饱和 cos_phi 均值 1/pi，
  12 strata 对 96 误差 ≤0.0023）。四处替换：
  ball/mirror CPU、glsl/frame GLSL；sheen/coat 嵌套
  形式保留（残余登记）。
- 量化（2027-01-01 本机 SwiftShader 软件 Vulkan，非真
  GPU）：白电介质 E 正入射 **0.918**、掠射（NoV
  0.05）**0.660**，黑 base 掠射 **0.462**（旧 rim 式
  0.006）；ball centre 0.339→0.336、edge
  0.216→0.246（真 Fresnel rim 变亮，centre/edge 钉
  1.5→1.05 如实改）、disc mean 0.282→0.297、峰不变
  22.87。overshoot baseline 臂（env 开）floor disc
  0.170→0.220、body 0.440→0.457，specular_off disc
  保留份额 floor 0.776/body 1.003（旧 >0.9 钉改 0.7，
  env specular rim 份额被 specular_off 一并移除）；
  calibrated/live 臂逐字不变（live env 校准为 0），
  welcome 五比值不变 0.879/1.127/1.072/0.899/0.959，
  未靠 gain 追。GPU readback vs CPU mirror：lambert
  0.2464B、oren_nayar 0.2509B、frame 0.3284B，max
  1B、bad 0。SPIR-V fragment 6812→**8471** 词、frame
  10705→**12334**、HDR 10621→**12250**（env GLSL
  本体成本；gpu_probe cap 8000/12000/12000→
  9000/13000/13000，仍远低于 const-array
  14939/19140 与 19k abort）。selftest lib
  118→**125**、main 106→**113**（env +7：A/B 再生+
  被动+镜像、0.04A+B=coat 扫掠、diffuse 闭式对拍、
  ON 极限/收敛/掠射、白 E 被动+掠射升+金属精确、
  饱和探针、GLSL 双 fragment 有 base_env_albedo 且
  无 rim 式/无反斜杠残留）；CPU probe（57 检查）/
  gpu_probe 全绿；负向探针：mu<0/rough>1 饱和、
  坏 ICD BLOCKED exit 3 无帧。

### 残余（loud 登记，不假修）

- 本节是**均匀 env** 探针积分；方向性 envAtlas 真采样
  （非恒定探针辐射、roughness 预过滤 atlas）仍 blocked
  （probe 线面）；area LTC 仍 blocked（light 线面）；
  scene G-buffer SSS feed 仍 blocked（跨线）；
  transmission LUT 真执行本轮二选一未选，登记待做。
- sheen/coat env 耦合仍为嵌套近似（仅 share(NoV)
  衰减），全耦合层积分未宣称；live welcome env_color
  校准为 0（既有校准决定），env 积分在 ball/baseline/
  env 臂与 GPU mirror 上实证，未擅自重开 env 追比值。
  真显卡未验（SwiftShader 软件 Vulkan）。

## transmission multiscatter recovery 真执行（masking deficit 回收，SwiftShader）

上一节（9b43f67）残余「single-scatter masking deficit
kept not renormalized」本节攻掉。诊断：单散射 R+T 在
高粗糙远低于 1（ior 1.5、rough 1、mu 0.25 为 0.687，
半球平均 0.790；rough 0.45 掠射 car 配置 0.916），
deficit 是 masking——光线在微面之间再撞而非逸出；
无吸收电介质里这份能量不丢失、弹到从一侧逸出为止，
保留 deficit 使粗糙玻璃 env 份额系统性暗至 31%。
比例重归一 (R,T)/(R+T) 否决：回收分流被迫跟随本地
单散射比（正入射 rough 1 时 98.6% 回收进透射，
而 masked 光线以更斜角度再撞、Fresnel 更高）。
bob traced 仍唯一验收；帧只进 `build/`。

- 形态（新 `multiscatter.rt`，Kulla-Conty 2017 能量
  补偿双通道推广，GPL 一行不抄）：D(mu)=max(0,1-R-T)
  以半球平均逸出份额分流 sr=R_avg/(R_avg+T_avg)
  （几何级数：再撞尝试以 R_avg/T_avg 逸出或再被
  masking），总量恰为 1、半球平均总量 =
  avg + D_avg·split、smooth/ior1 回收恰为 0 位不变。
  R_avg/T_avg 表（4 ior × 9 rough）自 R/T 节点
  Simpson 积分（u=sqrt(mu)，E(u²)·4u³）再生，
  selftest 全 36 对重导；骑 binding-2 纹理扩至
  17×40（rows 36+k 为 avg 行）。回收份额走宽 lobe：
  glass shade CPU+GLSL 以 roughness-1 sigma 采样
  回收份额、单散射份额保持自身 sigma，thin/stack
  rec=0 位不变。
- 量化（2027-01-01 本机 SwiftShader 软件 Vulkan，
  非真 GPU）：基线先复现（frag 11086w、car inside
  lum 0.1383、rough graze R 0.2339/T 0.6823）。
  rough 1 mu 0.25 回收 **0.3129**，总量
  R **0.0466**/T **0.9534**（sr 0.026，非比例式
  0.056）；rough 0.45 掠射总量 R 0.2394/T 0.7606
  （单散射 0.916→1.0）；car（rough 0.05）inside
  lum 0.1383 不变（deficit 极小），thin 0.1524 /
  multilayer 0.1407 位不变；frag 11086→**12181w**；
  selftest lib 130→**136**、main 118→**124**
  （avg 再生、总量=1 扫掠、smooth/ior1/clamp 负向、
  回收量级+KC 分流、半球一致性、纹理镜像+GLSL）；
  CPU probe / transmission_probe 全绿，13 配置
  readback mean ≤0.3681、max 1、bad 0；负向探针
  坏 ICD BLOCKED exit 3、帧 mtime 不变。

### 残余（loud 登记，不假修）

- 分流比是半球平均假设，不是 Heitz heightfield
  随机游走真值；直接 GGX/BTDF lobe 仍单散射
  （仅 env/backdrop 权重回收）；volume 吸收对回收
  透射份额只施加一次、非逐弹；ior 仍 clamp [1,2]
  不外推。
- 方向性 envAtlas/LTC/G-buffer SSS 仍 blocked
  （他线面）；真显卡未验（SwiftShader 软件 Vulkan）。

## base diffuse 界面衰减 E 形（point-F → E(mu)，SwiftShader）

上一 material 节（18f5b15 clearcoat E 衰减）残余
「base diffuse/specular interface still point-F
product」本节攻掉。诊断：diffuse 坐在 base specular
界面之下，进出透射份额应是界面方向反照率
E(mu)=F0*A+ceiling*B（env.rt split-sum 已执行），
不是光滑点 Fresnel F(mu)——masking 摊开粗糙瓣，
roughness 1 / mu 0.05 界面只回 E=0.0650 而
F=0.7828，旧 F 乘积每侧衰减 0.217，粗糙白
diffuse 掠射方向反照率被饿到 ~0.26（能量沉洞，
specular 瓣从未返还；clearcoat 缺陷的 base 层
孪生）。bob traced 仍唯一验收；帧只进 `build/`，
不进 preview/台账。GPL 一行不抄。

- 形态（`env.rt` 单一数据源，CPU/GLSL 同式）：
  `specular_albedo` / `specular_albedo_avg`
  （半球平均 2∫E·mu dmu，32 strata 中点求积，
  光滑极限 F0+(ceiling-F0)/21）/
  `base_diffuse_attenuation` =
  (1-E(NoL))(1-E(NoV)) 逐通道（对称保互易，
  specular=0 恰 1，光滑跟踪旧 F 乘积）。
  四面接通：bxdf eval、mirror ON 路径、glsl +
  frame eval_surface；env diffuse 因子同步
  D=(1-E(NoV))(1-E_avg)（Lambert）与 ON 求积
  (1-E(NoL)) 形，`diffuse_env_factor` 新增
  specular roughness 参数。sheen/coat 嵌套不变。
- 量化（2027-01-01 本机 SwiftShader 软件 Vulkan，
  非真 GPU；基线先复现 probe 全绿、white
  diffuse 能量 0.9166）：rough1 白电介质方向
  反照率 rim **0.9821** / head **0.9813**
  （旧 rim ~0.26 估计），att(0.05,0.05,rough1)
  **0.8743** vs F 乘积 0.0472；base rough0.6
  rim 0.3416→**0.9580**，rough coat over white
  rim 0.3769→**0.9422**（coat 现略低于 base，
  物理界，lut/probe 门改被动+近 base）；white
  diffuse head 能量 0.9166→0.9394，env 白
  head 0.9177→0.9251 / graze（rough0.25）
  0.6603→**0.9580**，black graze 0.4617 不变；
  ball centre 0.3362→0.3374、edge
  0.2460→0.2523、峰 22.87 不变。welcome 五比值
  body 0.879→**0.890**、floor 1.127→**1.128**、
  backdrop 1.072 / logo 0.959 / softbox 0.899
  不变（未靠 gain 追，pin 全过）；overshoot
  before 口径随 baseline env 臂变亮 body
  1.347 / floor 2.287，after 同上。bloom 门
  不变（HDR glow bright 68064，raw_peak 869.3）。
- 验证：selftest main 125→**126**（env +1：
  E 衰减 rim/smooth/zero/互易/光滑闭式极限；
  diffuse 因子对独立 400-strata 求积、GLSL
  base_diffuse_attenuation 在场 + env_schlick
  不回潮负向探针）；CPU probe / gpu_probe 全绿
  （frame vs contact 最大差 0B、HDR mirror mean
  0.000044、highlight 峰保留）；坏 ICD BLOCKED
  exit 3、帧 mtime 不变。

### 残余（loud 登记，不假修）

- masked 份额 D=1-A-B 计作透射：真反射份额
  E+D*sr，过透射 ≤D*sr（同 clearcoat 残余界），
  待 frame LUT 带 transmission T 行才分流；
  直接 GGX 瓣仍单散射（multiscatter 回收只在
  transmission env 权重）。
- 方向性 envAtlas/LTC/G-buffer SSS 仍 blocked
  （他线面）；sheen/coat env 耦合仍嵌套近似；
  真显卡未验（SwiftShader 软件 Vulkan）。

## base multiscatter split + diffuse coupling（masked 分流，SwiftShader）

上一节残余「masked 份额 D 计作透射、直接 GGX 瓣单散射」
本节攻掉。诊断：界面可精确分解 E+T+D=1，E=F0·A+ceiling·B
（单散射反射）、T=(1-F0)·A+(1-ceiling)·B（单散射透射）、
D=1-A-B（masked）；旧 (1-E) 乘积把 D 全计透射（每侧过透射
D·sr），且 specular 瓣从未回收 D——rough 黑基底 head 单散射
E=0.0123、白金属 rough1 head 远低于炉温 1。bob traced 仍
唯一验收；帧只进 `build/`，不进 preview/台账。GPL 不抄。

- 形态（`env.rt` 单一数据源，GLSL twin 拆 `env_glsl.rt`
  保 1000 行上限，avg 共享形防 SPIR-V 膨胀）：masked 以
  半球平均逸出份额分流 sr=E_avg/(A_avg+B_avg)、st=1-sr
  （A_avg/B_avg 9 节点表，selftest 全节点再生；两出口
  Kulla-Conty 结构同 multiscatter.rt）。总量
  E_total=E+D·sr、T_total=T+D·st 恰和 1；diffuse 衰减
  T_total(NoL)·T_total(NoV)；直接 multiscatter 瓣
  f_ms=D(NoL)·D(NoV)/(π·D_avg)·sr（互易、积分 D(NoL)·sr）；
  env specular=E_total、env diffuse=T_total·st；界面/基底
  互反射耦合 1/(1-ρ_eff·sr)（白叠层恰 1、黑恰 1 因子）。
  四面接通 bxdf/mirror/glsl/frame。smooth（D=0）、
  specular=0（sr=0、T_total=1）、白金属（sr=1、E_total=1）
  皆精确极限。
- 量化（2027-01-02 本机 SwiftShader 软件 Vulkan，非真
  GPU；基线先复现 selftest 126、probe 全绿）：sr(r1)=
  **0.0465**、D_avg(r1)=0.5905、E_total/T_total head r1
  **0.0446/0.9554**（单散射 E 0.0123，回收 3.6×）；黑
  rough head albedo 0.0446 与 E_total 一致；白金属 r1
  head **1.0002**、r0.5 0.916→**1.0154**（解析 1，求积
  slack 门 1.02）；白 diffuse albedo 0.9394→**1.0003**，
  rough 白 rim/head 0.9821/0.9813→**0.9999/1.0002**，
  env 白 head/graze 0.9251/0.9580→**1.0000/1.0000**，
  黑 graze env 0.4617→0.4711；coat rough rim/head
  0.9422/0.9402→0.9771/0.9821（base 0.9580→0.9961）；
  ball centre/edge/disc 0.3374/0.2523/0.3009→
  0.3485/0.2590/0.3094；welcome 五比值 body
  0.890→**0.903**、floor 1.128→1.131、backdrop 1.072、
  softbox 0.899、logo 0.959→0.960（pin 全过，未靠 gain
  追）；overshoot body baseline disc 0.4594→0.4642、
  floor 0.2200→0.2202。
- 验证：selftest main 126→**127**（分流总量扫掠、表再生、
  白金属/specular0/smooth 负向、瓣互易+积分、GLSL avg
  形在场）；CPU probe 全绿（66 ok）；gpu_probe 全绿
  （79 ok，readback mean_err ≤0.5823、bad 0，SPIR-V
  frag 10065/frame 13888/hdr 13804，cap 按实测上调
  11000/15000/15000 仍低于 const-array 与 19k abort）；
  坏 ICD BLOCKED exit 3、帧 mtime 不变。

### 残余（loud 登记，不假修）

- sr 是半球平均逸出假设，不是 Heitz heightfield 随机
  游走；耦合把界面下表面平均反射等同 sr（约化模型，
  非内反射 TIR 真值）。
- clearcoat/sheen 层仍 E 形衰减（masked 计透射，界
  D·sr），其 multiscatter 瓣未落；sheen/coat env 耦合
  仍嵌套近似。
- 方向性 envAtlas/LTC/G-buffer SSS 仍 blocked
  （他线面）；真显卡未验（SwiftShader 软件 Vulkan）。

## clearcoat masked split（E_total + ms 瓣，SwiftShader）

上一节残余「clearcoat/sheen 层仍 E 形衰减、multiscatter
瓣未落」本节攻 clearcoat（sheen 仍残余）。诊断：coat 是
电介质 GGX 界面（F0=0.04、ceiling=1），却保留 E_ss 形
衰减 (1-w·E_ss) 与单散射直射瓣，masked 份额 D 全计透射、
从不反射。coat roughness 1、mu 0.25：E_ss=0.0343、
D=0.403、sr=0.0465，每侧过透射 D·sr=0.0187
（1-E_ss=0.9657 vs 真 T_total=0.9469），直射 coat 反照率
只积分到 E_ss 而非 E_total=0.0531（1.55×）；正入射粗糙
coat E_ss=0.0123、E_total=0.0446。bob traced 仍唯一
验收；帧只进 `build/`，不进 preview/台账。GPL 不抄。

- 形态（新 `coat.rt`，env.rt E+T+D 分解在 coat 界面
  复用）：E_total=E_ss+D·sr、T_total=T_ss+D·st、和恰 1；
  直射衰减 (1-w·E_total(NoL))(1-w·E_total(NoV))
  （恒等 ((1-w)+w·T_total)/侧）；直射瓣加
  clearcoat_ms_lobe=ggx_ms_brdf@coat roughness，积分
  D(NoV)·sr；env 嵌套份额 w·E_total（下层因子
  1-w·E_total 自动正确）。四面接通 bxdf/mirror CPU、
  glsl/frame GLSL、ball/mirror/glsl/frame env 嵌套；
  lut 旧 clearcoat_attenuation 双面删除防回潮。
  smooth（D=0）、w=0 精确旧形。
- 量化（2027-01-02 本机 SwiftShader 软件 Vulkan，非真
  GPU；基线先复现 probe 全绿、coat rim 0.9771）：
  E_total(0.25,1)=**0.0531** vs E_ss 0.0343、
  E_total(1,1)=**0.0446**、ms 瓣 (0.25,0.25,1)=0.0041、
  smooth 瓣恰 0；粗糙 coat 白底方向反照率 rim
  0.9771→**0.9526**、head 0.9821→**0.9562**（如实
  下降：旧值靠过透射补偿缺失的 coat/下层互反射，
  见残余；base rim 0.9961 不变）；ball centre/edge
  0.3485/0.2590 不变，welcome 五比值
  0.903/1.131/1.072/0.899/0.960 不变（coat rough
  0.1、D 小，未靠 gain 追），overshoot body/floor
  disc 0.4642/0.2202 不变。
- 验证：selftest main 129→**132**（coat +3：总量扫掠
  +量级+smooth 旧形、衰减 w0/饱和/互易/旧形差+
  瓣 Simpson 积分=E_total-E_ss、GLSL total 面在场+
  旧 E 形函数不存在负向探针）；CPU probe 68 ok 全绿；
  gpu_probe 81 ok 全绿（readback mean_err ≤0.5823、
  bad 0，SPIR-V frag 10065→**10304**、frame
  13888→**14117**、hdr 13804→**14033**，coat GLSL
  本体成本，cap 内）；坏 ICD 直跑二进制在 CPU 阶段
  超时（并发负载）、帧 mtime 不变，未冒称 BLOCKED。

### 残余（loud 登记，不假修）

- coat/下层互反射耦合未建模（下层回光在 coat 内表面
  的半球平均反射含 TIR、远大于外部 sr，不拿 sr 冒充）：
  粗糙 coat 白底反照率 0.953/0.956 低于炉温 1，
  这是下一节候选；env 嵌套仍 share 形近似。
- sheen 层仍 E 形衰减、其 multiscatter 瓣未落；
  sr 是半球平均逸出假设，非 Heitz 随机游走。
- 方向性 envAtlas/LTC/G-buffer SSS 仍 blocked
  （他线面）；thin/stack 直射瓣仍精确形（ea96ab73
  direct BTDF ms 已落）；真显卡未验（SwiftShader
  软件 Vulkan）。

## clearcoat underside return series（coat/diffuse 互反射，SwiftShader）

上一节残余「coat/下层互反射耦合未建模、粗糙 coat 白底
反照率 0.953/0.956 低于炉温」本节攻掉（sheen underside
series 已落 sheen.rt，coat 是其界面孪生）。诊断：直射
衰减 (1-w·E_total(NoL))(1-w·E_total(NoV)) 之下，白
diffuse（specular 0）+ 全 coat 方向反照率积分 =
E_total(mu_v)+(1-E_total(mu_v))(1-sr)，因 E_total 的
半球平均恰为 sr（E_avg=sr·(A_avg+B_avg) 且
A_avg+B_avg+D_avg=1）；rough 1 正入射 0.956 量级
（实测 rough coat over white rim 0.9526/head 0.9562，
含 base specular），而同栈 env 嵌套 share 形炉温恰 1
——两路能量差 ~4.4%，白/白栈无吸收，diffuse 光在 coat
下表面被散回的份额被丢弃。bob traced 仍唯一验收；
帧只进 `build/`，不进 preview/台账。GPL 一行不抄。

- 形态（`coat.rt`）：`clearcoat_sr(roughness)` =
  interface_ms_avg 在 F0=0.04/ceiling=1 的逸出分流
  （smooth 0.0864、rough 1 0.0465，外角测度下的有效
  下表面回光份额，非内 Fresnel 半球平均，不冒充）；
  `clearcoat_coupling(rho_eff,w,rough)` =
  1/(1-rho_eff·w·sr) 逐通道几何级数，只挂 coat 下
  diffuse 瓣，四面接通 bxdf eval / mirror ON 路径 /
  glsl / frame GLSL（lut_glsl 拼接 clearcoat_coupling
  twin，w=0 早退恰 1）。白 rho=w=1 diffuse 积分
  (1-sr)/(1-sr)=1，栈反照率恰 1；w=0/rho=0 恰 1。
- 量化（2027-01-02 本机 SwiftShader 软件 Vulkan，非真
  GPU；基线先复现 selftest 137、probe 全绿、coat
  rough 0.9526/0.9562）：sr 0.086425/0.046536、白
  coupling rough1 **1.048808**；白/白炉温 head rough1
  **1.000112**、rough0.25 **1.000078**（smooth 窄瓣
  方向求积漏采，解析恒等式 E+(1-E)(1-sr)·coupling=1
  钉住）；rough coat over white rim 0.9526→**0.9892**、
  head 0.9562→**0.9988**（残差为 base specular 瓣无
  回光级数，见残余）；ball centre 0.3558→0.3628、
  disc 0.3142→0.3187；welcome 五比值 body
  0.903→**0.911**（向 bob 靠，body coat 0.6/rough
  0.1 的 diffuse 回光，未靠 gain 追）、floor 1.131 /
  backdrop 1.072 / softbox_l 0.899 / logo 0.960 不变，
  pin 全过。SPIR-V frag 11059 / frame 14825 / hdr
  14741（coat coupling GLSL 本体，frag cap
  11000→11500 按实测，仍低于 const-array 与 19k
  abort）。
- 验证：selftest 137→**139**（coat +2：sr pin/单调/
  coupling 恒等/饱和/通道序，白/灰闭式/黑=E_total
  炉温 oracle + smooth 解析恒等，GLSL
  clearcoat_coupling 在场）；CPU probe 72 ok 全绿；
  gpu_probe 81 ok 全绿，readback bad_pixels 0（welcome body
  mean_err 0.3200、floor 0.3188，max 1）；坏 ICD
  直跑二进制超时（并发负载）、帧 mtime 不变，未冒称
  BLOCKED。关通道负向：w=0/rho=0 coupling 恰 1
  （coat_off 臂 disc 不变），能量守恒白炉如上。

### 残余（loud 登记，不假修）

- coat 下 specular/sheen 瓣无回光级数（出射非
  diffuse）：白电介质栈仍差一个 specular 份额到炉温
  （rough coat rim 0.989/head 0.999 即此界）。
- sr 是半球平均逸出假设，非 Heitz heightfield 随机
  游走；env 嵌套 rho<1 仍 share 形非级数形。
- 方向性 envAtlas/LTC/G-buffer SSS 仍 blocked
  （他线面）；真显卡未验（SwiftShader 软件 Vulkan）。

## diffuse stack coupling 合并（two-flux layer combine，SwiftShader）

上一节后登记残余「diffuse coupling separable ~0.005、
both-layers 炉温 +0.0121」（underside.rt）本节攻掉。
诊断：直射 diffuse 乘三独立耦合
1/(1-ρ·sr_base)·1/(1-ρ·s_sheen)·1/(1-ρ·s_coat)，但
diffuse 通量对单一合并层栈反射率循环——上层返回通量
须再穿下层，乘积形重复计层间反弹，ρ=1 时多读
1/((1-sr_b·s_s)(1-R1·s_c))。白 r0.35 双层（sheen
rough1 s_s=0.2418、coat rough1 s_c=0.0465）乘积
1.4893 vs 合并 1.4444（比 1.031），直射炉温 mu0.1
细网格 1.0121 vs env nesting 恰 1。bob traced 仍唯一
验收；帧只进 `build/`，不进 preview/台账。GPL/BSL
一行不抄。

- 形态（`nesting.rt` stack_diffuse_coupling + GLSL
  twin）：层自下而上 two-flux 合并
  R=a+(1-a)²b/(1-ab)（T=1-R），耦合 1/(1-ρ·R_stack)；
  四面接通 bxdf/mirror CPU、glsl/frame GLSL（传已算
  ms_avg）。单层/无层精确退化旧因子，ρ=0/metallic=1
  恰 1。旧 per-layer GLSL coupling 定义删除（无消费者，
  SPIR-V 瘦身）；CPU sheen/clearcoat_coupling 保留导出
  供 hb_eevee_core compose（其乘积形为跨线残余登记，
  本线不碰他 crate）。
- 量化（2027-01-02 本机 SwiftShader 软件 Vulkan，非真
  GPU；基线先复现 probe 全绿、both01 1.0121）：白双层
  炉温 mu0.1 **1.0121→1.0020**、mu0.25 0.9942；sheen
  单层 mu0.1 1.0022→0.9961、coat 单层 0.9966→0.9944
  （略 under，残差见下）；ball disc mean lum
  0.317138→0.315980；bloom glow bright 68064 不变
  非零。SPIR-V frag 16839→16931、frame 20524→20606、
  hdr 20440→20522（cap 17500/21000/21000 内；中间形
  frame 21099 超 cap，删死 GLSL + 传 ms_avg 后落回）。
- 验证：selftest main 148→**150**（stack +2：恒等/
  单层退化/黑金属恰 1/乘积比 pin，two-flux 400 sweep
  通量游走 oracle ρ=0.3/0.7/1.0 对闭式；GLSL 负向
  per-layer coupling 调用与定义皆 gone）；CPU probe
  78 ok 全绿（新增 stack 检查、both01 上界收紧 1.01）；
  gpu_probe 81 ok 全绿，readback bad_pixels 全 0；
  transmission_probe 全绿；坏 ICD BLOCKED exit 3
  无帧无 CPU fallback。

### 残余（loud 登记，不假修）

- 单层炉温略 under（sheen 0.996/coat 0.994）：
  specular/sheen return lobe 的 separable avg 与
  sheen-lobe-under-coat mirror 形、sheen-return-under-
  coat / coat-return re-entry 二阶 cross terms 未执行。
- hb_eevee_core compose 仍乘积形 coupling（跨线，
  待 line1 同步合并形）；sr/s 仍半球平均份额，非
  Heitz/fiber walk。
- 方向性 envAtlas/LTC/G-buffer SSS 仍 blocked
  （他线面）；真显卡未验（SwiftShader 软件 Vulkan）。

## core compose coupling two-flux 同步（SwiftShader）

上一节残余「hb_eevee_core compose 仍乘积形 coupling
（跨线，待 line1 同步合并形）」本节攻掉（线2 执行，
compose 直射/间接两面）。诊断：compose diffuse 乘
clearcoat_coupling × diffuse_coupling 两独立因子，
与材料侧三层乘积同一缺陷的两层版——上层返回通量须
再穿下层，乘积形重复计层间反弹，白 ρ=1 多读
1/(1-a·b)（a=base sr、b=w·sr_coat）。welcome body
（ρ_R=0.94、base rough 0.35 a=0.071081、coat
0.6×sr(0.1) b=0.051336）：乘积 1.125932 vs 合并
1.121840，比 1.003648，即 body diffuse R 通道此前
高估 0.36%（G/B 更小）；白比 1/(1-ab)=1.003662。
bob traced 仍唯一验收；帧只进 `build/`，不进
preview/台账。GPL/BSL 一行不抄。

- 形态（`nesting.rt` stack_coupling_shares +
  lib 导出）：显式 shares 两层合并
  R=layer_combine(lower,upper)、耦合 1/(1-ρR)；
  stack_diffuse_coupling 改经此面（算式等价，
  stack_coup_white_both 1.444428 不变、both01
  炉温 1.002011 不变、ball disc 0.315980 不变）。
  compose_lighting/compose_indirect 改价此面：
  diffuse_fresnel_mode 0 传 lower=0、coat w=0 传
  upper=0，均精确退化旧单因子；双关恰 1。
- 量化（2027-01-02 本机 SwiftShader 软件 Vulkan，
  非真 GPU；基线先复现 selftest 150、probe 78 ok、
  bloom glow 68064）：body R 合并 **1.121840** vs
  乘积 1.125932（**-0.36%** diffuse R）；白炉
  (1-R)·coupling=1 精确。bloom glow bright
  **68064 不变非零**，welcome 五比值 body 0.921 /
  floor 1.131 / backdrop 1.072 / softbox_l 0.899 /
  logo 0.960 不变（材料面未动）。
- 验证：selftest main 150→**151**（shares +1：
  双侧零 share 精确退化 clearcoat/diffuse 单因子、
  黑恰 1、白炉恒等、乘积比=1/(1-ab) pin、body
  三通道合并<乘积）；CPU probe 78→**79 ok**（新增
  shares 检查，OCaml 独立闭式对拍 combined）；
  gpu_probe **81 ok** 全绿，readback bad 0。
  compose 整帧执行被他线 WIP 挡住未冒称：core
  probe compose bodies 编译仅 1 error
  （post thickness_far 未落、compose_volume_post
  调用点未适配，line1 s41 已登记同一 blocker），
  本节两文件无 error；compose 帧 delta 与
  bloom/reflect 帧门待 post 落地后复测。

### 残余（loud 登记，不假修）

- shade_pixel（welcome_shade，Schlick 常数、无材料
  依赖）仍乘积形 coupling（a=b=w·0.085 量级，
  白多读约 0.4%）：该文件为 line1 活跃面，本节
  未碰，待其同步或线2 下节。
- 单层炉温略 under（sheen 0.996/coat 0.994）与
  sheen-lobe-under-coat mirror 形、二阶 cross
  terms 未执行（上节残余不变）。
- compose 帧级 delta 未测（post WIP blocker 如上）；
  方向性 envAtlas/LTC/G-buffer SSS 仍 blocked
  （他线面）；真显卡未验（SwiftShader 软件 Vulkan）。
