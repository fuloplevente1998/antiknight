# Reverse Platformer · Astra 5

Az `art/astra-stage-complete` ág alapja `237d255`. A pályák külön commitokban követik egymást.

## Kész

A lezárt 10 pálya auditja, partfala, oldaldísze, kulcsmodelljének ORM-sütése, két kameraképe és [elhelyezési terve](KIT_MATRIX.md#5-pályánkénti-beépítés) elkészült. Legutóbb a 10. pálya készült el (A Korona Citadellája).

[Oldalnézet](renders/complete/stage10_side.png) · [Külső kamera](renders/complete/stage10_third.png)

A GLB-ket külön Godot 4.7.2 projektben ellenőriztem, beleértve a betöltött ORM csatornákat. A képek Blender-látványtervek. A kód, a játékjelenetek, az ütközők, a kezelőfelület és a karakterek változatlanok.

## 4B menükészlet

- [Fájllista és pályasorrend](KIT_MATRIX.md#4b-menükészlet). Két 1920 × 1080-as főmenükép, tíz 640 × 360-as Blender-bélyegkép és hat 256 × 256-os átlátszó HUD-ikon.
- Godot 4.7.2 külön projektben mind a 18 képet betöltötte. A méret és az ikonok átlátszósága ellenőrizve. A main ágon hiányzott a 16 festett ikon, a már használt három SVG funkciója változatlan.
- A kódszál feladata a cím és a menüképek elhelyezése, a pályaválasztó és az ikonok bekötése. Kód, UI-logika és játékjelenet változatlan. Telefonos próba, push és merge nem történt.

## Következő

Mind a tíz grafikai csomag kész. A kódszál következik. A kódszál a szakasz pereme és a tényleges járószint alapján helyezze el a partfalakat. A meglévő fő díszeket ne tegye le kétszer. A Várudvarnál a mátrix végén szereplő mennyiségi korlát szerint ritkítsa a takart falakat. Az ugrásoknál és a hidaknál ellenőrizze a szabad teret mindkét kamerából.

## Ellenőrzésre vár

A játékon belüli beépítés, a takarások és a telefonos teljesítmény ellenőrzése hátravan. A grafikai szállítást nem akadályozza ismert hiba. A korábbi [3B talajok](KIT_MATRIX.md#3b-talajok-és-rátétek), [3A modellek](KIT_MATRIX.md#3a-csapdák-és-játékelemek) és [4A effektlapok](KIT_MATRIX.md#4a-effektlapok) adatai a mátrixban maradtak.
