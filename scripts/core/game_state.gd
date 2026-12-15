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
# Parte 2
var prison := Prison.new()
var missions := DailyMissions.new()
var events := {}               # city_id -> {id, until}
var event_timer := 0.0
var tutorial_step := 0
var positions := {}            # city_id -> posição no ranking (1 = primeiro)
var cosmetics := Cosmetics.new()
var operation := Operation.new()
var rain_until := 0.0
var weather_timer := 0.0
var daily := DailyBonus.new()
var chief := Chief.new()
var station_name := ""       # nome da sua delegacia (escolhido no começo)
var tz_seconds := 0            # fuso do celular (para o bônus diário virar à meia-noite)
var gates := {}                # city_id -> true: missão especial vencida (libera a compra)
var visited := {}              # city_id -> true: já viu a cutscene de chegada
var require_gates := false     # o jogo liga; testes antigos não precisam

const GATE_TIME := 180.0

const RAIN_ROLL_EVERY := 240.0
const RAIN_CHANCE := 0.25
const RAIN_DURATION := 150.0
const RAIN_SPAWN := 1.3        # menos ocorrências na rua
const RAIN_SLOW := 1.2         # trânsito mais lento

const OFFLINE_CAP := 8 * 3600.0
const CENTRAL_SIZES := [[], ["P"], ["P", "M"], ["P", "M", "G"]]
const CENTRAL_PAY := 0.7
const CENTRAL_OFFLINE := 0.2   # fração do pagamento médio P por minuto, por nível
const TIRED_SLOWDOWN := 1.3
const CELL_FULL_PAY := 0.7
const PRISONERS := {"P": 0, "M": 1, "G": 2, "Gig": 3}
const K9_SPECIAL_CHANCE := 0.35
const FLAGRANTE_CHANCE := 0.35
const FLAGRANTE_BONUS := 0.25
const CHASE_REWARD := 1.5
const CHASE_IDS := ["perseguicao"]
const CAMERA_TIME := 0.10     # +10% de tempo por nível de câmera
const REINFORCE_SLOW := 1.3   # reforço de outra cidade demora mais
const K9_FINDS := ["drogas escondidas", "armas num terreno", "dinheiro do tráfico", "um carregamento ilegal"]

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
	if not gate_done(city_id):
		return "Vença a missão especial primeiro"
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

# ---------- Missão especial para liberar cidade ----------

func gate_done(city_id: int) -> bool:
	return not require_gates or city_id <= 1 or gates.has(city_id) or stations.has(city_id)

func gate_occ(city_id: int) -> Dictionary:
	return data.occurrence("missao_cidade_%d" % city_id)

func active_gate() -> Dictionary:
	for o in active:
		if int(o.get("gate", 0)) > 0:
			return o
	return {}

func start_gate(city_id: int, now: float) -> String:
	var c := data.city(city_id)
	if c.is_empty() or gate_occ(city_id).is_empty():
		return "Cidade desconhecida"
	if gate_done(city_id):
		return "Missão já vencida"
	if level < c.unlock_level:
		return "Precisa do nível %d" % c.unlock_level
	if stations.is_empty():
		return "Abra a delegacia primeiro"
	if not active_gate().is_empty():
		return "Já tem uma missão especial em andamento"
	var host: int = stations.keys().max()
	var uid := spawn_now(host, gate_occ(city_id).id, now)
	find_active(uid)["gate"] = city_id
	_log("Missão especial: %s" % gate_occ(city_id).name)
	return ""

func mark_visited(city_id: int) -> bool:
	## true se é a primeira visita (mostra a cutscene completa)
	if visited.has(city_id):
		return false
	visited[city_id] = true
	return true

func buy_unit(city_id: int, code: String) -> String:
	var st: Station = stations.get(city_id)
	if st == null:
		return "Abra a delegacia primeiro"
	var why := st.can_buy(code, money, level, data)
	if why != "":
		return why
	money -= data.unit(code).price
	st.add_unit(code)
	missions.on_event({"type": "bought"}, data)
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

