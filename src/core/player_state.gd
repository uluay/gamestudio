class_name PlayerState
extends RefCounted
## Bir oyuncunun degisen durumu. Saf veri: sinyal ve sahne bagimliligi yok.

var id: int
var character_id: String
var is_bot: bool = false
var money: int = 0
var position: int = 0
var hand: Array[String] = []  # Kultur Soku kart kimlikleri (ornek "G3", "K7")
var skip_next_turn: bool = false
var eliminated: bool = false
var ability_used: bool = false  # yetenek, sira tekrar gelene kadar bir kez
var next_attack_mod: int = 0     # Dedikodu D9/D10
var turns_taken: int = 0         # Nermin'in "her N turda" sayaci


func _init(player_id: int, character: String, bot: bool = false) -> void:
	id = player_id
	character_id = character
	is_bot = bot
