class_name CityReputation
extends RefCounted
## Reputação do jogador e das delegacias rivais numa cidade (spec seção 6).

const LOSS := {"P": 1.0, "M": 3.0, "G": 8.0, "Gig": 20.0}
const GAIN := {"P": 1.0, "M": 2.0, "G": 4.0, "Gig": 8.0}
const START := 50.0
const DRIFT_PER_MIN := 0.5
const DRIFT_CAP := 70.0

var player := START
var rivals := {}

func _init(rival_names: Array = []) -> void:
	for n in rival_names:
		rivals[n] = START

func on_success(size: String) -> void:
	player = clampf(player + GAIN.get(size, 1.0), 0.0, 100.0)

func on_failure(size: String) -> void:
	player = clampf(player - LOSS.get(size, 1.0) / 2.0, 0.0, 100.0)

## Ignorada: jogador perde; uma rival (sorteada pelo peso da reputação) atende e ganha o mesmo.
func on_ignored(size: String, rng: RandomNumberGenerator) -> String:
	var loss: float = LOSS.get(size, 1.0)
	player = clampf(player - loss, 0.0, 100.0)
	if rivals.is_empty():
		return ""
	var names := rivals.keys()
	var total := 0.0
	for n in names:
		total += rivals[n] + 1.0
	var roll := rng.randf() * total
	var who: String = names[-1]
	for n in names:
		roll -= rivals[n] + 1.0
		if roll <= 0.0:
			who = n
			break
	rivals[who] = clampf(rivals[who] + loss, 0.0, 100.0)
	return who

func player_share() -> float:
	if rivals.is_empty():
		return 1.0
	var total := player
	for n in rivals:
		total += rivals[n]
	return 0.5 if total <= 0.0 else player / total

func is_number_one() -> bool:
	if rivals.is_empty():
		return false
	for n in rivals:
		if rivals[n] >= player:
			return false
	return true

func reward_multiplier() -> float:
	var m := 0.8 + 0.7 * player / 100.0
	if player < 20.0:
		m *= 0.5
	if is_number_one():
		m *= 1.2
	return m

func ranking() -> Array:
	var out: Array = [{"name": "Sua delegacia", "rep": player, "is_player": true}]
	for n in rivals:
		out.append({"name": n, "rep": rivals[n], "is_player": false})
	out.sort_custom(func(a, b): return a.rep > b.rep)
	return out

func drift(seconds: float) -> void:
	var step := DRIFT_PER_MIN * seconds / 60.0
	for n in rivals:
		if rivals[n] < DRIFT_CAP:
			rivals[n] = minf(DRIFT_CAP, rivals[n] + step)

func to_dict() -> Dictionary:
	return {"player": player, "rivals": rivals.duplicate()}

static func from_dict(d: Dictionary) -> CityReputation:
	var r := CityReputation.new()
	r.player = float(d.get("player", START))
	var rv: Dictionary = d.get("rivals", {})
	for n in rv:
		r.rivals[n] = float(rv[n])
	return r
