# Bike Sharing Services Analysis | SQL & Power BI

## The business problem

A bike-sharing operator runs a network of **200 stations across five cities**, with **1,000 bikes** and **5,000 registered users**. Management needs to make connected decisions: where to position bikes, how to protect the strongest sources of recorded receipts, which customer behaviours deserve attention, and where maintenance effort should be focused.

The central question for this project is:

> **How can the operator protect revenue and improve bike availability across its station network while reducing avoidable maintenance downtime?**

This is not just a dashboard of totals. The analysis connects revenue, trips, customer records, station flows and maintenance history to identify what the available data says, what it means for the business, and which actions management could test next.

## Decisions this analysis is designed to support

| Management decision | Question this analysis helps answer | Evidence to monitor |
|---|---|---|
| Revenue strategy | Which payment stream contributes most to recorded receipts, and where should customer economics be investigated? | Subscription share, pay-per-ride share, fines, revenue per paying user, renewal and repeat activity |
| Network operations | Which stations repeatedly receive more bikes than they send out, or send out more than they receive? | Station net flow, station-by-hour demand, stock-outs, full docks and inventory snapshots |
| Customer strategy | How do trip-level ride labels differ from the subscription category registered by each customer? | Trips by `Ride_Type`, users by `Subscription_Type`, repeat activity and payer-level revenue |
| Fleet and maintenance | Which reported issue types account for the largest number of maintenance rows and downtime hours? | Issue counts, recorded downtime, repeat faults and repair turnaround |
| Reporting quality | Which dashboard KPIs are reliable enough to guide an operating decision? | Data-quality exceptions, capacity validation, date coverage and measure definitions |

## What was analysed

Seven related datasets were used:

| Dataset | Records | Role in the analysis |
|---|---:|---|
| Trips | 50,000 | Trip demand, duration, distance, ride labels and station arrivals/departures |
| Users | 5,000 | Customer profile and registered subscription category |
| Bikes | 1,000 | Bike inventory and bike type |
| Stations | 200 | Station city, location, stated capacity and reported available bikes |
| Revenue | 5,000 | Subscription and pay-per-ride fares, plus fines |
| Maintenance | 10,000 | Reported maintenance issue and downtime records |
| Weather | 8,760 | City-level weather observations for exploratory context |

**Tools:** MySQL 8.0+ for validation and analysis; Power BI for data modelling, DAX and interactive reporting; PowerPoint for the executive business review.

## Business insights and what they mean

### 1. Subscriptions are the largest recorded fare stream

The data contains **$136,064.69 in fares** and **$5,795.00 in fines**, giving **$141,859.69 in recorded receipts**. Subscription fares contribute **57.9%** of receipts, pay-per-ride fares contribute **38.0%**, and fines contribute **4.1%**. There are **3,159 distinct users** in the revenue records.

**Business meaning:** subscriptions are the largest recorded fare stream in this dataset. The business should understand which registered customer groups renew and return, rather than assuming that the current mix alone proves customer retention or lifetime value.

**Recommended action:** track renewal rate, repeat trips and revenue per paying user by the registered `Subscription_Type`. Treat fines separately from fares when reviewing core customer economics.

### 2. Network-wide hourly demand is relatively even

The highest hourly count is **2,145 trips at 08:00**. The lowest is **2,030 trips at 18:00**. The average across the 24 hours is **2,083 trips per hour**. Weekdays account for **35,494 trips (71.0%)**, compared with **14,506 (29.0%)** on weekends.

**Business meaning:** the network does not show a large single hourly peak. A simple rule that redistributes the whole fleet around conventional commute hours may miss local differences between stations.

**Recommended action:** plan redistribution with station-by-hour histories and time-stamped inventory. Measure whether pilots reduce stock-outs and full-dock events.

### 3. Station flows identify where to investigate rebalancing

Net flow is calculated as **arrivals minus departures** across the recorded trip period. The strongest positive flows include Station 1 (**+65**), Station 175 (**+64**) and Station 105 (**+62**). The strongest negative flows include Station 148 (**-63**), Station 102 (**-62**) and Station 173 (**-54**).

**Business meaning:** these stations experienced a directional difference between trips ending and trips starting during the analysis period. The pattern is a signal for operational investigation, not proof of today's bike inventory or available capacity.

**Recommended action:** compare repeated station-hour flow with actual inventory snapshots before changing dispatch plans. Pilot collection and replenishment at stations where the imbalance persists.

### 4. Trip labels and registered subscription tiers are not interchangeable

Trip labels are **Casual: 25,074 (50.1%)**, **Monthly: 14,977 (30.0%)** and **Yearly: 9,949 (19.9%)**. A comparison with the linked user record shows **31,901 of 50,000 trips (63.8%)** where `Ride_Type` differs from `Subscription_Type`.

Average trip duration and distance are very similar across the three ride labels. The values are approximately 32 minutes and 5.25-5.27 km.

**Business meaning:** the trip category describes the recorded ride; the subscription field describes the registered user. Using one as a replacement for the other would distort customer segmentation.

**Recommended action:** use `Subscription_Type` for customer-level acquisition and retention analysis, and `Ride_Type` for trip-level behaviour. Confirm the business definitions with the data owner before interpreting the mismatch as an error.

### 5. Flat tires and brake issues are the largest recorded maintenance categories

The maintenance file contains **10,000 records** and **240,037 recorded downtime hours**. Flat tires account for **2,586 rows and 62,166 hours**; brake issues account for **2,527 rows and 61,158 hours**.

**Business meaning:** flat tires and brake issues are the largest recorded issue categories by count and recorded downtime in the supplied maintenance table. This does not prove why the failures happened or whether they are concentrated at a particular station.

