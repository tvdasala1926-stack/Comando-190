class_name SettingsPanel
extends ManagePanel
## Ajustes: liga/desliga música e efeitos sonoros.

func _title() -> String:
	return "Ajustes"

func _build() -> void:
	var sfx = get_node("/root/Sfx")
	info_l.text = "Sons e música do jogo."
	card("Música", "Trilha de fundo", "Ligada" if sfx.music_on else "Desligada", true,
		func(): sfx.set_music(not sfx.music_on); refresh())
	card("Efeitos sonoros", "Sirene, buzina, cliques, briga", "Ligados" if sfx.sound_on else "Desligados", true,
		func(): sfx.set_sound(not sfx.sound_on); refresh())
