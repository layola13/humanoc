# immAttr1u source reconciliation — baseline4bd92004

Path gpu/intern/gpu_immediate.cc435–447;owner blender;unconditional.
Exact signature:void immAttr1u(uint attr_id, uint x).
Runtime same-entry search found no body. Candidate identity confirmed/full source read;
real missing mapping blocked,no new mapping or partial body introduced.

Source order:take &imm->vertex_format.attrs[attr_id];assert attr_id<attr_len;
assert ELEM(attr->type.format,VertAttrType::UINT_32);assert vertex_idx<vertex_len;
assert prim_type!=GPU_PRIM_NONE;setAttrValueBit(attr_id);compute vertex_data+attr->offset;
reinterpret_cast<uint *>;write data[0]=x. No allocation/free/ownership transfer in body.

Missing prerequisites:exact ELEM expansion/configuration for this expression;native
attribute address before validation,member reads,pointer-byte offset/reinterpretation/
aligned uint write and assertion termination bindings. Callback name existence would
not implement these operations. No language-impossibility claim;no guessed pointer
semantics,validation reorder,empty implementation or default success.
67 ledger49 partial1 reviewed real missing/blocked17 unreviewed candidates.
Candidate missing unknown;activation2 independent. Previous49/original5 texture blockers
and document unchanged. Prior SELF now4bd92004;no new runtime items.
Old provenance/GPL fixed SHA0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a/blocker247/
recursive macro generated/native ABI ownership synchronization exception/lowering gaps
retained. No proof/no improve/fullImmediate/Runtime/execution1:1 claim/not humanoc.
No compile/run/test/render/merge/push;std four companions/--unproved unchanged.
