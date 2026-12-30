extends Node

const RoomRoot = preload("res://rooms/room.gd")
const World = preload("res://systems/simulation/world.gd")
@onready var game: RoomRoot = owner

func _prune_dict_after(d: Dictionary, end_tick: int) -> void:
	var to_del := []
	for k in d.keys():
		if int(k) >= end_tick:
			to_del.append(k)
	for k in to_del:
		d.erase(k)

# 잘라 내기 전의 미래를 보관해야 Shift+R로 그 미래를 잔향으로 분리할 수 있다.
func _begin_rewind() -> void:
	if game.finale_active:
		if game.broken_rewind_flash <= 0.01:
			game.broken_rewind_flash = 1.0
			game.sfx("dull_snap")
			game._add_shake(0.32)
			game._emit_burst(game.room.active().p - Vector2(0, 36), Color(0.56, 0.62, 0.68), 10, 120.0)
		return
	game.rewinding = true
	game.rewind_cache.clear()
	game.rewind_cache_start = -1
	game.snap_coyote = 0.0
	game.mark_learned("rewind")
	game.rewound_backup = {
		"inputs": game.track.duplicate(), "snaps": game.cur_snaps.duplicate(true),
		"pins": game.cur_pins.duplicate(true), "grips": game.cur_grips.duplicate(true),
		"trace": game.cur_trace.duplicate(), "spec": game.cur_spec.duplicate(true),
	}
	game.rewind_trail.clear()
	var act = game.room.active()
	game.rewind_vel = Vector2.ZERO if (act.foot != World.FREE and act.v.length() < 10.0) else -act.v
	game.rewind_elapsed = 0.0
	game.rewind_accum = 0.0
	game.rewound_chrono.clear()
	for li in game.room.levers.size():
		if game.room.levers[li].chrono and game.room.levers[li].on:
			game.rewound_chrono[li] = true
	game.anchor_prop_idx = game.room.stillstone_anchor_idx(game.room.people.size() - 1)
	if game.anchor_prop_idx >= 0:
		game.anchor_active = true
		game.anchor_player_p = act.p
		game.anchor_prop_p = game.room.props[game.anchor_prop_idx].p
		game.anchor_carrying = (act.carry_kind == 0 and act.carry_id == game.anchor_prop_idx)
		game.mark_learned("anchor")
		game.sfx("anchor_start")
	else:
		game.anchor_active = false

# 고정석을 사용했다면 위치를 고정한다. 그 외에는 공중에서 속도와 횟수 조건을 만족할 때만 추가 조준 시간을 준다.
func _finish_rewind() -> void:
	var keep_chrono: Array = game.rewound_chrono.keys()
	if game.anchor_active and game.anchor_prop_idx >= 0:
		var pd := {
			"pi": game.room.people.size() - 1, "pp": game.anchor_player_p,
			"pri": game.anchor_prop_idx, "prp": game.anchor_prop_p, "carrying": game.anchor_carrying,
		}
		if not keep_chrono.is_empty():
			pd["chrono_levers"] = keep_chrono
		game.cur_pins[game.room.tick] = pd
		_apply_live_anchor_pin()
	else:
		if not keep_chrono.is_empty():
			game.cur_pins[game.room.tick] = {"chrono_levers": keep_chrono}
		var act = game.room.active()
		if act.foot == World.FREE and game.rewind_vel.length() >= World.SNAP_MIN_SPEED and not act.dead and act.air_snaps < World.MAX_AIR_SNAPS:
			game.snap_coyote = game.SNAP_WINDOW
			game.snap_coyote_vel = game.rewind_vel
			game.snap_coyote_trail = game.rewind_trail.duplicate()
			game.slowmo_accum = 0.0
	for li in keep_chrono:
		var idx: int = int(li)
		if idx >= 0 and idx < game.room.levers.size():
			game.room.levers[idx].on = true
	game.rewinding = false
	game.rewind_cache.clear()
	game.rewind_cache_start = -1
	game.anchor_active = false
	game.anchor_prop_idx = -1
	game.rewound_backup = {}
	game.rewind_trail.clear()
	game.rewind_elapsed = 0.0
	game.rewind_accum = 0.0
	game.rewound_chrono.clear()
	game.sfx("rewind_end")

