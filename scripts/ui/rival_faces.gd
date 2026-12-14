class_name RivalFaces
extends Control
## Rosto do chefe rival desenhado por código (pele, cabelo, bigode, quepe), sempre igual para o mesmo nome.

const SKINS := [Color("#f1c9a5"), Color("#d9a67a"), Color("#b07a52"), Color("#7d5235"), Color("#5a3a26")]
const HAIRS := [Color("#2b1d14"), Color("#5a3a1e"), Color("#a0522d"), Color("#d8b25a"), Color("#888888")]

var rival := ""
var is_player := false

static func info(rival_name: String) -> Dictionary:
	return GameData.load_default().rivals_info.get("chiefs", {}).get(rival_name, {"chief": rival_name, "female": false, "style": "bravo"})

static func chief(rival_name: String) -> String:
	return info(rival_name).chief

static func line(rival_name: String, taunt: bool) -> String:
	var all: Dictionary = GameData.load_default().rivals_info.get("taunts" if taunt else "defeats", {})
	var lines: Array = all.get(info(rival_name).style, ["..."])
	return lines[randi() % lines.size()]

func _init() -> void:
	custom_minimum_size = Vector2(72, 72)

func _draw() -> void:
	var h := absi(hash(rival if not is_player else "player"))
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.42
	var skin: Color = SKINS[h % SKINS.size()]
	var hair: Color = HAIRS[(h / 7) % HAIRS.size()]
	var female: bool = false if is_player else info(rival).female
	var mustache := (h / 3) % 2 == 0
	if is_player:
		var ch: Chief = Game.state.chief
		skin = SKINS[ch.skin % SKINS.size()]
		hair = HAIRS[ch.hair % HAIRS.size()]
		female = ch.female
		mustache = ch.mustache
	# fundo
	draw_circle(c, r * 1.15, Color("#2f5fb3") if is_player else Color("#3a2f55"))
	# cabelo comprido atrás (mulher)
	if female:
		draw_rect(Rect2(c + Vector2(-r * 0.85, -r * 0.2), Vector2(r * 1.7, r * 1.05)), hair)
	# rosto
	draw_circle(c + Vector2(0, r * 0.1), r * 0.72, skin)
	# olhos
	for sx in [-1, 1]:
		draw_circle(c + Vector2(sx * r * 0.27, r * 0.02), r * 0.08, Color("#1b1b1b"))
	# bigode ou boca
	if not female and mustache:
		draw_rect(Rect2(c + Vector2(-r * 0.3, r * 0.3), Vector2(r * 0.6, r * 0.12)), hair)
	else:
		draw_line(c + Vector2(-r * 0.2, r * 0.38), c + Vector2(r * 0.2, r * 0.38), Color("#7a2b2b"), 3.0)
	# quepe
	var cap: Color = Game.state.cosmetics.uniform_color() if is_player else Color("#2a2a2a")
	draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.75), Vector2(r * 1.6, r * 0.45)), cap)
	draw_rect(Rect2(c + Vector2(-r * 0.95, -r * 0.34), Vector2(r * 1.9, r * 0.14)), cap.darkened(0.3))
	draw_circle(c + Vector2(0, -r * 0.55), r * 0.12, UiKit.ACCENT)
