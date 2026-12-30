extends SceneTree
func _initialize() -> void:
	var Schema = load("res://src/core/profile_schema.gd")
	for depth in [100, 2000, 100000]:
		var s := "[".repeat(depth) + "]".repeat(depth)
		var t := Time.get_ticks_msec()
		var r = Schema.parse(s.to_utf8_buffer())
		print("depth ", depth, " -> ", r, " ms ", Time.get_ticks_msec() - t)
	var s2 := "{\"zz\":" + "[".repeat(200000) + "]".repeat(200000) + "}"
	print("unknown-field depth 200000 bytes=", s2.length(), " -> ", Schema.parse(s2.to_utf8_buffer()))
	quit()
