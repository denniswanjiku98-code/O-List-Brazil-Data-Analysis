CREATE DATABASE olist_Ecommerce;
USE olist_Ecommerce;
SELECT DB_NAME() AS Database_Name,
	SUSER_SNAME() AS Login_Name;

## Checking Top 10 Rows
USE olist_Ecommerce
SELECT TOP 10*
FROM dbo.orders_full;

## Check the Imported Tables
SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE';

## Validating the imported datasets
SELECT 'orders_full' AS Table_Name, COUNT(*) AS Total_Rows
FROM dbo.orders_full
UNION ALL

SELECT 'products', COUNT(*) FROM dbo.products
UNION ALL

SELECT 'sellers', COUNT(*) FROM dbo.sellers
UNION ALL

SELECT 'geolocation', COUNT(*) FROM dbo.geolocation
UNION ALL

SELECT 'order_items', COUNT(*) FROM dbo.order_items
UNION ALL

SELECT 'payments', COUNT(*) FROM dbo.payments
UNION ALL

SELECT 'reviews', COUNT(*) FROM dbo.reviews;

## Duplicate Records
SELECT
	COUNT(*) AS Total_Rows,
	COUNT(DISTINCT order_id) AS Unique_Orders
FROM dbo.orders_full;

## Total Merchandise Sales
SELECT 
	CAST(SUM(merchandise_sales) AS DECIMAL(18,2))
	AS Total_Sales
FROM dbo.orders_full
where order_status = 'delivered';

## Total Orders
SELECT
	COUNT(DISTINCT order_id) AS Total_Orders
FROM dbo.orders_full;

## Delivered Orders
SELECT
	COUNT(DISTINCT order_id) AS Delivered_Orders
FROM dbo.orders_full
WHERE order_status = 'delivered';

## Total Items Sold
SELECT
	SUM(items_count) AS Total_Items_Sold
FROM dbo.orders_full
where order_status = 'delivered';

## Average Order Value
SELECT
CAST(
	SUM(merchandise_sales) /
	NULLIF(COUNT(DISTINCT order_id), 0)
	AS DECIMAL(18,2)
	) AS Average_Order_Value
FROM dbo.orders_full
WHERE order_status = 'delivered';

## Total Unique Customers
SELECT 
	COUNT(DISTINCT customer_unique_id)
		AS Unique_Customers
	FROM dbo.orders_full;

2. Sales and Order Trends
### Yearly Sales and Order Trends
SELECT
	YEAR(order_purchase_timestamp) AS Sales_Year,
	COUNT(DISTINCT order_id) AS Total_Orders,
	CAST(SUM(merchandise_sales) AS DECIMAL(18,2))
		AS Total_Sales
FROM dbo.orders_full
WHERE order_status = 'delivered'
GROUP BY YEAR(order_purchase_timestamp)
ORDER BY Sales_Year;

### Montly Sales and Order Trends
SELECT
	YEAR(order_purchase_timestamp) AS Sales_Year,
	MONTH(order_purchase_timestamp) AS Month_Number,
	DATENAME(MONTH, order_purchase_timestamp) AS Sales_Month,
	COUNT(DISTINCT order_id) AS Total_Orders,
	CAST(SUM(merchandise_sales) AS DECIMAL(18,2))
		AS Total_Sales
FROM dbo.orders_full
WHERE order_status = 'delivered'
GROUP BY 
	YEAR(order_purchase_timestamp),
	MONTH(order_purchase_timestamp),
	DATENAME(MONTH, order_purchase_timestamp)
ORDER BY Sales_Year, Month_Number;

## Daily Sales and Order Trends
SET DATEFIRST 1;
SELECT
	DATENAME(WEEKDAY, order_purchase_timestamp) AS Order_Day,
	COUNT(DISTINCT order_id) AS Total_Orders,
	CAST(SUM(merchandise_sales) AS DECIMAL(18,2))
		AS Total_Sales
