extends Node2D

const Renderer = preload("res://rooms/environment/paint.gd")
const World = preload("res://systems/simulation/world.gd")
const Campaigns = preload("res://data/campaigns.gd")
@onready var renderer: Renderer = owner.get_node("World/Environment")
@onready var game = owner

func _draw() -> void:
	if game == null or game.room == null:
		return
	var w: World = game.room
	if game.settings_open or game.finale_active or game.paused or (game.title_alpha > 0.02 and game.title_overlay):
		return
	var fg: CanvasItem = self
	_draw_rewind_filament(fg)

	var c := Vector2(52, 52)
	fg.draw_arc(c, 20.0, 0.0, TAU, 48, Color(renderer.BRASS, 0.24), 1.0, true)
	for i in 3:
		var ang: float = -PI * 0.5 + float(i) * TAU / 3.0
		var dot: Vector2 = c + Vector2(cos(ang), sin(ang)) * 20.0
		var act_dot: bool = (i == int(w.cycle))
		var past_dot: bool = (i < int(w.cycle))
		if act_dot: renderer._halo(fg, dot, 14.0, renderer.BRASS, 0.45)
		fg.draw_circle(dot, 3.8 if act_dot else 2.4, renderer.BRASS_HI if act_dot else (renderer.PEWTER if past_dot else Color(renderer.MUTED, 0.28)))

	var v_r := Rect2(1372, 22, 92, 32)
	game.ui_buttons.append({"id": "toggle_vista", "rect": v_r})
	renderer._txt(fg, 1418, 44, "V", 15, renderer.BRASS_HI if (game.vista_zoom_on or v_r.has_point(game.mouse_vp)) else Color(renderer.MUTED, 0.54))
	var e_r := Rect2(1476, 22, 88, 32)
	game.ui_buttons.append({"id": "open_pause", "rect": e_r})
	renderer._txt(fg, 1520, 44, "Esc", 15, renderer.BRASS_HI if e_r.has_point(game.mouse_vp) else Color(renderer.MUTED, 0.54))

	if game.until > game.clock:
		var ta: float = clampf((game.until - game.clock) / 0.4, 0.0, 1.0)
		renderer._txt(fg, 800, 56, str(game.last_msg), 16, Color(renderer.BRASS_HI, ta))

	# Subtle off-screen Great Bell pointer if an un-rung landmark bell is in active zone
	var bo = w.zone_bell(w.active_zone)
	if bo != null and not bo.broken and w.active_zone != 24:
		var b_scr: Vector2 = renderer._to_screen(bo.pos)
		if b_scr.x > 1580.0 or b_scr.x < 20.0:
			renderer._diamond(fg, Vector2(1558.0 if b_scr.x > 1580.0 else 42.0, clampf(b_scr.y, 120.0, 760.0)), 4.5, Color(renderer.BRASS_HI, 0.72))

	_draw_diegetic_key_hints(fg)

func _draw_rewind_filament(fg: CanvasItem) -> void:
	var w: World = game.room
	if game.rewinding and not game.rewound_backup.is_empty():
		var f_trace: Array = game.rewound_backup.get("trace", [])
		var s_idx: int = maxi(0, int(w.tick / 4))
		var pts := PackedVector2Array()
		for ti in range(s_idx, f_trace.size()):
			var fp: Vector2 = f_trace[ti]
			if fp.y < 9000.0:
				pts.append(renderer._to_screen(fp - Vector2(0, 32)))
		if pts.size() >= 2:
			for fi in range(0, pts.size() - 1):
				fg.draw_line(pts[fi], pts[fi + 1], Color(renderer.PEWTER, clampf(1.0 - float(fi) / float(pts.size()), 0.10, 0.48)), 1.6, true)

	if not game.broken_tether.is_empty():
		var b_age: float = game.clock - float(game.broken_tether[0])
		var b_pts: Array = game.broken_tether[1]
		if b_pts.size() >= 2 and b_age < 0.65:
			var s_pts := PackedVector2Array()
			for pt in b_pts: s_pts.append(renderer._to_screen(pt))
			fg.draw_polyline(s_pts, Color(renderer.IVORY, (1.0 - b_age / 0.65) * 0.34), 1.2, true)

	# 점은 화면 픽셀 기준으로 그린다. 확대율이 바뀌어도 크기가 일정하다.
	var dots_alpha: float = game.aim_opacity("dot_opacity")
	if dots_alpha > 0.0 and w.active().carry_kind >= 0 and not game.rewinding and game.snap_coyote <= 0.0:
		var path := w.throw_path(game.aim_direction())
		for i in path.size():
			renderer._draw_aim_dot(fg, renderer._to_screen(path[i]), dots_alpha, float(i) / path.size())

	var snap_v: Vector2 = game.current_snap_candidate()
	if snap_v != Vector2.ZERO:
		var origin := renderer._to_screen(w.active().p - Vector2(0, 34))
		renderer._draw_aim_arrow(fg, origin, snap_v.normalized(), game.aim_opacity("arrow_opacity"))

