extends SceneTree
## Exercise the game's real Control nodes, mouse hit testing and keyboard routing.
## godot --headless --fixed-fps 30 -s tests/controls.gd
const Main := preload("res://main.tscn")
const TEST_DATA := "user://test-controls-"
var game
var checks := 0
var errors := 0
var state := TEST_DATA + str(OS.get_process_id())
var trace := false


func _initialize() -> void:
	trace = "--trace" in OS.get_cmdline_user_args()
	run.call_deferred()


func start_game() -> void:
	game = Main.instantiate()
	game._run.run_file = state+".dat"
	game._run.profile_path = state+".cfg"
	root.add_child(game)
	await frames(4)


func release_game() -> void:
	game.queue_free()
	await frames(4)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func check(ok: bool, what: String) -> bool:
	checks += 1
	if not ok:
		errors += 1
		push_error("FAIL %s (check %d)" % [what,checks])
	elif trace:
		print("✓ ",what)
	return ok


func click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion,true)
	await process_frame
	if trace:
		var under := root.gui_get_hovered_control()
		print("pointer ", at,"  ",under.get_path() if under else "(none)")
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.button_mask = (1 if button == MOUSE_BUTTON_LEFT else 2) if down else 0
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		root.push_input(ev,true)
		await process_frame
	await frames(2)


func press(code: Key) -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		root.push_input(ev,true)
		await process_frame
	await frames(2)


func center(node: Control) -> Vector2:
	return node.get_global_rect().get_center()


func settle() -> void:
	for i in 350:
		if game._phase != game.Phase.RESOLVE:
			break
		await process_frame
	check(game._phase != game.Phase.RESOLVE,"combat settles")


