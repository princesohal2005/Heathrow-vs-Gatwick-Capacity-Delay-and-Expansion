# Results – Part 2 (data mining and machine learning)
random_state = 42 throughout. Charts 5–9 in outputs/charts/, tables in outputs/results/.

## C – Congestion → ATC delay model (EUROCONTROL 2022 airport-day panel)
Panel: 35,651 airport-days, 104 airports (median ≥ 50 departures/day; days with ≥ 20 airline-reported departures). Target = ATC pre-departure delay per airline-reported departure (≈30% of EGLL departures, 67–79% elsewhere).

### C2 – GroupKFold (5 folds by airport) – mean across folds
| model | MAE_mean | MAE_sd | R2_mean | R2_sd |
|---|---|---|---|---|
| HistGradientBoosting | 0.515 | 0.092 | -0.085 | 0.089 |
| Linear regression | 0.484 | 0.085 | 0.045 | 0.064 |
| Mean of target (no model) | 0.527 |  | 0.000 |  |

Best model: **Linear regression**. Permutation importance (increase in MAE, minutes, when the feature is shuffled; held-out folds):

| feature | mae_increase_mean_min | mae_increase_sd |
|---|---|---|
| size | 0.0396 | 0.0280 |
| month | 0.0165 | 0.0047 |
| utilisation | 0.0107 | 0.0036 |
| dow | 0.0016 | 0.0003 |

### C3 – Congestion curve (all airports)
| util_bin | airport_days | mean_delay_per_dep | median_delay_per_dep | mean_utilisation |
|---|---|---|---|---|
| <0.5 | 3,207 | 0.388 | 0.162 | 0.392 |
| 0.5-0.6 | 3,184 | 0.375 | 0.216 | 0.553 |
| 0.6-0.7 | 4,472 | 0.447 | 0.261 | 0.652 |
| 0.7-0.8 | 5,763 | 0.536 | 0.338 | 0.751 |
| 0.8-0.9 | 7,927 | 0.631 | 0.400 | 0.853 |
| 0.9-1.0 | 8,991 | 0.830 | 0.539 | 0.946 |
| >1.0 | 2,107 | 0.814 | 0.497 | 1.029 |

Model training range for utilisation (1st–99th pct): 0.26–1.05. Partial-dependence curve: 0.37 min at utilisation 0.26 → 0.74 min at 1.05.

| airport | airport_days | avg_utilisation | avg_delay_per_dep |
|---|---|---|---|
| EGKK | 365 | 0.744 | 0.849 |
| EGLL | 365 | 0.882 | 1.367 |

## D – Airborne/taxi excess time on arrival (OpenSky, Mar–Dec 2022)
Common origins (≥ 30 flights to both airports): **88**; arrivals used: **132,119** (EGLL 97,067, EGKK 35,052).

| airport | common_origins | arrivals | mean_excess_min | median_excess_min | pct_over_10min |
|---|---|---|---|---|---|
| EGKK | 88 | 35,052 | 9.26 | 7.30 | 35.79 |
| EGLL | 88 | 97,067 | 10.42 | 7.61 | 39.10 |

### Excess vs arrivals in the same local hour (linear regression on date-hours)
| airport | date_hours | slope_min_per_extra_arrival | intercept_min | r | p_value |
|---|---|---|---|---|---|
| EGLL | 5,621 | 0.2149 | 4.7550 | 0.3160 | 1.65e-130 |
| EGKK | 5,511 | 0.0031 | 9.2080 | 0.0030 | 8.48e-01 |

