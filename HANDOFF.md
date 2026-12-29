# HANDOFF — Reverse Platformer állás (2026-12-29)

## Döntött
- Név: **Reverse Platformer**. Motor: Godot 4.7.2. Irány: issue #9.
- Stílus: az EREDETI (sötét lovag antihős, meleg mészkő, piros-arany,
  kék-arany „jók", magyar HUD). Előre-irány: −Z (contract).

## Kész
- #9 kódlánc mainen: segment builder/layouts (750–1300 m), encounter
  director, instancer, streamer; hosszú út a 2–10. pályán, Stage 1 a
  SideStageOne úton. Cél/zárófal a valódi pályavégen (7dca525).
- Astra biome-készletek mainen (PR #12) + beépítés (7ecf97e):
  instancer BIOME_MODELS tábla, 10. pálya vízesés UV-görgetéssel,
  ellenfél-animációk bekötve (idle/walk/attack/hit/death).
- **Tartalom-szórás kész (2026-12-29, helyben ellenőrizve, pushra vár):**
  a builder a 60 m-es szerzői ív után fix pályaseedből tölt: rés +
  mozgó híd ~90–140 m-enként (a befutó utolsó 40 m szilárd),
  akadálytömbök, ellenfelek a recept archetípusaiból (a kapitány
  sosem szóródik), hazardok a pálya saját fajtáiból, checkpoint-rács
  175 m-enként. A szórás run-seedtől és nehézségtől független, a
  director a szórt poolon is skáláz, a pinned +1/+2 invariáns áll.
  Az instancer most bindolja a checkpoint spawn-pozícióját (eddig
  minden checkpoint a z=16 defaulttal élt). Teljes helyi tesztsor
  zöld (9/9); új runtime-ellenőrzés: minden pálya utolsó harmada is
  tartalmaz ellenfelet, hazardot és decort. Bizonyíték:
  preview-jatekbol/stage2-kozepe-tartalommal.png (z≈285).

## Következő
1. A tartalom-szórás pushja mainre + CI-próba (Levi szavára).
2. Játékbeli preview-képek pályánként, mockup-összevetéssel.
3. Telefonos próba (FPS, érzet) — Levi.
4. A 3 segment-teszt CI-lépései: workflow-fájl webes committal
   (GitHub App nem írhat workflow-t).

## Nyitott / nem bekötött
- Aláírás-középpontok (rotunda, szélmalom, citadella, királyszobrok,
  trebuchet stb.) és fal-rátétek/háttérrétegek: nincs decor-helyadatuk,
  szerzői jelenet-elhelyezés kell (WorldScenery/SideStageOne minta).
- Régi mockup-pályanevek vs STAGES-nevek egyeztetése; 4 referencia-lap
  fájlként hiányzik.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
