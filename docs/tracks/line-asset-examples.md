# 线3 asset examples 台账

> 源：`~/workspace/refs/bevy/examples/asset/`（18 个 .rs +
> `processing/asset_processing.rs` = 19 例，MIT/Apache-2.0，保留归属）。
> 形态：`examples/asset_<name>/`（gen.ml + `<name>.humanoc`），
> 部件 GLB（tools/glb.ml），纹理为 gen.ml 生成的 PNG 替身图
> （上游美术资产不复制），经 `texture=` 真采样；生成物
> .glb/.png 不进仓（.gitignore 已覆盖），render 时 gen.ml 自动重生。
> 验收命令（逐例）：
> `ocaml tools/humanoc.ml render --project examples/asset_<name>/<name>.humanoc --out build/examples/asset_<name> --fast --size 854x480 --frames 150 --fps 30 --render <name>.gif`
> （verify ok = 驱动内 verify-check 通过且 gif 落盘）。
> 通用 blocked：AssetServer 异步加载/事件/热重载/自定义
> loader·reader·saver·processor/embedded·extra·web source/
> sampler 设置等运行时资产管线 bob 无对应面，一律登记不假装；
> 离线对应物是 gen.ml 在 render 前生成部件/纹理、驱动 staging
> 后 bob `load()`/`mat(texture=)` 真驱动。2D sprite 场景按
> 3D 部件/材质/纹理语义可视化；UI/输入不抄。

| 例 | 上游语义 | humanoc 3D 形态 | blocked / 近似 | verify |
|---|---|---|---|---|
| alter_mesh | 左右 cube/sphere glTF，空格换右形、改左 mesh 顶点 ×2 缩放切换 | 左大绿 cube（×2 态）+ 右绿 sphere，srgb(0.6,0.8,0.6)，点光/相机按上游换轴 | 运行时顶点编辑/按键换形/事件/UI 文本无面；glTF 文件以生成 GLB 替 | verify ok |
| alter_sprite | 左右 bird sprite，空格换右图、改左纹理像素 | **2D 排除登记**（Sprite/Camera2d），不建工程 | UI/2D 排除表 | — |
| asset_decompression | Gzip 压缩图经自定义 loader 解压后 sprite 显示 | 橙 archive 块+绑带 → icon 纹理面板 | GzAssetLoader/异步解压无面；gen.ml 离线生成图 | verify ok |
| asset_loading | AssetServer 加载 torus/cube/sphere glTF + load_folder，共享材质 srgb(0.8,0.7,0.6) | 三形 GLB 部件 x=-3/0/+3，点光/相机按上游 | 异步加载/LoadedFolder/事件/去重无面；bob load() 为可见终态 | verify ok |
| asset_saving | 画图 app，F5 经 AssetSaver 存图（无 subassets），9 色 tailwind 调色板 | 画布面板（生成笔触纹理）+ 9 色 palette 块行 | 指针绘制/UI/F5/运行时 saver 无面；gen.ml 为离线 saver 对应物 | verify ok |
| asset_saving_with_subassets | ManyBoxes 场景存/读含 subassets，每 box 100px 彩色 sprite | 场景 slab 上 5 彩色 box，各带白色 subasset 小 cube | 点击放置/拖拽/色相旋转/SavedAssetBuilder 标签/F5 往返无面 | verify ok |
| asset_settings | 同图三载：默认 / .meta Nearest / with_settings Nearest，160×120 | 三纹理面板，Nearest 两幅用更块状生成像素图显过滤差 | .meta/loader settings/sampler 无面（bob texture= 无过滤钮）；差异烘进生成图不假装 sampler | verify ok |
| compressed_image_saver | 沙纹 ico sphere r=1 + 白 Circle r=4 地面，CompressedImageSaver 压缩+mipmap | 沙纹理 sphere（texture=+roughness）+ 地面 disc + teal 压缩块/mip 栈 | KTX2/BC 压缩、mipmap、ORM/法线/深度图、env map 无面；boxed 映射非 UV | verify ok |
| custom_asset | RON 自定义数据资产 simple_data.ron#Typed（text+颜色）驱动文本 | 绿色文本行纹理面板 + 资产色 emissive sphere，色值取 RON 原值 | RonLoader/Reflect 注册（禁反射）/事件更新/热重载无面；值烘进 gen.ml | verify ok |
| custom_asset_loader | 自定义 loader 读 .custom，asset.custom 值 42 | loader 箱+槽 → "42" 数字纹理面板 | 异步 AssetLoader/扩展名注册/轮询无面；gen.ml 为离线 loader 对应物 | verify ok |
| custom_asset_reader | 自定义 AssetReader 包裹默认 reader 读 icon sprite | icon 面板 + teal reader 框 + 背后 source slab | AssetReader/source 注册/字节流 IO 无面；图生成后 staging 真采样 | verify ok |
| embedded_asset | embedded_asset! 把 pixel_light 图嵌进二进制，embedded:// 加载 | 亮像素面板装在深色 binary slab 上 + 金 chip 标记 | embedded source/编译期嵌入无面；gen.ml 生成+staging 为最近对应物 | verify ok |
| extra_source | 注册额外 asset source "example_files" 并从中加载 sprite | 左默认源暗像素面板（灰 slab）vs 右额外源亮像素面板（teal slab） | source 注册/前缀路径无面；两图生成后真采样 | verify ok |
| generated_assets | 运行时生成：add_async Cone(1,2) + 预留 handle insert Torus(0.8,1.2)，默认白材质 | 白 cone x=-2 + 白 torus 环 x=+2，方向光/相机按上游 | add_async/预留 handle/延迟可用无面；gen.ml render 时生成为对应物；torus 50° 倾斜近似为平环（无部件旋转面） | verify ok |
| hot_asset_reloading | file_watcher 热重载 torus glTF 场景 | 橙 torus（重载后）+ 半透灰 ghost（旧版）+ 源文件 slab | watcher/原地替换无面；静态可视化不冒充 live reload | verify ok |
| multi_asset_sync | wait_for_asset 等 5 个模型，plane 红→绿表示加载完成 | 绿 plane + 5 形替身（球/双蛋糕圆柱/钢盔球/torus）一排 | 异步等待/状态机/Loading 文本/巨 plane 无面；上游 glTF 不复制，实例网格减为一排五件 | verify ok |
| repeated_texture | 三 cube 边框纹理：默认 clamp / repeat+uv(2,3) / 默认+uv(2,3) | 三 cube 同 border 纹理，tscale 小/大/中表重复/单幅/缩放 | sampler 地址模式/UV transform 无面；boxed 映射以 tscale 表重复，真 clamp 不可用不假装 | verify ok |
| web_asset | https source 从网络加载 bird 图 sprite | globe 球（生成海陆纹理）→ 下载图面板 + 跳点标记球 | HTTPS 拉取/web source/缓存无面且 render 不联网；图为生成替身 | verify ok |
| asset_processing | processor：CoolText a 依赖 b/c + embedded e，loader+transformer+saver 出 plain Text（类型变化） | a/b/c/e 节点 box+连接条 → processed 文本行纹理面板 | LoadTransformAndSave/processed 模式/imported_assets/变更重处理无面；gen.ml 为离线 processing 对应物 | verify ok |

