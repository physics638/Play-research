extends Node2D

const Renderer = preload("res://rooms/environment/paint.gd")
const World = preload("res://systems/simulation/world.gd")
@onready var renderer: Renderer = owner.get_node("World/Environment")
@onready var game = owner

func _draw() -> void:
	if game == null or game.room == null:
		return
	var w: World = game.room
	_draw_bounce_pads(w)
	_draw_plates(w)
	_draw_levers(w)
	_draw_pulleys(w)
	_draw_relic_gates(w)
	_draw_gates(w)
	_draw_bells(w)
	_draw_frozen_ice_sheets(w)

func _draw_bounce_pads(w: World) -> void:
	# 3D Blender Cycles fractured-basalt subterranean steam pressure grate!
	var z: float = game.cam_zoom
	for bp in w.bounce_pads:
		if not renderer._on_screen(Vector2(bp.x, bp.y), 200.0): continue
		var p: Vector2 = renderer._to_screen(Vector2(bp.x, bp.y))
		var vw: float = 112.0 * z
		var vh: float = 82.0 * z
		draw_texture_rect_region(renderer.PROPS_DARK, Rect2(p.x - vw * 0.5, p.y - vh + 11.0 * z, vw, vh), renderer._dark_cell(2, 1), Color(1.26, 1.30, 1.38))
		# Billowing cold pressurized ash-steam plumes rising out of the fractured grate
		for wi in 8:
			var wt: float = fposmod(renderer.fog_phase * 0.92 + float(wi) * 0.125 + bp.x * 0.01, 1.0)
			var wx: float = p.x + sin(wt * TAU * 1.2 + float(wi) * 1.7) * 22.0 * z
			var wy: float = p.y - 16.0 * z - wt * 78.0 * z
			draw_circle(Vector2(wx, wy), (4.5 + wt * 12.0) * z, Color(0.56, 0.62, 0.68, (1.0 - wt) * 0.30))
		if bp.anim > 0.02:
			draw_arc(p - Vector2(0.0, 14.0 * z), (16.0 + (1.0 - bp.anim) * 68.0) * z, PI, TAU, 28, Color(0.74, 0.82, 0.88, bp.anim * 0.72), 2.2, true)
			draw_arc(p - Vector2(0.0, 14.0 * z), (8.0 + (1.0 - bp.anim) * 44.0) * z, PI, TAU, 24, Color(renderer.BRASS_HI, bp.anim * 0.44), 1.3, true)

func _draw_roman_rune(cx: float, cy: float, ch: String, col: Color, lit: bool, z: float, inverted := false) -> void:
	# Carved weathered iron / oxidized-bronze Roman numerals (I, II, III + '!' cross-slash)
	var r_col := Color(col.r, col.g, col.b, 0.96 if lit else 0.56)
	var hh: float = 6.5 * z
	var w_lw: float = maxf(1.2, (2.0 if lit else 1.4) * z)
	var n_bars := 1
	if ch.ends_with(":B"): n_bars = 2
	elif ch.ends_with(":C"): n_bars = 3
	if ch.contains("+"):
		# Interlocking A+B rune: horizontal bar linking twin pillars
		draw_line(Vector2(cx - 8.0 * z, cy), Vector2(cx + 8.0 * z, cy), r_col, w_lw)
		draw_line(Vector2(cx - 4.5 * z, cy - hh), Vector2(cx - 4.5 * z, cy + hh), r_col, w_lw)
		draw_line(Vector2(cx + 4.5 * z, cy - hh), Vector2(cx + 4.5 * z, cy + hh), r_col, w_lw)
	else:
		var sx: float = cx - float(n_bars - 1) * 3.8 * z
		for bi in n_bars:
			var bx: float = sx + float(bi) * 7.6 * z
			draw_line(Vector2(bx, cy - hh), Vector2(bx, cy + hh), r_col, w_lw)
		draw_line(Vector2(sx - 3.6 * z, cy - hh), Vector2(sx + float(n_bars - 1) * 7.6 * z + 3.6 * z, cy - hh), r_col, maxf(1.0, 1.1 * z))
		draw_line(Vector2(sx - 3.6 * z, cy + hh), Vector2(sx + float(n_bars - 1) * 7.6 * z + 3.6 * z, cy + hh), r_col, maxf(1.0, 1.1 * z))
	if inverted:
		draw_line(Vector2(cx - 8.5 * z, cy + hh + 1.0 * z), Vector2(cx + 8.5 * z, cy - hh - 1.0 * z), Color(renderer.IRON_CRIMSON.lightened(0.28), 0.88), maxf(1.4, 1.9 * z))

