# Methodology

## Sample and outcomes

The sample contains 17,496 Taipei city-hour observations from one year before to one year after the March 28, 1996 metro opening. Hourly data are aggregated into 729 daily observations.

For CO, NOx, and O3, the analysis uses five outcomes:

| Outcome | Definition | Scale |
|---|---|---|
| Daily mean | Mean hourly concentration | Log |
| Daily 90th percentile | Upper part of the within-day distribution | Log |
| Within-day standard deviation | Daily dispersion | Log |
| High-hour share | Share of hours above the pre-opening 90th percentile | Level |
| Longest spell | Longest daily run of high-pollution hours | Level |

The high-pollution threshold is fixed using only pre-opening data. The daily mean is included as a benchmark; the episode and distributional outcomes are the main contribution.

## Opening-date model

The daily model is:

```text
Outcome = Open
        + RelativeDay
        + Open x RelativeDay
        + Weather
        + Gasoline regulations
        + Month effects
        + Day-of-week effects
        + Error
```

`Open` equals one from March 28, 1996 onward. Weather controls include daily temperature, wind, and humidity, each entered quadratically. The model allows the daily trend to have a different slope after opening.

## Distributional analysis

Two ratio outcomes test whether distributional shape changed relative to the daily mean:

```text
log(Daily 90th percentile / Daily mean)
log(Within-day standard deviation / Daily mean)
```

Unconditional quantile regressions use recentered influence functions for the 25th, 50th, 75th, and 90th quantiles of log daily mean pollution. A direct `RIF_90 - RIF_25` regression tests whether upper- and lower-quantile effects differ.

## Low-wind NOx analysis

The only subgroup analysis studies NOx high-pollution hours under weak atmospheric dispersion.

`LowWind` equals one when daily wind is at or below the pre-opening 25th percentile, 1.4539 in the source units. The model adds:

```text
LowWind + Open x LowWind
```

The low-wind opening effect is the sum of the `Open` and `Open x LowWind` coefficients. The interaction is the formal test of whether the two wind conditions differ. Continuous wind and wind squared remain in the model.

This differs from the original paper's poverty, station-proximity, and rush-hour heterogeneity. It studies weather-mediated changes in high-pollution frequency.

## Inference and limits

HC1 standard errors are clustered by calendar week, with 105 clusters. Confidence intervals and p-values use a t distribution with `G - 1` degrees of freedom. Multiple-outcome families also report Benjamini–Hochberg q-values.

The design is an interrupted time series around one opening date. Weather and calendar controls reduce confounding, but cannot rule out every Taipei-specific change at the same time. Results should therefore be interpreted as evidence consistent with a metro effect, not as universal causal estimates.

## Reference

Firpo, Sergio, Nicole M. Fortin, and Thomas Lemieux. 2009. “Unconditional Quantile Regressions.” *Econometrica* 77 (3): 953–973. [https://doi.org/10.3982/ECTA6822](https://doi.org/10.3982/ECTA6822).
