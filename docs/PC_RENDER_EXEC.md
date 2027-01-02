# PC_RENDER_EXEC — PlayCanvas render 真执行一帧（线 R1，2027-01-01）

用户指令：引入 PlayCanvas 底层 render 真执行出图，不要只 bob traced
preview。本节落地：`hb_pc_renderer` 的 ForwardRenderer/layer/render
action 组织真驱动 `hb_gpu` 在 Vulkan 上执行一帧场景（真几何 buffer +
per-draw uniform + lowered lit），出图到 `build/`。bob traced 仍是
唯一验收真相；本帧不进 preview/画廊/相似度台账/verify。SwiftShader
是 CPU Vulkan 实现，不是真 GPU，不宣称帧率。

## 形态（只加新文件，未改他线文件）

- `crates/hb_pc_render_exec/` 新二进制 crate（extern 声明仍只在
  `hb_gpu::sys`，本 crate 只调 hb_gpu 公开面；hb_cli/bob 未动）：
  - `scene.rt` 纯面：场景（地板 + 红/蓝立方体 + 橙球，indexed
    几何）、相机、LayerComposition → render actions →
    ForwardRenderer frame plan → layer opaque 排序，全部走
    `hb_pc_renderer` 已抄语义，不本地重推。
  - `uniform.rt` per-draw uniform block 按成员名填 lowered std140
    布局（未知成员/属性大声失败，绝不零喂）、交错顶点/合并索引打包。
  - `device.rt` 组装 standard-frontend lit 程序 → contract door
    lowering → SPIR-V gate → program link；`frame_exec.rt` 设备执行；
    `resources.rt` handle 所有权；`image_out.rt` readback 判据 +
    PPM/PNG 编码；`main.rt` CLI。
- `tools/pc_render_exec_build.ml` 独立构建驱动（同 gpu_build 的
  imports/image/link 外链链，中间物 `build/pc-render-exec-obj/` 不
  clobber 他线 gpu-obj；std 预编译 `.rti` 复用；`--unproved`）。

## 场景与组织（真值，非探针三角）

- 几何：floor 平面 4 顶点、cube 24 顶点/36 索引、UV sphere
  425 顶点/2304 索引；合计 453 顶点、2346 索引，一个合并 vertex
  buffer + 一个合并 index buffer，`vkCmdDrawIndexed` 逐 draw。
- 组织：composition WORLD+SKYBOX（各 opaque/transparent 两 part）
  → 4 render actions（clear 只在首 action，camera clear 规则）→
  frame plan 单 forward pass（4 steps，status bob-backed 口径不变：
  计划面如此登记，执行面是本节的 hb_gpu forward）→ opaque WORLD
  按 layer 默认 MATERIALMESH 排序，执行序
  `sphere_orange, cube_red, cube_blue, floor`。transparent/skybox
  sublayer 本场景无 item，如实为空 action，不冒充已画。
- Shader：真 standard-material frontend（constant diffuse tint、
  无贴图）+ 一盏 directional light，`hb_pc_graphics` 组装
  （missing chunks 0）→ `hb_pc_spirv` contract door lowering →
  `hb_gpu::spirv_consume` gate → `spirv_lit_link` program link。
  实测 VS 931w / FS 5205w，descriptors 6，vertex attributes 3
  （position/normal/texCoord0），matched varyings 2，remapped
  bindings 4。scene defines TONEMAP/FOG/GAMMA=NONE 为 caller 面，
  同 spirv_lit_gate 登记口径。
- Uniform：per-draw 独立 uniform buffer + descriptor set，
  `matrix_model`/`matrix_normal`（逆转置）/`material_diffuse`
  逐 draw 不同，`matrix_viewProjection`（PlayCanvas GL 投影 +
  明示的 Vulkan clip correction：Y flip + z remap [0,1]）、
  `view_position`、light color/direction、ambient、exposure 等
  按名登记；`textureBias=0`、`material_emissiveIntensity=1` 为
  上游默认登记值。
