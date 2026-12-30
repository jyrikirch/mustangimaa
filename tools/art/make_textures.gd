extends SceneTree
## Draws the project's own textures (CC0) into assets/textures/made/. The results are committed; run it again only
## after changing it: godot --headless --path . -s res://tools/art/make_textures.gd, then --import.

const OUT := "res://assets/textures/made/%s.webp"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/textures/made")
	_save("noise", _noise(0.012, 512, 11))
	_save("clouds", _noise(0.006, 1024, 0))
	_save("wood", _wood())
	_save("rail", _rail())
	_save("straw", _straw())
	_save("leather", _leather())
	_save("checker", _checker())
	_save("hair", _hair())
	print("textures drawn")
	quit()


func _save(name: String, img: Image) -> void:
	if img.save_webp(OUT % name, true, 0.92) != OK:
		printerr("cannot write ", name)


func _noise(frequency: float, size: int, seed_: int) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = frequency
	n.fractal_octaves = 5
	return n.get_seamless_image(size, size)


## Grey wood grain; the material's colour paints it.
func _wood() -> Image:
	var a := _noise(0.02, 256, 3)
	var out := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var v := 0.80 + 0.20 * smoothstep(0.15, 0.85, a.get_pixel(x, y).r)
			out.set_pixel(x, y, Color(v, v * 0.985, v * 0.97))
	return out


## Eight red and white stripes along the length of a jumping rail (u = along the rail).
func _rail() -> Image:
	var out := Image.create(256, 32, false, Image.FORMAT_RGB8)
	var grain := _noise(0.05, 256, 5)
	for x in 256:
		for y in 32:
			var c := Color(0.74, 0.10, 0.08) if (x / 32) % 2 == 0 else Color(0.95, 0.93, 0.89)
			out.set_pixel(x, y, c * (0.92 + 0.08 * grain.get_pixel(x, y).r))
	return out


## Golden straw: many short stalks lying across each other.
func _straw() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var out := Image.create(256, 256, false, Image.FORMAT_RGB8)
	out.fill(Color(0.50, 0.37, 0.16))
	for i in 2600:
		var p := Vector2(rng.randf() * 256.0, rng.randf() * 256.0)
		var d := Vector2.from_angle(rng.randf() * TAU)
		var c := Color(0.62, 0.47, 0.20).lerp(Color(0.88, 0.74, 0.42), rng.randf())
		for k in rng.randi_range(14, 34):
			var q := p + d * k
			out.set_pixel(posmod(int(q.x), 256), posmod(int(q.y), 256), c)
	return out


func _leather() -> Image:
	var a := _noise(0.06, 128, 8)
	var out := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var v := 0.72 + 0.28 * a.get_pixel(x, y).r
			out.set_pixel(x, y, Color(v, v, v))
	return out


## Fine streaks along a lock of hair (v = along the lock).
func _hair() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var out := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for x in 64:
		var v := rng.randf_range(0.62, 1.0)
		for y in 64:
			var w := clampf(v + rng.randf_range(-0.04, 0.04), 0.0, 1.0)
			out.set_pixel(x, y, Color(w, w, w))
	return out


func _checker() -> Image:
	var out := Image.create(128, 64, false, Image.FORMAT_RGB8)
	for x in 128:
		for y in 64:
			out.set_pixel(x, y, Color(0.93, 0.92, 0.89) if (x / 16 + y / 16) % 2 == 0 else Color(0.10, 0.10, 0.11))
	return out
