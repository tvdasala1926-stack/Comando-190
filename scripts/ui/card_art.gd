class_name CardArt
extends Control
## Ilustração quadrada dos cartões do menu (policiais, veículos e melhorias), desenhada por código.

const BG := {
	"police": Color("#2f5fb3"), "vehicle": Color("#1f7a8c"), "k9": Color("#8a5a2b"),
	"upgrade": Color("#5a3fa0"), "prison": Color("#7a2f3a"), "city": Color("#2a7a4a"),
	"mission": Color("#b0662a"), "settings": Color("#3d4a66"),
}
const SKIN := Color("#e0b088")
const NAVY := Color("#1d2f5c")
const GOLD := Color("#ffd447")

var key := ""
var group := "police"
static var _PORTRAITS := {}
var tint := Color(0, 0, 0, 0)   # cor escolhida (pintura/uniforme), se houver

func _init(p_key := "", p_group := "police") -> void:
	key = p_key
	group = p_group
	custom_minimum_size = Vector2(96, 96)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var s := minf(size.x, size.y)
	var r := Rect2(Vector2.ZERO, Vector2(s, s))
	var sb := StyleBoxFlat.new()
	var bg: Color = BG.get(group, Color("#2f5fb3"))
	sb.bg_color = bg
	sb.set_corner_radius_all(22)
	sb.border_color = bg.lightened(0.25)
	sb.set_border_width_all(3)
	draw_style_box(sb, r)
	# brilho no alto
	var gl := StyleBoxFlat.new()
	gl.bg_color = Color(1, 1, 1, 0.10)
	gl.set_corner_radius_all(18)
	draw_style_box(gl, Rect2(6, 6, s - 12, s * 0.42))
	var c := Vector2(s / 2.0, s / 2.0)
	var u := s / 96.0
	if key in ["P", "T", "N", "Pi", "Ad"] and tint.a == 0:
		var path := "res://assets/portraits/unit_%s.png" % key
		var tex: Texture2D = _PORTRAITS.get(path)
		if tex == null:
			_PORTRAITS[path] = load(path)
			queue_redraw.call_deferred()
		else:
			draw_texture_rect(tex, Rect2(Vector2(4, 4), Vector2(s - 8, s - 8)), false)
			return
	match key:
		"P": _officer(c, u, tint if tint.a > 0 else NAVY, false)
		"T": _tactical(c, u)
		"N": _officer(c, u, Color("#3b3b3b"), true)
		"Pi": _pilot(c, u)
		"Ad": _officer(c, u, Color("#2f6b3a"), false)
		"K9": _dog(c, u)
		"M": _moto(c, u)
		"V", "VR": _car(c, u, key == "VR")
		"B": _armored(c, u)
		"H": _heli(c, u)
		"A": _plane(c, u)
		"alojamento": _bed(c, u)
		"garagem": _garage(c, u)
		"heliponto": _helipad(c, u)
		"hangar": _hangar(c, u)
		"carceragem", "presidio": _bars(c, u, key == "presidio")
		"academia": _dumbbell(c, u)
		"central": _radio(c, u)
		"canil": _paw(c, u)
		"mission": _target(c, u)
		"music": _note(c, u)
		"sound": _speaker(c, u)
		"bell": _bell(c, u)
		_:
			if key.begins_with("city"):
				_skyline(c, u, int(key.substr(4)))
			else:
				_star(c, u)

# ---------- pessoas ----------

func _body(c: Vector2, u: float, shirt: Color) -> void:
	draw_circle(c + Vector2(0, 46 * u), 34 * u, shirt)
	draw_rect(Rect2(c + Vector2(-34, 30) * u, Vector2(68, 20) * u), shirt)

func _face(c: Vector2, u: float) -> void:
	draw_circle(c + Vector2(0, 2 * u), 20 * u, SKIN)
	for sx in [-1, 1]:
		draw_circle(c + Vector2(sx * 7, 2) * u, 2.6 * u, Color("#1b1b1b"))
	draw_arc(c + Vector2(0, 8) * u, 6 * u, 0.3, PI - 0.3, 8, Color("#7a2b2b"), 2.0 * u)

