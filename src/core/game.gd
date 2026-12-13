class_name RaconGame
extends RefCounted
## Oyun durumu ve kural akisi. Saf mantik: arayuz ve (ileride) ag katmani bunu surer.
##
## Kullanim:
##   var game := RaconGame.new(data, setup)   # setup: {"characters": [...], "bots": [...], "seed": int}
##   while not game.is_over():
##       var events := game.advance()        # bir adim; olay listesi doner
##       if game.pending: events = game.submit(secim)   # insan karari
## Botlarin kararlari icerde RaconBot ile verilir. Kurallar tools/balance-sim/racon_sim.py ile aynidir.

enum Phase { TURN_START, LAND, TURN_END, GAME_OVER }

const MAX_ROUNDS := 400  # guvenlik siniri; 1 bolgede Aga kuraliyla pratikte ulasilmaz
## Kendi olayi olmayan odemeler icin "payment" olayi yayilir (kira, saldiri bedeli ve cezanin kendi olayi var).
const BANK_REASONS: Array[String] = ["fatura", "karakol", "dolmus", "dedikodu"]

var data: RaconData
var board: RaconBoard
var streets: RaconStreets
var bank: RaconBank
var dice: RaconDice
var players: Array[PlayerState] = []
var current: int = 0
var round_number: int = 1
var phase: Phase = Phase.TURN_START
var winner: int = -1
var win_reason: String = ""
var pending: Dictionary = {}  # insan karari bekleniyorsa: {kind, player, options, context}

var kultur_deck: Array[String] = []
var kultur_discard: Array[String] = []
var dedikodu_deck: Array = []
var effects: Array[Dictionary] = []

var _events: Array[Dictionary] = []
var _continuation: Callable
var _kultur_types: Dictionary = {}  # kart id -> "loud"/"polite"
var _kultur_names: Dictionary = {}  # kart id -> ad
var _dedikodu_by_id: Dictionary = {}


## setup: {"characters": Array[String], "bots": Array[bool], "seed": int}
func _init(game_data: RaconData, setup: Dictionary) -> void:
	data = game_data
	board = RaconBoard.new(data.board)
	streets = RaconStreets.new(data, board)
	bank = RaconBank.new(data, board, streets)
	dice = RaconDice.new(int(setup.get("seed", 0)), int(data.rules["dice_sides"]))
	for card: Dictionary in data.cards["kultur"]:
		_kultur_types[card["id"]] = card["type"]
		_kultur_names[card["id"]] = card["name"]
		kultur_deck.append(card["id"])
	dice.shuffle(kultur_deck)
	dedikodu_deck = (data.cards["dedikodu"] as Array).duplicate()
	dice.shuffle(dedikodu_deck)
	for card: Dictionary in data.cards["dedikodu"]:
		_dedikodu_by_id[card["id"]] = card
	var chars: Array = setup["characters"]
	var bots: Array = setup.get("bots", [])
	for i in chars.size():
		var p := PlayerState.new(i, chars[i], i < bots.size() and bool(bots[i]))
		p.money = int(data.rules["start_money"])
		players.append(p)
	for p in players:
		for _i in int(data.rules["start_hand"]):
			_draw_kultur(p)


# --------------------------------------------------------------------- disari acik API

func is_over() -> bool:
	return phase == Phase.GAME_OVER


func current_player() -> PlayerState:
	return players[current]


func card_type(card_id: String) -> String:
	return _kultur_types.get(card_id, "")


## Kultur Soku kartinin adi ("Davul Zurna Baskini").
func card_name(card_id: String) -> String:
	return String(_kultur_names.get(card_id, card_id))


func dedikodu_card(card_id: String) -> Dictionary:
	return _dedikodu_by_id.get(card_id, {})


func character_ability(p: PlayerState) -> Dictionary:
	return (data.characters[p.character_id] as Dictionary)["ability"]


func alive_players() -> Array[PlayerState]:
	var out: Array[PlayerState] = []
	for p in players:
		if not p.eliminated:
			out.append(p)
	return out


func wealth(p: PlayerState) -> int:
	return p.money + streets.street_wealth(p.id)


## Bir adim ilerler. Insan karari bekleniyorsa bos doner.
func advance() -> Array[Dictionary]:
	_events = []
	if not pending.is_empty() or is_over():
		return _flush()
	match phase:
		Phase.TURN_START:
			_turn_start()
		Phase.LAND:
			_land()
		Phase.TURN_END:
			_turn_end()
	return _flush()


