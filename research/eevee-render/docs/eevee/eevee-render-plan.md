# EEVEE → Rattle 转写与对账 · 单线执行计划

> 单代理模式。本文是唯一状态源；任何数字必须先实测再写入，不接受转述。
> 最后更新：2027-01-02（切换单线时）

---

## 1. 目标（不含更远野心）

把 EEVEE 源文本按**逐项忠实转写**落到 Rattle `.rt`/`.rts`，并建立**可核对的对应关系账本**。

**产出的是 correspondence（对应关系），不是 equivalence（等价证明）。**

---

## 2. 硬约束（每轮不得放松）

| 编号 | 约束 |
|---|---|
| C1 | 不证明、不改进（no proof / no improve） |
| C2 | 编译固定 `--unproved`；std 四文件不动 |
| C3 | 不编译、不运行测试、不渲染、不生成 LUT 数据或产物 |
| C4 | 不合并、不推送、不跨 owner 修改他人范围 |
| C5 | 不空实现、不默认成功、不自设初值、不截断、不弱化校验、不近似数值 |
| C6 | 缺口登记为 blocked，不用近似填充 |
| C7 | 不宣称与 Blender 执行 1:1 |
| C8 | 偏离源字面必须有目标结构必需证据，否则按源逐字还原 |
| C9 | **每个 SHA 先 `git cat-file -t` 验证，验证前不写进任何报告** |
| C10 | 数字先实测（`awk`/`jq`/`wc`）再引用，不凭记忆 |

---

## 3. 工作树与 HEAD（实测 2027-01-02）

| 工作树 | 分支 | HEAD | 工作区 |
|---|---|---|---|
| `/mnt/e/projects/bob-swarm/eevee-rattle-shaders-sixth` | `swarm/eevee-rattle-shaders-sixth` | `50016202733e51ced590a2e13bd863a8861915db` | 干净 |
| `/mnt/e/projects/bob-swarm/eevee-rattle-host-sixth` | `swarm/eevee-rattle-host-sixth` | `88d02ba38520129b26e209575c2b70cf04136941` | 干净 |
| `/mnt/e/projects/bob-swarm/eevee-rattle-runtime-seventh` | `swarm/eevee-rattle-runtime-seventh` | `e141950ed29a4e0368a73a3aea9c33dcf8050543` | 干净 |
| `/mnt/e/projects/humanoc-swarm/eevee-render` | `eevee-render`（发布） | `e5cf893` | 干净 |

发布分支**未跟进**本轮新增，停在停止时快照。是否同步由用户决定，不擅自推送。

### GPL 固定 SHA
- Blender 源：`0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a`

### 许可
- Blender 派生内容：GPL-2.0-or-later（保留原 SPDX 头）
- 新增编排/说明文件：MIT（见 `LICENSES`/`LICENSING.md`）

---

## 4. 三条线状态

### 4.1 Shader

**基线（实测 `shader-items.tsv`）**

| 指标 | 值 |
|---|---|
| 记录总数 | 1385 |
| complete | 1380 |
| partial | 2 |
| missing | 3 |
| 去重源文件数 | 137 |

**partial / missing 明细**

| 状态 | 文件 | 说明 |
|---|---|---|
| partial | `eevee_bxdf_lut_gen.bsl.hh` | 42/42 项已转写，**整文件独立复核未做** |
| partial | `eevee_debug.bsl.hh` | 17 条 include 依赖 + 1 项 pragma once 未解决（无证据，不重试） |
| missing | `eevee_film.bsl.hh` | 未开始 |
| missing | `eevee_nodetree_lib.bsl.hh` | 未开始 |
| missing | `eevee_shadow_tracing.bsl.hh` | 未开始 |

**`bxdf-lut` 权威清单（`bxdf-lut-authoritative-inventory.json`，实测）**

| 项 | 值 |
|---|---|
| 权威总数 N | **42** |
| 清单项存在 | **42**（25 方法 + 6 布局 + 11 声明） |
| 全部为 Rattle 语法 | **是**（`c93ce52` 后无残留 C++ 模板块，见 §4.1.4） |
| 未挂账项 | 0 |
| 文件头状态 | `PARTIAL:42/42 inventory items present;templates expanded per source-declared instances` |

→ 42 项清单全部落为 Rattle 文本，但**仍保持 partial**：原生 ABI/内建/绑定/lowering 未验；D10（`KahanSum` 缺定义）未解决。

### 4.1.4 raw 模板块展开完成（2027-01-02，`c93ce52`）

9 个 raw 块全部转为 Rattle 文本，两条不同路径：

**结构块 2 个（按既有同形先例）：**

| 项 | 处理 | 依据 |
|---|---|---|
| `GGXBsdfClosure::eval`（源 138–179） | 转为 `impl GGXBsdfClosure { pub fn eval(&self, Xi: Float3) -> GGXBsdfData }` | 同文件 `GGXBtdfGt1Closure::eval`（L197–221）已是此形态 |
| `comp_main`（源 693–726） | 转为 `pub fn comp_main(global_id: Uint3, lut: &LUT)`，`[[compute]]` 等属性转注释 | 同仓 `sort_samples_main`（`eevee_cryptomatte_sort.rt:73`）为 compute 入口先例 |

**模板块 7 个（按源自身声明的实例展开）：**

| 源模板 | 实例（源行） | 展开结果 |
|---|---|---|
| `integrate<F>`（365–383） | 384–387，**4 个** | `integrate_ggx_brdf` / `_ggx_bsdf` / `_ggx_btdf_gt1` / `_oren_nayar` |
| `average_light_dir<T>`（470–491） | 492 | `average_light_dir_oren_nayar` |
| `init_ltc_fit<BSDF>`（494–513） | 514 | `init_ltc_fit_oren_nayar` |
| `error_<BSDF>`（516–527） | 528 | `error_oren_nayar` |
| `compute_error<BSDF>`（530–553） | 554–556 | `compute_error_oren_nayar` |
| `NelderMead<Destination>`（561–674） | 675–676 | `nelder_mead_oren_nayar` |
| `fit_ltc<BSDF>`（678–690） | 691 | `fit_ltc_oren_nayar` |

**为什么选展开而非 trait 层：** C++ 模板是鸭子类型，Rattle 泛型需显式 bound。若要写通用签名，必须发明一组源文本中不存在的 trait（我一度这样做，随即撤回）。源文件本身已写明实例集合，展开不引入任何源未陈述的内容——这与本 crate 既有做法一致（`eevee_fast_gi.rt` 的 `eval<Float>`/`eval<SHFloat4>` 即展开为 `eval_ao`/`eval_gi`，且其 4 条 `template ... <...>` 实例声明在目标侧不留常量）。

**保留的 deviation（均已在文件内逐条注释）：**
- 模板参数 → 具体类型；
- `fitter.update(params)` → 本文件既有重载名 `update_params`；
- `result`/`dest` 取 `&mut`/`&`，`objective_fn` 按值传入但体内取 `&mut`；
- `fit_ltc` 的默认参数 `epsilon = 0.05f` 在唯一调用点显式传参；
- `lut.type` → `lut_type`（`type` 是 Rattle 关键字）。

**未改动的源字面：** `error*error*error` 未改写为 `pow`；MIS 权重除法未化简；`NelderMead` 的 `1e-5f`/`200`/`DIM=4` 原值；所有循环起点、边界、累加次序。

**新增缺口：** D10 `KahanSum` 在 crate 内无定义（源 `gpu_shader_math_precise.bsl.hh:9`，该头不在 `shader-items.tsv`）。已在代码注释中标明，未发明替代类型。

### 4.1.1 整文件复核结果（2027-01-02 单线，实测）

目标文件 `src/eevee/shaders/eevee_bxdf_lut_gen.rt`（692 行），构成实测闭合：

| 形态 | 数量 | 清单对应 |
|---|---|---|
| `pub struct` 布局 | 6 | 6 布局 |
| `pub fn` 真 Rattle 方法 | 16 | 16 方法 |
| `pub const SOURCE_*` 声明常量 | 22（11 项×2 行） | 11 声明 |
| raw C++/BSL 原样块 | **9** | **9 方法** |
| **合计** | 6 + 25 + 11 | **42** |

25 方法 = 16 真转写 + 9 raw 留存，与 N=42 完全对齐。

**9 个 raw 块全部 byte-exact 于源**（`md5sum`/`diff` 实测，非目测）：

| 目标行 | 源范围 | 名称 | 比对 |
|---|---|---|---|
| 366–384 | 365–383 | `integrate` | BYTE-EXACT |
| 388–407 | 494–513 | `init_ltc_fit` | BYTE-EXACT |
| 411–422 | 516–527 | `error_` | BYTE-EXACT |
| 426–438 | 678–690 | `fit_ltc` | BYTE-EXACT |
| 443–484 | 138–179 | `GGXBsdfClosure::eval` | BYTE-EXACT |
| 489–510 | 470–491 | `average_light_dir` | BYTE-EXACT |
| 514–537 | 530–553 | `compute_error` | BYTE-EXACT |
| 541–654 | 561–674 | `NelderMead` | BYTE-EXACT |
| 658–690 | 693–726 | `comp_main` | BYTE-EXACT |

**结论（修正 §4.1.1 首版错误）：**

这 9 块属于两类不同性质，不能合并判断：

