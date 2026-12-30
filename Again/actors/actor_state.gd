extends RefCounted

const FLOOR_ID := -1

class Body:
	var p: Vector2
	var v := Vector2.ZERO
	var last: Vector2
	var foot := FLOOR_ID
	var dead := false
	var spawned := true
	var spawn_tick := 0
	var spawn_pos := Vector2.ZERO
	var spawn_vel := Vector2.ZERO
	var face := 1
	var prev := 0
	var buffer := 0
	var grace := 0
	var squash := 0.0
	var walk := 0.0
	var last_step_i := 0
	var ignore := 0
	var carry_kind := -1
	var carry_id := -1
	var carried_by := -1
	var crouch := false
	var jump_age := 999
	var bump_cd := 0
	var has_lantern := false
	var diverged := false
	var diverge_tick := -999
	var ghost_p := Vector2.ZERO
	var thrown_air := false
	var air_snaps := 0
	var snap_flash := 0.0
	var skid_cd := 0
	var grip_anim := 0.0
	var crouch_blend := 0.0

	func _init(pos: Vector2, st := 0, sv := Vector2.ZERO, init_face := 1):
		p = pos
		last = pos
		spawn_tick = st
		spawn_pos = pos
		spawn_vel = sv
		spawned = (st <= 0)
		face = init_face
		if spawned:
			v = sv
			if sv.x > 5.0:
				face = 1
			elif sv.x < -5.0:
				face = -1

class Prop:
	var kind: String
	var zone_id := 0
	var persist_key := ""
	var p: Vector2
	var home_p: Vector2
	var v := Vector2.ZERO
	var last: Vector2
	var foot := FLOOR_ID
	var dead := false
	var carrier := -1
	var spin := 0.0
	var angle := 0.0
	var squash := 0.0
	var strained := false
	var hover_timer := 0
	var hover_locked := false
	var w := 32.0
	var h := 64.0
	var mass := 0.30
	var persistent := false
	var bounce := 0.24
	var wind_scale := 0.65
	var throw_scale := 1.0

	func _init(k: String, pos: Vector2, zi := 0, pkey := ""):
		kind = k
		zone_id = zi
		persist_key = pkey
		p = pos
		home_p = pos
		last = pos
		match k:
			"stillstone":
				w = 32.0; h = 64.0; mass = 1.0; persistent = true; bounce = 0.08; wind_scale = 0.05; throw_scale = 0.68
			"orb":
				w = 30.0; h = 60.0; mass = 0.25; persistent = false; bounce = 0.80; wind_scale = 0.95; throw_scale = 1.12
			"drift":
				w = 36.0; h = 58.0; mass = 0.15; persistent = false; bounce = 0.28; wind_scale = 1.35; throw_scale = 1.22
			"hover":
				w = 34.0; h = 58.0; mass = 0.30; persistent = false; bounce = 0.15; wind_scale = 0.20; throw_scale = 1.05
			"anvil":
				w = 34.0; h = 62.0; mass = 2.20; persistent = false; bounce = 0.04; wind_scale = 0.02; throw_scale = 0.72
			_:
				w = 32.0; h = 64.0; mass = 0.30; persistent = false; bounce = 0.24; wind_scale = 0.65; throw_scale = 1.0

class Husk:
	var p: Vector2
	var face := 1
	var zone_id := 0
	var ambient := false
	var t := 0.0
	func _init(pos: Vector2, f := 1, zi := 0, is_amb := false, ts := 0.0):
		p = pos
		face = f
		zone_id = zi
		ambient = is_amb
		t = ts
