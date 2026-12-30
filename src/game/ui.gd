extends CanvasLayer
## Screens and menus. Every screen is rebuilt from the facade when the facade's screen changes; every text comes
## from the text keys (NFR-010) through core.text(). Buttons are focusable, so keyboard and gamepad work (NFR-003).
## With read-aloud on, every control says its name on keyboard/gamepad focus and after 0.5 s of mouse hover
## (FR-019 AC-2, see voice()). The look is in ui_style.gd (FR-036), the way of the focus in ui_focus.gd.

const Catalog = preload("res://src/core/catalog.gd")
const Style = preload("res://src/game/ui_style.gd")
const Focus = preload("res://src/game/ui_focus.gd")
const SettingsUi = preload("res://src/game/ui_settings.gd")
const GraphicsUi = preload("res://src/game/ui_graphics.gd")
const ControlsUi = preload("res://src/game/ui_controls.gd")
const GateUi = preload("res://src/game/ui_gate.gd")
const Overlay = preload("res://src/game/ui_overlay.gd")
const ICON := "res://assets/ui/%s.svg"
const HOVER_SECONDS := 0.5
const RESULT_FOCUS_DELAY := 0.8

## FR-035: the panel beside the 3D view takes at most a quarter of the screen (480 of 1920) and shows everything at once.
const SIDE_AT := 16.0
const SIDE_WIDTH := 428.0       # inside; with the panel's margins of 18 it is 464 wide and ends at 480
const SIDE_END := 480.0         # the messages stand to the right of it
## The other panels stand in the middle, under the room for a message, so no message covers a heading.
const MESSAGE_ROOM := 104.0
const BOTTOM_ROOM := 28.0
const START_CARD := 262.0
const WIDTH := {"profile_create": 1660, "gate": 880, "pause": 560, "parent_gate": 680, "settings": 1700,
	"controls": 1740, "graphics": 900, "confirm_delete": 780, "reminder": 780, "farm": 1080}      # farm: naming a horse
const GAP := 12
const TILE_MARGIN := 11.0       # above and below what is on a tile of the side panel
## The tone of every action of the stable (FR-036 AC-3).
const TONE := {"brush": "Sand", "comb": "Rose", "hooves": "Green", "water": "Blue", "feed": "Yellow", "treats": "Lilac"}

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
var _player := ""            # whose letters the messages are in
var _form := {}
var _bars := {}
var _bar_pictures := {}
var _ride_info: Label
var _care_info: Label
var _blink := 0.0
var _quiet := false          # true while the UI itself moves the focus: no name is read then
var _focus_next: Control     # the control that gets the focus after a rebuild (e.g. the field with an error)
var _home: Control           # the control that has the focus when the screen opens; null: the first one of the menu
var _rebuilt_at := 0
var _mouse_moved_at := 0
var _mouse_held := false     # the left button is down on a button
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
	if event.is_action_pressed("menu") and _walk_view() and menu_focused():      # FR-038 AC-2: Tab and Y lead back to walking
		leave_menu()
		get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion:
		_mouse_moved_at = Time.get_ticks_msec()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_held = event.pressed and get_viewport().gui_get_hovered_control() is BaseButton
		if not event.pressed:
			# FR-037: only when the click is over and has done its work. Letting go of the focus breaks off a click that is still held.
			_after_click.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:      # the release will never be heard of
		_mouse_held = false


## A mouse click on the farm leaves no focus behind: the arrow keys walk again (FR-037 AC-4).
func _after_click() -> void:
	if core != null:
		leave_menu()


func setup(c) -> void:
	core = c
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_root)
	_overlay = Overlay.new()
	add_child(_overlay)
	_overlay.setup(self)
	_apply_style()      # a message may come before the first screen


## Rebuilds the screen when it changed; refreshes live values every frame.
func refresh(delta: float, force := false) -> void:
	var key := _screen_key()
	if key != _shown and _mouse_held and not force:      # nothing is built anew or moved under a button that is being clicked
		_overlay.update(delta)
		return
	if key != _shown or force:
		var same_screen := key.get_slice("/", 0) == _shown.get_slice("/", 0)
		_shown = key
		# A message belongs to the screen it came on, and its letters to the player (UX-13).
		var player := str(core.profile().get("id", ""))
		if player != _player or not same_screen:
			_overlay.leave()
		_player = player
		_rebuild(same_screen)
	_live(delta)
	_fit()
	_overlay.update(delta)


func toast(key: String) -> void:
	if _form.get("error", "") != key:      # that one stands under its field already
		_overlay.message(core.text(key))


func toast_text(s: String) -> void:
	_overlay.message(s, 5.0)


