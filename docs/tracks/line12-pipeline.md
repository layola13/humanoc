# 线12 pipeline：bevy_core_pipeline / post_process / anti_alias → hb_core_pipeline + hb_post_process

状态：本节新建两 crate（配置面 + pass 组织 + bob 映射 + 负向探针），
**未编译、未接 build.ml、未 git**（协调者统一接线/编译/提交）。
抄完 ≠ 一致 ≠ 能跑；selftest 计数是探针条数，不是已通过数。

归属：bevy 三 crate 为 MIT/Apache-2.0 双许可，本线抄其组织与
配置语义（schedule 链、pass 槽位、组件字段/默认值/预设），
保留此归属声明。wgpu 管线/bind group/shader 不抄（AGENTS.md：
底层用 bob 替换）。参考只读
`~/workspace/refs/bevy/crates/{bevy_core_pipeline,bevy_post_process,bevy_anti_alias}`；
bob 面以 `bob/src/spec.txt` @scene render(...) 与 @cli 为准。

## 取（本节抄了什么）

### hb_core_pipeline（`crates/hb_core_pipeline/src/`，1301 行 / 7 文件）

- `schedule.rt`：Core3dSystems 四集链
  Prepass → MainPass → EarlyPostProcess → PostProcess（bevy
  `configure_sets(...).chain_weak()`），X-macro 清单宏单一数据源；
  Core3d 标签。camera_driver/submit/swapchain 无对应执行体
  （bob 单进程整场景求值，帧行走归 hb_render RenderApp）。
- `passes.rt`：Core3d pass 表 11 项及槽位——prepass 四链
  （early/late × 普通/deferred）、copy_deferred_lighting_id
  （Prepass 后 MainPass 前、集外）、msaa_writeback（MainPass 前）、
  main_opaque/transparent（MainPass 链）、oit_resolve
  （transparent 后）、tonemapping（PostProcess 锚点）、
  upscaling（PostProcess 集后）。
- `tonemapping.rt`：Tonemapping 10 变体（None/Linear/Reinhard/
  ReinhardLuminance/AcesFitted/AgX/SomewhatBoringDisplayTransform/
  TonyMcMapface/BlenderFilmic/KhronosPbrNeutral，取自 pipeline
  match 与 LUT 选择 match）、DebandDither 2 变体、is_enabled、
  requires_lut（TonyMcMapface/BlenderFilmic）、
  check_tonemapping_none 两条 bevy 警告原文语义。
- `msaa.rt`：Msaa Off/Sample2/Sample4/Sample8 + samples()/
  from_samples()、check_msaa_deferred（deferred 强制 Off +
  bevy 警告，镜像 bevy 自动修正）。
- `bob_map.rt`：BobRenderSpec（size/spp/fast/preview +
  tonemapping/dither/msaa 随行校验）→ render(...) 参数表 +
  eval argv 片段（--fast/--preview/--spp/--size）。
  边界镜像 hb_plugins_bob snapshot（非零、≤8192×4096 像素、
  spp 1..=65536）。
- `lib.rt`：CorePipelinePlugin 子插件表 8 项（Core2d 除外）
  及状态。

### hb_post_process（`crates/hb_post_process/src/`，1179 行 / 6 文件，依赖 hb_core_pipeline）

- `bloom.rt`：Bloom 8 字段、BloomPrefilter 2 字段、
  BloomCompositeMode 2 变体、4 预设（NATURAL=默认 /
  ANAMORPHIC / OLD_SCHOOL / SCREEN_BLUR）bevy 原值；
  #[require(Hdr)] 校验；字段范围校验。
- `fxaa.rt`：Fxaa 3 字段 + Sensitivity 5 变体，bevy 默认
  （enabled/High/High）与 shader-def 拼写。
- `taa.rt`：TemporalAntiAliasing{reset}（默认 true）、
  required 组件 4 项（TemporalJitter/MipBias/DepthPrepass/
  MotionVectorPrepass）、MSAA 必须 Off 校验。
- `passes.rt`：post pass 表 9 项槽位（taa@EarlyPostProcess；
  motion_blur<bloom<dof<effect_stack、auto_exposure 均在
  tonemapping 前；fxaa/smaa 在其后；cas 在 fxaa/smaa 后）+
  合并全序 20 pass（11 core + 9 post）。
- `config.rt`：PostProcessConfig 组合校验 + 严格 bob 降级
  （核心参数表 + bloom=<intensity>）。
