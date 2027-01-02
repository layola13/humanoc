# EEVEE probe/GI 执行面（线4）

`crates/hb_eevee_probe/` 语义面之上真执行面：反射像素真算，
非登记。GPL 只读、语义重实现一行未抄。bob traced 唯一验收，
帧不进 preview/台账。CPU 参考（exec/mirror）+ GPU
（SwiftShader 软件 Vulkan 非真 GPU，自有 GLSL 经
hb_pc_spirv，atlas/planar capture/main 真 draw+readback）；
SH/select/bake 等 loud blocked。

## 落地（早期节压缩，全文 git 历史）

- `src/exec.rt`：八面体 atlas 解析环境捕获、5 级 mip、
  fold-aware 双线性、roughness→lod、≥0.7 混 SH diffuse；
  SH L0+L1 Fibonacci 投影 vs 闭式断言、闭环、low-freq。
- `src/mirror.rt`：planar mirror CPU 320×180 真追踪镜像，
  球/盒采样 atlas env 反射，PPM tonemap 写出。
- 入口 `ocaml -I tools crates/hb_eevee_probe/probe.ml`
  （`--unproved`，std `.rti` 复用），图只落 build/。
- 早期实测：selftest 62、往返误差 3.331e-16、太阳峰值
  21.070→13.490→1.074、SH 误差 1.7e-7/6.8e-10、反射 +0.2080。

## GPU 执行面（线4 GPU 轮，2027-01-01 本地实测）

入口：`ocaml -I tools crates/hb_eevee_probe/gpu_probe.ml`
（rattle `--unproved`，std `.rti` 复用，imports/image/link
foreign 链同 tools/gpu_build.ml 形态；extern 只在
hb_gpu::sys，hb_cli 不链 GPU。VK_ICD_FILENAMES 未设时
默认 `/opt/meta-chromium/vk_swiftshader_icd.json`；
无 ICD/设备 loud BLOCKED exit 3、无帧，负向探针已验）。
证据 `build/eevee-probe-gpu-planar.ppm`（主帧反射真出图）、
`-gpu-capture.ppm`、`-gpu-atlas.ppm`（5 级 mip 条）、
`-gpu-sample.ppm`、`-gpu.txt` sidecar；不进 preview/台账。
设备 SwiftShader Device (Subzero) type=cpu（软件 Vulkan，
非真显卡）。

- 落地：`src/gpu_shaders.rt`（自有 GLSL，GPL 一行未抄：
  八面体 encode/decode、解析环境、atlas roughness 采样、
  镜像场景 trace、planar 投影采样）经
  `hb_pc_spirv::lower_glsl_subset` lowering + validate
  （7 个 shader 共 15890 words）；`src/gpu_pass.rt`
  （RGBA16F 5-mip image、linear/trilinear sampler、
  fullscreen pass submit + mip 级 readback，layout
  barrier 恢复）；`src/gpu_exec.rt` 编排 9 个 pass：
  atlas capture（128² octahedral remap 写 mip0）→
  convolve mip1..4 逐级 draw（bilinear 2×2 box，与 CPU
  box 链同口径）→ atlas 采样探针 256×144（方向扫掠、
  roughness 0→0.7，textureLod 三线性）→ planar capture
  （镜像相机在地板下渲染原场景到 320×180 RT；反射光线
  是镜像相机射线穿地板点的延续，投影采样即 CPU 反射
  追踪等价）→ main 反射开/关两帧（地板投影采样 capture
  RT + fresnel 混合，物体/背景采样 atlas env 反射）。
- readback 对拍 CPU（HDR texel 级，6 项断言全过）：
  atlas mip0 误差 mean 0.00012 / max 0.0085，convolve
  mip4 mean 0.00015 / max 0.0005；太阳峰值亮度 mip0
  21.714 → mip4 1.754（convolve 真模糊）；采样探针
  mean 0.00025 / max 0.0032，最大亮度 GPU/CPU 同为
  6.691；planar capture RT 内镜像物体像素红 336 /
  蓝 738 / 绿 332；主帧 mean err 0.00051（max 0.7105
  为反射物体边缘 capture 双线性 vs CPU 精确追踪），
  全图平均亮度 GPU 0.5077 vs CPU 0.5075；反射贡献
  （开-关帧亮度差）GPU 0.1159 vs CPU 0.1159；反射
  物体像素（开-关差保守分类，env 天空蓝已排除）
  红 551 / 蓝 360 / 绿 637（CPU 精确命中红 2821 /
  蓝 1451 / 绿 1540，分类是保守子集不冒充命中数）。
  目检主帧：红/蓝球、绿盒、黄柱地板镜像清晰，与 CPU
  帧一致。

## Blocked / 残余（如实登记）

- GPU 仍 blocked：真实场景 cubemap capture（atlas
  capture 是解析环境求值，非场景渲染）、GGX 重要性
  convolve（现 box）、SH extraction/sum 与 roughness
  混向 SH 的 shader（采样 roughness ≤0.7，CPU mix
  因子恰为 0 的区间）、sunlight extraction、probe
  select、irradiance atlas 合成、volume/surfel bake、
  viewport display、parallax/influence 选择进 GPU 采样。
  CPU 参考不冒充这些面已等价。
- convolve 为 2×2 box 下采样，非上游 GGX 重要性采样
  convolve；roughness→lod 沿用语义面共享常数映射，
  shader 精确 lod bias 未对 GLSL 核（语义面已登记）。
- planar 反射为单次镜像追踪 + Schlick 形 fresnel
  权重（0.55 基底的光泽地板），无 roughness 模糊反射、
  无 clip plane 裁剪场景、无 parallax 采样偏移执行。
- 环境为解析函数捕获，非真实场景 cubemap capture；
  sphere probe parallax/influence 选择未进本面渲染
  （语义面已有公式，未接执行）。
- volume probe（irradiance grid）执行面未做：brick
  采样/trilinear 求值仍只有语义面公式，登记待下一轮。

## Welcome 场景接线（线4 场景轮，2027-01-01 本地实测）

用户此前判 welcome 反射都没有不及格，本轮把
octahedral env probe + planar 地板反射接真 welcome
场景真出反射帧。入口：
`ocaml -I tools crates/hb_eevee_probe/welcome_probe.ml`
（rattle `--unproved`，std `.rti` 复用，imports/image/
link foreign 链同 gpu_probe.ml；SwiftShader 软件
Vulkan，非真显卡；无 ICD/设备 loud BLOCKED exit 3）。
证据 `build/eevee-probe-welcome.ppm`（反射开）、
`-welcome-off.ppm`（planar 关对照）、
`-welcome-diff.ppm`（开-关差 ×4）、
`-welcome-capture.ppm`（镜像 capture RT）、
`-welcome-atlas.ppm`（5 级 mip 条）、
`-welcome-sidebyside.png`（左 eevee 非验收 / 右 bob
traced `preview/png/playcanvas_welcome.png` 唯一验收，
ffmpeg 并排）、`-welcome.txt` sidecar；不进
preview/台账，eevee 帧非验收。

- 真场景单源：`welcome_exec.rt`（884 行）运行时解析
  已提交 `examples/playcanvas_welcome/
  playcanvas_welcome.humanoc` 的 camera/target/fov、
  background、fog、exposure、environment=studio:0.25、
  floor 色/roughness 0.07、body clearcoat 0.6/
  roughness 0.25、logo emissive/emission、双 softbox
  色/emission、eye/cheek 色，注入 GLSL 常量；缺字段
  大声失败无硬编码回退（负向探针：错 cwd 运行 exit 1
  报场景路径）。几何为 gen.ml 形状的解析形
  （`welcome_shaders.rt` 557 行：圆角盒 body SDF
  步进、椭球眼/高光/腮红、+x 面与顶面 chevron 条、
  定向 softbox 面板、z=0 地板）；GLB 网格光栅不在
  probe 面，loud blocked 登记，不冒充网格等价。
- 执行链（`welcome_main.rt` 132 行独立二进制根，
  hb_cli 不链 GPU）：welcome 环境（暗棚背景 + teal/
  warm softbox 瓣 + 前 fill 瓣 + 地板反弹）八面体
  atlas capture 128² → convolve mip1..4 → planar
  镜像相机（z 取反）capture 854×480 RT → 主帧三变体
  （反射开 / planar 关 / env 关），自有 GLSL 经
  hb_pc_spirv lowering（共 38732 words）真 draw +
  readback。地板为场景电介质光泽面（metallic 0）：
  Schlick F0=0.04 fresnel ×1.7 planar 反射强度校准
  （上游 planar 反射强于纯电介质 F0，bob traced
  地板同为强镜像）混 diffuse 与 capture 投影采样，
  env probe 以地板 roughness 0.07 采样叠加；body 以
  clearcoat/roughness 采样 atlas 做 env 反射 +
  environment 强度 ambient。曝光用解析的 exposure
  ×3.0 线性校准对 ppm tonemap。
- 量化（854×480，4 项断言全过）：atlas 峰值亮度
  mip0 1.330 → mip4 1.072（convolve 真模糊）；
  planar capture 镜像像素橙 33478 / teal 12508；
  地板像素 273644（开-关差非零即地板，对照只差
  planar 采样），地板反射贡献均值亮度 +0.0612
  （全帧 +0.0408，主帧平均亮度开 0.2384 / 关
  0.1975）；反射像素分类橙（body 镜像）25395、
  teal（左 softbox 镜像）12508、logo 近白 1278、
  warm 0（如实：右 softbox 在此机位镜像色相被
  bright 类吞/不在地板反射区）；env probe 贡献
  像素 339371、均值 +0.0515（env 关对照隔离）。
  目检并排：橙色渐变 body、眼/腮红、顶面 logo、
  左 softbox 与其地板镜像、body 地板镜像均清晰，
  反射不再缺失；与 bob traced 差异如实登记——
  地平线地板带偏灰（掠射反射背景/env）、侧面
  chevron 只露边（本帧静止姿态，bob 预览带 clip
  yaw）、无 bloom/vignette/softbox 光晕、地板反射
  无 roughness 模糊（锐利镜像）、body 饱和/曝光
  为校准近似非 bob 等价。
- 残余/blocked：GLB 网格光栅 + 真场景 cubemap
  capture（atlas 仍解析环境求值）、GGX convolve、
  roughness 模糊 planar、clip plane、parallax/
  influence、probe select、SH shader、volume bake
  同前登记；welcome clip 动画（hop/squash/blink/
  yaw）未接本帧；CPU 对拍本轮未做（以 on/off/env
  三对照像素差隔离 + 阈值断言为据，不冒充 CPU
  等价）。

## Welcome 合成全帧反射段（线4 合成轮，2027-01-01 本地实测）

