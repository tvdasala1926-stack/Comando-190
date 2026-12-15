class_name SaveSystem
extends RefCounted
## Salva e carrega o jogo em JSON. Tempos em Unix (s).

const DEFAULT_PATH := "user://save.json"
const VERSION := 2

static func to_dict(s: GameState) -> Dictionary:
	var st := {}
	for cid in s.stations:
		st[str(cid)] = s.stations[cid].to_dict()
	var rp := {}
	for cid in s.reputations:
		rp[str(cid)] = s.reputations[cid].to_dict()
	var timers := {}
	for cid in s.spawn_timers:
		timers[str(cid)] = s.spawn_timers[cid]
	return {
		"version": VERSION, "money": s.money, "xp": s.xp, "level": s.level,
		"stations": st, "reputations": rp, "active": s.active.duplicate(true),
		"log": s.log.duplicate(), "spawn_timers": timers,
		"last_now": s.last_now, "next_uid": s.next_uid,
		"prison": s.prison.to_dict(), "missions": s.missions.to_dict(),
		"events": _keys_to_str(s.events), "event_timer": s.event_timer,
		"tutorial_step": s.tutorial_step, "cosmetics": s.cosmetics.to_dict(), "rain_until": s.rain_until, "operation": s.operation.to_dict(), "weather_timer": s.weather_timer, "positions": _keys_to_str(s.positions),
		"daily": s.daily.to_dict(), "chief": s.chief.to_dict(), "station_name": s.station_name,
		"gates": s.gates.keys(), "visited": s.visited.keys(),
	}

static func _keys_to_str(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[str(k)] = d[k]
	return out

static func from_dict(d: Dictionary, data: GameData) -> GameState:
	var s := GameState.new(data)
	s.money = int(d.get("money", GameState.START_MONEY))
	s.xp = int(d.get("xp", 0))
	s.level = int(d.get("level", 1))
	var st: Dictionary = d.get("stations", {})
	for k in st:
		s.stations[int(k)] = Station.from_dict(st[k])
	var rp: Dictionary = d.get("reputations", {})
	for k in rp:
		s.reputations[int(k)] = CityReputation.from_dict(rp[k])
	var timers: Dictionary = d.get("spawn_timers", {})
	for k in timers:
		s.spawn_timers[int(k)] = float(timers[k])
	for o in d.get("active", []):
		var sent := {}
		for c in o.get("sent", {}):
			sent[c] = int(o.sent[c])
		s.active.append({
			"uid": int(o.uid), "occ_id": str(o.occ_id), "city_id": int(o.city_id),
			"location": o.location, "expires_at": float(o.expires_at),
			"dispatched": bool(o.dispatched), "sent": sent,
			"ends_at": float(o.ends_at), "chance": float(o.chance),
			"prank": bool(o.get("prank", false)), "call": str(o.get("call", "")),
			"unit_ids": o.get("unit_ids", []).map(func(x): return int(x)), "auto": bool(o.get("auto", false)),
			"arrive_at": float(o.get("arrive_at", 0.0)), "flag": str(o.get("flag", "skip")), "chase_bonus": bool(o.get("chase_bonus", false)),
			"borrowed": o.get("borrowed", []).map(func(b): return {"city_id": int(b.city_id), "ids": b.ids.map(func(x): return int(x))}),
			"gate": int(o.get("gate", 0)),
		})
	for m in d.get("log", []):
		s.log.append(str(m))
	s.last_now = float(d.get("last_now", 0.0))
	s.next_uid = int(d.get("next_uid", 1))
	s.prison = Prison.from_dict(d.get("prison", {}))
	s.missions = DailyMissions.from_dict(d.get("missions", {}))
	var evs: Dictionary = d.get("events", {})
	for k in evs:
		s.events[int(k)] = {"id": str(evs[k].id), "until": float(evs[k].until)}
	s.event_timer = float(d.get("event_timer", 0.0))
	s.cosmetics = Cosmetics.from_dict(d.get("cosmetics", {}))
	s.rain_until = float(d.get("rain_until", 0.0))
	s.operation = Operation.from_dict(d.get("operation", {}))
	s.weather_timer = float(d.get("weather_timer", 0.0))
	s.daily = DailyBonus.from_dict(d.get("daily", {}))
	s.chief = Chief.from_dict(d.get("chief", {}))
	s.station_name = str(d.get("station_name", ""))
	for k in d.get("gates", []):
		s.gates[int(k)] = true
	if d.has("visited"):
		for k in d.visited:
			s.visited[int(k)] = true
	else:
		for k in s.stations:
			s.visited[int(k)] = true  # save antigo: sem cutscene das cidades que já tinha
	s.tutorial_step = int(d.get("tutorial_step", 0 if d.get("version", 1) >= 2 else 99))
	var pos: Dictionary = d.get("positions", {})
	for k in pos:
		s.positions[int(k)] = int(pos[k])
	return s

static func save(s: GameState, path := DEFAULT_PATH) -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Não salvou: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(to_dict(s)))
	f.close()
	# Troca atômica: um app fechado no meio não corrompe o save.
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))

static func load_or_new(data: GameData, path := DEFAULT_PATH) -> GameState:
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var json := JSON.new()
			if json.parse(f.get_as_text()) == OK and json.data is Dictionary:
				return from_dict(json.data, data)
	return GameState.new(data)
