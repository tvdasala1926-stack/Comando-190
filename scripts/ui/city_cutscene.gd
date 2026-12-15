class_name CityCutscene
extends Control
## Cutscene de chegada numa cidade nova (só na 1ª vez) e transição rápida nas outras.
## Desenhada por código: céu, silhueta da cidade (muda por cidade), comboio de viaturas
## com giroflex, faixas de cinema e o nome da cidade. Tocar pula.

signal finished

const FULL_TIME := 4.6
const QUICK_TIME := 0.7

var _t := 0.0
var _full := false
var _city := {}
var _mid: Callable
var _mid_done := false
var _back: Array = []
var _front: Array = []
var _font: Font

# Visual por cidade: céu (topo, base), cor dos prédios, altura, extras.
const LOOK := {
	1: {"sky": ["#f6a25a", "#ffe1a0"], "b": "#6b4a3a", "h": [0.05, 0.10], "extra": "vila"},
	2: {"sky": ["#5aa8e6", "#cfeeff"], "b": "#4a5a7a", "h": [0.06, 0.14], "extra": "igreja"},
	3: {"sky": ["#4a8fd6", "#bfe6ff"], "b": "#3c4c6c", "h": [0.08, 0.20], "extra": ""},
	4: {"sky": ["#3a6fc0", "#a8d8ff"], "b": "#34425e", "h": [0.12, 0.28], "extra": ""},
	5: {"sky": ["#1c2a5a", "#e07a5a"], "b": "#20263e", "h": [0.18, 0.42], "extra": "torre"},
	6: {"sky": ["#2f9fd6", "#bff3ff"], "b": "#2e5a6e", "h": [0.10, 0.30], "extra": "porto"},
	7: {"sky": ["#c26a3a", "#ffd59a"], "b": "#5a4030", "h": [0.06, 0.16], "extra": "serra"},
	8: {"sky": ["#16204a", "#f0a04a"], "b": "#1a2036", "h": [0.16, 0.40], "extra": "cupula"},
}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_font = UiKit.theme().default_font

## full = cutscene completa; mid = chamado quando a tela está coberta (troca o mapa).
func play(city_id: int, full: bool, mid: Callable = Callable()) -> void:
	_city = Game.data.city(city_id)
	_full = full
	_mid = mid
	_mid_done = false
	_t = 0.0
	modulate.a = 1.0
	visible = true
	_make_skyline(city_id)
	if full:
		_run_mid()
		UiKit.play("siren")

func _run_mid() -> void:
	if not _mid_done:
		_mid_done = true
		if _mid.is_valid():
			_mid.call()

func _gui_input(e: InputEvent) -> void:
	if _full and e is InputEventMouseButton and e.pressed and _t > 0.4:
		_t = maxf(_t, FULL_TIME - 0.4)
		accept_event()

func _make_skyline(cid: int) -> void:
	var look: Dictionary = LOOK.get(cid, LOOK[3])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1900 + cid
	_back.clear()
	_front.clear()
	for list in [_back, _front]:
		var x := -0.05
		var hmul := 0.75 if list == _back else 1.0
		while x < 1.05:
			var w := rng.randf_range(0.07, 0.14) if cid >= 3 else rng.randf_range(0.10, 0.16)
			list.append({"x": x, "w": w, "h": rng.randf_range(look.h[0], look.h[1]) * hmul * (1.25 if list == _back else 1.0), "seed": rng.randi(), "roof": rng.randf() < 0.5 and cid <= 2})
			x += w * (0.95 if list == _back else 1.05)

func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	if _full:
		if _t >= FULL_TIME:
			_end()
		elif _t > FULL_TIME - 0.45:
			modulate.a = clampf((FULL_TIME - _t) / 0.45, 0.0, 1.0)
	else:
		var half := QUICK_TIME * 0.45
		if _t >= half:
			_run_mid()
		if _t >= QUICK_TIME:
			_end()
	queue_redraw()

func _end() -> void:
	_run_mid()
	visible = false
	finished.emit()

