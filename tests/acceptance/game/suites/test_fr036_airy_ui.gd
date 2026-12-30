extends "res://tests/acceptance/game/suites/test_ui_everywhere.gd"
## FR-036: the interface has the look of the approved sample on every screen. The tests read the style boxes, colours and fonts the
## controls are really drawn with. Going through all screens is slow, so it is done once, with every letter case; what is found is
## kept by criterion and each test reports its own part.

const Look = preload("res://tests/acceptance/game/look.gd")
const STATES := {"normal": "font_color", "hover": "font_hover_color", "pressed": "font_pressed_color", "hover_pressed": "font_hover_pressed_color"}
const ACTIONS := ["care.brush", "care.comb", "care.hooves", "care.water", "stall.feed", "stall.treats"]
const HELPERS := ["parent.title", "pause.title", "common.speaker", "common.back"]
const PASSES := [["lower", "5-6"], ["upper", "7-9"], ["cursive", "5-6"]]
const SCREENS := ["start", "new player", "naming", "stall", "stall.feed", "stall.treats", "cabinet", "brushing", "gate", "mounted", "riding", "result",
	"pause in a ride", "controls", "parent gate", "settings", "graphics", "deleting", "reminder"]
## The handwriting font of iteration 8, which stays.
const HANDWRITING := "5e7c6fa9d1fb3cdd388c0968e1ca2df1f600703d37bd658582fc8b86c4c4763b"

static var _found := {}
static var _seen := {}          # screen -> true
static var _began := false
static var _ended := false

var _letters := "lower"


func define() -> void:
	test("FR-036 / AC-1 on every screen: every panel is a white card with round corners, a soft shadow and no dark frame", "t_panels")
	test("FR-036 / AC-2 on every screen: buttons are round, have no dark frame and one of the four backgrounds, and at most one is the main action", "t_buttons")
	test("FR-036 / AC-3 on screen: brush, comb, hooves, water, food and treats each have a pastel tone of their own, always the same", "t_action_colours")
	test("FR-036 / AC-4 on every screen: what is chosen has the main colour, differs in grey too, and the focus ring stands apart from it", "t_chosen")
	test("FR-036 / AC-5: no picture file of the interface has a nearly black outline, and each is clear on white (a white one on the main colour)", "t_picture_files", false)
	test("FR-036 / AC-5 on every screen: every picture is clear on the button or card behind it", "t_pictures_shown")
	test("FR-036 / AC-6 on screen: each of the five bars has the colour of the sample, a pale track all along and a clear end, on the farm and in the saddle", "t_bars")
	test("FR-036 / AC-7: the print font is Nunito, weight 700 or more, with every character of the game; the handwriting font is the same as before", "t_font")
	test("FR-036 / AC-7 on every screen: with capitals and small letters every text is in the print font", "t_font_everywhere")
	test("FR-036 / AC-8 on every screen, in every letter case and state of a button: contrast 4.5:1, letters of 24 pixels, buttons of 48 × 48, a clear focus ring, nothing of the old look", "t_states")


# ---------------------------------------------------------------- the way through all screens

func _note(ac: String, key: String, text: String) -> void:
	if not _found.has(ac):
		_found[ac] = {}
	if not _found[ac].has(key):
		_found[ac][key] = text


func _survey() -> void:
	if _began:
		return
	_began = true
	for p in PASSES:
		_letters = p[0]
		await _everywhere(p[1], {"letter_case": p[0]}, _look_at)
	_letters = "lower"
	await _explanation()
	await _choices_taken()
	_ended = true


## Reports what the way through the screens found for one criterion.
func _report(ac: String):
	await _survey()
	expect(_ended, "the way through all screens was broken off; see the first test of FR-036")
	var missed := SCREENS.filter(func(s): return not _seen.has(s))
	expect(missed.is_empty(), "these screens were not looked at: %s" % [missed])
	var all: Dictionary = _found.get(ac, {})
	var lines := all.keys().slice(0, 40).map(func(k): return "%s: %s" % [k, all[k]])
	expect(all.is_empty(), "%d problems: %s" % [all.size(), "; ".join(PackedStringArray(lines))])
	return done()