FROM dbo.orders_full
WHERE order_status = 'delivered'
GROUP BY
	DATENAME(WEEKDAY, order_purchase_timestamp),
	DATEPART(WEEKDAY, order_purchase_timestamp)
ORDER BY
	DATEPART(WEEKDAY, order_purchase_timestamp);

## Hourly Order Trends
SELECT
	DATEPART(HOUR, order_purchase_timestamp) AS Order_Hour,
	COUNT(DISTINCT order_id) AS Total_Orders
FROM dbo.orders_full
GROUP BY DATEPART(HOUR, order_purchase_timestamp)
ORDER BY Order_Hour;

2. Customer Behaviour and Retention
WITH Customer_Orders AS(
	SELECT
        customer_unique_id,
        COUNT(DISTINCT order_id) AS Order_Count
    FROM dbo.orders_full
    WHERE order_status = 'delivered'
        AND customer_unique_id IS NOT NULL
    GROUP BY customer_unique_id
)
SELECT
    CASE
        WHEN Order_Count = 1 THEN 'One-Time Customer'
        ELSE 'Repeat Customer'
    END AS Customer_Type,
    COUNT(*) AS Total_Customers
FROM Customer_Orders
GROUP BY
    CASE
        WHEN Order_Count = 1 THEN 'One-Time Customer'
        ELSE 'Repeat Customer'
    END;

##	Repeat Customer Rate
WITH Customer_Orders AS (
	SELECT
		customer_unique_id,
		COUNT(DISTINCT order_id) AS Order_Count
	FROM dbo.orders_full
	WHERE order_status = 'delivered'
		AND customer_unique_id IS NOT NULL
	GROUP BY customer_unique_id)

SELECT 
	CAST(
		100.0 * SUM(CASE WHEN Order_Count > 1 THEN 1 ELSE 0 END)
		/NULLIF(COUNT(*), 0)
		AS DECIMAL(10,2)
		) AS Repeat_Customer_Rate
FROM Customer_Orders;
## Customer Purchase Frequency
WITH Customer_Orders AS (
	SELECT
		customer_unique_id,
		COUNT(DISTINCT order_id) AS Order_Count
	FROM dbo.orders_full
	WHERE order_status = 'delivered'
		AND customer_unique_id IS NOT NULL
	GROUP BY customer_unique_id)

SELECT 
	Order_Count,
	COUNT(*) AS Total_Customers
FROM Customer_Orders
GROUP BY Order_Count
ORDER BY Order_Count;

## Customer Spending by Customer Type
WITH Customer_Spending AS (
SELECT
	customer_unique_id,
	COUNT(DISTINCT order_id) AS Order_Count,
	SUM(merchandise_sales) AS Total_Spending
FROM dbo.orders_full
WHERE order_status = 'delivered'
	AND customer_unique_id IS NOT NULL
GROUP BY customer_unique_id
)
SELECT
	CASE
	WHEN Order_Count = 1 THEN 'One Time Customer'
	ELSE 'Repeat Customer'
END AS Customer_Type,
COUNT(*) AS Total_Customers,
CAST(SUM(Total_Spending) AS DECIMAL(18,2))
	AS Total_Spending,
CAST(AVG(Total_Spending) AS DECIMAL(18,2))
	AS Average_Customer_Spending
FROM Customer_Spending
GROUP BY
	CASE
	WHEN Order_Count = 1 THEN 'One Time Customer'
	ELSE 'Repeat Customer'
END;

3. Geographic Demand Analysis
SELECT
	customer_state,
	COUNT(DISTINCT order_id) AS Total_Orders,
	COUNT(DISTINCT customer_unique_id) AS Total_Customers,
	CAST(SUM(merchandise_sales) AS DECIMAL(18,2))
		AS Total_Sales
FROM dbo.orders_full
WHERE order_status = 'Delivered'
GROUP BY customer_state
ORDER BY Total_Sales DESC;

