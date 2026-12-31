extends SceneTree
# English beside Hungarian: the table is complete and every screen shows it in place.

const Progress = preload("res://scripts/progress.gd")
const Generator = preload("res://scripts/stage_generator.gd")
const CaptainFall = preload("res://tests/captain_fall.gd")
const CSV := "res://assets/text/words.csv"
const Endless = preload("res://scripts/endless.gd")
const PATH := "user://reverse_platformer_progress.cfg"
const ACCENTS := "áéíóöőúüűÁÉÍÓÖŐÚÜŰ"

var english := {} # key -> English text
var failed := false

const LONG_MESSAGES := ["VALAMI REJTŐZIK ITT — VÁLTS NÉZETET!", "ÚJ KÖPENY A KÖVETKEZŐ PÁLYÁTÓL!", "TITKOS KAMRA: ÁLLJ AZ AJTÓBA!", "ELŐBB GYŐZD LE A KAPITÁNYT!", "ÜSD MEG A KART: LEZUHAN A CSILLÁR"]

func _initialize() -> void:
    call_deferred("_verify")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        failed = true
        push_error(message)
    return ok

func _verify() -> void:
    _table()
    _code_keys()
    await _switching()
    for size in [Vector2i(1920, 1080), Vector2i(1080, 2160)]:
        root.size = size
        await _screens(" at %s" % size)
    DirAccess.remove_absolute(PATH)
    if failed:
        quit(1)
        return
    print("LANGUAGE_SMOKE_OK: %d texts in both languages, menu, stage select, HUD, summaries and defeat in English lying down and upright, the choice is saved" % english.size())
    quit(0)

func _matches(pattern: String, text: String) -> Array:
    var regex := RegEx.create_from_string(pattern)
    return regex.search_all(text).map(func(found: RegExMatch): return found.get_string(found.get_group_count()))

func _table() -> void:
    var file := FileAccess.open(CSV, FileAccess.READ)
    _check(Array(file.get_csv_line()) == ["keys", "hu", "en"], "Unexpected columns")
    while not file.eof_reached():
        var row := file.get_csv_line()
        if row.size() == 1 and row[0] == "":
            continue
        if not _check(row.size() == 3 and row[0] != "" and row[1] != "" and row[2] != "", "Half filled row: %s" % [row]):
            continue
        _check(row[1] == row[0], "Hungarian differs from its key: %s" % row[0])
        var slots := "%[0-9.]*[sdf]"
        _check(_matches(slots, row[0]) == _matches(slots, row[2]), "Placeholders differ: %s" % row[0])
        english[row[0]] = row[2]
    # The imported table must be the one in the CSV.
    TranslationServer.set_locale("en")
    for key: String in english:
        _check(str(TranslationServer.translate(key)) == english[key], "Not imported: %s" % key)

func _code_keys() -> void:
    for name in DirAccess.get_files_at("res://scripts"):
        if name.ends_with(".gd"):
            var source := FileAccess.get_file_as_string("res://scripts/" + name)
            for key: String in _matches("(?:\\btr|TranslationServer\\.translate)\\(\"((?:[^\"\\\\]|\\\\.)*)\"", source):
                _check(english.has(key.c_unescape()), "%s: not in the table: %s" % [name, key])
    for stage: Dictionary in Generator.STAGES:
        for field in ["name", "part", "aim"]:
            _check(stage[field] == "" or english.has(stage[field]), "Stage text not in the table: %s" % stage[field])

func _frames(count := 4) -> void:
    for index in range(count):
        await process_frame

func _open(scene: String) -> Node:
    var node: Node = load("res://scenes/%s.tscn" % scene).instantiate()
    root.add_child(node)
    await _frames()
    return node

func _close(node: Node) -> void:
    paused = false
    node.queue_free()
    await _frames(2)

func _save(values: Dictionary) -> void:
    var file := ConfigFile.new()
    for key: String in values:
        file.set_value("progress", key, values[key])
    file.save(PATH)

func _switching() -> void:
    _save({"unlocked_stage": 4, "difficulty": 2, "stars": [7, 3, 1]})
    _check(Progress.language() == "" and Progress.unlocked_stage() == 4 and Progress.difficulty() == 2, "An old save did not load")
    var title = await _open("title")
    _check(TranslationServer.get_locale() == "en" and title._play.text == "CONTINUE: STAGE 4", "Without a saved choice the launch language stays")
    title.language_button.pressed.emit()
    await _frames()
    _check(Progress.language() == "hu" and title._play.text == "FOLYTATÁS: 4. PÁLYA", "Switching to Hungarian")
    await _close(title)
    TranslationServer.set_locale("en")
    title = await _open("title")
    _check(title._play.text == "FOLYTATÁS: 4. PÁLYA", "The saved language was not restored")
    title.language_button.pressed.emit()
    await _frames()
    _check(Progress.language() == "en" and title._play.text == "CONTINUE: STAGE 4", "Switching to English")
    _check(Progress.unlocked_stage() == 4 and Progress.difficulty() == 2 and Progress.stars(1) == 7, "Saving the language dropped a key")
    _save({"language": 5})
    _check(Progress.language() == "", "A broken language value must be ignored")
    await _close(title)

