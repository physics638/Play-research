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

	# 1. Zone 0 Subtle Awakening: kneeling child beside iron ember bowl, distant child Lantern-Bearer on left rain cliff, luminous misty Gothic sanctuary!
	main.stage = 0; main.anchor_zone = 0; main.unlocked_sector = 0
	main.title_overlay = false; main.title_alpha = 0.0
	main._reset(false); main._snap_camera()
	main.intro_active = true; main.intro_timer = 0.45
	main.cam_zoom = 0.84; main.cam_pos = Vector2(-10.0, 20.0); main.clock = 2.0; main.paint.fog_phase = 2.0
	await snap("v18_pilot_zone0_wake")
	main.intro_active = false

	# 2. Zone 0 Live Action: child running toward open stone portcullis gate, smoky child Echo standing on bronze pressure plate I, child-bell statue visible!
	main.room.active().p = Vector2(1015.0, 700.0); main.room.active().face = 1; main.room.active().v = Vector2(210.0, 0.0); main.room.active().walk = 1.6
	main.room.plates[0].pressed = true
	main.room.gates[0].open_t = 0.78
	if main.room.people.size() == 1:
		# Spawn a temporary smoky echo clone strictly for screenshot composition
		var ec = World.Body.new(Vector2(880.0, 700.0), 0, Vector2.ZERO, 1)
		main.room.people.insert(0, ec)
	main.cam_zoom = 0.84; main.cam_pos = Vector2(180.0, 30.0); main.clock = 3.2; main.paint.fog_phase = 3.2
	await snap("v18_pilot_zone0_echo_action")

	# 3. Zone 1 Chasm Vista: child standing at cliff edge overlooking fractured hanging lintel, jagged iron bramble spikes, oak-and-iron crate across chasm!
	main.unlocked_sector = 24
	main.jump_to_sector(1)
	var o1: Vector2 = World.zone_origin(1)
	main.room.active().p = o1 + Vector2(360.0, 480.0); main.room.active().face = 1; main.room.active().v = Vector2.ZERO
	main.cam_zoom = 0.80; main.cam_pos = o1 + Vector2(20.0, 60.0); main.clock = 4.2; main.paint.fog_phase = 4.2
	await snap("v18_pilot_zone1_chasm")

	# 4. Zone 1 Crate Carry: child carrying hand-painted oak-and-iron relic crate approaching bronze pressure plate I & portcullis gate!
	main.room.active().p = o1 + Vector2(1380.0, 700.0); main.room.active().face = 1; main.room.active().v = Vector2(150.0, 0.0); main.room.active().walk = 0.6
	main.room.active().carry_kind = 0; main.room.active().carry_id = 0
	if main.room.props.size() > 0:
		main.room.props[0].p = o1 + Vector2(1398.0, 684.0)
	main.room.relic_gates[0].latched = true
	main.cam_zoom = 0.88; main.cam_pos = o1 + Vector2(130.0, 110.0); main.clock = 5.0; main.paint.fog_phase = 5.0
	await snap("v18_pilot_zone1_crate_carry")

	if had_save:
		var wf := FileAccess.open(SaveData.SAVE_PATH, FileAccess.WRITE)
		if wf: wf.store_string(prev_save_txt); wf.close()
	elif FileAccess.file_exists(SaveData.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.SAVE_PATH))

	main.queue_free()
	await process_frame
	quit(0)
