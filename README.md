Project: Brazil-E-Commerce Data Analysis
Microsoft Excel: Initial Data Inspection
Excel was used at the beginning of the Olist Brazilian e-commerce project to become familiar with the structure of the customer dataset before more advanced analysis. The customer data were arranged as an Excel table, making it easier to inspect column headings, browse records and filter the data by geographical fields as shown in Figure 1 below
 
Figure 1: Customer dataset in Excel
Understanding the data: The dataset contains five fields: customer_id, customer_unique_id, customer_zip_code_prefix, customer_city and customer_state. The customer_id identifies an individual customer record linked to an order, while customer_unique_id identifies the same customer across purchases. The ZIP code prefix, city and state support geographical analysis; ZIP code prefixes should remain text to preserve leading zeros.
Initial data quality: The workbook contains 99,441 customer records, with no blank values in these five fields. The customer_id field has 99,441 distinct values, while customer_unique_id has 96,096 distinct values. This distinction is important for avoiding overcounting when measuring unique or repeat customers in later stages.

Customer Geographical Analysis Using a PivotTable
A PivotTable was created with customer_state in Rows and customer_id in Values, summarized by Count and sorted in descending order. This provided a simple comparison of the number of customer records across Brazil's 27 federal units.
 
Figure 2. Customer records by state, summarized using an Excel PivotTable.
Key findings: São Paulo (SP) recorded 41,746 customer records (41.98%), followed by Rio de Janeiro (RJ) with 12,852 (12.92%) and Minas Gerais (MG) with 11,635 (11.70%). Together, these three states accounted for 66.61% of all records. Roraima (RR) had the lowest count, with 46 records.
Business significance: The results highlight a strong geographical concentration of customer activity. They provide a starting point for prioritizing markets and investigating regional sales, delivery costs and service performance. The PivotTable counts records, not distinct customers or merchandise sales.
Transition to Python: Excel provided the initial data overview and geographical summary. Python was then used for broader data cleaning, transformation, dataset integration and preparation for SQL Server analysis and Power BI visualisation.
Python Spyder 
The project began by importing pandas for inspecting the datasets and numpy for handling numerical operations and missing values. Pathlib was used to ensure that it is easy to work with file and folder paths. 
The next step was to import the nine datasets with the codes for each dataset being:
	customers = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_customers_dataset.csv")
	orders = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_orders_dataset.csv")
	order_items = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_order_items_dataset.csv")
	payments = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_order_payments_dataset.csv")
	reviews = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_order_reviews_dataset.csv")
	products = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_products_dataset.csv")
	sellers = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_sellers_dataset.csv")
	geolocation = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_geolocation_dataset.csv")
	category_translation = pd.read_csv("C:\\Users\\USER\\Desktop\\product_category_name_translation.csv")
The next step was to inspect the datasets to ensure the data is loaded in Spyder:
	print(customers.head())
	print(customers.shape())
The output is as in the screenshot attached below
 
Following a successful inspection of the data, it was necessary to clean the data using the following ways:
	Turn the date columns in olist_orders_dataset.csv from text into real dates using the following code in Spyder
date_cols = ["order_purchase_timestamp", "order_approved_at", "order_delivered_carrier_date", "order_delivered_customer_date", "order_estimated_delivery_date"]
for col in date_cols:
    orders[col] = pd.to_datetime(orders[col])
	Determine how long each delivery took and determine whether there were orders that arrived late
orders["delivery_days"] = (orders["order_delivered_customer_date"] - orders["order_purchase_timestamp"]).dt.days
orders["is_late"] = np.where(orders["order_delivered_customer_date"].isna(), np.nan, (orders["order_delivered_customer_date"].dt.normalize() > orders["order_estimated_delivery_date"].dt.normalize()).astype(float))
	Remove the duplicate geolocation rows and keep one average location per zip code
geolocation = geolocation.drop_duplicates()
geolocation_clean = (geolocation.groupby("geolocation_zip_code_prefix") [["geolocation_lat", "geolocation_lng"]].mean().reset_index())
	Add English category names to products
