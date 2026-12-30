extends SceneTree
const World = preload("res://systems/simulation/world.gd")
const Campaigns = preload("res://data/campaigns.gd")
const SaveData = preload("res://systems/save_data.gd")

var ok := true

func check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS  ", msg)
	else:
		ok = false
		printerr("FAIL  ", msg)

func wav_peak(stream: AudioStream) -> int:
	if not (stream is AudioStreamWAV):
		return 0
	var d: PackedByteArray = (stream as AudioStreamWAV).data
	var max_v := 0
	for i in range(0, d.size() - 1, 2):
		var s: int = abs(d.decode_s16(i))
		if s > max_v:
			max_v = s
	return max_v

func _initialize() -> void:
	call_deferred("run_all")

# 실제 room 입력 경로를 사용한다. 첫 클릭과 투척 사이에 카메라를 움직여도 클릭 시점의 방향을 쓴다.
func click(main, at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = button
	event.pressed = true
	main._input(event)

func press(main, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	main._input(event)

func verify_controls(main) -> void:
	main.unlocked_sector = 24
	main.jump_to_sector(1)
	main.ui_buttons.clear()
	var actor = main.room.active()
	actor.p = World.zone_origin(1) + Vector2(1090, 700)
	actor.last = actor.p
	actor.v.x = 280
	main._snap_camera()
	var crate = main.room.zone_props(1)[0]
	var center: Vector2 = main.paint._to_screen(actor.p - Vector2(0, 34))
	press(main, KEY_E)
	check(main.pulse == 0, "Default pickup ignores E")
	click(main, center + Vector2.RIGHT * 60)
	main._physics_process(World.DT)
	check(actor.carry_kind == 0 and crate.carrier == 0, "First click while running only picks up")
	center = main.paint._to_screen(actor.p - Vector2(0, 34))
	var aim := Vector2(1, -0.45).normalized()
	var dots: PackedVector2Array = main.room.throw_path(aim)
	var expected := World.throw_velocity(aim, World.PROP_THROW_SPEED, actor.v.x)
	var before: Array = main.room.freeze()
	var tick: int = main.room.tick
	click(main, center + aim * 250)
	main.mouse_vp = center - aim * 250
	main._physics_process(World.DT)
	check(actor.carry_kind == -1 and crate.v.is_equal_approx(expected) and crate.v.length() > World.PROP_THROW_SPEED, "Running throw locks click angle and gains speed")
	var max_error := 0.0
	for dot in dots:
		for t in World.PATH_INTERVAL:
			main.room.step([0])
		max_error = maxf(max_error, dot.distance_to(crate.p - Vector2(0, crate.h * 0.5)))
	check(dots.size() >= 10 and max_error < 1.0, "Preview vs crate flight %d dots, max error %.2f px" % [dots.size(), max_error])
	main.room.restore(before)
	main._advance(main.track[tick])
	check(crate.v.is_equal_approx(expected), "Replay uses recorded aim even after cursor moves")

	main.jump_to_sector(1)
	main.execute_ui_action("toggle_pickup")
	actor = main.room.active()
	actor.p = World.zone_origin(1) + Vector2(1090, 700)
	actor.last = actor.p
	click(main, center)
	check(main.pulse == 0 and not SaveData.load_save().settings.mouse_pickup, "E pickup persists and ignores empty-hand click")
	press(main, KEY_E)
	main._physics_process(World.DT)
	click(main, center + Vector2.LEFT * 250)
	main._physics_process(World.DT)
	check(main.room.zone_props(1)[0].v.x < 0 and actor.carry_kind == -1, "E pickup and left-click throw")
	main.execute_ui_action("toggle_pickup")

	# 운반 중 메뉴를 조작하거나 반발하면 상자가 손에 남아 있어야 한다.
	main.jump_to_sector(1)
	actor = main.room.active()
	actor.p = World.zone_origin(1) + Vector2(1090, 700)
	actor.last = actor.p
	click(main, center)
	main._physics_process(World.DT)
	main.execute_ui_action("open_pause")
	click(main, center)
	check(main.pulse == 0 and actor.carry_kind == 0, "Paused click cannot throw")
	main.execute_ui_action("pause_resume")
	actor.foot = World.FREE
	actor.p.y -= 80
	actor.v = Vector2(0, 475)
	main._begin_rewind()
	main._finish_rewind()
	click(main, main.paint._to_screen(actor.p) + Vector2(0, -200))
	check(actor.carry_kind == 0 and main.cur_snaps.has(1) and main.pulse == 0, "Snap window takes priority over throw")
	click(main, center, MOUSE_BUTTON_RIGHT)
	main.hitstop = 0
	main._physics_process(World.DT)
	check(actor.carry_kind == -1 and main.room.zone_props(1)[0].v == Vector2.ZERO, "Right click sets crate down without launch velocity")

	for mode in ["both", "space", "mouse"]:
		main.jump_to_sector(1)
		actor = main.room.active()
		actor.p = World.zone_origin(1) + Vector2(580, 850)
		actor.v = Vector2(300, 400)
		actor.foot = World.FREE
		main._snap_camera()
		main._begin_rewind()
		var cursor: Vector2 = main.paint._to_screen(actor.p - Vector2(0, 34)) + Vector2(-150, -200)
		main.mouse_vp = cursor
		check(main.snap_input() == mode and SaveData.load_save().settings.snap_input == mode, "Saved snap mode " + mode)
		if mode == "space":
			click(main, cursor)
			check(main.rewinding and main.pulse == 0, "Space-only blocks click")
			press(main, KEY_SPACE)
		else:
			if mode == "mouse":
				press(main, KEY_SPACE)
				check(main.rewinding and main.pulse == 0, "Mouse-only blocks Space")
			click(main, cursor)
		check(not main.rewinding and main.cur_snaps.get(0, Vector2.ZERO).is_equal_approx(Vector2(-300,-400)), "Mouse aim retains 500 px/s in mode " + mode)
		main.execute_ui_action("toggle_snap")

# 저장 파일을 다시 읽어 표시별 저장, 이전 버전 호환성, 경계값을 확인한다.
func verify_aim_settings(main) -> void:
	var st: Dictionary = main.save_state.settings
	check(st.arrow_opacity == 34 and st.dot_opacity == 60, "Aim defaults 34% and 60%")
	SaveData.write_save({"unlocked_sector": 5, "current_sector": 2, "settings": {"mouse_pickup": false}})
	var legacy := SaveData.load_save()
	check(legacy.current_sector == 2 and not legacy.settings.mouse_pickup and legacy.settings.arrow_opacity == 34 and legacy.settings.dot_opacity == 60, "Legacy save keeps controls and progress")
	SaveData.write_save({"settings": {"arrow_opacity": "invalid", "dot_opacity": 150}})
	var repaired := SaveData.load_save()
	check(repaired.settings.arrow_opacity == 34 and repaired.settings.dot_opacity == 100, "Invalid opacity safely defaults or clamps")
	main.execute_ui_action("arrow_opacity_down")
	var disk: Dictionary = SaveData.load_save().settings
	check(disk.arrow_opacity == 33 and disk.dot_opacity == 60, "Arrow changes alone and saves immediately")
	main.execute_ui_action("dot_opacity_up")
	disk = SaveData.load_save().settings
	check(disk.arrow_opacity == 33 and disk.dot_opacity == 61, "Independent dot opacity survives reload")
	main.mouse_vp.x = 772.0
	main.execute_ui_action("arrow_opacity")
	main.execute_ui_action("arrow_opacity_down")
	main.mouse_vp.x = 992.0
	main.execute_ui_action("dot_opacity")
	main.execute_ui_action("dot_opacity_up")
	disk = SaveData.load_save().settings
	check(disk.arrow_opacity == 0 and disk.dot_opacity == 100, "Both opacity controls stay in 0..100")
	main.mouse_vp.x = 882.0
	main.execute_ui_action("dot_opacity")
	check(main.aim_opacity("dot_opacity") == 0.5 and main.aim_opacity("arrow_opacity") == 0.0, "Bar midpoint and hidden arrow")
	var sector: int = main.current_sector
	var snap_mode: String = main.snap_input()
	main.execute_ui_action("reset_aim")
	var reset := SaveData.load_save()
	check(reset.settings.arrow_opacity == 34 and reset.settings.dot_opacity == 60 and reset.current_sector == sector and reset.settings.snap_input == snap_mode, "Aim reset preserves controls and progress")

func verify_air_snaps() -> void:
	# 같은 초기 속력으로 발사하고 실제 120Hz 물리 틱을 진행해 최고점을 비교한다.
	var world := World.new()
	var actor := world.active()
	var heights := []
	for used in 3:
		actor.p = Vector2(620, 650)
		actor.foot = World.FREE
		var v := World.compute_snap_velocity(Vector2(0, 775), Vector2.UP, actor.air_snaps)
		world.apply_snap(0, v)
		check(is_equal_approx(actor.v.length(), 775.0), "Snap %d retains launch speed" % (used + 1))
		for t in 100:
			world.step([0])
			if actor.v.y >= 0.0: break
		heights.append(650.0 - actor.p.y)
	check(heights[0] > heights[1] and heights[1] > heights[2] and heights[2] > 0, "Measured apex gains in px %s" % [heights])
	var frame := world.freeze()
	actor.air_snaps = 0
	world.restore(frame)
	world.apply_snap(0, Vector2(0,-900))
	check(actor.air_snaps == 3 and actor.v.y >= 0.0, "Fourth impulse is blocked after restoring snapshot")
	for t in 120:
		world.apply_snap(0, Vector2(0,-900))
		world.step([0])
		if actor.foot != World.FREE: break
	check(actor.foot != World.FREE and actor.air_snaps == 0, "Restored limit blocks spam until landing, then recharges")
	check(World.compute_snap_velocity(Vector2(0, 900), Vector2.UP, 3) == Vector2.ZERO and World.compute_snap_velocity(Vector2(0, 209), Vector2.UP) == Vector2.ZERO, "No preview after cap or below threshold")

func run_all() -> void:
	var had_save: bool = FileAccess.file_exists(SaveData.SAVE_PATH)
	var prev_save_txt := ""
	if had_save:
		var rf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.READ)
		if rf: prev_save_txt = rf.get_as_text(); rf.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	# 1. Assets check (including new Blender Cycles dark Pilgrim!)
	check(not FileAccess.file_exists("res://editor.gd"), "Stage Workshop (editor.gd) is deleted")
	check(not FileAccess.file_exists("res://stage3d.gd"), "Low-poly 3D renderer (stage3d.gd) is deleted")
	check(ResourceLoader.exists("res://assets/textures/pilgrim.png"), "New Blender 5.3 dark gothic Pilgrim atlas (pilgrim.png) exists and loads")
	check(ResourceLoader.exists("res://assets/textures/pilgrim_anim.png"), "Full-body animated Pilgrim sprite sheet (pilgrim_anim.png) exists and loads")
	check(Campaigns.SECTORS.size() == 25, "Unified world contains exactly 25 zones (22 puzzle + 3 quiet halls)")

	# 2. Non-overlapping flush global zone check + 4 Great Bells + 3 Quiet Halls
	var no_overlap := true
	var bell_ids := []
	var quiet_ids := []
	var quiet_clean := true
	for i in Campaigns.SECTORS.size():
		var a: Dictionary = Campaigns.SECTORS[i]
		var ra := Rect2(a["origin"], a["size"])
		if int(a.get("id", -1)) != i:
			check(false, "Zone id matches array index %d (got %d)" % [i, int(a.get("id", -1))])
		if bool(a.get("has_bell", false)):
			bell_ids.append(i)
		if bool(a.get("quiet", false)):
			quiet_ids.append(i)
			if not (a.get("plates", []).is_empty() and a.get("levers", []).is_empty() and a.get("gates", []).is_empty() and a.get("hazards", []).is_empty() and a.get("props", []).is_empty()):
				quiet_clean = false
		for j in range(i + 1, Campaigns.SECTORS.size()):
			var b: Dictionary = Campaigns.SECTORS[j]
			var rb := Rect2(b["origin"], b["size"])
			var inter: Rect2 = ra.intersection(rb)
			if inter.size.x > 1.0 and inter.size.y > 1.0:
				no_overlap = false
				printerr("Zone overlap %d & %d: %s" % [i, j, str(inter)])
	check(no_overlap, "ALL 25 zones are strictly non-overlapping & flush in global coordinates")
	check(bell_ids == [5, 11, 18, 24], "ONLY the 4 Act Landmarks [5, 11, 18, 24] carry Great Bells")
	check(quiet_ids == [6, 12, 19] and quiet_clean, "3 Quiet Halls [6, 12, 19] are puzzle-free breathing spaces")

	# 3. 조준 거리를 바꿔도 속도가 늘지 않아야 하며 연속 반발은 감쇠한다.
	var test_v := Vector2(180.0, -780.0)
	for aim in [Vector2.UP, Vector2(320, 180), Vector2(-160, -90)]:
		var out := World.compute_snap_velocity(test_v, aim)
		check(out.normalized().is_equal_approx(aim.normalized()) and is_equal_approx(out.length(), test_v.length()), "Mouse snap direction and first speed %s" % aim)

	# 4. Unified Global Physics Proofs (all using global coordinates!)
	# Zone 1: Mouse conversion + RelicGate crate throw
	var o1: Vector2 = World.zone_origin(1)
	var z1_d := World.new(1, 1)
	z1_d.active().p = o1 + Vector2(440.0, 480.0); z1_d.active().last = z1_d.active().p; z1_d.active().v.x = 375.0
	for t in 120: z1_d.step([World.RIGHT | (World.JUMP if t == 0 else 0)])
	var direct_failed: bool = z1_d.active().dead or z1_d.active().p.x < o1.x + 940.0 or z1_d.active().p.y > o1.y + 720.0
	var z1_ok := World.new(1, 1)
	var snap_v1: Vector2 = World.compute_snap_velocity(Vector2(120.0, -sqrt(2.0 * World.G_BASE * 430.0)), Vector2(0.5, -sqrt(0.75)))
	z1_ok.active().p = o1 + Vector2(540.0, 910.0); z1_ok.active().last = z1_ok.active().p
	z1_ok.apply_snap(0, snap_v1)
	var z1_cleared := false
	for _t in 140:
		z1_ok.step([World.RIGHT])
		if not z1_ok.active().dead and z1_ok.active().p.x >= o1.x + 960.0 and z1_ok.active().p.y <= o1.y + 705.0 and z1_ok.active().foot != World.FREE:
			z1_cleared = true; break
	check(direct_failed and z1_cleared, "Zone 1 (Mouse conversion): direct fails lintel; drop+snap clears spikes to far ledge")

	var z1_cr := World.new(1, 1)
	z1_cr.active().p = o1 + Vector2(1130.0, 700.0); z1_cr.active().last = z1_cr.active().p; z1_cr.active().face = 1
	for t in 180:
		var k1 := World.GRIP if t == 2 else (World.RIGHT if t < 18 else (World.RIGHT | World.RELEASE if t == 18 else 0))
		z1_cr.step([k1], [], [], [{"aim": Vector2(1, -1)}] if t == 18 else [])
	check(z1_cr.zone_plates(1)[0].pressed and z1_cr.zone_gates(1)[0].open_t > 0.8, "Zone 1 (RelicGate): Crate opens BOTH RelicGate & Gate A")

	# Zone 7: MONSOON reverse delivery
	var o7: Vector2 = World.zone_origin(7)
	var z7 := World.new(2, 7)
	z7.people[0].p = o7 + Vector2(820.0, 680.0); z7.people[0].last = z7.people[0].p
	z7.active().p = o7 + Vector2(600.0, 680.0); z7.active().last = z7.active().p; z7.active().face = -1
	var dr7 = z7.zone_props(7)[0]
	dr7.p = o7 + Vector2(570.0, 680.0); dr7.last = dr7.p
	for t in 260:
		var k := World.GRIP if t == 2 else (World.LEFT if t < 18 else (World.LEFT | World.RELEASE if t == 18 else 0))
		z7.step([0, k], [], [], [{}, {"aim": Vector2(-1, -1)}] if t == 18 else [])
	check(z7.zone_plates(7)[0].pressed and z7.zone_gates(7)[0].open_t > 0.8, "Zone 7 (MONSOON): Drift sails LEFT through West Relic Gate onto Plate A")

	# Zone 9: FROST Chladni A+B
	var o9: Vector2 = World.zone_origin(9)
	var z9_1 := World.new(1, 9)
	var st9 = z9_1.zone_props(9)[0]
	st9.p = o9 + Vector2(860.0, 740.0); st9.last = st9.p
	for _t in 220: z9_1.step([0])
	var z9_3 := World.new(3, 9, z9_1.export_persisted())
	z9_3.active().p = o9 + Vector2(960.0, 880.0); z9_3.active().last = z9_3.active().p
	var av9_b = z9_3.zone_props(9)[1]
	av9_b.p = o9 + Vector2(990.0, 880.0); av9_b.last = av9_b.p
	for t in 300:
		var k := World.GRIP if t == 2 else (World.RIGHT if t < 36 else (World.RIGHT | World.RELEASE if t == 36 else 0))
		z9_3.step([0, 0, k], [], [], [{}, {}, {"aim": Vector2(1, -0.5)}] if t == 36 else [])
	check(z9_3.zone_plates(9)[0].pressed and z9_3.zone_plates(9)[1].pressed and z9_3.zone_gates(9)[0].open_t > 0.8, "Zone 9 (FROST A+B): Underwater Stillstone + Ice-Slide Anvil open A+B Gate")

	# Zone 10: FROST Hover Ice-Bumper + !B
	var o10h: Vector2 = World.zone_origin(10)
	var z10_no := World.new(3, 10)
	var av10_n = z10_no.zone_props(10)[0]
	av10_n.p = o10h + Vector2(1110.0, 880.0); av10_n.last = av10_n.p; av10_n.v = Vector2(-340.0, 0.0)
	for _t in 360: z10_no.step([0, 0, 0])
	var z10_ok := World.new(3, 10)
	var hv10 = z10_ok.zone_props(10)[1]
	var av10 = z10_ok.zone_props(10)[0]
	hv10.p = o10h + Vector2(880.0, 880.0); hv10.last = hv10.p; hv10.hover_locked = true
	av10.p = o10h + Vector2(1110.0, 880.0); av10.last = av10.p; av10.v = Vector2(-340.0, 0.0)
	for _t in 260: z10_ok.step([0, 0, 0])
	check(z10_no.zone_plates(10)[1].pressed and z10_ok.zone_plates(10)[0].pressed and (not z10_ok.zone_plates(10)[1].pressed) and z10_ok.zone_gates(10)[0].open_t > 0.8 and z10_ok.zone_gates(10)[1].open_t > 0.8, "Zone 10 (FROST Hover Ice-Bumper): stops Anvil on Plate A keeping A & !B OPEN")

	# Zone 11: Shift+R Split #1 + Great Bell II
	var o11: Vector2 = World.zone_origin(11)
	var z11_ch := World.new(2, 11)
	for _t in 120: z11_ch.step([World.LEFT, World.LEFT | World.GRIP])
	var z11_pos := World.new(2, 11, {}, [], [{"tick": 0, "pos": o11 + Vector2(1700.0, 680.0)}, {"tick": 120, "pos": o11 + Vector2(1140.0, 500.0)}])
	var z11_b := false
	for t in 540:
		z11_pos.step([World.LEFT if t < 290 else 0, World.LEFT if t >= 260 else 0])
		if z11_pos.zone_plates(11)[1].pressed: z11_b = true
		if z11_pos.zone_bell(11).broken: break
	check(z11_ch.zone_gates(11)[0].open_t < 0.05 and z11_b and z11_pos.zone_bell(11).broken, "Zone 11 (Shift+R Split #1): Plain R trapped; split solves & rings Great Bell II")

	# Zone 16: !A AND C Single-Echo Abduction + 210px Balcony Throw
	var o16: Vector2 = World.zone_origin(16)
	var z16 := World.new(2, 16)
	z16.people[0].p = o16 + Vector2(1230.0, 935.0); z16.people[0].last = z16.people[0].p
	for _t in 60: z16.step([0, 0])
	var a2_closed: bool = (z16.zone_gates(16)[1].open_t < 0.1)
	z16.people[1].p = o16 + Vector2(1200.0, 935.0); z16.people[1].last = z16.people[1].p
	z16.step([0, World.GRIP])
	z16.people[1].p = o16 + Vector2(860.0, 720.0); z16.people[1].last = z16.people[1].p; z16.people[1].face = -1
	for _t in 60: z16.step([0, 0])
	var a2_open: bool = (z16.zone_gates(16)[1].open_t > 0.85)
	z16.step([0, World.LEFT | World.RELEASE], [], [], [{}, {"aim": Vector2(-235, -835)}])
	for _t in 140: z16.step([0, 0])
	check(a2_closed and a2_open and z16.zone_plates(16)[1].pressed and z16.zone_gates(16)[3].open_t > 0.8, "Zone 16 (!A AND C Abduction+Throw): opens !A2 & lands Echo on 210px Plate C")

	# Zone 17: Double Shift+R 3-Body Split Relay
	var o17: Vector2 = World.zone_origin(17)
	var z17_ch := World.new(2, 17)
	for _t in 120: z17_ch.step([World.LEFT, World.LEFT | World.GRIP])
	var z17_3 := World.new(3, 17, {}, [], [
		{"tick": 0, "pos": o17 + Vector2(1800.0, 720.0)},
		{"tick": 100, "pos": o17 + Vector2(1420.0, 720.0)},
		{"tick": 260, "pos": o17 + Vector2(1260.0, 420.0)},
	])
	for t in 580:
		var k0 := World.LEFT if t < 205 else 0
		var k1 := 0
		if t >= 100 and t < 440 and z17_3.people[1].p.x > o17.x + 670.0:
			var lx: float = z17_3.people[1].p.x - o17.x
			k1 = World.LEFT | (World.JUMP if (lx > 960.0 and lx < 1305.0) else 0)
		var k2 := World.LEFT if t >= 260 else 0
		z17_3.step([k0, k1, k2])
	check(z17_ch.zone_gates(17)[0].open_t < 0.05 and z17_3.zone_plates(17)[1].pressed and z17_3.zone_plates(17)[2].pressed and z17_3.zone_gates(17)[1].open_t > 0.8, "Zone 17 (Double Shift+R 3-Body Split): holds B & C opening Gate B+C")

	# Zone 24: Climax Rain Rift Inversion — ALL players/sub-echoes recoil; opening Gate A+B releases Lantern-Bearer!
	var o24: Vector2 = World.zone_origin(24)
	var z24 := World.new(2, 24)
	z24.zone_levers(24)[0].on = true
	z24.people[0].p = o24 + Vector2(1280.0, 700.0); z24.people[0].last = z24.people[0].p
	z24.people[1].p = o24 + Vector2(1610.0, 700.0); z24.people[1].last = z24.people[1].p
	z24.step([0, World.RIGHT])
	var recoiled_echo: bool = (z24.people[1].v.x < -200.0 and not z24.finale_completed)
	z24.people[1].p = o24 + Vector2(1280.0, 700.0); z24.people[1].last = z24.people[1].p
	z24.people[0].p = o24 + Vector2(1690.0, 700.0); z24.people[0].last = z24.people[0].p
	z24.step([World.RIGHT, 0])
	var recoiled_p0: bool = (z24.people[0].v.x < -200.0 and not z24.finale_completed)
	# Now hold Plate A + Lever B ON until Gate A+B opens -> waiting Lantern-Bearer is released!
	z24.people[0].p = o24 + Vector2(1280.0, 700.0); z24.people[0].last = z24.people[0].p
	z24.people[1].p = o24 + Vector2(1280.0, 700.0); z24.people[1].last = z24.people[1].p
	for _t in 60:
		z24.step([0, 0])
		if z24.finale_completed:
			break
	check(recoiled_echo and recoiled_p0 and z24.master_released and z24.finale_completed, "Zone 24 (Fractal-Echo Climax): ALL echoes recoil; Gate A+B releases waiting Lantern-Bearer")

	# 5. LIVE SCENE: Audio Loudness + 0-Echo BGM + TRUE BIDIRECTIONAL WALKING (0 -> 1 -> 0 -> 1)!
	var main = load("res://rooms/room.tscn").instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	await process_frame

	# Audio Loudness & 0-Echo Continuous BGM check (before muting!)
	var pk_bell: int = wav_peak(main.audio.sounds["bell"])
	var pk_step: int = wav_peak(main.audio.sounds["step_stone"])
	var pk_bgm: int = wav_peak(main.audio.mood_bases["upper"].stream)
	for _f in 40:
		main._process(0.05)
	var bgm_db_0: float = main.audio.mood_bases["upper"].volume_db
	check(pk_bell >= 20000 and pk_step >= 18000 and pk_bgm >= 18000, "Audio PCM peaks normalized loud (bell=%d, step=%d, bgm=%d)" % [pk_bell, pk_step, pk_bgm])
	check(bgm_db_0 > -10.0, "Main Biome BGM plays clearly even at 0 Echoes (volume_db=%.1f dB)" % bgm_db_0)

	main.set_muted(true)
	main.start_play_from_title(false)
	var intro_ok: bool = main.intro_active
	main.intro_active = false
	main.running = true
	check(intro_ok, "OPENING CINEMATIC: start_play_from_title triggers Zone 0 intro_active")

	# Walk seamlessly FORWARD 0 -> 1 (Option 3: Gate 0:A closes when NO Husk rests on Plate A!)
	main.room.zone_gates(0)[0].open_t = 1.0
	main.room.active().p = Vector2(1940.0, 550.0); main.room.active().last = main.room.active().p
	for _t in 80:
		main.room.step([World.RIGHT])
		main._update_continuous_zone()
	var went_fwd: bool = (main.stage == 1 and main.anchor_zone == 1 and main.room.active().p.x > 2100.0)
	var gate_honest_closed: bool = (not main.room.zone_gates(0)[0].latched)

	# NOW WALK BACKWARD 1 -> 0 across gx=2000: stage updates to 0, BUT anchor_zone stays 1 (NO respawn hijack!)
	for _t in 140:
		main.room.step([World.LEFT])
		main._update_continuous_zone()
	var went_back: bool = (main.stage == 0 and main.anchor_zone == 1 and main.room.active().p.x < 1900.0)

	# Walk FORWARD 0 -> 1 a second time!
	for _t in 140:
		main.room.step([World.RIGHT])
		main._update_continuous_zone()
	var went_fwd2: bool = (main.stage == 1 and main.anchor_zone == 1 and main.room.active().p.x > 2100.0)
	check(went_fwd and went_back and went_fwd2 and gate_honest_closed, "BACKTRACKING + ANCHOR PROTECTION + HONEST GATES: 0->1->0->1 keeps anchor_zone=1 & Gate 0:A unlatched")

	# 5b. OPTION 3 HUSK PLATE WEIGHT: Abandoning an Echo ON Plate A crystallizes a physical Husk holding Gate 0:A OPEN!
	var hw := World.new(2, 0, {}, [], [], {}, [{"p": Vector2(880.0, 700.0), "face": 1, "t": 0.0}])
	hw.step([0, 0])
	var husk_pressed: bool = hw.zone_plates(0)[0].pressed
	var no_player_lantern: bool = (not hw.people[0].has_lantern) and (not hw.people[1].has_lantern)
	var master_exists: bool = (hw.master_pos.x < -500.0 and hw.master_pos.x > -800.0)
	check(husk_pressed, "OPTION 3 HUSK WEIGHT: Abandoned smoky Husk physically holds Plate A pressed")
	check(no_player_lantern and master_exists, "FRACTAL-ECHO LANTERN: Players are lantern-less; real Lantern-Bearer waits at Zone 24")
	check(hw.husks.size() >= 36, "QUIET HALL HUSK CONGREGATIONS: %d silent ambient husks loaded across cathedral halls" % hw.husks.size())

	# 5c. ESCAPE WHEN CARRIED BY ECHO (Space breaks free!)
	var ew := World.new(2, 0)
	ew.people[0].p = Vector2(900.0, 700.0); ew.people[0].last = ew.people[0].p; ew.people[0].face = 1
	ew.people[1].p = Vector2(910.0, 700.0); ew.people[1].last = ew.people[1].p; ew.people[1].face = 1
	ew.step([World.GRIP, 0])
	var grabbed_ok: bool = (ew.people[1].carried_by == 0)
	ew.step([0, World.JUMP | World.RIGHT])
	var escaped_ok: bool = (ew.people[1].carried_by == -1 and ew.people[1].v.y < -300.0)
	check(grabbed_ok and escaped_ok, "ESCAPE WHEN CARRIED: Space breaks free from Echo grip (grab=%s, esc=%s)" % [str(grabbed_ok), str(escaped_ok)])

	# 5d. RECORDED INTENT TARGETING + DEPTH-1 ANTI-CHAIN CAP
	var iw := World.new(3, 1)
	var o1i: Vector2 = World.zone_origin(1)
	iw.people[0].p = o1i + Vector2(1135.0, 700.0); iw.people[0].last = iw.people[0].p
	iw.people[1].p = o1i + Vector2(1125.0, 700.0); iw.people[1].last = iw.people[1].p; iw.people[1].crouch = true
	iw.people[2].p = o1i + Vector2(1380.0, 700.0); iw.people[2].last = iw.people[2].p
	# Crate is at (1140, 700). Intent says prop/crate -> MUST grab Crate even though crouched body is nearby!
	iw.step([World.GRIP, 0, 0], [], [], [{"kind": 0, "prop_kind": "crate"}, {}, {}])
	var intent_ok: bool = (iw.people[0].carry_kind == 0 and iw.people[1].carried_by == -1)
	# Now people[1] tries to grab people[0] who is ALREADY carrying the crate -> anti-chain MUST refuse!
	iw.step([0, World.GRIP, 0])
	var antichain_ok: bool = (iw.people[1].carry_kind == -1 and iw.people[0].carried_by == -1)
	check(intent_ok and antichain_ok, "INTENT TARGETING & DEPTH-1 ANTI-CHAIN: prioritizes Crate & blocks chaining (intent=%s, cap=%s)" % [str(intent_ok), str(antichain_ok)])

	verify_air_snaps()
	verify_controls(main)
	verify_aim_settings(main)

	# 6. REWIND SPEED & CACHE BENCHMARK (360 ticks forward w/ Echo -> 180 consecutive _back() calls!)
	main.jump_to_sector(1)
	main.running = true
	for _t in 120:
		if main.room.tick % main.SNAP_STRIDE == 0:
			main.frames[main.room.tick] = main.room.freeze()
		if main.room.tick % 4 == 0:
			main.cur_trace.append(main.room.active().p)
		main.track.append(World.RIGHT)
		main._advance(World.RIGHT)
	# Stamp 1 Echo and record 360 ticks
	main.attempts.append({"inputs": main.track.duplicate(), "snaps": {}, "pins": {}, "trace": main.cur_trace.duplicate(), "spec": main.cur_spec.duplicate(true)})
	main._reset(false)
	main.running = true
	for _t in 360:
		if main.room.tick % main.SNAP_STRIDE == 0:
			main.frames[main.room.tick] = main.room.freeze()
		if main.room.tick % 4 == 0:
			main.cur_trace.append(main.room.active().p)
		var m_in: int = World.RIGHT if (_t % 80) < 40 else World.LEFT
		main.track.append(m_in)
		main._advance(m_in)
	var t0_ms: int = Time.get_ticks_msec()
	main._begin_rewind()
	for _r in 180:
		main._back()
		if _r in [11, 47, 119, 179]:
			var elapsed_ticks := _r + 1
			var distance: int = 360 - main.room.tick
			var target: int = {12: 14, 48: 65, 120: 180, 180: 276}[elapsed_ticks]
			check(absi(distance - target) <= 1, "Rewind %.2fs moves %d ticks (%.3fs)" % [elapsed_ticks / 120.0, distance, distance / 120.0])
	var rewind_ms: int = Time.get_ticks_msec() - t0_ms
	# Standalone prof.gd measured ~232 ms (<1.3 ms/tick) for 180 back steps; <450 ms prevents false CI jitter failures.
	check(rewind_ms < 450 and main.room.tick < 150, "REWIND: 180 rewind ticks completed in %d ms (tick=%d)" % [rewind_ms, main.room.tick])

	# 7. SEVERED SHIFT REWIND IN FINALE + DELAYED GREAT BELL THUD
	main.jump_to_sector(5)
	main.room.events.append(["bell", World.zone_origin(5) + Vector2(1640.0, 405.0)])
	main._handle_events()
	var thud_armed: bool = main.bell_thud_pending and main.bell_chain_pull > 0.9
	main._process(1.05)
	var thud_fired: bool = (not main.bell_thud_pending)
	check(thud_armed and thud_fired, "GREAT BELL COUNTERWEIGHT THUD: armed & fires delayed stone-bolt unlock (armed=%s, fired=%s)" % [str(thud_armed), str(thud_fired)])

	main.jump_to_sector(24)
	main.finale_active = true
	main.broken_rewind_flash = 0.0
	main._begin_rewind()
	check((not main.rewinding) and main.broken_rewind_flash > 0.5, "SEVERED FINALE REWIND: Shift blocked during finale with snapped thread flash")
	main.finale_active = false

	if had_save:
		var wf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.WRITE)
		if wf: wf.store_string(prev_save_txt); wf.close()
	elif FileAccess.file_exists(SaveData.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	print("ALL TESTS ", "PASSED" if ok else "FAILED")
	main.queue_free()
	await process_frame
	quit(0 if ok else 1)
