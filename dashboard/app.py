"""
Heathrow Capacity & Delay Dashboard
====================================
Interactive web dashboard (Streamlit + Plotly) built on the MySQL database
`heathrow_project` (dash_* reporting tables from sql/03_create_dashboard_tables.sql).

Run:   pip install streamlit plotly sqlalchemy pymysql statsmodels pandas
       cd dashboard
       streamlit run app.py                    (run it from INSIDE the dashboard folder,
                                                so Streamlit finds .streamlit/secrets.toml)
Opens: http://localhost:8501

MySQL login details are read from dashboard/.streamlit/secrets.toml
"""
from urllib.parse import quote_plus

import numpy as np
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import statsmodels.formula.api as smf
import streamlit as st
from sqlalchemy import create_engine, text

# ---------------------------------------------------------------------------
# Page set-up and shared style
# ---------------------------------------------------------------------------
st.set_page_config(page_title="Heathrow Capacity & Delay", page_icon="✈️", layout="wide")

# Heathrow-style palette: deep purple brand colour, teal accent, grey for context
HEATHROW, SECOND, CONTEXT = "#5b2c86", "#0e8a93", "#9a9a9a"
PURPLE_DARK, LAVENDER = "#3a1a5e", "#f4f0fa"
CAP_YEAR = 480_000                       # Heathrow legal cap (movements per year)
CAP_DAY = CAP_YEAR / 365
BASE_2019 = 479_811                      # CAA 2019 Heathrow air transport movements
FEATURES = ["util_pct", "rain_mm", "wind_kmh", "weekend", "summer_cap"]


def style(fig, height=420):
    fig.update_layout(template="plotly_white", height=height, margin=dict(l=10, r=10, t=40, b=10),
                      legend=dict(orientation="h", yanchor="bottom", y=1.02, x=0),
                      font=dict(size=13, color="#2b2533"), hoverlabel=dict(font_size=13),
                      colorway=[HEATHROW, SECOND, CONTEXT])
    fig.update_xaxes(showgrid=False)
    return fig


# ---------------------------------------------------------------------------
# Data access: MySQL when it is available (local use), otherwise the CSV
# exports of the same dash_* tables in data/ (used for the online version)
# ---------------------------------------------------------------------------
import os, re
DATA_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data")


@st.cache_resource
def get_engine():
    c = st.secrets["mysql"]
    url = (f"mysql+pymysql://{c['user']}:{quote_plus(c['password'])}@{c.get('host', 'localhost')}:"
           f"{c.get('port', 3306)}/{c.get('database', 'heathrow_project')}?charset=utf8mb4")
    eng = create_engine(url, pool_pre_ping=True)
    with eng.connect() as conn:          # fail fast if MySQL is not reachable
        conn.execute(text("SELECT 1"))
    return eng


@st.cache_resource
def data_source() -> str:
    try:
        get_engine()
        return "mysql"
    except Exception:
        return "csv"


@st.cache_data(ttl=3600)
def q(query: str) -> pd.DataFrame:
    if data_source() == "mysql":
        with get_engine().connect() as conn:
            return pd.read_sql(text(query), conn)
    # CSV fallback: supports the simple "SELECT * FROM <table> [ORDER BY <col> [DESC]]" queries used below
    m = re.match(r"\s*SELECT \* FROM (\w+)(?: ORDER BY (\w+)( DESC)?)?\s*$", query, re.I)
    if not m:
        raise ValueError(f"CSV mode cannot run this query: {query}")
    df = pd.read_csv(os.path.join(DATA_DIR, f"{m.group(1)}.csv"))
    if m.group(2):
        df = df.sort_values(m.group(2), ascending=not m.group(3)).reset_index(drop=True)
    return df


try:
    kpi = q("SELECT * FROM dash_kpi").iloc[0]
except Exception as e:
    st.error("Could not read the dashboard data. Locally: check that MySQL is running, that "
             "sql/03_create_dashboard_tables.sql has been run, and the password in "
             ".streamlit/secrets.toml. Online: check that the data/ folder contains the dash_*.csv files."
             f"\n\nDetails: {e}")
    st.stop()

