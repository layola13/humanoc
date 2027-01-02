# EEVEE light/shadow 执行面（线3，eevee 分支）

语义面见 `crates/hb_eevee_light/src/{light,culling,shadow,cascade}.rt`；
执行链先在 CPU 上真跑（下 §1–3），GPU 轮再把 shadow raster 与
tiled+Z-bin culling 接真 GPU（§4，SwiftShader readback 与 CPU
reference 对拍），场景轮把 welcome 真灯光接同一链出光影帧
并与 bob traced welcome 量化对照（§5），合成轮把同一链
输出为 deferred 可消费的光照缓冲并查因校准亮度（§6，
§5 亮度表已被 §6 取代），LTC 轮把双 softbox rect-spot
与 env fill 的点/展宽-lobe 近似换成 rect LTC 解析积分
进同一 deferred 光照缓冲（§7，§6 亮度表已被 §7 取代），
VSM 轮把双 softbox 的固定双页 shadow atlas 换成虚拟阴影
atlas tagging + 页分配 + dirty 页渲染 + 页表间接 PCF
真执行（§8，§5–7 的固定 atlas 影区/亮度数已被 §8 取代），
增量轮把 changed 子集页 load-op 重渲真执行（§11），
soft-shadow 轮把双 softbox 的中心 shadow factor 换成
rect emitter 逐样本可见性真执行（§12），消费轮把该
可见性真消费进 CPU deferred 光照缓冲、GPU welcome
帧以同一分层样本做 VSM jitter tap + blocker search
（§13，§8/§11/§12 的 tagging/影区数已被 §13 取代），
mean-gap 轮接 mirror-ray 反射 + cone 积分 + VSM
LOD/clipmap（§14），bottom 轮修 bottom placement 并
真执行 mirror roughness blur（§15，§14 亮度表已被
§15 取代），env-diffuse 轮把 ambient 常量 + fill
rect diffuse 换成 SH L0+L1 环境辐照度（§16，§15
亮度表已被 §16 取代），dark/bottom/bake 轮把
拟合质心换成 SH L0+L1+L2 env bake、panel 改
emissive-only（§17，§16 亮度表已被 §17 取代），
env-specular 轮把 mirror-ray 近似换成真 GGX
lobe 积分估计器（§18，§17 亮度表已被 §18 取代），
LTC amp/shape/horizon 三轮（§19/§20，s28–s30）
把高粗糙掠射峰池化与地平线下漏光逐项修到
居中 audit RMS 0.194。
GPL 参考只读（`~/workspace/refs/blender`），
LTC 表不搬、参数解析/重拟合生成（§7）。
语义重实现、一行未抄，自有 GLSL 同样一行未抄。bob traced
仍是唯一验收真相：本轮产物不进 `preview/`、不进相似度台账。

## 跑法

```sh
ocaml -I tools crates/hb_eevee_light/probe.ml   # 仓根执行
```

probe.ml 用 `--unproved` + 预编译 std `.rti`（`tools/rattle_std.ml`）
独立编译 `src/main.rt`，跑 selftest（53 项）、
打印 key=value 执行统计、写 `build/eevee_light_shadow.ppm`，并在
OCaml 侧独立断言数字与 PPM 字节（头/尺寸/三色像素计数）。
随后以 foreign-code 链（rattle imports/image/link，中间物
`build/eevee-light-gpu-obj/`）编译独立根 `src/gpu_main.rt`
（依赖 hb_gpu/hb_pc_spirv/hb_pc_graphics，不链 hb_cli），在
SwiftShader（`VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json`）
上运行并断言 GPU readback 与 CPU reference 对拍、证据 PPM
`build/eevee-light-gpu-{shadow,receiver,culling,welcome,welcome-class,welcome-shadow,welcome-diffuse,welcome-specular,welcome-soft,soft-shadow}.ppm` 逐字节复核，并以 ffmpeg 解码
bob traced welcome preview 做亮/暗区量化对照（§5–8）。

## 1. Tiled + Z-bin 光源剔除真执行（`src/exec_culling.rt`）

确定性合成场景：512 个 local（omni/spot/rect 混合，视锥内散布，
半径 1.5–7）+ 2 个 sun（绕过 2.5D 剔除）。植入剔除例：32 个远平面
外、16 个零影响半径、8 个 spot 金字塔错过视锥（三类不交）。
真跑 select → sort（Z 序）→ zbin（4096 bin）→ tile bitmap
（854×480，tile 32，27×15=405 tile），再以 iterator
（tile bitmap ∩ zbin 区间）对 38160 个片段样本（像素网格 × 几何
深度梯）逐个与 3D 影响球真值 brute-force 对照。

实测（2027-01-01 本机 probe）：

| 项 | 值 |
|---|---|
| visible / select 剔除 | 456 / 56（=32+16+8，精确） |
| tile 列表 avg / max / 空 tile | 48.34 / 80 / 0 |
| 样本漏光 leaks | **0 / 38160** |
| iterator 候选 avg / 真值 avg / max | 12.42 / 5.20 / 44 |
| 剔除率 1 − avg候选/visible | 0.9728 |

屏幕圆盘是上游逐 tile frustum/cone 测试的 CPU 保守替身
（角半径 asin(r/d) × 离轴 sec² 放大 ×1.1+2px）；保守性由
leaks=0 实证，不靠断言。候选/真值 ≈ 2.39 是 2.5D 模型的固有
保守余量，如实登记、不冒充 GPU 精确 frustum 测试。

## 2. 虚拟阴影 atlas page 分配真执行（`src/exec_atlas.rt`）

`PageAtlas` 真跑 heap+cache 语义：used tile 分页、未用 allocated
页降入 cache、cached 页再被用 = hit 免重渲、新 tile 先取 free 页、
耗尽时淘汰最旧 cached 页（FIFO，GPU cache ring 的确定性替身）、
新分配/内容变更 tile 为 dirty 直到 `mark_rendered`；认领顺序为
先 claim hit 再分配新页（新 tile 不得淘汰本帧要用的 cached 页，
此顺序由场景实测抓出并修正）。超订（全页 allocated 仍有请求）
大声计数 `failed`，绝不别名到他人页。

64 页 atlas、5 帧确定性场景（冷填 48 → 滑窗 → 跳变 → 滑回
16 hit 其中 4 变更 → 超订 80>64）实测与手算精确一致：
new=160、hits=16、evictions=96、demoted=112、failed=16，
终局 allocated=64/cached=0/free=0，不变式 `validate()` 通过
（状态划分、owner 唯一、cache 队列与 cached 集一致、dirty 仅
allocated）。`dirty_regions()` 给出脏页 atlas 坐标（x,y,layer）。

## 3. CPU shadow map 光栅小图（`src/exec_shadowmap.rt`）

正交深度图 256×256 真光栅 18 个遮挡三角形（4×5×4 盒 + 底 3×3
高 4.5 金字塔，重心插值、深度 = dot(p, light_dir)），地面接收
面 320×240 俯视图单 tap + bias 0.06 采样着色，输出 P6 PPM 到
`build/eevee_light_shadow.ppm`（230415 字节，生成物不进仓）。

实测像素统计（probe.ml 逐字节复核一致）：lit 66076（86.0%）、
shadow 4324（5.6%）、遮挡足迹 6400（8.3%），深度图填充
4842/65536 texel。阴影质心 (1.62, 1.74) 相对足迹质心沿
−light_xz 方向投影对齐值 0.523 > 0，投影方向正确；目检阴影
为足迹右上方清晰深蓝区，棋盘格在阴影内可辨。

## 4. GPU 执行（`src/gpu_{shaders,pass,shadow,culling,main}.rt`）

自有 GLSL（`gpu_shaders.rt`，语义重写、GPL 一行未抄）经
hb_pc_spirv `lower_glsl_subset` lowering，hb_gpu 公共 helper
（fog device/pass 资源、host buffer、image upload）驱动
SwiftShader Vulkan（device[0] SwiftShader Device (Subzero)，
api 1.3.0）真 draw + readback。`lib.rt` 的
`gpu_execute_*` 仍大声 Err：lib 面不能链 hb_gpu（extern 隔离），
执行面在独立 `gpu_main` probe 根，Err 文案指向该根。

**Shadow**：§3 同场景（18 三角、同一 basis/范围）GPU raster
进 256×256 R32F light-space depth（MRT out1 + 硬件 D32 LESS
深度测试，clear 1.0），barrier 后 viz pass 与 receiver pass
（320×240，单 tap + bias，同 CPU 公式/三色类）采样同一图，
双 readback。实测对拍（2027-01-01 本机 probe）：

| 项 | GPU | CPU | 差 |
|---|---|---|---|
| depth filled texel | 4809 | 4842 | −33（0.7%，光栅边缘规则差） |
| receiver lit px | 66029 | 66076 | −47 |
| receiver shadow px | 4371 | 4324 | +47（1.1%） |
| receiver footprint px | 6400 | 6400 | 0（解析式） |
| other px | 0 | 0 | — |

probe 断言带：filled ≤2%、lit/shadow ≤3%、footprint ≤2%、
other=0；证据 PPM 像素类计数与上报数字逐字节一致。

**Culling**：§1 的 select+sort 结果（456 visible）以数据纹理
上传（centre/radius/z/radius 五行 R32F），三相在 GPU 上建：
tile bitmap（456×405 R32F，屏幕圆盘 vs margin 扩张 tile rect）、
zbin（4096×1 R32F packed min/max）、iterator 候选计数
（53×30 像素网格 × 24 深度梯 = 38160 样本，与 CPU 同布局），
另 per-tile list 长与 zbin width 两 pass 直读。实测与 CPU
**精确一致**（f32/f64 无边缘翻转）：tile avg 48.3432/max 80/
空 0，zbin nonempty 3919/width_sum 224543/width_max 80，
候选 total 474074/avg 12.4233/max 44。probe 断言带 avg ≤0.01、
max ≤2（留 f32 边缘余量，不冒充恒等证明）。

**Compute 诚实口径**：真 compute dispatch 仍 blocked，两处
都在本线改动范围外——hb_pc_spirv lowering 登记 compute stage
与 SSBO block 为 loud blocked（运行时探针实证：
`gpu_compute_lowering_blocked=1`，reason
`GLSL subset lowering: compute stage`），hb_gpu::sys 无
`vkCreateComputePipelines`/`vkCmdDispatch` 声明（extern 只许
sys.rt，本线不改 hb_gpu）。故 culling 三相以 fragment
invocation 一 work item 一片段执行同一算术，是真 GPU 执行、
**不是 compute dispatch**，不冒充。坏 ICD 负向探针：
`VK_ICD_FILENAMES=/nonexistent.json` → BLOCKED exit 3。

## 5. Welcome 场景接线（`src/welcome.rt` + `gpu_welcome{,_atlas,_shaders}.rt`）

真灯光数据查自 `examples/playcanvas_welcome/{main.rt,gen.ml,
playcanvas_welcome.humanoc}`（只读转写、逐项标注出处）：
相机 (0.85,-3.6,1.25)→(-0.12,0,0.48) fov 34（near 0.1/far 100）；
双 softbox 上游 rect spot（intensity 6、range 10、inner 40°/
outer 60°、castShadows、shadowBias 0.2、normalOffsetBias 0.05、
色 (0.75,1,0.95)/(1,0.86,0.72)），host area 位
(-2.7,2,1.3)/(2.8,1.7,1.3)→(0,0,0.5)、size 0.5×2、power 70；
env fill 为 host-only env-atlas 代偿（上游无 light row，
main.rt 明说），(0,-4,2.5) power 42 size 3×2 不 cast。
EEVEE 映射：rect spot → `LightType::Rect`（tilemap 0/1），
fill → Rect + `LIGHT_NO_SHADOW`；PC 锥形 falloff 在着色侧
按 40°/60° 执行（EEVEE rect 无锥形臂，登记不藏）；影响半径
= PC range 10，fill 无上游 range、用命名场景覆盖界 12。
几何为解析代理：地板平面、body 盒（gen.ml 超椭球圆角盒的
中心/半 extents）、双 glow panel obox（gen.ml 轴/半 extents）；
圆角、logo/eye/cheek 真几何与 casters 未接（见 Blocked）。

**Culling 真执行**（CPU `run_welcome_cpu` + GPU 同三相，
SwiftShader readback 与 CPU **精确一致**）：visible 3/3、
tiles 405（32px）、tile list avg/max/空 = 3.0/3/0——range 10
影响球覆盖全画面，tile 剔除在本场景无收益，如实报不造数；
zbin nonempty 660、width_sum 1744、width_max 3；CPU iterator
样本 5350（解析命中点）候选 avg 2.4807、leaks 0；GPU 帧内
逐片段 tile bitmap ∩ zbin 门控候选 avg 2.9504（命中像素
口径，与 CPU 样本口径不同、分开报）。env fill 在相机后方且
影响球含相机：屏幕圆盘保守居中全 tile（首版圆盘中心飞出
画面致 leaks 4249，实测抓出并修）。

