class_name UnitsPanel
extends ManagePanel
## Lista de compra de unidades de um tipo (policiais ou veículos).

var kind := "police"
var buy_buttons := {}

func _build() -> void:
	buy_buttons.clear()
	if no_station_notice():
		return
	var st := station()
	var now := int(Game.now())
	var free := st.free_counts(now)
	if kind == "police":
		info_l.text = "Alojamento: %d / %d vagas" % [st.count_kind("police", Game.data), st.police_capacity(Game.data)]
		if int(st.upgrades.get("canil", 0)) > 0:
			info_l.text += "  •  Canil: %d / %d cães" % [st.count_kind("k9", Game.data), int(st.upgrades.canil) * Game.data.upgrade("canil").effect_per_level]
	else:
		info_l.text = "Garagem: %d / %d vagas" % [st.count_kind("vehicle", Game.data), st.vehicle_capacity(Game.data)]
	for u in Game.data.units:
		if u.kind != kind and not (kind == "police" and u.kind == "k9"):
			continue
		var why := st.can_buy(u.code, Game.state.money, Game.state.level, Game.data)
		var detail := "%s  •  tem %d  •  livres %d" % [UiKit.money(u.price), st.count_code(u.code), free.get(u.code, 0)]
		if u.kind == "vehicle":
			detail += "\nVelocidade %.1fx" % u.speed
		var code: String = u.code
		buy_buttons[code] = card(u.name, detail, "Comprar" if why == "" else why, why == "", func(): _buy(code), CardArt.new(code, u.kind))

func _buy(code: String) -> void:
	Game.act(Game.state.buy_unit(Game.current_city, code), "coins")
	refresh()
