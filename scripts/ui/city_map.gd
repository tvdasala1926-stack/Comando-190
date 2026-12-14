class_name CityMap
extends Node2D
## Mapa da cidade: chão desenhado, balões, viaturas indo e voltando e câmera de toque.

signal balloon_tapped(uid: int)

const BalloonScene := preload("res://scenes/balloon.tscn")
const TAP_SLOP := 24.0

@onready var ground: Node2D = $Ground
@onready var balloons_root: Node2D = $Balloons
@onready var cam: Camera2D = $Camera2D

var city: Dictionary = {}
var layout: Dictionary = {}
var _ops: Array = []
var _font: Font = preload("res://assets/fonts/Fredoka.ttf")
var _balloons := {}            # uid -> Balloon
var _traffic: Array = []       # carros civis
var _night: Node2D
var _lamps: Array = []         # posições dos postes (brilham à noite)
var _routes := {}              # uid -> rota da viatura
var _touches := {}             # index -> posição
var _press_pos := Vector2.ZERO
var _moved := false
var _pinch_dist := 0.0
var _tween: Tween
var fx: MapFx
var _station_sig := ""
var _base_floors := -1
var _pos_by_uid := {}       # uid -> posição do balão (para efeitos ao terminar)

func _ready() -> void:
	ground.draw.connect(_draw_ground)
	_night = Node2D.new()
	add_child(_night)
	move_child(_night, ground.get_index() + 1)
	_night.draw.connect(_draw_night)
	fx = MapFx.new()
	fx.map = self
	add_child(fx)

func show_city(city_id: int) -> void:
	city = Game.data.city(city_id)
	layout = CityLayout.build(city)
	_station_sig = ""
	_grow_station()
	_ops = MapPainter.draw_ops(layout)
	_build_traffic()
	_lamps.clear()
	var cat := AssetCatalog.load_default()
	for key in layout.cells:
		var prop: String = layout.cells[key].prop
		if prop == cat.props.get("lamp_a", "-") or prop == cat.props.get("lamp_b", "-"):
			_lamps.append(MapPainter.tile_center(key.x, key.y) - Vector2(0, 40))
	for b in _balloons.values():
		b.queue_free()
	_balloons.clear()
	_pos_by_uid.clear()
	ground.queue_redraw()
	var st := _station_loc()
	cam.position = MapPainter.tile_center(int(st.x), int(st.y)) if not st.is_empty() else Vector2.ZERO
	_clamp_cam()
	_sync_balloons()