### Average excess by local hour (hours with ≥ 200 sampled arrivals)
| local_hour | EGLL excess min | EGKK excess min |
|---|---|---|
| 0 |  | 10.0 |
| 1 |  | 9.3 |
| 2 |  | 9.2 |
| 3 |  | 8.0 |
| 6 | 19.4 | 13.0 |
| 7 | 12.2 | 8.3 |
| 8 | 13.7 | 11.1 |
| 9 | 15.8 | 9.9 |
| 10 | 14.6 | 8.8 |
| 11 | 12.1 | 9.8 |
| 12 | 8.9 | 9.2 |
| 13 | 9.0 | 8.4 |
| 14 | 9.0 | 10.0 |
| 15 | 10.4 | 9.7 |
| 16 | 8.4 | 9.8 |
| 17 | 6.7 | 8.2 |
| 18 | 8.2 | 8.8 |
| 19 | 8.5 | 8.6 |
| 20 | 8.6 | 7.4 |
| 21 | 6.3 | 7.8 |
| 22 | 7.1 | 8.6 |
| 23 | 5.7 | 10.6 |

### D3 – Fuel and CO₂ of the excess time (coverage-scaled, Mar–Dec 2022)
| airport | basis | arrivals_used | share_of_observed_arrivals_pct | widebody_share_pct | coverage_factor | excess_hours_scaled | fuel_tonnes | co2_tonnes |
|---|---|---|---|---|---|---|---|---|
| EGLL | common origins | 97,067 | 68.8 | 16.5 | 0.850 | 19,823 | 66,358 | 209,692 |
| EGKK | common origins | 35,052 | 82.9 | 3.1 | 0.753 | 7,184 | 17,545 | 55,442 |
| EGLL | all routes >= 30 arrivals | 140,267 | 99.4 | 30.0 | 0.850 | 35,120 | 144,396 | 456,291 |
| EGKK | all routes >= 30 arrivals | 41,665 | 98.5 | 2.9 | 0.753 | 8,458 | 20,565 | 64,985 |

Assumptions: 100 kg/min fuel for widebodies, 37 kg/min for others (approximate holding fuel flows); CO₂ = fuel × 3.16; excess includes taxi time and data noise (OpenSky first/last seen), so these are upper-bound estimates.

## E – Clustering European airports (k-means)
Airports: 91 (median ≥ 50 departures/day, all five features available).

| k | inertia | silhouette |
|---|---|---|
| 2 | 277.400 | 0.479 |
| 3 | 220.300 | 0.323 |
| 4 | 171.400 | 0.340 |
| 5 | 138.600 | 0.351 |
| 6 | 118.500 | 0.247 |

Highest silhouette at k = 2, but it only splits big from small airports; **k = 4 chosen** (silhouette 0.340) for four interpretable types.

| cluster | cluster_name | avg_daily_departures | peak_ratio | avg_delay_per_dep | long_haul_share_pct | weekly_destinations | members | examples |
|---|---|---|---|---|---|---|---|---|
| 0 | Regional & leisure airports | 87.88 | 1.31 | 0.43 | 0.77 | 58.06 | 51 | LFMN, GCLP, EDDH, LROP, LIML |
| 1 | Saturated global hubs | 539.21 | 1.10 | 0.98 | 15.72 | 199.00 | 6 | LTFM, EHAM, LFPG, EDDF, EGLL |
| 2 | Large secondary & point-to-point airports | 226.96 | 1.21 | 0.61 | 4.59 | 122.25 | 32 | LEBL, EDDM, LEPA, EGKK, LIRF |
| 3 | ATC-delay hotspots | 271.81 | 1.09 | 3.41 | 4.88 | 97.00 | 2 | LPPT, LTFJ |

**Heathrow → Saturated global hubs; Gatwick → Large secondary & point-to-point airports.** PCA: PC1 59.3% + PC2 16.5% = 75.7% of variance.

## F – Passenger reviews (Skytrax, c. 2010–2015)
| airport | reviews | first_review | last_review |
|---|---|---|---|
| EGKK | 252 | 2010-02-08 | 2015-07-30 |
| EGLL | 520 | 2010-02-22 | 2015-08-01 |

| airport | name | reviews | mean_compound | pct_negative | mean_overall_rating | ratings_available | pct_recommended |
|---|---|---|---|---|---|---|---|
| EGKK | Gatwick | 252 | 0.06 | 47.22 | 4.53 | 219 | 35.32 |
| EGLL | Heathrow | 520 | 0.17 | 38.46 | 4.85 | 429 | 30.77 |