func camera_level(city_id: int) -> int:
	var st: Station = stations.get(city_id)
	return int(st.upgrades.get("cameras", 0)) if st != null else 0

func spawn_now(city_id: int, occ_id: String, now: float, prank := false) -> int:
	var occ := data.occurrence(occ_id)
	var loc := OccurrenceSpawner.pick_location(data.city(city_id), occ.location_kind, rng)
	var o := {
		"uid": next_uid, "occ_id": occ_id, "city_id": city_id, "location": loc,
		"expires_at": now + float(occ.get("time_limit", DispatchRules.time_limit(occ.size))) * (1.0 + CAMERA_TIME * camera_level(city_id)),
		"dispatched": false, "sent": {}, "ends_at": 0.0, "chance": 0.0,
		"prank": prank, "call": Calls.make_text(occ, loc.name, city_id, prank, rng, data.calls),
		"unit_ids": [], "auto": false, "arrive_at": 0.0, "flag": "", "chase_bonus": false,
		"borrowed": [], "gate": 0,
	}
	next_uid += 1
	active.append(o)
	return o.uid

func dispatch(uid: int, sent: Dictionary, now: float, borrow := {}) -> String:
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
	var extra := {}
	for code in borrow:
		if int(borrow[code]) > 0:
			extra[code] = int(borrow[code])
	if clean.is_empty() and extra.is_empty():
		return "Escolha a equipe"
	var occ := data.occurrence(o.occ_id)
	var all := clean.duplicate()
	for code in extra:
		all[code] = int(all.get(code, 0)) + extra[code]
	var secs := DispatchRules.mission_seconds(occ.size, all, data)
	if is_raining(now):
		secs *= RAIN_SLOW
	if not extra.is_empty():
		secs *= REINFORCE_SLOW
	var st: Station = stations[o.city_id]
	# Reserva já com a duração máxima (cansado = mais lento) e ajusta depois.
	var ids: Array = []
	if not clean.is_empty():
		ids = st.reserve(clean, int(ceil(now + secs * TIRED_SLOWDOWN)), int(now), occ.size)
		if ids.is_empty():
			return "Equipe insuficiente livre"
	var borrowed: Array = []
	if not extra.is_empty():
		borrowed = _borrow(extra, o.city_id, int(ceil(now + secs * TIRED_SLOWDOWN)), int(now), occ.size)
		if borrowed.is_empty():
			for id in ids:
				st.unit_by_id(id).busy_until = 0
			return "Reforço não está livre"
	var tired_before := false
	for id in ids:
		if st.unit_by_id(id).fatigue - Station.FATIGUE.get(occ.size, 10.0) >= Station.TIRED:
			tired_before = true
	if tired_before:
		secs *= TIRED_SLOWDOWN
	var ends := now + secs
	for id in ids:
		st.unit_by_id(id).busy_until = int(ceil(ends))
	for b in borrowed:
		for id in b.ids:
			stations[b.city_id].unit_by_id(id).busy_until = int(ceil(ends))
	o.dispatched = true
	o.sent = all
	o.borrowed = borrowed
	o.ends_at = ends
	o.unit_ids = ids
	o.chance = minf(1.0, DispatchRules.success_chance(occ.required, all) + st.rank_bonus(ids))
	o.arrive_at = now + secs / 3.0
	return ""

## Prêmio do dia (sequência de dias seguidos).
func claim_daily(now: float) -> Array:
	var gained := daily.claim(now, level, tz_seconds)
	if gained <= 0:
		return []
	money += gained
	_log("Prêmio do dia %d: +$%d" % [daily.streak, gained])
	return [{"type": "daily", "money": gained, "streak": daily.streak}]

