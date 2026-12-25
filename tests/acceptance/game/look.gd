extends RefCounted
## The look of the approved sample (FR-036; .factory/requirements/naidis/liides.html, class "a") and how it is measured.
## Colours are compared by CIE76: up to 5 is "the colour of the sample".

const Body = preload("res://tests/acceptance/game/body.gd")

const SAME := 5.0
const WHITE := Color("ffffff")
const INK := Color("22313f")            # dark text
const GREY := Color("eef3f7")           # helper buttons, choices not taken, side buttons
const MAIN := Color("0b7a6f")           # the one main action of a screen and what is chosen
const BARS := {"food": Color("f2b632"), "water": Color("3ba7f0"), "energy": Color("ff9f1c"), "clean": Color("c77b3b"), "mood": Color("f2557a")}
## The look of iterations 1 to 8, which must be gone.
const OLD_GREENS := [Color(0.22, 0.40, 0.18), Color(0.27, 0.46, 0.22), Color(0.16, 0.31, 0.13)]
const OLD_BEIGE := Color(0.98, 0.95, 0.88)

const NEARLY_BLACK := 0.30              # HSV value
const BLACK_EDGE := 0.4                 # so much of the outer edge may be nearly black: thin strands of black hair, not an outline
const PICTURE := 3.0                   # contrast of a picture with what is behind it
const PART := 2.0 / 3.0                 # of its outline that must have it; the rest may be a pale detail, like a leaf


static func near(a: Color, b: Color, limit := SAME) -> bool:
	return Body.delta_e(a, b) <= limit


## HSL lightness.
static func lightness(c: Color) -> float:
	return (maxf(c.r, maxf(c.g, c.b)) + minf(c.r, minf(c.g, c.b))) / 2.0


## How much colour there is (0 = grey), CIE Lab.
static func tint(c: Color) -> float:
	var lab := Body.lab(c)
	return Vector2(lab.y, lab.z).length()


## A colour as it looks on the white card.
static func on_card(c: Color) -> Color:
	return WHITE.blend(c)


static func thinnest(b: StyleBoxFlat) -> int:
	return mini(mini(b.border_width_left, b.border_width_right), mini(b.border_width_top, b.border_width_bottom))


static func thickest(b: StyleBoxFlat) -> int:
	return maxi(maxi(b.border_width_left, b.border_width_right), maxi(b.border_width_top, b.border_width_bottom))


static func corners(b: StyleBoxFlat) -> Array:
	return [b.corner_radius_top_left, b.corner_radius_top_right, b.corner_radius_bottom_left, b.corner_radius_bottom_right]


## A frame that is clearly darker than the white card (contrast 3:1 or more).
static func dark_frame(b: StyleBoxFlat) -> bool:
	return thickest(b) > 0 and Body.contrast(on_card(b.border_color), WHITE) >= 3.0


static func soft_shadow(b: StyleBoxFlat, least: int) -> bool:
	return b.shadow_size >= least and b.shadow_color.a >= 0.04 and b.shadow_color.a <= 0.35 and b.shadow_color.v < 0.6


## Which of the four backgrounds of FR-036 AC-2 a button has: grey, card, pastel, main. A pale one can count as two.
static func kinds(b: StyleBox) -> Array:
	var out := []
	if not (b is StyleBoxFlat and b.draw_center):
		return out
	var c := on_card(b.bg_color)
	if near(c, GREY):
		out.append("grey")
	if near(c, WHITE) and soft_shadow(b, 4):
		out.append("card")
	if lightness(c) >= 0.85 and tint(c) >= 5.0:
		out.append("pastel")
	if near(c, MAIN):
		out.append("main")
	return out


## What is behind a control: the nearest button or panel with a colour, as it looks on the card. Null over the 3D view.
static func behind(c: Control, itself := true):
	var n: Node = c if itself else c.get_parent()
	while n is Control:
		var box: StyleBox = null
		if n is BaseButton:
			box = n.get_theme_stylebox("pressed" if n.button_pressed else "normal")
		elif n is PanelContainer or n is Panel:
			box = n.get_theme_stylebox("panel")
		if box is StyleBoxFlat and box.draw_center and box.bg_color.a >= 0.5:
			return on_card(box.bg_color)
		n = n.get_parent()
	return null


# ---------------------------------------------------------------- pictures

const WAYS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

static var _known := {}


## What is wrong with a picture on a background, or "" (FR-036 AC-5).
static func picture_fault(t: Texture2D, back: Color) -> String:
	var key := "%s %s" % [t.resource_path if t.resource_path != "" else str(t.get_instance_id()), back.to_html()]
	if not _known.has(key) or t.resource_path == "":
		var img := t.get_image()
		_known[key] = "it has no pixels" if img == null or img.is_empty() else image_fault(img, back)
	return _known[key]


## A picture that is only white: made for a button in the main colour.
static func only_white(t: Texture2D) -> bool:
	var img := t.get_image()
	if img.is_compressed():
		img.decompress()
	var all := 0
	var white := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if c.a > 0.8:
				all += 1
				white += int(near(Color(c, 1.0), WHITE))
	return all > 0 and white >= 0.9 * all


