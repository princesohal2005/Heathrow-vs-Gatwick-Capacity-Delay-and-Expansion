-- =====================================================================
-- STEP 4b: DASHBOARD (REPORTING) LAYER
-- Pre-aggregated summary tables built from the clean 3NF tables, so the
-- web dashboard loads in seconds instead of scanning 17 million flights.
--
-- Run the whole script in MySQL Workbench (lightning bolt) AFTER Steps 1-4.
-- Takes a few minutes. Safe to re-run (drops and rebuilds the dash_* tables only).
--
-- Local time: UK clocks were on BST (UTC+1) from 27 Mar 2022 01:00 UTC to
-- 30 Oct 2022 01:00 UTC. The flight data covers Mar-Dec 2022, so local time is
-- calculated with that rule (no time-zone tables needed in MySQL).
-- =====================================================================
USE heathrow_project;

DROP TABLE IF EXISTS dash_daily_lhr, dash_hourly_lhr, dash_extra_by_hour, dash_caa_monthly,
                     dash_caa_airline, dash_hub_daily, dash_lhr_airlines, dash_kpi;

-- ---------------------------------------------------------------------
-- 1. Heathrow arrivals with 'extra flying time' (helper table)
--    unimpeded time per origin = ~10th percentile of that route's durations
--    extra_min = duration - unimpeded, kept between 0 and 120 minutes
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS tmp_lhr_arrivals;
CREATE TABLE tmp_lhr_arrivals AS
SELECT f.flight_id,
       f.origin_icao,
       f.lastseen + INTERVAL (CASE WHEN f.lastseen >= '2022-03-27 01:00:00'
                                    AND f.lastseen <  '2022-10-30 01:00:00' THEN 1 ELSE 0 END) HOUR AS lastseen_local,
       f.duration_min
FROM flight f
WHERE f.destination_icao = 'EGLL';

DROP TABLE IF EXISTS tmp_route_unimpeded;
CREATE TABLE tmp_route_unimpeded AS
SELECT origin_icao, MIN(duration_min) AS unimpeded_min, MAX(n) AS route_flights
FROM (
    SELECT origin_icao, duration_min,
           PERCENT_RANK() OVER (PARTITION BY origin_icao ORDER BY duration_min) AS pr,
           COUNT(*)       OVER (PARTITION BY origin_icao)                       AS n
    FROM tmp_lhr_arrivals
) ranked
WHERE pr >= 0.10 AND n >= 30
GROUP BY origin_icao;

DROP TABLE IF EXISTS tmp_lhr_extra;
CREATE TABLE tmp_lhr_extra AS
SELECT a.flight_id, a.lastseen_local,
       LEAST(GREATEST(a.duration_min - r.unimpeded_min, 0), 120) AS extra_min
FROM tmp_lhr_arrivals a
JOIN tmp_route_unimpeded r ON r.origin_icao = a.origin_icao;

-- ---------------------------------------------------------------------
-- 2. dash_daily_lhr: one row per day - official volume, ATC delay, weather,
--    calendar flags, and OpenSky extra flying time (the regression table)
-- ---------------------------------------------------------------------
CREATE TABLE dash_daily_lhr AS
SELECT a.flight_date,
       a.departures * 2                                              AS movements,
       ROUND(a.departures * 2 / (480000 / 365) * 100, 2)             AS util_pct,
       a.departures_airline,
       CASE WHEN a.departures_airline >= 20
            THEN ROUND(a.atc_delay_airline_min / a.departures_airline, 4) END AS atc_delay_per_dep,
       w.rain_mm, w.wind_kmh, w.gust_kmh, w.tavg_c,
       CASE WHEN DAYOFWEEK(a.flight_date) IN (1, 7) THEN 1 ELSE 0 END AS weekend,
       CASE WHEN a.flight_date BETWEEN '2022-07-12' AND '2022-10-29' THEN 1 ELSE 0 END AS summer_cap,
       e.extra_min_per_arrival,
       e.arrivals_measured
