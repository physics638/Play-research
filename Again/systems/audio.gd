extends Node
# AGAIN v7.0 — Cathedral-Grade Reactive Audio & Complete Interaction Foley Engine.
# - Dedicated AudioBuses (BGM, Ambient, SFX) with real-time LowPassFilter + Cathedral Reverb!
# - Dynamic Low-Pass muffling during Shift Rewind, Esc Pause, and underwater submersion!
# - Rich 22,050Hz multi-voice 12s ambient loops across 4 biome moods + 2 Echo harmony stems
#   + 5 law-reactive ambience beds (calm, wind/monsoon, frost, tide, phase/dilate).
# - 100% covered tactile foley with cooldowns & voice cap so sounds never clip or fatigue.

const MAX_VOICES := 24
const BUS_BGM := "AGAIN_BGM"
const BUS_AMB := "AGAIN_AMB"
const BUS_SFX := "AGAIN_SFX"

var sounds := {}
var mood_bases := {} # "upper", "cistern", "mechanism", "core", "rift"
var amb_beds := {}   # "calm", "wind", "frost", "tide", "phase", "rain"
var drone_base: AudioStreamPlayer
var bgm_echo1: AudioStreamPlayer
var bgm_echo2: AudioStreamPlayer
var bgm_lpf: AudioEffectLowPassFilter
var amb_lpf: AudioEffectLowPassFilter

var sfx_vol := 0.95
var bgm_vol := 0.90
var muted := false
var target_echo_layers := 0
var target_mood := "upper"
var target_amb := "calm"
var target_cutoff := 12000.0
var cur_cutoff := 12000.0
var finale_mode := false
var quiet_duck := false
var near_rain_zone := false
var last_played := {}
var active_voices: Array = []

func _ready() -> void:
	_setup_buses()
	_build_sfx()
	_build_reactive_music()
	_build_ambience_beds()

# 음악, 환경음, 효과음의 출력 경로를 분리한다. 되감기의 필터는 각 경로에 적용된다.
func _setup_buses() -> void:
	# Attach Master Limiter so boosted layered BGM + bells + SFX never clip!
	var has_lim := false
	for ei in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, ei) is AudioEffectLimiter:
			has_lim = true
			break
	if not has_lim:
		var lim := AudioEffectLimiter.new()
		lim.ceiling_db = -0.8
		lim.threshold_db = -3.0
		AudioServer.add_bus_effect(0, lim)

	if AudioServer.get_bus_index(BUS_BGM) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_BGM)
		AudioServer.set_bus_send(idx, "Master")
		bgm_lpf = AudioEffectLowPassFilter.new()
		bgm_lpf.cutoff_hz = 12000.0
		bgm_lpf.resonance = 0.35
		AudioServer.add_bus_effect(idx, bgm_lpf)
		var rev := AudioEffectReverb.new()
		rev.room_size = 0.68
		rev.damping = 0.42
		rev.wet = 0.24
		rev.dry = 0.88
		AudioServer.add_bus_effect(idx, rev)
	else:
		bgm_lpf = AudioServer.get_bus_effect(AudioServer.get_bus_index(BUS_BGM), 0)

	if AudioServer.get_bus_index(BUS_AMB) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_AMB)
		AudioServer.set_bus_send(idx, "Master")
		amb_lpf = AudioEffectLowPassFilter.new()
		amb_lpf.cutoff_hz = 6000.0
		amb_lpf.resonance = 0.25
		AudioServer.add_bus_effect(idx, amb_lpf)
	else:
		amb_lpf = AudioServer.get_bus_effect(AudioServer.get_bus_index(BUS_AMB), 0)

	if AudioServer.get_bus_index(BUS_SFX) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_SFX)
		AudioServer.set_bus_send(idx, "Master")
		var srev := AudioEffectReverb.new()
		srev.room_size = 0.46
		srev.damping = 0.56
		srev.wet = 0.14
		srev.dry = 0.94
		AudioServer.add_bus_effect(idx, srev)

func apply_settings(s_vol: float, b_vol: float, is_muted: bool) -> void:
	sfx_vol = clampf(s_vol, 0.0, 1.0)
	bgm_vol = clampf(b_vol, 0.0, 1.0)
	muted = is_muted
	_refresh_bgm_volumes(1.0)