- **7 块是模板**（`template<typename BSDF>` / `template<typename Destination>` 等）：Rattle 支持泛型（同仓 `pub fn amend_frag<I: ThicknessInvocation + Drop>`、`impl<const T: bool> EvalCtx<T>` 为证），所以**技术上可转**，raw 留存是**未完成转写**，不是语言限制。
- **2 块不是模板**：`GGXBsdfClosure::eval`（成员函数）与 `comp_main`（compute 入口）。它们分别是 `impl GGXBsdfClosure` 的方法与 `[[compute]]` 管线入口，属**结构形态**，需要按 Rattle 的 impl/入口约定重写，不是机械替换。

因此 `42/42` 的含义必须精确表述为：**42 项清单项全部存在，其中 33 项为 Rattle 语法，9 项为逐字源文本留存。** 文件头已按此改写（`a8a6e1f`）。

### 4.1.2 更正记录：上一版两处判断错误

| 错误 | 更正 |
|---|---|
| 记为「8 个 raw 块」 | 实为 **9** 个。漏计 `integrate`（目标 L366），因其注释写 `new complete source definition` 而非 `from source newly written`，检索模式不匹配 |
| 记为「12 项声明常量」 | 实为 **11** 项（清单 `declaration` 类恰为 11 条） |
| 断言 L449–477 裸 `V`/`roughness`/`ior` 是「成员映射遗漏缺陷」 | **不是缺陷**。该段是 raw C++ 成员函数，C++ 内裸名访问成员合法。上一版把 raw 块当 Rattle 块评判，判断前提错误 |

**仍然成立的缺陷：** `GGXBrdfClosure::eval`（真 Rattle 函数，目标 L43）`dot(V, H)` 漏 `self.`，同函数内另三处均写 `self.V`。已修（`f99f8d1`）。

**F3 已裁决并处理：** `LTCFitter::eval` 的 `M`/`invM` 改为 `self.M`/`self.invM` 并登记 deviation（`80282c6`），依据是 Rattle impl 要求 self 限定，C++ 成员函数不要求。

**处置结论：** 文件保持 `partial`。剩余工作不是「复核」而是「把 9 项 raw 块转为 Rattle」，其中 7 项模板块可机械推进，2 项结构块（`GGXBsdfClosure::eval`、`comp_main`）需按 impl/compute 约定处理。此工作只做文本转写，不验证原生 lowering。

### 4.1.3 实例声明常量的孤立性问题（2027-01-02 实测）

实测 `grep -rln 'SOURCE_.*DECL' src/eevee --include=*.rt` 只命中 **1 个文件**——本文件，共 11 条。
`eevee_fast_gi.rt` 等其余文件**均无**此类常量。

对照 `fast_gi` 的处理法（项目既有先例）：

| 项 | 源 | 目标 |
|---|---|---|
| 通用模板 `template<typename T> eval(...)` | `fast_gi.bsl.hh` 存在 | **按实际实例展开为具名函数** `eval_ao` / `eval_gi` |
| 实例声明 `template float eval<float>(...)` 等 4 条 | `fast_gi.bsl.hh:139/140/397/413` | **不留常量**，仅存展开后的函数 |

项目约定：**源模板按源自身声明的实例集合展开为具名具体函数，实例声明不重复保存为字面常量。**

本文件这 11 条 `SOURCE_*_DECL` 是孤立做法，与全 crate 其余部分不一致；不构成错误，但两种表示并存有重复风险。

**处置原则（本轮据此执行）：**
1. 以「按实例展开」为准——依据是源自身写明的实例集合，不发明新结构。
2. 展开后**保留**对应实例声明常量：它们是 42 项清单中 11 项 `declaration` 的载体，删除会使清单项失去落点、改动计数口径。保留时在注释中标明该声明已由具名函数承担实现。
3. `integrate` 有 4 个实例（源 384–387），展开为 4 个具名函数；其余 6 个模板各仅 1 个实例（`OrenNayarClosure`），各展开为 1 个具名函数。

**新增清单外依赖缺口：**

| ID | 项 | 状态 |
|---|---|---|
| D10 | `KahanSum`（源 `gpu_shader_math_precise.bsl.hh:9`） | 目标侧**无定义**，仅本文件引用；`gpu_shader_math_precise` **不在 `shader-items.tsv`** |
| D11 | `random::hammersley_2d`、`sample_cylinder`、`PrecomputeType`/`LUT_*` 枚举、`imageStore` | 目标侧无本地定义，属 native 符号，保持 unverified |

### 4.2 Host

**基线（实测 `host-items.tsv` 第 4 列）**

| 状态 | 条数 |
|---|---|
| complete | 2214 |
| native-only-partial | 26 |
| declaration-only | 14 |
| source-declaration-only | 5 |
| source-only | 1 |
| native-only | 1 |
| diagnostic-macro-missing | 1 |
| **合计** | **2262** 数据行 |

代理报告口径：累计 204 条已审记录（189 函数 + 15 布局），其中 202 完整 / 1 native-only / 1 诊断宏 / 0 已审未修 mismatch；待审 2012。
（注：`complete` 列 2214 与"已审 204"是不同统计口径，见 §7 待澄清项。）

### 4.3 Runtime

**基线（代理终态，待实测复核）**

| 指标 | 值 |
|---|---|
| 208 队列已核 | 143 |
| 剩余未核 | 65 |
| correspondence | 78 |
| text-order-mismatch | 60 |
| source-only | 5 |
| target-missing-statement | 0 |

**已核完文件结算**

| 文件 | 总/一致/差异/身份例外 |
|---|---|
| `buffer_wrapper.rt` | 29 / 13 / 16 / 0 |
| `context.rt` | 7 / 2 / 5 / 0 |
| `context_resources.rt` | 11 / 7 / 4 / 0 |
| `framebuffer.rt` | 20 / 14 / 5 / 1 |
| `gl_storage_buffer.rt` | 12 / 8 / 4 / 0 |
| `gl_uniform_buffer.rt` | 9 / 4 / 4 / 1 |
| `gl_texture_create.rt` | 5 / 1 / 4 / 0 |
| `gl_texture_operations.rt` | 5 / 3 / 2 / 0 |

---

## 5. 缺陷账本（只登记，不修）

| ID | 类型 | 位置 | 内容 |
|---|---|---|---|
| D1 | order-mismatch | World 清零 | 源 `cc162` scatter→absorption→volume；目标 `rt90` 相反。写序改变、无依赖调用穿插；可观测影响未判断 |
| D2 | visibility-mismatch | Sphere 3 字段 | 源 `hh171–173` 隐式 public（struct 默认）→ 目标 `rt256` 无 `pub` 为 private |
| D3 | visibility-mismatch | Sphere 嵌套类型 | 源私有嵌套类型 → 目标模块级 pub 类型提取 |
| D4 | extra + type-mismatch | MotionBlur `rt77` | 多出行 `motion_blur_fx_enabled_: return,`；合法同名字段在源 `hh91`/目标 `rt65`；无源字段依据，属转写残留形态，生成来源未确认 |
| D5 | visibility-mismatch | shutter 转换方法 | 源 private → 目标 `pub` |
| D6 | diagnostic-macro-missing | `VolumeLayer::material_add` `cc1381` | 诊断宏缺源文本 |
| D7 | native-only | Film 析构 | 无对应正文 |
| D8 | blocked | Debug include | 17 条 include 依赖 + 1 项 pragma once，无既有证据，不重试 |
| D9 | blocked | Runtime blocker247 等 | Immediate 18、private Texture 5、context/debug 阻塞；native ABI/配置/断言/IndexRange、递归/生成/lowering 缺口保留 |

---

## 6. 校验规则（每轮执行）

```bash
# 1. SHA 必须先验证
git -C <worktree> cat-file -t <sha>   # 必须输出 commit

# 2. 提交后核对 HEAD
git -C <worktree> rev-parse HEAD
git -C <worktree> status --porcelain  # 必须为空

# 3. 计数实测
awk -F'\t' 'NR>1{print $4}' <tsv> | sort | uniq -c
jq '.items|length' <json>
```

**不通过以上校验的数字，不进入报告，也不进入本文件的"状态"部分。**

---

## 7. 待澄清项

1. **Host 两套计数口径**：`host-items.tsv` 的 `complete` 列 2214 条 vs 代理报告"累计已审 204 条"。需确认 2214 的构成（是否含未逐行核对的候选）。
2. **Shader 137 源文件 vs 历史"134 基线"**：差值 3 的构成需确认（是否即 3 个 missing 文件）。
3. **发布分支同步策略**：`eevee-render` 停在 `e5cf893`，是否要纳入本轮新增，待用户决定。

（F3 已按既定规则处理完毕：改 `self.M`/`self.invM` 并登记 deviation，提交 `80282c6`。不再作为待裁决项。）

---

## 8. 下一动作（按序）

1. **Shader: 将 9 个 raw 块转 Rattle** —— 分两组：
   - 7 个模板块（`integrate`、`init_ltc_fit`、`error_`、`fit_ltc`、`average_light_dir`、`compute_error`、`NelderMead`）：按同仓泛型先例（`pub fn f<I: Trait + Drop>(...)`）转写。
   - 2 个结构块（`GGXBsdfClosure::eval` 归入 `impl GGXBsdfClosure`；`comp_main` 按 compute 入口约定）：形态不同，单独处理。
