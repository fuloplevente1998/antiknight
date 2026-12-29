# Reverse Platformer · grafikai átadás · 3B

Ág `art/astra-polish`, alap `main` 21b59c4.

## Kész

- [10 talaj](renders/polish/talajok.jpg) pályánként egy 1024 × 1024-es alapszínnel és +Y normáltérképpel. Ismétlés az 1–10. pálya sorrendjében 4 / 3 / 4 / 5 / 3 / 4 / 4 / 5 / 2,5 / 4 m. [Fájlok és UV-beállítás](KIT_MATRIX.md#3b-talajok-és-rátétek).
- [8 modell](renders/polish/modellek.jpg) Blender-forrással, GLB-vel és külön képpel. Négy lekerekített szikla, fa-kő barikád vaspántokkal, fű, törmelék és szegélykő. A korábbi fájlok megmaradtak.
- A 20 PNG szemközti szélei egyeznek. Blenderben mind a nyolc forrás megnyílt. Godot 4.7.2 külön projektben mind a 28 importot betöltötte. Minden textúrához van mipmap. A modellek talppontja Y = 0, a sziklák 944–974, a barikád 4980, a rátétek 216–858 háromszögből állnak.

## Következő

A kódszál feladata a pályánkénti anyagcsere, a rátétek elhelyezése, a játékbeli ellenőrzés és a telefonos mérés. A 3B készletben nincs ismert blokkoló hiba. Push és merge csak Levi külön kérésére.

## Korábbi készletek

A [készletmátrix](KIT_MATRIX.md) tartalmazza a Várudvar [oldalnézetét](renders/stage1_side/stage1_courtyard_side.png), a [külső nézetet](renders/biomes/stage1_third.png), a többi pálya modelljeit, a palettákat és az öt rétegből álló háttereket. Az 50 WebP importja ellenőrzött. A parallax játékbeli használatát a kódszál ellenőrizze.

## Korábbi kódoldali megfigyelés (61e4616)

A FortressGateVisual és a Decor_gate_post továbbra is Z = 40 m-en jelenik meg, a cél Z = 779–1279 m. A stage_generator.gd kapuelhelyezését és a segment_builder.gd kapudíszeit a hosszú szakasz végéhez kell igazítani. A teszt ellenőrizze a látványkapu helyét is. A 10. pálya gate_crown helyén vízesés van, ennek helyét külön kell elbírálni.
