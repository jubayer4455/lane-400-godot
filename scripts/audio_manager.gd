extends Node
# Bengali Voice MP3 Manager + Procedural Old Dhaka Rain & Full SFX Synthesizer (Godot 4.8)

signal voice_started(voice_id: String)
signal voice_finished

var muted := false
var voice_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var ambient_player: AudioStreamPlayer
var rain_player: AudioStreamPlayer
var current_voice_id := ""
var traffic_timer := 0.0

func _ready() -> void:
	voice_player = AudioStreamPlayer.new()
	voice_player.volume_db = 2.0
	add_child(voice_player)
	voice_player.finished.connect(_on_voice_done)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -3.0
	add_child(sfx_player)

	ambient_player = AudioStreamPlayer.new()
	ambient_player.volume_db = -12.0
	add_child(ambient_player)

	rain_player = AudioStreamPlayer.new()
	rain_player.volume_db = -18.0
	add_child(rain_player)
	_start_rain_loop()

func _process(delta: float) -> void:
	if muted or not GameState.started or GameState.ending_active:
		return
	traffic_timer += delta
	if traffic_timer >= 9.5:
		traffic_timer = 0.0
		var r := randf()
		if r < 0.35:
			_play_on(ambient_player, "bell", -10.0)
		elif r < 0.62:
			_play_on(ambient_player, "horn", -13.0)
		elif r < 0.78:
			_play_on(ambient_player, "bus_horn", -12.0)

func _start_rain_loop() -> void:
	var rate := 22050
	var count := rate * 2
	var data := PackedByteArray()
	data.resize(count * 2)
	var lp := 0.0
	for i in count:
		var white := randf_range(-1.0, 1.0)
		lp = lp * 0.84 + white * 0.16
		var sample := int(clampf(lp * 18000.0, -32767.0, 32767.0))
		data.encode_s16(i * 2, sample)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	rain_player.stream = wav
	rain_player.play()

func set_rain_intensity(ratio: float) -> void:
	var base := -20.0 + clampf(ratio, 0.0, 1.0) * 6.0
	if current_voice_id != "":
		base -= 6.0
	rain_player.volume_db = base

func set_muted(flag: bool) -> void:
	muted = flag
	AudioServer.set_bus_mute(0, muted)

func play_voice(voice_id: String, speaker_name: String = "") -> void:
	stop_voice()
	if voice_id == "":
		return
	var path := "res://assets/audio/%s.mp3" % voice_id
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path)
	if stream == null:
		emit_signal("voice_finished")
		return
	current_voice_id = voice_id
	if speaker_name != "":
		GameState.unlock_voice(voice_id, speaker_name)
	rain_player.volume_db = -24.0
	voice_player.stream = stream
	voice_player.play()
	emit_signal("voice_started", voice_id)

func stop_voice() -> void:
	if voice_player.playing:
		voice_player.stop()
	current_voice_id = ""
	rain_player.volume_db = -18.0
	emit_signal("voice_finished")

func _on_voice_done() -> void:
	current_voice_id = ""
	rain_player.volume_db = -18.0
	emit_signal("voice_finished")

func play_sfx(kind: String) -> void:
	_play_on(sfx_player, kind, -3.0)

func _play_on(player: AudioStreamPlayer, kind: String, vol_db: float) -> void:
	if muted:
		return
	var rate := 22050
	var dur := 0.25
	var f0 := 520.0
	var f1 := 880.0
	var noise_mix := 0.0
	var dual_freq := 0.0
	match kind:
		"notify": dur = 0.28; f0 = 740.0; f1 = 1080.0
		"clue": dur = 0.45; f0 = 520.0; f1 = 980.0
		"blackout": dur = 0.48; f0 = 150.0; f1 = 36.0
		"rewind": dur = 0.72; f0 = 960.0; f1 = 120.0
		"switch": dur = 0.08; f0 = 260.0; f1 = 140.0
		"bell": dur = 0.36; f0 = 2220.0; f1 = 2160.0
		"morse": dur = 0.65; f0 = 960.0; f1 = 960.0
		"thunder": dur = 1.1; f0 = 85.0; f1 = 34.0; noise_mix = 0.88
		"shutter": dur = 0.09; f0 = 1600.0; f1 = 420.0; noise_mix = 0.92
		"footstep": dur = 0.06; f0 = 420.0; f1 = 180.0; noise_mix = 0.82
		"clink": dur = 0.14; f0 = 3150.0; f1 = 3420.0
		"glass": dur = 0.38; f0 = 2800.0; f1 = 900.0; noise_mix = 0.72
		"horn": dur = 0.22; f0 = 410.0; f1 = 405.0; dual_freq = 515.0
		"bus_horn": dur = 0.42; f0 = 185.0; f1 = 180.0; dual_freq = 233.0
		"siren": dur = 1.6; f0 = 580.0; f1 = 920.0
		"bark": dur = 0.18; f0 = 320.0; f1 = 140.0; noise_mix = 0.25
		"birds": dur = 0.55; f0 = 1950.0; f1 = 2580.0
	var count := int(rate * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var phase2 := 0.0
	var lp := 0.0
	for i in count:
		var t := float(i) / float(max(count, 1))
		var freq := lerpf(f0, f1, t)
		if kind == "siren":
			freq = 580.0 + absf(sin(t * PI * 3.0)) * 340.0
		phase += TAU * freq / float(rate)
		var tone := sin(phase)
		if dual_freq > 0.0:
			phase2 += TAU * dual_freq / float(rate)
			tone = (tone + sin(phase2)) * 0.5
		if kind == "morse":
			tone *= (1.0 if int(t * 9.0) % 2 == 0 else 0.0)
		var w := randf_range(-1.0, 1.0)
		lp = lp * 0.75 + w * 0.25
		var env := (1.0 - t) * (1.0 - t)
		var mixed := lerpf(tone, lp * 1.4, noise_mix) * env * 0.55
		data.encode_s16(i * 2, int(clampf(mixed * 32767.0, -32767.0, 32767.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	player.volume_db = vol_db
	player.stream = wav
	player.play()
