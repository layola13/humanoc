# 线8 眼位拟合 + human_full 整合

> **口径变更（2026-12-30，见 AGENTS.md「人模口径」）**：
> 整身一张皮、禁止切 / CSG、五官在皮上，仅眼球 / 牙 /
> 头发独立；眼位拟合的对象是眼球槽位（左 / 右）相对单皮
> 眼窝（皮面 morph）的放置，此口径不变。`human_full`
> 后续按单皮 + 三槽位重组，其中 face_parts 独立五官部件
> 的并入是待重组残余（face_parts 路线已废弃、仅历史
> 实验），未重组前不冒充已按新口径完成。

范围：只改 `examples/human_full/gen.ml`（+ 其生成的
`human_full.humanoc` 头注释）；`examples/eye/` 未改（眼部件
仍按眼例自身的 63 mm IPD 烘焙，human_full 侧重新放置）；
不改共享代码、不动 bob、不 commit/push（协调者统一收）。

## 之前的问题

- 眼位 from head-band bbox：`eye_z = crown-99mm`，
  `eye_y = 眼带最前 y + 15mm`，x 直接用眼例烘焙的
  ±31.5 mm。实测后果：cornea 前点 y=-136.4 mm，比眉弓
  前面（-132.2 mm）还突出 4 mm，眼球整体前凸、偏高
  （z=crown-99 mm）、偏宽（IPD 63 mm）。
- scalp cap 只平移到 head-band 中心（y≈-55 mm、冠对齐
  +8 mm），mannequin 椭球半径 (85,95,115) mm 未对
  mpfb 头颅做任何贴合：cap 横向比颅骨宽 15 mm，
  发丝前缘压到额头前方 5 mm、后缘与枕骨齐平易穿插。

## 拟合方法

### 眼位：CC0 landmark 先验 + body GLB 眼窝测量

1. **Landmark 先验（CC0 数据）**：`$MPFB_DATA/rigs/standard/
   rig.default.json` 的 `eye.L/eye.R` 骨，head =
   `joint-l/r-eye` cube 中心（与
   `mesh_metadata/basemesh_vertex_groups.json` 的
   `helper-l/r-eye` 眼球 helper 中心重合，探针实测：
   base.obj 中两者 bbox 中心一致），tail =
   `joint-*-eye-target`。经与已声明 23 骨相同的
   rig->body 均匀缩放/平移（scale=0.9592，rig 高
   1.624 m -> body 高 1.557 m）变换到 body 坐标。
   眼骨本身仍不声明进 project，只作拟合先验。
2. **眼窝开口测量（body GLB 几何）**：在 landmark
   周围窗口（|x| 自 |lx|-19 mm 起 44 mm 宽、z 自
   lz-22 mm 起 46 mm 高，2 mm 网格）对 body 三角面
   做 +Y 射线求首个命中深度。首命中比 landmark
   中心深 8 mm 以上（射线穿过睑裂进入头内）或无命
   中的格 = 眼窝开口；其余为皮肤。开口质心给
   x/z，皮肤格在开口 bbox 外扩 4 mm 内的前深中位
   数给 rim 深度，质心上方 12 mm 处前深给眉弓深度。
3. **拟合中心**：x/z = 左右开口质心对称平均；
   y 使 cornea 前点 = rim 中位深度 - 2 mm（略凸于
   睑缘平面），并断言其仍凹于眉弓之后；
   centre_y = cornea_front + globe_r(13.09 mm) +
   cornea_bulge(0.55 mm)，后两者镜像 eye gen.ml。
4. **朝向**：眼部件烘焙时已按 63 mm IPD 在注视距离
   （默认 3.1 m，`HUMANOC_EYE_FIXATION_M`）内聚
   yaw；拟合后绕拟合中心绕 Z 轴补
   `atan(31.5mm/fixation) - atan(fit_x/fixation)`
   的 yaw 差，使双眼仍注视相机。rig 眼轴
   （target cube 方向）实测打印但不跟随（见残余）。
5. **护栏（大声失败，不静默降级）**：开口格 <10、
   开口尺寸超 [10,34]x[1,18] mm、质心距 landmark
   x/z 超 8 mm、拟合 y 距 landmark y 超 8 mm、
   cornea 不凹于眉弓，任一触发 gen 直接失败。

### Scalp：椭球对椭球各向异性贴合

- 测颅骨：body 顶点在冠下 90 mm 内的 bbox（耳上，
  宽度是颅骨非耳/颊）：rx、ry、centre_y。
- hair_a 的 scalp 椭球中心 (-0.30, 0, 1.45)、半径
  (85,95,115) mm（groom_bake `scalp_radii_mm` 场景序）。
