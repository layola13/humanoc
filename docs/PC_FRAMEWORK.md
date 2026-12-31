# PC_FRAMEWORK — PlayCanvas framework 组织层（线5）

2026-12-31，分支 `playcanvas`。对象：playcanvas/engine（MIT）
`src/framework/{application,app-base,entity}.js`、
`src/framework/components/{component,system,registry}.js`、
`src/scene/graph-node.js`（本地参考 `~/workspace/refs/playcanvas`）。
语义重实现，非 JS 文本照抄；归属声明在 crate `lib.rt` 与本文。

落点：`crates/hb_pc_framework/`（Rattle，`--unproved`，无 Python、
无反射、单文件 ≤1000 行）。只改本 crate 与本文；已由协调者
接线 `tools/build.ml` / `hb_cli` 自测面。

## 与现有 ECS 的对齐（不重复造）

| PlayCanvas | 本实现 | 真相所在 |
|---|---|---|
| `Application` / `AppBase` | `PcApp`（`app.rt`） | 内含一个 `hb_app::HumanApp`；`with_systems_on/new_on` 建在调用方 HumanApp 上共享其 World（线4），`adopt_entity` 收编 World 既有实体 |
| `app.root` Entity | `PcApp::root()`，名 `Untitled`，建时 enabled-in-hierarchy | hb_ecs World spawn |
| `Entity`（GraphNode 子类，带数据） | hb_ecs `Entity` 纯 ID + `PcEntityRecord` 元数据侧表 | ID 在 ECS；name/guid/tags/自 enabled/组件 enabled 在侧表 |
| `entity.c[type]` 组件存在性 | hb_ecs World presence（kind 的 ecs id） | **World 是唯一真相**，侧表只存 enabled 标志 + 插入序 |
| `ComponentSystem.store[guid]` | 全部 23 kind typed 行在 `PcComponentDataStore`（entity 键，`data_store.rt`） | 本 crate（二十三 kind） |
| `ComponentSystemRegistry`（`app.systems`） | `PcSystemRegistry`，注册序 = dispatch 序 | 本 crate |
| 系统订阅 app 事件（构造器 `app.on`） | `PcSystem` 钩子 fn 指针（无捕获、无 trait object） | 本 crate；钩子收 `&mut HumanApp` |
| `app._entityIndex` guid 索引 | records 扫描 + `get_entity_from_index` | 本 crate |
| 层级 parent/children | hb_ecs World `set_parent/children` | World |
| `GraphNode.enabled` | 计算式：自标志 ∧ 祖先全开 ∧ 链达 root | 不缓存 `_enabledInHierarchy` |
| `AppBase.start/update` 阶段序 | `PcApp::start/update(dt_seconds)` 直驱 | 本 crate；不连带跑 hb_app schedule（防双跑） |

组件 kind 清单是 X-macro 单一数据源（`component_kind.rt` 的
`pc_component_kinds!`）：23 种，行序 = `Application.
addComponentSystems` 注册序逐字（rigidbody … gsplat，含 zone；
上游 `Entity` 无 `zone` 字段只是 JS 属性快捷方式缺失，
`addComponent('zone')` 仍有效）。每 kind 占 hb_ecs component id
**2000 段**（2000–2022，行序对应），在共享 registry 注册名
`pc.<name>`（如 `pc.camera`），owner `hb_pc_framework`，避免与
Bevy 侧组件名撞名。id 一经发布不重排、不复用——2000 段占用
请协调者确认登记。

`Component.order` 抄入清单：默认 0，`rigidbody = -1`
（rigid-body/component.js），enable/disable 通知按 order 升序、
同序保持插入序（上游 `_getSortedComponents` 稳定排序等价）。

## 抄入的语义面

- **注册**：`PcApp::new()` = Application 默认 23 系统（bare，
  无钩子）；`with_systems(&[...])` = AppBase.init 显式
  componentSystems 列表。重复注册、移除未注册系统上游 throw，
  这里同面大声 `PcError`。`add_system` / `set_system_hooks` /
  `remove_system` 仅 start 前（上游系统在构造器订阅）。
- **addComponent**：字符串面 `add_component_by_name("camera", enabled)`
  与 kind 面并存。顺序抄 `system.js`：presence 入 World →
  enabled 标志 → `enabled && entity.enabled` 时 onEnable →
  system `add` 事件/钩子。data 只取框架片 `data.enabled`；
  全部 23 kind 的 typed 行默认创建后经 `set_*_data` 填
  （见各深化节）。
- **removeComponent**：beforeremove（仍存在时）→ presence 删除
  → remove。**不发 onDisable**（上游如此；destroy 才先 disable）。
- **Component.enabled setter**：仅变化时、且 entity 有效
  enabled 时发 onEnable/onDisable（`onSetEnabled`）。
- **enable 波次**：`set_enabled` 同值 no-op；变化时子树
  preorder、只穿过自 enabled 的子节点；每 entity 内 enabled
  组件按 order 通知；波后所有翻转 entity 的全部组件
  `onPostStateChange`（entity.js enable-list 形态）。
  detached entity 有效 enabled = false（上游
  `_enabledInHierarchy` 初值 false 同义）；插入启用链时波次
  触发。`add_child` 自动 reparent；自挂/成环大声失败且层级
  不变（hb_ecs `set_parent`）。
