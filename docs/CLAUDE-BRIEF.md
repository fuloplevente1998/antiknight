# Átadási brief — Reverse Platformer (Claude részére)

Tulajdonos: Fülöp Levente (Levi). Kommunikáció: magyarul, röviden, pontosan.
A munka rendje: `CLAUDE.md` + `.claude/` környezet (Sonnet 5.6 munka, Opus 5.6 grafika-subagent).

## Milyen játékot akarunk — a 10 mockup a specifikáció
Forrás: `art/references/stage-mockups-2026-10-01/` (stage01–stage10) + a hős-referencia.
- **2D (side) és 3D (third-person) nézetben is játszható** 3D platform-akció, váltható kamerával.
- Fordított felállás: a játékos az antihős — szarvas sisakos, sötét grafitpáncélos lovag
  (arany szegély, bordó sál/köpeny, széles kard, kék-arany pajzs); az ellenfelek a „jók"
  (kék-arany lovagok: őr, felderítő, nyers erő, íjász, kapitány).
- 10 biome-pálya, hosszúak (750–1300 m): 1 Várudvar, 2 Királyi Kertek, 3 Sas-szirt,
  4 Dermedt Bástya, 5 Vaskohó, 6 Szélmalom-völgy, 7 Katakombák, 8 Árnyék-szurduk,
  9 Feketeerdő, 10 A Korona Citadellája.
- Hangulat: meleg mészkő, piros-arany liliomos zászlók, festett parallax-hátterek,
  a RENDER-12 mérce szerinti anyagok/fények (`docs/RENDER-12.md`, jelöltek: `docs/RENDER-JELOLTEK.md`).
- Nintendo-elem (név, karakter, asset, zene) tilos — minden eredeti.

## Jelenlegi állapot (2026-12-29, main)
Godot 4.7.2 (Mobile renderer, GDScript). Kész és CI-zöld: a #9 generator-rendszer
(segment builder/layouts/director/instancer/streamer), 10 hosszú pálya szerzői + szórt
tartalommal, biome-készletek beépítve, aláírás-elemek, ötrétegű parallax mindkét nézetben,
talaj-textúrák/rock_v2/barricade_v2/szegélyek, gameplay-kit (csapdák, mozgó platform,
checkpoint-zászló, cél-elem), pályaszegély-szoknya + oldaldísz, FX- és menükészlet
asset-oldalon (bekötésük részben hátra), RENDER-12 olcsó köre. A részletes állás: `HANDOFF.md`.

## A nyitott motor-kérdés — Levi döntése lesz
- **A út: Godotban folytatni** — a kész, tesztelt játék él; a munka tartalomra és próbára megy.
- **B út: natív újraírás Filamenttel** (mint Levi Crusoe-játékánál, ahol a Filament bevált) —
  a 12 render-pontból több natív, de a játéklogika nulláról épül; az assetek (glTF) átvihetők.
Levi a Filament felé hajlik. A Claude első értékelési feladata: a két út tételes összevetése
(kész állás vs. nyereség, agent-órában és telefonos QA-terhelésben), javaslattal — a döntés Levié.

## Első kézzelfogható lépés
A jelenlegi Godot-állásból APK Levi telefonos próbájára (mind a 10 pálya, a Codex/Astra-munkákkal),
hogy a motor-kérdés valós játékélmény alapján dőljön el.