### Top 10 Cities by Merchandise Sale
SELECT TOP 10
	customer_city,
	customer_state,
	COUNT(DISTINCT order_id) AS Total_Orders,
	COUNT(DISTINCT customer_unique_id) AS Total_Customers,
	CAST(SUM(merchandise_sales) AS DECIMAL(18,2))
		AS Total_Sales
FROM dbo.orders_full
WHERE order_status = 'delivered'
GROUP BY customer_city, customer_state
ORDER BY Total_Sales DESC;

## Average Freight Charges by State
SELECT
	customer_state,
	COUNT(DISTINCT order_id) AS Total_Orders,
	CAST(SUM(freight_value) AS DECIMAL(18,2))
		AS Total_Freight,
	CAST(AVG(freight_value) AS DECIMAL(18,2))
		AS Average_Freight
FROM dbo.orders_full
WHERE order_status = 'delivered'
GROUP BY customer_state
ORDER BY Average_Freight DESC;

## Average Delivery Duration by State
SELECT
	customer_state,
	COUNT(DISTINCT order_id) AS Total_Orders,
	CAST(AVG(delivery_days) AS DECIMAL(10,2))
		AS Average_Delivery_Days
FROM dbo.orders_full
WHERE order_status = 'delivered'
	AND delivery_days IS NOT NULL
	AND delivery_days >= 0
GROUP BY customer_state
ORDER BY Average_Delivery_Days

## Late Delivery Rate
SELECT
	customer_state,
	COUNT(DISTINCT order_id) AS Eligible_Orders,
	SUM(CASE WHEN is_late = 1 THEN 1 ELSE 0 END)
		AS Late_Orders,
	CAST(AVG(is_late) * 100 AS DECIMAL(10,2))
		AS Late_Delivery_Rate
FROM dbo.orders_full
WHERE order_status = 'delivered'
	AND is_late IS NOT NULL
	AND order_estimated_delivery_date IS NOT NULL
GROUP BY customer_state
ORDER BY Late_Delivery_Rate DESC;

4. Product Category Performance
### Merchandise Sales and Volume by Product Category
SELECT
	COALESCE(p.product_category_name_english, 'Unknown')
	AS Product_Category,
COUNT(*) AS Items_Sold,
COUNT(DISTINCT oi.order_id) AS Total_Sales
FROM dbo.order_items oi
LEFT JOIN dbo.products p
	ON oi.product_id = p.product_id
INNER JOIN dbo.orders_full o
ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY
COALESCE(p.product_category_name_english, 'Unknown')
ORDER BY Total_Sales DESC;

## Percentage Contribution by Product Category
;WITH Category_Sales AS (
SELECT
	COALESCE(p.product_category_name_english, 'Unknown')
		AS Product_Category,
	SUM(oi.price) AS Total_Sales
	FROM dbo.order_items oi
	LEFT JOIN dbo.products p
		ON oi.product_id = p.product_id
	INNER JOIN dbo.orders_full o
		ON oi.order_id = o.order_id
	WHERE o.order_status = 'delivered'
	GROUP BY
		COALESCE(p.product_category_name_english, 'Unknown'))
SELECT
	Product_Category,
	CAST(Total_Sales AS DECIMAL(18,2)) AS Total_Sales,
	CAST(
		100.0 * Total_Sales /
		NULLIF(SUM(Total_Sales) OVER(), 0)
		AS DECIMAL(10,2)
		) AS Percentage_Contribution
FROM Category_Sales
ORDER BY Total_Sales DESC;

### Top 10 Best Selling Products
SELECT TOP 10
    oi.product_id,
    COALESCE(p.product_category_name_english, 'Unknown')
        AS Product_Category,
    COUNT(*) AS Items_Sold,
    CAST(SUM(oi.price) AS DECIMAL(18,2)) AS Total_Sales
FROM dbo.order_items oi
LEFT JOIN dbo.products p
    ON oi.product_id = p.product_id
INNER JOIN dbo.orders_full o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY
    oi.product_id,
    COALESCE(p.product_category_name_english, 'Unknown')
ORDER BY Total_Sales DESC;

