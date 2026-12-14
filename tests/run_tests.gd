extends SceneTree
## Executor de testes: godot --headless --path . --script res://tests/run_tests.gd [-- filtro]

func _initialize() -> void:
	# Espera um quadro para os autoloads ficarem prontos.
	await process_frame
	var filter := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		filter = args[0]
	var passed := 0
	var failed := 0
	var dir := DirAccess.open("res://tests")
	var files: Array[String] = []
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd") and f != "test_case.gd":
			files.append(f)
	files.sort()
	for f in files:
		if filter != "" and not f.contains(filter):
			continue
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			failed += 1
			print("FAIL %s (não compilou)" % f)
			continue
		for m in script.get_script_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			var inst = script.new()
			if inst.has_method("before_each"):
				inst.before_each()
			inst.call(name)
			if inst.has_method("after_each"):
				inst.after_each()
			if inst.failures.is_empty():
				passed += 1
				print("PASS %s::%s" % [f, name])
			else:
				failed += 1
				print("FAIL %s::%s" % [f, name])
				for msg in inst.failures:
					print("     " + msg)
	print("%d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
