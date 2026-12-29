extends Node2D
# 게임 흐름과 입력을 담당한다. _input은 클릭 순간을 기억하고 _physics_process는
# 120Hz로 입력을 소비한다. 실제 물리 계산은 world.gd, 화면 표시는 paint.gd가 맡는다.

const World = preload("res://world.gd")
const Campaigns = preload("res://campaigns.gd")
const SaveData = preload("res://save_data.gd")
const AudioEngine = preload("res://audio.gd")
const PaintRenderer = preload("res://paint.gd")
const SKY_SHADER = preload("res://sky.gdshader")

var title_overlay := true
var title_alpha := 1.0
var settings_open := false
var confirm_reset_save := false

var save_state := {}
var current_sector := 0
var unlocked_sector := 0
var learned := {}

var stage := 0
var anchor_zone := 0
var latched_zones := {}
var room: World
var audio: Node
var sky_layer: CanvasLayer
var sky_rect: ColorRect
var sky_mat: ShaderMaterial
var paint: Node2D

var attempts := []
var persisted := {}
var persisted_stack := []
var past_husks := []
var dust_fx := []
var puddle_ripples := []
var in_overlook := false

# ── 조작감 조정 ① 되감기 ───────────────────────────────────────────────
# 아래 const의 오른쪽 숫자를 바꾼 뒤 게임을 다시 실행한다. 한 번에 한 값만 바꾸면
# 원인을 비교하기 쉽다. project.godot의 120Hz를 바꾸면 점프와 충돌까지 달라지므로 유지한다.
# 시작 배속. 1.0이면 실제 시간과 같다. 짧게 눌러도 목표를 지나친다면 1.10 → 1.00.
const REWIND_START := 1.10
# 최고 배속. 긴 구간이 답답하면 1.60 → 1.75, 너무 빠르면 1.45로 낮춘다.
# 시작 배속 이상으로 설정한다. 두 값을 같게 하면 가속 없이 일정한 속도로 되감긴다.
const REWIND_MAX := 1.60
# 최고 배속에 도달하는 시간(초). 0.40초는 48틱이다. 0.60으로 늘리면 초반 정밀 조작이 길어진다.
const REWIND_RAMP_SECONDS := 0.40

# ── 조작감 조정 ② 반발 입력 ─────────────────────────────────────────────
# 공중에서 Shift를 놓고도 반발할 수 있는 시간(초). 0이면 놓는 즉시 종료, 0.30이면 더 여유롭다.
const SNAP_WINDOW := 0.22
# 위 시간 동안의 물리 진행 비율(0 초과, 1 이하). 0.22는 평소의 22%, 1.0은 슬로 모션 해제다.
const SNAP_SLOWMO := 0.22
# 커서가 몸 중심에서 이 반경(px) 안이면 정면으로 조준한다. 떨림이 심하면 4 → 8로 늘린다.
const AIM_DEADZONE := 4.0
# 복원용 저장 간격(양의 정수, 틱). 3은 초당 40장이다. 6이면 저장량이 절반이지만
# 복원 시 최대 5틱을 재계산한다. 이 값은 되감기 배속과 독립적이다.
const SNAP_STRIDE := 3

# track은 매 틱의 입력 비트, 나머지 사전은 이벤트가 발생한 틱만 저장한다.
# cur_grips에는 집은 대상의 종류 또는 던진 방향이 들어간다.
var track := PackedByteArray()
var cur_snaps := {}
var cur_pins := {}
var cur_grips := {}
var cur_trace := []
var cur_spec := {}
var frames := {}
var rewind_cache_start := -1
var rewind_cache := []

# 반발 직후 Shift를 계속 누르고 있어도 방금 쓴 반발을 바로 취소하지 않는다.
var wait_shift_release := false
var release_aim := Vector2.ZERO
var rewinding := false
var anchor_active := false
var anchor_prop_idx := -1
var anchor_player_p := Vector2.ZERO
var anchor_prop_p := Vector2.ZERO
var anchor_carrying := false
var rewound_backup := {}
var rewind_vel := Vector2.ZERO
var rewind_trail := []
var broken_tether := []
var rewind_sound_cd := 0.0
var rewind_elapsed := 0.0
var rewind_accum := 0.0
var rewound_chrono := {}

var snap_coyote := 0.0
var snap_coyote_vel := Vector2.ZERO
var snap_coyote_trail := []
var slowmo_accum := 0.0

# Unclamped Global 2D Smooth Camera
var cam_pos := Vector2.ZERO
var cam_zoom := 1.0
var vista_zoom_on := false
var cam_offset := Vector2.ZERO
var cam_look_x := 0.0
var cam_look_target := 0.0
var cam_dir_last := 0
var cam_dir_hold := 0.0

# Opening & Climax Finale Narrative State
var intro_active := false
var intro_timer := 0.0
var intro_wave_fired := false
var broken_rewind_flash := 0.0
var bell_chain_pull := 0.0
var bell_thud_pending := false
var bell_thud_timer := 0.0
var finale_active := false
var finale_timer := 0.0
var finale_bell_rung := false
var finale_fade := 0.0
var finale_petrify := 0.0

# UI Navigation & Hover state
var menu_sel := 0
var mouse_vp := Vector2(-999, -999)
var ui_buttons := []

# Game feel & timing
var running := false
var paused := false
var pulse := 0
var clock := 0.0
var struck := -12.0
var reset_time := -10.0
var hitstop := 0
var shake := 0.0
var seal_pulse_t := 99.0

var wind_vis := 0.0
var low_g_vis := 0.0

var splash := []
var lantern_guide := -10.0
var korean := SystemFont.new()
var last_msg := ""
var until := -1.0
var gated := 0

# 저장값 → 오디오 → 월드 → 화면 순으로 준비한다. 화면이 첫 프레임부터 월드를 참조한다.
func _ready() -> void:
	mouse_vp = get_viewport().get_mouse_position()
	korean.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans KR", "Apple SD Gothic Neo", "Arial"])
	korean.font_weight = 600

	save_state = SaveData.load_save()
	unlocked_sector = int(save_state.get("unlocked_sector", 0))
	current_sector = int(save_state.get("current_sector", 0))
	learned = save_state.get("learned", {})

	audio = AudioEngine.new()
	add_child(audio)
	_apply_saved_settings()

	stage = 0 if unlocked_sector == 0 else current_sector
	anchor_zone = stage
	for zi in stage:
		latched_zones[zi] = true
	cur_spec = _default_spec()
	room = _make_world()
	_snap_camera()

	sky_layer = CanvasLayer.new()
	sky_layer.layer = -10
	add_child(sky_layer)
	sky_rect = ColorRect.new()
	sky_rect.size = Vector2(1600.0, 900.0)
	sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky_rect.material = sky_mat
	sky_layer.add_child(sky_rect)

	paint = PaintRenderer.new()
	add_child(paint)

func _apply_saved_settings() -> void:
	var st: Dictionary = save_state.get("settings", {})
	audio.apply_settings(float(st.get("sfx_vol", 0.95)), float(st.get("bgm_vol", 0.90)), false)
	var fs: bool = bool(st.get("fullscreen", false))
	var cur_fs: bool = (get_window().mode == Window.MODE_FULLSCREEN)
	if fs != cur_fs and DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_FULLSCREEN if fs else Window.MODE_WINDOWED

