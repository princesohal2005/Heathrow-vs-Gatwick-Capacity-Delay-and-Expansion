# Heathrow Capacity & Delay Dashboard

Interactive Streamlit + Plotly dashboard from my big data analytics project on Heathrow's capacity, delays and the third-runway question.

**Tabs:** Overview · Capacity · Delays · Congestion · Benchmark · Expansion simulator (live linear-regression scenario model).

## Data
The full project stores 30.2 million OpenSky flight records, plus UK CAA, EUROCONTROL and Meteostat data, in a normalised MySQL database. This repository holds only the eight small, pre-aggregated summary tables (`data/dash_*.csv`: daily, hourly and monthly airport-level figures). No individual flights, aircraft or owners are included.

Sources: OpenSky Network, UK Civil Aviation Authority, EUROCONTROL Aviation Intelligence Portal, Meteostat, OurAirports, OpenFlights.

## Run locally
```
pip install -r requirements.txt
streamlit run app.py
```
If a MySQL login is set in `.streamlit/secrets.toml`, the app reads from MySQL; otherwise it reads the CSV files in `data/`.

Author: Balihar Singh Sohal
