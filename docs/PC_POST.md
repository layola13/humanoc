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

1. **主 raymarch**：scale×场景 RT（默认 0.5，钳 0.25–1）
   RGBA16F，rgb=inscatter、a=transmittance；方向光内散射
   + 环境项，深度截断 maxDistance，T<0.005 早退（分析见
   docs/PLAYCANVAS_FOG_ANALYSIS.md，march 本体在
   hb_volumetric_fog）。
2. **局部灯 raymarch**：每盏 omni/spot 一个屏幕包围 quad，
   只在灯体积内步进，**加色**进同一雾纹理（只加
   inscatter，不动 alpha）；要求 clustered lighting，
   否则上游警告并忽略——本链 builder 出 loud note，
   不静默丢。
3. **combine**：全分辨率深度感知上采样，
   `scene×transmittance + inscatter`。

顺序后果：fog 在 postScene 先于 TAA resolve（雾噪声被
时域累积平滑，IGN 偏移逐帧轮换）与 bloom（亮光柱进
bloom）；SSAO combine buffer 在 fog 之前（注册序）。

## 3. 参数面（params.rt，默认值=上游字段默认）

- **rendering**：renderFormats 偏好
  [RG11B10F, RGBA16F, RGBA32F]、RGBA8 回退（自动关
  bloom）；stencil=false；renderTargetScale 0.1–1 默认 1
  （post 同比缩放）；samples 1–4 默认 1（TAA 时通常 1，
  同开可但更贵，builder 出 note）；sceneColorMap/
  sceneDepthMap=false；toneMapping 默认 Linear
  （Linear/Filmic/Hejl/ACES/ACES2/Neutral/None/AgX/
  AgX-Punchy）；sharpness 0–1 默认 0（转发 CasEffect）。
- **taa**：enabled=false、jitter=1、upscale=false。
- **bloom**：intensity=0（默认即 inactive）、blurLevel=16、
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
Rattle --unproved + 预编译 std）：selftest 35 项——
注册序表、默认值、默认链 7 pass、全链顺序
（ssao buffer→fog main→local→combine→TAA→bloom blur→
HDR compose→tonemap→LDR）、fog 半分辨率 march/全分辨率
combine、lighting SSAO prepass 在 scene 前、RGBA8 关
bloom+note、非 clustered 忽略 local+note、ortho 关 fog、
disabled 帧 2 pass、负向探针（steps/anisotropy/samples/
rtScale 越界、SSR enabled、NaN 均拒绝）。

## 5. 残余

- 未接 tools/build.ml / hb_cli（协调者 seam；本节只加
  crates/hb_pc_post + 本文档）。建议 deps [core, std]，
  hb_cli selftest 加一行 run_dbg。
- fringing/cas/dof/colorEnhance/grading/colorLUT/vignette
  只带 enable 标志保序，完整参数面未抄。
- 无 GPU 执行：pass 描述（阶段/槽/分辨率/深度需求）是
  调度面，shader 执行归 hb_gpu/fastpl 线；TAA history、
  bloom mip 链、SSAO 采样核未实现。
- SSR blocked（见 §3）；auto-exposure/smaa/lens-flare
  非 CameraFrame 内置，未登记进链。
- debug view（scene/depth/ssao/bloom/…）未建模。