## Bekleyen insan kararini cevaplar.
func submit(option_id: String) -> Array[Dictionary]:
	_events = []
	if pending.is_empty():
		return _flush()
	var valid := false
	for o: Dictionary in pending["options"]:
		if o["id"] == option_id:
			valid = true
	if not valid:
		push_warning("Gecersiz secim: %s" % option_id)
		return _flush()
	var cont := _continuation
	pending = {}
	_continuation = Callable()
	cont.call(option_id)
	return _flush()


# --------------------------------------------------------------------- tur akisi

func _turn_start() -> void:
	var p := current_player()
	effects = effects.filter(func(e: Dictionary) -> bool: return e["owner"] != p.id)
	p.ability_used = false
	_emit("turn_start", {"player": p.id, "round": round_number})
	if p.skip_next_turn:
		p.skip_next_turn = false
		_emit("skip_turn", {"player": p.id})
		_set_phase(Phase.TURN_END)
		return
	_ask(p.id, "roll", [_opt("roll", "Zar at")], {}, _on_roll)


func _on_roll(_choice: String) -> void:
	var p := current_player()
	var pair := dice.roll_pair()
	var total := pair[0] + pair[1]
	p.turns_taken += 1
	_emit("roll", {"player": p.id, "dice": pair, "total": total})
	var ab := character_ability(p)
	if ab["type"] == "move_adjust" and int(ab["value"]) > 0 and p.turns_taken % int(ab.get("every", 1)) == 0:
		var v := int(ab["value"])
		var opts: Array[Dictionary] = [_opt("0", "Olduğu gibi (%d kare)" % total)]
		if not ab.get("forward_only", false) and total - v >= 1:
			opts.append(_opt(str(-v), "%d kare (-%d)" % [total - v, v]))
		opts.append(_opt(str(v), "%d kare (+%d)" % [total + v, v]))
		_ask(p.id, "move_adjust", opts, {"total": total}, func(c: String) -> void: _move_by(total, int(c)))
	else:
		_move_by(total, 0)


func _move_by(total: int, adjust: int) -> void:
	var p := current_player()
	if adjust != 0:
		_emit("move_adjust", {"player": p.id, "delta": adjust})
	var steps := total + adjust
	for e in effects:
		if e["type"] == "move_cap":
			steps = mini(steps, int(e["value"]))
	var from := p.position
	var r := board.advance(p.position, steps)
	p.position = r["position"]
	_emit("move", {"player": p.id, "from": from, "to": p.position, "steps": steps})
	if r["passed_start"]:
		_otogar_bonus(p)
	_set_phase(Phase.LAND)


func _otogar_bonus(p: PlayerState) -> void:
	p.money += int(data.rules["otogar_bonus_money"])
	var drawn: Array[String] = []
	for _i in int(data.rules["otogar_bonus_cards"]):
		var c := _draw_kultur(p)
		if c != "":
			drawn.append(c)
	_emit("otogar", {"player": p.id, "money": int(data.rules["otogar_bonus_money"]), "cards": drawn})


func _turn_end() -> void:
	if is_over():
		return
	var n := players.size()
	for k in range(1, n + 1):
		var idx := (current + k) % n
		if not players[idx].eliminated:
			if idx <= current:
				round_number += 1
			current = idx
			break
	if round_number > MAX_ROUNDS:
		_finish_by_wealth()
		return
	_set_phase(Phase.TURN_START)


# --------------------------------------------------------------------- kareler

func _land() -> void:
	var p := current_player()
	var sq := p.position
	_emit("land", {"player": p.id, "square": sq})
	match board.square_type(sq):
		"street":
			_land_street(p, sq)
			return
		"fatura":
			_charge(p, int(data.rules["fatura"]), -1, "fatura")
		"baskin":
			_go_karakol(p, _end_turn_cb())
			return
		"dedikodu":
			_draw_dedikodu(p, _end_turn_cb())
			return
		"kart":
			var c := _draw_kultur(p)
			_emit("card_drawn", {"player": p.id, "card": c, "hand_full": c == ""})
		"dolmus":
			_maybe_dolmus(p)
			return
		_:
			pass  # Otogar, Karakol (cay icer), Cay Ocagi
	_set_phase(Phase.TURN_END)


func _end_turn_cb() -> Callable:
	return func() -> void: _set_phase(Phase.TURN_END)


