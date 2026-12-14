extends "res://tests/test_case.gd"

func test_todos_os_sons_existem() -> void:
	var sfx = Engine.get_main_loop().root.get_node("Sfx")
	var names: Array = AssetCatalog.SOUNDS.keys() + sfx.EXTRA.keys()
	for n in names:
		assert_true(ResourceLoader.exists(sfx.path_for(n)), n)
	assert_true(ResourceLoader.exists("res://assets/sfx/music.ogg"))
	assert_true(ResourceLoader.exists("res://assets/sfx/engine.ogg"))

func test_desligar_som_salva() -> void:
	var sfx = Engine.get_main_loop().root.get_node("Sfx")
	var before: bool = sfx.sound_on
	sfx.set_sound(false)
	assert_eq(sfx.sound_on, false)
	sfx.play("click")
	sfx.set_sound(before)
	assert_true(FileAccess.file_exists(sfx.SETTINGS_PATH))
