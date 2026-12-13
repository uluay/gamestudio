#!/usr/bin/env python3
"""Racon: Mahalle Senin mi? -- denge simulatoru.

Botlarla binlerce oyun oynatir; kurallar ve sayilar assets/data/racon/*.json
dosyalarindan okunur (koda gomulu oyun degeri yoktur). Botlar sezgiseldir:
sonuclar "makul oyuncu" davranisini olcer, optimal oyunu degil.

Kullanim:
  python3 racon_sim.py --games 2000 --players 4
  python3 racon_sim.py --games 2000 --players 4 --set rules.start_money=2000
  python3 racon_sim.py --games 2000 --players 4 --set characters.riza.ability.value=2
  python3 racon_sim.py --suite            # rapor icin hazir senaryo seti
  python3 racon_sim.py --tournament       # strateji turnuvasi (baskin strateji var mi?)

Bilinen sinirlar (bkz. design/balance/racon-balance-report.md):
  - Sokak takasi/satisi sadece basit bir 'set tamamlama' sezgisiyle modellenir (--trade).
  - Pazarlik, blof, oyuncular arasi ittifak yok.
"""
import argparse
import copy
import json
import os
import random
import statistics
import sys
from collections import Counter, defaultdict
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "data", "racon"))
MAX_ROUNDS = 400


# --------------------------------------------------------------------------- data
def load_data(path=DATA_DIR):
    data = {}
    for n in ("rules", "board", "characters", "cards"):
        with open(os.path.join(path, n + ".json"), encoding="utf-8") as f:
            data[n] = json.load(f)
    data["characters"] = {k: v for k, v in data["characters"].items() if not k.startswith("_")}
    return data


def apply_overrides(data, overrides):
    """'rules.start_money=2000' -> data['rules']['start_money']=2000"""
    for item in overrides or []:
        key, _, raw = item.partition("=")
        try:
            val = json.loads(raw)
        except ValueError:
            val = raw
        parts = key.split(".")
        node = data
        for p in parts[:-1]:
            node = node[p]
        if parts[-1] not in node:
            raise KeyError("bilinmeyen anahtar: " + key)
        node[parts[-1]] = val
    return data


# --------------------------------------------------------------------------- bot policies
POLICIES = {
    # makul oyuncu: saldiri/kira kararini beklenen degerle verir
    "rational":     {"attack": "ev", "reserve": 100, "karakol_pay_min": 150, "dolmus_min": 500},
    "never_attack": {"attack": "never", "reserve": 100, "karakol_pay_min": 150, "dolmus_min": 500},
    "always_attack": {"attack": "always", "reserve": 100, "karakol_pay_min": 150, "dolmus_min": 500},
    "greedy_buy":   {"attack": "ev", "reserve": 0, "karakol_pay_min": 150, "dolmus_min": 500},
    "cautious_buy": {"attack": "ev", "reserve": 400, "karakol_pay_min": 150, "dolmus_min": 500},
}
CARD_VALUE = 30  # bir Kultur Soku kartina verilen para karsiligi (bot sezgisi)
DEFENDER_RESPONSE_GUESS = 0.6  # saldiran, savunanin kart acma ihtimalini bu kadar sayar

# P(a - d > k) tablosu icin
_DIFF = Counter(a - d for a in range(1, 7) for d in range(1, 7))


def p_greater(k):
    """P(a - d > k), a,d bagimsiz d6."""
    return sum(c for diff, c in _DIFF.items() if diff > k) / 36.0


class GameOver(Exception):
    def __init__(self, winner, reason):
        self.winner, self.reason = winner, reason


class Player:
    def __init__(self, pid, char, policy):
        self.id, self.char, self.policy = pid, char, policy
        self.money = 0
        self.pos = 0
        self.hand = []
        self.skip = False
        self.out = False
        self.ab_used = set()
        self.next_attack_mod = 0
        self.turns = 0


