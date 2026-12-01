# Olist E-commerce Analysis: Delivery, Seller and Category Performance

## 📌 Executive Summary

I analyzed the Olist Brazilian marketplace in MySQL to answer one question: which delivery, seller and category problems are costing Olist ratings and repeat sales? The data covers nine tables of orders, payments, reviews, sellers, products and customers from September 2016 to October 2018. The biggest takeaway: sales are growing fast, but late deliveries drag ratings down and only about 3% of customers ever order twice.

## ✨ Key Highlights

- **Late deliveries:** 6.77% of delivered orders arrive late, and those orders average about 2.3 stars against about 4.3 for on-time orders.
- **Repeat customers:** only about 3% of customers bought more than once.
- **Category growth:** comparing January to August of 2017 and 2018, health_beauty added R\$522,545 and watches_gifts R\$502,022, the two biggest gains.

---

## 🗂️ Dataset & Methodology

- **Source & Scope:** Olist Brazilian e-commerce dataset, nine tables (orders, order items, payments, reviews, customers, sellers, products, geolocation and product-category translations). Orders run from September 2016 to October 2018. Revenue, delivery and review figures use delivered orders unless stated, and money is in Brazilian reais (R\$).
- **Tools Used:** MySQL 8.0 (MySQL Workbench) for all analysis, using joins, CTEs, window functions (RANK), CASE WHEN and date functions. Excel for removing blank rows from the CSV files before import.
- **Data Preparation:**
    - Loaded each CSV with `LOAD DATA INFILE`, removed fully blank rows and turned empty values into NULL with `NULLIF`. Worked on `_staging` copies so the raw tables stayed untouched.
    - Fixed a hidden byte-order-mark character at the start of the first column name in the category translation table, so the join to products worked.
    - Dates were stored as text, so I converted them with `STR_TO_DATE` and grouped months with `LEFT()`.
    - Counted `DISTINCT` order IDs wherever a join repeats orders (items, payments), and used a `LEFT JOIN` with `COALESCE` on category names so untranslated categories were not dropped.
    - Kept comparisons fair: sellers need at least 20 orders to be ranked, months with only a handful of orders were left out of rates, and growth compares January to August of 2017 and 2018.
- **Limits:** results show links, not causes. Late means at least one full day past the estimated date, and lost revenue is potential revenue, not confirmed refunds. Review comments are in Portuguese, so only the scores were used.

---

## 🔍 Key Insights & Findings

### 1. Late deliveries drag ratings down, and most customers get only one chance

- **Finding:** About 6.77% of delivered orders arrive late (at least a full day after the estimated date). Late orders average about 2.3 stars, against about 4.3 for orders that arrive on time or early. A typical order takes about 12 days to arrive, and only about 3% of customers place a second order.
- **Query Output / Chart:**

| Measure | Result |
| --- | --- |
| Delivered orders that arrive late | 6.77% |
| Average review score, on-time or early orders | about 4.3 |
| Average review score, late orders | about 2.3 |
| Average time from purchase to delivery | about 12 days |
| Customers who ordered more than once | about 3% |

- **Business Impact:** A two-star gap is large, and since most customers get a single delivery to impress them, late orders likely hurt both rating and repeat sales. Reducing late deliveries looks like the most direct lever for lifting the overall rating.

### 2. A small group of sellers causes the worst delivery, review and cancellation results

- **Finding:** Among sellers with at least 20 orders, the ten with the highest late rates are late on 25% to 33% of their orders, and their reviews average about 3.4 stars. Separately, two sellers cancel 17% to 20% of their orders, and voucher payments cancel more often (2.43%) than cards and boleto (0.46% to 0.58%). In July 2018, cancellations cost about R\$17,463 across 40 orders.
- **Query Output / Chart:**

| Measure | Platform | Problem sellers (20+ orders) |
| --- | --- | --- |
| Late-delivery rate | 6.77% | 25.00% to 33.33% (10 latest sellers) |
| Average review score | about 4.2 | 3.04 to 3.80, about 3.4 on average (same 10 sellers) |
| Cancellation rate | about 1% | 17.39% and 20.00% (2 sellers) |
| Revenue lost to cancellations, July 2018 | R\$17,463 from 40 orders | R\$9,200 from 1 seller, 3 orders |

- **Business Impact:** A short list of sellers is far easier to fix than a platform-wide problem, and these ten affect the ratings every customer sees. In total, about R\$95,235 in potential revenue was lost to cancellations, so keeping an eye on high-value cancellations matters too.

### 3. Growth is concentrated in a few categories, while fashion fades

- **Finding:** Comparing January to August of 2017 and 2018, health_beauty and watches_gifts added the most revenue, and watches_gifts climbed from 6th to 2nd place. Four of the ten weakest categories are fashion, and security_and_services stopped selling altogether. The declining categories are small, with a combined loss of about R\$19,700.
- **Query Output / Chart:** (January to August, revenue in R\$)

| Category | 2017 | 2018 | Change | Rank 2017 → 2018 |
| --- | --- | --- | --- | --- |
| health_beauty | 247,458 | 770,003 | +522,545 | 2 → 1 |
| watches_gifts | 206,284 | 708,306 | +502,022 | 6 → 2 |
| sports_leisure | 224,597 | 530,182 | +305,585 | 3 → 4 |
| computers_accessories | 219,639 | 502,432 | +282,793 | 4 → 5 |
| bed_bath_table | 259,621 | 537,514 | +277,893 | 1 → 3 |
| market_place | 15,191 | 7,566 | -7,625 | 29 → 52 |
| tablets_printing_image | 5,158 | 1,268 | -3,890 | 42 → 64 |
| fashion_male_clothing | 4,871 | 2,302 | -2,569 | 43 → 60 |

- **Business Impact:** Most of the new revenue comes from a handful of categories, so marketing and seller recruitment pay off fastest there. bed_bath_table, the 2017 leader, doubled its revenue but fell to 3rd because rivals grew faster. The weak categories are small, so fashion is a question to investigate rather than a crisis.

---

## 💡 Strategic Recommendations

1. **Make on-time delivery the headline service metric:** Track late and cancellation rates per seller every month, contact the ten latest sellers and the two with 17% to 20% cancellations first, and set limits that trigger a warning. → *Expected impact: late-delivery rate down from 6.77%, average review score up from about 4.2*
2. **Back the winning categories and investigate fashion:** Put marketing and seller recruitment behind health_beauty and watches_gifts, and find out why four fashion categories are slipping before deciding whether to invest or drop them. → *Expected impact: continued revenue growth in the top categories, stable revenue in fashion*
3. **Bring first-time customers back:** Send a follow-up offer after a smooth delivery, and survey the one-time big spenders to learn why they stopped. → *Expected impact: repeat-customer rate up from about 3%*

---

## 📂 Repository Structure

- `queries/` — Full SQL script (`olist_analysis.sql`) organized by business question (CTEs, window functions, aggregations)
- `visuals/` — Charts exported from query outputs (planned)
- `README.md` — This summary
