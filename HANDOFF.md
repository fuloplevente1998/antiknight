# HANDOFF — Reverse Platformer állás (2026-12-29)

## Döntött
- Név: **Reverse Platformer**. Motor: Godot 4.7.2. Irány: issue #9.
- Stílus: az EREDETI (sötét lovag antihős, meleg mészkő, piros-arany,
  kék-arany „jók", magyar HUD). Előre-irány: −Z (contract).

## Kész
- #9 kódlánc mainen: segment builder/layouts (750–1300 m), encounter
  director, instancer, streamer; hosszú út a 2–10. pályán, Stage 1 a
  SideStageOne úton. Cél/zárófal a valódi pályavégen (7dca525).
- Astra biome-készletek (PR #12) + beépítés (7ecf97e): instancer
  BIOME_MODELS tábla, vízesés UV-görgetéssel, ellenfél-animációk
  (idle/walk/attack/hit/death). Tartalom-szórás (61e4616): a builder
  a 60 m-es ív után pályaseedből tölt, checkpoint-rács 175 m-enként.
- Aláírás-elhelyezés mainen (9b6c0d2): signature_placements.gd —
  2: rotunda + kút, 3: szirt + sas, 6: szélmalom + tanya, 9: őrtorony
  + őrszobor-pár, 10: trebuchet, vízesés (z=791, látható helyen),
  oroszlán- és királyszobor-pár, citadella-homlokzat.
- **Parallax hátterek beépítve (2026-12-29, helyben ellenőrizve,
  pushra vár):** új scripts/parallax_backdrop.gd, a _scenery végén
  épül minden pályára. Side nézetben az 5 réteg (mátrix-faktorok:
  0/7/19/43/112%) YZ-síkokon, render layer 3-on görög a kamerával
  (rétegenként 3 csempe, fposmod-újrabázolással); third-personban a
  3 távoli réteg horizont-kártyaként (layer 2) követi a kamerát a
  3D díszlet mögött. Stage 1 a saját készletét kapja (csempe
  15,644 m), a régi SideBackdrop panoráma a mátrix szerint
  kikapcsolva (a node a fában marad). Teljes tesztsor zöld (9/9);
  új runtime-ellenőrzés: réteg-node-ok + saját textúrák a 2. és
  10. pályán, mindkét nézet rétegein. Bizonyíték:
  preview-jatekbol/stage2-parallax-side.png,
  stage10-parallax-third.png.

## Következő
1. A parallax-beépítés pushja mainre + CI-próba (Levi szavára).
2. Játékbeli preview-képek pályánként, mockup-összevetéssel.
3. Telefonos próba (FPS, érzet) — Levi.
4. A 3 segment-teszt CI-lépései: workflow-fájl webes committal
   (GitHub App nem írhat workflow-t).

## Nyitott / nem bekötött
- stage10_grand_bridge kihagyva: −3,17 m-es pillértalpa valódi
  szurdokátívelést feltételez, a 10. pálya padlója folytonos.
- További aláírás-darabok (4 jégkapu, 5 kohótorony, 7 boltozat,
  8 viadukt) és a fal-rátétek még elhelyezésre várnak.
- Régi mockup-pályanevek vs STAGES-nevek egyeztetése; 4 referencia-lap
  fájlként hiányzik.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
