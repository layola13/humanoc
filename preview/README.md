# preview/ — 示例预览画廊（bob 真渲染）

这里是 humanoc 全部示例的静态预览。当前计数（2026-12-30 线2
缺图回仓后核对）：examples 共 289 目录（288 例有 `main.rt`，
1 例 `gltf_gltf_extension_mesh_2d` 为 EXCLUDED 登记、无图）；
`png/<example>.png` 画廊图 287 张，仅 `human_full` 1 例真缺
（gen.ml 当前失败：cannot open part body_a.glb，待该例修复后
补渲，不放占位图）；平铺 `preview/<example>.png` 图 9 张
（均为 png/ 已有例的重复）。预览图由 bob 真渲染生成，
不是截图拼贴，也不是外部模型渲染。
本轮补图来源：Action render-examples run 1–10 均被新 push
取消、无 artifact 可下载回仓，故 67 张缺图为本地 bob 1.4
真渲染单帧（已提交 `.humanoc` 工程，
`ocaml tools/humanoc.ml render --project examples/<ex>/<ex>.humanoc
--fast --size 854x480 --frames 1 --render <ex>.png`，
verify ok 后入 `png/`）；本地单帧不冒充 Action 150 帧
视频 verify，视频验收仍交 Action。画廊数据由
`ocaml tools/preview/gen_gallery.ml` 从 examples 目录与
png/ 实际文件重建（examples_list/gallery/index 同步）。

校准改动待更新（2026-12-30 线8）：下列例的灯光/bloom
参数已改（docs/LIGHT_CALIBRATION.md 除数 276→998 更正、
docs/BLOOM_CALIBRATION.md k=2·intensity 同步），旧预览图
不代表新画面，待 Action 重渲 artifact 回仓后替换：
lighting、spotlight、rect_light、3d_scene（灯光）、
contact_shadows、depth_of_field、pan_orbit_camera_cad、
scrolling_fog、volumetric_fog、mesh_ray_cast、
animation_events（bloom）。bloom_3d/fog/lightmaps
参数未变，图仍有效。

## 启动预览

在仓库根目录执行：

```sh
instabox-port serve preview --port 9101
```

然后在浏览器打开：

- <http://localhost:9101/> — 入口页 `index.html`（three.js 画廊，见下）
- <http://localhost:9101/gallery.html> — 图片画廊：287 张预览图按类别分组，
  可按名字过滤；不依赖 WebGL，是最稳的看图入口
- <http://localhost:9101/viewer.html> — 独立 GLB 查看器（拖放本地 `.glb`）

说明：

- 端口固定用 **9101**；被占用时换一个端口并同步改访问地址，例如
  `instabox-port serve preview --port 9102` 对应 <http://localhost:9102/>。
- 服务进程保持前台运行，`Ctrl-C` 停止。
- 必须走 HTTP 服务打开，不要用 `file://` 直接打开页面：画廊脚本要按相对
  路径加载 `png/` 图片与本地生成的 GLB，`file://` 下会被浏览器拦截。
- 等价备选（任选其一，效果相同，都是把 `preview/` 当静态目录托管）：
  - 在 `preview/` 目录内：`instabox-port serve . --port 9101`
  - Node：`npx --yes serve preview --listen 9101`
  - BusyBox：`busybox httpd -f -p 9101 -h preview`
  - 注意：自有树禁止 Python，不要用 Python 的 `http.server` 之类起服务。

## 内容

- `png/<example>.png` — 287 张 bob 预览图（289 例中 287 例，2 例无图见下）。
- `gallery.html` — 纯图片画廊（287 图 / 2 例无图），按类别分组、可过滤，
  无 WebGL 也能看。
- `index.html` + `gallery.js` — three.js 交互画廊：加载导出的场景 GLB，
  支持 orbit、动画播放、工程自带相机；无 WebGL 时回退到静态 PNG。
  注意 GLB 不进仓（见下），本地没生成 GLB 时此页列表显示 pending，
  看图请用 `gallery.html`。
- `viewer.html` + `viewer.js` — 独立拖放 GLB 查看器。
- `examples_list.txt` — 289 例清单（画廊生成的数据源）。
- `logs/` — 每例的抽取（export）与渲染（png）日志。

