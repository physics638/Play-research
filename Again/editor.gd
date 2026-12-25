extends RefCounted
# AGAIN v4.0 — Full-Featured Wide-World Stage Workshop ("성소 공방").
# Supports: Undo/Redo (Ctrl+Z/Y), Camera Pan/Zoom (WASD/Wheel/Middle-drag/Minimap),
# Select/Move/Duplicate/Delete, Map Width/Height expansion (up to 4000x1350),
# 8 independent Backdrops x 10 Lighting Themes, Water Level, 3-Tab Tool Dock,
# Live Property Inspector, Multi-Slot (up to 16), Share Codes (AGAIN-STAGE-2), & Playtest.

const SaveData = preload("res://save_data.gd")

const CATS = [
	{
		"name": "편집·지형",
		"tools": [
			{"id": "select", "label": "선택·이동"},
			{"id": "ledge", "label": "석조 지형"},
			{"id": "crumble", "label": "풍화 발판"},
			{"id": "hazard", "label": "침식 가시"},
			{"id": "bounce_pad", "label": "탄성 발판"},
			{"id": "zone", "label": "기류 구역"},
			{"id": "erase", "label": "지우기"},
		],
	},
	{
		"name": "유물·목표",
		"tools": [
			{"id": "spawn", "label": "시작점"},
			{"id": "bell", "label": "목표 종"},
			{"id": "crate", "label": "나무 상자"},
			{"id": "stillstone", "label": "기억석"},
			{"id": "orb", "label": "반발구"},
			{"id": "drift", "label": "부표 코어"},
			{"id": "hover", "label": "부유 핵"},
			{"id": "anvil", "label": "철추"},
		],
	},
	{
		"name": "회로·장식",
		"tools": [
			{"id": "plate", "label": "압력 발판"},
			{"id": "lever", "label": "청동 레버"},
			{"id": "gate", "label": "석조 관문"},
			{"id": "relic_gate", "label": "위상 창살"},
			{"id": "decor_brazier", "label": "화로(광원)"},
			{"id": "decor_pillar", "label": "기둥·석상"},
			{"id": "decor_banner", "label": "깃발·사슬"},
			{"id": "decor_gear", "label": "태엽 장식"},
		],
	},
]

const BACKDROP_NAMES = ["지하성당", "태엽 수갱", "황혼 협곡", "월식 성소", "침수 대성당", "재의 용광로", "부서진 천문대", "잊혀진 서고"]
const THEME_NAMES = ["심연 침묵", "청동 태엽", "황혼 적석", "흑요석 제단", "발광 수문", "개기 월식", "따뜻한 서고", "별빛 천문", "용광로 불씨", "해저 성당"]
const ENV_MODES = ["CALM", "TIDE", "WIND", "GRAVITY", "FROST", "DILATE", "MONSOON", "PHASE"]
const ENV_NAMES = {"CALM": "정적", "TIDE": "수위 상승", "WIND": "바람 기류", "GRAVITY": "저중력 월식", "FROST": "빙결 결빙", "DILATE": "점성·가속", "MONSOON": "계절풍", "PHASE": "위상 부양"}
const BELL_MODES = ["ANY", "PERSON", "RESCUE"]
const BELL_NAMES = {"ANY": "일반 종", "PERSON": "사람만", "RESCUE": "첫 나 구출"}
const CHANNELS = ["A", "B", "C"]
const DECOR_KINDS = ["brazier", "pillar", "statue", "banner", "chain", "gear"]
const DECOR_KO = {"brazier": "화로", "pillar": "기둥", "statue": "석상", "banner": "깃발", "chain": "쇠사슬", "gear": "태엽"}

const INSPECTOR_W = 264.0
const TOP_BAR_H = 58.0
const BOT_BAR_H = 74.0

var game
var slots := []
var slot_idx := 0
var cfg: Dictionary

var cat_idx := 0
var tool_id := "ledge"
var show_grid := true
var show_inspector := true

# Camera Pan & Zoom in Editor Canvas
var cam_pos := Vector2(0, 0)
var zoom := 0.85
var panning := false
var pan_anchor_mouse := Vector2.ZERO
var pan_anchor_cam := Vector2.ZERO

# Undo / Redo Snapshot History
var undo_stack := []
var redo_stack := []

# Drag / Selection State
var dragging_rect := false
var drag_start_w := Vector2.ZERO
var drag_cur_w := Vector2.ZERO
var dragging_move := false
var move_offset := Vector2.ZERO
var selected := {} # {"kind": "ledge"|"prop"|"plate"|"lever"|"gate"|"relic_gate"|"crumble"|"bounce_pad"|"hazard"|"zone"|"decor"|"spawn"|"bell", "idx": int}

var hover_vp := Vector2(640, 450)
var hover_world := Vector2(640, 450)
var confirm_clear := false
var confirm_del_slot := false

var top_buttons := []
var cat_buttons := []
var tool_buttons := []
var insp_buttons := []
var minimap_rect := Rect2(20, 704, 210, 108)

func _init(g) -> void:
	game = g

func load_from_save(raw_list: Array) -> void:
	slots.clear()
	for item in raw_list:
		if item is Dictionary:
			var d := SaveData.deserialize_stage(item)
			if not d.is_empty():
				slots.append(d)
	if slots.is_empty():
		slots.append(SaveData.default_custom_stage("나의 성소 1"))
	slot_idx = clampi(slot_idx, 0, slots.size() - 1)
	cfg = slots[slot_idx]
	undo_stack.clear()
	redo_stack.clear()
	selected.clear()
	fit_view()
	_rebuild_ui()