2. **Shader: 3 个 missing 文件** —— 逐个枚举启用项、列准确范围，按项转写。
3. **Host: 澄清 §7.1 口径** —— 把 2214 与 204 的关系写清，避免两套数字互相污染。
4. **Runtime: 剩余 65 项** —— 按源文件聚合成批对账。
5. **Debug** —— 维持 blocked（D8），无新证据不重试。

---

## 9. 记录纪律

- 本文件只写实测值；估算值必须标注"估算"。
- 每轮结束追加一行到 §10，不覆盖历史。
- 发现前文数字有误：追加更正行，不静默改写。

## 10. 执行日志

| 日期 | 工作树 | HEAD | 动作 | 结果 |
|---|---|---|---|---|
| 2027-01-02 | 全部 | — | 停止三个 subagent，切换单线；建立本计划；实测三树终态 | 三树工作区干净 |
| 2027-01-02 | shaders-sixth | `f99f8d1` | 复核 `eevee_bxdf_lut_gen.rt`，修 `dot(V,H)` → `dot(self.V,H)` | 修复 1 处真缺陷 |
| 2027-01-02 | shaders-sixth | `80282c6` | `LTCFitter::eval` 裸 `M`/`invM` → `self.M`/`self.invM`，登记 deviation | F3 解决 |
| 2027-01-02 | shaders-sixth | `a8a6e1f` | 9 个 raw 块逐一 `md5sum`/`diff` 比对源 | 全部 BYTE-EXACT；改写文件头为 33+9 口径 |
| 2027-01-02 | — | — | **更正**：raw 块 8→**9**（漏 `integrate`）；声明 12→**11**；撤回「L449–477 是缺陷」 | 见 §4.1.2 |
| 2027-01-02 | shaders-sixth | `55c0244` | `GGXBsdfClosure::eval` raw 块 → Rattle impl 方法 | 依同形先例 |
| 2027-01-02 | shaders-sixth | `c93ce52` | 7 个 raw 模板块按源声明实例展开；`comp_main` → Rattle fn | 9 个 raw 块全部消除 |
| 2027-01-02 | — | — | **自我纠正**：曾自造 6 个 trait 做泛型化，随即 `git checkout` 撤回 | 违背既有约定，改走实例展开 |
| 2027-01-02 | shaders-sixth | `98ec260` | TSV 9 行更正（原写 byte-identical/no deviation + 无效 commit 占位） | 计数不变：1380/2/3 |
| 2027-01-02 | — | — | **新登记** D10 `KahanSum` 缺定义；D11 native 符号 | 见 §4.1.3 |
| 2027-01-02 | shaders-sixth | `7d9e56d13ae42701268c80b4e72c08c0bea29fed` | nodetree 代码与整文件清单复核；`121f1ab835e5733a2820c7a57342525a865e074f` 登记 TSV partial | 93 核心项；79 目标函数、5 布局文本复核；不构成执行等价 |
| 2027-01-02 | shaders-sixth | `d1efeb32712db01095c8d0fb888cc21f5e5d6a62` | film 代码与清单；`bfef1da22eb2d711045e48b09571e09bf7953ce1` 登记 TSV partial | 75 核心项；56 目标函数、9 布局文本复核；source-only 声明载体与属性不冒充 lowering |
| 2027-01-02 | shaders-sixth | `0b327e5c610b296ea2438291b580e5da80a63995` | film native 调用恢复 `random::interleaved_gradient_2d` 源 namespace | 无证据支持此前扁平 native 别名；补回同一行 `[[vertex]]` 元数据；深度输出／引用兼容仍未验 |
| 2027-01-02 | shaders-sixth | `b0e08ade7933d35c699bd91dce73cb244f3db296` | shadow 整文件批量修正与独立清单；保留 mutable 引用、signed 循环、源 native 拼写与 symbolic 无初值声明 | 19 核心项；13 目标函数、4 布局文本复核；未发明 `ray_time` 初值或 `P_in` 拷贝 |
| 2027-01-02 | — | — | **历史更正**：shadow 20 项／12 普通函数 → 19 项／11 普通函数；撤回笼统 byte-identical 正文说法。nodetree 模板为 4 个、核心项为 93、`closure_eval` 为 18 个源重载 | 旧结论保留为历史，不作为当前状态；结构差异不等于尚未复核 |
| 2027-01-02 | shaders-sixth | `f31f6aeda4bf6dc481c3d1739bef0c0e6c73a20a` | film／shadow TSV 回填已验证代码提交；本轮重新实测三份清单与总账 | 1385 数据行：1380 complete／5 partial／0 missing；137 源文件；工作区干净 |
| 2027-01-02 | host-sixth | `88d02ba38520129b26e209575c2b70cf04136941` | 只读重测 complete 与 final-pass 口径 | 2262 总行，2214 status-complete；204 final-pass＝202 complete＋1 diagnostic-macro-missing＋1 native-only；2012 complete 无 final-pass；工作区干净 |
| 2027-01-02 | runtime-seventh | `e141950ed29a4e0368a73a3aea9c33dcf8050543` | 原队列按精确目标路径／起止行去重，排除汇总／配置观察／一般清单 | 208 唯一目标；143 独立 identity 记录＝78 correspondence＋60 mismatch＋5 source-only；65 未核；工作区干净 |
| 2027-01-02 | — | — | **Runtime 汇总更正**：gap.tsv:963 的 remaining50 混用了 193 个 C 与全部 143 条 identity | A15 全有 identity；C193 中仅 128 有 identity，剩 65；正确为 208−143＝193−128＝65 |
| 2027-01-02 | — | — | **Shader 文件口径澄清**：固定目录 136 文件，排除 CMakeLists.txt 与 bsl_shader_linting.cc 后 134 BSL；TSV 另含 3 个外部源 | 137＝134 基线＋3 外部，不是 3 个 missing；基线 129 complete／5 partial／0 missing，外部 3 complete |
| 2027-01-02 | runtime-seventh（只读） | `e141950ed29a4e0368a73a3aea9c33dcf8050543` | 原剩余 65 项均逐项阅读目标与固定源正文／身份证据，记录 §12 | 新增 10 correspondence／42 文本或结构差异／10 已知 source-only 身份缺口／3 未定位身份；未修改 owner 账本／代码 |
| 2027-01-02 | — | — | **§11.3 源路径更正**：三个 `*_comp.bsl.hh` 文件不存在；texture_lifecycle 的源不是 gl_texture | 实际为 draw_command_generate.bsl.hh、draw_resource_finalize.bsl.hh、draw_visibility.bsl.hh；Texture 源为 draw/intern/DRW_gpu_wrapper.hh；以下逐项给证据，不静默改历史表 |
| 2027-01-02 | — | — | §12 收尾核验：计划逐条范围／分类／汇总对照临时报告，重新读取文本并核对 hash | 65 唯一目标、92 源范围／23 源文件闭合；C10／M42／G10／B3，固定源 diff 0；仅账本／文本筛查，不证明正文或执行等价 |
| 2027-01-02 | runtime-seventh（只读） | `e141950ed29a4e0368a73a3aea9c33dcf8050543` | 三个 B 身份补查 GL／VK／MTL 类与 getter／析构，见 §12.9 | 找到相关 backend getter，但无 generic 目标身份／bridge 证据；仍 B3，18 身份问题／102 差异不变，owner 未改 |
| 2027-01-02 | host-sixth（只读） | `88d02ba38520129b26e209575c2b70cf04136941` | 对已验证历史 `c6e8b6cdfd253152497579e33d9ade430299d62e` 重建原 complete cohort，见 §13.1 | 2262 全记录一一对应；原2216＝204有final-pass＋2012无标记；70名称修订保留旧项／证据，非cohort46不混算 |
| 2027-01-02 | host-sixth（只读） | `88d02ba38520129b26e209575c2b70cf04136941` | World 两源整文件／目标整文件只读核对，13条无标记记录补充见 §13.2 | 8 correspondence／5文本或结构差异（含既知写序）；原5已标记录重读不重计；6字段＋6声明不冒充独立实现；owner final-pass仍204 |
| 2027-01-02 | 全部（只读） | — | §12.9／§13追加后重新读取并核对13条表／cohort hash／67补充文本范围，重新验证三HEAD与status | 表格／报告闭合；Host204／2012、Runtime88／102／15／3不变；三工作树干净，无owner修改／新代码提交 |

## 11. 当前实测快照与前文更正（2027-01-02）

本节追加，不覆盖 §3–8 的历史快照。§8 的 raw 块与三份 missing 转写已推进完成本轮文本复核；当前动作转为只读 Runtime 对账，不修 Host／Runtime owner 文件。所有本节引用的提交先通过 `git cat-file -t`，三工作树 `status --porcelain` 均为空；未编译、测试、渲染、合并或推送。

### 11.1 Shader：计数口径与 review 边界

