class_name RaconBot
extends RefCounted
## Bilgisayar oyuncusu karar sezgileri. tools/balance-sim/racon_sim.py "rational" politikasinin birebir portu.
##
## Kullanim (RaconGame icinden):
##   var choice := RaconBot.decide(game, player, "buy", options, {"street": 5, "price": 160})
## Donen deger, options icindeki bir "id" degeridir.

const RESERVE := 100            # satin alirken elde tutulan para (set tamamlarken 0)
const KARAKOL_PAY_MIN := 150    # bu paranin ustundeyse ceza oder, altindaysa bekler
const DOLMUS_MIN := 500         # dolmusa binmeyi dusunmek icin gereken para
const CARD_VALUE := 30          # bir Kultur Soku kartinin para karsiligi (sezgi)
const DEFENDER_RESPONSE_GUESS := 0.6  # savunanin kart acma ihtimali tahmini
const SET_BONUS := {2: 150, 1: 40}    # bolgede sahip olunan sokak sayisina gore ele gecirme degeri
const SQUARE_BASKIN := -60
const SQUARE_KART := 30


## Karar ver: options icinden bir id dondurur.
static func decide(game: RaconGame, p: PlayerState, kind: String, options: Array[Dictionary], context: Dictionary) -> String:
	var ids: Array[String] = []
	for o in options:
		ids.append(String(o["id"]))
	var choice := ""
	match kind:
		"roll":
			choice = "roll"
		"buy":
			choice = _decide_buy(game, p, int(context["street"]))
		"rent_or_attack":
			choice = _decide_rent_or_attack(game, p, int(context["street"]), ids)
		"defend":
			choice = _decide_defend(game, p, context, ids)
		"move_adjust":
			choice = _decide_move_adjust(game, p, int(context["total"]), ids)
		"karakol":
			choice = "pay" if p.money >= KARAKOL_PAY_MIN else "wait"
		"dolmus":
			choice = _decide_dolmus(game, p, int(context["to"]), int(context["fee"]))
		"choose_street_tek_down":
			choice = _pick_tek_down(game, ids)
		"choose_street_tek_up":
			choice = _pick_tek_up(game, p, ids)
		"choose_street_himaye":
			choice = _pick_himaye(game, ids)
	if not ids.has(choice):
		choice = ids[0]
	return choice


static func _decide_buy(game: RaconGame, p: PlayerState, sq: int) -> String:
	var region := game.board.region_of(sq)
	var owned := game.streets.owned_in_region(p.id, region)
	var need := game.board.streets_in_region(region).size()
	var reserve := 0 if owned == need - 1 else RESERVE
	return "buy" if p.money - game.streets.price(sq) >= reserve else "pass"


## En guclu kart tipi (karakter bonusu dahil).
static func best_card_type(game: RaconGame, p: PlayerState, tek: int) -> String:
	var best := ""
	var best_power := -999
	for t in ["loud", "polite"]:
		var has := false
		for c in p.hand:
			if game.card_type(c) == t:
				has = true
		if has:
			var pw := game.card_power(p, t, tek)
			if pw > best_power:
				best = t
				best_power = pw
	return best


## Saldirinin beklenen servet degisimi.
static func attack_ev(game: RaconGame, a: PlayerState, o: PlayerState, sq: int, ctype: String) -> float:
	var tek := game.streets.tekinsizlik(sq)
	var price := game.streets.price(sq)
	var rent := game.streets.rent(sq)
	var pen := int(game.data.rules["attack_loss_rent_multiplier"]) * rent
	var a_mod := game.card_power(a, ctype, tek) + a.next_attack_mod
	var d_base := game.defense_base(o, sq)
	var p_win: float
	if not o.hand.is_empty():
		var r := DEFENDER_RESPONSE_GUESS
		p_win = (1.0 - r) * RaconAttackResolver.p_greater(d_base - a_mod) + r * 0.5 * (
				RaconAttackResolver.p_greater(d_base + 1 - a_mod) + RaconAttackResolver.p_greater(d_base + 3 - a_mod))
	else:
		p_win = RaconAttackResolver.p_greater(d_base - a_mod)
	var owned := game.streets.owned_in_region(a.id, game.board.region_of(sq))
	var gain := float(game.data.rules["attack_win_pays_fraction"]) * price + float(SET_BONUS.get(owned, 0))
	return p_win * gain - (1.0 - p_win) * pen - CARD_VALUE


