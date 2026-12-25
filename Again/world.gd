extends RefCounted
# AGAIN v5.0 — 120Hz deterministic physics engine supporting:
# - Monumental wide+tall scrolling worlds (up to 4400x1800)
# - 24 Main Campaign chapters (4 Wings) + 6 Tutorial lessons via campaigns.gd
# - 7 loop-shifting physical environments: TIDE, WIND, GRAVITY, FROST, DILATE, MONSOON, PHASE
# - Anti-cheese balanced Echo Vault (-935), sealed ceilings, & exact freeze()/restore() determinism.

const Campaigns = preload("res://campaigns.gd")

const DT = 1.0 / 120.0
const FREE = -2
const FLOOR_ID = -1
const LIFT_L = 0
const LIFT_R = 1
const CRUMBLE_BASE = 50
const PROP_BASE = 100
const PERSON_BASE = 300
const WATER_SURF = 500

const G_BASE = 1700.0
const LEFT = 1
const RIGHT = 2
const JUMP = 4
const GRIP = 8
const DOWN = 16
const UP = 32

const TUTORIAL_STAGES = Campaigns.TUTORIAL_STAGES
const CAMPAIGN_STAGES = Campaigns.CAMPAIGN_STAGES
const STAGES = Campaigns.TUTORIAL_STAGES

static func get_stages(track: String) -> Array:
	return CAMPAIGN_STAGES if track == "campaign" else TUTORIAL_STAGES

static func get_stage_cfg(track: String, idx: int) -> Dictionary:
	var list := get_stages(track)
	return list[clampi(idx, 0, list.size() - 1)]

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
	var snap_flash := 0.0
	var skid_cd := 0

	func _init(pos: Vector2, st := 0, sv := Vector2.ZERO):
		p = pos
		last = pos
		spawn_tick = st
		spawn_pos = pos
		spawn_vel = sv
		spawned = (st <= 0)

class Prop:
	var kind: String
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

	func _init(k: String, pos: Vector2):
		kind = k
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

class Crumble:
	var x1 := 0.0
	var x2 := 160.0
	var y := 600.0
	var h := 28.0
	var state := 0 # 0 intact, 1 shaking, 2 broken
	var timer := 0 # ticks
	func _init(d: Dictionary):
		x1 = float(d.get("x1", 0.0))
		x2 = float(d.get("x2", x1 + 160.0))
		y = float(d.get("y", 600.0))
		h = float(d.get("h", 28.0))

class Plate:
	var x := 0.0
	var y := 600.0
	var w := 110.0
	var ch := "A"
	var min_mass := 0.25
	var ceiling := false
	var pressed := false
	var load_mass := 0.0
	func _init(d: Dictionary):
		x = float(d.get("x", 0.0))
		y = float(d.get("y", 600.0))
		w = float(d.get("w", 110.0))
		ch = str(d.get("ch", "A"))
		min_mass = float(d.get("min_mass", 0.25))
		ceiling = bool(d.get("ceiling", false))

class Lever:
	var x := 0.0
	var y := 600.0
	var ch := "A"
	var on := false
	var chrono := false # Rewind-immune temporal lever (stays ON when rewinding with Shift!)
	func _init(d: Dictionary):
		x = float(d.get("x", 0.0))
		y = float(d.get("y", 600.0))
		ch = str(d.get("ch", "A"))
		on = bool(d.get("on", false))
		chrono = bool(d.get("chrono", false))

class Gate:
	var x := 0.0
	var y := 400.0
	var w := 56.0
	var h := 220.0
	var ch := "A"
	var inverted := false
	var open_t := 0.0
	func _init(d: Dictionary):
		x = float(d.get("x", 0.0))
		y = float(d.get("y", 400.0))
		w = float(d.get("w", 56.0))
		h = float(d.get("h", 220.0))
		ch = str(d.get("ch", "A"))
		inverted = bool(d.get("inverted", false))
		open_t = 1.0 if inverted else 0.0

class RelicGate:
	var x := 0.0
	var y := 400.0
	var w := 30.0
	var h := 180.0
	var ch := ""
	func _init(d: Dictionary):
		x = float(d.get("x", 0.0))
		y = float(d.get("y", 400.0))
		w = float(d.get("w", 30.0))
		h = float(d.get("h", 180.0))
		ch = str(d.get("ch", ""))

class BouncePad:
	var x := 0.0
	var y := 600.0
	var vx := 0.0
	var vy := -950.0
	var cd := 0
	var anim := 0.0
	func _init(d: Dictionary):
		x = float(d.get("x", 0.0))
		y = float(d.get("y", 600.0))
		vx = float(d.get("vx", 0.0))
		vy = float(d.get("vy", -950.0))

class Hazard:
	var x := 0.0
	var y := 700.0
	var w := 120.0
	var h := 30.0
	func _init(d: Dictionary):
		x = float(d.get("x", 0.0))
		y = float(d.get("y", 700.0))
		w = float(d.get("w", 120.0))
		h = float(d.get("h", 30.0))

var track := "campaign"
var stage := 0
var is_custom := false
var cfg: Dictionary
var world_w := 1600.0
var world_h := 900.0
var cycle := 0
var people := []
var props := []
var crumbles := []
var plates := []
var levers := []
var gates := []
var relic_gates := []
var bounce_pads := []
var hazards := []
var orig_traces := []
var travel := 0.0
var last_travel := 0.0
var speed := 0.0
var left_load := 0.0
var right_load := 0.0
var pulley_cfg := {"lx": 230.0, "ly": 445.0, "rx": 870.0, "ry": 700.0, "travel": 260.0, "w": 216.0}
var tick := 0
var win := false
var striker := -1
var events := []
var bell := Vector2.ZERO
var bell_hit := -90
var water_y := 850.0
var gravity := G_BASE