- `lib.rt`：PostProcessPlugin 5 项 + AutoExposurePlugin
  （不在 bevy PostProcessPlugin 列表内，单独登记防静默丢失）
  + AntiAliasPlugin 5 项（含 feature 门控 DlssPlugin）= 11 项。

## bob 映射（exact / approximate / blocked，不假装）

bob 只有这些旋钮：`render(size=(w,h), spp=N,
tonemap=aces|filmic|agx|none, bloom=auto|0..1, fast=false, …)`
与 `bob eval --fast --preview --spp N --size WxH`。
--fast 是 drawn 模式（无光追），--preview 是 400px/8spp；
spp 是路径追踪每像素采样，**不是 MSAA、不是 TAA 累积**。

| 配置 | bob 对应 | 口径 |
|---|---|---|
| size / spp / fast / preview | render(size/spp/fast) + eval --size/--spp/--fast/--preview | exact |
| Tonemapping::None | tonemap=none | exact |
| AcesFitted / AgX / BlenderFilmic | tonemap=aces / agx / filmic | approximate（曲线未证同 bevy fitted/LUT 版） |
| Linear/Reinhard/ReinhardLuminance/SomewhatBoringDisplayTransform/TonyMcMapface/KhronosPbrNeutral | 无 | **blocked**（6/10，严格降级大声失败） |
| DebandDither::Enabled | 无 | blocked（Disabled 为 exact no-op） |
| Msaa::Sample2/4/8 | 无（spp 不是 MSAA） | blocked（Off 为 exact） |
| Bloom intensity 0..1 | bloom=<k>，k=min(1,2*scattered) 校准换算（docs/BLOOM_CALIBRATION.md，NATURAL→0.3） | approximate（0 为 exact）；Additive 总量需 k>1 时 blocked |
| Bloom 其余字段偏离 NATURAL | 无 | blocked_fields 逐项报，严格降级拒绝 |
| Fxaa enabled | 无（spp/denoise 不是 FXAA） | blocked（disabled 为 exact） |
| TemporalAntiAliasing 存在 | 无（无时域历史/运动向量） | blocked |
| MainPass（opaque+transparent） | bob 整场景求值 | bob-backed（2 pass） |
| prepass/deferred/OIT/writeback/upscaling/motion_blur/dof/effect_stack/auto_exposure/smaa/cas | 无 | blocked（pass 表登记） |

邻近旋钮不冒充 pass：bob `lens=`（暗角/色散/颗粒）≠
effect_stack，`exposure=` 自动压暗 ≠ auto_exposure pass，
`shutter=` 运动模糊 ≠ motion_blur pass，`denoise=` ≠ FXAA/TAA。

接缝：hb_plugins_bob（线8）仍是唯一写 .pipe / 定 bob argv 的
crate；本线只产数据（render 参数表 + argv 片段）供其嵌入，
不写文件、不 spawn。

## 舍 / blocked 登记

- Core2d/Core2dSystems 及一切 2D 槽位：AGENTS.md 排除，
  负向探针断言其不存在（不是漏抄）。
- 未抄执行体：wgpu pipeline/bind group、全部 .wesl shader、
  prepass/deferred 纹理、skybox、blit、mip generation、
  fullscreen material、OIT buffer、upscaling、msaa writeback。
- 配置未抄（槽位已登记 blocked）：motion_blur、depth_of_field、
  effect_stack 三件、auto_exposure、smaa、cas、dlss
  （vendor SDK + feature 门控）。
- 未见证项（如实登记）：Tonemapping/Msaa 枚举定义在
  bevy_render::view，不在三参考 crate 内——Tonemapping 变体表
  由三 crate 内的 match 穷举见证，Msaa 仅 Off 与 samples()
  被见证，Sample2/4/8 拼写与两者 Default 未在参考范围内核实，
  故本线不声称 bevy 默认值，配置须显式命名方法。
  ColorGrading（bevy_render 面）未抄，check_tonemapping_none
  以 bool 入参承接。
- 与 bevy 的有意偏差（AGENTS.md 不静默降级）：TAA+MSAA bevy
  警告跳过、本线校验大声失败；BloomPrefilter softness bevy
  extract 时 clamp、本线越界拒绝；bloom 无 HDR bevy 自动插入
  Hdr、本线要求配置显式 hdr=true。check_msaa_deferred 与
  check_tonemapping_none 则镜像 bevy 的警告语义（bevy 本身
  自动修正/接受的组合不改成错误）。

