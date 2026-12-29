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
1. Astra: Stage 1 side vizuális pass (falkit, középtáv, prop-polish, világítás)
   az `art/astra-stage1-side-pass` ágon.
2. Kód-szál: #9 runtime segment builder + Stage 1 hosszú blockout.
3. QA: CI + renderek → Levi telefonos próba.

## Nyitott
- Régi mockup-pályanevek vs main STAGES-nevek egyeztetése.
- A 4 eredeti referencia-lap fájlként hiányzik a repóból (csak leírás van meg).
- Guest Pass teszt eredménye (tartalék úthoz).

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
