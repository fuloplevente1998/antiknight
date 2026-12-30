# Bővítési terv — érdekesebb és hosszabb AntiKnight

Készült: 2026-12-30 · Állapot: TERV, Levi döntéseivel véglegesítve (lásd 14. pont)
Cél: a játék legyen hosszabb és érdekesebb anélkül, hogy a teljesítmény
(telefonon mért FPS, ~160 MB csomagméret) romlana.

## 0. Kiindulás (ellenőrzött állapot a kódból)

- 10 hosszú pálya, seedelt szegmensgenerátor, 25 m-es szegmensek.
  Hosszok: 750 / 800 / 850 / 900 / 950 / 1000 / 1050 / 1100 / 1200 / 1300 m.
- 3 nehézségi szint: **KÖNNYŰ (0) · NORMÁL (1) · NEHÉZ (2)**.
  Már most skálázódik: játékos-életerő, ellenfél-életerő szorzó,
  mozgó hidak/platformok sebessége és útja, veszélyek (fűrész stb.) periódusa.
- 5 ellenféltípus: guard (kardos őr), scout (felderítő), archer (íjász),
  brute (nehéz őr), captain (kapitány).
- Meglévő rendszerek: checkpoint-zászlók (~175 m-es rács), mozgó platformok
  és hidak, csapdák (fűrész, tüskék), jégfoltok, céljelző, encounter-rendezés,
  aláírás-elemek, váltható side / third-person nézet.
- Mentés: `user://reverse_platformer_progress.cfg` — minden új mezőnek
  visszafelé kompatibilisnek kell lennie (hiányzó kulcs = alapérték).

## 1. Alapelvek

1. **Nem a pályahossz nő nyersen**, hanem a pályánkénti tartalom és az
   újrajátszhatóság. A hosszok maradnak; a két útvonal és a mellékcélok
   adják a plusz játékidőt.
2. **Minden új rendszer mindkét nézetben működik**, kivéve a kétút-rendszert:
   az oldalnézetben teljes (lásd 3. pont); **third-personben a felső út
   teraszként jelenik meg, amely átvezet az alsó útra** — nem önálló
   útvonal (Levi döntése, 2026-12-30).
3. **Teljesítmény-korlát**: új elem csak instancelt/meglévő készletből;
   pályánként legfeljebb +2 új vizuális elem. A „Stabil 60" elv itt is él:
   részlet nem ronthatja a simaságot.
4. **Nehézség = paraméter, nem külön pálya.** Minden rendszer a meglévő
   difficulty_index (0/1/2) szerint skálázódik, új tartalomág nélkül.

## 2. Csillagrendszer és pályaösszesítés

Pályánként 3 csillag szerezhető, a pályaválasztóban és a mentésben tárolva.
**A 3. csillaghoz minden feltételnek teljesülnie kell** (Levi döntése,
2026-12-30) — nem elég az egyik részfeltétel:

| Csillag | Feltétel |
| --- | --- |
| ★1 | A pálya teljesítése (kapu elérése) |
| ★2 | Minden őr legyőzése (a meglévő ŐRÖK-számláló alapján) |
| ★3 | **Időcél alatt ÉS sebzés nélkül** — mindkettőnek teljesülnie kell |

- A ★3 két részfeltétele (időcél / hibátlan futás) külön-külön is
  teljesíthető és rögzül a mentésben; a csillag akkor jár, amikor
  mindkettő megvan. Az összesítő képernyő külön mutatja, melyik
  részfeltétel hiányzik még.
- Az időcél nehézségenként eltér (lásd 10. pont táblázatai); a hibátlan
  futás minden nehézségen ugyanazt jelenti: egyetlen találat sem érheti
  a hőst (a csapdasebzés is számít).
- Pálya végi összesítő képernyő: idő, legyőzött őrök, talált liliomok,
  naplóoldalak, szerzett csillagok és a ★3 részfeltételeinek állása.
  (A menükészlet HUD-ikonjai használhatók.)
