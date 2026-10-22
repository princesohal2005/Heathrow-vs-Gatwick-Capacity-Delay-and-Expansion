"""
Export the 8 dashboard tables (dash_*) from MySQL to CSV files in data/,
so the dashboard can run online without a database.

Run this on your Mac, from this folder, with the dashboard's virtual environment active:
    python export_data.py
It reads the MySQL login from ../../dashboard/.streamlit/secrets.toml (your existing local file),
so no password is written into this folder.
"""
import os, tomllib
from urllib.parse import quote_plus
import pandas as pd
from sqlalchemy import create_engine, text

HERE = os.path.dirname(os.path.abspath(__file__))
SECRETS = os.path.join(HERE, "..", "..", "dashboard", ".streamlit", "secrets.toml")
TABLES = ["dash_daily_lhr", "dash_hourly_lhr", "dash_extra_by_hour", "dash_caa_monthly",
          "dash_caa_airline", "dash_hub_daily", "dash_lhr_airlines", "dash_kpi"]

with open(SECRETS, "rb") as f:
    c = tomllib.load(f)["mysql"]
engine = create_engine(f"mysql+pymysql://{c['user']}:{quote_plus(c['password'])}@{c.get('host', 'localhost')}:"
                       f"{c.get('port', 3306)}/{c.get('database', 'heathrow_project')}?charset=utf8mb4")
os.makedirs(os.path.join(HERE, "data"), exist_ok=True)
with engine.connect() as conn:
    for t in TABLES:
        df = pd.read_sql(text(f"SELECT * FROM {t}"), conn)
        df.to_csv(os.path.join(HERE, "data", f"{t}.csv"), index=False)
        print(f"{t}: {len(df):,} rows")
print("Done - data/ is ready to commit.")
