"""Backtest one-week-ahead forecasts of recorded marketplace merchandise value."""

from pathlib import Path

import duckdb
import matplotlib.dates as mdates
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd


ROOT = Path(__file__).resolve().parents[1]
SQL = ROOT / "sql"
LOOKBACK = 4
MIN_TRAIN_WEEKS = 26
TEST_WEEKS = 12
SMOOTHING_WEIGHTS = (0.2, 0.4, 0.6, 0.8)
LAST_WEEK = "Last week"


def load_weekly_sales():
    with duckdb.connect(str(ROOT / "ecommerce.duckdb"), read_only=True) as connection:
        connection.execute((SQL / "business_views.sql").read_text(encoding="utf-8"))
        weekly = connection.execute(
            (SQL / "08_weekly_forecast.sql").read_text(encoding="utf-8")
        ).df().set_index("week_start")

    full_weeks = weekly.index[weekly["observed_days"].eq(7)]
    if full_weeks.empty:
        raise ValueError("No weeks have order records on all seven days.")
    weekly = weekly.loc[full_weeks[0]:full_weeks[-1]]
    expected_weeks = pd.date_range(weekly.index[0], weekly.index[-1], freq="W-MON")
    if weekly.index.tolist() != expected_weeks.tolist() or not weekly["observed_days"].eq(7).all():
        raise ValueError("There are incomplete weeks inside the forecast window.")
    return weekly["merchandise_brl"].astype(float)


def exponential_forecast(history):
    # Choose the smoothing weight using only one-step errors within the history.
    errors = {}
    next_levels = {}
    for weight in SMOOTHING_WEIGHTS:
        level = history[0]
        absolute_errors = []
        for position, actual in enumerate(history[1:], start=1):
            if position >= LOOKBACK:
                absolute_errors.append(abs(actual - level))
            level = weight * actual + (1 - weight) * level
        errors[weight] = np.mean(absolute_errors)
        next_levels[weight] = level
    return next_levels[min(errors, key=errors.get)]


def forecast_one_week(history):
    # Each regression row predicts the week after its four-week input window.
    windows = np.lib.stride_tricks.sliding_window_view(history, LOOKBACK)
    features = np.column_stack((np.ones(len(windows)), windows[:, -1], windows.mean(axis=1)))
    coefficients = np.linalg.lstsq(features[:-1], history[LOOKBACK:], rcond=None)[0]
    return {
        LAST_WEEK: history[-1],
        "Four-week average": history[-LOOKBACK:].mean(),
        "Exponential smoothing": exponential_forecast(history),
        "Lag regression": max(0.0, features[-1] @ coefficients),
    }


def backtest(actual):
    if len(actual) <= MIN_TRAIN_WEEKS + TEST_WEEKS:
        raise ValueError("Need separate training, validation, and test weeks.")
    values = actual.to_numpy()
    forecasts = pd.DataFrame(
        [forecast_one_week(values[:end]) for end in range(MIN_TRAIN_WEEKS, len(values))],
        index=actual.index[MIN_TRAIN_WEEKS:],
    )
    errors = forecasts.sub(actual, axis=0).abs()
    validation_mae = errors.iloc[:-TEST_WEEKS].mean()
    test_mae = errors.iloc[-TEST_WEEKS:].mean()
    scores = pd.DataFrame({"Validation MAE (BRL)": validation_mae, "Test MAE (BRL)": test_mae})
    return forecasts.iloc[-TEST_WEEKS:], scores, validation_mae.idxmin()


def plot_backtest(actual, test_forecasts):
    figure, axis = plt.subplots(figsize=(10, 5), layout="constrained")
    weeks = test_forecasts.index.to_pydatetime()
    for method, color in zip(test_forecasts, ("#2b6aa1", "#b76319", "#007b72", "#8553a0"), strict=True):
        axis.plot(weeks, test_forecasts[method] / 1_000, "--", color=color, label=method)
    axis.plot(
        weeks, actual.reindex(test_forecasts.index) / 1_000, "o-",
        color="#20252d", linewidth=2.2, markersize=5, label="Observed",
    )
    axis.set(
        title="One-week-ahead sales forecasts on the test period",
        xlabel="Week starting Monday, 2018",
        ylabel="Merchandise value (BRL thousands)",
    )
    axis.set_xticks([*weeks[::2], weeks[-1]])
    axis.xaxis.set_major_formatter(mdates.DateFormatter("%b %d"))
    axis.grid(axis="y", alpha=0.25)
    axis.legend(ncol=2)
    figure.savefig(ROOT / "figures" / "weekly_sales_forecast.png", dpi=160)
    plt.close(figure)


def main():
    actual = load_weekly_sales()
    test_forecasts, scores, selected = backtest(actual)
    next_week = actual.index[-1] + pd.Timedelta(weeks=1)
    next_estimate = forecast_one_week(actual.to_numpy())[selected]
    print(f"Observed weeks: {len(actual)} ({actual.index[0]:%Y-%m-%d} to {actual.index[-1]:%Y-%m-%d})")
    print(f"Test weeks: {TEST_WEEKS} ({test_forecasts.index[0]:%Y-%m-%d} to {actual.index[-1]:%Y-%m-%d})")
    print(scores.to_string(float_format=lambda amount: f"{amount:,.2f}"))
    print(f"Selected on validation: {selected}")
    print(f"Last test week: BRL {test_forecasts[selected].iloc[-1]:,.2f} predicted, "
          f"BRL {actual.iloc[-1]:,.2f} recorded")
    print(f"Week of {next_week:%Y-%m-%d}: BRL {next_estimate:,.2f} predicted (partial coverage)")
    plot_backtest(actual, test_forecasts)


if __name__ == "__main__":
    main()
