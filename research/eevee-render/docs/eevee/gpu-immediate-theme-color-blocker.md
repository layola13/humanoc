# Theme color output buffer — baseline2ff50d4d

gpu/intern/gpu_immediate.cc713–718;owner blender.
Exact signature:void immUniformThemeColor(int color_id).
Condition:#ifndef GPU_STANDALONE at711;not unconditional.
Runtime same-entry search found no body. Full source sequence:uninitialized float
color[4];ui::theme::get_color_4fv(color_id,color);immUniformColor4fv(color).
No assertion/allocation/free/ownership transfer in this method.

Mapping missing blocked:faithful uninitialized local-array storage and native output
pointer write/read binding not established. Zero initialization or replacing the
native output-pointer call with an assumed fully initialized array return would add
semantics. No such substitution/no empty body introduced. Not language impossibility;
native theme/array/conditional linkage dependencies require evidence,not proof work.
Actual new mappings0.67 ledger49 partial3 reviewed missing/blocked15 unreviewed candidates.
Candidate missing unknown. Activation2/attr1u/attr1f/original5 texture blockers unchanged.
Prior SELF now2ff50d4d;no new runtime items. Old provenance/GPL fixed SHA
0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a/blocker247/recursive generated/native
ABI synchronization ownership exception/lowering gaps retained.
No proof/no improve/fullImmediate/Runtime/execution1:1 claim/not humanoc;
no compile/run/test/render/merge/push;std four companions/--unproved unchanged.
