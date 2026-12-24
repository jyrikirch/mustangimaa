extends "res://tests/acceptance/game/ui_suite.gd"
## What the must criteria promise on the screen, checked on the screen (approval of iteration 6, item 7; SMB-MNT-2,
## SMB-AI-8). The tests of the same criteria in the other suites ask the logic.

const STAR := ICONS + "star.svg"
const STAR_EMPTY := ICONS + "star_empty.svg"
const PRAISE := ["praise.1", "praise.2", "praise.3", "praise.4", "praise.5", "praise.6", "praise.7", "praise.8"]


func define() -> void:
	test("FR-001 / AC-1 on screen: without players the game opens the new-player form", "t_first_start")
	test("FR-001 / AC-2, AC-4 on screen: every player is a button with picture and name; Uus mängija is there up to 3 players, a spoken message for the parent with 4", "t_start")
	test("FR-024 / AC-2 on screen: a player whose file is broken is shown with a message and the others open", "t_broken")
	test("FR-002 / AC-1, AC-2, AC-3, AC-6 on screen: name errors are shown, 8 faces for girl and boy, Alustame! starts the game", "t_create")
	test("FR-002 / AC-4 on screen: each of the five age groups is a button with its own picture", "t_age_pictures")
	test("FR-003 / AC-1, AC-3 on screen: every visible text is in capitals, or in the handwriting font", "t_letters")
	test("FR-004 / AC-2 on screen: for ages 3-6 Kuhu lähme has a picture button for every other place and pressing it is all it takes to get there", "t_where")
	test("FR-005 / AC-1, AC-2 on screen: both horses get a name with one press, a bad name is explained, the names are on the stall signs", "t_name_horses")
	test("FR-005 / AC-2 on screen: the chosen horse's name stands beside the bars, in the player's letters, and changes with Vaheta hobust", "t_horse_name")
	test("FR-006 / AC-1 on screen: five bars with their pictures are in a corner of the screen on the farm", "t_bars_farm")
	test("FR-006 / AC-1 on screen: five bars with their pictures and the horse's name are in a corner of the screen while riding", "t_bars_ride")
	test("FR-006 / AC-5 on screen: the picture of a bar under 25 blinks, at most once a second", "t_blink")
	test("FR-007 / AC-1 to AC-4 on screen: brushing, combing, hooves and water work with mouse, keyboard and gamepad", "t_care")
	test("FR-008 / AC-1 to AC-3 on screen: food and treats are given by button, the fourth treat is explained", "t_food")
	test("FR-009 / AC-1, AC-2, AC-4, FR-010 / AC-3 and FR-012 on screen: small players see and count pictures, get a hint, then the solution, and open the gate by picture", "t_gate_small")
	test("FR-009 / AC-2, AC-4 on screen: ages 7+ see the task and four answers and can type the number", "t_gate_big")
	test("FR-011 / AC-3 on screen: a player of 7+ who needs help sees a hint in pictures", "t_hint_picture")
	test("FR-013 / AC-4 on screen: when the horse does not let the rider on, the reason is shown", "t_refused")
	test("FR-013 / AC-2 and FR-014 on screen: arrow keys and gamepad ride and jump; without a jump Vajuta hüpet! is shown", "t_ride_keys")
	test("FR-029 / AC-1, AC-2 and FR-015 / AC-6 on screen: Esc and the gamepad menu button open a menu with pictures; Lõpeta sõit ends without a result", "t_pause")
	test("FR-015 / AC-1 on screen: the result shows the time, the number of faults and the stars, and the faults are read aloud", "t_result")
	test("FR-016 / AC-1 on screen: the news that Niidurada is open is shown and the course can be started by button", "t_unlock")
	test("FR-017 / AC-4 on screen: the cabinet shows all nine awards at once with picture and course name and reads them aloud", "t_cabinet")
	test("FR-018 / AC-1 on screen: a right answer, a clean jump and a finished ride are praised with a happy animation", "t_praise")
	test("FR-018 / AC-3 on screen: the first explanation of care, gate and riding has a picture and a button to skip it", "t_explain")
	test("FR-019 / AC-2 on screen: with read-aloud on every button says its name on focus and after 0.5 s under the mouse, with it off none does", "t_read_names")
	test("FR-019 / AC-3 on screen: the speaker button reads the text aloud with read-aloud on and off", "t_speaker")
	test("FR-025, FR-022 / AC-3, FR-020 / AC-4 and FR-026 / AC-1 to AC-3 on screen: gear, parent gate and the settings work by hand", "t_parent")
	test("FR-026 / AC-4 on screen: a player is deleted only after Yes on a second screen", "t_delete")


# ---------------------------------------------------------------- start screen and new player

func t_first_start():
	close_game()
	if not await open_game():
		return done()
	await step(0.05)
	await see(core.text("create.name"), "first start")
	expect(not controls("LineEdit").is_empty(), "first start: there is no field for the name")
	expect(not ui.find_children("*", "Button", true, false).filter(func(b): return name_of(b) == norm(core.text("create.start"))).is_empty(),
		"first start: there is no button %s" % core.text("create.start"))
	return done()


## Starts a new game with some players and closes it; returns its environment.
func _saved_players(names: Array) -> Dictionary:
	close_game()
	var env := new_env("ekraan")
	env["clock"] = _clock
	var c = boot(env)
	var faces: Array = c.avatar_options()["faces"]
	for i in names.size():
		c.begin_new_profile()
		create(c, names[i], "7-9", {"gender": ["girl", "boy"][i % 2], "face": faces[i]["id"]})
		name_horses(c)
		run(c, 2.0)
	c.request_quit()
	return env


