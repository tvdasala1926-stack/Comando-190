extends Node
## Notificações no celular (Android) quando o app vai para o fundo.
## Usa o plugin Notification Scheduler (addons/NotificationSchedulerPlugin, licença MIT).

const CHANNEL := "comando190"
const SETTINGS := "user://notify.json"
const ID_TEAM := 1
const ID_CALL := 2
const ID_CENTRAL := 3
const CALL_DELAY := 20 * 60
const CALLS := [
	"Assalto ao banco em andamento! Volte já, chefe!",
	"Briga feia no bar! A cidade precisa de você.",
	"Perseguição pela avenida! Suas viaturas estão esperando.",
	"Os rivais estão pegando suas ocorrências!",
]

var enabled := true
var _ns: Node
var _ready_ok := false

func _ready() -> void:
	_load()
	if OS.get_name() != "Android":
		return
	var script := load("res://addons/NotificationSchedulerPlugin/NotificationScheduler.gd")
	if script == null:
		return
	_ns = script.new()
	add_child(_ns)
	_ns.initialization_completed.connect(_on_init)
	_ns.initialize()

func _on_init() -> void:
	var ch_script := load("res://addons/NotificationSchedulerPlugin/model/NotificationChannel.gd")
	var ch = ch_script.new()
	ch.set_id(CHANNEL).set_name("Comando 190").set_description("Avisos do jogo").set_importance(4)
	_ns.create_notification_channel(ch)
	_ready_ok = true
	if enabled and not _ns.has_post_notifications_permission():
		_ns.request_post_notifications_permission()

func set_enabled(on: bool) -> void:
	enabled = on
	var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"enabled": on}))
	if on and _ready_ok and not _ns.has_post_notifications_permission():
		_ns.request_post_notifications_permission()
	if not on:
		_cancel_all()

func _load() -> void:
	if FileAccess.file_exists(SETTINGS):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))
		if d is Dictionary:
			enabled = bool(d.get("enabled", true))

## O que avisar e quando (segundos a partir de agora). Lógica pura, testável.
static func plan(state: GameState, now: float) -> Array:
	var out: Array = []
	var back := 0.0
	for cid in state.stations:
		for u in state.stations[cid].units:
			back = maxf(back, float(u.busy_until) - now)
	if back > 30.0:
		out.append({"id": ID_TEAM, "delay": int(back), "title": "Equipe de volta", "text": "Sua equipe voltou para a delegacia. Hora de atender mais ocorrências!"})
	if not state.stations.is_empty():
		out.append({"id": ID_CALL, "delay": CALL_DELAY, "title": "Chamada 190!", "text": CALLS[randi() % CALLS.size()]})
	for cid in state.stations:
		if int(state.stations[cid].upgrades.get("central", 0)) > 0:
			out.append({"id": ID_CENTRAL, "delay": int(GameState.OFFLINE_CAP), "title": "Cofre cheio", "text": "A central de despacho juntou o máximo de dinheiro. Venha buscar!"})
			break
	return out

func _notification(what: int) -> void:
	if not _ready_ok:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_cancel_all()
		if not enabled:
			return
		var game := get_node_or_null("/root/Game")
		if game == null or game.state == null:
			return
		var data_script := load("res://addons/NotificationSchedulerPlugin/model/NotificationData.gd")
		for n in plan(game.state, game.now()):
			var nd = data_script.new()
			nd.set_id(n.id).set_channel_id(CHANNEL).set_title(n.title).set_content(n.text).set_delay(n.delay).set_restart_app_option()
			_ns.schedule(nd)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_cancel_all()

func _cancel_all() -> void:
	if _ready_ok:
		for id in [ID_TEAM, ID_CALL, ID_CENTRAL]:
			_ns.cancel(id)