- **find**：`find_component(s)`（子树 preorder 含自身）、
  `find_by_name`、`find_by_tags`（全标签命中）、`find_by_path`、
  `find_by_guid`（限子树，上游同义）、`get_entity_from_index`
  （全局）、`path()`（root 以下名字 `/` 连接）。
- **clone**：递归、fresh guid、name/tags/自 enabled/组件及
  enabled 标志复制、返回 detached；`add` 钩子发、onEnable
  不发（未入层级，上游同义）。
- **destroy_entity**：组件逐个 disable（插入序）→ 逐个
  remove → detach → 子节点逆序 destroy（GraphNode pop 序）→
  `destroy` 事件 → 删 record + World despawn。guid 索引随之
  清理。root 拒绝经此路销毁，用 `PcApp::destroy()`。
- **start**：仅一次；序抄 AppBase.start：frame=0 → `start` →
  systems initialize → `initialize` → postInitialize →
  postPostInitialize → `postinitialize`。无 rAF：调用方直驱
  `update(dt)`（上游 Node 无帧循环时同形态）。
- **update(dt 秒)**：frame 先自增 → systems `update` →
  `animationUpdate` → `postUpdate` → app `update` 事件 →
  inputUpdate 槽位（本层无设备，事件留痕保序可审计）。
  钩子按 registry 注册序 dispatch，确定性串行。
- **事件日志**：上游 EventHandler fire 在此为钩子交付 +
  `PcEvent` 日志留痕（`app.events()`），序列可断言、无静默丢弃。
- **PcApp::destroy**：root 下及 detached 的全部 entity 销毁
  后封存；之后一切操作大声 lifecycle 错误。

## 深化（2026-12-31 线5第二轮）：camera/light/render/anim/script

对象：`src/framework/components/{camera,light,render,anim,script}/
{component,system}.js`（+ scene/camera.js、scene/light.js 默认值、
scene/constants.js 常量、anim/controller/constants.js）。新增
`component_data.rt` / `anim_data.rt` / `script_data.rt` /
`component_store.rt` / `selftest_data.rt`，只改本 crate + 本文。

- **typed 数据行**：五 kind 的每实例数据行与 presence 同生共死
  （addComponent 时默认行、beforeremove 后删行、clone 复制、
  destroy 清空，`data_store().counts()` 可交叉核对）。属性清单
  X-macro 单一数据源，序逐字抄各 system `_properties`：camera
  37、light 47、render 18、anim clone 键 14；`extraDataProperties`
  （light `enable`、render `aabbCenter/aabbHalfExtents`、anim
  `layers/masks`、script `order`）单独登记。默认值逐字抄构造器
  （camera fov45/near0.1/far1000/clearColor 0.75/layers
  [world,depth,skybox,ui,immediate]；light directional/白/
  range10/cone40-45/shadowRes1024；render asset/cast+receive
  shadows/cascadeMask255/batchGroup-1；anim speed1/activate/
  offscreen full/interval1）。资产/材质/meshInstance/renderTarget
  引用是不透明 u64 id，归资产/渲染线解引用，本层不造第二真相；
  rootBone 是 Entity，clone 时子树内引用重映射到克隆体
  （见残余节 clone 条）。
- **校验大声化**：`set_*_data` 先 validate 后落行，失败原行不变：
  NaN/Inf、far≤near、fov∉(0,180)、重复 layer、clippingPlanes>8
  或零法线、inner>outer cone、numCascades∉1..4、mask 未知位、
  primitive type 带 asset、evaluationInterval=0 等一律
  `InvalidComponentData{kind,property,reason}`。light mask 三
  helper（affectDynamic/affectLightmapped/bake）setter 同步位
  语义抄上游（含互斥与 bake 恢复）；render set_type/set_asset
  互斥切片抄上游。
- **camera 系统**：`active_cameras()` = enabled 组件 ∧ 有效
  enabled entity，priority 升序稳定排序（sortPriority），
  计算式等价 onEnable addCamera/onDisable removeCamera 维护的
  `cameras` 表且不会陈旧。light/render 同形态 active 表
  （插入序）。
- **anim 系统**：`animationUpdate` 相位在注册位（anim 先于
  script）内建 dispatch，算法抄 `AnimComponent.update`：
  updateIndex 先自增；enabled∧entity enabled∧playing 才更新；
  offscreen（rendered_last_frame 输入，渲染线喂，默认 true
  登记）none 早退不推进时间、state 推进但计 offscreen；
  evaluationInterval>1 按 (updateIndex+phase)%interval 跳过，
  phase 由 per-interval 计数器在 interval 变更时分配（上游
  evaluationPhaseCounters）；时间 += dt·|speed|；single-frame
  trigger 更新后消费。`anim_stats()` = evaluated/offscreen/
  intervalSkipped（app.stats.frame 三数）。layers（addLayer
  重名大声、findLayer）与 parameters（INTEGER/FLOAT/BOOLEAN/
  TRIGGER，类型变更/未知/错型大声、setTrigger/resetTrigger）
  落数据行；stateGraph/轨道求值归 anim 线（不冒充）。
