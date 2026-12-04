USE cart2insights;

CREATE OR REPLACE VIEW order_features AS

SELECT
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp,

    i.total_order_value,

    CASE
        WHEN o.order_status = 'delivered'
        THEN DATEDIFF(
            o.order_delivered_customer_date,
            o.order_purchase_timestamp
        )
    END AS delivery_days,

    CASE
        WHEN o.order_status = 'delivered'
        THEN DATEDIFF(
            o.order_delivered_customer_date,
            o.order_estimated_delivery_date
        )
    END AS delivery_delay

FROM orders o

LEFT JOIN (
    SELECT
        order_id,
        SUM(price + freight_value) AS total_order_value
    FROM order_items
    GROUP BY order_id
) i

ON o.order_id = i.order_id;

CREATE OR REPLACE VIEW customer_features AS

SELECT
    c.customer_unique_id,

    COUNT(DISTINCT o.order_id) AS customer_order_count,

    SUM(o.total_order_value) AS customer_total_spending,

    AVG(o.total_order_value) AS average_order_value,

    CASE
        WHEN COUNT(DISTINCT o.order_id) > 1 THEN 1
        ELSE 0
    END AS repeat_customer_indicator

FROM order_features o

JOIN customers c
    ON o.customer_id = c.customer_id

WHERE o.order_status = 'delivered'

GROUP BY c.customer_unique_id;

CREATE OR REPLACE VIEW seller_features AS

SELECT
    i.seller_id,

    SUM(i.price) AS seller_revenue,

    COUNT(DISTINCT i.order_id) AS seller_order_count

FROM order_items i

JOIN orders o
    ON i.order_id = o.order_id

WHERE o.order_status = 'delivered'

GROUP BY i.seller_id;
