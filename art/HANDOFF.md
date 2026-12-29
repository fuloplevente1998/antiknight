# Reverse Platformer · grafikai átadás · 1–10. pálya

Ág `art/astra-parallax`, alap main `61e4616`. A korábbi 3D készletek a #12 PR-rel a main ágba kerültek.

## Kész

- **Várudvar.** A korábbi [oldalnézet](renders/stage1_side/stage1_courtyard_side.png) 20 modellje és [karakterlapja](renders/stage1_side/stage1_characters.jpg) megmaradt. Elkészült a [külső nézet](renders/biomes/stage1_third.png) a meglévő modellekkel. A hős és az ellenfelek változatlanok.
- **2–3.** A Királyi Kertek és Sas-szirt 21 modellt és 12 anyagot kapott.
- **4–10.** Hét közös rátét és kellék, 40 pályaspecifikus modell, 42 Godot-anyag, hét bemutatójelenet készült. A két lovag és a két király páronként egy-egy szobor két példánya.
- [Készletmátrix és fájllista](KIT_MATRIX.md). A számozás a képeket követi. A kódnevek, méretek, háromszögszámok, paletták, csatlakozások, vízesés-beállítás és a Blender-, GLB- és képhivatkozások itt vannak. A mockupok forrása a godot/generator-rebuild ág 407f7ca verziója.

## Ellenőrzés

Blender 4.3.2, Godot 4.7.2. Az új modellek talppontja Y = 0. Minden új GLB a kereten belül van. A hős 1,80 m, a felderítő 1,74 m, a többi ellenfél 1,80 m. Az első körben mind a 30 animáció elindult. Az ellenfelek klipjei idle, walk, attack, hit, death.

## Ötrétegű hátterek

10 pálya, 50 WebP, 10 kompozit és az első pálya szerkeszthető Blender-forrása. [Fájllista és beépítési értékek](KIT_MATRIX.md#oldalnézeti-parallax--110-pálya). A Godot 4.7.2 mind az 50 képet beolvasta külön tesztprojektben. A rétegek játékbeli bekötése és a telefonos mérés hátravan. A grafikai ág nem módosít kódot, fizikát, játékjelenetet vagy UI-t.

## Kódoldali átadás

A 61e4616 állapotban a 2–10. pályán a cél és a zárófal a helyére került. Az instancer már használja a készlet egy részét, a vízesés görgetése és az ellenfelek klipváltása bekötve. A kardteszt a −Z irányt követi.

A FortressGateVisual és a Decor_gate_post továbbra is Z = 40 m-en jelenik meg, a cél Z = 779–1279 m. A stage_generator.gd kapuelhelyezését és a segment_builder.gd kapudíszeit a hosszú szakasz végéhez kell igazítani. A teszt ellenőrizze a látványkapu helyét is. A 10. pálya gate_crown helyén vízesés van, ennek helyét külön kell elbírálni.

Push és merge csak Levi külön kérésére.