func t_start():
	for n in [3, 4]:
		var names: Array = ["Mari", "Jaan", "Õie", "Žanna"].slice(0, n)
		if not await open_game(_saved_players(names)):
			return done()
		var said := await heard(1.0)
		var faces: Array = core.avatar_options()["faces"]
		for i in n:
			var b := buttons_named(names[i])
			if expect(b.size() == 1, "%d players: no button with the name %s, the buttons are %s" % [n, names[i], buttons().map(name_of)]):
				expect(shows_picture(b[0], "%sfaces/%s_%s.svg" % [ICONS, ["girl", "boy"][i % 2], faces[i]["id"]]), "the button of %s does not show the chosen picture" % names[i])
		expect_eq(named("start.new_player").size(), 1 if n < 4 else 0, "%d players: buttons \"Uus mängija\"" % n)
		if n == 4:
			await see(core.text("start.full"), "4 players")
			expect(said.has("start.full"), "4 players: the message for the parent is not read aloud, heard %s" % [said])
		if has_problems():
			break
		await click(buttons_named("Jaan")[0])
		expect(core.screen() == "farm" and core.profile()["name"] == "Jaan", "pressing Jaan does not open Jaan's game")
	close_game()
	return done()


func t_broken():
	var env := _saved_players(["Mari", "Jaan"])
	var file := profile_file(env["exe_dir"] + "/save", "Jaan")
	write_text(file, "{ rikutud")
	write_text(file + ".bak", "{ rikutud")
	if not await open_game(env):
		return done()
	await step(0.05)
	await see(core.text("start.unreadable"), "a broken file")
	if await press_button("Mari", "a broken file"):
		expect(core.screen() == "farm", "the other player does not open")
	close_game()
	return done()


func t_create():
	var other := await guest("Mari")
	core.pause()
	core.pause_select("switch_player")
	await step(0.05)
	if not await press_button(core.text("start.new_player"), "start screen"):
		return done()
	for bad in {"mari": "name.duplicate", "Mari2": "name.invalid_chars", "": "name.empty"}:
		var f := field("new player")
		if f == null:
			return done()
		await write_in(f, bad)
		await press_button(core.text("create.start"), "new player")
		await see(core.text({"mari": "name.duplicate", "Mari2": "name.invalid_chars", "": "name.empty"}[bad]), "the name \"%s\"" % bad)
	for gender in ["girl", "boy"]:
		await press_button(core.text("create." + gender), "new player")
		for face in core.avatar_options()["faces"]:
			expect(buttons().any(func(b): return shows_picture(b, "%sfaces/%s_%s.svg" % [ICONS, gender, face["id"]])), "there is no button with the face %s of a %s" % [face["id"], gender])
	var last: String = core.avatar_options()["faces"][-1]["id"]
	var face := buttons().filter(func(b): return shows_picture(b, "%sfaces/boy_%s.svg" % [ICONS, last]))
	if face.is_empty() or field("new player") == null:
		return done()
	await click(face[0])
	await write_in(field("new player"), "Õnne-Žan")
	await press_button(core.text("age.5-6"), "new player")
	await press_button(core.text("create.start"), "new player")
	if expect_eq(core.screen(), "farm", "the screen after Alustame!"):
		var p: Dictionary = core.profile()
		expect_eq([p["name"], p["avatar"]["gender"], p["avatar"]["face"], p["age_group"], p["read_aloud"]], ["Õnne-Žan", "boy", last, "5-6", true], "the new player")
		await remove_guest(p["id"])
	else:
		close_game()
		return done()
	await remove_guest(other)
	return done()


func t_age_pictures():
	var other := await guest("Mari")
	core.pause()
	core.pause_select("switch_player")
	core.begin_new_profile()
	await steps(0.1, 0.05)
	for a in core.age_groups():
		var b := named("age." + a["id"])
		if expect(b.size() == 1, "there is no button for ages %s" % a["id"]):
			expect(shows_picture(b[0], a["icon"]), "the button for ages %s has no picture (%s)" % [a["id"], a["icon"]])
	close_game()
	return done()


func t_name_horses():
	var id := await guest("Anu", {}, "5-6", false)
	for i in 2:
		var pending: Array = core.horses_needing_name()
		if not expect_eq(pending.size(), 2 - i, "horses without a name"):
			break
		await see(core.text("horse.name_title"), "naming horse %d" % (i + 1))
		var f := field("naming horse %d" % (i + 1))
		if f == null:
			break
		var offer: String = core.suggested_horse_name(pending[0])
		expect_eq(text_of(f), offer, "the name offered")
		if i == 0:
			await write_in(f, "Tuisk2")
			await press_button(core.text("common.done"), "naming")
			await see(core.text("name.invalid_chars"), "the name Tuisk2")
			f = field("naming again")
			if f == null:
				break
			await write_in(f, "Täht-Õnn")
			offer = "Täht-Õnn"
		await press_button(core.text("common.done"), "naming")
		var now: Dictionary = core.horses().filter(func(h): return h["id"] == pending[0])[0]
		expect_eq(now["name"], offer, "the name of the horse")
	await steps(0.2, 0.05)
	var signs := world.find_children("*", "Label3D", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return norm(l.text))
	for h in core.horses():
		expect(signs.has(h["name"]), "no stall sign says %s, the signs are %s" % [h["name"], signs])
	await remove_guest(id)
	return done()


# ---------------------------------------------------------------- letters

func t_letters():
	for letters in ["upper", "cursive"]:
		var id := await guest("ANU", {"letter_case": letters}, "7-9")
		var font: String = core.font_path(letters)
		_check_letters(letters, font, "stall")
		await press_button(core.text("stall.feed"), "stall")
		_check_letters(letters, font, "food")
		await press_button(core.text("common.back"), "food")
		await press_button(core.text("stall.treats"), "stall")
		_check_letters(letters, font, "treats")
		await press_button(core.text("common.back"), "treats")
		core.fill_water()
		await steps(0.1, 0.05)
		_check_letters(letters, font, "praise")
		core.pause()
		await step(0.05)
		_check_letters(letters, font, "pause")
		core.pause_select("continue")
		core.open_parent_gate()
		await step(0.05)
		_check_letters(letters, font, "parent gate")
		core.answer_parent_gate("")
		await with_horse_at("paddock")
		_check_letters(letters, font, "paddock")
		core.lead_horse_to("arena")
		await steps(0.1, 0.05)
		_check_letters(letters, font, "gate")
		solve(core)
		_until_location("arena")
		await steps(0.1, 0.05)
		_check_letters(letters, font, "arena")
		if await start_ride("pony"):
			_check_letters(letters, font, "ride")
			await _finish(0)
			_check_letters(letters, font, "result")
		for l in world.find_children("*", "Label3D", true, false):
			if l.is_visible_in_tree() and l.text != "":
				_letters_ok(letters, font, l.text, l.font, "stall sign")
		await remove_guest(id)
	return done()


