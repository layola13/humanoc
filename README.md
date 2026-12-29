# humanbuild

Bob 的 human 参数化建模插件：独立包，装在 bob 旁边，引擎零改动。

- 身体底座：mpfb2 的 CC0 数据（基模/morph/macro/rig/poses/表情），代码不抄。
- 眼球/头面：学 humanoit 的算法组织（角膜/虹膜/泪膜/眼睑联动/运动节律），
  在插件侧按 mpfb 基模重实现，其资产不用。
- 建模/渲染/骨骼蒙皮/动画/导出：全部用 bob 内核（.pipe + load + skeleton + bind + clips）。

设计与阶段见 [DESIGN.md](DESIGN.md)，清单见 [plugin.json](plugin.json)。

## 形态
全 Rattle 实现（禁止 .py，见 AGENTS.md）：`hb_cli` 二进制组装
HumanApp（Bevy 式 App/Plugin/ECS/System），生成 .pipe 并驱动
`bob eval`，也可作 MCP server。资产包外置下载，不进仓、不进
bob 二进制。架构见 PLAN.md，抄袭计划见 COPYPLAN.md。

## 用法（目标形态）
```
hb_cli doctor   # bob/资产包/能力面报告
hb_cli spec     # 参数参考
hb_cli build params.json --out human.glb
hb_cli mcp      # MCP stdio server
```
