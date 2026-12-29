extends RefCounted
# 물리 시뮬레이션 전용. 화면 좌표와 실제 키 상태는 room.gd에서만 읽는다.
# 120Hz마다 step에 같은 입력과 조준 기록을 주면 잔향과 되감기도 같은 궤적을 따른다.
# 위치 p는 발밑 중심, 속도 v는 px/s다. 화면 아래가 +Y라서 위로 던질 때 v.y는 음수다.

const Campaigns = preload("res://campaigns.gd")

const DT := 1.0 / 120.0
const FREE := -2
const FLOOR_ID := -1
const LIFT_BASE := 0       # lift id = pulley_idx * 2 + side (0 or 1)
const CRUMBLE_BASE := 50
const PROP_BASE := 200
const PERSON_BASE := 600
const WATER_SURF := 900

# 기본 중력(px/s²). 값을 키우면 점프와 투척 모두 더 빨리 떨어진다.
# 던지기만 더 멀리 보내려면 중력 대신 아래 PROP_THROW_SPEED를 조정한다.
const G_BASE := 1700.0
const LEFT := 1
const RIGHT := 2
const JUMP := 4
const GRIP := 8
const DOWN := 16
# 한 틱의 입력은 1바이트다. 빈손의 GRIP과 운반 중 RELEASE를 구분해야
# 잔향이 과거와 다른 물체를 잡았을 때 던지기 입력으로 새 물체를 줍지 않는다.
const RELEASE := 32

# 던지기 조절값 (px/s). 물체별 배율은 아래 Prop._init의 throw_scale에서 조정한다.
# 상자는 1배, 모루는 0.72배다. 잔향은 16구역의 높은 발판에 닿도록 별도로 설정한다.
# 예를 들어 640 → 700으로 바꾸면 제자리에서 던지는 상자는 초당 60px 더 빠르다.
const PROP_THROW_SPEED := 640.0
# 사람(잔향)은 이 속도를 사용한다. 낮추면 16구역의 210px 높이 발판 도달 여부를 다시 확인한다.
const ECHO_THROW_SPEED := 868.0
# 달리는 속도 중 조준 방향 성분의 56%만 더한다. 0이면 제자리와 달리기 사거리가 같다.
# 예시로 오른쪽으로 300px/s로 달리며 오른쪽으로 던지면 300 × 0.56 = 168px/s가 추가된다.
# 수직 또는 달리기 반대 방향은 보너스가 없다. 달리기 효과가 너무 강하면 0.40으로 낮춘다.
const RUN_TRANSFER := 0.56
# 부유체는 이 틱 수가 지나면 공중에 멈춘다. 41 / 120 ≈ 0.34초.
const HOVER_TICKS := 41

# 점선 길이는 최대 90틱(0.75초)이다. 지형을 만나면 그 전에 종료한다.
# 간격은 1 이상의 정수다. 3이면 0.025초마다 한 점, 6이면 점 수와 계산량이 절반이다.
const PATH_TICKS := 90
const PATH_INTERVAL := 3

# 반발 조절값. 속도가 210px/s 미만이면 정지 상태에서 힘을 만들어낼 수 없다.
# 걷다가 너무 쉽게 발동되면 260으로 올린다. 더 느린 움직임도 허용하려면 180으로 낮춘다.
const SNAP_MIN_SPEED := 210.0
# 반발 순간은 항상 입력 속력의 100%를 유지한다. 두 번째부터 상승 중에만
# 추가 공기 저항을 준다. 초당 감쇠율이 1.6이면 0.25초 뒤 위쪽 속도는 중력 제외
# 2회째 약 67%, 3회째 약 45%가 남는다. 0이면 횟수 제한만 적용된다.
const REPEAT_SNAP_DRAG := 1.6
# 낙하로 다시 가속하거나 수평 달리기 속도를 위로 바꿔도 착지 전에는 세 번까지다.
# 1이면 착지 전 추가 반발이 금지된다. 0이면 첫 반발도 불가능해진다.
const MAX_AIR_SNAPS := 3

const CULL_DIST := 2600.0
const SECTORS = Campaigns.SECTORS

static func get_sector_count() -> int:
	return SECTORS.size()

static func get_sector_cfg(idx: int) -> Dictionary:
	return SECTORS[clampi(idx, 0, SECTORS.size() - 1)]

static func zone_origin(zi: int) -> Vector2:
	var c: Dictionary = SECTORS[clampi(zi, 0, SECTORS.size() - 1)]
	return c["origin"] if c.get("origin") is Vector2 else Vector2.ZERO

static func namespace_ch(zi: int, raw_ch: String) -> String:
	if raw_ch.is_empty():
		return ""
	if raw_ch.contains("+"):
		var parts := PackedStringArray()
		for p in raw_ch.split("+"):
			parts.append("%d:%s" % [zi, p])
		return "+".join(parts)
	return "%d:%s" % [zi, raw_ch]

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

class Crumble:
	var zone_id := 0
	var x1 := 0.0
	var x2 := 160.0
	var y := 600.0
	var h := 28.0
	var state := 0
	var timer := 0
	func _init(d: Dictionary, orig: Vector2, zi: int):
		zone_id = zi
		x1 = orig.x + float(d.get("x1", 0.0))
		x2 = orig.x + float(d.get("x2", float(d.get("x1", 0.0)) + 160.0))
		y = orig.y + float(d.get("y", 600.0))
		h = float(d.get("h", 28.0))

class Plate:
	var zone_id := 0
	var x := 0.0
	var y := 600.0
	var w := 110.0
	var ch := ""
	var raw_ch := "A"
	var min_mass := 0.25
	var ceiling := false
	var pressed := false
	var load_mass := 0.0
	func _init(d: Dictionary, orig: Vector2, zi: int):
		zone_id = zi
		x = orig.x + float(d.get("x", 0.0))
		y = orig.y + float(d.get("y", 600.0))
		w = float(d.get("w", 110.0))
		raw_ch = str(d.get("ch", "A"))
		ch = "%d:%s" % [zi, raw_ch]
		min_mass = float(d.get("min_mass", 0.25))
		ceiling = bool(d.get("ceiling", false))

class Lever:
	var zone_id := 0
	var x := 0.0
	var y := 600.0
	var ch := ""
	var raw_ch := "A"
	var on := false
	var chrono := false
	func _init(d: Dictionary, orig: Vector2, zi: int):
		zone_id = zi
		x = orig.x + float(d.get("x", 0.0))
		y = orig.y + float(d.get("y", 600.0))
		raw_ch = str(d.get("ch", "A"))
		ch = "%d:%s" % [zi, raw_ch]
		on = bool(d.get("on", false))
		chrono = bool(d.get("chrono", false))

class Gate:
	var zone_id := 0
	var x := 0.0
	var y := 400.0
	var w := 56.0
	var h := 220.0
	var ch := ""
	var raw_ch := "A"
	var inverted := false
	var open_t := 0.0
	var latched := false
	func _init(d: Dictionary, orig: Vector2, zi: int, is_latched := false, is_seal := false):
		zone_id = zi
		x = orig.x + float(d.get("x", 0.0))
		y = orig.y + float(d.get("y", 400.0))
		w = float(d.get("w", 56.0))
		h = float(d.get("h", 220.0))
		raw_ch = str(d.get("ch", "SEAL" if is_seal else "A"))
		ch = ("SEAL_%d" % zi) if is_seal else ("%d:" % zi + raw_ch.replace("+", "+%d:" % zi))
		inverted = bool(d.get("inverted", false))
		latched = is_latched
		open_t = 1.0 if (inverted or is_latched) else 0.0

class RelicGate:
	var zone_id := 0
	var x := 0.0
	var y := 400.0
	var w := 30.0
	var h := 180.0
	var ch := ""
	var raw_ch := ""
	var latched := false
	func _init(d: Dictionary, orig: Vector2, zi: int, is_latched := false):
		zone_id = zi
		x = orig.x + float(d.get("x", 0.0))
		y = orig.y + float(d.get("y", 400.0))
		w = float(d.get("w", 30.0))
		h = float(d.get("h", 180.0))
		raw_ch = str(d.get("ch", ""))
		ch = "" if raw_ch.is_empty() else ("%d:" % zi + raw_ch.replace("+", "+%d:" % zi))
		latched = is_latched

class BouncePad:
	var zone_id := 0
	var x := 0.0
	var y := 600.0
	var vx := 0.0
	var vy := -950.0
	var cd := 0
	var anim := 0.0
	func _init(d: Dictionary, orig: Vector2, zi: int):
		zone_id = zi
		x = orig.x + float(d.get("x", 0.0))
		y = orig.y + float(d.get("y", 600.0))
		vx = float(d.get("vx", 0.0))
		vy = float(d.get("vy", -950.0))

class Hazard:
	var zone_id := 0
	var x := 0.0
	var y := 700.0
	var w := 120.0
	var h := 30.0
	func _init(d: Dictionary, orig: Vector2, zi: int):
		zone_id = zi
		x = orig.x + float(d.get("x", 0.0))
		y = orig.y + float(d.get("y", 700.0))
		w = float(d.get("w", 120.0))
		h = float(d.get("h", 30.0))

class Pulley:
	var zone_id := 0
	var lx := 0.0
	var ly := 0.0
	var rx := 0.0
	var ry := 0.0
	var max_travel := 260.0
	var w := 216.0
	var travel := 0.0
	var last_travel := 0.0
	var speed := 0.0
	var left_load := 0.0
	var right_load := 0.0
	func _init(pc: Dictionary, orig: Vector2, zi: int):
		zone_id = zi
		lx = orig.x + float(pc.get("lx", 230.0))
		ly = orig.y + float(pc.get("ly", 445.0))
		rx = orig.x + float(pc.get("rx", 870.0))
		ry = orig.y + float(pc.get("ry", 700.0))
		max_travel = float(pc.get("travel", 260.0))
		w = float(pc.get("w", 216.0))
	func surface_y(side: int, d: float) -> float:
		return (ly + d) if side == 0 else (ry - d)
	func centre_x(side: int) -> float:
		return lx if side == 0 else rx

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

class BellObj:
	var zone_id := 0
	var pos := Vector2.ZERO
	var mode := "ANY"
	var seal_gate: Gate = null
	var broken := false
	var hit_tick := -90
	func _init(zi: int, p: Vector2, m: String, sg: Gate, is_broken := false):
		zone_id = zi
		pos = p
		mode = m
		seal_gate = sg
		broken = is_broken

