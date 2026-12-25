extends RefCounted
# AGAIN — Disk save persistence (unlocked progression 1->6, Par stars, settings,
# custom stages) and Base64 share codes for stages & winning highlight replays.

const SAVE_PATH = "user://again_save.json"
const STAGE_PREFIX = "AGAIN-STAGE-1:"
const REPLAY_PREFIX = "AGAIN-REPLAY-1:"

static func default_custom_stage(title := "나의 성소 1") -> Dictionary:
	return {
		"name": title,
		"chapter": "공방",
		"diff": 3,
		"env": "CALM",
		"theme": 0,
		"backdrop": 0,
		"bell_mode": "ANY",
		"has_pulley": false,
		"par": 1,
		"water": [845.0, 845.0, 845.0],
		"spawn": Vector2(220, 620),
		"bell": Vector2(1320, 340),
		"ledges": [
			[-20.0, 520.0, 620.0, 960.0],
			[520.0, 1020.0, 760.0, 960.0],
			[1020.0, 1620.0, 420.0, 960.0],
		],
		"props": [
			{"kind": "crate", "p": Vector2(360, 620)},
			{"kind": "orb", "p": Vector2(760, 760)},
		],
	}

static func serialize_stage(cfg: Dictionary) -> Dictionary:
	var props_out := []
	for pr in cfg.get("props", []):
		var p: Vector2 = pr["p"]
		props_out.append({"kind": pr["kind"], "x": snappedf(p.x, 1.0), "y": snappedf(p.y, 1.0)})
	var sp: Vector2 = cfg.get("spawn", Vector2(220, 620))
	var bl: Vector2 = cfg.get("bell", Vector2(1320, 340))
	var ledges_out := []
	for l in cfg.get("ledges", []):
		ledges_out.append([float(l[0]), float(l[1]), float(l[2]), float(l[3])])
	return {
		"name": str(cfg.get("name", "커스텀 성소")),
		"env": str(cfg.get("env", "CALM")),
		"theme": int(cfg.get("theme", 0)),
		"backdrop": int(cfg.get("backdrop", 0)),
		"bell_mode": str(cfg.get("bell_mode", "ANY")),
		"has_pulley": bool(cfg.get("has_pulley", false)),
		"par": int(cfg.get("par", 1)),
		"water": cfg.get("water", [845.0, 845.0, 845.0]),
		"spawn": [snappedf(sp.x, 1.0), snappedf(sp.y, 1.0)],
		"bell": [snappedf(bl.x, 1.0), snappedf(bl.y, 1.0)],
		"ledges": ledges_out,
		"props": props_out,
	}

static func deserialize_stage(d: Dictionary) -> Dictionary:
	if not d.has("ledges") or not d.has("spawn") or not d.has("bell"):
		return {}
	var props_in := []
	for pr in d.get("props", []):
		props_in.append({"kind": str(pr.get("kind", "crate")), "p": Vector2(float(pr.get("x", 400)), float(pr.get("y", 600)))})
	var sp = d["spawn"]
	var bl = d["bell"]
	var ledges_in := []
	for l in d["ledges"]:
		if l is Array and l.size() >= 4:
			ledges_in.append([float(l[0]), float(l[1]), float(l[2]), float(l[3])])
	if ledges_in.is_empty():
		return {}
	var env := str(d.get("env", "CALM"))
	var w_default: Array = [795.0, 585.0, 465.0] if env == "TIDE" else [845.0, 845.0, 845.0]
	var w_raw = d.get("water", w_default)
	var w_out: Array = [float(w_raw[0]), float(w_raw[1]), float(w_raw[2])] if (w_raw is Array and w_raw.size() >= 3) else w_default
	return {
		"name": str(d.get("name", "커스텀 성소")).substr(0, 24),
		"chapter": "공방",
		"diff": 3,
		"env": env,
		"theme": clampi(int(d.get("theme", 0)), 0, 5),
		"backdrop": clampi(int(d.get("backdrop", 0)), 0, 3),
		"bell_mode": str(d.get("bell_mode", "ANY")),
		"has_pulley": bool(d.get("has_pulley", false)),
		"par": clampi(int(d.get("par", 1)), 0, 3),
		"water": w_out,
		"spawn": Vector2(float(sp[0]), float(sp[1])),
		"bell": Vector2(float(bl[0]), float(bl[1])),
		"ledges": ledges_in,
		"props": props_in,
	}

static func encode_stage_code(cfg: Dictionary) -> String:
	var json_str := JSON.stringify(serialize_stage(cfg))
	return STAGE_PREFIX + Marshalls.utf8_to_base64(json_str)

static func decode_stage_code(code: String) -> Dictionary:
	var s := code.strip_edges()
	if not s.begins_with(STAGE_PREFIX):
		return {}
	var raw_b64 := s.substr(STAGE_PREFIX.length())
	var json_str := Marshalls.base64_to_utf8(raw_b64)
	if json_str.is_empty():
		return {}
	var parsed = JSON.parse_string(json_str)
	if not (parsed is Dictionary):
		return {}
	return deserialize_stage(parsed)

static func encode_replay_code(stage_idx: int, win_rec: Dictionary) -> String:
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
		"stg": stage_idx,
		"end": int(win_rec.get("end_tick", 600)),
		"per": pers_out,
		"att": atts_out,
	}
	return REPLAY_PREFIX + Marshalls.utf8_to_base64(JSON.stringify(payload))

static func load_save() -> Dictionary:
	var base := {
		"unlocked": 0, # 0-indexed highest unlocked campaign stage (0..5)
		"cleared": {},
		"best_echoes": {},
		"learned": {},
		"settings": {
			"sfx_vol": 0.85,
			"bgm_vol": 0.75,
			"shake_on": true,
			"fullscreen": false,
		},
		"custom_stages": [serialize_stage(default_custom_stage("샘플 · 탄성의 성소"))],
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
	base["unlocked"] = clampi(int(parsed.get("unlocked", 0)), 0, 5)
	if parsed.get("cleared") is Dictionary:
		for k in parsed["cleared"].keys():
			base["cleared"][int(k)] = true
	if parsed.get("best_echoes") is Dictionary:
		for k in parsed["best_echoes"].keys():
			base["best_echoes"][int(k)] = int(parsed["best_echoes"][k])
	if parsed.get("learned") is Dictionary:
		base["learned"] = parsed["learned"].duplicate()
	if parsed.get("settings") is Dictionary:
		for sk in parsed["settings"].keys():
			base["settings"][sk] = parsed["settings"][sk]
	if parsed.get("custom_stages") is Array and parsed["custom_stages"].size() > 0:
		base["custom_stages"] = parsed["custom_stages"]
	return base

static func write_save(data: Dictionary) -> void:
	var out := {
		"unlocked": data.get("unlocked", 0),
		"cleared": {},
		"best_echoes": {},
		"learned": data.get("learned", {}),
		"settings": data.get("settings", {}),
		"custom_stages": data.get("custom_stages", []),
	}
	for k in data.get("cleared", {}).keys():
		out["cleared"][str(k)] = true
	for k in data.get("best_echoes", {}).keys():
		out["best_echoes"][str(k)] = int(data["best_echoes"][k])
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "\t"))
		f.close()