func export_for_save() -> Array:
	var out := []
	for sl in slots:
		out.append(SaveData.serialize_stage(sl))
	return out

func world_size() -> Vector2:
	var sz = cfg.get("size", Vector2(1600, 900))
	if sz is Vector2:
		return sz
	return Vector2(float(sz[0]), float(sz[1]))

func canvas_rect() -> Rect2:
	var right_w := INSPECTOR_W if show_inspector else 0.0
	return Rect2(0.0, TOP_BAR_H, 1600.0 - right_w, 900.0 - TOP_BAR_H - BOT_BAR_H)

func vp_to_world(vp: Vector2) -> Vector2:
	var cr := canvas_rect()
	return cam_pos + (vp - cr.position) / zoom

func world_to_vp(wp: Vector2) -> Vector2:
	var cr := canvas_rect()
	return cr.position + (wp - cam_pos) * zoom

func snap20(p: Vector2) -> Vector2:
	var ws := world_size()
	return Vector2(snappedf(clampf(p.x, -20.0, ws.x + 20.0), 20.0), snappedf(clampf(p.y, 40.0, ws.y + 40.0), 20.0))

func fit_view() -> void:
	var ws := world_size()
	var cr := canvas_rect()
	zoom = clampf(minf((cr.size.x - 40.0) / ws.x, (cr.size.y - 40.0) / ws.y), 0.36, 1.15)
	cam_pos = Vector2((ws.x - cr.size.x / zoom) * 0.5, (ws.y - cr.size.y / zoom) * 0.5)

func pan_by(delta_world: Vector2) -> void:
	var ws := world_size()
	cam_pos.x = clampf(cam_pos.x + delta_world.x, -260.0, maxf(200.0, ws.x - 200.0))
	cam_pos.y = clampf(cam_pos.y + delta_world.y, -180.0, maxf(180.0, ws.y - 160.0))

func _push_undo() -> void:
	undo_stack.append(JSON.stringify(SaveData.serialize_stage(cfg)))
	if undo_stack.size() > 40:
		undo_stack.pop_front()
	redo_stack.clear()

func undo() -> void:
	if undo_stack.is_empty():
		game.notify("더 이상 뒤로 갈 기록이 없습니다")
		return
	redo_stack.append(JSON.stringify(SaveData.serialize_stage(cfg)))
	var prev_json: String = undo_stack.pop_back()
	var d := SaveData.deserialize_stage(JSON.parse_string(prev_json))
	if not d.is_empty():
		cfg = d
		slots[slot_idx] = cfg
		selected.clear()
		game.sfx("editor_undo")
		game.persist_all()
		_rebuild_ui()
		game.notify("실행 취소됨")

func redo() -> void:
	if redo_stack.is_empty():
		game.notify("다시 실행할 기록이 없습니다")
		return
	undo_stack.append(JSON.stringify(SaveData.serialize_stage(cfg)))
	var nxt_json: String = redo_stack.pop_back()
	var d := SaveData.deserialize_stage(JSON.parse_string(nxt_json))
	if not d.is_empty():
		cfg = d
		slots[slot_idx] = cfg
		selected.clear()
		game.sfx("editor_place")
		game.persist_all()
		_rebuild_ui()
		game.notify("다시 실행됨")

func _commit_save(record_undo := false) -> void:
	if record_undo:
		pass # caller calls _push_undo BEFORE mutating cfg
	slots[slot_idx] = cfg
	confirm_clear = false
	confirm_del_slot = false
	_rebuild_ui()
	game.persist_all()

