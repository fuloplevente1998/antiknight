# 1. pálya, első 100 m: pályaterv (z = −15…85)

Állapot: terv, Levi jóváhagyására vár. A játékban még semmi nem épült meg belőle.
Ábra: [palya1-terv.svg](palya1-terv.svg). A z = 85 utáni pálya változatlan.

## 1. Alapelv
- Egy útvonal és egy 3D készlet mindkét nézethez. Haladás +Z felé, járósík 5,2 m széles (x = ±2,6).
- 4 m-es rács: 25 hely = 17 sík, 7 lejtő, 1 rés. Minden lejtő 20%-os (4 m-en 0,8 m), így egyetlen lejtőmodul elég.
- Az oldalkamera −X-ről néz. A magas díszlet ezért +X-re kerül, ami 3D-ben a hős bal oldala.
- Az akadályok a teljes folyosót lezárják, tehát 3D-ben sem kerülhetők meg.

## 2. Szakaszok

| z (m) | Magasság | Hely | Játék | Látvány a +X oldalon |
|---|---|---:|---|---|
| −15…9 | 0 | 6 | kezdés −10; gát −3 (0,7 m magas, 1,1 m hosszú); őr 7 | árkádos fal, oroszlános talapzat −9, −1, 7 |
| 9…13 | +1,2 | 1 | lépcsőfok | alacsony, nyitott |
| 13…29 | +2,4 | 4 | felderítő 19; tüske 25 (4,0 × 1,5 m, a mostani időzítéssel) | felső terasz, talapzat 17, 25 |
| 29…41 | 2,4 → 0 | 3 | pihenő lejtő | ciprus 31, 35, 39; kilátás a várra |
| 41…49 | 0 | 2 | ellenőrzőpont 44 | fal, talapzat 43 |
| 49…53 | rés | 1 | 4 m-es ugrás | nyitott, látszik a mélység |
| 53…61 | 0 | 2 | üres érkezőhely | fal, talapzat 57 |
| 61…69 | 0 → −1,6 | 2 | az őr itt jön szembe | ciprus 63, 67 |
| 69…77 | −1,6 | 2 | őr 70; tömb 73 (0,7 m magas, 1,8 m hosszú) | fal, talapzat 75 |
| 77…85 | −1,6 → 0 | 2 | felderítő 82, csak a 2. fokozattól | ciprus 79, 83 |

A mockup beállítása z ≈ 3-nál jön ki: az őr kb. 4 m-rel, a felső terasz 6–10 m-rel a hős előtt.
Az ellenfelek száma és típusa nem változik, csak a helyük: 8 → 7, 31,5 → 19, 57 → 70.

## 3. Ugrások
Számítás a `player.gd` értékeiből (7,2 m/s, ugrás 8,0, gravitáció 9,8), **nem játékbeli mérés**.
Csúcs 3,3 m, sík ugrás teljes sebességgel 11,9 m. A fizika mindkét nézetben ugyanaz.

| Akadály | Elrugaszkodás 7,2 m/s-nál | 5,0 m/s-nál |
|---|---|---|
| gát −3 | −13,7…−4,8 | −10,3…−4,6 |
| 1. lépcsőfok | −0,4…7,4 | 1,4…7,7 |
| 2. lépcsőfok (az elsőről) | 9,0…11,4 | 9,0…11,7 |
| tüske 25 | 15,1…23,1 | 18,5…23,3 |
| rés 49–53 | 41,0…49,0 | 44,6…49,0 |
| tömb 73 | 61,3…71,0 | 65,7…71,1 |

- Lendületből a két lépcsőfok egyben is átugorható (3,5…7,4).
- A résen legalább 2,4 m/s kell. A perem utáni türelmi idő csak oldalnézetben él, ezért a rés 3D-ben is e nélkül van méretezve.
- Egyik ugrás sem érkezik kényszerűen résbe vagy tüskére. A késői ugrás a gátnál, a lépcsőnél és a tömbnél csak falnak ütközik.

## 4. Keresztmetszet

