# HANDOFF — Reverse Platformer állás (2026-12-29)

## Döntött
- Név: **Reverse Platformer** (a „Reverse Mario" védjegy-kockázat miatt elvetve).
- Motor: Godot 4.7.2 marad. Irány: issue #9 generator rebuild.
- Irány/stílus: az EREDETI — szarvas sisakos sötét lovag a gonosz hős, meleg
  mészkő, piros-arany zászlók, kék-arany „jók", magyar HUD. Részletek:
  docs/archive/HANDOFF-RESZLETEK-2026-12-29.md.
- Munkavégzés: itt Chuckynál (koordinátor + tervező + kód); grafika: Astra 6.3
  (Levi indítja az ASTRA-PROMPT alapján). Codex Sol / Claude: tartalék.

## Kész
- AGENTS.md (token-optimalizálással), CODEMAP.md (indexszel), HANDOFF rend fent
  a mainen (5941a37), most frissítve.
- Mockupok az eredeti irányban: mockupok/uj/ (Stage 1 side + third-person, főmenü).
- ASSET_CONTRACT.md kész: 22 leltározott modell; fő leletek: lovag 2,3 m →
  1,8 m-re skálázandó; ellenfelek statikusak, rig/animáció nincs; a
  courtyard_environment 212k háromszöges monolit, darabolandó; hiányzó
  modellek: csapdák, mozgó platform, checkpoint/cél, nyílvessző.

## Következő
1. ✅ Astra Stage 1 side pass kész az `art/astra-stage1-side-pass` ágon (20 modell,
   riggelt+animált ellenfelek is); Astra limite elfogyott (Levi, 2026-12-29),
   folytatás nála szünetel. Merge csak Levi szavára.
2. ✅ KÓDOLDAL KÉSZ (2026-12-29, helyben, push még nincs): a teljes #9 lánc —
   segment_builder + stage_layouts (750–1300 m) + encounter_director
   (a kapitány és a nehézségi extrák „pinned") + segment_instancer (a decor az
   ASSET_CONTRACT modelljét tölti, ha van, különben placeholder) +
   segment_streamer (±2 szegmens él, a padlók tartósak). A bekötés a PR #11
   utáni MERGE-ELT main-verziókra újraalkalmazva: game.gd USE_LONG_STAGES
   kapcsoló + streamer-hajtás, stage_generator.gd build_long_stage(),
   a három smoke-teszt CI-lépései — a diff csak a bekötés, az art-ág
   fejlesztései (SideStageOne, WorldScenery, side view) érintetlenek.
   Stage 1 a meglévő SideStageOne úton marad (terepmagasság/szélesség
   ütközne a szegmensadatokkal); a hosszú út a 2–10. pályán éles.
3. Hátravan CSAK: CI-próba a push után, grafika (biome-készletek Astrától —
   a modellek kódváltozás nélkül a helyükre esnek), Levi telefonos próbája.

## Döntés — előre-irány (2026-12-29)
A contract −Z előre iránya az irányadó (Godot-konvenció). Az art-ág régi
knight_model_smoke tesztje +Z-t vár — az a kiugró, beépítéskor a teszet kell
a −Z konvencióhoz igazítani, nem a modelleket forgatni.

## Nyitott
- Régi mockup-pályanevek vs main STAGES-nevek egyeztetése.
- A 4 eredeti referencia-lap fájlként hiányzik a repóból (csak leírás van meg).
- Guest Pass teszt eredménye (tartalék úthoz).

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
