# hb_eevee_deferred

Eevee deferred 面语义 crate（eevee 分支线 4/8）。上游只读参考：
`~/workspace/refs/blender/source/blender/draw/engines/eevee/`
（Blender Authors，GPL-2.0-or-later；语义学习后 Rattle 重实现，
无上游代码逐字复制）。

## 覆盖

| 模块 | 上游 | 内容 |
|---|---|---|
| `gbuffer` | `eevee_gbuffer.hh`、`eevee_material.hh`、`eevee_defines.hh`、`shaders/eevee_gbuffer_types/write/read.bsl.hh` | closure bits、bin 槽共享（diffuse+translucent 特例）、3 bin/4bit header 位段、tangent-space id、几何法线 6bit、object-id 位、header/closure/normal 层数与 FB 下限、格式与槽位、八面体法线、IOR/厚度/颜色共享指数/SSS 半径打包、stencil 位 |
| `layers` | `eevee_pipeline.hh/.cc` DeferredLayer/Pipeline | opaque→refraction 两层（SS refraction 路由）、空层跳过、end_sync 决策（raytracing/split/screen transmission/reflection/feedback）、单层步序（prepass→HiZ swap→shadow→GBuffer→raytrace→eval→SSS→combine，feedback copy 位置）、eval-light 降序 |
| `hiz` | `eevee_hizbuffer.hh/.cc`、`eevee_hizbuffer_shared.hh`、`shaders/eevee_hiz*.bsl.hh` | 7 mip max-depth 金字塔、64 对齐 padding、dispatch、uv_scale、front/back swap 状态机、dummy max-depth |
| `raytrace` | `eevee_raytrace.hh/.cc`、`eevee_raytrace_shared.hh` | screen-space HiZ 追踪步序（classify→per-bin compact/generate/planar/screen 或 fallback→spatial/temporal/bilateral）、fast GI 门控、quality、roughness mask（未追踪比例）、厚度参数、backface、history 有效性 |
| `subsurface` | `eevee_subsurface.hh/.cc`、`eevee_subsurface_shared.hh` | Burley setup/eval/pdf/sample、16 样本黄金角预计算、min_radius、split radiance 决策、setup→convolve、SSS 门控 |
| `combine` | `shaders/eevee_deferred_combine.bsl.hh`、colorspace/sampling clamp | per-pixel CPU 参考：bin 索引取 radiance、exit color 平方、diffuse/specular/transmission 桶、feedback 先于 clamp、clamp 后 scale、NaN 品红/feedback 黑、平均法线/粗糙度 |
| `exec` | deferred 管线形态（线 7 执行面，`docs/EEVEE_DEFERRED_EXEC.md`） | mini deferred 真执行：CPU 光栅 336 三角形场景 → 打包 GBuffer（header/albedo/spec/八面体法线/10bit roughness/depth，逐像素解包断言）→ HiZ 7 mip 真算+逐 texel 独立重算+遮挡查询 → 3 点光源 bin radiance → `combine_pixel` 合成 → PPM（+albedo/normal/depth 调试图） |
| `envatlas` | envAtlas 八面体纹理形态（线 7） | Extract studio 环境烘焙 128×128 RGBA16F 八面体 atlas + 8 级 box 预滤 mip 链，GPU staging 上传、env pass binding4 linear sampler `textureLod` 真采样（irr LOD6 / spec roughness×7）；外部 envAtlas 资产未加载、折叠缝跨缝平均登记 blocked/近似 |
| `composite` + `gpu_bloom` | composite 槽位形态（线 7） | main = COMPOSITE_GAIN 0.82 × vignette(0.25，中心 1/角 0.75) × (combined + planar(w=1.0×PLANAR_GAIN 0.45) + env(w=0.25) + bloom(w=0.35，Extract 校验))；motion 出口 loc5（prev-cam shift [0.03,0.012,0] + prev-model 物体运动：boned parts 逐顶点 prevPos（clip yaw 一帧前 -18.24°，Extract clippose/clipdecl 真数据）+ 显式 objFlag，a=1 静止/a=2 物体运动，object 53773px delta_mean_abs 0.395px、obj_diff_mean 0.0153px CPU 全参考对拍，motion-blur 消费端已真接（9-tap trailing shutter gather over factorial all，CPU/GPU diff_mean 6.8e-5，TAA/jitter 仍 blocked））；planar/env 为 net-delta 层去 double-count（planar=mask·F·(mirrored−combined)，反射替换 Fresnel 份额；env=gross IBL−ENV_HEMI_REPLACE 0.80×hemi 占位/0.25，真 IBL 替换 80% 半球 ambient、保留 20% 作 atlas 无 scene bounce 的 ambient fill），bloom 亮核为阈值 1.0/knee 0.5 bright-pass + HDR 高光 rolloff 0.30（峰值渐近 3.33）+ 3 级金字塔（427×240/214×120/107×60，separable blur H/V sigma 2 texel）+ 核心主导权重 0.62/0.26/0.12 线性上采样混合；过冲收敛轮 welcome factorial 实测（SwiftShader 854×480，gain sweep 60 格 CPU readback 扫参选值、选定格与 GPU all 对拍差 0.04 byte）：all byte 87.34→79.39 vs bob traced 76.58（过冲 +14.0%→+3.7%，none 78.90→73.41），三槽贡献仍全 >0（byte planar +6.20→+3.21 / env +1.82→+2.03 / bloom +1.43→+1.38，线性 planar +0.0075 / env −0.0006→+0.0009 / bloom +0.0235），bloom_gain 0.80 格仅省 0.20 byte 拒（保亮核）、深砍格 pg0.25/cg0.78=76.80 拒（planar 贡献与 none 塌陷）；vignette 轮（补缺失 composite 段、非再砍 gain）：all 79.39→77.62（+1.4%），三槽 byte +3.14/+1.98/+1.38、线性 +0.0069/+0.0007/+0.0223 全 >0，corner [59,68,72]→[54,62,66] vs bob [46,65,60]、nonbg12 0.472 vs 0.917 登记，bob 带收紧 ±3%；planar 粗糙度模糊已真接（见上）；bob traced 静帧被其他线重生成（76.58→70.41 byte），all 过冲重测 +10.6%（77.86），漫反射 Fresnel 能量分裂轮（combine 直接+hemi 漫反射与 env gross irradiance 乘 (1−F)，掠射光泽地板不再全量 Lambert 叠加 planar 反射，composite::diffuse_fresnel_factor 单源 CPU/GLSL）：all 77.86→75.10 vs bob 70.41（+10.6%→+6.7%），none 71.76→67.89，三槽 byte planar +3.38→+4.11 / env +1.98→+2.48 / bloom +1.38→+1.46、线性 +0.0078/+0.0011/+0.0221 双口径全 >0，band 门重定标 +8%/−3% 回归锁（非验收），残余地板/env GGX 能量、corner/nonbg 登记；HiZ march 折入轮（见下行 cone/denoise/resolve + area 灯 emission cosine/有限 rect 饱和衰减，Extract target/size 此前被丢弃、fill rect 背面全量 point 照亮前景地板）：all 75.10→71.20 vs bob 70.41（+6.7%→+1.1%），none 67.89→63.14，三槽 byte reflection +4.11→+4.79 / env +2.48→+2.92 / bloom +1.46→+1.53、线性 +0.0078/+0.0012/+0.0211 双口径全 >0（未修没），band 门收紧 +3%/−3%，空间上半幅不足/下半幅地板过亮与 B 通道 +8.6、corner/nonbg 残余登记；fog in-scatter glow 轮（combine 此前 fog 只有消光、miss=平背景色，bob 左 teal/右暖 softbox halo 全缺：8 步单散射 march、HG g0.8、同 area 衰减、sigma=Extract fog，composite::fog_glow_pixel 单源 CPU/GLSL，gpu_combine.rt 拆分保 1000 行；vignette 0.18→0.25 Extract 声明值空间供资）：factorial 格 s0.07/g0.35 all 80.84（+14.8%）拒、s0.025/g0.6 75.60 拒、s0.012/g0.8/vig0.25 72.78 拒，ship s0.006 all 71.20→71.70 vs bob 70.41（+1.1%→+1.8% 如实登记，band ±3% 内），三槽 byte reflection +4.79→+4.24 / env +2.92→+2.54 / bloom +1.53→+1.39、线性 +0.0076/+0.0010/+0.0207 双口径全 >0，顶带 all [68.5,78.2,81.3]→[69.6,79.1,81.9] 向 bob [82.5,96.5,89.8]、底带 [53.4,60.1,60.6]→[52.9,59.5,60.0] 向 bob [30.0,32.0,27.3]、TL/TR 背景由全同变 R 分离 55.2/56.2、corner [54,62,66]→[53,61,65] vs bob [46,65,60]，B 通道 +8.6→+9.0、nonbg12 0.561→0.530 回退登记；GGX+velocity prepass 轮（combine Blinn-Phong shininess194 地板瓣过宽、none 底带已过亮，换 composite::ggx_spec_factor Cook-Torrance D·G/(4ndv) alpha=r² + area 角宽展宽能量归一，welcome+mini CPU/GPU 三面同换）：GGX 单变量 all 71.70→67.57（-4.0% 出带 loud）、none 底带 [48.5,56.2,57.6]→[35.6,42.7,44.8] 向 bob [30,32,27.3]，供资 WELCOME_LIGHT_SCALE 0.8→0.92 重定标 + fog glow 0.006→0.015 顶带供资，all→71.09 vs bob 70.41（+1.8%→+1.0%），三槽 byte reflection +5.10/env +2.17/bloom +1.02、线性 +0.0086/+0.0010/+0.0166 双口径全 >0，顶/底带 delta 双向收敛、B +9.0→+7.9；velocity prepass 独立 pass 在 GBuffer 前真导出（gpu_velocity_prepass，image33+depth34，covered 330521 object 53773 mean_abs 5.923，vs loc5 diff 0.000000，motion-blur 改采 prepass）；clearcoat 独立瓣轮（此前 coat 0.6 折进 spec F0=0.064 共用 base 粗糙度 0.25 瓣，现 `clearcoat.rt` 独立 GGX 瓣：coat 粗糙度默认 0.1（Extract gloss 未声明落点）、F0 0.04、header.g=coat 权重/normal.b=coat 粗糙度、combine 直接+hemi、env 独立 atlas LOD、planar/SSR/diffuse 衰减用 total Fresnel Fb+Fc(1-Fb)，spec closure 只留 base F0）：all 71.09→70.99 vs bob traced 70.41（+1.0%→+0.8%），mean_rgb [70.4,71.4,68.0] vs bob [70.4,71.4,60.1]（R/G 齐平、B +7.9 不变在底带地板非 coat），三槽 byte reflection +5.12/env +2.21/bloom +1.04、线性 +0.0087/+0.0011/+0.0166 双口径全 >0，coat_px 48735 coat_max 0.600，空间抵消基本不变如实登记；Fresnel 入射分裂+B 轮（`fresnel_split.rt`：直射漫反射此前只乘 view 侧 (1−F(ndv))、入射全量吃下，软盒以 ndl~0.27 掠射地板 F~0.24 应反射份额被漫反射吃掉；现直射漫反射乘 (1−F_total(ndl))、直射 spec/coat 乘 F(ndh) 代替常数 F0（coat GLSL 此前 coatW 乘两次 0.6² 与 CPU 参考 0.6 不符一并真修）、hemi/env gross 漫反射乘半球平均入射透射 1−F0t−(1−F0t)/21（Schlick 余弦加权平均精确 1/21），welcome+mini+exec 三面同步；Extract 灯光颜色此前 raw 喂入而 albedo/emissive 已 sRGB 线性化，暖软盒 B 0.72 raw vs 0.47 linear 是 B 过量项，现灯光/env lobe 颜色同口径线性化，background 仍 raw 线性声明；floor/B 切下后 fog glow 0.015→0.025 供资顶带 halo，factorial 拒 0.030（all +3.1% 出带））：基线复现 all 70.99 vs bob traced 70.41（+0.8%）mean_rgb [70.4,71.4,68.0] B +7.9、顶带 delta [-9.6,-14.0,-4.9] 底带 [+15.1,+20.1,+25.6]；分裂单变量 all 69.77（-0.9%）B +7.0；+灯光线性化（glow 0.020）all 69.62 B +6.0 nonbg12 0.564→0.621；ship glow 0.025 all 70.52（+0.2%）mean_rgb [69.7,71.1,66.9] vs bob [70.4,71.4,60.1]（R -0.7/G -0.3/B +6.8），顶带 [-8.1,-11.2,-3.0]、底带 [+13.2,+17.7,+21.7] 双端收窄，none 62.88，三槽 byte reflection +5.09/env +2.08/bloom +0.98、线性 +0.0087/+0.0013/+0.0164 双口径全 >0，corner [56,67,69] vs bob [46,65,60]、nonbg12 0.526→0.636（bob 0.912 残余）；矩形求积诊断拒（近场地板漫反射 +5% 反抬底带，主体顶 +30% 登记候选）；有限矩形漫反射求积轮（`rect_light.rt`：代表点+饱和衰减换分层 cell-centre 求积，逐样本 emit/ndl/1/r²/入射 Fresnel，softbox 2×8、fill 5×3，L·A=intensity 归一与点形同口径，spec/coat/fog 仍代表点登记；诊断求积比主体顶 1.65×、主体前 1.05×、地板中心 0.99×、前景角 1.11×）：基线复现 all 70.52（+0.2%）B +6.8，ship all 70.75 vs bob traced 70.41（+0.5%）mean_rgb [70.0,71.3,67.0]（R -0.4/G -0.1/B +6.9，B 微升如实登记），none 62.88→63.09，三槽 byte reflection +5.10/env +2.10/bloom +0.98、线性 +0.0087/+0.0013/+0.0166 双口径全 >0，y80-160 带 [-16.0,-18.2,-9.5]→[-15.6,-18.1,-9.4]、y160-240 [-11.0,-16.9,-5.5]→[-10.2,-16.1,-4.9] 向 bob，底带 [+13.2,+17.7,+21.7]→[+13.4,+17.9,+21.9] 微升登记，nonbg12 0.636→0.649（bob 0.912），corner 不变；解析 shadow 遮挡轮（此前无 shadow、softbox 打 body 的影子缺失是底带过亮项：none 底带已 [+6.0,+10.7,+15.9]；`rect_light::segment_blocked_aabb` slab 段测试逐 strata 样本、occluder 为 boned body parts 真 GLB 顶点并集 AABB 场景烘焙、镜像变体 z 翻、接收点在盒内不自遮、spec/coat 按可见几何权重份额缩放，CPU/GLSL 同式）：基线复现 all 70.75（+0.5%）B +6.9，ship all 69.99 vs bob traced 70.41（-0.6%）mean_rgb [69.4,70.5,66.2] vs [70.4,71.4,60.1]（B +6.9→+6.1，R/G -0.4/-0.1→-1.0/-0.9 如实登记），none 63.09→62.14，上带 y0-240 不变、y240-320 [+5.9,+9.9,+16.4]→[+5.7,+9.7,+16.2]、y320-400 [+12.3,+17.0,+20.5]→[+10.9,+15.0,+18.5]、底带 [+13.4,+17.9,+21.9]→[+11.7,+15.1,+19.2] 全向 bob，三槽 byte reflection +5.27/env +2.13/bloom +0.98、线性 +0.0088/+0.0013/+0.0166 双口径全 >0，nonbg12 0.649→0.658、nonbg24 0.276→0.341（bob 0.912/0.707）向 bob，corner 不变；残余 AABB 角高估圆角 body 剪影、真 mesh shadow/shadow map/volumetric shadow/hemi-env 间接遮挡未做登记；八角棱柱 slab 轮（诊断：6 高度带 AABB 体积比 0.981 不收紧、half_xy≈0.57 各带同，但对角 extent 比 0.74≈椭圆 0.707 横截面近圆；遮挡体升级 6 八角棱柱：带 AABB+对角切面 |(x-cx)±(y-cy)|≤diag，diag 由 boned 真顶点测得、全顶点仍在棱柱内、棱柱⊂union 盒影子只收缩，空带 loud BLOCKED，`rect_light::segment_blocked_prism` CPU/GLSL 同式）：体积比 0.850，all 69.99→70.19 vs bob traced 70.41（-0.6%→-0.3%），none 62.38，三槽 byte reflection +5.23/env +2.12/bloom +0.98、线性 +0.0088/+0.0013/+0.0166 双口径全 >0，B +6.1→+6.3、底带 [+11.7,+15.1,+19.2]→[+12.3,+16.0,+20.0] 微升登记（影收窄抬地板，均值向 bob 非空间收敛），selftest 67；temporal/firefly-Karis/anamorphic bloom loud blocked |
| `hiz_march` + `gpu_hiz_march` | screen-space raytrace 形态（线 7） | HiZ raymarch 真执行并折入 composite：覆盖且 roughness≤0.5 像素的 view 反射射线沿投影段 2px 步进（cap 320 步/6m）采样 HiZ mip1 max-depth，厚度 0.35m 命中窗、背景不命中；命中辐射为粗糙度锥 9-tap disc 平均（r=focal·rough·hit_dist/hit_z clamp 32px，平场不变、rough0 精确点采样，hit_mean_lum 0.9117→0.6614 选中峰被锥邻域平均），alpha=命中 confidence（hit 位置 edge fade 64px × roughness fade × 距离 fade，conf_mean 0.7679）；5×5 bilateral denoise（depth/normal/roughness guide，fill 3390px、changed 21860px、CPU/GPU diff_mean 6.1e-5、gt0.01 114px/max 0.75 edge guide 翻转登记）；reflection resolve 按 confidence mix planar net-delta 与 SSR net-delta F·(ssr−combined) 写 image 32，composite binding1 真采样（conf0 精确 planar、conf1 精确 SSR、地板外 SSR 填充，resolved layer mean 0.021565 < planar 0.024196 不叠加双计，resolve CPU/GPU diff_mean 3e-6）；CPU 参考 march_pixel/denoise_pixel 与 GPU GLSL 同常量，SwiftShader 854×480 实测 gated 317543、gpu/cpu hits 52044/52044、hit_agree 1.0000、rad_diff_mean 0.000246/max 0.003207。固定步进无 tile skip（非反转 depth01 的 max 金字塔无法证明 tile 前方为空，mip 采样为 footprint 近似）、cone disc tap 非预滤 mip 链、spatial-only denoise 无 temporal 登记简化 |
| `gpu_*` + `build_gpu.ml` | deferred 管线形态（线 7 GPU 面） | 自有 GLSL（GPL 一行不抄）经 hb_pc_spirv lowering → SwiftShader Vulkan 真 draw：GBuffer MRT（320 面 RGBA16F×4 + D32；welcome 面 ×6 含 loc5 motion px/frame）→ HiZ R32F 7 mip fragment downsample → lighting+combine 全屏采样合成（+contrib MRT）→ readback 与 CPU 对拍断言（coverage/mean lum/dominance/motion/march 等）。独立二进制根 `gpu_main.rt`，lib 面不链 GPU |

