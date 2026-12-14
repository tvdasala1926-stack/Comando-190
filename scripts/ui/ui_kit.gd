class_name UiKit
extends RefCounted
## Peças de interface padronizadas (tamanhos de toque ≥ 88 px).

const BG := Color("#14213d")
const PANEL := Color("#22355e")
const CARD := Color("#2c4377")
const ACCENT := Color("#ffc83d")
const OK := Color("#3cc46a")
const BAD := Color("#ef4b3f")
const BLUE := Color("#3b7ddd")
const GREY := Color("#56627d")
const TOUCH := 88
const FONT := preload("res://assets/fonts/Fredoka.ttf")

## Caixa arredondada com "borda de baixo" mais escura (efeito de botão de jogo) e sombra.
static func style(color: Color, radius := 22, border := Color.TRANSPARENT, bw := 0, depth := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.corner_detail = 10
	s.anti_aliasing = true
	s.border_color = border
	s.set_border_width_all(bw)
	if depth > 0:
		# Contorno escuro + "degrau" embaixo: visual de botão de jogo mobile.
		s.border_color = color.darkened(0.45)
		s.set_border_width_all(3)
		s.border_width_bottom = depth + 2
	s.shadow_color = Color(0, 0, 0, 0.28)
	s.shadow_size = 6 if depth > 0 or radius >= 22 else 0
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10 + depth
	return s

## Tema global: fonte arredondada e tamanhos.
static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = 26
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.25)
	sb.set_corner_radius_all(6)
	t.set_stylebox("grabber_area", "VScrollBar", sb)
	t.set_stylebox("grabber", "VScrollBar", sb)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	return t

static func label(text: String, size := 26, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

static func icon(name: String) -> Texture2D:
	return load(AssetCatalog.icon(name))

static func button(text: String, color := ACCENT, size := 26, icon_name := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(TOUCH, TOUCH)
	b.add_theme_font_size_override("font_size", size)
	var fg := Color("#1b2540") if color.get_luminance() > 0.7 else Color.WHITE
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, fg)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.55))
	b.add_theme_color_override("icon_normal_color", fg)
	b.add_theme_color_override("icon_pressed_color", fg)
	b.add_theme_color_override("icon_hover_color", fg)
	b.add_theme_color_override("icon_focus_color", fg)
	b.add_theme_stylebox_override("normal", style(color, 22, Color.TRANSPARENT, 0, 6))
	b.add_theme_stylebox_override("hover", style(color.lightened(0.08), 22, Color.TRANSPARENT, 0, 6))
	var pressed := style(color.darkened(0.08), 22, Color.TRANSPARENT, 0, 2)
	pressed.content_margin_top = 14
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", style(GREY.darkened(0.15), 22, Color.TRANSPARENT, 0, 6))
	if icon_name != "":
		b.icon = icon(icon_name)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(size * 1.4))
	for st in ["font_outline_color"]:
		b.add_theme_color_override(st, color.darkened(0.6) if fg == Color.WHITE else Color(1, 1, 1, 0.0))
	b.add_theme_constant_override("outline_size", maxi(3, size / 6) if fg == Color.WHITE else 0)
	var gloss := Gloss.new()
	b.add_child(gloss)
	b.button_down.connect(func(): _bounce(b))
	b.pressed.connect(func(): play("click"))
	return b

## Brilho no alto do botão (parece plástico/vidro).
class Gloss extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		resized.connect(queue_redraw)
	func _draw() -> void:
		var b := get_parent() as Button
		if b == null or b.disabled:
			return
		var down := b.is_pressed()
		var r := Rect2(Vector2(7, 6), Vector2(size.x - 14, maxf(0.0, size.y * 0.38)))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.16 if not down else 0.08)
		sb.set_corner_radius_all(int(minf(16.0, r.size.y / 2.0)))
		sb.corner_radius_bottom_left = 6
		sb.corner_radius_bottom_right = 6
		draw_style_box(sb, r)

## Título com contorno grosso (estilo jogo).
static func title(text: String, size := 40, color := ACCENT) -> Label:
	var l := label(text, size, color)
	l.add_theme_color_override("font_outline_color", Color("#0b1530"))
	l.add_theme_constant_override("outline_size", maxi(6, size / 5))
	l.add_theme_constant_override("shadow_offset_y", 4)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	return l

## Pequeno "pulo" ao tocar.
static func _bounce(c: Control) -> void:
	c.pivot_offset = c.size / 2.0
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(0.93, 0.93), 0.06)
	tw.tween_property(c, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Toca um efeito pelo autoload Sfx (se existir).
static func play(name: String) -> void:
	var ml := Engine.get_main_loop()
	if ml is SceneTree and ml.root.has_node("Sfx"):
		ml.root.get_node("Sfx").play(name)

## Folha (painel) que sobe de baixo, com fundo escurecido.
static func sheet_style() -> StyleBoxFlat:
	var s := style(PANEL, 38, Color("#4a6bb5"), 4)
	s.corner_radius_bottom_left = 0
	s.corner_radius_bottom_right = 0
	s.shadow_size = 18
	s.shadow_offset = Vector2(0, -4)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 22
	return s

static func slide_in(c: Control) -> void:
	var y := c.position.y
	c.position.y = y + 120
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "position:y", y, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.15)

static func money(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + "$ " + s + out

## Margens seguras (entalhe/câmera) convertidas para o tamanho do viewport.
static func safe_margins(vp: Viewport) -> Dictionary:
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	var vs := vp.get_visible_rect().size
	if not OS.has_feature("mobile") or win.x <= 0 or safe.size.x <= 0:
		return {"top": 0.0, "bottom": 0.0}
	var k := vs.y / float(win.y)
	var limit := vs.y * 0.08
	return {"top": clampf(safe.position.y * k, 0.0, limit), "bottom": clampf((win.y - safe.end.y) * k, 0.0, limit)}
