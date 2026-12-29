# Render-jelöltek — második 12-es lista (Jdlemakesai videója alapján)

Levi gyűjteménye, 2026-12-29. Ez a lista JELÖLT, nem bevezetési terv: ami a Godot Mobile alatt olcsón használható, az kerülhet át a RENDER-12 rendbe; a többi marad feljegyezve.

| # | Fogalom | Állapot nálunk | Verdikt |
|---|---------|---------------|---------|
| 1 | Fractal Noise | az ég procedurális; a talaj textúrás | megvan részben |
| 2 | Normal Mapping | él (talaj + glTF) | kész |
| 3 | **Slope Blending** | nincs (a hó-rátét modellekben van) | **FŐ JELÖLT** — a 4. pálya szikláin és a szirt-pályákon adna sokat; út: anyag/shader a scenery-sziklákon, vagy Astra-oldali sütés |
| 4 | **GPU Instancing** | a díszítés külön node-okban streamel | **TELJESÍTMÉNY-JELÖLT** — MultiMesh a decor-ismétlődésekre; FPS-nyereség lehetséges sűrű jelenetben, mérés dönt |
| 5 | Soft Shadows | él (shadow_blur) | kész |
| 6 | Planar Reflection | fake környezet-tükrözéssel | kész fake-kel |
| 7 | Metallic Roughness | a PBR-anyagok részeként él | kész |
| 8 | Atmospheric Scattering | részben (ég + köd színei) | elfogadva így |
| 9 | Aerial Perspective | a távolsági köd ezt csinálja | kész |
| 10 | Volumetric Clouds | nincs | mobilon drága — kihagyva |
| 11 | Motion Blur | Godot Mobile-ban nincs | kihagyva |
| 12 | Filmic Tone Mapping | ACES él helyette | kész |

Kapcsolódó: `docs/RENDER-12.md` (az első lista pontonkénti állapota).
