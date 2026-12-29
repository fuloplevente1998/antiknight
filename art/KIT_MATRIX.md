# Reverse Platformer · környezeti készletek

A számozás a [tíz mockup](https://github.com/fuloplevente1998/reverse-supermario/tree/407f7ca256d0e8f7b7c5870141f88f030c853c70/art/references/stage-mockups-2026-10-01) képcímeit követi. A kódnevek forrása a main 00fdc9f verziójában a scripts/stage_generator.gd STAGES tömbje. A 4–10. sor csak azonosítás, a grafikai munka jóváhagyásra vár.

| Mockup | Kód | 1. Közös váz | 2. Bőr és rátét | 3. Saját elemek |
|---|---|---|---|---|
| Várudvar | 1 VÁRUDVAR | A | eredeti mészkő, zászló, tűztál, ciprus | kész kapu, torony és udvari kellékek |
| A Királyi Kertek | 2 TÖRÖTT HÍD | A | kert, borostyán, rózsa, kőkorlát, zászló, ciprus | pavilon, pergola, rózsaív, kút, szobor, sövény, urna, tavirózsás tó, kőhíd |
| Sas-szirt | 3 TÜSKEKERT | A | szirt, borostyán, kőkorlát, zászló, tűztál, láda, torony, a kert kőhídja | szirt, sas, fészek, kötélhíd, állvány, daru, láncos teherlift, vízesés, hegyvonulat |
| Dermedt Bástya | 4 JÉGGERINC | A | vár | vár |
| Vaskohó | 5 PARÁZSKOHÓ | A | vár | vár |
| Szélmalom-völgy | 6 FŰRÉSZMALOM | A | vár | vár |
| Az elfeledett katakombák | 7 ŐRTORONY | A | vár | vár |
| Árnyékszurdok | 8 HÍDLÁNC | A | vár | vár |
| Feketeerdő erődje | 9 ALKONYÚT | A | vár | vár |
| A Korona Citadellája | 10 TRÓNŐRSÉG | A | vár | vár |

## Váz és illesztés

Az A készlet változatlan. Godot 4.7.2 alatt mindegyik mélysége 2 m, magassága 3,12 m. A stage1_wall_ashlar és stage1_wall_arcade szélessége 4 m, a stage1_wall_stairs szélessége 3 m, a stage1_wall_end lezáróé 2 m. Saroknál a 2 × 2 m-es lezáróhoz 90°-ban fordul a következő szakasz. A járósíkhoz képest az alap −3,12 m.

A díszhidak külön látványelemek. A kerti ív 4 m-es közbe kerül −2,21 m alappal. A szirti híd 8 m-es közbe kerül −0,718 m alappal, a szélső deszkák felső lapja így a járósíkra ér. A közép 0,512 m-rel lejjebb van. A daru talpa az oszlop alatt van, a csiga helye helyi X +2 m, Y +3,76 m. A teherlift felső vége Y +3,22 m. A víz, a lift és a sas statikus. A jelenetek látványtervek, a járófelületek és az ütközés beállítása a kódszál feladata.

## Paletták

| Bőr | Stone | StoneTrim | Wood | Cloth | Metal | Foliage |
|---|---|---|---|---|---|---|
| [Kert](../assets/materials/stage2/) | #CBA779 | #FFE6BB | #78442B | #B81834 | #DBA647 | #48762C |
| [Szirt](../assets/materials/stage3/) | #817367 | #D9BD91 | #87502B | #AA2131 | #463936 | #3F592E |

A két mappában hat-hat Godot StandardMaterial3D található. Az anyag neve a táblázat fejléce, fájlneve kisbetűs. A régi felületekhez a Limestone → Stone, Gold → StoneTrim, Oak → Wood, Velvet → Cloth, Steel → Metal, Foliage → Foliage megfeleltetés használható. Felületenként cserélhetők. A sima palettaanyag felülírja az eredeti textúrát és színárnyalatokat. A részletes megjelenéshez az eredeti anyag maradjon, azon az alapszín módosítható. A GLB-k COLOR_0 csatornája hordozza a helyi árnyalatokat, például a rózsaszirmokat és a víz színét. A víz külön Water felületet kapott, a hat cserélhető sloton kívül. A 70/30 cél az ismétlődő pályaelemekre vonatkozik, a bemutatók az egyedi elemeket sűrítik.

## Jelenetek

| Nézet | Forrás | Render | Látható háromszög |
|---|---|---|---:|
| Külső várudvar | [Blender](source/world/stage1_third.blend) | [PNG](renders/biomes/stage1_third.png) | 131 406 |
| Királyi Kertek | [Blender](source/world/stage2_vista.blend) | [PNG](renders/biomes/stage2_vista.png) | 143 488 |
| Sas-szirt | [Blender](source/world/stage3_vista.blend) | [PNG](renders/biomes/stage3_vista.png) | 105 692 |

## Fájllista és mérés

Godot 4.7.2, GLTFDocument, világkoordináták. Minden új modell alapja Y = 0 m, a gyökér SceneryRuntime. Blenderben +Y felel meg a Godot −Z iránynak.

| Modell | X × Y × Z (m) | Háromszög | Fájlok |
|---|---|---:|---|
| kit_balustrade | 2.000 × 1.073 × 0.360 | 1348 | [Blender](source/world/kit_balustrade.blend) · [GLB](../assets/models/kit_balustrade.glb) · [PNG](renders/biomes/kit_balustrade.png) |
| kit_ivy | 2.017 × 1.386 × 0.259 | 1748 | [Blender](source/world/kit_ivy.blend) · [GLB](../assets/models/kit_ivy.glb) · [PNG](renders/biomes/kit_ivy.png) |
| kit_roses | 2.469 × 0.500 × 0.491 | 2080 | [Blender](source/world/kit_roses.blend) · [GLB](../assets/models/kit_roses.glb) · [PNG](renders/biomes/kit_roses.png) |
| stage2_arch_bridge | 4.000 × 2.210 × 2.000 | 948 | [Blender](source/world/stage2_arch_bridge.blend) · [GLB](../assets/models/stage2_arch_bridge.glb) · [PNG](renders/biomes/stage2_arch_bridge.png) |
| stage2_fountain | 2.513 × 3.001 × 2.572 | 1692 | [Blender](source/world/stage2_fountain.blend) · [GLB](../assets/models/stage2_fountain.glb) · [PNG](renders/biomes/stage2_fountain.png) |
| stage2_hedge | 1.996 × 1.554 × 1.091 | 3412 | [Blender](source/world/stage2_hedge.blend) · [GLB](../assets/models/stage2_hedge.glb) · [PNG](renders/biomes/stage2_hedge.png) |
| stage2_lily_pond | 4.000 × 0.263 × 4.000 | 1020 | [Blender](source/world/stage2_lily_pond.blend) · [GLB](../assets/models/stage2_lily_pond.glb) · [PNG](renders/biomes/stage2_lily_pond.png) |
| stage2_pergola | 4.520 × 3.710 × 2.520 | 1028 | [Blender](source/world/stage2_pergola.blend) · [GLB](../assets/models/stage2_pergola.glb) · [PNG](renders/biomes/stage2_pergola.png) |
| stage2_rose_arch | 3.656 × 4.450 × 0.867 | 4092 | [Blender](source/world/stage2_rose_arch.blend) · [GLB](../assets/models/stage2_rose_arch.glb) · [PNG](renders/biomes/stage2_rose_arch.png) |
| stage2_rotunda | 4.600 × 5.930 × 4.600 | 3880 | [Blender](source/world/stage2_rotunda.blend) · [GLB](../assets/models/stage2_rotunda.glb) · [PNG](renders/biomes/stage2_rotunda.png) |
| stage2_statue | 1.000 × 3.330 × 1.030 | 844 | [Blender](source/world/stage2_statue.blend) · [GLB](../assets/models/stage2_statue.glb) · [PNG](renders/biomes/stage2_statue.png) |
| stage2_urn | 1.233 × 1.260 × 1.143 | 3004 | [Blender](source/world/stage2_urn.blend) · [GLB](../assets/models/stage2_urn.glb) · [PNG](renders/biomes/stage2_urn.png) |
| stage3_cascade | 2.314 × 3.176 × 0.650 | 728 | [Blender](source/world/stage3_cascade.blend) · [GLB](../assets/models/stage3_cascade.glb) · [PNG](renders/biomes/stage3_cascade.png) |
| stage3_chain_lift | 1.530 × 3.220 × 1.400 | 3588 | [Blender](source/world/stage3_chain_lift.blend) · [GLB](../assets/models/stage3_chain_lift.glb) · [PNG](renders/biomes/stage3_chain_lift.png) |
| stage3_crag | 4.080 × 5.437 × 3.666 | 1314 | [Blender](source/world/stage3_crag.blend) · [GLB](../assets/models/stage3_crag.glb) · [PNG](renders/biomes/stage3_crag.png) |
| stage3_eagle | 3.785 × 0.782 × 1.856 | 1084 | [Blender](source/world/stage3_eagle.blend) · [GLB](../assets/models/stage3_eagle.glb) · [PNG](renders/biomes/stage3_eagle.png) |
| stage3_eyrie | 1.661 × 0.670 × 1.677 | 1398 | [Blender](source/world/stage3_eyrie.blend) · [GLB](../assets/models/stage3_eyrie.glb) · [PNG](renders/biomes/stage3_eyrie.png) |
| stage3_hoist | 2.800 × 4.024 × 0.655 | 308 | [Blender](source/world/stage3_hoist.blend) · [GLB](../assets/models/stage3_hoist.glb) · [PNG](renders/biomes/stage3_hoist.png) |
| stage3_peaks | 7.687 × 7.967 × 5.123 | 684 | [Blender](source/world/stage3_peaks.blend) · [GLB](../assets/models/stage3_peaks.glb) · [PNG](renders/biomes/stage3_peaks.png) |
| stage3_rope_bridge | 7.997 × 1.846 × 1.889 | 3772 | [Blender](source/world/stage3_rope_bridge.blend) · [GLB](../assets/models/stage3_rope_bridge.glb) · [PNG](renders/biomes/stage3_rope_bridge.png) |
| stage3_scaffold | 2.522 × 4.000 × 2.100 | 708 | [Blender](source/world/stage3_scaffold.blend) · [GLB](../assets/models/stage3_scaffold.glb) · [PNG](renders/biomes/stage3_scaffold.png) |
