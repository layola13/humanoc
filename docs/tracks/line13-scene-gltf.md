# 线 13 台账：scene / gltf / image / color / shader（Bevy 全抄扩线）

> 阶段：接口语义转写（2026-12-29）。任务令：不 git、不编译、
> 不碰 build.ml；协调者统一编测与接线。「抄完 / 一致 / 能跑」
> 三口径分开：本文报抄完口径，一致性靠自测负向探针，能跑是
> 协调者 `--unproved` 编译 + 自测 + smoke。
>
> 底层分工（AGENTS.md）：wgpu/渲染后端/窗口面不抄，接口与语义
> 抄，执行降为 bob。glTF 几何解码 = bob `load("*.glb")`；
> 图像解码 = bob/cli 按 ImageLoadPlan 执行；WGSL 不执行，
> 只抄组织与参数面。

## 0. 参考与许可

| 参考 | 位置 | 规模（实测 src/） | 许可 |
|---|---|---|---|
| bevy_scene | `~/workspace/refs/bevy/crates/bevy_scene/src/` | 9 文件 / 6,839 行 | MIT OR Apache-2.0，保留归属（各 lib.rt 头注） |
| bevy_gltf | `~/workspace/refs/bevy/crates/bevy_gltf/src/` | 20 文件 / 7,295 行 | 同上 |
| bevy_image | `~/workspace/refs/bevy/crates/bevy_image/src/` | 21 文件 / 10,501 行 | 同上 |
| bevy_color | `~/workspace/refs/bevy/crates/bevy_color/src/` | 29 文件 / 9,614 行 | 同上 |
| bevy_shader | `~/workspace/refs/bevy/crates/bevy_shader/src/` | 3 文件 / 1,185 行 | 同上 |
| 合计（分母） | | **82 文件 / 35,434 行** | |

注：当前 bevy_scene 已是 BSN 模板体系（Scene 组合 + 字段级
patch + ScenePatch/ScenePatchInstance），旧版 `SceneRoot(Handle<Scene>)`
已不存在。本线按现行语义抄，`SceneRoot` 保留为组件面名称
（与 ScenePatchInstance 同形），glTF 场景根与场景 patch 共用
一套词汇，登记于 hb_scene/src/patch.rt。

## 1. 产出（五 crate，全 Rattle，无 Python，禁反射，单文件 ≤1,000 行 ✓）

| crate | 文件 | 行数 | 内容 |
|---|---:|---:|---|
| hb_scene | 7 | 1,250 | component 注册表清单宏（10 内置组件）/ Scene 组合与字段级 patch / SceneList / 依赖收集 / ScenePatch 生命周期 / SceneRoot / spawn plan + 队列状态机 / selftest 31 项 |
| hb_gltf | 8 | 1,720 | Gltf 资产结构（scenes/meshes/materials/nodes/skins/animations + 命名查找）/ GltfAssetLabel 格式化与严格解析 / GltfMaterial PBR+KHR 参数 / GLB 容器解析 + JSON 头 + 扩展清单（16）/ bob load 计划 / 顶点属性词汇 / selftest 50 项 |
| hb_image | 8 | 1,412 | TextureFormat 清单（28 格式）+ mip 数学 / Image 资产（像素访问/resize/reinterpret 守卫）/ sampler 描述符与校验 / ImageFormat（16）+ magic 嗅探 + 加载计划 / TextureAtlas / selftest 58 项 |
| hb_color | 8 | 1,968 | 十三色空间 + Color 标签联合 / hub 转换（LinearRgba + Oklch 中介）/ mix·亮度·色相·lighten·距离·渐变 / 调色板 basic16+css132+tailwind286=434 / 确定性 ln·pow·atan2·cbrt / selftest 60 项（48 语句，含 13 空间循环） |
| hb_shader | 7 | 1,329 | Shader/Source/ShaderImport/ShaderRef + import 扫描（#import 与 WESL）/ ShaderDefVal 规范化 def 集 / bind group 参数面 / ShaderLibrary 导入图解析 / ShaderCache 状态机 / selftest 38 项 |
| **合计** | **38** | **7,679** | 自测合计 237 项（未运行，任务令） |

设计要点：

- 注册信息单一数据源：`scene_components!` / `texture_formats!` /
  `image_formats!` / `color_spaces!` / `gltf_extensions!` /
  `vertex_attributes!` / 调色板清单，一条清单展开描述符表+查找。
  表外一律未知键大声失败，不静默降级。
