# FAST_TEXTURE — material texture 接包全链（线2，2026-12-31）

bob traced 是唯一验收真相；本链只让 GPU/fast 帧消费
Extract 已声明的 bob mat() 纹理面（texture=/rough=/
bump=/normal=/tscale=/uv=），fast 帧永不进 preview/
画廊/相似度台账/verify。

## 链路

1. **Extract**（hb_render）：`ExtractedMaterial` 带
   texture/rough_tex/bump_tex/normal_tex/
   texture_tscale/texture_uv（全 Option，未声明=None，
   不发明默认）；validate 走 hb_plugins_bob
   surface_spec::validate_texture（相对 .png/.hdr、
   tscale∈(0,100]、无图带 tscale/uv 拒绝）。
2. **包格式** humanoc-gpu-scene/2 材质 additive 组：
   textureFile/roughTex/bumpTex/normalTex/
   textureTscale/textureUv，恒整组发出、null=未声明；
   旧包整组缺失读无图，partial 组大声拒
   （hb_render texture_face gate + hb_gpu scene_texture
   镜像规则）。
3. **exporter**（hb_cli gpu_scene_export）：纹理字段
   直抄，GLB 与图片去重拷贝到 scene.json 旁，缺失
   大声拒。clearcoat 等未接面仍拒。
4. **消费**（hb_gpu）：GLB TEXCOORD_0 → 顶点 uv
   （stride 44，uv offset 36；每 primitive 都有才
   has_uv）；PNG 解码（zlib stored/fixed/dynamic
   Huffman、五 filter、gray/gray+alpha/RGB/RGBA/
   palette+tRNS、8/16-bit 取高字节）；确定性 shelf
   atlas（pad 2 edge-replicate，上限 4096 溢出大声）；
   scene uniform 尾 texMaterials[64]（offset 5264，
   SPIR-V member12，clearcoat member11 @10384 在其
   后；每条 80B：base/rough/bump/normal rect vec4×4
   + params[tscale, mode, hasFlags, 0]，mode 0 none
   / 1 uv / 2 boxed，has 位 base1 rough2 bump4
   normal8）。
5. **mode 解析**（bob uv 语义）：uv=true 需
   TEXCOORD_0 否则大声拒；uv=false boxed；未声明
   有 UV 用 UV 否则 boxed；normal_tex boxed 拒；
   boxed 无 tscale 拒（bob 默认 tile 未探明，不
   发明）；共享材质 mode 冲突拒。
6. **GPU**：atlas RGBA8 linear/clamp 上传 binding5
   （texture_gpu），四个 package-fragment pass 全绑
   （package/fog geometry/planar main 双 set/planar
   HDR）；顶点 loc2=uv。SPIR-V 由
   tools/texture_patch.ml 手工 patch（vertex 214→251
   words，fragment 4192→5073，fog fragment
   3925→4806，基线含线6 env atlas 真采样+线3
   clearcoat），branchless 全采样+Select：
   coord = uv 或 boxed(world,n)/tscale（主导轴对
   x:(z,y) y:(x,z) z:(x,y)），tap =
   rect.xy+fract(coord)*rect.zw；base *= 精确 sRGB
   解码(texel.rgb)，alpha *= texel.a；roughness =
   rough texel .g（stated 强制开）；normal 切线空间
   扰动（DPdx/DPdy cotangent frame）；bump 亮度
   导数扰动。

## 量化（SwiftShader 合成包，854×480，quad+sun）

- 真 logo 包（examples/texture quad + bevy_logo_flip
  .png，uv=true，dynamic Huffman PNG）：帧 ok，
  texture on/off 差 69,860 像素（subject 69,861）。
- checker uv：subject mean rgb 86→40，差 42,097
  像素（黑格），白格 max 87 双峰。
- checker boxed（uv=false, tscale=0.5）：mean 40，
  差 42,053 像素。
- normal 梯度图：mean 86→76，差 68,299 像素。
- rough checker（metallic=1）：mean 86→110，差
  50,730 像素。
- 复跑逐字节一致；无 ICD 大声 BLOCKED。
- 自测：hb_gpu selftest 694 checks（含 texture 25
  check：PNG/filter/palette/负向、atlas、GLB uv、
  包组、consume、uniform tail）；hb_cli selftest
  exporter texture 钉。

## 残余（登记，不冒充）

- .hdr 纹理、Adam7 interlace、1/2/4-bit PNG 大声
  拒，未解码。
- boxed 轴向符号翻转忽略（bob boxed 真映射未探明，
  主导轴对为近似）。
- tscale 在 UV 模式不施加（登记语义=boxed tile
  size；texture 例 tscale=1 uv=true 恰一贴）。
- rough 取 G 通道（glTF metallicRoughness 约定
  近似，bob rough= 语义未探明）；bump 强度 1。
- atlas 无 mipmaps：远处 minification aliasing；
  bilinear seam 靠 pad edge-replicate 近似。
- package_verify CPU mirror 不采样纹理（mirror 只
  钉无图光照面，纹理面由帧 A/B 钉）。
- fog/planar pass 的 binding5 已接线+编译过，
  本节帧量化只跑 package pass；fog/planar 纹理帧
  待各自包冒烟。
