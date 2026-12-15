"""Check forecast timing and reconcile weekly amounts against the source items."""

import unittest

import duckdb
import numpy as np
import pandas as pd

from scripts.forecast_weekly_sales import ROOT, TEST_WEEKS, backtest, load_weekly_sales


class WeeklyForecastTests(unittest.TestCase):
    def test_weekly_series_matches_purchase_dates_and_item_prices(self):
        actual = load_weekly_sales()
        with duckdb.connect(str(ROOT / "ecommerce.duckdb"), read_only=True) as connection:
            expected = connection.execute("""
                SELECT date_trunc('week', orders.order_purchase_timestamp)::DATE AS week_start,
                       sum(order_items.price)::DOUBLE AS merchandise_brl
                FROM orders
                JOIN order_items USING (order_id)
                WHERE orders.order_purchase_timestamp >= DATE '2017-01-09'
                  AND orders.order_purchase_timestamp < DATE '2018-08-27'
                GROUP BY 1
                ORDER BY 1
            """).df().set_index("week_start")["merchandise_brl"]
        self.assertEqual(len(actual), 85)
        pd.testing.assert_series_equal(actual, expected)

    def test_holdout_observations_cannot_select_model_or_change_earlier_predictions(self):
        weeks = pd.date_range("2020-01-06", periods=50, freq="W-MON")
        actual = pd.Series(np.linspace(10_000, 20_000, len(weeks)), index=weeks)
        forecasts, scores, selected = backtest(actual)

        changed = actual.copy()
        changed.iloc[-2:] *= 10
        changed_forecasts, changed_scores, changed_selected = backtest(changed)

        self.assertEqual(len(forecasts), TEST_WEEKS)
        self.assertEqual(selected, changed_selected)
        pd.testing.assert_series_equal(scores.iloc[:, 0], changed_scores.iloc[:, 0])
        pd.testing.assert_frame_equal(forecasts.iloc[:-1], changed_forecasts.iloc[:-1])
        self.assertNotEqual(forecasts.iloc[-1, 0], changed_forecasts.iloc[-1, 0])