func _officer(c: Vector2, u: float, uni: Color, headset: bool) -> void:
	_body(c, u, uni.lightened(0.15))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 24) * u, c + Vector2(8, 24) * u, c + Vector2(0, 36) * u]), Color.WHITE)
	draw_circle(c + Vector2(16, 36) * u, 5 * u, GOLD)
	_face(c, u)
	var cap: Color = uni
	draw_rect(Rect2(c + Vector2(-20, -26) * u, Vector2(40, 16) * u), cap)
	draw_rect(Rect2(c + Vector2(-24, -12) * u, Vector2(48, 5) * u), cap.darkened(0.35))
	draw_circle(c + Vector2(0, -18) * u, 4 * u, GOLD)
	if headset:
		draw_arc(c + Vector2(0, 0) * u, 23 * u, PI, TAU, 12, Color("#222222"), 4 * u)
		draw_circle(c + Vector2(-22, 4) * u, 6 * u, Color("#222222"))
		draw_line(c + Vector2(-20, 8) * u, c + Vector2(-6, 16) * u, Color("#222222"), 2.5 * u)

func _tactical(c: Vector2, u: float) -> void:
	_body(c, u, Color("#2a2a2a"))
	draw_rect(Rect2(c + Vector2(-20, 28) * u, Vector2(40, 22) * u), Color("#3d3d3d"))
	_face(c, u)
	draw_circle(c + Vector2(0, -6) * u, 23 * u, Color("#1e1e1e"))
	draw_rect(Rect2(c + Vector2(-24, -6) * u, Vector2(48, 8) * u), Color("#1e1e1e"))
	draw_rect(Rect2(c + Vector2(-16, -2) * u, Vector2(32, 9) * u), Color("#3fa9f5", 0.9))
	draw_rect(Rect2(c + Vector2(-14, -1) * u, Vector2(10, 3) * u), Color(1, 1, 1, 0.6))

func _pilot(c: Vector2, u: float) -> void:
	_body(c, u, Color("#6b5a3a"))
	_face(c, u)
	draw_arc(c + Vector2(0, -2) * u, 21 * u, PI, TAU, 14, Color("#5a3a1e"), 10 * u)
	for sx in [-1, 1]:
		draw_circle(c + Vector2(sx * 8, -12) * u, 6 * u, Color("#9fd3ff"))
		draw_arc(c + Vector2(sx * 8, -12) * u, 6 * u, 0, TAU, 12, Color("#333333"), 2 * u)

func _dog(c: Vector2, u: float) -> void:
	var fur := Color("#c08a4a")
	for sx in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([c + Vector2(sx * 10, -20) * u, c + Vector2(sx * 28, -30) * u, c + Vector2(sx * 24, -2) * u]), fur.darkened(0.35))
	draw_circle(c + Vector2(0, -2) * u, 22 * u, fur)
	draw_circle(c + Vector2(0, 14) * u, 13 * u, fur.lightened(0.25))
	draw_circle(c + Vector2(0, 9) * u, 5 * u, Color("#1b1b1b"))
	for sx in [-1, 1]:
		draw_circle(c + Vector2(sx * 9, -6) * u, 3.2 * u, Color("#1b1b1b"))
	draw_rect(Rect2(c + Vector2(-18, 24) * u, Vector2(36, 7) * u), Color("#c0392b"))
	draw_circle(c + Vector2(0, 33) * u, 5 * u, GOLD)

# ---------- veículos ----------

func _sprite(c: Vector2, u: float, tex_path: String, mod := Color.WHITE) -> bool:
	if tex_path == "":
		return false
	var tex: Texture2D = AssetCatalog.load_default().texture(tex_path)
	if tex == null:
		return false
	var sc := 74.0 * u / maxf(tex.get_width(), tex.get_height())
	var sz := Vector2(tex.get_width(), tex.get_height()) * sc
	draw_texture_rect(tex, Rect2(c - sz / 2.0 + Vector2(0, 4 * u), sz), false, mod)
	return true