func persist_all() -> void:
	save_state["current_sector"] = current_sector
	save_state["unlocked_sector"] = unlocked_sector
	save_state["learned"] = learned
	SaveData.write_save(save_state)

func set_muted(m: bool) -> void:
	if audio != null:
		var st: Dictionary = save_state.get("settings", {})
		audio.apply_settings(float(st.get("sfx_vol", 0.95)), float(st.get("bgm_vol", 0.90)), m)

func sfx(id: String, pitch := 1.0, vol_add := 0.0) -> void:
	if audio != null:
		audio.play(id, pitch, vol_add)

func mark_learned(key: String) -> void:
	if not bool(learned.get(key, false)):
		learned[key] = true
		persist_all()

func notify(s: String) -> void:
	last_msg = s
	until = clock + 2.5

func _check_in_overlook(cur_w: World) -> bool:
	if cur_w == null:
		return false
	var cfg_z: Dictionary = cur_w.cfg
	if not cfg_z.has("overlook"):
		return false
	var ov: Rect2 = cfg_z["overlook"]
	var orig: Vector2 = World.zone_origin(cur_w.active_zone)
	return Rect2(orig + ov.position, ov.size).has_point(cur_w.active().p)

# 넓은 지형과 연출 구간에서는 시야를 넓힌다. 카메라 배율은 물리 속력을 바꾸지 않는다.
func _target_zoom_for(cur_w: World) -> float:
	if cur_w == null:
		return 1.0
	if finale_active:
		return lerpf(0.92, 0.54, clampf(finale_timer / 16.0, 0.0, 1.0))
	if title_overlay and stage == 0:
		return 0.84
	if intro_active and stage == 0:
		return 0.82
	if vista_zoom_on:
		var zb: Rect2 = cur_w.zone_boxes[clampi(stage, 0, cur_w.zone_boxes.size() - 1)]
		return clampf(minf(1520.0 / zb.size.x, 820.0 / zb.size.y), 0.46, 0.90)
	if in_overlook:
		return 0.56
	if bool(cur_w.cfg.get("quiet", false)):
		return 0.62
	return 0.94

func _target_camera_for(cur_w: World, z := -1.0) -> Vector2:
	if cur_w == null:
		return Vector2.ZERO
	var ez: float = _target_zoom_for(cur_w) if z <= 0.0 else z
	var view_w: float = 1600.0 / ez
	var view_h: float = 900.0 / ez
	if finale_active:
		var fc: Vector2 = cur_w.active().p + Vector2(190.0, -56.0)
		return fc - Vector2(view_w * 0.5, view_h * 0.5)
	if title_overlay and stage == 0:
		return Vector2(12.0, 24.0)
	if intro_active and stage == 0:
		# Subtle non-spoiler framing: player already sits quietly on Zone 0 floor with rain bridge far left
		return Vector2(-10.0, 6.0)
	if vista_zoom_on:
		var zb: Rect2 = cur_w.zone_boxes[clampi(stage, 0, cur_w.zone_boxes.size() - 1)]
		return zb.get_center() - Vector2(view_w * 0.5, view_h * 0.5)

	# Unclamped continuous global camera — tracks smoothly across every forward & backward seam!
	var focus = cur_w.active()
	var look_x: float = cam_look_x if not focus.dead else 0.0
	var pan_y: float = -110.0 if in_overlook else 0.0
	return Vector2(focus.p.x + look_x - view_w * 0.5, focus.p.y + pan_y - view_h * 0.56)

# 잠깐 방향을 바꿀 때는 카메라를 유지하고, 같은 방향으로 계속 달릴 때만 앞쪽을 더 보여 준다.
func _update_camera_look(cur_w: World, delta: float) -> void:
	if cur_w == null or vista_zoom_on or title_overlay or finale_active:
		cam_look_target = 0.0
		cam_look_x = lerpf(cam_look_x, 0.0, 1.0 - exp(-3.5 * delta))
		return
	var focus = cur_w.active()
	if focus.dead:
		cam_dir_hold = 0.0
		cam_look_target = 0.0
	elif absf(focus.v.x) > 85.0:
		var move_dir: int = 1 if focus.v.x > 0.0 else -1
		if move_dir == cam_dir_last:
			cam_dir_hold += delta
		else:
			cam_dir_last = move_dir
			cam_dir_hold = 0.0
		if cam_dir_hold >= 0.22:
			cam_look_target = float(move_dir) * 78.0
	else:
		cam_dir_hold = 0.0
		cam_look_target = lerpf(cam_look_target, 0.0, 1.0 - exp(-0.8 * delta))
	cam_look_x = lerpf(cam_look_x, cam_look_target, 1.0 - exp(-2.4 * delta))

func _snap_camera() -> void:
	cam_look_x = 0.0
	cam_look_target = 0.0
	cam_dir_last = 0
	cam_dir_hold = 0.0
	cam_zoom = _target_zoom_for(room)
	cam_pos = _target_camera_for(room, cam_zoom)

func start_play_from_title(from_beginning := false) -> void:
	title_overlay = false
	paused = false
	settings_open = false
	finale_active = false
	finale_timer = 0.0
	finale_fade = 0.0
	finale_petrify = 0.0
	broken_rewind_flash = 0.0
	if from_beginning:
		stage = 0
		anchor_zone = 0
		current_sector = 0
		latched_zones.clear()
		attempts.clear()
		persisted.clear()
		persisted_stack.clear()
		past_husks.clear()
		_reset(false)
		_snap_camera()
	if stage == 0 and (unlocked_sector == 0 or from_beginning):
		intro_active = true
		intro_timer = 0.0
		intro_wave_fired = false
		cam_pos = Vector2(-10.0, 6.0)
		cam_zoom = 0.82
	sfx("enter_stage")

func jump_to_sector(idx: int) -> void:
	var target: int = clampi(idx, 0, unlocked_sector)
	stage = target
	anchor_zone = target
	current_sector = target
	latched_zones.clear()
	for zi in target:
		latched_zones[zi] = true
	title_overlay = false
	paused = false
	settings_open = false
	finale_active = false
	finale_timer = 0.0
	finale_bell_rung = false
	finale_fade = 0.0
	finale_petrify = 0.0
	intro_active = false
	intro_timer = 0.0
	broken_rewind_flash = 0.0
	bell_thud_pending = false
	bell_thud_timer = 0.0
	attempts.clear()
	persisted.clear()
	persisted_stack.clear()
	if paint != null and paint.has_method("clear_rewind_ghosts"):
		paint.clear_rewind_ghosts()
	_reset(false)
	_snap_camera()
	persist_all()
	sfx("threshold_pass")

func _default_spec() -> Dictionary:
	var sc: Dictionary = World.get_sector_cfg(anchor_zone)
	var gp: Vector2 = World.zone_origin(anchor_zone) + (sc["spawn"] as Vector2)
	return {"tick": 0, "pos": gp, "vel": Vector2.ZERO}

func _make_world() -> World:
	var traces := []
	var specs := []
	for att in attempts:
		traces.append(att["trace"])
		specs.append(att["spec"])
	specs.append(cur_spec)
	return World.new(attempts.size() + 1, anchor_zone, persisted, traces, specs, latched_zones, past_husks)

