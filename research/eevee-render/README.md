# EEVEE → Rattle：停止时版本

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