- **script 系统**：ScriptRegistry 切片 `register_script_type`
  （重名大声）+ 属性 schema（默认值定 kind，create 覆盖按名，
  未知属性/错型/非有限大声且不半应用）；实例 create/destroy/
  find/has/move/set_enabled；executionOrder 在 addComponent 时
  ever-increasing 分配、clone 取新号；dispatch 在注册位：
  initialize 先结束 preloading、postInitialize、update/
  postUpdate 按 executionOrder × 实例创建序、仅 enabled；
  start 后 create 立即 initialize+postInitialize；
  entity/component enable 波按上游 _checkState 当场交付
  （每实例 enable→initialize、波后 postInitialize，disable
  先于 destroy）；属性 typed 读写 `script_attribute`/
  `set_script_attribute`。钩子 fn 指针收
  (&mut HumanApp, entity, name, dt)。

## 深化第二轮（2026-12-31 线5）：model/collision/rigidbody

对象：`src/framework/components/{model,collision,rigid-body}/
{component,system}.js`（+ rigid-body/constants.js）。新增
`model_data.rt` / `physics_data.rt` / `model_physics_store.rt` /
`selftest_model_physics.rt`；`component_data.rt` 属性清单扩到
八 kind；active 列表拆 `active_components.rt`（component_store
超 1000 行按语义拆分，八 kind 统一）。未动 entity_ops/script_data。

- **typed 数据行**：三 kind 与 presence 同生共死（addComponent
  默认行、beforeremove 后删行、clone 复制、destroy 清空，
  `data_store().counts()` 扩为 8 元组，序 camera/light/render/
  anim/script/model/collision/rigidbody，前五位不变）。属性
  清单序逐字抄 `_properties`：model 13、collision 12（`type`
  上游在清单外单独处理，照抄）、rigidbody 12；model
  `extraDataProperties` aabbCenter/aabbHalfExtents 登记。
  默认值逐字抄字段初值（model asset 型/cast+receive shadows/
  layers [world]/batchGroup-1；collision box/halfExtents
  0.5³/radius0.5/axis1/height2/checkVertexDuplicates；
  rigidbody static/mass1/friction0.5/gravityScale1/group
  BODYGROUP_STATIC/mask BODYMASK_NOT_STATIC=65533）。
  material/asset/model/render/renderAsset 引用是不透明 u64
  id，归资产/渲染线解引用。model mapping 为
  (meshInstance 序, materialAsset id) 对表。
- **setter 切片**：model set_material 清 materialAsset、
  primitive type 不丢 asset 引用（与 render 不同，上游如此）；
  rigidbody set_type 变更时重置 group/mask 为该 type 默认
  （dynamic 1/65535、kinematic 4/65535、static 2/65533），
  同 type no-op；effective_mass 仅 dynamic 非零；
  collision has_offset = linear/angular offset 非恒等。
- **校验大声化**：同第一轮形态，`set_*_data` 先 validate
  后落行、失败原行不变：lightmapSizeMultiplier≤0、
  batchGroupId<-1、primitive 型带 mapping、mapping 重复序、
  负 halfExtents/radius/height、axis>2、零四元数
  angularOffset、collision asset 与 model/render 并存
  （上游 initialize 静默丢弃后者）、负 mass/damping、
  friction/restitution 出文档 0..1、group/mask 超 16 位、
  NaN 一律 `InvalidComponentData`。gravityScale 负值上游
  允许（上浮），照抄不拦。
- **enabled/active**：`active_models/collisions/rigidbodies`
  = enabled 组件 ∧ 有效 enabled entity，插入序，计算式同
  light/render。clone 复制三行（model 含 mapping/customAabb）；
  rigidbody 速度与 simulation_enabled 克隆重置（上游 clone
  只抄 `_properties`，速度是运行时 body 状态）。
- **物理执行 blocked（登记，不冒充）**：无物理后端/Ammo
  世界——不建 shape/body、不步进、不发 contact/trigger/
  collision 事件；linear/angular velocity 只是行内存储，
  simulation_enabled 恒 false，active_* 只是 enabled 集
  不是「在模拟」。compound 子形状同步、mesh shape 构建、
  trigger 体同属此 blocked 面，归物理线。

## 深化第三轮（2026-12-31 线3）：joint/animation/audiolistener/zone

对象：`src/framework/components/{joint,animation,
audio-listener,zone}/{component,system}.js`（+ joint
constants）。新增 `typed_properties.rt`（后续组清单同
文件追加）/ `joint_data.rt` / `animation_data.rt` /
`audio_zone_data.rt` / `joint_animation_store.rt` /
`selftest_joint_animation.rt`。typed 残余 15→11。