# 이번 시도의 입력과 되감기 기록을 비운다. keep_spec이 참이면 중간 분리 지점에서 다시 시작한다.
func _reset(keep_spec := false) -> void:
	wait_shift_release = false
	if not keep_spec:
		cur_spec = _default_spec()
	room = _make_world()
	track = PackedByteArray()
	cur_snaps = {}
	cur_pins = {}
	cur_grips = {}
	cur_trace = []
	frames.clear()
	rewind_cache.clear()
	rewind_cache_start = -1
	splash.clear()
	rewinding = false
	rewind_cache.clear()
	rewind_cache_start = -1
	anchor_active = false
	anchor_prop_idx = -1
	rewound_backup = {}
	rewind_vel = Vector2.ZERO
	rewind_trail.clear()
	rewind_elapsed = 0.0
	rewind_accum = 0.0
	rewound_chrono.clear()
	if paint != null and paint.has_method("clear_rewind_ghosts"):
		paint.clear_rewind_ghosts()
	snap_coyote = 0.0
	snap_coyote_vel = Vector2.ZERO
	snap_coyote_trail.clear()
	pulse = 0
	gated = _sample()
	paused = false
	settings_open = false
	running = false
	struck = -12.0
	reset_time = clock
	until = -1.0
	hitstop = 0
	bell_thud_pending = false
	bell_thud_timer = 0.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not title_overlay and not finale_active and running:
		paused = true
		pulse = 0

# 되감기 전의 미래는 잔향에게 넘기고 현재 조작자는 분리한 틱부터 등장한다.
func _mid_loop_split() -> bool:
	if not rewinding or attempts.size() >= 3:
		return false
	if rewound_backup.is_empty() or rewound_backup["inputs"].size() <= room.tick + 4:
		return false
	var split_tick: int = room.tick
	var split_pos: Vector2 = anchor_player_p if anchor_active else room.active().p
	var split_chrono: Array = rewound_chrono.keys()
	persisted_stack.append(persisted.duplicate(true))
	persisted = room.export_persisted()
	attempts.append(rewound_backup.duplicate(true))
	mark_learned("echo")
	mark_learned("split")
	cur_spec = {"tick": split_tick, "pos": split_pos, "vel": Vector2.ZERO}
	_reset(true)
	if not split_chrono.is_empty():
		cur_pins[split_tick] = {"chrono_levers": split_chrono}
	running = true
	for _t in split_tick:
		if room.tick % SNAP_STRIDE == 0:
			frames[room.tick] = room.freeze()
		if room.tick % 4 == 0:
			cur_trace.append(Vector2(0, 9999))
		track.append(0)
		_advance(0)
	sfx("split")
	_add_shake(0.32)
	_emit_burst(split_pos - Vector2(0, 32), Color(0.68, 0.76, 0.80), 10, 125.0)
	splash.append([clock, "split", split_pos - Vector2(0, 32), Vector2.ZERO])
	return true

# 설정의 순환 순서와 HUD 문구를 한곳에서 관리한다. 저장 파일에는 언어와 무관한 키를 쓴다.
const SNAP_LABELS := {"both": "Space / 좌클릭", "space": "Space", "mouse": "좌클릭"}

func snap_input() -> String:
	var mode := str(save_state["settings"].get("snap_input", "both"))
	return mode if SNAP_LABELS.has(mode) else "both"

func mouse_pickup() -> bool:
	return bool(save_state["settings"].get("mouse_pickup", true))

# 카메라 확대, 이동, 흔들림까지 반영한 몸 중심과 커서를 같은 화면 좌표로 비교한다.
# 커서가 중심의 조준 제외 반경 안에 있으면 작은 떨림으로 방향이 뒤집히지 않도록 정면을 사용한다.
func aim_direction() -> Vector2:
	var actor := room.active()
	var origin: Vector2 = paint._to_screen(actor.p - Vector2(0, 34))
	var offset := mouse_vp - origin
	if offset.length_squared() <= AIM_DEADZONE * AIM_DEADZONE:
		return Vector2(actor.face, 0)
	return offset.normalized()

func current_snap_candidate() -> Vector2:
	if room == null or anchor_active or (not rewinding and snap_coyote <= 0.0):
		return Vector2.ZERO
	var actor := room.active()
	if actor.dead or not actor.spawned or actor.carried_by >= 0:
		return Vector2.ZERO
	var source := rewind_vel if rewinding else snap_coyote_vel
	return World.compute_snap_velocity(source, aim_direction(), actor.air_snaps)

# 마우스를 다시 읽지 않아도 잔향이 같은 속도로 튕기도록 최종 벡터를 기록한다.
func _trigger_rewind_snap() -> bool:
	var snap_v: Vector2 = current_snap_candidate()
	if snap_v == Vector2.ZERO:
		if rewinding:
			sfx("dull_snap")
		return false
	var trail_src: Array = rewind_trail.duplicate() if rewinding else snap_coyote_trail.duplicate()
	var keep_chrono: Array = rewound_chrono.keys()
	rewinding = false
	rewind_cache.clear()
	rewind_cache_start = -1
	rewound_backup = {}
	rewind_elapsed = 0.0
	rewind_accum = 0.0
	rewound_chrono.clear()
	snap_coyote = 0.0
	snap_coyote_vel = Vector2.ZERO
	broken_tether = [clock, trail_src]
	rewind_trail.clear()
	snap_coyote_trail.clear()
	wait_shift_release = Input.is_key_pressed(KEY_SHIFT)
	gated |= World.JUMP
	pulse = 0
	mark_learned("snap")
	var snap_tick: int = room.tick
	cur_snaps[snap_tick] = snap_v
	if not keep_chrono.is_empty():
		cur_pins[snap_tick] = {"chrono_levers": keep_chrono}
		for li in keep_chrono:
			room.levers[int(li)].on = true
	running = true
	if room.tick % SNAP_STRIDE == 0:
		frames[room.tick] = room.freeze()
	if room.tick % 4 == 0:
		var act = room.active()
		cur_trace.append(Vector2(0, 9999) if act.dead else act.p)
	track.append(0)
	_advance(0)
	_handle_events()
	return true

func _emit_burst(global_2d: Vector2, col: Color, count := 6, spd := 95.0) -> void:
	for _i in count:
		var ang: float = randf() * TAU
		var mag: float = randf_range(0.35, 1.0) * spd
		dust_fx.append({
			"p": global_2d + Vector2(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0)),
			"v": Vector2(cos(ang) * mag, sin(ang) * mag - spd * 0.28),
			"col": col,
			"r": randf_range(1.6, 3.8),
			"age": 0.0,
			"life": randf_range(0.28, 0.72),
		})
	if dust_fx.size() > 180:
		dust_fx = dust_fx.slice(dust_fx.size() - 180)

func _add_shake(amount: float) -> void:
	if bool(save_state.get("settings", {}).get("shake_on", true)):
		shake = maxf(shake, amount)

# 설정은 화면에 표시하는 정수 %로 저장한다. 그릴 때만 0~1 범위로 변환한다.
func aim_opacity(key: String) -> float:
	return float(save_state["settings"][key]) / 100.0

