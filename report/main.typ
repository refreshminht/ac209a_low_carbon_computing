#import "@preview/bloated-neurips:0.8.0": appendix, botrule, midrule, neurips2026, paragraph, toprule, url

#let affls = (
  harvard: (
    department: "Group 14",
    institution: "Harvard University",
    location: "Cambridge, MA",
    country: "United States"
  ),
)

#let authors = (
  (name: "Minh-Thy Tyler",
   affl: "harvard",
   email: "minhthytyler@g.harvard.edu",
   equal: true),
  (name: "Gabe Gonzalez",
   affl: "harvard",
   email: "ggonzalez@g.harvard.edu",
   equal: true),
  (name: "Noah Schiro",
   affl: "harvard",
   email: "noahschiro@g.harvard.edu",
   equal: true),
)

#show: neurips2026.with(
  title: [Predicting Low-Carbon Hours for Data-Center Computing],
  authors: (authors, affls),
  keywords: ("Carbon-Aware Computing", "Data Centers", "Grid Carbon Intensity", "Learning to Rank", "Machine Learning"),
  abstract: [todo],
  bibliography: bibliography("main.bib"),
  bibliography-opts: (title: none, full: true),
  accepted: none,  // false = anonymous double-blind mode (hides authors)
)

= Background

The rapid expansion of data centers and the resulting growth in electricity demand have raised growing environmental concerns in recent years. U.S. data-center electricity consumption increased from approximately 76 terawatt-hours in 2018 to 176 terawatt-hours in 2023, rising from 1.9% to 4.4% of national electricity consumption @shehabi2024datacenter. Data centers are fundamental to our growing reliance on cloud storage and artificial intelligence, and demand for this infrastructure is likely to continue increasing. This expansion makes it more important than ever to find ways to reduce carbon emissions associated with computing while preserving the services that depend on data centers.

Grid carbon intensity, the amount of CO₂ emitted per unit of electricity, varies over time as the generation mix (like solar, coal, and natural gas) changes. In our data from PJM, the regional transmission organization serving all or part of 13 states and the District of Columbia, it follows a daily cycle: demand is lowest overnight and peaks in the evening, nuclear output stays nearly constant, so it covers a larger share of generation when demand is low, solar generation is available only in daylight, and natural gas plants ramp up and down to follow demand (@eia2026pjm; @fig-mix).

#figure(
  image("../presentation_figures/figure1_generation_mix.pdf", width: 100%),
  caption: [Average hourly generation by source (a) and the resulting carbon intensity (b) in the training period. Nuclear output is nearly constant, so overnight hours are cleanest; natural gas follows demand, making evenings dirtiest.],
) <fig-mix>

= Motivation

One opportunity to reduce carbon emissions from computing is to change when flexible computing workloads run. Workloads that can tolerate delays, such as some batch-processing and model-training jobs, could therefore operate during lower-carbon hours. #cite(<radovanovic2021carbon>, form: "prose") demonstrate a practical implementation of this approach through Google's carbon-aware computing system, which uses forecasts to shift flexible workloads while maintaining daily computing capacity. The potential benefit comes from changing the timing of electricity consumption, rather than necessarily reducing its total amount.

To take advantage of this opportunity, a schedule must be chosen before the cleanest hours are known, so the hours must be predicted. We study this problem on the PJM grid, using historical grid data and day-ahead forecasts to schedule a simulated flexible workload. The question matters to data-center operators and organizations running flexible computing jobs, and to communities affected by emissions from electricity generation. Our analysis estimates savings using PJM's production-based average carbon intensity. It does not establish how actual power-system emissions would change if these schedules were implemented.

= Problem Statement

Can historical grid data and day-ahead forecasts inform a smarter, lower-carbon schedule for data-center workloads? We predict the four lowest-carbon hours of each day on the PJM grid, and ask whether scheduling a flexible four-hour workload in those hours saves more estimated emissions than simple rules, such as always running overnight or reusing the cleanest hours from 48 hours earlier. We assume the workload can pause and resume, so the four hours need not be consecutive, and each schedule may use only information available before the day begins. Our target is EIA's estimated hourly production-based carbon intensity (lbs CO₂/kWh). Each observation is one hour in the PJM balancing authority, and each day we label its four lowest-intensity hours as 1 and the rest as 0. This label defines the true cleanest hours that every model is evaluated against, and it is the training target for our ranking model. The production-based target measures emissions from electricity generated within PJM, without adjusting for imports or exports. In our study period, PJM is a net exporter in about 96% of hours, and during net-import hours, median net imports are about 0.5% of demand. EIA's consumption-based intensity, which accounts for these exchanges, has a correlation of 0.999 with our target. We therefore keep the production-based measure, while recognizing that the two measures represent different accounting boundaries.

= Data and EDA

We use hourly PJM electricity data from the EIA-930 Hourly Electric Grid Monitor @eia2026pjm, restricting our analysis to January 1, 2022--November 1, 2026. The dataset includes demand, demand forecasts, generation by source, electricity exchanges, and estimated emissions. We excluded 22 of 1,766 days (1.2%): ten daylight-saving transition days, seven with missing hours, and five days with physically implausible nuclear, natural gas or demand values. Removing whole days preserved a consistent 24-hour scheduling task and avoided imputing values that could change which hours were labeled cleanest. The cleaned dataset contains 41,856 hourly observations across the 1,744 days.

Training-period EDA shaped three modeling decisions. First, the cleanest hours vary by season and day type (@fig-hourly). Overnight hours are cleanest overall, while afternoon hours become more favorable in winter, spring, and on weekends. This motivated hour × season and hour × weekend interactions. Second, same-hour generation strongly determines carbon intensity (R² = 0.999), but is unavailable when making a day-ahead schedule. We therefore excluded these measurements. Carbon intensity remains correlated with its value 48 hours earlier (r = 0.80), motivating lagged grid features alongside demand forecasts and calendar variables. Third, strong correlations among lagged predictors, including demand and net generation (r ≈ 0.99), motivated removing near-duplicates and testing regularization. Finally, scheduling gains have a limited ceiling under our simulation assumptions. Relative to random scheduling, overnight scheduling reduces estimated emissions by 2.1%, compared with 4.9% for a perfect schedule. This leaves approximately 2.9% additional savings relative to the overnight benchmark against which to assess more complex models.

#figure(
  image("../presentation_figures/figure2_hourly_patterns.pdf", width: 100%),
  caption: [Average hourly carbon intensity in the training period. (a) Overnight hours are cleanest in summer and fall, while afternoon hours are cleanest in winter and spring. (b) Weekends are cleaner overall, with the cleanest hours in the afternoon.],
) <fig-hourly>

= Methods

- mention the 5 models we used. (each def needs a citation)
  - mention that LambdaRank is the AC209a extension
- mention the feature engineering specific to each one, transformations, one hot
encoding, etc. (these probably need citations. Like why we use one-hot for RF is
probably a paper)
- mention methodological practices such as evaluation with CV, why we chose RMSE,
why precision\@4, etc. (these probably need citations)

= Results and interpretation

- show the graphs
- talk about why we think ridge does the best

= Conclusions

- not sure what to say here. This is effectively a time series problem, and we
kinda encoded linear / ridge as a time series model so it makes sense.

= Broader impact

Probably want a note here about estimated emissions this could save. The last
model that I know of that published emissions numbers was #link("https://huggingface.co/meta-llama/Llama-3.1-405B")[Llama 3.1 405B].
That used about 8,930 tons of CO2eq. If our estimate is correct, that we could
save abut 3\% on emissions, that is about 270 tons of CO2eq that could be saved,
just for this one model.
