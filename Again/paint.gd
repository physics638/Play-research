extends Node2D
# AGAIN — Dark-Chiaroscuro 2.5D Renderer:
# - 6 distinct dark biome themes (Crypt, Clockwork Well, Dusk Bridge, Obsidian Vault, Abyssal Sluice, Eclipse Shrine)
# - Home Screen, Locked 1->6 Chapter Select, Sleek Esc Pause & Settings Modals
# - WYSIWYG Custom Stage Workshop canvas with 3D Cycles stone tiling
# - Contextual In-Game Tutorial callouts & Post-Shift Bullet-Time Trajectory Arc.

const CAST = preload("res://res/cast.png")
const RELICS = preload("res://res/relics.png")
const FG_FRAME = preload("res://res/fg_frame.png")
const LEDGE_TILE = preload("res://res/ledge_tile.png")
const BACKDROPS = [
	preload("res://res/bg_crypt.png"),
	preload("res://res/bg_clockwork.png"),
	preload("res://res/ruins_wind.png"),
	preload("res://res/ruins_shrine.png"),
]
const STAGE_TEX = [
	preload("res://res/stage_0.png"),
	preload("res://res/stage_1.png"),
	preload("res://res/stage_2.png"),
	preload("res://res/stage_3.png"),
	preload("res://res/stage_4.png"),
	preload("res://res/stage_5.png"),
]
const SKY_SHADER = preload("res://sky.gdshader")
const SEA_SHADER = preload("res://sea.gdshader")

const WHITE = Color("f4ecd8")
const MUTED = Color("9aa8b0")
const GOLD = Color("e8b85c")
const GOLD_BRIGHT = Color("ffe08c")
const TEAL = Color("64f2dc")
const PANEL_BG = Color(0.035, 0.055, 0.078, 0.92)
const PANEL_BORDER = Color(0.86, 0.68, 0.36, 0.42)
const BTN_BG = Color(0.065, 0.095, 0.130, 0.88)
const BTN_HOVER = Color(0.145, 0.190, 0.245, 0.96)
const ROPE = Color("483b2a")

const THEMES = [
	{ # 0: Midnight Candlelit Crypt (Stage 1)
		"top": Vector3(0.024, 0.038, 0.058), "mid": Vector3(0.082, 0.118, 0.152), "bot": Vector3(0.038, 0.058, 0.080),
		"sun": Vector3(1.00, 0.68, 0.32), "sun_pos": Vector2(0.68, 0.24), "sun_str": 0.65, "eclipse": 0.0, "stars": 0.18,
		"bg_tint": Color(0.86, 0.88, 0.92, 0.72), "accent": Color("d89b48"),
	},
	{ # 1: Bronze & Copper Clockwork Well (Stage 2)
		"top": Vector3(0.036, 0.030, 0.042), "mid": Vector3(0.125, 0.088, 0.074), "bot": Vector3(0.058, 0.044, 0.048),
		"sun": Vector3(1.00, 0.62, 0.28), "sun_pos": Vector2(0.50, 0.20), "sun_str": 0.72, "eclipse": 0.0, "stars": 0.14,
		"bg_tint": Color(0.95, 0.82, 0.70, 0.76), "accent": Color("e07b42"),
	},
	{ # 2: Stormy Dusk Canyon Bridge (Stage 3)
		"top": Vector3(0.045, 0.042, 0.088), "mid": Vector3(0.175, 0.118, 0.165), "bot": Vector3(0.072, 0.068, 0.110),
		"sun": Vector3(0.98, 0.56, 0.44), "sun_pos": Vector2(0.62, 0.30), "sun_str": 0.78, "eclipse": 0.0, "stars": 0.32,
		"bg_tint": Color(0.88, 0.78, 0.88, 0.76), "accent": Color("d96b68"),
	},
	{ # 3: Gilded Obsidian Vault (Stage 4)
		"top": Vector3(0.020, 0.024, 0.040), "mid": Vector3(0.075, 0.082, 0.122), "bot": Vector3(0.035, 0.040, 0.065),
		"sun": Vector3(1.00, 0.80, 0.42), "sun_pos": Vector2(0.72, 0.24), "sun_str": 0.62, "eclipse": 0.0, "stars": 0.22,
		"bg_tint": Color(0.78, 0.82, 0.96, 0.68), "accent": Color("f0c465"),
	},
	{ # 4: Bioluminescent Abyssal Sluice (Stage 5)
		"top": Vector3(0.018, 0.052, 0.072), "mid": Vector3(0.065, 0.168, 0.185), "bot": Vector3(0.028, 0.095, 0.118),
		"sun": Vector3(0.55, 0.96, 0.86), "sun_pos": Vector2(0.64, 0.22), "sun_str": 0.58, "eclipse": 0.0, "stars": 0.28,
		"bg_tint": Color(0.68, 0.96, 0.94, 0.72), "accent": Color("54ebd6"),
	},
	{ # 5: Black-Sun Eclipse Sanctuary (Stage 6 Finale)
		"top": Vector3(0.028, 0.018, 0.062), "mid": Vector3(0.115, 0.072, 0.185), "bot": Vector3(0.048, 0.035, 0.098),
		"sun": Vector3(1.00, 0.72, 0.46), "sun_pos": Vector2(0.637, 0.272), "sun_str": 0.96, "eclipse": 1.0, "stars": 0.75,
		"bg_tint": Color(0.84, 0.76, 1.05, 0.82), "accent": Color("c58ef5"),
	},
]

var game
var w
var t := 0.0
var sky_rect: ColorRect
var sea_rect: ColorRect
var hud: Node2D
var echo_tex: ImageTexture
var cinema_bar := 0.0

func _make_rect(shader, y: float, h: float) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = Vector2(0, y)
	rect.size = Vector2(1600, h)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = ShaderMaterial.new()
	rect.material.shader = shader
	add_child(rect)
	return rect

func _ready() -> void:
	game = get_parent()
	sky_rect = _make_rect(SKY_SHADER, 0, 900)
	sky_rect.show_behind_parent = true
	sea_rect = _make_rect(SEA_SHADER, 940, 20)
	hud = Node2D.new()
	add_child(hud)
	hud.draw.connect(_draw_hud)
	var source: Image = CAST.get_image()
	if source.is_compressed():
		source.decompress()
	for y in source.get_height():
		for x in range(1210, source.get_width()):
			var c: Color = source.get_pixel(x, y)
			if c.a < 0.01:
				continue
			var k: float = c.r * 0.43 + c.g * 0.39 + c.b * 0.18
			source.set_pixel(x, y, Color(k * 0.58, k * 1.15 + 0.16, k * 1.20 + 0.22, c.a * 0.88))
	echo_tex = ImageTexture.create_from_image(source)

func _cur_world():
	if game.replaying and game.replay_world != null:
		return game.replay_world
	return game.room

func _active_cfg() -> Dictionary:
	if game.mode == "EDITOR":
		return game.editor.cfg
	if game.mode in ["HOME", "CHAPTERS"]:
		return game.room.STAGES[5 if game.unlocked >= 5 else 0]
	return _cur_world().cfg

func _process(delta: float) -> void:
	if game == null or game.room == null:
		return
	position = game.cam_offset
	cinema_bar = lerpf(cinema_bar, 1.0 if game.replaying else 0.0, minf(1.0, delta * 7.0))

	var wy: float = game.water_vis_y
	if game.mode in ["HOME", "CHAPTERS"]:
		wy = 835.0
	sea_rect.visible = (wy < 898.0)
	sea_rect.position.y = wy - 4.0
	sea_rect.size.y = maxf(20.0, 912.0 - wy)

	var cfg := _active_cfg()
	var th_idx := clampi(int(cfg.get("theme", 0)), 0, THEMES.size() - 1)
	if game.mode in ["HOME", "CHAPTERS"]:
		th_idx = 5 if game.unlocked >= 4 else 0
	var th: Dictionary = THEMES[th_idx]
	var mat: ShaderMaterial = sky_rect.material
	mat.set_shader_parameter("sky_top", th["top"])
	mat.set_shader_parameter("sky_mid", th["mid"])
	mat.set_shader_parameter("sky_bot", th["bot"])
	mat.set_shader_parameter("sun_col", th["sun"])
	mat.set_shader_parameter("sun_pos", th["sun_pos"])
	mat.set_shader_parameter("sun_strength", th["sun_str"])
	mat.set_shader_parameter("eclipse_mode", th["eclipse"])
	mat.set_shader_parameter("wind_fx", game.wind_vis)
	mat.set_shader_parameter("star_fx", float(th["stars"]) + game.low_g_vis * 0.45)
	mat.set_shader_parameter("vignette", 0.62 if game.mode in ["HOME", "CHAPTERS"] else 0.48)
	queue_redraw()
	hud.queue_redraw()