daily = q("SELECT * FROM dash_daily_lhr ORDER BY flight_date")
daily["flight_date"] = pd.to_datetime(daily["flight_date"])
num_cols = [c for c in daily.columns if c != "flight_date"]
daily[num_cols] = daily[num_cols].apply(pd.to_numeric, errors="coerce")
hub = q("SELECT * FROM dash_hub_daily")
hub["flight_date"] = pd.to_datetime(hub["flight_date"])


@st.cache_resource
def fit_model(df: pd.DataFrame):
    """Model 1 from the notebook: ATC delay per departure ~ utilisation + weather + calendar (OLS, HC3)."""
    d = df.dropna(subset=["atc_delay_per_dep"] + FEATURES)
    return smf.ols("atc_delay_per_dep ~ " + " + ".join(FEATURES), data=d).fit(cov_type="HC3"), d


model, model_data = fit_model(daily)

# ---------------------------------------------------------------------------
# Header + sidebar
# ---------------------------------------------------------------------------
# Heathrow-style look: deep purple title bar, lavender panels, compact headings
st.markdown(f"""
<style>
  [data-testid="stHeader"] {{ background: transparent; }}
  [data-testid="stMainBlockContainer"], .block-container {{ padding-top: 2.2rem; }}
  .lhr-bar {{ background: linear-gradient(100deg, {PURPLE_DARK} 0%, {HEATHROW} 100%); color: #fff;
             border-radius: 12px; padding: 18px 24px; margin-bottom: 14px;
             display: flex; justify-content: space-between; align-items: center; gap: 16px; flex-wrap: wrap; }}
  .lhr-title {{ font-size: 1.45rem; font-weight: 700; line-height: 1.25; margin: 0; }}
  .lhr-sub {{ font-size: 0.88rem; opacity: 0.85; margin-top: 4px; }}
  .lhr-chip {{ background: rgba(255,255,255,0.16); border: 1px solid rgba(255,255,255,0.35);
              border-radius: 999px; padding: 6px 14px; font-size: 0.85rem; white-space: nowrap; }}
  [data-testid="stSidebar"] {{ background: {LAVENDER}; border-right: 1px solid #e2dcef; }}
  [data-testid="stMetric"] {{ background: {LAVENDER}; border-left: 4px solid {HEATHROW};
                             border-radius: 8px; padding: 10px 14px; }}
  h3 {{ font-size: 1.3rem !important; color: {PURPLE_DARK}; }}
  h4 {{ color: {PURPLE_DARK}; }}
  [data-testid="stMetricLabel"] p {{ white-space: normal; overflow: visible; }}
  .stTabs [data-baseweb="tab-list"] {{ gap: 6px; border-bottom: 1px solid #e2dcef; }}
  .stTabs [data-baseweb="tab"] {{ padding: 6px 14px; border-radius: 8px 8px 0 0; }}
  .stTabs [aria-selected="true"] {{ background: {LAVENDER}; font-weight: 600; }}
</style>
""", unsafe_allow_html=True)

# ---- date filter: changes only take effect when the user presses "Apply" ----
dmin, dmax = daily["flight_date"].min().date(), daily["flight_date"].max().date()
if "applied_range" not in st.session_state:
    st.session_state["applied_range"] = (dmin, dmax)
    st.session_state["date_pick"] = (dmin, dmax)
    st.session_state["filter_msg"] = None


def apply_dates():
    pick = st.session_state["date_pick"]
    if isinstance(pick, (tuple, list)) and len(pick) == 2:
        st.session_state["applied_range"] = (pick[0], pick[1])
        st.session_state["filter_msg"] = ("ok", "Filter applied.")
    else:
        st.session_state["filter_msg"] = ("warn", "Pick both a start and an end date, then press Apply.")


def reset_dates():
    st.session_state["date_pick"] = (dmin, dmax)
    st.session_state["applied_range"] = (dmin, dmax)
    st.session_state["filter_msg"] = ("ok", "Filter reset to the full year.")