# Unified global world storage
var active_zone := 0
var cfg: Dictionary
var zone_boxes: Array = []    # Array[Rect2]
var zone_ledges: Array = []   # Array[Array] per zone
var nearby_zones: Array = []  # Array[Array[int]] per zone
var nearby_ledges: Array = [] # Array[Array] concatenated nearby ledges per zone
var active_zone_mask := 0     # 64-bit bitmask covering all 22 zones around spawned bodies
var all_ledges: Array = []    # Array[[gx1, gx2, gy1, gy2, zi]]
var water_basins: Array = []  # Array[Dictionary{zi, x1, x2, y_top, y_bot, water_arr, env}]
var wind_zones: Array = []    # Array[Dictionary{zi, kind, rect, min_cycle}]
var pulleys: Array = []       # Array[Pulley]
var bells: Array = []         # Array[BellObj]
var exit_rift_global := Rect2()
var exit_rift_zone := 24
var has_exit_rift := false
# Persistent real Lantern-Bearer waiting outside Zone 21's sealed wall in the rain
var master_pos := Vector2.ZERO
var master_face := 1
var master_walk := 0.0
var master_released := false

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
var husks := []
var physical_husks := []
var orig_traces := []
var last_live_grip_intent := {}

var tick := 0
var win := false
var striker := -1
var finale_completed := false
var events := []

# 구역별 로컬 좌표를 월드 좌표로 변환한다. 채널 이름 앞에는 구역 번호를 붙여 다른 방의 A와 구분한다.
func _init(n := 1, focus_zone := 0, persisted := {}, traces := [], specs := [], latched_zones := {}, past_husks_in := []):
	active_zone = clampi(focus_zone, 0, SECTORS.size() - 1)
	cfg = SECTORS[active_zone]
	cycle = mini(2, maxi(0, n - 1))
	orig_traces = traces

	for zi in SECTORS.size():
		var sc: Dictionary = SECTORS[zi]
		var orig: Vector2 = sc["origin"]
		var sz: Vector2 = sc["size"]
		var z_latched: bool = bool(latched_zones.get(zi, false))
		zone_boxes.append(Rect2(orig, sz))

		for l in sc.get("ledges", []):
			all_ledges.append([orig.x + float(l[0]), orig.x + float(l[1]), orig.y + float(l[2]), orig.y + float(l[3]), zi])

		# Water basins (only zones whose water surface actually enters the chamber!)
		var w_arr: Array = sc.get("water", [sz.y + 200.0, sz.y + 200.0, sz.y + 200.0])
		var min_wy: float = sz.y + 200.0
		var gw_arr := []
		for wy_v in w_arr:
			var wy_f: float = float(wy_v)
			min_wy = minf(min_wy, wy_f)
			gw_arr.append(orig.y + wy_f)
		if min_wy < sz.y:
			var wx1: float = orig.x
			var wx2: float = orig.x + sz.x
			if sc.has("water_x"):
				var wx: Vector2 = sc["water_x"]
				wx1 = orig.x + wx.x
				wx2 = orig.x + wx.y
			water_basins.append({
				"zi": zi, "x1": wx1, "x2": wx2,
				"y_top": orig.y, "y_bot": orig.y + sz.y,
				"water_arr": gw_arr, "env": str(sc.get("env", "CALM")),
			})

		for zd in sc.get("zones", []):
			var rc: Rect2 = zd["rect"]
			wind_zones.append({
				"zi": zi, "kind": str(zd.get("kind", "updraft")),
				"rect": Rect2(orig + rc.position, rc.size),
				"min_cycle": int(zd.get("min_cycle", 0)),
			})

		if bool(sc.get("has_pulley", false)) and sc.has("pulley"):
			pulleys.append(Pulley.new(sc["pulley"], orig, zi))

		var p_list: Array = sc.get("props", [])
		for idx in p_list.size():
			var pd: Dictionary = p_list[idx]
			var pk: String = "%d:%d" % [zi, idx]
			var gp: Vector2 = orig + (pd["p"] as Vector2)
			if str(pd["kind"]) == "stillstone" and persisted.has(pk):
				gp = persisted[pk]
			var pr_obj := Prop.new(str(pd["kind"]), gp, zi, pk)
			pr_obj.home_p = orig + (pd["p"] as Vector2)
			props.append(pr_obj)

		for d in sc.get("crumbles", []):
			crumbles.append(Crumble.new(d, orig, zi))
		for d in sc.get("plates", []):
			plates.append(Plate.new(d, orig, zi))
		for d in sc.get("levers", []):
			levers.append(Lever.new(d, orig, zi))
		for d in sc.get("gates", []):
			# Option 3: Normal puzzle gates are NEVER magically latched open across rooms!
			gates.append(Gate.new(d, orig, zi, false, false))
		for d in sc.get("relic_gates", []):
			relic_gates.append(RelicGate.new(d, orig, zi, false))
		for d in sc.get("bounce_pads", []):
			bounce_pads.append(BouncePad.new(d, orig, zi))
		for d in sc.get("hazards", []):
			hazards.append(Hazard.new(d, orig, zi))

		if bool(sc.get("has_bell", false)):
			var sg: Gate = null
			if sc.has("seal_gate") and sc["seal_gate"] is Dictionary:
				sg = Gate.new(sc["seal_gate"], orig, zi, z_latched, true)
			bells.append(BellObj.new(zi, orig + (sc["bell"] as Vector2), str(sc.get("bell_mode", "ANY")), sg, z_latched))

		if sc.has("exit_rift"):
			var er: Rect2 = sc["exit_rift"]
			exit_rift_global = Rect2(orig + er.position, er.size)
			exit_rift_zone = zi
			has_exit_rift = true

	for zi in SECTORS.size():
		zone_ledges.append([])
	for l in all_ledges:
		zone_ledges[int(l[4])].append(l)
	for zi in SECTORS.size():
		var nz := []
		var nl := []
		var box_a: Rect2 = (zone_boxes[zi] as Rect2).grow(920.0)
		for oz in SECTORS.size():
			if box_a.intersects(zone_boxes[oz] as Rect2):
				nz.append(oz)
				for ol in zone_ledges[oz]:
					nl.append(ol)
		nearby_zones.append(nz)
		nearby_ledges.append(nl)

	# Silent storytelling husk congregations across the 3 expansive Quiet Halls (64 total!)
	var amb_specs := [
		[0, Vector2(505.0, 700.0), -1],
		[5, Vector2(1720.0, 480.0), 1],
		# Quiet Hall I (Zone 6): 18 silent husks across terraces, low crawl arch & overlook gallery
		[6, Vector2(440.0, 680.0), 1], [6, Vector2(610.0, 680.0), 1], [6, Vector2(780.0, 680.0), -1],
		[6, Vector2(960.0, 680.0), 1], [6, Vector2(1170.0, 740.0), 1], [6, Vector2(1380.0, 800.0), 1],
		[6, Vector2(1580.0, 800.0), -1], [6, Vector2(1710.0, 800.0), 1], [6, Vector2(2260.0, 800.0), -1],
		[6, Vector2(2440.0, 800.0), 1], [6, Vector2(2660.0, 740.0), 1], [6, Vector2(2880.0, 680.0), 1],
		[6, Vector2(3090.0, 680.0), -1], [6, Vector2(3260.0, 680.0), 1], [6, Vector2(3450.0, 680.0), 1],
		[6, Vector2(3620.0, 680.0), -1], [6, Vector2(3800.0, 680.0), 1], [6, Vector2(3960.0, 680.0), 1],
		[11, Vector2(250.0, 680.0), -1],
		# Quiet Hall II (Zone 12): 22 half-submerged husks lining the 3,920px flooded mirror cemetery
		[12, Vector2(3610.0, 680.0), -1], [12, Vector2(3460.0, 680.0), -1], [12, Vector2(3310.0, 680.0), 1],
		[12, Vector2(3150.0, 680.0), -1], [12, Vector2(2990.0, 680.0), -1], [12, Vector2(2840.0, 680.0), 1],
		[12, Vector2(2690.0, 680.0), -1], [12, Vector2(2520.0, 680.0), -1], [12, Vector2(2360.0, 680.0), 1],
		[12, Vector2(2200.0, 680.0), -1], [12, Vector2(1820.0, 520.0), -1], [12, Vector2(1620.0, 520.0), 1],
		[12, Vector2(1460.0, 680.0), -1], [12, Vector2(1310.0, 680.0), 1], [12, Vector2(1150.0, 680.0), -1],
		[12, Vector2(990.0, 680.0), -1], [12, Vector2(840.0, 680.0), 1], [12, Vector2(680.0, 680.0), -1],
		[12, Vector2(540.0, 680.0), -1], [12, Vector2(400.0, 680.0), 1], [12, Vector2(290.0, 680.0), -1],
		[12, Vector2(180.0, 680.0), -1],
		[18, Vector2(280.0, 680.0), -1],
		# Quiet Hall III (Zone 19): 16 hushed husks across lower & upper colossal pendulum nave
		[19, Vector2(2680.0, 900.0), -1], [19, Vector2(2460.0, 900.0), -1], [19, Vector2(2220.0, 900.0), 1],
		[19, Vector2(1980.0, 900.0), -1], [19, Vector2(1740.0, 900.0), -1], [19, Vector2(1500.0, 900.0), 1],
		[19, Vector2(1260.0, 900.0), -1], [19, Vector2(1020.0, 900.0), -1], [19, Vector2(780.0, 900.0), 1],
		[19, Vector2(540.0, 900.0), -1], [19, Vector2(360.0, 900.0), -1],
		[19, Vector2(640.0, 460.0), 1], [19, Vector2(1080.0, 460.0), 1], [19, Vector2(1520.0, 460.0), -1],
		[19, Vector2(1980.0, 460.0), 1], [19, Vector2(2460.0, 460.0), 1],
		[20, Vector2(1480.0, 860.0), -1],
		[23, Vector2(1760.0, 700.0), 1], [23, Vector2(1885.0, 700.0), 1], [23, Vector2(1980.0, 700.0), 1],
	]
	for sp_h in amb_specs:
		var z_id: int = int(sp_h[0])
		husks.append(Husk.new(zone_origin(z_id) + (sp_h[1] as Vector2), int(sp_h[2]), z_id, true, 0.0))
	for hk in past_husks_in:
		var hp: Vector2 = hk["p"]
		var h_obj := Husk.new(hp, int(hk.get("face", 1)), zone_at(hp), false, float(hk.get("t", 0.0)))
		husks.append(h_obj)
		physical_husks.append(h_obj)

	master_pos = zone_origin(24) + Vector2(1545.0, 700.0)
	master_face = 1
	master_walk = 0.0
	master_released = false

	var f_orig: Vector2 = zone_origin(active_zone)
	var default_sp: Vector2 = f_orig + (cfg["spawn"] as Vector2)
	var default_face: int = -1 if str(cfg.get("exit_dir", "right")) == "left" else 1
	if cfg.has("exit_rift"):
		default_face = 1
	for i in n:
		var st := 0
		var spos: Vector2 = default_sp
		var svel := Vector2.ZERO
		var sface: int = default_face
		var swalk := 0.0
		if i < specs.size() and specs[i] is Dictionary:
			var spd: Dictionary = specs[i]
			st = int(spd.get("tick", 0))
			spos = spd.get("pos", default_sp)
			svel = spd.get("vel", Vector2.ZERO)
			sface = int(spd.get("face", default_face))
			swalk = float(spd.get("walk", 0.0))
		var b := Body.new(spos, st, svel, sface)
		b.walk = swalk
		# Fractal-Echo narrative: player and ALL sub-echoes are lantern-less resonance waves!
		b.has_lantern = false
		people.append(b)

