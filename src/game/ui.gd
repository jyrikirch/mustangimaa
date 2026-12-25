extends CanvasLayer
## Screens and menus. Every screen is rebuilt from the facade when the facade's screen changes; every text comes
## from the text keys (NFR-010) through core.text(). Buttons are focusable, so keyboard and gamepad work (NFR-003).
## With read-aloud on, every control says its name on keyboard/gamepad focus and after 0.5 s of mouse hover
## (FR-019 AC-2, see voice()).

const Catalog = preload("res://src/core/catalog.gd")
const SettingsUi = preload("res://src/game/ui_settings.gd")
const GateUi = preload("res://src/game/ui_gate.gd")
const Overlay = preload("res://src/game/ui_overlay.gd")
const ICON := "res://assets/ui/%s.svg"
const HOVER_SECONDS := 0.5
const RESULT_FOCUS_DELAY := 0.8

# NFR-003 colours. Contrast ratios (WCAG, computed for the dev report): white button text on NORMAL 6.8:1, on HOVER
# 5.4:1, on PRESSED 9.4:1; TEXT on the panel 11.0:1 and ERROR on the panel 6.9:1 (worst case: the 92 % panel over
# black); the focus RING on the panel 11.1:1; the SELECTED border on PRESSED 6.5:1.
const PANEL := Color(0.98, 0.95, 0.88, 0.92)
const NORMAL := Color(0.22, 0.40, 0.18)
const HOVER := Color(0.27, 0.46, 0.22)
const PRESSED := Color(0.16, 0.31, 0.13)
const TEXT := Color(0.2, 0.15, 0.1)
const ERROR := Color(0.08, 0.27, 0.55)
const RING := Color(0.10, 0.12, 0.40)
const SELECTED := Color(1.0, 0.82, 0.25)

## FR-035: the panel beside the 3D view takes at most a quarter of the screen (480 of 1920) and shows everything at
## once: pictures over their names, two in a row.
const SIDE_WIDTH := 448          # inside; with the panel's margins and room for a scroll bar it is 478 at most
const SIDE_MARGIN := 11
const SIDE_LEFT := 10
const SIDE_END := 480            # the messages stand to the right of it
const TILE := 214
const PLACE := Vector2(139, 92) # a picture of "Kuhu lähme?", three in a row
const RING_ROOM := 5
const CREATE_WIDTH := 1570      # the new-player form has two columns, so its last button is always in view

var core
var _root: Control
var _panel: PanelContainer
var _scroll: ScrollContainer
var _pad: MarginContainer
var _fitted := Vector2.ZERO
var _fitted_in := Vector2.ZERO      # the size of the screen then
var _box: VBoxContainer
var _overlay: Overlay
var _shown := ""
var _form := {}
var _bars := {}
var _bar_pictures := {}
var _ride_info: Label
var _care_info: Label
var _blink := 0.0
var _quiet := false          # true while the UI itself moves the focus: no name is read then
var _focus_next: Control     # the control that gets the focus after a rebuild (e.g. the field with an error)
var _rebuilt_at := 0
var _mouse_moved_at := 0
var _delay_focus: Control    # gets the focus after _delay_left seconds (the ride result, UX-19)
var _delay_left := 0.0
var _skipping := false       # the skip key is still held down
var _menu_from := 0          # which child of _box is the first below the horse's name and bars


func _input(event: InputEvent) -> void:
	# FR-018 AC-3: the key that skips an explanation does so on every screen and does nothing else, not even write in a
	# field. Without an explanation it is a letter like any other.
	if event.is_action("skip") and (_overlay.explaining() or _skipping):
		_skipping = event.is_pressed()
		core.skip_explanation()
		get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion:
		_mouse_moved_at = Time.get_ticks_msec()
	elif event is InputEventMouseButton and event.pressed and _walk_view():
		leave_menu.call_deferred()   # a mouse click on the farm leaves no focus behind: the arrow keys walk again


func setup(c) -> void:
	core = c
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_root)
	_overlay = Overlay.new()
	add_child(_overlay)
	_overlay.setup(self)
	_apply_font()      # a message may come before the first screen


## Rebuilds the screen when it changed; refreshes live values every frame.
func refresh(delta: float, force := false) -> void:
	var key := _screen_key()
	if key != _shown or force:
		var same_screen := key.get_slice("/", 0) == _shown.get_slice("/", 0)
		_shown = key
		_rebuild(same_screen)
	_live(delta)
	_fit()
	_overlay.update(delta)


func toast(key: String) -> void:
	_overlay.message(core.text(key))


func toast_text(s: String) -> void:
	_overlay.message(s, 5.0)


## FR-018 AC-1: a praise in words, with stars flying up.
func praise(key: String) -> void:
	toast(key)
	_overlay.cheer()


## The panel of the current screen.
func menu_panel() -> Control:
	return _panel