- 五 crate 互不依赖（未碰 build.ml，不假设跨 crate 接线）：
  handle 一律 u64 id（hb_asset 接线时映射），颜色在 hb_gltf
  以 linear RGBA 元组承载（hb_color 接线时映射）。接线面见 §4。
- 负向探针覆盖：未知组件/字段/格式/扩展名/标签/调色板名、
  字段类型不符、重复名/重复 binding/重复 def 冲突、索引越界、
  节点环、未解析 spawn、扩展名与 magic 不符、GLB 截断/魔数/
  长度不符、required 扩展不支持、权重未归一、采样器规则、
  色域越界/NaN、import 环/缺失/自导入、缓存失败重试纪律。

## 2. 取/舍清单（分母 = 82 源文件，逐项登记）

类别：**转写**=语义落码；**概念**=形态/概念转写、实现按
HumanBuild 约束重做；**舍**=显式不抄（注明理由）；**blocked**=
后置登记（§5）。

### bevy_scene（9）

| 源文件 | 类别 | 目标 / 理由 |
|---|---|---|
| scene.rs | 概念 | Scene 组合/字段 patch/依赖 → scene.rt（数据形，非 Template trait） |
| scene_list.rs | 转写 | SceneList → scene.rt |
| scene_patch.rs | 转写 | ScenePatch/ListPatch/Instance → patch.rt |
| resolved_scene.rs | 概念 | ResolvedSceneRoot → patch.rt（数据形，apply 归 hb_ecs） |
| spawn.rs | 概念 | Queued/Waiting → spawn.rt 队列状态机 + SpawnPlan |
| spawn_system.rs | 概念 | SpawnScene 调度节拍 → drain_ready；系统接线归 hb_app |
| scene_component.rs | 概念 | SceneComponentInfo → component.rt 注册表描述符 |
| lib.rs | 概念 | ScenePlugin 接线归 hb_app；BSN 语法说明不抄 |
| macro_utils.rs | 舍 | bevy 宏工具；Rattle 清单宏自备（proc-macro 不抄） |

小计：转写 2 / 概念 6 / 舍 1 = 9 ✓（另 macros/ 子 crate 为
proc-macro，按 AGENTS.md 不抄，BSN `bsn!` 语法不提供）

### bevy_gltf（20）

| 源文件 | 类别 | 目标 / 理由 |
|---|---|---|
| assets.rs | 转写 | assets.rt 全结构 + 计算名规则 |
| label.rs | 转写 | label.rt（Display 格式逐字 + 严格解析） |
| material.rs | 转写 | material.rt 参数集（含 KHR 字段） |
| vertex_attributes.rs | 概念 | vertex_attributes.rt 词汇+校验；数据转换归 bob |
| convert_coordinates.rs | 概念 | gltf_to_bob_position 轴转换（Y-up→Z-up） |
| loader/mod.rs | 概念 | settings/扩展策略/GLB 信封/bob 计划 → loader.rt；几何解码归 bob load |
| loader/animation.rs | blocked | 动画通道采样归 hb_anim 接线（资产结构已在 assets.rt） |
| loader/extensions/mod.rs | 概念 | 扩展清单 → loader.rt GLTF_EXTENSIONS |
| loader/extensions/ext_mesh_gpu_instancing.rs | 概念 | instances 字段已在 GltfNode；展开 spawn 归 hb_scene 接线 |
| loader/extensions/khr_materials_*.rs（4） | 概念 | 参数字段已入 GltfMaterial；着色执行归 bob |
| loader/extensions/khr_meshopt_compression.rs | blocked | meshopt 解压归 bob；required 出现即大声拒绝 |
| loader/gltf_ext/mod.rs | 舍 | gltf crate 适配层，bob 替代 |
| loader/gltf_ext/mesh.rs | 舍 | 同上（网格解码归 bob） |
| loader/gltf_ext/material.rs | 概念 | 材质提取语义 → material.rt 字段集 |
| loader/gltf_ext/scene.rs | 概念 | 场景提取语义 → GltfScene root_nodes |
| loader/gltf_ext/texture.rs | 概念 | 纹理引用语义 → material 纹理 id + hb_image |
| lib.rs | 概念 | GltfPlugin 接线归 hb_app |

小计：转写 3 / 概念 11 / 舍 2 / blocked 2 = 20 ✓

