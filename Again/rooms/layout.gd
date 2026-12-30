@tool
extends Node2D
# 에디터에서만 지형 단면과 구역 번호를 그린다. 실제 플레이에서는 시뮬레이션이 좌표를 사용한다.
const Campaigns = preload("res://data/campaigns.gd")

func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	for i in Campaigns.SECTORS.size():
		var sector: Dictionary = Campaigns.SECTORS[i]
		var origin: Vector2 = sector.origin
		draw_rect(Rect2(origin, sector.size), Color("#83c9ee"), false, 3.0)
		draw_string(ThemeDB.fallback_font, origin + Vector2(30, 74), "Zone %02d" % i, HORIZONTAL_ALIGNMENT_LEFT, -1, 54)
		for ledge in sector.get("ledges", []):
			var bounds := Rect2(origin + Vector2(ledge[0], ledge[2]), Vector2(ledge[1] - ledge[0], ledge[3] - ledge[2]))
			draw_rect(bounds, Color("#264659bc"))
			draw_rect(bounds, Color("#97c3c6"), false, 2.0)

# 구역 데이터를 한 번 복사해 씬 인스턴스마다 독립적인 배치를 만든다.
# 시뮬레이션 배열 순서는 저장 및 되감기와 연결되므로 씬 트리의 순서에 의존하지 않는다.
func build_layout() -> Array:
	var sectors := Campaigns.SECTORS.duplicate(true)
	for zone in $Interactables.get_children():
		if not zone.has_meta("sector"):
			continue
		var i: int = zone.get_meta("sector")
		var sector: Dictionary = sectors[i]
		for marker in zone.get_children():
			if not marker is Marker2D or not marker.has_meta("kind"):
				continue
			var key: String = marker.get_meta("kind")
			var pos: Vector2 = to_local(marker.global_position) - sector.origin
			if key == "bell":
				sector.bell = pos
				continue
			var idx: int = marker.get_meta("slot")
			if not sector.has(key) or idx < 0 or idx >= sector[key].size():
				push_warning("Missing campaign entry for %s" % marker.get_path())
				continue
			var item: Dictionary = sector[key][idx]
			if key == "props":
				item.p = pos
			else:
				item.x = pos.x
				item.y = pos.y
	for i in sectors.size():
		var spawn := $SpawnPoints.get_node_or_null("Zone%02d" % i) as Marker2D
		if spawn != null:
			sectors[i].spawn = to_local(spawn.global_position) - sectors[i].origin
	return sectors
