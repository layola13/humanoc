# humanbuild — bob 插件设计

## 结论
bob 没有动态加载插件系统，也不该为 human 改出一个。bob 现有扩展面已经给出官方先例，
humanbuild 按同一形态做**独立伴随插件**，引擎零改动、每天同步上游零冲突：

| bob 先例 | 形态 | humanbuild 对应 |
|---|---|---|
| `bob-mcp.py` (tools/mcp) | 独立 Python 程序，MCP stdio，驱动 `bob eval` | humanbuild 的 MCP/CLI 入口 |
| `bob-gpu` / `bob-fbx` | 独立伴随二进制，与 bob 并排安装 | `humanbuild` 程序与 bob 并排 |
| `tools/fbx/build.py` | overlay 构建：拷贝 src、注入模块、锚点编辑恰一次否则停 | 未来原生 `human()` 的升级路（P2 后评估） |
| `skills/bob/SKILL.md` | agent 技能文件 | `skills/humanbuild/SKILL.md` |
| `.pipe` + `load()` + `skeleton([...])` + `bind()` + `clips()` | 脚本语言扩展面 | humanbuild 生成 .pipe 挂载人体 |

类比 ococ/occx：独立包（本目录）、宿主加载（bob 只认 .pipe/load/MCP，插件负责生成）、
工具注册（MCP tools）、钩子（见下「最小通用钩子」——全部是通用表面，无 human 语义进引擎）。

## 为什么不改引擎
- bob 是单文件静态二进制、模块 confined、只有 cli 做 IO（src/main.rt）。动态插件加载
  与这个安全模型直接冲突，上游不会要，我们每天同步也要天天打架。
- .pipe 已有：`def`、参数、`load()` 导入网格（stl/obj/glb/ply/off，UV/纹理）、
  自定义骨骼 `skeleton([(name,head,tail,parent),...])`、`pose/cycle/reach/jiggle`、
  `bind(pose[,bones])` 自动蒙皮、`clips()` 命名动画、fur、SSS/clearcoat/transmission
  材质、路径追踪渲染、`--set/--variant` 批量变体、`bob spec` 自描述。
  human 需要的引擎能力基本都在，缺的是人体数据与参数求解——那正是插件的活。

## 插件形态
```
plugins/humanbuild/
  plugin.json          清单：名称/版本/bob 兼容范围/入口/MCP tools/资产来源与许可
  humanbuild.py        伴随程序（Python3 标准库，仿 bob-mcp.py 零依赖）
                       子命令 doctor / spec / build / mcp
  DESIGN.md            本文件
  README.md            安装与用法
  skills/humanbuild/SKILL.md   agent 技能
  assets/README.md     CC0 资产包说明（资产外置，不进仓、不进 bob 二进制）
  examples/basic.pipe  现有原语拼的人体挂载样例（骨架验证用）
  tests/test_humanbuild.py     骨架测试（清单/生成 pipe 形状）
```

## 数据流（P0/P1，零引擎改动）
1. 离线转换（tools/，不进二进制）：mpfb2 CC0 数据
   （base.obj 基模、targets/ morph、macrodetails、rigs/standard、poses、expression units、
   uv/textures）转 packed 资产包，外置分发，`assets/` 只放说明与校验和。
2. `humanbuild build params.json`：参数向量 → macro 求解 → morph 混合
   （基模 + Σ wᵢ·deltaᵢ，稀疏）→ 写出人体网格（OBJ/GLB，带 UV）+
   生成 .pipe：`load()` 人体、`skeleton([...])` 用 mpfb rig 数据、
   `bind(pose)`、`mat("skin", subsurface=...)`、fur 头发、眼球部件。
3. 眼球（humanoit 式算法，插件侧自研实现，不抄其资产/索引）：
   程序化生成巩膜球+角膜隆起+虹膜盘网格与贴图（纤维/crypts/沟/瞳孔响应参数化），
   bob 材质 clearcoat/transmission 承载角膜/泪膜；eye-motion 节律
   （扫视/微扫视/眨眼/瞳孔振荡/眼睑联动 + 双眼辐辏）在插件侧算成
   pose/clip 参数随 t 注入 .pipe。眼周形状用 mpfb2 eyes targets。
4. 服装：mhclo 式顶点匹配在插件侧贴合（服装顶点绑基模三角面重心坐标），
   体型变化自动跟随；版型/布料求解最后（P4）。
5. 导出/渲染全走 bob：GLB skin+clips、photo() 棚拍、--fast 预览、MCP 驱动。

角色存档 = 参数向量 + 服装/头发引用 + 姿势（JSON），不是烘焙网格。

## 最小通用钩子清单（向引擎要的，全部通用、按需逐个谈）
现状零钩子可跑 P0/P1。以下按收益排序，每条都是通用表面、不塞 human 语义，
且都能以 overlay（fbx 式）或上游 PR 两种方式落地，不阻塞插件：
1. **显式蒙皮权重导入**：`bind(pose, weights="file")` 或 load() 读 GLB skin weights。
   现在 bind() 只有自动权重；mpfb 的精确权重用不上是当前最大精度损失。通用性：任何导入角色都需要。
2. **blendshape/morph target 导出**：GLB morph targets + 权重随 clip。
   表情 units 现在只能烘焙进网格；导出后游戏引擎可驱动。通用性：fbx 侧已有 shapes 先例。
3. **.pipe include/import**：脚本库复用（human 原语、材质预设）。
   现在靠插件生成整文件绕过。通用性：所有大场景。
4. **外部 spec topic**：`bob spec <plugin>` 读插件目录的 spec.txt。
   现在靠 skill 文件绕过。通用性：伴随程序自描述。
5. **顶点色/自定义属性直通 load→export**（若现状缺失再确认）：皮肤细节、眼球图集。
明确不要：动态代码加载、引擎内 human() 原语、human 专用材质/骨骼名进引擎。

## 升级路（overlay，P2 后评估）
若生成式挂载精度/速度不够，仿 tools/fbx/build.py 做 `bob-human` overlay 构建：
拷贝 src、注入 `human.rt` 等模块、锚点编辑恰一次否则构建停、spec.txt 追加 topic。
引擎仓仍零改动，每天同步 = 重跑 overlay，锚点失效即大声失败、不静默漂移。
代价：多一个二进制维护面；收益：原生 human()、精确权重、blendshape。
先用伴随形态把数据管线与参数系统做实，再决定是否值得。

## 许可红线
- mpfb2：只抄 CC0 数据（data/），GPL 代码一行不抄，概念可学。
- humanoit：MIT 代码可学算法组织；其角色资产不在仓、受条款约束，一概不用；
  眼球固定拓扑索引不可移植，算法在插件侧按 mpfb 基模重实现。
- 资产外置：bob 保持小文件；human 资产包单独下载，plugin.json 记来源与校验和。

## 阶段
- P0 数据管线：CC0 转换工具 + morph/macro 求解 + build 出 GLB，bob 检查回路全绿。
- P1 眼球子系统 + 角色原语（生成式 human/morph/pose/wear/hair）+ rig/anim 接通。
- P2 服装贴合、头发预设、皮肤；评估 overlay 与钩子 1/2。
- P3 编辑器薄壳（浏览器参数面板，MCP 驱动 humanbuild+bob）。
- P4 版型/布料。