func execute_ui_action(action_id: String) -> void:
	sfx("ui_back" if action_id == "close_settings" else ("pause_close" if action_id == "pause_resume" else ("pause_open" if action_id == "open_pause" else "ui_click")))
	var st: Dictionary = save_state["settings"]
	match action_id:
		"title_start": start_play_from_title(false)
		"title_new": start_play_from_title(true)
		"title_settings": settings_open = true; confirm_reset_save = false; menu_sel = 0
		"title_quit": persist_all(); get_tree().quit()
		"toggle_vista":
			vista_zoom_on = not vista_zoom_on
			sfx("vista_open" if vista_zoom_on else "vista_close")
		"close_settings":
			settings_open = false; confirm_reset_save = false; menu_sel = 0; persist_all()
		"sfx_down":
			st["sfx_vol"] = clampf(snappedf(float(st.get("sfx_vol", 0.95)) - 0.15, 0.05), 0.0, 1.0)
			_apply_saved_settings(); persist_all()
		"sfx_up":
			st["sfx_vol"] = clampf(snappedf(float(st.get("sfx_vol", 0.95)) + 0.15, 0.05), 0.0, 1.0)
			_apply_saved_settings(); persist_all()
		"bgm_down":
			st["bgm_vol"] = clampf(snappedf(float(st.get("bgm_vol", 0.90)) - 0.15, 0.05), 0.0, 1.0)
			_apply_saved_settings(); persist_all()
		"bgm_up":
			st["bgm_vol"] = clampf(snappedf(float(st.get("bgm_vol", 0.90)) + 0.15, 0.05), 0.0, 1.0)
			_apply_saved_settings(); persist_all()
		"arrow_opacity", "dot_opacity":
			# 막대의 원하는 지점을 클릭하면 바로 해당 비율로 이동한다.
			var fraction := (mouse_vp.x - PaintRenderer.BAR_LEFT) / PaintRenderer.BAR_WIDTH
			st[action_id] = roundi(clampf(fraction, 0.0, 1.0) * 100.0)
			persist_all()
		"arrow_opacity_down", "arrow_opacity_up", "dot_opacity_down", "dot_opacity_up":
			# ± 버튼은 한 번에 1%p씩 미세 조정한다. 두 설정은 독립적으로 저장한다.
			var key := action_id.get_slice("_", 0) + "_opacity"
			var change := 1 if action_id.ends_with("_up") else -1
			st[key] = clampi(int(st[key]) + change, 0, 100)
			persist_all()
		"reset_aim":
			st.merge(SaveData.AIM_DEFAULTS, true)
			persist_all()
		"toggle_snap":
			var modes := SNAP_LABELS.keys()
			st["snap_input"] = modes[(modes.find(snap_input()) + 1) % modes.size()]
			persist_all()
		"toggle_pickup":
			st["mouse_pickup"] = not mouse_pickup()
			persist_all()
		"toggle_shake":
			st["shake_on"] = not bool(st.get("shake_on", true)); persist_all()
		"toggle_fs":
			var fs: bool = not (get_window().mode == Window.MODE_FULLSCREEN)
			st["fullscreen"] = fs
			get_window().mode = Window.MODE_FULLSCREEN if fs else Window.MODE_WINDOWED
			persist_all()
		"reset_progress":
			if not confirm_reset_save:
				confirm_reset_save = true; notify("한 번 더 누르면 진행도가 초기화됩니다")
			else:
				current_sector = 0; unlocked_sector = 0; anchor_zone = 0; stage = 0
				latched_zones.clear(); learned.clear(); past_husks.clear()
				attempts.clear(); persisted.clear(); persisted_stack.clear()
				confirm_reset_save = false; _reset(false); _snap_camera(); persist_all()
				notify("모든 진행도가 초기화되었습니다")
		"pause_resume": paused = false; settings_open = false
		"open_pause": paused = true; settings_open = false; menu_sel = 0; pulse = 0
		"pause_restart":
			attempts.clear(); persisted.clear(); persisted_stack.clear()
			_reset(false); _snap_camera()
		"pause_settings": settings_open = true; confirm_reset_save = false; menu_sel = 0
		"pause_quit": persist_all(); get_tree().quit()
		_:
			if action_id.begins_with("scrub_"):
				jump_to_sector(int(action_id.substr(6)))

func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion or ev is InputEventMouseButton:
		mouse_vp = ev.position
	if ev is InputEventMouseButton and ev.pressed:
		# 메뉴 버튼을 먼저 소비해야 설정을 닫는 클릭으로 물체까지 던지지 않는다.
		if ev.button_index == MOUSE_BUTTON_LEFT:
			for button in ui_buttons:
				if (button["rect"] as Rect2).has_point(mouse_vp):
					execute_ui_action(str(button["id"]))
					return
		if title_overlay or settings_open or paused or finale_active:
			return
		# 반발 조준 중인 클릭은 투척이나 들기로 전달하지 않는다.
		if rewinding or snap_coyote > 0.0:
			if ev.button_index == MOUSE_BUTTON_LEFT and snap_input() != "space":
				_trigger_rewind_snap()
			return
		if intro_active and intro_timer < 2.0:
			return
		# 버튼을 누른 순간의 소지 상태로 한 동작만 예약한다. 누르고 있어도 반복하지 않는다.
		if room.active().carry_kind >= 0:
			if ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
				release_aim = aim_direction() if ev.button_index == MOUSE_BUTTON_LEFT else Vector2.ZERO
				pulse |= World.RELEASE
		elif mouse_pickup() and ev.button_index == MOUSE_BUTTON_LEFT:
			pulse |= World.GRIP
		return

	if not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var code: int = ev.physical_keycode if ev.physical_keycode else ev.keycode
	if code == KEY_F11:
		execute_ui_action("toggle_fs"); return
	if settings_open:
		if code == KEY_ESCAPE: execute_ui_action("close_settings")
		return
	if finale_active:
		return

	if title_overlay:
		var t_acts := ["title_start", "title_new", "title_settings", "title_quit"] if unlocked_sector > 0 else ["title_start", "title_settings", "title_quit"]
		if code in [KEY_UP, KEY_W]:
			menu_sel = (menu_sel - 1 + t_acts.size()) % t_acts.size()
			sfx("ui_hover")
		elif code in [KEY_DOWN, KEY_S]:
			menu_sel = (menu_sel + 1) % t_acts.size()
			sfx("ui_hover")
		elif code in [KEY_ENTER, KEY_SPACE]:
			execute_ui_action(t_acts[clampi(menu_sel, 0, t_acts.size() - 1)])
		elif code in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT]:
			start_play_from_title(false)
			running = true
		return

	if code == KEY_ESCAPE:
		paused = not paused; settings_open = false; menu_sel = 0; pulse = 0
		sfx("pause_open" if paused else "pause_close"); return

	if paused:
		var p_acts := ["pause_resume", "pause_restart", "pause_settings", "pause_quit"]
		if code in [KEY_UP, KEY_W]: menu_sel = (menu_sel - 1 + p_acts.size()) % p_acts.size(); sfx("ui_hover")
		elif code in [KEY_DOWN, KEY_S]: menu_sel = (menu_sel + 1) % p_acts.size(); sfx("ui_hover")
		elif code in [KEY_ENTER, KEY_SPACE]: execute_ui_action(p_acts[menu_sel])
		return

	match code:
		KEY_SPACE, KEY_W:
			if rewinding or snap_coyote > 0.0:
				if code == KEY_SPACE and snap_input() != "mouse":
					_trigger_rewind_snap()
				return
			pulse |= World.JUMP
		KEY_R:
			if rewinding:
				if _mid_loop_split(): return
			if not track.is_empty() and attempts.size() < 3:
				persisted_stack.append(persisted.duplicate(true))
				persisted = room.export_persisted()
				attempts.append({"inputs": track, "snaps": cur_snaps, "pins": cur_pins, "grips": cur_grips, "trace": cur_trace, "spec": cur_spec})
				mark_learned("echo")
			else:
				notify("X  마지막 잔향 지우기" if attempts.size() >= 3 else "움직인 뒤 R로 잔향을 남깁니다")
				return
			_reset(false)
			var env_key: String = str(room.cfg.get("env", "CALM")).to_lower()
			if room.cycle >= 1 and env_key in ["tide", "frost", "dilate", "monsoon", "phase", "wind", "gravity"]:
				sfx("cycle_" + env_key)
			else:
				sfx("echo_spawn")
		KEY_Z:
			_reset(false)
		KEY_X:
			if attempts.size() > 0:
				attempts.pop_back()
				persisted = persisted_stack.pop_back() if persisted_stack.size() > 0 else {}
			else:
				persisted.clear()
			_reset(false)
		KEY_E:
			if not mouse_pickup() and not rewinding and snap_coyote <= 0.0 and room.active().carry_kind < 0:
				pulse |= World.GRIP
		KEY_V:
			vista_zoom_on = not vista_zoom_on
			mark_learned("vista")
			sfx("vista_open" if vista_zoom_on else "vista_close")
		KEY_ENTER:
			running = true

