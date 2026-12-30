extends RefCounted
## The page "Juhtimine" (FR-038): one row for each thing a player does, with what the keyboard and the mouse and what the gamepad has
## for it. Only keys that work may stand here; the locked tests press every one of them.

## action -> [picture, keyboard and mouse, gamepad]. Each of the two is a list of ways, and a way is what is pressed one after the other.
## A name is one of PICTURES, a text key of WORDS on a key, or what stands on the key itself.
const ROWS := {
	"walk": ["controls/walk", [["arrows"], ["W", "A", "S", "D"]], [["stick"], ["dpad"]]],
	"ride": ["helmet", [["arrows"], ["W", "A", "S", "D"]], [["stick"], ["dpad"]]],
	"jump": ["explain/riding", [["space"]], [["A"]]],
	"menu": ["controls/menu", [["Tab"]], [["Y"]]],
	"press": ["controls/press", [["click"], ["arrows", "+", "Enter"]], [["dpad", "+", "A"]]],
	"care": ["care/brush", [["mouse"], ["space"]], [["A"]]],
	"skip": ["controls/skip", [["E"]], [["X"]]],
	"pause": ["menu/pause", [["Esc"]], [["pad_menu"]]],
}
const PICTURES := {"arrows": "key.arrows", "click": "key.click", "mouse": "key.mouse", "stick": "pad.stick", "dpad": "pad.dpad", "pad_menu": "pad.menu"}
const NOTES := ["ride", "care"]      # these say more under their name
const NAME_WIDTH := 650.0
const KEYS_WIDTH := 580.0


static func build(ui, core) -> void:
	var head: HBoxContainer = ui.head(core.text("controls.title"), core.controls_speech())
	ui.back_button(func(): core.close_controls(), head)
	ui._box.add_theme_constant_override("separation", 9)
	var titles: HBoxContainer = ui.line()
	_gap(titles, NAME_WIDTH + 16.0)
	for key in ["controls.keyboard", "controls.gamepad"]:
		var l: Label = ui.plain(core.text(key), titles)
		l.theme_type_variation = "Sub"
		if key == "controls.keyboard":
			l.custom_minimum_size.x = KEYS_WIDTH
	for id in ROWS:
		_row(ui, core, id)


static func _row(ui, core, id: String) -> void:
	var r: HBoxContainer = ui.line(ui.well(null, 8.0))
	var left: HBoxContainer = ui.line(r)
	left.custom_minimum_size.x = NAME_WIDTH
	left.add_theme_constant_override("separation", 22)
	_gap(left, 0.0)
	ui.picture(load(ui.ICON % ROWS[id][0]), left, Vector2(64, 64))
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", -4)
	left.add_child(names)
	ui.plain(core.text("controls." + id), names)
	if NOTES.has(id):
		var note: Label = ui._grow(ui.plain(core.text("controls.%s_note" % id), names))
		note.theme_type_variation = "Note"
		note.add_theme_constant_override("line_spacing", -6)
	_ways(ui, core, ROWS[id][1], r).custom_minimum_size.x = KEYS_WIDTH
	_ways(ui, core, ROWS[id][2], r)


static func _ways(ui, core, ways: Array, parent: Node) -> HBoxContainer:
	var r: HBoxContainer = ui.line(parent)
	for i in ways.size():
		if i > 0:
			ui.plain(core.text("controls.or"), r).theme_type_variation = "Note"
		var way: HBoxContainer = ui.line(r)
		way.add_theme_constant_override("separation", 7)
		for what: String in ways[i]:
			if PICTURES.has(what):
				ui.picture(load(ui.ICON % ("controls/" + what)), way, Vector2(82 if what == "arrows" else 54, 54))
				ui.plain(core.text(PICTURES[what]), way).add_theme_font_size_override("font_size", 26)
			elif what == "+":
				ui.plain(what, way)
			elif what == "space":
				ui.key_cap(core.text("key.space"), false, way).custom_minimum_size.x = 130
			else:
				ui.key_cap(ui.in_letters(what), parent.get_child_count() > 2, way)      # the third in the row is the gamepad
	return r


static func _gap(parent: Node, width: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.x = width
	parent.add_child(c)