func _lin_to_db(v: float, base_db := 0.0) -> float:
	if muted or v <= 0.005:
		return -80.0
	return clampf(linear_to_db(v) + base_db, -80.0, 6.0)

func _base_db_for(id: String) -> float:
	match id:
		"bell", "seal_break", "resonance", "snap", "anvil_drop", "enter_stage", "gate_open", "finale_bell_distant":
			return 1.5
		"cycle_tide", "cycle_frost", "cycle_dilate", "cycle_monsoon", "cycle_phase", "cycle_wind", "cycle_gravity", "chrono_lever", "threshold_pass", "echo_spawn", "echo_recoil", "split":
			return -0.5
		"vista_open", "vista_close", "pause_open", "pause_close", "ui_back", "rewind_tick", "rewind_end", "skid":
			return -4.5
		"ui_hover", "step", "step_stone", "step_ice", "step_hollow":
			return -7.0
		_:
			return -1.5

func _cooldown_for(id: String) -> float:
	match id:
		"step", "step_stone", "step_ice": return 0.11
		"ui_hover": return 0.055
		"skid": return 0.18
		"rewind_tick": return 0.065
		"bump": return 0.12
		"plate_on", "plate_off": return 0.08
		_: return 0.025

# 효과음 ID별 재생 간격과 동시 재생 수를 제한해 연속 충돌에서도 소리가 겹쳐 커지지 않게 한다.
func play(id: String, pitch := 1.0, vol_add := 0.0) -> void:
	if muted or sfx_vol <= 0.01 or not sounds.has(id):
		return
	var now_ms := Time.get_ticks_msec()
	var prev_ms := int(last_played.get(id, -9999))
	if float(now_ms - prev_ms) < _cooldown_for(id) * 1000.0:
		return
	last_played[id] = now_ms

	# Clean finished voices & cap concurrency
	while active_voices.size() > 0 and not is_instance_valid(active_voices[0]):
		active_voices.pop_front()
	if active_voices.size() >= MAX_VOICES:
		var old: AudioStreamPlayer = active_voices.pop_front()
		if is_instance_valid(old):
			old.stop()
			old.queue_free()

	var player := AudioStreamPlayer.new()
	player.bus = BUS_SFX
	add_child(player)
	player.stream = sounds[id]
	player.pitch_scale = clampf(pitch, 0.42, 2.5)
	player.volume_db = _lin_to_db(sfx_vol, _base_db_for(id) + vol_add)
	active_voices.append(player)
	player.finished.connect(func():
		active_voices.erase(player)
		if is_instance_valid(player):
			player.queue_free()
	)
	player.play()

func _load_ogg_or_fallback(slot_name: String, fallback: AudioStream) -> AudioStream:
	var exe_dir := OS.get_executable_path().get_base_dir()
	var ext_path := exe_dir.path_join("audio").path_join(slot_name + ".ogg")
	if FileAccess.file_exists(ext_path):
		var ogg := AudioStreamOggVorbis.load_from_file(ext_path)
		if ogg != null:
			ogg.loop = true
			return ogg
	var res_path := "res://assets/audio/" + slot_name + ".ogg"
	if not ResourceLoader.exists(res_path):
		res_path = "res://res/audio/" + slot_name + ".ogg"  # v4.2 선택 음원 호환
	if ResourceLoader.exists(res_path):
		var res_s: Variant = load(res_path)
		if res_s is AudioStreamOggVorbis:
			(res_s as AudioStreamOggVorbis).loop = true
			return res_s as AudioStream
		elif res_s is AudioStream:
			return res_s as AudioStream
	return fallback

