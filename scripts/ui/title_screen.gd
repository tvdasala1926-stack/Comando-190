class_name TitleScreen
extends Control
## Tela inicial: céu da cidade à noite, giroflex varrendo, brasão e JOGAR.
## Na primeira vez pede o nome da sua delegacia e do seu delegado.

signal closed

var _t := 0.0
var _stars: Array = []
var _back: Array = []      # prédios do fundo
var _front: Array = []     # prédios da frente
var _logo: Control
var _play: Button
var _form: VBoxContainer
var _station_e: LineEdit
var _chief_e: LineEdit
var _err: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rng := RandomNumberGenerator.new()
	rng.seed = 190
	for i in 70:
		_stars.append(Vector3(rng.randf(), rng.randf() * 0.55, rng.randf() * TAU))
	var x := -0.05
	while x < 1.05:
		var w := rng.randf_range(0.06, 0.12)
		_back.append({"x": x, "w": w, "h": rng.randf_range(0.12, 0.30), "seed": rng.randi()})
		x += w * 0.9
	x = -0.05
	while x < 1.05:
		var w := rng.randf_range(0.08, 0.16)
		_front.append({"x": x, "w": w, "h": rng.randf_range(0.08, 0.2), "seed": rng.randi()})
		x += w * 0.95

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	add_child(v)
	_logo = Control.new()
	_logo.custom_minimum_size = Vector2(0, 500)
	_logo.draw.connect(_draw_logo)
	v.add_child(_logo)
	var center := CenterContainer.new()
	v.add_child(center)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 16)
	inner.custom_minimum_size.x = 600
	center.add_child(inner)
	_play = UiKit.button("JOGAR", UiKit.OK, 46)
	_play.custom_minimum_size.y = 120
	_play.pressed.connect(_on_play)
	inner.add_child(_play)
	_form = VBoxContainer.new()
	_form.add_theme_constant_override("separation", 12)
	_form.visible = false
	inner.add_child(_form)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.style(Color(0.04, 0.08, 0.2, 0.88), 30, Color("#4a6bb5"), 3))
	_form.add_child(card)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 10)
	card.add_child(fv)
	fv.add_child(UiKit.title("Sua delegacia", 34, UiKit.ACCENT))
	fv.add_child(UiKit.label("Qual vai ser o nome da sua delegacia?", 22, Color(1, 1, 1, 0.85)))
	_station_e = _edit("Ex.: 1ª DP Esperança")
	fv.add_child(_station_e)
	fv.add_child(UiKit.label("E o nome do delegado (você)?", 22, Color(1, 1, 1, 0.85)))
	_chief_e = _edit("Ex.: Delegado Silva")
	fv.add_child(_chief_e)
	_err = UiKit.label("", 20, UiKit.BAD)
	fv.add_child(_err)
	var go := UiKit.button("COMEÇAR", UiKit.OK, 40)
	go.custom_minimum_size.y = 110
	go.pressed.connect(_on_start)
	_form.add_child(go)
	var credit := UiKit.label("v0.2  •  Comando 190", 18, Color(1, 1, 1, 0.4))
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(credit)
	_play.pivot_offset = Vector2(300, 60)

func _edit(ph: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = ph
	e.max_length = 24
	e.custom_minimum_size.y = 80
	e.add_theme_font_size_override("font_size", 30)
	var sb := UiKit.style(Color("#e9eef8"), 20, Color("#0b1530"), 3)
	e.add_theme_stylebox_override("normal", sb)
	e.add_theme_stylebox_override("focus", UiKit.style(Color.WHITE, 20, UiKit.ACCENT, 4))
	e.add_theme_color_override("font_color", Color("#0b1530"))
	e.add_theme_color_override("font_placeholder_color", Color(0.05, 0.08, 0.2, 0.4))
	return e

func _on_play() -> void:
	if Game.state.station_name == "":
		_play.visible = false
		_form.visible = true
		_chief_e.text = "" if Game.state.chief.name == "Delegado" else Game.state.chief.name
		UiKit.slide_in(_form)
		return
	_close()

func _on_start() -> void:
	var n := _station_e.text.strip_edges()
	if n.length() < 2:
		_err.text = "Escreva o nome da delegacia."
		UiKit.play("error")
		return
	Game.state.station_name = n.substr(0, 24)
	if _chief_e.text.strip_edges() != "":
		Game.state.chief.set_name(_chief_e.text)
	Game.act("", "unlock")
	_close()

func _close() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): visible = false; closed.emit())
	UiKit.play("siren")

