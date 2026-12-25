extends Node2D
# AGAIN v4.0 — Main game state machine:
# - HOME screen, Dual-Track Chapter Select (Main Campaign I~VI + Tutorial I~VI)
# - Smooth Scrolling Look-Ahead Camera for wide multi-screen worlds (up to 4000x1350!)
# - Sleek Esc Pause Menu, Settings, Save Persistence, Cinema Highlight Replay
# - Forgiving 0.38s Post-Shift Slow-Mo Bullet-Time Rewind Snap + Stage Workshop.

const World = preload("res://world.gd")
const SaveData = preload("res://save_data.gd")
const AudioEngine = preload("res://audio.gd")
const EditorCtrl = preload("res://editor.gd")

var mode := "HOME" # "HOME", "CHAPTERS", "PLAY", "EDITOR"
var chapter_tab := "campaign" # "campaign" or "tutorial"
var wing_idx := 0 # 0: 서곡, 1: 교차, 2: 역설, 3: 금역
var settings_open := false
var confirm_reset_save := false

var save_state := {}
var unlocked_main := 0
var cleared_main := {}
var best_main := {}
var unlocked_tut := 0
var cleared_tut := {}
var best_tut := {}
var learned := {}

var track_mode := "campaign" # "campaign" or "tutorial"
var stage := 0
var playing_custom := false
var custom_play_cfg := {}

var room: World
var audio: Node
var editor
var attempts := []
var persisted := {}
var persisted_stack := []

# Live attempt recording buffers
var track := PackedByteArray()
var cur_snaps := {}
var cur_pins := {}
var cur_trace := []
var cur_spec := {}
var frames := {}

# Shift Rewind + Post-Shift Bullet-Time Coyote Window
var rewinding := false
var anchor_active := false
var anchor_prop_idx := -1
var anchor_player_p := Vector2.ZERO
var anchor_prop_p := Vector2.ZERO
var anchor_carrying := false
var rewound_backup := {}
var rewind_vel := Vector2.ZERO
var rewind_peak_vel := Vector2.ZERO
var rewind_peak_age := 0
var rewind_trail := []
var broken_tether := []
var rewind_sound_cd := 0.0
var rewind_elapsed := 0.0
var rewind_accum := 0.0
var rewind_sweet_spot := false
var rewound_chrono := {} # Chrono-lever indices that stay ON across Shift rewind!

var snap_coyote := 0.0
var snap_coyote_vel := Vector2.ZERO
var snap_coyote_trail := []
var slowmo_accum := 0.0

# Smooth Scrolling Camera + Dynamic Vista Zoom (V)
var cam_pos := Vector2.ZERO
var cam_zoom := 1.0
var vista_zoom_on := false
var cam_offset := Vector2.ZERO
var cam_look_x := 0.0
var cam_look_target := 0.0
var cam_dir_last := 0
var cam_dir_hold := 0.0

# Cinema Highlight Replay
var replaying := false
var win_rec := {}
var replay_world: World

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
var stage_enter_time := 0.0
var hitstop := 0
var shake := 0.0

var water_vis_y := 950.0
var wind_vis := 0.0
var low_g_vis := 0.0

var splash := []
var lantern_guide := -10.0
var korean := SystemFont.new()
var last_msg := ""
var until := -1.0
var gated := 0

func _ready() -> void:
	korean.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans KR", "Apple SD Gothic Neo", "Arial"])
	korean.font_weight = 600

	save_state = SaveData.load_save()
	unlocked_main = int(save_state.get("unlocked_main", 0))
	cleared_main = save_state.get("cleared_main", {})
	best_main = save_state.get("best_main", {})
	unlocked_tut = int(save_state.get("unlocked_tut", 0))
	cleared_tut = save_state.get("cleared_tut", {})
	best_tut = save_state.get("best_tut", {})
	learned = save_state.get("learned", {})

	audio = AudioEngine.new()
	add_child(audio)
	_apply_saved_settings()

	editor = EditorCtrl.new(self)
	editor.load_from_save(save_state.get("custom_stages", []))

	track_mode = "campaign"
	stage = unlocked_main
	cur_spec = _default_spec()
	room = _make_world()
	water_vis_y = room.water_y
	_snap_camera()

	add_child(preload("res://paint.gd").new())

func _apply_saved_settings() -> void:
	var st: Dictionary = save_state.get("settings", {})
	audio.apply_settings(float(st.get("sfx_vol", 0.85)), float(st.get("bgm_vol", 0.75)), false)
	var fs := bool(st.get("fullscreen", false))
	var cur_fs := (get_window().mode == Window.MODE_FULLSCREEN)
	if fs != cur_fs and DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_FULLSCREEN if fs else Window.MODE_WINDOWED

func persist_all() -> void:
	save_state["unlocked_main"] = unlocked_main
	save_state["cleared_main"] = cleared_main
	save_state["best_main"] = best_main
	save_state["unlocked_tut"] = unlocked_tut
	save_state["cleared_tut"] = cleared_tut
	save_state["best_tut"] = best_tut
	save_state["learned"] = learned
	if editor != null:
		save_state["custom_stages"] = editor.export_for_save()
	SaveData.write_save(save_state)

