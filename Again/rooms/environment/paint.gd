extends Node2D
# 월드 좌표를 화면으로 옮겨 배경, 물체, 플레이어와 조작 안내를 그린다.
# ── 조준 표시 조정 ──────────────────────────────────────────────────────
# 수치는 1600×900 기준 화면 px다. 아래 값을 바꿔도 실제 물리와 사거리는 변하지 않는다.
# 금색 점 반지름. 점을 더 선명하게 하려면 2.35 → 3.0. 외곽선은 반경을 1.35px 더 크게 그린다.
# 점의 간격과 예측 시간은 world.gd의 PATH_INTERVAL, PATH_TICKS에서 조정한다.
const DOT_RADIUS := 2.35
# 화살표와 점선은 같은 금색을 쓴다. 각 불투명도의 기본값은 save_data.gd의 AIM_DEFAULTS에서 바꾼다.
const AIM_GOLD := Color(1.0, 0.85, 0.48)
const AIM_INK := Color(0.02, 0.035, 0.055)
# 표시 막대의 시작 위치와 길이(px). 클릭한 좌표를 %로 바꿀 때도 같은 값을 사용한다.
const BAR_LEFT := 772.0
const BAR_WIDTH := 220.0
# 반발 화살표는 몸 중심에서 24px 떨어진 곳부터 62px까지 그려 실제 길이는 38px다.
# 길게 보이려면 끝점만 72로 늘린다. 끝점은 시작점 + 화살촉 길이보다 크게 설정한다.
const ARROW_START := 24.0
const ARROW_END := 62.0
# 화살촉의 길이와 반쪽 폭. 폭을 8 → 10으로 올리면 좌우로 더 벌어진다.
const ARROW_HEAD := 12.0
const ARROW_HALF_WIDTH := 8.0
# 화살표 선 두께(px). 기존 색상과 크기는 유지하고 아래 불투명도로 밝기를 조정한다.
const ARROW_STROKE := 3.5
# 화살촉이 34%일 때 꼬리는 34 × 0.50 = 17%다. 1.0이면 선 전체가 같은 농도다.
const ARROW_TAIL_RATIO := 0.50
# 외곽선도 설정값에 비례해 약해진다. 0%에서 검은 윤곽만 남는 현상을 방지한다.
const ARROW_OUTLINE_RATIO := 0.30

const Campaigns = preload("res://data/campaigns.gd")
const World = preload("res://systems/simulation/world.gd")
const BACKDROP_SHADER = preload("res://assets/shaders/backdrop_feather.gdshader")

const BACKDROPS = [
	preload("res://assets/textures/ruins.png"),          # 0
	preload("res://assets/textures/bg_clockwork.png"),   # 1
	preload("res://assets/textures/ruins_wind.png"),     # 2
	preload("res://assets/textures/bg_foundry.png"),     # 3
	preload("res://assets/textures/bg_observatory.png"), # 4
	preload("res://assets/textures/ruins_shrine.png"),   # 5
	preload("res://assets/textures/bg_crypt.png"),       # 6
	preload("res://assets/textures/bg_archive.png"),     # 7
	preload("res://assets/textures/bg_crypt.png"),       # 8
	preload("res://assets/textures/bg_cathedral.png"),   # 9
]

const LEDGE_TILE = preload("res://assets/textures/ledge_tile.png")
const ARCH_RUINS = preload("res://assets/textures/arch_ruins.png")
const PROPS_DARK = preload("res://assets/textures/props_dark.png")
const FG_FRAME = preload("res://assets/textures/fg_frame.png")
const CAST = preload("res://assets/textures/cast.png")
const PILGRIM = preload("res://assets/textures/pilgrim.png")
const PILGRIM_ANIM = preload("res://assets/textures/pilgrim_anim.png")
const RELICS = preload("res://assets/textures/relics.png")
const RELICS_V2 = preload("res://assets/textures/relics_v2.png")
const PROPS_V7 = preload("res://assets/textures/props_v7.png")

# v18.0 Hand-Painted Stylized Dark Fairy-Tale Pilot Assets (Zones 0 & 1 + Child Character)
const PILOT_FG = preload("res://assets/textures/pilot/fg_silhouette.png")
const PILOT_ROCK = preload("res://assets/textures/pilot/terrain_rock_body.png")
const PILOT_ROCK_N = preload("res://assets/textures/pilot/terrain_rock_body_n.png")
const PILOT_RIMS = preload("res://assets/textures/pilot/terrain_rim_caps.png")
const PILOT_RIMS_N = preload("res://assets/textures/pilot/terrain_rim_caps_n.png")
const PILOT_ARCH = preload("res://assets/textures/pilot/props_arch_pilot.png")
const PILOT_ARCH_N = preload("res://assets/textures/pilot/props_arch_pilot_n.png")
const PILOT_MECH = preload("res://assets/textures/pilot/props_mech_pilot.png")
const PILOT_MECH_N = preload("res://assets/textures/pilot/props_mech_pilot_n.png")
const CHILD_A = preload("res://assets/textures/pilot/child_pilgrim_a.png")

# Cast props kept from cast.png
const R_BELL := Rect2(46, 12, 360, 352)
const R_WHEEL := Rect2(482, 26, 296, 296)
const R_CRATE := Rect2(846, 42, 302, 296)
const R_PLATFORM := Rect2(32, 448, 940, 142)

# New Dark Gothic Pilgrim Atlas (res/pilgrim.png — 4x2 grid of 400x400 cells)
var pl_head := Rect2(48, 108, 246, 204)
var pl_torso := Rect2(504, 69, 193, 263)
var pl_arm := Rect2(964, 98, 72, 213)
var pl_leg := Rect2(1372, 92, 85, 213)
var pl_tail := Rect2(60, 534, 291, 135)
var pl_cape := Rect2(421, 463, 268, 286)
var pl_lantern := Rect2(951, 454, 98, 241)
var pl_husk := Rect2(1323, 467, 148, 271)

const R_STILLSTONE := Rect2(64, 64, 232, 232)
const R_ORB := Rect2(416, 56, 250, 250)
const R_DRIFT := Rect2(774, 20, 252, 242)
const R_GEAR := Rect2(1482, 48, 276, 264)

const R_HOVER := Rect2(40, 40, 280, 280)
const R_ANVIL := Rect2(400, 40, 280, 280)
const R_BRAZIER := Rect2(760, 30, 280, 300)

const P_PILLAR := Rect2(120, 22, 160, 356)
const P_STATUE := Rect2(510, 18, 180, 360)
const P_BANNER := Rect2(888, 26, 224, 348)
const P_CHAIN := Rect2(1344, 16, 112, 368)
const P_SPIKE := Rect2(36, 480, 328, 258)
const P_CRUMBLE := Rect2(436, 548, 328, 108)
const P_BOUNCE := Rect2(850, 558, 300, 146)
const P_PLATE := Rect2(1228, 560, 344, 100)
const P_LEVER_BASE := Rect2(68, 962, 264, 166)
const P_LEVER_ARM := Rect2(544, 844, 112, 286)
const P_GATE := Rect2(912, 826, 176, 348)

const IVORY := Color("e6dfd2")
const MUTED := Color("7d868c")
const BRASS := Color("9a7844")
const BRASS_HI := Color("c4a46c")
const PEWTER := Color("74828a")
const COPPER := Color("7c4a38")
const IRON_CRIMSON := Color("6c2c2e")
const ANTIQUE_HALO := Color("a8864e")

const THEMES = [
	{"top": Color("050709"), "mid": Color("0e1316"), "bot": Color("06090b"), "sun": Color("7d6b52"), "stone": Color("1a2024"), "side": Color("0b0f12"), "top_rim": Color("485052"), "moss": Color("1a241b"), "fog": Color("12171b"), "star": 0.08},
	{"top": Color("070605"), "mid": Color("14100d"), "bot": Color("080605"), "sun": Color("826042"), "stone": Color("221b17"), "side": Color("0e0b09"), "top_rim": Color("54463b"), "moss": Color("1e2018"), "fog": Color("16120f"), "star": 0.04},
	{"top": Color("06080b"), "mid": Color("14171c"), "bot": Color("080a0d"), "sun": Color("6e6a62"), "stone": Color("1e2026"), "side": Color("0c0e11"), "top_rim": Color("4d5258"), "moss": Color("1a221d"), "fog": Color("15191e"), "star": 0.10},
	{"top": Color("070504"), "mid": Color("150e0c"), "bot": Color("080504"), "sun": Color("784834"), "stone": Color("211714"), "side": Color("0e0907"), "top_rim": Color("4f3c34"), "moss": Color("1b1a14"), "fog": Color("170f0d"), "star": 0.03},
	{"top": Color("04070a"), "mid": Color("0d151b"), "bot": Color("050a0e"), "sun": Color("65727c"), "stone": Color("171f26"), "side": Color("0a0e12"), "top_rim": Color("455460"), "moss": Color("152120"), "fog": Color("0f171c"), "star": 0.18},
	{"top": Color("060609"), "mid": Color("121118"), "bot": Color("07060a"), "sun": Color("746a5c"), "stone": Color("1d1b24"), "side": Color("0c0b10"), "top_rim": Color("4d4a56"), "moss": Color("191c18"), "fog": Color("14131a"), "star": 0.22},
	{"top": Color("050709"), "mid": Color("0e1317"), "bot": Color("06090b"), "sun": Color("826e4e"), "stone": Color("1b2024"), "side": Color("0c0f12"), "top_rim": Color("4b504e"), "moss": Color("19241a"), "fog": Color("12171b"), "star": 0.07},
	{"top": Color("050708"), "mid": Color("101517"), "bot": Color("06090a"), "sun": Color("77674c"), "stone": Color("1d2020"), "side": Color("0c0e0e"), "top_rim": Color("4a504d"), "moss": Color("18241e"), "fog": Color("131718"), "star": 0.05},
	{"top": Color("060507"), "mid": Color("141012"), "bot": Color("080607"), "sun": Color("705240"), "stone": Color("201a1c"), "side": Color("0d0a0b"), "top_rim": Color("4d4343"), "moss": Color("1b1d17"), "fog": Color("161213"), "star": 0.04},
	{"top": Color("04080a"), "mid": Color("0b1619"), "bot": Color("050a0d"), "sun": Color("647875"), "stone": Color("162124"), "side": Color("0a1012"), "top_rim": Color("445453"), "moss": Color("142420"), "fog": Color("0e191c"), "star": 0.09},
]

const BELL_ZONES = [5, 11, 18, 24]
const BLEND_HALF := 450.0 # 900px smooth spatial crossfade corridor across EVERY seam!

var game
@onready var draw_layers: Array[Node2D] = [
	$"../Interactables", $"../Architecture", $"../Actors", $"../Effects", $Foreground,
	owner.get_node("UI/Menu"), owner.get_node("UI/HUD")
]
var glow_tex: ImageTexture
var backdrop_layer: Node2D
var backdrop_panels: Array = []
var backdrop_has_v: Array = []
var ledge_vis_y2_cache: Array = []
var rock_polys: Array = []
var rock_top_counts: Array = []
var arch_cache_built := false
var arch_back: Array = []   # drawn BEFORE ledges (pipes, chains, piers, buried gears, broken pillars, vault spans)
var arch_front: Array = []  # drawn AFTER ledges (rubble slopes, corner spalls, ceiling fractures, corbels)
var arch_fg: Array = []     # drawn in FG overlay at 1.04x parallax (dark cavernous framing crags)
var sea_rect: ColorRect
var post_layer: CanvasLayer
var post_rect: ColorRect
var post_mat: ShaderMaterial
var cur_blend_a := 0
var cur_blend_b := 0
var cur_blend_w := 0.0
var fog_phase := 0.0
var pilot_rock_ct: CanvasTexture
var pilot_rim_ct: CanvasTexture
var pilot_arch_ct: CanvasTexture
var pilot_mech_ct: CanvasTexture
var pilot_far_rect: TextureRect
var pilot_mid_rect: TextureRect
var pilot_lights: Array = []
var rewind_ghosts: Array = []
var rewind_ghost_cd := 0.0
var rewind_ghost_last_p := Vector2(-99999.0, -99999.0)
var mood_override := 0

func clear_rewind_ghosts() -> void:
	rewind_ghosts.clear()
	rewind_ghost_cd = 0.0
	rewind_ghost_last_p = Vector2(-99999.0, -99999.0)

