class_name DailyBonus
extends RefCounted
## Prêmio por entrar no jogo todo dia. Dias seguidos aumentam o prêmio (até 7).

const MAX_STREAK := 7
const BASE := 500

var last_day := -1     # dia (local) do último prêmio pego
var streak := 0

static func day_of(now: float, tz_seconds: int) -> int:
	return int(floor((now + tz_seconds) / 86400.0))

func available(now: float, tz_seconds := 0) -> bool:
	return day_of(now, tz_seconds) > last_day

## Sequência que o jogador terá ao pegar hoje.
func next_streak(now: float, tz_seconds := 0) -> int:
	var d := day_of(now, tz_seconds)
	if d == last_day:
		return streak
	if last_day >= 0 and d == last_day + 1:
		return mini(streak + 1, MAX_STREAK)
	return 1

static func reward(p_streak: int, chief_level: int) -> int:
	var r := int(BASE * p_streak * (1.0 + chief_level * 0.3))
	return r * 2 if p_streak == MAX_STREAK else r

## Pega o prêmio de hoje. Retorna o dinheiro (0 se já pegou).
func claim(now: float, chief_level: int, tz_seconds := 0) -> int:
	if not available(now, tz_seconds):
		return 0
	streak = next_streak(now, tz_seconds)
	last_day = day_of(now, tz_seconds)
	return reward(streak, chief_level)

func to_dict() -> Dictionary:
	return {"last_day": last_day, "streak": streak}

static func from_dict(d: Dictionary) -> DailyBonus:
	var b := DailyBonus.new()
	b.last_day = int(d.get("last_day", -1))
	b.streak = int(d.get("streak", 0))
	return b