# 설정 미리보기와 실제 게임이 동일한 그리기 함수를 사용한다.
# 뒤쪽 점은 최대 45% 더 연해진다. 기본값 60% × 0.55 = 약 33%다.
func _key_glyph(fg: CanvasItem, pos: Vector2, key_lbl: String, alpha_scale := 1.0) -> void:
	var p := Vector2(clampf(pos.x, 48.0, 1552.0), clampf(pos.y, 48.0, 852.0))
	var a: float = clampf(0.54 * (0.78 + 0.22 * sin(game.clock * 2.8)) * alpha_scale, 0.0, 0.72)
	var c: Vector2 = p + Vector2(0.0, sin(game.clock * 2.2) * 2.6)
	if key_lbl.length() <= 1:
		fg.draw_arc(c, 14.5, 0.0, TAU, 32, Color(renderer.IVORY, a * 0.62), 1.0, true)
	else:
		var hw: float = maxf(22.0, float(key_lbl.length()) * 5.2 + 9.0)
		fg.draw_line(c + Vector2(-hw, 12), c + Vector2(hw, 12), Color(renderer.IVORY, a * 0.44), 1.0, true)
	fg.draw_string_outline(game.korean, c + Vector2(-60, 5.5), key_lbl, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14, 2, Color(0.01, 0.014, 0.018, a * 0.72))
	fg.draw_string(game.korean, c + Vector2(-60, 5.5), key_lbl, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14, Color(renderer.IVORY, a * 1.15))

func _draw_diegetic_key_hints(fg: CanvasItem) -> void:
	var w: World = game.room
	var a = w.active()
	var a_scr: Vector2 = renderer._to_screen(a.p)
	if game.rewinding or game.snap_coyote > 0.0:
		if game.current_snap_candidate() != Vector2.ZERO and not bool(game.learned.get("snap", false)):
			_key_glyph(fg, a_scr + Vector2(0, -126), game.SNAP_LABELS[game.snap_input()], 1.05)
		if game.rewinding and not game.anchor_active and game.attempts.size() < 3 and not bool(game.learned.get("split", false)) and not game.rewound_backup.is_empty():
			var f_trace: Array = game.rewound_backup.get("trace", [])
			var s_idx: int = maxi(0, int(w.tick / 4))
			var fp_last := Vector2.ZERO
			var has_f := false
			for ti in range(s_idx, f_trace.size()):
				if (f_trace[ti] as Vector2).y < 9000.0:
					fp_last = f_trace[ti]; has_f = true
			if has_f and fp_last.distance_to(a.p) > 58.0:
				_key_glyph(fg, renderer._to_screen(fp_last - Vector2(0, 88)), "R", 1.0)
		return
	if game.running and not a.dead:
		var pickup_label := "좌클릭" if game.mouse_pickup() else "E"
		var gr: Array = w.can_grab_hint(w.people.size() - 1)
		if gr[0] == 2 and not bool(game.learned.get("lever", false)):
			_key_glyph(fg, renderer._to_screen(Vector2(w.levers[gr[1]].x, w.levers[gr[1]].y - 74)), pickup_label)
		elif gr[0] == 0 and not bool(game.learned.get("grab", false)):
			var pr = w.props[gr[1]]
			_key_glyph(fg, renderer._to_screen(Vector2(pr.p.x, pr.p.y - pr.h - 24)), pickup_label)
		elif gr[0] == 1 and not bool(game.learned.get("grab_self", false)):
			_key_glyph(fg, renderer._to_screen(Vector2(w.people[gr[1]].p.x, w.people[gr[1]].p.y - 92)), pickup_label)
	if a.dead:
		_key_glyph(fg, a_scr + Vector2(0, -88), "Shift" if not bool(game.learned.get("rewind", false)) else "R", 1.05)
		return
	if not bool(game.learned.get("anchor", false)) and a.carry_kind == 0 and w.props[a.carry_id].kind == "stillstone":
		_key_glyph(fg, a_scr + Vector2(0, -130), "Shift"); return
	var on_plate := false
	for pl in w.plates:
		if pl.pressed and absf(a.p.x - pl.x) < pl.w * 0.65 and absf(a.p.y - pl.y) < 32.0:
			on_plate = true
	var spawn_gp: Vector2 = World.zone_origin(game.anchor_zone) + (Campaigns.SECTORS[game.anchor_zone]["spawn"] as Vector2)
	if not bool(game.learned.get("move", false)):
		_key_glyph(fg, a_scr + Vector2(-58, -46), "A")
		_key_glyph(fg, a_scr + Vector2(58, -46), "D")
	elif on_plate and not bool(game.learned.get("echo", false)) and game.running and game.attempts.size() < 3:
		_key_glyph(fg, a_scr + Vector2(0, -96), "R")
	elif not bool(game.learned.get("jump", false)):
		_key_glyph(fg, a_scr + Vector2(0, -96), "Space")
	elif not bool(game.learned.get("echo", false)) and game.running and game.attempts.size() < 3:
		if absf(a.p.x - spawn_gp.x) > 180.0 or w.tick > 150:
			_key_glyph(fg, a_scr + Vector2(0, -96), "R")
	elif not bool(game.learned.get("rewind", false)) and game.running and (game.attempts.size() >= 1 or a.v.y > 420.0):
		_key_glyph(fg, a_scr + Vector2(0, -96), "Shift")
