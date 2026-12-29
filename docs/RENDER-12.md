# RENDER-12 — a 12 renderelési pont állapota (Godot 4.7.2, Mobile renderer)

Levi mércéje: **teljesítményromlás nélkül**. Ami Mobile-ban ingyen/olcsón
megy, éles; ami drága, fake vagy kapcsolható; ami Mobile-ban nincs
(SSAO, SSS, SSR), azt őszintén jelöljük — hamis helyettesítést nem
erőltetünk. Bevezetve: 2026-12-29.

| # | Pont | Állapot | Hol | Költség |
|---|------|---------|-----|---------|
| 1 | Procedurális zaj | Részben él | ProceduralSkyMaterial égbolt (game.gd); a talaj textúrás, külön zaj-shader nem készült | 0 |
| 2 | Normal mapping | **Él** | Talaj: polish-kit diffuse+normal, world-triplanar (segment_instancer `_make_ground_material`); glTF-modellek baked normal textúrái | textúramemória |
| 3 | Roughness map | Részben él | Ahol az asset ORM/metallic-roughness textúrát hoz (pl. kard), él; a talajon biome-onkénti egységes érték (GROUND_ROUGHNESS: jég 0,35, márvány 0,45, föld 0,95–1,0) | 0 |
| 4 | Ambient occlusion | **Nincs** | SSAO Mobile rendererben nem elérhető; a kit-GLB-k nem tartalmaznak occlusionTexture-t (auditálva), saját anyagokon sincs AO-textúra → hamis AO-t nem gyártunk | — |
| 5 | Lágy árnyék | **Él** | Sun: `shadow_blur = 1.6` + `directional_shadow_blend_splits` (game.gd `_setup_environment`); atlasz-méret és 40 m-es hatótáv változatlan | ~0 (csak szűrőkernel) |
| 6 | Subsurface scattering | **Mobile-ban nem elérhető** | Fake nélkül kihagyva — a zászló/sál anyagokon sem erőltettünk emissive-trükköt | — |
| 7 | Sík tükröződés vízen | **Fake** | Nincs planar/SSR menet Mobile-ban; helyette a vízfelületek PBR specularja tükrözi az eget: vízesés + szökőkút „Water" anyaga roughness 0,08 / metallic 0,05 (segment_instancer `make_waterfall`, `polish_water_surfaces`), Stage 1 vizesárok roughness 0,1 (side_stage_one), jégfolt eleve 0,12 (stage_generator `_ice`) | 0 |
| 8 | Vízi kausztika | **Kihagyva** | A stage2_lily_pond modell létezik a készletben, de nincs elhelyezve a világban — kausztika csak kötött, elhelyezett vízfelület alá értelmes. Ha a tó elhelyezést kap, két görgetett zajtextúrás additív sík a folytatás | — |
| 9 | Fresnel-peremfény | **A PBR részeként él** | Godot specularja Fresnel-tagot tartalmaz: a fényes felületek (víz, jég, márvány, fém) súrlófénynél felragyognak. Külön rim-shader nincs | 0 |
| 10 | Térfogati köd | **Kapcsolható, alapból KI** | `VOLUMETRIC_FOG` konstans a game.gd tetején; bekapcsolva sűrűség 0,015, hossz 50 m, sky_affect 0,25. A távolsági köd (density 0,0010) az éles alap | bekapcsolva drága (froxel menet) |
| 11 | Emissive bloom | **Él, visszafogva** | Glow bekapcsolva: HDR-küszöb 1,0, intensity 0,35, strength 0,75, bloom 0,1, csak 1–3. szint (game.gd). Csak a tényleg emissive felületek (cél, szemek, láva-dísz) derengenek; a 75%-os 3D felbontás olcsón tartja | alacsony, mobilra tervezett menet |
| 12 | ACES tónusleképezés | **Él** | `tonemap_mode = ACES` (korábban Filmic) a game.gd `_setup_environment`-ben — minden pálya ezt az egy Environmentet kapja, a biome-hangulatot az ég/köd színei adják továbbra is | 0 (egyszeri színmenet) |

## Ami csak telefonos próbával dönthető el (Levi)

- A glow tényleges FPS-költsége sűrű jelenetben (a szoftveres
  előnézeti render nem mérvadó) — ha eszik, a küszöb/intenzitás
  csökkenthető, vagy a glow visszakapcsolható a régi kikapcsolt
  állapotra egy sorral.
- Az ACES + lágy árnyék összhatása a valódi Mobile rendereren
  (a CI-előnézet gl_compatibility, csak közelítés).
- A `VOLUMETRIC_FOG = true` kísérlet FPS-ára — alapból nem éles.