func _part(src: Rect2, dst: Rect2, tint := Color.WHITE, echo := false) -> void:
	draw_texture_rect_region(echo_tex if echo else CAST, dst, src, tint)

func _relic(cell: int, dst: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(RELICS, dst, Rect2(cell * 360.0, 0.0, 360.0, 360.0), tint)

func _halo(at: Vector2, r: float, col: Color, intensity: float) -> void:
	for i in range(12, 0, -1):
		draw_circle(at, r * i / 12.0, Color(col, intensity * (13 - i) / 80.0))

func _draw() -> void:
	if game == null or game.room == null:
		return
	t = game.clock
	if game.mode in ["HOME", "CHAPTERS"]:
		_draw_home_scene()
		return
	if game.mode == "EDITOR":
		_draw_editor_scene()
		return

	w = _cur_world()
	var cfg: Dictionary = w.cfg
	var env: String = cfg["env"]
	var th_idx := clampi(int(cfg.get("theme", 0)), 0, THEMES.size() - 1)
	var th: Dictionary = THEMES[th_idx]
	var act = w.active()
	var parallax_x = clampf((act.p.x - 800.0) * 0.014, -14.0, 14.0)

	var bg_idx := clampi(int(cfg.get("backdrop", 0)), 0, BACKDROPS.size() - 1)
	draw_texture_rect(BACKDROPS[bg_idx], Rect2(-16.0 - parallax_x + sin(t * 0.20) * 3.0, 0.0, 1632.0, 900.0), false, th["bg_tint"])

	_draw_ambient_motes(env, th["accent"])
	if env == "WIND":
		_draw_wind_machinery()

	# Campaign uses sculpted Blender stage render; Custom Stage uses 3D Blender ledge_tile!
	if w.is_custom:
		_draw_tiled_ledges(cfg["ledges"], th["accent"])
	else:
		draw_texture_rect(STAGE_TEX[w.stage], Rect2(0, 0, 1600, 900), false)

	if env == "TIDE":
		_draw_tide_guides()
	if env != "CALM":
		_draw_cycle_dial(env)
	if cfg["has_pulley"]:
		_rig()
	_bell_at(w.bell, w.win, cfg["bell_mode"])
	if env == "WIND" and game.wind_vis > 0.05:
		_draw_wind_ribbons()

	_draw_rewind_tether()
	_draw_divergence_ghosts()

	for i in w.people.size():
		_doll(i)
	for p_idx in w.props.size():
		_draw_prop(p_idx)

	if game.rewinding and game.anchor_active:
		_draw_stasis_dome()

	if t - game.lantern_guide < 1.6 and w.people.size() > 0 and not w.people[0].dead:
		var k = 1.0 - (t - game.lantern_guide) / 1.6
		var a_pt: Vector2 = w.bell
		var b_pt: Vector2 = w.people[0].p - Vector2(0, 40)
		var mid = (a_pt + b_pt) * 0.5 + Vector2(0, -90)
		for step_i in 18:
			var u = float(step_i) / 17.0
			var pt = a_pt.lerp(mid, u).lerp(mid.lerp(b_pt, u), u)
			draw_circle(pt, 4.5 * k, Color(GOLD, 0.85 * k))

	_draw_splashes()
	draw_texture_rect(FG_FRAME, Rect2(-18.0 + parallax_x * 1.8, 0.0, 1636.0, 900.0), false, Color(1, 1, 1, 0.92))

	if t - game.reset_time < 0.52:
		var k = (t - game.reset_time) / 0.52
		draw_arc(cfg["spawn"] - Vector2(0, 24), 30.0 + 480.0 * k, 0.0, TAU, 96, Color(0.82, 1.0, 0.96, 0.55 * (1.0 - k)), 4.5, true)
	if game.rewinding:
		var wash = Color(0.05, 0.48, 0.58, 0.16) if not game.anchor_active else Color(0.10, 0.36, 0.52, 0.20)
		draw_rect(Rect2(0, 0, 1600, 900), wash)
	elif game.snap_coyote > 0.0:
		# Subtle golden slow-mo bullet-time shimmer!
		var ck = clampf(game.snap_coyote / 0.38, 0.0, 1.0)
		draw_rect(Rect2(0, 0, 1600, 900), Color(0.95, 0.76, 0.32, 0.08 * ck))

func _draw_home_scene() -> void:
	# Moody dark sanctuary diorama living behind Home & Chapter Select!
	var bg_i := 3 if game.unlocked >= 4 else 0
	draw_texture_rect(BACKDROPS[bg_i], Rect2(-8.0 + sin(t * 0.18) * 5.0, 0.0, 1616.0, 900.0), false, Color(0.72, 0.76, 0.88, 0.68))
	_draw_ambient_motes("GRAVITY" if bg_i == 3 else "CALM", GOLD)
	# Silhouette stone plinth on right with swaying Golden Bell & resting wanderer + lantern!
	_draw_tiled_ledges([[940.0, 1620.0, 640.0, 960.0], [-20.0, 520.0, 720.0, 960.0]], GOLD)
	_bell_at(Vector2(1260, 410), false, "RESCUE")
	# Resting hero + warm flickering lantern on the right stone ledge
	var hp := Vector2(1090, 640)
	_halo(hp - Vector2(-34, 34), 195.0, Color("ffb84d"), 0.82 + 0.14 * sin(t * 3.8))
	draw_set_transform(hp, 0.0, Vector2(1, 0.18))
	draw_circle(Vector2.ZERO, 28.0, Color("000c1490"))
	draw_set_transform(hp, 0.0, Vector2.ONE)
	var flap := sin(t * 3.5) * 3.5
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10, -39), Vector2(-25, -36 + flap * 0.3),
		Vector2(-46, -38 + flap), Vector2(-40, -31 + flap),
		Vector2(-48, -27 + flap), Vector2(-25, -26 + flap * 0.3), Vector2(-9, -30)
	]), Color("c92f16"))
	for q in [-1, 1]:
		_part(Rect2(1625, 750, 147, 270), Rect2(q * 8 - 6, -25, 14, 26))
	_part(Rect2(1235, 444, 288, 260), Rect2(-23, -43, 46, 35))
	_part(Rect2(1610, 449, 115, 254), Rect2(6, -32, 12, 25))
	var head := hp + Vector2(0, -53.0 + sin(t * 2.2) * 1.2)
	draw_set_transform(head, 0.03 * sin(t * 1.4), Vector2.ONE)
	_part(Rect2(1236, 12, 370, 370), Rect2(-29, -31, 58, 58))
	if fposmod(t, 4.2) > 4.08:
		draw_rect(Rect2(1, -5, 17, 6), Color("0e1921"))
	draw_set_transform(Vector2.ZERO)
	_relic(3, Rect2(hp.x + 28, hp.y - 54, 48, 54))
	draw_texture_rect(FG_FRAME, Rect2(0, 0, 1600, 900), false, Color(1, 1, 1, 0.95))

func _draw_tiled_ledges(ledges: Array, accent_col: Color) -> void:
	for l in ledges:
		var x1 := float(l[0])
		var x2 := float(l[1])
		var y1 := float(l[2])
		var y2 := float(l[3])
		var rw := maxf(20.0, x2 - x1)
		var rh := maxf(20.0, y2 - y1)
		# Dark stone core fill + 3D Blender tiled stone slices
		draw_rect(Rect2(x1, y1 + 6, rw, rh - 6), Color("0b141c"))
		var cx := x1
		while cx < x2 - 0.5:
			var sw := minf(192.0, x2 - cx)
			var cy := y1
			while cy < y2 - 0.5:
				var sh := minf(192.0, y2 - cy)
				var src_y := 0.0 if cy == y1 else 44.0
				var src_h := minf(256.0 - src_y, sh * 1.33)
				draw_texture_rect_region(LEDGE_TILE, Rect2(cx, cy, sw, sh), Rect2(0, src_y, sw * 1.33, src_h))
				cy += sh
			cx += sw
		draw_line(Vector2(x1, y1 + 2), Vector2(x2, y1 + 2), Color(accent_col, 0.36), 2.5, true)
		draw_rect(Rect2(x1, y1, rw, rh), Color(0.03, 0.06, 0.09, 0.55), false, 2.0)

