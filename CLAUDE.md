# CLAUDE.md — Reverse Platformer (Claude Code)

Ez a fájl minden munkamenet elején betöltődik. Vékony térkép: a részletek az
AGENTS.md-ben és a CODEMAP-ban vannak, azokat olvasd célzottan, ne egészben.

## Induló olvasás (sorrend, ≤10 KB)
1. `AGENTS.md` — munkaszabályok (ez nyer ütközéskor).
2. `HANDOFF.md` — aktuális állás, következő lépés.
3. `CODEMAP.md` — csak a feladathoz tartozó szakasz.

## Modellbeosztás (Levi rendje)
- Munka: **Sonnet 5.6** (kód, beépítés, teszt).
- Grafika és mockup: **Opus 5.6 subagent** (`.claude/agents/grafikus.md`).
- Felderítés: Haiku subagent (`.claude/agents/felderito.md`) — csak összegzést ad vissza.

## Token-fegyelem
- Előbb grep, aztán célzott olvasás (offset/limit). Nagy fájlt egészben csak okkal.
- Bináris (.blend/.glb/kép/zip/apk) sosem kerül kontextusba — a settings.json tiltja is.
- Hosszú logból csak a lényeg: tesztösszegzés, hibás sorok. Nyers kimenetet ne idézz hosszan.
- Nagy átkutatás = felderítő subagent; a fő szál csak az összegzést kapja.
- Kör végén: HANDOFF frissítés + `/jelentes`. Feladatváltáskor `/clear`.

## Kimeneti forma
- Magyarul, röviden, tételesen: Kész / Folyamatban / Hibás-blokkolt / Következő / Levi döntése kell.
- Késznek csak ellenőrzött eredményt jelents (teszt/CI/render), bemondást nem.

## Compact instructions
Tömörítéskor őrizd meg: a módosított fájlok listáját, a teszteredményeket, a nyitott
döntéseket és a következő lépést. A nyers logokat és a már lezárt körök részleteit dobd el.

## Átadás
A projekt átadási briefje (céljáték a 10 mockup alapján, motor-döntés, első feladatok):
`docs/CLAUDE-BRIEF.md` — csak akkor olvasd, ha az átadási/motor-feladat a téma.
