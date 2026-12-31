# per-material useSkybox=false 包面（线3，2026-12-31）

PlayCanvas 语义：`scene.envAtlas` 全局 IBL，
`scene.skyboxIntensity` 缩放，材质
`material.useSkybox` 默认 `true`；`false` 的材质
不吃 env 光照。本节把该逐材质开关落成全链包面，
首个声明者是 playcanvas_welcome 地板：其镜面路是
planar 反射图，env specular 与 planar specular
双吃曾把地板带顶亮并锁死校准前沿（压 mean 必同步
压 orange/wallL，见 examples/playcanvas_welcome/
FAST.md env v2 节）。

**bob traced 仍是唯一验收真相；fast 帧不进
preview/画廊/台账/verify。**

## 契约

- 包键（humanoc-gpu-scene/2 内加法）：
  `"useSkybox": true|false|null`，writer 永远写；
  `null` = 未声明，旧包缺键 = 未声明。未声明下游
  解析为 PlayCanvas 默认 **true**（env 开）；stated
  true 与未声明在包里可区分。非 bool 值三门大声拒。
- 三门：producer checker
  （hb_render `use_skybox_gate.rt`，gpu_scene_check
  调用）、consumer parser（hb_gpu
  `scene_material_gate.rt::parse_material_use_skybox`）、
  已知键表（hb_render `texture_face.rt` /
  hb_gpu `scene_texture.rt`）。未知键纪律不变。
- Extract 面：`ExtractedMaterial.use_skybox:
  Option<bool>`，`use_skybox_resolved()` 未声明→true；
  host `spawn_mat_override_env(part, metallic,
  roughness, use_skybox)`（use_skybox 必须 stated，
  否则 spawn 拒）；project 形
  `mat=<part>;useSkybox=true|false`（仅 true/false，
  dup/坏值大声拒，canonical 文本追加）。
- uniform 编码：材质 mode vec4 空槽 `mode.w` 作
  stated-false 旗（1 仅当 stated false；0 = 未声明/
  true = env 开）。零填充/旧 uniform 保持 env 开，
  旧包着色字节不变。
- shader 门（`tools/use_skybox_patch.ml`，两 fragment
  同 patch，锚点 assert、重跑大声失败不写）：env
  intensity select 后插入
  `intensity *= 1 - mode.w`，4 处 env 乘法改接
  gated intensity。关的是整个 env 项：ambient
  diffuse + specular + clearcoat env 瓣（三者共用
  同一 intensity 缩放）。直射光、emissive、
  background ambient、planar 反射 pass（独立
  composite，非 env）不动。package fragment
  5073→5088 words，fog fragment 4806→4821，
  bound +3。CPU mirror（`package_verify.rt`
  shade_package_pixel）同式乘 `1 - mode.w`。
- bob 侧：bob 无此面。project 声明照 `environment=`
  先例 carried for exporter（`MaterialSpec.use_skybox`，
  无 bob pipe 面，traced 保持 area-fill/world ambient
  代偿）；Extract→bob lowering 对 stated false 大声拒
  （dual-truth 纪律，同 stated env IBL 拒法），stated
  true 正常 lower。PlayCanvas 导出
  `mat.useSkybox = true/false;`（stated 才发）；
  WebGPU material_json 带 `"useSkybox"` 键不丢。

## welcome 地板声明与量化

声明：`main.rt` floor 改
`spawn_mat_override_env("floor", Some(0.0),
Some(0.07), Some(false))`，committed project
`mat=floor;metallic=0;roughness=0.07;useSkybox=false`，
Extract 等价 56 行不变；fast.ml mat 通道白名单
透传 useSkybox。包内 1 个 `"useSkybox": false`
（floor）+ 17 个 null。

与上游的偏离登记：上游 welcome 地板 ambient 仍采
env、planar 只替镜面路；本面按任务口径整项关 env
（ambient+specular），地板只吃 planar + 直射。
地板 albedo 已 ×0.05 压 diffuse 底，ambient env
漫反射项本就可忽略；偏离如实登记，不冒充上游形。

量化（SwiftShader 854×480，同尺 stats，traced
spp4 mean 70.40 / wallL 131.89 / floor 34.71）：

| 档 | mean | wallL | floor 带 | orange | teal |
|---|---|---|---|---|---|
| 关 env 前（线4 旋钮） | 70.55 | 67.90 | 50.47 | 107.8 | 154.3 |
| 地板关 env（同旋钮） | 42.77 | 63.15 | 26.03 | 107.8 | 158.5 |
| 重校后（定版旋钮） | 67.07 | 98.36 | 40.78 | 126.6 | 146.4 |
| bob traced | 70.40 | 131.89 | 34.71 | 126.6 | 144.6 |

读数：地板 env specular 独占地板亮度（关后 mean
−27.8、floor 带 −24.4，orange 逐值不变证明门只
动地板材质）；解耦后重校 exposure 0.135→0.85、
light_gain 16→19、bg_color_gain 8.3→9.5、
body_gain 1.0→0.85，wallL 残余 −63.99→−33.52、
floor 带残余 +15.76→+6.07、orange/teal 恰对齐
traced，mean −3.33（mean 对齐档
0.8/20/10/0.85 可达 mean 69.62、wallL 101.80，
但 p50 +15.3、wallR +17.31 更差，取平衡档）。
planar 读回：地板 264205/409920、composite mean
delta 23.94B、非地板移动 0、mirror err 0.000B
bad 0。

## 负向探针

- 包内 floor `"useSkybox": "false"`（string）→
  hb_gpu_probe exit 1：
  `material.useSkybox not a boolean or null: floor`。
- selftest 探针：Extract 三态解析、包门
  absent/null/true/false 过、string/number 拒
  （hb_render checker + hb_gpu consumer）；
  shade mirror stated env intensity 2.0 下 false
  材质像素恰等于 env0 像素、true 更亮（ambient+
  specular+coat env 瓣同关）；project
  `useSkybox=0` 拒；旧包去键仍 validate；
  patcher 重跑 exit 1 不写文件。
- 验证数：hb_cli selftest ok（hb_render 134）、
  hb_gpu selftest 715 checks ok（SwiftShader）、
  welcome host selftest 40 probes、Extract 等价
  56 行。

## 残余（如实登记）

- bob 无 useSkybox 面：traced 地板仍吃 area-fill/
  world ambient 代偿，fast 与 traced 地板光照模型
  不同源，靠校准对齐带均值，不冒充同模型。
- wallL 残余 −33.52：左墙青色雾辉光 =
  emissive 软盒 + traced 雾 inscatter + bloom，
  fast 无对应面（FAST.md 残余节）；useSkybox 解耦
  只回收了地板锁死的那部分前沿。
- p50 +11.6 / wallR +13.24：bg_color_gain 抬墙的
  均匀雾色副作用，单旋钮前沿登记。
- 真 GPU 帧时未验（SwiftShader CPU 证据）。
