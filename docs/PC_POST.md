# PC_POST — PlayCanvas CameraFrame post 链（线7，playcanvas 分支）

> 来源：playcanvas/engine（MIT）本地参考
> `~/workspace/refs/playcanvas/src/extras/render-passes/`
> （camera-frame.js / camera-frame-effect.js /
> frame-pass-camera-frame.js / constants.js）与
> `src/extras/effects/{taa,bloom,ssao,volumetric-fog}/`，
> 2026-12-31 读。语义复刻，不抄代码/资产。
> 实现：`crates/hb_pc_post/`（params.rt 参数面 +
> chain.rt pass 链构建 + selftest.rt）。
> **fastpl 非验收**：本链是实时近似面，帧永不进
> preview/画廊/相似度/verify；bob traced 唯一验收真相。

## 1. 帧阶段与 compose 槽

帧阶段（effect 的 passes 按阶段挂，阶段内按注册序）：

```
preScene → scene → postOpaque → postScene → resolve
→ postResolve → compose → after
```

compose 是单个全屏 pass，槽序（constants.js composeSlots
+ tonemap 锚点）：`scene → hdr → tonemap → ldr → output`。
同槽多 effect 在同一 compose pass 内按注册序调用，
不额外花全屏 pass。

内置注册序（camera-frame.js 构造器，`BUILTIN_ORDER`）：

```
taa, fringing, cas, dof, ssao, volumetricFog, bloom,
colorEnhance, grading, colorLUT, vignette
```

| effect | 阶段/slot | active 条件（上游） |
|---|---|---|
| taa | resolve（无 slot） | enabled |
| fringing | compose scene | enabled && intensity>0 |
| cas | compose scene（fringing 后，防 R/B 重采样丢锐化） | enabled && sharpness>0 |
| dof | compose hdr（+postResolve 模糊 pass） | enabled |
| ssao | combine: postScene buffer + compose hdr；lighting: preScene（需 prepass depth） | enabled && type≠none |
| volumetricFog | postScene 三 pass（无 slot） | enabled && 透视 && 有可用光 |
| bloom | postResolve blur + compose hdr | enabled && intensity>0 && hdr≠RGBA8 |
| colorEnhance/grading | compose hdr | enabled |
| colorLUT/vignette | compose ldr | lut 有纹理 / intensity>0 |

## 2. volumetric fog 三 pass（postScene 内）

1. **主 raymarch**：scale×场景 RT（默认 0.5，钳 0.25–1，
   floor 取整）格式偏好 [RGBA16F, RGBA32F]、RGBA8 回退，
   rgb=inscatter、a=transmittance，清屏 (0,0,0,1)；
   **effect active 时恒运行**——无方向光（仅 local 灯）时
   是 ambient-only，但仍写 transmittance alpha 供后两
   pass（本轮修正：旧链无方向光时漏主 pass）。方向光
   内散射 + 环境项，深度截断 maxDistance，T<0.005 早退
   （分析见 docs/PLAYCANVAS_FOG_ANALYSIS.md，march 本体
   在 hb_volumetric_fog）。
2. **局部灯 raymarch**：每盏 omni/spot 一个屏幕包围 quad，
   只在灯体积内步进，**加色**进同一雾纹理（blend
   rgb ONE/ONE、alpha ZERO/ONE：只加 inscatter，不动
   transmittance）；要求 clustered lighting，否则上游
   警告并忽略——本链 builder 出 loud note，不静默丢。
3. **combine**：全分辨率深度感知上采样，blend rgb
   ONE/SRC_ALPHA + alpha ZERO/ONE：
   `scene×transmittance + inscatter`，scene alpha 保留。

顺序后果：fog 在 postScene 先于 TAA resolve（雾噪声被
时域累积平滑；noise offset 仅 TAA 开时按
`(frame%16)×0.618034` 轮换，local pass 共用同一偏移）
与 bloom（亮光柱进 bloom）；SSAO combine buffer 在 fog
之前（注册序）。

## 2b. pass 级计划（passes.rt，本轮深化）

对照 `src/scene/graphics`（render-pass floor resize、
getRenderableHdrFormat 偏好）+ `src/extras` 三 effect
pass 本体，CPU 参考数学/尺寸/计数，GPU 执行仍归
hb_gpu/fastpl：

- **frame resources 派生**：depth（taa/dof/ssao-combine/
  fog）、prepassDepth（ssao-lighting）、sceneColorHalf
  （bloom 非 highQuality / dof）、sceneColorGrab
  （sceneColorMap）、sceneTarget（fog）；disabled 帧全无。