# 되감기와 일시정지, 물속 여부를 받아 필터와 음량을 갱신한다. 물리 시간은 room.gd에서만 조정한다.
func update_layers(echo_count: int, wind_vis: float, low_g_vis: float, delta: float, mood := "upper", env := "CALM", rewinding := false, paused_state := false, submerged := false, is_finale := false, near_rain := false, quiet_hall := false) -> void:
	target_echo_layers = echo_count
	finale_mode = is_finale
	quiet_duck = quiet_hall
	near_rain_zone = near_rain
	target_mood = mood if mood_bases.has(mood) else "upper"
	if is_finale or mood == "rift" or (near_rain and env == "CALM"):
		target_amb = "rain"
	else:
		match env:
			"WIND", "MONSOON": target_amb = "wind"
			"FROST": target_amb = "frost"
			"TIDE": target_amb = "tide"
			"PHASE", "DILATE", "GRAVITY": target_amb = "phase"
			_: target_amb = "calm"

	if rewinding:
		target_cutoff = 560.0
	elif submerged:
		target_cutoff = 720.0
	elif paused_state:
		target_cutoff = 1150.0
	elif is_finale:
		target_cutoff = 2800.0
	else:
		target_cutoff = 12000.0
	cur_cutoff = lerpf(cur_cutoff, target_cutoff, minf(1.0, delta * 7.5))
	if bgm_lpf != null:
		bgm_lpf.cutoff_hz = cur_cutoff
	if amb_lpf != null:
		amb_lpf.cutoff_hz = minf(cur_cutoff, 5800.0 if target_amb == "rain" else (4800.0 + wind_vis * 1800.0))

	_refresh_bgm_volumes(minf(1.0, delta * 2.2))

	if amb_beds.has(target_amb) and not muted:
		var ap: AudioStreamPlayer = amb_beds[target_amb]
		ap.pitch_scale = clampf(0.92 + wind_vis * 0.14 - low_g_vis * 0.12 - (0.28 if rewinding else 0.0), 0.55, 1.5)

func _refresh_bgm_volumes(lerp_amt: float) -> void:
	if bgm_echo1 == null:
		return
	if drone_base != null:
		var dr_db: float = _lin_to_db(0.0 if finale_mode else bgm_vol, -9.5 if quiet_duck else -11.5)
		drone_base.volume_db = lerpf(drone_base.volume_db, dr_db, lerp_amt)
	# Main Biome Score plays continuously even at 0 Echoes (ducks softly inside Quiet Halls for eerie stillness!)
	var active_mood_p: AudioStreamPlayer = mood_bases.get(target_mood, null)
	var seen_mood_ps := {}
	for m_key in mood_bases.keys():
		var p: AudioStreamPlayer = mood_bases[m_key]
		if seen_mood_ps.has(p):
			continue
		seen_mood_ps[p] = true
		var on_voice1: bool = (not finale_mode) and (p == active_mood_p)
		var base_v1_db: float = (-16.5 if quiet_duck else -4.0) if target_echo_layers >= 1 else (-17.0 if quiet_duck else -5.5)
		var target_db: float = _lin_to_db(bgm_vol if on_voice1 else 0.0, base_v1_db)
		p.volume_db = lerpf(p.volume_db, target_db, lerp_amt)
	var d1: float = _lin_to_db(bgm_vol if (not finale_mode and target_echo_layers >= 1) else 0.0, -18.5 if quiet_duck else -6.5)
	var d2: float = _lin_to_db(bgm_vol if (not finale_mode and target_echo_layers >= 2) else 0.0, -19.0 if quiet_duck else -7.0)
	bgm_echo1.volume_db = lerpf(bgm_echo1.volume_db, d1, lerp_amt)
	bgm_echo2.volume_db = lerpf(bgm_echo2.volume_db, d2, lerp_amt)
	for a_key in amb_beds.keys():
		var ap: AudioStreamPlayer = amb_beds[a_key]
		var base_adb: float = -6.5 if (a_key == "rain" and finale_mode) else (-8.5 if quiet_duck else (-9.5 if (a_key == "rain" and (target_mood == "rift" or near_rain_zone)) else (-11.0 if a_key != "calm" else -14.5)))
		var adb: float = _lin_to_db(bgm_vol if a_key == target_amb else 0.0, base_adb)
		ap.volume_db = lerpf(ap.volume_db, adb, lerp_amt)

func _encode_pcm_normalized(samples: PackedFloat32Array, peak_target: float) -> PackedByteArray:
	var n: int = samples.size()
	var max_abs := 0.001
	for i in n:
		var a: float = absf(samples[i])
		if a > max_abs:
			max_abs = a
	var inv: float = peak_target / max_abs
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var norm_v: float = (samples[i] / max_abs) * 1.12
		var soft_v: float = tanh(norm_v) / tanh(1.12)
		data.encode_s16(2 * i, clampi(int(soft_v * peak_target), -32000, 32000))
	var _unused := inv
	return data