class Game:
    def __init__(self, data, n_players, seed, policies=None, trade=False, time_limit=True):
        self.rng = random.Random(seed)
        self.R, self.B, self.C, self.K = data["rules"], data["board"], data["characters"], data["cards"]
        self.trade_on, self.use_time_limit = trade, time_limit
        self.sq = self.B["squares"]
        self.regions = self.B["regions"]
        self.region_of = {s["index"]: s["region"] for s in self.sq if s["type"] == "street"}
        self.region_streets = defaultdict(list)
        for i, r in self.region_of.items():
            self.region_streets[r].append(i)
        self.dolmus = [s["index"] for s in self.sq if s["type"] == "dolmus"]
        self.karakol = next(s["index"] for s in self.sq if s["type"] == "karakol")
        self.n_sq = len(self.sq)
        self.owner = {i: None for i in self.region_of}
        self.tek = {i: self.regions[r]["tekinsizlik"] for i, r in self.region_of.items()}
        self.himaye = set()
        self.effects = []
        self.round = 0
        self.seconds = 0.0
        self.stats = Counter()
        self.bought_round = defaultdict(list)
        self.snap = {}
        self.first_agha_round = None
        self.first_agha_minutes = None
        # desteler
        self.kdeck = [c["type"] for c in self.K["kultur"]]
        self.rng.shuffle(self.kdeck)
        self.kdisc = []
        self.ddeck = list(self.K["dedikodu"])
        self.rng.shuffle(self.ddeck)
        # oyuncular
        chars = self.rng.sample(list(self.C.keys()), n_players)
        pols = list(policies or ["rational"] * n_players)
        self.rng.shuffle(pols)
        self.players = [Player(i, chars[i], pols[i]) for i in range(n_players)]
        for p in self.players:
            p.money = self.R["start_money"]
            for _ in range(self.R["start_hand"]):
                self.draw_kultur(p)

    # ---- yardimcilar
    def pol(self, p):
        return POLICIES[p.policy]

    def price(self, idx):
        return self.regions[self.region_of[idx]]["price"]

    def alive(self):
        return [p for p in self.players if not p.out]

    def left_of(self, p):  # sirada sonraki canli oyuncu
        n = len(self.players)
        for k in range(1, n):
            q = self.players[(p.id + k) % n]
            if not q.out:
                return q
        return None

    def right_of(self, p):
        n = len(self.players)
        for k in range(1, n):
            q = self.players[(p.id - k) % n]
            if not q.out:
                return q
        return None

    def agha_regions(self, pid):
        return [r for r, ss in self.region_streets.items() if all(self.owner[i] == pid for i in ss)]

    def is_agha(self, pid, region):
        return all(self.owner[i] == pid for i in self.region_streets[region])

    def rent(self, idx):
        reg = self.region_of[idx]
        o = self.owner[idx]
        base = self.regions[reg]["rent"]
        return self.regions[reg]["agha_rent"] if o is not None and self.is_agha(o, reg) else base

    def wealth(self, p):
        return p.money + sum(self.price(i) for i, o in self.owner.items() if o == p.id)

    def streets_of(self, p):
        return [i for i, o in self.owner.items() if o == p.id]

    def check_win(self):
        if self.first_agha_round is None and any(self.agha_regions(p.id) for p in self.alive()):
            self.first_agha_round = self.round
            self.first_agha_minutes = self.seconds / 60.0
        for p in self.alive():
            if len(self.agha_regions(p.id)) >= self.R["agha_regions_to_win"]:
                raise GameOver(p, "agha")

    # ---- kartlar
    def draw_kultur(self, p):
        if len(p.hand) >= self.R["hand_cap"]:
            return False
        if not self.kdeck:
            if self.kdisc:
                self.kdeck, self.kdisc = self.kdisc, []
                self.rng.shuffle(self.kdeck)
                self.stats["reshuffles"] += 1
            else:
                self.stats["deck_dry"] += 1
                return False
        p.hand.append(self.kdeck.pop())
        return True

    def discard_card(self, p, ctype):
        p.hand.remove(ctype)
        self.kdisc.append(ctype)

    def card_power(self, p, ctype, tek, commit=False):
        low = tek <= self.R["card_power_low_max_tekinsizlik"]
        base = self.R["card_power"][ctype]["low" if low else "high"]
        ab = self.C[p.char]["ability"]
        if ab["type"] == "card_bonus" and ab["card_type"] == ctype and "ab" not in p.ab_used:
            if commit:
                p.ab_used.add("ab")
            return base + ab["value"]
        return base

    def card_power_raw(self, ctype, tek):
        low = tek <= self.R["card_power_low_max_tekinsizlik"]
        return self.R["card_power"][ctype]["low" if low else "high"]

    def opp_card_cut(self, p):
        ab = self.C[p.char]["ability"]
        if ab["type"] == "reduce_opponent_card" and "ab" not in p.ab_used:
            return ab["value"]
        return 0

    def consume_cut(self, p):
        p.ab_used.add("ab")

    def defense_base(self, d, idx, commit=False):
        tek = self.tek[idx]
        reg = self.region_of[idx]
        bonus = 0
        stripped = any(e["type"] == "no_def_bonus" and e["owner"] == d.id and e["street"] == idx
                       for e in self.effects)
        if not stripped:
            bonus += self.R["defense_bonus_by_tekinsizlik"][str(tek)]
            if self.is_agha(d.id, reg):
                bonus += self.R["agha_defense_bonus"]
        if idx in self.himaye:
            bonus += self.R["himaye_defense_bonus"]
        ab = self.C[d.char]["ability"]
        if ab["type"] == "defense_bonus" and "ab" not in d.ab_used:
            bonus += ab["value"]
            if commit:
                d.ab_used.add("ab")
        return bonus

    # ---- para
    def liquidate(self, p, need):
        """Yetmeyen parayi sokaklari yari fiyata bankaya satarak topla."""
        while p.money < need:
            mine = self.streets_of(p)
            if not mine:
                return
            # once en az tamamlanmis bolgenin en ucuz sokagi
            def key(i):
                reg = self.region_of[i]
                owned = sum(1 for j in self.region_streets[reg] if self.owner[j] == p.id)
                return (owned, self.price(i))
            i = min(mine, key=key)
            self.owner[i] = None
            self.himaye.discard(i)
            p.money += int(self.price(i) * self.R["sell_fraction"])
            self.stats["forced_sales"] += 1

    def charge(self, p, amount, to=None):
        if amount <= 0 or p.out:
            return
        if p.money < amount:
            self.liquidate(p, amount)
        paid = min(p.money, amount)
        p.money -= paid
        if to is not None and not to.out:
            to.money += paid
        if paid < amount:
            self.bankrupt(p)

    def bankrupt(self, p):
        p.out = True
        self.stats["bankruptcies"] += 1
        for i in self.streets_of(p):
            self.owner[i] = None
            self.himaye.discard(i)
        self.kdisc.extend(p.hand)
        p.hand = []
        self.effects = [e for e in self.effects if e["owner"] != p.id]
        alive = self.alive()
        if len(alive) == 1:
            raise GameOver(alive[0], "last")

    # ---- sezgisel kare puani (Nermin, Dolmus icin)
    def attack_ev(self, a, o, idx, ctype):
        """Saldirinin beklenen servet degisimi (bot sezgisi) ve kazanma olasiligi."""
        tek = self.tek[idx]
        price, rent = self.price(idx), self.rent(idx)
        pen = self.R["attack_loss_rent_multiplier"] * rent
        a_mod = self.card_power(a, ctype, tek) + a.next_attack_mod
        d_base = self.defense_base(o, idx)
        if o.hand:
            r = DEFENDER_RESPONSE_GUESS
            p_win = (1 - r) * p_greater(d_base - a_mod) + r * 0.5 * (
                p_greater(d_base + 1 - a_mod) + p_greater(d_base + 3 - a_mod))
        else:
            p_win = p_greater(d_base - a_mod)
        reg = self.region_of[idx]
        owned = sum(1 for j in self.region_streets[reg] if self.owner[j] == a.id)
        set_bonus = {2: 150, 1: 40}.get(owned, 0)
        gain = self.R["attack_win_pays_fraction"] * price + set_bonus
        return p_win * gain - (1 - p_win) * pen - CARD_VALUE

    def square_score(self, p, idx):
        s = self.sq[idx]
        t = s["type"]
        if t == "street":
            o = self.owner[idx]
            price = self.price(idx)
            if o is None:
                return price * 0.5 if p.money - price >= self.pol(p)["reserve"] else 0
            if o == p.id:
                return 0
            best = -self.rent(idx)
            if p.hand and self.pol(p)["attack"] != "never":
                ctype = max(set(p.hand), key=lambda t_: self.card_power(p, t_, self.tek[idx]))
                best = max(best, self.attack_ev(p, self.players[o], idx, ctype))
            return best
        return {"fatura": -self.R["fatura"], "baskin": -60, "kart": 30}.get(t, 0)

    # ---- tur
    def run(self):
        try:
            while self.round < MAX_ROUNDS:
                self.round += 1
                if self.round in (5, 10, 20, 40):
                    al = self.alive()
                    self.snap[self.round] = (statistics.mean(p.money for p in al),
                                             sum(1 for o in self.owner.values() if o is not None) / len(self.owner))
                for p in self.players:
                    if p.out:
                        continue
                    self.turn(p)
                    if self.use_time_limit and self.seconds >= self.R["time_limit_minutes"] * 60:
                        al = self.alive()
                        best = max(al, key=lambda q: self.wealth(q))
                        raise GameOver(best, "time")
            raise GameOver(None, "stall")
        except GameOver as g:
            return self.result(g)

    def result(self, g):
        res = {
            "reason": g.reason, "rounds": self.round, "minutes": self.seconds / 60.0,
            "winner_seat": g.winner.id if g.winner else None,
            "winner_char": g.winner.char if g.winner else None,
            "winner_policy": g.winner.policy if g.winner else None,
            "chars": [p.char for p in self.players],
            "n": len(self.players), "stats": dict(self.stats), "snap": self.snap,
            "first_agha_round": self.first_agha_round,
            "first_agha_minutes": self.first_agha_minutes,
            "bought_round": {k: v for k, v in self.bought_round.items()},
            "unowned_end": sum(1 for o in self.owner.values() if o is None),
        }
        return res

    def turn(self, p):
        self.effects = [e for e in self.effects if e["owner"] != p.id]
        p.ab_used = set()
        ts = self.R["time_model_seconds"]
        if p.skip:
            p.skip = False
            self.seconds += ts["skipped_turn"]
            return
        self.seconds += ts["base_turn"]
        mv = self.rng.randint(1, 6) + self.rng.randint(1, 6)
        ab = self.C[p.char]["ability"]
        p.turns += 1
        if ab["type"] == "move_adjust" and ab["value"] > 0 and p.turns % ab.get("every", 1) == 0:
            opts = (0, ab["value"]) if ab.get("forward_only") else (-ab["value"], 0, ab["value"])
            best = max((mv + d for d in opts if mv + d >= 1),
                       key=lambda m: self.square_score(p, (p.pos + m) % self.n_sq))
            if best != mv:
                self.stats["nermin_adjust"] += 1
            mv = best
        caps = [e["value"] for e in self.effects if e["type"] == "move_cap"]
        if caps:
            mv = min(mv, min(caps))
        new = p.pos + mv
        if new >= self.n_sq:
            self.otogar_bonus(p)
        p.pos = new % self.n_sq
        self.land(p)
        if not p.out and self.trade_on:
            self.try_trade(p)

    def otogar_bonus(self, p):
        p.money += self.R["otogar_bonus_money"]
        for _ in range(self.R["otogar_bonus_cards"]):
            self.draw_kultur(p)

    def land(self, p):
        s = self.sq[p.pos]
        t = s["type"]
        if t == "street":
            self.land_street(p, p.pos)
        elif t == "fatura":
            self.charge(p, self.R["fatura"])
        elif t == "baskin":
            self.go_karakol(p)
        elif t == "dedikodu":
            self.draw_dedikodu(p)
        elif t == "kart":
            self.draw_kultur(p)
        elif t == "dolmus":
            self.maybe_dolmus(p)

    def go_karakol(self, p):
        p.pos = self.karakol
        if p.money >= self.pol(p)["karakol_pay_min"]:
            self.charge(p, self.R["baskin_fine"])
        else:
            p.skip = True

    def maybe_dolmus(self, p):
        if p.money < self.pol(p)["dolmus_min"]:
            return
        other = next(i for i in self.dolmus if i != p.pos)

        def avg(start):
            return statistics.mean(self.square_score(p, (start + k) % self.n_sq) for k in range(2, 13))
        if avg(other) - avg(p.pos) > self.R["dolmus_fee"]:
            self.charge(p, self.R["dolmus_fee"])
            p.pos = other
            self.stats["dolmus_used"] += 1

    # ---- sokak
    def land_street(self, p, idx):
        o = self.owner[idx]
        reg = self.region_of[idx]
        price = self.price(idx)
        if o is None:
            owned = sum(1 for j in self.region_streets[reg] if self.owner[j] == p.id)
            reserve = 0 if owned == 2 else self.pol(p)["reserve"]
            if p.money < price:
                self.stats["unaffordable_" + reg] += 1
                return
            if p.money - price >= reserve:
                p.money -= price
                self.owner[idx] = p.id
                self.stats["bought_" + reg] += 1
                self.bought_round[reg].append(self.round)
                self.check_win()
            else:
                self.stats["declined_" + reg] += 1
            return
        if o == p.id:
            return
        owner = self.players[o]
        ctype = self.choose_attack(p, owner, idx)
        if ctype:
            self.resolve_attack(p, owner, idx, ctype)
        else:
            self.stats["rent_paid"] += 1
            self.charge(p, self.rent(idx), owner)

    def attack_allowed(self, p):
        return bool(p.hand) and not any(e["type"] == "no_attack" for e in self.effects)

    def choose_attack(self, a, o, idx):
        pol = self.pol(a)
        if pol["attack"] == "never" or not self.attack_allowed(a):
            return None
        tek = self.tek[idx]
        ctype = max(set(a.hand), key=lambda t: self.card_power(a, t, tek))
        if pol["attack"] == "always":
            return ctype
        price, rent = self.price(idx), self.rent(idx)
        pen = self.R["attack_loss_rent_multiplier"] * rent
        if a.money < max(price * self.R["attack_win_pays_fraction"], pen):
            return None
        return ctype if self.attack_ev(a, o, idx, ctype) > -rent else None

    def resolve_attack(self, a, o, idx, ctype):
        tek = self.tek[idx]
        price = self.price(idx)
        pen_mult = self.R["attack_loss_rent_multiplier"]
        rent = self.rent(idx)
        self.seconds += self.R["time_model_seconds"]["attack"]
        a_mod = self.card_power(a, ctype, tek, commit=True) + a.next_attack_mod
        a.next_attack_mod = 0
        self.discard_card(a, ctype)
        # savunanin 'rakip kart gucunu dusur' yetenegi (opsiyonel karakter varyanti)
        a_cut = self.opp_card_cut(o)
        a_mod_eff = a_mod - min(a_cut, self.card_power_raw(ctype, tek)) if a_cut else a_mod
        # savunan: kart acmayi degerlendirir
        base = self.defense_base(o, idx)
        a_cut2 = self.opp_card_cut(a)
        best_t, best_v = None, None
        for t in [None] + sorted(set(o.hand)):
            cp = self.card_power(o, t, tek) if t else 0
            if t and a_cut2:
                cp -= min(a_cut2, cp)
            pa = p_greater(base + cp - a_mod_eff)
            v = (1 - pa) * pen_mult * rent - pa * self.R["attack_win_pays_fraction"] * price - (CARD_VALUE if t else 0)
            if best_v is None or v > best_v:
                best_t, best_v = t, v
        if a_cut:
            self.consume_cut(o)
            a_mod = a_mod_eff
        d_mod = self.defense_base(o, idx, commit=True)
        if best_t:
            cp = self.card_power(o, best_t, tek, commit=True)
            if a_cut2:
                cp -= min(a_cut2, cp)
                self.consume_cut(a)
            d_mod += cp
            self.discard_card(o, best_t)
        if idx in self.himaye:
            self.himaye.discard(idx)
        ar, dr = self.rng.randint(1, 6), self.rng.randint(1, 6)
        win = ar + a_mod > dr + d_mod
        band = "1-2" if tek <= 2 else "3-4" if tek <= 4 else "5-6"
        self.stats["attacks"] += 1
        self.stats["attack_%s_n" % band] += 1
        if win:
            self.stats["attack_wins"] += 1
            self.stats["attack_%s_w" % band] += 1
            self.stats["captured_" + self.region_of[idx]] += 1
            self.charge(a, int(price * self.R["attack_win_pays_fraction"]), o)
            if not a.out:
                self.owner[idx] = a.id
                self.check_win()
        else:
            self.stats["attack_losses"] += 1
            self.charge(a, pen_mult * rent, o)

    # ---- basit takas sezgisi
    def try_trade(self, p):
        for reg, ss in self.region_streets.items():
            mine = [i for i in ss if self.owner[i] == p.id]
            others = [i for i in ss if self.owner[i] not in (None, p.id)]
            if len(mine) != 2 or len(others) != 1:
                continue
            s = others[0]
            q = self.players[self.owner[s]]
            offer = 2 * self.price(s)
            if p.money - offer < 100:
                continue
            if len(self.agha_regions(p.id)) + 1 >= self.R["agha_regions_to_win"]:
                continue  # kazandiracak sokagi kimse satmaz
            p.money -= offer
            q.money += offer
            self.owner[s] = p.id
            self.seconds += self.R["time_model_seconds"]["trade"]
            self.stats["trades"] += 1
            self.check_win()
            return

    # ---- dedikodu
    def draw_dedikodu(self, p):
        self.seconds += self.R["time_model_seconds"]["dedikodu"]
        card = self.ddeck.pop(0)
        self.ddeck.append(card)
        self.stats["dedikodu_drawn"] += 1
        # Muhtar Sukriye iptal edebilir
        for q in self.alive():
            ab = self.C[q.char]["ability"]
            if ab["type"] == "cancel_dedikodu" and "ab" not in q.ab_used:
                cancel = False
                if q is p and card["valence"] == "bad":
                    cancel = True
                elif q is not p and card["effect"] == "collect_from_each":
                    cancel = True
                elif q is not p and card["effect"] == "collect_from_right" and self.right_of(p) is q:
                    cancel = True
                if cancel:
                    q.ab_used.add("ab")
                    self.stats["dedikodu_cancelled"] += 1
                    return
        getattr(self, "d_" + card["effect"])(p, card["value"])

    def d_no_defense_bonus_own_most_uncanny(self, p, v):
        mine = self.streets_of(p)
        if mine:
            s = max(mine, key=lambda i: self.tek[i])
            self.effects.append({"type": "no_def_bonus", "owner": p.id, "street": s})

    def d_move_cap(self, p, v):
        self.effects.append({"type": "move_cap", "owner": p.id, "value": v})

    def _def_gain(self, tek):
        t = max(self.R["tekinsizlik_min"], min(self.R["tekinsizlik_max"], tek))
        return self.R["defense_bonus_by_tekinsizlik"][str(t)]

    def d_tek_down_own(self, p, v):
        mine = [i for i in self.streets_of(p) if self.tek[i] > self.R["tekinsizlik_min"]]
        if not mine:
            return
        s = min(mine, key=lambda i: self._def_gain(self.tek[i]) - self._def_gain(self.tek[i] - 1))
        self.tek[s] -= 1

    def d_tek_up_chosen(self, p, v):
        mine = [i for i in self.streets_of(p) if self.tek[i] < self.R["tekinsizlik_max"]]
        if mine:
            s = max(mine, key=lambda i: self._def_gain(self.tek[i] + 1) - self._def_gain(self.tek[i]))
            self.tek[s] += 1
        # sahip olunan sokak yoksa bot bos geciyor (rakibe yardim etmez)

    def d_bank_gain(self, p, v):
        p.money += v

    def d_no_attack(self, p, v):
        self.effects.append({"type": "no_attack", "owner": p.id})

    def d_draw_kultur(self, p, v):
        for _ in range(v):
            self.draw_kultur(p)

    def d_discard_kultur(self, p, v):
        for _ in range(v):
            if p.hand:
                self.discard_card(p, self.rng.choice(p.hand))

    def d_next_attack_mod(self, p, v):
        p.next_attack_mod += v

    def d_pay_bank(self, p, v):
        self.charge(p, v)

    def d_collect_from_each(self, p, v):
        for q in self.alive():
            if q is not p:
                amt = min(v, q.money)  # kisa yol: cebinden oder
                self.charge(q, v, p)

    def d_skip_next_turn(self, p, v):
        p.skip = True

    def d_free_dolmus_forward(self, p, v):
        fwd = [i for i in self.dolmus if i > p.pos] or self.dolmus
        p.pos = min(fwd)

    def d_go_karakol(self, p, v):
        self.go_karakol(p)

    def d_collect_from_right(self, p, v):
        q = self.right_of(p)
        if q:
            self.charge(q, v, p)

    def d_advance_to_start(self, p, v):
        self.otogar_bonus(p)
        p.pos = 0

    def d_steal_card_from_left(self, p, v):
        q = self.left_of(p)
        if q and q.hand and len(p.hand) < self.R["hand_cap"]:
            c = self.rng.choice(q.hand)
            q.hand.remove(c)
            p.hand.append(c)

    def d_himaye_token(self, p, v):
        if len(self.himaye) >= self.R["himaye_tokens"]:
            return
        free = [i for i in self.streets_of(p) if i not in self.himaye]
        if free:
            self.himaye.add(max(free, key=lambda i: self.tek[i]))


