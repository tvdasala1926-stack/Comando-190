class_name ManagePanel
extends Control
## Base dos painéis de gestão: fundo escuro, folha com título, lista rolável e Fechar.

var title_l: Label
var _sheet: PanelContainer
var info_l: Label
var list: VBoxContainer

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiKit.sheet_style())
	add_child(sheet)
	_sheet = sheet
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.anchor_top = 0.12
	sheet.offset_top = 0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	sheet.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var ribbon := PanelContainer.new()
	var rs := UiKit.style(Color("#2f5fb3"), 24, Color("#0b1530"), 3)
	rs.content_margin_left = 22
	rs.content_margin_right = 22
	rs.content_margin_top = 6
	rs.content_margin_bottom = 8
	ribbon.add_theme_stylebox_override("panel", rs)
	ribbon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(ribbon)
	title_l = UiKit.title(_title(), 40, Color.WHITE)
	ribbon.add_child(title_l)
	head.add_theme_constant_override("separation", 12)
	var close_b := UiKit.button("", UiKit.BAD, 26, "cross")
	close_b.pressed.connect(func(): visible = false; UiKit.play("close"))
	head.add_child(close_b)
	info_l = UiKit.label("", 24, Color(1, 1, 1, 0.8))
	info_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info_l)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

func _title() -> String:
	return ""

func open() -> void:
	visible = true
	UiKit.play("open")
	refresh()
	UiKit.slide_in(_sheet)

func refresh() -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	_build()

func _build() -> void:
	pass

## Cartão padrão: ilustração, título, detalhe, nível em bolinhas e botão à direita.
func card(title: String, detail: String, btn_text: String, enabled: bool, on_press: Callable, art: CardArt = null, pips := Vector2i(-1, -1)) -> Button:
	var p := PanelContainer.new()
	var st := UiKit.style(UiKit.CARD, 26)
	st.border_color = (CardArt.BG.get(art.group, UiKit.CARD) as Color).lightened(0.2) if art != null else UiKit.CARD.lightened(0.1)
	st.border_width_left = 8
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", st)
	list.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	if art != null:
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(art)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 4)
	h.add_child(tv)
	var tl := UiKit.label(title, 27)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(tl)
	var d := UiKit.label(detail, 19, Color(1, 1, 1, 0.7))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(d)
	if pips.y > 0:
		tv.add_child(_pips(pips.x, pips.y))
	var b := UiKit.button(btn_text, UiKit.OK if enabled else UiKit.GREY, 21)
	b.custom_minimum_size = Vector2(200, 76)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not enabled
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(on_press)
	h.add_child(b)
	return b

## Bolinhas de nível: cheias até o nível atual.
func _pips(lvl: int, mx: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	for i in mini(mx, 10):
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(16, 16)
		var ds := StyleBoxFlat.new()
		ds.set_corner_radius_all(8)
		ds.bg_color = UiKit.ACCENT if i < lvl else Color(0, 0, 0, 0.3)
		ds.border_color = Color(1, 1, 1, 0.15)
		ds.set_border_width_all(1)
		dot.add_theme_stylebox_override("panel", ds)
		row.add_child(dot)
	return row

func station() -> Station:
	return Game.state.stations.get(Game.current_city)

func no_station_notice() -> bool:
	if station() != null:
		return false
	info_l.text = "Você ainda não tem delegacia em %s. Abra uma no painel Cidades." % Game.data.city(Game.current_city).name
	return true
