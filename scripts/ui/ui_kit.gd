class_name UiKit
extends RefCounted
## Peças de interface padronizadas (tamanhos de toque ≥ 88 px).

const BG := Color("#14213d")
const PANEL := Color("#1f2f52")
const ACCENT := Color("#f2c230")
const OK := Color("#3fbf5f")
const BAD := Color("#e0392f")
const TOUCH := 88

static func style(color: Color, radius := 18, border := Color.TRANSPARENT, bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

static func label(text: String, size := 26, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func button(text: String, color := ACCENT, size := 26) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(TOUCH, TOUCH)
	b.add_theme_font_size_override("font_size", size)
	var fg := Color("#14213d") if color.get_luminance() > 0.5 else Color.WHITE
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, fg)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.5))
	b.add_theme_stylebox_override("normal", style(color))
	b.add_theme_stylebox_override("hover", style(color.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", style(color.darkened(0.2)))
	b.add_theme_stylebox_override("focus", style(color))
	b.add_theme_stylebox_override("disabled", style(Color(0.35, 0.38, 0.45)))
	return b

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