未出图 2 例（如实标注、不假造图）：
`gltf_gltf_extension_mesh_2d` 为 2D EXCLUDED 登记（无 main.rt）；
`human_full` gen.ml 当前失败（cannot open part body_a.glb），
待该例修复后补渲。`human`/`human_rig`/`human_white`/
`human_skin`/`showcase_mines` 已于本轮本地 bob 真渲染出图。

## 来源与 GLB 不进仓

- 预览图来源：bob 真渲染（`build/bob eval --fast`，工程自身相机/分辨率，
  动画取第 0 帧），日志在 `logs/<example>.png.log` 可核。
- 场景 GLB 导出物**不进仓**（约 69 MB，生成产物不提交）；需要 three.js
  交互画廊时在本地用 `tools/preview/` 脚本重新生成到 `preview/*.glb`，
  生成后刷新 `index.html` 即可，GLB 本身不要提交。

## 新规：每例完成必须同步预览图

**每个示例完成（新增或改动到可验收）时，必须生成同款 bob 预览图放入
`preview/png/<example>.png`，并更新画廊后一起提交**，不许只交代码不交图：

```sh
tools/preview/render_png.sh <example>   # bob 渲染 -> preview/png/<example>.png
tools/preview/gen_gallery.sh            # 从 preview/png 重建 gallery.html
# 新示例还要先把名字加进 preview/examples_list.txt；
# 本地生成了 GLB 时再跑 tools/preview/gen_index.sh 重建 index.html
```

- 同款口径：bob `--fast`、工程自身相机与分辨率、动画第 0 帧，与现有
  287 张一致；不要用外部渲染、截图或占位图冒充。
- 出不了图的（缺外部数据、抽取不确定等）要在本文件「未出图」一节如实
  登记原因，画廊里标 failed，不要留空冒充完成。
- 改动已有示例导致画面变化时，同样重渲该例预览图并更新画廊。

## 本地登记（main.rt 完成例）

|---|---|---|
| [parenting](../examples/parenting/) | ![parenting](parenting.png) | verify ok (2 parts, 1 lights) |
| [pan_camera_controller](../examples/pan_camera_controller/) | ![pan_camera_controller](pan_camera_controller.png) | verify ok (7 parts, 1 lights) |
| [pan_orbit_camera_cad](../examples/pan_orbit_camera_cad/) | ![pan_orbit_camera_cad](pan_orbit_camera_cad.png) | verify ok (10 parts, 2 lights) |
| [picking_simple_picking](../examples/picking_simple_picking/) | ![picking_simple_picking](picking_simple_picking.png) | verify ok (7 parts, 1 lights) |
| [rotate_environment_map](../examples/rotate_environment_map/) | ![rotate_environment_map](rotate_environment_map.png) | verify ok (11 parts, 2 lights) |
| [reflection_probes](../examples/reflection_probes/) | ![reflection_probes](reflection_probes.png) | verify ok (5 parts, 2 lights) |
| [render_to_texture](../examples/render_to_texture/) | ![render_to_texture](render_to_texture.png) | verify ok (13 parts, 1 lights) |
| [asset_web_asset](../examples/asset_web_asset/) | ![asset_web_asset](asset_web_asset.png) | verify ok (4 parts, 2 lights) |
| [blend_graph](../examples/blend_graph/) | ![blend_graph](blend_graph.png) | verify ok (18 parts, 2 lights) |
| [3d_viewport_to_world](../examples/3d_viewport_to_world/) | ![3d_viewport_to_world](png/3d_viewport_to_world.png) | 本地 bob 单帧真渲染 verify ok；150 帧视频 verify 交 Action |
| [part_transforms](../examples/part_transforms/) | ![part_transforms](png/part_transforms.png) | 本地 bob 单帧真渲染 verify ok；150 帧视频 verify 交 Action |
| [human_white](../examples/human_white/) | ![human_white](png/human_white.png) | 整身白模单皮，本地 bob 单帧真渲染 verify ok；Action 无 MPFB 数据 |
| [human_skin](../examples/human_skin/) | ![human_skin](human_skin.png) | A/B 单皮+面部 morph+皮肤纹理，本地 bob 真渲染 854x480 verify ok（3 parts, 2 lights, 双体 watertight）；Action 无 MPFB 数据，150 帧 verify 待数据供给 |
