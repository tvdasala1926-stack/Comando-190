class_name Balloon
extends Node2D
## Balão em cima do local da ocorrência: nome, tempo e progresso.

const SIZE_COLORS := {"P": Color("#f2b632"), "M": Color("#f07b2c"), "G": Color("#e0392f"), "Gig": Color("#9b2fd6")}
const W := 210.0
const H := 64.0

var uid := 0
var title := ""
var size_code := "P"
var expires_at := 0.0
var limit := 30.0
var dispatched := false
var started_at := 0.0
var ends_at := 0.0
var _born := -1.0
var _seed := 0.0

func setup(o: Dictionary, occ: Dictionary) -> void:
	uid = o.uid
	title = occ.name
	size_code = occ.size
	expires_at = o.expires_at
	limit = DispatchRules.time_limit(occ.size)
	_born = Time.get_ticks_msec() / 1000.0
	_seed = float(uid % 7)
	sync(o)

func sync(o: Dictionary) -> void:
	dispatched = o.dispatched
	ends_at = o.ends_at
	if dispatched and started_at == 0.0:
		started_at = Game.now()

func hit(world_pos: Vector2) -> bool:
	return Rect2(position + Vector2(-W / 2, -H - 26), Vector2(W, H + 26)).has_point(world_pos)

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var now := Game.now()
	var font: Font = UiKit.FONT
	var col: Color = SIZE_COLORS.get(size_code, Color.ORANGE)
	var left := expires_at - now
	var bg := Color(0.1, 0.1, 0.14, 0.92)
	if not dispatched and left < 10.0 and int(now * 3) % 2 == 0:
		bg = Color(0.6, 0.08, 0.08, 0.95)
	# Surge "pulando" (elástico) e depois flutua de leve.
	var t := Time.get_ticks_msec() / 1000.0
	var age := t - _born
	var sc := 1.0
	if age < 0.6:
		var u := age / 0.6
		sc = 1.0 + pow(2.0, -10.0 * u) * sin((u * 10.0 - 0.75) * TAU / 3.0)
		sc = clampf(sc, 0.0, 1.4)
	var bob := sin(t * 2.6 + _seed) * 5.0
	var shake := 0.0
	if not dispatched and left < 10.0:
		shake = sin(t * 40.0) * 2.5
	draw_set_transform(Vector2(shake, bob), 0.0, Vector2(sc, sc))
	if not dispatched:
		var ph := fposmod(t * 1.2, 1.0)
		var halo := StyleBoxFlat.new()
		halo.bg_color = Color(col, 0.35 * (1.0 - ph))
		halo.set_corner_radius_all(28)
		draw_style_box(halo, Rect2(-W / 2, -H - 26, W, H).grow(4 + ph * 14))
	var r := Rect2(-W / 2, -H - 26, W, H)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(20)
	sb.border_color = col
	sb.set_border_width_all(4)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	draw_style_box(sb, r)
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -26), Vector2(14, -26), Vector2(0, -4)]), col)
	var ic := Vector2(-W / 2 + 26, -H / 2 - 26)
	draw_circle(ic + Vector2(0, 2), 19, Color(0, 0, 0, 0.3))
	draw_circle(ic, 19, col)
	draw_circle(ic + Vector2(-5, -6), 7, Color(1, 1, 1, 0.25))
	if dispatched:
		_siren_icon(ic, t)
	else:
		draw_string(font, ic + Vector2(-5, 10), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
	draw_string(font, Vector2(-W / 2 + 50, -H - 26 + 26), title, HORIZONTAL_ALIGNMENT_LEFT, W - 58, 17, Color.WHITE)
	var bar := Rect2(-W / 2 + 50, -H - 26 + 40, W - 62, 12)
	_pill(bar, Color(1, 1, 1, 0.2))
	var frac := 0.0
	var txt := ""
	if dispatched:
		var total := maxf(0.1, ends_at - started_at)
		frac = clampf((now - started_at) / total, 0.0, 1.0)
		txt = "Em andamento"
		_pill(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Color("#3fbf5f"))
	else:
		frac = clampf(left / limit, 0.0, 1.0)
		txt = "%ds" % int(ceil(maxf(0.0, left)))
		_pill(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), col)
	draw_string(font, bar.position + Vector2(0, 30), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.85))

func _siren_icon(c: Vector2, t: float) -> void:
	var on := int(t * 6) % 2 == 0
	draw_rect(Rect2(c + Vector2(-11, -3), Vector2(22, 10)), Color.WHITE)
	draw_rect(Rect2(c + Vector2(-9, -11), Vector2(9, 8)), Color.RED if on else Color(0.5, 0, 0))
	draw_rect(Rect2(c + Vector2(0, -11), Vector2(9, 8)), Color(0.4, 0.5, 1) if on else Color(0, 0.1, 0.6))

func _pill(r: Rect2, c: Color) -> void:
	if r.size.x < 1.0:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(r.size.y / 2))
	draw_style_box(sb, r)
