# Bővítési terv — érdekesebb és hosszabb AntiKnight

Készült: 2026-12-30 · Állapot: Levi döntéseivel véglegesítve (14. pont),
a számok a mai kódhoz igazítva (0.1.0)
Cél: a játék legyen hosszabb és érdekesebb anélkül, hogy a teljesítmény
(telefonon mért FPS, ~131 MB csomagméret) romlana.

## 0. Kiindulás (ellenőrzött állapot a kódból)

- 10 pálya, minden indításkor seedelt sorrendben összerakott darabokból.
  Az 1. pálya építője `scripts/side_course.gd`, a 2–10.-é
  `scripts/side_world_course.gd`. **Az új tartalom ide kerül**; a régi,
  25 m-es szegmensű `stage_layouts.gd` már nem ezeket a pályákat adja.
- Hossz: könnyű 225–498 m, normál 320–697 m, nehéz 425–896 m (11. pont).
- 3 nehézségi szint: **KÖNNYŰ (0) · NORMÁL (1) · NEHÉZ (2)**.
  Már most skálázódik: játékos-életerő, ellenfél-életerő szorzó,
  mozgó hidak/platformok sebessége és útja, veszélyek (fűrész stb.) periódusa.
- 5 ellenféltípus: guard (kardos őr), scout (felderítő), archer (íjász),
  brute (nehéz őr), captain (kapitány).
- Tempó: a hős legfeljebb 4,5 m/s (3D), illetve 4,2 m/s (2D).
- Meglévő rendszerek: checkpoint-zászlók (1. pálya ~49 m, a többi ~78 m), mozgó platformok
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

Pályánként 3 csillag szerezhető; a mentés tárolja, a pályaválasztó mutatja.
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
- **Elágazás és összeérés**: minden checkpointnál van fel- és
  lejárat (létra, mozgó lift-platform, leomlott falrés, kötélhíd), így
  az útvonal szakaszonként szabadon váltható. Leesés a felső útról nem
  halál: az alsó útra esik a játékos (sebzés nélkül, csak időveszteség).
- **Generátor**: a pályaépítő a darabokhoz (`PIECES`) felső szintet
  is épít, ahol a darab engedi; a felső út folyamatossága
  a darabok határán ellenőrzött (smoke-teszt, lásd 12. pont).
- **Nézet**: a két út oldalnézetben teljes; third-personben a felső út
  ugyanazon a helyen **teraszként** jelenik meg: fel lehet menni rá
  (kilátás, liliom, távoli kapcsoló), de a továbbhaladás az alsó útra
  visszavezetve történik (Levi döntése, 2026-12-30).

- **Kamera** (Levi döntése): az a szint van középen, amelyiken a hős jár, a
  másik kicsúszik; csak minimális eltérés jelzi, hogy nem a fő úton vagyunk.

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
  a napi seed képlete: év × 10000 + hónap × 100 + nap, a `compose()`
  seed-paramétereként átadva.

## 10. Lebontás nehézségi szintenként

A meglévő skálázás (életerő, sebességek) mellé az új rendszerek:

| Rendszer | KÖNNYŰ | NORMÁL | NEHÉZ |
| --- | --- | --- | --- |
| Őrök száma (már kész, marad) | 1,0× | 1,6× | 2,4× |
| Checkpoint-távolság (marad) | 49 / 78 m | 49 / 78 m | 49 / 78 m |
| ★3 időcél szorzó | 1,25 × par | 1,0 × par | 0,9 × par |
| ★3 hibátlan feltétel | kell (időcéllal együtt) | kell (időcéllal együtt) | kell (időcéllal együtt) |
| Felső út | lásd 3.2 táblázat | lásd 3.2 | lásd 3.2 |
| Kapitány fázis | 1 | 2 | 3 |
| Titkos pontok pályánként | 2 | 2 | 3 |
| Napi kihívás | saját nehézség | saját nehézség | saját nehézség |

A par kezdőértéke: hossz ÷ 2,5 m/s. (A korábbi 4,5 m/s a hős végsebessége,
azzal megállás és harc nélkül sem lenne teljesíthető.) Végleges értéket
telefonos próba után kap; egy helyen, állandóként álljon a kódban.

## 11. Lebontás pályánként

Hossz a kódból (könnyű / normál / nehéz), időcél = hossz ÷ 2,5 m/s × a 10. pont
szorzója.

| # | Pálya | Hossz (m) | Időcél K / N / NE | Gimmick | Kapitány |
| --- | --- | --- | --- | --- | --- |
| 1 | Várudvar | 225 / 320 / 425 | 1:52 / 2:08 / 2:33 | — | kardos, 1 minta |
| 2 | Királyi Kertek | 342 / 479 / 616 | 2:51 / 3:12 / 3:42 | sövénykapuk | íjász-kapitány |
| 3 | Sas-szirt | 394 / 552 / 709 | 3:17 / 3:41 / 4:15 | széllökések | felderítő-kapitány (gyors) |
| 4 | Dermedt Bástya | 384 / 538 / 691 | 3:12 / 3:35 / 4:09 | jég, olvadó hidak | jeges brute |
| 5 | Vaskohó | 412 / 577 / 742 | 3:26 / 3:51 / 4:27 | láva-/gőzoszlopok | brute-kapitány |
| 6 | Szélmalom-völgy | 410 / 574 / 738 | 3:25 / 3:50 / 4:26 | lapát-platformok | kardos, pajzzsal |
| 7 | Katakombák | 448 / 627 / 806 | 3:44 / 4:11 / 4:50 | sötétség/fáklya | gyors, sötétből támad |
| 8 | Árnyékszurdok | 466 / 652 / 839 | 3:53 / 4:21 / 5:02 | omladozó elemek | íjász-kapitány a viadukton |
| 9 | Feketeerdő | 488 / 683 / 878 | 4:04 / 4:33 / 5:16 | köd/lopakodás | brute + íjász kíséret |
| 10 | Korona Citadellája | 498 / 697 / 896 | 4:09 / 4:39 / 5:23 | vegyes + trebuchet | kettős kapitány |

Pályánkénti tartalomlista (minden pályára egyformán):
- felső út a 3.3 táblázat szerinti formában, checkpointonkénti váltópontokkal;
- 2 titkos pont (4. pont), 1 naplóoldal, 3–5 liliom (nehézség szerint);
- 1 kapitány a kapu előtt — legyőzése kötelező (7. pont), taktika szabad.
  Ma csak a 10. pályán van (`THRONE`), a kapuzár is csak ott él; ezt kell
  mind a tízre kiterjeszteni;
- gimmick-szegmensek a pálya középső 60%-ában (az első és utolsó
  20% mindig „tiszta" tanuló-/zárószakasz).

## 12. Technikai megvalósítás és teszt

- **Generátor**: a pályaleírás új mezői: `upper` (felső szint
  típusa), `secret` (titkos pont), `gimmick` (tematikus elem), a
  `side_course.gd` és a `side_world_course.gd` darabjainál. A hosszok nem
  változnak.
- **Mentés**: új kulcsok alapértékkel (`stars`, `star3_time`,
  `star3_flawless`, `lilies`, `pages`, `abilities`, `best_times`,
  `daily_*`) — régi mentés betöltése nem törhet el.
- **Smoke-tesztek**: a meglévő 30 pálya/nehézség kombináció mellé:
  felső út folyamatossága a darabok határán, minden checkpointnál van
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
| Később | Mentés a telefon tárhelyére, a mentésben dátum és idő (Levi kérése, 2026-12-30; felhő egyelőre nem). Az állás már most is magától mentődik (`progress.gd`), időbélyeg még nincs benne | kicsi |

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
