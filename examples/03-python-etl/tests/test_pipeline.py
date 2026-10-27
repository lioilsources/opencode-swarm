import json
import subprocess
import sys
from datetime import date
from decimal import Decimal
from pathlib import Path

import pytest

from etl.pipeline import Order, aggregate_monthly, load_orders, run, to_eur

DATA = Path(__file__).resolve().parent.parent / "data"
RATES = {"EUR": 1.0, "CZK": 0.04, "SEK": 0.088}


def test_load_orders_cleans_and_rejects():
    orders, errors = load_orders(DATA / "orders.csv")
    ids = [o.order_id for o in orders]
    assert ids == ["1001", "1002", "1004", "1005", "1008", "1009"]
    assert len(errors) == 4
    for bad in ("1003", "1006", "1007", "1002"):
        assert any(bad in e for e in errors), bad
    kolo = next(o for o in orders if o.order_id == "1004")
    assert kolo.country == "CZ" and kolo.currency == "CZK"
    assert kolo.date == date(2026, 1, 28)
    assert kolo.amount == Decimal("500")
    assert isinstance(orders[0], Order)


@pytest.mark.parametrize(
    "amount,currency,expected",
    [("1250.50", "CZK", "50.02"), ("99.90", "EUR", "99.90"), ("1000", "SEK", "88.00"), ("0.125", "EUR", "0.13")],
)
def test_to_eur(amount, currency, expected):
    assert to_eur(Decimal(amount), currency, RATES) == Decimal(expected)


def test_to_eur_unknown_currency():
    with pytest.raises(KeyError):
        to_eur(Decimal("1"), "PLN", RATES)


def test_aggregate_monthly():
    orders, _ = load_orders(DATA / "orders.csv")
    agg = aggregate_monthly(orders, RATES)
    assert agg == {"2026-01": {"CZ": 70.02, "DE": 99.9}, "2026-02": {"DE": 40.1, "SE": 88.0}}
    assert list(agg) == sorted(agg)


def test_run_writes_json(tmp_path):
    out = tmp_path / "out.json"
    result = run(DATA / "orders.csv", out, DATA / "rates.json")
    on_disk = json.loads(out.read_text(encoding="utf-8"))
    assert on_disk == result
    assert on_disk["skipped_currency"] == ["1009"]
    assert len(on_disk["rejected"]) == 4
    assert on_disk["months"]["2026-01"]["CZ"] == 70.02


def test_cli(tmp_path):
    out = tmp_path / "cli.json"
    root = Path(__file__).resolve().parent.parent
    proc = subprocess.run(
        [sys.executable, "-m", "etl.pipeline", str(DATA / "orders.csv"), str(out), "--rates", str(DATA / "rates.json")],
        cwd=root, capture_output=True, text=True,
    )
    assert proc.returncode == 0, proc.stderr
    assert json.loads(out.read_text(encoding="utf-8"))["months"]