func care_active() -> bool:
	return core.care_action() != ""


func care_progress(p: float) -> void:
	if _care_info != null:
		_care_info.text = "%s %d %%" % [core.text("care.stroke"), int(p * 100.0)]


func _screen_key() -> String:
	var s: String = core.screen()
	if s == "farm":
		return "farm/%s/%s/%s/%s/%s/%d/%s" % [core.location(), core.horse_location(), core.selected_horse(), core.care_action(),
			_form.get("panel", ""), core.horses_needing_name().size(), core.travel_state().is_empty()]
	if s == "ride":
		return "ride/%s/%s" % [core.ride_state()["on_course"], not core.last_ride_result().is_empty()]
	return s


## same_screen: the screen only changed state (a choice, an error), so the focus stays on the same control (UX-4), or goes to
## the one named by then (its "fid") when the player was in the menu.
func _rebuild(same_screen := false, then := "") -> void:
	var was: Control = _root.get_viewport().gui_get_focus_owner() if _root.is_inside_tree() else null
	var keep: String = str(was.get_meta("fid", "")) if same_screen and was != null and _root.is_ancestor_of(was) else ""
	if keep != "" and then != "":
		keep = then
	match core.screen():      # nothing half done goes along to the next player or the next task
		"start": _form = {}
		"farm": _form.erase("solution")
	for c in _root.get_children():
		c.queue_free()
	if _root.is_inside_tree():
		_root.get_viewport().gui_release_focus()   # the old controls stay until freed; none may keep the focus
	_delay_focus = null
	_bars = {}
	_bar_pictures = {}
	_ride_info = null
	_care_info = null
	_focus_next = null
	_menu_from = 0
	_apply_font()
	_panel =PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if _side_panel() else Control.PRESET_CENTER)
	_root.add_child(_panel)
	_scroll = ScrollContainer.new()
	var width := SIDE_WIDTH if _side_panel() else (CREATE_WIDTH if core.screen() == "profile_create" else 900)
	_scroll.custom_minimum_size = Vector2(width, 0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true   # a focused control (e.g. a field with an error) scrolls into view
	_panel.add_child(_scroll)
	_pad = MarginContainer.new()      # room for the focus ring, which the scroll area would cut off
	for side in ["left", "top", "right", "bottom"]:
		_pad.add_theme_constant_override("margin_" + side, RING_ROOM)
	_scroll.add_child(_pad)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = width - 2 * RING_ROOM
	_box.add_theme_constant_override("separation", 8 if _side_panel() else 12)
	_pad.add_child(_box)
	match core.screen():
		"start": _start()
		"profile_create": _create()
		"farm": _farm()
		"gate": GateUi.build(self, core)
		"ride": _ride()
		"pause": _menu("pause.title", core.pause_menu(), func(id): core.pause_select(id), "pause.")
		"parent_gate": _parent_gate()
		"settings": SettingsUi.build(self, core)
		"confirm_delete": _confirm()
		"reminder": _reminder()
	_fitted = Vector2.ZERO
	_fit()
	_rebuilt_at = Time.get_ticks_msec()
	_quiet = true
	if _focus_next != null:
		_focus_next.grab_focus()
	elif _delay_focus != null or care_active():
		pass   # a jump/brush press (Space, gamepad A = ui_accept) must not land on a button
	elif _walk_view():
		# FR-004 AC-1: the farm starts in walking mode; only a player already in the menu stays in it.
		if keep != "" and not _focus_fid(_box, keep):
			_focus_menu()
	elif keep == "" or not _focus_fid(_box, keep):
		_focus_menu()
	_quiet = false
	if _side_panel() and _root.is_inside_tree() and not get_tree().process_frame.is_connected(_link_rows):
		get_tree().process_frame.connect(_link_rows, CONNECT_ONE_SHOT)      # once the controls have their places


## Makes the panel as high as its contents. Rows and wrapped names know their height only after the first layout pass,
## so refresh() calls this every frame; it does something only when the size has changed. The side panel hangs from the
## top, so the horse's bars are always in the same corner (FR-006).
func _fit() -> void:
	var want := _pad.get_combined_minimum_size()
	# The panel itself is looked at too: full screen starts a moment after the first layout, and the panel would keep the
	# height it had for a moment then.
	var least := _panel.get_combined_minimum_size()
	if want.is_equal_approx(_fitted) and _panel.size.is_equal_approx(least) and _root.size == _fitted_in:
		return
	_fitted_in = _root.size
	_fitted = want
	var most := _root.size.y - (2.0 * SIDE_MARGIN + 16.0 if _side_panel() else 80.0)
	_scroll.custom_minimum_size.y = minf(want.y, most)
	_panel.reset_size()
	_panel.position = Vector2(SIDE_LEFT, SIDE_LEFT) if _side_panel() else (_root.size - _panel.size) / 2


func _side_panel() -> bool:
	return core.screen() in ["farm", "ride"]


## Where the part of the screen beside the menu starts.
func side_room() -> float:
	return SIDE_END if _side_panel() else 0.0


func _apply_font() -> void:
	var p: Dictionary = core.profile()
	var theme := Theme.new()
	theme.default_font = load(core.font_path(p.get("letter_case", "lower")))
	theme.default_font_size = 34
	theme.set_constant("icon_max_width", "Button", 40 if _side_panel() else 72)
	var panel := StyleBoxFlat.new()
	panel.bg_color = PANEL
	panel.set_corner_radius_all(24)
	panel.set_content_margin_all(SIDE_MARGIN if _side_panel() else 24)
	theme.set_stylebox("panel", "PanelContainer", panel)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var b := StyleBoxFlat.new()
		b.bg_color = {"normal": NORMAL, "hover": HOVER, "pressed": PRESSED, "hover_pressed": PRESSED,
			"focus": Color(0, 0, 0, 0)}[state]
		b.set_corner_radius_all(16)
		b.set_content_margin_all(5 if _side_panel() else 12)
		if state in ["pressed", "hover_pressed"]:
			# The selected choice (toggle buttons) has a thick light border, not only a darker colour (UX-3).
			b.set_border_width_all(6)
			b.border_color = SELECTED
		if state == "focus":
			# A dark ring outside the button, on the light panel (NFR-003: the focus is clearly visible).
			b.draw_center = false
			b.set_border_width_all(5)
			b.set_expand_margin_all(5)
			b.border_color = RING
		theme.set_stylebox(state, "Button", b)
	for state in ["normal", "focus"]:
		# Text fields: dark text on white (contrast 13:1), the same dark ring as buttons when focused.
		var e := StyleBoxFlat.new()
		e.bg_color = Color.WHITE
		e.set_corner_radius_all(12)
		e.set_content_margin_all(12)
		e.set_border_width_all(3 if state == "normal" else 5)
		e.border_color = TEXT if state == "normal" else RING
		theme.set_stylebox(state, "LineEdit", e)
	theme.set_color("font_color", "LineEdit", TEXT)
	theme.set_color("font_placeholder_color", "LineEdit", Color(TEXT, 0.75))      # 5.4:1 on white
	theme.set_color("caret_color", "LineEdit", TEXT)
	theme.set_color("font_color", "Label", TEXT)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(c, "Button", Color.WHITE)
	_root.theme = theme
	_overlay.theme = theme


## The farm without a form or brushing: the movement keys walk unless the menu has the focus.
func _walk_view() -> bool:
	return core != null and core.screen() == "farm" and core.horses_needing_name().is_empty() and not care_active()


func menu_focused() -> bool:
	var f := _root.get_viewport().gui_get_focus_owner() if _root.is_inside_tree() else null
	return f != null and _root.is_ancestor_of(f)


## FR-004 AC-1: whether the movement actions walk the character now (main.gd polls them only then).
func walk_allowed() -> bool:
	return _walk_view() and not menu_focused()


## Tab or gamepad Y on the farm: into the menu (its first control, read aloud) or back to walking.
func enter_menu() -> void:
	if _walk_view():
		_focus_menu()


func leave_menu() -> void:
	if _walk_view() and _root.is_inside_tree():
		_root.get_viewport().gui_release_focus()


## The first control of the menu itself; the parent's button and the pause button above it only when there is nothing else.
func _focus_menu() -> void:
	for c in _box.get_children().slice(_menu_from):
		if _can_focus(c):
			c.grab_focus()
			return
		if _focus_first(c):
			return
	_focus_first(_box)


static func _can_focus(c: Node) -> bool:
	return (c is BaseButton or c is LineEdit) and c.focus_mode != Control.FOCUS_NONE


## NFR-003: up and down go from row to row of the side panel, to the nearest control, left and right along the row. Without
## this Godot jumps past some buttons, and they could not be reached with a gamepad.
func _link_rows() -> void:
	if not is_instance_valid(_box) or not _side_panel():
		return
	var rows := []
	for c: Control in _box.find_children("*", "Control", true, false).filter(func(x): return _can_focus(x) and x.is_visible_in_tree()):
		var r := c.get_global_rect()
		var row_: Array = rows.filter(func(q): return absf(q[0].get_global_rect().get_center().y - r.get_center().y) < r.size.y / 2.0).slice(0, 1)
		if row_.is_empty():
			rows.append([c])
		else:
			row_[0].append(c)
	for row_: Array in rows:
		for i in row_.size() - 1:
			row_[i].focus_neighbor_right = row_[i].get_path_to(row_[i + 1])
			row_[i + 1].focus_neighbor_left = row_[i + 1].get_path_to(row_[i])
	for i in rows.size() - 1:
		for pair in [[rows[i], rows[i + 1], "focus_neighbor_bottom"], [rows[i + 1], rows[i], "focus_neighbor_top"]]:
			for c: Control in pair[0]:
				var x := c.get_global_rect().get_center().x
				var nearest: Control = pair[1].reduce(func(a, b):
					return b if absf(b.get_global_rect().get_center().x - x) < absf(a.get_global_rect().get_center().x - x) else a)
				c.set(pair[2], c.get_path_to(nearest))


func _focus_first(n: Node) -> bool:
	for c in n.get_children():
		if _can_focus(c):
			c.grab_focus()
			return true
		if _focus_first(c):
			return true
	return false


func _focus_fid(n: Node, fid: String) -> bool:
	for c in n.get_children():
		if c is Control and str(c.get_meta("fid", "")) == fid and c.focus_mode != Control.FOCUS_NONE:
			c.grab_focus()
			return true
		if _focus_fid(c, fid):
			return true
	return false


# ------------------------------------------------------------------ building blocks

func title(key: String) -> void:
	var l := label(key)
	l.add_theme_font_size_override("font_size", 48)


func label(key: String, params := {}) -> Label:
	return plain(core.text(key, params))


## A text that is not only a text key (names, numbers with units) in the player's letters (FR-003).
func in_letters(s: String) -> String:
	return core.format_case(s, core.profile().get("letter_case", "lower"))


func plain(s: String, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = s
	if parent == null:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # in a row the label keeps its own width
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	(parent if parent != null else _box).add_child(l)
	return l


## A button. key: its visible text and spoken name. icon: a picture; with a key too, the button is a tile with the
## picture above its name. name_key: the spoken name when the button shows no text key (pictures, numbers, names).
func button(key: String, action: Callable, icon := "", parent: Node = null, name_key := "") -> Button:
	if icon != "" and key != "" and _side_panel():
		return _tile(key, action, icon, parent)
	var b := Button.new()
	b.text = core.text(key) if key != "" else ""
	if icon != "":
		b.icon = load(ICON % icon)
		b.expand_icon = false
	if icon != "" and key != "":
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 24)   # NFR-003 minimum text height
		b.custom_minimum_size = Vector2(150, 0)
	elif _side_panel():
		b.custom_minimum_size = Vector2(56, 56)
		b.add_theme_font_size_override("font_size", 26)
	else:
		b.custom_minimum_size = Vector2(96, 96) if key == "" else Vector2(0, 72)
	b.pressed.connect(action)
	(parent if parent != null else _box).add_child(b)
	b.set_meta("fid", "%s|%s|%s" % [key, icon, name_key])
	if key == "" and name_key != "":
		b.tooltip_text = core.text(name_key)      # a button with only a picture tells its name under the mouse
	voice(b, name_key if name_key != "" else key)
	return b


## A button of the side panel: a picture with its name under it, half a row wide and only as high as it needs.
func _tile(key: String, action: Callable, icon: String, parent: Node) -> Button:
	var b := Button.new()
	b.tooltip_text = core.text(key)
	var name := Label.new()
	name.text = _in_lines(core.text(key), TILE - 8.0, 24)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.add_theme_font_size_override("font_size", 24)      # NFR-003 minimum text height
	name.add_theme_color_override("font_color", Color.WHITE)
	name.add_theme_constant_override("line_spacing", -4)
	var picture := TextureRect.new()
	picture.texture = load(ICON % icon)
	picture.custom_minimum_size = Vector2(44, 44)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var both := VBoxContainer.new()
	both.add_theme_constant_override("separation", 0)
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.set_anchors_preset(Control.PRESET_FULL_RECT)
	for c in [picture, name]:
		both.add_child(c)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(both)
	b.pressed.connect(action)
	(parent if parent != null else _box).add_child(b)
	b.custom_minimum_size = Vector2(TILE, both.get_combined_minimum_size().y + 10.0)
	b.set_meta("fid", "%s|%s|" % [key, icon])
	voice(b, key)
	return b


## Breaks a name at its spaces so that every line fits the width.
func _in_lines(s: String, width: float, size: int) -> String:
	var font: Font = _root.theme.default_font
	var out := ""
	var line := ""
	for word in s.split(" "):
		var longer := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			out += line + "\n"
			line = word
		else:
			line = longer
	return out + line


## Shows a choice as selected (pressed, with a border) instead of dimming the others (UX-3, NFR-003 contrast).
func select(b: Button, on: bool) -> void:
	b.toggle_mode = true
	b.button_pressed = on


## An on/off choice as two buttons "Sees" / "Väljas", shown like every other choice (a switch would show its state
## only by a small low-contrast picture). on_change gets the new value.
func on_off(title_key: String, on: bool, on_change: Callable) -> void:
	label(title_key)
	var r := row()
	for v in [true, false]:
		var value: bool = v
		var b := button("settings.on" if v else "settings.off", func(): on_change.call(value), "", r)
		b.set_meta("fid", "%s|%s" % [title_key, v])
		select(b, on == v)


## FR-019 AC-2: the control says its name (a text key, or several one after the other) on keyboard or gamepad focus and after
## the mouse has rested on it for 0.5 s, when read-aloud is on.
func voice(c: Control, key) -> void:
	if key.is_empty():
		return
	if not c.has_meta("fid"):
		c.set_meta("fid", str(key))
	c.focus_entered.connect(func():
		if not _quiet:
			_say_name(key))
	c.mouse_entered.connect(func():
		var token := Time.get_ticks_usec()
		c.set_meta("hover", token)
		var who := c.get_instance_id()      # the control itself may be gone by then
		get_tree().create_timer(HOVER_SECONDS).timeout.connect(func():
			var now := instance_from_id(who) as Control
			# A control that appears under a resting mouse (after a rebuild) is not "hovered" by the player.
			if now != null and now.get_meta("hover", -1) == token and _mouse_moved_at > _rebuilt_at:
				_say_name(key)))
	c.mouse_exited.connect(func(): c.set_meta("hover", null))
	if c is BaseButton:      # what the press brings (a hint, a praise) is not talked over by the name
		c.button_down.connect(func(): c.set_meta("hover", null))


func _say_name(key) -> void:
	var form_choice = null
	if core.screen() == "profile_create":
		form_choice = _form.get("read")
		if form_choice == null and str(_form.get("age", "")) != "":
			form_choice = core.default_read_aloud(_form["age"])
	if core.names_read_aloud(form_choice):
		core.speak_name(key)


func row() -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 10)
	r.add_theme_constant_override("v_separation", 10)
	_box.add_child(r)
	return r


