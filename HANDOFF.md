# HANDOFF — Reverse Platformer állás (2026-12-30)

## Döntött
- Név: **Reverse Platformer**. Motor: Godot 4.7.2. Irány: issue #9.
- Stílus: a 10 mockup (sötét lovag antihős, meleg mészkő, piros-arany,
  kék-arany „jók", magyar HUD). Pályanevek és célok a mockupok szerint.
- 2D nézet teljesen oldalnézetes. A 3D kevés háromszög: a 2D festett képei
  egyszerű felületekre sütve. A 3D-t Claude készíti, a képeket Muse.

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
- **Talajkör**: festett talaj, fűcsomók, lekerekített lépcsők és lejtők.
- **3D fénykör (v26)**: nap, pára, víz, láva, tűz festett shaderekből
  (`painted_*.gdshader`), kamera a várudvar-mockup szerint, álló mód.
- **Új modellek** saját Blender-scriptből (`tools/blender/build_*.py`):
  hős, 5 ellenfél (`hero_*`, `foe_*`), fűrész, tüske (`snare_*`).
- 3D élesebben: legfeljebb 1080 sor, 4× élsimítás, lágy árnyék; ha a
  telefon tartósan 42 FPS alá esik, a felbontás lépcsőnként csökken.
- Díszletkorlát 40 000 háromszög (Levi emelte), a teszté 60 000; NEHÉZ hosszon is teljesül mind a 10 pályán.
- 10 smoke hibátlan helyben (assert-hiba 0), `side_worlds` minden pályán.

## Következő
1. Levi telefonos próbája (v26): FPS, élek, csapdák, kamera, álló mód.
2. Az 1. pálya első 100 m-e a mockup szintjén (3D falak, oroszlánok,
   parázstartók, virágládák), aztán a táj a pályán kívül.
3. APK-méret (201 MB). 2D: 3. pálya köd a gödörben, 9. pálya fényfolt.
4. Játékötletek, Levi választ: kombó, ellenőrzőpont-gyógyulás, jól
   időzített védés, érmék, pályánkénti ellenfelek, főellenfél.

## Tudni kell
- `tools/ground_side_props.py` egyszer futott le a képeken, újra NE.
- A smoke „OK"-t írhat bukott assert mellett is: a SCRIPT ERROR számít.
- Ugrás: `LEAP_CARRY` 1,2 a pályán, a gyorsítással nem adódik össze.
- `side_worlds_smoke` és `pickup_smoke` nincs a CI-ben. A CI igényli a
  `courtyard_environment.gltf` meglétét, bár a játék már nem használja.
- Régi yard-GLTF, terasz-GLB-k, `enemy_*` és `trap_saw_*` nem használtak, csak az APK-t növelik.
- A régi streameres út csak a tesztben él (`StageGenerator.streamed`).
- Mentés: `user://reverse_platformer_progress.cfg`, kompatibilis marad.

## Hiányzik
- Hang, alkalmazásikon, végleges HUD-ikonok, mért telefonos FPS.
- Pályánkénti ellenféltípusok (jégőr, kovács, csontváz, árnyékőr).

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