## FR-018 AC-1: a praise in words, with stars flying up. A task that is already open is not solved yet, so the praise for what came
## before is only heard there.
func praise(key: String) -> void:
	if core.screen() == "gate":
		return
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
	if s == "graphics":      # the sizes on the page change with the window
		return "graphics/%s/%s" % [core.settings()["fullscreen"], core.graphics_options()]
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
	_overlay.hide_name()
	if _root.is_inside_tree():
		_root.get_viewport().gui_release_focus()   # the old controls stay until freed; none may keep the focus
	_delay_focus = null
	_bars = {}
	_bar_pictures = {}
	_ride_info = null
	_care_info = null
	_focus_next = null
	_home = null
	_menu_from = 0
	_apply_style()
	_make_panel()
	match core.screen():
		"start": _start()
		"profile_create": _create()
		"farm": _farm()
		"gate": GateUi.build(self, core)
		"ride": _ride()
		"pause": _pause()
		"controls": ControlsUi.build(self, core)
		"parent_gate": _parent_gate()
		"settings": SettingsUi.build(self, core)
		"graphics": GraphicsUi.build(self, core)
		"confirm_delete": _confirm()
		"reminder": _reminder()
	for i in 3:      # widths first, then the heights that follow from them
		_fitted = Vector2.ZERO
		_fit()
		settle(_panel)
	_fit()
	_rebuilt_at = Time.get_ticks_msec()
	_quiet = true
	if _focus_next != null:
		_focus_next.grab_focus()
	elif _delay_focus != null or care_active():
		pass   # a jump/brush press (Space, gamepad A = ui_accept) must not land on a button
	elif _walk_view():
		# FR-004 AC-1: the farm starts in walking mode; only a player already in the menu stays in it.
		if keep != "" and not Focus.named(_box, keep):
			_focus_menu()
	elif keep == "" or not Focus.named(_box, keep):
		_focus_menu()
	_quiet = false
	if _at_side() and _root.is_inside_tree() and not get_tree().process_frame.is_connected(_link_rows):
		get_tree().process_frame.connect(_link_rows, CONNECT_ONE_SHOT)      # once the controls have their places