| airport | theme | reviews_mentioning | pct_of_reviews | mean_compound_when_mentioned | mean_compound_when_not |
|---|---|---|---|---|---|
| EGLL | queues | 294 | 56.5 | 0.140 | 0.217 |
| EGLL | security | 255 | 49.0 | 0.312 | 0.040 |
| EGLL | delays | 74 | 14.2 | -0.019 | 0.205 |
| EGLL | staff | 221 | 42.5 | 0.104 | 0.224 |
| EGLL | crowding | 85 | 16.3 | 0.240 | 0.160 |
| EGLL | walking/distance | 131 | 25.2 | 0.059 | 0.212 |
| EGLL | cleanliness | 82 | 15.8 | 0.514 | 0.110 |
| EGKK | queues | 163 | 64.7 | -0.000 | 0.181 |
| EGKK | security | 107 | 42.5 | 0.416 | -0.196 |
| EGKK | delays | 54 | 21.4 | -0.135 | 0.118 |
| EGKK | staff | 101 | 40.1 | 0.045 | 0.076 |
| EGKK | crowding | 30 | 11.9 | 0.301 | 0.032 |
| EGKK | walking/distance | 64 | 25.4 | 0.248 | 0.001 |
| EGKK | cleanliness | 42 | 16.7 | 0.282 | 0.020 |

Limitation: reviews pre-date the 2022 flight data by 7–12 years; reviewers are self-selected.

## G – Expansion scenarios (illustrative, not a forecast)
Inputs: Heathrow 2019 = 479,811 movements, cap 480,000, 756,000 with a third runway from 2035; Gatwick 2019 = 282,896, capacity 283,000, 383,000 with the Northern Runway from 2030; demand starts at the 2019 level in 2026.

| airport | growth | util_2026_without | year_>=95%_without_expansion | year_>=95%_again_with_expansion | expansion |
|---|---|---|---|---|---|
| EGLL | 1.5% | 100.0 | 2026 | after 2050 | third runway (2035) |
| EGLL | 2.5% | 100.0 | 2026 | 2043 | third runway (2035) |
| EGLL | 3.5% | 100.0 | 2026 | 2038 | third runway (2035) |
| EGKK | 1.5% | 100.0 | 2026 | 2043 | Northern Runway (2030) |
| EGKK | 2.5% | 100.0 | 2026 | 2037 | Northern Runway (2030) |
| EGKK | 3.5% | 100.0 | 2026 | 2034 | Northern Runway (2030) |

### Unmet demand (movements above capacity)
| airport | growth | year | demand | capacity_without | unmet_without | util_without_pct | capacity_with | unmet_with | util_with_pct |
|---|---|---|---|---|---|---|---|---|---|
| EGLL | 1.5% | 2035 | 548,611 | 480,000 | 68,611 | 114.3 | 756,000 | 0 | 72.6 |
| EGLL | 1.5% | 2040 | 591,010 | 480,000 | 111,010 | 123.1 | 756,000 | 0 | 78.2 |
| EGLL | 1.5% | 2045 | 636,686 | 480,000 | 156,686 | 132.6 | 756,000 | 0 | 84.2 |
| EGLL | 2.5% | 2035 | 599,218 | 480,000 | 119,218 | 124.8 | 756,000 | 0 | 79.3 |
| EGLL | 2.5% | 2040 | 677,960 | 480,000 | 197,960 | 141.2 | 756,000 | 0 | 89.7 |
| EGLL | 2.5% | 2045 | 767,050 | 480,000 | 287,050 | 159.8 | 756,000 | 11,050 | 101.5 |
| EGLL | 3.5% | 2035 | 653,933 | 480,000 | 173,933 | 136.2 | 756,000 | 0 | 86.5 |
| EGLL | 3.5% | 2040 | 776,667 | 480,000 | 296,667 | 161.8 | 756,000 | 20,667 | 102.7 |
| EGLL | 3.5% | 2045 | 922,437 | 480,000 | 442,437 | 192.2 | 756,000 | 166,437 | 122.0 |
| EGKK | 1.5% | 2035 | 323,460 | 283,000 | 40,460 | 114.3 | 383,000 | 0 | 84.5 |
| EGKK | 1.5% | 2040 | 348,459 | 283,000 | 65,459 | 123.1 | 383,000 | 0 | 91.0 |
| EGKK | 1.5% | 2045 | 375,389 | 283,000 | 92,389 | 132.6 | 383,000 | 0 | 98.0 |
| EGKK | 2.5% | 2035 | 353,298 | 283,000 | 70,298 | 124.8 | 383,000 | 0 | 92.2 |
| EGKK | 2.5% | 2040 | 399,725 | 283,000 | 116,725 | 141.2 | 383,000 | 16,725 | 104.4 |
| EGKK | 2.5% | 2045 | 452,252 | 283,000 | 169,252 | 159.8 | 383,000 | 69,252 | 118.1 |
| EGKK | 3.5% | 2035 | 385,558 | 283,000 | 102,558 | 136.2 | 383,000 | 2,558 | 100.7 |
| EGKK | 3.5% | 2040 | 457,922 | 283,000 | 174,922 | 161.8 | 383,000 | 74,922 | 119.6 |
| EGKK | 3.5% | 2045 | 543,868 | 283,000 | 260,868 | 192.2 | 383,000 | 160,868 | 142.0 |

