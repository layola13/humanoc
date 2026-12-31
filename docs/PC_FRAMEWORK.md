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
| `Application` / `AppBase` | `PcApp`（`app.rt`） | 内含一个 `hb_app::HumanApp` |
| `app.root` Entity | `PcApp::root()`，名 `Untitled`，建时 enabled-in-hierarchy | hb_ecs World spawn |
| `Entity`（GraphNode 子类，带数据） | hb_ecs `Entity` 纯 ID + `PcEntityRecord` 元数据侧表 | ID 在 ECS；name/guid/tags/自 enabled/组件 enabled 在侧表 |
| `entity.c[type]` 组件存在性 | hb_ecs World presence（kind 的 ecs id） | **World 是唯一真相**，侧表只存 enabled 标志 + 插入序 |
| `ComponentSystem.store[guid]` | camera/light/render/anim/script typed 行在 `PcComponentDataStore`（entity 键）；其余 kind 待各线 | 本 crate（五 kind）/ 各组件线 |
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
  五深化学 kind 的 typed 行默认创建后经 `set_*_data` 填
  （见深化节），其余 kind typed data 归各组件线。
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
  rootBone 是 Entity，clone 时自引用重映射到 clone。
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
  start 后 create/首次 enable 立即 initialize+postInitialize；
  entity/component enable 波后首个 update 前补 initialize
  （上游 _checkState 的可观测序）；removeComponent 时实例收
  destroy 钩子。钩子 fn 指针收 (&mut HumanApp, entity, name, dt)。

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

## 未抄 / 残余（登记，不冒充）

- **其余 18 kind 的 typed 数据**：camera/light/render/anim/
  script 已落（见深化节）；rigidbody/collision/model/sound/
  element 等仍只有 presence + enabled + 钩子面，typed 行归
  各线按同形态补。`ComponentSystem.schema / DataType /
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
  延迟创建（偏差 10）、属性 entity/asset 引用的真解析、
  ScriptType 事件（error 等）未抄，归资产/script 线。
- **template / scene-registry / bundle**：未抄，归资产/场景线。
- **clone 的 entity-reference 属性重映射**
  （`resolveDuplicatedEntityReferenceProperties`）：render/
  anim rootBone 自引用已重映射；指向子树内其他 entity 的
  引用、script 属性里的 entity 引用、anim mask 路径基名
  重映射未做，登记残余。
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

## 待协调者事项

1. ~~接线 build.ml + hb_cli~~ 已完成（cff89fa）。
2. 确认 ECS component id 2000 段（2000–2022）登记归
   PlayCanvas framework，避免他线撞号。
3. 裁定：children 插入序是否要补、PC/hb_app 帧序如何合一。
4. 渲染线喂 anim `rendered_last_frame` 真可见性；资产线
   解引用 typed 行里的不透明 id（cookie/material/asset/
   renderTarget/stateGraph）。
