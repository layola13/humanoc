# 线8 Bob挂载 / 编辑器 / Automation — P0取/舍 + P1台账

> 阶段：P0 盘点 + P1 转写骨架（COPYPLAN 线8）。未编译、未运行参考代码、
> 未动 git；bob submodule 零改动只读。参考只读：`bob/`（spec 表面/skills）、
> `~/workspace/refs/humanoit/src/{automation,studio}/` + `mcp/`（学组织不抄 JS）、
> Rattle 语法只读 `~/workspace/slabob/src/*.rt`。

## 1. P0 盘点（分母定义）

| 源 | 规模（只读盘点） | 线8取什么 |
|---|---|---|
| bob `src/spec.txt` | 173 行，base + 6 topic（@materials/@scene/@anim/@rig/@sculta/@cli） | `.pipe` 语义与原语清单（§2 台账）、CLI 表面 |
| bob `src/*.rt` | 29 文件 34,541 行（cli.rt 1,873 / lang.rt 6,158 等） | 只学接入面：eval/render/convert/inspect/spec/version 分发；实现零抄、零改 |
| bob `skills/bob/` | SKILL.md 32 行 + scenes.md 28 行 | 工作流纪律：先 spec、WT=ok、警告清零、preview 后 final、batch/variant |
| bob `examples/*.pipe` | 42 个 | 挂载形态参照（character/walk_cycle 的 skeleton→bind→mat 顺序） |
| humanoit `src/automation/` | 51 文件 5,132 行，55 个 `humanoit_*` 工具名 | 组织学：单目录 catalog（描述+schema+readOnly/destructive/openWorld hint）、protocol 分组、64KiB 输入/24MiB 输出上限、paired-editor grant（助手不能自选权限）、`.humanoit` 工程文件+保存冲突检测 |
| humanoit `src/studio/` | 56 文件 8,405 行 | 编辑器分工学：stage/view/preview/material-slots/overrides 分层；实现（JS/GLSL）不抄 |
| humanoit `mcp/` | 4 文件 406 行 | MCP server 组织：tools/list 与 catalog 同源、listChanged、pair 工具 |
| 本仓 `plugin.json`/`examples/basic.pipe` | commands=doctor/spec/build/mcp；tools=human_spec/build/doctor | CLI/MCP 入口命名与挂载骨架形态（load/skeleton/bind/clips） |

## 2. Bob 原语台账（P0 核心交付）

分母 = spec.txt 中具名原语，逐项登记于
`crates/hb_plugins_bob/src/primitives.rt` 的 `bob_primitives!` 清单宏
（单一数据源展开表+查找+计数，禁反射）。**共 110 项，无重名**（脚本核验）：

| 类别 | 计数 | 含义 |
|---|---|---|
| Used（Mount 词表） | 14 | 现发射 9：`load bind mat skeleton pose cycle clips camera render`；预留 5（具名挂载功能）：`smooth decimate group fur light` |
| Known | 74 | 合法 bob、Mount 不发射（手写/预览脚本可用；含全部 shape/2D/curve 与 CSG op） |
| Never | 22 | 发射即破不变量：`del`（藏部件躲 Verify）、`assert/print/volume/bbox/section/clearance/grounded/connected`（Verify 职责不下放生成脚本）、`rand`（确定性）、`units`（米制钉死）、`terrain/snow/rain/fog/wind/scatter/gear/thread/text3d/array/radial`（非人体域） |

分类计数：shape 15 / op 39 / sketch 16 / curve 4 / anim 4 / look 2 /
scene 11 / rig 8 / check 8 / scalar 3（合计 110，以 primitives.rt 为准）。
Doctor 用 `check_capabilities` 在 bob 指针更新后核对 Used 原语仍在
`bob spec all` 中出现，缺失大声失败（防静默漂移）。

## 3. 取/舍清单

取（转写为 Rattle）：
- Bob 接入三件套：`.pipe` 生成（唯一写者）+ `bob eval --json/--scene/--strict`
  argv + `bob spec [topic]` 能力发现 + `bob inspect --json` + `bob version`。
- Mount 顺序钉死（spec 约束）：`clips()` 首行 → `skeleton()` → `p=cycle(rig,clip)`
  或 `pose(rig)` → 每部件 `load() | bind(p[,bone]) | mat()` → `camera/render`。
- humanoit 组织：工具 catalog 单源、hint 三件套、输入/输出上限、grant 分级
  （ReadOnly<Write<Export）、工程文件保存冲突检测（改名 `.humanoc`，
  schema `humanoc-project/1`）。
- studio 分工 → Editor Framework：Selection / Inspector（清单宏描述符）/
  Undo-Redo Command 栈；预览走 bob `--preview`，不自研渲染。

舍（显式登记）：
- humanoit companion 原生求解器、部署/账号体系、pairing 网络传输
  （只留 grant 语义与本地 stdio MCP；配对传输 P2 再议）。
- humanoit 55 个领域工具（hair/garment/face fitting 等）不在本线 stub：
  由线6/7 以同一 ToolSpec 形态注册；本线 catalog 只含自有 15 个 `human_*`。
- bob `convert`/`render` 独立命令：Known 不用（Bake 管格式、render=eval --render）。
- JS/GLSL 一行不抄；Python 零（旧 humanbuild.py 不在本线路径内，未动）。

