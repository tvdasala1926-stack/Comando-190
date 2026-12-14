class_name MapPainter
extends RefCounted
## Desenha a cidade isométrica com as peças Kenney, a partir do CityLayout.

const TILE_W := 132.0
const TILE_H := 66.0
const BASE_DEPTH := 69.0     # do centro do topo do tile até o fundo da imagem
const FLOOR_H := 35.0
const FLOOR_DX := 17.0

static func tile_to_world(t: Vector2) -> Vector2:
	return Vector2((t.x - t.y) * TILE_W / 2.0, (t.x + t.y) * TILE_H / 2.0)

## Centro do topo do tile.
static func tile_center(x: int, y: int) -> Vector2:
	return tile_to_world(Vector2(x, y)) + Vector2(0, TILE_H / 2.0)

static func bounds(city: Dictionary) -> Rect2:
	var n: int = city.size
	var left := tile_to_world(Vector2(0, n)).x
	var right := tile_to_world(Vector2(n, 0)).x
	return Rect2(left - 100, -500, right - left + 200, tile_to_world(Vector2(n, n)).y + 700)

## Quantos pixels acima do centro do tile fica o topo do prédio (0 se não tem).
static func building_top_offset(cell: Dictionary) -> float:
	var b: Dictionary = cell.building
	if b.is_empty():
		return 20.0 if cell.prop != "" else 0.0
	var cat := AssetCatalog.load_default()
	var base: Texture2D = cat.texture(b.base)
	var top: float = base.get_height() - BASE_DEPTH + FLOOR_H * b.floors.size()
	if b.roof != "":
		top += 20.0
	return top

## Lista de desenho ordenada de trás para frente: [{tex, pos}].
static func draw_ops(layout: Dictionary) -> Array:
	var cat := AssetCatalog.load_default()
	var n: int = layout.size
	var ops: Array = []
	for s in range(0, 2 * n - 1):
		for x in range(0, n):
			var y := s - x
			if y < 0 or y >= n:
				continue
			var cell: Dictionary = layout.cells[Vector2i(x, y)]
			var c := tile_center(x, y)
			var b: Dictionary = cell.building
			if b.is_empty():
				var g: Texture2D = cat.texture(cell.ground)
				ops.append({"tex": g, "pos": c - Vector2(g.get_width() / 2.0, cell.anchor_y), "d": s})
				if cell.prop != "":
					var p: Texture2D = cat.texture(cell.prop)
					ops.append({"tex": p, "pos": c - Vector2(p.get_width() / 2.0, p.get_height() - 6.0), "d": s})
				continue
			# Prédio: o térreo já tem a calçada embaixo.
			var base: Texture2D = cat.texture(b.base)
			var bp := c - Vector2(base.get_width() / 2.0, base.get_height() - BASE_DEPTH)
			ops.append({"tex": base, "pos": bp, "d": s})
			var k := 0
			for f in b.floors:
				k += 1
				ops.append({"tex": cat.texture(f), "pos": bp + Vector2(FLOOR_DX, -FLOOR_H * k), "d": s})
			if b.roof != "":
				ops.append({"tex": cat.texture(b.roof), "pos": bp + Vector2(FLOOR_DX, -FLOOR_H * k + 2.0), "d": s})
	return ops

## Desenha o mapa intercalando sprites móveis ({tex, pos, d, mod?}) na profundidade certa.
## Um sprite na profundidade d é desenhado depois de tudo com profundidade <= d.
static func draw_city(ci: CanvasItem, ops: Array, dyn: Array = []) -> void:
	dyn.sort_custom(func(a, b): return a.d < b.d)
	var j := 0
	for op in ops:
		while j < dyn.size() and dyn[j].d < op.d:
			_draw_dyn(ci, dyn[j])
			j += 1
		ci.draw_texture(op.tex, op.pos)
	while j < dyn.size():
		_draw_dyn(ci, dyn[j])
		j += 1

static func _draw_dyn(ci: CanvasItem, it: Dictionary) -> void:
	if it.has("call"):
		it.call.call(ci)
	elif it.has("rect"):
		ci.draw_rect(it.rect, it.color)
	else:
		ci.draw_texture(it.tex, it.pos, it.get("mod", Color.WHITE))

## Rótulos dos locais em "pílulas" arredondadas.
static func draw_labels(ci: CanvasItem, city: Dictionary, layout: Dictionary, owned: bool, font: Font) -> void:
	for l in city.locations:
		var key := Vector2i(int(l.x), int(l.y))
		var c := tile_center(key.x, key.y)
		var top := building_top_offset(layout.cells[key])
		var is_station: bool = l.kind == "delegacia"
		var text: String = "DELEGACIA" if is_station else l.name
		var size := 22 if is_station else 18
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var h := 34.0 if is_station else 30.0
		var r := Rect2(c.x - tw / 2.0 - 14, c.y - top - h - 8, tw + 28, h)
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(int(h / 2))
		sb.bg_color = (Color("#1f5fd1") if owned else Color("#5b6475")) if is_station else Color(0.08, 0.1, 0.16, 0.78)
		sb.border_color = Color(1, 1, 1, 0.9) if is_station else Color(1, 1, 1, 0.25)
		sb.set_border_width_all(2)
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 4
		sb.shadow_offset = Vector2(0, 3)
		sb.draw(ci.get_canvas_item(), r)
		ci.draw_string(font, Vector2(r.position.x + 14, r.position.y + h * 0.5 + size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)
