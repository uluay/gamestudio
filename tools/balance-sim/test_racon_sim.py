"""Racon denge simulatoru icin testler.  Calistir: python3 -m unittest -v test_racon_sim  (bu klasorden)"""
import copy
import unittest

import racon_sim as rs


class TestDocumentTables(unittest.TestCase):
    """Dokumandaki 'Saldiri kazanma sansi' tablosu: savunan kart acmaz, yetenek yok."""

    def setUp(self):
        self.d = rs.load_data()

    def win(self, tek, suited):
        # Dokumandaki ORIJINAL savunma tablosu (oyun verisi sonradan duzlestirildi)
        doc_bonus = {1: 1, 2: 1, 3: 2, 4: 2, 5: 3, 6: 3}
        card = 3 if suited else 1
        bonus = doc_bonus[tek]
        return rs.p_greater(bonus - card)

    def test_win_table_matches_document(self):
        expected = {(1, True): .72, (2, True): .72, (1, False): .42, (2, False): .42,
                    (3, True): .58, (4, True): .58, (3, False): .28, (4, False): .28,
                    (5, True): .42, (6, True): .42, (5, False): .17, (6, False): .17}
        for (tek, suited), want in expected.items():
            self.assertAlmostEqual(self.win(tek, suited), want, delta=0.006, msg=(tek, suited))


class TestData(unittest.TestCase):
    def setUp(self):
        self.d = rs.load_data()

    def test_component_counts(self):
        self.assertEqual(len(self.d["board"]["squares"]), 32)
        streets = [s for s in self.d["board"]["squares"] if s["type"] == "street"]
        self.assertEqual(len(streets), 18)
        self.assertEqual(len(self.d["cards"]["kultur"]), 30)
        self.assertEqual(len(self.d["cards"]["dedikodu"]), 20)
        self.assertEqual(sum(c["type"] == "loud" for c in self.d["cards"]["kultur"]), 15)
        self.assertEqual(len(self.d["characters"]), 5)

    def test_three_streets_per_region(self):
        g = rs.Game(self.d, 3, 1)
        self.assertEqual(sorted(len(v) for v in g.region_streets.values()), [3] * 6)

    def test_agha_rent_is_double(self):
        for r in self.d["board"]["regions"].values():
            self.assertEqual(r["agha_rent"], 2 * r["rent"])

    def test_every_dedikodu_effect_has_handler(self):
        g = rs.Game(self.d, 2, 1)
        for c in self.d["cards"]["dedikodu"]:
            self.assertTrue(hasattr(g, "d_" + c["effect"]), c["effect"])


class TestRules(unittest.TestCase):
    def setUp(self):
        self.d = rs.load_data()
        self.g = rs.Game(self.d, 3, 5)

    def test_setup(self):
        for p in self.g.players:
            self.assertEqual(p.money, 1500)
            self.assertEqual(len(p.hand), 3)

    def test_agha_needs_all_three_and_doubles_rent(self):
        g = self.g
        a, b = g.players[0], g.players[1]
        s1, s2, s3 = g.region_streets["huzur"]
        g.owner[s1] = g.owner[s2] = a.id
        g.owner[s3] = b.id
        self.assertEqual(g.agha_regions(a.id), [])
        self.assertEqual(g.rent(s1), 10)
        g.owner[s3] = a.id
        self.assertEqual(g.agha_regions(a.id), ["huzur"])
        self.assertEqual(g.rent(s1), 20)
        # Aga savunma bonusu +1: tekinsizlik 1 -> +1 +1
        self.assertEqual(g.defense_base(a, s1), 2 + g.C[a.char]["ability"].get("value", 0)
                         if g.C[a.char]["ability"]["type"] == "defense_bonus" else 2)

    def test_agha_in_required_regions_wins(self):
        g = self.g
        need = g.R["agha_regions_to_win"]
        self.assertEqual(need, 1)  # karar: 1 bolgede Aga yeter
        a = g.players[0]
        regs = list(g.region_streets)[:need]
        for r in regs[:-1]:
            for i in g.region_streets[r]:
                g.owner[i] = a.id
        g.check_win()  # henuz yeterli degil
        for i in g.region_streets[regs[-1]]:
            g.owner[i] = a.id
        with self.assertRaises(rs.GameOver) as cm:
            g.check_win()
        self.assertEqual(cm.exception.winner, a)

    def test_forced_sale_at_half_price_then_bankruptcy(self):
        g = self.g
        a, b = g.players[0], g.players[1]
        a.money = 0
        s = g.region_streets["tepe"][0]
        g.owner[s] = a.id
        g.charge(a, 200, b)              # 500 fiyat -> 250'ye satilir
        self.assertIsNone(g.owner[s])
        self.assertEqual(b.money, 1700)
        self.assertEqual(a.money, 50)
        a.out = False
        g.charge(a, 5000, b)             # yetmez -> iflas, hesaptaki para alacakliya
        self.assertTrue(a.out)

    def test_defense_bonus_follows_current_tekinsizlik(self):
        g = self.g
        o = next(p for p in g.players if g.C[p.char]["ability"]["type"] != "defense_bonus")
        s = g.region_streets["huzur"][0]
        base = {int(k): v for k, v in g.R["defense_bonus_by_tekinsizlik"].items()}
        self.assertEqual(sorted(base), [1, 2, 3, 4, 5, 6])
        self.assertTrue(all(base[t] <= base[t + 1] for t in range(1, 6)))  # tekinsizlik arttikca azalmaz
        for t, want in base.items():
            g.tek[s] = t
            self.assertEqual(g.defense_base(o, s), want)

    def test_card_power_contrast_rule(self):
        g = self.g
        o = next(p for p in g.players if g.C[p.char]["ability"]["type"] not in ("card_bonus",))
        self.assertEqual(g.card_power(o, "loud", 2), 3)
        self.assertEqual(g.card_power(o, "loud", 5), 1)
        self.assertEqual(g.card_power(o, "polite", 2), 1)
        self.assertEqual(g.card_power(o, "polite", 5), 3)

    def test_games_terminate_and_are_deterministic(self):
        r1 = rs.Game(self.d, 4, 123, time_limit=False).run()
        r2 = rs.Game(self.d, 4, 123, time_limit=False).run()
        self.assertEqual(r1["rounds"], r2["rounds"])
        self.assertEqual(r1["winner_seat"], r2["winner_seat"])
        self.assertIn(r1["reason"], ("agha", "last", "stall"))

    def test_money_conserved_between_players_except_bank_events(self):
        """Saldiri kira cezasi/odemesi oyuncular arasi sifir toplamlidir (banka haric)."""
        g = self.g
        a, b = g.players[0], g.players[1]
        t = a.money + b.money
        g.charge(a, 123, b)
        self.assertEqual(a.money + b.money, t)


if __name__ == "__main__":
    unittest.main()
