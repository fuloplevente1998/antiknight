# HANDOFF — AntiKnight állás (2026-12-31)

## Döntött
- Név: **AntiKnight**, csomag `com.fultechstudios.antiknight` (teszt: `.preview`).
  Godot 4.7.2. Irány: issue #9, `docs/BOVITESI-TERV.md` (mind a 6 fázis kell).
- Stílus: a 10 mockup. 2D teljesen oldalnézetes; a 3D a 2D képeit süti egyszerű
  felületekre. A 3D-t Claude készíti, a képeket Muse.

## Kiadás
- main: **0.2 (kód 42)**, Levi engedte; a Play Console-ba Levi tölti fel.
- Munkaág: **0.2.2 (kód 44)**, ezt teszi Levi a Console-ba. 0.2.1 óta 60 FPS
  (Levi mérte). Új: betöltési takaró (`stage_door.gd`), előre fordított
  shaderek (`tools/collect_looks.gd` → `looks.tscn`; új anyag után újra futtatni),
  veszteséges képek 0.8-on. Main csak Levi szavára.
- Weboldal ÉLES: https://fuloplevente1998.github.io/antiknight/ (`web/`,
  `pages.yml`). Play-megjelenéskor a gomb linkre cserélendő (`web/index.html`).
- Play-csomag: `store/play/`. Aláíró titkok a GitHubon, a `.jks` Levinél.

## Kész (ág: claude/eloquent-edison-olh2bd)
- 15 kevert pálya 2D-ben és 3D-ben (11–15: kikötő, bazár, kristálybánya, láp,
  felhővár); nehézség = hossz + ellenfél + akadály. A következő nehézséget a
  10. pálya nyitja.
- Bővítési terv 1–6. fázis: csillagok, felső út, liliomok, napló, fogások,
  titkok, kapitányok, képességek, napi kihívás, pontszám, 3 kézi mentés.
- **0.1.14**: küldetések (`missions.gd`), KOVÁCSMŰHELY (`upgrades.gd`), VÉGTELEN
  mód (`endless.gd`), szakadékperem földdel, álló nézet javítva.
- **19 új ellenfél** Muse képeiből (`painted_foe.gd` `KINDS`, kártya:
  `foe_card.gd`, lövedék: `foe_shot.gd`, belépő: `foes.gd`); kiosztás:
  `side_worlds.gd` `foes`/`extra`. Képimport: `tools/import_muse_foes.py`.
- **3D látvány-kör**: hajladozó rét (`side_world_meadow.gd`; gyenge képfokozaton
  kikapcsol), moha, domborulat és távoli levegő a festett shaderekben, akadályok
  lekerekített talpa árnyékkal, kövekkel, fűvel (`side_world_scene3d.gd` `block()`).
- **Vándorló nap** a 8 napos pályán: 3D `side_world_light.gd`, 2D
  `side_daylight.gd`; teszt `daylight_smoke`.
- Képhiba-tesztek a build előtt; hibánál nem készül APK (`android-build.yml`).

## Következő
1. Levi próbája: kapitányok, küldetések nehézsége, ÖNTESZT (5. pálya 2D 26 m:
   203 ms akadás volt).
2. Levi további képhiba-jelzései.

## Tudni kell
- `tools/ground_side_props.py` egyszer futott le a képeken, újra NE.
- A smoke „OK"-t írhat bukott assert mellett is: a SCRIPT ERROR számít.
- Nézetváltás tesztből: `Player/CameraPivot.set_view()`, nem `set_side_view`.
- Mentés: `user://reverse_platformer_progress.cfg`, kompatibilis marad.

## Hiányzik
- Mért telefonos FPS a végtelen módban és az új 3D látvánnyal.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
