# env IBL / planar 防双真相与负向探针（线7，2026-12-31）

PlayCanvas 两套反射分开登记、分开守卫，不混为一谈。
**bob traced 仍是唯一验收真相**：fast（hb_gpu）env/planar
帧永不进 preview/画廊/相似度台账/verify，调参终值只认
bob 帧（AGENTS.md GPU 节）。机械守卫+负向探针：
`tools/env_ibl_probe.ml`（OCaml，与
`tools/gpu_truth_guard.ml` 并行，后者管 GPU 帧泛面，
本文管 env/planar 专面）。

## 1. 两套反射：上游形态 / 我们对应面 / 残余

| | PlayCanvas 上游 | humanoc 对应面 | 状态/残余 |
|---|---|---|---|
| **A. envAtlas 全局 IBL** | `studio-env-atlas`（RGBP 环境图集）做全局环境照明+镜面反射，roughness 选预过滤 mip；welcome intensity **0.25**、car **2.6 且 box-projected**（反射方向按探针盒 AABB 校正，PLAYCANVAS_FAST_REDO §3/§4） | **数据面已落（线2）、真 atlas 采样已落（线6）**：Extract scene 级 environment 扩 `use_env`（默认开可关）/`env_kind`（procedural-studio/atlas）/`env_atlas` 文件/`env_intensity`（skyboxIntensity 语义，welcome 0.25/car 2.6 钉版）/box center+half extents（可选成对，car 盒 Y-up [0,2.5,0]/[9,2.5,11] 逐值）；gpu-scene 包 writer/checker（hb_render env_ibl）/consumer（hb_gpu scene_env+uniform 尾槽）三门同步，旧包整组缺失兼容、半组/未知 kind/越界大声拒；默认开+未声明 resolved procedural-studio/1（线3 env_ibl 同源，env3.zw stated 面已接），bob 降低对声明 env 大声拒不静默丢。project/host environment= 声明（线6）经 EnvDecl 落 snapshot、exporter 逐值接进包 env 组（线2，welcome 无旗标自动 0.25 逐字节同旗标帧、car 2.6+box 包面钉版）、atlas 真采样已落（线6：启动时把注册 studio 分布烘进 PlayCanvas RGBP 布局 atlas——shiny 对角链+roughness 左列链+ambient 区，env_atlas.rt；RGBA8 上传 set0 binding4 全 package-fragment pass 绑，env_atlas_gpu.rt；双 fragment 程序化 studio 段删除换真纹理采样+RGBP 解码，tools/env_atlas_patch.ml，4174→4043 / 3907→3776 words；不抄上游 atlas 资产，studio 函数降为烘焙源；注册名 studio/showroom 暂共用同一烘焙 atlas 保 0.25/2.6 锚点；文件形态 envAtlas 无解码器，消费面大声拒不静默近似）；traced 面仍以 area 灯填充/条灯功率+exposure 校准代偿。SSR pass 的 miss 回退是常数 env 色（FAST_PIPELINE §2 pass 4），不是 envAtlas 采样，不冒充 A | 残余：代偿灯回收防双计（traced 面）、文件形态 atlas 解码（package_texture 线）、shiny 链导数 mip（近镜面 shiny0 与 rough1 按 level 小数 mix 代替）、注册名共用烘焙（showroom 独立分布未烘）、per-material useSkybox=false、env occlusion；box projection 采样已随真采样生效（上游 bend/box 段未动）；合成序：planar 替换地板镜面、env ambient 保留（既有口径），SSR miss 仍常数 env 色登记差异。§4 接入门执行记录见 §4 |
| **B. planar 地板反射** | welcome/car 地面 planar reflection（反射相机重渲地面镜面） | **已真跑并进 fast 主帧**：welcome 线4 镜像相机半分辨率、真 RGBA16F RT 直绑+oblique clip、HDR 9 级 mip + planarReflectionMatrix 赋 floor gloss0.93、composite 并入默认主帧（FAST_PLANAR_MAIN，橙色倒影 269px@env0.25）；car 线5 `--planar-main` 双 slab、共享 RGBA16F planar map 427×240 + 9 级 mip + oblique clip、法线扰动+roughness 预过滤近似（FAST_PIPELINE §10）；早期 `planar_floor*.rt` composite 形见 FAST_PIPELINE §8 | 残余：welcome mask mutation 非 MRT、car 程序化法线梯度非 slab normal map/5-tap 非 GGX 积分、--fog 与 planar 互斥未合链、env+planar specular 双计登记。planar 帧只作 fast 对照证据，不进验收面 |

