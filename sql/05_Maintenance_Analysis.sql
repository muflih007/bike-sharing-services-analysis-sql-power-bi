/*
Bike Sharing Services Analysis
05 - Historical Maintenance and Fleet Health
MySQL 8.0+

The supplied maintenance window is 2022-01-02 through 2023-01-01.
The supplied trip window is calendar year 2023. Do not describe joined results
as same-period reliability or infer a bike's station at its maintenance time.
*/
USE bike_sharing_analysis;

-- Q1. Which failure modes have the highest recorded volume and downtime?
-- Counts include the two exact duplicate maintenance rows until source-log
-- review confirms whether they are erroneous duplicates.
SELECT Issue_Reported,
       COUNT(*) AS recorded_events,
       SUM(Downtime_Hours) AS recorded_downtime_hours,
       ROUND(AVG(Downtime_Hours), 2) AS avg_downtime_hours_per_row
FROM final_maintenance_data
WHERE Issue_Reported IS NOT NULL
GROUP BY Issue_Reported
ORDER BY recorded_events DESC;

-- Q2. How do recorded maintenance issues vary by season?
-- Season is assigned from Maintenance_Date only; no trip or station join is used.
WITH seasonal_issues AS (
    SELECT Issue_Reported,
           CASE WHEN MONTH(Maintenance_Date) IN (12, 1, 2) THEN 'Winter'
                WHEN MONTH(Maintenance_Date) IN (3, 4, 5) THEN 'Spring'
                WHEN MONTH(Maintenance_Date) IN (6, 7, 8) THEN 'Summer'
                ELSE 'Fall' END AS season,
           COUNT(*) AS recorded_events,
           SUM(Downtime_Hours) AS downtime_hours
    FROM final_maintenance_data
    WHERE Issue_Reported IS NOT NULL
    GROUP BY Issue_Reported,
             CASE WHEN MONTH(Maintenance_Date) IN (12, 1, 2) THEN 'Winter'
                  WHEN MONTH(Maintenance_Date) IN (3, 4, 5) THEN 'Spring'
                  WHEN MONTH(Maintenance_Date) IN (6, 7, 8) THEN 'Summer'
                  ELSE 'Fall' END
)
SELECT Issue_Reported, season, recorded_events, downtime_hours,
       DENSE_RANK() OVER (PARTITION BY Issue_Reported ORDER BY recorded_events DESC) AS season_rank
FROM seasonal_issues
ORDER BY Issue_Reported, season_rank, season;

-- Q3. Which bikes have the most maintenance rows in the maintenance window?
-- This identifies repeated maintenance records, not a prediction of future failure.
SELECT Bike_ID,
       COUNT(*) AS maintenance_rows,
       SUM(Downtime_Hours) AS recorded_downtime_hours,
       MIN(Maintenance_Date) AS first_recorded_maintenance,
       MAX(Maintenance_Date) AS last_recorded_maintenance
FROM final_maintenance_data
WHERE Bike_ID IS NOT NULL
GROUP BY Bike_ID
ORDER BY maintenance_rows DESC, recorded_downtime_hours DESC
LIMIT 20;

-- Q4. What trip exposure is recorded by bike during calendar 2023?
-- Keep this result separate from maintenance counts because the date windows differ.
SELECT Bike_ID,
       COUNT(*) AS trips_in_2023,
       ROUND(SUM(Distance_KM), 2) AS trip_distance_km_2023,
       ROUND(AVG(Trip_Duration_Min), 2) AS avg_trip_duration_min_2023
FROM final_trips_data
WHERE Bike_ID IS NOT NULL
GROUP BY Bike_ID
ORDER BY trip_distance_km_2023 DESC
LIMIT 20;

-- Q5. Confirm the date windows before preparing any reliability comparison.
SELECT 'Maintenance' AS dataset_name,
       MIN(Maintenance_Date) AS first_date,
       MAX(Maintenance_Date) AS last_date,
       COUNT(*) AS rows_in_period
FROM final_maintenance_data
UNION ALL
SELECT 'Trips', MIN(Start_Time), MAX(Start_Time), COUNT(*)
FROM final_trips_data;

/*
Not supported by the supplied tables:
- Maintenance incidents by station at the time of repair.
- Concurrent bikes unavailable at each station.
- KM travelled between successive maintenance events.
- Predictive maintenance or probability of future failure.
These require event timestamps/location, inventory snapshots, and/or aligned
bike-level trip distance accumulated between maintenance events.
*/
