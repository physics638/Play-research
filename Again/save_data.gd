extends RefCounted
# AGAIN v9.0 — Disk save persistence for the seamless continuous world
# (progress checkpoint, unlocked threshold scrubber, 1-time learned key glyphs, settings).

const SAVE_PATH := "user://again_save.json"
const MAX_SECTOR := 24

# 조준 표시 기본값(불투명도 %). 0은 숨김, 100은 가장 진한 표시다.
# 새 게임과 이전 버전의 저장 파일에 적용한다. 이미 바꾼 값은 설정의 '표시 기본값'으로 복원한다.
const AIM_DEFAULTS := {"arrow_opacity": 34, "dot_opacity": 60}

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
	base["settings"].merge(AIM_DEFAULTS)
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
			if AIM_DEFAULTS.has(sk):
				# JSON 숫자는 실수로 읽힌다. 잘못된 항목 하나가 다른 설정이나 진행도를 지우지 않도록 한다.
				if st[sk] is float or st[sk] is int:
					bst[sk] = roundi(clampf(float(st[sk]), 0.0, 100.0))
			else:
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
