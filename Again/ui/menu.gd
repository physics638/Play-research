extends Node2D

const Renderer = preload("res://rooms/environment/paint.gd")
const Campaigns = preload("res://data/campaigns.gd")
@onready var renderer: Renderer = owner.get_node("World/Environment")
@onready var game = owner

func _draw() -> void:
	_draw_ui_layer(self)

# ==============================================================================
# CRISP DEDICATED UI OVERLAY (CanvasLayer 8, ABOVE Chiaroscuro shader!)
# ==============================================================================
# 매 프레임 보이는 버튼의 클릭 범위만 다시 등록한다. 설정창이 뜨면 뒤의 게임 버튼은 그리지 않는다.
func _draw_ui_layer(fg: CanvasItem) -> void:
	if game == null or game.room == null:
		return
	game.ui_buttons.clear()

	if game.settings_open:
		_draw_settings_modal(fg); return
	if game.finale_active:
		if game.finale_fade > 0.005:
			fg.draw_rect(Rect2(0, 0, 1600, 900), Color(0.0, 0.0, 0.0, game.finale_fade))
		return
	if game.title_alpha > 0.02:
		_draw_title_overlay(fg, game.title_alpha)
		if game.title_overlay: return
	if game.paused:
		_draw_pause_modal(fg); return

func _editorial_item(fg: CanvasItem, id: String, x: float, y: float, label: String, selected := false, sz := 22, alpha := 1.0) -> void:
	var r := Rect2(x - 16, y - sz - 8, 280, sz + 22)
	game.ui_buttons.append({"id": id, "rect": r})
	var act: bool = selected or r.has_point(game.mouse_vp)
	if act:
		fg.draw_line(Vector2(x - 24, y - sz * 0.3), Vector2(x - 6, y - sz * 0.3), Color(renderer.BRASS_HI, alpha), 1.5, true)
		renderer._diamond(fg, Vector2(x - 30, y - sz * 0.3), 3.4, Color(renderer.BRASS_HI, alpha))
	renderer._txt(fg, x + (10.0 if act else 0.0), y, label, sz, Color(renderer.BRASS_HI if act else renderer.IVORY, (0.98 if act else 0.66) * alpha), HORIZONTAL_ALIGNMENT_LEFT, 360.0)

func _hairline_link(fg: CanvasItem, id: String, center: Vector2, label: String, highlight := false, width := 200.0, sz := 19) -> void:
	var r := Rect2(center.x - width * 0.5, center.y - 20, width, 40)
	game.ui_buttons.append({"id": id, "rect": r})
	var act: bool = highlight or r.has_point(game.mouse_vp)
	renderer._txt(fg, center.x, center.y + sz * 0.35, label, sz, renderer.BRASS_HI if act else Color(renderer.IVORY, 0.72))
	var lw: float = width * (0.44 if act else 0.24)
	fg.draw_line(Vector2(center.x - lw, center.y + 18), Vector2(center.x + lw, center.y + 18), Color(renderer.BRASS_HI if act else renderer.BRASS, 0.68 if act else 0.28), 1.2)

func _draw_title_overlay(fg: CanvasItem, a: float) -> void:
	for si in 18:
		var u: float = 1.0 - float(si) / 18.0
		fg.draw_rect(Rect2(float(si) * 32.0, 0, 34.0, 900.0), Color(0.010, 0.014, 0.018, u * u * 0.62 * a))
	renderer._txt(fg, 138, 250, "A   G   A   I   N", 62, Color(renderer.IVORY, a), HORIZONTAL_ALIGNMENT_LEFT, 700.0)
	fg.draw_line(Vector2(138, 276), Vector2(442, 276), Color(renderer.BRASS, 0.46 * a), 1.2)
	renderer._diamond(fg, Vector2(290, 276), 3.4, Color(renderer.BRASS_HI, a))
	if int(game.unlocked_sector) > 0:
		_editorial_item(fg, "title_start", 160.0, 372.0, "이어하기", game.menu_sel == 0, 22, a)
		_editorial_item(fg, "title_new", 160.0, 428.0, "처음부터", game.menu_sel == 1, 21, a)
		_editorial_item(fg, "title_settings", 160.0, 484.0, "설정", game.menu_sel == 2, 21, a)
		_editorial_item(fg, "title_quit", 160.0, 540.0, "종료", game.menu_sel == 3, 21, a)
	else:
		_editorial_item(fg, "title_start", 160.0, 378.0, "시작", game.menu_sel == 0, 22, a)
		_editorial_item(fg, "title_settings", 160.0, 434.0, "설정", game.menu_sel == 1, 21, a)
		_editorial_item(fg, "title_quit", 160.0, 490.0, "종료", game.menu_sel == 2, 21, a)