func speaker(keys: Array, parent: Node = null) -> void:
	button("common.speaker", func(): core.speak_all(keys), "speaker", parent)


## A picture of its own, not a button's.
func picture(texture: Texture2D, parent: Node, shown_size := Vector2(56, 56)) -> TextureRect:
	var tex := TextureRect.new()
	tex.texture = texture
	tex.custom_minimum_size = shown_size
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(tex)
	return tex


## A text field; key: its spoken name.
func text_field(key: String) -> LineEdit:
	var f := LineEdit.new()
	f.keep_editing_on_text_submit = true      # after a wrong answer the next one can be typed at once
	_box.add_child(f)
	voice(f, key)
	return f


func _gear(parent: Node) -> void:
	if _side_panel():
		button("", func(): core.open_parent_gate(), "gear", parent, "parent.title")
	else:
		button("parent.title", func(): core.open_parent_gate(), "gear", parent)


## An error or hint about one field, shown right under that field: dark blue text in a bordered box, so it is not
## shown by colour alone and never in red (FR-012, FR-018 AC-2).
func _error(key: String) -> void:
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.6)
	style.set_border_width_all(3)
	style.border_color = ERROR
	style.set_corner_radius_all(12)
	style.set_content_margin_all(10)
	box.add_theme_stylebox_override("panel", style)
	_box.add_child(box)
	var l := plain(core.text(key), box)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", ERROR)


