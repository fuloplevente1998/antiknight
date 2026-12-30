---
description: CI-állapot és APK artifact ellenőrzése
---
Ellenőrizd a legutóbbi main CI-futást (.github/workflows/android-build.yml):
- zöld-e, melyik commitra futott;
- elérhető-e a `ReversePlatformer-debug-apk`, `-release-apk` és `-play-aab` artifact
  (az utóbbi kettő csak beállított aláíró titkokkal készül).
Csak az összegzést add vissza: commit, állapot, artifact neve/mérete, a futás linkje.
