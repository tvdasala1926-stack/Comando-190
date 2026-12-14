extends Control
## Ficha da ocorrência: o que precisa, quem está livre, quem enviar e a chance.

var uid := 0
var sent := {}
var _occ: Dictionary = {}
var _title: Label
var _place: Label
var _time: Label
var _rows: VBoxContainer
var _chance: Label
var _error: Label
var _counts := {}   # code -> Label
var _frees := {}    # code -> Label (livres, atualiza sozinho)
var _call: Label
var _chase_b: Button
var _chip: Label
var _sheet: PanelContainer
var _reinf_box: PanelContainer
var _reinf_l: Label
var _reinf_b: Button
var borrow := {}            # reforço aceito: code -> quantidade
var _reward: Label
var _bar: ProgressBar
const SIZE_NAMES := {"P": "PEQUENA", "M": "MÉDIA", "G": "GRANDE", "Gig": "GIGANTE"}
signal chase_started(uid: int)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.gui_input.connect(func(e): if e is InputEventScreenTouch and e.pressed: close())
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiKit.sheet_style())
	add_child(sheet)
	_sheet = sheet
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.anchor_top = 0.3
	sheet.offset_top = 0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	sheet.add_child(v)
	_title = UiKit.label("", 34, UiKit.ACCENT)
	v.add_child(_title)
	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", 12)
	v.add_child(info)
	_chip = UiKit.label("", 18, Color.WHITE)
	_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chip.custom_minimum_size = Vector2(130, 36)
	info.add_child(_chip)
	_reward = UiKit.label("", 24, Color("#ffd447"))
	_reward.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(_reward)
	_place = UiKit.label("", 24)
	v.add_child(_place)
	_time = UiKit.label("", 26)
	v.add_child(_time)
	var cp := PanelContainer.new()
	var cs := UiKit.style(Color(0, 0, 0, 0.28), 20)
	cs.shadow_size = 0
	cp.add_theme_stylebox_override("panel", cs)
	v.add_child(cp)
	var ch := HBoxContainer.new()
	cp.add_child(ch)
	var phone := TextureRect.new()
	phone.texture = UiKit.icon("information")
	phone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	phone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	phone.custom_minimum_size = Vector2(34, 34)
	phone.modulate = UiKit.ACCENT
	ch.add_child(phone)
	_call = UiKit.label("", 21, Color(1, 1, 1, 0.9))
	_call.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_call.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch.add_child(_call)
	var head := HBoxContainer.new()
	for t in [["Unidade", 220], ["Precisa", 90], ["Livres", 90], ["Enviar", 0]]:
		var l := UiKit.label(t[0], 20, Color(1, 1, 1, 0.6))
		l.custom_minimum_size.x = t[1]
		head.add_child(l)
	v.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	_reinf_box = PanelContainer.new()
	var rs := UiKit.style(Color("#6b4e12"), 20, UiKit.ACCENT, 2)
	rs.content_margin_left = 14
	rs.content_margin_right = 10
	rs.content_margin_top = 8
	rs.content_margin_bottom = 8
	_reinf_box.add_theme_stylebox_override("panel", rs)
	v.add_child(_reinf_box)
	var rh := HBoxContainer.new()
	_reinf_box.add_child(rh)
	_reinf_l = UiKit.label("", 20)
	_reinf_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reinf_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(_reinf_l)
	_reinf_b = UiKit.button("Aceitar", UiKit.ACCENT, 22)
	_reinf_b.custom_minimum_size.x = 150
	_reinf_b.pressed.connect(_toggle_reinforce)
	rh.add_child(_reinf_b)
	_chance = UiKit.label("", 30)
	v.add_child(_chance)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 22
	_bar.max_value = 100
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.35)
	bg.set_corner_radius_all(11)
	_bar.add_theme_stylebox_override("background", bg)
	v.add_child(_bar)
	_error = UiKit.label("", 24, UiKit.BAD)
	v.add_child(_error)
	var actions := HBoxContainer.new()
	v.add_child(actions)
	var close_b := UiKit.button("Fechar", UiKit.GREY)
	close_b.pressed.connect(close)
	actions.add_child(close_b)
	_chase_b = UiKit.button("PERSEGUIR VOCÊ MESMO!", UiKit.BAD, 26)
	_chase_b.pressed.connect(_chase)
	v.add_child(_chase_b)
	v.move_child(_chase_b, actions.get_index())
	var prank_b := UiKit.button("É trote!", Color("#f07b2c"), 24)
	prank_b.pressed.connect(_prank)
	actions.add_child(prank_b)
	var min_b := UiKit.button("Mínimo", UiKit.BLUE)
	min_b.pressed.connect(press_minimum)
	actions.add_child(min_b)
	var send_b := UiKit.button("ENVIAR", UiKit.OK)
	send_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	send_b.pressed.connect(_send)
	actions.add_child(send_b)

