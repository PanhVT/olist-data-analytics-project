from database import run_query
from ollama_agent import generate_sql, generate_insight, is_safe_sql

import streamlit as st

st.set_page_config(
    page_title="Olist AI Analyst",
    page_icon="📊",
    layout="wide"
)

st.title("📊 Olist AI Analyst")

st.markdown("""
Ask business questions in natural language.

**Examples:**
- Total revenue in 2017
- Top 10 product categories by revenue
- Average review score by category
- Top seller states
- On-time delivery rate by state
""")

question = st.text_input("Business Question")

if st.button("Analyze"):

    if not question.strip():
        st.warning("Please enter a business question.")
        st.stop()

    try:

        # ── Step 1: Generate SQL ──────────────────────────
        with st.spinner("Generating SQL..."):
            sql = generate_sql(question)

        st.subheader("Generated SQL")
        st.code(sql, language="sql")

        # ── Step 2: Safety check ─────────────────────────
        if not is_safe_sql(sql):
            st.error(
                "Unsafe SQL detected. "
                "Only SELECT queries are allowed."
            )
            st.stop()

        # ── Step 3: Run query ─────────────────────────────
        with st.spinner("Running query..."):
            df = run_query(sql)

        if df.empty:
            st.warning("Query returned no results.")
            st.stop()

        st.subheader("Query Result")
        st.dataframe(df, use_container_width=True)

        # ── Step 4: Generate insight ──────────────────────
        with st.spinner("Generating insight..."):
            insight = generate_insight(question, df)

        st.subheader("AI Insight")
        st.markdown(insight)

    except Exception as e:
        st.error(f"An error occurred: {e}")