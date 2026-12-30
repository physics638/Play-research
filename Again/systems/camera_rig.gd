extends Node

const RoomRoot = preload("res://rooms/room.gd")
const World = preload("res://systems/simulation/world.gd")
@onready var game: RoomRoot = owner

func _check_in_overlook(cur_w: World) -> bool:
	if cur_w == null:
		return false
	var cfg_z: Dictionary = cur_w.cfg
	if not cfg_z.has("overlook"):
		return false
	var ov: Rect2 = cfg_z["overlook"]
	var orig: Vector2 = World.zone_origin(cur_w.active_zone)
	return Rect2(orig + ov.position, ov.size).has_point(cur_w.active().p)

# 넓은 지형과 연출 구간에서는 시야를 넓힌다. 카메라 배율은 물리 속력을 바꾸지 않는다.
func _target_zoom_for(cur_w: World) -> float:
	if cur_w == null:
		return 1.0
	if game.finale_active:
		return lerpf(0.92, 0.54, clampf(game.finale_timer / 16.0, 0.0, 1.0))
	if game.title_overlay and game.stage == 0:
		return 0.84
	if game.intro_active and game.stage == 0:
		return 0.82
	if game.vista_zoom_on:
		var zb: Rect2 = cur_w.zone_boxes[clampi(game.stage, 0, cur_w.zone_boxes.size() - 1)]
		return clampf(minf(1520.0 / zb.size.x, 820.0 / zb.size.y), 0.46, 0.90)
	if game.in_overlook:
		return 0.56
	if bool(cur_w.cfg.get("quiet", false)):
		return 0.62
	return 0.94

func _target_camera_for(cur_w: World, z := -1.0) -> Vector2:
	if cur_w == null:
		return Vector2.ZERO
	var ez: float = _target_zoom_for(cur_w) if z <= 0.0 else z
	var view_w: float = 1600.0 / ez
	var view_h: float = 900.0 / ez
	if game.finale_active:
		var fc: Vector2 = cur_w.active().p + Vector2(190.0, -56.0)
		return fc - Vector2(view_w * 0.5, view_h * 0.5)
	if game.title_overlay and game.stage == 0:
		return Vector2(12.0, 24.0)
	if game.intro_active and game.stage == 0:
		# Subtle non-spoiler framing: player already sits quietly on Zone 0 floor with rain bridge far left
		return Vector2(-10.0, 6.0)
	if game.vista_zoom_on:
		var zb: Rect2 = cur_w.zone_boxes[clampi(game.stage, 0, cur_w.zone_boxes.size() - 1)]
		return zb.get_center() - Vector2(view_w * 0.5, view_h * 0.5)

	# Unclamped continuous global camera — tracks smoothly across every forward & backward seam!
	var focus = cur_w.active()
	var look_x: float = game.cam_look_x if not focus.dead else 0.0
	var pan_y: float = -110.0 if game.in_overlook else 0.0
	return Vector2(focus.p.x + look_x - view_w * 0.5, focus.p.y + pan_y - view_h * 0.56)

# 잠깐 방향을 바꿀 때는 카메라를 유지하고, 같은 방향으로 계속 달릴 때만 앞쪽을 더 보여 준다.
func _update_camera_look(cur_w: World, delta: float) -> void:
	if cur_w == null or game.vista_zoom_on or game.title_overlay or game.finale_active:
		game.cam_look_target = 0.0
		game.cam_look_x = lerpf(game.cam_look_x, 0.0, 1.0 - exp(-3.5 * delta))
		return
	var focus = cur_w.active()
	if focus.dead:
		game.cam_dir_hold = 0.0
		game.cam_look_target = 0.0
	elif absf(focus.v.x) > 85.0:
		var move_dir: int = 1 if focus.v.x > 0.0 else -1
		if move_dir == game.cam_dir_last:
			game.cam_dir_hold += delta
		else:
			game.cam_dir_last = move_dir
			game.cam_dir_hold = 0.0
		if game.cam_dir_hold >= 0.22:
			game.cam_look_target = float(move_dir) * 78.0
	else:
		game.cam_dir_hold = 0.0
		game.cam_look_target = lerpf(game.cam_look_target, 0.0, 1.0 - exp(-0.8 * delta))
	game.cam_look_x = lerpf(game.cam_look_x, game.cam_look_target, 1.0 - exp(-2.4 * delta))

func _snap_camera() -> void:
	game.cam_look_x = 0.0
	game.cam_look_target = 0.0
	game.cam_dir_last = 0
	game.cam_dir_hold = 0.0
	game.cam_zoom = _target_zoom_for(game.room)
	game.cam_pos = _target_camera_for(game.room, game.cam_zoom)

func follow(delta: float) -> void:
	game.in_overlook = _check_in_overlook(game.room)
	_update_camera_look(game.room, delta)
	var tz: float = _target_zoom_for(game.room)
	var z_spd: float = -1.6 if game.finale_active else (-2.4 if (bool(game.room.cfg.get("quiet", false)) or game.in_overlook) else -5.2)
	game.cam_zoom = lerpf(game.cam_zoom, tz, 1.0 - exp(z_spd * delta))
	var target_c: Vector2 = _target_camera_for(game.room, game.cam_zoom)
	var cam_spd: float = 1.8 if game.finale_active else (2.6 if game.in_overlook else 5.0)
	game.cam_pos.x = lerpf(game.cam_pos.x, target_c.x, 1.0 - exp(-cam_spd * delta))
	game.cam_pos.y = lerpf(game.cam_pos.y, target_c.y, 1.0 - exp(-cam_spd * delta))
