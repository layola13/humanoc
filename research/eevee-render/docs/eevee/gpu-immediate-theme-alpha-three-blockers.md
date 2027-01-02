# Theme alpha/three source bodies — baselinee2281423

Path gpu/intern/gpu_immediate.cc;owner blender;condition #ifndef GPU_STANDALONE
starting711. Runtime same-entry search found no bodies. Two full definitions reconciled:

- void immUniformThemeColorAlpha(int color_id, float a),720–726:
  uninitialized float color[4];get_color_3fv(color_id,color);color[3]=a;
  immUniformColor4fv(color). Three-component write precedes explicit alpha write.
- void immUniformThemeColor3(int color_id),728–733:
  uninitialized float color[3];get_color_3fv(color_id,color);immUniformColor3fv(color).

Both real mapping missing/blocked:uninitialized local storage/native output-pointer
write and subsequent read bindings not established. Alpha must not be initialized
before theme call or substituted by an assumed returned array. No assertion/resource
acquisition/free in these bodies;none invented. Native float/array/conditional linkage
gaps remain. Not a language-impossibility claim;no proof or repair attempted.
Actual new mappings0.67 ledger49 partial6 reviewed missing/blocked12 unreviewed candidates.
Candidate missing unknown;activation2 independent. Prior blocked bodies not retried.
Prior SELF nowe2281423;no new runtime items. Old provenance/GPL fixed SHA
0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a/original5 blockers/document/blocker247/
recursive generated/native ABI synchronization ownership exception/lowering gaps retained.
No proof/no improve/fullImmediate/Runtime/execution1:1 claim/not humanoc;
no compile/run/test/render/merge/push;std four companions/--unproved unchanged.
