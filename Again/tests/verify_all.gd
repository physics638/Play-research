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

	# 2. Verify ALL 7 loop-shifting physical environments + NEW EPIPHANY PUZZLE PROOFS!
	var t_tide := World.new(3, 6, {}, [], [], {}, "campaign") # VII: 침수된 대성당
	check(t_tide.water_y == 740.0, "TIDE law: Cycle III raises Cathedral water to y=740")

	# Main IV (FROST Ice-Slide Ballistics!): Anvil thrown on Cycle III ice glides THROUGH Relic Gate onto Heavy Plate A!
	var t_frost1 := World.new(1, 3, {}, [], [], {}, "campaign")
	var t_frost2 := World.new(2, 3, {}, [], [], {}, "campaign")
	var t_frost3 := World.new(3, 3, {}, [], [], {}, "campaign")
	check(not t_frost1.is_icy() and t_frost2.is_icy() and t_frost3.water_frozen(), "FROST law: Cycle I normal -> Cycle II ice slip -> Cycle III water freezes SOLID!")
	t_frost3.active().p = Vector2(1260, 1040); t_frost3.active().last = Vector2(1260, 1040)
	t_frost3.props[0].p = Vector2(1290, 1040); t_frost3.props[0].last = Vector2(1290, 1040)
	for t in 340:
		var k := 0
		if t == 2: k = World.GRIP
		elif t < 44: k = World.RIGHT
		elif t == 44: k = World.RIGHT | World.GRIP
		t_frost3.step([0, 0, k])
	check(t_frost3.plates[0].pressed and t_frost3.gates[0].open_t > 0.8, "Main IV (FROST Ice-Slide): Anvil glides across frozen lake through Relic Gate onto Heavy Plate A (anvil.x=%.1f, gateA=%.2f)" % [t_frost3.props[0].p.x, t_frost3.gates[0].open_t])

	# Main VI (MONSOON West Headwind Reverse Delivery!): Throw Drift LEFT in Cycle II -> wind carries it through West Relic Gate onto Plate A!
	var t_mon2 := World.new(2, 5, {}, [], [], {}, "campaign")
	var t_mon3 := World.new(3, 5, {}, [], [], {}, "campaign")
	check(t_mon2.monsoon_wind_accel() < -100.0 and t_mon3.monsoon_wind_accel() > 100.0, "MONSOON law: Cycle II West headwind -> Cycle III East tailwind")
	t_mon2.active().p = Vector2(640, 960); t_mon2.active().last = Vector2(640, 960); t_mon2.active().face = -1
	t_mon2.props[0].p = Vector2(610, 960); t_mon2.props[0].last = Vector2(610, 960)
	for t in 260:
		var k := 0
		if t == 2: k = World.GRIP
		elif t < 18: k = World.LEFT
		elif t == 18: k = World.LEFT | World.GRIP
		t_mon2.step([0, k])
	check(t_mon2.plates[0].pressed and t_mon2.gates[0].open_t > 0.8, "Main VI (MONSOON Reverse Delivery): West Headwind sails Drift backward through West Relic Gate onto Plate A (drift.x=%.1f)" % t_mon2.props[0].p.x)

	# Main IX (PHASE Heavy-Pin Anti-Cheese + Release + Buoyant Crate Elevator!)
	var t_phase_pin := World.new(2, 8, {}, [], [], {}, "campaign")
	for _t in 180: t_phase_pin.step([0, 0])
	check(t_phase_pin.props[0].strained and not t_phase_pin.plates[0].pressed and t_phase_pin.gates[0].open_t < 0.05, "Main IX (PHASE Anti-Cheese): Heavy Anvil PINS Buoyant Crate down (ZERO free win at spawn! crate.y=%.1f)" % t_phase_pin.props[0].p.y)
	# Lift Anvil off Crate 0 -> Crate 0 rockets UP to Ceiling Plate A!
	t_phase_pin.props[1].p = Vector2(900, 1140); t_phase_pin.props[1].last = Vector2(900, 1140)
	for _t in 260: t_phase_pin.step([0, 0])
	check(t_phase_pin.plates[0].pressed and t_phase_pin.gates[0].open_t > 0.8, "Main IX (PHASE Release): Unpinning Anvil launches Crate into inverted Ceiling Plate A opening Gate A (crate.y=%.1f)" % t_phase_pin.props[0].p.y)
	# Buoyant Elevator Ride test on Crate 2 (props[2] at x=2160)
	var t_elev := World.new(2, 8, {}, [], [], {}, "campaign")
	t_elev.active().p = Vector2(2160, 1086); t_elev.active().last = Vector2(2160, 1086)
	t_elev.active().foot = World.PROP_BASE + 2
	for _t in 180: t_elev.step([0, 0])
	check(t_elev.active().p.y < 800.0, "Main IX (PHASE Buoyant Elevator): Player rides rising Buoyant Crate smoothly upward (py=%.1f)" % t_elev.active().p.y)

	# Main XI (FROST Underwater Seal!): Stillstone sinks to submerged Plate A in Cycle I & persists under Cycle III ice!
	var t_frost_sub := World.new(1, 10, {}, [], [], {}, "campaign")
	t_frost_sub.props[0].p = Vector2(1100, 1020); t_frost_sub.props[0].last = Vector2(1100, 1020)
	for _t in 240: t_frost_sub.step([0])
	var pers_xi := t_frost_sub.export_persisted()
	var t_frost_sub3 := World.new(3, 10, pers_xi, [], [], {}, "campaign")
	for _t in 60: t_frost_sub3.step([0, 0, 0])
	check(t_frost_sub.plates[0].pressed and t_frost_sub3.plates[0].pressed and t_frost_sub3.gates[0].open_t > 0.8, "Main XI (FROST Underwater Seal): Stillstone sinks to submerged Plate A & persists beneath Cycle III frozen ice!")

	# Main XIII (True Double Airlock Paradox!): Gate A1 starts CLOSED, Gate A2 (inverted) starts OPEN, stepping on Plate A flips BOTH!
	var t_air := World.new(2, 12, {}, [], [], {}, "campaign")
	check(t_air.gates[0].open_t < 0.05 and t_air.gates[1].open_t > 0.95, "Main XIII (Airlock Init): Gate A1 starts CLOSED while Inverted Gate A2 starts OPEN")
	t_air.people[0].p = Vector2(860, 1080); t_air.people[0].last = Vector2(860, 1080)
	for _t in 60: t_air.step([0, 0])
	check(t_air.gates[0].open_t > 0.9 and t_air.gates[1].open_t < 0.1, "Main XIII (Airlock Press): Standing on Plate A opens Gate A1 AND SLAMS Inverted Gate A2 SHUT!")
	t_air.people[0].p = Vector2(600, 1080); t_air.people[0].last = Vector2(600, 1080)
	for _t in 60: t_air.step([0, 0])
	check(t_air.gates[0].open_t < 0.1 and t_air.gates[1].open_t > 0.9, "Main XIII (Airlock Release): Stepping off Plate A re-opens Inverted Gate A2!")

	# Main X (`A+B` Dual-AND Gate!): Requires BOTH Channel A AND Channel B simultaneously!
	var t_and := World.new(1, 9, {}, [], [], {}, "campaign")
	t_and.people[0].p = Vector2(760, 1120); t_and.people[0].last = Vector2(760, 1120)
	for _t in 60: t_and.step([0])
	var only_a_open: float = t_and.gates[1].open_t
	t_and.levers[0].on = true
	for _t in 60: t_and.step([0])
	check(only_a_open < 0.05 and t_and.gates[1].open_t > 0.9, "Main X (A+B Dual-AND Gate): Channel A alone stays LOCKED (%.2f); A+B together opens Gate (%.2f)" % [only_a_open, t_and.gates[1].open_t])

	# Main XIX (Anti-Cheese Dual PHASE) & Main XXIV (Grand Finale Anti-Solo!)
	var t_xix := World.new(2, 18, {}, [], [], {}, "campaign")
	for _t in 180: t_xix.step([0, 0])
	check(not t_xix.plates[0].pressed and not t_xix.plates[1].pressed and t_xix.gates[0].open_t < 0.05, "Main XIX (PHASE Anti-Cheese): Idle Cycle II opens ZERO ceiling plates!")
	var t_xxiv := World.new(1, 23, {}, [], [], {}, "campaign")
	for _t in 500: t_xxiv.step([World.RIGHT])
	check(not t_xxiv.win and t_xxiv.gates[2].open_t < 0.05, "Main XXIV (Grand Finale Anti-Solo): Solo sprint cannot bypass sealed Airlock / B+C Sanctuary Gate!")

	# 3. Full Game Scene Tests: Boot, Atlas, Chrono-Lever Rewind Escape, Anti-Cheese Vault, Vista, Smooth Camera, Rewind Curve!
	var main = load("res://room.tscn").instantiate()
	root.add_child(main)
	main.set_muted(true)
	main.set_physics_process(false)
	await process_frame

	check(main.mode == "HOME", "Boot starts cleanly on HOME screen")
	main.open_chapters("campaign", 3)
	check(main.mode == "CHAPTERS" and main.wing_idx == 3, "Constellation Atlas opens Secret Wing (금역) cleanly")

	# Main II (Chrono-Lever Rewind Escape!): Pull Chrono-Lever A in deep well, then REWIND back out -> Chrono-Lever STAYS ON!
	main.unlocked_main = 23
	main.start_stage(1, "campaign")
	main.room.active().p = Vector2(2100, 1320); main.room.active().last = Vector2(2100, 1320)
	main.frames[0] = main.room.freeze()
	send_key(KEY_D, true)
	for t_c in 65:
		if t_c == 30: main.pulse |= World.GRIP # Flip Chrono-Lever A at tick 30!
		main._physics_process(World.DT)
	send_key(KEY_D, false)
	check(main.room.levers[0].on, "Main II (Chrono-Lever): Player flips Chrono-Lever A ON inside deep pit")
	main._begin_rewind()
	for _rw in 30: main._back() # Rewind BEFORE tick 30!
	main._finish_rewind()
	for _f in 10: main._physics_process(World.DT)
	check(main.room.levers[0].on and main.room.gates[0].open_t > 0.8, "Main II (Chrono-Lever Rewind Escape): After rewinding backward out of pit, Chrono-Lever A STAYS ON & Gate A STAYS OPEN!")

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
	check(min_y > 335.0, "Anti-cheese check: Echo Vault peak is capped (~257px boost, min_y=%.1f)" % min_y)

	# Monumental Vista Zoom (V) + Main I & Main III checks!
	main.start_stage(0, "campaign")
	check(main.cam_zoom < 0.90, "Monumental framing zooms slightly out inside 3200x1320 chamber (z=%.2f)" % main.cam_zoom)
	tap_key(KEY_V)
	main._process(0.8)
	check(main.vista_zoom_on and main.cam_zoom < 0.60, "Vista Zoom (V) pulls out to survey entire monumental chamber (z=%.2f)" % main.cam_zoom)

	var m0_solo := World.new(1, 0, {}, [], [], {}, "campaign")
	for _t in 420: m0_solo.step([World.RIGHT])
	check(not m0_solo.win and m0_solo.active().p.x < 1360.0, "Main I (3200x1320): solo player blocked by sealed Gate A (px=%.1f)" % m0_solo.active().p.x)

	var m2_a := World.new(1, 2, {}, [], [], {}, "campaign")
	m2_a.active().p = Vector2(840, 1060); m2_a.active().last = Vector2(840, 1060)
	for t in 180:
		var k := 0
		if t == 2: k = World.GRIP
		elif t < 55: k = World.RIGHT
		elif t == 55: k = World.RIGHT | World.GRIP
		m2_a.step([k])
	check(m2_a.plates[0].pressed and m2_a.gates[0].open_t > 0.5, "Main III (3320x1360): Thrown Anvil passes Relic Gate & opens Heavy Plate A")

	# One-time hints + Audio bank + Smooth Camera + Tapered Rewind Curve!
	main.learned.clear(); main.mark_learned("move"); main.mark_learned("grab")
	var reloaded := SaveData.load_save()
	var rel_learned: Dictionary = reloaded.get("learned", {})
	check(bool(rel_learned.get("move", false)) and bool(rel_learned.get("grab", false)) and not bool(rel_learned.get("rewind", false)), "One-time hints persist cleanly to save JSON")
	var aud = main.audio
	check(aud.sounds.has("chrono_lever") and aud.sounds.size() >= 64 and aud.mood_bases.size() == 4 and aud.amb_beds.size() == 5, "Audio bank covers chrono_lever & all 64 cues across 4 moods + 5 ambience beds")
	check(FileAccess.file_exists("res://res/props_v7.png"), "Blender 5.3 Cycles unified props_v7.png atlas exists")

	main.start_stage(0, "campaign"); main.vista_zoom_on = false; main._snap_camera()
	var cx0: float = main.cam_pos.x
	for f_i in 10:
		main.room.active().face = 1 if f_i % 2 == 0 else -1
		main.room.active().v.x = 180.0 if f_i % 2 == 0 else -180.0
		main._process(0.016)
	check(absf(main.cam_pos.x - cx0) < 12.0, "Smooth camera: rapid L/R direction flips cause ZERO whip")

	main.start_stage(0, "campaign")
	send_key(KEY_D, true)
	for _t in 120: main._physics_process(World.DT)
	send_key(KEY_D, false)
	var tick_before: int = main.room.tick
	main._begin_rewind()
	for _b in 24: main._back()
	var rew_delta: int = tick_before - main.room.tick
	check(rew_delta >= 28 and rew_delta <= 48, "Rewind speed tapered cleanly (24 frames -> -%d ticks, ~%.2fx)" % [rew_delta, float(rew_delta) / 24.0])

	if had_save:
		var wf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.WRITE)
		if wf: wf.store_string(prev_save_txt); wf.close()
	elif FileAccess.file_exists(SaveData.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	print("ALL TESTS ", "PASSED" if ok else "FAILED")
	quit(0 if ok else 1)