func _apply_live_anchor_pin() -> void:
	var a = game.room.active()
	a.p = game.anchor_player_p; a.last = game.anchor_player_p; a.v = Vector2.ZERO; a.dead = false; a.spawned = true
	if game.anchor_prop_idx >= 0 and game.anchor_prop_idx < game.room.props.size():
		var pr = game.room.props[game.anchor_prop_idx]
		pr.p = game.anchor_prop_p; pr.last = game.anchor_prop_p; pr.v = Vector2.ZERO
		if game.anchor_carrying:
			if pr.carrier >= 0 and pr.carrier != game.room.people.size() - 1:
				game.room.people[pr.carrier].carry_kind = -1; game.room.people[pr.carrier].carry_id = -1
			pr.carrier = game.room.people.size() - 1; a.carry_kind = 0; a.carry_id = game.anchor_prop_idx
		elif pr.carrier >= 0:
			game.room.people[pr.carrier].carry_kind = -1; game.room.people[pr.carrier].carry_id = -1; pr.carrier = -1

func _back() -> void:
	var min_tick: int = int(game.cur_spec.get("tick", 0))
	game.rewind_elapsed += World.DT
	# 매번 반올림하면 1.1배가 1배가 된다. 소수 부분을 다음 틱에 넘겨 배속을 보존한다.
	var ramp := clampf(game.rewind_elapsed / maxf(World.DT, game.REWIND_RAMP_SECONDS), 0.0, 1.0)
	var speed_mul := lerpf(game.REWIND_START, game.REWIND_MAX, ramp)
	game.rewind_accum += speed_mul
	var steps: int = int(floorf(game.rewind_accum))
	game.rewind_accum -= float(steps)
	if steps <= 0:
		return
	var end: int = maxi(min_tick, game.room.tick - steps)
	# 가장 가까운 과거 스냅샷부터 필요한 구간만 재생하고 같은 구간에서는 캐시를 사용한다.
	var start: int = end - (end % game.SNAP_STRIDE)
	var offset: int = end - start
	if game.rewind_cache_start == start and offset >= 0 and offset < game.rewind_cache.size():
		game.room.restore(game.rewind_cache[offset])
	else:
		if not game.frames.has(start):
			return
		game.room.restore(game.frames[start])
		game.rewind_cache.clear()
		game.rewind_cache.append(game.room.freeze())
		while game.room.tick < end:
			game._advance(game.track[game.room.tick])
			game.rewind_cache.append(game.room.freeze())
		game.rewind_cache_start = start
	game.track.resize(end)
	_prune_dict_after(game.cur_snaps, end)
	_prune_dict_after(game.cur_pins, end)
	_prune_dict_after(game.cur_grips, end)
	game.cur_trace.resize(int(end / 4) + 1 if end > 0 else 0)
	if not game.rewound_chrono.is_empty():
		for li in game.rewound_chrono.keys():
			var idx: int = int(li)
			if idx >= 0 and idx < game.room.levers.size():
				game.room.levers[idx].on = true
		for gt in game.room.gates:
			var want_o: bool = gt.latched or (game.room.channel_active(gt.ch) != gt.inverted)
			gt.open_t = 1.0 if want_o else 0.0
	if game.anchor_active:
		_apply_live_anchor_pin()
		game.rewind_vel = Vector2.ZERO
	else:
		var act = game.room.active()
		game.rewind_vel = Vector2.ZERO if (act.foot != World.FREE and act.v.length() < 10.0) else -act.v
		game.rewind_trail.append(act.p - Vector2(0, 32))
		if game.rewind_trail.size() > 36:
			game.rewind_trail.pop_front()
	game.running = end > min_tick or game.anchor_active
	game.splash.clear(); game.pulse = 0
	if game.clock - game.rewind_sound_cd > 0.105:
		game.rewind_sound_cd = game.clock
		var spd: float = game.rewind_vel.length() if not game.anchor_active else 220.0
		game.sfx("rewind_tick", 0.68 + clampf(spd / 950.0, 0.0, 1.25), -4.5)

# 물리 계산에서 발생한 사건을 소리와 시각 효과로 변환한다. 과거를 재계산할 때는 호출하지 않는다.