上轮三对照（开/planar 关/env 关）有一个口径漏洞：
env 关帧采样的 planar capture 本身是 env 开着渲染的，
env 光经镜像漏进对照帧，env 贡献被低估（+0.0515）。
本轮补成完整 planar×env 2×2 全因子合成：新增
env 关的镜像 capture 双生 RT（`planar_capture_glsl`
加 env_on，capture 内物体着色与背景 env 项同关）与
双关基线帧，合成帧 = planar 地板反射 + octahedral
env probe 真采样同帧合成（854×480 SwiftShader 真
draw+readback，入口同 welcome_probe.ml，5 项断言）。
证据 `build/eevee-probe-welcome-composite.ppm`（合成
帧）、`-both-off.ppm`、`-composite-diff.ppm`
（合成-双关 ×2）、`-interaction-diff.ppm`（耦合项
×8+中灰偏置）、`-sidebyside.png`（左 eevee 合成
非验收 / 右 bob traced 唯一验收）；只进 build/，
不进 preview/台账。

- 量化（全帧平均亮度分解，恒等式
  combined = planar alone + env alone + interaction）：
  合成帧 0.2384，双关基线 0.1549，合成总贡献
  +0.0835 = planar 单独 +0.0351 + env 单独 +0.0427
  + 耦合 interaction +0.0057。耦合项即 env 照亮的
  body/softbox 经 planar 镜像带进地板的那部分
  （abs mean 同为 0.0057、全为正，242040 px 超
  0.002 阈值）；capture 双生 RT 的 env 差均值
  +0.0236 为其来源。地板口径不变：地板 273644 px、
  planar 反射贡献均值 +0.0612（橙镜像 25395 /
  teal 12508 / logo 1278 / warm 0）；env 贡献修正
  后 339472 px、均值 +0.0585（旧 +0.0515 为漏光
  口径，已 supersede，不再引用）。planar 与 env
  贡献重叠像素 273644 = 全部地板像素（地板同吃
  planar 镜像与 env spec）。断言：合成 > 任一单独
  贡献、耦合 abs < 合成一半（耦合是修正项非主项，
  否则对照漏光）、capture env 差 > 0。
- 目检并排：合成帧 body/眼/腮红/顶 logo/左
  softbox 及其地板镜像、body 地板镜像均在；
  与 bob traced 差异同上轮登记（地平线地板带偏灰、
  侧 chevron 只露边、无 bloom/vignette/光晕、
  地板反射无 roughness 模糊、饱和/曝光校准近似），
  不冒充 bob 等价。负向探针：无 ICD 运行 exit 3
  loud BLOCKED、无帧。
- Blocked（如实登记）：GLB 网格光栅不在 probe 面
  （几何仍 gen.ml 解析形，不冒充网格等价）；welcome
  clip 动画（hop/squash/blink/yaw）未接，合成帧为
  静止姿态；真场景 cubemap capture（atlas 仍解析
  环境求值）、GGX convolve、roughness 模糊 planar、
  clip plane、parallax/influence、probe select、
  SH shader、volume bake 同前登记未变。

## Welcome GLB raster + clip（线4 GLB 轮，2027-01-01 本地实测）

用户最新「bloom reflect 没有，优先修」——本线
reflect 优先：planar/env 反射真出图且肉眼可见
（factorial 数字 + 与 bob traced 并排图），同时攻
掉上节登记的 GLB raster / clip anim blocked。
入口同 `welcome_probe.ml`（SwiftShader 软件
Vulkan，非真显卡；无 ICD loud BLOCKED exit 3）。
证据 `build/eevee-probe-welcome*` 新增
`-capture-clip-end.ppm`，sidecar 增 parts/tris/clip
字段；不进 preview/台账，bob traced 唯一验收。

- 落地：`src/welcome_glb.rt`（705 行，进 lib：
  .humanoc part/mat/clip/bone 解析、GLB 解析
  （tools/glb.ml 布局契约，accessor 按名解析、
  布局外 loud BLOCKED 不出半成品网格）、clip yaw
  采样（越界 loud 不静默 clamp、euler x/y/非 +z
  轴/非原点 pivot loud BLOCKED）、vertex soup
  展开（pos/normal/albedo/emissive/misc 15 f32））；
  `src/welcome_raster.rt`（758 行：RGBA16F load +
  D32 depth render pass、5 属性顶点管线、soup
  draw + readback）；`welcome_shaders.rt` 解析
  trace 全删，改 raster VS/FS + 背景 pass；
  `welcome_scene.rt`/`welcome_chain.rt` 拆分守
  1000 行。selftest 62→67（GLB round-trip/负向、
  parts/clip 解析、yaw 采样、soup 地板排除+骨骼
  旋转）；welcome 真跑 checks 5→7（18/17 parts
  与 tris、clip-end capture diff）。
- 执行链：18 parts 真 GLB 加载（main 12836 tris；
  planar capture 17 parts/12824 tris，反射体 floor
  排除 + fragment z>=0 clip plane，镜像相机真
  光栅进 capture RT），主帧 18 parts 真光栅、地板
  fragment 投影采样 capture RT。帧在 clip t=0
  （turn yaw -18°，骨骼 cube 绑定件真旋转）；
  clip-end（t=5，yaw +18°）capture 对照 diff
  30274 px，clip 动画真跑证明。背景 pass 先画、
  raster load 叠加；深度用标准透视式（clamp 线性
  深度曾破坏 80×80 地板大三角裁剪插值、反射消失，
  已根因修复）。
- 反射校准（具名常量，用户 reflect 优先）：
  planar 强度 1.7→2.4、地板 diffuse 0.28→0.14、
  envSpec 0.35→0.18，对 bob 暗地板强镜像。
  量化（854×480）：capture 镜像橙 34542 / teal
  12502 / warm 0（如实）；地板 262251 px，反射
  贡献均值 +0.0883（全帧 +0.0565，主帧亮度开
  0.2401 / planar 关 0.1836）；反射像素橙 27524、
  teal 12512、logo 1531、warm 0；env 贡献均值
  +0.0385。factorial：combined +0.0877 = planar
  alone +0.0493 + env alone +0.0312 + interaction
  +0.0072（abs 均值 0.0072，overlap 262251 =
  全部地板像素，capture env 差 +0.0246）。
  目检并排（左 eevee 非验收 / 右 bob traced）：
  真 GLB body/chevron/眼/腮红、yaw -18 姿态与
  bob 预览接近，body+chevron+softbox 地板镜像
  清晰可见；差异如实——地平线地板带仍偏灰
  （掠射反射背景/env）、无 bloom/vignette/softbox
  光晕（bloom 非本线面）、地板反射无 roughness
  模糊、body 饱和/曝光校准近似、右 softbox 在
  此机位镜像色相未单独分类（warm 0）。
- Blocked/残余（如实登记）：hop/squash/blink 不在
  clip 数据内（.humanoc 仅 turn yaw），接不通 loud
  登记不假造；gradient.png 纹理采样未接（body
  渐变仍 z 近似）；真场景 cubemap capture（atlas
  仍解析环境）、GGX convolve、roughness 模糊
  planar、parallax/influence、probe select、SH
  shader、volume bake 同前。上节「GLB 网格光栅
  blocked / clip 未接」已被本节 supersede，不再
  引用旧口径。

## Welcome planar roughness blur（线4 blur 轮，2027-01-01 本地实测）

攻掉上节登记的「roughness 模糊 planar」blocked：
welcome 地板反射此前 lod0 锐利镜像，本轮 capture RT
建真 mip 链、地板 fragment 按粗糙度 textureLod 采样。
入口同 `welcome_probe.ml`（SwiftShader 软件 Vulkan，
非真显卡；无 ICD loud BLOCKED exit 3，负向探针已验）。
证据新增 `build/eevee-probe-welcome-sharp.ppm`
（blur 关 A/B 对照）、`-blur-rough.ppm`（粗糙扫掠）、
`-blur-diff.ppm`（sharp-blur ×4+中灰偏置）、
`-capture-mips.ppm`（capture 7 级 mip 条）、
`-sidebyside.png`（左 eevee blur 合成非验收 / 右 bob
traced 唯一验收）；只进 build/，不进 preview/台账。

- 落地：`src/planar_blur.rt`（新，CPU 参考+常数单源：
  `planar_roughness_lod(rough,dist)` = clamp(rough×24
  + clamp(log2(dist/3)×0.5,0,1), 0, 6)，rough×24 为
  具名校准常数非上游值；box convolve mip 链构建、
  三线性采样、平方梯度能量度量；selftest +6，
  67→73：lod 单调/钳位、854×480 链 extents、棋盘
  convolve 能量塌陷+均值守恒、常数不变、尖峰软化、
  坏输入 loud）。`welcome_exec.rt`：planar capture 与
  env-off 双生 RT 改 7 级 mip（854×480→13×7），
  capture 后逐级 convolve draw（bilinear 2×2 box，
  同 atlas convolve 形态）真建链并逐级 readback；
  主帧增 sharp（blur_scale 0）与 rough 扫掠
  （blur_scale 2.5）两变体，合成帧 blur_scale 1。
  `welcome_shaders.rt` 地板采样改 textureLod，
  lod 公式在 GLSL 内以 planar_blur 常数注入求值
  （单源，无第二份拷贝），FLOOR_ROUGH 仍解析自
  .humanoc（0.07）。welcome checks 7→8。
- 量化（854×480）：地板 rough 0.07 → lod@3m 1.68 /
  @5m 2.05 / @20m 2.68（距离项：远地板掠射压缩、
  反射足迹大、模糊更多）。地板反射平方梯度能量
  sharp 0.00165 → blur 0.00034（-79%）→ rough 扫掠
  0.00004，单调真模糊；反射贡献均值 sharp +0.0883
  → blur +0.0884 守恒（模糊只重分布不调暗），全帧
  mean lum sharp/blur 同为 0.2401、rough 0.2402。
  capture mip 峰值亮度 4.267→2.222、均值
  0.2132→0.2116（box convolve 守恒）。factorial
  不变口径：combined +0.0878 = planar +0.0493 +
  env +0.0312 + interaction +0.0073，地板 262251 px；
  反射像素分类橙 27524→28083、teal 12512→13655、
  warm 0→506（模糊摊开色相，右 softbox 镜像首次
  单独分类出）、logo 1531→1242。目检 sharp/blur
  地板裁剪与并排 bob：softbox/logo 镜像边缘真软化、
  形状仍可读，更接近 bob traced 柔光泽地板；差异
  如实——地平线地板带仍偏灰亮（bob 更暗、带竖向
  光 streak）、无 bloom/vignette/光晕、饱和/曝光
  校准近似，不冒充 bob 等价。
- Blocked/残余（如实登记）：各向异性/GGX 形 planar
  blur 未做（现各向同性 box mip blur，掠射竖向
  streak 形态不冒充）；hop/squash/blink 不在 clip
  数据、gradient.png 纹理、真场景 cubemap capture
  （atlas 仍解析环境）、GGX convolve（sphere atlas
  仍 box）、parallax/influence、probe select、SH
  shader、volume bake 同前。上节「roughness 模糊
  planar blocked」已被本节 supersede。

