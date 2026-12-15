extends SceneTree
## Tira capturas de tela para conferência: godot --path . --script res://tools/shot.gd -- <cidade> <saida.png> [largura altura]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var city := int(a[0]) if a.size() > 0 else 1
	var out := a[1] if a.size() > 1 else "/tmp/shot.png"
	if a.size() > 3:
		root.size = Vector2i(int(a[2]), int(a[3]))
	await process_frame
	var game = root.get_node("Game")
	var gs := GameState.new(game.data, 5)
	gs.reset_clock(Time.get_unix_time_from_system())
	gs.money = 999999999
	gs.level = 99
	gs.open_station(city)
	var occs: Array = game.data.occurrences_for_city(city)
	for i in mini(3, occs.size()):
		gs.spawn_now(city, occs[occs.size() - 1 - i].id, Time.get_unix_time_from_system())
	gs.dispatch(gs.active[0].uid, {"P": 2, "V": 1}, Time.get_unix_time_from_system())
	game.state = gs
	game.current_city = city
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	var mode: String = a[4] if a.size() > 4 else ""
	if mode == "title" or mode == "form":
		if mode == "form":
			main.title_screen._on_play()
		for i in 30:
			await process_frame
	else:
		main.title_screen.visible = false
	if a.size() > 4 and a[4] == "flag":
		main.flagrante.start(gs.active[0].uid)
	elif a.size() > 4 and a[4] == "chase":
		main.chase.start(gs.active[0].uid)
		for i in 60:
			await process_frame
	elif a.size() > 4 and a[4] == "occ":
		main.occ_panel.open(gs.active[1].uid)
		main.occ_panel.press_minimum()
	elif a.size() > 4 and a[4] == "fx":
		var o: Dictionary = gs.active[1]
		main._on_fx_event({"type": "success", "uid": o.uid, "city_id": city, "money": 1409, "xp": 30})
		main._on_fx_event({"type": "level_up", "level": 12})
		for i in 12:
			await process_frame
	elif a.size() > 4 and a[4].begins_with("cut"):
		# cut1 = cutscene completa; cutq = transição rápida
		main.cutscene.play(city, a[4] != "cutq", func(): pass)
		print("cut start")
		for i in (8 if a[4] == "cutq" else 50):
			await process_frame
		print("cut t=", main.cutscene._t)
		root.get_texture().get_image().save_png(out)
		quit()
		return
	elif a.size() > 4 and a[4] == "gates":
		gs.require_gates = true
		gs.start_gate(city + 1, Time.get_unix_time_from_system())
		main.open_panel("cities")
	elif a.size() > 4 and a[4] != "":
		main.open_panel(a[4])
	for i in (0 if a.size() > 4 and a[4] == "fx" else 40):
		await process_frame
	root.get_texture().get_image().save_png(out)
	quit()
