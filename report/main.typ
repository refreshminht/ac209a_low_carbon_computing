#import "@preview/bloated-neurips:0.8.0": appendix, botrule, midrule, neurips2026, paragraph, toprule, url

#let affls = (
  harvard: (
    department: "Group 14",
    institution: "Harvard University",
    location: "Cambridge, MA",
    country: "United States",
  ),
)

#let authors = (
  (name: "Minh-Thy Tyler", affl: "harvard", email: "minhthytyler@g.harvard.edu", equal: true),
  (name: "Gabe Gonzalez", affl: "harvard", email: "ggonzalez@g.harvard.edu", equal: true),
  (name: "Noah Schiro", affl: "harvard", email: "noahschiro@g.harvard.edu", equal: true),
)

#show: neurips2026.with(
  title: [Predicting Low-Carbon Hours for Data-Center Computing],
  authors: (authors, affls),
  keywords: ("Carbon-Aware Computing", "Data Centers", "Grid Carbon Intensity", "Learning to Rank", "Machine Learning"),
  abstract: [todo],
  bibliography: bibliography("main.bib"),
  bibliography-opts: (title: none, full: true),
  accepted: none, // false = anonymous double-blind mode (hides authors)
)

#show ref: it => {
  let el = it.element
  if el != none and el.func() == figure {
    strong(it)
  } else {
    it
  }
}

#show figure.caption: it => {
  strong(it.supplement)
  strong([ #it.counter.display(it.numbering)])
  it.separator
  it.body
}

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

== Feature Engineering and Preprocessing
Building on our EDA, we constructed seven numerical predictors: day-ahead demand forecasts and 48-hour lagged measurements of demand, natural gas generation, nuclear generation, wind generation, solar generation, and carbon intensity. This feature set captures recurring temporal patterns and historical grid conditions without relying on same-day measurements unavailable at scheduling time. Calendar features included hour of day, season, and a weekend indicator to capture temporal patterns identified during our EDA.

For our linear regression and ridge regression models, we standardized numerical variables and dummy-encoded categorical variables, including our hour-by-season and hour-by-weekend interactions. Standardization accounts for Ridge regression's sensitivity to predictor scale @hastie2009elements. These interactions allow hourly carbon intensity patterns to vary across seasons and day types. For our tree-based models, we retained the original numerical scales, encoded hour as an integer, and one-hot encoded our season predictor. Since decision trees can capture nonlinear relationships and interactions through successive splits, explicit interaction terms were unnecessary @hastie2009elements. Lastly, all fitted preprocessing transformations were learned only from the corresponding training dataset to prevent data leakage.

== Candidate Models
We considered five models with varying levels of complexity.

- *Multiple Linear Regression:* Our Milestone 3 baseline estimates carbon intensity as a linear combination of predictors by minimizing the residual sum of squares @hastie2009elements. Its interpretability provides a useful reference model for evaluating our more complex models.

- *Ridge Regression:* Ridge introduces an $L_2$ penalty on regression coefficients, shrinking their magnitudes to reduce sensitivity to multicollinearity @hoerl1970ridge. Ridge regression is particularly suitable given the strong correlations observed among our historical grid predictors.

- *Random Forest:* Random Forest averages predictions from decision trees trained on bootstrap samples with randomized feature selection @breiman2001random. This captures nonlinear relationships and interactions while reducing individual tree variance.

- *Gradient Boosting:* Gradient Boosting sequentially fits decision trees to improve predictions by minimizing a specified loss function @friedman2001greedy.

- *LambdaRank:* Unlike the regression models, LambdaRank directly addresses the relative ordering of observations rather than predicting absolute carbon intensity @burges2006learning.

== Learning-to-Rank: AC209A Extension
Our methodological extension beyond the course material is LambdaRank, implemented using LightGBM @ke2017lightgbm. Each day forms a query group containing 24 hourly observations, with binary relevance labels that identify the four lowest-carbon hours.

The LambdaRank model constructs pairwise ranking gradients weighted by how much changing an ordering affects a ranking-quality metric, such as normalized discounted cumulative gain (NDCG). If relevant observations are ordered incorrectly near the top of a ranking, they receive greater emphasis.

This formulation aligns with our scheduling objective: identifying the four cleanest hours does not require accurate predictions of their absolute carbon intensities. With LambdaRank, we select the four highest-scoring hours, whereas regression-based models select the four lowest predicted intensities.

== Training and Evaluation

For our training-validation-test split, we partitioned complete days chronologically into approximately 70% training, 15% validation, and 15% testing. Days containing missing predictor values were excluded to preserve complete daily scheduling groups.

For hyperparameter tuning, we used 5-fold cross-validation (CV) within the training period, with each fold consisting of a contiguous block of days @hastie2009elements. Entire days were kept together to preserve the daily ranking structure. Although this approach does not strictly replicate forward-looking forecasting, our subsequent chronological validation and testing provide out-of-sample temporal evaluations.

We selected the Ridge regularization parameter by minimizing mean cross-validation RMSE over 25 logarithmically spaced values. We tuned Random Forest and Gradient Boosting sequentially over their key hyperparameters using RMSE, while LambdaRank was tuned using Precision\@4.

#v(8pt)

#figure(
  {
    set text(size: 9pt)
    table(
      columns: (1fr, 2.5fr),
      align: (left, left),
      inset: (x: 6pt, y: 4pt),
      stroke: none,

      table.hline(stroke: 1pt),

      table.header([*Model*], [*Final hyperparameters*]),

      table.hline(stroke: 0.5pt),

      [Linear Regression], [OLS with intercept],
      [Ridge], [$alpha = 56.2341$],
      [Random Forest], [100 trees, depth 12, minimum leaf size 2, feature fraction 0.75],
      [Gradient Boosting], [100 trees, learning rate 0.2, depth 2],
      [LambdaRank], [15 leaves, learning rate 0.1, 50 trees],

      table.hline(stroke: 1pt),
    )
  },
  kind: table,
  caption: [Final model configurations selected using training-period cross-validation, except for the untuned linear regression baseline.],
) <tab-hyperparameters>

