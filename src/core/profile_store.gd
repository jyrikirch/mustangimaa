extends RefCounted
## FR-021..FR-024: one JSON file per profile in the save folder, written via a temporary file and renames,
## the previous version kept as <id>.json.bak. Broken files are renamed to .rikutud, never deleted.

const Schema = preload("res://src/core/profile_schema.gd")

const BAD_SUFFIX := ".rikutud"

var dir := ""


func _init(save_dir: String) -> void:
	dir = save_dir


static func folder_writable(path: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(path) != OK and not DirAccess.dir_exists_absolute(path):
		return false
	var probe := path + "/.kirjutustest"
	var f := FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(probe)
	return true


func main_path(id: String) -> String:
	return "%s/%s.json" % [dir, id]


## Profile ids found in the folder: every *.json, plus a backup whose main file is missing
## (a save interrupted between the two renames).
func candidate_ids() -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var id := ""
		if f.ends_with(".json"):
			id = f.trim_suffix(".json")
		elif f.ends_with(".json.bak") and not FileAccess.file_exists("%s/%s" % [dir, f.trim_suffix(".bak")]):
			id = f.trim_suffix(".json.bak")
		if id != "" and not out.has(id):
			out.append(id)
	out.sort()
	return out


## Loads one profile: {profile, from_backup} or {} when neither file is usable.
func load_profile(id: String) -> Dictionary:
	var main := main_path(id)
	var p := _read(main)
	if not p.is_empty():
		return {"profile": p, "from_backup": false}
	p = _read(main + ".bak")
	if not p.is_empty():
		return {"profile": p, "from_backup": true}
	return {}


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var size := f.get_length()
	if size > Schema.MAX_BYTES:
		f.close()
		return {}
	var bytes := f.get_buffer(size)
	f.close()
	return Schema.parse(bytes)


## FR-024 AC-2: keeps the broken files under a .rikutud name.
func quarantine(id: String) -> void:
	var main := main_path(id)
	for path in [main, main + ".bak"]:
		if FileAccess.file_exists(path):
			var target: String = path + BAD_SUFFIX
			var n := 1
			while FileAccess.file_exists(target):
				n += 1
				target = "%s.%d%s" % [path, n, BAD_SUFFIX]
			DirAccess.rename_absolute(path, target)


## FR-021 AC-3: write <id>.json.tmp, keep the old file as .bak, rename the new file into place.
## drop_main: the current main file is known to be broken and must not become the backup.
func save(id: String, data: Dictionary, drop_main := false) -> bool:
	var main := main_path(id)
	var tmp := main + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if FileAccess.file_exists(main):
		if drop_main:
			DirAccess.remove_absolute(main)
		else:
			if FileAccess.file_exists(main + ".bak"):
				DirAccess.remove_absolute(main + ".bak")
			DirAccess.rename_absolute(main, main + ".bak")
	return DirAccess.rename_absolute(tmp, main) == OK


func delete(id: String) -> void:
	var main := main_path(id)
	for path in [main, main + ".bak", main + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