- 执行：colour RGBA8 + depth D32 附件，render pass 以 camera
  clear colour (0.10,0.14,0.20) + depth 1 清除，depth
  test/write LESS_OR_EQUAL 决定遮挡（蓝立方体在红立方体前，
  与排序序无关），readback 后写 PPM + PNG（stored-deflate，
  字节确定）。

## 实测（2027-01-01，SwiftShader ICD 可逆指向）

```
ocaml tools/pc_render_exec_build.ml
VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json \
  ./build/hb_pc_render_exec
pc-render-exec: selftest 9 checks ok
pc-render-exec: composition actions 4 frame passes
  ["forward:bob-backed"] forward steps 4
  draws [sphere_orange,cube_red,cube_blue,floor]
pc-render-exec: frame ok 854x480 on SwiftShader Device (Subzero)
  (device_type 4 api 0x403000) lit vs 931w fs 5205w descriptors 6
  attrs 3 varyings 2 remapped 4 draws 4 verts 453 idx 2346
  covered 248162/409920 mean_rgb [63, 70, 59] distinct 146
  corner [26, 36, 51, 255] center [42, 81, 165, 255]
  -> build/pc-render-exec.ppm + build/pc-render-exec.png
```

- 图：`build/pc-render-exec.png`（sha256
  `04f6a589b38e466c22c9f48d17fd5fd30393b741d0ee2f604ede68c9f8ad7667`）
  + `build/pc-render-exec.ppm`；重跑字节一致（确定性）。
  画面：逐面立方体明暗、球面法线渐变 + specular 高光、地板透视、
  蓝方块遮挡红方块——lit 真着色，非平涂/全屏三角。
- readback 判据：corner == clear colour、覆盖率 15..=92%
  （实测 60.5%）、distinct colour buckets ≥24（实测 146）、
  红色 hue 像素 ≥0.1%；全 clear / 平涂负例在 selftest 被拒。
- 负向：无 ICD exit 3 BLOCKED 不出图；未知参数 exit 2；
  未知 uniform 成员/属性/采样器描述符大声失败（采样器面见残余）。
- `gpu_truth_guard` ok（violations 0）；本图只在 `build/`，
  不进 preview。

## 与 bob 对照

同场景 bob traced 对照帧 `build/pc-render-exec-bob.png`
（`.pipe` 在 `build/pc-render-exec-bob.pipe`，PlayCanvas y-up
(x,y,z) → bob z-up (x,-z,y) 映射，同中心/尺寸/颜色/相机 fov 45；
bob 二进制取自同机 `~/workspace/humanoc/build/bob`——本 worktree
bob submodule 未初始化，如实登记；`bob eval --render` traced
spp16，parts=4，854x480）。构图与遮挡关系与 PC 帧一致，验证
相机/几何映射；差异如实：bob 有真阴影、背景更暗（world/tonemap
口径不同）、PC 帧 ambient 更亮且无阴影、specular 高光更大。
对照只证构图/映射，不证像素等价；验收真相仍是 bob traced。

## 残余（登记，不冒充）

- 无阴影：directional shadow pass 未在本帧执行（dirshadow pair
  已由线7 link+draw 证明，shadow-map 采样面在 hb_gpu；把 shadow
  pass 接进本 ForwardRenderer 帧是下一节）。
- 无贴图/采样器面：standard frontend constant tint only；采样器
  描述符出现即大声失败。rich variant（2525/17025w 整降）未在本帧
  执行——其 sampler/skin/ssao 面需场景纹理与骨骼数据喂入。
- clustered lighting、cookie/local shadow atlas、grab、post、
  skybox 几何、transparent 混合均未执行（frame plan 中本场景
  不产生这些 pass；产生时 status 仍 blocked/config-only）。
- 单相机、单 directional light、无 env IBL/reflection source；
  culling 关闭（全 item 直画），frustum culling 未接。
- SwiftShader CPU Vulkan：执行契约已证，真 GPU 帧率/驱动差异未证。
