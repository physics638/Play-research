extends Node2D

const Renderer = preload("res://rooms/environment/paint.gd")
const World = preload("res://systems/simulation/world.gd")
@onready var renderer: Renderer = owner.get_node("World/Environment")
@onready var game = owner

func _draw() -> void:
	_draw_world_fg(self)

func _draw_world_fg(fg: CanvasItem) -> void:
	if game == null or game.room == null:
		return
	var w: World = game.room
	# Subtle near-camera foreground cavernous basalt crags anchored cleanly inside bedrock rims (1.04x parallax)
	renderer._ensure_arch_cache(w)
	renderer._draw_arch_list(fg, renderer.arch_fg, 1.04)
	# United open-air silver rain shaft spanning Zone 24 (-680..0) & Zone 0 (0..330)!
	_draw_rain_shaft(fg, Rect2(-680.0, 0.0, 1010.0, 700.0), Vector2.ZERO)
	var px_scr: float = renderer._to_screen(w.active().p).x
	var pf_fg: float = renderer._pilot_blend_factor()
	if pf_fg > 0.02:
		# Pull framing slightly outward so distant Zone 0 Lantern-Bearer stays unmistakably visible!
		fg.draw_texture_rect(renderer.PILOT_FG, Rect2(-78.0, -44.0, 1756.0, 988.0), false, Color(0.12, 0.16, 0.20, 0.82 * pf_fg))
	if pf_fg < 0.98:
		var edge_a: float = clampf(minf(absf(px_scr - 70.0), absf(px_scr - 1530.0)) / 180.0, 0.14, 0.34)
		fg.draw_texture_rect(renderer.FG_FRAME, Rect2(0, 0, 1600, 900), false, Color(0.05, 0.06, 0.07, 0.44 * (1.0 - pf_fg)))
		if renderer.glow_tex != null:
			fg.draw_texture_rect(renderer.glow_tex, Rect2(-180.0, -160.0, 340.0, 1220.0), false, Color(0.01, 0.014, 0.018, edge_a * 1.4 * (1.0 - pf_fg)))
			fg.draw_texture_rect(renderer.glow_tex, Rect2(1440.0, -160.0, 340.0, 1220.0), false, Color(0.01, 0.014, 0.018, edge_a * 1.4 * (1.0 - pf_fg)))
	_draw_vignette(fg)
	if game.rewinding:
		fg.draw_rect(Rect2(0, 0, 1600, 900), Color(0.06, 0.10, 0.13, 0.14))
	elif w.env_at(w.active().p) == "DILATE" and w.cycle == 1:
		fg.draw_rect(Rect2(0, 0, 1600, 900), Color(0.24, 0.18, 0.08, 0.08))

func _draw_rain_shaft(fg: CanvasItem, rc: Rect2, origin: Vector2) -> void:
	var tl: Vector2 = renderer._to_screen(origin + rc.position)
	var br: Vector2 = renderer._to_screen(origin + rc.end)
	if br.x < -20.0 or tl.x > 1620.0 or br.y < -20.0 or tl.y > 920.0:
		return
	var z: float = game.cam_zoom
	var slant: float = 52.0 * z
	# Soft vertical feather at the bottom so the open-air chasm shaft never cuts off harshly in midair
	var poly := PackedVector2Array([
		Vector2(tl.x + slant * 0.4, tl.y - 20.0), Vector2(br.x + slant * 0.4, tl.y - 20.0),
		Vector2(br.x - slant * 0.6, br.y), Vector2(tl.x - slant * 0.6, br.y),
	])
	var v_cols := PackedColorArray([
		Color(0.68, 0.78, 0.86, 0.10), Color(0.68, 0.78, 0.86, 0.10),
		Color(0.68, 0.78, 0.86, 0.0), Color(0.68, 0.78, 0.86, 0.0),
	])
	fg.draw_polygon(poly, v_cols)
	renderer._halo(fg, Vector2((tl.x + br.x) * 0.5, tl.y + 80.0), (br.x - tl.x) * 0.75, Color(0.70, 0.78, 0.85), 0.30)
	for i in 72:
		var u_x: float = renderer._hash01(float(i) * 3.17)
		var spd: float = 430.0 + renderer._hash01(float(i) * 7.11) * 290.0
		var rx: float = lerpf(tl.x, br.x, u_x) - fposmod(game.clock * 46.0 + float(i) * 19.0, 48.0) * 0.25
		var ry: float = tl.y + fposmod(game.clock * spd + float(i) * 61.3, maxf(120.0, br.y - tl.y))
		var u_fade: float = 1.0 - smoothstep(br.y - 160.0 * z, br.y, ry)
		var rlen: float = (18.0 + renderer._hash01(float(i) * 11.4) * 28.0) * z
		fg.draw_line(Vector2(rx, ry), Vector2(rx - 4.5, ry + rlen), Color(0.78, 0.84, 0.88, 0.34 * u_fade), 1.0)
	var wet_y: float = renderer._to_screen(Vector2(0.0, 700.0)).y
	if wet_y > 0.0 and wet_y < 900.0:
		for si in 12:
			var t_s: float = fposmod(game.clock * (0.9 + renderer._hash01(float(si) * 5.2) * 0.7) + float(si) * 0.37, 1.0)
			var sx: float = lerpf(tl.x + 18.0, br.x - 18.0, renderer._hash01(float(si) * 13.7))
			fg.draw_arc(Vector2(sx, wet_y), (3.0 + t_s * 14.0) * z, PI, TAU, 14, Color(0.78, 0.84, 0.88, (1.0 - t_s) * 0.26), 1.0, true)

func _draw_vignette(fg: CanvasItem) -> void:
	var vm: float = lerpf(1.0, float(renderer._mood_cfg()["vig_ui"]), renderer._pilot_blend_factor())
	for i in 10:
		var u: float = 1.0 - float(i) / 10.0
		var a: float = u * u * 0.42 * vm
		fg.draw_rect(Rect2(0.0, float(i) * 13.0, 1600.0, 14.0), Color(0.01, 0.014, 0.018, a))
		fg.draw_rect(Rect2(0.0, 900.0 - float(i + 1) * 13.0, 1600.0, 14.0), Color(0.01, 0.014, 0.018, a))
		fg.draw_rect(Rect2(float(i) * 17.0, 0.0, 18.0, 900.0), Color(0.01, 0.014, 0.018, a * 0.84))
		fg.draw_rect(Rect2(1600.0 - float(i + 1) * 17.0, 0.0, 18.0, 900.0), Color(0.01, 0.014, 0.018, a * 0.84))

# 가느다란 회색 선은 과거 이동 기록이다. 반발 방향은 별도의 짧은 금색 화살표로 표시한다.
