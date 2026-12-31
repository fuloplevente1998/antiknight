extends SceneTree
# Gathers one plain sample of each kind of StandardMaterial3D that the scripts
# build while the game runs, and one of each shader file, and saves them as assets/materials/looks.tscn. The
# game never loads that scene: the export finds the kinds in it and compiles
# their drawing programs beforehand, so the phone does not on the first start.
# Run: godot --headless --path . --script res://tools/collect_looks.gd

const OUT := "res://assets/materials/looks.tscn"
const Progress = preload("res://scripts/progress.gd")
var seen := {}

func _initialize() -> void:
    call_deferred("_run")

# Only switches change the program; colours, numbers and pictures do not.
func _take(mat: Material) -> void:
    if not mat is BaseMaterial3D:
        return
    var key := []
    for item: Dictionary in mat.get_property_list():
        if item["usage"] & PROPERTY_USAGE_STORAGE and item["type"] in [TYPE_BOOL, TYPE_INT] and not str(item["name"]).begins_with("resource") and item["name"] != "render_priority":
            key.append([item["name"], mat.get(item["name"])])
    if seen.has(str(key)):
        return
    var copy := StandardMaterial3D.new()
    for pair: Array in key:
        copy.set(pair[0], pair[1])
    seen[str(key)] = copy

func _shaders(folder: String) -> Array[String]:
    var found: Array[String] = []
    for file: String in DirAccess.get_files_at(folder):
        if file.ends_with(".gdshader"):
            found.append(folder.path_join(file))
    for inner: String in DirAccess.get_directories_at(folder):
        found.append_array(_shaders(folder.path_join(inner)))
    return found

func _run() -> void:
    for number in range(1, 16):
        for side: bool in [true, false]:
            Progress.visit = {"difficulty": 1, "side_view": side, "unlocked_stage": 15, "open_level": 2, "reach": [15, 15, 15]}
            var stage: Node = load("res://scenes/main.tscn" if number == 1 else "res://scenes/stage%d.tscn" % number).instantiate()
            root.add_child(stage)
            await process_frame
            for part: GeometryInstance3D in stage.find_children("*", "GeometryInstance3D", true, false):
                _take(part.material_override)
                var mesh: Mesh = part.mesh if part is MeshInstance3D else part.multimesh.mesh if part is MultiMeshInstance3D and part.multimesh else null
                if mesh:
                    for i in range(mesh.get_surface_count()):
                        _take(mesh.surface_get_material(i))
                        if part is MeshInstance3D:
                            _take(part.get_surface_override_material(i))
            stage.queue_free()
            await process_frame
    var shelf := Node3D.new()
    shelf.name = "Looks"
    var keys := seen.keys()
    keys.sort()
    for i in range(keys.size()):
        var sample := MeshInstance3D.new()
        sample.name = "Look%d" % (i + 1)
        sample.material_override = seen[keys[i]]
        shelf.add_child(sample)
        sample.owner = shelf
    # The export finds a shader file only through a material that wears it.
    for path: String in _shaders("res://assets"):
        var wears := ShaderMaterial.new()
        wears.shader = load(path)
        var flat := wears.shader.get_mode() == Shader.MODE_CANVAS_ITEM
        var sample: Node = ColorRect.new() if flat else MeshInstance3D.new()
        sample.name = path.get_file().get_basename().to_pascal_case()
        sample.set("material" if flat else "material_override", wears)
        shelf.add_child(sample)
        sample.owner = shelf
    var scene := PackedScene.new()
    scene.pack(shelf)
    print("LOOKS %d, error %d" % [shelf.get_child_count(), ResourceSaver.save(scene, OUT)])
    shelf.free()
    quit()
