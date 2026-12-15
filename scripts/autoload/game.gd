extends Node
## Autoload "Game": dono do GameState, relógio, salvamento e sinais para a interface.

signal state_changed
signal game_event(ev: Dictionary)

const TICK_EVERY := 0.25
const SAVE_EVERY := 10.0

var data: GameData
var state: GameState
var current_city := 1
var pending_events: Array = []   # eventos de quando o app estava fechado
var _acc := 0.0
var _save_acc := 0.0

func _ready() -> void:
	data = GameData.load_default()
	state = SaveSystem.load_or_new(data)
	state.require_gates = true
	state.tz_seconds = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	if state.last_now <= 0.0:
		state.reset_clock(now())
	pending_events = state.tick(now())
	if not state.stations.is_empty():
		current_city = state.stations.keys().min()

static func now() -> float:
	return Time.get_unix_time_from_system()

func _process(delta: float) -> void:
	_acc += delta
	_save_acc += delta
	if _acc >= TICK_EVERY:
		_acc = 0.0
		for ev in state.tick(now()):
			game_event.emit(ev)
		state_changed.emit()
	if _save_acc >= SAVE_EVERY:
		_save_acc = 0.0
		save()

func save() -> void:
	SaveSystem.save(state)

## Executa uma ação do jogador; se deu certo, avisa a interface e salva.
func act(result: String, ok_sound := "") -> String:
	if result == "":
		state_changed.emit()
		save()
		if ok_sound != "":
			UiKit.play(ok_sound)
	else:
		UiKit.play("error")
	return result

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if state != null:
			save()
