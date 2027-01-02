extends RefCounted
## Lamp 1 keeps the original filename. Each lamp and each archived story
## has its own pair of complete, validated Journal checkpoints.
const Journal = preload("res://run/story.gd")
const Store = Journal.Store
const COUNT := 3
var base: String
var lamps: Array[Journal] = []
var history: Array[String] = []
var recent := 0


static func path(prefix: String, index: int) -> String:
	return prefix if index == 0 else prefix+"-"+str(index+1)


func _init(prefix := Journal.PREFIX) -> void:
	base = prefix
	reload()


func reload() -> void:
	lamps.clear()
	recent = 0
	var newest := 0
	for i in COUNT:
		var file := path(base,i)
		var j := Journal.new(file)
		lamps.append(j)
		if j.generation:
			for suffix in Store.SLOTS:
				if FileAccess.file_exists(file+suffix):
					var stamp := FileAccess.get_modified_time(file+suffix)
					if stamp > newest:
						recent = i
						newest = stamp
	history.clear()
	var folder := DirAccess.open(base+"-archive")
	if folder:
		for name in folder.get_files():
			for suffix in Store.SLOTS:
				if not name.ends_with(suffix): continue
				var stem := name.trim_suffix(suffix)
				if stem.length()==16 and stem.is_valid_int() and not history.has(stem):
					history.append(stem)
		history.sort()
		history.reverse()


func archived(stamp: String) -> Journal:
	return Journal.new(base+"-archive/"+stamp) if stamp in history else null


func empty(index: int) -> bool:
	return index in range(COUNT) and lamps[index].problem==OK and lamps[index].generation==0


func unchanged(index: int) -> bool:
	var old := lamps[index]
	var fresh := Journal.new(path(base,index))
	return fresh.problem==old.problem and fresh.generation==old.generation and fresh.snapshot()==old.snapshot()


func copy_into(source: Journal, dest: int) -> Error:
	if not empty(dest) or source==null or source.problem!=OK or not source.generation:
		return ERR_INVALID_PARAMETER
	var data := source.store.read_snapshot()
	if source.store.last_error != OK: return source.store.last_error
	if source.store.generation!=source.generation or data!=source.snapshot(): return ERR_BUSY
	# Generation zero also rejects a slot another window just filled.
	return lamps[dest].store.write(data,0)


func shelve(index: int) -> Error:
	var current := lamps[index]
	if not current.generation or current.problem!=OK: return ERR_INVALID_PARAMETER
	if not unchanged(index): return ERR_BUSY
	var data := current.snapshot()
	var stamp := int(Time.get_unix_time_from_system()*1000000.0)
	var file := base+"-archive/%016d" % stamp
	var backup := Journal.new(file)
	var err := backup.store.write(data,0)
	if err!=OK: return err
	# Reopen through the same loader used by the game, including migrations.
	var check := Journal.new(file)
	if check.problem!=OK or check.recovered or not check.generation or check.snapshot()!=data:
		return ERR_FILE_CORRUPT
	if not unchanged(index): return ERR_BUSY
	return current.store.clear(current.generation,data)