## Welcome 地板均值真修 + 各向异性 GGX planar blur（线4 diffuse/env 轮，2027-01-01 本地实测）

攻地板反射均值偏高（reflect+bloom byte 地板区
y>=300 均值 73.01 vs bob traced 39.59）与登记的
各向异性/GGX planar blur blocked 一项。入口同
`welcome_probe.ml`（SwiftShader 软件 Vulkan，非真
显卡；帧只进 build/，不进 preview/台账；bob traced
唯一验收）。

- 诊断（factorial 分解，先量后修）：both-off 34.92
  已接近 bob 39.59，planar 单独 +22.89、env 单独
  +13.67——超额不在原登记的 diffuse/tonemap 基底。
  离线把证据 tonemap（sqrt Reinhard）换 ACES+sRGB
  重算，区均值 71.0→83.4，tonemap 在压不在抬，
  不是元凶。真凶三项：(a) 地板 env spec 没乘场景
  environment intensity（解析值 0.25 从未乘入），
  且叠在已含 env 照亮场景的 planar capture 之上
  双计，线性地板 env 项 0.0379 约为 diffuse 项
  6 倍；(b) fresnel gain 2.4 把中地板 F 0.284 抬到
  0.68 宽域抬升，它本想抬的掠射 streak 早已钳 1；
  (c) 地板 diffuse 是平坦 albedo×0.14，无光照
  方向、无 env irradiance、无空间衰减。
- 落地：`reflect_core.rt` PLANAR_FRESNEL_GAIN
  2.4→1.0（真 Schlick，地板 metallic 0）、
  FLOOR_DIRECT_GAIN/FLOOR_ENV_DIFFUSE_GAIN +
  `floor_diffuse` CPU 镜像（direct softbox/front
  lambert + atlas env irradiance×ENV_I×0.35，与
  body IBL 系数同口径）、CORE_BOOST 2.0（见下）；
  `welcome_shaders.rt` 地板改 lit diffuse、env
  spec 乘 ENV_I。真 Schlick 单独把地板核心峰
  2.305→0.920、bright>1 px 清零（峰在中地板镜像
  角），故 preserve mix 的 sharp texel 乘
  CORE_BOOST 只经亮部权重恢复 GGX lobe 能量
  集中，不重抬宽域均值。`planar_blur.rt` 各向
  异性 GGX：9 taps 沿 capture-UV 视线方位拉伸
  方向、GGX 形核 w=1/(1+(t/0.5)^2)^2 归一化、
  spacing 0.004×stretch（1/cosView 钳 4）、minor
  轴 lod 按 0.5×log2(stretch) 放松；CPU 参考
  `sample_aniso_chain` + selftest（核形/拉伸钳位/
  常数不变/尖峰沿向拉长/零 spacing 塌回各向
  同性）。selftest 86→91。
- 实测（SwiftShader 854×480）：byte 地板区 on
  71.00→55.39、reflect+bloom 73.01→57.38（bob
  39.59，超额 33.4→17.8，-47%）、planar-off
  48.59→36.94、env-off 57.81→50.51、both-off
  34.92→33.51；贡献 planar +22.41→+18.45、env
  +13.19→+4.88、bloom_planar +24.41→+20.43、
  p999 gap +88.2→+77.9，reflect 未修没。线性
  地板 mean 0.1239→0.0748、p999 2.230→1.670、
  peak 2.305→1.730、bright>1 7973→5303px、
  refl-only mean 0.0894→0.0618 peak 1.714；
  env delta p999 +0.020/bright +133px。aniso：
  反射梯度能量 sharp 0.00103→blur 0.00077→
  rough 0.00068 单调，贡献均值 sharp 0.0609→
  blur 0.0618 守恒（+1.5%，重分布不抬均值）；
  stretch@cos0.24=4.00、base-lod@5m 2.05→1.05。
  bloom refl floor glow +0.02717、halo 27889px、
  CPU/GPU glow 0.05799/0.05761。welcome 11
  checks、gpu_probe 6 checks 全绿。
- 门重标（如实登记）：welcome_core env 门由旧
  未缩放 env 量级（p999>0.03/bright>100px）改
  p999>0.003 + 地板均值 delta>0.003（实测
  +0.020/+0.0097 的约 1/3）；bloom 粗糙耦合门
  改 bright peak + floor glow mean 排序（frame
  glow peak 被 body/logo 核心饱和 sharp=rough=
  1.1152，隔离不了地板项）。负向探针：
  PLANAR_FRESNEL_GAIN=0 自测挂（reflect core
  fresnel，exit 1）；both-off 冒充 on 帧 byte 门
  挂（planar -3.42，exit 2）；均已还原。
- Blocked/残余（如实登记）：地板区仍高于 bob
  +17.8 byte，残余为 capture body/background
  亮度（light×1.15 未归一、无阴影）+ 证据
  tonemap 分布，非地板 diffuse/env 项；真场景
  cubemap capture、sphere atlas GGX convolve、
  SH/select/parallax/volume bake 同前 blocked。
  上节「各向异性/GGX 形 planar blur 未做」已被
  本节 supersede。

## Welcome 真场景 cubemap + 能量守恒核心（线4 cubemap 轮，2027-01-01 本地实测）

攻登记的「真场景 cubemap capture blocked」与地板
zone 过冲（reflect+bloom byte 57.38 vs bob traced
39.59）两项。入口同 `welcome_probe.ml`
（SwiftShader 软件 Vulkan，非真显卡；帧只进
build/，不进 preview/台账；bob traced 唯一验收）。
证据新增 `build/eevee-probe-welcome-cubemap.ppm`
（六面并排）、`-scene-atlas.ppm`（捕获 atlas
5 级 mip 条）。

- 落地：`src/cubemap.rt`（新，CPU 参考+单源：
  六面 basis 表（+x -x +y -y +z -z，right×up=
  -forward）、dir↔face/uv、探针位 (0,-1.8,0.7)；
  selftest +4，91→95：basis 正交/手性、轴面心、
  2048 方向往返误差 <1e-9、坏输入 loud）。
  `src/welcome_cube.rt`（新）：18 parts 真 GLB
  从探针位六面 90° 光栅 256²（env 关，解析瓣不
  回喂捕获；背景为场景 BG），两段 remap 进
  128² 八面体 scene atlas（共享 descriptor 上限
  4 bindings，故 faces 0..3→temp、faces 4/5+temp
  →atlas），同口径 box convolve 5 级 mip。
  planar capture 与 main 帧 env spec/diffuse 改
  采 scene atlas；解析 atlas 保留为对照证据+
  面着色 dummy binding。`welcome_shaders.rt`
  增 cubemap remap GLSL（basis 常量注入单源）、
  面 VS/背景；`welcome_chain.rt` 光栅帧尺寸
  参数化。
- 能量守恒：reflect_core CORE_BOOST 2.0→1.0。
  反射的延展 panel 辐射不能超过 panel 辐射×
  fresnel，2.0 是 diffuse/env 轮为恢复峰值注入
  的能量、携带大半 zone 均值过冲；preserve mix
  只在 blur/sharp 间重分布。自测钉死 boost==1.0，
  负向探针 boost=2 自测挂（preserve mix）。
- 实测（SwiftShader 854×480）：cube 面 peak/mean
  +x 0.051/0.0348、-x 0.051/0.0348、+y
  4.258/0.2606（body 橙 6426px、panel teal
  1424px）、-y 0.051/0.0348（bright 0，纯背景）、
  +z 0.020/0.0199、-z 0.051/0.0506（地板）；
  scene atlas peak mip0 4.258→mip4 0.735、mean
  0.0761 vs 解析 atlas 0.2503（捕获非解析拷贝，
  门要求均值差 >20%）、bright>1 127px（panel
  真进 atlas）。byte 地板区 on 55.39→51.05、
  reflect+bloom 57.38→52.19（bob 39.59，超额
  17.79→12.60，-29%）、planar-off 36.94→34.52、
  env-off 50.51→48.23、both-off 33.51 不变；
  贡献 planar +16.53、env +2.83、interaction
  +1.81、bloom_planar +17.65、p999 gap +52.4，
  reflect 肉眼可见未削没（目检并排：softbox
  streak+body 镜像清晰，body 出现 scene-atlas
  env 高光）。线性地板 mean 0.0748→0.0515、
  p999 1.670→0.890、peak 1.730→0.914、
  bright>1 5303→0（能量守恒后诚实为 0，不冒充
  旧注入峰）、refl-only mean 0.0618→0.0390
  peak 0.897；env delta p999 +0.010。bloom refl
  floor glow +0.00968、floor halo 23941px、
  CPU/GPU glow 0.04660/0.04628。welcome checks
  11→13，gpu_probe 6 checks 全绿。
- 门重标（如实登记）：core 门由注入能量量级
  （refl peak>1.2、bright>1000px）改 p999 间隙
  >0.4 + refl peak>0.6/mean>0.025（实测
  0.83/0.897/0.0390 的约 2/3）；bloom 门 refl
  floor glow 0.01→0.005、env-coupled
  0.0002→0.00005（实测 0.00968/0.00018），
  bright peak 排序改非递增（sharp=blur=rough=
  3.170，body/logo 核心饱和，floor glow mean
  0.01161>0.01147>0.01109 严格排序承载耦合）。
  负向探针：CORE_BOOST=2 自测挂；无 ICD
  exit 3 loud BLOCKED、无帧。
- Blocked/残余（如实登记）：地板区仍高于 bob
  +12.60 byte，残余为 capture body/background
  亮度（light×1.15 未归一、无阴影）+ 证据
  tonemap 分布；cubemap 探针单点无 parallax/
  influence 选择、面着色 env 关（单次捕获无
  多次反弹）、GGX convolve 仍 box mip、SH/
  select/volume bake 同前 blocked。上节「真场景
  cubemap capture blocked」已被本节 supersede。

## GGX convolve 真执行 + 地板区收敛（线4 GGX 轮，2027-01-01 本地实测）

攻登记的「GGX convolve 仍 box mip」blocked：env atlas
的 mip 链此前是逐级 2×2 box 下采样，box 把 softbox
panel 辐射均匀摊满 texel 足迹——该错过 panel 的方向
也采到 panel 能量（地板 env 项宽域抬升）、正中方向
反而被稀释。本轮三条 atlas 链（CPU exec 解析 atlas、
GPU synthetic atlas、welcome 解析 atlas + 真场景
cubemap scene atlas）全换 GGX 重要性预滤波真执行。
入口同 `probe.ml` / `gpu_probe.ml` / `welcome_probe.ml`
（SwiftShader 软件 Vulkan，非真显卡；帧只进 build/，
不进 preview/台账；bob traced 唯一验收）。

