extends Control
# The antihero's journal: ten pages, one hidden on every stage, and how many
# golden lilies he still needs for the next cape. Opened from the title page.

signal back_pressed

const Progress = preload("res://scripts/progress.gd")
const StageGenerator = preload("res://scripts/stage_generator.gd")
const LILY := preload("res://assets/ui/hud/icon_lily.png")
const INK := Color("#2b1c14")
# [title, text], both keys of assets/text/words.csv.
const PAGES := [
    ["Miért nem sietnek",
        "Azt mondják, szörny jön a Citadella felé. Engem várnak, csak nem tudják. A kincstárhoz vezető utat őrzik, sorfalat álltak, íjászokat tettek a tetőkre. Én a régi zarándokúton jövök, ahol senki sem áll őrt. Ki őrizne egy harangot? Pedig én azért jövök. A többi csak zaj. A kapunál a strázsa rám nézett, és átengedett. Szörnyet várt, nem lovagot."],
    ["A kertek emlékeznek",
        "Gyerekkoromban jártam itt utoljára. Akkor még a mieink gondozták ezeket a kerteket, és a rózsák sötétek voltak, mint a páncélunk. Most is sötétek. A kertészek változtak, a rend nem: ugyanabba a mintába ültetnek, amit anyám rajzolt a homokba. A királyság elfelejtett minket. A kertje nem. Jó érzés, hogy valami még tudja a nevünket, még ha virág is."],
    ["Első pillantás",
        "A Sas-szirtről látszik először a Citadella. Harminc éve nem láttam, és kisebb, mint emlékeztem. Vagy én nőttem meg. A harangtorony áll, a harang hallgat. Gyerekkoromban még szólt, minden hajnalban, és a mieink arra ébredtek. Most a csend az övéké. Visszaadni jöttem a hangját. Nem többet, nem kevesebbet."],
    ["Aki itt maradt",
        "A bástyán egy alak áll a kapu mellett, mozdulatlanul. Az utolsó őr a mieink közül. Amikor a többiek elmentek, ő maradt, mert esküt tett a kapura, nem a királyra. A fagy lassan vette el, de a tartását nem. Még most is úgy áll, ahogy kell. Tisztelegtem neki. Nem válaszolt. Megszoktam."],
    ["A kohó számlája",
        "A Vaskohóban tudtam meg, hová lettek a mieink kardjai. Beolvasztották őket, és láncot kovácsoltak belőlük a Citadella kapuira. Szép munka, el kell ismerni. Most az tartja zárva az ajtót, ami egykor minket védett. A kovács unokája szégyellte magát, amikor elmondta. Mondtam neki: a vas nem tehet róla."],
    ["A molnár",
        "A Szélmalom-völgyben egy molnár megállított. Nem félt. Vizet adott, kenyeret, és megkérdezte, kényelmes-e a sisak. Azt mondta, a nagyapja még hallotta a harangot, és aki hallotta, az nem felejti. Ő sem felejtette, pedig csak a meséjét ismerte. Jó volt egy ember, aki nem lépett hátra, amikor meglátott."],
    ["A hiányzó név",
        "A katakombákban a királyok nevei arannyal vannak a köveken. A mieink sírjai is itt vannak, lent, a sötét sorokban. Az ő neveiket kivakarták. Nem régen, nem a háborúban: szép, rendezett munkával, hogy senki se tudja, ki fekszik ott. Egy kő üresen maradt. A nagyapámé. Ő kongatta a harangot utoljára."],
    ["Ki törte a hidat",
        "Mindenki tudja, hogy a hidat a mieink törték össze, amikor elmentek. Én most megnéztem közelről. A követ a Citadella felől fűrészelték át, szépen, sorban, mérnöki munkával. Aki menekül, nem fűrészel. Aki azt akarja, hogy senki ne jöjjön kérdezni, az igen. A híd nem ellenünk tört el. Előttünk zárták be."],
    ["Az utolsó éjszaka",
        "Holnap elérem a Citadellát. Ülök a tűznél, és azon gondolkodom, amit egész úton nem mertem: ha visszaveszem a harangot, az leszek, akinek mondanak. Tolvaj. Szörny. Ha meg nem veszem vissza, akkor is az maradok, csak távolabb. A kétség nem old meg semmit, de legalább őszinte. Reggel eldől, mint mindig."],
    ["A harang",
        "A Citadella legmélyén nem kincs van. Egy harang. A mieink első koronájából öntötték, amikor letették a fegyvert, és béke lett. Azért szólt hajnalban, hogy emlékeztessen: a béke is munka. A királyság elvette, elhallgattatta, és azt mondta, az övé. Most itt lóg előttem, nyelve a helyén, kezem a kötélen. A döntés a tiéd."],
    ["A hang nyomában",
        "A harang szólt, és valaki a tengeren túl válaszolt rá. Egyetlen ütés, messziről, a víz felől. A Viharkikötőben a hajósok úgy tettek, mintha nem hallanák. Egy öreg matróz mégis megszólalt: apja idejében öt harang volt, öt helyen, és egymásnak feleltek. A többit elvitték hajóval, éjjel. A rakjegyzéket megtaláltam. Az első állomás: a homok."],
    ["Amit a homok őriz",
        "A bazárban mindent árulnak, csak választ nem. Végül egy szőnyegszövő nem szólt semmit, csak elém terített egy régi mintát. Anyám mintája volt, a kertből. Azt mondta, a mieink hozták ide, amikor elűzték őket, és kaptak érte vizet, házat, nevet. Nem mindenki felejtett el minket. Van, ahol csak nem kérdezte senki."],
    ["A kő visszaszól",
        "A bányában a kristály megőrzi a hangot. Ha elég mélyre mész, hallod, amit évekkel ezelőtt mondtak ott. Hallottam a bányászokat énekelni, aztán egy parancsot, aztán csendet. És alatta, egészen halkan, egy harangot. A kristálylovag nem kincset őriz. Azt őrzi, hogy senki ne hallgassa végig, amit a kő tud."],
    ["Lidércfény",
        "A lápon azt mondják, a lidérc rossz útra visz. Engem egész éjjel vezettek, és reggelre egy süllyedő kápolnához értem. A harangja a vízben hevert, moha nőtte be, de amikor megkocogtattam, felelt. Az óriás nem támadt rám azonnal. Azt kérdezte, elviszem-e. Mondtam, hogy csak hallani akarom. Ezen sokáig gondolkodott."],
    ["Öt harang",
        "A Felhővárban lóg az ötödik. Innen látni, merre van a többi: a Citadella, a sivatag, a bánya, a láp, és köztük az út, amit megtettem. A Csillagőr azt mondta, azért hozták ide az utolsót, mert ide senki sem jön fel kérdezni. Feljöttem. Lent lassan hajnalodik. Ha most meghúzom a kötelet, mindenhol hallani fogják. És ezúttal mindenki tudni fogja, kié a hang."],
]