func set_muted(m: bool) -> void:
	if audio != null:
		var st: Dictionary = save_state.get("settings", {})
		audio.apply_settings(float(st.get("sfx_vol", 0.85)), float(st.get("bgm_vol", 0.75)), m)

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

func viewport_mouse(raw_pos: Vector2) -> Vector2:
	var vp_size := Vector2(get_viewport_rect().size)
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return raw_pos
	return get_canvas_transform().affine_inverse() * raw_pos

func track_unlocked(trk: String) -> int:
	return unlocked_main if trk == "campaign" else unlocked_tut

func track_cleared(trk: String) -> Dictionary:
	return cleared_main if trk == "campaign" else cleared_tut

func track_best(trk: String) -> Dictionary:
	return best_main if trk == "campaign" else best_tut

func _target_zoom_for(cur_w: World) -> float:
	if cur_w == null: return 1.0
	if vista_zoom_on:
		return clampf(minf(1540.0 / cur_w.world_w, 840.0 / cur_w.world_h), 0.38, 0.88)
	if cur_w.world_w > 2900.0 or cur_w.world_h > 1250.0:
		return 0.82 # Monumental scale framing!
	if cur_w.world_w > 1800.0 or cur_w.world_h > 960.0:
		return 0.90
	return 1.0

func _target_camera_for(cur_w: World, z := -1.0) -> Vector2:
	if cur_w == null:
		return Vector2.ZERO
	var ez: float = _target_zoom_for(cur_w) if z <= 0.0 else z
	var view_w: float = 1600.0 / ez
	var view_h: float = 900.0 / ez
	if vista_zoom_on:
		return Vector2((cur_w.world_w - view_w) * 0.5, (cur_w.world_h - view_h) * 0.5)
	var max_x := maxf(0.0, cur_w.world_w - view_w)
	var max_y := maxf(0.0, cur_w.world_h - view_h)
	var focus := cur_w.active()
	if replaying and cur_w.win and cur_w.striker >= 0 and cur_w.striker < cur_w.people.size():
		focus = cur_w.people[cur_w.striker]
	var look_x := cam_look_x if not focus.dead else 0.0
	var tx := clampf(focus.p.x + look_x - view_w * 0.5, 0.0, max_x)
	var ty := clampf(focus.p.y - view_h * 0.58, 0.0, max_y)
	return Vector2(tx, ty)

func _update_camera_look(cur_w: World, delta: float) -> void:
	if cur_w == null or vista_zoom_on:
		cam_look_target = 0.0
		cam_look_x = lerpf(cam_look_x, 0.0, 1.0 - exp(-3.5 * delta))
		return
	var focus := cur_w.active()
	if replaying and cur_w.win and cur_w.striker >= 0 and cur_w.striker < cur_w.people.size():
		focus = cur_w.people[cur_w.striker]
	if focus.dead:
		cam_dir_hold = 0.0
		cam_look_target = 0.0
	elif absf(focus.v.x) > 85.0:
		var move_dir := 1 if focus.v.x > 0.0 else -1
		if move_dir == cam_dir_last:
			cam_dir_hold += delta
		else:
			cam_dir_last = move_dir
			cam_dir_hold = 0.0
		if cam_dir_hold >= 0.22:
			cam_look_target = float(move_dir) * 78.0
	else:
		cam_dir_hold = 0.0
		# Gently settle near current side rather than snapping back to center when paused briefly
		cam_look_target = lerpf(cam_look_target, 0.0, 1.0 - exp(-0.8 * delta))
	cam_look_x = lerpf(cam_look_x, cam_look_target, 1.0 - exp(-2.4 * delta))

func _snap_camera() -> void:
	cam_look_x = 0.0
	cam_look_target = 0.0
	cam_dir_last = 0
	cam_dir_hold = 0.0
	cam_zoom = _target_zoom_for(room)
	cam_pos = _target_camera_for(room, cam_zoom)

func go_home() -> void:
	mode = "HOME"
	paused = false
	settings_open = false
	confirm_reset_save = false
	replaying = false
	playing_custom = false
	vista_zoom_on = false
	menu_sel = 0
	cam_zoom = 1.0
	cam_pos = Vector2.ZERO
	track_mode = "campaign"
	stage = clampi(unlocked_main, 0, 23)
	cur_spec = _default_spec()
	room = _make_world()
	water_vis_y = room.water_y

func open_chapters(tab := "", w_i := -1) -> void:
	mode = "CHAPTERS"
	paused = false
	settings_open = false
	vista_zoom_on = false
	if tab in ["campaign", "tutorial"]:
		chapter_tab = tab
	if w_i >= 0:
		wing_idx = clampi(w_i, 0, 3)
	elif chapter_tab == "campaign":
		wing_idx = clampi(unlocked_main / 6, 0, 3)
	menu_sel = clampi((unlocked_main % 6) if chapter_tab == "campaign" and (unlocked_main / 6 == wing_idx) else (unlocked_tut if chapter_tab == "tutorial" else 0), 0, 5)

