# PlayCanvas volumetric fog 分析（线8，2026-12-31）

> 来源与许可：playcanvas/engine（MIT）本地浅克隆
> `~/workspace/refs/playcanvas`（c76b6ff，仓外不入仓），
> sparse-checkout 补齐 `examples/src/examples/demos`、
> `examples/src/examples/camera-frame` 与 `src/`。
> 本文只分析算法与参数、注明出处，**不抄代码、不抄资产**；
> humanoc 实现是语义复刻（bob 路径追踪体积散射），
> 碳60 球为程序化真几何（见例头注登记），上游
> carbon-sphere.glb（CC BY 4.0、Draco）未使用。

## 1. 示例面盘点

- `demos/` 六例：car-showcase / catapult / ocean-assault /
  splash-one / villa-sales / welcome（welcome/car 已有
  humanoc 例，见 docs/PLAYCANVAS_EVAL.md）。
- `camera-frame/` 体积雾三例：
  - `volumetric-fog`：方向光（太阳）穿场景的高度雾，
    density 0.01、heightBase -74、heightFalloff 0.01、
    anisotropy 0.62、steps 24、scale 0.5、maxDistance 568、
    TAA 默认关、bloom 0.01。
  - `volumetric-fog-local-lights`：clustered 局部灯
    （omni/spot）点亮雾，density 0.011、anisotropy 0.55、
    主 steps 24 + localSteps 16、scale 0.5、TAA 开。
  - `volumetric-fog-shafts`（本例）：碳60 多孔球 + 双
    spot 穿孔光柱 + 中心 omni，参数见 §4。

## 2. 引擎实现总览（src/extras/effects/volumetric-fog/）

**不是 froxel**（无 3D 体素网格、无 froxel 注入/积分
pass），是**屏幕空间 raymarch + 低分辨率雾纹理**：
CameraFrame 的一个 effect，内部三 pass，GLSL/WGSL 双份
shader（`glsl/` 与 `wgsl/` 各 fog/local/combine）。

| pass | 做什么 | 分辨率 |
|---|---|---|
| 主 raymarch（fog-ps） | 全屏 quad，沿视线步进累积方向光内散射 + 环境项，输出 rgb=inscatter、a=transmittance 到 RGBA16F 雾纹理 | scale×场景 RT（默认 0.5，钳 0.25–1） |
| 局部灯 raymarch（local-ps） | 每盏 omni/spot 一个覆盖其屏幕包围盒的 quad，只在灯体积内步进，**加色混合**进同一雾纹理（只加 inscatter，不动 alpha） | 同雾纹理 |
| combine（combine-ps） | 全分辨率深度感知上采样后 alpha 混合：`scene × transmittance + inscatter` | 全分辨率 |

顺序上 fog 在 CameraFrame 链中位于 TAA 与 bloom 之前
（built-in effects 序：taa、fringing、cas、dof、ssao、
volumetricFog、bloom、…），所以雾参与时域抗锯齿、
亮光柱进 bloom。无方向光且无局部灯、或非透视相机时
effect 自动禁用；局部灯要求 clustered lighting 开启，
否则警告并忽略。

## 3. 算法细节

### 3.1 介质模型

- 指数高度雾：`heightBase` 以下密度恒定，以上
  `density × exp(-heightFalloff × (y - heightBase))`。
  shafts 例 heightFalloff=0 → 全场均匀密度。
- `extinction` 独立缩放吸收（Beer-Lambert 透射率），
  不影响散射量；=1 时散射与吸收同密度。
- `tint` 雾反照率颜色，`ambientColor × ambientIntensity`
  给阴影区雾一个平坦环境内散射底。
- 步进距离由线性深度预通道重建场景表面距离，
  钳到 `maxDistance`；透射率 <0.005 主 pass 早退。

### 3.2 相位函数