func _init(n := 1, stg := 0, persisted := {}, traces := [], specs := [], custom_cfg := {}, trk := "tutorial"):
	track = trk
	if not custom_cfg.is_empty():
		is_custom = true
		stage = -1
		cfg = custom_cfg
	else:
		is_custom = false
		var list := get_stages(track)
		stage = clampi(stg, 0, list.size() - 1)
		cfg = list[stage]
	var sz_raw = cfg.get("size", Vector2(1600, 900))
	if sz_raw is Vector2:
		world_w = maxf(1600.0, sz_raw.x)
		world_h = maxf(900.0, sz_raw.y)
	elif sz_raw is Array and sz_raw.size() >= 2:
		world_w = maxf(1600.0, float(sz_raw[0]))
		world_h = maxf(900.0, float(sz_raw[1]))
	if cfg.has("pulley") and cfg["pulley"] is Dictionary:
		var pc: Dictionary = cfg["pulley"]
		pulley_cfg = {
			"lx": float(pc.get("lx", 230.0)),
			"ly": float(pc.get("ly", 445.0)),
			"rx": float(pc.get("rx", 870.0)),
			"ry": float(pc.get("ry", 700.0)),
			"travel": float(pc.get("travel", 260.0)),
			"w": float(pc.get("w", 216.0)),
		}
	cycle = mini(2, maxi(0, n - 1))
	var w_arr: Array = cfg.get("water", [world_h + 60.0, world_h + 60.0, world_h + 60.0])
	water_y = float(w_arr[mini(cycle, w_arr.size() - 1)])
	gravity = current_gravity()
	bell = cfg["bell"]
	orig_traces = traces
	var sp: Vector2 = cfg["spawn"]
	for i in n:
		var st := 0
		var spos := sp
		var svel := Vector2.ZERO
		if i < specs.size() and specs[i] is Dictionary:
			st = specs[i].get("tick", 0)
			spos = specs[i].get("pos", sp)
			svel = specs[i].get("vel", Vector2.ZERO)
		var b = Body.new(spos, st, svel)
		if cfg.get("bell_mode", "ANY") == "RESCUE" and i == 0:
			b.has_lantern = true
		people.append(b)
	for idx in cfg.get("props", []).size():
		var pd = cfg["props"][idx]
		var pos: Vector2 = pd["p"]
		if pd["kind"] == "stillstone" and persisted.has(idx):
			pos = persisted[idx]
		var pr_obj := Prop.new(pd["kind"], pos)
		pr_obj.home_p = pd["p"]
		props.append(pr_obj)
	for d in cfg.get("crumbles", []):
		crumbles.append(Crumble.new(d))
	for d in cfg.get("plates", []):
		plates.append(Plate.new(d))
	for d in cfg.get("levers", []):
		levers.append(Lever.new(d))
	for d in cfg.get("gates", []):
		gates.append(Gate.new(d))
	for d in cfg.get("relic_gates", []):
		relic_gates.append(RelicGate.new(d))
	for d in cfg.get("bounce_pads", []):
		bounce_pads.append(BouncePad.new(d))
	for d in cfg.get("hazards", []):
		hazards.append(Hazard.new(d))

func current_gravity() -> float:
	var e := str(cfg.get("env", "CALM"))
	if e == "GRAVITY" and cycle >= 1:
		return G_BASE * (0.48 if cycle >= 2 else 0.56)
	if e == "DILATE" and cycle == 1:
		return G_BASE * 0.68 # Heavy amber viscosity hangtime!
	return G_BASE

func water_frozen() -> bool:
	return str(cfg.get("env", "CALM")) == "FROST" and cycle >= 2

func is_icy() -> bool:
	return str(cfg.get("env", "CALM")) == "FROST" and cycle >= 1

func is_dilate_surge() -> bool:
	return str(cfg.get("env", "CALM")) == "DILATE" and cycle >= 2

func is_phase_buoyant() -> bool:
	return str(cfg.get("env", "CALM")) == "PHASE" and cycle == 1

func monsoon_wind_accel() -> float:
	if str(cfg.get("env", "CALM")) != "MONSOON":
		return 0.0
	if cycle == 1:
		return -260.0 # Westward headwind!
	if cycle >= 2:
		return 340.0  # Eastward tailwind!
	return 0.0

func has_updraft() -> bool:
	return str(cfg.get("env", "CALM")) in ["WIND", "MONSOON"] and cycle >= 1

func has_gale() -> bool:
	return str(cfg.get("env", "CALM")) in ["WIND", "MONSOON"] and cycle >= 2

func in_updraft(p: Vector2) -> bool:
	var zones: Array = cfg.get("zones", [])
	if zones.size() > 0:
		for z in zones:
			if z.get("kind", "") == "updraft" and cycle >= int(z.get("min_cycle", 0)):
				var rc: Rect2 = z["rect"] if z["rect"] is Rect2 else Rect2(float(z["rect"][0]), float(z["rect"][1]), float(z["rect"][2]), float(z["rect"][3]))
				if rc.has_point(p):
					return true
		return false
	return has_updraft() and p.x >= 500.0 and p.x <= 1000.0 and p.y > 235.0

func in_gale(p: Vector2) -> bool:
	var zones: Array = cfg.get("zones", [])
	if zones.size() > 0:
		for z in zones:
			if z.get("kind", "") == "gale" and cycle >= int(z.get("min_cycle", 0)):
				var rc: Rect2 = z["rect"] if z["rect"] is Rect2 else Rect2(float(z["rect"][0]), float(z["rect"][1]), float(z["rect"][2]), float(z["rect"][3]))
				if rc.has_point(p):
					return true
		return false
	return has_gale() and p.y < 355.0

func _single_ch_active(c: String) -> bool:
	for pl in plates:
		if pl.ch == c and pl.pressed:
			return true
	for lv in levers:
		if lv.ch == c and lv.on:
			return true
	return false

func channel_active(ch: String) -> bool:
	if ch.is_empty():
		return false
	if ch.contains("+"):
		for part in ch.split("+"):
			if not _single_ch_active(part):
				return false
		return true
	return _single_ch_active(ch)

func active() -> Body:
	return people.back()

func stillstone_anchor_idx(person_idx: int) -> int:
	if person_idx < 0 or person_idx >= people.size():
		return -1
	var o: Body = people[person_idx]
	if o.dead or not o.spawned:
		return -1
	if o.carry_kind == 0 and o.carry_id >= 0 and props[o.carry_id].kind == "stillstone":
		return o.carry_id
	if o.foot >= PROP_BASE and o.foot < PERSON_BASE:
		var p_idx = o.foot - PROP_BASE
		if p_idx >= 0 and p_idx < props.size() and props[p_idx].kind == "stillstone":
			return p_idx
	return -1

# Forgiving, physically grounded Rewind Snap calculation (zero flat-ground cheese!).
static func compute_snap_velocity(rewind_vel: Vector2, steer_dir := 0) -> Vector2:
	var mag := rewind_vel.length()
	if mag < 210.0:
		return Vector2.ZERO
	var vx: float
	if steer_dir != 0:
		vx = float(steer_dir) * clampf(380.0 + mag * 0.23, 380.0, 635.0)
	else:
		vx = clampf(rewind_vel.x * 0.94, -635.0, 635.0)
	var up_spd := -rewind_vel.y
	var kick := 0.0
	if up_spd > 175.0:
		var deep_fall_ramp := clampf((up_spd - 765.0) / 145.0, 0.0, 1.0)
		kick = lerpf(-35.0, -340.0, deep_fall_ramp)
	var vy := clampf(rewind_vel.y * (1.02 + 0.06 * clampf((up_spd - 765.0) / 145.0, 0.0, 1.0)) + kick, -1240.0, 620.0)
	return Vector2(vx, vy)

func surface(i: int, d: float) -> float:
	return float(pulley_cfg["ly"]) + d if i == 0 else float(pulley_cfg["ry"]) - d

func centre(i: int) -> float:
	return float(pulley_cfg["lx"]) if i == 0 else float(pulley_cfg["rx"])

func floor_at(x: float, w: float, prev_y: float) -> float:
	var best := world_h + 260.0
	for l in cfg.get("ledges", []):
		if x + w > l[0] and x - w < l[1]:
			if prev_y <= l[2] + 22.0 and l[2] < best:
				best = l[2]
	# FROST Cycle III: water freezes into a solid walkable ice sheet!
	if water_frozen() and prev_y <= water_y + 22.0 and water_y < best:
		best = water_y
	return best

