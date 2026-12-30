# HANDOFF — AntiKnight állás (2026-12-30)

## Döntött
- Név: **AntiKnight**, csomag `com.fultechstudios.antiknight` (teszt: `.preview`).
  Godot 4.7.2. Irány: issue #9, `docs/BOVITESI-TERV.md` (mind a 6 fázis kell).
- Stílus: a 10 mockup. 2D teljesen oldalnézetes; a 3D a 2D képeit süti egyszerű
  felületekre. A 3D-t Claude készíti, a képeket Muse.

## Kiadás
- main: 0.1.6 (kód 33) + weboldal, CI zöld. Munkaág: 0.1.7 (kód 34).
- Weboldal ÉLES: https://fuloplevente1998.github.io/antiknight/ (`web/`,
  `pages.yml`). Play-megjelenéskor a gomb linkre cserélendő (`web/index.html`).
- Play-csomag: `store/play/`. Aláíró titkok a GitHubon, a `.jks` Levinél.

## Kész (ág: claude/eloquent-edison-olh2bd)
- 10 kevert pálya 2D-ben és 3D-ben, nehézség = hossz + ellenfél + akadály.
- Bővítés 1. fázis: csillagok, összesítő, mentés.
- 2. fázis: felső út, kamera a hős szintjén.
- **3. fázis**: felső út mind a 10 pályán; arany liliom (3/4/5), naplóoldal,
  napló a főmenüben, új köpeny 10 és 20 liliomnál.
- **4. fázis**: pályánkénti fogások (2–10.), nézetváltás-titkok (2, Nehézen 3),
  „TITKOK” sor az összesítőn. A jutalom a falból kilebeg, bejárható kamra nincs.
- Hang, angol nyelv, képminőség-fokozatok, önteszt, nehézségzár.
- Teszt helyben: 18 smoke, `side_worlds`, `secrets`, `gimmicks` — ld. CI-lista.

## Következő
1. Levi próbája (0.1.7 Teszt): fogások és titkok mindkét nézetben, ÖNTESZT, liliom,
   napló, felső út NEHÉZ-en, hangok, álló mód. Utána munkaág → main (szóra).
2. 5. fázis (képességek, kapitány-fázisok): a kapitányok zipje kell, két 10 MB
   alatti darabban. 6. fázis: kombó/pontszám, napi kihívás.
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
Push/merge/Play csak Levi szavára. Feltöltés előtt mindig friss `main`-ből
indulj. Jelentés: kész/folyamatban/hibás külön.
