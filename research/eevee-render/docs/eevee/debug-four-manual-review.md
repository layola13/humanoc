# Remaining four manual textual adjudications

Preceding commit3b65c411. Source-text correspondence only; no native generation or execution certification.

## eevee::debug::surfels::vert_main Source[477, 528] target line268
Enabled body has no edits, byte-identical: index assignment/read, source uninitialized lP, four switch vertices/break, TBN/model columns, projection and positive depth bias unchanged. Inactive source block separately exact in source metadata, not mapped or activated.

## eevee::debug::surfels::frag_main Source[537, 570] target line330
Two local declaration groups: Surfel surfel becomes let surfel; float4 radiance_vis becomes let mut radiance_vis with same float4(0.0f). Both ternaries become if expressions with same front_face and front then back operands, direct then indirect[1]. All switch cases/default/colors/pow/break and strict radius discard/return non-edit intervals unchanged.

- [3,3): "" -> "Surfe"; accepted within reviewed syntax group

- [4,6): "et" -> ""; accepted within reviewed syntax group

- [56,56): "" -> "f"; accepted within reviewed syntax group

- [57,58): "e" -> "oa"; accepted within reviewed syntax group

- [59,63): " mut" -> "4"; accepted within reviewed syntax group

- [111,114): "if " -> ""; accepted within reviewed syntax group

- [125,126): "{" -> "?"; accepted within reviewed syntax group

- [156,164): "} else {" -> ":"; accepted within reviewed syntax group

- [192,194): " }" -> ""; accepted within reviewed syntax group

- [214,217): "if " -> ""; accepted within reviewed syntax group

- [228,229): "{" -> "?"; accepted within reviewed syntax group

- [264,265): "}" -> ":\n"; accepted within reviewed syntax group

- [266,270): "else" -> ""; accepted within reviewed syntax group

- [271,272): "{" -> "                            "; accepted within reviewed syntax group

- [305,307): " }" -> ""; accepted within reviewed syntax group

## eevee::debug::gbuffer::frag_main Source[584, 638] target line375
No edits, byte-identical: const Layers/read/no-closure discard, shade, header bit shifts/mask, uchar loop, closure costs, debug switch/default and color_mul exact. No native uchar/switch acceptance.

## eevee::debug::hiz::frag_main Source[652, 671] target line585
Four local declarations change only syntax: int2 texel/float depth0/float4 color/int2 lvl_texel to let or let mut with same initializers. Loop source int i=1;i<HIZ_MIP_COUNT;i++ becomes exclusive range1..HIZ_MIP_COUNT, same index uses/order and break. No stride/default/bound alteration. All division/uint shift/min(textureSize-1)/strict depth comparison/colors/output non-edit intervals exact.

- [3,5): "le" -> "in"; accepted within reviewed syntax group

- [6,6): "" -> "2"; accepted within reviewed syntax group

- [36,36): "" -> "f"; accepted within reviewed syntax group

- [37,38): "e" -> "oa"; accepted within reviewed syntax group

- [88,88): "" -> "f"; accepted within reviewed syntax group

- [89,90): "e" -> "oa"; accepted within reviewed syntax group

- [91,95): " mut" -> "4"; accepted within reviewed syntax group

- [142,142): "" -> "(int "; accepted within reviewed syntax group

- [144,146): "in" -> "="; accepted within reviewed syntax group

- [148,150): ".." -> "; i < "; accepted within reviewed syntax group

- [163,163): "" -> "; i++)"; accepted within reviewed syntax group

- [170,172): "le" -> "in"; accepted within reviewed syntax group

- [173,177): " mut" -> "2"; accepted within reviewed syntax group