func _mood_cfg() -> Dictionary:
	match mood_override:
		1: # LIMBO 먹빛 느와르 (Chiaroscuro Ash)
			return {
				"far": Color(0.54, 0.58, 0.62), "mid": Color(0.24, 0.27, 0.30),
				"fog": Color(0.14, 0.16, 0.18, 0.34), "rock_mul": 0.42, "cap_col": Color(0.32, 0.35, 0.38),
				"rim_a": 0.62, "lantern_e": 1.65, "brazier_e": 1.25, "brazier_c": Color(1.0, 0.68, 0.34),
				"moon_e": 0.42, "player_e": 0.58, "amb": 0.88, "pow": 1.18, "vig": 0.54, "tint": 0.04,
				"desat": 0.82, "grade": Vector3(0.92, 0.96, 1.02), "exp": 0.78, "vig_ui": 0.62,
			}
		2: # 심해 남청 (Hollow Knight Deep Indigo)
			return {
				"far": Color(0.38, 0.52, 0.68), "mid": Color(0.18, 0.28, 0.40),
				"fog": Color(0.10, 0.18, 0.28, 0.38), "rock_mul": 0.68, "cap_col": Color(0.38, 0.48, 0.62),
				"rim_a": 0.48, "lantern_e": 1.85, "brazier_e": 1.55, "brazier_c": Color(1.0, 0.58, 0.22),
				"moon_e": 0.68, "player_e": 0.62, "amb": 0.88, "pow": 1.12, "vig": 0.44, "tint": 0.06,
				"desat": 0.10, "grade": Vector3(0.84, 0.94, 1.12), "exp": 0.74, "vig_ui": 0.54,
			}
		3: # 녹슨 지하실 (Little Nightmares Rust & Soot)
			return {
				"far": Color(0.46, 0.48, 0.42), "mid": Color(0.24, 0.25, 0.22),
				"fog": Color(0.12, 0.13, 0.11, 0.44), "rock_mul": 0.64, "cap_col": Color(0.40, 0.40, 0.34),
				"rim_a": 0.38, "lantern_e": 1.70, "brazier_e": 1.48, "brazier_c": Color(1.0, 0.52, 0.18),
				"moon_e": 0.44, "player_e": 0.54, "amb": 0.86, "pow": 1.15, "vig": 0.68, "tint": 0.05,
				"desat": 0.34, "grade": Vector3(1.06, 0.98, 0.84), "exp": 0.68, "vig_ui": 0.78,
			}
		4: # 달빛 다크 동화 (Balanced Moonlit Gothic)
			return {
				"far": Color(0.48, 0.58, 0.70), "mid": Color(0.26, 0.34, 0.44),
				"fog": Color(0.16, 0.22, 0.30, 0.32), "rock_mul": 0.78, "cap_col": Color(0.46, 0.54, 0.64),
				"rim_a": 0.42, "lantern_e": 1.55, "brazier_e": 1.25, "brazier_c": Color(1.0, 0.58, 0.24),
				"moon_e": 0.62, "player_e": 0.56, "amb": 0.92, "pow": 1.07, "vig": 0.36, "tint": 0.04,
				"desat": 0.08, "grade": Vector3(0.94, 0.98, 1.04), "exp": 0.82, "vig_ui": 0.46,
			}
		5: # 촛불 칠흑 성소 (Candlelit Pitch Chiaroscuro)
			return {
				"far": Color(0.26, 0.34, 0.42), "mid": Color(0.12, 0.16, 0.22),
				"fog": Color(0.06, 0.09, 0.12, 0.42), "rock_mul": 0.58, "cap_col": Color(0.34, 0.40, 0.48),
				"rim_a": 0.50, "lantern_e": 2.30, "brazier_e": 2.05, "brazier_c": Color(1.0, 0.60, 0.22),
				"moon_e": 1.05, "player_e": 0.95, "amb": 0.74, "pow": 1.22, "vig": 0.62, "tint": 0.10,
				"desat": 0.18, "grade": Vector3(0.96, 0.94, 0.92), "exp": 0.60, "vig_ui": 0.82,
			}
		_:
			return {
				"far": Color(0.68, 0.78, 0.88), "mid": Color(0.38, 0.48, 0.58),
				"fog": Color(0.24, 0.32, 0.40, 0.28), "rock_mul": 1.00, "cap_col": Color(0.56, 0.64, 0.72),
				"rim_a": 0.36, "lantern_e": 1.48, "brazier_e": 1.18, "brazier_c": Color(1.0, 0.56, 0.24),
				"moon_e": 0.62, "player_e": 0.56, "amb": 0.98, "pow": 1.03, "vig": 0.22, "tint": 0.04,
				"desat": 0.0, "grade": Vector3(1.0, 1.0, 1.0), "exp": 1.0, "vig_ui": 0.36,
			}

func _child_cell(col: int, row: int) -> Rect2:
	return Rect2(float(col) * 400.0, float(row) * 400.0, 400.0, 400.0)

func _pilot_cell(col: int, row: int) -> Rect2:
	return Rect2(float(col) * 512.0, float(row) * 512.0, 512.0, 512.0)

func _make_ct(diff: Texture2D, norm: Texture2D, repeat_on := false) -> CanvasTexture:
	var ct := CanvasTexture.new()
	ct.diffuse_texture = diff
	ct.normal_texture = norm
	if repeat_on:
		ct.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return ct

func _is_pilot_zone(zi: int) -> bool:
	return zi == 0 or zi == 1

func _pilot_blend_factor() -> float:
	if game == null or game.room == null:
		return 0.0
	var gx: float = game.cam_pos.x + 800.0 / maxf(0.1, game.cam_zoom)
	if gx < 3720.0:
		return 1.0
	return clampf(1.0 - (gx - 3720.0) / 760.0, 0.0, 1.0)

func _anim_cell(col: int, row: int) -> Rect2:
	return Rect2(float(col) * 400.0, float(row) * 400.0, 400.0, 400.0)

func _arch_cell(col: int, row: int) -> Rect2:
	return Rect2(float(col) * 400.0, float(row) * 400.0, 400.0, 400.0)

func _dark_cell(col: int, row: int) -> Rect2:
	return Rect2(float(col) * 400.0, float(row) * 400.0, 400.0, 400.0)