- Összesített csillagszám a főmenüben — ez a „haladásmérő" a játékosnak.
- A csillag pályánként egyszer szerezhető meg, bármely nehézségen;
  az időcél mindig az adott futás nehézségéhez tartozó célhoz mérődik.

## 3. Két útvonal oldalnézetben (Levi kérése, 2026-12-30)

Mint a klasszikus Mario-pályákon: **felül vagy alul** lehet végigmenni.

### 3.1 Felépítés

- **Alsó út (földszint)**: a jelenlegi fősáv. Több őr, szélesebb talaj,
  biztonságosabb ugrások, a checkpointok itt vannak.
- **Felső út (magasút)**: oromfalak, tetők, párkányok, platformok lánca.
  Kevesebb őr, de nehezebb ugrások és több hézag; itt van a gyűjtők
  zöme (arany liliomok, naplóoldalak) és a rövidítés lehetősége.
- **Elágazás és összeérés**: minden checkpointnál (~175 m) van fel- és
  lejárat (létra, mozgó lift-platform, leomlott falrés, kötélhíd), így
  az útvonal szakaszonként szabadon váltható. Leesés a felső útról nem
  halál: az alsó útra esik a játékos (sebzés nélkül, csak időveszteség).
- **Generátor**: a szegmensépítő minden 25 m-es szegmenshez felső szintet
  is épít, ahol a pálya-recept engedi; a felső út folyamatossága
  szegmenshatárokon ellenőrzött (smoke-teszt, lásd 12. pont).
- **Nézet**: a két út oldalnézetben teljes; third-personben a felső út
  ugyanazon a helyen **teraszként** jelenik meg: fel lehet menni rá
  (kilátás, liliom, távoli kapcsoló), de a továbbhaladás az alsó útra
  visszavezetve történik (Levi döntése, 2026-12-30).

### 3.2 Nehézségi skálázás

| Paraméter | KÖNNYŰ | NORMÁL | NEHÉZ |
| --- | --- | --- | --- |
| Felső úti platformszélesség | 3,0 m | 2,4 m | 1,8 m |
| Hézagok a felső úton | ritka, rövid | közepes | gyakori, hosszú |
| Lejáratok száma szakaszonként | minden checkpointnál + köztes | checkpointonként | csak checkpointonként |
| Íjászok a felső úton | nincs | elvétve | rendszeresen |
| Liliomok a felső úton | 3 / pálya | 4 / pálya | 5 / pálya |

### 3.3 Pályánkénti megvalósulás

| # | Pálya | Felső út formája | Alsó út jellege |
| --- | --- | --- | --- |
| 1 | Várudvar | várfal orma, őrtornyok teteje | udvar, kapu felé — a tanulópálya: széles, megbocsátó magasút |
| 2 | Királyi Kertek | lugasok és sövényfalak teteje, kőhíd íve | ösvény a sövénylabirintusban |
| 3 | Sas-szirt | sziklapárkányok, sasfészkek szintje | szurdok alja, patakpart |
| 4 | Dermedt Bástya | jeges oromzat, toronytetők (csúszós!) | bástyaudvar, jégkapu felé |
| 5 | Vaskohó | kohó feletti rácsjárók, csövek (időzített gőz) | kohópadló, lávacsatornák partja |
| 6 | Szélmalom-völgy | malomgerendák, tetők, széllökte deszkahidak | búzamező, falu utcája |
| 7 | Katakombák | felső boltozatok, függő ketrecek szintje | kriptasor, csontmező |
| 8 | Árnyékszurdok | a viadukt íveinek teteje | a törött híd szintje, alatta a mélység |
| 9 | Feketeerdő erődje | fenyőlombok, őrtornyok, paliszád teteje | erdei ösvény, kapuerőd elé |
| 10 | Korona Citadellája | teraszok, vízesés menti párkányok, királyszobrok karja | díszudvar, a végső kapu felé |

## 4. Nézetváltás mint játékmechanika

