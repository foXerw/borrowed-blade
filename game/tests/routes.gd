extends "res://tests/combat.gd"
const Trip = preload("res://run/journey.gd")
const Board = preload("res://levels/expedition.tscn")


func _run() -> void:
	level = Board.instantiate()
	level.trip = Trip.new("")
	root.add_child(level)
	level.get_node("Sound").volume = 0
	var trip: Trip = level.trip
	await tick(5)
	for lang in ["en","zh_CN"]:
		TranslationServer.set_locale(lang)
		for pad in [true,false]:
			level.pad = pad
			trip.profile.unlocked = 4
			trip.begin(999999,4)
			trip.profile.catalog = 4095
			trip.run.hp = 30
			for page in ["LOBBY","OVERWRITE","ROUTE","CROSS","FALLEN","REWARD"]:
				level._show(page)
				await tick(2)
				for i in level.choices.size():
					var box: Rect2 = level.ui.rect(i)
					check(Rect2(0,0,320,160).encloses(box), page)
					for j in i:
						check(not box.intersects(level.ui.rect(j)), "independent pointer target")
					level._select(i)
					await tick(2)
			for k in 4:
				level.choices = [k*3,k*3+1,k*3+2,-1]
				level.ui.queue_redraw()
				await tick(2)
			trip.run.stage = 6
			level._show("ROUTE")
			await tick(2)
			level._show("CROSS")
			await tick(2)
			trip.finish(true)
			for page in ["RESULT","RECORDS","BOOK"]:
				level._show(page)
				await tick(2)
			for i in 12:
				level.book = i
				level.ui.queue_redraw()
				await tick(2)
			check(level.ui.overflows.is_empty(), "localized content fits")
	for id in 12:
		for txt in Words.STRINGS["D"+str(id)]:
			check(level.ui.font.width(txt) <= 182, "reward length " + txt)
	print("Routes: %d checks / %d failures" % [checks,failures])
	quit(1 if failures else 0)