func clamp_wall(p: Vector2, w: float, h: float, prev_y: float, vy := 0.0, is_prop := false) -> Vector2:
	p.x = clampf(p.x, 18.0 + w, world_w - 18.0 - w)
	for l in cfg.get("ledges", []):
		if p.y <= l[2] + 0.5 or p.y - h >= l[3] - 0.5:
			continue
		if p.x + w <= l[0] or p.x - w >= l[1]:
			continue
		if prev_y <= l[2] + 13.0 and vy <= 140.0:
			p.y = l[2]
			continue
		var mid = (l[0] + l[1]) * 0.5
		if l[0] <= 0.0:
			p.x = l[1] + w
		elif l[1] >= world_w:
			p.x = l[0] - w
		elif p.x < mid:
			p.x = l[0] - w
		else:
			p.x = l[1] + w
	# Solid closed Stone Gates block BOTH people AND props
	for gt in gates:
		if gt.open_t >= 0.72:
			continue
		var eff_h: float = gt.h * (1.0 - gt.open_t)
		var g_bot: float = gt.y + eff_h
		if p.y <= gt.y + 0.5 or p.y - h >= g_bot - 0.5:
			continue
		if p.x + w <= gt.x or p.x - w >= gt.x + gt.w:
			continue
		var gmid: float = gt.x + gt.w * 0.5
		if p.x < gmid:
			p.x = gt.x - w
		else:
			p.x = gt.x + gt.w + w
	# Relic Gates block ONLY people (props pass right through!)
	if not is_prop:
		for rg in relic_gates:
			if not rg.ch.is_empty() and channel_active(rg.ch):
				continue
			if p.y <= rg.y + 0.5 or p.y - h >= rg.y + rg.h - 0.5:
				continue
			if p.x + w <= rg.x or p.x - w >= rg.x + rg.w:
				continue
			var rmid: float = rg.x + rg.w * 0.5
			if p.x < rmid:
				p.x = rg.x - w
			else:
				p.x = rg.x + rg.w + w
	return p

func ceiling_check(o, w: float, h: float) -> void:
	for l in cfg.get("ledges", []):
		if l[3] >= world_h - 10.0:
			continue
		if o.p.x + w > l[0] + 2.0 and o.p.x - w < l[1] - 2.0:
			if o.last.y - h >= l[3] - 2.0 and o.p.y - h < l[3]:
				o.p.y = l[3] + h
				if o.v.y < 0.0:
					o.v.y = 0.0

func load_on(id: int) -> int:
	for _j in 8:
		if id < PROP_BASE:
			return id
		if id >= PERSON_BASE:
			var pi = id - PERSON_BASE
			if pi < 0 or pi >= people.size():
				return FREE
			var p_obj = people[pi]
			id = people[p_obj.carried_by].foot if p_obj.carried_by >= 0 else p_obj.foot
		else:
			var pr_i = id - PROP_BASE
			if pr_i < 0 or pr_i >= props.size():
				return FREE
			var pr = props[pr_i]
			id = people[pr.carrier].foot if pr.carrier >= 0 else pr.foot
	return FREE

func weight() -> void:
	if not cfg.get("has_pulley", false):
		return
	left_load = 0.0
	right_load = 0.0
	for a in people:
		if a.dead or not a.spawned:
			continue
		var n = load_on(people[a.carried_by].foot if a.carried_by >= 0 else a.foot)
		if n == LIFT_L:
			left_load += 1.0
		elif n == LIFT_R:
			right_load += 1.0
	for pr in props:
		if pr.dead:
			continue
		var n = load_on(people[pr.carrier].foot if pr.carrier >= 0 else pr.foot)
		if n == LIFT_L:
			left_load += pr.mass
		elif n == LIFT_R:
			right_load += pr.mass
	last_travel = travel
	var max_tr: float = float(pulley_cfg["travel"])
	var force = left_load - right_load - 0.45
	speed = clampf((speed + DT * force * 2480.0) / (1.0 + DT * 5.4), -310.0, 310.0)
	travel += speed * DT
	if travel <= 0.0 or travel >= max_tr:
		travel = clampf(travel, 0.0, max_tr)
		if absf(speed) > 110.0:
			events.append(["lock", Vector2(centre(1), surface(1, travel))])
		speed = 0.0

func update_mechanisms() -> void:
	# 1. Crumbling Bridges
	for ci in crumbles.size():
		var cr: Crumble = crumbles[ci]
		if cr.state == 0:
			for a in people:
				if not a.dead and a.spawned and a.foot == CRUMBLE_BASE + ci:
					cr.state = 1
					cr.timer = 74 # ~0.62s before shattering!
					events.append(["crumble_crack", Vector2((cr.x1 + cr.x2) * 0.5, cr.y)])
					break
		elif cr.state == 1:
			cr.timer -= 1
			if cr.timer <= 0:
				cr.state = 2
				cr.timer = 360 # 3.0s until reforms
				events.append(["crumble_break", Vector2((cr.x1 + cr.x2) * 0.5, cr.y)])
				for a in people:
					if a.foot == CRUMBLE_BASE + ci:
						a.foot = FREE
		elif cr.state == 2:
			cr.timer -= 1
			if cr.timer <= 0:
				cr.state = 0
				cr.timer = 0

	# 2. Pressure Plates (floor AND inverted ceiling plates for PHASE buoyancy!)
	for pl in plates:
		var m := 0.0
		for a in people:
			if a.dead or not a.spawned or a.carried_by >= 0:
				continue
			var ay: float = (a.p.y - 64.0) if pl.ceiling else a.p.y
			if absf(a.p.x - pl.x) < pl.w * 0.5 + 14.0 and absf(ay - pl.y) < 18.0:
				m += 1.0
		for pr in props:
			if pr.dead or pr.carrier >= 0:
				continue
			var py: float = (pr.p.y - pr.h) if pl.ceiling else pr.p.y
			if absf(pr.p.x - pl.x) < pl.w * 0.5 + pr.w * 0.7 and absf(py - pl.y) < 18.0:
				m += pr.mass
		pl.load_mass = m
		var now_on: bool = (m >= pl.min_mass)
		if now_on != pl.pressed:
			pl.pressed = now_on
			events.append([("phase_float" if (now_on and pl.ceiling) else ("plate_on" if now_on else "plate_off")), Vector2(pl.x, pl.y)])

	# 3. Stone Gates
	for gt in gates:
		var want_open: bool = (channel_active(gt.ch) != gt.inverted)
		var prev_o: float = gt.open_t
		gt.open_t = move_toward(gt.open_t, 1.0 if want_open else 0.0, DT * 2.8)
		if prev_o < 0.05 and gt.open_t >= 0.05:
			events.append(["gate_open", Vector2(gt.x + gt.w * 0.5, gt.y + gt.h * 0.5)])
		elif prev_o > 0.95 and gt.open_t <= 0.95:
			events.append(["gate_close", Vector2(gt.x + gt.w * 0.5, gt.y + gt.h * 0.5)])

	# 4. Bounce Pads cooldown & animation
	for bp in bounce_pads:
		if bp.cd > 0:
			bp.cd -= 1
		bp.anim = move_toward(bp.anim, 0.0, DT * 5.0)

func is_pinned_by_heavy(prop_idx: int) -> bool:
	var target = props[prop_idx]
	for j in props.size():
		if j == prop_idx:
			continue
		var other = props[j]
		if other.dead or other.carrier >= 0 or other.mass < 0.85:
			continue
		if other.foot == PROP_BASE + prop_idx:
			return true
		if absf(other.p.x - target.p.x) < target.w + other.w - 4.0 and absf(other.p.y - (target.p.y - target.h)) < 16.0:
			return true
	return false

