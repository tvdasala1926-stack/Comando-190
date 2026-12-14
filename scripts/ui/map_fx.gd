class_name MapFx
extends Node2D
## Efeitos do mapa: anel de alerta no chão, sombras de nuvem, brilho do giroflex,
## moedas voando e textos "+$" subindo quando uma ocorrência termina.

const RING_COLORS := {"P": Color("#f2b632"), "M": Color("#f07b2c"), "G": Color("#e0392f"), "Gig": Color("#b44be0")}
const GRAVITY := 900.0

var map: CityMap
var sirens: Array = []          # posições das viaturas (preenchido pelo mapa)
var _parts: Array = []          # moedas/faíscas
var _texts: Array = []          # textos flutuantes
var _clouds: Array = []
var _last := 0.0

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 5:
		_clouds.append({"off": Vector2(rng.randf_range(-1500, 1500), rng.randf_range(-900, 900)),
			"r": rng.randf_range(160, 300), "speed": rng.randf_range(10, 22)})

func burst(pos: Vector2, good: bool, money: int, xp: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var n := 18 if good else 8
	for i in n:
		var a := rng.randf_range(-PI * 0.9, -PI * 0.1)
		var sp := rng.randf_range(260, 520)
		_parts.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * sp, "life": 1.1, "max": 1.1,
			"coin": good, "spin": rng.randf_range(4, 10), "size": rng.randf_range(8, 13)})
	if good:
		_texts.append({"pos": pos + Vector2(0, -20), "text": "+" + UiKit.money(money), "color": Color("#ffd447"), "life": 1.8, "size": 40})
		if xp > 0:
			_texts.append({"pos": pos + Vector2(0, 24), "text": "+%d XP" % xp, "color": Color("#7fd6ff"), "life": 1.8, "size": 28})
	else:
		_texts.append({"pos": pos, "text": "FALHOU", "color": Color("#ff5a4f"), "life": 1.6, "size": 38})

func _process(_d: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var dt := clampf(now - _last, 0.0, 0.05) if _last > 0.0 else 0.016
	_last = now
	for p in _parts:
		p.vel.y += GRAVITY * dt
		p.pos += p.vel * dt
		p.life -= dt
	_parts = _parts.filter(func(p): return p.life > 0.0)
	for t in _texts:
		t.pos.y -= 60.0 * dt
		t.life -= dt
	_texts = _texts.filter(func(t): return t.life > 0.0)
	queue_redraw()

func _draw() -> void:
	if map == null or map.city.is_empty():
		return
	var t := Time.get_ticks_msec() / 1000.0
	_draw_clouds(t)
	_draw_rings(t)
	_draw_sirens(t)
	for p in _parts:
		var a: float = clampf(p.life / p.max * 1.5, 0.0, 1.0)
		if p.coin:
			var w: float = absf(cos(t * p.spin)) * p.size + 2.0
			_ellipse(p.pos, Vector2(w, p.size), Color(0.75, 0.5, 0.05, a))
			_ellipse(p.pos, Vector2(w * 0.7, p.size * 0.75), Color(1.0, 0.84, 0.2, a))
		else:
			draw_circle(p.pos, p.size * 0.5, Color(0.6, 0.6, 0.65, a * 0.7))
	var font: Font = UiKit.FONT
	for tx in _texts:
		var a: float = clampf(tx.life, 0.0, 1.0)
		var pop: float = 1.0 + maxf(0.0, tx.life - 1.5) * 1.2
		var sz := int(tx.size * pop)
		var w := font.get_string_size(tx.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var p: Vector2 = tx.pos - Vector2(w / 2.0, 0)
		draw_string_outline(font, p, tx.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 8, Color(0.05, 0.05, 0.1, a))
		draw_string(font, p, tx.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(tx.color, a))

## Sombras de nuvem passando devagar sobre a cidade.
func _draw_clouds(t: float) -> void:
	var b := MapPainter.bounds(map.city)
	var c := b.get_center()
	for cl in _clouds:
		var x: float = fposmod(cl.off.x + t * cl.speed + 2000.0, b.size.x + 1200.0) - (b.size.x + 1200.0) / 2.0
		var p := c + Vector2(x, cl.off.y + x * 0.25)
		for k in 3:
			_ellipse(p + Vector2(k * cl.r * 0.45 - cl.r * 0.45, sin(k * 1.7) * 20.0), Vector2(cl.r * 0.7, cl.r * 0.35), Color(0, 0, 0.05, 0.05))

## Anel pulsando no chão de cada ocorrência esperando atendimento.
func _draw_rings(t: float) -> void:
	for o in Game.state.active:
		if o.city_id != map.city.id or o.dispatched:
			continue
		var col: Color = RING_COLORS.get(Game.data.occurrence(o.occ_id).size, Color.ORANGE)
		var c := MapPainter.tile_center(int(o.location.x), int(o.location.y))
		for k in 2:
			var ph := fposmod(t * 0.8 + k * 0.5, 1.0)
			var r := 30.0 + ph * 70.0
			_ellipse_line(c, Vector2(r, r * 0.5), Color(col, (1.0 - ph) * 0.9), 4.0)
		_ellipse(c, Vector2(34, 17), Color(col, 0.25 + 0.15 * sin(t * 6.0)))

## Luz vermelha e azul em volta das viaturas em missão.
func _draw_sirens(t: float) -> void:
	var on := int(t * 6) % 2 == 0
	for p in sirens:
		var red := Color(1, 0.1, 0.1, 0.22)
		var blue := Color(0.15, 0.3, 1, 0.22)
		_ellipse(p + Vector2(-16, -10), Vector2(34, 20), red if on else blue)
		_ellipse(p + Vector2(16, -10), Vector2(34, 20), blue if on else red)

func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)

func _ellipse_line(c: Vector2, r: Vector2, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_polyline(pts, col, w, true)