## 残余 / loud blocked

- GPU 已接（线 7）：GBuffer MRT fill、HiZ downsample、
  lighting+combine 在 SwiftShader 真 draw 并 readback 对拍
  （数见 `docs/EEVEE_DEFERRED_EXEC.md`）。仍 loud blocked：
  HiZ compute dispatch（hb_pc_spirv 无 compute stage，HiZ
  走 fragment downsample）、SSS gather、
  tile classify/compact、refraction 第二层、真 mesh
  shadow map（解析 AABB 遮挡已接，见 composite 行）；
  lib 面 `gpu_execution()` 恒 Err（不链 GPU，
  入口是 `build/eevee-deferred-gpu` 二进制）。CPU/GPU 帧
  都不进 preview/台账（bob traced 唯一验收）；SwiftShader
  是 CPU Vulkan，真 GPU 帧率未验。
- 执行面简化：单层 opaque（refraction/SSS/raytrace/
  tile classify 未执行，shadow 为解析 AABB 近似）、
  GGX 代表点 area 展宽非 LTC 面积
  积分、clearcoat 已独立瓣（`clearcoat.rt`，coat 粗糙度
  默认 0.1、Extract 未声明 gloss 落点登记）、indirect 常数
  半球 ambient、无裁剪/MSAA、线性 depth。详见
  `docs/EEVEE_DEFERRED_EXEC.md`。