func _there(c: Control) -> bool:
	return c.is_visible_in_tree() and not c.is_queued_for_deletion() and opacity(c) > 0.3


func _all(type: String) -> Array:
	return ui.find_children("*", type, true, false).filter(_there)


func _look_at(where: String) -> void:
	_seen[where] = true
	_panels(where)
	_buttons(where)
	_chosen(where)
	_pictures(where)
	_texts_font(where)
	_states(where)
	if where in ["stall", "arena", "mounted", "riding", "result"]:
		_bars(where)
	if where in ["stall", "stall.feed", "stall.treats", "cabinet", "arena"]:
		var width: float = ui.menu_panel().get_global_rect().size.x
		if width > SCREEN.x / 4.0 + 0.5:
			_note("AC-8", "%s, %s" % [where, _letters], "the menu panel is %d pixels wide, a quarter of the screen is 480" % width)


## The first explanation of something new is a card too.
func _explanation() -> void:
	var id := await guest("Anu", {}, "5-6")
	core.begin_care("brush")
	await steps(0.2, 0.05)
	if expect(named("common.next").size() == 1, "the first explanation of care is not on the screen"):
		_look_at("explanation")
	core.skip_explanation()
	core.travel_to("stall")
	await remove_guest(id)


## The new-player form, the settings and naming a horse with every question answered.
func _choices_taken() -> void:
	var id := await guest("Anu", {}, "5-6", false)
	for coat in core.coat_colors().slice(2, 4):
		await press_button(core.text(coat["name_key"]), "naming")
		_exactly("naming", [core.text(coat["name_key"])])
	_look_at("naming, a colour chosen")
	name_horses(core)
	open_settings(core)
	await step(0.05)
	var s: Dictionary = core.settings()
	var on := func(v) -> String: return core.text("settings.on" if v else "settings.off")
	_exactly("settings", [core.text("age." + s["age_group"]), core.text("case." + s["letter_case"]), on.call(s["read_aloud"]), on.call(false),
		core.text("gq." + s["graphics_quality"]), on.call(s["fullscreen"])])
	if _offers("open_graphics") and core.open_graphics():
		await step(0.05)
		_exactly("graphics", [core.text("gq.medium"), "85 % · 1632 × 918", core.text("shadows.medium"), core.text("smoothing.4"), core.text("grass.medium"), on.call(true)])
		core.close_graphics()
	core.close_settings()
	core.pause()
	core.pause_select("switch_player")
	core.begin_new_profile()
	await steps(0.1, 0.05)
	await press_button(core.text("create.boy"), "new player")
	var face := buttons().filter(func(b): return shows_picture(b, ICONS + "faces/boy_face4.svg"))
	if expect(face.size() == 1, "no button with a boy's face"):
		await click(face[0])
	await press_button(core.text("age.5-6"), "new player")
	await press_button(core.text("case.upper"), "new player")
	_exactly("new player", [core.text("create.boy"), "face", core.text("age.5-6"), core.text("case.upper"), on.call(true)])
	_look_at("new player, all chosen")
	close_game()      # the half-made player has no way back


## The buttons shown as chosen are just these.
func _exactly(where: String, wanted: Array) -> void:
	var names := _all("BaseButton").filter(func(b): return b.toggle_mode and b.button_pressed).map(func(b):
		var t := picture_of(b)
		return "face" if t != null and t.resource_path.begins_with(ICONS + "faces/") else name_of(b))
	wanted = wanted.map(norm)
	wanted.sort()
	names.sort()
	if names != wanted:
		_note("AC-4", "%s, chosen %s" % [where, wanted], "shown as chosen are %s" % [names])


# ---------------------------------------------------------------- AC-1 panels

