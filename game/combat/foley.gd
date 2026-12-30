extends Node
## Original one-shot effects. Synthesize once so the audio thread only plays PCM.
const RATE := 24000
const POOL := 8
const TYPES := ["swipe", "strike", "heavy", "dash", "warn", "hurt", "break"]
var sounds := {}
var voices: Array[AudioStreamPlayer] = []
var volume := 1
var _cursor := 0


func _ready() -> void:
	for key in TYPES:
		sounds[key] = _render(key)
	for i in POOL:
		var player := AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)


func play(key: String, pitch := 1.0) -> void:
	if volume == 0:
		return
	var v := voices[_cursor]
	_cursor = (_cursor + 1) % POOL
	v.stream = sounds[key]
	v.pitch_scale = pitch
	v.volume_db = (-9.0 if volume == 1 else -4.0) - (3 if key == "swipe" else 0)
	v.play()


func stop() -> void:
	for voice in voices:
		voice.stop()


func _render(key: String) -> AudioStreamWAV:
	var duration: float = {"dash": 0.21, "swipe": 0.14, "strike": 0.15, "heavy": 0.29,
			"warn": 0.26, "hurt": 0.19, "break": 0.46}[key]
	var random := RandomNumberGenerator.new()
	random.seed = key.hash()
	var count := int(RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	var last := 0.0
	for i in count:
		var t := float(i) / RATE
		var phase := t / duration
		var noise := random.randf_range(-1, 1)
		low = lerpf(low, noise, 0.19)
		var out := 0.0
		if key in ["swipe", "dash"]:
			var peak := exp(-42 * pow(phase - 0.34, 2))
			out = (low * 1.7 + (noise - last) * 0.12) * peak
			out += 0.17 * sin(TAU * (750 - 245 * phase) * t) * peak
		elif key == "warn":
			out = (sin(t * 4867) * 0.35 + sin(t * 9171) * 0.14 + low) * exp(-t * 14)
		else:
			var bass := 65.0 if key in ["heavy", "break"] else 106.0
			out = sin(TAU * (bass * t + 1.37 * (1 - exp(-t * 92)))) * 0.75 * exp(-phase * 5)
			out += noise * 0.54 * exp(-t * 116) + low * exp(-phase * 4)
			if key != "hurt":
				out += (sin(t * 8127) + sin(t * 14790)) * 0.18 * exp(-t * 24)
			if key == "break":
				out += 0.49 * low * sin(phase * 18) * (1 - phase)
		last = noise
		var env := minf(1, t * 1700) * minf(1, (1 - phase) * 12)
		data.encode_s16(i * 2, roundi(clampf(out * env, -1, 1) * 30000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