## Monthly Sales Trends by Product Category
SELECT
	YEAR(o.order_purchase_timestamp) AS Sales_Year,
	MONTH(o.order_purchase_timestamp) AS Sales_Month,
	COALESCE(p.product_category_name_english, 'Unknown')
		AS Product_Category,
	COUNT(*) AS Items_Sold,
	CAST(SUM(oi.price) AS DECIMAL(18,2)) AS Total_Sales
FROM dbo.order_items oi
LEFT JOIN dbo.products p
	ON oi.product_id = p.product_id
INNER JOIN dbo.orders_full o
	ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY 
	YEAR(o.order_purchase_timestamp),
	MONTH(o.order_purchase_timestamp),
	COALESCE(p.product_category_name_english, 'Unknown')
ORDER BY Sales_Year, Sales_Month, Total_Sales DESC;

## Customer Ratings and Late Deliveries by Product Category
;WITH Category_Orders AS (
	SELECT DISTINCT
		COALESCE(p.product_category_name_english, 'Unknown')
			AS Product_Category,
		o.order_id,
		o.review_score,
	CASE
		WHEN o.order_estimated_delivery_date IS NOT NULL
		THEN o.is_late
	END AS is_late
FROM dbo.order_items oi
LEFT JOIN dbo.products p
	ON oi.product_id = p.product_id
INNER JOIN dbo.orders_full o
	ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
)
SELECT 
	Product_Category,
	COUNT(*) AS Total_Orders,
	COUNT(review_score) AS Reviewed_Orders,
	CAST(AVG(review_score) AS DECIMAL(10,2))
		AS Average_Review_Score,
	COUNT(is_late) AS Eligible_Deliveries,
	CAST(AVG(is_late) * 100 AS DECIMAL(10,2))
		AS Late_Delivery_Rate
FROM Category_Orders
GROUP BY Product_Category
ORDER BY Average_Review_Score ASC;

5. Seller Performance Analysis
## Top 10 Sellers by Merchandise Sales
SELECT TOP 10
	oi.seller_id,
	COUNT(DISTINCT oi.order_id) AS Total_Orders,
	COUNT(*) AS Items_Sold,
	CAST(SUM(oi.price) AS DECIMAL(18,2)) AS Total_Sales
FROM dbo.order_items oi
INNER JOIN dbo.orders_full o
	ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY oi.seller_id
ORDER BY Total_Sales DESC;

## Seller Performance By Geogrpahical Location
SELECT
	s.seller_state,
	COUNT(DISTINCT oi.seller_id) AS Total_Sellers,
	COUNT(DISTINCT oi.order_id) AS Total_Orders,
	COUNT(*) AS Items_Sold,
	CAST(SUM(oi.price) AS DECIMAL(18,2)) AS Total_Sales
FROM dbo.order_items oi
INNER JOIN dbo.sellers s
	ON oi.seller_id = s.seller_id
INNER JOIN dbo.orders_full o
	ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY s.seller_state
ORDER BY Total_Sales DESC;

## Seller Delivery Performance
;WITH Seller_Orders AS (
	SELECT DISTINCT
		oi.seller_id,
		oi.order_id,
		o.is_late
	FROM dbo.order_items oi
	INNER JOIN dbo.orders_full o
		ON oi.order_id = o.order_id
	WHERE o.order_status = 'delivered'
		AND o.is_late IS NOT NULL
		AND o.order_estimated_delivery_date IS NOT NULL)
SELECT
	seller_id,
	COUNT(*) AS Total_Orders,
	SUM(CASE WHEN is_late = 1 THEN 1 ELSE 0 END)
		AS Late_Orders,
	CAST(AVG(is_late) * 100 AS DECIMAL(10,2))
		AS Late_Delivery_Rate
	FROM Seller_Orders
	GROUP BY seller_id
	HAVING COUNT(*) >= 20
	ORDER BY Late_Delivery_Rate DESC;

