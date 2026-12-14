class_name SettingsPanel
extends ManagePanel
## Ajustes: liga/desliga música e efeitos sonoros.

func _title() -> String:
	return "Ajustes e visual"

func _build() -> void:
	_chief_card()
	var sfx = get_node("/root/Sfx")
	info_l.text = "Sons e música do jogo."
	card("Música", "Trilha de fundo", "Ligada" if sfx.music_on else "Desligada", true,
		func(): sfx.set_music(not sfx.music_on); refresh(), CardArt.new("music", "settings"))
	card("Efeitos sonoros", "Sirene, buzina, cliques, briga", "Ligados" if sfx.sound_on else "Desligados", true,
		func(): sfx.set_sound(not sfx.sound_on); refresh(), CardArt.new("sound", "settings"))

	var nt = get_node("/root/Notifier")
	card("Notificações no celular", "Avisa quando a equipe volta e quando a cidade precisa de você", "Ligadas" if nt.enabled else "Desligadas", true,
		func(): nt.set_enabled(not nt.enabled); refresh(), CardArt.new("bell", "settings"))
	_shop("paint", "Pintura das viaturas")
	_shop("uniform", "Uniforme da sua delegacia")

func _shop(kind: String, title: String) -> void:
	list.add_child(UiKit.label(title, 28, UiKit.ACCENT))
	var cz: Cosmetics = Game.state.cosmetics
	var t := Cosmetics.table(kind)
	for id in t:
		var it: Dictionary = t[id]
		var owned := cz.is_owned(kind, id)
		var using: bool = (cz.paint if kind == "paint" else cz.uniform) == id
		var txt := "Em uso" if using else ("Usar" if owned else UiKit.money(it.price))
		var ok := not using and (owned or Game.state.money >= int(it.price))
		var b := card(it.name, "Grátis" if it.price == 0 else ("Comprado" if owned else "Comprar e usar"), txt, ok, func():
			Game.act(Game.state.use_cosmetic(kind, id), "coins2")
			refresh(), _cos_art(kind, it.color))

func _cos_art(kind: String, col: Color) -> CardArt:
	var a := CardArt.new("V" if kind == "paint" else "P", "vehicle" if kind == "paint" else "police")
	a.tint = col
	return a

## Seu delegado: rosto e nome.
func _chief_card() -> void:
	list.add_child(UiKit.label("Seu delegado", 28, UiKit.ACCENT))
	var ch: Chief = Game.state.chief
	var p := PanelContainer.new()
	var st := UiKit.style(UiKit.CARD, 26)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", st)
	list.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var face := RivalFaces.new()
	face.is_player = true
	face.custom_minimum_size = Vector2(150, 150)
	h.add_child(face)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	h.add_child(v)
	var name_e := LineEdit.new()
	name_e.text = ch.name
	name_e.max_length = 20
	name_e.placeholder_text = "Nome do delegado"
	name_e.add_theme_font_size_override("font_size", 26)
	name_e.custom_minimum_size.y = 64
	name_e.text_submitted.connect(func(t): ch.set_name(t); Game.act("", ""))
	name_e.focus_exited.connect(func(): ch.set_name(name_e.text); Game.act("", ""))
	v.add_child(name_e)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for it in [["Pele", "skin"], ["Cabelo", "hair"], ["Homem/Mulher" , "female"], ["Bigode", "mustache"]]:
		var part: String = it[1]
		var b := UiKit.button(it[0], UiKit.BLUE, 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 60
		b.pressed.connect(func(): ch.cycle(part); face.queue_redraw(); Game.act("", ""))
		g.add_child(b)
