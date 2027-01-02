extends Node2D
const Trials = preload("res://run/trials.gd")
const Room = preload("res://run/encounter.gd")
const Words = preload("res://ui/words.gd")
const Rune = preload("res://art/resonance.gd")
const Spar = preload("res://levels/sparring.tscn")
const ARENAS := [Spar,Spar,Spar,preload("res://levels/river_duel.tscn"),
	preload("res://levels/foundry_duel.tscn"),preload("res://levels/crown_duel.tscn")]
const CAST := ["","KEEPER","SA","RW","FS","KO"]
const NIGHT := Color("091226ed")
const STEEL := Color("344766")
const FAINT := Color("a7b9d8")
const IVORY := Color("fff6d7")
const GOLD := Color("ffca63")
const JADE := Color("7bf7e4")
const RED := Color("ff8d77")
const BACK := Rect2(4,1,76,19)
const LANG := Rect2(240,1,76,19)
const TIER := Rect2(8,133,98,21)
const OATH := Rect2(111,133,98,21)
const FIGHT := Rect2(214,133,98,21)
const ACTIONS := [Rect2(8,151,150,23),Rect2(162,151,150,23)]
var font := preload("res://ui/pixel_type.gd").new()
var nav := preload("res://ui/navigation.gd").new()
var painter := preload("res://art/speakers.gd").new(38,46)
var plates: Dictionary
var persist := true
var prefix := Trials.Journal.PREFIX
var records := Trials.PREFIX
var run: Trials
var pad := false
var focus := 0
var result := false
var activity
var clock := 0.0
var warning := 0.0
var leaving := false


func _ready() -> void:
	Words.install(persist)
	run = Trials.new(prefix,records)
	var art := preload("res://art/trial_cards.gd").new(38,46)
	plates = {-1:art.seal(),0:art.warden(),Trials.CIRCUIT:art.circuit()}
	pad = not Input.get_connected_joypads().is_empty()
	$Sound.volume = Words.preferences().sound if persist else 0
	_backdrop()


func _backdrop() -> void:
	var i := run.choice if run.available(run.choice) else 0
	if i == 2:
		$Court.set_tide_region(3)
	else:
		$Court.set_theme_index([0,3,0,0,1,2,3][i])


func _process(dt: float) -> void:
	clock += dt
	warning = maxf(0.0,warning-dt)
	queue_redraw()