func run() -> void:
	seed(93731)
	await start_game()
	await check_game()
	game._run.discard()
	if FileAccess.file_exists(state+".cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(state+".cfg"))
	await release_game()
	print("controls: %d checks, %d errors" % [checks,errors])
	quit(0 if not errors else 1)


func check_game() -> void:
	check(game._phase == game.Phase.MENU,"opens on title")
	await click(Vector2(221,330))
	if not check(game._journal._page == "difficulty","title to difficulty"):
		return
	await click(Vector2(305,335))
	await frames(12)
	if not check(game._reward_overlay.visible and game._reward_ids.size() == 3,"starter options"):
		return
	check(game._run.difficulty == 1 and game._player.max_hp == 30,"standard mode")
	await press(KEY_TAB)
	check(game._run.rerolls == 1,"reroll consumes one")
	await frames(10)
	var chosen: StringName = game._reward_ids.front()
	await click(center(game._reward_cards.get_child(0)))
	check(game._selected_reward == chosen and not game._reward_confirm.disabled,"select card by mouse")
	await click(center(game._reward_confirm))
	check(chosen in game._owned_relics and game._reward_kind == game.RewardKind.FRAGMENT_CHOICE,"relic confirmed")
	await press(KEY_1)
	await press(KEY_ENTER)
	if not check(game._phase == game.Phase.MAP,"first map"):
		return
	check(game._fragments.size() == 1 and game._run.load_checkpoint().size() > 0,"initial autosave")
	await click(Vector2(128,586))
	check(game._fragment_overlay.visible,"map star opens")
	await click(Vector2(986,171))
	check(game._fragment_overlay.visible and not game._map._travel_tween,"star blocks underlying route")
	await click(Vector2(575,539))
	check(not game._fragment_overlay.visible,"map star closes on mouse click")
	await click(Vector2(133,525))
	await frames(10)
	check(game._arranging,"map inventory opens")
	await click(center(game._relics[0]))
	check(game._moving_slot == game._relics[0],"select occupied grid square")
	await click(center(game._relics[3]))
	check(game._relics[3].relic_id == chosen and game._relics[0].relic_id.is_empty(),"move relic")
	await click(center(game._bag_close))
	check(not game._arranging and not game._map_bag_blocker.visible,"close inventory")
	var save: Dictionary = game._run.load_checkpoint()
	if not check(not save.is_empty() and save.relics[3][0] == chosen,"slot order saved"):
		return
	await click(Vector2(1024,580))
	check(game._journal._page == "settings","map settings")
	await click(Vector2(513,325))
	check(game._run.speed == 2,"settings speed")
	await press(KEY_ESCAPE)
	await release_game()
	await start_game()
	check(game._run.speed == 2 and game._title._options.size() == 4,"boot with saved profile")
	await press(KEY_ENTER)
	if not check(game._phase == game.Phase.MAP and game._relics[3].relic_id == chosen,"continue from title"):
		return
	check(game._map.snapshot() == save.board and game._player.hp == save.stats.hp and game._fragments == save.fragments,"identical save after restore")
	await click(Vector2(987,169))
	await press(KEY_I)
	await press(KEY_V)
	await frames(22)
	if not check(game._phase == game.Phase.RELICS and game._map.current_room.floor_number == 1,"select route, block popups during travel"):
		return
	check(game._enemies.size() == 1 and game._enemies[0].enemy_id == &"bear_thrower","preview matches encounter")
	await click(center(game._hud.fast[3]))
	check(game._reserved.size() == 1,"quick slot reserves")
	await click(center(game._hud.fast[3]),MOUSE_BUTTON_RIGHT)
	check(game._reserved.is_empty(),"right click cancels")
	await click(center(game._hud.bag))
	await frames(8)
	check(game._bag_open and game._bag_blocker.visible,"battle bag opens")
	await click(center(game._relics[3]))
	check(game._reserved.size() == 1,"grid reserves")
	await click(center(game._relics[3]),MOUSE_BUTTON_RIGHT)
	await click(center(game._bag_close))
	check(not game._bag_open and game._reserved.is_empty(),"grid cancel and close")
	await click(center(game._hud.stars))
	await click(center(game._hud.buttons[0]))
	check(game._fragment_overlay.visible and game._turn == 1 and game._phase == game.Phase.RELICS,"combat star shields hotbar")
	await press(KEY_ESCAPE)
	await press(KEY_C)
	check(game._stats_panel.visible,"keyboard stats")
	await press(KEY_C)
	await click(center(game._hud.notes))
	await click(Vector2(540,324))
	await press(KEY_ESCAPE)
	check(game._run.speed == 3 and not game._heavy_button.disabled,"speed saves and combat input restored")
	var hp: int = game._player.hp
	var foe = game._enemies[0]
	await click(center(game._hud.buttons[3]))
	await settle()
	check(game._turn == 2 and game._player.hp == hp and game._run.blocked > 0 and foe.hp < foe.max_hp,"guard and counter")
	check(not game._action_ready(&"guard"),"guard cooldown")
	await press(KEY_F)
	check(game._turn == 2 and game._phase == game.Phase.RELICS,"cooldown blocks another guard")
	await click(center(game._heavy_button))
	await settle()
	if game._phase == game.Phase.RELICS:
		await press(KEY_Q)
		await settle()
	check(game._run.wins == 1 and game._run.coins == 6,"first victory")
	while game._reward_overlay.visible:
		await press(KEY_2)
		await press(KEY_ENTER)
	check(game._phase == game.Phase.MAP and game._run.load_checkpoint().floor == 1,"post-combat checkpoint")
	await release_game()
	await start_game()
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	if not check(game._training,"training reachable when a save exists"):
		return
	await press(KEY_R)
	await settle()
	check(game._turn == 2 and game._ultimate_used,"training ultimate")
	check(game._training_damage_total > 0 and game._run.load_checkpoint().floor == 1,"training leaves adventure untouched")
	await click(center(game._training_controls.get_child(1)))
	check(game._modal.visible,"training catalogue")
	await press(KEY_ESCAPE)
	check(not game._modal.visible,"training modal dismisses")
