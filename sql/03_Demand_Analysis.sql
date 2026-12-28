/*
Bike Sharing Services Analysis
03 - Demand and Station Flow Analysis
MySQL 8.0+
*/
USE bike_sharing_analysis;

-- Q1. How is trip demand distributed across the 24 hours?
-- Report actual counts and deviation from the hourly mean. Avoid treating
-- every hour above the mean as a distinct operational peak.
WITH hourly_stats AS (
    SELECT HOUR(Start_Time) AS hour_of_day,
           COUNT(*) AS total_trips
    FROM final_trips_data
    GROUP BY HOUR(Start_Time)
)
SELECT hour_of_day,
       total_trips,
       ROUND(AVG(total_trips) OVER (), 1) AS avg_trips_per_hour,
       ROUND(100.0 * (total_trips - AVG(total_trips) OVER ())
             / NULLIF(AVG(total_trips) OVER (), 0), 2) AS pct_vs_hourly_average
FROM hourly_stats
ORDER BY hour_of_day;

-- Q2. How does weekday demand compare with weekend demand?
-- Day type is factual; the table does not contain verified trip-purpose labels.
WITH trip_day_type AS (
    SELECT CASE WHEN WEEKDAY(Start_Time) BETWEEN 0 AND 4 THEN 'Weekday'
                ELSE 'Weekend' END AS day_type,
           Trip_Duration_Min,
           Distance_KM
    FROM final_trips_data
)
SELECT day_type,
       COUNT(*) AS total_trips,
       ROUND(AVG(Trip_Duration_Min), 2) AS avg_trip_duration_min,
       ROUND(AVG(Distance_KM), 2) AS avg_distance_km
FROM trip_day_type
GROUP BY day_type
ORDER BY CASE day_type WHEN 'Weekday' THEN 1 ELSE 2 END;

-- Q3. Which stations have the highest net arrivals or departures?
-- Positive flow = more arrivals than departures during the recorded period.
WITH departures AS (
    SELECT Start_Station_ID AS Station_ID, COUNT(*) AS total_departures
    FROM final_trips_data
    GROUP BY Start_Station_ID
),
arrivals AS (
    SELECT End_Station_ID AS Station_ID, COUNT(*) AS total_arrivals
    FROM final_trips_data
    GROUP BY End_Station_ID
)
SELECT s.Station_ID, s.Station_Name, s.City,
       COALESCE(d.total_departures, 0) AS total_departures,
       COALESCE(a.total_arrivals, 0) AS total_arrivals,
       COALESCE(a.total_arrivals, 0) - COALESCE(d.total_departures, 0) AS net_flow
FROM final_stations_data s
LEFT JOIN departures d ON s.Station_ID = d.Station_ID
LEFT JOIN arrivals a ON s.Station_ID = a.Station_ID
ORDER BY net_flow DESC, s.Station_ID;

-- Q4. Compare a stated reference-hour group with all other hours.
-- These hour bands are an analysis choice, not proof of commute or leisure purpose.
WITH trip_period AS (
    SELECT CASE WHEN HOUR(Start_Time) IN (7, 8, 9, 16, 17, 18)
                THEN 'Reference hours (07-09, 16-18)'
                ELSE 'Other hours' END AS time_group,
           Trip_Duration_Min,
           Distance_KM
    FROM final_trips_data
)
SELECT time_group,
       COUNT(*) AS total_trips,
       ROUND(AVG(Trip_Duration_Min), 2) AS avg_trip_duration_min,
       ROUND(AVG(Distance_KM), 2) AS avg_distance_km
FROM trip_period
GROUP BY time_group
ORDER BY time_group;

-- Q5. What is each station's most-used departure hour, and is it outside the
-- predefined reference windows? This is a descriptive flag, not a cause label.
WITH station_hourly AS (
    SELECT t.Start_Station_ID AS Station_ID,
           HOUR(t.Start_Time) AS usage_hour,
           COUNT(*) AS trip_count
    FROM final_trips_data t
    GROUP BY t.Start_Station_ID, HOUR(t.Start_Time)
),
ranked_station_hours AS (
    SELECT Station_ID, usage_hour, trip_count,
           ROW_NUMBER() OVER (
               PARTITION BY Station_ID
               ORDER BY trip_count DESC, usage_hour ASC
           ) AS hour_rank
    FROM station_hourly
)
SELECT s.Station_ID, s.Station_Name, s.City,
       h.usage_hour AS most_used_departure_hour,
       h.trip_count,
       CASE WHEN h.usage_hour NOT IN (7, 8, 9, 17, 18, 19)
            THEN 'Outside reference windows' ELSE 'Within reference windows' END AS pattern_flag
FROM ranked_station_hours h
JOIN final_stations_data s ON h.Station_ID = s.Station_ID
WHERE h.hour_rank = 1
ORDER BY h.trip_count DESC, s.Station_ID;