## O que outras cidades suas podem mandar para cobrir o que falta (o jogador decide se aceita).
func reinforce_offer(uid: int, sent: Dictionary, now: float) -> Dictionary:
	var o := find_active(uid)
	if o.is_empty() or o.dispatched or not stations.has(o.city_id):
		return {}
	var occ := data.occurrence(o.occ_id)
	var local: Dictionary = stations[o.city_id].free_counts(int(now))
	var out := {}
	for code in occ.required:
		var have := mini(int(sent.get(code, 0)), int(local.get(code, 0)))
		var missing := int(occ.required[code]) - have
		if missing <= 0:
			continue
		var avail := 0
		for cid in stations:
			if cid != o.city_id:
				avail += int(stations[cid].free_counts(int(now)).get(code, 0))
		if avail > 0:
			out[code] = mini(missing, avail)
	return out

## Reserva unidades de outras cidades. Retorna [{city_id, ids}] ou [] se não deu.
func _borrow(borrow: Dictionary, city_id: int, until: int, now: int, size: String) -> Array:
	var out: Array = []
	var ids_by_city := {}
	for code in borrow:
		var left := int(borrow[code])
		var cids := stations.keys()
		cids.sort()
		for cid in cids:
			if left <= 0:
				break
			if cid == city_id:
				continue
			var st: Station = stations[cid]
			var n := mini(left, int(st.free_counts(now).get(code, 0)))
			if n <= 0:
				continue
			var got := st.reserve({code: n}, until, now, size)
			ids_by_city[cid] = ids_by_city.get(cid, []) + got
			left -= got.size()
		if left > 0:
			return []
	for cid in ids_by_city:
		out.append({"city_id": cid, "ids": ids_by_city[cid]})
	return out

## Resultado do minijogo do flagrante.
func resolve_flagrante(uid: int, hit: bool) -> String:
	var o := find_active(uid)
	if o.is_empty() or o.flag != "offered":
		return "Sem flagrante"
	o.flag = "hit" if hit else "miss"
	if hit:
		o.chance = minf(1.0, o.chance + FLAGRANTE_BONUS)
	return ""

func can_chase(uid: int) -> bool:
	var o := find_active(uid)
	return not o.is_empty() and not o.dispatched and o.occ_id in CHASE_IDS

## Resultado do minijogo da perseguição (a equipe já foi enviada).
func resolve_chase(uid: int, won: bool) -> String:
	var o := find_active(uid)
	if o.is_empty() or not o.dispatched:
		return "Sem perseguição"
	if won:
		o.chance = 1.0
		o.chase_bonus = true
	return ""

## O jogador diz que a ligação é trote.
func mark_prank(uid: int) -> Array:
	var o := find_active(uid)
	if o.is_empty() or o.dispatched:
		return []
	active.erase(o)
	var occ := data.occurrence(o.occ_id)
	if o.prank:
		var gained := int(round(occ.reward_money * Calls.PRANK_REWARD))
		money += gained
		var ev: Array = [{"type": "prank_spotted", "uid": uid, "city_id": o.city_id, "occ_id": o.occ_id, "money": gained}]
		missions.on_event(ev[0], data)
		ev.append_array(gain_xp(maxi(1, occ.reward_xp / 2)))
		_log("Trote descoberto! (+$%d)" % gained)
		return ev
	var rival: String = reputations[o.city_id].on_ignored(occ.size, rng)
	_log("Não era trote: %s" % occ.name)
	return [{"type": "prank_wrong", "uid": uid, "city_id": o.city_id, "occ_id": o.occ_id, "rival": rival}]

func choose_captain(city_id: int, unit_id: int, tactical: bool) -> String:
	var st: Station = stations.get(city_id)
	if st == null or not st.pending_captains.has(unit_id):
		return "Nada para escolher"
	st.choose_captain(unit_id, tactical)
	return ""

func buy_prison() -> String:
	var cost := prison.next_cost()
	if cost < 0:
		return "Nível máximo"
	if level < Prison.UNLOCK_LEVEL:
		return "Precisa do nível %d" % Prison.UNLOCK_LEVEL
	if money < cost:
		return "Dinheiro insuficiente"
	money -= cost
	prison.level += 1
	return ""