## 负向探针（进 selftest，待协调者编译真跑）

hb_core_pipeline selftest 25 条：集链顺序/Core2d 不解析；
tonemapping 10 变体往返 + bob 普查 1 exact/3 approximate/
6 blocked 且 blocked⇔无 bob 值 + blocked 方法 require 失败；
msaa samples 往返、3/16/0 拒绝、Sample* require 失败、
deferred 自动修正三组合；pass 表普查 2 bob-backed/
1 config-only/8 blocked、集序不回退、无重名；render 边界
（零宽/超像素/spp 0/溢出）与 MSAA/dither/Reinhard 在降级
接缝拒绝。
hb_post_process selftest 19 条：bloom 预设原值、四预设无 HDR
拒绝、NaN/EC intensity>1/softness 越界/mip 0/scale 0 拒绝、
OLD_SCHOOL/ANAMORPHIC blocked_fields 与严格降级拒绝、
additive intensity>1 超 bob 范围拒绝；fxaa 默认与 enabled
拒绝；taa 默认/required 表、TAA+MSAA 拒绝、present TAA
永不降级；post 普查 1 config-only/8 blocked/配置已抄 3、
合并全序 20 项逐项断言；组合层 bloom 无 HDR/OLD_SCHOOL/
FXAA/TAA 降级全拒绝、disabled FXAA 放行、fmt_unit 拼写与
越界拒绝。

## 计数（线12独立口径，不跨线求和）

- pass 组织：合并全序 20 = bob-backed 2 + config-only 2
  （tonemapping、bloom）+ blocked 16。
- 配置面已抄：Core3d 集 4、Tonemapping 10 + DebandDither 2、
  Msaa 4、Bloom 字段 8+2+模式 2+预设 4、Fxaa 3+Sensitivity 5、
  TAA 1+required 4。
- bob 映射普查：tonemapping 1/3/6（exact/approx/blocked）、
  msaa 1 exact/3 blocked、bloom intensity approximate +
  7 类字段可 blocked、fxaa/taa enabled/present 全 blocked。
- 插件表：core 8 项（config-only 2、blocked 6）、post 11 项
  （config-only 1、blocked 10）。
- 文件：hb_core_pipeline 1301 行/7 文件、hb_post_process
  1179 行/6 文件，单文件均 ≤1000 行；探针 25+19 条（未跑）。
- 回退 0（新 crate，无既有行为可回退）；真差异本节无新扫描。

## 协调者接线建议（本线未动 build.ml）

tools/build.ml crates 表加：
`("hb_core_pipeline", "crates/hb_core_pipeline/src/lib.rt", ["core"; "std"])`、
`("hb_post_process", "crates/hb_post_process/src/lib.rt", ["core"; "std"; "hb_core_pipeline"])`，
hb_cli deps 追加两 crate 后在 selftest 入口调用两 `selftest()`。
之后再谈 hb_app 插件组装与 hb_plugins_bob 消费
BobRenderSpec/PostProcessConfig::bob_render_args 的接缝。

## 追加（线7，2026-12-30）：pass 显式边表 + 序校验

- hb_core_pipeline `passes.rt`：`CORE_PASS_EDGES` 10 边（prepass
  链、copy_deferred_lighting_id/msaa_writeback→MainPass、MainPass
  链+oit、tonemapping→upscaling）为独立于表序的 bevy
  before/after 约束数据；`validate_pass_order(order,known,edges)`
  未知/重复/逆边大声失败并点名，`core_pass_names()` 供调用方。
- hb_post_process `passes.rt`：`POST_PASS_EDGES` 12 边（TAA
  EarlyPostProcess 槽、motion_blur<bloom<dof<effect_stack<
  tonemapping、auto_exposure<tonemapping、tonemapping<fxaa/smaa
  <cas<upscaling；auto_exposure 与 bloom 侧无 bevy 边，只记
  before-tonemapping）；`merged_pass_edges()` = core 10 + post
  12 = 22 边，`validate_merged_pass_order` 校验合并序。
- 证据：selftest hb_core_pipeline 25→26、hb_post_process 27→28
  真跑通过（全量 hb_cli selftest ok，见 line9 台账 §7）；负向：
  逆序、未知 pass（core_2d/dlss）、重复、bloom↔tonemapping
  交换均大声失败。pass 普查口径不变（20 = bob-backed 2 +
  config-only 2 + blocked 16），边表不冒充 pass 执行。