func _make_panel() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if _at_side() else Control.PRESET_CENTER)
	_root.add_child(_panel)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(_panel_width(), 0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true   # a focused control (e.g. a field with an error) scrolls into view
	_panel.add_child(_scroll)
	_pad = MarginContainer.new()      # room for the focus ring and the shadows, which the scroll area would cut off
	for side in ["left", "top", "right", "bottom"]:
		_pad.add_theme_constant_override("margin_" + side, 20 if side == "bottom" and not _side_panel() else Style.RING_ROOM)
	_scroll.add_child(_pad)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = inner_width()
	_box.add_theme_constant_override("separation", 10 if _side_panel() else 16)
	_pad.add_child(_box)


func _panel_width() -> float:
	if _side_panel():
		return SIDE_WIDTH
	if core.screen() == "start":      # as wide as its cards: up to four players, or three and "Uus mängija"
		var s: Dictionary = core.start_screen()
		return maxi(2, s["profiles"].size() + int(s["new_player_button"])) * (START_CARD + GAP) - GAP + 2.0 * Style.RING_ROOM
	return WIDTH[core.screen()]


## How wide a row of the panel is.
func inner_width() -> float:
	return _panel_width() - 2.0 * Style.RING_ROOM


## The room above a panel in the middle. No message comes while the settings or the controls are open, and they need the height.
func _top_room() -> float:
	return BOTTOM_ROOM if core.screen() in ["settings", "controls"] else MESSAGE_ROOM


## Lays out everything in a card at once. Godot does it only at the end of the frame, and a wrapped text says until then that it is
## one letter wide and very high: a new card would be seen far too high for a moment.
func settle(c: Node) -> void:
	if c is Container:
		c.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for child in c.get_children():
		settle(child)
	if c is Label or c is Button:
		c.update_minimum_size()      # it has its width now, and its height follows from that


## Makes the panel as high as its contents. What is in it can change later (a percentage while brushing, the size of the window),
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
	var margins := _panel.get_theme_stylebox("panel").get_minimum_size().y
	var room := _root.size.y - (2.0 * SIDE_AT if _at_side() else _top_room() + BOTTOM_ROOM)
	_scroll.custom_minimum_size.y = minf(want.y, room - margins)
	_panel.reset_size()
	_panel.position = Vector2(SIDE_AT, SIDE_AT) if _at_side() else Vector2((_root.size.x - _panel.size.x) / 2.0,
		maxf(_top_room(), (_root.size.y - _panel.size.y) / 2.0))


## The narrow panel at the left edge, beside the 3D view. Naming a horse is a form of its own in the middle.
func _side_panel() -> bool:
	return core.screen() == "ride" or core.screen() == "farm" and core.horses_needing_name().is_empty()


## The panel stands at the left edge, so that the picture beside it is seen: the side panel, and the graphics page (FR-039 AC-8).
func _at_side() -> bool:
	return _side_panel() or core.screen() == "graphics"


## Where the part of the screen beside the menu starts.
func side_room() -> float:
	return SIDE_END if _side_panel() else 0.0


func _apply_style() -> void:
	var theme := Style.theme(load(core.font_path(core.profile().get("letter_case", "lower"))), _at_side())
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
	if _home != null:
		_home.grab_focus()
		return
	for c in _box.get_children().slice(_menu_from):
		if Focus.can_focus(c):
			c.grab_focus()
			return
		if Focus.first(c):
			return
	Focus.first(_box)


func _link_rows() -> void:
	if is_instance_valid(_box) and _at_side():
		Focus.link_rows(_box)


# ------------------------------------------------------------------ building blocks

## The heading of a screen, with the speaker button at the right end of its line.
func head(text: String, speech := []) -> HBoxContainer:
	var r := line()
	var l := _grow(plain(text, r))
	l.theme_type_variation = "Title"
	if not speech.is_empty():
		speaker(speech, r)
	return r


## A row; its controls keep their own width unless they grow.
func line(parent: Node = null) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", GAP)
	(parent if parent != null else _box).add_child(r)
	return r


## A row that begins a new line when it is full (things to count, dots of a hint). count things of one size in this width: then its
## height is known at once and not only after two layout passes.
func flow(parent: Node = null, gap := GAP, count := 0, each := Vector2.ZERO, width := INF) -> HFlowContainer:
	var r := HFlowContainer.new()
	var in_line := maxi(1, floori((width + gap) / (each.x + gap))) if count > 0 else 1
	r.custom_minimum_size.y = maxi(1, ceili(float(count) / in_line)) * (each.y + gap) - gap if each.y > 0.0 else 0.0
	r.alignment = FlowContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("h_separation", gap)
	r.add_theme_constant_override("v_separation", gap)
	(parent if parent != null else _box).add_child(r)
	return r


func grid(columns: int, parent: Node = null) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", GAP)
	g.add_theme_constant_override("v_separation", GAP)
	(parent if parent != null else _box).add_child(g)
	return g


## A pale field for things that belong together; returns the column inside.
func well(parent: Node = null, margin := 18.0) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.well(margin))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(parent if parent != null else _box).add_child(p)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	return v


func label(key: String, params := {}) -> Label:
	return plain(core.text(key, params))


## The name of a question or a group, in the softer colour.
func sub(key: String) -> Label:
	var l := label(key)
	l.theme_type_variation = "Sub"
	return l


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


## Lets a label take the free width of its row and break its text there.
func _grow(l: Label) -> Label:
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A button with a text, as wide as its row allows. kind: a type of ui_style.gd. icon: a picture before the text.
func button(key: String, action: Callable, kind := "", parent: Node = null, icon := "") -> Button:
	var b := Button.new()
	b.theme_type_variation = kind
	b.text = core.text(key) if key != "" else ""
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 60.0 if _side_panel() else 72.0
	if icon != "":
		b.icon = load(ICON % icon)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 42)
		b.add_theme_constant_override("h_separation", 16)
	_finish(b, action, parent, "%s|%s" % [key, icon], key)
	if icon != "":
		_indent(b, 18.0 if _side_panel() else 34.0)
	return b


## Moves the picture and the text of a wide button away from its round left end.
func _indent(b: Button, left: float) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var s: StyleBoxFlat = b.get_theme_stylebox(state).duplicate()
		s.content_margin_left = left
		b.add_theme_stylebox_override(state, s)


## A button with only a picture. Its name is in tooltip_text, but Godot draws nothing: its tooltip lies at the pointer, over the
## picture. The overlay shows the name below the button instead (show_name).
class PictureButton extends Button:
	func _get_tooltip(_at: Vector2) -> String:
		return ""


## A small button with only a picture; its name is spoken and stands below it when the mouse rests there.
func icon_button(icon: String, name_key: String, action: Callable, parent: Node) -> Button:
	var b := PictureButton.new()
	b.icon = load(ICON % icon)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2.ONE * (56.0 if _side_panel() else 68.0)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_constant_override("icon_max_width", 34 if _side_panel() else 40)
	b.tooltip_text = core.text(name_key)
	_finish(b, action, parent, "%s|%s" % [name_key, icon], name_key)
	return b


