# Olist E-Commerce Analysis

This project explores orders from Olist's Brazilian marketplace with SQL and DuckDB. It uses the [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), published on Kaggle.

## What's in the dataset?

The nine CSV files include **99,441 orders** and **112,650 order items**. Purchase records span September 2016 to October 2018, with sparse activity near the edges. Prices and freight charges are recorded in Brazilian reais (BRL).

| Files | What they describe |
| --- | --- |
| Orders | One row per order, with its status and purchase, estimated delivery, and actual delivery dates when available. |
| Order items | One row per item in an order, with a product, a seller, an item price, and a freight amount. |
| Customers | Customer identifiers and the city, state, and postal-code prefix recorded for the order. |
| Products and category translations | Product attributes and a lookup from Portuguese category names to English. |
| Sellers | Seller identifiers and their recorded locations. |
| Order payments | Payment records with method, amount, and installment count. |
| Order reviews | Review scores and optional comments. |
| Geolocation | Coordinates and place names associated with postal-code prefixes. A prefix can appear on multiple rows. |

## How the tables fit together

`order_id` connects an order to its items, payments, and reviews. Each of those tables can have several rows for the same order. Joining them directly can count the same item price more than once. To calculate an order total, first sum its item prices by `order_id`.

The customer table has two identifiers. Use `customer_id` to connect an order to its customer record, and `customer_unique_id` to count buyers who placed multiple orders.

The [exploratory notebook](notebooks/01_exploratory_analysis.ipynb) works through the dataset's structure and uses it to study sales, customers, delivery, and reviews.

## Weekly sales forecast

The forecast estimates how much merchandise Olist will record across the marketplace next week. It sums item prices by purchase week in BRL, excluding freight. Each forecast uses only earlier weeks. The series has 85 weeks, with the final 12 reserved for testing.

| Method | How it forecasts next week | Test MAE (BRL) |
| --- | --- | ---: |
| Last week | Repeats the previous week's sales. | **31,594** |
| Four-week average | Averages sales over the four most recent weeks. | 42,721 |
| Exponential smoothing | Gives more weight to recent weeks. | 38,568 |
| Lag regression | Learns how to combine last week's sales and the four-week average. | 32,705 |

MAE is the average absolute difference between predicted and observed weekly sales. Exponential smoothing had the lowest validation error. Repeating last week's sales had the lowest test error.

![Observed weekly sales and all four forecasts over the 12 test weeks](figures/weekly_sales_forecast.png)

All four methods underestimated the rise from mid-July to early August and overestimated the drop in the week of August 20. They rely on past sales, and the four-week average may be too slow to reflect rapid changes. A shorter window or inputs known before the forecast, such as scheduled promotions or holidays, might help. Those ideas would need a fresh evaluation. The late-August drop also coincides with sparser records near the end of the dataset, so its cause is uncertain.

## How to run locally

With the nine CSVs in `data/` and the virtual environment active, run these commands from the project root.

```bash
python -m pip install -r requirements.txt
python scripts/setup_database.py
python scripts/forecast_weekly_sales.py
python -m unittest discover -s tests -v
```