with st.sidebar:
    st.header("Filters")
    with st.form("date_filter", border=False):
        st.date_input("Date range", key="date_pick", min_value=dmin, max_value=dmax, format="DD/MM/YYYY")
        b1, b2 = st.columns(2)
        b1.form_submit_button("Apply", type="primary", on_click=apply_dates, use_container_width=True)
        b2.form_submit_button("Reset", on_click=reset_dates, use_container_width=True)
    msg = st.session_state.get("filter_msg")
    if msg:
        (st.success if msg[0] == "ok" else st.warning)(msg[1])
    a_from, a_to = st.session_state["applied_range"]
    st.markdown(f"**Showing:** {a_from:%d %b %Y} - {a_to:%d %b %Y}  \n"
                f"({(a_to - a_from).days + 1} days)")
    st.caption("The date range applies to the Capacity, Congestion and Benchmark tabs.")
    st.divider()
    st.caption("Data: OpenSky Network, UK CAA, EUROCONTROL, Meteostat, OurAirports, OpenFlights. "
               "Coursework dashboard - Balihar Singh Sohal.")

d_from, d_to = pd.Timestamp(a_from), pd.Timestamp(a_to)

st.markdown(f"""
<div class="lhr-bar">
  <div>
    <div class="lhr-title">✈️ Heathrow capacity &amp; delay dashboard</div>
    <div class="lhr-sub">Capacity, delays and the third-runway question · MySQL <b>heathrow_project</b> ·
      {kpi['raw_flights'] / 1e6:.1f}M raw → {kpi['clean_flights'] / 1e6:.1f}M clean flights ·
      OpenSky, UK CAA, EUROCONTROL, Meteostat (2022)</div>
  </div>
  <div class="lhr-chip">📅 {a_from:%d %b} - {a_to:%d %b %Y}</div>
</div>
""", unsafe_allow_html=True)

sel = daily[(daily["flight_date"] >= d_from) & (daily["flight_date"] <= d_to)]

tab_over, tab_cap, tab_delay, tab_cong, tab_bench, tab_sim = st.tabs(
    ["Overview", "Capacity", "Delays", "Congestion", "Benchmark", "Expansion simulator"])

# ---------------------------------------------------------------------------
# 1. Overview
# ---------------------------------------------------------------------------
with tab_over:
    per_runway = hub.groupby("airport_icao").apply(lambda d: d["movements"].mean() / d["runways"].iloc[0])
    others = per_runway.drop("EGLL").mean()
    airlines = q("SELECT * FROM dash_lhr_airlines ORDER BY flights DESC")
    ba_share = airlines.loc[airlines["airline_name"] == "British Airways", "flights"].sum() / airlines["flights"].sum()

    c1, c2, c3, c4, c5 = st.columns(5)
    c1.metric("Use of legal cap", f"{kpi['lhr_avg_util_pct']:.0f}%",
              help="Average daily movements / 1,315 (480,000 a year). In 2019 Heathrow used 99.96%.")
    c2.metric("Avg delay per flight", f"{kpi['lhr_avg_delay_min']:.0f} min", help="UK CAA, scheduled flights, 2022")
    c3.metric("Flights on time", f"{kpi['lhr_pct_on_time']:.0f}%", help="Within 15 minutes of schedule (CAA)")
    c4.metric("Flights per runway/day", f"{per_runway['EGLL']:.0f}",
              delta=f"{per_runway['EGLL'] / others:.1f}x other big hubs", delta_color="off")
    c5.metric("BA share of flights", f"{ba_share:.0%}", help="Share of Heathrow flights seen by OpenSky (BA + BA Shuttle)")

    st.markdown("#### What the data says")
    st.markdown(
        f"- **Heathrow is effectively full:** {kpi['lhr_avg_util_pct']:.0f}% of its cap even in a recovery year, "
        f"and 99.96% in 2019.\n"
        f"- **Busier days bring more delay:** each +10 points of utilisation adds "
        f"**{model.params['util_pct'] * 10:.2f} min** of air-traffic-control delay per departure "
        f"(p < 0.001), after allowing for weather and weekends.\n"
        f"- **Congestion shows in the air:** arrivals fly **{kpi['lhr_avg_extra_min']:.1f} extra minutes** on average "
        f"compared with an unimpeded flight on the same route.\n"
        f"- **A third runway buys time, not a permanent fix** - see the *Expansion simulator* tab.")

    st.markdown("#### Data pipeline")
    p1, p2, p3 = st.columns(3)
    p1.metric("Raw flights loaded", f"{int(kpi['raw_flights']):,}")
    p2.metric("Clean flights (3NF table)", f"{int(kpi['clean_flights']):,}")
    p3.metric("Heathrow flights captured", f"{int(kpi['lhr_flights_opensky']):,}")

