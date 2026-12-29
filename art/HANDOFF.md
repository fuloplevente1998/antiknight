# Reverse Platformer · grafikai átadás · 3A

Ág `art/astra-gameplay-kit`, alap `main` 932c37e.

## Kész

- [7 modell és a két állapot](renders/gameplay/gameplay.jpg). Tüskesor, fűrésztalp és külön lap, tűzcsapda, mozgó platform, ellenőrzőpont és koronás céljelző.
- [Fájlok, méretek és illesztés](KIT_MATRIX.md#3a-csapdák-és-játékelemek). A forrás és a GLB az assets/models alatt van. A Blender-források importját a keep beállítás kihagyja.
- A fűrészlap helyi Y tengely körül forog, a talp fölött 0,43 m-rel. Az ellenőrzőpont Velvet felületéhez az [aktív anyag](../assets/materials/checkpoint_active.tres) tartozik.
- Blenderben a források megnyíltak. Godot 4.7.2 külön tesztprojektben ellenőrizve a 7 GLB, az alapzatközép, az anyagcsere és a lap forgásközéppontja 36 helyzetben. Modellenként 1876–4348 háromszög és 2–5 anyag.

## Következő

A kódszál feladata a modellek beépítése, a lánghatás, a forgatás, az állapotváltás, az ütközők illesztése és a játékbeli teszt. A grafikai készletben nincs ismert blokkoló hiba. Telefonos mérés nem történt. Push és merge csak Levi kérésére.

## Korábbi készletek

- [10 talaj](renders/polish/talajok.jpg) pályánként egy 1024 × 1024-es alapszínnel és +Y normáltérképpel. Ismétlés az 1–10. pálya sorrendjében 4 / 3 / 4 / 5 / 3 / 4 / 4 / 5 / 2,5 / 4 m. [Fájlok és UV-beállítás](KIT_MATRIX.md#3b-talajok-és-rátétek).
- [8 modell](renders/polish/modellek.jpg) Blender-forrással, GLB-vel és külön képpel. Négy lekerekített szikla, fa-kő barikád vaspántokkal, fű, törmelék és szegélykő. A korábbi fájlok megmaradtak.

A [mátrix](KIT_MATRIX.md) tartalmazza a pályák készleteit, a parallaxrétegeket és a 3B UV-méreteket. A régebbi kapuelhelyezési megfigyelés a 61e4616 állapotra vonatkozott. Az aktuális kódoldali státuszt a gyökérben lévő HANDOFF.md követi.
