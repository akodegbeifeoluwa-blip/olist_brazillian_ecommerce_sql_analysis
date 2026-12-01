SELECT COUNT(*)
FROM olist_customers_staging;

SELECT COUNT(*)
FROM olist_geolocation_staging;

SELECT COUNT(*)
FROM olist_order_items_staging;

SELECT COUNT(*)
FROM  olist_order_payments_staging;

SELECT COUNT(*)
FROM  olist_order_reviews_staging;

SELECT COUNT(*)
FROM olist_orders_staging;

SELECT COUNT(*)
FROM olist_products_staging;

SELECT*
FROM olist_sellers_staging;

SELECT *
FROM product_name_translation_staging;

-- What is the mostly used payment type?--
SELECT payment_type, COUNT(*) AS Total_uses,
	RANK() OVER (ORDER BY COUNT(*)DESC) AS rank_num
FROM  olist_order_payments_staging
GROUP BY payment_type
ORDER BY rank_num;
/* Credit card is the most frequently used form of payment, it is used 3.88X more than boleto which 
comes second */

-- How orders and revenue change month by month?--
WITH monthly AS (
    SELECT LEFT(o.order_purchase_timestamp, 4) AS yr,
           LEFT(o.order_purchase_timestamp, 7) AS order_month,
           ROUND(SUM(p.payment_value),2) AS revenue
    FROM olist_orders_staging o
    JOIN olist_order_payments_staging p
      ON o.order_id = p.order_id
    GROUP BY yr, order_month
)
SELECT yr,
       order_month,
       revenue,
       RANK() OVER (ORDER BY revenue DESC) AS overall_rank,
       RANK() OVER (PARTITION BY yr ORDER BY revenue DESC) AS year_rank,
       CASE WHEN RANK() OVER (PARTITION BY yr ORDER BY revenue DESC) <= 3
            THEN 'Top 3' ELSE '' END AS top3_in_year
FROM monthly
ORDER BY yr, year_rank;
/* Thee are yearly ranks and overall ranks, 2017-11 generated the highest revenue in the year as well as throughout the data years available.
FOR 2016(It only has 3 months, which are the top 3), 2017(November tops, then December, then October), For 2018(April tops,
then March, then May) TOP 3 months have a pattern of being months closely related(in sequence) */

-- TOP 10 CATEGORIES WITH THE HIGHEST REVENUE--
SELECT COALESCE(t.product_category_name_english,
                p.product_category_name,
                'unknown') AS category,
       ROUND(SUM(oi.price), 2) AS revenue,
       RANK() OVER (ORDER BY SUM(oi.price) DESC) AS rank_no
FROM olist_order_items_staging oi
JOIN olist_products_staging p
  ON oi.product_id = p.product_id
LEFT JOIN product_name_translation_staging t
  ON p.product_category_name = t.product_category_name
GROUP BY category
ORDER BY rank_no
LIMIT 10;
/*health_beauty generates the highest overall revenue, followed  by watches_gift, then bed_bath_table */

-- WWHICH PRODUCT CATEGORIES ARE GROWING? --
WITH category_year AS (
    SELECT LEFT(o.order_purchase_timestamp, 4) AS yr,
           COALESCE(t.product_category_name_english,
                    p.product_category_name, 'unknown') AS category,
           SUM(oi.price) AS revenue
    FROM olist_order_items_staging oi
    JOIN olist_orders_staging o
      ON oi.order_id = o.order_id
    JOIN olist_products_staging p
      ON oi.product_id = p.product_id
    LEFT JOIN product_name_translation_staging t
      ON p.product_category_name = t.product_category_name
    WHERE o.order_status <> 'canceled'
      AND LEFT(o.order_purchase_timestamp, 4) IN ('2017', '2018')
      AND SUBSTRING(o.order_purchase_timestamp, 6, 2) <= '08'
    GROUP BY yr, category
),
ranked AS (
    SELECT yr, category, revenue,
           CAST(RANK() OVER (PARTITION BY yr ORDER BY revenue DESC) AS SIGNED) AS year_rank
    FROM category_year
),
compare AS (
    SELECT category,
           ROUND(MAX(CASE WHEN yr = '2017' THEN revenue END), 2)   AS rev_2017,
           ROUND(MAX(CASE WHEN yr = '2018' THEN revenue END), 2)  AS rev_2018,
           MAX(CASE WHEN yr = '2017' THEN year_rank END) AS rank_2017,
           MAX(CASE WHEN yr = '2018' THEN year_rank END) AS rank_2018
    FROM ranked
    GROUP BY category
)
SELECT category,
       rev_2017, rev_2018,
       ROUND(rev_2018 - rev_2017, 2) AS revenue_gain,
       rank_2017, rank_2018,
       rank_2017 - rank_2018 AS rank_change,
       ROUND((rev_2018 - rev_2017) / rev_2017 * 100, 1) AS growth_pct,
       CASE WHEN rev_2017 IS NULL THEN 'New'
            WHEN rev_2018 IS NULL THEN 'Dead'
            WHEN rev_2018 > rev_2017 THEN 'Growing'
            ELSE 'Declining' END AS status
