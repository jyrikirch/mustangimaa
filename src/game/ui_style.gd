extends RefCounted
## The airy look of the menus (FR-036): white cards with soft shadows, round buttons in four kinds, one main colour. The values are
## those of the approved sample (.factory/requirements/naidis/liides.html, class "a"). Everything is in one Theme; a control
## chooses its kind with theme_type_variation: "" (grey), "Chip", "Card", "Main", or one of PASTEL.
##
## Contrast (WCAG): INK on the card over black 11.6:1, SUB 6.1:1, white on MAIN 5.3:1, INK on the darkest pastel 9:1; RING on the
## card 5.0:1.

const INK := Color("22313f")
const SUB := Color("4a5b6b")
const GREY := Color("eef3f7")
const MAIN := Color("0b7a6f")
const WELL := Color("f3f7fa")
const LINE := Color("e3eaf0")
const EDGE := Color("71869a")          # around things as pale as the card: 3.8:1
const RING := Color("2563d9")
const TRACK := Color("e6ecf1")
const CARD := Color(1, 1, 1, 0.94)
const SHADOW := Color(0.08, 0.16, 0.24, 0.20)

## The tones of the action buttons (FR-036 AC-3): one action, one tone.
const PASTEL := {"Sand": Color("fbe7d6"), "Rose": Color("fde3ec"), "Green": Color("e2f3da"), "Blue": Color("ddf0fe"),
	"Yellow": Color("fff1cf"), "Lilac": Color("ece5fe")}
## The bars (FR-036 AC-6): fill, and its darker edge, which shows where the bar ends (3:1 with TRACK).
const BARS := {"food": [Color("f2b632"), Color("a97400")], "water": [Color("3ba7f0"), Color("1b78bd")],
	"energy": [Color("ff9f1c"), Color("b86200")], "clean": [Color("c77b3b"), Color("8a4b1b")],
	"mood": [Color("f2557a"), Color("c22a52")]}

const RING_WIDTH := 4
const RING_GAP := 3                    # between a button and its ring, so the ring stands apart from the mark of a choice
const RING_ROOM := RING_WIDTH + RING_GAP + 1
const PANEL_RADIUS := 36