func _launch() -> void:
	if not (result and run.continuing()) and not run.begin():
		warning = 0.5
		$Sound.play("warn")
		return
	result = false
	var i := run.next()
	activity = ARENAS[i].instantiate()
	activity.encounter = Room.new(run.room())
	var hud = activity.get_node("Interface/HUD")
	hud.persist = persist
	hud.leave_trial.connect(_restore.bind(false), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	activity.settled.connect(run.settle.bind(activity), CONNECT_ONE_SHOT)
	activity.finished.connect(_restore.bind(true), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	$Court.hide()
	$Sound.stop()
	set_process(false)
	queue_redraw()
	add_child(activity)
	if i == 1:
		var cords := preload("res://art/belltower_battle.gd").new()
		activity.add_child(cords)
		activity.move_child(cords,1)
	activity.set_process_input(false)
	activity.call_deferred("set_process_input",true)
	hud.pad = pad
	if not persist: activity.sound.volume = 0


func _restore(show_result: bool) -> void:
	if not activity: return
	pad = activity.hud.pad
	$Sound.volume = activity.sound.volume
	activity.sound.stop()
	var old = activity
	activity = null
	remove_child(old)
	old.queue_free()
	$Court.show()
	set_process(true)
	result = show_result
	focus = 0
	nav = preload("res://ui/navigation.gd").new()
	if result: $Sound.play("bell" if run.won else "warn")
	queue_redraw()


func _back() -> void:
	if result:
		result = false
		focus = 0
		$Sound.play("cue")
	else:
		leaving = true
		get_tree().change_scene_to_file("res://levels/front.tscn")


func _adjust(direction: int) -> void:
	warning = 0.0
	match focus:
		0:
			run.choice = posmod(run.choice+direction,7)
			_backdrop()
		1: run.tier = posmod(run.tier+direction,5)
		2: run.oath = posmod(run.oath+direction,3)
	$Sound.play("cue",0.9+0.06*run.choice)


func _click(p: Vector2) -> void:
	if BACK.has_point(p):
		_back()
	elif LANG.has_point(p):
		Words.toggle_locale(persist)
	elif result:
		if ACTIONS[0].has_point(p): _launch()
		elif ACTIONS[1].has_point(p): _back()
	elif FIGHT.has_point(p):
		_launch()
	elif TIER.has_point(p) or OATH.has_point(p):
		focus = 1 if TIER.has_point(p) else 2
		_adjust(-1 if p.x < (TIER if focus == 1 else OATH).get_center().x else 1)
	else:
		for i in 7:
			if Rect2(6+i*44,22,44,55).has_point(p):
				focus = 0
				_adjust(i-run.choice)
				return


func _input(event: InputEvent) -> void:
	if leaving or activity or not nav.accepts(event): return
	if event is InputEventMouseButton:
		pad = false
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_click(event.position)
		return
	if event is InputEventMouse: return
	pad = event is InputEventJoypadButton or event is InputEventJoypadMotion
	var x := int(event.is_action_pressed(&"ui_right"))-int(event.is_action_pressed(&"ui_left"))
	var y := int(event.is_action_pressed(&"ui_down"))-int(event.is_action_pressed(&"ui_up"))
	if event.is_action_pressed(&"language"):
		Words.toggle_locale(persist)
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"options"):
		_back()
	elif event.is_action_pressed(&"ui_accept") or (event is InputEventKey and event.is_action_pressed(&"slash")):
		if result and focus == 1: _back()
		else: _launch()
	elif (x or y) and result:
		focus = 1-focus
		$Sound.play("cue")
	elif y:
		focus = posmod(focus+y,3)
		$Sound.play("cue")
	elif x:
		_adjust(x)


func _text(s: String, x: int, y: int, ink := IVORY) -> void:
	var left := x - int(font.width(s)*0.5)
	font.write(self,s,left+1,y+1,NIGHT)
	font.write(self,s,left,y,ink)


func _button(rect: Rect2, s: String, active: bool, ink := GOLD) -> void:
	draw_rect(rect, Color("542f38") if active else NIGHT)
	draw_rect(rect,ink if active else STEEL,false)
	_text(s,roundi(rect.get_center().x),roundi(rect.get_center().y-6),ink if active else IVORY)


func _time(ticks: int) -> String:
	return "%.2fS" % (ticks/60.0)


func _image(index: int) -> Texture2D:
	if not run.available(index): return plates[-1]
	if plates.has(index): return plates[index]
	return painter.portrait(CAST[index],int(clock*60.0)+index*43)


func _draw() -> void:
	if activity or not run: return
	draw_rect(Rect2(0,0,320,180),Color("0809218a"))
	draw_rect(Rect2(0,0,320,20),NIGHT)
	_text(("B" if pad else "ESC")+" "+tr("BACK"),42,5,FAINT)
	_text(tr("PAD_LANG" if pad else "KB_LANG")+" "+tr("LANG"),278,5,JADE)
	var title := tr("TRIALS")
	if result: title = tr("WIN" if run.won else "FALLEN")
	for sign_x in [-1,1]:
		Rune.star(self,Vector2(160+sign_x*50,10),3,GOLD)
	_text(title,160,5,GOLD if not result or run.won else RED)
	if result: _results()
	else: _gallery()


func _gallery() -> void:
	var i := run.choice
	var open := run.available(i)
	for id in 7:
		var x := 28+44*id
		var selected := id == i
		var y := 25 if selected else 28
		var frame := (GOLD if focus == 0 else JADE) if selected else STEEL
		draw_rect(Rect2(x-21,y-2,42,50),NIGHT)
		draw_rect(Rect2(x-21,y-2,42,50),frame,false)
		draw_texture(_image(id),Vector2(x-19,y),Color.WHITE if selected else Color("dadbec"))
		if selected:
			Rune.star(self,Vector2(x,y-1),3+roundi(sin(clock*5)),GOLD)
		var mark := run.best(id)
		if mark:
			draw_rect(Rect2(x-5,y+40,11,9),NIGHT)
			Rune.star(self,Vector2(x,y+44),4,JADE if not mark.hits else GOLD)
	draw_rect(Rect2(8,78,304,52),NIGHT)
	var who := tr(Trials.NAMES[i]) if open else "???"
	_text("<   "+who+"   >",160,80,GOLD if focus == 0 else IVORY)
	if open:
		_text(tr("ET_HINT"+str(i)),160,96)
		var record := run.best(i)
		if record:
			_text(tr("ET_RECORD")+"  "+_time(record.ticks),83,114,JADE)
			_text(tr("ET_MIN")+"  "+str(record.hits),237,114,JADE)
		else:
			_text(tr("ET_EMPTY"),160,114,FAINT)
	else:
		var tip := tr("ET_GATE") if i >= 5 else tr("ET_LOCK") % i
		_text(tr("ET_READ") if run.story_error else tip,160,98,RED if warning else IVORY)
		for n in 5:
			Rune.star(self,Vector2(132+n*14,119),4,JADE if n < run.unlocked else STEEL)
	_button(TIER,"< "+tr("LEVEL") % run.tier+" >",focus == 1)
	_button(OATH,"< "+tr("O"+str(run.oath))+" >",focus == 2)
	_button(FIGHT,tr("PAD_ACCEPT" if pad else "KB_ACCEPT")+" "+tr("ET_START") if open else "---",open)
	draw_rect(Rect2(0,158,320,22),NIGHT)
	_text(tr("ET_MISS") if run.store.last_error != OK else tr("ET_PICK"),160,163,FAINT)


func _results() -> void:
	var chain := run.choice == Trials.CIRCUIT
	draw_rect(Rect2(8,25,180,100),NIGHT)
	draw_rect(Rect2(191,25,121,100),NIGHT)
	var heading := tr("ET_FIVE" if chain else "ET_SOLO")
	_text(heading+"   "+tr("LEVEL") % run.tier,98,29,GOLD)
	if chain:
		for j in 5:
			var y := 45+j*16
			var done := j < run.splits.size()
			var tone := FAINT if not done else (RED if j == run.splits.size()-1 and not run.won else IVORY)
			draw_rect(Rect2(11,y-1,174,14),Color("20304a") if done else Color("101c32"))
			_text(tr(Trials.NAMES[j+1]),57,y,tone)
			if done:
				var split := run.splits[j]
				_text(_time(split.ticks),126,y,tone)
				if not split.hits: Rune.star(self,Vector2(168,y+5),4,JADE)
				else: _text(str(split.hits),168,y,tone)
			else: _text("-",126,y,FAINT)
	else:
		draw_texture(_image(run.choice),Vector2(79,46))
		_text(tr(Trials.NAMES[run.choice]),98,100,IVORY)
	_text(tr("O"+str(run.oath)),252,29,GOLD)
	var stats := [_time(run.ticks),str(run.hits),str(run.counters)]
	for j in 3:
		_text(tr(["ET_TIME","ET_HITS","ET_CAST"][j]),225,50+17*j,FAINT)
		_text(stats[j],282,50+17*j,IVORY)
	if not run.hits and run.won: _text(tr("ET_CLEAN"),252,105,JADE)
	draw_rect(Rect2(8,128,304,20),NIGHT)
	var note := ""
	if run.continuing():
		note = tr("ET_NEXT")+"  "+tr(Trials.NAMES[run.next()])+"    "+tr("ET_LIFE")+" "+str(run.life)
		if run.held >= 0:
			var skill := preload("res://combat/echo_move.gd").new()
			skill.kind = run.held
			note += "    "+tr(skill.label())
	elif not run.won:
		note = tr("ET_HINT"+str(run.splits.back().foe))
	elif not run.saved:
		note = tr("ET_MISS")
	else:
		var record := run.best(run.choice)
		note = (tr("ET_NEW") if run.improved else tr("ET_RECORD"))+"   "+_time(record.ticks)+"    "+tr("ET_MIN")+"  "+str(record.hits)
	_text(note,160,132,JADE if run.won and run.saved else RED)
	var action := tr("ET_NEXT") if run.continuing() else tr("ET_FROM" if chain else "AGAIN")
	_button(ACTIONS[0],tr("PAD_ACCEPT" if pad else "KB_ACCEPT")+"  "+action if focus == 0 else action,focus == 0)
	_button(ACTIONS[1],tr("ET_LIST"),focus == 1)
