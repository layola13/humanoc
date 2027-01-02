# Last seven inventory bodies — baseline591ef615

Actual source path: /mnt/e/projects/blender/source/blender/gpu/intern/gpu_immediate.cc.
Ledger path: gpu/intern/gpu_immediate.cc. All seven complete bodies are unconditional;
directive reconciliation excludes NDEBUG88–115 and GPU_STANDALONE711–770.
Same-entry runtime search found only caller/comment contracts,not definitions.
No duplicate of previous49,activation2 or other independent scope found.

| Exact signature | Range | Owner |
| --- | --- | --- |
| static void wide_line_workaround_start(GPUPrimType prim_type) | 124–184 | blender |
| void Immediate::polyline_draw_workaround(uint64_t offset) | 288–358 | blender::gpu::Immediate |
| void immAttr2f(uint attr_id, float x, float y) | 384–398 | blender |
| void immAttr3f(uint attr_id, float x, float y, float z) | 400–415 | blender |
| void immAttr4f(uint attr_id, float x, float y, float z, float w) | 417–433 | blender |
| void immAttr2i(uint attr_id, int x, int y) | 449–462 | blender |
| void immAttr4ub(uint attr_id, uchar r, uchar g, uchar b, uchar a) | 479–495 | blender |

Immediate owner corroborated by gpu_immediate_private.hh20–24 (blender::gpu class);
definition uses the using-namespace at gpu_immediate.cc27. Not a free blender function.

## Wide-line start

Source sequence:ELEM primitive exclusion/return;line-width read;short-circuit width1
and smooth test/return;optional builtin test/return;switch dereferenced builtin with
four exact shader assignments/breaks and default return;copy builtin optional to
previous;unbind;bind replacement;uninitialized float viewport[4];native viewport output;
uniform2fv("viewportSize",&viewport[2]);uniform1f("lineWidth",line_width);blend test/
uniform1i("lineSmooth",0);two-case ELEM/uniformColor4fv(member). Commented multiload
is not executable. Blocked:exact ELEM expansion,enum/optional copy and dereference,
uninitialized native viewport write/read and pointer-to-subarray bindings. No initial
shader or viewport values invented;all branches/call order retained as evidence.

## Polyline draw

Source sequence:primitive ELEM assert;Context procedural batch;set shader;offset%4
assert;ternary stride2/1;data[3]={stride,int(vertex_idx),int(offset/4)};uniform3iv then
uniform1b;format reference;stride alignment and attr_len assertions;pos/col IDs=-1;
attribute loop/address/name;pos first-match StringRefNull branch with descriptor,
fetch_int=false,fetch/alignment asserts and three uniforms/ID assignment;else-if color
branch with descriptor,five-format ELEM message assertion,fetch_unorm8 expression,
alignment assertion,three uniforms/ID assignment;both-IDs break;pos-found assertion;
expanded range(prim_type,TRIS,vertex_idx,0,2);advanced draw(batch,start,size,0,0).
Commented assertion is excluded. Blocked:exact ELEM/BLI_assert_msg configuration and
termination,StringRefNull and native member/pointer/loop metadata bindings,int casts,
IndexRange/draw expansion and batch/shader resource ABI. Explicit source initializers
are recorded,not replaced;no validation relaxation or fabricated range/draw success.

## Five attribute writes

Each takes &vertex_format.attrs[attr_id] BEFORE attr_id validation,then format ELEM,
index<len and prim-not-NONE assertions,setAttrValueBit,byte pointer+offset,and writes
components in source order. Float methods reinterpret_cast<float *> and write x,y;
x,y,z;x,y,z,w respectively. Format cases are SFLOAT_32_32,SFLOAT_32_32_32,
SFLOAT_32_32_32_32. Integer method casts int * and writes x,y,case SINT_32_32.
Byte method uses uchar * without reinterpret_cast,writes r,g,b,a,and accepts both
UINT_8_8_8_8 and UNORM_8_8_8_8. Commented printf lines excluded.
Blocked:exact per-arity ELEM/native address-before-assert,member/byte offset/cast/
aligned typed write and assertion termination bindings. No safe-array replacement,
validation reorder,truncation or empty implementation. No allocation/free added.

## Final bounded classification

Seven full identities/bodies reconciled;actual mappings0,new reviewed blocked7.
67 rows:49 partial,18 reviewed real missing/blocked,0 unreviewed candidates,
0 deduplication exclusions. Candidate missing no longer applicable within these67;
not whole Immediate/header/Runtime completion. Partial does not mean native completion.
Activation2 independent;previous blockers and original5 Texture blockers/document
unchanged,not retried. No new runtime items. TSV batch provenance591ef615;old row
provenance retained. GPL fixed SHA0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a,
blocker247,recursive/generated,std four companions,--unproved,native ABI ownership
synchronization exception/lowering gaps retained. No language-impossibility claim.
No proof/no improve/not humanoc/no execution1:1 claim;no compile/run/test/render/
merge/push/cross-owner modifications.