func _draw_editor_scene() -> void:
	var ed = game.editor
	var cfg: Dictionary = ed.cfg
	var th_idx := clampi(int(cfg.get("theme", 0)), 0, THEMES.size() - 1)
	var th: Dictionary = THEMES[th_idx]
	var bg_idx := clampi(int(cfg.get("backdrop", 0)), 0, BACKDROPS.size() - 1)
	draw_texture_rect(BACKDROPS[bg_idx], Rect2(0, 0, 1600, 900), false, th["bg_tint"])

	# Subtle 20px architectural blueprint grid
	for gx in range(0, 1601, 40):
		draw_line(Vector2(gx, 64), Vector2(gx, 836), Color(1, 1, 1, 0.045), 1.0)
	for gy in range(80, 836, 40):
		draw_line(Vector2(0, gy), Vector2(1600, gy), Color(1, 1, 1, 0.045), 1.0)

	_draw_tiled_ledges(cfg["ledges"], th["accent"])
	if cfg.get("has_pulley", false):
		for i in 2:
			var lx := 230.0 if i == 0 else 870.0
			var ly := 445.0 if i == 0 else 700.0
			_rope(Vector2(lx, 115), Vector2(lx, ly - 83), 6.0)
			_part(Rect2(23, 443, 950, 151), Rect2(lx - 108, ly - 3, 216, 35))

	# Draw Spawn marker
	var sp: Vector2 = cfg["spawn"]
	_halo(sp - Vector2(0, 34), 68.0, TEAL, 0.42)
	_part(Rect2(1235, 444, 288, 260), Rect2(sp.x - 22, sp.y - 43, 44, 34))
	_part(Rect2(1236, 12, 370, 370), Rect2(sp.x - 27, sp.y - 82, 54, 54))

	# Draw Bell
	_bell_at(cfg["bell"], false, cfg.get("bell_mode", "ANY"))

	# Draw Props
	for pr in cfg["props"]:
		var p: Vector2 = pr["p"] - Vector2(0, 32)
		match pr["kind"]:
			"stillstone": _relic(0, Rect2(p.x - 55, p.y - 55, 110, 110))
			"orb": _relic(1, Rect2(p.x - 49, p.y - 49, 98, 98))
			"drift": _relic(2, Rect2(p.x - 60, p.y - 56, 120, 112))
			_: _part(Rect2(842, 43, 308, 293), Rect2(p.x - 34, p.y - 33, 68, 66))

	# Drag ledge preview or cursor snap preview
	if ed.dragging:
		var r: Rect2 = ed.preview_drag_rect()
		draw_rect(r, Color(GOLD, 0.22), true)
		draw_rect(r, GOLD, false, 2.5)
	elif ed.hover_pos.y >= 66.0 and ed.hover_pos.y <= 834.0:
		var cp: Vector2 = ed.snap20(ed.hover_pos)
		draw_arc(cp, 10.0, 0.0, TAU, 24, Color(GOLD, 0.65), 2.0, true)

func _draw_ambient_motes(env: String, accent: Color) -> void:
	for i in 52:
		var mx: float
		var my: float
		if env == "GRAVITY" and game.low_g_vis > 0.1:
			mx = fposmod(i * 279.62 + sin(t * 0.7 + i) * 18.0, 1600.0)
			my = fposmod(i * 143.82 - t * 36.0 * game.low_g_vis, 820.0)
			draw_circle(Vector2(mx, my), 1.7 + 1.0 * cos(t * 2.0 + i), Color(accent, 0.55))
		else:
			var sx = 7.0 + game.wind_vis * 110.0
			mx = fposmod(i * 279.62 + t * sx, 1600.0)
			my = fposmod(i * 143.82 - t * 6.0, 820.0) + 10.0 * sin(t + i)
			draw_circle(Vector2(mx, my), 1.4 + 0.8 * cos(t + i), Color(accent, 0.38))

func _draw_rewind_tether() -> void:
	var active_trail: Array = game.rewind_trail if (game.rewinding and not game.anchor_active) else (game.snap_coyote_trail if game.snap_coyote > 0.0 else [])
	var snap_v: Vector2 = game.current_snap_candidate()
	var charged := (snap_v != Vector2.ZERO)

	if active_trail.size() >= 2:
		var pts := PackedVector2Array(active_trail)
		var col := GOLD_BRIGHT if charged else TEAL
		draw_polyline(pts, Color(col, 0.75 if charged else 0.45), 6.5 if charged else 3.5, true)
		draw_polyline(pts, Color(WHITE, 0.85), 2.2, true)

	# Glowing Golden Bullet-Time Launch Trajectory Arc (both DURING Shift and 0.38s AFTER Shift!)
	if charged and (game.rewinding or game.snap_coyote > 0.0):
		var p0: Vector2 = w.active().p - Vector2(0, 32)
		_halo(p0, 76.0, GOLD, 0.58)
		draw_arc(p0, 44.0 + sin(t * 14.0) * 3.0, 0.0, TAU, 48, Color(GOLD_BRIGHT, 0.9), 2.8, true)
		for step_i in range(1, 13):
			var dt_s = float(step_i) * 0.055
			var pt = p0 + snap_v * dt_s + Vector2(0, 0.5 * w.gravity * dt_s * dt_s)
			var alpha = (1.0 - float(step_i) / 13.5) * 0.92
			draw_circle(pt, 5.4 * (1.0 - float(step_i) / 18.0), Color(GOLD_BRIGHT, alpha))

	if not game.broken_tether.is_empty():
		var age = t - game.broken_tether[0]
		var d = clampf(age / 0.65, 0.0, 1.0)
		var trail: Array = game.broken_tether[1]
		for i in trail.size():
			var pt: Vector2 = trail[i]
			var drift = Vector2.from_angle(i * 1.9 + 0.5) * (95.0 * d) + Vector2(0, 120.0 * d * d)
			draw_circle(pt + drift, (4.5 - d * 3.5), Color(GOLD_BRIGHT, (1.0 - d) * 0.9))

func _draw_stasis_dome() -> void:
	var c: Vector2 = game.anchor_player_p - Vector2(0, 38)
	_halo(c, 136.0, GOLD, 0.50 + 0.08 * sin(t * 7.0))
	draw_arc(c, 92.0 + sin(t * 5.0) * 3.0, 0.0, TAU, 64, Color(GOLD_BRIGHT, 0.90), 3.2, true)
	draw_arc(c, 74.0, t * 1.8, t * 1.8 + PI * 1.4, 48, Color(WHITE, 0.72), 2.0, true)
	draw_arc(c, 108.0, -t * 1.2, -t * 1.2 + PI * 1.1, 48, Color(GOLD, 0.45), 1.8, true)

func _draw_wind_machinery() -> void:
	var spin_rate = 0.25 + game.wind_vis * 2.6
	for pos in [Vector2(630, 560), Vector2(870, 520), Vector2(750, 320)]:
		var sz = 170.0 if pos.y > 400.0 else 130.0
		draw_line(pos, Vector2(pos.x, 760), Color("0e1d24b8"), 12.0, true)
		draw_set_transform(pos, t * spin_rate * (1.0 if pos.x < 760.0 else -1.15))
		_relic(4, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), Color(0.92, 0.95, 0.94, 0.85))
		draw_set_transform(Vector2.ZERO)

func _draw_wind_ribbons() -> void:
	var up_a = clampf(game.wind_vis, 0.0, 1.0)
	for i in 12:
		var x = 528.0 + i * 41.0
		var phase = fposmod(t * 250.0 + i * 79.0, 385.0)
		var y0 = 735.0 - phase
		var y1 = y0 - 72.0
		var fade = sin(clampf(phase / 385.0, 0.0, 1.0) * PI) * up_a
		var pts := PackedVector2Array()
		for k in 6:
			var u = float(k) / 5.0
			pts.append(Vector2(x + sin(t * 6.0 + i + u * 4.0) * 7.0, lerpf(y0, y1, u)))
		draw_polyline(pts, Color(0.75, 1.0, 0.95, 0.44 * fade), 2.8, true)
	var gale_a = clampf(game.wind_vis - 1.0, 0.0, 1.0)
	if gale_a > 0.02:
		for i in 9:
			var y = 135.0 + i * 24.0
			var phase = fposmod(t * 580.0 + i * 167.0, 1300.0)
			var x0 = 260.0 + phase
			var fade = sin(clampf(phase / 1300.0, 0.0, 1.0) * PI) * gale_a
			var pts := PackedVector2Array()
			for k in 6:
				var u = float(k) / 5.0
				pts.append(Vector2(x0 + u * 125.0, y + sin(t * 9.0 + i + u * 3.5) * 4.5))
			draw_polyline(pts, Color(1.0, 0.90, 0.58, 0.56 * fade), 3.4, true)

