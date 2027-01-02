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
（单一数据源展开表+查找+计数，禁反射）。**共 149 项，无重名**（P2 复核补漏后，见 §8）：

| 类别 | 计数 | 含义 |
|---|---|---|
| Used（Mount 词表） | 14 | P0 时发射 9：`load bind mat skeleton pose cycle clips camera render`；预留 5：`smooth decimate group fur light`（§12 后 light 转真发射，现 10+预留 4） |
| Known | 106 | 合法 bob、Mount 不发射（手写/预览脚本可用；含全部 shape/2D/curve 与 CSG op） |
| Never | 29 | 发射即破不变量：`del`（藏部件躲 Verify）、`assert/print/volume/bbox/section/clearance/grounded/connected`（Verify 职责不下放生成脚本）、`rand`（确定性）、`units`（米制钉死）、`terrain/snow/rain/fog/wind/scatter/gear/thread/text3d/array/radial`（非人体域） |

分类计数：shape 15 / op 43 / sketch 16 / curve 5 / anim 4 / look 2 /
scene 11 / rig 8 / check 15 / scalar 30（合计 149，以 primitives.rt 为准）。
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
| `crates/hb_plugins_bob/src/primitives.rt` | 161 | §2 原语台账清单宏（149 项） |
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

- P0 分母：bob 原语 149（Used 14 / Known 106 / Never 29）；humanoit 工具 55
  （组织学、本线注册 0、领域工具归线6/7）；studio 文件 56（分工学、转写 0）。
- P1 已转写：原语台账 149/149 落码；Mount 发射词表 9 + 预留 5；
  本线工具 catalog 15；流水线 5 阶段全落；Editor 三件套骨架全落。
- 真差异：未扫（P2）；blocked：§6 共 6 项；回退：0（首版）。
- 「抄完」= 上表落码；「一致」待 P2 差分扫描；「能跑」待 P3 编译+自测+bob smoke。
  三者不互相冒充。

## 8. P2 扫描不同（2026-12-29，未编译、未 commit、bob 零改动）

对照 bob/src/spec.txt + examples、refs/humanoit automation/mcp 只读
复核。真差异已修、重分类/blocked 登记如下；线8 独立计数。