| Sáv | x (m) | Elem | Látszik |
|---|---|---|---|
| Támfal a kamera felől | −2,6…−0,6 | `stage1_wall_ashlar`, teteje a járósíkon, díszes oldala −X | mindkettő |
| Járósík | −2,6…2,6 | világos, nagy lapos burkolat | mindkettő |
| Perem | −2,6 | `edge_border` (0,18 m magas), lelógó `kit_ivy` | mindkettő |
| Korlát | −2,63 | `kit_balustrade` (1,07 m), kis konzolon | csak 3D |
| Díszterasz | 2,6…4,6 | támfalmodul; rajta talapzat, tűztartó, láda, hordó, dézsa | mindkettő |
| Háttérfal | 4,6…6,6 | `stage1_wall_ashlar`, 8 m-enként legfeljebb egy `stage1_wall_arcade` | mindkettő |
| Kert, távoli várfal | túl ezeken | mostani várudvar-elemek 3D-ben, parallax oldalnézetben | külön réteg |

- −X-en 0,2 m fölé semmi közös elem nem mehet, mert eltakarná a hős lábát.
- Dísz ne álljon az ugrások szélétől 2 m-en belül, és ne ismétlődjön kétszer egymás után.
- Az ütközés az egyszerű mostani testekből áll, a modellek csak látványok.

## 5. Modulok
Közös szabály: méter, +Y fel, díszes oldal −Z, pivot az alsó sík közepén, saját tervezés, fájlnév `_v2` végződéssel.

**Meglévő, használható:** `stage1_wall_ashlar`, `stage1_wall_arcade` (4 × 3,12 × 2), `stage1_wall_end`,
`edge_border`, `kit_ivy`, `kit_balustrade`, `stage1_laurel`, `stage1_cypress`, `stage1_brazier`,
`stage1_banner`, `stage1_barrel`, `stage1_crate`, `stage2_urn`, `stage2_fountain`, `stage2_statue`, `stage10_lion`.

**Hiányzó, ez legyen Chucky próbaadagja** (a nevek és a háromszögkeretek javaslatok):

| Név | Szél. × mag. × mélység (m) | Db | Keret | Megjegyzés |
|---|---|---:|---:|---|
| `stage1_ramp_v2` | 4 × 3,12 + 0,8 emelkedés × 2 | 14 | 1500 | mindkét hosszú oldala díszes, 180°-kal fordítva emelkedő |
| `stage1_step_face_v2` | 5,2 × 1,2 × 0,4 | 2 | 600 | lépcsőfok homloka, 3D-ben szemből látszik |
| `stage1_gap_face_v2` | 5,2 × 3,12 × 0,4 | 2 | 1000 | a rés két fala |
| `stage1_paving_v2` | 4 × 0,1 × 5,2 | 24 | 300 | teteje a járósík, 0,8–1,2 m-es lapok, kevés zaj |
| `stage1_wall_low_v2` | 4 × 3,12 × 2 | 34 | 1500 | olcsó támfal: fedkő 0,35 m, alatta 0,4 és 0,6 m-es sorok |
| `stage1_lion_plinth_v2` | 1,6 × 3,0 × 1,8 | 8 | 1500 | meleg mészkő, piros-arany zászlóval |

Színek a mockupról becsülve: mészkő #D9B48A, árnyék #8F6A4E, zászló #B3151F, arany #E0A030, lomb #5E7A2A.

**Teljesítmény:** az árkádos modul 4744 háromszög. Ha minden falhelyen ez állna (kb. 50 db), az
kb. 240 000 lenne a 150 000-es keret helyett. Ezért kell az olcsó támfal, és 3D-ben kb. 48 m-es látótáv.
A `stage1_wall_ashlar` háromszögszáma a leírásokban nincs meg.

## 6. Beépítéskor módosul
- `side_stage_one.gd`: `TERRAIN`, `GAPS`, akadályok, tüske, ellenfelek. A `side_sample_art.gd` díszlete 10 m-ig ér, az új terasz 9 m-ig.
- `first_course_smoke.gd`: talajpontok; ugráspontok −6; 5; 21; 47,5; 68, onnan a régiek 91,5-től. A 240 m, a három ellenőrzőpont és a mentés marad.
- `side_sample_smoke.gd` (`Guard_8`, 68 járólap) és `world_art_smoke.gd` (a gát és a burkolat neve).

## 7. Nem ellenőrzött
- Az ugrások és a 3D-kamera a kész terepen; a harc a 19 m-es és a 70 m-es ellenféllel.
- A modellméretek a `KIT_MATRIX.md` és az `ASSET_CONTRACT.md` adatai, a GLB-ket nem mértem.
- A mostani 3D várudvar-elemek ütköznek-e az új díszterasszal (x 2,6–6,6).
