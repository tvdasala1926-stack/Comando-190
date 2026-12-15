extends Node
## Tela principal: mapa + interface. Liga sinais entre mapa, HUD e painéis.

const TopBar := preload("res://scenes/hud/top_bar.tscn")
const Banner := preload("res://scenes/hud/banner.tscn")
const BottomNav := preload("res://scenes/hud/bottom_nav.tscn")
const OccPanel := preload("res://scenes/panels/occurrence_panel.tscn")

@onready var map: CityMap = $CityMap
@onready var ui: CanvasLayer = $UI

var top_bar
var banner
var bottom_nav
var occ_panel
var panels := {}
var flagrante: FlagranteGame
var celebrate: Celebration
var radio: RadioFeed
var news: NewsPopup
var daily: DailyPopup
var title_screen: TitleScreen
var cutscene: CityCutscene
var chase: ChaseGame       # id -> painel de gestão (Task 11)

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#2b3a2e"))
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -1
	add_child(bg_layer)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsh := Shader.new()
	bsh.code = """shader_type canvas_item;
void fragment() {
	vec3 top = vec3(0.36, 0.62, 0.42);
	vec3 bot = vec3(0.18, 0.40, 0.30);
	vec3 c = mix(top, bot, UV.y);
	float stripe = step(0.5, fract((UV.x * 0.5625 + UV.y) * 18.0));
	c *= 1.0 - stripe * 0.05;
	COLOR = vec4(c, 1.0);
}"""
	var bmat := ShaderMaterial.new()
	bmat.shader = bsh
	bg.material = bmat
	bg_layer.add_child(bg)
	var root := Control.new()
	root.theme = UiKit.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var safe := UiKit.safe_margins(get_viewport())
	var vig := ColorRect.new()
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5);
	d.x *= 0.8;
	float v = smoothstep(0.32, 0.75, length(d));
	COLOR = vec4(0.02, 0.03, 0.1, v * 0.55);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	vig.material = mat
	root.add_child(vig)
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := VBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var pad := ColorRect.new()
	pad.color = UiKit.BG
	pad.custom_minimum_size.y = safe.top
	top.add_child(pad)
	top_bar = TopBar.instantiate()
	top.add_child(top_bar)
	var k9 := K9Bar.new()
	top.add_child(k9)
	banner = Banner.instantiate()
	top.add_child(banner)

	var bottom := VBoxContainer.new()
	root.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var rm := MarginContainer.new()
	rm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		rm.add_theme_constant_override("margin_" + side, 14)
	rm.add_theme_constant_override("margin_bottom", 8)
	radio = RadioFeed.new()
	rm.add_child(radio)
	bottom.add_child(rm)
	bottom_nav = BottomNav.instantiate()
	bottom.add_child(bottom_nav)
	var pad2 := ColorRect.new()
	pad2.color = UiKit.BG
	pad2.custom_minimum_size.y = safe.bottom
	bottom.add_child(pad2)

	occ_panel = OccPanel.instantiate()
	root.add_child(occ_panel)
	for id in ["team", "fleet", "station", "ranking", "cities"]:
		var p = load("res://scenes/panels/%s_panel.tscn" % id).instantiate()
		root.add_child(p)
		panels[id] = p
	panels.cities.city_chosen.connect(go_to_city)
	panels.cities.gate_started.connect(_on_gate_started)
	var mp := MissionsPanel.new()
	root.add_child(mp)
	panels["missions"] = mp
	var sp := SettingsPanel.new()
	root.add_child(sp)
	panels["settings"] = sp
	top_bar.settings_pressed.connect(func(): open_panel("settings"))

	flagrante = FlagranteGame.new()
	root.add_child(flagrante)
	chase = ChaseGame.new()
	root.add_child(chase)
	occ_panel.chase_started.connect(func(id): chase.start(id))
	Game.game_event.connect(_on_minigame_event)

	var tut := Tutorial.new()
	tut.main = self
	root.add_child(tut)
	tut.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tut.anchor_left = 0.0
	tut.anchor_right = 1.0
	tut.offset_left = 16
	tut.offset_right = -16
	tut.offset_bottom = -150 - safe.bottom
	tut.grow_vertical = Control.GROW_DIRECTION_BEGIN

	top_bar.city_step.connect(_on_city_step)
	banner.occurrence_tapped.connect(_on_banner)
	bottom_nav.nav.connect(open_panel)
	map.balloon_tapped.connect(func(uid): occ_panel.open(uid))
	Game.state_changed.connect(_refresh)
	Game.game_event.connect(banner.push_event)
	Game.game_event.connect(_on_fx_event)
	celebrate = Celebration.new()
	root.add_child(celebrate)
	news = NewsPopup.new()
	root.add_child(news)
	daily = DailyPopup.new()
	root.add_child(daily)
	cutscene = CityCutscene.new()
	root.add_child(cutscene)

	map.show_city(Game.current_city)
	_refresh()
	if Game.state.stations.is_empty():
		open_panel("cities")
	title_screen = TitleScreen.new()
	root.add_child(title_screen)
	title_screen.closed.connect(func():
		if Game.state.tutorial_step >= Tutorial.DONE:
			daily.try_open())
	for ev in Game.pending_events:
		banner.push_event(ev)
	Game.pending_events.clear()

