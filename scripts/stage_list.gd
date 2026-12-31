extends RefCounted
# What each stage is called and holds. Apart from the generator, which brings
# in the whole world art: the title page, its journal and the daily page need
# only the names, and must open at once.

# Authored layouts: geometry and encounter placement differ, not only the palette.
const STAGES := [
    {"name":"VÁRUDVAR", "part":"A BELSŐ KAPU", "aim":"", "width":20.0, "gaps":[], "color":Color("#789482"), "sky":Color("#6a9bbe"), "enemies":[["guard",-4,6],["scout",4,24],["guard",0,35]]},
    {"name":"A KIRÁLYI KERTEK", "part":"AZ ELVESZETT ÖSVÉNY", "aim":"TALÁLD MEG AZ ÖSVÉNYT", "width":14.0, "gaps":[8,27], "color":Color("#7894a5"), "sky":Color("#7cacca"), "enemies":[["guard",-4,1],["archer",3,20],["scout",-3,35]]},
    {"name":"SAS-SZIRT", "part":"A MÉLYSÉG FELETT", "aim":"JUSS ÁT A SZAKADÉKON", "width":18.0, "gaps":[], "color":Color("#649970"), "sky":Color("#8db8a6"), "enemies":[["scout",-5,0],["scout",5,20],["brute",0,36]]},
    {"name":"DERMEDT BÁSTYA", "part":"A JÉGKAPU", "aim":"NYISD MEG A JÉGKAPUT", "width":16.0, "gaps":[10,28], "color":Color("#b1d3dc"), "sky":Color("#b7d7ef"), "enemies":[["archer",-5,4],["guard",4,21],["scout",-4,35]]},
    {"name":"VASKOHÓ", "part":"A TŰZ NEGYEDE", "aim":"JUSS ÁT A KOHÓN", "width":18.0, "gaps":[27], "color":Color("#b1886e"), "sky":Color("#c99781"), "enemies":[["brute",-4,0],["archer",5,21],["brute",-4,36]]},
    {"name":"SZÉLMALOM-VÖLGY", "part":"AZ OSTROM ELŐTT", "aim":"HALADJ A FALU FELÉ", "width":18.0, "gaps":[9,29], "color":Color("#b6a47e"), "sky":Color("#8caca6"), "enemies":[["scout",5,0],["guard",-4,20],["archer",4,36]]},
    {"name":"AZ ELFELEDETT KATAKOMBÁK", "part":"A HOLTAK ÚTJA", "aim":"TALÁLD MEG A KIJÁRATOT", "width":16.0, "gaps":[], "color":Color("#aa9a86"), "sky":Color("#a1b4cd"), "enemies":[["archer",-5,0],["brute",4,19],["archer",-4,37]]},
    {"name":"ÁRNYÉKSZURDOK", "part":"A TÖRÖTT HÍD", "aim":"JUSS ÁT A HÍDON", "width":14.0, "gaps":[2,9,25,32], "color":Color("#7395b6"), "sky":Color("#91c4dd"), "enemies":[["archer",-4,-3],["scout",4,19],["guard",0,37]]},
    {"name":"FEKETEERDŐ ERŐDJE", "part":"AZ UTOLSÓ ŐRSÉG", "aim":"TÖRD ÁT AZ ŐRSÉGET", "width":18.0, "gaps":[9,27], "color":Color("#aa8bac"), "sky":Color("#b298c7"), "enemies":[["scout",-4,0],["brute",4,20],["archer",-4,36],["guard",4,36]]},
    {"name":"A KORONA CITADELLÁJA", "part":"A VÉGSŐ OSTROM", "aim":"TÖRJ BE A CITADELLÁBA", "width":22.0, "gaps":[], "color":Color("#b7a988"), "sky":Color("#9db0c4"), "enemies":[["guard",-5,2],["archer",5,20],["brute",-5,26],["captain",0,34]]},
    {"name":"VIHARKIKÖTŐ", "part":"A MÓLÓK VÉGÉN", "aim":"JUSS ÁT A KIKÖTŐN", "width":18.0, "gaps":[], "color":Color("#5f7f95"), "sky":Color("#7f8fa8"), "enemies":[["guard",-5,0],["archer",5,20],["brute",0,36]]},
    {"name":"HOMOKVÁROS", "part":"A NAGY BAZÁR", "aim":"TALÁLJ UTAT A SIVATAGBAN", "width":18.0, "gaps":[], "color":Color("#d0a262"), "sky":Color("#e8c48a"), "enemies":[["guard",-5,0],["archer",5,20],["brute",0,36]]},
    {"name":"KRISTÁLYBÁNYA", "part":"A KÉK MÉLYSÉG", "aim":"JUSS KI A BÁNYÁBÓL", "width":16.0, "gaps":[], "color":Color("#5a62b8"), "sky":Color("#4a55a0"), "enemies":[["guard",-5,0],["archer",5,20],["brute",0,36]]},
    {"name":"LÁPVILÁG", "part":"A LIDÉRCEK ÚTJA", "aim":"KELJ ÁT A LÁPON", "width":16.0, "gaps":[], "color":Color("#6b7f55"), "sky":Color("#7f9a86"), "enemies":[["guard",-5,0],["archer",5,20],["brute",0,36]]},
    {"name":"FELHŐVÁR", "part":"AZ ÉG KAPUJA", "aim":"ÉRJ FEL A FELHŐVÁRBA", "width":20.0, "gaps":[], "color":Color("#d8d4e4"), "sky":Color("#b8c4ea"), "enemies":[["guard",-5,0],["archer",5,20],["brute",0,36]]},
]

static func title(number: int) -> String:
    return str(TranslationServer.translate(STAGES[number - 1]["name"]))

# The heading on the screen: "3. PÁLYA: SAS-SZIRT – A MÉLYSÉG FELETT".
static func heading(number: int) -> String:
    return str(TranslationServer.translate("%d. PÁLYA: %s – %s")) % [number, title(number), TranslationServer.translate(STAGES[number - 1]["part"])]

static func aim(number: int) -> String:
    return str(TranslationServer.translate(STAGES[number - 1]["aim"]))
