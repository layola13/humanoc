# immAttr1f source reconciliation — baseline0d107e56

Path gpu/intern/gpu_immediate.cc369–382;owner blender;unconditional.
Exact signature:void immAttr1f(uint attr_id, float x).
Runtime same-entry search found no body;full source identity/body reconciled.
Actual new mappings0;real missing mapping blocked,not approximate transcription.

Source sequence:&imm->vertex_format.attrs[attr_id] before validation;
BLI_assert(attr_id<attr_len);BLI_assert(ELEM(attr->type.format,VertAttrType::SFLOAT_32));
BLI_assert(vertex_idx<vertex_len);BLI_assert(prim_type!=GPU_PRIM_NONE);
setAttrValueBit(attr_id);vertex_data+attr->offset;reinterpret_cast<float *>;data[0]=x.
Commented printf is not executable source. No allocation/free/ownership transfer.

Missing prerequisites:exact ELEM expansion/configuration;native attribute address
before assert,member/byte-pointer offset/cast/aligned float write and native assertion
configuration/termination bindings. No guessed safe-array write or validation reorder.
Not a language-impossibility claim;callback existence would not implement these operations.
immAttr1u blocker unchanged,not retried.67 ledger49 partial2 reviewed missing/blocked
16 unreviewed candidates;candidate missing unknown. Activation2 separate.
Prior SELF now0d107e56;no new runtime items. Old provenance/GPL fixed SHA
0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a/original5 blockers/document/blocker247/
recursive generated/native ABI synchronization ownership exception/lowering gaps retained.
No proof/no improve/fullImmediate/Runtime/execution1:1 claim/not humanoc;
no compile/run/test/render/merge/push;std four companions/--unproved unchanged.
