extends SceneTree
## Two independent owners of one profile. Never open or overwrite the player's slots.
const Journey = preload("res://run/journey.gd")
const Store = preload("res://run/save_store.gd")
const Bindings = preload("res://run/bindings.gd")
const Words = preload("res://ui/words.gd")
var folder := "user://qa-stale-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var checks := 0
var failures := 0
var completed := 0


func _initialize() -> void:
	_journey()
	_bindings()
	_preferences()
	check(completed == 3, "all stale profile groups completed")
	check(DirAccess.remove_absolute(folder) == OK, "all temporary data removed")
	print("Stale profiles: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",what)


func _journey() -> void:
	var prefix := folder + "/trip"
	var first := Journey.new(prefix)
	var stale := Journey.new(prefix)
	first.begin(12345, 1)
	for i in 7:
		first.enter(false)
		first.win(75, 0, 2, 2)
		if i < 6:
			first.choose(first.offers()[0])
			if first.run.room == "CROSS":
				first.arrive(0)
		check(first.problem == OK, "owner can keep advancing")
	var saved := first.profile.duplicate(true)
	var revision := first.store.generation
	check(saved.won == 1 and saved.unlocked == 2 and saved.catalog > 0, "progress to protect")
	stale.begin(5392, 0)
	check(stale.problem == ERR_BUSY, "stale new game rejected")
	stale.enter(false)
	check(stale.problem == ERR_BUSY, "second attempt cannot adopt revision without loading")
	var fresh := Journey.new(prefix)
	check(fresh.profile == saved and fresh.store.generation == revision, "no loss of history or unlocks")
	fresh.begin(919, 2)
	check(fresh.problem == OK and fresh.store.generation > revision, "explicit reload is writable")
	first.save()
	check(first.problem == ERR_BUSY and Journey.new(prefix).run.seed == 919, "nonempty stale profile rejected")
	check(fresh.store.clear() == OK, "remove test trip")
	completed += 1


func _bindings() -> void:
	var prefix := folder + "/keys"
	Bindings.install(prefix)
	var other := Store.new(prefix)
	var codes := Bindings.DEFAULTS.duplicate(true)
	codes[Bindings.Device.KEYBOARD][2] = KEY_U
	check(other.write({"version": 1, "codes": codes}, 0) == OK, "second window sets jump")
	var event := InputEventKey.new()
	event.physical_keycode = KEY_H
	event.pressed = true
	check(Bindings.bind(&"slash", Bindings.Device.KEYBOARD, event) == "SAVE_FAILED", "stale remap rejected")
	check(Bindings.problem == ERR_BUSY and Bindings.label(&"slash", false).is_empty(), "live map unchanged")
	check(Bindings.reset() == "SAVE_FAILED" and Bindings.problem == ERR_BUSY, "stale reset rejected")
	check(other.read_snapshot().codes == codes, "other window retains its bindings")
	Bindings.install(prefix)
	check(Bindings.label(&"jump", false) == "U", "reload other window's bindings")
	check(Bindings.bind(&"slash", Bindings.Device.KEYBOARD, event) == "BIND_SAVED", "fresh edit saved")
	check(Bindings.reset() == "BIND_SAVED", "reset still works for owner")
	Bindings.install("")
	completed += 1


func _preferences() -> void:
	var path := folder + "/broken.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("duel", "sound", [0, 1, 2])
	cfg.set_value("duel", "shake", {"wrong": true})
	cfg.set_value("duel", "lang", 100)
	cfg.set_value("duel", "assist", "false")
	check(cfg.save(path) == OK, "malformed but parseable preferences fixture")
	cfg.clear()
	check(cfg.load(path) == OK, "fixture loads without syntax errors")
	var prefs := Words.preferences(cfg)
	check(prefs == {"sound":1, "shake":1, "lang":"zh_CN", "assist":true}, "all wrong types get defaults")
	cfg.set_value("duel", "sound", -9)
	cfg.set_value("duel", "shake", 12)
	cfg.set_value("duel", "assist", false)
	cfg.set_value("duel", "lang", "en")
	prefs = Words.preferences(cfg)
	check(prefs == {"sound":0, "shake":2, "lang":"en", "assist":false}, "clamp levels, keep valid booleans")
	cfg.set_value("duel", "shake", [])
	prefs = Words.preferences(cfg)
	check(prefs == {"sound":0, "shake":1, "lang":"en", "assist":false}, "recover a single corrupt setting")
	check(DirAccess.remove_absolute(path) == OK, "remove preference fixture")
	completed += 1