func _panels(where: String) -> void:
	var all := _all("Control").filter(func(c): return c is PanelContainer or c is Panel)
	if not ui.menu_panel() in all:
		_note("AC-1", where, "there is no panel")
	for p in all:
		var box: StyleBox = p.get_theme_stylebox("panel")
		var outer := true
		var n: Node = p.get_parent()
		while n is Control:
			outer = outer and not n in all
			n = n.get_parent()
		var who := where if outer else where + ", box in the panel"
		if not box is StyleBoxFlat:
			if outer:
				_note("AC-1", who, "the panel has no StyleBoxFlat")
			continue
		if Look.near(Color(box.bg_color, 1.0), Look.OLD_BEIGE) or Look.near(Look.on_card(box.bg_color), Look.OLD_BEIGE):
			_note("AC-8", who, "the old beige panel")
		if not outer:
			continue
		var bad := []
		var solid: float = box.bg_color.a * opacity(p)
		if not Look.near(Color(box.bg_color, 1.0), Look.WHITE):
			bad.append("colour #%s, not white" % box.bg_color.to_html(false))
		if solid < 0.895:
			bad.append("only %d %% opaque" % roundi(100.0 * solid))
		if Look.corners(box).min() < 28 or Look.corners(box).max() > 40:
			bad.append("corners %s, 28-40 pixels wanted" % [Look.corners(box)])
		if not Look.soft_shadow(box, 16):
			bad.append("shadow of %d pixels with strength %.2f, at least 16 and at most 0.35 wanted" % [box.shadow_size, box.shadow_color.a])
		if Look.dark_frame(box):
			bad.append("a dark frame #%s" % box.border_color.to_html(false))
		if not bad.is_empty():
			_note("AC-1", who, ", ".join(PackedStringArray(bad)))


func t_panels():
	return await _report("AC-1")


# ---------------------------------------------------------------- AC-2 buttons

func _taken(b: BaseButton) -> bool:
	return b.toggle_mode and b.button_pressed


## What is said on a button in a state: [colour, ...].
func _inks(b: BaseButton, state: String) -> Array:
	var out := []
	if text_of(b) != "":
		out.append(b.get_theme_color(STATES[state]))
	for l in b.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and text_of(l) != "":
			out.append(l.get_theme_color("font_color"))
	return out


## The backgrounds a button may have, by its name, picture and place.
func _allowed(b: BaseButton, where: String, names: Dictionary) -> Array:
	var name := name_of(b)
	if names.get(name, "") == "helper":
		return ["grey"]
	if names.get(name, "") == "action":
		return ["pastel"]
	if name == norm(core.text("create.start")) and where.begins_with("new player") or name == norm(core.text("pause.continue")) and where.begins_with("pause"):
		return ["main"]
	var picture := picture_of(b)
	if where == "gate" and range(core.current_task()["choices"].size()).any(func(i): return _is_answer(b, i)):
		return ["card"]
	if b.toggle_mode:
		if picture == null:
			return ["grey"]
		return ["card"] if picture.resource_path.begins_with(ICONS + "faces/") else ["grey", "card"]
	return ["grey", "card", "pastel", "main"]


func _is_answer(b: BaseButton, i: int) -> bool:
	var t: Dictionary = core.current_task()
	return shows_picture(b, t["choice_pictures"][i]) if i < t["choice_pictures"].size() else name_of(b) == norm(answer_text(t["choices"][i]))


func _buttons(where: String) -> void:
	var names := {}
	for k in HELPERS:
		names[norm(core.text(k))] = "helper"
	for k in ACTIONS:
		names[norm(core.text(k))] = "action"
	var main_ones := []
	for b in _all("BaseButton"):
		var who := "%s, button \"%s\"" % [where, name_of(b)]
		var box: StyleBox = b.get_theme_stylebox("pressed" if _taken(b) else "normal") if b is Button and not b.flat else null
		if not box is StyleBoxFlat:
			_note("AC-2", who, "it has no background (StyleBoxFlat)")
			continue
		if Look.corners(box).min() < 20:
			_note("AC-2", who, "corners of %d pixels, at least 20 wanted" % Look.corners(box).min())
		if _taken(b):
			continue      # AC-4
		if Look.dark_frame(box):
			_note("AC-2", who + ", frame", "a dark frame #%s" % box.border_color.to_html(false))
		var kinds := Look.kinds(box)
		var allowed := _allowed(b, where, names)
		if not kinds.any(func(k): return allowed.has(k)):
			_note("AC-2", who + ", background", "#%s with shadow %d is %s, wanted is %s" % [box.bg_color.to_html(false), box.shadow_size, kinds, allowed])
		for ink in _inks(b, "normal"):
			if kinds.has("main") and not Look.near(ink, Look.WHITE) or not kinds.has("main") and allowed == ["pastel"] and not Look.near(ink, Look.INK):
				_note("AC-2", who + ", text", "letters #%s" % ink.to_html(false))
		if kinds.has("main"):
			main_ones.append(name_of(b))
	if main_ones.size() > 1:
		_note("AC-2", where, "more than one main action: %s" % [main_ones])


