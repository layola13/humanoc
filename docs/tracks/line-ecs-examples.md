# 线 1 ECS examples 台账（bevy examples/ecs/ 35 例）

> 源：`~/workspace/refs/bevy/examples/ecs/*.rs`（35 例，MIT/Apache，
> 归属声明在各 gen.ml 头注释）。目标：`examples/ecs_<name>/`
> {gen.ml, <name>.humanoc}。本线独立计数，不跨线求和。
> 协调者统一提交，本线不 commit/push，不改共享代码与
> docs/BEVY_EXAMPLES.md。

## 形态

原例多为无画面/控制台/2D 例，按任务口径以 3D 场景可视化语义：
entity = 方块/球，component = 颜色/材质/尺寸，system = 布局 +
骨骼摆动动画（rig=custom，clip `ecs`，cosine 往返摆动覆盖 5 秒
视频）。gen.ml 是单一数据源：实体规格表驱动 GLB 部件
（tools/glb.ml，默认 GLB 无 OBJ）与 .humanoc 生成；生成 .glb
不进仓（.gitignore），render 前自动重生成。每例头注释登记原例
语义与 blocked/近似。

## 通用 blocked / 近似（每例头注释另有专属项）

- 离线 bob 渲染无活 ECS 运行时：system/query/observer 不真执行，
  以布局、颜色、骨骼摆动编码语义，不冒充已运行。
- 摆动为往返 easing，非连续逐帧更新；控制台文本/UI 无 bob 面
  （UI/2D 排除），2D 原例（delayed_commands、entity_disabling、
  fallible_params、observers、parallel_query、removal_detection）
  以 3D 实体站位替代 sprite/gizmo，输入（点击/键盘）无面。
- 专属 blocked：hotpatching_systems（dioxus 热补丁 + UI 文本）、
  system_stepping（bevy_debug_stepping + 键盘步进）、dynamic
  （运行时类型注册与禁反射铁律冲突，X-macro 清单替代，只展示
  不执行）、custom_query_param 的 QueryData derive（proc-macro
  排除）、extraction 的双世界/GPU 上传、iter_combinations 的
  两两力积分——均只做语义可视化并在头注释登记。

## 验收口径

每例真跑：
`ocaml tools/humanoc.ml render --project examples/ecs_<name>/<name>.humanoc --out build/examples/ecs_<name> --fast --size 854x480 --frames 150 --fps 30 --render <name>.gif`
以 `verify ok` + `render ok` + gif 落盘为准。

## 逐例台账

| 例 | 状态 | 部件数 | 视频验证 |
|---|---|---|---|
| callbacks | done | 8 | verify ok |
| change_detection | done | 10 | verify ok |
| component_hooks | done | 8 | verify ok |
| contiguous_query | done | 18 | verify ok |
| custom_executor | done | 9 | verify ok |
| custom_query_param | done | 16 | verify ok |
| custom_schedule | done | 9 | verify ok |
| delayed_commands | done | 27 | verify ok |
| dynamic | done | 14 | verify ok |
| ecs_guide | done | 11 | verify ok |
| entity_disabling | done | 8 | verify ok |
| error_handling | done | 6 | verify ok |
| extraction | done | 8 | verify ok |
| fallible_params | done | 10 | verify ok |
| fixed_timestep | done | 13 | verify ok |
| generic_system | done | 9 | verify ok |
| hierarchy | done | 11 | verify ok |
| hotpatching_systems | done | 5 | verify ok |
| immutable_components | done | 9 | verify ok |
| iter_combinations | done | 12 | verify ok |
| message | done | 9 | verify ok |
| nondeterministic_system_order | done | 9 | verify ok |
| observer_propagation | done | 9 | verify ok |
| observers | done | 19 | verify ok |
| one_shot_systems | done | 7 | verify ok |
| parallel_query | done | 17 | verify ok |
| relationships | done | 9 | verify ok |
| removal_detection | done | 5 | verify ok |
| run_conditions | done | 12 | verify ok |
| startup_system | done | 8 | verify ok |
| state_scoped | done | 11 | verify ok |
| system_closure | done | 8 | verify ok |
| system_param | done | 8 | verify ok |
| system_piping | done | 7 | verify ok |
| system_stepping | done | 9 | verify ok |

## 计数（本线独立）

- 总例数 35；done 35（语义抄 + 真跑 verify ok + gif 落盘
  build/examples/ecs_<name>/<name>.gif，854x480/150 帧/30fps）；
  blocked 专属面已登记但场景仍可视化验收，不单独扣例；
  未做 0。
- 过程登记：component_hooks 首跑因 index_map 与 hook_gate
  近触（gap 0.029）verify fail-closed，外移 index_map 后重跑
  通过；startup_system（update tick 与 floor 近触）抬高 tick、
  system_param（player 间近触）缩小 player 后重跑通过。
  中途 VM 重启一次（OCaml 工具链消失后由缓存 deb 恢复），
  重启前已验 7 例 gif 在仓内 build/ 保留，重启后补跑其余
  28 例并重跑上述 2 例，35 例全部 verify ok。