两套的合成口径（落地 env 时钉死，防双计）：planar 管
地板镜面（真几何倒影），envAtlas 管其余镜面/环境照明；
同一像素两套都给反射时须登记权重合成序，不许简单相加
冒充更亮。SSR 是第三面（非平面屏幕空间补充），miss
回退 env 色与 A 落地后须改指 A 的采样或登记差异。

## 2. 守卫：fast env/planar 帧不进 preview/台账

`ocaml tools/env_ibl_probe.ml .` 守卫半：

- 扫 `preview/` 全部文件：文件名或 PNG tEXt/iTXt/zTXt
  文本块带 fast env/planar 来源标记（`planar-floor`、
  `--planar`、`env-ibl`、`envatlas`、`hb_gpu`、
  `swiftshader`、`fast planar` 等）即违规大声失败。
- 扫验收台账/画廊面（`docs/SIMILARITY.md`、
  `preview/README.md`、`preview/gallery.html`、
  `preview/index.html`、`preview/examples_list.txt`）：
  行内把 fast env/planar 帧记作来源即违规；陈述禁令
  本身的行（永不/禁止/不进/never…）豁免。
- **标记故意窄**：bob `--fast` 帧是多数示例的注册
  preview 来源、`rotate_environment_map` /
  `shader_gpu_*` 是合法 bob 渲染，裸 `fast`/`env`/`gpu`
  永不触发——防误报与防漏报同等重要，selftest 干净
  fixture 专门钉这两类合法面不触发。
- 残余：PNG zTXt 压缩载荷不解码（同 gpu_truth_guard
  登记）；改名+剥文本块的帧机械守卫抓不到，靠
  preview 来源命令登记与画廊行核对兜底，不冒充全覆盖。

## 3. 负向探针（真跑结果，2026-12-31）

`ocaml tools/env_ibl_probe.ml --selftest` **29/29 ok**；
真仓 `ocaml tools/env_ibl_probe.ml .` **25/25 ok**
（preview_files=747、ledger_lines=2336、violations=0）；
`tools/gpu_truth_guard.ml --selftest` 4/4（PPM 入
preview、GPU 标记 PNG、台账记 GPU 来源三负向全触发）、
真仓复跑 ok（preview_png=297、violations=0）——线8
于 58fa8af staged 树复跑同口径不回退。探针为
确定性 CPU 契约参考（解析 env 采样替图集，见工具头
注释），无 RNG、双跑逐值一致：

- **env 关反射归零**：disabled 或 intensity=0 时，
  roughness×metallic×box 开关全网格反射**恰为零**
  （无 ambient 地板偷偷回来）；env 开非零（探针非空转）。
- **intensity 线性**：refl(2I)=2·refl(I)（1e-12），
  含注册锚点 welcome 0.25 / car 2.6，比值恰 2.6/0.25。
- **roughness 单调**：峰值 env 反射 r=0→1 严格递减
  （3.4895 → r=0.35 时 2.5552 → r=1 时 0.1437）；
  预过滤 mip 层级随 r 非递减（0..8）。模糊摊开能量，
  暗方向可变亮——门钉峰值面，如实登记。
- **box projection 开关**：关=方向逐值不变；开=反射
  射线与 AABB 求交、出口点从探针中心重投影，偏心点
  方向移动 **14.26°**、探针中心点方向不变、结果为
  单位向量；点在盒外 / 盒 min≥max / 中心在盒外一律
  大声拒绝，不静默 clamp。
- **planar 契约**（已落常数 strength 2.0 / cap 0.85 /
  blur r×8）：strength=0 时 composite 恰等于主帧；
  cap 以下权重对 strength 线性；掠射权重封顶 0.85；
  blur 半径随 roughness 单调；负 strength 拒绝。
- **坏参数拒绝**：负 intensity、roughness/metallic
  越 [0,1] 大声失败，不 clamp 蒙混。
- **守卫负向 fixture**：planar 产物名入 preview、
  env-ibl PNG 来源块、台账记 fast planar 帧来源、
  台账记 `--planar-floor` 来源——四例全触发；
  干净 fixture（bob --fast 行 + env 示例名 +
  env-atlas 代偿登记行）零触发。