- 未接线：`tools/build.ml` 已注册本 crate，但未接 hb_cli
  入口；与 bob/pc-fast 的消费关系未定。
- 简化：combine 未含 render-pass specialization 开关与
  albedo/roughness weighting 的 denoising albedo 分配（平均
  法线/粗糙度已含）；raytrace 未含 tile mask 位布局与
  fast-GI SH 系数布局；SSS convolve 的深度/对象拒绝在 GPU 侧。
- 上游 TODO 原样登记：anisotropic reflection、simple
  car-paint/glass 特殊布局、object-id f16 仅精确到 1024。

## 验证

standalone probe（std 预编译 .rti 复用，`--unproved`）：
`src/main.rt` selftest 67 项全过（composite 检查拆
`src/selftest_composite.rt`，1000 行上限）；
`src/lib.rt` interface 步通过。执行面：
`ocaml -I tools crates/hb_eevee_deferred/build_exec.ml build`
出 `build/eevee_deferred.ppm`（320×180，覆盖 89.7%，
三灯 dominance 37.2%/19.0%/43.8%，图统计见
`docs/EEVEE_DEFERRED_EXEC.md`）。GPU 面：
`ocaml -I tools crates/hb_eevee_deferred/build_gpu.ml build`
出 `build/eevee-deferred-gpu.ppm` 等证据 + stats txt，
断言全过 exit 0，无 ICD blocked exit 3。
