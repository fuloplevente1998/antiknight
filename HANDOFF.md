# HANDOFF — AntiKnight állás (2026-12-30)

## Döntött
- Név: **AntiKnight**, csomag: `com.fultechstudios.antiknight` (a debug
  `.preview` végű, hogy a kiadás mellé települjön). Motor: Godot 4.7.2. Irány: issue #9.
- Stílus: a 10 mockup (sötét lovag antihős, meleg mészkő, piros-arany,
  kék-arany „jók", magyar HUD). Pályanevek és célok a mockupok szerint.
- 2D nézet teljesen oldalnézetes. A 3D kevés háromszög: a 2D festett képei
  egyszerű felületekre sütve. A 3D-t Claude készíti, a képeket Muse.

## Kiadás
- main: 0.1.3 (kód 30); munkaág: 0.1.5 (kód 32). Repó: `antiknight`.
- Play-csomag: `store/play/`. Aláíró titkok a GitHubon, a `.jks` Levinél.

## Kész (ág: claude/eloquent-edison-olh2bd)
- 2D: mind a 10 pálya, kevert (minden indulás új pálya).
- **Nehézség = hossz + ellenfél + akadály** (`side_worlds.gd` `LENGTHS`,
  `CROWDS`; 1. pálya: `side_course.gd` `ENDS` 225/320/425 m).
- **3D: mind a 10 pálya díszlete végig** (`side_world_scene3d.gd`): járda,
  fal, kulisszák, aljnövényzet, víz/láva, akadályok.
- Mozgás 4,2 m/s, ütés 3,7 m; 4 felvehető tárgy (`pickup.gd`).
- **Muse képei mind a 10 pályán, 2D-ben és 3D-ben**
  (`tools/build_muse_props.py`).
- Festett talaj, fények, víz, láva, tűz (`painted_*.gdshader`), álló mód.
- Új modellek (`tools/blender/build_*.py`): `hero_*`, `foe_*`, `snare_*`.
- Díszletkorlát 40 000 háromszög, a teszté 60 000.
- **Bővítés 1. fázis**: 3 csillag, összesítő, mentés (`progress.gd`,
  `stage_result.gd`).
- **2. fázis**: felső út az 1. pályán (`upper_way.gd`), 3D-ben terasz. A 2D
  kamera a hős szintjére áll, a másik út kicsúszik (`camera_rig.gd` `OFF_*`).
- **Hang** (`sound.gd`, `stage_sound.gd`, `tools/build_sounds.py`): zene,
  háttérzaj, effektek, ki/be a menüben. **Angol nyelv**: `words.csv`.
- **Képminőség-fokozatok** (`picture_quality.gd`): 60 FPS alatt nézetenként
  lejjebb lép. AntiKnight Teszt: FPS-kijelző (`frame_meter.gd`).
- **0.1.5** (Levi próbája után): terasz-tárgy a járón, tömör katona közelről,
  bemelegítés az első kép előtt (`warm_up.gd`), önteszt (`self_test.gd`),
  a nézet megmarad pályák közt, nehézségzár (könnyű → normál → nehéz),
  könnyebb 3 csillag (`progress.gd`).
- 16 smoke hibátlan helyben, `side_worlds` 2/3/5/10.

## Következő
1. Levi próbája (0.1.5 Teszt): ÖNTESZT eredménye, akadás a katonáknál, hangok, felső út (NEHÉZ-en ~41 hézag), időcélok, álló mód.
2. Az 1. pálya első 100 m-e a mockup szintjén (3D falak, oroszlánok,
   parázstartók, virágládák), aztán a táj a pályán kívül.
3. 2D: 3. pálya köd a gödörben, 9. pálya fényfolt.
4. Bővítési terv (`docs/BOVITESI-TERV.md`), 3. fázis: felső út a
   többi 9 pályán, liliom, napló. Muse képei
   megjöttek (Drive), a kapitányok zipje 10 MB fölötti, darabolva kell.
5. Levi: `fultechstudios@gmail.com` regisztrálása; utána kerül az
   `ADATVEDELEM.md`-be (addig a nyilvános repóban helykitöltő).

## Tudni kell
- `tools/ground_side_props.py` egyszer futott le a képeken, újra NE.
- A smoke „OK"-t írhat bukott assert mellett is: a SCRIPT ERROR számít.
- Ugrás: `LEAP_CARRY` 1,2 a pályán, a gyorsítással nem adódik össze.
- Régi yard-GLTF, terasz-GLB-k, `enemy_*`, `trap_saw_*` nem használtak; az export kihagyja.
- Mentés: `user://reverse_platformer_progress.cfg`, kompatibilis marad.

## Hiányzik
- Végleges HUD-ikonok, mért telefonos FPS.
- Pályánkénti ellenféltípusok (jégőr, kovács, csontváz, árnyékőr).

## Szabály
Push/merge/Play csak Levi szavára. Feltöltés előtt mindig friss `main`-ből indulj, régi másolatból NE. Jelentés: kész/folyamatban/hibás külön.