func _check_letters(letters: String, font: String, where: String) -> void:
	expect(texts_shown().size() >= 2, "%s: no texts on the screen" % where)
	for t in texts_shown():
		if not (t["control"] is LineEdit):
			_letters_ok(letters, font, t["text"], t["control"].get_theme_font("normal_font" if t["control"] is RichTextLabel else "font"), where)


func _letters_ok(letters: String, font: String, text: String, used: Font, where: String) -> void:
	if letters == "upper":
		expect(text == text.to_upper(), "%s: \"%s\" is not in capitals" % [where, text])
	expect(used != null and used.resource_path == font, "%s: \"%s\" is in the font %s, the player's letters are %s" % [where, text, used.resource_path if used != null else "?", font])


# ---------------------------------------------------------------- the farm

func t_where():
	for age in SMALL:
		var id := await guest("Anu", {}, age)
		for to in ["arena", "meadow", "paddock", "stall", "meadow", "stall", "arena", "paddock"]:
			var here: String = core.location()
			var who := "ages %s, in place %s" % [age, here]
			await see(core.text("farm.where_to_go"), who)
			for place in PLACES:
				if place == here:
					continue
				var b := named("place." + place)
				if expect(not b.is_empty(), "%s: no button \"%s\" in the menu Kuhu lähme, the buttons are %s" % [who, core.text("place." + place), buttons().map(name_of)]):
					expect(picture_of(b[0]) != null, "%s: the button %s has no picture" % [who, core.text("place." + place)])
			if has_problems():
				return done()
			var from: Vector3 = world.player().global_position
			await click(named("place." + to)[0])
			for i in 240:
				if core.location() == to and core.travel_state().is_empty():
					break
				await step(0.25)
			if not expect_eq(core.location(), to, "%s: the place reached with the button and nothing else" % who):
				return done()
			await steps(0.2, 0.05)
			expect(world.player().is_visible_in_tree() and flat(world.player().global_position).distance_to(flat(from)) > 3.0,
				"%s: the character is not seen to go to %s" % [who, to])
		await remove_guest(id)
	return done()


func _ranges() -> Array:
	return controls("Range").filter(func(r): return not (r is ScrollBar or r is Slider))


## The text beside (or right above or under) the block of bars.
func _name_at_bars(id: String, who: String) -> void:
	var h: Dictionary = core.horses().filter(func(x): return x["id"] == id)[0]
	var want: String = norm(core.format_case(h["name"], core.profile()["letter_case"]))
	var bars := _ranges()
	if not expect(bars.size() == 5, "%s: five bars expected, %d are shown" % [who, bars.size()]):
		return
	var hit := texts_shown().filter(func(t): return t["text"].contains(want) and bars.any(func(b): return apart(b, t["control"]) <= 60.0))
	expect(not hit.is_empty(), "%s: the name %s is not beside the bars; the screen shows %s" % [who, want, words()])
	for t in hit:
		expect(t["control"].get_theme_font_size("font_size") >= 24, "%s: the name is in letters under 24 pixels" % who)


func t_horse_name():
	for letters in ["lower", "upper", "cursive"]:
		var id := await guest("Anu", {"letter_case": letters}, "5-6", false)
		var ids: Array = core.horses().map(func(h): return h["id"])
		core.name_horse(ids[0], "Välk")
		core.name_horse(ids[1], "Öö-Täht")
		await steps(0.3, 0.05)
		for i in 2:
			var before: String = core.selected_horse()
			_name_at_bars(before, "stall, %s" % letters)
			if not await press_button(core.text("stall.switch_horse"), "stall"):
				return done()
			if expect(core.selected_horse() != before, "Vaheta hobust does not change the horse"):
				_name_at_bars(core.selected_horse(), "stall, %s, right after the change" % letters)
		if letters == "lower":
			for place in ["paddock", "arena", "meadow"]:
				await with_horse_at(place)
				_name_at_bars(core.selected_horse(), place)
		await remove_guest(id)
		if has_problems():
			break
	return done()


# ---------------------------------------------------------------- bars

func _bars_ok(who: String) -> bool:
	var bars := _ranges()
	if not expect(bars.size() == 5, "%s: five bars expected, %d are shown" % [who, bars.size()]):
		return false
	var all := Rect2(bars[0].get_global_rect())
	for b in bars:
		all = all.merge(b.get_global_rect())
	var values: Array = core.bars().values().map(func(v): return roundi(v))
	values.sort()
	var drawn := bars.map(func(b): return roundi(100.0 * b.ratio))
	drawn.sort()
	expect(range(5).all(func(i): return absi(values[i] - drawn[i]) <= 2), "%s: the bars show %s, the horse has %s" % [who, drawn, values])
	for b in core.bar_icons():
		var pic := pictures(core.bar_icons()[b])
		if expect(pic.size() == 1, "%s: the picture of the bar %s is shown %d times" % [who, b, pic.size()]):
			expect(bars.any(func(r): return apart(r, pic[0]) == 0.0), "%s: the picture of %s is not beside a bar" % [who, b])
			all = all.merge(pic[0].get_global_rect())
	var half := Vector2(SCREEN) / 2.0
	expect([Vector2.ZERO, Vector2(half.x, 0), Vector2(0, half.y), half].any(func(o): return Rect2(o, half).encloses(all)),
		"%s: the bars are not in a corner (one quarter) of the screen: %s" % [who, all])
	return not has_problems()


func t_bars_farm():
	var id := await guest("Anu")
	for place in PLACES:
		await with_horse_at(place)
		_bars_ok(place)
	await remove_guest(id)
	return done()


