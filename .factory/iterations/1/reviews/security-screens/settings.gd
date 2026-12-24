extends SceneTree
func _initialize() -> void:
	for p in ProjectSettings.get_property_list():
		var n: String = p["name"]
		if n.contains("override") or n.contains("file_logging") or n.contains("user_dir") or n.contains("shader_cache"):
			print(n, " = ", ProjectSettings.get_setting(n, null))
	quit()
