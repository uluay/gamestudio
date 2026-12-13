class_name RaconAttackResolver
extends RefCounted
## Kultur Soku saldirisinin matematigi. Saf fonksiyonlar: durum degistirmez.


## P(a - d > k) iki bagimsiz zar icin.
static func p_greater(k: int, sides: int = 6) -> float:
	var wins := 0
	for a in range(1, sides + 1):
		for d in range(1, sides + 1):
			if a - d > k:
				wins += 1
	return float(wins) / float(sides * sides)


## Saldiranin kazanma olasiligi: zar + saldiran bonusu > zar + savunma bonusu.
static func attacker_win_probability(attack_mod: int, defense_mod: int, sides: int = 6) -> float:
	return p_greater(defense_mod - attack_mod, sides)


## Beraberlik savunanin lehine.
static func attacker_wins(attack_mod: int, defense_mod: int, attack_roll: int, defense_roll: int) -> bool:
	return attack_roll + attack_mod > defense_roll + defense_mod