func _draw_pause_modal(fg: CanvasItem) -> void:
	fg.draw_rect(Rect2(0, 0, 1600, 900), Color(0.012, 0.016, 0.022, 0.86), true)
	fg.draw_line(Vector2(620, 260), Vector2(980, 260), Color(renderer.BRASS, 0.42), 1.2)
	renderer._diamond(fg, Vector2(800, 260), 3.6, renderer.BRASS_HI)
	var n_sec: int = Campaigns.SECTORS.size()
	fg.draw_line(Vector2(430, 336), Vector2(1170, 336), Color(renderer.MUTED, 0.24), 1.2)
	for i in n_sec:
		var dx: float = lerpf(430.0, 1170.0, float(i) / float(n_sec - 1))
		var pt := Vector2(dx, 336)
		var unlocked: bool = (i <= int(game.unlocked_sector))
		var current: bool = (i == int(game.stage))
		var is_bell_lm: bool = (i in renderer.BELL_ZONES)
		if unlocked:
			var hr := Rect2(dx - 14, 316, 28, 40)
			game.ui_buttons.append({"id": "scrub_%d" % i, "rect": hr})
			var hov: bool = hr.has_point(game.mouse_vp)
			if current:
				renderer._halo(fg, pt, 22.0, renderer.BRASS_HI, 0.56); renderer._diamond(fg, pt, 7.6, renderer.BRASS_HI, true)
			elif is_bell_lm:
				renderer._diamond(fg, pt, 5.8 if hov else 4.8, renderer.BRASS_HI if hov else renderer.BRASS, true)
			else:
				fg.draw_circle(pt, 4.8 if hov else 3.2, renderer.BRASS_HI if hov else Color(renderer.IVORY, 0.62))
		else:
			if is_bell_lm: renderer._diamond(fg, pt, 3.8, Color(renderer.MUTED, 0.30), false)
			else: fg.draw_circle(pt, 2.0, Color(renderer.MUTED, 0.22))
	var items := [["pause_resume", "계속하기"], ["pause_restart", "이 구역 초기화"], ["pause_settings", "설정"], ["pause_quit", "종료"]]
	for i in items.size():
		_editorial_item(fg, items[i][0], 722.0, 424.0 + i * 58.0, items[i][1], game.menu_sel == i, 22)

func _draw_setting_bar(fg: CanvasItem, y: float, label: String, val: float, id_dn: String, id_up: String) -> void:
	renderer._txt(fg, 520, y + 6, label, 20, Color(renderer.IVORY, 0.86), HORIZONTAL_ALIGNMENT_LEFT, 200)
	var dn_r := Rect2(720, y - 16, 36, 32)
	game.ui_buttons.append({"id": id_dn, "rect": dn_r})
	renderer._txt(fg, 738, y + 6, "−", 22, renderer.BRASS_HI if dn_r.has_point(game.mouse_vp) else renderer.MUTED)
	fg.draw_line(Vector2(renderer.BAR_LEFT, y), Vector2(renderer.BAR_LEFT + renderer.BAR_WIDTH, y), Color(renderer.MUTED, 0.30), 2.0)
	var fill_x: float = renderer.BAR_LEFT + renderer.BAR_WIDTH * clampf(val, 0.0, 1.0)
	if fill_x > renderer.BAR_LEFT:
		fg.draw_line(Vector2(renderer.BAR_LEFT, y), Vector2(fill_x, y), renderer.BRASS_HI, 2.6)
	renderer._diamond(fg, Vector2(fill_x, y), 5.2, renderer.BRASS_HI)
	var up_r := Rect2(1008, y - 16, 36, 32)
	game.ui_buttons.append({"id": id_up, "rect": up_r})
	renderer._txt(fg, 1026, y + 6, "+", 22, renderer.BRASS_HI if up_r.has_point(game.mouse_vp) else renderer.MUTED)