func open_editor() -> void:
	mode = "EDITOR"
	paused = false
	settings_open = false
	replaying = false
	playing_custom = false
	editor._rebuild_ui()

func start_stage(id: int, trk := "campaign") -> void:
	var unl := track_unlocked(trk)
	if id > unl:
		sfx("dull_snap")
		notify("이전 장면을 먼저 해결해야 열립니다")
		return
	track_mode = trk
	playing_custom = false
	custom_play_cfg = {}
	mode = "PLAY"
	paused = false
	settings_open = false
	_enter(id)

# Backward-compatible helper for scripts calling start_campaign_stage
func start_campaign_stage(id: int, trk := "campaign") -> void:
	start_stage(id, trk)

func start_custom_playtest(cfg_dict: Dictionary) -> void:
	playing_custom = true
	custom_play_cfg = cfg_dict.duplicate(true)
	mode = "PLAY"
	paused = false
	settings_open = false
	attempts.clear()
	persisted.clear()
	persisted_stack.clear()
	win_rec.clear()
	stage_enter_time = clock
	_reset(false)
	water_vis_y = room.water_y
	wind_vis = 0.0
	low_g_vis = 0.0
	sfx("enter_stage")
	_snap_camera()

func _default_spec() -> Dictionary:
	var sp: Vector2 = custom_play_cfg["spawn"] if playing_custom and custom_play_cfg.has("spawn") else World.get_stage_cfg(track_mode, stage)["spawn"]
	return {"tick": 0, "pos": sp, "vel": Vector2.ZERO}

func _make_world() -> World:
	var traces := []
	var specs := []
	for att in attempts:
		traces.append(att["trace"])
		specs.append(att["spec"])
	specs.append(cur_spec)
	if playing_custom:
		return World.new(attempts.size() + 1, -1, persisted, traces, specs, custom_play_cfg, "custom")
	return World.new(attempts.size() + 1, stage, persisted, traces, specs, {}, track_mode)

func _reset(keep_spec := false) -> void:
	replaying = false
	replay_world = null
	if not keep_spec:
		cur_spec = _default_spec()
	room = _make_world()
	track = PackedByteArray()
	cur_snaps = {}
	cur_pins = {}
	cur_trace = []
	frames.clear()
	splash.clear()
	rewinding = false
	anchor_active = false
	anchor_prop_idx = -1
	rewound_backup = {}
	rewind_vel = Vector2.ZERO
	rewind_peak_vel = Vector2.ZERO
	rewind_trail.clear()
	rewind_elapsed = 0.0
	rewind_accum = 0.0
	rewind_sweet_spot = false
	rewound_chrono.clear()
	snap_coyote = 0.0
	snap_coyote_vel = Vector2.ZERO
	snap_coyote_trail.clear()
	pulse = 0
	gated = 0
	gated = _sample()
	paused = false
	settings_open = false
	running = false
	struck = -12.0
	reset_time = clock
	until = -1.0
	hitstop = 0
	_snap_camera()
	queue_redraw()

func _enter(id: int) -> void:
	stage = clampi(id, 0, World.get_stages(track_mode).size() - 1)
	attempts.clear()
	persisted.clear()
	persisted_stack.clear()
	win_rec.clear()
	stage_enter_time = clock
	_reset(false)
	water_vis_y = room.water_y
	wind_vis = 0.0
	low_g_vis = 0.0
	sfx("enter_stage")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "PLAY" and running and not room.win:
		paused = true
		pulse = 0

func _mid_loop_split() -> bool:
	if not rewinding or attempts.size() >= 3:
		return false
	if rewound_backup.is_empty() or rewound_backup["inputs"].size() <= room.tick + 4:
		return false
	var split_tick := room.tick
	var split_pos := anchor_player_p if anchor_active else room.active().p
	var split_chrono := rewound_chrono.keys()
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
		if room.tick % 60 == 0:
			frames[room.tick] = room.freeze()
		if room.tick % 4 == 0:
			cur_trace.append(Vector2(0, 9999))
		track.append(0)
		_advance(0)
	sfx("split")
	_add_shake(0.35)
	splash.append([clock, "split", split_pos - Vector2(0, 32), Vector2.ZERO])
	return true

func current_snap_candidate() -> Vector2:
	var steer := int(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A))
	if rewinding and not anchor_active:
		var best_v = rewind_peak_vel if rewind_peak_vel.length() >= rewind_vel.length() else rewind_vel
		return World.compute_snap_velocity(best_v, steer)
	if snap_coyote > 0.0:
		return World.compute_snap_velocity(snap_coyote_vel, steer)
	return Vector2.ZERO