## 4. env 落地时的接入门（预登记，防预支）

envAtlas pass 落地同节必须：① GPU 读回帧上复跑
§3 四探针（关归零/intensity 线性/roughness 单调/
box 开关）并登记字节级数值，CPU 契约过不算数；
② 更新本文 §1 A 行状态与 FAST_PIPELINE §2 pass 2；
③ env/planar/SSR 合成序登记；④ 守卫标记表若新增
产物名形态（如 env 帧 PPM 名）同节补标记+fixture。
真 atlas 采样已按本门落地（执行记录下节）；仍
pending 的面（showroom 独立分布、文件形态 atlas
解码、per-material useSkybox=false、area sizeY
包面）一律报 pending，不因相邻面已落而升级口径。

### §4 执行记录（线6 真 atlas 采样，2026-12-31）

SwiftShader（Chromium ICD 可逆指向）welcome 校准包
（envAtlas studio、intensity 0.25 声明面）854×480
planar-main 帧，atlas 采样 vs 程序化 studio 同包
A/B（fast 帧只作对照证据，不进验收面）：

- **帧等价量化**：floor luma 93.42（atlas）vs 92.60
  （程序化）+0.9%，main floor luma 73.88 vs 72.95
  +1.3%，orange floor 像素 20065 vs 20516，frame ok
  两边。校准前 atlas 帧加权读亮约 8%（main 77.05），
  烘焙加登记校准因子 0.92（env_atlas.rt
  bake_env_atlas 注释；球面均值比 rough0.06 为
  1.007，偏差源为 level-mix 离轴瓣宽化）后落锚。
  粗糙链另按球面均值能量归一化（GGX 预过滤守恒，
  解析 studio 瓣宽化不守恒）。
- **关归零**：同包 --env-intensity 0 帧 ok，main
  floor luma 24.98（env 0.25 时 73.88），env 项随
  intensity 乘子归零（采样仍执行、乘子为零，
  无 ambient 地板）；CPU 镜像 env_ibl_term
  intensity=0 恰零自测钉版。
- **intensity 线性**：旧 welcome 包 flag A/B main
  floor luma env0=1.92 / 0.25=49.09 / 1=123.91
  （呈现 ACES/sRGB 非线性，线性性在 HDR 项面由
  CPU 镜像探针钉：refl(2I)=2·refl(I)）；字节面
  单调且量级与程序化同档（0.25 时程序化 48.52）。
- **roughness 单调**：CPU 镜像 atlas 峰值随
  roughness 单调递减自测钉版（env_atlas
  selftest）；球面均值 rough0.05 vs 0.9 能量守恒
  自测钉版。GPU 帧面未单独扫 roughness（无探针
  场景包），登记未验。
- **box 开关**：box projection 段在采样上游未动
  （反射方向先 bend/box 再采 atlas）；car 包与
  本线解析器版本差（sizeY 未知键，他线包面先行），
  car 2.6+box 真帧本节未跑，登记 blocked 待包面
  同步后复跑，不冒充已验。
- **fog fragment**：welcome 包 --fog env0.25 MRT
  draw+march+composite 真跑（presented mean 40.35
  vs env0 4.06），upsample lights-span 门失败与
  env0 同（旧包 lights 面问题，非 atlas 回退）。
- **旧包 orange 门**：未校准旧 welcome 包
  （exposure 0.25、无 env 声明、flag 0.25）atlas
  orange floor=0 vs 程序化 905，luma 已落锚
  （50.74/49.09 vs 50.31/48.52）仍不过 r≥1.5g
  比值门；校准包 orange 20065 过门。旧包登记
  为过期包面，不为其调 atlas。
- rebase 到线4/线5 校准后（planar strength 1.0、
  horizon pow4、clearcoat 归一）同包复跑 frame ok：
  floor luma 96.73、main 85.63、orange 8511，
  selftest 701；上表 A/B 为 rebase 前同基对照，
  校准因子 0.92 未随线4/5 重扫，登记待校准线。
- ② §1 A 行已更新；FAST_PIPELINE env 节同节更新。
  ③ 合成序：planar 替换地板镜面、env ambient
  保留；SSR miss 常数 env 色登记差异未改指。
  ④ 无新产物名形态（帧 PPM 名沿用 build/atlas/
  本地对照，不入仓），守卫标记表不补。
