# Reverse Platformer · grafikai átadás · 4A

Ág `art/astra-fx-kit`, alap `main` a007b56.

## Kész

- [10 effektlap](renders/fx/overview.jpg), 74 átlátszó képkocka, 10 bemutató kompozit. A [készletmátrix](KIT_MATRIX.md#4a-effektlapok) tartalmazza a fájlokat, a cellaméretet, a rácsot, a képkockaszámot, a javasolt sebességet és az illesztési pontokat.
- A láng 128 × 256 px, a többi cella 256 × 256 px. Csak a láng hurkolt. A 8 különböző képkocka utáni számított állapot az elsővel pixelre egyezik.
- Godot 4.7.2 külön tesztprojektben mind a 10 PNG betöltődött. A Sprite3D rácson mind a 74 cella tartalmaz képet és legalább 4 px átlátszó peremet.

## Következő

A kódszál feladata a kiváltó események, a lejátszás, a kamera felé fordítás és a világméret beállítása. Ellenőrizni kell a láthatóságot mindkét nézetben, valamint a teljesítményt telefonon. A 2. pálya tava a main átadása szerint elhelyezésre vár. A 4A fájloknál nincs ismert blokkoló hiba. Push és merge csak Levi kérésére.

## Korábbi készletek

- [7 modell és a két állapot](renders/gameplay/gameplay.jpg). Tüskesor, fűrésztalp és külön lap, tűzcsapda, mozgó platform, ellenőrzőpont és koronás céljelző.
- [Fájlok, méretek és illesztés](KIT_MATRIX.md#3a-csapdák-és-játékelemek). A forrás és a GLB az assets/models alatt van. A Blender-források importját a keep beállítás kihagyja.
- A fűrészlap helyi Y tengely körül forog, a talp fölött 0,43 m-rel. Az ellenőrzőpont Velvet felületéhez az [aktív anyag](../assets/materials/checkpoint_active.tres) tartozik.
- [10 talaj](renders/polish/talajok.jpg) pályánként egy 1024 × 1024-es alapszínnel és +Y normáltérképpel. Ismétlés az 1–10. pálya sorrendjében 4 / 3 / 4 / 5 / 3 / 4 / 4 / 5 / 2,5 / 4 m. [Fájlok és UV-beállítás](KIT_MATRIX.md#3b-talajok-és-rátétek).
- [8 modell](renders/polish/modellek.jpg) Blender-forrással, GLB-vel és külön képpel. Négy lekerekített szikla, fa-kő barikád vaspántokkal, fű, törmelék és szegélykő. A korábbi fájlok megmaradtak.

A [mátrix](KIT_MATRIX.md) tartalmazza a pályák készleteit, a parallaxrétegeket és a 3B UV-méreteket. A régebbi kapuelhelyezési megfigyelés a 61e4616 állapotra vonatkozott. Az aktuális kódoldali státuszt a gyökérben lévő HANDOFF.md követi.
