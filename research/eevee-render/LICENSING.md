# 本目录的许可范围

本目录混有两类内容，许可不同，按文件划分，不按目录整体划一。

## MIT（本目录新增的编排与说明）

适用于由 humanoc / EEVEE Rattle port contributors 独立撰写、不含 Blender
代码或数据的文件：

- `README.md`
- `AGENTS.md`
- `LICENSING.md`
- `LICENSE-MIT`
- `snapshot-files.tsv`（文件清单与行数，属事实记录）

许可文本见 `LICENSE-MIT`，版权人：humanoc / EEVEE Rattle port contributors。

## GPL-2.0-or-later（Blender 派生内容）

以下内容转写、摘录或复制自 Blender（固定 SHA
`0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a`），仍是 Blender Authors 的
版权作品及其派生作品，**不能由本仓库单方改为 MIT**：

- `src/eevee/`（源码转写）
- `docs/eevee/`（逐项清单、审计记录，含源码正文片段）
- `tools/eevee/`（含 Blender 来源数据的转换脚本，文件头标注 GPL）
- `COPYING`（GNU GPL 全文）

仓库所有者对本仓库自有代码的授权，不能转移 Blender Foundation 及
Blender 贡献者的权利。若要整体 MIT，需要重新实现不含 Blender 派生
内容，或取得相应权利人授权。

## humanoc 其他部分

本分支不改动 humanoc 其余目录、`bob/` 子模块指针或其许可。
