# HANDOFF — AntiKnight állás (2026-12-31)

## Döntött
- Név: **AntiKnight**, csomag `com.fultechstudios.antiknight` (teszt: `.preview`).
  Godot 4.7.2. Irány: issue #9, `docs/BOVITESI-TERV.md` (mind a 6 fázis kell).
- Stílus: a 10 mockup. 2D teljesen oldalnézetes; a 3D a 2D képeit süti egyszerű
  felületekre. A 3D-t Claude készíti, a képeket Muse.

## Kiadás
- main: 0.1.12 (kód 39) + weboldal. A munkaág ugyanez.
- Weboldal ÉLES: https://fuloplevente1998.github.io/antiknight/ (`web/`,
  `pages.yml`). Play-megjelenéskor a gomb linkre cserélendő (`web/index.html`).
- Play-csomag: `store/play/`. Aláíró titkok a GitHubon, a `.jks` Levinél.

## Kész (ág: claude/eloquent-edison-olh2bd)
- 10 kevert pálya 2D-ben és 3D-ben, nehézség = hossz + ellenfél + akadály.
- 1–2. fázis: csillagok, összesítő; felső út, kamera a hős szintjén.
- **3. fázis**: felső út mind a 10 pályán; arany liliom (3/4/5), naplóoldal,
  napló a főmenüben, új köpeny 10 és 20 liliomnál.
- **4. fázis**: pályánkénti fogások (2–10.), nézetváltás-titkok (2, Nehézen 3),
  „TITKOK” sor az összesítőn; a repedés mögött bejárható kamra.
- **5. fázis**: kapitány minden pálya végén (1/2/3 szakasz), zárt kapu;
  dupla ugrás (3. után), vágta (5.), pajzstörés (7.), hozzájuk titkos utak.
- **6. fázis**: napi kihívás (`daily.gd`: dátum → pálya, jelvény,
  sorozat), pontszám (`score.gd`: ütéssor ×1–×5).
- Két kis HUD-gomb, szünetlap (`pause_panel.gd`), álló nézet.
- **0.1.10**: szebb titkos termek, angol „s” a csizmánál,
  egyenletes segítő-kiosztás (`pickup.gd`); **MENTÉSEK** lap a főmenüben:
  automatikus + 3 kézi mentés dátummal, idővel, csak a telefonon.
- **0.1.11**: 3D mind a 10 pályán a várudvar-mockup felé: apró kőjárda, magas
  ágyásfal, várfal, nagy fák, indák (`side_world_court.gd` `LOOKS` táblázat);
  2D: szakadékszél, 3. pálya sziklái, 10. pálya ciprusai, egyenes felső út.
- **0.1.12**: domború kőjárda 3D-ben; Muse látképei az út végén (2–10.),
  kémény, oszlop, fenyők; képhiba-tesztek a build előtt (`scene_quality_smoke`,
  `scene_look_preview`), hibánál nem készül APK.
- Hang, angol nyelv, képminőség, önteszt, nehézségzár.
- Teszt: `android-build.yml`.

## Következő
1. Levi próbája (0.1.12 Teszt): kapitányok nehézsége, képességek, napi kihívás,
   ÖNTESZT (5. pálya 2D 26 m: 203 ms akadás volt). A kész 3D-javítás mehet mainre.
2. Bolti/web képek kész (hu+en).
3. Muse új járdaképei (a mostani 5 csíkos, nem került be), utána beépítés
   pályánként (`flagstones()`).
4. Képhibák: 5./7. plafonél, 8./9. kamera néha a talajba néz.

## Tudni kell
- `tools/ground_side_props.py` egyszer futott le a képeken, újra NE.
- A smoke „OK"-t írhat bukott assert mellett is: a SCRIPT ERROR számít.
- Nézetváltás tesztből: `Player/CameraPivot.set_view()`, nem `set_side_view`.
- Mentés: `user://reverse_platformer_progress.cfg`, kompatibilis marad.

## Hiányzik
- Mért telefonos FPS; pályánkénti ellenféltípusok.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