func land_prop(idx: int) -> void:
	var pr: Prop = props[idx]
	if pr.hover_locked:
		pr.foot = FREE
		pr.v = Vector2.ZERO
		return
	var ground = floor_at(pr.p.x, pr.w, pr.last.y)
	var foot = FLOOR_ID
	var takeoff = pr.foot
	for ci in crumbles.size():
		var cr: Crumble = crumbles[ci]
		if cr.state == 2:
			continue
		if pr.p.x + pr.w > cr.x1 and pr.p.x - pr.w < cr.x2:
			if (pr.last.y <= cr.y + 18.0 or takeoff == CRUMBLE_BASE + ci) and cr.y < ground:
				ground = cr.y
				foot = CRUMBLE_BASE + ci
	if cfg.get("has_pulley", false):
		var half_pw: float = float(pulley_cfg["w"]) * 0.5 - 3.0
		for i in 2:
			var h_surf = surface(i, travel)
			if absf(pr.p.x - centre(i)) < half_pw + pr.w * 0.75:
				if (pr.last.y <= surface(i, last_travel) + 1.5 or takeoff == i) and h_surf <= ground:
					ground = h_surf
					foot = i
	for j in props.size():
		if j == idx:
			continue
		var other: Prop = props[j]
		if other.dead or other.carrier >= 0:
			continue
		if absf(pr.p.x - other.p.x) < pr.w + other.w - 6.0:
			var top_y = other.p.y - other.h
			if (pr.last.y <= other.last.y - other.h + 4.0 or takeoff == PROP_BASE + j) and top_y < ground:
				ground = top_y
				foot = PROP_BASE + j
	if pr.p.y >= ground - 0.1 or (takeoff == foot and absf(pr.p.y - ground) < 12.0):
		if pr.kind == "orb" and takeoff == FREE and pr.v.y > 190.0:
			pr.p.y = ground
			pr.v.y = -pr.v.y * pr.bounce
			pr.v.x *= 0.90
			pr.squash = 1.0
			pr.foot = FREE
			events.append(["bounce_soft", pr.p])
			return
		if takeoff == FREE and pr.v.y > 120.0:
			var snd := "anvil_drop" if pr.kind == "anvil" else ("stone" if pr.kind == "stillstone" else "thud")
			events.append([snd, Vector2(pr.p.x, ground)])
			pr.squash = 1.0
		pr.foot = foot
		pr.p.y = ground
		pr.v.y = 0.0
		pr.spin = 0.0
		pr.hover_timer = 0
		pr.angle = move_toward(wrapf(pr.angle, -PI / 4.0, PI / 4.0), 0.0, 0.12)
	else:
		pr.foot = FREE

	if pr.persistent and not (str(cfg.get("env", "CALM")) in ["TIDE", "FROST"]) and pr.p.y >= minf(water_y + 24.0, world_h + 10.0):
		pr.p = pr.home_p
		pr.last = pr.home_p
		pr.v = Vector2.ZERO
		pr.foot = FLOOR_ID
		events.append(["diverge", pr.p, pr.p])
		return

	if pr.kind == "drift" and not water_frozen() and pr.p.y > water_y + 6.0:
		var pinned = is_pinned_by_heavy(idx)
		pr.strained = pinned
		if not pinned:
			var target_y = water_y + 18.0
			if pr.p.y <= target_y + 10.0 and absf(pr.v.y) < 120.0:
				pr.p.y = lerpf(pr.p.y, target_y, 0.25)
				pr.v.y = 0.0
				pr.foot = WATER_SURF
				pr.angle = move_toward(pr.angle, 0.0, 0.15)
				pr.spin = 0.0
	else:
		if not (is_phase_buoyant() and pr.mass < 0.50 and pr.kind != "hover"):
			pr.strained = false
		if not water_frozen() and pr.p.y >= water_y + 18.0 and cfg.get("env", "CALM") != "TIDE" and not pr.persistent:
			pr.dead = true
			pr.foot = FREE
			events.append(["water", Vector2(pr.p.x, water_y)])

func process_prop(idx: int) -> void:
	var pr: Prop = props[idx]
	if pr.carrier >= 0 or pr.dead:
		return
	pr.squash = move_toward(pr.squash, 0.0, DT * 5.5)

	# Hover Core anti-gravity mid-air lock!
	if pr.kind == "hover":
		if pr.hover_locked:
			pr.v = Vector2.ZERO
			pr.spin = 0.0
			pr.angle = move_toward(pr.angle, 0.0, 0.25)
			return
		elif pr.hover_timer > 0:
			pr.hover_timer -= 1
			if pr.hover_timer <= 0:
				pr.hover_locked = true
				pr.v = Vector2.ZERO
				pr.spin = 0.0
				pr.squash = 0.75
				events.append(["hover_lock", pr.p - Vector2(0, pr.h * 0.5)])
				return

	# Fixed Bounce Pads affect props too!
	var surge_mult: float = 1.18 if is_dilate_surge() else 1.0
	for bp in bounce_pads:
		if bp.cd == 0 and absf(pr.p.x - bp.x) < 48.0 and absf(pr.p.y - bp.y) < 28.0:
			pr.v = Vector2(bp.vx * surge_mult, bp.vy * surge_mult)
			pr.foot = FREE
			pr.squash = 0.9
			bp.cd = 16
			bp.anim = 1.0
			events.append(["bounce_pad", Vector2(bp.x, bp.y)])

	var friction = 1520.0 if (pr.foot != FREE and pr.foot != WATER_SURF) else (260.0 if pr.foot == WATER_SURF else 28.0)
	if is_icy() and pr.foot != FREE:
		friction = 140.0 # Ice slide physics!
	elif pr.kind == "orb" and pr.foot != FREE:
		friction = 420.0
	pr.v.x = move_toward(pr.v.x, 0.0, friction * DT)

	var g_eff = gravity
	if is_phase_buoyant() and pr.mass < 0.50 and pr.kind != "hover":
		var pinned_up := is_pinned_by_heavy(idx)
		pr.strained = pinned_up
		if not pinned_up:
			pr.v.y = move_toward(pr.v.y, -260.0, 1450.0 * DT)
			pr.foot = FREE
		else:
			pr.v.y += g_eff * DT
	elif pr.kind == "drift" and not water_frozen() and pr.p.y > water_y + 4.0:
		if not is_pinned_by_heavy(idx):
			var target_y = water_y + 16.0
			var err = pr.p.y - target_y
			pr.v.y += (g_eff - clampf(g_eff + err * 28.0, 0.0, 5200.0)) * DT
			pr.v.y *= (1.0 - 5.5 * DT)
			pr.foot = FREE
		else:
			pr.v.y += g_eff * DT
	elif pr.kind in ["stillstone", "anvil"] and not water_frozen() and pr.p.y > water_y:
		var sink_mult := 1.25 if pr.kind == "anvil" else 0.65
		pr.v.y += g_eff * sink_mult * DT
		pr.v.y = minf(pr.v.y, 620.0 if pr.kind == "anvil" else 380.0)
	else:
		pr.v.y += g_eff * DT

	var m_wind := monsoon_wind_accel()
	if absf(m_wind) > 1.0:
		pr.v.x += m_wind * pr.wind_scale * 1.45 * DT

	if in_updraft(pr.p):
		pr.v.y -= 2300.0 * pr.wind_scale * DT
		pr.v.y = maxf(pr.v.y, -440.0)
		pr.foot = FREE
	if in_gale(pr.p):
		pr.v.x += 1200.0 * pr.wind_scale * DT
		pr.v.x = minf(pr.v.x, 680.0)

	pr.p.x += pr.v.x * DT
	var clamped = clamp_wall(pr.p, pr.w, pr.h, pr.last.y, pr.v.y, true)
	if absf(clamped.x - pr.p.x) > 0.01:
		pr.v.x *= -pr.bounce
		pr.spin *= -0.45
		if pr.kind == "orb" and absf(pr.v.x) > 120.0:
			events.append(["bounce_soft", clamped])
		elif pr.kind == "hover" and pr.hover_timer > 0:
			pr.hover_locked = true
			pr.hover_timer = 0
			pr.v = Vector2.ZERO
			events.append(["hover_lock", clamped - Vector2(0, pr.h * 0.5)])
			pr.p = clamped
			return
	pr.p = clamped
	pr.p.y += pr.v.y * DT
	ceiling_check(pr, pr.w, pr.h)
	pr.angle += pr.spin * DT
	land_prop(idx)

