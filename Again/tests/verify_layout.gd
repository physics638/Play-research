extends SceneTree

const RoomScene = preload("res://rooms/room.tscn")
const Campaigns = preload("res://data/campaigns.gd")
const World = preload("res://systems/simulation/world.gd")
var failures := 0

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("verify")

func buttons(main: Node) -> Array:
	var ids := []
	for button in main.ui_buttons:
		ids.append(button.id)
	return ids

func verify() -> void:
	var main = RoomScene.instantiate()
	var world = main.get_node("World")
	var layout: Array = world.build_layout()
	var count := 0
	for zone in world.get_node("Interactables").get_children():
		count += zone.get_child_count()
	check(count == 110, "Interactable marker count")
	check(world.get_node("SpawnPoints").get_child_count() == 25, "Spawn marker count")
	for i in layout.size():
		check(layout[i] == Campaigns.SECTORS[i], "Default layout differs in zone %d" % i)
	var shift := Vector2(5, -10)
	world.get_node("SpawnPoints/Zone00").position += shift
	world.get_node("Interactables/Zone00/Plate01").position += shift
	root.add_child(main)
	main.set_physics_process(false)
	main.set_process(false)
	main.anchor_zone = 0
	main._reset()
	var reference := World.new()
	check(main.room.active().p == reference.active().p + shift, "Spawn edit")
	check(main.room.plates[0].x == reference.plates[0].x + shift.x, "Plate edit")
	check(main.room.plates[0].y == reference.plates[0].y + shift.y, "Plate height")
	check(main.paint.pilot_lights.size() == 8, "Lighting pool")
	check(main.paint.backdrop_panels.size() == 25, "Backdrop count")
	await process_frame
	await process_frame
	check("title_start" in buttons(main), "Title")
	main.settings_open = true
	await process_frame
	await process_frame
	check("close_settings" in buttons(main) and "title_start" not in buttons(main), "Settings")
	main.settings_open = false
	main.title_overlay = false
	main.title_alpha = 0.0
	await process_frame
	await process_frame
	check(buttons(main) == ["toggle_vista", "open_pause"], "HUD")
	main.paused = true
	await process_frame
	await process_frame
	check("pause_resume" in buttons(main) and "open_pause" not in buttons(main), "Pause")
	main.queue_free()
	await process_frame
	print("Layout and UI failures: ", failures)
	quit(0 if failures == 0 else 1)