# ------------------------------------------------------------------ screens

func _start() -> void:
	var top := row()
	title("start.title")
	_gear(top)
	speaker(["start.title"], top)
	_menu_from = _box.get_child_count()      # the first focus is on a player, not on the parent's button
	var s: Dictionary = core.start_screen()
	var r := row()
	for p in s["profiles"]:
		if p["readable"]:
			var id: String = p["id"]
			var b := button("", func(): core.select_profile(id), "faces/%s_%s" % [p["avatar"]["gender"], p["avatar"]["face"]], r)
			b.text = p["name"]
			b.set_meta("fid", "profile|" + id)
		else:
			plain(core.text(p["message_key"]), r)
	if s["new_player_button"]:
		button("start.new_player", func(): core.begin_new_profile())
	if s["message_key"] != "":
		label(s["message_key"])


func _create() -> void:
	if _form.get("for", "") != "create":
		_form = {"for": "create", "gender": "girl", "face": "face1", "age": "", "case": "lower", "read": null}
	var whole := _box
	var halves := _two_columns()
	_box = halves[0]
	var head := row()
	plain(core.text("create.name"), head)
	speaker(["create.name", "name.hint"], head)
	var name := text_field("create.name")
	name.text = _form.get("name", "")
	name.max_length = Catalog.NAME_MAX
	name.custom_minimum_size.x = 600
	name.text_changed.connect(func(t): _form["name"] = t)
	if _form.get("error_field", "") == "name":
		_error(_form["error"])
		_focus_next = name
	label("name.hint")
	label("create.picture")
	var g := row()
	for gender in ["girl", "boy"]:
		var gg: String = gender
		select(button("create." + gender, func(): _set_form("gender", gg), "", g), _form["gender"] == gender)
	var faces := row()
	for f in Catalog.face_ids():
		var ff: String = f
		var b := button("", func(): _set_form("face", ff), "faces/%s_%s" % [_form["gender"], f], faces, "create.picture")
		b.set_meta("fid", "face|" + f)
		select(b, _form["face"] == f)
	_box = halves[1]
	var ages := _choices("create.age", core.age_groups().map(func(a): return a["id"]), "age", "age.",
		core.age_groups().map(func(a): return a["icon"]))
	if _form.get("error_field", "") == "age":
		_error(_form["error"])
		_focus_next = ages[0]
	_choices("create.letters", core.letter_cases(), "case", "case.")
	var read: bool = _form["read"] if _form["read"] != null else core.default_read_aloud(_form["age"])
	on_off("create.read_aloud", read, func(on): _set_form("read", on))
	button("create.start", _create_profile)
	if core.can_cancel_new_profile():
		button("common.back", func(): core.cancel_new_profile())
	_box = whole


