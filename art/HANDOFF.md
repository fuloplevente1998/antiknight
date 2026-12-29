# Reverse Platformer · grafikai átadás · 1–10. pálya

Ág `art/astra-biome-kits`, alap main `00fdc9f`. Levi jóváhagyta a 4–10. folytatását. Push és merge nem történt.

## Kész

- **Várudvar.** A korábbi [oldalnézet](renders/stage1_side/stage1_courtyard_side.png) 20 modellje és [karakterlapja](renders/stage1_side/stage1_characters.jpg) megmaradt. Elkészült a [külső nézet](renders/biomes/stage1_third.png) a meglévő modellekkel. A hős és az ellenfelek változatlanok.
- **2–3.** A Királyi Kertek és Sas-szirt 21 modellt és 12 anyagot kapott.
- **4–10.** Hét közös rátét és kellék, 40 pályaspecifikus modell, 42 Godot-anyag, hét bemutatójelenet készült. A két lovag és a két király páronként egy-egy szobor két példánya.
- [Készletmátrix és fájllista](KIT_MATRIX.md). A számozás a képeket követi. A kódnevek, méretek, háromszögszámok, paletták, csatlakozások, vízesés-beállítás és a Blender-, GLB- és képhivatkozások itt vannak. A mockupok forrása a godot/generator-rebuild ág 407f7ca verziója.

## Ellenőrzés

Blender 4.3.2, Godot 4.7.2. Az új modellek talppontja Y = 0. Minden új GLB a kereten belül van. A hős 1,80 m, a felderítő 1,74 m, a többi ellenfél 1,80 m. Az első körben mind a 30 animáció elindult. Az ellenfelek klipjei idle, walk, attack, hit, death.

## Következő és nyitott

- A beépítés, az ütközés, a klipváltás és a Water anyag UV-görgetése a kódszál feladata. A modell helyi előreiránya −Z. A knight_model_smoke régi +Z elvárása ismert eltérés.
- A látványtervek önálló Blender-jelenetek. Kód, játékjelenet, fizika és UI nem változott. Androidos teljesítménymérés, játékbeli teszt és telefonos jóváhagyás még nincs.
- Push vagy merge csak Levi külön kérésére.
