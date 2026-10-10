# Results – Part 1 (capacity and delays)
Period: March–December 2022 (306 days). Volumes from EUROCONTROL (IFR departures × 2); patterns from OpenSky (coverage ≈ 85% EGLL, 75% EGKK); punctuality from the UK CAA (scheduled flights).

## A1 – Capacity (EUROCONTROL movements)
- **Heathrow**: 1,103 movements/day on average = **83.9% of the 1,315/day cap**; busiest day 2022-06-21 with 1,200 movements (91.3% of cap); 5.9% of days above 90% of the cap; 0 days above the cap. Total Mar–Dec: 337,544.
- **Gatwick**: 659 movements/day on average; busiest day 2022-08-05 with 832. Total Mar–Dec: 201,704.

| month | Heathrow avg/day | Gatwick avg/day | Heathrow % of cap |
|---|---|---|---|
| 2022-03 | 913.7 | 396.1 | 69.5 |
| 2022-04 | 1,095.5 | 628.3 | 83.3 |
| 2022-05 | 1,142.0 | 708.9 | 86.8 |
| 2022-06 | 1,169.4 | 734.5 | 88.9 |
| 2022-07 | 1,108.9 | 764.8 | 84.3 |
| 2022-08 | 1,099.6 | 793.9 | 83.6 |
| 2022-09 | 1,114.4 | 769.2 | 84.7 |
| 2022-10 | 1,122.6 | 737.0 | 85.4 |
| 2022-11 | 1,153.0 | 495.7 | 87.7 |
| 2022-12 | 1,115.5 | 562.8 | 84.8 |

## A2 – Hourly profile (OpenSky, scaled by coverage, local time)
| airport | name | peak_local_hour | peak_hour_est_movements | plateau hours (≥90% of peak) | hours_ge_75pct_peak | est_daily_movements_from_profile | eurocontrol_avg_daily_movements |
|---|---|---|---|---|---|---|---|
| EGLL | Heathrow | 10 | 75.7 | 5 | 14 | 1,094.0 | 1,103.1 |
| EGKK | Gatwick | 8 | 36.5 | 2 | 14 | 514.0 | 659.2 |

| local_hour | EGLL_estimated_movements | EGLL_pct_of_peak | EGKK_estimated_movements | EGKK_pct_of_peak |
|---|---|---|---|---|
| 0 | 0.9 | 1.2 | 6.6 | 18.0 |
| 1 | 0.1 | 0.1 | 4.1 | 11.1 |
| 2 | 0.0 | 0.0 | 2.5 | 6.8 |
| 3 | 0.0 | 0.0 | 1.3 | 3.7 |
| 4 | 1.7 | 2.2 | 0.5 | 1.5 |
| 5 | 3.0 | 4.0 | 2.5 | 6.8 |
| 6 | 42.8 | 56.6 | 18.5 | 50.7 |
| 7 | 66.1 | 87.4 | 31.4 | 86.2 |
| 8 | 69.4 | 91.7 | 36.5 | 100.0 |
| 9 | 74.2 | 98.0 | 34.7 | 95.3 |
| 10 | 75.7 | 100.0 | 28.7 | 78.7 |
| 11 | 67.2 | 88.8 | 28.3 | 77.7 |
| 12 | 72.3 | 95.5 | 31.5 | 86.3 |
| 13 | 70.6 | 93.3 | 29.9 | 82.0 |
| 14 | 66.7 | 88.1 | 27.5 | 75.5 |
| 15 | 64.2 | 84.8 | 27.3 | 75.0 |
| 16 | 65.3 | 86.2 | 27.5 | 75.4 |
| 17 | 62.6 | 82.8 | 29.9 | 82.0 |
| 18 | 67.9 | 89.7 | 31.8 | 87.3 |
| 19 | 67.1 | 88.7 | 32.4 | 88.9 |
| 20 | 63.7 | 84.2 | 28.8 | 79.0 |
| 21 | 50.2 | 66.3 | 22.0 | 60.3 |
| 22 | 34.2 | 45.1 | 17.1 | 46.8 |
| 23 | 8.4 | 11.0 | 12.2 | 33.5 |

