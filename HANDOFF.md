# HANDOFF — Reverse Platformer állás (2026-12-30)

## Döntött
- Név: **Reverse Platformer**. Motor: Godot 4.7.2. Irány: issue #9.
- Stílus: a 10 mockup (sötét lovag antihős, meleg mészkő, piros-arany,
  kék-arany „jók", magyar HUD). Pályanevek és célok a mockupok szerint.
- 2D nézet teljesen oldalnézetes. A 3D kevés háromszög: a 2D festett képei
  egyszerű felületekre sütve. A 3D-t Claude készíti, a képeket Muse.

## 0.1.0 (kód 27)
- Workflow: „Build and test”, párhuzamos, cache-elt; debug APK, aláírt APK + AAB.
- Play-csomag: `store/play/` (szöveg, képek, ikon, válaszok, lépések).
- Appikon kész. Aláíró titkok a GitHubon (Levi tette be); a `.jks` Levinél.
- CI teljesen zöld a mainen (f8887ec), APK 132 MB, AAB 131 MB.

## Kész (ág: claude/eloquent-edison-olh2bd)
- 2D: mind a 10 pálya, kevert (minden indulás új pálya).
- **Nehézség = hossz + ellenfél + akadály** (`side_worlds.gd` `LENGTHS`,
  `CROWDS`; 1. pálya: `side_course.gd` `ENDS` 225/320/425 m).
- **3D: mind a 10 pálya díszlete végig** (`side_world_scene3d.gd`): járda,
  fal, kulisszák, aljnövényzet, víz/láva, akadályok. Betöltés 0,3–0,5 s.
- Mozgás 4,2 m/s, ütés 3,7 m; 4 felvehető tárgy (`pickup.gd`); győzelem
  csak a zászlónál.
- **Muse képei mind a 10 pályán, 2D-ben és 3D-ben**
  (`tools/build_muse_props.py`).
- Festett talaj, lekerekített lépcsők; 3D fények, víz, láva, tűz
  (`painted_*.gdshader`), kamera a várudvar-mockup szerint, álló mód.
- **Új modellek** saját Blender-scriptből (`tools/blender/build_*.py`):
  hős, 5 ellenfél (`hero_*`, `foe_*`), fűrész, tüske (`snare_*`).
- 3D: legfeljebb 1080 sor; tartósan 42 FPS alatt a felbontás csökken.
- Díszletkorlát 40 000 háromszög (Levi emelte), a teszté 60 000; NEHÉZ hosszon is teljesül mind a 10 pályán.
- **Bővítés 1. fázis**: 3 csillag, összesítő, mentés (`progress.gd`,
  `stage_result.gd`).
- **2. fázis**: felső út az 1. pályán (`upper_way.gd`), 3D-ben terasz.
- **Hang** (`sound.gd`, `stage_sound.gd`, `tools/build_sounds.py`): zene,
  háttérzaj, effektek, ki/be a menüben. **Angol nyelv**: `words.csv`.
- 0.1.2 (kód 29): 14 smoke hibátlan helyben, `side_worlds` 2/3/5/10.

## Következő
1. Levi telefonos próbája (0.1.2): hangok, felső út (NEHÉZ-en ~41 hézag),
   FPS, időcélok, álló mód.
2. Az 1. pálya első 100 m-e a mockup szintjén (3D falak, oroszlánok,
   parázstartók, virágládák), aztán a táj a pályán kívül.
3. 2D: 3. pálya köd a gödörben, 9. pálya fényfolt.
4. Bővítési terv (`docs/BOVITESI-TERV.md`), 3. fázis: felső út a
   többi 9 pályán, liliom, napló. Muse képei: `docs/muse-bovites/`; a liliom újra kell.
5. Levi dönt: végleges név (a főmenüben „Korona Árnyéka”, a csomag neve
   Reverse Platformer), csomagnév, nyilvános elérhetőség, angol
   nevek („To the Gates”, „Shadow of the Crown”).

## Tudni kell
- `tools/ground_side_props.py` egyszer futott le a képeken, újra NE.
- A smoke „OK"-t írhat bukott assert mellett is: a SCRIPT ERROR számít.
- Ugrás: `LEAP_CARRY` 1,2 a pályán, a gyorsítással nem adódik össze.
- Régi yard-GLTF, terasz-GLB-k, `enemy_*`, `trap_saw_*` nem használtak; az export kihagyja.
- A régi streameres út csak a tesztben él (`StageGenerator.streamed`).
- Mentés: `user://reverse_platformer_progress.cfg`, kompatibilis marad.

## Hiányzik
- Végleges HUD-ikonok, mért telefonos FPS.
- Pályánkénti ellenféltípusok (jégőr, kovács, csontváz, árnyékőr).

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
