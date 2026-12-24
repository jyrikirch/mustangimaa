extends SceneTree
## Lint step: loads every GDScript under res://src and res://tools and fails when one does not parse.
## The project treats warnings as they are configured in project.godot; a parse error is always fatal.
## Usage: godot --headless --path . -s res://tools/ci/check_scripts.gd

const ROOTS := ["res://src", "res://tools", "res://tests/unit"]


func _initialize() -> void:
	var bad := 0
	var count := 0
	for root in ROOTS:
		for path in _scripts(root):
			count += 1
			var script := load(path) as GDScript
			if script == null or not script.can_instantiate():
				bad += 1
				printerr("does not parse: ", path)
	print("checked %d scripts, %d with errors" % [count, bad])
	quit(1 if bad > 0 else 0)


func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out