func open(p_uid: int) -> void:
	var o := Game.state.find_active(p_uid)
	if o.is_empty() or o.dispatched:
		return
	uid = p_uid
	sent = {}
	borrow = {}
	_occ = Game.data.occurrence(o.occ_id)
	_title.text = _occ.name
	_chip.text = SIZE_NAMES.get(_occ.size, "")
	var cs := StyleBoxFlat.new()
	cs.bg_color = Balloon.SIZE_COLORS.get(_occ.size, Color.ORANGE)
	cs.set_corner_radius_all(18)
	_chip.add_theme_stylebox_override("normal", cs)
	var mult: float = Game.state.reputations[o.city_id].reward_multiplier()
	_reward.text = "Paga até %s  ·  +%d XP" % [UiKit.money(int(round(_occ.reward_money * mult))), _occ.reward_xp]
	_place.text = "📍 %s" % o.location.name
	_call.text = "Ligação 190: \"%s\"" % o.get("call", "")
	_error.text = ""
	_build_rows()
	_update()
	_chase_b.visible = Game.state.can_chase(uid)
	visible = true
	_sheet.modulate.a = 0.0
	create_tween().tween_property(_sheet, "modulate:a", 1.0, 0.18)

func close() -> void:
	visible = false
	uid = 0

func press_minimum() -> void:
	var free := _free()
	sent = {}
	borrow = {}
	for code in _occ.required:
		sent[code] = mini(int(_occ.required[code]), int(free.get(code, 0)))
	_update()

func chance_text() -> String:
	return _chance.text

func _free() -> Dictionary:
	var o := Game.state.find_active(uid)
	if o.is_empty():
		return {}
	return Game.state.stations[o.city_id].free_counts(int(Game.now()))

func _codes() -> Array:
	var codes: Array = []
	for u in Game.data.units:
		if u.kind == "k9":
			continue
		if _occ.required.has(u.code) or _free().get(u.code, 0) > 0:
			codes.append(u.code)
	return codes

func _build_rows() -> void:
	for c in _rows.get_children():
		c.queue_free()
	_counts.clear()
	_frees.clear()
	var free := _free()
	for code in _codes():
		var r := HBoxContainer.new()
		var name_l := UiKit.label(Game.data.unit(code).name, 24)
		name_l.custom_minimum_size.x = 220
		r.add_child(name_l)
		var need := int(_occ.required.get(code, 0))
		var need_l := UiKit.label(str(need) if need > 0 else "—", 26)
		need_l.custom_minimum_size.x = 90
		r.add_child(need_l)
		var have := int(free.get(code, 0))
		var free_l := UiKit.label(str(have), 26, UiKit.OK if have >= need else UiKit.BAD)
		free_l.custom_minimum_size.x = 90
		r.add_child(free_l)
		_frees[code] = free_l
		var minus := UiKit.button("−", Color("#4a5670"))
		minus.pressed.connect(func(): _bump(code, -1))
		r.add_child(minus)
		var cnt := UiKit.label("0", 28)
		cnt.custom_minimum_size.x = 50
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r.add_child(cnt)
		_counts[code] = cnt
		var plus := UiKit.button("+", Color("#4a5670"))
		plus.pressed.connect(func(): _bump(code, 1))
		r.add_child(plus)
		_rows.add_child(r)

func _bump(code: String, d: int) -> void:
	var have := int(_free().get(code, 0))
	sent[code] = clampi(int(sent.get(code, 0)) + d, 0, have)
	borrow = {}
	_update()