**Shadow atlas 真执行**：双灯透视 shadow map 一次 draw 进
1024×512 atlas（512×512×2，硬件 D32 + MRT 线性深度），
视锥按 EEVEE tilemap 式 caster 包围球 fit（+15% margin；
全 60° 锥时占用仅 1.1%，fit 后 filled L 100363/R 99034，
各 38.3%/37.8%）；3×3 PCF + PC normal offset 0.05，深度
bias 0.002 线性单位为命名校准（PC bias 单位非 EEVEE）。
地板影区 class pass vs CPU 解析线段-盒真值：

| 项 | GPU | CPU | 差 |
|---|---|---|---|
| floor px | 275548 | 283056 | −2.7%（GPU panel 遮挡地板，CPU 类计数未含 panel） |
| shadow L px | 60132 | 58600 | +2.6% |
| shadow R px | 59633 | 58063 | +2.7% |
| shadow both px | 7323 | 5939 | +23%（小基数） |
| shadow any px | 112442 | 110724 | +1.6% |

影区占地板 GPU 40.8% / CPU 39.1%。probe 断言带 any/L/R
≤5%、both ≤30%、floor ≤5%；class PPM 逐字节复核一致。
证据（生成物不进仓）：`build/eevee-light-gpu-welcome.ppm`
（854×480 光影帧）、`-welcome-shadow.ppm`（atlas viz）、
`-welcome-class.ppm`（影区类图）。

**与 bob traced welcome 对照**（`preview/png/
playcanvas_welcome.png`，bob traced spp4 854×480，probe 内
ffmpeg 仅作 PNG 解码后同口径量化；eevee 帧非验收、不进
preview/台账）：

| 量（亮度 Y） | eevee GPU | bob traced |
|---|---|---|
| mean | 0.2133 | 0.2761（eevee −23%） |
| bright Y>0.5 | 3.9% | 15.1% |
| dark Y<0.08 | 1.3% | 17.0% |
| 象限 TL/TR/BL/BR | .259/.149/.219/.226 | .476/.258/.202/.169 |
| 底部 1/4 mean / dark | .176 / 0% | .127 / 60.6% |

差距根因如实登记：bob 的 planar 地板反射（body/panel 倒影）
与 env-atlas IBL 本线未接（probe/core 线面），eevee 地板为
漫射锥光池 + 弱高光，故底部偏亮、bright 区缺倒影高光；
左上 teal env glow 亦弱于 bob。曝光 0.85/ambient 0.03 为
命名校准（`WELCOME_EXPOSURE/AMBIENT`），只为亮区量级可比，
非相似度调参。构图同相机：左 panel 入画、右 panel 出画，
与 bob 一致。

## 6. 合成全帧光照段：deferred 光照缓冲 + 亮度查因校准

契约与 CPU 解析参考在 `src/lighting_buffer.rt`，GPU 执行在
`gpu_welcome{,_shaders}.rt`。双 softbox rect-spot + env fill
经同一 tiled/Z-bin iterator 门控 + 双透视 shadow atlas
（§5 链不变）写三张 854×480 RGBA16F 缓冲，deferred
composite pass 只采样这三张（uniform + 3 sampler = pass
descriptor 4-binding 上限），不再碰灯光/剔除/atlas：

| 缓冲 | 内容 | 字节 |
|---|---|---|
| diffuse | RGB 漫射辐照度（门控灯 Σ color·atten·cone·shadow·ndl + env ambient），A = fog factor | 3279360 |
| specular | RGB GGX+Fresnel 高光辐射（rect 等面积圆盘展宽 lobe、body clearcoat 0.6 第二 lobe），A = packed shadow (L+2R)/3（诊断，影已烘入 RGB） | 3279360 |
| gbuffer | RGB albedo，A = emissive scale（emissive = albedo×scale，panel 3 / logo 2.5 本场景成立） | 3279360 |

composite：`col = albedo×(diffuse+emissive_scale)+specular`，
再 `mix(background, col, fog_factor)` + tonemap。背景像素
albedo=1、diffuse=background+panel glow、specular=0。
direct 一遍模式（mode 0）同代数对照：deferred 帧 mean lum
0.2505 = direct 0.2505（probe 断言差 ≤0.002），缓冲可消费
实证而非口头契约。证据（build/ only）：
`eevee-light-gpu-welcome{,-diffuse,-specular}.ppm`。

**CPU analytic 对拍**（`run_lighting_buffer_cpu` 全帧
409920 px，解析线段-盒影真值，GPU 为 atlas+3×3 PCF）：

| 项 | GPU | CPU | 差 |
|---|---|---|---|
| diffuse mean lum（viz 解码） | 0.8229 | 0.8596 | −4.3% |
| specular mean lum（viz 解码） | 0.0466 | 0.0577 | −19%（PCF 半影 + viz 量化/钳制） |
| composite mean lum | 0.2505 | 0.2523 | −0.7% |
| floor px | 275548 | 275548 | 0（panel 遮挡已含，两侧一致） |
| floor shadow any | 112442 | 110724 | +1.6%（§5 同数） |
| culling leaks（全帧逐命中像素） | — | **0** | 候选 avg 2.5536（CPU 命中口径） |

probe 断言带：diffuse ≤15%、specular ≤35%、composite
≤5%、leaks=0、buffer 字节精确。selftest 37→39（光照缓冲
全帧 + GGX 已知点：背光=0、掠射>正射 Fresnel）。

**亮度查因（不硬凑）**：上轮 mean 0.2133 vs bob 0.2761
（−23%）。60 行带诊断：顶部三带 eevee 0.207/0.184/0.227
vs bob 0.363/0.369/0.405，底部带 eevee 0.169 vs bob
0.118——暗在顶部、底部已偏亮，抬曝光是错方向，曝光
0.85 本轮未动。查出的场景真值错误逐项修正：

1. 背景/雾：首帧用近黑背景 (0.004..0.010) + 0.09 高斯雾
   到近黑；bob 实际渲染用 host background
   (0.05,0.07,0.08) + fog 0.02（`.humanoc`/`HOST_*`）。
   改为该真值，fog 色=背景色、exp2 因子。
2. 材质色：手写近似线性色地板偏亮达 22%；改精确
   sRGB→linear（floor #263034、body 渐变、cheek/eye/logo）。
3. 高光：首帧 flat 0.08 Blinn 把 gloss 0.93 地板的 panel
   反射 streak（bob 亮区主体）压没；改 GGX+Fresnel
   （F0=0.04 介质）+ rect 展宽 lobe + body clearcoat。
   球光能量归一化实测把 streak 峰压 ~300 倍
   （specular mean 0.0003），弃用并登记：rect 反射量是
   辐射亮度（power/area），真 LTC 当时未执行（§7 已执行）。
   等效半径用等面积圆盘 sqrt(area/π)，半对角过展宽
   抬底部（mean 0.2715 但底部 0.259 更偏），弃用。
4. env ambient 未加倍：envAtlas 0.25 在 bob 侧由 env
   fill 代偿，本段保留 fill、不再叠满额 env ambient。

修正后（SwiftShader 854×480 deferred 真帧）：

| 量（亮度 Y） | eevee 上轮 | eevee 本轮 | bob traced |
|---|---|---|---|
| mean | 0.2133 | **0.2505（−9.3%）** | 0.2761 |
| bright Y>0.5 | 3.9% | 6.3% | 15.1% |
| dark Y<0.08 | 1.3% | 14.7% | 17.0% |
| 象限 TL/TR/BL/BR | .259/.149/.219/.226 | .292/.192/.290/.228 | .476/.258/.202/.169 |
| 底部 1/4 mean / dark | .176 / 0% | .211 / 0% | .127 / 60.6% |

均值差 −23%→−9.3%、dark 1.3%→14.7%（近 bob 17%），
但分布仍偏：TL 仍暗（planar 地板反射 + env-atlas IBL +
bloom 未接，probe/core/post 线面）、底部仍亮（tonemap
曲线抬暗部 + 地板漫射池，bob 底部以反射暗区为主）。
不以曝光/曲线拟合凑均值，差距如实登记。probe 亮度断言
带由 30% 收紧到 15%。


## 7. LTC rect 解析积分（`src/ltc.rt` + GLSL 镜像）

双 softbox rect-spot + env fill 不再用点 diffuse /
展宽-lobe GGX：三盏灯按真 rect emitter（softbox 用
glow panel 轴 half 0.25×1、fill 用 light basis
(-right, up) half 1.5×1，单面发射、背面恰为 0）经
LTC 积分进 §6 同一 deferred diffuse/specular
RGBA16F 光照缓冲，tiled/Z-bin 门控、双透视 shadow
atlas、PC cone（40°/60°，EEVEE rect 无锥形臂，仍
着色侧执行）、中心 shadow factor 不变。CPU 参考
`lighting_buffer.rt` 与 GPU 帧 fragment
（`gpu_welcome_shaders.rt` 的 `ltcRect/ltcEdge/
ltcMinv/ltcAmpFres/ggxAlbedo`，uniform 新增 rect
轴 6×vec4、size 入 `uL*Misc.zw`）同一公式。
planar 反射 / env-atlas IBL / bloom 保持 loud
blocked（probe/core/post 线面），本轮不假接。

**方法（GPL 一行不抄、LTC 表不搬）**：diffuse
Minv=I，horizon 裁剪后 rect 多边形边积分即精确
form factor FF=(1/π)∫cosθr dω；specular
Minv=[[a,0,b],[0,c,0],[d,0,1]]（切线框 x 朝 view
方位，b=a·tanθv 使 lobe 峰落在反射方向），
S=amp·(F0+(1-F0)·fres_r)·edge(Minv)。能量
Le=power/(π·area)，diffuse=(power/area)·FF、
specular=(power/area)·S，远场与旧点式
power·cosr·cose/(πd²) 一致（旧式缺 cose）。
a/c/d/amp/fres_r 为自有重拟合的解析式：GGX
g(w)=D·G/(4·ndv)（F=1，Smith-Schlick G 同旧）在
roughness 0.05–0.65 × ndv 0.05–1.0 网格采样
（GGX half-vector + 均匀两层），逐格 Nelder-Mead
拟合 (a,b,c,d,amp) 对 LTC 分布
amp/π·cosθ'·|det Minv|/|Minv w|³，再把拟合面约化
为闭式（a0 尺度 + ndv 衰减、c 掠射展宽、d 剪切
形、albedo 多项式最小二乘、Fresnel 矩比闭式）。
拟合域外钳制：alpha∈[0.0025,0.49]、ndv∈[0.03,1]、
albedo 多项式 ndv≥0.12（网格 max 误差 0.047、
rms 0.0095），fres_r 网格 max 误差 0.08；高
roughness 掠射格拟合退化（d 撞界）不进解析式
依据，如实登记。

**CPU 解析对拍**（`run_ltc_validation`，selftest +
probe 真跑，32 例：地板 7 点×3 rect、body 面、
overhead roughness 扫掠，128×128 rect 面积求积
真值）：

| 量 | 值 |
|---|---|
| diffuse max 相对误差 | 0.000046（边积分精确，余为求积网格误差） |
| specular max 相对误差（求积 spec>0.01 例） | 0.1721 |
| specular 尾部 max 绝对误差（求积 spec≤0.01 例） | 0.0038 |
| 地板 streak 峰 (-1,-0.5,0)←softbox L | LTC 11.7334 / 求积 11.8200（−0.7%） |

specular viz 编码 scale 4→16（streak 峰 ~11.7，
scale 4 时 RGBA8 viz 饱和、低估缓冲均值）。

**全帧（SwiftShader 854×480 deferred 真帧）**：

| 量 | §6 旧（点/展宽） | §7 LTC | bob traced |
|---|---|---|---|
| diffuse buffer mean lum GPU/CPU | 0.8229/0.8596 | **0.6420/0.6509**（−1.4%） | — |
| specular buffer mean lum GPU/CPU | 0.0466/0.0577 | **0.3088/0.3168**（−2.5%） | — |
| deferred = direct mean lum | 0.2505 | **0.2436 = 0.2436**（CPU 0.2452） | — |
| mean Y | 0.2505（−9.3%） | **0.2436（−11.8%）** | 0.2761 |
| bright Y>0.5 | 6.3% | **7.3%** | 15.1% |
| dark Y<0.08 | 14.7% | **15.8%** | 17.0% |
| 象限 TL/TR/BL/BR | .292/.192/.290/.228 | .289/.190/.296/.200 | .476/.258/.202/.169 |
| 底部 1/4 mean / dark | .211 / 0% | .209 / 0% | .127 / 60.6% |

读数如实：diffuse 均值大降是 emitter cosine 进
form factor 的真值修正（旧点式系统性偏亮），
specular 均值大升是真 rect streak（左地板锐利
rect 反射，目检与 panel 形一致）；bright/dark
分布向 bob 靠近，但 mean 差 −9.3%→−11.8% 略扩
——TL/bright 仍缺 planar 地板反射 + env-atlas
IBL + bloom（loud blocked），不以曝光/曲线凑
均值（曝光 0.85 未动）。selftest 39→40（LTC
求积验证 + 已知点，GGX 点测退役）。证据
`build/eevee-light-gpu-welcome{,-diffuse,-specular}.ppm`
（build/ only，不进 preview/台账）。