## A3 – European hub benchmark
| airport | name | runways | avg_daily_movements | movements_per_runway_per_day | weekly_destinations | pct_long_haul | pct_widebody |
|---|---|---|---|---|---|---|---|
| EGKK | Gatwick | 1 | 659.2 | 659.2 | 149 | 5.5 | 4.2 |
| EGLL | Heathrow | 2 | 1,103.1 | 551.6 | 197 | 30.5 | 33.6 |
| LFPG | Paris CDG | 4 | 1,177.3 | 294.3 | 206 | 15.5 | 19.0 |
| EDDF | Frankfurt | 4 | 1,095.0 | 273.8 | 222 | 16.1 | 18.7 |
| LEMD | Madrid | 4 | 998.7 | 249.7 | 171 | 11.1 | 14.0 |
| EHAM | Amsterdam | 6 | 1,188.2 | 198.0 | 244 | 11.9 | 13.4 |

Weekly destinations = destinations with ≥ 43 OpenSky departures in Mar–Dec; long-haul = flight duration > 360 min; widebody % excludes departures with unknown aircraft type.

## B1 – CAA punctuality (scheduled, flight-weighted)
### Whole period (Mar–Dec 2022)
| airport | direction | flights_matched | flights_cancelled | avg_delay_min | on_time_pct | cancel_pct |
|---|---|---|---|---|---|---|
| EGKK | Arrivals | 93,819 | 1,630 | 26.06 | 60.38 | 1.71 |
| EGKK | All | 187,707 | 3,081 | 26.90 | 57.03 | 1.61 |
| EGKK | Departures | 93,888 | 1,451 | 27.75 | 53.67 | 1.52 |
| EGLL | Arrivals | 163,800 | 2,773 | 18.91 | 67.97 | 1.66 |
| EGLL | All | 327,450 | 5,247 | 21.01 | 62.15 | 1.58 |
| EGLL | Departures | 163,650 | 2,474 | 23.11 | 56.32 | 1.49 |

### By month (average delay in minutes; on-time % and cancellation % for arrivals + departures)
| month | LHR dep delay | LHR arr delay | LGW dep delay | LGW arr delay | LHR on-time % | LGW on-time % | LHR cancel % | LGW cancel % |
|---|---|---|---|---|---|---|---|---|
| 2022-03 | 18.5 | 12.4 | 9.2 | 7.6 | 71.2 | 84.6 | 1.7 | 0.6 |
| 2022-04 | 18.5 | 16.0 | 16.5 | 15.3 | 67.8 | 70.9 | 1.6 | 0.5 |
| 2022-05 | 18.4 | 15.9 | 28.6 | 26.5 | 67.1 | 55.1 | 2.0 | 2.2 |
| 2022-06 | 31.0 | 25.6 | 37.2 | 34.6 | 51.8 | 45.6 | 1.8 | 2.6 |
| 2022-07 | 31.9 | 23.6 | 39.0 | 34.5 | 51.6 | 42.5 | 2.2 | 1.1 |
| 2022-08 | 19.9 | 14.9 | 35.3 | 33.6 | 68.7 | 46.1 | 0.4 | 1.0 |
| 2022-09 | 23.9 | 21.9 | 35.5 | 36.9 | 57.8 | 46.5 | 1.3 | 2.1 |
| 2022-10 | 19.5 | 16.6 | 21.9 | 20.3 | 66.2 | 63.0 | 1.0 | 1.7 |
| 2022-11 | 17.3 | 13.0 | 10.2 | 10.2 | 70.6 | 81.7 | 0.7 | 0.9 |
| 2022-12 | 31.1 | 27.8 | 27.1 | 25.0 | 50.6 | 58.3 | 3.0 | 2.8 |