### 真差异（已修，负向探针同步补）
1. 原语台账分母漏 39 项具名原语：check 类 size_x/size_y/size_z/
   section_loops/section_area/swing_clear/slide_clear（7，Never）、
   别名 import/sadd/scut/sintersect/bspline（5，Known）、base 数学
   函数 sqrt…degrees（27，Known；pi 为常数不计）。110→149
   （Used 14 / Known 106 / Never 29）。check_capabilities 原有裸
   子串兜底（"mat" 命中 "materials" 掩盖漂移），改只认调用形
   name(；14 个 Used 均已核在 spec.txt 以调用形出现。
2. pipe 发射三处与 spec 不符：once-only clip 原被排除在 clips()
   声明外（spec 要求全部 clip 各声明一次，once=[...] 只标循环）
   ——改全声明；多骨 bind 原发射 bind(p,"a","b")，spec 形为
   bind(p,["a","b"])——改列表形；render frames=1 时原丢弃
   frames/fps——改恒发射。fmt_num 原把 NaN 静默写成 0、inf 溢出
   饱和——改返回 Result，非有限/超大声失败。
3. snapshot 校验缺口：topology_version/params_hash 原样进 .pipe
   注释行可注入脚本行——加 token 字符集校验；全不可见部件可通过
   校验产出空脚本——拒绝；joint_overrides/bind_bones 标识符与
   重复、camera 坐标有限、rig size/clip seconds 有限、render
   bob 上限（size ≤8192×4096、spp ≤65536、frames 1..10000、
   fps 1..1000）均补。
4. pipeline fail-open：Verify 对重复/未知 check 行原 last-wins/
   忽略——改报错；Bake 对未知/不可见部件的 artifact 原接受——
   改报错；Export staging 空、final 重名/空名补拒绝。
5. automation：ToolSpec 缺 openWorldHint 字段（台账称 hint 三件套，
   MCP 侧原硬编码 false）——补 open_world 字段全表 false（本地
   工具）并由 MCP 真值发射；validate_project_name 原不查
   .humanoc 后缀（PROJECT_EXT 摆设）——补后缀+非空 stem。
6. editor：check_unique 原只查重复 id——补描述符 sanity（空 id/
   未知 widget/范围倒置/默认越界）；validate_value 对 toggle/
   choice 原接受分数——改整数校验。
7. hb_cli args：空字符串参数原 as_bytes()[0] panic——改 starts_with；
   spec topic 原对任何命令静默接受、重复 flag last-wins、
   --project 不查后缀——均改大声失败。
8. MCP：JSON-RPC id 原恒回 null——改原样回显数字/字符串 id；
   tools/list 缺 MCP 必需 inputSchema——补开放 object schema
   （逐工具 schema 随 hb_app，见 blocked）；esc 原逐字节 push
   损坏 UTF-8、控制字符静默换空格——改 chars + \u00XX；
   string_field 转义解码纠偏（\u 浅解析 fail-closed）；
   输入 64KiB 上限原只查 tools/call——改全方法，输出 24MiB
   上限原从未执行——补执行；补 ping；human_spec/
   human_list_controls 原拿 tools/list 冒充结果——改诚实
   not-implemented。doctor 原只列 topics 不核齐——补六 topic
   齐全校验。

### 重分类
- humanoit 工具数台账称 55；automation+mcp 全文 humanoit_* 词面
  61 个（含非工具引用），catalog 实际注册数未逐项复核——55 维持
  P0 口径标注未复核，不冒充 P2 已清。
- pose(rig) 零参形态仍为 spec 推断（§6.5），P2 未能以 spec/examples
  证实或证伪（示例均为 pose(rig, NAME=...) 或 cycle），维持 blocked
  待 P3 bob smoke 实测。
- render() 发射位置在脚本尾部；动画示例 render(frames=...) 多在
  头部。spec 未明示位置约束，维持现状待 P3 smoke，不臆测移动。

### Blocked（§6 延续 + 新增）
- §6 六项维持：hb_app 组装、Extract 数据源、bob --json 解析器、
  std::process::Command 见证、pose(rig) 形态、Inspector 种子表。
- MCP 逐工具 inputSchema/outputSchema 与真 JSON 解析器随 hb_app
  注册表；当前浅解析对嵌套同名字段取首个命中，grant 门仍在。
- doctor 版本漂移仍为子串包含判断（tested 1.3.3），bob version
  输出格式未实测，精确解析待 P3。
- 未编译（任务禁令）：新增探针为代码内断言，P3 验证。

### P3 编译验证（2026-12-29）
- 全仓 Rattle 编译通过：`ocaml tools/build.ml build/hb_cli`
  （--unproved 不查证明，dev 构建；-O3 误编译 hb_domain sha256
  奇数状态字截断，已实测对照，build.ml 钉死不用 -O3）。
- `--selftest` 全 crate 接线真跑全绿：hb_ecs 62 / hb_math 16 /
  hb_anim 19 / hb_domain 33 / hb_tools 26 / eye 0 failures /
  hair 11 / clothing 8 / material 15 / hb_app 24 / hb_asset 71 /
  hb_plugins_bob ok。
- std::process::Command 见证结论：Rattle std 无子进程 API
  （process 只有 exit/id/ExitCode），hb_cli spawn bob 为
  **blocked**，大声失败不假输出；出路为 OCaml 协助脚本驱动
  bob（AGENTS.md）或等 Rattle 开 spawn 面。doctor/spec/build
  因此当前在 spawn 处 loud blocked，bob smoke 待此解。

## 9. OCaml 胶水轮（2026-12-29，spawn 卡点解）

语义留 Rattle，OCaml 只做进程/文件胶水（fork+exec argv 数组，
无 shell 拼接）。入口 `ocaml tools/humanoc.ml
<doctor|spec|build|selftest|mcp> [--bob PATH] [--hb-cli PATH]
[--project X.humanoc] [--out DIR] [spec-topic]`；bob 定位
--bob > $BOB > ~/workspace/slabob/build-daxiong/bob（存在时）>
PATH；hb_cli 定位 --hb-cli > $HB_CLI > 仓根 build/hb_cli（脚本
路径优先、cwd 兜底）。未知命令/flag、缺文件、子进程非零一律
大声失败并传播退出码。

### 内部 stdin 协议（hb_cli，USAGE 注明内部）
| 命令 | stdin | stdout |
|---|---|---|
| doctor-check | bob version 输出 + `#hb-spec-all` 标记行 + bob spec all 全文 | 版本行（首行精确解析 `bob X.Y.Z`，漂移警告不静默）、topics、`doctor ok` |
| spec-argv [--bob P] [topic] | — | 将执行的 bob argv 逐行（topic 由 bob_cli 校验，坏 topic 大声失败）；驱动照单 exec 透传 |
| build-pipe | .humanoc 工程文本 | `#hb-part <name> <source_file>` manifest 注释头 + pipe_writer 唯一写者的 .pipe |
| verify-check | manifest 行 + `#hb-bob-json` 标记行 + bob eval --json 全文 | `verify ok (N parts)` 或大声失败 |

build 流程：读工程 → build-pipe → 写 <out>/.staging/mount.pipe
→ 按 manifest 从工程目录拷贝部件进 staging → staging 内跑
`bob eval --json --strict --scene --out human.glb mount.pipe`
→ verify-check → 通过才把 human.glb+mount.pipe 移到 <out>/ 并
打印 bob json 与 `build ok`；失败不产出最终文件（开跑先删旧
finals，防旧产物冒充新成功）。selftest/mcp 直通 hb_cli（mcp
继承 stdin/stdout）。hb_cli 直跑 doctor/spec/build 大声指路
驱动，不假成功。

### 新增/改动
- `tools/humanoc.ml` 新建：驱动（捕获走临时文件防管道死锁；
  mcp/spec/selftest 继承 stdio）。
- `crates/hb_plugins_bob/src/bob_json.rt` 新建：bob --json
  解析器（1.3.3 形态：parts 为对象映射，components=1/genus=0/
  warnings 空时省略；未知字段跳过，错类型/重复字段/截断/尾随
  垃圾大声失败）+ verify_report（pipeline Verify 规则
  fail-closed：缺/未知/重复部件、不 watertight、pieces≠1、
  volume≤0、faces=0、bbox 倒置/非有限、警告、ok=false）。
- `crates/hb_plugins_bob/src/project.rt` 新建：humanoc-project/1
  行式 key=value 解析（schema 必填；character_id/topology/
  params_hash/height/clip 可选有默认，clip=none 走 pose；
  part=name:file:preset:r,g,b[:bone]；未知键/坏行/重复键/重复
  部件/部件文件逃逸工程目录大声失败）→ BuildSnapshot。
- `crates/hb_cli/{args,main}.rt`：内部四命令 + selftest 命令；
  ProcessRunner spawn 假缝删除。lib.rt 接 bob_json/project
  自测；pipeline/bob_cli 注释同步驱动形态。
- `examples/smoke.humanoc` + `examples/body.obj`：自造
  watertight 盒体 0.4×0.25×1.7m，外向 winding（volume>0）。
- README/SKILL 用法改真形态（OCaml 驱动入口）。

### 负向探针（进 selftest，协调者编译真跑）
坏 spec topic（bob_cli 既有）、未知工程键/缺 schema/重复部件/
逃逸文件/颜色越界（project）、verify 缺部件/未知/重复/漏水/
警告/volume 负/pieces=2/ok=false、bob json 截断/null volume/
watertight 字符串/尾随垃圾/重复字段（bob_json）、内部命令
flag 错位（args）。

### 实测（本轮，bob 1.3.3 真二进制）
- pose(rig) 零参：skeleton+pose+box|bind|mat+camera/render
  eval --json ok，watertight，volume 0.17。
- 烟雾等价 pipe（clips idle/cycle/load body.obj|bind|mat/
  camera/render）：ok，faces 12，watertight，volume 0.1709，
  无 warnings，GLB 写出。
- 驱动胶水以 /tmp 桩 hb_cli + 真 bob 真跑 doctor/spec rig/
  build 全通（human.glb 48KB 落位、mount.pipe 导出）；Rattle
  侧语义待协调者编译后以真 hb_cli 复跑。

### 计数（线8独立口径）
- blocked 销账 4：spawn（OCaml 驱动解）、bob --json 解析器、
  pose(rig) 形态（实测销）、doctor 版本子串判断（首行精确
  解析销）。
- blocked 残余：hb_app 组装（editor/batch/MCP App 工具仍 loud
  not-implemented）、Extract 数据源（build 现为工程文件声明
  部件的烟雾形态，不冒充人体参数构建完成）、Inspector 种子
  表、MCP 逐工具 schema/真 JSON 解析器、humanoit 55 未复核。
- 真差异：本轮无新扫描（用户改打法：直接写直接测）；回退 0
  （待协调者编译/selftest/真入口复跑确认后定版）。

### 协调者编译真跑验证（2026-12-29，新打法首节）
- `ocaml tools/build.ml build/hb_cli`（--unproved）编译通，1.51MB；
  首编暴露线7 hair selftest 一处 PartialEq 比较，改 matches! 后通。
- `ocaml tools/humanoc.ml selftest` 全绿：ecs62/math20/anim22/
  domain33/tools26/eye ok/hair16/clothing8/material15/app24/
  asset71/bob ok。
- 真入口：doctor ok（bob 1.3.3，六 topic 齐）；spec rig 透传；
  spec bogus 大声失败 exit1；build smoke → verify ok (1 parts)、
  build ok、human.glb 48,928B 落位，volume 0.1709 watertight。
- 负向真跑：工程未知键、缺 body.obj、OBJ winding 反转
  （volume -0.1709 → verify 拒绝）、未知命令——均大声失败、
  无 finals 产出。

## 10. 多部件 + 眼睛部件（2026-12-29，Extract 接线小步）

工程格式从「多行 part 但 kind 恒 Body、单骨、烟雾 1 部件」推进
到真多部件形态；旧 4/5 字段形不变（向后兼容）：

- `part=name:file:preset:r,g,b[:bones[:kind]]`：bones 为
  `bone[+bone...]`（多骨走既有 bind(p, ["a","b"]) 发射）或 `-`
  整姿势绑定（供 kind 字段跟随）；kind 为 PartKind 名
  （body 缺省 / eye / teeth / tongue / hair / brow / lash /
  beard / wear / accessory / preview_only），名表单一数据源
  `snapshot::PART_KINDS`（from_name/name 双向，工程文件与 .pipe
  注释同源）。
- snapshot 校验新增：eye 部件必须绑骨（bob spec @rig：
  bind(p, "head")，整姿势眼会糊进皮肤权重），Extract 与工程
  两路同门；pipe_writer 每部件前发 `# part <name> kind=<kind>`
  注释，mount.pipe 自带部件清单可追溯。
- 示例：`examples/eye_l.obj` / `eye_r.obj` 自造眼球（细分八面体
  球，18 顶点 32 面，r=0.014m，中心 (±0.04,-0.12,1.62)，外向
  winding；OCaml 生成器校验边配对 0 坏边、单位体积 2.942809>0）；
  `smoke.humanoc` 升 3 部件 body + eye_l + eye_r（preset eye、
  bind head）。两眼分两部件而非一部件两球：Verify pieces=1
  规则不变，不为示例开 allow_multi_piece 后门。
- 负向探针（进 selftest，待协调者编译真跑）：未知 kind、无骨
  eye（`-:eye` 与 snapshot 直构）、空骨段 `head+`、重复骨
  `head+head`、`-` 混骨、7 字段、kind 名表往返/未知。
- bob 实测（等价手写 pipe + 真 bob 1.3.3，非 Rattle 编译）：
  3 部件 ok、无 warnings、眼 faces=32 watertight、
  volume=0.000008074>0（--json 精度足够小部件，不触发
  Verify volume≤0 误杀）、GLB 55,628B 写出。

### 计数（线8独立口径）
- 工程部件形态：1 部件烟雾 → 3 部件（body/eye_l/eye_r）；
  PartKind 可声明 1/11（恒 Body）→ 11/11；绑骨 0/1 骨 →
  多骨列表。
- blocked 残余不变：Extract 数据源仍为工程声明部件（非 ECS/
  参数填充）、hb_app 组装、Inspector 种子表、MCP 逐工具
  schema、humanoit 55 未复核。真差异本节无新扫描；回退 0
  （待协调者编译/selftest/build smoke 复跑确认 verify ok
  (3 parts) 后定版）。

## 11. MCP human_spec 真摘要（2026-12-29，未编译、未 commit）

选可测者：human_spec 是纯目录数据、无需 App/IO，故先于 doctor
资产包检查（资产包格式未定，不臆造检查）。此前 human_spec 与
其余 App 依赖工具同走 not-implemented；本节起真返回 MCP
`content` 文本摘要 + `structuredContent` + `isError:false`，
grant 门（ReadOnly）与 64KiB/24MiB 上限不变。摘要不另维护
清单，全部由代码强制执行的同一批表渲染：

- 工具目录：`automation::TOOLS` 15 个（name/group/description/
  readOnly/destructive/openWorld/minGrant），与 tools/list 同源；
  `grant_name` 新置于 automation（read_only/write/export）。
- 部件 kind：`snapshot::PART_KINDS` 改 pub，11 个全列；
  `EYE_REQUIRES_BIND_BONE=true` 常量由 validate() 消费并由
  摘要报告（发现面不比执行门宽松）。
- 工程格式：project.rt 新增同源常量并改解析器消费——
  `PROJECT_KEYS` 7 键（解析前加门：表外键大声失败，表内无
  match 臂亦落 unknown，不单边漂移）、`PROJECT_PART_FORMAT`、
  `WHOLE_POSE_BONES="-"`、`PROJECT_MESH_EXTS` 7 后缀、默认值
  （character_id 1 / topology mpfb-base/1 / params_hash
  unhashed / height 1.7 / clip idle / poseClip none / rig
  biped）+ schema/extension。part 字段数错误信息改报
  PROJECT_PART_FORMAT 原文。
- 参数：editor `PARAMS` 种子 4 个（id/label/group/widget/
  min/max/default/unit，数值经 pipe_writer::fmt_num，非有限
  大声失败）；`parameterScope` 明示仅线8种子表、域参数未合并，
  不冒充全参数面。
- bob 原语：primitives 台账计数 149 = Used 14 / Known 106 /
  Never 29（count_by_use 现算）+ Used 名单（load/bind/...）；
  Never 名单不列（摘要不给 del 等发射暗示）。
- 上限：maxInputBytes 65536 / maxOutputBytes 25165824 同常量。

负向/同源探针（进 selftest，待协调者编译真跑）：human_spec
ReadOnly 真成功（id 回显、structuredContent、isError:false、
无 not-implemented）；四计数由表长/count_by_use 推导断言不写死；
每个工具名（引号形）同现于 human_spec 与 tools/list、每个
kind/工程键/参数 id 同现于摘要；`"del"` 不出现、`"load"` 出现；
未知工具 human_nope（Export grant）仍 unknown tool 且无
structuredContent；human_list_controls 仍 not-implemented 不借
human_spec 成功；human_build ReadOnly grant 门既有探针不变；
project 默认值探针（schema+part-only 工程取全部默认值）；
grant_name 三值探针。

### 计数（线8独立口径）
- MCP 真 handler：0/15 → 1/15（human_spec）；其余 14 个仍
  loud not-implemented（hb_app 组装 blocked 不变）。
- 摘要覆盖：工具 15/15、kind 11/11、工程键 7/7、网格后缀
  7/7、种子参数 4/4、原语计数 149（14/106/29 现算）。
- 文件：mcp.rt 272→588 行、project.rt 441→495、snapshot.rt
  493→501、automation.rt 180→196（均 ≤1000）；README/SKILL
  同步口径。doctor 资产包检查未做（格式未定，留待资产包
  落地节）；真差异本节无新扫描；回退 0（待协调者编译/
  selftest + MCP 真入口 tools/call human_spec 复跑后定版）。

## 12. 线16 bob 真接口接线：camera/light/render 真调（2026-12-29，未编译 Rattle、未 commit）

用户铁律（AGENTS.md 1074ce4）：接口层底层真调 bob 原语，不做
空壳。本节把 hb_camera/hb_light/hb_render 的片段/argv 数据面
接到唯一写者 + 驱动真跑；只改 hb_plugins_bob、hb_cli、
tools/humanoc.ml、examples、README、SKILL、本台账。

### 工程格式扩展（project.rt，键 7→10）
- `camera=ax,ay,az:lx,ly,lz:fov` 可选单行，缺省身高缩放取景
  不变；fov∈(0,180)、at≠look、重复 camera 大声失败。
- `light=` 多行三形：`sun:dx,dy,dz:r,g,b:power`、
  `point:ax,ay,az:r,g,b:power:radius`、
  `area:ax,ay,az:lx,ly,lz:r,g,b:power:w,h`（Cornell 顶部
  面光源，用户验收里程碑追加）。未知 kind（spot 未落形）、
  字段数错、颜色越 [0,1]、power∉(0,1e6]、radius∉[0,10]、
  area size∉(0,100]/at=look、sun dir=0 一律大声失败
  （snapshot 守卫值具名常量，非 bob 上限、已注明）。
- `rig=none` 纯场景（Cornell/道具）：无 skeleton/clips 行、
  部件 load|mat 不绑骨；显式 clip≠none、绑骨部件、未知/
  重复 rig 大声失败。`rig=biped` 为显式人体形，缺省不变。
- snapshot 加 `lights: Vec<LightSpec>`（kind/vector/look/
  color/power/radius/size，kind 名表 LIGHT_KINDS 单源）；
  pipe_writer 在部件后、camera 前按声明序真发射
  `light("sun", dir=…, color=…, power=…)` /
  `light("point", at=…, …, radius=…)`（radius=0 省略）/
  `light("area", at=…, look=…, …, size=(w, h))`，再
  `camera(at, look, fov=)`、`render(size=, spp=, frames=,
  fps=)`（spec @scene 顺序）。mat() 真发射保持。
- human_spec 同源扩：keys 现 10 自动跟随 + cameraFormat/
  lightFormats/lightKinds/rigNone 由同一批常量渲染。

### render 命令（驱动真跑，hb_cli 指路）
`ocaml tools/humanoc.ml render --project X.humanoc --out DIR
[--fast|--preview] [--spp N] [--size WxH] [--frames N]
[--fps F] [--render NAME.png|.gif|.y4m]`：build-pipe →
staging 拷部件 → 真跑 `bob eval --json --strict --scene
[--fast|--preview] [--spp] [--size] --frames N [--fps F]
--render NAME mount.pipe` → verify-check → 通过移
NAME+mount.pipe 到 out 并打印 bob json/verify/render ok；
失败大声无产出（先删旧 finals）。build 同流水线
（cmd_mount 共用），产物 human.glb 不变。
- **恒传 --frames**（与原任务 argv 的唯一偏差，实测必需）：
  不传时 clip 工程被 bob 渲成整周期 120 张编号 png
  （render_0000…0119，67s@640x800），无 render.png；
  --frames 1 才出单文件。frames>1 为视频，缺省
  render.gif、fps 缺省 30；854x480/150 帧/30fps=5s 形态
  已在 args/驱动双层校验。
- 冲突大声失败（bob 1.3.3 实测静默接受）：fast+preview、
  preview+spp/size、fast+spp、fps 无 frames>1、单帧 gif/
  多帧 png、spp/size/frames/fps 越 bob 上限、--render 带
  路径/..。hb_cli args 同步解析校验 render 全旗标，
  main 直跑 render 大声指路驱动。
- Verify 加严：manifest 增 `#hb-lights N`（build-pipe 发射）
  与 `#hb-written NAME`（驱动），bob_json 真解析 bob 报告
  `lights`/`written` 并核对（verify_scene）——light() 没真
  到 bob、或 bob 没真写目标文件，都过不了。verify ok 行
  改 `verify ok (N parts, M lights)`。

### 实测（真 bob 1.3.3，Rattle 未编译，桩 hb_cli+真 bob）
- 等价 mount.pipe（3 部件+sun+point+camera+render）：
  --fast --frames 1 出 render.png，json lights=2、
  written=["render.png"]；--preview 出 400x500；
  --size/--spp 真覆盖。
- Cornell 探针（手写 pipe：红/绿墙+两盒+area 顶光）：
  lights=1，--frames 5 --fps 30 出 cornell.gif；
  .y4m/--fast gif 同通。
- 驱动真跑（桩 hb_cli 供等价 pipe/manifest，bob 真）：
  render --fast --size 160x200 出 PNG 160x200；
  render --size 854x480 --frames 5 --fps 30 --spp 4
  --render cornell.gif 出 GIF 854x480（9.3s，clip 场景
  逐帧骨骼求值贵；Cornell 静态场景便宜得多，协调者选
  spp 时注意 150 帧量级）；build 仍出 human.glb；
  缺部件文件失败且旧 finals 已删、无产出。
- examples/smoke.humanoc 加 camera（=原默认取景）+sun+point，
  build 形态不变（verify 仍 3 parts，lights 变 2）。

### 真调原语清单（本节后）
真调（pipe_writer 发射 + 驱动 bob eval + Verify 核账）10：
`load bind mat skeleton cycle pose clips light camera
render`（light 自预留转真发射，Used 台账仍 14，预留剩
smooth/decimate/group/fur）。CLI 真调：eval（build/render）、
spec、version。仍未真调：smooth/decimate/group/fur（预留
具名功能）、spot/world/ground/photo 等 Known 面、
bob inspect/convert 独立命令、hb_camera/hb_light/hb_render
接口 crate 本体仍只产片段/argv（本节接的是工程→snapshot→
pipe_writer→驱动这条总线，其字段对齐已预留，Extract 从
ECS 填充仍 blocked）、MCP human_build/human_render 等
App 工具仍 not-implemented、Extract 数据源仍工程声明部件。

### 负向探针（进 selftest，待协调者编译真跑）
project：坏 camera 字段数/三元组/fov 越界/at=look/重复；
未知 light kind、sun/point/area 字段数、power 0/负/超限、
颜色>1、radius 负/超限、area at=look/size 0/坏形、sun
dir=0、坏数字；rig=none+clip/绑骨/未知/重复。
snapshot：零 dir、sun radius、point 无/负 radius、power
0/超限、颜色>1、area at=look/size 0/超限/缺失、camera
at=look。pipe_writer：sun/point/area/camera/render 精确行
与顺序。bob_json：lights 负/小数/字符串/重复、written
非数组、verify_scene 计数与 written 不符。args：render
冲突全集 + 视频后缀/frames/fps 错位 + --render 路径逃逸。
mcp：human_spec 含 camera/light 形与三 kind。

### 计数（线8独立口径）
- 工程键 7→10；light kind 真发射 0→3（sun/point/area）；
  Mount 真发射原语 9→10（Used 14 不变，预留 5→4）；
  驱动命令 5→6（+render，含视频）；Verify 核账面
  parts → parts+lights+written。
- 文件：snapshot 501→754、project 495→758、pipe_writer
  390→487、bob_json 738→832、bob_cli 231→283（EvalOptions
  同步 spp/size/frames/fps/render_out，视频 argv 精确钉）、
  primitives 183→185、
  args 175→459、main 388→446、mcp 588→611、
  humanoc.ml 415→573（均 ≤1000）。
- blocked 残余：hb_app 组装、Extract 数据源、Inspector
  种子表、MCP 逐工具 schema、humanoit 55 未复核（不变）；
  新增登记 spot/world 未落形。真差异本节无新扫描；
  回退 0（待协调者编译/selftest/build+render 真入口复跑
  后定版）。