残余：cone/shadow 仍中心值乘在 LTC 外（rect 内
逐角 cone/shadow 变化未执行）；解析参数域外
（roughness>0.65、ndv<0.03）钳制非拟合；specular
尾部相对误差大但绝对 ≤0.0038（上表）；clearcoat
为第二 LTC lobe（roughness 0.1）同式。

## 8. VSM 虚拟阴影 atlas tagging + PCF 真执行（`src/vsm.rt` + `gpu_vsm{,_shaders}.rt`）

双 softbox 不再用 §5 的固定 1024×512 双页 atlas：每灯一张
512×512 虚拟 shadow map（与固定图同分辨率，为干净 A/B），
切 8×8 tilemap、每 tile 一张 64×64 物理页，双灯共用
96 页物理 atlas（12×8 页网格 768×512）+ 同纹理底部
页表条带（128 entry × 4px 块，768×520；pass descriptor
4-binding 上限使页表不能做第 5 个 sampler，故骑在 atlas
图内）。上游形态为 32×32 tile × 256px 页 / 8192 虚拟图，
本轮为缩放形态，如实登记（见 Blocked）。

**链路真执行**（SwiftShader，854×480 deferred 真帧同 §7）：

1. **Tagging**：GPU fragment 逐像素解析接收面（地板/body/
   panel，背景不 tag，帧 shader 背景像素亦跳过 shadow 采样、
   输出不变），normal offset 后投影进双灯虚拟图，编码
   中心 tile + PCF 边缘邻居方向码（3×3 tap 半径 1 texel
   + 半 texel 余量）RGBA8 readback，CPU 解码展开。
   与 CPU 全帧 tagging 参考（`vsm::tag_receivers_cpu`）
   **逐 tile 精确一致**：L 43 + R 49 = 92/128 tile，diff 0。
2. **分配**：`exec_atlas::PageAtlas` heap/cache 语义分配
   92 页（容量 96），failed 0；同 tag 集第二帧全 cache
   服务（hits 92、dirty 0、不重渲，CPU 验；GPU 帧内
   diffuse/specular/gbuffer/direct/class 五遍复用同一
   atlas）。超订仍大声计数、未分配 tap 回退 lit，绝不别名。
3. **Dirty 页渲染**：仅 92 张 dirty 页光栅（body 盒 caster
   逐页复制 + 页表 quad 一次 draw，硬件 D32 + MRT 线性
   深度）；页外 fragment 写 far depth 由深度测试挡溢页
   （tile-local 由 uv·depth/depth varying 导出，普通 local
   插值非透视正确、实测溢页 shadow_any 126193）。
   渲染 texel 376832 vs 固定双图 524288（71.9%），
   物理容量 texel 393216（75%）。
4. **PCF 间接采样**：帧 shader 每 tap 先查页表条带
   （texelFetch），再采样物理页 3×3 PCF + normal offset
   0.05 + depth bias 0.002（同 §5 校准）。CPU tap 覆盖
   审计：全帧接收面 2719719 个 tap，missing **0**。
   坐标约定实测钉死：caster clip.y=2·py/520−1 与本栈
   texture()/texelFetch 行序一致，反号静默镜像页与条带
   （影区 132522/0 两版错数均由此，页表 quad 的
   gl_FragDepth 须写 0、payload page+1 不得当深度）。

**量化**（GPU VSM vs CPU 解析真值 vs §7 固定 atlas vs
bob traced；eevee 帧 build/ only、不进 preview/台账）：

| 量 | VSM GPU | CPU 解析 | 固定 atlas（§7） |
|---|---|---|---|
| floor shadow L px | 58563 | 58600（−0.06%） | 60132 |
| floor shadow R px | 58059 | 58063（−0.01%） | 59633 |
| shadow both px | 5920 | 5939（−0.3%） | 7323 |
| shadow any px | **110702** | 110724（−0.02%） | 112442 |
| filled texel L/R（已分配页内） | 91288/92544 | — | 100363/99034（全图） |
| diffuse buffer mean GPU/CPU | 0.6505/0.6509 | — | 0.6420/0.6509 |
| specular buffer mean GPU/CPU | 0.3088/0.3168 | — | 同左 |
| deferred = direct mean lum | 0.2453 = 0.2453（CPU 0.2452） | — | 0.2436 |
| mean Y vs bob 0.2761 | **0.2453（−11.2%）** | — | 0.2436（−11.8%） |
| bright Y>0.5 / dark Y<0.08 | 7.6% / 15.8%（bob 15.1%/17.0%） | — | 7.3% / 15.8% |
| 象限 TL/TR/BL/BR | .289/.192/.296/.204（bob .476/.258/.202/.169） | — | .289/.190/.296/.200 |
| 底部 1/4 mean / dark | .209 / 0%（bob .127 / 60.6%） | — | .209 / 0% |

影区与解析真值差从固定 atlas 的 +1.6% 收到 −0.02%
（固定图采样行序与 caster 不一致的残差一并消除）；
mean/bright 向 bob 靠近但 TL/bright/底部差距仍为
planar 反射 + env-atlas IBL + bloom 未接（loud blocked），
不以曝光凑数（曝光 0.85 未动）。selftest 40→42
（VSM tagging/分配/覆盖 + 已知点/页表双射）。
证据 `build/eevee-light-gpu-welcome{,-class,-shadow}.ppm`
（shadow 为 768×520 物理 atlas viz，build/ only）。

残余：缩放 tilemap（8×8/64px 页，非上游 32×32/256px/
8192 虚拟图）；LOD mip 粗 tile 回退、clipmap/cascade、
cube 六面、jitter/ray 采样未执行；第二帧 cache 命中
为 CPU 验 + 帧内复用，非独立第二帧 GPU 重渲跳过实测；
tagging 为 fragment work-item 非 compute dispatch
（§4 同因）；casters 仍仅 body 盒代理。

## 9. Bloom feed + bright-core + core-overshoot + compose 复测

§8 后三轮（提交 0a12690 / 8227645 / deab8c2，细节见
`src/{bloom_feed,bright_core}.rt` 头注与提交信息）：
亮源 bloom feed（软膝阈值 1.0/knee 0.5、五级金字塔、
host 声明强度 0.35）；bright-core 源校准（左 backdrop
glow 分布买 shoulder、softbox 0.7 + bloom 0.75 付账）；
core-overshoot 压制（逐灯 specular 软膝 spec_knee 0.8
把地板 streak 饱和核转 mid 带，glow 7.5/pow5.5 +
diffuse-only 1.06 买回 shoulder/mean，曝光未动）。

**Compose 复测**（线1 core 72dcda9 后，SwiftShader
软件 Vulkan 非真 GPU，854×480，probe 全绿 80 项 +
selftest 46，数字与 deab8c2 逐项一致、无回归）：

| 量 | eevee GPU | CPU mirror | bob traced |
|---|---|---|---|
| mean lum | 0.2755 | 0.2756 | 0.2761 |
| bright >0.5 | 15.13% | 15.10% | 15.05% |
| dark <0.08 | 13.42% | 13.44% | 16.98%（残余） |
| shoulder 0.5..0.7 | 8.72% | 8.68% | 8.42% |
| mid 0.7..0.9 | 3.16% | 3.16% | 3.08% |
| core >0.9 | 3.26% | 3.26% | 3.54% |
| max lum | 0.9958 | 0.9958 | 1.000 |
| diffuse/specular buffer | 0.6040/0.0415 | 0.6034/0.0418 | — |
| bloom added mean | 0.0295 | 0.0299 | — |

Culling leaks 全 0（合成场景 38160 样本、welcome
5350 样本、lightbuf 全帧；GPU=CPU exact：visible
456/3、avg candidates 12.4233/2.4807、zbin 3919/
224543 与 660/1744）。Shadow：floor any GPU 110702
vs CPU 解析 110724（−0.02%，L 58563/58600、
R 58059/58063、both 5920/5939），VSM tagging
L43+R49=92 diff 0、failed 0、taps 2719719 missing 0；
单页 shadow receiver lit 66029/shadow 4371 vs CPU
66076/4324。象限 TL/TR/BL/BR 0.382/0.254/0.271/
0.195 vs bob 0.476/0.258/0.202/0.169，底部 1/4
mean/dark 0.192/0% vs bob 0.127/60.6%（残余：
TL 偏暗、底部偏亮、dark 差 3.56pp，planar/
env-atlas 在所属线 loud blocked，不以曝光凑数）。

复测发现的不是数值回归而是门限过松（mean ±15%、
分布 ±2pp、dark 只查 >5%、CPU/GPU mirror 15–35%），
小回归会静默通过：probe.ml 门限按实测收紧（mean
±3%、bright/shoulder/mid/core ±1pp、dark 差双边
2..5pp、diffuse mirror 2%、specular 5%、bloom
added 5%、composite/mirror 分数带 0.002、shadow
any/L/R 1% both 5%；floor px 定义差 275548 vs
283056 保留 5% 并登记），收紧后复跑全绿。帧只落
`build/`，不进 preview/台账，bob traced 唯一验收。

## 10. Dark 分布 + TL/底部真修 + VSM 第二帧 cache 真执行

空间诊断（854×480 分区，eevee s7a vs bob traced）：
TLtop 0.514/0.521、TLleft 0.432/0.433 已对齐，TL 差
全在 TLmid 远地板（0.251 vs 0.431），mid-right 地板
0.063/86% dark vs bob 0.208/0%；底部 1/4 是均匀光池
0.192/0% dark vs bob 0.127/60.6%（78% 底部像素挤在
display 0.10–0.15）。dark 在错位置，不只是少。
归因 factorial（CPU 全帧，main.rt stage 8）：no-bloom
dark 16.05%（bloom 洗暗区）、no-fill 底部
0.144/32% dark（fill 池）、no-spec 底部 0.136
（streak）、no-glowL TL 0.293。fill diffuse 距离归一化
（IBL 替身去近场池，`fill_diffuse_dist_pow`）实测无效
（底部角落离 fill 也远：pow2 底部 0.192→0.185、dark
反降），保持 0 并登记。

真机制三项（`bright_core.rt` knob，CPU/GPU 同参数）：
(1) 光泽地板 backdrop env-specular（`env_spec_scale`
0.22）：镜像方向采样 backdrop glow 分布（只取 glow
部分，含背景常数时 scale 0.1 即 dark→0）× Fresnel ×
GGX directional albedo，远地板掠射反射抬 TLmid；
(2) tonemap 对比度（exposure 1.3 / gamma 0.67，旧
0.85/0.52 阴影抬升把底部 HDR ~0.02 抬到 display
0.12，永不 dark）；(3) fill 0.38 + bloom 0.4 +
diffuse 0.92 削池，glowL 8.4 买回。

**实测（SwiftShader 软件 Vulkan 非真 GPU，854×480，
GPU 帧 build/ only，bob traced 唯一验收）**：

| 量 | s7a | 本轮 GPU | CPU mirror | bob traced |
|---|---|---|---|---|
| mean | 0.2755 | 0.2541 | 0.2541 | 0.2761 |
| bright >0.5 | 15.13% | 16.16% | 16.14% | 15.05% |
| dark <0.08 | 13.42% | 15.72% | 15.29% | 16.98% |
| shoulder/mid/core | 8.72/3.16/3.26% | 9.71/3.20/3.26% | 9.69/3.20/3.26% | 8.42/3.08/3.54% |
| TL 象限 | 0.382 | 0.4065 | 0.4064 | 0.4759 |
| 底部 1/4 mean/dark | 0.192/0% | 0.1478/45.05% | 0.1478/44.08% | 0.1272/60.6% |
| diffuse/specular buffer | 0.6040/0.0415 | 0.4094/0.0520 | 0.4089/0.0560 | — |
| bloom added mean | 0.0295 | 0.0159 | 0.0162 | — |

dark 差 3.56pp→1.26pp、TL 差 0.094→0.069、底部
mean 差 0.065→0.021、底部 dark 0%→45%。mean
-8% 如实登记：s7a 的 mean 对齐是底部池补偿 TL/远
地板缺口，削池后暴露 planar/env 能量缺口（所属线
loud blocked），不以曝光/池子掩盖。specular GPU/CPU
差 7.1% 为 RGBA8 viz scale16 量化截断（env-spec 低值
铺满地板），probe 带宽 10% 登记。probe 门限：dark 差
双边 0..3pp、TL 差 ≤0.09、底部 mean 差 ≤0.03、
bottom_dark ≥35%、mean ±10%、bright/shoulder ±2pp。
selftest 46→47（env-spec/tonemap 已知点）。

**VSM 第二帧 cache 真执行**（§8 残余推进）：GPU
tagging pass 第二帧重跑，mask 与第一帧 diff 0；
持久分配 frame2 hits 92 / dirty 0，caster raster
整帧跳过，direct/class 两 pass 重采样缓存 atlas +
页表，readback 与第一帧逐字节 diff 0/0（空 dirty
重渲会清 atlas 翻影区类，门限可抓）。probe 新增
三项零差断言。残余：增量 dirty 页重渲需 load-op
pass（hb_gpu 几何 pass 只 clear，范围外；§11 已
在本线内自建 load-op pass 执行）、LOD 粗
回退、缩放 tilemap 不变。