- **TAA**：Halton(2,3) 128 长序列（index=renderVersion
  %128，entry i=halton(i+1)），投影偏移
  `jitter×(2·offset−1)/targetSize`；camera jitter =
  active effect 的 cameraJitter 最大值（建模内仅 TAA），
  disabled 复位 0。history 双缓冲 ping-pong、至少半浮点
  （[RGBA16F, RGBA32F] 偏好、场景格式回退，RG11B10 小
  步进会舍入停滞），upscale 时 history=target 尺寸否则
  =scene 尺寸。resolve blend：基 0.05、upscale
  0.1×currentWeight、history 运动 32px 内 ramp 到 0.5、
  history UV 出界取当前帧 1.0；3×3 邻域 clamp
  （premultiplied）+ reversible-tonemap 空间按显示曝光
  混合（clamp 参考数学已落，混合归执行器）。
- **bloom**：源=sceneColorHalf，highQuality=全分辨率
  scene + blurLevel+1 + 首 down 去 invalid 像素且不需
  half 资源。levels=clamp(floor(log2(min(源宽,源高))),
  1, blurLevel)，down=levels（逐级 floor 半尺寸）、
  up=levels−1 加色。软膝 prefilter 仅 threshold>0 且只
  在首个 downsample（half 场景与 dof 共享须保持干净），
  knee=threshold/2，scale 参考公式已落（亮部保留
  (lum−threshold)/lum）；levels/prefilter 开关变化才
  重建 pass，threshold 值变化只更新 uniform。
- **fog**：三 pass 计划（尺寸/格式/blend/steps/noise
  offset）+ combine 参考数学，见 §2。

## 2c. 执行计划面（exec.rt + uniforms.rt，线3 深化）

GPU 执行仍 **blocked**（本 crate 不编译/不运行 shader，
plan 恒 `executed=false`，校验器拒绝声称已执行的 plan）；
深化的是执行器可直接消费的计划面：

- **RT 分配/生命周期/依赖边**（exec.rt）：chain pass 展开为
  执行 pass（SSAO blur H/V 对、sceneColorHalf downsample、
  bloom down/up 逐 mip），每资源一条分配（尺寸/格式/字节：
  fog 半分辨率 RGBA16F 偏好、SSAO 上游 R8、history 至少
  半浮点、bloom 逐 mip、depth 建模 R32F），生命周期 =
  首写..末访问（exec pass 下标），依赖边 = 读者←最近先行
  写者，transient 总字节 + peak live 字节，alias 候选
  （生命周期不交叠且同尺寸同格式）只报告不应用。
  `validate_exec_plan` 独立复算：read-before-write、未声明
  feedback loop（blend 目标须声明 read_write）、字节/生命
  周期篡改、依赖边缺失一律大声失败。history read 是
  persistent 种子（上帧写入），无帧内写者合法。
- **std140 uniform 打包**（uniforms.rt，偏移钉死+回读探针）：
  fog main 112B（uFogParams/uFogScatterParams/tint+
  extinction/ambient/lightColor/lightDir/projScale，曝光
  缩放与无方向光 ambient-only 打包照上游：lightColor=0、
  dir=(0,1,0)、shadowIntensity=1）、fog local 48B
  （uVolMarchParams 的 extinction 位与 main 的
  shadowIntensity 位不同，照上游）、combine 16B
  （uFogTextureSize 形）、bloom 32B（intensity/threshold/
  knee/prefilter + 源尺寸）、TAA 48B（jitters cur/prev、
  taaExposure 无 tonemap 时=1、base blend、history 尺寸）、
  SSAO 80B（上游 execute() 全部派生量：positionParams、
  spiralTurns=10、angleIncCosSin、bias=0.001、peak=0.1r、
  intensity'=2·(peak·2π)·intensity/samples、
  projectionScaleRadius 等；radius=0 上游 1/r² 除零，
  本层大声拒绝）。相机矩阵/阴影 palette/逐灯 rect 等
  执行器场景状态不在参数块内，登记残余。
- **CPU 参考求值**（执行器逐 texel 对拍靶）：HG phase
  （4π=12.56637 照上游）、高度密度、fog main march
  （深度截断 rayLength、T<0.005 早退；解析解对拍：
  T=exp(−ext·density·L)）、bloom compose
  `color+bloom·intensity`、SSAO combine `color·ao`、
  TAA 邻域 clamp 后 mix。
- **契约登记**（`CONTRACT_REGISTRY`，6 条，executed_here
  全 false）：fog main/local/combine 与 SSAO 在 hb_gpu 有
  执行器但**语义分歧登记**（sigma/albedo vs density/
  extinction、fog 尺寸 ceil vs floor、逐灯 quad 加色 vs
  march 内灯数组、combine 内 TAA EMA α=0.2 vs 独立 TAA
  pass、SSAO 固定 16-tap 半球+米制半径 vs PC 螺旋地平线
  samples 参数+R8、blur 对/lighting 消费不在 hb_gpu
  契约内、早退 T 0.01 vs 0.005）；**bloom 与 TAA 无执行
  器，blocked**（hb_post_process bloom 只是 Bevy 配置+
  bob 标量映射、mip 链未抄；hb_gpu fog_chain EMA 只是
  fog composite 历史、非通用 TAA resolve）。PC 参数直喂
  hb_gpu 会改画面，不冒充已接通。

