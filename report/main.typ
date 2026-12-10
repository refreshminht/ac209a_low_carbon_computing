#import "@preview/bloated-neurips:0.8.0": appendix, botrule, midrule, neurips2026, paragraph, toprule, url

#let affls = (
  harvard: (
    department: "Canvas Project Group 14",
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
  title: [Predicting Low-Carbon Hours for \ Data-Center Computing],
  authors: (authors, affls),
  keywords: ("Carbon-Aware Computing", "Data Centers", "Grid Carbon Intensity", "Learning to Rank", "Machine Learning"),
  abstract: [Data centers are expanding rapidly, and U.S. data-center electricity use more than doubled between 2018 and 2023. Because the carbon intensity of electricity changes throughout the day, flexible batch workloads could shift to cleaner hours if those hours can be predicted in advance. Using hourly EIA data for the PJM grid, we predict each day's four lowest-carbon hours using only information available beforehand. We compare linear regression, Ridge, Random Forest, Gradient Boosting, and LambdaRank against simple scheduling rules. On held-out test days, Ridge reduced estimated emissions by about 7.5% relative to fixed overnight scheduling, though a simple 48-hour persistence rule performed nearly as well. Our results suggest that carbon-aware scheduling is a promising way to reduce computing emissions.],
  bibliography: bibliography("main.bib"),
  bibliography-opts: (title: [References], full: true),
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
  [: ]
  it.body
}

= Background

The rapid expansion of data centers and the resulting growth in electricity demand have raised growing environmental concerns in recent years. U.S. data-center electricity consumption increased from approximately 76 terawatt-hours in 2018 to 176 terawatt-hours in 2023, rising from 1.9% to 4.4% of national electricity consumption @shehabi2024datacenter. Data centers are fundamental to our growing reliance on cloud storage and artificial intelligence, and demand for this infrastructure is likely to continue increasing. This expansion makes it more important than ever to find ways to reduce carbon emissions associated with computing while preserving the services that depend on data centers.

Grid carbon intensity, the amount of CO₂ emitted per unit of electricity, varies over time as the generation mix (like solar, coal, and natural gas) changes. In our data from PJM, the regional transmission organization serving all or part of 13 states and the District of Columbia, it follows a daily cycle: demand is lowest overnight and peaks in the evening; nuclear output stays nearly constant, so it covers a larger share of generation when demand is low; solar generation is available only in daylight; and natural gas plants ramp up and down to follow demand (@eia2026pjm; @fig-mix).

#figure(
  image("../presentation_figures/figure1_generation_mix.pdf", width: 100%),
  caption: [Average hourly generation by source (a) and the resulting carbon intensity (b) in the training period. Nuclear output is nearly constant, so overnight hours are cleanest; natural gas follows demand, making evenings dirtiest.],
) <fig-mix>

= Motivation

One opportunity to reduce carbon emissions from computing is to change when flexible computing workloads run. Workloads that can tolerate delays, such as some batch-processing and model-training jobs, could operate during lower-carbon hours. #cite(<radovanovic2021carbon>, form: "prose") demonstrate a practical implementation of this approach through Google's carbon-aware computing system, which uses forecasts to shift flexible workloads while maintaining daily computing capacity. The potential benefit comes from changing the timing of electricity consumption, rather than necessarily reducing its total amount.

To take advantage of this opportunity, a schedule must be chosen before the cleanest hours are known, so the hours must be predicted. We study this problem on the PJM grid, using historical grid data and day-ahead forecasts to schedule a simulated flexible workload. The question matters to data-center operators and organizations running flexible computing jobs, and to communities affected by emissions from electricity generation.

= Problem Statement

