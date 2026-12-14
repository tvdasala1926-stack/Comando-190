class_name MapPainter
extends RefCounted
## Desenha a cidade em visão isométrica só com formas (arte trocável depois).

const TILE_W := 128.0
const TILE_H := 64.0
const FLOOR_H := 22.0
const ROAD_EVERY := 4

static func tile_to_world(t: Vector2) -> Vector2:
	return Vector2((t.x - t.y) * TILE_W / 2.0, (t.x + t.y) * TILE_H / 2.0)

static func is_road(x: int, y: int) -> bool:
	return x % ROAD_EVERY == 0 or y % ROAD_EVERY == 0

static func diamond(center: Vector2, lift := 0.0, scale := 1.0) -> PackedVector2Array:
	var w := TILE_W / 2.0 * scale
	var h := TILE_H / 2.0 * scale
	var c := center - Vector2(0, lift)
	return PackedVector2Array([c + Vector2(0, -h), c + Vector2(w, 0), c + Vector2(0, h), c + Vector2(-w, 0)])

## Centro (no chão) do tile.
static func tile_center(x: int, y: int) -> Vector2:
	return tile_to_world(Vector2(x, y)) + Vector2(0, TILE_H / 2.0)

static func bounds(city: Dictionary) -> Rect2:
	var n: int = city.size
	var left := tile_to_world(Vector2(0, n)).x
	var right := tile_to_world(Vector2(n, 0)).x
	return Rect2(left - 200, -600, right - left + 400, tile_to_world(Vector2(n, n)).y + 900)

static func building_height(city: Dictionary, x: int, y: int) -> float:
	var f: Array = city.floors
	var h := hash(Vector3i(city.id, x, y))
	var lo := int(f[0])
	var hi := int(f[1])
	return float(lo + absi(h) % (hi - lo + 1)) * FLOOR_H

static func draw_city(ci: CanvasItem, city: Dictionary, owned: bool) -> void:
	var pal: Dictionary = city.palette
	var ground := Color(pal.ground)
	var road := Color(pal.road)
	var bld := Color(pal.building)
	var roof := Color(pal.roof)
	var accent := Color(pal.accent)
	var n: int = city.size
	var loc_at := {}
	for l in city.locations:
		loc_at[Vector2i(int(l.x), int(l.y))] = l
	var font := ThemeDB.fallback_font
	# Desenha de trás para frente (soma x+y crescente).
	for s in range(0, 2 * n - 1):
		for x in range(0, n):
			var y := s - x
			if y < 0 or y >= n:
				continue
			var c := tile_center(x, y)
			var key := Vector2i(x, y)
			if is_road(x, y):
				ci.draw_colored_polygon(diamond(c), road)
				if city.id >= 3 and (x % ROAD_EVERY == 0) != (y % ROAD_EVERY == 0):
					ci.draw_line(c - Vector2(6, 3), c + Vector2(6, 3), Color(1, 1, 1, 0.5), 2)
				continue
			ci.draw_colored_polygon(diamond(c), ground.darkened(0.04 * ((x + y) % 2)))
			if loc_at.has(key):
				var l: Dictionary = loc_at[key]
				var is_station: bool = l.kind == "delegacia"
				var top := Color("#2f5fb3") if (is_station and owned) else (Color("#8a8f99") if is_station else accent)
				_box(ci, c, maxf(building_height(city, x, y), 2 * FLOOR_H) + 10.0, bld.lightened(0.1), top, 0.86)
				continue
			var hsh := absi(hash(Vector3i(x, y, city.id * 7)))
			if hsh % 5 == 0:
				_tree(ci, c, accent)
			elif hsh % 5 != 1:
				_box(ci, c, building_height(city, x, y), bld.darkened(0.05 * (hsh % 3)), roof, 0.78)
	# Nomes dos locais por cima de tudo.
	for l in city.locations:
		var c2 := tile_center(int(l.x), int(l.y))
		var h2 := maxf(building_height(city, int(l.x), int(l.y)), 2 * FLOOR_H) + 10.0
		var label: String = l.name.to_upper() if l.kind == "delegacia" else l.name
		var p := c2 - Vector2(0, h2 + 46)
		var sz := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		ci.draw_rect(Rect2(p - Vector2(sz.x / 2 + 8, 20), Vector2(sz.x + 16, 28)), Color(0, 0, 0, 0.55))
		ci.draw_string(font, p - Vector2(sz.x / 2, 0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

static func _box(ci: CanvasItem, c: Vector2, h: float, wall: Color, top: Color, scale: float) -> void:
	var base := diamond(c, 0.0, scale)
	var lid := diamond(c, h, scale)
	# face esquerda e direita
	ci.draw_colored_polygon(PackedVector2Array([base[3], base[2], lid[2], lid[3]]), wall.darkened(0.15))
	ci.draw_colored_polygon(PackedVector2Array([base[2], base[1], lid[1], lid[2]]), wall.darkened(0.3))
	ci.draw_colored_polygon(lid, top)
	# janelas
	var floors := int(h / FLOOR_H)
	for f in range(floors):
		var t := (f + 0.5) / maxf(1.0, floors)
		var a := base[3].lerp(lid[3], t).lerp(base[2].lerp(lid[2], t), 0.5)
		var b := base[2].lerp(lid[2], t).lerp(base[1].lerp(lid[1], t), 0.5)
		ci.draw_rect(Rect2(a - Vector2(4, 4), Vector2(8, 7)), Color(1, 0.95, 0.7, 0.8))
		ci.draw_rect(Rect2(b - Vector2(4, 4), Vector2(8, 7)), Color(1, 0.95, 0.7, 0.6))

static func _tree(ci: CanvasItem, c: Vector2, leaf: Color) -> void:
	ci.draw_line(c, c - Vector2(0, 22), Color("#6b4a2b"), 5)
	ci.draw_circle(c - Vector2(0, 34), 18, leaf.darkened(0.1))
	ci.draw_circle(c - Vector2(-6, 40), 10, leaf.lightened(0.15))
