# HANDOFF — AntiKnight állás (2026-12-31)

## Döntött
- Név: **AntiKnight**, csomag `com.fultechstudios.antiknight` (teszt: `.preview`).
  Godot 4.7.2. Irány: issue #9, `docs/BOVITESI-TERV.md` (mind a 6 fázis kell).
- Stílus: a 10 mockup. 2D teljesen oldalnézetes; a 3D a 2D képeit süti egyszerű
  felületekre. A 3D-t Claude készíti, a képeket Muse.

## Kiadás
- main: 0.1.13 (kód 40) + weboldal. Munkaág: 0.1.14 (kód 41), mainre Levi szavára.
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
- **MENTÉSEK** lap a főmenüben: automatikus + 3 kézi, csak a telefonon.
- **0.1.11**: 3D mind a 10 pályán a várudvar-mockup felé: apró kőjárda, magas
  ágyásfal, várfal, nagy fák, indák (`side_world_court.gd` `LOOKS` táblázat).
- **0.1.12**: domború kőjárda 3D-ben; Muse látképei az út végén (2–10.),
  kémény, oszlop, fenyők; képhiba-tesztek a build előtt (`scene_quality_smoke`,
  `scene_look_preview`), hibánál nem készül APK.
- **0.1.13**: Muse saját járdái a 3., 5., 7., 8., 9. pályán; omló híd repedései,
  boltívek, terasz alja, 8. pálya címeres zászlaja, elhagyott tárgy eltűnik a
  kamera elől, a mérősáv nem lóg az eredményképernyőre.
- **0.1.14** (munkaág): pályánként 3 küldetés (`missions.gd`), KOVÁCSMŰHELY
  (`upgrades.gd`: kard, páncél, pajzs, ital 3-3 fokozat), VÉGTELEN mód
  (`endless.gd`, külön rekord nehézségenként); szakadékperem földdel, fűvel,
  minden bónusz elérhető, alacsonyabb előtér-fű álló nézetben.
- **11–15. pálya** (munkaág): kikötő, bazár, kristálybánya, láp, hattyúkert:
  képek, kapitányok, küldetések, naplóoldalak, fogások; a következő nehézséget
  továbbra is a 10. pálya nyitja. Álló nézetben pályaszínű a föld.
- Hang, angol nyelv, képminőség, önteszt, nehézségzár.
- Teszt: `android-build.yml`.

## Következő
1. Új ellenfelek beépítése a Muse képeiből (10 közös + 5 pályafüggő, állatok,
   lövedékek; leírás: `docs/muse-ellenfelek/`, `docs/muse-uj-palyak/`).
2. Levi próbája: küldetések nehézsége, kapitányok nehézsége, képességek, napi kihívás,
   ÖNTESZT (5. pálya 2D 26 m: 203 ms akadás volt). A kész 3D-javítás mehet mainre.
3. Levi további képhiba-jelzései.

## Tudni kell
- `tools/ground_side_props.py` egyszer futott le a képeken, újra NE.
- A smoke „OK"-t írhat bukott assert mellett is: a SCRIPT ERROR számít.
- Nézetváltás tesztből: `Player/CameraPivot.set_view()`, nem `set_side_view`.
- Mentés: `user://reverse_platformer_progress.cfg`, kompatibilis marad.

## Hiányzik
- Mért telefonos FPS a végtelen módban.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