func _rebuild_ui() -> void:
	top_buttons = [
		{"id": "home", "rect": Rect2(10, 10, 88, 38), "label": "← 홈"},
		{"id": "undo", "rect": Rect2(106, 10, 92, 38), "label": "↩ 취소(%d)" % undo_stack.size()},
		{"id": "redo", "rect": Rect2(204, 10, 78, 38), "label": "↪ 복구"},
		{"id": "prev_slot", "rect": Rect2(292, 10, 32, 38), "label": "◀"},
		{"id": "slot_info", "rect": Rect2(328, 10, 168, 38), "label": "%d/%d · %s" % [slot_idx + 1, slots.size(), str(cfg.get("name", "성소")).substr(0, 9)]},
		{"id": "next_slot", "rect": Rect2(500, 10, 32, 38), "label": "▶"},
		{"id": "new_slot", "rect": Rect2(540, 10, 72, 38), "label": "+ 새 맵"},
		{"id": "dup_slot", "rect": Rect2(618, 10, 62, 38), "label": "복제"},
		{"id": "del_slot", "rect": Rect2(686, 10, 72, 38), "label": "확인?" if confirm_del_slot else "슬롯삭제"},
		{"id": "clear_map", "rect": Rect2(766, 10, 84, 38), "label": "지움확인?" if confirm_clear else "맵 비우기"},
		{"id": "grid", "rect": Rect2(858, 10, 76, 38), "label": "격자:" + ("켬" if show_grid else "끔")},
		{"id": "fit", "rect": Rect2(940, 10, 84, 38), "label": "전체보기"},
		{"id": "toggle_insp", "rect": Rect2(1030, 10, 80, 38), "label": "속성:" + ("켬" if show_inspector else "끔")},
		{"id": "copy_code", "rect": Rect2(1118, 10, 90, 38), "label": "코드복사"},
		{"id": "paste_code", "rect": Rect2(1214, 10, 106, 38), "label": "코드불러오기"},
		{"id": "playtest", "rect": Rect2(1330, 10, 258, 38), "label": "▶ 시험 플레이 (Tab)", "accent": true},
	]

	cat_buttons.clear()
	for i in CATS.size():
		cat_buttons.append({"idx": i, "rect": Rect2(14 + i * 102, 838, 96, 48), "label": CATS[i]["name"]})

	tool_buttons.clear()
	var t_list: Array = CATS[cat_idx]["tools"]
	var start_x := 342.0
	var btn_w := clampf((1238.0 - float(t_list.size() - 1) * 8.0) / float(t_list.size()), 108.0, 150.0)
	for i in t_list.size():
		tool_buttons.append({
			"id": t_list[i]["id"],
			"rect": Rect2(start_x + i * (btn_w + 8.0), 838, btn_w, 48),
			"label": t_list[i]["label"],
		})

	insp_buttons.clear()
	if show_inspector:
		var ix := 1600.0 - INSPECTOR_W + 12.0
		var iw := INSPECTOR_W - 24.0
		var ws := world_size()
		var wy := 98.0
		insp_buttons.append({"id": "w_minus", "rect": Rect2(ix, wy, 42, 32), "label": "−"})
		insp_buttons.append({"id": "w_plus", "rect": Rect2(ix + iw - 42, wy, 42, 32), "label": "+"})
		insp_buttons.append({"id": "h_minus", "rect": Rect2(ix, wy + 40, 42, 32), "label": "−"})
		insp_buttons.append({"id": "h_plus", "rect": Rect2(ix + iw - 42, wy + 40, 42, 32), "label": "+"})
		insp_buttons.append({"id": "backdrop", "rect": Rect2(ix, wy + 84, iw, 34), "label": "배경: " + BACKDROP_NAMES[clampi(int(cfg.get("backdrop", 0)), 0, 7)]})
		insp_buttons.append({"id": "theme", "rect": Rect2(ix, wy + 124, iw, 34), "label": "조명: " + THEME_NAMES[clampi(int(cfg.get("theme", 0)), 0, 9)]})
		insp_buttons.append({"id": "env", "rect": Rect2(ix, wy + 164, iw, 34), "label": "환경: " + ENV_NAMES[str(cfg.get("env", "CALM"))]})
		insp_buttons.append({"id": "water_dn", "rect": Rect2(ix, wy + 204, 42, 32), "label": "−"})
		insp_buttons.append({"id": "water_up", "rect": Rect2(ix + iw - 42, wy + 204, 42, 32), "label": "+"})
		insp_buttons.append({"id": "bell_mode", "rect": Rect2(ix, wy + 244, iw, 34), "label": "종: " + BELL_NAMES[str(cfg.get("bell_mode", "ANY"))]})
		insp_buttons.append({"id": "pulley", "rect": Rect2(ix, wy + 284, iw * 0.56, 34), "label": "도르래:" + ("켬" if cfg.get("has_pulley", false) else "끔")})
		insp_buttons.append({"id": "par", "rect": Rect2(ix + iw * 0.56 + 6, wy + 284, iw * 0.44 - 6, 34), "label": "Par:%d" % int(cfg.get("par", 1))})

		if not selected.is_empty():
			var sy := wy + 368.0
			var sk: String = selected.get("kind", "")
			var si: int = int(selected.get("idx", -1))
			if sk in ["plate", "lever", "gate", "relic_gate"]:
				insp_buttons.append({"id": "sel_ch", "rect": Rect2(ix, sy, iw, 34), "label": "채널 변경 (A/B/C)"})
				sy += 42.0
			if sk == "plate":
				insp_buttons.append({"id": "sel_mass", "rect": Rect2(ix, sy, iw, 34), "label": "하중 조건 전환 (일반/철추)"})
				sy += 42.0
			elif sk == "gate":
				insp_buttons.append({"id": "sel_inv", "rect": Rect2(ix, sy, iw, 34), "label": "문 작동 반전 토글"})
				sy += 42.0
			elif sk == "bounce_pad":
				insp_buttons.append({"id": "sel_angle", "rect": Rect2(ix, sy, iw, 34), "label": "사출 방향 전환"})
				sy += 42.0
			elif sk == "zone":
				insp_buttons.append({"id": "sel_zkind", "rect": Rect2(ix, sy, iw, 34), "label": "기류 전환 (상승/제트)"})
				sy += 42.0
			elif sk == "decor":
				insp_buttons.append({"id": "sel_decor", "rect": Rect2(ix, sy, iw, 34), "label": "장식 모양 변경"})
				sy += 42.0
			elif sk == "prop" and si >= 0 and si < cfg.get("props", []).size():
				insp_buttons.append({"id": "sel_pkind", "rect": Rect2(ix, sy, iw, 34), "label": "유물 종류 변경"})
				sy += 42.0
			if not (sk in ["spawn", "bell"]):
				insp_buttons.append({"id": "sel_dup", "rect": Rect2(ix, sy + 6, iw * 0.48, 36), "label": "복제 (Ctrl+D)"})
				insp_buttons.append({"id": "sel_del", "rect": Rect2(ix + iw * 0.52, sy + 6, iw * 0.48, 36), "label": "삭제 (Del)"})

	var ws_m := world_size()
	var mh := clampf(210.0 * ws_m.y / maxf(1.0, ws_m.x), 74.0, 122.0)
	minimap_rect = Rect2(18, 816.0 - mh, 210.0, mh)