# 한 번만 실행하는 클릭은 pulse에서 꺼낸다. 이동과 점프는 누르고 있는 동안 매 틱 읽는다.
func _sample() -> int:
	var k := pulse
	pulse = 0
	for pair in [
		[KEY_LEFT, World.LEFT], [KEY_A, World.LEFT],
		[KEY_RIGHT, World.RIGHT], [KEY_D, World.RIGHT],
		[KEY_SPACE, World.JUMP], [KEY_W, World.JUMP],
		[KEY_DOWN, World.DOWN], [KEY_S, World.DOWN],
	]:
		if Input.is_physical_key_pressed(pair[0]):
			k |= pair[1]
	gated &= k
	return k & (~gated)

# 이전 잔향들의 과거 입력과 현재 플레이어 입력을 같은 틱으로 맞춘다.
# 되감기 캐시를 재구성할 때도 이 함수를 호출하므로 여기서는 실시간 입력을 읽지 않는다.
func _advance(mask: int) -> void:
	var t_now: int = room.tick
	var inputs := []
	var snaps := []
	var pins := []
	var grips := []
	for i in attempts.size():
		var att: Dictionary = attempts[i]
		var arr: PackedByteArray = att["inputs"]
		inputs.append(arr[t_now] if t_now < arr.size() else 0)
		var sn_d: Dictionary = att["snaps"]
		snaps.append(sn_d.get(t_now, Vector2.ZERO))
		var pn_d: Dictionary = att["pins"]
		if pn_d.has(t_now):
			pins.append(pn_d[t_now])
		var gr_d: Dictionary = att.get("grips", {})
		grips.append(gr_d.get(t_now, {}))
	inputs.append(mask)
	snaps.append(cur_snaps.get(t_now, Vector2.ZERO))
	if cur_pins.has(t_now):
		pins.append(cur_pins[t_now])
	grips.append(cur_grips.get(t_now, {}))
	room.step(inputs, snaps, pins, grips)
	if not room.last_live_grip_intent.is_empty():
		cur_grips[t_now] = room.last_live_grip_intent.duplicate()

func _prune_dict_after(d: Dictionary, end_tick: int) -> void:
	var to_del := []
	for k in d.keys():
		if int(k) >= end_tick:
			to_del.append(k)
	for k in to_del:
		d.erase(k)

# 잘라 내기 전의 미래를 보관해야 Shift+R로 그 미래를 잔향으로 분리할 수 있다.
func _begin_rewind() -> void:
	if finale_active:
		if broken_rewind_flash <= 0.01:
			broken_rewind_flash = 1.0
			sfx("dull_snap")
			_add_shake(0.32)
			_emit_burst(room.active().p - Vector2(0, 36), Color(0.56, 0.62, 0.68), 10, 120.0)
		return
	rewinding = true
	rewind_cache.clear()
	rewind_cache_start = -1
	snap_coyote = 0.0
	mark_learned("rewind")
	rewound_backup = {
		"inputs": track.duplicate(), "snaps": cur_snaps.duplicate(true),
		"pins": cur_pins.duplicate(true), "grips": cur_grips.duplicate(true),
		"trace": cur_trace.duplicate(), "spec": cur_spec.duplicate(true),
	}
	rewind_trail.clear()
	var act = room.active()
	rewind_vel = Vector2.ZERO if (act.foot != World.FREE and act.v.length() < 10.0) else -act.v
	rewind_elapsed = 0.0
	rewind_accum = 0.0
	rewound_chrono.clear()
	for li in room.levers.size():
		if room.levers[li].chrono and room.levers[li].on:
			rewound_chrono[li] = true
	anchor_prop_idx = room.stillstone_anchor_idx(room.people.size() - 1)
	if anchor_prop_idx >= 0:
		anchor_active = true
		anchor_player_p = act.p
		anchor_prop_p = room.props[anchor_prop_idx].p
		anchor_carrying = (act.carry_kind == 0 and act.carry_id == anchor_prop_idx)
		mark_learned("anchor")
		sfx("anchor_start")
	else:
		anchor_active = false

# 고정석을 사용했다면 위치를 고정한다. 그 외에는 공중에서 속도와 횟수 조건을 만족할 때만 추가 조준 시간을 준다.
func _finish_rewind() -> void:
	var keep_chrono: Array = rewound_chrono.keys()
	if anchor_active and anchor_prop_idx >= 0:
		var pd := {
			"pi": room.people.size() - 1, "pp": anchor_player_p,
			"pri": anchor_prop_idx, "prp": anchor_prop_p, "carrying": anchor_carrying,
		}
		if not keep_chrono.is_empty():
			pd["chrono_levers"] = keep_chrono
		cur_pins[room.tick] = pd
		_apply_live_anchor_pin()
	else:
		if not keep_chrono.is_empty():
			cur_pins[room.tick] = {"chrono_levers": keep_chrono}
		var act = room.active()
		if act.foot == World.FREE and rewind_vel.length() >= World.SNAP_MIN_SPEED and not act.dead and act.air_snaps < World.MAX_AIR_SNAPS:
			snap_coyote = SNAP_WINDOW
			snap_coyote_vel = rewind_vel
			snap_coyote_trail = rewind_trail.duplicate()
			slowmo_accum = 0.0
	for li in keep_chrono:
		var idx: int = int(li)
		if idx >= 0 and idx < room.levers.size():
			room.levers[idx].on = true
	rewinding = false
	rewind_cache.clear()
	rewind_cache_start = -1
	anchor_active = false
	anchor_prop_idx = -1
	rewound_backup = {}
	rewind_trail.clear()
	rewind_elapsed = 0.0
	rewind_accum = 0.0
	rewound_chrono.clear()
	sfx("rewind_end")