func refresh_cycle(n: int) -> void:
	cycle = mini(2, maxi(0, n - 1))

# ---- Spatial Zone Queries ----
func zone_at(gp: Vector2) -> int:
	# Check active zone first for fast cache hit
	if active_zone >= 0 and active_zone < zone_boxes.size():
		if (zone_boxes[active_zone] as Rect2).has_point(gp):
			return active_zone
	for zi in zone_boxes.size():
		if (zone_boxes[zi] as Rect2).has_point(gp):
			return zi
	# Fallback: nearest zone box center
	var best_zi := active_zone
	var best_d := 1e18
	for zi in zone_boxes.size():
		var c: Vector2 = (zone_boxes[zi] as Rect2).get_center()
		var d: float = gp.distance_squared_to(c)
		if d < best_d:
			best_d = d
			best_zi = zi
	return best_zi

func is_near_active(p: Vector2) -> bool:
	for a in people:
		if a.spawned and absf(p.x - a.p.x) < CULL_DIST and absf(p.y - a.p.y) < CULL_DIST:
			return true
	return false

func is_near_point(p: Vector2, ref: Vector2) -> bool:
	return absf(p.x - ref.x) < CULL_DIST and absf(p.y - ref.y) < CULL_DIST

func env_at(p: Vector2) -> String:
	return str(SECTORS[zone_at(p)].get("env", "CALM"))

func gravity_at(p: Vector2) -> float:
	var e: String = env_at(p)
	if e == "GRAVITY" and cycle >= 1:
		return G_BASE * (0.48 if cycle >= 2 else 0.56)
	if e == "DILATE" and cycle == 1:
		return G_BASE * 0.68
	return G_BASE

func water_frozen_at(zi: int) -> bool:
	return str(SECTORS[clampi(zi, 0, SECTORS.size() - 1)].get("env", "CALM")) == "FROST" and cycle >= 2

func water_y_at(zi: int) -> float:
	for wb in water_basins:
		if int(wb["zi"]) == zi:
			var arr: Array = wb["water_arr"]
			return float(arr[mini(cycle, arr.size() - 1)])
	var r: Rect2 = zone_boxes[clampi(zi, 0, zone_boxes.size() - 1)]
	return r.end.y + 400.0

func basin_at(p: Vector2) -> Dictionary:
	for wb in water_basins:
		if p.x >= float(wb["x1"]) and p.x <= float(wb["x2"]) and p.y >= float(wb["y_top"]) - 80.0 and p.y <= float(wb["y_bot"]) + 80.0:
			return wb
	return {}

func is_icy_at(p: Vector2) -> bool:
	return env_at(p) == "FROST" and cycle >= 1

func is_dilate_surge_at(p: Vector2) -> bool:
	return env_at(p) == "DILATE" and cycle >= 2

func is_phase_buoyant_at(p: Vector2) -> bool:
	return env_at(p) == "PHASE" and cycle == 1

func monsoon_wind_at(p: Vector2) -> float:
	if env_at(p) != "MONSOON":
		return 0.0
	if cycle == 1:
		return -260.0
	if cycle >= 2:
		return 340.0
	return 0.0

func has_updraft_at(p: Vector2) -> bool:
	var e: String = env_at(p)
	if e in ["WIND", "MONSOON"] and cycle >= 1:
		return true
	for wz in wind_zones:
		if str(wz["kind"]) == "updraft" and cycle >= int(wz["min_cycle"]) and (wz["rect"] as Rect2).has_point(p):
			return true
	return false

func has_gale_at(p: Vector2) -> bool:
	return env_at(p) in ["WIND", "MONSOON"] and cycle >= 2

func in_updraft(p: Vector2) -> bool:
	for wz in wind_zones:
		if str(wz["kind"]) == "updraft" and cycle >= int(wz["min_cycle"]) and (wz["rect"] as Rect2).has_point(p):
			return true
	return false

func in_gale(p: Vector2) -> bool:
	for wz in wind_zones:
		if str(wz["kind"]) == "gale" and cycle >= int(wz["min_cycle"]) and (wz["rect"] as Rect2).has_point(p):
			return true
	return false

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

func zone_bell(zi: int) -> BellObj:
	for bo in bells:
		if bo.zone_id == zi:
			return bo
	return null

func zone_plates(zi: int) -> Array:
	var out := []
	for pl in plates:
		if pl.zone_id == zi: out.append(pl)
	return out

func zone_levers(zi: int) -> Array:
	var out := []
	for lv in levers:
		if lv.zone_id == zi: out.append(lv)
	return out

func zone_gates(zi: int) -> Array:
	var out := []
	for gt in gates:
		if gt.zone_id == zi: out.append(gt)
	return out

func zone_relic_gates(zi: int) -> Array:
	var out := []
	for rg in relic_gates:
		if rg.zone_id == zi: out.append(rg)
	return out

func zone_props(zi: int) -> Array:
	var out := []
	for pr in props:
		if pr.zone_id == zi: out.append(pr)
	return out

func stillstone_anchor_idx(person_idx: int) -> int:
	if person_idx < 0 or person_idx >= people.size():
		return -1
	var o: Body = people[person_idx]
	if o.dead or not o.spawned:
		return -1
	if o.carry_kind == 0 and o.carry_id >= 0 and props[o.carry_id].kind == "stillstone":
		return o.carry_id
	if o.foot >= PROP_BASE and o.foot < PERSON_BASE:
		var p_idx: int = o.foot - PROP_BASE
		if p_idx >= 0 and p_idx < props.size() and props[p_idx].kind == "stillstone":
			return p_idx
	return -1

# 조준 거리는 힘에 영향을 주지 않는다. 미리보기와 실제 발사 모두 이 계산을 쓴다.
static func compute_snap_velocity(rewind_vel: Vector2, aim: Vector2, used := 0) -> Vector2:
	var speed := rewind_vel.length()
	if speed < SNAP_MIN_SPEED or used >= MAX_AIR_SNAPS:
		return Vector2.ZERO
	return aim.normalized() * speed

func _ledges_near(x: float, y: float) -> Array:
	var zi: int = zone_at(Vector2(x, y))
	if zi >= 0 and zi < nearby_ledges.size():
		return nearby_ledges[zi]
	return all_ledges

func _refresh_active_zone_mask() -> void:
	var mask := 0
	for a in people:
		if a.spawned and not a.dead:
			var zi: int = zone_at(a.p)
			if zi >= 0 and zi < nearby_zones.size():
				for oz in nearby_zones[zi]:
					mask |= (1 << int(oz))
	if mask == 0:
		mask = (1 << active_zone)
	active_zone_mask = mask

func floor_at(x: float, w: float, prev_y: float) -> float:
	var best := 1e9
	for l in _ledges_near(x, prev_y):
		if x + w <= float(l[0]) or x - w >= float(l[1]):
			continue
		var ly1: float = float(l[2])
		if absf(ly1 - prev_y) > 2200.0:
			continue
		if prev_y <= ly1 + 22.0 and ly1 < best:
			best = ly1
	# FROST Cycle III solid ice sheet inside basin!
	for wb in water_basins:
		if str(wb["env"]) == "FROST" and cycle >= 2:
			if x >= float(wb["x1"]) and x <= float(wb["x2"]):
				var arr: Array = wb["water_arr"]
				var wy: float = float(arr[mini(cycle, arr.size() - 1)])
				if prev_y <= wy + 22.0 and wy < best:
					best = wy
	return best

func _collide_gate(p: Vector2, w: float, h: float, gt: Gate) -> Vector2:
	if gt.open_t >= 0.72:
		return p
	var eff_h: float = gt.h * (1.0 - gt.open_t)
	var g_bot: float = gt.y + eff_h
	if p.y <= gt.y + 0.5 or p.y - h >= g_bot - 0.5:
		return p
	if p.x + w <= gt.x or p.x - w >= gt.x + gt.w:
		return p
	var gmid: float = gt.x + gt.w * 0.5
	if p.x < gmid:
		p.x = gt.x - w
	else:
		p.x = gt.x + gt.w + w
	return p