# --------------------------------------------------------------------------- calistirma
def _worker(args):
    data, n, seed, policies, trade, tl = args
    return Game(data, n, seed, policies, trade, tl).run()


def run_batch(data, n_players, games, seed=1, policies=None, trade=False, time_limit=True, procs=None):
    jobs = [(data, n_players, seed * 1_000_003 + g, policies, trade, time_limit) for g in range(games)]
    procs = procs or os.cpu_count() or 1
    if procs == 1 or games < 50:
        return [_worker(j) for j in jobs]
    with Pool(procs) as pool:
        return pool.map(_worker, jobs, chunksize=max(1, games // (procs * 8)))


def pct(x, n):
    return 100.0 * x / n if n else 0.0


def q(vals, p):
    vals = sorted(vals)
    return vals[min(len(vals) - 1, int(p * len(vals)))] if vals else float("nan")


def summarize(results, data):
    N = len(results)
    out = {"games": N}
    reasons = Counter(r["reason"] for r in results)
    out["end_pct"] = {k: pct(v, N) for k, v in reasons.items()}
    done = [r for r in results if r["reason"] in ("agha", "last", "time")]
    out["rounds"] = {"p10": q([r["rounds"] for r in results], .1), "p50": q([r["rounds"] for r in results], .5),
                     "p90": q([r["rounds"] for r in results], .9)}
    out["minutes"] = {"p10": q([r["minutes"] for r in results], .1), "p50": q([r["minutes"] for r in results], .5),
                      "p90": q([r["minutes"] for r in results], .9)}
    n_pl = results[0]["n"]
    wins = [r for r in results if r["winner_seat"] is not None]
    out["fair"] = 100.0 / n_pl
    out["seat_win_pct"] = [pct(sum(1 for r in wins if r["winner_seat"] == s), len(wins)) for s in range(n_pl)]
    cw = Counter(r["winner_char"] for r in wins)
    cp = Counter()
    for r in results:  # her karakter her oyunda var olmayabilir: sans payi = oynama sayisi
        pass
    out["char_win_pct"] = {c: pct(cw.get(c, 0), len(wins)) for c in data["characters"]}
    st = Counter()
    for r in results:
        st.update(r["stats"])
    out["per_game"] = {k: v / N for k, v in st.items()}
    out["attack_win_pct"] = {b: pct(st["attack_%s_w" % b], st["attack_%s_n" % b]) for b in ("1-2", "3-4", "5-6")}
    out["attack_win_total"] = pct(st["attacks"] and st["attack_wins"], st["attacks"])
    out["snap"] = {}
    for rd in (5, 10, 20, 40):
        vs = [r["snap"][rd] for r in results if rd in r["snap"]]
        if vs:
            out["snap"][rd] = (statistics.mean(v[0] for v in vs), statistics.mean(v[1] for v in vs), len(vs))
    fa = [r["first_agha_round"] for r in results if r["first_agha_round"] is not None]
    out["first_agha_round_p50"] = q(fa, .5) if fa else None
    out["first_agha_pct"] = pct(len(fa), N)
    fm = [r["first_agha_minutes"] for r in results if r["first_agha_minutes"] is not None]
    out["first_agha_minutes_p50"] = q(fm, .5) if fm else None
    out["policy_wins"] = Counter(r["winner_policy"] for r in wins)
    return out


def print_summary(title, s, data):
    print("\n=== %s  (%d oyun, %d oyuncu) ===" % (title, s["games"], len(s["seat_win_pct"])))
    print("Bitis: " + ", ".join("%s %.1f%%" % (k, v) for k, v in sorted(s["end_pct"].items())))
    print("Tur sayisi p10/p50/p90: %d / %d / %d   Sure(dk) p10/p50/p90: %.0f / %.0f / %.0f" % (
        s["rounds"]["p10"], s["rounds"]["p50"], s["rounds"]["p90"],
        s["minutes"]["p10"], s["minutes"]["p50"], s["minutes"]["p90"]))
    print("Sira (1. oyuncu -> son) kazanma %%: " + " ".join("%.1f" % x for x in s["seat_win_pct"]) +
          "   (adil: %.1f)" % s["fair"])
    print("Karakter kazanma %%: " + ", ".join("%s %.1f" % (c, v) for c, v in s["char_win_pct"].items()))
    pg = s["per_game"]
    print("Oyun basina: saldiri %.1f (kazanma %.0f%%), kira odemesi %.1f, takas %.1f, zorla satis %.2f, iflas %.2f, deste karisimi %.2f" % (
        pg.get("attacks", 0), s["attack_win_total"], pg.get("rent_paid", 0), pg.get("trades", 0),
        pg.get("forced_sales", 0), pg.get("bankruptcies", 0), pg.get("reshuffles", 0)))
    print("Saldiri kazanma %% (tekinsizlik 1-2 / 3-4 / 5-6): %.0f / %.0f / %.0f" % tuple(
        s["attack_win_pct"][b] for b in ("1-2", "3-4", "5-6")))
    print("Ilk Aga olusumu: oyunlarin %.0f%%'inde, medyan tur %s" % (s["first_agha_pct"], s["first_agha_round_p50"]))
    print("Tur 5/10/20/40'ta ort. para ve sahipli sokak orani: " + "; ".join(
        "%d: %.0f / %.0f%%" % (r, v[0], v[1] * 100) for r, v in s["snap"].items()))
    regs = list(data["board"]["regions"])
    print("Bolge: bankadan alinan / alinamayan (para yetmedi) / sezgiyle gecilen / saldiriyla el degistiren (oyun basina)")
    for r in regs:
        print("  %-8s %.2f / %.2f / %.2f / %.2f" % (r, pg.get("bought_" + r, 0), pg.get("unaffordable_" + r, 0),
                                                    pg.get("declined_" + r, 0), pg.get("captured_" + r, 0)))


SUITE = [
    ("Taban (4 oyuncu)", dict(n=4), []),
    ("Taban + takas sezgisi", dict(n=4, trade=True), []),
    ("2 oyuncu", dict(n=2), []),
    ("3 oyuncu", dict(n=3), []),
    ("5 oyuncu", dict(n=5), []),
    ("Baslangic parasi 1000", dict(n=4), ["rules.start_money=1000"]),
    ("Baslangic parasi 2000", dict(n=4), ["rules.start_money=2000"]),
    ("Riza +2", dict(n=4), ["characters.riza.ability.value=2"]),
]

# karakter dengesi icin varyantlar (5 oyuncu: her karakter her oyunda var)
CHAR_VARIANTS = [
    ("Taban", []),
    ("Cano +1, Berkcan +1", ["characters.cano.ability.value=1", "characters.berkcan.ability.value=1"]),
    ("Riza 0 (yetenek yok)", ["characters.riza.ability.value=0"]),
    ("Cano +1, Berkcan +2->3", ["characters.cano.ability.value=1", "characters.berkcan.ability.value=3"]),
    ("Nermin +-2", ["characters.nermin.ability.value=2"]),
    ("Cano +1, Berkcan +1, Riza 0, Nermin +-2",
     ["characters.cano.ability.value=1", "characters.berkcan.ability.value=1",
      "characters.riza.ability.value=0", "characters.nermin.ability.value=2"]),
]


def compact_row(title, nat, lim):
    """nat: sure siniri yok ozeti; lim: 90 dk sinirli ozeti."""
    fa = [x for x in nat.get("first_agha_minutes_list", [])]
    return ("%-28s | dogal bitis: Aga %5.1f%% takili %5.1f%% medyan tur %4.0f (%4.0f dk) | 90dk: Aga %5.1f%% sure %5.1f%% | ilk Aga medyan %s dk" % (
        title, nat["end_pct"].get("agha", 0) + nat["end_pct"].get("last", 0), nat["end_pct"].get("stall", 0),
        nat["rounds"]["p50"], nat["minutes"]["p50"],
        lim["end_pct"].get("agha", 0) + lim["end_pct"].get("last", 0), lim["end_pct"].get("time", 0),
        "%.0f" % nat["first_agha_minutes_p50"] if nat.get("first_agha_minutes_p50") is not None else "-"))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--games", type=int, default=2000)
    ap.add_argument("--players", type=int, default=4)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--trade", action="store_true")
    ap.add_argument("--no-time-limit", action="store_true")
    ap.add_argument("--set", action="append", default=[], help="rules.start_money=2000")
    ap.add_argument("--suite", action="store_true", help="senaryo karsilastirma tablosu")
    ap.add_argument("--chars", action="store_true", help="karakter dengesi varyantlari (5 oyuncu)")
    ap.add_argument("--tournament", action="store_true", help="strateji turnuvasi")
    ap.add_argument("--all-policy", choices=sorted(POLICIES), help="tum koltuklara ayni bot stratejisi")
    ap.add_argument("--procs", type=int, default=None)
    ap.add_argument("--json", help="ozeti JSON olarak yaz")
    a = ap.parse_args()
    base = load_data()

    if a.suite:
        rows, allsum = [], {}
        for title, kw, ov in SUITE:
            d = apply_overrides(copy.deepcopy(base), ov + a.set)
            tr = kw.get("trade", False) or a.trade
            nat_res = run_batch(d, kw["n"], a.games, a.seed, None, tr, False, a.procs)
            lim_res = run_batch(d, kw["n"], a.games, a.seed, None, tr, True, a.procs)
            nat, lim = summarize(nat_res, d), summarize(lim_res, d)
            rows.append(compact_row(title, nat, lim))
            print(rows[-1], flush=True)
            allsum[title] = {"natural": nat, "limited": lim}
        if a.json:
            json.dump(allsum, open(a.json, "w"), ensure_ascii=False, indent=1, default=str)
        return

    if a.chars:
        n = 5
        for title, ov in CHAR_VARIANTS:
            d = apply_overrides(copy.deepcopy(base), ov + a.set)
            res = run_batch(d, n, a.games, a.seed, None, a.trade, False, a.procs)
            s = summarize(res, d)
            cw = s["char_win_pct"]
            print("%-40s " % title + " ".join("%s %.1f" % (c, v) for c, v in cw.items()) +
                  "  | yayilim (max-min) %.1f  adil %.1f" % (max(cw.values()) - min(cw.values()), 100 / n), flush=True)
        return

    if a.tournament:
        d = apply_overrides(copy.deepcopy(base), a.set)
        n = a.players
        print("Strateji turnuvasi: 1 oyuncu X stratejisi, digerleri 'rational'. Adil pay %.1f%%" % (100 / n))
        for name in POLICIES:
            if name == "rational":
                continue
            pols = [name] + ["rational"] * (n - 1)
            res = run_batch(d, n, a.games, a.seed, pols, a.trade, a.no_time_limit is False and False, a.procs)
            wins = [r for r in res if r["winner_seat"] is not None]
            w = sum(1 for r in wins if r["winner_policy"] == name)
            print("  %-14s kazanma %.1f%%  (bitenler n=%d, takilan %.1f%%)" % (
                name, pct(w, len(wins)), len(wins), pct(len(res) - len(wins), len(res))), flush=True)
        return

    d = apply_overrides(copy.deepcopy(base), a.set)
    pols = [a.all_policy] * a.players if a.all_policy else None
    res = run_batch(d, a.players, a.games, a.seed, pols, a.trade, not a.no_time_limit, a.procs)
    s = summarize(res, d)
    print_summary("Ozel calistirma", s, d)
    if a.json:
        json.dump(s, open(a.json, "w"), ensure_ascii=False, indent=1, default=str)


if __name__ == "__main__":
    main()
