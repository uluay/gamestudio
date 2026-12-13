class_name PlayerState
extends RefCounted
## Bir oyuncunun degisen durumu. Saf veri: sinyal ve sahne bagimliligi yok.

var id: int
var character_id: String
var money: int = 0
var position: int = 0
var hand: Array[String] = []  # "loud" / "polite"
var skip_next_turn: bool = false
var eliminated: bool = false


func _init(player_id: int, character: String) -> void:
	id = player_id
	character_id = character
