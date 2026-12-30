extends "res://tests/acceptance/game/scene_suite.gd"
## Base class of the screen tests: they read what the player can see on the real user interface and press it with mouse,
## keyboard and gamepad events sent to the window, never by calling the logic. "Can see" means shown, not transparent
## and fully inside the screen and every scroll or clipping area. Nodes are found by their text and picture, not by name
## or path. The logic (core) is used only to bring the game to a situation and to see what a press did.

const ICONS := "res://assets/ui/"


# ---------------------------------------------------------------- what the player sees

## One line of text: line breaks and double spaces do not count.
func norm(s: String) -> String:
	return " ".join(s.replace("\n", " ").replace("\t", " ").split(" ", false))


func opacity(c: CanvasItem) -> float:
	var a := c.self_modulate.a
	var n: Node = c
	while n is CanvasItem:
		a *= n.modulate.a
		n = n.get_parent()
	return a


func in_view(c: Control) -> bool:
	var r := c.get_global_rect()
	var limits := [Rect2(Vector2.ZERO, SCREEN)]
	var p := c.get_parent()
	while p is Control:
		if p is ScrollContainer or p.clip_contents:
			limits.append(p.get_global_rect())
		p = p.get_parent()
	return r.size.x > 1.0 and r.size.y > 1.0 and limits.all(func(l): return l.grow(1.0).encloses(r))


func shown(c: Control) -> bool:
	return c.is_visible_in_tree() and not c.is_queued_for_deletion() and opacity(c) > 0.3 and in_view(c)


func controls(type: String) -> Array:
	return ui.find_children("*", type, true, false).filter(shown)


func text_of(c: Control) -> String:
	if c is Label or c is Button or c is LineEdit:
		return norm(c.text)
	if c is RichTextLabel:
		return norm(c.get_parsed_text())
	return ""


## Every text that can be read now: [{text, control}].
func texts_shown() -> Array:
	var out := []
	for c in controls("Control"):
		if text_of(c) != "":
			out.append({"text": text_of(c), "control": c})
	return out


func words() -> Array:
	return texts_shown().map(func(t): return t["text"])


func reads(wanted: String) -> bool:
	return words().any(func(t): return t.contains(norm(wanted)))


## Moves the game until the text is on the screen.
func see(wanted: String, what: String, seconds := 1.0) -> bool:
	for i in ceili(seconds / 0.05):
		if reads(wanted):
			return true
		await step(0.05)
	return expect(false, "%s: \"%s\" is not on the screen; it shows %s" % [what, norm(wanted), words()])


## The picture a control shows itself: a TextureRect's texture or a button's icon.
func own_picture(c: Control) -> Texture2D:
	if c is TextureRect:
		return c.texture
	if c is Button:
		return c.icon
	if c is TextureButton:
		return c.texture_normal
	return null


func picture_of(c: Control) -> Texture2D:
	if own_picture(c) != null:
		return own_picture(c)
	for k in c.find_children("*", "Control", true, false):
		if k.is_visible_in_tree() and own_picture(k) != null:
			return own_picture(k)
	return null


func shows_picture(c: Control, path: String) -> bool:
	var t := picture_of(c)
	return t != null and t.resource_path == path


## Controls that show this picture themselves.
func pictures(path := "") -> Array:
	return controls("Control").filter(func(c): return own_picture(c) != null and (path == "" or own_picture(c).resource_path == path))


## The name of a button: its text, the text on a label inside it, or else what it says under the mouse.
func name_of(b: BaseButton) -> String:
	if text_of(b) != "":
		return text_of(b)
	for l in b.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and norm(l.text) != "":
			return norm(l.text)
	return norm(b.tooltip_text)


func buttons() -> Array:
	return controls("BaseButton")


func buttons_named(name: String) -> Array:
	return buttons().filter(func(b): return name_of(b) == norm(name) and not b.disabled)


func named(key: String) -> Array:
	return buttons_named(core.text(key))