func _screens(tag: String) -> void:
    TranslationServer.set_locale("en")
    for level in range(3):
        _save({"unlocked_stage": 6, "difficulty": level, "language": "en", "stars": [7, 3, 1, 5, 7]})
        var menu = await _open("title")
        _read(menu, "menu %d" % level + tag)
        var slot := _box(menu.sound_button)
        _check(menu.get_viewport_rect().encloses(slot), "The sound button is off screen" + tag)
        for other: Control in [menu._star_total, menu._play, menu._stages, menu.journal_button, menu.difficulty_button, menu.language_button, menu._title.front]:
            _check(not slot.intersects(_box(other)), "The sound button is covered by %s" % other.name + tag)
        menu.stage_panel.visible = true
        await _frames()
        _read(menu.stage_panel, "stage select %d" % level + tag)
        menu.stage_panel.visible = false
        menu.smithy_button.pressed.emit()
        await _frames()
        _read(menu.smithy, "smithy %d" % level + tag)
        await _close(menu)
    _save({"unlocked_stage": 10, "difficulty": 1, "language": "en"})
    for number in [2, 7, 9]:
        var stage = await _open("stage%d" % number)
        for message in ["FLAME BLADE: DOUBLE DAMAGE", "WINGED BOOTS: FASTER STRIDE"]:
            stage._pulse_status(message, 5.0)
            await _frames()
            _read(stage.get_node("UI"), "HUD %d" % number + tag)
        # The longest messages stay between the bars and the buttons.
        for language in ["hu", "en"]:
            TranslationServer.set_locale(language)
            for key in LONG_MESSAGES:
                stage._pulse_status(tr(key), 5.0)
                await _frames()
                var ink := _ink(stage.status_label)
                _check(stage.get_viewport().get_visible_rect().encloses(ink), "\"%s\" runs off the screen" % tr(key) + tag)
                for button in ["ViewMenu", "PauseMenu"]:
                    _check(not ink.intersects(_box(stage.controls.get_node(button))), "\"%s\" lies on %s" % [tr(key), button] + tag)
                _check(stage.status_label.get_theme_font_size("font_size") >= 28, "\"%s\" is too small" % tr(key) + tag)
        stage._open_stage_panel()
        await _frames()
        _read(stage.stage_panel, "pause %d" % number + tag)
        stage._close_stage_panel()
        stage._open_pause()
        await _frames()
        _read(stage.pause_panel, "missions %d" % number + tag)
        await _close(stage)
    for number in [2, 10, 9]:
        var stage = await _open("stage%d" % number)
        if number == 9:
            stage._on_player_died()
        else:
            CaptainFall.now(self)
            stage._on_goal_body_entered(stage.player)
        await create_timer(1.0).timeout
        _read(stage.get_node("UI"), ("defeat" if number == 9 else "summary %d" % number) + tag)
        await _close(stage)
    Endless.start()
    var run = await _open("stage3")
    _read(run.get_node("UI"), "endless HUD" + tag)
    run._on_player_died()
    await create_timer(1.0).timeout
    _read(run.get_node("UI"), "endless end" + tag)
    await _close(run)
    Endless.stop()

func _box(control: Control) -> Rect2:
    return control.get_global_transform() * Rect2(Vector2.ZERO, control.size)

# The area the glyphs cover, which may be smaller than the control.
func _ink(control: Control) -> Rect2:
    var text: String = control.text
    var font := control.get_theme_font("font")
    var size := control.get_theme_font_size("font_size")
    var wide := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
    var high := minf(control.size.y, size * (text.count("\n") + 1))
    var at := (control.size - Vector2(wide, high)) * 0.5
    if control is Label:
        if control.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
            at.x = 0.0
        elif control.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
            at.x = control.size.x - wide
        if control.vertical_alignment == VERTICAL_ALIGNMENT_TOP:
            at.y = 0.0
    return control.get_global_transform() * Rect2(at, Vector2(wide, high))

# Every text on screen: English, inside its holder and the screen, clear of the others.
func _read(node: Node, where: String) -> void:
    var view := root.get_visible_rect().grow(1.0)
    var seen: Array = []
    for control: Control in node.find_children("*", "Control", true, false):
        if not (control is Label or control is Button) or not control.is_visible_in_tree() or control.text == "" or control.modulate.a < 0.1:
            continue
        var text: String = control.text
        for letter in ACCENTS:
            if not _check(not text.contains(letter), "%s: Hungarian text: %s" % [where, text]):
                break
        _check(not english.has(text) or english[text] == text, "%s: untranslated: %s" % [where, text])
        var ink := _ink(control)
        _check(view.encloses(ink), "%s: off screen: %s %s" % [where, text, ink])
        var holder := control.get_parent()
        while holder != node and not (holder is Button or holder is Panel or holder is PanelContainer):
            holder = holder.get_parent()
        if holder != node:
            _check(_box(holder).grow(1.0).encloses(ink), "%s: spills out of %s: %s" % [where, holder.name, text])
        var parent := control.get_parent()
        if parent is UiKit.GoldTitle and control == parent.back:
            continue
        for other: Array in seen:
            var common := ink.intersection(other[1])
            _check(common.size.x < 2.0 or common.size.y < 6.0, "%s: \"%s\" runs into \"%s\"" % [where, text, other[0]])
        seen.append([text, ink])
