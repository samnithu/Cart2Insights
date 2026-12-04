USE cart2insights;
SET @start_date = (SELECT DATE(MIN(order_purchase_timestamp)) FROM orders);
SET @end_date = (SELECT DATE(MAX(order_purchase_timestamp)) + INTERVAL 1 DAY FROM orders);
SET @state = 'All';

-- overview
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT
    (SELECT COUNT(*) FROM filtered_orders) AS total_orders,
    (SELECT COUNT(DISTINCT customer_unique_id) FROM filtered_orders) AS total_customers,
    (SELECT COUNT(DISTINCT i.seller_id) FROM order_items i
        JOIN delivered d ON d.order_id = i.order_id) AS total_sellers,
    (SELECT COALESCE(SUM(total_order_value), 0) FROM delivered) AS total_revenue,
    (SELECT AVG(total_order_value) FROM delivered) AS average_order_value,
    (SELECT AVG(avg_score) FROM order_ratings) AS average_review_score;

-- monthly_sales
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,
       SUM(total_order_value) AS revenue
FROM delivered
GROUP BY DATE_FORMAT(order_purchase_timestamp, '%Y-%m')
ORDER BY order_month;

-- category_sales
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT COALESCE(t.product_category_name_english, 'Unknown') AS category,
       SUM(i.price + i.freight_value) AS revenue,
       COUNT(*) AS items_sold, COUNT(DISTINCT i.order_id) AS orders
FROM delivered d
JOIN order_items i ON d.order_id = i.order_id
JOIN products p ON i.product_id = p.product_id
LEFT JOIN category_translation t ON p.product_category_name = t.product_category_name
GROUP BY COALESCE(t.product_category_name_english, 'Unknown')
ORDER BY revenue DESC;

-- top_products
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT i.product_id, COUNT(*) AS items_sold,
       SUM(i.price + i.freight_value) AS revenue
FROM delivered d JOIN order_items i ON d.order_id = i.order_id
GROUP BY i.product_id
ORDER BY items_sold DESC, i.product_id
LIMIT 10;

-- location_sales
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT customer_state AS state, SUM(total_order_value) AS revenue
FROM delivered GROUP BY customer_state ORDER BY revenue DESC;

-- customer_distribution
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT customer_state AS state, COUNT(DISTINCT customer_unique_id) AS customers
FROM filtered_orders GROUP BY customer_state ORDER BY customers DESC;

-- customer_spending
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
), spending AS (
    SELECT customer_unique_id, COUNT(*) AS order_count,
           SUM(total_order_value) AS total_spending,
           AVG(total_order_value) AS average_order_value
    FROM delivered GROUP BY customer_unique_id
)
SELECT customer_unique_id, order_count, total_spending, average_order_value,
       CASE WHEN order_count > 1 THEN 1 ELSE 0 END AS repeat_customer_indicator
FROM spending ORDER BY total_spending DESC, customer_unique_id;

-- seller_performance
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
), seller_totals AS (
    SELECT i.seller_id, SUM(i.price) AS seller_revenue,
           COUNT(DISTINCT i.order_id) AS seller_order_count
    FROM delivered d JOIN order_items i ON d.order_id = i.order_id
    GROUP BY i.seller_id
)
SELECT DENSE_RANK() OVER (ORDER BY seller_revenue DESC) AS revenue_rank,
       seller_id, seller_revenue, seller_order_count
FROM seller_totals ORDER BY revenue_rank, seller_id;

-- seller_ratings
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
), seller_orders AS (
    SELECT DISTINCT i.seller_id, i.order_id
    FROM delivered d JOIN order_items i ON d.order_id = i.order_id
)
SELECT s.seller_id, COUNT(*) AS reviewed_orders, AVG(r.avg_score) AS average_rating
FROM seller_orders s JOIN order_ratings r ON s.order_id = r.order_id
GROUP BY s.seller_id HAVING COUNT(*) >= 10
ORDER BY average_rating DESC, reviewed_orders DESC, s.seller_id;

-- delivery_overview
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT COUNT(*) AS delivered_orders, COUNT(delivery_days) AS known_delivery_days,
       AVG(delivery_days) AS average_delivery_days,
       AVG(delivery_delay) AS average_delivery_delay,
       100.0 * SUM(CASE WHEN delivery_delay <= 0 THEN 1 ELSE 0 END)
           / NULLIF(COUNT(delivery_delay), 0) AS on_time_percent
FROM delivered;

-- delivery_status
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT CASE WHEN delivery_delay > 0 THEN 'Delayed' ELSE 'On Time' END AS delivery_status,
       COUNT(*) AS orders
FROM delivered WHERE delivery_delay IS NOT NULL
GROUP BY CASE WHEN delivery_delay > 0 THEN 'Delayed' ELSE 'On Time' END
ORDER BY delivery_status;

-- delivery_location
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT customer_state AS state, COUNT(*) AS known_deliveries,
       AVG(delivery_days) AS average_delivery_days,
       100.0 * SUM(CASE WHEN delivery_delay > 0 THEN 1 ELSE 0 END)
           / NULLIF(COUNT(delivery_delay), 0) AS delay_percent
FROM delivered WHERE delivery_days IS NOT NULL AND delivery_delay IS NOT NULL
GROUP BY customer_state ORDER BY average_delivery_days DESC;

-- delivery_reviews
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT CASE WHEN d.delivery_delay > 0 THEN 'Delayed' ELSE 'On Time' END AS delivery_status,
       COUNT(*) AS reviewed_orders, AVG(r.avg_score) AS average_rating
FROM delivered d JOIN order_ratings r ON d.order_id = r.order_id
WHERE d.delivery_delay IS NOT NULL
GROUP BY CASE WHEN d.delivery_delay > 0 THEN 'Delayed' ELSE 'On Time' END
ORDER BY delivery_status;

-- delay_rating_trend
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT d.delivery_delay, COUNT(*) AS reviewed_orders, AVG(r.avg_score) AS average_rating
FROM delivered d JOIN order_ratings r ON d.order_id = r.order_id
WHERE d.delivery_delay IS NOT NULL
GROUP BY d.delivery_delay HAVING COUNT(*) >= 10
ORDER BY d.delivery_delay;

-- review_distribution
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT r.review_score, COUNT(*) AS reviews
FROM order_reviews r JOIN delivered d ON d.order_id = r.order_id
GROUP BY r.review_score ORDER BY r.review_score;

-- category_reviews
WITH filtered_orders AS (
    SELECT o.*, c.customer_unique_id, c.customer_state
    FROM order_features o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < @end_date
      AND (@state = 'All' OR c.customer_state = @state)
), delivered AS (
    SELECT * FROM filtered_orders WHERE order_status = 'delivered'
), order_ratings AS (
    SELECT r.order_id, AVG(r.review_score) AS avg_score
    FROM order_reviews r
    JOIN delivered d ON d.order_id = r.order_id
    GROUP BY r.order_id
), order_categories AS (
    SELECT DISTINCT i.order_id,
        COALESCE(t.product_category_name_english, 'Unknown') AS category
    FROM delivered d JOIN order_items i ON d.order_id = i.order_id
    JOIN products p ON i.product_id = p.product_id
    LEFT JOIN category_translation t ON p.product_category_name = t.product_category_name
)
SELECT oc.category, COUNT(*) AS reviewed_orders, AVG(r.avg_score) AS average_rating
FROM order_categories oc JOIN order_ratings r ON oc.order_id = r.order_id
GROUP BY oc.category ORDER BY reviewed_orders DESC, oc.category;

