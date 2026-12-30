extends "res://tests/combat.gd"
const Front = preload("res://levels/front.tscn")


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	level = Front.instantiate()
	level.persist = false
	root.add_child(level)
	current_scene = level
	TranslationServer.set_locale("zh_CN")
	await tick(14)
	print("Title scene (ms) ",Time.get_ticks_msec())
	await snapshot("m4-title")
	tap(KEY_F2)
	await tick(4)
	check(level.tr("TITLE") == "BORROWED BLADE", "language switch")
	await snapshot("m4-en")
	if "--title" in OS.get_cmdline_user_args():
		quit()
		return
	tap(KEY_F2)
	var training: int = level.ITEMS.find("PRACTICE")
	for i in training:
		tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(level.picking, "select arena")
	for i in 8:
		var ev := InputEventJoypadMotion.new()
		ev.axis = JOY_AXIS_LEFT_Y
		ev.axis_value = 0.9
		level._input(ev)
	check(level.selected == 1, "one deflection")
	tap(KEY_DOWN)
	tap(KEY_DOWN)
	await tick(4)
	await snapshot("m4-select")
	tap(KEY_ENTER)
	await tick(6)
	level = current_scene
	check(level.theme_index == 3, "arena transition")
	tap(KEY_ESCAPE)
	tap(KEY_UP)
	check(level.hud.ROWS[level.hud.selected] == "HOME", "back item")
	tap(KEY_ENTER)
	await tick(6)
	check(current_scene.get_script() == preload("res://ui/front.gd"), "return to title")
	for i in 4:
		preload("res://levels/sparring.gd").next_theme = i
		change_scene_to_packed(Duel)
		await tick(6)
		var arena = current_scene
		arena.set_paused(false)
		check(arena.foe.state == Warden.Mode.WATCH, "idle entry")
		await snapshot("m4-world"+str(i))
		arena.foe.position.x = arena.hero.position.x + 31
		arena.foe.enter(Warden.Mode.TELL)
		arena.foe.frame = arena.foe.technique.tell_ticks - 5
		await tick(3)
		check(arena.foe.gold() and not arena.paused, "visible cue")
		await snapshot("m4-tell"+str(i))
		arena.sound.stop()
	OS.delay_msec(120)
	await tick(2)
	print("M4: %d checks / %d failures" % [checks,failures])
	quit(1 if failures else 0)