func focus_occurrence(uid: int) -> void:
	var b: Balloon = _balloons.get(uid)
	if b == null:
		_sync_balloons()
		b = _balloons.get(uid)
	if b == null:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(cam, "position", b.position - Vector2(0, 60), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _process(_d: float) -> void:
	if city.is_empty():
		return
	if _grow_station():
		_ops = MapPainter.draw_ops(layout)
	_sync_balloons()
	ground.queue_redraw()
	_night.queue_redraw()

func _sync_balloons() -> void:
	var seen := {}
	for o in Game.state.active:
		if o.city_id != city.id:
			continue
		seen[o.uid] = true
		var b: Balloon = _balloons.get(o.uid)
		if b == null:
			b = BalloonScene.instantiate()
			balloons_root.add_child(b)
			var loc: Dictionary = o.location
			var key := Vector2i(int(loc.x), int(loc.y))
			var h := MapPainter.building_top_offset(layout.cells[key])
			b.position = MapPainter.tile_center(key.x, key.y) - Vector2(0, h + 52)
			b.setup(o, Game.data.occurrence(o.occ_id))
			_pos_by_uid[o.uid] = b.position
			_balloons[o.uid] = b
		else:
			b.sync(o)
	for uid in _balloons.keys():
		if not seen.has(uid):
			_balloons[uid].queue_free()
			_balloons.erase(uid)

## Delegacia cresce com o alojamento (mais andares). Retorna true se mudou.
func _grow_station() -> bool:
	var loc := _station_loc()
	var st: Station = Game.state.stations.get(city.id)
	if loc.is_empty():
		return false
	var key := Vector2i(int(loc.x), int(loc.y))
	var b: Dictionary = layout.cells[key].building
	if b.is_empty():
		return false
	var lvl := int(st.upgrades.get("alojamento", 0)) if st != null else 0
	var sig := "%d" % lvl
	if sig == _station_sig:
		return false
	_station_sig = sig
	if not b.has("base_floors"):
		b["base_floors"] = b.floors.duplicate()
	var floors: Array = b.base_floors.duplicate()
	var ftex: String = floors[0] if not floors.is_empty() else AssetCatalog.load_default().building_floors[0]
	for i in lvl / 2:
		floors.append(ftex)
	b.floors = floors
	_reposition_balloons()
	return true

func _reposition_balloons() -> void:
	for uid in _balloons:
		var o := Game.state.find_active(uid)
		if o.is_empty():
			continue
		var key := Vector2i(int(o.location.x), int(o.location.y))
		_balloons[uid].position = MapPainter.tile_center(key.x, key.y) - Vector2(0, MapPainter.building_top_offset(layout.cells[key]) + 52)

## Itens da delegacia conforme as melhorias: bandeira, antena da central, heliponto no teto,
## viaturas estacionadas na rua da frente e casinha do canil.
func _station_items(out: Array) -> void:
	var loc := _station_loc()
	var st: Station = Game.state.stations.get(city.id)
	if loc.is_empty() or st == null:
		return
	var key := Vector2i(int(loc.x), int(loc.y))
	var cell: Dictionary = layout.cells[key]
	var c := MapPainter.tile_center(key.x, key.y)
	var top := c - Vector2(0, MapPainter.building_top_offset(cell) - 22)
	var d := key.x + key.y + 0.5
	var up: Dictionary = st.upgrades
	var t := Game.now()
	if int(up.get("heliponto", 0)) > 0:
		out.append({"d": d, "call": func(ci: CanvasItem):
			_ellipse(ci, top, Vector2(40, 20), Color("#3d4450"))
			_ellipse_line(ci, top, Vector2(34, 17), Color("#ffd447"), 3.0)
			ci.draw_string(_font, top + Vector2(-9, 9), "H", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)})
	if int(up.get("central", 0)) > 0:
		var on := int(t * 2) % 2 == 0
		out.append({"d": d, "call": func(ci: CanvasItem):
			var b := top + Vector2(38, -4)
			ci.draw_line(b, b + Vector2(0, -56), Color("#c8ccd2"), 4.0)
			ci.draw_line(b + Vector2(-10, -20), b + Vector2(10, -20), Color("#c8ccd2"), 3.0)
			ci.draw_line(b + Vector2(-7, -36), b + Vector2(7, -36), Color("#c8ccd2"), 3.0)
			ci.draw_circle(b + Vector2(0, -58), 5.0, Color.RED if on else Color(0.4, 0, 0))
			if on:
				ci.draw_circle(b + Vector2(0, -58), 12.0, Color(1, 0, 0, 0.25))})
	# Bandeira azul da polícia.
	var wave := sin(t * 4.0) * 4.0
	out.append({"d": d, "call": func(ci: CanvasItem):
		var b := top + Vector2(-40, -2)
		ci.draw_line(b, b + Vector2(0, -50), Color("#e8e8e8"), 3.0)
		ci.draw_colored_polygon(PackedVector2Array([b + Vector2(1, -50), b + Vector2(30, -46 + wave), b + Vector2(30, -32 + wave), b + Vector2(1, -36)]), Color("#2f5fb3"))
		ci.draw_circle(b + Vector2(15, -41 + wave * 0.5), 4.0, Color("#ffd447"))})
	# Viaturas estacionadas e canil em tiles vizinhos.
	var cat := AssetCatalog.load_default()
	var parked := mini(3, st.count_kind("vehicle", Game.data))
	var dog := int(up.get("canil", 0)) > 0
	for nb in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		var k: Vector2i = key + nb
		if not layout.cells.has(k):
			continue
		var nc: Dictionary = layout.cells[k]
		var is_road := k.x % 4 == 0 or k.y % 4 == 0
		var tc := MapPainter.tile_center(k.x, k.y)
		if is_road and parked > 0:
			var dir := "SE" if nb.y != 0 else "SW"
			var tex: Texture2D = cat.texture(cat.police(dir))
			if tex != null:
				for i in parked:
					var off := (Vector2(-34, 17) if nb.y != 0 else Vector2(34, 17)) * (i - (parked - 1) / 2.0) * 0.9
					var pos := tc + off - Vector2(tex.get_width() / 2.0, tex.get_height() * 0.7)
					out.append({"tex": tex, "pos": pos, "d": k.x + k.y + 0.2, "mod": Game.state.cosmetics.paint_color()})
			parked = 0
		elif not is_road and nc.building.is_empty() and dog:
			out.append({"d": k.x + k.y + 0.3, "call": func(ci: CanvasItem): _dog_house(ci, tc)})
			dog = false

func _dog_house(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -4), c + Vector2(0, 6), c + Vector2(0, -20), c + Vector2(-20, -30)]), Color("#a0522d"))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, 6), c + Vector2(20, -4), c + Vector2(20, -30), c + Vector2(0, -20)]), Color("#8a4425"))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-24, -28), c + Vector2(-2, -46), c + Vector2(24, -28), c + Vector2(0, -16)]), Color("#c0392b"))
	ci.draw_circle(c + Vector2(-10, -12), 6.0, Color("#2b1d14"))
	ci.draw_circle(c + Vector2(14, 4), 6.0, Color("#c08a4a"))
	ci.draw_circle(c + Vector2(20, 0), 4.0, Color("#c08a4a"))