# ---------------------------------------------------------------------------
# 2. Capacity
# ---------------------------------------------------------------------------
with tab_cap:
    st.subheader("How full is Heathrow?")
    s = sel.copy()
    s["7-day average"] = s["movements"].rolling(7, center=True, min_periods=3).mean()
    fig = go.Figure()
    fig.add_scatter(x=s["flight_date"], y=s["movements"], name="Daily movements", mode="lines",
                    line=dict(color=HEATHROW, width=1), opacity=0.35,
                    hovertemplate="%{x|%d %b %Y}<br>%{y:,} movements<extra></extra>")
    fig.add_scatter(x=s["flight_date"], y=s["7-day average"], name="7-day average", mode="lines",
                    line=dict(color=HEATHROW, width=3), hovertemplate="%{x|%d %b}<br>%{y:,.0f} (7-day avg)<extra></extra>")
    fig.add_hline(y=CAP_DAY, line_dash="dash", line_color="black",
                  annotation_text="Legal cap: 480,000 a year (1,315 a day)", annotation_position="top left")
    fig.update_yaxes(title="Flights per day (take-offs + landings)", rangemode="tozero")
    st.plotly_chart(style(fig), use_container_width=True)
    a, b, c = st.columns(3)
    a.metric("Average in selected period", f"{s['movements'].mean():,.0f} a day", f"{s['util_pct'].mean():.0f}% of cap", delta_color="off")
    b.metric("Busiest day", f"{s['movements'].max():,}", s.loc[s['movements'].idxmax(), 'flight_date'].strftime('%d %b %Y'), delta_color="off")
    c.metric("Days above 90% of cap", f"{(s['util_pct'] > 90).sum()}")

    st.subheader("Is it busy all day?")
    hourly = q("SELECT * FROM dash_hourly_lhr").set_index("local_hour").reindex(range(24), fill_value=0).reset_index()
    view = st.radio("Show", ["Arrivals + departures", "Departures", "Arrivals"], horizontal=True)
    col = {"Arrivals + departures": "avg_movements", "Departures": "avg_departures", "Arrivals": "avg_arrivals"}[view]
    hourly["pct_of_peak"] = hourly[col] / hourly[col].max() * 100
    fig = px.bar(hourly, x="local_hour", y="pct_of_peak",
                 color=np.where(hourly["pct_of_peak"] >= 80, "80%+ of peak", "below 80%"),
                 color_discrete_map={"80%+ of peak": HEATHROW, "below 80%": CONTEXT},
                 labels={"local_hour": "Hour of day (UK local time)", "pct_of_peak": "% of the busiest hour", "color": ""},
                 hover_data={col: ":.1f"})
    fig.add_hline(y=80, line_dash="dash", line_color="black")
    fig.update_xaxes(dtick=1)
    st.plotly_chart(style(fig, 380), use_container_width=True)
    st.caption(f"Heathrow runs at 80%+ of its busiest hour for **{(hourly['pct_of_peak'] >= 80).sum()} hours a day**. "
               "Source: OpenSky Network, Mar-Dec 2022 (shares, so OpenSky's ~85% coverage doesn't matter).")

