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
  `CROWDS`; 1. pálya: `side_course.gd` `ENDS` 225/320/425 m). A 2–10. pálya
  NORMÁL-on 1,4×, NEHÉZ-en 1,8× hossz. A gomb kiírja, mit jelent.
- **3D: mind a 10 pálya díszlete végig** (`side_world_scene3d.gd`): járda,
  fal, kulisszák, aljnövényzet, víz/láva, akadályok. Betöltés 0,3–0,5 s.
- Mozgás: lassabb futás (4,2 m/s), lépésciklus, mozgáskövető kamera,
  nagyobb ütés (3,7 m) suhintás-ívvel, szívósabb hős.
- Felvehető tárgyak (`pickup.gd`): 4 fajta, 4–12 db pályánként.
- Győzelem csak a zászlónál; végképernyő gombjai középen; díszletek
  egyenes talppal.
- **Muse képei mind a 10 pályán, 2D-ben és 3D-ben**
  (`tools/build_muse_props.py`).
- **Talajkör**: festett fű/föld/hó, fűcsomók; lekerekített lépcsők és lejtők
  2D-ben és 3D-ben; a csapdák kerete a járda kövét viseli, a tüske nem.
- Háromszögkorlát (20 000) NEHÉZ hosszon is teljesül mind a 10 pályán.
- 10 smoke hibátlan helyben (assert-hiba 0), `side_worlds` minden pályán.

## Következő
1. Levi telefonos próbája (v25): FPS, talaj, lépcsők, csapdák.
2. 3D fénykör a trükklista alapján (fény, árnyék, pára, felületek); a 2D
   külön kezelve.
3. Karakterek javítása 2D-ben és 3D-ben. APK-méret (185 MB).
4. Játékötletek, Levi választ: kombó, ellenőrzőpont-gyógyulás, jól
   időzített védés, érmék, pályánkénti ellenfelek, főellenfél.

## Tudni kell
- `tools/ground_side_props.py` egyszer futott le a képeken, újra NE.
- A smoke „OK"-t írhat bukott assert mellett is: a SCRIPT ERROR számít.
- Ugrás: `LEAP_CARRY` 1,2 a pályán, a gyorsítással nem adódik össze.
- `side_worlds_smoke` és `pickup_smoke` nincs a CI-ben. A CI igényli a
  `courtyard_environment.gltf` meglétét, bár a játék már nem használja.
- Régi yard-GLTF és terasz-GLB-k nem használtak, csak az APK-t növelik.
- A régi streameres út csak a tesztben él (`StageGenerator.streamed`).
- Mentés: `user://reverse_platformer_progress.cfg`, kompatibilis marad.

## Hiányzik
- Hang, alkalmazásikon, végleges HUD-ikonok, mért telefonos FPS.
- Pályánkénti ellenféltípusok (jégőr, kovács, csontváz, árnyékőr).

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