func t_bars_ride():
	var id := await guest("Anu")
	if not await with_horse_at("arena"):
		return done()
	refill(core)
	core.mount()
	await steps(0.2, 0.05)
	if _bars_ok("mounted, before the start"):
		_name_at_bars(core.selected_horse(), "mounted, before the start")
	if await start_ride("pony"):
		set_gait("trot")
		await steps(1.5, 0.05)
		if _bars_ok("on the course"):
			_name_at_bars(core.selected_horse(), "on the course")
		await _finish(0)
		_bars_ok("mounted, after the finish")
	await remove_guest(id)
	return done()


func t_blink():
	var id := await guest("Anu")
	for bar in ["food", "water", "energy", "clean"]:
		refill(core)
		core.debug_set_bar(core.selected_horse(), bar, 15.0)
		await steps(0.5, 0.05)
		var icon: String = core.bar_icons()[bar]
		var pic := ui.find_children("*", "Control", true, false).filter(func(c):
			return not c.is_queued_for_deletion() and own_picture(c) != null and own_picture(c).resource_path == icon)
		if not expect(pic.size() == 1, "the picture of the bar %s is not on the screen" % bar):
			break
		var seen := []
		for i in 120:
			await step(1.0 / 30.0)
			if not expect(is_instance_valid(pic[0]), "the picture of %s is made anew all the time" % bar):
				return done()
			seen.append(opacity(pic[0]) if pic[0].is_visible_in_tree() else 0.0)
		var middle: float = (seen.max() + seen.min()) / 2.0
		var on := 0
		for i in range(1, seen.size()):
			on += int(seen[i - 1] < middle and seen[i] >= middle)
		if expect(seen.max() - seen.min() >= 0.3, "%s is under 25, but its picture does not blink" % bar):
			expect(on >= 1 and on <= 5, "the picture of %s blinks %d times in 4 s, at most once a second allowed" % [bar, on])
	await remove_guest(id)
	return done()


# ---------------------------------------------------------------- care and food

func t_care():
	var id := await guest("Anu", {}, "5-6")
	var by := {"brush": "the space bar", "comb": "the mouse", "hooves": "the gamepad"}
	for action in by:
		set_all_bars(core, 40.0)
		await step(0.05)
		if not await press_button(core.text("care." + action), "stall"):
			break
		var over := Vector2(world.camera().unproject_position(horse_body().bone("Torso")))
		for i in 120:
			if float(core.bars()["clean"]) > 45.0:
				break
			match action:
				"brush":
					await press_key(KEY_SPACE)
				"comb":
					mouse_to(over + Vector2(40 if i % 2 == 0 else -40, 0), Vector2(80 if i % 2 == 0 else -80, 0))
				_:
					pad(JOY_BUTTON_A, true)
					pad(JOY_BUTTON_A, false)
			await step(0.05)
		expect(float(core.bars()["clean"]) >= (59.0 if action == "brush" else 45.0), "%s with %s does not make the horse cleaner" % [core.text("care." + action), by[action]])
		if action == "comb":
			expect(float(core.bars()["mood"]) > 40.0, "combing does not raise the mood")
		await steps(0.5, 0.05)
	set_all_bars(core, 30.0)
	await press_button(core.text("care.water"), "stall")
	expect(float(core.bars()["water"]) >= 69.0, "the water button does not give water")
	await remove_guest(id)
	return done()


func t_food():
	var id := await guest("Anu", {}, "5-6")
	for item in ["hay", "oats"]:
		core.debug_set_bar(core.selected_horse(), "food", 30.0)
		await press_button(core.text("stall.feed"), "stall")
		await press_button(core.text("food." + item), "food")
		expect(float(core.bars()["food"]) >= 59.0, "%s by button does not feed the horse" % core.text("food." + item))
		await press_button(core.text("common.back"), "food")
	core.debug_set_bar(core.selected_horse(), "mood", 40.0)
	await press_button(core.text("stall.treats"), "stall")
	var last := 40.0
	for item in ["carrot", "apple", "bread_crust", "sugar_cube"]:
		var b := named("food." + item)
		if not expect(b.size() == 1 and picture_of(b[0]) != null, "no picture button for the treat %s" % core.text("food." + item)):
			break
		await click(b[0])
		expect(float(core.bars()["mood"]) > last, "the treat %s does not raise the mood" % core.text("food." + item))
		last = core.bars()["mood"]
	expect(core.horse_status()["colic"], "no tummy ache after four treats by button")
	await see(core.text("msg.too_many_treats"), "the fourth treat")
	await press_button(core.text("common.back"), "treats")
	await remove_guest(id)
	return done()


# ---------------------------------------------------------------- the gate

func _at_gate(what: String) -> Dictionary:
	if core.location() != "paddock" and not await with_horse_at("paddock"):
		return {}
	core.lead_horse_to("arena")
	await steps(0.1, 0.05)
	return core.current_task() if expect_eq(core.screen(), "gate", what) else {}


func _answer_button(task: Dictionary, index: int) -> Control:
	var b := []
	if index < task["choice_pictures"].size():
		b = buttons().filter(func(x): return shows_picture(x, task["choice_pictures"][index]))
	else:
		b = buttons_named(str(task["choices"][index]))
	return b[0] if expect(not b.is_empty(), "the answer %s has no button" % [task["choices"][index]]) else null


func _is_red(c: Color) -> bool:
	return c.a > 0.3 and c.r > 0.45 and c.g < 0.55 * c.r and c.b < 0.55 * c.r


## Texts and buttons drawn in red (pictures of apples may be red).
func _red() -> Array:
	return texts_shown().filter(func(t):
		var c: Control = t["control"]
		var box: StyleBox = c.get_theme_stylebox("normal")
		return _is_red(c.get_theme_color("font_color") * c.modulate) or box is StyleBoxFlat and (_is_red(box.bg_color * c.modulate) or _is_red(box.border_color) and box.border_width_left > 0))