func _car(c: Vector2, u: float, fast: bool) -> void:
	_shadow(c, u)
	var paint: Color = tint if tint.a > 0 else (Game.state.cosmetics.paint_color() if Game.state != null else Color.WHITE)
	_sprite(c, u, AssetCatalog.load_default().police("SE"), paint)
	if fast:
		for i in 3:
			draw_line(c + Vector2(-44, -6 + i * 9) * u, c + Vector2(-28, -6 + i * 9) * u, Color(1, 1, 1, 0.7), 3 * u)

func _armored(c: Vector2, u: float) -> void:
	_shadow(c, u)
	var cat := AssetCatalog.load_default()
	if not _sprite(c, u, cat.civil.get("van", {}).get("SE", ""), Color("#4a4f57")):
		draw_rect(Rect2(c + Vector2(-30, -16) * u, Vector2(60, 32) * u), Color("#4a4f57"))
	draw_rect(Rect2(c + Vector2(-12, 26) * u, Vector2(24, 10) * u), Color("#222222"))
	draw_string(UiKit.FONT, c + Vector2(-9, 35) * u, "TÁT", HORIZONTAL_ALIGNMENT_LEFT, -1, int(9 * u), GOLD)

func _moto(c: Vector2, u: float) -> void:
	_shadow(c, u)
	for sx in [-1, 1]:
		draw_circle(c + Vector2(sx * 22, 14) * u, 12 * u, Color("#1b1b1b"))
		draw_circle(c + Vector2(sx * 22, 14) * u, 5 * u, Color("#9a9a9a"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-22, 12) * u, c + Vector2(-4, -6) * u, c + Vector2(18, -4) * u, c + Vector2(22, 12) * u]), Color.WHITE)
	draw_rect(Rect2(c + Vector2(-6, -12) * u, Vector2(18, 7) * u), NAVY)
	draw_line(c + Vector2(14, -6) * u, c + Vector2(22, -18) * u, Color("#333333"), 3 * u)
	draw_rect(Rect2(c + Vector2(-2, -18) * u, Vector2(6, 5) * u), Color.RED)
	draw_rect(Rect2(c + Vector2(4, -18) * u, Vector2(6, 5) * u), Color("#3f6bff"))

func _heli(c: Vector2, u: float) -> void:
	_shadow(c + Vector2(0, 8 * u), u)
	draw_line(c + Vector2(-40, -24) * u, c + Vector2(40, -24) * u, Color("#333333"), 4 * u)
	draw_line(c + Vector2(0, -24) * u, c + Vector2(0, -14) * u, Color("#333333"), 4 * u)
	draw_line(c + Vector2(10, 0) * u, c + Vector2(40, -6) * u, Color.WHITE, 7 * u)
	draw_circle(c + Vector2(40, -6) * u, 6 * u, NAVY)
	draw_circle(c + Vector2(-6, 2) * u, 20 * u, Color.WHITE)
	draw_circle(c + Vector2(-14, -2) * u, 11 * u, Color("#9fd3ff"))
	draw_rect(Rect2(c + Vector2(-26, 8) * u, Vector2(40, 6) * u), NAVY)
	draw_line(c + Vector2(-24, 24) * u, c + Vector2(14, 24) * u, Color("#333333"), 3 * u)

func _plane(c: Vector2, u: float) -> void:
	_shadow(c + Vector2(0, 10 * u), u)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -36) * u, c + Vector2(6, -36) * u, c + Vector2(8, 34) * u, c + Vector2(-8, 34) * u]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-42, 4) * u, c + Vector2(42, 4) * u, c + Vector2(6, -10) * u, c + Vector2(-6, -10) * u]), Color("#dde4ef"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-18, 32) * u, c + Vector2(18, 32) * u, c + Vector2(4, 22) * u, c + Vector2(-4, 22) * u]), NAVY)
	draw_circle(c + Vector2(0, -28) * u, 5 * u, Color("#9fd3ff"))
	draw_line(c + Vector2(-5, 0) * u, c + Vector2(5, 0) * u, NAVY, 3 * u)

func _shadow(c: Vector2, u: float) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * 36, 26 + sin(a) * 8) * u)
	draw_colored_polygon(pts, Color(0, 0, 0, 0.25))

# ---------- melhorias ----------