func _apply_live_anchor_pin() -> void:
	var a = room.active()
	a.p = anchor_player_p; a.last = anchor_player_p; a.v = Vector2.ZERO; a.dead = false; a.spawned = true
	if anchor_prop_idx >= 0 and anchor_prop_idx < room.props.size():
		var pr = room.props[anchor_prop_idx]
		pr.p = anchor_prop_p; pr.last = anchor_prop_p; pr.v = Vector2.ZERO
		if anchor_carrying:
			if pr.carrier >= 0 and pr.carrier != room.people.size() - 1:
				room.people[pr.carrier].carry_kind = -1; room.people[pr.carrier].carry_id = -1
			pr.carrier = room.people.size() - 1; a.carry_kind = 0; a.carry_id = anchor_prop_idx
		elif pr.carrier >= 0:
			room.people[pr.carrier].carry_kind = -1; room.people[pr.carrier].carry_id = -1; pr.carrier = -1

func _back() -> void:
	var min_tick: int = int(cur_spec.get("tick", 0))
	rewind_elapsed += World.DT
	# 매번 반올림하면 1.1배가 1배가 된다. 소수 부분을 다음 틱에 넘겨 배속을 보존한다.
	var ramp := clampf(rewind_elapsed / maxf(World.DT, REWIND_RAMP_SECONDS), 0.0, 1.0)
	var speed_mul := lerpf(REWIND_START, REWIND_MAX, ramp)
	rewind_accum += speed_mul
	var steps: int = int(floorf(rewind_accum))
	rewind_accum -= float(steps)
	if steps <= 0:
		return
	var end: int = maxi(min_tick, room.tick - steps)
	# 가장 가까운 과거 스냅샷부터 필요한 구간만 재생하고 같은 구간에서는 캐시를 사용한다.
	var start: int = end - (end % SNAP_STRIDE)
	var offset: int = end - start
	if rewind_cache_start == start and offset >= 0 and offset < rewind_cache.size():
		room.restore(rewind_cache[offset])
	else:
		if not frames.has(start):
			return
		room.restore(frames[start])
		rewind_cache.clear()
		rewind_cache.append(room.freeze())
		while room.tick < end:
			_advance(track[room.tick])
			rewind_cache.append(room.freeze())
		rewind_cache_start = start
	track.resize(end)
	_prune_dict_after(cur_snaps, end)
	_prune_dict_after(cur_pins, end)
	_prune_dict_after(cur_grips, end)
	cur_trace.resize(int(end / 4) + 1 if end > 0 else 0)
	if not rewound_chrono.is_empty():
		for li in rewound_chrono.keys():
			var idx: int = int(li)
			if idx >= 0 and idx < room.levers.size():
				room.levers[idx].on = true
		for gt in room.gates:
			var want_o: bool = gt.latched or (room.channel_active(gt.ch) != gt.inverted)
			gt.open_t = 1.0 if want_o else 0.0
	if anchor_active:
		_apply_live_anchor_pin()
		rewind_vel = Vector2.ZERO
	else:
		var act = room.active()
		rewind_vel = Vector2.ZERO if (act.foot != World.FREE and act.v.length() < 10.0) else -act.v
		rewind_trail.append(act.p - Vector2(0, 32))
		if rewind_trail.size() > 36:
			rewind_trail.pop_front()
	running = end > min_tick or anchor_active
	splash.clear(); pulse = 0
	if clock - rewind_sound_cd > 0.105:
		rewind_sound_cd = clock
		var spd: float = rewind_vel.length() if not anchor_active else 220.0
		sfx("rewind_tick", 0.68 + clampf(spd / 950.0, 0.0, 1.25), -4.5)

# 물리 계산에서 발생한 사건을 소리와 시각 효과로 변환한다. 과거를 재계산할 때는 호출하지 않는다.
func _handle_events() -> void:
	for e in room.events:
		var kind: String = str(e[0])
		if kind == "step":
			var act_p: Vector2 = room.active().p
			var zi_s: int = room.zone_at(act_p)
			var on_ice: bool = room.is_icy_at(act_p) or (room.water_frozen_at(zi_s) and absf(act_p.y - room.water_y_at(zi_s)) < 12.0)
			var ero: float = float(room.cfg.get("erosion", 0.0))
			var in_puddle := false
			var orig_z: Vector2 = World.zone_origin(zi_s)
			for pd in Campaigns.SECTORS[zi_s].get("puddles", []):
				var pr_g := Rect2(orig_z + (pd as Rect2).position, (pd as Rect2).size)
				if act_p.x >= pr_g.position.x and act_p.x <= pr_g.end.x and absf(act_p.y - pr_g.end.y) < 18.0:
					in_puddle = true
					puddle_ripples.append({"x": act_p.x, "y": pr_g.position.y + 4.0, "age": 0.0, "max_r": randf_range(34.0, 58.0)})
					if puddle_ripples.size() > 28:
						puddle_ripples.pop_front()
					_emit_burst(Vector2(act_p.x, pr_g.position.y + 2.0), Color(0.56, 0.68, 0.74, 0.62), 4, 52.0)
					break
			if in_puddle:
				sfx("water", randf_range(1.45, 1.85), -9.0)
			else:
				sfx("step_ice" if on_ice else "step_stone", randf_range(0.86, 1.16))
			if ero > 0.35 and audio != null:
				sfx("step_hollow", randf_range(0.92, 1.14), lerpf(-8.0, -1.0, ero))
			if not in_puddle:
				_emit_burst(e[1], Color(0.72, 0.80, 0.84) if on_ice else Color(0.46, 0.42, 0.38), 2, 42.0)
			continue
		sfx(kind)
		match kind:
			"jump":
				mark_learned("jump")
				_emit_burst(e[1], Color(0.56, 0.52, 0.46), 4, 58.0)
			"land":
				_emit_burst(e[1], Color(0.50, 0.46, 0.40), 5, 72.0)
			"water":
				_emit_burst(e[1], Color(0.52, 0.68, 0.72), 9, 118.0)
			"pick": mark_learned("grab")
			"pick_self": mark_learned("grab_self")
			"lever", "lever_off", "chrono_lever":
				mark_learned("lever")
				if kind == "chrono_lever":
					_add_shake(0.24)
					_emit_burst(e[1], Color(0.78, 0.64, 0.41), 10, 95.0)
			"bell":
				struck = clock; seal_pulse_t = 0.0; bell_chain_pull = 1.0; bell_thud_pending = true; bell_thud_timer = 0.95; hitstop = 4; _add_shake(0.85)
				_emit_burst(e[1], Color(0.85, 0.68, 0.40), 18, 165.0)
				_emit_burst(e[1] + Vector2(0.0, -240.0), Color(0.42, 0.44, 0.48, 0.72), 14, 110.0)
			"seal_break":
				_add_shake(0.58)
				_emit_burst(e[1], Color(0.74, 0.58, 0.36), 20, 145.0)
			"echo_recoil":
				hitstop = 3; _add_shake(0.40)
				_emit_burst(e[1], Color(0.66, 0.72, 0.76), 14, 130.0)
			"finale_exit":
				finale_active = true; finale_timer = 0.0; finale_bell_rung = false
				sfx("rain_swell")
			"snap":
				mark_learned("snap"); hitstop = 2; _add_shake(0.38)
				_emit_burst(e[1], Color(0.74, 0.76, 0.78), 8, 92.0)
			"resonance":
				mark_learned("vault"); hitstop = 3; _add_shake(0.46)
			"bounce", "bounce_pad":
				hitstop = 2; _add_shake(0.32)
			"anvil_drop":
				hitstop = 2; _add_shake(0.48)
				_emit_burst(e[1], Color(0.48, 0.44, 0.38), 8, 96.0)
			"crumble_break":
				_add_shake(0.26)
				_emit_burst(e[1], Color(0.52, 0.40, 0.30), 12, 118.0)
			"spike_hit":
				hitstop = 3; _add_shake(0.42)
				_emit_burst(e[1], Color(0.62, 0.22, 0.24), 10, 115.0)
			"throw_self":
				mark_learned("hijack"); _add_shake(0.28)
			"escape_grip":
				sfx("jump", 0.88)
				_add_shake(0.18)
				_emit_burst(e[1], Color(0.22, 0.24, 0.28), 8, 95.0)
			"need_lantern":
				lantern_guide = clock; _add_shake(0.20)
		if kind in ["bell", "water", "land", "lock", "jump", "cast", "throw_self", "resonance", "bounce", "bounce_pad", "bump", "diverge", "stone", "anvil_drop", "hover_lock", "crumble_crack", "crumble_break", "spike_hit", "snap", "split", "skid", "echo_recoil"]:
			splash.append([clock, kind, e[1], e[2] if e.size() > 2 else Vector2.ZERO])