## A card with only a picture (faces, answers, places of the small ones). say: its spoken name, a text key or several.
func picture_button(texture: Texture2D, say, action: Callable, parent: Node, shown_size: float, kind := "Card") -> Button:
	var b := PictureButton.new()
	b.theme_type_variation = kind
	b.icon = texture
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = shown_size + 20.0
	b.add_theme_constant_override("icon_max_width", int(shown_size))
	if say is String:
		b.tooltip_text = core.text(say)
	_finish(b, action, parent, "%s|%s" % [say, texture.resource_path], say)
	return b


## A button with a picture over its name. width: of the button, known beforehand so that the name can be broken into lines;
## two_lines: also a short one, so that the pictures of a row stand level.
func tile(text: String, texture: Texture2D, action: Callable, kind: String, parent: Node, width: float, picture_size := 40.0, say = "", two_lines := false) -> Button:
	var b := Button.new()
	b.theme_type_variation = kind      # no tooltip: the name stands on the button
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var both := VBoxContainer.new()
	both.add_theme_constant_override("separation", 2 if _side_panel() else 8)
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.set_anchors_preset(Control.PRESET_FULL_RECT)
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(both)
	picture(texture, both, Vector2.ONE * picture_size).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines := _in_lines(text, width - 16.0, 24)
	if two_lines and not lines.contains("\n") and lines.contains(" "):
		lines[lines.find(" ")] = "\n"
	var name := plain(lines, both)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name.add_theme_font_size_override("font_size", 24)      # NFR-003 minimum text height
	name.add_theme_constant_override("line_spacing", -5)
	var font: Font = _root.theme.default_font
	if font.get_multiline_string_size(name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x > width - 16.0:      # one very long word
		name.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		name.custom_minimum_size = Vector2(0, 2.0 * font.get_height(24))
	b.custom_minimum_size.y = both.get_combined_minimum_size().y + 28.0      # in the side panel _level() decides
	_finish(b, action, parent, text, say)
	return b


## Gives the names in each row of tiles the same height and every tile the same margin, so that the pictures stand level and
## equally far from the edge, also when only one of the names needs two lines. The tiles must be in the panel already: only there
## do the names have their font.
func _level(tiles: GridContainer) -> void:
	for i in range(0, tiles.get_child_count(), tiles.columns):
		var row := tiles.get_children().slice(i, i + tiles.columns)
		var names := row.map(func(b): return b.get_child(0).get_child(1))
		var high: float = names.map(func(l): return l.get_combined_minimum_size().y).max()
		for l: Label in names:
			l.custom_minimum_size.y = high
		for b: Button in row:
			b.custom_minimum_size.y = b.get_child(0).get_combined_minimum_size().y + 2.0 * TILE_MARGIN


func _finish(b: Button, action: Callable, parent: Node, fid: String, say) -> void:
	b.pressed.connect(action)
	(parent if parent != null else _box).add_child(b)
	b.set_meta("fid", fid)
	voice(b, say)


## Breaks a name at its spaces so that every line fits the width.
func _in_lines(s: String, width: float, size: int) -> String:
	var font: Font = _root.theme.default_font
	var out := ""
	var line_ := ""
	for word in s.split(" "):
		var longer := word if line_ == "" else line_ + " " + word
		if line_ != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			out += line_ + "\n"
			line_ = word
		else:
			line_ = longer
	return out + line_


## Shows a choice as chosen: a chip filled with the main colour, a card framed with it (FR-036 AC-4).
func select(b: Button, on: bool) -> Button:
	b.toggle_mode = true
	b.button_pressed = on
	return b


## One question whose answers are chips in a row, or in rows of `columns`. items: [value, text, spoken name]; on_pick gets the value.
## Returns the chosen one.
func chips(items: Array, chosen, on_pick: Callable, fid: String, parent: Node = null, high := 64.0, columns := 0) -> Button:
	var r: Container = line(parent) if columns == 0 else grid(columns, parent)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_constant_override("v_separation", 7)
	var taken: Button = null
	for it in items:
		var value = it[0]
		var b := button("", func(): on_pick.call(value), "Chip", r)
		b.text = it[1]
		b.add_theme_font_size_override("font_size", 26 if columns == 0 else 24)
		b.add_theme_constant_override("line_spacing", -6)
		b.custom_minimum_size.y = high
		if high < 64.0:      # low ones have room for one line only, so a long name gets more of the row
			b.custom_minimum_size.x = _root.theme.default_font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x + 20.0
		b.size_flags_stretch_ratio = 1.5 if items.size() > 4 and b.text.length() > 14 else 1.0
		b.set_meta("fid", "%s|%s" % [fid, value])
		voice(b, it[2])
		if select(b, value == chosen).button_pressed:
			taken = b
	if columns == 0:
		Focus.link_along(r.get_children())      # Godot itself would go from a chip to a slider close below it
	return taken


## [value, text, spoken name] of text keys that end in the value.
func choices(ids: Array, prefix: String) -> Array:
	return ids.map(func(id): return [id, core.text(prefix + id), prefix + id])


## An on/off choice as two chips "Sees" / "Väljas", shown like every other choice (a switch would show its state only by a small
## picture). on_change gets the new value.
## With `high` for a page with little room, everything stands on one line.
func on_off(title_key: String, on: bool, on_change: Callable, high := 0.0) -> void:
	var r: HBoxContainer = null
	if high > 0.0:
		r = line()
		var name := plain(core.text(title_key), r)
		name.theme_type_variation = "Sub"
		name.custom_minimum_size.x = 300.0
	else:
		sub(title_key)
	chips([[true, core.text("settings.on"), "settings.on"], [false, core.text("settings.off"), "settings.off"]], on, on_change, title_key, r, high if high > 0.0 else 64.0)


## "Tagasi" at the right end of a heading.
func back_button(action: Callable, heading: Node) -> void:
	var b := button("common.back", action, "", heading, "menu/back")
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size = Vector2(230, 60)


## A key of the keyboard, or a round button of the gamepad, as it looks there.
func key_cap(name: String, is_round: bool, parent: Node) -> Label:
	var cap := plain(name, parent)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.custom_minimum_size = Vector2(46, 46)
	cap.add_theme_font_size_override("font_size", 26)
	var look := Style.frame(Style.box(Color.WHITE, 23 if is_round else 12), 3, Style.EDGE)
	if not is_round:
		look.border_width_bottom = 7
		if name.length() > 1:
			look.content_margin_left = 14.0
			look.content_margin_right = 14.0
	cap.add_theme_stylebox_override("normal", look)
	return cap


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
				_overlay.show_name(now)
				_say_name(key)))
	var leave := func():
		c.set_meta("hover", null)
		_overlay.hide_name()
	c.mouse_exited.connect(leave)
	if c is BaseButton:      # what the press brings (a hint, a praise) is not talked over by the name
		c.button_down.connect(leave)