# 수치와 실제 색상을 나란히 표시해 게임을 재개하지 않고도 농도를 확인할 수 있다.
func _draw_aim_setting(fg: CanvasItem, y: float, label: String, key: String) -> void:
	var alpha: float = game.aim_opacity(key)
	_draw_setting_bar(fg, y, label, alpha, key + "_down", key + "_up")
	game.ui_buttons.append({"id": key, "rect": Rect2(renderer.BAR_LEFT - 6, y - 16, renderer.BAR_WIDTH + 12, 32)})
	renderer._txt(fg, 1090, y + 6, "%d%%" % roundi(alpha * 100), 18, renderer.IVORY, HORIZONTAL_ALIGNMENT_CENTER, 72)
	if key == "arrow_opacity":
		renderer._draw_aim_arrow(fg, Vector2(424, y), Vector2.RIGHT, alpha)
	else:
		for i in 5:
			renderer._draw_aim_dot(fg, Vector2(442 + i * 12, y), alpha, i / 5.0)

# 각 버튼 ID는 room.gd의 execute_ui_action과 연결된다. 표시 문구는 저장된 현재 선택을 읽어 그린다.
func _draw_settings_modal(fg: CanvasItem) -> void:
	fg.draw_rect(Rect2(0, 0, 1600, 900), Color(0.012, 0.016, 0.022, 0.90), true)
	renderer._txt(fg, 800, 100, "설  정", 36, renderer.IVORY)
	fg.draw_line(Vector2(540, 126), Vector2(1060, 126), Color(renderer.BRASS, 0.44), 1.1)
	var st: Dictionary = game.save_state["settings"]
	_draw_setting_bar(fg, 175.0, "효과음", float(st.get("sfx_vol", 0.95)), "sfx_down", "sfx_up")
	_draw_setting_bar(fg, 228.0, "배경음", float(st.get("bgm_vol", 0.90)), "bgm_down", "bgm_up")
	_hairline_link(fg, "toggle_shake", Vector2(800, 288), "화면 흔들림  ·  " + ("켜짐" if bool(st.get("shake_on", true)) else "꺼짐"), false, 280.0, 19)
	_hairline_link(fg, "toggle_fs", Vector2(800, 343), "전체 화면  ·  " + ("켜짐" if get_window().mode == Window.MODE_FULLSCREEN else "꺼짐"), false, 280.0, 19)
	_hairline_link(fg, "toggle_pickup", Vector2(800, 400), "들기 / 레버  ·  " + ("마우스 좌클릭" if game.mouse_pickup() else "E 키"), false, 340.0, 19)
	_hairline_link(fg, "toggle_snap", Vector2(800, 455), "되감기 반발  ·  " + game.SNAP_LABELS[game.snap_input()], false, 360.0, 19)
	renderer._txt(fg, 800, 500, "마우스 조준   ·   좌클릭 던지기   ·   우클릭 내려놓기", 16, renderer.MUTED)
	fg.draw_line(Vector2(480, 527), Vector2(1120, 527), Color(renderer.BRASS, 0.30), 1.0)
	_draw_aim_setting(fg, 568.0, "반발 화살표 불투명도", "arrow_opacity")
	_draw_aim_setting(fg, 623.0, "던지기 점선 불투명도", "dot_opacity")
	_hairline_link(fg, "reset_aim", Vector2(800, 682), "표시 기본값 복원", false, 220.0, 17)
	fg.draw_line(Vector2(480, 720), Vector2(1120, 720), Color(renderer.BRASS, 0.30), 1.0)
	_hairline_link(fg, "reset_progress", Vector2(800, 758), "한 번 더 눌러 초기화 확정" if game.confirm_reset_save else "전체 기록 초기화", false, 280.0, 18)
	_hairline_link(fg, "close_settings", Vector2(800, 820), "돌아가기", true, 160.0, 20)
