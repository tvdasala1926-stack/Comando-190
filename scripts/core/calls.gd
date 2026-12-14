class_name Calls
extends RefCounted
## Texto da ligação 190 e trotes com pistas (mais sutis nas cidades grandes).

const PRANK_CHANCE := {1: 0.08, 2: 0.10, 3: 0.12, 4: 0.14, 5: 0.16, 6: 0.17, 7: 0.18, 8: 0.20}
const PRANK_REWARD := 0.5      # fração do pagamento ao descobrir o trote

static func tier(city_id: int) -> int:
	return 1 if city_id <= 2 else (2 if city_id <= 3 else 3)

static func is_prank_roll(city_id: int, rng: RandomNumberGenerator) -> bool:
	return rng.randf() < PRANK_CHANCE.get(city_id, 0.1)

static func make_text(occ: Dictionary, place: String, city_id: int, prank: bool, rng: RandomNumberGenerator, calls: Dictionary) -> String:
	var opening: String = _pick(calls.get("openings", ["Alô, 190? "]), rng)
	var body := "%s%s em %s. " % [opening, occ.get("name", "Ocorrência"), place]
	if prank:
		var clues: Dictionary = calls.get("prank_clues", {})
		return body + _pick(clues.get(str(tier(city_id)), ["Dá pra ouvir risadas ao fundo."]), rng)
	# Ligações reais nas cidades maiores às vezes têm algo estranho, para confundir.
	if city_id >= 3 and rng.randf() < 0.3:
		return body + _pick(calls.get("real_odd", ["A ligação caiu no final."]), rng)
	return body + _pick(calls.get("real_details", ["Tem testemunhas no local."]), rng)

static func _pick(arr: Array, rng: RandomNumberGenerator) -> String:
	return str(arr[rng.randi() % arr.size()]) if not arr.is_empty() else ""
