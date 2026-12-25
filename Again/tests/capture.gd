extends SceneTree
const World = preload("res://world.gd")
const SaveData = preload("res://save_data.gd")

var main
var dst := ""

func _initialize() -> void:
	call_deferred("run_capture")

func snap(name: String) -> void:
	main._process(0.016)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dst.path_join(name + ".png"))
	print("Saved ", name, ".png")

func run_capture() -> void:
	var had_save := FileAccess.file_exists(SaveData.SAVE_PATH)
	var prev_save_txt := ""
	if had_save:
		var rf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.READ)
		if rf: prev_save_txt = rf.get_as_text(); rf.close()

	dst = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "C:/Users/shinw/.gemini/antigravity/brain/2b16dd9e-b496-4fe9-b43e-edd9ed897266/scratch"
	main = load("res://room.tscn").instantiate()
	root.add_child(main)
	main.set_muted(true)
	main.set_physics_process(false)
	await process_frame

	# 1. v7 Home (with woven Cycles crimson scarf!)
	main.unlocked_main = 0; main.cleared_main.clear(); main.learned.clear()
	main.go_home(); main.clock = 2.5
	await snap("v7_home")

	# 2. v7 Main I — Pillar, Banner, Pressure Plate, Gate Monolith, Crumble Bridge & Forged Spikes!
	main.unlocked_main = 23
	main.start_stage(0, "campaign")
	main.stage_enter_time = main.clock - 3.5 # faded title so arena reads cleanly!
	main.room.active().p = Vector2(960, 1060)
	main.cam_zoom = main._target_zoom_for(main.room)
	main.cam_pos = Vector2(460, 320)
	main.clock = 5.0
	await snap("v7_main1_props")

	# 3. v7 Main II — Lever, Bounce Pad & Floating Step!
	main.start_stage(1, "campaign")
	main.stage_enter_time = main.clock - 3.5
	main.room.active().p = Vector2(1800, 1060)
	main.cam_zoom = main._target_zoom_for(main.room)
	main.cam_pos = main._target_camera_for(main.room, main.cam_zoom)
	main.clock = 5.5
	await snap("v7_main2_lever_bounce")

	# 4. v7 PHASE Cycle II — Buoyant crate on inverted Cycles ceiling Plate + Echo Cyan Woven Scarf!
	main.start_stage(8, "campaign")
	main.stage_enter_time = main.clock - 3.5
	main.attempts.append({"inputs": PackedByteArray([0]), "snaps": {}, "pins": {}, "trace": [], "spec": main._default_spec()})
	main._reset(false)
	for _t in 240: main.room.step([0, 0])
	main.room.active().p = Vector2(1020, 1140)
	main.cam_pos = main._target_camera_for(main.room, main.cam_zoom)
	main.clock = 6.0
	await snap("v7_phase_buoyancy")

	# 5. v7 FROST Cycle III — Solid Frozen Lake + Cycles Pillars!
	main.start_stage(3, "campaign")
	main.stage_enter_time = main.clock - 3.5
	main.attempts.append({"inputs": PackedByteArray([0]), "snaps": {}, "pins": {}, "trace": [], "spec": main._default_spec()})
	main.attempts.append({"inputs": PackedByteArray([0]), "snaps": {}, "pins": {}, "trace": [], "spec": main._default_spec()})
	main._reset(false)
	main.room.active().p = Vector2(1420, 1040)
	main.cam_pos = main._target_camera_for(main.room, main.cam_zoom)
	main.water_vis_y = 1040.0
	main.clock = 6.5
	await snap("v7_frost_frozen")

	# Restore clean save state
	if had_save:
		var wf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.WRITE)
		if wf: wf.store_string(prev_save_txt); wf.close()
	elif FileAccess.file_exists(SaveData.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	quit(0)
