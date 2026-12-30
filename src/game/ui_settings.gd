extends RefCounted
## The parent's settings screen (FR-025, FR-026, FR-027, FR-029), opened only through the parent gate: on the left what belongs to
## the player, on the right what belongs to the computer, below them the players and their progress.

const Catalog = preload("res://src/core/catalog.gd")


static func build(ui, core) -> void:
	var s: Dictionary = core.settings()
	var has_player: bool = not core.profile().is_empty()
	var head: HBoxContainer = ui.head(core.text("settings.title"))
	if has_player:
		ui.plain(ui.in_letters(core.text("settings.profile") + ": " + core.profile()["name"]), head).theme_type_variation = "Sub"
	head.add_theme_constant_override("separation", 28)
	var close: Button = ui.button("common.close", func(): core.close_settings(), "Main", head)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.custom_minimum_size.x = 220
	# FR-026 AC-6: one Enter too many after the gate must change nothing, so the focus begins on what holds already.
	ui._home = close
	var whole: VBoxContainer = ui._box
	var halves: Array = ui._two_columns([0.0, 0.0], 48.0)
	for half: VBoxContainer in halves:      # with one player everything fits without scrolling, also a folder of three lines (UX-43)
		half.add_theme_constant_override("separation", 8)
	ui._box = halves[0]
	if has_player:
		_player(ui, core, s)
	else:
		ui.label("settings.no_profile").theme_type_variation = "Sub"
		_overview(ui, core)
	ui._box = halves[1]
	_computer(ui, core, s)
	ui._box = whole
	if has_player:
		_overview(ui, core)


static func _player(ui, core, s: Dictionary) -> void:
	ui.sub("settings.age_group")
	ui._home = ui.chips(ui.choices(Catalog.AGE_GROUPS, "age."), s["age_group"], chooser(ui, core, "age_group"), "age_group")
	ui.sub("settings.letter_case")
	ui.chips(ui.choices(Catalog.LETTER_CASES, "case."), s["letter_case"], chooser(ui, core, "letter_case"), "letter_case")
	ui.on_off("settings.read_aloud", bool(s["read_aloud"]), chooser(ui, core, "read_aloud"))
	ui.sub("settings.reminder")
	var times := [[0, core.text("settings.off"), "settings.off"]]
	for m: int in core.reminder_options().slice(1):
		times.append([m, "%d %s" % [m, core.text("settings.minutes")], ["num.%d" % m, "settings.minutes"]])
	ui.chips(times, int(s["reminder_minutes"]), chooser(ui, core, "reminder_minutes"), "reminder")


static func _computer(ui, core, s: Dictionary) -> void:
	ui.on_off("settings.fullscreen", bool(s["fullscreen"]), chooser(ui, core, "fullscreen"))
	var title: HBoxContainer = ui.line()
	ui._grow(ui.plain(core.text("settings.graphics"), title)).theme_type_variation = "Sub"
	var more: Button = ui.button("settings.graphics_more", func(): core.open_graphics(), "", title)
	more.size_flags_horizontal = Control.SIZE_SHRINK_END
	more.custom_minimum_size = Vector2(380, 52)
	more.add_theme_font_size_override("font_size", 26)
	ui.chips(ui.choices(Catalog.GRAPHICS, "gq."), s["graphics_quality"], chooser(ui, core, "graphics_quality"), "graphics_quality")
	for key: String in ["volume_music", "volume_sfx", "volume_voice"]:
		var r: HBoxContainer = ui.line()
		var name: Label = ui.plain(core.text("settings." + key), r)
		name.theme_type_variation = "Sub"
		name.custom_minimum_size.x = 260
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.value = s[key]
		slider.custom_minimum_size = Vector2(300, 52)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(func(v): core.set_setting(key, int(v)))
		r.add_child(slider)
		ui.voice(slider, "settings." + key)
	ui.sub("settings.save_dir")
	var where: Label = ui.plain(s["save_dir"])
	where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # after a slash; inside a name only when it is longer than the line
	where.add_theme_font_size_override("font_size", 24)
	var note: Label = ui.label("settings.rikutud")
	note.theme_type_variation = "Note"
	for l: Label in [where, note]:
		l.add_theme_constant_override("line_spacing", -3)


## What a choice does: it is set, and the screen is drawn again with it.
static func chooser(ui, core, key: String) -> Callable:
	return func(value):
		if core.set_setting(key, value):
			ui.refresh(0.0, true)


## FR-028: every player with the progress in arithmetic, and the button to delete it.
static func _overview(ui, core) -> void:
	if core.math_overview().is_empty():
		return
	ui.sub("settings.overview")
	for p in core.math_overview():
		var hours := int(p["total_play_time"]) / 3600
		var minutes := (int(p["total_play_time"]) % 3600) / 60
		var r: HBoxContainer = ui.line(ui.well(null, 14.0))
		var text: Label = ui._grow(ui.plain(ui.in_letters("%s · %s: %s · %s: %s · %s: %d · %s: %s %% · %s: %d h %02d min" % [p["name"],
			core.text("overview.age"), core.text("age." + p["age_group"]), core.text("overview.stage"),
			core.text(p["stage_name_key"]), core.text("overview.solved"), p["solved"], core.text("overview.recent20"),
			str(p["recent20_percent"]).replace(".", ","), core.text("overview.play_time"), hours, minutes]), r))
		text.add_theme_font_size_override("font_size", 24)
		text.add_theme_constant_override("line_spacing", -4)
		text.size_flags_vertical = Control.SIZE_FILL
		text.custom_minimum_size.y = 68.0      # a little higher than the button, so the text is what comes first in the row
		var id: String = p["profile_id"]
		var remove: Button = ui.button("settings.delete", func(): core.request_delete_profile(id), "Card", r)
		remove.size_flags_horizontal = Control.SIZE_SHRINK_END
		remove.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		remove.custom_minimum_size = Vector2(300, 60)
		remove.add_theme_font_size_override("font_size", 26)