func land_person(i: int) -> void:
	var o: Body = people[i]
	var w := 16.0
	var ground = floor_at(o.p.x, w, o.last.y)
	var foot = FLOOR_ID
	var takeoff = o.foot
	for ci in crumbles.size():
		var cr: Crumble = crumbles[ci]
		if cr.state == 2:
			continue
		if o.p.x + w > cr.x1 and o.p.x - w < cr.x2:
			if (o.last.y <= cr.y + 18.0 or takeoff == CRUMBLE_BASE + ci) and cr.y < ground:
				ground = cr.y
				foot = CRUMBLE_BASE + ci
	if cfg.get("has_pulley", false) and not o.ignore:
		var half_pw: float = float(pulley_cfg["w"]) * 0.5 - 3.0
		for l_idx in 2:
			var h_surf = surface(l_idx, travel)
			if absf(o.p.x - centre(l_idx)) < half_pw + w * 0.75:
				if (o.last.y <= surface(l_idx, last_travel) + 1.5 or takeoff == l_idx) and h_surf <= ground:
					ground = h_surf
					foot = l_idx
	for p_idx in props.size():
		var pr: Prop = props[p_idx]
		if pr.dead or pr.carrier >= 0:
			continue
		if absf(o.p.x - pr.p.x) < pr.w + w - 2.0:
			var top_y = pr.p.y - pr.h
			if (o.last.y <= pr.last.y - pr.h + 14.0 or takeoff == PROP_BASE + p_idx) and top_y < ground:
				ground = top_y
				foot = PROP_BASE + p_idx
	if not o.ignore:
		for j in people.size():
			if j == i:
				continue
			var b: Body = people[j]
			if b.dead or not b.spawned or b.carried_by >= 0:
				continue
			if absf(o.p.x - b.p.x) < 36.0:
				var top_y = b.p.y - 66.0
				if (o.last.y <= b.last.y - 60.0 or takeoff == PERSON_BASE + j) and top_y < ground:
					ground = top_y
					foot = PERSON_BASE + j
	if (o.prev & DOWN) == 0 and o.v.y > 40.0:
		for p_idx in props.size():
			var pr: Prop = props[p_idx]
			if pr.kind != "orb" or pr.dead or pr.carrier >= 0:
				continue
			var orb_c = pr.p - Vector2(0, pr.h * 0.5)
			if (o.p - Vector2(0, 12)).distance_to(orb_c) < 52.0:
				o.p.y = minf(o.p.y, pr.p.y - pr.h)
				o.v.y = -1035.0 + minf(0.0, pr.v.y * 0.45)
				o.foot = FREE
				o.grace = 0
				o.thrown_air = true
				o.squash = 0.95
				pr.squash = 1.0
				pr.v.y = maxf(pr.v.y, 130.0)
				events.append(["bounce", orb_c])
				return

	var water_limit = water_y + (38.0 if cfg.get("env", "CALM") == "TIDE" else 0.0)
	if (o.p.y >= ground - 0.05 or (takeoff == foot and absf(o.p.y - ground) < 14.0)) and (water_frozen() or ground <= water_limit):
		if foot >= PROP_BASE and foot < PERSON_BASE:
			var pr: Prop = props[foot - PROP_BASE]
			if pr.kind == "orb" and (o.prev & DOWN) == 0:
				var o_mult: float = 1.18 if is_dilate_surge() else 1.0
				o.p.y = ground
				o.v.y = -1035.0 * o_mult + minf(0.0, pr.v.y * 0.45)
				o.foot = FREE
				o.grace = 0
				o.thrown_air = true
				o.squash = 0.95
				pr.squash = 1.0
				pr.v.y = maxf(pr.v.y, 130.0)
				events.append(["bounce", pr.p - Vector2(0, pr.h * 0.5)])
				return
		if takeoff == FREE and o.v.y > 120.0:
			events.append(["land", Vector2(o.p.x, ground)])
			o.squash = 1.0
		o.foot = foot
		o.thrown_air = false
		o.p.y = ground
		o.v.y = 0.0
	else:
		o.foot = FREE

	# Check Obsidian Spikes / Hazards
	for hz in hazards:
		if o.p.x + 12.0 > hz.x and o.p.x - 12.0 < hz.x + hz.w and o.p.y > hz.y + 4.0 and o.p.y - 54.0 < hz.y + hz.h:
			o.dead = true
			o.foot = FREE
			events.append(["spike_hit", o.p - Vector2(0, 26)])
			return

	if not water_frozen() and o.p.y >= minf(water_limit, world_h + 25.0):
		o.dead = true
		o.foot = FREE
		events.append(["water", Vector2(o.p.x, minf(water_y, world_h - 10.0))])
	elif water_frozen() and o.p.y >= world_h + 25.0:
		o.dead = true
		o.foot = FREE
		events.append(["water", Vector2(o.p.x, world_h - 10.0)])

func find_grabbable(i: int) -> Array:
	var o: Body = people[i]
	if o.dead or not o.spawned or o.carried_by >= 0 or o.carry_kind >= 0:
		return [-1, -1]
	var best_kind := -1 # 0=prop, 1=person, 2=lever
	var best_id := -1
	var best_dist := 104.0
	var is_live = (i == people.size() - 1)
	var center = o.p - Vector2(0, 34)
	for li in levers.size():
		var lv: Lever = levers[li]
		var d = Vector2(lv.x, lv.y - 32.0).distance_to(center)
		if d < 88.0 and d < best_dist:
			best_dist = d
			best_kind = 2
			best_id = li
	for p_idx in props.size():
		var pr: Prop = props[p_idx]
		if pr.dead or pr.carrier >= 0 or o.foot == PROP_BASE + p_idx:
			continue
		var d = (pr.p - Vector2(0, pr.h * 0.5)).distance_to(center)
		if d < best_dist:
			best_dist = d
			best_kind = 0
			best_id = p_idx
	for j in people.size():
		if j == i:
			continue
		var b: Body = people[j]
		if b.dead or not b.spawned or b.carried_by >= 0 or o.foot == PERSON_BASE + j:
			continue
		if b.carry_kind == 1 and b.carry_id == i:
			continue
		var d = (b.p - Vector2(0, 32)).distance_to(center)
		var bias = -18.0 if b.crouch else (0.0 if is_live else 14.0)
		var eff_d = d + bias
		if d < 102.0 and eff_d < best_dist:
			best_dist = eff_d
			best_kind = 1
			best_id = j
	return [best_kind, best_id]