func _bed(c: Vector2, u: float) -> void:
	draw_rect(Rect2(c + Vector2(-34, 2) * u, Vector2(68, 18) * u), Color("#8a5a2b"))
	draw_rect(Rect2(c + Vector2(-34, -8) * u, Vector2(68, 12) * u), Color("#e8eef7"))
	draw_rect(Rect2(c + Vector2(-34, -22) * u, Vector2(8, 46) * u), Color("#6b4420"))
	draw_rect(Rect2(c + Vector2(-24, -16) * u, Vector2(18, 10) * u), Color.WHITE)
	draw_rect(Rect2(c + Vector2(-4, -10) * u, Vector2(38, 10) * u), Color("#3f6bff"))
	draw_string(UiKit.FONT, c + Vector2(14, -22) * u, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * u), Color.WHITE)
	draw_string(UiKit.FONT, c + Vector2(24, -30) * u, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * u), Color(1, 1, 1, 0.7))

func _garage(c: Vector2, u: float) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-38, -12) * u, c + Vector2(0, -34) * u, c + Vector2(38, -12) * u]), Color("#c0392b"))
	draw_rect(Rect2(c + Vector2(-32, -12) * u, Vector2(64, 44) * u), Color("#d8d2c4"))
	draw_rect(Rect2(c + Vector2(-22, -2) * u, Vector2(44, 34) * u), Color("#7f8c99"))
	for i in 5:
		draw_line(c + Vector2(-22, 4 + i * 6) * u, c + Vector2(22, 4 + i * 6) * u, Color("#5f6b77"), 2 * u)

func _helipad(c: Vector2, u: float) -> void:
	draw_circle(c, 36 * u, Color("#3d4450"))
	draw_arc(c, 30 * u, 0, TAU, 32, GOLD, 4 * u)
	draw_string(UiKit.FONT, c + Vector2(-13, 15) * u, "H", HORIZONTAL_ALIGNMENT_LEFT, -1, int(40 * u), Color.WHITE)

func _hangar(c: Vector2, u: float) -> void:
	draw_arc(c + Vector2(0, 26) * u, 40 * u, PI, TAU, 24, Color("#9aa6b2"), 30 * u)
	draw_rect(Rect2(c + Vector2(-22, 2) * u, Vector2(44, 26) * u), Color("#2b2f36"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-16, 18) * u, c + Vector2(16, 18) * u, c + Vector2(2, 12) * u, c + Vector2(-2, 12) * u]), Color.WHITE)

func _bars(c: Vector2, u: float, big: bool) -> void:
	if big:
		draw_rect(Rect2(c + Vector2(-38, -30) * u, Vector2(76, 62) * u), Color("#8d8d8d"))
		for i in 5:
			draw_rect(Rect2(c + Vector2(-38 + i * 17, -38) * u, Vector2(9, 9) * u), Color("#8d8d8d"))
	draw_rect(Rect2(c + Vector2(-26, -22) * u, Vector2(52, 50) * u), Color("#2b2f36"))
	for i in 5:
		draw_line(c + Vector2(-20 + i * 10, -22) * u, c + Vector2(-20 + i * 10, 28) * u, Color("#c8ccd2"), 4 * u)
	draw_line(c + Vector2(-26, -12) * u, c + Vector2(26, -12) * u, Color("#c8ccd2"), 4 * u)

func _dumbbell(c: Vector2, u: float) -> void:
	draw_line(c + Vector2(-30, 0) * u, c + Vector2(30, 0) * u, Color("#c8ccd2"), 7 * u)
	for sx in [-1, 1]:
		draw_rect(Rect2(c + Vector2(sx * 30 - 8, -20) * u, Vector2(16, 40) * u), Color("#2b2f36"))
		draw_rect(Rect2(c + Vector2(sx * 20 - 5, -14) * u, Vector2(10, 28) * u), Color("#3d4450"))

func _radio(c: Vector2, u: float) -> void:
	draw_line(c + Vector2(0, 34) * u, c + Vector2(-14, 34) * u, Color("#c8ccd2"), 4 * u)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-16, 34) * u, c + Vector2(16, 34) * u, c + Vector2(3, -14) * u, c + Vector2(-3, -14) * u]), Color("#c8ccd2"))
	draw_circle(c + Vector2(0, -18) * u, 6 * u, Color.RED)
	for k in 3:
		var rr := (14 + k * 10) * u
		draw_arc(c + Vector2(0, -18) * u, rr, -PI * 0.8, -PI * 0.2, 10, Color(1, 1, 1, 0.9 - k * 0.25), 3 * u)

