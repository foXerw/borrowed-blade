extends SceneTree
## No production slots are touched, even when run from an exported executable.
const Store = preload("res://run/save_store.gd")
var prefix := "user://qa-store-%d-%d/chime" % [OS.get_process_id(), Time.get_ticks_usec()]
var checks := 0
var failures := 0
var completed := 0


func _initialize() -> void:
	var store := Store.new(prefix, _valid_checkpoint)
	_round_trip(store)
	_recovery(store)
	_bad_input(store)
	_incompatible(store)
	_interruption(store)
	check(completed == 5, "all save test groups finished")
	if "--stress" in OS.get_cmdline_user_args():
		_stress(store)
		check(completed == 6, "stress run finished")
	check(store.clear() == OK, "test slots removed")
	check(DirAccess.remove_absolute(prefix.get_base_dir()) == OK, "test directory empty")
	print("Save store: %d checks / %d failures" % [checks, failures])
	quit(1 if failures else 0)


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)


func _valid_checkpoint(state: Dictionary) -> bool:
	return state.get("hp") is int and state.hp > 0 and state.hp <= 100 and state.get("seed") is int


func _sample(room: int) -> Dictionary:
	var rewards: Array[int] = [3, 5]
	return {
		"seed": 9007199254740993, "room": room, "hp": 81, "echo": &"rush",
		"desc": "钟楼", "rewards": rewards, "route": PackedInt32Array([2, 0, 1]),
		"stats": {"bonus": 1.25, "first": true, "optional": null}
	}


func _put(suffix: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(prefix + suffix, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _round_trip(store: Store) -> void:
	check(store.read_snapshot().is_empty() and store.last_error == OK, "new profile")
	var original := _sample(1)
	check(store.write(original) == OK and store.generation == 1, "first nested save")
	original.rewards.clear()
	var fresh := Store.new(prefix, _valid_checkpoint)
	var loaded := fresh.read_snapshot()
	check(loaded == _sample(1) and not fresh.recovered, "new store restores typed data")
	check(loaded.rewards.get_typed_builtin() == TYPE_INT and loaded.echo is StringName, "native types")
	check(loaded.seed is int and loaded.seed == 9007199254740993, "seed retains all 64-bit precision")
	loaded.stats.first = false
	check(store.read_snapshot() == _sample(1), "caller cannot mutate persisted data")
	_put(Store.SLOTS[0], PackedByteArray())
	check(store.read_snapshot() == _sample(1) and store.recovered, "first save has a mirror")
	_put(Store.SLOTS[1], PackedByteArray([1, 2]))
	check(store.read_snapshot().is_empty() and store.last_error == ERR_FILE_CORRUPT, "both truncated")
	check(store.write(_sample(2)) == ERR_FILE_CORRUPT, "no silent overwrite of damaged data")
	check(store.clear() == OK and store.generation == 0, "explicitly reset damaged slots")
	completed += 1


func _recovery(store: Store) -> void:
	for room in range(1, 5):
		check(store.write(_sample(room)) == OK and store.generation == room, "alternating commit")
	var bytes := FileAccess.get_file_as_bytes(prefix + Store.SLOTS[1])
	bytes[Store.HEADER_BYTES + 3] ^= 1
	_put(Store.SLOTS[1], bytes)
	check(store.read_snapshot() == _sample(3) and store.recovered, "restore previous on bit flip")
	check(store.write(_sample(5)) == OK and store.generation == 4, "replace damaged slot only")
	check(store.read_snapshot() == _sample(5) and not store.recovered, "healed pair")
	var permissive := Store.new(prefix)
	check(permissive.write({"hp": -2}) == OK, "fixture with valid checksum but invalid schema")
	check(store.read_snapshot() == _sample(5) and store.recovered, "semantic validation on read")
	check(store.clear() == OK, "reset")
	completed += 1


func _bad_input(store: Store) -> void:
	check(store.write(_sample(1)) == OK, "valid baseline")
	for bad in [{}, {"hp": 0, "seed": 42}, {"hp": "100", "seed": 42}, {"hp": 101, "seed": 42}]:
		check(store.write(bad) == ERR_INVALID_DATA, "invalid schema rejected")
	var nested := {}
	for i in 18:
		nested = {"child": nested}
	for value in [RefCounted.new(), _sample, INF, NAN, nested, "x".repeat(Store.MAX_BYTES)]:
		var bad := _sample(2)
		bad.extra = value
		check(store.write(bad) == ERR_INVALID_DATA, "invalid payload rejected")
	check(store.read_snapshot() == _sample(1) and store.generation == 1, "no generation spent on bad data")
	check(store.clear() == OK, "clear after rejected writes")
	completed += 1


func _incompatible(store: Store) -> void:
	check(store.write(_sample(1)) == OK, "valid old slot")
	var original := FileAccess.get_file_as_bytes(prefix + Store.SLOTS[1])
	var future := original.slice(0, original.size() - Store.HASH_BYTES)
	future.encode_u32(4, Store.FORMAT + 1)
	future.append_array(store._digest(future))
	_put(Store.SLOTS[1], future)
	check(store.read_snapshot().is_empty() and store.last_error == ERR_UNAVAILABLE, "protect future format")
	check(store.write(_sample(2)) == ERR_UNAVAILABLE, "no downgrade")
	check(store.clear() == ERR_UNAVAILABLE, "no deletion of incompatible saves")
	_put(Store.SLOTS[1], original)
	check(store.clear() == OK, "clear after restoring compatible file")
	completed += 1


func _interruption(store: Store) -> void:
	check(store.write(_sample(1)) == OK and store.write(_sample(2)) == OK, "two live slots")
	check(DirAccess.make_dir_absolute(prefix + Store.TEMP) == OK, "block temporary write")
	check(store.write(_sample(3)) != OK, "surface I/O failure")
	check(store.read_snapshot() == _sample(2) and store.generation == 2, "failed write preserves newest")
	check(DirAccess.remove_absolute(prefix + Store.TEMP) == OK, "unblock temporary write")
	_put(Store.TEMP, store._encode(_sample(3), 3))
	check(store.read_snapshot() == _sample(2), "power loss before rename ignores uncommitted data")
	check(store.clear() == OK, "clear every generation and temp")
	var fresh := Store.new(prefix)
	check(fresh.read_snapshot().is_empty() and fresh.last_error == OK, "no resurrection on next launch")
	check(fresh.clear() == OK, "idempotent clear")
	completed += 1


func _stress(store: Store) -> void:
	var samples: Array[int] = []
	var previous := {}
	var recoveries := 0
	for i in 500:
		var state := _sample(i)
		var start := Time.get_ticks_usec()
		var result := store.write(state)
		samples.append(Time.get_ticks_usec() - start)
		check(result == OK, "stress write %d" % i)
		var fresh := Store.new(prefix, _valid_checkpoint)
		check(fresh.read_snapshot() == state, "stress reload %d" % i)
		if result != OK or failures > 0:
			return
		if i % 7 == 1:
			var suffix: String = Store.SLOTS[fresh._active]
			var bytes := FileAccess.get_file_as_bytes(prefix + suffix)
			bytes[i % bytes.size()] ^= 8
			_put(suffix, bytes)
			check(fresh.read_snapshot() == previous and fresh.recovered, "stress recovery %d" % i)
			recoveries += 1
		else:
			previous = state
	samples.sort()
	print("500 writes, %d forced recoveries, median / p95 / max in us: %d / %d / %d" % [
		recoveries, samples[250], samples[475], samples[-1]])
	completed += 1
