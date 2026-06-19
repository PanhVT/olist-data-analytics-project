#  Olist E-Commerce Analytics Platform

An end-to-end data analytics project on the [Olist Brazilian E-Commerce](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
dataset — from raw CSVs to a star-schema data warehouse, a Power BI dashboard,
and a natural-language AI analyst.

## Pipeline overview

```
Raw CSVs  →  Data Cleaning  →  MySQL Data Warehouse  →  Power BI Dashboard
                                        │
                                        └──────────────→  AI Agent (Streamlit + LLM)
```

| Stage | Folder | Description |
|---|---|---|
| 1. Cleaning | `Data_cleaning/` | EDA + cleaning of raw Olist CSVs into analysis-ready tables |
| 2. Warehouse | `Data_warehouse/` | Star-schema SQL (dimension + fact tables) loaded into MySQL |
| 3. Dashboard | `Dashboard_powerbi/` | Power BI report for business stakeholders |
| 4. AI Agent | `AI_Agent/` | Streamlit app that turns natural-language questions into SQL + insights |

---

## 1. Data Cleaning — `Data_cleaning/`

- `olist_eda_before_clean.ipynb` — exploratory analysis of the raw dataset
  (missing values, duplicates, outliers, data types).
- `cleaning.py` — cleaning script that transforms each raw CSV into its
  cleaned counterpart.
- `data/` — original Olist CSVs (customers, orders, order items, payments,
  reviews, products, sellers, geolocation, category translation).
- `data_cleaned/` — cleaned output, one CSV per dimension/fact source,
  ready to be loaded into the warehouse.

## 2. Data Warehouse — `Data_warehouse/`

MySQL star schema built from the cleaned CSVs.

- `create_dim_tables.sql` — dimension tables: `dim_date`, `dim_customer`,
  `dim_seller`, `dim_product`, `dim_order_status`.
- `create_fact_tables.sql` — fact tables: `fact_orders`, `fact_order_items`,
  `fact_payments`, `fact_reviews`.
- `create_foreign_keys.sql` — relationships between fact and dimension tables.
- `loading_csv.sql` — loads the cleaned CSVs from `Data_cleaning/data_cleaned/`
  into the warehouse tables.
- `view_table.sql` — helper queries to inspect and validate loaded tables.

The full schema reference (used by the AI Agent) lives in
[`AI_Agent/schema.txt`](AI_Agent/schema.txt).

## 3. Power BI Dashboard — `Dashboard_powerbi/`

- `olist.pbix` — Power BI report connected to the MySQL warehouse (only import view tables and dim_date table).
- `screenshots/` — preview of the report pages:
  - **Overview** — revenue, orders, and high-level KPIs.
    ![Overview](Dashboard_powerbi/screenshots/Overview.png)
  - **Customer Analysis** — customer distribution, repeat purchase behavior.
    ![Customer](Dashboard_powerbi/screenshots/customer_analysis.png)
  - **Operations & Logistics** — delivery performance, on-time rate by state.
    ![Operations](Dashboard_powerbi/screenshots/operations_&_logistics.png)
## 4. AI Agent — `AI_Agent/`

A Streamlit app that lets anyone ask business questions in plain language.
A local LLM (via [Ollama](https://ollama.com)) translates the question into
MySQL, runs it against the warehouse, and writes a structured insight report.

```
Question  →  Generate SQL  →  Safety Check  →  Run Query  →  Generate Insight
```

- `app.py` — Streamlit UI.
- `database.py` — MySQL connection (credentials loaded from `.env`).
- `ollama_agent.py` — SQL generation, SQL safety check, insight generation.
- `schema.txt` — warehouse schema reference given to the LLM.
- `Run_example/` — screenshots of a full run:
  `ask_question.png` → `Generated_SQL.png` → `result.png` → `Insights.png`.

### Setup

```bash
cd AI_Agent
pip install -r ../requirements.txt
cp .env.example .env   # then fill in your DB credentials

ollama pull qwen2.5-coder:7b
ollama serve

python -m streamlit run app.py
```

### Example questions

- Total revenue in 2017
- Top 10 product categories by revenue
- Average review score by category
- Top seller states
- On-time delivery rate by state

---

## Tech stack

- **Python** — pandas, SQLAlchemy, Streamlit
- **MySQL** — star-schema data warehouse
- **Power BI** — business dashboard
- **LangChain + Ollama** (`qwen2.5-coder:7b`) — local LLM for text-to-SQL and
  insight generation

## Repository structure

```
.
├── Data_cleaning/
│   ├── data/                   # raw Olist CSVs
│   ├── data_cleaned/           # cleaned CSVs
│   ├── olist_eda_before_clean.ipynb
│   └── cleaning.py
├── Data_warehouse/
│   ├── create_dim_tables.sql
│   ├── create_fact_tables.sql
│   ├── create_foreign_keys.sql
│   ├── loading_csv.sql
│   └── view_table.sql
├── Dashboard_powerbi/
│   ├── olist.pbix
│   └── screenshots/
├── AI_Agent/
│   ├── app.py
│   ├── database.py
│   ├── ollama_agent.py
│   ├── schema.txt
│   ├── .env.example
│   ├── .gitignore
│   └── Run_example/
└── requirements.txt
```
