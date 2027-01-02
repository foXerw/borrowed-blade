extends RefCounted
## A complete checkpoint per file. Only committed generations participate in reads.
const SLOTS := [".a.sav", ".b.sav"]
const TEMP := ".tmp"
const MAGIC := 0x4d494843 # CHIM, little endian
const FORMAT := 1
const HEADER_BYTES := 16 # Magic, format, signed 64-bit generation.
const HASH_BYTES := 32
const MAX_BYTES := 512 * 1024

var last_error: Error = OK
var generation := 0
var recovered := false
var _active := 0
var _prefix: String
var _validate: Callable


func _init(prefix: String = "user://chime", validate: Callable = Callable()) -> void:
	_prefix = prefix
	_validate = validate


func read_snapshot() -> Dictionary:
	last_error = OK
	generation = 0
	recovered = false
	_active = 0
	var newest := {}
	var damaged := false
	for i in SLOTS.size():
		var record := _read_file(_prefix + SLOTS[i])
		match record.error:
			ERR_FILE_NOT_FOUND:
				continue
			ERR_FILE_CORRUPT:
				damaged = true
				continue
			OK:
				if record.generation > generation:
					_active = i
					generation = record.generation
					newest = record.snapshot
			_:
				# A newer program or an unreadable slot must never be rolled back silently.
				last_error = record.error
				generation = 0
				return {}
	if damaged:
		recovered = generation > 0
		if not recovered:
			last_error = ERR_FILE_CORRUPT
	return newest


func write(snapshot: Dictionary, expected_generation := -1, expected_data := {}) -> Error:
	if not _valid(snapshot):
		return _fail(ERR_INVALID_DATA)
	var current := read_snapshot()
	if last_error != OK:
		return last_error
	# A previously opened window may still hold an older, otherwise valid profile.
	if expected_generation >= 0 and generation != expected_generation:
		return _fail(ERR_BUSY)
	# An archived lamp can be reused, starting its generation count over.
	if not expected_data.is_empty() and current != expected_data:
		return _fail(ERR_BUSY)
	if generation == 0x7fffffffffffffff:
		return _fail(ERR_OUT_OF_MEMORY)
	var next := generation + 1
	var bytes := _encode(snapshot, next)
	if bytes.size() > MAX_BYTES:
		return _fail(ERR_INVALID_DATA)
	var directory := _prefix.get_base_dir()
	if not directory.is_empty() and not DirAccess.dir_exists_absolute(directory):
		var result := DirAccess.make_dir_recursive_absolute(directory)
		if result != OK:
			return _fail(result)
	var target := 0 if generation == 0 else 1 - _active
	var err := _commit(bytes, target, next)
	if err != OK:
		return _fail(err)
	generation = next
	_active = target
	# Mirror the first checkpoint too. One verified copy already means a successful save.
	recovered = next == 1 and _commit(bytes, 1, next) != OK
	return OK


func archive_damaged() -> Error:
	read_snapshot()
	if last_error != ERR_FILE_CORRUPT:
		return ERR_INVALID_DATA
	var archive := _prefix + "-damaged-" + str(int(Time.get_unix_time_from_system()))
	for slot in SLOTS:
		var source: String = _prefix + slot
		if FileAccess.file_exists(source):
			var backup: String = archive + slot
			if FileAccess.file_exists(backup):
				return ERR_ALREADY_EXISTS
			var err := DirAccess.copy_absolute(source,backup)
			if err != OK:
				return err
	return clear(0)


func clear(expected_generation := -1, expected_data := {}) -> Error:
	var current := read_snapshot()
	if last_error != OK and last_error != ERR_FILE_CORRUPT:
		return last_error
	if expected_generation >= 0 and generation != expected_generation:
		return _fail(ERR_BUSY)
	if not expected_data.is_empty() and current != expected_data:
		return _fail(ERR_BUSY)
	# Delete the backup before the current generation. An interrupted clear must
	# leave either the latest checkpoint or no progress, never an older checkpoint.
	for suffix in [TEMP, SLOTS[1 - _active], SLOTS[_active]]:
		var path: String = _prefix + suffix
		if FileAccess.file_exists(path):
			var err := DirAccess.remove_absolute(path)
			if err != OK:
				return _fail(err)
	generation = 0
	last_error = OK
	recovered = false
	return OK


func _fail(err: Error) -> Error:
	last_error = err
	return err


func _commit(bytes: PackedByteArray, target: int, next: int) -> Error:
	var temp := _prefix + TEMP
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(bytes)
	file.flush()
	var err := file.get_error()
	file.close()
	if err != OK:
		return err
	var check := _read_file(temp)
	if check.error != OK:
		return check.error
	if check.generation != next:
		return ERR_FILE_CORRUPT
	return DirAccess.rename_absolute(temp, _prefix + SLOTS[target])


func _digest(bytes: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish()


func _encode(snapshot: Dictionary, revision: int) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(HEADER_BYTES)
	bytes.encode_u32(0, MAGIC)
	bytes.encode_u32(4, FORMAT)
	bytes.encode_s64(8, revision)
	bytes.append_array(var_to_bytes(snapshot))
	bytes.append_array(_digest(bytes))
	return bytes


func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": ERR_FILE_BAD_PATH if DirAccess.dir_exists_absolute(path) else ERR_FILE_NOT_FOUND}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": FileAccess.get_open_error()}
	var length := file.get_length()
	var bad := {"error": ERR_FILE_CORRUPT}
	if length <= HEADER_BYTES + HASH_BYTES or length > MAX_BYTES:
		return bad
	var bytes := file.get_buffer(length)
	file.close()
	if bytes.size() != length:
		return {"error": ERR_FILE_CANT_READ}
	var body := bytes.slice(0, length - HASH_BYTES)
	if body.decode_u32(0) != MAGIC or _digest(body) != bytes.slice(length - HASH_BYTES):
		return bad
	if body.decode_u32(4) != FORMAT:
		return {"error": ERR_UNAVAILABLE}
	var revision := body.decode_s64(8)
	if revision < 1:
		return bad
	# bytes_to_var never constructs saved objects. Preserve 64-bit seeds exactly.
	var snapshot = bytes_to_var(body.slice(HEADER_BYTES))
	if not snapshot is Dictionary or not _valid(snapshot):
		return bad
	return {"error": OK, "generation": revision, "snapshot": snapshot}


func _valid(snapshot: Dictionary) -> bool:
	if snapshot.is_empty() or not _plain(snapshot, 0):
		return false
	if _validate.is_null():
		return true
	return _validate.is_valid() and _validate.call(snapshot.duplicate(true)) == true


func _plain(value: Variant, depth: int) -> bool:
	if depth > 16:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME:
			return true
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_BYTE_ARRAY:
			return true
		TYPE_ARRAY:
			if value.get_typed_builtin() == TYPE_OBJECT:
				return false
			for item in value:
				if not _plain(item, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			if value.get_typed_key_builtin() == TYPE_OBJECT or value.get_typed_value_builtin() == TYPE_OBJECT:
				return false
			for key in value:
				if typeof(key) not in [TYPE_STRING, TYPE_STRING_NAME, TYPE_INT] or not _plain(value[key], depth + 1):
					return false
			return true
	return false
