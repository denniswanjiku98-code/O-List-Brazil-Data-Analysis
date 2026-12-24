import pandas as pd
import numpy as np
from pathlib import Path

### Importation of the 9 datasets
customers = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_customers_dataset.csv")
orders = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_orders_dataset.csv")
order_items = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_order_items_dataset.csv")
payments = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_order_payments_dataset.csv")
reviews = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_order_reviews_dataset.csv")
products = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_products_dataset.csv")
sellers = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_sellers_dataset.csv")
geolocation = pd.read_csv("C:\\Users\\USER\\Desktop\\olist_geolocation_dataset.csv")
category_translation = pd.read_csv("C:\\Users\\USER\\Desktop\\product_category_name_translation.csv")

### Inspecting the datasets
print(customers.head())
print(customers.shape)

### Turn the date columns from text into real dates
date_cols = ["order_purchase_timestamp", "order_approved_at", "order_delivered_carrier_date", "order_delivered_customer_date", "order_estimated_delivery_date"]
for col in date_cols:
    orders[col] = pd.to_datetime(orders[col])

## Determine time each delivery took and whether orders were late
orders["delivery_days"] = (orders["order_delivered_customer_date"] - orders["order_purchase_timestamp"]).dt.days
orders["is_late"] = np.where(orders["order_delivered_customer_date"].isna(), np.nan, (orders["order_delivered_customer_date"].dt.normalize() > orders["order_estimated_delivery_date"].dt.normalize()).astype(float))

## Remove Duplicate Geolocation Rows
geolocation = geolocation.drop_duplicates()
geolocation_clean = (geolocation.groupby("geolocation_zip_code_prefix") [["geolocation_lat", "geolocation_lng"]].mean().reset_index())

## English category names to products
products = products.merge(category_translation, on="product_category_name", how="left")
products["product_category_name_english"] = products["product_category_name_english"].fillna("Unknown")

## 	Summarise items, payments and reviews to one row per order
items_per_order = order_items.groupby("order_id").agg(
    items_count=("order_item_id", "count"),
    merchandise_sales=("price", "sum"),
    freight_value=("freight_value", "sum")).reset_index()
payments_per_order = payments.groupby("order_id")["payment_value"].sum().reset_index()
reviews_per_order = reviews.groupby("order_id")["review_score"].mean().reset_index()

###  Join everything onto the orders table
orders_full = orders.merge(customers, on="customer_id", how="left")
orders_full = orders_full.merge(items_per_order, on="order_id", how="left")
orders_full = orders_full.merge(payments_per_order, on="order_id", how="left")
orders_full = orders_full.merge(reviews_per_order, on="order_id", how="left")

### Quick checks
print("Orders:", len(orders_full), "| unique order IDs:", orders_full["order_id"].nunique())
delivered = orders_full[orders_full["order_status"] == "delivered"]
print("Delivered merchandise sales (BRL):", round(delivered["merchandise_sales"].sum(), 2))
print("Average order value (BRL):", round(delivered["merchandise_sales"].mean(), 2))
print("Unique customers:", orders_full["customer_unique_id"].nunique())
print("Late share of delivered orders (%):", round(100 * delivered["is_late"].mean(), 2))

#####  Save the transformed files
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

### Connecting Python with SQL
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL
server = r"DESKTOP-JUBSN55"
database = "olist_Ecommerce"

connection_string = (
    "DRIVER={ODBC Driver 18 for SQL Server};"
    f"SERVER={server};"
    f"DATABASE={database};"
    "Trusted_Connection=yes;"
    "Encrypt=yes;"
    "TrustServerCertificate=yes;"
    )

connection_url = URL.create(
    "mssql+pyodbc",
    query={"odbc_connect": connection_string})

engine=create_engine(connection_url)

## Transferring datasets from Python to SQL Server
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
    