FROM compare
ORDER BY revenue_gain DESC;
/* 2016 has only 3 months of data and 2018 data stops at August, so Jan-Aug 2017 was compared with Jan-Aug 2018.
   By growth %, small appliances, construction tools safety and construction tools lights lead, but they earned under 1,000 each in 2017, 
   so the % is inflated. By revenue gained, health_beauty (+522,545) and watches_gifts (+502,022) lead. Watches_gifts climbed from 
   rank 6 to 2, and construction_tools_construction from 45 to 18. bed_bath_table, sports_leisure and computers_accessories grew but 
   lost rank (bed_bath_table fell from 1 to 3), because other categories grew faster. */ 
   
-- WHICH PRODUCT CATEGORIES ARE DYING?--
WITH category_year AS (
    SELECT LEFT(o.order_purchase_timestamp, 4) AS yr,
           COALESCE(t.product_category_name_english,
                    p.product_category_name, 'unknown') AS category,
           SUM(oi.price) AS revenue
    FROM olist_order_items_staging oi
    JOIN olist_orders_staging o
      ON oi.order_id = o.order_id
    JOIN olist_products_staging p
      ON oi.product_id = p.product_id
    LEFT JOIN product_name_translation_staging t
      ON p.product_category_name = t.product_category_name
    WHERE o.order_status <> 'canceled'
      AND LEFT(o.order_purchase_timestamp, 4) IN ('2017', '2018')
      AND SUBSTRING(o.order_purchase_timestamp, 6, 2) <= '08'
    GROUP BY yr, category
),
ranked AS (
    SELECT yr, category, revenue,
           CAST(RANK() OVER (PARTITION BY yr ORDER BY revenue DESC) AS SIGNED) AS year_rank
    FROM category_year
),
compare AS (
    SELECT category,
           ROUND(MAX(CASE WHEN yr = '2017' THEN revenue END), 2)   AS rev_2017,
           ROUND(MAX(CASE WHEN yr = '2018' THEN revenue END), 2)  AS rev_2018,
           MAX(CASE WHEN yr = '2017' THEN year_rank END) AS rank_2017,
           MAX(CASE WHEN yr = '2018' THEN year_rank END) AS rank_2018
    FROM ranked
    GROUP BY category
)
SELECT category,
       rev_2017, rev_2018,
       ROUND(rev_2018 - rev_2017, 2) AS revenue_gain,
       rank_2017, rank_2018,
       rank_2017 - rank_2018 AS rank_change,
       ROUND((rev_2018 - rev_2017) / rev_2017 * 100, 1) AS growth_pct,
       CASE WHEN rev_2017 IS NULL THEN 'New'
            WHEN rev_2018 IS NULL THEN 'Dead'
            WHEN rev_2018 > rev_2017 THEN 'Growing'
            ELSE 'Declining' END AS status
FROM compare
WHERE rev_2018 < rev_2017 OR rev_2018 IS NULL
ORDER BY revenue_gain ASC;
/* Only security_and_services stopped selling completely (183 in 2017, nothing in 2018).The biggest revenue losses are market_place 
(-7,625, -50%) and tablets_printing_image (-3,890, -75%), which also lost over 20 ranks. Four of the ten weakest categories are fashion 
(male, female, sport, shoes). home_confort and fashion_shoes lost very little revenue but dropped 14-16 ranks, meaning they stayed stagnant 
while the platform grew. All declining categories are small, so their combined loss (about 19,700) is tiny ompared with the gains of the 
top categories. Fashion is worth a closer look. */

-- What is the Average Order Value? --
SELECT SUM(oop.payment_value) AS total_revenue,
	COUNT(DISTINCT(oos.order_id)) AS total_unique_orders, 
    ROUND(SUM(oop.payment_value) / COUNT(DISTINCT(oos.order_id)), 2) AS Avg_order_value