func _activate_btn(id: String) -> void:
	var ws := world_size()
	match id:
		"home":
			game.sfx("ui_click")
			_commit_save()
			game.go_home()
		"undo":
			undo()
		"redo":
			redo()
		"prev_slot":
			game.sfx("ui_click")
			slot_idx = (slot_idx - 1 + slots.size()) % slots.size()
			cfg = slots[slot_idx]; selected.clear(); undo_stack.clear(); redo_stack.clear(); fit_view(); _rebuild_ui()
		"next_slot":
			game.sfx("ui_click")
			slot_idx = (slot_idx + 1) % slots.size()
			cfg = slots[slot_idx]; selected.clear(); undo_stack.clear(); redo_stack.clear(); fit_view(); _rebuild_ui()
		"new_slot":
			game.sfx("ui_click")
			if slots.size() < 16:
				var nm := "나의 성소 %d" % (slots.size() + 1)
				slots.append(SaveData.default_custom_stage(nm))
				slot_idx = slots.size() - 1
				cfg = slots[slot_idx]; selected.clear(); undo_stack.clear(); redo_stack.clear(); fit_view(); _commit_save()
				game.notify("새 슬롯 생성됨: " + nm)
			else:
				game.notify("슬롯은 최대 16개까지 만들 수 있습니다")
		"dup_slot":
			game.sfx("ui_click")
			if slots.size() < 16:
				var copy_d := SaveData.deserialize_stage(SaveData.serialize_stage(cfg))
				copy_d["name"] = str(cfg.get("name", "성소")).substr(0, 18) + " 사본"
				slots.append(copy_d)
				slot_idx = slots.size() - 1
				cfg = slots[slot_idx]; selected.clear(); fit_view(); _commit_save()
				game.notify("현재 슬롯을 복제했습니다")
		"del_slot":
			if slots.size() <= 1:
				game.notify("최소 1개의 슬롯은 남겨야 합니다")
				return
			if not confirm_del_slot:
				confirm_del_slot = true; _rebuild_ui(); game.notify("한 번 더 누르면 현재 슬롯이 삭제됩니다")
				return
			slots.remove_at(slot_idx)
			slot_idx = clampi(slot_idx, 0, slots.size() - 1)
			cfg = slots[slot_idx]; selected.clear(); undo_stack.clear(); redo_stack.clear(); fit_view(); _commit_save()
			game.sfx("editor_delete"); game.notify("슬롯이 삭제되었습니다")
		"clear_map":
			if not confirm_clear:
				confirm_clear = true; _rebuild_ui(); game.notify("한 번 더 누르면 맵이 기본 바닥으로 초기화됩니다")
				return
			_push_undo()
			var base_ws := world_size()
			cfg["ledges"] = [[-20.0, base_ws.x + 20.0, base_ws.y - 180.0, base_ws.y + 80.0]]
			cfg["props"] = []; cfg["crumbles"] = []; cfg["plates"] = []; cfg["levers"] = []
			cfg["gates"] = []; cfg["relic_gates"] = []; cfg["bounce_pads"] = []; cfg["hazards"] = []; cfg["zones"] = []; cfg["decors"] = []
			cfg["spawn"] = Vector2(200, base_ws.y - 180.0)
			cfg["bell"] = Vector2(minf(1200.0, base_ws.x - 280.0), base_ws.y - 340.0)
			selected.clear(); _commit_save(); game.sfx("editor_clear"); game.notify("맵을 비웠습니다 (↩ 취소로 복구 가능)")
		"grid":
			show_grid = not show_grid; game.sfx("ui_click"); _rebuild_ui()
		"fit":
			fit_view(); game.sfx("vista_open"); _rebuild_ui()
		"toggle_insp":
			show_inspector = not show_inspector; game.sfx("ui_click"); _rebuild_ui()
		"copy_code":
			_commit_save()
			DisplayServer.clipboard_set(SaveData.encode_stage_code(cfg))
			game.sfx("copy_code"); game.notify("스테이지 공유 코드(v2)가 복사되었습니다!")
		"paste_code":
			var decoded := SaveData.decode_stage_code(DisplayServer.clipboard_get())
			if decoded.is_empty():
				game.notify("클립보드에 유효한 AGAIN-STAGE 코드가 없습니다")
			else:
				_push_undo()
				slots[slot_idx] = decoded; cfg = decoded; selected.clear(); fit_view(); _commit_save()
				game.sfx("save"); game.notify("공유 스테이지 불러오기 완료!")
		"playtest":
			_commit_save()
			game.sfx("editor_play")
			game.start_custom_playtest(cfg)
		"w_minus":
			_push_undo(); cfg["size"] = Vector2(maxf(1600.0, ws.x - 400.0), ws.y); _clamp_bell_spawn(); _commit_save(); game.sfx("ui_click")
		"w_plus":
			_push_undo(); cfg["size"] = Vector2(minf(4400.0, ws.x + 400.0), ws.y); _commit_save(); game.sfx("ui_click")
		"h_minus":
			_push_undo(); cfg["size"] = Vector2(ws.x, maxf(900.0, ws.y - 150.0)); _clamp_bell_spawn(); _commit_save(); game.sfx("ui_click")
		"h_plus":
			_push_undo(); cfg["size"] = Vector2(ws.x, minf(1800.0, ws.y + 150.0)); _commit_save(); game.sfx("ui_click")
		"backdrop":
			_push_undo(); cfg["backdrop"] = (int(cfg.get("backdrop", 0)) + 1) % BACKDROP_NAMES.size(); _commit_save(); game.sfx("ui_click")
		"theme":
			_push_undo(); cfg["theme"] = (int(cfg.get("theme", 0)) + 1) % THEME_NAMES.size(); _commit_save(); game.sfx("ui_click")
		"env":
			_push_undo()
			var cur_e := str(cfg.get("env", "CALM"))
			var nxt_e: String = ENV_MODES[(ENV_MODES.find(cur_e) + 1) % ENV_MODES.size()]
			cfg["env"] = nxt_e
			cfg["water"] = [ws.y - 100.0, ws.y - 310.0, ws.y - 460.0] if nxt_e == "TIDE" else [ws.y + 40.0, ws.y + 40.0, ws.y + 40.0]
			_commit_save(); game.sfx("ui_click")
		"water_dn":
			_push_undo()
			var wa: Array = cfg.get("water", [ws.y + 40.0, ws.y + 40.0, ws.y + 40.0])
			var ny := clampf(float(wa[0]) + 40.0, 260.0, ws.y + 80.0)
			cfg["water"] = [ny, ny - 180.0 if cfg.get("env") == "TIDE" else ny, ny - 320.0 if cfg.get("env") == "TIDE" else ny]
			_commit_save(); game.sfx("ui_click")
		"water_up":
			_push_undo()
			var wa: Array = cfg.get("water", [ws.y + 40.0, ws.y + 40.0, ws.y + 40.0])
			var ny := clampf(float(wa[0]) - 40.0, 260.0, ws.y + 80.0)
			cfg["water"] = [ny, ny - 180.0 if cfg.get("env") == "TIDE" else ny, ny - 320.0 if cfg.get("env") == "TIDE" else ny]
			_commit_save(); game.sfx("ui_click")
		"bell_mode":
			_push_undo()
			var cur_b := str(cfg.get("bell_mode", "ANY"))
			cfg["bell_mode"] = BELL_MODES[(BELL_MODES.find(cur_b) + 1) % BELL_MODES.size()]
			_commit_save(); game.sfx("ui_click")
		"pulley":
			_push_undo(); cfg["has_pulley"] = not bool(cfg.get("has_pulley", false)); _commit_save(); game.sfx("ui_click")
		"par":
			_push_undo(); cfg["par"] = (int(cfg.get("par", 1)) + 1) % 4; _commit_save(); game.sfx("ui_click")
		"sel_ch":
			_mutate_selected("ch")
		"sel_mass":
			_mutate_selected("mass")
		"sel_inv":
			_mutate_selected("inv")
		"sel_angle":
			_mutate_selected("angle")
		"sel_zkind":
			_mutate_selected("zkind")
		"sel_decor":
			_mutate_selected("decor")
		"sel_pkind":
			_mutate_selected("pkind")
		"sel_dup":
			_duplicate_selected()
		"sel_del":
			_delete_selected()

