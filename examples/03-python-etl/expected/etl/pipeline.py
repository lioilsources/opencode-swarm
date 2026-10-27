"""Orders ETL: CSV -> cleaned orders -> EUR -> monthly aggregate per country."""
from __future__ import annotations

import argparse
import csv
import datetime
import json
import logging
from collections import defaultdict
from dataclasses import dataclass
from decimal import ROUND_HALF_UP, Decimal, InvalidOperation
from pathlib import Path
from typing import Iterable

log = logging.getLogger(__name__)
CENT = Decimal("0.01")


@dataclass(frozen=True)
class Order:
    order_id: str
    date: datetime.date
    customer: str
    country: str
    amount: Decimal
    currency: str


def _parse_row(row: dict[str, str]) -> Order:
    oid = (row.get("order_id") or "").strip()
    raw_date = (row.get("date") or "").strip()
    try:
        if len(raw_date) != 10:
            raise ValueError
        d = datetime.date.fromisoformat(raw_date)
    except ValueError:
        raise ValueError(f"order {oid}: invalid date {raw_date!r}") from None
    raw_amount = (row.get("amount") or "").strip()
    try:
        amount = Decimal(raw_amount)
        if not amount.is_finite():
            raise InvalidOperation
    except InvalidOperation:
        raise ValueError(f"order {oid}: invalid amount {raw_amount!r}") from None
    if amount < 0:
        raise ValueError(f"order {oid}: negative amount {raw_amount}")
    return Order(
        order_id=oid,
        date=d,
        customer=(row.get("customer") or "").strip(),
        country=(row.get("country") or "").strip().upper(),
        amount=amount,
        currency=(row.get("currency") or "").strip().upper(),
    )


def load_orders(path: Path) -> tuple[list[Order], list[str]]:
    orders: list[Order] = []
    errors: list[str] = []
    seen: set[str] = set()
    with Path(path).open(newline="", encoding="utf-8") as fh:
        for row in csv.DictReader(fh):
            oid = (row.get("order_id") or "").strip()
            if oid in seen:
                errors.append(f"order {oid}: duplicate order_id")
                continue
            try:
                order = _parse_row(row)
            except ValueError as exc:
                errors.append(str(exc))
                seen.add(oid)
                continue
            seen.add(oid)
            orders.append(order)
    return orders, errors


def to_eur(amount: Decimal, currency: str, rates: dict[str, float]) -> Decimal:
    rate = rates[currency.upper()]
    return (amount * Decimal(str(rate))).quantize(CENT, rounding=ROUND_HALF_UP)


def aggregate_monthly(orders: Iterable[Order], rates: dict[str, float]) -> dict[str, dict[str, float]]:
    sums: dict[str, dict[str, Decimal]] = defaultdict(lambda: defaultdict(Decimal))
    for o in orders:
        try:
            eur = to_eur(o.amount, o.currency, rates)
        except KeyError:
            continue
        sums[o.date.strftime("%Y-%m")][o.country] += eur
    return {
        month: {c: float(v.quantize(CENT, rounding=ROUND_HALF_UP)) for c, v in sorted(by_country.items())}
        for month, by_country in sorted(sums.items())
    }


def run(input_csv: Path, output_json: Path, rates_json: Path) -> dict:
    rates = json.loads(Path(rates_json).read_text(encoding="utf-8"))
    orders, rejected = load_orders(input_csv)
    result = {
        "months": aggregate_monthly(orders, rates),
        "rejected": rejected,
        "skipped_currency": [o.order_id for o in orders if o.currency not in rates],
    }
    Path(output_json).write_text(json.dumps(result, indent=2, ensure_ascii=False), encoding="utf-8")
    return result


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("input_csv", type=Path)
    ap.add_argument("output_json", type=Path)
    ap.add_argument("--rates", type=Path, required=True)
    args = ap.parse_args(argv)
    res = run(args.input_csv, args.output_json, args.rates)
    print(f"{len(res['months'])} months, {len(res['rejected'])} rejected, {len(res['skipped_currency'])} skipped")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
