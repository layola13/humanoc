# playcanvas_welcome fast 场景包（线1，2026-12-31）

fast（无光追）管线重做：`main.rt` HumanApp ECS Startup
spawn → Extract（等价校验 vs committed
`playcanvas_welcome.humanoc` 55 行）→ `fast.ml` 静态降低
→ `hb_cli gpu-scene-export` 出 `humanoc-gpu-scene/2` 包
（18 draws / 7234 verts / 38508 idx / 3 lights）→
`hb_gpu_probe --scene-package` SwiftShader 854×480 出帧。
2D UI 不做（用户 2026-12-31）。**bob traced spp4 preview
仍是唯一验收真相；fast 帧不进 preview/画廊/台账/verify。**

跑（仓根）：

```
VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json \
  ocaml examples/playcanvas_welcome/fast.ml
```

产物在 `build/fast/playcanvas_welcome/`（fast.humanoc、
scene.json + GLB、fast.ppm、bob_traced.ppm），不进仓。
SwiftShader 是 CPU ICD 探针证据，不报真 GPU 帧率。

## 静态降低（producer 无 rig/clip/clearcoat/
texture 面，大声拒绝，故 fast 包明示近似；
emissive 面已落 FAST_PIPELINE §11，本派生包
仍 albedo 校准形未切，见下）

- clip turn 烘焙 frame 0（yaw −18°，preview 帧）：
  boned part 去 bone + `transform=…;rot=0,0,-18`；
  logo_b/眼/颊/高光沿外法线微抬 4mm（共面/交线 depth
  tie，逆序读回曾差 5–6 字节，微抬后逐字节一致）。
  hop/squash/blink 仍 blocked（无通道）。
- body 渐变贴图 → 均值橙 albedo ×0.8，clearcoat 丢弃
  （roughness 保留）；顶点渐变回归是残余。
- emissive logo/高光/青光板 → albedo（exporter
  emissive 通道已落全链 FAST_PIPELINE §11；本派生包
  仍 albedo 校准形，切真通道须 welcome 重校准一节；
  同位 area 灯保留，板为受光漫反射非自发光，
  albedo >1 被 sRGB 解码 clamp 顶不住自发光）。
- area 灯非方板 → 方边 sqrt(w·h)（Extract 单 extent；
  consumer area rect 因子 3.9 已落，FAST_PIPELINE）。
- 地板 PlayCanvas gloss 形：metallic 0 / roughness
  0.07（gloss 0.93），planar 反射 composite 已并入
  fast 主帧（FAST_PLANAR_MAIN），albedo ×0.05 只压
  反射下的漫反射底。
- env intensity 为声明值 0.25（PlayCanvas
  skyboxIntensity）：main.rt set_environment →
  environment=studio:0.25 → exporter env 组 →
  consumer，无旗标消费；fast.ml env_intensity
  旋钮默认 −1（不覆盖），仅 A/B 扫参时传
  `--env-intensity`。未声明默认 1 是声明值 4×，
  不靠抬 env 到 1 冒充亮度。

## 曝光校准治黑（env+planar 落地后重校，2026-12-31）

用户报 welcome fast 很黑（派生包 mean 17.07 vs bob
traced 70.40、cube 暗红）。根因核查（SwiftShader
854×480，同尺 stats，区域带定义在 fast.ml）：

1. **env 不是主因**：原始降低包（无增益、exposure
   原值 0.25、地板 gloss 形）env 0.25 明示 mean
   10.09、wallL/R 6.03/1.61、orange 占比 0；env
   抬到 1 也只有 mean 28.49、orange 占比 0.000。
   未声明默认 1 确实是声明 0.25 的 4×，但抬 env
   治不了黑，故明示 0.25 不冒充。
2. **area/exposure 双重衰减是主因**：welcome 灯是
   bob 单位 area power（70/42，bob 线性辐亮度
   ~power/(π²d²)），package present trim 0.087
   （−3.52 stops，为物理单位 volumetric_fog 包
   校准）再压一遍；派生包绕过 fast.ml 增益即全黑。
   area rect 因子 3.9 本身与 bob 拟合一致，不动。
