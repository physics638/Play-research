extends RefCounted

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