static func image_fault(picture: Image, back: Color) -> String:
	var img: Image = picture.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var most := maxi(img.get_width(), img.get_height())
	if most > 160:
		var small := Vector2(img.get_size()) * 128.0 / most
		img.resize(maxi(8, roundi(small.x)), maxi(8, roundi(small.y)), Image.INTERPOLATE_LANCZOS)
	var black := black_outline(img)
	if black > BLACK_EDGE:
		return "%d %% of its outline is nearly black" % roundi(100.0 * black)
	var clear := clear_outline(img, back)
	if clear < PART:
		return "only %d %% of its outline has contrast 3:1 with %s" % [roundi(100.0 * clear), back.to_html(false)]
	return ""


## How much of the outer edge of a picture is a nearly black line (0-1). A line is thin: a black thing (black hair, a dark hoof) that
## reaches the edge is no outline.
static func black_outline(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var solid := PackedByteArray()
	var dark := PackedByteArray()
	var inside := 0
	var black := 0
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var is_dark := c.a > 0.8 and c.v < NEARLY_BLACK
			solid.append(int(c.a >= 0.5))
			dark.append(int(is_dark))
			inside += int(c.a >= 0.5)
			black += int(is_dark)
	if inside == 0 or black > inside / 2:
		return 0.0
	# The middle of black parts over 8 % of the picture thick.
	var half := maxi(3, roundi(maxf(w, h) * 0.04))
	var thick := PackedByteArray()
	for y in h:
		for x in w:
			thick.append(int(dark[y * w + x] == 1 and x >= half and y >= half and x < w - half and y < h - half
				and WAYS.all(func(way): return dark[(y + way.y * half) * w + x + way.x * half] == 1)))
	var outside := _outside(solid, w, h)
	var edge := 0
	var hit := 0
	for y in h:
		for x in w:
			if solid[y * w + x] == 0 or not _on_edge(outside, x, y, w, h):
				continue
			edge += 1
			hit += int(_near_has(dark, x, y, w, h, maxi(2, roundi(maxf(w, h) / 45.0))) and not _near_has(thick, x, y, w, h, half * 2))
	return float(hit) / maxi(1, edge)


## How much of the outline of what can be seen on a background has contrast 3:1 or more with it, by its own colour or an edge right
## inside (0-1). A part as pale as the background (like the card under some dots) is background.
static func clear_outline(img: Image, back: Color) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	var strong := PackedByteArray()
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var ratio := Body.contrast(back.blend(c), back) if c.a > 0.0 else 1.0
			seen.append(int(ratio >= 1.25))
			strong.append(int(ratio >= PICTURE))
	var outside := _outside(seen, w, h)
	var edge := 0
	var hit := 0
	for y in h:
		for x in w:
			if seen[y * w + x] == 0 or not _on_edge(outside, x, y, w, h):
				continue
			edge += 1
			hit += int(_near_has(strong, x, y, w, h, maxi(3, roundi(maxf(w, h) / 24.0))))
	return float(hit) / edge if edge > 0 else 0.0


## The empty part around the things in a picture: what can be reached from its border. White details inside a thing are not.
static func _outside(map: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * h)
	var queue := PackedInt32Array()
	for y in h:
		for x in w:
			if (x == 0 or y == 0 or x == w - 1 or y == h - 1) and map[y * w + x] == 0:
				out[y * w + x] = 1
				queue.append(y * w + x)
	while not queue.is_empty():
		var at := queue[-1]
		queue.resize(queue.size() - 1)
		var x := at % w
		for next in [at - 1 if x > 0 else -1, at + 1 if x < w - 1 else -1, at - w, at + w]:
			if next >= 0 and next < w * h and map[next] == 0 and out[next] == 0:
				out[next] = 1
				queue.append(next)
	return out


static func _on_edge(outside: PackedByteArray, x: int, y: int, w: int, h: int) -> bool:
	return x == 0 or y == 0 or x == w - 1 or y == h - 1 or outside[y * w + x - 1] == 1 or outside[y * w + x + 1] == 1 or outside[(y - 1) * w + x] == 1 or outside[(y + 1) * w + x] == 1


static func _near_has(map: PackedByteArray, x: int, y: int, w: int, h: int, reach: int) -> bool:
	if map[y * w + x] == 1:
		return true
	for way in WAYS:
		for r in range(1, reach + 1):
			var px: int = x + way.x * r
			var py: int = y + way.y * r
			if px < 0 or py < 0 or px >= w or py >= h:
				break
			if map[py * w + px] == 1:
				return true
	return false


# ---------------------------------------------------------------- the font

## Width of the stem of the letter I in thousandths of the letter size, whatever way the weight was set. Nunito: 700 is 128.
static func stem(font: Font) -> float:
	var ts := TextServerManager.get_primary_interface()
	var rid: RID = font.get_rids()[0]
	var glyph := ts.font_get_glyph_index(rid, 1000, "I".unicode_at(0), 0)
	var xs := Array(ts.font_get_glyph_contours(rid, 1000, glyph).get("points", [])).map(func(p): return p.x)
	return xs.max() - xs.min() if not xs.is_empty() else 0.0
