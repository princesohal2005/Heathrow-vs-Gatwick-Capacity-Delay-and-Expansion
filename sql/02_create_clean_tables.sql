-- =====================================================================
-- STEP 2a: CREATE THE CLEAN, NORMALISED (3NF) TABLES
-- Project: Heathrow capacity, delays and the third-runway debate
--
-- Run this whole script in MySQL Workbench (lightning bolt) AFTER Step 1.
-- It adds 11 empty, properly typed tables to heathrow_project, next to the
-- raw_* tables (which are left untouched). The Step 2 notebook cells fill them.
-- Safe to re-run: it drops only the clean tables, never the raw ones.
--
-- Normalisation summary (for the report):
--  1NF  every value atomic, every table has a primary key; the repeating
--       position group (latitude_1/longitude_1/altitude_1, ..._2) moved
--       into flight_position (one row per position).
--  2NF  flight_position has a composite key (flight_id, position_type);
--       flight details depend on flight_id only, so they stay in flight.
--  3NF  transitive dependencies removed:
--       flight -> icao24 -> registration/model/operator  => aircraft
--       aircraft -> typecode -> manufacturer/category     => aircraft_type
--       flight -> airline_icao -> airline name/country    => airline
--       flight -> airport code -> name/city/country       => airport
--       airport/airline -> country_code -> country name   => country
-- =====================================================================

USE heathrow_project;

-- drop in reverse dependency order so foreign keys don't block it
DROP TABLE IF EXISTS cleaning_log, weather_daily, atc_delay_daily, caa_punctuality,
                     flight_position, flight, aircraft, aircraft_type, airline, airport, country;

-- ---------------------------------------------------------------------
-- Reference tables
-- ---------------------------------------------------------------------
CREATE TABLE country (
    country_code  CHAR(2)       NOT NULL,
    country_name  VARCHAR(150)  NOT NULL,
    continent     CHAR(2)       NULL,
    PRIMARY KEY (country_code)
);

CREATE TABLE airport (
    airport_icao  VARCHAR(10)   NOT NULL,          -- e.g. EGLL
    airport_name  VARCHAR(255)  NOT NULL,          -- e.g. London Heathrow Airport
    airport_type  VARCHAR(40)   NULL,
    city          VARCHAR(150)  NULL,
    country_code  CHAR(2)       NULL,
    latitude      DECIMAL(9,6)  NULL,
    longitude     DECIMAL(9,6)  NULL,
    iata_code     VARCHAR(3)    NULL,              -- e.g. LHR
    PRIMARY KEY (airport_icao),
    CONSTRAINT fk_airport_country FOREIGN KEY (country_code) REFERENCES country (country_code)
);

CREATE TABLE airline (
    airline_icao   CHAR(3)       NOT NULL,         -- e.g. BAW
    airline_name   VARCHAR(255)  NOT NULL,         -- e.g. British Airways
    iata_code      VARCHAR(3)    NULL,             -- e.g. BA
    radio_callsign VARCHAR(150)  NULL,             -- e.g. SPEEDBIRD
    country_code   CHAR(2)       NULL,
    PRIMARY KEY (airline_icao),
    CONSTRAINT fk_airline_country FOREIGN KEY (country_code) REFERENCES country (country_code)
);

CREATE TABLE aircraft_type (
    typecode           VARCHAR(10)   NOT NULL,     -- e.g. A320; 'UNKN' = unknown
    manufacturer_name  VARCHAR(200)  NULL,
    category           VARCHAR(255)  NULL,
    PRIMARY KEY (typecode)
);

CREATE TABLE aircraft (
    icao24        VARCHAR(6)    NOT NULL,          -- transponder ID, e.g. 400c1b
    registration  VARCHAR(60)   NULL,              -- e.g. G-EUUA
    typecode      VARCHAR(10)   NOT NULL,
    model         VARCHAR(200)  NULL,
    operator      VARCHAR(255)  NULL,
    owner         VARCHAR(255)  NULL,
    PRIMARY KEY (icao24),
    CONSTRAINT fk_aircraft_type FOREIGN KEY (typecode) REFERENCES aircraft_type (typecode)
);

