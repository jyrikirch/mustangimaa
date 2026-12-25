extends RefCounted
## The parent's settings screen (FR-025, FR-026, FR-027, FR-029), opened only through the parent gate.

const Catalog = preload("res://src/core/catalog.gd")


static func build(ui, core) -> void:
	ui.title("settings.title")
	var s: Dictionary = core.settings()
	if core.profile().is_empty():
		ui.label("settings.no_profile")
	else:
		ui.plain(ui.in_letters(core.text("settings.profile") + ": " + core.profile()["name"]))
		_pick(ui, core, "settings.age_group", "age_group", Catalog.AGE_GROUPS, "age.", s)
		_pick(ui, core, "settings.letter_case", "letter_case", Catalog.LETTER_CASES, "case.", s)
		_toggle(ui, core, "settings.read_aloud", "read_aloud", s)
		ui.label("settings.reminder")
		var r: HFlowContainer = ui.row()
		for m in core.reminder_options():
			var mm: int = m
			var b: Button = ui.button("", func(): _change(ui, core, "reminder_minutes", mm), "", r)
			b.text = core.text("settings.off") if m == 0 else "%d %s" % [m, core.text("settings.minutes")]
			b.set_meta("fid", "reminder|%d" % m)
			ui.voice(b, "settings.off" if m == 0 else ["num.%d" % m, "settings.minutes"])
			ui.select(b, int(s["reminder_minutes"]) == m)
	for key in ["volume_music", "volume_sfx", "volume_voice"]:
		ui.label("settings." + key)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.value = s[key]
		slider.custom_minimum_size = Vector2(500, 40)
		var k: String = key
		slider.value_changed.connect(func(v): core.set_setting(k, int(v)))
		ui._box.add_child(slider)
		ui.voice(slider, "settings." + key)
	_pick(ui, core, "settings.graphics", "graphics_quality", Catalog.GRAPHICS, "gq.", s)
	_toggle(ui, core, "settings.fullscreen", "fullscreen", s)
	ui.label("settings.save_dir")
	ui.plain(s["save_dir"])
	ui.label("settings.rikutud")
	_overview(ui, core)
	ui.button("common.close", func(): core.close_settings())


static func _pick(ui, core, title_key: String, key: String, ids: Array, prefix: String, s: Dictionary) -> void:
	ui.label(title_key)
	var r: HFlowContainer = ui.row()
	for id in ids:
		var v: String = id
		var b: Button = ui.button(prefix + v, func(): _change(ui, core, key, v), "", r)
		ui.select(b, s[key] == v)


static func _toggle(ui, core, title_key: String, key: String, s: Dictionary) -> void:
	ui.on_off(title_key, bool(s[key]), func(on): _change(ui, core, key, on))


static func _change(ui, core, key: String, value) -> void:
	if core.set_setting(key, value):
		ui.refresh(0.0, true)


static func _overview(ui, core) -> void:
	ui.label("settings.overview")
	for p in core.math_overview():
		var hours := int(p["total_play_time"]) / 3600
		var minutes := (int(p["total_play_time"]) % 3600) / 60
		ui.plain(ui.in_letters("%s · %s: %s · %s: %s · %s: %d · %s: %s %% · %s: %d h %02d min" % [p["name"],
			core.text("overview.age"), core.text("age." + p["age_group"]), core.text("overview.stage"),
			core.text(p["stage_name_key"]), core.text("overview.solved"), p["solved"], core.text("overview.recent20"),
			str(p["recent20_percent"]).replace(".", ","), core.text("overview.play_time"), hours, minutes]))
		var id: String = p["profile_id"]
		ui.button("settings.delete", func(): core.request_delete_profile(id))