- 落地：`src/ggx_convolve.rt`（新，CPU 参考 + GLSL
  单源）：mip k 以 `mip_roughness(k)=k/4×0.7`
  （`roughness_to_lod` 精确逆映射，自测钉死）从
  mip0 直积预滤波、不逐级链式模糊；64 样本/ texel，
  半向量按 GGX CDF 反演重要性采样（alpha=r²，
  方位分层 + golden-ratio Weyl 序列驱动 CDF 变元，
  CPU/GLSL 同一序列），估计量为 split-sum 形
  ΣL(wᵢ)·NdotL/ΣNdotL（N=V=R，D 与 pdf 相消），
  归一化使常数环境任意 roughness 精确复现（能量
  守恒自测钉死，不注入不削减）。selftest +7
  （逆映射/序列分布/半向量瓣宽/常数能量/spike
  集中：r0.175 峰保留 >35% 且 90° 侧向 <峰 10%/
  建链/loud 门），95→103（含下条 body env +1）。
  planar capture mip 链与 bloom 金字塔仍 box
  （那两处 box 足迹即预期模糊，不冒充 GGX）。
- 收敛修正两项（同为 env 双计类）：(a) body/panel
  env spec 漏乘场景 environment intensity
  （studio:0.25）——与 diffuse/env 轮修的地板
  env spec 同类 bug，权重常量单源进
  `reflect_core`（F0+clearcoat×gain）×ENV_I，
  CPU mirror + 自测钉缩放；(b) body 直射光的
  per-light ambient floor（0.08/0.25）与下方
  atlas env diffuse 项双计，且使 planar capture
  里 body 底面过亮、地板镜像随之抬升——直射改
  纯 lambert，ambient 只经 env 项到达。
- 实测（SwiftShader 854×480）：scene atlas GGX
  peak mip0 4.150→mip1 2.712→mip4 0.306（box
  mip4 0.735，GGX 把 panel 能量收回 lobe）、
  mean 0.0721→0.0717→0.0678；解析 atlas peak
  1.330→0.539。synthetic CPU/GPU 对拍：mip4
  err mean 0.00017/max 0.0005，sun mip4 box
  1.754→GGX 0.955，CPU sun r0.35 box 13.490→
  GGX 2.501（box 虚保留峰），采样探针 err mean
  0.00021、reflect contrib GPU/CPU 0.1159/0.1160
  未削。byte 地板区 reflect+bloom 52.19→49.57
  （bob 39.59，超额 12.60→9.98，-21%）、on
  51.05→48.48、planar-off 34.52→33.32、env-off
  48.23→45.56、both-off 33.51→32.11；贡献
  planar +15.15、env +2.91、interaction +1.70、
  bloom_planar +16.23、p999 gap +52.4→+61.9
  （reflect 更可见、未修没，目检并排 panel streak
  + body 镜像清晰、body 镜像暗度更近 bob）。
  线性地板 mean 0.0515→0.0495、refl-only mean
  0.0390→0.0370 peak 0.897→0.872；bloom refl
  floor glow +0.00968→+0.00910，CPU/GPU glow
  0.04481/0.04450。welcome checks 13→14（新增
  GGX peak/mean 门），gpu_probe 6 checks，
  selftest 103 全绿。负向探针：Weyl 步长改 0.5
  自测挂（variates duplicate，exit 1）；无 ICD
  exit 3 loud BLOCKED、无帧。
- Blocked/残余（如实登记）：地板区仍高于 bob
  +9.98 byte，残余为 capture body/background
  亮度（light×1.15 未归一、无阴影、env diffuse
  系数 0.35 校准）+ 证据 tonemap 分布；body
  上部 band 均值低于 bob（ambient 改走 env 项后
  env diffuse/SH 尚未承载全部 ambient，登记待
  SH extraction 轮）；cubemap 探针单点无
  parallax/influence、面着色 env 关单次捕获、
  GGX 预滤波源采样无 pdf lod bias（接缝 clamp
  vs CPU fold 差已登记、门按此 sizing）、SH/
  select/volume bake 同前 blocked。上节「GGX
  convolve 仍 box mip」已被本节 supersede。

## Capture 亮度归一 + body 阴影（线4 capture 轮，2027-01-01 本地实测）

攻登记残余「地板区仍超 bob +9.98 byte，capture
body/background 亮度（light×1.15 未归一、无阴影、
env diffuse 系数）」。分区量化先行（y>=300 内）：
超额集中左 softbox 镜像带（x0-200 eevee 55.0 vs
bob 27.5）与前景地板（y420-480 43.0 vs 30.1），
body 镜像带 x200-450 反而低于 bob（56.9 vs
59.8）——不是反射整体过亮，是 capture 里
emissive panel 被直射光重复照亮 + 地板 diffuse
无衰减无阴影。旧直射光是纯方向 lambert：panel
被远处 front fill 与另一块 softbox 以全强度
diffuse 照亮（约占 capture panel 辐射 1/3），
前景地板读 softbox 如同坐在 body 下方，body
后方地板无阴影，body/panel 再乘未归一 ×1.15。

- 落地：`welcome_scene.rt` 解析 `.humanoc` 三行
  `light=area:`（位置/aim target/颜色/强度/面积，
  恰 3 盏 loud 校验，位置不再 GLSL 硬编码，解析
  env 瓣方向同步改读解析位置）；`reflect_core.rt`
  新增 area-light form factor CPU 参考 + GLSL
  单源（`direct_light_factor`/`direct_light_glsl`）：
  weight × max(dot(n,l),0) × emitter cosine
  max(dot(-l,aim),0) × 立体角衰减
  (ref_d2+r²)/(d²+r²)（r²=area/π，aim target 处
  衰减恰 1，近场钳 2.0），权重 0.85/0.85/0.75
  单源 `DIRECT_WEIGHTS`，body/panel/地板 diffuse
  同一 `directSum`，×1.15 删除。body 盒遮挡
  `body_visibility`：线段 vs body AABB（中心
  (0,0,0.48) 半宽 (0.56,0.56,0.5) 覆盖 clip yaw
  足迹，登记近似非 shadow map），法线偏移防
  自阴影，弦长/0.35 分级半影。env diffuse 系数
  0.35 由 body 侧裸字面量改单源
  `FLOOR_ENV_DIFFUSE_GAIN`（值未动：mip4 GGX
  预滤波采样本就宽于 cosine irradiance，系数
  是该比值的近似，抬到物理 1.0 只会抬地板区，
  登记待 SH extraction 轮以真 irradiance 定标）。
  解析强度 70/70/42 已携带但未折入权重：其
  radiance/power 读法未对 bob 核实，任一读法
  折入都会 body 正面减半或侧面爆亮，登记残余。
  selftest 103→105（form factor：target 处衰减
  恰 1、panel 受 front fill < 旧方向 lambert
  55%、emitter 背面恰 0、近场钳位、零面积 0；
  遮挡：body 后地板影、前景全亮、body 下影、
  body 正面不自影）。
- 实测（SwiftShader 软件 Vulkan，非真显卡，
  854×480；帧只进 build/，bob traced 唯一验收）：
  byte 地板区 reflect+bloom 49.57→43.88（bob
  39.59，超额 9.98→4.29，-57%）、on 48.48→
  43.03、planar-off 33.32→27.83、env-off
  45.56→39.71、both-off 32.11→26.61；贡献
  planar +15.20、env +3.32、interaction +2.09、
  bloom_planar +16.03、p999 gap +49.5，reflect
  肉眼可见未修没（目检并排：panel streak +
  body 镜像 + chevron 镜像清晰，planar-off
  对照见 body 接触阴影）。线性 refl-only mean
  0.0370→0.0315、peak 0.872→0.682；bloom refl
  floor glow +0.00910→+0.00557，CPU/GPU glow
  0.03497/0.03473。body 正面盒（x480-620,
  y200-320）R 116.4→107.8（bob 142.4，仍暗于
  bob，登记：env diffuse/SH 尚未承载 ambient，
  未靠抬直射光掩盖）；前景右地板盒 28.1→24.4
  （bob 20.8）。welcome checks 14、gpu_probe 6
  checks、selftest 105 全绿。负向探针：遮挡盒
  半宽清零自测挂（body occlusion，exit 1，
  已还原）；无 ICD exit 3 loud BLOCKED、无帧。
- Blocked/残余（如实登记）：地板区仍超 bob
  +4.29 byte，剩余为 panel 镜像 streak 宽于
  bob GGX lobe（planar blur 守恒均值、bob
  lobe 覆盖率 <1）+ 证据 tonemap 分布；
  cubemap 探针单点无 parallax/influence、面
  着色 env 关单次捕获、GGX 预滤波源采样无
  pdf lod bias、SH/select/volume bake 同前
  blocked。body 遮挡为 AABB 近似（clip-end
  capture 同盒、yaw 符号未分），非 shadow map/
  VSM；area-light 强度读法与 env diffuse
  真 irradiance 定标待后续轮。上节「地板区
  仍高于 bob +9.98」已被本节 supersede 为
  +4.29。（其后 coverage/lobe 轮 041709f：
  planar coverage fade + env 只补未覆盖分量，
  zone 43.88→42.61、超额 +3.02，详见该 commit
  与 README；本节以下为 parallax 轮。）

## 单探针 parallax 真执行 + 地板区收敛（线4 parallax 轮，2027-01-01 本地实测）

攻登记残余两项：地板区超额 +3.02（reflect+bloom
byte 42.61 vs bob traced 39.59，左 panel streak
比 bob diffuse teal lobe 更亮更窄）与「单探针无
parallax」。入口同 `welcome_probe.ml`（SwiftShader
软件 Vulkan，非真显卡；帧只进 build/，不进
preview/台账；bob traced 唯一验收）。证据新增
`build/eevee-probe-welcome-parallax-off.ppm` 与
`-parallax-diff.ppm`（×8+中灰）。

- 分区诊断（先量后修）：超额集中 x0-150
  （+14.5，planar +8.5 且 off 已 22.3 vs bob
  16.3）、x150-300 streak（+13.5）、前景
  y420+（+6.7）；body 镜像带 x300-450 反而
  -15.0。streak 像素 eevee 130,144,141 vs bob
  同像素 58,94,88（bob lobe 质心更右更 diffuse）；
  panel 直接像 eevee 217,224,223 近白去饱和 vs
  bob 156,196,189 teal——emitter 表面在 emissive
  之上又吃 diffuse 直射 + env diffuse（env
  diffuse 读含 panel 自身的 scene atlas，自反馈），
  panel 辐射约超 emissive 15%，且 panel/logo
  借用 body clearcoat 0.6 的 env spec 权重。
