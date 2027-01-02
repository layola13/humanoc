# PlayCanvas 资产全量克隆清单（资产线）

用户指示 2027-01-01：全部克隆 PlayCanvas 资产，不用每次审查提问。
克隆位置（仓外缓存，不进 humanoc 仓）：`~/workspace/refs/playcanvas`
（playcanvas/engine sparse checkout，扩至 `examples/assets` +
`examples/src` 全类 + `scripts`；资产本体 gitignore/仓外，
仓内只有本清单与 `tools/pc_assets.ml`）。

- 上游提交：`c76b6ff5c608484d46be0047803697ef97634b68`（2.26.0-beta.5，与 origin/main 同点，2027-01-01 fetch 核对）
- 来源 URL 模式：`https://raw.githubusercontent.com/playcanvas/engine/c76b6ff5c608484d46be0047803697ef97634b68/examples/assets/<rel>`
- 资产文件：**437** 个，总量 **556742696 字节（531.0 MiB）**
- 被本地 20 例（camera-frame 14 + demos 6）引用：49 个（下表 used-by 列；动态目录前缀 cube-luts/lens-flare/terrain 按整目录归属）
- 2D UI 资产（fonts/sprites 等）已克隆登记，不建 UI；音频已克隆登记；wasm（ammo/draco）已克隆但不执行（bob 拒 Draco 口径不变）。
- 复现：`ocaml tools/pc_assets.ml clone ~/workspace/refs/playcanvas`，清单 `ocaml tools/pc_assets.ml manifest ~/workspace/refs/playcanvas docs/PC_ASSETS.md`，验证 `ocaml tools/pc_assets.ml verify ~/workspace/refs/playcanvas docs/PC_ASSETS.md .`

## 分类汇总

| 类别 | 文件 | 字节 |
|---|---:|---:|
| animations | 6 | 6509804 |
| bundles | 1 | 1413120 |
| cube-luts | 11 | 47051 |
| cubemaps | 26 | 6326813 |
| fonts | 10 | 1143035 |
| hdri | 9 | 102603727 |
| json | 1 | 307376 |
| models | 104 | 260091050 |
| scripts | 5 | 338826 |
| sounds | 8 | 532188 |
| spine | 14 | 2877662 |
| splats | 87 | 138830715 |
| sprites | 6 | 122503 |
| textures | 118 | 19408617 |
| ui | 9 | 143587 |
| vat | 3 | 6154566 |
| video | 1 | 1055736 |
| wasm | 18 | 8836320 |

## 20 例引用但克隆中缺失

无。20 例源码中 `assets/...` 静态引用全部在克隆内。

## 全量清单