### G2 – Expected ATC pre-departure delay at Heathrow (best model)
Model: Linear regression; Heathrow 2022 = 0.792 of the cap = 0.882 on the model scale (factor 1.113). Utilisation **capped at the training range** (0.26–1.05); the model's 2022 Heathrow baseline is 1.21 min/dep. Size is also capped at the largest airport in training (605 departures/day).

| growth | year | case | scenario_utilisation_pct | model_utilisation_raw | model_utilisation_used | capped | size_used | expected_atc_delay_min_per_dep |
|---|---|---|---|---|---|---|---|---|
| 1.5% | 2035 | without third runway | 114.3 | 1.272 | 1.053 | yes | 605 | 1.357 |
| 1.5% | 2035 | with third runway | 72.6 | 0.808 | 0.808 | no | 605 | 1.243 |
| 1.5% | 2040 | without third runway | 123.1 | 1.371 | 1.053 | yes | 605 | 1.357 |
| 1.5% | 2040 | with third runway | 78.2 | 0.870 | 0.870 | no | 605 | 1.272 |
| 1.5% | 2045 | without third runway | 132.6 | 1.476 | 1.053 | yes | 605 | 1.357 |
| 1.5% | 2045 | with third runway | 84.2 | 0.937 | 0.937 | no | 605 | 1.303 |
| 2.5% | 2035 | without third runway | 124.8 | 1.390 | 1.053 | yes | 605 | 1.357 |
| 2.5% | 2035 | with third runway | 79.3 | 0.882 | 0.882 | no | 605 | 1.278 |
| 2.5% | 2040 | without third runway | 141.2 | 1.572 | 1.053 | yes | 605 | 1.357 |
| 2.5% | 2040 | with third runway | 89.7 | 0.998 | 0.998 | no | 605 | 1.332 |
| 2.5% | 2045 | without third runway | 159.8 | 1.779 | 1.053 | yes | 605 | 1.357 |
| 2.5% | 2045 | with third runway | 101.5 | 1.129 | 1.053 | yes | 605 | 1.357 |
| 3.5% | 2035 | without third runway | 136.2 | 1.516 | 1.053 | yes | 605 | 1.357 |
| 3.5% | 2035 | with third runway | 86.5 | 0.963 | 0.963 | no | 605 | 1.315 |
| 3.5% | 2040 | without third runway | 161.8 | 1.801 | 1.053 | yes | 605 | 1.357 |
| 3.5% | 2040 | with third runway | 102.7 | 1.144 | 1.053 | yes | 605 | 1.357 |
| 3.5% | 2045 | without third runway | 192.2 | 2.139 | 1.053 | yes | 605 | 1.357 |
| 3.5% | 2045 | with third runway | 122.0 | 1.358 | 1.053 | yes | 605 | 1.357 |