products = products.merge(category_translation, on="product_category_name", how="left")
products["product_category_name_english"].fillna("Unknown")
	Summarise items, payments and reviews to one row per order
items_per_order = order_items.groupby("order_id").agg(
    items_count=("order_item_id", "count"),
    merchandise_sales=("price", "sum"),
    freight_value=("freight_value", "sum")).reset_index()
payments_per_order = payments.groupby("order_id")["payment_value"].sum().reset_index()
reviews_per_order = reviews.groupby("order_id")["review_score"].mean().reset_index()
	Join everything into the orders table
orders_full = orders.merge(customers, on="customer_id", how="left")
orders_full = orders_full.merge(items_per_order, on="order_id", how="left")
orders_full = orders_full.merge(payments_per_order, on="order_id", how="left")
orders_full = orders_full.merge(reviews_per_order, on="order_id", how="left")
	Conduct some quick checks 
print("Orders:", len(orders_full), "| unique order IDs:", orders_full["order_id"].nunique())
delivered = orders_full[orders_full["order_status"] == "delivered"]
print("Delivered merchandise sales (BRL):", round(delivered["merchandise_sales"].sum(), 2))
print("Average order value (BRL):", round(delivered["merchandise_sales"].mean(), 2))
print("Unique customers:", orders_full["customer_unique_id"].nunique())
print("Late share of delivered orders (%):", round(100 * delivered["is_late"].mean(), 2))
 
	Save the transformed files
output_folder = Path("C:\\Users\\USER\\Desktop\\transformed")
output_folder.mkdir(exist_ok=True)
orders_full.to_csv(output_folder / "orders_full.csv", index=False)
products.to_csv(output_folder / "products_clean.csv", index=False)
sellers.to_csv(output_folder / "sellers_clean.csv", index=False)
geolocation_clean.to_csv(output_folder / "geolocation_clean.csv", index=False)
order_items.to_csv(output_folder / "order_items_clean.csv", index=False)
payments.to_csv(output_folder / "payments_clean.csv", index=False)
reviews.to_csv(output_folder / "reviews_clean.csv", index=False)
print("Files saved to", output_folder)
	Establishing a connection between Spyder and Microsoft SQL server for further data analysis
1.	Importing the required databases
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL
2.	Specifying the server and the database
server = r"DESKTOP-JUBSN55"
database = "olist_Ecommerce"
3.	Creating the connection string
connection_string = (
    "DRIVER=(COBC Driver 18 for SQL Server);"
    f"SERVER={server};"
    f"DATABASE={database};"
    "Trusted_Connection=yes;"
    "TrustedServerCertificate=yes;"
    )
4.	Creating the connection URL
connection_url = URL.create(
    "mssql+pyodbc",
    query={"odbc_connect": connection_string})
5.	Creating the database engine
engine=create_engine(connection_url)
	Transferring the datasets from Python to SQL Server
from sqlalchemy import inspect
from sqlalchemy.types import VARCHAR
tables = {
    "orders_full": orders_full,
    "products": products,
    "sellers": sellers,
    "geolocation": geolocation_clean,
    "order_items": order_items,
    "payments": payments,
    "reviews": reviews
}
existing_tables = inspect(engine).get_table_names(schema="dbo")
id_columns = [
    "order_id",
    "customer_id",
    "customer_unique_id",
    "product_id",
    "seller_id",
    "review_id"
]
for name, df in tables.items():
    if name in existing_tables:
        print(name, "already exists")
        continue
    data_types = {
        col: VARCHAR(32)
        for col in id_columns
        if col in df.columns
    }
    df.to_sql(
        name,
        con=engine,
        schema="dbo",
        if_exists="fail",
        index=False,
        dtype=data_types,
        chunksize=1000
    )
    print(name, "successfully imported")