- 当前 HEAD：`f31f6aeda4bf6dc481c3d1739bef0c0e6c73a20a`。
- `docs/eevee/shader-items.tsv`：1385 数据行，1380 complete、5 partial、0 missing；137 个去重源文件。五个 partial 为 LUT、debug、film、nodetree、shadow。
- 固定 Blender 树的 EEVEE shaders 目录为 136 文件，去掉 `CMakeLists.txt`、`bsl_shader_linting.cc` 得到 134 个 `.bsl.hh`；TSV 的 `FILE_ALL_ITEMS` 与该集合逐路径闭合，无缺项。基线文件状态为 129 complete／5 partial／0 missing。
- 三个 `EXTERNAL_FILE_ALL_ITEMS` 均 complete：`source/blender/draw/engines/eevee/eevee_lightprobe_shared.hh`、`source/blender/gpu/shaders/common/gpu_shader_math_spherical_harmonics.bsl.hh`、`source/blender/draw/engines/eevee/eevee_depth_of_field_shared.hh`。因此 §7.2 关于“是否即三个 missing”的猜测撤回。
- nodetree：93 核心项；79 目标函数＝56 普通函数＋9 方法＋4 模板按声明展开的 14 实例（8＋2＋2＋2）；5 布局。30 normalized matches、49 structural differences 都有逐函数复核说明；源 `closure_eval` 为 18 重载。旧计数／笼统相同描述不沿用。
- film：75 核心项，56 目标函数、9 布局；`pass_convert` 只展开源五个实例；省略的 `store_color` 参数显式传源默认值 `true`；资源条件用普通字段／condition 元数据，不发明 `Option` 绑定语义。
- shadow：19 核心项＝1 常量＋4 布局＋11 普通函数＋1 模板＋2 实例声明；13 目标函数。旧“20／12／正文 byte-identical”已撤回；恢复非 const 引用、源 mutable value `P` 及 native `orderedIntBitsToFloat`／`intBitsToFloat`／`random::hammersley_2d`。
- film／shadow 的独立 lexical screens 零缺项／额外函数／数字差异／归一化调用顺序差异／载体差异。筛查与人工正文／签名／布局复核分开，不能证明 ABI、编译或执行等价。
- D8、D10、D11 仍 blocked；GPU/shared/draw 类型、symbolic 初始化、值拷贝、引用／借用、swizzle／signed indexing、属性／绑定／pipeline／生成回调 lowering、native 链接与执行未实现或未验证。Shadow 输出引用调用与邻接 tuple-return 形态无 native 定义证据，不假定兼容。

### 11.2 Host：status-complete 不是 final-pass

`docs/eevee/host-items.tsv` 实测 2262 行，状态分布与 §4.2 相同。`evidence` 列含字面 `final-pass` 的恰为 204 行，其中 202 complete、1 diagnostic-macro-missing、1 native-only；另有 2012 complete 行不含该标记。

因此 2214＝202＋2012 只是 status-complete 的构成，不能说 2214 已逐项人工复核；原 2216 队列按日志口径另含两条已标非 complete，2216−204＝2012。没有逐行重建原队列身份集合，不把这条算术替代完整人工复核。D1–D7 不因口径澄清而消失；仅只读调查，未改 Host 文件。

### 11.3 Runtime：重建原 208 队列

入口：`/mnt/e/projects/bob-swarm/eevee-rattle-runtime-seventh/docs/eevee/runtime-inventory-gap.tsv`。

1. 只取 `existing-body-owner-review-pending` 的原目标路径／起止行，恰 208 行、208 唯一身份。
2. 独立完成分类只取 `identity-correspondence`、`identity-text-order-mismatch`、`identity-source-only`、`identity-target-missing-statement`；实测 143 条、143 唯一目标，全部命中原队列，无重复／额外身份。对应分类为 78／60／5／0。
3. 精确集合差为 65。`identity-batch-summary` 共 17 行，不计方法；最新 gap.tsv:963 写 remaining50 是分母混算：`bucket-A` 15 中已核15，`bucket-C` 193 中已核128，因此 193−143 不合法。§4.3 的 143／65 得到实测支持，但不是 143 项执行一致。
4. 另一本 `runtime-items.tsv` 为 914 数据行（667 partial／35 complete／206 missing／1 source-declaration-only／5 source-text-only）；不与 208 身份队列混算。

尚未核对的目标集合已按源线索聚合；以下源路径基于目标 provenance，逐项签名／起止行仍须读固定正文，不能仅凭文件名认定身份。

| 源线索（相对 source/blender） | 目标（相对 src/eevee/runtime） | 原队列剩余 |
|---|---|---|
| draw/intern/draw_command.cc／.hh | command_execute.rt | 4 |
| gpu/opengl/gl_framebuffer.cc／.hh | gl_framebuffer_attachments.rt＋gl_framebuffer_lifecycle.rt | 1＋5 |
| gpu/intern/gpu_storage_buffer.cc／_private.hh | gpu.rt | 6 |
| draw/intern/draw_handle.hh | handle.rt | 2 |
| draw/intern/shaders/draw_command_generate_comp.bsl.hh | indirect_kernel.rt | 4 |
| draw/intern/draw_manager.cc／.hh | manager.rt | 21 |
| draw/intern/shaders/draw_resource_finalize_comp.bsl.hh | resource_finalize_kernel.rt | 5 |
| gpu/opengl/gl_texture.cc／.hh | texture_lifecycle.rt | 11 |
| gpu/intern/gpu_uniform_buffer.cc／_private.hh | uniform_buffer.rt | 4 |
| draw/intern/shaders/draw_visibility_comp.bsl.hh | visibility_kernel.rt | 2 |
| **合计** | **11 个目标文件** | **65** |

本轮重建脚本／临时结果：`/tmp/opencode/eevee-ledger-reconcile.cjs`、`eevee-ledger-reconciliation.json`、`eevee-runtime-remaining.tsv`。它们只筛选账本身份，不代替正文复核；持久状态以本计划为准。Runtime blocker247、Immediate18、private Texture5、递归／生成／native 生命周期缺口继续 blocked。发布分支未同步，不合并、不推送。

## 12. Runtime 原剩余 65 项：只读文本／身份复核补充（2027-01-02）

**范围与边界：** 仅复核原 208 队列精确差集中的 65 个唯一目标定义；目标均已存在，不新增／修改 Host 或 Runtime owner 文件。此补充存于唯一计划，不冒充 Runtime 分支新提交／已回填账本。读到的源正文／声明／宏共涉及 23 个文件；对固定 Blender 提交的 `git diff <固定SHA> -- <这23路径>` 无输出。三工作树仍干净。

**本轮实测分类：** 10 项 C（对应关系）、42 项 M（文本／结构差异）、10 项 G（已知 source-only 身份缺口）、3 项 B（身份仍未定位），合计 65；原差集未查看项为 0。G 与 B **均 blocked**，不计实现完成。M 既包含明确顺序／值／诊断差异，也包含被 driver 声明替代的源操作／类型／控制结构，不把它们全部说成已证实运行错误。

与 owner 既有 143 条独立记录合看：88 correspondence、102 文本／结构差异、15 source-only 身份缺口、3 未定位身份，合计 208。**这不是 205 项完成／仅剩 3 项**：15＋3 身份缺口仍 blocked，102 差异未修，native／生命周期／配置／lowering／链接与执行仍未验。owner 原始账本仍是 143 已分类／65 无新增 identity 行，此处补充不污染它。

| 目标文件（相对 src/eevee/runtime） | 本轮查看 | C | M | G blocked | B blocked |
|---|---:|---:|---:|---:|---:|
| gpu.rt | 6 | 2 | 1 | 2 | 1 |
| handle.rt | 2 | 0 | 2 | 0 | 0 |
| uniform_buffer.rt | 4 | 0 | 0 | 2 | 2 |
| command_execute.rt | 4 | 0 | 3 | 1 | 0 |
| indirect_kernel.rt | 4 | 0 | 2 | 2 | 0 |
| resource_finalize_kernel.rt | 5 | 4 | 1 | 0 | 0 |
| visibility_kernel.rt | 2 | 0 | 2 | 0 | 0 |
| gl_framebuffer_lifecycle.rt | 5 | 0 | 5 | 0 | 0 |
| gl_framebuffer_attachments.rt | 1 | 0 | 1 | 0 | 0 |
| texture_lifecycle.rt | 11 | 1 | 8 | 2 | 0 |
| manager.rt | 21 | 3 | 17 | 1 | 0 |
| **合计** | **65** | **10** | **42** | **10** | **3** |

### 12.1 源路径与命名口径更正

- §11.3 按文件名猜出的 `draw_command_generate_comp.bsl.hh`、`draw_resource_finalize_comp.bsl.hh`、`draw_visibility_comp.bsl.hh` 均不存在；实际源为 `source/blender/draw/intern/shaders/draw_command_generate.bsl.hh`、`draw_resource_finalize.bsl.hh`、`draw_visibility.bsl.hh`。当时表仅作线索，但仍属未经证据支持的拼写，现明确撤回。
- `texture_lifecycle.rt` 的源是 `source/blender/draw/intern/DRW_gpu_wrapper.hh` 的 Texture／TextureFromPool／TextureRef，不是 §11.3 猜的 `gpu/opengl/gl_texture.cc／.hh`。后者对应已核 `gl_texture_create.rt`／`gl_texture_operations.rt` 的不同队列，不能混算。
- `draw_shader_shared.hh` 的 ObjectBounds／`drw_bounds_*` 不在 `draw` namespace 内；host 的 `blender` 开启受 `!GPU_SHADER` 条件约束，GPU/BSL shared 声明保持未限定名。下表不发明 `draw::ObjectBounds` owner。
- 下表源路径均相对 `/mnt/e/projects/blender/source/blender`；目标路径均相对 `/mnt/e/projects/bob-swarm/eevee-rattle-runtime-seventh/src/eevee/runtime`。G 的源范围仅为相关／抽出正文或声明证据，**不是**该目标函数的独立源定义。B 的“未找到”只限明确已读类／公共 API／cc 范围，不推断全 Blender 没有相关实现。