## Two columns side by side in the panel; returns them.
func _two_columns() -> Array:
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 40)
	_box.add_child(both)
	var out := []
	for i in 2:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 12)
		both.add_child(column)
		out.append(column)
	return out


func _choices(title_key: String, ids: Array, field: String, prefix: String, icons := []) -> Array:
	label(title_key)
	var r := row()
	var out := []
	for i in ids.size():
		var v: String = ids[i]
		var b := button(prefix + v, func(): _set_form(field, v), "", r)
		if not icons.is_empty():      # FR-002 AC-4: the cake has a candle for every year
			b.icon = load(icons[i])
			b.add_theme_font_size_override("font_size", 28)
			b.add_theme_constant_override("icon_max_width", 60)
		select(b, _form[field] == v)
		out.append(b)
	return out


func _set_form(field: String, value) -> void:
	_form[field] = value
	if _form.get("error_field", "") == field:
		_form.erase("error")
		_form.erase("error_field")
	_rebuild(true)


## Every profile-form error is shown under its field, spoken, and the focus moves to that field (UX-2).
func _form_error(field: String, key: String) -> void:
	_form["error"] = key
	_form["error_field"] = field
	core.speak(key)
	_rebuild(true)


func _create_profile() -> void:
	var read = _form["read"] if _form["read"] != null else core.default_read_aloud(_form["age"])
	var check: Dictionary = core.validate_profile_name(_form.get("name", ""))
	if not check["ok"]:
		_form_error("name", check["message_key"])
		return
	if _form["age"] == "":
		_form_error("age", "create.age")
		return
	var r: Dictionary = core.create_profile({"name": _form["name"], "gender": _form["gender"], "face": _form["face"],
		"age_group": _form["age"], "letter_case": _form["case"], "read_aloud": read})
	if r["ok"]:
		_form = {}