**Recommended action:** review maintenance source logs, then prioritize inspection and parts readiness for the high-volume categories. Track downtime, repeat faults and turnaround by bike after the event data is made reliable.

## Analysis and project outputs

### SQL

The five SQL scripts are arranged in the order used for the analysis:

1. **Data exploration:** table volumes, missing values, duplicate IDs, foreign-key checks, station capacity checks and date coverage.
2. **Data cleaning and integrity:** diagnostic checks for duplicate records, nulls, invalid durations/distances and repeated maintenance rows. The scripts do not run destructive `DELETE` or `UPDATE` statements.
3. **Demand analysis:** hourly demand, weekday/weekend comparison, station net flow and station-level departure-hour patterns.
4. **User segmentation:** trip behaviour by `Ride_Type`, comparison with registered `Subscription_Type`, top trip-frequency users and user-tier counts.
5. **Maintenance analysis:** recorded issue counts, seasonal counts from maintenance dates, maintenance rows by bike and a separate 2023 trip-exposure summary.

### Power BI

The supplied PBIX contains the interactive report. The reviewed DAX reference documents safer KPI definitions and names. See the screenshots for the Executive Overview, Demand Analysis, Customer Segmentation and Weather Analysis pages, plus the data model diagram.

**Important Power BI status:** the PBIX in this repository is the supplied original file; it has not been edited in this package. Before using it as a decision-ready report, correct and re-test the city revenue matrix (the original screenshot repeats network totals by city), the station availability KPI, `KM Between Repairs`, and the station-level maintenance measures. The reviewed DAX notes describe the safer definitions, but those corrections are not automatically applied to the PBIX.

### Executive presentation

The executive presentation translates the analysis into a management narrative: revenue mix, customer labels, demand, station flow, fleet health, measurement integrity, recommendations and a 90-day action plan.

## Important data limitations and KPI guardrails

These limitations are kept visible because a precise-looking KPI is not useful if its definition or source values are unreliable.

- **Recorded receipts are not profit.** The total combines fare amounts and fines; no operating costs or margins are provided.
- **Maintenance and trip periods do not align.** Trips span 2023-01-01 to 2023-12-31; maintenance spans 2022-01-02 to 2023-01-01. Do not use the two datasets for same-period reliability comparisons.
- **Maintenance duplicate rows need source review.** Two excess exact duplicate rows were found. The included analysis keeps the raw records because no maintenance event primary key or source-log confirmation is supplied.
- **Station capacity values need investigation.** 72 of 200 stations report available bikes above stated capacity. The simple 80.47% bikes-to-capacity ratio is not presented as a validated availability KPI.
- **Station flow is historical, not live inventory.** Arrivals minus departures measures directional flow over the trip records; it does not provide a current bike count.
- **`Ride_Type` and `Subscription_Type` differ.** They exist at different grains and should be used for different questions.
- **`KM Between Repairs` is not calculated.** Dividing all trip distance by maintenance rows is not distance travelled by a bike between successive repair events.
- **Maintenance location is not established.** The data does not identify the bike's verified station at the maintenance timestamp, so station-level incident attribution and concurrent unavailable-fleet estimates are not reported.
- **Weather coverage is uneven.** The weather file contains 8,760 observations across 2023, with city-days ranging from 1 to 12 hourly observations. Weather findings are exploratory; the coefficients in the original presentation should be reconciled to a reproducible aggregation method before being relied upon.
- **No predictive maintenance model, customer lifetime value model or verified trip-purpose classification was built.**

## Repository structure

```text
bike-sharing-services-analysis-sql-power-bi/
├── README.md
├── data/
│   ├── Final_Trips_Data.csv
│   ├── Final_Users_Data.csv
│   ├── Final_Bikes_Data.csv
│   ├── Final_Stations_Data.csv
│   ├── Final_Maintenance_Data.csv
│   ├── Final_Revenue_Data.csv
│   └── Final_Weather_Data.csv
├── sql/
│   ├── 01_Data_Exploration.sql
│   ├── 02_Data_Cleaning.sql
│   ├── 03_Demand_Analysis.sql
│   ├── 04_User_Segmentation.sql
│   └── 05_Maintenance_Analysis.sql
├── powerbi/
│   ├── Bike_Sharing_Analysis_Dashboard.pbix
│   └── DAX_Measures.md
├── presentation/
│   └── Bike_Sharing_Executive_Presentation.pptx
├── documentation/
│   ├── Data_Dictionary.pdf
│   ├── SQL_Analysis_Results.pdf
│   └── Data_Model.png
└── screenshots/
    ├── Executive_Overview.png
    ├── Demand_Analysis.png
    ├── Customer_Segmentation.png
    └── Weather_Analysis.png
```

## How to reproduce the SQL analysis

1. Create a MySQL database named `bike_sharing_analysis`.
2. Import the seven CSV files into tables using these names: `final_trips_data`, `final_users_data`, `final_bikes_data`, `final_stations_data`, `final_maintenance_data`, `final_revenue_data` and `final_weather_data`.
3. Use the data dictionary to confirm column names and types.
4. Run the five scripts in `sql/` in numeric order. They are designed for MySQL 8.0+ and are read-only; review the output before making data changes.
5. Open the PBIX in Power BI Desktop and verify model relationships, filter context and the KPI guardrails documented in `powerbi/DAX_Measures.md`.

## Before making the repository public

The supplied CSVs include customer-level IDs and demographic attributes such as age, gender and city. This package preserves the uploaded files but does not establish their licence, origin or permission for public redistribution. Confirm that the dataset terms allow publication and that no real customer information is exposed before pushing the `data/` folder to a public GitHub repository.

---

**Project focus:** turn operational data into decisions about revenue quality, customer understanding, station balancing and fleet maintenance - while clearly stating what the data can and cannot prove.