func t_buttons():
	return await _report("AC-2")


# ---------------------------------------------------------------- AC-3 the colours of the actions

func t_action_colours():
	var first := {}
	for age in ["5-6", "7-9"]:
		var id := await guest("Anu", {"letter_case": "lower" if age == "5-6" else "upper"}, age)
		for moment in ["first", "the other horse", "after brushing", "back from the paddock"]:
			match moment:
				"the other horse":
					await press_button(core.text("stall.switch_horse"), "stall")
				"after brushing":
					finish_care(core, "brush")
					await steps(0.3, 0.05)
				"back from the paddock":
					if not await with_horse_at("paddock") or not await with_horse_at("stall"):
						return done()
			for k in ACTIONS:
				var b := named(k)
				if not expect(b.size() == 1 and b[0].get_theme_stylebox("normal") is StyleBoxFlat, "%s, ages %s: no button \"%s\"" % [moment, age, core.text(k)]):
					return done()
				var c := Look.on_card(b[0].get_theme_stylebox("normal").bg_color)
				if not first.has(k):
					first[k] = c
					expect(Look.lightness(c) >= 0.85 and Look.tint(c) >= 5.0, "%s: #%s is no pale pastel tone (lightness %d %%, at least 85; tint %.0f, at least 5)" % [core.text(k), c.to_html(false), roundi(100.0 * Look.lightness(c)), Look.tint(c)])
				expect(Look.near(c, first[k], 1.0), "%s, ages %s: \"%s\" is #%s, before it was #%s" % [moment, age, core.text(k), c.to_html(false), first[k].to_html(false)])
		await remove_guest(id)
	for i in ACTIONS.size():
		for j in i:
			var d := Body.delta_e(first[ACTIONS[i]], first[ACTIONS[j]])
			expect(d >= 5.0, "\"%s\" and \"%s\" have nearly the same colour (difference %.1f, at least 5)" % [core.text(ACTIONS[i]), core.text(ACTIONS[j]), d])
	return done()


# ---------------------------------------------------------------- AC-4 what is chosen

func _chosen(where: String) -> void:
	for b in _all("BaseButton").filter(_taken):
		var who := "%s, \"%s\" chosen" % [where, name_of(b)]
		var box: StyleBox = b.get_theme_stylebox("pressed")
		if not box is StyleBoxFlat:
			_note("AC-4", who, "it has no background (StyleBoxFlat)")
			continue
		var framed := Look.thinnest(box) >= 4 and Look.near(Look.on_card(box.border_color), Look.MAIN)
		var filled: bool = Look.near(Look.on_card(box.bg_color), Look.MAIN) and _inks(b, "pressed").all(func(i): return Look.near(i, Look.WHITE))
		if not framed and not filled:
			_note("AC-4", who, "neither a frame of 4 pixels nor a background in the main colour with white text (#%s, frame of %d pixels #%s)" % [box.bg_color.to_html(false), Look.thinnest(box), box.border_color.to_html(false)])
		for other in b.get_parent().get_children():
			if other is BaseButton and other != b and other.toggle_mode and not other.button_pressed and _there(other):
				for pair in [["pressed", "normal"], ["hover_pressed", "hover"]]:
					var on: StyleBox = b.get_theme_stylebox(pair[0])
					var off: StyleBox = other.get_theme_stylebox(pair[1])
					if on is StyleBoxFlat and off is StyleBoxFlat and Look.thinnest(on) - Look.thickest(off) < 3 and Body.contrast(Look.on_card(on.bg_color), Look.on_card(off.bg_color)) < 3.0:
						_note("AC-4", who + ", in grey", "in a picture without colour it looks like \"%s\" (%s)" % [name_of(other), pair[0]])
		var ring: StyleBox = b.get_theme_stylebox("focus")
		if b.focus_mode == Control.FOCUS_NONE or not ring is StyleBoxFlat:
			continue      # AC-8
		# The mark: the frame, or the whole button. The ring stands apart with 2 pixels between them, or with contrast 3:1 and the mark still 4 pixels wide.
		var out_by := mini(mini(int(ring.expand_margin_left), int(ring.expand_margin_right)), mini(int(ring.expand_margin_top), int(ring.expand_margin_bottom)))
		var grown := maxi(maxi(int(box.expand_margin_left), int(box.expand_margin_right)), maxi(int(box.expand_margin_top), int(box.expand_margin_bottom)))
		var gap := out_by - Look.thickest(ring) - grown
		var left := Look.thinnest(box) + mini(0, gap) if not filled else 4
		if not (gap >= 2 or left >= 4 and Body.contrast(Look.on_card(ring.border_color), Look.MAIN) >= 3.0):
			_note("AC-4", who + ", with focus", "the ring #%s melts into the mark: %d pixels between them, contrast %.1f" % [ring.border_color.to_html(false), gap, Body.contrast(Look.on_card(ring.border_color), Look.MAIN)])


