extends RefCounted
## The parent's page "Graafika täpsemalt" (FR-039): the levels, the four parts of the 3D picture and the window. It stands at the left
## edge, so that the other half of the screen shows at once what a choice does.

const Catalog = preload("res://src/core/catalog.gd")
const SettingsUi = preload("res://src/game/ui_settings.gd")
const HIGH := 52.0             # of a choice; there are many of them


static func build(ui, core) -> void:
	var s: Dictionary = core.settings()
	var offered: Dictionary = core.graphics_options()
	var set_to := func(key: String) -> Callable: return SettingsUi.chooser(ui, core, key)
	ui.back_button(func(): core.close_graphics(), ui.head(core.text("graphics.title")))
	ui._box.add_theme_constant_override("separation", 7)
	ui._home = ui.chips(ui.choices(Catalog.GRAPHICS, "gq."), s["graphics_quality"], set_to.call("graphics_quality"), "graphics_quality", null, HIGH)
	ui.sub("graphics.resolution")
	ui.chips(offered["resolution"].map(func(o): return [o["value"], "%d %% · %d × %d" % [o["value"], o["size"].x, o["size"].y], ["num.%d" % o["value"], "graphics.percent"]]),
		s["resolution"], set_to.call("resolution"), "resolution", null, HIGH, 3)
	_question(ui, "shadows", ui.choices(offered["shadows"], "shadows."), s, set_to)
	var whole: VBoxContainer = ui._box
	var halves: Array = ui._two_columns([0.0, 0.0], 28.0)
	for i in 2:
		halves[i].add_theme_constant_override("separation", 7)
		ui._box = halves[i]
		var part: String = ["smoothing", "grass"][i]
		_question(ui, part, offered[part].map(func(v): return [v, core.text("%s.%s" % [part, v]), "%s.%s" % [part, v]]), s, set_to)
	ui._box = whole
	ui.on_off("settings.fullscreen", bool(s["fullscreen"]), set_to.call("fullscreen"), HIGH)
	ui.sub("graphics.window")
	if s["fullscreen"]:
		ui.label("graphics.window_note").theme_type_variation = "Note"
	else:
		ui.chips(offered["window_size"].map(func(w): return [w, core.text("window." + w) + " · " + w.replace("x", " × "), "window." + w]),
			s["window_size"], set_to.call("window_size"), "window_size", null, HIGH, 2)
	ui.label("graphics.advice").theme_type_variation = "Note"


static func _question(ui, part: String, items: Array, s: Dictionary, set_to: Callable) -> void:
	ui.sub("graphics." + part)
	ui.chips(items, s[part], set_to.call(part), part, null, HIGH)
