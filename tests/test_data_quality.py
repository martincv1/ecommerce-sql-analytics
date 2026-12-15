"""Verify that the Olist import preserves source rows and analytical totals."""

import csv
from pathlib import Path
import unittest

import duckdb


ROOT = Path(__file__).resolve().parents[1]
SOURCE_FILES = {
    "customers": "olist_customers_dataset.csv",
    "geolocation": "olist_geolocation_dataset.csv",
    "orders": "olist_orders_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "order_payments": "olist_order_payments_dataset.csv",
    "order_reviews": "olist_order_reviews_dataset.csv",
    "products": "olist_products_dataset.csv",
    "sellers": "olist_sellers_dataset.csv",
    "product_category_translation": "product_category_name_translation.csv",
}


class DataQualityTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.connection = duckdb.connect(str(ROOT / "ecommerce.duckdb"), read_only=True)
        cls.addClassCleanup(cls.connection.close)
        cls.connection.execute((ROOT / "sql" / "02_data_quality.sql").read_text(encoding="utf-8"))

    def test_imported_row_counts_match_csv_records(self):
        actual = dict(self.connection.execute("SELECT table_name, row_count FROM audit_table_counts").fetchall())
        self.assertEqual(set(actual), set(SOURCE_FILES))
        for table, filename in SOURCE_FILES.items():
            with self.subTest(table=table):
                with (ROOT / "data" / filename).open(newline="", encoding="utf-8-sig") as source:
                    rows = csv.reader(source)
                    next(rows)
                    self.assertEqual(actual[table], sum(1 for _ in rows))

    def test_candidate_keys_are_complete_and_unique(self):
        key_violations = self.connection.execute("""
            SELECT *
            FROM audit_keys
            WHERE missing_rows > 0 OR duplicate_key_rows > 0
        """).fetchall()
        self.assertEqual(key_violations, [])

    def test_required_foreign_keys_have_parent_rows(self):
        orphans = self.connection.execute("""
            SELECT *
            FROM audit_relationships
            WHERE parent_table <> 'product_category_translation' AND unmatched_non_null_rows > 0
        """).fetchall()
        self.assertEqual(orphans, [])
        missing_keys = self.connection.execute("""
            SELECT table_name, column_name, missing_rows
            FROM audit_missing_values
            JOIN audit_relationships
                ON table_name = child_table AND column_name = key_column
            WHERE parent_table <> 'product_category_translation' AND missing_rows > 0
        """).fetchall()
        self.assertEqual(missing_keys, [])

    def test_order_amounts_keep_one_row_per_order(self):
        rows, distinct_orders, source_orders = self.connection.execute("""
            SELECT count(*), count(DISTINCT order_id), (SELECT count(*) FROM orders)
            FROM audit_order_amounts
        """).fetchone()
        self.assertEqual((rows, distinct_orders), (source_orders, source_orders))

    def test_order_amounts_match_independent_source_totals(self):
        actual = self.connection.execute("""
            SELECT sum(merchandise), sum(freight), sum(paid)
            FROM audit_order_amounts
        """).fetchone()
        expected = self.connection.execute("""
            SELECT (SELECT sum(price) FROM order_items),
                   (SELECT sum(freight_value) FROM order_items),
                   (SELECT sum(payment_value) FROM order_payments)
        """).fetchone()
        self.assertEqual(actual, expected)

    def test_review_scores_are_complete_and_within_scale(self):
        invalid = self.connection.execute("""
            SELECT count(*) FROM order_reviews
            WHERE review_score IS NULL OR review_score NOT BETWEEN 1 AND 5
        """).fetchone()[0]
        self.assertEqual(invalid, 0)


if __name__ == "__main__":
    unittest.main()
