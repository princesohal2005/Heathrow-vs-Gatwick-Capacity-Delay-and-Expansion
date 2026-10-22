-- =====================================================================
-- STEP 1a: CREATE THE RAW TABLES (schema only - no data yet)
-- Project: Heathrow capacity, delays and the third-runway debate
--
-- Run this whole script in MySQL Workbench (lightning bolt).
-- It creates the database heathrow_project with 8 EMPTY raw tables.
-- The data is loaded afterwards by the Step 1b cell in the notebook.
--
-- Design choice: every column is VARCHAR (text). The raw layer keeps the
-- data exactly as it arrives in the files - including blanks, odd codes
-- and bad values - so that ALL cleaning and type conversion is done
-- (and documented) in pandas in Step 2.
-- =====================================================================

-- Lets the notebook bulk-load files with LOAD DATA LOCAL INFILE (needs root; resets when MySQL restarts)
SET GLOBAL local_infile = 1;

DROP DATABASE IF EXISTS heathrow_project;
CREATE DATABASE heathrow_project CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE heathrow_project;

-- ---------------------------------------------------------------------
-- 1. OpenSky Network flight lists, Mar-Dec 2022 (10 files, ~30.2 million rows)
--    One row per flight seen by OpenSky's receivers.
-- ---------------------------------------------------------------------
CREATE TABLE raw_opensky (
    id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,   -- row number, lets pandas read in chunks
    source_month  CHAR(6)       NOT NULL,                    -- which monthly file the row came from (e.g. 202207)
    callsign      VARCHAR(20),
    number        VARCHAR(20),
    icao24        VARCHAR(20),    -- aircraft transponder ID
    registration  VARCHAR(40),
    typecode      VARCHAR(40),    -- aircraft type, e.g. A320
    origin        VARCHAR(20),    -- departure airport ICAO code, e.g. EGLL
    destination   VARCHAR(20),    -- arrival airport ICAO code
    firstseen     VARCHAR(30),    -- first time seen (UTC)
    lastseen      VARCHAR(30),    -- last time seen (UTC)
    day           VARCHAR(30),
    latitude_1    VARCHAR(30), longitude_1 VARCHAR(30), altitude_1 VARCHAR(30),   -- first-seen position
    latitude_2    VARCHAR(30), longitude_2 VARCHAR(30), altitude_2 VARCHAR(30),   -- last-seen position
    PRIMARY KEY (id),
    INDEX idx_source_month (source_month)
);

-- ---------------------------------------------------------------------
-- 2. UK CAA punctuality statistics, Jan-Dec 2022 (12 monthly files)
--    One row per airport / route / airline / month / arrival-or-departure.
-- ---------------------------------------------------------------------
CREATE TABLE raw_caa (
    id                         INT UNSIGNED NOT NULL AUTO_INCREMENT,
    run_date                   VARCHAR(30),
    reporting_period           VARCHAR(10),
    reporting_airport          VARCHAR(100),
    origin_destination_country VARCHAR(100),
    origin_destination         VARCHAR(100),
    airline_name               VARCHAR(150),
    arrival_departure          VARCHAR(5),
    scheduled_charter          VARCHAR(5),
    number_flights_matched     VARCHAR(20),
    actual_flights_unmatched   VARCHAR(20),
    number_flights_cancelled   VARCHAR(20),
    flights_more_than_15_minutes_early_percent          VARCHAR(20),
    flights_15_minutes_early_to_1_minute_early_percent  VARCHAR(20),
    flights_0_to_15_minutes_late_percent                VARCHAR(20),
    flights_between_16_and_30_minutes_late_percent      VARCHAR(20),
    flights_between_31_and_60_minutes_late_percent      VARCHAR(20),
    flights_between_61_and_120_minutes_late_percent     VARCHAR(20),
    flights_between_121_and_180_minutes_late_percent    VARCHAR(20),
    flights_between_181_and_360_minutes_late_percent    VARCHAR(20),
    flights_more_than_360_minutes_late_percent          VARCHAR(20),
    flights_unmatched_percent  VARCHAR(20),
    flights_cancelled_percent  VARCHAR(20),
    average_delay_mins         VARCHAR(20),
    previous_year_month_flights_matched                VARCHAR(20),
    previous_year_month_early_to_15_mins_late_percent  VARCHAR(20),
    previous_year_month_average_delay                  VARCHAR(20),
    PRIMARY KEY (id)
);