### 12.2 Storage／Handle／Uniform：12 项

| 目标精确范围／项 | 类 | 源精确范围／证据 | 逐项文本／身份结论 |
|---|---|---|---|
| gpu.rt:54 usage_size_set | C | gpu/intern/gpu_storage_buffer.cc:43–47 `StorageBuf::usage_size_set` | assert(size≤allocation) 后 usage_size 写入，两操作顺序保留；BLI_assert 配置／诊断不等于目标 assert!，未验 |
| gpu.rt:55 usage_size_get | C | gpu/intern/gpu_storage_buffer_private.hh:42–45 | 单个 usage_size 成员返回保留；不另冒充 cc:89–92 free wrapper 的正文 |
| gpu.rt:56 id | B | 同 private.hh:28–54 完整类；gpu/GPU_storage_buffer.hh:26–102；cc:32–147 | 目标返回 bridge BufferID；该显式范围无独立 id() 源定义，不假定其他 backend getter 为此身份 |
| gpu.rt:68 free | M | gpu/intern/gpu_storage_buffer.cc:79–82 `GPU_storagebuf_free` | 源 delete → 目标 release→guard／driver.destroy／released 写入；consuming self 的 Drop／native delete 生命周期未验 |
| gpu.rt:69–71 release | G | 同 cc:79–82 free、38–41 基类析构，仅相关证据 | 无独立 release 源方法；guard/destroy/released 是 adapter，不能拿 free／析构范围造源签名 |
| gpu.rt:74 Drop | G | 同 cc:38–41 基类析构，仅相关证据 | 源 `MEM_SAFE_DELETE_VOID(data_)` 不是目标 Drop→release adapter 正文；虚析构／derived/base／owned driver 未验 |
| handle.rt:7–9 ResourceID::new | M | draw/intern/draw_handle.hh:65–69；blenlib/BLI_utildefines.hh:561–570 宏 | 源先 raw=index，再条件 OR／AND 高位；目标一次 aggregate，先无条件低位 mask 再条件 OR；不做数值／执行证明 |
| handle.rt:39 from_handle | M | draw/intern/draw_handle.hh:170；94 构造；87–95 默认成员 | 源嵌套 id_(handle.id_)／默认 count=1 → 目标 allocated(handle,1)／显式聚合；1 有源默认证据但 helper／构造结构不同 |
| uniform_buffer.rt:29 id | B | gpu/intern/gpu_uniform_buffer_private.hh:25–53 完整类；gpu/GPU_uniform_buffer.hh:30–70；cc:40–53／302–374 | 返回 bridge BufferID；显式范围无 id() 源定义，不凭 backend 名猜身份 |
| uniform_buffer.rt:30 size | B | 同 private.hh:25–53；cc:40–48 构造；公共 API | protected size_in_bytes_ 字段／构造写入不是独立 size() 正文；仍 blocked |
| uniform_buffer.rt:38 release | G | gpu/intern/gpu_uniform_buffer.cc:339–342 free、50–53 析构，仅相关证据 | 目标 guard／driver.destroy／released 写入无独立源 release；不能借 delete／data 清理造源方法 |
| uniform_buffer.rt:40 Drop | G | 同 cc:50–53，仅相关析构证据 | Drop→release 不对应源 data safe-delete 正文；automatic derived/base／driver 生命周期 blocked |

### 12.3 Command／Indirect：8 项

| 目标精确范围／项 | 类 | 源精确范围／证据 | 逐项文本／身份结论 |
|---|---|---|---|
| command_execute.rt:65–86 draw | M | draw/intern/draw_command.cc:187–232；.hh:418–421 expansion helper | 全分支已读；front-facing／instance-offset／defaults／batch／资源绑定／procedural／draw 主序保留。helper→比较、IndexRange→tuple／zero、字段／wrapping_add／driver／默认常量接口有结构差异，未漏 draw 分支 |
| command_execute.rt:88–111 draw_multi | M | 同 cc:234–272 | 两个源 buffer 引用移到目标参数；sizeof stride 改为外供 command_stride；first／uint(-1) 链表循环、expansion、负向后正向 draw、next 主序保留；参数／native group ABI 未验 |
| command_execute.rt:143–145 resolve | G | 同 cc:89–126 分支；.hh:171–207 union，仅抽出／声明证据 | 无独立 resolve 源定义；部分 ternary→Late match／reference_id。源 AS／binding-array 直接指针并无 generic reference 条件，不伪造 helper 身份 |
| command_execute.rt:160–163 resource_bind | M | 同 cc:89–126 `ResourceBind::execute` | slot==-1 早退保留；源十 case 原生分派被一次 generic resolve＋gpu.resource_bind 声明替代。sampler 相关性、AS／array 指针读取时点、union／driver lowering blocked，不能称 switch 已实现 |
| indirect_kernel.rt:32–40 command | G | draw/intern/shaders/draw_command_generate.bsl.hh:48–65／69–85，仅抽出正文 | 目标 helper 抽取源两段 field/union 构造并改 enum aggregate；源无独立 command 方法 |
| indirect_kernel.rt:41–49 write_draw_call | M | 同源:37–93 | 源 indexed predicate 在 counter reads 前，目标移入两次 command helper 后；counter read 主序保留。两次 command store 后源 front/back/total 三零写被 counters_reset 声明替代，次序不能保证；省略 source +0 非逐字相同 |
| indirect_kernel.rt:50–54 write_resource | G | 同源:167–173／183–189，仅抽出分支 | custom／plain index 公式有源证据；无独立 write_resource 源签名，driver store 声明不是源实现 |
| indirect_kernel.rt:55–101 command_gen | M | 同源:97–192 全入口；18–21 atomicAddAndGet helper | proto guard／mask／visibility／invisible completion／resource bit循环主序保留；源 facing 两分支 completion 合为分支后一次、is_visible 局部省略、helper 抽出／wrapping_add／driver atomics／入口元数据不同；未截断、未宣称 device 等价 |

### 12.4 ResourceFinalize／Visibility：7 项

| 目标精确范围／项 | 类 | 源精确范围／证据 | 逐项文本／身份结论 |
|---|---|---|---|
| resource_finalize_kernel.rt:11 corners_valid | C | draw/intern/draw_shader_shared.hh:538–541 `drw_bounds_corners_are_valid` | sphere.w != -1.0f → sphere[3] != -1.0，同 predicate／数值；free value function→&self／vector→array 不证 ABI |
| resource_finalize_kernel.rt:12 valid | C | 同源:546–549 `drw_bounds_are_valid` | sphere.w ≥ 0.0f → sphere[3] ≥ 0.0，同 predicate；引用／布局未验 |
| resource_finalize_kernel.rt:13 inner_radius | C | 同源:518–521 ObjectBounds 方法 | corners[3].w → corners[3][3] 单值返回；lane 对应文本保留，不证 GPU layout |
| resource_finalize_kernel.rt:14 inner_radius_set | C | 同源:522–525 ObjectBounds 方法 | 同 row/lane 单赋值；value 改名 radius，native 布局未验 |
| resource_finalize_kernel.rt:32–83 resource_finalize | M | draw/intern/shaders/draw_resource_finalize.bsl.hh:29–93 | 完整正文已读。源 reduce_min:53 在 transform:54／56 前，目标 reduce_min:57 在 transform:54–56 后。源 sphere.xyz 赋值延后、vector 操作改零数组／component loops、handedness 测试重复。ORCO add 后 mul 两写被一个 driver store 替代；常量数值保留不代表数值近似／执行验证 |
| visibility_kernel.rt:26–33 mask_visibility_bit | M | draw/intern/shaders/draw_visibility.bsl.hh:27–39 | view_len 分支／index／bit mask／single-view atomic mask 保留；源 compound AND→显式 driver load/store、atomicAnd→driver atomic，native resource 语义未验 |
| visibility_kernel.rt:34–60 visibility | M | 同源:43–91 | guard 与两 view loops、disabled→inscribed-visible 空分支→bounding false→box false 次序保留，未添加 set-visible。box／sphere／inner-radius／culling.get 字段链被 opaque driver 方法替代；类型／native／入口 lowering blocked |

### 12.5 GL Framebuffer：6 项

| 目标精确范围／项 | 类 | 源精确范围／证据 | 逐项文本／身份结论 |
|---|---|---|---|
| gl_framebuffer_lifecycle.rt:31–36 new | M | gpu/opengl/gl_framebuffer.cc:26–31；.hh:28–52 默认字段 | 源 base ctor 然后 immutable／fbo 写 → 目标 whole wrapper／owned String；**源 context_id_=-1（hh37），目标 context_id=0（rt32）**，明确初值差异，未修 |
| gl_framebuffer_lifecycle.rt:37–46 internal | M | 同 cc:33–58 | context／state／immutable／id／attachment／dirty／w/h/srgb 主序保留；源 set_color_attachment_bit→bool、viewport/scissor interleaved lanes→两数组；先 Self::new 引入上述默认差异；base／native 未验 |
| gl_framebuffer_lifecycle.rt:47–51 init | M | 同 cc:87–98 | 源 context 字段读→额外 driver calls，glGen 输出引用→返回值；bind 在 label 前保留；numeric GL 常量不是源字面，未验证 |
| gl_framebuffer_lifecycle.rt:52–60 destroy | M | 同 cc:60–85 析构 | 两早退、same-context delete／defer、active/default checks／assert／restore 主序保留；字段读→driver、native count/pointer/delete、automatic destructor→consuming method 生命周期不同 |
| gl_framebuffer_lifecycle.rt:61–76 check | M | 同 cc:106–147 | bind／status／八错误标签／COMPLETE 早退／unknown／false 已读；source enum→numeric match 未验。**源 format 字符串及 snprintf256 vs stderr 分支不在目标正文，只委托 report_status 声明**，不能称诊断已覆盖 |
| gl_framebuffer_attachments.rt:28–75 update | M | 同 cc:149–235 | reverse scan／first-color/depth／null detach／cube/layer/whole／depth-stencil break／workaround／dirty/draw/check 主序已核；固定数量→Vec 长度、texture field/query→预存字段。源 size_set 前目标额外 width/height 写；format 与 GL 常量／debug／driver binding 未验，未填实现 |