## 4. P1 落码映射

| 文件 | 行数 | 内容 |
|---|---|---|
| `crates/hb_plugins_bob/src/lib.rt` | 104 | BobCorePlugin 描述符（id `hb.bob-core`、api `hb-app/1`，与线2 hb_app 组清单对齐）、Editor/Headless 组 id 常量、自测入口 |
| `crates/hb_plugins_bob/src/snapshot.rt` | 325 | BuildSnapshot/Part/Material/Rig/Clip/Camera/Render + fail-closed 校验（重名/保留名/越界/空构建大声失败） |
| `crates/hb_plugins_bob/src/primitives.rt` | 161 | §2 原语台账清单宏（110 项） |
| `crates/hb_plugins_bob/src/pipe_writer.rt` | 310 | **唯一 .pipe 写者**：确定性输出（无时间戳、定点数格式）、字符串注入拒绝、不可见部件注释明示不用 del |
| `crates/hb_plugins_bob/src/bob_cli.rt` | 228 | bob argv 构造（spec/version/eval/inspect）、spec topic 解析、能力漂移检查 |
| `crates/hb_plugins_bob/src/pipeline.rt` | 299 | Extract→Bake→Mount→Verify→Export 状态机（乱序大声失败）、Verify fail-closed（WT/pieces/volume/bbox/警告）、Export staging+原子改名计划、BobRunner 接缝 |
| `crates/hb_plugins_bob/src/editor.rt` | 283 | Selection（单选/toggle/primary）、Inspector 清单宏种子表 4 参数+重名检查+越界拒绝、Undo/Redo 有界栈（溢出计数可见） |
| `crates/hb_plugins_bob/src/automation.rt` | 168 | 工具 catalog 清单宏 15 工具、grant 授权门、`.humanoc` 工程文件校验 |
| `crates/hb_cli/src/args.rt` | 112 | CLI 解析：doctor/spec/build/mcp/editor/batch，未知命令/flag 大声失败 |
| `crates/hb_cli/src/mcp.rt` | 178 | MCP stdio JSON-RPC 骨架：initialize/tools/list（catalog 同源）/tools/call grant 门 |
| `crates/hb_cli/src/main.rt` | 175 | 唯一 IO 层：ProcessRunner spawn bob、doctor（version+spec 漂移检查）、spec 透传、mcp 循环 |

合计 11 文件 2,343 行，单文件最大 325 行（≤2000 ✓）。全 Rattle、无 Python、
无反射（注册全走清单宏：bob_primitives!/inspector_params!/human_tools!）。

## 5. 负向探针（自测内，P3 编译后跑）

每模块 `selftest()`，`hb_cli --selftest` 汇总：空快照/重名部件拒绝、
原语台账重名拒绝、may_emit 拒绝 del、引号注入 .pipe 拒绝、fmt_num
确定性、坏 spec topic 拒绝、流水线乱序 Mount 拒绝、越界/未知参数拒绝、
undo 溢出计数、只读 grant 调 human_build 拒绝、超限输入拒绝、
`../` 工程名拒绝、未知 CLI 命令拒绝、MCP grant 门拒绝。
**尚未编译运行**（任务禁编译），探针为代码内断言，P3 验证。

## 6. Blocked / 集成缝（不假绿）

1. **hb_app 组装未接**：BobCorePlugin 描述符为本地 struct（字段按 PLAN §4.4
   + 线2 PluginDescriptor 形状预对齐 id/api/namespace）；转线2描述符+
   生命周期 fn 指针在组装时做。`build/editor/batch` CLI 现大声报
   waiting-on-hb_app，不假成功；MCP 中 App 依赖工具同理。
2. **Extract 数据源**：BuildSnapshot 为本地类型，待线1/3/5 的 ECS/资产/
   域参数落地后由 Extract 填充；快照形状不变。
3. **bob --json 解析**：Verify 消费结构化 PartCheck，bob 输出 JSON→PartCheck
   的解析器未写（hb_cli 侧，P2）；MCP 入参 JSON 为 fail-closed 浅解析，
   真解析器随 hb_app 注册表代码来（P2 登记）。
4. **std::process::Command 无 slabob 见证**：spawn 隔离在 hb_cli
   ProcessRunner 一处，P3 编译时核验 Rattle std 形状。
5. **pose(rig) 零参形态**为 spec 推断（pose(rig,NAME=...) 的空集），
   P2 对拍 bob spec/示例核验；clips 模式走 spec 明示的 cycle(rig,clip)。
6. Inspector 种子表仅线8自有 4 参数；域参数由各线在 hb_domain 声明后
   合并，`check_unique` 已备重名门。

## 7. 计数台账（线8独立口径，不跨线求和）

- P0 分母：bob 原语 110（Used 14 / Known 74 / Never 22）；humanoit 工具 55
  （组织学、本线注册 0、领域工具归线6/7）；studio 文件 56（分工学、转写 0）。
- P1 已转写：原语台账 110/110 落码；Mount 发射词表 9 + 预留 5；
  本线工具 catalog 15；流水线 5 阶段全落；Editor 三件套骨架全落。
- 真差异：未扫（P2）；blocked：§6 共 6 项；回退：0（首版）。
- 「抄完」= 上表落码；「一致」待 P2 差分扫描；「能跑」待 P3 编译+自测+bob smoke。
  三者不互相冒充。