func _trigger_rewind_snap() -> bool:
	var snap_v := current_snap_candidate()
	if snap_v == Vector2.ZERO:
		if rewinding:
			sfx("dull_snap")
		return false
	var trail_src := rewind_trail.duplicate() if rewinding else snap_coyote_trail.duplicate()
	var hit_sweet := rewinding and rewind_sweet_spot
	var keep_chrono := rewound_chrono.keys()
	if hit_sweet:
		snap_v = Vector2(clampf(snap_v.x * 1.05, -650.0, 650.0), clampf(snap_v.y * 1.06, -1240.0, 620.0))
	rewinding = false
	rewound_backup = {}
	rewind_elapsed = 0.0
	rewind_accum = 0.0
	rewind_sweet_spot = false
	rewound_chrono.clear()
	snap_coyote = 0.0
	snap_coyote_vel = Vector2.ZERO
	broken_tether = [clock, trail_src]
	rewind_trail.clear()
	snap_coyote_trail.clear()
	gated |= World.JUMP
	pulse = 0
	mark_learned("snap")
	var snap_tick := room.tick
	cur_snaps[snap_tick] = snap_v
	if not keep_chrono.is_empty():
		cur_pins[snap_tick] = {"chrono_levers": keep_chrono}
		for li in keep_chrono:
			room.levers[int(li)].on = true
	running = true
	if room.tick % 60 == 0:
		frames[room.tick] = room.freeze()
	if room.tick % 4 == 0:
		var act = room.active()
		cur_trace.append(Vector2(0, 9999) if act.dead else act.p)
	track.append(0)
	_advance(0)
	_handle_events()
	if hit_sweet:
		sfx("snap", 1.15, 1.5)
	return true

func _start_cinema_replay() -> void:
	if win_rec.is_empty():
		return
	replaying = true
	var r_atts: Array = win_rec["attempts"]
	var r_traces := []
	var r_specs := []
	for att in r_atts:
		r_traces.append(att["trace"])
		r_specs.append(att["spec"])
	if playing_custom:
		replay_world = World.new(r_atts.size(), -1, win_rec["persisted"], r_traces, r_specs, custom_play_cfg, "custom")
	else:
		replay_world = World.new(r_atts.size(), stage, win_rec["persisted"], r_traces, r_specs, {}, track_mode)
	cam_pos = _target_camera_for(replay_world)
	splash.clear()
	struck = -12.0
	sfx("save", 1.15)

func _add_shake(amount: float) -> void:
	if bool(save_state.get("settings", {}).get("shake_on", true)):
		shake = maxf(shake, amount)

func execute_ui_action(action_id: String) -> void:
	sfx("copy_code" if action_id == "win_copy_replay" else ("ui_back" if action_id in ["back_home", "close_settings"] else ("pause_close" if action_id == "pause_resume" else ("pause_open" if action_id == "open_pause" else "ui_click"))))
	var st: Dictionary = save_state["settings"]
	match action_id:
		"home_continue":
			start_stage(unlocked_main, "campaign")
		"home_tutorials":
			open_chapters("tutorial")
		"home_chapters":
			open_chapters("campaign")
		"home_editor":
			open_editor()
		"home_settings":
			settings_open = true; confirm_reset_save = false; menu_sel = 0
		"home_quit":
			persist_all(); get_tree().quit()
		"tab_campaign":
			chapter_tab = "campaign"; wing_idx = clampi(unlocked_main / 6, 0, 3); menu_sel = clampi(unlocked_main % 6, 0, 5)
		"tab_tutorial":
			chapter_tab = "tutorial"; menu_sel = clampi(unlocked_tut, 0, 5)
		"wing_0", "wing_1", "wing_2", "wing_3":
			chapter_tab = "campaign"
			wing_idx = int(action_id.substr(5))
			menu_sel = 0
		"enter_selected":
			var target_id: int = (wing_idx * 6 + menu_sel) if chapter_tab == "campaign" else menu_sel
			start_stage(target_id, chapter_tab)
		"toggle_vista":
			vista_zoom_on = not vista_zoom_on
			sfx("vista_open" if vista_zoom_on else "vista_close")
		"back_home":
			go_home()
		"close_settings":
			settings_open = false; confirm_reset_save = false; menu_sel = 0; persist_all()
		"sfx_down":
			st["sfx_vol"] = clampf(snappedf(float(st.get("sfx_vol", 0.85)) - 0.15, 0.05), 0.0, 1.0)
			_apply_saved_settings(); persist_all()
		"sfx_up":
			st["sfx_vol"] = clampf(snappedf(float(st.get("sfx_vol", 0.85)) + 0.15, 0.05), 0.0, 1.0)
			_apply_saved_settings(); persist_all()
		"bgm_down":
			st["bgm_vol"] = clampf(snappedf(float(st.get("bgm_vol", 0.75)) - 0.15, 0.05), 0.0, 1.0)
			_apply_saved_settings(); persist_all()
		"bgm_up":
			st["bgm_vol"] = clampf(snappedf(float(st.get("bgm_vol", 0.75)) + 0.15, 0.05), 0.0, 1.0)
			_apply_saved_settings(); persist_all()
		"toggle_shake":
			st["shake_on"] = not bool(st.get("shake_on", true)); persist_all()
		"toggle_fs":
			var fs := not (get_window().mode == Window.MODE_FULLSCREEN)
			st["fullscreen"] = fs
			get_window().mode = Window.MODE_FULLSCREEN if fs else Window.MODE_WINDOWED
			persist_all()
		"reset_progress":
			if not confirm_reset_save:
				confirm_reset_save = true; notify("한 번 더 누르면 진행도가 초기화됩니다")
			else:
				unlocked_main = 0; cleared_main.clear(); best_main.clear()
				unlocked_tut = 0; cleared_tut.clear(); best_tut.clear(); learned.clear()
				confirm_reset_save = false; persist_all(); notify("모든 진행도가 초기화되었습니다")
		"pause_resume":
			paused = false; settings_open = false
		"open_pause":
			paused = true; settings_open = false; menu_sel = 0; pulse = 0
		"return_editor":
			open_editor()
		"pause_restart":
			paused = false; settings_open = false
			if playing_custom: start_custom_playtest(custom_play_cfg)
			else: _enter(stage)
		"pause_settings":
			settings_open = true; confirm_reset_save = false; menu_sel = 0
		"pause_chapters":
			if playing_custom: open_editor()
			else: open_chapters(track_mode)
		"pause_home":
			go_home()
		"win_next":
			if playing_custom:
				open_editor()
			elif stage + 1 < World.get_stages(track_mode).size():
				start_stage(stage + 1, track_mode)
			else:
				open_chapters(track_mode)
		"win_replay":
			if replaying: replaying = false
			else: _start_cinema_replay()
		"win_copy_replay":
			var code := SaveData.encode_replay_code(stage, win_rec, track_mode)
			if not code.is_empty():
				DisplayServer.clipboard_set(code)
				notify("하이라이트 리플레이 코드가 복사되었습니다!")
		_:
			if action_id.begins_with("chapter_"):
				start_stage(int(action_id.substr(8)), chapter_tab)

