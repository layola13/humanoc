# 线 2 P0：HumanApp 真持有 ECS World（2026-12-30）

主台账 `line2-app.md` 的 blocked 1（Resource 值存储与 World 接入）
本节解开 World 接入半边：`HumanApp` 真持有 `hb_ecs::World`，
Plugin build 把 Component/Resource/Message 注册进 App，Schedule
真跑 System 操作 World。接口抄 bevy_app（App { world } /
world()/world_mut() / add_plugins build 注册 / insert_resource /
ApplyDeferred 同步点），语义重实现、无反射、串行。

## 落码（只改 crates/hb_app/，hb_ecs 只读消费）

- `world_host.rt`（新，280 行）：`world()/world_mut()`、
  `commands()/spawn_command()/pending_commands()`（Bevy Commands
  参数的宿主访问器形态）、`query(&QuerySpec)`（Query 过滤半边）、
  `apply_commands()`、`register_component_info /
  register_resource_info / register_message_info`（清单描述行双
  注册：hb_app 冲突注册表 + World registry，预检后双落、任一
  拒绝零半注册）、`insert_resource/init_resource/has_resource/
  remove_resource`（presence + ticks 半边）、`ecs_app_error`。
- `app.rt`：HumanApp 持 `world: World` + `commands: Commands`；
  `run_schedule` 每跑推进 World change tick 一次（hb_ecs 节奏
  契约）、schedule 末 apply deferred（ApplyDeferred：Startup
  spawn 对 PreUpdate 可见、Update insert 对 PostUpdate 可见，
  永不 schedule 中途可见）；system 报错不 apply、队列保留
  pending 可见；`update` 末（Last 后）`clear_trackers()` +
  `update_messages()` 帧边界轮转；Doctor 新增 world 行
  （entities/components/resources/messages/pending_commands）。
- `error.rt`：新增 `AppError::Ecs { detail }`（宿主上下文 +
  EcsError 机器名原文）。
- `runner.rt`：Diagnostics 新增 `commands_applied` /
  `command_sync_points` 计数，Doctor 输出。
- `selftest_world.rt`（新，359 行，组 28–30，并入
  `selftest::run_selftests`）：真旅程 = scene plugin build 注册
  ProbeMesh/Material/Light/Camera 组件行 + resource + message
  并 insert_resource、add Startup/Update/PostUpdate 三 system；
  Startup 经 Commands spawn mesh(+material)/light/camera 三
  Entity（同步点前 reserved 不活、query 空），Update query
  With/Added 命中并 deferred remove light，PostUpdate 观察
  light 已消失、camera single、resource/message 可见；二轮
  update 场景持久。负向：重复 id/名、保留 id、prepare 后注册
  均零半注册；未知 resource/query id 大声失败；坏 deferred
  command 错误退出 + Error 态 + 尾部 pending 保留 + 已 apply
  前缀不回滚。此旅程即线3旗舰例（Bevy+Bob mesh/material/
  light/camera 真驱动）的 App 入口形态：scene plugin 注册行 +
  Startup spawn + Update query/commands，bob 驱动在 Extract/
  Bake/Mount 层 system 内接。

## 计数（本线独立，不跨线求和）

分母不变（取 46）：已转写 42 → 43，blocked 4 → 3（blocked 1
World 接入解开；其 typed 值半边转入下方缺口登记，不冒充全解）。
产出 11 文件 / 5,334 行，单文件最大 app.rt 993 行（≤1000 ✓）。
自测 27 → 30 组。

## 缺口登记（hb_ecs 只读，未改；线1 在补 Query/Bundle）

1. Typed 值存储：组件/resource 的 typed 值在声明 crate 的清单
   列（ComponentColumns/ResourceColumns），hb_app 只持 World
   结构权威（presence/ticks/层级/Dirty/message/observer）。
   无反射铁律下 App 不能 type-erase 持值；insert_resource 只落
   presence，值由声明 crate 同步。跨 crate `components!` 清单
   宏展开含 `crate::` 路径（hb_ecs macros.rt 自登记），声明
   crate 如何把列与 App 的 World 对齐待线1 typed query/bundle
   落地后定（其在途改动已见 bundle/typed_query，未消费）。
2. System 参数注入（Query/Commands/Local/Res 的 Bevy 形态）
   无反射不可做；现为 `fn(&mut HumanApp)` + 宿主访问器。
   Local<T> 等价物缺失：system 跨帧状态只能放 World
   resource/entity 或日志，Added/Changed 窗口的 last_run 需
   调用方自持 Tick。