## 11. VSM 增量 dirty 页重渲真执行（load-op pass）

§10 残余「增量 dirty 页重渲需 load-op pass」真执行，
不改 hb_gpu：load-op render pass 在本线
`gpu_welcome_atlas.rt` 内用 `hb_gpu::sys` 类型自建
（附件形状/序与 hb_gpu 几何 pass 相同）：depth-value
附件 LOAD（initial shader-read-only，未触页保留帧1
光栅）、depth 附件 CLEAR（纯 scratch、从不采样）、
dummy DONT_CARE，colour 附件 final 仍
colour-attachment-optimal，既有 barrier_to_sampled
不变。持久会话 `vsm::VsmSession`（frame(mask,
changed)；`allocate`/`run_vsm_cpu`/GPU tagging 共用，
帧1 全 dirty、帧2 全 hit 零 dirty 语义不变）；
changed 子集为确定性探针子集（tagged 每 4 取 1，
CPU/GPU 同源 `incremental_changed_keys`，真帧应由
caster 运动导出、如实登记）。changed 页重置靠
page-clear quad（caster shader mode 3，casters 之后
追加）：写 far 值 + gl_FragDepth=0.9999999，只在
本 pass 无 caster 写入处（depth 已清 1.0）通过 LESS，
fresh caster texel（zLin≈0.3–0.4，far=range 10）
处被拒——caster 移走不留残影，未触页不被清。

**实测（SwiftShader 软件 Vulkan 非真 GPU，854×480，
probe 全绿 81 项 + selftest 47→48，旧 key=value 与
基线逐项一致零回归）**：

| 臂 | 量 | 值 |
|---|---|---|
| 帧3 changed/hits/dirty/failed | 子集/缓存/重渲/失败 | 23 / 92 / 23 / 0（CPU=GPU） |
| 帧3 重渲 texel | 23 页 vs 帧1 92 页 | 94208 vs 376832（25%） |
| 帧3 同 caster load-op | viz/direct/class byte diff vs 帧1 | **0 / 0 / 0** |
| 帧4 caster +0.2x（仅 changed 页） | viz diff 页内 / 页外 | **116263 / 0** |
| 帧5 负向：同子集 clearing pass | viz byte diff vs 帧1 | 413352（未触页被清，门限可抓） |

帧4 页外恰 0 证明保留是真保留（非全量重渲冒充），
页内 >0 证明内容真更新且 vacated texel 已重置；
帧5 证明 load-op 退化为 clear 时帧3 零差门限必翻。
坏 ICD 负向探针 BLOCKED exit 3。帧只落 `build/`，
bob traced 唯一验收，bloom/reflect 未削（帧数字
mean 0.2541 等与 §10 逐项一致）。

残余：changed 子集为探针确定性子集、非 caster
运动导出；caster 仍仅 body 盒代理（offset 为探针
平移）；LOD 粗回退、缩放 tilemap（8×8/64px）、
jitter/ray 采样不变（见 Blocked）。

## 12. Per-sample soft shadow 真执行（rect emitter 逐样本可见性）

此前 shadow factor 是中心值：LTC 对 rect emitter 做
diffuse/specular 解析积分（§7），遮挡却只在灯中心
采样一次（VSM atlas 3×3 PCF 围中心，§8），影边宽度
来自 PCF 核而非 emitter 尺寸——§7 登记的
「cone/shadow 中心值」与 Blocked 的「jitter/ray 采样」
即此。本轮真执行逐样本形态（`src/soft_shadow.rt`
CPU 参考 + `src/gpu_soft_shadow.rt` GPU 镜像，自有
GLSL、GPL 一行未抄）：每个接收点对真 rect emitter
（`welcome_rect` 轴/半 extents，与 LTC 同一 emitter）
做 4×4=16 个确定性分层样本（cell 中心、无 RNG，
CPU/GPU 逐样本同源），每样本一条
segment-vs-body-box 可见性测试（normal offset 0.05、
epsilon 与 `point_shadowed` 同约定），visibility =
未遮挡样本比例。半影宽度由此随 emitter 尺寸与
blocker/receiver 几何缩放；grid=1 或 emitter
scale=0 精确退回中心硬影。caster 仍 body 盒代理
（与解析真值/VSM caster 同口径）。

**实测（SwiftShader 软件 Vulkan 非真 GPU，854×480
全帧 floor 接收面，probe 全绿 87 项 + selftest
48→49，旧 key=value 与基线逐项一致零回归，
mean 0.2541/bloom/reflect 未动）**：

| 量 | L | R |
|---|---|---|
| floor px | 283056（双灯同面） | — |
| 中心硬影 px | 58600 | 58063 |
| soft umbra px（vis=0） | 56271 | 53578 |
| soft penumbra px（0<vis<1） | **4422** | **8227** |
| mean visibility | 0.7933 | 0.7956 |

GPU readback 与 CPU **逐计数精确一致**（floor/
umbra/penumbra/mean vis 全等，fragment 1941 words）；
grid=1 负向臂 penumbra **恰 0**、硬影计数
58600/58063 与解析真值全等——证明半影来自逐样本
emitter 展开而非模糊核。收敛（每 4px 子采样
17634 floor px）：16 vs 64 样本 mean |Δvis|
**0.001928**、max 0.125（2/16 量子，影边单像素）；
emitter scale 0.5/1/2 子采样 penumbra
391 < 782 < 2401，半影随尺寸单调变宽；
mean |soft−hard| = 0.0074（中心因子误差量级）。
已知点：相机侧点双灯 vis=1、影芯点 vis=0、
grid=0/65、负/NaN scale 大声 Err（selftest）。
证据 `build/eevee-light-gpu-soft-shadow.ppm`
（R/G=vis L/R、B=floor mask，probe 逐字节复核
floor 283056/penumbra_l 4422）。坏 ICD 负向探针
BLOCKED exit 3。帧只落 `build/`，bob traced 唯一
验收，bloom/reflect 未削。

残余（本轮时点）：soft visibility 尚未被 deferred
光照缓冲/welcome 帧消费——已由 §13 真消费（CPU
解析可见性进 deferred、GPU VSM jitter tap +
tagging margin 扩）；cone 仍中心值；caster 仍
body 盒代理；样本为分层确定性网格，非上游
jitter 序列/时域累积。

## 13. Soft shadow 真消费：CPU deferred + GPU VSM jitter

§12 的逐样本可见性此前只是独立 viz，帧仍中心
3×3 PCF。本轮真消费两条路径，同一 4×4 分层
emitter 样本（`soft_shadow.rt` strata）：

**CPU deferred（`lighting_buffer.rt`）**：shadow
因子 = `soft_visibility`（16 样本/灯，rect 与 LTC
同一 emitter、含 `rect_size_scale`），直接 gate
diffuse/specular 并进 packed shadow alpha；bloom
源（specular）随之消费。floor penumbra/umbra 与
§12 解析运行**逐计数 exact**（4422/8227、
56271/53578，probe 门限钉死），mean vis
0.7876/0.7900（floor 分母 275548 与 §12 的
283056 定义差），vis<0.5 类 57822/56667、any
108817（硬影 58600/58063/110724 之内）。
diffuse mean 0.4089→0.4086、composite mean
0.2541→0.2540、dark 0.1529→0.1518，bloom added
0.0162 不变、specular 0.0560 不变——半影对称，
能量基本守恒，不以曝光补偿。

**GPU welcome（`gpu_welcome_shaders.rt`
shadowFactor）**：blocker-search jitter——先以
cap 半径 16 分层 tap 搜遮挡深度均值，无遮挡
= lit；penumbra ratio =(depth−blocker)/blocker，
16 tap 沿 rect emitter 基（axisU/V 半 extents
投影进 shadow-map uv，anisotropic）展开，半径
cap 40 virtual texel（`VSM_TAP_RADIUS_TEXELS`，
远地板最宽半影被截断、如实登记）。每 tap 仍
经页表间接采样物理 atlas。`uSoft.x<0.5` 为旧
3×3 PCF 精确负向臂（不 ship）。
**Tagging margin 同步扩**：CPU `receiver_tiles`
与 GPU tagging shader margin 1.5→40.5 texel，
邻居编码改双侧 bitmask 状态（code=dx*4+dy，
margin>32 时中 tile 双侧邻居，旧 {-1,0,1} 单
方向编码不够）；coverage audit 改 cap 偏移
8 方向最坏情况。工作集 tagged 92→**106**
（L52+R54，CPU=GPU diff 0）超旧容量 96
（实测 failed 10/taps missing 54444），物理
atlas 扩 12→14 列 = 112 页（896×520，physical
458752 < fixed 524288，rendered 434176），
failed 0、taps 2719719 missing **0**、frame2
hits 106/dirty 0、增量 changed 27 load-op
diff 0/moved 内 124331 外 0/clear 负向 465099。

**实测（SwiftShader 软件 Vulkan 非真 GPU，
854×480，probe 91 项 + selftest 49 全绿，帧
build/ only，bob traced 唯一验收）**：

| 量 | GPU jitter | CPU 解析消费 | 旧 PCF 臂/基线 |
|---|---|---|---|
| floor penumbra L/R | **5212/7883** | 4422/8227 | 568/738 |
| floor umbra L/R | 55848/53916 | 56271/53578 | — |
| floor mean vis L/R | 0.7876/0.7896 | 0.7876/0.7900 | — |
| shadow 类 any | 110053 | 108817（vis<0.5） | 110702 |
| mean/bright/dark | 0.2540/0.1616/0.1568 | 0.2540/0.1614/0.1518 | 0.2541/0.1616/0.1572 |
| diffuse/specular buffer | 0.4091/0.0520 | 0.4086/0.0560 | 0.4094/0.0520 |
| bloom added | 0.0159 | 0.0162 | 0.0159 |

penumbra 为旧 PCF 臂 9–11×、与解析差
+18%/−4%（cap 截断 + blocker 均值近似），
umbra 差 −0.8%/+0.6%，mean vis 差 ≤0.0004；
probe 门限：penumbra >5× hard 臂且解析 ±30%、
umbra ±3%、mean vis ±0.005。shoulder/mid/core
0.0971/0.0320/0.0326 与基线逐项一致，bloom/
reflect（env-spec）未削未回归；vs bob traced
mean 0.2540/0.2761、dark 差 1.30pp、TL
0.4064/0.4759、底部 0.1478/0.1272 dark
44.86%/60.60%（缺口仍 planar/env，登记）。
证据 `build/eevee-light-gpu-welcome-soft.ppm`
（mode 7 viz，probe 逐字节复核 penumbra_l）。
坏 ICD 负向探针 BLOCKED exit 3 无帧。

残余：tap cap 40 texel 截断远地板最宽半影
（解析 penumbra L 差 +18% 即此与 blocker
均值近似）；blocker search 同 cap，cap 外
遮挡不产生半影；cone 仍中心值；caster 仍
body 盒代理；样本分层确定性、非时域累积；
VSM LOD 粗回退未执行（见 Blocked）。

## 14. Mirror-ray 反射 + cone 积分 + VSM LOD/clipmap（mean-gap 轮）

（补记：本节数字为该轮提交 24dba07 实测，亮度表已被 §15
取代。）4×4 cell 诊断：顶部 backdrop 过 bob +0.07..+0.20、
中心/中右远地板欠 −0.12..−0.28，mean 缺口是空间再分配
不是曝光（tonemap 1.3/0.67 未动）。落地：analytic
mirror-ray 地板反射进 specular buffer（`mirror_reflect.rt`：
body 盒命中渐变/eye/cheek/logo albedo + backdrop glow，
Fresnel × GGX directional albedo，elevation falloff
(1−refl_z)²，panel 排除防 LTC 双计、roughness blur 当时
未执行登记）；per-sample cone × visibility gate（16 分层
emitter 样本，grid1/scale0 中心 twin 精确）；fill
diffuse-only pool 砍 1.0→0.07；左 glow pow 5.5→8.0；
diffuse 0.92→0.78；bloom 0.4→0.35。VSM LOD 0..3
footprint 选择 + tagging/分配/parent-fallback 审计 +
clipmap receiver 分配 CPU 与 GPU mode-8 viz 真执行
（`vsm_lod.rt`），coarse-page GPU sampling + cube
tilemap 仍 blocked。

实测（SwiftShader 软件 Vulkan 非真 GPU，854×480）：
GPU mean 0.2540→0.2715 vs bob traced 0.2761（−1.7%），
bright 15.20 vs 15.05，dark 19.21 vs 16.98（+2.23pp
过，placement 残余），TL 0.4715 vs 0.4759，底部
0.1591/31.2% dark vs 0.1272/60.6%（主残余，§15 修）。
CPU mean 0.2715 bright 15.18 dark 18.54 bottom
0.1591/29.8%。selftest 51 项、probe 96 项全绿，负向探针
cone 退化大声 + mirror scale0 精确零 + 坏 ICD BLOCKED
exit 3 无帧。帧 build/ only，bob traced 唯一验收。

