# car 反射 / env 优化（线3，2026-12-31）

对象：playcanvas_car fast 主帧（planar 双 slab +
env IBL）。**bob traced 仍是唯一验收真相**；fast 帧
不进 preview/画廊/相似度台账/verify，本文数字是
fast 对 traced 的差距量化，不冒充达标。

## 病灶

- env v1 studio 辐射整体低于包线性尺度约 4×：car
  声明 env 2.6+roomBox 只把红漆 mask R 抬 +4B
  （45.4→49.7），对 traced 90.9 的缺口几乎没动；
  地板带、墙面同理微动。v1 是「intensity 1 暗
  studio」校准，声明锚（car 2.6 / welcome 0.25）
  是 atlas 尺度，两者对不上。
- 车漆无 clearcoat env 反射：金属红漆 F0=(0.4,0,0)，
  顶盖/风挡黑金属 F0≈0，env 只剩基底瓣；真车漆
  clearcoatFactor=1 的白色涂层反射缺席（真通道仍
  blocked 在 Extract 面）。
- 未声明 env 的场景默认吃 intensity 1 studio：
  v2 展厅辐射下 volumetric_fog 室内 hall mean
  88→121（traced 73.35），室内被室外 studio 灌爆。

## 修法（env_ibl.rt 契约 + tools/env_studio_patch.ml）

1. **Studio 分布 v2（atlas 形展厅）**：暖 horizon 带
   (4.2,3.65,2.9)（漆面侧反射的展厅墙）、天花
   (0.8,0.78,0.75)、地板 (1.1,0.95,0.78)、双软光箱
   panel (16,15,13)/(12,13,14)、背 rim (7,7.5,8.5)、
   Z 向条灯 (13,12,11) 宽 0.15+0.45r；lobe 展宽
   sharpness 1/(0.03+0.55r²)、峰衰减 1/(1+1.2r)；
   diffuse irradiance 权重
   panel 0.10 / strip 0.07。公式不变，常量双
   fragment 同 patch（共享常量拆分：floor B、
   panel3 B、strip R、irradiance 权重各给新常量）。
2. **Clearcoat env 瓣**：cc_w=max(0.6−roughness,0)
   spec_on 门控（线4 派生涂层权重同口径），白色
   Schlick Fresnel（F0 0.04）乘同一 studio 采样，
   与基底瓣并列累加。登记近似：涂层按材质
   roughness 采样，无独立 coat lobe；真 clearcoat
   通道待 Extract 面。
3. **未声明 env = 关**：mode 0 intensity select
   1.0→0.0。吃 env 的场景都声明（envAtlas +
   skyboxIntensity）；未声明 = 无 env 声明 = 无
   env 项。stated 包与 --env-intensity 探针不变
   （EnvDecl 接线已落，welcome/car 包自带声明）。

SPIR-V：tools/env_studio_patch.ml 对上一版 committed
words 同 patch 双 fragment（锚点 id + 旧值断言，
不符大声失败不写文件），4089→4165 / 3822→3898
words，bound +16。package_verify CPU 镜像同步
（spec_on 传参），env_ibl 自测 +clearcoat 门控。

## SwiftShader 量化（854×480，car planar-main）

包口径：共享树已导出 car 包（真 CarConcept +
showroom GLB）+ 包内写 stated env 组（atlas /
2.6 / roomBox [0,2.5,0]/[9,2.5,11]）；consumer
emissive/texture/sizeY 面在共享脏树未提交，本线
量化构建叠加该快照（与此前各线 car 数字同口径，
提交只带本线路径）。traced = preview/png/
playcanvas_car.png（bob）。paint mask = traced
红漆像素（R>50、R>1.8G、上 2/3 帧，21183px）；
band34 = 底 34% 反射带；redRefl = 下半帧相对
env0 帧 R 升 ≥8 且 R>G+10 像素。

| 帧 | mean | band34 | PSNR | paintR | wallL | redRefl | dark<32 |
|---|---|---|---|---|---|---|---|
| bob traced | 52.75 | 38.87 | — | 90.9 | 105.2 | — | 0.622 |
| 改前 env1（任务基线） | 40.87 | 17.60 | 14.47 | 47.5 | 77.1 | 3280 | 0.702 |
| 改前 stated 2.6+box | 41.69 | 18.60 | 14.48 | 49.7 | 77.3 | 4857 | 0.701 |
| 改后 env0 / 未声明默认 | 40.24 | 16.60 | 14.44 | 45.4 | 76.9 | 0 | 0.703 |
| **改后 stated 2.6+box** | **49.05** | **29.80** | **14.63** | **61.4** | **79.8** | **69910** | **0.622** |
| 改后 2.6+studio box 旗标 | 48.67 | 28.88 | 14.60 | 63.5 | 80.7 | 69540 | 0.630 |
| 改后 2.6 无 box | 47.03 | 24.15 | 14.57 | 60.6 | 81.5 | 50438 | 0.677 |