- 落地一（parallax 真执行）：`cubemap.rt` 新增
  box-projection 自有形式（GPL 一行未抄）：studio
  盒 [-3.4,-2.6,0]..[3.4,2.6,2.6]（地板面为盒底，
  探针 (0,-1.8,0.7) 与双 panel 在盒内），CPU
  `parallax_corrected_dir`（反射射线与盒远交点，
  自探针重瞄；探针点恒等、盒外前景点远交点校正、
  零/NaN/背离射线 loud None）+ GLSL 单源
  `parallax_glsl`（常量注入，miss 回退 raw
  direction 登记差异）。地板 env spec 与 body
  env spec 改 `sampleAtlasParallax(vWorld,...)`；
  diffuse irradiance 不校正（SH/volume 面登记）。
  welcome 新增 parallax-off A/B twin variant，
  `welcome_core::run_parallax` 量化+门。
  selftest 110→114（盒/恒等弯折/盒外 loud/轴向）。
- 落地二（zone 收敛）：emitter 表面（emissive
  lum>1：softbox panel、logo chevron、sparkle）
  辐射改 emissive + env specular only，
  `reflect_core::PANEL_DIFFUSE_WEIGHT=0.0` 自测
  钉死；clearcoat env-spec 权重只归 body kind。
  lobe 宽度：aniso minor-axis relief 0.5→0.25
  （base-lod@5m 1.05→1.55）+ preserve 0.85→0.5，
  streak 向 bob diffuse lobe 重分布（zone 中性，
  refl peak 0.588→0.552、blur 梯度能量减半）；
  stretch cap 4→2 实测 zone 42.16→42.29 变差，
  拒绝还原。core/bloom 可见性门按新辐射重标
  （refl peak 门 0.6→0.4、bloom refl floor glow
  门 0.005→0.003，均为实测约 2/3，登记）。
- 实测（SwiftShader 854×480）：reflect+bloom
  byte 地板区 42.61→42.09（bob 39.59，超额
  3.02→2.50，-17%）、on 41.80→41.43、
  planar-off 27.31→27.41、env-off 39.06→38.62、
  both-off 26.61 不变；factorial 贡献 planar
  +14.03、env +2.81、interaction +2.01、
  bloom_planar +14.66、p999 gap +42.3，reflect
  肉眼可见未修没（目检并排 panel streak +
  body/logo 镜像清晰，planar-off 无反射）。
  parallax delta mean +0.000096、abs mean
  0.000185、5788 px（env specular 重分布，
  zone +0.09 如实：校正后 env 放置更准而非
  调暗）；capture mip peak 3.201→2.953、mean
  0.1579→0.1458；refl-only mean 0.0290、peak
  0.552。welcome checks 14→15、gpu_probe 6、
  selftest 114 全绿。负向探针：
  PANEL_DIFFUSE_WEIGHT=0.5 自测挂（visibility
  floor，已还原）；无 ICD exit 3 loud BLOCKED、
  无帧。
- Blocked/残余（如实登记）：地板区仍超 bob
  +2.50 byte，残余为角落/前景 diffuse（front
  fill 近场，both-off 角落 byte 22.6 vs bob
  12.2）+ env fallback + 证据 tonemap 暗部抬升，
  streak 仍比 bob diffuse teal lobe 窄且偏白；
  多探针 select/influence 混合、diffuse
  parallax（SH/volume）、SH extraction、volume
  bake 同前 blocked。单探针 parallax 已真执行，
  上节「单探针无 parallax」supersede。

## 能量分配/去双计：地板 albedo 线性化 + bloom 分区（线4，2027-01-01 本地实测）

攻登记残余地板区超额 +2.50（reflect+bloom byte
42.09 vs bob traced 39.59）。入口同
`welcome_probe.ml`（SwiftShader 软件 Vulkan，非真
显卡；帧只进 build/，不进 preview/台账；bob
traced 唯一验收）。同树基线先精确复现 42.09。

- 分区诊断（先量后修）：超额集中 x0-150（+14.31）、
  x150-300 streak（+10.74）、前景 y420+（+6.19），
  body 镜像带 x300-450 反而 -14.93；both-off 角落
  byte 22.57 vs bob 12.17——无反射无 env 时 diffuse
  本身已超。根因：地板 albedo 用 Extract sRGB 拼写
  #263034=0.149,0.188,0.204 当线性值（材料线已立
  口径：Extract 颜色 sRGB byte/255、进 BxDF 前解码；
  body 渐变硬编码已是线性，唯地板未解码），亮度约
  6.5× 过读，FLOOR_DIRECT_GAIN=0.08 是吸收色彩
  空间错误标定补丁。另两处双计：bloom 提取
  generic（全 scene）+ refl 项叠加，scene 1.2/off
  0.2 的 texel 提取 2.05 超过 texel 本身能量；
  emitter 表面 env-spec 读含自身 panel 的 atlas
  （上轮去 diffuse 自反馈后残留的 specular 自反馈）。
- 落地：`reflect_core::srgb_decode3`（标准 sRGB
  EOTF 自有形式）单源解码 FLOOR_COL（地板 diffuse
  与 env floor-bounce 同读线性值，diffuse 改用
  FLOOR_COL 不再 vAlbedo 原值），FLOOR_DIRECT_GAIN
  0.08→0.31831=1/π（Lambert 分配形式；direct-sum
  权重仍是命名标定份额，不声称物理 irradiance）；
  bloom 提取能量分区（base=min(scene,off) 按
  generic 权重、refl 部分按 max(generic, refl
  权重×gain)，extract≤scene 逐分量，CPU+GLSL
  单源）；`PANEL_ENV_SPEC_WEIGHT=0` emitter 辐射
  =emissive only。自测钉死解码已知点/1/π/双权重 0/
  分区上限。reflect_core 历史注释头压缩（全文在
  本 doc），文件均 ≤1000 行。
- Factorial 证据（SwiftShader 854×480，zone y≥300
  byte）：基线 42.09（on 41.43、planar-off 27.41、
  env-off 38.62、both-off 26.61）；preserve-off
  实验 42.00（-0.09，peak 0.552→0.536，拒绝：可见
  性代价大于收益）；bloom 分区+emitter env-spec
  42.08（-0.01 如实：地板 texel 多在 generic 阈值
  下、emitter env-spec 量级小，机制正确但非主项）；
  纯解码（gain 0.08）35.12 过冲 -4.47；解码+gain
  0.16→36.54、0.24→37.84、1/π→39.02。落地
  reflect+bloom 42.09→39.02（bob 39.59，超额
  +2.50→-0.57）、on 38.36、planar-off 22.79、
  env-off 35.45、both-off 22.30；贡献 planar
  +15.57、env +2.91、interaction +2.42、
  bloom_planar +16.21、p999 gap +42.0，reflect
  肉眼可见（目检并排 panel streak + body/logo
  镜像清晰，planar-off 无反射），refl peak 0.552
  不变。分区：x0-150 +14.31→+10.93、x150-300
  +10.74→+8.46、x600-754 +7.61→+3.33、前景
  y420+ +6.19→+2.46；x300-450 -14.93→-17.22、
  both-off 角落 22.57→17.65（仍超 bob 12.17）——
  zone 接近含左右超/中心欠的抵消，如实登记不冒充
  逐区达标。selftest 114→116、welcome 15、
  gpu_probe 6 全绿。负向探针：
  PANEL_ENV_SPEC_WEIGHT=0.5 自测挂（visibility
  floor）、gain 回退 0.08 自测挂（srgb decode
  检查），均已还原；无 ICD exit 3 loud BLOCKED、
  无帧。
- Blocked/残余：左 streak/env fallback 仍超
  （x0-300 +10.93/+8.46，streak 比 bob diffuse
  teal lobe 窄且偏白）、中心 body 镜像带欠
  -17.22、角落 diffuse 仍超 bob、证据 tonemap
  暗部抬升；其余 part albedo（eye/cheek/plain）
  sRGB 拼写未在本节解码（只地板，登记待续）；
  多探针 select/influence、diffuse parallax
  （SH/volume）、SH extraction、volume bake
  同前 blocked。上节「地板区超 +2.50」supersede
  为 -0.57（含抵消，见上）。

## 非地板 part 解码一致性 + 双探针 select 真执行（线4，2027-01-01 本地实测）

攻上节登记两项：其余 part albedo sRGB 未解码、
多探针 select/influence blocked。入口同
`welcome_probe.ml`（SwiftShader 软件 Vulkan，
非真显卡；帧只进 build/，bob traced 唯一验收）。
同树基线先精确复现 reflect+bloom zone 39.02。

- 分区诊断（先量后修，y>=300 byte，bloom 帧
  vs bob traced）：x0-150 +10.93（planar 贡献
  +10.07，bob 该带总亮度约等于我方 both-off，
  即 bob 远左地板几乎无反射、我方 streak 摊
  入）、x150-300 +8.46、中心 x300-450 -17.22
  （planar 仅 +10.48，capture body 正面亮度
  约 bob 0.72，中心欠是 capture body 亮度+
  镜像位置，不是反射整体弱）、角落-L
  21.2,25.6,26.4 vs bob 9.6,13.0,11.7。
  列剖面：我方 streak 核 x150-250、bob 宽
  lobe x150-350；body 镜像核位置亦偏移
  （登记残余，不靠移 panel/camera 追）。
- 落地一（解码一致性）：soup albedo/emissive
  在 `welcome_glb::build_soup` 经
  `reflect_core::srgb_decode3` 单源解码（eye
  0.17,0.13,0.2 -> 线性约 0.025,0.015,0.033；
  cheek G 0.44 -> 0.163；softbox emissive
  teal R 0.75 -> 0.523，辐射饱和不再近白）；
  params 颜色拼写（logo/softbox/eye/cheek/
  light 三色 + welcomeEnv 前 fill 瓣字面量）
  在 `params_glsl` 同源解码。body 渐变字面量
  已是 #ffab45/#f06530 的解码值，自测钉死
  防双解码。BG 保持 raw 登记：背景 pass/fog
  读它作标定辐射代理（BG*0.30），缺的是
  env-skybox 辐射项，解码到近黑只会掩盖。
- Factorial（SwiftShader 854x480，zone byte）：
  soup 解码 39.02 -> 38.55（streak 带
  +8.46 -> +6.76，左 +10.93 -> +10.80，中心
  -17.22 -> -17.51）；+params 解码 -> 37.85
  （streak +6.44，左 +10.22，中心 -18.13，
  both-off 22.30 -> 21.69，panel-L R/G
  0.92 -> 0.85 向 bob 0.72 靠）。解码去的是
  过读能量，zone 落到 bob 下方含左右超/中心
  欠抵消，如实登记不冒充逐区达标。