func _farm() -> void:
	var need: Array = core.horses_needing_name()
	if not need.is_empty():
		_name_horse(need[0])
		return
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_box.add_child(top)
	_gear(top)
	_status(top)
	_menu_from = _box.get_child_count()
	var loc: String = core.location()
	if loc != "stall":
		_form.erase("panel")
	var home: bool = core.horse_location() == loc      # the horse is here
	match _form.get("panel", ""):
		"food", "treats":
			_food_panel(_form["panel"])
			return
		"cabinet":
			_cabinet_panel()
			return
	if not core.travel_state().is_empty():
		pass      # on the way: nobody is there to groom or to mount (UX-20)
	elif loc == "stall":
		_stall_actions(home)
	elif loc in Catalog.OUTSIDE_GATE and home:
		button("act.mount", func(): core.mount(), "helmet")
	if care_active():
		return
	label("farm.where_to_go")
	var places := row()
	places.add_theme_constant_override("h_separation", 9)
	# FR-004 AC-2: the small ones get every place as a picture; its name is spoken and stands under the mouse.
	var all: Array = core.where_to_go_options()
	for p in (all if not all.is_empty() else ["stall", "paddock"]):
		if p != loc:
			var pp: String = p
			if all.is_empty():
				button("place." + p, func(): core.travel_to(pp), "places/" + p, places)
			else:
				var b := button("", func(): core.travel_to(pp), "places/" + p, places, "place." + p)
				b.custom_minimum_size = PLACE
				b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				b.add_theme_constant_override("icon_max_width", 80)
	for p in Catalog.PLACES:
		var pp: String = p
		if p != loc and (loc == "paddock" or not (p in Catalog.OUTSIDE_GATE)):
			button("act.lead." + p, func(): core.lead_horse_to(pp))


