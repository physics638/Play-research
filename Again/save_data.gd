extends RefCounted
# AGAIN v4.0 — Disk save persistence (dual-track campaign + tutorial progression,
# wide custom stages with all v4 interactive objects, backdrops, lighting themes,
# and Base64 share codes).

const SAVE_PATH = "user://again_save.json"
const STAGE_PREFIX = "AGAIN-STAGE-2:"
const LEGACY_STAGE_PREFIX = "AGAIN-STAGE-1:"
const REPLAY_PREFIX = "AGAIN-REPLAY-1:"

static func default_custom_stage(title := "나의 성소 1") -> Dictionary:
	return {
		"name": title,
		"chapter": "공방",
		"track": "custom",
		"diff": 3,
		"env": "CALM",
		"theme": 6,
		"backdrop": 7,
		"bell_mode": "ANY",
		"has_pulley": false,
		"par": 1,
		"size": Vector2(2400, 1000),
		"water": [940.0, 940.0, 940.0],
		"spawn": Vector2(220, 680),
		"bell": Vector2(2120, 425),
		"ledges": [
			[-20.0, 960.0, 680.0, 1060.0],
			[960.0, 1520.0, 840.0, 1060.0],
			[1520.0, 2420.0, 500.0, 1060.0],
		],
		"crumbles": [{"x1": 1080.0, "x2": 1340.0, "y": 680.0, "h": 28.0}],
		"plates": [{"x": 640.0, "y": 680.0, "w": 110.0, "ch": "A", "min_mass": 0.25}],
		"levers": [],
		"gates": [{"x": 1680.0, "y": 260.0, "w": 56.0, "h": 240.0, "ch": "A", "inverted": false}],
		"relic_gates": [],
		"bounce_pads": [{"x": 1440.0, "y": 840.0, "vx": 220.0, "vy": -960.0}],
		"hazards": [],
		"zones": [],
		"decors": [{"kind": "brazier", "x": 340.0, "y": 680.0}, {"kind": "brazier", "x": 1980.0, "y": 500.0}],
		"props": [
			{"kind": "hover", "p": Vector2(440, 680)},
			{"kind": "crate", "p": Vector2(820, 680)},
		],
	}

static func serialize_stage(cfg: Dictionary) -> Dictionary:
	var props_out := []
	for pr in cfg.get("props", []):
		var p: Vector2 = pr["p"]
		props_out.append({"kind": str(pr["kind"]), "x": snappedf(p.x, 1.0), "y": snappedf(p.y, 1.0)})
	var sp: Vector2 = cfg.get("spawn", Vector2(220, 620))
	var bl: Vector2 = cfg.get("bell", Vector2(1320, 340))
	var sz: Vector2 = cfg.get("size", Vector2(1600, 900))
	var ledges_out := []
	for l in cfg.get("ledges", []):
		ledges_out.append([float(l[0]), float(l[1]), float(l[2]), float(l[3])])
	var zones_out := []
	for z in cfg.get("zones", []):
		var rc: Rect2 = z["rect"] if z["rect"] is Rect2 else Rect2(float(z["rect"][0]), float(z["rect"][1]), float(z["rect"][2]), float(z["rect"][3]))
		zones_out.append({"kind": str(z.get("kind", "updraft")), "rect": [rc.position.x, rc.position.y, rc.size.x, rc.size.y], "min_cycle": int(z.get("min_cycle", 0))})
	return {
		"name": str(cfg.get("name", "커스텀 성소")).substr(0, 24),
		"env": str(cfg.get("env", "CALM")),
		"theme": int(cfg.get("theme", 0)),
		"backdrop": int(cfg.get("backdrop", 0)),
		"bell_mode": str(cfg.get("bell_mode", "ANY")),
		"has_pulley": bool(cfg.get("has_pulley", false)),
		"pulley": cfg.get("pulley", {}),
		"par": int(cfg.get("par", 1)),
		"size": [snappedf(sz.x, 1.0), snappedf(sz.y, 1.0)],
		"water": cfg.get("water", [940.0, 940.0, 940.0]),
		"spawn": [snappedf(sp.x, 1.0), snappedf(sp.y, 1.0)],
		"bell": [snappedf(bl.x, 1.0), snappedf(bl.y, 1.0)],
		"ledges": ledges_out,
		"props": props_out,
		"crumbles": cfg.get("crumbles", []).duplicate(true),
		"plates": cfg.get("plates", []).duplicate(true),
		"levers": cfg.get("levers", []).duplicate(true),
		"gates": cfg.get("gates", []).duplicate(true),
		"relic_gates": cfg.get("relic_gates", []).duplicate(true),
		"bounce_pads": cfg.get("bounce_pads", []).duplicate(true),
		"hazards": cfg.get("hazards", []).duplicate(true),
		"zones": zones_out,
		"decors": cfg.get("decors", []).duplicate(true),
	}