func _draw() -> void:
	var s := size
	if not _full:
		_draw_quick(s)
		return
	var cid: int = int(_city.get("id", 1))
	var look: Dictionary = LOOK.get(cid, LOOK[3])
	var top := Color(look.sky[0])
	var bot := Color(look.sky[1])
	for i in 32:
		var f := i / 32.0
		draw_rect(Rect2(0, s.y * f, s.x, s.y / 32.0 + 1), top.lerp(bot, f))
	# sol
	draw_circle(Vector2(s.x * 0.78, s.y * 0.30), 70, Color(1, 0.95, 0.75, 0.55))
	draw_circle(Vector2(s.x * 0.78, s.y * 0.30), 48, Color("#fff6d8"))
	var ground := s.y * 0.70
	if look.extra in ["serra", "porto"]:
		_draw_extra(look.extra, s, ground, Color(look.b))
	# a cidade aparece de longe (zoom suave)
	var zoom := 0.92 + 0.08 * ease(clampf(_t / 3.0, 0, 1), 0.5)
	draw_set_transform(Vector2(s.x / 2, ground) * (1 - zoom), 0, Vector2.ONE * zoom)
	_skyline(_back, s, ground, Color(look.b).lightened(0.25), Color(1, 0.95, 0.7, 0.35))
	if look.extra in ["cupula", "torre"]:
		_draw_extra(look.extra, s, ground, Color(look.b).lightened(0.1))
	_skyline(_front, s, ground + 6, Color(look.b), Color(1, 0.9, 0.55, 0.55))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# chão e estrada
	var grass := Color("#7a9a4a") if cid != 6 else Color("#e8d6a0")
	if cid == 1 or cid == 7:
		grass = Color("#b08a5a")
	draw_rect(Rect2(0, ground, s.x, s.y - ground), grass)
	var road_y := s.y * 0.76
	draw_rect(Rect2(0, road_y, s.x, s.y * 0.12), Color("#3a3d4a") if cid != 1 else Color("#8a6a48"))
	draw_rect(Rect2(0, road_y, s.x, 6), Color(1, 1, 1, 0.35))
	draw_rect(Rect2(0, road_y + s.y * 0.12 - 6, s.x, 6), Color(1, 1, 1, 0.35))
	var dash := -fposmod(_t * 400.0, 90.0)
	while dash < s.x:
		draw_rect(Rect2(dash, road_y + s.y * 0.06 - 3, 50, 6), Color("#ffd447", 0.8))
		dash += 90.0
	# comboio: entra da esquerda e cruza a tela
	var lead := -200.0 + _t * (s.x + 500) / 3.6
	for k in 3:
		_car(Vector2(lead - k * 190.0, road_y + s.y * 0.085), k)
	_letterbox_and_title(s)

func _draw_extra(kind: String, s: Vector2, ground: float, col: Color) -> void:
	match kind:
		"serra":
			draw_colored_polygon(PackedVector2Array([Vector2(0, ground), Vector2(s.x * 0.25, ground - s.y * 0.22), Vector2(s.x * 0.5, ground)]), col.lightened(0.35))
			draw_colored_polygon(PackedVector2Array([Vector2(s.x * 0.35, ground), Vector2(s.x * 0.7, ground - s.y * 0.28), Vector2(s.x * 1.05, ground)]), col.lightened(0.25))
		"porto":
			draw_rect(Rect2(0, ground - 30, s.x, 34), Color("#3a8fc0"))
			for cx in [0.15, 0.6]:
				var p := Vector2(s.x * cx, ground - 30)
				draw_line(p, p + Vector2(0, -s.y * 0.2), Color("#d6452a"), 8)
				draw_line(p + Vector2(0, -s.y * 0.2), p + Vector2(s.x * 0.16, -s.y * 0.2), Color("#d6452a"), 8)
		"cupula":
			var c := Vector2(s.x * 0.5, ground - s.y * 0.44)
			draw_rect(Rect2(c.x - s.x * 0.11, c.y, s.x * 0.22, ground - c.y), col.lightened(0.15))
			draw_circle(c, s.x * 0.11, col.lightened(0.25))
			draw_line(c + Vector2(0, -s.x * 0.11), c + Vector2(0, -s.x * 0.11 - 50), col.lightened(0.25), 6)
			draw_rect(Rect2(c.x - 2, c.y - s.x * 0.11 - 50, 34, 20), Color("#2f9e44"))
			draw_rect(Rect2(c.x + 10, c.y - s.x * 0.11 - 44, 10, 8), Color("#ffd447"))
		"torre":
			var b := Vector2(s.x * 0.62, ground)
			draw_colored_polygon(PackedVector2Array([b + Vector2(-30, 0), b + Vector2(0, -s.y * 0.5), b + Vector2(30, 0)]), col.lightened(0.15))
			draw_circle(b + Vector2(0, -s.y * 0.5), 6, Color.RED)

func _skyline(list: Array, s: Vector2, ground: float, col: Color, win: Color) -> void:
	for b in list:
		var r := Rect2(b.x * s.x, ground - b.h * s.y, b.w * s.x, b.h * s.y + 2)
		draw_rect(r, col)
		if b.roof:
			draw_colored_polygon(PackedVector2Array([r.position + Vector2(-6, 0), r.position + Vector2(r.size.x / 2, -r.size.x * 0.4), r.position + Vector2(r.size.x + 6, 0)]), Color("#a8452a"))
		var rng := RandomNumberGenerator.new()
		rng.seed = b.seed
		var wy := r.position.y + 12
		while wy < ground - 14:
			var wx := r.position.x + 8
			while wx < r.end.x - 12:
				if rng.randf() < 0.5:
					draw_rect(Rect2(wx, wy, 8, 10), win)
				wx += 16
			wy += 20

