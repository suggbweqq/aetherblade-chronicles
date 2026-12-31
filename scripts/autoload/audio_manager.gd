extends Node
## Procedural audio synthesizer — zero copyrighted audio assets, crisp SFX + mood music + ambience.

const SAMPLE_RATE: int = 22050
const SFX_POOL_SIZE: int = 8

var _sfx_cache: Dictionary = {}
var _music_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _music_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _current_music: String = ""
var _current_ambient: String = ""
var _is_headless: bool = false


func _ready() -> void:
	_is_headless = DisplayServer.get_name() == "headless"
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientPlayer"
	add_child(_ambient_player)

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		add_child(p)
		_sfx_players.append(p)

	GameState.settings_changed.connect(_apply_volumes)
	_apply_volumes()
	if not _is_headless:
		_warm_sfx()


func _apply_volumes() -> void:
	_music_player.volume_db = _lin_to_db(GameState.music_volume * 0.65)
	_ambient_player.volume_db = _lin_to_db(GameState.ambient_volume * 0.35)


func _lin_to_db(v: float) -> float:
	if v <= 0.005:
		return -80.0
	return clampf(linear_to_db(v), -60.0, 6.0)


func _warm_sfx() -> void:
	for id in ["swing", "hit", "hit_heavy", "hurt", "jump", "double_jump", "land",
			"step", "bolt", "bomb", "grasp", "phase", "pickup_coin", "pickup_xp",
			"pickup_heart", "pickup_mana", "chest", "door", "level_up", "boss_roar",
			"enemy_die", "ui_click", "ui_confirm"]:
		_get_sfx(id)


func play_sfx(id: String, pitch_variance: float = 0.06) -> void:
	if _is_headless or GameState.sfx_volume <= 0.01:
		return
	var stream := _get_sfx(id)
	if stream == null:
		return
	var p := _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	p.stream = stream
	p.volume_db = _lin_to_db(GameState.sfx_volume)
	p.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
	p.play()


func play_music(theme: String) -> void:
	if _is_headless or theme == _current_music:
		return
	_current_music = theme
	if not _music_cache.has(theme):
		_music_cache[theme] = _build_music_loop(theme)
	_music_player.stream = _music_cache[theme]
	_music_player.volume_db = _lin_to_db(GameState.music_volume * 0.65)
	_music_player.play()


func play_ambient(theme: String) -> void:
	if _is_headless or theme == _current_ambient:
		return
	_current_ambient = theme
	var stream := _build_ambient_loop(theme)
	_ambient_player.stream = stream
	_ambient_player.volume_db = _lin_to_db(GameState.ambient_volume * 0.35)
	_ambient_player.play()


