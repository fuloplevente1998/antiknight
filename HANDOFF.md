# HANDOFF — Reverse Platformer állás (2026-12-29)

## Döntött
- Név: **Reverse Platformer**. Motor: Godot 4.7.2. Irány: issue #9.
- Stílus: az EREDETI (sötét lovag antihős, meleg mészkő, piros-arany,
  kék-arany „jók", magyar HUD). Előre-irány: −Z (contract); a tesztek ehhez
  igazodnak, nem a modellek fordulnak.

## Kész
- #9 kódlánc mainen: segment builder/layouts (750–1300 m), encounter
  director, instancer, streamer; hosszú út a 2–10. pályán, Stage 1 a
  SideStageOne úton marad. CI zöld volt (8f2a155).
- Cél/zárófal-javítás (Codex-lelet): cél és falak a hosszú pályák valódi
  végére (streamer stage_end_z), regressziós teszttel (7dca525).
- Astra biome-készletek mainen (PR #12, 823799a): 10 pálya modelljei,
  KIT_MATRIX.md.
- **Biome-beépítés kész (2026-12-29, helyben ellenőrizve, pushra vár):**
  - segment_instancer: BIOME_MODELS tábla (pálya + decor-típus → saját
    készletmodell); ahol nincs készletdarab, marad a globális modell
    vagy a placeholder. Fizika és Stage 1 változatlan.
  - Vízesés (10. pálya): a gate_crown helyére a stage10_waterfall
    példányosul, Water felülete közös anyagon UV-görgetést kap
    (0→−1, 2,4 s, a streamer hajtja).
  - enemy.gd: a riggelt ellenfél-GLB-k klipjei bekötve (idle/walk
    mozgás, attack, hit találatra, death halálra — a szabadon engedési
    idő a death klip hossza). A playerhez nem nyúltunk.
  - Helyi tesztsor (Godot 4.7.2, CI-feltételekkel): mind a 9 smoke
    zöld; a segment_runtime_smoke új biome-ellenőrzést kapott
    (2. pálya készlet-decor + 10. pálya vízesés-anyag).

## Következő
1. A biome-beépítés pushja mainre + CI-próba (Levi szavára).
2. Játékbeli preview-képek pályánként, mockup-összevetéssel.
3. Telefonos próba (FPS, érzet) — Levi.
4. A 3 segment-teszt CI-lépései: workflow-fájl webes committal
   (GitHub App nem írhat workflow-t).

## Nyitott / nem bekötött
- Aláírás-középpontok (rotunda, szélmalom, farmház, citadella,
  királyszobrok, trebuchet, sasfészek stb.): a szegmens-decorban nincs
  helyadatuk — szerzői jelenet-elhelyezés kell (WorldScenery/SideStageOne
  mintára), nem instancer-feladat.
- Fal-rátétek (borostyán, rózsa, korlát, lánc, ketrec) és a háttér-
  rétegek (hegyvonulat, ködös fenyves): nincs decor-pozíciójuk.
- Hosszú pályákon a builder szerzői tartalma az első ~60 m; a farok
  padlószinten kész, tartalommal a biome-elhelyezés tölti fel.
- Régi mockup-pályanevek vs STAGES-nevek egyeztetése; 4 referencia-lap
  fájlként hiányzik.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
