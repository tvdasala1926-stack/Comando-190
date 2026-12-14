class_name Chief
extends RefCounted
## O delegado do jogador: nome e rosto escolhidos nos Ajustes.

const SKINS := 5
const HAIRS := 5

var name := "Delegado"
var skin := 1
var hair := 0
var female := false
var mustache := true

func set_name(n: String) -> void:
	var t := n.strip_edges()
	name = t.substr(0, 20) if t != "" else "Delegado"

func cycle(part: String) -> void:
	match part:
		"skin": skin = (skin + 1) % SKINS
		"hair": hair = (hair + 1) % HAIRS
		"female":
			female = not female
			if female:
				mustache = false
		"mustache": mustache = not mustache and not female

func to_dict() -> Dictionary:
	return {"name": name, "skin": skin, "hair": hair, "female": female, "mustache": mustache}

static func from_dict(d: Dictionary) -> Chief:
	var c := Chief.new()
	c.name = str(d.get("name", "Delegado"))
	c.skin = int(d.get("skin", 1))
	c.hair = int(d.get("hair", 0))
	c.female = bool(d.get("female", false))
	c.mustache = bool(d.get("mustache", true))
	return c
