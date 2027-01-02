# HANDOFF — AntiKnight

## Kész

- Ág `codex/liderc-3d`, alap `claude/eloquent-edison-olh2bd` (`99421af`).
- Lidérc: a 3D nézetben gömbölyű izzó mag, hat lángnyelv és szikrák. A mozgás,
  a 0,9 s-os robbanási jelzés, a találat és a kialvás a meglévő állapotból él.
  A 2D nézetben a festett kártya látszik. Az 5., 10. és 14. pálya 3D
  előmelegítése egy effektpéldányt rajzol. Egy lidérc 576 háromszög, 3
  rajzhívás Godot 4.7.2 Mobile alatt. A képpárok a chatben vannak.
- A 3D ugróblokkok hátul és kétoldalt is zártak. A teljes szélességű statikus
  ütköző ugyanott tartja meg a játékost mindkét irányból.
- A kapitányarénák üstje és hordója 3D modellt kapott a meglévő modellkészletből.
  A 2D kép, a felborítás, a gurulás és a kapitányra gyakorolt hatás megmaradt.
- Az előmelegítés csak az aktív nézethez tartozó geometriákat másolja. A
  3D-ben rejtett festett ellenfélkártyák rajzparaméterei nem frissülnek.
  Az 5., 10. és 14. pálya 3D előmelegítése 239→170, 255→173 és 236→170
  geometriai példány. A 17 menükép és a 11 járdadomborzat importja együtt
  15,44 MiB-bal kisebb. A járda 512-es segédtextúráját Mobile alatt képen
  is ellenőriztem a 2. és 14. pályán.
- `looks.tscn` újragenerálva (`tools/collect_looks.gd`).
- Godot 4.7.2 alatt zöld a `foes_smoke` mindkét nézetben, a `captains_smoke`
  az 1–2. pályán, a `side_view_smoke` és a célzott `scene_quality_smoke`.

## Folyamatban / blokkolt

- Az SM-A576B pályabetöltéskori képkockaideje és az új APK teljes mérete
  még mérendő. Asztalon a Mobile előnézet szoftveres Vulkanon fut.
- A kapitányaréna csillárja és karja még festett kártyát használ a 3D-ben.
- A modellkörben korábban bekötött 39 modell, a kapu, a bokor, a fáklya és a
  felvehetők teljes játékbeli vizuális átnézése hátravan.

## Következő

- Levi engedélye után Android-build, majd próba a 2., 5., 10. és 14. pályán.
  Mérendő az első másodpercek képkockaideje, az első lidérc és az APK mérete.
- Másik hátulról átjárható akadálynál a pályaszám és a hely kell. A
  szakadékperem és a felső út külön pályaelem.

## Kiadás és munkaszabály

- Main és Play-kiinduló verzió 0.2.3 (45), következő Play-kód legalább 46.
  Csomag `com.fultechstudios.antiknight`, tesztcsomag `.preview`.
  Push, merge, CI-build és Play csak Levi szavára. PR #19 érintetlen.
- Godot 4.7.2 Mobile. A CI-n a `SCRIPT ERROR` és `ERROR:` akkor is bukás,
  ha a smoke `OK`-t ír. Új shader után futtasd a `collect_looks.gd` eszközt.
- Mentés `user://reverse_platformer_progress.cfg`, visszafelé kompatibilis.
  Tesztből nézetváltás `Player/CameraPivot.set_view()`. A
  `tools/ground_side_props.py` egyszer lefutott, újra ne futtasd.
- Play-csomag `store/play/`, weboldal `web/`, a `.jks` Levinél van.
  Az irány az issue #9 és a `docs/BOVITESI-TERV.md`.
