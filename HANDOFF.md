# HANDOFF — Reverse Platformer állás (2026-12-30)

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
- **Render-12 mainen (a007b56):** ACES, glow, lágy árnyék, biome-talaj,
  víz-fake; térfogati köd alapból KI. Részletek: `docs/RENDER-12.md`.

## Folyamatban (ág: claude/eloquent-edison-olh2bd, helyi commitok)
- Levi döntése: marad a Godot; előbb a teljes 2D, utána a 3D. A 2D nézet
  **teljesen oldalnézetes** (`COURSE_TILT` 0).
- Kezdőoldal, pályaválasztó, HUD az elfogadott látványterv szerint kész.
- 1. pálya 2D: járda, díszlet, tüske, víz, zászlók **festett képek**
  (Chucky 25 képe: `art/references/chucky-2d/1-palya/` →
  `tools/build_side_paint.py` → `side_paint.gd`). 3D csak a hős és az őrök;
  a többi 3D elem csak a 3D nézetben látszik (`layers` 2).
- **Az 1. pálya kevert (`side_course.gd`, 240 m):** minden indulás új
  pálya, vereség után ugyanaz marad.
- **A 2–10. pálya 2D-ben kész** (Levi: mind a 10, pályánkénti jóváhagyás
  nélkül). Chucky képei → `tools/build_side_worlds.py` →
  `assets/backgrounds/side_stageNN/` + `side_world_data.gd`. Kevert pályák,
  340–500 m, kompok, fűrész, tűz, láva. Kód: `side_world*.gd`.
- 10 smoke zöld helyben; új: `side_worlds_smoke` (300 mag/pálya szabályai,
  mind a 9 pálya bejárása a kapuig). A CI-be még nincs bekötve.
- A régi streameres út csak a tesztben él (`StageGenerator.streamed`).
- Helyi teszt APK átadva (külön app: „Reverse Platformer Helyi”, nem CI).

## Következő
1. Levi telefonos próbája: kinézet, irányítás, FPS. Push csak a szavára.
2. Visszajelzések javítása, utána a 3D nézet mind a 10 pályán.

## Tudni kell
- Méreteltérés a tervtől: rámpa 0,733 m, magas szint 2,2 m, mély −1,47 m.
- 3D nézet: az 1. pálya kb. 40 m után üres, a 2–10. csupasz (bejárható,
  de alig van díszlet, a háttérkép széle látszik).
- A készletmodellek első felülete elveszti a csúcsszínt importkor (fehér):
  `WorldScenery.restore_colors`, csak az 1. pálya hívja. A 2–10. pályán is
  látszik, ott a felderítő/íjász/nehéz őr is kb. 0,9 m-rel lebeg.
- Nincs hang, ezért hanggomb sincs. Az ikonok ideiglenesek.

## Nyitott / nem bekötött
- Mockup-pályanevek vs STAGES-nevek egyeztetése.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