func t_chosen():
	return await _report("AC-4")


# ---------------------------------------------------------------- AC-5 pictures

func _pictures(where: String) -> void:
	for c in _all("Control"):
		var t := own_picture(c)
		if t == null:
			continue
		var back = Look.behind(c)
		if back == null:
			continue      # over the 3D view
		var fault := Look.picture_fault(t, back)
		if fault != "":
			_note("AC-5", "%s on #%s" % [t.resource_path.trim_prefix(ICONS) if t.resource_path != "" else where + ", drawn picture", back.to_html(false)], fault)


func t_pictures_shown():
	return await _report("AC-5")


## Every shape of an SVG: [{fill, stroke, width}], with what it takes over from the groups around it.
func _shapes(path: String) -> Array:
	var out := []
	var x := XMLParser.new()
	if not expect(x.open(path) == OK, "%s cannot be read" % path):
		return out
	var around := [{}]
	while x.read() == OK:
		if x.get_node_type() == XMLParser.NODE_ELEMENT_END:
			around.pop_back()
		if x.get_node_type() != XMLParser.NODE_ELEMENT:
			continue
		var own: Dictionary = around[-1].duplicate()
		for i in x.get_attribute_count():
			own[x.get_attribute_name(i)] = x.get_attribute_value(i)
			if x.get_attribute_name(i) == "style":
				for part in x.get_attribute_value(i).split(";", false):
					own[part.get_slice(":", 0).strip_edges()] = part.get_slice(":", 1).strip_edges()
		if x.get_node_name() in ["path", "rect", "circle", "ellipse", "polygon"]:
			out.append(own)
		if not x.is_empty():
			around.append(own)
	return out


func t_picture_files():
	var files := all_files(ICONS.trim_suffix("/")).filter(func(f): return f.get_extension() in ["svg", "png", "webp", "jpg"] and f.get_file() != "app_icon.svg")
	expect(files.size() >= 80, "only %d pictures under assets/ui" % files.size())
	var bad := {}
	for f in files:
		var name: String = f.trim_prefix(ICONS)
		if f.ends_with(".svg"):
			for s in _shapes(f):
				if not (Color.html_is_valid(str(s.get("fill", ""))) and Color.html_is_valid(str(s.get("stroke", "")))) or str(s.get("stroke-width", "1")).to_float() <= 0.0:
					continue
				var fill := Color.html(s["fill"])
				var stroke := Color.html(s["stroke"])
				if stroke.v < Look.NEARLY_BLACK and fill.v >= Look.NEARLY_BLACK:
					bad[name + ", line"] = "a nearly black outline %s" % s["stroke"]
				elif fill.s >= 0.25 and Body.contrast(fill, Look.WHITE) < 3.0 and Body.contrast(stroke, Look.WHITE) >= 3.0:
					var turn := absf(wrapf(fill.h - stroke.h, -0.5, 0.5)) * 360.0
					if turn > 50.0 or stroke.s < 0.2:
						bad[name + ", tone"] = "the dark edge %s is not a darker tone of %s" % [s["stroke"], s["fill"]]
		var t: Texture2D = load(f)
		var fault := "it does not load"
		if t != null:      # a white picture is for a button in the main colour
			fault = Look.picture_fault(t, Look.MAIN if Look.only_white(t) else Look.WHITE)
		if fault != "":
			bad[name] = fault
	expect(bad.is_empty(), "%d problems: %s" % [bad.size(), bad])
	return done()