func clamp_wall(p: Vector2, w: float, h: float, prev_y: float, vy := 0.0, is_prop := false) -> Vector2:
	# NO room-boundary wall clamping! Seamless bidirectional movement across ALL 22 zones!
	for l in _ledges_near(p.x, p.y):
		var lx1: float = float(l[0])
		var lx2: float = float(l[1])
		var ly1: float = float(l[2])
		var ly2: float = float(l[3])
		if p.y <= ly1 + 0.5 or p.y - h >= ly2 - 0.5:
			continue
		if p.x + w <= lx1 or p.x - w >= lx2:
			continue
		if prev_y <= ly1 + 13.0 and vy <= 140.0:
			p.y = ly1
			continue
		var mid: float = (lx1 + lx2) * 0.5
		if p.x < mid:
			p.x = lx1 - w
		else:
			p.x = lx2 + w
	for gt in gates:
		if absf(gt.x - p.x) > 360.0 or absf(gt.y - p.y) > 480.0:
			continue
		p = _collide_gate(p, w, h, gt)
	for bo in bells:
		if bo.seal_gate != null:
			if absf(bo.seal_gate.x - p.x) < 360.0 and absf(bo.seal_gate.y - p.y) < 480.0:
				p = _collide_gate(p, w, h, bo.seal_gate)
	if not is_prop:
		for rg in relic_gates:
			if rg.latched or (not rg.ch.is_empty() and channel_active(rg.ch)):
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
	for l in _ledges_near(o.p.x, o.p.y):
		var lx1: float = float(l[0])
		var lx2: float = float(l[1])
		var ly2: float = float(l[3])
		if absf(ly2 - o.p.y) > 380.0:
			continue
		if o.p.x + w > lx1 + 2.0 and o.p.x - w < lx2 - 2.0:
			# Ignore floor slab bottoms that sit flush with the ceiling top of the zone below
			if o.last.y - h >= ly2 - 2.0 and o.p.y - h < ly2:
				o.p.y = ly2 + h
				if o.v.y < 0.0:
					o.v.y = 0.0

func load_on(id: int) -> int:
	for _j in 8:
		if id < PROP_BASE:
			return id
		if id >= PERSON_BASE:
			var pi: int = id - PERSON_BASE
			if pi < 0 or pi >= people.size():
				return FREE
			var p_obj: Body = people[pi]
			id = people[p_obj.carried_by].foot if p_obj.carried_by >= 0 else p_obj.foot
		else:
			var pr_i: int = id - PROP_BASE
			if pr_i < 0 or pr_i >= props.size():
				return FREE
			var pr: Prop = props[pr_i]
			id = people[pr.carrier].foot if pr.carrier >= 0 else pr.foot
	return FREE

func _pulley_for_lift(lift_id: int) -> Pulley:
	var pi: int = lift_id / 2
	if pi >= 0 and pi < pulleys.size():
		return pulleys[pi]
	return null

# 도르래 양쪽에 실린 하중 차이로 이동량을 갱신한다. 위에 얹힌 물체도 load_on을 통해 포함한다.
func weight() -> void:
	for pu_i in pulleys.size():
		var pu: Pulley = pulleys[pu_i]
		if active_zone_mask != 0 and (active_zone_mask & (1 << pu.zone_id)) == 0:
			continue
		pu.left_load = 0.0
		pu.right_load = 0.0
		var id_l: int = pu_i * 2
		var id_r: int = pu_i * 2 + 1
		for a in people:
			if a.dead or not a.spawned:
				continue
			var n: int = load_on(people[a.carried_by].foot if a.carried_by >= 0 else a.foot)
			if n == id_l: pu.left_load += 1.0
			elif n == id_r: pu.right_load += 1.0
		for pr in props:
			if pr.dead:
				continue
			var n: int = load_on(people[pr.carrier].foot if pr.carrier >= 0 else pr.foot)
			if n == id_l: pu.left_load += pr.mass
			elif n == id_r: pu.right_load += pr.mass
		pu.last_travel = pu.travel
		var force: float = pu.left_load - pu.right_load - 0.45
		pu.speed = clampf((pu.speed + DT * force * 2480.0) / (1.0 + DT * 5.4), -310.0, 310.0)
		pu.travel += pu.speed * DT
		if pu.travel <= 0.0 or pu.travel >= pu.max_travel:
			pu.travel = clampf(pu.travel, 0.0, pu.max_travel)
			if absf(pu.speed) > 110.0:
				events.append(["lock", Vector2(pu.centre_x(1), pu.surface_y(1, pu.travel))])
			pu.speed = 0.0

# 발판과 레버의 상태를 읽어 문을 갱신한다. 입력 채널은 channel_active에서 조합한다.
func update_mechanisms() -> void:
	for ci in crumbles.size():
		var cr: Crumble = crumbles[ci]
		if active_zone_mask != 0 and (active_zone_mask & (1 << cr.zone_id)) == 0:
			continue
		if cr.state == 0:
			for a in people:
				if not a.dead and a.spawned and a.foot == CRUMBLE_BASE + ci:
					cr.state = 1
					cr.timer = 74
					events.append(["crumble_crack", Vector2((cr.x1 + cr.x2) * 0.5, cr.y)])
					break
		elif cr.state == 1:
			cr.timer -= 1
			if cr.timer <= 0:
				cr.state = 2
				cr.timer = 360
				events.append(["crumble_break", Vector2((cr.x1 + cr.x2) * 0.5, cr.y)])
				for a in people:
					if a.foot == CRUMBLE_BASE + ci:
						a.foot = FREE
		elif cr.state == 2:
			cr.timer -= 1
			if cr.timer <= 0:
				cr.state = 0
				cr.timer = 0

	for pl in plates:
		if active_zone_mask != 0 and (active_zone_mask & (1 << pl.zone_id)) == 0:
			continue
		var m := 0.0
		for a in people:
			if a.dead or not a.spawned:
				continue
			if pl.ceiling and a.carried_by >= 0:
				continue
			var ref_a: Body = people[a.carried_by] if (a.carried_by >= 0 and a.carried_by < people.size()) else a
			var ay: float = (ref_a.p.y - 64.0) if pl.ceiling else ref_a.p.y
			if absf(ref_a.p.x - pl.x) < pl.w * 0.5 + 14.0 and absf(ay - pl.y) < 18.0:
				m += 1.0
		for pr in props:
			if pr.dead:
				continue
			if pl.ceiling and pr.carrier >= 0:
				continue
			var ref_x: float = people[pr.carrier].p.x if (pr.carrier >= 0 and pr.carrier < people.size()) else pr.p.x
			var ref_y: float = (pr.p.y - pr.h) if pl.ceiling else (people[pr.carrier].p.y if (pr.carrier >= 0 and pr.carrier < people.size()) else pr.p.y)
			if absf(ref_x - pl.x) < pl.w * 0.5 + pr.w * 0.7 and absf(ref_y - pl.y) < 18.0:
				m += pr.mass
		if not pl.ceiling and not physical_husks.is_empty():
			for hk in physical_husks:
				if absf(hk.p.x - pl.x) < pl.w * 0.5 + 14.0 and absf(hk.p.y - pl.y) < 18.0:
					m += 1.0
		pl.load_mass = m
		var now_on: bool = (m >= pl.min_mass)
		if now_on != pl.pressed:
			pl.pressed = now_on
			events.append([("phase_float" if (now_on and pl.ceiling) else ("plate_on" if now_on else "plate_off")), Vector2(pl.x, pl.y)])

	for gt in gates:
		if active_zone_mask != 0 and (active_zone_mask & (1 << gt.zone_id)) == 0:
			continue
		var want_open: bool = gt.latched or (channel_active(gt.ch) != gt.inverted)
		var prev_o: float = gt.open_t
		gt.open_t = move_toward(gt.open_t, 1.0 if want_open else 0.0, DT * 2.8)
		if prev_o < 0.05 and gt.open_t >= 0.05:
			events.append(["gate_open", Vector2(gt.x + gt.w * 0.5, gt.y + gt.h * 0.5)])
		elif prev_o > 0.95 and gt.open_t <= 0.95:
			events.append(["gate_close", Vector2(gt.x + gt.w * 0.5, gt.y + gt.h * 0.5)])
	for bo in bells:
		if bo.seal_gate != null:
			bo.seal_gate.open_t = move_toward(bo.seal_gate.open_t, 1.0 if (bo.broken or bo.seal_gate.latched) else 0.0, DT * 2.2)

	for bp in bounce_pads:
		if active_zone_mask != 0 and (active_zone_mask & (1 << bp.zone_id)) == 0:
			continue
		if bp.cd > 0: bp.cd -= 1
		bp.anim = move_toward(bp.anim, 0.0, DT * 5.0)

func is_pinned_by_heavy(prop_idx: int) -> bool:
	var target: Prop = props[prop_idx]
	for j in props.size():
		if j == prop_idx:
			continue
		var other: Prop = props[j]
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
	var ground: float = floor_at(pr.p.x, pr.w, pr.last.y)
	var foot := FLOOR_ID
	var takeoff: int = pr.foot
	for ci in crumbles.size():
		var cr: Crumble = crumbles[ci]
		if cr.state == 2: continue
		if pr.p.x + pr.w > cr.x1 and pr.p.x - pr.w < cr.x2:
			if (pr.last.y <= cr.y + 18.0 or takeoff == CRUMBLE_BASE + ci) and cr.y < ground:
				ground = cr.y; foot = CRUMBLE_BASE + ci
	for pu_i in pulleys.size():
		var pu: Pulley = pulleys[pu_i]
		var half_pw: float = pu.w * 0.5 - 3.0
		for side in 2:
			var lid: int = pu_i * 2 + side
			var h_surf: float = pu.surface_y(side, pu.travel)
			if absf(pr.p.x - pu.centre_x(side)) < half_pw + pr.w * 0.75:
				if (pr.last.y <= pu.surface_y(side, pu.last_travel) + 1.5 or takeoff == lid) and h_surf <= ground:
					ground = h_surf; foot = lid
	for j in props.size():
		if j == idx: continue
		var other: Prop = props[j]
		if other.dead or other.carrier >= 0: continue
		if absf(pr.p.x - other.p.x) < pr.w + other.w - 6.0:
			var top_y: float = other.p.y - other.h
			if (pr.last.y <= other.last.y - other.h + 4.0 or takeoff == PROP_BASE + j) and top_y < ground:
				ground = top_y; foot = PROP_BASE + j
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
			var snd: String = "anvil_drop" if pr.kind == "anvil" else ("stone" if pr.kind == "stillstone" else "thud")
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

	var wb: Dictionary = basin_at(pr.p)
	if not wb.is_empty():
		var w_env: String = str(wb["env"])
		var wy_arr: Array = wb["water_arr"]
		var wy: float = float(wy_arr[mini(cycle, wy_arr.size() - 1)])
		var frozen: bool = (w_env == "FROST" and cycle >= 2)
		if pr.persistent and not (w_env in ["TIDE", "FROST"]) and pr.p.y >= wy + 24.0:
			pr.p = pr.home_p; pr.last = pr.home_p; pr.v = Vector2.ZERO; pr.foot = FLOOR_ID
			events.append(["diverge", pr.p, pr.p])
			return
		if pr.kind == "drift" and not frozen and pr.p.y > wy + 6.0:
			var pinned: bool = is_pinned_by_heavy(idx)
			pr.strained = pinned
			if not pinned:
				var target_y: float = wy + 18.0
				if pr.p.y <= target_y + 10.0 and absf(pr.v.y) < 120.0:
					pr.p.y = lerpf(pr.p.y, target_y, 0.25)
					pr.v.y = 0.0; pr.foot = WATER_SURF
					pr.angle = move_toward(pr.angle, 0.0, 0.15); pr.spin = 0.0
			return
		if not frozen and pr.p.y >= wy + 18.0 and w_env != "TIDE" and not pr.persistent:
			pr.dead = true; pr.foot = FREE
			events.append(["water", Vector2(pr.p.x, wy)])
			return
	if not (is_phase_buoyant_at(pr.p) and pr.mass < 0.50 and pr.kind != "hover"):
		pr.strained = false