static func box(color: Color, radius: int, margin := 0.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	b.corner_detail = 12
	b.set_content_margin_all(margin)
	return b


static func shadow(b: StyleBoxFlat, size: int, down: float, color := SHADOW) -> StyleBoxFlat:
	b.shadow_size = size
	b.shadow_offset = Vector2(0, down)
	b.shadow_color = color
	return b


static func frame(b: StyleBoxFlat, width: int, color: Color) -> StyleBoxFlat:
	b.set_border_width_all(width)
	b.border_color = color
	return b


## The white card of a panel.
static func card(margin: float) -> StyleBoxFlat:
	return shadow(box(CARD, PANEL_RADIUS, margin), 30, 12)


## A pale field on a card: things that belong together.
static func well(margin := 20.0) -> StyleBoxFlat:
	return box(WELL, 26, margin)


static func bar_fill(bar: String) -> StyleBoxFlat:
	return frame(box(BARS[bar][0], 9), 2, BARS[bar][1])


## small: for the side panel, which has little room.
static func theme(font: Font, small: bool) -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 26 if small else 30
	t.set_stylebox("panel", "PanelContainer", card(18.0 if small else 36.0))
	_buttons(t, small)
	_texts(t, small)
	_fields(t)
	_sliders(t)
	t.set_stylebox("background", "ProgressBar", box(TRACK, 9))
	return t


static func _buttons(t: Theme, small: bool) -> void:
	var margin := 8.0 if small else 14.0
	# kind: [plain, under the mouse, pressed or chosen, its text, text when pressed or chosen]
	var kinds := {"Button": [GREY, Color("dfe8f0"), Color("cfdce7"), INK, INK], "Chip": [GREY, Color("dfe8f0"), MAIN, INK, Color.WHITE],
		"Main": [MAIN, Color("096a60"), Color("07564e"), Color.WHITE, Color.WHITE],
		"Card": [Color.WHITE, Color("f4f9fb"), Color.WHITE, INK, INK]}
	for tone in PASTEL:
		kinds[tone] = [PASTEL[tone], PASTEL[tone].darkened(0.05), PASTEL[tone].darkened(0.11), INK, INK]
	for kind: String in kinds:
		var k: Array = kinds[kind]
		if kind != "Button":
			t.set_type_variation(kind, "Button")
		var radius := 24 if small else 26
		var colors := {"normal": k[0], "hover": k[1], "pressed": k[2], "hover_pressed": Color("096a60") if kind == "Chip" else k[2], "disabled": k[0]}
		for state in colors:
			var b := box(colors[state], radius, margin)
			if kind == "Card":
				# A chosen card has a thick frame in the main colour; that is seen in a grey picture too.
				frame(b, 6 if state in ["pressed", "hover_pressed"] else 2, MAIN if state in ["pressed", "hover_pressed"] else LINE)
				shadow(b, 12, 5, Color(SHADOW, 0.14))
			elif kind == "Main":
				shadow(b, 14, 6, Color(MAIN, 0.30))
			t.set_stylebox(state, kind, b)
		var ring := frame(box(Color.TRANSPARENT, radius + RING_WIDTH + RING_GAP), RING_WIDTH, RING)
		ring.draw_center = false
		ring.set_expand_margin_all(RING_WIDTH + RING_GAP)
		t.set_stylebox("focus", kind, ring)
		for c in ["font_color", "font_hover_color", "font_focus_color", "font_disabled_color"]:
			t.set_color(c, kind, k[3])
		for c in ["font_pressed_color", "font_hover_pressed_color"]:
			t.set_color(c, kind, k[4])


static func _texts(t: Theme, small: bool) -> void:
	t.set_color("font_color", "Label", INK)
	t.set_type_variation("Title", "Label")
	t.set_font_size("font_size", "Title", 34 if small else 46)
	t.set_color("font_color", "Title", INK)
	t.set_type_variation("Sub", "Label")
	t.set_font_size("font_size", "Sub", 26 if small else 28)
	t.set_color("font_color", "Sub", SUB)
	t.set_type_variation("Note", "Label")
	t.set_font_size("font_size", "Note", 24)
	t.set_color("font_color", "Note", SUB)


## The name of a button that shows only a picture. It lies on cards and buttons that are white too, so it has an edge.
static func name_tag() -> StyleBoxFlat:
	var b := shadow(frame(box(Color.WHITE, 16, 6.0), 2, EDGE), 10, 4)
	b.content_margin_left = 18.0
	b.content_margin_right = 18.0
	return b


static func _fields(t: Theme) -> void:
	for state in ["normal", "focus"]:
		var e := box(Color.WHITE, 22, 14.0)
		e.content_margin_left = 24.0
		e.content_margin_right = 24.0
		t.set_stylebox(state, "LineEdit", frame(e, 3 if state == "normal" else 5, EDGE if state == "normal" else RING))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_constant("caret_width", "LineEdit", 3)
	t.set_color("font_placeholder_color", "LineEdit", SUB)
	t.set_color("selection_color", "LineEdit", Color(RING, 0.25))
	t.set_color("font_selected_color", "LineEdit", INK)
	t.set_font_size("font_size", "LineEdit", 32)


static func _sliders(t: Theme) -> void:
	for part in {"slider": TRACK, "grabber_area": MAIN, "grabber_area_highlight": MAIN}:
		var b := box(TRACK if part == "slider" else MAIN, 7)
		b.content_margin_top = 7.0
		b.content_margin_bottom = 7.0
		t.set_stylebox(part, "HSlider", b)
	t.set_icon("grabber", "HSlider", _knob(EDGE, 3))
	t.set_icon("grabber_highlight", "HSlider", _knob(RING, 6))
	for part in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(part, "VScrollBar", box(TRACK if part.begins_with("scroll") else Color("a9bac9"), 5, 5.0))


static func _knob(edge: Color, width: int) -> Texture2D:
	var img := Image.new()
	img.load_svg_from_string("<svg width=\"44\" height=\"44\"><circle cx=\"22\" cy=\"22\" r=\"17\" fill=\"#ffffff\" stroke=\"#%s\" stroke-width=\"%d\"/></svg>" % [edge.to_html(false), width])
	return ImageTexture.create_from_image(img)