#v(8pt)

We evaluated regression accuracy using root mean squared error (RMSE), mean absolute error (MAE), and $R^2$. We prioritized RMSE during regression model tuning to penalize larger prediction errors and used Precision\@4 to directly evaluate scheduling performance @manning2008information.

$ "Precision@4"_d = frac(|S_d inter T_d|, 4) $

where $S_d$ denotes the four selected hours and $T_d$ denotes the four actual lowest-carbon hours on day $d$. We average this metric across days.

We additionally evaluated estimated emissions against random scheduling, fixed overnight scheduling, 48-hour persistence, and an ideal schedule with perfect knowledge of carbon intensity. We selected the model based on validation performance, refitted it on the combined training and validation periods with unchanged hyperparameters, and evaluated it once on the held-out test period.

= Results and interpretation

== Validation Performance and Model Selection

As shown in @fig-validation-precision, Ridge regression achieved the highest Precision\@4 among our candidate models at 47.10%, followed by multiple linear regression at 46.43%, Gradient Boosting at 43.34%, Random Forest at 41.31%, and LambdaRank at 37.84%.

#figure(
  image("../presentation_figures/figure3_validation_precision.png", width: 100%),
  caption: [Validation Precision\@4 across candidate models and scheduling benchmarks over 259 complete days.],
) <fig-validation-precision>

Compared to our Milestone 3 linear regression baseline, Ridge improved Precision\@4 by 0.67 percentage points. Although modest, this improvement gave Ridge the highest validation Precision\@4 and estimated emissions savings of 3.16% relative to fixed overnight scheduling.

Interestingly, despite directly optimizing a ranking-based objective, LambdaRank underperformed all four regression models. These results show that greater model complexity and closer alignment between the training objective and scheduling task do not necessarily improve out-of-sample performance.

== Understanding Ridge Regression's Performance

One possible explanation for Ridge's performance is its ability to reduce sensitivity to multicollinearity among our historical grid predictors. As shown in @fig-coefficient-stability, Ridge reduced coefficient variability across cross-validation folds for six of the seven numerical predictors; lagged wind generation was the only exception.

#figure(
  image("../presentation_figures/figure4_coefficient_stability.png", width: 100%),
  caption: [Comparison of standardized coefficient variability across cross-validation folds for linear and Ridge regression. Lower values indicate greater coefficient stability.],
) <fig-coefficient-stability>

Greater coefficient stability suggests that Ridge is less sensitive to changes in the training data. Regularization may have also reduced fluctuations in predicted carbon intensity that could otherwise change the ordering of hours with similar intensities.

Furthermore, our explicit hour-by-season and hour-by-weekend interactions, combined with our 48-hour lagged predictors, captured recurring patterns in grid carbon intensity. This may explain why the additional flexibility of Random Forest and Gradient Boosting did not improve validation performance.

Given its scheduling performance, coefficient stability, and relatively simple structure, we selected Ridge as our final model.

== Held-Out Test Performance

After refitting Ridge on the combined training and validation periods, we evaluated its performance on 256 previously unseen days. Our final model achieved a Precision\@4 of 53.22%, correctly identifying approximately 2.13 of the four cleanest hours per day. In comparison, 48-hour persistence achieved 51.27%, random scheduling achieved 16.67%, and fixed overnight scheduling achieved only 5.57%. Ridge also achieved a test $R^2$ of 0.7552.

#figure(
  image("../presentation_figures/figure5_test_emissions_savings.png", width: 100%),
  caption: [Estimated emissions savings relative to fixed overnight scheduling across the held-out test period. The ideal schedule represents the maximum achievable savings under our simulation assumptions.],
) <fig-test-emissions>

As shown in @fig-test-emissions, Ridge reduced estimated emissions by 7.47% compared with fixed overnight scheduling, 6.17% relative to random scheduling, and 0.41% compared with 48-hour persistence. Furthermore, Ridge captured 81.07% of the maximum possible emissions savings relative to overnight scheduling and produced lower estimated emissions than overnight scheduling on 90.23% of the test days.

Estimated emissions savings relative to overnight scheduling also vary by season, reaching 9.93% in spring, 8.48% in winter, 7.01% in fall, and 5.38% in summer. These findings are consistent with our EDA, which identified afternoon hours as generally cleaner during winter and spring. However, Ridge did not outperform 48-hour persistence during summer, showing how its advantages vary across seasonal grid conditions.

Although the improvement over persistence was relatively small, these results demonstrate the potential benefits of adaptive scheduling while highlighting persistence as a competitive benchmark. Moreover, our results show that identifying all four cleanest hours is not necessary to achieve substantial estimated emissions savings.

= Conclusions

- not sure what to say here. This is effectively a time series problem, and we
kinda encoded linear / ridge as a time series model so it makes sense.

= Broader impact

Probably want a note here about estimated emissions this could save. The last
model that I know of that published emissions numbers was #link("https://huggingface.co/meta-llama/Llama-3.1-405B")[Llama 3.1 405B].
That used about 8,930 tons of CO2eq. If our estimate is correct, that we could
save abut 3\% on emissions, that is about 270 tons of CO2eq that could be saved,
just for this one model.
