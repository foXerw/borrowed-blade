extends "lastlight.gd"
const Shelf = preload("res://levels/lamp_shelf.tscn")
const Slots = preload("res://run/story_slots.gd")
const Book = preload("res://run/keepsakes.gd")
const Notes = preload("res://ui/keepsake_text.gd")
const Fixture = preload("gate_fixture.gd")
const Trials = preload("res://run/trials.gd")
const Screen = preload("res://ui/lamp_shelf.gd").Screen
var two: String
var three: String


func photo(label: String) -> void:
	if not capture or shots.has(label): return
	shots[label] = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(1280,720,Image.INTERPOLATE_NEAREST)
	test(img.save_png("user://m20-"+label+".png")==OK,"save "+label)


func _click(x: int,y: int) -> void:
	mouse(x,y,true)
	mouse(x,y,false)


func _shelf() -> void:
	if is_instance_valid(game):
		game.queue_free()
		await tick(4)
	game = Shelf.instantiate()
	game.prefix = prefix
	game.persist = false
	root.add_child(game)
	current_scene = game
	await tick(4)


func _fonts() -> void:
	var font := Type.new()
	test(Notes.PAGES.size()==34 and Book.PLACES.size()==34,"all pages")
	for id in 34:
		for text in Notes.PAGES[id]:
			test(text.split("|").size()==2,"two lines")
			for row in text.split("|"):
				test(font.width(row)<=252,"page width "+str(id)+" "+row)
				for ch in row: test(font.glyphs.has(ch),"page glyph "+ch)
	for pair in Notes.LINES.values():
		for line in pair:
			var s: String = line.replace("%d","3")
			test(font.width(s)<=300,"control width")
			for ch in s: test(font.glyphs.has(ch),"UI glyph "+ch)
	for lang in ["en","zh_CN"]:
		TranslationServer.set_locale(lang)
		for key in Book.PLACES:
			var word := tr_key(key)
			test(word!=key and font.width(word)+30<=190,"location fits "+key)
		test(font.width(tr_key("BK_PARTS") % [28,3,3])<=204,"counts fit")
		test(font.width(tr_key("BK_NAV")+"   ENTER "+tr_key("CONFIRM"))<=310,"legend fits")


func tr_key(key: String) -> String:
	return TranslationServer.translate(key)


func _clear_test() -> void:
	var slots := Slots.new(prefix)
	for j in slots.lamps: j.store.clear()
	for stamp in slots.history: slots.archived(stamp).store.clear()


func _pages() -> void:
	var j := Journal.new(prefix)
	j.begin()
	test(not Book.new(j).pages,"new book")
	for i in S.TABLE: j.advance()
	test(Book.new(j).pages==[0],"first bridge crossed")
	j.store.clear()
	for order in [[0,1,2],[1,0,2],[0,2,1],[1,2,0],[2,0,1],[2,1,0]]:
		j = Fixture.complete(prefix,test,order,7)
		var book := Book.new(j)
		test(book.main==27 and book.endings==0 and book.sides==3,"no ending leak")
		for id in 3:
			test(book.pages[8+id]==8+order[id],"actual shore order")
			test(j.city.begin_ending(id,7),"choose")
			test(id+31 not in Book.new(j).pages,"unseen ending locked")
			test(j.city.finish_ending() and Book.new(j).endings==id+1,"unlock after ending")
		test(Book.new(j).pages.size()==34,"complete")
		j.city.state.clear()
		j.foundry.state.clear()
		j.river.state.clear()
		for n in 3:
			j.sea.state.step = Journal.Sea.Step.INSPECT
			j.sea.state.stage = 2*(n+1)
			j.sea.state.isles = order.slice(0,n+1)
			test(Book.new(j).main==8+n and 8+order[n] not in Book.new(j).pages,"wait for proof")
			test(j.sea.collect(order[n]) and Book.new(j).main==9+n,"read evidence")
		j.store.clear()


func _fresh() -> void:
	game = Title.instantiate()
	game.persist = false
	root.add_child(game)
	current_scene = game
	await tick(3)
	tap(KEY_ENTER)
	await tick(5)
	game = current_scene
	test(game.scene_file_path=="res://levels/lamp_shelf.tscn","title entry")
	tap(KEY_ESCAPE)
	await tick(6)
	game = current_scene
	test(game.scene_file_path=="res://levels/front.tscn","back to title")
	await _shelf()
	test(game.targets==[0,1,2],"all empty")
	await photo("empty")
	button(JOY_BUTTON_DPAD_DOWN)
	button(JOY_BUTTON_A)
	await tick(5)
	var old := Journal.new(two)
	test(old.generation==1 and game.story.prefix==two,"lamp 2 started")
	test(not Journal.new(prefix).generation and not Journal.new(three).generation,"other lamps untouched")
	if game.story.panel=="pause": tap(KEY_ESCAPE)
	if game.story.talk: tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	await tick(5)
	test(game.story.panel=="pause" and game.story.options().has("BK_TITLE"),"pause returns to lamp shelf")
	await _shelf()
	_click(132,75)
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	test(game.notice=="BK_NONE","locked notes")
	tap(KEY_LEFT)
	tap(KEY_ENTER)
	await tick(5)
	test(game.story.journal.generation==Journal.new(two).generation and game.story.panel!="load","direct continue")
	Journal.new(two).store.clear()


