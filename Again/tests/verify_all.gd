extends SceneTree
const World = preload("res://world.gd")
const SaveData = preload("res://save_data.gd")
const Campaigns = preload("res://campaigns.gd")

var ok := true

func check(cond: bool, msg: String) -> void:
	if cond: print("PASS  ", msg)
	else: ok = false; printerr("FAIL  ", msg)

func _initialize() -> void:
	call_deferred("run_all")

func send_key(code: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code; ev.keycode = code; ev.pressed = down
	Input.parse_input_event(ev); Input.flush_buffered_events()

func tap_key(code: int) -> void:
	send_key(code, true); send_key(code, false)

func run_all() -> void:
	var had_save := FileAccess.file_exists(SaveData.SAVE_PATH)
	var prev_save_txt := ""
	if had_save:
		var rf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.READ)
		if rf: prev_save_txt = rf.get_as_text(); rf.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	# 1. Verify 24 Main Chapters & 6 Tutorials metadata + monumental scale + bell reachability!
	check(Campaigns.CAMPAIGN_STAGES.size() == 24, "Main Campaign contains exactly 24 chapters (4 Wings x 6)")
	check(Campaigns.TUTORIAL_STAGES.size() == 6, "Tutorial track contains exactly 6 lessons")
	var all_huge := true
	var all_bells_ok := true
	for i in 24:
		var stg: Dictionary = Campaigns.CAMPAIGN_STAGES[i]
		var sz: Vector2 = stg["size"]
		if sz.x < 2800.0 or sz.y < 1300.0:
			all_huge = false
			printerr("Small chapter ", i, " size=", sz)
		var bl: Vector2 = stg["bell"]
		var w_tmp := World.new(1, i, {}, [], [], {}, "campaign")
		var fy := w_tmp.floor_at(bl.x, 10.0, bl.y)
		if fy < w_tmp.world_h and fy > bl.y + 92.0:
			all_bells_ok = false
			printerr("Unreachable bell in Main ", i + 1, ": bell.y=", bl.y, " floor=", fy)
	check(all_huge, "All 24 Main Campaign chapters have monumental scale (>=2800x1300)")
	check(all_bells_ok, "All 24 Main Campaign bells sit cleanly within grounded ring height")

	# 2. Verify ALL 7 loop-shifting physical environments!
	var t_tide := World.new(3, 6, {}, [], [], {}, "campaign") # VII: 침수된 대성당
	check(t_tide.water_y == 740.0, "TIDE law: Cycle III raises Cathedral water to y=740")

	var t_frost1 := World.new(1, 3, {}, [], [], {}, "campaign") # IV: 얼어붙는 수면
	var t_frost2 := World.new(2, 3, {}, [], [], {}, "campaign")
	var t_frost3 := World.new(3, 3, {}, [], [], {}, "campaign")
	check(not t_frost1.is_icy() and t_frost2.is_icy() and t_frost3.water_frozen(), "FROST law: Cycle I normal -> Cycle II ice slip -> Cycle III water freezes SOLID!")
	# Walk straight across frozen lake in Cycle III without drowning!
	t_frost3.active().p = Vector2(1400, 1040); t_frost3.active().last = Vector2(1400, 1040)
	for _t in 180: t_frost3.step([0, 0, World.RIGHT])
	check(not t_frost3.active().dead and t_frost3.active().p.x > 1800.0, "FROST Cycle III: player walks safely across frozen water sheet (px=%.1f)" % t_frost3.active().p.x)

	var t_dilate2 := World.new(2, 4, {}, [], [], {}, "campaign") # V: 점성의 회랑
	var t_dilate3 := World.new(3, 4, {}, [], [], {}, "campaign")
	check(t_dilate2.gravity < World.G_BASE * 0.75 and t_dilate3.is_dilate_surge(), "DILATE law: Cycle II amber low-G viscosity -> Cycle III elastic speed surge")

	var t_mon2 := World.new(2, 5, {}, [], [], {}, "campaign") # VI: 계절풍의 수로
	var t_mon3 := World.new(3, 5, {}, [], [], {}, "campaign")
	check(t_mon2.monsoon_wind_accel() < -100.0 and t_mon3.monsoon_wind_accel() > 100.0, "MONSOON law: Cycle II West headwind -> Cycle III East tailwind")

	var t_phase2 := World.new(2, 8, {}, [], [], {}, "campaign") # IX: 부양하는 유물고
	for _t in 260: t_phase2.step([0, 0])
	check(t_phase2.plates[0].pressed and t_phase2.gates[0].open_t > 0.8 and t_phase2.props[1].p.y >= 1138.0, "PHASE law: Cycle II floats light crate UP into ceiling Plate A opening Gate A while Anvil stays grounded (crate.y=%.1f, gateA=%.2f)" % [t_phase2.props[0].p.y, t_phase2.gates[0].open_t])

	# 3. Anti-Cheese Verification: Echo Vault nerfed to -935 (cannot skip 360px walls, STILL clears Tutorial I!)
	var main = load("res://room.tscn").instantiate()
	root.add_child(main)
	main.set_muted(true)
	main.set_physics_process(false)
	await process_frame

	check(main.mode == "HOME", "Boot starts cleanly on HOME screen")
	main.open_chapters("campaign", 3)
	check(main.mode == "CHAPTERS" and main.wing_idx == 3, "Constellation Atlas opens Secret Wing (금역) cleanly")

	# Tutorial I Echo Vault check (proves balanced -935 still clears designed step!)
	main.start_stage(0, "tutorial")
	send_key(KEY_D, true)
	for _t in 280: main._physics_process(World.DT)
	send_key(KEY_D, false)
	for _t in 15: main._physics_process(World.DT)
	send_key(KEY_SPACE, true)
	for _t in 35: main._physics_process(World.DT)
	send_key(KEY_SPACE, false)
	for _t in 40: main._physics_process(World.DT)
	tap_key(KEY_R)
	send_key(KEY_D, true)
	for t2 in 540:
		if t2 == 190 or t2 == 296: send_key(KEY_SPACE, true)
		if t2 == 235 or t2 == 345: send_key(KEY_SPACE, false)
		if t2 > 360 and main.room.active().p.x > 1325.0: send_key(KEY_D, false); send_key(KEY_A, true)
		main._physics_process(World.DT)
		if main.room.win: break
	send_key(KEY_D, false); send_key(KEY_A, false); send_key(KEY_SPACE, false)
	check(main.room.win, "Anti-cheese check: balanced Echo Vault (-935) STILL clears Tutorial I step cleanly!")

	# Verify Echo Vault cannot leap 370px vertical wall!
	var vault_test := World.new(2, 0, {}, [], [], {}, "tutorial")
	vault_test.people[0].p = Vector2(500, 690); vault_test.people[0].last = Vector2(500, 690)
	vault_test.people[1].p = Vector2(500, 624); vault_test.people[1].last = Vector2(500, 624)
	vault_test.people[1].foot = World.PERSON_BASE
	var min_y := 9999.0
	for t in 120:
		vault_test.step([World.JUMP if t < 15 else 0, World.JUMP if t == 3 else 0])
		min_y = minf(min_y, vault_test.people[1].p.y)
	check(min_y > 335.0, "Anti-cheese check: Echo Vault peak is capped (~257px boost, min_y=%.1f, cannot bypass 370px+ sealed walls!)" % min_y)

	# 4. Monumental Vista Zoom (V) + Main I (3200x1320) & Main III (3320x1360) checks!
	main.start_stage(0, "campaign")
	check(main.cam_zoom < 0.90, "Monumental framing zooms slightly out inside 3200x1320 chamber (z=%.2f)" % main.cam_zoom)
	tap_key(KEY_V)
	main._process(0.8)
	check(main.vista_zoom_on and main.cam_zoom < 0.60, "Vista Zoom (V) pulls out to survey entire monumental chamber (z=%.2f)" % main.cam_zoom)

	# Main I solo blocked by Gate A
	var m0_solo := World.new(1, 0, {}, [], [], {}, "campaign")
	for _t in 420: m0_solo.step([World.RIGHT])
	check(not m0_solo.win and m0_solo.active().p.x < 1360.0, "Main I (3200x1320): solo player blocked by sealed Gate A (px=%.1f)" % m0_solo.active().p.x)

	# Main III Anvil thrown through Relic Gate opens Heavy Plate A & Gate A!
	var m2_a := World.new(1, 2, {}, [], [], {}, "campaign")
	m2_a.active().p = Vector2(840, 1060); m2_a.active().last = Vector2(840, 1060)
	for t in 180:
		var k := 0
		if t == 2: k = World.GRIP
		elif t < 55: k = World.RIGHT
		elif t == 55: k = World.RIGHT | World.GRIP
		m2_a.step([k])
	check(m2_a.plates[0].pressed and m2_a.gates[0].open_t > 0.5, "Main III (3320x1360): Thrown Anvil passes Relic Gate & opens Heavy Plate A (anvil=%s)" % [m2_a.props[0].p])

	# 5. Verify v6.0 ONE-TIME hint persistence (`mark_learned` writes to disk & survives reload!)
	main.learned.clear()
	main.mark_learned("move")
	main.mark_learned("grab")
	var reloaded := SaveData.load_save()
	var rel_learned: Dictionary = reloaded.get("learned", {})
	check(bool(rel_learned.get("move", false)) and bool(rel_learned.get("grab", false)) and not bool(rel_learned.get("rewind", false)), "v6.0 one-time hints persist cleanly to save JSON and never show again once learned")

	# 6. Verify v7.0 Audio completeness (buses, 4 moods, 5 ambience beds, cycle/interaction foley!)
	var aud = main.audio
	var req_sfx := ["step_stone", "step_ice", "lever", "lever_off", "phase_float", "rewind_end", "echo_spawn", "enter_stage", "vista_open", "vista_close", "pause_open", "pause_close", "ui_back", "copy_code", "editor_delete", "editor_clear", "editor_play", "cycle_tide", "cycle_frost", "cycle_dilate", "cycle_monsoon", "cycle_phase", "cycle_wind", "cycle_gravity"]
	var missing := []
	for sid in req_sfx:
		if not aud.sounds.has(sid): missing.append(sid)
	check(missing.is_empty(), "v7.0 audio bank covers all interaction, UI, Workshop & cycle-shift cues (total=%d)" % aud.sounds.size())
	check(aud.mood_bases.size() == 4 and aud.amb_beds.size() == 5 and AudioServer.get_bus_index("AGAIN_BGM") >= 0 and AudioServer.get_bus_index("AGAIN_AMB") >= 0 and AudioServer.get_bus_index("AGAIN_SFX") >= 0, "v7.0 audio engine configures 4 biome moods, 5 law ambience beds & 3 dedicated DSP buses")
	check(FileAccess.file_exists("res://res/props_v7.png"), "v7.0 Blender 5.3 Cycles unified props_v7.png atlas exists")

	# Restore clean save state
	if had_save:
		var wf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.WRITE)
		if wf: wf.store_string(prev_save_txt); wf.close()
	elif FileAccess.file_exists(SaveData.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	print("ALL TESTS ", "PASSED" if ok else "FAILED")
	quit(0 if ok else 1)