# 경계를 충분히 넘은 뒤에만 체크포인트를 바꾼다. 이전 구역의 잔향은 눌림판 위에 남는다.
func _update_continuous_zone() -> void:
	if finale_active or room == null:
		return
	var act = room.active()
	if act.dead:
		return
	var cur_z: int = room.zone_at(act.p)
	room.active_zone = cur_z
	room.cfg = Campaigns.SECTORS[cur_z]
	stage = cur_z

	if cur_z == anchor_zone:
		return
	# Backtracking anchor protection: walking back (e.g. 3 -> 2) NEVER hijacks R/X respawn or erases Echoes!
	if cur_z < anchor_zone:
		return
	var zb: Rect2 = room.zone_boxes[cur_z]
	var margin_x: float = minf(act.p.x - zb.position.x, zb.end.x - act.p.x)
	var margin_y: float = minf(act.p.y - zb.position.y, zb.end.y - act.p.y)
	# Hysteresis ensures zero flicker when standing right on a shared doorway!
	if minf(margin_x, margin_y) < 90.0:
		return

	# Option 3: NEVER magically latch normal puzzle gates open! Only record rung Great Bell landmarks.
	var old_z: int = anchor_zone
	var bo_old = room.zone_bell(old_z)
	if bo_old != null and bo_old.broken:
		latched_zones[old_z] = true

	# Crystallize Echoes left behind into real hazy smoky husks that physically weigh down plates!
	for i in maxi(0, room.people.size() - 1):
		var ep = room.people[i]
		if not ep.dead and ep.spawned:
			var hk_d := {"p": ep.p, "face": ep.face, "t": clock}
			past_husks.append(hk_d)
			var hk_obj := World.Husk.new(ep.p, ep.face, room.zone_at(ep.p), false, clock)
			room.husks.append(hk_obj)
			room.physical_husks.append(hk_obj)
	if past_husks.size() > 26:
		past_husks.pop_front()

	# In-place loop-window handoff — ZERO teleport, ZERO world rebuild, ZERO camera snap!
	anchor_zone = cur_z
	current_sector = cur_z
	if cur_z > unlocked_sector:
		unlocked_sector = cur_z
	persist_all()

	# Fractal-Echo rule: the surviving player is ALWAYS a lantern-less echo!
	act.has_lantern = false
	# 인원 배열을 한 명으로 줄이기 전에 물체 쪽의 운반자 번호도 해제한다.
	# 이전 번호가 남으면 다음 구역에서 물체를 집을 수 없고 발판 무게 계산도 잘못된다.
	for prop in room.props:
		if prop.carrier >= 0:
			prop.carrier = -1
			prop.foot = World.FREE
	act.carried_by = -1
	act.carry_kind = -1
	act.carry_id = -1
	room.people = [act]
	attempts.clear()
	persisted.clear()
	persisted_stack.clear()
	room.refresh_cycle(1)
	room.tick = 0
	cur_spec = {"tick": 0, "pos": act.p, "vel": act.v, "face": act.face, "walk": act.walk}
	track.clear()
	cur_snaps.clear()
	cur_pins.clear()
	cur_grips.clear()
	cur_trace.clear()
	frames.clear()
	rewind_cache.clear()
	rewind_cache_start = -1
	frames[0] = room.freeze()

# 일시정지와 연출을 먼저 확인하고, 되감기 또는 정방향 중 하나만 진행한다. 한 틱에 입력 기록은 한 번만 추가한다.
func _physics_process(_dt: float) -> void:
	if finale_active:
		if Input.is_key_pressed(KEY_SHIFT):
			_begin_rewind()
		return
	if title_overlay or paused:
		return
	if hitstop > 0:
		hitstop -= 1; return

	var shift_down: bool = Input.is_key_pressed(KEY_SHIFT)
	if not shift_down:
		wait_shift_release = false
	if shift_down and not wait_shift_release:
		if not rewinding and room.tick > int(cur_spec.get("tick", 0)):
			_begin_rewind()
		if rewinding:
			_back(); return
	elif rewinding:
		_finish_rewind()

	if snap_coyote > 0.0:
		snap_coyote = maxf(0.0, snap_coyote - World.DT)
		slowmo_accum += SNAP_SLOWMO
		if slowmo_accum < 1.0:
			return
		slowmo_accum -= 1.0

	if intro_active and not paused:
		# Allow player to stand up and take control immediately after 0.8s by pressing A/D/Space
		if intro_timer >= 0.8 and (Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_SPACE)):
			intro_active = false
			intro_timer = 2.6
	if intro_active and intro_timer < 2.0:
		return
	var mask: int = _sample()
	if mask != 0:
		running = true
		var spawn_gp: Vector2 = World.zone_origin(anchor_zone) + (Campaigns.SECTORS[anchor_zone]["spawn"] as Vector2)
		if (mask & (World.LEFT | World.RIGHT)) != 0 and absf(room.active().p.x - spawn_gp.x) > 55.0:
			mark_learned("move")
	if not running:
		return

	if room.tick % SNAP_STRIDE == 0:
		frames[room.tick] = room.freeze()
	if room.tick % 4 == 0:
		var act = room.active()
		cur_trace.append(Vector2(0, 9999) if act.dead else act.p)
	if mask & World.RELEASE:
		# 클릭 후 다음 물리 틱 전에 마우스가 움직여도 클릭 시점의 방향을 유지한다.
		cur_grips[room.tick] = {"aim": release_aim}
	track.append(mask)
	_advance(mask)
	# 추가 조준 시간 중 착지했다면 공중의 낙하 속력을 다시 사용할 수 없다.
	if snap_coyote > 0.0 and (room.active().foot != World.FREE or room.active().dead):
		snap_coyote = 0.0
	_handle_events()
	_update_continuous_zone()

