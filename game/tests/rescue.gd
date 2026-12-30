extends "res://tests/combat.gd"
const Board = preload("res://levels/expedition.tscn")
const Trip = preload("res://run/journey.gd")


func _run() -> void:
	var folder := "user://testing/broken-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	var prefix := folder+"/probe"
	var trip := Trip.new(prefix)
	trip.begin(913,1)
	for slot in trip.store.SLOTS:
		var bad := FileAccess.open(prefix+slot,FileAccess.WRITE)
		bad.store_string("damaged")
		bad.close()
	level = Board.instantiate()
	level.trip = Trip.new(prefix)
	root.add_child(level)
	level.get_node("Sound").volume = 0
	await tick(6)
	check(level.page == "BROKEN" and level.cursor == 0,"non destructive default")
	check(level.trip.store.write(trip.profile) == ERR_FILE_CORRUPT, "refuse overwrite")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	await tick(6)
	check(level.page == "LOBBY" and level.trip.problem == OK, "confirmed recovery")
	var dir := DirAccess.open(folder)
	var files := dir.get_files()
	check(files.size()==2, "two copies")
	for path in files:
		check(path.contains("-damaged-") and FileAccess.get_file_as_string(folder+"/"+path)=="damaged","recoverable content")
		dir.remove(path)
	level.trip.begin(52,0)
	check(Trip.new(prefix).run.seed == 52,"progress writable again")
	level.trip.store.clear()
	DirAccess.remove_absolute(folder)
	print("Rescue: %d checks / %d failures" % [checks,failures])
	quit(1 if failures else 0)