Can historical grid data and day-ahead forecasts inform a smarter, lower-carbon schedule for data-center workloads? We predict the four lowest-carbon hours of each day on the PJM grid, and ask whether scheduling a flexible four-hour workload in those hours saves more estimated emissions than simple rules, such as always running overnight or reusing the cleanest hours from 48 hours earlier. We assume the workload can pause and resume, so the four hours need not be consecutive, and each schedule may use only information available before the day begins. Our target is EIA's estimated hourly production-based carbon intensity (lbs CO₂/kWh). Each observation is one hour in the PJM balancing authority, and each day we label its four lowest-intensity hours as 1 and the rest as 0. This label defines the true cleanest hours that every model is evaluated against, and it is the training target for our ranking model. This production-based measure does not adjust for imports or exports, but PJM is a net exporter in about 96% of hours, and EIA's consumption-based intensity has a correlation of 0.999 with our target.

= Data and EDA

We use hourly PJM electricity data from the EIA-930 Hourly Electric Grid Monitor @eia2026pjm, restricting our analysis to January 1, 2022--November 1, 2026. The dataset includes demand, demand forecasts, generation by source, electricity exchanges, and estimated emissions. We excluded 22 of 1,766 days (1.2%): ten daylight-saving transition days, seven with missing hours, and five days with physically implausible nuclear, natural gas, or demand values. Removing whole days preserved a consistent 24-hour scheduling task and avoided imputing values that could change which hours were labeled cleanest. The cleaned dataset contains 41,856 hourly observations across 1,744 days.

Training-period EDA shaped three modeling decisions. First, the cleanest hours vary by season and day type (@fig-hourly). Overnight hours are cleanest overall, while afternoon hours become more favorable in winter, spring, and on weekends. This motivated hour × season and hour × weekend interactions. Second, same-hour generation strongly determines carbon intensity (R² = 0.999), but is unavailable when making a day-ahead schedule. We therefore excluded these measurements. Carbon intensity remains correlated with its value 48 hours earlier (r = 0.80), motivating lagged grid features alongside demand forecasts and calendar variables. Third, strong correlations among lagged predictors, including demand and net generation (r ≈ 0.99), motivated removing near-duplicates and testing regularization. Finally, scheduling gains have a limited ceiling under our simulation assumptions. Relative to random scheduling, overnight scheduling reduces estimated emissions by 2.1%, compared with 4.9% for a perfect schedule. This leaves approximately 2.9% additional savings relative to the overnight benchmark against which to assess more complex models.

#figure(
  image("../presentation_figures/figure2_hourly_patterns.pdf", width: 100%),
  caption: [Average hourly carbon intensity in the training period. (a) Overnight hours are cleanest in summer and fall, while afternoon hours are cleanest in winter and spring. (b) Weekends are cleaner overall, with the cleanest hours in the afternoon.],
) <fig-hourly>

= Methods

== Feature Engineering and Preprocessing
Building on our EDA, we constructed seven numerical predictors: day-ahead demand forecasts and 48-hour lagged measurements of demand, natural gas generation, nuclear generation, wind generation, solar generation, and carbon intensity. This feature set captures recurring temporal patterns and historical grid conditions without relying on same-day measurements unavailable at scheduling time. Calendar features included hour of day, season, and a weekend indicator to capture temporal patterns identified during our EDA.

For our linear regression and Ridge regression models, we standardized numerical variables and dummy-encoded categorical variables, including our hour-by-season and hour-by-weekend interactions. Standardization accounts for Ridge regression's sensitivity to predictor scale @hastie2009elements. These interactions allow hourly carbon intensity patterns to vary across seasons and day types. For our tree-based models, we retained the original numerical scales, encoded hour as an integer, and one-hot encoded our season predictor. Since decision trees can capture nonlinear relationships and interactions through successive splits, explicit interaction terms were unnecessary @hastie2009elements. Lastly, all fitted preprocessing transformations were learned only from the corresponding training dataset to prevent data leakage.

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

We selected the Ridge regularization parameter by minimizing mean cross-validation RMSE over 25 logarithmically spaced values. We tuned Random Forest and Gradient Boosting sequentially over their key hyperparameters using RMSE, while LambdaRank was tuned using Precision\@4. We implemented the regression and tree-based models in scikit-learn @pedregosa2011scikit and LambdaRank in LightGBM @ke2017lightgbm. The final configurations are listed in @tab-hyperparameters.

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

= Results and Interpretation

