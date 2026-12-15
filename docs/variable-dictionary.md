# Variable dictionary

## Source and constructed variables

| Variable | Description |
|---|---|
| `Date` | Stata daily date |
| `Hour` | Hour of day |
| `CO` | Carbon monoxide concentration |
| `NOx` | Nitrogen oxides concentration |
| `O3` | Ground-level ozone concentration |
| `Wind` | Wind speed |
| `Temp` | Temperature |
| `humidity` | Relative humidity |
| `opl1` / `open` | One on and after March 28, 1996 |
| `gr2`, `gr3` | Gasoline-regulation indicators that vary in the analysis window |
| `dow` | Day-of-week code |
| `window365` | Source indicator for the one-year window on each side of opening |
| `calendar_date` | R calendar date derived from `Date` |
| `relative_day` | Days relative to the opening date |
| `calendar_week` | Seven-day cluster based on `relative_day` |

## Daily outcome suffixes

Daily outcome names begin with `CO_`, `NOx_`, or `O3_` and use these suffixes:

| Suffix | Description |
|---|---|
| `_mean` | Daily mean concentration |
| `_p90` | Daily 90th percentile concentration |
| `_sd` | Within-day standard deviation |
| `_high_share` | Share of hours above the pollutant's pre-opening 90th percentile |
| `_longest_spell` | Longest consecutive run of such hours within the day |

## Distributional extensions

| Construct | Description |
|---|---|
| `90th percentile / mean` | Scale-free measure of the daily upper tail relative to the daily level |
| `standard deviation / mean` | Daily coefficient of variation; scale-free within-day dispersion |
| `RIF_25`, `RIF_50`, `RIF_75`, `RIF_90` | Recentered influence functions for unconditional quantiles of log daily mean pollution |
| `RIF_90 - RIF_25` | Outcome used to test equality of upper- and lower-quantile opening effects |
| `low_wind` | One when daily wind is at or below the pre-opening 25th percentile |
| `open:low_wind` | Additional opening effect on low-wind days |
