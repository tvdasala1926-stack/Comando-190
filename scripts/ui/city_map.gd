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
var _touches := {}             # index -> posição
var _press_pos := Vector2.ZERO
var _moved := false
var _pinch_dist := 0.0
var _tween: Tween

func _ready() -> void:
	ground.draw.connect(_draw_ground)

func show_city(city_id: int) -> void:
	city = Game.data.city(city_id)
	layout = CityLayout.build(city)
	_ops = MapPainter.draw_ops(layout)
	for b in _balloons.values():
		b.queue_free()
	_balloons.clear()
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
	_sync_balloons()
	queue_redraw()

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
			_balloons[o.uid] = b
		else:
			b.sync(o)
	for uid in _balloons.keys():
		if not seen.has(uid):
			_balloons[uid].queue_free()
			_balloons.erase(uid)

func _station_loc() -> Dictionary:
	for l in city.get("locations", []):
		if l.kind == "delegacia":
			return l
	return {}

func _draw_ground() -> void:
	if city.is_empty():
		return
	MapPainter.draw_city(ground, layout, _ops)
	MapPainter.draw_labels(ground, city, layout, Game.state.stations.has(city.id), _font)

## Viaturas animadas indo até a ocorrência e voltando.
func _draw() -> void:
	var st := _station_loc()
	if st.is_empty():
		return
	var home := MapPainter.tile_center(int(st.x), int(st.y))
	var now := Game.now()
	for o in Game.state.active:
		if o.city_id != city.id or not o.dispatched:
			continue
		var b: Balloon = _balloons.get(o.uid)
		if b == null:
			continue
		var target := MapPainter.tile_center(int(o.location.x), int(o.location.y))
		var total := maxf(0.1, o.ends_at - b.started_at)
		var t := clampf((now - b.started_at) / total, 0.0, 1.0)
		var leg := t * 3.0       # 1/3 ida, 1/3 no local, 1/3 volta
		var p := home.lerp(target, clampf(leg, 0, 1)) if leg < 2.0 else target.lerp(home, clampf(leg - 2.0, 0, 1))
		_draw_car(p, int(now * 4) % 2 == 0)

func _draw_car(p: Vector2, flash: bool) -> void:
	draw_rect(Rect2(p - Vector2(18, 10), Vector2(36, 18)), Color("#f4f4f4"))
	draw_rect(Rect2(p - Vector2(18, 10), Vector2(36, 6)), Color("#1c2f5a"))
	draw_rect(Rect2(p - Vector2(8, 16), Vector2(8, 6)), Color.RED if flash else Color.BLUE)
	draw_rect(Rect2(p - Vector2(0, 16), Vector2(8, 6)), Color.BLUE if flash else Color.RED)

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
