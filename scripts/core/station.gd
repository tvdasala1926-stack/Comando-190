class_name Station
extends RefCounted
## Delegacia do jogador numa cidade: unidades, vagas e melhorias.

const BASE_POLICE := 4
const BASE_VEHICLES := 2
const UPGRADE_NAMES := {"heliponto": "Heliponto", "hangar": "Hangar", "academia": "Academia", "canil": "Canil K9"}
const K9_BASE_RATE := 0.15     # % da barra por segundo, por dupla cão+adestrador
const K9_LEVEL_BONUS := 0.25
const RANKS := ["Soldado", "Sargento", "Tenente", "Capitão"]
const RANK_AT := [0, 3, 8, 15]          # missões para cada patente
const RANK_BONUS := 0.03                # chance extra por patente
const CAPTAIN_STAY_BONUS := 0.05
const FATIGUE := {"P": 10.0, "M": 20.0, "G": 30.0, "Gig": 40.0}
const TIRED := 70.0
const EXHAUSTED := 100.0
const REST_BASE := 0.4                  # por segundo
const REST_PER_LEVEL := 0.2
const BASE_CELL := 4
const VEHICLE_CODES := ["M", "V", "VR", "B", "H", "A", "K9"]   # veículos e cães não cansam

var city_id := 0
var units: Array = []          # {id, code, busy_until, fatigue, missions, rank, captain_stays}
var prisoners: Array = []      # tamanho da ocorrência de cada preso na cela
var pending_captains: Array = []  # ids esperando a escolha tática/patrulha
var k9_progress := 0.0         # barra de busca da unidade K9 (0..100)
var upgrades := {}             # id -> nível
var _next_id := 1

func _init(p_city_id: int = 0) -> void:
	city_id = p_city_id

func police_capacity(data: GameData) -> int:
	return BASE_POLICE + int(upgrades.get("alojamento", 0)) * data.upgrade("alojamento").effect_per_level

func vehicle_capacity(data: GameData) -> int:
	return BASE_VEHICLES + int(upgrades.get("garagem", 0)) * data.upgrade("garagem").effect_per_level

func count_kind(kind: String, data: GameData) -> int:
	var n := 0
	for u in units:
		if data.unit(u.code).get("kind", "") == kind:
			n += 1
	return n

func count_code(code: String) -> int:
	var n := 0
	for u in units:
		if u.code == code:
			n += 1
	return n

func can_buy(code: String, money: int, chief_level: int, data: GameData) -> String:
	var u := data.unit(code)
	if u.is_empty():
		return "Unidade desconhecida"
	if chief_level < u.requires_level:
		return "Precisa do nível %d" % u.requires_level
	var need: String = u.requires_upgrade
	if need != "" and int(upgrades.get(need, 0)) < 1:
		return "Precisa de " + UPGRADE_NAMES.get(need, need)
	if u.kind == "police" and count_kind("police", data) >= police_capacity(data):
		return "Sem vaga no alojamento"
	if u.kind == "vehicle" and count_kind("vehicle", data) >= vehicle_capacity(data):
		return "Sem vaga na garagem"
	if u.kind == "k9" and count_kind("k9", data) >= int(upgrades.get("canil", 0)) * data.upgrade("canil").effect_per_level:
		return "Sem vaga no canil"
	if money < u.price:
		return "Dinheiro insuficiente"
	return ""

func add_unit(code: String) -> void:
	units.append(_new_unit(_next_id, code))
	_next_id += 1

static func _new_unit(id: int, code: String) -> Dictionary:
	return {"id": id, "code": code, "busy_until": 0, "fatigue": 0.0, "missions": 0, "rank": 0, "captain_stays": false}

func unit_by_id(id: int) -> Dictionary:
	for u in units:
		if u.id == id:
			return u
	return {}

func _available(u: Dictionary, now: int) -> bool:
	return u.busy_until <= now and u.fatigue < EXHAUSTED

func free_counts(now: int) -> Dictionary:
	var out := {}
	for u in units:
		if _available(u, now):
			out[u.code] = out.get(u.code, 0) + 1
	return out

## Marca unidades livres como ocupadas até `until`, menos cansadas primeiro.
## Tudo ou nada: devolve os ids reservados ou [] se faltou alguém.
func reserve(sent: Dictionary, until: int, now: int, size := "P") -> Array:
	var free := free_counts(now)
	for code in sent:
		if int(sent[code]) > free.get(code, 0):
			return []
	var order := units.duplicate()
	order.sort_custom(func(a, b): return a.fatigue < b.fatigue)
	var ids: Array = []
	for code in sent:
		var left := int(sent[code])
		for u in order:
			if left == 0:
				break
			if u.code == code and _available(u, now):
				u.busy_until = until
				if not u.code in VEHICLE_CODES:
					u.fatigue = minf(EXHAUSTED, u.fatigue + FATIGUE.get(size, 10.0))
				ids.append(u.id)
				left -= 1
	return ids