func t_gate_small():
	var id := await guest("Anu", {}, "5-6")
	var task := await _at_gate("the gate task")
	if task.is_empty():
		return done()
	var wanted := 0
	for n in task["item_groups"]:
		wanted += int(n)
	expect_eq(pictures("%sitems/%s.svg" % [ICONS, task["item"]]).size(), wanted, "pictures to count on the gate")
	expect_eq(task["choice_pictures"].size(), 3, "answers in pictures")
	expect(controls("LineEdit").is_empty(), "small players are asked to write")
	for i in 3:
		var b := _answer_button(task, wrong_index(task))
		if b == null:
			return done()
		await click(b)
		expect_eq(core.screen(), "gate", "the gate after wrong answer %d" % (i + 1))
		if i == 0:
			await see(core.text("hint.1"), "the first wrong answer")
		var red := _red()
		expect(red.is_empty(), "after wrong answer %d this is red: %s" % [i + 1, red.map(func(t): return t["text"])])
	var steps_: Array = [str(task["operands"][0]), str(task["operands"][1]), "=", str(task["answer"])]
	expect(words().any(func(t): return steps_.all(func(s): return t.contains(s))), "after the third wrong answer the solution %s is not shown, only %s" % [steps_, words()])
	var right := _answer_button(task, correct_index(task))
	if right != null:
		await click(right)
		expect(core.screen() == "farm" and core.location() == "arena", "the right picture does not open the gate")
		expect(PRAISE.any(func(k): return reads(core.text(k))), "no praise is shown after the right answer: %s" % [words()])
	await remove_guest(id)
	return done()


func t_gate_big():
	var id := await guest("Anu", {}, "7-9")
	for way in ["type", "choose"]:
		var task := await _at_gate("the gate task")
		if task.is_empty():
			return done()
		var asked := RegEx.create_from_string("\\b%d\\b.*\\b%d\\b" % [task["operands"][0], task["operands"][1]])
		expect(words().any(func(t): return asked.search(t) != null), "the task %s is not shown, only %s" % [task["operands"], words()])
		expect_eq(range(task["choices"].size()).filter(func(i): return _answer_button(task, i) != null).size(), 4, "answers to choose from")
		if way == "type":
			var f := field("the gate")
			if f == null:
				return done()
			await write_in(f, str(task["answer"]))
			await press_key(KEY_ENTER)
		elif _answer_button(task, correct_index(task)) != null:
			await click(_answer_button(task, correct_index(task)))
		if not expect(core.screen() == "farm" and core.location() == "arena", "the right answer (%s) does not open the gate" % way):
			return done()
		_to_stall()
	await remove_guest(id)
	return done()


## Pictures on the panel that belong to the task: not a button's.
func _task_pictures() -> Array:
	return pictures().filter(func(c): return not (c is BaseButton) and not (c.get_parent() is BaseButton) and c.size.x >= 40.0 and c.size.y >= 40.0)


func t_hint_picture():
	var id := await guest("Anu", {}, "7-9")
	for i in 10:
		refill(core)
		pass_gate(core, "arena", false)
		lead(core, "paddock")
	for i in 7300:
		core.advance(1.0)
	refill(core)
	await step(0.05)
	var task := await _at_gate("the gate task")
	if task.is_empty():
		return done()
	if expect(task["hint"], "the logic gives no hint after 2 hours and ten wrong first answers"):
		expect(not _task_pictures().is_empty(), "the hint has no picture, the screen shows only %s" % [words()])
	solve(core)
	await remove_guest(id)
	return done()


# ---------------------------------------------------------------- riding

func t_refused():
	var id := await guest("Anu", {}, "5-6")
	if not await with_horse_at("arena"):
		return done()
	refill(core)
	core.debug_set_bar(core.selected_horse(), "energy", 5.0)
	await steps(1.0, 0.05)     # the horse has given its own sign of tiredness (FR-006 AC-5) before the player asks
	await press_button(core.text("act.mount"), "arena")
	expect(not core.rider_state()["mounted"], "a tired horse lets the rider on")
	await see(core.text("mount.tired"), "a tired horse")
	_to_stall()
	refill(core)
	for i in 4:
		core.feed("carrot")
	if await with_horse_at("arena"):
		await press_button(core.text("act.mount"), "arena")
		expect(not core.rider_state()["mounted"], "a horse with tummy ache lets the rider on")
		await see(core.text("mount.colic"), "a horse with tummy ache")
	await remove_guest(id)
	return done()


