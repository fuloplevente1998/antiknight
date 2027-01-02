# HANDOFF — AntiKnight állás (2026-12-31)

## Folyamatban
- Ág: `size/paving-form-512` (nincs a mainen) — a paving_form textúrák 512-es méretkorlátja, 11 importfájlban. Szemre ellenőrizendő: 3. és 14. pálya.
- Ugyanaz az ág: parallax mid/near rétegek 1280-as méretkorlátja, 90 importfájlban (15 pálya × mid_a/b/c + near_a/b/c). Szemre ellenőrizendő: parallaxos pálya, pl. a 3.
- Ugyanaz az ág: menü-képek (menu_key day/dusk) és a courtyard panoráma 1600-as méretkorlátja, 3 importfájlban.

## Folyamatban: 3D-modellek a 3D nézetben (munkaág, mainen NINCS)
- Kész: 39 modell `assets/figures/` (csere: `python3 -I tools/import_figures.py assets/figures <név>.glb`), `scripts/figure.gd`, `assets/materials/figure*.gdshader*`; bekötve: `painted_foe.gd`, `captain.gd`, `pickup.gd`, `gimmick.gd` (kapu, bokor), `gimmicks.gd` (fáklya), `warm_up.gd`. 2D-ben a képek maradnak.
- Helyben zöld: `foes_smoke` side=0/1, `captains_smoke` (1. pálya), `world_art_smoke`.
- Hátravan: a modellek átnézése játékbeli képeken, a gyengébbek javítása; kapu/bokor/fáklya/tárgyak képen; `tools/collect_looks.gd` (looks.tscn, új shaderek); méret: importálva kb. +27 MB tömörítés előtt; CODEMAP.
- Lidérc (wisp) 3D-ben: modell helyett effekt (izzó mag, lángnyelvek, szikrák); 2D-ben marad a kép. Levi kérte.
- Következő Play-feltöltés verziókódja legalább 45.

## Döntött
- Név: **AntiKnight**, csomag `com.fultechstudios.antiknight` (teszt: `.preview`).
  Godot 4.7.2. Irány: issue #9, `docs/BOVITESI-TERV.md` (mind a 6 fázis kell).
- Stílus: a 10 mockup. 2D teljesen oldalnézetes; a 3D a 2D képeit süti egyszerű
  felületekre. A 3D-t Claude készíti, a képeket Muse.

## Kiadás
- main: **0.2 (kód 42)**, Levi engedte; a Play Console-ba Levi tölti fel.
- main: **0.2.3 (kód 45)**, 3D-modellek a 3D nézetben; Levi teszi a Console-ba. Következő kód: 46. 0.2.1 óta 60 FPS
  (Levi mérte). Új: betöltési takaró (`stage_door.gd`), előre fordított
  shaderek (`tools/collect_looks.gd` → `looks.tscn`; új anyag után újra futtatni),
  veszteséges képek 0.8-on (a CI régi importját `import_stamp.sh` dobja el),
  3D szakadékperem (`_ledge`, `_rims`), 2D kamera: a fő út mindig látszik
  (`KEEP`). Main csak Levi szavára.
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
- **3D látvány-kör**: hajladozó rét (`side_world_meadow.gd`), moha, domborulat és távoli levegő a festett shaderekben, akadályok
  lekerekített talpa árnyékkal, kövekkel, fűvel (`side_world_scene3d.gd` `block()`).
- **Vándorló nap** a 8 napos pályán: 3D `side_world_light.gd`, 2D
  `side_daylight.gd`; teszt `daylight_smoke`.
- Képhiba-tesztek a build előtt; hibánál nem készül APK (`android-build.yml`).

## Következő
1. Levi próbája a 0.2.2-vel: ÖNTESZT, akadások; a 3. pálya közepén jelzett
   lagg oka nincs igazolva (szkriptidő és rajzhívás ott nem ugrik ki).
2. KÉSŐBB, nagy munka (Levi kérte): a 3D-ben az új ellenfelek, kapitányok és
   felvehetők csak kivágott képek → valódi 3D forma kell.

## Tudni kell
- `tools/ground_side_props.py` egyszer futott le a képeken, újra NE.
- A smoke „OK"-t írhat bukott assert mellett is: a SCRIPT ERROR számít.
- Nézetváltás tesztből: `Player/CameraPivot.set_view()`, nem `set_side_view`.
- Mentés: `user://reverse_platformer_progress.cfg`, kompatibilis marad.

## Hiányzik
- Mért telefonos FPS a végtelen módban.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
