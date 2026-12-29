# HANDOFF — Reverse Platformer állás (2026-12-29)

## Döntött
- Motor: Godot marad (Levi, 2026-12-29 végleges). Nem Filament, nem Unreal, nem Three.js.
- Irány: issue #9 generator rebuild.
- Munkavégzés helye: itt, Chuckynál (koordinátor + tervező).
  Codex (Sol/Astra) és Claude Guest Pass: tartalék út.

## Kész
- Repó-ellenőrzés (main ab0b509): 10 pálya, 5 ellenféltípus, 3 nehézség, 2 nézet,
  touch vezérlés, CI — lásd CODEMAP.md.
- AGENTS.md, CODEMAP.md, ez a HANDOFF.md létrehozva a helyi munkapéldányban
  (~/workspace/reverse-supermario). Push NEM történt — Levi szavára megy fel.

## Sorrend (Levi, 2026-12-29)
1. ✅ AGENTS/CODEMAP/HANDOFF rend felállítása.
2. ⏭ Mockupok — Chucky: Stage 1 nyitójelenet mindkét nézetben (side + third-person),
   főmenü/HUD vázlat. Levi jóváhagyására.
3. Párhuzamosan a mockupok alapján: grafika-szál (Astra-szerep) tervez —
   stílustanulmány és Stage 1 asset-lista/kit az ASSET_CONTRACT szerint.
4. Közben Chucky kódolja a többit: a #9 hiányzó darabjai (runtime segment builder,
   Stage 1 hosszú blockout, encounter director, streaming) — contract előbb, beépítés utána.
5. QA: CI + renderképek → Levi telefonos próba.

## Nyitott kérdések
- Guest Pass teszt eredménye (Levi próbálja az AAN-linket) — a Codex/Claude tartalék úthoz.
- ASSET_CONTRACT.md: a kód-szál első szállítmánya, a grafika előfeltétele.

## Szabály-emlékeztető
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