func can_grab_hint(i: int) -> Array:
	return find_grabbable(i)

func grip(i: int, k: int) -> void:
	var o: Body = people[i]
	if o.carry_kind >= 0:
		var toss = (k & (LEFT | RIGHT | UP)) != 0 and not (k & DOWN)
		if o.carry_kind == 0:
			var pr: Prop = props[o.carry_id]
			pr.carrier = -1
			pr.p = clamp_wall(o.p + Vector2(52.0 * o.face, -(64.0 if toss else 14.0)), pr.w, pr.h, o.p.y, 0.0, true)
			pr.last = pr.p
			pr.v = Vector2.ZERO
			pr.hover_locked = false
			pr.hover_timer = 0
			if toss:
				var sx = (210.0 if (k & UP) else 445.0) * pr.throw_scale
				var sy = (-680.0 if (k & UP) else -455.0) * pr.throw_scale
				pr.v = Vector2(o.face * sx + o.v.x * 0.56, sy + minf(0.0, o.v.y) * 0.42)
				pr.spin = o.face * 4.2
				if pr.kind == "hover":
					pr.hover_timer = 41 # Locks mid-air after ~0.34s!
					pr.v = Vector2(o.face * sx * 0.92 + o.v.x * 0.45, (-540.0 if (k & UP) else -220.0))
			pr.foot = FREE
			events.append(["cast", pr.p])
		else:
			var b: Body = people[o.carry_id]
			b.carried_by = -1
			b.p = clamp_wall(o.p + Vector2(46.0 * o.face, -(64.0 if toss else 10.0)), 16.0, 64.0, o.p.y)
			b.last = b.p
			b.foot = FREE
			if toss:
				var g_arc = clampf(sqrt(gravity / G_BASE), 0.78, 1.0)
				if k & UP:
					b.v = Vector2(o.face * 235.0 + o.v.x * 0.55, -835.0 * g_arc + minf(0.0, o.v.y) * 0.45)
				else:
					b.v = Vector2(o.face * 560.0 + o.v.x * 0.55, -595.0 * g_arc + minf(0.0, o.v.y) * 0.45)
				b.thrown_air = true
				b.squash = 0.85
				events.append(["throw_self", b.p])
			else:
				b.v = Vector2(o.face * 65.0, -75.0)
				events.append(["cast", b.p])
		o.carry_kind = -1
		o.carry_id = -1
	else:
		var target = find_grabbable(i)
		if target[0] == 2:
			var lv: Lever = levers[target[1]]
			lv.on = not lv.on
			var lv_evt := "chrono_lever" if (lv.chrono and lv.on) else ("lever" if lv.on else "lever_off")
			events.append([lv_evt, Vector2(lv.x, lv.y - 32.0)])
		elif target[0] == 0:
			var pr: Prop = props[target[1]]
			pr.carrier = i
			pr.foot = FREE
			pr.v = Vector2.ZERO
			pr.angle = 0.0
			pr.spin = 0.0
			pr.hover_locked = false
			pr.hover_timer = 0
			o.carry_kind = 0
			o.carry_id = target[1]
			events.append(["pick", pr.p])
		elif target[0] == 1:
			var b: Body = people[target[1]]
			b.carried_by = i
			b.foot = FREE
			b.v = Vector2.ZERO
			b.crouch = false
			o.carry_kind = 1
			o.carry_id = target[1]
			events.append(["pick_self", b.p])

func apply_snap(i: int, snap_v: Vector2) -> void:
	var o: Body = people[i]
	if o.dead or not o.spawned or o.carried_by >= 0:
		return
	o.v = snap_v
	o.foot = FREE
	o.grace = 0
	o.buffer = 0
	o.thrown_air = true
	o.squash = 1.0
	o.snap_flash = 1.0
	for pr in props:
		if pr.dead or pr.carrier >= 0:
			continue
		if pr.p.distance_to(o.p) < 280.0 and pr.v.length() > 220.0:
			pr.v = -pr.v * 0.96
			pr.foot = FREE
			pr.squash = 1.0
	events.append(["snap", o.p - Vector2(0, 32), snap_v])