func _build_sfx() -> void:
	# Core physical, mechanical, movement & UI foley bank
	var defs = [
		["jump", 300.0, 0.17, 1.52, 0.04],
		["step", 156.0, 0.06, 0.72, 0.64],
		["step_stone", 140.0, 0.065, 0.66, 0.72],
		["step_ice", 1280.0, 0.07, 1.24, 0.58],
		["pick", 510.0, 0.17, 1.26, 0.06],
		["pick_self", 585.0, 0.21, 1.38, 0.04],
		["cast", 325.0, 0.19, 0.58, 0.10],
		["throw_self", 390.0, 0.24, 1.62, 0.06],
		["lock", 98.0, 0.34, 0.50, 0.14],
		["land", 136.0, 0.15, 0.42, 0.18],
		["thud", 108.0, 0.24, 0.48, 0.16],
		["stone", 72.0, 0.42, 0.38, 0.22],
		["anvil_drop", 48.0, 0.62, 0.34, 0.32],
		["water", 195.0, 0.54, 0.42, 0.42],
		["save", 698.46, 0.55, 0.56, 0.0],
		["bounce", 185.0, 0.42, 0.84, 0.28],
		["bounce_soft", 160.0, 0.26, 0.92, 0.20],
		["bounce_pad", 118.0, 0.52, 0.68, 0.62],
		["bump", 450.0, 0.15, 0.70, 0.12],
		["need_lantern", 174.61, 0.52, 0.96, 0.0],
		["skid", 185.0, 0.11, 0.68, 0.68],
		["dull_snap", 136.0, 0.15, 0.80, 0.08],
		["rewind_tick", 360.0, 0.075, 1.22, 0.04],
		["rewind_end", 280.0, 0.14, 0.62, 0.08],
		["anchor_start", 220.0, 0.42, 1.14, 0.04],
		["lever", 420.0, 0.18, 0.78, 0.26],
		["lever_off", 340.0, 0.18, 0.58, 0.26],
		["plate_on", 188.0, 0.24, 1.18, 0.14],
		["plate_off", 156.0, 0.20, 0.80, 0.12],
		["gate_open", 76.0, 0.64, 1.18, 0.36],
		["gate_close", 88.0, 0.56, 0.58, 0.34],
		["crumble_crack", 295.0, 0.26, 0.66, 0.58],
		["crumble_break", 112.0, 0.46, 0.42, 0.74],
		["spike_hit", 580.0, 0.36, 0.28, 0.42],
		["ui_click", 523.25, 0.11, 1.10, 0.02],
		["ui_back", 370.0, 0.11, 0.86, 0.02],
		["ui_hover", 415.30, 0.055, 1.04, 0.0],
		["pause_open", 293.66, 0.16, 0.86, 0.04],
		["pause_close", 293.66, 0.14, 1.16, 0.04],
		["vista_open", 210.0, 0.36, 0.68, 0.24],
		["vista_close", 170.0, 0.30, 1.48, 0.22],
		["editor_place", 480.0, 0.10, 1.14, 0.08],
		["editor_undo", 350.0, 0.14, 0.80, 0.06],
		["editor_delete", 220.0, 0.18, 0.56, 0.22],
		["editor_clear", 160.0, 0.32, 0.45, 0.38],
	]
	for d in defs:
		sounds[d[0]] = _synth_reverb_note(d[1], d[2], d[3], d[4])

	# Resonant cathedral chords & cycle-shift environmental signatures
	sounds["bell"] = _synth_reverb_chord([293.66, 440.0, 587.33, 880.0, 1174.66], 4.2, 3.8)
	sounds["enter_stage"] = _synth_reverb_chord([146.83, 220.0, 329.63, 440.0], 1.85, 3.2)
	sounds["echo_spawn"] = _synth_reverb_chord([293.66, 440.0, 659.25, 880.0], 0.92, 4.6)
	sounds["copy_code"] = _synth_reverb_chord([587.33, 880.0, 1174.66], 0.55, 6.2)
	sounds["resonance"] = _synth_reverb_chord([440.0, 554.37, 659.25, 880.0], 1.05, 5.2)
	sounds["diverge"] = _synth_reverb_chord([587.33, 880.0, 1174.66], 0.82, 5.8)
	sounds["snap"] = _synth_reverb_chord([523.25, 783.99, 1046.5, 1567.98], 0.68, 6.4)
	sounds["split"] = _synth_reverb_chord([440.0, 659.25, 987.77], 0.66, 5.8)
	sounds["hover_lock"] = _synth_reverb_chord([587.33, 880.0, 1318.5], 0.52, 6.8)
	sounds["phase_float"] = _synth_reverb_chord([523.25, 659.25, 987.77, 1318.5], 0.78, 4.8)
	sounds["chrono_lever"] = _synth_reverb_chord([329.63, 493.88, 739.99, 1108.73], 1.12, 4.0)
	sounds["editor_play"] = _synth_reverb_chord([293.66, 440.0, 587.33], 0.72, 5.2)

	# Atmospheric physical-law shift cues (played when entering Cycle II or III!)
	sounds["cycle_tide"] = _synth_reverb_chord([110.0, 164.81, 220.0, 329.63], 1.75, 2.8)
	sounds["cycle_frost"] = _synth_reverb_chord([880.0, 1174.66, 1567.98, 2093.0], 1.65, 3.6)
	sounds["cycle_dilate"] = _synth_reverb_chord([73.42, 110.0, 146.83, 174.61], 1.95, 2.4)
	sounds["cycle_monsoon"] = _synth_reverb_chord([196.0, 293.66, 392.0, 523.25], 1.55, 3.1)
	sounds["cycle_phase"] = _synth_reverb_chord([523.25, 783.99, 987.77, 1567.98], 1.65, 3.2)
	sounds["cycle_wind"] = _synth_reverb_chord([220.0, 329.63, 493.88], 1.45, 3.2)
	sounds["cycle_gravity"] = _synth_reverb_chord([164.81, 246.94, 392.0, 659.25], 1.85, 2.7)

	# v9.0 Continuous Resonator & Finale Cues
	sounds["step_hollow"] = _synth_reverb_note(620.0, 0.08, 0.88, 0.16)
	sounds["seal_break"] = _synth_reverb_chord([146.83, 220.0, 293.66, 440.0], 2.4, 2.8)
	sounds["threshold_pass"] = _synth_reverb_chord([220.0, 329.63, 440.0, 659.25], 1.65, 3.4)
	sounds["echo_recoil"] = _synth_reverb_chord([440.0, 587.33, 880.0], 0.85, 5.2)
	sounds["rain_swell"] = _synth_reverb_chord([146.83, 293.66, 369.99, 440.0], 3.2, 2.2)
	sounds["finale_bell_distant"] = _synth_reverb_chord([73.42, 146.83, 220.0, 293.66], 6.0, 1.8)