static func deserialize_stage(d: Dictionary) -> Dictionary:
	if not d.has("ledges") or not d.has("spawn") or not d.has("bell"):
		return {}
	var props_in := []
	for pr in d.get("props", []):
		props_in.append({"kind": str(pr.get("kind", "crate")), "p": Vector2(float(pr.get("x", 400)), float(pr.get("y", 600)))})
	var sp = d["spawn"]
	var bl = d["bell"]
	var sz_raw = d.get("size", [1600.0, 900.0])
	var sz := Vector2(clampf(float(sz_raw[0]), 1600.0, 4400.0), clampf(float(sz_raw[1]), 900.0, 1800.0)) if (sz_raw is Array and sz_raw.size() >= 2) else Vector2(1600, 900)
	var ledges_in := []
	for l in d["ledges"]:
		if l is Array and l.size() >= 4:
			ledges_in.append([float(l[0]), float(l[1]), float(l[2]), float(l[3])])
	if ledges_in.is_empty():
		return {}
	var env := str(d.get("env", "CALM"))
	var w_default: Array = [sz.y - 100.0, sz.y - 310.0, sz.y - 450.0] if env == "TIDE" else [sz.y + 40.0, sz.y + 40.0, sz.y + 40.0]
	var w_raw = d.get("water", w_default)
	var w_out: Array = [float(w_raw[0]), float(w_raw[1]), float(w_raw[2])] if (w_raw is Array and w_raw.size() >= 3) else w_default
	var zones_in := []
	for z in d.get("zones", []):
		var r = z.get("rect", [400, 300, 260, 400])
		zones_in.append({"kind": str(z.get("kind", "updraft")), "rect": Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])), "min_cycle": int(z.get("min_cycle", 0))})
	return {
		"name": str(d.get("name", "커스텀 성소")).substr(0, 24),
		"chapter": "공방",
		"track": "custom",
		"diff": 3,
		"env": env,
		"theme": clampi(int(d.get("theme", 0)), 0, 9),
		"backdrop": clampi(int(d.get("backdrop", 0)), 0, 7),
		"bell_mode": str(d.get("bell_mode", "ANY")),
		"has_pulley": bool(d.get("has_pulley", false)),
		"pulley": d.get("pulley", {}),
		"par": clampi(int(d.get("par", 1)), 0, 3),
		"size": sz,
		"water": w_out,
		"spawn": Vector2(float(sp[0]), float(sp[1])),
		"bell": Vector2(float(bl[0]), float(bl[1])),
		"ledges": ledges_in,
		"props": props_in,
		"crumbles": d.get("crumbles", []).duplicate(true),
		"plates": d.get("plates", []).duplicate(true),
		"levers": d.get("levers", []).duplicate(true),
		"gates": d.get("gates", []).duplicate(true),
		"relic_gates": d.get("relic_gates", []).duplicate(true),
		"bounce_pads": d.get("bounce_pads", []).duplicate(true),
		"hazards": d.get("hazards", []).duplicate(true),
		"zones": zones_in,
		"decors": d.get("decors", []).duplicate(true),
	}

static func encode_stage_code(cfg: Dictionary) -> String:
	var json_str := JSON.stringify(serialize_stage(cfg))
	return STAGE_PREFIX + Marshalls.utf8_to_base64(json_str)

static func decode_stage_code(code: String) -> Dictionary:
	var s := code.strip_edges()
	var raw_b64 := ""
	if s.begins_with(STAGE_PREFIX):
		raw_b64 = s.substr(STAGE_PREFIX.length())
	elif s.begins_with(LEGACY_STAGE_PREFIX):
		raw_b64 = s.substr(LEGACY_STAGE_PREFIX.length())
	else:
		return {}
	var json_str := Marshalls.base64_to_utf8(raw_b64)
	if json_str.is_empty():
		return {}
	var parsed = JSON.parse_string(json_str)
	if not (parsed is Dictionary):
		return {}
	return deserialize_stage(parsed)