func _go_karakol(p: PlayerState, done: Callable) -> void:
	p.position = board.first_of_type("karakol")
	_emit("to_karakol", {"player": p.id})
	var fine := int(data.rules["baskin_fine"])
	var opts: Array[Dictionary] = [_opt("wait", "1 tur bekle")]
	if p.money >= fine:
		opts.insert(0, _opt("pay", "%d TL öde" % fine))
	_ask(p.id, "karakol", opts, {"fine": fine}, func(c: String) -> void:
		if c == "pay":
			_charge(p, fine, -1, "karakol")
			_emit("karakol_paid", {"player": p.id})
		else:
			p.skip_next_turn = true
			_emit("karakol_wait", {"player": p.id})
		done.call())


func _maybe_dolmus(p: PlayerState) -> void:
	var fee := int(data.rules["dolmus_fee"])
	if p.money < fee:
		_set_phase(Phase.TURN_END)
		return
	var other := board.next_of_type(p.position, "dolmus")
	_ask(p.id, "dolmus", [_opt("go", "%d TL öde, diğer durağa geç" % fee), _opt("stay", "Kal")],
			{"to": other, "fee": fee}, func(c: String) -> void:
		if c == "go":
			_charge(p, fee, -1, "dolmus")
			if not p.eliminated:
				var from := p.position
				p.position = other
				_emit("dolmus", {"player": p.id, "from": from, "to": other})
		_set_phase(Phase.TURN_END))


# --------------------------------------------------------------------- sokak

func _land_street(p: PlayerState, sq: int) -> void:
	var owner_id := streets.owner_of(sq)
	var price := streets.price(sq)
	if owner_id == RaconStreets.NO_OWNER:
		if p.money < price:
			_emit("cannot_afford", {"player": p.id, "street": sq, "price": price})
			_set_phase(Phase.TURN_END)
			return
		_ask(p.id, "buy", [_opt("buy", "%d TL öde, satın al" % price), _opt("pass", "Geç")],
				{"street": sq, "price": price}, func(c: String) -> void:
			if c == "buy":
				p.money -= price
				streets.set_owner(sq, p.id)
				_emit("buy", {"player": p.id, "street": sq, "price": price})
				_check_win()
			else:
				_emit("pass", {"player": p.id, "street": sq})
			_set_phase(Phase.TURN_END))
		return
	if owner_id == p.id:
		_set_phase(Phase.TURN_END)
		return
	var owner := players[owner_id]
	var rent := streets.rent(sq)
	var opts: Array[Dictionary] = [_opt("rent", "Kira öde (%d TL)" % rent)]
	if attack_allowed(p):
		var tek := streets.tekinsizlik(sq)
		for t: String in _hand_types(p):
			var power := card_power(p, t, tek) + p.next_attack_mod
			var cut := opponent_card_cut(owner)
			if cut > 0:
				power -= mini(cut, RaconCardRules.card_power(data.rules, t, tek))
			var pw := RaconAttackResolver.attacker_win_probability(power, defense_base(owner, sq))
			opts.append(_opt("attack_" + t, "Saldır: «%s» (%s, +%d, kazanma ~%%%d)" % [
				card_name(_first_card_of_type(p, t)), _type_label(t), power, roundi(pw * 100)]))
	_ask(p.id, "rent_or_attack", opts, {"street": sq, "owner": owner_id, "rent": rent}, func(c: String) -> void:
		if c == "rent":
			_charge(p, rent, owner_id, "rent")
			_emit("rent", {"player": p.id, "owner": owner_id, "street": sq, "amount": rent})
			_set_phase(Phase.TURN_END)
		else:
			_start_attack(p, owner, sq, c.trim_prefix("attack_")))


func attack_allowed(p: PlayerState) -> bool:
	if p.hand.is_empty():
		return false
	for e in effects:
		if e["type"] == "no_attack":
			return false
	return true


# --------------------------------------------------------------------- saldiri

## Kart gucu + karakter bonusu (yetenek kullanilmadiysa). commit: yetenegi harca.
func card_power(p: PlayerState, ctype: String, tek: int, commit: bool = false) -> int:
	var power := RaconCardRules.card_power(data.rules, ctype, tek)
	var ab := character_ability(p)
	if ab["type"] == "card_bonus" and ab["card_type"] == ctype and not p.ability_used:
		power += int(ab["value"])
		if commit:
			p.ability_used = true
	return power