# ---------------------------------------------------------------------------
# 3. Delays (official CAA punctuality)
# ---------------------------------------------------------------------------
with tab_delay:
    st.subheader("Official punctuality (UK CAA, scheduled flights)")
    caa = q("SELECT * FROM dash_caa_monthly ORDER BY reporting_month")
    caa["reporting_month"] = pd.to_datetime(caa["reporting_month"])
    caa["Direction"] = caa["arrival_departure"].map({"A": "Arrivals", "D": "Departures"})
    measure = st.radio("Measure", ["Average delay (minutes)", "On time (%)", "Cancelled (%)"], horizontal=True)
    mcol = {"Average delay (minutes)": "avg_delay_min", "On time (%)": "pct_on_time", "Cancelled (%)": "pct_cancelled"}[measure]
    fig = px.line(caa, x="reporting_month", y=mcol, color="Direction", markers=True,
                  color_discrete_map={"Departures": HEATHROW, "Arrivals": SECOND},
                  labels={"reporting_month": "", mcol: measure})
    fig.add_vrect(x0="2022-07-12", x1="2022-10-29", fillcolor=CONTEXT, opacity=0.15, line_width=0,
                  annotation_text="Summer passenger cap", annotation_position="top left")
    fig.update_yaxes(rangemode="tozero")
    st.plotly_chart(style(fig), use_container_width=True)

    st.subheader("Airline punctuality at Heathrow")
    al = q("SELECT * FROM dash_caa_airline")
    al["reporting_month"] = pd.to_datetime(al["reporting_month"])
    totals = (al.groupby("airline_name")
                .apply(lambda d: pd.Series({"flights": d["flights"].sum(),
                                            "avg_delay_min": (d["avg_delay_min"] * d["flights"]).sum() / d["flights"].sum(),
                                            "pct_on_time": (d["pct_on_time"] * d["flights"]).sum() / d["flights"].sum()}))
                .sort_values("flights", ascending=False))
    default = list(totals.index[:5])
    chosen = st.multiselect("Airlines (largest first)", list(totals.index), default=default)
    left, right = st.columns([3, 2])
    if chosen:
        al_m = (al[al["airline_name"].isin(chosen)]
                .groupby(["airline_name", "reporting_month"])
                .apply(lambda d: (d["avg_delay_min"] * d["flights"]).sum() / d["flights"].sum())
                .rename("avg_delay_min").reset_index())
        fig = px.line(al_m, x="reporting_month", y="avg_delay_min", color="airline_name", markers=True,
                      labels={"reporting_month": "", "avg_delay_min": "Average delay (minutes)", "airline_name": "Airline"})
        left.plotly_chart(style(fig, 380), use_container_width=True)
    right.dataframe(totals.head(15).rename(columns={"flights": "Flights", "avg_delay_min": "Avg delay (min)",
                                                    "pct_on_time": "On time %"}).round(1),
                    use_container_width=True)

# ---------------------------------------------------------------------------
# 4. Congestion
# ---------------------------------------------------------------------------
with tab_cong:
    st.subheader("Busier days bring more air-traffic-control delay")
    s = sel.dropna(subset=["atc_delay_per_dep"])
    wx = st.selectbox("Weather filter", ["All days", "Dry and calm only (no rain, wind < 18 km/h)",
                                         "Bad weather only (rain >= 5 mm or wind >= 25 km/h)"])
    if wx.startswith("Dry"):
        s = s[(s["rain_mm"] == 0) & (s["wind_kmh"] < 18)]
    elif wx.startswith("Bad"):
        s = s[(s["rain_mm"] >= 5) | (s["wind_kmh"] >= 25)]
    if len(s) > 5:
        r = s["util_pct"].corr(s["atc_delay_per_dep"])
        fig = px.scatter(s, x="util_pct", y="atc_delay_per_dep", trendline="ols",
                         trendline_color_override="black", color_discrete_sequence=[HEATHROW],
                         hover_data={"flight_date": "|%d %b %Y", "rain_mm": True, "wind_kmh": True},
                         labels={"util_pct": "Utilisation that day (% of the daily cap)",
                                 "atc_delay_per_dep": "ATC delay per departure (min)"})
        fig.update_traces(marker=dict(size=8, opacity=0.6, line=dict(color="white", width=1)), selector=dict(mode="markers"))
        st.plotly_chart(style(fig), use_container_width=True)
        st.caption(f"{len(s)} days, correlation r = {r:.2f}. Source: EUROCONTROL (airline-reported departures) + Meteostat.")
    else:
        st.info("Not enough days in this selection.")

    st.subheader("Extra flying time per arrival, by hour")
    ex = q("SELECT * FROM dash_extra_by_hour ORDER BY local_hour")
    ex = ex[ex["arrivals"] >= 200]
    fig = px.bar(ex, x="local_hour", y="avg_extra_min", color_discrete_sequence=[HEATHROW],
                 hover_data={"pct_over_10_min": True, "arrivals": ":,"},
                 labels={"local_hour": "Arrival hour (UK local time)", "avg_extra_min": "Extra minutes vs unimpeded",
                         "pct_over_10_min": "% of arrivals >10 min extra", "arrivals": "Arrivals measured"})
    fig.add_hline(y=float(kpi["lhr_avg_extra_min"]), line_dash="dash", line_color="black",
                  annotation_text=f"average {kpi['lhr_avg_extra_min']:.1f} min")
    fig.update_xaxes(dtick=1)
    st.plotly_chart(style(fig, 380), use_container_width=True)
    st.caption("Extra time = flight duration minus the route's ~10th-percentile (unimpeded) duration: mostly circling "
               "in holding stacks, plus taxiing. Source: OpenSky Network, Mar-Dec 2022.")

