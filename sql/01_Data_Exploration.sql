/*
Bike Sharing Services Analysis
01 - Data Exploration and Validation
MySQL 8.0+

This file is read-only. It reports quality checks; it does not modify source tables.
Expected table names are based on the supplied schema.
*/
USE bike_sharing_analysis;

-- Q1. What is the observed volume compared with the supplied dataset sizes?
WITH table_counts AS (
    SELECT 'Bikes' AS table_name, COUNT(*) AS actual_rows, 1000 AS expected_rows FROM final_bikes_data
    UNION ALL SELECT 'Maintenance', COUNT(*), 10000 FROM final_maintenance_data
    UNION ALL SELECT 'Revenue', COUNT(*), 5000 FROM final_revenue_data
    UNION ALL SELECT 'Stations', COUNT(*), 200 FROM final_stations_data
    UNION ALL SELECT 'Trips', COUNT(*), 50000 FROM final_trips_data
    UNION ALL SELECT 'Users', COUNT(*), 5000 FROM final_users_data
    UNION ALL SELECT 'Weather', COUNT(*), 8760 FROM final_weather_data
)
SELECT table_name, actual_rows, expected_rows,
       actual_rows - expected_rows AS row_difference,
       CASE WHEN actual_rows = expected_rows THEN 'Matches supplied count'
            ELSE 'Investigate difference' END AS validation_status
FROM table_counts
ORDER BY table_name;

-- Q2. Are key trip fields missing?
SELECT 'Start_Time' AS column_name,
       COUNT(*) - COUNT(Start_Time) AS missing_values,
       ROUND(100.0 * (COUNT(*) - COUNT(Start_Time)) / NULLIF(COUNT(*), 0), 3) AS missing_pct
FROM final_trips_data
UNION ALL
SELECT 'End_Time', COUNT(*) - COUNT(End_Time),
       ROUND(100.0 * (COUNT(*) - COUNT(End_Time)) / NULLIF(COUNT(*), 0), 3)
FROM final_trips_data
UNION ALL
SELECT 'User_ID', COUNT(*) - COUNT(User_ID),
       ROUND(100.0 * (COUNT(*) - COUNT(User_ID)) / NULLIF(COUNT(*), 0), 3)
FROM final_trips_data
UNION ALL
SELECT 'Bike_ID', COUNT(*) - COUNT(Bike_ID),
       ROUND(100.0 * (COUNT(*) - COUNT(Bike_ID)) / NULLIF(COUNT(*), 0), 3)
FROM final_trips_data
UNION ALL
SELECT 'Start_Station_ID', COUNT(*) - COUNT(Start_Station_ID),
       ROUND(100.0 * (COUNT(*) - COUNT(Start_Station_ID)) / NULLIF(COUNT(*), 0), 3)
FROM final_trips_data
UNION ALL
SELECT 'End_Station_ID', COUNT(*) - COUNT(End_Station_ID),
       ROUND(100.0 * (COUNT(*) - COUNT(End_Station_ID)) / NULLIF(COUNT(*), 0), 3)
FROM final_trips_data;

-- Q3. Are trip identifiers unique?
SELECT Trip_ID, COUNT(*) AS row_count
FROM final_trips_data
GROUP BY Trip_ID
HAVING COUNT(*) > 1
ORDER BY row_count DESC, Trip_ID;

-- Q4. Are there exact duplicate maintenance rows?
-- This is a diagnostic only. Review source records before removing any rows.
SELECT Bike_ID, Maintenance_Date, Issue_Reported, Downtime_Hours,
       COUNT(*) AS duplicate_group_rows,
       COUNT(*) - 1 AS excess_copies
FROM final_maintenance_data
GROUP BY Bike_ID, Maintenance_Date, Issue_Reported, Downtime_Hours
HAVING COUNT(*) > 1
ORDER BY excess_copies DESC, Maintenance_Date;

-- Q5. Are durations or distances outside expected non-negative ranges?
SELECT
    SUM(CASE WHEN Trip_Duration_Min < 0 THEN 1 ELSE 0 END) AS negative_duration_rows,
    SUM(CASE WHEN Distance_KM < 0 THEN 1 ELSE 0 END) AS negative_distance_rows,
    SUM(CASE WHEN Trip_Duration_Min IS NULL THEN 1 ELSE 0 END) AS null_duration_rows,
    SUM(CASE WHEN Distance_KM IS NULL THEN 1 ELSE 0 END) AS null_distance_rows
FROM final_trips_data;

-- Q6. Do trip foreign keys resolve to their dimension tables?
SELECT
    SUM(CASE WHEN u.User_ID IS NULL THEN 1 ELSE 0 END) AS trips_with_unknown_user,
    SUM(CASE WHEN b.Bike_ID IS NULL THEN 1 ELSE 0 END) AS trips_with_unknown_bike,
    SUM(CASE WHEN ss.Station_ID IS NULL THEN 1 ELSE 0 END) AS trips_with_unknown_start_station,
    SUM(CASE WHEN es.Station_ID IS NULL THEN 1 ELSE 0 END) AS trips_with_unknown_end_station
FROM final_trips_data t
LEFT JOIN final_users_data u ON t.User_ID = u.User_ID
LEFT JOIN final_bikes_data b ON t.Bike_ID = b.Bike_ID
LEFT JOIN final_stations_data ss ON t.Start_Station_ID = ss.Station_ID
LEFT JOIN final_stations_data es ON t.End_Station_ID = es.Station_ID;

-- Q7. Does the station snapshot contain availability values above stated capacity?
SELECT SUM(CASE WHEN Total_Bikes_Available > Bike_Capacity THEN 1 ELSE 0 END) AS stations_above_capacity,
       SUM(Bike_Capacity) AS total_stated_capacity,
       SUM(Total_Bikes_Available) AS total_reported_available_bikes
FROM final_stations_data;

SELECT Station_ID, Station_Name, City, Bike_Capacity, Total_Bikes_Available,
       Total_Bikes_Available - Bike_Capacity AS bikes_above_capacity
FROM final_stations_data
WHERE Total_Bikes_Available > Bike_Capacity
ORDER BY bikes_above_capacity DESC, Station_ID;

-- Q8. Check the observed time windows in each fact table.
SELECT 'Trips' AS table_name, MIN(Start_Time) AS min_date, MAX(Start_Time) AS max_date
FROM final_trips_data
UNION ALL
SELECT 'Maintenance', MIN(Maintenance_Date), MAX(Maintenance_Date)
FROM final_maintenance_data
UNION ALL
SELECT 'Revenue', MIN(Date), MAX(Date)
FROM final_revenue_data
UNION ALL
SELECT 'Weather', MIN(Date), MAX(Date)
FROM final_weather_data;

-- Q9. Inspect weather record coverage by city.
-- The number of rows is not evidence of complete 24-hour coverage for every city-day.
SELECT City, COUNT(*) AS weather_rows,
       COUNT(DISTINCT DATE(Date)) AS city_days,
       MIN(Date) AS first_observation,
       MAX(Date) AS last_observation
FROM final_weather_data
GROUP BY City
ORDER BY City;