# ---------------------------------------------------------------- AC-6 bars

func _bars(where: String) -> void:
	var icons: Dictionary = core.bar_icons()
	for bar in Look.BARS:
		var who := "%s, bar %s" % [where, bar]
		var pic := pictures(icons[bar])
		var hit := controls("ProgressBar").filter(func(r): return not pic.is_empty() and apart(r, pic[0]) == 0.0)
		if hit.size() != 1:
			_note("AC-6", who, "%d ProgressBars beside its picture" % hit.size())
			continue
		var fill: StyleBox = hit[0].get_theme_stylebox("fill")
		var track: StyleBox = hit[0].get_theme_stylebox("background")
		if not (fill is StyleBoxFlat and track is StyleBoxFlat and track.draw_center):
			_note("AC-6", who, "fill and background must be StyleBoxFlat")
			continue
		var pale := Look.on_card(track.bg_color)
		if not Look.near(Color(fill.bg_color, 1.0), Look.BARS[bar]) or fill.bg_color.a < 0.95:
			_note("AC-6", who, "colour #%s, the sample has #%s" % [fill.bg_color.to_html(false), Look.BARS[bar].to_html(false)])
		if Body.delta_e(pale, Look.WHITE) < 5.0 or Look.lightness(pale) < 0.85:
			_note("AC-6", who + ", track", "the empty part #%s cannot be told from the card, or is not pale" % pale.to_html(false))
		var edge: Color = fill.border_color
		var turn := absf(wrapf(edge.h - fill.bg_color.h, -0.5, 0.5)) * 360.0
		var edged := Look.thinnest(fill) >= 2 and Body.contrast(edge, pale) >= 3.0 and edge.v >= Look.NEARLY_BLACK and turn <= 50.0
		if Body.contrast(fill.bg_color, pale) < 3.0 and not edged:
			_note("AC-6", who + ", end", "where the bar ends cannot be seen well: contrast %.1f with the track and no darker edge of its own tone (2 pixels, 3:1)" % Body.contrast(fill.bg_color, pale))


func t_bars():
	return await _report("AC-6")


# ---------------------------------------------------------------- AC-7 the font

func t_font():
	var core_ = boot(new_env())
	var path: String = core_.font_path("lower")
	expect_eq(core_.font_path("upper"), path, "the font for capitals")
	var font := load(path) as Font
	if not expect(font != null, "%s is no font" % path):
		return done()
	expect(font.get_font_name().to_lower().begins_with("nunito") and not font.get_font_name().to_lower().contains("sans"), "the print font is %s, not Nunito" % font.get_font_name())
	var bare := font.get_font_name().to_lower().begins_with("nunito")
	expect(bare and Look.stem(font) >= 127.0, "the letters are too thin: the stem of I is %.0f thousandths, Nunito 700 has 128" % Look.stem(font))
	# Only the font itself counts, not a fallback that would be drawn in another style.
	var rid: RID = font.get_rids()[0]
	var chars := {}
	for t in texts().values() + ["0123456789 +−-×:·÷=?!.,;…%€/()„“\"'<>", "abcdefghijklmnopqrsšzžtuvwõäöüxy"]:
		for s in [t, t.to_upper()]:
			for i in s.length():
				chars[s.unicode_at(i)] = true
	for c in chars.keys().filter(func(c): return c > 32 and not TextServerManager.get_primary_interface().font_has_char(rid, c)):
		fail("the print font has no \"%s\"" % String.chr(c))
	var written: String = core_.font_path("cursive")
	expect_eq(FileAccess.get_sha256(written), HANDWRITING, "the handwriting font %s (SHA-256)" % written)
	core_.request_quit()
	return done()


