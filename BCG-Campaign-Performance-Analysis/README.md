# BCG Campaign Performance Analysis

Work from BCG's **Introduction to Data for Decision Makers** job simulation on [Forage](https://www.theforage.com/), completed December 3, 2026. The client and data are simulated.

**The question:** which marketing channel and campaign version should a client prioritize to win new customers?

![Recommendation slide: Email drives new-customer acquisition](bcg-campaign-recommendation-slide.png)

## The data

One week of campaign interactions: **500 interactions**, 213 of them from new customers, across three channels (Email, Instagram, Web Banner) and two campaign versions (A and B). Each row records the channel, campaign, customer type, whether the customer converted, time on site and sales.

## What I did

1. **Explored the data in Excel** with pivot tables: sales by channel, sales by campaign, and sales by channel and campaign together.
2. **Built a live summary sheet**: total sales, interactions, conversion rate and average sale per conversion, all calculated from the raw data with formulas.
3. **Focused on new customers**, the client's goal: calculated the conversion rate for each channel + campaign pair (new customers converted ÷ new-customer interactions).
4. **Turned the findings into one decision slide** for the client, with a clear recommendation and its limits.

## Findings

| | Result |
|---|---|
| Total sales | $14,659.60 |
| Best channel by sales | Email ($7,909.31), ahead of Instagram ($3,873.41) and Web Banner ($2,876.88) |
| Best campaign by sales | B ($8,790.04) vs A ($5,869.56) |
| Best conversion rate | Email + B: 64.5% (20 of 31 new customers) |
| Most new customers won | Email + A: 29 |
| Email's share | 53% of new customers won from 37% of interactions |

## Recommendation

**Prioritize Email, with Campaign B as the higher-converting version.** Test B at a larger volume first, because its sample is small (31 new-customer interactions).

**Caveat:** this is one week of data, and the campaign differences were not tested for statistical significance.

## Files

| File | What it is |
|---|---|
| [bcg-campaign-data-analysis.xlsx](bcg-campaign-data-analysis.xlsx) | Raw data, pivot tables, pivot charts and the summary sheet |
| [bcg-campaign-recommendation-slide.pptx](bcg-campaign-recommendation-slide.pptx) | The client recommendation slide |
| [bcg-campaign-recommendation-slide.png](bcg-campaign-recommendation-slide.png) | Image of the slide (shown above) |

Certificate: [BCG Forage job simulation](https://github.com/atoz-guy/atoz-guy/tree/main/training/Forage#introduction-to-data-for-decision-makers-job-simulation-bcg)

**Skills:** Excel pivot tables and charts · Conversion analysis · Campaign performance analysis · Data storytelling · Communicating findings