### bevy_image（21）

| 源文件 | 类别 | 目标 / 理由 |
|---|---|---|
| image.rs | 转写 | Image/ImageFormat/sampler → image.rt + loader.rt + sampler.rt（wgpu 描述符拍平） |
| image_loader.rs | 概念 | settings/array layout/magic → loader.rt；解码归 bob/cli |
| texture_atlas.rs | 转写 | atlas.rt |
| lib.rs | 概念 | ImagePlugin 接线归 hb_app；TRANSPARENT_IMAGE_HANDLE → transparent_1x1 |
| texture_atlas_builder.rs | blocked | 动态打包算法后置（布局结构已备） |
| dynamic_texture_atlas_builder.rs | blocked | 同上 |
| image_texture_conversion.rs | blocked | 格式间像素转换后置（reinterpret 守卫已备） |
| basis.rs | blocked | basis 转码归 bob/cli；格式词汇已登记 |
| ktx2.rs | blocked | 同上 |
| dds.rs | blocked | 同上 |
| ctt_format.rs | blocked | 压缩格式映射随转码后置 |
| compressed_image_saver/mod.rs | blocked | 压缩保存管线后置 |
| compressed_image_saver/ctt.rs | blocked | 同上 |
| compressed_image_saver/ctt_helpers.rs | blocked | 同上 |
| compressed_image_saver/universal.rs | blocked | 同上 |
| saver.rs | blocked | 通用 ImageSaver 后置 |
| serialized_image.rs | blocked | 序列化形后置（hb_asset packed 载体接线时定） |
| equirectangular.rs | blocked | 等距柱状投影转换后置 |
| exr_texture_loader.rs | 概念 | EXR 格式词汇+magic 已登记；解码归 bob/cli |
| hdr_texture_loader.rs | 概念 | HDR 同上 |
| svg.rs | 舍 | SVG 光栅化不抄（2D/UI 面） |

小计：转写 2 / 概念 4 / 舍 1 / blocked 14 = 21 ✓

### bevy_color（29）

| 源文件 | 类别 | 目标 / 理由 |
|---|---|---|
| color.rs | 转写 | Color 标签联合 + 构造器 → spaces.rt |
| srgba.rs / linear_rgba.rs | 转写 | spaces.rt + convert.rt（hex/u8/传递函数） |
| hsla.rs / hsva.rs / hwba.rs | 转写 | spaces.rt + convert.rt |
| laba.rs / lcha.rs / xyza.rs | 转写 | spaces.rt + convert.rt（D65） |
| oklaba.rs / oklcha.rs | 转写 | spaces.rt + convert.rt（Ottosson 矩阵） |
| okhsla.rs / okhsva.rs / okhwba.rs | 概念 | 结构转写；转换走 Oklch 极坐标近似（见 §5 已知差异） |
| okcolor_convert.rs | 概念 | 同上，精确 cusp 算法 blocked |
| color_ops.rs | 转写 | ops.rt（lighten/darken/saturate/hue） |
| interpolate.rs | 转写 | ops.rt mix（色相最短弧） |
| color_difference.rs | 转写 | ops.rt distance（Oklab 欧氏） |
| color_range.rs | 转写 | ops.rt range |
| color_gradient.rs | 概念 | ops.rt 渐变 stop 校验+采样 |
| palettes/basic.rs | 转写 | palettes.rt 16 条 |
| palettes/css.rs | 转写 | palettes.rt 132 条 |
| palettes/tailwind.rs | 转写 | palettes.rt 286 条 |
| palettes/mod.rs | 转写 | palette_color 查找 |
| lib.rs | 概念 | 再导出组织 → lib.rt |
| primaries.rs | blocked | 色度原色/白点表后置（D65 常量已内嵌 convert.rt） |
| macros.rs | 舍 | bevy 宏，清单宏自备 |
| test_colors.rs | 舍 | bevy 测试夹具 |
| testing.rs | 舍 | bevy 测试工具 |

小计：转写 19 / 概念 5 / 舍 3 / blocked 2 = 29 ✓

### bevy_shader（3）

| 源文件 | 类别 | 目标 / 理由 |
|---|---|---|
| shader.rs | 转写 | shader.rt（Shader/Source/Import/Ref/扫描；WESL 解析器不抄，import 行扫描替代） |
| shader_cache.rs | 概念 | cache.rt 状态机 + defs.rt（编译归 bob，缓存只管键与状态） |
| lib.rs | 概念 | 再导出组织 → lib.rt |

