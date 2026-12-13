"""Model tests: run with `pytest -q` after scripts/get_data.sh."""
import pathlib

import duckdb
import pytest

ROOT = pathlib.Path(__file__).resolve().parents[1]
DATA = ROOT / "data" / "olist"


@pytest.fixture(scope="module")
def con():
    if not (DATA / "olist_orders_dataset.csv").exists():
        pytest.skip("Olist data not downloaded; run scripts/get_data.sh")
    c = duckdb.connect()
    for f in ("00_staging.sql", "01_marts.sql"):
        c.execute((ROOT / "sql" / f).read_text().replace("${DATA}", str(DATA.resolve())))
    return c


def test_blocking_quality_checks_pass(con):
    dq = con.execute((ROOT / "sql" / "02_data_quality.sql").read_text()).df()
    failing = dq[(dq.informational == 0) & (dq.failing_rows > 0)]
    assert failing.empty, failing.to_string()


def test_fct_orders_grain(con):
    n, d = con.execute("SELECT COUNT(*), COUNT(DISTINCT order_id) FROM fct_orders").fetchone()
    assert n == d == 99441


def test_one_review_per_order(con):
    assert con.execute("SELECT COUNT(*) - COUNT(DISTINCT order_id) FROM int_order_review").fetchone()[0] == 0


def test_item_totals_reconcile(con):
    a = con.execute("SELECT SUM(item_value) FROM fct_orders").fetchone()[0]
    b = con.execute("SELECT SUM(price) FROM stg_order_items").fetchone()[0]
    assert abs(a - b) < 0.01


def test_late_flag_only_for_delivered(con):
    assert con.execute("SELECT COUNT(*) FROM fct_orders WHERE delivered_at IS NULL AND is_late IS NOT NULL").fetchone()[0] == 0


def test_customer_dim_counts_match(con):
    a = con.execute("SELECT SUM(orders) FROM dim_customers").fetchone()[0]
    b = con.execute("SELECT COUNT(*) FROM fct_orders WHERE is_delivered").fetchone()[0]
    assert a == b