var _backdrop: TextureRect
var _shade: ColorRect
var _title: UiKit.GoldTitle
var _back: Button
var _lilies: Label
var _lily_icon: TextureRect
var _sheet: Panel
var _name: Label
var _place: Label
var _text: Label
var _tabs: Array[Button] = []
var _found := []
var open_page := 1

static func title(number: int) -> String:
    return str(TranslationServer.translate(PAGES[number - 1][0]))

func setup() -> void:
    _found = Progress.pages()
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _backdrop = UiKit.image_rect(preload("res://assets/menu/menu_key_dusk.png"), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
    add_child(_backdrop)
    _shade = ColorRect.new()
    _shade.color = Color(0.05, 0.03, 0.06, 0.66)
    _shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_shade)
    _title = UiKit.GoldTitle.new(tr("NAPLÓ"))
    add_child(_title)
    _back = Button.new()
    _back.name = "Back"
    UiKit.style_button(_back)
    UiKit.set_content(_back, preload("res://assets/ui/hud/icon_back.svg"), "", 36, 20)
    add_child(_back)
    _back.pressed.connect(func(): back_pressed.emit())
    _lily_icon = UiKit.image_rect(LILY)
    add_child(_lily_icon)
    _lilies = _label(self, 19, UiKit.CREAM)
    _lilies.name = "Lilies"
    var lilies := Progress.total_lilies()
    var cape := Progress.cape()
    _lilies.text = tr("ARANY LILIOM: %d / %d") % [lilies, Progress.STAGES * Progress.LILIES] + "\n"
    _lilies.text += tr("ÚJ KÖPENY: %d LILIOMNÁL") % Progress.CAPE_AT[cape] if cape < Progress.CAPE_AT.size() else tr("MINDEN KÖPENY A TIÉD")
    _sheet = Panel.new()
    _sheet.name = "Sheet"
    _sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _sheet.add_theme_stylebox_override("panel", UiFrame.make(Color("#ecdcb6"), Color("#cfb684"), Color("#8a6a34"), 12, 3))
    add_child(_sheet)
    _place = _label(_sheet, 17, Color("#7a4a24"))
    _name = _label(_sheet, 30, INK)
    _name.name = "Name"
    _text = _label(_sheet, 22, INK)
    _text.name = "Text"
    _text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    for number in range(1, PAGES.size() + 1):
        var tab := Button.new()
        tab.name = "Page%d" % number
        tab.disabled = number not in _found
        add_child(tab)
        _tabs.append(tab)
        tab.pressed.connect(show_page.bind(number))
    show_page(_found[-1] if not _found.is_empty() else 0)
    resized.connect(_arrange)
    _arrange()