# 운반 중에는 운반자가 위치를 정한다. 놓인 물체만 중력, 바람, 수면과 충돌을 계산한다.
func process_prop(idx: int) -> void:
	var pr: Prop = props[idx]
	if pr.carrier >= 0 or pr.dead:
		return
	if not is_near_active(pr.p):
		return
	pr.squash = move_toward(pr.squash, 0.0, DT * 5.5)

	if pr.kind == "hover":
		if pr.hover_locked:
			pr.v = Vector2.ZERO; pr.spin = 0.0; pr.angle = move_toward(pr.angle, 0.0, 0.25)
			return
		elif pr.hover_timer > 0:
			pr.hover_timer -= 1
			if pr.hover_timer <= 0:
				pr.hover_locked = true; pr.v = Vector2.ZERO; pr.spin = 0.0; pr.squash = 0.75
				events.append(["hover_lock", pr.p - Vector2(0, pr.h * 0.5)])
				return

	var surge_mult: float = 1.18 if is_dilate_surge_at(pr.p) else 1.0
	for bp in bounce_pads:
		if bp.cd == 0 and absf(pr.p.x - bp.x) < 48.0 and absf(pr.p.y - bp.y) < 28.0:
			pr.v = Vector2(bp.vx * surge_mult, bp.vy * surge_mult)
			pr.foot = FREE; pr.squash = 0.9; bp.cd = 16; bp.anim = 1.0
			events.append(["bounce_pad", Vector2(bp.x, bp.y)])

	var friction: float = 1520.0 if (pr.foot != FREE and pr.foot != WATER_SURF) else (260.0 if pr.foot == WATER_SURF else 28.0)
	if is_icy_at(pr.p) and pr.foot != FREE:
		friction = 140.0
	elif pr.kind == "orb" and pr.foot != FREE:
		friction = 420.0
	pr.v.x = move_toward(pr.v.x, 0.0, friction * DT)

	var g_eff: float = gravity_at(pr.p)
	var wb: Dictionary = basin_at(pr.p)
	var in_liq := false
	var wb_y := 1e9
	if not wb.is_empty():
		var arr: Array = wb["water_arr"]
		wb_y = float(arr[mini(cycle, arr.size() - 1)])
		var frozen: bool = (str(wb["env"]) == "FROST" and cycle >= 2)
		in_liq = (not frozen) and (pr.p.y > wb_y + 4.0)

	if is_phase_buoyant_at(pr.p) and pr.mass < 0.50 and pr.kind != "hover":
		var pinned_up: bool = is_pinned_by_heavy(idx)
		pr.strained = pinned_up
		if not pinned_up:
			pr.v.y = move_toward(pr.v.y, -260.0, 1450.0 * DT)
			pr.foot = FREE
		else:
			pr.v.y += g_eff * DT
	elif pr.kind == "drift" and in_liq:
		if not is_pinned_by_heavy(idx):
			var target_y: float = wb_y + 16.0
			var err: float = pr.p.y - target_y
			pr.v.y += (g_eff - clampf(g_eff + err * 28.0, 0.0, 5200.0)) * DT
			pr.v.y *= (1.0 - 5.5 * DT)
			pr.foot = FREE
		else:
			pr.v.y += g_eff * DT
	elif pr.kind in ["stillstone", "anvil"] and in_liq:
		var sink_mult: float = 1.25 if pr.kind == "anvil" else 0.65
		pr.v.y += g_eff * sink_mult * DT
		pr.v.y = minf(pr.v.y, 620.0 if pr.kind == "anvil" else 380.0)
	else:
		pr.v.y += g_eff * DT

	var m_wind: float = monsoon_wind_at(pr.p)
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
	var clamped: Vector2 = clamp_wall(pr.p, pr.w, pr.h, pr.last.y, pr.v.y, true)
	if absf(clamped.x - pr.p.x) > 0.01:
		pr.v.x *= -pr.bounce
		pr.spin *= -0.45
		if pr.kind == "orb" and absf(pr.v.x) > 120.0:
			events.append(["bounce_soft", clamped])
		elif pr.kind == "hover" and pr.hover_timer > 0:
			pr.hover_locked = true; pr.hover_timer = 0; pr.v = Vector2.ZERO
			events.append(["hover_lock", clamped - Vector2(0, pr.h * 0.5)])
			pr.p = clamped
			return
	pr.p = clamped
	# Horizontal collision against mid-air locked Hover Core bumper (stops sliding Anvils cleanly!)
	for j in props.size():
		if j == idx: continue
		var other: Prop = props[j]
		if other.dead or other.carrier >= 0 or not other.hover_locked:
			continue
		if pr.p.y > other.p.y - other.h + 4.0 and pr.p.y - pr.h < other.p.y - 4.0:
			var sum_w: float = pr.w + other.w
			if absf(pr.p.x - other.p.x) < sum_w:
				var side: float = signf(pr.last.x - other.p.x)
				if absf(side) < 0.5:
					side = -signf(pr.v.x) if absf(pr.v.x) > 1.0 else 1.0
				pr.p.x = other.p.x + side * sum_w
				if absf(pr.v.x) > 80.0:
					events.append(["stone", pr.p - Vector2(0, pr.h * 0.5)])
				pr.v.x = 0.0
				pr.spin = 0.0
	pr.p.y += pr.v.y * DT
	ceiling_check(pr, pr.w, pr.h)
	pr.angle += pr.spin * DT
	land_prop(idx)

# 이전 발 위치와 현재 발 위치 사이의 지지면을 찾는다. 발판을 통과하는 동안에는 ignore를 확인한다.
func land_person(i: int) -> void:
	var o: Body = people[i]
	var w := 16.0
	var ground: float = floor_at(o.p.x, w, o.last.y)
	var foot := FLOOR_ID
	var takeoff: int = o.foot
	for ci in crumbles.size():
		var cr: Crumble = crumbles[ci]
		if cr.state == 2: continue
		if o.p.x + w > cr.x1 and o.p.x - w < cr.x2:
			if (o.last.y <= cr.y + 18.0 or takeoff == CRUMBLE_BASE + ci) and cr.y < ground:
				ground = cr.y; foot = CRUMBLE_BASE + ci
	if not o.ignore:
		for pu_i in pulleys.size():
			var pu: Pulley = pulleys[pu_i]
			var half_pw: float = pu.w * 0.5 - 3.0
			for side in 2:
				var lid: int = pu_i * 2 + side
				var h_surf: float = pu.surface_y(side, pu.travel)
				if absf(o.p.x - pu.centre_x(side)) < half_pw + w * 0.75:
					if (o.last.y <= pu.surface_y(side, pu.last_travel) + 1.5 or takeoff == lid) and h_surf <= ground:
						ground = h_surf; foot = lid
	for p_idx in props.size():
		var pr: Prop = props[p_idx]
		if pr.dead or pr.carrier >= 0: continue
		if absf(o.p.x - pr.p.x) < pr.w + w - 2.0:
			var top_y: float = pr.p.y - pr.h
			if (o.last.y <= pr.last.y - pr.h + 14.0 or takeoff == PROP_BASE + p_idx) and top_y < ground:
				ground = top_y; foot = PROP_BASE + p_idx
	if not o.ignore:
		for j in people.size():
			if j == i: continue
			var b: Body = people[j]
			if b.dead or not b.spawned or b.carried_by >= 0: continue
			if absf(o.p.x - b.p.x) < 36.0:
				var top_y: float = b.p.y - 66.0
				if (o.last.y <= b.last.y - 60.0 or takeoff == PERSON_BASE + j) and top_y < ground:
					ground = top_y; foot = PERSON_BASE + j
	if (o.prev & DOWN) == 0 and o.v.y > 40.0:
		for p_idx in props.size():
			var pr: Prop = props[p_idx]
			if pr.kind != "orb" or pr.dead or pr.carrier >= 0: continue
			var orb_c: Vector2 = pr.p - Vector2(0, pr.h * 0.5)
			if (o.p - Vector2(0, 12)).distance_to(orb_c) < 52.0:
				o.p.y = minf(o.p.y, pr.p.y - pr.h)
				o.v.y = -1035.0 + minf(0.0, pr.v.y * 0.45)
				o.foot = FREE; o.grace = 0; o.thrown_air = true; o.squash = 0.95
				pr.squash = 1.0; pr.v.y = maxf(pr.v.y, 130.0)
				events.append(["bounce", orb_c])
				return

	var wb: Dictionary = basin_at(o.p)
	var in_liq_basin := false
	var w_limit := 1e9
	var wb_y := 1e9
	if not wb.is_empty():
		var w_env: String = str(wb["env"])
		var arr: Array = wb["water_arr"]
		wb_y = float(arr[mini(cycle, arr.size() - 1)])
		var frozen: bool = (w_env == "FROST" and cycle >= 2)
		if not frozen:
			in_liq_basin = true
			w_limit = wb_y + (38.0 if w_env == "TIDE" else 0.0)

	if (o.p.y >= ground - 0.05 or (takeoff == foot and absf(o.p.y - ground) < 14.0)) and (not in_liq_basin or ground <= w_limit):
		if foot >= PROP_BASE and foot < PERSON_BASE:
			var pr: Prop = props[foot - PROP_BASE]
			if pr.kind == "orb" and (o.prev & DOWN) == 0:
				var o_mult: float = 1.18 if is_dilate_surge_at(o.p) else 1.0
				o.p.y = ground; o.v.y = -1035.0 * o_mult + minf(0.0, pr.v.y * 0.45)
				o.foot = FREE; o.grace = 0; o.thrown_air = true; o.squash = 0.95
				pr.squash = 1.0; pr.v.y = maxf(pr.v.y, 130.0)
				events.append(["bounce", pr.p - Vector2(0, pr.h * 0.5)])
				return
		if takeoff == FREE and o.v.y > 120.0:
			events.append(["land", Vector2(o.p.x, ground)])
			o.squash = 1.0
		o.foot = foot
		o.air_snaps = 0  # 발판에 실제로 착지할 때만 회복한다. 점프대 반동은 제외한다.
		o.thrown_air = false
		o.p.y = ground
		o.v.y = 0.0
	else:
		o.foot = FREE

	for hz in hazards:
		if o.p.x + 12.0 > hz.x and o.p.x - 12.0 < hz.x + hz.w and o.p.y > hz.y + 4.0 and o.p.y - 54.0 < hz.y + hz.h:
			o.dead = true; o.foot = FREE
			events.append(["spike_hit", o.p - Vector2(0, 26)])
			return

	if in_liq_basin and o.p.y >= w_limit:
		o.dead = true; o.foot = FREE
		events.append(["water", Vector2(o.p.x, wb_y)])
	elif o.p.y > 8200.0:
		o.dead = true; o.foot = FREE
		events.append(["water", o.p])