func _synth_reverb_note(freq: float, duration: float, bend: float, noise_amt: float) -> AudioStreamWAV:
	var rate := 22050
	var tail := 0.18
	var total := duration + tail
	var count := int(rate * total)
	var dry := PackedFloat32Array()
	dry.resize(count)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq * 137.0)
	var active_n := int(rate * duration)
	for i in active_n:
		var u := float(i) / float(active_n)
		phase += TAU * freq * lerpf(1.0, bend, u) / float(rate)
		var w := sin(phase) + 0.36 * sin(phase * 2.004) + 0.14 * sin(phase * 3.012)
		if noise_amt > 0.0:
			w = lerpf(w, rng.randf_range(-1.0, 1.0), noise_amt * (1.0 - u * 0.7))
		dry[i] = w * minf(float(i) / 72.0, 1.0) * exp(-5.6 * u)
	var wet := PackedFloat32Array()
	wet.resize(count)
	var d1 := int(rate * 0.056)
	var d2 := int(rate * 0.122)
	for i in count:
		var s: float = dry[i]
		if i >= d1: s += dry[i - d1] * 0.30
		if i >= d2: s += dry[i - d2] * 0.16
		wet[i] = s
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = _encode_pcm_normalized(wet, 26500.0)
	return stream

func _synth_reverb_chord(freqs: Array, duration: float, decay: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * duration)
	var dry := PackedFloat32Array()
	dry.resize(count)
	var phases := []
	for _f in freqs:
		phases.append(0.0)
	var sc := 1.0 / maxf(1.0, float(freqs.size()) * 0.72)
	for i in count:
		var u := float(i) / float(count)
		var sum := 0.0
		for j in freqs.size():
			phases[j] += TAU * float(freqs[j]) / float(rate)
			var shimmer := sin(float(phases[j]) * 2.003) * 0.24 * exp(-2.2 * u)
			sum += (sin(float(phases[j])) + shimmer) / (1.0 + float(j) * 0.22)
		dry[i] = sum * sc * minf(float(i) / 140.0, 1.0) * exp(-decay * u)
	var wet := PackedFloat32Array()
	wet.resize(count)
	var d1 := int(rate * 0.082)
	var d2 := int(rate * 0.174)
	var d3 := int(rate * 0.278)
	for i in count:
		var s: float = dry[i]
		if i >= d1: s += dry[i - d1] * 0.34
		if i >= d2: s += dry[i - d2] * 0.20
		if i >= d3: s += dry[i - d3] * 0.11
		wet[i] = s
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = _encode_pcm_normalized(wet, 26500.0)
	return stream