### 12.6 Texture 生命周期：11 项

| 目标精确范围／项 | 类 | 源精确范围／证据 | 逐项文本／身份结论 |
|---|---|---|---|
| texture_lifecycle.rt:31 TextureViews::new | G | draw/intern/DRW_gpu_wrapper.hh:530–535，仅成员声明 | 源无 TextureViews 类／new 独立定义；目标抽组 view 字段的 Vec／None factory 不计源方法 |
| texture_lifecycle.rt:32–38 TextureViews::free | M | 同源:990–1002 free_texture_views；gpu/GPU_texture.hh:906–912 宏 | mip→layer→stencil→range→两clear 类别次序保留；**源 free 后 null，目标 take 在 driver free 前清空**，每 view 调用／清空次序不同 |
| texture_lifecycle.rt:45–47 TextureFromPool::new | M | DRW_gpu_wrapper.hh:1074；530–538 base；1069–1071 pool | 源 borrowed name/base/default pool→目标 driver／views／owned String／debug 参数；allocation／NonMovable／base constructor 未验 |
| texture_lifecycle.rt:48–72 acquire_impl | M | 同源:1214–1269 | 源 width/height/depth 三短路 calls→单 dimensions；reuse +1／false、release、pool／h==0→cube→d==0→layered→3D 主优先级保留。源 cube-array(w,h,...) 被 generic request/driver 代替，参数映射未实现；tx 写移到分支后，debug helper 未验 |
| texture_lifecycle.rt:73–78 release | M | 同源:1170–1179 | 源 views-free→pool release→texture null→pool null；目标 texture.take／pool.take 在 pool driver release 前，明确写／调用顺序差异 |
| texture_lifecycle.rt:79–81 retain | M | 同源:1182–1185 | -1 值保留；源单 pointer dispatch→两个 Option.unwrap＋driver 调用；额外校验／原生 refcount 未验 |
| texture_lifecycle.rt:82–87 swap | M | 同源:1188–1192；979–987 base swap | 源 tx→name→stencil→range→mip→layer→pool；目标 texture→pool→整views→name，明确 swap 次序差异；driver/debug 不交换不证明互换性 |
| texture_lifecycle.rt:90 Drop TextureFromPool | C | 同源:1077–1080 | 立即正文都是单 release 调用；**不**认证被调 release、automatic Texture base 或 owned driver 生命周期 |
| texture_lifecycle.rt:96 TextureRef::new | G | 同源:1272–1274 defaulted declaration；530–538 base evidence | 源 defaulted constructor 无显式正文；目标 new(driver)/views 不计独立源实现，base name／default/lifetime blocked |
| texture_lifecycle.rt:97–102 wrap | M | 同源:1281–1286；blenlib/BLI_memory_utils.hh:335–342 | 源 assign_if_different 仅 changed 时写；目标无条件 texture 写后 old/new compare 再 free。same-value extra 写／ID vs pointer／Option 未验 |
| texture_lifecycle.rt:105 Drop TextureRef | M | 同源:1276–1279 derived；600–603 base；970–974 free | 源 derived 仅 null 后 automatic base 再 free/views；目标 Drop null 后显式 views.free 把 base cleanup 提前到同 adapter，native/driver 生命周期未验 |

### 12.7 Manager：21 项

| 目标精确范围／项 | 类 | 源精确范围／证据 | 逐项文本／身份结论 |
|---|---|---|---|
| manager.rt:94–100 new | M | draw/intern/draw_manager.hh:143 明确空 ctor；129–140 默认成员 | 源真实空 ctor／成员默认→目标 extra group-size>0 assert、driver/config/vector 初始化。源 literal defaults 有证据，但不认证省略的 buffer/map 构造；未造空替代实现 |
| manager.rt:101–104 hold_texture | C | 同 .hh:312–317 | 非null／Some 才 append／push，单操作次序，无 extra ref increment；native ownership／Vec allocation 未验 |
| manager.rt:105–108 release_acquired | G | draw/intern/draw_manager.cc:60–65 begin_sync 局部；36–42 析构，仅相关证据 | 无独立源 helper；抽出 begin_sync free loop+clear，source destructor 无显式 clear，不伪造 helper 签名 |
| manager.rt:109 resource_handle_count | C | 同 .hh:345–348 | 单 resource_len 成员返回；const→&self／uint→u32 ABI 未验 |
| manager.rt:110 fingerprint_get | C | 同 cc:218–222 | sync_counter OR uint64(resource_len)<<32 公式次序保留，目标显式 u64 cast；不是数值证明 |
| manager.rt:111–128 begin_sync | M | 同 cc:44–91 全正文／预处理 | atomic+=2→fetch_add+wrapping_add；swap／trim／release／clear／zero／object／identity 主序保留。**三个源 memset（0xF0/各自长度）只被单 poison_sync_buffers 声明承接**；source config→外供bool、identity matrix/resource_handle→driver，未认证实现 |
| manager.rt:129–148 end_sync | M | 同 cc:161–195；draw/intern/draw_defines.hh:37 | debug/load/layer-sync/push/submission/shader/bind/dispatch/barrier/end 主序保留。**源固定 DRW_FINALIZE_GROUP_SIZE=64，目标任意外供 >0 group size**；source shader binding-name查询／current calls 隐到 driver，未修／未认证 |
| manager.rt:149–154 debug_bind | M | 同 cc:197–208 | null guard／bind／conditional barrier保留类别；DebugDraw getter链→单 driver，slot 参数消失；source #ifndef→runtime bool，config/native binding 未验 |
| manager.rt:155–158 resource_bind | M | 同 cc:210–216 | 四 bind 类别顺序保留；native buffers/current/slots 参数仅委托 driver 方法，声明不是实现 |
| manager.rt:159–164 compute_visibility | M | 同 cc:239–252 | **源 developer/U/v3d/debug-mask freeze 表达式移为外供参数**；assert_msg 文本消失，field fingerprint写→setter；view.bind／compute次序保留但 bounds/infos args隐藏 |
| manager.rt:165–167 ensure_visibility | M | 同 cc:254–259 | condition→compute 主序保留；field→getter、追加freeze参数，下层源配置表达式缺口仍在 |
| manager.rt:168–176 generate_commands | M | 同 cc:261–283 PassMain | empty guard保留；多次 fingerprint_get 缓存一次；两个 assertion predicate保留但 messages丢失。headers/commands/visibility/words/view_len/custom具体源实参仅委托 generate_main 声明，未认证 |
| manager.rt:177–180 generate_sortable | M | 同 cc:285–293 PassSortable | empty→sort→generate 主序保留；source static_cast PassMain→泛型 P，无 native overload 证据 |
| manager.rt:181–186 generate_simple | M | 同 cc:295–306 PassSimple | empty/assert/fingerprint/generate序保留；diagnostic message、headers/commands/sub_passes 原实参隐藏于 driver/generic，未认证 |
| manager.rt:187–191 warm_shader_specialization | M | 同 cc:308–315 PassMain；317–324 PassSimple | 两具体源重载均读，合为一个 target泛型；源默认局部 state→opaque recording_state call＋driver实参；不把两源正文重复计目标队列 |
| manager.rt:192–206 submit_only | M | 同 cc:326–357 | 源五条 assert_msg 改目标三条 assert（两组&&），messages丢失／fingerprint缓存。debug→state→inverted→view bind→drawbuf→resource→submit→cleanup类别主序保留，driver/defaultstate/lifetime未验 |
| manager.rt:207–214 submit | M | 同 cc:359–376 PassMain | 源 inline view compare/compute改 ensure_visibility helper；pass compare/generate/submit_only主序保留；freeze外供／泛型 dispatch未验 |
| manager.rt:215–218 submit_sortable | M | 同 cc:378–387 PassSortable | empty→sort→submit保留；static_cast／native overload被泛型／外供freeze代替 |
| manager.rt:219–229 submit_simple | M | 同 cc:389–411 bool；draw/intern/draw_pass.hh:499–505 helper | !has_generated_commands→manager_fingerprint==0 有源 helper证据；generate/debug/state/inverted/drawbuf/resource/submit/cleanup序保留；defaultstate与field→driver、泛型/type/lifetime未验 |
| manager.rt:230–234 submit_simple_view | M | 同 cc:413–424 View | empty/debug/view.bind/submit(pass,is_inverted)即刻主序保留；generic named call替换native overload。嵌套第二debug也在源bool重载，不能误判extra |
| manager.rt:237 Drop | M | 同 cc:36–42 | source仅texture free loop；target release_acquired多helper/driver＋显式vector.clear（源automatic成员析构在后），owned driver生命周期未验 |

