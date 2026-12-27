extends Control
## What lies over every screen for a moment: a message, the stars of a praise (FR-018 AC-1), the name of the picture button under
## the mouse and the first explanation of something new with a picture and a button to skip it (FR-018 AC-3). It takes the mouse only where the button is.

const Style = preload("res://src/game/ui_style.gd")
const STAR := preload("res://assets/ui/star.svg")
const TOAST_SIZE := 34
const TOAST_SIDE := 34.0       # between the text and the edge of its card
const TOAST_TOP := 18.0
const NAME_GAP := 6.0
const CHEER_SECONDS := 1.8
const STARS := 7
const PICTURE := {"care": "care/brush", "gate": "explain/gate", "riding": "explain/riding", "helmet": "helmet"}
const BOX_WIDTH := 390.0
const PAD_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y"}

var _ui
var _toast := Label.new()
var _toast_left := 0.0
var _name := Label.new()      # of the picture button under the mouse
var _new := false             # the message came in this frame
var _stars := []
var _cheer_left := 0.0
var _box: PanelContainer
var _explained := ""          # the explanation the box is about


func setup(ui) -> void:
	_ui = ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", TOAST_SIZE)
	# A white card of its own like the panels. The white outline keeps the letters clear whatever is behind them (FR-035 AC-4).
	var card := Style.shadow(Style.box(Color(1, 1, 1, 0.97), 32, 10.0), 24, 8)
	card.content_margin_left = TOAST_SIDE
	card.content_margin_right = TOAST_SIDE
	_toast.add_theme_stylebox_override("normal", card)
	_toast.add_theme_color_override("font_outline_color", Color.WHITE)
	_toast.add_theme_constant_override("outline_size", 6)
	_toast.visible = false
	add_child(_toast)
	_name.add_theme_font_size_override("font_size", 26)
	_name.add_theme_stylebox_override("normal", Style.name_tag())
	_name.visible = false
	add_child(_name)


func update(delta: float) -> void:
	_toast_left -= delta
	_toast.visible = _toast_left > 0.0
	_new = false
	_move_stars(delta)
	_show_explanation()


## The screen or the player has changed: what was said before is gone, what is said about the change stays.
func leave() -> void:
	if _new:
		return
	_toast_left = 0.0
	_toast.visible = false
	_cheer_left = 0.0


## The part of the screen beside the menu: from x to x.
func _room() -> Vector2:
	return Vector2(_ui.side_room(), size.x)


func message(text: String, seconds := 4.0) -> void:
	var room := _room()
	var font := theme.default_font
	var whole := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TOAST_SIZE).x + 4.0 + 2.0 * TOAST_SIDE
	var width := minf(whole, room.y - room.x - 80.0)
	# UX-39: the height of a wrapped text is computed for the width the label has at that moment, so the empty label is made as wide
	# as it will be before the text comes in.
	_toast.autowrap_mode = TextServer.AUTOWRAP_OFF
	_toast.text = ""
	_toast.custom_minimum_size.x = width
	_toast.reset_size()
	if width < whole:
		_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.text = text
	_toast.reset_size()
	_toast.position = Vector2((room.x + room.y - width) / 2.0, TOAST_TOP)
	_toast_left = seconds
	_toast.visible = true
	_new = true


# ---------------------------------------------------------------- the name of a picture button

## Shows the name of a button that has only a picture, below it (above it at the bottom of the screen), so that it never lies on
## the picture itself.
func show_name(b: Control) -> void:
	if b.tooltip_text == "" or b.has_meta("titled"):
		return
	_name.text = b.tooltip_text
	_name.reset_size()
	var r := b.get_global_rect()
	var y := r.end.y + NAME_GAP
	if y + _name.size.y > size.y:
		y = r.position.y - NAME_GAP - _name.size.y
	_name.position = Vector2(clampf(r.get_center().x - _name.size.x / 2.0, NAME_GAP, size.x - NAME_GAP - _name.size.x), y)
	_name.visible = true