func _draw_channel_pips(cx: float, cy: float, ch: String, col: Color, lit: bool, z: float) -> void:
	_draw_roman_rune(cx, cy, ch, col, lit, z, false)

func _draw_plates(w: World) -> void:
	var z: float = game.cam_zoom
	for pl in w.plates:
		if not renderer._on_screen(Vector2(pl.x, pl.y), 240.0): continue
		var p: Vector2 = renderer._to_screen(Vector2(pl.x, pl.y))
		var pw: float = pl.w * z
		var ph: float = 16.0 * z
		var col: Color = renderer._ch_color(pl.ch, false)
		var press_off: float = (3.5 if pl.pressed else 0.0) * z
		var is_p_pl: bool = renderer._is_pilot_zone(w.zone_at(Vector2(pl.x, pl.y)))
		if is_p_pl and not pl.ceiling:
			var pm_h: float = maxf(68.0 * z, pw * 0.44)
			draw_texture_rect_region(renderer.pilot_mech_ct, Rect2(p.x - pw * 0.58, p.y - pm_h + 12.0 * z + press_off, pw * 1.16, pm_h), renderer._pilot_cell(1, 1), Color(1.0, 0.96, 0.90) if pl.pressed else Color(0.84, 0.86, 0.90))
		elif pl.ceiling:
			draw_set_transform(p, PI, Vector2.ONE)
			draw_texture_rect_region(renderer.PROPS_DARK, Rect2(-pw * 0.56, -ph * 5.2 + 8.0 * z + press_off, pw * 1.12, ph * 5.2), renderer._dark_cell(1, 2), Color(col.r, col.g, col.b, 0.95).lerp(Color(0.68, 0.70, 0.74), 0.50))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect_region(renderer.PROPS_DARK, Rect2(p.x - pw * 0.56, p.y - ph * 5.2 + 8.0 * z + press_off, pw * 1.12, ph * 5.2), renderer._dark_cell(1, 2), Color(col.r, col.g, col.b, 0.98).lerp(Color(0.70, 0.72, 0.76), 0.52))
		if pl.pressed:
			renderer._halo(self, p + Vector2(0, -6.0 * z if not pl.ceiling else 6.0 * z), 34.0 * z, col, 0.36)
		_draw_channel_pips(p.x, p.y + (24.0 if pl.ceiling else -30.0) * z, pl.ch, col, pl.pressed, z)
		if pl.min_mass >= 1.2:
			renderer._diamond(self, p + Vector2(0.0, (32.0 if pl.ceiling else -34.0) * z), 3.4 * z, col if pl.pressed else Color(col, 0.55), pl.pressed)

func _draw_levers(w: World) -> void:
	var z: float = game.cam_zoom
	for lv in w.levers:
		if not renderer._on_screen(Vector2(lv.x, lv.y), 160.0): continue
		var p: Vector2 = renderer._to_screen(Vector2(lv.x, lv.y))
		var col: Color = renderer.ANTIQUE_HALO if lv.chrono else renderer._ch_color(lv.ch, false)
		if lv.chrono:
			var ring_c := p + Vector2(0, -40.0 * z)
			draw_arc(ring_c, 28.0 * z, 0.0, TAU, 36, Color(renderer.ANTIQUE_HALO, 0.48 if lv.on else 0.24), 1.4, true)
			var pend_a: float = sin(renderer.fog_phase * 2.2) * 0.42
			draw_line(ring_c, ring_c + Vector2(sin(pend_a), cos(pend_a)) * 22.0 * z, Color(renderer.ANTIQUE_HALO, 0.38), 1.1, true)
		var tilt: float = 0.56 if lv.on else -0.56
		var arm_h: float = 52.0 * z
		var arm_w: float = arm_h * (renderer.P_LEVER_ARM.size.x / renderer.P_LEVER_ARM.size.y)
		draw_set_transform(p + Vector2(0, -18.0 * z), tilt, Vector2.ONE)
		draw_texture_rect_region(renderer.PROPS_V7, Rect2(-arm_w * 0.5, -arm_h + 4.0 * z, arm_w, arm_h), renderer.P_LEVER_ARM, Color(col.r, col.g, col.b).lerp(Color.WHITE, 0.25))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var base_h: float = 86.0 * z
		var base_w: float = 86.0 * z
		draw_texture_rect_region(renderer.PROPS_DARK, Rect2(p.x - base_w * 0.5, p.y - base_h + 9.0 * z, base_w, base_h), renderer._dark_cell(2, 2), Color(0.88, 0.88, 0.92))
		if lv.on:
			renderer._halo(self, p + Vector2(sin(tilt) * 38.0 * z, -18.0 * z - cos(tilt) * 38.0 * z), 32.0 * z, col, 0.45)
		_draw_roman_rune(p.x, p.y - 68.0 * z, lv.ch, col, lv.on, z, false)