func _process(delta: float) -> void:
	if not paused:
		clock += delta
		seal_pulse_t += delta
		broken_rewind_flash = maxf(0.0, broken_rewind_flash - delta * 2.2)
		bell_chain_pull = maxf(0.0, bell_chain_pull - delta * 0.36)
		if bell_thud_pending:
			bell_thud_timer -= delta
			if bell_thud_timer <= 0.0:
				bell_thud_pending = false
				sfx("stone", 0.52, 1.5)
				sfx("gate_open", 0.58, 0.5)
				_add_shake(0.62)
				if room != null:
					var act_top := Vector2(room.active().p.x, room.zone_boxes[room.active_zone].position.y + 24.0)
					_emit_burst(act_top, Color(0.42, 0.44, 0.48, 0.78), 18, 120.0)
					_emit_burst(act_top + Vector2(-180.0, 0.0), Color(0.38, 0.40, 0.44, 0.68), 10, 95.0)
					_emit_burst(act_top + Vector2(180.0, 0.0), Color(0.38, 0.40, 0.44, 0.68), 10, 95.0)
	if intro_active and not paused:
		intro_timer += delta
		# Subtle non-spoiler awakening: ZERO wave cast sound, ZERO burst particles!
		if intro_timer >= 2.6:
			intro_active = false
	var keep_rip := []
	for rp in puddle_ripples:
		var rpd: Dictionary = rp
		rpd["age"] = float(rpd["age"]) + delta
		if float(rpd["age"]) < 1.35:
			keep_rip.append(rpd)
	puddle_ripples = keep_rip
	# Physical dark ash-smoke scattering when running past any Husk!
	if not paused and room != null and not title_overlay and not finale_active:
		var act_hk = room.active()
		if act_hk.spawned and not act_hk.dead and absf(act_hk.v.x) > 70.0:
			for hk in room.husks:
				var dx_h: float = absf(act_hk.p.x - hk.p.x)
				var dy_h: float = absf(act_hk.p.y - hk.p.y)
				if dx_h < 76.0 and dy_h < 68.0 and randf() < minf(0.85, delta * 28.0):
					var dir_h: float = signf(act_hk.v.x)
					dust_fx.append({
						"p": hk.p + Vector2(randf_range(-14.0, 14.0), randf_range(-56.0, -8.0)),
						"v": Vector2(dir_h * randf_range(55.0, 135.0), randf_range(-38.0, 12.0)),
						"col": Color(0.24, 0.28, 0.34, 0.56),
						"r": randf_range(2.4, 5.2),
						"age": 0.0,
						"life": randf_range(0.42, 0.92),
					})
			if dust_fx.size() > 220:
				dust_fx = dust_fx.slice(dust_fx.size() - 220)
	title_alpha = move_toward(title_alpha, 1.0 if title_overlay else 0.0, delta * 1.45)

	var keep_fx := []
	for pt in dust_fx:
		var d: Dictionary = pt
		d["age"] = float(d["age"]) + delta
		if float(d["age"]) < float(d["life"]):
			var vel: Vector2 = d["v"]
			vel.y += 180.0 * delta
			d["v"] = vel
			d["p"] = (d["p"] as Vector2) + vel * delta
			keep_fx.append(d)
	dust_fx = keep_fx

	if finale_active:
		finale_timer += delta
		finale_petrify = clampf((finale_timer - 0.8) / 6.8, 0.0, 1.0)
		# The REAL Lantern-Bearer walks out into the silver rain while the player petrifies!
		if room != null:
			room.master_pos.x += 92.0 * delta
			room.master_walk += delta * 1.45
			room.master_face = 1
			if finale_petrify > 0.05 and finale_petrify < 0.98 and randf() < 0.25:
				var sp_d: Vector2 = room.active().p + Vector2(randf_range(-16.0, 16.0), randf_range(-58.0, -8.0))
				dust_fx.append({"p": sp_d, "v": Vector2(randf_range(-14.0, 14.0), randf_range(-42.0, -18.0)), "col": Color(0.14, 0.16, 0.20, 0.55), "r": randf_range(2.2, 4.8), "age": 0.0, "life": randf_range(0.7, 1.3)})
		if finale_timer >= 13.5 and not finale_bell_rung:
			finale_bell_rung = true
			sfx("finale_bell_distant")
		finale_fade = clampf((finale_timer - 16.5) / 3.2, 0.0, 1.0)
		if finale_timer >= 20.0:
			finale_active = false; finale_timer = 0.0; finale_fade = 0.0; finale_petrify = 0.0; broken_rewind_flash = 0.0
			stage = 0; anchor_zone = 0; current_sector = 0
			attempts.clear(); persisted.clear(); persisted_stack.clear()
			_reset(false); title_overlay = true; title_alpha = 1.0; _snap_camera()

	if room != null:
		in_overlook = _check_in_overlook(room)
		_update_camera_look(room, delta)
		var tz: float = _target_zoom_for(room)
		var z_spd: float = -1.6 if finale_active else (-2.4 if (bool(room.cfg.get("quiet", false)) or in_overlook) else -5.2)
		cam_zoom = lerpf(cam_zoom, tz, 1.0 - exp(z_spd * delta))
		var target_c: Vector2 = _target_camera_for(room, cam_zoom)
		var cam_spd: float = 1.8 if finale_active else (2.6 if in_overlook else 5.0)
		cam_pos.x = lerpf(cam_pos.x, target_c.x, 1.0 - exp(-cam_spd * delta))
		cam_pos.y = lerpf(cam_pos.y, target_c.y, 1.0 - exp(-cam_spd * delta))
		var act_p: Vector2 = room.active().p
		var target_wind: float = 2.0 if room.has_gale_at(act_p) else (1.0 if room.has_updraft_at(act_p) else 0.0)
		wind_vis = lerpf(wind_vis, target_wind, minf(1.0, delta * 4.5))
		var target_g: float = 1.0 if room.gravity_at(act_p) < World.G_BASE * 0.8 else 0.0
		low_g_vis = lerpf(low_g_vis, target_g, minf(1.0, delta * 3.8))

		if audio != null:
			var env_s: String = room.env_at(act_p)
			var mood_s: String = str(room.cfg.get("mood", "upper"))
			var wb: Dictionary = room.basin_at(act_p)
			var sub := false
			if not wb.is_empty():
				var w_env: String = str(wb["env"])
				var w_arr: Array = wb["water_arr"]
				var wy: float = float(w_arr[mini(room.cycle, w_arr.size() - 1)])
				sub = (not (w_env == "FROST" and room.cycle >= 2)) and (act_p.y - 34.0 > wy)
			var near_rain: bool = (act_p.x < 680.0 and act_p.x > -2400.0 and act_p.y < 1050.0)
			audio.update_layers(attempts.size(), wind_vis, low_g_vis, delta, mood_s, env_s, rewinding, paused, sub, finale_active, near_rain, bool(room.cfg.get("quiet", false)))

	if shake > 0.001:
		shake = maxf(0.0, shake - delta * 2.8)
		cam_offset = Vector2(sin(clock * 73.0), cos(clock * 61.0)) * (shake * shake * 11.0)
	else:
		cam_offset = Vector2.ZERO
	while splash.size() > 0 and clock - float(splash[0][0]) > 1.8:
		splash.pop_front()
	if not broken_tether.is_empty() and clock - float(broken_tether[0]) > 0.65:
		broken_tether.clear()
