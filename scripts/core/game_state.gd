class_name GameState
extends RefCounted
## Estado inteiro do jogo e suas regras. Classe pura: o tempo entra por parâmetro (Unix, segundos).

const START_MONEY := 1500
const STARTER_KIT := {"P": 2, "V": 1}
const OFFLINE_GAP := 60.0      # intervalo maior que isso = app estava fechado
const LOG_SIZE := 30

var data: GameData
var rng := RandomNumberGenerator.new()
var money := START_MONEY
var xp := 0
var level := 1
var stations := {}             # city_id -> Station
var reputations := {}          # city_id -> CityReputation
var active: Array = []         # ocorrências na tela
var log: Array = []            # últimas mensagens
var spawn_timers := {}         # city_id -> segundos acumulados
var last_now := 0.0
var next_uid := 1

func _init(p_data: GameData = null, seed_value: int = 0) -> void:
	data = p_data if p_data != null else GameData.load_default()
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()

func reset_clock(now: float) -> void:
	last_now = now

# ---------- Cidades, compras ----------

func open_station(city_id: int) -> String:
	if stations.has(city_id):
		return "Delegacia já aberta"
	var c := data.city(city_id)
	if c.is_empty():
		return "Cidade desconhecida"
	if level < c.unlock_level:
		return "Precisa do nível %d" % c.unlock_level
	if money < c.unlock_cost:
		return "Dinheiro insuficiente"
	money -= c.unlock_cost
	var st := Station.new(city_id)
	for code in STARTER_KIT:
		for i in STARTER_KIT[code]:
			st.add_unit(code)
	stations[city_id] = st
	reputations[city_id] = CityReputation.new(c.rivals)
	spawn_timers[city_id] = 0.0
	_log("Delegacia aberta em %s!" % c.name)
	return ""

func buy_unit(city_id: int, code: String) -> String:
	var st: Station = stations.get(city_id)
	if st == null:
		return "Abra a delegacia primeiro"
	var why := st.can_buy(code, money, level, data)
	if why != "":
		return why
	money -= data.unit(code).price
	st.add_unit(code)
	return ""

func buy_upgrade(city_id: int, upgrade_id: String) -> String:
	var st: Station = stations.get(city_id)
	if st == null:
		return "Abra a delegacia primeiro"
	var cost := st.upgrade_cost(upgrade_id, data)
	if cost < 0:
		return "Nível máximo"
	if money < cost:
		return "Dinheiro insuficiente"
	money -= cost
	st.apply_upgrade(upgrade_id)
	return ""

# ---------- Ocorrências ----------

func find_active(uid: int) -> Dictionary:
	for o in active:
		if o.uid == uid:
			return o
	return {}

func spawn_now(city_id: int, occ_id: String, now: float) -> int:
	var occ := data.occurrence(occ_id)
	var loc := OccurrenceSpawner.pick_location(data.city(city_id), occ.location_kind, rng)
	var o := {
		"uid": next_uid, "occ_id": occ_id, "city_id": city_id, "location": loc,
		"expires_at": now + DispatchRules.time_limit(occ.size),
		"dispatched": false, "sent": {}, "ends_at": 0.0, "chance": 0.0,
	}
	next_uid += 1
	active.append(o)
	return o.uid

func dispatch(uid: int, sent: Dictionary, now: float) -> String:
	var o := find_active(uid)
	if o.is_empty():
		return "Ocorrência não encontrada"
	if o.dispatched:
		return "Equipe já enviada"
	if now >= o.expires_at:
		return "Tempo esgotado"
	var clean := {}
	for code in sent:
		if int(sent[code]) > 0:
			clean[code] = int(sent[code])
	if clean.is_empty():
		return "Escolha a equipe"
	var occ := data.occurrence(o.occ_id)
	var ends := now + DispatchRules.mission_seconds(occ.size, clean, data)
	var st: Station = stations[o.city_id]
	if not st.reserve(clean, int(ceil(ends)), int(now)):
		return "Equipe insuficiente livre"
	o.dispatched = true
	o.sent = clean
	o.ends_at = ends
	o.chance = DispatchRules.success_chance(occ.required, clean)
	return ""

