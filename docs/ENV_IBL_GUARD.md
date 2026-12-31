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
| **A. envAtlas 全局 IBL** | `studio-env-atlas`（RGBP 环境图集）做全局环境照明+镜面反射，roughness 选预过滤 mip；welcome intensity **0.25**、car **2.6 且 box-projected**（反射方向按探针盒 AABB 校正，PLAYCANVAS_FAST_REDO §3/§4） | **数据面已落（线2）、采样未落**：Extract scene 级 environment 扩 `use_env`（默认开可关）/`env_kind`（procedural-studio/atlas）/`env_atlas` 文件/`env_intensity`（skyboxIntensity 语义，welcome 0.25/car 2.6 钉版）/box center+half extents（可选成对，car 盒 Y-up [0,2.5,0]/[9,2.5,11] 逐值）；gpu-scene 包 writer/checker（hb_render env_ibl）/consumer（hb_gpu scene_env+uniform 尾槽）三门同步，旧包整组缺失兼容、半组/未知 kind/越界大声拒；默认开+未声明 resolved procedural-studio/1（线3 env_ibl 同源，env3.zw stated 面已接），bob 降低对声明 env 大声拒不静默丢。project/host environment= 声明线6 已落（welcome studio:0.25/car showroom:2.6+box）但 exporter 未接 EnvDecl→Extract、atlas 真采样未落；现仍以 area 灯填充/条灯功率+exposure 校准代偿（traced 面）。SSR pass 的 miss 回退是常数 env 色（FAST_PIPELINE §2 pass 4），不是 envAtlas 采样，不冒充 A | 残余：exporter 接 EnvDecl（atlas 标识符 vs envAtlas 文件名对齐）与代偿灯回收防双计、RGBP 解码、预过滤 mip 链、GGX env 项、box projection 采样、与 planar/SSR 的合成序。采样落地时必须先过 §3 探针的 GPU 读回版（见 §4），数据面/CPU 契约探针不算渲染证据 |
| **B. planar 地板反射** | welcome/car 地面 planar reflection（反射相机重渲地面镜面） | **已真跑**：hb_gpu `planar_floor*.rt` 镜像几何半分辨率重渲 + Schlick Fresnel（strength **2.0** 校准、权重 cap **0.85**）+ 5-tap roughness blur（半径 roughness×8 半分辨率 texel）composite，welcome 场景包实测见 FAST_PIPELINE §7；car fast 场景包 planar 帧亦已真跑（线2）。PLAYCANVAS_FAST_REDO §3「planar 未落」为 §7 落地前登记，已被 §7 超越，待该文线更新 | 残余见 FAST_PIPELINE §7：mask 为 mutation 绘制非 MRT、回读+上传 composite、无 oblique clip、gamma 空间混合、--fog 未合链、主帧曝光校准归灯光线。planar 帧只作 fast 对照证据，不进验收面 |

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
（preview_files=747、ledger_lines=2335、violations=0）；
`tools/gpu_truth_guard.ml .` 复跑 ok 不回退。探针为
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
在此之前 env IBL 一律报「未落、area 代偿」，不因
本探针存在而升级口径。
