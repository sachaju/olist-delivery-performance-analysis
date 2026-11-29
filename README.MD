# Delivery Performance and Late-Delivery Risk on a Brazilian Marketplace

An analysis of about 96,000 delivered orders from the Olist marketplace (2016–2018): how often deliveries miss the date promised to the customer, where and with which sellers it happens, what it does to customer reviews, and whether late deliveries can be predicted at the moment an order is placed.

**Tools:** SQL (SQLite, DB Browser), Python (pandas, scikit-learn, matplotlib), Jupyter, Power Bi

![Delivery overview](images/page1_overview.png)
---

## Business question

Customers complain about late deliveries. What is going on, where, and with which sellers? How much satisfaction does it cost? And can the risky orders be spotted before they ship?

## Key findings

**1. Level of delay.** 6.77% of delivered orders (6,534 of 96,470) arrive after the promised date, measured at day level. Orders take 12.6 days on average against 23.7 days promised, so the platform's promises are generous: "late" here means a broken promise, not a slow delivery.

**2. Geography.** Late deliveries are concentrated in the Northeast: AL 21.4%, MA 17.4%, SE 15.2%, PI 13.9%, CE 13.8% and BA 12.2%, plus RJ at 12.1%. SP, which accounts for 42% of orders, is at 4.5%. (States with more than 200 orders; 4 small states were left out.)

**3. Distance matters, but it is not the whole story.** The late rate rises from 4.5% for deliveries under 100 km to 12.0% above 2,000 km, and the average delivery time from 6.5 to 21.2 days. In Rio de Janeiro (RJ), the late rate is roughly twice the national rate at the same distance (11.97% against 6.11% for 100–500 km, and 14.16% against 7.12% for 500–1,000 km), so distance alone does not explain it.

**4. Impact on reviews.** Lateness is strongly associated with worse ratings:

| Delivery vs promise | Orders | Average rating | Share of 1–2 star reviews |
|---|---|---|---|
| On time or early | 89,443 | 4.29 | 9.3% |
| 1–3 days late | 1,852 | 3.29 | 32.1% |
| 4–7 days late | 1,748 | 2.10 | 67.7% |
| More than 7 days late | 2,781 | 1.70 | 79.3% |

![Drivers and impact](images/page2_drivers.png)


**5. Sellers.** 621 sellers have at least 30 orders (83% of all orders). I flagged the 54 whose late rate exceeds twice the national rate (above 13.5%). They handle 4.5% of orders but account for 11.3% of late deliveries, and their average rating is lower (3.80 against 4.21). The flip side: 89% of late deliveries come from other sellers, so lateness is mostly a systemic issue rather than a handful of bad actors.

![Seller watchlist](images/page3_sellers.png)

## Can late deliveries be predicted at order time?

Partly, but not reliably over time.

**Setup.** Target: late or not. Variables: only what is known when the order is placed (distance, freight value, weight, volume, number of items, promised delivery time, product category, customer and seller state, day of week). Orders were split by date: 70% oldest for training, 15% for validation, and the most recent 15% for a final test used once. I compared a logistic regression with gradient boosting, ran a grid search with time-based cross-validation, and tested variants (with or without month, coordinates and price).

**Results.**

| | AUC | PR AUC (random = 0.043) | Late orders caught in the top 20% (random = 20%) |
|---|---|---|---|
| Validation | 0.754 | 0.121 | 51.9% |
| **Test (most recent period)** | **0.669** | **0.081** | **31.1%** |

On validation, the model ranked orders well and the simplest model was as good as the more complex one. On the test period it was still better than chance but much weaker. If the 10% riskiest orders are flagged, only 132 of 620 late orders are caught, with 1,316 false alarms. Assuming a missed late delivery costs 10 times a false alarm, the model's total cost is 6,196 against 6,200 for doing nothing: no practical gain.

**Why the drop.** The test period behaves differently from the data the model learned on. Promised delivery times were shorter (18.5 days against about 25) and deliveries faster (8.4 days against 10.8–13.8). The relationship between distance or freight and lateness even reversed on the test period, and the late rate climbed from 1% in late June to 3.4% in July and 6.2% in August while the model's AUC fell month after month (0.72, 0.66, 0.61). I could not identify the cause with this data. The validation score was also optimistic because variables were chosen on it, so the test result is the figure to retain.

## Recommendations

1. **Revisit the promised delivery dates in the Northeast** (AL, MA, SE, PI, CE, BA), where actual delivery times regularly exceed the promise.
2. **Follow up with the 54 flagged sellers**, while expecting limited impact on the overall late rate.
3. **Investigate Rio de Janeiro**, where lateness is about twice the national level at comparable distances.
4. **Do not use the current predictive model operationally.** A usable version would need frequent retraining on recent data, carrier, route and seller-history features, and monitoring for drift.

## Limitations

- Each order is attributed to the seller of its first item (1,278 orders have several sellers).
- Locations are the centre of each postal code, not exact addresses.
- Lateness is measured against the date promised by the platform, and the margin of that promise varies by state.
- Only delivered orders are analysed, so the analysis cannot see orders that were never delivered.
- Data covers 2016–2018. All results are associations, not proven causes.
- The cost ratio used for the alert threshold (10 to 1) is an assumption; the value of any model depends on it.

## Repository structure

```
sql/                     numbered SQL queries (cleaning, analysis table, analyses)
notebooks/model_retard.ipynb   prediction model, evaluation and diagnostics
docs/data_decisions.md   every data-cleaning and analysis decision, with numbers
requirements.txt         Python dependencies
```

## How to reproduce

1. Download the *Brazilian E-Commerce Public Dataset by Olist* from Kaggle and import the nine CSV files into a SQLite database (DB Browser), with the prefix `raw_`.
2. Run the SQL files in `sql/` in numerical order. The last of the data-preparation steps creates the table `fact_orders`; export it to `data/fact_orders.csv`.
3. Create an environment, run `pip install -r requirements.txt`, and run `notebooks/model_retard.ipynb` from top to bottom.

Every cleaning decision and the reason for it are documented in [`docs/data_decisions.md`](docs/data_decisions.md).

## Data source

Brazilian E-Commerce Public Dataset by Olist (Kaggle). Raw data is not included in this repository.