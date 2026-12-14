extends Node
## Sons do jogo: efeitos (até 8 ao mesmo tempo), música e ruído da cidade.
## Preferências (música/sons ligados) ficam em user://settings.json.

const VOICES := 8
const SETTINGS_PATH := "user://settings.json"
const EXTRA := {
	"siren": "res://assets/sfx/siren.ogg", "horn": "res://assets/sfx/horn.ogg",
	"crowd": "res://assets/sfx/crowd.ogg", "radio": "res://assets/sfx/radio.ogg",
	"bark": "res://assets/sfx/bark.ogg",
}
const VOLUME := {"siren": -10.0, "crowd": -8.0, "horn": -9.0, "click": -6.0, "radio": -4.0}

var music_on := true
var sound_on := true
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _streams := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -12.0
	add_child(_music)
	_ambient = AudioStreamPlayer.new()
	_ambient.volume_db = -26.0
	add_child(_ambient)
	_rain = AudioStreamPlayer.new()
	_rain.volume_db = -14.0
	_rain.stream = _stream("res://assets/sfx/rain.ogg")
	add_child(_rain)
	var m := _stream("res://assets/sfx/music.ogg")
	if m:
		_music.stream = m
	var a := _stream("res://assets/sfx/engine.ogg")
	if a:
		_ambient.stream = a
	_apply()

func _stream(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(path) if ResourceLoader.exists(path) else null
	return _streams[path]

func path_for(name: String) -> String:
	if EXTRA.has(name):
		return EXTRA[name]
	return AssetCatalog.SOUNDS.get(name, "")

## Toca um efeito pelo nome. Ignora se os sons estiverem desligados.
func play(name: String, pitch_jitter := 0.05) -> void:
	if not sound_on:
		return
	var s := _stream(path_for(name))
	if s == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = s
	p.volume_db = VOLUME.get(name, -3.0)
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()

func set_music(on: bool) -> void:
	music_on = on
	_apply()
	_save_settings()

func set_sound(on: bool) -> void:
	sound_on = on
	_apply()
	_save_settings()

func _apply() -> void:
	if _music == null:
		return
	if music_on and _music.stream and not _music.playing:
		_music.play()
	elif not music_on:
		_music.stop()
	if sound_on and _ambient.stream and not _ambient.playing:
		_ambient.play()
	elif not sound_on:
		_ambient.stop()

func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(SETTINGS_PATH)) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return
	music_on = bool(j.data.get("music", true))
	sound_on = bool(j.data.get("sound", true))

func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"music": music_on, "sound": sound_on}))

func _process(_d: float) -> void:
	var game := get_node_or_null("/root/Game")
	if game == null or game.state == null or _rain == null or _rain.stream == null:
		return
	var want: bool = sound_on and game.state.is_raining(game.now())
	if want and not _rain.playing:
		_rain.play()
	elif not want and _rain.playing:
		_rain.stop()