3. **emissive 面缺失**：logo emission 2.5、软盒
   emission 3 在 exporter 被拒，降为 albedo 受光面，
   p90/左墙辉光先天缺一块（残余，见下）。
4. 旧增益（light 42/bg 10/exposure 0.85）叠上新
   env 默认 1 + planar 后反过亮：mean 101.09、
   floor 77.31；env 明示 0.25 后 mean 95.01、
   floor 76.00。须整体重校，不能只改 env。

校准旋钮（fast.ml 默认值）：env 走包声明 0.25
（无旗标）、light_gain 22、exposure 1.0 stops（与
light_gain 分摊 trim 补偿）、bg_color_gain 7.5、
fog_gain 2.7（traced 雾辉光墙亮写进解析雾/清屏
色）、body_gain 0.8、floor_gain 0.05、fill_power 2
（左软盒 env-atlas 填充的青色 sun 替身）。量化：

| 指标 | bob traced spp4 | fast 校准后 | Δ |
|---|---|---|---|
| mean | 70.40 | 70.51 | +0.10 |
| p50 | 52.8 | 54.6 | +1.7 |
| p90 | 157.6 | 133.1 | −24.5 |
| dark<16 | 0.088 | 0.000 | −0.088 |
| bright>200 | 0.047 | 0.034 | −0.013 |
| wallL（左上墙/青光） | 131.89 | 84.52 | −47.37 |
| wallR（右上墙） | 55.39 | 50.89 | −4.50 |
| floor 带 | 34.71 | 54.27 | +19.56 |
| orange 均值/占比 | 126.6/0.033 | 121.4/0.118 | −5.2 |
| orange rgb | (183,117,52) | (193,108,41) | 色相近、略饱和 |
| teal 均值/占比 | 144.6/0.137 | 184.3/0.060 | +39.6 |

planar 复合读回：地板 264205/409920，composite
mean delta 25.64B、delta≥2 263545、地板 mean rgb
(48.4,63.2,70.8) vs 主帧 (26.1,37.1,42.4)、橙色
地板像素 22770 vs 主帧 0、非地板移动 0、CPU
mirror err 0.002B bad 0、复跑逐字节一致。主帧
地板 luma ~37 与 bob 地板带 34.71 接近，planar
叠加 +25.6B 是地板带偏亮的主项（反射图含亮
雾色背景、Fresnel strength 2/cap 0.85 全地板
掠射叠加；bob 反射只在软盒/cube 倒影处亮）。

## env v2 重校（线4，2026-12-31）

env studio v2（线3，car 校准分布）落地后同包
mean 70.51 → **92.11**（traced 70.40，p50 84.1、
floor 带 72.33、wallR 56.64、orange 126.6）。
分解：env 关对照 mean 65.47、地板主帧 luma
72.95 → 24.98——env v2 specular 打在 gloss 地板
（rough 0.07 锐 lobe）+ 反射图变亮是主项，声明
intensity 0.25 不动（不靠压声明值冒充）。重校：
planar strength 2.0 → **1.0 物理 Fresnel**（2.0
是暗图时代 boost，HDR 图+env specular 下双吃，
composite 地板 add +19.9B → 约 +12B；mean
92.11 → 87.35），补偿灯回收 light_gain 22 → 16、
exposure 1.0 → 0.135、fog_gain 2.7 → 1.8、
bg_color_gain 7.5 → 8.3、body_gain 0.8 → 1.0、
fill sun 2 → 0（env v2 即填充；exposure 含线5
env paint patch horizon pow4 落地后 mean 再抬
+6.2 的二次定点）。量化（SwiftShader 854×480，
env 声明 0.25 无旗标，selftest 694）：