func _clamp_bell_spawn() -> void:
	var ws := world_size()
	cfg["spawn"] = Vector2(clampf(cfg["spawn"].x, 40.0, ws.x - 40.0), clampf(cfg["spawn"].y, 80.0, ws.y - 40.0))
	cfg["bell"] = Vector2(clampf(cfg["bell"].x, 40.0, ws.x - 40.0), clampf(cfg["bell"].y, 80.0, ws.y - 100.0))

func _mutate_selected(op: String) -> void:
	if selected.is_empty():
		return
	var sk: String = selected["kind"]
	var si: int = int(selected["idx"])
	var arr_key := _key_for_kind(sk)
	if arr_key.is_empty() or not cfg.has(arr_key):
		return
	var arr: Array = cfg[arr_key]
	if si < 0 or si >= arr.size():
		return
	_push_undo()
	var item = arr[si]
	match op:
		"ch":
			var c_cur := str(item.get("ch", "A"))
			item["ch"] = CHANNELS[(CHANNELS.find(c_cur) + 1) % CHANNELS.size()]
			game.notify("채널 → " + item["ch"])
		"mass":
			item["min_mass"] = 1.5 if float(item.get("min_mass", 0.25)) < 1.0 else 0.25
			game.notify("하중 조건 → " + ("철추 전용(1.5+)" if item["min_mass"] >= 1.5 else "일반(0.25+)"))
		"inv":
			item["inverted"] = not bool(item.get("inverted", false))
			game.notify("관문 작동 → " + ("반전(꺼질 때 열림)" if item["inverted"] else "정방향(켜질 때 열림)"))
		"angle":
			var vx := float(item.get("vx", 0.0))
			if absf(vx) < 20.0:
				item["vx"] = 360.0; item["vy"] = -860.0; game.notify("사출 방향 → 우상향")
			elif vx > 0.0:
				item["vx"] = -360.0; item["vy"] = -860.0; game.notify("사출 방향 → 좌상향")
			else:
				item["vx"] = 0.0; item["vy"] = -980.0; game.notify("사출 방향 → 수직 상단")
		"zkind":
			item["kind"] = "gale" if item.get("kind", "updraft") == "updraft" else "updraft"
			game.notify("기류 → " + ("제트기류" if item["kind"] == "gale" else "상승기류"))
		"decor":
			var dk := str(item.get("kind", "brazier"))
			item["kind"] = DECOR_KINDS[(DECOR_KINDS.find(dk) + 1) % DECOR_KINDS.size()]
			game.notify("장식 → " + DECOR_KO[item["kind"]])
		"pkind":
			var pk_list := ["crate", "stillstone", "orb", "drift", "hover", "anvil"]
			var cur_pk := str(item.get("kind", "crate"))
			item["kind"] = pk_list[(pk_list.find(cur_pk) + 1) % pk_list.size()]
			game.notify("유물 → " + item["kind"])
	game.sfx("ui_click")
	_commit_save()

func _key_for_kind(sk: String) -> String:
	match sk:
		"ledge": return "ledges"
		"prop": return "props"
		"crumble": return "crumbles"
		"plate": return "plates"
		"lever": return "levers"
		"gate": return "gates"
		"relic_gate": return "relic_gates"
		"bounce_pad": return "bounce_pads"
		"hazard": return "hazards"
		"zone": return "zones"
		"decor": return "decors"
	return ""

