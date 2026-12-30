extends SceneTree
const World = preload("res://systems/simulation/world.gd")
const SaveData = preload("res://systems/save_data.gd")

var main
var dst := ""

func _initialize() -> void:
	call_deferred("run_capture")

func snap(name: String) -> void:
	for _i in 8:
		main._process(0.016)
		main.paint._process(0.016)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dst.path_join(name + ".png"))
	print("Saved ", name, ".png")

func run_capture() -> void:
	var had_save: bool = FileAccess.file_exists(SaveData.SAVE_PATH)
	var prev_save_txt := ""
	if had_save:
		var rf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.READ)
		if rf: prev_save_txt = rf.get_as_text(); rf.close()

	dst = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ProjectSettings.globalize_path("user://captures")
	DirAccess.make_dir_recursive_absolute(dst)
	main = load("res://rooms/room.tscn").instantiate()
	root.add_child(main)
	main.set_muted(true)
	main.set_physics_process(false)
	await process_frame

	for k in ["move", "jump", "echo", "rewind", "snap", "split", "lever", "grab", "grab_self", "anchor", "vista"]:
		main.learned[k] = true

	# Exact same Zone 0 composition across all 5 dark mood presets for clean side-by-side comparison!
	main.stage = 0; main.anchor_zone = 0; main.unlocked_sector = 0
	main.title_overlay = false; main.title_alpha = 0.0
	main._reset(false); main._snap_camera()
	main.intro_active = true; main.intro_timer = 0.45
	main.cam_zoom = 0.84; main.cam_pos = Vector2(-10.0, 20.0); main.clock = 2.0; main.paint.fog_phase = 2.0

	var presets := [
		[1, "v18_mood_1_limbo_ash"],
		[2, "v18_mood_2_deep_indigo"],
		[3, "v18_mood_3_rust_soot"],
		[4, "v18_mood_4_moonlit_gothic"],
		[5, "v18_mood_5_candlelit_pitch"],
	]
	for pr in presets:
		main.paint.mood_override = int(pr[0])
		await snap(str(pr[1]))

	# 6. Natural Rewind Motion & Bounded 3-Ghost Trail Check (real live emission moving backward!)
	main.intro_active = false
	main.paint.mood_override = 4
	main.rewinding = true
	main.anchor_active = false
	main.rewind_vel = Vector2(-420.0, 0.0)
	main.paint.clear_rewind_ghosts()
	var act = main.room.active()
	act.p = Vector2(1075.0, 700.0); act.face = 1; act.v = Vector2(420.0, 0.0); act.walk = 6.5; act.foot = World.FLOOR_ID
	main.cam_zoom = 0.88; main.cam_pos = Vector2(140.0, 30.0); main.clock = 3.2; main.paint.fog_phase = 3.2
	for fi in 10:
		act.p.x -= 15.0
		act.walk -= 0.42
		main._process(0.016)
		main.paint._process(0.016)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dst.path_join("v18_rewind_motion_check.png"))
	print("Saved v18_rewind_motion_check.png (ghosts=", main.paint.rewind_ghosts.size(), ")")

	main.paint.mood_override = 0
	main.rewinding = false
	main.paint.clear_rewind_ghosts()

	if had_save:
		var wf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.WRITE)
		if wf: wf.store_string(prev_save_txt); wf.close()
	elif FileAccess.file_exists(SaveData.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	main.queue_free()
	await process_frame
	quit(0)
