class_name AssetCatalog
extends RefCounted
## Caminhos e âncoras dos assets (gerado por tools/import_assets.py em assets/catalog.json).

const ROOT := "res://assets/"
const FONT := "res://assets/fonts/Fredoka.ttf"
const SOUNDS := {
	"click": "res://assets/sfx/click.ogg", "tap": "res://assets/sfx/tap.ogg",
	"open": "res://assets/sfx/open.ogg", "close": "res://assets/sfx/close.ogg",
	"error": "res://assets/sfx/error.ogg", "coins": "res://assets/sfx/coins.ogg",
	"coins2": "res://assets/sfx/coins2.ogg", "punch1": "res://assets/sfx/punch1.ogg",
	"punch2": "res://assets/sfx/punch2.ogg", "punch3": "res://assets/sfx/punch3.ogg",
	"door": "res://assets/sfx/door.ogg", "success": "res://assets/sfx/success.ogg",
	"failure": "res://assets/sfx/failure.ogg", "level_up": "res://assets/sfx/level_up.ogg",
	"unlock": "res://assets/sfx/unlock.ogg",
}

var ground := {}          # chave -> {path, anchor_y}
var building_bases: Array = []
var special_bases := {}   # tipo de local -> caminho
var building_floors: Array = []
var roofs: Array = []
var police_dirs := {}
var civil := {}           # modelo -> {dir -> caminho}
var props := {}
var _tex := {}

static var _default: AssetCatalog

static func load_default() -> AssetCatalog:
	if _default == null:
		_default = AssetCatalog.new()
		var f := FileAccess.open(ROOT + "catalog.json", FileAccess.READ)
		var d: Dictionary = JSON.parse_string(f.get_as_text())
		for k in d.ground:
			_default.ground[k] = {"path": ROOT + d.ground[k].path, "anchor_y": float(d.ground[k].anchor_y)}
		_default.building_bases = d.bases.map(func(p): return ROOT + p)
		for k in d.special_bases:
			_default.special_bases[k] = ROOT + d.special_bases[k]
		_default.building_floors = d.floors.map(func(p): return ROOT + p)
		_default.roofs = d.roofs.map(func(p): return ROOT + p)
		for k in d.police:
			_default.police_dirs[k] = ROOT + d.police[k]
		for m in d.civil:
			_default.civil[m] = {}
			for k in d.civil[m]:
				_default.civil[m][k] = ROOT + d.civil[m][k]
		for k in d.props:
			_default.props[k] = ROOT + d.props[k]
	return _default

static func icon(name: String) -> String:
	return ROOT + "icons/" + name + ".png"

func police(dir: String) -> String:
	return police_dirs.get(dir, police_dirs.get("SE", ""))

## Textura com cache (evita load() repetido no desenho).
func texture(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load(path)
	return _tex[path]