func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		mouse_vp = viewport_mouse(ev.position)
	if mode == "EDITOR":
		editor.handle_input(ev)
		return

	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
		mouse_vp = viewport_mouse(ev.position)
		for b in ui_buttons:
			if b["rect"].has_point(mouse_vp):
				execute_ui_action(b["id"])
				return

	if not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var code = ev.physical_keycode if ev.physical_keycode else ev.keycode

	if code == KEY_F11:
		execute_ui_action("toggle_fs"); return
	if settings_open:
		if code == KEY_ESCAPE: execute_ui_action("close_settings")
		return

	if mode == "HOME":
		var acts := ["home_continue", "home_chapters", "home_tutorials", "home_editor", "home_settings", "home_quit"]
		if code in [KEY_UP, KEY_W]: menu_sel = (menu_sel - 1 + acts.size()) % acts.size(); sfx("ui_hover")
		elif code in [KEY_DOWN, KEY_S]: menu_sel = (menu_sel + 1) % acts.size(); sfx("ui_hover")
		elif code in [KEY_ENTER, KEY_SPACE]: execute_ui_action(acts[menu_sel])
		return

	if mode == "CHAPTERS":
		if code == KEY_ESCAPE: go_home()
		elif code == KEY_TAB: execute_ui_action("tab_tutorial" if chapter_tab == "campaign" else "tab_campaign")
		elif code in [KEY_LEFT, KEY_A]: menu_sel = maxi(0, menu_sel - 1); sfx("ui_hover")
		elif code in [KEY_RIGHT, KEY_D]: menu_sel = mini(5, menu_sel + 1); sfx("ui_hover")
		elif code in [KEY_UP, KEY_W] and chapter_tab == "campaign": wing_idx = maxi(0, wing_idx - 1); sfx("ui_hover")
		elif code in [KEY_DOWN, KEY_S] and chapter_tab == "campaign": wing_idx = mini(3, wing_idx + 1); sfx("ui_hover")
		elif code in [KEY_ENTER, KEY_SPACE]:
			var gid: int = (wing_idx * 6 + menu_sel) if chapter_tab == "campaign" else menu_sel
			start_stage(gid, chapter_tab)
		return

	if code == KEY_ESCAPE:
		if replaying: replaying = false; sfx("ui_back"); return
		paused = not paused; settings_open = false; menu_sel = 0; pulse = 0; sfx("pause_open" if paused else "pause_close"); return

	if paused:
		var p_acts := ["pause_resume", "pause_restart", "pause_settings", "pause_chapters", "pause_home"]
		if code in [KEY_UP, KEY_W]: menu_sel = (menu_sel - 1 + p_acts.size()) % p_acts.size(); sfx("ui_hover")
		elif code in [KEY_DOWN, KEY_S]: menu_sel = (menu_sel + 1) % p_acts.size(); sfx("ui_hover")
		elif code in [KEY_ENTER, KEY_SPACE]: execute_ui_action(p_acts[menu_sel])
		return

	if code == KEY_TAB and playing_custom and not room.win:
		open_editor(); return

	if room.win:
		if code == KEY_TAB: execute_ui_action("win_replay"); return
		if code == KEY_C: execute_ui_action("win_copy_replay"); return
		if code in [KEY_R, KEY_ENTER, KEY_SPACE]: execute_ui_action("win_next"); return
		if code == KEY_Z: _reset(false); return

	match code:
		KEY_SPACE, KEY_W:
			if rewinding or snap_coyote > 0.0:
				if _trigger_rewind_snap(): return
			pulse |= World.JUMP
		KEY_R:
			if rewinding:
				if _mid_loop_split(): return
			if not track.is_empty() and attempts.size() < 3:
				persisted_stack.append(persisted.duplicate(true))
				persisted = room.export_persisted()
				attempts.append({"inputs": track, "snaps": cur_snaps, "pins": cur_pins, "trace": cur_trace, "spec": cur_spec})
				mark_learned("echo")
			else:
				notify("X  마지막 기록 지우기" if attempts.size() >= 3 else "먼저 움직인 뒤 R로 잔향을 남겨 보세요")
				return
			_reset(false)
			var env_key := str(room.cfg.get("env", "CALM")).to_lower()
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
			pulse |= World.GRIP
		KEY_V:
			vista_zoom_on = not vista_zoom_on
			mark_learned("vista")
			sfx("vista_open" if vista_zoom_on else "vista_close")
		KEY_ENTER:
			running = true