# ---------------------------------------------------------------------------
# 5. Benchmark
# ---------------------------------------------------------------------------
with tab_bench:
    st.subheader("How hard does Heathrow work its runways?")
    names = sorted(hub["hub_name"].unique())
    pick = st.multiselect("Hubs", names, default=names)
    h = hub[(hub["hub_name"].isin(pick)) & (hub["flight_date"] >= d_from) & (hub["flight_date"] <= d_to)]
    if len(h):
        b = (h.groupby(["hub_name", "runways"], as_index=False)
              .agg(movements_per_day=("movements", "mean"), atc_delay_per_dep=("atc_delay_per_dep", "mean")))
        b["per_runway"] = b["movements_per_day"] / b["runways"]
        b["label"] = b["hub_name"] + " (" + b["runways"].astype(str) + " runways)"
        b = b.sort_values("per_runway")
        fig = px.bar(b, x="per_runway", y="label", orientation="h", text=b["per_runway"].round(0),
                     color=np.where(b["hub_name"] == "London Heathrow", "Heathrow", "Other hubs"),
                     color_discrete_map={"Heathrow": HEATHROW, "Other hubs": CONTEXT},
                     hover_data={"movements_per_day": ":,.0f", "atc_delay_per_dep": ":.2f"},
                     labels={"per_runway": "Average flights per runway per day", "label": "", "color": "",
                             "movements_per_day": "Flights per day", "atc_delay_per_dep": "ATC delay/departure (min)"})
        st.plotly_chart(style(fig, 380), use_container_width=True)
        st.dataframe(b[["hub_name", "runways", "movements_per_day", "per_runway", "atc_delay_per_dep"]]
                     .rename(columns={"hub_name": "Hub", "runways": "Runways", "movements_per_day": "Flights/day",
                                      "per_runway": "Flights/runway/day", "atc_delay_per_dep": "ATC delay/dep (min)"})
                     .round(2), hide_index=True, use_container_width=True)
    st.caption("Source: EUROCONTROL 2022 (IFR departures x 2). Runway counts: Heathrow 2, Amsterdam 6, Paris CDG 4, Frankfurt 4, Madrid 4.")

