# AntiKnight

Magyar nyelvű akció-platformer Androidra: te vagy a sötét lovag, aki betör a
várba. Tizenöt pálya, minden induláskor újrakevert szakaszokkal, és egyetlen
gombbal váltható oldalnézet és 3D kamera. Godot 4.7.2, Mobile renderer.

Weboldal: **https://fuloplevente1998.github.io/antiknight/** · [Adatvédelem](https://fuloplevente1998.github.io/antiknight/adatkezeles.html)

Verzió: **0.2** · Állapot: [HANDOFF.md](HANDOFF.md) · Térkép: [CODEMAP.md](CODEMAP.md)

![Kiemelt grafika](store/play/hu-HU/kiemelt_grafika_1024x500.png)

## Képek

| 3D nézet | Oldalnézet |
| --- | --- |
| ![Várudvar, 3D](store/play/hu-HU/telefon/1_varudvar_3d.jpg) | ![Dermedt bástya, oldalnézet](store/play/hu-HU/telefon/2_dermedt_bastya_2d.jpg) |
| ![Citadella, 3D](store/play/hu-HU/telefon/3_citadella_3d.jpg) | ![Citadella, oldalnézet](store/play/hu-HU/telefon/4_citadella_2d.jpg) |
| ![Szélmalom-völgy, 3D](store/play/hu-HU/telefon/5_szelmalom_volgy_3d.jpg) | ![Királyi kertek, oldalnézet](store/play/hu-HU/telefon/6_kiralyi_kertek_2d.jpg) |

| Főmenü | Pályaválasztó |
| --- | --- |
| ![Főmenü](store/play/hu-HU/telefon/7_fomenu.jpg) | ![Pályaválasztó](store/play/hu-HU/telefon/8_palyavalaszto.jpg) |

Álló képernyőn is játszható:

<img src="store/readme/allo_3d.jpg" width="240" alt="Álló mód, 3D"> <img src="store/readme/allo_2d.jpg" width="240" alt="Álló mód, oldalnézet"> <img src="store/readme/allo_menu.jpg" width="240" alt="Álló mód, főmenü">

## Irányítás

| | Telefon | Billentyűzet |
| --- | --- | --- |
| Mozgás | bal oldali joystick | WASD |
| Ugrás | UGRÁS | Szóköz |
| Támadás | TÁMADÁS | J |
| Védés | VÉDÉS | K |
| Nézetváltás | NÉZETVÁLTÁS | C |

## Pályák

1. Várudvar, 2. A királyi kertek, 3. Sas-szirt, 4. Dermedt bástya, 5. Vaskohó,
6. Szélmalom-völgy, 7. Az elfeledett katakombák, 8. Árnyékszurdok,
9. Feketeerdő erődje, 10. A Korona citadellája, 11. Viharkikötő, 12. Homokváros,
13. Kristálybánya, 14. Lápvilág, 15. Felhővár.

Három nehézség: a nehezebb fokozaton hosszabb a pálya, több az ellenfél és az
akadály. A kapu elérése nyitja a következő pályát.

## Build

GitHub → Actions → **Build and test**. Pull requestre és a `main` ágra tolt
változásra magától fut, kézzel a *Run workflow* gombbal indul.

| Artifact | Mi ez |
| --- | --- |
| `AntiKnight-debug-apk` | Tesztváltozat FPS-kijelzővel (`….preview` csomag), a kiadás mellé települ |
| `AntiKnight-release-apk` | Aláírt kiadás, közvetlen telepítéshez |
| `AntiKnight-play-aab` | Aláírt csomag a Play Console-ba |

Az aláírt fájlokhoz három GitHub-titok kell; ez és a teljes Google Play
csomag (szövegek, képek, lépések): [store/play/README.md](store/play/README.md).

Helyben: a projekt megnyitása Godot 4.7.2-vel. Egy teszt futtatása:

```sh
godot --headless --path . --script res://tests/stage_smoke.gd
```

## Jogok

A repó korábbi munkaneve csak ötletnév volt. A játék nem tartalmaz Nintendo-
karaktert, -grafikát, -zenét, -pályát vagy -kódot; minden eleme eredeti.
