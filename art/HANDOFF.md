# Reverse Platformer · Astra 5

Az `art/astra-stage-complete` ág alapja `237d255`. A pályák külön commitokban követik egymást.

## Kész

Az első 9 pálya auditja, partfala, oldaldísze, kulcsmodelljének ORM-sütése, két kameraképe és [elhelyezési terve](KIT_MATRIX.md#5-pályánkénti-beépítés) elkészült. Legutóbb a 9. pálya készült el (Feketeerdő erődje).

[Oldalnézet](renders/complete/stage09_side.png) · [Külső kamera](renders/complete/stage09_third.png)

A GLB-ket külön Godot 4.7.2 projektben ellenőriztem, beleértve a betöltött ORM csatornákat. A képek Blender-látványtervek. A kód, a játékjelenetek, az ütközők, a kezelőfelület és a karakterek változatlanok.

## Következő

A következő grafikai csomag a(z) 10. pálya. A kódszál a szakasz pereme és a tényleges járószint alapján helyezze el a partfalakat. A meglévő fő díszeket ne tegye le kétszer. Az ugrásoknál és a hidaknál ellenőrizze a szabad teret mindkét kamerából.

## Ellenőrzésre vár

A játékon belüli beépítés, a takarások és a telefonos teljesítmény ellenőrzése hátravan. A grafikai szállítást nem akadályozza ismert hiba. A korábbi [3B talajok](KIT_MATRIX.md#3b-talajok-és-rátétek), [3A modellek](KIT_MATRIX.md#3a-csapdák-és-játékelemek) és [4A effektlapok](KIT_MATRIX.md#4a-effektlapok) adatai a mátrixban maradtak.
