extends Node
## Original one-shot effects. Synthesize once so the audio thread only plays PCM.
const RATE := 24000
const POOL := 8
const TYPES := ["swipe", "strike", "heavy", "dash", "warn", "hurt", "break",
	"cue", "capture", "release", "impact", "bell", "tide", "skim", "anchor"]
static var _bank := {}
var sounds := _bank
var voices: Array[AudioStreamPlayer] = []
var volume := 1
var _cursor := 0


func _ready() -> void:
	if sounds.is_empty():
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
			"warn": 0.26, "hurt": 0.19, "break": 0.46, "cue": 0.14,
			"capture": 0.38, "release": 0.21, "impact": 0.40, "bell":0.87, "tide":0.28, "skim":0.36, "anchor":0.45}[key]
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
		elif key == "skim":
			var swell := sin(PI * phase)
			out = (low * 1.7 + noise * 0.08) * swell * (0.68 + 0.32*cos(92*t))
			out += 0.14 * sin(t*(6900.0-3600.0*phase)) * swell
		elif key == "anchor":
			var impact := t + 0.044 * (1.0-exp(-58.0*t))
			out = 0.78 * sin(357 * impact) * exp(-10*t) + noise * 0.47 * exp(-56*t)
			out += 1.35 * low * exp(-6*t) + 0.1 * sin(2430*t) * exp(-19*t)
		elif key == "tide":
			out = (low + 0.25 * sin(7193*t) + 0.2 * sin(9365*t)) * exp(-15*t)
			out += 0.14 * sin(t * (3550.0 + 27300*t)) * exp(-10*t)
		elif key == "bell":
			# Metal contact followed by the uneven resonances of a cracked bell.
			out = (noise * 0.46 + low) * exp(-88*t)
			out += (sin(t*1463) + sin(t*1454)) * 0.27 * exp(-4*t)
			out += (0.23*sin(3213*t) + 0.19*sin(4907*t) + 0.13*sin(7927*t))*exp(-9*t)
		elif key == "warn":
			out = (sin(t * 4867) * 0.35 + sin(t * 9171) * 0.14 + low) * exp(-t * 14)
		elif key == "cue":
			# A dry metal tick leads into the gold window.
			out = (0.3 * sin(11621 * t) + 0.15 * sin(18122 * t) + low) * exp(-42 * t)
		elif key == "capture":
			var glass := 0.32 * sin(t * 6933) + 0.21 * sin(t * 10023) + 0.11 * sin(t * 15600)
			out = glass * exp(-9 * t) + (noise * 0.4 + 0.4 * sin(t * 1000)) * exp(-68 * t)
			out += low * exp(-50 * pow(phase - 0.3, 2))
		elif key == "release":
			out = (1.9 * low + 0.15 * sin(t * (3400 + t * 16520))) * sin(PI * phase)
		elif key == "impact":
			out = 0.82 * sin(390 * t + 8.0 * (1 - exp(-92 * t))) * exp(-10 * t)
			out += (noise * 0.64 + sin(7913 * t) * 0.22) * exp(-47 * t) + low * exp(-6 * t)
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
