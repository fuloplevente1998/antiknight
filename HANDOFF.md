# HANDOFF — Reverse Platformer állás (2026-12-29)

## Döntött
- Név: **Reverse Platformer**. Motor: Godot 4.7.2. Irány: issue #9.
- Stílus: az EREDETI (sötét lovag antihős, meleg mészkő, piros-arany,
  kék-arany „jók", magyar HUD). Modellek: −Z, játék: +Z.

## Kész
- #9 kódlánc mainen: segment builder/layouts (750–1300 m), encounter
  director, instancer, streamer; hosszú út a 2–10. pályán, Stage 1 a
  SideStageOne úton. Cél/zárófal a valódi pályavégen (7dca525).
- Astra-készletek beépítve: biome (PR #12), parallax (#13), polish (#14).
- **Gameplay-kit mainen (237d255):** csapdák, mozgó platform,
  checkpoint-zászló és goal_marker modellel, ütközők változatlanok.
  Őr: `_verify_gameplay_kit`. Képek: preview-jatekbol/.
- **Render-12 mainen (a007b56):** ACES, glow, lágy árnyék, biome-talaj,
  víz-fake; térfogati köd alapból KI. Részletek: `docs/RENDER-12.md`.

## Folyamatban (ág: claude/eloquent-edison-olh2bd, helyi commitok)
- Levi döntése: marad a Godot; előbb a teljes 2D, utána a 3D. A 2D nézet
  **teljesen oldalnézetes** (`COURSE_TILT` 0).
- Kezdőoldal, pályaválasztó, HUD az elfogadott látványterv szerint kész.
- 1. pálya 2D: a járda és a díszlet **festett kép** a háttérből
  (`side_paint.gd`, `tools/build_side_paint.py`); 3D csak a hős és az őrök.
  A járdamodulok csak a 3D nézetben látszanak (`layers` 2).
- Tüske, víz, zászlók még 3D/shader kinézetűek: Chucky képei váltják
  (csomag átadva; várt hely: `art/references/chucky-2d/`).
- Mind a 9 smoke-teszt zöld (`first_course`, `side_sample`, `side_view`
  az új pályához igazítva).

## Következő
1. Push + APK (Levi szavára), telefonos próba: kinézet, irányítás, FPS.
2. Chucky első 3 képe → jóváhagyás → beépítés az 1. pályán.
3. A többi 9 pálya 2D-ben, egyenként jóváhagyva; utána a 3D nézet.

## Tudni kell
- Méreteltérés a tervtől: rámpa 0,733 m, magas szint 2,2 m, mély −1,47 m;
  a z=85 utáni magasságok is a modulokhoz kerekítve.
- A készletmodellek első felülete elveszti a csúcsszínt importkor (fehér):
  `WorldScenery.restore_colors`, csak az 1. pálya hívja. A 2–10. pályán is
  látszik, ott a felderítő/íjász/nehéz őr is kb. 0,9 m-rel lebeg.
- Nincs hang, ezért hanggomb sincs. Az ikonok ideiglenesek.

## Nyitott / nem bekötött
- stage10_grand_bridge kihagyva: pillértalpa valódi szurdokátívelést
  feltételez, a 10. pálya padlója folytonos.
- Aláírás-darabok (4 jégkapu, 5 kohótorony, 7 boltozat, 8 viadukt),
  a fal-rátétek és a stage2_lily_pond elhelyezésre várnak.
- A side_stage_one saját zászlós checkpoint-dizájnja szándékosan
  maradt (oldalnézeti kurzus, nem a primitív csík volt).
- Mockup-pályanevek vs STAGES-nevek egyeztetése.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