### 12.8 后续边界

新增本轮 13 项没有独立源身份（10 G＋3 B）；与历史 5 source-only 合看，原队列 18 身份问题继续 blocked。只有 source-only 载体／声明／抽出范围的，不能因“已看过”升级为实现 complete。明确值／顺序／诊断问题继续只登记：GL context_id 初值、ResourceFinalize reduce_min／sphere赋值时点、Texture take/free/release/swap写序、Manager 固定group-size／源配置表达式／多assert诊断、Command原生十case委托等均未修。

临时独立说明与哈希载体：`/tmp/opencode/eevee-runtime-readonly-review.cjs`、`eevee-runtime-readonly-review.json`，65 项每项都有目标文本hash／相关源范围hash、完整人工说明；哈希只固定所读文本，不证明编译／ABI／执行。持久逐项结论以本节为准。禁止跨 owner 修复仍有效；D8/D10/D11、Runtime blocker247／Immediate18／private Texture5／递归／生成／native生命周期不因本轮查看而解除。未编译、测试、渲染、合并或推送。

### 12.9 三个未定位身份与 native 生命周期：扩展只读证据

§12 的计划表、临时报告与原65差集已重新对照：65条唯一目标／分类／11文件分组闭合，92个相关源范围的文本与hash一致；23个源文件对已验证固定SHA的diff为0。这只是范围／文本／账本一致性核验，不是重新证明所有正文或执行。

新增明确已读范围（路径相对 `/mnt/e/projects/blender/source/blender`）：

| 源精确范围 | 相关证据与身份边界 |
|---|---|
| gpu/opengl/gl_storage_buffer.hh:22–56 | GLStorageBuf 的 ssbo_id_ 是 private GLuint 字段；完整类无 id getter，字段不冒充方法 |
| gpu/opengl/gl_uniform_buffer.hh:20–41 | GLUniformBuf 的 ubo_id_ 是 private GLuint 字段；完整类无 id／size getter |
| gpu/vulkan/vk_storage_buffer.hh:22–77 | vk_handle:51–54／resource:55–58／device_address_get:59–62／size_in_bytes:64–67 是真实 backend 方法，接收器／native类型／底层 buffer 不等于 generic BufferID |
| gpu/vulkan/vk_uniform_buffer.hh:19–72 | vk_handle:41–44／resource:45–48／device_address_get:49–52；**size_in_bytes:54–57 为真实独立方法，返回 size_in_bytes_**，不能再作全Blender无size getter说法 |
| gpu/metal/mtl_storage_buffer.hh:26–96；.mm:453–506 | get_metal_buffer:453–500 包含五类storage source选择、assert／debug-use，返回 MTL native handle；get_size:502–506 先assert(this)再返回字段，不是仅凭名字可借用的generic身份 |
| gpu/metal/mtl_uniform_buffer.hh:24–52；.mm:170–184 | get_metal_buffer 有非null检查／debug-use／nil分支；get_size:180–184 **真实定义**先assert(this)再返回size_in_bytes_ |
| gpu/opengl/gl_storage_buffer.cc:26–56；gpu/opengl/gl_uniform_buffer.cc:25–34 | 两真实derived构造／析构已读；storage析构依次fence、conditional unmap、read buffer、ssbo free；uniform析构free ubo，随后automatic base清理仍是不同层 |

**逐身份不升级：** `gpu.rt:56 id` 与 `uniform_buffer.rt:29 id` 返回 driver.allocate 得到的 `BufferID { raw: u64 }`；上述 VkBuffer／MTLBuffer／私有GLuint不是同一类型或独立generic源方法证据。`uniform_buffer.rt:30 size` 有新相关候选 VKUniformBuffer::size_in_bytes、MTLUniformBuf::get_size，但目标 provenance 指向 generic UniformBuf 基类／API，未给 backend 身份、receiver或bridge映射；MTL额外assert也不在目标正文。故三项继续B blocked，不凭同字段返回式挑选源owner，不推断全Blender不存在相关getter。

目标补查 `gpu.rt:5–8／23–56`、`uniform_buffer.rt:7–30`、`gl_uniform_buffer.rt:5–10／26–39／76–78`、`gl_storage_buffer.rt:18–43／137–148`。在 `src/eevee/runtime` 精确搜索未见 StorageDriver／UniformGPU／GLCalls／StorageGL 的 `impl … for …`；这是该范围的lexical缺口，不证明全仓无宏生成／外部实现。GL backend的显式 consuming destroy(gl) 与 generic Drop→release/guard/destroy/flag 之间未绑定automatic owning driver；native derived/base staging destruction、deferred释放与bridge身份仍blocked。**原208合看分类仍88／102／15／3，不增加完成数，不解除18身份问题。**

新增只读报告 `/tmp/opencode/eevee-readonly-followup.json` 包含上述全文范围及hash；与下节Host补充共涉及16个源文件，对固定SHA diff为0。Runtime owner代码／两本账本保持原样。

## 13. Host 原始记录身份重建与 World 整文件只读补充（2027-01-02）

### 13.1 原2216 cohort已逐记录重建，但不等于正文已审

§11.2 当时“没有重建原队列”是历史快照，本轮补足身份集合而非静默改写。历史提交 `c6e8b6cdfd253152497579e33d9ade430299d62e` 与当前 `88d02ba38520129b26e209575c2b70cf04136941` 均先经 `git cat-file -t` 验证为commit；历史 `docs/eevee/host-items.tsv` 恰2262行、2216 complete。该历史位置与 host-progress.md:3435–3439 的首次final-pass baseline一致。

不用“源文件＋item＋目标文件”三列当唯一身份：历史有32组同键记录，原三列裸匹配不能闭合名称修订。采用**历史完整 source_file／source_item／target_file／原evidence**作记录键，实测2262唯一；对当前记录要求源／目标不变、原evidence逐字保留、item相同或当前evidence保留字面prior item；provenance变化也须保留原SHA。实测每个历史记录恰一个候选，2262对2262一一对应、无遗漏／歧义／重复消耗，70个名称修订均保留旧item与原provenance。不是只凭当前行位置假定稳定，亦不是将同源方法的声明／字段／fragment合成一项。

| 身份集合口径 | 实测 |
|---|---:|
| 历史全部记录／当前逐记录匹配 | 2262／2262 |
| 历史complete cohort | 2216 |
| cohort当前状态 | 2214 complete＋1 diagnostic-macro-missing＋1 native-only |
| cohort有final-pass标记 | 204＝202 complete＋上述2非complete |
| cohort无final-pass标记 | 2012，均当前complete，分布于63个源文件 |
| 历史非cohort | 46，无final-pass标记，保持单独范围 |

历史TSV文本SHA256为 `4fda6c51f2186ac6be0511c3e1241843ddce9455034a61d77295943d6440f6ce`；当前为 `6cc9f8ec2e4c87232194f4af880908713aa9771538466789b4eda7a0881d4d2d`，当前文件与该HEAD的blob文本一致。哈希固定账本，不证明正文完成。

**措辞边界：** 2012是“无final-pass标记的原记录”，不是2012独立方法／缺实现，也不能说从未看过（World写序／MotionBlur缺陷等已有未finalized只读记录）。本轮身份重建增加0个owner final-pass、增加0个已实现方法；全Host人工正文范围仍未完成。D1–D7／native依赖不因集合闭合消失。

临时可重建载体 `/tmp/opencode/eevee-host-original-cohort.cjs`、`eevee-host-original-cohort.json`、`eevee-host-no-final-pass-mark.tsv`；保留2262逐条原／当前身份与2012精确集合，owner账本未回填。

### 13.2 World：两源／一目标整文件核对

完整读取固定源 `source/blender/draw/engines/eevee/eevee_world.hh:1–134`、`eevee_world.cc:1–175` 与目标 `/mnt/e/projects/bob-swarm/eevee-rattle-host-sixth/src/eevee/host/eevee_world.rt:1–105`。目标17函数／1外层布局均有明确来源或原复核证据；本轮只是文本核对，不认证native类型／指针／Option／借用／生命周期／callee实现。

World原cohort有30条记录。已有final-pass5条（账本333–336四正文＋339外层布局）整文件重读但不重计；本轮对13条无标记的独立函数记录追加说明：8 C／5 M。余12＝6字段记录＋6声明记录，仅保持各自声明／布局落点，不借已读布局或同源cc冒充12个新增实现。**owner仍204有标记／2012无标记；此13补充未回填、未将2012减成1999。**

以下“记录行”指当前 `docs/eevee/host-items.tsv` 的精确行；目标范围相对上述Host工作树，源范围相对 `/mnt/e/projects/blender/source/blender/draw/engines/eevee`。C仅即刻文本对应，M含结构差异／未证实adapter，不把M一概称运行错误。

