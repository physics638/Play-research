extends SceneTree
const World = preload("res://world.gd")
const SaveData = preload("res://save_data.gd")

var ok := true

func check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS  ", msg)
	else:
		ok = false
		printerr("FAIL  ", msg)

func _initialize() -> void:
	call_deferred("run_all")

func send_key(code: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap_key(_main, code: int) -> void:
	send_key(code, true)
	send_key(code, false)

func run_all() -> void:
	var had_save := FileAccess.file_exists(SaveData.SAVE_PATH)
	var prev_save_txt := ""
	if had_save:
		var rf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.READ)
		if rf:
			prev_save_txt = rf.get_as_text()
			rf.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	# 0. Energy conservation check on Rewind Snap (forgiving threshold, zero flat-ground cheese!)
	check(World.compute_snap_velocity(Vector2.ZERO) == Vector2.ZERO, "Snap energy rule: standing still cannot snap")
	check(World.compute_snap_velocity(Vector2(150, -90)) == Vector2.ZERO, "Snap energy rule: slow walk (<210) cannot snap")
	var flat_jump_snap := World.compute_snap_velocity(Vector2(0, -760), 1)
	check(flat_jump_snap.y > -825.0, "Snap energy rule: flat-ground jump cannot cheese high stage walls (vy=%.1f)" % flat_jump_snap.y)
	var strong_snap := World.compute_snap_velocity(Vector2(-375, -960), 1)
	check(strong_snap.y < -1180.0 and strong_snap.x > 560.0, "Snap energy rule: deep well drop converts to strong forward-upward launch (v=%s)" % [strong_snap])

	# 1. Boot on HOME screen & Strict 1->6 Locked Progression!
	var main = load("res://room.tscn").instantiate()
	root.add_child(main)
	main.set_muted(true)
	main.set_physics_process(false)
	await process_frame

	check(main.mode == "HOME", "Boot starts cleanly on HOME screen (not directly in gameplay)")
	check(main.unlocked == 0, "Fresh profile starts with only Chapter I (index 0) unlocked")

	main.start_campaign_stage(1)
	check(main.mode == "HOME", "Locked progression: Chapter II cannot be entered before Chapter I is cleared")
	main.open_chapters()
	check(main.mode == "CHAPTERS", "Chapters screen opens cleanly from Home")

	# 2. Esc Pause Menu & Settings Modal checks
	main.start_campaign_stage(0)
	check(main.mode == "PLAY" and main.stage == 0, "Chapter I (침묵의 전당) starts cleanly")
	tap_key(main, KEY_ESCAPE)
	check(main.paused and not main.settings_open, "Esc opens sleek Pause menu cleanly")
	main.execute_ui_action("pause_settings")
	check(main.settings_open, "Pause -> Settings opens Settings modal")
	var old_sfx := float(main.save_state["settings"]["sfx_vol"])
	main.execute_ui_action("sfx_down")
	check(float(main.save_state["settings"]["sfx_vol"]) < old_sfx, "Settings: SFX volume adjusts cleanly")
	main.execute_ui_action("close_settings")
	main.execute_ui_action("pause_resume")
	check(not main.paused and not main.settings_open, "Settings close + Resume returns to active play")

	# 3. Chapter I (Stage 0: 침묵의 전당) — Solo fails; 1 Echo + Simultaneous Jump clears & unlocks Chapter II!
	var s0_solo := World.new(1, 0)
	for t in 340:
		var k := World.RIGHT | (World.JUMP if t >= 200 and t < 260 else 0)
		s0_solo.step([k])
	check(not s0_solo.win and s0_solo.active().p.x < 1060.0, "Chapter I: solo jump without Echo cannot reach high balcony (p=%s)" % [s0_solo.active().p])

	# Live Room solve of Chapter I to verify automatic unlock of Chapter II!
	send_key(KEY_D, true)
	for _t in 280:
		main._physics_process(World.DT)
	send_key(KEY_D, false)
	# Echo stands at x=1044 and jumps at tick ~295
	for _t in 15:
		main._physics_process(World.DT)
	send_key(KEY_SPACE, true)
	for _t in 35:
		main._physics_process(World.DT)
	send_key(KEY_SPACE, false)
	for _t in 40:
		main._physics_process(World.DT)
	# Record Echo 1 with R!
	tap_key(main, KEY_R)
	check(main.attempts.size() == 1, "Chapter I: R records first Echo cleanly")
	# Attempt 2 walks right, hops onto Echo's shoulders at t~288, vaults onto Right Balcony at t~296, and rings Bell at x=1300!
	send_key(KEY_D, true)
	for t2 in 540:
		if t2 == 190 or t2 == 296:
			send_key(KEY_SPACE, true)
		if t2 == 235 or t2 == 345:
			send_key(KEY_SPACE, false)
		if t2 > 360 and main.room.active().p.x > 1325.0:
			send_key(KEY_D, false)
			send_key(KEY_A, true)
		main._physics_process(World.DT)
		if main.room.win:
			break
	send_key(KEY_D, false)
	send_key(KEY_A, false)
	send_key(KEY_SPACE, false)
	check(main.room.win and main.unlocked == 1 and main.cleared.has(0), "Chapter I: Echo vault clears stage & unlocks Chapter II (unlocked=%d, p=%s)" % [main.unlocked, main.room.active().p])

	# 4. Chapter II (Stage 1: 탄성의 심연) — Safe floor well + BOTH Simultaneous AND Post-Shift Slow-Mo Coyote Rewind Snap!
	main.start_campaign_stage(1)
	check(main.mode == "PLAY" and main.stage == 1, "Chapter II (탄성의 심연) is now unlocked and playable")

	var s1_solo := World.new(1, 1)
	for t in 340:
		var k := World.RIGHT | (World.JUMP if t >= 210 and t < 275 else 0)
		s1_solo.step([k])
	check(not s1_solo.win and not s1_solo.active().dead and s1_solo.active().p.x < 990.0, "Chapter II: safe stone well is non-lethal and solo jump cannot reach Bell Tower")

	# Test 4A: Real beginner flow — walk into well, land on well floor, pause, hold Shift, RELEASE Shift, wait in Slow-Mo Coyote Window, THEN press Space!
	send_key(KEY_D, true)
	for _t in 175:
		main._physics_process(World.DT)
	send_key(KEY_D, false)
	# Stand on well floor for 30 ticks reading Step 2 prompt
	for _t in 30:
		main._physics_process(World.DT)
	check(main.room.active().p.y >= 769.0, "Chapter II: player safely stands on well floor before rewinding")
	send_key(KEY_SHIFT, true)
	for _t in 22:
		main._physics_process(World.DT)
	check(main.rewinding and main.rewind_peak_vel.y < -900.0, "Chapter II: Shift rewind from well floor captures full fall speed (peak=%s)" % [main.rewind_peak_vel])
	# Player releases Shift FIRST, then steers Right (D) and presses Space 10 frames later during Slow-Mo Bullet-Time!
	send_key(KEY_SHIFT, false)
	send_key(KEY_D, true)
	for _t in 10:
		main._physics_process(World.DT)
	check(not main.rewinding and main.snap_coyote > 0.25 and main.current_snap_candidate().y < -1150.0, "Chapter II: Post-Shift 0.38s Slow-Mo Coyote Window preserves full Snap charge after releasing Shift!")
	tap_key(main, KEY_SPACE)
	check(main.snap_coyote == 0.0 and main.room.active().v.y < -1150.0 and main.room.active().v.x > 550.0, "Chapter II: Pressing Space AFTER releasing Shift launches skyward & across well! (v=%s)" % [main.room.active().v])
	for _t in 320:
		if main.room.active().p.x > 1285.0:
			send_key(KEY_D, false)
			send_key(KEY_A, true)
		main._physics_process(World.DT)
		if main.room.win:
			break
	send_key(KEY_D, false)
	send_key(KEY_A, false)
	check(main.room.win and main.attempts.size() == 0 and main.unlocked == 2, "Chapter II: Post-Shift Coyote Rewind Snap clears High Bell Tower in 0 echoes & unlocks Chapter III!")

	# Verify Cinema Highlight Replay reproduces Rewind Snap victory deterministically!
	main._start_cinema_replay()
	check(main.replaying and main.replay_world != null, "Cinema Highlight Replay initializes cleanly")
	if main.replay_world != null:
		for _t in 480:
			if not main.replaying or main.replay_world.win:
				break
			main._physics_process(World.DT)
		check(main.replay_world.win, "Cinema Highlight Replay reproduces Rewind Snap victory deterministically!")
	main.replaying = false

	# Unlock remaining stages for direct verification of Chapters III - VI
	main.unlocked = 5

	# 5. Chapter III (Stage 2: 부서진 다리) — Self-Throw Hijack (NO hidden DOWN key) + Mid-Loop Split (Shift+R)!
	main.start_campaign_stage(2)
	send_key(KEY_D, true)
	for _t in 70:
		main._physics_process(World.DT)
	send_key(KEY_D, false)
	var before_tick: int = main.room.tick
	send_key(KEY_SHIFT, true)
	for _t in 10:
		main._physics_process(World.DT)
	var split_at: int = main.room.tick
	tap_key(main, KEY_R)
	send_key(KEY_SHIFT, false)
	check(main.attempts.size() == 1 and main.room.tick == split_at and split_at > 20 and split_at < before_tick, "Chapter III: Mid-Loop Split (Shift+R) splits seamlessly at tick %d" % split_at)
	check(main.room.people.size() == 2 and main.room.people[1].spawn_tick == split_at, "Chapter III: Mid-Loop Split spawns live body at split_tick")

	var s2_coop := World.new(2, 2)
	var saw_throw_self := false
	for t in 360:
		var k0 := 0
		if t >= 25 and t < 150:
			k0 |= World.RIGHT
		if t == 68 or t == 132:
			k0 |= World.GRIP
		if t >= 112 and t < 155:
			k0 |= World.JUMP
		var k1 := 0
		if t < 38:
			k1 = World.RIGHT | (World.GRIP if t == 36 else 0)
		elif t < 46:
			k1 = World.LEFT | (World.GRIP if t == 42 else 0)
		elif t < 55:
			k1 = World.RIGHT
		elif t >= 132:
			k1 = World.RIGHT
		s2_coop.step([k0, k1])
		for e in s2_coop.events:
			if e[0] == "throw_self":
				saw_throw_self = true
	check(saw_throw_self and s2_coop.win and s2_coop.striker == 1, "Chapter III: past self grabs standing live player (zero hidden keys) and flings across chasm to ring Bell")

	# 6. Chapter IV (Stage 3: 시간의 제단) — Stillstone Persistence, Anchor Rewind (Stillstone+Shift), & Soft-Lock Rescue!
	main.start_campaign_stage(3)
	send_key(KEY_D, true)
	for _t in 40:
		main._physics_process(World.DT)
	send_key(KEY_D, false)
	tap_key(main, KEY_E)
	for _t in 4:
		main._physics_process(World.DT)
	check(main.room.stillstone_anchor_idx(0) == 0, "Chapter IV: carrying Stillstone activates Anchor Rewind eligibility")
	send_key(KEY_A, true)
	for _t in 40:
		main._physics_process(World.DT)
	send_key(KEY_A, false)
	var pinned_pos: Vector2 = main.room.active().p
	var tick_before_anchor: int = main.room.tick
	send_key(KEY_SHIFT, true)
	for _t in 12:
		main._physics_process(World.DT)
	check(main.anchor_active and main.room.tick < tick_before_anchor - 20, "Chapter IV: Stillstone Anchor Rewind rewinds world timeline")
	check(main.room.active().p.distance_to(pinned_pos) < 1.0, "Chapter IV: player stays pinned inside Stasis Dome while world rewinds")
	send_key(KEY_SHIFT, false)
	main._physics_process(World.DT)

	var s3_pulley := World.new(2, 3, {0: Vector2(230, 445)})
	for _t in 180:
		s3_pulley.step([0, 0])
	check(s3_pulley.travel > 250.0, "Chapter IV: persisted Stillstone raises Right Lift automatically")

	var s3_softlock := World.new(1, 3, {0: Vector2(820, 815)})
	for _t in 45:
		s3_softlock.step([0])
	check(s3_softlock.props[0].p.distance_to(Vector2(545, 700)) < 2.0, "Chapter IV: Stillstone dropped into abyss auto-returns to altar pedestal (zero soft-lock)")

	# 7. Chapter V (Stage 4: 잠긴 수문) — Rising Tide + Stillstone Pin + Freed Drift Core Raft!
	var s4_pinned := World.new(2, 4)
	for _t in 120:
		s4_pinned.step([0, 0])
	check(s4_pinned.props[0].strained and s4_pinned.props[0].p.y > 700.0, "Chapter V: Stillstone pins Drift Core underwater until removed")
	var s4_raft := World.new(3, 4, {1: Vector2(490, 720)})
	for t in 760:
		var k := 0
		if t >= 110 and t < 235:
			k = World.RIGHT | (World.JUMP if t >= 165 and t < 200 else 0)
		elif t >= 235 and t < 445:
			k = World.RIGHT
		elif t >= 445 and t < 740:
			k = World.RIGHT | (World.JUMP if (t >= 445 and t < 505) or (t >= 560 and t < 610) else 0)
		s4_raft.step([0, 0, k])
	check(s4_raft.win, "Chapter V: freed Drift Core raft carries player to Bell in High Tide")

	# 8. Chapter VI (Stage 5: 월식의 성소) — Low-G Eclipse + Lantern-Bearer Retroactive Rescue!
	var s5_a1 := World.new(1, 5)
	var trace5 := []
	var a1_inputs := PackedByteArray()
	for t in 320:
		var k := World.RIGHT if t < 240 else 0
		if t >= 66 and t < 130:
			k |= World.JUMP
		a1_inputs.append(k)
		if t % 4 == 0:
			trace5.append(Vector2(0, 9999) if s5_a1.active().dead else s5_a1.active().p)
		s5_a1.step([k])
	var s5_rescue := World.new(2, 5, {}, [trace5])
	var saw_diverge := false
	for t in 520:
		var k0 := a1_inputs[t] if t < a1_inputs.size() else 0
		var k1 := 0
		if t < 66:
			k1 = World.RIGHT
		elif t < 155:
			k1 = World.RIGHT | (World.JUMP if t >= 66 and t < 135 else 0)
		elif t < 270:
			if t == 225:
				k1 = World.GRIP
			elif t == 234:
				k1 = World.RIGHT | World.GRIP
		s5_rescue.step([k0, k1])
		for e in s5_rescue.events:
			if e[0] == "diverge":
				saw_diverge = true
	check(saw_diverge and s5_rescue.win and s5_rescue.striker == 0, "Chapter VI: rescued Lantern-bearer triggers Timeline Divergence and rings Eclipse Sanctuary Bell")

	# 9. Custom Stage Workshop (성소 공방) + Share Code Serialization + Playtest!
	main.open_editor()
	check(main.mode == "EDITOR", "Custom Stage Workshop opens cleanly from menu")
	var initial_ledges: int = main.editor.cfg["ledges"].size()
	main.editor.tool_idx = 0 # Ledge drag tool
	main.editor._begin_canvas_left(Vector2(620, 540))
	main.editor.drag_cur = main.editor.snap20(Vector2(860, 580))
	main.editor._finish_ledge_drag()
	check(main.editor.cfg["ledges"].size() == initial_ledges + 1, "Stage Workshop: 20px-snapped ledge drag adds custom stone platform")

	var share_code := SaveData.encode_stage_code(main.editor.cfg)
	var decoded_cfg := SaveData.decode_stage_code(share_code)
	check(share_code.begins_with("AGAIN-STAGE-1:") and decoded_cfg.get("ledges", []).size() == initial_ledges + 1, "Stage Workshop: AGAIN-STAGE-1 share code round-trips custom stage losslessly")

	# Quick custom stage playtest victory check
	var test_custom := SaveData.default_custom_stage("테스트 성소")
	test_custom["spawn"] = Vector2(240, 620)
	test_custom["bell"] = Vector2(460, 560)
	main.start_custom_playtest(test_custom)
	check(main.mode == "PLAY" and main.playing_custom and main.room.is_custom, "Stage Workshop: 1-click Playtest launches custom stage in PLAY mode")
	send_key(KEY_D, true)
	for _t in 120:
		main._physics_process(World.DT)
		if main.room.win:
			break
	send_key(KEY_D, false)
	check(main.room.win, "Stage Workshop: custom stage playtest rings Bell and completes cleanly")

	var rep_code := SaveData.encode_replay_code(-1, main.win_rec)
	check(rep_code.begins_with("AGAIN-REPLAY-1:"), "Highlight Replay Share Code encodes cleanly")

	# Restore clean save state so user starts fresh!
	if had_save:
		var wf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.WRITE)
		if wf:
			wf.store_string(prev_save_txt)
			wf.close()
	elif FileAccess.file_exists(SaveData.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	print("ALL TESTS ", "PASSED" if ok else "FAILED")
	quit(0 if ok else 1)
