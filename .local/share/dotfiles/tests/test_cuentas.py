import contextlib
import importlib.machinery
import importlib.util
import io
import os
import sys
import tempfile
import unittest
from datetime import date
from pathlib import Path

sys.dont_write_bytecode = True
SCRIPT = os.environ.get("CUENTAS", os.path.expanduser("~/Documents/cuentas/cuentas"))
loader = importlib.machinery.SourceFileLoader("cuentas", SCRIPT)
c = importlib.util.module_from_spec(importlib.util.spec_from_loader("cuentas", loader))
loader.exec_module(c)
real_run = c.run_hledger

MONTHLY, WEEKLY = "expenses:monthly", "expenses:weekly"
SUBSCRIPTION = "expenses:subscription"
CARD, BANK, CASH = "liabilities:card", "assets:bank:main", "assets:cash:wallet"
SAVINGS = "assets:bank:savings"
DEBTOR = "assets:receivable:debtor"

SETTINGS = {
    "BUDGETED": {MONTHLY: None, WEEKLY: 7},
    "NOT_BUDGETED": "not:expenses:other",
    "FUERA": MONTHLY,
    "FIXED_PAYMENTS": (c.FixedPayment((SUBSCRIPTION,), ("desc:^Subscription",)),),
    "CARD": CARD,
    "CARD_CUTOFF_DAY": 10,
    "CARD_DUE_DAY": 20,
    "SAVINGS": SAVINGS,
    "CARD_FUND": "assets:bank:fund",
    "NOT_WEEKEND": (WEEKLY,),
}

RULES = f"""
~ monthly from 2027-01
    {MONTHLY}   $310
    assets

~ weekly from 2027-01-25 to 2027-05-29
    {WEEKLY}   $200
    assets

~ every 14th day from 2027-01-14
    {SUBSCRIPTION}   $100
    {CARD}

~ monthly from 2027-02-15 to 2027-02-16
    {SAVINGS}   $500
    {BANK}
"""


def txn(day, debit, credit, amount, description="x"):
    return f"\n{day} {description}\n    {debit}   ${amount}\n    {credit}\n"


class Cuentas(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.addCleanup(c.EXCLUDED.clear)
        for name, value in SETTINGS.items():
            setattr(c, name, value)
        c.LEDGER_FILE = str(Path(folder.name) / "t.journal")

    def given(self, today, *txns):
        fixed = date.fromisoformat(today)

        class Today(date):
            @classmethod
            def today(cls):
                return fixed

        c.date = Today
        c.run_hledger = lambda *args: real_run(*args, f"--today={today}")
        Path(c.LEDGER_FILE).write_text("commodity $1,000.00\n" + RULES + "".join(txns))

    def run_cuentas(self, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            c.main(["cuentas", *args])
        return out.getvalue()

    def due(self, dues, label):
        return [(str(d.day), d.amount) for d in dues if d.label == label]

    def test_early_partial_payment_is_discounted(self):
        self.given("2027-01-02", txn("2027-01-02", SUBSCRIPTION, CARD, 30, "Subscription"))
        _, upcoming = c.payments()
        self.assertEqual(self.due(upcoming, "subscription"), [("2027-01-14", 70)])

    def test_card_cutoff_day(self):
        self.given(
            "2027-01-12",
            txn("2027-01-10", MONTHLY, CARD, 10),
            txn("2027-01-11", MONTHLY, CARD, 20),
        )
        _, upcoming = c.payments()
        self.assertEqual(self.due(upcoming, CARD), [("2027-01-20", 10)])

    def test_unpaid_statement_is_overdue_on_the_due_day(self):
        purchase = txn("2027-01-10", MONTHLY, CARD, 10)
        self.given("2027-01-20", purchase)
        self.assertEqual(self.due(c.payments()[0], CARD), [("2027-01-20", 10)])
        self.given("2027-01-20", purchase, txn("2027-01-19", CARD, BANK, 10))
        self.assertEqual(self.due(c.payments()[0], CARD), [])

    def test_x_leaves_money_alone_but_filters_spending(self):
        self.given("2027-01-02", txn("2027-01-02", MONTHLY, CARD, 80))
        c.exclude("card")
        c.exclude("monthly")
        with contextlib.redirect_stdout(io.StringIO()) as out:
            c.credit_section()
        self.assertIn("-$80.00", out.getvalue())
        self.assertEqual(c.total("expenses"), 0)

    def test_x_takes_the_name_literally(self):
        self.given("2027-01-02", txn("2027-01-02", MONTHLY, BANK, 1))
        with self.assertRaises(SystemExit):
            c.exclude(".")

    def test_budget_counts_from_a_rule_that_starts_mid_month(self):
        spending = [
            txn("2027-01-05", WEEKLY, BANK, 50),
            txn("2027-01-26", WEEKLY, BANK, 30),
        ]
        self.given("2027-01-10", *spending)
        weekly = c.budget_report("2027-01")[1][1]
        self.assertEqual((weekly.spent, weekly.limit, str(weekly.start)), (80, None, "2027-01-25"))
        self.given("2027-01-31", *spending)
        weekly = c.budget_report("2027-01")[1][1]
        self.assertEqual((weekly.spent, weekly.limit), (30, 200))

    def test_monthly_budget_is_prorated_in_a_week(self):
        self.given("2027-03-10", txn("2027-03-09", MONTHLY, BANK, 1))
        monthly, weekly = c.budget_report("2027-03-08..2027-03-15")[1][:2]
        self.assertAlmostEqual(monthly.limit, 70)
        self.assertAlmostEqual(weekly.limit, 200)

    def test_planned_transfer_is_settled_up_to_a_week_early(self):
        for day, pending in (("2027-02-08", []), ("2027-02-07", [("2027-02-15", 500)])):
            self.given("2027-02-09", txn(day, SAVINGS, BANK, 500))
            self.assertEqual([(str(d), a) for d, a in c.planned_transfers()], pending)

    def test_partial_transfer_leaves_the_rest_pending(self):
        self.given("2027-02-09", txn("2027-02-08", SAVINGS, BANK, 200))
        self.assertEqual([(str(d), a) for d, a in c.planned_transfers()], [("2027-02-15", 300)])

    def test_pending_income_settles_oldest_first(self):
        self.given(
            "2027-01-20",
            txn("2026-12-20", DEBTOR, "revenue:allowance", 100),
            txn("2027-01-04", DEBTOR, "revenue:allowance", 100),
            txn("2027-01-05", BANK, DEBTOR, 120),
        )
        self.assertEqual(c.pending_income("-p", "2027-01"), 80)
        self.assertEqual(c.pending_income("-p", "2026-12"), 0)

    def test_weekend_counts_only_cash(self):
        self.given(
            "2027-01-09",
            txn("2027-01-08", MONTHLY, CASH, 60),
            txn("2027-01-08", MONTHLY, BANK, 500),
            txn("2027-01-07", MONTHLY, CASH, 40),
        )
        self.assertEqual(c.weekend_spending(date(2027, 1, 8), date(2027, 1, 10)), 60)

    def test_periods(self):
        self.given("2027-01-02")
        for text, parsed in (("dic", "2026-12"), ("ene", "2027-01"), ("dic 2025", "2025-12"), ("2026", "2026")):
            self.assertEqual(c.parse_period(text), parsed)

    def test_every_command_runs(self):
        self.given("2027-01-02", txn("2027-01-02", MONTHLY, CASH, 10))
        for command in "fwmoap":
            with self.subTest(command):
                self.assertTrue(self.run_cuentas(command))
        self.assertIn("status", self.run_cuentas("help"))


if __name__ == "__main__":
    unittest.main()