func _say_name(key) -> void:
	var form_choice = null
	if core.screen() == "profile_create":
		form_choice = _form.get("read")
		if form_choice == null and str(_form.get("age", "")) != "":
			form_choice = core.default_read_aloud(_form["age"])
	if core.names_read_aloud(form_choice):
		core.speak_name(key)


func speaker(keys: Array, parent: Node) -> void:
	icon_button("speaker", "common.speaker", func(): core.speak_all(keys), parent)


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
func text_field(key: String, parent: Node = null) -> LineEdit:
	var f := LineEdit.new()
	f.keep_editing_on_text_submit = true      # after a wrong answer the next one can be typed at once
	f.context_menu_enabled = false            # the engine's own dark menu; the keys for copying and pasting still work
	f.drag_and_drop_selection_enabled = false
	f.custom_minimum_size.y = 72.0
	(parent if parent != null else _box).add_child(f)
	voice(f, key)
	return f


func _gear(parent: Node) -> void:
	icon_button("gear", "parent.title", func(): core.open_parent_gate(), parent)


## An error or hint about one field, shown right under that field: dark blue text in a framed box, so it is not
## shown by colour alone and never in red (FR-012, FR-018 AC-2).
func _error(key: String) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Style.frame(Style.box(Color("e8f0fd"), 20, 14.0), 3, Style.RING))
	_box.add_child(box)
	var l := _grow(plain(core.text(key), box))
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color("173f8f"))


# ------------------------------------------------------------------ screens

func _start() -> void:
	var top := head(core.text("start.title"), ["start.title"])
	_gear(top)
	_menu_from = _box.get_child_count()      # the first focus is on a player, not on the parent's button
	var s: Dictionary = core.start_screen()
	var r := line()
	for p in s["profiles"]:
		if p["readable"]:
			var id: String = p["id"]
			var b := tile(p["name"], _face(p["avatar"]), func(): core.select_profile(id), "Card", r, START_CARD, 130.0)
			b.set_meta("fid", "profile|" + id)
		else:
			_grow(plain(core.text(p["message_key"]), well(r))).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if s["new_player_button"]:
		tile(core.text("start.new_player"), load(ICON % "menu/new_player"), func(): core.begin_new_profile(), "Card", r, START_CARD, 130.0, "start.new_player")
	if s["message_key"] != "":
		sub(s["message_key"])
	button("start.controls", func(): core.open_controls(), "", null, "menu/controls")