## 计数

- 上游 19 例：建成 18（3D 语义可视化），2D 排除登记 1（alter_sprite）。
- 每例 gen.ml ≤1000 行（约 390 行），无 .py、无 OBJ、bob 零改动、
  未改共享代码；character_id 201–218。

## 验证记录（2026-12-30）

- 18 例逐例真跑上列验收命令，全部 `verify ok` + `render ok`，
  gif 落 `build/examples/asset_<name>/<name>.gif`
  （854×480、150 帧、30fps，1.7–4.1 MB）。
  asset_settings 一例的 verify 文本因 VM 重启/进程回收丢失，
  但 gif 只在 verify-check 通过后落盘（驱动流水线顺序），
  以 gif 存在为据登记 verify ok。
- compressed_image_saver 首跑被 bob fail-closed 警告拦下
  （部件间隙 ≤0.02 almost touch），抬高 sphere/压缩栈间隙后
  重跑 verify ok（5 parts, 2 lights）；同类间隙一并审计修正
  custom_asset_reader 框条、custom_asset_loader 槽、
  multi_asset_sync 蛋糕底面。
- 抽帧目检：asset_loading（三形）、repeated_texture
  （左重复/中单幅/右缩放边框差异可见）、asset_settings
  （默认细像素 vs Nearest 块状差异可见）。
- `git add -n` 核对：本线待提交恰 37 文件
  （18×(gen.ml+.humanoc) + 本台账），生成 .glb/.png 全被忽略。
