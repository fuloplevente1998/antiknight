# Reverse Platformer · környezeti készletek

A számozás a [tíz mockup](https://github.com/fuloplevente1998/reverse-supermario/tree/407f7ca256d0e8f7b7c5870141f88f030c853c70/art/references/stage-mockups-2026-10-01) képcímeit követi. A kódnevek forrása a main 00fdc9f verziójában a scripts/stage_generator.gd STAGES tömbje. A készletek Blender-látványtervek és importálható modellek. A kódbeli pályanevek változatlanok.

| Mockup | Kód | 1. Közös váz | 2. Bőr és rátét | 3. Saját elemek |
|---|---|---|---|---|
| Várudvar | 1 VÁRUDVAR | A | eredeti mészkő, zászló, tűztál, ciprus | kész kapu, torony és udvari kellékek |
| A Királyi Kertek | 2 TÖRÖTT HÍD | A | kert, borostyán, rózsa, kőkorlát, zászló, ciprus | pavilon, pergola, rózsaív, kút, szobor, sövény, urna, tavirózsás tó, kőhíd |
| Sas-szirt | 3 TÜSKEKERT | A | szirt, borostyán, kőkorlát, zászló, tűztál, láda, torony, a kert kőhídja | szirt, sas, fészek, kötélhíd, állvány, daru, láncos teherlift, vízesés, hegyvonulat |
| Dermedt Bástya | 4 JÉGGERINC | A | hó, jégcsap, faállvány, hegyvonulat, tűztál | jégkapu, kék lobogó, jégtömb, jéghíd |
| Vaskohó | 5 PARÁZSKOHÓ | A | lánc, korom, izzó repedés, faállvány, kapu, zászló | kohótorony, olvasztóüst, lávamező, öntősugár, rácsos járda |
| Szélmalom-völgy | 6 FŰRÉSZMALOM | A | kerítés, borostyán, kőhíd, tavirózsás tó, hordó, ciprus | szélmalom, tanya, búzás szekér, gabona, napraforgók |
| Az elfeledett katakombák | 7 ŐRTORONY | A | lánc, függőketrec, kőhíd, tűztál | boltozat, csontház, ereklyetartó, gyertyák, koponyás zászló, tüskék |
| Árnyékszurdok | 8 HÍDLÁNC | A | ketrec, lánc, borostyán, száraz fa, fenyves, kapu | szurdokfal, törött híd, viadukt, rongyos lobogó, faemelvény |
| Feketeerdő erődje | 9 ALKONYÚT | A | borostyán, szurdokfal, kapu, tűztál | romfal, romív, paliszád, őrplatform, őrtorony, két lovagszobor, száraz fa, ködös fenyves |
| A Korona Citadellája | 10 TRÓNŐRSÉG | A | kőkorlát, őrtorony, tűztál | két királyszobor, üvegablakos kapu, vízesés, trebuchet, oroszlán, háromíves híd, királyi lobogó |

## Oldalnézeti parallax · 1–10. pálya

A [rétegek](../assets/backgrounds/parallax/) a meglévő modellekből előre renderelt, fényekkel és árnyékokkal együtt mentett hátterek. A kép nem tartalmaz játszható szereplőt, irányítást vagy ütközést. A díszletben megjelenő kapu, híd és veszély csak látványelem. A kamera és a játékbeli láthatóság beállítása a kódszál feladata.

| Réteg hátulról előre | Vízszintes sebesség a kamerához képest | Rajzolási sorrend |
|---|---:|---|
| 01_sky.webp | 0% | Teli égbolt |
| 02_far.webp | 7% | Távoli látkép |
| 03_middle.webp | 19% | Jellegzetes épületek |
| 04_near.webp | 43% | Közeli háttér a játéksáv mögött |
| 05_foreground.webp | 112% | A játéksáv előtt, csak a kép alsó ötödében |

A sebességek az önálló előnézet beállításai. Minden réteg 1280 × 720 képpont, veszteségmentes WebP. Az első fedő, négy átlátszó. A két szélső oszlop látható színe és átlátszósága azonos. Vízszintesen ismételd a rétegeket, függőlegesen ne. Mindig csak az aktuális pályát tartsd betöltve. Öt teljes RGBA8 textúra mipmap nélkül kb. 17,6 MiB, a tényleges Android-memóriaigény az importtól függ.

A camera_rig.gd oldalnézetben a magasságot tartja. Nyugalomban a járósík a kép tetejétől 75%-ra, 720p-n 540 képpontra esik. Egy csempe világbeli szélessége az 1. pályán 15,644 m, a 2–10. pályán 21,333 m. A kamera Z irányú elmozdulásával ellentétes irányba told a képeket, széles kijelzőn ismétléssel töltsd ki a széleket. A rétegek csak oldalnézetben legyenek láthatók. A várudvar mostani SideBackdrop panorámáját ilyenkor ki kell kapcsolni. A szereplők és a fizikai pálya a 04 és 05 közé kerüljenek. A külső nézet tartsa meg a 3D díszletet.

A táblázat a rétegek alaphelyzetét mutatja. Az 1. pálya [öt nézetrétegű Blender-forrása](source/world/stage1_parallax.blend) külön fájl. A többi pálya az azonos számú vista jelenet modelljeiből épül, a köd, az égbolt és a színsávok az export részei. Ezeknél a vista fájl önmagában nem reprodukálja a kész háttérképet.

| Pálya | Rétegek | Kompozit | Öt WebP együtt |
|---|---|---|---:|
| 1. Várudvar | [WebP](../assets/backgrounds/parallax/stage01/) | [PNG](renders/parallax/stage01.png) | 0.78 MiB |
| 2. A Királyi Kertek | [WebP](../assets/backgrounds/parallax/stage02/) | [PNG](renders/parallax/stage02.png) | 1.02 MiB |
| 3. Sas-szirt | [WebP](../assets/backgrounds/parallax/stage03/) | [PNG](renders/parallax/stage03.png) | 1.02 MiB |
| 4. Dermedt Bástya | [WebP](../assets/backgrounds/parallax/stage04/) | [PNG](renders/parallax/stage04.png) | 1.40 MiB |
| 5. Vaskohó | [WebP](../assets/backgrounds/parallax/stage05/) | [PNG](renders/parallax/stage05.png) | 1.32 MiB |
| 6. Szélmalom-völgy | [WebP](../assets/backgrounds/parallax/stage06/) | [PNG](renders/parallax/stage06.png) | 1.22 MiB |
| 7. Az elfeledett katakombák | [WebP](../assets/backgrounds/parallax/stage07/) | [PNG](renders/parallax/stage07.png) | 1.40 MiB |
| 8. Árnyékszurdok | [WebP](../assets/backgrounds/parallax/stage08/) | [PNG](renders/parallax/stage08.png) | 1.55 MiB |
| 9. Feketeerdő erődje | [WebP](../assets/backgrounds/parallax/stage09/) | [PNG](renders/parallax/stage09.png) | 1.49 MiB |
| 10. A Korona Citadellája | [WebP](../assets/backgrounds/parallax/stage10/) | [PNG](renders/parallax/stage10.png) | 1.28 MiB |

## Váz és illesztés

Az A készlet változatlan. Godot 4.7.2 alatt mindegyik mélysége 2 m, magassága 3,12 m. A stage1_wall_ashlar és stage1_wall_arcade szélessége 4 m, a stage1_wall_stairs szélessége 3 m, a stage1_wall_end lezáróé 2 m. Saroknál a 2 × 2 m-es lezáróhoz 90°-ban fordul a következő szakasz. A járósíkhoz képest az alap −3,12 m.

A díszhidak külön látványelemek. A kerti ív 4 m-es közbe kerül −2,21 m alappal. A szirti híd 8 m-es közbe kerül −0,718 m alappal, a szélső deszkák felső lapja így a járósíkra ér. A közép 0,512 m-rel lejjebb van. A daru talpa az oszlop alatt van, a csiga helye helyi X +2 m, Y +3,76 m. A teherlift felső vége Y +3,22 m. A 3. pályán a víz, a lift és a sas statikus. A jelenetek látványtervek, a járófelületek és az ütközés beállítása a kódszál feladata.

## Paletták

| Bőr | Stone | StoneTrim | Wood | Cloth | Metal | Foliage |
|---|---|---|---|---|---|---|
| [Kert](../assets/materials/stage2/) | #CBA779 | #FFE6BB | #78442B | #B81834 | #DBA647 | #48762C |
| [Szirt](../assets/materials/stage3/) | #817367 | #D9BD91 | #87502B | #AA2131 | #463936 | #3F592E |
| [4. Dermedt Bástya](../assets/materials/stage4/) | #50688A | #C7EBFF | #65412F | #2354AB | #9DC6E5 | #244B51 |
| [5. Vaskohó](../assets/materials/stage5/) | #48363B | #96533D | #6F3C24 | #991626 | #302A32 | #6E5436 |
| [6. Szélmalom-völgy](../assets/materials/stage6/) | #D6AC78 | #FDE7B8 | #885231 | #B32527 | #58453E | #82943A |
| [7. Katakombák](../assets/materials/stage7/) | #49414A | #A99480 | #4D3024 | #78182A | #433942 | #506144 |
| [8. Árnyékszurdok](../assets/materials/stage8/) | #525464 | #9F8D77 | #754333 | #972535 | #372F39 | #556940 |
| [9. Feketeerdő](../assets/materials/stage9/) | #56574A | #AEA184 | #694A31 | #632D36 | #34393C | #4C682F |
| [10. Citadella](../assets/materials/stage10/) | #E0B989 | #FFEBC1 | #874F2E | #B91936 | #C6903D | #568242 |

A 2–10. pálya mappáiban egyenként hat Godot StandardMaterial3D található. Az anyag neve a táblázat fejléce, fájlneve kisbetűs. A régi felületekhez a Limestone → Stone, Gold → StoneTrim, Oak → Wood, Velvet → Cloth, Steel → Metal, Foliage → Foliage megfeleltetés használható. Felületenként cserélhetők. A sima palettaanyag felülírja az eredeti textúrát és színárnyalatokat. A részletes megjelenéshez az eredeti anyag maradjon, azon az alapszín módosítható. A GLB-k COLOR_0 csatornája hordozza a helyi árnyalatokat, például a rózsaszirmokat és a víz színét. A víz külön Water felületet kapott, a hat cserélhető sloton kívül. A 70/30 cél az ismétlődő pályaelemekre vonatkozik, a bemutatók az egyedi elemeket sűrítik.

## Illesztés a 4–10. pályán

A következő értékek az alapméretű modellekre vonatkoznak. A rátétek a járósík fölé vagy elé nyúlhatnak, az A váz ütközését nem változtatják meg.

- **4.** A jéghíd felső síkja Y +0,635 m. A hó 4 × 2 m névleges felületet fed. A 2 m széles jégcsapsor tetejét a peremhez kell igazítani.
- **5.** A rácsos járda felső síkja Y +1,039 m. A lánc tengelye X = Z = 0, az üst fülénél az alsó láncszemet a karikába illeszd. A Radiance izzó felület, a próbakép meleg pontfényei csak a Blender-jelenetben vannak.
- **6.** A malom alapterülete közel 4 m átmérőjű. A vitorlákhoz 7,34 m szabad szélesség szükséges. A lapátok statikusak.
- **7.** A boltozat kiosztása 6,2 m, függőlegesen 6,42 m. A ketrec és a lánc külön elem. A tüskesor látványelem.
- **8.** A gerendás emelvény felső lapja Y +2,995 m. A törött híd két vége egy mesh, a kötél alja az alap. A szélső deszkákhoz a talppont −0,80 m. Középen valódi rés marad.
- **9.** A platform járósíkja Y +3,625 m. A paliszád és a romfal névleges osztása 4 m. A fenyves szürkészöld háttérmodell, a ködhatást színezés adja. A két őr ugyanazon 4,836 m magas szobor példánya.
- **10.** A híd osztása 12 m, a pillérlábak mindkét oldalon 0,35 m-rel túlnyúlnak. Talppont −3,17 m. Szomszédos szakaszoknál a közös végpillérből csak egy maradjon a Blender-összeállításban. A két király ugyanazon 8,633 m magas szobor példánya. A bemutatóban a két őr 0,83-as, a két király 0,87-es méretszorzót kapott.

### A citadella vízesése

A stage10_waterfall.glb Water felülete beágyazott, függőlegesen ismétlődő 128 × 256 képpontos textúrát használ. A StoneTrim hab külön felület, az maradjon álló. Godot 4.7.2-ben a víz UV1 V koordinátája felül közel 0, alul közel 1. A Water StandardMaterial3D anyagán legyen bekapcsolva a Texture Repeat. AnimationPlayerben az UV1 Offset Y értékét lineárisan vidd 0-ról −1-re 2,4 másodperc alatt, és ismételd a szakaszt. Ez lefelé kb. 2,5 m/s sebességet ad. Azonos fázisú vízesésekhez egy anyagpéldány elég. Eltérő fázishoz külön anyagpéldány kell. A GLB állóképes állapotot ad át, a görgetés a játékoldali bekötés része.

## Jelenetek

| Nézet | Forrás | Render | Látható háromszög |
|---|---|---|---:|
| Külső várudvar | [Blender](source/world/stage1_third.blend) | [PNG](renders/biomes/stage1_third.png) | 131 406 |
| Királyi Kertek | [Blender](source/world/stage2_vista.blend) | [PNG](renders/biomes/stage2_vista.png) | 143 488 |
| Sas-szirt | [Blender](source/world/stage3_vista.blend) | [PNG](renders/biomes/stage3_vista.png) | 105 692 |
| 4. Dermedt Bástya | [Blender](source/world/stage4_vista.blend) | [PNG](renders/biomes/stage4_vista.png) | 67 772 |
| 5. Vaskohó | [Blender](source/world/stage5_vista.blend) | [PNG](renders/biomes/stage5_vista.png) | 103 902 |
| 6. Szélmalom-völgy | [Blender](source/world/stage6_vista.blend) | [PNG](renders/biomes/stage6_vista.png) | 114 930 |
| 7. Elfeledett katakombák | [Blender](source/world/stage7_vista.blend) | [PNG](renders/biomes/stage7_vista.png) | 71 680 |
| 8. Árnyékszurdok | [Blender](source/world/stage8_vista.blend) | [PNG](renders/biomes/stage8_vista.png) | 111 846 |
| 9. Feketeerdő erődje | [Blender](source/world/stage9_vista.blend) | [PNG](renders/biomes/stage9_vista.png) | 122 520 |
| 10. A Korona Citadellája | [Blender](source/world/stage10_vista.blend) | [PNG](renders/biomes/stage10_vista.png) | 91 722 |

A 4–10. látványterveken a közös vagy korábban elkészült elemek részesedése a látható háromszögekből rendre 93%, 76%, 74%, 53%, 79%, 79% és 59%. Az átlag 73%. Ebbe a szereplők és a közös rátétek is beleszámítanak. A katakombák és a citadella képén a saját építészet nagyobb arányt kapott. A teljes generált pályák aránya a játékbeli elrendezéstől függ.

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

## Új fájlok · 4–10. pálya

| Modell | X × Y × Z (m) | Háromszög | Fájlok |
|---|---|---:|---|
| kit_cage | 1.420 × 2.732 × 1.360 | 1732 | [Blender](source/world/kit_cage.blend) · [GLB](../assets/models/kit_cage.glb) · [PNG](renders/biomes/kit_cage.png) |
| kit_chain | 0.219 × 3.099 × 0.219 | 1248 | [Blender](source/world/kit_chain.blend) · [GLB](../assets/models/kit_chain.glb) · [PNG](renders/biomes/kit_chain.png) |
| kit_fence | 4.000 × 1.420 × 0.450 | 216 | [Blender](source/world/kit_fence.blend) · [GLB](../assets/models/kit_fence.glb) · [PNG](renders/biomes/kit_fence.png) |
| kit_fissures | 1.907 × 1.524 × 0.076 | 480 | [Blender](source/world/kit_fissures.blend) · [GLB](../assets/models/kit_fissures.glb) · [PNG](renders/biomes/kit_fissures.png) |
| kit_icicles | 2.090 × 1.060 × 0.345 | 588 | [Blender](source/world/kit_icicles.blend) · [GLB](../assets/models/kit_icicles.glb) · [PNG](renders/biomes/kit_icicles.png) |
| kit_snow | 4.068 × 0.338 × 2.113 | 832 | [Blender](source/world/kit_snow.blend) · [GLB](../assets/models/kit_snow.glb) · [PNG](renders/biomes/kit_snow.png) |
| kit_soot | 1.791 × 0.729 × 0.024 | 280 | [Blender](source/world/kit_soot.blend) · [GLB](../assets/models/kit_soot.glb) · [PNG](renders/biomes/kit_soot.png) |
| stage10_citadel | 13.240 × 15.150 × 3.777 | 3696 | [Blender](source/world/stage10_citadel.blend) · [GLB](../assets/models/stage10_citadel.glb) · [PNG](renders/biomes/stage10_citadel.png) |
| stage10_grand_bridge | 12.700 × 3.170 × 2.360 | 1860 | [Blender](source/world/stage10_grand_bridge.blend) · [GLB](../assets/models/stage10_grand_bridge.glb) · [PNG](renders/biomes/stage10_grand_bridge.png) |
| stage10_king | 3.314 × 8.633 × 3.259 | 1608 | [Blender](source/world/stage10_king.blend) · [GLB](../assets/models/stage10_king.glb) · [PNG](renders/biomes/stage10_king.png) |
| stage10_lion | 1.563 × 3.048 × 2.011 | 940 | [Blender](source/world/stage10_lion.blend) · [GLB](../assets/models/stage10_lion.glb) · [PNG](renders/biomes/stage10_lion.png) |
| stage10_royal_standard | 2.000 × 3.996 × 0.463 | 600 | [Blender](source/world/stage10_royal_standard.blend) · [GLB](../assets/models/stage10_royal_standard.glb) · [PNG](renders/biomes/stage10_royal_standard.png) |
| stage10_trebuchet | 4.983 × 6.497 × 2.480 | 3608 | [Blender](source/world/stage10_trebuchet.blend) · [GLB](../assets/models/stage10_trebuchet.glb) · [PNG](renders/biomes/stage10_trebuchet.png) |
| stage10_waterfall | 2.952 × 5.996 × 1.333 | 2368 | [Blender](source/world/stage10_waterfall.blend) · [GLB](../assets/models/stage10_waterfall.glb) · [PNG](renders/biomes/stage10_waterfall.png) |
| stage4_frost_gate | 10.909 × 11.480 × 3.203 | 2368 | [Blender](source/world/stage4_frost_gate.blend) · [GLB](../assets/models/stage4_frost_gate.glb) · [PNG](renders/biomes/stage4_frost_gate.png) |
| stage4_ice_block | 1.635 × 1.872 × 1.470 | 256 | [Blender](source/world/stage4_ice_block.blend) · [GLB](../assets/models/stage4_ice_block.glb) · [PNG](renders/biomes/stage4_ice_block.png) |
| stage4_ice_span | 4.005 × 0.635 × 2.108 | 464 | [Blender](source/world/stage4_ice_span.blend) · [GLB](../assets/models/stage4_ice_span.glb) · [PNG](renders/biomes/stage4_ice_span.png) |
| stage4_standard | 2.000 × 3.996 × 0.324 | 552 | [Blender](source/world/stage4_standard.blend) · [GLB](../assets/models/stage4_standard.glb) · [PNG](renders/biomes/stage4_standard.png) |
| stage5_crucible | 2.420 × 3.201 × 2.080 | 1100 | [Blender](source/world/stage5_crucible.blend) · [GLB](../assets/models/stage5_crucible.glb) · [PNG](renders/biomes/stage5_crucible.png) |
| stage5_furnace | 3.811 × 8.500 × 3.977 | 3192 | [Blender](source/world/stage5_furnace.blend) · [GLB](../assets/models/stage5_furnace.glb) · [PNG](renders/biomes/stage5_furnace.png) |
| stage5_gantry | 4.041 × 1.039 × 2.000 | 1032 | [Blender](source/world/stage5_gantry.blend) · [GLB](../assets/models/stage5_gantry.glb) · [PNG](renders/biomes/stage5_gantry.png) |
| stage5_lava | 4.000 × 0.176 × 4.002 | 1172 | [Blender](source/world/stage5_lava.blend) · [GLB](../assets/models/stage5_lava.glb) · [PNG](renders/biomes/stage5_lava.png) |
| stage5_pour | 1.503 × 3.060 × 0.663 | 280 | [Blender](source/world/stage5_pour.blend) · [GLB](../assets/models/stage5_pour.glb) · [PNG](renders/biomes/stage5_pour.png) |
| stage6_cart | 3.839 × 1.788 × 1.920 | 2084 | [Blender](source/world/stage6_cart.blend) · [GLB](../assets/models/stage6_cart.glb) · [PNG](renders/biomes/stage6_cart.png) |
| stage6_farmhouse | 4.600 × 5.435 × 2.996 | 1116 | [Blender](source/world/stage6_farmhouse.blend) · [GLB](../assets/models/stage6_farmhouse.glb) · [PNG](renders/biomes/stage6_farmhouse.png) |
| stage6_sunflowers | 2.369 × 2.015 × 0.235 | 1540 | [Blender](source/world/stage6_sunflowers.blend) · [GLB](../assets/models/stage6_sunflowers.glb) · [PNG](renders/biomes/stage6_sunflowers.png) |
| stage6_wheat | 3.970 × 1.343 × 1.461 | 2772 | [Blender](source/world/stage6_wheat.blend) · [GLB](../assets/models/stage6_wheat.glb) · [PNG](renders/biomes/stage6_wheat.png) |
| stage6_windmill | 7.336 × 8.858 × 4.700 | 3596 | [Blender](source/world/stage6_windmill.blend) · [GLB](../assets/models/stage6_windmill.glb) · [PNG](renders/biomes/stage6_windmill.png) |
| stage7_candles | 1.814 × 0.714 × 0.625 | 768 | [Blender](source/world/stage7_candles.blend) · [GLB](../assets/models/stage7_candles.glb) · [PNG](renders/biomes/stage7_candles.png) |
| stage7_death_banner | 2.000 × 3.996 × 0.597 | 704 | [Blender](source/world/stage7_death_banner.blend) · [GLB](../assets/models/stage7_death_banner.glb) · [PNG](renders/biomes/stage7_death_banner.png) |
| stage7_ossuary | 3.170 × 3.834 × 1.083 | 2036 | [Blender](source/world/stage7_ossuary.blend) · [GLB](../assets/models/stage7_ossuary.glb) · [PNG](renders/biomes/stage7_ossuary.png) |
| stage7_reliquary | 1.340 × 3.750 × 1.377 | 548 | [Blender](source/world/stage7_reliquary.blend) · [GLB](../assets/models/stage7_reliquary.glb) · [PNG](renders/biomes/stage7_reliquary.png) |
| stage7_spikes | 3.920 × 1.839 × 0.680 | 792 | [Blender](source/world/stage7_spikes.blend) · [GLB](../assets/models/stage7_spikes.glb) · [PNG](renders/biomes/stage7_spikes.png) |
| stage7_vault | 6.339 × 6.435 × 1.620 | 1328 | [Blender](source/world/stage7_vault.blend) · [GLB](../assets/models/stage7_vault.glb) · [PNG](renders/biomes/stage7_vault.png) |
| stage8_broken_span | 4.098 × 1.590 × 1.904 | 872 | [Blender](source/world/stage8_broken_span.blend) · [GLB](../assets/models/stage8_broken_span.glb) · [PNG](renders/biomes/stage8_broken_span.png) |
| stage8_ledge | 4.008 × 2.995 × 2.000 | 348 | [Blender](source/world/stage8_ledge.blend) · [GLB](../assets/models/stage8_ledge.glb) · [PNG](renders/biomes/stage8_ledge.png) |
| stage8_ravine | 4.939 × 5.410 × 3.264 | 1560 | [Blender](source/world/stage8_ravine.blend) · [GLB](../assets/models/stage8_ravine.glb) · [PNG](renders/biomes/stage8_ravine.png) |
| stage8_torn_banner | 2.740 × 3.923 × 0.344 | 384 | [Blender](source/world/stage8_torn_banner.blend) · [GLB](../assets/models/stage8_torn_banner.glb) · [PNG](renders/biomes/stage8_torn_banner.png) |
| stage8_viaduct | 8.657 × 9.365 × 2.247 | 2188 | [Blender](source/world/stage8_viaduct.blend) · [GLB](../assets/models/stage8_viaduct.glb) · [PNG](renders/biomes/stage8_viaduct.png) |
| stage9_guardian | 1.811 × 4.836 × 1.781 | 1440 | [Blender](source/world/stage9_guardian.blend) · [GLB](../assets/models/stage9_guardian.glb) · [PNG](renders/biomes/stage9_guardian.png) |
| stage9_mist_pines | 12.562 × 8.411 × 3.231 | 1768 | [Blender](source/world/stage9_mist_pines.blend) · [GLB](../assets/models/stage9_mist_pines.glb) · [PNG](renders/biomes/stage9_mist_pines.png) |
| stage9_palisade | 4.000 × 2.771 × 0.429 | 1296 | [Blender](source/world/stage9_palisade.blend) · [GLB](../assets/models/stage9_palisade.glb) · [PNG](renders/biomes/stage9_palisade.png) |
| stage9_platform | 4.000 × 4.710 × 2.062 | 564 | [Blender](source/world/stage9_platform.blend) · [GLB](../assets/models/stage9_platform.glb) · [PNG](renders/biomes/stage9_platform.png) |
| stage9_ruin | 4.056 × 3.110 × 1.177 | 1704 | [Blender](source/world/stage9_ruin.blend) · [GLB](../assets/models/stage9_ruin.glb) · [PNG](renders/biomes/stage9_ruin.png) |
| stage9_ruin_arch | 3.763 × 3.986 × 1.065 | 1104 | [Blender](source/world/stage9_ruin_arch.blend) · [GLB](../assets/models/stage9_ruin_arch.glb) · [PNG](renders/biomes/stage9_ruin_arch.png) |
| stage9_snag | 7.313 × 6.024 × 1.878 | 1380 | [Blender](source/world/stage9_snag.blend) · [GLB](../assets/models/stage9_snag.glb) · [PNG](renders/biomes/stage9_snag.png) |
| stage9_watchtower | 3.560 × 8.280 × 3.560 | 1176 | [Blender](source/world/stage9_watchtower.blend) · [GLB](../assets/models/stage9_watchtower.glb) · [PNG](renders/biomes/stage9_watchtower.png) |

## 3B talajok és rátétek

[Talajminták](renders/polish/talajok.jpg) · [Modellek](renders/polish/modellek.jpg)

A pályaszám a fenti táblázat sorrendje. Minden pár két 1024 × 1024 képpontos RGB PNG. Az alapszín sRGB, a normáltérkép lineáris, OpenGL +Y. A két kép ugyanazt az UV-t használja. A megadott méret egy teljes ismétlés oldalhossza X és Z mentén. A vízszintes felületeken oszd a méterben mért világkoordinátákat ezzel az értékkel. Tarts közös kezdőpontot a szomszédos szakaszokon. Kapcsold be az ismétlést és a mipmapes szűrést. A normáltérkép opcionális.

| Pálya | Alapszín | Normál | Ismétlés | PNG-pár (KiB) |
|---|---|---|---:|---:|
| [1. Várudvar](renders/polish/ground_courtyard.png) | [ground_courtyard.png](../assets/materials/ground_courtyard.png) | [ground_courtyard_normal.png](../assets/materials/ground_courtyard_normal.png) | 4 m | 2814 |
| [2. Királyi Kertek](renders/polish/ground_garden.png) | [ground_garden.png](../assets/materials/ground_garden.png) | [ground_garden_normal.png](../assets/materials/ground_garden_normal.png) | 3 m | 3665 |
| [3. Sas-szirt](renders/polish/ground_cliff.png) | [ground_cliff.png](../assets/materials/ground_cliff.png) | [ground_cliff_normal.png](../assets/materials/ground_cliff_normal.png) | 4 m | 2819 |
| [4. Dermedt Bástya](renders/polish/ground_ice.png) | [ground_ice.png](../assets/materials/ground_ice.png) | [ground_ice_normal.png](../assets/materials/ground_ice_normal.png) | 5 m | 2231 |
| [5. Vaskohó](renders/polish/ground_slag.png) | [ground_slag.png](../assets/materials/ground_slag.png) | [ground_slag_normal.png](../assets/materials/ground_slag_normal.png) | 3 m | 3155 |
| [6. Szélmalom-völgy](renders/polish/ground_mill.png) | [ground_mill.png](../assets/materials/ground_mill.png) | [ground_mill_normal.png](../assets/materials/ground_mill_normal.png) | 4 m | 3091 |
| [7. Katakombák](renders/polish/ground_catacomb.png) | [ground_catacomb.png](../assets/materials/ground_catacomb.png) | [ground_catacomb_normal.png](../assets/materials/ground_catacomb_normal.png) | 4 m | 2807 |
| [8. Árnyékszurdok](renders/polish/ground_gorge.png) | [ground_gorge.png](../assets/materials/ground_gorge.png) | [ground_gorge_normal.png](../assets/materials/ground_gorge_normal.png) | 5 m | 2915 |
| [9. Feketeerdő](renders/polish/ground_forest.png) | [ground_forest.png](../assets/materials/ground_forest.png) | [ground_forest_normal.png](../assets/materials/ground_forest_normal.png) | 2,5 m | 3257 |
| [10. Citadella](renders/polish/ground_marble.png) | [ground_marble.png](../assets/materials/ground_marble.png) | [ground_marble_normal.png](../assets/materials/ground_marble_normal.png) | 4 m | 2207 |

A modellek talppontja középen, Y = 0. A méretek sorrendje szélesség, magasság, mélység. A sziklák a szirt és a szurdok díszei. Az udvari barikád szélessége 10,2 m. A szegélyelemeket a járófelület szélére illeszd. A fű és a törmelék forgatva is lerakható. A rátétek nem tartalmaznak ütközőt.

| Modell és kép | Forrás | Export | X × Y × Z (m) | Háromszög |
|---|---|---|---|---:|
| [barricade_v2](renders/polish/barricade_v2.png) | [Blend](source/world/barricade_v2.blend) | [GLB](../assets/models/barricade_v2.glb) | 10,2 × 1,0 × 1,2 | 4980 |
| [edge_border](renders/polish/edge_border.png) | [Blend](source/world/edge_border.blend) | [GLB](../assets/models/edge_border.glb) | 2,0 × 0,18 × 0,53 | 564 |
| [edge_grass](renders/polish/edge_grass.png) | [Blend](source/world/edge_grass.blend) | [GLB](../assets/models/edge_grass.glb) | 1,0 × 0,41 × 0,58 | 216 |
| [edge_rubble](renders/polish/edge_rubble.png) | [Blend](source/world/edge_rubble.blend) | [GLB](../assets/models/edge_rubble.glb) | 2,0 × 0,214 × 0,65 | 858 |
| [rock_v2_cluster](renders/polish/rock_v2_cluster.png) | [Blend](source/world/rock_v2_cluster.blend) | [GLB](../assets/models/rock_v2_cluster.glb) | 2,4 × 1,59 × 1,68 | 944 |
| [rock_v2_ridge](renders/polish/rock_v2_ridge.png) | [Blend](source/world/rock_v2_ridge.blend) | [GLB](../assets/models/rock_v2_ridge.glb) | 2,4 × 1,37 × 1,42 | 974 |
| [rock_v2_slab](renders/polish/rock_v2_slab.png) | [Blend](source/world/rock_v2_slab.blend) | [GLB](../assets/models/rock_v2_slab.glb) | 2,27 × 0,81 × 1,74 | 974 |
| [rock_v2_spire](renders/polish/rock_v2_spire.png) | [Blend](source/world/rock_v2_spire.blend) | [GLB](../assets/models/rock_v2_spire.glb) | 1,33 × 2,25 × 1,22 | 974 |

## 3A csapdák és játékelemek

[Áttekintő kép](renders/gameplay/gameplay.jpg) · [Összeállított fűrész](renders/gameplay/saw_assembly.png)

A méretek és helyi koordináták Godotban, méterben értendők. Y felfelé, −Z előre. A pivot az alsó sík közepén van. A SceneryRuntime alatt modellenként egy háló található. A motor a GLB-t használja, a mellé helyezett Blender-forrást kihagyja az importból.

| Modell és kép | Forrás | Export | X × Y × Z (m) | Háromszög | Beépítés |
|---|---|---|---|---:|---|
| [trap_spikes](renders/gameplay/trap_spikes.png) | [Blend](../assets/models/trap_spikes.blend) | [trap_spikes.glb](../assets/models/trap_spikes.glb) | 1 × 0,70 × 1 | 2728 | Kilenc tüske. A modul középpontjai X és Z mentén 1 m-re kerüljenek egymástól. |
| [trap_saw_base](renders/gameplay/trap_saw_base.png) | [Blend](../assets/models/trap_saw_base.blend) | [trap_saw_base.glb](../assets/models/trap_saw_base.glb) | 1 × 0,43 × 1 | 1876 | Fix talp. A felső csatlakozás (0, 0.43, 0). |
| [trap_saw_blade](renders/gameplay/trap_saw_blade.png) | [Blend](../assets/models/trap_saw_blade.blend) | [trap_saw_blade.glb](../assets/models/trap_saw_blade.glb) | 1,596 × 0,2232 × 1,596 | 3956 | Vízszintes lap. A talphoz képest (0, 0.43, 0) helyre kerüljön. Csak a lapot forgasd a saját Y tengelye körül. |
| [trap_fire](renders/gameplay/trap_fire.png) | [Blend](../assets/models/trap_fire.blend) | [trap_fire.glb](../assets/models/trap_fire.glb) | 1,50 × 0,385 × 1 | 2416 | A három láng kiindulópontja helyi X = −0,44 / 0 / +0,44 m, Y = 0,385 m és Z = 0. A lángot a játék adja. |
| [moving_platform](renders/gameplay/moving_platform.png) | [Blend](../assets/models/moving_platform.blend) | [moving_platform.glb](../assets/models/moving_platform.glb) | 3 × 0,40 × 2 | 2432 | A felső járósík Y = 0,40 m. Középre igazított, 0,40 m vastag ütközőhöz a modell Y eltolása −0,20 m. |
| [checkpoint_flag](renders/gameplay/checkpoint_flag.png) | [Blend](../assets/models/checkpoint_flag.blend) | [checkpoint_flag.glb](../assets/models/checkpoint_flag.glb) | 1,66 × 3,089 × 0,73 | 3144 | A CheckpointFlag háló Velvet felülete alaphelyzetben bordó, aktiválva türkiz. |
| [goal_marker](renders/gameplay/goal_marker.png) | [Blend](../assets/models/goal_marker.blend) | [goal_marker.glb](../assets/models/goal_marker.glb) | 1,66 × 3,349 × 0,84 | 4348 | Koronás célzászló. A rúd talpa a pályavégi jelölő talajpontjára kerüljön. |

**Ellenőrzőpont.** Az [aktív állapothoz](renders/gameplay/checkpoint_active.png) a [checkpoint_active.tres](../assets/materials/checkpoint_active.tres) anyagot csak az érintett példány Velvet felületén állítsd be felülírásként. A felülírás törlése visszaadja az eredeti bordó színt. A liliom, a szegély és a rúd végig változatlan.

**Fűrész.** A két részt közös szülővel mozgasd. A lap forgástengelye a talppontján és a középső csavaron halad át. A 24 fog a lap része, nem kell hozzá külön forgó csomópont.

## 4B menükészlet

### Főmenü

Mindkét festett háttér feliratmentes, 1920 × 1080 képpontos PNG. A [menu_key_day.png](../assets/menu/menu_key_day.png) nappal, a [menu_key_dusk.png](../assets/menu/menu_key_dusk.png) alkonyatkor mutatja a lovagot a citadella előtt. A felső harmadban a cím ajánlott helye x = 320–1600 és y = 55–320 px.

### Pályaválasztó

Minden kép 640 × 360 képpontos PNG. A pályaszám az elsődleges kulcs. A képek az 1. pálya oldalnézeti és a 2–10. pálya vista Blender-jeleneteiből készültek, szereplők nélkül. Azonos 40 mm-es objektív, kameraszög és három irányfény mellett a képkivágás és a helyszíni fényforrások pályánként eltérnek.

| Pálya | Helyszín | STAGES név | Fájl |
|---:|---|---|---|
| 1 | Várudvar | VÁRUDVAR | [stage_thumb_01.png](../assets/menu/stage_thumb_01.png) |
| 2 | A Királyi Kertek | TÖRÖTT HÍD | [stage_thumb_02.png](../assets/menu/stage_thumb_02.png) |
| 3 | Sas-szirt | TÜSKEKERT | [stage_thumb_03.png](../assets/menu/stage_thumb_03.png) |
| 4 | Dermedt Bástya | JÉGGERINC | [stage_thumb_04.png](../assets/menu/stage_thumb_04.png) |
| 5 | Vaskohó | PARÁZSKOHÓ | [stage_thumb_05.png](../assets/menu/stage_thumb_05.png) |
| 6 | Szélmalom-völgy | FŰRÉSZMALOM | [stage_thumb_06.png](../assets/menu/stage_thumb_06.png) |
| 7 | Az elfeledett katakombák | ŐRTORONY | [stage_thumb_07.png](../assets/menu/stage_thumb_07.png) |
| 8 | Árnyékszurdok | HÍDLÁNC | [stage_thumb_08.png](../assets/menu/stage_thumb_08.png) |
| 9 | Feketeerdő erődje | ALKONYÚT | [stage_thumb_09.png](../assets/menu/stage_thumb_09.png) |
| 10 | A Korona Citadellája | TRÓNŐRSÉG | [stage_thumb_10.png](../assets/menu/stage_thumb_10.png) |

### HUD

Átlátszó, 256 × 256 képpontos RGBA PNG-k. Az a007b56 main állapotban a hivatkozott 16 festett akcióikon és az assets/icons könyvtár hiányzott. A hat fájl a meglévő UI kisbetűs névadását követi. Ha a 16 ikon külön csomagban rendelkezésre áll, bekötés előtt egyeztesd vele a hat funkciót.

| Funkció | Fájl |
|---|---|
| Élet | [heart.png](../assets/icons/heart.png) |
| Szünet | [pause.png](../assets/icons/pause.png) |
| Hang bekapcsolva | [sound_on.png](../assets/icons/sound_on.png) |
| Hang kikapcsolva | [sound_off.png](../assets/icons/sound_off.png) |
| Nézetváltás | [camera_switch.png](../assets/icons/camera_switch.png) |
| Ellenőrzőpont | [checkpoint_flag.png](../assets/icons/checkpoint_flag.png) |

A támadás, a védekezés és az ugrás továbbra is az [attack.svg](../assets/ui/attack.svg), [block.svg](../assets/ui/block.svg) és [jump.svg](../assets/ui/jump.svg) fájlt használja. Ezekhez nem készült másolat.

## 4A effektlapok

[A tíz effekt együtt](renders/fx/overview.jpg) · 74 képkocka, átlátszó RGBA PNG. Az effektek neve az összes képkockát mutató kompozitra vezet.

A rács sorrendje oszlop × sor. A lejátszás a bal felső sarokban kezdődik, soronként balról jobbra halad. A cellák között nincs külön hézag. A horgony a cella bal felső sarkától mért javasolt X, Y pont pixelben, Y lefelé nő. Az fps és a horgony beépítési javaslat.

| Effekt | PNG | Lap (px) | Cella (px) | Rács | Kocka | fps | Horgony | Használat |
|---|---|---|---|---|---:|---:|---|---|
| [Kardcsapás](renders/fx/fx_slash.png) | [fx_slash.png](../assets/fx/fx_slash.png) | 768 × 512 | 256 × 256 | 3 × 2 | 6 | 24 | (128, 128) | Kardív, az ellenkező irányhoz vízszintesen tükrözhető. |
| [Találat](renders/fx/fx_hit.png) | [fx_hit.png](../assets/fx/fx_hit.png) | 768 × 512 | 256 × 256 | 3 × 2 | 6 | 30 | (128, 128) | Találati ponton, sugárirányban pattan szét. |
| [Hárítás](renders/fx/fx_block.png) | [fx_block.png](../assets/fx/fx_block.png) | 768 × 512 | 256 × 256 | 3 × 2 | 6 | 24 | (128, 128) | A pajzs síkjához forgatható. |
| [Futópor](renders/fx/fx_dust_run.png) | [fx_dust_run.png](../assets/fx/fx_dust_run.png) | 768 × 512 | 256 × 256 | 3 × 2 | 6 | 18 | (168, 225) | Lépéskor, jobbra futáshoz. Balra futáskor tükrözd. |
| [Földet érés](renders/fx/fx_dust_land.png) | [fx_dust_land.png](../assets/fx/fx_dust_land.png) | 1024 × 512 | 256 × 256 | 4 × 2 | 8 | 20 | (128, 225) | Elrugaszkodáskor vagy talajfogáskor, a lábak között. |
| [Szétporladás](renders/fx/fx_death.png) | [fx_death.png](../assets/fx/fx_death.png) | 1024 × 512 | 256 × 256 | 4 × 2 | 8 | 16 | (128, 128) | A karakter törzséhez központosítva. |
| [Tűzcsapda](renders/fx/fx_flame.png) | [fx_flame.png](../assets/fx/fx_flame.png) | 512 × 512 | 128 × 256 | 4 × 2 | 8 | 16 | (64, 240) | Fúvókánként egy példány, csak az aktív szakaszban. |
| [Csobbanás](renders/fx/fx_splash.png) | [fx_splash.png](../assets/fx/fx_splash.png) | 1024 × 512 | 256 × 256 | 4 × 2 | 8 | 20 | (128, 203) | A vízfelületre illesztve, tónál vagy vízesésnél. |
| [Ellenőrzőpont](renders/fx/fx_checkpoint.png) | [fx_checkpoint.png](../assets/fx/fx_checkpoint.png) | 1024 × 512 | 256 × 256 | 4 × 2 | 8 | 12 | (128, 221) | A zászló tövénél, az aktiválás pillanatában. |
| [Célba érés](renders/fx/fx_goal.png) | [fx_goal.png](../assets/fx/fx_goal.png) | 1280 × 512 | 256 × 256 | 5 × 2 | 10 | 12 | (128, 203) | A korona fölé, a cél első elérésekor. |

**Lejátszás.** Csak a láng hurkolt, 0–7 után közvetlenül a 0. kocka jön. A ciklus 0,5 s. A [tűzcsapda](renders/gameplay/trap_fire.png) fúvókáin a három kezdőfázis lehet 0, 3 és 5. A helyi X értékek −0,44 / 0 / +0,44 m, Y = 0,385 m és Z = 0. A többi effektet egyszer játszd le, majd rejtsd el. A futóport lépésenként újra lehet indítani.

**Mintavétel.** Normál alfa, lineáris szűrés, ismétlés és mipmap nélkül. Minden cellán belül legalább 4 px átlátszó szegély marad. A festett fényudvar a képen van. A teljes lap additív keverésével a bordó és a grafit részletek kivilágosodnának.

## 5. Pályánkénti beépítés

Az audit a [tíz kötelező mockupot](https://github.com/fuloplevente1998/reverse-supermario/tree/407f7ca256d0e8f7b7c5870141f88f030c853c70/art/references/stage-mockups-2026-10-01) és a [készletjeleneteket](#jelenetek) veti össze. A két kamera Blenderben mutatja a javasolt beépítést. Az elrendezések a helyszínhez igazodnak. A karakterek változatlanok.

**Közös illesztés.** A méret X × Y × Z méterben értendő. Egységnyi méretarány, +Y felfelé, −Z előre. A bank modulok 4 m-enként követik a hosszanti peremet. A szakasz két oldalán a díszes előlap nézzen kifelé, a helyi X tengely a pályával párhuzamos legyen. Az alsó középpont Y = járószint − 2,02 m. A mélység fele mínusz 0,12 m kerüljön a peremen túlra a szoknyával való átfedéshez. Csak folytonos, sík talajnál használd. A rés, mozgó platform és híd alatt hagyd ki. A díszítéshez szükséges oldalsó talajt ellenőrizd. Azonos mintát 1–2 példány után szakíts meg a meglévő falakkal. A százalék a pálya hosszára vonatkozik. A már kiosztott nagy elemeket tartsd meg egy példányban.

**Sütés.** A jelölt kulcsmodellek GLB-je egyenként egy beágyazott 512 × 512-es lineáris ORM PNG-t tartalmaz. R a 32 irányból számolt környezeti takarás, G az érdesség, B a fémesség. Közös UV0, külön SSAO nélkül. A szerkeszthető eredeti az art/source/world alatt maradt. Az art/source/orm a sütés utáni, csomagolt Blender-változat. Az új kő- és faminták 256 × 256-osak. A táblázat mérései Godot 4.7.2 külön importprojektjéből származnak.

### 5.1 Várudvar

[Oldalnézet](renders/complete/stage01_side.png) · [Külső kamera](renders/complete/stage01_third.png)

A kapu, a ciprusok és a zászlók megvoltak. A mockup sűrű ültetése és a terasz mélysége hiányzott. A rácsos, borostyános árkádsor és a virágos babérdézsa pótolja.

A SideStageOne sík pihenőin a 2,6 m-es fél szélességből indulj ki. Dézsa 8 méterenként váltott oldalon, 0,85×, a peremtől 0,55 m-rel kifelé, külön konzolon. A belső kapu előtti 12 m-en két stage1_banner, két stage1_cypress és egy-egy stage1_brazier keretezze a kaput. Az ugrások szélén maradjon 2 m szabadon.

| Modell | Méret (m) | Háromszög | Blender | Megjegyzés |
|---|---|---:|---|---|
| [stage1_wall_arcade](../assets/models/stage1_wall_arcade.glb) | 4 × 3.12 × 2 | 4744 | [Blend](source/orm/stage1_wall_arcade.blend) | ORM minden felületen |
| [stage1_bank](../assets/models/stage1_bank.glb) | 4 × 2 × 0.92 | 2860 | [Blend](source/world/stage1_bank.blend) | Partfal |
| [stage1_laurel](../assets/models/stage1_laurel.glb) | 0.87 × 1.83 × 0.87 | 1422 | [Blend](source/world/stage1_laurel.blend) | Oldaldísz |

### 5.2 Királyi Kertek

[Oldalnézet](renders/complete/stage02_side.png) · [Külső kamera](renders/complete/stage02_third.png)

A rózsaív, rotunda, sövény és a vízililiomos vízlap megvolt. A mockup híd alatti vízéhez önálló, lezárt part hiányzott. A gyékény, a tókeret és az árkádos terasz együtt használható.

A rotunda 33% és a szökőkút 66% között 48%-nál keress 5 × 5 m-es sík teraszt a távolabbi oldalon, középpontja a peremtől 2,55 m-re legyen. A stage2_lily_pond és a stage2_pond_rim XZ középpontja egyezzen. A keret talpa a terasz szintjén, a vízlapé 0,015 m-rel feljebb legyen, mindkettő 1×. Tegyél három gyékényt a peremre 0,7× méretben, a keret közepétől 2,16 m-re, Y = terasz + 0,22 m. Sövény és kit_roses 6 méterenként a túloldalon. A tó maradjon a járósávon kívül.

| Modell | Méret (m) | Háromszög | Blender | Megjegyzés |
|---|---|---:|---|---|
| [stage2_rotunda](../assets/models/stage2_rotunda.glb) | 4.6 × 5.93 × 4.6 | 3880 | [Blend](source/orm/stage2_rotunda.blend) | ORM minden felületen |
| [stage2_bank](../assets/models/stage2_bank.glb) | 4 × 2 × 0.92 | 2926 | [Blend](source/world/stage2_bank.blend) | Partfal |
| [stage2_urn_reeds](../assets/models/stage2_urn_reeds.glb) | 1.4 × 1 × 0.65 | 950 | [Blend](source/world/stage2_urn_reeds.blend) | Oldaldísz |
| [stage2_pond_rim](../assets/models/stage2_pond_rim.glb) | 4.7 × 0.58 × 4.7 | 1054 | [Blend](source/world/stage2_pond_rim.blend) | Tókeret |

### 5.3 Sas-szirt

[Oldalnézet](renders/complete/stage03_side.png) · [Külső kamera](renders/complete/stage03_third.png)

A sas, a fészek, a daru és a kötélhíd megvolt. A szakadék két oldalán a kit egyenes falsíkja helyett réteges sziklapart és magas, fémfedeles jelzőlámpa készült.

A 40%-nál lévő stage3_crag + stage3_eagle párost a meglévő kiosztás szerint hagyd meg, a fészket a szikla tetején a sas alatt igazítsd el. A hídfő előtt és után 3 m-rel legyen egy-egy 0,85× lámpa az 1 m széles oldalpárkányon, eltérő oldalon. A háttérben 24 méterenként válts a stage3_peaks és a stage3_cascade között. A kötélhíd alatti mélység maradjon nyitott.

| Modell | Méret (m) | Háromszög | Blender | Megjegyzés |
|---|---|---:|---|---|
| [stage3_crag](../assets/models/stage3_crag.glb) | 4.08 × 5.437 × 3.666 | 1314 | [Blend](source/orm/stage3_crag.blend) | ORM minden felületen |
| [stage3_bank](../assets/models/stage3_bank.glb) | 4 × 2 × 1.22 | 1459 | [Blend](source/world/stage3_bank.blend) | Partfal |
| [stage3_beacon](../assets/models/stage3_beacon.glb) | 0.9 × 2.38 × 0.65 | 688 | [Blend](source/world/stage3_beacon.blend) | Oldaldísz |

### 5.4 Dermedt Bástya

[Oldalnézet](renders/complete/stage04_side.png) · [Külső kamera](renders/complete/stage04_third.png)

A jégkapu és jégcsapok megvoltak, de a függőleges part és a lapos kőtető egyformán viselte a havat. A hóparton és a kristálycsoport tövén a modell helyi felfelé mutató normálkomponense alapján sütött színkeverés készült. A meredek sziklák kékek, a lapos részek fehérek.

A stage4_frost_gate a 75%-os sík pihenő hátterébe kerüljön 1× méretben, a peremtől 4 m-re, nyílása a sáv felé forduljon. Jégkristály 10 méterenként 0,65–0,9×, a peremtől 1 m-re a külső hópadon. Jégcsap csak a híd végein. A hó súlya smoothstep(0.25, 0.80, N·fel) a kőfelületen, COLOR_0 hordozza. Tartsd meg a vertexszínt. Csak Y körül forgasd, mivel a keverés statikus.

| Modell | Méret (m) | Háromszög | Blender | Megjegyzés |
|---|---|---:|---|---|
| [stage4_frost_gate](../assets/models/stage4_frost_gate.glb) | 10.909 × 11.48 × 3.203 | 2368 | [Blend](source/orm/stage4_frost_gate.blend) | ORM minden felületen |
| [stage4_bank](../assets/models/stage4_bank.glb) | 4 × 2 × 1.22 | 2170 | [Blend](source/world/stage4_bank.blend) | Partfal |
| [stage4_crystal](../assets/models/stage4_crystal.glb) | 1.78 × 1.73 × 1 | 406 | [Blend](source/world/stage4_crystal.blend) | Oldaldísz |

### 5.5 Vaskohó

[Oldalnézet](renders/complete/stage05_side.png) · [Külső kamera](renders/complete/stage05_third.png)

A kemence, az olvadék és a láncok megvoltak. A mockup izzó ipari pereméhez szellőzőrácsos salakfal és pántolt fújtató készült.

A 35% és 72% körüli 12 m-es kohóudvarban egy-egy stage5_furnace a háttérbe, a peremtől 3,5 m-re. A fújtató 0,85× méretben a kemence melletti külső platformon legyen, csöve a tűztér felé nézzen. A falból udvaronként két modul, köztük kit_soot. A stage5_pour alatt legyen stage5_lava, a járószintnél 2,4 m-rel lejjebb, kizárólag látható mélyedésben. A rács önvilágító, nem igényel új pontfényt.

| Modell | Méret (m) | Háromszög | Blender | Megjegyzés |
|---|---|---:|---|---|
| [stage5_furnace](../assets/models/stage5_furnace.glb) | 3.811 × 8.5 × 3.977 | 3192 | [Blend](source/orm/stage5_furnace.blend) | ORM minden felületen |
| [stage5_bank](../assets/models/stage5_bank.glb) | 4 × 2 × 0.92 | 2304 | [Blend](source/world/stage5_bank.blend) | Partfal |
| [stage5_bellows](../assets/models/stage5_bellows.glb) | 2.2 × 0.88 × 1.12 | 232 | [Blend](source/world/stage5_bellows.blend) | Oldaldísz |

### 5.6 Szélmalom-völgy

[Oldalnézet](renders/complete/stage06_side.png) · [Külső kamera](renders/complete/stage06_third.png)

A szélmalom, tanya, szekér és búzamező megvolt. A vízpartot előtérbe nyúló, gerendával megtámasztott rézsűvel és kötözött búzakévével egészítettem ki.

Az 50%-os malomtól a 70%-os tanyáig a háttéroldalon 12 méterenként egy stage6_wheat folt és egy 0,85× kéve a külső földsávon. A túloldalon 16 méterenként 1× kéve és kit_fence, 0,7 m-rel a peremen túl. A szekér a tanya oldalába kerüljön. A partfal a víz felé forduljon, a híd nyílása maradjon üres.

| Modell | Méret (m) | Háromszög | Blender | Megjegyzés |
|---|---|---:|---|---|
| [stage6_windmill](../assets/models/stage6_windmill.glb) | 7.336 × 8.858 × 4.7 | 3596 | [Blend](source/orm/stage6_windmill.blend) | ORM minden felületen |
| [stage6_bank](../assets/models/stage6_bank.glb) | 4 × 2 × 0.92 | 2283 | [Blend](source/world/stage6_bank.blend) | Partfal |
| [stage6_sheaf](../assets/models/stage6_sheaf.glb) | 0.99 × 1.57 × 0.99 | 1832 | [Blend](source/world/stage6_sheaf.blend) | Oldaldísz |

### 5.7 Elfeledett katakombák

[Oldalnézet](renders/complete/stage07_side.png) · [Külső kamera](renders/complete/stage07_third.png)

A boltozat, a csontház és a gyertyák megvoltak. A mockup második, mélyebben futó szintjét rácsos kriptafallal és aranyberakásos szarkofággal egészítettem ki.

A 25%, 50% és 78% körüli sík szakaszokon két stage7_vault kerüljön a távoli peremtől 3 m-re, egymástól 6,34 m-re, szemben a sávval. A középső fülkében stage7_ossuary. A szélsőkbe 0,9× szarkofág és stage7_candles kerüljön, 1,4 m-re a peremtől. A közelebbi oldalon csak alacsony gyertyacsoport legyen 10 méterenként.

| Modell | Méret (m) | Háromszög | Blender | Megjegyzés |
|---|---|---:|---|---|
| [stage7_vault](../assets/models/stage7_vault.glb) | 6.339 × 6.435 × 1.62 | 1328 | [Blend](source/orm/stage7_vault.blend) | ORM minden felületen |
| [stage7_bank](../assets/models/stage7_bank.glb) | 4 × 2 × 0.92 | 2596 | [Blend](source/world/stage7_bank.blend) | Partfal |
| [stage7_sarcophagus](../assets/models/stage7_sarcophagus.glb) | 2.2 × 1.15 × 1.08 | 544 | [Blend](source/world/stage7_sarcophagus.blend) | Oldaldísz |

### 5.8 Árnyékszurdok

[Oldalnézet](renders/complete/stage08_side.png) · [Külső kamera](renders/complete/stage08_third.png)

A viadukt, a függőketrec és a törött átjáró megvolt. A hídfő sziklaburkolata és a kötélzethez tartozó csörlő hiányzott.

Az 55%-os nagy rés mögött a stage8_viaduct a peremtől 10 m-re álljon, talpa 5,6 m-rel a járószint alatt. A hídfők két végétől 2 m-re tegyél 1× csörlőt egy-egy stage8_ledge tetejére, a peremtől 1 m-rel kifelé. A ketrec a külső szélen, láncon függjön. A stage8_ravine 5,4 m magas darabjaival folytasd lefelé a partot, a játékos útját és a szakadék közepét hagyd szabadon.

| Modell | Méret (m) | Háromszög | Blender | Megjegyzés |
|---|---|---:|---|---|
| [stage8_viaduct](../assets/models/stage8_viaduct.glb) | 8.657 × 9.365 × 2.247 | 2188 | [Blend](source/orm/stage8_viaduct.blend) | ORM minden felületen |
| [stage8_bank](../assets/models/stage8_bank.glb) | 4 × 2 × 1.22 | 1580 | [Blend](source/world/stage8_bank.blend) | Partfal |
| [stage8_winch](../assets/models/stage8_winch.glb) | 1.44 × 1.36 × 1 | 1128 | [Blend](source/world/stage8_winch.blend) | Oldaldísz |

### 5.9 Feketeerdő erődje

[Oldalnézet](renders/complete/stage09_side.png) · [Külső kamera](renders/complete/stage09_third.png)

Az őrtorony, a két őrszobor és a romkapu megvolt. A mockup gyökerekkel benőtt pereméhez mohás támfal és gombás, gyökeres tuskó készült.

Az őrtorony 33%-os, a szoborpár 68%-os helye maradjon. A kettő közötti külső talajsávon 7–11 méterenként 0,65–1× tuskó, a peremtől legalább 1,1 m-re. A túloldalon stage9_snag és kit_ivy váltakozzon 14 méterenként. A stage9_mist_pines csoportok legalább 10 m-rel hátrébb legyenek. A romkapu elé 4 m-en belül ne kerüljön magas elem.

| Modell | Méret (m) | Háromszög | Blender | Megjegyzés |
|---|---|---:|---|---|
| [stage9_watchtower](../assets/models/stage9_watchtower.glb) | 3.56 × 8.28 × 3.56 | 1176 | [Blend](source/orm/stage9_watchtower.blend) | ORM minden felületen |
| [stage9_bank](../assets/models/stage9_bank.glb) | 4 × 2 × 0.92 | 2490 | [Blend](source/world/stage9_bank.blend) | Partfal |
| [stage9_stump](../assets/models/stage9_stump.glb) | 1.76 × 0.86 × 1.73 | 898 | [Blend](source/world/stage9_stump.blend) | Oldaldísz |

### 5.10 A Korona Citadellája

[Oldalnézet](renders/complete/stage10_side.png) · [Külső kamera](renders/complete/stage10_third.png)

A hajítógép, vízesés, oroszlánok, királyok és homlokzat megvoltak. A zászlós árkádfal és a liliomos napjelző oszlop adja meg a díszmenet ritmusát.

Tartsd meg a 33/62/80%-os hajítógép, vízesés és oroszlán kiosztást. A cél előtt 38 m-rel a királyok állnak. A cél előtti 30, 18 és 6 m-nél 0,85× naposzloppár kerüljön a peremtől 1 m-re a külső teraszra. A homlokzat a cél után 6,5 m-rel maradjon. A stage10_grand_bridge csak valódi árok fölött illeszthető, talpa 3,17 m-rel a járószint alatt legyen. Folytonos padlón a zászlós partfalat használd.

| Modell | Méret (m) | Háromszög | Blender | Megjegyzés |
|---|---|---:|---|---|
| [stage10_citadel](../assets/models/stage10_citadel.glb) | 13.24 × 15.15 × 3.777 | 3696 | [Blend](source/orm/stage10_citadel.blend) | ORM minden felületen |
| [stage10_bank](../assets/models/stage10_bank.glb) | 4 × 2 × 0.92 | 2820 | [Blend](source/world/stage10_bank.blend) | Partfal |
| [stage10_sunspire](../assets/models/stage10_sunspire.glb) | 1.48 × 3.49 × 0.8 | 1424 | [Blend](source/world/stage10_sunspire.blend) | Oldaldísz |

## Az 5. kör ellenőrzése

A tíz ORM-es GLB háromszögeinek pozíciói, normáljai és csúcsszínei megegyeznek a 237d255 verzió adataival. Mind a 31 modell betöltődött a külön Godot-projektben. A 21 új modell talppontja Y = 0.

A Várudvar mintajelenetének oldalnézetében összesen 150 076, külső nézetében 158 554 háromszög van. A Blender kamerák hat síkjával végzett háromszögenkénti kizárás után 140 581, illetve 134 865 marad. Ez nem telefonos draw-call mérés. Teljes objektumok szerinti kizárással 150 076, illetve 155 052 maradna. A 150 ezres kerethez a távoli és a kamera alatti takart falakat kapcsold ki. A mintához képest oldalról legalább egy, hátulról legalább két teljes, 2860 háromszögű partfalmodult hagyj ki. A távoli sávoldalon használd az általános szoknyát. A ténylegesen beküldött mennyiséget ellenőrizd a motorban.