func _paw(c: Vector2, u: float) -> void:
	var col := Color("#f3e2c7")
	draw_circle(c + Vector2(0, 10) * u, 18 * u, col)
	for p in [Vector2(-22, -10), Vector2(-8, -22), Vector2(8, -22), Vector2(22, -10)]:
		draw_circle(c + p * u, 8 * u, col)

func _star(c: Vector2, u: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + TAU * i / 10.0
		var rr := (30.0 if i % 2 == 0 else 13.0) * u
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, GOLD)

# ---------- outros ----------

func _skyline(c: Vector2, u: float, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 31
	var count := 3 + mini(n, 6)
	var w := 70.0 / count
	draw_rect(Rect2(c + Vector2(-40, 30) * u, Vector2(80, 6) * u), Color("#3d4450"))
	for i in count:
		var hh := rng.randf_range(10, 14 + n * 6)
		var x := -35 + i * w
		var col := Color.from_hsv(rng.randf_range(0.0, 0.15), 0.35, rng.randf_range(0.7, 0.95))
		draw_rect(Rect2(c + Vector2(x, 30 - hh) * u, Vector2(w - 2, hh) * u), col)
		if n <= 2:
			draw_colored_polygon(PackedVector2Array([c + Vector2(x - 2, 30 - hh) * u, c + Vector2(x + w / 2 - 1, 30 - hh - 8) * u, c + Vector2(x + w, 30 - hh) * u]), Color("#c0392b"))
		var wy := 30 - hh + 4
		while wy < 26:
			draw_rect(Rect2(c + Vector2(x + 2, wy) * u, Vector2(maxf(2, w - 6), 2.5) * u), Color("#9fd3ff", 0.8))
			wy += 6

func _target(c: Vector2, u: float) -> void:
	for k in 3:
		draw_circle(c, (32 - k * 10) * u, Color.WHITE if k % 2 == 0 else Color("#e0392f"))
	draw_circle(c, 5 * u, Color("#e0392f"))
	draw_line(c + Vector2(34, -34) * u, c, Color("#2b1d14"), 4 * u)
	draw_colored_polygon(PackedVector2Array([c + Vector2(34, -34) * u, c + Vector2(40, -26) * u, c + Vector2(26, -40) * u]), Color("#3fbf5f"))

func _note(c: Vector2, u: float) -> void:
	for p in [Vector2(-14, 20), Vector2(16, 12)]:
		draw_circle(c + p * u, 10 * u, Color.WHITE)
	draw_line(c + Vector2(-5, 20) * u, c + Vector2(-5, -24) * u, Color.WHITE, 5 * u)
	draw_line(c + Vector2(25, 12) * u, c + Vector2(25, -32) * u, Color.WHITE, 5 * u)
	draw_line(c + Vector2(-5, -24) * u, c + Vector2(25, -32) * u, Color.WHITE, 9 * u)

func _speaker(c: Vector2, u: float) -> void:
	draw_rect(Rect2(c + Vector2(-30, -10) * u, Vector2(14, 20) * u), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -10) * u, c + Vector2(4, -26) * u, c + Vector2(4, 26) * u, c + Vector2(-16, 10) * u]), Color.WHITE)
	for k in 2:
		draw_arc(c + Vector2(6, 0) * u, (14 + k * 12) * u, -0.8, 0.8, 10, Color.WHITE, 4 * u)

func _bell(c: Vector2, u: float) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 18) * u, c + Vector2(-18, -14) * u, c + Vector2(0, -26) * u, c + Vector2(18, -14) * u, c + Vector2(26, 18) * u]), GOLD)
	draw_rect(Rect2(c + Vector2(-30, 16) * u, Vector2(60, 6) * u), GOLD.darkened(0.2))
	draw_circle(c + Vector2(0, 26) * u, 6 * u, GOLD.darkened(0.2))