- 落地二（双探针 select 真执行）：第二探针
  (1.9,-0.6,0.8) 右前真 scene cubemap capture
  （18 parts 六面 256²，env 关）-> 八面体
  atlas + GGX convolve（peak mip0 2.642、
  mean 0.0520、bright>1 245px；probe1
  2.649/0.0413/125px）；`cubemap.rt` influence
  权重 CPU 参考（sphere 形
  clamp01((1-d)/falloff)，distance 3.2、
  falloff 0.5，归一化权重和恒 1、远场回退
  probe1 不黑）+ GLSL 单源
  `sampleAtlasSelect`，全部 env 采样（地板/
  body specular + diffuse）按权重混合两张
  捕获 atlas，各自 box-parallax 重瞄。analytic
  atlas 均值约 scene 的 5 倍，混入即注能量，
  故双探针均为真捕获。select-off A/B twin
  （probe1 only）delta mean +0.000012、abs
  mean 0.000081、3141px，门约实测 60%。
- 实测（落地后）：reflect+bloom zone
  37.85 -> 37.96（bob 39.59，-1.63）、on
  37.35、planar-off 22.16、env-off 34.60、
  both-off 21.69；贡献 planar +15.19、env
  +2.75、interaction +2.28、bloom_planar
  +15.77、p999 gap +39.8，reflect 肉眼可见
  （目检并排 panel streak + body/logo 镜像
  清晰，planar-off 无反射）。分区 x0-150
  +10.28、x150-300 +6.45、中心 -17.90、
  x450-600 -8.28、角落-L 仍超 bob。selftest
  116 -> 118、welcome checks 15 -> 19、
  gpu_probe 6 全绿。证据新增
  `-cubemap2.ppm`/`-scene-atlas2.ppm`/
  `-select-off.ppm`/`-select-diff.ppm`。
- 门重标（如实登记）：composite combined
  0.0204 -> 0.0193（解码去过读），旧门 0.02
  坐在基线实测 98%，任何正确去能量都误触，
  改 0.013（约实测 2/3）；bloom env-coupled
  floor glow 9.96e-6，门 1e-5 -> 5e-6（原
  sizing 规则实测一半，env 贡献均值仍
  0.0089/247517px）。负向探针：soup 解码
  回退自测挂（welcome soup expansion，
  exit 1）；probe2 位塌到 probe1 位 select
  delta 恰 0 挂门（exit 1）；无 ICD exit 3
  loud BLOCKED、无帧。均已还原。
- Blocked/残余：左 streak 位置/宽度 vs bob
  diffuse lobe（x0-150 +10.28）、中心 body
  镜像欠 -17.90（capture body 直射/env 标定
  + 镜像位置，非色彩空间）、角落 diffuse
  超、BG env-skybox 辐射缺、证据 tonemap
  暗部抬升；N 探针 atlas-array 通用 select
  shader、SH extraction、volume bake 同前
  blocked。上节「其余 part 未解码 / 多探针
  select blocked」supersede。

## BG env-skybox 方向辐射真机制（线4，2027-01-01 本地实测）

- 诊断先行：同树复现 492d632 基线（reflect+bloom
  地板 zone 37.96 vs bob traced 39.59、planar-off
  22.16、env-off 34.60、both-off 21.69；分区
  x0-150 +10.28、x150-300 +6.45、中心 x300-450
  -17.90）。背景区 byte lum：TL 52.6 vs bob 87.3
  （teal）、TR 35.4 vs 66.6（warm）、top-mid
  40.0 vs 58.0、left-mid 33.6 vs 52.9、right-mid
  27.7 vs 65.3——bob 背景是方向辐射（左青右暖
  halo），我们是 raw proxy 平 BG*0.30 + 5% env
  泄漏。centre-body 88.5 vs 89.5 已对齐，非全帧
  曝光问题，未动 panel/camera，未削 reflect。
- 落地 `src/skybox.rt`：同一方向 env 定义（studio
  base + 解析 light 位 softbox lobe + front fill +
  地板 bounce，CPU 镜像 + GLSL 单一源
  welcomeEnv/welcomeEnvSky）喂 analytic atlas
  capture、background pass、fog colour，增益 =
  解析 env_intensity（skyboxIntensity，
  environment=studio:0.25 单一源，非 shader 硬编
  标定）。planar capture 按 ENV_I 分数读（halo
  是主射线 fog in-scatter，反射弱）；cubemap
  capture 保持平 base（防 lobe 双计）；env-off
  臂恰为旧平 base，skybox 项被 env 双生隔离。
- 析因拒绝臂（如实登记）：capture 全量 skybox
  zone 37.96 -> 45.79、左带 +31.84；capture 零
  skybox 时 env 地板均值 delta 0.0027 跌破门
  0.003；observer 视差 lobe 中心 top-mid
  +43..+49（pow6/pow12、gain 0.2..0.353 均洗
  顶）；pow12 窄 halo TL -0.05 但 TR -34.73、
  zone 37.85；gain 0.353（base 连续）TL +18.10、
  top-mid +8.46。定版 origin 中心 pow6 +
  env_intensity 增益。
- 实测（SwiftShader 软件 Vulkan 非真 GPU，
  854x480）：reflect+bloom zone 37.96 -> 38.03
  vs bob traced 39.59（gap -1.63 -> -1.56）、on
  37.42、planar-off 22.10、env-off 34.60 与
  both-off 21.69 与基线逐字不变；贡献 planar
  +15.32、env +2.83、interaction +2.41、
  bloom_planar +15.90、p999 gap +39.8，reflect
  肉眼可见（并排目检 panel streak + body 镜像，
  planar-off 无反射）。分区 x0-150 +11.17、
  x150-300 +6.76、中心 -17.86、x450-600 -8.40、
  x600-854 -0.33。背景 TL +3.78、top-mid -1.48、
  TR -27.78、left-mid -16.15、right-mid -38.24。
  selftest 118 -> 121、welcome checks 19、
  gpu_probe 6 全绿。
- 负向探针：env-off/both-off 格与基线逐字一致
  （skybox 不泄漏进负向臂）；selftest 钉 env-off
  恰平 base、env_intensity=0 恰黑、lobe 方向性；
  坏 ICD exit 3 loud BLOCKED、无新帧（mtime
  不变）。
- Blocked/残余：右暖 halo 缺（有限 panel fog
  scatter / envAtlas 资产，origin 中心 env 辐射
  够不着，TR -27.78/right-mid -38.24）；中心
  body-mirror -17.86（capture body 标定 + 镜像
  位置，未移 panel/camera 凑数）；左 streak
  +11.17；角落 diffuse 超；SH extraction/
  volume bake/N 探针 atlas-array 同前 blocked。
  帧只落 build/，bob traced 唯一验收。

## Direct specular 真机制（线4，2027-01-01 本地实测）
- 诊断：同树基线精确复现 reflect+bloom zone 39.98
  vs bob traced 39.59、planar +17.10、env-off
  34.60/both-off 21.69；centre x300-450 -17.2、
  body-top -34.2 byte lum（133,78,50 vs bob
  162,114,76，更亮且去饱和）、body-mid -19.7、
  下身已超、env 对 body-top 贡献仅 +3.3。缺项：
  non-floor 只有 diffuse direct + env spec/diffuse，
  无 direct specular，而 body 解析材质 roughness
  0.25/clearcoat 0.6。未削 reflect、未抬曝光。
- 落地 `src/direct_spec.rt`：逐解析 area light
  GGX D×Smith G×Schlick F（F0=0.04+cc×0.04），
  lobe 按发射体角尺寸展宽 alpha_eff²=alpha²+r²/d²
  （有限 panel，无点光 D 峰），分配与 diffuse
  预算一致（πFDG/(4ndv)×weight×emit×att×body
  visibility），CPU 镜像+GLSL 单源，emitter 门控，
  地板排除（planar streak 已承载）。GPL 未抄。
- Factorial（SwiftShader 软件 Vulkan 非真 GPU
  854×480）：gain 0.35 body-top -30.4/centre
  -16.7/zone 40.32；1.0 body-top -25.4/centre
  -16.0/zone 40.84 但下身超 +15.5（拒）；定版
  0.6：body-top -34.2→-28.3、body-mid -16.8、
  centre -17.2→-16.5、x450-600 -7.6→-5.2、
  orange-mask lum 85.8→89.4（bob 100.6）、zone
  39.98→40.53 vs bob 39.59（超额是左 streak
  +12.7，本项未动它）、planar +17.57、env
  +4.77、p999 gap +37.7，reflect 肉眼可见
  （并排目检）、planar-off 无。selftest
  124→128、welcome 19、gpu_probe 6 全绿。
- 负向探针：gain 0 自测挂（base magnitude）；
  坏 ICD exit 3 loud BLOCKED、帧 mtime 不变。
- 残余：body-top -28.3（direct diffuse/gradient
  纹理标定，纹理采样 blocked）、centre -16.5、
  左 streak +12.7、mid halo -15.1/-19.8、SH
  extraction/volume bake blocked。帧只落
  build/，bob traced 唯一验收。

## SH extraction 真执行（线4，2027-01-02 本地实测）
- 诊断：同树基线精确复现 selftest 128、welcome
  19 checks、reflect+bloom zone 40.53 vs bob
  traced 39.59、planar +17.57、env +4.77。地板
  zone 已收敛，上半帧未收敛：full byte lum
  57.6 vs bob 70.4、upper y<300 67.8 vs 88.9、
  centre-body 100.7 vs 118.8、body-top
  (x480-620,y120-200) 65.7 vs 95.2、left/right
  mid halo -15.1/-19.8。env diffuse 此前是
  atlas roughness 0.7 采样（GGX 预滤波辐射，
  非 irradiance）×ENV_I 0.25（studio 环境强度）
  ×0.35——场景捕获辐射被当解析 studio env
  衰减。SH extraction/sum 为登记 blocked 项，
  正承载此项。未削 reflect、未抬曝光。
- 落地 `src/sh_extract.rt`：双探针真场景
  cubemap 六面（256² readback，与 atlas remap
  同 texel）L0+L1 SH 投影，逐 texel 立体角
  4/(e²(1+s²+t²)^1.5)，irradiance E(n) 余弦瓣
  因子 (π, 2π/3)，diffuse = albedo×(E/π)×
  SH_DIFFUSE_GAIN，影响权重混合双探针（与
  atlas select 同权重，select-off 只读探针1），
  地板/body 同读，env-off 臂恰零。CPU 参考 +
  GLSL 单源（系数注入常量），GPL 未抄。
  reflect_core floor_diffuse CPU mirror 同步
  新口径，旧 FLOOR_ENV_DIFFUSE_GAIN 删除。
  提取实测：探针1 L0 lum 0.1394、E/π up
  0.0478/down 0.0308；探针2 L0 0.1790、up
  0.0617/down 0.0393（方向性真，非平 ambient）。