A C (nézetváltás) ne csak kamera legyen:

- **Repedt fal**: csak oldalnézetben látszik rajta a repedés; átütve
  titkos kamra (liliom / naplóoldal).
- **Távoli kapcsoló**: csak third-personben vehető észre és lőhető/
  üthető meg (pl. ellensúly leoldása nyitja az alsó út kapuját).
- **Árnyék-ösvény**: egy-egy rövid szakasz, ahol a felső út folytatása
  csak third-personből látszik (a párkány takarásban van oldalról).
- Pályánként 2 ilyen pont (Nehézen 3), a pályaösszesítő külön jelöli,
  ha mind megvan („Titkok: 2/2").

## 5. Pályaspecifikus mechanika (gimmick)

Pályánként egy saját fogás, tematikus szegmensként a generátorban:

| # | Pálya | Gimmick |
| --- | --- | --- |
| 1 | Várudvar | — (tanulópálya, csak az alapok: őr, íjász távolban, mozgó híd) |
| 2 | Királyi Kertek | nyíló-záró sövénykapuk időzítéssel |
| 3 | Sas-szirt | széllökések az ugrás közben (irányjelző zászlók mutatják) |
| 4 | Dermedt Bástya | csúszós jég (már van IcePatch — kiterjeszteni), olvadó jéghíd időre |
| 5 | Vaskohó | időzítve feltörő láva- és gőzoszlopok |
| 6 | Szélmalom-völgy | forgó malomlapát-platformok, szél sodorja a deszkahidakat |
| 7 | Katakombák | sötétség: csak fáklyakörben látszik a pálya széle; felvehető fáklya |
| 8 | Árnyékszurdok | omladozó híd- és párkányelemek a súly alatt |
| 9 | Feketeerdő | köd: az őrök későn észlelnek — lopakodva is végig lehet menni |
| 10 | Korona Citadellája | az előzőek vegyesen + trebuchet-lövések időzített veszélyzónái |

## 6. Képességrendszer (fokozatos nyitás)

| Képesség | Mikor nyílik | Mire jó |
| --- | --- | --- |
| Dupla ugrás | 3. pálya teljesítése után | a felső utak magasabb ágai, Sas-szirt rövidítései |
| Dash (lökés előre) | 5. pálya után | hosszú hézagok, láva felett, speedrun-útvonalak |
| Pajzstörés | 7. pálya után | repedt falak és pajzsos őrök áttörése; a korai pályák titkai |

- A korábbi pályák felső útjainak egy része szándékosan csak
  képességgel érhető el — ez adja a visszatérési okot (a csillag- és
  liliomgyűjtés mellé).
- A képességek minden nehézségen azonos ponton nyílnak; a ★3 időcélok
  képesség nélküli futásra vannak hangolva, képességgel könnyebbek —
  ez szándékos jutalom.

## 7. Mini-boss: a kapu kapitánya

- Minden pálya végén, a célkapu előtt egy **captain** (már létező típus):
  több életerő, pajzsolás, egy saját támadásminta.
- **A kapitányt le kell győzni — a kapu csak akkor nyílik, kikerülni
  nem lehet** (Levi döntése, 2026-12-30). Taktika viszont szabadon
  választható:
  - a felső útról / teraszról érkezve magasabbról támadni;
  - környezeti elemeket használni (felborítható tüzes üst, elvágható
    láncú csillár, guruló hordó);
  - csapdába csalni (fűrész, tüskés árok vonalába terelni);
  - lopakodva meglepetés-ütéssel nyitni (főleg a 9. pálya ködjében).
- Pályánként más fegyver/skin ugyanarra a vázra (íjász-kapitány a 2.-on,
  brute-kapitány az 5.-ön, jeges kapitány a 4.-en stb.).
- Nehézség: KÖNNYŰN 1 támadásminta, NORMÁLON 2, NEHÉZEN 3 fázis
  (fél élettől gyorsul).
- A 10. pályán kettős kapitány + a kapu hullórostélya a zárópróba.

## 8. Gyűjthetők és történet

- **Arany liliom**: pályánként 3–5 (nehézség szerint, lásd 3.2), zömük
  a felső úton és a titkos kamrákban. Összesen ~40.
- **Naplóoldalak**: pályánként 1, az antihős történetét mesélik;
  a főmenüből visszanézhetők („Napló" pont — illeszkedik a HUD-stílushoz).
- **Kozmetikai jutalom**: minden 10 liliom után új köpenyszín a hősnek
  (bordó → fekete → arany szegélyű). Nincs fizetőfal, nincs prémium.

## 9. Napi kihívás (Levi döntése, 2026-12-30: legyen)

- Minden nap egy **fix seedű kihíváspálya**: a generátor az adott nap
  dátumából képzett seeddel épít pályát, így aznap mindenkinek ugyanaz
  a felállás jut. A pálya a 10 biome közül rotációban kerül sorra.
- Csak időre megy: a napi képernyő mutatja a saját legjobb időt és a
  teljesítést; külön csillag nem jár érte, de a teljesítés **napi
  jelvényt** ad, a főmenüben gyűlik (sorozat-számlálóval: hány napja
  tart a széria).
- Nehézség: a játékos beállított nehézsége érvényes rá.
- Mentés: `daily_last_date`, `daily_best_<biome>`, `daily_streak` —
  dátumváltáskor a régi jelvény megmarad, a széria csak kihagyott
  napnál nullázódik.
- Technika: a meglévő seedelt generátor adja, új pályaépítő nem kell;
  a napi seed képlete: év × 10000 + hónap × 100 + nap, a pálya-seed
  képletébe (BASE_SEED / RUN_SEED_STRIDE) illesztve.

## 10. Lebontás nehézségi szintenként

A meglévő skálázás (életerő, sebességek) mellé az új rendszerek:

| Rendszer | KÖNNYŰ | NORMÁL | NEHÉZ |
| --- | --- | --- | --- |
| Őrök száma | alap (recept szerint) | +20% | +40%, több íjász |
| Checkpoint-távolság | ~125 m | ~175 m (jelenlegi) | ~250 m |
| ★3 időcél szorzó | 1,25 × par | 1,0 × par | 0,9 × par |
| ★3 hibátlan feltétel | kell (időcéllal együtt) | kell (időcéllal együtt) | kell (időcéllal együtt) |
| Felső út | lásd 3.2 táblázat | lásd 3.2 | lásd 3.2 |
| Kapitány fázis | 1 | 2 | 3 |
| Titkos pontok pályánként | 2 | 2 | 3 |
| Napi kihívás | saját nehézség | saját nehézség | saját nehézség |

„Par" idő irányérték: pályahossz ÷ 4,5 m/s átlagtempó (harcokkal,
ugrásokkal). Pontos értékeket telefonos playteszt után kell rögzíteni —
a táblázat 11. pontjában pályánként irányérték szerepel.

## 11. Lebontás pályánként

Minden pályánál: hossz (kódból), gimmick, felső út, titkok, kapitány,
★3 par-idő irányérték (NORMÁL). A par-idő képlete: hossz ÷ 4,5 m/s.

| # | Pálya (téma) | Hossz | Gimmick | Kapitány | Par (N) |
| --- | --- | --- | --- | --- | --- |
| 1 | Várudvar | 750 m | — | kardos, 1 minta | ~2:50 |
| 2 | Királyi Kertek | 800 m | sövénykapuk | íjász-kapitány | ~3:00 |
| 3 | Sas-szirt | 850 m | széllökések | felderítő-kapitány (gyors) | ~3:10 |
| 4 | Dermedt Bástya | 900 m | jég, olvadó hidak | jeges brute | ~3:20 |
| 5 | Vaskohó | 950 m | láva-/gőzoszlopok | brute-kapitány | ~3:35 |
| 6 | Szélmalom-völgy | 1000 m | lapát-platformok | kardos, pajzzsal | ~3:45 |
| 7 | Katakombák | 1050 m | sötétség/fáklya | gyors, sötétből támad | ~3:55 |
| 8 | Árnyékszurdok | 1100 m | omladozó elemek | íjász-kapitány a viadukton | ~4:05 |
| 9 | Feketeerdő | 1200 m | köd/lopakodás | brute + íjász kíséret | ~4:30 |
| 10 | Korona Citadellája | 1300 m | vegyes + trebuchet | kettős kapitány | ~4:50 |

Pályánkénti tartalomlista (minden pályára egyformán):
- felső út a 3.3 táblázat szerinti formában, checkpointonkénti váltópontokkal;
- 2 titkos pont (4. pont), 1 naplóoldal, 3–5 liliom (nehézség szerint);
- 1 kapitány a kapu előtt — legyőzése kötelező (7. pont), taktika szabad;
- gimmick-szegmensek a pálya középső 60%-ában (az első és utolsó
  ~150 m mindig „tiszta" tanuló-/zárószakasz).

## 12. Technikai megvalósítás és teszt

- **Generátor**: a szegmensépítő új szegmensmezői: `upper` (felső szint
  típusa), `secret` (titkos pont), `gimmick` (tematikus elem). A receptek
  a `stage_layouts.gd`-ben bővülnek, a hosszok nem változnak.
- **Mentés**: új kulcsok alapértékkel (`stars`, `star3_time`,
  `star3_flawless`, `lilies`, `pages`, `abilities`, `best_times`,
  `daily_*`) — régi mentés betöltése nem törhet el.
- **Smoke-tesztek**: a meglévő 30 pálya/nehézség kombináció mellé:
  felső út folyamatossága szegmenshatárokon, minden checkpointnál van
  lejárat, titkos pontok elérhetők (képességgel), kapitány minden
  pályán spawnol és a kapu a legyőzéséig zárva marad, napi seed
  dátumonként determinisztikus.
- **Teljesítmény**: új elemek csak a meglévő készletből vagy instancelt
  másolatból; pályánként mért FPS nem romolhat a jelenlegihez képest
  (Levi telefonja a mérce: SM-A576B).
- **APK-méret**: új vizuális elem pályánként max +2; textúrák a meglévő
  atlaszokba, külön nagy felbontású újak nélkül.

## 13. Ütemezés (javasolt sorrend)

| Fázis | Tartalom | Méret |
| --- | --- | --- |
| 1 | Csillagrendszer (★3 kettős feltétellel) + pályaösszesítő + mentésbővítés | közepes |
| 2 | Két útvonal prototípus az 1. pályán, telefonos próba | közepes |
| 3 | Két útvonal a többi 9 pályára + liliomok, naplóoldalak | nagy |
| 4 | Nézetváltás-titkok + gimmickek pályánként | nagy |
| 5 | Képességek (dupla ugrás, dash, pajzstörés) + kapitány-fázisok és -taktikák | közepes |
| 6 | Kombó/pontszám + napi kihívás | kicsi–közepes |

Minden fázis végén: QA/debug APK telefonos próbára, csak utána jön
a következő fázis. Push/merge/Play a szokásos rend szerint, Levi szavára.

## 14. Levi döntései (2026-12-30) — végleges

1. **★3 feltétel**: mindennek teljesülnie kell — időcél **és** hibátlan
   futás együtt; nem lesz 4. csillag. (→ 2. pont)
2. **Felső út 3D-ben**: terasz — fel lehet menni rá, de a továbbhaladás
   az alsó útra vezet vissza. (→ 1. és 3. pont)
3. **Napi kihívás**: legyen. (→ 9. pont)
4. **Kapitány**: le kell győzni, a kapu addig nem nyílik; taktikázni
   (környezet, magasút, lopakodó nyitás, csapdába csalás) lehet.
   (→ 7. pont)

Nyitott kérdés nem maradt; a terv ezzel kész a megvalósításra,
fázisonként, Levi további szava szerint.