## FR-005 AC-2, FR-006: pause, the name of the chosen horse and its five bars, always at the top of the side panel, on foot
## and in the saddle.
func _status(top: Container) -> void:
	# UX-18: Space and gamepad A are both "jump" and "ui_accept", so the Pause button never takes the focus on the ride;
	# Esc and the gamepad menu button pause, and the mouse can still click it.
	var stop := button("", func(): core.pause(), "menu/pause", top, "pause.title")
	if core.screen() == "ride":
		stop.focus_mode = Control.FOCUS_NONE
	var chosen: Dictionary = core.horses().filter(func(h): return h["id"] == core.selected_horse())[0]
	var name := plain(core.format_case(chosen["name"], core.profile()["letter_case"]), top)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.add_theme_font_size_override("font_size", 30 if chosen["name"].length() <= 12 else 24)
	name.add_theme_constant_override("line_spacing", -6)
	var bars := VBoxContainer.new()
	bars.add_theme_constant_override("separation", 3)
	_box.add_child(bars)
	for b in Catalog.BARS:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		bars.add_child(r)
		_bar_pictures[b] = picture(load(ICON % ("bars/" + b)), r, Vector2(34, 34))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(320, 24)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.36, 0.62, 0.30)
		fill.set_corner_radius_all(10)
		bar.add_theme_stylebox_override("fill", fill)
		r.add_child(bar)
		_bars[b] = bar


## home: the horse is in its stall. Otherwise there is nobody to groom or feed, and one button fetches it (UX-20).
func _stall_actions(home: bool) -> void:
	if care_active():
		_care_info = label("care.stroke")
		return
	var actions := row()
	if home:
		for a in Catalog.CARE_ACTIONS:
			var aa: String = a
			button("care." + a, func(): _begin_care(aa), "care/" + a, actions)
		button("care.water", func(): core.fill_water(), "care/water", actions)
		button("stall.feed", func(): _open_panel("food"), "food/hay", actions)
		button("stall.treats", func(): _open_panel("treats"), "food/carrot", actions)
	else:
		button("act.lead.stall", func(): core.lead_horse_to("stall"), "places/stall", actions)
	button("stall.switch_horse", _switch_horse, "menu/switch_horse", actions)
	button("stall.cabinet", _cabinet, "awards/rosette", actions)


func _begin_care(action: String) -> void:
	if core.begin_care(action):
		refresh(0.0)


## A panel in place of the stable buttons. A player in the menu goes to its first thing, and afterwards back to the button that
## opened it.
func _open_panel(kind: String) -> void:
	var f := _root.get_viewport().gui_get_focus_owner()
	_form["opener"] = str(f.get_meta("fid", "")) if f != null else ""
	_form["panel"] = kind
	_rebuild(true)


func _close_panel() -> void:
	_form.erase("panel")
	_rebuild(true, _form.get("opener", ""))


func _food_panel(kind: String) -> void:
	var r := row()
	for item in (Catalog.FEEDS if kind == "food" else Catalog.TREATS):
		var it: String = item
		button("food." + item, func(): core.feed(it), "food/" + item, r)
	button("common.back", _close_panel)


func _switch_horse() -> void:
	for h in core.horses():
		if h["id"] != core.selected_horse():
			core.select_horse(h["id"])
			return


func _cabinet() -> void:
	if core.awards().is_empty():
		core.speak("cabinet.empty")
		return
	_open_panel("cabinet")
	if core.names_read_aloud():
		core.speak_all(_award_keys())


func _award_keys() -> Array:
	return core.awards().map(func(a): return a["label_key"])


## FR-017 AC-4: every award with its picture and its course, all at once.
func _cabinet_panel() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_box.add_child(head)
	button("", func(): core.speak_all(_award_keys()), "speaker", head, "common.speaker")
	plain(core.text("stall.cabinet"), head)
	for a in core.awards():
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		_box.add_child(r)
		picture(load(ICON % ("awards/" + ("medal_" + a["tier"] if a["type"] == "medal" else a["type"]))), r, Vector2(58, 58))
		var name := plain(a["label"], r)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name.add_theme_font_size_override("font_size", 26)
	button("common.back", _close_panel)


func _name_horse(id: String) -> void:
	var h: Dictionary = core.horses().filter(func(x): return x["id"] == id)[0]
	plain(core.text("horse.name_title") + " (" + core.text("horse." + h["type"]) + ")")
	speaker(core.naming_speech(), row())
	var suggestion: String = core.suggested_horse_name(id)
	var name := text_field("horse.name_title")
	name.text = _form.get("horse_name", suggestion)
	name.max_length = Catalog.NAME_MAX
	name.text_changed.connect(func(t): _form["horse_name"] = t)
	if _form.has("error"):
		_error(_form["error"])
		_focus_next = name
	label("name.hint")
	label("horse.coat_title")
	var coats := row()
	for c in core.coat_colors():
		var cid: String = c["id"]
		var b := button(c["name_key"], func(): core.set_coat(id, cid), "", coats)
		b.icon = _swatch(Catalog.COAT_RGB[cid])
	button("common.done", func(): _finish_horse_name(id, suggestion))