| 记录行／源项与范围 | 目标精确范围 | 类 | 逐项说明 |
|---|---|---|---|
| 316 World构造，eevee_world.hh:62；默认字段39–59 | src/eevee/host/eevee_world.rt:18–24 construct_in_place | M | 真实空user body＋inst引用；九成员declaration-order默认有源证据。目标placement/write_field/new/default_construct、out／pointer签名结构不同；无猜值，不认证partial-init／exception／automatic构造 |
| 337 World::sync，eevee_world.cc:61–139 | src/eevee/host/eevee_world.rt:50–79 | M | update/handle/wait=true、volume先行、studio/sky/absorption/scene、override、ntree先于第二black-world替换、original/probe/sampling、failed重试/queued早退/ready、manager/opacity/blur/background→world均有正文。pointer→Option／field调用／opaque assign_if_different／借用不同；未发现新省略call或默认成功，不认证callee |
| 338 World::sync_volume，eevee_world.cc:141–171；private声明hh120–121 | src/eevee/host/eevee_world.rt:81–93 | M | **既知差异重核，不新增缺陷**：cc162连赋值写scatter→absorption→volume，rt90显式写volume→absorption→scatter。其余success查询顺序、always volume pipeline sync、current-or-prior world_sync保留；private→nonpub；未修、不凭相同false证明无影响 |
| 319 has_volume，eevee_world.hh:68–71 | src/eevee/host/eevee_world.rt:95 | C | 同has_volume_单成员返回；public→pub，const→&self；bool ABI未验 |
| 320 has_volume_absorption，eevee_world.hh:73–76 | src/eevee/host/eevee_world.rt:96 | C | 同has_volume_absorption_单成员返回，无新增guard/default；native未验 |
| 321 has_volume_scatter，eevee_world.hh:78–81 | src/eevee/host/eevee_world.rt:97 | C | 同has_volume_scatter_单成员返回；const／借用／bool lowering未验 |
| 322 is_ready，eevee_world.hh:83–86 | src/eevee/host/eevee_world.rt:98 | C | 同is_ready_单成员返回，非driver成功替代；native未验 |
| 324 sun_angle，eevee_world.hh:90–93 | src/eevee/host/eevee_world.rt:99 | C | scene_world_get后同sun_angle字段返回；无属性默认值发明，pointer/callee未认证 |
| 325 sun_shadow_max_resolution，eevee_world.hh:95–98 | src/eevee/host/eevee_world.rt:100 | C | 同调用后sun_shadow_maximum_resolution返回；target名与源方法名一致，float/borrow未验 |
| 326 sun_shadow_filter_radius，eevee_world.hh:100–103 | src/eevee/host/eevee_world.rt:101 | C | 同调用／字段返回；native属性与helper实现未验 |
| 327 sun_shadow_jitter_overblur，eevee_world.hh:105–108 | src/eevee/host/eevee_world.rt:102 | C | 同调用／字段返回，不加数值近似或缺省值 |
| 328 use_sun_shadow，eevee_world.hh:110–113 | src/eevee/host/eevee_world.rt:103 | M | 源bool return中的flag位与后隐式转换→目标显式 !=0；symbol/call序保留，表达式结构不同、不证bool/enum lowering；源flag在DNA_world_types.h:63有定义 |
| 329 use_sun_shadow_jitter，eevee_world.hh:115–118 | src/eevee/host/eevee_world.rt:104 | M | 同上显式nonzero转换；保留WO_USE_SUN_SHADOW_JITTER符号，源DNA_world_types.h:64，不凭位值相似证明执行 |

已有5条重读范围：333 cc24–29→rt27–29 destructor-body；334 cc31–39→rt31–37 default_world_get；335 cc41–44→rt39–41 scene_world_get；336 cc46–59→rt43–48 sun_threshold；339 hh33–129 own字段39–59→rt8–15外层布局。源destructor private默认world free与target destruct_body仅立即正文对应，automatic Drop未绑定；源sun_threshold明确避免未初始化Lookdev intensity，无补初值。引用／Option可能包raw-null／BKE分配释放仍未认证；不以重读刷新完成数。

12条不升级记录：310–315为hh45/48/51/53/55/57六字段，其布局与初始化证据在rt11–13／20–22；317/318/323/330/331/332为hh63/66/88/121/125/128六方法声明，正文分别位于已读cc24–29/61–139/46–59/141–171/31–39/41–44。声明与正文仍是不同账本记录，不双计函数实现。无新源方法缺失结论，不删除任何记录。

临时13条说明／整文件与相关源hash见 `/tmp/opencode/eevee-readonly-followup.cjs`、`eevee-readonly-followup.json`；Runtime＋Host补充16源文件对固定SHA diff为0。仅本计划新增持久状态；三owner工作树干净，未编译、测试、渲染、合并或推送。World写序、Sphere可见性／提取、MotionBlur残留／可见性、Film析构及诊断宏缺口仍未修。

### 13.3 本轮收尾与继续范围

最新补充已重新读取；`eevee-plan-followup-check.json` 记录13条表与报告源／目标范围／分类一致，67个补充范围文本／hash一致，cohort两账本hash一致；三HEAD先验证commit类型、工作区status均为空。它与 `eevee-plan-section12-check.json` 都只是文本／账本一致性screen，不是项目测试或证明。

继续Host时，以已重建2012无标记精确身份集合按源文件归并，整文件读取正文／签名／字段可见性，新增只读说明仍只存本计划；World13说明单独保留、不重复当新增复核，也不扣owner的2012。Runtime原65差集已查看完，三个B的backend线索已扩展仍blocked，无新身份／bridge证据时不以相似方法重复冲高分类。Debug无新证据不重试；Shader本轮已复核文件不盲目重跑转写脚本。只读范围／不跨owner／不编译测试渲染／不合并推送／不宣称执行1:1均不变。

## 14. 用户明确授权同步发布到 humanoc / eevee-render（2027-01-02）

### 14.1 授权变更与提交前边界

用户随后明确要求“提交推送到远程”，并纠正目标为“之前就是推送到eevee-render分支”。因此，§2 C4及§3、§11–13的“不推送／发布分支未同步”保留为此前阶段的真实历史；**本轮仅授权把既有研究成果同步、提交和推送到 `layola13/humanoc` 的 `eevee-render` 分支**。不修改main、不合并bob的研究分支历史、不改owner文件、不恢复转写或修复，不解除不编译／不测试／不渲染／不宣称执行1:1等约束。

最初依三个owner的origin配置尝试推送到 `bndrwe/bob`，先因HTTPS凭据未接入失败；临时使用现有gh凭据后，GitHub明确403拒绝。当前账号layola13对该仓只有pull权限，无push权限；远程三研究分支未创建。用户指定humanoc后，查到该仓push权限为true，目标远程 `eevee-render` 与本地提交前HEAD同为 `e5cf89302131626911e843b58d7c74dc3ecea7e0`。未修改任何远程URL或全局凭据配置。

### 14.2 本轮同步来源与文件口径

下列来源与发布前HEAD均先经 `git cat-file -t` 确认为commit；三owner与发布工作树在同步前status均为空。

| owner | 本轮来源HEAD | 同步范围 | 文件数 |
|---|---|---|---:|
| Host | `88d02ba38520129b26e209575c2b70cf04136941` | docs/eevee；src/eevee/host | 59 |
| Shader | `f31f6aeda4bf6dc481c3d1739bef0c0e6c73a20a` | docs/eevee；src/eevee/shaders | 156 |
| Runtime | `e141950ed29a4e0368a73a3aea9c33dcf8050543` | docs/eevee；src/eevee/runtime；src/eevee/data；tools/eevee | 310 |
| coordinator | 本计划的提交前存档 | docs/eevee/eevee-render-plan.md | 1 |

525个owner文件＋1个计划存档＝526个清单文件，落在发布树 `research/eevee-render/`，不接入humanoc应用、构建或官方bob子模块。同步前逐文件字节比较：509相同、6修改、11新增；旧清单515个文件均仍在当前集合，无历史独有项、无需删除。修改为Host三份账本／历史说明、Shader两份账本／历史说明、Runtime runtime-items.tsv；新增为Shader五份整文件清单＋四份转写源码、Runtime runtime-inventory-gap.tsv、计划存档。仅同步现成文本，未运行LUT工具、未生成数据。

`snapshot-files.tsv`按同步时实际字节数／行数更新；README追加最新来源与状态，原停止时来源／结论保留为历史。许可仍为新增编排MIT、Blender派生内容GPL-2.0-or-later；版权、固定Blender来源SHA和原始证据不改。`/tmp/opencode/`临时脚本／报告不纳入本次发布；持久结论在本计划中，发布副本仅是该时点存档，不建立第二个独立状态源。

同步核对脚本 `/tmp/opencode/eevee-release-sync.ml` 使用OCaml 4.14.1，仅做目录／账本／文件内容与清单核对，不是项目测试。现有Git hooks仅sample，无自动构建hook；仓库唯一Action的push仅监听main，本轮不手动触发workflow。最终提交／推送结果以后续Git返回与远程ref核对为准，不把提交前准备写成推送成功。

### 14.3 同步后提交前核对

同步后526文件均与对应owner或本计划逐字节相同；清单路径唯一、字节／行数一致、无历史路径丢失。清单行数含未以换行结尾的末行，因此 defines-remaining.md 在字节不变时从旧26行计为27行，不是源码修改。三owner仍干净；发布变更仅位于research/eevee-render，共20文件（6同步修改＋11新增＋README／AGENTS／snapshot-files三说明或清单更新）。`git diff --check`无输出。上述为发布内容核对，不是编译、测试或执行验收；提交后的成功／失败记录只追加到本机唯一计划，发布计划副本保留该提交前时点，避免自引用commit。