func hide_name() -> void:
	_name.visible = false


# ---------------------------------------------------------------- praise

func cheer() -> void:
	for s in _stars:
		s.queue_free()
	_stars.clear()
	_cheer_left = CHEER_SECONDS
	for i in STARS:
		var s := TextureRect.new()
		s.texture = STAR
		s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s.size = Vector2.ONE * 64.0
		s.pivot_offset = s.size / 2.0
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(s)
		_stars.append(s)
	_move_stars(0.0)


## The stars fly up out of the message, turn, come down again and fade.
func _move_stars(delta: float) -> void:
	if _stars.is_empty():
		return
	_cheer_left -= delta
	if _cheer_left <= 0.0:
		for s in _stars:
			s.queue_free()
		_stars.clear()
		return
	var t := 1.0 - _cheer_left / CHEER_SECONDS
	var room := _room()
	for i in STARS:
		var side := i - (STARS - 1) / 2.0
		var s: TextureRect = _stars[i]
		s.position = Vector2((room.x + room.y) / 2.0 + side * 95.0 * ease(t, 0.4), 195.0 - 60.0 * sin(PI * t) + 14.0 * absf(side)) - s.size / 2.0
		s.rotation = side * 0.5 * t
		s.scale = Vector2.ONE * minf(1.0, 0.4 + 2.5 * t)
		s.modulate.a = minf(1.0, (1.0 - t) * 4.0)


# ---------------------------------------------------------------- first explanations

## Whether an explanation is shown that can be skipped.
func explaining() -> bool:
	return _box != null


## Which key and which gamepad button skip the explanation (UX-38): a picture of the device, and the letter as it looks there, on a
## key or on a round button.
func _skip_keys(parent: Node) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	for e in InputMap.action_get_events("skip"):
		var is_key: bool = e is InputEventKey
		if not is_key:
			var space := Control.new()
			space.custom_minimum_size.x = 24.0
			row.add_child(space)
		_ui.picture(load(_ui.ICON % ("menu/keyboard" if is_key else "menu/gamepad")), row, Vector2(44, 44))
		var cap: Label = _ui.plain(OS.get_keycode_string(e.keycode) if is_key else PAD_NAMES.get(e.button_index, ""), row)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.custom_minimum_size = Vector2(46, 46)
		cap.add_theme_font_size_override("font_size", 26)
		var look := Style.frame(Style.box(Color.WHITE, 12 if is_key else 23), 3, Style.EDGE)
		if is_key:
			look.border_width_bottom = 7
		cap.add_theme_stylebox_override("normal", look)


func _show_explanation() -> void:
	var now: Array = _ui.core.speaking()
	var key: String = now[0] if not now.is_empty() and now[0].begins_with("explain.") else ""
	if key == _explained:
		return
	_explained = key
	if _box != null:
		_box.queue_free()
		_box.visible = false
		_box = null
	if key == "":
		return
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", Style.card(28.0))
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 14)
	_box.add_child(all)
	_ui.picture(load(_ui.ICON % PICTURE[key.get_slice(".", 1)]), all, Vector2.ONE * 150.0)
	var text: Label = _ui.plain(_ui.core.text(key), all)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = BOX_WIDTH
	text.add_theme_font_size_override("font_size", 28)
	var skip := Button.new()
	skip.text = _ui.core.text("common.next")
	skip.theme_type_variation = "Lilac"
	skip.add_theme_font_size_override("font_size", 30)
	skip.custom_minimum_size.y = 68.0
	# Space is the jump and the brush, so the button never takes it there. Its name is not read: that would talk over
	# the explanation.
	skip.focus_mode = Control.FOCUS_ALL if _ui.core.screen() == "gate" else Control.FOCUS_NONE
	skip.pressed.connect(func(): _ui.core.skip_explanation())
	all.add_child(skip)
	_skip_keys(all)
	add_child(_box)
	for i in 2:      # so that the text has its width before the height of the card is taken from it
		_box.reset_size()
		_ui.settle(_box)
	_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