-- ---------------------------------------------------------------------
-- 3. EUROCONTROL daily IFR departures and ATC pre-departure delay, 2022
--    One row per airport per day (Heathrow + the benchmark hubs + others).
-- ---------------------------------------------------------------------
CREATE TABLE raw_eurocontrol (
    id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
    YEAR          VARCHAR(10),
    MONTH_NUM     VARCHAR(10),
    MONTH_MON     VARCHAR(10),
    FLT_DATE      VARCHAR(20),
    APT_ICAO      VARCHAR(10),
    APT_NAME      VARCHAR(150),
    STATE_NAME    VARCHAR(100),
    FLT_DEP_1     VARCHAR(20),    -- IFR departures (Network Manager)
    FLT_DEP_IFR_2 VARCHAR(20),    -- IFR departures (airport-reported)
    DLY_ATC_PRE_2 VARCHAR(20),    -- ATC pre-departure delay, minutes (airport-reported)
    FLT_DEP_3     VARCHAR(20),    -- departures (airline-reported)
    DLY_ATC_PRE_3 VARCHAR(20),    -- ATC pre-departure delay, minutes (airline-reported)
    PRIMARY KEY (id)
);

-- ---------------------------------------------------------------------
-- 4. OpenSky aircraft database, November 2022 snapshot
--    One row per aircraft transponder (icao24).
-- ---------------------------------------------------------------------
CREATE TABLE raw_aircraft (
    id                  INT UNSIGNED NOT NULL AUTO_INCREMENT,
    icao24              VARCHAR(20),
    registration        VARCHAR(60),
    manufacturericao    VARCHAR(100),
    manufacturername    VARCHAR(200),
    model               VARCHAR(200),
    typecode            VARCHAR(60),
    serialnumber        VARCHAR(100),
    linenumber          VARCHAR(100),
    icaoaircrafttype    VARCHAR(20),
    operator            VARCHAR(255),
    operatorcallsign    VARCHAR(100),
    operatoricao        VARCHAR(20),
    operatoriata        VARCHAR(20),
    owner               VARCHAR(255),
    categorydescription VARCHAR(255),
    PRIMARY KEY (id)
);

-- ---------------------------------------------------------------------
-- 5. Meteostat daily weather, Heathrow station 03772, 2022 (365 rows)
--    The *_source columns say which weather service supplied each value.
-- ---------------------------------------------------------------------
CREATE TABLE raw_weather_daily (
    id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    year        VARCHAR(10),  month VARCHAR(10),  day VARCHAR(10),
    temp        VARCHAR(20),  temp_source VARCHAR(100),   -- average temperature (C)
    tmin        VARCHAR(20),  tmin_source VARCHAR(100),   -- minimum temperature (C)
    tmax        VARCHAR(20),  tmax_source VARCHAR(100),   -- maximum temperature (C)
    rhum        VARCHAR(20),  rhum_source VARCHAR(100),   -- relative humidity (%)
    prcp        VARCHAR(20),  prcp_source VARCHAR(100),   -- precipitation (mm)
    snwd        VARCHAR(20),  snwd_source VARCHAR(100),   -- snow depth (mm)
    wspd        VARCHAR(20),  wspd_source VARCHAR(100),   -- average wind speed (km/h)
    wpgt        VARCHAR(20),  wpgt_source VARCHAR(100),   -- peak wind gust (km/h)
    pres        VARCHAR(20),  pres_source VARCHAR(100),   -- air pressure (hPa)
    tsun        VARCHAR(20),  tsun_source VARCHAR(100),   -- sunshine
    cldc        VARCHAR(20),  cldc_source VARCHAR(100),   -- cloud cover
    PRIMARY KEY (id)
);

-- ---------------------------------------------------------------------
-- 6-8. Lookup files: codes -> names (OurAirports and OpenFlights)
-- ---------------------------------------------------------------------
CREATE TABLE raw_airports (
    id                VARCHAR(20),
    ident             VARCHAR(20),    -- airport code, e.g. EGLL
    type              VARCHAR(40),
    name              VARCHAR(255),
    latitude_deg      VARCHAR(30),
    longitude_deg     VARCHAR(30),
    elevation_ft      VARCHAR(20),
    continent         VARCHAR(10),
    iso_country       VARCHAR(10),
    iso_region        VARCHAR(20),
    municipality      VARCHAR(150),
    scheduled_service VARCHAR(10),
    icao_code         VARCHAR(10),
    iata_code         VARCHAR(10),
    gps_code          VARCHAR(20),
    local_code        VARCHAR(20),
    home_link         VARCHAR(500),
    wikipedia_link    VARCHAR(500),
    keywords          VARCHAR(1000)
);

CREATE TABLE raw_countries (
    id             VARCHAR(20),
    code           VARCHAR(10),    -- e.g. GB
    name           VARCHAR(150),
    continent      VARCHAR(10),
    wikipedia_link VARCHAR(500),
    keywords       VARCHAR(1000)
);

CREATE TABLE raw_airlines (
    id       VARCHAR(20),
    name     VARCHAR(255),
    alias    VARCHAR(255),
    iata     VARCHAR(20),
    icao     VARCHAR(20),     -- airline code, e.g. BAW
    callsign VARCHAR(150),
    country  VARCHAR(150),
    active   VARCHAR(5)
);

-- Check: should list the 8 raw tables
SHOW TABLES;