- **typed 数据行**：四 kind 与 presence 同生共死，
  `counts()` 扩为 12 元组（前八位不变，序 …rigidbody/
  joint/animation/audiolistener/zone）。属性清单序逐字
  抄 `_properties`：joint 30（entityA/B 最后）、
  animation 5（assets 最后，enabled 是组件标志不入行）；
  audiolistener/zone 上游无 `_properties`——前者无数据
  字段（空行，清单空 pin）、后者只有 size（clone/
  initialize 面）。默认值逐字抄字段初值（joint fixed/
  breakImpulse Infinity=None/limits ±45/swing45/twist20/
  6dof 全 locked/damping 1；animation activate+loop/
  speed1；zone size 0）。joint entityA/B 是 Entity，
  clone 子树内重映射（第二遍 resolve 已补）、子树外
  保持（偏差同 render）；broken 与 animation curr/blend
  是运行时状态，clone 重置。
- **校验大声化**：同前形态——倒置 limits 对、负
  breakImpulse/maxMotorForce/swing/twist、entityA==entityB、
  entityA/B 死引用、animation 重复 asset id、zone 负
  size、NaN 一律 `InvalidComponentData`，原行不变。
  animation 负 speed 上游允许（倒放）照抄。
- **enabled/active**：`active_joints/animations/
  audio_listeners/zones` 计算式同前；
  `current_audio_listener()` = 最后一个 enabled
  audiolistener（计算式，偏差 15）。
- **执行 blocked（登记，不冒充）**：joint 约束创建/
  破坏检测、animation 骨骼/evaluator 播放、audio
  listener 位置/朝向喂 sound manager、zone 消费者
  （reverb/portal）均未做，归物理/anim/音频线；
  active_* 只是 enabled 集。zone `contains_local`
  是 size 盒的局部几何读法，世界变换归 transform 线。

## 深化第四轮（2026-12-31 线3）：sound/particlesystem

对象：`src/framework/components/{sound,particle-system}/
{component,system}.js`（+ sound slot、platform/sound
constants、scene constants）。新增 `sound_data.rt` /
`particle_data.rt` / `sound_particle_store.rt` /
`selftest_sound_particle.rt`，清单追加
`typed_properties.rt`。typed 残余 11→9。

- **typed 数据行**：两 kind 与 presence 同生共死，
  `counts()` 扩为 14 元组（前十二位不变）。清单序逐字
  抄 `_properties`：sound 8、particlesystem 63。
  默认值逐字抄字段初值（sound volume/pitch 1、
  positional、refDistance 1、maxDistance 10000、
  distanceModel linear、slots 空；slot volume/pitch 1、
  duration None；particle autoPlay、numParticles 1、
  lifetime 50、rate 1、rate2/startAngle2 None、loop、
  useFog/useTonemap、blendType BLEND_NORMAL=2、box
  emitter、screen orientation、particleNormal +Y、
  图/贴图 None、animTiles 1、layers [world]）。
  slot asset 与 particle 资产/mesh/map 引用是不透明
  u64 id；graph 是 Curve/CurveSet 通道键数据
  （`PcCurveData`），clone 随行复制（上游 clone 图）。
- **校验大声化**：sound volume 出 0..1、pitch≤0、
  refDistance≤0、maxDistance<refDistance、负
  rollOffFactor、slot 重名/空名/duration≤0/负
  startTime；particle numParticles 0、lifetime/rate≤0、
  负 extents/radius、radiusInner>radius、sort/blendType/
  emitterShape/orientation 出常量域、零 particleNormal、
  anim 计数 0、animIndex≥animNumAnimations、graph 键
  时间递减、重复 layer、NaN——一律
  `InvalidComponentData`，原行不变（上游 slot volume/
  pitch 是 clamp，这里大声，偏差 9 同形）。
- **执行 blocked（登记，不冒充）**：sound manager/
  instance/位置声像、particle emitter 分配与 CPU/GPU
  updater/排序/批处理均未做，归音频/粒子线；
  `active_sounds/active_particle_systems` 只是
  enabled 集。

## 深化第五轮（2026-12-31 线3）：screen/element

对象：`src/framework/components/{screen,element}/
{component,system}.js`（+ 两 constants、element
image/text 子对象）。新增 `screen_data.rt` /
`element_data.rt` / `screen_element_store.rt` /
`selftest_screen_element.rt`。typed 残余 9→7。

- **typed 数据行**：两 kind 与 presence 同生共死，
  `counts()` 扩为 16 元组（前十四位不变）。上游两
  system 均无 `_properties`：清单为 cloneComponent
  键集逐字序——screen 6、element 45+text/key（上游
  clone 只抄其一）。默认值逐字抄构造器（screen
  resolution/referenceResolution 640×320、scaleMode
  none、scaleBlend 0.5、priority 0、screenSpace/cull
  false；element 32×32、anchor/pivot 0、margin
  [0,0,-32,-32]、type group、fitMode stretch、layers
  [ui]、batchGroupId -1，image rect [0,0,1,1]/color
  白/opacity 1，text alignment 中心、fontSize/
  lineHeight 32、min/maxFontSize 8/32、maxLines -1）。
  上游 image/text 字段只在对应 type 子对象上，行内
  两组并存使 type 切换/clone 不丢（登记偏差形态，
  同 model material 双字段）。资产/材质/纹理/sprite/
  font 引用是不透明 u64 id。
- **screen scale**：`calc_scale()` 抄 `_calcScale`
  log 空间混合（x 比 2、y 比 0.5、blend 0.5 → 1，
  自测 pin）；`active_screens` priority 升序
  （上游渲染序），`active_elements` 插入序。