func _sample() -> int:
	var k := pulse
	pulse = 0
	for pair in [
		[KEY_LEFT, World.LEFT], [KEY_A, World.LEFT],
		[KEY_RIGHT, World.RIGHT], [KEY_D, World.RIGHT],
		[KEY_SPACE, World.JUMP], [KEY_W, World.JUMP],
		[KEY_E, World.GRIP],
		[KEY_DOWN, World.DOWN], [KEY_S, World.DOWN],
		[KEY_UP, World.UP],
	]:
		if Input.is_physical_key_pressed(pair[0]):
			k |= pair[1]
	gated &= k
	return k & (~gated)

func _advance_world(target_world: World, att_list: Array, live_mask: int, live_snaps: Dictionary, live_pins: Dictionary) -> void:
	var t_now := target_world.tick
	var inputs := []
	var snaps := []
	var pins := []
	for i in att_list.size():
		var att: Dictionary = att_list[i]
		var arr: PackedByteArray = att["inputs"]
		inputs.append(arr[t_now] if t_now < arr.size() else 0)
		snaps.append(att["snaps"].get(t_now, Vector2.ZERO))
		if att["pins"].has(t_now): pins.append(att["pins"][t_now])
	if live_mask >= 0:
		inputs.append(live_mask)
		snaps.append(live_snaps.get(t_now, Vector2.ZERO))
		if live_pins.has(t_now): pins.append(live_pins[t_now])
	target_world.step(inputs, snaps, pins)

func _advance(mask: int) -> void:
	_advance_world(room, attempts, mask, cur_snaps, cur_pins)

func _prune_dict_after(d: Dictionary, end_tick: int) -> void:
	var to_del := []
	for k in d.keys():
		if int(k) >= end_tick: to_del.append(k)
	for k in to_del: d.erase(k)

func _begin_rewind() -> void:
	rewinding = true
	snap_coyote = 0.0
	mark_learned("rewind")
	rewound_backup = {
		"inputs": track.duplicate(), "snaps": cur_snaps.duplicate(true),
		"pins": cur_pins.duplicate(true), "trace": cur_trace.duplicate(), "spec": cur_spec.duplicate(true),
	}
	rewind_trail.clear()
	rewind_vel = -room.active().v
	rewind_peak_vel = rewind_vel
	rewind_peak_age = 0
	rewind_elapsed = 0.0
	rewind_accum = 0.0
	rewind_sweet_spot = false
	rewound_chrono.clear()
	for li in room.levers.size():
		if room.levers[li].chrono and room.levers[li].on:
			rewound_chrono[li] = true
	anchor_prop_idx = room.stillstone_anchor_idx(room.people.size() - 1)
	if anchor_prop_idx >= 0:
		anchor_active = true
		anchor_player_p = room.active().p
		anchor_prop_p = room.props[anchor_prop_idx].p
		anchor_carrying = (room.active().carry_kind == 0 and room.active().carry_id == anchor_prop_idx)
		mark_learned("anchor")
		sfx("anchor_start")
	else:
		anchor_active = false

