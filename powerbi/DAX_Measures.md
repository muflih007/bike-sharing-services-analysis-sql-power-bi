# Bike Sharing Services Analysis — Reviewed DAX Measures

These definitions are a reviewed replacement for the KPI notes. They assume the model uses the table and column names shown below. Confirm the relationship assumptions in Power BI Model view before replacing existing measures.

## Revenue

```dax
Total Fare Revenue =
SUM ( revenue_data[Total_Fare] )

Total Fine Revenue =
SUM ( revenue_data[Fines] )

Total Recorded Receipts =
[Total Fare Revenue] + [Total Fine Revenue]

Subscription Revenue =
CALCULATE (
    [Total Fare Revenue],
    KEEPFILTERS ( revenue_data[Payment_Type] = "Subscription" )
)

Pay-Per-Ride Revenue =
CALCULATE (
    [Total Fare Revenue],
    KEEPFILTERS ( revenue_data[Payment_Type] = "Pay-per-ride" )
)

Subscription Share of Receipts % =
DIVIDE ( [Subscription Revenue], [Total Recorded Receipts], 0 )

Pay-Per-Ride Share of Receipts % =
DIVIDE ( [Pay-Per-Ride Revenue], [Total Recorded Receipts], 0 )

Fine Share of Receipts % =
DIVIDE ( [Total Fine Revenue], [Total Recorded Receipts], 0 )

Total Paying Users =
DISTINCTCOUNT ( revenue_data[User_ID] )

Revenue per Paying User =
DIVIDE ( [Total Recorded Receipts], [Total Paying Users], 0 )
```

**Definition note:** `Total Recorded Receipts` is fares plus fines. It is not profit, contribution margin, or a recognised accounting revenue measure. `Revenue per Paying User` is preferable to calling this measure ARPU unless the business defines the entire registered user base as the denominator.

## Trips and riders

```dax
Total Trips =
COUNTROWS ( trips_data )

Total Users =
DISTINCTCOUNT ( users_data[User_ID] )

Active Riders =
DISTINCTCOUNT ( trips_data[User_ID] )

Active Rider Rate % =
DIVIDE ( [Active Riders], [Total Users], 0 )

Trips per Active Rider =
DIVIDE ( [Total Trips], [Active Riders], 0 )

Average Trip Duration (Min) =
AVERAGE ( trips_data[Trip_Duration_Min] )

Average Trip Distance (KM) =
AVERAGE ( trips_data[Distance_KM] )
```

**Relationship note:** the active rider rate is meaningful only when the numerator and denominator are evaluated under the intended common customer filters. In the supplied overall data, 4,999 of 5,000 registered users have at least one trip (99.98%).

## Station flow

The following pair assumes the active relationship between `stations_data[Station_ID]` and `trips_data[Start_Station_ID]` represents departures, and the relationship to `trips_data[End_Station_ID]` is inactive.

```dax
Total Departures =
[Total Trips]

Total Arrivals =
CALCULATE (
    [Total Trips],
    USERELATIONSHIP (
        stations_data[Station_ID],
        trips_data[End_Station_ID]
    )
)

Net Station Flow =
[Total Arrivals] - [Total Departures]
```

Positive net flow means more recorded arrivals than departures over the selected trip period. It does not represent live inventory, spare capacity, or a verified current bike surplus.

## Fleet mix

```dax
Electric Trips =
CALCULATE (
    [Total Trips],
    KEEPFILTERS ( bikes_data[Bike_Type] = "Electric" )
)

Electric Trip Share % =
DIVIDE ( [Electric Trips], [Total Trips], 0 )

Total Bikes =
DISTINCTCOUNT ( bikes_data[Bike_ID] )

Electric Bikes =
CALCULATE (
    [Total Bikes],
    KEEPFILTERS ( bikes_data[Bike_Type] = "Electric" )
)

Electric Fleet Share % =
DIVIDE ( [Electric Bikes], [Total Bikes], 0 )
```

Use `Electric Trip Share %` when describing the proportion of trips made on electric bikes. Use `Electric Fleet Share %` when describing the composition of the registered bike inventory. They are different metrics.

## Maintenance

```dax
Total Maintenance Events =
COUNTROWS ( maintenance_data )

Total Recorded Downtime Hours =
SUM ( maintenance_data[Downtime_Hours] )

Average Downtime per Recorded Maintenance Row =
DIVIDE (
    [Total Recorded Downtime Hours],
    [Total Maintenance Events],
    0
)
```

**Definition note:** these are raw recorded maintenance rows and downtime. The supplied maintenance file contains two excess exact duplicate rows; keep the term `recorded` until source-log review confirms whether those rows should be removed.

## Reported station ratio — hold back pending source correction

```dax
Reported Bikes-to-Capacity Ratio % =
DIVIDE (
    SUM ( stations_data[Total_Bikes_Available] ),
    SUM ( stations_data[Bike_Capacity] ),
    0
)

Stations Above Capacity =
COUNTROWS (
    FILTER (
        VALUES ( stations_data[Station_ID] ),
        CALCULATE ( MAX ( stations_data[Total_Bikes_Available] ) )
            > CALCULATE ( MAX ( stations_data[Bike_Capacity] ) )
    )
)
```

The reported ratio is an arithmetic comparison of the supplied snapshot fields, not a validated availability KPI. The supplied file has 72 of 200 stations where `Total_Bikes_Available` is greater than `Bike_Capacity`. Do not present the 80.47% ratio as operational station availability until those source values have been investigated.

## Month-over-month measures

These measures require a continuous, marked date table named `Dim_Date`, with active date relationships to `revenue_data[Date]` and the intended trip date column (for example, `trips_data[Start_Date]`). If one date table cannot filter both fact tables as intended, use role-playing date dimensions or explicit relationship activation.

```dax
Revenue Previous Month =
CALCULATE (
    [Total Recorded Receipts],
    DATEADD ( Dim_Date[Date], -1, MONTH )
)

Revenue MoM % =
DIVIDE (
    [Total Recorded Receipts] - [Revenue Previous Month],
    [Revenue Previous Month],
    0
)

Trips Previous Month =
CALCULATE (
    [Total Trips],
    DATEADD ( Dim_Date[Date], -1, MONTH )
)

Trips MoM % =
DIVIDE (
    [Total Trips] - [Trips Previous Month],
    [Trips Previous Month],
    0
)
```

## Measures deliberately not retained

- **KM Between Repairs:** the prior formula divided total trip distance by maintenance rows. That is not distance travelled between successive repairs. A valid measure requires cumulative distance per bike between dated maintenance events.
- **Station-level bikes under maintenance / fleet affected:** the supplied maintenance records do not provide a verified station location at each maintenance event, and the maintenance and trip periods are not aligned.
- **Predictive failure probability:** no predictive model was built in the supplied analysis.

## Model checks before using these measures

1. `users_data[User_ID]` must be one row per user, related one-to-many to trips and revenue.
2. `bikes_data[Bike_ID]` must be one row per bike, related one-to-many to trips and maintenance.
3. `stations_data[Station_ID]` must be one row per station. Check start-station and end-station relationship directions and active status.
4. A continuous `Dim_Date` table must be marked as the date table. Confirm the correct fact date is used in each relationship.
5. `Ride_Type` is a trip-level label; `Subscription_Type` is a user-level label. Do not use one as a substitute for the other.