func _bake_glow_texture() -> ImageTexture:
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in sz:
		for x in sz:
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var d: float = sqrt(dx * dx + dy * dy)
			if d >= 1.0:
				img.set_pixel(x, y, Color(1, 1, 1, 0))
			else:
				var u: float = 1.0 - d
				img.set_pixel(x, y, Color(1, 1, 1, clampf(u * u * u * exp(-d * d * 1.6), 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

func _ready() -> void:
	game = owner
	z_index = 0
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	glow_tex = _bake_glow_texture()

	# World-anchored fixed parallax backdrop panels (NO magical crossfade swapping!)
	backdrop_layer = $Backdrops
	# Build real normal-mapped CanvasTextures for v18.0 Pilot (Zones 0 & 1)
	pilot_rock_ct = _make_ct(PILOT_ROCK, PILOT_ROCK_N, true)
	pilot_rim_ct = _make_ct(PILOT_RIMS, PILOT_RIMS_N, false)
	pilot_arch_ct = _make_ct(PILOT_ARCH, PILOT_ARCH_N, false)
	pilot_mech_ct = _make_ct(PILOT_MECH, PILOT_MECH_N, false)

	pilot_far_rect = $Far
	pilot_mid_rect = $Mid
	for pl in $Lights.get_children():
		if pl is PointLight2D:
			pl.texture = glow_tex
			pilot_lights.append(pl)
	for zi in Campaigns.SECTORS.size():
		var sc: Dictionary = Campaigns.SECTORS[zi]
		var ra := Rect2(sc["origin"], sc["size"])
		var has_above := false
		var has_below := false
		for oz in Campaigns.SECTORS.size():
			if oz == zi: continue
			var osc: Dictionary = Campaigns.SECTORS[oz]
			var rb := Rect2(osc["origin"], osc["size"])
			var ox: float = minf(ra.end.x, rb.end.x) - maxf(ra.position.x, rb.position.x)
			if ox > 220.0:
				if absf(rb.end.y - ra.position.y) < 120.0:
					has_above = true
				if absf(ra.end.y - rb.position.y) < 120.0:
					has_below = true
		backdrop_has_v.append(has_above or has_below)

		var tr := TextureRect.new()
		var t_idx: int = clampi(int(sc.get("theme", 6)), 0, BACKDROPS.size() - 1)
		tr.texture = BACKDROPS[t_idx]
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.clip_contents = true
		tr.modulate = Color(0.50, 0.54, 0.60, 1.0)
		var bmat := ShaderMaterial.new()
		bmat.shader = BACKDROP_SHADER
		bmat.set_shader_parameter("fade_l", 0.18)
		bmat.set_shader_parameter("fade_r", 0.18)
		bmat.set_shader_parameter("fade_t", 0.24 if has_above else 0.05)
		bmat.set_shader_parameter("fade_b", 0.24 if has_below else 0.05)
		bmat.set_shader_parameter("alpha_mul", 0.72)
		tr.material = bmat
		tr.visible = false
		backdrop_layer.add_child(tr)
		backdrop_panels.append(tr)

	sea_rect = $Sea
	post_layer = $PostProcessing
	post_layer.show()
	post_rect = $PostProcessing/Chiaroscuro
	post_mat = post_rect.material

func _ensure_bedrock_cache(w: World) -> void:
	if ledge_vis_y2_cache.size() == w.all_ledges.size():
		return
	ledge_vis_y2_cache.resize(w.all_ledges.size())
	for li in w.all_ledges.size():
		var l: Array = w.all_ledges[li]
		var x1: float = float(l[0])
		var x2: float = float(l[1])
		var y2: float = float(l[3])
		var zi: int = int(l[4])
		var zb: Rect2 = w.zone_boxes[zi]
		var vis_y2: float = y2
		if y2 >= zb.end.y - 24.0:
			var limit_y: float = y2 + 860.0
			for oz in w.zone_boxes.size():
				if oz == zi: continue
				var ob: Rect2 = w.zone_boxes[oz]
				var ov_x: float = minf(x2, ob.end.x) - maxf(x1, ob.position.x)
				if ov_x > 8.0 and ob.position.y >= y2 - 12.0 and ob.position.y < limit_y:
					limit_y = ob.position.y
			vis_y2 = maxf(y2, limit_y)
		ledge_vis_y2_cache[li] = vis_y2

func _update_world_backdrops() -> void:
	if backdrop_panels.is_empty() or game == null or game.room == null:
		return
	var z: float = game.cam_zoom
	var cam_center: Vector2 = game.cam_pos + Vector2(800.0, 450.0) / z
	var vp := Rect2(-140.0, -140.0, 1880.0, 1180.0)
	var PX := 0.36
	var PY := 0.26
	for zi in Campaigns.SECTORS.size():
		var sc: Dictionary = Campaigns.SECTORS[zi]
		var zs: Vector2 = sc["size"]
		var zc: Vector2 = (sc["origin"] as Vector2) + zs * 0.5
		var rel: Vector2 = zc - cam_center
		var scr_c: Vector2 = Vector2(800.0, 450.0) + Vector2(rel.x * PX, rel.y * PY) * z
		var ph: float = (maxf(760.0, zs.y * PY + 360.0) if bool(backdrop_has_v[zi]) else maxf(960.0, zs.y * PY + 380.0)) * z
		var pw: float = maxf(ph * 1.65, zs.x * PX + 460.0) * z
		var rc := Rect2(scr_c - Vector2(pw, ph) * 0.5, Vector2(pw, ph))
		var panel: TextureRect = backdrop_panels[zi]
		var pf_hide: float = _pilot_blend_factor()
		if _is_pilot_zone(zi) or pf_hide > 0.85:
			panel.visible = false
		elif vp.intersects(rc):
			panel.visible = true
			panel.position = rc.position
			panel.size = rc.size
			panel.modulate = Color(0.50, 0.54, 0.60, 1.0 - pf_hide)
		else:
			panel.visible = false

	# v18.0 Luminous misty far sanctuary + receding ruined gothic midground (inverted depth!)
	var pf: float = _pilot_blend_factor()
	var mc: Dictionary = _mood_cfg()
	if pilot_far_rect != null:
		pilot_far_rect.visible = (pf > 0.01)
		if pilot_far_rect.visible:
			var f_w: float = maxf(1840.0, 2120.0 * maxf(0.84, z))
			var f_h: float = f_w * (9.0 / 16.0)
			var f_ox: float = -clampf((cam_center.x - 1200.0) * 0.14, -220.0, 320.0)
			var f_oy: float = -clampf((cam_center.y - 520.0) * 0.10, -140.0, 140.0)
			pilot_far_rect.position = Vector2(800.0 - f_w * 0.5 + f_ox, 450.0 - f_h * 0.5 + f_oy)
			pilot_far_rect.size = Vector2(f_w, f_h)
			var fc: Color = mc["far"]
			pilot_far_rect.modulate = Color(fc.r, fc.g, fc.b, pf)
	if pilot_mid_rect != null:
		pilot_mid_rect.visible = (pf > 0.01)
		if pilot_mid_rect.visible:
			var m_w: float = maxf(1780.0, 2240.0 * maxf(0.76, z))
			var m_h: float = m_w * (9.0 / 16.0)
			var m_ox: float = -clampf((cam_center.x - 1350.0) * 0.34, -460.0, 620.0)
			var m_oy: float = -clampf((cam_center.y - 520.0) * 0.22, -180.0, 180.0)
			pilot_mid_rect.position = Vector2(800.0 - m_w * 0.5 + m_ox, 468.0 - m_h * 0.5 + m_oy)
			pilot_mid_rect.size = Vector2(m_w, m_h)
			var mmc: Color = mc["mid"]
			pilot_mid_rect.modulate = Color(mmc.r, mmc.g, mmc.b, 0.86 * pf)

# Mathematically C1-continuous crossfade between adjacent zones (0.0% visual pop at seams!)
func _compute_theme_blend(cam_c: Vector2) -> void:
	var w: World = game.room
	var za: int = w.zone_at(cam_c)
	var r_a: Rect2 = w.zone_boxes[za]
	var best_b: int = za
	var best_dist: float = BLEND_HALF * 2.0
	var cands := []
	if za > 0: cands.append(za - 1)
	if za < Campaigns.SECTORS.size() - 1: cands.append(za + 1)
	if za == 0: cands.append(Campaigns.SECTORS.size() - 1)
	elif za == Campaigns.SECTORS.size() - 1: cands.append(0)
	for zb_i in cands:
		var r_b: Rect2 = w.zone_boxes[zb_i]
		# Shortest distance from cam_c to shared seam border (inside zone_a -> negative signed distance toward b)
		var d_x: float = maxf(0.0, maxf(r_b.position.x - cam_c.x, cam_c.x - r_b.end.x))
		var d_y: float = maxf(0.0, maxf(r_b.position.y - cam_c.y, cam_c.y - r_b.end.y))
		var d_edge: float = sqrt(d_x * d_x + d_y * d_y)
		if d_edge < best_dist and r_a.grow(20.0).intersects(r_b.grow(20.0)):
			best_dist = d_edge
			best_b = zb_i
	cur_blend_a = za
	cur_blend_b = best_b
	if best_b == za or best_dist >= BLEND_HALF:
		cur_blend_w = 0.0
	else:
		# Symmetric around seam: at seam edge (d_edge=0) weight=0.50 from EITHER side!
		cur_blend_w = 0.5 * (1.0 - smoothstep(0.0, BLEND_HALF, best_dist))

func _blended_theme() -> Dictionary:
	var ta: Dictionary = THEMES[clampi(int(Campaigns.SECTORS[cur_blend_a].get("theme", 6)), 0, THEMES.size() - 1)]
	var tb: Dictionary = THEMES[clampi(int(Campaigns.SECTORS[cur_blend_b].get("theme", 6)), 0, THEMES.size() - 1)]
	var t: float = cur_blend_w
	if t <= 0.001 or ta == tb:
		return ta
	return {
		"top": (ta["top"] as Color).lerp(tb["top"], t),
		"mid": (ta["mid"] as Color).lerp(tb["mid"], t),
		"bot": (ta["bot"] as Color).lerp(tb["bot"], t),
		"sun": (ta["sun"] as Color).lerp(tb["sun"], t),
		"stone": (ta["stone"] as Color).lerp(tb["stone"], t),
		"side": (ta["side"] as Color).lerp(tb["side"], t),
		"top_rim": (ta["top_rim"] as Color).lerp(tb["top_rim"], t),
		"moss": (ta["moss"] as Color).lerp(tb["moss"], t),
		"fog": (ta["fog"] as Color).lerp(tb["fog"], t),
		"star": lerpf(float(ta["star"]), float(tb["star"]), t),
	}

func _process(dt: float) -> void:
	if game == null or game.room == null:
		return
	if not game.paused:
		fog_phase += dt
		# Age & prune short-lived bounded rewind afterimages (max 3, crisp 0.24s decay!)
		for gi in range(rewind_ghosts.size() - 1, -1, -1):
			rewind_ghosts[gi]["age"] = float(rewind_ghosts[gi]["age"]) + dt
			if float(rewind_ghosts[gi]["age"]) >= 0.24:
				rewind_ghosts.remove_at(gi)
		rewind_ghost_cd = maxf(0.0, rewind_ghost_cd - dt)
		if game.rewinding and not game.anchor_active:
			var act_g = game.room.active()
			if act_g.p.distance_to(rewind_ghost_last_p) >= 26.0 and rewind_ghost_cd <= 0.0 and game.rewind_vel.length() > 45.0:
				var gp_info: Dictionary = _compute_child_pose(act_g, true, game.room.people.size() - 1)
				rewind_ghosts.append({
					"p": act_g.p, "face": float(act_g.face),
					"col": int(gp_info["col"]), "row": int(gp_info["row"]),
					"rot": float(gp_info["rot"]), "sx": float(gp_info["sx"]), "sy": float(gp_info["sy"]),
					"dy": float(gp_info["dy"]), "age": 0.0,
				})
				while rewind_ghosts.size() > 3:
					rewind_ghosts.pop_front()
				rewind_ghost_cd = 0.055
				rewind_ghost_last_p = act_g.p
		else:
			rewind_ghost_last_p = Vector2(-99999.0, -99999.0)
	var cam_c: Vector2 = game.cam_pos + Vector2(800.0, 450.0) / game.cam_zoom
	_compute_theme_blend(cam_c)
	var th: Dictionary = _blended_theme()
	if game.sky_mat != null:
		var st: Color = th["top"]
		var sm: Color = th["mid"]
		var sb: Color = th["bot"]
		var sn: Color = th["sun"]
		game.sky_mat.set_shader_parameter("sky_top", Vector3(st.r, st.g, st.b))
		game.sky_mat.set_shader_parameter("sky_mid", Vector3(sm.r, sm.g, sm.b))
		game.sky_mat.set_shader_parameter("sky_bot", Vector3(sb.r, sb.g, sb.b))
		game.sky_mat.set_shader_parameter("sun_col", Vector3(sn.r, sn.g, sn.b))
		game.sky_mat.set_shader_parameter("sun_strength", 0.34 if (cur_blend_a in [0, 24]) else 0.22)
		game.sky_mat.set_shader_parameter("star_fx", float(th["star"]))
		game.sky_mat.set_shader_parameter("wind_fx", game.wind_vis * 0.5)
		game.sky_mat.set_shader_parameter("vignette", 0.80)

	_update_world_backdrops()
	_update_sea_rect()
	_update_pilot_lights()
	_update_chiaroscuro_lights()
	queue_redraw()
	for canvas in draw_layers:
		canvas.queue_redraw()

func _update_pilot_lights() -> void:
	if pilot_lights.is_empty() or game == null or game.room == null:
		return
	var pf: float = _pilot_blend_factor()
	for pl in pilot_lights:
		(pl as PointLight2D).visible = false
	if pf <= 0.02:
		return
	var w: World = game.room
	var z: float = game.cam_zoom
	var slot := 0
	var put_l := func(gp: Vector2, rad_world: float, eng: float, col: Color, h_val := 56.0):
		if slot >= pilot_lights.size(): return
		var sp: Vector2 = _to_screen(gp)
		if sp.x < -380.0 or sp.x > 1980.0 or sp.y < -380.0 or sp.y > 1280.0: return
		var pl: PointLight2D = pilot_lights[slot]
		pl.visible = true
		pl.position = sp
		pl.color = col
		pl.energy = eng * pf
		pl.height = h_val
		pl.texture_scale = clampf((rad_world * 2.0 * z) / 128.0, 1.2, 12.0)
		slot += 1

	var mc_l: Dictionary = _mood_cfg()
	# 1. Warm amber lantern glow from distant child Lantern-Bearer (Zone 0 left precipice)
	if game.stage == 0 and (game.title_overlay or game.intro_active):
		var m_x: float = 132.0 - (maxf(0.0, game.intro_timer - 1.2) * 44.0 if game.intro_active else 0.0)
		var flk_m: float = 0.94 + 0.06 * sin(fog_phase * 5.8)
		put_l.call(Vector2(m_x + 18.0, 392.0), 340.0 * flk_m, float(mc_l["lantern_e"]), Color(1.0, 0.72, 0.36), 44.0)

	# 2. Subtle cool moonlight rim following the live child protagonist
	put_l.call(w.active().p - Vector2(0.0, 38.0), 260.0, float(mc_l["player_e"]), Color(0.76, 0.86, 0.98), 64.0)

	# 3. Diagonal cold moonlight shafts in Zone 0/1
	put_l.call(Vector2(940.0, 560.0), 420.0, float(mc_l["moon_e"]), Color(0.68, 0.82, 0.96), 88.0)
	put_l.call(Vector2(2680.0, 560.0), 460.0, float(mc_l["moon_e"]) * 0.94, Color(0.68, 0.82, 0.96), 88.0)

	# 4. Warm iron ember braziers in pilot Zones 0 & 1
	for zi in [0, 1]:
		var orig_b: Vector2 = Campaigns.SECTORS[zi]["origin"]
		for d in Campaigns.SECTORS[zi].get("decors", []):
			if str(d.get("kind", "")) == "brazier":
				var gp_b: Vector2 = orig_b + Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)) - 28.0)
				var flk: float = 0.90 + 0.10 * sin(fog_phase * 6.8 + gp_b.x * 0.08)
				put_l.call(gp_b, 270.0 * flk, float(mc_l["brazier_e"]), mc_l["brazier_c"], 40.0)

func _update_chiaroscuro_lights() -> void:
	if post_mat == null or game == null or game.room == null:
		return
	var w: World = game.room
	var is_quiet: bool = bool(w.cfg.get("quiet", false))
	var z: float = game.cam_zoom
	var pos_arr := PackedVector4Array()
	var col_arr := PackedVector4Array()
	pos_arr.resize(8)
	col_arr.resize(8)
	for i in 8:
		pos_arr[i] = Vector4(0.5, 0.5, 0.1, 0.0)
		col_arr[i] = Vector4(0.0, 0.0, 0.0, 0.0)

	var slot := 0
	var add_light := func(gp: Vector2, rad_world: float, inten: float, rgb: Color):
		if slot >= 8: return
		var sp: Vector2 = _to_screen(gp)
		if sp.x < -340.0 or sp.x > 1940.0 or sp.y < -340.0 or sp.y > 1240.0: return
		pos_arr[slot] = Vector4(sp.x / 1600.0, sp.y / 900.0, clampf(rad_world * z / 900.0, 0.08, 0.95), inten)
		col_arr[slot] = Vector4(rgb.r, rgb.g, rgb.b, 1.0)
		slot += 1

	# 1. Soft cold moonlight readability aura around live player
	add_light.call(w.active().p - Vector2(0.0, 42.0), 340.0, 0.62, Color(0.66, 0.74, 0.86))

	# 2. Warm Lantern-Bearer pools (Zone 0 distant bridge & Zone 24 climax)
	if game.stage == 0 and (game.title_overlay or game.intro_active):
		var m_x: float = 155.0 - (maxf(0.0, game.intro_timer - 1.4) * 56.0 if game.intro_active else 0.0)
		add_light.call(Vector2(m_x, 388.0), 420.0, 1.05, Color(0.95, 0.68, 0.36))
	add_light.call(w.master_pos - Vector2(0.0, 34.0), 420.0, 1.05, Color(0.95, 0.68, 0.36))

	# 3. Nearest active Great Bell / Rain Rift moonlight pool
	var bo_cur = w.zone_bell(w.active_zone)
	if bo_cur != null and _on_screen(bo_cur.pos, 320.0):
		add_light.call(bo_cur.pos, 460.0, 0.88, Color(0.86, 0.68, 0.42))

	# 4. Quiet Hall III colossal swinging pendulum glow / Quiet Hall I distant lantern
	if w.active_zone == 19:
		var pend_orig: Vector2 = w.zone_boxes[19].position + Vector2(1520.0, 0.0)
		var p_ang: float = sin(fog_phase * (TAU / 7.0)) * 0.66
		var bob_gp: Vector2 = pend_orig + Vector2(sin(p_ang), cos(p_ang)) * 740.0
		add_light.call(bob_gp, 520.0, 0.92, Color(0.76, 0.66, 0.48))
	elif w.active_zone == 6:
		var dl_x: float = 1860.0 + sin(fog_phase * 0.24) * 320.0
		add_light.call(w.zone_boxes[6].position + Vector2(dl_x, 220.0), 420.0, 0.85, Color(0.92, 0.68, 0.38))

	# 5. Nearest visible braziers fill remaining slots
	for sc in Campaigns.SECTORS:
		if slot >= 8: break
		var orig_b: Vector2 = sc["origin"]
		for d in sc.get("decors", []):
			if slot >= 8: break
			if str(d.get("kind", "")) == "brazier":
				var gp_b: Vector2 = orig_b + Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)) - 52.0)
				if _on_screen(gp_b, 200.0):
					var flk: float = 0.88 + 0.12 * sin(fog_phase * 7.2 + gp_b.x * 0.09)
					add_light.call(gp_b, 320.0 * flk, 0.78, Color(0.92, 0.56, 0.28))

	var pf_c: float = _pilot_blend_factor()
	var mc_s: Dictionary = _mood_cfg()
	post_mat.set_shader_parameter("lights", pos_arr)
	post_mat.set_shader_parameter("light_cols", col_arr)
	post_mat.set_shader_parameter("ambient_floor", lerpf(0.76 if is_quiet else 0.84, float(mc_s["amb"]), pf_c))
	post_mat.set_shader_parameter("contrast_pow", lerpf(1.08 if is_quiet else 1.05, float(mc_s["pow"]), pf_c))
	post_mat.set_shader_parameter("vig_strength", lerpf(0.42, float(mc_s["vig"]), pf_c))
	post_mat.set_shader_parameter("tint_mul", lerpf(0.16, float(mc_s["tint"]), pf_c))
	post_mat.set_shader_parameter("desat", lerpf(0.0, float(mc_s["desat"]), pf_c))
	post_mat.set_shader_parameter("grade_tint", (Vector3(1.0, 1.0, 1.0)).lerp(mc_s["grade"], pf_c))
	post_mat.set_shader_parameter("exposure_mul", lerpf(1.0, float(mc_s["exp"]), pf_c))

