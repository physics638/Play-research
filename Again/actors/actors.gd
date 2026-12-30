extends Node2D

const Renderer = preload("res://rooms/environment/paint.gd")
const World = preload("res://systems/simulation/world.gd")
@onready var renderer: Renderer = owner.get_node("World/Environment")
@onready var game = owner

func _draw() -> void:
	if game == null or game.room == null:
		return
	var w: World = game.room
	_draw_past_husks(w)
	_draw_props(w)
	_draw_master(w)
	_draw_people(w)

func _draw_hazy_husk(sp: Vector2, f: float, z: float, alpha_scale: float, wake_x := 0.0) -> void:
	# Hazy, smoky, blurred dark child silhouette reacting downwind to passing movement (NO glowing eyes!)
	var draw_s: float = 92.0 * z
	var dst := Rect2(-draw_s * 0.5, -draw_s * (368.0 / 400.0), draw_s, draw_s)
	var husk_r: Rect2 = renderer._child_cell(0, 0)
	var wx: float = wake_x * 9.0 * z
	renderer._halo(self, sp - Vector2(wx * 0.35, 36.0 * z), 58.0 * z, Color(0.24, 0.28, 0.36), 0.34 * alpha_scale)
	var drift: float = sin(renderer.fog_phase * 1.4 + sp.x * 0.03) * 2.0 * z
	for off in [Vector2(-3.0 * z + drift + wx, -1.5 * z), Vector2(3.0 * z - drift + wx * 0.55, 1.3 * z)]:
		draw_set_transform(sp + off, 0.0, Vector2(f, 1.0))
		draw_texture_rect_region(renderer.CHILD_A, dst, husk_r, Color(0.10, 0.12, 0.16, 0.36 * alpha_scale))
	draw_set_transform(sp + Vector2(wx * 0.2, 0.0), 0.0, Vector2(f, 1.0))
	draw_texture_rect_region(renderer.CHILD_A, dst, husk_r, Color(0.12, 0.14, 0.18, 0.78 * alpha_scale))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_past_husks(w: World) -> void:
	var z: float = game.cam_zoom
	for hk in w.husks:
		if not renderer._on_screen(hk.p, 140.0): continue
		var wake := 0.0
		for b in w.people:
			if not b.spawned or b.dead: continue
			var dx: float = absf(b.p.x - hk.p.x)
			var dy: float = absf(b.p.y - hk.p.y)
			if dx < 110.0 and dy < 85.0:
				wake += clampf(b.v.x / 320.0, -1.0, 1.0) * (1.0 - dx / 110.0)
		var a_sc: float = 0.68 if hk.ambient else 1.0
		_draw_hazy_husk(renderer._to_screen(hk.p), float(hk.face), z, a_sc, clampf(wake, -1.2, 1.2))

