"""Build the Olist marts in DuckDB, run data-quality checks and every analysis query,
then write results/*.csv and charts/*.png.

Usage:
    python run.py --data data/olist            # folder holding the Olist CSVs
    python run.py --data data/olist --export   # also export the star schema for Power BI / Tableau
"""
import argparse
import pathlib
import sys

import duckdb
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = pathlib.Path(__file__).parent
SQL = ROOT / "sql"
RESULTS = ROOT / "results"
CHARTS = ROOT / "charts"

INK = "#1F2937"
BLUE = "#2563EB"
GREY = "#9CA3AF"
RED = "#DC2626"


def run_script(con, path, data):
    con.execute(path.read_text().replace("${DATA}", str(data)))


def style(ax, title, subtitle=None):
    ax.set_title(title, loc="left", fontsize=13, fontweight="bold", color=INK, pad=22 if subtitle else 10)
    if subtitle:
        ax.text(0, 1.02, subtitle, transform=ax.transAxes, fontsize=9.5, color="#4B5563")
    for side in ("top", "right"):
        ax.spines[side].set_visible(False)
    ax.spines["left"].set_color("#D1D5DB")
    ax.spines["bottom"].set_color("#D1D5DB")
    ax.tick_params(colors="#4B5563", labelsize=9)


def charts(res):
    CHARTS.mkdir(exist_ok=True)

    # 1. Late delivery vs review score
    d = res["a3_late_vs_review"]
    labels = [b.split(". ", 1)[1] for b in d["delivery_bucket"]]
    fig, ax = plt.subplots(figsize=(8, 4.2))
    colors = [BLUE, BLUE, RED, RED, RED]
    bars = ax.bar(labels, d["avg_review"], color=colors, width=0.62)
    for b, v, n in zip(bars, d["avg_review"], d["orders"]):
        ax.text(b.get_x() + b.get_width() / 2, v + 0.06, f"{v:.2f}", ha="center", fontsize=10, color=INK, fontweight="bold")
        ax.text(b.get_x() + b.get_width() / 2, 0.15, f"{n:,} orders", ha="center", fontsize=8, color="white")
    ax.set_ylim(0, 5.2)
    ax.set_ylabel("Average review score (1–5)", fontsize=9, color="#4B5563")
    style(ax, "Late deliveries sink review scores", "Delivered orders grouped by delivery date vs the date promised at checkout")
    fig.tight_layout(); fig.savefig(CHARTS / "late_vs_review.png", dpi=150); plt.close(fig)

    # 2. Monthly trend
    d = res["a2_monthly_trend"]
    fig, ax = plt.subplots(figsize=(8, 4.2))
    ax.plot(d["purchase_month"], d["orders"], color=BLUE, lw=2.2)
    ax.set_ylabel("Orders per month", fontsize=9, color="#4B5563")
    ax2 = ax.twinx()
    ax2.plot(d["purchase_month"], d["late_pct"], color=RED, lw=1.6, ls="--")
    ax2.set_ylabel("Late deliveries (%)", fontsize=9, color=RED)
    ax2.tick_params(colors=RED, labelsize=9)
    for side in ("top",):
        ax2.spines[side].set_visible(False)
    style(ax, "Orders grew ~8× in 20 months; lateness spiked at peaks", "Blue: orders per month · Red dashed: share delivered after the promised date")
    fig.autofmt_xdate()
    fig.tight_layout(); fig.savefig(CHARTS / "monthly_trend.png", dpi=150); plt.close(fig)

    # 3. Late % by state
    d = res["a4_delivery_by_state"].sort_values("late_pct")
    fig, ax = plt.subplots(figsize=(8, 5))
    nat = res["a1_headline_kpis"]["late_delivery_pct"].iloc[0]
    cols = [RED if v > nat else GREY for v in d["late_pct"]]
    ax.barh(d["customer_state"], d["late_pct"], color=cols)
    ax.axvline(nat, color=INK, lw=1, ls=":")
    ax.text(nat + 0.2, len(d) - 0.6, f"national average {nat}%", fontsize=8.5, color=INK)
    ax.set_xlim(0, d["late_pct"].max() * 1.55)
    for y, (v, m) in enumerate(zip(d["late_pct"], d["median_delivery_days"])):
        ax.text(v + 0.2, y, f"{v}%  ·  {m} days median", va="center", fontsize=8, color="#4B5563")
    ax.set_xlabel("Late deliveries (%)", fontsize=9, color="#4B5563")
    style(ax, "Where deliveries run late", "Customer states with 500+ delivered orders")
    fig.tight_layout(); fig.savefig(CHARTS / "late_by_state.png", dpi=150); plt.close(fig)

    # 4. First experience vs return
    d = res["a6_first_experience_retention"]
    fig, ax = plt.subplots(figsize=(8, 3.4))
    ax.barh(d["first_experience"], d["came_back_pct"], color=[RED, GREY, BLUE])
    for y, (v, n) in enumerate(zip(d["came_back_pct"], d["customers"])):
        ax.text(v + 0.05, y, f"{v}%  ({n:,} customers)", va="center", fontsize=9, color=INK)
    ax.set_xlabel("Customers who placed a second order (%)", fontsize=9, color="#4B5563")
    ax.set_xlim(0, max(d["came_back_pct"]) * 1.45)
    style(ax, "Very few customers come back, whatever their first order was like", "Repeat rate by the review left on the first delivered order")
    fig.tight_layout(); fig.savefig(CHARTS / "first_experience_retention.png", dpi=150); plt.close(fig)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", default="data/olist")
    ap.add_argument("--db", default=":memory:")
    ap.add_argument("--export", action="store_true", help="write the star schema to export/ as CSV + Parquet")
    a = ap.parse_args()
    data = pathlib.Path(a.data).resolve()
    if not (data / "olist_orders_dataset.csv").exists():
        sys.exit(f"Olist CSVs not found in {data}. Run scripts/get_data.sh first.")

    con = duckdb.connect(a.db)
    run_script(con, SQL / "00_staging.sql", data)
    run_script(con, SQL / "01_marts.sql", data)

    dq = con.execute((SQL / "02_data_quality.sql").read_text()).df()
    print("\nData-quality checks")
    for _, r in dq.iterrows():
        tag = "info" if r.informational else ("PASS" if r.failing_rows == 0 else "FAIL")
        print(f"  [{tag:4}] {r.check_name}: {r.failing_rows}")
    RESULTS.mkdir(exist_ok=True)
    dq.to_csv(RESULTS / "data_quality.csv", index=False)
    if ((dq.informational == 0) & (dq.failing_rows > 0)).any():
        sys.exit("A blocking data-quality check failed.")

    res = {}
    for q in sorted((SQL / "analysis").glob("*.sql")):
        df = con.execute(q.read_text()).df()
        res[q.stem] = df
        df.to_csv(RESULTS / f"{q.stem}.csv", index=False)
        print(f"\n== {q.stem}\n{df.to_string(index=False)}")

    charts(res)

    if a.export:
        out = ROOT / "export"; out.mkdir(exist_ok=True)
        for t in ("fct_orders", "fct_order_items", "dim_customers"):
            con.execute(f"COPY {t} TO '{out / t}.parquet' (FORMAT parquet)")
            con.execute(f"COPY {t} TO '{out / t}.csv' (HEADER)")
        print(f"\nStar schema exported to {out}")


if __name__ == "__main__":
    main()