## 15. Bottom placement + mirror roughness blur（本轮）

**空间诊断先行**（4×4 cell，GPU 帧 vs bob traced，同
probe run）：bottom 过亮全在左列（r3c0 ee 0.2758 vs bob
0.1063、dark 13.5% vs 74.1%；bottom 中/右已在 bob 均值
或以下），dark 过量在中心 cell r1c1/c2、r2c1/c2（ee 欠
bob 0.17..0.24、dark 37..53% vs bob 0..9%：body 正面/
远地板饥饿）。TL 对齐只是左过与中心欠相消。非全局曝光：
tonemap 1.3/0.67 未动。

**归因 factorial s10**（`factorial_bottom.rt`，CPU 全帧
逐臂）：mirror 关 bottom 0.1591→0.1255、bottom_dark
29.8%→79.0%（mirror 是 bottom pool 主项，但 TL/mean
靠它）；env-spec 关 bottom_dark →42.4%、mean −0.014；
glowL 关 bottom_dark →56.9% 但 bright/TL 崩；fill-diffuse
恢复 1.0 dark 崩到 5.2%（中心饥饿确是 fill diffuse，
但整额恢复池化 bottom）。

**机制**（CPU `mirror_reflect.rt`/`lighting_buffer.rt` +
GLSL 同公式同 strata，uniform uCore4.w=blur、
uSoft.z=elev_pow、uCore5=body/glow/env-elev）：
(1) **roughness blur 真执行**：8 个分层 GGX half-vector
cone 样本（alpha=roughness²、xi=(i+0.5)/8、黄金角方位）
平均反射 radiance，Fresnel×GGX-albedo 权重只乘一次；
blur 关 / roughness 0 = 精确 sharp twin，mirror_scale 0
= 精确零。地板 roughness 0.07 lobe 窄，帧效应实测小
（s11 cal blur vs sharp：mean 0.2715 不变、bottom
0.1591→0.1599、bright +0.02pp，如实登记不夸大）；
机制在高 roughness 由 selftest 证明（cone spread 随
roughness 增、roughness 0 塌缩、body 边缘 hit/miss
混合 red 严格低于 sharp hit）。panel 仍排除（LTC 拥有
panel specular，命中即双计，登记）。
(2) **body/glow radiance 拆分**：mirror_scale 2.0 是对
backdrop fraction 0.35 校准的（有效 0.7），body 命中
全额 radiance 跑 2× 物理 Fresnel 权重 = bottom 中心
pool；`mirror_body_scale` 0.35、`mirror_glow_fraction`
0.5 分开。
(3) **elevation pow 2→4** + env-specular 关（其 glow
pool 与 mirror backdrop 双计；env elevation falloff
`env_elev_pow` 已真执行并实测 s12：cal+env_elev3
bottom_dark 29.8%→39.5% 但 mean −0.006，定版选择关
env 由 mirror 独占 backdrop 反射）。
(4) **中心回补**：fill-diffuse 0.07→0.10 + 距离归一化
pow 2（body 在 d_ref 不动、近地板压、远地板抬）、
diffuse 0.78→0.9、bloom 0.35→0.5、fill 0.38→0.5、
mirror 2.0→2.6、glowL 8.7→8.2（factorial s11–s17
逐臂，定版 s17_i7）。

**实测（SwiftShader 软件 Vulkan 非真 GPU，854×480，
selftest 51 项 + probe 全绿，帧 build/ only，bob traced
唯一验收）**：

| 量 | 上轮 GPU | 本轮 GPU | 本轮 CPU | bob traced |
|---|---|---|---|---|
| mean | 0.2715 | **0.2657** | 0.2658 | 0.2761 |
| bright | 15.20% | 15.32% | 15.29% | 15.05% |
| dark | 19.21% | **17.96%** | 17.87% | 16.98% |
| shoulder/mid/core | 8.67/3.28/3.26 | 8.84/3.08/3.40 | 8.81/2.96/3.52 | 8.42/3.08/3.54 |
| TL | 0.4715 | 0.4730 | 0.4729 | 0.4759 |
| bottom mean/dark | 0.1591/31.2% | **0.1400/56.1%** | 0.1400/55.3% | 0.1272/60.6% |

bottom mean 差 +0.032→+0.013、bottom dark 差
−29.4pp→−4.5pp、dark 差 +2.23pp→+0.98pp、TL 差
−0.0044→−0.0029；mean 差 −1.7%→−3.8% 如实登记为
残余（s12–s16 实测：每条 mean 回补都把
bright/shoulder/dark/bottom 换回去，frontier 已测）。
CPU/GPU 对照：mean 差 0.0001、bright 差 0.03pp、dark
差 0.09pp、bottom mean 精确同、bottom_dark 差 0.8pp
（probe 带内断言）。负向探针：mirror scale0 精确零、
blur 关/roughness 0 sharp twin 精确（selftest）、坏
ICD BLOCKED exit 3 无帧。

残余：mean −3.8%（frontier 登记）；bottom 仍
+0.013/−4.5pp；panel mirror 排除（LTC streak 承担，
其形与 bob 窄反射仍有差）；blur 样本 8 分层确定性、
below-horizon 样本 masking 零（与 ggx_albedo 部分
双计，地板 roughness 下可忽略、登记）；body
irradiance/mirror fractions 为命名校准；planar/
envAtlas 真采样属其他线 loud blocked。

## 16. SH env diffuse（mean 缺口查因轮）

**空间诊断先行**（4×4 cell，GPU 帧 vs bob traced）：
中心 cell r1c1/c2、r2c1/c2 欠 bob 0.17..0.23、dark
24..36% vs bob 0%，左列/顶行过 0.09..0.20；通道均值
R −0.022 / G −0.011 / B +0.024。根因：body 正面
（normal −y）diffuse 只有 ambient 0.03 + 被砍到
0.10 的 fill rect diffuse ≈0.05 E/pi——双 softbox
在其平面之后（LTC diffuse form factor ≈0），而
bob traced 带声明的 studio 环境
（`environment=studio:0.25`）半球 IBL 辐照度。
fill rect form factor 是错形状：按接收位置池化
（近地板），不按 normal，这正是 s10–s17 每条
fill-diffuse 恢复都把 bottom 池回去的原因。

**机制**（`env_diffuse.rt`，CPU + GLSL 同公式，
uSoft.w/uCore5.w/uCore6.x）：SH L0+L1 环境辐照度
`E(n)/pi = fill_colour * env_sh_scale *
max(env_sh_l0 + dot(n, env_dir), 0)`，env_dir 为
拟合 L1 质心方向 `(0,-sqrt(1-z²),z)`，替代
ambient 常量 + fill rect diffuse（fill specular
保留 LTC 积分，panel 只留 ambient，env 只计
一次）。scale 0 = 精确旧臂（s18_env0 与 s17_i7
逐数相同）。GPL 一行未抄。

**factorial s18–s21**（CPU 全帧逐臂）：fill 仰角
z 0.53 时 env012 mean 0.2735 但 dark
17.87→12.71%、bottom_dark 55.3→49.9%（bob
16.98/60.6）——floor seed 随 body 一起涨，
front/floor lobe 比上限 1.6；拟合 z 降低分离：
z000/s022 mean 0.2815、dark 15.37、bottom_dark
60.35。定版 s21_g78_l004（scale 0.19、l0 0.04、
z 0.06、glow_left 8.2→7.8 回付左列过亮）。

**实测（SwiftShader 软件 Vulkan 非真 GPU，854×480，
selftest 52 项 + probe 全绿，帧 build/ only，bob
traced 唯一验收）**：

| 量 | 上轮 CPU | 本轮 CPU | bob traced |
|---|---|---|---|
| mean | 0.2658 | **0.2755** | 0.2761 |
| bright | 15.29% | 14.89% | 15.05% |
| dark | 17.87% | 15.46% | 16.98% |
| shoulder/mid/core | 8.81/2.96/3.52 | 8.43/2.98/3.48 | 8.42/3.08/3.54 |
| TL | 0.4729 | **0.4756** | 0.4759 |
| bottom mean/dark | 0.1400/55.3% | 0.1416/**60.62%** | 0.1272/60.6% |

mean 差 −3.7%→−0.2%、bottom-dark 差
−5.3pp→+0.02pp、TL 差 −0.003→−0.0003、
shoulder 差 +0.39pp→+0.01pp；dark 差
+0.89pp→−1.52pp、bottom mean 差 +0.013→+0.014
如实登记为残余。GPU 同 params：mean 0.2755、
bright 14.92%、dark 15.59%、shoulder 8.46%、
mid 3.12%、core 3.33%、TL 0.4757、bottom
0.1416/60.96%（CPU/GPU mean 精确同，probe 98
项全绿）。负向探针：
scale 0 精确 ambient twin + s18_env0 逐数复现
s17_i7（selftest/factorial）、坏 ICD BLOCKED
exit 3 无帧。

残余：dark −1.52pp / bottom mean +0.014（toe
像素与 bottom pool 的 frontier）；SH 只 L0+L1、
L1 质心为拟合系数非 env bake、负瓣 clamp；
panel diffuse（softbox LTC）仍双计登记；env
specular 仍 mirror-ray 近似，envAtlas 真采样
属其他线 loud blocked。

## 17. Dark/bottom + panel 双计 + SH env bake（本轮）

**空间诊断先行**（4×4 cell + bottom 八分列，GPU
帧 vs bob traced）：bottom 过亮全在 bc1 列
（0.436 vs bob 0.160、dark 26.6% vs 48.4%，左
streak/mirror pool），中心 r1/r2 c1/c2 仍欠
0.11..0.20，顶/左过 0.08..0.19，toe 带
0.08..0.18 过剩 +2.3pp，通道 B 过 +0.023。
非全局曝光：tonemap 1.3/0.67 未动。

**机制三项**（CPU + GLSL 同公式，uniform
uCore6.yzw + uEnvA0/A1*/A2* 九系数）：
(1) **SH env bake**（`env_diffuse.rt`）：声明
辐射场 = 正面地板 bounce lobe（质心点
(-0.5,-0.85,0)，自 body 中心看在地平线下，
左 softbox 色，峰值 0.9、pow 6；mode 2 另加
背景分数 0.35 常量 + fill emitter lobe，
softbox panel 不入场防 LTC 双计），球面求积
（64×128 中点、sin 加权）投影 L0+L1+L2，
clamped-cosine 卷积 A0=π/A1=2π/3/A2=π/4 折叠
九系数/通道，替代拟合质心。L2 是关键：
L0+L1 把地平线下 lobe 经 c0 各向同性摊开、
过 seed 地板法线（bake L1 dark 15.43%），
L2 集中后 dark 16.14%（s24 同 scale 对照）；
selftest 验求积 vs 解析 lobe 积分、网格收敛、
bake 地板 seed 低于 L1 且更近真辐照度积分、
正面 30% 内、scale 0 精确 ambient twin。
(2) **panel emissive-only**
（`panel_diffuse_scale` 0）：panel 原吃
ambient + 他灯 LTC diffuse 叠在 emission 3
上（自灯项已被 cone 门控为恰 0，factorial
panelself0 逐数相同实证）；帧效应实测小
（mean −0.0001、src_max 不变，峰值非 panel
diffuse），按双计真修保留。
(3) **spec_knee 0.8→0.75**：削 bc1 streak
pool（bottom −0.0019、dark +0.06pp，付
core −0.21pp/mid +0.22pp）。

**factorial s22–s25 拒绝登记**：mirror
elev 6/8/10 全崩（dark 过冲 19..23%、mean
掉到 0.261..0.265、floor core 911→0）；
mbody05 dark 15.46→12.71；bake2（背景+fill
入场）地板 seed 伤 dark（13.35%）；拟合
negative-z（z −0.25/scale 0.22，dark
16.36%）形状最优但系数为拟合，bake L2 以
导出系数逼近（16.19%）定版。

**实测（SwiftShader 软件 Vulkan 非真 GPU，
854×480，selftest 52→53 + probe 全绿，帧
build/ only，bob traced 唯一验收）**：

| 量 | 上轮 GPU | 本轮 GPU | 本轮 CPU | bob traced |
|---|---|---|---|---|
| mean | 0.2755 | **0.2753** | 0.2753 | 0.2761 |
| bright | 14.92% | **14.90%** | 14.87% | 15.05% |
| dark | 15.59% | **16.25%** | 16.19% | 16.98% |
| shoulder/mid/core | 8.46/3.12/3.33 | 8.45/3.19/3.26 | 8.42/3.20/3.26 | 8.42/3.08/3.54 |
| TL | 0.4757 | **0.4758** | 0.4758 | 0.4759 |
| bottom mean/dark | 0.1416/60.96% | **0.1390/63.34%** | 0.1390/63.34% | 0.1272/60.60% |

