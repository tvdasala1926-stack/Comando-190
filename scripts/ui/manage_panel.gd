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
	title_l = UiKit.label(_title(), 36, UiKit.ACCENT)
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_l)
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

## Cartão padrão: título, linha de detalhe e um botão à direita.
func card(title: String, detail: String, btn_text: String, enabled: bool, on_press: Callable) -> Button:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.style(UiKit.CARD, 24))
	list.add_child(p)
	var h := HBoxContainer.new()
	p.add_child(h)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tv)
	var tl := UiKit.label(title, 28)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(tl)
	var d := UiKit.label(detail, 20, Color(1, 1, 1, 0.7))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(d)
	var b := UiKit.button(btn_text, UiKit.OK if enabled else UiKit.GREY, 22)
	b.custom_minimum_size.x = 230
	b.disabled = not enabled
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(on_press)
	h.add_child(b)
	return b

func station() -> Station:
	return Game.state.stations.get(Game.current_city)

func no_station_notice() -> bool:
	if station() != null:
		return false
	info_l.text = "Você ainda não tem delegacia em %s. Abra uma no painel Cidades." % Game.data.city(Game.current_city).name
	return true