func _face(avatar: Dictionary) -> Texture2D:
	return load(ICON % ("faces/%s_%s" % [avatar["gender"], avatar["face"]]))


func _create() -> void:
	if _form.get("for", "") != "create":
		_form = {"for": "create", "gender": "girl", "face": "face1", "age": "", "case": "lower", "read": null}
	var whole := _box
	var halves := _two_columns([740.0, 0.0])
	_box = halves[0]
	head(core.text("create.name"), ["create.name", "name.hint"])
	var name := text_field("create.name")
	name.text = _form.get("name", "")
	name.max_length = Catalog.NAME_MAX
	name.text_changed.connect(func(t): _form["name"] = t)
	_home = name
	if _form.get("error_field", "") == "name":
		_error(_form["error"])
		_focus_next = name
	label("name.hint").theme_type_variation = "Note"
	sub("create.picture")
	chips(choices(["girl", "boy"], "create."), _form["gender"], func(v): _set_form("gender", v), "gender")
	var faces := grid(4)
	for f in Catalog.face_ids():
		var ff: String = f
		var b := picture_button(load(ICON % ("faces/%s_%s" % [_form["gender"], f])), "create.picture", func(): _set_form("face", ff), faces, 118.0)
		b.set_meta("fid", "face|" + f)
		b.set_meta("titled", true)      # "Vali oma pilt" stands above all the faces already
		select(b, _form["face"] == f)
	_box = halves[1]
	_create_choices(halves[1].get_meta("width"))
	_box = whole


## The right half of the form: age, letters, reading aloud and the way on.
func _create_choices(width: float) -> void:
	sub("create.age")
	var ages := line()
	for a in core.age_groups():      # FR-002 AC-4: the cake has a candle for every year
		var id: String = a["id"]
		var b := tile(core.text("age." + id), load(a["icon"]), func(): _set_form("age", id), "Card", ages, (width - 4.0 * GAP) / 5.0, 76.0, "age." + id, true)
		b.set_meta("fid", "age|" + id)
		select(b, _form["age"] == id)
	if _form.get("error_field", "") == "age":
		_error(_form["error"])
		_focus_next = ages.get_child(0)
	sub("create.letters")
	chips(choices(core.letter_cases(), "case."), _form["case"], func(v): _set_form("case", v), "case")
	var read: bool = _form["read"] if _form["read"] != null else core.default_read_aloud(_form["age"])
	on_off("create.read_aloud", read, func(on): _set_form("read", on))
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(space)
	var last := line()
	if core.can_cancel_new_profile():
		button("common.back", func(): core.cancel_new_profile(), "", last).size_flags_stretch_ratio = 0.4
	_main_button("create.start", _create_profile, last)


## The one main action of a screen, with an arrow before its name.
func _main_button(key: String, action: Callable, parent: Node = null) -> Button:
	var b := button(key, action, "Main", parent)
	b.custom_minimum_size.y = 88.0
	b.add_theme_font_size_override("font_size", 36)
	var arrow := picture(load(ICON % "menu/continue"), b, Vector2.ONE * 34.0)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.resized.connect(func():
		var wide: float = _root.theme.default_font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		arrow.size = Vector2.ONE * 34.0
		arrow.position = Vector2((b.size.x - wide) / 2.0 - 46.0, (b.size.y - 34.0) / 2.0))
	return b


## Two columns side by side in the panel; returns them. widths: 0 takes what is left.
func _two_columns(widths := [0.0, 0.0], gap := 44.0) -> Array:
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", int(gap))
	_box.add_child(both)
	var fixed: float = widths[0] + widths[1]
	var free := widths.count(0.0)
	var out := []
	for w: float in widths:
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = w if w > 0.0 else (inner_width() - gap - fixed) / free
		column.set_meta("width", column.custom_minimum_size.x)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 12)
		both.add_child(column)
		out.append(column)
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
	_status()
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
		button("act.mount", func(): core.mount(), "Lilac", null, "helmet")
	if care_active():
		return
	sub("farm.where_to_go")
	_places(loc)
	for p in Catalog.PLACES:
		var pp: String = p
		if p != loc and (loc == "paddock" or not (p in Catalog.OUTSIDE_GATE)):
			button("act.lead." + p, func(): core.lead_horse_to(pp), "Green", null, "places/" + p)


## FR-004 AC-2: the small ones get every place as a picture; its name is spoken and stands under the mouse.
func _places(loc: String) -> void:
	var all: Array = core.where_to_go_options()
	if all.is_empty():
		for p in ["stall", "paddock"]:
			var pp: String = p
			if p != loc:
				button("place." + p, func(): core.travel_to(pp), "", null, "places/" + p)
		return
	var row := line()
	for p in all:
		var pp: String = p
		if p != loc:
			picture_button(load(ICON % ("places/" + p)), "place." + p, func(): core.travel_to(pp), row, 64.0, "Button")


