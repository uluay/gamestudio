extends Control
## Gecici acilis ekrani: veriyi yukler, dogrular, sonucu gosterir.

@onready var _label: Label = $Label


func _ready() -> void:
	var data := RaconData.load_default()
	var errors := data.validate()
	if errors.is_empty():
		var board := RaconBoard.new(data.board)
		_label.text = "RACON\nMahalle Senin mi?\n\nVeri yuklendi:\n%d kare, %d sokak\n%d karakter" % [
			board.square_count, board.street_indices().size(), data.characters.size()]
	else:
		_label.text = "Veri hatasi:\n" + "\n".join(errors)