func _refresh() -> void:
	top_bar.refresh()
	for p in panels.values():
		if p.visible and p.has_method("refresh"):
			p.refresh()

func go_to_city(city_id: int, anim := true) -> void:
	var first := Game.state.mark_visited(city_id)
	if not anim or (city_id == Game.current_city and not first):
		_switch_city(city_id)
		return
	cutscene.play(city_id, first, func(): _switch_city(city_id))
	if first:
		Game.save()

func _switch_city(city_id: int) -> void:
	Game.current_city = city_id
	map.show_city(city_id)
	_refresh()

func _on_gate_started(uid: int) -> void:
	var o := Game.state.find_active(uid)
	if o.is_empty():
		return
	if int(o.city_id) != Game.current_city:
		_switch_city(int(o.city_id))
	map.focus_occurrence(uid)

func _on_city_step(dir: int) -> void:
	var ids: Array = Game.state.stations.keys()
	if ids.is_empty():
		return
	ids.sort()
	var i := ids.find(Game.current_city)
	go_to_city(ids[(i + dir + ids.size()) % ids.size()] if i >= 0 else ids[0])

func _on_banner(ev: Dictionary) -> void:
	if ev.city_id != Game.current_city:
		_switch_city(ev.city_id)
	map.focus_occurrence(ev.uid)

func open_panel(id: String) -> void:
	for p in panels.values():
		p.visible = false
	if panels.has(id):
		panels[id].open()

func _on_minigame_event(ev: Dictionary) -> void:
	if ev.type != "flagrante" or ev.city_id != Game.current_city:
		return
	if chase.visible or flagrante.visible or occ_panel.visible:
		Game.state.resolve_flagrante(ev.uid, false)
		return
	flagrante.start(ev.uid)

func _on_fx_event(ev: Dictionary) -> void:
	match ev.type:
		"success", "failure":
			map.show_result(ev)
		"level_up":
			celebrate.show_text("NÍVEL %d!" % int(ev.get("level", Game.state.level)), Color("#ffd447"))
		"promoted":
			celebrate.show_text("PROMOÇÃO!", Color("#7fd6ff"), false)
		"rival_defeat":
			celebrate.show_text("VOCÊ É O Nº 1!", Color("#ffd447"))
		"press":
			news.show_news(ev)
		"daily":
			celebrate.show_text("+" + UiKit.money(ev.money), Color("#ffd447"))
		"gate_done":
			celebrate.show_text("CIDADE LIBERADA!", Color("#7dff8a"))
