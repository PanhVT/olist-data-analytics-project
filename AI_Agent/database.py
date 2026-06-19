import os
import pandas as pd
from sqlalchemy import create_engine
from dotenv import load_dotenv

load_dotenv()

DB_USER = os.getenv("DB_USER", "root")
DB_PASSWORD = os.getenv("DB_PASSWORD")
DB_HOST = os.getenv("DB_HOST", "127.0.0.1")
DB_PORT = os.getenv("DB_PORT", "3306")
DB_NAME = os.getenv("DB_NAME", "olist")

if not DB_PASSWORD:
    raise RuntimeError(
        "DB_PASSWORD not set. Please create a .env file "
        "(see .env.example) with your database credentials."
    )

DB_URL = (
    f"mysql+pymysql://{DB_USER}:{DB_PASSWORD}"
    f"@{DB_HOST}:{DB_PORT}/{DB_NAME}"
)

try:
    engine = create_engine(
        DB_URL,
        pool_pre_ping=True,
        pool_recycle=3600
    )
except Exception as e:
    raise RuntimeError(f"Failed to connect to database: {e}")


def run_query(sql: str) -> pd.DataFrame:
    with engine.connect() as conn:
        return pd.read_sql(sql, conn)