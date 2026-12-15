# Subways and Air Quality: Evidence from a Quasi-Natural Experiment in Taipei

This project studies how the March 28, 1996 opening of the Taipei Metro affected average pollution, high-pollution hours, episode duration, within-day variation, and different parts of the daily pollution distribution.

Using the public data archive from Chen and Whalley (2012), I build daily pollution measures, estimate distributional effects, and test whether high-NOx episodes changed more under low-wind conditions. The daily mean serves as a benchmark; the main analysis concerns pollution distributions and episodes.

## Research design

The sample covers one year before and one year after opening: 17,496 hourly observations over 729 days. The main pollutants are carbon monoxide (CO), nitrogen oxides (NOx), and ground-level ozone (O3).

For each pollutant, I construct:

- daily mean and daily 90th percentile;
- within-day standard deviation;
- share of hours above the pre-opening 90th percentile; and
- longest consecutive high-pollution spell.

The daily model allows the time trend to change at opening and controls for temperature, wind, humidity, gasoline regulations, month, and day of week. Standard errors are clustered by calendar week.

I also use unconditional quantile regressions to compare cleaner and dirtier days. One targeted heterogeneity test asks whether NOx episodes changed more on low-wind days, when local pollution is harder to disperse.

## Main results

| Daily outcome | CO | NOx | O3 |
|---|---:|---:|---:|
| Mean | -7.1% | -9.3% | -12.8% |
| 90th percentile | -9.0% | -13.3% | -20.1% |
| Within-day standard deviation | -8.5% | -12.2% | -33.0% |
| High-pollution-hour share | -3.8 pp | -7.4 pp | -6.8 pp |
| Longest high-pollution spell | -0.25 h | -0.11 h | -1.80 h |

The estimates generally point toward lower pollution severity, but many confidence intervals include zero. There is no clear overall evidence that the metro shortened CO or NOx pollution spells.

![Distributional estimates](figures/distributional-effects.png)

Three additional findings help interpret the results:

- The upper-tail-to-mean ratio does not change significantly for any pollutant. The larger upper-tail point estimates therefore should not be treated as statistically different from the mean effects.
- NOx falls most at the 75th percentile of daily pollution: -28.3% (`p = 0.012`, adjusted `q = 0.079`).
- O3 falls at the 25th percentile but not at the 90th percentile. The improvement is not concentrated on the worst O3 days.

![Quantile estimates](figures/unconditional-quantile-effects.png)

## Low-wind NOx episodes

Low-wind days are defined using the pre-opening 25th percentile of daily wind speed. Before opening, 26.2% of reported hours were high-NOx hours on low-wind days, compared with 4.6% on other days.

| Wind condition | Opening effect | 95% confidence interval | p-value |
|---|---:|---:|---:|
| Other days | -6.1 pp | -17.0 to 4.8 | 0.273 |
| Low-wind days | -12.8 pp | -25.3 to -0.4 | 0.043 |
| Additional low-wind difference | -6.8 pp | -13.6 to 0.05 | 0.052 |

The results suggest that the metro may have reduced high-NOx hours more when natural dispersion was weak. The formal difference is just outside the 5% significance threshold, so this is suggestive rather than definitive evidence.

![Low-wind heterogeneity](figures/nox-low-wind-heterogeneity.png)

Overall, the evidence points to selective changes in the pollution distribution, not a uniform improvement across all pollutants and all days.

## Repository structure

```text
code/       R scripts
data/       Analysis-ready data and source notes
docs/       Method and variable definitions
figures/    Research figures
results/    Estimate tables
```

## Run the project

Install the required packages once:

```r
install.packages(c(
  "broom", "dplyr", "ggplot2", "haven", "lmtest", "purrr", "readr",
  "sandwich"
))
```

In RStudio:

1. Open `taipei-metro-air-quality.Rproj`.
2. Open `code/00_run_all.R`.
3. Click **Source**.

Or run from the project root:

```r
source("code/00_run_all.R")
```

The workflow was tested with R 4.5.1. More details are in [`docs/methodology.md`](docs/methodology.md).

## Sources

Chen, Yihsu, and Alexander Whalley. 2012. “Green Infrastructure: The Effects of Urban Rail Transit on Air Quality.” *American Economic Journal: Economic Policy* 4 (1): 58–97. Data: [OpenICPSR 114778](https://doi.org/10.3886/E114778V1).

Firpo, Sergio, Nicole M. Fortin, and Thomas Lemieux. 2009. “Unconditional Quantile Regressions.” *Econometrica* 77 (3): 953–973. [https://doi.org/10.3982/ECTA6822](https://doi.org/10.3982/ECTA6822).
