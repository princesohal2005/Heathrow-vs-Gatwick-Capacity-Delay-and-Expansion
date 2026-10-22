# Heathrow vs Gatwick: Capacity, Delay and Expansion Analysis (first version)

> Archived first version of this project. The current Heathrow-only analysis is described in the [main README](../../README.md). Note: the `dashboard/` section below refers to the main project.

An end-to-end big data project on 2022 UK aviation data. I cleaned **30.2 million raw flight records**, combined them with four other public sources in a **10-table normalised (3NF) MySQL database**, and used SQL, statistics and machine learning to compare London's two biggest airports.

**Tools:** Python · pandas · MySQL · SQLAlchemy · scikit-learn · matplotlib · VADER

## Interactive dashboard

The [`dashboard/`](dashboard/) folder contains a Streamlit + Plotly web dashboard for the Heathrow-focused follow-up analysis: capacity against the 480,000-flight cap, delays, congestion, a benchmark against four European hubs, and an expansion simulator driven by a linear-regression model. It runs from small pre-aggregated CSV files in `dashboard/data/` (daily, hourly and monthly airport-level figures only), so no database is needed.

```
pip install -r dashboard/requirements.txt
streamlit run dashboard/app.py
```

## Key findings

| | |
|---|---|
| **Heathrow is near its legal cap** | It averaged 1,103 movements a day, **84% of its 480,000-a-year cap**, rising to 91% on the busiest day |
| **Gatwick is less punctual** | **57% on time vs 62%** at Heathrow, with an average delay of **27 vs 21 minutes** (CAA, March–December 2022) |
| **Gatwick's runway works hardest** | **659 movements per runway per day**, the most of six major European hubs |
| **Heathrow's congestion grows with traffic** | Each extra arrival in an hour adds **+0.21 minutes** to arrival times at Heathrow, while Gatwick shows no such effect |
| **Weather doesn't explain the delays** | There's no significant correlation between monthly delay and rain, sunshine or temperature |

![Monthly delay, Heathrow vs Gatwick](outputs/charts/chart4_monthly_delay.png)
![Movements per runway across European hubs](outputs/charts/chart3_movements_per_runway.png)

## What I did

**1. Data pipeline (pandas)**
- Read 10 monthly OpenSky files (about 3M rows each) in 500k-row chunks.
- Cleaned them with five logged rules: missing airports, round trips, bad timestamps, bad durations and duplicates. That kept **17.05M valid flights** (56.5%) — see [`outputs/cleaning_log.csv`](outputs/cleaning_log.csv).
- Checked OpenSky's coverage against official EUROCONTROL counts: about **85% of departures at Heathrow and 75% at Gatwick**. Estimates are scaled up to account for this.

**2. Database design (MySQL)**
- Normalised the data from one wide 46-column table to **3NF**: `flight`, `flight_position`, `airport`, `airline`, `aircraft`, `aircraft_type`, `country`, `caa_punctuality`, `atc_delay_daily` and `weather_monthly`.
- Bulk-loaded **51M+ rows** with `LOAD DATA LOCAL INFILE`.
- Validated the load with row-count reconciliation and referential-integrity (orphan) checks.

**3. Analysis (SQL and pandas)**
- Capacity against Heathrow's cap, hourly traffic profiles, and a benchmark against Amsterdam, Paris, Frankfurt and Madrid.
- Punctuality by airport, month and airline, plus air-traffic-control delay.

**4. Data mining and machine learning (scikit-learn)**
- A delay model on 35,651 airport-days, tested on unseen airports (GroupKFold). Linear regression beat gradient boosting, but R² was low (0.05). That suggests congestion alone doesn't predict ATC delay well across airports.
- Excess arrival time on 132k arrivals, with fuel and CO₂ estimates.
- k-means clustering with PCA, grouping 91 European airports. Heathrow sits with the "saturated global hubs" and Gatwick with the "large secondary" airports.
- VADER sentiment analysis of 772 Skytrax passenger reviews.
- Runway expansion scenarios to 2050 (illustrative, not a forecast).

![Monthly movements vs Heathrow's cap](outputs/charts/chart1_monthly_movements.png)

## Data sources

| Source | What it provides |
|---|---|
| [OpenSky Network](https://opensky-network.org/) | Flight lists, March–December 2022, and the aircraft database |
| [UK CAA punctuality statistics](https://www.caa.co.uk/) | Monthly delays by airport and airline |
| [EUROCONTROL](https://ansperformance.eu/data/) | Daily departures and ATC pre-departure delay |
| [Met Office](https://www.metoffice.gov.uk/research/climate/maps-and-data/historic-station-data) | Heathrow monthly weather |
| [OurAirports](https://ourairports.com/data/) and [OpenFlights](https://openflights.org/data.php) | Airport, country and airline reference data |

The raw data (about 6GB) isn't included. Download it from the links above into `opensky/`, `caa/`, `eurocontrol/`, `aircraft_data/` and `weather/`.

## Repository structure

```
notebooks/heathrow-gatwick-analysis.ipynb   Full pipeline and analysis, with outputs
outputs/charts/                             All charts
outputs/results/                            Result tables (CSV) and results_part1.md / results_part2.md
outputs/cleaning_log.csv                    Rows removed by each cleaning rule, per month
```

## Run it yourself

Requires Python 3 and a local MySQL 8 server. The notebook asks for your MySQL password when it runs, so the password is never saved in the file.

```bash
pip install -r requirements.txt
jupyter notebook notebooks/heathrow-gatwick-analysis.ipynb
```

## Contact

Balihar Singh Sohal · [LinkedIn](https://www.linkedin.com/in/balihar-singh-sohal-88143a2a4/)
