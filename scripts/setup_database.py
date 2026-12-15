"""Load the original Olist CSVs into the local DuckDB database."""

import os
from pathlib import Path

import duckdb


PROJECT_ROOT = Path(__file__).resolve().parents[1]
DATABASE = PROJECT_ROOT / "ecommerce.duckdb"
SQL_FILE = PROJECT_ROOT / "sql" / "01_create_tables.sql"


def main():
    # The SQL script uses paths relative to the project root.
    os.chdir(PROJECT_ROOT)
    sql = SQL_FILE.read_text(encoding="utf-8")

    with duckdb.connect(str(DATABASE)) as connection:
        # Roll back the entire load if any CSV is missing or malformed.
        connection.begin()
        connection.execute(sql)
        connection.commit()

        tables = connection.execute("SHOW TABLES").fetchall()

    print(f"Loaded {len(tables)} tables into {DATABASE.name}.")


if __name__ == "__main__":
    main()