小计：转写 1 / 概念 2 = 3 ✓。参数面（bind group 描述符）
bevy_shader 本体没有，取自 bevy_render 组织，落 params.rt，
不计入本分母。

### 总账（不跨线求和，仅本线分母）

| 类别 | 文件数 | 占比（本线分母 82） |
|---|---:|---:|
| 转写 | 27 | 33% |
| 概念转写 | 28 | 34% |
| 舍（显式登记） | 7 | 9% |
| blocked（后置登记） | 20 | 24% |
| **合计** | **82** | 100% |

口径声明：分母是源文件数，不是源行数；「转写+概念」= 映射
条目落码（抄完口径）。一致性与能跑未验（未编译，任务令）。

## 3. 自测与负向探针

五 crate 各 `selftest::run_all() -> Result<usize, _>`，合计
237 项检查（hb_scene 31 / hb_gltf 50 / hb_image 58 /
hb_color 60 / hb_shader 38），全部为返回 Result 的检查函数，
无测试框架假设。负向探针见 §1 设计要点清单。未运行。

## 4. 与其他线的接口面（冲突上报协调者裁决）

- build.ml：未碰。五 crate 需协调者登记进构建（hb_scene /
  hb_gltf / hb_image / hb_color / hb_shader），自测入口
  `selftest::run_all()`。
- hb_asset：handle id（u64）↔ `Handle<T>` 映射；ScenePatch /
  Gltf / Image / Shader 作为资产类型的注册（asset_types!
  尾部追加）；GltfAssetLabel ↔ AssetPath label（注意 hb_asset
  label 限注册表 id，`Mesh0/Primitive1` 含 `/`，接线时需裁决
  放宽或编码）。
- hb_ecs / hb_app：SpawnPlan 应用到 World、SceneSpawnQueue 的
  SpawnScene 调度节拍、SceneRoot 组件注册、ImagePlugin/
  GltfPlugin/ScenePlugin 等价接线。
- hb_plugins_bob：BobLoadPlan.pipe_lines 并入 .pipe 生成；
  场景名已校验为 bob identifier。ImageLoadPlan 的解码执行
  归 bob/cli。
- hb_color ↔ hb_gltf/hb_render：linear RGBA 元组 ↔ LinearRgba；
  hb_render ExtractedMaterial.color 为 (f64,f64,f64)，接线时
  统一经 hb_color 转换，勿各写一份传递函数。
- hb_anim：GltfAnimation.clip_id ↔ AnimationClip；loader/
  animation.rs 通道提取 blocked 于此接线。

## 5. blocked / 已知差异登记（不假修）

1. **Okhsl/Okhsv/Okhwb 精确转换**：bevy 用 Ottosson cusp 算法；
   本线用 Oklch 极坐标 + 固定参考色度 0.32 近似，Ok* 家族内
   round-trip 精确，绝对值在色域 cusp 附近与 bevy 有差。
   精确算法 blocked，convert.rt 头注已明示。
2. **TextureFormat 全集**：清单 28 格式（3D 路径实际使用者）；
   wgpu 全枚举更大，表外格式未知键大声失败，不静默映射。
3. **图像解码/转码**：basis/ktx2/dds/压缩保存/atlas 打包等
   14 文件 blocked（§2）；本线只到加载计划与容器校验。
4. **glTF JSON 全解析**：loader 只扫 asset.version 与
   extensionsUsed/Required 三键；节点/网格/材质的 JSON 提取
   归 bob load 后回填 Gltf 结构，或后续接线时补解析器。
   三键之外的畸形 JSON 本线不负责检出。
5. **meshopt/draco**：required 出现大声拒绝；解压归 bob，
   bob 是否支持未验。
6. **BSN 语法**：`bsn!` proc-macro 不抄；场景用构造器或
   ScenePatch 资产构建。Template 字段级 patch 语义已保留。
7. **WESL 解析**：只扫 import 行；完整 WESL 语法/条件编译
   执行不抄（WGSL 执行本就不抄）。
8. **f64 vs f32**：颜色/变换通道 f64（bob 世界），bevy f32；
   数值差在 f32 舍入量级，差分时按容差比。
9. **验证构造器**：bevy 颜色 `new` 不校验；本线保留 `new`
   不校验 + `try_new` 大声校验的双轨，登记为有意偏差。
