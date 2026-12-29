# AGENTS.md — Reverse Platformer munkaszabályok

Minden munkamenet ezzel indul: AGENTS.md → CODEMAP.md (csak a feladathoz tartozó
szakasz) → HANDOFF.md → utána a konkrét fájlok. Ne olvass végig nagy fájlokat,
ha a CODEMAP célzottan odavisz.

## Projekt
- Fordított SuperMario (munkacím): eredeti, Nintendo-mentes 3D platform-akció, Android.
- A játékos az antihős; ellenfelei a „jók". Két nézet: side view + third-person.
- Motor: Godot 4.7.2 stable, GDScript, Mobile renderer. Nem Unreal, nem Three.js.
- Irány: issue #9 — Godot generator rebuild (10 biome, 700–1300 m pályák,
  3 nehézségi profil, seedelt generátor, segment streaming).

## Szerepek
- Levi: tulajdonos. Döntés, jóváhagyás, telefonos próba. Push/merge/Play csak a szavára.
- Chucky: koordinátor + tervező (koncepció, mockupok, asset-lista, QA).
- Kód-szál: csak kód (scripts/, tests/, generátor-scene-ek, ASSET_CONTRACT.md).
- Grafika-szál: csak assetek (assets/, art/), .blend + .glb párokban.
  Játék-.tscn-t nem módosít, a beépítés a kód-szál dolga.

## Kemény szabályok
- Nintendo-név, -karakter, -asset, -zene tilos. Minden eredeti.
- A másik szál fájljait ne írd át; hibát a HANDOFF.md-be jegyezz fel.
- Késznek csak ellenőrzött eredményt jelents: CI/teszt/render, nem bemondás.
- Minden munkakör végén frissítsd a HANDOFF.md-t (kész / következő / blokkolt).
  Limit vagy munkamenet-váltás esetén a HANDOFF az átadás alapja.
- Mentésformátum (user://reverse_platformer_progress.cfg) visszafelé kompatibilis maradjon.
- Jelentés magyarul, röviden: Kész / Folyamatban / Hibás-blokkolt / Következő /
  Levi döntése kell.

## Build és teszt
- Helyi Godot-futtatás nem feltétel; a mérvadó a GitHub CI
  (.github/workflows/android-build.yml): Android Debug APK export (Godot 4.7.2),
  headless smoke, tests/stage_smoke.gd (30 pálya/nehézség kombináció).
- Új mechanikához smoke-teszt is jár a tests/stage_smoke.gd mintájára.