func _build_reactive_music() -> void:
	var rate := 22050
	var secs := 12.0
	var count := int(rate * secs)

	# Whisper-quiet subterranean bronze sympathetic fundamental (active even at 0 Echoes!)
	drone_base = _make_loop_player(
		_render_rich_score(rate, count, [73.42, 73.42, 110.0, 73.42], [73.42, 110.0], 0.22, true),
		BUS_BGM, -11.5
	)

	# 4 Continuous Biome Scores (auto-load external .ogg stems if present, otherwise procedural fallback!)
	mood_bases["upper"] = _make_loop_player(
		_load_ogg_or_fallback("bgm_upper_gallery", _render_rich_score(rate, count, [146.83, 220.0, 261.63, 349.23, 329.63, 293.66, 220.0, 196.0, 146.83, 174.61, 220.0, 261.63], [73.42, 110.0], 0.36, false)),
		BUS_BGM, -5.5
	)
	mood_bases["cistern"] = _make_loop_player(
		_load_ogg_or_fallback("bgm_chladni_cistern", _render_rich_score(rate, count, [293.66, 392.0, 440.0, 523.25, 493.88, 440.0, 392.0, 329.63, 293.66, 349.23, 440.0, 523.25], [146.83, 220.0], 0.28, false)),
		BUS_BGM, -80.0
	)
	mood_bases["mechanism"] = _make_loop_player(
		_load_ogg_or_fallback("bgm_deep_mechanism", _render_rich_score(rate, count, [98.0, 98.0, 146.83, 130.81, 110.0, 82.41, 98.0, 130.81, 146.83, 110.0, 82.41, 73.42], [49.0, 73.42], 0.38, true)),
		BUS_BGM, -80.0
	)
	mood_bases["core"] = _make_loop_player(
		_load_ogg_or_fallback("bgm_fundamental_core", _render_rich_score(rate, count, [110.0, 164.81, 220.0, 246.94, 196.0, 174.61, 146.83, 220.0, 196.0, 164.81, 130.81, 146.83], [55.0, 82.41], 0.35, true)),
		BUS_BGM, -80.0
	)
	mood_bases["rift"] = mood_bases["upper"]

	# Echo Canon Voices 2 & 3 (layered dynamically as Echoes accumulate!)
	bgm_echo1 = _make_loop_player(
		_load_ogg_or_fallback("bgm_echo_canon_1", _render_rich_score(rate, count, [73.42, 73.42, 87.31, 87.31, 65.41, 65.41, 73.42, 98.0, 82.41, 73.42, 65.41, 98.0], [73.42], 0.30, true)),
		BUS_BGM, -80.0
	)
	bgm_echo2 = _make_loop_player(
		_load_ogg_or_fallback("bgm_echo_canon_2", _render_rich_score(rate, count, [587.33, 659.25, 880.0, 783.99, 698.46, 659.25, 587.33, 880.0, 783.99, 698.46, 659.25, 587.33], [], 0.21, false)),
		BUS_BGM, -80.0
	)

