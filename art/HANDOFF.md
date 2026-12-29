# Grafikai átadás · 1–3. pálya

Oldalnézet `art/astra-stage1-side-pass` · alap `f9439cd` · szerződés a main `f02a5c9` verziójából.

## Kész

[Oldalnézeti render](renders/stage1_side/stage1_courtyard_side.png) · [Karakterlap](renders/stage1_side/stage1_characters.jpg) · [Blender-jelenet](source/world/stage1_courtyard_side.blend)

A 20 modell mindegyikéhez azonos nevű forrás, export és átlátszó render tartozik. A források az `art/source/world/` mappában vannak, a hős az `art/source/knight_study.blend` fájlban. Az exportok az `assets/models/`, a képek az `art/renders/stage1_side/` mappába kerültek.

| Modell | Háromszög |
|---|---:|
| stage1_wall_ashlar | 3502 |
| stage1_wall_arcade | 4744 |
| stage1_wall_end | 2182 |
| stage1_wall_stairs | 2766 |
| castle_wall | 5446 |
| castle_tower | 5444 |
| fortress_gate | 24090 |
| stage1_barrel | 3612 |
| stage1_crate | 2464 |
| stage1_barricade | 4112 |
| stage1_banner | 1824 |
| stage1_cypress | 3442 |
| stage1_flowerbed | 3450 |
| stage1_brazier | 1608 |
| knight_study | 8676 |
| enemy_guard | 3764 |
| enemy_scout | 3764 |
| enemy_brute | 3816 |
| enemy_archer | 3898 |
| enemy_captain | 3876 |

A járószinthez az alapzatot 3,12 m-rel lejjebb tedd. A négy előtérmodul szélessége sorrendben 4, 4, 2 és 3 m, mélysége 2 m. A lépcső felső síkja 3,12 m. A kapu 21 × 11 × 6 m.

A bemutatójelenet 129 436 háromszög. Meleg napfényt, hidegebb égfényt és a meglévő panorámát használja. A kard és a pajzs külön modell maradt. Mind a hat új karakterhez öt animáció tartozik.

## Ellenőrzés és nyitott hiba

A Blender 4.3.2 mind a 21 forrást megnyitotta. Godot 4.7.2 alatt külön projektmásolatban ellenőriztem a méreteket, talppontokat és animációkat. A side_sample_smoke, side_view_smoke, first_course_smoke és stage_smoke sikerült, a 30 pálya-nehézség párossal együtt.

A knight_model_smoke 47. sora +Z felé várja a csapást. A szerződés −Z-t ír elő. A kardhegy helyi Z-je 0,22 s-nál −0,505 m. A régi próba ezért hibát jelez.

## Külső nézet · art/astra-biome-kits · main 00fdc9f

[Blender](source/world/stage1_third.blend) · [Kép](renders/biomes/stage1_third.png). 131 406 látható háromszög. A négy méter széles út két oldalán a meglévő falak fordulnak be. Godot 4.7.2 GLTFDocument próbán mind a hat talp Y=0, a scout 1,74 m, a többi 1,80 m. Mind a 30 klip elindult. Ellenfelekhez idle, walk, attack, hit, death. Döntött irány −Z, a teszt és a játékbeli klipváltás a kódszálé. Android-mérés még nincs.

## 2–3. pálya · megállási pont

[Készletek, fájlok, paletták és képek](KIT_MATRIX.md). 3 közös + 9 kerti + 9 szirti modell, 12 anyag. Blender 4.3.2 és Godot 4.7.2 ellenőrizve. Kód és játékjelenet változatlan. Nincs push vagy merge. A 4–10. pálya csak Levi jóváhagyásával indulhat.