func _car(p: Vector2, k: int) -> void:
	var body := Color.WHITE
	var stripe: Color = Game.state.cosmetics.paint_color()
	draw_rect(Rect2(p.x - 60, p.y - 26, 120, 30), body)
	draw_rect(Rect2(p.x - 30, p.y - 46, 66, 22), body)
	draw_rect(Rect2(p.x - 24, p.y - 42, 24, 14), Color("#9fd3ff"))
	draw_rect(Rect2(p.x + 6, p.y - 42, 24, 14), Color("#9fd3ff"))
	draw_rect(Rect2(p.x - 60, p.y - 14, 120, 8), stripe)
	draw_rect(Rect2(p.x + 52, p.y - 22, 8, 7), Color("#fff2b0"))
	var on := int(_t * 7 + k) % 2 == 0
	draw_rect(Rect2(p.x - 14, p.y - 54, 13, 8), Color.RED if on else Color(0.4, 0, 0))
	draw_rect(Rect2(p.x + 2, p.y - 54, 13, 8), Color(0.3, 0.5, 1) if on else Color(0, 0.1, 0.4))
	draw_circle(Vector2(p.x - 8 if on else p.x + 8, p.y - 50), 30, Color(1, 0, 0, 0.22) if on else Color(0.2, 0.4, 1, 0.22))
	for wx in [-36, 36]:
		draw_circle(Vector2(p.x + wx, p.y + 4), 13, Color("#111111"))
		draw_circle(Vector2(p.x + wx, p.y + 4), 6, Color("#888888"))
	# poeira/vento atrás
	for i in 3:
		draw_line(Vector2(p.x - 70 - i * 18, p.y - 10 - i * 6), Vector2(p.x - 100 - i * 18, p.y - 10 - i * 6), Color(1, 1, 1, 0.5), 3)

func _letterbox_and_title(s: Vector2) -> void:
	var bar := s.y * 0.11 * ease(clampf(_t / 0.5, 0, 1), 0.4)
	draw_rect(Rect2(0, 0, s.x, bar), Color.BLACK)
	draw_rect(Rect2(0, s.y - bar, s.x, bar), Color.BLACK)
	var a := clampf((_t - 0.8) / 0.4, 0, 1)
	if a <= 0:
		return
	var slide := (1.0 - ease(a, 0.3)) * s.x * 0.6
	var y := s.y * 0.40
	var sub := "BEM-VINDO A"
	var name: String = str(_city.get("name", "")).to_upper()
	var big := 78 if name.length() <= 12 else 60
	var w1 := _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	var w2 := _font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var c1 := Color(1, 1, 1, a)
	var c2 := Color("#ffd447")
	c2.a = a
	var o := Color(0.05, 0.08, 0.2, a)
	draw_string_outline(_font, Vector2((s.x - w1) / 2 - slide, y), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, o)
	draw_string(_font, Vector2((s.x - w1) / 2 - slide, y), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, c1)
	draw_string_outline(_font, Vector2((s.x - w2) / 2 + slide, y + big + 6), name, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 16, o)
	draw_string(_font, Vector2((s.x - w2) / 2 + slide, y + big + 6), name, HORIZONTAL_ALIGNMENT_LEFT, -1, big, c2)
	var tag := "Nova delegacia aberta!"
	var w3 := _font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var a3 := clampf((_t - 1.6) / 0.4, 0, 1)
	draw_string_outline(_font, Vector2((s.x - w3) / 2, y + big + 60), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 8, Color(0.05, 0.08, 0.2, a3))
	draw_string(_font, Vector2((s.x - w3) / 2, y + big + 60), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 1, 1, a3))
	var hint := "toque para pular"
	var w4 := _font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string(_font, Vector2((s.x - w4) / 2, s.y - bar * 0.4), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.5))

func _draw_quick(s: Vector2) -> void:
	# cortina azul que entra e sai na diagonal com o nome da cidade
	var f := _t / QUICK_TIME
	var cover := 1.0 - absf(f - 0.5) * 2.0   # 0 → 1 → 0
	cover = ease(clampf(cover * 1.6, 0, 1), 0.5)
	var w := (s.x + s.y * 0.4) * cover
	var x0 := -s.y * 0.4 if f < 0.5 else s.x + s.y * 0.4 - w
	draw_colored_polygon(PackedVector2Array([Vector2(x0 + s.y * 0.4, 0), Vector2(x0 + s.y * 0.4 + w, 0), Vector2(x0 + w, s.y), Vector2(x0, s.y)]), Color("#1d3f8f"))
	if cover > 0.9:
		var name: String = str(_city.get("name", "")).to_upper()
		var w2 := _font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x
		draw_string_outline(_font, Vector2((s.x - w2) / 2, s.y * 0.5), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 56, 12, Color("#0a1430"))
		draw_string(_font, Vector2((s.x - w2) / 2, s.y * 0.5), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 56, Color("#ffd447"))