func _draw_pulleys(w: World) -> void:
	var z: float = game.cam_zoom
	for pu in w.pulleys:
		if not renderer._on_screen(Vector2((pu.lx + pu.rx) * 0.5, (pu.ly + pu.ry) * 0.5), 700.0): continue
		var wheel_y: float = minf(pu.ly, pu.ry) - 260.0
		var wl: Vector2 = renderer._to_screen(Vector2(pu.lx, wheel_y))
		var wr: Vector2 = renderer._to_screen(Vector2(pu.rx, wheel_y))
		var pl: Vector2 = renderer._to_screen(Vector2(pu.lx, pu.surface_y(0, pu.travel)))
		var pr: Vector2 = renderer._to_screen(Vector2(pu.rx, pu.surface_y(1, pu.travel)))
		draw_line(wl, wr, Color(0.24, 0.22, 0.20), 2.8 * z)
		draw_line(wl, pl, Color(0.26, 0.24, 0.22), 2.8 * z)
		draw_line(wr, pr, Color(0.26, 0.24, 0.22), 2.8 * z)
		var ws: float = 64.0 * z
		for wp in [wl, wr]:
			draw_set_transform(wp, pu.travel * 0.018, Vector2.ONE)
			draw_texture_rect_region(renderer.CAST, Rect2(-ws * 0.5, -ws * 0.5, ws, ws), renderer.R_WHEEL, Color(0.86, 0.80, 0.72))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for pp in [pl, pr]:
			draw_texture_rect_region(renderer.CAST, Rect2(pp.x - pu.w * 0.5 * z, pp.y - 2.0 * z, pu.w * z, 34.0 * z), renderer.R_PLATFORM, Color(0.88, 0.84, 0.78))

func _draw_relic_gates(w: World) -> void:
	var z: float = game.cam_zoom
	for rg in w.relic_gates:
		if rg.latched or (not rg.ch.is_empty() and w.channel_active(rg.ch)): continue
		if not renderer._on_screen(Vector2(rg.x, rg.y + rg.h * 0.5), 240.0): continue
		var tl: Vector2 = renderer._to_screen(Vector2(rg.x, rg.y))
		var rw: float = rg.w * z
		var rh: float = rg.h * z
		var col: Color = renderer._ch_color(rg.ch, false) if not rg.ch.is_empty() else renderer.PEWTER
		for bi in 4:
			var bx: float = tl.x + (float(bi) + 0.5) * rw / 4.0
			draw_line(Vector2(bx, tl.y), Vector2(bx, tl.y + rh), Color(col.r, col.g, col.b, 0.44), 2.0 * z)
		draw_rect(Rect2(tl.x, tl.y, rw, 5.0 * z), Color(col, 0.56))
		draw_rect(Rect2(tl.x, tl.y + rh - 5.0 * z, rw, 5.0 * z), Color(col, 0.56))

func _draw_gates(w: World) -> void:
	for gt in w.gates:
		_draw_single_gate(gt, false)