FROM atc_delay_daily a
LEFT JOIN weather_daily w ON w.weather_date = a.flight_date AND w.airport_icao = 'EGLL'
LEFT JOIN (SELECT DATE(lastseen_local) AS d, ROUND(AVG(extra_min), 3) AS extra_min_per_arrival,
                  COUNT(*) AS arrivals_measured
           FROM tmp_lhr_extra GROUP BY DATE(lastseen_local)) e ON e.d = a.flight_date
WHERE a.airport_icao = 'EGLL' AND a.departures IS NOT NULL;
ALTER TABLE dash_daily_lhr ADD PRIMARY KEY (flight_date);

-- ---------------------------------------------------------------------
-- 3. dash_hourly_lhr: average Heathrow flights per local hour (OpenSky)
-- ---------------------------------------------------------------------
CREATE TABLE dash_hourly_lhr AS
SELECT h.local_hour,
       ROUND(SUM(h.departures) / d.n_days, 2) AS avg_departures,
       ROUND(SUM(h.arrivals)   / d.n_days, 2) AS avg_arrivals,
       ROUND((SUM(h.departures) + SUM(h.arrivals)) / d.n_days, 2) AS avg_movements
FROM (
    SELECT HOUR(firstseen + INTERVAL (CASE WHEN firstseen >= '2022-03-27 01:00:00'
                                            AND firstseen <  '2022-10-30 01:00:00' THEN 1 ELSE 0 END) HOUR) AS local_hour,
           COUNT(*) AS departures, 0 AS arrivals
    FROM flight WHERE origin_icao = 'EGLL' GROUP BY local_hour
    UNION ALL
    SELECT HOUR(lastseen_local) AS local_hour, 0, COUNT(*)
    FROM tmp_lhr_arrivals GROUP BY local_hour
) h
CROSS JOIN (SELECT COUNT(DISTINCT flight_date) AS n_days FROM flight WHERE origin_icao = 'EGLL') d
GROUP BY h.local_hour, d.n_days;

-- ---------------------------------------------------------------------
-- 4. dash_extra_by_hour: average extra flying time per arrival, by local hour
-- ---------------------------------------------------------------------
CREATE TABLE dash_extra_by_hour AS
SELECT HOUR(lastseen_local) AS local_hour,
       ROUND(AVG(extra_min), 2) AS avg_extra_min,
       ROUND(AVG(extra_min > 10) * 100, 1) AS pct_over_10_min,
       COUNT(*) AS arrivals
FROM tmp_lhr_extra
GROUP BY local_hour;

-- ---------------------------------------------------------------------
-- 5. dash_caa_monthly: official CAA punctuality, Heathrow, scheduled flights, by month
-- ---------------------------------------------------------------------
CREATE TABLE dash_caa_monthly AS
SELECT reporting_month, arrival_departure,
       SUM(flights_matched)                                             AS flights,
       ROUND(SUM(avg_delay_min * flights_matched) / SUM(flights_matched), 2) AS avg_delay_min,
       ROUND(SUM(pct_on_time  * flights_matched) / SUM(flights_matched), 2) AS pct_on_time,
       ROUND(SUM(flights_cancelled) / (SUM(flights_matched) + SUM(flights_cancelled)) * 100, 2) AS pct_cancelled
FROM caa_punctuality
WHERE airport_icao = 'EGLL' AND scheduled_charter = 'S' AND flights_matched > 0
GROUP BY reporting_month, arrival_departure;

-- ---------------------------------------------------------------------
-- 6. dash_caa_airline: CAA punctuality by airline and month (for the airline picker)
-- ---------------------------------------------------------------------
CREATE TABLE dash_caa_airline AS
SELECT airline_name, reporting_month, arrival_departure,
       SUM(flights_matched)                                             AS flights,
       ROUND(SUM(avg_delay_min * flights_matched) / SUM(flights_matched), 2) AS avg_delay_min,
       ROUND(SUM(pct_on_time  * flights_matched) / SUM(flights_matched), 2) AS pct_on_time
FROM caa_punctuality
WHERE airport_icao = 'EGLL' AND scheduled_charter = 'S' AND flights_matched > 0
GROUP BY airline_name, reporting_month, arrival_departure;

