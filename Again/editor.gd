extends RefCounted
# AGAIN — Custom Stage Workshop ("공방") controller.
# Mouse grid editing (20px snap), 6 dark themes, 4 physics environments,
# pulley & bell rules, multiple slots, clipboard share codes, and 1-click playtest.

const SaveData = preload("res://save_data.gd")

const TOOLS = [
	{"id": "ledge", "label": "1 · 지형 드래그"},
	{"id": "spawn", "label": "2 · 시작점"},
	{"id": "bell", "label": "3 · 목표 종"},
	{"id": "crate", "label": "4 · 나무 상자"},
	{"id": "stillstone", "label": "5 · 기억석"},
	{"id": "orb", "label": "6 · 반발구"},
	{"id": "drift", "label": "7 · 부표 코어"},
]

const THEME_NAMES = ["침묵", "태엽", "협곡", "제단", "수문", "월식"]
const THEME_BACKDROPS = [0, 1, 2, 1, 0, 3]
const ENV_MODES = ["CALM", "TIDE", "WIND", "GRAVITY"]
const ENV_NAMES = {"CALM": "기본", "TIDE": "물때 상승", "WIND": "상승·제트기류", "GRAVITY": "저중력 월식"}
const BELL_MODES = ["ANY", "PERSON", "RESCUE"]
const BELL_NAMES = {"ANY": "일반 종", "PERSON": "사람만", "RESCUE": "첫 나 구출"}

var game
var slots := [] # Array of deserialized stage dicts
var slot_idx := 0
var cfg: Dictionary
var tool_idx := 0

var dragging := false
var drag_start := Vector2.ZERO
var drag_cur := Vector2.ZERO
var hover_pos := Vector2(800, 450)
var top_buttons := [] # Populated during draw/hit-test: [{rect, id, label, active}]
var tool_buttons := []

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
	_rebuild_buttons()

func export_for_save() -> Array:
	var out := []
	for sl in slots:
		out.append(SaveData.serialize_stage(sl))
	return out

func snap20(p: Vector2) -> Vector2:
	return Vector2(snappedf(clampf(p.x, 0.0, 1600.0), 20.0), snappedf(clampf(p.y, 60.0, 920.0), 20.0))

func _rebuild_buttons() -> void:
	top_buttons = [
		{"id": "home", "rect": Rect2(20, 16, 106, 40), "label": "← 홈 화면"},
		{"id": "prev_slot", "rect": Rect2(134, 16, 36, 40), "label": "◀"},
		{"id": "slot_info", "rect": Rect2(174, 16, 192, 40), "label": "%d/%d · %s" % [slot_idx + 1, slots.size(), str(cfg.get("name", "성소")).substr(0, 10)]},
		{"id": "next_slot", "rect": Rect2(370, 16, 36, 40), "label": "▶"},
		{"id": "new_slot", "rect": Rect2(412, 16, 84, 40), "label": "+ 새 슬롯"},
		{"id": "theme", "rect": Rect2(504, 16, 132, 40), "label": "테마: " + THEME_NAMES[int(cfg.get("theme", 0))]},
		{"id": "env", "rect": Rect2(642, 16, 166, 40), "label": "환경: " + ENV_NAMES[str(cfg.get("env", "CALM"))]},
		{"id": "bell_mode", "rect": Rect2(814, 16, 146, 40), "label": "종: " + BELL_NAMES[str(cfg.get("bell_mode", "ANY"))]},
		{"id": "pulley", "rect": Rect2(966, 16, 120, 40), "label": "도르래: " + ("켬" if cfg.get("has_pulley", false) else "끔")},
		{"id": "copy_code", "rect": Rect2(1094, 16, 112, 40), "label": "코드 복사"},
		{"id": "paste_code", "rect": Rect2(1212, 16, 124, 40), "label": "코드 불러오기"},
		{"id": "playtest", "rect": Rect2(1344, 16, 236, 40), "label": "▶ 시험 플레이 (Tab)", "accent": true},
	]
	tool_buttons.clear()
	var total_w := TOOLS.size() * 168.0 - 10.0
	var sx := 800.0 - total_w * 0.5
	for i in TOOLS.size():
		tool_buttons.append({
			"idx": i,
			"rect": Rect2(sx + i * 168.0, 842.0, 158.0, 42.0),
			"label": TOOLS[i]["label"],
		})

func _commit_save() -> void:
	slots[slot_idx] = cfg
	_rebuild_buttons()
	game.persist_all()

func _activate_top(id: String) -> void:
	game.sfx("ui_click")
	match id:
		"home":
			_commit_save()
			game.go_home()
		"prev_slot":
			slot_idx = (slot_idx - 1 + slots.size()) % slots.size()
			cfg = slots[slot_idx]
			_rebuild_buttons()
		"next_slot":
			slot_idx = (slot_idx + 1) % slots.size()
			cfg = slots[slot_idx]
			_rebuild_buttons()
		"new_slot":
			if slots.size() < 12:
				var nm := "나의 성소 %d" % (slots.size() + 1)
				slots.append(SaveData.default_custom_stage(nm))
				slot_idx = slots.size() - 1
				cfg = slots[slot_idx]
				_commit_save()
				game.notify("새 슬롯 생성됨: " + nm)
			else:
				game.notify("슬롯은 최대 12개까지 만들 수 있어")
		"theme":
			var th := (int(cfg.get("theme", 0)) + 1) % 6
			cfg["theme"] = th
			cfg["backdrop"] = THEME_BACKDROPS[th]
			_commit_save()
		"env":
			var cur_e := str(cfg.get("env", "CALM"))
			var nxt_e: String = ENV_MODES[(ENV_MODES.find(cur_e) + 1) % ENV_MODES.size()]
			cfg["env"] = nxt_e
			cfg["water"] = [795.0, 585.0, 465.0] if nxt_e == "TIDE" else [845.0, 845.0, 845.0]
			_commit_save()
		"bell_mode":
			var cur_b := str(cfg.get("bell_mode", "ANY"))
			cfg["bell_mode"] = BELL_MODES[(BELL_MODES.find(cur_b) + 1) % BELL_MODES.size()]
			_commit_save()
		"pulley":
			cfg["has_pulley"] = not bool(cfg.get("has_pulley", false))
			_commit_save()
		"copy_code":
			_commit_save()
			DisplayServer.clipboard_set(SaveData.encode_stage_code(cfg))
			game.notify("스테이지 공유 코드가 클립보드에 복사됨!")
		"paste_code":
			var raw := DisplayServer.clipboard_get()
			var decoded := SaveData.decode_stage_code(raw)
			if decoded.is_empty():
				game.notify("클립보드에 유효한 AGAIN-STAGE 코드가 없어")
			else:
				slots[slot_idx] = decoded
				cfg = decoded
				_commit_save()
				game.notify("공유 스테이지 불러오기 완료!")
		"playtest":
			_commit_save()
			game.start_custom_playtest(cfg)

