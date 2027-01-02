# End-vertex source reconciliation — baseline1ee72ac5

gpu/intern/gpu_immediate.cc510–537;owner blender;unconditional function.
Exact signature:static void immEndVertex(). Source trailing comment is not signature.
Internal printf523–525 is #if 0,not executable body progress. Runtime same-entry
search found no implementation. Actual new mappings0;real missing mapping blocked.

Full source order:prim-not-NONE assert;index<len assert;unassigned-bit branch;
index>0 assert;attribute-index loop and shifted-bit test;attribute member address;
vertex_data+offset;memcpy(data,data-stride,type.size());then vertex_idx increment,
vertex_data+=stride,unassigned bits=enabled bits. No allocation/free or ownership transfer.
Missing prerequisites:native pointer arithmetic/previous-vertex readable range and
memcpy size/type/member binding,loop/member mutation and assertion termination.
No safe-array copy,zero state,empty loop or guessed callback implementation added.
Not language impossibility;native evidence gaps only,not proof or repair work.

67 ledger49 partial4 reviewed missing/blocked14 unreviewed candidates;candidate missing
unknown. Activation2 and existing theme/attr1u/attr1f/original5 blockers unchanged.
Prior SELF now1ee72ac5;no new runtime items. Old provenance/GPL fixed SHA
0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a/blocker247/recursive generated/native
ABI synchronization ownership exception/lowering gaps retained. No proof/no improve/
fullImmediate/Runtime/execution1:1 claim/not humanoc;no compile/run/test/render/merge/push;
std four companions/--unproved unchanged.