3. 旧 name-only `register_component/register_resource/
   register_message` 仍在（只做冲突检查、不建 World 行），
   与 *_info 双注册并存；存量调用方迁移后可删，登记不静默改
   语义。
4. blocked 余 3 不变：systems! 跨 crate、EditorRunner 窗口/
   事件源、插件 doctor() 逐插件回调。

## 编测证据

- `--unproved` 子集真编真跑（hb_ecs + hb_app + /tmp 探针
  main，仓外不进仓）：`selftest hb_ecs: 191` /
  `selftest hb_app: 30`，exit 0。组 28–30 含上述真旅程与
  负向探针。
- 全量 `ocaml tools/build.ml build/hb_cli-line2app` 本节时点
  被他线在途改动挡住（hb_ecs bundle 中间态、后 hb_asset
  glb_json 13 错），均非 hb_app 路径；hb_cli 全量编测待树
  稳定后由协调者串行复跑，不冒充已过。

## 线7/8 桥接节：components! 跨 crate + 参数注入 + 真值 resource（2026-12-30）

上节缺口 1/2 的 crates 侧解开（host 静态桥切换见
docs/EXAMPLES_RATTLE.md G1/G2，本节不冒充 host 已拆）：

- **G1 销账**（eea2f4b）：hb_ecs `components!`/`resources!`/
  `messages!` 加 `#[macro_export]`，展开内全部 kernel 路径
  `crate::` → `$crate::`（含原未限定 Entity/World/EcsResult），
  storage 路径由调用方拼写（跨 crate 写
  `hb_ecs::component::StorageType::Table`）。新增生成函数
  `component_infos()/resource_infos()/message_infos()` 描述行
  值表，与 `register_*` 同一清单单一数据源。跨 crate 探针
  crate 真编真跑（清单声明→注册进同一 World→typed 列读写）
  + hb_app selftest 内跨 crate 清单（组 31）双证。
  `TypedResource<T>`（hb_ecs typed_column.rt）补单 resource
  通用列，与 TypedColumn<T> 对称，set 无 presence 大声失败、
  desync 残值不回手。
- **参数注入真路径**（baec285，hb_app params.rt 600 行）：
  `CommandsParam` 只凭 `&mut HumanApp` 构造
  （`app.commands_param()`，scheduled system 内真用，组 31
  Startup spawn+insert+message 经同步点落地）；
  `Query<T,C>/Query2<A,B,C>` 以 `app.query_param(&columns)`
  把 App 的 World 与声明 crate 的 typed 列绑定，fetch 真值、
  presence 无值大声 ColumnValueMissing；`Res<T>/ResMut<T>` 以
  `app.res(&column)/app.res_mut(&mut column)` 校验
  presence/value 一致（双向 desync 大声失败，ResMut 构造即
  mark changed tick）。
- **insert_resource 存真值**：`insert_resource_typed /
  init_resource_typed / remove_resource_typed` presence 与
  typed 列同动；init 遇 desync 半边大声拒绝不静默补齐。
  presence-only `insert_resource` 保留兼容，登记不删。
- **Plugin build 双注册清单批**：
  `register_component_infos/resource_infos/message_infos`
  整清单预检（phase/名形/批内与双注册表重复 id/名）后双落
  host 冲突注册表 + World registry，拒绝零半注册（组 32
  负向证）。
- 残余登记：SystemFn 签名保持 `fn(&mut HumanApp)`（改签名
  破全部已注册 system 与示例），typed Query/Res 参数由持有
  列的 system/host 代码构造而非写进 fn 签名；typed 列仍在
  声明 crate（移入 HumanApp 需 type erasure，铁律禁止）；
  Local<T> 等价物仍缺。计数：hb_ecs 自测 198→201、
  hb_app 30→32（组 31/32），hb_cli 全量 --unproved 编译 +
  selftest 全绿（本节时点）。

### host 落地（858e9ab）

hb_example_host 改走真 World/typed 列：`ExampleScene`
（scene.rt）方法显式吃 `&mut HumanApp`，spawn 进 App World +
typed 列、双注册描述行、`register_with_app` 不再 name-only、
layout 迁 scene、stats 走 Query 参数；legacy 自由函数静态
缩为 `(HumanApp, ExampleScene)` 一对 shim（无平行 World）。
host selftest 29 探针（含 app-bound 旅程 4 组），cornell /
3d_scene selftest + Extract 等价 ok，cornell bob 854x480 /
150 帧 / 30fps verify ok。残余：host 清单仍手写（Clone/Copy
derive 宏未发）、SystemFn 签名不变、typed 列在声明 crate、
示例 argv 静态仍在 main.rt。