-- ---------------------------------------------------------------------
-- 7. dash_hub_daily: daily movements for Heathrow and the benchmark hubs
-- ---------------------------------------------------------------------
CREATE TABLE dash_hub_daily AS
SELECT a.airport_icao,
       CASE a.airport_icao WHEN 'EGLL' THEN 'London Heathrow' WHEN 'EHAM' THEN 'Amsterdam'
                           WHEN 'LFPG' THEN 'Paris CDG' WHEN 'EDDF' THEN 'Frankfurt'
                           WHEN 'LEMD' THEN 'Madrid' END                AS hub_name,
       CASE a.airport_icao WHEN 'EGLL' THEN 2 WHEN 'EHAM' THEN 6 ELSE 4 END AS runways,
       a.flight_date,
       a.departures * 2 AS movements,
       CASE WHEN a.departures_airline >= 20
            THEN ROUND(a.atc_delay_airline_min / a.departures_airline, 4) END AS atc_delay_per_dep
FROM atc_delay_daily a
WHERE a.airport_icao IN ('EGLL', 'EHAM', 'LFPG', 'EDDF', 'LEMD') AND a.departures IS NOT NULL;

-- ---------------------------------------------------------------------
-- 8. dash_lhr_airlines: Heathrow flights by airline (BA Shuttle 'SHT' counted as BA)
-- ---------------------------------------------------------------------
CREATE TABLE dash_lhr_airlines AS
SELECT COALESCE(al.airline_name, 'Unknown / not an airline callsign') AS airline_name,
       COUNT(*) AS flights
FROM flight f
LEFT JOIN airline al ON al.airline_icao = CASE WHEN f.airline_icao = 'SHT' THEN 'BAW' ELSE f.airline_icao END
WHERE f.origin_icao = 'EGLL' OR f.destination_icao = 'EGLL'
GROUP BY COALESCE(al.airline_name, 'Unknown / not an airline callsign');

-- ---------------------------------------------------------------------
-- 9. dash_kpi: headline numbers for the Overview tab
-- ---------------------------------------------------------------------
CREATE TABLE dash_kpi AS
SELECT
  (SELECT COUNT(*) FROM raw_opensky)                                            AS raw_flights,
  (SELECT COUNT(*) FROM flight)                                                 AS clean_flights,
  (SELECT COUNT(*) FROM flight WHERE origin_icao = 'EGLL' OR destination_icao = 'EGLL') AS lhr_flights_opensky,
  (SELECT ROUND(AVG(util_pct), 1) FROM dash_daily_lhr WHERE flight_date >= '2022-03-01') AS lhr_avg_util_pct,
  (SELECT ROUND(SUM(avg_delay_min * flights) / SUM(flights), 1) FROM dash_caa_monthly)     AS lhr_avg_delay_min,
  (SELECT ROUND(SUM(pct_on_time * flights) / SUM(flights), 1) FROM dash_caa_monthly)       AS lhr_pct_on_time,
  (SELECT ROUND(AVG(extra_min), 1) FROM tmp_lhr_extra)                          AS lhr_avg_extra_min;

-- the helper tables are no longer needed
DROP TABLE tmp_lhr_arrivals, tmp_route_unimpeded, tmp_lhr_extra;

-- Check
SELECT 'dash_daily_lhr' AS table_name, COUNT(*) AS row_count FROM dash_daily_lhr
UNION ALL SELECT 'dash_hourly_lhr', COUNT(*) FROM dash_hourly_lhr
UNION ALL SELECT 'dash_extra_by_hour', COUNT(*) FROM dash_extra_by_hour
UNION ALL SELECT 'dash_caa_monthly', COUNT(*) FROM dash_caa_monthly
UNION ALL SELECT 'dash_caa_airline', COUNT(*) FROM dash_caa_airline
UNION ALL SELECT 'dash_hub_daily', COUNT(*) FROM dash_hub_daily
UNION ALL SELECT 'dash_lhr_airlines', COUNT(*) FROM dash_lhr_airlines
UNION ALL SELECT 'dash_kpi', COUNT(*) FROM dash_kpi;