## Savunma tabani: sokak bonusu (+Aga, +himaye; D1 etkisi) + Riza yetenegi.
func defense_base(o: PlayerState, sq: int, commit: bool = false) -> int:
	var stripped := false
	for e in effects:
		if e["type"] == "no_def_bonus" and e["owner"] == o.id and e["street"] == sq:
			stripped = true
	var bonus := streets.defense_bonus(sq, stripped)
	var ab := character_ability(o)
	if ab["type"] == "defense_bonus" and not o.ability_used:
		bonus += int(ab["value"])
		if commit:
			o.ability_used = true
	return bonus


## Sukriye: rakibin actigi kartin gucunu dusurur (kullanilmadiysa).
func opponent_card_cut(p: PlayerState) -> int:
	var ab := character_ability(p)
	if ab["type"] == "reduce_opponent_card" and not p.ability_used:
		return int(ab["value"])
	return 0


func _start_attack(a: PlayerState, o: PlayerState, sq: int, ctype: String) -> void:
	var tek := streets.tekinsizlik(sq)
	var raw := RaconCardRules.card_power(data.rules, ctype, tek)
	var a_mod := card_power(a, ctype, tek, true) + a.next_attack_mod
	a.next_attack_mod = 0
	var card_id := _take_card_of_type(a, ctype)
	var a_cut := opponent_card_cut(o)
	var a_mod_eff := a_mod - mini(a_cut, raw) if a_cut > 0 else a_mod
	_emit("attack", {"attacker": a.id, "defender": o.id, "street": sq, "card": card_id, "power": a_mod})
	var base := defense_base(o, sq)
	var b_cut := opponent_card_cut(a)
	var opts: Array[Dictionary] = []
	var p_none := RaconAttackResolver.attacker_win_probability(a_mod_eff, base)
	opts.append(_opt("none", "Kart açma (kazanma %%%d)" % roundi((1.0 - p_none) * 100)))
	for t: String in _hand_types(o):
		var cp := card_power(o, t, tek)
		if b_cut > 0:
			cp -= mini(b_cut, cp)
		var pt := RaconAttackResolver.attacker_win_probability(a_mod_eff, base + cp)
		opts.append(_opt(t, "Aç: «%s» (%s, +%d, kazanma %%%d)" % [
			card_name(_first_card_of_type(o, t)), _type_label(t), cp, roundi((1.0 - pt) * 100)]))
	_ask(o.id, "defend", opts, {"attacker": a.id, "street": sq, "attack_power": a_mod_eff, "defense_base": base},
			func(c: String) -> void: _resolve_attack(a, o, sq, a_mod_eff, a_cut, b_cut, c))


func _resolve_attack(a: PlayerState, o: PlayerState, sq: int, a_mod: int, a_cut: int, b_cut: int, choice: String) -> void:
	var tek := streets.tekinsizlik(sq)
	var price := streets.price(sq)
	var rent := streets.rent(sq)
	if a_cut > 0:
		o.ability_used = true
	var d_mod := defense_base(o, sq, true)
	var d_card := ""
	if choice != "none":
		var cp := card_power(o, choice, tek, true)
		if b_cut > 0:
			cp -= mini(b_cut, cp)
			a.ability_used = true
		d_mod += cp
		d_card = _take_card_of_type(o, choice)
	if streets.has_himaye(sq):
		streets.set_himaye(sq, false)
	var ar := dice.roll()
	var dr := dice.roll()
	var won := RaconAttackResolver.attacker_wins(a_mod, d_mod, ar, dr)
	_emit("attack_result", {"attacker": a.id, "defender": o.id, "street": sq, "won": won,
		"attack_roll": ar, "defense_roll": dr, "attack_mod": a_mod, "defense_mod": d_mod, "defense_card": d_card})
	if won:
		var pay := int(price * float(data.rules["attack_win_pays_fraction"]))
		_charge(a, pay, o.id, "capture")
		if not a.eliminated:
			streets.set_owner(sq, a.id)
			_emit("capture", {"player": a.id, "from": o.id, "street": sq, "paid": pay})
			_check_win()
	else:
		var penalty := int(data.rules["attack_loss_rent_multiplier"]) * rent
		_charge(a, penalty, o.id, "penalty")
		_emit("attack_penalty", {"player": a.id, "owner": o.id, "amount": penalty})
	_set_phase(Phase.TURN_END)