## 3. 参数面（params.rt，默认值=上游字段默认）

- **rendering**：renderFormats 偏好
  [RG11B10F, RGBA16F, RGBA32F]、RGBA8 回退（自动关
  bloom）；stencil=false；renderTargetScale 0.1–1 默认 1
  （post 同比缩放）；samples 1–4 默认 1（TAA 时通常 1，
  同开可但更贵，builder 出 note）；sceneColorMap/
  sceneDepthMap=false；toneMapping 默认 Linear
  （Linear/Filmic/Hejl/ACES/ACES2/Neutral/None/AgX/
  AgX-Punchy）；sharpness 0–1 默认 0（转发 CasEffect）。
- **taa**：enabled=false、jitter=1（上游文档范围 0–1，
  本轮修正旧校验 0–4）、upscale=false。
- **bloom**：intensity=0（默认即 inactive，上游文档范围
  0–0.1，本轮修正旧校验 0–16）、blurLevel=16、
  threshold=0、highQuality=false。
- **ssao**：type=none、blurEnabled=true、randomize=false、
  intensity=0.5、radius=30、samples=12、power=6、
  minAngle=10、scale=1。
- **volumetricFog**：enabled=false、localIntensity=1、
  localSteps=12（2–64）、tint=白、density=0.01、
  heightBase=0、heightFalloff=0.05、extinction=1、
  anisotropy=0.6（0–0.95）、intensity=1、ambient=白×0.02、
  maxDistance=300、steps=24（4–128）、scale=0.5（0.25–1）。
- **SSR：上游无此 effect**（src/extras/effects/ 全表核过：
  auto-exposure/bloom/cas/color-enhance/color-lut/dof/
  fringing/grading/lens-flare/smaa/ssao/taa/vignette/
  volumetric-fog）。登记 **BLOCKED**：`ssr.enabled=true`
  大声失败，不静默丢、不假装。若将来实现，建议槽位
  postScene（需 depth+normal+scene color grab）、TAA
  resolve 前以便时域累积——仅登记，未实现。

校验大声失败（越界/NaN），不静默 clamp；上游 use-site
clamp 的字段（anisotropy/scale）在校验层按 clamp 后
范围拒绝越界输入，口径在 params.rt 注释。

## 4. 自测

`ocaml -I tools crates/hb_pc_post/probe.ml`（仓根，
Rattle --unproved + 预编译 std）：selftest 113 项
（35→63→113，线3 exec/uniforms +50，lib 根探针同数）——注册序表、默认值、默认链 7 pass、全链顺序
（ssao buffer→fog main→local→combine→TAA→bloom blur→
HDR compose→tonemap→LDR）、fog 半分辨率 march/全分辨率
combine、lighting SSAO prepass 在 scene 前、RGBA8 关
bloom+note、非 clustered 忽略 local+note、ortho 关 fog、
disabled 帧 2 pass、负向探针（steps/anisotropy/samples/
rtScale/jitter>1/bloom intensity>0.1 越界、SSR enabled、
NaN 均拒绝）；新增 passes 面：floor 尺寸、frame
resources 派生（含 HQ 免 half）、Halton/jitter 偏移、
history 格式偏好/ping-pong/upscale 尺寸、blend 因子
四情形、bloom levels/尺寸链/HQ blurLevel+1/prefilter
重建/软膝 scale、fog 三 pass 计划/blend/noise 轮换/
local-only 主 pass 保留/combine 数学。线3 新增
selftest_exec 面：exec 展开 32 pass、RT 格式/字节/生命
周期、依赖边最近写者、disabled/lighting/blur-off/RGBA8
计划形、alias 候选、负探针（声称执行/字节篡改/生命周期
篡改/丢边/未声明 feedback/read-before-write 全拒绝）、
fog/bloom/TAA/SSAO uniform 偏移回读与派生量、CPU 参考
解析对拍、契约登记 4 分歧+2 blocked。已接
tools/build.ml + hb_cli selftest（deps core,std）。

## 5. 残余

- fringing/cas/dof/colorEnhance/grading/colorLUT/vignette
  只带 enable 标志保序，完整参数面未抄。
- 无 GPU 执行：pass 描述 + passes.rt 计划（尺寸/计数/
  blend/参考数学）+ exec.rt 分配/生命周期/依赖 +
  uniforms.rt 打包/CPU 参考是调度面，shader 执行归
  hb_gpu/fastpl 线且语义分歧已登记（§2c 契约表）；
  bloom/TAA 无执行器 blocked。TAA 重投影/Catmull-Rom
  历史采样、bloom 13-tap downsample 核、fog march 本体
  （hb_volumetric_fog）、SSAO 采样核、相机矩阵/阴影
  palette/逐灯 uniform 场景状态未实现，不冒充已渲染。
- SSR blocked（见 §3）；auto-exposure/smaa/lens-flare
  非 CameraFrame 内置，未登记进链。
- debug view（scene/depth/ssao/bloom/…）未建模。