- **校验大声化**：screen priority>127、blend 无
  screenSpace、scaleBlend 出 0..1、resolution 非正；
  element 负宽高/rect 尺寸、opacity 出 0..1、
  pixelsPerUnit≤0、fontSize/lineHeight≤0、
  minFontSize>maxFontSize、maxLines<-1、
  batchGroupId<-1、text 与 key 并存、重复 layer、NaN
  ——一律 `InvalidComponentData`，原行不变（上游
  priority/scaleMode 是 clamp/强制回落，这里大声）。
- **执行 blocked（登记，不冒充）**：draw-order 同步、
  element-screen 绑定、anchor/margin 布局解析、mesh
  生成、文本 shaping、masking、输入命中均未做，归
  UI 线；active_* 只是 enabled 集。

## 深化第六轮（2026-12-31 线3）：button/scrollview/scrollbar

对象：`src/framework/components/{button,scroll-view,
scrollbar}/{component,system}.js`（+ constants、
ORIENTATION_*）。新增 `button_scroll_data.rt` /
`button_scroll_store.rt` / `selftest_button_scroll.rt`。
typed 残余 7→4。

- **typed 数据行**：三 kind 与 presence 同生共死，
  `counts()` 扩为 19 元组（前十六位不变）。清单序
  逐字抄 `_properties`：button 14、scrollview 14
  （标量在四 entity 引用前）、scrollbar 4。默认值
  逐字抄字段初值（button active/tint 模式、hover/
  pressed/inactive tint 0.75/0.5/0.25、fadeDuration 0；
  scrollview dragThreshold 10、useMouseWheel、
  sensitivity [1,1]、visibility show-always；
  scrollbar horizontal、value/handleSize 0）。
  scrollview horizontal/vertical/scrollMode/
  bounceAmount/friction 上游未设 data 前是 undefined，
  行内 Option=None 忠实表示，不发明默认。entity
  引用（imageEntity、viewport/content/两 scrollbar
  entity、handleEntity）clone 子树内重映射（第二遍
  resolve 已补，自测含子/根引用），scroll 运行时
  状态 clone 重置。
- **校验大声化**：transitionMode/scrollMode/
  visibility/orientation 出常量域、负 fadeDuration/
  bounceAmount/dragThreshold、friction/value/
  handleSize 出 0..1、entity 死引用、NaN 一律
  `InvalidComponentData`，原行不变（上游 scrollbar
  value/handleSize 是 clamp，这里大声）。
- **执行 blocked（登记，不冒充）**：hover/press 状态
  机、tint/sprite 过渡、拖拽/滚轮滚动、scrollbar
  handle 布局均未做，归 UI 线；active_* 只是
  enabled 集。

## 注册偏差（与上游不同，均为大声化或去陈旧化）

1. 上游 `Debug.error/warn + return null/no-op`（release 构建
   静默）：未知系统名、重复 addComponent、移除不存在组件 →
   这里一律 `PcError` 大声失败。语义面（何为误用）抄，报告
   通道改。
2. `removeChild` 上游不通知 disable（notify 调用被注释，
   `_enabledInHierarchy` 陈旧，detached 后 `enabled` 可能仍
   true）→ 这里有效 enabled 计算式，detach 即 disable 并
   发波次。
3. guid 上游首次读时随机生成 → 这里创建时确定性计数器
   `pc-00000001…`（确定性回放铁律）；`set_guid` 重复/空
   大声拒绝（上游静默改指索引、可别名）。
4. `remove_system` 上游允许带实例移除、孤儿化 `entity.c`
   → 这里有实例时大声拒绝（`ComponentSystemInUse`）。
5. children 序：hb_ecs World 为 entity-index 序，上游为
   插入序。find/clone/destroy 的同级序随之不同（destroy
   逆序仍抄 pop 形态）。要插入序须 ECS 层加序或侧表存序，
   登记待协调者定。
6. start 二次、update 前未 start、destroy 后使用：上游
   debug assert 或未定义 → 这里大声 lifecycle 错误。
7. dt 负数/NaN/Inf：上游直通 → 这里大声 `InvalidDelta`，
   不静默 clamp。
8. root 经 `destroy_entity`/`clone_entity`/作 child：上游
   可为之但 app 随之损坏 → 这里大声拒绝。
9. typed 数据校验（见深化节）：上游 setter 多直通、clamp
   （evaluationInterval 钳到 1、clippingPlanes 超 8 静默忽略）
   → 这里大声 `InvalidComponentData`，不 clamp 不截断。
10. script 未注册类型 create：上游 awaiting 延迟创建 →
    这里 `UnknownScriptType` 大声（拼写错误不能静默永不跑）；
    同 entity 重复实例上游 warn 返回既有 → 这里
    `DuplicateScript`；move 越界上游 clamp → 大声。
11. anim 可见性输入：上游比对 deformed mesh instance 的
    renderVersion → 这里显式 `rendered_last_frame` 字段由
    渲染线喂，默认 true（headless 仍求值）；渲染线接通前
    offscreen 判定只认此输入，不冒充真可见性。
