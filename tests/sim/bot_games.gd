extends SceneTree
## Bot-bot oyunlari calistirip Python simulatorle karsilastirma icin ozet basar.
## Calistirma: godot --headless --path . -s res://tests/sim/bot_games.gd -- <oyun_sayisi> <oyuncu_sayisi>

const CHARS: Array[String] = ["cano", "berkcan", "nermin", "riza", "sukriye"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 500
	var n := int(args[1]) if args.size() > 1 else 4
	var data := RaconData.load_default()
	var rounds: Array[int] = []
	var reasons := {}
	var char_wins := {}
	var char_seats := {}
	var errors := 0
	for g in games:
		var chars: Array = CHARS.duplicate()
		var rng := RandomNumberGenerator.new()
		rng.seed = g * 7919 + 13
		for i in range(chars.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp: String = chars[i]
			chars[i] = chars[j]
			chars[j] = tmp
		chars = chars.slice(0, n)
		var bots: Array = []
		for i in n:
			bots.append(true)
		var game := RaconGame.new(data, {"characters": chars, "bots": bots, "seed": g + 1})
		var steps := 0
		while not game.is_over() and steps < 200000:
			game.advance()
			steps += 1
			if not game.pending.is_empty():
				errors += 1
				break
		if not game.is_over():
			errors += 1
			continue
		rounds.append(game.round_number)
		reasons[game.win_reason] = int(reasons.get(game.win_reason, 0)) + 1
		for c: String in chars:
			char_seats[c] = int(char_seats.get(c, 0)) + 1
		var wc: String = game.players[game.winner].character_id
		char_wins[wc] = int(char_wins.get(wc, 0)) + 1
	rounds.sort()
	var med := rounds[rounds.size() / 2] if not rounds.is_empty() else -1
	print("oyun=%d oyuncu=%d hata=%d medyan_tur=%d p90=%d" % [games, n, errors, med,
		rounds[int(rounds.size() * 0.9)] if not rounds.is_empty() else -1])
	print("bitis: ", reasons)
	for c in CHARS:
		var seats := int(char_seats.get(c, 0))
		if seats > 0:
			var rate := float(char_wins.get(c, 0)) / seats
			print("  %-8s kazanma %.1f%%  (adil pay %.1f%%, oran %.2f)" % [c, rate * 100, 100.0 / n, rate * n])
	quit(0 if errors == 0 else 1)
