# Reverse Platformer · grafikai átadás · 4B

Ág `art/astra-menu-kit`, alap `main` a007b56.

## 4B menükészlet

- [Fájllista és pályasorrend](KIT_MATRIX.md#4b-menükészlet). Két 1920 × 1080-as főmenükép, tíz 640 × 360-as Blender-bélyegkép és hat 256 × 256-os átlátszó HUD-ikon.
- Godot 4.7.2 külön projektben mind a 18 képet betöltötte. A méret és az ikonok átlátszósága ellenőrizve. A main ágon hiányzott a 16 festett ikon, a már használt három SVG funkciója változatlan.
- A kódszál feladata a cím és a menüképek elhelyezése, a pályaválasztó és az ikonok bekötése. Kód, UI-logika és játékjelenet változatlan. Telefonos próba, push és merge nem történt.

## 3A játékelemek

- [7 modell és a két állapot](renders/gameplay/gameplay.jpg). Tüskesor, fűrésztalp és külön lap, tűzcsapda, mozgó platform, ellenőrzőpont és koronás céljelző.
- [Fájlok, méretek és illesztés](KIT_MATRIX.md#3a-csapdák-és-játékelemek). A forrás és a GLB az assets/models alatt van. A Blender-források importját a keep beállítás kihagyja.
- A fűrészlap helyi Y tengely körül forog, a talp fölött 0,43 m-rel. Az ellenőrzőpont Velvet felületéhez az [aktív anyag](../assets/materials/checkpoint_active.tres) tartozik.
- Blenderben a források megnyíltak. Godot 4.7.2 külön tesztprojektben ellenőrizve a 7 GLB, az alapzatközép, az anyagcsere és a lap forgásközéppontja 36 helyzetben. Modellenként 1876–4348 háromszög és 2–5 anyag.

## 3A következő lépései

A kódszál feladata a modellek beépítése, a lánghatás, a forgatás, az állapotváltás, az ütközők illesztése és a játékbeli teszt. A grafikai készletben nincs ismert blokkoló hiba. Telefonos mérés nem történt. Push és merge csak Levi kérésére.

## Korábbi készletek

- [10 talaj](renders/polish/talajok.jpg) pályánként egy 1024 × 1024-es alapszínnel és +Y normáltérképpel. Ismétlés az 1–10. pálya sorrendjében 4 / 3 / 4 / 5 / 3 / 4 / 4 / 5 / 2,5 / 4 m. [Fájlok és UV-beállítás](KIT_MATRIX.md#3b-talajok-és-rátétek).
- [8 modell](renders/polish/modellek.jpg) Blender-forrással, GLB-vel és külön képpel. Négy lekerekített szikla, fa-kő barikád vaspántokkal, fű, törmelék és szegélykő. A korábbi fájlok megmaradtak.

A [mátrix](KIT_MATRIX.md) tartalmazza a pályák készleteit, a parallaxrétegeket és a 3B UV-méreteket. A régebbi kapuelhelyezési megfigyelés a 61e4616 állapotra vonatkozott. Az aktuális kódoldali státuszt a gyökérben lévő HANDOFF.md követi.