-- ---------------------------------------------------------------------
-- Flight facts (~17 million and ~34 million rows)
-- ---------------------------------------------------------------------
CREATE TABLE flight (
    flight_id         INT UNSIGNED   NOT NULL,
    callsign          VARCHAR(20)    NULL,
    flight_number     VARCHAR(20)    NULL,
    airline_icao      CHAR(3)        NULL,          -- NULL when the callsign isn't a known airline
    icao24            VARCHAR(6)     NOT NULL,
    origin_icao       VARCHAR(10)    NOT NULL,
    destination_icao  VARCHAR(10)    NOT NULL,
    firstseen         DATETIME       NOT NULL,      -- UTC
    lastseen          DATETIME       NOT NULL,      -- UTC
    flight_date       DATE           NOT NULL,
    duration_min      DECIMAL(7,1)   NOT NULL,
    PRIMARY KEY (flight_id),
    CONSTRAINT fk_flight_airline     FOREIGN KEY (airline_icao)     REFERENCES airline  (airline_icao),
    CONSTRAINT fk_flight_aircraft    FOREIGN KEY (icao24)           REFERENCES aircraft (icao24),
    CONSTRAINT fk_flight_origin      FOREIGN KEY (origin_icao)      REFERENCES airport  (airport_icao),
    CONSTRAINT fk_flight_destination FOREIGN KEY (destination_icao) REFERENCES airport  (airport_icao)
);

CREATE TABLE flight_position (
    flight_id      INT UNSIGNED          NOT NULL,
    position_type  ENUM('first','last')  NOT NULL,   -- first-seen / last-seen point
    latitude       DECIMAL(9,6)          NULL,
    longitude      DECIMAL(9,6)          NULL,
    altitude_m     DECIMAL(8,1)          NULL,
    PRIMARY KEY (flight_id, position_type),
    CONSTRAINT fk_position_flight FOREIGN KEY (flight_id) REFERENCES flight (flight_id)
);

-- ---------------------------------------------------------------------
-- Supporting tables (other sources, linked through airport)
-- ---------------------------------------------------------------------
CREATE TABLE caa_punctuality (
    caa_id                INT UNSIGNED   NOT NULL AUTO_INCREMENT,
    reporting_month       DATE           NOT NULL,   -- first day of the month
    airport_icao          VARCHAR(10)    NOT NULL,
    od_country            VARCHAR(100)   NULL,       -- origin/destination country
    od_airport            VARCHAR(100)   NULL,       -- origin/destination airport name
    airline_name          VARCHAR(150)   NULL,
    arrival_departure     CHAR(1)        NOT NULL,   -- A or D
    scheduled_charter     CHAR(1)        NULL,       -- S or C
    flights_matched       INT            NULL,
    flights_cancelled     INT            NULL,
    pct_on_time           DECIMAL(6,2)   NULL,       -- early to 15 min late
    pct_16_to_60_late     DECIMAL(6,2)   NULL,
    pct_over_60_late      DECIMAL(6,2)   NULL,
    pct_cancelled         DECIMAL(6,2)   NULL,
    avg_delay_min         DECIMAL(7,2)   NULL,
    PRIMARY KEY (caa_id),
    CONSTRAINT fk_caa_airport FOREIGN KEY (airport_icao) REFERENCES airport (airport_icao)
);

CREATE TABLE atc_delay_daily (
    airport_icao           VARCHAR(10)    NOT NULL,
    flight_date            DATE           NOT NULL,
    departures             INT            NULL,  -- IFR departures (Network Manager) - official volume
    departures_apt         INT            NULL,  -- airport-reported departures
    atc_delay_apt_min      DECIMAL(10,1)  NULL,
    departures_airline     INT            NULL,  -- airline-reported departures
    atc_delay_airline_min  DECIMAL(10,1)  NULL,
    PRIMARY KEY (airport_icao, flight_date),
    CONSTRAINT fk_atc_airport FOREIGN KEY (airport_icao) REFERENCES airport (airport_icao)
);

CREATE TABLE weather_daily (
    weather_date   DATE          NOT NULL,
    airport_icao   VARCHAR(10)   NOT NULL,   -- EGLL (Heathrow weather station 03772)
    tavg_c         DECIMAL(4,1)  NULL,
    tmin_c         DECIMAL(4,1)  NULL,
    tmax_c         DECIMAL(4,1)  NULL,
    humidity_pct   DECIMAL(4,1)  NULL,
    rain_mm        DECIMAL(5,1)  NULL,
    wind_kmh       DECIMAL(5,1)  NULL,
    gust_kmh       DECIMAL(5,1)  NULL,
    pressure_hpa   DECIMAL(6,1)  NULL,
    PRIMARY KEY (weather_date, airport_icao),
    CONSTRAINT fk_weather_airport FOREIGN KEY (airport_icao) REFERENCES airport (airport_icao)
);

-- ---------------------------------------------------------------------
-- Data-quality log: how many rows each cleaning rule removed
-- ---------------------------------------------------------------------
CREATE TABLE cleaning_log (
    log_id        INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    source_table  VARCHAR(40)   NOT NULL,
    source_month  CHAR(6)       NULL,
    rule          VARCHAR(120)  NOT NULL,
    rows_affected INT           NOT NULL,
    PRIMARY KEY (log_id)
);

SHOW TABLES;