## Vertical distance between two controls in pixels; 0 when they are beside each other.
func apart(a: Control, b: Control) -> float:
	var p := a.get_global_rect()
	var q := b.get_global_rect()
	return maxf(0.0, maxf(q.position.y - p.end.y, p.position.y - q.end.y))


# ---------------------------------------------------------------- what the player does

func send(e: InputEvent) -> void:
	tree().root.push_input(e)


func mouse_to(at: Vector2, relative := Vector2.ZERO) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = relative
	send(m)


## How long a person holds the button down in a click (FR-037). The game goes on meanwhile, so press and release never come in
## the same frame.
const HOLD := 0.13


## A left click in the middle of a control. A control further down a scroll area is scrolled to first.
func click(c: Control, seconds := HOLD) -> void:
	await scroll_to(c)
	var at := c.get_global_rect().get_center()
	await hold_mouse(at, at, seconds)
	await step(0.02)
	await step(0.02)


func mouse_button(at: Vector2, down: bool) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	b.position = at
	b.global_position = at
	b.pressed = down
	send(b)


## Presses the left button at one place, holds it while the game goes on, and lets it go at the same or another place. A second
## takes 8 longer frames, a short click frames of 1/60 s. With 0 seconds both come in one frame.
func hold_mouse(from: Vector2, to: Vector2, seconds: float) -> void:
	mouse_to(from)
	mouse_button(from, true)
	var frames := clampi(ceili(seconds * 60.0), 0, 8)
	for i in frames:
		if to != from:
			var m := InputEventMouseMotion.new()
			m.button_mask = MOUSE_BUTTON_MASK_LEFT
			m.position = from.lerp(to, (i + 1.0) / frames)
			m.global_position = m.position
			m.relative = (to - from) / frames
			send(m)
		await step(seconds / frames)
	mouse_button(to, false)


func scroll_to(c: Control) -> void:
	var p := c.get_parent()
	while p != null and not (p is ScrollContainer):
		p = p.get_parent()
	if p != null and not in_view(c):
		p.ensure_control_visible(c)
		await tree().process_frame
		await tree().process_frame


## Clicks the button with this name; it may be further down a scroll area.
func press_button(name: String, what: String) -> bool:
	var all := ui.find_children("*", "BaseButton", true, false).filter(func(b):
		return b.is_visible_in_tree() and not b.is_queued_for_deletion() and not b.disabled and name_of(b) == norm(name))
	if not expect(not all.is_empty(), "%s: there is no button \"%s\"; the buttons are %s" % [what, norm(name), buttons().map(name_of)]):
		return false
	await click(all[0])
	return true


func press_key(code: Key, unicode := 0) -> void:
	for down in [true, false]:
		key(code, down, unicode)
	await step(0.02)


func key(code: Key, down: bool, unicode := 0) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.unicode = unicode
	e.pressed = down
	send(e)