func _texts_font(where: String) -> void:
	if _letters == "cursive" and not where in ["start", "new player"]:
		return
	var font: String = core.font_path("lower")
	for c in _all("Control"):
		if text_of(c) == "" and not c is LineEdit:
			continue
		var used: Font = c.get_theme_font("normal_font" if c is RichTextLabel else "font")
		if used == null or used.resource_path != font:
			_note("AC-7", "%s, \"%s\"" % [where, text_of(c).left(30)], "the font is %s" % (used.resource_path.get_file() if used != null else "none"))
		elif not used.get_font_name().begins_with("Nunito"):
			_note("AC-7", where, "the font is %s, not Nunito" % used.get_font_name())


func t_font_everywhere():
	return await _report("AC-7")


# ---------------------------------------------------------------- AC-8 every state of a button

## Contrast of a text colour on a button background, with black and with white behind the see-through card.
func _on(ink: Color, box: StyleBoxFlat, card: Color) -> float:
	var worst := INF
	for far in [Color.BLACK, Color.WHITE]:
		worst = minf(worst, Body.contrast(ink, far.blend(card).blend(box.bg_color)))
	return worst


func _states(where: String) -> void:
	for b in _all("BaseButton"):
		var who := "%s, %s, button \"%s\"" % [where, _letters, name_of(b)]
		if b.size.x < 47.5 or b.size.y < 47.5:
			_note("AC-8", who, "%s pixels, at least 48 × 48 needed" % b.size)
		var card := Color.WHITE
		var n: Node = b.get_parent()
		while n is Control:
			if n is PanelContainer or n is Panel:
				var p: StyleBox = n.get_theme_stylebox("panel")
				if p is StyleBoxFlat and p.bg_color.a > 0.85:
					card = p.bg_color
					break
			n = n.get_parent()
		for state in STATES:
			var box: StyleBox = b.get_theme_stylebox(state)
			if not box is StyleBoxFlat:
				_note("AC-8", "%s, %s" % [who, state], "no background (StyleBoxFlat)")
				continue
			if Look.OLD_GREENS.any(func(g): return Look.near(Look.on_card(box.bg_color), g)):
				_note("AC-8", "button \"%s\", %s" % [name_of(b), state], "the old green")
			for ink in _inks(b, state):
				if _on(ink, box, card) < 4.5:
					_note("AC-8", "%s, %s" % [who, state], "contrast %.1f" % _on(ink, box, card))
		# With the focus the text has a colour of its own on the plain button.
		var plain: StyleBox = b.get_theme_stylebox("normal")
		if text_of(b) != "" and plain is StyleBoxFlat and _on(b.get_theme_color("font_focus_color"), plain, card) < 4.5:
			_note("AC-8", who + ", focus", "contrast %.1f" % _on(b.get_theme_color("font_focus_color"), plain, card))
		if b.focus_mode == Control.FOCUS_NONE:
			continue
		var ring: StyleBox = b.get_theme_stylebox("focus")
		if not (ring is StyleBoxFlat and Look.thinnest(ring) >= 3 and Body.contrast(Look.on_card(ring.border_color), Look.on_card(card)) >= 3.0):
			_note("AC-8", who + ", ring", "the focus is not a ring of 3 pixels with contrast 3:1 to the card")
		elif ring.expand_margin_left < ring.border_width_left and plain is StyleBoxFlat and Body.contrast(Look.on_card(ring.border_color), Look.on_card(plain.bg_color)) < 3.0:
			_note("AC-8", who + ", ring", "the focus ring lies on the button and has no contrast 3:1 with it")
	for c in _all("Control"):
		if text_of(c) != "":
			var size: int = c.get_theme_font_size("normal_font_size" if c is RichTextLabel else "font_size")
			if size < 24:
				_note("AC-8", "%s, %s, \"%s\"" % [where, _letters, text_of(c).left(30)], "letters of %d pixels" % size)
			if not c is BaseButton and not _in_button(c) and _contrast(c) < 4.5:
				_note("AC-8", "%s, \"%s\"" % [where, text_of(c).left(30)], "contrast %.1f" % _contrast(c))


func _in_button(c: Control) -> bool:
	var n: Node = c.get_parent()
	while n is Control:
		if n is BaseButton:
			return true
		n = n.get_parent()
	return false


func t_states():
	return await _report("AC-8")
