# E-commerce delivery and customer analytics (Olist, SQL + DuckDB)

**Which late deliveries cost a Brazilian marketplace its reviews, where they happen, and why customers don't come back.**

I modelled about 100,000 real orders from [Olist](https://github.com/olist/work-at-olist-data) (Brazil, 2016–2018) into a small star schema in SQL, added data-quality checks and tests, and answered nine business questions. Every number below is produced by `python run.py` and saved in [`results/`](results).

| Orders | Customers | GMV | Avg order value | Avg review | Delivered late | Median delivery |
|---|---|---|---|---|---|---|
| 98,199 | 94,983 | R$15.7M | R$160 | 4.12 / 5 | 6.8% | 10.2 days |

*Scope: orders not canceled or unavailable. GMV = item price + freight.*

---

## Key findings

### 1. Late orders are 6.7% of orders but about 28% of all 1–2 star reviews

![Average review score by delivery vs promised date](charts/late_vs_review.png)

| Delivered vs promised date | Orders | Avg review | 1–2 star reviews |
|---|---|---|---|
| 7+ days early | 75,744 | 4.31 | 9.0% |
| On time (0–6 days early) | 13,699 | 4.17 | 10.8% |
| 1–3 days late | 1,852 | 3.29 | 32.1% |
| 4–7 days late | 1,748 | 2.10 | 67.7% |
| 8+ days late | 2,781 | **1.70** | **79.3%** |

Even a 1–3 day delay cuts the average score by almost a full star. If late orders were reviewed like on-time ones, there would be **about 3,400 fewer 1–2 star reviews (27.6% of all of them)** ([`a9`](sql/analysis/a9_bad_reviews_from_lateness.sql)).

### 2. Lateness is a peak-season problem

![Monthly orders and late-delivery rate](charts/monthly_trend.png)

Orders grew about 8× between January 2017 and August 2018. The late rate stayed near 3% until November 2017 (Black Friday: 12.4%) and peaked in **February–March 2018 at 14–19%**, then fell back to 1–7%. The network handled steady growth but not demand spikes.

### 3. Rio de Janeiro is the biggest fixable lever

![Late-delivery rate by state](charts/late_by_state.png)

The north-eastern states have the highest late rates (Maranhão 17.4%, Ceará 13.8%, Bahia 12.2%), but they are small. **Rio de Janeiro has 12,350 delivered orders and a 12.1% late rate**, nearly three times São Paulo's 4.5%, even though RJ borders São Paulo, where 71% of items are shipped from. Bringing RJ to SP's level would avoid roughly 940 late orders.

### 4. Retention is the bigger problem, and delivery doesn't explain it

![Repeat rate by first-order experience](charts/first_experience_retention.png)

Only **3.0% of customers ever place a second order**, though repeat customers spend 1.9× as much (R$309 vs R$161). The first order's review barely changes that: 3.03% return after a 4–5 star first order vs 2.81% after a 1–2 star one. So a good delivery protects ratings, but on its own it doesn't bring customers back. That needs a retention lever (post-purchase offers, loyalty), not just logistics.

### 5. Other numbers worth knowing

* **Payments:** credit card is 75.5% of orders, and 21.4% of card orders use 6+ instalments; boleto (bank slip) is 19.9% ([`a8`](results/a8_payments.csv)).
* **Categories:** health & beauty, watches & gifts and bed/bath/table lead revenue; bed/bath/table has the lowest review score of the top 10 (3.92) ([`a7`](results/a7_categories.csv)).

## Recommendations

1. **Pad the promised date in peak weeks and slow lanes** (Nov–Mar; RJ and the north-east). Reviews depend on delivery against the *promise*, and orders that arrive 7+ days early still score 4.31, so a more cautious estimate costs little.
2. **Investigate the Rio de Janeiro lanes first:** high volume, 12.1% late, and a median of 12 days against São Paulo's 7.2.
3. **Trigger a proactive message and voucher when an order is going to miss its date.** 8+ day delays turn 79% of reviews into 1–2 stars.
4. **Treat retention as its own project.** At a 3% repeat rate, each extra point of repeat buyers adds about 930 customers who spend nearly twice as much.

## How it's built

```
sql/00_staging.sql         typed views over the raw CSVs, English category names
sql/01_marts.sql           fct_orders (1 row per order), fct_order_items, dim_customers
sql/02_data_quality.sql    10 checks: 5 blocking (unique keys, grain, orphans, ranges), 5 informational
sql/analysis/a1…a9.sql     one file per business question
run.py                     builds the models, runs checks + analyses, writes results/ and charts/
tests/test_models.py       grain, reconciliation and dedup tests (pytest)
```

**Modelling decisions**

* **Late** = delivered on a later calendar date than the estimate shown at purchase.
* **Reviews:** 547 orders have more than one review; I keep the latest answer per order.
* **Customers:** `customer_unique_id` is the real person (Olist issues a new `customer_id` per order); repeat rate uses delivered orders.
* **Known data issues** are counted, not hidden: 8 "delivered" orders have no delivery date, 775 orders have no items, and 309 delivered orders' payments differ from items + freight by more than R$1 (vouchers, mostly). See [`results/data_quality.csv`](results/data_quality.csv).

## Run it

```bash
pip install -r requirements.txt
bash scripts/get_data.sh            # clones the public Olist data into data/olist
python run.py                       # ~3 seconds; prints every result
python run.py --export              # also writes the star schema to export/ (CSV + Parquet) for Power BI or Tableau
pytest -q                           # 6 model tests
```

Data: Olist, [`olist/work-at-olist-data`](https://github.com/olist/work-at-olist-data) (MIT licence). Amounts are in Brazilian reais (R$).