归一化 Henyey-Greenstein，`anisotropy g` 钳 0–0.95
（默认 0.6）：前向散射强（朝光源看雾最亮）。
方向光方向恒定 → 每像素只算一次相位；局部灯每步
按样本到灯方向算。bob 无 HG g 面（相位固定、
前向瓣强、侧/后相近，见 volumetric_fog 例头注探针），
这是 humanoc 侧主要残余。

### 3.3 步进与噪声（时域）

- 主 pass 固定步数（默认 24，钳 4–128）均匀分段；
  样本位置沿射线被 interleaved gradient noise
  （逐像素）偏移，隐藏 banding。
- TAA 开时噪声偏移每帧按黄金比序列轮换
  （frameIndex mod 16 × 0.618034），TAA 时域累积
  抖动结果成平滑解——即低步数 + 时域换质量。
  TAA 关则静态噪声图案（volumetric-fog 例默认关）。
- 局部灯步数独立（localSteps 默认 12，钳 2–64）：
  局部灯辐亮度沿射线变化快，共享步进需极多步，
  故每灯单独 march 其体积段（见 3.4）。

### 3.4 局部灯 pass（shafts 的关键）

- 每盏灯一个屏幕空间包围 quad（灯包围球投影的
  屏幕矩形），成本随灯体积屏幕面积缩放。
- 射线先与灯包围球求交得步进区间；spot 再用
  锥面二次方程 + 轴向 slab 把区间裁到锥内，
  使每一步都落在被照体积里（不浪费在锥外）。
- 每步：高度雾密度 × 灯衰减（linear 或 inverse-
  squared，与表面光照同一 falloff chunk）× spot
  锥形衰减（inner/outer cos 平滑）× 阴影可见性
  × cookie × HG 相位 × 步长，乘相机到样本的
  解析透射率（高度雾光学深度闭式积分，因为
  本 pass 样本不连续、不能递推累积）。
- 灯颜色预乘 `localIntensity × exposure ×
  light.volumetricScattering`（每灯散射系数；
  shafts 中心 omni 设 0.2，理由见 §4）。
- 灯属性直读 clustered lighting 的灯簇数据，
  与场景 pass 同源（shadow/cookie atlas 槽位）。

### 3.5 阴影（光柱成形的核心）

- 方向光：每步单 tap 级联阴影图（按样本 view depth
  选 cascade），按阴影格式分三路：硬件 PCF 比较、
  PCSS 手工比较、EVSM Chebyshev 矩检验；
  shadowIntensity 混合。
- 局部灯：每步单 tap clustered shadow atlas。
  spot 用透视投影进 atlas 槽位；omni 用立方体面
  atlas 坐标 + 归一化距离作深度。雾无表面法线，
  不加 normal offset bias。
- **关键抗别名技巧**：tap 位置按步序在半径 1 texel
  的螺旋（黄金角 2.39996 rad/步）上偏移。沿光束
  步进时样本在阴影图上近乎同 texel，不偏移会把
  texel 网格挤压成硬边条纹；螺旋偏移让各步平均
  网格。shafts 例注释亦明说：球笼阴影 texel 沿
  光束挤压，需足够步数（32）让 march 平均掉而非
  别名——这就是 localSteps 拉到 32 的原因。
- cookie：spot/omni 可采样 cookie atlas（通道掩码
  rgb/r/g/b/a），shafts 例挂了逐帧上传的视频纹理
  作可选 cookie（默认关），光柱内图案随视频动。

### 3.6 合成（combine）

- 深度感知上采样：取低分辨率雾纹理最近 4 texel，
  权重 = 双线性权重 / (1 + 16×|样本深度-像素深度|
  / 像素深度)，防雾跨几何边缘泄漏。
- alpha 混合直接写回场景 RT，无需场景拷贝；
  HDR 雾纹理 RGBA16F（回退 32F/8bit）保光柱亮度。

## 4. shafts 例参数与设计意图

场景（example.mjs 实测值）：

