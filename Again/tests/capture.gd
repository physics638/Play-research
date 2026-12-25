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

	main.unlocked_main = 23
	main.mark_learned("move"); main.mark_learned("jump"); main.mark_learned("echo"); main.mark_learned("rewind"); main.mark_learned("snap"); main.mark_learned("split"); main.mark_learned("lever"); main.mark_learned("grab")

	# 1. Main II — Chrono-Lever (gilded violet orbiting temporal ring inside the deep one-way well!)
	main.start_stage(1, "campaign")
	main.stage_enter_time = main.clock - 3.5
	main.room.active().p = Vector2(2020, 1320); main.room.active().last = Vector2(2020, 1320)
	main.room.levers[0].on = true
	main.cam_pos = Vector2(1380, 420)
	main.clock = 4.0
	await snap("v10_chrono_lever")

	# 2. Main IX — PHASE Cycle II: Heavy Anvil pinning Buoyant Crate (upward straining teal chevrons!) + Elevator Crate rising!
	main.start_stage(8, "campaign")
	main.stage_enter_time = main.clock - 3.5
	main.attempts.append({"inputs": PackedByteArray([0]), "snaps": {}, "pins": {}, "trace": [], "spec": main._default_spec()})
	main._reset(false)
	for _t in 140: main.room.step([0, 0])
	main.room.active().p = Vector2(1140, 1140)
	main.cam_pos = Vector2(680, 420)
	main.clock = 4.5
	await snap("v10_phase_pinned")

	# 3. Main XIII — True Double Airlock (Closed Gate A1 + Open Inverted Gate A2 with crimson seal + Chrono-Lever B!)
	main.start_stage(12, "campaign")
	main.stage_enter_time = main.clock - 3.5
	main.room.active().p = Vector2(1320, 1080)
	main.cam_pos = Vector2(960, 360)
	main.clock = 5.0
	await snap("v10_airlock_paradox")

	# 4. Main X — Dual-AND Gate (`A+B` with one lit gold diamond + one unlit cyan diamond!)
	main.start_stage(9, "campaign")
	main.stage_enter_time = main.clock - 3.5
	main.room.plates[0].pressed = true
	main.room.active().p = Vector2(2760, 580)
	main.cam_pos = Vector2(2020, 120)
	main.clock = 5.5
	await snap("v10_dual_and_gate")

	if had_save:
		var wf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.WRITE)
		if wf: wf.store_string(prev_save_txt); wf.close()
	elif FileAccess.file_exists(SaveData.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	quit(0)
