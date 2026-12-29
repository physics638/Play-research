extends RefCounted
# AGAIN v9.0 — Disk save persistence for the seamless continuous world
# (progress checkpoint, unlocked threshold scrubber, 1-time learned key glyphs, settings).

const SAVE_PATH := "user://again_save.json"
const MAX_SECTOR := 24

static func load_save() -> Dictionary:
	var base := {
		"current_sector": 0,
		"unlocked_sector": 0,
		"learned": {},
		"settings": {
			"sfx_vol": 0.95,
			"bgm_vol": 0.90,
			"shake_on": true,
			# 이전 저장 파일에 이 항목이 없으면 좌클릭으로 시작한다. false는 E 키다.
			"mouse_pickup": true,
			"snap_input": "both",
			"fullscreen": false,
		},
	}
	if not FileAccess.file_exists(SAVE_PATH):
		return base
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return base
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return base
	var d: Dictionary = parsed

	if d.has("unlocked_sector"):
		base["unlocked_sector"] = clampi(int(d.get("unlocked_sector", 0)), 0, MAX_SECTOR)
		base["current_sector"] = clampi(int(d.get("current_sector", 0)), 0, int(base["unlocked_sector"]))
	elif d.has("unlocked_main"):
		var mig: int = clampi(int(round(float(d.get("unlocked_main", 0)) * float(MAX_SECTOR) / 23.0)), 0, MAX_SECTOR)
		base["unlocked_sector"] = mig
		base["current_sector"] = mig

	if d.get("learned") is Dictionary:
		var lrn: Dictionary = d["learned"]
		base["learned"] = lrn.duplicate()
	if d.get("settings") is Dictionary:
		var st: Dictionary = d["settings"]
		var bst: Dictionary = base["settings"]
		for sk in st.keys():
			# v4.2에서 숨김(0%)을 저장했어도 새 고정 표시와 다른 설정에 영향을 주지 않는다.
			if sk not in ["arrow_opacity", "dot_opacity"]:
				bst[sk] = st[sk]
	return base

# 진행도와 환경 설정만 디스크에 남긴다. 매 틱의 되감기 기록은 현재 플레이에만 사용한다.
static func write_save(data: Dictionary) -> void:
	var unl: int = clampi(int(data.get("unlocked_sector", 0)), 0, MAX_SECTOR)
	var cur: int = clampi(int(data.get("current_sector", 0)), 0, unl)
	var out := {
		"current_sector": cur,
		"unlocked_sector": unl,
		"learned": data.get("learned", {}),
		"settings": data.get("settings", {}),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "\t"))
		f.close()