# 몸 중심에서 가까운 레버(2), 물체(0), 잔향(1)을 찾는다. 잔향 재생 시 원래 집었던 종류를 우선한다.
func find_grabbable(i: int, intent := {}) -> Array:
	var o: Body = people[i]
	if o.dead or not o.spawned or o.carried_by >= 0 or o.carry_kind >= 0:
		return [-1, -1]
	var want_kind: int = int(intent.get("kind", -1)) if not intent.is_empty() else -1
	var want_prop: String = str(intent.get("prop_kind", "")) if not intent.is_empty() else ""
	var best_kind := -1
	var best_id := -1
	# 거리 단위는 px다. 종류별 d 제한과 이 초기 상한을 함께 바꿔야 탐색 범위가 넓어진다.
	var best_dist := 104.0
	var is_live: bool = (i == people.size() - 1)
	var center: Vector2 = o.p - Vector2(0, 34)
	for li in levers.size():
		var lv: Lever = levers[li]
		var d: float = Vector2(lv.x, lv.y - 32.0).distance_to(center)
		var eff_l: float = d + (-46.0 if want_kind == 2 else 0.0)
		if d < 88.0 and eff_l < best_dist:
			best_dist = eff_l; best_kind = 2; best_id = li
	for p_idx in props.size():
		var pr: Prop = props[p_idx]
		if pr.dead or pr.carrier >= 0 or o.foot == PROP_BASE + p_idx:
			continue
		var d: float = (pr.p - Vector2(0, pr.h * 0.5)).distance_to(center)
		var bonus: float = -46.0 if (want_kind == 0 and (want_prop.is_empty() or pr.kind == want_prop)) else 0.0
		var eff_p: float = d + bonus
		if d < 104.0 and eff_p < best_dist:
			best_dist = eff_p; best_kind = 0; best_id = p_idx
	for j in people.size():
		if j == i: continue
		var b: Body = people[j]
		# Anti-chain depth-1 cap: cannot grab a body that is already carried OR carrying someone/something!
		if b.dead or not b.spawned or b.carried_by >= 0 or b.carry_kind >= 0 or o.foot == PERSON_BASE + j:
			continue
		var d: float = (b.p - Vector2(0, 32)).distance_to(center)
		var bias: float = -18.0 if b.crouch else (0.0 if is_live else 14.0)
		if want_kind == 1:
			bias -= 46.0
		var eff_d: float = d + bias
		if d < 102.0 and eff_d < best_dist:
			best_dist = eff_d; best_kind = 1; best_id = j
	return [best_kind, best_id]

func can_grab_hint(i: int) -> Array:
	return find_grabbable(i)

# 달리는 방향과 마우스가 반대면 보너스는 0이다. 속도 벡터를 통째로 더하면
# 위를 조준해도 옆으로 빗나가므로 방향은 유지하고 크기만 늘린다.
static func throw_velocity(aim: Vector2, base_speed: float, run_x: float) -> Vector2:
	var direction := aim.normalized()
	return direction * (base_speed + maxf(0.0, run_x * direction.x) * RUN_TRANSFER)

# 출발점은 물체의 아래쪽 중심이다. 조준선과 실제 투척 모두 같은 벽 보정을 거친다.
func release_position(o: Body, face: int, toss: bool) -> Vector2:
	if o.carry_kind == 0:
		var pr: Prop = props[o.carry_id]
		return clamp_wall(o.p + Vector2(52.0 * face, -(64.0 if toss else 14.0)), pr.w, pr.h, o.p.y, 0.0, true)
	return clamp_wall(o.p + Vector2(46.0 * face, -(64.0 if toss else 10.0)), 16.0, 64.0, o.p.y)

# 조준 중에는 실제 월드를 진행시키지 않는다. 현재의 바람과 중력으로 3틱씩 예측하고
# 첫 지형 충돌 또는 부유체 정지 직전까지만 그린다. 움직이는 물체와의 충돌은 제외한다.
func throw_path(aim: Vector2) -> PackedVector2Array:
	var o := active()
	var points := PackedVector2Array()
	if o.carry_kind < 0:
		return points
	var pr: Prop = props[o.carry_id] if o.carry_kind == 0 else null
	var w := pr.w if pr else 16.0
	var h := pr.h if pr else 64.0
	var face := o.face if is_zero_approx(aim.x) else int(signf(aim.x))
	var pos := release_position(o, face, true)
	var v := throw_velocity(aim, PROP_THROW_SPEED * pr.throw_scale if pr else ECHO_THROW_SPEED, o.v.x)
	var ticks := HOVER_TICKS if pr and pr.kind == "hover" else PATH_TICKS
	const STEP := PATH_INTERVAL * DT
	for t in range(PATH_INTERVAL, ticks, PATH_INTERVAL):
		var wind := monsoon_wind_at(pos)
		if pr:
			v.x = move_toward(v.x, 0.0, 28.0 * STEP)
			wind *= pr.wind_scale * 1.45
		v.x += wind * STEP
		var g := gravity_at(pos)
		# 실제 물리는 속도를 먼저 갱신한 뒤 이동한다. 여러 틱을 합칠 때 DT를 더해 이 순서를 맞춘다.
		var next := pos + v * STEP + Vector2.DOWN * (0.5 * g * STEP * (STEP + DT))
		v.y += g * STEP
		if next.y >= floor_at(next.x, w, pos.y) or clamp_wall(next, w, h, pos.y, v.y, pr != null) != next:
			break
		points.append(next - Vector2(0, h * 0.5))
		pos = next
	return points

# 좌클릭은 클릭 순간의 방향, 우클릭은 영벡터를 전달한다. 양쪽 모두 운반 관계를 해제한다.
func release_carry(i: int, aim: Vector2) -> void:
	var o: Body = people[i]
	if o.carry_kind < 0:
		return
	o.grip_anim = 1.0
	var toss := aim != Vector2.ZERO
	if not is_zero_approx(aim.x):
		o.face = 1 if aim.x > 0 else -1
	if o.carry_kind == 0:
		var pr: Prop = props[o.carry_id]
		pr.carrier = -1
		pr.p = release_position(o, o.face, toss)
		pr.last = pr.p
		pr.v = throw_velocity(aim, PROP_THROW_SPEED * pr.throw_scale, o.v.x)
		pr.hover_locked = false
		pr.hover_timer = HOVER_TICKS if toss and pr.kind == "hover" else 0
		pr.spin = o.face * 4.2 if toss else 0.0
		pr.foot = FREE
		events.append(["cast", pr.p])
	else:
		var b: Body = people[o.carry_id]
		b.carried_by = -1
		b.p = release_position(o, o.face, toss)
		b.last = b.p
		b.foot = FREE
		if toss:
			b.v = throw_velocity(aim, ECHO_THROW_SPEED, o.v.x)
			b.thrown_air = true
			b.squash = 0.85
			events.append(["throw_self", b.p])
		else:
			b.v = Vector2(o.face * 65.0, -75.0)
			events.append(["cast", b.p])
	o.carry_kind = -1
	o.carry_id = -1

func grip(i: int, intent := {}) -> void:
	var o: Body = people[i]
	if o.carry_kind < 0:
		var target: Array = find_grabbable(i, intent)
		if target[0] >= 0:
			o.grip_anim = 1.0
		var is_live: bool = (i == people.size() - 1)
		if target[0] == 2:
			var lv: Lever = levers[target[1]]
			lv.on = not lv.on
			if is_live:
				last_live_grip_intent = {"kind": 2}
			var lv_evt: String = "chrono_lever" if (lv.chrono and lv.on) else ("lever" if lv.on else "lever_off")
			events.append([lv_evt, Vector2(lv.x, lv.y - 32.0)])
		elif target[0] == 0:
			var pr: Prop = props[target[1]]
			pr.carrier = i; pr.foot = FREE; pr.v = Vector2.ZERO; pr.angle = 0.0; pr.spin = 0.0
			pr.hover_locked = false; pr.hover_timer = 0
			o.carry_kind = 0; o.carry_id = target[1]
			if is_live:
				last_live_grip_intent = {"kind": 0, "prop_kind": pr.kind}
			events.append(["pick", pr.p])
		elif target[0] == 1:
			var b: Body = people[target[1]]
			b.carried_by = i; b.foot = FREE; b.v = Vector2.ZERO; b.crouch = false
			o.carry_kind = 1; o.carry_id = target[1]
			if is_live:
				last_live_grip_intent = {"kind": 1}
			events.append(["pick_self", b.p])