## B2 – Top 8 airlines by flights (Mar–Dec, scheduled)
| airport | rank | airline_name | flights_matched | share_of_airport_flights_pct | avg_delay_min | on_time_pct |
|---|---|---|---|---|---|---|
| EGLL | 1 | BRITISH AIRWAYS PLC | 160,199 | 48.9 | 24.4 | 56.3 |
| EGLL | 2 | VIRGIN ATLANTIC AIRWAYS LTD | 15,040 | 4.6 | 16.9 | 69.2 |
| EGLL | 3 | AMERICAN AIRLINES | 12,021 | 3.7 | 18.5 | 77.9 |
| EGLL | 4 | AER LINGUS | 11,386 | 3.5 | 13.1 | 73.2 |
| EGLL | 5 | UNITED AIRLINES | 10,439 | 3.2 | 17.5 | 74.4 |
| EGLL | 6 | LUFTHANSA | 9,612 | 2.9 | 16.7 | 62.7 |
| EGLL | 7 | SWISS AIRLINES | 6,501 | 2.0 | 16.3 | 64.6 |
| EGLL | 8 | SAS | 6,069 | 1.9 | 14.1 | 72.9 |
| EGKK | 1 | EASYJET UK LTD | 103,786 | 55.3 | 28.1 | 54.3 |
| EGKK | 2 | BRITISH AIRWAYS PLC | 19,361 | 10.3 | 23.4 | 62.8 |
| EGKK | 3 | VUELING AIRLINES | 12,633 | 6.7 | 17.7 | 70.0 |
| EGKK | 4 | RYANAIR | 6,222 | 3.3 | 26.9 | 52.6 |
| EGKK | 5 | WIZZ AIR | 5,595 | 3.0 | 53.9 | 32.1 |
| EGKK | 6 | NORWEGIAN AIR INTERNATIONAL | 4,876 | 2.6 | 11.1 | 78.3 |
| EGKK | 7 | WIZZ AIR UK LTD | 4,203 | 2.2 | 64.1 | 26.5 |
| EGKK | 8 | NORWEGIAN AIR SHUTTLE | 4,198 | 2.2 | 11.8 | 76.8 |

## B3 – EUROCONTROL ATC pre-departure delay (minutes per departure)
| airport | name | departures | atc_delay_min | atc_delay_per_departure_min |
|---|---|---|---|---|
| EHAM | Amsterdam | 137,030.00 | 215,251.00 | 1.57 |
| EGLL | Heathrow | 50,044.00 | 75,585.00 | 1.51 |
| EGKK | Gatwick | 80,175.00 | 82,029.00 | 1.02 |
| LFPG | Paris CDG | 134,461.00 | 128,961.00 | 0.96 |
| LEMD | Madrid | 102,371.00 | 65,529.00 | 0.64 |
| EDDF | Frankfurt | 111,996.00 | 61,667.00 | 0.55 |

Note: this measure uses only the departures that airlines report to EUROCONTROL – Heathrow 30%, Gatwick 79%, Amsterdam 75%, Paris CDG 75%, Frankfurt 67%, Madrid 67% of all IFR departures – so it is a sample-based indicator.

| month | Heathrow ATC min/dep | Gatwick ATC min/dep |
|---|---|---|
| 2022-03 | 1.04 | 0.45 |
| 2022-04 | 1.52 | 0.61 |
| 2022-05 | 1.55 | 1.23 |
| 2022-06 | 1.60 | 1.06 |
| 2022-07 | 1.58 | 1.12 |
| 2022-08 | 1.42 | 1.28 |
| 2022-09 | 1.40 | 1.24 |
| 2022-10 | 1.28 | 1.31 |
| 2022-11 | 1.41 | 0.52 |
| 2022-12 | 2.16 | 0.93 |

## B4 – Heathrow monthly delay vs weather (Pearson r)
| variable | pearson_r | p_value | n_months |
|---|---|---|---|
| rain_mm | -0.347 | 0.326 | 10 |
| sun_hours | 0.059 | 0.872 | 10 |
| tmax_c | 0.126 | 0.729 | 10 |

**Caution: n = 10 months, a very small sample** – only |r| above ≈ 0.63 would be significant at 5%; results are indicative only and do not show causation.