# 카메라 위치를 빼고 줌을 적용한 뒤 흔들림을 더한다. 마우스 조준도 이 변환을 공유한다.
func _to_screen(global_2d: Vector2) -> Vector2:
	return (global_2d - game.cam_pos) * game.cam_zoom + game.cam_offset

func _ch_color(ch: String, inverted := false) -> Color:
	if inverted:
		return IRON_CRIMSON
	if ch.contains("+"):
		return BRASS_HI
	if ch.ends_with(":A"): return BRASS
	if ch.ends_with(":B"): return PEWTER
	if ch.ends_with(":C"): return COPPER
	return BRASS

func _hash01(seed_val: float) -> float:
	var s: float = sin(seed_val * 12.9898 + 78.233) * 43758.5453
	return s - floorf(s)

func _update_sea_rect() -> void:
	var w: World = game.room
	if game.settings_open or game.paused:
		sea_rect.visible = false
		return
	var best_rect := Rect2()
	var found := false
	for wb in w.water_basins:
		var w_env: String = str(wb["env"])
		if w_env == "FROST" and w.cycle >= 2:
			continue
		var arr: Array = wb["water_arr"]
		var wy: float = float(arr[mini(w.cycle, arr.size() - 1)])
		var tl: Vector2 = _to_screen(Vector2(float(wb["x1"]), wy - 16.0))
		var br: Vector2 = _to_screen(Vector2(float(wb["x2"]), float(wb["y_bot"])))
		if br.x > 0.0 and tl.x < 1600.0 and tl.y < 900.0 and br.y > 0.0:
			var x0: float = maxf(-10.0, tl.x)
			var y0: float = maxf(-10.0, tl.y)
			best_rect = Rect2(x0, y0, minf(1610.0, br.x) - x0, minf(910.0, br.y) - y0)
			found = true
			break
	sea_rect.visible = found
	if found:
		sea_rect.position = best_rect.position
		sea_rect.size = best_rect.size

func _halo(ci: CanvasItem, at: Vector2, r: float, col: Color, intensity: float) -> void:
	if glow_tex == null:
		return
	ci.draw_texture_rect(glow_tex, Rect2(at.x - r, at.y - r, r * 2.0, r * 2.0), false, Color(col.r, col.g, col.b, clampf(intensity * 0.42, 0.0, 0.82)))

func _txt(ci: CanvasItem, x: float, y: float, s: String, sz := 22, col := IVORY, align := HORIZONTAL_ALIGNMENT_CENTER, width := 1400.0) -> void:
	var pos := Vector2(x - width * 0.5, y) if align == HORIZONTAL_ALIGNMENT_CENTER else Vector2(x, y)
	ci.draw_string_outline(game.korean, pos, s, align, width, sz, 3, Color(0.015, 0.018, 0.022, 0.85 * col.a))
	ci.draw_string(game.korean, pos, s, align, width, sz, col)

func _diamond(ci: CanvasItem, c: Vector2, r: float, col: Color, filled := true) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if filled:
		ci.draw_colored_polygon(pts, col)
	else:
		ci.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), col, 1.3, true)

func _back_pt(pt: Vector2, vp_c: Vector2, depth := 0.072) -> Vector2:
	var d: Vector2 = (vp_c - pt) * depth
	return pt + Vector2(clampf(d.x, -46.0, 46.0), clampf(d.y, -38.0, 38.0))

func _on_screen(gp: Vector2, pad := 240.0) -> bool:
	var sp: Vector2 = _to_screen(gp)
	return sp.x >= -pad and sp.x <= 1600.0 + pad and sp.y >= -pad and sp.y <= 900.0 + pad

# ==============================================================================
# PLANE 1~3 — FULL UNIFIED GLOBAL WORLD (z_index = 0)
# ==============================================================================
func _draw() -> void:
	if game == null or game.room == null:
		return
	var w: World = game.room
	var th: Dictionary = _blended_theme()

	var pf_bg: float = _pilot_blend_factor()
	if pf_bg < 0.98:
		# Subtle atmospheric tint unifying non-pilot dark Cycles backdrop panels
		draw_rect(Rect2(0, 0, 1600, 900), Color((th["top"] as Color).r, (th["top"] as Color).g, (th["top"] as Color).b, 0.20 * (1.0 - pf_bg)))
	if pf_bg > 0.02:
		var mc_f: Dictionary = _mood_cfg()
		var fgc: Color = mc_f["fog"]
		# Soft luminous misty slate ground-fog rising behind foreground rock silhouettes (inverted depth!)
		draw_polygon(
			PackedVector2Array([Vector2(0, 320), Vector2(1600, 320), Vector2(1600, 920), Vector2(0, 920)]),
			PackedColorArray([
				Color(fgc.r, fgc.g, fgc.b, 0.0), Color(fgc.r, fgc.g, fgc.b, 0.0),
				Color(fgc.r, fgc.g, fgc.b, fgc.a * pf_bg), Color(fgc.r, fgc.g, fgc.b, fgc.a * pf_bg),
			])
		)
	_draw_fog_bands(th, 0.24, 0.20)
	_draw_acoustic_strings()
	_draw_wind_zones(w)
	_draw_decors()
	_draw_quiet_setpieces(w)
	_draw_circuits(w)
	_ensure_arch_cache(w)
	_draw_arch_list(self, arch_back, 1.0)
	_draw_all_ledges(w, th)
	_draw_arch_list(self, arch_front, 1.0)
	_draw_puddles(w)
	_draw_crumbles(w)
	_draw_hazards(w)

func _draw_fog_bands(th: Dictionary, alpha_mul: float, y_frac: float, target: CanvasItem = self) -> void:
	var fc: Color = th["fog"]
	for i in 4:
		var band_y: float = 900.0 * (y_frac + float(i) * 0.14)
		var drift: float = fposmod(fog_phase * (14.0 + float(i) * 7.0) - game.cam_pos.x * (0.18 + float(i) * 0.06), 1800.0)
		var bx: float = drift - 360.0
		for ox in [bx, bx - 1800.0, bx + 1800.0]:
			_halo(target, Vector2(ox + 340.0, band_y + sin(fog_phase * 0.4 + float(i)) * 18.0), 420.0, fc, alpha_mul * 0.85)

func _draw_acoustic_strings() -> void:
	var start_x: float = floorf(game.cam_pos.x / 320.0) * 320.0
	for k in 7:
		var gx: float = start_x + float(k) * 320.0
		var sx: float = _to_screen(Vector2(gx, 0.0)).x
		if sx < -20.0 or sx > 1620.0: continue
		var vib: float = 0.4 + game.wind_vis * 1.4
		if game.clock - game.struck < 2.2:
			vib += (2.2 - (game.clock - game.struck)) * 3.8
		var pts := PackedVector2Array()
		for j in 10:
			var u: float = float(j) / 9.0
			pts.append(Vector2(sx + sin(u * PI) * sin(fog_phase * (6.0 + float(k) * 0.7) + gx * 0.01) * vib, lerpf(-20.0, 920.0, u)))
		draw_polyline(pts, Color(BRASS.r, BRASS.g, BRASS.b, 0.075 + minf(0.11, vib * 0.02)), 1.0, true)

func _has_touching_ledge(gx: float, gy: float, all_l: Array, skip_l: Array) -> bool:
	for ol in all_l:
		if ol == skip_l: continue
		if absf(float(ol[2]) - gy) < 3.0:
			if gx >= float(ol[0]) - 2.0 and gx <= float(ol[1]) + 2.0:
				return true
	return false

func _ensure_rock_poly_cache(w: World) -> void:
	if rock_polys.size() == w.all_ledges.size():
		return
	_ensure_bedrock_cache(w)
	rock_polys.resize(w.all_ledges.size())
	rock_top_counts.resize(w.all_ledges.size())
	for li in w.all_ledges.size():
		var l: Array = w.all_ledges[li]
		var x1: float = float(l[0])
		var x2: float = float(l[1])
		var y1: float = float(l[2])
		var y2_phys: float = float(l[3])
		var y2_vis: float = float(ledge_vis_y2_cache[li])
		var zi: int = int(l[4])
		var zb: Rect2 = w.zone_boxes[zi]
		var rw: float = x2 - x1
		var rh_vis: float = y2_vis - y1
		var is_walk_top: bool = (y1 > zb.position.y + 36.0)
		var is_hanging: bool = (y2_phys < zb.end.y - 60.0 and (y2_phys - y1) < 260.0)
		var join_l: bool = _has_touching_ledge(x1 - 1.0, y1, w.all_ledges, l)
		var join_r: bool = _has_touching_ledge(x2 + 1.0, y1, w.all_ledges, l)
		var sd: float = x1 * 0.13 + y1 * 0.29 + float(zi) * 11.7
		var pts := PackedVector2Array()

		# Top edge (subtle organic basalt undulation + sloped chamfer at exposed cliff shoulders!)
		var top_steps: int = maxi(2, int(round(rw / 46.0)))
		for i in (top_steps + 1):
			var u: float = float(i) / float(top_steps)
			var px: float = lerpf(x1, x2, u)
			var py: float = y1
			if is_walk_top:
				if i == 0 and not join_l and rw > 90.0:
					py += 11.0
				elif i == top_steps and not join_r and rw > 90.0:
					py += 11.0
				elif i > 0 and i < top_steps:
					py += (_hash01(sd + float(i) * 3.7) - 0.5) * 4.4
			pts.append(Vector2(px, py))
		rock_top_counts[li] = pts.size()

		# Right edge (jagged protruding/receding volcanic cliff face — ZERO flat vertical lines!)
		var r_steps: int = maxi(2, int(round(rh_vis / 54.0)))
		var amp_x: float = minf(22.0, rw * 0.16)
		for i in range(1, r_steps + 1):
			var u: float = float(i) / float(r_steps)
			var py: float = lerpf(y1, y2_vis, u)
			var px: float = x2
			if not join_r and i < r_steps:
				var j: float = (_hash01(sd + 101.3 + float(i) * 7.1) - 0.38) * amp_x * 1.45
				px += j
			pts.append(Vector2(px, py))

		# Bottom edge (deeply fractured stalactite underside on hanging ceilings & thin bridges!)
		if is_hanging:
			var b_steps: int = maxi(2, int(round(rw / 58.0)))
			var amp_y: float = minf(34.0, (y2_phys - y1) * 0.38)
			for i in range(1, b_steps):
				var u: float = float(i) / float(b_steps)
				var px: float = lerpf(x2, x1, u)
				var py: float = y2_vis + (_hash01(sd + 211.7 + float(i) * 5.9) - 0.30) * amp_y
				pts.append(Vector2(px, py))
		else:
			pts.append(Vector2(x1, y2_vis))

		# Left edge (jagged volcanic cliff face returning upward to top shoulder)
		var l_steps: int = maxi(2, int(round(rh_vis / 54.0)))
		for i in range(1, l_steps):
			var u: float = float(i) / float(l_steps)
			var py: float = lerpf(y2_vis, y1, u)
			var px: float = x1
			if not join_l:
				var j: float = (_hash01(sd + 307.9 + float(i) * 8.3) - 0.38) * amp_x * 1.45
				px -= j
			pts.append(Vector2(px, py))

		rock_polys[li] = pts