func apply_snap(i: int, snap_v: Vector2) -> void:
	var o: Body = people[i]
	if o.dead or not o.spawned or o.carried_by >= 0:
		return
	# 발동 시점의 속력을 보존한다. 연속 사용의 저항은 move_body에서 상승 중에만 적용한다.
	if o.air_snaps >= MAX_AIR_SNAPS or snap_v == Vector2.ZERO:
		return
	o.air_snaps += 1
	o.v = snap_v; o.foot = FREE; o.grace = 0; o.buffer = 0
	o.thrown_air = true; o.squash = 1.0; o.snap_flash = 1.0
	for pr in props:
		if pr.dead or pr.carrier >= 0: continue
		if pr.p.distance_to(o.p) < 280.0 and pr.v.length() > 220.0:
			pr.v = -pr.v * 0.96; pr.foot = FREE; pr.squash = 1.0
	events.append(["snap", o.p - Vector2(0, 32), snap_v])

# 생성 대기 → 운반 탈출 → 입력 → 점프와 가속 → 충돌과 착지 순으로 한 사람을 갱신한다.
func move_body(i: int, k: int, grip_intent := {}) -> void:
	var o: Body = people[i]
	if not o.spawned:
		if tick >= o.spawn_tick:
			o.spawned = true; o.p = o.spawn_pos; o.last = o.spawn_pos; o.v = o.spawn_vel
			o.foot = FREE if absf(o.v.y) > 20.0 else FLOOR_ID
			o.squash = 0.85
			if o.spawn_tick > 0:
				events.append(["split", o.p - Vector2(0, 32)])
		else:
			return
	if o.dead:
		return
	o.jump_age = mini(999, o.jump_age + 1)
	if o.bump_cd > 0: o.bump_cd -= 1
	if o.skid_cd > 0: o.skid_cd -= 1
	o.snap_flash = move_toward(o.snap_flash, 0.0, DT * 2.6)
	o.grip_anim = move_toward(o.grip_anim, 0.0, DT * 5.5)
	o.crouch_blend = move_toward(o.crouch_blend, 1.0 if o.crouch else 0.0, DT * 10.0)
	if o.carried_by >= 0:
		var press_c: int = k & (~o.prev)
		o.prev = k
		o.squash = move_toward(o.squash, 0.0, DT * 5.2)
		if (press_c & JUMP) != 0:
			# Current willpower breaks free when an Echo blindly picks you up!
			var c: Body = people[o.carried_by]
			c.carry_kind = -1; c.carry_id = -1; o.carried_by = -1
			var pdir: float = float(int(bool(k & RIGHT)) - int(bool(k & LEFT)))
			if pdir == 0.0:
				pdir = float(o.face)
			o.p = clamp_wall(c.p + Vector2(pdir * 26.0, -76.0), 16.0, 64.0, c.p.y)
			o.last = o.p
			o.v = Vector2(pdir * 290.0, -480.0)
			o.foot = FREE; o.thrown_air = true; o.squash = 0.85
			c.v.x -= pdir * 130.0; c.squash = 0.6
			events.append(["escape_grip", o.p - Vector2(0, 24)])
		return

	var surge_p: float = 1.18 if is_dilate_surge_at(o.p) else 1.0
	for bp in bounce_pads:
		if bp.cd == 0 and absf(o.p.x - bp.x) < 46.0 and absf(o.p.y - bp.y) < 26.0 and o.v.y >= -120.0:
			o.v = Vector2(bp.vx * surge_p if absf(bp.vx) > 5.0 else o.v.x, bp.vy * surge_p)
			o.foot = FREE; o.grace = 0; o.thrown_air = true; o.squash = 0.96
			bp.cd = 16; bp.anim = 1.0
			events.append(["bounce_pad", Vector2(bp.x, bp.y)])

	var dir: int = int(bool(k & RIGHT)) - int(bool(k & LEFT))
	var press: int = k & (~o.prev)
	if dir != 0:
		if o.foot != FREE and dir * o.v.x < -170.0 and o.skid_cd == 0:
			o.skid_cd = 18
			events.append(["skid", o.p])
		o.face = dir
	if k & RELEASE:
		release_carry(i, grip_intent.get("aim", Vector2.ZERO))
	elif press & GRIP:
		grip(i, grip_intent)
	o.crouch = (k & DOWN) != 0 and o.foot != FREE and o.carry_kind < 0
	if o.foot != FREE: o.grace = 14
	else: o.grace = maxi(0, o.grace - 1)
	if o.ignore > 0: o.ignore -= 1
	if press & JUMP:
		if (k & DOWN) and ((o.foot >= LIFT_BASE and o.foot < CRUMBLE_BASE) or o.foot >= PERSON_BASE):
			o.ignore = 22; o.grace = 0; o.foot = FREE; o.p.y += 4.0; o.buffer = 0
		else:
			o.buffer = 16
	if o.buffer > 0:
		o.buffer -= 1
		if o.grace > 0:
			var support: int = load_on(o.foot)
			var lift_boost := 0.0
			if support >= LIFT_BASE and support < CRUMBLE_BASE:
				var pu: Pulley = _pulley_for_lift(support)
				if pu != null:
					lift_boost = minf(0.0, pu.speed if (support % 2 == 0) else -pu.speed)
			# 위쪽은 음수다. -775 → -820이면 빈손 점프가 높아진다. 운반 중에는 아래 값으로 덮어쓴다.
			var base_jump := -775.0
			if o.carry_kind == 0:
				var pk: String = props[o.carry_id].kind
				base_jump = -610.0 if pk == "anvil" else (-650.0 if pk == "stillstone" else (-740.0 if pk == "crate" else -765.0))
			elif o.carry_kind == 1:
				base_jump = -725.0
			var super_vault := false
			if o.foot >= PERSON_BASE:
				var b: Body = people[o.foot - PERSON_BASE]
				if b.v.y < -40.0 or b.jump_age <= 28:
					super_vault = true
					o.v.y = -935.0; o.thrown_air = true; b.squash = 1.0
					events.append(["resonance", o.p])
			if not super_vault:
				o.v.y = base_jump + lift_boost * 0.54
				events.append(["jump", o.p])
			o.jump_age = 0; o.grace = 0; o.foot = FREE; o.buffer = 0
	if not o.thrown_air and not (k & JUMP) and o.v.y < -325.0:
		o.v.y *= 0.79
	o.prev = k

	# 수평 최고 속도(px/s). 물체를 들면 종류별로 느려져 달리기 투척의 보너스도 작아진다.
	var max_spd: float = 375.0 * (1.22 if is_dilate_surge_at(o.p) else 1.0)
	if o.crouch: max_spd = 95.0
	elif o.carry_kind == 0:
		var pk: String = props[o.carry_id].kind
		max_spd = 230.0 if pk == "anvil" else (265.0 if pk == "stillstone" else (340.0 if pk == "crate" else 368.0))
	elif o.carry_kind == 1:
		max_spd = 325.0
	var rate: float = (520.0 if is_icy_at(o.p) else 3500.0) if o.foot != FREE else (1100.0 if o.thrown_air else 1920.0)
	if dir != 0 or not o.thrown_air:
		if not (o.thrown_air and dir == signi(int(o.v.x)) and absf(o.v.x) > max_spd):
			o.v.x = move_toward(o.v.x, dir * max_spd, rate * DT)
	var mw_b: float = monsoon_wind_at(o.p)
	if absf(mw_b) > 1.0 and o.foot == FREE:
		o.v.x = clampf(o.v.x + mw_b * DT, -680.0, 680.0)

	var raft_rel_scale := 1.0
	if o.foot >= PROP_BASE and o.foot < PERSON_BASE:
		var pr: Prop = props[o.foot - PROP_BASE]
		if pr.v.y < -15.0:
			o.p.y = pr.p.y - pr.h; o.v.y = minf(o.v.y, pr.v.y)
		if pr.foot == WATER_SURF:
			if dir != 0: pr.v.x = move_toward(pr.v.x, dir * 290.0, 980.0 * DT)
			o.p.x += pr.v.x * DT
			raft_rel_scale = 0.0 if ((dir > 0 and o.p.x > pr.p.x + 14.0) or (dir < 0 and o.p.x < pr.p.x - 14.0)) else 0.25

	var prev_x: float = o.p.x
	o.p.x += (o.v.x * raft_rel_scale) * DT
	o.p = clamp_wall(o.p, 16.0, 64.0, o.last.y, o.v.y)

	for p_idx in props.size():
		var pr: Prop = props[p_idx]
		if pr.dead or pr.carrier >= 0 or pr.hover_locked: continue
		if o.p.y > pr.p.y - pr.h + 2.0 and o.p.y - 62.0 < pr.p.y - 2.0:
			var sum_w: float = pr.w + 16.0
			var side: float = signf(pr.p.x - prev_x)
			if absf(pr.p.x - o.p.x) < sum_w and absf(pr.last.x - prev_x) >= sum_w - 3.0 and side != 0.0:
				if dir == int(side):
					var push_spd: float = 75.0 if pr.kind == "anvil" else (115.0 if pr.kind == "stillstone" else 210.0)
					var desired: Vector2 = clamp_wall(Vector2(o.p.x + side * sum_w, pr.p.y), pr.w, pr.h, pr.last.y, 0.0, true)
					pr.p.x = move_toward(pr.p.x, desired.x, DT * push_spd)
				o.p.x = pr.p.x - side * sum_w
				o.p = clamp_wall(o.p, 16.0, 64.0, o.last.y)

	if o.foot != FREE:
		o.walk += absf(o.p.x - prev_x) * 0.057
		var step_i: int = int(floor(o.walk / 2.2))
		if step_i != o.last_step_i:
			o.last_step_i = step_i
			if i == people.size() - 1 and absf(o.v.x) > 45.0:
				events.append(["step", o.p])

	# 실제 경과 시간에 맞춰 감쇠한다. 하강과 일반 점프에는 이 저항이 없다.
	if o.air_snaps > 1 and o.v.y < 0.0:
		o.v.y *= exp(-REPEAT_SNAP_DRAG * (o.air_snaps - 1) * DT)
	o.v.y += gravity_at(o.p) * DT
	# Holding DOWN inside an ascent chimney smoothly descends back down to the lower cavern!
	if in_updraft(o.p) and (k & DOWN) == 0:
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
			pr.carrier = -1; pr.v = Vector2(0, 180); pr.foot = FREE
		else:
			var b: Body = people[o.carry_id]
			b.carried_by = -1; b.v = Vector2(0, 180); b.foot = FREE
		o.carry_kind = -1; o.carry_id = -1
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
					var fast: Body = a if absf(a.v.x) >= absf(b.v.x) else b
					var slow: Body = b if fast == a else a
					slow.v.x = fast.v.x * 0.92; slow.v.y = minf(slow.v.y, -180.0)
					slow.thrown_air = true; fast.v.x *= 0.35
					a.bump_cd = 28; b.bump_cd = 28; a.squash = 0.75; b.squash = 0.75
					events.append(["bump", (a.p + b.p) * 0.5 - Vector2(0, 32)])