# ---------------------------------------------------------------------------
# 6. Expansion simulator (uses the regression, Model 1)
# ---------------------------------------------------------------------------
with tab_sim:
    st.subheader("Expansion simulator")
    st.caption("Illustrative scenario, not a forecast. Demand starts at the 2019 level (479,811 movements, CAA). "
               "Predicted delay comes from Model 1 (linear regression on 2022 daily data).")
    c1, c2, c3 = st.columns(3)
    growth = c1.slider("Annual demand growth", 0.0, 4.0, 2.5, 0.1, format="%.1f%%") / 100
    open_year = c2.slider("Third runway opens in", 2030, 2045, 2035)
    cap_new = c3.slider("Capacity with third runway (movements/year)", 600_000, 800_000, 756_000, 6_000, format="%d")

    years = np.arange(2026, 2051)
    demand = BASE_2019 * (1 + growth) ** (years - 2026)
    cap_with = np.where(years >= open_year, cap_new, CAP_YEAR)
    sim = pd.DataFrame({"year": years, "demand": demand,
                        "without": demand / CAP_YEAR * 100, "with": demand / cap_with * 100})
    typical = {"rain_mm": model_data["rain_mm"].mean(), "wind_kmh": model_data["wind_kmh"].mean(),
               "weekend": 2 / 7, "summer_cap": 0}
    for case, cap in [("without", np.full(len(years), CAP_YEAR)), ("with", cap_with)]:
        util = np.minimum(demand, cap) / cap * 100
        sim[f"delay_{case}"] = model.predict(pd.DataFrame({"util_pct": util, **typical}))
        sim[f"unmet_{case}"] = np.maximum(demand - cap, 0)

    after = sim[sim["year"] >= open_year]
    full95 = after.loc[after["with"] >= 95, "year"].min()
    over = after.loc[after["with"] >= 100, "year"].min()
    k1, k2, k3, k4 = st.columns(4)
    k1.metric("Demand vs capacity when it opens", f"{after['with'].iloc[0]:.0f}%",
              f"{after['without'].iloc[0]:.0f}% without", delta_color="off")
    k2.metric("Near-full again (95%)", "after 2050" if pd.isna(full95) else int(full95))
    k3.metric("Overrun (100%)", "after 2050" if pd.isna(over) else int(over))
    k4.metric(f"Unmet flights in {open_year} (no runway)",
              f"{sim.loc[sim['year'] == open_year, 'unmet_without'].iloc[0]:,.0f}")

    left, right = st.columns(2)
    left.markdown("**Demand vs capacity**")
    fig = go.Figure()
    fig.add_scatter(x=sim["year"], y=sim["without"], name="Without third runway", line=dict(color=CONTEXT, width=3))
    fig.add_scatter(x=after["year"], y=after["with"], name="With third runway", line=dict(color=HEATHROW, width=3))
    fig.add_hline(y=100, line_dash="dash", line_color="black", annotation_text="capacity")
    fig.add_vline(x=open_year, line_dash="dot", line_color=CONTEXT)
    fig.update_yaxes(title="Demand as % of runway capacity", ticksuffix="%")
    left.plotly_chart(style(fig, 400), use_container_width=True)

    right.markdown("**Predicted delay (Model 1)**")
    fig = go.Figure()
    fig.add_scatter(x=sim["year"], y=sim["delay_without"], name="Without third runway", line=dict(color=CONTEXT, width=3))
    fig.add_scatter(x=after["year"], y=after["delay_with"], name="With third runway", line=dict(color=HEATHROW, width=3))
    fig.add_hline(y=model_data["atc_delay_per_dep"].mean(), line_dash="dash", line_color="black", annotation_text="2022 average")
    fig.update_yaxes(title="Predicted ATC delay per departure (min)")
    right.plotly_chart(style(fig, 400), use_container_width=True)

    with st.expander("Model details and limitations"):
        coef = pd.DataFrame({"effect": model.params, "p-value": model.pvalues}).round(4)
        st.dataframe(coef, use_container_width=True)
        st.markdown(
            f"- OLS with robust (HC3) errors on {int(model.nobs)} days; R² = {model.rsquared:.2f}.\n"
            f"- Utilisation in 2022 ranged up to {model_data['util_pct'].max():.0f}% of the cap; predictions above that "
            "(including 100% without a runway) are **extrapolation**.\n"
            "- Assumes the delay-utilisation relationship seen with 2 runways also holds with 3, and that flights "
            "above capacity simply can't operate (unmet demand).\n"
            "- ATC delay covers only airline-reported departures (~30% at Heathrow); other delay causes are not modelled.")