func _duplicate_selected() -> void:
	if selected.is_empty():
		return
	var sk: String = selected["kind"]
	var arr_key := _key_for_kind(sk)
	if arr_key.is_empty():
		return
	var arr: Array = cfg[arr_key]
	var si: int = int(selected["idx"])
	if si < 0 or si >= arr.size():
		return
	_push_undo()
	var item = arr[si]
	if sk == "ledge":
		arr.append([item[0] + 60.0, item[1] + 60.0, item[2] - 40.0, item[3] - 40.0])
	elif sk == "prop":
		arr.append({"kind": item["kind"], "p": item["p"] + Vector2(60, -20)})
	elif sk == "crumble":
		var d = item.duplicate(true); d["x1"] += 60; d["x2"] += 60; arr.append(d)
	elif sk == "zone":
		var rc: Rect2 = item["rect"]
		arr.append({"kind": item["kind"], "rect": Rect2(rc.position + Vector2(60, 0), rc.size), "min_cycle": item.get("min_cycle", 0)})
	else:
		var d = item.duplicate(true); d["x"] = float(d.get("x", 0)) + 60.0; arr.append(d)
	selected = {"kind": sk, "idx": arr.size() - 1}
	game.sfx("editor_place")
	_commit_save()

func _delete_selected() -> void:
	if selected.is_empty():
		return
	var sk: String = selected["kind"]
	var arr_key := _key_for_kind(sk)
	if arr_key.is_empty():
		return
	var arr: Array = cfg[arr_key]
	var si: int = int(selected["idx"])
	if si < 0 or si >= arr.size():
		return
	if sk == "ledge" and arr.size() <= 1:
		game.notify("최소 1개의 석조 지형은 남겨야 합니다")
		return
	_push_undo()
	arr.remove_at(si)
	selected.clear()
	game.sfx("editor_delete")
	_commit_save()

func process_pan(delta: float) -> void:
	var spd := 720.0 / zoom
	var dv := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): dv.x -= spd * delta
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): dv.x += spd * delta
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): dv.y -= spd * delta
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): dv.y += spd * delta
	if dv != Vector2.ZERO:
		pan_by(dv)

func handle_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var code = ev.physical_keycode if ev.physical_keycode else ev.keycode
		if code == KEY_Z and ev.ctrl_pressed:
			undo(); return
		if (code == KEY_Y and ev.ctrl_pressed) or (code == KEY_Z and ev.ctrl_pressed and ev.shift_pressed):
			redo(); return
		if code == KEY_D and ev.ctrl_pressed:
			_duplicate_selected(); return
		if code == KEY_DELETE or code == KEY_BACKSPACE:
			_delete_selected(); return
		if code == KEY_C and ev.ctrl_pressed:
			_activate_btn("copy_code"); return
		if code == KEY_V and ev.ctrl_pressed:
			_activate_btn("paste_code"); return
		if code == KEY_F:
			fit_view(); return
		if code == KEY_G:
			_activate_btn("grid"); return
		if code in [KEY_TAB, KEY_F5]:
			_activate_btn("playtest"); return
		if code == KEY_ESCAPE:
			_activate_btn("home"); return
		if code >= KEY_1 and code <= KEY_8:
			var t_list: Array = CATS[cat_idx]["tools"]
			var ti := int(code - KEY_1)
			if ti < t_list.size():
				tool_id = t_list[ti]["id"]
				game.sfx("ui_hover")
			return

	if ev is InputEventMouseMotion:
		var mp: Vector2 = game.viewport_mouse(ev.position)
		hover_vp = mp
		hover_world = vp_to_world(mp)
		if panning:
			cam_pos = pan_anchor_cam - (mp - pan_anchor_mouse) / zoom
		elif dragging_rect:
			drag_cur_w = snap20(hover_world)
		elif dragging_move and not selected.is_empty():
			_drag_move_selected(snap20(hover_world - move_offset))
		return

	if ev is InputEventMouseButton:
		var mp: Vector2 = game.viewport_mouse(ev.position)
		hover_vp = mp
		hover_world = vp_to_world(mp)

		# Mouse Wheel Zoom around cursor!
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			_zoom_at(mp, 1.12); return
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			_zoom_at(mp, 0.89); return

		# Middle-mouse drag camera pan
		if ev.button_index == MOUSE_BUTTON_MIDDLE:
			panning = ev.pressed
			pan_anchor_mouse = mp
			pan_anchor_cam = cam_pos
			return

		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				for b in top_buttons:
					if b["rect"].has_point(mp):
						_activate_btn(b["id"]); return
				for cb in cat_buttons:
					if cb["rect"].has_point(mp):
						cat_idx = cb["idx"]
						tool_id = CATS[cat_idx]["tools"][0]["id"]
						game.sfx("ui_click"); _rebuild_ui(); return
				for tb in tool_buttons:
					if tb["rect"].has_point(mp):
						tool_id = tb["id"]; game.sfx("ui_click"); return
				for ib in insp_buttons:
					if ib["rect"].has_point(mp):
						_activate_btn(ib["id"]); return
				if minimap_rect.has_point(mp):
					var ws := world_size()
					var u := (mp - minimap_rect.position) / minimap_rect.size
					var cr := canvas_rect()
					cam_pos = Vector2(u.x * ws.x - cr.size.x * 0.5 / zoom, u.y * ws.y - cr.size.y * 0.5 / zoom)
					return
				if not canvas_rect().has_point(mp):
					return
				_begin_canvas_left(hover_world)
			else:
				if dragging_rect:
					_finish_rect_drag()
				if dragging_move:
					dragging_move = false
					_commit_save()
		elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
			if canvas_rect().has_point(mp):
				_erase_at(hover_world)