func move_body(i: int, k: int) -> void:
	var o: Body = people[i]
	if not o.spawned:
		if tick >= o.spawn_tick:
			o.spawned = true
			o.p = o.spawn_pos
			o.last = o.spawn_pos
			o.v = o.spawn_vel
			o.foot = FREE if absf(o.v.y) > 20.0 else FLOOR_ID
			o.squash = 0.85
			if o.spawn_tick > 0:
				events.append(["split", o.p - Vector2(0, 32)])
		else:
			return
	if o.dead:
		return
	o.jump_age = mini(999, o.jump_age + 1)
	if o.bump_cd > 0:
		o.bump_cd -= 1
	if o.skid_cd > 0:
		o.skid_cd -= 1
	o.snap_flash = move_toward(o.snap_flash, 0.0, DT * 2.6)
	if o.carried_by >= 0:
		o.prev = k
		o.squash = move_toward(o.squash, 0.0, DT * 5.2)
		return

	# Check fixed Bounce Pads
	var surge_p: float = 1.18 if is_dilate_surge() else 1.0
	for bp in bounce_pads:
		if bp.cd == 0 and absf(o.p.x - bp.x) < 46.0 and absf(o.p.y - bp.y) < 26.0 and o.v.y >= -120.0:
			o.v = Vector2(bp.vx * surge_p if absf(bp.vx) > 5.0 else o.v.x, bp.vy * surge_p)
			o.foot = FREE
			o.grace = 0
			o.thrown_air = true
			o.squash = 0.96
			bp.cd = 16
			bp.anim = 1.0
			events.append(["bounce_pad", Vector2(bp.x, bp.y)])

	var dir = int(bool(k & RIGHT)) - int(bool(k & LEFT))
	var press = k & (~o.prev)
	if dir != 0:
		if o.foot != FREE and dir * o.v.x < -170.0 and o.skid_cd == 0:
			o.skid_cd = 18
			events.append(["skid", o.p])
		o.face = dir
	if press & GRIP:
		grip(i, k)
	o.crouch = (k & DOWN) != 0 and o.foot != FREE and o.carry_kind < 0
	if o.foot != FREE:
		o.grace = 14
	else:
		o.grace = maxi(0, o.grace - 1)
	if o.ignore > 0:
		o.ignore -= 1
	if press & JUMP:
		if (k & DOWN) and (o.foot in [LIFT_L, LIFT_R] or o.foot >= PERSON_BASE):
			o.ignore = 22
			o.grace = 0
			o.foot = FREE
			o.p.y += 4.0
			o.buffer = 0
		else:
			o.buffer = 16
	if o.buffer > 0:
		o.buffer -= 1
		if o.grace > 0:
			var support = load_on(o.foot)
			var lift_boost = minf(0.0, speed if support == LIFT_L else -speed) if support in [LIFT_L, LIFT_R] else 0.0
			var base_jump = -775.0
			if o.carry_kind == 0:
				var pk = props[o.carry_id].kind
				base_jump = -610.0 if pk == "anvil" else (-650.0 if pk == "stillstone" else (-740.0 if pk == "crate" else -765.0))
			elif o.carry_kind == 1:
				base_jump = -725.0
			var super_vault = false
			if o.foot >= PERSON_BASE:
				var b: Body = people[o.foot - PERSON_BASE]
				if b.v.y < -40.0 or b.jump_age <= 28:
					super_vault = true
					# Balanced Echo Vault (-935 instead of cheesy -1195!): still clears designed vault steps (+257px) without breaking tall rooms!
					o.v.y = -935.0
					o.thrown_air = true
					b.squash = 1.0
					events.append(["resonance", o.p])
			if not super_vault:
				o.v.y = base_jump + lift_boost * 0.54
				events.append(["jump", o.p])
			o.jump_age = 0
			o.grace = 0
			o.foot = FREE
			o.buffer = 0
	if not o.thrown_air and not (k & JUMP) and o.v.y < -325.0:
		o.v.y *= 0.79
	o.prev = k

	var max_spd = 375.0 * (1.22 if is_dilate_surge() else 1.0)
	if o.crouch:
		max_spd = 95.0
	elif o.carry_kind == 0:
		var pk = props[o.carry_id].kind
		max_spd = 230.0 if pk == "anvil" else (265.0 if pk == "stillstone" else (340.0 if pk == "crate" else 368.0))
	elif o.carry_kind == 1:
		max_spd = 325.0
	var rate = (520.0 if is_icy() else 3500.0) if o.foot != FREE else (1100.0 if o.thrown_air else 1920.0)
	if dir != 0 or not o.thrown_air:
		if not (o.thrown_air and dir == signi(int(o.v.x)) and absf(o.v.x) > max_spd):
			o.v.x = move_toward(o.v.x, dir * max_spd, rate * DT)
	var mw_b := monsoon_wind_accel()
	if absf(mw_b) > 1.0 and o.foot == FREE:
		o.v.x = clampf(o.v.x + mw_b * DT, -680.0, 680.0)

	var raft_rel_scale := 1.0
	if o.foot >= PROP_BASE and o.foot < PERSON_BASE:
		var pr: Prop = props[o.foot - PROP_BASE]
		if pr.v.y < -15.0:
			# Smoothly ride a rising Buoyant Crate or Drift Raft like an anti-gravity elevator!
			o.p.y = pr.p.y - pr.h
			o.v.y = minf(o.v.y, pr.v.y)
		if pr.foot == WATER_SURF:
			if dir != 0:
				pr.v.x = move_toward(pr.v.x, dir * 290.0, 980.0 * DT)
			o.p.x += pr.v.x * DT
			if (dir > 0 and o.p.x > pr.p.x + 14.0) or (dir < 0 and o.p.x < pr.p.x - 14.0):
				raft_rel_scale = 0.0
			else:
				raft_rel_scale = 0.25

	var prev_x = o.p.x
	o.p.x += (o.v.x * raft_rel_scale) * DT
	o.p = clamp_wall(o.p, 16.0, 64.0, o.last.y, o.v.y)

	for p_idx in props.size():
		var pr: Prop = props[p_idx]
		if pr.dead or pr.carrier >= 0 or pr.hover_locked:
			continue
		if o.p.y > pr.p.y - pr.h + 2.0 and o.p.y - 62.0 < pr.p.y - 2.0:
			var sum_w = pr.w + 16.0
			var side = signf(pr.p.x - prev_x)
			if absf(pr.p.x - o.p.x) < sum_w and absf(pr.last.x - prev_x) >= sum_w - 3.0 and side != 0.0:
				if dir == int(side):
					var push_spd = 75.0 if pr.kind == "anvil" else (115.0 if pr.kind == "stillstone" else 210.0)
					var desired = clamp_wall(Vector2(o.p.x + side * sum_w, pr.p.y), pr.w, pr.h, pr.last.y, 0.0, true)
					pr.p.x = move_toward(pr.p.x, desired.x, DT * push_spd)
				o.p.x = pr.p.x - side * sum_w
				o.p = clamp_wall(o.p, 16.0, 64.0, o.last.y)

	if o.foot != FREE:
		o.walk += absf(o.p.x - prev_x) * 0.057
		var step_i := int(floor(o.walk / 2.2))
		if step_i != o.last_step_i:
			o.last_step_i = step_i
			if i == people.size() - 1 and absf(o.v.x) > 45.0:
				events.append(["step", o.p])

	o.v.y += gravity * DT
	if in_updraft(o.p):
		o.v.y -= 2260.0 * DT
		o.v.y = maxf(o.v.y, -420.0)
		if o.foot == FLOOR_ID or o.foot == FREE:
			o.foot = FREE
	if in_gale(o.p) and o.foot == FREE:
		o.v.x += 1280.0 * DT
		o.v.x = minf(o.v.x, 680.0)
		o.thrown_air = true

	o.p.y += o.v.y * DT
	ceiling_check(o, 16.0, 64.0)
	land_person(i)

	if o.dead and o.carry_kind >= 0:
		if o.carry_kind == 0:
			var pr: Prop = props[o.carry_id]
			pr.carrier = -1
			pr.v = Vector2(0, 180)
			pr.foot = FREE
		else:
			var b: Body = people[o.carry_id]
			b.carried_by = -1
			b.v = Vector2(0, 180)
			b.foot = FREE
		o.carry_kind = -1
		o.carry_id = -1
	o.squash = move_toward(o.squash, 0.0, DT * 5.2)

func check_midair_bumps() -> void:
	for i in people.size():
		var a: Body = people[i]
		if a.dead or not a.spawned or a.foot != FREE or a.carried_by >= 0 or a.bump_cd > 0:
			continue
		for j in range(i + 1, people.size()):
			var b: Body = people[j]
			if b.dead or not b.spawned or b.foot != FREE or b.carried_by >= 0 or b.bump_cd > 0:
				continue
			if absf(a.p.x - b.p.x) < 34.0 and absf(a.p.y - b.p.y) < 52.0:
				if absf(a.v.x - b.v.x) > 150.0:
					var fast = a if absf(a.v.x) >= absf(b.v.x) else b
					var slow = b if fast == a else a
					slow.v.x = fast.v.x * 0.92
					slow.v.y = minf(slow.v.y, -180.0)
					slow.thrown_air = true
					fast.v.x *= 0.35
					a.bump_cd = 28
					b.bump_cd = 28
					a.squash = 0.75
					b.squash = 0.75
					events.append(["bump", (a.p + b.p) * 0.5 - Vector2(0, 32)])

func check_divergence() -> void:
	var sample_idx = tick / 4
	for i in mini(people.size() - 1, orig_traces.size()):
		var a: Body = people[i]
		if a.diverged or a.dead or not a.spawned:
			continue
		var trace: Array = orig_traces[i]
		if sample_idx >= trace.size():
			continue
		var orig_p: Vector2 = trace[sample_idx]
		if orig_p.y > 9000.0:
			a.diverged = true
			a.diverge_tick = tick
			a.ghost_p = a.p + Vector2(0, 42)
			events.append(["diverge", a.p, a.ghost_p])
		elif a.p.distance_to(orig_p) > 52.0:
			a.diverged = true
			a.diverge_tick = tick
			a.ghost_p = orig_p
			events.append(["diverge", a.p, orig_p])