func _build_ambience_beds() -> void:
	var rate := 16000
	var count := rate * 6
	amb_beds["calm"] = _make_loop_player(_render_ambience(rate, count, 0.025, 73.42, 0.18, 0.0, 901), BUS_AMB, -14.5)
	amb_beds["wind"] = _make_loop_player(_render_ambience(rate, count, 0.075, 110.0, 0.12, 0.0, 902), BUS_AMB, -80.0)
	amb_beds["frost"] = _make_loop_player(_render_ambience(rate, count, 0.042, 880.0, 0.05, 1318.5, 903), BUS_AMB, -80.0)
	amb_beds["tide"] = _make_loop_player(_render_ambience(rate, count, 0.018, 55.0, 0.28, 164.81, 904), BUS_AMB, -80.0)
	amb_beds["phase"] = _make_loop_player(_render_ambience(rate, count, 0.032, 146.83, 0.16, 440.0, 905), BUS_AMB, -80.0)
	amb_beds["rain"] = _make_loop_player(_render_ambience(rate, count, 0.22, 0.0, 0.0, 0.0, 906), BUS_AMB, -80.0)

func _render_ambience(rate: int, count: int, lp_coeff: float, drone_hz: float, drone_amt: float, chime_hz: float, seed_val: int) -> AudioStreamWAV:
	var raw := PackedFloat32Array()
	raw.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lp := 0.0
	for i in count:
		var u: float = float(i) / float(count)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), lp_coeff)
		var swell: float = 0.65 + 0.35 * sin(TAU * u)
		var drone: float = sin(TAU * drone_hz * (float(i) / float(rate))) * drone_amt
		var shimmer := 0.0
		if chime_hz > 1.0:
			shimmer = sin(TAU * chime_hz * (float(i) / float(rate))) * (0.045 + 0.035 * sin(TAU * u * 3.0))
		raw[i] = (lp * 1.45 + drone + shimmer) * swell
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	stream.data = _encode_pcm_normalized(raw, 19500.0)
	return stream

func _render_rich_score(rate: int, count: int, notes: Array, pad_freqs: Array, amp: float, bowed: bool) -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var step_len := count / notes.size()
	for n_i in notes.size():
		var freq: float = float(notes[n_i])
		var start_idx := n_i * step_len
		var note_dur := int(float(step_len) * (1.35 if bowed else 1.65))
		var ph := 0.0
		for j in note_dur:
			var idx := (start_idx + j) % count
			var u := float(j) / float(note_dur)
			ph += TAU * freq / float(rate)
			var tone: float
			if bowed:
				var vib := 1.0 + 0.0025 * sin(u * TAU * 4.0)
				tone = sin(ph * vib) + 0.42 * sin(ph * 2.002) + 0.16 * sin(ph * 3.005)
				buf[idx] += tone * sin(clampf(u, 0.0, 1.0) * PI) * amp
			else:
				# Felt piano / music-box decay with soft hammer fundamental + airy harmonic
				tone = sin(ph) + 0.28 * sin(ph * 2.0015) * exp(-3.5 * u) + 0.09 * sin(ph * 4.004) * exp(-6.5 * u)
				buf[idx] += tone * minf(float(j) / 180.0, 1.0) * exp(-3.2 * u) * amp

	# Sustained breathing harmonic pad underneath
	if not pad_freqs.is_empty():
		var p_amp := 0.11 / float(pad_freqs.size())
		for pf in pad_freqs:
			var f_val := float(pf)
			var ph_p := 0.0
			for i in count:
				var u := float(i) / float(count)
				ph_p += TAU * f_val / float(rate)
				var breath := 0.65 + 0.35 * sin(TAU * u)
				buf[i] += (sin(ph_p) + 0.30 * sin(ph_p * 2.001)) * p_amp * breath

	var wet := PackedFloat32Array()
	wet.resize(count)
	var d1 := int(rate * 0.145)
	var d2 := int(rate * 0.290)
	for i in count:
		wet[i] = buf[i] + buf[(i - d1 + count) % count] * 0.34 + buf[(i - d2 + count) % count] * 0.18
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	stream.data = _encode_pcm_normalized(wet, 23500.0)
	return stream

func _make_loop_player(stream: AudioStream, bus_name: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	p.stream = stream
	p.volume_db = db
	add_child(p)
	p.play()
	return p