- 碳60 球半径 90（模型约 52 缩放），cast+receive
  shadows；无环境光照，ambient (0.02,0.022,0.03)。
- 双 spot 轨道半径 240、与球同高（中心射线水平
  穿笼），蓝 (0.5,0.8,1) / 暖 (1,0.75,0.5)，
  intensity 15、range 600、linear falloff、inner/
  outer 锥 14°/23°（锥宽到覆盖整球，让孔洞塑形
  光柱而非锥边）、PCF3 32F 阴影、bias 0.06 /
  normalOffset 0.03、视频 cookie 默认强度 0。
- 中心 omni 暖 (1,0.8,0.55)、intensity 5、range
  320、volumetricScattering 0.2（全向摊薄能量，
  高于 0.2 近灯辉光先于远处光柱涨、光柱失定义），
  发光小球 scale 6 标记灯位。**默认 omni 关、
  spot 开**，可单独或同开（controls 开关）。
- shadowAtlas 4096 / cookieAtlas 2048：大 atlas
  保小孔在光柱中锐利。clustered cookies 开。
- 相机 (-400,150,440) 看原点，clear (0.01,0.012,
  0.02)，neutral tonemap，bloom 0.015，sharpness 0.5。
- 雾：density 0.0015（场景尺度大、密度低）、
  extinction 1、anisotropy 0.6、maxDistance 2500、
  **localSteps 32、主 steps 10**（无方向光，主 pass
  只累积平坦环境项 + 消光，低步足够）、scale 0.5、
  TAA 开、tint (0.9,0.94,1)、heightFalloff 0、
  ambient (0.3,0.45,0.8)×0.004、localIntensity 22。
- 动画：球慢速翻滚（3°/s、7°/s）、双 spot 以
  0.25 rad/s 对绕、始终瞄球心；拖拽 orbit/zoom。

设计要点：光柱 = 低密度均匀雾 + 高 localIntensity
放大散射 + 大 shadow atlas 保孔锐度 + 32 步平均
texel 挤压 + TAA 时域平滑噪声 + 0.5 分辨率省成本
靠深度感知上采样保边。画面干净靠：无环境光、
近黑 clear、弱 bloom、密度低到背景不洗白。

## 5. humanoc 对应与残余

例 `examples/playcanvas_volumetric_fog_shafts`
（main.rt ECS + Extract 等价 ok，bob traced spp8
854×480 单帧 preview，150 帧交 Action）：

- 1/100 尺度、z-up 映射；碳60 壳程序化真几何
  （12 五边面 + 20 六边面 + 60 顶点圆孔切进双层
  icosphere 壳 + 孔沿，watertight、genus 67），
  非代理冒充、未用上游资产。
- bob fog 是路径追踪体积散射：双 spot + 中心 omni
  真穿孔、壳真投影成柱，无需 shadow atlas/步数/
  分辨率缩放/TAA 抖动那套近似；fog=0.13 对上游
  该尺度 sigma 0.15，bounces=1 保单散射干净感。
- 残余（登记不假修）：HG anisotropy/extinction/
  tint/高度雾分离无 bob 面；per-light
  volumetricScattering 无面（omni 以低功率代偿）；
  视频 cookie、轨道/翻滚动画、拖拽 orbit blocked
  （静态轨道位姿）；C60 资产表面/材质非原版；
  光柱条纹分离度弱于上游（bob denoise + 相位差），
  相似度 84±5 未达 90（docs/SIMILARITY.md 非 bevy 节）。
- 对 GPU 实时预览后端的启示（AGENTS GPU 节）：
  若将来做实时 fog，PlayCanvas 路线是现成参考形：
  半分辨率 raymarch + 每灯包围 quad + 单 tap atlas
  阴影螺旋偏移 + 深度感知上采样 + TAA 轮换噪声；
  但 bob 仍是唯一验收真相，GPU 帧不进台账。
