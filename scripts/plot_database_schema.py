"""Render the logical relationships among the nine Olist source tables."""

from pathlib import Path

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch


ROOT = Path(__file__).resolve().parents[1]


def main():
    figure, axes = plt.subplots(figsize=(12, 6))
    figure.patch.set_facecolor("#f5f7fb")
    axes.set_position((0.025, 0.025, 0.95, 0.95))
    axes.set(xlim=(0, 1), ylim=(0, 1))
    axes.axis("off")
    axes.text(0.04, 0.95, "Olist source tables", fontsize=22, weight="bold", color="#172935")
    axes.text(
        0.04, 0.895, "Logical keys and relationships observed in the dataset",
        fontsize=11, color="#415569",
    )

    width, height = 0.235, 0.13
    tables = [
        (0.16, 0.76, "customers", "customer_id\nOne row per order customer"),
        (0.50, 0.76, "orders", "order_id\nOne row per order"),
        (0.84, 0.76, "order_reviews", "(order_id, review_id)\nOne row per order and review ID"),
        (0.16, 0.49, "order_payments", "(order_id, payment_sequential)\nOne row per payment record"),
        (0.50, 0.49, "order_items", "(order_id, order_item_id)\nOne row per item"),
        (0.84, 0.49, "sellers", "seller_id\nOne row per seller"),
        (0.16, 0.22, "geolocation", "Repeated postal prefixes\nOptional reference table"),
        (0.50, 0.22, "products", "product_id\nOne row per product"),
        (0.84, 0.22, "product_category_translation", "product_category_name\nOne row per translated category"),
    ]
    for x, y, title, description in tables:
        box = FancyBboxPatch(
            (x - width / 2, y - height / 2), width, height,
            boxstyle="round,pad=0.005,rounding_size=0.012",
            facecolor="#e4efff" if title == "orders" else "white",
            edgecolor="#7790aa", linewidth=1,
        )
        axes.add_patch(box)
        axes.text(x, y + 0.027, title, ha="center", fontsize=10, weight="bold", color="#172935")
        axes.text(x, y - 0.016, description, ha="center", va="center", fontsize=8.5, color="#415569")

    links = [
        ((0.285, 0.76), (0.375, 0.76), (0.33, 0.785), "1:1"),
        ((0.625, 0.76), (0.715, 0.76), (0.67, 0.785), "1:N"),
        ((0.40, 0.69), (0.27, 0.56), (0.35, 0.595), "1:N"),
        ((0.50, 0.69), (0.50, 0.56), (0.53, 0.625), "1:N"),
        ((0.715, 0.49), (0.625, 0.49), (0.67, 0.515), "1:N"),
        ((0.50, 0.29), (0.50, 0.42), (0.53, 0.355), "1:N"),
        ((0.715, 0.22), (0.625, 0.22), (0.67, 0.245), "0..1:N"),
    ]
    for start, end, label_position, label in links:
        axes.annotate("", xy=end, xytext=start, arrowprops={"arrowstyle": "->", "color": "#375e83"})
        axes.text(*label_position, label, ha="center", va="center", fontsize=9, color="#254d73")

    axes.text(
        0.04, 0.075,
        "Arrows point from the referenced table to the referencing table. The labels describe "
        "cardinality. A product may lack a category translation.",
        fontsize=9, color="#415569",
    )
    axes.text(
        0.04, 0.037,
        "Repeat purchases use customer_unique_id. State analysis uses customer and seller records.",
        fontsize=9, color="#415569",
    )
    output = ROOT / "figures" / "database_schema.png"
    output.parent.mkdir(exist_ok=True)
    figure.savefig(output, dpi=180)
    plt.close(figure)


if __name__ == "__main__":
    main()