func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	_play.scale = Vector2.ONE * (1.0 + sin(_t * 3.0) * 0.03)
	queue_redraw()
	_logo.queue_redraw()

func _draw() -> void:
	var s := size
	# céu em faixas (degradê)
	var top := Color("#0a1030")
	var bot := Color("#3a2a6a")
	for i in 32:
		var f := i / 32.0
		draw_rect(Rect2(0, s.y * f, s.x, s.y / 32.0 + 1), top.lerp(bot, f))
	draw_circle(Vector2(s.x * 0.8, s.y * 0.12), 60, Color("#fff6d8"))
	draw_circle(Vector2(s.x * 0.8 + 22, s.y * 0.12 - 12), 54, top.lerp(bot, 0.12))
	for st in _stars:
		var a: float = 0.5 + 0.5 * sin(_t * 2.0 + st.z)
		draw_circle(Vector2(st.x * s.x, st.y * s.y), 2.0, Color(1, 1, 1, a))
	# feixes do giroflex
	var base := Vector2(s.x / 2.0, s.y * 0.95)
	for k in 2:
		var ang: float = -PI / 2 + sin(_t * 1.6 + k * PI) * 0.9
		var col := Color(1, 0.15, 0.15, 0.16) if k == 0 else Color(0.2, 0.4, 1, 0.16)
		var d := Vector2(cos(ang), sin(ang))
		var n := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([base, base + d * s.y + n * 220, base + d * s.y - n * 220]), col)
	_skyline(_back, s, s.y * 0.78, Color("#1c1f4a"), Color(1, 0.9, 0.5, 0.35))
	_skyline(_front, s, s.y * 0.86, Color("#10122e"), Color(1, 0.85, 0.4, 0.6))
	draw_rect(Rect2(0, s.y * 0.86, s.x, s.y * 0.14), Color("#1a1c3a"))
	draw_rect(Rect2(0, s.y * 0.86, s.x, 10), Color("#3a3d66"))
	draw_rect(Rect2(0, s.y * 0.92, s.x, s.y * 0.08), Color("#26284a"))
	var dash := 0.0
	while dash < s.x:
		draw_rect(Rect2(dash - fposmod(_t * 60.0, 80.0), s.y * 0.955, 44, 6), Color("#ffd447", 0.7))
		dash += 80.0
	for lx in [0.12, 0.42, 0.72, 0.98]:
		var p := Vector2(lx * s.x, s.y * 0.86)
		draw_line(p, p + Vector2(0, -110), Color("#3a3d66"), 5.0)
		draw_line(p + Vector2(0, -110), p + Vector2(22, -110), Color("#3a3d66"), 5.0)
		draw_circle(p + Vector2(24, -104), 8, Color("#fff2b0"))
		draw_colored_polygon(PackedVector2Array([p + Vector2(16, -100), p + Vector2(32, -100), p + Vector2(70, 0), p + Vector2(-22, 0)]), Color(1, 0.95, 0.6, 0.08))
	# viatura passando
	var cx := fposmod(_t * 160.0, s.x + 300) - 150
	var y := s.y * 0.95
	draw_rect(Rect2(cx - 60, y - 26, 120, 30), Color.WHITE)
	draw_rect(Rect2(cx - 34, y - 46, 70, 22), Color.WHITE)
	draw_rect(Rect2(cx - 28, y - 42, 26, 14), Color("#9fd3ff"))
	draw_rect(Rect2(cx + 4, y - 42, 26, 14), Color("#9fd3ff"))
	draw_rect(Rect2(cx - 60, y - 14, 120, 8), Color("#1d2f5c"))
	var on := int(_t * 6) % 2 == 0
	draw_rect(Rect2(cx - 16, y - 54, 14, 8), Color.RED if on else Color(0.4, 0, 0))
	draw_rect(Rect2(cx + 2, y - 54, 14, 8), Color(0.3, 0.5, 1) if on else Color(0, 0.1, 0.4))
	draw_circle(Vector2(cx - 9 if on else cx + 9, y - 50), 26, Color(1, 0, 0, 0.25) if on else Color(0.2, 0.4, 1, 0.25))
	for wx in [-36, 36]:
		draw_circle(Vector2(cx + wx, y + 4), 13, Color("#111111"))
		draw_circle(Vector2(cx + wx, y + 4), 6, Color("#888888"))