static func _decide_rent_or_attack(game: RaconGame, p: PlayerState, sq: int, ids: Array[String]) -> String:
	if not game.attack_allowed(p):
		return "rent"
	var tek := game.streets.tekinsizlik(sq)
	var ctype := best_card_type(game, p, tek)
	if ctype == "" or not ids.has("attack_" + ctype):
		return "rent"
	var price := game.streets.price(sq)
	var rent := game.streets.rent(sq)
	var pen := int(game.data.rules["attack_loss_rent_multiplier"]) * rent
	if p.money < maxf(price * float(game.data.rules["attack_win_pays_fraction"]), pen):
		return "rent"
	var o := game.players[game.streets.owner_of(sq)]
	return "attack_" + ctype if attack_ev(game, p, o, sq, ctype) > -rent else "rent"


static func _decide_defend(game: RaconGame, o: PlayerState, ctx: Dictionary, ids: Array[String]) -> String:
	var sq := int(ctx["street"])
	var a := game.players[int(ctx["attacker"])]
	var tek := game.streets.tekinsizlik(sq)
	var price := game.streets.price(sq)
	var rent := game.streets.rent(sq)
	var pen_mult := int(game.data.rules["attack_loss_rent_multiplier"])
	var base := int(ctx["defense_base"])
	var a_mod := int(ctx["attack_power"])
	var cut := game.opponent_card_cut(a)
	var best := "none"
	var best_v := -INF
	for t in ["none", "loud", "polite"]:
		if not ids.has(t):
			continue
		var cp := 0
		if t != "none":
			cp = game.card_power(o, t, tek)
			if cut > 0:
				cp -= mini(cut, cp)
		var pa := RaconAttackResolver.p_greater(base + cp - a_mod)
		var v := (1.0 - pa) * pen_mult * rent - pa * float(game.data.rules["attack_win_pays_fraction"]) * price \
				- (CARD_VALUE if t != "none" else 0)
		if v > best_v:
			best = t
			best_v = v
	return best


## Bir karenin bot icin degeri (Nermin ve Dolmus kararlari).
static func square_score(game: RaconGame, p: PlayerState, sq: int) -> float:
	var t := game.board.square_type(sq)
	match t:
		"street":
			var owner_id := game.streets.owner_of(sq)
			var price := game.streets.price(sq)
			if owner_id == RaconStreets.NO_OWNER:
				return price * 0.5 if p.money - price >= RESERVE else 0.0
			if owner_id == p.id:
				return 0.0
			var best := float(-game.streets.rent(sq))
			if not p.hand.is_empty():
				var ctype := best_card_type(game, p, game.streets.tekinsizlik(sq))
				best = maxf(best, attack_ev(game, p, game.players[owner_id], sq, ctype))
			return best
		"fatura":
			return -float(game.data.rules["fatura"])
		"baskin":
			return SQUARE_BASKIN
		"kart":
			return SQUARE_KART
	return 0.0


static func _decide_move_adjust(game: RaconGame, p: PlayerState, total: int, ids: Array[String]) -> String:
	var n := game.board.square_count
	var best := "0"
	var best_v := square_score(game, p, (p.position + total) % n)
	for id in ids:
		var v := square_score(game, p, (p.position + total + int(id)) % n)
		if v > best_v:
			best = id
			best_v = v
	return best


static func _decide_dolmus(game: RaconGame, p: PlayerState, other: int, fee: int) -> String:
	if p.money < DOLMUS_MIN:
		return "stay"
	return "go" if _avg_ahead(game, p, other) - _avg_ahead(game, p, p.position) > fee else "stay"


static func _avg_ahead(game: RaconGame, p: PlayerState, start: int) -> float:
	var n := game.board.square_count
	var total := 0.0
	for k in range(2, 13):
		total += square_score(game, p, (start + k) % n)
	return total / 11.0


static func _def_gain(game: RaconGame, tek: int) -> int:
	var t := clampi(tek, int(game.data.rules["tekinsizlik_min"]), int(game.data.rules["tekinsizlik_max"]))
	return int((game.data.rules["defense_bonus_by_tekinsizlik"] as Dictionary)[str(t)])


static func _pick_tek_down(game: RaconGame, ids: Array[String]) -> String:
	var best := ids[0]
	var best_v := 999
	for id in ids:
		var tek := game.streets.tekinsizlik(int(id))
		var loss := _def_gain(game, tek) - _def_gain(game, tek - 1)
		if loss < best_v:
			best = id
			best_v = loss
	return best


static func _pick_tek_up(game: RaconGame, p: PlayerState, ids: Array[String]) -> String:
	var best := "-1"
	var best_v := -999
	for id in ids:
		var s := int(id)
		if s < 0 or game.streets.owner_of(s) != p.id:
			continue
		var tek := game.streets.tekinsizlik(s)
		var g := _def_gain(game, tek + 1) - _def_gain(game, tek)
		if g > best_v:
			best = id
			best_v = g
	return best


static func _pick_himaye(game: RaconGame, ids: Array[String]) -> String:
	var best := ids[0]
	for id in ids:
		if game.streets.tekinsizlik(int(id)) > game.streets.tekinsizlik(int(best)):
			best = id
	return best
