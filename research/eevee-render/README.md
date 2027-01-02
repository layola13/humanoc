# EEVEE → Rattle：停止时版本

> 2027-01-02：用户明确要求把后续既有成果提交推送到同一分支；见文末“后续成果同步”。下列停止时来源与状态保留为历史，不代表本轮最新状态。

本目录是用户要求发布到 `layola13/humanoc` 的 `eevee-render` 分支的独立 GPL 研究快照。
仅迁移现有文件，不恢复开发，不链接 humanoc 的应用、构建或 `bob/` 子模块。
**尚未 1:1 完成，也未认证执行等价。**

## 文件

- `src/eevee/host/`：Host 转写。
- `src/eevee/shaders/`：Shader 转写及来源文本。
- `src/eevee/runtime/`：Runtime 转写。
- `src/eevee/data/`：现有 GPL 来源数组及 `lut-map.tsv`，不是本次生成的数据。
- `docs/eevee/`：逐项清单、历史来源、正文审计及具体阻塞。
- `tools/eevee/lut.ml`：现有 OCaml 转写辅助工具，本次未运行。
- `snapshot-files.tsv`：515个原工作区文件的 owner、原相对路径、字节数与行数。

上述路径原相对于 bob 研究工作区；现在位于本目录之下。清单中的路径、历史 SHA
与审计叙述保留原样，不表示已接入 humanoc。记录中的“complete”按各原清单口径
解释，不等于能编译、能运行或画面一致。

## 来源版本

| owner | 原分支 | 原 HEAD |
|---|---|---|
| Host | `swarm/eevee-rattle-host-sixth` | `b7caff398f984753c260dd966b1a4292068fff0b` |
| Shader | `swarm/eevee-rattle-shaders-sixth` | `62024911af684401bf105f7631064cea4e8563f6` |
| Runtime | `swarm/eevee-rattle-runtime-seventh` | `de485a4fb9c086e518df177edbae6be56cc262bb` |

Host 同时纳入停止时未提交的三份审计修改：`host-items.tsv`、
`host-final-classification.md`、`host-progress.md`。这些修改来自原工作区，
**不属于上表 Host HEAD**；实现文件没有对应新增修改。本次发布在新分支提交它们，
原工作区与其未提交状态不变。

## 停止时状态

- Shader：134文件基线为 **129 complete、1 partial、4 missing**；外部3文件独立。
  Debug 的正文29、签名29、布局13、声明8已核，fragment属性及注释已补齐；
  **17条 include 依赖与 pragma once 仍未决**，所以仍为 partial。
- Host：原 HEAD 已审170记录（166函数＋4布局），168完整文本映射、
  1诊断宏缺文本、1 native-only，待审2046记录。
  本快照另保留未提交 batch119：累计 **171已审记录、169完整文本映射、
  2045待审记录**；这是审计变更，不是新增实现。
- Runtime Immediate：67项最终 **49 partial、18真实缺失 blocked、0候选**；
  激活入口2项另计。其他范围不能由此推断完成。
- Texture基础48正文复审完成仍为 partial；Pool Private9正文亦为 partial。
  private Texture另一28项清单为23 partial、5 source-text-only/映射blocked。
  宏、生成、递归依赖、原生 ABI/所有权/初始化/生命周期/lowering 等缺口保留。

所有任务保持停止。本次没有编译、运行测试、证明、渲染、算法改进或上游修复；
保持 `--unproved` 约束，不改预编译 std 四文件，也不计入 humanoc 已完成数量。

## 许可

按文件划分，详见 `LICENSING.md`：

- **MIT**：本目录新增的编排与说明（`README.md`、`AGENTS.md`、
  `LICENSING.md`、`LICENSE-MIT`、`snapshot-files.tsv`），许可文本见
  `LICENSE-MIT`。
- **GPL-2.0-or-later**：`src/eevee/`、`docs/eevee/`、`tools/eevee/` 与
  `COPYING` 转写、摘录或复制自 Blender，版权属 Blender Authors，不能被
  本仓库单方改为 MIT。

Blender 来源固定 SHA：`0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a`；
来源仓库：<https://github.com/blender/blender>。保留各文件的版权、源路径
与许可标识；此分支不修改 humanoc 其他部分或官方 bob 子模块。

## 后续成果同步（2027-01-02）

用户明确指定发布目标仍为 `layola13/humanoc` 的 `eevee-render` 分支。本轮仅同步
三个原工作树已有的文件，更新存档及说明后提交推送；不恢复开发、不合并研究分支
历史，不修改 `main`、humanoc 应用或 `bob/` 子模块，不编译、不运行测试、不渲染。

### 本轮来源

| owner | 原分支 | 同步时 HEAD |
|---|---|---|
| Host | `swarm/eevee-rattle-host-sixth` | `88d02ba38520129b26e209575c2b70cf04136941` |
| Shader | `swarm/eevee-rattle-shaders-sixth` | `f31f6aeda4bf6dc481c3d1739bef0c0e6c73a20a` |
| Runtime | `swarm/eevee-rattle-runtime-seventh` | `e141950ed29a4e0368a73a3aea9c33dcf8050543` |

三来源 HEAD 均已验证为 commit，工作树均干净。本轮 Host 文件来自该 HEAD，
不再使用上方旧快照的“HEAD 加未提交修改”口径；旧记录不删除、不静默覆盖。

### 最新状态与计数边界

- **Shader**：1385 账本记录＝1380 complete／5 partial／0 missing；137 源文件
  ＝134 基线＋3 外部。基线129 complete／5 partial，外部3 complete。
  五个 partial 为 LUT、debug、film、nodetree、shadow；依赖／native 缺口仍未闭合。
- **Host**：2262 账本记录；原2216 cohort 中204有 final-pass 标记
  （202 complete＋1 diagnostic-macro-missing＋1 native-only），2012无标记。
  2012不是2012缺失方法或从未审过。World的13条只读补充为8对应／5结构差异，
  未回填owner账本、不扣2012；全量正文复核未完成。
- **Runtime**：原208唯一目标，owner账本仍143已分类／65无新增identity行；
  计划已补充查看后65项，合看88对应／102文本或结构差异／15 source-only／3身份未定。
  这不是205项完成；18身份问题仍blocked，102差异未修，native／生命周期／链接未验。
- **Material／Render**：已有转写文本，不代表全量复核、原生依赖或渲染验收完成。
  全部范围均不宣称编译成功、执行1:1或画面等价。

最新唯一计划的提交前存档为 `docs/eevee/eevee-render-plan.md`（含Runtime逐项补充与
Host身份重建／World补充）。该文件只是原计划在本轮同步时的发布副本，不是第二份
独立状态源；文中的本机绝对路径、临时报告路径与旧阶段限制保留原样，发布授权变更
见§14。本次不纳入 `/tmp/opencode/` 的临时脚本或报告。

`snapshot-files.tsv` 现列526个文件：Host59、Shader156、Runtime310、计划存档1；
字节数／行数按本次实际文件核对。原清单515个路径全部保留；同步前对新集合比较为
509相同、6修改、11新增。这是存档完整性核对，不是项目编译、测试或执行认证。
上方“515个文件”与停止时完成数仅描述旧版本。原数据数组与LUT工具原样保存、未运行。

许可范围不变：本README等独立编排为MIT；源码、含来源正文的文档、工具及数据
仍为GPL-2.0-or-later，不将Blender派生内容改为MIT。
