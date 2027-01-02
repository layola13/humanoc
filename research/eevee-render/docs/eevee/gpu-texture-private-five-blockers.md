# Five mapping gaps — baseline9391ed23

All paths below are gpu/intern/gpu_texture_private.hh,unconditional definitions.
Original complete bodies remain in source-text/gpu-texture-private-final-five.hh.
No new Rattle mapping this batch. Status source-text-only;mapping missing/blocked.
These are missing binding/evidence prerequisites,not a claim of language impossibility.

| Owner / exact signature | Source | Macro/assert text | Specific faithful-mapping blocker |
|---|---|---|---|
| blender::gpu::Texture / GPUAttachmentType attachment_type(int slot) const | 320–363 | BLI_assert(slot == 0) in both depth branches; BLI_assert_msg(0, "Texture cannot be attached to a framebuffer because of its type") | Native format_ read and enum case/return identities; GPU_FB_COLOR_ATTACHMENT0 + slot enum arithmetic; exact assert configuration and termination binding unavailable. Generic callbacks/string tags alone do not supply these operations. |
| blender::gpu / inline GPUTextureFormatFlag to_format_flag(TextureFormat format) | 422–557 | BLI_assert_unreachable at Invalid and again after switch | Native TextureFormat and flag enum/bitwise OR binding; two distinct unreachable positions and final GPU_FORMAT_FLOAT return must remain. No complete native assert configuration binding recorded. |
| blender::gpu / constexpr bool validate_data_format(TextureFormat tex_format, eGPUDataFormat data_format) | 601–717 | ELEM calls of differing arity; Invalid and post-switch BLI_assert_unreachable | Exact ELEM expansion/evaluation evidence not reconciled for this method; native enum comparison and constexpr/configuration correspondence unresolved. Cannot replace macro with guessed comparisons or remove final data_format == GPU_DATA_FLOAT fallback. |
| blender::gpu / inline eGPUDataFormat to_texture_data_format(TextureFormat tex_format) | 720–822 | Invalid and post-switch BLI_assert_unreachable | Native input/output enum identities and complete assertion termination/configuration binding unavailable; deprecated data enumerator and two unreachable calls plus final GPU_DATA_FLOAT must remain. |
| blender::gpu / inline GPUFrameBufferBits to_framebuffer_bits(TextureFormat tex_format) | 824–913 | Two BLI_assert_msg(0, "This texture format is not compatible with framebuffer attachment."); Invalid and post-switch BLI_assert_unreachable | Native format/bit enum and GPU_DEPTH_BIT OR GPU_STENCIL_BIT binding; distinct assert groups and final GPU_COLOR_BIT return must remain. No complete native assertion binding recorded. |

No source resource acquisition/release added or omitted by this documentation update.
No guessed enum ordinals,assert recovery,default success,empty methods or truncated
Rattle bodies introduced. Existing23 partial are not upgraded or retranscribed.
28 classification remains23 partial5 source-text-only;mapping missing5,pending0.
Earlier7 independent. No gap-free mapping certification from retained source text.
Prior SELF now9391ed23;no new runtime items. Old provenance/GPL-2.0-or-later fixed SHA
0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a/blocker247/recursive macro generated
unreviewed/native ABI synchronization ownership exception/lowering gaps retained.
No proof/no improve/no upstream or lowering repair/no whole-header or Runtime claim.
No compile/run/test/render/merge/push;std four companions/--unproved unchanged.
Not humanoc/not execution1:1.