- 拟合半径 = 测得颅骨半径 + 6 mm 间隙；中心 y =
  颅骨 centre_y，中心 z 锚在拟合眼高，拟合 rz 达
  冠上 6 mm。发丝顶点按三轴缩放变换，法线用逆
  缩放变换并归一化。缩放超 [0.6,1.4] 大声失败。

## 测量值（variant A body，gen 每跑打印）

```
eye fit eye.L: landmark (0.0277, -0.1133, 1.4524)
  rig-axis yaw_out=2.68deg pitch_down=4.45deg
  socket opening 34 cells 20.0x6.0mm
  centroid (0.0289, 1.4507) rim_y=-0.1244
  brow_y=-0.1322 cheek_y=-0.1236   (eye.R 镜像同值)
eye fit: centre (+/-0.0289, -0.1128, 1.4507)
  IPD=57.8mm (baked 63.0, landmark 55.4)
  delta_vs_landmark (1.2, 0.5, -1.6)mm
  cornea_front=-0.1264 rim=-0.1244 brow=-0.1322
  fixation=3.10m yaw baked=0.582deg fitted=0.534deg
  correction=-0.048deg
scalp fit: cranium centre_y=-0.0477 radii (0.0700, 0.0924)
  crown=1.5572 eye_z=1.4507
  -> hair centre (0, -0.0477, 1.4507)
  scales (0.894, 1.036, 0.978)
  fitted radii (0.0760, 0.0984, 0.1125)
```

即：眼位由 (±31.5, -122, crown-99)mm 修到
(±28.9, -112.8, crown-106.5)mm，cornea 前点由
-136.4 mm（凸出眉弓）退到 -126.4 mm（凸于睑缘
2 mm、凹于眉弓 5.8 mm）；拟合中心与未变形 rig
landmark 三轴差 ≤1.6 mm，两条独立来源互相印证。
拟合后部件 bbox 实测：cornea_l y[-126.4,-124.7]mm、
iris_l 中心 x=28.8 mm z=1.4507、hair 包络
x±88 mm y[-140.8,+56.0]mm 顶 1.568 m（原
x±99 mm y[-145.2,+44.8]mm）。

## 验证

- `ocaml gen.ml`（cwd=examples/human_full）跑通，
  打印上表拟合值；gen.ml 849 行（≤1000）。
- render：`ocaml tools/humanoc.ml render --project
  examples/human_full/human_full.humanoc --out
  build/examples/human_full --fast --size 854x480
  --frames 150 --fps 30 --render human_full.gif`
  —— `verify ok (20 parts, 2 lights)`，
  `render ok: build/examples/human_full/human_full.gif`，
  bob JSON `"ok":true`，GIF 854x480、3,177,848 字节，
  全部 20 部件 watertight。（首跑因 VM 重启被
  SIGTERM 中断、次跑在 8 线高负载下排队约 71 分钟
  才完成，与本改动无关；bob 自报 trace 19.3 s。）

## 残余 blocked / 近似（登记，不冒充）

- 眼骨（eye.L/R 及面部骨）仍未声明进 project，
  眼/发部件刚性绑 head 骨，body 头部自动权重变形
  时仍可能有小相对漂移。
- rig 眼轴（外偏 2.68°、下俯 4.45° 的 target cube
  方向）只测量打印；注视仍按相机 fixation 瞄准，
  未跟随 rig 轴（跟随会双眼外斜看向地面，与本场
  景注视意图冲突；若要解剖静息眼位再切换）。
- 眼球直径固定 26.18 mm（eye 例参数），未按眼窝
  开口（20x6 mm 睑裂）缩放；lid 壳与 body 眼睑
  仍相交（同肤色，静态睁眼近似），blink/gaze 动画
  无 bob 表面（原 ledger 不变）。
- landmark 经均匀缩放，未按 morph 逐骨拟合；
  x/z/y 已由 morphed body 的眼窝测量修正，landmark
  只作先验与交叉校验（差 >8 mm 大声失败）。
- scalp 是椭球级贴合：发根未重解、未投影到 mpfb
  头皮表面、未 root-bound 到 body 顶点；锁宽/发长
  随 cap 三轴缩放（x 缩 0.894 最明显）。
  coverage/volume/part/curl groom 键仍未被
  groom-bake 消费（原 ledger 不变）。
- 其余原 ledger 不变：body 参数固定 clothing
  variant A、眼纹理烘焙/blink/gaze/fur()/布料模拟
  无 project 表面、显式蒙皮权重无 bob 导入面、
  手指/脚趾/面部骨未声明、无牙/舌/眉/睫毛/胡须。

## 文件

- `examples/human_full/gen.ml`：拟合实现 + 头注释
  ledger 更新。
- `examples/human_full/human_full.humanoc`：gen 重写
  的头注释（骨骼/部件行不变）。
- `docs/tracks/line-eye-fitting.md`：本文。
- 生成物（*.glb、clothing.fit、build/ 下 gif）不进仓。