== Validation Performance and Model Selection

As shown in @fig-validation-precision, Ridge regression achieved the highest Precision\@4 among our candidate models at 47.10%, followed by multiple linear regression at 46.43%, Gradient Boosting at 43.34%, Random Forest at about 41%, and LambdaRank at 37.84%.

#figure(
  image("../presentation_figures/figure3_validation_precision.png", width: 100%),
  caption: [Validation Precision\@4 across candidate models and scheduling benchmarks over 259 complete days.],
) <fig-validation-precision>

Compared to our Milestone 3 linear regression baseline, Ridge improved Precision\@4 by 0.67 percentage points. Although modest, this improvement gave Ridge the highest validation Precision\@4 and estimated emissions savings of 3.16% relative to fixed overnight scheduling.

Interestingly, despite directly optimizing a ranking-based objective, LambdaRank underperformed all four regression models.

== Understanding Ridge Regression's Performance

One possible explanation for Ridge's performance is its ability to reduce sensitivity to multicollinearity among our historical grid predictors. As shown in @fig-coefficient-stability, Ridge reduced coefficient variability across cross-validation folds for six of the seven numerical predictors; lagged wind generation was the only exception.

#figure(
  image("../presentation_figures/figure4_coefficient_stability.png", width: 100%),
  caption: [Comparison of standardized coefficient variability across cross-validation folds for linear and Ridge regression. Lower values indicate greater coefficient stability.],
) <fig-coefficient-stability>

Greater coefficient stability suggests that Ridge is less sensitive to changes in the training data. Regularization may also have reduced fluctuations in predicted carbon intensity that could otherwise change the ordering of hours with similar intensities.

Given its scheduling performance, coefficient stability, and relatively simple structure, we selected Ridge as our final model.

== Held-Out Test Performance

After refitting Ridge on the combined training and validation periods, we evaluated its performance on 256 previously unseen days. Our final model achieved a Precision\@4 of 53.22%, correctly identifying approximately 2.13 of the four cleanest hours per day. In comparison, 48-hour persistence achieved 51.27%, random scheduling achieved 16.67%, and fixed overnight scheduling achieved only 5.57%. Ridge also achieved a test $R^2$ of 0.7552.

#figure(
  image("../presentation_figures/figure5_test_emissions_savings.png", width: 100%),
  caption: [Estimated emissions savings relative to fixed overnight scheduling across the held-out test period. The ideal schedule represents the maximum achievable savings under our simulation assumptions.],
) <fig-test-emissions>

As shown in @fig-test-emissions, Ridge reduced estimated emissions by about 7.5% compared with fixed overnight scheduling, 6.17% relative to random scheduling, and 0.41% compared with 48-hour persistence. Furthermore, Ridge captured 81.07% of the maximum possible emissions savings relative to overnight scheduling and produced lower estimated emissions than overnight scheduling on 90.23% of the test days.

These savings relative to overnight scheduling are larger than the approximately 2.9% ceiling estimated during our training-period EDA because fixed overnight scheduling performed much worse during the test period. In training, overnight hours were the most reliable low-carbon hours, and overnight scheduling reduced estimated emissions by 2.1% relative to random scheduling. During the test period, however, overnight scheduling identified only 5.57% of the cleanest hours and produced 1.41% higher estimated emissions than random scheduling. As a result, a perfect schedule would have reduced estimated emissions by 9.22% relative to overnight scheduling, compared with about 2.9% in training. This shift illustrates why fixed schedules based on past patterns can become outdated as grid conditions change, while adaptive scheduling can respond to them.

Estimated emissions savings relative to overnight scheduling also vary by season, reaching 9.93% in spring, 8.48% in winter, 7.01% in fall, and 5.38% in summer. These findings are consistent with our EDA, which identified afternoon hours as generally cleaner during winter and spring. However, Ridge did not outperform 48-hour persistence during summer, showing how its advantages vary across seasonal grid conditions.

= Conclusions and Discussion

