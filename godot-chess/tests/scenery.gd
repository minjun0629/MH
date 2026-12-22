extends SceneTree
## Exercise lazy geometry creation, habitat switches and display settings.
var count := 0
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	count += 1
	if not ok:
		failures += 1
		push_error(label)


func run():
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.prefs.motion = false
	app._preferences(false)
	var hall = app.studio.room
	check(not hall.gallery, "Delay classic scenery on the battle title")
	app._action("classic")
	app._action("settings")
	var origin = app.studio.pieces[13]
	for i in [1, 2, 3, 4, 0, 4]:
		var key = "ambience_" + str(i)
		check(app.hud.controls.has(key), "Choice exists")
		app.hud.controls[key].pressed.emit()
		await process_frame
		check(hall.scenery.scene_id == i, "Scene selected")
		check(hall.gallery.visible == (i in [0, 2]), "One active background")
		check(app.studio.pieces[13] == origin, "Changing the setting preserves pieces")
		check(hall.scenery.world.is_inside_tree(), "Decoration installed")
		if i:
			check(hall.scenery.air.visible and hall.scenery.air.multimesh.instance_count > 0, "Particles")
			check(hall.scenery.air.drift.get_shader_parameter("speed") == 0., "Motion reduced")
	app._action("gfx_0")
	check(not hall.scenery.air.visible, "Basic quality")
	app._action("back")
	app._action("local")
	check(app.session.submit(12, 28), "Play e4")
	app._action("menu")
	app._action("settings")
	app._action("ambience_1")
	app._action("back")
	app._action("resume")
	check(app.session.game.b[28] == 1 and app.session.game.turn == -1, "Position preserved")
	app._home()
	app._action("war_title")
	check(not hall.visible, "Only active game visible")
	app._action("classic")
	check(hall.visible and hall.scenery.scene_id == 1, "Return to chosen background")
	print("Scenery ", count - failures, " passed, ", failures, " failed")
	quit(int(failures > 0))