func _full() -> void:
	var j := Fixture.complete(prefix,test,[2,0,1],7)
	for i in 3:
		test(j.city.begin_ending(i,7) and j.city.finish_ending(),"three mornings")
	test(j.city.begin_ending(2,7),"review")
	j.city.state.beat = Journal.Citadel.EPISODES[2].find("STONE")
	j.checkpoint()
	var data := j.store.read_snapshot()
	var version := j.generation
	await _shelf()
	test(game.books[0].code=="E03" and game.books[0].pages.size()==34,"M19 record")
	_click(193,149)
	test(game.screen==Screen.COPY and game.targets==[1,2],"copy choices")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	test(game.selected==2 and Journal.new(three).snapshot()==data,"copy entire v6 to third")
	test(not Journal.new(two).generation and Journal.new(prefix).generation==version,"no extra saves")
	var other := Journal.new(three)
	test(other.city.finish_ending(),"finish on copy")
	other.checkpoint()
	test(other.problem==OK and Journal.new(prefix).snapshot()==data,"independent forks")
	var side := Fixture.complete(two,test,[0,1,2],0)
	test(side.chapter.return_to_well(),"return to well")
	side.checkpoint()
	await _shelf()
	_click(132,40)
	await tick(4)
	await photo("lamps")
	test(game.books[1].code=="S01" and game.books[1].sides==0,"detour label")
	_click(193,149)
	test(game.notice=="BK_FULL" and game.screen==Screen.SHELF,"no overwrite")
	_click(116,149)
	test(game.screen==Screen.DIARY and game.page==33,"open last page")
	await tick(3)
	await photo("dawn")
	var pages: Array = game.books[0].pages
	for n in 34:
		tap(KEY_RIGHT)
		test(game.page==n,"page "+str(n))
		await tick(2)
		var id: int = pages[n]
		if id in [0,6,9,15,20,26,31,32]: await photo("note"+str(id))
	tap(KEY_F2)
	test(game.page==33 and TranslationServer.get_locale()=="en","language keeps page")
	button(JOY_BUTTON_DPAD_UP)
	test(game.page==30,"previous chapter")
	_click(game._page_x(15),97)
	test(game.page==15,"click bookmark")
	await tick(3)
	await photo("english")
	for i in 34:
		tap(KEY_RIGHT)
		await tick(2)
	tap(KEY_F2)
	button(JOY_BUTTON_B)
	test(game.screen==Screen.SHELF and j.store.read_snapshot()==data and j.store.generation==version,"read only")
	_click(129,79)
	tap(KEY_ENTER)
	await tick(9)
	test(game.story.tower.zone==5 and game.story.prefix==two,"side loaded")
	await _shelf()
	_click(137,40)
	tap(KEY_ENTER)
	await tick(18)
	var city = game.story.tower.activity.activity.activity.activity
	test(city.journal.city.moment()=="STONE" and city.journal.generation==version,"exact epilogue checkpoint")
	await _shelf()
	_click(132,40)
	_click(274,151)
	test(game.screen==Screen.STORE and game.action==0,"default cancel")
	tap(KEY_ENTER)
	test(Journal.new(prefix).snapshot()==data and game.slots.history.is_empty(),"cancel inert")
	_click(274,151)
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	test(game.slots.empty(0) and game.slots.history.size()==1,"verified archive")
	test(Trials.new(prefix,prefix+"-scores").unlocked==5,"third lamp opens all trials")
	_click(132,79)
	_click(274,151)
	_click(240,149)
	test(game.slots.history.size()==2 and game.slots.empty(1),"second archive")
	_click(228,149)
	test(game.screen==Screen.ARCHIVE,"open archive")
	tap(KEY_DOWN)
	await tick(3)
	await photo("archive")
	test(game.preview.code=="E03","browse previous")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	test(Journal.new(two).snapshot()==data and game.slots.history.size()==2,"restore to another slot")
	test(game.slots.copy_into(game.slots.lamps[1],2)!=OK,"reject occupied slot")


func _race() -> void:
	var book := Slots.new(prefix)
	var newer := Journal.new(two)
	newer.city.finish_ending()
	newer.checkpoint()
	test(book.copy_into(book.lamps[1],0)==ERR_BUSY and book.shelve(1)==ERR_BUSY,"stale source rejected")
	book.reload()
	var first := Journal.new(prefix)
	first.begin()
	test(book.copy_into(book.lamps[1],0)==ERR_BUSY and not book.unchanged(0),"stale target")
	book.reload()
	test(book.shelve(0)==OK,"put away new game")
	book.reload()
	test(book.copy_into(book.lamps[1],0)==OK,"reuse lamp")
	test(first.generation==Journal.new(prefix).generation,"same revision, different story")
	first.advance()
	test(first.problem==ERR_BUSY and Journal.new(prefix).snapshot()==newer.snapshot(),"stale writer rejected on lamp reuse")
	for suffix in Slots.Store.SLOTS:
		var f := FileAccess.open(prefix+suffix,FileAccess.WRITE)
		f.store_8(4)
		f.close()
		book.reload()
		if suffix==Slots.Store.SLOTS[0]: test(book.lamps[0].recovered,"fallback")
	test(not book.empty(0) and book.lamps[0].problem==ERR_FILE_CORRUPT,"bad slot not empty")
	test(book.copy_into(book.lamps[1],0)!=OK and book.shelve(0)!=OK,"keep unreadable files")
	test(Trials.new(prefix,prefix+"-scores").unlocked==5,"one corrupt lamp cannot hide other wins")


func _run() -> void:
	prefix = "user://testing/shelf-%d/story" % OS.get_process_id()
	two = Slots.path(prefix,1)
	three = Slots.path(prefix,2)
	Keys.install("")
	Words.install(false)
	capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	_clear_test()
	_fonts()
	_pages()
	if not failed: await _fresh()
	if not failed: await _full()
	if not failed: _race()
	if is_instance_valid(game): game.queue_free()
	await tick(5)
	_clear_test()
	OS.delay_msec(110)
	print("M20: %d checks / %d failures. %d shots." % [count,failed,shots.size()])
	quit(1 if failed else 0)