func pad(button: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	send(e)


## Clicks a text field and writes in it, in place of what is there.
func write_in(field: LineEdit, s: String) -> void:
	await click(field)
	field.select_all()
	if s == "":
		await press_key(KEY_BACKSPACE)
	for i in s.length():
		await press_key(KEY_NONE, s.unicode_at(i))


## The only text field on the screen.
func field(what: String) -> LineEdit:
	var all := controls("LineEdit")
	return all[0] if expect(all.size() == 1, "%s: one text field expected, found %d" % [what, all.size()]) else null


# ---------------------------------------------------------------- what is heard

## Text keys heard while the game goes on for some seconds, in order.
func heard(seconds: float, until := Callable()) -> Array:
	var out := []
	for i in ceili(seconds / 0.05):
		for k in core.speaking():
			if not out.has(k):
				out.append(k)
		if until.is_valid() and until.call(out):
			break
		await step(0.05)
	return out


func hush() -> void:
	for i in 400:
		if core.speaking().is_empty():
			return
		await step(0.2)


## Everything heard in order, also a line that comes back later; ends after `quiet` seconds of silence.
func listen(seconds: float, quiet := 1.0) -> Array:
	var out := []
	var last := ""
	var still := 0.0
	for i in ceili(seconds / 0.05):
		var now: String = core.speaking()[0] if not core.speaking().is_empty() else ""
		if now != "" and now != last:
			out.append(now)
		still = 0.0 if now != "" else still + 0.05
		last = now
		if still >= quiet:
			break
		await step(0.05)
	return out


# ---------------------------------------------------------------- the gate and the ride

const PRAISE := ["praise.1", "praise.2", "praise.3", "praise.4", "praise.5", "praise.6", "praise.7", "praise.8"]


func _at_gate(what: String) -> Dictionary:
	if core.location() != "paddock" and not await with_horse_at("paddock"):
		return {}
	core.lead_horse_to("arena")
	await steps(0.1, 0.05)
	return core.current_task() if expect_eq(core.screen(), "gate", what) else {}


## What stands on an answer button without a picture.
func answer_text(v) -> String:
	return "%d:%02d" % [v["h"], v["m"]] if v is Dictionary else str(v)


func _answer_button(task: Dictionary, index: int) -> Control:
	var b := []
	if index < task["choice_pictures"].size():
		b = buttons().filter(func(x): return shows_picture(x, task["choice_pictures"][index]))
	else:
		b = buttons_named(answer_text(task["choices"][index]))
	return b[0] if expect(not b.is_empty(), "the answer %s has no button" % [task["choices"][index]]) else null


func _is_red(c: Color) -> bool:
	return c.a > 0.3 and c.r > 0.45 and c.g < 0.55 * c.r and c.b < 0.55 * c.r


## Texts and buttons drawn in red (pictures of apples may be red).
func _red() -> Array:
	return texts_shown().filter(func(t):
		var c: Control = t["control"]
		var box: StyleBox = c.get_theme_stylebox("normal")
		return _is_red(c.get_theme_color("font_color") * c.modulate) or box is StyleBoxFlat and (_is_red(box.bg_color * c.modulate) or _is_red(box.border_color) and box.border_width_left > 0))


func not_red(what: String) -> void:
	var red := _red()
	expect(red.is_empty(), "%s: this is red: %s" % [what, red.map(func(t): return t["text"])])


## Pictures that belong to the task: not a button's.
func _task_pictures() -> Array:
	return pictures().filter(func(c): return not (c is BaseButton) and not (c.get_parent() is BaseButton) and c.size.x >= 40.0 and c.size.y >= 40.0)


## The picture that belongs to a skip button: in the smallest box around both.
func _picture_with(b: Control) -> bool:
	var p := b.get_parent()
	while p is Control:
		if p == ui.menu_panel() or p.get_global_rect().size.x >= SCREEN.x * 0.95 and p.get_global_rect().size.y >= SCREEN.y * 0.95:
			return false
		for c in p.find_children("*", "Control", true, false):
			if shown(c) and c != b and own_picture(c) != null and c.size.x >= 64.0 and c.size.y >= 64.0:
				return true
		p = p.get_parent()
	return false


## Rides the started Ponirada or Niidurada to its end with the screen running; the first `early` obstacles are jumped
## too early, which is one fault each.
func _finish(early: int, watch := Callable()) -> bool:
	var jumped := -1
	var w: float = core.jump_window(core.profile()["age_group"])
	for i in 6000:
		var st: Dictionary = core.ride_state()
		if not st["on_course"]:
			await step(0.02)
			return true
		steer(st)
		var at: int = st["obstacles_cleared"]
		if jumped != at and float(st["takeoff_in"]) <= (w * 1.4 if at < early else 0.0):
			core.ride_input("jump")
			jumped = at
			if watch.is_valid():
				await watch.call(at)
		if i % 25 == 0:
			await step(0.04)
		else:
			tick(0.04)
	fail("the ride did not end")
	return false