## Compra (se preciso) e equipa pintura ("paint") ou uniforme ("uniform").
func use_cosmetic(kind: String, id: String) -> String:
	var t := Cosmetics.table(kind)
	if not t.has(id):
		return "Item desconhecido"
	if not cosmetics.is_owned(kind, id):
		if money < int(t[id].price):
			return "Dinheiro insuficiente"
		money -= int(t[id].price)
		cosmetics.owned.append(kind + ":" + id)
	if kind == "paint":
		cosmetics.paint = id
	else:
		cosmetics.uniform = id
	return ""

func claim_mission(i: int) -> String:
	var r := missions.claim(i)
	if r.is_empty():
		return "Missão não concluída"
	money += int(r.money)
	gain_xp(int(r.xp))
	return ""

## Quantas unidades livres de cada tipo existem somando todas as cidades.
func free_everywhere(now: float) -> Dictionary:
	var out := {}
	for cid in stations:
		var f: Dictionary = stations[cid].free_counts(int(now))
		for c in f:
			out[c] = out.get(c, 0) + f[c]
	return out

## O que seria enviado na operação: o necessário (até o que estiver livre) +1 de folga se tiver.
func operation_plan(now: float) -> Dictionary:
	var req := Operation.required(level)
	var free := free_everywhere(now)
	var plan := {}
	for c in req:
		plan[c] = mini(int(free.get(c, 0)), int(req[c]))
	return plan

func launch_operation(now: float) -> String:
	operation.ensure(now)
	if level < Operation.UNLOCK_LEVEL:
		return "Precisa do nível %d" % Operation.UNLOCK_LEVEL
	if operation.status != "ready":
		return "Já feita esta semana" if operation.status == "done" else "Operação em andamento"
	var plan := operation_plan(now)
	var total := 0
	for c in plan:
		total += plan[c]
	if total == 0:
		return "Sem equipe livre"
	var ends := now + Operation.DURATION
	operation.units.clear()
	var left := plan.duplicate()
	for cid in stations:
		var st: Station = stations[cid]
		var free: Dictionary = st.free_counts(int(now))
		var take := {}
		for c in left:
			var n := mini(int(left[c]), int(free.get(c, 0)))
			if n > 0:
				take[c] = n
				left[c] -= n
		if take.is_empty():
			continue
		operation.units[cid] = st.reserve(take, int(ceil(ends)), int(now), "Gig")
	operation.status = "running"
	operation.ends_at = ends
	operation.chance = DispatchRules.success_chance(Operation.required(level), plan)
	_log("%s começou!" % operation.name())
	return ""

func _operation_tick(now: float) -> Array:
	operation.ensure(now)
	if operation.status != "running" or now < operation.ends_at:
		return []
	operation.status = "done"
	var rw := Operation.reward(level)
	var ok := rng.randf() < operation.chance
	var m: int = rw.money if ok else int(rw.money * 0.2)
	money += m
	var ev: Array = [{"type": "operation", "success": ok, "money": m, "name": operation.name()}]
	ev.append_array(gain_xp(rw.xp if ok else rw.xp / 5))
	for cid in operation.units:
		if stations.has(cid):
			ev.append_array(stations[cid].complete_mission(operation.units[cid], data))
	_log("%s: %s" % [operation.name(), "sucesso!" if ok else "falhou"])
	return ev

func is_raining(now: float) -> bool:
	return now < rain_until