12. 同 kind 通用钩子与内建行为序：上游具体系统类即钩子
    本体 → 这里内建（anim/script dispatch）先、后加的
    通用 frame hook 后，注册位不变。
13. model clone 的 material/materialAsset 二选一：上游比对
    defaultMaterial 与 asset resource 决定抄哪个，不透明
    id 无法判定 → 这里两字段都随行复制，渲染线解引用时
    定夺（登记残余）。
14. collision/rigidbody 物理执行 blocked（见深化第二轮）：
    数据行与 enabled 面已落，shape/body/步进/接触事件
    一律未做，不以 active_* 冒充模拟。
15. audiolistener current：上游记最后 onEnable 者、其
    disable 时清 null（即使还有别的 enabled）→ 这里
    计算式取最后 enabled 者，disable 后回落到前一个，
    不陈旧（同 camera active 表形态）。

## 深化第七轮（2026-12-31 线3）：sprite/layoutgroup/layoutchild/gsplat

对象：`src/framework/components/{sprite,layout-group,
layout-child,gsplat}/{component,system}.js`（+
constants、sprite-animation-clip）。新增
`sprite_layout_data.rt` / `gsplat_data.rt` /
`sprite_layout_store.rt` / `selftest_sprite_layout.rt`；
`component_store.rt`/`entity_ops.rt` 超 1000 行按语义
拆 `data_store.rt`（store 结构）与 `clone_destroy.rt`
（clone/destroy），公开 API 不变。typed 残余 4→0，
23 kind 全有 typed 行（自测 all-23 census pin：
一 entity 挂全 23 kind，行数恰 23）。

- **typed 数据行**：四 kind 与 presence 同生共死，
  `counts()` 扩为 23 元组（前十九位不变）。sprite/
  layoutgroup/layoutchild 上游无 `_properties`，清单
  为 cloneComponent 键集逐字序（16/9/7）；gsplat
  `_properties` 10（aabbCenter/aabbHalfExtents 为
  extraDataProperties，已登记 `pc_extra_data_properties`）。
  默认值逐字抄字段初值（sprite simple/白/speed 1/
  1×1/layers [world]/batchGroupId -1/clips 空；
  layoutgroup horizontal/reverseY/alignment [0,1]/
  fitting none；layoutchild min 0/max None；gsplat
  unified/lodBase 5/lodMultiplier 3/lodRange 0..99/
  castShadows false）。sprite clips 为命名设置行
  （fps/loop/spriteAsset），资产引用不透明 u64 id。
- **校验大声化**：负宽高/padding/spacing/min/fit
  proportion、opacity 出 0..1、orientation/fitting
  出常量域、max<min、clip 重名、autoPlayClip 指
  不存在 clip、gsplat lodBase<0.1/lodMultiplier<1.2
  （上游 clamp）、lodRange 倒置、unified 带 material
  （上游忽略且不 clone）、重复 layer、NaN 一律
  `InvalidComponentData`，原行不变。
- **执行 blocked（登记，不冒充）**：sprite 渲染/
  动画播放、layout reflow、gsplat 渲染/流式/LOD
  均未做，归渲染/UI 线；active_* 只是 enabled 集。

## 未抄 / 残余（登记，不冒充）

- **typed 数据残余 0**：全部 23 kind 已落（见各深化
  节）。物理执行
  （shape/body/步进/接触/trigger/compound 同步）blocked
  登记见深化第二轮，不冒充。`ComponentSystem.schema / DataType /
  convertValue` 的 JS 动态类型转换无对应物（typed struct
  即 schema，未知属性在构造期不存在）。`entity.camera` 等
  JS 属性快捷方式无对应物（用 `camera_data()` / find）。
  camera 的 post-effect queue、prerender、framePasses/
  shaderPass、setClearColor 多附件；light 的 cookie 资产
  加载、layer membership 真入层；render 的 meshInstances
  真重建/材质引用计数/batcher 入组；anim 的 stateGraph
  加载、layer controller、轨道绑定/rebind、meshInstancesChange
  ——均归渲染/资产/anim 线，本层只存数据行与系统调度面。
- **Transform 数学**：GraphNode position/rotation/scale/
  worldTransform/syncHierarchy/lookAt/translate 等不在本层，
  归 hb_math/hb_scene 线，避免双真相；`addChildAndSaveTransform`
  随之未落。
- **AppBase 其余面**：canvas/graphicsDevice、assets/loader/
  resource handlers（Application 的 24 个 handler）、scene/
  layers/renderer、input 设备（keyboard/mouse/touch/gamepads/
  elementInput）、scripts 加载与 scriptsOrder、XR、
  lightmapper/batcher、configure/preload/loadScene、canvas
  尺寸/全屏、drawLine 等 immediate 绘制、stats——各归其线，
  本层只留 inputUpdate 事件槽位。
