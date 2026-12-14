class_name DailyMissions
extends RefCounted
## Três missões por dia, sorteadas pela data. Progresso vem dos eventos do jogo.

const TEMPLATES := [
	{"kind": "resolve", "text": "Resolva %d ocorrências", "targets": [5, 8, 12]},
	{"kind": "earn", "text": "Ganhe $ %d em ocorrências", "targets": [500, 2000, 8000]},
	{"kind": "briga", "text": "Resolva %d brigas", "targets": [2, 3, 5]},
	{"kind": "prank", "text": "Descubra %d trotes", "targets": [1, 2, 3]},
	{"kind": "buy", "text": "Contrate ou compre %d unidades", "targets": [1, 2, 3]},
	{"kind": "big", "text": "Resolva %d ocorrências grandes", "targets": [1, 2, 3]},
]

var date := ""
var list: Array = []           # {kind, text, target, progress, money, xp, claimed}

static func today(now: float) -> String:
	return Time.get_date_string_from_unix_time(int(now))

## Gera as missões do dia se a data mudou.
func ensure(now: float, chief_level: int) -> bool:
	var d := today(now)
	if d == date and not list.is_empty():
		return false
	date = d
	list.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(d)
	var pool := TEMPLATES.duplicate()
	var tier := clampi(chief_level / 10, 0, 2)
	for i in 3:
		var t: Dictionary = pool.pop_at(rng.randi() % pool.size())
		var target: int = t.targets[tier]
		list.append({"kind": t.kind, "text": t.text % target, "target": target, "progress": 0,
			"money": (150 + 100 * chief_level) * (tier + 1), "xp": 20 + 5 * chief_level, "claimed": false})
	return true

func on_event(ev: Dictionary, data: GameData) -> void:
	for m in list:
		if m.claimed or m.progress >= m.target:
			continue
		var add := 0
		match m.kind:
			"resolve":
				add = 1 if ev.type == "success" else 0
			"earn":
				add = int(ev.get("money", 0)) if ev.type == "success" else 0
			"briga":
				add = 1 if ev.type == "success" and str(ev.occ_id).begins_with("briga") else 0
			"prank":
				add = 1 if ev.type == "prank_spotted" else 0
			"buy":
				add = 1 if ev.type == "bought" else 0
			"big":
				add = 1 if ev.type == "success" and data.occurrence(ev.occ_id).size in ["G", "Gig"] else 0
		m.progress = mini(m.target, m.progress + add)

## Marca como pega e devolve {money, xp} (vazio se não dá).
func claim(i: int) -> Dictionary:
	if i < 0 or i >= list.size():
		return {}
	var m: Dictionary = list[i]
	if m.claimed or m.progress < m.target:
		return {}
	m.claimed = true
	return {"money": m.money, "xp": m.xp}

func to_dict() -> Dictionary:
	return {"date": date, "list": list.duplicate(true)}

static func from_dict(d: Dictionary) -> DailyMissions:
	var dm := DailyMissions.new()
	dm.date = str(d.get("date", ""))
	for m in d.get("list", []):
		dm.list.append({"kind": str(m.kind), "text": str(m.text), "target": int(m.target), "progress": int(m.progress),
			"money": int(m.money), "xp": int(m.xp), "claimed": bool(m.claimed)})
	return dm