- mean 缺口 11.1→3.7，地板带缺口 20.3→9.1，
  paintR 缺口 41.2→29.5，PSNR 14.48→14.63，
  dark 占比与 traced 持平。box projection 真
  贡献：同强度有 box band +5.7、mean +2.0
  （roomBox 包声明优于 studio box 旗标）。
- env0 帧与改前逐字节一致（env 关 = 精确零，
  clearcoat 瓣同乘 intensity）；stated 帧复跑
  逐字节一致；未声明默认帧 = env0 逐字节一致。
- 分区仍差：顶行过亮（66 vs 48，panel emissive
  平面 + env）、左下地板暗（27 vs 64）、墙面
  79.8 vs 105.2（墙 base 近黑、env diffuse 无
  落点，靠 emissive 校准面，他线）、车漆仍暗
  29.5B（atlas 真采样 + coat 独立 lobe + GI
  diffuse 未落）。

## 回归（同构建）

- welcome 派生包 env 0.25 planar 主帧：exit 0，
  地板 mean rgb (50.0,50.2,49.8)、橙色倒影
  562px（改前 528 @env0.25 口径）、mean 38.62
  vs traced 70.40（派生包整体偏暗既有残余）。
  更宽 lobe（sharp 分母 0.06/0.12）实测地板
  洗白、橙倒影 0、反射证明 gate exit 1，故
  sharp 分母定 0.03——car/welcome 同一 studio
  的平衡点，登记在此。
- volumetric_fog --fog 未声明默认：mean 81.08
  = env0 逐字节一致（改前默认 env1 为 88.56
  半分辨率口径；v2 studio 若默认开为 120.78，
  故未声明关）。显式 --env-intensity 1 仍可开，
  室内场景应声明 useEnv=false / 低强度。
- welcome 校准链（线1 fast.ml，env 包声明 0.25
  无旗标，rebase 后同树实测）：mean 70.51→92.11
  （traced 70.40）、floor 54.27→72.33——线1 增益
  按 v1 env 贡献校准，v2 studio 把 env 项抬约
  +22 mean，须线1 重校旋钮（扫参参考：exposure
  1.0→0.5 mean 74.65、→0.2 mean 65.08，floor
  仍偏高、wallL 更低，单旋钮无解）。本线不跨线
  改校准旋钮，登记待线1。
- selftest 全过（rebase 后干净树 659 checks，含
  env_ibl clearcoat 门控 +1）；env 越界旗标
  exit 2、patcher 重跑旧值断言 exit 1。

## 残余（登记，不假修）

- 程序化 studio 非上游 env atlas：atlas kind 包
  仍采 studio，atlas 纹理绑定未落；分布按
  car/welcome 两锚平衡，逐例强度必须走声明面。
  （线6 已关闭采样面：真 atlas RGBP 采样落
  binding4，studio 分布烘焙入 atlas 作源，
  welcome 帧落锚见 ENV_IBL_GUARD §4；car 包与
  解析器版本差，car 2.6+box atlas 真帧待包面
  同步复跑，登记 blocked 不冒充。）
- 车漆仍暗、墙面仍暗、地板带仍低（上表）：
  clearcoat 独立 lobe/通道、
  env 遮蔽/AO、补偿灯回收、墙 emissive 校准
  均为后续节，不在本线冒充收敛。
- exporter EnvDecl 接线已落（线2，rebase 后）：
  welcome/car 包自带 stated env 组无旗标消费；
  未声明包 mode 0 env 关（本线改 fragment 解码
  面，scene_consume 注释「mode 0 default studio
  at 1」随数据面线更新）。
- 真 GPU 帧时未验（SwiftShader 证据不报 fps）。

## 线5 paintR / 地板带继续优化（2026-12-31）

对象同上（car planar-main + env IBL），三处形态修正，
不是全局增益（全局 horizon×2 / panel×1.5 扫参实测
paint 增益被 mean/band 过曝吃掉，登记在下表注）：

1. **planar blend mix → additive**（planar_main 契约）：
   `col += refl * w`。mix 形把 env 照亮的地板拉向更暗
   的倒影 map——实测地板带 planar on 18.57 低于
   planar off 19.74，开反射比不开还暗，与 traced 亮
   反射地板相反。planar 是 specular 相加项（PlayCanvas
   形），不替换 slab 的 diffuse/direct/env 色。登记
   重叠：slab 的 env specular 仍在 col 内，env+planar
   双计靠 strength 2 / cap 0.85 校准压住；把 env
   specular 从 col 拆出做真替换是残余。
