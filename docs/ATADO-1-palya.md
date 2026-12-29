# Átadó: Reverse Platformer, 1. pálya újraépítése

Repó: `fuloplevente1998/reverse-supermario`.

## Feladat
Az 1. pálya **első 100 m-e** (z = −15…85) legyen mockup-minőségű 2D oldalnézetben (igazi platformer) és 3D third-personben, **egy közös 3D assetkészlettel**; külön csak a parallax hátterek és a HUD. A megmaradó rész: motor (Godot 4.7.2, Mobile), irányítás, ellenfelek, mentés (`user://reverse_platformer_progress.cfg` kompatibilis marad), tesztek, APK-folyamat. A többi 9 pálya csak Levi jóváhagyása után. Push, merge, Play csak Levi szavára.

## Állapot (kódból olvasva)
- Levi telefonos visszajelzése (2026-12-29): a látvány gyenge, 3D-ben csak az eleje (kb. 30–40 m) van kész.
- Az 1. pálya nem a #9-es hosszú rendszert használja, hanem a kézi `side_stage_one.gd` pályát (z = −15…225). A HANDOFF „hosszú pályák” állítása csak a 2–10. pályára vonatkozik.
- `side_sample_art.gd` csak z = −15…10 között díszít, és csak oldalnézetre (layer 4).
- 3D-ben a Blender várudvar (`stage_generator.gd`, `_scenery`) csak a régi, rövid pályát fedi le.
- Utolsó main CI zöld volt (`748656a`); ez működést igazol, látványt nem.
- Telefonos képen: zajos barna talajtextúra, olvashatatlan fehér pályacím, „• C” billentyűjel a gombon, ismétlődő fák és bokrok.

## Mockupok
A mainen: `art/references/stage-mockups-2026-10-01/` (stage01–10 + README).

## Lépések
1. 100 m-es pályaterv, amely mindkét nézetben játszható (ugrások oldalról, folyosó 3D-ben).
2. Talaj, HUD-olvashatóság, „• C” javítása a meglévő elemekkel.
3. Modulos lerakó az új teraszelemekhez (a terep ma kódból épül).
4. A 3D modelleket **ez a munkamenet készíti** (Levi döntése), Blender-scripttel (`tools/blender/`), `_v2` néven, a `docs/3D-LISTA-1-palya.md` szerint. Először 8 próbaelem (1–5., 16., 19., 26.), képekkel Levinek; a többi csak jóváhagyás után.
5. Képek mindkét nézetből Levinek, jóváhagyás, utána APK.

## Csapdák az assetek bekötésénél (ellenőrizve)
- `enemy.gd` 1. pályán először `_install_sample_guard()`-ot hív, ezért az új `enemy_guard` magától nem jelenik meg.
- `_install_blender_visual()` eltolás nélkül teszi be a GLB-t; a mintaőr −0,96 m-t kap. Talppontos modellhez eltolás kell.
- A kód `atan2(x, z)`-vel a helyi +Z-t fordítja a mozgás felé, az asset-szerződés és `tests/knight_model_smoke.gd` −Z előrét ír. Egy próba-őrrel tisztázandó.
- A betöltő a `MODEL_NAMES` neveit keresi, a `_v2` fájlokat be kell kötni.
- A grafikus segéd becslése: a 49–62 és 73–86 m-es lejtő nem jön ki a 4 m-es rámpamodulból (nem ellenőrizve).

## Döntések (Levi)
- A 3D modellek itt készülnek, nem Chuckynál. Chucky legfeljebb 2D képet ad (parallax, HUD).
- Az új modellek `_v2` néven jönnek.
- A hős pajzsa marad, akkor is, ha a mockupon nem látszik.
