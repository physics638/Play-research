extends Node
# AGAIN — Atmospheric Audio & Reactive Echo-Layered Score Engine.
# Synthesizes a dark-felt minimalist piano + warm cello drone + crystalline echo
# counterpoint that swells organically as past echoes stack (0 -> 1 -> 2+ echoes).

var sounds := {}
var bgm_base: AudioStreamPlayer
var bgm_echo1: AudioStreamPlayer
var bgm_echo2: AudioStreamPlayer
var ambient_player: AudioStreamPlayer

var sfx_vol := 0.85
var bgm_vol := 0.75
var muted := false
var target_echo_layers := 0

func _ready() -> void:
	_build_sfx()
	_build_reactive_music()

func apply_settings(s_vol: float, b_vol: float, is_muted: bool) -> void:
	sfx_vol = clampf(s_vol, 0.0, 1.0)
	bgm_vol = clampf(b_vol, 0.0, 1.0)
	muted = is_muted
	_refresh_bgm_volumes(1.0)

func _lin_to_db(v: float, base_db := 0.0) -> float:
	if muted or v <= 0.005:
		return -80.0
	return clampf(linear_to_db(v) + base_db, -80.0, 6.0)

func play(id: String, pitch := 1.0, vol_add := 0.0) -> void:
	if muted or sfx_vol <= 0.01 or not sounds.has(id):
		return
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.stream = sounds[id]
	player.pitch_scale = clampf(pitch, 0.45, 2.5)
	var base := -3.0 if id in ["bell", "resonance", "snap"] else (-12.0 if id == "ui_hover" else -8.5)
	player.volume_db = _lin_to_db(sfx_vol, base + vol_add)
	player.finished.connect(player.queue_free)
	player.play()

func update_layers(echo_count: int, wind_vis: float, low_g_vis: float, delta: float) -> void:
	target_echo_layers = echo_count
	_refresh_bgm_volumes(minf(1.0, delta * 2.4))
	if ambient_player and not muted:
		ambient_player.pitch_scale = 0.80 + wind_vis * 0.24 - low_g_vis * 0.14

func _refresh_bgm_volumes(lerp_amt: float) -> void:
	if bgm_base == null:
		return
	var d0 := _lin_to_db(bgm_vol, -14.0)
	var d1 := _lin_to_db(bgm_vol if target_echo_layers >= 1 else 0.0, -15.5)
	var d2 := _lin_to_db(bgm_vol if target_echo_layers >= 2 else 0.0, -16.5)
	var da := _lin_to_db(bgm_vol, -22.5)
	bgm_base.volume_db = lerpf(bgm_base.volume_db, d0, lerp_amt)
	bgm_echo1.volume_db = lerpf(bgm_echo1.volume_db, d1, lerp_amt)
	bgm_echo2.volume_db = lerpf(bgm_echo2.volume_db, d2, lerp_amt)
	ambient_player.volume_db = lerpf(ambient_player.volume_db, da, lerp_amt)

func _build_sfx() -> void:
	var defs = [
		["jump", 310.0, 0.16, 1.46, 0.0],
		["pick", 520.0, 0.18, 1.24, 0.0],
		["pick_self", 590.0, 0.22, 1.36, 0.0],
		["cast", 335.0, 0.19, 0.62, 0.04],
		["throw_self", 395.0, 0.25, 1.60, 0.04],
		["lock", 104.0, 0.30, 0.54, 0.05],
		["land", 142.0, 0.14, 0.44, 0.08],
		["thud", 116.0, 0.22, 0.52, 0.08],
		["stone", 76.0, 0.38, 0.42, 0.10],
		["water", 205.0, 0.48, 0.48, 0.26],
		["save", 698.46, 0.55, 0.54, 0.0],
		["bounce", 285.0, 0.38, 2.22, 0.0],
		["bounce_soft", 235.0, 0.22, 1.52, 0.0],
		["bump", 460.0, 0.16, 0.72, 0.05],
		["need_lantern", 178.0, 0.46, 0.94, 0.0],
		["skid", 175.0, 0.10, 0.70, 0.58],
		["dull_snap", 140.0, 0.15, 0.85, 0.0],
		["rewind_tick", 350.0, 0.08, 1.18, 0.04],
		["anchor_start", 220.0, 0.36, 1.12, 0.0],
		["ui_click", 523.25, 0.12, 1.15, 0.0],
		["ui_hover", 392.0, 0.06, 1.05, 0.0],
	]
	for d in defs:
		sounds[d[0]] = _synth_reverb_note(d[1], d[2], d[3], d[4])
	sounds["bell"] = _synth_reverb_chord([293.66, 440.0, 587.33, 880.0], 3.8, 4.4)
	sounds["resonance"] = _synth_reverb_chord([440.0, 554.37, 659.25, 880.0], 0.95, 5.8)
	sounds["diverge"] = _synth_reverb_chord([587.33, 880.0, 1174.66], 0.75, 6.4)
	sounds["snap"] = _synth_reverb_chord([523.25, 783.99, 1046.5, 1567.98], 0.62, 7.0)
	sounds["split"] = _synth_reverb_chord([440.0, 659.25, 987.77], 0.62, 6.2)