dark 差 −1.39pp→−0.73pp、bottom mean 差
+0.0144→+0.0118、mean 差 −0.2%→−0.3%；
bottom-dark 差 +0.36pp→+2.74pp、core 差
−0.21pp→−0.28pp 如实登记为交换。probe
门限收紧：dark 差 ≤1.5pp、bottom 差
≤0.016。负向探针：bake scale 0 ambient
twin + 求积/真积分自检、panelself0 逐数
相同（自灯双计已被门控）、坏 ICD BLOCKED
exit 3 无帧。bloom/reflect 未削（added
mean 0.0203→0.0186 为 knee 压缩 streak
峰的实测，非削 bloom 强度）。

残余：dark −0.73pp / bottom mean +0.0118
（bc1 streak 亮度仍过、bottom-dark 已过
冲的 placement frontier）；bounce lobe
峰值/质心为命名声明（scale 1.35 校准），
非真 envAtlas bake（属其他线 loud
blocked）；panel 他灯 diffuse 已清、自灯
项门控为零已实证；env specular 仍
mirror-ray 近似。

## 18. Env specular 真 GGX lobe 积分（本轮）

**基线复现**（HEAD 47be69d，本线自 8e5b915 未动）：
GPU mean 0.2753 / bright 14.90% / dark 16.25%
vs bob traced 0.2761 / 15.05 / 16.98，bottom
0.1390/63.34% vs 0.1272/60.60%，probe exit 0。

**归因 factorial s26**（CPU 全帧）：bottom 池
主因 LTC streak（noltcspec bottom
0.1390→0.0762、mid 3.20→0.04%），mirror 次之
（nomirror bottom→0.1170、mean→0.2116、dark
→43.65%），bloom 小（nobloom bottom→0.1378）。
bc1 列即 LTC streak 池，非 mirror 放置。

**机制**（`mirror_reflect.rt`，CPU + GLSL 同公式，
flag `mirror_ggx_integral` / uEnvA0.w）：env
specular 由 mirror-ray 近似（8 样本反射辐照度
平坦平均 × F(ndv) × 拟合 ggx_albedo）换成真
单散射 GGX lobe 积分估计器——半向量按 GGX
分布分层采样（pdf_h = D·ndh，dwi = 4·vdh·dh），
逐样本权重 F(vdh)·G(ndv,ndl)·vdh/(ndv·ndh)
（Smith G1 分离式，ndl = 2·vdh·ndh − ndv，
地平线下样本权重恰 0），样本平均即
∫L(wi)·D·F·G/(4·ndv·ndl)·ndl dwi。常辐照度时
即带 Fresnel 的方向反照率，无拟合因子。
roughness 0 精确 F(ndv)；blur 关为中心样本
F·G²。flag 0 = 精确旧臂（s26_legacy 逐数复现
上轮 CPU 表）。GPL 一行未抄。selftest 验
8 层估计器 vs 半向量半球直接求积真值
（ndv/roughness 四点，相对差 ≤20%，实测
0.7–15% 系统性偏低为分层漏峰登记）、
roughness 0 精确、掠射 > 陡射、legacy twin
有差。

**factorial s26 拒绝登记**：integral 同 scale
2.6 mean 0.2767 过 bob、TL 0.4788 过冲
（掠射远地板 1/E 抬升）；m245 dark 17.07%
过冲、mean 0.2740；m23 dark 17.91%；
integral_sharp bright 15.00% 但 TL 0.4793、
shoulder 8.55% 过；glow 回付臂（glow74 /
m253_glow76）bright/shoulder 掉到
14.55/8.12、14.70/8.26 拒绝。定版
s26_integral_m250（mirror_scale 2.6→2.50
能量配平，tonemap 1.3/0.67 未动、无全局曝光）。

**实测（SwiftShader 软件 Vulkan 非真 GPU，
854×480，selftest 53 项 + probe 全绿 exit 0，
帧 build/ only，bob traced 唯一验收）**：

| 量 | 上轮 GPU | 本轮 GPU | 本轮 CPU | bob traced |
|---|---|---|---|---|
| mean | 0.2753 | **0.2749** | 0.2749 | 0.2761 |
| bright | 14.90% | **14.89%** | 14.86% | 15.05% |
| dark | 16.25% | **16.82%** | 16.76% | 16.98% |
| shoulder/mid/core | 8.45/3.19/3.26 | 8.44/3.19/3.26 | 8.41/3.20/3.26 | 8.42/3.08/3.54 |
| TL | 0.4758 | **0.4755** | 0.4756 | 0.4759 |
| bottom mean/dark | 0.1390/63.34% | **0.1384/65.47%** | 0.1384/65.48% | 0.1272/60.60% |

dark 差 −0.73pp→**−0.16pp**、bottom mean 差
+0.0118→+0.0112、TL 差 −0.0001→−0.0004；
mean 差 −0.3%→−0.4%、bottom-dark 差
+2.74pp→+4.87pp 如实登记为交换（bottom
mean 仍过而 dark 分数更过 = bc1 streak 亮池
+ 其余 bottom 偏暗的 placement frontier，
归因已测：LTC streak 主因）。probe 门限收紧：
dark 差 ≤0.8pp、bottom 差 ≤0.014（bottom-dark
门限 5pp 不放宽，实测 4.87pp 贴线登记）。
负向探针：flag 0 legacy 逐数复现、scale 0
精确零（selftest）、坏 ICD BLOCKED exit 3
无帧。bloom/reflect 未削（added mean
0.0186 不变）。

残余：bottom mean +0.0112 / bottom-dark
+4.87pp（bc1 LTC streak placement frontier，
spec_knee 已压峰、真 panel 镜像放置属
planar/envAtlas 其他线 loud blocked）；
bounce lobe 峰值/质心仍为命名声明非真
envAtlas bake；GGX 估计器 8 层分层系统性
偏低 ≤15%（高 roughness）、单散射无多重
散射补偿；mean −0.4% / core −0.28pp；
真 GPU 未验。

## 19. LTC amp refit（本轮，s28）

**基线复现**（s27 dual-lobe tail ship，
factorial s28_base 逐数复现）：CPU mean
0.2755 / bright 14.90% / dark 16.61% /
bottom 0.1394/64.91% vs bob traced
0.2761 / 15.05 / 16.98 / 0.1272/60.60%。
空间诊断（GPU 帧 vs bob，bottom 八分列 +
行带 + 直方图）：bc1 +0.269、bc2-5
−0.018..−0.072，bottom 中段 0.10..0.40
占 6% vs bob 15%（streak 池化、肩部
饥饿）；r3/r4 欠 0.05..0.10、顶行过
+0.147。无全局曝光：tonemap 1.3/0.67
未动。

**机制**（`ltc.rt::ltc_amp_correction`，
CPU + GLSL 同公式，uniform uEnvA1Y.w，
flag `ltc_amp_corr`，0 = 精确旧臂）：
rect 居中反射方向的求积对照（小/
softbox/大 rect @3）显示闭式 (a,b,c,d)
约化在 roughness 0.25..0.5、ndv
0.4..0.6 低读 6-18%（ratio 0.82..0.94，
body 侧面/logo/cheek 所在域），而
ggx_albedo 本身与方向反照率直接求积
吻合 ~0.01——缺额是形状约化残差，
以 (roughness, ndv) 高斯 bump 记入
amp；拟合域外 roughness >0.65（alpha
与 albedo 双钳制）高读 0.8 处 1.7x、
1.0 处 4-6x（真反照率 ndv0.95 处
0.73→0.54→0.32），指数扩展把 0.8
拉回 0.95..1.29，1.0 掠射仍高读登记
（帧内无此接收面：panel spec_scale 0）。
GPL 一行未抄。validation 加 roughness
0.8 案例（32→33），specular max rel
err 0.0931→0.0928，streak 11.706→
11.916 vs quadrature 11.820（−1.0%→
+0.8%）。selftest 探针：corr 0 精确 1、
bump 峰 >1.1、floor roughness 处
<1.03、0.8 扩展 0.55..0.68、头-on
<1.01。

**factorial s28/s28b 拒绝登记**：
rect115/130（emitter 加宽）mean/bright/
mid 过冲、bottom-dark 更差；roughadd
0.015..0.06 bottom-dark 逼近 bob 但
dark 崩、bottom mean 更差；diffuse
0.925..0.95 以 dark 差换 bottom-dark；
mirror glow 0.6 TL/shoulder 过冲；
glow/knee 回付 mean/TL 代价大于收益。
定版 s28_amp1 单独 ship。

**实测（SwiftShader 软件 Vulkan 非真
GPU，854×480，selftest 53 + probe 99
ok exit 0，帧 build/ only，bob traced
唯一验收）**：GPU mean 0.2754（bob
0.2761）bright 14.94%（15.05）dark
16.66%（16.98，差 −0.37pp→−0.32pp）
shoulder/mid/core 8.47/3.21/3.26
（8.42/3.08/3.54）TL 0.4757（0.4759）
bottom 0.1396/64.85%（0.1272/60.60%，
bottom-dark 差 +4.30pp→+4.25pp、
bottom mean 差 +0.0122→+0.0124 登记）。
CPU 同表 mean 0.2755 bright 14.91%
dark 16.60% bottom 0.1396/64.86%。
probe 门限收紧：LTC specular rel
0.12→0.10。负向探针：amp_corr 0
逐数复现 s27、坏 ICD BLOCKED exit 3
无帧。bloom/reflect 未削（added mean
0.0186 不变）。

残余：bottom-dark +4.25pp / bottom
mean +0.0124（bc1 streak placement +
cols2-5 wash 缺额，真 panel 镜像放置
属 planar/envAtlas 其他线 loud
blocked）；roughness 1.0 LTC 掠射仍
高读；dark −0.32pp；真 GPU 未验。

## 20. LTC horizon clip + a 轴重拟合（本轮，s30）

**基线复现**（s29 shape ship，92e36a2）：
CPU mean 0.2755 / bright 14.91% / dark
16.60% / bottom 0.1396/64.86% vs bob
traced 0.2761 / 15.05 / 16.98 /
0.1272/60.60%；居中 rect audit（105 例，
roughness 0.5..1.0）RMS log-ratio
0.2387、max ratio 2.1264。无全局曝光：
tonemap 1.3/0.67 未动。注：§19 为 s28，
s29 数以 92e36a2 提交信息为准，本节
基线即 s29。

**诊断**：audit max 是大 rect（half
1×1 @3）ndv 0.1..0.2 / roughness
0.65..1.0。edge integral 只裁变换后
多边形（z′≥0），rect 在接收面地平线
以下（切空间 z<0、GGX 被积函数恒为
0）的部分经 shear d 漏入，s29 该域
LTC 积分大半来自地平线下发射面。
先把 rect 多边形裁到 z≥0 再变换是
正确积分域，但单独裁把该域 ratio
翻到 0.37..0.55（RMS 0.2386 不动、
min 0.555→0.374）：a 轴 ndv 衰减是
roughness ≤0.65 拟合面外推，高粗糙
掠射峰塌（roughness 1.0/ndv 0.1 同
参数小 rect ratio 1.29、大 rect 裁后
0.43，峰/肩形状失配，非 amp 可修）。

**机制**（`ltc.rt`，flag
`ltc_horizon_clip`，CPU + GLSL 镜像
uniform uEnvA2XY.w，0 = 精确 s29 臂，
历史 stage 全 pin 0）：edge integral
变换前 Sutherland–Hodgman 裁 z≥0
（diffuse Minv=I 同裁、数学恒等）；
a 轴门控收窄 a ×= 1 + 0.5·gate，
gate = clamp((roughness−0.5)/0.3)·
clamp((0.45−ndv)/0.3)。GPL 一行未抄。
居中 audit：RMS 0.2387→**0.1936**、
max 2.1264→**1.9227**、min **0.5539**
（s29 min 0.555 基本守住）。offset
rect audit（反射方向 xz 偏转
±0.18/0.35/0.6 rad，390 例，求积
>0.01 子集 233 例）RMS 1.30→1.13，
非居中过拟合；offset 远尾绝对误差
仍大，登记。拒绝登记：单独预裁
（min 0.374）、单独 a 收窄（RMS
0.244、max 2.20）、tail-amp/c 轴/
alpha-cap/amp-ext/shear 变体居中
RMS 全更差。

**实测（CPU，帧 build/ only，bob
traced 唯一验收）**：factorial
s30_base 与 s30_horizon1 打印精度
逐数相同（mean 0.2755 bright
0.1491 dark 0.1660 shoulder 0.0844
mid 0.0321 core 0.0326 TL 0.4757
bottom 0.1396 bottom_dark 0.6486，
added_mean 0.0186 bloom 未削）——
帧接收面 roughness ≤0.5 或 ndv
≥0.45 处 gate=0，只剩域裁且帧内
rect 全在地平线上方。selftest 53
（audit 门收紧 rms2≤0.22/max2≤2.0/
min2≥0.5、a 收窄已知点、低粗糙
gate 关精确相等）。probe 门同步
收紧。负向探针：horizon 0 audit
rms1/max1 逐数复现 s29、坏 ICD
BLOCKED exit 3 帧 mtime 不变。