- Factorial（SwiftShader 软件 Vulkan 非真 GPU
  854×480）：gain 0.6 zone 41.03、body-top
  66.2、full 57.8；gain 1.0（物理 E/π）zone
  41.46、body-top 66.5、centre x300-450
  -16.4→-15.7、full 58.1，但 cornerL
  +13.7→+14.7——SH diffuse 空间近均匀，
  抬 body 的同时抬已超的地板角落（捕获单次
  反弹无遮挡，panel 辐射与 direct-sum 重叠），
  两臂拒绝。定版 0.35：zone 40.53→40.76
  （+0.23 如实登记小回退）、on 40.16、
  planar-off 22.80、env-off 35.16 与 both-off
  21.76 与基线逐字不变、planar +17.36、env
  +5.00、interaction +3.96、p999 gap +37.9，
  reflect 肉眼可见（并排目检 panel streak +
  body 镜像，planar-off 无反射）；body-top
  65.7→65.9、full 57.6→57.7、centre -16.4
  不变、cornerL +14.0。机制替换近中性：
  旧采样量级与 E/π×0.35 接近，收益是
  irradiance 方向性与 blocked 出清，非均值。
  selftest 128→133（常数环境 E/π=L 能量守恒、
  立体角和 4π、半球方向性、坏输入 loud、
  gain 界）、welcome checks 19→21（双探针
  SH 门）、gpu_probe 6 全绿。
- 负向探针：gain 0 自测挂（sh gain/glsl）；
  坏 ICD exit 3 loud BLOCKED、帧 mtime 不变。
- 残余：body-top -29.3（direct diffuse/
  gradient 纹理标定）、centre -16.4、左
  streak +12.9、mid halo -15.0/-19.6、SH
  单次捕获无遮挡/无多次反弹（空间变化待
  volume probe）、roughness mix-to-SH
  specular、sunlight extraction、volume
  bake blocked。帧只落 build/，bob traced
  唯一验收。

## Superellipsoid body occluder 真机制（线4，2027-01-02 本地实测）
- 诊断：同树基线精确复现 selftest 134、welcome
  21、reflect+bloom zone 40.80 vs bob traced
  39.59、planar +17.38、env +5.04；centre
  x300-450 -16.3、body-top -29.0、right-mid
  halo -16.7、左地板 x0-150 +12.9 byte lum。
  body 分区 front 已超 bob（ratio 0.92-0.98）、
  top 欠（1.10-1.23）、side 欠（1.36-1.45），
  非增益缺陷。direct occluder 是为 turn clip
  yaw 加宽到 0.56 的 AABB，方角误影 body 自身
  圆角：side-front 点对 front fill visibility
  0.25、warm softbox 0.76、top-front edge
  0.80。另诊断 bob panel 在 x280-320、我们
  x160-200（场景 softbox -2.7 vs upstream
  -1.9，验收 preview 早于场景移动），centre/
  streak 偏移一部分是场景版本 skew，登记，
  不移 panel/camera 凑数。拒绝臂：aniso lod
  relief 0.25->0（zone 40.82 分区不变）、HG
  相函数 glare（洗 top-mid）、penumbra chord
  0.35->0.18（zone 42.01 vs 42.06 无收益）。
- 落地 reflect_core：occluder 改 body 自身
  superellipsoid 隐式形（centre (0,0,0.48)、
  half 0.5、指数 2/0.38 出自 gen.ml e=0.38），
  chord 32 采样 + smooth inside weight，
  CPU+GLSL 单一源，GPL 未抄。reflect_core
  头部历史压缩至本文，文件 953 行。
- 实测（SwiftShader 软件 Vulkan 非真 GPU
  854x480）：reflect+bloom zone 40.80->42.06
  vs bob 39.59（zone 回退如实登记：centre/右
  地板镜像与地板 diffuse 随去误影 body 上升，
  左 streak +13.0 不变是超额主体）、on
  41.46、planar-off 23.72、env-off 36.49、
  both-off 22.69、planar +17.74、env +4.98、
  interaction +3.94、p999 gap +37.9，reflect
  肉眼可见（并排目检）、planar-off 无反射；
  centre -16.3->-12.5、x450-600 -4.7->-1.5、
  body-top -29.0->-24.4、full -12.7->-11.6、
  right-mid -16.4。selftest 134->135、welcome
  21、gpu_probe 6 全绿。
- 负向探针：occluder half 回退 0.56 自测挂
  （superellipsoid occluder）；坏 ICD exit 3
  loud BLOCKED、帧 mtime 不变。
- 残余：centre -12.5（panel 场景版本 skew +
  body 标定）、body-top -24.4、左 streak
  +13.0、right-mid halo -16.4、clip yaw 与
  soup/occluder 均未 yaw、SH 空间变化/
  mix-to-SH specular/volume bake blocked、
  真 GPU 未验。帧只落 build/，bob traced
  唯一验收。深夜本地 commit 不 push。

## Irradiance volume grid bake 真机制（线4，2027-01-02 本地实测）
- 诊断：同树基线精确复现（第三跑；前两跑
  SwiftShader 在 8 线内存压力下 segfault，位置
  不定，登记）selftest 142、welcome 21、
  reflect+bloom zone 41.31 vs bob traced 39.59、
  planar +17.90、env +5.12、interaction +4.08；
  地板带 x0-150 +12.6、x150-300 +8.4、中心
  x300-450 -14.2、x450-600 -2.5、x600-854 +3.3
  byte lum，right-mid halo -12.8。env diffuse
  此前是双探针 influence 混合的 L0+L1 SH
  （sh_extract）：两个捕获点代表不了空间
  irradiance 场，左地板/中心镜像带/右地板读
  同一 diffuse env，而双探针 E/pi up 已差
  0.0478 vs 0.0617。volume bake 为登记 blocked
  项，正承载此空间项。未削 reflect、未抬曝光。
- 落地 `src/volume_bake.rt`（CPU 参考+GLSL
  单源）+ `src/welcome_volume.rt`（真捕获）：
  3x2x2 irradiance grid 覆盖 welcome 舞台
  （x[-1.8,1.8] y[-1.9,-0.9] z[0.3,0.9]），
  每节点真场景 cubemap 六面 48²（env off 入面、
  单次反弹无反馈）投影 L0+L1 SH
  （sh_extract::extract_sh），shDiffuse 三线性
  tent 权重混合节点系数（clamp local、无动态
  索引展开）后同一 E/pi x SH_DIFFUSE_GAIN。
  sphere probe 保留 specular select/parallax，
  volume 只承载 diffuse。GPL/BSL 未抄。
  节点 E/pi up 实测 min 0.0412（角落）max
  0.0881（中心前低节点）spread 0.0469，空间
  场真实；gate spread>0.005，塌缩/常数 bake
  loud 失败。select-off twin 此后只隔离
  specular select（SH 不再塌回探针1），
  delta abs_mean 0.000131->0.000106。
- 实测（SwiftShader 软件 Vulkan 非真 GPU
  854x480）：reflect+bloom zone 41.31->41.38
  vs bob 39.59（+0.07 小回退如实登记：diffuse
  项量级小，收益是空间机制出清非均值）、on
  40.72->40.79、planar-off 22.82->22.96、
  env-off 35.60 与 both-off 21.79 逐字不变
  （volume 被 env 双生隔离）、planar
  +17.90->+17.83、env +5.12->+5.19、
  interaction +4.08->+4.01、p999 gap +41.9
  持平，reflect 肉眼可见（并排目检 panel
  streak + body 镜像）、planar-off 无
  （bloom-planar-off p999 102.0 vs on 155.7）；
  地板带中心 -14.2->-14.1，其余带不变
  （+12.6/+8.4/-2.4/+3.3）。selftest
  142->147、welcome checks 21->22、gpu_probe
  6 全绿。代价登记：72 面捕获使 welcome
  shader lowering 86->305 次（无 module
  cache），运行时约 4x，cache 待后轮。
- 负向探针：权重改均匀 1/12 自测挂
  （volume spatial gradient）；坏 ICD exit 3
  loud BLOCKED、帧 mtime 不变。
- 残余：centre -14.1（panel 场景版本 skew）、
  左 streak +12.6/x150-300 +8.4、right-mid
  halo -12.8、surfel bake/mix-to-SH specular/
  sunlight extraction blocked、volume 无
  visibility/offset 修正、真 GPU 未验。帧只落
  build/，bob traced 唯一验收。深夜本地
  commit 不 push。

## Bloom pyramid tent/binomial filter pair 真机制（线4，2027-01-02 本地实测）
- 诊断：基线 sidecar（37356dc3）reflect+bloom zone
  41.38 vs bob traced 39.59、planar +17.83、env
  +5.19、interaction +4.01、bloom_floor +0.60、
  glow mean 0.02783 peak 0.6902 halo_px 41830
  floor_halo_px 18274、地板带 +12.6/+8.4/centre
  -14.1/-2.4/+3.3、right-mid halo -12.8 byte
  lum。本轮同树基线两次 SwiftShader segfault
  （8 线内存压、blur-rough draw 处、bloom 前，
  与改动无关登记），volume 节点 E/pi up
  min 0.0412 max 0.0881 spread 0.0469 逐数复现。
  机制缺陷：bloom 金字塔下采样是单次 bilinear
  fetch（2x2 box）、composite 每级单次 bilinear
  textureLod，核在 texel footprint 处硬截断，
  halo 能量堆在硬边 skirt 而非宽淡 falloff。
- 落地 reflect_bloom.rt（CPU+GLSL 单源，GPL/BSL
  未抄、未削 reflect/未调 intensity/权重）：
  下采样 separable binomial [1,3,3,1]/8 over
  4x4 源 texel（build_bloom_chain +
  bloom_downsample_glsl 16 taps），composite
  3x3 tent [1,2,1]/4/轴 +-1 level texel
  （sample_bloom_tent + bloom_composite_glsl
  45 taps）；能量守恒、常数不变、权重 partition
  unity。welcome_shaders 改 wrapper（1000->966
  行），welcome_bloom 传源尺寸。
- 实测（SwiftShader 软件 Vulkan 非真 GPU
  854x480，welcome 第二跑 exit 0、checks 22）：
  glow mean 0.02783->0.02789、peak
  0.6902->0.6715、halo_px 41830->52959、
  floor_halo_px 18274->24161、floor glow mean
  0.00486->0.00612、refl floor contrib +0.00361
  持平、cpu glow mean 0.02802 peak
  0.6897->0.6734（GPU/CPU mean 差 <1%）；
  reflect+bloom zone 41.38->41.59 vs bob 39.59
  （+0.21 回退如实登记：bloom_floor
  +0.60->+0.80，halo 变宽把能量送进地板带）、
  on/planar-off/env-off/both-off 逐数不变
  （40.79/22.96/35.60/21.79，factorial 隔离）、
  planar +17.83 env +5.19 interaction +4.01
  不变、p999 gap +41.9 持平、reflect 肉眼可见
  （bloom-planar-off p999 102.1 vs on 155.0，
  planar-off 无反射）；地板带 +12.85/+8.94/
  centre -14.13/-1.98/+3.37（左 streak 变差
  +0.25/+0.54 登记、x450-600 向 bob +0.42）。
  selftest 147->149、gpu_probe 6 全绿。