func handle_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var code = ev.physical_keycode if ev.physical_keycode else ev.keycode
		if code >= KEY_1 and code <= KEY_7:
			tool_idx = code - KEY_1
			game.sfx("ui_hover")
			return
		if code in [KEY_TAB, KEY_F5]:
			_activate_top("playtest")
			return
		if code == KEY_ESCAPE:
			_activate_top("home")
			return
		if code == KEY_C and ev.ctrl_pressed:
			_activate_top("copy_code")
			return
		if code == KEY_V and ev.ctrl_pressed:
			_activate_top("paste_code")
			return

	if ev is InputEventMouseMotion:
		var mp: Vector2 = game.viewport_mouse(ev.position)
		hover_pos = mp
		if dragging:
			drag_cur = snap20(mp)
		return

	if ev is InputEventMouseButton:
		var mp: Vector2 = game.viewport_mouse(ev.position)
		hover_pos = mp
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				# Check toolbar buttons first
				for b in top_buttons:
					if b["rect"].has_point(mp):
						_activate_top(b["id"])
						return
				for tb in tool_buttons:
					if tb["rect"].has_point(mp):
						tool_idx = tb["idx"]
						game.sfx("ui_click")
						return
				if mp.y < 66.0 or mp.y > 834.0:
					return
				_begin_canvas_left(mp)
			else:
				if dragging:
					_finish_ledge_drag()
		elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
			if mp.y >= 66.0 and mp.y <= 834.0:
				_erase_at(mp)

func _snap_onto_floor(p: Vector2) -> Vector2:
	var sp := snap20(p)
	for l in cfg["ledges"]:
		if sp.x >= l[0] and sp.x <= l[1] and absf(sp.y - l[2]) <= 36.0:
			sp.y = l[2]
			break
	return sp

func _begin_canvas_left(mp: Vector2) -> void:
	var tid: String = TOOLS[tool_idx]["id"]
	if tid == "ledge":
		dragging = true
		drag_start = snap20(mp)
		drag_cur = drag_start
		return
	var sp := _snap_onto_floor(mp)
	game.sfx("pick")
	if tid == "spawn":
		cfg["spawn"] = sp
	elif tid == "bell":
		cfg["bell"] = snap20(mp)
	else:
		var plist: Array = cfg["props"]
		if plist.size() >= 10:
			plist.pop_front()
		plist.append({"kind": tid, "p": sp})
	_commit_save()

func _finish_ledge_drag() -> void:
	dragging = false
	var x1 := minf(drag_start.x, drag_cur.x)
	var x2 := maxf(drag_start.x, drag_cur.x)
	var y1 := minf(drag_start.y, drag_cur.y)
	var y2 := maxf(drag_start.y, drag_cur.y)
	if x2 - x1 < 60.0:
		x2 = x1 + 80.0
	if y2 - y1 < 35.0:
		y2 = 960.0 if y1 >= 520.0 else y1 + 40.0
	if y2 > 820.0:
		y2 = 960.0
	cfg["ledges"].append([x1, x2, y1, y2])
	game.sfx("stone")
	_commit_save()

func _erase_at(mp: Vector2) -> void:
	# Erase closest prop first
	var plist: Array = cfg["props"]
	for i in range(plist.size() - 1, -1, -1):
		var p: Vector2 = plist[i]["p"] - Vector2(0, 32)
		if p.distance_to(mp) < 44.0:
			plist.remove_at(i)
			game.sfx("cast")
			_commit_save()
			return
	# Erase ledge containing mp (keep at least 1 ledge!)
	var llist: Array = cfg["ledges"]
	for i in range(llist.size() - 1, -1, -1):
		var l = llist[i]
		if mp.x >= l[0] and mp.x <= l[1] and mp.y >= l[2] and mp.y <= l[3]:
			if llist.size() <= 1:
				game.notify("최소 1개의 지형은 남겨야 해")
				return
			llist.remove_at(i)
			game.sfx("cast")
			_commit_save()
			return

func preview_drag_rect() -> Rect2:
	var x1 := minf(drag_start.x, drag_cur.x)
	var x2 := maxf(drag_start.x, drag_cur.x)
	var y1 := minf(drag_start.y, drag_cur.y)
	var y2 := maxf(drag_start.y, drag_cur.y)
	if x2 - x1 < 60.0:
		x2 = x1 + 80.0
	if y2 - y1 < 35.0:
		y2 = 960.0 if y1 >= 520.0 else y1 + 40.0
	if y2 > 820.0:
		y2 = 960.0
	return Rect2(x1, y1, x2 - x1, y2 - y1)