func _draw_props(w: World) -> void:
	var z: float = game.cam_zoom
	for pr in w.props:
		if pr.dead or not renderer._on_screen(pr.p, 160.0): continue
		var p: Vector2 = renderer._to_screen(pr.p)
		var sz_w: float = pr.w * 2.5 * z * (1.0 + pr.squash * 0.14)
		var sz_h: float = pr.h * 1.18 * z * (1.0 - pr.squash * 0.12)
		var dst := Rect2(-sz_w * 0.5, -sz_h + 6.0 * z, sz_w, sz_h)
		draw_set_transform(p, pr.angle, Vector2.ONE)
		match pr.kind:
			"stillstone":
				renderer._halo(self, Vector2(0, -sz_h * 0.5), sz_w * 0.72, renderer.ANTIQUE_HALO, 0.28)
				draw_texture_rect_region(renderer.PROPS_DARK, dst, renderer._dark_cell(2, 0), Color(1.24, 1.28, 1.34))
			"orb":
				draw_texture_rect_region(renderer.PROPS_DARK, dst, renderer._dark_cell(1, 0), Color(1.24, 1.22, 1.18))
			"drift":
				draw_texture_rect_region(renderer.PROPS_DARK, dst, renderer._dark_cell(3, 0), Color(1.24, 1.22, 1.18))
			"hover":
				if pr.hover_locked:
					draw_arc(Vector2(0, -sz_h * 0.5), sz_w * 0.56, 0.0, TAU, 28, Color(renderer.PEWTER, 0.54), 1.4, true)
				draw_texture_rect_region(renderer.PROPS_DARK, dst, renderer._dark_cell(0, 1), Color(1.28, 1.34, 1.42))
			"anvil":
				draw_texture_rect_region(renderer.PROPS_DARK, dst, renderer._dark_cell(1, 1), Color(1.26, 1.30, 1.36))
			_:
				if renderer._is_pilot_zone(w.zone_at(pr.p)):
					var cr_s: float = pr.h * 1.42 * z
					draw_texture_rect_region(renderer.pilot_mech_ct, Rect2(-cr_s * 0.5, -cr_s + 8.0 * z, cr_s, cr_s), renderer._pilot_cell(0, 0), Color(0.96, 0.92, 0.88))
				else:
					draw_texture_rect_region(renderer.PROPS_DARK, dst, renderer._dark_cell(0, 0), Color(1.24, 1.22, 1.20))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if pr.strained:
			draw_line(p + Vector2(-sz_w * 0.4, -sz_h - 6.0 * z), p + Vector2(sz_w * 0.4, -sz_h - 6.0 * z), Color(renderer.IRON_CRIMSON, 0.62), 2.0)