func _draw_all_ledges(w: World, th: Dictionary) -> void:
	_ensure_rock_poly_cache(w)
	var z: float = game.cam_zoom
	var stone_col: Color = th["stone"]
	var top_rim: Color = th["top_rim"]
	var moss_col: Color = th["moss"]

	for li in w.all_ledges.size():
		var l: Array = w.all_ledges[li]
		var x1: float = float(l[0])
		var x2: float = float(l[1])
		var y1: float = float(l[2])
		var y2: float = float(ledge_vis_y2_cache[li])
		var zi: int = int(l[4])
		var p_tl: Vector2 = _to_screen(Vector2(x1, y1))
		var p_br: Vector2 = _to_screen(Vector2(x2, y2))
		if p_br.x < -120.0 or p_tl.x > 1720.0 or p_br.y < -120.0 or p_tl.y > 1020.0:
			continue
		var z_top: float = (w.zone_boxes[zi] as Rect2).position.y
		var is_walk_top: bool = (y1 > z_top + 36.0)
		var frosty: bool = (str(Campaigns.SECTORS[zi].get("env", "")) == "FROST" and w.cycle >= 1)
		var rw_g: float = maxf(1.0, x2 - x1)
		var rh_g: float = maxf(1.0, y2 - y1)
		var poly_g: PackedVector2Array = rock_polys[li]
		var top_n: int = int(rock_top_counts[li])
		var scr_pts := PackedVector2Array()
		var v_cols := PackedColorArray()
		var uvs := PackedVector2Array()
		var is_p: bool = _is_pilot_zone(zi)
		for vi in poly_g.size():
			var gp: Vector2 = poly_g[vi]
			scr_pts.append(_to_screen(gp))
			var uy: float = clampf((gp.y - y1) / maxf(140.0, rh_g), 0.0, 1.0)
			if is_p:
				var mc_r: Dictionary = _mood_cfg()
				var rm: float = float(mc_r["rock_mul"])
				# Heavy dark organic volcanic rock silhouette contrasting against luminous misty backdrop!
				var shade_p: float = lerpf(0.84 if is_walk_top else 0.62, 0.24, uy * 0.85) * rm
				v_cols.append(Color(shade_p * 0.90, shade_p * 0.96, shade_p * 1.04, 1.0))
				uvs.append(Vector2(gp.x / 360.0, gp.y / 360.0))
			else:
				var shade: float = lerpf(1.48 if is_walk_top else 0.92, 0.40, uy * uy)
				v_cols.append(Color(
					clampf(lerpf(stone_col.r, top_rim.r, 0.38) * shade + 0.19 * (1.0 - uy), 0.05, 1.0),
					clampf(lerpf(stone_col.g, top_rim.g, 0.38) * shade + 0.22 * (1.0 - uy), 0.05, 1.0),
					clampf(lerpf(stone_col.b, top_rim.b, 0.38) * shade + 0.26 * (1.0 - uy), 0.06, 1.0),
					1.0
				))
				uvs.append(Vector2(gp.x / 240.0, gp.y / 240.0))

		if is_p:
			# v18.0 Pilot: Real normal-mapped hand-painted organic volcanic rock (ZERO brick grid!)
			var y2_phys_p: float = float(l[3])
			var is_hang_p: bool = (y2_phys_p < (w.zone_boxes[zi] as Rect2).end.y - 60.0 and (y2_phys_p - y1) < 260.0)
			var is_ceil_p: bool = (y1 <= z_top + 36.0 and y2_phys_p < (w.zone_boxes[zi] as Rect2).end.y - 120.0)
			var join_lp: bool = _has_touching_ledge(x1 - 1.0, y1, w.all_ledges, l)
			var join_rp: bool = _has_touching_ledge(x2 + 1.0, y1, w.all_ledges, l)
			# Extend hanging ceiling tops smoothly up into cavern roof so no straight top cut floats in frame!
			if is_ceil_p:
				var top_ext: float = _to_screen(Vector2(x1, y1 - 240.0)).y
				var ext_poly := PackedVector2Array([
					Vector2(p_tl.x, top_ext), Vector2(p_br.x, top_ext),
					Vector2(p_br.x, p_tl.y + 8.0 * z), Vector2(p_tl.x, p_tl.y + 8.0 * z),
				])
				var ext_cols := PackedColorArray([
					Color(0.18, 0.22, 0.26, 1.0), Color(0.18, 0.22, 0.26, 1.0),
					Color(0.32, 0.36, 0.42, 1.0), Color(0.32, 0.36, 0.42, 1.0),
				])
				var ext_uvs := PackedVector2Array([
					Vector2(x1 / 360.0, (y1 - 240.0) / 360.0), Vector2(x2 / 360.0, (y1 - 240.0) / 360.0),
					Vector2(x2 / 360.0, y1 / 360.0), Vector2(x1 / 360.0, y1 / 360.0),
				])
				draw_polygon(ext_poly, ext_cols, ext_uvs, pilot_rock_ct)
			draw_polygon(scr_pts, v_cols, uvs, pilot_rock_ct)
			var cap_c: Color = _mood_cfg()["cap_col"]
			var rim_a_m: float = float(_mood_cfg()["rim_a"])
			# Stitch hand-painted overhanging mossy flagstone caps along walkable tops!
			if is_walk_top and rw_g >= 72.0:
				var cap_w: float = 248.0 * z
				var cap_h: float = 92.0 * z
				var cx_p: float = p_tl.x
				var flip_i := 0
				while cx_p < p_br.x - 4.0 * z:
					var seg_w: float = minf(cap_w, p_br.x - cx_p)
					var u_frac: float = seg_w / cap_w
					var src_c := Rect2(8.0, 12.0, 496.0 * u_frac, 224.0)
					if flip_i % 2 == 1:
						draw_set_transform(Vector2(cx_p + seg_w * 0.5, p_tl.y - 10.0 * z + cap_h * 0.5), 0.0, Vector2(-1.0, 1.0))
						draw_texture_rect_region(pilot_rim_ct, Rect2(-seg_w * 0.5, -cap_h * 0.5, seg_w + 1.5, cap_h), src_c, cap_c)
						draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
					else:
						draw_texture_rect_region(pilot_rim_ct, Rect2(cx_p, p_tl.y - 10.0 * z, seg_w + 1.5, cap_h), src_c, cap_c)
					cx_p += cap_w - 14.0 * z
					flip_i += 1
				# Exposed cliff-edge sculpted shoulder corners
				if not join_lp and (y2_phys_p - y1) > 100.0:
					draw_texture_rect_region(pilot_rim_ct, Rect2(p_tl.x - 24.0 * z, p_tl.y - 10.0 * z, 152.0 * z, 168.0 * z), _pilot_cell(1, 0), cap_c)
				if not join_rp and (y2_phys_p - y1) > 100.0:
					draw_set_transform(Vector2(p_br.x + 24.0 * z - 76.0 * z, p_tl.y - 10.0 * z + 84.0 * z), 0.0, Vector2(-1.0, 1.0))
					draw_texture_rect_region(pilot_rim_ct, Rect2(-76.0 * z, -84.0 * z, 152.0 * z, 168.0 * z), _pilot_cell(1, 0), cap_c.darkened(0.05))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				# Sloped mossy stone rubble piles breaking inner 90-degree step corners!
				if rw_g >= 180.0:
					for ol in w.all_ledges:
						if ol == l: continue
						var oy1: float = float(ol[2])
						var oy2: float = float(ol[3])
						if oy1 <= y1 - 52.0 and oy2 >= y1 - 12.0:
							if absf(float(ol[0]) - x2) <= 8.0 and not _near_interactive(w, x2 - 60.0, y1, 70.0):
								draw_texture_rect_region(pilot_rim_ct, Rect2(p_br.x - 186.0 * z, p_tl.y - 96.0 * z, 198.0 * z, 112.0 * z), _pilot_cell(1, 1), cap_c)
							if absf(float(ol[1]) - x1) <= 8.0 and not _near_interactive(w, x1 + 60.0, y1, 70.0):
								draw_set_transform(Vector2(p_tl.x + 90.0 * z, p_tl.y - 40.0 * z), 0.0, Vector2(-1.0, 1.0))
								draw_texture_rect_region(pilot_rim_ct, Rect2(-99.0 * z, -56.0 * z, 198.0 * z, 112.0 * z), _pilot_cell(1, 1), cap_c)
								draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				# Clean crisp silver-blue wet moonlight reading rim right on the collision ledge line
				draw_line(Vector2(p_tl.x, p_tl.y), Vector2(p_br.x, p_tl.y), Color(0.72, 0.82, 0.92, rim_a_m), maxf(1.2, 1.8 * z))
			# Hanging ceiling fractured stone teeth & stalactites!
			if (is_ceil_p or is_hang_p) and rw_g >= 48.0:
				var by_p: float = _to_screen(Vector2(x1, y2_phys_p)).y
				if rw_g < 100.0:
					# Narrow stone collar capping gate-wall underside cleanly!
					draw_texture_rect_region(pilot_rim_ct, Rect2(p_tl.x - 8.0 * z, by_p - 18.0 * z, (p_br.x - p_tl.x) + 16.0 * z, 42.0 * z), Rect2(18.0, 520.0, 476.0, 210.0), Color(0.52, 0.60, 0.68))
				else:
					var tw_p: float = 230.0 * z
					var tx_p: float = p_tl.x
					var tf_i := 0
					while tx_p < p_br.x - 4.0 * z:
						var seg_t: float = minf(tw_p, p_br.x - tx_p)
						var sr_t := Rect2(8.0, 520.0, 496.0 * (seg_t / tw_p), 270.0)
						if tf_i % 2 == 1:
							draw_set_transform(Vector2(tx_p + seg_t * 0.5, by_p - 14.0 * z + 52.0 * z), 0.0, Vector2(-1.0, 1.0))
							draw_texture_rect_region(pilot_rim_ct, Rect2(-seg_t * 0.5, -52.0 * z, seg_t + 2.0, 104.0 * z), sr_t, Color(0.52, 0.60, 0.68))
							draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
						else:
							draw_texture_rect_region(pilot_rim_ct, Rect2(tx_p, by_p - 14.0 * z, seg_t + 2.0, 104.0 * z), sr_t, Color(0.52, 0.60, 0.68))
						tx_p += tw_p - 6.0 * z
						tf_i += 1
			continue

		# Non-pilot Zones 2..24: existing v17.0 organic volcanic basalt polygon
		draw_polygon(scr_pts, v_cols, uvs, LEDGE_TILE)

		# Uneven hand-carved chiaroscuro wet-moonlight contour hugging the EXACT organic top vertices!
		if is_walk_top and top_n >= 2:
			var rim_pts := PackedVector2Array()
			var shd_pts := PackedVector2Array()
			for ti in top_n:
				rim_pts.append(scr_pts[ti])
				shd_pts.append(scr_pts[ti] + Vector2(0.0, 3.0 * z))
			draw_polyline(shd_pts, Color(0.01, 0.014, 0.018, 0.88), 3.0)
			draw_polyline(rim_pts, Color(0.62, 0.72, 0.78, 0.76), maxf(1.6, 2.1 * z), true)
			var seed_b: float = x1 * 0.13 + y1 * 0.37
			if frosty:
				var ix: float = maxf(p_tl.x + 22.0 * z, -20.0)
				while ix < minf(p_br.x - 22.0 * z, 1620.0):
					var hi: float = _hash01(seed_b + ix * 0.13)
					if hi > 0.66:
						var iw: float = (3.0 + _hash01(ix * 0.21) * 3.0) * z
						var ih: float = (10.0 + hi * 15.0) * z
						draw_colored_polygon(PackedVector2Array([Vector2(ix - iw * 0.5, p_tl.y + 3.0 * z), Vector2(ix + iw * 0.5, p_tl.y + 3.0 * z), Vector2(ix, p_tl.y + ih)]), Color(0.74, 0.84, 0.90, 0.36))
					ix += 46.0 * z
			else:
				var mx: float = maxf(p_tl.x + 14.0 * z, -20.0)
				while mx < minf(p_br.x - 14.0 * z, 1620.0):
					var h0: float = _hash01(seed_b + mx * 0.09)
					if h0 > 0.42:
						var mw: float = (20.0 + h0 * 30.0) * z
						var mh: float = (6.0 + _hash01(mx * 0.17) * 18.0) * z
						draw_colored_polygon(PackedVector2Array([Vector2(mx - mw * 0.5, p_tl.y + 1.0 * z), Vector2(mx + mw * 0.5, p_tl.y + 1.0 * z), Vector2(mx + mw * 0.18, p_tl.y + mh), Vector2(mx - mw * 0.25, p_tl.y + mh * 0.65)]), Color(moss_col, 0.78))
					mx += 52.0 * z

		# Deep dark interior geological fracture cracks across cliff faces
		if (p_br.y - p_tl.y) > 90.0 * z and rw_g > 56.0:
			var seed_c: float = x1 * 0.13 + y1 * 0.37
			var n_cracks: int = mini(6, int(rw_g / 170.0) + 1)
			for ci in n_cracks:
				var cx: float = lerpf(p_tl.x + 28.0 * z, p_br.x - 28.0 * z, _hash01(seed_c + float(ci) * 17.3))
				if cx < -10.0 or cx > 1610.0: continue
				var cy: float = p_tl.y + 20.0 * z + _hash01(seed_c + float(ci) * 5.7) * minf(60.0 * z, (p_br.y - p_tl.y) * 0.32)
				var cpts := PackedVector2Array([Vector2(cx, cy)])
				for sk in 4:
					cx += (_hash01(seed_c + float(ci * 13 + sk * 7)) - 0.5) * 26.0 * z
					cy += (18.0 + _hash01(seed_c + float(ci * 19 + sk)) * 30.0) * z
					if cy >= p_br.y - 6.0 * z: break
					cpts.append(Vector2(cx, cy))
				if cpts.size() >= 2:
					draw_polyline(cpts, Color(0.012, 0.015, 0.018, 0.76), 1.8)

func _draw_wind_zones(w: World) -> void:
	for wz in w.wind_zones:
		if w.cycle < int(wz["min_cycle"]): continue
		var rc: Rect2 = wz["rect"]
		var is_up: bool = (str(wz["kind"]) == "updraft")
		var tl: Vector2 = _to_screen(rc.position)
		var br: Vector2 = _to_screen(rc.end)
		if br.x < 0 or tl.x > 1600 or br.y < 0 or tl.y > 900: continue
		draw_rect(Rect2(tl, br - tl), Color(0.68, 0.74, 0.78, 0.032))
		for i in 8:
			var t: float = fposmod(fog_phase * (0.75 if is_up else 1.1) + float(i) / 8.0, 1.0)
			if is_up:
				var sx: float = lerpf(tl.x + 12.0, br.x - 12.0, _hash01(float(i) * 9.3))
				var sy: float = lerpf(br.y, tl.y, t)
				draw_line(Vector2(sx, sy), Vector2(sx, sy - 42.0 * game.cam_zoom), Color(0.76, 0.80, 0.82, sin(t * PI) * 0.22), 1.2)
			else:
				var sx: float = lerpf(tl.x, br.x, t)
				var sy: float = lerpf(tl.y + 12.0, br.y - 12.0, _hash01(float(i) * 6.7))
				draw_line(Vector2(sx, sy), Vector2(sx + 56.0 * game.cam_zoom, sy), Color(0.76, 0.80, 0.82, sin(t * PI) * 0.22), 1.2)