| 资产（examples/assets/ 下相对路径） | size | md5 | license | used-by（20 例） |
|---|---:|---|---|---|
| animations/bitmoji/idle-eager.glb | 1483220 | 0e272070d2762b81272187af3794291e | 未逐项标注（随 engine 仓分发） | — |
| animations/bitmoji/idle.glb | 1483284 | d994f6f29aff3273afecbecacc48d678 | 未逐项标注（随 engine 仓分发） | — |
| animations/bitmoji/jump-flip.glb | 22412 | 699af50b994e39e6634795715d0bbcc3 | 未逐项标注（随 engine 仓分发） | — |
| animations/bitmoji/run.glb | 1121972 | 38f615568b64fda38b3e5ad557e3ab49 | 未逐项标注（随 engine 仓分发） | — |
| animations/bitmoji/walk.glb | 1142160 | b1229bb7a9a0b88b3d0e69a0a368243a | 未逐项标注（随 engine 仓分发） | — |
| animations/bitmoji/win-dance.glb | 1256756 | ee03387a6eaba8830dbc32e1ccadcd4d | 未逐项标注（随 engine 仓分发） | — |
| bundles/bundle.tar | 1413120 | c97b42f8efbe58a916b55d3b68438f55 | 未逐项标注（随 engine 仓分发） | — |
| cube-luts/lut-blue.png | 5399 | ee9b12719eceea6425754abf00bbec14 | 未逐项标注（随 engine 仓分发） | camera-frame/hdr |
| cube-luts/lut-burgas.png | 4312 | 4f62cc19d8a46bb0a72cc657b2ab7877 | 未逐项标注（随 engine 仓分发） | — |
| cube-luts/lut-bw.png | 4417 | 08905e0df986ef0ad14ac4ea9fb62a2a | 未逐项标注（随 engine 仓分发） | — |
| cube-luts/lut-cherry.png | 601 | 5878a4c8f0892eeb9a18d655099fa48b | 未逐项标注（随 engine 仓分发） | — |
| cube-luts/lut-fall-colors.png | 5863 | 1e391895f4a25cc8fcf45b241acd7957 | 未逐项标注（随 engine 仓分发） | — |
| cube-luts/lut-late-sunset.png | 6591 | 767905371ffb31a65e86ee391794059b | 未逐项标注（随 engine 仓分发） | — |
| cube-luts/lut-moonlight.png | 4720 | 6475562153a1ab9f8586fdc8c0c3ff43 | 未逐项标注（随 engine 仓分发） | — |
| cube-luts/lut-negative.png | 1065 | 83bb4b2c2889aaf69900c6515ba3a881 | 未逐项标注（随 engine 仓分发） | — |
| cube-luts/lut-neutral.png | 342 | 01dc1847eb176ce2a3d8cc551f5e8175 | 未逐项标注（随 engine 仓分发） | — |
| cube-luts/lut-sofia.png | 6586 | f6dc662a7c5e8b4e7b31aded82f8499b | 未逐项标注（随 engine 仓分发） | — |
| cube-luts/lut-teal-orange.png | 7155 | 9b117c88a7136d0a19346a5a312c25bf | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/area-lights-room-env-atlas.png | 204961 | 9e25417136d46dfd040105efd3106be3 | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/car-showroom-env-atlas.png | 549786 | 90790b307f294f5f1e5f8bf4ea9c50e8 | 未逐项标注（随 engine 仓分发） | demos/car-showcase |
| cubemaps/empty-room-spheremap.png | 244861 | 9e0867e0df0eb636a9a88b56b9ec5f2c | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/empty-room_faces/empty-room_negx.png | 68761 | ae7a554bf7818069eed8ed357212c439 | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/empty-room_faces/empty-room_negy.png | 72121 | cdb4f3a6e059c76d5bde90cd56321b42 | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/empty-room_faces/empty-room_negz.png | 78374 | a02e187e28864e16950bb4e2f117be3c | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/empty-room_faces/empty-room_posx.png | 76909 | c3e2658af74160f2585bf4d9b0200e31 | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/empty-room_faces/empty-room_posy.png | 29806 | 77897b2e52cb86962f20f0ae813c14c0 | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/empty-room_faces/empty-room_posz.png | 79230 | abff137678779415a17e7ece5989d074 | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/helipad-env-atlas.png | 225024 | 55f5ce776dfb877294838889b1fd4fc9 | 未逐项标注（随 engine 仓分发） | camera-frame/ambient-occlusion, camera-frame/custom-compose-shader, camera-frame/depth-of-field, camera-frame/hdr, camera-frame/ink-outline, camera-frame/volumetric-fog, camera-frame/volumetric-fog-local-lights |
| cubemaps/helipad.dds | 524324 | 70ca835b5be23270ef72e363699cc156 | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/morning-env-atlas.png | 205402 | 68ea41dac30326c18ddc87a386951402 | 未逐项标注（随 engine 仓分发） | camera-frame/auto-exposure |
| cubemaps/product-studio-env-atlas.png | 76884 | 94e2a8e218ec2e1979e1349d358aaddb | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/studio-env-atlas.png | 126774 | faca4a6a4842bf36a0150eb95f2d6036 | 未逐项标注（随 engine 仓分发） | demos/welcome |
| cubemaps/table-mountain-env-atlas.png | 276961 | 5066ab14323bab3b04152e4a59ba15a9 | 未逐项标注（随 engine 仓分发） | camera-frame/anti-aliasing, camera-frame/taa |
| cubemaps/xmas_faces/xmas_negx.png | 46764 | 88499f16c01031dbde3f36c537ff4c4c | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/xmas_faces/xmas_negy.png | 2051 | b89decc8bbb36bdbcc70600ab864507f | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/xmas_faces/xmas_negz.png | 46588 | e1e719b1b17a5a38902a0f7b677547d3 | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/xmas_faces/xmas_posx.png | 46829 | 5612080671a39e5b0e88ef864e094b75 | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/xmas_faces/xmas_posy.png | 7180 | 4bb1d315fc7eca13920cd1f5f527bd9c | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/xmas_faces/xmas_posz.png | 46749 | cafaee18f9f1d7e189780874f7679387 | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/xr-studio-dusk-env-atlas.png | 142299 | c36b0464cf5672304755a5f4ab2ad7cb | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/xr-studio-env-atlas.png | 165320 | 2620c18dc53278ec5913aeaf5ed1234f | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/xr-studio-night-env-atlas.png | 134442 | 4afcca5fc6e3bed1259bf65a09e8b723 | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/xr-terrace-env-atlas.png | 212076 | 5821b7ed40011ec8f9df59beb2b3ed2f | 未逐项标注（随 engine 仓分发） | — |
| cubemaps/yokohama-cubemap.ktx2 | 2636337 | 6fd1a6c25ab3709ed42277f5344c26a2 | 未逐项标注（随 engine 仓分发） | — |
| fonts/roboto-bold.json | 169188 | b8a124f5f908627c117325600d268b60 | the SIL Open Font License, Version 1.1, reproduced below.（fonts/roboto-extralight-license.txt） | demos/splash-one |
| fonts/roboto-bold.png | 237125 | 6b2568018238d7697207973eae70b762 | the SIL Open Font License, Version 1.1, reproduced below.（fonts/roboto-extralight-license.txt） | — |
| fonts/roboto-bold1.png | 105773 | 8cd25cfff06efd41eb858e66e3b2f271 | the SIL Open Font License, Version 1.1, reproduced below.（fonts/roboto-extralight-license.txt） | — |
| fonts/roboto-extralight-license.txt | 4895 | 698f2febc360dee84f3c01f41d66f00b | credit/licence text itself | — |
| fonts/roboto-extralight.json | 18682 | 58a34dc98357d0be9758a76fee7e74ba | the SIL Open Font License, Version 1.1, reproduced below.（fonts/roboto-extralight-license.txt） | — |
| fonts/roboto-extralight.png | 88443 | 442890d010c3ac156826bc4de3212f98 | the SIL Open Font License, Version 1.1, reproduced below.（fonts/roboto-extralight-license.txt） | — |
| fonts/roboto-license.txt | 12117 | ffc40696fd024f4e1b7d964744bb50f9 | credit/licence text itself | — |
| fonts/roboto-regular.json | 169366 | a61f9af7cea1b8adb767e23b37735ae9 | the SIL Open Font License, Version 1.1, reproduced below.（fonts/roboto-extralight-license.txt） | camera-frame/post-processing, demos/catapult |
| fonts/roboto-regular.png | 234488 | a1b70bedf7bed8b4c0337d7200b203db | the SIL Open Font License, Version 1.1, reproduced below.（fonts/roboto-extralight-license.txt） | — |
| fonts/roboto-regular1.png | 102958 | 8957fc0d7ca23c2c6a2c176c5b074ffe | the SIL Open Font License, Version 1.1, reproduced below.（fonts/roboto-extralight-license.txt） | — |
| hdri/empty-room.hdr | 24394897 | 899522f79eeeba9c73e3cd95f473e1db | https://polyhaven.com/a/small_empty_room_2（hdri/empty-room.txt） | — |
| hdri/empty-room.txt | 181 | 1898d2492598c631a8db846ea4af872d | credit/licence text itself | — |
| hdri/shanghai-riverside-4k.hdr | 25272079 | bd7da3b2a62cb3282c5524a5818d510b | 未逐项标注（随 engine 仓分发） | — |
| hdri/space.webp | 306856 | 76e8dd1d5f6243a4c2fc4fca98543e3c | 未逐项标注（随 engine 仓分发） | — |
| hdri/st-peters-square.hdr | 27291971 | 2bfe00e55c06b38bc8e9ac27d61ad3b1 | https://polyhaven.com/a/st_peters_square_night（hdri/st-peters-square.txt） | — |
| hdri/st-peters-square.txt | 185 | 879da7641fdb894af210bc9463d2c7ae | credit/licence text itself | — |
| hdri/wide-street.hdr | 25233498 | 287039ccbae3d4f3533f9b8d942c016a | https://polyhaven.com/a/wide_street_02（hdri/wide-street.txt） | — |
| hdri/wide-street.txt | 178 | d798ed00c8db291a3b6740b011456d4a | credit/licence text itself | — |
| hdri/xr-terrace-sky.webp | 103882 | 8dee72e08e475cb681041a7e4a81194f | 未逐项标注（随 engine 仓分发） | — |
| json/area-light-luts.json | 307376 | c3b83e6f92e92046df770e11a9d24a9c | 未逐项标注（随 engine 仓分发） | demos/car-showcase, demos/welcome |
| models/AnisotropyBarnLamp.glb | 8560472 | 36411c792382d598a3eeb854ffb14e2b | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/AnisotropyDiscTest.glb | 541360 | 46c1a57a17d95215dabbdf0242f76236 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/AnisotropyRotationTest.glb | 832340 | be5bcdd200d1e76595e0bb5513756a1a | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/AnisotropyStrengthTest.glb | 94444 | d7ace57a8e3f44970ed02704628a9b78 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/AttenuationTest.glb | 57532 | 392e99d2b7d35f794adac9b27147b9d5 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/ClearCoatTest.glb | 258048 | 267bbf58f917f24a596d79ac091ebbfe | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/DiffuseTransmissionTest.glb | 238336 | 6266e85e36fded3efac695426a6cd3d3 | * source: https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/DiffuseTransmissionTest（models/DiffuseTransmissionTest.txt） | — |
| models/DiffuseTransmissionTest.txt | 480 | 78ccc11f65c813ac61b3538ede2a40a9 | credit/licence text itself | — |
| models/IridescentDishWithOlives.glb | 7322852 | f623b01e38873ded7d7ae4ac8fb43085 | * source: https://github.com/KhronosGroup/glTF-Sample-Models/tree/master/2.0/IridescentDishWithOlives（models/IridescentDishWithOlives.txt） | — |
| models/IridescentDishWithOlives.txt | 336 | 1d34def5bf513c2c8959dec86a3690fa | credit/licence text itself | — |
| models/Lights.glb | 4032 | 7a5154e292a3533763cda97e59e44ba5 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/MaterialsVariantsShoe.glb | 7833592 | 56a235ab0c719390f1f81cc4f55cbded | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/MosquitoInAmber.glb | 16649460 | ca5f3aae5b4bd71b7dc3103c47dd3675 | * source: https://sketchfab.com/3d-models/real-time-refraction-demo-mosquito-in-amber-37233d6ed84844fea1ebe88069ea58d1（models/MosquitoInAmber.txt） | — |
| models/MosquitoInAmber.txt | 369 | 8baaad82cd0c885a77a7afe907239400 | credit/licence text itself | — |
| models/NormalTangentTest.glb | 1921176 | 3a7d33bc8088b4fad31e13d166e2ccb6 | * source: https://github.com/KhronosGroup/glTF-Sample-Models/blob/main/2.0/NormalTangentTest/README.md（models/NormalTangentTest.txt） | — |
| models/NormalTangentTest.txt | 323 | 525c9aa505c5545b8e0572343356a5c7 | credit/licence text itself | — |
| models/PrimitiveModeNormalsTest.glb | 1880760 | 377aa58a2e177de3cdb16da6637cc8ec | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/SheenChair.glb | 4396728 | 2d546e2da2bbdbc973978c5764c400f0 | * source: https://github.com/KhronosGroup/glTF-Sample-Models/tree/master/2.0/SheenChair（models/SheenChair.txt） | — |
| models/SheenChair.txt | 306 | 0cc963016bd0239d7f2b0e16251e93ae | credit/licence text itself | — |
| models/SpecularTest.glb | 223376 | cab4946234ce59ddbcef60457a0e84f0 | * source: https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/SpecularTest（models/SpecularTest.txt） | — |
| models/SpecularTest.txt | 343 | 4e8cb46bd56a4c72047d62555297824b | credit/licence text itself | — |
| models/StainedGlassLamp.glb | 6013868 | aa79a35300c71df861cda01f96d66474 | * source: https://github.com/KhronosGroup/glTF-Sample-Models/tree/master/2.0/StainedGlassLamp（models/StainedGlassLamp.txt） | — |
| models/StainedGlassLamp.txt | 319 | 0ba537669b3e8091ad6afe5deb190f2c | credit/licence text itself | — |
| models/SunglassesKhronos.glb | 371188 | ea084ee1584ab38174896a7960dbb0bb | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/TransmissionRoughnessTest.glb | 393808 | 65c889bdef9913955e7e7b4ca5f10ac0 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/TwoSidedPlane.glb | 157956 | 8b5d37e2177eb6829c0010d99d843d8d | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/apartment.glb | 10961112 | 1340e2e235361d177e1253aec8a490a6 | * source: https://sketchfab.com/3d-models/mirrors-edge-apartment-interior-scene-9804e9f2fe284070b081c96ceaf8af96（models/apartment.txt） | camera-frame/custom-compose-shader, camera-frame/depth-of-field, camera-frame/hdr |
| models/apartment.txt | 360 | af1c03873c373143d2a45824a5d6649a | credit/licence text itself | — |
| models/area-lights-room.glb | 717712 | 24b93bf4c4846cd63bcac33b35af5408 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | camera-frame/post-processing |
| models/bench_wooden_01.glb | 4364604 | bfddefb0b45356eba02fa46787664435 | https://sketchfab.com/3d-models/bench-wooden-01-1400c9340d5049589deb43601462ac55（models/bench_wooden_01.txt） | — |
| models/bench_wooden_01.txt | 225 | 79d0ce905717699d1a21ed8d30016e23 | credit/licence text itself | — |
| models/bitmoji.glb | 1648412 | 1c6fc63b57d2ae3ee72af26d89f24608 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/boom-box.glb | 10945640 | bef32228dc2bf8be91814a9068e927c3 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/car-concept.glb | 2529100 | e7060d36a5d8306976ce27043def2f8a | * source: https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept（models/car-concept.txt） | demos/car-showcase |
| models/car-concept.txt | 488 | f0a00fbada14a597fd5bd34552ac92e8 | credit/licence text itself | — |
| models/car-showroom.glb | 373764 | 86442e10bd196239e180123e993834ab | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | demos/car-showcase |
| models/carbon-sphere.glb | 789400 | a071d4f920a5a4640ce9422020954e28 | * source: https://sketchfab.com/3d-models/carbon-60-sphere-5ef45e632eb8431998400ea73ddc51a5（models/carbon-sphere.txt） | camera-frame/volumetric-fog-shafts |
| models/carbon-sphere.txt | 835 | 330462d4ac42b0f0e08535f2f4f3865b | credit/licence text itself | — |
| models/cat.glb | 3618192 | d8002cf389dc2fc4ba05e5230dbb05e2 | * source: https://sketchfab.com/3d-models/egyptian-cat-statue-02b0456362f9442da46d39fb34b3ee5b（models/cat.txt） | camera-frame/depth-of-field |
| models/cat.txt | 351 | 7f6f00ec5a23103614eeb07ab596cfbc | credit/licence text itself | — |
| models/catapult.glb | 4233364 | 2cac2308010dc1ba1052ef110f55edf8 | * source: https://sketchfab.com/3d-models/atapult-1c33623dbe0049b98be97a750f27b51b（models/catapult.txt） | demos/catapult |
| models/catapult.txt | 325 | 00ca2b4868a4d5c6710e6d2b4b833423 | credit/licence text itself | — |
| models/cave-collision.glb | 94616 | 8ddc63a96f794249523e654efa1b7ea2 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/cave.glb | 690816 | 9080648ee9c5adad2c77c1eb019270a5 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/chess-board.glb | 1794452 | 438f59cb9e43c1685c4731060c7d3450 | * source: https://sketchfab.com/3d-models/chess-board-901eeeca884f4622ac37b7e8f7cb82c3（models/chess-board.txt） | — |
| models/chess-board.txt | 670 | b3d0be45a7bd6677ae61cbe712a2ba7b | credit/licence text itself | — |
| models/concrete-pavilion-probes.bin | 2007760 | f8df0af46c7c5c4718e9b304abb8443d | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/concrete-pavilion.glb | 2118148 | 8c262acc398296361dce06a92982f229 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/curiosity-rover.glb | 7439084 | 892ec7e42dfda81d9b705937fcb6430b | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/dispersion-test.glb | 2310944 | 01b3169808de0e785f48764cbf2845ce | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/drone.glb | 172180 | 0872a14bc494a0451c12ac11159c6c10 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/dry-sand-terrain.glb | 12793488 | 179617985c97160aa619e23620ef2d57 | https://sketchfab.com/3d-models/free-dry-sand-terrain-56c551e472b942de806afe90b1b9cdda（models/dry-sand-terrain.txt） | — |
| models/dry-sand-terrain.txt | 257 | e8383c559fa21a5ac014d1e16d94fca9 | credit/licence text itself | — |
| models/experimental-fighter.glb | 5044052 | 347654e0ed0b2144fea83f6e2ca02486 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | demos/splash-one |
| models/fps-map.glb | 10337532 | f50b50aed94a8811cc8f6c7e0de5c8a9 | https://sketchfab.com/3d-models/de-dust-2-with-real-light-4ce74cd95c584ce9b12b5ed9dc418db5（models/fps-map.txt） | camera-frame/auto-exposure |
| models/fps-map.txt | 244 | 81212bb2bdde57e09d95f741b8dca448 | credit/licence text itself | — |
| models/geometry-camera-light.glb | 4288 | be701955883309a9d82fd7f2a264aca3 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/house.glb | 825860 | 4f76290ba080bdca1ef8148ff8181692 | https://sketchfab.com/3d-models/house-scene-52772448c62348e0a4951b51758d5587（models/house.txt） | camera-frame/ink-outline |
| models/house.txt | 347 | 941d30eb84799eaf3e4a47bb6d12d6f3 | credit/licence text itself | — |
| models/jet-fighter.glb | 3564588 | 99681dabdb9b297628e6f20a08bd47c7 | Mitsubishi F-2 - Fighter Jet - Free by bohmerang on Sketchfab:（models/jet-fighter.txt） | — |
| models/jet-fighter.txt | 217 | 41347814bd6503f3804548b381c34b8f | credit/licence text itself | — |
| models/knight.glb | 2568984 | 7f6cd1de8faf92ebe1378e95f1856e69 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/laboratory.glb | 6098160 | 00e9059ddab1d0326f5e12e4321d1287 | https://sketchfab.com/3d-models/laboratory-e860e49837c044478db650868866a448（models/laboratory.txt） | camera-frame/ambient-occlusion |
| models/laboratory.txt | 214 | e4840f84f15bbbf0dbedc3ffa30906aa | credit/licence text itself | — |
| models/lounge-chair.glb | 1239932 | 33925ff793cb1f53f4b0a666e264ba8d | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/love.glb | 1606996 | e34ef9d4dd551fb4ed5f241824cd9d79 | * source: https://sketchfab.com/3d-models/love-neon-sign-02-9add8bfcb25943d0aae87e0af07c8e4d（models/love.txt） | camera-frame/custom-compose-shader, camera-frame/depth-of-field, camera-frame/hdr |
| models/love.txt | 351 | 6dd66634e7244036a0917153578cd959 | credit/licence text itself | — |
| models/low-poly-tree.glb | 120148 | 39223bf14e58b73e790539220a471c3f | https://sketchfab.com/3d-models/low-poly-tree-with-twisting-branches-4e2589134f2442bcbdab51c1f306cd58（models/low-poly-tree.txt） | — |
| models/low-poly-tree.txt | 243 | 27fa05481d49753648b29dc7bb20929a | credit/licence text itself | — |
| models/monkey.obj | 49281 | bcc4d0200410dedf873da7ca0d2bcad1 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/morph-stress-test.glb | 575900 | 5a37c00462d77641ef18d02214bdf46a | * source: https://github.com/KhronosGroup/glTF-Sample-Models/blob/master/2.0/MorphStressTest/README.md（models/morph-stress-test.txt） | — |
| models/morph-stress-test.txt | 323 | 8720683a8935da1834b520ce1cfb3a5d | credit/licence text itself | — |
| models/park_points.drc | 1069786 | 7f42433515c2cb3436cf3b8dd22e260d | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/pbr-house.glb | 69782380 | 318f958e97bf4450aece4878e7a81c32 | https://sketchfab.com/3d-models/house-03-pbr-c56521b89188460a99235dec8bcd0ed3（models/pbr-house.txt） | camera-frame/anti-aliasing, camera-frame/taa |
| models/pbr-house.txt | 211 | d4a2a5a688f9f274d7a418104b5a4890 | credit/licence text itself | — |
| models/playcanvas-cube.glb | 784132 | ee5ce473acc079324f6b7da8ab010593 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | camera-frame/anti-aliasing, camera-frame/taa |
| models/portal.glb | 580376 | 603429034d62a59e17c7e7969ecf8a38 | https://sketchfab.com/3d-models/portal-frame-da34b37a224e4e49b307c0b17a50af2c（models/portal.txt） | — |
| models/portal.txt | 293 | 925db300e1f8ab2ec3514214005d2d19 | credit/licence text itself | — |
| models/potted-plant.glb | 1180868 | afc3845a8fe3a2e95ace5e5664cc3ccc | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/robot-arm.glb | 6277980 | ba9ce41bab54b29a1fb49dfe99b2a7ef | https://sketchfab.com/3d-models/black-honey-robotic-arm-c50671f2a8e74de2a2e687103fdc93ab（models/robot-arm.txt） | — |
| models/robot-arm.txt | 229 | 2d11c350b4d4df5d8293b57f82dba424 | credit/licence text itself | — |
| models/simple-instancing.glb | 7356 | 8f0a8193cea99d7d4aa0ba009d4fa022 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/stanford-dragon-draco.glb | 538336 | a36c54fdfccc5191a64d546d1ee126c8 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/stanford-dragon-meshopt.glb | 786200 | 1ddcbe16355f69aa06eb370502775e70 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/stanford-dragon.glb | 4818792 | b71103521f4f9c6cbacb5e4478120830 | Model License:（models/stanford-dragon.txt） | — |
| models/stanford-dragon.txt | 971 | 4931b329df9f5d7b86f182546f634e9f | credit/licence text itself | — |
| models/statue.glb | 1333600 | d855acab9ddfe5717fbb1ccc3226315a | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | camera-frame/post-processing |
| models/stealth-frigate.glb | 1020100 | d75d1bcc8cd4387381f43141636ef63d | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | demos/splash-one |
| models/table-lamp.glb | 410172 | 46753552b3678bf6d60c6a179baad1f0 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/terrain.glb | 315176 | 6dc8b7f41c6180e9da151e81cb11c5f9 | https://sketchfab.com/3d-models/terrain-low-poly-248b21331315466e98d20c441935d99d（models/terrain.txt） | camera-frame/volumetric-fog, camera-frame/volumetric-fog-local-lights |
| models/terrain.txt | 268 | 85630132bf62b6d7252e595b647004e6 | credit/licence text itself | — |
| models/torus.glb | 81512 | 04ef843ddac97d493762bce4d7c7c185 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/trefoil-knot.glb | 416040 | b029f1736c17d9818d703dd61e3d9ef6 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/tropical-island.credits.txt | 1002 | ec68d3e4a8cdcc27052bd0310a63abdf | credit/licence text itself | — |
| models/tropical-island.glb | 6202860 | 2f3d0f9479ea000c8c9b218a2ab61eb1 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | camera-frame/dynamic-sky |
| models/turbofan.glb | 600960 | 3e45b0b00f0bc857b0975924f6e12d6c | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/tv.glb | 2744 | 831646f383da62fc84f0325ce331abfe | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/vr-gallery.glb | 1459740 | 5f8afe6b7fc5503e141424a973c51bbd | https://sketchfab.com/3d-models/vr-gallery-1e087aa25dc742e680accb15249bd6be（models/vr-gallery.txt） | — |
| models/vr-gallery.txt | 215 | 29a434612237342451a97154b44c6be3 | credit/licence text itself | — |
| models/wall-clock.glb | 257172 | e34a5eb684405477abf891eef3b2f815 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/xr-props.glb | 46304 | da7a6e1e4916bacff0de6b4c29606670 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/xr-studio-lit.glb | 744840 | 8418c3baf688b4bf6f3f1bd02b508bfa | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/xr-studio.glb | 665840 | 8aa8c1c591f805a80b6e9b130dcd4915 | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| models/xr-terrace.glb | 1306832 | 020cc63605a885546fce152c7205066b | Author:  Elin (https://sketchfab.com/ElinHohler)（models/tropical-island.credits.txt） | — |
| scripts/misc/gooch-material.mjs | 10612 | 6104cf7972279c821e80ddde8c92c361 | 未逐项标注（随 engine 仓分发） | — |
| scripts/misc/hatch-material.mjs | 15451 | bd42076c74e613085fc4db68386ed4dc | 未逐项标注（随 engine 仓分发） | — |
| scripts/misc/rotator.mjs | 319 | ece00a8b333be3cccf2eee9d66d5e840 | 未逐项标注（随 engine 仓分发） | — |
| scripts/misc/swarm.mjs | 4102 | 7e6d0e4b2ead499563b8f9d74daa1ae6 | 未逐项标注（随 engine 仓分发） | — |
| scripts/utils/area-light-lut-bin-gen.js | 308342 | a51318ccf15f9944f1daa7f512d74ebc | 未逐项标注（随 engine 仓分发） | — |
| sounds/click.mp3 | 1270 | b7b45852a66bf7020601ff42ee87db03 | into the public domain (CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/).（sounds/splash-one.credits.txt） | — |
| sounds/footsteps.mp3 | 87204 | 49c3e5f7a40ea9f668ddc76e3fc501e0 | into the public domain (CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/).（sounds/splash-one.credits.txt） | — |
| sounds/ocean-assault.json | 634 | bb77cc14441f95d5a0d694ddace07a1d | into the public domain (CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/).（sounds/splash-one.credits.txt） | demos/ocean-assault |
| sounds/ocean-assault.mp3 | 87791 | 832864eb305ac58fb2d8ce3c7ddfff0b | into the public domain (CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/).（sounds/splash-one.credits.txt） | demos/ocean-assault |
| sounds/splash-one-alarm.mp3 | 37973 | 7e396b4f0b02e2d29bdd9ba0ea759eb7 | into the public domain (CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/).（sounds/splash-one.credits.txt） | demos/splash-one |
| sounds/splash-one-engine.mp3 | 250818 | 34d1cadc62c9be46f84d6155e36c485f | into the public domain (CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/).（sounds/splash-one.credits.txt） | demos/splash-one |
| sounds/splash-one-launch.mp3 | 65244 | 60f2f3efa2d47353d77540dcaf768fb9 | into the public domain (CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/).（sounds/splash-one.credits.txt） | demos/splash-one |
| sounds/splash-one.credits.txt | 1254 | 31643806633e3112d878031c061254b3 | credit/licence text itself | — |
| spine/celestial-circus/celestial-circus-pma.atlas | 2810 | ef237c9180744560553894eca03d63f3 | Copyright (c) 2023-2025, Esoteric Software（spine/celestial-circus/license.txt） | — |
| spine/celestial-circus/celestial-circus-pma.png | 851944 | f4a59d2bcdf664edb37cfa5cb78c9719 | Copyright (c) 2023-2025, Esoteric Software（spine/celestial-circus/license.txt） | — |
| spine/celestial-circus/celestial-circus-pro.json | 169071 | f36fb55b4573b431cbadad5f4b08b8f6 | Copyright (c) 2023-2025, Esoteric Software（spine/celestial-circus/license.txt） | — |
| spine/celestial-circus/license.txt | 307 | 2cd89b6760de726269efd2e6e9f40710 | credit/licence text itself | — |
| spine/snowglobe/license.txt | 307 | eb44c75c764faf94428a6dcf145c1ed5 | credit/licence text itself | — |
| spine/snowglobe/snowglobe-pma.atlas | 3266 | 956100c2e459f947dde582876fe1b653 | Copyright (c) 2023-2024, Esoteric Software（spine/snowglobe/license.txt） | — |
| spine/snowglobe/snowglobe-pma.png | 621130 | 1e6bb974349172dfc7deefbf3c788079 | Copyright (c) 2023-2024, Esoteric Software（spine/snowglobe/license.txt） | — |
| spine/snowglobe/snowglobe-pma_2.png | 457670 | b51dbdaadcfa6877faef65649546b9f5 | Copyright (c) 2023-2024, Esoteric Software（spine/snowglobe/license.txt） | — |
| spine/snowglobe/snowglobe-pma_3.png | 228464 | d6eee9e3ed5b4955c24dc15f0dfcde68 | Copyright (c) 2023-2024, Esoteric Software（spine/snowglobe/license.txt） | — |
| spine/snowglobe/snowglobe-pro.skel | 44107 | c99076431b8615ed8d45215549a40bed | Copyright (c) 2023-2024, Esoteric Software（spine/snowglobe/license.txt） | — |
| spine/spineboy/license.txt | 306 | e1929a6368bbb6eeafbe48d4d53ff17b | credit/licence text itself | — |
| spine/spineboy/spineboy-pma.atlas | 1567 | 57467e7e6466ed31afb2d98746563c69 | Copyright (c) 2013, Esoteric Software LLC（spine/spineboy/license.txt） | — |
| spine/spineboy/spineboy-pma.png | 241053 | d5d3b518c9da89b2aacb16e0147d8e2f | Copyright (c) 2013, Esoteric Software LLC（spine/spineboy/license.txt） | — |
| spine/spineboy/spineboy-pro.json | 255660 | 30249dd4598909b398d739e8371cea8b | Copyright (c) 2013, Esoteric Software LLC（spine/spineboy/license.txt） | — |
| splats/apartment.sog | 8379050 | 452714091ad723753a58a6dec8bda3c5 | Model License:（splats/apartment.txt） | — |
| splats/apartment.txt | 289 | d3128879d32d841c331e713bb26c722e | credit/licence text itself | — |
| splats/apartment.voxel.bin | 885080 | 3f77d938fd02fe384cb826e2e58fcd01 | 未逐项标注（随 engine 仓分发） | — |
| splats/apartment.voxel.json | 653 | 2ae09137a22632f8de1310fcc668b66d | 未逐项标注（随 engine 仓分发） | — |
| splats/bicycle.sog | 14806497 | 5c9b68bab3d9cc8afca1f82e9db3b11d | 未逐项标注（随 engine 仓分发） | — |
| splats/biker.compressed.ply | 2487573 | 4fe94874e9df6ebbd923f51461d414ff | 未逐项标注（随 engine 仓分发） | — |
| splats/biker.glb | 9166460 | 6ce1eb5fc5538583933477c9bd69db72 | 未逐项标注（随 engine 仓分发） | — |
| splats/biker.spz | 2242956 | fbee19eddf16520d316bcce9762eb811 | 未逐项标注（随 engine 仓分发） | — |
| splats/guitar.compressed.ply | 1479876 | eebe2f8f4d13491ff053d0b8e445d9fb | 未逐项标注（随 engine 仓分发） | — |
| splats/hotel-culpture.compressed.ply | 16624487 | 5924ebcf070d39374a140b9aa8ce1abb | 未逐项标注（随 engine 仓分发） | — |
| splats/knock-community-hall.sog | 27830709 | 6361408bc011cf605467aff03e377175 | Model License:（splats/knock-community-hall.txt） | — |
| splats/knock-community-hall.txt | 308 | 0c61f0780d5bcc3eaa0ed6c5804c78c9 | credit/licence text itself | — |
| splats/playbot/0_0/means_l.webp | 1503808 | 6349cb6273f873fb91c10c7df6f8a93d | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/0_0/means_u.webp | 401730 | b3258e4d5548f1a8f629d804cbc383ff | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/0_0/meta.json | 15279 | 50ae9c69cb7dffaaa731bf98a540199b | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/0_0/quats.webp | 1631098 | 2620d60a29cafa1b317cb2ec47aa77c6 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/0_0/scales.webp | 1367472 | 18abb16791465ccf71a203975088ad9d | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/0_0/sh0.webp | 1495862 | a407be03aeb105adbab4827031d23af5 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/0_0/shN_centroids.webp | 1091088 | 4536ebd0545fd86f74c46905de5f45c0 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/0_0/shN_labels.webp | 993526 | fadeb0280baba74aac523f4d57b6fd49 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/1_0/means_l.webp | 752034 | 1903d9fabe70d415d673c811a008ad95 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/1_0/means_u.webp | 230440 | 56202304ac0002865aaa231bf828778b | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/1_0/meta.json | 15328 | a74e8b811ec3dd43fae1b7f5a393ccf2 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/1_0/quats.webp | 808076 | ddc24ac37a748526f0135b46c0e133a5 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/1_0/scales.webp | 681356 | e3cf16849c247a02ffb775f181c6b57b | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/1_0/sh0.webp | 764748 | 4cfe780421c10b47e0813de53a1e5fe5 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/1_0/shN_centroids.webp | 1118080 | 67564d321341c5129d3a34d463d15792 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/1_0/shN_labels.webp | 496350 | c7e85f888b76bf2dcc901dadc6d41688 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/2_0/means_l.webp | 375180 | 9df29ea0d8e3e5d1253b123097ba0de2 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/2_0/means_u.webp | 132588 | 439838edbc7525e276cd25c40baf06ce | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/2_0/meta.json | 15300 | 9ae2a8ae9c1653a789d0d6decef8c15d | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/2_0/quats.webp | 408076 | db49d74fdabc70e754ea337a8806addd | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/2_0/scales.webp | 341162 | 07a4f97ddbb723fab79e6ebdfa295a03 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/2_0/sh0.webp | 373814 | bcebd7a261d824f16bfca38f34dc8198 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/2_0/shN_centroids.webp | 1092048 | 3a89e98afe9ede0cb639b4f943503524 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/2_0/shN_labels.webp | 248692 | 05f46bfbb1aefd6d51a343a1b2df7a23 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/3_0/means_l.webp | 93200 | 245338c179e3b229e5c2e167f60f71e9 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/3_0/means_u.webp | 42732 | 5b0df12bad5c2669632f1b643a75b097 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/3_0/meta.json | 15327 | 691ad79b6fafea136d33baffa75e9ed0 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/3_0/quats.webp | 101266 | ab2aaaca358f5c7eca699158fff6b4b9 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/3_0/scales.webp | 85092 | 2fa97bcf1270f10051dc0ddcde4d4e89 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/3_0/sh0.webp | 92230 | 7e01c09226545a719efb89c9949f9777 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/3_0/shN_centroids.webp | 294260 | d4f1c499ab76ea083374017b3b5d7fc5 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/3_0/shN_labels.webp | 54128 | 63697cb9651c6a127ed843b2bc969fe0 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/4_0/means_l.webp | 25404 | 3c314a5b2644e78e4178c7908eb7c2fa | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/4_0/means_u.webp | 13752 | d2e75464da417f1d202d044ee180613d | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/4_0/meta.json | 15336 | 9a9768cbaaadd7e52d6b290f47929bdd | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/4_0/quats.webp | 27560 | 3c8d2580afd876e4c224d2158cd05e19 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/4_0/scales.webp | 24042 | 4b5fac07227ff83390b5394b9bad9cbc | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/4_0/sh0.webp | 24938 | 4eaff357bbdb2ad4dbe96c52d1439032 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/4_0/shN_centroids.webp | 139788 | ad9b5e81f1bbacf56723939ef0d0ba52 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/4_0/shN_labels.webp | 13774 | 92ac4895c74ecd8dc0b6822b13a9089e | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/5_0/means_l.webp | 9216 | 8535243af46bd4be806b2dad30663513 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/5_0/means_u.webp | 5738 | 0e4cddbf9ce8c0e0379da33ad00c981d | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/5_0/meta.json | 15406 | 6bc7b93a76c52db6c7d2e25fd0f5ea58 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/5_0/quats.webp | 9892 | c48cd2a535a6743d5cdf19b217de38c2 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/5_0/scales.webp | 8744 | cc56def986fd9c4e130928e56f121e39 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/5_0/sh0.webp | 8958 | fae2667400f253f2ecead8d07227e102 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/5_0/shN_centroids.webp | 36290 | 1c7b79d6ccd332972eba7e831cbd1bef | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/5_0/shN_labels.webp | 4254 | f9d16483d2f8509282501454e5499b68 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/6_0/means_l.webp | 5816 | 98fe87b629e44c820e1d143bf3d9c73f | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/6_0/means_u.webp | 3846 | 62779ced99764422d172d036e2748d60 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/6_0/meta.json | 15470 | 65ae6c5d43d4f7d5591a5220af833acf | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/6_0/quats.webp | 6236 | 8d5acf1efc0fee1fae18e308b3b0b70d | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/6_0/scales.webp | 5538 | bc239ec95294655287cc6dce60a39775 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/6_0/sh0.webp | 5648 | 700e6c69aeda4b6096e7eaac6efc1fcc | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/6_0/shN_centroids.webp | 19114 | 1ff0dc5595efaaad74c4511f3eef76b2 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/6_0/shN_labels.webp | 2470 | 0ca9a43cd59515ecc534b2f6bd3c1bfe | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/lod-meta.json | 1040 | 9a58050fe91bf80d8f54ae0398b5b6f0 | 未逐项标注（随 engine 仓分发） | — |
| splats/playbot/playbot.txt | 283 | 2f3e955c624ccb1b436bc60d9b3308cf | credit/licence text itself | — |
| splats/playcanvas-logo-v3/blind_0.webp | 77640 | 4311c149b2c6f6c18b624ef2f418f189 | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo-v3/means_l.webp | 923264 | 85ad4b1e774dec4e670dd7d020c2634d | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo-v3/means_u.webp | 336896 | 292961dbf1aab9e86f2182475152fe78 | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo-v3/meta.json | 10388 | 021192b77995968877cf5454af672138 | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo-v3/quats.webp | 872674 | 65cd533db8fcc17e3aee7381d3e791c8 | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo-v3/scales.webp | 812422 | 704049c5b983e0bba9b0bef776fd027f | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo-v3/sh0.webp | 985880 | 2b00f11c994f67537becfe6ed190aa39 | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo/means_l.webp | 923110 | a1365d530b08d9779b48b5af11c5aae7 | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo/means_u.webp | 336876 | 0fb67edb7749de3e53a6dde5b3771b47 | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo/meta.json | 1570 | f396de528bf77066f37a869061aed866 | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo/quats.webp | 973234 | e896c848c095811d4be3a413b5d61f29 | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo/scales.webp | 814650 | d384461933755af063a06df781d8cc9a | 未逐项标注（随 engine 仓分发） | — |
| splats/playcanvas-logo/sh0.webp | 1005594 | 77e248844b7a4fae97900911df92ae1d | 未逐项标注（随 engine 仓分发） | — |
| splats/saint-germain-villas.sog | 8713109 | c4564e07fa70e3ae0f1be2f5c9f0d98a | Model License:（splats/saint-germain-villas.txt） | demos/villa-sales |
| splats/saint-germain-villas.txt | 319 | 52531527c933bd4cf00ccf4dcf526fbf | credit/licence text itself | — |
| splats/skull.compressed.ply | 15127347 | 3af131384023a433d6de908782af59fb | 未逐项标注（随 engine 仓分发） | — |
| splats/skull.sog | 5431881 | 9759dc88ee59b556647dc9089a28a839 | 未逐项标注（随 engine 仓分发） | — |
| sprites/caveman.png | 11715 | a3127538c3bf5f2e666e39467e4566b8 | 未逐项标注（随 engine 仓分发） | — |
| sprites/ocean-assault.json | 10786 | b5e3c7d75dd5c96b7e9aab311ec98634 | 未逐项标注（随 engine 仓分发） | demos/ocean-assault |
| sprites/ocean-assault.png | 11843 | 5c443db3fea935f2b1003399cdf37a9f | 未逐项标注（随 engine 仓分发） | — |
| sprites/platformer.json | 10780 | 6c30a0db43e21f071f6bca5457e9cc00 | 未逐项标注（随 engine 仓分发） | — |
| sprites/platformer.png | 4943 | 87532821de0522adde68ff49b1f5985c | 未逐项标注（随 engine 仓分发） | — |
| sprites/prehistoric-tileset.png | 72436 | a53dc6c04d6de3f62dbc1eefb543fef2 | 未逐项标注（随 engine 仓分发） | — |
| textures/aerial_rocks_02_diff_1k.jpg | 254462 | 1023e682694e11e0c4836d26055ec6ce | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | camera-frame/lens-flare |
| textures/background_shoes.png | 284641 | 8a59caaae0d2d429632a0b64b371774f | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/bricks076a/Bricks076A-textures.txt | 909 | e2ec7a76b300428bbb31de3f40832082 | credit/licence text itself | — |
| textures/bricks076a/ao.webp | 284934 | 2f94604caedba6f1f669a7eba9fb6c84 | 未逐项标注（随 engine 仓分发） | — |
| textures/bricks076a/color.webp | 389038 | 08ebdc945a706f5736c53133a37cfddb | 未逐项标注（随 engine 仓分发） | — |
| textures/bricks076a/height.webp | 126314 | 9b6b0ed8560ce9dbec495cfb755ebafd | 未逐项标注（随 engine 仓分发） | — |
| textures/bricks076a/normal.webp | 561584 | c2f776ebdf10f3518023585acaa244e6 | 未逐项标注（随 engine 仓分发） | — |
| textures/bricks076a/roughness.webp | 163364 | 1a00bde241a7b3b442de95ca089139f3 | 未逐项标注（随 engine 仓分发） | — |
| textures/caustics.credits.txt | 280 | a513cc7c2366b05dc69205f778e4f2b6 | credit/licence text itself | — |
| textures/caustics.jpg | 77554 | 42afd4150e95826d42114c82ef9f40b9 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | camera-frame/dynamic-sky |
| textures/channels.png | 10555 | 47e30f995be6b91f2887709b9133a463 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/checkboard.png | 637 | a14462ba8f850219af39a32d7e86591f | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/checkerboard-black-white.png | 642 | 50dbe486f3e3dccab8a094d8812a2f3e | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/clouds.jpg | 31968 | 7e5b48aec4447a6a2c5eef45d7390f0f | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/coast_sand_rocks_02_diff_1k.jpg | 189712 | 1e55685af313e46df2808996744c5556 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/colors.webp | 52272 | 8a569a8f742ff559109e008d710d1298 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | camera-frame/hdr |
| textures/flakes5c.png | 101426 | 29cd4d57df8ff55cafa76be5f33e1a22 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/flakes5n.png | 552532 | b2f414559c39c03c860754b3607ff64f | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/flakes5o.png | 101426 | 0408e968199aa64b2d40124f3d202b69 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/gear.png | 697502 | d25e9b7af111dd5466b3b57651523f45 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/ground092c/Ground092C-textures.txt | 910 | 069df9f2397e8cc51169cead8c346965 | credit/licence text itself | — |
| textures/ground092c/ao.webp | 25600 | bea77157c8b552ce68780a10e80511d4 | 未逐项标注（随 engine 仓分发） | — |
| textures/ground092c/color.webp | 115118 | 540cfd4c0949f16fb4f48c4397bab3bd | 未逐项标注（随 engine 仓分发） | — |
| textures/ground092c/height.webp | 84702 | bd4e60823a0f94a7752d167dad19e283 | 未逐项标注（随 engine 仓分发） | — |
| textures/ground092c/normal.webp | 265132 | dab4cd354097a4481b6e606c79c403c6 | 未逐项标注（随 engine 仓分发） | — |
| textures/ground092c/roughness.webp | 284968 | d8de9d8d66f7abcc93dd1accd9b6901f | 未逐项标注（随 engine 仓分发） | — |
| textures/hatch-0.jpg | 32167 | 1485c7e85caecfdf2745d97afde208eb | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/hatch-1.jpg | 44900 | dfe17fa9a95e71458db24b726e1b6d6e | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/hatch-2.jpg | 47275 | d089440021ffa3ee7289f30c9e2b4ac9 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/hatch-3.jpg | 60641 | 270422b5dfde36c880be062532866c26 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/hatch-4.jpg | 61267 | 5cf8811e9232fd29c37064daaef1a360 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/hatch-5.jpg | 57296 | 39488d8736910fa7126b5cd48e156a4a | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/hatch-textures.txt | 100 | c6b54562881d7a12db9db989cc329c2f | credit/licence text itself | — |
| textures/heart.png | 3270 | 3c57978bfb799d4dd37bacfae387cc8c | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/lens-flare/anamorphic_double.png | 6099 | 49684f40917fae06a278e26e92d2721e | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/anamorphic_glow.png | 17052 | 40905afe8521c6a996c9a955f7793c42 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/anamorphic_streak.png | 7155 | 073c34a0581d338ee46462dbd52a9a43 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/burst_hex.png | 19111 | 6858fb4ddab1de32444f0d14da17788a | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/burst_star.png | 21567 | 5abcbfa1bddf9c40a4c8ca762252a999 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/burst_wide.png | 17808 | c0c53935feeced37bb63d8a3f3cbef54 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/glint.png | 26666 | e03c3bc21461181f5269f1b4a83e0861 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/glow_asym.png | 27990 | 630c8feb2a25b0b7854af4d44312adc9 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/glow_disc.png | 26751 | ccaa3dc2cc4c6a8be4a2298c4e6c9ea1 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/glow_egg.png | 28104 | 8b15e7b7c7f0234c9be3a793c5c9a3b8 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/glow_rim.png | 38197 | b2b999acf7a79ecca555ef3a9e34835c | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/glow_soft.png | 22607 | 5d471fa932b5bcf35a544d05d9f0f991 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/halo.png | 33305 | cb1c1b48394941ce2f4bfca76f3e0c89 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/iris_hexagon.png | 32854 | bc42828401da608f1f9ba1b7a6695a91 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/iris_pentagon.png | 33568 | e42f34531ed9cb59efb20dddd3e3f128 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/iris_round.png | 39035 | 7533522ebc2bea2161d0602da8b2bfec | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/iris_smear.png | 19140 | e14454d1d45567e611c82a55b6a676c7 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/iris_triangle.png | 28205 | ae5820187e60cc202841840e8b38d987 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/lens-flare.txt | 445 | 8bfee25b5ac1eb708d19c5a3047270fb | credit/licence text itself | — |
| textures/lens-flare/spectrum_arc.png | 65656 | edf357a0b879a1a0c40325fb6c0a5e53 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/spectrum_ring.png | 73523 | 1300191dfc411d68d49453ae860f973a | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/spectrum_smudge.png | 16661 | 9a959f0ef5b8c3f6e00efc9be03c7620 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/spike_4.png | 21053 | b5b6ff7ff9285e1fd9b669129af152cc | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/spike_6.png | 18349 | a58cadef72928346ff10d38e8b6d1100 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/spike_8.png | 15330 | 2c645263cb9d1ddad6ea64075dcbaca7 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/spike_asym.png | 14427 | 097df2e70b156f0cb25b8d765461977f | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/streak_smudge.png | 11056 | da681cf99b2361650a78e87c76ff28b0 | 未逐项标注（随 engine 仓分发） | — |
| textures/lens-flare/streak_thin.png | 4784 | 77bab295f0f4bb6faecc5ea6fac0356e | 未逐项标注（随 engine 仓分发） | — |
| textures/normal-map.png | 610215 | 297ead010b706bbfbfc15253f7c3b3f8 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | camera-frame/dynamic-sky |
| textures/particles-bonus.png | 78377 | 44cd7a54dd067341bb094a79f0d2627f | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/particles-coins.png | 510370 | 9f9b71c4b72396df1f51a71ef1b54b2c | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/particles-numbers.png | 3883 | 580dc763a224c03f7587c7891798212f | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/pc-gray.png | 4319 | 71291d26bdc24393b18a5ff64d12f275 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/playcanvas-grey.png | 5809 | dc2dbf9a5a19c913af51ce145f30753e | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/playcanvas.dds | 259328 | 31253acfe57d6b21a6e4d4167a9bb757 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/playcanvas.ktx2 | 13202 | 6aac6f487c68e40aa0adccf8e83823d4 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/playcanvas.png | 101043 | f747d5927169f170f8a909eb86c1a26a | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/rock_boulder_cracked_diff_1k.jpg | 226283 | d9900585e6e16dbe1d3d8c71148c11fb | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/rocky_trail_diff_1k.jpg | 272460 | 57ab69f44f0d00078795fa2354746e6c | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/seaside-rocks01-ao.jpg | 160047 | 35cc0cce5748af9602a05f1ff23ee26c | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/seaside-rocks01-color.basis | 250661 | f87e9ca623d4a34d71e1907a11d7be21 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/seaside-rocks01-color.jpg | 150640 | 266b8a445c59cef7f7d105b3b0bee136 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/seaside-rocks01-diffuse-alpha.png | 191263 | c5c021238d8f21771257d1caf0590428 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/seaside-rocks01-gloss.basis | 152426 | 0abbd5c14caf8a3a1ba7a1c485a7bbe1 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/seaside-rocks01-gloss.jpg | 70639 | e13a2fc4010d847310f9564d2ba946b8 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/seaside-rocks01-height.jpg | 68119 | 9d01fa706108183467e609c8c93a96f0 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/seaside-rocks01-normal.basis | 288507 | 4c16b3eb48fd750994771c778c478906 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/seaside-rocks01-normal.jpg | 135662 | 4b79be16cc98f3c93f72b0d213529cd0 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/seaside-rocks01-roughness.jpg | 94205 | 012d6b94859740a6ba9a1ece5f31bd02 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/snowflake.png | 847 | 8ef75b7f327b303bb40219c92ef99a86 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/spark.png | 7041 | 39e243fe5e310a357ca99aead5412024 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | camera-frame/ink-outline |
| textures/terrain/Canyon-Diffuse.jpg | 2576704 | 7fd65aefc858690a9274e9918d37214f | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/Canyon-Height.jpg | 107360 | 955d29222c69f28b0595567edb3e3496 | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/Canyon-textures.txt | 248 | 939e831892ead1a6ce1d3b703c61f8ef | credit/licence text itself | — |
| textures/terrain/aerial_beach_01_diff_1k.jpg | 91295 | a7e54e422e4eb71ce7b91bb826ce7b5d | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/aerial_beach_01_nor_1k.jpg | 262388 | 9e16748f20fa684f952636fe2e34324c | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/aerial_grass_rock_diff_1k.jpg | 210946 | ddf195b1c45d12730ab49448830e756e | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/aerial_grass_rock_nor_1k.jpg | 316388 | a0c727d04f227b87cd4155e5fc654bbe | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/aerial_rocks_02_diff_1k.jpg | 270756 | 06dd6fe36f0f5e0e12ddaf8acb44823a | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | camera-frame/lens-flare |
| textures/terrain/aerial_rocks_02_nor_1k.jpg | 412136 | db5bc40c8464562cadedeb1695284b2f | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/dirt_aerial_02_diff_1k.jpg | 147981 | 905a442b864d2e1eca8c2c58689329c2 | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/dirt_aerial_02_nor_1k.jpg | 221059 | 98bcc45f310ddc7776f18f6f339cb43e | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/polyhaven.credits.txt | 1204 | a95848afd8afd4ab6015c9aa2ec9829e | credit/licence text itself | — |
| textures/terrain/rock_face_03_diff_1k.jpg | 836920 | 6edff8e0fc9ede0c60846e59e20bf3c0 | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/rock_face_03_nor_1k.jpg | 1019465 | 713b63db0119f1ff9c4452eea2e3adf0 | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/sparse_grass_diff_1k.jpg | 201707 | dace1523eb66e750086fe759283fc517 | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/terrain/sparse_grass_nor_1k.jpg | 505901 | 8108ec76952d0041659fa02225894ade | The ground textures of the jet fighter example - scanned materials from Poly Haven, released into（textures/terrain/polyhaven.credits.txt） | — |
| textures/transparent.png | 8463 | eab690b4db5e1c497fd0052510fc9a8a | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| textures/vfx/bullet-hole-decal.webp | 12176 | dcc1a3f8a55a3ca5bbb9f2351b7cf343 | 未逐项标注（随 engine 仓分发） | — |
| textures/vfx/explosion-flipbook.webp | 999062 | 290721b258ba8bc69f6633eddeb2e4fd | 未逐项标注（随 engine 仓分发） | — |
| textures/vfx/rune-decal.webp | 41760 | af4bdaf27664d8d4ee9adf4cf12c1d5a | 未逐项标注（随 engine 仓分发） | — |
| textures/vfx/scorch-decal.webp | 54706 | 784aab9271a4a26c16238e34623dcc7a | 未逐项标注（随 engine 仓分发） | — |
| textures/vfx/smoke-flipbook.webp | 729582 | b5e2ae4b8836ed338dfaef1982523486 | 未逐项标注（随 engine 仓分发） | — |
| textures/vfx/vfx-textures.txt | 462 | eb8d7acaaea08c47516e79cb899d6d5d | credit/licence text itself | — |
| textures/villa-floor-plan.webp | 82558 | c86c41e773ae50757f366c75d49b5777 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | demos/villa-sales |
| textures/xr-studio/dusk-floor.webp | 72368 | 05251a77cf241ceffed2a5fa42035d25 | 未逐项标注（随 engine 仓分发） | — |
| textures/xr-studio/dusk-furniture.webp | 287952 | b3d6ce311eba6c3b04688c14377bffaf | 未逐项标注（随 engine 仓分发） | — |
| textures/xr-studio/dusk-lights.webp | 3962 | 147fdfbf21ddc48b3d6d204393a2a202 | 未逐项标注（随 engine 仓分发） | — |
| textures/xr-studio/dusk-walls.webp | 75502 | 800e0b898b76add332f75e9e71e9269c | 未逐项标注（随 engine 仓分发） | — |
| textures/xr-studio/night-floor.webp | 51306 | 507e6fa640d82aae639268ffc764c51a | 未逐项标注（随 engine 仓分发） | — |
| textures/xr-studio/night-furniture.webp | 217420 | 396a6171ec1ccf38ec97f89a2739b81c | 未逐项标注（随 engine 仓分发） | — |
| textures/xr-studio/night-lights.webp | 3740 | 5be2a0b211a89003521660e66e4e84ee | 未逐项标注（随 engine 仓分发） | — |
| textures/xr-studio/night-walls.webp | 72490 | dbe98fe6421223fd1b0c2697fee4847e | 未逐项标注（随 engine 仓分发） | — |
| textures/xr-terrace-lightmap.webp | 205708 | a75afd8b5ad844ef2b6e11d9537f2660 | Source:  https://opengameart.org/content/caustic-lighting（textures/caustics.credits.txt） | — |
| ui/landscape.png | 16909 | d258ac40d71ccf893835cfd2c5fe3c0b | 未逐项标注（随 engine 仓分发） | — |
| ui/level-crypt.png | 7476 | 29c5b3cdf7bf7bf3ec6e0967ebd24b94 | 未逐项标注（随 engine 仓分发） | — |
| ui/level-desert.png | 8880 | 5facc2a5c9061461aba8a3ee0cd9a403 | 未逐项标注（随 engine 仓分发） | — |
| ui/level-forest.png | 9733 | 3a2b3a6fdef49739fe8ce41f1c143c97 | 未逐项标注（随 engine 仓分发） | — |
| ui/level-peak.png | 7685 | cb506a4d8cf7e24ffe03470a2868dd4f | 未逐项标注（随 engine 仓分发） | — |
| ui/menu-button.png | 3872 | 694b0a904be00d0d913db37defca1f3d | 未逐项标注（随 engine 仓分发） | — |
| ui/ui-atlas.mjs | 4774 | 341bde07249c62d0dc8cda69aa1c3e2b | 未逐项标注（随 engine 仓分发） | — |
| ui/ui-atlas.png | 66605 | b03ed5ff8f3711670f7ec59fad9815fa | 未逐项标注（随 engine 仓分发） | — |
| ui/world-map.png | 17653 | 7ca7073da61c9615a922b1beba932227 | 未逐项标注（随 engine 仓分发） | — |
| vat/lumberjack.glb | 3951676 | 4ba274d80edf4b15b135cc9be6b98e77 | https://sketchfab.com/3d-models/low-poly-lumberjack-a93a29105fc44bf594f8100b7726bcec（vat/lumberjack.txt） | — |
| vat/lumberjack.txt | 434 | 504d05da2634686d8302c883f58e8905 | credit/licence text itself | — |
| vat/lumberjack.vat | 2202456 | ea3330f87a388adb77641a85c0267744 | https://sketchfab.com/3d-models/low-poly-lumberjack-a93a29105fc44bf594f8100b7726bcec（vat/lumberjack.txt） | demos/catapult |
| video/SampleVideo_1280x720_1mb.mp4 | 1055736 | d55bddf8d62910879ed9f605522149a8 | 未逐项标注（随 engine 仓分发） | camera-frame/volumetric-fog-shafts |
| wasm/README.md | 1152 | 48ec2a38ce9abda1b8a32142a90084f3 | 未逐项标注（随 engine 仓分发） | — |
| wasm/ammo/ammo.js | 2010408 | e7ee07414b8d104be5170827e00e5715 | 未逐项标注（随 engine 仓分发） | camera-frame/auto-exposure |
| wasm/ammo/ammo.wasm.js | 453324 | f9fb2e84c0f45af4103fe1c5c8390c2d | 未逐项标注（随 engine 仓分发） | camera-frame/auto-exposure |
| wasm/ammo/ammo.wasm.wasm | 750028 | ca142ad9e4fe5f13f112657761c8b008 | 未逐项标注（随 engine 仓分发） | camera-frame/auto-exposure |
| wasm/basis/basis.js | 1038957 | 2872fd4901e238b4cfaf55e6abab7776 | 未逐项标注（随 engine 仓分发） | — |
| wasm/basis/basis.wasm.js | 60106 | 857b905d7d34143f4dd02edb4484cd21 | 未逐项标注（随 engine 仓分发） | — |
| wasm/basis/basis.wasm.wasm | 611602 | 7ebe033aa225bbba197a081f8dd37c1f | 未逐项标注（随 engine 仓分发） | — |
| wasm/draco/draco.js | 719410 | 69b56a1d86b226ea41399f572eccc9ce | 未逐项标注（随 engine 仓分发） | camera-frame/ambient-occlusion, camera-frame/dynamic-sky, camera-frame/volumetric-fog-shafts, demos/car-showcase |
| wasm/draco/draco.wasm.js | 58763 | 5900efaec20d6859eb66417fedb1acb4 | 未逐项标注（随 engine 仓分发） | camera-frame/ambient-occlusion, camera-frame/dynamic-sky, camera-frame/volumetric-fog-shafts, demos/car-showcase |
| wasm/draco/draco.wasm.wasm | 285747 | 31d6fb9b3962cd0ecb3135c26f52fe41 | 未逐项标注（随 engine 仓分发） | camera-frame/ambient-occlusion, camera-frame/dynamic-sky, camera-frame/volumetric-fog-shafts, demos/car-showcase |
| wasm/glslang/glslang.js | 14904 | 3cda7bd88e704ab6563684e85671d88c | 未逐项标注（随 engine 仓分发） | — |
| wasm/glslang/glslang.wasm | 943680 | 6bd05b7330736d1f475164bfb4541728 | 未逐项标注（随 engine 仓分发） | — |
| wasm/meshopt/meshopt_decoder.mjs | 29019 | 2907a90d15beda668fe2fff8adc19717 | 未逐项标注（随 engine 仓分发） | — |
| wasm/meshopt/meshopt_encoder.js | 24363 | 972fe5ed95a32ae22f361bdc40050d7a | 未逐项标注（随 engine 仓分发） | — |
| wasm/twgsl/twgsl.js | 74555 | f562bf7d6b7fb0230c77550321a93180 | 未逐项标注（随 engine 仓分发） | — |
| wasm/twgsl/twgsl.wasm | 1702916 | 05e04a90f27175bc76da3ac02149999b | 未逐项标注（随 engine 仓分发） | — |
| wasm/zstd/zstd.wasm.js | 2992 | c956836175deca540b36eb4f2cfd1431 | 未逐项标注（随 engine 仓分发） | — |
| wasm/zstd/zstd.wasm.wasm | 54394 | 8b41cd33f387e9104599704a6fadc426 | 未逐项标注（随 engine 仓分发） | — |
