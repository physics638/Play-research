extends Node2D
# AGAIN v6.0 — Museum-Grade Dark Indie Visuals & Borderless Diegetic UI:
# - Pre-baked smooth cubic-Gaussian radial bloom (`glow_tex`) — ZERO concentric banding!
# - Atmospheric haze separation between distant 3D Cycles backdrops & monolithic foreground stone
# - Non-repetitive ancient stone architecture (corner-only brass brackets, abyssal depth fade, moss tufts)
# - Borderless Astral Horology UI across Home, Constellation Atlas, Victory, Pause & Settings (volume bars!)
# - Minimal, faint, object-anchored ONE-TIME key glyphs (ZERO boxy pills, never shown again once learned!)

const Campaigns = preload("res://campaigns.gd")
const CAST = preload("res://res/cast.png")
const RELICS = preload("res://res/relics.png")
const RELICS_V2 = preload("res://res/relics_v2.png")
const PROPS_V7 = preload("res://res/props_v7.png")
const FG_FRAME = preload("res://res/fg_frame.png")
const LEDGE_TILE = preload("res://res/ledge_tile.png")
const BACKDROPS = [
	preload("res://res/bg_crypt.png"),       # 0: 지하성당
	preload("res://res/bg_clockwork.png"),   # 1: 태엽 수갱
	preload("res://res/ruins_wind.png"),     # 2: 황혼 협곡
	preload("res://res/ruins_shrine.png"),   # 3: 월식 성소
	preload("res://res/bg_cathedral.png"),   # 4: 침수 대성당
	preload("res://res/bg_foundry.png"),     # 5: 재의 용광로
	preload("res://res/bg_observatory.png"), # 6: 부서진 천문대
	preload("res://res/bg_archive.png"),     # 7: 잊혀진 서고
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

const IVORY = Color("f2eadb")
const MUTED = Color("8c98a3")
const BRASS = Color("d8ae62")
const BRASS_BRIGHT = Color("ffe094")
const TEAL = Color("64f2dc")
const ICE = Color("9beeff")
const EMBER = Color("ff6e42")
const BTN_BG = Color(0.045, 0.068, 0.095, 0.85)
const BTN_HOVER = Color(0.115, 0.155, 0.205, 0.94)
const PANEL_BORDER = Color(0.84, 0.68, 0.38, 0.34)
const ROPE = Color("483b2a")

const CH_COLS = {
	"A": Color("ffcf66"),
	"B": Color("58f2dc"),
	"C": Color("cc8cff"),
}

const THEMES = [
	{"top": Vector3(0.022, 0.036, 0.056), "mid": Vector3(0.078, 0.112, 0.148), "bot": Vector3(0.035, 0.054, 0.076), "sun": Vector3(1.00, 0.68, 0.32), "sun_pos": Vector2(0.68, 0.24), "sun_str": 0.65, "eclipse": 0.0, "stars": 0.18, "bg_tint": Color(0.82, 0.84, 0.90, 0.66), "accent": Color("d89b48"), "haze": Color(0.055, 0.082, 0.110, 0.24)},
	{"top": Vector3(0.034, 0.028, 0.040), "mid": Vector3(0.120, 0.084, 0.070), "bot": Vector3(0.054, 0.040, 0.044), "sun": Vector3(1.00, 0.62, 0.28), "sun_pos": Vector2(0.50, 0.20), "sun_str": 0.72, "eclipse": 0.0, "stars": 0.14, "bg_tint": Color(0.92, 0.78, 0.66, 0.70), "accent": Color("e07b42"), "haze": Color(0.095, 0.064, 0.052, 0.24)},
	{"top": Vector3(0.042, 0.038, 0.082), "mid": Vector3(0.168, 0.112, 0.160), "bot": Vector3(0.068, 0.064, 0.106), "sun": Vector3(0.98, 0.56, 0.44), "sun_pos": Vector2(0.62, 0.30), "sun_str": 0.78, "eclipse": 0.0, "stars": 0.32, "bg_tint": Color(0.86, 0.75, 0.86, 0.68), "accent": Color("d96b68"), "haze": Color(0.115, 0.078, 0.112, 0.25)},
	{"top": Vector3(0.018, 0.022, 0.038), "mid": Vector3(0.070, 0.078, 0.118), "bot": Vector3(0.032, 0.038, 0.062), "sun": Vector3(1.00, 0.80, 0.42), "sun_pos": Vector2(0.72, 0.24), "sun_str": 0.62, "eclipse": 0.0, "stars": 0.22, "bg_tint": Color(0.76, 0.80, 0.94, 0.62), "accent": Color("f0c465"), "haze": Color(0.050, 0.058, 0.088, 0.26)},
	{"top": Vector3(0.016, 0.048, 0.068), "mid": Vector3(0.060, 0.160, 0.180), "bot": Vector3(0.026, 0.090, 0.112), "sun": Vector3(0.55, 0.96, 0.86), "sun_pos": Vector2(0.64, 0.22), "sun_str": 0.58, "eclipse": 0.0, "stars": 0.28, "bg_tint": Color(0.66, 0.94, 0.92, 0.66), "accent": Color("54ebd6"), "haze": Color(0.042, 0.112, 0.128, 0.26)},
	{"top": Vector3(0.026, 0.016, 0.058), "mid": Vector3(0.110, 0.068, 0.178), "bot": Vector3(0.044, 0.032, 0.094), "sun": Vector3(1.00, 0.72, 0.46), "sun_pos": Vector2(0.637, 0.272), "sun_str": 0.96, "eclipse": 1.0, "stars": 0.75, "bg_tint": Color(0.80, 0.72, 1.00, 0.74), "accent": Color("c58ef5"), "haze": Color(0.072, 0.048, 0.122, 0.24)},
	{"top": Vector3(0.026, 0.022, 0.030), "mid": Vector3(0.112, 0.082, 0.058), "bot": Vector3(0.046, 0.034, 0.030), "sun": Vector3(1.00, 0.74, 0.36), "sun_pos": Vector2(0.72, 0.22), "sun_str": 0.68, "eclipse": 0.0, "stars": 0.16, "bg_tint": Color(0.92, 0.84, 0.72, 0.72), "accent": Color("ebb860"), "haze": Color(0.082, 0.062, 0.046, 0.24)},
	{"top": Vector3(0.016, 0.024, 0.064), "mid": Vector3(0.050, 0.092, 0.180), "bot": Vector3(0.026, 0.042, 0.092), "sun": Vector3(0.74, 0.88, 1.00), "sun_pos": Vector2(0.54, 0.24), "sun_str": 0.72, "eclipse": 0.0, "stars": 0.88, "bg_tint": Color(0.80, 0.86, 1.00, 0.72), "accent": Color("7ed4ff"), "haze": Color(0.038, 0.068, 0.132, 0.24)},
	{"top": Vector3(0.034, 0.016, 0.020), "mid": Vector3(0.138, 0.050, 0.034), "bot": Vector3(0.076, 0.026, 0.022), "sun": Vector3(1.00, 0.48, 0.24), "sun_pos": Vector2(0.60, 0.32), "sun_str": 0.82, "eclipse": 0.0, "stars": 0.18, "bg_tint": Color(0.94, 0.74, 0.68, 0.72), "accent": Color("ff7a45"), "haze": Color(0.105, 0.038, 0.028, 0.24)},
	{"top": Vector3(0.012, 0.038, 0.052), "mid": Vector3(0.038, 0.130, 0.155), "bot": Vector3(0.018, 0.068, 0.088), "sun": Vector3(0.60, 0.98, 0.88), "sun_pos": Vector2(0.52, 0.26), "sun_str": 0.74, "eclipse": 0.0, "stars": 0.34, "bg_tint": Color(0.70, 0.92, 0.92, 0.72), "accent": Color("58f0d8"), "haze": Color(0.028, 0.095, 0.114, 0.25)},
]

const ATLAS_NODES = [
	Vector2(280, 460),
	Vector2(490, 355),
	Vector2(700, 470),
	Vector2(910, 330),
	Vector2(1120, 455),
	Vector2(1330, 345),
]

var game
var w
var t := 0.0
var sky_rect: ColorRect
var sea_rect: ColorRect
var hud: Node2D
var echo_tex: ImageTexture
var glow_tex: ImageTexture # Smooth cubic-Gaussian volumetric bloom sprite (ZERO banding!)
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

func _bake_glow_texture() -> ImageTexture:
	var sz := 192
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in sz:
		for x in sz:
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var d := sqrt(dx * dx + dy * dy)
			if d >= 1.0:
				img.set_pixel(x, y, Color(1, 1, 1, 0))
			else:
				# Smooth Gaussian-like cubic falloff — silky bloom with zero stepped rings!
				var u := 1.0 - d
				var a := u * u * u * exp(-d * d * 1.45)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

func _ready() -> void:
	game = get_parent()
	sky_rect = _make_rect(SKY_SHADER, 0, 900)
	sky_rect.show_behind_parent = true
	sea_rect = _make_rect(SEA_SHADER, 940, 20)
	hud = Node2D.new()
	add_child(hud)
	hud.draw.connect(_draw_hud)
	glow_tex = _bake_glow_texture()
	var source: Image = CAST.get_image()
	if source.is_compressed():
		source.decompress()
	for y in source.get_height():
		for x in range(1210, source.get_width()):
			var c: Color = source.get_pixel(x, y)
			if c.a < 0.01: continue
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
		return game.room.CAMPAIGN_STAGES[clampi(game.unlocked_main, 0, 23)]
	return _cur_world().cfg

func _process(delta: float) -> void:
	if game == null or game.room == null: return
	cinema_bar = lerpf(cinema_bar, 1.0 if game.replaying else 0.0, minf(1.0, delta * 7.0))

	var z: float = game.cam_zoom if game.mode == "PLAY" else 1.0
	var screen_wy: float = (game.water_vis_y - game.cam_pos.y) * z
	if game.mode in ["HOME", "CHAPTERS"]:
		screen_wy = 842.0
	elif game.mode == "EDITOR":
		screen_wy = 999.0
	sea_rect.visible = (screen_wy < 898.0) and (game.mode != "EDITOR")
	sea_rect.position.y = maxf(0.0, screen_wy - 4.0)
	sea_rect.size.y = maxf(20.0, 912.0 - sea_rect.position.y)

	var cfg := _active_cfg()
	var th_idx := clampi(int(cfg.get("theme", 6)), 0, THEMES.size() - 1)
	if game.mode in ["HOME", "CHAPTERS"]:
		th_idx = 5 if game.unlocked_main >= 18 else 6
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
	mat.set_shader_parameter("vignette", 0.72 if game.mode in ["HOME", "CHAPTERS"] else 0.50)
	queue_redraw()
	hud.queue_redraw()

func _part(src: Rect2, dst: Rect2, tint := Color.WHITE, echo := false) -> void:
	draw_texture_rect_region(echo_tex if echo else CAST, dst, src, tint)

func _relic(cell: int, dst: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(RELICS, dst, Rect2(cell * 360.0, 0.0, 360.0, 360.0), tint)

func _relic_v2(cell: int, dst: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(RELICS_V2, dst, Rect2(cell * 360.0, 0.0, 360.0, 360.0), tint)

func _prop_v7(col: int, row: int, dst: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(PROPS_V7, dst, Rect2(col * 400.0, row * 400.0, 400.0, 400.0), tint)

func _prop_v7_sub(src: Rect2, dst: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(PROPS_V7, dst, src, tint)

# Silky smooth Gaussian glow (replaces concentric onion-ring circles!)
func _halo(at: Vector2, r: float, col: Color, intensity: float) -> void:
	if glow_tex == null: return
	draw_texture_rect(glow_tex, Rect2(at.x - r, at.y - r, r * 2.0, r * 2.0), false, Color(col.r, col.g, col.b, clampf(intensity * 0.58, 0.0, 1.0)))

func _hud_halo(at: Vector2, r: float, col: Color, intensity: float) -> void:
	if glow_tex == null: return
	hud.draw_texture_rect(glow_tex, Rect2(at.x - r, at.y - r, r * 2.0, r * 2.0), false, Color(col.r, col.g, col.b, clampf(intensity * 0.55, 0.0, 1.0)))

func _draw_scrolling_backdrop(bg_idx: int, tint: Color, scroll_x: float, scroll_y: float) -> void:
	var tex: Texture2D = BACKDROPS[clampi(bg_idx, 0, BACKDROPS.size() - 1)]
	var px: float = -fposmod(scroll_x * 0.22, 1600.0)
	var py: float = -fposmod(scroll_y * 0.13, 960.0)
	for ox in [0.0, 1600.0]:
		var sx: float = px + ox
		if sx > 1620.0 or sx + 1600.0 < -20.0: continue
		for oy in [0.0, 960.0]:
			var sy: float = py + oy
			if sy > 920.0 or sy + 960.0 < -20.0: continue
			draw_texture_rect(tex, Rect2(sx, sy, 1604.0, 964.0), false, tint)

func _world_xf() -> Vector2:
	return -game.cam_pos * game.cam_zoom + game.cam_offset

func _draw() -> void:
	if game == null or game.room == null: return
	t = game.clock
	if game.mode in ["HOME", "CHAPTERS"]:
		_draw_home_scene(); return
	if game.mode == "EDITOR":
		_draw_editor_scene(); return

	w = _cur_world()
	var cfg: Dictionary = w.cfg
	var env: String = str(cfg.get("env", "CALM"))
	var th_idx := clampi(int(cfg.get("theme", 0)), 0, THEMES.size() - 1)
	var th: Dictionary = THEMES[th_idx]
	var bg_idx := clampi(int(cfg.get("backdrop", 0)), 0, BACKDROPS.size() - 1)

	# 1. Far parallax backdrop + atmospheric depth mist veil (crisp figure-ground separation!)
	_draw_scrolling_backdrop(bg_idx, th["bg_tint"], game.cam_pos.x, game.cam_pos.y)
	draw_rect(Rect2(0, 0, 1600, 900), th["haze"])
	_draw_ambient_motes(env, th["accent"])

	# 2. World-space zoomed scrolling camera
	var z: float = game.cam_zoom
	var shift := _world_xf()
	draw_set_transform(shift, 0.0, Vector2(z, z))

	if env == "WIND": _draw_wind_machinery()
	_draw_decors(cfg.get("decors", []))
	_draw_circuit_wires()

	if (not w.is_custom) and w.track == "tutorial" and w.stage < STAGE_TEX.size():
		draw_texture_rect(STAGE_TEX[w.stage], Rect2(0, 0, 1600, 900), false)
	else:
		_draw_monolithic_ledges(cfg.get("ledges", []), th["accent"])

	if w.is_icy():
		for l in cfg.get("ledges", []):
			draw_line(Vector2(float(l[0]), float(l[2]) + 2.0), Vector2(float(l[1]), float(l[2]) + 2.0), Color(ICE, 0.72), 4.5)
	if w.water_frozen():
		draw_rect(Rect2(0, w.water_y, w.world_w, 26.0), Color(0.62, 0.90, 1.0, 0.50))
		draw_line(Vector2(0, w.water_y), Vector2(w.world_w, w.water_y), Color(IVORY, 0.90), 3.2)
		for ix in range(80, int(w.world_w), 120):
			draw_line(Vector2(ix, w.water_y + 2), Vector2(ix - 28, w.water_y + 22), Color(IVORY, 0.30), 1.8)

	_draw_hazards()
	_draw_crumbles()
	_draw_bounce_pads()
	_draw_plates()
	_draw_levers()
	_draw_relic_gates()
	_draw_gates()

	if env == "TIDE": _draw_tide_guides()
	if cfg.get("has_pulley", false): _rig()
	_bell_at(w.bell, w.win, str(cfg.get("bell_mode", "ANY")))
	if env in ["WIND", "MONSOON"]: _draw_wind_ribbons(env)
	_draw_wind_zones()
	_draw_rewind_tether()
	_draw_divergence_ghosts()

	for i in w.people.size(): _doll(i)
	for p_idx in w.props.size(): _draw_prop(p_idx)
	if game.rewinding and game.anchor_active: _draw_stasis_dome()

	if t - game.lantern_guide < 1.6 and w.people.size() > 0 and not w.people[0].dead:
		var k = 1.0 - (t - game.lantern_guide) / 1.6
		var a_pt: Vector2 = w.bell
		var b_pt: Vector2 = w.people[0].p - Vector2(0, 40)
		var mid = (a_pt + b_pt) * 0.5 + Vector2(0, -90)
		for step_i in 18:
			var u = float(step_i) / 17.0
			draw_circle(a_pt.lerp(mid, u).lerp(mid.lerp(b_pt, u), u), 4.0 * k, Color(BRASS, 0.85 * k))

	_draw_splashes()
	if t - game.reset_time < 0.52:
		var k = (t - game.reset_time) / 0.52
		draw_arc(cfg["spawn"] - Vector2(0, 24), 30.0 + 480.0 * k, 0.0, TAU, 96, Color(0.82, 1.0, 0.96, 0.45 * (1.0 - k)), 3.2, true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var px_fg := clampf(game.cam_pos.x * 0.025, -24.0, 24.0)
	draw_texture_rect(FG_FRAME, Rect2(-24.0 - px_fg, 0.0, 1648.0, 900.0), false, Color(1, 1, 1, 0.82))

	if game.rewinding:
		draw_rect(Rect2(0, 0, 1600, 900), Color(0.05, 0.48, 0.58, 0.12))
	elif game.snap_coyote > 0.0:
		draw_rect(Rect2(0, 0, 1600, 900), Color(0.95, 0.76, 0.32, 0.07 * clampf(game.snap_coyote / 0.38, 0.0, 1.0)))
	elif env == "DILATE" and w.cycle == 1:
		draw_rect(Rect2(0, 0, 1600, 900), Color(0.90, 0.66, 0.24, 0.055))
	elif w.is_phase_buoyant():
		draw_rect(Rect2(0, 0, 1600, 900), Color(0.18, 0.86, 0.78, 0.045))

func _draw_astrolabe_bg(center: Vector2, scale_r: float, alpha := 0.20) -> void:
	var c := Color(BRASS, alpha)
	draw_arc(center, 260.0 * scale_r, 0.0, TAU, 96, c, 1.1, true)
	draw_arc(center, 212.0 * scale_r, t * 0.05, t * 0.05 + PI * 1.65, 72, Color(BRASS, alpha * 1.3), 1.3, true)
	draw_arc(center, 164.0 * scale_r, -t * 0.08, -t * 0.08 + PI * 1.40, 64, Color(IVORY, alpha * 0.6), 0.9, true)
	for i in 12:
		var a := float(i) * TAU / 12.0 + t * 0.015
		draw_line(center + Vector2(cos(a), sin(a)) * (253.0 * scale_r), center + Vector2(cos(a), sin(a)) * (267.0 * scale_r), c, 1.0, true)

func _draw_home_scene() -> void:
	var bg_i := 3 if game.unlocked_main >= 18 else 7
	draw_texture_rect(BACKDROPS[bg_i], Rect2(-8.0 + sin(t * 0.16) * 6.0, 0.0, 1616.0, 900.0), false, Color(0.70, 0.72, 0.82, 0.68))
	draw_rect(Rect2(0, 0, 1600, 900), Color(0.03, 0.04, 0.06, 0.26))
	_draw_astrolabe_bg(Vector2(1248, 398), 1.28, 0.22)
	_draw_ambient_motes("GRAVITY" if bg_i == 3 else "CALM", BRASS)
	_draw_monolithic_ledges([[940.0, 1620.0, 648.0, 960.0]], BRASS)
	_draw_decors([{"kind": "brazier", "x": 1418.0, "y": 648.0}, {"kind": "brazier", "x": 1002.0, "y": 648.0}])
	_bell_at(Vector2(1250, 412), false, "RESCUE")
	var hp := Vector2(1118, 648)
	_halo(hp - Vector2(-34, 34), 210.0, Color("ffbb5c"), 0.62 + 0.10 * sin(t * 3.6))
	draw_set_transform(hp, 0.0, Vector2(1, 0.18)); draw_circle(Vector2.ZERO, 28.0, Color("000c1490")); draw_set_transform(hp, 0.0, Vector2.ONE)
	var flap := sin(t * 3.5) * 0.08
	draw_set_transform(hp + Vector2(-8, -36), flap, Vector2(1.0, 1.0))
	_prop_v7_sub(Rect2(1250, 944, 292, 124), Rect2(-44, -10, 48, 22), Color("d6361c"))
	draw_set_transform(hp, 0.0, Vector2.ONE)
	for q in [-1, 1]: _part(Rect2(1625, 750, 147, 270), Rect2(q * 8 - 6, -25, 14, 26))
	_part(Rect2(1235, 444, 288, 260), Rect2(-23, -43, 46, 35))
	_part(Rect2(1610, 449, 115, 254), Rect2(6, -32, 12, 25))
	draw_set_transform(hp + Vector2(0, -53.0 + sin(t * 2.2) * 1.2), 0.03 * sin(t * 1.4), Vector2.ONE)
	_part(Rect2(1236, 12, 370, 370), Rect2(-29, -31, 58, 58))
	if fposmod(t, 4.2) > 4.08: draw_rect(Rect2(1, -5, 17, 6), Color("0e1921"))
	draw_set_transform(Vector2.ZERO)
	_relic(3, Rect2(hp.x + 28, hp.y - 54, 48, 54))
	# Smooth atmospheric left gradient veil
	for step_i in 24:
		var u := 1.0 - float(step_i) / 24.0
		draw_rect(Rect2(float(step_i) * 34.0, 0, 35.0, 900.0), Color(0.014, 0.022, 0.034, u * u * 0.74))
	draw_texture_rect(FG_FRAME, Rect2(0, 0, 1600, 900), false, Color(1, 1, 1, 0.90))

# Monolithic sculpted stone — ZERO repetitive seams or inner floor brackets!
func _edge_exposed(ledges: Array, px: float, py: float) -> bool:
	for ol in ledges:
		if px >= float(ol[0]) and px <= float(ol[1]) and py >= float(ol[2]) and py <= float(ol[3]):
			return false
	return true

func _draw_monolithic_ledges(ledges: Array, accent_col: Color) -> void:
	for l in ledges:
		var x1 := float(l[0]); var x2 := float(l[1]); var y1 := float(l[2]); var y2 := float(l[3])
		var rw := maxf(8.0, x2 - x1); var rh := maxf(8.0, y2 - y1)
		if rh <= 2.0: continue
		# Rich deep basalt base
		draw_rect(Rect2(x1, y1, rw, rh), Color("0b141c"))
		# Softly varied Cycles stone grain (muted alpha + offset breaks tile repetition!)
		var cx := x1
		while cx < x2 - 0.5:
			var sw := minf(192.0, x2 - cx)
			var cy := y1
			while cy < y2 - 0.5:
				var sh := minf(192.0, y2 - cy)
				var src_x := fposmod(floorf(cx / 192.0) * 37.0 + floorf(cy / 192.0) * 19.0, 48.0)
				var src_y := 52.0 # Skip top bright rivet strip inside texture!
				var src_w := minf(256.0 - src_x, sw * 1.05)
				var src_h := minf(256.0 - src_y, sh * 1.05)
				draw_texture_rect_region(LEDGE_TILE, Rect2(cx, cy, sw, sh), Rect2(src_x, src_y, src_w, src_h), Color(0.68, 0.75, 0.84, 0.24))
				cy += sh
			cx += sw
		# Subtle long horizontal masonry strata spanning the whole monolith
		if rh > 96.0:
			var sy_s := y1 + 88.0
			while sy_s < y2 - 28.0:
				draw_line(Vector2(x1 + 4.0, sy_s), Vector2(x2 - 4.0, sy_s), Color(0.03, 0.05, 0.08, 0.42), 2.0)
				draw_line(Vector2(x1 + 4.0, sy_s + 2.0), Vector2(x2 - 4.0, sy_s + 2.0), Color(0.28, 0.36, 0.44, 0.07), 1.0)
				sy_s += 96.0
		# Vertical abyssal shadow falloff into darkness
		if rh > 70.0:
			var bands := 7
			var bh := rh / float(bands)
			for b_i in bands:
				var u := float(b_i) / float(bands)
				draw_rect(Rect2(x1, y1 + b_i * bh, rw, bh + 1.0), Color(0.014, 0.022, 0.034, u * u * 0.72))
		# Sculpted top coping slab & subtle rim light
		draw_rect(Rect2(x1, y1, rw, minf(16.0, rh)), Color("1a2a36"))
		draw_line(Vector2(x1, y1 + 1.5), Vector2(x2, y1 + 1.5), Color(accent_col, 0.44), 2.1, true)
		draw_line(Vector2(x1, y1 + minf(16.0, rh)), Vector2(x2, y1 + minf(16.0, rh)), Color(0.02, 0.03, 0.05, 0.75), 2.0)
		# Subtle worn brass brackets ONLY at genuinely exposed outer corners!
		if rh > 42.0 and rw > 42.0:
			if x1 > 4.0 and _edge_exposed(ledges, x1 - 5.0, y1 + 10.0):
				draw_rect(Rect2(x1, y1 + 1, 13, 32), Color(BRASS, 0.34))
				draw_circle(Vector2(x1 + 6.5, y1 + 11), 2.2, Color(BRASS_BRIGHT, 0.52))
			if x2 < 4380.0 and _edge_exposed(ledges, x2 + 5.0, y1 + 10.0):
				draw_rect(Rect2(x2 - 13, y1 + 1, 13, 32), Color(BRASS, 0.34))
				draw_circle(Vector2(x2 - 6.5, y1 + 11), 2.2, Color(BRASS_BRIGHT, 0.52))

func _draw_decors(decors: Array) -> void:
	var z: float = game.cam_zoom if game.mode == "PLAY" else (game.editor.zoom if game.mode == "EDITOR" else 1.0)
	var bxf: Vector2 = _world_xf() if game.mode == "PLAY" else (game.editor.canvas_rect().position - game.editor.cam_pos * game.editor.zoom if game.mode == "EDITOR" else Vector2.ZERO)
	for d in decors:
		var kind := str(d.get("kind", "brazier"))
		var dx := float(d.get("x", 0.0)); var dy := float(d.get("y", 0.0)); var sc := float(d.get("scale", 1.0))
		match kind:
			"brazier":
				_halo(Vector2(dx, dy - 42.0 * sc), 155.0 * sc, Color("ffa83c"), 0.56 * (0.88 + 0.12 * sin(t * 6.5 + dx * 0.05)))
				_relic_v2(2, Rect2(dx - 38.0 * sc, dy - 72.0 * sc, 76.0 * sc, 76.0 * sc))
			"pillar":
				var ph := 280.0 * sc
				_prop_v7_sub(Rect2(124, 22, 150, 356), Rect2(dx - 52.0 * sc, dy - ph, 104.0 * sc, ph + 2.0 * sc), Color(0.70, 0.75, 0.82, 0.94))
			"statue":
				_halo(Vector2(dx, dy - 78 * sc), 58.0 * sc, BRASS, 0.24)
				_prop_v7_sub(Rect2(520, 36, 160, 342), Rect2(dx - 44.0 * sc, dy - 168.0 * sc, 88.0 * sc, 170.0 * sc), Color(0.76, 0.80, 0.86, 0.96))
			"banner":
				var sway_ang := sin(t * 2.1 + dx * 0.03) * 0.055
				draw_set_transform(bxf + Vector2(dx, dy) * z, sway_ang, Vector2(z, z))
				_prop_v7_sub(Rect2(880, 26, 240, 334), Rect2(-46.0 * sc, -4.0 * sc, 92.0 * sc, 130.0 * sc), Color(0.96, 0.92, 0.90, 0.98))
				draw_set_transform(bxf, 0.0, Vector2(z, z))
			"chain":
				var cy := dy
				while cy < dy + 420.0 * sc:
					_prop_v7_sub(Rect2(1348, 2, 104, 396), Rect2(dx - 14.0 * sc, cy, 28.0 * sc, 106.0 * sc), Color(0.88, 0.90, 0.94, 0.94))
					cy += 98.0 * sc
			"gear":
				draw_set_transform(bxf + Vector2(dx, dy) * z, t * 0.42 * (1.0 if int(dx) % 2 == 0 else -1.0), Vector2(z, z))
				_relic(4, Rect2(-85 * sc, -85 * sc, 170 * sc, 170 * sc), Color(0.50, 0.54, 0.58, 0.45))
				draw_set_transform(bxf, 0.0, Vector2(z, z))

func _draw_circuit_wires() -> void:
	var src_pts := []
	if game.mode == "EDITOR":
		for pl in game.editor.cfg.get("plates", []): src_pts.append([Vector2(pl["x"], pl["y"]), str(pl.get("ch", "A")), false, false])
		for lv in game.editor.cfg.get("levers", []): src_pts.append([Vector2(lv["x"], lv["y"] - 24), str(lv.get("ch", "A")), false, bool(lv.get("chrono", false))])
		for gt in game.editor.cfg.get("gates", []):
			var chs: PackedStringArray = str(gt.get("ch", "A")).split("+")
			var dst := Vector2(float(gt["x"]) + float(gt["w"]) * 0.5, float(gt["y"]) + float(gt["h"]) * 0.5)
			for s in src_pts:
				if chs.has(str(s[1])):
					var wc: Color = Color("d88cff") if bool(s[3]) else CH_COLS.get(s[1], BRASS)
					draw_dashed_line(s[0], dst, Color(wc, 0.45), 2.0, 10.0)
		return
	for pl in w.plates: src_pts.append([Vector2(pl.x, pl.y), pl.ch, pl.pressed, false])
	for lv in w.levers: src_pts.append([Vector2(lv.x, lv.y - 24), lv.ch, lv.on, lv.chrono])
	for gt in w.gates:
		var chs: PackedStringArray = gt.ch.split("+")
		var dst := Vector2(gt.x + gt.w * 0.5, gt.y + gt.h * 0.5)
		for s in src_pts:
			if chs.has(str(s[1])):
				var base_c: Color = Color("d88cff") if bool(s[3]) else CH_COLS.get(s[1], BRASS)
				if gt.inverted and not bool(s[3]):
					base_c = EMBER.lerp(base_c, 0.45)
				draw_dashed_line(s[0], dst, Color(base_c, 0.72 if s[2] else 0.22), 2.4 if s[2] else 1.2, 12.0)

func _draw_hazards() -> void:
	for hz in w.hazards:
		var seg_w := 88.0
		var n_seg := maxi(1, int(round(float(hz.w) / seg_w)))
		var ew: float = float(hz.w) / float(n_seg)
		_halo(Vector2(hz.x + hz.w * 0.5, hz.y + hz.h * 0.5), hz.w * 0.44, Color("e03c54"), 0.24)
		for i in n_seg:
			_prop_v7_sub(Rect2(40, 482, 320, 256), Rect2(float(hz.x) + i * ew - 2.0, float(hz.y) - 24.0, ew + 4.0, float(hz.h) + 26.0), Color(1.0, 0.96, 0.96, 0.98))

func _draw_crumbles() -> void:
	for cr in w.crumbles:
		var rw: float = cr.x2 - cr.x1
		if cr.state == 2:
			draw_rect(Rect2(cr.x1, cr.y, rw, cr.h), Color(BRASS, 0.14), false, 1.2); continue
		var jitter := Vector2(sin(t * 62.0) * 3.4, cos(t * 48.0) * 2.2) if cr.state == 1 else Vector2.ZERO
		var r := Rect2(cr.x1 + jitter.x, cr.y + jitter.y, rw, cr.h)
		var tint := Color(1.18, 0.78, 0.62) if cr.state == 1 else Color.WHITE
		_prop_v7_sub(Rect2(438, 546, 322, 106), Rect2(r.position.x - 3.0, r.position.y - 2.0, rw + 6.0, cr.h + 4.0), tint)
		if cr.state == 1:
			_halo(r.get_center(), rw * 0.45, EMBER, 0.30 + 0.16 * sin(t * 32.0))

func _draw_bounce_pads() -> void:
	for bp in w.bounce_pads:
		var lift: float = bp.anim * 16.0
		var col := BRASS_BRIGHT if bp.anim > 0.05 else BRASS
		_halo(Vector2(bp.x, bp.y - 12.0), 68.0, col, 0.34 + bp.anim * 0.48)
		_prop_v7_sub(Rect2(852, 558, 294, 144), Rect2(bp.x - 40.0, bp.y - 36.0 - lift * 0.6, 80.0, 38.0 + lift * 0.6), Color(1.15, 1.06, 0.92) if bp.anim > 0.05 else Color.WHITE)
		var dir := Vector2(bp.vx, bp.vy).normalized()
		var c := Vector2(bp.x, bp.y - 44.0 - sin(t * 4.5) * 4.0) + dir * 10.0
		var perp := Vector2(-dir.y, dir.x)
		draw_polyline(PackedVector2Array([c - dir * 7 - perp * 6, c, c - dir * 7 + perp * 6]), Color(col, 0.65), 2.0, true)

func _draw_plates() -> void:
	for pl in w.plates:
		var col: Color = CH_COLS.get(pl.ch, BRASS)
		var depress := (6.0 if pl.pressed else 0.0) * (-1.0 if pl.ceiling else 1.0)
		var tint := col.lerp(Color.WHITE, 0.36) if pl.pressed else Color(0.88, 0.92, 0.96)
		if pl.ceiling:
			var bxf := _world_xf(); var z: float = game.cam_zoom
			draw_set_transform(bxf + Vector2(pl.x, pl.y + 4.0 + depress) * z, PI, Vector2(z, z))
			_prop_v7_sub(Rect2(1230, 572, 340, 86), Rect2(-pl.w * 0.5 - 8.0, -22.0, pl.w + 16.0, 26.0), tint)
			draw_set_transform(bxf, 0.0, Vector2(z, z))
		else:
			_prop_v7_sub(Rect2(1230, 572, 340, 86), Rect2(pl.x - pl.w * 0.5 - 8.0, pl.y - 24.0 + depress, pl.w + 16.0, 26.0), tint)
		draw_line(Vector2(pl.x - pl.w * 0.44, pl.y + (depress + 6.0 if pl.ceiling else -14.0 + depress)), Vector2(pl.x + pl.w * 0.44, pl.y + (depress + 6.0 if pl.ceiling else -14.0 + depress)), col, 2.6 if pl.pressed else 1.6)
		if pl.pressed: _halo(Vector2(pl.x, pl.y + (8.0 if pl.ceiling else -10.0)), 72.0, col, 0.52)
		if pl.min_mass >= 1.2: draw_rect(Rect2(pl.x - 20, pl.y - 22 + depress, 40, 4), Color(EMBER, 0.92))

func _draw_levers() -> void:
	for lv in w.levers:
		var col: Color = Color("d88cff") if lv.chrono else CH_COLS.get(lv.ch, BRASS)
		var bxf := _world_xf(); var z: float = game.cam_zoom
		var pivot := Vector2(lv.x, lv.y - 16.0)
		var ang := 0.58 if lv.on else -0.58
		if lv.chrono:
			# Wordless temporal aura: gilded violet astrolabe ring (stays glowing across Shift rewind!)
			_halo(pivot - Vector2(0, 26.0), 74.0 if lv.on else 54.0, Color("c87aff"), 0.52 if lv.on else 0.24)
			draw_arc(pivot - Vector2(0, 26.0), 42.0, t * 0.9, t * 0.9 + PI * 1.45, 40, Color("d898ff", 0.72 if lv.on else 0.36), 1.6, true)
			draw_arc(pivot - Vector2(0, 26.0), 34.0, -t * 1.2, -t * 1.2 + PI * 1.25, 36, Color(BRASS_BRIGHT, 0.62 if lv.on else 0.30), 1.2, true)
		draw_set_transform(bxf + pivot * z, ang, Vector2(z, z))
		_prop_v7_sub(Rect2(542, 840, 114, 286), Rect2(-16.0, -68.0, 32.0, 74.0), col.lerp(Color.WHITE, 0.38) if lv.on else (Color(0.92, 0.82, 1.0) if lv.chrono else Color(0.88, 0.90, 0.94)))
		draw_set_transform(bxf, 0.0, Vector2(z, z))
		_prop_v7_sub(Rect2(74, 952, 252, 174), Rect2(lv.x - 26.0, lv.y - 34.0, 52.0, 36.0), Color(0.96, 0.88, 1.0) if lv.chrono else Color.WHITE)
		var tip := pivot + Vector2(sin(ang), -cos(ang)) * 50.0
		_halo(tip, 54.0 if lv.on else 28.0, col, 0.72 if lv.on else 0.28)

func _draw_gates() -> void:
	for gt in w.gates:
		var chs: PackedStringArray = gt.ch.split("+")
		var is_and := chs.size() >= 2
		var col: Color = CH_COLS.get(chs[0], BRASS)
		var frame_c: Color = EMBER if gt.inverted else col
		var eff_h: float = gt.h * (1.0 - gt.open_t)
		# Doorway frame (crimson-amber markers on Inverted Airlock gates so players read "starts OPEN, slams SHUT!")
		draw_rect(Rect2(gt.x - 3, gt.y - 3, gt.w + 6, gt.h + 3), Color(frame_c, 0.38 if gt.inverted else 0.20), false, 1.8 if gt.inverted else 1.4)
		if gt.inverted:
			draw_line(Vector2(gt.x - 6, gt.y + 4), Vector2(gt.x + gt.w + 6, gt.y + 4), Color(EMBER, 0.72), 2.4)
			var mid_x: float = gt.x + gt.w * 0.5
			var mid_y: float = gt.y + 22.0
			draw_polyline(PackedVector2Array([Vector2(mid_x, mid_y - 7), Vector2(mid_x + 7, mid_y), Vector2(mid_x, mid_y + 7), Vector2(mid_x - 7, mid_y), Vector2(mid_x, mid_y - 7)]), Color(EMBER, 0.78), 1.6, true)
		if eff_h > 6.0:
			var frac: float = clampf(eff_h / maxf(1.0, gt.h), 0.02, 1.0)
			_prop_v7_sub(Rect2(916, 828, 168, 344.0 * frac), Rect2(gt.x - 2.0, gt.y, gt.w + 4.0, eff_h), Color(1.0, 0.86, 0.82) if gt.inverted else Color(0.96, 0.98, 1.0))
			if is_and:
				# Dual-channel AND locks: each channel's diamond glows as it activates!
				var cx: float = gt.x + gt.w * 0.5
				for ci in chs.size():
					var sub_c: String = chs[ci]
					var sc_col: Color = CH_COLS.get(sub_c, BRASS)
					var on_sub: bool = w._single_ch_active(sub_c)
					var dy_lock: float = gt.y + eff_h * (0.34 if ci == 0 else 0.66)
					if on_sub: _halo(Vector2(cx, dy_lock), 38.0, sc_col, 0.65)
					var pts := PackedVector2Array([Vector2(cx, dy_lock - 10), Vector2(cx + 10, dy_lock), Vector2(cx, dy_lock + 10), Vector2(cx - 10, dy_lock)])
					if on_sub: draw_colored_polygon(pts, sc_col)
					else: draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(sc_col, 0.85), 2.0, true)
			else:
				draw_line(Vector2(gt.x + gt.w * 0.5, gt.y + 10.0), Vector2(gt.x + gt.w * 0.5, gt.y + maxf(10.0, eff_h - 10.0)), Color(frame_c, 0.72), 2.8)
			draw_rect(Rect2(gt.x, gt.y, gt.w, eff_h), Color(frame_c, 0.52), false, 1.4)

func _draw_relic_gates() -> void:
	for rg in w.relic_gates:
		if not rg.ch.is_empty() and w.channel_active(rg.ch): continue
		_halo(Vector2(rg.x + rg.w * 0.5, rg.y + rg.h * 0.5), maxf(rg.w, rg.h) * 0.55, TEAL, 0.20)
		draw_rect(Rect2(rg.x, rg.y, rg.w, rg.h), Color(0.18, 0.92, 0.84, 0.10), true)
		draw_rect(Rect2(rg.x, rg.y, rg.w, rg.h), Color(TEAL, 0.75), false, 1.8)
		for k in range(1, 3):
			var lx: float = rg.x + rg.w * (float(k) / 3.0)
			draw_line(Vector2(lx, rg.y), Vector2(lx, rg.y + rg.h), Color(TEAL, 0.50), 1.6)
		var scan_y: float = rg.y + fposmod(t * 84.0, rg.h)
		draw_line(Vector2(rg.x, scan_y), Vector2(rg.x + rg.w, scan_y), Color(IVORY, 0.60), 1.6)

func _draw_wind_zones() -> void:
	for z in w.cfg.get("zones", []):
		var rc: Rect2 = z["rect"] if z["rect"] is Rect2 else Rect2(float(z["rect"][0]), float(z["rect"][1]), float(z["rect"][2]), float(z["rect"][3]))
		if w.cycle < int(z.get("min_cycle", 0)): continue
		var is_gale: bool = (z.get("kind", "updraft") == "gale")
		draw_rect(rc, Color(BRASS if is_gale else TEAL, 0.05))
		for i in 6:
			if is_gale:
				var py: float = rc.position.y + rc.size.y * (float(i) + 0.5) / 6.0
				var px: float = rc.position.x + fposmod(t * 420.0 + i * 95.0, rc.size.x)
				draw_line(Vector2(px, py), Vector2(minf(rc.end.x, px + 68.0), py), Color(BRASS, 0.45), 2.0, true)
			else:
				var px: float = rc.position.x + rc.size.x * (float(i) + 0.5) / 6.0
				var py: float = rc.end.y - fposmod(t * 240.0 + i * 75.0, rc.size.y)
				draw_line(Vector2(px, py), Vector2(px, maxf(rc.position.y, py - 58.0)), Color(TEAL, 0.40), 2.0, true)

func _draw_wind_ribbons(env: String) -> void:
	var mw: float = w.monsoon_wind_accel() if env == "MONSOON" else (300.0 if game.wind_vis > 1.2 else 0.0)
	if absf(mw) > 10.0:
		var dir: float = signf(mw)
		for i in 14:
			var py: float = fposmod(i * 119.0 + game.cam_pos.y, w.world_h)
			var px: float = fposmod(i * 340.0 + dir * t * 480.0, w.world_w)
			draw_line(Vector2(px, py), Vector2(px + dir * 95.0, py), Color(BRASS if dir > 0 else ICE, 0.25), 1.8, true)

func _draw_tide_guides() -> void:
	var w_arr: Array = w.cfg.get("water", [])
	for idx in range(1, w_arr.size()):
		var y := float(w_arr[idx])
		if y >= w.world_h - 10.0: continue
		var col = Color(TEAL, 0.42 if w.cycle >= idx else 0.16)
		for seg in range(60, int(w.world_w) - 60, 48):
			draw_line(Vector2(seg, y), Vector2(seg + 20, y), col, 1.5, true)

func _draw_wind_machinery() -> void:
	var z: float = game.cam_zoom; var bxf := _world_xf()
	for pos in [Vector2(630, 560), Vector2(870, 520), Vector2(750, 320)]:
		var sz = 170.0 if pos.y > 400.0 else 130.0
		draw_line(pos, Vector2(pos.x, 760), Color("0e1d24b8"), 12.0, true)
		draw_set_transform(bxf + pos * z, t * (0.25 + game.wind_vis * 2.6) * (1.0 if pos.x < 760.0 else -1.15), Vector2(z, z))
		_relic(4, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), Color(0.92, 0.95, 0.94, 0.80))
		draw_set_transform(bxf, 0.0, Vector2(z, z))

func _rope(a: Vector2, b: Vector2, d: float) -> void:
	draw_line(a, b, ROPE, d, true)
	draw_line(a - Vector2(1, 1), b - Vector2(1, 1), Color("d9b875"), d * 0.28, true)

func _rig() -> void:
	var lx: float = float(w.pulley_cfg["lx"]); var rx: float = float(w.pulley_cfg["rx"]); var pw: float = float(w.pulley_cfg["w"])
	var hy: float = 115.0; var z: float = game.cam_zoom; var bxf := _world_xf()
	_rope(Vector2(lx + 31, hy - 31), Vector2(rx - 31, hy - 31), 7.0)
	for i in 2:
		var x: float = w.centre(i); var y: float = w.surface(i, w.travel); var hub := Vector2(x, hy)
		_rope(Vector2(x, hy), Vector2(x, y - 83.0), 7.0)
		draw_line(hub, Vector2(hub.x, -5.0), Color("11232b"), 15.0, true)
		draw_set_transform(bxf + hub * z, -w.travel / 31.0, Vector2(z, z))
		_part(Rect2(482, 26, 296, 296), Rect2(-38, -38, 76, 76))
		draw_set_transform(bxf, 0.0, Vector2(z, z))
		for q in [-1, 1]: _rope(Vector2(x, y - 83.0), Vector2(x + q * (pw * 0.41), y + 5.0), 5.0)
		draw_circle(Vector2(x, y - 83.0), 9.0, ROPE); draw_circle(Vector2(x, y - 83.0), 5.0, Color("f3c170"))
		_part(Rect2(23, 443, 950, 151), Rect2(x - pw * 0.5, y - 3, pw, 35))

func _bell_at(bell_pos: Vector2, is_win: bool, mode: String) -> void:
	var age = t - game.struck
	var theta = 0.49 * sin(age * 10.0) * exp(-age) if is_win else 0.025 * sin(t * 1.3 + game.wind_vis * 2.0)
	_halo(bell_pos, 220.0, Color("ffbc58") if mode == "RESCUE" else Color("ffe28a"), 0.66)
	var at = bell_pos - Vector2(0, 99)
	_rope(Vector2(at.x, -40.0), at + Vector2(0, 18), 9.0)
	var bxf: Vector2 = _world_xf() if game.mode == "PLAY" else (game.editor.canvas_rect().position - game.editor.cam_pos * game.editor.zoom if game.mode == "EDITOR" else Vector2.ZERO)
	var z: float = game.cam_zoom if game.mode == "PLAY" else (game.editor.zoom if game.mode == "EDITOR" else 1.0)
	draw_set_transform(bxf + at * z, theta, Vector2(z, z))
	draw_line(Vector2(0, 86), Vector2(0, 140), Color("653916"), 7.0)
	draw_circle(Vector2(0, 139), 12.0, Color("914424")); draw_circle(Vector2(2, 137), 9.0, Color("ffc457"))
	_part(Rect2(43, 11, 364, 358), Rect2(-62, 5, 124, 122), Color(1.15, 1.03, 0.85))
	if mode == "RESCUE": _relic(3, Rect2(-22, 54, 44, 44), Color(1.1, 1.05, 0.92))
	draw_set_transform(bxf, 0.0, Vector2(z, z))
	if is_win:
		for i in 3:
			var k = age - i * 0.33
			if k > 0.0 and k < 1.65:
				draw_arc(bell_pos, 72.0 + 360.0 * k, 0.0, TAU, 96, Color(1, 0.90, 0.65, 0.65 * (1.0 - k / 1.65)), 4.0 * (1.0 - k / 1.65) + 1.0, true)

func _draw_divergence_ghosts() -> void:
	for a in w.people:
		if not a.diverged: continue
		var age = float(w.tick - a.diverge_tick) / 120.0
		if age > 2.6: continue
		var alpha = clampf(1.0 - age / 2.6, 0.0, 1.0) * 0.50
		_halo(a.ghost_p - Vector2(0, 32), 48.0, TEAL, alpha)
		draw_arc(a.ghost_p - Vector2(0, 32), 24.0 + age * 28.0, 0.0, TAU, 32, Color(IVORY, alpha * 0.6), 1.4, true)

func _draw_prop(p_idx: int) -> void:
	var pr = w.props[p_idx]
	if pr.dead: return
	var z: float = game.cam_zoom; var bxf := _world_xf()
	var base = pr.p + Vector2(0, -pr.h * 0.5)
	var squ = Vector2(1.0 + 0.16 * pr.squash, 1.0 - 0.16 * pr.squash) * z
	if w.is_phase_buoyant() and pr.mass < 0.50 and pr.kind != "hover":
		_halo(base, 86.0, TEAL, 0.45 + 0.12 * sin(t * 7.0))
		if pr.strained:
			# Pinned under heavy weight while trying to rise -> subtle trembling upward teal chevrons!
			base.x += sin(t * 52.0) * 1.8
			for ri in 2:
				var uy: float = base.y - 18.0 - fposmod(t * 48.0 + ri * 24.0, 44.0)
				draw_polyline(PackedVector2Array([Vector2(base.x - 10, uy + 5), Vector2(base.x, uy), Vector2(base.x + 10, uy + 5)]), Color(TEAL, 0.65), 1.8, true)
	if pr.kind == "stillstone":
		_halo(base, 92.0, BRASS, 0.34 + 0.08 * sin(t * 2.5))
		draw_set_transform(bxf + base * z, pr.angle, squ); _relic(0, Rect2(-55, -55, 110, 110))
	elif pr.kind == "orb":
		_halo(base, 80.0, Color("ff7652"), 0.38 + 0.08 * sin(t * 4.5))
		draw_set_transform(bxf + base * z, pr.angle, squ); _relic(1, Rect2(-49, -49, 98, 98))
	elif pr.kind == "drift":
		_halo(base, 82.0, TEAL, 0.34 + 0.08 * sin(t * 3.0))
		draw_set_transform(bxf + base * z, pr.angle, squ); _relic(2, Rect2(-60, -56, 120, 112))
	elif pr.kind == "hover":
		_halo(base, 92.0 if pr.hover_locked else 68.0, TEAL, (0.68 if pr.hover_locked else 0.30) + 0.08 * sin(t * 6.0))
		draw_set_transform(bxf + base * z, pr.angle, squ); _relic_v2(0, Rect2(-42, -42, 84, 84))
		if pr.hover_locked: draw_arc(Vector2.ZERO, 40.0 + sin(t * 7.0) * 2.5, 0.0, TAU, 36, Color(TEAL, 0.72), 1.8, true)
	elif pr.kind == "anvil":
		draw_set_transform(bxf + base * z, pr.angle, squ); _relic_v2(1, Rect2(-45, -45, 90, 90))
	else:
		draw_set_transform(bxf + base * z, pr.angle, squ); _part(Rect2(842, 43, 308, 293), Rect2(-34, -33, 68, 66))
	draw_set_transform(bxf, 0.0, Vector2(z, z))

func _doll(i: int) -> void:
	var a = w.people[i]
	if a.dead or not a.spawned: return
	var past = (i < w.people.size() - 1)
	var z: float = game.cam_zoom; var bxf := _world_xf()
	if past: _halo(a.p - Vector2(0, 34), 92.0, TEAL if not a.has_lantern else BRASS, 0.42 + 0.08 * sin(t * 3.0))
	elif a.snap_flash > 0.05: _halo(a.p - Vector2(0, 34), 112.0, BRASS_BRIGHT, 0.62 * a.snap_flash)
	if a.has_lantern: _halo(a.p - Vector2(-a.face * 24, 34), 210.0, Color("ffbc54"), 0.65 + 0.10 * sin(t * 5.0))
	if a.foot != w.FREE:
		draw_set_transform(bxf + a.p * z, 0.0, Vector2(z, 0.18 * z))
		draw_circle(Vector2.ZERO, 26.0, Color("000e1780"))
		draw_set_transform(bxf, 0.0, Vector2(z, z))
	var crouch_k = 0.72 if a.crouch else 1.0
	var stretch = (1.0 - 0.19 * a.squash + (0.08 if a.v.y < -150.0 else 0.0)) * crouch_k
	var sx = (1.0 + 0.21 * a.squash - (0.06 if a.v.y < -150.0 else 0.0)) * (1.16 if a.crouch else 1.0)
	var jump = float(a.foot == w.FREE)
	var step = sin(a.walk) * clampf(absf(a.v.x) / 260.0, 0.0, 1.0) * (1.0 - jump)
	var lean = 0.08 * a.face * clampf(absf(a.v.x) / 360.0, 0.0, 1.0)
	var sz = Vector2(a.face * sx, stretch) * z
	draw_set_transform(bxf + a.p * z, lean, sz)
	var scarf = Color("4ce0d6") if past else Color("dc361c")
	var flap = clampf(sin(t * 7.0 + i * 2.1) * (0.07 + absf(a.v.x) * 0.00025) + game.wind_vis * 0.08, -0.22, 0.22)
	draw_set_transform(bxf + (a.p + Vector2(-9.0 * a.face, -36.0) * Vector2(sx, stretch)) * z, lean + flap * a.face, Vector2(a.face, 1.0) * z)
	_prop_v7_sub(Rect2(1250, 944, 292, 124), Rect2(-42.0, -10.0, 44.0, 20.0), scarf)
	draw_set_transform(bxf + a.p * z, lean, sz)
	for q in [-1, 1]: _part(Rect2(1625, 750, 147, 270), Rect2(q * 7 - 6 + q * step * 11, -25 - absf(step) * 3, 14, 26), Color.WHITE, past)
	_part(Rect2(1235, 444, 288, 260), Rect2(-23, -43 + absf(step) * 2.5, 46, 35), Color.WHITE, past)
	if a.carry_kind >= 0:
		for q in [-1, 1]:
			draw_line(Vector2(q * 12, -29), Vector2(q * 23, -72), scarf, 9.0, true)
			draw_circle(Vector2(q * 24, -71), 5.0, Color("112432"))
	else:
		_part(Rect2(1610, 449, 115, 254), Rect2(2 - step * 7, -33 + 3 * step, 12, 25), Color.WHITE, past)
	var head = a.p + Vector2(sin(lean) * 52.0, -53.0 * stretch)
	draw_set_transform(bxf + head * z, lean + a.v.x * 0.00028 - a.face * 0.06 * jump, sz)
	_part(Rect2(1236, 12, 370, 370), Rect2(-29, -31, 58, 58), Color.WHITE, past)
	if a.carried_by >= 0 or a.snap_flash > 0.15 or a.v.length() > 860.0:
		draw_circle(Vector2(5, -2), 4.2, IVORY); draw_circle(Vector2(14, -2), 4.2, IVORY)
	elif fposmod(t + i * 1.7, 3.8) > 3.68:
		draw_rect(Rect2(1, -5, 17, 6), Color("0e1921"))
	draw_set_transform(bxf, 0.0, Vector2(z, z))
	if a.has_lantern:
		_relic(3, Rect2(a.p.x + a.face * 30.0 - 28, a.p.y - 80.0 + sin(t * 5.0) * 5.0, 56, 60), Color(1.15, 1.08, 0.95))

func _draw_editor_scene() -> void:
	var ed = game.editor
	var cfg: Dictionary = ed.cfg
	var ws: Vector2 = ed.world_size()
	var th: Dictionary = THEMES[clampi(int(cfg.get("theme", 6)), 0, THEMES.size() - 1)]
	_draw_scrolling_backdrop(int(cfg.get("backdrop", 0)), th["bg_tint"], ed.cam_pos.x, ed.cam_pos.y)
	draw_rect(Rect2(0, 0, 1600, 900), th["haze"])
	var cr: Rect2 = ed.canvas_rect()
	draw_set_transform(cr.position - ed.cam_pos * ed.zoom, 0.0, Vector2(ed.zoom, ed.zoom))
	draw_rect(Rect2(0, 0, ws.x, ws.y), Color(BRASS, 0.30), false, 2.5 / ed.zoom)
	if ed.show_grid:
		var gx := 0.0
		while gx <= ws.x: draw_line(Vector2(gx, 0), Vector2(gx, ws.y), Color(1, 1, 1, 0.045), 1.0 / ed.zoom); gx += 40.0
		var gy := 0.0
		while gy <= ws.y: draw_line(Vector2(0, gy), Vector2(ws.x, gy), Color(1, 1, 1, 0.045), 1.0 / ed.zoom); gy += 40.0
	var wa: Array = cfg.get("water", [ws.y + 40.0, ws.y + 40.0, ws.y + 40.0])
	if float(wa[0]) < ws.y + 10.0:
		draw_rect(Rect2(0, float(wa[0]), ws.x, maxf(20.0, ws.y - float(wa[0]))), Color(0.10, 0.62, 0.68, 0.20))
		draw_line(Vector2(0, float(wa[0])), Vector2(ws.x, float(wa[0])), TEAL, 2.2 / ed.zoom)
	_draw_decors(cfg.get("decors", []))
	_draw_circuit_wires()
	_draw_monolithic_ledges(cfg.get("ledges", []), th["accent"])
	for c in cfg.get("crumbles", []): _prop_v7_sub(Rect2(438, 546, 322, 106), Rect2(c["x1"] - 3, c["y"] - 2, c["x2"] - c["x1"] + 6, c.get("h", 28.0) + 4))
	for hz in cfg.get("hazards", []): _prop_v7_sub(Rect2(40, 482, 320, 256), Rect2(hz["x"] - 2, hz["y"] - 24, hz["w"] + 4, hz.get("h", 30.0) + 26))
	for bp in cfg.get("bounce_pads", []): _prop_v7_sub(Rect2(852, 558, 294, 144), Rect2(bp["x"] - 40, bp["y"] - 36, 80, 38))
	for pl in cfg.get("plates", []): _prop_v7_sub(Rect2(1230, 572, 340, 86), Rect2(pl["x"] - pl["w"] * 0.5 - 8, pl["y"] - 24, pl["w"] + 16, 26), CH_COLS.get(pl.get("ch", "A"), BRASS).lerp(Color.WHITE, 0.36))
	for lv in cfg.get("levers", []):
		_prop_v7_sub(Rect2(542, 840, 114, 286), Rect2(lv["x"] - 16, lv["y"] - 68, 32, 74), CH_COLS.get(lv.get("ch", "A"), BRASS).lerp(Color.WHITE, 0.36))
		_prop_v7_sub(Rect2(74, 952, 252, 174), Rect2(lv["x"] - 26, lv["y"] - 34, 52, 36))
	for gt in cfg.get("gates", []):
		_prop_v7_sub(Rect2(916, 828, 168, 344), Rect2(gt["x"] - 2, gt["y"], gt["w"] + 4, gt["h"]))
		draw_rect(Rect2(gt["x"], gt["y"], gt["w"], gt["h"]), Color(CH_COLS.get(gt.get("ch", "A"), BRASS), 0.55), false, 2.0)
	for rg in cfg.get("relic_gates", []):
		draw_rect(Rect2(rg["x"], rg["y"], rg["w"], rg["h"]), Color(0.18, 0.92, 0.84, 0.22))
		draw_rect(Rect2(rg["x"], rg["y"], rg["w"], rg["h"]), TEAL, false, 2.0)
	for z in cfg.get("zones", []): draw_rect(z["rect"], Color(BRASS if z.get("kind") == "gale" else TEAL, 0.14))
	var sp: Vector2 = cfg["spawn"]
	_halo(sp - Vector2(0, 34), 84.0, TEAL, 0.38)
	_part(Rect2(1235, 444, 288, 260), Rect2(sp.x - 22, sp.y - 43, 44, 34))
	_part(Rect2(1236, 12, 370, 370), Rect2(sp.x - 27, sp.y - 82, 54, 54))
	_bell_at(cfg["bell"], false, str(cfg.get("bell_mode", "ANY")))
	for pr in cfg.get("props", []):
		var p: Vector2 = pr["p"] - Vector2(0, 32)
		match pr["kind"]:
			"stillstone": _relic(0, Rect2(p.x - 55, p.y - 55, 110, 110))
			"orb": _relic(1, Rect2(p.x - 49, p.y - 49, 98, 98))
			"drift": _relic(2, Rect2(p.x - 60, p.y - 56, 120, 112))
			"hover": _relic_v2(0, Rect2(p.x - 40, p.y - 40, 80, 80))
			"anvil": _relic_v2(1, Rect2(p.x - 42, p.y - 42, 84, 84))
			_: _part(Rect2(842, 43, 308, 293), Rect2(p.x - 34, p.y - 33, 68, 66))
	if not ed.selected.is_empty(): draw_arc(ed._selected_anchor(), 26.0 / ed.zoom, 0.0, TAU, 32, BRASS_BRIGHT, 2.4 / ed.zoom, true)
	if ed.dragging_rect:
		var r: Rect2 = ed.preview_drag_rect()
		draw_rect(r, Color(BRASS, 0.22), true)
		draw_rect(r, BRASS_BRIGHT, false, 2.2 / ed.zoom)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_ambient_motes(env: String, accent: Color) -> void:
	for i in 48:
		var mx: float = fposmod(i * 279.62 + t * (7.0 + game.wind_vis * 110.0) - game.cam_pos.x * 0.35, 1600.0)
		var my: float = fposmod(i * 143.82 - t * (32.0 if env == "GRAVITY" else 6.0), 860.0) + 10.0 * sin(t + i)
		draw_circle(Vector2(mx, my), 1.3 + 0.7 * cos(t + i), Color(accent, 0.36))

func _draw_rewind_tether() -> void:
	# 1. Unwound Future Ribbon (visualizes the exact future timeline being peeled back -> reveals Shift+R Mid-Loop Split!)
	if game.rewinding and not game.rewound_backup.is_empty():
		var f_trace: Array = game.rewound_backup.get("trace", [])
		var start_idx: int = maxi(0, int(w.tick / 4))
		var future_pts: Array = []
		var last_live := Vector2.ZERO
		for ti in range(start_idx, f_trace.size()):
			var fp: Vector2 = f_trace[ti]
			if fp.y < 9000.0:
				future_pts.append(fp - Vector2(0, 32))
				last_live = fp
		if future_pts.size() >= 2:
			for fi in range(0, future_pts.size() - 1, 2):
				var fa := clampf(1.0 - float(fi) / float(future_pts.size()), 0.14, 0.62)
				draw_line(future_pts[fi], future_pts[fi + 1], Color(TEAL, fa), 2.2, true)
			# Cross-Echo Resonance Markers: tiny gold diamonds where an active Echo intersects this path at the same tick!
			for att in game.attempts:
				var e_tr: Array = att.get("trace", [])
				for ti in range(start_idx, mini(f_trace.size(), e_tr.size()), 3):
					var fp2: Vector2 = f_trace[ti]
					var ep2: Vector2 = e_tr[ti]
					if fp2.y < 9000.0 and ep2.y < 9000.0 and fp2.distance_to(ep2) < 95.0:
						var mp := (fp2 + ep2) * 0.5 - Vector2(0, 34)
						draw_colored_polygon(PackedVector2Array([mp + Vector2(0, -6), mp + Vector2(6, 0), mp + Vector2(0, 6), mp + Vector2(-6, 0)]), Color(BRASS_BRIGHT, 0.85))
						break
			# Translucent future-self silhouette marker at the furthest unwound point
			if last_live.y < 9000.0:
				_halo(last_live - Vector2(0, 34), 68.0, TEAL, 0.28 + 0.08 * sin(t * 6.0))
				draw_arc(last_live - Vector2(0, 34), 22.0, 0.0, TAU, 32, Color(TEAL, 0.42), 1.4, true)
				draw_circle(last_live - Vector2(0, 52), 9.0, Color(TEAL, 0.34))

	# 2. Live Elastic Rewind Trail + Charge Arc Ring around hero (pulses radiant gold inside Sweet Spot!)
	var active_trail: Array = game.rewind_trail if (game.rewinding and not game.anchor_active) else (game.snap_coyote_trail if game.snap_coyote > 0.0 else [])
	var snap_v: Vector2 = game.current_snap_candidate()
	var charged := (snap_v != Vector2.ZERO)
	if active_trail.size() >= 2:
		draw_polyline(PackedVector2Array(active_trail), Color(BRASS_BRIGHT if charged else TEAL, 0.78 if charged else 0.44), 5.0 if charged else 2.8, true)
	if game.rewinding and not game.anchor_active:
		var p_ring: Vector2 = w.active().p - Vector2(0, 36)
		var charge_ratio := clampf(game.rewind_vel.length() / 780.0, 0.0, 1.0)
		var sweet: bool = game.rewind_sweet_spot
		draw_arc(p_ring, 48.0, 0.0, TAU, 48, Color(IVORY, 0.14), 1.2, true)
		if charge_ratio > 0.04:
			draw_arc(p_ring, 48.0, -PI * 0.5, -PI * 0.5 + TAU * charge_ratio, 48, BRASS_BRIGHT if sweet else TEAL, 3.2 if sweet else 2.2, true)
		if sweet:
			_halo(p_ring, 88.0, BRASS_BRIGHT, 0.42 + 0.14 * sin(t * 14.0))
	if charged and (game.rewinding or game.snap_coyote > 0.0):
		var p0: Vector2 = w.active().p - Vector2(0, 32)
		_halo(p0, 96.0, BRASS, 0.50)
		for step_i in range(1, 13):
			var dt_s = float(step_i) * 0.055
			draw_circle(p0 + snap_v * dt_s + Vector2(0, 0.5 * w.gravity * dt_s * dt_s), 4.6 * (1.0 - float(step_i) / 18.0), Color(BRASS_BRIGHT, (1.0 - float(step_i) / 13.5) * 0.85))
	if not game.broken_tether.is_empty():
		var d = clampf((t - game.broken_tether[0]) / 0.65, 0.0, 1.0)
		for i in game.broken_tether[1].size():
			draw_circle(game.broken_tether[1][i] + Vector2.from_angle(i * 1.9 + 0.5) * (95.0 * d), 4.0 - d * 3.0, Color(BRASS_BRIGHT, (1.0 - d) * 0.85))

func _draw_stasis_dome() -> void:
	var c: Vector2 = game.anchor_player_p - Vector2(0, 38)
	_halo(c, 165.0, BRASS, 0.48 + 0.08 * sin(t * 7.0))
	draw_arc(c, 92.0 + sin(t * 5.0) * 3.0, 0.0, TAU, 64, Color(BRASS_BRIGHT, 0.78), 2.2, true)

func _draw_splashes() -> void:
	for s in game.splash:
		var age = t - s[0]; var kind: String = s[1]; var pos: Vector2 = s[2]
		if kind in ["snap", "split", "resonance", "diverge", "bounce", "bounce_pad", "hover_lock", "bump", "spike_hit", "anvil_drop", "chrono_lever"]:
			var d = age / (0.65 if kind in ["snap", "split", "resonance", "diverge", "chrono_lever"] else 0.42)
			if d >= 0.0 and d < 1.0:
				var col = Color("d88cff") if kind == "chrono_lever" else (EMBER if kind == "spike_hit" else (TEAL if kind in ["hover_lock", "diverge", "split"] else BRASS_BRIGHT))
				draw_arc(pos, 16.0 + (165.0 if kind in ["snap", "resonance", "anvil_drop"] else 105.0) * d, 0.0, TAU, 48, Color(col, 0.88 * (1.0 - d)), 4.0 * (1.0 - d) + 1.0, true)
			continue
		var d = age / (1.6 if kind == "bell" else 0.45)
		if d < 0.0 or d >= 1.0: continue
		for i in (44 if kind == "bell" else 12):
			var v = Vector2.from_angle(i * 2.4) * (57.0 + float((i * 103) % 187))
			if kind != "bell": v.y = -absf(v.y)
			draw_circle(pos + age * v + Vector2(0, age * age * 280.0), (2.8 + float(i % 4)) * (1.0 - d), Color(TEAL if kind == "water" else IVORY, 1.0 - d * 0.85))

# ==============================================================================
# TRUE BORDERLESS UI & WHISPER-QUIET ONE-TIME WORLD KEY GLYPHS
# ==============================================================================

func _txt(x: float, y: float, s: String, sz := 22, col := IVORY, align := HORIZONTAL_ALIGNMENT_CENTER, width := 1400.0) -> void:
	var pos = Vector2(x - width * 0.5, y) if align == HORIZONTAL_ALIGNMENT_CENTER else Vector2(x, y)
	hud.draw_string_outline(game.korean, pos, s, align, width, sz, 3, Color(0.015, 0.024, 0.036, 0.80 * col.a))
	hud.draw_string(game.korean, pos, s, align, width, sz, col)

func _diamond(c: Vector2, r: float, col: Color, filled := true) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if filled: hud.draw_colored_polygon(pts, col)
	else: hud.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), col, 1.3, true)

func _editorial_item(id: String, x: float, y: float, label: String, selected := false, sz := 24) -> void:
	var r := Rect2(x - 16, y - sz - 8, 340, sz + 22)
	game.ui_buttons.append({"id": id, "rect": r})
	var active: bool = selected or r.has_point(game.mouse_vp)
	if active:
		hud.draw_line(Vector2(x - 24, y - sz * 0.3), Vector2(x - 6, y - sz * 0.3), BRASS_BRIGHT, 1.5, true)
		_diamond(Vector2(x - 30, y - sz * 0.3), 3.6, BRASS_BRIGHT)
	_txt(x + (10.0 if active else 0.0), y, label, sz, BRASS_BRIGHT if active else Color(IVORY, 0.68), HORIZONTAL_ALIGNMENT_LEFT, 420.0)

# Borderless hairline-flanked centered action link (used on Atlas, Victory, Settings!)
func _hairline_link(id: String, center: Vector2, label: String, highlight := false, width := 210.0, sz := 20) -> void:
	var r := Rect2(center.x - width * 0.5, center.y - 20, width, 40)
	game.ui_buttons.append({"id": id, "rect": r})
	var act: bool = highlight or r.has_point(game.mouse_vp)
	var col := BRASS_BRIGHT if act else Color(IVORY, 0.72)
	_txt(center.x, center.y + sz * 0.35, label, sz, col)
	var lw := width * (0.44 if act else 0.24)
	hud.draw_line(Vector2(center.x - lw, center.y + 18), Vector2(center.x + lw, center.y + 18), Color(BRASS_BRIGHT if act else BRASS, 0.68 if act else 0.28), 1.2)
	if act:
		_diamond(Vector2(center.x - lw - 10, center.y + 18), 3.0, BRASS_BRIGHT)
		_diamond(Vector2(center.x + lw + 10, center.y + 18), 3.0, BRASS_BRIGHT)

# Ultra-tiny, soft, borderless world-anchored key glyph (NO box! Shown ONCE ever!)
func _key_glyph(pos: Vector2, key_lbl: String, alpha_scale := 1.0) -> void:
	var p := Vector2(clampf(pos.x, 48.0, 1552.0), clampf(pos.y, 48.0, 852.0))
	var breath := 0.78 + 0.22 * sin(t * 3.0)
	var a := clampf(0.56 * breath * alpha_scale, 0.0, 0.72)
	var float_y := sin(t * 2.4) * 3.0
	var c := p + Vector2(0, float_y)
	if key_lbl.length() <= 1:
		hud.draw_arc(c, 15.0, 0.0, TAU, 32, Color(IVORY, a * 0.68), 1.1, true)
	else:
		var hw := maxf(22.0, float(key_lbl.length()) * 5.2 + 9.0)
		hud.draw_line(c + Vector2(-hw, 12), c + Vector2(hw, 12), Color(IVORY, a * 0.45), 1.0, true)
	hud.draw_string_outline(game.korean, c + Vector2(-60, 5.5), key_lbl, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14, 2, Color(0.01, 0.018, 0.028, a * 0.65))
	hud.draw_string(game.korean, c + Vector2(-60, 5.5), key_lbl, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14, Color(IVORY, a * 1.18))

func _btn_slim(id: String, r: Rect2, label: String, selected := false, accent := false, sz := 18) -> void:
	game.ui_buttons.append({"id": id, "rect": r})
	var act: bool = selected or accent or r.has_point(game.mouse_vp)
	hud.draw_rect(r, BTN_HOVER if act else BTN_BG, true)
	hud.draw_rect(r, BRASS_BRIGHT if act else PANEL_BORDER, false, 1.3 if act else 1.0)
	_txt(r.get_center().x, r.get_center().y + sz * 0.35, label, sz, BRASS_BRIGHT if act else IVORY)

func _draw_hud() -> void:
	game.ui_buttons.clear()
	if game.until > t:
		var toast_a := clampf((game.until - t) / 0.4, 0.0, 1.0)
		var ty := 72.0 if game.mode == "EDITOR" else 34.0
		_txt(800, ty + 24, game.last_msg, 17, Color(BRASS_BRIGHT, toast_a))

	if game.settings_open: _draw_settings_modal(); return
	if game.mode == "HOME": _draw_home_ui(); return
	if game.mode == "CHAPTERS": _draw_constellation_atlas(); return
	if game.mode == "EDITOR": _draw_editor_ui(); return

	w = _cur_world()
	if w == null: return
	if cinema_bar > 0.02:
		var bh = 38.0 * cinema_bar
		hud.draw_rect(Rect2(0, 0, 1600, bh), Color("040a0fee"))
		hud.draw_rect(Rect2(0, 900.0 - bh, 1600, bh), Color("040a0fee"))
		_txt(800, 888, "HIGHLIGHT REPLAY   ·   Tab 종료", 16, Color(BRASS, 0.78 * cinema_bar))
		return
	if game.paused: _draw_pause_modal(); return

	_draw_diegetic_astrolabe()

	# Quiet fade-out Chapter Title on entry
	var enter_age = t - game.stage_enter_time
	if enter_age < 2.6 or (not game.running and game.attempts.is_empty()):
		var fade = clampf(enter_age / 0.45, 0.0, 1.0)
		if game.running or not game.attempts.is_empty(): fade = clampf(1.0 - (enter_age - 1.6), 0.0, 1.0)
		if fade > 0.02:
			_txt(800, 62, str(w.cfg.get("chapter", "")), 16, Color(BRASS, 0.78 * fade))
			_txt(800, 98, str(w.cfg["name"]), 34, Color(IVORY, 0.94 * fade))
			hud.draw_line(Vector2(720, 114), Vector2(880, 114), Color(BRASS, 0.36 * fade), 1.0)
			_diamond(Vector2(800, 114), 3.0, Color(BRASS, 0.65 * fade))

	# Serene borderless Victory screen (smooth gradient veil, NO box!)
	if w.win:
		for st_i in 12:
			var a := float(st_i) / 12.0 * 0.78
			hud.draw_rect(Rect2(0, 620.0 + st_i * 24.0, 1600, 26.0), Color(0.012, 0.020, 0.032, a))
		var line := "종 이   울 렸 다"
		if w.striker >= w.PROP_BASE: line = "던진 유물이 종을 울렸다"
		elif w.striker < game.attempts.size(): line = "그날의 내가 종을 울렸다" if w.cfg.get("bell_mode") == "RESCUE" else "지난번의 내가 종을 울렸다"
		_txt(800, 728, line, 30, BRASS_BRIGHT)
		_hairline_link("win_next", Vector2(560, 792), "다음 성소" if not game.playing_custom else "편집기로", true, 160.0, 19)
		_hairline_link("win_replay", Vector2(800, 792), "리플레이", false, 140.0, 19)
		_hairline_link("win_copy_replay", Vector2(1030, 792), "코드 복사", false, 140.0, 19)
		return

	# Subtle borderless top-right glyphs (`V` + `Esc`)
	var v_r := Rect2(1338, 22, 110, 32)
	game.ui_buttons.append({"id": "toggle_vista", "rect": v_r})
	_txt(1393, 44, "V" if not game.vista_zoom_on else "V · 근접", 15, BRASS_BRIGHT if (game.vista_zoom_on or v_r.has_point(game.mouse_vp)) else Color(MUTED, 0.56))
	var esc_r := Rect2(1476, 22, 92, 32)
	game.ui_buttons.append({"id": "open_pause", "rect": esc_r})
	_txt(1522, 44, "Esc", 15, BRASS_BRIGHT if esc_r.has_point(game.mouse_vp) else Color(MUTED, 0.56))

	# Minimalist Off-screen Bell diamond pointer
	var bell_scr: Vector2 = (w.bell - game.cam_pos) * game.cam_zoom
	if not game.vista_zoom_on and (bell_scr.x > 1580.0 or bell_scr.x < 20.0):
		var right_side := (bell_scr.x > 1580.0)
		var cy := clampf(bell_scr.y, 120.0, 740.0)
		var cx := 1538.0 if right_side else 62.0
		_diamond(Vector2(cx + (20.0 if right_side else -20.0), cy), 4.5, Color(BRASS_BRIGHT, 0.85))
		_txt(cx - (8.0 if right_side else -8.0), cy + 5.0, "%dm" % int(round(absf(w.bell.x - w.active().p.x) / 50.0)), 13, Color(BRASS_BRIGHT, 0.78))

	# Whisper-thin Blueprint Minimap on wide maps
	if (not game.vista_zoom_on) and (w.world_w > 1800.0 or w.world_h > 960.0):
		var mw := 172.0; var mh := clampf(mw * w.world_h / w.world_w, 52.0, 82.0)
		var mr := Rect2(1576.0 - mw, 876.0 - mh, mw, mh)
		hud.draw_rect(mr, Color(0.015, 0.025, 0.04, 0.42), true)
		hud.draw_rect(mr, Color(BRASS, 0.22), false, 1.0)
		var sx: float = mr.size.x / w.world_w; var sy: float = mr.size.y / w.world_h
		for l in w.cfg.get("ledges", []):
			hud.draw_rect(Rect2(mr.position.x + l[0] * sx, mr.position.y + l[2] * sy, maxf(1.0, (l[1] - l[0]) * sx), maxf(1.5, (l[3] - l[2]) * sy)), Color(IVORY, 0.24))
		hud.draw_circle(mr.position + Vector2(w.bell.x * sx, w.bell.y * sy), 2.8, BRASS_BRIGHT)
		hud.draw_circle(mr.position + Vector2(w.active().p.x * sx, w.active().p.y * sy), 2.4, IVORY)
		hud.draw_rect(Rect2(mr.position.x + game.cam_pos.x * sx, mr.position.y + game.cam_pos.y * sy, (1600.0 / game.cam_zoom) * sx, (900.0 / game.cam_zoom) * sy), Color(BRASS, 0.36), false, 1.0)

	_draw_diegetic_key_hints()

func _draw_diegetic_astrolabe() -> void:
	var c := Vector2(54, 54)
	var env := str(w.cfg.get("env", "CALM"))
	hud.draw_arc(c, 22.0, 0.0, TAU, 48, Color(BRASS, 0.24), 1.0, true)
	for i in 3:
		var ang := -PI * 0.5 + float(i) * TAU / 3.0
		var dot := c + Vector2(cos(ang), sin(ang)) * 22.0
		var active: bool = (i == int(w.cycle))
		var past: bool = (i < int(w.cycle))
		if active: _hud_halo(dot, 16.0, BRASS, 0.55)
		hud.draw_circle(dot, 4.4 if active else 2.6, BRASS_BRIGHT if active else (TEAL if past else Color(MUTED, 0.30)))
	var law_lbl := ""
	match env:
		"TIDE": law_lbl = "수위 상승"
		"WIND": law_lbl = "기류"
		"GRAVITY": law_lbl = "저중력"
		"FROST": law_lbl = "빙결" if w.cycle == 1 else ("수면 결빙" if w.cycle >= 2 else "")
		"DILATE": law_lbl = "점성" if w.cycle == 1 else ("탄성 가속" if w.cycle >= 2 else "")
		"MONSOON": law_lbl = "서풍" if w.cycle == 1 else ("동풍" if w.cycle >= 2 else "")
		"PHASE": law_lbl = "유물 부양" if w.cycle == 1 else ("감속 하강" if w.cycle >= 2 else "")
	if not law_lbl.is_empty():
		_txt(90, 59, law_lbl, 14, Color(BRASS_BRIGHT, 0.72), HORIZONTAL_ALIGNMENT_LEFT, 180.0)

# Tiny, whisper-quiet, object-anchored ONE-TIME key glyphs — NEVER shown again once learned!
func _draw_diegetic_key_hints() -> void:
	var a = w.active()
	var a_scr: Vector2 = (a.p - game.cam_pos) * game.cam_zoom

	# 1. Active Rewind affordances (anchored directly to kinetic arc & unwound future-self silhouette!)
	if game.rewinding or game.snap_coyote > 0.0:
		if game.current_snap_candidate() != Vector2.ZERO and not bool(game.learned.get("snap", false)):
			_key_glyph(a_scr + Vector2(46, -82), "Space", 1.1)
		if game.rewinding and not game.anchor_active and game.attempts.size() < 3 and not bool(game.learned.get("split", false)) and not game.rewound_backup.is_empty():
			var f_trace: Array = game.rewound_backup.get("trace", [])
			var s_idx: int = maxi(0, int(w.tick / 4))
			var future_p := Vector2.ZERO
			var has_f := false
			for ti in range(s_idx, f_trace.size()):
				var fp: Vector2 = f_trace[ti]
				if fp.y < 9000.0:
					future_p = fp; has_f = true
			if has_f and future_p.distance_to(a.p) > 58.0:
				_key_glyph((future_p - Vector2(0, 88) - game.cam_pos) * game.cam_zoom, "R", 1.05)
		return

	# 2. Direct object-anchored [E] glyphs (works on ALL stages, only ONCE per category!)
	if game.running and not a.dead:
		var gr = w.can_grab_hint(w.people.size() - 1)
		if gr[0] == 2 and not bool(game.learned.get("lever", false)):
			_key_glyph((Vector2(w.levers[gr[1]].x, w.levers[gr[1]].y - 74) - game.cam_pos) * game.cam_zoom, "E")
		elif gr[0] == 0 and not bool(game.learned.get("grab", false)):
			var pr = w.props[gr[1]]
			_key_glyph((Vector2(pr.p.x, pr.p.y - pr.h - 24) - game.cam_pos) * game.cam_zoom, "E")
		elif gr[0] == 1 and not bool(game.learned.get("grab_self", false)):
			_key_glyph((Vector2(w.people[gr[1]].p.x, w.people[gr[1]].p.y - 92) - game.cam_pos) * game.cam_zoom, "E")

	# 3. Dead prompt (tiny Shift / R only if not yet learned!)
	if a.dead:
		if not bool(game.learned.get("rewind", false)):
			_key_glyph(a_scr + Vector2(0, -88), "Shift", 1.1)
		elif not bool(game.learned.get("echo", false)):
			_key_glyph(a_scr + Vector2(0, -88), "R", 1.1)
		return

	# 4. Stillstone Anchor hint (ANY stage, once!)
	if not bool(game.learned.get("anchor", false)) and a.carry_kind == 0 and w.props[a.carry_id].kind == "stillstone":
		_key_glyph(a_scr + Vector2(0, -130), "Shift")
		return

	# 5. Core verb glyphs — track-agnostic so BOTH Main Campaign I and Tutorial I introduce them ONCE!
	var on_plate := false
	for pl in w.plates:
		if pl.pressed and absf(a.p.x - pl.x) < pl.w * 0.65: on_plate = true
	if not bool(game.learned.get("move", false)):
		_key_glyph(a_scr + Vector2(-58, -46), "A")
		_key_glyph(a_scr + Vector2(58, -46), "D")
	elif on_plate and not bool(game.learned.get("echo", false)) and game.running and game.attempts.size() < 3:
		_key_glyph(a_scr + Vector2(0, -96), "R")
	elif not bool(game.learned.get("jump", false)):
		_key_glyph(a_scr + Vector2(0, -96), "Space")
	elif not bool(game.learned.get("echo", false)) and game.running and game.attempts.size() < 3:
		var spawn_dx: float = absf(a.p.x - float(w.cfg["spawn"].x))
		if spawn_dx > 240.0 or w.tick > 150:
			_key_glyph(a_scr + Vector2(0, -96), "R")
	elif not bool(game.learned.get("rewind", false)) and game.running:
		# Show Shift right as the player has an echo, is falling fast, or stands in Tutorial II's pit
		var in_pit: bool = (w.track == "tutorial" and w.stage == 1 and a.p.x >= 545.0 and a.p.x <= 990.0 and a.p.y > 530.0)
		if in_pit or game.attempts.size() >= 1 or a.v.y > 420.0:
			_key_glyph(a_scr + Vector2(0, -96), "Shift")

func _draw_home_ui() -> void:
	_txt(148, 224, "A   G   A   I   N", 64, IVORY, HORIZONTAL_ALIGNMENT_LEFT, 720.0)
	hud.draw_line(Vector2(148, 252), Vector2(468, 252), Color(BRASS, 0.48), 1.2)
	_diamond(Vector2(308, 252), 3.6, BRASS_BRIGHT)
	_txt(150, 286, "시간의 탄성과 잔향", 18, Color(BRASS, 0.78), HORIZONTAL_ALIGNMENT_LEFT, 480.0)
	var items := [
		["home_continue", "여정 계속하기" if game.unlocked_main > 0 else "여정 시작"],
		["home_chapters", "성소 지도"],
		["home_tutorials", "기믹 입문"],
		["home_editor", "성소 공방"],
		["home_settings", "설정"],
		["home_quit", "종료"],
	]
	for i in items.size():
		_editorial_item(items[i][0], 172.0, 392.0 + i * 62.0, items[i][1], game.menu_sel == i, 23)

func _draw_constellation_atlas() -> void:
	hud.draw_rect(Rect2(0, 0, 1600, 900), Color(0.012, 0.020, 0.032, 0.85), true)
	hud.draw_arc(Vector2(800, 410), 340.0, 0.0, TAU, 96, Color(BRASS, 0.12), 1.0, true)
	hud.draw_arc(Vector2(800, 410), 240.0, t * 0.04, t * 0.04 + PI * 1.5, 72, Color(BRASS, 0.10), 0.9, true)

	var wing_names: Array = Campaigns.WING_NAMES
	for wi in 4:
		var wx := 370.0 + wi * 185.0
		var r := Rect2(wx - 70, 56, 140, 42)
		game.ui_buttons.append({"id": "wing_%d" % wi, "rect": r})
		var active: bool = (game.chapter_tab == "campaign" and game.wing_idx == wi)
		_txt(wx, 84, wing_names[wi], 21, BRASS_BRIGHT if (active or r.has_point(game.mouse_vp)) else Color(MUTED, 0.58))
		if active: hud.draw_line(Vector2(wx - 32, 96), Vector2(wx + 32, 96), BRASS_BRIGHT, 1.4)
	var tut_r := Rect2(1150, 56, 160, 42)
	game.ui_buttons.append({"id": "tab_tutorial", "rect": tut_r})
	var tut_act: bool = (game.chapter_tab == "tutorial")
	_txt(1230, 84, "기믹 입문", 19, TEAL if (tut_act or tut_r.has_point(game.mouse_vp)) else Color(MUTED, 0.56))
	if tut_act: hud.draw_line(Vector2(1194, 96), Vector2(1266, 96), TEAL, 1.4)

	var trk: String = game.chapter_tab
	var stages_list: Array = game.room.get_stages(trk)
	var unl: int = game.track_unlocked(trk)
	var cl: Dictionary = game.track_cleared(trk)
	var bt: Dictionary = game.track_best(trk)
	var base_idx: int = (game.wing_idx * 6) if trk == "campaign" else 0

	for i in 5:
		var open_edge: bool = ((base_idx + i + 1) <= unl)
		hud.draw_line(ATLAS_NODES[i], ATLAS_NODES[i + 1], Color(BRASS if open_edge else MUTED, 0.36 if open_edge else 0.12), 1.2, true)

	for i in 6:
		var gid: int = base_idx + i
		var stg: Dictionary = stages_list[gid]
		var pos: Vector2 = ATLAS_NODES[i]
		var locked: bool = (gid > unl)
		var done: bool = cl.has(gid)
		var par_ok: bool = done and int(bt.get(gid, 99)) <= int(stg["par"])
		var sel: bool = (int(game.menu_sel) == i)
		var hit_r := Rect2(pos.x - 62, pos.y - 62, 124, 124)
		game.ui_buttons.append({"id": "chapter_%d" % gid, "rect": hit_r})
		if hit_r.has_point(game.mouse_vp): game.menu_sel = i; sel = true

		var accent: Color = THEMES[clampi(int(stg["theme"]), 0, THEMES.size() - 1)]["accent"]
		if sel and not locked:
			hud.draw_arc(pos, 48.0 + sin(t * 2.8) * 3.0, 0.0, TAU, 48, Color(BRASS_BRIGHT, 0.45), 1.2, true)
		if locked:
			hud.draw_arc(pos, 24.0, 0.0, TAU, 36, Color(MUTED, 0.24), 1.1, true)
			hud.draw_circle(pos, 3.0, Color(MUTED, 0.26))
		elif done:
			_hud_halo(pos, 64.0, BRASS if par_ok else TEAL, 0.56)
			hud.draw_arc(pos, 30.0, 0.0, TAU, 48, BRASS_BRIGHT if par_ok else TEAL, 1.8, true)
			_diamond(pos, 10.0 if par_ok else 7.0, BRASS_BRIGHT if par_ok else TEAL)
		else:
			_hud_halo(pos, 72.0, accent, 0.58)
			hud.draw_arc(pos, 30.0, 0.0, TAU, 48, IVORY, 1.8, true)
			hud.draw_circle(pos, 6.2, BRASS_BRIGHT)

		_txt(pos.x, pos.y + 62, str(stg["chapter"]), 17, Color(MUTED, 0.36) if locked else (BRASS_BRIGHT if sel else Color(IVORY, 0.85)))

	var fgid: int = base_idx + clampi(game.menu_sel, 0, 5)
	var fstg: Dictionary = stages_list[fgid]
	var flocked: bool = (fgid > unl)
	hud.draw_line(Vector2(500, 622), Vector2(1100, 622), Color(BRASS, 0.26), 1.0)
	_txt(800, 682, "봉인된 성소" if flocked else str(fstg["name"]), 38, Color(MUTED, 0.50) if flocked else IVORY)
	if flocked:
		_txt(800, 734, "이전 성소를 통과하면 열립니다", 17, Color(MUTED, 0.48))
	else:
		_hairline_link("enter_selected", Vector2(800, 738), "입 장", true, 180.0, 20)

	# Quiet borderless back link
	var back_r := Rect2(44, 824, 150, 36)
	game.ui_buttons.append({"id": "back_home", "rect": back_r})
	_txt(54, 848, "←  처음 화면", 16, BRASS_BRIGHT if back_r.has_point(game.mouse_vp) else Color(MUTED, 0.65), HORIZONTAL_ALIGNMENT_LEFT, 160.0)

func _draw_pause_modal() -> void:
	hud.draw_rect(Rect2(0, 0, 1600, 900), Color(0.012, 0.020, 0.032, 0.86), true)
	_txt(800, 232, str(w.cfg.get("name", "성소")), 36, IVORY)
	hud.draw_line(Vector2(620, 264), Vector2(980, 264), Color(BRASS, 0.60), 1.3)
	_diamond(Vector2(800, 264), 4.0, BRASS_BRIGHT)
	var items := [
		["pause_resume", "계속하기"],
		["pause_restart", "다시 시작"],
		["pause_settings", "설정"],
		["pause_chapters", "성소 공방" if game.playing_custom else "성소 지도"],
		["pause_home", "처음 화면"],
	]
	for i in items.size():
		_editorial_item(items[i][0], 722.0, 348.0 + i * 62.0, items[i][1], game.menu_sel == i, 23)

func _draw_volume_bar(y: float, label: String, val: float, id_dn: String, id_up: String) -> void:
	_txt(520, y + 6, label, 20, Color(IVORY, 0.86), HORIZONTAL_ALIGNMENT_LEFT, 160)
	var dn_r := Rect2(720, y - 16, 36, 32)
	game.ui_buttons.append({"id": id_dn, "rect": dn_r})
	_txt(738, y + 6, "−", 22, BRASS_BRIGHT if dn_r.has_point(game.mouse_vp) else MUTED)
	# Sleek thin brass meter line
	hud.draw_line(Vector2(772, y), Vector2(992, y), Color(MUTED, 0.30), 2.0)
	var fill_x := 772.0 + 220.0 * clampf(val, 0.0, 1.0)
	hud.draw_line(Vector2(772, y), Vector2(fill_x, y), BRASS_BRIGHT, 2.6)
	_diamond(Vector2(fill_x, y), 5.2, BRASS_BRIGHT)
	var up_r := Rect2(1008, y - 16, 36, 32)
	game.ui_buttons.append({"id": id_up, "rect": up_r})
	_txt(1026, y + 6, "+", 22, BRASS_BRIGHT if up_r.has_point(game.mouse_vp) else MUTED)

func _draw_settings_modal() -> void:
	hud.draw_rect(Rect2(0, 0, 1600, 900), Color(0.012, 0.020, 0.032, 0.90), true)
	_txt(800, 208, "설  정", 36, IVORY)
	hud.draw_line(Vector2(540, 238), Vector2(1060, 238), Color(BRASS, 0.44), 1.1)
	var st: Dictionary = game.save_state["settings"]
	_draw_volume_bar(318.0, "효과음", float(st.get("sfx_vol", 0.85)), "sfx_down", "sfx_up")
	_draw_volume_bar(386.0, "배경음", float(st.get("bgm_vol", 0.75)), "bgm_down", "bgm_up")
	_hairline_link("toggle_shake", Vector2(800, 456), "화면 흔들림  ·  " + ("켜짐" if bool(st.get("shake_on", true)) else "꺼짐"), false, 280.0, 19)
	_hairline_link("toggle_fs", Vector2(800, 518), "전체 화면  ·  " + ("켜짐" if get_window().mode == Window.MODE_FULLSCREEN else "꺼짐"), false, 280.0, 19)
	_hairline_link("reset_progress", Vector2(800, 580), "한 번 더 눌러 초기화 확정" if game.confirm_reset_save else "전체 기록 초기화", false, 280.0, 18)
	_hairline_link("close_settings", Vector2(800, 668), "돌아가기", true, 160.0, 20)

func _draw_editor_ui() -> void:
	var ed = game.editor
	hud.draw_rect(Rect2(0, 0, 1600, 58), Color(0.016, 0.024, 0.038, 0.96), true)
	hud.draw_line(Vector2(0, 58), Vector2(1600, 58), Color(BRASS, 0.32), 1.1)
	for b in ed.top_buttons:
		_btn_slim("ed_" + b["id"], b["rect"], b["label"], false, bool(b.get("accent", false)), 14)
	if ed.show_inspector:
		var px: float = 1600.0 - ed.INSPECTOR_W
		hud.draw_rect(Rect2(px, 58, ed.INSPECTOR_W, 768), Color(0.018, 0.028, 0.044, 0.94), true)
		hud.draw_line(Vector2(px, 58), Vector2(px, 826), Color(BRASS, 0.30), 1.1)
		var ws: Vector2 = ed.world_size()
		var wa: Array = ed.cfg.get("water", [ws.y + 40.0, ws.y + 40.0, ws.y + 40.0])
		_txt(px + ed.INSPECTOR_W * 0.5, 84, "성소 설계", 16, BRASS_BRIGHT)
		_txt(px + ed.INSPECTOR_W * 0.5, 119, "너비  %d" % int(ws.x), 15, IVORY)
		_txt(px + ed.INSPECTOR_W * 0.5, 159, "높이  %d" % int(ws.y), 15, IVORY)
		_txt(px + ed.INSPECTOR_W * 0.5, 323, "수위  %d" % int(wa[0]), 15, TEAL)
		for ib in ed.insp_buttons: _btn_slim("ed_" + ib["id"], ib["rect"], ib["label"], false, false, 14)
	hud.draw_rect(Rect2(0, 826, 1600, 74), Color(0.016, 0.024, 0.038, 0.96), true)
	hud.draw_line(Vector2(0, 826), Vector2(1600, 826), Color(BRASS, 0.32), 1.1)
	for cb in ed.cat_buttons: _btn_slim("edcat_%d" % cb["idx"], cb["rect"], cb["label"], int(ed.cat_idx) == int(cb["idx"]), false, 14)
	for tb in ed.tool_buttons: _btn_slim("edtool_" + str(tb["id"]), tb["rect"], tb["label"], str(ed.tool_id) == str(tb["id"]), false, 15)
	var mr: Rect2 = ed.minimap_rect
	var ws_m: Vector2 = ed.world_size()
	hud.draw_rect(mr, Color(0.018, 0.028, 0.044, 0.84), true)
	hud.draw_rect(mr, Color(BRASS, 0.38), false, 1.0)
	var sx: float = mr.size.x / ws_m.x; var sy: float = mr.size.y / ws_m.y
	for l in ed.cfg.get("ledges", []):
		hud.draw_rect(Rect2(mr.position.x + l[0] * sx, mr.position.y + l[2] * sy, maxf(1.0, (l[1] - l[0]) * sx), maxf(1.5, (l[3] - l[2]) * sy)), Color(IVORY, 0.32))
	hud.draw_circle(mr.position + Vector2(ed.cfg["spawn"].x * sx, ed.cfg["spawn"].y * sy), 3.0, TEAL)
	hud.draw_circle(mr.position + Vector2(ed.cfg["bell"].x * sx, ed.cfg["bell"].y * sy), 3.4, BRASS_BRIGHT)
	var cr: Rect2 = ed.canvas_rect()
	hud.draw_rect(Rect2(mr.position.x + ed.cam_pos.x * sx, mr.position.y + ed.cam_pos.y * sy, (cr.size.x / ed.zoom) * sx, (cr.size.y / ed.zoom) * sy), Color(BRASS, 0.62), false, 1.1)
	_txt(760, 816, "WASD/휠클릭: 이동  ·  휠: 줌  ·  Ctrl+Z/Y: 취소/복구  ·  우클릭: 삭제  ·  F: 전체보기", 14, Color(MUTED, 0.72))