## Seller Performance Based on Customer Ratings
;WITH Seller_Reviews AS (
	SELECT DISTINCT
		oi.seller_id,
		oi.order_id,
		o.review_score
	FROM dbo.order_items oi
	INNER JOIN dbo.orders_full o
		ON oi.order_id = o.order_id
	WHERE o.order_status = 'delivered'
		AND o.review_score IS NOT NULL)
	SELECT
		seller_id,
		COUNT(*) AS Reviewed_Orders,
		CAST(AVG(review_score) AS DECIMAL(10,2))
			AS Average_Review_Score
	FROM Seller_Reviews
	GROUP BY seller_id
	HAVING COUNT(*) >= 20
	ORDER BY Average_Review_Score ASC;

## Seller Performance by Product Category
SELECT
	oi.seller_id,
	COALESCE(p.product_category_name_english, 'Unknown')
		AS Product_Category,
	COUNT(*) AS Items_Sold,
	COUNT(DISTINCT oi.order_id) AS Total_Orders,
	CAST(SUM(oi.price) AS DECIMAL(18,2)) AS Total_Sales
FROM dbo.order_items oi
LEFT JOIN dbo.products p
	ON oi.product_id = p.product_id
INNER JOIN dbo.orders_full o
	ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY
	oi.seller_id,
	COALESCE(p.product_category_name_english, 'Unknown')
ORDER BY Total_Sales DESC;

6. Payment Preference Analysis
## Most Frequently Used Payment Methods
SELECT
	p.payment_type,
	COUNT(DISTINCT p.order_id) AS Total_Orders,
	CAST(SUM(p.payment_value) AS DECIMAL(18,2))
		AS Total_Payment_Value
FROM dbo.payments p
INNER JOIN dbo.orders_full o
	ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.payment_type
ORDER BY Total_Orders DESC;

## Percentage Contribution By Payment Method
SELECT
    p.payment_type AS Payment_Method,

    CAST(SUM(p.payment_value) AS DECIMAL(18,2))
        AS Total_Payment_Value,

    CAST(
        100.0 * SUM(p.payment_value) /
        NULLIF(SUM(SUM(p.payment_value)) OVER(), 0)
        AS DECIMAL(10,2)
    ) AS Percentage_Contribution

FROM dbo.payments p
INNER JOIN dbo.orders_full o
    ON p.order_id = o.order_id

WHERE o.order_status = 'delivered'

GROUP BY p.payment_type
ORDER BY Total_Payment_Value DESC;

## Installment Purchasing Behaviour
;WITH Order_Installments AS (
SELECT
	p.order_id,
	MAX(p.payment_installments) AS Installments
	FROM dbo.payments p
INNER JOIN dbo.orders_full o
	ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.order_id)
SELECT
	CASE
		WHEN Installments = 1 THEN 'Single Payment'
		WHEN Installments > 1 THEN 'Multiple Installments'
		ELSE 'Zero or Missing'
	END AS Payment_Plan,
	COUNT(*) AS Total_Orders
FROM Order_Installments
GROUP BY 
	CASE
		WHEN Installments = 1 THEN 'Single Payment'
		WHEN Installments > 1 THEN 'Multiple Installments'
		ELSE 'Zero or Missing'
	END;

## Payment Preferences By State
SELECT 
	o.customer_state,
	p.payment_type,
	COUNT(DISTINCT p.order_id) AS Total_Orders,
	CAST(SUM(p.payment_value) AS DECIMAL(18,2))
		AS Total_Payment_Value
FROM dbo.payments p
INNER JOIN dbo.orders_full o
	ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY
	o.customer_state,
	p.payment_type
ORDER BY o.customer_state, Total_Orders DESC;

## Installment Usage By Order Value
;WITH Order_Installments AS (
    SELECT
        order_id,
        MAX(payment_installments) AS Installments
    FROM dbo.payments
    GROUP BY order_id
)

