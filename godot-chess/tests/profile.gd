extends SceneTree
const Profile = preload("res://scripts/profile.gd")
var count := 0
var failed := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, desc: String):
	count += 1
	if not ok:
		failed += 1
		push_error(desc)


func run():
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m._action("classic")
	m.prefs.motion = false
	m._preferences(false)
	var path = "user://test-profile-%s/" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(path)
	var file = path + "player.json"
	m.profile.open(file)
	m._action("profile")
	check(m.hud.dialog == "profile" and m.hud.controls.medal_3.disabled, "Unmet medals locked")
	m.hud.name_entry.text = "하늘별 23"
	m.hud.name_entry.text_changed.emit(m.hud.name_entry.text)
	m._action("avatar_2")
	check(m.hud.name_entry.text == "하늘별 23", "Draft retained on changes")
	m._action("profile_save")
	var p = Profile.new()
	p.open(file)
	check(p.nickname == "하늘별 23" and p.avatar == 2, "Profile reload")
	check(Profile.clean_name("하늘\n별[내]") == "하늘별내", "Sanitize")
	check(
		Profile.card({"name": 3, "rating": -1000, "avatar": "x", "title": 888}) == Profile.card({}),
		"Discard malformed identity"
	)
	m._action("profile")
	m.hud.draft_name = "   "
	m._action("profile_save")
	check(m.hud.dialog == "profile" and m.profile.nickname == p.nickname, "Empty name blocked")
	m._action("back")
	var flat := Image.create_empty(75, 90, false, Image.FORMAT_RGB8)
	flat.fill(Color("70caba"))
	for ext in ["png", "jpg"]:
		if ext == "png":
			flat.save_png(path + "pic.png")
		else:
			flat.save_jpg(path + "pic.jpg")
		m._action("profile")
		m._photo_selected(path + "pic." + ext)
		check(
			m.hud.pending_image and m.hud.pending_image.get_size() == Vector2i(256, 256),
			"Photo prepared " + ext
		)
		m._action("profile_save")
		p = Profile.new()
		p.open(file)
		check(p.avatar == -1 and p.portrait and p.public_card().avatar == 0, "Private photo")
	check(p.public_card().keys().size() == 4, "Only name, emblem, title and Elo are shared")
	var s = m.session
	s.local(0)
	for pair in [[12, 28], [52, 36], [6, 21], [57, 42], [5, 26], [62, 45], [4, 6], [45, 28]]:
		s.submit(pair[0], pair[1])
	check(2 in m.profile.medals and 3 in m.profile.medals, "Capture and castle")
	s.action("resign")
	m.profile.finish(s)
	check(m.profile.matches == 1 and 1 in m.profile.medals, "Game counted once")
	m._action("home")
	m._action("profile")
	m._action("medal_3")
	m._action("profile_save")
	check(m.profile.title == 3, "Equip earned title")
	for day in range(1234, 1241):
		m.profile.solve(day)
		m.profile.solve(day)
	p = Profile.new()
	p.open(file)
	check(p.puzzles == 7 and p.streak == 7 and 9 in p.medals, "Streak and duplicate guard")
	p.solve(1242)
	check(p.streak == 1 and p.puzzles == 8, "Broken streak")
	p.solve(1233)
	check(p.streak == 1 and p.puzzles == 8, "Past day cannot be repeated")
	for name in ["player.json", "pic.png", "pic.jpg", "portrait.png"]:
		DirAccess.remove_absolute(path + name)
	DirAccess.remove_absolute(path)
	print("Profile ", count - failed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