- 负向探针：box/bilinear 回退自测挂（tent halo
  width/peak 对照旧形重算）；坏 ICD exit 3 loud
  BLOCKED、帧 mtime 不变。
- 残余：centre -14.1（panel 场景版本 skew）、
  左 streak +12.85/+8.94、right-mid halo 仍欠、
  zone +2.00 over bob、surfel bake/mix-to-SH
  specular/sunlight extraction blocked、volume
  无 visibility/offset、真 GPU 未验。帧只落
  build/，bob traced 唯一验收。深夜本地 commit
  不 push。

## Volume visibility/offset 真机制（线4，2027-01-02 本地实测）
- 诊断：同树基线精确复现 selftest 150、welcome
  checks 22、reflect+bloom zone 41.59 vs bob
  traced 39.59、planar +17.83、env +5.19、
  interaction +4.01；地板带 x0-150 +12.85、
  x150-300 +8.94、centre x300-450 -14.13、
  x450-600 -1.98、x600-854 +3.37，right-mid
  halo -13.24、left-mid -14.39、body-top
  -24.58 byte lum。登记残余「volume 无
  visibility/offset」可真做：volume diffuse
  是表面点 plain trilinear，grid y 只在相机侧
  clamp，body 后方地板/表面读穿 body 的节点
  （leak），表面点读自身表面另一侧节点。
- 落地 volume_bake.rt（CPU+GLSL 单源，GPL/BSL
  未抄）：采样点沿 normal offset
  VOLUME_NORMAL_OFFSET=0.15（0.25×最小格距
  z 0.6）；每节点 tent 权重×segment visibility
  （analytic ellipsoid chord，centre/half/
  penumbra 0.35 同 direct_light occluder，
  ellipsoid 内切 superellipsoid、角部少遮登记
  近似），visible weight 重归一化（常数 grid
  精确不变），全遮挡 fallback plain blend 不
  黑；零权重节点跳过 visibility。legacy mode
  精确旧形作 A/B twin（welcome 新增
  volume-vis-off variant + diff x32 证据帧）。
  首版用 direct 32-sample pow bodyVisibility
  逐节点内联，composite 24854 words 在
  SwiftShader segfault 两次（8 线内存压），改
  analytic chord 后 composite 25762 words 真跑
  通（words 含新 variant 计数口径变化登记）。
- 实测（SwiftShader 软件 Vulkan 非真 GPU
  854x480）：vis delta mean -0.000011、abs mean
  0.000011、12807px（>0.0001；门 ~55% 实测
  6e-6/7000px）；zone 41.59->41.58 vs bob
  39.59，on 40.79->40.78、planar-off
  22.96->22.95、env-off 35.60/both-off 21.79
  md5 与基线逐字不变（隔离），planar +17.83
  持平、env +5.19->+5.18、interaction +4.01、
  p999 gap +41.9，reflect 肉眼可见（并排目检
  panel streak+body 镜像）、planar-off 无反射、
  bloom glow mean 0.02789/halo 52959 持平非零。
  地板带基本不变（centre -14.13、左 streak
  +12.85/+8.94；x450-600 -1.98->-2.00、
  right-mid -13.24->-13.27 小回退登记：leak
  去除是暗化项，diffuse 量级小，收益是机制
  出清非均值）。selftest 150->152（leak oracle
  body 后点 vis 读右节点、offset oracle、常数
  不变、零 normal loud、GLSL pin）、welcome
  checks 22->23、gpu_probe 7 全绿。
- 负向探针：OFFSET 清零自测挂（volume
  visibility offset，exit 1，已还原）；坏 ICD
  exit 3 loud BLOCKED、帧 mtime 不变。
- 残余：centre -14.13（panel 场景版本 skew）、
  左 streak +12.85/+8.94、right/left-mid halo
  -13.27/-14.39、zone +2.00 over bob（左右超/
  中心欠抵消）、surfel bake/sunlight
  extraction blocked、visibility ellipsoid
  角部少遮、单 bounce 无二次反弹、真 GPU
  未验。帧只落 build/，bob traced 唯一验收。
  深夜本地 commit 不 push。

## GGX prefilter pdf-lod footprint 真机制（线4，2027-01-02 本地实测）
- 诊断：登记残余「GGX 预滤波源采样无 pdf lod bias」。
  每重要性样本点采 mip0，但 mip3/4 粗糙度
  （0.525/0.7）单样本代表立体角
  Omega_s=1/(N·pdf)（pdf=D(h)/4，V=N）约为
  128² 八面体 texel（Omega_p=4pi/128²）的
  16–60 倍，64 个点采把 panel 边缘混叠进
  粗 mip（估计方差问题；归一化使常数环境
  两种形式都精确）。地板带基线（build 帧
  分区）：x0-150 +12.85、x150-300 +8.94、
  centre -14.13、x450-600 -2.00、x600-854
  +3.37、zone +2.00 over bob traced，左
  streak/centre 含 panel 场景版本 skew 登记，
  本节不移 panel/camera、不削 reflect。
- 落地 `ggx_convolve.rt`（CPU+GLSL 单源，
  GPL/BSL 未抄）：每样本 4-tap 对角 footprint，
  半径 = 0.5·2^lod-0.5 texel，
  lod=clamp(0.5·log2(Omega_s/Omega_p),0,4)；
  手工 mip footprint（GPU 源 view 只有 mip0、
  目标 mip 同 image，textureLod 源链会
  feedback）。mip1 粗糙度 lod 恰 0（锐瓣
  精确），rough 0.35 lod~0.97、0.7 lod~2.97。
  selftest 152->154（lod 形/半径/GLSL pin +
  oracle：spike 场 extent128 rough0.7 五方向，
  64 样本 footprint 形 RMS 误差 < 64 样本
  point 形对 8192 样本 point 参考）。
- 实测：CPU exec sun lum rough0.35
  2.501->2.529、rough0.7 0.764->0.743；
  gpu_probe 7 checks 全绿（SwiftShader 软件
  Vulkan 非真 GPU）：convolve mip4 err mean
  0.00017->0.00103/max 0.0032（footprint tap
  跨八面体接缝更多，CPU fold vs GPU clamp
  差放大，登记）、sun mip4 0.897、sample err
  mean 0.00027、reflect contrib GPU/CPU
  0.1159/0.1159 未削。welcome scene atlas
  GGX peak mip0 2.649/mip1 1.779/mip4 0.161、
  mean 0.0423/0.0421/0.0431，probe2 peak
  mip4 0.195/mean 0.0515，planar capture
  orange 22121/teal 12540。
- 负向探针：footprint 半径清零自测挂
  （ggx convolve pdf lod footprint，已还原）；
  坏 ICD exit 3 loud BLOCKED、帧 mtime 不变。
- Blocked/残余（如实登记）：welcome 主帧
  本轮未出——SwiftShader 在 composite/main
  draw（25762 words）segfault 三次，同树
  基线（改动前）同点 segfault 一次，8 线
  内存压（available ~0.5G），非本节引入；
  welcome checks/zone/bloom 本轮未验，
  不冒充。centre -14.13、左 streak
  +12.85/+8.94、mid halo、surfel/sunlight
  extraction blocked、真 GPU 未验。帧只落
  build/，bob traced 唯一验收。

## EnvAtlas 二次反弹烘焙 + module cache（线4，2027-01-02 本地实测）
- 诊断：同树基线 welcome 在 composite draw
  （25762 words）SwiftShader segfault 复现
  （exit 139，8 线内存压 available ~0G），与上轮
  登记一致；地板带旧帧 centre -14.13、左 streak
  +12.85/+8.94 为 panel 场景版本 skew（场景
  softbox -2.7/camera 0.85,-3.6 vs bob preview
  -1.9/1.1,-5），不移 panel/camera 凑数。本节选
  envAtlas 真烘焙：scene atlas 此前单次反弹
  （capture face env 恰关，atlas 内 body 只有
  direct、无 env bounce），且 305 次 lowering /
  1905272 words 中大量重复源（volume bg 同源
  72 次、node frag 每节点 6 次），pipeline/
  layout/descriptor 累积到 teardown 不销毁。
- 落地：`src/env_bake.rt`（CPU 参考：迭代烘焙
  收敛 oracle 全混合 enclosure 闭式不动点
  mean/(1-albedo)、bounce gain 物理门
  0<gain<0.5、坏输入 loud）；welcome 双探针
  bounce1 direct-only -> bounce2 以 bounce1
  atlas+SH 喂 env term 真重捕获六面
  （welcome_cube::capture_env_bake，编排自
  welcome_exec 拆出守 1000 行，exec 975 行）；
  `welcome_chain` module cache（stage+精确源
  文本键，改常量不可能命中旧 module）+
  per-pass pipeline/fb/layout/descriptor/
  raster pass 在同步 fence wait 后即销毁。
  GPL/BSL 未抄，未削 reflect、未抬曝光。
- 实测（SwiftShader 软件 Vulkan 非真 GPU
  854×480）：env bake bounce1 mean0
  0.0423/0.0535 -> bounce2 0.0424/0.0536，
  gain +0.0022/+0.0024（小如实登记：face
  shading env 权重小、panel emitter 门控、
  floor face 固定 diffuse 分支），sh_up
  0.0481->0.0481（4 位同、门内严格大于）；
  lowerings 305->139、cache_hits 252、
  shader_words 1905272->590243（pass 请求
  总数 391 含 bounce2 新增），welcome 首跑
  exit 0 全程跑完（基线 composite 同点
  segfault）；拆分后重跑在更晚的 parallax-off
  draw 又 segfault 一次（8 线内存压间歇，
  available ~0G），cache 降压未根治，登记。
  reflect+bloom zone 41.58 vs bob traced
  39.59 持平、on 40.78、planar-off 22.95、
  env-off 35.60、both-off 21.79、planar
  +17.83、env +5.18、interaction +4.01、
  bloom glow mean 0.02789/halo 52958 非零，
  reflect 肉眼可见（并排目检 panel streak +
  body 镜像）、planar-off 无反射（bloom
  p999 102.0 vs on 155.0）；地板带
  +12.87/+8.93/centre -14.13/-1.99/+3.36
  基本不变（本节不治 skew）。selftest
  154->159、welcome checks 23->32（bounce
  双捕获各 +4 门 + gain 门）、gpu_probe 7
  全绿。
- 负向探针：ENV_BAKE_BOUNCES 改 1 自测挂
  （env bake bounces，exit 1，已还原）；坏
  ICD exit 3 loud BLOCKED、帧 mtime 不变。
- 残余：centre -14.13/左 streak +12.87/
  +8.93（panel 场景 skew）、zone +2.00 over
  bob、bounce 深度 2（尾项几何收敛登记）、
  volume grid 仍单次反弹、floor face 在
  cubemap capture 内固定 diffuse 分支不吃
  env、surfel/sunlight extraction blocked、
  真 GPU 未验。帧只落 build/，bob traced
  唯一验收。