SELECT
    CASE
        WHEN o.merchandise_sales < 100 THEN 'Below R$100'
        WHEN o.merchandise_sales < 250 THEN 'R$100 - R$249.99'
        WHEN o.merchandise_sales < 500 THEN 'R$250 - R$499.99'
        ELSE 'R$500 and Above'
    END AS Order_Value_Group,
    COUNT(*) AS Total_Orders,
    SUM(CASE WHEN i.Installments > 1 THEN 1 ELSE 0 END)
        AS Installment_Orders,
    CAST(
        100.0 * SUM(CASE WHEN i.Installments > 1 THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Installment_Usage_Rate
FROM dbo.orders_full o
INNER JOIN Order_Installments i
    ON o.order_id = i.order_id
WHERE o.order_status = 'delivered'
    AND o.merchandise_sales IS NOT NULL
    AND i.Installments >= 1
GROUP BY
    CASE
        WHEN o.merchandise_sales < 100 THEN 'Below R$100'
        WHEN o.merchandise_sales < 250 THEN 'R$100 - R$249.99'
        WHEN o.merchandise_sales < 500 THEN 'R$250 - R$499.99'
        ELSE 'R$500 and Above'
    END
ORDER BY MIN(o.merchandise_sales);


7. Delivery Efficiency and Order Fulfilment
## Average Delivery Duration
SELECT
	CAST(
	AVG(
	DATEDIFF(MINUTE,
		order_purchase_timestamp,
		order_delivered_customer_date) / 1440.0
		) AS DECIMAL(10,2)
		) AS Average_Delivery_Days
	FROM dbo.orders_full
	WHERE order_status = 'delivered'
		AND order_delivered_customer_date
			>= order_purchase_timestamp;

## On-Time and Late Delivery Rates
SELECT
	COUNT(*) AS Eligible_Orders,
	SUM(CASE WHEN is_late = 0 THEN 1 ELSE 0 END)
		AS On_Time_Orders,
	SUM(CASE WHEN is_late = 1 THEN 1 ELSE 0 END)
		AS Late_Orders,
	CAST(
		100.0 * SUM(CASE WHEN is_late = 0 THEN 1 ELSE 0 END)
		/NULLIF(COUNT(*), 0)
		AS DECIMAL(10,2)
		) AS On_Time_Delivery_Rate,
	CAST(
		AVG(is_late) * 100
		AS DECIMAL(10,2)
		) AS Late_Delivery_Rate
	FROM dbo.orders_full
	WHERE order_status = 'delivered'
		AND is_late IS NOT NULL
		AND order_estimated_delivery_date IS NOT NULL;

## Order Status Distribution
SELECT 
	order_status,
	COUNT(*) AS Total_Orders,
	CAST(
		100.0 * COUNT(*)
		/NULLIF(SUM(COUNT(*)) OVER(), 0)
		AS DECIMAL(10,2)
		) AS Percentage_of_Orders
FROM dbo.orders_full
GROUP BY order_status
ORDER BY Total_Orders DESC;

## Cancellation and Unavailable Order Rates
SELECT
    COUNT(*) AS Total_Orders,
    SUM(CASE WHEN order_status = 'canceled'
        THEN 1 ELSE 0 END) AS Cancelled_Orders,

    CAST(
        100.0 * SUM(CASE WHEN order_status = 'canceled'
            THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Cancellation_Rate,

    SUM(CASE WHEN order_status = 'unavailable'
        THEN 1 ELSE 0 END) AS Unavailable_Orders,

    CAST(
        100.0 * SUM(CASE WHEN order_status = 'unavailable'
            THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Unavailable_Order_Rate
FROM dbo.orders_full;

## Average Delivery Delay by Rates
SELECT
    customer_state,
    COUNT(DISTINCT order_id) AS Late_Orders,
    CAST(
        AVG(
            CAST(
                DATEDIFF(
                    DAY,
                    order_estimated_delivery_date,
                    order_delivered_customer_date
                ) AS DECIMAL(10,2)
            )
        ) AS DECIMAL(10,2)
    ) AS Average_Days_Late
FROM dbo.orders_full
WHERE order_status = 'delivered'
    AND is_late = 1
    AND order_estimated_delivery_date IS NOT NULL
GROUP BY customer_state
ORDER BY Average_Days_Late DESC;

## Freight Charges By Product Weight
;WITH Weight_Groups AS (
    SELECT
        CASE
            WHEN p.product_weight_g < 500 THEN 'Below 0.5 kg'
            WHEN p.product_weight_g < 1000 THEN '0.5 - 1 kg'
            WHEN p.product_weight_g < 5000 THEN '1 - 5 kg'
            WHEN p.product_weight_g < 10000 THEN '5 - 10 kg'
            ELSE '10 kg and Above'
        END AS Weight_Category,
        p.product_weight_g,
        oi.freight_value
    FROM dbo.order_items oi
    INNER JOIN dbo.products p
        ON oi.product_id = p.product_id
    INNER JOIN dbo.orders_full o
        ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
        AND p.product_weight_g > 0
)

SELECT
    Weight_Category,
    COUNT(*) AS Total_Items,
    CAST(AVG(freight_value) AS DECIMAL(10,2))
        AS Average_Freight
FROM Weight_Groups
GROUP BY Weight_Category
ORDER BY MIN(product_weight_g);

## Average Customer Review Score
SELECT
COUNT(review_score) AS Reviewed_Orders,
CAST(AVG(review_score) AS DECIMAL(10,2))
	AS Average_Review_Score
FROM dbo.orders_full
WHERE order_status = 'delivered'
	AND review_score IS NOT NULL;

## Distribution of Customer Rating
SELECT 
	r.review_score,
	COUNT(*) AS Total_Reviews,
	CAST(
	100.0 * COUNT(*)/
	NULLIF(SUM(COUNT(*)) OVER(), 0)
	AS DECIMAL(10,2)
	) AS Percentage_of_Reviews
FROM dbo.reviews r
INNER JOIN dbo.orders_full o
	ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
	AND r.review_score BETWEEN 1 AND 5
GROUP BY r.review_score
ORDER BY r.review_score;

## Customer Satisfaction Analysis
SELECT
	CASE
	WHEN r.review_score >= 4 THEN 'Satisfied'
	WHEN r.review_score = 3 THEN 'Neutral'
	ELSE 'Dissatisfied'
END AS Satisfaction_Level,
COUNT(*) AS Total_Reviews,
CAST(
	100.0 * COUNT(*)/
	NULLIF(SUM(COUNT(*)) OVER(), 0)
	AS DECIMAL(10,2)
	) AS Percentage_of_Reviews
FROM dbo.reviews r
INNER JOIN dbo.orders_full o
	ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
	AND r.review_score BETWEEN 1 AND 5
GROUP BY
	CASE
		WHEN r.review_score >= 4 THEN 'Satisfied'
		WHEN r.review_score = 3 THEN 'Neutral'
		ELSE 'Dissatisfied' 
	END
ORDER BY Total_Reviews DESC;

## Relationship Between Late Deliveries and Customer Satisfaction
SELECT
	CASE
		WHEN is_late = 1 THEN 'Late Delivery'
		WHEN is_late = 0 THEN 'On Time Delivery'
	END AS Delivery_Status,
	COUNT(*) AS Reviewed_Orders, 
	CAST(AVG(review_score) AS DECIMAL(10,2))
		AS Average_Review_Score
FROM dbo.orders_full
WHERE order_status = 'delivered'
	AND review_score IS NOT NULL
	AND is_late IS NOT NULL
	AND order_estimated_delivery_date IS NOT NULL
GROUP BY is_late
ORDER BY Average_Review_Score DESC;

## Customer Review Coverage
SELECT
	COUNT(*) AS Delivered_Orders,
	COUNT(review_score) AS Reviewed_Orders,
	COUNT(*) - COUNT(review_score) AS Unreviewed_Orders,
	CAST(
		100.0 * COUNT(review_score) /
		NULLIF(COUNT(*), 0)
		AS DECIMAL(10,2)
	) AS Review_Coverage_Rate
FROM dbo.orders_full
WHERE order_status = 'delivered';