func _synth_reverb_note(freq: float, duration: float, bend: float, noise_amt: float) -> AudioStreamWAV:
	var rate := 22050
	var tail := 0.16
	var total := duration + tail
	var count := int(rate * total)
	var dry := PackedFloat32Array()
	dry.resize(count)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq * 100.0)
	var active_n := int(rate * duration)
	for i in active_n:
		var u = float(i) / float(active_n)
		phase += TAU * freq * lerpf(1.0, bend, u) / rate
		var w = sin(phase) + 0.34 * sin(phase * 2.003) + 0.14 * sin(phase * 3.015)
		if noise_amt > 0.0:
			w = lerpf(w, rng.randf_range(-1.0, 1.0), noise_amt * (1.0 - u))
		dry[i] = w * minf(i / 80.0, 1.0) * exp(-5.8 * u)
	# Two-tap sanctuary stone reverb tail
	var data := PackedByteArray()
	data.resize(count * 2)
	var d1 := int(rate * 0.058)
	var d2 := int(rate * 0.118)
	for i in count:
		var s := dry[i]
		if i >= d1:
			s += dry[i - d1] * 0.28
		if i >= d2:
			s += dry[i - d2] * 0.15
		data.encode_s16(2 * i, clampi(int(s * 8800.0), -32000, 32000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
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
		var u = float(i) / float(count)
		var sum := 0.0
		for j in freqs.size():
			phases[j] += TAU * freqs[j] / rate
			sum += (sin(phases[j]) + 0.26 * sin(phases[j] * 2.002)) / (1.0 + j * 0.24)
		dry[i] = sum * sc * minf(i / 95.0, 1.0) * exp(-decay * u)
	var data := PackedByteArray()
	data.resize(count * 2)
	var d1 := int(rate * 0.075)
	var d2 := int(rate * 0.155)
	for i in count:
		var s := dry[i]
		if i >= d1:
			s += dry[i - d1] * 0.32
		if i >= d2:
			s += dry[i - d2] * 0.18
		data.encode_s16(2 * i, clampi(int(s * 9100.0), -32000, 32000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream

func _build_reactive_music() -> void:
	# 8-second loop in D Dorian / Minor (moody Hollow Knight / Inside felt-piano motif)
	var rate := 16000
	var secs := 8.0
	var count := int(rate * secs)

	# Layer 0: Sparse dark-felt piano notes (D3, A3, F4, E4, C4, A3, D3, G3)
	var notes_0 := [146.83, 220.0, 349.23, 329.63, 261.63, 220.0, 146.83, 196.0]
	bgm_base = _make_loop_player(_render_melody_loop(rate, count, notes_0, 0.38, false), -14.0)

	# Layer 1 (joins when 1+ Echo active): Warm low cello fifths swell
	var notes_1 := [73.42, 73.42, 87.31, 87.31, 65.41, 65.41, 73.42, 98.0]
	bgm_echo1 = _make_loop_player(_render_melody_loop(rate, count, notes_1, 0.34, true), -80.0)

	# Layer 2 (joins when 2+ Echoes active): High glass-bell harmonic counterpoint
	var notes_2 := [587.33, 659.25, 880.0, 783.99, 698.46, 659.25, 587.33, 880.0]
	bgm_echo2 = _make_loop_player(_render_melody_loop(rate, count, notes_2, 0.24, false), -80.0)

	# Ambient cavern air & water murmur bed
	var amb_data := PackedByteArray()
	var amb_n := rate * 4
	amb_data.resize(amb_n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var lp := 0.0
	for i in amb_n:
		var u = float(i) / float(amb_n)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.028)
		var swell = 0.62 + 0.38 * sin(TAU * u)
		var drone = 0.22 * sin(TAU * 73.42 * (i / float(rate)))
		amb_data.encode_s16(2 * i, clampi(int((lp * 1.35 + drone) * swell * 2300.0), -20000, 20000))
	var amb_stream := AudioStreamWAV.new()
	amb_stream.format = AudioStreamWAV.FORMAT_16_BITS
	amb_stream.mix_rate = rate
	amb_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	amb_stream.loop_end = amb_n
	amb_stream.data = amb_data
	ambient_player = _make_loop_player(amb_stream, -22.5)

func _render_melody_loop(rate: int, count: int, notes: Array, amp: float, bowed: bool) -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var step_len := count / notes.size()
	for n_i in notes.size():
		var freq: float = notes[n_i]
		var start_idx := n_i * step_len
		var note_dur := int(step_len * (1.25 if bowed else 1.45))
		var ph := 0.0
		for j in note_dur:
			var idx := (start_idx + j) % count
			var u := float(j) / float(note_dur)
			ph += TAU * freq / float(rate)
			var tone: float
			if bowed:
				tone = sin(ph) + 0.45 * sin(ph * 2.0) + 0.20 * sin(ph * 3.0)
				var env := sin(clampf(u, 0.0, 1.0) * PI)
				buf[idx] += tone * env * amp
			else:
				# Felt-piano soft attack + warm octave decay
				tone = sin(ph) + 0.25 * sin(ph * 2.001) * exp(-4.0 * u)
				var env := minf(j / 220.0, 1.0) * exp(-3.6 * u)
				buf[idx] += tone * env * amp
	var data := PackedByteArray()
	data.resize(count * 2)
	var d1 := int(rate * 0.11)
	for i in count:
		var s := buf[i] + buf[(i - d1 + count) % count] * 0.34
		data.encode_s16(2 * i, clampi(int(s * 7600.0), -28000, 28000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	stream.data = data
	return stream

func _make_loop_player(stream: AudioStreamWAV, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	p.play()
	return p
