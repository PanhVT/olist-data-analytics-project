import re
import pandas as pd
from langchain_ollama import ChatOllama

llm = ChatOllama(
    model="qwen2.5-coder:7b",
    temperature=0
)

try:
    with open("schema.txt", "r", encoding="utf-8") as f:
        SCHEMA = f.read()
except FileNotFoundError:
    raise RuntimeError(
        "schema.txt not found. Please check the file path."
    )


# ─────────────────────────────────────────
# SQL GENERATION
# ─────────────────────────────────────────

def generate_sql(question: str) -> str:

    prompt = f"""
You are a senior MySQL analyst.

Database schema:

{SCHEMA}

Rules:

1. Use only tables above.
2. Generate valid MySQL SQL.
3. Return ONLY SQL — no markdown, no explanation, no preamble.
4. LIMIT 20 rows unless the query is an aggregation.
5. purchase_date_key is INTEGER YYYYMMDD.
6. review_date_key is INTEGER YYYYMMDD.
7. payment_date_key is INTEGER YYYYMMDD.
8. Never use YEAR(date_key) or MONTH(date_key).
9. Always JOIN dim_date when filtering by date.
10. Use dim_date.year for year filtering.
11. Use dim_date.month for month filtering.

Question:

{question}
"""

    response = llm.invoke(prompt)
    sql = response.content

    # Remove markdown fences if present
    sql = sql.replace("```sql", "").replace("```", "")

    # Extract from first SELECT or WITH keyword
    match = re.search(r'(SELECT|WITH)\b', sql, re.IGNORECASE)
    if match:
        sql = sql[match.start():]

    return sql.strip()


# ─────────────────────────────────────────
# SQL SAFETY CHECK
# ─────────────────────────────────────────

def is_safe_sql(sql: str) -> bool:

    forbidden = [
        "DROP",
        "DELETE",
        "UPDATE",
        "INSERT",
        "ALTER",
        "TRUNCATE",
        "EXEC",
        "EXECUTE",
        "GRANT",
        "REVOKE",
        "CREATE",
    ]

    sql_upper = sql.upper()

    return not any(word in sql_upper for word in forbidden)


# ─────────────────────────────────────────
# INSIGHT GENERATION
# ─────────────────────────────────────────

def _detect_outliers(df: pd.DataFrame) -> str:
    """
    Auto-detect label column and build outlier notes
    for every numeric column in the dataframe.
    """

    # First non-numeric column as label
    label_col = next(
        (col for col in df.columns if df[col].dtype == object),
        df.columns[0]
    )

    notes = []

    for col in df.select_dtypes(include="number").columns:

        col_max  = df[col].max()
        col_min  = df[col].min()
        col_mean = df[col].mean()

        def labels(mask):
            if label_col in df.columns:
                return df.loc[mask, label_col].tolist()
            return []

        # Highest
        top = labels(df[col] == col_max)
        notes.append(f"- [{col}] HIGHEST = {col_max:.4f} → {top}")

        # Lowest
        bot = labels(df[col] == col_min)
        notes.append(f"- [{col}] LOWEST  = {col_min:.4f} → {bot}")

        # Zero values (only if min is not already 0)
        zero_mask = df[col] == 0
        if zero_mask.any() and col_min != 0:
            notes.append(f"- [{col}] ZERO values → {labels(zero_mask)}")

        # Distribution
        above = int((df[col] > col_mean).sum())
        below = int((df[col] < col_mean).sum())
        notes.append(
            f"- [{col}] MEAN = {col_mean:.4f} "
            f"| Above avg: {above} rows | Below avg: {below} rows"
        )

    return "\n".join(notes) if notes else "None detected"


def generate_insight(question: str, df: pd.DataFrame) -> str:

    full_data    = df.to_string(index=False, max_rows=None)
    outlier_block = _detect_outliers(df)

    stats = f"""
Total Rows   : {len(df)}
Total Columns: {len(df.columns)}

Column Names:
{list(df.columns)}

Statistical Summary:
{df.describe(include='all').to_string()}

Key Outliers (auto-detected — you MUST comment on ALL of these):
{outlier_block}
"""

    prompt = f"""
You are a senior ecommerce analyst at Olist, a Brazilian marketplace.

Business Question:
{question}

Data Statistics:
{stats}

Full Dataset (ALL {len(df)} rows — nothing omitted):
{full_data}

Strict Rules:
- Use ONLY numbers from the data above. Never invent or estimate values.
- You MUST explicitly reference EVERY entry listed in Key Outliers.
- You MUST NOT skip any row or group, especially those at 0 or 100% (1.0).
- If a value is 0 or 1.0 (100%), state clearly what that means for the business.
- Mention exact figures, names, states, and categories from the table.
- For currency amounts, format as: R$ 1,234,567.89
- If data has fewer than 3 rows, state that insights are limited.

Generate a structured analysis:
1. Executive Summary   (2-3 sentences covering the full dataset)
2. Key Insights        (top performers, bottom performers, notable patterns)
3. Recommendations     (actionable steps grounded in the data)
"""

    response = llm.invoke(prompt)

    # Escape R$ to avoid Streamlit markdown rendering issues
    insight = response.content
    insight = insight.replace("R$", "R\\$")

    return insight