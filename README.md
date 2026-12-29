# humanbuild

Bob 的 human 参数化建模插件：独立包，装在 bob 旁边，引擎零改动。

- 身体底座：mpfb2 的 CC0 数据（基模/morph/macro/rig/poses/表情），代码不抄。
- 眼球/头面：学 humanoit 的算法组织（角膜/虹膜/泪膜/眼睑联动/运动节律），
  在插件侧按 mpfb 基模重实现，其资产不用。
- 建模/渲染/骨骼蒙皮/动画/导出：全部用 bob 内核（.pipe + load + skeleton + bind + clips）。

设计与阶段见 [DESIGN.md](DESIGN.md)，清单见 [plugin.json](plugin.json)。

## 形态
仿 bob 官方伴随程序（bob-mcp.py / bob-gpu / bob-fbx）：`humanbuild.py` 是零依赖
Python3 程序，生成 .pipe 并驱动 `bob eval`，也可作 MCP server。资产包外置下载，
不进仓、不进 bob 二进制。

## 用法（骨架）
```
python3 humanbuild.py doctor   # bob/资产包/能力面报告
python3 humanbuild.py spec     # 参数参考
python3 humanbuild.py build params.json --out human.glb
python3 humanbuild.py mcp      # MCP stdio server
```