func _draw_lantern_bearer_at(gp: Vector2, f: float, walk_v: float, alpha: float) -> void:
	if alpha <= 0.01 or not renderer._on_screen(gp, 240.0): return
	var z: float = game.cam_zoom
	var sp: Vector2 = renderer._to_screen(gp)
	var draw_s: float = 96.0 * z
	var dst := Rect2(-draw_s * 0.5, -draw_s * (368.0 / 400.0), draw_s, draw_s)
	var run_frames := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 1)]
	var ci := 0
	var ri := 0
	var breath_y := 1.0
	if absf(walk_v) > 0.01:
		var rf: Vector2i = run_frames[int(floorf(absf(walk_v) * 4.5)) % run_frames.size()]
		ci = rf.x; ri = rf.y
	else:
		ci = 0; ri = 0
		breath_y = 1.0 + sin(renderer.fog_phase * 1.8) * 0.012
	renderer._halo(self, sp - Vector2(0.0, 38.0 * z), 54.0 * z, Color("9a6a38"), 0.24 * alpha)
	draw_set_transform(sp, 0.0, Vector2(f, breath_y))
	draw_texture_rect_region(renderer.CHILD_A, dst, renderer._child_cell(ci, ri), Color(1.0, 0.94, 0.86, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var lp: Vector2 = sp + Vector2(f * 24.0 * z, -26.0 * z)
	var l_h: float = 28.0 * z
	var l_w: float = l_h * (renderer.pl_lantern.size.x / renderer.pl_lantern.size.y)
	renderer._halo(self, lp, 108.0 * z * (0.94 + 0.06 * sin(renderer.fog_phase * 6.0)), Color("e6a048"), 0.68 * alpha)
	draw_texture_rect_region(renderer.PILGRIM, Rect2(lp.x - l_w * 0.5, lp.y - l_h * 0.45, l_w, l_h), renderer.pl_lantern, Color(1.0, 0.92, 0.78, alpha))

func _draw_master(w: World) -> void:
	# Zone 0 subtle non-spoiler opening: distant Lantern-Bearer stands quietly in the rain mist, then steps back!
	if game.stage == 0 and (game.title_overlay or game.intro_active):
		var m_x: float = 132.0
		var m_a := 0.86
		var m_w := 0.0
		if game.intro_active and game.intro_timer > 1.2:
			var t_out: float = game.intro_timer - 1.2
			m_x = 132.0 - t_out * 44.0
			m_w = t_out * 0.9
			m_a = clampf(0.86 - t_out / 1.8, 0.0, 0.86)
		_draw_lantern_bearer_at(Vector2(m_x, 420.0), 1.0 if (not game.intro_active or game.intro_timer <= 1.2) else -1.0, m_w, m_a)

	# Zone 24 climax: The real Lantern-Bearer waits outside Gate A+B and fades into the silver rain!
	var m_rain_alpha: float = 1.0
	if game.finale_active:
		m_rain_alpha = clampf(1.0 - maxf(0.0, w.master_pos.x - (-420.0)) / 360.0, 0.0, 1.0)
	_draw_lantern_bearer_at(w.master_pos, float(w.master_face), w.master_walk if game.finale_active else 0.0, m_rain_alpha)

func _draw_people(w: World) -> void:
	var z: float = game.cam_zoom
	var ero: float = float(w.cfg.get("erosion", 0.0))
	var draw_s: float = 92.0 * z
	var dst := Rect2(-draw_s * 0.5, -draw_s * (368.0 / 400.0), draw_s, draw_s)

	for i in w.people.size():
		var b = w.people[i]
		if not b.spawned or b.dead or not renderer._on_screen(b.p, 160.0): continue
		var is_live: bool = (i == w.people.size() - 1)
		var p: Vector2 = renderer._to_screen(b.p)
		var f: float = float(b.face)

		var intro_alpha := 1.0
		if game.finale_active and game.finale_petrify > 0.02:
			_draw_hazy_husk(p, f, z, game.finale_petrify)
			if game.finale_petrify >= 0.96:
				continue

		# Crisp solid child protagonist vs darker smoky translucent Echoes!
		var mod_col: Color
		var pet_f: float = game.finale_petrify if game.finale_active else 0.0
		if is_live:
			mod_col = Color(0.98, 0.96, 0.95, intro_alpha).lerp(Color(0.76, 0.78, 0.84, intro_alpha), ero * 0.50)
			if pet_f > 0.01:
				mod_col = mod_col.lerp(Color(0.18, 0.20, 0.24, 0.14), pet_f)
			else:
				renderer._halo(self, p - Vector2(0.0, 36.0 * z), 40.0 * z, Color(0.56, 0.66, 0.76), 0.16 * intro_alpha)
		else:
			var gen_a: float = clampf(0.68 - float(i) * 0.09, 0.44, 0.68)
			mod_col = Color(0.32, 0.38, 0.48, gen_a).lerp(Color(0.16, 0.18, 0.22, 0.16), pet_f)
			renderer._halo(self, p - Vector2(0.0, 36.0 * z), 44.0 * z, Color(0.24, 0.30, 0.38), 0.26 * (1.0 - pet_f * 0.5))

		if (not is_live) and b.diverged:
			var gp_s: Vector2 = renderer._to_screen(b.ghost_p)
			if gp_s.distance_to(p) > 8.0:
				for di in 5:
					var u_d: float = float(di + 1) / 6.0
					draw_circle(p.lerp(gp_s, u_d) - Vector2(0.0, 28.0 * z), 1.8 * z, Color(0.46, 0.52, 0.60, 0.34))

		if b.foot != World.FREE:
			var sh_w: float = (20.0 if b.crouch else 15.0) * z
			draw_colored_polygon(PackedVector2Array([
				p + Vector2(-sh_w, 2.0 * z), p + Vector2(sh_w, 2.0 * z),
				p + Vector2(sh_w * 0.7, 6.0 * z), p + Vector2(-sh_w * 0.7, 6.0 * z),
			]), Color(0.01, 0.012, 0.016, 0.52))

		# Short-lived bounded rewind afterimages (oldest -> newest, hard cap 3, 0.24s decay!)
		if is_live and not renderer.rewind_ghosts.is_empty():
			for g in renderer.rewind_ghosts:
				var a_g: float = pow(clampf(1.0 - float(g["age"]) / 0.24, 0.0, 1.0), 1.6) * 0.44
				if a_g <= 0.01: continue
				var gp_scr: Vector2 = renderer._to_screen(g["p"])
				draw_set_transform(gp_scr + Vector2(0.0, float(g["dy"])), float(g["rot"]), Vector2(float(g["face"]) * float(g["sx"]), float(g["sy"])))
				draw_texture_rect_region(renderer.CHILD_A, dst, renderer._child_cell(int(g["col"]), int(g["row"])), Color(0.56, 0.70, 0.86, a_g))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		var ps: Dictionary = renderer._compute_child_pose(b, is_live, i)
		draw_set_transform(p + Vector2(0.0, float(ps["dy"])), float(ps["rot"]), Vector2(f * float(ps["sx"]), float(ps["sy"])))
		draw_texture_rect_region(renderer.CHILD_A, dst, renderer._child_cell(int(ps["col"]), int(ps["row"])), mod_col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Zone 24 reunion & finale: taut silver filament connecting live player to departing Lantern-Bearer!
		if is_live and w.active_zone == 24 and not game.finale_active:
			var mp_s: Vector2 = renderer._to_screen(w.master_pos - Vector2(0.0, 36.0))
			var pp_s: Vector2 = p - Vector2(0.0, 36.0 * z)
			if mp_s.distance_to(pp_s) < 920.0:
				var f_pts := PackedVector2Array()
				for fi in 10:
					var fu: float = float(fi) / 9.0
					f_pts.append(pp_s.lerp(mp_s, fu) + Vector2(0.0, sin(fu * PI) * (10.0 + sin(renderer.fog_phase * 2.4) * 3.5) * z))
				draw_polyline(f_pts, Color(0.76, 0.82, 0.88, 0.34), 1.4, true)
		elif is_live and game.finale_active and game.finale_petrify < 0.45:
			var mp_f: Vector2 = renderer._to_screen(w.master_pos - Vector2(0.0, 36.0))
			var pp_f: Vector2 = p - Vector2(0.0, 36.0 * z)
			var mid_f: Vector2 = pp_f.lerp(mp_f, 0.5)
			var snap_gap: float = clampf((game.finale_petrify - 0.10) / 0.35, 0.0, 1.0)
			if snap_gap < 0.25:
				draw_line(pp_f, mp_f, Color(0.82, 0.86, 0.92, 0.56), 1.6, true)
			else:
				draw_line(pp_f, mid_f - Vector2(22.0 + snap_gap * 46.0, 8.0 * snap_gap) * z, Color(0.82, 0.86, 0.92, (1.0 - snap_gap) * 0.65), 1.6, true)
				draw_line(mp_f, mid_f + Vector2(22.0 + snap_gap * 46.0, -6.0 * snap_gap) * z, Color(0.82, 0.86, 0.92, (1.0 - snap_gap) * 0.65), 1.6, true)

		if is_live and game.rewinding:
			var pulse_a: float = 0.14 + 0.06 * sin(renderer.fog_phase * 9.0)
			draw_arc(p - Vector2(0, 36.0 * z), 38.0 * z, 0.0, TAU, 36, Color(renderer.PEWTER, pulse_a), 1.0, true)
		elif is_live and game.broken_rewind_flash > 0.01:
			# Snapped rewind thread shards when player desperately presses Shift during finale!
			var bf: float = game.broken_rewind_flash
			for si in 8:
				var ang: float = float(si) * TAU / 8.0 + 0.35
				var r0: float = (18.0 + (1.0 - bf) * 32.0) * z
				var r1: float = r0 + 22.0 * z
				draw_line(p + Vector2(0, -36.0 * z) + Vector2(cos(ang), sin(ang)) * r0, p + Vector2(0, -36.0 * z) + Vector2(cos(ang + 0.14), sin(ang + 0.14)) * r1, Color(0.82, 0.86, 0.92, bf * 0.88), 2.0)
