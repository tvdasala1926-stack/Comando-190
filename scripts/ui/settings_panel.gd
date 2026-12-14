class_name SettingsPanel
extends ManagePanel
## Ajustes: liga/desliga música e efeitos sonoros.

func _title() -> String:
	return "Ajustes e visual"

func _build() -> void:
	var sfx = get_node("/root/Sfx")
	info_l.text = "Sons e música do jogo."
	card("Música", "Trilha de fundo", "Ligada" if sfx.music_on else "Desligada", true,
		func(): sfx.set_music(not sfx.music_on); refresh())
	card("Efeitos sonoros", "Sirene, buzina, cliques, briga", "Ligados" if sfx.sound_on else "Desligados", true,
		func(): sfx.set_sound(not sfx.sound_on); refresh())

	var nt = get_node("/root/Notifier")
	card("Notificações no celular", "Avisa quando a equipe volta e quando a cidade precisa de você", "Ligadas" if nt.enabled else "Desligadas", true,
		func(): nt.set_enabled(not nt.enabled); refresh())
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
			refresh())
		var sw := ColorRect.new()
		sw.color = it.color
		sw.custom_minimum_size = Vector2(44, 44)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.get_parent().add_child(sw)
		b.get_parent().move_child(sw, 0)
