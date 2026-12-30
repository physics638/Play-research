extends Node2D

const Renderer = preload("res://rooms/environment/paint.gd")
const World = preload("res://systems/simulation/world.gd")
@onready var renderer: Renderer = owner.get_node("World/Environment")
@onready var game = owner

func _draw() -> void:
	if game == null or game.room == null:
		return
	var w: World = game.room
	_draw_fx_and_splashes(w)
	_draw_ambient_ash()
	renderer._draw_fog_bands(renderer._blended_theme(), 0.14, 0.60, self)

func _draw_ambient_ash() -> void:
	for i in 26:
		var sx: float = fposmod(renderer._hash01(float(i) * 4.3) * 1600.0 - game.clock * (8.0 + renderer._hash01(float(i) * 7.1) * 14.0), 1640.0) - 20.0
		var sy: float = fposmod(renderer._hash01(float(i) * 9.7) * 900.0 - game.clock * (5.0 + renderer._hash01(float(i) * 2.9) * 11.0), 940.0) - 20.0
		var r: float = 1.0 + renderer._hash01(float(i) * 13.1) * 1.6
		draw_circle(Vector2(sx, sy), r, Color(0.46, 0.48, 0.52, 0.14 + 0.08 * sin(renderer.fog_phase * 1.6 + float(i))))

func _draw_fx_and_splashes(w: World) -> void:
	var z: float = game.cam_zoom
	for d in game.dust_fx:
		var u: float = 1.0 - float(d["age"]) / float(d["life"])
		var c: Color = d["col"]
		draw_circle(renderer._to_screen(d["p"]), float(d["r"]) * z * (0.6 + u * 0.4), Color(c.r, c.g, c.b, c.a * u * 0.82))
	for sp in game.splash:
		var age: float = game.clock - float(sp[0])
		if age > 0.75: continue
		var kind: String = str(sp[1])
		var at: Vector2 = renderer._to_screen(sp[2])
		var u: float = age / 0.75
		if kind in ["bell", "resonance", "split", "echo_recoil", "snap"]:
			draw_arc(at, (18.0 + u * 86.0) * z, 0.0, TAU, 36, Color(renderer.BRASS_HI if kind == "bell" else renderer.PEWTER, (1.0 - u) * 0.34), 1.4, true)
		elif kind == "water":
			draw_arc(at, (10.0 + u * 44.0) * z, PI, TAU, 24, Color(0.62, 0.76, 0.80, (1.0 - u) * 0.44), 1.5, true)

# ==============================================================================
# WORLD FOREGROUND (z_index = 5, lit by Chiaroscuro post-process!)
# ==============================================================================
