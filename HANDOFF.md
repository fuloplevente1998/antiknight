# HANDOFF — Reverse Platformer állás (2026-12-29)

## Döntött
- Név: **Reverse Platformer**. Motor: Godot 4.7.2. Irány: issue #9.
- Stílus: az EREDETI (sötét lovag antihős, meleg mészkő, piros-arany,
  kék-arany „jók", magyar HUD). Előre-irány: −Z (contract).

## Kész
- #9 kódlánc mainen: segment builder/layouts (750–1300 m), encounter
  director, instancer, streamer; hosszú út a 2–10. pályán, Stage 1 a
  SideStageOne úton. Cél/zárófal a valódi pályavégen (7dca525).
- Astra-készletek merge-elve és beépítve: biome (PR #12), parallax
  (PR #13, mindkét nézetben), polish (PR #14: pályánkénti ground
  textúra + normal, rock_v2, barricade_v2, szegély-elemek).
- **Gameplay-kit mainen (237d255):** a PR #15 modelljei a játékban — csapdák: tüskemező 1×1 m-es
  modulokból csempézve, fűrész fix talppal és külön forgó lappal
  (mátrix-tengely), tűzcsapda csempézett manifold + fázisszínű
  lángkúpok a mátrix lángpontjain; mozgó platform modell minden
  hídon (instancer + stage_generator, ütköző változatlan);
  checkpoint-zászló, aktiváláskor a Velvet felület CheckpointActive
  anyagra vált (Art segédfüggvény); a Goal minden pályán kódból kap
  goal_marker modellt, a jelenetbeli arany henger törölve
  (Area3D/trigger változatlan). Új őr: `_verify_gameplay_kit`.
  Bizonyíték: preview-jatekbol/stage3-csapdak.png, stage10-cel.png.
- **Render-12 kör mainen (a007b56):** ACES tonemap + visszafogott
  glow (game.gd `_setup_environment`, egy Environment minden
  pályára), lágy árnyék (shadow_blur 1,6, atlasz/hatótáv változatlan),
  biome-roughness a talajon (GROUND_ROUGHNESS: jég 0,35, márvány
  0,45), víz-fake ég-tükröző PBR specularral (vízesés, szökőkút,
  vizesárok). Térfogati köd kapcsolható (`VOLUMETRIC_FOG`), alapból
  KI. SSAO/SSS Mobile-ban nincs, AO a kit-GLB-kben sincs, kausztika
  kihagyva (a lily pond nincs elhelyezve). Részletek:
  `docs/RENDER-12.md`; képek: preview-jatekbol/*render12.png.

## Következő
1. 1. pálya első 100 m újraépítése mindkét nézetben, egy assetkészlettel
   (Levi: 3D csak az elején kész, látvány gyenge). Mockupok:
   `art/references/stage-mockups-2026-10-01/`.
2. Chucky (Muse) próbaadag: új modellek `_v2` néven (Levi döntése).
3. Telefonos próba — Levi; csak utána a többi pálya.
4. Ezen az ágon próbán: új stage01 parallax (Chucky).
5. A 3 segment-teszt CI-lépései: webes commit.

## Nyitott / nem bekötött
- stage10_grand_bridge kihagyva: pillértalpa valódi szurdokátívelést
  feltételez, a 10. pálya padlója folytonos.
- Aláírás-darabok (4 jégkapu, 5 kohótorony, 7 boltozat, 8 viadukt),
  a fal-rátétek és a stage2_lily_pond elhelyezésre várnak.
- A side_stage_one saját zászlós checkpoint-dizájnja szándékosan
  maradt (oldalnézeti kurzus, nem a primitív csík volt).
- Mockup-pályanevek vs STAGES-nevek egyeztetése.

## Szabály
Push/merge/Play csak Levi szavára. Jelentés: kész/folyamatban/hibás külön.