func gain_xp(amount: int) -> Array:
	var ev: Array = []
	xp += amount
	while xp >= Progression.xp_to_next(level):
		xp -= Progression.xp_to_next(level)
		level += 1
		ev.append({"type": "level_up", "level": level})
		_log("Você subiu para o nível %d!" % level)
	return ev

## Avança o jogo até `now`. Retorna eventos para a interface.
func tick(now: float) -> Array:
	var ev: Array = []
	var dt := maxf(0.0, now - last_now)
	var was_closed := dt > OFFLINE_GAP
	last_now = now

	# 1. Missões que terminaram.
	for o in active.duplicate():
		if o.dispatched and o.ends_at <= now:
			ev.append_array(_resolve(o))
			active.erase(o)

	# 2. Unidades voltam.
	for cid in stations:
		stations[cid].release_due(int(now))

	# 3. Ocorrências não atendidas.
	for o in active.duplicate():
		if o.dispatched or o.expires_at > now:
			continue
		active.erase(o)
		if was_closed:
			continue  # app fechado: some sem punição
		var occ := data.occurrence(o.occ_id)
		var rival: String = reputations[o.city_id].on_ignored(occ.size, rng)
		ev.append({"type": "expired", "uid": o.uid, "city_id": o.city_id, "occ_id": o.occ_id, "rival": rival})
		if rival != "":
			_log("%s atendeu: %s" % [rival, occ.name])
		else:
			_log("Ocorrência ignorada: %s" % occ.name)

	# 4. Novas ocorrências.
	for cid in stations:
		if was_closed:
			spawn_timers[cid] = 0.0
			continue
		spawn_timers[cid] = spawn_timers.get(cid, 0.0) + dt
		while spawn_timers[cid] >= OccurrenceSpawner.SPAWN_INTERVAL:
			spawn_timers[cid] -= OccurrenceSpawner.SPAWN_INTERVAL
			ev.append_array(_spawn(cid, now))

	# 5. Rivais evoluem.
	for cid in reputations:
		reputations[cid].drift(dt)
	return ev

func _spawn(cid: int, now: float) -> Array:
	var occ := OccurrenceSpawner.pick(cid, data, rng)
	var rep: CityReputation = reputations[cid]
	if rng.randf() < rep.player_share():
		var in_city := 0
		for o in active:
			if o.city_id == cid:
				in_city += 1
		if in_city >= OccurrenceSpawner.MAX_ACTIVE:
			return []
		var uid := spawn_now(cid, occ.id, now)
		var o := find_active(uid)
		return [{"type": "spawned", "uid": uid, "city_id": cid, "occ_id": occ.id, "place": o.location.name}]
	var names := rep.rivals.keys()
	var rival: String = names[rng.randi() % names.size()]
	_log("%s pegou: %s" % [rival, occ.name])
	return [{"type": "rival_took", "city_id": cid, "occ_id": occ.id, "rival": rival}]

func _resolve(o: Dictionary) -> Array:
	var occ := data.occurrence(o.occ_id)
	var rep: CityReputation = reputations[o.city_id]
	if rng.randf() < o.chance:
		var gained := int(round(occ.reward_money * rep.reward_multiplier()))
		money += gained
		rep.on_success(occ.size)
		_log("Sucesso: %s (+$%d)" % [occ.name, gained])
		var ev: Array = [{"type": "success", "uid": o.uid, "city_id": o.city_id, "occ_id": o.occ_id, "money": gained, "xp": occ.reward_xp}]
		ev.append_array(gain_xp(occ.reward_xp))
		return ev
	rep.on_failure(occ.size)
	_log("Falhou: %s" % occ.name)
	return [{"type": "failure", "uid": o.uid, "city_id": o.city_id, "occ_id": o.occ_id}]

func _log(msg: String) -> void:
	log.append(msg)
	if log.size() > LOG_SIZE:
		log.pop_front()
