# AGENTS.md

## Project context

This is a portfolio project focused on applied SQL, exploratory data analysis, and business analytics using the Olist Brazilian E-Commerce dataset.

The project owner has a background in physics, Python, numerical methods, statistics, and machine learning, but is a beginner in SQL.

The project has two equally important goals:

- Build a professional, reproducible portfolio project.
- Enable the owner to independently learn and practice SQL using real business data.

## Project phases

### Phase 1 — SQL and exploratory data analysis

Implement a complete exploratory analysis of the dataset, including data preparation, relational structure, data quality, business metrics, and visualization.

Create private educational notebooks that allow the owner to understand, reproduce, modify, and extend the SQL queries.

Phase 1 must be a standalone portfolio project.

### Phase 2 — Statistical and machine learning modeling

Do not start this phase automatically.

After the owner independently explores the data, collaboratively discuss findings and propose alternative statistical or predictive modeling problems.

Explain their motivation, feasibility, methodology, evaluation, and limitations.

Only implement a model after the owner explicitly approves the proposed plan.

## Technology stack

- DuckDB and SQL for data processing and analysis.
- Python, pandas, NumPy, and matplotlib for visualization and complementary analysis.
- Jupyter notebooks for interactive exploration.
- Additional modeling dependencies only when needed in Phase 2.

Avoid unnecessary dependencies, infrastructure, and overengineering.

## Repository structure

```text
ecommerce-sql-analytics/
├── data/             # Original CSV datasets
├── sql/              # SQL queries and transformations
├── scripts/          # Database setup and pipeline execution
├── notebooks/        # Public analytical notebooks
├── figures/          # Relevant visualizations
├── tests/            # Data quality and validation checks
├── learning/         # Private educational notebooks
├── ecommerce.duckdb  # Generated database
├── requirements.txt
├── .gitignore
├── README.md
├── AGENTS.md
└── PLAN.md
```

- Keep SQL queries separate from Python visualization and modeling code.
- Educational materials must remain isolated in `learning/`.
- Raw data, generated databases, and private educational materials must be excluded from version control.
- Create additional files or directories only when justified.
- Define detailed file names and responsibilities in `PLAN.md`.

## Implementation guidelines

- Inspect existing files and data schemas before making changes.
- Preserve existing user-written work whenever possible.
- Prioritize SQL over Python for filtering, joins, aggregation, and data transformation.
- Use readable, modular, and meaningful queries.
- Validate table relationships, granularity, missing values, and duplicate records.
- Prevent unintended row duplication when joining tables.
- Explicitly define business metrics and analytical assumptions.
- Distinguish statistical associations from causal conclusions.
- Never fabricate data, results, or metrics.
- Ensure reproducibility using relative paths and documented dependencies.
- Execute and validate generated code before considering a task complete.

## Educational materials

Keep educational notebooks in a private `learning/` directory excluded from Git.

Include conceptual explanations, executable examples, common mistakes, independent exercises, and separate solutions.

Notebooks must be independently executable and encourage active experimentation with SQL.

Write educational explanations in Spanish and public documentation and code comments in English.

The public project must not depend on the private learning directory.

## Agent workflow

- Read and maintain `PLAN.md` for implementation details and progress.
- Work in stages and validate results before proceeding.
- Document important decisions, assumptions, and unresolved issues.
- Exclude raw data, generated databases, virtual environments, credentials, and private learning materials from Git.
- Do not commit or push changes without explicit authorization.
- Stop after completing Phase 1 and report findings, limitations, and open questions.

Prioritize correctness, simplicity, interpretability, and educational value.

## Language preferences

- Communicate with the project owner in Spanish.
- Write public documentation, code comments, and analytical notebooks in English.
- Write private educational materials in Spanish.
