class_name CityLayout
extends RefCounted
## Decide o que vai em cada tile da cidade: chão, prédio (térreo + andares + telhado) e enfeite.
## Determinístico: mesma cidade gera sempre o mesmo mapa.

const ROAD_EVERY := 4
## Locais sem prédio: o que vai no chão.
const OPEN_KINDS := {
	"rua": "side", "avenida": "side", "cruzamento": "side", "praca": "fountain",
	"estacionamento": "asphalt", "aeroporto": "lot", "ferro_velho": "dirt", "praia": "dirt",
}
const COAST_CITIES := [6]      # cidades com mar no fundo do mapa
const TALL_KINDS := {"banco_central": 1.0, "banco": 0.5, "delegacia": 0.3, "palacio": 0.7, "museu": 0.4, "embaixada": 0.5}

static func is_road(x: int, y: int) -> bool:
	return x % ROAD_EVERY == 0 or y % ROAD_EVERY == 0

static func _h(city_id: int, x: int, y: int, salt: int) -> int:
	return absi(hash(Vector4i(city_id, x, y, salt)))

static func build(city: Dictionary) -> Dictionary:
	var cat := AssetCatalog.load_default()
	var style := "land" if int(city.id) == 1 else "city"
	var n: int = city.size
	var lo := int(city.floors[0])
	var hi := int(city.floors[1])
	var locs := {}
	for l in city.locations:
		locs[Vector2i(int(l.x), int(l.y))] = l
	var cells := {}
	for x in n:
		for y in n:
			var key := Vector2i(x, y)
			var cell := {"ground": "", "anchor_y": 33.0, "building": {}, "prop": ""}
			if is_road(x, y):
				var t := "cross" if (x % ROAD_EVERY == 0 and y % ROAD_EVERY == 0) else ("road_x" if y % ROAD_EVERY == 0 else "road_y")
				if style == "city" and int(city.id) >= 3 and t != "cross":
					# faixa de pedestre ao lado dos cruzamentos
					if t == "road_x" and (x % ROAD_EVERY == 1 or x % ROAD_EVERY == 3) and _h(city.id, x, y, 1) % 3 == 0:
						t = "walk_x"
					elif t == "road_y" and (y % ROAD_EVERY == 1 or y % ROAD_EVERY == 3) and _h(city.id, x, y, 1) % 3 == 0:
						t = "walk_y"
				_set_ground(cell, cat, style + "_" + t)
			elif int(city.id) in COAST_CITIES and y >= n - 2 and not locs.has(key):
				_set_ground(cell, cat, "city_water")
			elif locs.has(key):
				_location(cell, cat, city, locs[key], style, lo, hi)
			else:
				_filler(cell, cat, city, x, y, style, lo, hi)
			cells[key] = cell
	return {"size": n, "style": style, "cells": cells}

static func _set_ground(cell: Dictionary, cat: AssetCatalog, key: String) -> void:
	var g: Dictionary = cat.ground.get(key, cat.ground.city_side)
	cell.ground = g.path
	cell.anchor_y = g.anchor_y

static func _base_ground(style: String) -> String:
	return "land_grass" if style == "land" else "city_side"

static func _building(cat: AssetCatalog, city_id: int, x: int, y: int, base: String, total: int, with_roof: bool) -> Dictionary:
	var floors: Array = []
	var ftex: String = cat.building_floors[_h(city_id, x, y, 3) % cat.building_floors.size()]
	for i in maxi(0, total - 1):
		floors.append(ftex)
	var roof := ""
	if with_roof:
		roof = cat.roofs[_h(city_id, x, y, 4) % cat.roofs.size()]
	return {"base": base, "floors": floors, "roof": roof}

static func _location(cell: Dictionary, cat: AssetCatalog, city: Dictionary, loc: Dictionary, style: String, lo: int, hi: int) -> void:
	var kind: String = loc.kind
	var x := int(loc.x)
	var y := int(loc.y)
	if OPEN_KINDS.has(kind):
		var g: String = OPEN_KINDS[kind]
		var key := ("land_" if g == "dirt" else "city_") + g
		if style == "land" and g == "fountain":
			key = "land_grass"
			cell.prop = cat.props.tree
		elif style == "land" and g == "side":
			key = "land_dirt"
		_set_ground(cell, cat, key)
		if g == "side":
			cell.prop = cat.props.lamp_a
		return
	_set_ground(cell, cat, _base_ground(style))
	var base: String = cat.special_bases.get(kind, cat.building_bases[_h(city.id, x, y, 2) % cat.building_bases.size()])
	var total := lo
	if TALL_KINDS.has(kind):
		total = int(round(lerpf(lo, hi, TALL_KINDS[kind]))) + (1 if kind == "banco_central" else 0)
	total = maxi(1, total)
	cell.building = _building(cat, city.id, x, y, base, total, style == "land" and kind == "casa")

static func _filler(cell: Dictionary, cat: AssetCatalog, city: Dictionary, x: int, y: int, style: String, lo: int, hi: int) -> void:
	var r := _h(city.id, x, y, 5) % 100
	if style == "land":
		if r < 45:
			_set_ground(cell, cat, "land_grass")
			var base: String = cat.building_bases[_h(city.id, x, y, 2) % cat.building_bases.size()]
			cell.building = _building(cat, city.id, x, y, base, 1, _h(city.id, x, y, 6) % 4 != 0)
		elif r < 75:
			_set_ground(cell, cat, "land_grass" if r % 2 == 0 else "land_grass2")
			cell.prop = cat.props.tree
		elif r < 85:
			_set_ground(cell, cat, "land_dirt")
		else:
			_set_ground(cell, cat, "land_grass2")
		return
	if r < 64:
		_set_ground(cell, cat, "city_side")
		var base: String = cat.building_bases[_h(city.id, x, y, 2) % cat.building_bases.size()]
		var total := lo + _h(city.id, x, y, 7) % (hi - lo + 1)
		# Um terço dos prédios fica baixo, para não esconder as ruas.
		if _h(city.id, x, y, 9) % 3 == 0:
			total = maxi(1, lo - 1)
		cell.building = _building(cat, city.id, x, y, base, total, total <= 2 and _h(city.id, x, y, 8) % 3 == 0)
	elif r < 80:
		_set_ground(cell, cat, "city_park")
		cell.prop = cat.props.tree
	else:
		_set_ground(cell, cat, "city_side")
		cell.prop = [cat.props.tree, cat.props.lamp_b, cat.props.bench_a][r % 3]