# --------------------------------------------------------------------- Dedikodu

func _draw_dedikodu(p: PlayerState, done: Callable) -> void:
	var card: Dictionary = dedikodu_deck.pop_front()
	dedikodu_deck.append(card)
	_emit("dedikodu", {"player": p.id, "card": card["id"]})
	var v := int(card["value"])
	match String(card["effect"]):
		"no_defense_bonus_own_most_uncanny":
			var mine := streets.streets_of(p.id)
			if not mine.is_empty():
				var best := mine[0]
				for s in mine:
					if streets.tekinsizlik(s) > streets.tekinsizlik(best):
						best = s
				effects.append({"type": "no_def_bonus", "owner": p.id, "street": best})
		"move_cap":
			effects.append({"type": "move_cap", "owner": p.id, "value": v})
		"tek_down_own":
			var cands := streets.streets_of(p.id).filter(func(s: int) -> bool:
				return streets.tekinsizlik(s) > int(data.rules["tekinsizlik_min"]))
			if not cands.is_empty():
				_choose_street(p, "tek_down", cands, func(s: int) -> void:
					streets.change_tekinsizlik(s, -v)
					_emit("tek_change", {"street": s, "value": streets.tekinsizlik(s)})
					done.call())
				return
		"tek_up_chosen":
			var cands := street_list_all().filter(func(s: int) -> bool:
				return streets.tekinsizlik(s) < int(data.rules["tekinsizlik_max"]))
			if not cands.is_empty():
				_choose_street(p, "tek_up", cands, func(s: int) -> void:
					if s >= 0:
						streets.change_tekinsizlik(s, v)
						_emit("tek_change", {"street": s, "value": streets.tekinsizlik(s)})
					done.call())
				return
		"bank_gain":
			p.money += v
			_emit("bank_gain", {"player": p.id, "amount": v})
		"no_attack":
			effects.append({"type": "no_attack", "owner": p.id})
		"draw_kultur":
			for _i in v:
				var c := _draw_kultur(p)
				_emit("card_drawn", {"player": p.id, "card": c, "hand_full": c == ""})
		"discard_kultur":
			for _i in v:
				if not p.hand.is_empty():
					var c: String = p.hand[dice.roll() % p.hand.size()]
					p.hand.erase(c)
					kultur_discard.append(c)
					_emit("card_discarded", {"player": p.id, "card": c})
		"next_attack_mod":
			p.next_attack_mod += v
		"pay_bank":
			_charge(p, v, -1, "dedikodu")
		"collect_from_each":
			for q in alive_players():
				if q != p:
					_charge(q, v, p.id, "dedikodu")
		"skip_next_turn":
			p.skip_next_turn = true
		"free_dolmus_forward":
			var to := board.next_of_type(p.position, "dolmus")
			var from := p.position
			p.position = to
			_emit("dolmus", {"player": p.id, "from": from, "to": to})
		"go_karakol":
			_go_karakol(p, done)
			return
		"collect_from_right":
			var q := _right_of(p)
			if q:
				_charge(q, v, p.id, "dedikodu")
		"advance_to_start":
			var from := p.position
			p.position = 0
			_emit("move", {"player": p.id, "from": from, "to": 0, "steps": board.square_count - from})
			_otogar_bonus(p)
		"steal_card_from_left":
			var q := _left_of(p)
			if q and not q.hand.is_empty() and p.hand.size() < int(data.rules["hand_cap"]):
				var c: String = q.hand[dice.roll() % q.hand.size()]
				q.hand.erase(c)
				p.hand.append(c)
				_emit("card_stolen", {"player": p.id, "from": q.id, "card": c})
		"himaye_token":
			if streets.himaye_count() < int(data.rules["himaye_tokens"]):
				var cands := streets.streets_of(p.id).filter(func(s: int) -> bool: return not streets.has_himaye(s))
				if not cands.is_empty():
					_choose_street(p, "himaye", cands, func(s: int) -> void:
						streets.set_himaye(s, true)
						_emit("himaye", {"player": p.id, "street": s})
						done.call())
					return
	done.call()


func street_list_all() -> Array[int]:
	return board.street_indices()


func _choose_street(p: PlayerState, kind: String, cands: Array, cb: Callable) -> void:
	var opts: Array[Dictionary] = []
	for s: int in cands:
		opts.append(_opt(str(s), "%s (tekinsizlik %d)" % [board.square_name(s), streets.tekinsizlik(s)]))
	if kind == "tek_up":
		opts.append(_opt("-1", "Hiçbiri"))
	_ask(p.id, "choose_street_" + kind, opts, {"streets": cands}, func(c: String) -> void: cb.call(int(c)))