func check_divergence() -> void:
	var sample_idx: int = tick / 4
	for i in mini(people.size() - 1, orig_traces.size()):
		var a: Body = people[i]
		if a.diverged or a.dead or not a.spawned: continue
		var trace: Array = orig_traces[i]
		if sample_idx >= trace.size(): continue
		var orig_p: Vector2 = trace[sample_idx]
		if orig_p.y > 9000.0:
			a.diverged = true; a.diverge_tick = tick; a.ghost_p = a.p + Vector2(0, 42)
			events.append(["diverge", a.p, a.ghost_p])
		elif a.p.distance_to(orig_p) > 52.0:
			a.diverged = true; a.diverge_tick = tick; a.ghost_p = orig_p
			events.append(["diverge", a.p, orig_p])

func check_objectives() -> void:
	# Climax Rain Rift (Zone 21): ALL players & sub-echoes recoil — only the waiting Lantern-Bearer exits!
	if has_exit_rift:
		for i in people.size():
			var a: Body = people[i]
			if a.dead or not a.spawned or a.carried_by >= 0: continue
			if exit_rift_global.has_point(a.p):
				var bo_r: BellObj = zone_bell(exit_rift_zone)
				a.p.x = exit_rift_global.position.x - 14.0
				a.last.x = a.p.x
				a.v = Vector2(-340.0, -195.0)
				a.foot = FREE; a.thrown_air = true; a.squash = 0.90; a.snap_flash = 1.0
				if bo_r != null and tick - bo_r.hit_tick > 48:
					bo_r.hit_tick = tick
					events.append(["echo_recoil", a.p - Vector2(0, 32), master_pos])
		if not finale_completed:
			var z21_gates: Array = zone_gates(exit_rift_zone)
			if not z21_gates.is_empty():
				var gt21: Gate = z21_gates[0]
				if gt21.open_t >= 0.72:
					master_released = true
					finale_completed = true
					win = true
					striker = 0
					events.append(["finale_exit", master_pos])

	# Check all 4 Great Bell Landmarks
	for bo in bells:
		if bo.broken: continue
		var just_rung := false
		if bo.mode == "ANY":
			for p_idx in props.size():
				var pr: Prop = props[p_idx]
				if not pr.dead and pr.carrier < 0 and (pr.p - Vector2(0, pr.h * 0.5)).distance_to(bo.pos) < 62.0:
					striker = PROP_BASE + p_idx; just_rung = true; break
		if not just_rung:
			for i in people.size():
				var a: Body = people[i]
				if a.dead or not a.spawned: continue
				if absf(a.p.x - bo.pos.x) < 48.0 and a.p.y <= bo.pos.y + 92.0 and a.p.y > bo.pos.y - 106.0:
					if bo.mode == "RESCUE" and not a.has_lantern:
						if tick - bo.hit_tick > 70:
							bo.hit_tick = tick
							events.append(["need_lantern", bo.pos, people[0].p])
					else:
						striker = i; just_rung = true; break
		if just_rung:
			bo.broken = true; win = true
			events.append(["bell", bo.pos])
			if bo.seal_gate != null:
				bo.seal_gate.latched = true
				events.append(["seal_break", Vector2(bo.seal_gate.x + bo.seal_gate.w * 0.5, bo.seal_gate.y + bo.seal_gate.h * 0.5)])

# 배열의 앞쪽은 과거 잔향, 마지막은 플레이어다. 반발을 먼저 적용하고 일반 이동과 고정점 보정을 수행한다.
func step(inputs: Array, snaps := [], pins := [], grips := []) -> void:
	if finale_completed:
		return
	events.clear()
	last_live_grip_intent = {}
	tick += 1
	_refresh_active_zone_mask()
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
		var gi: Dictionary = (grips[i] as Dictionary) if (i < grips.size() and grips[i] is Dictionary) else {}
		move_body(i, inputs[i], gi)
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
			a.p = pin["pp"]; a.last = a.p; a.v = Vector2.ZERO
			a.foot = FLOOR_ID; a.spawned = true; a.dead = false
			if pr_i >= 0 and pr_i < props.size():
				var pr: Prop = props[pr_i]
				pr.p = pin["prp"]; pr.last = pr.p; pr.v = Vector2.ZERO
				if pin.get("carrying", false):
					if pr.carrier >= 0 and pr.carrier != pi:
						people[pr.carrier].carry_kind = -1; people[pr.carrier].carry_id = -1
					pr.carrier = pi; a.carry_kind = 0; a.carry_id = pr_i
				else:
					if pr.carrier >= 0:
						people[pr.carrier].carry_kind = -1; people[pr.carrier].carry_id = -1; pr.carrier = -1
					pr.foot = FLOOR_ID
	for i in people.size():
		var a: Body = people[i]
		if not a.spawned or a.dead: continue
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
	for pr in props:
		if pr.persistent and not pr.dead:
			out[pr.persist_key] = pr.p
	return out

# 되감기용 물리 상태를 값 배열로 복사한다. 필드를 추가할 때는 restore의 같은 번호도 함께 수정한다.
func freeze() -> Array:
	var s := [tick, win, striker, finale_completed, active_zone, cycle, master_released]
	var pb := []
	for a in people:
		pb.append([a.p, a.v, a.last, a.foot, a.dead, a.spawned, a.face, a.prev, a.buffer, a.grace, a.squash, a.walk, a.last_step_i, a.ignore, a.carry_kind, a.carry_id, a.carried_by, a.crouch, a.jump_age, a.bump_cd, a.has_lantern, a.diverged, a.diverge_tick, a.ghost_p, a.thrown_air, a.snap_flash, a.skid_cd, a.air_snaps])
	var prb := []
	for pr in props:
		prb.append([pr.p, pr.v, pr.last, pr.foot, pr.dead, pr.carrier, pr.spin, pr.angle, pr.squash, pr.strained, pr.hover_timer, pr.hover_locked])
	var crb := []
	for cr in crumbles:
		crb.append([cr.state, cr.timer])
	var plb := []
	for pl in plates:
		plb.append([pl.pressed, pl.load_mass])
	var lvb := []
	for lv in levers:
		lvb.append(lv.on)
	var gtb := []
	for gt in gates:
		gtb.append([gt.open_t, gt.latched])
	var bpb := []
	for bp in bounce_pads:
		bpb.append([bp.cd, bp.anim])
	var pub := []
	for pu in pulleys:
		pub.append([pu.travel, pu.last_travel, pu.speed, pu.left_load, pu.right_load])
	var bob := []
	for bo in bells:
		var sg_o: float = bo.seal_gate.open_t if bo.seal_gate != null else 0.0
		var sg_l: bool = bo.seal_gate.latched if bo.seal_gate != null else false
		bob.append([bo.broken, bo.hit_tick, sg_o, sg_l])
	return [s, pb, prb, crb, plb, lvb, gtb, bpb, pub, bob]

# 이미 생성된 객체에 저장값만 복원한다. 반발 횟수도 되돌려 같은 시점의 남은 횟수를 유지한다.
func restore(frame: Array) -> void:
	var s: Array = frame[0]
	tick = s[0]; win = s[1]; striker = s[2]; finale_completed = bool(s[3])
	active_zone = int(s[4]); cycle = int(s[5])
	if s.size() > 6:
		master_released = bool(s[6])
	cfg = SECTORS[clampi(active_zone, 0, SECTORS.size() - 1)]
	events.clear()
	for i in mini(people.size(), frame[1].size()):
		var a: Body = people[i]
		var b: Array = frame[1][i]
		a.p = b[0]; a.v = b[1]; a.last = b[2]; a.foot = b[3]; a.dead = b[4]; a.spawned = b[5]
		a.face = b[6]; a.prev = b[7]; a.buffer = b[8]; a.grace = b[9]; a.squash = b[10]; a.walk = b[11]
		a.last_step_i = b[12]; a.ignore = b[13]; a.carry_kind = b[14]; a.carry_id = b[15]; a.carried_by = b[16]
		a.crouch = b[17]; a.jump_age = b[18]; a.bump_cd = b[19]; a.has_lantern = b[20]
		a.diverged = b[21]; a.diverge_tick = b[22]; a.ghost_p = b[23]; a.thrown_air = b[24]
		a.snap_flash = b[25]; a.skid_cd = b[26]; a.air_snaps = b[27]
	for i in props.size():
		var pr: Prop = props[i]
		var d: Array = frame[2][i]
		pr.p = d[0]; pr.v = d[1]; pr.last = d[2]; pr.foot = d[3]; pr.dead = d[4]; pr.carrier = d[5]
		pr.spin = d[6]; pr.angle = d[7]; pr.squash = d[8]; pr.strained = d[9]
		pr.hover_timer = d[10]; pr.hover_locked = d[11]
	for i in crumbles.size():
		crumbles[i].state = frame[3][i][0]; crumbles[i].timer = frame[3][i][1]
	for i in plates.size():
		plates[i].pressed = frame[4][i][0]; plates[i].load_mass = frame[4][i][1]
	for i in levers.size():
		levers[i].on = frame[5][i]
	for i in gates.size():
		gates[i].open_t = frame[6][i][0]; gates[i].latched = bool(frame[6][i][1])
	for i in bounce_pads.size():
		bounce_pads[i].cd = frame[7][i][0]; bounce_pads[i].anim = frame[7][i][1]
	for i in pulleys.size():
		var pu: Pulley = pulleys[i]
		var pd: Array = frame[8][i]
		pu.travel = pd[0]; pu.last_travel = pd[1]; pu.speed = pd[2]; pu.left_load = pd[3]; pu.right_load = pd[4]
	for i in bells.size():
		var bo: BellObj = bells[i]
		var bd: Array = frame[9][i]
		bo.broken = bool(bd[0]); bo.hit_tick = int(bd[1])
		if bo.seal_gate != null:
			bo.seal_gate.open_t = float(bd[2]); bo.seal_gate.latched = bool(bd[3])
