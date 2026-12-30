extends RefCounted
## Remap primary inputs only. Arrow keys, stick, D-pad, Shift and menu actions stay intact.
const Store = preload("res://run/save_store.gd")
enum Device { KEYBOARD, MOUSE, PAD }
const ACTIONS := [&"move_left", &"move_right", &"jump", &"slash", &"evade", &"counter"]
const DEFAULTS := [
	[KEY_A, KEY_D, KEY_SPACE, KEY_J, KEY_K, KEY_L],
	[-1, -1, -1, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE],
	[-1, -1, JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER],
]
const MOUSE := {
	MOUSE_BUTTON_LEFT: "M1", MOUSE_BUTTON_RIGHT: "M2", MOUSE_BUTTON_MIDDLE: "M3",
	MOUSE_BUTTON_XBUTTON1: "M4", MOUSE_BUTTON_XBUTTON2: "M5",
}
const PAD := {
	JOY_BUTTON_A: "A", JOY_BUTTON_X: "X", JOY_BUTTON_B: "B", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
}
static var installed := false
static var problem: Error = OK
static var recovered := false
static var _store: Store
static var _expected_generation := 0
static var _codes: Array = DEFAULTS.duplicate(true)


static func install(prefix := "user://bindings") -> Error:
	installed = true
	# The desktop project only supplies keyboard events for these built-in actions.
	for action in [&"ui_accept", &"ui_cancel"]:
		var fallback := _event(Device.PAD, JOY_BUTTON_A if action == &"ui_accept" else JOY_BUTTON_B)
		if not InputMap.action_has_event(action, fallback):
			InputMap.action_add_event(action, fallback)
	_store = null if prefix.is_empty() else Store.new(prefix, _valid)
	var state := _store.read_snapshot() if _store else {}
	_expected_generation = _store.generation if _store else 0
	problem = _store.last_error if _store else OK
	recovered = _store != null and _store.recovered
	_apply(state.get("codes", DEFAULTS))
	return problem


static func _allowed(device: int, code: int) -> bool:
	match device:
		Device.KEYBOARD:
			return code == KEY_SPACE or (code >= KEY_0 and code <= KEY_9) or (
				code >= KEY_A and code <= KEY_Z and code not in [KEY_M, KEY_R])
		Device.MOUSE: return MOUSE.has(code)
		Device.PAD: return PAD.has(code)
	return false


static func _valid(state: Dictionary) -> bool:
	var matrix = state.get("codes")
	if state.get("version") != 1 or not matrix is Array or matrix.size() != DEFAULTS.size():
		return false
	for device in DEFAULTS.size():
		var line = matrix[device]
		if not line is Array or line.size() != ACTIONS.size():
			return false
		for i in ACTIONS.size():
			var code = line[i]
			if not code is int:
				return false
			if not editable(i, device):
				if code != -1:
					return false
			elif device == Device.MOUSE and code == -1:
				continue
			elif not _allowed(device, code) or line.count(code) != 1:
				return false
	return true


static func editable(row: int, device: int) -> bool:
	return row >= 0 and row < ACTIONS.size() and (device == Device.KEYBOARD or (
		row >= 2 and device in [Device.MOUSE, Device.PAD]))


static func _code(event: InputEvent, device: int) -> int:
	if device == Device.KEYBOARD and event is InputEventKey:
		return event.physical_keycode if event.physical_keycode else event.keycode
	if device == Device.MOUSE and event is InputEventMouseButton:
		return event.button_index
	if device == Device.PAD and event is InputEventJoypadButton:
		return event.button_index
	return -1


static func _event(device: int, code: int) -> InputEvent:
	if device == Device.KEYBOARD:
		var key := InputEventKey.new()
		key.physical_keycode = code
		return key
	if device == Device.MOUSE:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = code
		return mouse
	var button := InputEventJoypadButton.new()
	button.device = -1
	button.button_index = code
	return button


static func _apply(matrix: Array) -> void:
	_codes = matrix.duplicate(true)
	for i in ACTIONS.size():
		var action: StringName = ACTIONS[i]
		Input.action_release(action)
		for device in DEFAULTS.size():
			if not editable(i, device):
				continue
			for old in InputMap.action_get_events(action):
				if _allowed(device, _code(old, device)):
					InputMap.action_erase_event(action, old)
			var code: int = _codes[device][i]
			if code >= 0:
				InputMap.action_add_event(action, _event(device, code))


static func bind(action: StringName, device: int, event: InputEvent) -> String:
	var row := ACTIONS.find(action)
	if not editable(row, device):
		return "BIND_FIXED"
	var code := _code(event, device)
	if code == -1:
		return "BIND_DENIED"
	if not _allowed(device, code):
		return "BIND_FIXED"
	var next := _codes.duplicate(true)
	var previous: int = next[device].find(code)
	var swap := previous >= 0 and previous != row
	if swap:
		next[device][previous] = next[device][row]
	next[device][row] = code
	# Persist before replacing live inputs so a failed write leaves the usable map intact.
	problem = _store.write({"version": 1, "codes": next}, _expected_generation) if _store else OK
	if problem != OK:
		return "SAVE_FAILED"
	_expected_generation = _store.generation if _store else 0
	_apply(next)
	recovered = false
	return "BIND_CONFLICT" if swap else "BIND_SAVED"


static func reset() -> String:
	problem = _store.clear(_expected_generation) if _store else OK
	if problem != OK:
		return "SAVE_FAILED"
	_expected_generation = 0
	_apply(DEFAULTS)
	recovered = false
	return "BIND_SAVED"


static func display(row: int, device: int) -> String:
	if not editable(row, device):
		return "-"
	var code: int = _codes[device][row]
	match device:
		Device.MOUSE: return MOUSE.get(code, "-")
		Device.PAD: return PAD.get(code, "-")
	return "SPACE" if code == KEY_SPACE else String.chr(code)


static func label(action: StringName, pad: bool) -> String:
	if action == &"move":
		if pad or (_codes[0][0] == KEY_A and _codes[0][1] == KEY_D):
			return ""
		return (display(0, 0) + " " + display(1, 0)).replace("SPACE", "SP")
	var row := ACTIONS.find(action)
	var device := Device.PAD if pad else Device.KEYBOARD
	if not editable(row, device):
		return ""
	if _codes[device][row] != DEFAULTS[device][row]:
		return display(row, device).replace("SPACE", "SP")
	if not pad and _codes[Device.MOUSE][row] >= 0 and _codes[Device.MOUSE][row] != DEFAULTS[Device.MOUSE][row]:
		return display(row, Device.MOUSE)
	return ""