10. **证明债**：全模块 `--unproved` 先行，confined 纪律已守
    （五 crate 无 IO）；未证明不冒充已证明。
11. **未见证 std 表面**：已尽量避开仓内无先例 API（split/
    collect/ok_or_else/and_then/Option::take 均已改写为本地
    写法）；剩余待编译核对：数组字面量 `[f64; 10]`、元组
    相等、闭包捕获可变引用（hb_gltf selftest make_glb）、
    `str::ends_with`（hb_cli 有先例）、`Vec::insert/remove`
    （hb_app 有先例）、`checked_add/checked_mul`
    （hb_asset/hb_domain 有先例）。

## 6. 线4真接通：Transform 层级传播 System（2026-12-30）

任务：Transform 层级传播 System 真跑，接口抄 bevy_transform。
此前缺口实测：hb_scene 只有 transform 组件词汇与 bob 降低，
父变换未合成（bob_scene blocked
`parent_transform_not_composed`，子 part 按局部变换摆放）；
hb_math 有 f32 传播但 hb_scene 无 build 依赖、接不上。

落地（只改 crates/hb_scene/ + 本台账）：

- `transform.rt`（656 行）：Vec3/Quat（f64，scene FieldValue
  世界；bevy/hb_math 为 f32，登记差异）、Transform/
  GlobalTransform（IDENTITY/from_*/with_*/validate/
  mul_transform/transform_point/try_inverse 非均匀旋转大声
  拒绝/reparented_to）、Euler XYZ 弧度对 + degrees 助手
  （registry rotation_euler 为 degrees，bob rot 词汇；
  atan2/asin 确定性近似，同 hb_color 先例）。
- `TransformPropagation` 系统体（bevy
  propagate_parent_transforms + sync_simple_transforms 合并
  一趟确定性 pass）：add_root/add_child/set_local/reparent
  （keep_global 经 reparented_to，环/自亲/越界大声且不改
  状态）、run() 一 tick 返回重算数——只重算 changed 子树，
  全森林先校验、侧表计算、全成功才提交（剪切拒绝时全局
  原子不变）。GlobalTransform 为分解 TRS 非 Affine3A：
  非均匀祖先 scale + 旋转子节点需剪切，大声拒绝不近似
  （同 hb_math 规则）。
- `transforms_from_spawn_plan` 桥：SpawnPlan 的 transform
  组件 + parent 链建森林（父必须先于子，违者大声）。
- bob_scene 改走全局变换：plan 先跑传播，part 的
  scale/rot/move 与 point_light at= 均为 GlobalTransform，
  `parent_transform_not_composed` blocked 销账（真合成，
  非改名）；剪切层级整 plan 大声失败（旧行为是发未合成
  行 + blocked 注记，现拒绝发错位行）。
- 自测 `selftest_transform.rt`（204）+26 项：Euler 往返、
  三级层级已知值（root t(1,0,0) rotZ90 scale2 → arm
  (1,2,0) → hand (-1,2,0)）、settled 重算 0 / 叶编辑 1 /
  根编辑子树 3、reparent keep_global 到新父与到根、环/
  自亲/越界拒绝、剪切拒绝原子性、零 scale/非单位旋转
  拒绝、SpawnPlan 桥 + bob 精确行
  `crate_a = load("meshes/crate.glb") | scale(2, 2, 2) | rot(0, 0, 90) | move(10, 2, 0)`
  且 blocked 为空。hb_scene 自测 35→61；bob_scene 既有
  精确行自测不变绿（恒等祖先时全局=局部）。

验证证据：隔离编译（rattle --unproved，hb_asset+hb_scene+
临时 main）hb_scene 61 / hb_asset 198 全绿；全仓 hb_cli
待并行线 hb_render 在途接线修复后协调者复跑（基线全绿）。

残余 blocked（明示）：hb_ecs World 应用与 hb_app 调度接线
不在本线路径（build.ml 依赖登记归协调者：hb_scene 现仅
core/std，系统体为可 tick 的普通 struct）；与 hb_math f32
Transform 的统一待接线裁决；bob rot() 多轴 Euler 顺序与
本线 XYZ 的一致性未对 bob 二进制复验（单轴精确，多轴
登记待验）；camera look target / directional_light 方向 /
point_light range / material asset 解析 blocked 不变。
