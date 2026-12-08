# Predicting Low-Carbon Hours for Data-Center Computing

AC209A — Fall 2026  
**Project group:** 14
**Team members:** Minh-Thy Tyler, Gabe Gonzalez, Noah Schiro

## Project Overview

**Research Question:** Can we predict the lowest-carbon hours of the electricity grid one day in advance accurately enough to reduce estimated emissions from flexible data-center workloads?

We plan to use hourly electricity data for the PJM balancing authority to estimate and predict grid carbon intensity. We will then simulate scheduling a flexible computing workload during predicted lower-carbon hours and compare its estimated emissions with an immediate-start schedule and an ideal schedule based on observed carbon intensity.

## Data

Our primary source is the **U.S. Energy Information Administration’s EIA-930 dataset**, which includes hourly electricity demand, demand forecasts, generation by energy source, and electricity exchanges between balancing authorities.

- **Electricity data:** https://www.eia.gov/electricity/gridmonitor/dashboard/electric_overview/US48/US48
- **Emissions factors:** https://www.eia.gov/electricity/annual/html/epa_a_03.html
- **Study period:** January 1, 2022 – October 31, 2026 (1,744 complete days)
- **Unit of observation:** One hour in the PJM balancing authority
- **Cleaned dataset dimensions:** 41,856 hourly observations × 25 columns (`pjm_clean.csv`), extended to 33 columns with lagged features and labels (`pjm_model.csv`)

Weather data may be added if suitable predictors available at prediction time can be obtained.

### Data access

The raw data file is not stored in this repository (it is gitignored and excluded from the submission archive). To reproduce the analysis, fetch it from the EIA Hourly Electric Grid Monitor:

```bash
mkdir -p data/raw
curl -fL -o data/raw/PJM.xlsx "https://www.eia.gov/electricity/gridmonitor/knownissues/xls/PJM.xlsx"
```

**Note:** the data was accessed on November 2, 2026, and all results in the notebooks reflect that version. EIA revises the most recent published values, so downloading the file again later may differ slightly from what we used (in our checks, 291 of the 41,856 study-period rows differed by at most 0.0001 lbs/kWh in the carbon-intensity target, all in August to November 2026).

### Carbon Intensity Calculation

Before calculating carbon intensity, we will verify that electricity-generation data and emissions factors use compatible units. Fuel-based emissions factors cannot be applied directly to electricity generation without an appropriate conversion. We will also document how electricity imports and exports are handled and whether our target represents production-based or consumption-based carbon intensity.

## Reproducing the Results

The project runs on Python 3.14 with dependencies pinned in `pyproject.toml` and `uv.lock`.

`requirements.txt` is a pinned export of the same environment for pip users. It is not recommended to use pip and only included to satisfy a rubric.

### Commands

```bash
# 1. install dependencies (creates .venv from uv.lock)
uv sync
# or, with pip
pip install -r requirements.txt

# 2. download the data (see Data access above)
mkdir -p data/raw
curl -fL -o data/raw/PJM.xlsx "https://www.eia.gov/electricity/gridmonitor/knownissues/xls/PJM.xlsx"

# 3. launch Jupyter and run notebooks
uv run jupyter lab
```

The notebooks live in `notebooks/` and read the data with relative paths. To execute all of them non-interactively:

```bash
cd notebooks
jupyter nbconvert --to notebook --execute --inplace \
    01_data_cleaning.ipynb \
    02_eda_baseline_modeling.ipynb \
    03_ridge_regression.ipynb \
    04_random_forest.ipynb \
    05_gradient_boosting.ipynb \
    06_lambdarank.ipynb \
    cs1090a_ms4_main_group14.ipynb \
    07_timesfm_zero_shot.ipynb
```

A full run takes roughly 45 to 60 minutes on 8 CPU cores, mostly due to the hyperparameter tuning in notebooks 03–06.

### Notebooks

- `01_data_cleaning.ipynb`: builds `data/processed/pjm_clean.csv` and `pjm_model.csv` from the raw EIA-930 file.
- `02_eda_baseline_modeling.ipynb`: exploratory data analysis and the linear regression baseline.
- `03_ridge_regression.ipynb`, `04_random_forest.ipynb`, `05_gradient_boosting.ipynb`, `06_lambdarank.ipynb`: tune one candidate each and compare it with the earlier models on the validation period.
- `cs1090a_ms4_main_group14.ipynb`: It runs the whole project end to end: 
  - loads the processed data (running notebook 01 first if those files are missing),
  - summarizes the EDA,
  - retrains all five candidates with the tuned configurations from the side notebooks,
  - documents the model selection,
  - refits the winner on train + validation, and 
  - evaluates it once on the held-out test period.
- `07_timesfm_zero_shot.ipynb`: *extension completely out of scope of this class but I was curious* evaluates Google's TimesFM 2.5 time-series foundation model zero-shot (no fitting or tuning) on the validation and test periods under the same 48-hour information cutoff, and compares it with the tuned candidates and benchmarks.
