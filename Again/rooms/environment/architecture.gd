extends Node2D

const Renderer = preload("res://rooms/environment/paint.gd")
const World = preload("res://systems/simulation/world.gd")
@onready var renderer: Renderer = owner.get_node("World/Environment")
@onready var game = owner

func _draw() -> void:
	if game == null or game.room == null:
		return
	var w: World = game.room
	_draw_architectural_details(w)

func _draw_architectural_details(w: World) -> void:
	var z: float = game.cam_zoom
	# Zone 0 opening: hand-painted carved stone portcullis seal barrier in front of the child Lantern-Bearer
	var z0_wall_tl: Vector2 = renderer._to_screen(Vector2(190.0, 240.0))
	if z0_wall_tl.x > -120.0 and z0_wall_tl.x < 1720.0 and z0_wall_tl.y < 1000.0 and z0_wall_tl.y > -400.0:
		var ww: float = 72.0 * z
		var wh: float = 186.0 * z
		var z0_src := renderer._pilot_cell(1, 0)
		draw_texture_rect_region(renderer.pilot_mech_ct, Rect2(z0_wall_tl.x - 16.0 * z, z0_wall_tl.y, ww, wh), Rect2(z0_src.position.x + 112.0, z0_src.position.y + 18.0, 288.0, 476.0), Color(0.80, 0.84, 0.90))
		for li in 3:
			var ly_b: float = z0_wall_tl.y + (44.0 + float(li) * 48.0) * z
			renderer._diamond(self, Vector2(z0_wall_tl.x + 20.0 * z, ly_b), 3.4 * z, renderer.BRASS_HI, true)

	# Colossal hanging bronze organ pipes framing Quiet Hall III's Pendulum (Zone 19) & Act IV (Zones 20, 23)
	var organ_banks := [
		[19, 760.0, 0.0, 9, 440.0], [19, 2280.0, 0.0, 9, 440.0],
		[20, 1020.0, 0.0, 7, 360.0], [23, 1280.0, 0.0, 8, 380.0],
	]
	for ob in organ_banks:
		var orig_o: Vector2 = w.zone_boxes[int(ob[0])].position
		var base_ox: float = float(ob[1])
		var base_oy: float = float(ob[2])
		var count_o: int = int(ob[3])
		var max_h: float = float(ob[4])
		if not renderer._on_screen(orig_o + Vector2(base_ox, base_oy + max_h * 0.5), 480.0): continue
		for oi in count_o:
			var frac: float = float(oi) / float(maxi(1, count_o - 1))
			var ph: float = (max_h * (0.58 + 0.42 * sin(frac * PI))) * z
			var px_o: float = base_ox + float(oi - count_o / 2) * 34.0
			var tl_o: Vector2 = renderer._to_screen(orig_o + Vector2(px_o, base_oy))
			var opw: float = 22.0 * z
			draw_rect(Rect2(tl_o.x - opw * 0.5, tl_o.y, opw, ph), Color(0.14, 0.125, 0.105, 0.80))
			draw_line(Vector2(tl_o.x - opw * 0.34, tl_o.y), Vector2(tl_o.x - opw * 0.34, tl_o.y + ph), Color(renderer.BRASS.r, renderer.BRASS.g, renderer.BRASS.b, 0.24), 1.6 * z)
			draw_rect(Rect2(tl_o.x - opw * 0.55, tl_o.y + ph - 26.0 * z, opw * 1.1, 6.0 * z), Color(0.06, 0.055, 0.05, 0.90))

	# Distant cold moonlight rain fissures seeping into Quiet Halls (6, 12, 19) & act landmarks (5, 11, 18, 23)
	var fissures := [
		[5, 1640.0, 480.0], [6, 980.0, 680.0], [6, 3360.0, 680.0],
		[11, 340.0, 680.0], [12, 720.0, 680.0], [12, 2380.0, 680.0],
		[18, 310.0, 680.0], [19, 1520.0, 900.0], [23, 1860.0, 700.0],
	]
	for fs in fissures:
		var zi: int = int(fs[0])
		var orig: Vector2 = w.zone_boxes[zi].position
		var is_quiet_f: bool = (zi in [6, 12, 19])
		var top_gp := orig + Vector2(float(fs[1]), 0.0)
		var bot_gp := orig + Vector2(float(fs[1]), float(fs[2]))
		if not renderer._on_screen((top_gp + bot_gp) * 0.5, 520.0): continue
		var tp: Vector2 = renderer._to_screen(top_gp)
		var bp: Vector2 = renderer._to_screen(bot_gp)
		var f_w_top: float = (28.0 if is_quiet_f else 12.0) * z
		var f_w_bot: float = (135.0 if is_quiet_f else 52.0) * z
		draw_colored_polygon(PackedVector2Array([
			tp + Vector2(-f_w_top, 0.0), tp + Vector2(f_w_top, 0.0),
			bp + Vector2(f_w_bot, 0.0), bp + Vector2(-f_w_bot, 0.0),
		]), Color(0.58, 0.68, 0.78, 0.095 if is_quiet_f else 0.055))
		draw_line(tp, bp, Color(0.72, 0.82, 0.90, 0.14 if is_quiet_f else 0.09), 2.0 * z)
		if is_quiet_f:
			renderer._halo(self, bp, f_w_bot * 0.85, Color(0.60, 0.70, 0.80), 0.18)
			for ri in 12:
				var u_r: float = fposmod(game.clock * (0.85 + renderer._hash01(float(ri) * 4.7) * 0.45) + float(ri) * 0.13, 1.0)
				var rx_f: float = lerpf(tp.x - f_w_top * 0.8, tp.x + f_w_top * 0.8, renderer._hash01(float(ri) * 9.1 + float(zi)))
				var ry_f: float = lerpf(tp.y, bp.y, u_r)
				draw_line(Vector2(rx_f, ry_f), Vector2(rx_f - 2.0, ry_f + 22.0 * z), Color(0.76, 0.84, 0.90, 0.24), 1.0)

	# Colossal moving twin bronze counterweight chains & ascending iron block above Great Bells (5, 11, 18)
	var haul: float = game.bell_chain_pull
	for bo in w.bells:
		if not renderer._on_screen(bo.pos, 720.0): continue
		var vib: float = sin(game.clock * 46.0) * haul * 3.8 * z
		var top_y: float = w.zone_boxes[bo.zone_id].position.y
		var pull_off: float = (1.0 - haul) * 140.0 if (bo.broken and haul > 0.01) else (0.0 if bo.broken else 140.0)
		var scroll_off: float = fposmod(pull_off * 1.4, 24.0)
		for ox in [-34.0, 34.0]:
			var p0: Vector2 = renderer._to_screen(Vector2(bo.pos.x + ox, top_y)) + Vector2(vib, 0.0)
			var p1: Vector2 = renderer._to_screen(Vector2(bo.pos.x + ox, bo.pos.y - 30.0)) + Vector2(vib, 0.0)
			draw_line(p0, p1, Color(0.18, 0.16, 0.14, 0.90), 3.4 * z)
			# Moving forged chain links hauling straight into the ceiling
			var ly_lk: float = p0.y + scroll_off * z
			while ly_lk < p1.y - 8.0 * z:
				draw_rect(Rect2(p0.x - 4.5 * z, ly_lk, 9.0 * z, 11.0 * z), Color(0.32, 0.26, 0.20, 0.92), false, 1.4)
				ly_lk += 24.0 * z
			if haul > 0.05 and bo.broken:
				draw_line(p0, p1, Color(renderer.BRASS_HI, haul * 0.56), 2.0 * z)
		# Heavy bronze counterweight block visibly rising into the upper vault when rung!
		if bo.zone_id in [5, 11, 18]:
			var cw_y_gp: float = top_y + (22.0 + pull_off)
			var cw_p: Vector2 = renderer._to_screen(Vector2(bo.pos.x, cw_y_gp)) + Vector2(vib * 0.5, 0.0)
			var cww: float = 82.0 * z
			var cwh: float = 44.0 * z
			draw_rect(Rect2(cw_p.x - cww * 0.5, cw_p.y, cww, cwh), Color(0.16, 0.14, 0.12, 0.96))
			draw_rect(Rect2(cw_p.x - cww * 0.5, cw_p.y, cww, cwh), Color(renderer.BRASS_HI if haul > 0.05 else renderer.BRASS, 0.45 + haul * 0.45), false, 1.8)
			draw_line(Vector2(cw_p.x - cww * 0.36, cw_p.y + cwh * 0.5), Vector2(cw_p.x + cww * 0.36, cw_p.y + cwh * 0.5), Color(renderer.BRASS, 0.65), 2.0 * z)

	# 3 diegetic seal bars above Zone 24 Gate A+B reflecting Great Bells I (5), II (11), III (18)!
	var z24_g: Array = w.zone_gates(24)
	if not z24_g.is_empty():
		var gt24 = z24_g[0]
		if renderer._on_screen(Vector2(gt24.x, gt24.y), 420.0):
			var bar_c: Vector2 = renderer._to_screen(Vector2(gt24.x + gt24.w * 0.5, gt24.y - 26.0))
			for bi in 3:
				var b_zi: int = [5, 11, 18][bi]
				var b_obj = w.zone_bell(b_zi)
				var rung: bool = (b_obj != null and b_obj.broken)
				var bx: float = bar_c.x + float(bi - 1) * 14.0 * z
				renderer._diamond(self, Vector2(bx, bar_c.y), 4.0 * z, renderer.BRASS_HI if rung else Color(0.32, 0.34, 0.38, 0.55), rung)
