# humanbuild

Bob 的 human 参数化建模插件：独立包，装在 bob 旁边，引擎零改动。

- 身体底座：mpfb2 的 CC0 数据（基模/morph/macro/rig/poses/表情），代码不抄。
- 眼球/头面：学 humanoit 的算法组织（角膜/虹膜/泪膜/眼睑联动/运动节律），
  在插件侧按 mpfb 基模重实现，其资产不用。
- 建模/渲染/骨骼蒙皮/动画/导出：全部用 bob 内核（.pipe + load + skeleton + bind + clips）。

设计与阶段见 [DESIGN.md](DESIGN.md)，清单见 [plugin.json](plugin.json)。

## 形态
全 Rattle 实现（禁止 .py，见 AGENTS.md）：`hb_cli` 二进制组装
HumanApp（Bevy 式 App/Plugin/ECS/System），生成 .pipe 并判定 bob
输出，也可作 MCP server。Rattle std 无子进程 API，bob 由 OCaml
协助脚本 `tools/humanoc.ml` 驱动（纯进程/文件胶水，语义全在
Rattle 的 hb_cli 内部 stdin 协议里）。资产包外置下载，不进仓、
不进 bob 二进制。架构见 PLAN.md，抄袭计划见 COPYPLAN.md。

## 用法
先编译 hb_cli（`--unproved`，见 AGENTS.md）：
```
ocaml tools/build.ml            # 产出 build/hb_cli
ocaml tools/humanoc.ml doctor   # bob 版本 + spec 能力漂移检查
ocaml tools/humanoc.ml spec rig # bob spec 透传（topic 由 Rattle 校验）
ocaml tools/humanoc.ml build --project examples/smoke.humanoc --out build/human
ocaml tools/humanoc.ml render --project examples/smoke.humanoc --out build/human --fast
ocaml tools/humanoc.ml render --project <cornell.humanoc> --out build/cornell --size 854x480 --frames 150 --fps 30 --spp 32 --render cornell.gif
ocaml tools/humanoc.ml selftest
ocaml tools/humanoc.ml mcp      # MCP stdio server
```
bob 定位：`--bob PATH` > `$BOB` > `~/workspace/slabob/build-daxiong/bob`
（存在时）> PATH 上的 `bob`。hb_cli 定位：`--hb-cli PATH` > `$HB_CLI`
> 仓根 `build/hb_cli`。MCP `tools/list` 与 `human_spec` 同源：
后者真返回工具目录（15）、部件 kind（11，eye 必须绑骨）、
`.humanoc` 工程格式（键/part/camera/light 形/网格后缀/默认值）、Inspector
种子参数（4，域参数尚未合并，摘要内明示）与 bob 原语台账
（149 = Used 14 / Known 106 / Never 29），全部由代码强制执行的
同一批表渲染，不另维护一份清单；其余 App 依赖工具仍大声
not-implemented，不假成功。

build 现为工程文件声明部件的烟雾形态：`.humanoc` 工程
（schema `humanoc-project/1`，行式 key=value）以多行
`part=name:file:preset:r,g,b[:bones[:kind]]` 声明部件网格文件
（bones 为 `bone[+bone...]` 或 `-` 整姿势绑定，kind 为部件类
body/eye/...，eye 必须绑骨；烟雾工程为 body + eye_l + eye_r
三部件），另可声明
`camera=ax,ay,az:lx,ly,lz:fov`（缺省为身高缩放取景）与多行
`light=sun:dx,dy,dz:r,g,b:power` /
`light=point:ax,ay,az:r,g,b:power:radius` /
`light=area:ax,ay,az:lx,ly,lz:r,g,b:power:w,h`（顶部面光源，
Cornell 形态）；`rig=none` 为无骨骼纯场景（部件不绑骨、
`clip` 须缺省或 `none`，绑骨部件大声失败）。未知/越界
camera/light 一律大声失败，不钳制不丢弃。
驱动生成 mount.pipe（pipe_writer 唯一写者真发射
load/bind/mat/skeleton/cycle|pose/clips/light/camera/render
原语行）、在 staging 跑 `bob eval --json --strict --scene`、
经 Rattle Verify（watertight/部件齐全/volume>0/警告清零，
且 bob 报告的 lights 数与工程声明一致、written 含目标文件）
通过后才把产物 + `mount.pipe` 移到 `--out`，失败无产出。
render 同流水线真跑 bob 渲染：缺省单帧 `render.png`，
`--fast|--preview`、`--spp N`、`--size WxH` 可选（冲突组合
大声失败，bob 本会静默接受）；`--frames N>1` 为视频，
`--render NAME.gif|.y4m`、`--fps F`（缺省 30），如
854x480、150 帧、30fps = 5 秒。驱动恒传 `--frames`，否则
clip 工程会被 bob 渲成整周期编号 png 序列而非单文件。
人体参数化构建（Extract 数据源）尚未接通，不冒充完成。
