extends Node

const RATE := 22050
var pool: Array[AudioStreamPlayer] = []

func _ready() -> void:
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		pool.append(p)

func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav

func _noise_burst(dur: float, decay: float, lp: float, gain: float, base: float = 1.0) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp_cur := 0.0
	var lp_a := 1.0 - lp
	for i in n:
		var noise := randf() * 2.0 - 1.0
		lp_cur = lp_a * lp_cur + lp * noise
		var t := float(i) / RATE
		var env := exp(-t * decay)
		var osc := sin(t * 2.0 * PI * base * (1.0 + 0.5 * exp(-t * 30.0)))
		s[i] = lp_cur * env * gain * 0.8 + osc * env * gain * 0.2
	return _make_wav(s)

func _tone(dur: float, freq: float, gain: float, decay: float = 8.0, vibrato: float = 0.0) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := freq * (1.0 + sin(t * 20.0) * vibrato)
		s[i] = sin(t * 2.0 * PI * f) * exp(-t * decay) * gain
	return _make_wav(s)

func play(stream: AudioStreamWAV, volume_db: float = 0.0) -> void:
	if stream == null:
		return
	for p in pool:
		if not p.playing:
			p.stream = stream
			p.volume_db = volume_db
			p.play()
			return
	var fresh := AudioStreamPlayer.new()
	add_child(fresh)
	fresh.stream = stream
	fresh.volume_db = volume_db
	fresh.play()
	fresh.finished.connect(fresh.queue_free)

var _shot_cache := {}
func shot(weapon: String, volume: float = 0.0) -> void:
	var key := "shot_" + weapon
	if not _shot_cache.has(key):
		var base: float = {"classic": 420.0, "sheriff": 300.0, "vandal": 340.0, "operator": 180.0, "blade": 900.0}.get(weapon, 400.0)
		var gain: float = {"classic": 0.5, "sheriff": 0.6, "vandal": 0.6, "operator": 0.75, "blade": 0.4}.get(weapon, 0.5)
		_shot_cache[key] = _noise_burst(0.28, 22.0, 0.5, gain, base)
	play(_shot_cache[key], volume)

var _click_cache := {}
func _click(tag: String, freq: float, dur: float, vol: float) -> void:
	if not _click_cache.has(tag):
		_click_cache[tag] = _tone(dur, freq, vol, 30.0)
	play(_click_cache[tag])

func bolt() -> void:
	_click("bolt1", 300.0, 0.08, 0.4)
	_click("bolt2", 220.0, 0.1, 0.4)

func reload_click() -> void:
	_click("reload1", 500.0, 0.05, 0.3)
	_click("reload2", 650.0, 0.05, 0.3)

func empty() -> void:
	_click("empty", 900.0, 0.05, 0.3)

func hitmarker(head: bool) -> void:
	if not _click_cache.has("hitmarker"):
		_click_cache["hitmarker"] = _tone(0.06, 1200.0, 0.3, 20.0)
	if not _click_cache.has("hitmarker_head"):
		_click_cache["hitmarker_head"] = _tone(0.09, 1700.0, 0.35, 14.0)
	play(_click_cache["hitmarker_head"] if head else _click_cache["hitmarker"])

func kill_sound() -> void:
	if not _click_cache.has("kill"):
		_click_cache["kill"] = _tone(0.12, 950.0, 0.32, 9.0)
	play(_click_cache["kill"])

func hurt() -> void:
	_click("hurt", 240.0, 0.12, 0.45)

var _beep_cache := {}
func spike_beep(rate: float) -> void:
	var tag := "beep" + str(rate)
	if not _beep_cache.has(tag):
		_beep_cache[tag] = _tone(0.08, 900.0 + rate * 100.0, 0.5, 14.0)
	play(_beep_cache[tag], -6.0)

func explosion() -> void:
	if not _click_cache.has("explosion"):
		_click_cache["explosion"] = _noise_burst(1.4, 3.5, 0.35, 0.85, 70.0)
	play(_click_cache["explosion"], 0.0)

func plant_start() -> void:
	_click("plant_start", 700.0, 0.12, 0.35)

func plant_done() -> void:
	if not _click_cache.has("plant_done"):
		_click_cache["plant_done"] = _tone(0.35, 700.0, 0.45, 4.0)
	play(_click_cache["plant_done"])

func defuse_tick() -> void:
	_click("defuse_tick", 1000.0, 0.05, 0.25)

func defuse_done() -> void:
	if not _click_cache.has("defuse_done"):
		_click_cache["defuse_done"] = _tone(0.4, 900.0, 0.4, 4.0)
	play(_click_cache["defuse_done"])

func whoosh(vol: float = 0.25) -> void:
	if not _click_cache.has("whoosh"):
		_click_cache["whoosh"] = _noise_burst(0.4, 6.0, 0.2, 0.5, 200.0)
	play(_click_cache["whoosh"], vol)

func smoke_sound() -> void:
	if not _click_cache.has("smoke"):
		_click_cache["smoke"] = _noise_burst(1.2, 3.0, 0.12, 0.5, 150.0)
	play(_click_cache["smoke"], -3.0)

func dash_sound() -> void:
	if not _click_cache.has("dash"):
		_click_cache["dash"] = _noise_burst(0.5, 8.0, 0.25, 0.55, 400.0)
	play(_click_cache["dash"], -2.0)

func ult_sound() -> void:
	if not _click_cache.has("ult"):
		_click_cache["ult"] = _tone(0.5, 500.0, 0.35, 3.0, 0.3)
	play(_click_cache["ult"])

func blind_sound() -> void:
	if not _click_cache.has("blind"):
		_click_cache["blind"] = _tone(0.3, 1100.0, 0.3, 4.0, 0.4)
	play(_click_cache["blind"])

func devour_sound() -> void:
	if not _click_cache.has("devour"):
		_click_cache["devour"] = _noise_burst(0.8, 4.0, 0.15, 0.35, 300.0)
	play(_click_cache["devour"])

func dismiss_sound() -> void:
	if not _click_cache.has("dismiss"):
		_click_cache["dismiss"] = _noise_burst(0.5, 5.0, 0.2, 0.45, 500.0)
	play(_click_cache["dismiss"])

func jump_sound() -> void:
	_click("jump", 300.0, 0.06, 0.15)

func land_sound() -> void:
	_click("land", 180.0, 0.07, 0.15)

func round_start() -> void:
	if not _click_cache.has("round_start"):
		_click_cache["round_start"] = _tone(0.3, 600.0, 0.3, 3.0)
	play(_click_cache["round_start"])

func victory() -> void:
	if not _click_cache.has("victory"):
		var seq := _tone(0.25, 520.0, 0.3, 2.0)
		play(seq)
		var seq2 := _tone(0.25, 700.0, 0.3, 2.0)
		await get_tree().create_timer(0.25).timeout
		play(seq2)
		var seq3 := _tone(0.5, 1040.0, 0.35, 1.5)
		await get_tree().create_timer(0.5).timeout
		play(seq3)

func defeat() -> void:
	if not _click_cache.has("defeat"):
		var seq := _tone(0.3, 300.0, 0.3, 2.0)
		play(seq)
		var seq2 := _tone(0.4, 200.0, 0.3, 2.0)
		await get_tree().create_timer(0.35).timeout
		play(seq2)

func click() -> void:
	_click("menu_click", 700.0, 0.06, 0.25)