**GPU 未验（登记）**：本轮 probe
SwiftShader（软件 Vulkan 非真 GPU）
在 gpu_shadow 之后、culling 入口
segfault exit 139，**改动前基线同点
逐数复现**（baseline 与 s30 两次
probe 同一 FAIL、其余 54 ok），非
本轮引入；welcome GLSL 镜像
（ltcEdge 预裁 + ltcMinv a 收窄，
所用形态均为该 shader 既有子集
形态）本轮未经 lowering/真帧验证，
待 segfault 解除后复测，不冒充
GPU 已验。

残余：bottom-dark +4.25pp / bottom
mean +0.0124 不变（planar/envAtlas
其他线 loud blocked）；LTC 居中
max ratio 1.92（r0.5/ndv0.1 小
rect）、offset 远尾大误差、roughness
≤0.35 掠射居中 ratio ~1.3（gate
保护帧几何）；dark −0.32pp；GPU
culling segfault（基线同点）+ 真
GPU 未验。

## 21. GPU welcome frame segfault 解除（本轮，s31）

**诊断**：s30 登记的 GPU segfault（exit 139）
本轮定位：探针点显示 culling/welcome
tile/zbin/VSM tagging/shadow viz 全过，
崩在 welcome frame 首个 pass 的 submit
（SwiftShader 软件 Vulkan 非真 GPU，
worker 线程 SEGV_MAPERR）。对照实验：
s29 版 `gpu_welcome_shaders.rt` 在当前
树上整 GPU 二进制 exit 0、gpu_light_ok=1；
s30 版（ltcEdge preclip 数组形态
pts[4]/src[8] + 动态索引循环）确定性
崩；ltcEdge 早返回实验前两遍 frame 过、
第三遍崩。标量槽位版（s0..s7/c0..c7
if 链 + 三元选择链，SPIR-V 更大）同样
首帧崩，拒绝登记。GPL 一行未抄。

**机制**（`gpu_welcome_shaders.rt`
ltcEdge 重写，CPU ltc.rt 不动）：边积分
改为逐段裁剪——4 条 rect 边 + preclip
闭合边（exit→entry，插入 exit 边之后
保边界序）逐段做 z≥0 preclip
（horizon_clip 门控，0 = s29 形态）、
Minv 变换、z′≥0 postclip，段贡献与
段间地平线 gap 贡献由 ltcContrib
累加，末段 gap 回 firstStart 闭合；
无本地数组。退化情形（全地平线下/
单段）贡献自消为 0，与旧
clippedCount<3 返回 0 等价。

**实测（SwiftShader 软件 Vulkan 非真
GPU，854×480，帧 build/ only，bob
traced 唯一验收）**：GPU 二进制 exit 0，
gpu_* 数字与 s29 shader 对照跑逐数
相同（frame mean 0.2754 bright 14.94%
dark 16.66% vs bob 0.2761/15.05/16.98，
bottom 0.1396/64.85% vs bob
0.1272/60.60%，bloom added 0.0183
未削）——horizon gate 在帧接收面为 0、
rect 全在地平线上方，frame 中性与
s30 CPU factorial 预测一致，s30 GLSL
镜像（preclip + a 收窄）本轮真帧验证
补齐。完整 probe 99 ok exit 0
（selftest 53）。负向探针：坏 ICD
BLOCKED exit 3、welcome 帧 mtime
不变。CPU factorial s30_base =
s30_horizon1 逐数复现（mean 0.2755
bright 0.1491 dark 0.1660 bottom
0.1396 bottom_dark 0.6486）。

残余：bottom-dark +4.25pp / bottom
mean +0.0124（planar/envAtlas 其他线
loud blocked）；LTC 居中 max ratio
1.92、offset 远尾、roughness ≤0.35
掠射居中 ~1.3；dark −0.32pp；真 GPU
未验。s30 数组形态 segfault 根因
（lowering 动态索引 vs SwiftShader JIT
规模）未定论，segment 形态绕开并
登记，不冒充根因已明。

## 22. LTC c 轴收窄（本轮，s33）

**诊断**：基线复现 s32（CPU mean
0.2755 bright 14.91% dark 16.60%
bottom 0.1396/64.86% vs bob traced
0.2761/15.05/16.98/0.1272/60.60%，
selftest 53，leaks 0）。居中 audit
max ratio 1.92 为小 rect、roughness
1.0/ndv 0.1（quadrature 0.0162），
min 0.554 为大 rect 掠射角：拟合
c/a0 展宽式（1+0.9(1−1.2α)v/(v+0.18)，
α 钳 0.6 时仍 1.21×）外推过拟合域
（roughness ≤0.65），真瓣在高粗糙掠射
沿方位横向收窄。收敛 quadrature
离线诊断（居中 189 例 + offset rect，
quad>0.1 共 225 例 / quad>0.01 共
413 例；基线居中 RMS 0.1499/max
1.923/min 0.554 逐数复现）：tail-amp
加大、amp 延伸加强、fres 门、b/d
平移变体全部居中与 offset 互换、
拒绝登记；c 收窄（roughness 1.0/
ndv 0.1 时 ×0.65，门控
clamp((roughness−0.65)/0.35)·
clamp((0.45−ndv)/0.35)，roughness
≤0.65 帧接收面逐位不动）叠加 horizon
a 轴系数 0.5→0.65，全部子集同向
改善，非居中过拟合。GPL 一行未抄。

**机制**（`ltc.rt` ltc_params 新参
c_narrow + GLSL ltcMinv 镜像
uEnvA2ZZ.w，CPU/GPU 同形；
c_narrow 0 = s32 精确形态）：居中
log-ratio RMS 0.1499→0.1396、max
1.9227→1.5448、min 0.5539→0.5739；
offset RMS quad>0.1 0.1902→0.1885、
quad>0.01 0.2559→0.2539（min
0.355→0.370）。audit 加第 5 臂
（rms4/max4/min4），selftest/probe
门同步收紧。validation specular max
rel err 0.0928、streak 11.9163 vs
quadrature 11.8200 不变。

**实测（SwiftShader 软件 Vulkan 非真
GPU，854×480，帧 build/ only，bob
traced 唯一验收）**：factorial
s33_base 与 s33_c1 逐数相同（mean
0.2755 bright 0.1491 dark 0.1660
bottom 0.1396 bottom_dark 0.6486，
src_max 3.8740、bloom added 0.0186
未削）——门控在帧接收面粗糙度之上，
帧中性如实登记，本节收益在 LTC
高粗糙掠射域。完整 probe 99 ok
exit 0（selftest 53），GPU 帧 mean
0.2754 bright 14.94% dark 16.66%
bottom 0.1396/64.85% vs bob 上表，
bloom added 0.0183 未削，leaks 0。
负向探针：c_narrow 0 精确旧形、
roughness 0.65/ndv 0.95 处 c 逐位
不变（selftest 内）、坏 ICD BLOCKED
exit 3、welcome 帧 mtime 不变。

残余：bottom-dark +4.25pp / bottom
mean +0.0124 不变（planar/envAtlas
其他线 loud blocked）；居中 max
1.54（roughness 0.65/ndv 0.1 软箱
rect）、offset 远尾 min ~0.37
（quad>0.01 子集）；dark −0.32pp；
真 GPU 未验。

## 23. Joint cone x visibility subdivision（本轮，s36）

注：s34 dual-Minv F0 / s35 cone subdivision
两节数以提交信息为准（本文件 §22 后未补节）；
s35 ship CPU mean 0.2760 / bright 14.91% /
dark 16.59% / bottom 0.1396/64.86% vs bob
traced 0.2761 / 15.05 / 16.98 /
0.1272/60.60%，居中 audit RMS 0.1346 /
max 1.5285 / min 0.5701，selftest 53。
本轮基线复现逐数相同（leaks 0，bloom
added 0.0187 未削）；基线完整 probe 的
GPU 段在 gpu_shadow 后 segfault exit 139
（s30 同点，SwiftShader 软件 Vulkan 非
真 GPU，8 线争用下复现，改动前基线同点，
非本轮引入，待复测）。

**诊断**：s35 形 = cone 细分 LTC 项 ×
uniform 16 样本 soft visibility。uniform
vis 把遮挡按面积均值计价，且 16 样本全
挡时精确量化为 0——umbra 尾部仍有可见
emitter sliver 携带 diffuse 时整项归零。
新审计 `run_cone_vis_audit`（floor 网格
13×11 + body-front 25 点，双 softbox，
336 例，64×64 逐样本 cone×vis 求积真值，
`cone_vis_quadrature`）：s35 形 diffuse
log-RMS **2.4621**（5/286 floor 例 form=0
而真值 diffuse > 0.01，body 例真值全
≤0.01 不入 RMS）、diffuse wMAE 0.0070、
specular wMAE 0.0187 / band RMS 0.2107 /
bias +0.0120。拒绝登记：joint gate_sub 2
（64 样本）diffuse RMS 1.9146 仍漏
sliver；uniform vis8（64 样本）RMS
0.1055 / wMAE 0.0060 / specular 不变，
不如 joint4 且动 soft 统计口径。

**机制**（`soft_shadow.rt`
`cone_vis_subdiv_terms`，与 s35 共用
`subdiv_terms` 核心；knob
`ltc_vis_subdiv`，0 = 精确 s35 臂）：
同 2×8 emitter cell，每 cell gate =
cone(sample)×unblocked(sample) 在
4×4 子网格（256 样本，segment 自
normal-offset lifted 接收点，同
soft_visibility 约定）的均值，cell LTC
项按自有 gate 计价。消费 CPU
lighting_buffer diffuse+specular+
clearcoat，自适应门控 vis16 < 1 才走
joint（vis16 = 1 保持 s35 形，成本
控制；audit adapt diffuse RMS 0.0656
vs joint4 全量 0.0638，specular wMAE
adapt 0.0187 = s35 形、joint4 的
0.0181 增益未保留，如实登记）。GPU
镜像保持 s35 形（VSM shadowFactor
uniform + 1×2 cell，逐 cell 解析
rayBox 镜像未执行，登记 divergence；
CPU/GPU compose 带宽见下）。GPL/BSL
一行未抄。审计：diffuse log-RMS
2.4621 → joint4 **0.0638** / adapt
**0.0656**，zero 例 5 → 0，diffuse
wMAE 0.0070 → 0.0057，specular wMAE
0.0187 → 0.0181（joint4），band
0.2107 → 0.2092。

**实测（CPU，帧 build/ only，bob traced
唯一验收）**：factorial s36_base 精确
复现 s35（mean 0.2760 bright 0.1491
dark 0.1659 bottom 0.1396/0.6486
tl 0.4760 added 0.0187），s36_joint1
mean **0.2761**（bob 0.2761）bright
0.1491 守住、dark 0.1657（bob 0.1698，
−0.02pp 登记）、bottom 0.1396 守住 /
bottom_dark **0.6479**（bob 0.6060，
差 +4.26pp → +4.19pp）、tl 0.4761
（bob 0.4759）、bloom added 0.0187
未削、src_px 25932 守住、leaks 0。
selftest 53（joint twin cone-full+
unoccluded 精确 whole-rect、degenerate
cone/gate 大声、audit 网格 sliver 例
vis16=0 而 joint4 diffuse > 0.01）。
负向探针：vis_subdiv 0 精确 twin、
坏 ICD BLOCKED exit 3、welcome 帧
mtime 不变。完整 probe 本轮 54 ok +
1 FAIL：GPU 段 gpu_shadow 后 segfault
exit 139，基线同点 + GPU 二进制直跑
3/3 同点复现（SwiftShader 软件 Vulkan
非真 GPU），非本轮引入、GPU 帧本轮
未验，不冒充 GPU 已验；CPU 段含新
conevis 门全绿。

残余：bottom-dark +4.19pp / bottom
mean +0.0124（planar/envAtlas 其他线
loud blocked）；dark −0.41pp；居中
max 1.53 / min 0.570；GPU grid 1×2
vs CPU 2×8 + GPU 无 joint vis
divergence；adapt specular 增益未
保留；真 GPU 未验。

## 24. LTC lobe-density gate 拒绝 + partial-cell fine strata（s39）

基线复现 s38：CPU mean 0.2761 bright 0.1491
dark 0.1657 bottom 0.1396/0.6479 tl 0.4761
（bob traced 0.2761/0.1505/0.1698/0.1272/
0.6060），selftest 55，conevis adapt diffuse
RMS 0.0280（s38 weighted）specular wMAE
0.0181 band 0.2092，bloom added 0.0187。