func t_ride_keys():
	for device in ["keys", "gamepad"]:
		var id := await guest("Anu", {}, "7-9")
		if not await with_horse_at("arena"):
			return done()
		await press_button(core.text("act.mount"), "arena")
		await press_button(core.text("act.start.pony"), "arena, mounted")
		if not expect(core.ride_state()["on_course"], "the course does not start by button"):
			return done()
		var tap := func(action: String, down: bool):
			if device == "keys":
				key({"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "jump": KEY_SPACE}[action], down)
			else:
				pad({"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "jump": JOY_BUTTON_A}[action], down)
		for want in ["walk", "trot", "canter"]:
			tap.call("up", true)
			tap.call("up", false)
			await step(0.05)
			expect_eq(core.ride_state()["gait"], want, "%s: gait after pressing up" % device)
		tap.call("down", true)
		tap.call("down", false)
		await step(0.05)
		expect_eq(core.ride_state()["gait"], "trot", "%s: gait after pressing down" % device)
		for turn in ["right", "left"]:
			var from: float = core.ride_state()["heading"]
			tap.call(turn, true)
			await steps(0.2, 0.05)
			tap.call(turn, false)
			var turned := wrapf(float(core.ride_state()["heading"]) - from, -180.0, 180.0)
			expect(turned > 1.0 if turn == "right" else turned < -1.0, "%s: pressing %s turns the horse by %.1f°" % [device, turn, turned])
		for i in 400:
			steer(core.ride_state(), "trot")
			if float(core.ride_state()["takeoff_in"]) <= 0.02:
				break
			await step(0.02)
		tap.call("jump", true)
		tap.call("jump", false)
		for i in 100:
			if core.ride_state()["obstacles_cleared"] > 0:
				break
			await step(0.02)
		expect(core.ride_state()["obstacles_cleared"] == 1 and core.ride_state()["faults"] == 0, "%s: the jump button does not make a clean jump" % device)
		if device == "keys":
			for i in 400:
				if core.ride_state()["faults"] > 0:
					break
				steer(core.ride_state(), "trot")
				await step(0.05)
			await see(core.text("ride.press_jump"), "no jump in front of the obstacle", 0.5)
		await remove_guest(id)
		if has_problems():
			break
	return done()


func t_pause():
	var id := await guest("Anu", {}, "7-9")
	if not await start_ride("pony"):
		return done()
	for device in ["Esc", "the gamepad menu button"]:
		if device == "Esc":
			await press_key(KEY_ESCAPE)
		else:
			pad(JOY_BUTTON_START, true)
			pad(JOY_BUTTON_START, false)
			await step(0.05)
		if not expect_eq(core.screen(), "pause", "the screen after %s" % device):
			return done()
		for it in core.pause_menu():
			var b := named("pause." + it["id"])
			if expect(b.size() == 1, "pause: no button %s" % core.text("pause." + it["id"])):
				expect(shows_picture(b[0], it["icon"]), "pause: the button %s has no picture" % core.text("pause." + it["id"]))
		if device == "Esc":
			await press_button(core.text("pause.continue"), "pause")
			expect(core.screen() == "ride" and core.ride_state()["on_course"], "Jätka does not go on with the ride")
	await press_button(core.text("pause.end_ride"), "pause")
	expect(not core.ride_state()["on_course"] and core.last_ride_result().is_empty(), "Lõpeta sõit does not end the ride without a result")
	expect(not reads(core.text("result.title")) and _stars(STAR) == 0, "a result is shown for an ended ride")
	await press_key(KEY_ESCAPE)
	await press_button(core.text("pause.switch_player"), "pause")
	expect_eq(core.screen(), "start", "the screen after Vaheta mängijat")
	expect_eq(buttons_named("Anu").size(), 1, "buttons of the player on the start screen")
	core.select_profile(id)
	await remove_guest(id)
	return done()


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


# ---------------------------------------------------------------- the result

## The number that belongs to a label: on the same text, on the same line to its right, or right under it.
func _number_at(label: String, digits: String) -> bool:
	var number := RegEx.create_from_string("(?<![\\d,.])%s(?![\\d]|[,.]\\d)" % digits)
	for t in texts_shown():
		var at: int = t["text"].find(norm(label))
		if at < 0:
			continue
		if number.search(t["text"], at) != null:
			return true
		var r: Rect2 = t["control"].get_global_rect()
		for o in texts_shown():
			var q: Rect2 = o["control"].get_global_rect()
			var beside := absf(q.get_center().y - r.get_center().y) < 30.0 and q.position.x >= r.position.x
			var under := q.position.y >= r.end.y - 5.0 and q.position.y - r.end.y < 30.0
			if o["control"] != t["control"] and (beside or under) and number.search(o["text"]) != null:
				return true
	return false


## Stars on the panel; a happy animation beside it may use the same picture.
func _stars(path: String) -> int:
	return pictures(path).filter(func(c): return ui.menu_panel().is_ancestor_of(c)).size()


func t_result():
	var id := await guest("Anu", {"read_aloud": true}, "5-6")
	core.select_horse(horse_of_type(core, "pony")["id"])
	for faults in [2, 0, 1]:
		if not await start_ride("pony"):
			return done()
		if not await _finish(faults):
			return done()
		var r: Dictionary = core.last_ride_result()
		var who := "a ride with %d faults" % faults
		expect_eq(r["faults"], faults, "faults of the ride")
		await see(core.text("result.title"), who)
		expect(reads(r["time_text"]), "%s: the time %s is not shown, only %s" % [who, r["time_text"], words()])
		expect(_number_at(core.text("ride.faults"), str(faults)), "%s: \"%s %d\" is not shown, only %s" % [who, core.text("ride.faults"), faults, words()])
		expect_eq(_stars(STAR), r["star_count"], "%s: stars shown" % who)
		expect_eq(_stars(STAR_EMPTY), 3 - int(r["star_count"]), "%s: empty stars shown" % who)
		var need := ["ride.faults", "num.%d" % faults]
		var said := await heard(25.0, func(k): return need.all(func(n): return k.has(n)))
		expect(need.all(func(n): return said.has(n)), "%s: with read-aloud on \"%s\" and the number are not read; heard %s" % [who, core.text("ride.faults"), said])
	await remove_guest(id)
	return done()


func t_unlock():
	var id := await guest("Anu", {}, "5-6")
	if not await start_ride("pony") or not await _finish(0):
		return done()
	if expect(core.course_unlocked("meadow"), "Niidurada is not open after three stars"):
		await see(core.text("course.meadow_unlocked"), "after three stars", 6.0)
	core.dismount()
	if await with_horse_at("meadow"):
		refill(core)
		await press_button(core.text("act.mount"), "meadow")
		await press_button(core.text("act.start.meadow"), "meadow, mounted")
		expect(core.ride_state()["on_course"], "Niidurada does not start by button")
	await remove_guest(id)
	return done()


func t_cabinet():
	var id := await guest("Anu", {"read_aloud": true}, "5-6")
	# Bronze: a fault and an unhappy horse. Silver: a fault. Gold: neither.
	for course in ["pony", "meadow"]:
		for medal in ["bronze", "silver", "gold"]:
			if not await start_ride(course):
				return done()
			if medal == "bronze":
				core.debug_set_bar(core.selected_horse(), "mood", 5.0)
			if not await _finish(0 if medal == "gold" else 1):
				return done()
			core.dismount()
	var list: Array = core.awards()
	if not expect_eq(list.size(), 9, "awards after bronze, silver and gold on both courses"):
		return done()
	_to_stall()
	await steps(5.5, 0.1)
	await hush()
	if not await press_button(core.text("stall.cabinet"), "stall"):
		return done()
	await steps(0.2, 0.05)
	var missing := list.filter(func(a): return not reads(a["label"])).map(func(a): return a["label"])
	expect(missing.is_empty(), "these awards are not (fully) on the screen: %s" % [missing])
	for a in list:
		for t in texts_shown():
			if t["text"].contains(norm(a["label"])):
				expect(t["control"].get_theme_font_size("font_size") >= 24, "\"%s\" is in letters under 24 pixels" % a["label"])
	var count := {}
	for a in list:
		var icon: String = "%sawards/%s.svg" % [ICONS, "medal_" + a["tier"] if a["type"] == "medal" else a["type"]]
		count[icon] = count.get(icon, 0) + 1
	for icon in count:
		# The button that opens the cabinet has the rosette's picture too.
		var n := pictures(icon).filter(func(c): return not named("stall.cabinet").any(func(b): return b == c or b.is_ancestor_of(c))).size()
		expect(n >= count[icon], "the cabinet shows %d pictures %s, %d awards need it" % [n, icon.get_file(), count[icon]])
	var keys := list.map(func(a): return a["label_key"])
	var said := await heard(60.0, func(k): return keys.all(func(n): return k.has(n)))
	var silent := keys.filter(func(k): return not said.has(k)).map(func(k): return core.text(k))
	expect(silent.is_empty(), "these awards are not read aloud: %s" % [silent])
	if not named("common.back").is_empty():
		await press_button(core.text("common.back"), "cabinet")
		expect(not named("care.brush").is_empty(), "the stall menu does not come back after the cabinet")
	else:
		expect(not named("care.brush").is_empty(), "there is no way back from the cabinet")
	close_game()     # whatever is still open belongs to this test only
	return done()


# ---------------------------------------------------------------- praise and explanations

func _look() -> Dictionary:
	var out := {}
	for c in ui.find_children("*", "CanvasItem", true, false):
		if c.is_visible_in_tree() and not c.is_queued_for_deletion():
			var frame = c.frame if c is AnimatedSprite2D else 0
			out[c.get_instance_id()] = [c.get_global_transform(), c.modulate, c.self_modulate, frame]
	return out


## In how many of 36 frames (1.2 s) the liveliest thing on the screen layer moved, turned, grew or faded.
func _motion() -> int:
	var moved := {}
	var last := _look()
	for i in 36:
		await step(1.0 / 30.0)
		var now := _look()
		for c in now:
			if last.has(c) and now[c] != last[c]:
				moved[c] = moved.get(c, 0) + 1
		last = now
	return moved.values().max() if not moved.is_empty() else 0


func _happy(what: String) -> void:
	expect(PRAISE.any(func(k): return reads(core.text(k))) or reads(core.text("course.meadow_unlocked")), "%s: no praise on the screen, only %s" % [what, words()])
	var n := await _motion()
	expect(n >= 12, "%s: nothing on the screen is animated, only the words appear" % what)


func t_praise():
	var id := await guest("Anu", {}, "5-6")
	await steps(6.0, 0.1)
	expect(await _motion() < 12, "something on the screen moves all the time, so praise cannot be told from it")
	var task := await _at_gate("the gate task")
	if task.is_empty():
		return done()
	core.answer_choice(correct_index(task))
	await step(0.02)
	await _happy("a right answer")
	if not await start_ride("pony"):
		return done()
	await steps(5.0, 0.1)
	await _finish(0, func(at):
		if at == 1:
			await step(0.02)
			await _happy("a clean jump"))
	await _happy("a finished ride")
	await remove_guest(id)
	return done()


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


func t_explain():
	var id := await guest("Anu", {}, "5-6")
	for topic in ["care", "gate", "riding"]:
		var begin := func():
			match topic:
				"care":
					core.begin_care("brush")
				"gate":
					core.lead_horse_to("arena")
				_:
					core.start_course("pony")
		if topic == "gate":
			await with_horse_at("paddock")
		elif topic == "riding":
			solve(core)
			_until_location("arena")
			core.mount()
			await steps(0.2, 0.05)
			core.skip_explanation()     # the helmet has its own
			await steps(0.2, 0.05)
		begin.call()
		await steps(0.2, 0.05)
		if not expect(core.speaking().has("explain." + topic), "the first time of %s is not explained by voice" % topic):
			break
		var skip := named("common.next")
		if expect(skip.size() == 1, "explanation of %s: no button \"%s\" to skip it, the buttons are %s" % [topic, core.text("common.next"), buttons().map(name_of)]):
			expect(_picture_with(skip[0]), "explanation of %s: there is no picture of at least 64 pixels with it" % topic)
			await click(skip[0])
			expect(not core.speaking().has("explain." + topic), "explanation of %s: the voice goes on after skipping" % topic)
			expect(named("common.next").is_empty(), "explanation of %s: it stays on the screen after skipping" % topic)
		core.skip_explanation()
		if topic == "care":
			for i in 60:
				if core.care_stroke(true) >= 1.0:
					break
			await steps(0.2, 0.05)
			expect(core.begin_care("comb") and not core.speaking().has("explain.care"), "care is explained a second time")
			await steps(0.2, 0.05)
			expect(named("common.next").is_empty(), "the explanation of care is shown a second time")
	await remove_guest(id)
	return done()


# ---------------------------------------------------------------- read aloud

func t_read_names():
	for on in [true, false]:
		var id := await guest("Anu", {"read_aloud": on}, "5-6")
		await _names_read(on, "stall")
		core.pause()
		await step(0.05)
		await _names_read(on, "pause")
		core.pause_select("continue")
		var task := await _at_gate("the gate task")
		if task.is_empty():
			return done()
		core.skip_explanation()
		await _names_read(on, "gate")
		solve(core)
		await steps(0.2, 0.05)
		await _names_read(on, "arena")
		# The mouse: half a second in real time, as the player's hand rests.
		await hush()
		var b: Array = named("act.mount")
		if expect(not b.is_empty(), "no button to mount in the arena"):
			mouse_to(Vector2(5, 5))
			await step(0.02)
			mouse_to(b[0].get_global_rect().get_center())
			await tree().create_timer(0.2).timeout
			var early: bool = core.speaking().has("act.mount")
			await tree().create_timer(0.6).timeout
			expect(not early, "the name is read as soon as the mouse passes over the button")
			expect(core.speaking().has("act.mount") == on, "read-aloud %s: the mouse rests on the button and its name is %s" % [on, "not read" if on else "read"])
		await remove_guest(id)
	return done()


func _names_read(on: bool, where: String) -> void:
	await hush()
	var all := buttons().filter(func(b): return b.focus_mode != Control.FOCUS_NONE)
	expect(all.size() >= 3, "%s: too few buttons" % where)
	for b in all:
		if not is_instance_valid(b):
			return
		tree().root.gui_release_focus()
		b.grab_focus()
		var said: Array = core.speaking().map(func(k): return norm(core.text(k)))
		if on:
			expect(said == [name_of(b)] and name_of(b) != "", "%s: the button \"%s\" gets the focus and is heard as %s" % [where, name_of(b), said])
		else:
			expect(said.is_empty(), "%s: read-aloud is off but \"%s\" is read" % [where, name_of(b)])
	tree().root.gui_release_focus()
	await hush()


func t_speaker():
	for on in [true, false]:
		var id := await guest("Anu", {"read_aloud": on}, "7-9")
		var task := await _at_gate("the gate task")
		if task.is_empty():
			return done()
		core.skip_explanation()
		await hush()
		if await press_button(core.text("common.speaker"), "gate"):
			var said := await heard(20.0, func(k): return task["speech"].all(func(s): return k.has(s)))
			expect(task["speech"].all(func(s): return said.has(s)), "read-aloud %s: the speaker button reads %s, the task is %s" % [on, said, task["speech"]])
		solve(core)
		await remove_guest(id)
	return done()


# ---------------------------------------------------------------- the parent

func _gate_numbers() -> Array:
	var re := RegEx.create_from_string("([6-9])\\s*×\\s*([6-9])")
	for t in words():
		var m := re.search(t)
		if m != null:
			return [int(m.get_string(1)), int(m.get_string(2))]
	return []


func _open_by_gear(right: bool) -> void:
	if not await press_button(core.text("parent.title"), "the gear"):
		return
	var n := _gate_numbers()
	if not expect(not n.is_empty(), "the parent gate shows no multiplication: %s" % [words()]):
		return
	var said := await heard(1.0)
	expect(not said.any(func(k): return k.begins_with("num.")), "the parent's task is read aloud: %s" % [said])
	var f := field("the parent gate")
	if f != null:
		await write_in(f, str(n[0] * n[1] + (0 if right else 1)))
		await press_key(KEY_ENTER)


## The button with this name that stands nearest under a text.
func _under(title: String, name: String) -> Control:
	var from := ui.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and norm(l.text) == norm(title))
	if not expect(not from.is_empty(), "the settings have no \"%s\"" % title):
		return null
	var y: float = from[0].get_global_rect().position.y
	var all := ui.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and name_of(b) == norm(name) and b.get_global_rect().position.y > y)
	all.sort_custom(func(a, b): return a.get_global_rect().position.y < b.get_global_rect().position.y)
	return all[0] if expect(not all.is_empty(), "under \"%s\" there is no button \"%s\"" % [title, name]) else null


func t_parent():
	var id := await guest("Anu", {"read_aloud": true}, "5-6")
	await _open_by_gear(false)
	expect_eq(core.screen(), "farm", "the screen after a wrong answer")
	await _open_by_gear(true)
	if not expect_eq(core.screen(), "settings", "the screen after the right answer"):
		return done()
	for change in [["settings.age_group", "age.7-9", "age_group", "7-9"], ["settings.letter_case", "case.upper", "letter_case", "upper"],
			["settings.letter_case", "case.lower", "letter_case", "lower"], ["settings.read_aloud", "settings.off", "read_aloud", false],
			["settings.graphics", "gq.low", "graphics_quality", "low"], ["settings.graphics", "gq.medium", "graphics_quality", "medium"],
			["settings.fullscreen", "settings.off", "fullscreen", false], ["settings.fullscreen", "settings.on", "fullscreen", true]]:
		var b := _under(core.text(change[0]), core.text(change[1]))
		if b != null:
			await click(b)
			expect(core.settings()[change[2]] == change[3], "pressing %s under %s leaves %s" % [core.text(change[1]), core.text(change[0]), core.settings()[change[2]]])
	var sliders := ui.find_children("*", "Slider", true, false).filter(func(s): return s.is_visible_in_tree())
	if expect_eq(sliders.size(), 3, "volume sliders"):
		for i in 3:
			var k: String = ["volume_music", "volume_sfx", "volume_voice"][i]
			var before: float = core.settings()[k]
			await scroll_to(sliders[i])
			sliders[i].grab_focus()
			await press_key(KEY_LEFT)
			expect(core.settings()[k] < before, "the slider for %s does not change it" % core.text("settings." + k))
	var path := ui.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and l.text.contains(core.save_dir()))
	if expect(not path.is_empty(), "the full path of the save folder is not in the settings"):
		await scroll_to(path[0])
		expect(in_view(path[0]), "the path of the save folder is cut off")
	await press_button(core.text("common.close"), "settings")
	expect_eq(core.screen(), "farm", "the screen after closing the settings")
	expect_eq(core.profile()["age_group"], "7-9", "the age group after closing the settings")
	await remove_guest(id)
	return done()


func t_delete():
	var id := await guest("Anu")
	var file := profile_file(core.save_dir(), "Anu")
	open_settings(core)
	await step(0.05)
	for sure in [false, true]:
		var row := ui.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and l.text.begins_with("Anu"))
		if not expect(not row.is_empty(), "the player Anu is not in the settings"):
			return done()
		var b := _under(row[0].text, core.text("settings.delete"))
		if b == null:
			return done()
		await click(b)
		await see(core.text("confirm.delete"), "deleting")
		expect(FileAccess.file_exists(file), "the file is gone before the parent has confirmed")
		await press_button(core.text("confirm.yes" if sure else "confirm.no"), "deleting")
		expect(FileAccess.file_exists(file) != sure, "after \"%s\" the file is %s" % [core.text("confirm.yes" if sure else "confirm.no"), "still there" if sure else "gone"])
	expect(not FileAccess.file_exists(file + ".bak"), "the backup is still there")
	_shared["guest"] = ""
	core.close_settings()
	await step(0.05)
	expect(buttons_named("Anu").is_empty(), "the deleted player is still on the start screen")
	return done()