func event_in(city_id: int, now: float) -> Dictionary:
	var e: Dictionary = events.get(city_id, {})
	if e.is_empty() or e.until <= now:
		return {}
	return CityEvents.by_id(e.id)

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

	# 2. Unidades voltam e descansam.
	for cid in stations:
		stations[cid].release_due(int(now))
		stations[cid].rest(dt, int(now))

	# 1b. Equipe chegou: às vezes dá pra pegar em flagrante (só app aberto, não central).
	for o in active:
		if o.dispatched and o.flag == "" and not o.auto and not o.prank and now >= o.arrive_at:
			if not was_closed and rng.randf() < FLAGRANTE_CHANCE:
				o.flag = "offered"
				ev.append({"type": "flagrante", "uid": o.uid, "city_id": o.city_id, "occ_id": o.occ_id})
			else:
				o.flag = "skip"

	# 2a. Unidade K9 procura (só com o app aberto).
	if not was_closed:
		for cid in stations:
			ev.append_array(_k9(cid, dt, now))

	# 2b. Presídio, missões do dia e renda com o app fechado.
	var pr := prison.process(stations, now, dt)
	if pr.count > 0:
		money += pr.money
		ev.append({"type": "prison", "count": pr.count, "money": pr.money})
		ev.append_array(gain_xp(pr.xp))
	missions.ensure(now, level)
	if was_closed:
		var earned := offline_income(minf(dt, OFFLINE_CAP))
		if earned > 0:
			money += earned
			ev.append({"type": "offline", "money": earned})
			_log("Enquanto você estava fora: +$%d" % earned)

	# 3. Ocorrências não atendidas.
	for o in active.duplicate():
		if o.dispatched or o.expires_at > now:
			continue
		active.erase(o)
		if was_closed:
			continue  # app fechado: some sem punição
		if o.prank:
			continue  # trote ignorado não tira reputação
		if int(o.get("gate", 0)) > 0:
			ev.append({"type": "gate_failed", "uid": o.uid, "city_id": o.city_id, "gate": int(o.gate)})
			_log("Missão especial perdida. Tente de novo.")
			continue
		var occ := data.occurrence(o.occ_id)
		var rival: String = reputations[o.city_id].on_ignored(occ.size, rng)
		ev.append({"type": "expired", "uid": o.uid, "city_id": o.city_id, "occ_id": o.occ_id, "rival": rival})
		if rival != "":
			_log("%s atendeu: %s" % [rival, occ.name])
		else:
			_log("Ocorrência ignorada: %s" % occ.name)

	# 4. Eventos da cidade.
	if not was_closed:
		event_timer += dt
		if event_timer >= CityEvents.ROLL_EVERY:
			event_timer = 0.0
			var ids := stations.keys()
			if not ids.is_empty():
				var cid: int = ids[rng.randi() % ids.size()]
				var e := CityEvents.roll(cid, rng)
				if not e.is_empty() and event_in(cid, now).is_empty():
					events[cid] = {"id": e.id, "until": now + CityEvents.DURATION}
					ev.append({"type": "event", "city_id": cid, "name": e.name})
					_log("%s em %s!" % [e.name, data.city(cid).name])

	# 4a. Operação da semana.
	ev.append_array(_operation_tick(now))

	# 4b. Chuva.
	if not was_closed:
		weather_timer += dt
		if weather_timer >= RAIN_ROLL_EVERY:
			weather_timer = 0.0
			if not is_raining(now) and rng.randf() < RAIN_CHANCE:
				rain_until = now + RAIN_DURATION
				ev.append({"type": "rain"})
				_log("Começou a chover!")

	# 5. Novas ocorrências (mais à noite e em eventos).
	for cid in stations:
		if was_closed:
			spawn_timers[cid] = 0.0
			continue
		var interval := OccurrenceSpawner.SPAWN_INTERVAL
		if DayCycle.is_night(now):
			interval *= DayCycle.NIGHT_SPAWN
		if not event_in(cid, now).is_empty():
			interval *= CityEvents.SPAWN_MULT
		if is_raining(now):
			interval *= RAIN_SPAWN
		spawn_timers[cid] = spawn_timers.get(cid, 0.0) + dt
		while spawn_timers[cid] >= interval:
			spawn_timers[cid] -= interval
			ev.append_array(_spawn(cid, now))

	# 6. Central de despacho atende sozinha.
	if not was_closed:
		ev.append_array(_central(now))

	# 7. Rivais evoluem e provocam.
	for cid in reputations:
		reputations[cid].drift(dt)
	ev.append_array(_ranking_changes())
	for e in ev:
		missions.on_event(e, data)
	return ev