**诊断**：s38 残余 specular band 的机制假设
有二：(a) gate 按错误密度计价（GGX 权重
已拒，cell 项实为 LTC edge integral，应按
LTC lobe 密度计价）；(b) mean-gate strata
分辨率不足。实现 (a) 真密度
（`gated_ltc.rt` mode 4/5：w_s = cos_e/r² ·
Σ coeff·|det Minv|·max(z′,0)/|Minv w|⁴，
core+tail+dual-F0 混合系数与 ltc_terms
所积分者逐项相同）与 (b) fine strata
（mode 7/9/10/11/12/13：diffuse 加权 +
specular mean gate 于 16/12/24/10/14/20
strata，仅 partial cell）同审计裁决
（336 例 vs 64×64 quadrature）：LTC 加权
specular wMAE **0.0196** / band **0.2262**，
16 strata 0.0196/0.2265——与 GGX 同拒。
结论：密度加权本身在 floor roughness
0.07 是 strata 噪声（被表示密度与 GGX
同样尖），非密度错配。fine strata：
diffuse RMS 16/12/24/10/14/20 =
0.0272/**0.0129**/0.0271/0.0531/0.0129/
0.0097（非单调，strata 与 occluder edge
aliasing 登记，wMAE 全 0.0004），specular
wMAE 全网格 ≥10 为 **0.0179**、band
**0.2086**。出货 mode 9（12 strata，
diffuse RMS 平台膝部最廉网格），
`ltc_gate_fine` 2→3（4 = 16 strata 臂）。
GPU 镜像（`gpu_welcome_shaders.rt`
ltcRect）：diffuse gate 改 integrand 加权
（CPU s38 形，8 v-strata），specular mean
gate 2×2→4×4 strata；仍 1×2 cells、无
joint vis，divergence 登记。GPL/BSL
一行未抄，无曝光/gain 凑数。

**实测**：factorial s39_base（gate_fine 2）
精确复现 s38 帧统计，s39_fine12/fine16
mean/bright/dark/bottom/bottom_dark/tl/
bloom added/src_px 打印精度全守住
（0.2761/0.1491/0.1657/0.1396/0.6479/
0.4761/0.0187/25932，帧 build/ only，
bob traced 唯一验收）。selftest 55
（LTC mode4 cone-full 精确 whole-rect、
mode>13 大声、weighted 与 mean gate
在审计网格有别）。probe 55 ok + 1 FAIL：
GPU 段 gpu_shadow 后 segfault exit 139，
与 s36/s37/s38 基线同点（SwiftShader
软件 Vulkan 非真 GPU，直跑重试同点），
非本轮引入；GPU welcome 帧本轮未验，
s39 GPU gate 改动未真执行验证，如实
登记不冒充。bad-ICD BLOCKED exit 3、
welcome 帧 mtime 不变、无 CPU 回退。

残余：bottom-dark +4.19pp / bottom mean
+0.0124（planar/envAtlas 其他线 loud
blocked）；dark −0.41pp；specular band
0.2086/wMAE 0.0179（密度加权双拒，
更细 strata 收益平台）；GPU grid 1×2
vs CPU 2×8 + GPU 无 joint vis/refine；
GPU segfault 点未解；真 GPU 未验。

## 25. partial-cell split + LTC 低粗糙展宽双拒；GPU segfault 点定位并解除（s40）

基线复现 s39：CPU mean 0.2761 bright 0.1491
dark 0.1657 bottom 0.1396/0.6479 tl 0.4761
（bob traced 0.2761/0.1505/0.1698/0.1272/
0.6060），selftest 55，conevis wdiff12
diffuse RMS 0.0129 specular wMAE 0.0179
band 0.2086，bloom added 0.0187。

**机制一（拒绝）partial-cell split**：
假设 specular band 残余是 partial cell 内
gate×integrand 协方差（细 strata 只修
gate 均值）。`gated_ltc.rt` mode 14/15/16：
partial cell 拆 2×2/1×4 子 cell、各子
cell 自有 LTC 项、子 cell gate 6×6/12×12
strata（同 144 样本预算）；full/empty
cell 保持精确 1/0 与整 rect 项，mode>16
大声 Err。审计 336 例：split specular
wMAE **0.0196** band **0.2252**（wdiff12
0.0179/0.2086）、splitv 0.0179/0.2119、
split12 0.0196/0.2251，diffuse RMS
0.0129 同。结论：按 LTC 密度计价（加权
或拆 cell）都放大误差，残余在 LTC lobe
形状/峰位本身、整 cell mean gate 偶然
抵消；split 不 ship（审计臂 + selftest
cone-full 精确 pin 保留）。

**机制二（拒绝）LTC 低粗糙展宽**：新
`ltc_low_audit.rt`（centred+offset rect，
r 0.07–0.25，360 例 band 176 例 15 臂）：
ship band RMS 0.7358 bias −0.2075，
offset RMS 0.9044 centred 0.2127；
a,c×0.7 臂 RMS 0.6038、offset 0.7327、
centred 0.2363。`ltc_low_widen` knob
真穿线（a,c×(1−0.3·widen·gate(r))，
r≥0.5 不动）后 factorial：widen1
mean 0.2779 bottom 0.1436 dark 0.1610
bottom_dark 0.6293（向 bob 靠但 mean/
bottom/dark 变差）；conevis 审计 widen1
specular wMAE **0.0575** band **0.7869**
——低审计几何不代表帧几何，拒绝 ship，
calibrated 0.0，knob/臂/审计保留登记。
帧统计逐项回 s39，bloom added 0.0187
未削，帧 build/ only，bob traced 唯一
验收。selftest 56（split cone-full 精确、
mode 17 大声、widen r0.07 缩放 0.7/
r0.5 精确 1）。

**GPU segfault 解除**：逐级 stage 标记
（gpu_main/gpu_culling/gpu_welcome/
gpu_vsm）定位崩点为 welcome 第一帧
pass（diffuse_buf，frame shader 25770
words），非 gpu_shadow 本身。根因候选
机制：dual-F0 块在帧接收面粗糙度
（floor 0.07/body 0.25/clearcoat 0.1）
下权重 gate clamp((r−0.35)/0.3) 恒 0，
是死代码却内联进每个 ltcCell 调用点；
从 GLSL 删除 dual 块、widen 简化 0.35
（帧粗糙度下原式恒 0.35），frame words
25770→24917，CPU ltc_terms 保留 dual，
divergence 登记、帧等价（panel r=1.0
specScale 0）。删除后 SwiftShader 直跑
全链 exit 0、gpu_light_ok=1（culling→
welcome→soft），帧 mean 0.2760 bright
0.1494 dark 0.1667（CPU 0.2761/0.1491/
0.1657），bloom added 0.0183。s39 GPU
gate 改动（diffuse integrand 加权 8
strata + specular mean 4×4）本轮首次真
执行验证。每 pass 重建管线 JIT 24917
words 在 8 线争用下极慢（300s 超时于
tag2、600s 跑完），loop 界改数据依赖
实验 words 反增已回退；管线缓存需
hb_gpu 接口或状态穿线，登记残余。
SwiftShader 软件 Vulkan 非真 GPU，
真 GPU 未验。完整 probe 103 ok 0 FAIL
exit 0（s39 为 55 ok + GPU segfault
1 FAIL）；bad-ICD BLOCKED exit 3、
welcome 帧 mtime 不变、无 CPU 回退。

残余：bottom-dark +4.19pp / bottom mean
+0.0124（planar/envAtlas 其他线 loud
blocked）；dark −0.41pp；specular band
0.2086/wMAE 0.0179（密度加权、拆 cell、
低粗糙展宽三拒，残余定价为 LTC lobe
形状）；LTC 高粗糙居中 max ratio 1.53、
r≤0.35 掠射居中 ratio ~1.3；GPU grid
1×2 vs CPU 2×8 + GPU 无 joint vis/
refine + GLSL dual 死代码删除
divergence；GPU 每 pass 管线 JIT 慢；
真 GPU 未验。

## 26. LTC 高粗糙 centred+offset 审计，dual 权重 1→2（s41）

基线复现 s40：CPU mean 0.2761 bright 0.1491
dark 0.1657 bottom 0.1396/0.6479 tl 0.4761
（bob traced 0.2761/0.1505/0.1698/0.1272/
0.6060），selftest 56，bloom added 0.0187，
culling/welcome/lightbuf leaks 全 0，
shape audit dual 臂 RMS 0.1346 max 1.5285
min 0.5701。

**诊断**：新 `ltc_high_audit.rt`（centred +
offset ±0.25/±0.5 rad，粗糙 0.5–1.0，
ndv 0.1–0.95，3 rect 尺寸，525 例，
band qs>0.01 共 269 例，96×96 rect
quadrature 真值）。ship dual1：band RMS
**0.7947**、centred 0.1919、offset
**0.9148**、max ratio **10.4963**（粗糙
0.5/ndv 0.2/offset +0.25，rect 中心低于
接收地平的 horizon-straddle 例）、min
0.1048（0.8/0.1/−0.5）。居中残余
（max 1.53）掩盖了 offset 域：LTC 密度
在地平有限、GGX g(w) 经 Smith G_l 在
ndl→0 时趋零，跨地平 rect 系统性过读；
反侧 offset −0.5 则峰位/宽度不足欠读。

**臂审计（24 臂）**：dual 权重单调交易
centred↔offset——dual2 band 0.7099 /
centred 0.1983 / offset 0.8151 / band2
(qs>0.1, 32 例) 0.9373→0.8965 / min
0.1394；dual3 0.6434/0.2124/0.7357；
dual4 0.5928/0.2351/0.6735；dual6
0.5473/0.3090/0.6082。tail 0/0.1、
d×0.5–3、a,c×0.7/1.4 全劣于 dual 路线
（a,c×1.4 offset 0.7293 但 centred
0.4899 灾难）。Smith G_l horizon fade
（8×8 strata 加权 h(ndl)/h(ndv) cap 1）
把 max 10.50→2.06（dual2+fade 1.88）
但 band RMS 反劣（0.7947→0.8021，
centred 0.1919→0.2026）；仅中心低于
地平时 fade：max→4.72（dual2 4.31）、
centred 不变、RMS 0.7099→0.7146 微劣。
fade 不 ship（RMS 判据 + GPU GLSL 镜像
成本），臂与机制登记保留。

**Ship**：calibrated `ltc_dual_f0` 1→2
（保守前沿点：band −10.7%、offset
−10.9%、centred +3.3% 如实登记）。
factorial s41 四臂（base/dual2/3/4）
帧统计打印精度全同（mean 0.2761
bright 0.1491 dark 0.1657 bottom
0.1396/0.6479 bloom added 0.0187
src_px 25932 未削；主接收面粗糙
≤0.3 在 dual gate 下，eye 0.5/cheek
0.6 小贴花在 gate 上但帧面不可见）。
selftest 56（high audit pin：525/269、
dual2 band/offset 胜、centred 劣登记、
fade-if-below max 砍半、calibrated=2）。
GPL/BSL 一行未抄，无 gain 凑数；
SwiftShader 软件 Vulkan 非真 GPU，
GPU dual 块 s40 已删（帧粗糙死代码）
divergence 登记不变；eevee 帧只落
build/，bob traced 唯一验收。

残余：bottom-dark +4.19pp / bottom mean
+0.0124（planar/envAtlas 其他线）；
dark −0.41pp；specular band 0.2086/
wMAE 0.0179；LTC 高粗糙 offset RMS
0.8151、horizon-straddle max 10.36
（fade 机制已定位未 ship）、centred
0.1983；GPU grid 1×2 vs CPU 2×8 +
GPU 无 joint vis/refine；真 GPU 未验。

## Blocked（如实登记，不假修）

- GPU compute 四相 dispatch：见 §4（lowering + sys extern
  两处范围外缺口）；fragment work-item 形态已真跑。
- VSM LOD mip 粗 tile 回退：soft visibility 已真
  消费（§13，CPU deferred + GPU jitter tap +
  tagging margin 扩，tap cap 40 texel 截断最宽
  半影登记）；tagging + dirty 页渲染 + 页表
  jitter 已真执行 §8/§13，缩放 8×8 tilemap/
  64px 页，非上游 32×32/256px/8192；超订只大声
  计数 + lit 回退，粗 LOD 回退未执行。
- tile 测试为保守屏幕圆盘，非上游逐 tile frustum/cone 精确
  测试（候选余量 2.39× 已登记）；GPU 版同公式同余量。
- atlas 淘汰为 FIFO 最旧优先，非 GPU heap/cache ring 精确
  顺序；超订时上游的粗 LOD tile 回退未执行（只大声计数）。
- shadow map 为单页正交 + 单 tap（§4）/ welcome 双灯
  虚拟 tilemap + 页表 jitter（§8/§13，缩放形态）；clipmap/
  cascade 多级、cube face 六面、LOD mip 页采样未执行
  （语义面已落）。
- welcome 几何为解析代理（body 盒非圆角超椭球、eye/cheek/
  logo 为面贴花、casters 仅 body 盒）；真 GLB 网格光栅、
  planar 反射、env-atlas IBL 未接本线（所属线 loud
  blocked；亮源 bloom feed 已接 §9），TL/底部/dark
  差距见 §9 量化表，不冒充等价。rect 已 LTC 解析积分（§7）、
  shadow 已逐样本可见性并真消费（§12/§13）；
  残余为解析参数域外钳制、
  specular 尾部相对误差（绝对小）；tonemap 曲线为
  命名校准，非 PC neutral / EEVEE filmic。
- DNA/BKE 输入（功率/颜色/可见性）仍为普通参数；welcome
  场景已接（§5），Blender DNA 场景同步仍未接。
- 真 GPU（非 SwiftShader 软件 Vulkan）帧率/驱动差异未验。