| 指标 | bob traced | fast 重校后 | Δ |
|---|---|---|---|
| mean | 70.40 | **70.53** | +0.13 |
| p50 | 52.8 | 59.1 | +6.3 |
| p90 | 157.6 | 128.8 | −28.8 |
| dark<16 | 0.088 | 0.025 | −0.063 |
| bright>200 | 0.047 | 0.010 | −0.037 |
| wallL | 131.89 | 68.67 | −63.22 |
| wallR | 55.39 | 44.78 | −10.61 |
| floor 带 | 34.71 | 47.06 | +12.35 |
| orange 均值/rgb | 126.6/(183,117,52) | 108.3/(182,94,33) | −18.3 |
| teal 均值/占比 | 144.6/0.137 | 154.9/0.058 | +10.3 |

planar 读回：地板 264205/409920、mirror err
**0.000B bad 0**（mirror 门修后，见
FAST_PLANAR_MAIN；此前 bad 4092 贴门、亮档
4728 exit 1）、非地板移动 0、复跑逐字节一致。
前沿说明：floor 占 64% 像素且 env specular 独
占其亮度，压 mean 必同步压 orange/wallL——
wallL/p90 残余比线1 档（−47/−24）更差，根源
是地板 env specular 与 planar 双吃（PlayCanvas
地板 envMap 即 planar 图，不再叠 skybox
specular）；per-material useSkybox=false 包面
落地后地板关 env specular 才能解耦，登记残余
不假修。

## useSkybox=false 地板关 env + 重校（线3，2026-12-31）

per-material useSkybox 包面全链落地
（docs/FAST_USESKYBOX.md：包键三态/三门/mode.w
旗/shader intensity 门），地板声明
useSkybox=false 只吃 planar + 直射（上游 ambient
仍采 env 的偏离登记在该文档）。量化
（SwiftShader 854×480）：关前 mean 70.55 /
wallL 67.90 / floor 50.47；同旋钮关后 mean
42.77 / wallL 63.15 / floor 26.03（env specular
独占地板亮度，orange 逐值不变）；解耦重校
exposure 0.85 / light_gain 19 / bg_color_gain
9.5 / body_gain 0.85 后 mean 67.07（Δ−3.33）、
wallL 98.36（Δ−33.52，关前 −63.99）、floor
40.78（Δ+6.07，关前 +15.76）、orange 126.6 /
teal 146.4 恰对齐 traced、p50 64.4、p90 133.7。
planar 读回 mirror err 0.000B bad 0、非地板
移动 0。负向：包内 useSkybox string 值 probe
exit 1 大声拒。

## 残余（如实登记）

- wallL −47 / teal 占比 0.060 vs 0.137 / p90 −24：
  左墙青色雾辉光 = emissive 软盒 + traced 雾
  inscatter + bloom，fast 三者皆无对应面（emissive
  exporter 拒、解析雾只有均匀雾色、bloom 未消费）；
  均匀 bg 色抬 wallL 必同步抬 wallR/地板反射图，
  扫参前沿（bg 11 档 wallL 114.67 但 mean 95.25、
  wallR +32.88）证明单旋钮无解，不假修。
- floor 带 +19.6：planar 叠加过强（上），strength/
  cap 校准归 planar 线；本线只压 diffuse 底
  （floor_gain 0.05），反射项不受 albedo 控制。
- dark<16 归零：无阴影遮挡（cube 下无接触影）+
  背景抬升洗掉暗部；shadow atlas 未接包面。
- orange 占比 0.118 vs 0.033：mask 含地板橙色
  倒影 + body 无渐变整面同色；均值/rgb 已对齐。
- ~~planar mirror 门~~ 已修（线4）：CPU mip 链
  改 blit 等价采样+f16 存储，mirror err 0.000B
  bad 0（上节/FAST_PLANAR_MAIN）。
- env atlas 真采样未落：声明 studio 仍采程序化
  studio（他线残余），0.25 强度锚已进包。
- 地平线硬边；body 无渐变、无 clearcoat 高光层；
  hop/squash/blink blocked 不变。
- bounds_delta：body 0.0606、logo_t 0.0917、眼/颊
  0.008–0.013（producer 旋转 AABB 角点近似 vs
  consumer 真顶点 bbox，只报告不门控）。
- 真 GPU 帧时未验（SwiftShader CPU 证据）。
