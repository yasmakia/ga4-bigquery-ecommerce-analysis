# 🛒 ga4-bigquery-ecommerce-analysis

**English** · [Français](README.fr.md)

> SQL analysis of the **Google Merchandise Store GA4 data** (Google's official online shop: t-shirts, mugs, merch) in **BigQuery**, from November 1, 2020 to January 31, 2021, with quantified findings and business recommendations.

![BigQuery](https://img.shields.io/badge/BigQuery-SQL-669DF6?logo=googlebigquery&logoColor=white)
![GA4](https://img.shields.io/badge/GA4-BigQuery%20export-E37400?logo=googleanalytics&logoColor=white)
![Looker Studio](https://img.shields.io/badge/Looker%20Studio-dashboard-4285F4?logo=looker&logoColor=white)
![Python](https://img.shields.io/badge/Python-standard%20library-3776AB?logo=python&logoColor=white)

### 👉 [Open the interactive Looker Studio dashboard](https://lookerstudio.google.com/reporting/8b97f14d-5f21-4703-9d83-fb0d06cc8416)

![Dashboard](images/dashboard.svg)

## 1. Context

Google publishes the raw (obfuscated) BigQuery export of its online store's GA4 property for free: `bigquery-public-data.ga4_obfuscated_sample_ecommerce`. It covers 92 days, **270,154 users**, **360,129 sessions** and **4,452 orders**, over a period that includes Black Friday and Christmas.

I play the role of the store's Data Analyst, answering questions from her manager.

## 2. Questions

1. **Traffic**: how many visitors and sessions, and how does it evolve? What was the effect of Black Friday and Christmas?
2. **Funnel**: at which step of the purchase path do we lose customers (product view → cart → checkout → purchase)? Does it hold when the order of the steps is enforced?
3. **Revenue**: which sources and devices bring in the most?
4. **Products**: which products are viewed a lot but rarely added to the cart?
5. **Loyalty**: do returning visitors convert better than new ones?

## 3. Method

| Step | Tool |
|---|---|
| Queries on the raw GA4 export (`events_*` tables filtered with `_TABLE_SUFFIX`) | **BigQuery / SQL** |
| Reading nested event parameters (`ga_session_id`, `ga_session_number`) | `UNNEST(event_params)` |
| Per-user funnel by device, with a total row | conditional aggregation `MAX(IF(...))` + `ROLLUP` |
| Ordered funnel (each step must happen after the previous one) | chained **CTEs** + window functions `MIN() OVER`, `LAG()`, `FIRST_VALUE()` |
| Product-level analysis | `UNNEST(items)` + `RANK() OVER` |
| Breakdown by medium and device in a single query | `UNION ALL` + `COUNT(DISTINCT ...)` |
| Static visuals | Python script [`scripts/make_dashboard.py`](scripts/make_dashboard.py), reads [`results/`](results) |
| Interactive dashboard | [Looker Studio](https://lookerstudio.google.com/reporting/8b97f14d-5f21-4703-9d83-fb0d06cc8416), live on BigQuery |

| Query | Question |
|---|---|
| [`01_events_overview.sql`](sql/01_events_overview.sql) | Which events are collected, and how many? |
| [`02_users_sessions_daily.sql`](sql/02_users_sessions_daily.sql) | Users and sessions per day |
| [`03_purchase_funnel.sql`](sql/03_purchase_funnel.sql) | Purchase funnel, overall and by device |
| [`04_revenue_by_source.sql`](sql/04_revenue_by_source.sql) | Revenue, transactions and conversion rate by medium and device |
| [`05_ordered_funnel.sql`](sql/05_ordered_funnel.sql) | Funnel with the steps in chronological order |
| [`06_products.sql`](sql/06_products.sql) | Top 50 most viewed products: views, add-to-carts, purchases |
| [`07_new_vs_returning.sql`](sql/07_new_vs_returning.sql) | New vs returning visitors: conversion and average basket |

The raw results of each query are in [`results/`](results) as CSV files.

## 4. Findings

### ① The traffic peak is not Black Friday, but the 2nd week of December
- **Black Friday (Nov 27)** brings **3,985 sessions**, only +14% vs the Nov 1–19 average (3,485 sessions/day).
- The real peak is **December 8, with 7,588 sessions** (×2.2 vs early November), and traffic stays above 5,600 sessions/day from Dec 8 to 11. These are most likely the last order dates for delivery before Christmas.
- From Nov 23 to Dec 13, the average is 4,660 sessions/day (**+34%** vs early November). Traffic then collapses at Christmas: about 2,650–2,800 sessions/day from Dec 24 to 27.
- Weekends are always the quietest days (minimum: 2,170 sessions on Sunday, Nov 8).

### ② The biggest funnel leak is the add-to-cart step, and mobile converts as well as desktop

![Funnel](images/funnel.svg)

| Step | Users | To next step |
|---|---|---|
| Product view | 62,576 | **20.5%** add to cart |
| Add to cart | 12,802 | 77.0% begin checkout |
| Begin checkout | 9,852 | **45.6%** purchase |
| Purchase | 4,489 | 7.2% of users who viewed a product |

- **79.5%** of users who view a product never add it to the cart: the largest loss in volume (almost 50,000 people).
- More than half (**54.4%**) of users who begin checkout don't buy. Event details show a sharp drop between entering shipping info (`add_shipping_info`: 9,714 users) and payment info (`add_payment_info`: 5,751), i.e. **−41%**. This is typically when shipping costs appear.
- The common belief "we lose customers on mobile" **doesn't hold**: mobile converts as well as desktop, even slightly better (7.46% vs 7.0% from product view to purchase, and 1.27% vs 1.23% conversion per session).

### ③ In chronological order, only 4.6% of product viewers complete the path
The funnel above counts users who triggered each event at some point. Query `05` only counts a step if it happens **after** the previous one for the same user.

| Step (in order) | Users | To next step |
|---|---|---|
| First product view | 61,252 | 19.7% add to cart afterwards |
| Add to cart after that view | 12,052 | **40.7%** begin checkout afterwards |
| Checkout after that cart | 4,909 | 57.7% purchase afterwards |
| Purchase after that checkout | 2,833 | **4.63%** of viewers |

- The add-to-cart rate barely changes (19.7% vs 20.5%): the product page really is the first leak.
- The cart → checkout step falls from 77.0% to **40.7%**. Many checkouts are not preceded by an add-to-cart in the period (cart created before Nov 1, "buy now" paths, or tracking gaps). The unordered funnel therefore **overestimates** this step.
- 2,833 buyers follow the full path in order, out of 4,489 buyers in total: **37% of buyers skip or reorder at least one step**. Worth checking with the tracking team before using this funnel as a KPI.

### ④ T-shirts and sweatshirts are viewed a lot but added to the cart less than accessories
Across the 50 most viewed products, **27.4%** of viewers add the product to the cart (25.5% across all products with more than 1,000 viewers).

| Product | Viewers | Rank in views | Add-to-cart rate |
|---|---|---|---|
| YouTube Icon Tee Grey | 12,696 | 4 | **16.7%** |
| YouTube Icon Tee Charcoal | 10,700 | 7 | 18.7% |
| Google Land & Sea French Terry Sweatshirt | 10,201 | 9 | 18.7% |
| Google Heather Green Speckled Tee | 9,052 | 18 | 20.4% |
| *For comparison:* Android Iconic Hat White | 5,931 | 50 | **41.3%** |
| *For comparison:* Android Iconic Beanie | 6,161 | 49 | 40.6% |

- The weakest products are **sized apparel**, while one-size accessories (caps, beanies) convert twice as well. The size choice is a likely barrier, which supports recommendation 1.
- YouTube Icon Tee Grey is the 4th most viewed product but only ranks 31st in add-to-carts: the clearest case to test first.

### ⑤ Returning visitors convert 4.6 times better and bring two thirds of revenue

| Visitor type | Sessions | Conversion rate | Average basket | Revenue | Revenue per session |
|---|---|---|---|---|---|
| New | 261,238 (72.5%) | 0.68% | $68.35 | $121,668 (33.6%) | $0.47 |
| Returning | 98,891 (27.5%) | **3.10%** | **$78.39** | **$240,497 (66.4%)** | **$2.43** |

- A returning session is worth **5.2 times** more than a new one.
- Most traffic is new visitors who don't buy on their first visit: bringing them back is the main lever.
- Conversion is measured here per session with a purchase, and the average basket as revenue / sessions with a purchase (the obfuscated dataset reuses some `transaction_id`s across sessions).

### ⑥ Organic brings the most revenue, referral converts best, and paid underperforms
**Total revenue: $362,165**, average order value: $81.35.

| Medium | Share of sessions | Share of revenue | Conversion rate |
|---|---|---|---|
| Organic (SEO) | 34.1% | 28.7% ($104k) | 1.01% |
| Referral | 17.6% | **23.1%** ($84k) | **1.56%** |
| Direct | 23.2% | 22.0% ($80k) | 1.16% |
| CPC (Google Ads) | 4.3% | **2.5%** ($9k) | **0.85%** (lowest) |

- **Referral** brings $1.31 per session, vs $0.85 for organic and $0.58 for CPC.
- **Desktop: 58% of revenue, mobile: 41%, tablet: 2%**, almost the same as their shares of sessions. Both devices are equally profitable.

## 5. Recommendations

1. **Fix the product page first, before the checkout.** That's where 4 out of 5 visitors drop. Start with the most viewed sized apparel (YouTube Icon Tee, Land & Sea sweatshirt): visible size guide, better photos, sticky "Add to cart" button on mobile, reviews and stock shown.
2. **Show shipping costs on the product page or in the cart.** The 41% drop between shipping and payment points to a bad surprise at the final price. Also test a free-shipping threshold close to the average order (about $80).
3. **Invest in bringing visitors back.** Returning visitors convert 4.6 times better: email capture on the first visit (welcome discount), remarketing, and cart reminders.
4. **Realign the commercial calendar and acquisition budget.** Launch year-end campaigns in early December rather than betting on Black Friday, reduce or rework Google Ads campaigns (0.85% conversion), and reinvest in partnerships and referral links, which convert best.
5. **Audit the funnel tracking.** 37% of buyers don't follow the steps in order: check `add_to_cart` and `begin_checkout` tagging before setting funnel KPIs.

## 6. Limitations

- The dataset is **obfuscated** by Google: part of the sources is hidden (`(data deleted)` = 14% of revenue, `<Other>`). Conclusions by source are trends, not exact figures.
- `traffic_source` is the user's **first touch**, not the source of the purchase session.
- Funnel `03` counts users who triggered each event over the period; funnel `05` adds the chronological order but starts from each user's first product view only.
- In `06`, some products show 0 buyers because item names in `purchase` events don't always match those in `view_item` (obfuscation). The add-to-cart rate is the reliable metric.
- The sum of daily sessions (360,974) is slightly higher than the total (360,129), because sessions spanning midnight are counted on both days.

## 7. Dashboard

- **Interactive:** [Looker Studio dashboard](https://lookerstudio.google.com/reporting/8b97f14d-5f21-4703-9d83-fb0d06cc8416), connected live to BigQuery, with filters by date, device and medium.
- **Static:** the visuals in this README are generated by [`scripts/make_dashboard.py`](scripts/make_dashboard.py) from the CSV files in [`results/`](results) (Python standard library only):

```bash
python scripts/make_dashboard.py
```

## 8. Use of AI

I used AI (Claude) to help structure the queries and write the analysis, then **ran every query in BigQuery and checked every figure** in this README against the results (files in [`results/`](results)).

## Reproduce the analysis

1. Open the [BigQuery console](https://console.cloud.google.com/bigquery). The free sandbox is enough, no credit card needed.
2. Copy a query from the [`sql/`](sql) folder and run it. The dataset is public.
3. Export the results to `results/` and run `python scripts/make_dashboard.py` to rebuild the visuals.

---

**Yasmine Makia** — Digital Product Owner & full stack developer · web, data, marketing.