func check_objectives() -> void:
	var mode: String = cfg.get("bell_mode", "ANY")
	if mode == "ANY":
		for p_idx in props.size():
			var pr: Prop = props[p_idx]
			if not pr.dead and pr.carrier < 0 and (pr.p - Vector2(0, pr.h * 0.5)).distance_to(bell) < 62.0:
				striker = PROP_BASE + p_idx
				win = true
				break
	if not win:
		for i in people.size():
			var a: Body = people[i]
			if a.dead or not a.spawned:
				continue
			if absf(a.p.x - bell.x) < 48.0 and a.p.y <= bell.y + 92.0 and a.p.y > bell.y - 106.0:
				if mode == "RESCUE" and not a.has_lantern:
					if tick - bell_hit > 70:
						bell_hit = tick
						events.append(["need_lantern", bell, people[0].p])
				else:
					striker = i
					win = true
					break
	if win:
		events.append(["bell", bell])

func step(inputs: Array, snaps := [], pins := []) -> void:
	if win:
		return
	events.clear()
	tick += 1
	for b in people:
		b.last = b.p
	for pr in props:
		pr.last = pr.p
	update_mechanisms()
	weight()
	for idx in props.size():
		process_prop(idx)
	for i in people.size():
		if i < snaps.size() and snaps[i] != Vector2.ZERO:
			apply_snap(i, snaps[i])
		move_body(i, inputs[i])
	for pin in pins:
		if pin.has("chrono_levers"):
			for li in pin["chrono_levers"]:
				var l_idx: int = int(li)
				if l_idx >= 0 and l_idx < levers.size():
					levers[l_idx].on = true
		var pi: int = int(pin.get("pi", -1))
		var pr_i: int = int(pin.get("pri", -1))
		if pi >= 0 and pi < people.size():
			var a: Body = people[pi]
			a.p = pin["pp"]
			a.last = a.p
			a.v = Vector2.ZERO
			a.foot = FLOOR_ID
			a.spawned = true
			a.dead = false
			if pr_i >= 0 and pr_i < props.size():
				var pr: Prop = props[pr_i]
				pr.p = pin["prp"]
				pr.last = pr.p
				pr.v = Vector2.ZERO
				if pin.get("carrying", false):
					if pr.carrier >= 0 and pr.carrier != pi:
						people[pr.carrier].carry_kind = -1
						people[pr.carrier].carry_id = -1
					pr.carrier = pi
					a.carry_kind = 0
					a.carry_id = pr_i
				else:
					if pr.carrier >= 0:
						people[pr.carrier].carry_kind = -1
						people[pr.carrier].carry_id = -1
						pr.carrier = -1
					pr.foot = FLOOR_ID
	for i in people.size():
		var a: Body = people[i]
		if not a.spawned or a.dead:
			continue
		if a.carry_kind == 0:
			var pr: Prop = props[a.carry_id]
			pr.p = clamp_wall(a.p + Vector2(a.face * 3.0, -72.0), pr.w, pr.h, a.p.y, 0.0, true)
		elif a.carry_kind == 1:
			var b: Body = people[a.carry_id]
			b.p = clamp_wall(a.p + Vector2(a.face * 3.0, -70.0), 16.0, 64.0, a.p.y)
			b.v = a.v
	check_midair_bumps()
	check_divergence()
	check_objectives()

func export_persisted() -> Dictionary:
	var out := {}
	for idx in props.size():
		var pr: Prop = props[idx]
		if pr.persistent and not pr.dead:
			out[idx] = pr.p
	return out

func freeze() -> Array:
	var s = [tick, travel, last_travel, speed, left_load, right_load, bell_hit, win, striker]
	var pb = []
	for a in people:
		pb.append([a.p, a.v, a.last, a.foot, a.dead, a.spawned, a.face, a.prev, a.buffer, a.grace, a.squash, a.walk, a.last_step_i, a.ignore, a.carry_kind, a.carry_id, a.carried_by, a.crouch, a.jump_age, a.bump_cd, a.has_lantern, a.diverged, a.diverge_tick, a.ghost_p, a.thrown_air, a.snap_flash, a.skid_cd])
	var prb = []
	for pr in props:
		prb.append([pr.p, pr.v, pr.last, pr.foot, pr.dead, pr.carrier, pr.spin, pr.angle, pr.squash, pr.strained, pr.hover_timer, pr.hover_locked])
	var crb = []
	for cr in crumbles:
		crb.append([cr.state, cr.timer])
	var plb = []
	for pl in plates:
		plb.append([pl.pressed, pl.load_mass])
	var lvb = []
	for lv in levers:
		lvb.append(lv.on)
	var gtb = []
	for gt in gates:
		gtb.append(gt.open_t)
	var bpb = []
	for bp in bounce_pads:
		bpb.append([bp.cd, bp.anim])
	return [s, pb, prb, crb, plb, lvb, gtb, bpb]

func restore(frame: Array) -> void:
	var s = frame[0]
	tick = s[0]; travel = s[1]; last_travel = s[2]; speed = s[3]
	left_load = s[4]; right_load = s[5]; bell_hit = s[6]; win = s[7]; striker = s[8]
	events.clear()
	for i in people.size():
		var a: Body = people[i]
		var b = frame[1][i]
		a.p = b[0]; a.v = b[1]; a.last = b[2]; a.foot = b[3]; a.dead = b[4]; a.spawned = b[5]
		a.face = b[6]; a.prev = b[7]; a.buffer = b[8]; a.grace = b[9]; a.squash = b[10]; a.walk = b[11]
		a.last_step_i = b[12]; a.ignore = b[13]; a.carry_kind = b[14]; a.carry_id = b[15]; a.carried_by = b[16]
		a.crouch = b[17]; a.jump_age = b[18]; a.bump_cd = b[19]; a.has_lantern = b[20]
		a.diverged = b[21]; a.diverge_tick = b[22]; a.ghost_p = b[23]; a.thrown_air = b[24]
		a.snap_flash = b[25]; a.skid_cd = b[26]
	for i in props.size():
		var pr: Prop = props[i]
		var d = frame[2][i]
		pr.p = d[0]; pr.v = d[1]; pr.last = d[2]; pr.foot = d[3]; pr.dead = d[4]; pr.carrier = d[5]
		pr.spin = d[6]; pr.angle = d[7]; pr.squash = d[8]; pr.strained = d[9]
		pr.hover_timer = d[10]; pr.hover_locked = d[11]
	for i in crumbles.size():
		crumbles[i].state = frame[3][i][0]
		crumbles[i].timer = frame[3][i][1]
	for i in plates.size():
		plates[i].pressed = frame[4][i][0]
		plates[i].load_mass = frame[4][i][1]
	for i in levers.size():
		levers[i].on = frame[5][i]
	for i in gates.size():
		gates[i].open_t = frame[6][i]
	for i in bounce_pads.size():
		bounce_pads[i].cd = frame[7][i][0]
		bounce_pads[i].anim = frame[7][i][1]