func _k9(cid: int, dt: float, now: float) -> Array:
	var st: Station = stations[cid]
	var rate := st.k9_rate()
	if rate <= 0.0:
		return []
	st.k9_progress += rate * dt
	if st.k9_progress < 100.0:
		return []
	st.k9_progress = 0.0
	if rng.randf() < K9_SPECIAL_CHANCE:
		var uid := spawn_now(cid, "deposito_trafico", now)
		_log("K9 achou um depósito do tráfico!")
		return [{"type": "spawned", "uid": uid, "city_id": cid, "occ_id": "deposito_trafico", "place": find_active(uid).location.name, "k9": true}]
	var what: String = K9_FINDS[rng.randi() % K9_FINDS.size()]
	var gained := int(400 * pow(cid, 1.8))
	money += gained
	_log("K9 achou %s! (+$%d)" % [what, gained])
	var ev: Array = [{"type": "k9_found", "city_id": cid, "what": what, "money": gained}]
	ev.append_array(gain_xp(20 * cid))
	return ev

func _spawn_boost(cid: int, now: float) -> Dictionary:
	var boost := {}
	if DayCycle.is_night(now):
		for o in data.occurrences_for_city(cid):
			if DayCycle.night_boost(o.id):
				boost[o.id] = DayCycle.NIGHT_WEIGHT
	var e := event_in(cid, now)
	for id in e.get("boost", []):
		boost[id] = boost.get(id, 1.0) * 4.0
	return boost

func _central(now: float) -> Array:
	var ev: Array = []
	for cid in stations:
		var st: Station = stations[cid]
		var lvl := int(st.upgrades.get("central", 0))
		if lvl == 0:
			continue
		for o in active:
			if o.city_id != cid or o.dispatched or o.prank:
				continue
			var occ := data.occurrence(o.occ_id)
			if not occ.size in CENTRAL_SIZES[lvl]:
				continue
			if dispatch(o.uid, occ.required.duplicate(), now) == "":
				o.auto = true
				ev.append({"type": "auto", "uid": o.uid, "city_id": cid, "occ_id": o.occ_id})
	return ev

## Renda da central com o app fechado.
func offline_income(seconds: float) -> int:
	var total := 0.0
	for cid in stations:
		var lvl := int(stations[cid].upgrades.get("central", 0))
		if lvl == 0:
			continue
		var sum := 0.0
		var n := 0
		for o in data.occurrences_for_city(cid):
			if o.size == "P":
				sum += o.reward_money
				n += 1
		var avg := sum / maxf(1.0, n)
		total += avg * CENTRAL_OFFLINE * lvl * seconds / 60.0
	return int(total)

func _ranking_changes() -> Array:
	var ev: Array = []
	for cid in reputations:
		var rep: CityReputation = reputations[cid]
		if rep.rivals.is_empty():
			continue
		var rk := rep.ranking()
		var pos := 1
		for i in rk.size():
			if rk[i].is_player:
				pos = i + 1
		var old: int = positions.get(cid, pos)
		positions[cid] = pos
		if pos > old:
			ev.append({"type": "taunt", "city_id": cid, "rival": rk[pos - 2].name})
		elif pos < old:
			ev.append({"type": "rival_defeat", "city_id": cid, "rival": rk[pos].name})
	return ev

