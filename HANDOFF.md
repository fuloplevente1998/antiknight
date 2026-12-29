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
  BIOME_MODELS tábla, vízesés UV-görgetéssel, ellenfél-animációk.
  Tartalom-szórás (61e4616): a builder a 60 m-es ív után pályaseedből
  tölt, checkpoint-rács 175 m-enként.
- Aláírás-elhelyezés mainen (9b6c0d2): signature_placements.gd —
  2: rotunda + kút, 3: szirt + sas, 6: szélmalom + tanya, 9: őrtorony
  + őrszobor-pár, 10: trebuchet, vízesés (z=791), oroszlán- és
  királyszobor-pár, citadella-homlokzat.
- Parallax hátterek mainen (3c6aa9a): parallax_backdrop.gd, 5 side
  réteg (mátrix-faktorok) + 3 horizont-kártya, pályánkénti készlet.
- **Polish-készlet beépítve (2026-12-29, helyben ellenőrizve 9/9,
  pushra vár):** a hosszú pályák padlója pályánkénti ground textúrát
  + normal mapot kapott (segment_instancer GROUND_TEXTURES, mátrix
  szerinti ismétlés 2,5–5 m, world-triplanar UV közös fázissal;
  Stage 1 pavestone marad). rock_v2 a 3/8/9 pályák díszítésében és
  a world_scenery sziklasorában a cliff_rockkal váltakozva.
  barricade_v2 vizuál a barikád/hurdle testeken (szerzői + szórt,
  fizika változatlan) és a Stage 1 CourtyardHurdle-ökön. Szegély-
  elemek (border/grass/rubble pályatípus szerint) 4 m-es kadenciával
  a builder decorjában. Új runtime-ellenőrzés: 2. és 10. pálya
  padlóanyaga. Bizonyíték: preview-jatekbol/stage2-talaj.png,
  stage10-talaj.png.

## Következő
1. A polish-beépítés pushja mainre + CI-próba (Levi szavára).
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
