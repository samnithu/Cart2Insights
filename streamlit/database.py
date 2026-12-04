"""Local MySQL connection. No passwords are stored in source files."""
import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL


def make_engine(host, port, username, password, database="cart2insights"):
    url = URL.create("mysql+pymysql", username=username, password=password,
                     host=host, port=int(port), database=database,
                     query={"charset": "utf8mb4"})
    return create_engine(url, pool_pre_ping=True)


def run_query(engine, query, params=None):
    with engine.connect() as connection:
        return pd.read_sql(text(query), connection, params=params or {})
