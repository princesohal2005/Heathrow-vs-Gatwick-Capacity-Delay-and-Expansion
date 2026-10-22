# Heathrow: Capacity, Delays and the Third Runway

**Is Heathrow full, what drives its delays, and would a third runway fix the problem?**
An end-to-end big data project on 2022 aviation data: **30.2 million raw flight records** cleaned into a normalised MySQL database, analysed with Python, explained with linear regression, and shared through a live interactive dashboard.

**🔗 Live dashboard:** https://heathrow-vs-gatwick-capacity-delay-and-expansion-enxrfkbhqjypt.streamlit.app

**Tools:** Python · pandas · MySQL 8 · SQLAlchemy · statsmodels · scikit-learn · matplotlib · Streamlit · Plotly

![Dashboard overview](images/dashboard_overview.png)

## Key findings

| | |
|---|---|
| **Heathrow is full** | 99.96% of its 480,000-flight legal cap in 2019, and still **84%** in 2022, a recovery year |
| **Busyness drives delay, not weather** | Every +10 percentage points of utilisation adds **0.28 min** of air-traffic-control delay per departure (*p* < .001); rain (*p* = .95) and wind (*p* = .44) are not significant |
| **Delay shows up in the air** | Arrivals fly about **12.8 extra minutes** compared with an unimpeded flight on the same route, peaking at 06:00 |
| **Runways worked twice as hard** | **521 flights per runway per day**, 2.1× the average of Amsterdam, Paris, Frankfurt and Madrid |
| **A third runway buys time, not a permanent fix** | At 2.5% growth, 2035 demand falls from **125% to 79%** of capacity, but Heathrow is near-full again by about 2043 |

![Two runways vs six](outputs/charts/00_runway_maps_lhr_vs_ams.png)
![Daily movements against the cap](outputs/charts/01_heathrow_daily_vs_cap.png)
![ATC delay by busyness (box plot)](outputs/charts/12_boxplot_delay_by_busyness.png)
![Model 1 effects](outputs/charts/10_model1_effects.png)
![Expansion scenarios](outputs/charts/11_expansion_scenarios.png)

## What I did

**1. Data and database (MySQL 8)**
- Combined six open datasets (about 31 million raw records): the OpenSky Network flight list (Mar–Dec 2022), UK CAA punctuality, EUROCONTROL ATC delays, Meteostat weather, and OurAirports/OpenFlights reference data.
- Built three layers: a **raw** layer (8 text tables, files kept as they arrived), a **clean** layer (11 typed tables in **third normal form**, linked by foreign keys) and a **reporting** layer (8 pre-aggregated `dash_*` tables for the dashboard).
- ER diagram: [`sql/erd.png`](sql/erd.png).

**2. Cleaning (pandas)**
- Streamed the data month by month in 500k-row chunks, so 30M rows run on a laptop.
- Six logged rules (missing airport/aircraft, origin = destination, impossible durations, duplicates, and others) left **17,054,381 clean flights** (56.5%). Each clean month was saved as Parquet and bulk-loaded into MySQL. See [`outputs/results/cleaning_log.csv`](outputs/results/cleaning_log.csv).

**3. Analysis and modelling (statsmodels, scikit-learn)**
- Capacity against the cap, hourly profiles, punctuality, airborne congestion and a European hub benchmark.
- Two OLS linear regression models with HC3 robust standard errors, using utilisation, rain, wind, weekend and the summer passenger cap as features:
  - **Model 1** (ATC delay per departure, 365 days): R² 0.296, 5-fold CV R² 0.27, MAE 0.41 vs 0.47 for a mean baseline.
  - **Model 2** (extra flying minutes per arrival, 306 days): R² 0.12; agrees that busier days mean more delay.
- An honest limitation: a time split (train Jan–Sep, test Oct–Dec) gives a negative R², because December's winter disruption wasn't in the training months.
- Demand scenarios to 2050 at 1.5%, 2.5% and 3.5% growth, with and without a third runway (illustrative, not forecasts).

**4. Dashboard (Streamlit + Plotly)**
- Six tabs (Overview, Capacity, Delays, Congestion, Benchmark, Expansion simulator), a date filter with Apply/Reset, and a live simulator for growth rate, opening year and new capacity.
- Reads from MySQL when a login is configured; otherwise it uses the CSV summary tables in [`dashboard/data/`](dashboard/data/), which is how the public version runs.

## Repository structure

```
notebook/heathrow_analysis.ipynb   Full pipeline: loading, cleaning, charts, regression, scenarios
sql/                               Raw, 3NF clean and dashboard table scripts, ERD (PNG + Workbench model)
dashboard/                         Streamlit app, requirements and the 8 summary CSVs
outputs/charts/                    All charts (PNG)
outputs/results/                   Result tables (CSV): key numbers, cleaning log, regression effects, scenarios
data_sample/                       Small samples of the source data (see below)
archive/heathrow-vs-gatwick-v1/    First version of the project (Heathrow vs Gatwick)
```

## Run it yourself

```bash
pip install -r requirements.txt

# Dashboard only (no database needed)
streamlit run dashboard/app.py
```

Full pipeline: run `sql/01_create_raw_tables.sql` in MySQL, load the raw files with the notebook (Step 1b; it asks for your MySQL password with `getpass`, so nothing is saved), run `sql/02_create_clean_tables.sql`, then notebook Steps 2–4, then `sql/03_create_dashboard_tables.sql`. Change the `PROJECT` path at the top of the notebook to where your data is stored.

## Data

`data_sample/` holds 10,000 rows of the July 2022 OpenSky flight list (same 16 columns as the full data), one month of CAA punctuality, and the full EUROCONTROL ATC delay and Meteostat weather files for 2022. The full OpenSky data (about 5.6 GB) isn't included because of its size and because OpenSky's terms allow research use but not redistribution. Download it from the sources below.

| Source | Provides |
|---|---|
| [OpenSky Network](https://opensky-network.org/) | Flight list Mar–Dec 2022, aircraft database |
| [UK Civil Aviation Authority](https://www.caa.co.uk/data-and-analysis/uk-aviation-market/flight-punctuality/) | Punctuality statistics |
| [EUROCONTROL Aviation Intelligence Portal](https://ansperformance.eu/data/) | Daily flights and ATC pre-departure delay |
| [Meteostat](https://meteostat.net/) | Heathrow daily weather (station 03772) |
| [OurAirports](https://ourairports.com/data/), [OpenFlights](https://openflights.org/data.php) | Airport, country and airline reference data |

Runway map images: Google Maps. **Data protection:** aircraft owner and operator fields can identify private individuals, so they were never used, and all results are reported at airport, airline and day level.

## About

Built by **Balihar Singh Sohal** (BSc Computing Science, Coventry University London) as part of a Business Data Analytics module, 2026.