## FR-005 AC-2, FR-006: the name of the chosen horse and its five bars, always at the top of the side panel, on foot and in the
## saddle; beside the name the buttons for the parent and the pause.
func _status() -> void:
	var top := line()
	var chosen: Dictionary = core.horses().filter(func(h): return h["id"] == core.selected_horse())[0]
	var name := _grow(plain(in_letters(chosen["name"]), top))
	name.theme_type_variation = "Title"
	if chosen["name"].length() > 12:
		name.add_theme_font_size_override("font_size", 25)
		name.add_theme_constant_override("line_spacing", -6)
	if core.screen() == "farm":
		_gear(top)
	# UX-18: Space and gamepad A are both "jump" and "ui_accept", so the Pause button never takes the focus on the ride;
	# Esc and the gamepad menu button pause, and the mouse can still click it.
	var stop := icon_button("menu/pause", "pause.title", func(): core.pause(), top)
	if core.screen() == "ride":
		stop.focus_mode = Control.FOCUS_NONE
	var bars := VBoxContainer.new()
	bars.add_theme_constant_override("separation", 3)
	_box.add_child(bars)
	for b in Catalog.BARS:
		var r := line(bars)
		_bar_pictures[b] = picture(load(ICON % ("bars/" + b)), r, Vector2(32, 32))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(200, 18)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		bar.add_theme_stylebox_override("fill", Style.bar_fill(b))
		r.add_child(bar)
		_bars[b] = bar


## home: the horse is in its stall. Otherwise there is nobody to groom or feed, and one button fetches it (UX-20).
func _stall_actions(home: bool) -> void:
	if care_active():
		_care_info = _grow(plain(core.text("care.stroke"), well()))
		return
	if not home:
		button("act.lead.stall", func(): core.lead_horse_to("stall"), "Green", null, "places/stall")
	var actions := grid(2)
	if home:
		for a in Catalog.CARE_ACTIONS:
			var aa: String = a
			_action("care." + a, func(): _begin_care(aa), "care/" + a, TONE[a], actions)
		_action("care.water", func(): core.fill_water(), "care/water", TONE["water"], actions)
		_action("stall.feed", func(): _open_panel("food"), "food/hay", TONE["feed"], actions)
		_action("stall.treats", func(): _open_panel("treats"), "food/carrot", TONE["treats"], actions)
	_action("stall.switch_horse", _switch_horse, "menu/switch_horse", "Button", actions)
	_action("stall.cabinet", _cabinet, "awards/rosette", "Button", actions)
	_level(actions)


## A button of the side panel: a picture with its name under it, half a row wide.
func _action(key: String, action: Callable, icon: String, kind: String, parent: Node) -> void:
	var b := tile(core.text(key), load(ICON % icon), action, kind, parent, (inner_width() - GAP) / 2.0, 38.0, key)
	b.set_meta("fid", "%s|%s|" % [key, icon])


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
	sub("stall.feed" if kind == "food" else "stall.treats")
	var r := grid(2)
	var items: Array = Catalog.FEEDS if kind == "food" else Catalog.TREATS
	for item in items:
		var it: String = item
		_action("food." + item, func(): core.feed(it), "food/" + item, TONE["feed" if kind == "food" else "treats"], r)
	if items.size() % 2 == 1:      # beside the last treat, so that neither stands alone
		_action("common.back", _close_panel, "menu/back", "Button", r)
	else:
		button("common.back", _close_panel)
	_level(r)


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
	head(core.text("stall.cabinet"), _award_keys())
	for a in core.awards():
		var r := line()
		picture(load(ICON % ("awards/" + ("medal_" + a["tier"] if a["type"] == "medal" else a["type"]))), r, Vector2(52, 52))
		_grow(plain(a["label"], r)).add_theme_font_size_override("font_size", 25)
	button("common.back", _close_panel)


func _name_horse(id: String) -> void:
	var h: Dictionary = core.horses().filter(func(x): return x["id"] == id)[0]
	head(core.text("horse.name_title") + " (" + core.text("horse." + h["type"]) + ")", core.naming_speech())
	var suggestion: String = core.suggested_horse_name(id)
	var name := text_field("horse.name_title")
	name.text = _form.get("horse_name", suggestion)
	name.max_length = Catalog.NAME_MAX
	name.text_changed.connect(func(t): _form["horse_name"] = t)
	_home = name
	if _form.has("error"):
		_error(_form["error"])
		_focus_next = name
	label("name.hint").theme_type_variation = "Note"
	sub("horse.coat_title")
	var coats := line()
	for c in core.coat_colors():
		var cid: String = c["id"]
		var b := button(c["name_key"], func(): _set_coat(id, cid), "Card", coats)
		b.icon = _swatch(Catalog.COAT_RGB[cid])
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 25)
		b.set_meta("fid", "coat|" + cid)
		select(b, h["coat"] == cid)
	_main_button("common.done", func(): _finish_horse_name(id, suggestion))