static func _ellipse(ci: CanvasItem, c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	ci.draw_colored_polygon(pts, col)

static func _ellipse_line(ci: CanvasItem, c: Vector2, r: Vector2, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	ci.draw_polyline(pts, col, w, true)

## Moedas e texto subindo no local quando a ocorrência termina.
func show_result(ev: Dictionary) -> void:
	if city.is_empty() or ev.get("city_id", -1) != city.id or not _pos_by_uid.has(ev.uid):
		return
	var p: Vector2 = _pos_by_uid[ev.uid] + Vector2(0, -40)
	_pos_by_uid.erase(ev.uid)
	fx.burst(p, ev.type == "success", int(ev.get("money", 0)), int(ev.get("xp", 0)))

func _station_loc() -> Dictionary:
	for l in city.get("locations", []):
		if l.kind == "delegacia":
			return l
	return {}

func _draw_ground() -> void:
	if city.is_empty():
		return
	MapPainter.draw_city(ground, _ops, _vehicles())
	MapPainter.draw_labels(ground, city, layout, Game.state.stations.has(city.id), _font)

## Noite: escurece o mapa e acende os postes.
func _draw_night() -> void:
	if city.is_empty():
		return
	if Game.state.is_raining(Game.now()):
		_draw_rain()
	var d := DayCycle.darkness(Game.now())
	if d <= 0.01:
		return
	var b := MapPainter.bounds(city).grow(2000)
	_night.draw_rect(b, Color(0.04, 0.06, 0.22, 0.5 * d))
	for p in _lamps:
		_night.draw_circle(p, 46, Color(1, 0.85, 0.4, 0.10 * d))
		_night.draw_circle(p, 26, Color(1, 0.9, 0.5, 0.18 * d))
		_night.draw_circle(p, 8, Color(1, 0.95, 0.7, 0.8 * d))

## Chuva: céu acinzentado e gotas caindo em volta da câmera.
func _draw_rain() -> void:
	var vs := get_viewport_rect().size / cam.zoom
	var tl := cam.position - vs / 2.0
	_night.draw_rect(Rect2(tl - Vector2(50, 50), vs + Vector2(100, 100)), Color(0.25, 0.3, 0.4, 0.25))
	var t := Game.now()
	for i in 140:
		var sx := fposmod(i * 97.3 + t * 60.0, vs.x)
		var sy := fposmod(i * 53.1 + t * 900.0, vs.y + 40.0) - 20.0
		var p := tl + Vector2(sx, sy)
		_night.draw_line(p, p + Vector2(-6, 22), Color(0.8, 0.88, 1.0, 0.45), 2.0)

## Sprites móveis da cena: viaturas em missão e trânsito.
func _vehicles() -> Array:
	var out: Array = []
	var cat := AssetCatalog.load_default()
	var now := Game.now()
	var n: int = layout.size
	# Trânsito: cada carro vai e volta numa rota fixa.
	for car in _traffic:
		var period: float = car.period
		var t := fmod(now + car.phase, period * 2.0) / period
		if t > 1.0:
			t = 2.0 - t
		var sp := RoadPath.sample(car.path, t)
		var dir: String = sp.dir
		if fmod(now + car.phase, period * 2.0) > period:
			dir = _reverse(dir)
		_add_car(out, cat.texture(cat.civil[car.model].get(dir, "")), sp, car.lane, car.path, t, dir)
	# Viaturas: 1/3 ida, 1/3 no local (giroflex), 1/3 volta.
	_station_items(out)
	var st := _station_loc()
	fx.sirens.clear()
	if st.is_empty():
		return out
	for o in Game.state.active:
		if o.city_id != city.id or not o.dispatched:
			continue
		var b: Balloon = _balloons.get(o.uid)
		if b == null:
			continue
		if not _routes.has(o.uid):
			_routes[o.uid] = RoadPath.route(Vector2i(int(st.x), int(st.y)), Vector2i(int(o.location.x), int(o.location.y)), n)
		var path: Array[Vector2i] = _routes[o.uid]
		var total := maxf(0.1, o.ends_at - b.started_at)
		var leg := clampf((now - b.started_at) / total, 0.0, 1.0) * 3.0
		var t := clampf(leg, 0.0, 1.0) if leg < 2.0 else 1.0 - clampf(leg - 2.0, 0.0, 1.0)
		var sp := RoadPath.sample(path, t)
		var dir: String = sp.dir if leg < 2.0 else _reverse(sp.dir)
		var p := _add_car(out, cat.texture(cat.police(dir)), sp, 1.0, path, t, dir)
		out[-1]["mod"] = Game.state.cosmetics.paint_color()
		var on := int(now * 6) % 2 == 0
		fx.sirens.append(p.pos)
		out.append({"rect": Rect2(p.pos + Vector2(-9, -30), Vector2(8, 6)), "color": Color.RED if on else Color.BLUE, "d": p.d})
		out.append({"rect": Rect2(p.pos + Vector2(1, -30), Vector2(8, 6)), "color": Color.BLUE if on else Color.RED, "d": p.d})
	for uid in _routes.keys():
		if not _balloons.has(uid):
			_routes.erase(uid)
	return out

func _add_car(out: Array, tex: Texture2D, sp: Dictionary, lane: float, path: Array[Vector2i], t: float, dir: String) -> Dictionary:
	if tex == null:
		return {"pos": sp.pos, "d": 0}
	# Mão de direção: desloca para a direita de quem anda.
	var side := {"SE": Vector2(-14, 7), "NW": Vector2(14, -7), "SW": Vector2(-14, -7), "NE": Vector2(14, 7)}
	var pos: Vector2 = sp.pos + side.get(dir, Vector2.ZERO) * lane
	var f := clampf(t, 0.0, 1.0) * (path.size() - 1)
	var tile: Vector2i = path[mini(int(ceil(f)), path.size() - 1)]
	var it := {"tex": tex, "pos": pos - Vector2(tex.get_width() / 2.0, tex.get_height() * 0.7), "d": tile.x + tile.y}
	out.append(it)
	return {"pos": pos, "d": it.d}

static func _reverse(dir: String) -> String:
	return {"SE": "NW", "NW": "SE", "SW": "NE", "NE": "SW"}.get(dir, dir)

func _build_traffic() -> void:
	_traffic.clear()
	_routes.clear()
	var n: int = layout.size
	var models := AssetCatalog.load_default().civil.keys()
	models.erase("ambulance")
	var count := 3 + int(city.id) * 2
	var rng := RandomNumberGenerator.new()
	rng.seed = int(city.id) * 7919
	for i in count:
		var a := Vector2i(rng.randi_range(0, n - 1), rng.randi_range(0, n - 1))
		var b := Vector2i(rng.randi_range(0, n - 1), rng.randi_range(0, n - 1))
		var path := RoadPath.route(a, b, n)
		if path.size() < 4:
			continue
		_traffic.append({"path": path, "model": models[rng.randi() % models.size()],
			"period": path.size() / rng.randf_range(1.2, 2.0), "phase": rng.randf() * 60.0, "lane": 1.0})

# ---------- Toque: arrastar, pinça, tocar no balão ----------

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
			if _touches.size() == 1:
				_press_pos = e.position
				_moved = false
			elif _touches.size() == 2:
				_pinch_dist = _touches.values()[0].distance_to(_touches.values()[1])
		else:
			_touches.erase(e.index)
			if _touches.is_empty() and not _moved:
				_tap(e.position)
	elif e is InputEventScreenDrag:
		_touches[e.index] = e.position
		if _touches.size() == 1:
			if e.position.distance_to(_press_pos) > TAP_SLOP:
				_moved = true
			if _moved:
				cam.position -= e.relative / cam.zoom.x
				_clamp_cam()
		elif _touches.size() == 2:
			_moved = true
			var d: float = _touches.values()[0].distance_to(_touches.values()[1])
			if _pinch_dist > 0.0:
				var z := clampf(cam.zoom.x * d / _pinch_dist, 0.6, 1.5)
				cam.zoom = Vector2(z, z)
			_pinch_dist = d
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam.zoom = Vector2.ONE * clampf(cam.zoom.x * 1.1, 0.6, 1.5)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam.zoom = Vector2.ONE * clampf(cam.zoom.x / 1.1, 0.6, 1.5)

func _tap(screen_pos: Vector2) -> void:
	var world := get_canvas_transform().affine_inverse() * screen_pos
	# Balão mais na frente (desenhado por último) ganha.
	var kids := balloons_root.get_children()
	kids.reverse()
	for b in kids:
		if b.hit(world):
			balloon_tapped.emit(b.uid)
			get_viewport().set_input_as_handled()
			return

func _clamp_cam() -> void:
	if city.is_empty():
		return
	var r := MapPainter.bounds(city)
	cam.position = cam.position.clamp(r.position, r.end)
