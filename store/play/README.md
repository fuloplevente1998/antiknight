# Google Play csomag – AntiKnight

## Mi van itt
| Fájl | Hova kell |
| --- | --- |
| `hu-HU/ikon_512.png` | Alkalmazásikon |
| `hu-HU/kiemelt_grafika_1024x500.png` | Kiemelt grafika |
| `hu-HU/telefon/1–8`, `en-US/telefon/1–8` | Telefonos képernyőképek (1920×1080), nyelvenként |
| `hu-HU/` és `en-US/`: `cim.txt`, `rovid_leiras.txt`, `teljes_leiras.txt` | Áruházi adatlap, nyelvenként (az ikon és a kiemelt grafika közös) |
| `kiadasi_megjegyzes.txt`, mindkét nyelven | A kiadás „Újdonságok” mezője |
| `ADATVEDELEM.md` | Adatvédelmi szabályzat; link: https://fuloplevente1998.github.io/antiknight/adatkezeles.html (angolul: …/privacy.html) |
| `KONZOL-VALASZOK.md` | Adatbiztonság, korhatár, célközönség |

## Aláírás: GitHub-titkok
Repó → Settings → Secrets and variables → Actions:
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`.

- A kulcsfájl (`.jks`) és a jelszó soha nem kerülhet a repóba: a repó nyilvános.
- Őrizd meg mindkettőt két külön helyen. Play App Signing mellett ez csak a
  *feltöltő* kulcs, elvesztéskor a Play Console-ban cserét lehet kérni.

## Build
Actions → **Build and test** → *Run workflow* (vagy push a `main` ágra).
Eredmény a futás oldalán, az *Artifacts* résznél:

| Artifact | Mire jó |
| --- | --- |
| `AntiKnight-play-aab` | Ezt kell a Play Console-ba feltölteni |
| `AntiKnight-release-apk` | Ugyanaz, közvetlen telepítéshez |
| `AntiKnight-debug-apk` | Tesztváltozat, a kiadás mellé települ |

A workflow **nem** tölt fel semmit a Playre.

## Első feltöltés
1. [ ] Play Console-fiók, a személyazonosság ellenőrzésével.
2. [x] Végleges név és csomagnév (AntiKnight). A `com.fultechstudios.antiknight` az
       első feltöltés után **nem változtatható**.
3. [ ] Alkalmazás létrehozása, Play App Signing bekapcsolva.
4. [ ] `ADATVEDELEM.md`: elérhetőség beírása, nyilvános link megadása.
5. [ ] Alkalmazástartalom kitöltése (`KONZOL-VALASZOK.md`).
6. [ ] Áruházi adatlap: szövegek, ikon, grafika, képek.
7. [ ] **Belső tesztelés** → új kiadás → az AAB feltöltése kézzel.
8. [ ] Próba telefonon a Playről telepítve.
9. [ ] Zárt teszt, majd éles kiadás. Új személyes fióknál a Google zárt tesztet
       kér, mielőtt éles kiadást enged (legutóbb 12 tesztelő, 14 nap); a
       pontos feltételt a Console írja ki.

## Következő kiadás
Minden feltöltéshez nagyobb `version/code` kell, mindhárom presetben
(`export_presets.cfg`), a `version/name` és a `project.godot`
`config/version` pedig együtt változik. Most: 0.1.14, kód 41.
