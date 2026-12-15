# Data

## Source and scope

The data come from the public replication archive for Chen and Whalley (2012):

- [OpenICPSR project 114778](https://www.openicpsr.org/openicpsr/project/114778/version/V1/view)
- DOI: [10.3886/E114778V1](https://doi.org/10.3886/E114778V1)

This repository includes `derived/taipei_hourly.rds`, a compact analysis-ready file containing the variables used in this project for the symmetric one-year window around the Taipei Metro opening. It contains city-hour pollution, weather, calendar, regulation, and opening-timing variables. There are no names or person-level records.

## Rebuild the derived file

After downloading and extracting the official archive, set the environment variable to the archive folder containing the `taipei` directory:

```bash
TAIPEI_AIR_QUALITY_RAW_DIR=/path/to/data_programs/data \
  Rscript code/01_prepare_data.R
```

The preparation script selects only the variables used in this project, adds readable calendar and relative-date fields, restricts the sample to the analysis window, and writes the compressed RDS file.

## License

The source archive applies CC BY 4.0 to databases, images, tables, and text, and a Modified BSD License to code and software. The original archive license and README are preserved in this directory. Derived data remain subject to the source attribution and license terms.
