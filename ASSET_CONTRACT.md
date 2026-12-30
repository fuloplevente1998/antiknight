# ASSET_CONTRACT — Reverse Platformer (Godot 4.7.2)

Készült: 2026-12-29. Forrás: `regi-assetek/` leltár (glTF JSON-parse), `scripts/` és
`scenes/` méretek, HANDOFF.md régi-ág összefoglalója (a
`docs/SIDE_VIEW_REFERENCE_ROADMAP_2026-10-01.md` csak az `art/side-reference-pass-0.1.9`
ágon érhető el, helyi másolat nincs — a contract annak HANDOFF-beli összefoglalójára épül:
„először csak Stage 1 side nézet, telefonon elfogadva; ismert hibák: készebb háttér mint
előtér, lapos falak, prototípus-propok, világítás-integráció").

Ez a dokumentum a grafika-szál (Astra-szerep) kötelező kiindulópontja: új vagy javított
asset csak az itt rögzített névvel, pivottal, tájolással és mérettel szállítható.

---

## 1. Általános szabályok

### 1.1 Mértékegység és tájolás
- 1 egység = 1 méter. Minden export **apply-olt transzformációval** (location/rotation/scale
  a mesh-be sütve, scale = 1.0) készül.
- Y a fel irány. Karakterek és propok előre iránya: **−Z** (Godot-konvenció);
  side nézetben a haladási irány a jelenet X tengelye, a karakter −Z felé nézve áll be.
- A glTF-ben mért méretek node-transzformáció nélküli, lokális értékek — átvétel előtt
  minden assetet Godotban, világkoordinátában újra kell mérni.

### 1.2 Pivot (origin)
- **Karakter:** a talppont közepe (mindkét láb alatt, y = 0 a talajszint).
- **Környezeti elem:** az alapzat közepe, y = 0 a talajszinten. Tilos a lebegő vagy
  süllyesztett origin (lásd a javítandó eltéréseket a 4. pontban).
- **Fegyver/pajzs:** a fogantyú (markolat) közepe az origin — így illeszkedik a kéz-csontra.

### 1.3 Elnevezés
- Fájlnév: a 3. pont táblázatában rögzített kötelező név, kisbetű, snake_case, `.glb`.
  A meglévő fájlnevek nem nevezhetők át.
- Root node neve = az asset neve (pl. `KnightRuntime`); környezeti asseteknél a meglévő
  minta marad: root `SceneryRuntime`, gyermek node = az objektum neve (`CurtainWall`,
  `FortressGate`, …).
- Tilos a `.001`, `.002` stb. Blender-duplikátum utótag node- és anyag-nevekben a
  végleges exportban.

### 1.4 Anyag és textúra
- Karakter/fegyver: egyetlen „baked PBR" anyag assetenként, neve `<Asset>Runtime`
  (meglévő minta: `KnightRuntime`, `SwordRuntime`, `ShieldRuntime`).
- Textúrák: `<fájlnév>_<AnyagNév>_color.png`, `..._metallic-<AnyagNév>_roughness.png`
  (kombinált metallic-roughness), `..._normal.png` — a meglévő fájlok mintájára.
  Karakter textúra-atlasz: max 1024×1024 (a lovag jelenlegi atlasza is 1024).
- Környezet: közös anyagkészlet (mészkő / tölgy / pala / vakolat / sötét acél / arany),
  assetenként max 6 anyag, ismétlődő `.NNN` utótagos anyagpéldányok nélkül.
- Ellenfelek: a meglévő színkód kötelező — fényes kék-arany „jó" páncél
  (`painted steel`, `bright metal`, `royal gilding`, `padded leather`, `dark visor`
  anyagcsalád típusonkénti előtaggal).

### 1.5 Polygon-irányértékek (mobil, Godot Mobile renderer)
| Kategória | Irányérték (háromszög) |
| --- | --- |
| Hős (rig + anim) | ≤ 15 000 |
| Ellenfél / típus | ≤ 4 000, és ≤ 3 mesh, ≤ 2 anyag (draw call!) |
| Fegyver / pajzs | ≤ 1 000 |
| Prop (hordó, láda, zászló, barikád) | ≤ 5 000 |
| Épület (ház) | ≤ 15 000 |
| Kapu / nagy szerkezet | ≤ 25 000 |
| Környezeti szegmens | ≤ 30 000 / darab |
| Stage 1 egyszerre látható összesen | ≤ 150 000 |

### 1.6 Kódoldali méretreferenciák (kötelező igazodás)
- Játékos ütköző: `CapsuleShape3D` radius 0.55, height 1.8 (`scenes/*.tscn`)
  → a hős vizuális modell **teljes magassága 1.8 m**, szélessége ≤ 1.1 m.
- Ellenfél test: `BoxMesh`/`BoxShape3D` 1.1 × 1.8 × 1.1 m (`scenes/*.tscn`)
  → minden ellenfél vizuális magassága **1.8 m ± 0.1**; a brute szélességben
  nőhet (≤ 1.3 m), magasságban nem (az ütköző marad 1.8).
- Kardpenge a kódban: 0.12 × 0.12 × 1.65 m box (`scripts/player.gd`)
  → kard teljes hossza 1.4–1.65 m.
- A kód jelenlegi karakterei procedurális primitívekből épülnek (`player.gd`:
  torso kapszula r 0.47 h 0.95, szarvak 0.42 m; `enemy.gd`: torso r 0.5 h 0.95) —
  a modellek sziluettje ezekhez igazodjon.

---

## 2. Leltár — meglévő modellek (`regi-assetek/assets/models/`)

Mérés: glTF JSON chunk parse, 2026-12-29. A bbox lokális térben mért, közelítő érték.

> **2026-12-30:** a játék a lovagot, az ellenfeleket és két csapdát már a
> `tools/blender/build_*.py` scriptekből építi: `hero_knight/sword/shield.glb`
> (16 396 / 1 136 / 1 428 háromszög), `foe_guard/scout/brute/archer/captain.glb`
> (10 604–16 812), `snare_saw.glb` (4 340), `snare_spikes.glb` (1 296). Az alábbi
> `knight_study`, `*_study`, `enemy_*` sorok a régi, kódból nem használt modellek.


| Fájl | Méret | Node-ok (főbb) | Tris | Skin/Anim | Mért bbox (X×Y×Z, m) |
| --- | --- | --- | --- | --- | --- |
| knight_study.glb | 3 133 332 B | head, hand.L/R, forearm.L/R, upper_arm.L/R, cape_lower/middle/upper, chest, shin/thigh.L/R (19) | 12 452 | 1 skin, 5 anim (idle/run/attack/block/jump) | 1.66 × 2.30 × 0.85 |
| enemy_guard.glb | 184 492 B | Arm, Breastplate, GuardHelmSpike, Helm, Boot, Greave, Thigh… (27) | ~2 506 | nincs | 0.77 × 0.76 × 1.16 |
| enemy_scout.glb | 187 264 B | Arm, Breastplate, Helm, Boot, Greave, Thigh… (28) | ~2 524 | nincs | 0.59 × 0.76 × 0.72 |
| enemy_brute.glb | 171 872 B | BruteJawGuard, BruteShoulderSpike, Breastplate, Helm… (26) | ~2 308 | nincs | 0.95 × 0.76 × 1.40 |
| enemy_archer.glb | 182 244 B | ArcherHood, Arm, Breastplate, Helm, Boot… (29) | ~2 440 | nincs | 0.77 × 1.65 × 1.05 |
| enemy_captain.glb | 189 604 B | CaptainCrown, CaptainShield, Breastplate, Helm… (29) | ~2 542 | nincs | 1.12 × 1.24 × 1.75 |
| broadsword_study.glb | 632 860 B | SwordRuntime (1) | ~616 | – | 0.47 × 1.37 × 0.13 |
| kite_shield_study.glb | 571 772 B | ShieldRuntime (1) | ~448 | – | 0.64 × 0.91 × 0.22 |
| castle_wall.glb | 366 056 B | SceneryRuntime, CurtainWall | 5 184 | – | 8.08 × 4.00 × 1.00 |
| fortress_gate.glb | 2 214 612 B | SceneryRuntime, FortressGate | 24 132 | – | 20.84 × 11.28 × 6.05 |
| courtyard_environment.gltf (+5 .bin) | 25 646 B (+~17,3 MB) | CurtainWallSection ×sok (41) | 212 424 | – | 92 × 14.5 × 91 |
| timber_house.glb | 996 124 B | SceneryRuntime, TimberHouse | 14 156 | – | 4.84 × 6.47 × 6.27 |
| forge_house.glb | 1 019 800 B | SceneryRuntime, ForgeHouse | 14 480 | – | 4.84 × 7.95 × 6.27 |
| mill_house.glb | 1 196 176 B | SceneryRuntime, MillHouse | 17 032 | – | 5.46 × 6.47 × 6.27 |
| oak_tree.glb | 181 712 B | SceneryRuntime, OakTree | 2 472 | – | 4.57 × 5.22 × 4.40 |
| pine_tree.glb | 246 088 B | SceneryRuntime, PineTree | 3 204 | – | 2.50 × 4.20 × 2.30 |
| cliff_rock.glb | 21 416 B | SceneryRuntime, CliffRock | 256 | – | 2.34 × 2.52 × 2.31 |
| stage1_banner.glb | 97 464 B | SceneryRuntime, WarBanner | 1 340 | – | 1.23 × 4.23 × 0.32 |
| stage1_barrel.glb | 231 272 B | SceneryRuntime, OakBarrel | 3 300 | – | 1.04 × 1.09 × 1.03 |
| stage1_barricade.glb | 299 976 B | SceneryRuntime, FortressBarricade | 4 212 | – | 10.24 × 1.04 × 1.17 |
| stage1_crate.glb | 177 156 B | SceneryRuntime, SiegeSupplyCrate | 2 484 | – | 1.11 × 1.02 × 1.20 |

Források (nem runtime): minden fentihez `.blend` az `art/source/` alatt
(knight_study.blend; world/: castle_wall, cliff_rock, courtyard_environment,
enemy_×5, forge_house, fortress_gate, mill_house, oak_tree, pine_tree, stage1_×4,
timber_house), plusz karakter-renderek (game_idle/run/attack/block, knight_front/back/
three_quarter, cape_run.gif) és világ-renderek (stage1/2/4/5/6/10_world,
gameplay_courtyard, castle_gate).

Statisztika-források: `art/source/model_stats.json` (lovag: 12 452 tris, 17 csont,
ebből 3 köpeny, 1024 atlasz), `art/source/world/world_stats.json`.

---

## 3. Assetenkénti szerződés

### 3.1 Karakterek
| Kötelező név | Szerep | Pivot / tájolás | Célméret | Poly | Anyag |
| --- | --- | --- | --- | --- | --- |
| knight_study.glb | Hős: sötét grafitpáncélos, szarvas sisakos lovag, bordó sál/köpeny | Talppont-közép, −Z előre, **magasság 1.8 m-re skálázva** (jelenleg ~2.3 m lokálisan!) | 1.8 m magas, ≤1.1 m széles | ≤15 000 (most 12 452 ✓) | KnightRuntime, 1024 atlasz |
| enemy_guard.glb | Őr (alap közelharcos) | Talppont-közép, −Z előre | 1.8 m | ≤4 000, ≤3 mesh | guard painted steel család |
| enemy_scout.glb | Gyors, könnyű ellenfél | Talppont-közép, −Z előre | 1.7–1.8 m, karcsú | ≤4 000, ≤3 mesh | scout … család |
| enemy_brute.glb | Páncélos, lassú, nagy | Talppont-közép, −Z előre | 1.8 m magas, ≤1.3 m széles | ≤4 000, ≤3 mesh | brute … család |
| enemy_archer.glb | Íjász (távolsági) | Talppont-közép, −Z előre | 1.8 m | ≤4 000, ≤3 mesh | archer … család |
| enemy_captain.glb | Kapitány (Stage 10 kötelező ellenfél) | Talppont-közép, −Z előre | 1.8 m, korona + pajzs sziluett | ≤4 000, ≤3 mesh | captain … család, red cape |

Karakter-animációk (kötelező készlet, név szerint): `idle`, `run`, `attack`, `block`,
`jump` — a lovagnál megvannak; ellenfeleknél: `idle`, `walk`, `attack`, `hit`, `death`.

### 3.2 Fegyverek
| Kötelező név | Szerep | Pivot | Célméret | Poly | Anyag |
| --- | --- | --- | --- | --- | --- |
| broadsword_study.glb | Hős széles kardja | Markolat közepe | teljes hossz 1.4–1.65 m (most ~1.37 — alsó határon, ellenőrzendő) | ≤1 000 (616 ✓) | SwordRuntime |
| kite_shield_study.glb | Hős sárkánypajzsa (kék-arany) | Fogantyú | ~0.65 × 0.95 m (most 0.64 × 0.91 ✓) | ≤1 000 (448 ✓) | ShieldRuntime |

### 3.3 Környezet és propok (Stage 1: Várudvar)
| Kötelező név | Szerep | Pivot | Célméret | Poly | Megjegyzés |
| --- | --- | --- | --- | --- | --- |
| castle_wall.glb | Függönyfal-szakasz | Alapzat-közép (most Y-ban −1.6…+2.4, **javítandó**) | 8 × 4 × 1 m modul | ≤6 000 (5 184 ✓) | közös mészkő anyagkészlet |
| fortress_gate.glb | Erődkapu, pályavégi cél-szerkezet | Alapzat-közép (most X-ben −7.7…+13.1, **nem középen — javítandó**) | ~21 × 11 × 6 m | ≤25 000 (24 132 ✓) | 9 anyag → ≤6-ra vonandó |
| courtyard_environment.gltf | Teljes udvar-környezet | – | 92 × 91 m monolit | 212 424 ✗ | **nem runtime-forma**: szegmensekre bontandó, .glb, ≤30 000/darab |
| timber_house.glb / forge_house.glb / mill_house.glb | Háttér-épületek | Alapzat-közép (most −0.3 süllyesztés, javítandó) | ~5 × 6.5–8 × 6.3 m | ≤15 000 (14–17 k, a mill 17 032 enyhén felette) | közös anyagkészlet |
| oak_tree.glb / pine_tree.glb | Fák | Törzs-talppont | 4–5.5 m magas | ≤4 000 ✓ | |
| cliff_rock.glb | Szikla | Alapzat-közép | ~2.4 m | ≤1 000 (256 ✓) | |
| stage1_banner.glb | Háborús zászló (piros-arany) | Rúd talppontja | ~1.2 × 4.2 m | ≤2 000 (1 340 ✓) | |
| stage1_barrel.glb | Hordó prop | Alapzat-közép | ~1.0 × 1.1 m | ≤4 000 (3 300 ✓) | |
| stage1_barricade.glb | Barikád / akadály | Alapzat-közép | ~10.2 × 1.0 × 1.2 m | ≤5 000 (4 212 ✓) | gameplay-akadály, ütköző egyeztetendő |
| stage1_crate.glb | Láda prop | Alapzat-közép | ~1.1 × 1.0 × 1.2 m | ≤3 000 (2 484 ✓) | |

---

## 4. Meglévő vs hiányzó — Stage 1 side nézet

### 4.1 Átvehető (megvan, legfeljebb jelölt javítással)
1. **Hős lovag** (knight_study.glb) — rig + 5 animáció + atlasz kész.
   Javítás: 1.8 m-re skálázás és Godot-beli világmérés.
2. **Kard és pajzs** (broadsword_study, kite_shield_study) — kész, méretellenőrzéssel.
3. **Öt ellenféltípus modellje** (guard/scout/brute/archer/captain) — geometria és
   anyagcsalád kész. Javítás: lásd 4.2/1 (rig/animáció) és 4.2/2 (export-egységesítés).
4. **Várfal és erődkapu** (castle_wall, fortress_gate) — kész, pivot-javítással.
5. **Stage 1 propok** (banner, barrel, barricade, crate) — kész; a roadmap szerint
   prototípus-szintűek, v2 felület/textúra-polish később.
6. **Fák, szikla, házak** (oak, pine, cliff_rock, timber/forge/mill house) — kész,
   mill_house enyhe poly-túllépéssel.
7. **Udvar-környezet forrása** (courtyard_environment.blend + .gltf) — forrásként
   átvehető, runtime-formában nem (lásd 4.2/6).

### 4.2 Hiányzó / elkészítendő (Stage 1 side nézethez kötelező)
1. **Ellenfél-rig és -animációk** — mind az 5 típus jelenleg statikus, skin és
   animáció nélkül (22–29 node, 22–25 mesh típusonként). Kell: rig +
   idle/walk/attack/hit/death, típusonként ≤3 mesh-re vonva.
2. **Ellenfél export-egységesítés** — a jelenlegi exportok origója középpontban van
   (nem talpponton), és a tengelyhasználat fájlonként eltér (az archer Y-mentén
   1.65 m, a többinél a legnagyobb kiterjedés Z-menti). Újraexport az 1.1–1.2
   szabályok szerint, `.NNN` utótagok nélkül.
3. **Side-nézetes előtér-platform készlet** — a roadmap fő hibája a „lapos fal":
   kellenek valós profillal/mélységgel rendelkező előtér-szegmensek
   (egyenes szakasz, véglap/perem, lépcső), amelyekre a gameplay épül.
4. **Középréteg-elemek** — a roadmap integrációs hibája (a panorámaháttér készebb,
   mint az előtér): távolabbi torony/kapu/fal sziluett-elemek az előtér és a
   háttér közé.
5. **Csapda-modellek** — `scripts/stage_hazard.gd` három típusa (`spikes`, `saw`,
   `fire`) ma primitív: kell tüske-csapda, fűrészlap (mozgó), tűzcsóva-effekt alap.
6. **Mozgó platform modell** — `scripts/moving_platform.gd` ma primitív box.
7. **Checkpoint és cél modellek** — checkpoint-zászló/rúd és a pályavégi cél
   (kapu-jelölő) játékbeli modellje; ma a kódban placeholder.
8. **Nyílvessző (projectile) modell** — az archer lövedéke (`scripts/projectile.gd`)
   ma primitív.
9. **Side panorámaháttér és terep-textúrák** — az ágon léteznek
   (`assets/backgrounds/courtyard_side_panorama.jpg`, terep-textúrák a HANDOFF
   szerint), de a helyi `regi-assetek/` kivonatban **nincsenek meg** — be kell
   hozni és leltárba venni.
10. **Környezet runtime-forma** — a courtyard_environment 212 k háromszöges
    .gltf-monolit helyett szegmentált .glb készlet (≤30 000/darab, összesen
    ≤150 000 látható háromszög Stage 1-ben).
11. **Világítás/égbolt egyeztetés** — nem asset, hanem jelenet-feladat a roadmap
    „világítás-integráció" pontja alapján; az assetek anyagválasztása ehhez igazodik
    (meleg mészkő, egységes napfény-irány).

### 4.3 Összesítés
- Leltározott meglévő modell: **22** (21 .glb + 1 .gltf-készlet), mindegyikhez
  .blend forrás.
- Stage 1 side nézethez átvehető (javításokkal): **7 assetcsoport**
  (hős, fegyver+pajzs, 5 ellenfél, fal+kapu, 4 prop, fák/szikla/házak, környezet-forrás).
- Hiányzó / elkészítendő tétel: **11** (4.2 pontok).