func _draw_decors() -> void:
	var z: float = game.cam_zoom
	for sc in Campaigns.SECTORS:
		var orig: Vector2 = sc["origin"]
		var is_p_sc: bool = _is_pilot_zone(int(sc["id"]))
		for d in sc.get("decors", []):
			var gp: Vector2 = orig + Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
			if not _on_screen(gp, 320.0): continue
			var pos: Vector2 = _to_screen(gp)
			var sc_f: float = float(d.get("scale", 1.0)) * z
			match str(d.get("kind", "")):
				"pillar":
					if is_p_sc:
						var h_p: float = 206.0 * sc_f
						draw_texture_rect_region(pilot_arch_ct, Rect2(pos.x - h_p * 0.5, pos.y - h_p + 12.0 * z, h_p, h_p), _pilot_cell(1, 0), Color(0.66, 0.72, 0.78, 0.96))
					else:
						var h: float = 200.0 * sc_f
						var pw: float = h * (P_PILLAR.size.x / P_PILLAR.size.y)
						draw_texture_rect_region(PROPS_V7, Rect2(pos.x - pw * 0.5, pos.y - h + 2.0 * z, pw, h), P_PILLAR, Color(0.36, 0.38, 0.40, 0.88))
				"statue":
					if is_p_sc:
						var sh_p: float = 132.0 * sc_f
						draw_texture_rect_region(pilot_arch_ct, Rect2(pos.x - sh_p * 0.5, pos.y - sh_p + 10.0 * z, sh_p, sh_p), _pilot_cell(0, 1), Color(0.76, 0.80, 0.84, 0.98))
					else:
						var sh: float = 158.0 * sc_f
						var sw: float = sh * (P_STATUE.size.x / P_STATUE.size.y)
						draw_texture_rect_region(PROPS_V7, Rect2(pos.x - sw * 0.5, pos.y - sh + 2.0 * z, sw, sh), P_STATUE, Color(0.38, 0.40, 0.42, 0.90))
				"banner":
					var sway: float = sin(fog_phase * 1.1 + gp.x * 0.02) * 2.2 * z
					if is_p_sc:
						var bh_p: float = 152.0 * sc_f
						var b_top_p: float = maxf(-40.0, pos.y - 360.0 * sc_f)
						draw_line(Vector2(pos.x + sway * 0.15, b_top_p), Vector2(pos.x + sway * 0.25, pos.y + 8.0 * z), Color(0.14, 0.15, 0.18, 0.72), maxf(1.2, 1.8 * z))
						draw_texture_rect_region(pilot_arch_ct, Rect2(pos.x - bh_p * 0.5 + sway * 0.3, pos.y - 6.0 * z, bh_p, bh_p), _pilot_cell(1, 1), Color(0.72, 0.64, 0.64, 0.95))
					else:
						var bh: float = 142.0 * sc_f
						var bw: float = bh * (P_BANNER.size.x / P_BANNER.size.y)
						var b_top_y: float = maxf(-40.0, pos.y - 360.0 * sc_f)
						draw_line(Vector2(pos.x + sway * 0.15, b_top_y), Vector2(pos.x + sway * 0.3, pos.y + 8.0 * z), Color(0.10, 0.11, 0.13, 0.78), maxf(1.2, 1.8 * z))
						draw_line(Vector2(pos.x - bw * 0.28, b_top_y), Vector2(pos.x - bw * 0.28 + sway * 0.25, pos.y + 6.0 * z), Color(0.08, 0.09, 0.11, 0.55), 1.0)
						draw_line(Vector2(pos.x + bw * 0.28, b_top_y), Vector2(pos.x + bw * 0.28 + sway * 0.25, pos.y + 6.0 * z), Color(0.08, 0.09, 0.11, 0.55), 1.0)
						draw_texture_rect_region(PROPS_V7, Rect2(pos.x - bw * 0.5 + sway * 0.3, pos.y, bw, bh), P_BANNER, Color(0.34, 0.22, 0.24, 0.90))
				"chain":
					var ch_h: float = 112.0 * sc_f
					var ch_w: float = ch_h * (P_CHAIN.size.x / P_CHAIN.size.y)
					var y_c: float = pos.y
					while y_c < 900.0 and y_c < pos.y + 440.0 * sc_f:
						draw_texture_rect_region(PROPS_V7, Rect2(pos.x - ch_w * 0.5, y_c, ch_w, ch_h), P_CHAIN, Color(0.24, 0.28, 0.33, 0.70) if is_p_sc else Color(0.32, 0.33, 0.36, 0.84))
						y_c += ch_h * 0.84
				"gear":
					var gr: float = 145.0 * sc_f
					draw_set_transform(pos, fog_phase * 0.11, Vector2.ONE)
					draw_texture_rect_region(RELICS, Rect2(-gr * 0.5, -gr * 0.5, gr, gr), R_GEAR, Color(0.24, 0.30, 0.36, 0.16) if is_p_sc else Color(0.28, 0.26, 0.24, 0.52))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				"brazier":
					if is_p_sc:
						# Hand-painted wrought-iron ember tripod bowl + realistic tiny embers & wispy smoke!
						var bz_p: float = 82.0 * z
						var flk_p: float = 0.88 + 0.12 * sin(fog_phase * 6.4 + gp.x * 0.09)
						_halo(self, pos - Vector2(0, bz_p * 0.44), 92.0 * z * flk_p, Color("b4642a"), 0.44)
						draw_texture_rect_region(pilot_arch_ct, Rect2(pos.x - bz_p * 0.5, pos.y - bz_p + 14.0 * z, bz_p, bz_p), _pilot_cell(0, 0), Color(0.95, 0.88, 0.82))
						# Soft rising translucent ash-smoke curls
						for sm_i in 4:
							var st: float = fposmod(fog_phase * 0.38 + float(sm_i) * 0.25 + gp.x * 0.01, 1.0)
							var smx: float = pos.x + sin(st * TAU + float(sm_i) * 1.9 + fog_phase * 0.8) * (7.0 + st * 14.0) * z
							var smy: float = pos.y - 38.0 * z - st * 68.0 * z
							draw_circle(Vector2(smx, smy), (5.0 + st * 14.0) * z, Color(0.58, 0.62, 0.68, sin(st * PI) * 0.14))
						# Tiny glowing dying ember sparks drifting upward
						for em_i in 5:
							var et: float = fposmod(fog_phase * (0.55 + _hash01(float(em_i) * 3.1) * 0.35) + float(em_i) * 0.2, 1.0)
							var emx: float = pos.x + (sin(et * 6.0 + float(em_i) * 2.4) * 14.0) * z
							var emy: float = pos.y - 36.0 * z - et * 46.0 * z
							draw_circle(Vector2(emx, emy), (1.3 + (1.0 - et) * 1.0) * z, Color(1.0, 0.56, 0.22, (1.0 - et) * 0.78))
					else:
						var bz: float = 78.0 * z
						var flk: float = 0.86 + 0.14 * sin(fog_phase * 7.5 + gp.x * 0.1)
						_halo(self, pos - Vector2(0, bz * 0.62), 86.0 * z * flk, Color("8a5226"), 0.36)
						draw_texture_rect_region(RELICS_V2, Rect2(pos.x - bz * 0.5, pos.y - bz * 0.94, bz, bz), R_BRAZIER, Color(0.58, 0.50, 0.44))

func _draw_circuits(w: World) -> void:
	var z: float = game.cam_zoom
	for gt in w.gates:
		if not _on_screen(Vector2(gt.x, gt.y + gt.h * 0.5), 900.0): continue
		var gx: float = gt.x + gt.w * 0.5
		var g_bot: Vector2 = _to_screen(Vector2(gx, gt.y + gt.h))
		var g_top: Vector2 = _to_screen(Vector2(gx, gt.y))
		for part in gt.ch.split("+"):
			var lit: bool = gt.latched or w.channel_active(part)
			var col: Color = _ch_color(part, gt.inverted)
			var line_col := Color(col.r, col.g, col.b, 0.46 if lit else 0.14)
			for pl in w.plates:
				if pl.ch == part:
					var sp: Vector2 = _to_screen(Vector2(pl.x, pl.y))
					var pts: PackedVector2Array
					if pl.ceiling:
						var cy: float = sp.y - 12.0 * z
						pts = PackedVector2Array([sp, Vector2(sp.x, cy), Vector2(g_top.x, cy), g_top])
					else:
						var fy: float = maxf(sp.y, g_bot.y) + 14.0 * z
						pts = PackedVector2Array([sp, Vector2(sp.x, fy), Vector2(g_bot.x, fy), g_bot])
					draw_polyline(pts, Color(0.015, 0.018, 0.022, 0.50), 4.6 * z)
					draw_polyline(pts, line_col, 1.8 * z)
			for lv in w.levers:
				if lv.ch == part:
					var sl: Vector2 = _to_screen(Vector2(lv.x, lv.y))
					var fy: float = maxf(sl.y, g_bot.y) + 14.0 * z
					var pts := PackedVector2Array([sl, Vector2(sl.x, fy), Vector2(g_bot.x, fy), g_bot])
					draw_polyline(pts, Color(0.015, 0.018, 0.022, 0.50), 4.6 * z)
					draw_polyline(pts, line_col, 1.8 * z)

func _draw_crumbles(w: World) -> void:
	var z: float = game.cam_zoom
	for cr in w.crumbles:
		if cr.state == 2 or not _on_screen(Vector2((cr.x1 + cr.x2) * 0.5, cr.y), 320.0): continue
		var jx: float = sin(game.clock * 54.0) * 3.0 * z if cr.state == 1 else 0.0
		var tl: Vector2 = _to_screen(Vector2(cr.x1, cr.y)) + Vector2(jx, 0)
		draw_texture_rect_region(PROPS_DARK, Rect2(tl.x - 6.0 * z, tl.y - 8.0 * z, (cr.x2 - cr.x1 + 12.0) * z, (cr.h + 26.0) * z), _dark_cell(3, 1), Color(1.0, 0.78, 0.62) if cr.state == 1 else Color(0.88, 0.90, 0.94))

func _draw_hazards(w: World) -> void:
	var z: float = game.cam_zoom
	for hz in w.hazards:
		if not _on_screen(Vector2(hz.x + hz.w * 0.5, hz.y), 420.0): continue
		var is_p_hz: bool = _is_pilot_zone(w.zone_at(Vector2(hz.x + hz.w * 0.5, hz.y)))
		var sx: float = hz.x
		while sx < hz.x + hz.w - 4.0:
			var cw: float = minf(112.0 if is_p_hz else 68.0, hz.x + hz.w - sx)
			var base_pt: Vector2 = _to_screen(Vector2(sx, hz.y + hz.h))
			if is_p_hz:
				var sp_hp: float = (hz.h + 44.0) * z
				draw_texture_rect_region(pilot_mech_ct, Rect2(base_pt.x - 4.0 * z, base_pt.y - sp_hp + 12.0 * z, cw * z + 8.0 * z, sp_hp), _pilot_cell(0, 1), Color(0.92, 0.96, 1.0))
			else:
				var sp_h: float = (hz.h + 28.0) * z
				draw_texture_rect_region(PROPS_DARK, Rect2(base_pt.x, base_pt.y - sp_h + 6.0 * z, cw * z, sp_h), _dark_cell(0, 2), Color(1.28, 1.32, 1.38))
			sx += 112.0 if is_p_hz else 68.0

func _near_interactive(w: World, gx: float, gy: float, rad: float) -> bool:
	var r2: float = rad * rad
	for pl in w.plates:
		if Vector2(gx - pl.x, gy - pl.y).length_squared() < r2: return true
	for lv in w.levers:
		if Vector2(gx - lv.x, gy - lv.y).length_squared() < r2: return true
	for gt in w.gates:
		var cx: float = gt.x + gt.w * 0.5
		if absf(gx - cx) < gt.w * 0.5 + rad * 0.85 and gy > gt.y - rad * 0.5 and gy < gt.y + gt.h + rad * 0.5: return true
	for rg in w.relic_gates:
		if absf(gx - (rg.x + rg.w * 0.5)) < rad * 0.75 and gy > rg.y - 40.0 and gy < rg.y + rg.h + 40.0: return true
	for bp in w.bounce_pads:
		if Vector2(gx - bp.x, gy - bp.y).length_squared() < r2: return true
	for hz in w.hazards:
		if gx > hz.x - rad * 0.5 and gx < hz.x + hz.w + rad * 0.5 and absf(gy - hz.y) < rad: return true
	for bo in w.bells:
		if Vector2(gx - bo.pos.x, gy - bo.pos.y).length_squared() < (rad + 42.0) * (rad + 42.0): return true
	var zi_n: int = w.zone_at(Vector2(gx, gy))
	var orig_n: Vector2 = w.zone_boxes[zi_n].position
	for dc in Campaigns.SECTORS[zi_n].get("decors", []):
		if str(dc.get("kind", "")) == "brazier":
			var bp_d := orig_n + Vector2(float(dc.get("x", 0.0)), float(dc.get("y", 0.0)))
			if Vector2(gx - bp_d.x, gy - bp_d.y).length_squared() < (rad * 0.85) * (rad * 0.85):
				return true
	return false

