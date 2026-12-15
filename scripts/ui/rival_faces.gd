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

static var _cache := {}

## Textura carregada fora do desenho: a 1ª vez que aparece só fica pronta no quadro seguinte.
func _tex(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(path)
		queue_redraw.call_deferred()
		return null
	return _cache[path]

## Caminho do retrato (pacote Kenney Modular Characters montado por tools/make_portraits.py).
static func portrait_path(skin: int, hair: int, female: bool, mustache: bool) -> String:
	return "res://assets/portraits/chief_%d_%d_%s%s.png" % [skin % 5, hair % 5, "f" if female else "m", "_b" if mustache and not female else ""]

func _draw() -> void:
	var h := absi(hash(rival if not is_player else "player"))
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.5
	var skin := h % 5
	var hair := (h / 7) % 5
	var female: bool = false if is_player else info(rival).female
	var mustache := (h / 3) % 2 == 0
	if is_player:
		var ch: Chief = Game.state.chief
		skin = ch.skin
		hair = ch.hair
		female = ch.female
		mustache = ch.mustache
	draw_circle(c, r, Color("#0b1530"))
	draw_circle(c, r - 3, Color("#2f5fb3") if is_player else Color("#5a3f8a"))
	var tex := _tex(portrait_path(skin, hair, female, mustache))
	if tex != null:
		# Recorta o retrato em círculo: polígono com UV.
		var rr := r - 3.0
		var box := Rect2(c - Vector2(rr, rr) * 1.05, Vector2(rr, rr) * 2.1)
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in 48:
			var a := TAU * i / 48.0
			var p := c + Vector2(cos(a), sin(a)) * rr
			pts.append(p)
			uvs.append((p - box.position) / box.size)
		draw_colored_polygon(pts, Color.WHITE, uvs, tex)
	draw_arc(c, r - 1.5, 0, TAU, 48, Color("#ffd447") if is_player else Color("#0b1530"), 3.0, true)