func _skyline(list: Array, s: Vector2, ground: float, col: Color, win: Color) -> void:
	for b in list:
		var r := Rect2(b.x * s.x, ground - b.h * s.y, b.w * s.x, b.h * s.y + 2)
		draw_rect(r, col)
		var rng := RandomNumberGenerator.new()
		rng.seed = b.seed
		var wy := r.position.y + 14
		while wy < ground - 14:
			var wx := r.position.x + 10
			while wx < r.end.x - 14:
				if rng.randf() < 0.45:
					draw_rect(Rect2(wx, wy, 9, 12), win)
				wx += 18
			wy += 22

func _draw_logo() -> void:
	var c := Vector2(_logo.size.x / 2.0, 190)
	var bob := sin(_t * 2.0) * 6.0
	c.y += bob
	# brasão
	var pts := PackedVector2Array([c + Vector2(0, -150), c + Vector2(118, -104), c + Vector2(118, 0), c + Vector2(0, 120), c + Vector2(-118, 0), c + Vector2(-118, -104)])
	var outer := PackedVector2Array()
	for p in pts:
		outer.append(c + (p - c) * 1.12)
	_logo.draw_colored_polygon(outer, Color("#0b1530"))
	_logo.draw_colored_polygon(pts, Color("#f2c230"))
	var inner := PackedVector2Array()
	for p in pts:
		inner.append(c + (p - c) * 0.8)
	_logo.draw_colored_polygon(inner, Color("#1d3f8a"))
	# estrela
	var star := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + TAU * i / 10.0
		star.append(c + Vector2(0, -48) + Vector2(cos(a), sin(a)) * (34.0 if i % 2 == 0 else 14.0))
	_logo.draw_colored_polygon(star, Color("#ffd447"))
	var f: Font = UiKit.FONT
	var t190 := "190"
	var w := f.get_string_size(t190, HORIZONTAL_ALIGNMENT_LEFT, -1, 84).x
	_logo.draw_string_outline(f, c + Vector2(-w / 2, 52), t190, HORIZONTAL_ALIGNMENT_LEFT, -1, 84, 14, Color("#0b1530"))
	_logo.draw_string(f, c + Vector2(-w / 2, 52), t190, HORIZONTAL_ALIGNMENT_LEFT, -1, 84, Color.WHITE)
	var title := "COMANDO"
	var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	var tp := Vector2(c.x - tw / 2, c.y + 230 - bob)
	_logo.draw_string_outline(f, tp + Vector2(0, 8), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, 22, Color(0, 0, 0, 0.4))
	_logo.draw_string_outline(f, tp, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, 22, Color("#0b1530"))
	_logo.draw_string(f, tp, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, Color("#ffd447"))
	var sub := "POLÍCIA EM AÇÃO"
	var sw := f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_logo.draw_string_outline(f, Vector2(c.x - sw / 2, tp.y + 46), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color("#0b1530"))
	_logo.draw_string(f, Vector2(c.x - sw / 2, tp.y + 46), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
