# 线 7：头发 / 服装 / 皮肤 / 动态 — 取/舍清单与台账

阶段：P0 盘点 + P1 转写（广度优先）。未编译、未运行参考代码、未动 git。
许可：humanoit MIT 代码只学组织与算法，Rattle 重实现；资产、固定拓扑
索引、SAFE-Hair 等受限数据一律不拿（COPYPLAN §0/线 7）。

## P0 盘点（源：`~/workspace/refs/humanoit/src/`，实际目录为准）

| 源目录 | 文件数 | 行数 | 取 | 舍 / 后置 |
|---|---:|---:|---|---|
| hair-studio/（含 locks/ design/） | 132 | 21,266 | guides→lock→strand 数据模型、schema 范围、预算、verlet 动态核 | cards/optics/render shader（bob 侧）、浏览器 worker、SAFE-Hair、资产、编辑器面板 |
| clothing/（含 night/） | 173 | 30,619 | mhclo 式贴合、模板注册表、ease 标量规则 | 版型/布料登记后置（见下）、night/ 具体款式几何（资产性）、shader GLSL、面板 |
| wardrobe/ | 7 | 1,185 | ease 概念、textile 材质标量 | tailor/wrap/satin 求解后置、Three.js 几何/纹理生成 |
| skin/ | 28 | 2,945 | 103 标量参数清单、色阶、finish 预设、校验语义 | 光谱/扩散求解、微观 relief 生成、贴图烘焙、面板、creator-presets.json 资产 |
| dynamics/ | 44 | 5,495 | profile 参数清单与钳制语义 | 软组织/足部/手掌求解（归线 4/5 身体动态）、接触求解 |
| skirt/ | 2 | 409 | 裙摆 = 链环概念（verlet 链承载） | waist fit basis 随后置布料 |
| 合计 | 386 | 61,919 | | |

与 bob 重叠：bob 已有 fur/coat、材质、渲染、蒙皮——不重抄；本线只交
参数面与数据模型，Extract 时映射到 bob 材质/几何（线 8）。

## P1 转写落码（全 Rattle、无 Python、禁反射、单文件 ≤2000 行）

目标 crate 按任务指定为 `hb_plugins_hair` / `hb_plugins_clothing` /
`hb_plugins_material`（COPYPLAN 原写 `hb_plugins/{hair,clothing,material}`，
命名差异上报主线裁决）。三 crate 各自自带 `scalar.rt`（MaybeNan 版
Real + V3，仿 slabob real.rt/math.rt 组织）；hb_math 是 f32 组件层，
本线 f64 几何/参数层与之在 Extract 转换，不重复抄 bob 数学。

### crates/hb_plugins_clothing/（752 行）
- `src/mhclo.rt`（298）：mhclo 式贴合先行。Anchor = 身体三角 +
  重心权重 + 三角局部系（切/副切/法）偏移；最近三角绑定
  （Ericson closest-point）、重姿应用、delete-verts 隐藏掩码、
  ease_limit 标量规则（wardrobe/ease.js 的 0.32×gap、地板 0.16mm）。
  学 clothing/fitted.js + fitted-grip.js 的最近壳面/重心组织。
- `src/garment.rt`（225）：服装模板 X-macro 注册表 15 条
  （slot/surface/fabric/fit，definitions.js 组织）；版型布料后置
  登记表 23 条（源模块/角色/前置门）；dynamics profile 参数清单
  16 标量 + 4 开关与钳制语义（dynamics/engine.js）。
- `src/lib.rt`（90）：selftest + 负向探针（空身体、NaN、delete 越界、
  未知动态参数、绑定-应用往返）。

### crates/hb_plugins_hair/（892 行）
- `src/groom.rt`（446）：guides→lock→strand 数据模型。Family 9+1、
  Fringe/Tuck、Region 分类（curves.js 阈值）、Curl 全字段与
  schema.js 范围、Guide/Lock/Strand、GroomSettings 默认值
  （curves.js settings）、名字规则、弧长重采样（24 点/guide）、
  splitmix64 确定性 strand 生成（椭圆截面偏移、梢部收拢、frizz）、
  预算 149k/249k 超限大声失败。
- `src/dynamics.rt`（187）：verlet 链（发丝/裙摆共用）、距离约束
  迭代、pin、固定 dt 校验；动态标量清单宏 7 条。
- `src/lib.rt`（120）：selftest + 负向探针（reference 无 lock、
  宽度越界、预算超限、dt=0、确定性生成）。

### crates/hb_plugins_material/（622 行）
- `src/skin_params.rt`（270）：程序化皮肤标量清单宏。103 条 =
  parameters.js 66 + identity.js 37（identity 图案 7 + 8 局部
  accent×3 + 雀斑色 6），含组/标签/默认/范围/步长/单位/整数标记；
  宏生成枚举 + 描述表 + 计数；严格校验（未知/NaN/越界/分数索引
  大声失败）与宽松 live read（钳制+取整）双语义；16 级色阶；
  7 个 finish 预设稀疏覆盖。
- `src/material_params.rt`（112）：头发/布料/皮肤通道标量清单宏
  20 条（schema.js 设计标量、wardrobe textile 默认值、satin 覆盖）。
- `src/lib.rt`（101）：selftest + 负向探针（计数=103、默认值全过
  严格校验、枚举/表一致、finish 预设合法性）。

## 台账（口径：源文件为分母，不跨线求和）

- 源条目总数：386 文件 / 61,919 行。
- P1 已转写（语义落码）：mhclo 贴合、groom 数据模型+生成、verlet
  动态核、皮肤 103 参数、材质 20 参数、服装模板 15、动态 profile
  16+4 —— 对应源文件约 12 个核心文件（fitted/fitted-grip/ease/
  definitions/engine/schema/curves/strand-budget/parameters/identity/
  core(textile 部分)/dynamics+skirt 概念）。
- 登记后置（blocked，注明门）：版型布料 23 模块（garment.rt 登记表，
  PLAN P4）；头发 cards/optics/render/contact/worker；皮肤光谱求解/
  relief/烘焙；dynamics 软组织求解（线 4/5）。其余源文件多为编辑器
  面板、具体款式几何、浏览器求解细节——按 COPYPLAN 舍，P2 扫描时
  逐文件归类复核，不在此冒充已清。
- 真差异 / 回退：P2 未开始，均为 0（未扫，不等于无差异）。
- 「抄完」≠「一致」≠「能跑」：本轮只交 P0 清单 + P1 落码；
  未编译（任务禁令），selftest 未运行，P3 再验。

## 接口上报主线
1. crate 命名：任务指定 `hb_plugins_hair/clothing/material`，与
   COPYPLAN `hb_plugins/{hair,clothing,material}` 及 PLAN 的
   `hb_plugins/src/{hair,clothing,material}.rt` 三处不一致，请裁决。
2. `scalar.rt` 三份重复（每 crate 一份）：待 hb_math/hb_domain 定型
   后合并为共享几何层，或接受插件自带。
3. BodyMesh 为本线临时类型，待线 5 基模类型落地后替换；拓扑版本
   锁定（mpfb-base/1）校验归线 3/5。
4. 皮肤/材质参数如何进线 3 参数注册表（清单宏跨 crate 限制，
   PLAN 已注：注册宏与清单同 crate）——本线清单已是单一数据源，
   注册表侧消费描述表即可。