func _floor_below_in_zone(w: World, zi: int, gx: float, gy_start: float) -> float:
	var zb: Rect2 = w.zone_boxes[zi]
	var best: float = zb.end.y
	for l in w.zone_ledges[zi]:
		if gx >= float(l[0]) + 8.0 and gx <= float(l[1]) - 8.0:
			var ly1: float = float(l[2])
			if ly1 > gy_start + 90.0 and ly1 < best:
				best = ly1
	return best

func _ensure_arch_cache(w: World) -> void:
	if arch_cache_built:
		return
	arch_cache_built = true
	arch_back.clear()
	arch_front.clear()
	arch_fg.clear()

	# Analyze EVERY ledge across ALL 25 zones automatically (zero hardcoding per room!)
	for li in w.all_ledges.size():
		var l: Array = w.all_ledges[li]
		var x1: float = float(l[0])
		var x2: float = float(l[1])
		var y1: float = float(l[2])
		var y2: float = float(l[3])
		var zi: int = int(l[4])
		if _is_pilot_zone(zi):
			# v18.0 Pilot zones (0 & 1) use pure hand-painted rim caps & props — skip old Blender ARCH_RUINS stamps!
			continue
		var lw: float = x2 - x1
		var lh: float = y2 - y1
		var zb: Rect2 = w.zone_boxes[zi]
		var is_walk_top: bool = (y1 > zb.position.y + 36.0)
		var is_ceiling: bool = (y1 <= zb.position.y + 36.0 and y2 < zb.end.y - 120.0)
		var join_l: bool = _has_touching_ledge(x1 - 1.0, y1, w.all_ledges, l)
		var join_r: bool = _has_touching_ledge(x2 + 1.0, y1, w.all_ledges, l)
		var seed_l: float = x1 * 0.17 + y1 * 0.31 + float(zi) * 7.3

		# 1. Inner L-corners / step-wall rises -> large Cycles collapsed basalt rubble slopes
		if is_walk_top and lw >= 140.0:
			var wall_on_l := false
			var wall_on_r := false
			for ol in w.all_ledges:
				if ol == l: continue
				var oy1: float = float(ol[2])
				var oy2: float = float(ol[3])
				if oy1 <= y1 - 52.0 and oy2 >= y1 - 12.0:
					if absf(float(ol[1]) - x1) <= 8.0: wall_on_l = true
					if absf(float(ol[0]) - x2) <= 8.0: wall_on_r = true
			if wall_on_l and not _near_interactive(w, x1 + 65.0, y1, 74.0):
				var rw_s: float = 162.0 + _hash01(seed_l + 1.1) * 52.0
				var rh_s: float = 84.0 + _hash01(seed_l + 2.3) * 34.0
				arch_front.append({"r": Rect2(x1 - 6.0, y1 - rh_s + 14.0, rw_s, rh_s), "src": _arch_cell(0, 0), "fx": false, "fy": false, "col": Color(0.82, 0.84, 0.88, 0.96), "tile_v": false})
			if wall_on_r and not _near_interactive(w, x2 - 65.0, y1, 74.0):
				var rw_s: float = 162.0 + _hash01(seed_l + 3.7) * 52.0
				var rh_s: float = 84.0 + _hash01(seed_l + 4.9) * 34.0
				arch_front.append({"r": Rect2(x2 - rw_s + 6.0, y1 - rh_s + 14.0, rw_s, rh_s), "src": _arch_cell(0, 0), "fx": true, "fy": false, "col": Color(0.78, 0.80, 0.84, 0.96), "tile_v": false})

		# 2. Exposed outer 90° cliff corners -> fractured corner masonry spall + moss tendrils
		if is_walk_top and lw >= 120.0 and lh >= 40.0:
			if not join_l and not _near_interactive(w, x1 + 12.0, y1, 64.0):
				arch_front.append({"r": Rect2(x1 - 8.0, y1 - 6.0, 86.0, 86.0), "src": _arch_cell(1, 0), "fx": false, "fy": false, "col": Color(0.84, 0.88, 0.92, 0.95), "tile_v": false})
			if not join_r and not _near_interactive(w, x2 - 12.0, y1, 64.0):
				arch_front.append({"r": Rect2(x2 - 78.0, y1 - 6.0, 86.0, 86.0), "src": _arch_cell(1, 0), "fx": true, "fy": false, "col": Color(0.78, 0.82, 0.86, 0.95), "tile_v": false})

		# 3. Suspended bridges, balconies & viaducts -> pointed gothic under-arches, corbels & midground piers
		if is_walk_top and lh < 200.0 and lw > 150.0:
			var span_n: int = maxi(1, int(round(lw / 270.0)))
			var span_w: float = lw / float(span_n)
			var arch_h: float = clampf(span_w * 0.44, 88.0, 142.0)
			for ai in span_n:
				arch_back.append({"r": Rect2(x1 + float(ai) * span_w, y2 - 10.0, span_w + 2.0, arch_h), "src": _arch_cell(1, 1), "fx": false, "fy": false, "col": Color(0.78, 0.82, 0.88, 0.92), "tile_v": false})
			# Flanking curved stone corbel vault haunches
			arch_back.append({"r": Rect2(x1 - 4.0, y2 - 8.0, 112.0, 128.0), "src": _arch_cell(0, 1), "fx": false, "fy": false, "col": Color(0.82, 0.86, 0.92, 0.94), "tile_v": false})
			arch_back.append({"r": Rect2(x2 - 108.0, y2 - 8.0, 112.0, 128.0), "src": _arch_cell(0, 1), "fx": true, "fy": false, "col": Color(0.78, 0.82, 0.88, 0.94), "tile_v": false})
			# Shadowed midground buttress piers dropping down to the chamber floor beneath the bridge
			var pier_xs := [x1 + 36.0, x2 - 36.0]
			if lw > 780.0:
				pier_xs.append((x1 + x2) * 0.5)
			for px_b in pier_xs:
				var fy_b: float = _floor_below_in_zone(w, zi, px_b, y2)
				if fy_b - y2 > 140.0 and not _near_interactive(w, px_b, fy_b, 85.0):
					arch_back.append({"r": Rect2(px_b - 34.0, y2 - 8.0, 68.0, fy_b - y2 + 18.0), "src": _arch_cell(2, 2), "fx": false, "fy": false, "col": Color(0.56, 0.60, 0.66, 0.78), "tile_v": true})

		# 4. Hanging ceilings, lintels & roof ends -> jagged fractured stonework + exposed edge corbels
		if is_ceiling and lw > 120.0:
			var frac_n: int = maxi(1, int(lw / 280.0))
			var frac_w: float = lw / float(frac_n)
			for fi in frac_n:
				var fcx: float = x1 + (float(fi) + 0.5) * frac_w
				if not _near_interactive(w, fcx, y2, 76.0):
					var fh: float = clampf(72.0 + _hash01(seed_l + float(fi) * 9.3) * 44.0, 68.0, 118.0)
					arch_front.append({"r": Rect2(x1 + float(fi) * frac_w, y2 - 14.0, frac_w + 4.0, fh), "src": _arch_cell(2, 1), "fx": (fi % 2 == 1), "fy": false, "col": Color(0.76, 0.80, 0.86, 0.90), "tile_v": false})
			# Corner corbel haunches capping right/left ceiling terminations (e.g. Zone 24 roof opening!)
			if x2 < zb.end.x - 160.0 and not _near_interactive(w, x2, y2, 95.0):
				arch_front.append({"r": Rect2(x2 - 118.0, y2 - 16.0, 126.0, 136.0), "src": _arch_cell(0, 1), "fx": true, "fy": true, "col": Color(0.80, 0.84, 0.90, 0.92), "tile_v": false})
			if x1 > zb.position.x + 160.0 and not _near_interactive(w, x1, y2, 95.0):
				arch_front.append({"r": Rect2(x1 - 8.0, y2 - 16.0, 126.0, 136.0), "src": _arch_cell(0, 1), "fx": false, "fy": true, "col": Color(0.80, 0.84, 0.90, 0.92), "tile_v": false})

		# 5. Deep floors & recessed pits -> half-buried broken gears & tilted fluted columns BEHIND coping!
		if is_walk_top and lw >= 280.0:
			var sc_env: String = str(Campaigns.SECTORS[zi].get("mood", "upper"))
			var gear_ok: bool = (sc_env in ["upper", "mechanism", "cistern", "core"]) or bool(Campaigns.SECTORS[zi].get("quiet", false))
			var slot_n: int = clampi(int(lw / 520.0), 1, 3)
			for si in slot_n:
				var sx: float = lerpf(x1 + 130.0, x2 - 130.0, (float(si) + 0.5) / float(slot_n))
				if _near_interactive(w, sx, y1, 92.0): continue
				var roll: float = _hash01(seed_l + float(si) * 17.7)
				if gear_ok and roll > 0.44:
					var gs: float = 175.0 + _hash01(seed_l + float(si) * 5.3) * 115.0
					arch_back.append({"r": Rect2(sx - gs * 0.5, y1 - gs * 0.72, gs, gs), "src": _arch_cell(3, 0), "fx": (si % 2 == 1), "fy": false, "col": Color(0.76, 0.72, 0.66, 0.92), "tile_v": false})
				else:
					var ps: float = 148.0 + _hash01(seed_l + float(si) * 8.1) * 76.0
					arch_back.append({"r": Rect2(sx - ps * 0.5, y1 - ps + 28.0, ps, ps), "src": _arch_cell(2, 0), "fx": (roll < 0.22), "fy": false, "col": Color(0.76, 0.80, 0.86, 0.90), "tile_v": false})

		# 6. Subtle near-camera foreground cavernous basalt crags firmly anchored inside wide bedrock rims (1.04x parallax!)
		if is_walk_top and lh >= 190.0 and lw >= 520.0 and not bool(Campaigns.SECTORS[zi].get("quiet", false)):
			var fy_fg: float = y1 + 215.0
			arch_fg.append({"r": Rect2(x1 + 8.0, fy_fg - 64.0, 210.0, 175.0), "src": _arch_cell(3, 2), "fx": false, "fy": false, "col": Color(0.18, 0.22, 0.26, 0.72), "tile_v": false})
			if lw > 780.0:
				arch_fg.append({"r": Rect2(x2 - 218.0, fy_fg - 64.0, 210.0, 175.0), "src": _arch_cell(3, 2), "fx": true, "fy": false, "col": Color(0.18, 0.22, 0.26, 0.72), "tile_v": false})

	# 7. World-wide monumental floor-to-ceiling cast-iron drainage pipes, 90° elbows & anchor chain columns!
	for zi in Campaigns.SECTORS.size():
		if _is_pilot_zone(zi):
			continue
		var zb: Rect2 = w.zone_boxes[zi]
		var z_mood: String = str(Campaigns.SECTORS[zi].get("mood", "upper"))
		var n_cols: int = 3 if bool(Campaigns.SECTORS[zi].get("quiet", false)) else 2
		for ci in n_cols:
			var gx: float = lerpf(zb.position.x + 260.0, zb.end.x - 260.0, (float(ci) + 0.5) / float(n_cols))
			var gy_bot: float = _floor_below_in_zone(w, zi, gx, zb.position.y + 40.0)
			if gy_bot - zb.position.y < 320.0: continue
			if _near_interactive(w, gx, gy_bot, 110.0): continue
			var is_chain: bool = (ci == 1 and z_mood in ["upper", "mechanism", "core"]) or (z_mood == "rift")
			if is_chain:
				arch_back.append({"r": Rect2(gx - 38.0, zb.position.y - 20.0, 76.0, gy_bot - zb.position.y + 40.0), "src": _arch_cell(3, 1), "fx": false, "fy": false, "col": Color(0.62, 0.64, 0.68, 0.72), "tile_v": true})
			else:
				var pw: float = 78.0 if z_mood in ["cistern", "mechanism"] else 62.0
				arch_back.append({"r": Rect2(gx - pw * 0.5, zb.position.y - 20.0, pw, gy_bot - zb.position.y + 40.0), "src": _arch_cell(0, 2), "fx": false, "fy": false, "col": Color(0.68, 0.72, 0.78, 0.80), "tile_v": true})
				if z_mood in ["cistern", "mechanism"] and ci == 0:
					# Curved 90° cast-iron drainage elbow seated flush into wall seam!
					arch_back.append({"r": Rect2(gx - 78.0, zb.position.y + 120.0, 126.0, 126.0), "src": _arch_cell(1, 2), "fx": false, "fy": false, "col": Color(0.70, 0.74, 0.80, 0.84), "tile_v": false})

