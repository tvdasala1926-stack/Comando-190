class_name ChaseGame
extends Control
## Minijogo da perseguição: arraste para desviar dos carros e alcançar o fugitivo.

const TIME := 20.0
const START_GAP := 100.0
const CLOSE_PER_SEC := 7.5      # quanto encurta por segundo sem bater
const CRASH_GAP := 14.0
const LANES := 3

var uid := 0
var _t := 0.0
var _gap := START_GAP
var _x := 0.5                   # posição da viatura (0..1 na pista)
var _target_x := 0.5
var _cars: Array = []           # {lane_x, y, tex}
var _spawn := 0.0
var _scroll := 0.0
var _done := false
var _hit_flash := 0.0
var _msg := ""
var _police: Texture2D
var _suspect: Texture2D
var _civil: Array = []

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var cat := AssetCatalog.load_default()
	_police = cat.texture(cat.police("N"))
	for m in cat.civil:
		if m != "ambulance":
			_civil.append(cat.texture(cat.civil[m].get("N", "")))
	_suspect = cat.texture(cat.civil.get("hatchbackSports", {}).get("N", ""))

func start(p_uid: int) -> void:
	uid = p_uid
	_t = 0.0
	_gap = START_GAP
	_x = 0.5
	_target_x = 0.5
	_cars.clear()
	_spawn = 0.0
	_done = false
	_msg = "Arraste o dedo para desviar!"
	visible = true
	UiKit.play("siren")

func _gui_input(e: InputEvent) -> void:
	if _done:
		return
	if e is InputEventScreenDrag or e is InputEventScreenTouch or e is InputEventMouseMotion:
		var road := _road()
		_target_x = clampf((e.position.x - road.position.x) / road.size.x, 0.1, 0.9)

func _road() -> Rect2:
	var w := size.x * 0.78
	return Rect2((size.x - w) / 2.0, 0, w, size.y)

func _process(delta: float) -> void:
	if not visible:
		return
	queue_redraw()
	if _done:
		return
	_t += delta
	_scroll = fmod(_scroll + delta * 900.0, 120.0)
	_x = lerpf(_x, _target_x, minf(1.0, delta * 12.0))
	_hit_flash = maxf(0.0, _hit_flash - delta)
	_gap -= CLOSE_PER_SEC * delta
	_spawn -= delta
	if _spawn <= 0.0:
		_spawn = randf_range(0.45, 0.9) * maxf(0.55, 1.0 - _t / 30.0)
		var lane := randi() % LANES
		_cars.append({"x": (lane + 0.5) / LANES, "y": -0.1, "tex": _civil[randi() % _civil.size()] if not _civil.is_empty() else null, "hit": false})
	var py := 0.82
	for c in _cars:
		c.y += delta * 0.75
		if not c.hit and absf(c.y - py) < 0.06 and absf(c.x - _x) < 0.75 / LANES:
			c.hit = true
			_gap += CRASH_GAP
			_hit_flash = 0.4
			_msg = "Bateu! O fugitivo abriu distância."
			UiKit.play("punch2")
			UiKit.play("horn")
	_cars = _cars.filter(func(c): return c.y < 1.2)
	if _gap <= 0.0:
		_finish(true)
	elif _t >= TIME:
		_finish(false)

func _finish(won: bool) -> void:
	_done = true
	Game.state.resolve_chase(uid, won)
	_msg = "PEGAMOS O FUGITIVO! +50% de prêmio" if won else "Ele fugiu... a equipe segue tentando."
	UiKit.play("success" if won else "failure")
	Game.act("")
	await get_tree().create_timer(1.6).timeout
	visible = false

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#4e8a3a"))
	var road := _road()
	draw_rect(road, Color("#3b3e45"))
	draw_rect(Rect2(road.position.x - 10, 0, 10, size.y), Color("#d8d8d8"))
	draw_rect(Rect2(road.end.x, 0, 10, size.y), Color("#d8d8d8"))
	for i in range(1, LANES):
		var x := road.position.x + road.size.x * i / LANES
		var y := -120.0 + _scroll
		while y < size.y:
			draw_rect(Rect2(x - 4, y, 8, 60), Color(1, 1, 1, 0.7))
			y += 120.0
	# fugitivo lá na frente: quanto menor a distância, mais perto
	var sy := lerpf(0.62, 0.2, clampf(_gap / START_GAP, 0.0, 1.0)) * size.y
	_draw_car(_suspect, Vector2(road.position.x + road.size.x * 0.5 + sin(_t * 2.0) * road.size.x * 0.25, sy), Color(1, 0.6, 0.6))
	for c in _cars:
		_draw_car(c.tex, Vector2(road.position.x + road.size.x * c.x, c.y * size.y), Color.WHITE)
	var pm := Color(1, 0.5, 0.5) if _hit_flash > 0.0 else Game.state.cosmetics.paint_color()
	_draw_car(_police, Vector2(road.position.x + road.size.x * _x, 0.82 * size.y), pm)
	# HUD
	var font: Font = UiKit.FONT
	var hud := StyleBoxFlat.new()
	hud.bg_color = Color(0, 0, 0, 0.55)
	hud.set_corner_radius_all(24)
	draw_style_box(hud, Rect2(20, 20, size.x - 40, 130))
	draw_string(font, Vector2(44, 66), "PERSEGUIÇÃO  %ds" % int(ceil(maxf(0.0, TIME - _t))), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UiKit.ACCENT)
	var bw := size.x - 88
	draw_rect(Rect2(44, 86, bw, 22), Color(1, 1, 1, 0.2))
	draw_rect(Rect2(44, 86, bw * (1.0 - clampf(_gap / (START_GAP + 40.0), 0.0, 1.0)), 22), UiKit.OK)
	draw_string(font, Vector2(44, 140), _msg, HORIZONTAL_ALIGNMENT_LEFT, size.x - 88, 22, Color.WHITE)

func _draw_car(tex: Texture2D, center: Vector2, mod: Color) -> void:
	if tex == null:
		draw_rect(Rect2(center - Vector2(30, 50), Vector2(60, 100)), Color.WHITE)
		return
	var s := 1.9
	var sz := tex.get_size() * s
	draw_texture_rect(tex, Rect2(center - sz / 2.0, sz), false, mod)