func _zoom_at(vp: Vector2, factor: float) -> void:
	var before := vp_to_world(vp)
	zoom = clampf(zoom * factor, 0.36, 1.35)
	var cr := canvas_rect()
	cam_pos = before - (vp - cr.position) / zoom

func _snap_onto_floor(p: Vector2) -> Vector2:
	var sp := snap20(p)
	for l in cfg.get("ledges", []):
		if sp.x >= l[0] and sp.x <= l[1] and absf(sp.y - l[2]) <= 36.0:
			sp.y = l[2]; break
	return sp

func _hit_test(wp: Vector2) -> Dictionary:
	if wp.distance_to(cfg["spawn"] - Vector2(0, 32)) < 42.0:
		return {"kind": "spawn", "idx": 0}
	if wp.distance_to(cfg["bell"]) < 52.0:
		return {"kind": "bell", "idx": 0}
	for i in range(cfg.get("props", []).size() - 1, -1, -1):
		if wp.distance_to(cfg["props"][i]["p"] - Vector2(0, 30)) < 44.0:
			return {"kind": "prop", "idx": i}
	for i in range(cfg.get("levers", []).size() - 1, -1, -1):
		var lv = cfg["levers"][i]
		if wp.distance_to(Vector2(lv["x"], lv["y"] - 28.0)) < 40.0:
			return {"kind": "lever", "idx": i}
	for i in range(cfg.get("plates", []).size() - 1, -1, -1):
		var pl = cfg["plates"][i]
		if absf(wp.x - pl["x"]) < pl["w"] * 0.5 + 12.0 and absf(wp.y - pl["y"]) < 26.0:
			return {"kind": "plate", "idx": i}
	for i in range(cfg.get("bounce_pads", []).size() - 1, -1, -1):
		var bp = cfg["bounce_pads"][i]
		if wp.distance_to(Vector2(bp["x"], bp["y"] - 14.0)) < 48.0:
			return {"kind": "bounce_pad", "idx": i}
	for i in range(cfg.get("gates", []).size() - 1, -1, -1):
		var g = cfg["gates"][i]
		if Rect2(g["x"], g["y"], g["w"], g["h"]).has_point(wp):
			return {"kind": "gate", "idx": i}
	for i in range(cfg.get("relic_gates", []).size() - 1, -1, -1):
		var rg = cfg["relic_gates"][i]
		if Rect2(rg["x"], rg["y"], rg["w"], rg["h"]).has_point(wp):
			return {"kind": "relic_gate", "idx": i}
	for i in range(cfg.get("crumbles", []).size() - 1, -1, -1):
		var c = cfg["crumbles"][i]
		if wp.x >= c["x1"] and wp.x <= c["x2"] and absf(wp.y - c["y"]) < 26.0:
			return {"kind": "crumble", "idx": i}
	for i in range(cfg.get("hazards", []).size() - 1, -1, -1):
		var hz = cfg["hazards"][i]
		if Rect2(hz["x"], hz["y"] - 10, hz["w"], hz["h"] + 16).has_point(wp):
			return {"kind": "hazard", "idx": i}
	for i in range(cfg.get("decors", []).size() - 1, -1, -1):
		var dc = cfg["decors"][i]
		if wp.distance_to(Vector2(dc["x"], dc["y"] - 28.0)) < 42.0:
			return {"kind": "decor", "idx": i}
	for i in range(cfg.get("zones", []).size() - 1, -1, -1):
		var rc: Rect2 = cfg["zones"][i]["rect"]
		if rc.has_point(wp):
			return {"kind": "zone", "idx": i}
	for i in range(cfg.get("ledges", []).size() - 1, -1, -1):
		var l = cfg["ledges"][i]
		if wp.x >= l[0] and wp.x <= l[1] and wp.y >= l[2] and wp.y <= l[3]:
			return {"kind": "ledge", "idx": i}
	return {}

func _begin_canvas_left(wp: Vector2) -> void:
	if tool_id == "erase":
		_erase_at(wp); return
	if tool_id == "select":
		selected = _hit_test(wp)
		_rebuild_ui()
		if not selected.is_empty():
			_push_undo()
			dragging_move = true
			move_offset = wp - _selected_anchor()
			game.sfx("ui_hover")
		return
	if tool_id in ["ledge", "crumble", "hazard", "gate", "relic_gate", "zone"]:
		dragging_rect = true
		drag_start_w = snap20(wp)
		drag_cur_w = drag_start_w
		return

	_push_undo()
	var sp := _snap_onto_floor(wp)
	game.sfx("editor_place")
	if tool_id == "spawn":
		cfg["spawn"] = sp
	elif tool_id == "bell":
		cfg["bell"] = snap20(wp)
	elif tool_id == "plate":
		cfg["plates"].append({"x": sp.x, "y": sp.y, "w": 110.0, "ch": "A", "min_mass": 0.25})
		selected = {"kind": "plate", "idx": cfg["plates"].size() - 1}
	elif tool_id == "lever":
		cfg["levers"].append({"x": sp.x, "y": sp.y, "ch": "A", "on": false})
		selected = {"kind": "lever", "idx": cfg["levers"].size() - 1}
	elif tool_id == "bounce_pad":
		cfg["bounce_pads"].append({"x": sp.x, "y": sp.y, "vx": 0.0, "vy": -960.0})
		selected = {"kind": "bounce_pad", "idx": cfg["bounce_pads"].size() - 1}
	elif tool_id.begins_with("decor_"):
		var dk := tool_id.substr(6)
		cfg["decors"].append({"kind": dk, "x": sp.x, "y": sp.y, "scale": 1.0})
		selected = {"kind": "decor", "idx": cfg["decors"].size() - 1}
	else:
		var plist: Array = cfg["props"]
		plist.append({"kind": tool_id, "p": sp})
		selected = {"kind": "prop", "idx": plist.size() - 1}
	_commit_save()