func _update() -> void:
	for code in _counts:
		_counts[code].text = str(sent.get(code, 0)) + ("+%d" % borrow[code] if borrow.get(code, 0) > 0 else "")
	var all := sent.duplicate()
	for code in borrow:
		all[code] = int(all.get(code, 0)) + int(borrow[code])
	_update_reinforce()
	var ch := DispatchRules.success_chance(_occ.required, all)
	var o := Game.state.find_active(uid)
	if not o.is_empty():
		ch = minf(1.0, ch + _best_rank_bonus(o))
	_chance.text = "Chance de sucesso: %d%%" % int(round(ch * 100))
	var col := UiKit.OK if ch >= 1.0 else (UiKit.ACCENT if ch >= 0.7 else (Color("#f07b2c") if ch > 0.2 else UiKit.BAD))
	_chance.add_theme_color_override("font_color", col)
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(11)
	_bar.add_theme_stylebox_override("fill", fill)
	if is_inside_tree():
		create_tween().tween_property(_bar, "value", ch * 100.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_bar.value = ch * 100.0

## Caixa de reforço: aparece quando falta gente e outra cidade sua tem livre.
func _update_reinforce() -> void:
	var offer: Dictionary = Game.state.reinforce_offer(uid, sent, Game.now()) if uid != 0 else {}
	if not borrow.is_empty():
		_reinf_box.visible = true
		_reinf_l.text = "Reforço aceito: %s vêm de outra cidade (demora +30%%)." % _describe(borrow)
		_reinf_b.text = "Cancelar"
		return
	_reinf_box.visible = not offer.is_empty()
	if offer.is_empty():
		return
	_reinf_l.text = "Faltam unidades. Pedir reforço de outras cidades? %s (demora +30%%)" % _describe(offer)
	_reinf_b.text = "Aceitar"

func _describe(d: Dictionary) -> String:
	var parts := []
	for code in d:
		parts.append("%d %s" % [d[code], Game.data.unit(code).name])
	return ", ".join(parts)

func _toggle_reinforce() -> void:
	if borrow.is_empty():
		borrow = Game.state.reinforce_offer(uid, sent, Game.now())
		UiKit.play("radio")
	else:
		borrow = {}
	_update()

func _process(_d: float) -> void:
	if not visible:
		return
	var o := Game.state.find_active(uid)
	if o.is_empty() or o.dispatched:
		close()
		return
	_time.text = "⏱ %d s para atender" % int(ceil(maxf(0.0, o.expires_at - Game.now())))
	var free := _free()
	for code in _frees:
		var have := int(free.get(code, 0))
		_frees[code].text = str(have)
		_frees[code].add_theme_color_override("font_color", UiKit.OK if have >= int(_occ.required.get(code, 0)) else UiKit.BAD)

func _prank() -> void:
	var ev := Game.state.mark_prank(uid)
	for e in ev:
		Game.game_event.emit(e)
	Game.act("", "coins" if not ev.is_empty() and ev[0].type == "prank_spotted" else "error")
	close()

func _send() -> void:
	var n := _count_units()
	var why: String = Game.act(Game.state.dispatch(uid, sent, Game.now(), borrow), "siren")
	if why != "":
		_error.text = why
	else:
		UiKit.play("horn")
		Game.game_event.emit({"type": "dispatched", "uid": uid, "city_id": Game.current_city, "units": n, "reinforce": not borrow.is_empty(), "occ_id": _occ.id})
		close()

func _count_units() -> int:
	var t := 0
	for c in sent:
		t += int(sent[c])
	for c in borrow:
		t += int(borrow[c])
	return t

## Estimativa do bônus de patente: os menos cansados vão primeiro.
func _best_rank_bonus(o: Dictionary) -> float:
	var st: Station = Game.state.stations[o.city_id]
	var order := st.units.duplicate()
	order.sort_custom(func(a, b): return a.fatigue < b.fatigue)
	var now := int(Game.now())
	var ids: Array = []
	for code in sent:
		var left := int(sent[code])
		for u in order:
			if left > 0 and u.code == code and u.busy_until <= now and u.fatigue < Station.EXHAUSTED:
				ids.append(u.id)
				left -= 1
	return st.rank_bonus(ids)

## Envia a equipe escolhida (ou o mínimo livre) e abre o minijogo.
func _chase() -> void:
	if sent.is_empty() or sent.values().all(func(n): return n == 0):
		press_minimum()
	var id := uid
	var why: String = Game.act(Game.state.dispatch(uid, sent, Game.now(), borrow), "siren")
	if why != "":
		_error.text = why
		return
	close()
	chase_started.emit(id)