Please note that before transfeering datasets from Python you should ensure that the destination database exists. For our case, we start by clicking a new query and creating a database as follows:
CREATE DATABASE olist_Ecommerce;
The next step should be selecting the database by executing:
USE olist_Ecommerce;
To confirm your database and user name on Microsoft Server SQL you execute:
SELECT DB_NAME() AS Database_Name,
	SUSER_SNAME() AS Login_Name;
SQL Analysis
The project starts by checking the imported tables using the following query:
SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE';
 
The next step is confirming the number of records on each table using the following query:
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
 
The next step is to check for duplicate records
SELECT
	COUNT(*) AS Total_Rows,
	COUNT(DISTINCT order_id) AS Unique_Orders
FROM dbo.orders_full;
 
Both values should be equal because we had aggregated the datasets in Python to ensure that each order appears once. 
The next step is to solve the key business problems. 
Solutions to the Key Business Problems
1.	Total Merchandise Sales
SELECT
	COUNT(*) AS Total_Rows,
	COUNT(DISTINCT order_id) AS Unique_Orders
FROM dbo.orders_full;
 
2.	Total orders
SELECT
	COUNT(DISTINCT order_id) AS Total_Orders
FROM dbo.orders_full;
 
3.	Delivered orders
SELECT
	COUNT(DISTINCT order_id) AS Delivered_Orders
FROM dbo.orders_full
WHERE order_status = 'delivered';
 
4.	Total items sold
SELECT
	SUM(items_count) AS Total_Items_Sold
FROM dbo.orders_full
where order_status = 'delivered';
 

5.	Average order value
SELECT
	SUM(items_count) AS Total_Items_Sold
FROM dbo.orders_full
where order_status = 'delivered';
 
6.	Total unique customers
SELECT 
	COUNT(DISTINCT customer_unique_id)
		AS Unique_Customers
	FROM dbo.orders_full;
 

Sales and Order Trends
1.	Yearly sales and order trends
SELECT
	YEAR(order_purchase_timestamp) AS Sales_Year,
	COUNT(DISTINCT order_id) AS Total_Orders,
	CAST(SUM(merchandise_sales) AS DECIMAL(18,2))
		AS Total_Sales
FROM dbo.orders_full
WHERE order_status = 'delivered'
GROUP BY YEAR(order_purchase_timestamp)
ORDER BY Sales_Year;
 
2.	Monthly sales and order trends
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
 
 
3.	Daily sales and order trends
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
 

4.	Hourly order trends
SELECT
	DATEPART(HOUR, order_purchase_timestamp) AS Order_Hour,
	COUNT(DISTINCT order_id) AS Total_Orders
FROM dbo.orders_full
GROUP BY DATEPART(HOUR, order_purchase_timestamp)
ORDER BY Order_Hour;
 
 
Customer Behaviour and Retention
1.	Identify one-time and repeat customers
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
 

2.	Repeat customer rate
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
 
3.	Analyse customer purchasing frequency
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
 
4.	Compare spending by customer type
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
 
Geographical Demand Analysis
1.	Sales and Orders by State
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
  
2.	Top 10 cities by Merchandise Sale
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
 
3.	Average Freight Charges by State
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
  
4.	Average Delivery Duration by State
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
 
 

5.	Late Delivery Rate by State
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

 
 

Product Category Performances
1.	Merchandise Sales and Volume by Product Category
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
 
 
 
 
 
2.	Percentage Contribution by Product Category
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
 
 
 
 
 
3.	Top 10 Best Selling Products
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
 
4.	Monthly Sale Trends By Product Category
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
 
5.	Customer Ratings and Late Deliveries By Product Category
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
 
 
 
 
 
Seller Performance Analysis
1.	Top 10 Sellers by Merchandise Sales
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
 
2.	Seller Performance by Geographical Region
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
 
 
3.	Seller Delivery Performance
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

4.	Seller Performance Based on Customer Ratings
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

5.	Seller Performance By Product Category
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

Payment Preferences Analysis
1.	Most Frequently Used Payment Methods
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
 
2.	Percentage Contribution By Payment Method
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
  

3.	Installment Purchasing Behavior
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
 
4.	Payment Preferences By State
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