2. **clearcoat env 权重归一**：cc_w = max(0.6-rough,0)
   /0.6。直射瓣有峰值归一 24 吸收 0.6 上限，env 瓣
   没有，未归一权重把 clearcoatFactor=1 涂层低读
   1.67×。
3. **horizon 带 pow6 → pow4**：漆面亮部已接近 traced
   （p75 96 vs 96、p90 116 vs 146），暗部塌陷
   （p25 9 vs 65）——pow6 窄墙带给暗漆面零填充。
   pow4 展宽墙带、峰值辐射不变。

SPIR-V：committed patcher tools/env_paint_patch.ml
双 fragment 同 patch（horizon 指数常量 6→4、cc scale
×1/0.6），4165→4174 / 3898→3907 words，patcher 复现
words 已验（1 ulp 常量以 patcher 输出为准）、重跑
断言 exit 1。env_ibl.rt 契约 + CPU 镜像同步，自测
+1（cc 归一量级 / horizon 宽度 pin）。

### SwiftShader 量化（854×480，car planar-main）

包口径与线3节不同，须分开读：本节用 origin 树可消费
的 car 包（真 CarConcept+showroom GLB，包内注入 stated
env 组 atlas/2.6/roomBox）——emissive/texture/sizeY
consumer 面未落 origin，共享树富包在本树被
`unknown key: sizeY` 大声拒绝，故绝对值低于线3富包
口径（mean 49.05/band 29.80/paintR 61.4），本节只报
同包相对 A/B，不与线3绝对值混算。paint mask / band34
定义同线3节。

| 帧 | mean | band34 | PSNR | paintR | paintRGB | dark<32 |
|---|---|---|---|---|---|---|
| bob traced | 52.75 | 38.87 | — | 90.9 | (90.9,14.3,11.1) | 0.622 |
| 改前 stated 2.6+box | 20.34 | 18.57 | 12.16 | 58.3 | (58.3,7.7,6.6) | 0.683 |
| +planar additive | 24.66 | 23.40 | 12.40 | 60.6 | (60.6,9.9,8.4) | 0.604 |
| +cc 归一 | 26.91 | 27.19 | 12.44 | 62.3 | (62.3,11.8,10.2) | 0.576 |
| **+horizon pow4（终）** | **28.76** | **29.47** | **12.50** | **65.5** | **(65.5,13.7,11.7)** | **0.564** |

- paintR +7.2、地板带 +10.9、PSNR +0.34；paint G/B
  已贴 traced（13.7/11.7 vs 14.3/11.1），红通道仍差
  25.4——红金属瓣/暗部 GI 填充是下一节，不是再抬
  白色 coat（p25 20 vs traced 65，p75 100 vs 96）。
- 扫参登记（同包，终形之上）：horizon 辐射×2
  paint +5.1/band +6.0/mean +4.9，panel/strip×1.5
  paint +2.1/band +2.9，horizon pow3+辐射×1.4
  paint 72.3 但 G/B 过 traced（17.7/15.1）且 mean
  +4.2——三者都是全局增益，富包口径下 mean/band
  先过曝，故不取。
- env0 帧 mean 5.21/band 3.36/paintR 41.7，与改前
  env 关口径（5.16/3.27/41.8）基本一致（差为 planar
  additive 在 env 关时的小量倒影相加）：cc/horizon
  均乘 intensity，env 关不漏光。终帧复跑逐字节一致。
- welcome 派生包 env0.25 planar 主帧：橙倒影 676px
  vs main 0，floor luma 62.62，非地板移动 0，mirror
  err 0.034B——gate 过（welcome 整体校准仍待线1，
  见上节登记，本节不跨线改旋钮）。
- fog 包在本树被 sizeY 面拒绝（同上），fog 帧未量；
  未声明 env 关的逻辑未动（mode 0 intensity 0），
  自测覆盖。
- selftest 669 checks ok (rebase 后)；负向：无 ICD BLOCKED
  exit 3、--planar-full 无 --planar-main exit 2、
  --env-intensity 101 exit 2、patcher 重跑 exit 1。
- 残余：paint 红通道与暗部（真 atlas 采样、GI
  bounce、clearcoat 独立 lobe/通道）、env+planar
  specular 双计拆分、emissive/texture/sizeY consumer
  面落地后须以富包口径复量本节增量（相对增量在
  ACES 压缩下会缩小，不得把本节绝对值当富包预测）。
  bob traced 仍是唯一验收真相，fast 帧不进
  preview/画廊/台账/verify。