func _draw_tide_guides() -> void:
	for lv in [[585.0, 1], [465.0, 2]]:
		var y: float = lv[0]
		var col = Color(TEAL, 0.58 if w.cycle >= lv[1] else 0.22)
		for seg in range(410, 1085, 36):
			draw_line(Vector2(seg, y), Vector2(seg + 18, y), col, 2.0, true)

func _draw_cycle_dial(env: String) -> void:
	var origin = Vector2(96, 62)
	for i in 3:
		var cx = origin.x + i * 44.0
		var is_cur = (i == w.cycle)
		var is_past = (i < w.cycle)
		var r = 13.0 if is_cur else 9.0
		var col = GOLD if is_cur else (Color(TEAL, 0.65) if is_past else Color(WHITE, 0.26))
		if is_cur:
			_halo(Vector2(cx, origin.y), 26.0, GOLD, 0.48)
		draw_arc(Vector2(cx, origin.y), r, 0.0, TAU, 32, col, 2.6 if is_cur else 1.8, true)
		if is_cur or is_past:
			draw_circle(Vector2(cx, origin.y), r * 0.46, col)
		if i < 2:
			draw_line(Vector2(cx + r + 3.0, origin.y), Vector2(cx + 44.0 - 11.0, origin.y), Color(WHITE, 0.24), 1.6, true)
	var gx = origin.x + 142.0
	var gy = origin.y
	if env == "TIDE":
		var pts := PackedVector2Array()
		for k in 9:
			pts.append(Vector2(gx + k * 4.5, gy + sin(t * 3.0 + k * 0.9) * 4.0))
		draw_polyline(pts, TEAL, 2.4, true)
	elif env == "WIND":
		for row in [-5.0, 3.0]:
			draw_line(Vector2(gx, gy + row), Vector2(gx + 26.0, gy + row), Color(GOLD, 0.85), 2.2, true)
		draw_arc(Vector2(gx + 26.0, gy - 8.0), 5.0, -PI * 0.5, PI * 0.6, 16, Color(GOLD, 0.85), 2.2, true)
	elif env == "GRAVITY":
		draw_arc(Vector2(gx + 14.0, gy), 9.0, 0.4, TAU - 0.8, 24, Color(0.88, 0.80, 1.0, 0.92), 2.5, true)

func _rope(a: Vector2, b: Vector2, d: float) -> void:
	draw_line(a, b, ROPE, d, true)
	draw_line(a - Vector2(1, 1), b - Vector2(1, 1), Color("d9b875"), d * 0.30, true)

func _rig() -> void:
	_rope(Vector2(261, 84), Vector2(839, 84), 7.0)
	for i in 2:
		var x = w.centre(i)
		var y = w.surface(i, w.travel)
		var hub = Vector2(261.0 if i == 0 else 839.0, 115.0)
		_rope(Vector2(x, 115.0), Vector2(x, y - 83.0), 7.0)
		draw_line(hub, Vector2(hub.x, -5.0), Color("11232b"), 15.0, true)
		draw_line(hub + Vector2(4, 0), Vector2(hub.x + 4.0, -5.0), Color("3a5659"), 3.0, true)
		draw_set_transform(hub, -w.travel / 31.0)
		_part(Rect2(482, 26, 296, 296), Rect2(-38, -38, 76, 76))
		draw_set_transform(Vector2.ZERO)
		for q in [-1, 1]:
			_rope(Vector2(x, y - 83.0), Vector2(x + q * 88.0, y + 5.0), 5.0)
		draw_circle(Vector2(x, y - 83.0), 9.0, ROPE)
		draw_circle(Vector2(x, y - 83.0), 5.0, Color("f3c170"))
		if i == 1:
			draw_rect(Rect2(x - 69, y + 22, 138, 28), Color("0d1e26"))
			draw_rect(Rect2(x - 62, y + 30, 124, 15), Color("28434a"))
		_part(Rect2(23, 443, 950, 151), Rect2(x - 108, y - 3, 216, 35))
		var mass = w.right_load if i == 1 else w.left_load
		if mass > 0.05:
			draw_line(Vector2(x - 103, y + 1), Vector2(x + 103, y + 1), Color("ffcf60"), 5.0, true)
			var pips = clampi(ceili(mass), 1, 5)
			for k in pips:
				draw_circle(Vector2(x + 15.0 * (k - (pips - 1) * 0.5), y + 17.0), 3.6, WHITE)

func _bell_at(bell_pos: Vector2, is_win: bool, mode: String) -> void:
	var age = t - game.struck
	var theta = 0.49 * sin(age * 10.0) * exp(-age) if is_win else 0.025 * sin(t * 1.3 + game.wind_vis * 2.0) * (1.0 + game.wind_vis * 1.4)
	var glow_col = Color("ffbc4c") if mode == "RESCUE" else Color("ffe28a")
	_halo(bell_pos, 188.0, glow_col, 0.78)
	var at = bell_pos - Vector2(0, 99)
	_rope(Vector2(at.x, -20.0), at + Vector2(0, 18), 9.0)
	draw_set_transform(at, theta)
	draw_line(Vector2(0, 86), Vector2(0, 140), Color("653916"), 7.0)
	draw_circle(Vector2(0, 139), 12.0, Color("914424"))
	draw_circle(Vector2(2, 137), 9.0, Color("ffc457"))
	_part(Rect2(43, 11, 364, 358), Rect2(-62, 5, 124, 122), Color(1.15, 1.03, 0.85))
	if mode == "RESCUE":
		_relic(3, Rect2(-22, 54, 44, 44), Color(1.1, 1.05, 0.92))
	draw_set_transform(Vector2.ZERO)
	if is_win:
		for i in 3:
			var k = age - i * 0.33
			if k >= 0.0 and k < 2.6:
				draw_arc(bell_pos, 65.0 + 432.0 * k, 0.0, TAU, 160, Color(WHITE, 0.85 - k * 0.32), maxf(1.0, 6.0 - k * 1.6), true)

func _draw_prop(idx: int) -> void:
	var pr = w.props[idx]
	if pr.dead:
		return
	var center = pr.p - Vector2(0, pr.h * 0.5)
	var sq = pr.squash
	var bob = sin(t * 3.8 + idx * 1.7) * 2.5 if pr.foot == w.WATER_SURF else 0.0
	var shudder = Vector2(sin(t * 48.0) * 2.5, cos(t * 37.0) * 2.0) if pr.strained else Vector2.ZERO
	var sc = Vector2(1.0 + sq * 0.18, 1.0 - sq * 0.16)
	if pr.kind == "stillstone":
		_halo(center, 82.0, GOLD, 0.48 + 0.10 * sin(t * 2.6))
		if t - game.reset_time < 1.1 and game.attempts.size() > 0:
			var ak = 1.0 - (t - game.reset_time) / 1.1
			draw_arc(center, 36.0 + (1.0 - ak) * 44.0, 0.0, TAU, 48, Color(GOLD, ak * 0.85), 3.0, true)
	elif pr.kind == "orb":
		_halo(center, 78.0, TEAL, 0.52 + 0.12 * sin(t * 4.2))
	elif pr.kind == "drift":
		_halo(center, 88.0, Color("a4ffe8"), 0.55 + 0.10 * sin(t * 3.4))
		if pr.strained:
			for b_i in 4:
				var bp = fposmod(t * 90.0 + b_i * 34.0, 125.0)
				var bx = center.x + sin(t * 5.0 + b_i * 2.1) * 18.0
				draw_arc(Vector2(bx, center.y - 20.0 - bp), 4.5, 0.0, TAU, 16, Color(0.85, 1.0, 0.98, 0.7 * (1.0 - bp / 125.0)), 1.6, true)
	else:
		_halo(center, 62.0, Color("ffbe68"), 0.24)

	draw_set_transform(center + Vector2(0, bob) + shudder, pr.angle, sc)
	match pr.kind:
		"stillstone": _relic(0, Rect2(-55, -55, 110, 110))
		"orb": _relic(1, Rect2(-49, -49, 98, 98))
		"drift": _relic(2, Rect2(-60, -56, 120, 112))
		_: _part(Rect2(842, 43, 308, 293), Rect2(-34, -33, 68, 66))
	draw_set_transform(Vector2.ZERO)