func _get_sfx(id: String) -> AudioStreamWAV:
	if _sfx_cache.has(id):
		return _sfx_cache[id]
	var s := _synth_sfx(id)
	_sfx_cache[id] = s
	return s


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampi(int(round(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _synth_sfx(id: String) -> AudioStreamWAV:
	var dur := 0.16
	var f0 := 440.0
	var f1 := 220.0
	var noise_mix := 0.0
	var wave_type := 0 # 0=sine, 1=tri, 2=square
	match id:
		"swing":
			dur = 0.16; f0 = 620.0; f1 = 150.0; noise_mix = 0.65
		"hit":
			dur = 0.13; f0 = 240.0; f1 = 70.0; noise_mix = 0.45; wave_type = 2
		"hit_heavy":
			dur = 0.22; f0 = 180.0; f1 = 42.0; noise_mix = 0.5; wave_type = 2
		"hurt":
			dur = 0.2; f0 = 320.0; f1 = 95.0; noise_mix = 0.25; wave_type = 2
		"jump":
			dur = 0.14; f0 = 220.0; f1 = 520.0; wave_type = 1
		"double_jump":
			dur = 0.19; f0 = 360.0; f1 = 840.0; noise_mix = 0.12; wave_type = 1
		"land":
			dur = 0.09; f0 = 110.0; f1 = 48.0; noise_mix = 0.55
		"step":
			dur = 0.055; f0 = 135.0; f1 = 60.0; noise_mix = 0.7
		"bolt":
			dur = 0.22; f0 = 920.0; f1 = 290.0; noise_mix = 0.15; wave_type = 1
		"bomb":
			dur = 0.42; f0 = 150.0; f1 = 36.0; noise_mix = 0.75; wave_type = 2
		"grasp":
			dur = 0.24; f0 = 580.0; f1 = 1180.0; noise_mix = 0.22; wave_type = 1
		"phase":
			dur = 0.45; f0 = 280.0; f1 = 880.0; wave_type = 0
		"pickup_coin":
			dur = 0.16; f0 = 980.0; f1 = 1480.0; wave_type = 1
		"pickup_xp":
			dur = 0.14; f0 = 660.0; f1 = 1120.0; wave_type = 0
		"pickup_heart":
			dur = 0.26; f0 = 523.0; f1 = 784.0; wave_type = 0
		"pickup_mana":
			dur = 0.22; f0 = 587.0; f1 = 1046.0; wave_type = 0
		"chest":
			dur = 0.48; f0 = 392.0; f1 = 784.0; wave_type = 1
		"door":
			dur = 0.36; f0 = 140.0; f1 = 58.0; noise_mix = 0.55; wave_type = 2
		"level_up":
			dur = 0.65; f0 = 440.0; f1 = 880.0; wave_type = 1
		"boss_roar":
			dur = 0.75; f0 = 115.0; f1 = 44.0; noise_mix = 0.48; wave_type = 2
		"enemy_die":
			dur = 0.28; f0 = 280.0; f1 = 62.0; noise_mix = 0.5; wave_type = 2
		"ui_click":
			dur = 0.06; f0 = 760.0; f1 = 520.0; wave_type = 0
		"ui_confirm":
			dur = 0.18; f0 = 523.0; f1 = 784.0; wave_type = 1

	var count := maxi(1, int(SAMPLE_RATE * dur))
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	for i in range(count):
		var t := float(i) / float(count)
		var env := pow(1.0 - t, 1.8) * minf(1.0, float(i) / 80.0)
		var freq := lerpf(f0, f1, t)
		if id == "level_up":
			if t < 0.25: freq = 523.25
			elif t < 0.5: freq = 659.25
			elif t < 0.75: freq = 783.99
			else: freq = 1046.5
		elif id == "chest":
			if t < 0.33: freq = 440.0
			elif t < 0.66: freq = 554.37
			else: freq = 659.25
		phase += TAU * freq / float(SAMPLE_RATE)
		var tone := 0.0
		match wave_type:
			0: tone = sin(phase)
			1: tone = (2.0 / PI) * asin(sin(phase))
			2: tone = 0.55 if sin(phase) >= 0.0 else -0.55
		var n := rng.randf_range(-1.0, 1.0)
		out[i] = ((1.0 - noise_mix) * tone + noise_mix * n) * env * 0.68
	return _make_wav(out, false)


func _build_music_loop(theme: String) -> AudioStreamWAV:
	var bpm := 92.0
	var notes: Array[float] = [220.0, 261.63, 329.63, 293.66, 220.0, 329.63, 392.0, 329.63]
	var bass: Array[float] = [110.0, 110.0, 87.31, 87.31, 98.0, 98.0, 110.0, 110.0]
	match theme:
		"menu":
			bpm = 76.0
			notes = [293.66, 349.23, 440.0, 523.25, 440.0, 392.0, 349.23, 329.63]
			bass = [146.83, 146.83, 116.54, 116.54, 130.81, 130.81, 110.0, 110.0]
		"forest":
			bpm = 96.0
			notes = [293.66, 329.63, 440.0, 392.0, 349.23, 440.0, 523.25, 440.0]
			bass = [146.83, 146.83, 110.0, 110.0, 116.54, 116.54, 130.81, 146.83]
		"cave":
			bpm = 68.0
			notes = [196.0, 233.08, 293.66, 220.0, 174.61, 220.0, 261.63, 196.0]
			bass = [98.0, 98.0, 87.31, 87.31, 73.42, 73.42, 98.0, 98.0]
		"dungeon":
			bpm = 84.0
			notes = [220.0, 261.63, 246.94, 196.0, 220.0, 329.63, 311.13, 246.94]
			bass = [110.0, 110.0, 98.0, 98.0, 82.41, 82.41, 110.0, 110.0]
		"boss":
			bpm = 132.0
			notes = [220.0, 220.0, 261.63, 220.0, 311.13, 293.66, 261.63, 246.94]
			bass = [110.0, 110.0, 110.0, 103.83, 98.0, 98.0, 87.31, 98.0]
		"victory":
			bpm = 104.0
			notes = [392.0, 493.88, 587.33, 783.99, 659.25, 783.99, 987.77, 783.99]
			bass = [196.0, 196.0, 146.83, 146.83, 164.81, 164.81, 196.0, 196.0]

	var beat_sec := 60.0 / bpm
	var total_sec := beat_sec * float(notes.size())
	var total_samples := int(SAMPLE_RATE * total_sec)
	var out := PackedFloat32Array()
	out.resize(total_samples)
	var p_lead := 0.0
	var p_bass := 0.0
	for i in range(total_samples):
		var t_sec := float(i) / float(SAMPLE_RATE)
		var step := int(t_sec / beat_sec) % notes.size()
		var local_t := fmod(t_sec, beat_sec) / beat_sec
		var env_lead := pow(1.0 - local_t, 1.4) * minf(1.0, local_t * 16.0)
		var f_lead := notes[step]
		var f_bass := bass[step]
		p_lead += TAU * f_lead / float(SAMPLE_RATE)
		p_bass += TAU * f_bass / float(SAMPLE_RATE)
		var lead := (sin(p_lead) * 0.65 + (2.0 / PI) * asin(sin(p_lead)) * 0.35) * env_lead * 0.24
		var sub := sin(p_bass) * 0.22 * (0.75 + 0.25 * (1.0 - local_t))
		out[i] = clampf(lead + sub, -0.85, 0.85)
	return _make_wav(out, true)


func _build_ambient_loop(theme: String) -> AudioStreamWAV:
	var count := SAMPLE_RATE * 3
	var out := PackedFloat32Array()
	out.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = theme.hash()
	var smooth := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var wave := 0.55 + 0.45 * sin(t * TAU * 2.0)
		var raw := rng.randf_range(-1.0, 1.0)
		smooth = lerpf(smooth, raw, 0.03 if theme in ["cave", "dungeon"] else 0.06)
		out[i] = smooth * wave * 0.32
	return _make_wav(out, true)
