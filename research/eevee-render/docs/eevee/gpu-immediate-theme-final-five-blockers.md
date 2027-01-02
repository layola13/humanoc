# Final five theme bodies — baselinea1f1e40c

Source: source/blender/gpu/intern/gpu_immediate.cc in the Blender source tree.
Ledger path: gpu/intern/gpu_immediate.cc. Owner: blender.
All five definitions are under #ifndef GPU_STANDALONE,711–770.
Runtime same-entry search found no corresponding bodies;each is independently
reviewed real mapping missing/blocked,not a declaration or candidate-only finding.

| Exact signature | Complete range | Source body sequence |
| --- | --- | --- |
| void immUniformThemeColorShade(int color_id, int offset) | 735–740 | uninitialized float color[4]; get_color_shade_4fv(color_id,offset,color); immUniformColor4fv(color) |
| void immUniformThemeColorShadeAlpha(int color_id, int color_offset, int alpha_offset) | 742–747 | uninitialized float color[4]; get_color_shade_alpha_4fv(color_id,color_offset,alpha_offset,color); immUniformColor4fv(color) |
| void immUniformThemeColorBlendShade(int color_id1, int color_id2, float fac, int offset) | 749–754 | uninitialized float color[4]; get_color_blend_shade_4fv(color_id1,color_id2,fac,offset,color); immUniformColor4fv(color) |
| void immUniformThemeColorBlend(int color_id1, int color_id2, float fac) | 756–761 | uninitialized uint8_t color[3]; get_color_blend_3ubv(color_id1,color_id2,fac,color); immUniformColor3ubv(color) |
| void immThemeColorShadeAlpha(int colorid, int coloffset, int alphaoffset) | 763–768 | uninitialized uchar col[4]; get_color_shade_alpha_4ubv(colorid,coloffset,alphaoffset,col); immUniformColor4ub(col[0],col[1],col[2],col[3]) |

Every theme getter above is qualified ui::theme::. All bodies complete with void
completion;none contains an assertion,allocation/free or ownership transfer.
Missing evidence:faithful uninitialized local storage,native output-pointer writes
and subsequent reads;float/uint8_t/uchar/const-array pointer and conditional linkage
bindings. Last entry additionally retains all four indexed argument expressions.
No zero initialization,assumed returned-array replacement,copy/validation weakening,
empty implementation or default success introduced. No language-impossibility claim.
Prior six Immediate blockers are retained,not retried;original five Texture blockers
and their document remain independent. Actual new mappings0.

67 ledger49 partial11 reviewed missing/blocked7 unreviewed candidates;candidate missing
unknown. Activation2 independent;previous49 and other independent scopes unchanged.
Batch provenance a1f1e40c;old row provenance retained;no new runtime items.
GPL fixed SHA0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a/blocker247/recursive generated/
native ABI synchronization ownership exception/lowering gaps retained.
No proof/no improve/fullImmediate/Runtime/execution1:1 claim/not humanoc.
No compile/run/test/render/merge/push/cross-owner changes;std four companions and
--unproved unchanged.
