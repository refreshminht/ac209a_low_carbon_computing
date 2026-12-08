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
  title: [Formatting Instructions For NeurIPS 2026],
  authors: (authors, affls),
  keywords: ("Machine Learning", "NeurIPS"),
  abstract: [todo],
  bibliography: bibliography("main.bib"),
  bibliography-opts: (title: none, full: true),
  accepted: none,  // false = anonymous double-blind mode (hides authors)
)

= Background

- mention data center build out (cite and put in bib)
- mention that energy mix varies throughout the day and why (this is just in our
data. Cite and put in bib)

= Motivation

- scheduling with our model could mitigate emissions from energy use, if it is
effective.

= Problem statement

Can a model learn the top-4 lowest-carbon hours within a day for the purposes of
scheduling compute workloads in a data center? 

= Data and EDA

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
