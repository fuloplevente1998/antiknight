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
- 1. pálya 2D: járda, díszlet, tüske, víz, zászlók **festett képek**
  (Chucky 25 képe: `art/references/chucky-2d/1-palya/` →
  `tools/build_side_paint.py` → `side_paint.gd`). 3D csak a hős és az őrök;
  a többi 3D elem csak a 3D nézetben látszik (`layers` 2).
- **Az 1. pálya kevert (`side_course.gd`, 240 m):** minden indulás új
  pálya, vereség után ugyanaz marad. Háttér, díszlet is magból kevert.
- Helyi teszt APK átadva (külön app: „Reverse Platformer Helyi”, nem CI).
- A 2–10. pálya képkérő csomagja átadva Levinek (Chuckynak).
- Mind a 9 smoke zöld (`first_course`: 1000 mag szabályai).

## Következő
1. Levi telefonos próbája: kinézet, irányítás, FPS. Push csak a szavára.
2. A 2. pálya képei → beépítés → jóváhagyás.
3. A többi 9 pálya 2D-ben, egyenként jóváhagyva; utána a 3D nézet.

## Tudni kell
- Méreteltérés a tervtől: rámpa 0,733 m, magas szint 2,2 m, mély −1,47 m.
- Az 1. pálya 3D nézete kb. 40 m után még üres (szürke/zöld talaj).
- A készletmodellek első felülete elveszti a csúcsszínt importkor (fehér):
  `WorldScenery.restore_colors`, csak az 1. pálya hívja. A 2–10. pályán is
  látszik, ott a felderítő/íjász/nehéz őr is kb. 0,9 m-rel lebeg.
- Nincs hang, ezért hanggomb sincs. Az ikonok ideiglenesek.

## Nyitott / nem bekötött
- stage10_grand_bridge kihagyva: pillértalpa valódi szurdokátívelést
  feltételez, a 10. pálya padlója folytonos.
- Aláírás-darabok (4 jégkapu, 5 kohótorony, 7 boltozat, 8 viadukt),
  a fal-rátétek és a stage2_lily_pond elhelyezésre várnak.
- Mockup-pályanevek vs STAGES-nevek egyeztetése.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