func _draw_arch_list(ci: CanvasItem, items: Array, parallax: float) -> void:
	var z: float = game.cam_zoom
	var vp_c := Vector2(800.0, 450.0)
	for it in items:
		var r: Rect2 = it["r"]
		var p_tl: Vector2 = _to_screen(r.position)
		var p_br: Vector2 = _to_screen(r.end)
		if parallax != 1.0:
			p_tl = vp_c + (p_tl - vp_c) * parallax
			p_br = vp_c + (p_br - vp_c) * parallax
		if p_br.x < -160.0 or p_tl.x > 1760.0 or p_br.y < -160.0 or p_tl.y > 1060.0:
			continue
		var rw: float = p_br.x - p_tl.x
		var rh: float = p_br.y - p_tl.y
		var src: Rect2 = it["src"]
		var fx: bool = bool(it["fx"])
		var fy: bool = bool(it["fy"])
		var col: Color = it["col"]
		var tile_v: bool = bool(it["tile_v"])
		if tile_v:
			var tile_h: float = maxf(48.0, rw * 1.45)
			var y_c: float = p_tl.y
			while y_c < p_br.y - 0.5:
				var th_s: float = minf(tile_h, p_br.y - y_c)
				var sr := Rect2(src.position.x, src.position.y, src.size.x, src.size.y * (th_s / tile_h))
				ci.draw_texture_rect_region(ARCH_RUINS, Rect2(p_tl.x, y_c, rw, th_s), sr, col)
				y_c += th_s
		else:
			var sx: float = -1.0 if fx else 1.0
			var sy: float = -1.0 if fy else 1.0
			var ctr: Vector2 = Vector2(p_tl.x + rw * 0.5, p_tl.y + rh * 0.5)
			ci.draw_set_transform(ctr, 0.0, Vector2(sx, sy))
			ci.draw_texture_rect_region(ARCH_RUINS, Rect2(-rw * 0.5, -rh * 0.5, rw, rh), src, col)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_quiet_setpieces(w: World) -> void:
	var z: float = game.cam_zoom
	# Quiet Hall I (Zone 6): Distant misty upper viaduct silhouette where a tiny warm-lantern figure pauses & fades!
	var z6_orig: Vector2 = w.zone_boxes[6].position
	if _on_screen(z6_orig + Vector2(1860.0, 260.0), 1600.0):
		var br_y: float = _to_screen(z6_orig + Vector2(0.0, 260.0)).y
		var br_x0: float = _to_screen(z6_orig + Vector2(880.0, 0.0)).x
		var br_x1: float = _to_screen(z6_orig + Vector2(3080.0, 0.0)).x
		draw_rect(Rect2(br_x0, br_y, br_x1 - br_x0, 22.0 * z), Color(0.18, 0.22, 0.26, 0.88))
		var cycle_t: float = fposmod(fog_phase * 0.048, 1.0)
		var walk_u: float = clampf(cycle_t / 0.62, 0.0, 1.0)
		var fig_x: float = lerpf(1340.0, 2420.0, smoothstep(0.0, 1.0, walk_u))
		var fig_a: float = sin(cycle_t * PI) * 0.96
		if fig_a > 0.05:
			var fp: Vector2 = _to_screen(z6_orig + Vector2(fig_x, 260.0))
			var fs: float = 60.0 * z
			var moving: bool = (cycle_t < 0.30 or cycle_t > 0.48)
			draw_set_transform(fp, 0.0, Vector2(1.0, 1.0))
			draw_texture_rect_region(PILGRIM_ANIM, Rect2(-fs * 0.5, -fs * (352.0 / 400.0), fs, fs), _anim_cell(0, 1 if moving else 0), Color(0.32, 0.36, 0.42, fig_a))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var lp: Vector2 = fp + Vector2(14.0 * z, -17.0 * z)
			_halo(self, lp, 128.0 * z, Color("e2a052"), 0.72 * fig_a)
			draw_circle(lp, 4.2 * z, Color(1.0, 0.90, 0.62, fig_a))

	# Quiet Hall III (Zone 19): Colossal 760px live-swinging bronze cathedral Pendulum sweeping volumetric light!
	var z19_orig: Vector2 = w.zone_boxes[19].position
	var pivot_gp: Vector2 = z19_orig + Vector2(1520.0, 0.0)
	if _on_screen(pivot_gp + Vector2(0.0, 460.0), 1100.0):
		var ang: float = sin(fog_phase * (TAU / 7.0)) * 0.66
		var piv_s: Vector2 = _to_screen(pivot_gp)
		var arm_len: float = 760.0 * z
		var bob_s: Vector2 = piv_s + Vector2(sin(ang), cos(ang)) * arm_len
		# Soft sweeping volumetric light cone from swinging bronze disc
		var perp := Vector2(cos(ang), -sin(ang))
		draw_colored_polygon(PackedVector2Array([
			bob_s - perp * 18.0 * z, bob_s + perp * 18.0 * z,
			bob_s + Vector2(sin(ang), cos(ang)) * 180.0 * z + perp * 165.0 * z,
			bob_s + Vector2(sin(ang), cos(ang)) * 180.0 * z - perp * 165.0 * z,
		]), Color(0.74, 0.64, 0.44, 0.055))
		draw_line(piv_s, bob_s, Color(0.24, 0.20, 0.16, 0.90), maxf(3.0, 9.0 * z))
		draw_line(piv_s - perp * 3.0 * z, bob_s - perp * 3.0 * z, Color(BRASS_HI, 0.34), maxf(1.2, 2.0 * z))
		_halo(self, bob_s, 145.0 * z, Color("b49258"), 0.42)
		draw_circle(bob_s, 68.0 * z, Color(0.26, 0.21, 0.15, 0.96))
		draw_arc(bob_s, 68.0 * z, 0.0, TAU, 36, Color(BRASS_HI, 0.62), maxf(2.0, 3.2 * z), true)
		draw_arc(bob_s, 42.0 * z, 0.0, TAU, 28, Color(BRASS, 0.48), maxf(1.4, 2.0 * z), true)
		draw_circle(bob_s, 14.0 * z, Color(0.08, 0.07, 0.06, 0.96))

func _draw_puddles(w: World) -> void:
	# Mirror-black shallow puddles + murky husk/player reflections + expanding silver footstep ripples!
	var z: float = game.cam_zoom
	for zi in Campaigns.SECTORS.size():
		var sc: Dictionary = Campaigns.SECTORS[zi]
		if not sc.has("puddles"): continue
		var orig: Vector2 = sc["origin"]
		for pd in sc["puddles"]:
			var rc: Rect2 = pd
			var tl: Vector2 = _to_screen(orig + rc.position)
			var br: Vector2 = _to_screen(orig + rc.end)
			if br.x < -40.0 or tl.x > 1640.0 or tl.y > 940.0 or br.y < -40.0: continue
			draw_rect(Rect2(tl.x, tl.y, br.x - tl.x, maxf(10.0 * z, br.y - tl.y)), Color(0.06, 0.10, 0.13, 0.72))
			draw_line(tl, Vector2(br.x, tl.y), Color(0.66, 0.76, 0.84, 0.48), maxf(1.2, 1.8 * z))
			# Subtle inverted murky reflection of standing husks inside puddle
			for hk in w.husks:
				if hk.p.x >= orig.x + rc.position.x and hk.p.x <= orig.x + rc.end.x and absf(hk.p.y - (orig.y + rc.end.y)) < 16.0:
					var hsp: Vector2 = _to_screen(hk.p)
					if hsp.x > -80.0 and hsp.x < 1680.0:
						var rs: float = 88.0 * z
						draw_set_transform(Vector2(hsp.x, tl.y + 4.0 * z), 0.0, Vector2(float(hk.face), -0.45))
						draw_texture_rect_region(PILGRIM_ANIM, Rect2(-rs * 0.5, -rs * (352.0 / 400.0), rs, rs), _anim_cell(3, 4), Color(0.32, 0.38, 0.46, 0.28))
						draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# Subtle inverted murky reflection of live player
			var ap: Vector2 = w.active().p
			if ap.x >= orig.x + rc.position.x and ap.x <= orig.x + rc.end.x and absf(ap.y - (orig.y + rc.end.y)) < 22.0:
				var asp: Vector2 = _to_screen(ap)
				var prs: float = 96.0 * z
				draw_set_transform(Vector2(asp.x, tl.y + 4.0 * z), 0.0, Vector2(float(w.active().face), -0.48))
				draw_texture_rect_region(PILGRIM_ANIM, Rect2(-prs * 0.5, -prs * (352.0 / 400.0), prs, prs), _anim_cell(0, 0), Color(0.56, 0.64, 0.72, 0.28))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for rp in game.puddle_ripples:
		var rpd: Dictionary = rp
		var u: float = clampf(float(rpd["age"]) / 1.35, 0.0, 1.0)
		var sp_r: Vector2 = _to_screen(Vector2(float(rpd["x"]), float(rpd["y"])))
		var rx: float = lerpf(8.0, float(rpd["max_r"]), u) * z
		draw_set_transform(sp_r, 0.0, Vector2(1.0, 0.24))
		draw_arc(Vector2.ZERO, rx, 0.0, TAU, 28, Color(0.76, 0.84, 0.90, (1.0 - u) * 0.62), 1.8, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _compute_child_pose(b, is_live: bool, idx: int) -> Dictionary:
	var f: float = float(b.face)
	var run_frames := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 1)]
	var col_i := 0
	var row_i := 0
	var sx_sc := 1.0
	var sy_sc := 1.0
	var pose_rot := 0.0
	var trans_dy := 0.0
	if is_live and game.stage == 0 and game.intro_active:
		if game.intro_timer < 1.15:
			col_i = 1; row_i = 0 # WAKE_KNEEL (sleepy half-closed eyes!)
		elif game.intro_timer < 1.85:
			col_i = 2; row_i = 0 # low crouch rising gently
		else:
			col_i = 0; row_i = 0
			sy_sc = 1.0 + sin(fog_phase * 1.8) * 0.012
	elif b.crouch:
		col_i = 2; row_i = 0
		sy_sc = 1.0 + sin(fog_phase * 1.8 + float(idx)) * 0.012
	elif b.foot == World.FREE:
		if b.v.y < -140.0:
			col_i = 0; row_i = 1
			sx_sc = 0.94; sy_sc = 1.07; pose_rot = -f * 0.10
		else:
			col_i = 2; row_i = 1
			sx_sc = 0.96; sy_sc = 1.05; pose_rot = f * 0.10
	elif b.squash > 0.34:
		col_i = 2; row_i = 0 # HEAVY_LAND recovery crouch
		sx_sc = 1.09; sy_sc = 0.91
	elif absf(b.v.x) > 36.0:
		# Smooth 4-step stride driven directly by b.walk -> naturally plays backward during rewind!
		var rf: Vector2i = run_frames[int(floorf(absf(b.walk) * 0.42)) % run_frames.size()]
		col_i = rf.x; row_i = rf.y
	else:
		col_i = 0; row_i = 0
		sy_sc = 1.0 + sin(fog_phase * 1.8 + float(idx)) * 0.012

	# Subtle elastic wind-pullback lean during active rewind (NEVER freezes pose!)
	if is_live and game.rewinding and not game.anchor_active:
		pose_rot += clampf(game.rewind_vel.x / 560.0, -1.0, 1.0) * 0.11
		sx_sc *= 1.0 + clampf(game.rewind_vel.length() / 1800.0, 0.0, 0.05)

	pose_rot += f * (sin(clampf(b.grip_anim, 0.0, 1.0) * PI) * 0.14 + sin(clampf(b.crouch_blend, 0.0, 1.0) * PI) * 0.04)
	trans_dy = (sin(clampf(b.grip_anim, 0.0, 1.0) * PI) * 4.0 + sin(clampf(b.crouch_blend, 0.0, 1.0) * PI) * 3.0) * game.cam_zoom
	return {"col": col_i, "row": row_i, "sx": sx_sc, "sy": sy_sc, "rot": pose_rot, "dy": trans_dy}

func _draw_aim_dot(fg: CanvasItem, dot: Vector2, alpha: float, progress: float) -> void:
	var fade := alpha * (1.0 - 0.45 * progress)
	fg.draw_circle(dot, DOT_RADIUS + 1.35, Color(AIM_INK, fade), true, -1.0, true)
	fg.draw_circle(dot, DOT_RADIUS, Color(AIM_GOLD, fade), true, -1.0, true)

func _draw_aim_arrow(fg: CanvasItem, origin: Vector2, dir: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var tip := origin + dir * ARROW_END
	var wing := dir.orthogonal() * ARROW_HALF_WIDTH
	var base := tip - dir * ARROW_HEAD
	var shaft := PackedVector2Array([origin + dir * ARROW_START, tip - dir * 2.0])
	var head := PackedVector2Array([base + wing, tip, base - wing])
	for width in [ARROW_STROKE * 2.0, ARROW_STROKE]:
		var color := Color(AIM_INK, alpha * ARROW_OUTLINE_RATIO) if width > ARROW_STROKE else Color(AIM_GOLD, alpha)
		var tail := Color(color, color.a * ARROW_TAIL_RATIO)
		fg.draw_polyline_colors(shaft, PackedColorArray([tail, color]), width, true)
		fg.draw_polyline(head, color, width, true)