func _spawn(cid: int, now: float) -> Array:
	var occ := OccurrenceSpawner.pick(cid, data, rng, _spawn_boost(cid, now))
	var rep: CityReputation = reputations[cid]
	if rng.randf() < rep.player_share():
		var in_city := 0
		for o in active:
			if o.city_id == cid and not o.dispatched and int(o.get("gate", 0)) == 0:
				in_city += 1
		if in_city >= OccurrenceSpawner.MAX_ACTIVE:
			return []
		var uid := spawn_now(cid, occ.id, now, Calls.is_prank_roll(cid, rng))
		var o := find_active(uid)
		return [{"type": "spawned", "uid": uid, "city_id": cid, "occ_id": occ.id, "place": o.location.name, "camera": camera_level(cid) > 0}]
	var names := rep.rivals.keys()
	var rival: String = names[rng.randi() % names.size()]
	_log("%s pegou: %s" % [rival, occ.name])
	return [{"type": "rival_took", "city_id": cid, "occ_id": occ.id, "rival": rival}]

func _resolve(o: Dictionary) -> Array:
	var occ := data.occurrence(o.occ_id)
	var rep: CityReputation = reputations[o.city_id]
	var st: Station = stations[o.city_id]
	if o.get("prank", false):
		rep.player = maxf(0.0, rep.player - 1.0)
		_log("Era trote: %s" % occ.name)
		return [{"type": "prank_wasted", "uid": o.uid, "city_id": o.city_id, "occ_id": o.occ_id}]
	if rng.randf() < o.chance:
		var mult := rep.reward_multiplier()
		if st.cell_full(data):
			mult *= CELL_FULL_PAY
		if o.get("auto", false):
			mult *= CENTRAL_PAY
		if o.get("chase_bonus", false):
			mult *= CHASE_REWARD
		var ends: float = o.ends_at
		if not event_in(o.city_id, ends).is_empty():
			mult *= CityEvents.REWARD_MULT
		var gained := int(round(occ.reward_money * mult))
		money += gained
		rep.on_success(occ.size)
		var n_pris: int = PRISONERS.get(occ.size, 0)
		if occ.size == "P":
			n_pris = rng.randi() % 2
		var jailed := st.add_prisoners(occ.size, n_pris, data)
		_log("Sucesso: %s (+$%d)" % [occ.name, gained])
		var ev: Array = [{"type": "success", "uid": o.uid, "city_id": o.city_id, "occ_id": o.occ_id, "money": gained, "xp": occ.reward_xp, "prisoners": jailed}]
		ev.append_array(gain_xp(occ.reward_xp))
		var gate := int(o.get("gate", 0))
		if gate > 0:
			gates[gate] = true
			_log("%s liberada!" % data.city(gate).name)
			ev.append({"type": "gate_done", "city_id": o.city_id, "gate": gate, "name": data.city(gate).name})
		ev.append_array(st.complete_mission(o.get("unit_ids", []), data))
		for b in o.get("borrowed", []):
			if stations.has(int(b.city_id)):
				ev.append_array(stations[int(b.city_id)].complete_mission(b.ids, data))
		if Press.applies(occ.size) and not o.get("auto", false):
			rep.player = minf(100.0, rep.player + Press.REP_BONUS)
			var news := Press.make(data.city(o.city_id).name, occ.name, rng)
			ev.append({"type": "press", "city_id": o.city_id, "occ_id": o.occ_id, "paper": news.paper, "headline": news.headline})
		for c in occ.get("chain", []):
			if rng.randf() < float(c.chance):
				var nocc := data.occurrence(c.to)
				var uid := spawn_now(o.city_id, c.to, ends)
				ev.append({"type": "spawned", "uid": uid, "city_id": o.city_id, "occ_id": c.to, "place": find_active(uid).location.name, "chain": true})
				_log("Cadeia: %s virou %s" % [occ.name, nocc.name])
				break
		return ev
	rep.on_failure(occ.size)
	_log("Falhou: %s" % occ.name)
	var fail: Array = [{"type": "failure", "uid": o.uid, "city_id": o.city_id, "occ_id": o.occ_id}]
	if int(o.get("gate", 0)) > 0:
		fail.append({"type": "gate_failed", "uid": o.uid, "city_id": o.city_id, "gate": int(o.gate)})
	return fail

func _log(msg: String) -> void:
	log.append(msg)
	if log.size() > LOG_SIZE:
		log.pop_front()