func _set_coat(id: String, coat: String) -> void:
	core.set_coat(id, coat)
	_rebuild(true)


## A round sample of a coat colour with an edge of the same tone, dark enough for the white coat too (NFR-003).
func _swatch(color: Color) -> Texture2D:
	var img := Image.new()
	var edge := color.darkened(0.42) if color.get_luminance() > 0.5 else color
	img.load_svg_from_string("<svg width=\"76\" height=\"76\"><circle cx=\"38\" cy=\"38\" r=\"34\" fill=\"#%s\" stroke=\"#%s\" stroke-width=\"5\"/></svg>" % [
		color.to_html(false), edge.to_html(false)])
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
	_status()
	if not res.is_empty() and not core.ride_state()["on_course"]:
		_result(res)
		return
	if core.ride_state()["on_course"]:
		_ride_info = plain("", well())
		_ride_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_ride_info.add_theme_font_size_override("font_size", 30)
		return
	for c in core.courses():
		if c["location"] == core.location():
			var id: String = c["id"]
			if core.course_unlocked(id):
				button("act.start." + id, func(): core.start_course(id), "Main")
			else:
				_grow(plain(core.text("course.locked"), well()))
	button("act.dismount", func(): core.dismount())


func _result(res: Dictionary) -> void:
	head(core.text("result.title"), core.result_speech())
	var numbers := well()
	plain("%s: %s %s" % [core.text("ride.time"), res["time_text"], core.text("ride.seconds")], numbers)
	plain("%s: %d" % [core.text("ride.faults"), res["faults"]], numbers)
	for s in ["time", "clean", "mood"]:
		var stars := line()      # each star beside its own name
		picture(load(ICON % ("star" if res["stars"][s] else "star_empty")), stars)
		plain(core.text("result.star." + s), stars)
	var course: String = res["course"]
	# UX-19: the focus goes to "Uuesti", but only after a moment, so a jump pressed as the ride ends restarts nothing.
	_delay_focus = button("result.again", func(): core.start_course(course), "Main")
	_delay_left = RESULT_FOCUS_DELAY
	button("act.dismount", func(): core.dismount())


func _pause() -> void:
	head(core.text("pause.title"))
	for it in core.pause_menu():
		var id: String = it["id"]
		var b := button("pause." + id, func(): core.pause_select(id), "Main" if id == "continue" else "", null, "menu/" + id)
		b.icon = load(it["icon"])
		b.custom_minimum_size.y = 84.0
		b.add_theme_font_size_override("font_size", 32)


func _parent_gate() -> void:
	var task: Dictionary = core.open_parent_gate()
	head(core.text("parent.title"))
	sub("parent.question")
	var sum := plain("%d × %d = ?" % [task["a"], task["b"]], well())
	sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sum.add_theme_font_size_override("font_size", 60)
	var answer := text_field("parent.question")
	answer.alignment = HORIZONTAL_ALIGNMENT_CENTER
	answer.text_submitted.connect(func(s): core.answer_parent_gate(s))
	var r := line()
	button("common.back", func(): core.answer_parent_gate(""), "", r)
	button("parent.ok", func(): core.answer_parent_gate(answer.text), "Main", r)
	label("settings.gate_note").theme_type_variation = "Note"


func _confirm() -> void:
	head(core.text("confirm.delete"))
	var who: Dictionary = core.player_to_delete()      # UX-40: with several players a wrong row must be noticed here
	var player := line(well())
	picture(_face(who["avatar"]), player, Vector2.ONE * 96.0)
	_grow(plain(in_letters(who["name"]), player)).theme_type_variation = "Title"
	var r := line()
	button("confirm.no", func(): core.cancel_delete(), "Main", r)
	button("confirm.yes", func(): core.confirm_delete(), "", r)


func _reminder() -> void:
	var name: String = core.horses().filter(func(h): return h["id"] == core.selected_horse())[0]["name"]
	head(core.text("reminder.rest", {"horse": name}))
	var r := line()
	button("reminder.end_game", func(): core.reminder_select("end_game"), "Main", r)
	button("reminder.continue", func(): core.reminder_select("continue"), "", r)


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
