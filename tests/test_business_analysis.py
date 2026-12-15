"""Cross-check the approved Phase 1 cohorts, grains and aggregations."""

from pathlib import Path
import unittest

import duckdb


ROOT = Path(__file__).resolve().parents[1]


class BusinessAnalysisTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.connection = duckdb.connect(str(ROOT / "ecommerce.duckdb"), read_only=True)
        cls.addClassCleanup(cls.connection.close)
        sql_directory = ROOT / "sql"
        for path in [sql_directory / "business_views.sql", *sorted(sql_directory.glob("0[3-7]*.sql"))]:
            cls.connection.execute(path.read_text(encoding="utf-8"))

    def test_business_views_preserve_grain(self):
        for view, key, source in (
            ("business_orders", "order_id", "orders"),
            ("business_items", "(order_id, order_item_id)", "order_items"),
            ("business_order_categories", "(order_id, category)", None),
            ("business_latest_reviews", "order_id", None),
            ("satisfaction_orders", "order_id", "business_delivery"),
        ):
            with self.subTest(view=view):
                rows, distinct_keys = self.connection.execute(
                    f"SELECT count(*), count(DISTINCT {key}) FROM {view}"
                ).fetchone()
                self.assertEqual(rows, distinct_keys)
                if source is not None:
                    self.assertEqual(rows, self.connection.table(source).count("*").fetchone()[0])

    def test_sales_and_dimension_rollups_reconcile_to_delivered_source_items(self):
        expected = self.connection.execute("""
            SELECT sum(items.price), sum(items.freight_value)
            FROM order_items AS items
            WHERE EXISTS (
                SELECT 1 FROM orders
                WHERE orders.order_id = items.order_id AND order_status = 'delivered'
            )
        """).fetchone()
        actual = self.connection.execute("SELECT merchandise_brl, freight_brl FROM sales_overview").fetchone()
        self.assertEqual(actual, expected)
        for view in ("sales_monthly", "product_categories", "seller_performance", "customer_states"):
            with self.subTest(view=view):
                total = self.connection.execute(f"SELECT sum(merchandise_brl) FROM {view}").fetchone()[0]
                self.assertEqual(total, expected[0])

    def test_month_over_month_excludes_incomplete_months(self):
        monthly_orders = self.connection.execute("SELECT sum(registered_orders) FROM sales_monthly").fetchone()[0]
        self.assertEqual(monthly_orders, self.connection.table("orders").count("*").fetchone()[0])
        unexpected_rows = self.connection.execute("""
            SELECT current.month
            FROM sales_monthly AS current
            LEFT JOIN sales_monthly AS previous
                ON previous.month = current.month - INTERVAL 1 MONTH
            WHERE current.merchandise_mom_pct IS NOT NULL
              AND NOT coalesce(current.in_comparison_window AND current.all_days_observed
                               AND previous.in_comparison_window AND previous.all_days_observed, false)
        """).fetchall()
        self.assertEqual(unexpected_rows, [])

    def test_customer_repeat_cohort_matches_source(self):
        expected = self.connection.execute("""
            SELECT count(*) FROM (
                SELECT customers.customer_unique_id
                FROM customers
                JOIN orders USING (customer_id)
                WHERE orders.order_status = 'delivered'
                GROUP BY customers.customer_unique_id
                HAVING count(DISTINCT orders.order_id) >= 2
            )
        """).fetchone()[0]
        self.assertEqual(self.connection.table("customer_overview").select("repeat_customers").fetchone()[0], expected)

    def test_late_rate_uses_calendar_dates_and_delivered_orders(self):
        expected = self.connection.execute("""
            SELECT count(*), count_if(date_diff('day', order_estimated_delivery_date,
                                                order_delivered_customer_date) > 0)
            FROM orders
            WHERE order_status = 'delivered'
              AND order_estimated_delivery_date IS NOT NULL
              AND order_delivered_customer_date IS NOT NULL
        """).fetchone()
        actual = self.connection.execute("SELECT orders_with_both_dates, late_orders FROM logistics_overview").fetchone()
        self.assertEqual(actual, expected)

    def test_review_selection_covers_answered_orders_and_uses_latest_answer(self):
        mismatches = self.connection.execute("""
            WITH source AS (
                SELECT order_id, max(review_answer_timestamp) AS last_answer
                FROM order_reviews
                WHERE review_answer_timestamp IS NOT NULL
                GROUP BY order_id
            )
            SELECT count(*)
            FROM source
            FULL JOIN business_latest_reviews USING (order_id)
            WHERE last_answer IS DISTINCT FROM review_answer_timestamp
        """).fetchone()[0]
        self.assertEqual(mismatches, 0)
        reviewed, grouped = self.connection.execute("""
            SELECT (SELECT reviewed_delivered_orders FROM satisfaction_overview),
                   (SELECT sum(reviewed_orders) FROM satisfaction_by_timeliness)
        """).fetchone()
        self.assertEqual(reviewed, grouped)


if __name__ == "__main__":
    unittest.main()