static func encode_replay_code(stage_idx: int, win_rec: Dictionary, track := "campaign") -> String:
	if win_rec.is_empty():
		return ""
	var atts_out := []
	for att in win_rec.get("attempts", []):
		var snaps_out := {}
		for k in att["snaps"].keys():
			var v: Vector2 = att["snaps"][k]
			snaps_out[str(k)] = [snappedf(v.x, 0.1), snappedf(v.y, 0.1)]
		var sp: Dictionary = att["spec"]
		var sp_p: Vector2 = sp.get("pos", Vector2.ZERO)
		atts_out.append({
			"in": Marshalls.raw_to_base64(att["inputs"]),
			"sn": snaps_out,
			"st": int(sp.get("tick", 0)),
			"sx": snappedf(sp_p.x, 0.1),
			"sy": snappedf(sp_p.y, 0.1),
		})
	var pers_out := {}
	for k in win_rec.get("persisted", {}).keys():
		var pv: Vector2 = win_rec["persisted"][k]
		pers_out[str(k)] = [snappedf(pv.x, 0.1), snappedf(pv.y, 0.1)]
	var payload := {
		"trk": track,
		"stg": stage_idx,
		"end": int(win_rec.get("end_tick", 600)),
		"per": pers_out,
		"att": atts_out,
	}
	return REPLAY_PREFIX + Marshalls.utf8_to_base64(JSON.stringify(payload))

static func load_save() -> Dictionary:
	var base := {
		"unlocked_main": 0,
		"cleared_main": {},
		"best_main": {},
		"unlocked_tut": 0,
		"cleared_tut": {},
		"best_tut": {},
		"learned": {},
		"settings": {
			"sfx_vol": 0.85,
			"bgm_vol": 0.75,
			"shake_on": true,
			"fullscreen": false,
		},
		"custom_stages": [serialize_stage(default_custom_stage("샘플 · 넓은 서고"))],
	}
	if not FileAccess.file_exists(SAVE_PATH):
		return base
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return base
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return base
	# Backward-compatibility with v3 save files (legacy keys migrate to Tutorial track!)
	if parsed.has("unlocked_tut"):
		base["unlocked_tut"] = clampi(int(parsed.get("unlocked_tut", 0)), 0, 5)
	elif parsed.has("unlocked"):
		base["unlocked_tut"] = clampi(int(parsed.get("unlocked", 0)), 0, 5)
	if parsed.get("cleared_tut") is Dictionary:
		for k in parsed["cleared_tut"].keys():
			base["cleared_tut"][int(k)] = true
	elif parsed.get("cleared") is Dictionary:
		for k in parsed["cleared"].keys():
			base["cleared_tut"][int(k)] = true
	if parsed.get("best_tut") is Dictionary:
		for k in parsed["best_tut"].keys():
			base["best_tut"][int(k)] = int(parsed["best_tut"][k])
	elif parsed.get("best_echoes") is Dictionary:
		for k in parsed["best_echoes"].keys():
			base["best_tut"][int(k)] = int(parsed["best_echoes"][k])

	base["unlocked_main"] = clampi(int(parsed.get("unlocked_main", 0)), 0, 23)
	if parsed.get("cleared_main") is Dictionary:
		for k in parsed["cleared_main"].keys():
			base["cleared_main"][int(k)] = true
	if parsed.get("best_main") is Dictionary:
		for k in parsed["best_main"].keys():
			base["best_main"][int(k)] = int(parsed["best_main"][k])
	if parsed.get("learned") is Dictionary:
		base["learned"] = parsed["learned"].duplicate()
	if parsed.get("settings") is Dictionary:
		for sk in parsed["settings"].keys():
			base["settings"][sk] = parsed["settings"][sk]
	if parsed.get("custom_stages") is Array and parsed["custom_stages"].size() > 0:
		base["custom_stages"] = parsed["custom_stages"]
	return base

static func write_save(data: Dictionary) -> void:
	var cleared_m := {}
	for k in data.get("cleared_main", {}).keys():
		cleared_m[str(k)] = true
	var best_m := {}
	for k in data.get("best_main", {}).keys():
		best_m[str(k)] = int(data["best_main"][k])
	var cleared_t := {}
	for k in data.get("cleared_tut", {}).keys():
		cleared_t[str(k)] = true
	var best_t := {}
	for k in data.get("best_tut", {}).keys():
		best_t[str(k)] = int(data["best_tut"][k])
	var out := {
		"unlocked_main": int(data.get("unlocked_main", 0)),
		"cleared_main": cleared_m,
		"best_main": best_m,
		"unlocked_tut": int(data.get("unlocked_tut", 0)),
		"cleared_tut": cleared_t,
		"best_tut": best_t,
		"learned": data.get("learned", {}),
		"settings": data.get("settings", {}),
		"custom_stages": data.get("custom_stages", []),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "\t"))
		f.close()
