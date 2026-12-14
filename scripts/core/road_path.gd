class_name RoadPath
extends RefCounted
## Rotas pelas ruas da cidade (grade onde x ou y é múltiplo de 4).

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

static func nearest_road(t: Vector2i, size: int) -> Vector2i:
	if CityLayout.is_road(t.x, t.y):
		return t
	var best := t
	var best_d := 1 << 30
	for y in range(maxi(0, t.y - 4), mini(size, t.y + 5)):
		for x in range(maxi(0, t.x - 4), mini(size, t.x + 5)):
			if CityLayout.is_road(x, y):
				var d := absi(x - t.x) + absi(y - t.y)
				if d < best_d:
					best_d = d
					best = Vector2i(x, y)
	return best

## Caminho mais curto (BFS) entre as ruas mais próximas de dois tiles.
static func route(from: Vector2i, to: Vector2i, size: int) -> Array[Vector2i]:
	var a := nearest_road(from, size)
	var b := nearest_road(to, size)
	var prev := {a: a}
	var queue: Array[Vector2i] = [a]
	var i := 0
	while i < queue.size():
		var c := queue[i]
		i += 1
		if c == b:
			break
		for d in DIRS:
			var n := c + d
			if n.x < 0 or n.y < 0 or n.x >= size or n.y >= size or prev.has(n):
				continue
			if not CityLayout.is_road(n.x, n.y):
				continue
			prev[n] = c
			queue.append(n)
	var path: Array[Vector2i] = []
	if not prev.has(b):
		path.append(a)
		return path
	var c := b
	while c != a:
		path.append(c)
		c = prev[c]
	path.append(a)
	path.reverse()
	return path

## Nome da direção do sprite (Car Kit) para um passo na grade.
static func dir_name(step: Vector2i) -> String:
	if step.x > 0: return "SE"
	if step.x < 0: return "NW"
	if step.y > 0: return "SW"
	return "NE"

## Posição e direção a uma fração t (0..1) do caminho.
static func sample(path: Array[Vector2i], t: float) -> Dictionary:
	if path.size() == 1:
		return {"pos": MapPainter.tile_center(path[0].x, path[0].y), "dir": "SE"}
	var f := clampf(t, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(f), path.size() - 2)
	var k := f - i
	var a := MapPainter.tile_center(path[i].x, path[i].y)
	var b := MapPainter.tile_center(path[i + 1].x, path[i + 1].y)
	return {"pos": a.lerp(b, k), "dir": dir_name(path[i + 1] - path[i])}
