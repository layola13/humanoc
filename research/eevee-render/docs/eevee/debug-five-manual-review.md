# Manual textual adjudication: first five pending bodies

Preceding commit3d7a84b9; target positions from ledger snapshot remain verified. This review accepts source-text correspondence only, not native generation/execution.

## eevee::ShadowDebug.debug_light_get Source[152, 162] target line548
Source SearchDebugLightCtx ctx becomes let mut ctx = SearchDebugLightCtx; only field designators .name= become name:. debug_tilemap_index member this-> becomes self.; the three self. insertions denote light_data members at foreach argument1/3 and return. ctx light_index remains literal0; trailing two spaces only. Parameter order and indexed expression unchanged.

- [4,18): " let mut ctx =" -> ""; accepted in group Local declaration/aggregate/member receiver

- [39,39): "" -> "ctx = "; accepted in group Local declaration/aggregate/member receiver

- [49,49): "" -> "."; accepted in group Local declaration/aggregate/member receiver

- [68,69): ":" -> ""; accepted in group Local declaration/aggregate/member receiver

- [70,70): "" -> "= thi"; accepted in group Local declaration/aggregate/member receiver

- [71,75): "elf." -> "->"; accepted in group Local declaration/aggregate/member receiver

- [104,104): "" -> "."; accepted in group Local declaration/aggregate/member receiver

- [115,116): ":" -> " ="; accepted in group Local declaration/aggregate/member receiver

- [147,152): "self." -> ""; accepted in group Local declaration/aggregate/member receiver

- [169,174): "self." -> ""; accepted in group Local declaration/aggregate/member receiver

- [199,204): "self." -> ""; accepted in group Local declaration/aggregate/member receiver

- [243,243): "" -> "  "; accepted in group Local declaration/aggregate/member receiver

## eevee::debug_tilemaps Source[177, 216] target line608
Both designated returns retain valid/color_add/color_mul/depth order and exact expressions. Added ShadowDebugOutput type supplies source return type; .field= becomes field:. Last positional return maps field1 valid=false, field2 color_add=float4(0.0f), field3 color_mul=float4(1.0f), field4 depth=1.0f; no values/defaults added. All declarations, nested conditions, <=/<, modulus, resource indexing and calls outside edits identical.

- [766,784): "ShadowDebugOutput " -> ""; accepted in group Three source return aggregates

- [785,785): "" -> "."; accepted in group Three source return aggregates

- [790,791): ":" -> " ="; accepted in group Three source return aggregates

- [814,814): "" -> "."; accepted in group Three source return aggregates

- [823,824): ":" -> " ="; accepted in group Three source return aggregates

- [893,893): "" -> "."; accepted in group Three source return aggregates

- [902,903): ":" -> " ="; accepted in group Three source return aggregates

- [934,934): "" -> "."; accepted in group Three source return aggregates

- [939,940): ":" -> " ="; accepted in group Three source return aggregates

- [1451,1469): "ShadowDebugOutput " -> ""; accepted in group Three source return aggregates

- [1470,1470): "" -> "."; accepted in group Three source return aggregates

- [1475,1476): ":" -> " ="; accepted in group Three source return aggregates

- [1499,1499): "" -> "."; accepted in group Three source return aggregates

- [1508,1509): ":" -> " ="; accepted in group Three source return aggregates

- [1574,1574): "" -> "."; accepted in group Three source return aggregates

- [1583,1584): ":" -> " ="; accepted in group Three source return aggregates

- [1615,1615): "" -> "."; accepted in group Three source return aggregates

- [1620,1621): ":" -> " ="; accepted in group Three source return aggregates

- [1656,1674): "ShadowDebugOutput " -> ""; accepted in group Three source return aggregates

- [1675,1682): "valid: " -> ""; accepted in group Three source return aggregates

- [1688,1699): " color_add:" -> ""; accepted in group Three source return aggregates

- [1714,1725): "color_mul: " -> ""; accepted in group Three source return aggregates

- [1739,1746): "depth: " -> ""; accepted in group Three source return aggregates

## eevee::debug_atomic_cost Source[274, 285] target line479
AtomicCostCtx ctx source P/cost fields become let mut ctx typed aggregate with P:P/cost:0.0f in same order. ShadowDebugOutput return type and four designators only change syntax. foreach parameters, /=60.0f, heatmap, float4, default_depth identical outside edits.

- [2,16): " let mut ctx =" -> ""; accepted in group Local and return aggregates

- [31,31): "" -> "ctx = "; accepted in group Local and return aggregates

- [32,32): "" -> "."; accepted in group Local and return aggregates

- [33,34): ":" -> " ="; accepted in group Local and return aggregates

- [38,38): "" -> "."; accepted in group Local and return aggregates

- [42,43): ":" -> " ="; accepted in group Local and return aggregates

- [127,145): "ShadowDebugOutput " -> ""; accepted in group Local and return aggregates

- [146,146): "" -> "."; accepted in group Local and return aggregates

- [151,152): ":" -> " ="; accepted in group Local and return aggregates

- [169,169): "" -> "."; accepted in group Local and return aggregates

- [178,179): ":" -> " ="; accepted in group Local and return aggregates

- [232,232): "" -> "."; accepted in group Local and return aggregates

- [241,242): ":" -> " ="; accepted in group Local and return aggregates

- [267,267): "" -> "."; accepted in group Local and return aggregates

- [272,273): ":" -> " ="; accepted in group Local and return aggregates

## eevee::debug_shadow_frag Source[306, 360] target line656
Full target body byte-identical to full source body. Source uninitialized result plus valid=false, all switch cases/default/break and conditional depth arithmetic remain exactly source syntax. Not native syntax/lowering acceptance.

## eevee::debug::irradiance_grid::vert_main Source[386, 445] target line137
Full target body byte-identical to full source body. grid_sample uninitialized source declaration, all assignments, strict threshold, returns, bit test, colors, homogeneous projection/depth bias retained. Not native syntax/lowering acceptance.
