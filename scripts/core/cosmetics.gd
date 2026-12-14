class_name Cosmetics
extends RefCounted
## Pintura das viaturas e uniformes (só visual).

const PAINTS := {
	"classica": {"name": "Clássica", "price": 0, "color": Color(1, 1, 1)},
	"azul": {"name": "Azul real", "price": 20000, "color": Color(0.6, 0.75, 1.0)},
	"noturna": {"name": "Noturna", "price": 60000, "color": Color(0.45, 0.45, 0.55)},
	"tatica": {"name": "Tática", "price": 150000, "color": Color(0.62, 0.68, 0.5)},
	"dourada": {"name": "Dourada", "price": 1000000, "color": Color(1.0, 0.85, 0.4)},
}
const UNIFORMS := {
	"azul": {"name": "Azul marinho", "price": 0, "color": Color("#1c2f5a")},
	"preta": {"name": "Preta", "price": 15000, "color": Color("#1a1a1a")},
	"cinza": {"name": "Cinza urbano", "price": 40000, "color": Color("#5a6470")},
	"verde": {"name": "Verde campanha", "price": 90000, "color": Color("#3d5a2e")},
	"gala": {"name": "Gala dourada", "price": 800000, "color": Color("#b08a2a")},
}

var paint := "classica"
var uniform := "azul"
var owned: Array = ["paint:classica", "uniform:azul"]

static func table(kind: String) -> Dictionary:
	return PAINTS if kind == "paint" else UNIFORMS

func is_owned(kind: String, id: String) -> bool:
	return owned.has(kind + ":" + id)

func paint_color() -> Color:
	return PAINTS.get(paint, PAINTS.classica).color

func uniform_color() -> Color:
	return UNIFORMS.get(uniform, UNIFORMS.azul).color

func to_dict() -> Dictionary:
	return {"paint": paint, "uniform": uniform, "owned": owned.duplicate()}

static func from_dict(d: Dictionary) -> Cosmetics:
	var c := Cosmetics.new()
	c.paint = str(d.get("paint", "classica"))
	c.uniform = str(d.get("uniform", "azul"))
	for o in d.get("owned", ["paint:classica", "uniform:azul"]):
		if not c.owned.has(str(o)):
			c.owned.append(str(o))
	return c
