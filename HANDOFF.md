# HANDOFF — Reverse Platformer állás (2026-12-29)

## Döntött
- Név: **Reverse Platformer**. Motor: Godot 4.7.2. Irány: issue #9.
- Stílus: az EREDETI (sötét lovag antihős, meleg mészkő, piros-arany,
  kék-arany „jók", magyar HUD). Modellek: −Z, játék: +Z.

## Kész
- #9 kódlánc mainen: segment builder/layouts (750–1300 m), encounter
  director, instancer, streamer; hosszú út a 2–10. pályán, Stage 1 a
  SideStageOne úton. Cél/zárófal a valódi pályavégen (7dca525).
- Astra-készletek merge-elve és beépítve: biome (PR #12), parallax
  (PR #13, mindkét nézetben), polish (PR #14: pályánkénti ground
  textúra + normal, rock_v2, barricade_v2, szegély-elemek).
- **Gameplay-kit mainen (237d255):** csapdák, mozgó platform,
  checkpoint-zászló és goal_marker modellel, ütközők változatlanok.
  Őr: `_verify_gameplay_kit`. Képek: preview-jatekbol/.
- **Render-12 mainen (a007b56):** ACES, glow, lágy árnyék, biome-talaj,
  víz-fake; térfogati köd alapból KI. Részletek: `docs/RENDER-12.md`.

## Folyamatban
- Hátrafelé néző hős és várudvari őr: az új GLB −Z felé néz, a játék +Z-t
  vesz előrének; a betöltő 180°-ot fordít. **Godotban még nem futott.**
  A többi ellenfél iránya (ugyanaz a csere, 4f24c5e) ellenőrizendő.
- 1. pálya első 100 m terve: `docs/PALYA1-TERV.md`, jóváhagyásra vár.

## Következő
1. Teszt az irányjavításra, majd a terv szerinti talaj, HUD, „• C".
2. Chucky (Muse) próbaadag: új modellek `_v2` néven (Levi döntése).
3. Telefonos próba — Levi; csak utána a többi pálya.
4. A 3 segment-teszt CI-lépései: workflow-fájl webes committal.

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