FROM olist_order_payments_staging AS oop
JOIN olist_orders_staging AS oos
	ON oop.order_id = oos.order_id
WHERE oos.order_status = 'Delivered';
/* Customers spend an average of 160 Brazillian reais on each order */

-- WHAT ARE THE TOP 10 CITIES WITH THE HIGHEST ORDERS?--
SELECT COUNT(DISTINCT(oos.order_id)) AS total_orders,
customer_city, customer_state
FROM olist_customers_staging as ocs
JOIN olist_orders_staging AS oos
    ON oos.customer_id = ocs.customer_id
WHERE order_status = 'Delivered'
GROUP BY customer_city, customer_state
ORDER BY total_orders DESC
LIMIT 10;
/* Sao Paulo tops the list with more than 15000 orders
There are thousands of single orders from small cities as well, and in total, they account for a large portion of our total orders */

-- NUMBER AND PERCENTAGE OF REPEAT CUSTOMERS--
WITH customer_orders AS 
(
    SELECT ocs.customer_unique_id,
           COUNT(DISTINCT oos.order_id) AS total_orders
    FROM olist_customers_staging AS ocs
    JOIN olist_orders_staging AS oos
      ON oos.customer_id = ocs.customer_id
    WHERE oos.order_status = 'delivered'
    GROUP BY ocs.customer_unique_id
)
SELECT COUNT(*) AS total_customers,
       SUM(CASE WHEN total_orders > 1 THEN 1 ELSE 0 END) AS repeat_customers,
       ROUND(SUM(CASE WHEN total_orders > 1 THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS repeat_rate_pct
FROM customer_orders;
/* Percentage of repeat customers is 3%, which means a lot of people are not buying again from olist */

-- TOP 10 CUSTOMERS BY SPEND?--
SELECT distinct(customer_unique_id),
	COUNT(DISTINCT(oops.order_id)) AS total_orders,
	ROUND(SUM(payment_value),2) AS total_customer_spend
FROM olist_customers_staging AS ocs
JOIN olist_orders_staging AS oos
	ON oos.customer_id = ocs.customer_id
JOIN olist_order_payments_staging AS oops
	ON oops.order_id = oos.order_id
WHERE order_status = 'Delivered'
GROUP BY customer_unique_id
ORDER BY total_customer_spend DESC
LIMIT 10;
/* For most of the top customers, their spend comes from making a single big purchase, there can be a simple research 
carried out to see why they just made a purchase once and stopped*/

-- WHAT IS THE AVERAGE TIME FROM PURCHASE TO DELIVERY? --
WITH DAY_TO_DELIVER AS
(SELECT order_id, order_purchase_timestamp, order_delivered_customer_date,
	TIMESTAMPDIFF(DAY, 
    STR_TO_DATE(order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'), 
    STR_TO_DATE(NULLIF(order_delivered_customer_date, ''), '%Y-%m-%d %H:%i:%s')) AS days_to_deliver
FROM olist_orders_staging
WHERE order_status = 'Delivered'
)
SELECT ROUND(avg(days_to_deliver), 2) AS avg_delivery_time
FROM DAY_TO_DELIVER;
/* The average order takes approximately 12 days to get delivered*/

-- WHAT % OF ORDERS GET DEIVERED LATE?--
SELECT COUNT(*) AS total_delivered,
	SUM(CASE WHEN TIMESTAMPDIFF(DAY, 
	STR_TO_DATE(order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s'),
    STR_TO_DATE(order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')) > 0
    THEN 1 ELSE 0 END) AS late_orders,
ROUND(SUM(CASE WHEN TIMESTAMPDIFF(DAY, 
	STR_TO_DATE(order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s'),
    STR_TO_DATE(order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')) > 0
    THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS Late_delivery_percentage
FROM olist_orders_staging
WHERE order_status = 'Delivered'
	AND order_delivered_customer_date != '';
/* 6.77% of orders are delivered late. Checking the relationship between late deliveries and review score*/

-- WHAT IS THE AVERAGE REVIEW SCORE FOR ORDERS?--
SELECT AVG(review_score) AS Avg_review_score
FROM olist_order_reviews_staging AS oors
JOIN olist_orders_staging as oos
	ON oors.order_id = oos.order_id
WHERE order_status = 'Delivered';
/*The average review score is approximately 4.2*/

-- WHAT IS THE AVERAGE REVIEW SCORE FOR TIMELY ORDERS AND LATE ORDERS? --
SELECT avg(review_score) AS avg_review_score,
 CASE WHEN TIMESTAMPDIFF(DAY, 
	STR_TO_DATE(order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s'),
    STR_TO_DATE(order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')) > 0 
    THEN 'late_delivery' ELSE 'on_time' END AS delivery_status
FROM olist_orders_staging as oos
JOIN olist_order_reviews_staging AS oors
	ON oors.order_id = oos.order_id
WHERE order_status = 'Delivered'
	AND order_delivered_customer_date != ''
GROUP BY delivery_status;
/* Early_delivery orders have approximately 4.3 stars while late orders have approximately 2.3 star rating. The average review can be improved
by ensuring timely delivery of orders*/

-- TOP 10 SELLERS BY REVENUE?--
SELECT oois.seller_id,
ROUND(SUM(oois.price), 2) AS revenue
FROM olist_order_items_staging AS oois
JOIN olist_orders_staging AS oos
	ON oos.order_id = oois.order_id
WHERE oos.order_status = 'Delivered'
GROUP BY oois.seller_id
ORDER BY revenue DESC
LIMIT 10);
/* There is no big gap in the revenues generated by sellers, the difference in revenue between sellers is moderate */

-- TOP 10 SELLERS WITH THE WORST REVIEW? --
SELECT oois.seller_id, 
	AVG(review_score) AS avg_review_score, 
    COUNT(DISTINCT oois.order_id) AS total_orders
FROM olist_orders_staging AS oos
JOIN olist_order_items_staging AS oois
	ON oois.order_id = oos.order_id
JOIN olist_order_reviews_staging AS oors
	ON oors.order_id = oois.order_id
WHERE oos.order_status = 'Delivered'
GROUP BY oois.seller_id
HAVING COUNT(DISTINCT oois.order_id) >= 20
ORDER BY avg_review_score ASC
LIMIT 10;
/* List of sellers contributing to a low average review, a good percentage of them have numerous orders, a research should still
be conducted to see why they have such low review_score */

-- LIST OF SELLERS WITH HIGH SALES BUT BAD REVIEW? --
SELECT oois.seller_id, 
	ROUND(AVG(review_score), 2) AS avg_review_score, 
    COUNT(DISTINCT oois.order_id) AS order_volume,
    ROUND(SUM(price), 2) AS total_sales
FROM olist_orders_staging AS oos
JOIN olist_order_items_staging AS oois
	ON oois.order_id = oos.order_id
JOIN olist_order_reviews_staging AS oors
	ON oors.order_id = oois.order_id
WHERE oos.order_status = 'Delivered'
GROUP BY oois.seller_id
HAVING COUNT(DISTINCT oois.order_id) >= 50
ORDER BY avg_review_score ASC
LIMIT 10;
/* the list  of seller_ids with bad review, a good amount of them have close to a hundred orders, the reason for te low revie should still
be looked into */

-- DOES INSTALLMENTS INCREASE ORDER VALUE?--
SELECT oop.payment_installments,
	COUNT(DISTINCT(oos.order_id)) AS total_unique_orders, 
    ROUND(SUM(oop.payment_value) / COUNT(DISTINCT(oos.order_id)), 2) AS Avg_order_value
FROM olist_order_payments_staging AS oop
JOIN olist_orders_staging AS oos
	ON oop.order_id = oos.order_id
WHERE oos.order_status = 'Delivered'
GROUP BY oop.payment_installments
ORDER BY oop.payment_installments;
/* Payment_installment rows with lot of orders generally increaseas as the installmental pay increase. A few dips appear where there
are very few orders, making those rows less reliable
Installments are linked to big orders but we can't say they cause them*/
    
-- DO LONGER PRODUCT DESCRIPTION LENGHT INFLUENCE ORDERS? -- 
SELECT CASE WHEN ops.product_description_lenght < 250 THEN 'Short (Under 250)'
			WHEN ops.product_description_lenght < 500 THEN 'Medium (250 - 499)'
            WHEN ops.product_description_lenght < 1000 THEN 'Long (500 - 999)'
            ELSE  'Very Long (>1000)' END AS description_group,
		COUNT(DISTINCT ops.product_id) AS total_products,
		COUNT(DISTINCT oois.order_id) AS total_unique_orders,
        ROUND( COUNT(DISTINCT oois.order_id) / COUNT(DISTINCT ops.product_id), 2) AS orders_per_product
FROM olist_products_staging AS ops
JOIN olist_order_items_staging AS oois
	ON oois.product_id = ops.product_id
WHERE ops.product_description_lenght IS NOT NULL
GROUP BY description_group
ORDER BY orders_per_product DESC;
/* products with at least 500 characters tend to get more orders each, but this doesnt prove longer product descriptions
get more orders */


-- WHAT IS THE CANCELLATION RATE BY MONTH?--
SELECT LEFT(order_purchase_timestamp, 7) AS order_month,
	COUNT(*) as Total_orders,
    SUM(CASE WHEN order_status = 'canceled' THEN 1 ELSE 0 END) AS canceled_orders,
    ROUND(SUM(CASE WHEN order_status = 'canceled' THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS Cancelled_orders_pct
FROM olist_orders_staging
GROUP BY order_month
ORDER BY Cancelled_orders_pct DESC;
/* The first 3 months (2018-10, 2018-09, 2016-09) were ignored because they have very few orders, so their percentages are
misleading. 2016-10 has the highest rate (7.41%), but it is early in the data.
From 2017 onward,cancellations stay low at roughly 1% or less. The highest amongst the busy months is 2018-08(1.29%).
Cancellations is small and fairly steady, so it is not the main problem */

-- DOES PAYMENT_TYPE MATTER IN CANCELLATION RATE? --
SELECT oop.payment_type,
	COUNT(DISTINCT oos.order_id) as Total_orders,
    COUNT(DISTINCT CASE WHEN oos.order_status = 'canceled' 
    THEN oos.order_id END) AS canceled_orders,
    ROUND(COUNT(DISTINCT CASE WHEN oos.order_status = 'canceled' 
    THEN oos.order_id END) / COUNT(DISTINCT oos.order_id) * 100, 2) AS Cancelled_orders_pct
FROM olist_orders_staging AS oos
JOIN olist_order_payments_staging AS oop
ON oop.order_id = oos.order_id
GROUP BY oop.payment_type
HAVING COUNT(DISTINCT oos.order_id) >= 30
ORDER BY Cancelled_orders_pct DESC;
/* Voucher has the highest cancellation rate (2.43%), about 4 to 5 times higher than credit card(0.58%), boleto(0.48%), and 
debit card (0.46%) */


-- WHAT IS THE CANCELLATION RATE BY SELLERS?--
SELECT oois.seller_id, 
		COUNT(DISTINCT oos.order_id) AS total_orders,
        COUNT(DISTINCT CASE WHEN oos.order_status = 'canceled' THEN oos.order_id END) AS cancelled_orders,
        ROUND( COUNT(DISTINCT CASE WHEN oos.order_status = 'canceled' THEN oos.order_id END) 
        / COUNT(DISTINCT oos.order_id) * 100, 2) AS sellers_cancel_rate_pct
FROM olist_order_items_staging AS oois
JOIN olist_orders_staging AS oos
	ON oos.order_id = oois.order_id
GROUP BY oois.seller_id
HAVING COUNT(DISTINCT oos.order_id) >= 20
ORDER BY sellers_cancel_rate_pct DESC
LIMIT 10;
/* Only sellers with at least 20 orders were included, so a single cancellation does not distort the rate. Two sellers stand out(20% and 
17.39% cancellation, far above the normal rate of about 1%. Several others sit between 5% and 8%.
Most sellers in this list have only 20-50 orders, so one extra cancellation can shift their rate noticeably. These sellers should be 
reviewed first, because we can't say why they cancel from this alone */

-- WHAT IS THE POTENTIAL REVENUE LOST TO CANCELLATIONS--
SELECT COUNT(DISTINCT oos.order_id) AS canceled_orders,
       ROUND(SUM(oois.price), 2) AS lost_revenue
FROM olist_order_items_staging AS oois
JOIN olist_orders_staging AS oos
  ON oos.order_id = oois.order_id
WHERE oos.order_status = 'canceled';
/* 95235 Brazillian reais is lost to cancelled orders */

-- WHAT IS THE REVENUE LOSS BY MONTH?--
SELECT LEFT(oos.order_purchase_timestamp, 7) AS order_month,
       COUNT(DISTINCT oos.order_id) AS canceled_orders,
       ROUND(SUM(oois.price), 2) AS lost_revenue
FROM olist_order_items_staging AS oois
JOIN olist_orders_staging AS oos
  ON oos.order_id = oois.order_id
WHERE oos.order_status = 'canceled'
GROUP BY order_month
ORDER BY lost_revenue DESC;
/* The highest revenue loss occured in 2018-07(17462.95) from 40 orders and it is almost 3X the following highest revenue loss which occured at 2017-11
(6409.23) at 30 orders*/

-- CHECKING IF THE 2018-07 CANCELLED ORDERS AND REVENUE LOSS IS FROM A SIGLE SELLER OR IT IS SPREAD OUT?--
SELECT seller_id, COUNT(DISTINCT oos.order_id), SUM(price) AS revenue_lost
FROM olist_order_items_staging AS oois
JOIN olist_orders_staging AS oos
	ON 	oos.order_id = oois.order_id
WHERE order_status = 'canceled'
AND LEFT(order_purchase_timestamp, 7) = '2018-07'
GROUP BY oois.seller_id
ORDER BY revenue_lost DESC;
/* The 2018-07 cancellations come from many sellers, most with only 1 canceled order.
But one seller accounts for 9,199.80, about 53% of the month's lost revenue, from only 3 orders (about 3,070 each). The top 3 sellers make 
up about 72%. Without that seller, the remaining canceled orders average roughly 223 each, similar to 2017-11 (about 214). The 2018-07 
spike is mostly a few very expensive orders from one seller, not a wider problem. */

-- WHAT IS THE LATE DELIVERY RATE PER SELLER?--
SELECT oois.seller_id,
       COUNT(DISTINCT oos.order_id) AS total_orders,
       COUNT(DISTINCT CASE WHEN TIMESTAMPDIFF(DAY,
               STR_TO_DATE(oos.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s'),
               STR_TO_DATE(oos.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')) > 0
             THEN oos.order_id END) AS late_orders,
       ROUND(COUNT(DISTINCT CASE WHEN TIMESTAMPDIFF(DAY,
               STR_TO_DATE(oos.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s'),
               STR_TO_DATE(oos.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')) > 0
             THEN oos.order_id END)
             / COUNT(DISTINCT oos.order_id) * 100, 2) AS late_rate_pct
FROM olist_orders_staging AS oos
JOIN olist_order_items_staging AS oois
  ON oois.order_id = oos.order_id
WHERE oos.order_status = 'delivered'
  AND oos.order_delivered_customer_date != ''
GROUP BY oois.seller_id
HAVING COUNT(DISTINCT oos.order_id) >= 20
ORDER BY late_rate_pct DESC
LIMIT 10;
/* Trying to determine if there's a correlation between late delivery and the average review score*/

-- DOES LATE DELIVERY CORRELATE WITH LOW REVIEW SCORE AMONGST SELLERS?--
WITH seller_late AS (
    SELECT oois.seller_id,
           COUNT(DISTINCT oos.order_id) AS total_orders,
           ROUND(COUNT(DISTINCT CASE WHEN TIMESTAMPDIFF(DAY,
                   STR_TO_DATE(oos.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s'),
                   STR_TO_DATE(oos.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')) > 0
                 THEN oos.order_id END)
                 / COUNT(DISTINCT oos.order_id) * 100, 2) AS late_rate_pct
    FROM olist_orders_staging AS oos
    JOIN olist_order_items_staging AS oois
      ON oois.order_id = oos.order_id
    WHERE oos.order_status = 'delivered'
      AND oos.order_delivered_customer_date != ''
    GROUP BY oois.seller_id
    HAVING COUNT(DISTINCT oos.order_id) >= 20
),
seller_review AS (
    SELECT oois.seller_id,
           ROUND(AVG(oors.review_score), 2) AS avg_review_score
    FROM olist_orders_staging AS oos
    JOIN olist_order_items_staging AS oois
      ON oois.order_id = oos.order_id
    JOIN olist_order_reviews_staging AS oors
      ON oors.order_id = oos.order_id
    WHERE oos.order_status = 'delivered'
    GROUP BY oois.seller_id
)
SELECT sl.seller_id,
       sl.total_orders,
       sl.late_rate_pct,
       sr.avg_review_score
FROM seller_late AS sl
JOIN seller_review AS sr
  ON sr.seller_id = sl.seller_id
ORDER BY sl.late_rate_pct DESC
LIMIT 10;
/* All 10 sellers with the highest late rates are late on 25% to 33% of orders, about 4 to 5 times the platform average of 6.77%. Their 
review scores range from 3.04 to 3.80 (average about 3.4), well below the platform average of 4.2.
This supports the link between late delivery and low reviews at seller level. BUT, The highest late rate does not have the lowest score, 
so lateness is not the only factor. The sellers with the most orders and lowest scores (73 orders at 3.07 stars, 48 orders at 3.04 stars) 
should be contacted first about delivery. */