func _draw_divergence_ghosts() -> void:
	for i in w.people.size() - 1:
		var a = w.people[i]
		if not a.diverged or not a.spawned:
			continue
		var dt_ticks = w.tick - a.diverge_tick
		if dt_ticks < 0 or dt_ticks > 160:
			continue
		var k = 1.0 - float(dt_ticks) / 160.0
		var gp: Vector2 = a.ghost_p + Vector2(0, (1.0 - k) * 34.0)
		for s_i in 8:
			var u = float(s_i) / 7.0
			draw_circle(gp.lerp(a.p - Vector2(0, 34), u), 2.6 * k, Color(GOLD, 0.65 * k))
		draw_circle(gp - Vector2(0, 44), 19.0, Color(TEAL, 0.25 * k))
		draw_circle(gp - Vector2(0, 20), 15.0, Color(TEAL, 0.20 * k))

func _doll(i: int) -> void:
	var a = w.people[i]
	if a.dead or not a.spawned:
		return
	var past = i < w.people.size() - 1
	var air = a.foot == w.FREE
	var pace = minf(1.0, absf(a.v.x) / 340.0) if not air else 0.0
	var step = sin(a.walk) * pace
	var jump = clampf(-a.v.y / 720.0, -1.0, 1.0) if air else 0.0
	var heavy_carry = (a.carry_kind == 0 and w.props[a.carry_id].kind == "stillstone")
	var crouch_sq = 0.26 if a.crouch else (0.11 if heavy_carry else 0.0)
	var stretch = 1.0 - a.squash * 0.20 - crouch_sq + absf(jump) * 0.072 + 0.018 * sin(t * 3.0 + i) - absf(step) * 0.05
	var lean = clampf(a.v.x * 0.00038, -0.15, 0.15) if a.carried_by < 0 else sin(t * 16.0) * 0.12

	# Chiaroscuro character rim & torch halo so hero pops crisply against dark stone!
	if past:
		_halo(a.p - Vector2(0, 39), 96.0, Color("54ffee"), 0.62)
	else:
		_halo(a.p - Vector2(0, 38), 108.0, Color("ffb866"), 0.34)
	if a.has_lantern:
		_halo(a.p - Vector2(0, 44), 175.0, Color("ffc452"), 0.85 + 0.14 * sin(t * 4.5))
	if a.snap_flash > 0.05:
		_halo(a.p - Vector2(0, 36), 105.0 * a.snap_flash, GOLD_BRIGHT, 0.82 * a.snap_flash)
	if not air and a.carried_by < 0:
		draw_set_transform(a.p, 0.0, Vector2(1.0, 0.17))
		draw_circle(Vector2.ZERO, 30.0 if heavy_carry else 28.0, Color("00081096"))

	var sz = Vector2(a.face / stretch, stretch)
	draw_set_transform(a.p, lean, sz)
	var l = 45.0 + absf(a.v.x) * 0.08 + a.snap_flash * 22.0
	var flap = clampf(sin(t * 7.0 + a.p.x * 0.016) * 5.0 + jump * 9.0 + game.wind_vis * 4.0, -11.0, 12.0)
	var scarf = Color("6ff9e4") if past else Color("da3418")
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10, -39), Vector2(-25, -36 + flap * 0.35),
		Vector2(-l, -39 + flap), Vector2(-l + 6, -32 + flap),
		Vector2(-l - 3, -27 + flap), Vector2(-25, -26 + flap * 0.35), Vector2(-9, -30)
	]), scarf)

	var kick = sin(t * 18.0 + i) * 10.0 if a.carried_by >= 0 else 0.0
	for q in [-1, 1]:
		var dx = q * (14.0 if air else 9.0 + step * 12.0) + q * kick * 0.5
		var dy = -4.0 + q * 5.0 * jump + q * kick * 0.4 if air else -4.0 - maxf(0.0, q * step) * 8.0
		_part(Rect2(1625, 750, 147, 270), Rect2(dx - 6, dy - 21, 14, 26), Color.WHITE, past)
	_part(Rect2(1235, 444, 288, 260), Rect2(-23, -43, 46, 35), Color.WHITE, past)
	var shoulder = Vector2(11, -32)
	if a.carry_kind >= 0:
		for q in [-1, 1]:
			draw_line(Vector2(q * 12, -29), Vector2(q * 23, -72), scarf, 9.0, true)
			draw_circle(Vector2(q * 24, -71), 5.0, Color("112432"))
	else:
		_part(Rect2(1610, 449, 115, 254), Rect2(shoulder.x - 5 - step * 7, shoulder.y + 3 * step, 12, 25), Color.WHITE, past)

	var head = a.p + Vector2(sin(lean) * 52.0, -53.0 * stretch)
	draw_set_transform(head, lean + a.v.x * 0.00028 - a.face * 0.06 * jump, sz)
	_part(Rect2(1236, 12, 370, 370), Rect2(-29, -31, 58, 58), Color.WHITE, past)
	var surprised = (a.carried_by >= 0 or a.snap_flash > 0.15 or a.v.length() > 860.0)
	var blink = (fposmod(t + i * 1.7, 3.8) > 3.68) and not surprised
	if surprised:
		draw_circle(Vector2(5, -2), 4.2, WHITE)
		draw_circle(Vector2(14, -2), 4.2, WHITE)
	elif blink:
		draw_rect(Rect2(1, -5, 17, 6), Color("0e1921"))
	draw_set_transform(Vector2.ZERO)

	if a.has_lantern:
		var lpos = a.p + Vector2(a.face * 30.0, -50.0 + sin(t * 5.0) * 5.0)
		_relic(3, Rect2(lpos.x - 28, lpos.y - 30, 56, 60), Color(1.15, 1.08, 0.95))

func _draw_splashes() -> void:
	for s in game.splash:
		var age = t - s[0]
		var kind: String = s[1]
		var pos: Vector2 = s[2]
		if kind == "snap":
			var d = age / 0.58
			if d >= 0.0 and d < 1.0:
				draw_arc(pos, 18.0 + 165.0 * d, 0.0, TAU, 64, Color(GOLD_BRIGHT, 0.96 * (1.0 - d)), 7.0 * (1.0 - d) + 1.0, true)
				draw_arc(pos, 10.0 + 105.0 * d, 0.0, TAU, 48, Color(TEAL, 0.9 * (1.0 - d)), 4.0 * (1.0 - d), true)
			continue
		if kind == "split":
			var d = age / 0.68
			if d >= 0.0 and d < 1.0:
				draw_arc(pos - Vector2(18.0 * d, 0), 14.0 + 86.0 * d, 0.0, TAU, 48, Color(TEAL, 0.9 * (1.0 - d)), 4.0 * (1.0 - d), true)
				draw_arc(pos + Vector2(18.0 * d, 0), 14.0 + 86.0 * d, 0.0, TAU, 48, Color(GOLD, 0.9 * (1.0 - d)), 4.0 * (1.0 - d), true)
			continue
		if kind == "resonance":
			var d = age / 0.72
			if d >= 0.0 and d < 1.0:
				draw_arc(pos, 22.0 + 185.0 * d, 0.0, TAU, 64, Color(GOLD, 0.95 * (1.0 - d)), 6.0 * (1.0 - d) + 1.0, true)
				draw_arc(pos, 10.0 + 115.0 * d, 0.0, TAU, 48, Color(WHITE, 0.85 * (1.0 - d)), 3.0 * (1.0 - d), true)
			continue
		if kind in ["diverge", "bounce", "bump"]:
			var dur_r = 0.85 if kind == "diverge" else (0.45 if kind == "bounce" else 0.35)
			var d = age / dur_r
			if d >= 0.0 and d < 1.0:
				var rad = 140.0 if kind == "diverge" else (95.0 if kind == "bounce" else 68.0)
				draw_arc(pos, 14.0 + rad * d, 0.0, TAU, 48, Color(TEAL if kind != "bump" else WHITE, 0.9 * (1.0 - d)), 4.5 * (1.0 - d), true)
			continue
		if kind == "skid":
			var d = age / 0.28
			if d >= 0.0 and d < 1.0:
				for i in 5:
					draw_circle(pos + Vector2((i - 2) * 8.0 * d, -14.0 * d - float(i % 2) * 5.0), 3.2 - d * 2.5, Color(WHITE, 0.50 * (1.0 - d)))
			continue
		var is_win = (kind == "bell")
		var is_sea = (kind == "water")
		var dur = 1.6 if is_win else (0.65 if is_sea else 0.30)
		var d = age / dur
		if d < 0.0 or d >= 1.0:
			continue
		for i in (54 if is_win else (24 if is_sea else 10)):
			var v = Vector2.from_angle(i * 2.4) * (57.0 + float((i * 103) % 187))
			if not is_win:
				v.y = -absf(v.y)
			if is_sea:
				v *= 1.65
			var at = pos + age * v + Vector2(0, age * age * (140.0 if is_win else 410.0))
			var col = Color("9dffe7") if is_sea else (GOLD if kind in ["stone", "throw_self"] else WHITE)
			draw_circle(at, (3.0 + float(i % 4)) * (1.0 - d), Color(col, 1.0 - d * 0.85))