- **script 其余面**：脚本资产加载、scriptsOrder、awaiting
  延迟创建（偏差 10）、asset 属性真解析、ScriptType 事件
  （error 等）、json/curve/rgba/array 属性型未抄，归资产/
  script 线。实例有效 enabled（自标志∧组件∧entity）与
  entity/组件波次序已对齐上游 _checkState（每实例
  enable→initialize、波后 postInitialize、disable 先于
  destroy；`script_effectively_enabled`、`script_attribute`/
  `set_script_attribute` typed 读写、entity 属性写时验活）。
  component_store 面三处已对齐（2026-12-31 线5 执行深化）：
  `set_script_enabled` 首次启用序改上游 setter 序
  （enable 事件→initialize→postInitialize）、
  `destroy_script` 先发 on_disable（有效启用时）且
  未 initialize 实例也收 destroy 钩子（removeComponent/
  destroy_entity 路径同义，gamma 类自禁用实例只收
  destroy）、`create_script` entity 属性（覆盖值与
  schema 默认）验活大声且不半应用。
- **template / scene-registry / bundle**：未抄，归资产/场景线。
- **clone 的 entity-reference 属性重映射**
  （`resolveDuplicatedEntityReferenceProperties`）：已落两遍
  形态——递归克隆建 original→clone map 后 resolve 全子树：
  render/anim rootBone、joint entityA/B、button
  imageEntity、scrollview 四 entity、scrollbar
  handleEntity 指向子树内任意成员（自/祖先/后代/兄弟）
  与 script entity 属性重映射到克隆体；子树外、null、
  死引用保持原值（render/button/scrollview/scrollbar 上游
  会把子树外引用清成 undefined，登记偏差：保持）。残余：
  anim mask 路径基名重映射未做。
- **帧序合并**：PcApp.update 直驱 PC 阶段，不连带 hb_app
  schedule（防双跑）；PC `animationUpdate` 在 hb_app
  ScheduleLabel 中无对应层（Update 与 PostUpdate 之间是
  FixedUpdate，语义不同不冒充）。两帧序合一（新 label 或
  映射裁定）待协调者定；在此之前 hb_app 系统经
  `human_app_mut()` runner 自行驱动。
- **事件订阅面**：上游任意 `entity.on('destroy', cb)` /
  `app.on('update', cb)` 闭包订阅无对应物；交付面是系统
  钩子 + PcEvent 日志。per-entity 订阅若需要，另设清单式
  observer（可对齐 hb_ecs observer），未落。

## 自测

`src/selftest.rt`：行为检查 + 负向探针（未知/重复/缺失/
成环/重复 guid/未 start/二次 start/负 dt/NaN/destroy 后
使用/带实例移除系统/子集系统未知 kind 等），含事件序断言
（start 序、update 阶段序、rigidbody 先于 camera 的 enable
序、beforeremove<remove、子 destroy 先于父）与 record↔World
presence 交叉核对。`selftest()` 返回通过数，与其他 hb crate
同契约。

独立构建（协调者接线前，repo 根执行；std 走预编译缓存）：

```ocaml
#use "tools/rattle_std.ml";;
(* rattle build --crate-name hb_pc_framework_probe --unproved
   --library-crates core,os,global,access,alloc,heap,std
   <Rattle_std.specs>
   hb_ecs=crates/hb_ecs/src/lib.rt,core,std
   hb_app=crates/hb_app/src/lib.rt,core,std,hb_ecs
   hb_pc_framework_probe=crates/hb_pc_framework/src/main.rt,core,std,hb_ecs,hb_app *)
```

2026-12-31 实测：main.rt 独立构建 + 运行，
`selftest hb_pc_framework: 430` 全过；lib.rt 作为 crate 被
外部 main 引用 `hb_pc_framework::selftest()` 同样 430 全过
（公开面验证）。协调者已接线 build.ml + hb_cli（430 入
hb_cli 自测面）。

深化第二轮（同日）：`src/selftest_model_physics.rt` 新增
97 检查（属性清单数/序与 collision type 清单外 pin、三
kind 默认值 pin、setter 切片、校验负向探针、行同生共死、
clone 复制+速度重置、enabled/active、remove/destroy 删行）。
main.rt 独立 probe 实测 `selftest hb_pc_framework: 645`
全过（548+97）；lib.rt 外部 main 引用公开面（新类型 +
`hb_pc_framework::selftest()`）同样 645。hb_cli 全量本轮
未复跑（并发线在改 entity_ops/script_data 等文件），待
协调者统一复跑应为 645。

深化轮（同日）：`src/selftest_data.rt` 新增 118 检查
（属性清单数/序、五组件默认值、校验负向探针、mask 同步、
active 表 priority 序、clone 复制+rootBone 重映射、行生命
周期、anim interval/offscreen/trigger/stats、script 注册/
属性/生命周期序/executionOrder/move/destroy）。main.rt
独立 probe（rattle --unproved，预编译 std .rti）实测
`selftest hb_pc_framework: 548` 全过。hb_cli 全量构建当轮
被并发线 hb_pc_core 中途未绿（collections.rt Drop 错误，
非本线文件）挡住，未冒充 hb_cli 已验；待该线绿后协调者
复跑 hb_cli 自测面应为 548。

## 执行面深化（2026-12-31 线8）：粒子 CPU 模拟 + 刚体步进子集

新增 `particle_sim.rt` / `physics_sim.rt` /
`selftest_execution.rt`（37 检查），main.rt 独立 probe
（rattle --unproved，预编译 std .rti）实测
`selftest hb_pc_framework: 981` 全过。hb_cli 全量构建本轮
被并发线 hb_pc_material 中途未绿（bob_fragment.rt Drop
错误，非本线文件）挡住，未冒充 hb_cli 已验。

