# HANDOFF — AntiKnight állás (2026-12-31)

## Döntött
- Név: **AntiKnight**, csomag `com.fultechstudios.antiknight` (teszt: `.preview`).
  Godot 4.7.2. Irány: issue #9, `docs/BOVITESI-TERV.md` (mind a 6 fázis kell).
- Stílus: a 10 mockup. 2D teljesen oldalnézetes; a 3D a 2D képeit süti egyszerű
  felületekre. A 3D-t Claude készíti, a képeket Muse.

## Kiadás
- main: 0.1.6 (kód 33) + weboldal, CI zöld. Munkaág: 0.1.9 (kód 36).
- Weboldal ÉLES: https://fuloplevente1998.github.io/antiknight/ (`web/`,
  `pages.yml`). Play-megjelenéskor a gomb linkre cserélendő (`web/index.html`).
- Play-csomag: `store/play/`. Aláíró titkok a GitHubon, a `.jks` Levinél.

## Kész (ág: claude/eloquent-edison-olh2bd)
- 10 kevert pálya 2D-ben és 3D-ben, nehézség = hossz + ellenfél + akadály.
- 1–2. fázis: csillagok, összesítő, mentés; felső út, kamera a hős szintjén.
- **3. fázis**: felső út mind a 10 pályán; arany liliom (3/4/5), naplóoldal,
  napló a főmenüben, új köpeny 10 és 20 liliomnál.
- **4. fázis**: pályánkénti fogások (2–10.), nézetváltás-titkok (2, Nehézen 3),
  „TITKOK” sor az összesítőn; a repedés mögött bejárható kamra.
- **5. fázis**: kapitány minden pálya végén (1/2/3 szakasz), zárt kapu;
  dupla ugrás (3. után), vágta (5.), pajzstörés (7.), hozzájuk titkos utak.
  A ★3 időcél +12/16/20 mp a kapitány miatt. Az önteszt a kapitányt is méri.
- **6. fázis**: napi kihívás (`daily.gd`: a dátumból pálya + mag, jelvény,
  sorozat), pontszám (`score.gd`: ütéssor ×1–×5). Napi mód nem ad csillagot.
- Levi 135–137.: emelkedő mögött nincs rejtett szakadék; két kis HUD-gomb,
  szünetlap (`pause_panel.gd`); új álló nézet; 2D felső szint és 3D
  illesztések (boltíves terasz, szakadékperem) szebbek.
- 0.1.9 után (APK-ban még nincs): szebb titkos termek, angol „s” a csizmánál,
  egyenletes segítő-kiosztás (`pickup.gd`; néha egy hiányzott).
- Hang, angol nyelv, képminőség-fokozatok, önteszt, nehézségzár.
- Teszt: CI-lista (`android-build.yml`).

## Következő
1. Levi próbája (0.1.9 Teszt): kapitányok nehézsége, képességek, napi kihívás,
   ÖNTESZT (5. pálya 2D 26 m: 203 ms akadás volt). Main csak szóra.
2. Bolti képek újra (a HUD megváltozott).
3. Később: mentés a telefonra dátummal és idővel (Levi kérése).
4. 1. pálya első 100 m a mockup szintjén; táj a pályán kívül.
5. Képhibák: 3. pálya köd a gödörben, 9. fényfolt, 10. ovális folt.

## Tudni kell
- `tools/ground_side_props.py` egyszer futott le a képeken, újra NE.
- A smoke „OK"-t írhat bukott assert mellett is: a SCRIPT ERROR számít.
- Nézetváltás tesztből: `Player/CameraPivot.set_view()`, nem `set_side_view`.
- Main-be olvasztáskor `store/play/README.md` ütközhet: a munkaágé a jó.
- Mentés: `user://reverse_platformer_progress.cfg`, kompatibilis marad.

## Hiányzik
- Mért telefonos FPS; pályánkénti ellenféltípusok; angol bolti képek.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
