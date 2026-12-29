# 3D- és assetlista: 1. pálya, Várudvar (első 100 m)

A 1–28. tételt a Code-munkamenet készíti (Blender-script). A stílus alapja: `art/references/stage-mockups-2026-10-01/stage01-varudvar.png`. Minden saját, eredeti mű; Nintendo vagy más védett tartalom tilos.

**Egy 3D készlet** szolgálja ki a 2D oldalnézetet (lapos kamera) és a 3D third-person nézetet is. Ezért minden látható oldal legyen kész, az oldalnézet felőli homlokzat a legrészletesebb.

## Stílus
Meleg mészkő #D9B98A (fényben #F0D9AE, árnyékban #8E6A4A), nagy, lekerekített élű tömbök. Piros textil #B3172B arany liliommal #E0A030. Őrök: acél #6F7F96 és kék #2456A8. Ciprus #3F5F2A, borostyán #5E7F2E, fehér virág #F6F0DC, tölgy #7A4B2A, vas #3A3230, láng #FF9A2E. Alacsony meleg nap, puha árnyék. Zömök, stilizált formák, vastag élek, tiszta sziluett. A színfoltok a textúrában, a nagy élek a geometriában.

## Műszaki szabályok (minden tételre)
- `.glb`, snake_case név, 1 egység = 1 m, Y fel, transzformáció besütve (scale = 1), `.001` utótag tilos.
- Pivot: a talppont / alapzat közepe, y = 0. Előre = −Z. A helyi X a pályával párhuzamos.
- Környezeti elem gyökere: `SceneryRuntime`. Tételenként 1–2 anyag, a készletben legfeljebb 6: Limestone, Gold, Oak, Velvet, Steel, Foliage.
- 4 m-es illesztési rács, 1 m-es kitöltő. Az illesztési éleken ne lógjon ki dísz.
- Textúra: K = közös környezeti atlasz 1024 (szín, normál, ORM); L = közös lombatlasz 1024, alfa-kivágás; S = saját 1024.
- Ellenfél: legfeljebb 2 anyag és 3 mesh; kötelező node-ok: `Chest` (mesh), `LegLeft`, `LegRight`, `WeaponPivot`, `AnimationPlayer`; klipek: `idle`, `walk`, `attack` (az ütés 0,4 s-on belül), `hit`, `death`.
- Névütközésnél `_v2` utótag, a meglévő fájlt nem írjuk felül.

## Sorrend
Előbb 8 próbaelem (1–5., 16., 19., 26.), telefonos próbával; utána prioritás szerint a többi.

## Lista (Sz = pálya mentén, Ma, Mé = keresztben; háromszög = felső keret)
| # | Fájl | Mi | Sz×Ma×Mé (m) | △ | Tex | Prio |
|---|---|---|---|---|---|---|
|1|stage1_terrace_straight.glb|járható terasz fedkővel|4×3,12×5,2|2500|K|1|
|2|stage1_terrace_fill.glb|kitöltő|1×3,12×5,2|900|K|1|
|3|stage1_terrace_end.glb|zárt vég szakadékhoz|1×3,12×5,2|1200|K|1|
|4|stage1_terrace_ramp.glb|rámpa, +0,733 m / 4 m|4×3,85×5,2|2500|K|1|
|5|stage1_jump_block.glb|ugrótömb|2×1,2×4,8|1000|K|1|
|6|stage1_wall_ashlar_v2.glb|háttérfal|4×3,12×2|3000|K|1|
|7|stage1_wall_arcade_v2.glb|árkádfal|4×3,12×2|4700|K|2|
|8|stage1_wall_stairs_v2.glb|lépcső|3×3,12×2|3000|K|2|
|9|stage1_wall_crenel.glb|pártázat|4×1,2×0,8|800|K|2|
|10|stage1_gate_inner.glb|belső kapu, külön `Portcullis` node|8×7×2|8000|K|1|
|11|stage1_tower_round.glb|kerek torony, palatető|4,5×11×4,5|5000|K|2|
|12|stage1_plinth.glb|talapzat zászlóval|1,4×2×1,4|700|K|1|
|13|stage1_lion.glb|ülő kőoroszlán|1,2×1,7×1,9|3500|K|2|
|14|stage1_fountain.glb|kút, külön `Water` felület|3,5×1,8×3,5|3000|K|3|
|15|stage1_statue.glb|lándzsás szobor|1×2,8×1|3000|K|3|
|16|stage1_banner_v2.glb|állványos zászló|1,2×4,2×0,32|2000|K|1|
|17|stage1_banner_wall.glb|falizászló|1,1×3×0,15|400|K|1|
|18|stage1_brazier_v2.glb|tűztál, láng nélkül|1×1,1×1|1500|K|1|
|19|stage1_crate_v2.glb|láda|1,1×1×1,2|1200|K|1|
|20|stage1_barrel_v2.glb|hordó|1×1,1×1|1500|K|1|
|21|stage1_palisade.glb|hegyes karósor|2×1,2×0,6|1500|K|2|
|22|stage1_cypress_v2.glb|ciprus|1,3×4,5×1,3|1500|L|1|
|23|stage1_ivy_drape.glb|omló borostyán|2×1,5×0,3|1200|L|1|
|24|stage1_flowerbush.glb|fehér virágú bokor|1,6×1×1|1200|L|1|
|25|stage1_urn_flowers.glb|kővázás virág|1,1×1,4×1,1|1800|K+L|2|
|26|enemy_guard_v2.glb|kardos-pajzsos őr|magasság 1,8|4000|S|1|
|27|enemy_scout_v2.glb|könnyű ellenfél|magasság 1,8|4000|S|2|
|28|enemy_archer_v2.glb|íjász|magasság 1,8|4000|S|2|
|29|parallax 01_sky … 05_foreground (.webp)|5 festett háttérréteg, 01 fedő, 02–05 átlátszó, vízszintesen csempézhető, karakter és HUD nélkül|1280×720 px|–|–|2|
|30|HUD-csomag (PNG/SVG)|életerősáv, gombkeret, joystick, térkép- és fogaskerék-ikon|256 px|–|–|3|

A hős, a kard és a pajzs most nem kell.

## Hely
Modellek: `assets/models/`, forrás-script: `tools/blender/`.