func _draw_single_gate(gt, is_seal: bool) -> void:
	if not renderer._on_screen(Vector2(gt.x, gt.y + gt.h * 0.5), 260.0): return
	var z: float = game.cam_zoom
	var eff_h: float = gt.h * (1.0 - gt.open_t)
	var tl: Vector2 = renderer._to_screen(Vector2(gt.x, gt.y))
	if gt.latched and eff_h < 8.0:
		# Quiet diegetic brass latch wedge showing corridor stays permanently unlocked behind you
		draw_rect(Rect2(tl.x + 6.0 * z, tl.y, (gt.w - 12.0) * z, 6.0 * z), Color(renderer.BRASS, 0.52))
		return
	if eff_h < 6.0: return
	var col: Color = renderer.BRASS_HI if is_seal else renderer._ch_color(gt.ch, gt.inverted)
	var is_p_gt: bool = renderer._is_pilot_zone(game.room.zone_at(Vector2(gt.x + gt.w * 0.5, gt.y + gt.h * 0.5)))
	if is_p_gt:
		var p_src := renderer._pilot_cell(1, 0)
		var s_h: float = 476.0 * clampf(1.0 - gt.open_t, 0.05, 1.0)
		var crop := Rect2(p_src.position.x + 118.0, p_src.position.y + 18.0 + (476.0 - s_h), 276.0, s_h)
		draw_texture_rect_region(renderer.pilot_mech_ct, Rect2(tl.x - 10.0 * z, tl.y, (gt.w + 20.0) * z, eff_h * z + 6.0 * z), crop, Color(0.86, 0.90, 0.96))
	else:
		var dc_g: Rect2 = renderer._dark_cell(3, 2)
		var src_h: float = 344.0 * clampf(1.0 - gt.open_t, 0.04, 1.0)
		var src := Rect2(dc_g.position.x + 112.0, dc_g.position.y + 28.0 + (344.0 - src_h), 176.0, src_h)
		draw_texture_rect_region(renderer.PROPS_DARK, Rect2(tl.x, tl.y, gt.w * z, eff_h * z), src, Color(col.r, col.g, col.b).lerp(Color(0.86, 0.88, 0.92), 0.68))
	if not is_seal:
		_draw_roman_rune(tl.x + gt.w * 0.5 * z, tl.y + maxf(24.0 * z, eff_h * 0.5 * z), gt.ch, col, gt.open_t > 0.3, z, gt.inverted)

func _draw_bells(w: World) -> void:
	var z: float = game.cam_zoom
	for bo in w.bells:
		if bo.seal_gate != null:
			_draw_single_gate(bo.seal_gate, true)
		if not renderer._on_screen(bo.pos, 320.0): continue
		var bp: Vector2 = renderer._to_screen(bo.pos)
		var z_top: float = (w.zone_boxes[bo.zone_id] as Rect2).position.y
		var t_since: float = game.clock - game.struck
		var sway: float = sin(t_since * 11.0) * exp(-t_since * 1.4) * 0.24 if t_since < 3.6 else sin(renderer.fog_phase * 0.7) * 0.015
		draw_line(renderer._to_screen(Vector2(bo.pos.x, z_top)), bp - Vector2(0, 50.0 * z), Color(0.24, 0.22, 0.20), 3.4 * z)
		renderer._halo(self, bp, 130.0 * z, renderer.BRASS_HI if bo.mode == "RESCUE" else renderer.BRASS, 0.44 + (0.36 * exp(-t_since * 2.0) if t_since < 2.2 else 0.0))
		var bsz: float = 114.0 * z
		draw_set_transform(bp - Vector2(0, bsz * 0.42), sway, Vector2.ONE)
		draw_texture_rect_region(renderer.CAST, Rect2(-bsz * 0.5, -bsz * 0.08, bsz, bsz), renderer.R_BELL, Color(0.92, 0.84, 0.70))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if game.seal_pulse_t < 1.8 and bo.broken:
			draw_arc(bp, 48.0 * z + game.seal_pulse_t * 360.0 * z, 0.0, TAU, 64, Color(renderer.BRASS_HI, (1.0 - game.seal_pulse_t / 1.8) * 0.45), 2.0, true)

func _draw_frozen_ice_sheets(w: World) -> void:
	var z: float = game.cam_zoom
	for wb in w.water_basins:
		if not (str(wb["env"]) == "FROST" and w.cycle >= 2): continue
		var arr: Array = wb["water_arr"]
		var wy: float = float(arr[mini(w.cycle, arr.size() - 1)])
		var tl: Vector2 = renderer._to_screen(Vector2(float(wb["x1"]), wy))
		var br: Vector2 = renderer._to_screen(Vector2(float(wb["x2"]), float(wb["y_bot"])))
		if br.x < 0 or tl.x > 1600 or tl.y > 900 or br.y < 0: continue
		draw_rect(Rect2(tl, br - tl), Color(0.11, 0.17, 0.21, 0.82))
		draw_rect(Rect2(tl.x, tl.y, br.x - tl.x, 22.0 * z), Color(0.46, 0.56, 0.62, 0.72))
		draw_line(tl, Vector2(br.x, tl.y), Color(0.76, 0.84, 0.88, 0.70), 2.0)
		var sx: float = tl.x + 24.0 * z
		while sx < br.x - 24.0 * z:
			var dy: float = sin((sx - tl.x) * 0.04) * 5.0 * z
			draw_line(Vector2(sx, tl.y + 16.0 * z + dy), Vector2(sx + 26.0 * z, tl.y + 16.0 * z - dy), Color(0.72, 0.80, 0.84, 0.22), 1.2)
			sx += 58.0 * z