func _selected_anchor() -> Vector2:
	var sk: String = selected.get("kind", "")
	var si: int = int(selected.get("idx", -1))
	if sk == "spawn": return cfg["spawn"]
	if sk == "bell": return cfg["bell"]
	var arr_key := _key_for_kind(sk)
	if arr_key.is_empty() or not cfg.has(arr_key): return Vector2.ZERO
	var arr: Array = cfg[arr_key]
	if si < 0 or si >= arr.size():
		selected.clear()
		return Vector2.ZERO
	var item = arr[si]
	if sk == "ledge": return Vector2(item[0], item[2])
	if sk == "prop": return item["p"]
	if sk == "crumble": return Vector2(item["x1"], item["y"])
	if sk == "zone": return item["rect"].position
	return Vector2(item.get("x", 0.0), item.get("y", 0.0))

func _drag_move_selected(np: Vector2) -> void:
	var sk: String = selected.get("kind", "")
	var si: int = int(selected.get("idx", -1))
	if sk == "spawn": cfg["spawn"] = np; return
	if sk == "bell": cfg["bell"] = np; return
	var arr_key := _key_for_kind(sk)
	if arr_key.is_empty() or not cfg.has(arr_key): return
	var arr: Array = cfg[arr_key]
	if si < 0 or si >= arr.size():
		selected.clear()
		return
	var item = arr[si]
	if sk == "ledge":
		var w: float = item[1] - item[0]
		var h: float = item[3] - item[2]
		cfg["ledges"][si] = [np.x, np.x + w, np.y, np.y + h]
	elif sk == "prop":
		item["p"] = np
	elif sk == "crumble":
		var w: float = item["x2"] - item["x1"]
		item["x1"] = np.x; item["x2"] = np.x + w; item["y"] = np.y
	elif sk == "zone":
		item["rect"] = Rect2(np, item["rect"].size)
	else:
		item["x"] = np.x; item["y"] = np.y

func preview_drag_rect() -> Rect2:
	var x1 := minf(drag_start_w.x, drag_cur_w.x)
	var x2 := maxf(drag_start_w.x, drag_cur_w.x)
	var y1 := minf(drag_start_w.y, drag_cur_w.y)
	var y2 := maxf(drag_start_w.y, drag_cur_w.y)
	var ws := world_size()
	if tool_id == "crumble":
		return Rect2(x1, y1, maxf(120.0, x2 - x1), 28.0)
	if tool_id == "hazard":
		return Rect2(x1, y1 - 15.0, maxf(80.0, x2 - x1), 30.0)
	if tool_id == "gate":
		return Rect2(x1, y1, 56.0, maxf(180.0, y2 - y1))
	if tool_id == "relic_gate":
		return Rect2(x1, y1, 30.0, maxf(160.0, y2 - y1))
	if tool_id == "zone":
		return Rect2(x1, y1, maxf(180.0, x2 - x1), maxf(200.0, y2 - y1))
	if x2 - x1 < 60.0: x2 = x1 + 100.0
	if y2 - y1 < 35.0: y2 = ws.y + 60.0 if y1 >= ws.y * 0.56 else y1 + 40.0
	if y2 > ws.y - 60.0: y2 = ws.y + 60.0
	return Rect2(x1, y1, x2 - x1, y2 - y1)

func _finish_rect_drag() -> void:
	dragging_rect = false
	var r := preview_drag_rect()
	_push_undo()
	if tool_id == "ledge":
		cfg["ledges"].append([r.position.x, r.end.x, r.position.y, r.end.y])
		selected = {"kind": "ledge", "idx": cfg["ledges"].size() - 1}
	elif tool_id == "crumble":
		cfg["crumbles"].append({"x1": r.position.x, "x2": r.end.x, "y": r.position.y, "h": 28.0})
		selected = {"kind": "crumble", "idx": cfg["crumbles"].size() - 1}
	elif tool_id == "hazard":
		cfg["hazards"].append({"x": r.position.x, "y": r.position.y, "w": r.size.x, "h": 30.0})
		selected = {"kind": "hazard", "idx": cfg["hazards"].size() - 1}
	elif tool_id == "gate":
		cfg["gates"].append({"x": r.position.x, "y": r.position.y, "w": 56.0, "h": r.size.y, "ch": "A", "inverted": false})
		selected = {"kind": "gate", "idx": cfg["gates"].size() - 1}
	elif tool_id == "relic_gate":
		cfg["relic_gates"].append({"x": r.position.x, "y": r.position.y, "w": 30.0, "h": r.size.y, "ch": ""})
		selected = {"kind": "relic_gate", "idx": cfg["relic_gates"].size() - 1}
	elif tool_id == "zone":
		cfg["zones"].append({"kind": "updraft", "rect": r, "min_cycle": 0})
		selected = {"kind": "zone", "idx": cfg["zones"].size() - 1}
	game.sfx("stone")
	_commit_save()

func _erase_at(wp: Vector2) -> void:
	var hit := _hit_test(wp)
	if hit.is_empty():
		return
	var sk: String = hit["kind"]
	if sk in ["spawn", "bell"]:
		return
	selected = hit
	_delete_selected()