# --------------------------------------------------------------------- yardimcilar

func _draw_kultur(p: PlayerState) -> String:
	if p.hand.size() >= int(data.rules["hand_cap"]):
		return ""
	if kultur_deck.is_empty():
		if kultur_discard.is_empty():
			return ""
		kultur_deck = kultur_discard
		kultur_discard = []
		dice.shuffle(kultur_deck)
	var c: String = kultur_deck.pop_back()
	p.hand.append(c)
	return c


func _hand_types(p: PlayerState) -> Array[String]:
	var out: Array[String] = []
	for c in p.hand:
		var t := card_type(c)
		if not out.has(t):
			out.append(t)
	out.sort()
	return out


## Elde verilen tipteki ilk kart; saldiri/savunmada acilacak olan budur.
func _first_card_of_type(p: PlayerState, ctype: String) -> String:
	for c in p.hand:
		if card_type(c) == ctype:
			return c
	return ""


func _take_card_of_type(p: PlayerState, ctype: String) -> String:
	for c in p.hand:
		if card_type(c) == ctype:
			p.hand.erase(c)
			kultur_discard.append(c)
			return c
	return ""


func _type_label(t: String) -> String:
	return "Gürültülü" if t == "loud" else "Kibar"


func _charge(p: PlayerState, amount: int, to: int, reason: String) -> void:
	if amount <= 0 or p.eliminated:
		return
	var r := bank.charge(players, p.id, amount, to)
	for s: int in r["sold"]:
		_emit("forced_sale", {"player": p.id, "street": s,
			"amount": int(streets.price(s) * float(data.rules["sell_fraction"]))})
	if reason in BANK_REASONS and int(r["paid"]) > 0:
		_emit("payment", {"player": p.id, "to": to, "amount": int(r["paid"]), "reason": reason})
	if r["bankrupt"]:
		kultur_discard.append_array(r["discarded"])
		effects = effects.filter(func(e: Dictionary) -> bool: return e["owner"] != p.id)
		_emit("bankrupt", {"player": p.id, "reason": reason})
		var alive := alive_players()
		if alive.size() == 1:
			_finish(alive[0].id, "last")


func _left_of(p: PlayerState) -> PlayerState:
	var n := players.size()
	for k in range(1, n):
		var q := players[(p.id + k) % n]
		if not q.eliminated:
			return q
	return null


func _right_of(p: PlayerState) -> PlayerState:
	var n := players.size()
	for k in range(1, n):
		var q := players[(p.id - k + n) % n]
		if not q.eliminated:
			return q
	return null


func _check_win() -> void:
	var need := int(data.rules["agha_regions_to_win"])
	for p in alive_players():
		var regs := streets.agha_regions(p.id)
		if regs.size() >= need:
			_finish(p.id, "agha", regs)
			return


func _finish(pid: int, reason: String, regions: Array[String] = []) -> void:
	if is_over():
		return
	winner = pid
	win_reason = reason
	phase = Phase.GAME_OVER
	pending = {}
	_continuation = Callable()
	_emit("game_over", {"winner": pid, "reason": reason, "regions": regions})


func _finish_by_wealth() -> void:
	var best: PlayerState = null
	for p in alive_players():
		if best == null or wealth(p) > wealth(best):
			best = p
	_finish(best.id, "wealth")


func _set_phase(next: Phase) -> void:
	if phase != Phase.GAME_OVER:
		phase = next


func _opt(id: String, label: String) -> Dictionary:
	return {"id": id, "label": label}


## Karar iste: bot ise hemen karar verir, insan ise pending'e yazar ve bekler.
func _ask(player_id: int, kind: String, options: Array[Dictionary], context: Dictionary, cont: Callable) -> void:
	if is_over():
		return
	var p := players[player_id]
	if p.is_bot:
		var choice := RaconBot.decide(self, p, kind, options, context)
		cont.call(choice)
		return
	pending = {"kind": kind, "player": player_id, "options": options, "context": context}
	_continuation = cont


func _emit(type: String, payload: Dictionary) -> void:
	payload["type"] = type
	_events.append(payload)


func _flush() -> Array[Dictionary]:
	var out := _events
	_events = []
	return out
