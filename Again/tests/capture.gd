extends SceneTree
# Captures live GPU-rendered screenshots of Home, Locked Chapters, Contextual Tutorials,
# Post-Shift Bullet-Time Rewind Snap Coach, Sleek Esc Pause, Settings, Stage Workshop, and Dark Biomes.

const World = preload("res://world.gd")
const SaveData = preload("res://save_data.gd")

var main
var dst := ""

func _initialize() -> void:
	call_deferred("run_capture")

func send_key(code: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func snap(name: String) -> void:
	main._process(0.016)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dst.path_join(name + ".png"))
	print("Saved ", name, ".png")

func run_capture() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		dst = OS.get_cmdline_user_args()[0]
	else:
		dst = "C:/Users/shinw/.gemini/antigravity/brain/2b16dd9e-b496-4fe9-b43e-edd9ed897266/scratch"

	main = load("res://room.tscn").instantiate()
	root.add_child(main)
	main.set_muted(true)
	main.set_physics_process(false)
	await process_frame

	# 1. Home Screen (fresh dark-indie diorama)
	main.unlocked = 0
	main.cleared.clear()
	main.go_home()
	main.clock = 2.4
	await snap("v3_home")

	# 2. Locked Chapters Screen (Chapter I cleared ★, Chapter II unlocked, III~VI sealed 🔒)
	main.unlocked = 1
	main.cleared = {0: true}
	main.best_echoes = {0: 1}
	main.open_chapters()
	main.clock = 3.1
	await snap("v3_chapters")

	# 3. Chapter I: Candlelit Crypt + Gentle Contextual Move Tutorial Pill
	main.learned.clear()
	main.start_campaign_stage(0)
	main.clock = 3.8
	await snap("v3_stage0_tutorial")

	# 4. Chapter II: Clockwork Well + Post-Shift Slow-Mo Bullet-Time Rewind Snap Coach & Trajectory Arc!
	main.unlocked = 5
	main.start_campaign_stage(1)
	send_key(KEY_D, true)
	for _t in 175:
		main._physics_process(World.DT)
	send_key(KEY_D, false)
	for _t in 10:
		main._physics_process(World.DT)
	send_key(KEY_SHIFT, true)
	for _t in 20:
		main._physics_process(World.DT)
	send_key(KEY_SHIFT, false)
	send_key(KEY_D, true)
	main._physics_process(World.DT)
	main.clock += 2.8
	await snap("v3_stage1_snap_coach")
	send_key(KEY_D, false)

	# 5. Sleek Esc Pause Modal (zero wall-of-text keybind dump!)
	main.paused = true
	main.settings_open = false
	main.menu_sel = 0
	await snap("v3_pause")

	# 6. Settings Modal
	main.settings_open = true
	await snap("v3_settings")
	main.settings_open = false
	main.paused = false

	# 7. Custom Stage Workshop ("성소 공방")
	main.open_editor()
	main.clock += 1.0
	await snap("v3_editor")

	# 8. Chapter V: Bioluminescent Abyssal Sluice (High Tide)
	main.start_campaign_stage(4)
	main.attempts.append({"inputs": PackedByteArray([2, 2]), "snaps": {}, "pins": {}, "trace": [], "spec": main._default_spec()})
	main.attempts.append({"inputs": PackedByteArray([2, 2]), "snaps": {}, "pins": {}, "trace": [], "spec": main._default_spec()})
	main._reset(false)
	main.water_vis_y = main.room.water_y
	main.clock += 3.0
	await snap("v3_stage4_sluice")

	# 9. Chapter VI: Black-Sun Eclipse Sanctuary (Low-G Eclipse Corona + Lantern Hero)
	main.start_campaign_stage(5)
	main.attempts.append({"inputs": PackedByteArray([2, 2]), "snaps": {}, "pins": {}, "trace": [], "spec": main._default_spec()})
	main._reset(false)
	main.low_g_vis = 1.0
	main.clock += 3.0
	await snap("v3_stage5_eclipse")

	quit(0)