# ==============================================================================
# PRESTIGIOUS DARK-GLASS UI & CONTEXTUAL IN-GAME TUTORIAL OVERLAYS
# ==============================================================================

func _txt(x: float, y: float, s: String, sz := 24, col := WHITE, align := HORIZONTAL_ALIGNMENT_CENTER, width := 1400.0) -> void:
	var pos = Vector2(x - width * 0.5, y) if align == HORIZONTAL_ALIGNMENT_CENTER else Vector2(x, y)
	hud.draw_string_outline(game.korean, pos, s, align, width, sz, 6, Color(0.02, 0.04, 0.06, 0.82 * col.a))
	hud.draw_string(game.korean, pos, s, align, width, sz, col)

func _panel(r: Rect2, border_col := PANEL_BORDER, fill_col := PANEL_BG) -> void:
	hud.draw_rect(r, fill_col, true)
	hud.draw_rect(r, border_col, false, 1.8)
	# Subtle corner gold ticks
	var c := Color(GOLD, border_col.a * 1.4)
	for corner in [
		[r.position, Vector2(12, 0), Vector2(0, 12)],
		[Vector2(r.end.x, r.position.y), Vector2(-12, 0), Vector2(0, 12)],
		[Vector2(r.position.x, r.end.y), Vector2(12, 0), Vector2(0, -12)],
		[r.end, Vector2(-12, 0), Vector2(0, -12)],
	]:
		hud.draw_line(corner[0], corner[0] + corner[1], c, 2.2)
		hud.draw_line(corner[0], corner[0] + corner[2], c, 2.2)

func _btn(id: String, r: Rect2, label: String, selected := false, locked := false, accent := false) -> void:
	game.ui_buttons.append({"id": id, "rect": r})
	var hovered := r.has_point(game.mouse_vp) and not locked
	var bg := Color(0.04, 0.05, 0.07, 0.65) if locked else (BTN_HOVER if (hovered or selected) else BTN_BG)
	if accent and not locked:
		bg = Color(0.22, 0.16, 0.07, 0.95) if (hovered or selected) else Color(0.15, 0.11, 0.05, 0.90)
	var bcol := Color(MUTED, 0.22) if locked else (GOLD_BRIGHT if (hovered or selected or accent) else PANEL_BORDER)
	hud.draw_rect(r, bg, true)
	hud.draw_rect(r, bcol, false, 2.2 if (hovered or selected) else 1.4)
	var tcol := Color(MUTED, 0.45) if locked else (GOLD_BRIGHT if (hovered or selected or accent) else WHITE)
	_txt(r.get_center().x, r.get_center().y + 8.0, label, 22, tcol)

func _pill(center: Vector2, text: String, highlight := false) -> void:
	var w_est := clampf(float(text.length()) * 17.5 + 42.0, 140.0, 660.0)
	var r := Rect2(center.x - w_est * 0.5, center.y - 22.0, w_est, 42.0)
	var pulse_a := 0.85 + 0.15 * sin(t * 5.0)
	hud.draw_rect(r, Color(0.03, 0.05, 0.08, 0.86), true)
	hud.draw_rect(r, Color(GOLD_BRIGHT if highlight else GOLD, (0.85 if highlight else 0.48) * pulse_a), false, 2.0 if highlight else 1.4)
	_txt(center.x, center.y + 7.0, text, 20, GOLD_BRIGHT if highlight else WHITE)

func _draw_hud() -> void:
	game.ui_buttons.clear()

	# Global toast notification banner
	if game.until > t:
		var toast_a := clampf((game.until - t) / 0.4, 0.0, 1.0)
		var tr := Rect2(500, 32, 600, 44)
		_panel(tr, Color(GOLD, 0.65 * toast_a), Color(0.03, 0.05, 0.08, 0.92 * toast_a))
		_txt(800, 61, game.last_msg, 20, Color(GOLD_BRIGHT, toast_a))

	if game.settings_open:
		_draw_settings_modal()
		return
	if game.mode == "HOME":
		_draw_home_ui()
		return
	if game.mode == "CHAPTERS":
		_draw_chapters_ui()
		return
	if game.mode == "EDITOR":
		_draw_editor_ui()
		return

	# PLAY mode HUD
	w = _cur_world()
	if w == null:
		return

	if cinema_bar > 0.02:
		var bh = 38.0 * cinema_bar
		hud.draw_rect(Rect2(0, 0, 1600, bh), Color("040a0fee"))
		hud.draw_rect(Rect2(0, 900.0 - bh, 1600, bh), Color("040a0fee"))
		_txt(800, 888, "HIGHLIGHT REPLAY   ·   Tab  종료", 19, Color(GOLD, 0.85 * cinema_bar))
		return

	if game.paused:
		_draw_pause_modal()
		return

	# Quiet Chapter Title Banner on entry
	var enter_age = t - game.stage_enter_time
	if enter_age < 2.5 or (not game.running and game.attempts.is_empty()):
		var fade = clampf(enter_age / 0.45, 0.0, 1.0)
		if game.running or not game.attempts.is_empty():
			fade = clampf(1.0 - (enter_age - 1.5), 0.0, 1.0)
		if fade > 0.02:
			var ch_str := str(w.cfg.get("chapter", ""))
			if not ch_str.is_empty():
				_txt(800, 62, "제 %s 장" % ch_str, 18, Color(GOLD, 0.78 * fade))
			_txt(800, 98, str(w.cfg["name"]), 34, Color(WHITE, 0.94 * fade))
			hud.draw_line(Vector2(710, 114), Vector2(890, 114), Color(GOLD, 0.42 * fade), 1.4)

	# Victory screen with clickable buttons!
	if w.win:
		var card := Rect2(440, 676, 720, 178)
		_panel(card, Color(GOLD, 0.62))
		var line := "종이 울렸다"
		if w.striker >= w.PROP_BASE:
			line = "던진 유물이 종을 울렸다"
		elif w.striker < game.attempts.size():
			line = "그날의 내가 살아남아 종을 울렸다" if w.cfg["bell_mode"] == "RESCUE" else "지난번의 내가 종을 울렸다"
		if game.attempts.size() <= int(w.cfg.get("par", 1)):
			line += "   ★"
		_txt(800, 728, line, 30, GOLD_BRIGHT)
		var nxt_label := "편집기로 돌아가기 (Enter)" if game.playing_custom else ("다음 장면으로 (Enter)" if w.stage + 1 < w.STAGES.size() else "장면 선택으로 (Enter)")
		_btn("win_next", Rect2(468, 782, 260, 48), nxt_label, true, false, true)
		_btn("win_replay", Rect2(742, 782, 210, 48), "리플레이 (Tab)")
		_btn("win_copy_replay", Rect2(966, 782, 166, 48), "코드 복사 (C)")
		return

	# Subtle top-right Esc menu button (mouse-clickable too!)
	var esc_r := Rect2(1468, 22, 108, 36)
	game.ui_buttons.append({"id": "open_pause", "rect": esc_r})
	_txt(1522, 46, "Esc  메뉴", 18, Color(GOLD_BRIGHT, 0.92) if esc_r.has_point(game.mouse_vp) else Color(MUTED, 0.65))
	if game.playing_custom:
		var ed_r := Rect2(1310, 22, 140, 36)
		game.ui_buttons.append({"id": "return_editor", "rect": ed_r})
		_txt(1380, 46, "Tab  편집기", 18, GOLD_BRIGHT if ed_r.has_point(game.mouse_vp) else Color(GOLD, 0.78))

	# IN-GAME CONTEXTUAL TUTORIAL CALLOUTS (Reactive, Step-by-Step, Never Cluttered!)
	_draw_contextual_tutorials()

	# Bottom subtle progression pips + upper-right active echo pips
	if not game.playing_custom:
		for i in w.STAGES.size():
			var px = 800.0 + (i - 2.5) * 30.0
			var py = 868.0
			var is_cur = (i == w.stage)
			var is_done = game.cleared.has(i)
			var is_locked = (i > game.unlocked)
			var is_par = is_done and game.best_echoes.get(i, 99) <= w.STAGES[i]["par"]
			var col = Color(MUTED, 0.18) if is_locked else (GOLD if (is_cur or is_par) else (TEAL if is_done else Color(WHITE, 0.35)))
			if is_cur:
				hud.draw_arc(Vector2(px, py), 9.0, 0.0, TAU, 24, col, 2.0, true)
			if is_par:
				hud.draw_colored_polygon(PackedVector2Array([Vector2(px, py - 5.5), Vector2(px + 5.5, py), Vector2(px, py + 5.5), Vector2(px - 5.5, py)]), GOLD)
			else:
				hud.draw_circle(Vector2(px, py), 3.8 if (is_cur or is_done) else 2.6, col)

	if game.attempts.size() > 0:
		for i in game.attempts.size():
			var pos = Vector2(1380.0 + (i - 1) * 30.0, 40.0)
			hud.draw_arc(pos, 8.5, 0.0, TAU, 32, Color("93ebda"), 1.8, true)
			if w.tick < game.attempts[i]["inputs"].size():
				hud.draw_circle(pos, 4.8, Color("bfffea"))

