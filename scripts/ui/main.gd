extends Node
## Tela principal: mapa + interface.

@onready var map: CityMap = $CityMap

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#2b3a2e"))
	map.show_city(Game.current_city)