## Policiais livres descansam; alojamento melhor descansa mais rápido.
func rest(dt: float, now: int) -> void:
	var rate := REST_BASE + REST_PER_LEVEL * int(upgrades.get("alojamento", 0))
	for u in units:
		if u.busy_until <= now and u.fatigue > 0.0:
			u.fatigue = maxf(0.0, u.fatigue - rate * dt)

func any_tired(ids: Array) -> bool:
	for id in ids:
		var u := unit_by_id(id)
		if not u.is_empty() and u.fatigue >= TIRED:
			return true
	return false

## Chance extra pelas patentes dos policiais enviados.
func rank_bonus(ids: Array) -> float:
	var b := 0.0
	for id in ids:
		var u := unit_by_id(id)
		if u.is_empty():
			continue
		b += RANK_BONUS * int(u.rank)
		if u.captain_stays:
			b += CAPTAIN_STAY_BONUS
	return b

## Conta a missão para os policiais e promove. Devolve eventos "promoted".
func complete_mission(ids: Array, data: GameData) -> Array:
	var ev: Array = []
	for id in ids:
		var u := unit_by_id(id)
		if u.is_empty() or data.unit(u.code).get("kind", "") != "police":
			continue
		u.missions += 1
		while u.rank < RANKS.size() - 1 and u.missions >= RANK_AT[u.rank + 1]:
			u.rank += 1
			ev.append({"type": "promoted", "city_id": city_id, "unit_id": u.id, "code": u.code, "rank": u.rank})
			if u.rank == RANKS.size() - 1 and u.code == "P":
				pending_captains.append(u.id)
	return ev

## Capitão escolhe: Força Tática (vira T) ou fica na patrulha com bônus.
func choose_captain(id: int, tactical: bool) -> void:
	pending_captains.erase(id)
	var u := unit_by_id(id)
	if u.is_empty():
		return
	if tactical:
		u.code = "T"
	else:
		u.captain_stays = true

## Velocidade da busca K9 (% por segundo): duplas cão + adestrador livres, canil melhor = mais rápido.
func k9_rate() -> float:
	var lvl := int(upgrades.get("canil", 0))
	if lvl == 0:
		return 0.0
	var pairs := mini(count_code("K9"), count_code("Ad"))
	return K9_BASE_RATE * pairs * (1.0 + K9_LEVEL_BONUS * (lvl - 1))

func cell_capacity(data: GameData) -> int:
	return BASE_CELL + int(upgrades.get("carceragem", 0)) * data.upgrade("carceragem").effect_per_level

func cell_full(data: GameData) -> bool:
	return prisoners.size() >= cell_capacity(data)

## Põe presos na cela até encher. Devolve quantos entraram.
func add_prisoners(size: String, n: int, data: GameData) -> int:
	var added := 0
	while added < n and not cell_full(data):
		prisoners.append(size)
		added += 1
	return added

func release_due(now: int) -> void:
	for u in units:
		if u.busy_until != 0 and u.busy_until <= now:
			u.busy_until = 0

func upgrade_cost(id: String, data: GameData) -> int:
	var g := data.upgrade(id)
	var lvl := int(upgrades.get(id, 0))
	if g.is_empty() or lvl >= g.max_level:
		return -1
	return g.costs[lvl]

func apply_upgrade(id: String) -> void:
	upgrades[id] = int(upgrades.get(id, 0)) + 1

func to_dict() -> Dictionary:
	return {"city_id": city_id, "units": units.duplicate(true), "upgrades": upgrades.duplicate(), "next_id": _next_id,
		"prisoners": prisoners.duplicate(), "pending_captains": pending_captains.duplicate(), "k9_progress": k9_progress}

static func from_dict(d: Dictionary) -> Station:
	var s := Station.new(int(d.get("city_id", 0)))
	for u in d.get("units", []):
		var nu := _new_unit(int(u.id), str(u.code))
		nu.busy_until = int(u.busy_until)
		nu.fatigue = float(u.get("fatigue", 0.0))
		nu.missions = int(u.get("missions", 0))
		nu.rank = int(u.get("rank", 0))
		nu.captain_stays = bool(u.get("captain_stays", false))
		s.units.append(nu)
	var up: Dictionary = d.get("upgrades", {})
	for k in up:
		s.upgrades[k] = int(up[k])
	s._next_id = int(d.get("next_id", s.units.size() + 1))
	s.k9_progress = float(d.get("k9_progress", 0.0))
	for p in d.get("prisoners", []):
		s.prisoners.append(str(p))
	for id in d.get("pending_captains", []):
		s.pending_captains.append(int(id))
	return s