func _draw_contextual_tutorials() -> void:
	var a = w.active()

	# Priority 1: Active Rewind Snap Bullet-Time or Charged Rewind!
	var snap_v: Vector2 = game.current_snap_candidate()
	if snap_v != Vector2.ZERO and (game.rewinding or game.snap_coyote > 0.0):
		_pill(a.p + Vector2(0, -112), "지금!   [→ + Space]  시간 반전 도약!", true)
		return
	if game.rewinding and game.anchor_active:
		_pill(Vector2(800, 810), "기억석 고정 결계 작동 중  —  나만 남고 세상이 되감깁니다", true)
		return

	# Priority 2: Direct Grabbable prompt (`[E]`)
	if game.running and not a.dead:
		var gr = w.can_grab_hint(w.people.size() - 1)
		if gr[0] == 0:
			var pr = w.props[gr[1]]
			_pill(Vector2(pr.p.x, pr.p.y - pr.h - 32), "[E] 들기" if not game.learned.get("grab", false) else "E")
		elif gr[0] == 1:
			var b = w.people[gr[1]]
			_pill(Vector2(b.p.x, b.p.y - 102), "[E] 과거의 나 들기" if not game.learned.get("grab", false) else "E")

	if a.dead:
		_pill(Vector2(800, 810), "[Shift 꾹] 시간 되감기     ·     [R] 잔향 남기고 다시     ·     [Z] 처음부터", true)
		return

	if w.is_custom:
		return

	# Stage-Specific Gentle Step-by-Step Coaching
	match w.stage:
		0: # Stage 1: Hall of First Echoes (Basics + R Echo + Simultaneous Jump)
			if not game.learned.get("move", false):
				_pill(a.p + Vector2(0, -108), "[A / D]  또는  [← / →]   이동")
			elif not game.learned.get("jump", false):
				_pill(a.p + Vector2(0, -108), "[Space]   점프 (길게 누르면 더 높이)")
			elif game.attempts.is_empty() and a.p.x > 740.0:
				_pill(Vector2(920, 560), "혼자선 닿지 않습니다  →  제자리에서 점프한 뒤 [R]로 잔향을 남겨 보세요", true)
			elif game.attempts.size() > 0 and not game.learned.get("vault", false):
				_pill(Vector2(800, 810), "잔향의 어깨 위에서 잔향이 뛸 때 함께 [Space]를 누르면 두 힘이 합쳐집니다!")
		1: # Stage 2: The Abyssal Well (Foolproof 3-Step Rewind Snap Coach!)
			if a.p.x < 545.0 and w.tick < 260:
				_pill(Vector2(690, 440), "1단계 · 아래 우물로 뛰어내려 낙하 속도를 모으세요  ↓", true)
				# Glowing downward guide chevron
				var cy := 515.0 + sin(t * 5.0) * 8.0
				hud.draw_polyline(PackedVector2Array([Vector2(676, cy), Vector2(690, cy + 14), Vector2(704, cy)]), GOLD_BRIGHT, 3.0, true)
			elif a.p.x >= 545.0 and a.p.x <= 990.0 and a.p.y > 530.0 and not game.rewinding:
				_pill(Vector2(770, 595), "2단계 · [Shift 꾹]  시간을 되감아 위로 빠르게 끌려 올라가세요!", true)
			elif game.rewinding:
				_pill(a.p + Vector2(0, -112), "더 되감아 금빛 궤적이 뜨면 [→ + Space]!", false)
		2: # Stage 3: The Sundered Span (Hijacking + Mid-Loop Split)
			if game.attempts.is_empty():
				_pill(Vector2(800, 810), "먼저 상자를 집어([E]) 오른쪽 절벽 너머로 던진([→ + E]) 뒤 [R]로 남겨 보세요")
			elif not game.learned.get("hijack", false):
				_pill(Vector2(800, 810), "상자를 먼저 치우고 그 자리에 서 있으면, 과거의 나가 너를 집어 던져 줍니다!", true)
		3: # Stage 4: Altar of the Stillstone (Stillstone Persistence & Anchor Rewind)
			if game.attempts.is_empty() and a.carry_kind < 0:
				_pill(Vector2(545, 590), "기억석: [R]로 돌아가도 남고, 쥔 채 [Shift]를 누르면 세상만 되감깁니다")
			elif a.carry_kind == 0 and w.props[a.carry_id].kind == "stillstone" and not game.learned.get("anchor", false):
				_pill(Vector2(800, 810), "기억석을 쥔 채 [Shift]를 누르면 내 위치는 고정되고 시간만 되감깁니다!", true)

func _draw_home_ui() -> void:
	# Left-aligned prestigious dark-indie Title & Menu Column
	var card := Rect2(110, 130, 500, 640)
	_panel(card, Color(GOLD, 0.38), Color(0.025, 0.038, 0.056, 0.86))

	_txt(360, 228, "A G A I N", 58, WHITE)
	hud.draw_line(Vector2(215, 252), Vector2(505, 252), Color(GOLD, 0.55), 1.6)
	_txt(360, 286, "시간의 탄성과 잔향", 20, Color(GOLD, 0.85))

	var cont_lbl := "여정 시작 (제 I 장)" if (game.unlocked == 0 and game.cleared.is_empty()) else ("여정 이어하기 (제 %s 장)" % game.room.STAGES[game.unlocked]["chapter"])
	var items := [
		["home_continue", cont_lbl, true],
		["home_chapters", "장면 선택  (I ~ VI)", false],
		["home_editor", "성소 공방  (스테이지 제작)", false],
		["home_settings", "설 정", false],
		["home_quit", "종 료", false],
	]
	for i in items.size():
		var r := Rect2(165, 342 + i * 72, 390, 54)
		_btn(items[i][0], r, items[i][1], game.menu_sel == i, false, items[i][2])

	var stars := 0
	for k in game.cleared.keys():
		if int(k) < 6 and game.best_echoes.get(int(k), 99) <= game.room.STAGES[int(k)]["par"]:
			stars += 1
	_txt(360, 736, "해결한 장면 %d / 6    ·    최소 잔향 달성 ★ %d" % [game.cleared.size(), stars], 17, MUTED)

