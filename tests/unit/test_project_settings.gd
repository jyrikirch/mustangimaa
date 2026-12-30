extends RefCounted
## Static checks of project.godot and export_presets.cfg: SEC-F-4 (no override.cfg), NFR-006 / ARCH-2 (no shader
## cache or engine log in %APPDATA%), SEC-F-7 (local save data never goes into the exe).


func test_override_cfg_is_ignored(t) -> void:
	t.check(ProjectSettings.get_setting("application/config/disable_project_settings_override") == true,
		"application/config/disable_project_settings_override=true")


func test_nothing_is_cached_or_logged_in_appdata(t) -> void:
	t.check(ProjectSettings.get_setting("rendering/shader_compiler/shader_cache/enabled") == false,
		"rendering/shader_compiler/shader_cache/enabled=false")
	t.check(ProjectSettings.get_setting("debug/file_logging/enable_file_logging") == false, "engine file logging off")
	t.check(ProjectSettings.get_setting("debug/file_logging/enable_file_logging.pc") == false,
		"engine file logging off on PC")


func test_export_excludes_local_save_data(t) -> void:
	var cfg := ConfigFile.new()
	t.check(cfg.load("res://export_presets.cfg") == OK, "export_presets.cfg loads")
	var ex := str(cfg.get_value("preset.0", "exclude_filter", ""))
	for pattern in ["save/*", "*.bak", "*.rikutud", "*.tmp", "seaded.json", "*.log", ".unit-tmp/*"]:
		t.check(ex.contains(pattern), "exclude_filter contains %s" % pattern)