func _label(where: Control, font_size: int, tint: Color) -> Label:
    var label := Label.new()
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    UiKit.style_label(label, font_size, tint, UiKit.STRONG if font_size != 22 else UiKit.TEXT)
    if tint != UiKit.CREAM: # Ink on paper needs no outline.
        label.add_theme_constant_override("outline_size", 0)
        label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    where.add_child(label)
    return label

# 0: nothing found yet.
func show_page(number: int) -> void:
    open_page = number
    if number > 0:
        _place.text = StageGenerator.title(number)
        _name.text = title(number)
        _text.text = tr(PAGES[number - 1][1])
    else:
        _place.text = ""
        _name.text = tr("MÉG NINCS NAPLÓOLDALAD")
        _text.text = tr("Minden pályán egy oldal vár, a felső úton. Keresd meg mindet!")
    for index in range(_tabs.size()):
        var tab := _tabs[index]
        UiKit.style_button(tab, 24, index + 1 == number)
        if tab.disabled:
            UiKit.set_content(tab, preload("res://assets/ui/hud/icon_lock.svg"), "", 28, 20)
        else:
            tab.text = str(index + 1)
    if is_inside_tree():
        _arrange()

func _arrange() -> void:
    var safe := UiKit.safe_rect(get_viewport())
    var upright := UiKit.is_upright(safe.size)
    _backdrop.position = Vector2.ZERO
    _backdrop.size = size
    _shade.size = size
    var left := safe.position.x + 36.0
    var top := safe.position.y + 28.0
    _back.position = Vector2(left, top)
    _back.size = Vector2(64, 64)
    _title.arrange(Rect2(safe.get_center().x - 160, top - 6, 320, 72), 42)
    _lilies.reset_size()
    _lilies.position = Vector2(safe.end.x - 36 - _lilies.size.x, top + (84 if upright else 4))
    _lily_icon.size = Vector2(56, 56)
    _lily_icon.position = _lilies.position + Vector2(-66, 0)
    var columns := 5 if upright else 3
    var rows := ceili(_tabs.size() / float(columns))
    var gap := 14.0
    var tab := Vector2((safe.size.x - 72.0 - gap * 4) / 5, 76) if upright else Vector2(84, minf(92.0, (safe.end.y - top - 92.0 - 28.0 - gap * (rows - 1)) / rows))
    var origin := Vector2(left, top + (168.0 if upright else 92.0))
    for index in range(_tabs.size()):
        _tabs[index].position = origin + Vector2(index % columns, index / columns) * (tab + Vector2(gap, gap))
        _tabs[index].size = tab
    var corner := origin + (Vector2(0, (tab.y + gap) * rows + 8) if upright else Vector2((tab.x + gap) * columns + 14, 0))
    _sheet.position = corner
    _sheet.size = Vector2(safe.end.x - 36, safe.end.y - 28) - corner
    var edge := 34.0
    var width := _sheet.size.x - edge * 2
    _place.position = Vector2(edge, 24)
    _name.position = Vector2(edge, 48)
    # The largest letters the page has room for.
    var room := _sheet.size.y - 112.0 - 24.0
    for letters in range(28, 13, -1):
        var height: float = UiKit.TEXT.get_multiline_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, width, letters).y
        _text.add_theme_font_size_override("font_size", letters)
        if height * 1.15 <= room:
            break
    _text.position = Vector2(edge, 112)
    _text.size = Vector2(width, room)
