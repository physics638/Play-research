extends SceneTree
const World = preload("res://systems/simulation/world.gd")
const SaveData = preload("res://systems/save_data.gd")

var main
var dst := ""

func _initialize() -> void:
	call_deferred("run_capture")

func snap(name: String) -> void:
	for _i in 6:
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

	# 1. Zone 0 Subtle Awakening: kneeling in darkness, organic jagged basalt rock cliffs, distant mysterious Lantern-Bearer (NO magic beam!)
	main.stage = 0; main.anchor_zone = 0; main.unlocked_sector = 0
	main.title_overlay = false; main.title_alpha = 0.0
	main._reset(false); main._snap_camera()
	main.intro_active = true; main.intro_timer = 0.55
	main.cam_zoom = 0.82; main.cam_pos = Vector2(-10.0, 6.0); main.clock = 2.0
	await snap("v17_zone0_subtle_wake")
	main.intro_active = false

	# 2. Zone 1 Organic Pit & Dark Props: fractured hanging lintel, jagged iron spikes, iron-bound chest, Chiaroscuro!
	main.unlocked_sector = 24
	main.jump_to_sector(1)
	var o1: Vector2 = World.zone_origin(1)
	main.room.active().p = o1 + Vector2(360.0, 480.0); main.room.active().face = 1
	main.cam_zoom = 0.80; main.cam_pos = o1 + Vector2(20.0, 60.0); main.clock = 2.8
	await snap("v17_zone1_dark_props_organic")

	# 3. Quiet Hall I (Zone 6): panoramic 0.62, low crawl arch, shallow puddles & distant upper bridge Lantern-Bearer!
	main.jump_to_sector(6)
	var o6: Vector2 = World.zone_origin(6)
	main.room.active().p = o6 + Vector2(1580.0, 800.0); main.room.active().face = 1
	main.paint.fog_phase = 4.2
	main.cam_zoom = 0.62; main.cam_pos = o6 + Vector2(1860.0 - 800.0 / 0.62, 540.0 - 450.0 / 0.62); main.clock = 4.2
	await snap("v17_quiet1_distant_lantern")

	# 4. Quiet Hall II (Zone 12): panoramic 0.60, 22 half-submerged husks, mirror-black puddle reflections & silver ripples!
	main.jump_to_sector(12)
	var o12: Vector2 = World.zone_origin(12)
	main.room.active().p = o12 + Vector2(2160.0, 680.0); main.room.active().face = -1
	main.puddle_ripples = [
		{"x": o12.x + 2160.0, "y": o12.y + 676.0, "age": 0.35, "max_r": 58.0},
		{"x": o12.x + 2060.0, "y": o12.y + 676.0, "age": 0.82, "max_r": 46.0},
	]
	main.cam_zoom = 0.60; main.cam_pos = o12 + Vector2(2000.0 - 800.0 / 0.60, 500.0 - 450.0 / 0.60); main.clock = 5.0
	await snap("v17_quiet2_flooded_husks")
	main.puddle_ripples.clear()

	# 5. Quiet Hall III (Zone 19): panoramic 0.58, colossal live-swinging bronze Pendulum & volumetric sweep across organ pipes!
	main.jump_to_sector(19)
	var o19: Vector2 = World.zone_origin(19)
	main.room.active().p = o19 + Vector2(1380.0, 900.0); main.room.active().face = 1
	main.paint.fog_phase = 1.05
	main.cam_zoom = 0.58; main.cam_pos = o19 + Vector2(1520.0 - 800.0 / 0.58, 520.0 - 450.0 / 0.58); main.clock = 6.0
	await snap("v17_quiet3_colossal_pendulum")

	# 6. Zone 10 Dark Steam Grate + Foundry Anvil + Gyro Tuning Core + Arched Organic Viaduct + Chiaroscuro!
	main.jump_to_sector(10)
	main.room.refresh_cycle(3)
	var o10: Vector2 = World.zone_origin(10)
	main.room.bounce_pads[main.room.bounce_pads.size() - 1].anim = 0.65
	main.room.active().p = o10 + Vector2(1140.0, 880.0); main.room.active().face = -1
	main.cam_zoom = 0.84; main.cam_pos = o10 + Vector2(260.0, 120.0); main.clock = 6.8
	await snap("v17_zone10_dark_vent_chiaroscuro")

	if had_save:
		var wf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.WRITE)
		if wf: wf.store_string(prev_save_txt); wf.close()
	elif FileAccess.file_exists(SaveData.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	main.queue_free()
	await process_frame
	quit(0)