func _finish_rewind() -> void:
	var keep_chrono := rewound_chrono.keys()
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
		var best_v := rewind_peak_vel if rewind_peak_vel.length() >= rewind_vel.length() else rewind_vel
		if World.compute_snap_velocity(best_v, 0) != Vector2.ZERO and not room.active().dead:
			snap_coyote = 0.38
			snap_coyote_vel = best_v
			snap_coyote_trail = rewind_trail.duplicate()
			slowmo_accum = 0.0
	for li in keep_chrono:
		var idx: int = int(li)
		if idx >= 0 and idx < room.levers.size():
			room.levers[idx].on = true
	rewinding = false
	anchor_active = false
	anchor_prop_idx = -1
	rewound_backup = {}
	rewind_trail.clear()
	rewind_elapsed = 0.0
	rewind_accum = 0.0
	rewind_sweet_spot = false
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
	var min_tick: int = cur_spec.get("tick", 0)
	# Surgical rewind ramp: 1.35x initially for exact Snap/Split timing -> 2.0x cruise (down from frantic 3.0x!)
	rewind_elapsed += World.DT
	var speed_mul: float = lerpf(1.35, 2.0, clampf(rewind_elapsed / 0.28, 0.0, 1.0))
	rewind_accum += speed_mul
	var steps: int = int(floorf(rewind_accum))
	rewind_accum -= float(steps)
	if steps <= 0:
		return
	var end := maxi(min_tick, room.tick - steps)
	var start := end - end % 60
	if not frames.has(start): return
	var pre_v := room.active().v
	room.restore(frames[start])
	while room.tick < end:
		_advance(track[room.tick])
	track.resize(end)
	_prune_dict_after(cur_snaps, end)
	_prune_dict_after(cur_pins, end)
	cur_trace.resize(int(end / 4) + 1 if end > 0 else 0)
	# Chrono-Levers are rewind-immune: keep them visibly ON & their gates OPEN while rewinding!
	if not rewound_chrono.is_empty():
		for li in rewound_chrono.keys():
			var idx: int = int(li)
			if idx >= 0 and idx < room.levers.size():
				room.levers[idx].on = true
		for gt in room.gates:
			var want_o: bool = (room.channel_active(gt.ch) != gt.inverted)
			gt.open_t = 1.0 if want_o else 0.0
	if anchor_active:
		_apply_live_anchor_pin()
		rewind_sweet_spot = false
	else:
		var cand_v := -room.active().v
		if pre_v.length() > room.active().v.length(): cand_v = -pre_v
		rewind_vel = cand_v
		if cand_v.length() >= rewind_peak_vel.length() or rewind_peak_age > 68:
			rewind_peak_vel = cand_v; rewind_peak_age = 0
		else:
			rewind_peak_age += 1
		rewind_sweet_spot = (rewind_peak_vel.length() >= 300.0) and (rewind_vel.length() >= rewind_peak_vel.length() * 0.88)
		rewind_trail.append(room.active().p - Vector2(0, 32))
		if rewind_trail.size() > 36: rewind_trail.pop_front()
	running = end > min_tick or anchor_active
	splash.clear(); pulse = 0
	if clock - rewind_sound_cd > 0.105:
		rewind_sound_cd = clock
		var spd = rewind_peak_vel.length() if not anchor_active else 220.0
		sfx("rewind_tick", 0.68 + clampf(spd / 950.0, 0.0, 1.25), -6.5)

func _handle_events(target_world: World = null) -> void:
	var w_src = target_world if target_world != null else room
	for e in w_src.events:
		var kind: String = e[0]
		if kind == "step":
			var on_ice := w_src.is_icy() or (w_src.water_frozen() and absf(w_src.active().p.y - w_src.water_y) < 12.0)
			sfx("step_ice" if on_ice else "step_stone", randf_range(0.86, 1.16))
			continue
		sfx(kind)
		match kind:
			"jump": mark_learned("jump")
			"pick": mark_learned("grab")
			"pick_self": mark_learned("grab_self")
			"lever", "lever_off", "chrono_lever":
				mark_learned("lever")
				if kind == "chrono_lever":
					_add_shake(0.22)
					splash.append([clock, "chrono_lever", e[1], Vector2.ZERO])
			"bell":
				struck = clock
				if target_world == null:
					if not playing_custom:
						if track_mode == "campaign":
							cleared_main[stage] = true
							best_main[stage] = mini(attempts.size(), best_main.get(stage, 99))
							if stage >= unlocked_main and unlocked_main < 23: unlocked_main = stage + 1
						else:
							cleared_tut[stage] = true
							best_tut[stage] = mini(attempts.size(), best_tut.get(stage, 99))
							if stage >= unlocked_tut and unlocked_tut < 5: unlocked_tut = stage + 1
						persist_all()
					var all_atts := []
					for att in attempts: all_atts.append(att.duplicate(true))
					all_atts.append({"inputs": track.duplicate(), "snaps": cur_snaps.duplicate(true), "pins": cur_pins.duplicate(true), "trace": cur_trace.duplicate(), "spec": cur_spec.duplicate(true)})
					win_rec = {"attempts": all_atts, "persisted": persisted.duplicate(true), "end_tick": room.tick}
				hitstop = 4; _add_shake(0.85)
			"snap": mark_learned("snap"); hitstop = 3; _add_shake(0.58)
			"resonance": mark_learned("vault"); hitstop = 3; _add_shake(0.55)
			"bounce", "bounce_pad": hitstop = 2; _add_shake(0.38)
			"anvil_drop": hitstop = 2; _add_shake(0.52)
			"hover_lock": _add_shake(0.18)
			"crumble_break": _add_shake(0.28)
			"spike_hit": hitstop = 3; _add_shake(0.45)
			"throw_self": mark_learned("hijack"); _add_shake(0.30)
			"stone": _add_shake(0.32)
			"diverge": hitstop = 2; _add_shake(0.25)
			"need_lantern":
				lantern_guide = clock; _add_shake(0.20)
				notify("등불을 든 첫 번째 내가 살아남아 종에 닿아야 합니다")
		if kind in ["bell", "water", "land", "lock", "jump", "cast", "throw_self", "resonance", "bounce", "bounce_pad", "bump", "diverge", "stone", "anvil_drop", "hover_lock", "crumble_crack", "crumble_break", "spike_hit", "snap", "split", "skid"]:
			splash.append([clock, kind, e[1], e[2] if e.size() > 2 else Vector2.ZERO])