## A small square of the coat colour beside its name; the name text stays white for contrast (NFR-003).
func _swatch(color: Color) -> Texture2D:
	var img := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	img.fill_rect(Rect2i(3, 3, 34, 34), color)
	return ImageTexture.create_from_image(img)


func _finish_horse_name(id: String, suggestion: String) -> void:
	var r: Dictionary = core.name_horse(id, _form.get("horse_name", suggestion))
	_form.erase("horse_name")
	_form.erase("error")
	if not r["ok"]:
		_form["error"] = r["message_key"]
		core.speak(r["message_key"])
	_rebuild(true)


func _ride() -> void:
	var res: Dictionary = core.last_ride_result()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_box.add_child(top)
	_status(top)
	if not res.is_empty() and not core.ride_state()["on_course"]:
		_result(res)
		return
	_ride_info = plain("")
	_ride_info.custom_minimum_size = Vector2(0, 56)
	if core.ride_state()["on_course"]:
		return
	for c in core.courses():
		if c["location"] == core.location():
			var id: String = c["id"]
			if core.course_unlocked(id):
				button("act.start." + id, func(): core.start_course(id))
			else:
				label("course.locked")
	button("act.dismount", func(): core.dismount())


func _result(res: Dictionary) -> void:
	title("result.title")
	speaker(core.result_speech(), row())
	plain("%s: %s %s" % [core.text("ride.time"), res["time_text"], core.text("ride.seconds")])
	plain("%s: %d" % [core.text("ride.faults"), res["faults"]])
	for s in ["time", "clean", "mood"]:
		var stars := row()      # each star beside its own name
		picture(load(ICON % ("star" if res["stars"][s] else "star_empty")), stars)
		plain(core.text("result.star." + s), stars)
	var course: String = res["course"]
	# UX-19: the focus goes to "Uuesti", but only after a moment, so a jump pressed as the ride ends restarts nothing.
	_delay_focus = button("result.again", func(): core.start_course(course))
	_delay_left = RESULT_FOCUS_DELAY
	button("act.dismount", func(): core.dismount())


func _menu(title_key: String, items: Array, action: Callable, prefix: String) -> void:
	title(title_key)
	for it in items:
		var id: String = it["id"]
		var b := button(prefix + id, func(): action.call(id))
		if it.has("icon"):
			b.icon = load(it["icon"])


func _parent_gate() -> void:
	var task: Dictionary = core.open_parent_gate()
	title("parent.title")
	label("parent.question")
	plain("%d × %d = ?" % [task["a"], task["b"]])
	var answer := text_field("parent.question")
	answer.custom_minimum_size.x = 300
	answer.text_submitted.connect(func(s): core.answer_parent_gate(s))
	button("parent.ok", func(): core.answer_parent_gate(answer.text))
	button("common.back", func(): core.answer_parent_gate(""))
	label("settings.gate_note")


func _confirm() -> void:
	title("confirm.delete")
	button("confirm.no", func(): core.cancel_delete())
	button("confirm.yes", func(): core.confirm_delete())


func _reminder() -> void:
	var name: String = core.horses().filter(func(h): return h["id"] == core.selected_horse())[0]["name"]
	title("reminder.rest")
	_box.get_child(_box.get_child_count() - 1).text = core.text("reminder.rest", {"horse": name})
	button("reminder.end_game", func(): core.reminder_select("end_game"))
	button("reminder.continue", func(): core.reminder_select("continue"))


# ------------------------------------------------------------------ live values

func _live(delta: float) -> void:
	_blink += delta
	if _delay_focus != null:
		_delay_left -= delta
		if _delay_left <= 0.0:
			if is_instance_valid(_delay_focus) and _delay_focus.is_inside_tree() and not menu_focused():
				_quiet = true      # the result is being read aloud; the name of the button must not cut it off
				_delay_focus.grab_focus()
				_quiet = false
			_delay_focus = null
	if not _bars.is_empty():
		var values: Dictionary = core.bars()
		for b in _bars:
			_bars[b].value = values.get(b, 0.0)
			var ind: Dictionary = core.bar_indicator(b)
			var on: bool = not ind["blinking"] or fmod(_blink * ind["blink_hz"], 1.0) < 0.5
			# The picture of a low bar blinks by fading, never by turning red (FR-006 AC-5, FR-018 AC-2).
			_bar_pictures[b].modulate = Color.WHITE if on else Color(1, 1, 1, 0.3)
	if _ride_info != null:
		var rs: Dictionary = core.ride_state()
		if rs["on_course"]:
			var tenths := int(roundf(float(rs["elapsed"]) * 10.0))
			_ride_info.text = "%s %d,%d   %s %d" % [core.text("ride.time"), tenths / 10, tenths % 10,
				core.text("ride.faults"), rs["faults"]]