5.	Installment Usage By Order Value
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

 
Delivery Efficiency and Order Fulfillment
1.	Average Delivery Duration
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
 
2.	On-Time and Late Delivery Rates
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
 
3.	Order Status Distribution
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
  
4.	Cancellation and Unavailable Order Rates
5.	SELECT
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
 
6.	Average Delivery Delay By State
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
  
  
7.	Freight Charges By Product Weight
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
 
8.	Customer Satisfaction Analysis
1.	Average Customer Review Score
SELECT
COUNT(review_score) AS Reviewed_Orders,
CAST(AVG(review_score) AS DECIMAL(10,2))
	AS Average_Review_Score
FROM dbo.orders_full
WHERE order_status = 'delivered'
	AND review_score IS NOT NULL;
 
2.	Distribution of Customer Ratings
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
 
3.	Customer Satisfaction Analysis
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

 
4.	Relationship Between Late Deliveries and Customer Satisfaction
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
 
5.	Customer Review Coverage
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
 
Data Visualisation Using Power BI
This part required a data table to guarantee an accurate and organized time-based analysis. The process began by creating a purchase data column in the orders_full column to separate the data from the time component of the original purchase timestamp. This ensured compatibility between order dates and calendar dates when establishing relationships. Introducing the CALENDAR function was then important to generate a continuous range of dates covering the period represented in the dataset. The ADDCOLUMNS function created additional attributes such as year, month, month number, quarter, weekday and sorting columns, allowing the examination of business performance across different periods. The next step was to establish a one-to-many relationship between the date table and order tables to allow the data filters to affect multiple transactions occurring on the same date. The single cross-filter direction ensures that calendar selections filter order records without introducing unnecessary relationship complexity. Marking the calendar as a date table supports time intelligent calculations in PowerBI and sorting the month names, year-month labels and weekdays using their respective numerical calculations ensures that visualisations display information chronologically rather than alphabetically. These steps improve data modelling, support interactive filtering, facilitate the identification of seasonal purchasing patterns and enable meaningful comparisons of sales performance across different periods.  
Executive Summary
1.	Executive Sales Overview
Key findings: Merchandise sales reached R$13.22 million across 99,441 orders, of which 96,478 were delivered. Average delivered order value was R$137.04; only 3.00% of delivered customers bought again.
Recommendations: Improve customer retention through post-purchase offers and loyalty campaigns. Track sales, order value, delivery and repeat purchasing together.
 
2.	Customer and Geographic Analysis
Key findings: 97% of delivered customers purchased once. Repeat customers spent R$260.05 on average versus R$137.96 for one-time buyers. São Paulo led city sales (R$1.86M), followed by Rio de Janeiro (R$0.96M).
Recommendations: Target first-time buyers with personalized follow-up offers. Prioritize high-demand cities while reviewing freight and delivery performance in underserved states.
 
3.	Product and Seller Performance
Key findings: Across 32,216 active products and 2,970 active sellers, health and beauty (R$1.23M), watches and gifts (R$1.17M), and bed, bath and table (R$1.02M) led category sales.
Recommendations: Prioritize availability in these strong categories. Monitor seller performance, customer reviews and late deliveries to identify improvement opportunities.
 
4.	Payment and Installment Analysis
Key findings: Recorded payments totaled R$15.42M across 96,477 paid orders. Credit cards contributed 78.46% of payment value; boleto contributed 17.96%. Multiple installments were used by 49,661 orders (51.48%).
Recommendations: Maintain a reliable credit card and installment checkout experience. Retain boleto as an important alternative and assess installment fees against conversion and profitability.
 
5.	Delivery Performance and Customer Satisfaction
Key findings: Average delivery took 12.56 days, with 93.23% on time. Late deliveries averaged 2.27/5 in reviews versus 4.29/5 on time. Alagoas (21.41%), Maranhão (17.43%) and Sergipe (15.22%) had high late-delivery rates.
Recommendations: Review carrier performance in high-delay states, provide proactive delivery updates and prioritize delayed orders to improve satisfaction.
 