func _draw_chapters_ui() -> void:
	hud.draw_rect(Rect2(0, 0, 1600, 900), Color(0.02, 0.03, 0.05, 0.72), true)
	_txt(800, 94, "장 면  선 택", 40, WHITE)
	_txt(800, 132, "이전 장면을 해결해야 다음 성소의 봉인이 열립니다", 19, MUTED)

	var rom := ["I", "II", "III", "IV", "V", "VI"]
	for i in 6:
		var col_i := i % 3
		var row_i := i / 3
		var r := Rect2(170 + col_i * 435, 190 + row_i * 270, 390, 230)
		var stg: Dictionary = game.room.STAGES[i]
		var locked: bool = (i > int(game.unlocked))
		var done: bool = game.cleared.has(i)
		var par_ok: bool = done and int(game.best_echoes.get(i, 99)) <= int(stg["par"])
		var sel: bool = (int(game.menu_sel) == i)
		var hovered: bool = r.has_point(game.mouse_vp) and not locked

		game.ui_buttons.append({"id": "chapter_%d" % i, "rect": r})
		var th_accent: Color = THEMES[int(stg["theme"])]["accent"]
		var bg := Color(0.03, 0.04, 0.06, 0.78) if locked else (Color(0.10, 0.14, 0.19, 0.95) if (sel or hovered) else PANEL_BG)
		var bcol := Color(MUTED, 0.20) if locked else (GOLD_BRIGHT if (sel or hovered) else Color(th_accent, 0.55))
		_panel(r, bcol, bg)
		# Top biome color bar
		hud.draw_rect(Rect2(r.position.x + 2, r.position.y + 2, r.size.x - 4, 6), Color(MUTED, 0.18) if locked else th_accent, true)

		_txt(r.get_center().x, r.position.y + 52, "제 %s 장" % rom[i], 19, Color(MUTED, 0.45) if locked else GOLD)
		_txt(r.get_center().x, r.position.y + 96, "봉인된 성소" if locked else str(stg["name"]), 28, Color(MUTED, 0.45) if locked else WHITE)

		# Difficulty diamonds (1 -> 5 ascending!)
		var diff_n := int(stg.get("diff", 1))
		var diff_str := "난도  "
		for d_i in 5:
			diff_str += "◆" if d_i < diff_n else "◇"
		_txt(r.get_center().x, r.position.y + 144, diff_str, 18, Color(MUTED, 0.4) if locked else Color(th_accent, 0.92))

		if locked:
			_txt(r.get_center().x, r.position.y + 194, "🔒  제 %s 장 해결 시 개방" % rom[i - 1], 18, Color(MUTED, 0.55))
		elif done:
			var status := "해결 완료  ·  최소 기록 %d잔향 %s" % [game.best_echoes.get(i, 0), ("★" if par_ok else "(목표 %d)" % stg["par"])]
			_txt(r.get_center().x, r.position.y + 194, status, 18, GOLD_BRIGHT if par_ok else TEAL)
		else:
			_txt(r.get_center().x, r.position.y + 194, "도전 가능  ▶", 19, GOLD)

	_btn("back_home", Rect2(670, 766, 260, 52), "←  홈 화면으로 (Esc)")

func _draw_pause_modal() -> void:
	# Sleek, understated Esc Pause Menu — NO wall-of-text keybind dump!
	hud.draw_rect(Rect2(0, 0, 1600, 900), Color(0.015, 0.025, 0.040, 0.76), true)
	var card := Rect2(570, 200, 460, 490)
	_panel(card, Color(GOLD, 0.52))

	var title_s := str(w.cfg.get("name", "성소"))
	_txt(800, 258, title_s, 30, WHITE)
	hud.draw_line(Vector2(650, 278), Vector2(950, 278), Color(GOLD, 0.42), 1.4)

	var mid_lbl := "공방 편집기로 돌아가기" if game.playing_custom else "장면 선택으로"
	var items := [
		["pause_resume", "계속하기  (Esc)", true],
		["pause_restart", "이번 장면 처음부터", false],
		["pause_settings", "설 정", false],
		["pause_chapters", mid_lbl, false],
		["pause_home", "홈 화면으로", false],
	]
	for i in items.size():
		_btn(items[i][0], Rect2(620, 310 + i * 68, 360, 52), items[i][1], game.menu_sel == i, false, items[i][2])

func _draw_settings_modal() -> void:
	hud.draw_rect(Rect2(0, 0, 1600, 900), Color(0.015, 0.025, 0.040, 0.84), true)
	var card := Rect2(490, 170, 620, 550)
	_panel(card, Color(GOLD, 0.56))
	_txt(800, 232, "설   정", 34, WHITE)
	hud.draw_line(Vector2(610, 254), Vector2(990, 254), Color(GOLD, 0.42), 1.4)

	var st: Dictionary = game.save_state["settings"]
	var sfx_v := int(round(float(st.get("sfx_vol", 0.85)) * 100.0))
	var bgm_v := int(round(float(st.get("bgm_vol", 0.75)) * 100.0))
	var shk := bool(st.get("shake_on", true))
	var fs := (get_window().mode == Window.MODE_FULLSCREEN)

	_txt(550, 322, "효과음 볼륨", 22, WHITE, HORIZONTAL_ALIGNMENT_LEFT, 300)
	_btn("sfx_down", Rect2(830, 292, 48, 44), "−")
	_txt(935, 322, "%d %%" % sfx_v, 22, GOLD_BRIGHT)
	_btn("sfx_up", Rect2(992, 292, 48, 44), "+")

	_txt(550, 392, "배경음 볼륨", 22, WHITE, HORIZONTAL_ALIGNMENT_LEFT, 300)
	_btn("bgm_down", Rect2(830, 362, 48, 44), "−")
	_txt(935, 392, "%d %%" % bgm_v, 22, GOLD_BRIGHT)
	_btn("bgm_up", Rect2(992, 362, 48, 44), "+")

	_btn("toggle_shake", Rect2(550, 438, 490, 48), "화면 흔들림  :   " + ("켜짐" if shk else "꺼짐"))
	_btn("toggle_fs", Rect2(550, 500, 490, 48), "전체 화면 (F11)  :   " + ("켜짐" if fs else "꺼짐"))
	_btn("reset_progress", Rect2(550, 562, 490, 46), "정말 초기화할까요? (클릭 확정)" if game.confirm_reset_save else "캠페인 진행도 초기화")
	_btn("close_settings", Rect2(660, 640, 280, 50), "돌아가기  (Esc)", true, false, true)

func _draw_editor_ui() -> void:
	var ed = game.editor
	# Top dark bar
	hud.draw_rect(Rect2(0, 0, 1600, 68), Color(0.02, 0.035, 0.052, 0.94), true)
	hud.draw_line(Vector2(0, 68), Vector2(1600, 68), Color(GOLD, 0.38), 1.5)
	for b in ed.top_buttons:
		var r: Rect2 = b["rect"]
		var hov := r.has_point(ed.hover_pos)
		var acc := bool(b.get("accent", false))
		var bg := Color(0.22, 0.16, 0.06, 0.96) if acc else (BTN_HOVER if hov else BTN_BG)
		hud.draw_rect(r, bg, true)
		hud.draw_rect(r, GOLD_BRIGHT if (hov or acc) else PANEL_BORDER, false, 2.0 if (hov or acc) else 1.2)
		_txt(r.get_center().x, r.get_center().y + 7.0, b["label"], 17, GOLD_BRIGHT if (hov or acc) else WHITE)

	# Bottom palette bar
	hud.draw_rect(Rect2(0, 832, 1600, 68), Color(0.02, 0.035, 0.052, 0.94), true)
	hud.draw_line(Vector2(0, 832), Vector2(1600, 832), Color(GOLD, 0.38), 1.5)
	for tb in ed.tool_buttons:
		var r: Rect2 = tb["rect"]
		var sel: bool = (int(ed.tool_idx) == int(tb["idx"]))
		var hov: bool = r.has_point(ed.hover_pos)
		hud.draw_rect(r, Color(0.18, 0.14, 0.06, 0.96) if sel else (BTN_HOVER if hov else BTN_BG), true)
		hud.draw_rect(r, GOLD_BRIGHT if sel else PANEL_BORDER, false, 2.2 if sel else 1.2)
		_txt(r.get_center().x, r.get_center().y + 7.0, tb["label"], 18, GOLD_BRIGHT if sel else WHITE)

	_txt(800, 822, "좌클릭 · 배치 / 지형 드래그        우클릭 · 지형 및 유물 삭제        Tab · 즉시 시험 플레이", 17, Color(MUTED, 0.85))
