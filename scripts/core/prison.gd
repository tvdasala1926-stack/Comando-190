class_name Prison
extends RefCounted
## Presídio opcional: recebe presos das celas, paga por preso e libera após a pena.

const COSTS := [20000, 150000, 900000]
const UNLOCK_LEVEL := 6
const PER_LEVEL := 20
const SENTENCE := 180.0
const TRANSFER_EVERY := 30.0
const PAY := {"P": 60, "M": 150, "G": 400, "Gig": 1200}
const XP := {"P": 2, "M": 5, "G": 12, "Gig": 30}
const MIN_LEVEL := {"P": 1, "M": 1, "G": 2, "Gig": 3}

var level := 0
var inmates: Array = []        # {size, until}
var timer := 0.0

func capacity() -> int:
	return PER_LEVEL * level

func accepts(size: String) -> bool:
	return level >= int(MIN_LEVEL.get(size, 9))

func next_cost() -> int:
	return COSTS[level] if level < COSTS.size() else -1

## Libera quem cumpriu a pena e traz presos aceitos das celas. Devolve {count, money, xp}.
func process(stations: Dictionary, now: float, dt: float) -> Dictionary:
	var out := {"count": 0, "money": 0, "xp": 0}
	inmates = inmates.filter(func(i): return i.until > now)
	if level == 0:
		return out
	timer += dt
	if timer < TRANSFER_EVERY:
		return out
	timer = 0.0
	for cid in stations:
		var st: Station = stations[cid]
		var keep: Array = []
		for size in st.prisoners:
			if accepts(size) and inmates.size() < capacity():
				inmates.append({"size": size, "until": now + SENTENCE})
				out.count += 1
				out.money += PAY[size]
				out.xp += XP[size]
			else:
				keep.append(size)
		st.prisoners = keep
	return out

func to_dict() -> Dictionary:
	return {"level": level, "inmates": inmates.duplicate(true), "timer": timer}

static func from_dict(d: Dictionary) -> Prison:
	var p := Prison.new()
	p.level = int(d.get("level", 0))
	p.timer = float(d.get("timer", 0.0))
	for i in d.get("inmates", []):
		p.inmates.append({"size": str(i.size), "until": float(i.until)})
	return p