Predicting hourly carbon intensity is effectively a time-series problem, as carbon intensity depends on its recent past and on recurring daily and seasonal cycles. Our linear models include features that capture both. Lagged carbon intensity acts as an autoregressive term, the hour-by-season and hour-by-weekend interactions capture the cycles, and the day-ahead demand forecast enters as an external driver. This may help explain why Random Forest and Gradient Boosting did not improve on Ridge, since the linear model already captures the main patterns and the extra flexibility added little.

We also want to point out LambdaRank's weak validation performance as a useful lesson. Although LambdaRank led in cross-validation, it relied heavily on the demand forecast and hour of day. Lagged carbon intensity was the most important feature in our other tree-based models, but it accounted for only about 3% of LambdaRank's feature importance. This suggests that the ranker learned calendar-based rules about when clean hours usually occur—rather than tracking recent grid conditions—which worked within the training period but transferred poorly to the later validation period. As a result, directly targeting ranking performance did not improve generalization to the later validation period.

From our results, we can draw three conclusions. First, Ridge's regularization kept coefficient estimates stable despite highly correlated historical predictors, while delivering the strongest scheduling performance. We also found that historical information matters. Because carbon intensity follows persistent daily and seasonal patterns, 48-hour persistence was a highly competitive benchmark. Lastly, identifying every optimal hour is not necessary for substantial savings relative to the overnight benchmark, because many incorrect selections were close in carbon intensity to the true cleanest hours. Overall, adaptive scheduling clearly outperformed a fixed overnight schedule, reducing estimated emissions by about 7.5%.

However, we cannot claim that our model is the most effective scheduling approach. Simply reusing the cleanest hours from two days earlier performed nearly as well, and Ridge reduced estimated emissions by only 0.41% relative to this rule, a difference we did not test for statistical significance. Recent grid history therefore carries much of the predictive signal.

== Limitations

Our study has several limitations. Our savings are estimates based on average production-based carbon intensity, not marginal emissions. This means that they do not show how actual power-system emissions would change if a workload were shifted. We also assume a simplified workload that can pause and resume at no cost and has no other timing constraints within the day. Our results cover only the PJM grid in the Mid-Atlantic and Midwest, and our validation and test periods each span less than a full year.

== Future Work

In the future, we want to use marginal emissions data to better estimate real-world savings, and add realistic job constraints like deadlines or hours that have to run back to back. We also want to test our model over full years and on other grids. Finally, day-ahead weather forecasts for solar and wind could be useful predictors, since they are available before each scheduling decision.

= Broader Impact

Carbon-aware scheduling has the potential to help data centers run flexible workloads in ways that reduce the estimated emissions from computing power. Large computing workloads have such a huge scale that even small reductions are worth investigating. In our PJM test period, scheduling with Ridge reduced estimated emissions by about 7.5% relative to fixed overnight scheduling. Meta reports that there are approximately 8,930 tons of location-based CO₂-equivalent emissions from training Llama 3.1 405B alone @meta2024llama. Although our PJM results cannot be directly applied to that training run, this example highlights the environmental impact of computing at scale. If shifting workloads reduces actual power-generation emissions, benefits could extend to communities affected by electricity-related pollution. It also raises a broader question about who benefits from expanding AI infrastructure and who bears its environmental and financial costs.

Deployment could introduce risks. Delaying jobs may interfere with deadlines, and pausing and restarting workloads could consume additional energy. Also, if many operators schedule workloads during the same predicted clean hours, the combined demand of these jobs could create new peaks and changes in the generation mix that our model does not account for.

Our project connects to a broader question in sustainable computing. How much additional benefit does a complex predictive model provide over a simple scheduling rule? Ridge's small improvement over 48-hour persistence suggests that much of the benefit may be achievable without extensive model development. Carbon-aware scheduling could complement energy efficiency and cleaner electricity generation, but it does not eliminate the environmental costs of growing computing demand.

#heading(numbering: none)[Use of Generative AI]

We used Claude @anthropic2026claude and GLM-5 @zai2026glm5 to help write and debug analysis and figure code, check numerical results, and give feedback and wording suggestions on the report. All modeling decisions, results, and conclusions are our own.
