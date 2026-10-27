# Orders ETL (Python, stdlib only)

Implement `etl/pipeline.py`: read an orders CSV, clean it, convert to EUR and aggregate per month and country.
Sample input: `data/orders.csv`, exchange rates: `data/rates.json` (`{"CZK": 0.04}` means 1 CZK = 0.04 EUR).

## Required API (tests import these names)
```python
@dataclass(frozen=True)
class Order:
    order_id: str
    date: datetime.date
    customer: str
    country: str      # upper-case ISO code
    amount: Decimal
    currency: str     # upper-case

def load_orders(path: Path) -> tuple[list[Order], list[str]]
    # returns (valid orders, error messages); one error string per rejected row, containing the order_id
def to_eur(amount: Decimal, currency: str, rates: dict[str, float]) -> Decimal
    # raises KeyError for an unknown currency; result quantized to 0.01 (ROUND_HALF_UP)
def aggregate_monthly(orders: Iterable[Order], rates: dict[str, float]) -> dict[str, dict[str, float]]
    # {"2026-01": {"CZ": 70.02, "DE": 99.9}, ...}; orders with unknown currency are skipped
def run(input_csv: Path, output_json: Path, rates_json: Path) -> dict
    # writes {"months": <aggregate>, "rejected": <errors>, "skipped_currency": [order_ids]} and returns it
```
CLI: `python -m etl.pipeline data/orders.csv out.json --rates data/rates.json` (exit code 0; prints a one-line summary).

## Cleaning rules
- Reject a row (with an error message) when: date is not ISO `YYYY-MM-DD`, amount is not a number, amount is negative, or `order_id` was already seen (keep the first occurrence).
- Normalise `country` and `currency` to upper case, strip whitespace everywhere.
- Money uses `Decimal`; aggregated values are floats rounded to 2 decimals. Output keys sorted (months, then countries).

## Done when
`python -m pytest -q` passes with `tests/test_pipeline.py`. No third-party packages.
