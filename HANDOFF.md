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
- Tartalom-szórás mainen: a builder a 60 m-es szerzői ív után fix
  pályaseedből tölt (rés + mozgó híd, akadályok, ellenfelek,
  hazardok, 175 m-es checkpoint-rács); a director a szórt poolon
  is skáláz, a pinned +1/+2 invariáns áll.
- **Aláírás-elhelyezés kész (2026-12-29, helyben ellenőrizve,
  pushra vár):** új scripts/signature_placements.gd réteg a
  build_long_stage-ból hívva — 2: rotunda + kút, 3: szirt + sas,
  6: szélmalom + tanya, 9: őrtorony + őrszobor-pár, 10: trebuchet,
  vízesés, oroszlán-pár, királyszobor-pár, citadella-homlokzat.
  Horgonyok a hossz 1/3–2/3 pontjain és a végjátékban, rés- és
  checkpoint-mentesre tolva, a sáv mellett, ütköző nélkül. A
  vízesés lekerült a gate_crown helyről (z=43, a kapu mögött
  láthatatlan volt): most a 10. pálya 2/3 pontján áll (z=791, sáv
  mellett, a játékos felé), a görgetett Water anyag maradt, az
  instancer crown-ága megszűnt (make_waterfall() statikus API).
  Teljes tesztsor zöld (9/9); új runtime-ellenőrzés: aláírás-
  node-ok a jelenetben, vízesés pontosan egyszer, látható helyen.
  Bizonyíték: preview-jatekbol/stage10-kiralyszobor.png,
  stage10-vizeses-uj.png, stage6-szelmalom.png.

## Következő
1. Az aláírás-elhelyezés pushja mainre + CI-próba (Levi szavára).
2. Játékbeli preview-képek pályánként, mockup-összevetéssel.
3. Telefonos próba (FPS, érzet) — Levi.
4. A 3 segment-teszt CI-lépései: workflow-fájl webes committal
   (GitHub App nem írhat workflow-t).

## Nyitott / nem bekötött
- stage10_grand_bridge kihagyva: −3,17 m-es pillértalpa valódi
  szurdokátívelést feltételez, a 10. pálya padlója folytonos.
- További aláírás-darabok (4 jégkapu, 5 kohótorony, 7 boltozat,
  8 viadukt) és a fal-rátétek/háttérrétegek még elhelyezésre
  várnak, ugyanebben a rétegben.
- Régi mockup-pályanevek vs STAGES-nevek egyeztetése; 4 referencia-lap
  fájlként hiányzik.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