func _physics_process(_dt: float) -> void:
	if mode == "EDITOR":
		editor.process_pan(World.DT)
		return
	if mode != "PLAY" or paused:
		return
	if hitstop > 0:
		hitstop -= 1; return
	if replaying and replay_world != null:
		if not replay_world.win and replay_world.tick < win_rec["end_tick"] + 90:
			_advance_world(replay_world, win_rec["attempts"], -1, {}, {})
			_handle_events(replay_world)
		elif clock - struck > 2.2:
			replaying = false
		return
	if room.win:
		return

	var shift_down := Input.is_key_pressed(KEY_SHIFT)
	if shift_down:
		if not rewinding and room.tick > cur_spec.get("tick", 0):
			_begin_rewind()
		if rewinding:
			_back(); return
	elif rewinding:
		_finish_rewind()

	if snap_coyote > 0.0:
		snap_coyote = maxf(0.0, snap_coyote - World.DT)
		if Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_W):
			if _trigger_rewind_snap(): return
		slowmo_accum += 0.18
		if slowmo_accum < 1.0: return
		slowmo_accum -= 1.0

	var mask := _sample()
	if mask != 0:
		running = true
		if (mask & (World.LEFT | World.RIGHT)) != 0 and absf(room.active().p.x - room.cfg["spawn"].x) > 55.0:
			mark_learned("move")
	if not running:
		return

	var all_dead := true
	for a in room.people:
		if not a.dead: all_dead = false; break
	var any_moving := absf(room.speed) >= 1.0
	for pr in room.props:
		if not pr.dead and not pr.hover_locked and (pr.foot == World.FREE or absf(pr.v.x) > 5.0):
			any_moving = true
	if room.active().dead and all_dead and not any_moving:
		return
	if room.tick % 60 == 0: frames[room.tick] = room.freeze()
	if room.tick % 4 == 0:
		var act = room.active()
		cur_trace.append(Vector2(0, 9999) if act.dead else act.p)
	track.append(mask)
	_advance(mask)
	_handle_events()

func _mood_for_theme(th_idx: int) -> String:
	match th_idx:
		1, 2, 8: return "foundry"
		4, 9: return "sluice"
		5, 7: return "eclipse"
	return "sanctuary"

func _process(delta: float) -> void:
	if not paused: clock += delta
	var cur_w = replay_world if (replaying and replay_world != null) else room
	if mode == "PLAY" and cur_w != null:
		_update_camera_look(cur_w, delta)
		var tz: float = _target_zoom_for(cur_w)
		cam_zoom = lerpf(cam_zoom, tz, 1.0 - exp(-6.0 * delta))
		var target_c := _target_camera_for(cur_w, cam_zoom)
		cam_pos.x = lerpf(cam_pos.x, target_c.x, 1.0 - exp(-5.4 * delta))
		cam_pos.y = lerpf(cam_pos.y, target_c.y, 1.0 - exp(-4.8 * delta))
	var target_wy: float = cur_w.water_y
	if mode == "EDITOR":
		var ew_arr: Array = editor.cfg.get("water", [1000.0, 1000.0, 1000.0])
		target_wy = float(ew_arr[0])
	water_vis_y = lerpf(water_vis_y, target_wy, minf(1.0, delta * 5.2))
	var target_wind := 2.0 if cur_w.has_gale() else (1.0 if cur_w.has_updraft() else 0.0)
	wind_vis = lerpf(wind_vis, target_wind, minf(1.0, delta * 4.5))
	var target_g := 1.0 if cur_w.gravity < World.G_BASE * 0.8 else 0.0
	low_g_vis = lerpf(low_g_vis, target_g, minf(1.0, delta * 3.8))
	if audio != null:
		var th_i := int(cur_w.cfg.get("theme", 0)) if mode == "PLAY" else (int(editor.cfg.get("theme", 0)) if mode == "EDITOR" else 0)
		var env_s := str(cur_w.cfg.get("env", "CALM")) if mode == "PLAY" else "CALM"
		var sub := (mode == "PLAY") and (not cur_w.water_frozen()) and (cur_w.active().p.y - 34.0 > water_vis_y)
		audio.update_layers(attempts.size() if mode == "PLAY" else 0, wind_vis, low_g_vis, delta, _mood_for_theme(th_i), env_s, rewinding, paused, sub)
	if shake > 0.001:
		shake = maxf(0.0, shake - delta * 2.8)
		cam_offset = Vector2(sin(clock * 73.0), cos(clock * 61.0)) * (shake * shake * 11.0)
	else:
		cam_offset = Vector2.ZERO
	while splash.size() > 0 and clock - splash[0][0] > 1.8: splash.pop_front()
	if not broken_tether.is_empty() and clock - broken_tether[0] > 0.65: broken_tether.clear()
	queue_redraw()
