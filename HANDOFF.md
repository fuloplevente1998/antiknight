# HANDOFF — Reverse Platformer állás (2026-12-29)

## Döntött
- Név: **Reverse Platformer**. Motor: Godot 4.7.2. Irány: issue #9.
- Stílus: az EREDETI (sötét lovag antihős, meleg mészkő, piros-arany,
  kék-arany „jók", magyar HUD). Előre-irány: −Z (contract).

## Kész
- #9 kódlánc mainen: segment builder/layouts (750–1300 m), encounter
  director, instancer, streamer; hosszú út a 2–10. pályán, Stage 1 a
  SideStageOne úton. Cél/zárófal a valódi pályavégen (7dca525).
- Astra-készletek beépítve mainen: biome-kit (7ecf97e) + tartalom-
  szórás (61e4616), aláírás-elemek (9b6c0d2), parallax (3c6aa9a).
- Polish-készlet mainen (dd9ff24): talaj-textúra + normal map
  pályánként, rock_v2, barricade_v2, szegélyek.
- **Render-12 kör (2026-12-29, helyben 9/9 zöld, pushra vár):**
  ACES tonemap + visszafogott glow (game.gd `_setup_environment`,
  egy Environment minden pályára), lágy árnyék (shadow_blur 1,6,
  atlasz/hatótáv változatlan), biome-roughness a talajon (jég 0,35,
  márvány 0,45 — GROUND_ROUGHNESS), víz-fake ég-tükröző PBR
  specularral (vízesés, szökőkút, vizesárok). Térfogati köd
  kapcsolható (`VOLUMETRIC_FOG`), alapból KI. SSAO/SSS Mobile-ban
  nincs, AO a kit-GLB-kben sincs, kausztika kihagyva (a lily pond
  nincs elhelyezve). Részletek: `docs/RENDER-12.md`. Bizonyíték:
  preview-jatekbol/stage2-render12.png, stage10-render12.png.

## Következő
1. A render-12 kör pushja mainre + CI-próba (Levi szavára).
2. Játékbeli preview-képek pályánként, mockup-összevetéssel.
3. Telefonos próba (FPS, érzet) — Levi. A glow FPS-költsége és a
   VOLUMETRIC_FOG kísérlet csak itt mérhető.
4. A 3 segment-teszt CI-lépései: workflow-fájl webes committal
   (GitHub App nem írhat workflow-t).

## Nyitott / nem bekötött
- stage10_grand_bridge kihagyva: −3,17 m-es pillértalpa valódi
  szurdokátívelést feltételez, a 10. pálya padlója folytonos.
- További aláírás-darabok (4 jégkapu, 5 kohótorony, 7 boltozat,
  8 viadukt), fal-rátétek és a stage2_lily_pond elhelyezésre várnak.
- Régi mockup-pályanevek vs STAGES-nevek egyeztetése; 4 referencia-lap
  fájlként hiányzik.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
