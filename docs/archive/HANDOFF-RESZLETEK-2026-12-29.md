# HANDOFF — Reverse Platformer állás (2026-12-29)

## Döntött
- A játék neve: **Reverse Platformer** (Levi, 2026-12-29 — a rövid ideig fontolt
  „Reverse Mario" nevet a védjegy-kockázat miatt elvetette).
- Motor: Godot marad (Levi, 2026-12-29 végleges). Nem Filament, nem Unreal, nem Three.js.
- Irány: issue #9 generator rebuild.
- Munkavégzés helye: itt, Chuckynál (koordinátor + tervező).
  Codex (Sol/Astra) és Claude Guest Pass: tartalék út.

## Kész
- Repó-ellenőrzés (main ab0b509): 10 pálya, 5 ellenféltípus, 3 nehézség, 2 nézet,
  touch vezérlés, CI — lásd CODEMAP.md.
- AGENTS.md, CODEMAP.md, ez a HANDOFF.md létrehozva, és Levi szavára („Told és
  induljon", 2026-12-29) felpusholva a mainre: commit 5941a37.
- Mockupok kész (mockupok/ mappa): Stage 1 side nézet, third-person nézet, főmenü.
  Levi jóváhagyására várnak. A mockupok díszletei (érmeszámláló, minimap, LVL-panel,
  célfelirat) NEM meglévő funkciók — külön döntés kell, bekerüljenek-e.

## Asset-állás (2026-12-29)
- A régi asset-bázis (78 fájl, ~57 MB: .blend források, .glb modellek, textúrák,
  renderek) helyben kinyerve: regi-assetek/ mappa — ez az asset-készítés alapja.
- Új mockupok az eredeti irányban kész (mockupok/uj/): Stage 1 side, Stage 1
  third-person, főmenü — szarvas lovag, meleg mészkő, piros-arany zászlók, magyar HUD.
- ASSET_CONTRACT.md kész (2026-12-29): 22 leltározott meglévő modell, Stage 1 side nézethez 11 hiányzó/javítandó tétel rögzítve.

## Sorrend (Levi, 2026-12-29)
1. ✅ AGENTS/CODEMAP/HANDOFF rend felállítása.
2. ✅ Mockupok elkészültek (2026-12-29), Levi jóváhagyására várnak.
3. Párhuzamosan a mockupok alapján: grafika-szál (Astra-szerep) tervez —
   stílustanulmány és Stage 1 asset-lista/kit az ASSET_CONTRACT szerint.
4. Közben Chucky kódolja a többit: a #9 hiányzó darabjai (runtime segment builder,
   Stage 1 hosszú blockout, encounter director, streaming) — contract előbb, beépítés utána.
5. QA: CI + renderképek → Levi telefonos próba.

## Téma és régi koncepcióanyag (2026-12-29 ellenőrizve)
- A téma írásban megvan: FORDITOTT_SUPERMARIO_PROJECT.md 1/5/7/9. pont —
  a játékos a gonosz/antihős, a „jók" (őr, pajzsos lovag, íjász, mágus…) állítják meg,
  a cél a pálya végi végcél/„hercegnő" elérése; erkölcsileg szürke konfliktus opcióval.
- 2D koncepció-mockupok: a `godot/generator-rebuild` ágon
  art/references/stage-mockups-2026-10-01/ — mind a 10 pályához (Várudvar – A belső kapu,
  Királyi Kertek, Sas-szirt, Dermedt Bástya, Vaskohó, Szélmalom-völgy, Katakombák,
  Árnyék-szurduk, Feketeerdő, A Korona Citadellája). FIGYELEM: ezek a pályanevek
  eltérnek a main STAGES-neveitől (Törött híd, Tüskekert…) — egyeztetendő.
  Stílusuk: meleg mészkő, piros-arany zászlók, kék-arany „jó" lovagok, sötét hős vörös köpennyel.
- 3D renderek: lovag-pózok (idle/run/attack/block + cape_run.gif), world-renderek
  (stage 1/2/4/5/6/10), gameplay_courtyard, castle_gate, side panoráma.
- HIÁNY: a side-reference README-ben leírt 4 eredeti referencia-lap (hero sheet,
  castle kit, enemy/weapon sheet, gameplay target) fájlként NINCS a repóban —
  csak a leírásuk/szerepük maradt meg, a chat-csatolmányok nem kerültek fel.

## Régi ágak lelete (2026-12-29, Levi kérésére átnézve)
- Az `art/blender-knight-study` és `art/side-reference-pass-0.1.9` ágakon kész
  asset-bázis van: a hős egy sötét grafitpáncélos, szarvas sisakos lovag (arany
  szegély, bordó sál/köpeny, széles kard, kék-arany pajzs) — renderelt pózokkal
  (idle/run/attack/block) és .blend forrással. Ellenfelek .blend + .glb:
  guard/scout/brute/archer/captain. Környezet .glb: várfal, erődkapu, fák, házak,
  zászló/hordó/barikád/láda, courtyard environment, side panorámaháttér, terep-textúrák.
- Dokuk: docs/ASSET_MANIFEST.md, art/WORLD_ART.md, docs/SIDE_VIEW_REFERENCE_ROADMAP_2026-10-01.md
  — szabálya: először csak a Stage 1 side nézet, telefonon elfogadva; ismert hibák:
  a háttér készebb, mint az előtér, lapos falak, prototípus-propok, világítás-integráció.
- IRÁNY-DÖNTÉS (Levi, 2026-12-29): marad az EREDETI irány — a szarvas sisakos
  sötét lovag a hős (vörös köpeny, grafit páncél, arany szegély), meleg mészkő,
  piros-arany zászlók, kék-arany „jó" lovagok, magyar HUD. A türkiz zsiványos
  mockupok elvetve. Minden új mockup és asset ehhez készül.

## Nyitott kérdések
- Guest Pass teszt eredménye (Levi próbálja az AAN-linket) — a Codex/Claude tartalék úthoz.
- ASSET_CONTRACT.md: a kód-szál első szállítmánya, a grafika előfeltétele.

## Szabály-emlékeztető
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