- **粒子真模拟**（`PcParticleSim`，消费 typed 行）：
  box 轮廓/sphere 壳层 spawn（含 inner ratio）、
  `-rate*i` 交错发射、precision-32 quantize 图求值
  （smoothstep 默认曲线型）、velocity/localVelocity/
  radial/rotation/scale/alpha/color 图按上游随机因子
  混合（含 frac(rnd*100/1000/10000)）、initialVelocity、
  wrap glMod、loop/单发死亡簿记、prewarm、三 sort 键 +
  稳定排序索引。偏差登记：Math.random 换种子 xorshift
  （确定性）、PcCurveData 无曲线型故非默认型未支持、
  emitter 基是单位阵+调用方位置（node 世界变换归
  场景图线）。**blocked 不冒充**：GPU updater、quad/mesh
  几何、材质/批处理、anim-tile UV、depth softening、
  align-to-motion 角度。
- **刚体真步进子集**（`pc_step_body` +
  `pc_resolve_sphere_contacts`）：dynamic 半隐式积分
  （gravity*gravityScale、force/mass、Bullet
  pow(1-damping,dt)、linear/angular factor）、角速度
  四元数积分、质心 force/impulse、group/mask 双向过滤、
  dynamic sphere 对 static plane/AABB 接触（去穿透、
  restitution max 组合、friction 乘积组合的 Coulomb
  切向削减、接触记录返回）。kinematic 只按速度动、
  static 不动。**blocked 不冒充**：Ammo 世界、capsule/
  cylinder/cone/compound/mesh 接触、dynamic-dynamic
  接触、joint、trigger 与事件派发、CCD、sleeping、
  堆叠求解、rolling friction、偏心冲量；
  simulation_enabled 仍恒 false，本模块是调用方显式
  步进器，不冒充组件系统已接活世界。

## 执行面深化第二轮（2026-12-31 线5）：双体接触 + 休眠 + script 序

`physics_sim.rt` 扩 + `component_store.rt` 三处对齐 +
`selftest_execution.rt` 新增 29 检查（981→1010），
main.rt 独立 probe 与 lib.rt 外部引用 probe 均实测
`selftest hb_pc_framework: 1010` 全过（rattle
--unproved，预编译 std .rti；hb_cli 全量未复跑，
仓内有他线 hb_pc_graphics WIP，未冒充）。

- **sphere-vs-sphere 双体接触**
  （`pc_resolve_sphere_pair`）：dynamic-dynamic /
  dynamic-kinematic / dynamic-static 同路，group/mask
  双向过滤，去穿透按逆质量分摊，法向冲量
  restitution=max 组合且动量守恒（弹性等质量交换
  速度、非弹性不等质量共速均 pin），切向 Coulomb
  摩擦 mu=乘积钳制；两不可动体不响应，分离/过滤
  返回 None，负半径/无质量 dynamic 大声。同心分离
  沿 +Y（确定性替代 Bullet manifold 法线，登记）。
- **Bullet 休眠**（`PcActivationState` tag 1–5 逐字
  physics/ammo/constants.js）：线/角休眠阈值
  0.8/1.0（btRigidBodyConstructionInfo 默认，
  PlayCanvas 未覆盖）、deactivation 2.0s
  （gDeactivationTime）；低于双阈值累积计时进
  WantsDeactivation，超时 IslandSleeping 且速度
  清零，休眠体不积分；applyForce/applyImpulse 先
  activate（上游同），闭合双体接触唤醒休眠体并
  按逆质量分摊、分离重叠不唤醒不动它；
  kinematic 步进强制 DisableDeactivation（上游
  addBody 同），DisableDeactivation 永不休眠，
  `is_active()` = 非 sleeping 且非
  DisableSimulation。**blocked 不冒充**：island
  分组休眠（仅 per-body deactivation）、joint、
  CCD、堆叠/迭代求解、capsule/cylinder/cone/
  compound/mesh 接触、trigger/事件派发、rolling
  friction、偏心冲量、Ammo 世界；
  simulation_enabled 仍恒 false。
- **script 生命周期序三处对齐**：见残余节 script
  条（set_script_enabled enable→init→post、
  destroy_script/removeComponent disable→destroy
  且未 initialize 也收 destroy、create_script
  entity 属性验活）。粒子 emitter 形状/力场本轮
  未动：box/sphere spawn 已真模拟，力场上游无
  对应面（只有 velocity/radial 图），emitter 基
  世界变换仍归场景图线，GPU updater 仍 blocked。

## 待协调者事项

1. ~~接线 build.ml + hb_cli~~ 已完成（cff89fa）。
2. 确认 ECS component id 2000 段（2000–2022）登记归
   PlayCanvas framework，避免他线撞号。
3. 裁定：children 插入序是否要补、PC/hb_app 帧序如何合一。
4. 渲染线喂 anim `rendered_last_frame` 真可见性；资产线
   解引用 typed 行里的不透明 id（cookie/material/asset/
   renderTarget/stateGraph）。
