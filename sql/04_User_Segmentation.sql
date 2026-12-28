/*
Bike Sharing Services Analysis
04 - User Behaviour and Segmentation
MySQL 8.0+

Important: Ride_Type is a trip-level field. Subscription_Type is a user-level
field. Do not treat the two columns as equivalent segment definitions.
*/
USE bike_sharing_analysis;

-- Q1. How do recorded trip characteristics vary by Ride_Type?
SELECT Ride_Type,
       COUNT(*) AS total_trips,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS trip_share_pct,
       ROUND(AVG(Trip_Duration_Min), 2) AS avg_trip_duration_min,
       ROUND(AVG(Distance_KM), 2) AS avg_distance_km
FROM final_trips_data
GROUP BY Ride_Type
ORDER BY total_trips DESC;

-- Q2. How often does the trip label differ from the registered user's tier?
SELECT t.Ride_Type,
       u.Subscription_Type,
       COUNT(*) AS trip_rows,
       CASE WHEN t.Ride_Type = u.Subscription_Type THEN 'Same label'
            ELSE 'Different labels' END AS label_comparison
FROM final_trips_data t
JOIN final_users_data u ON t.User_ID = u.User_ID
GROUP BY t.Ride_Type, u.Subscription_Type,
         CASE WHEN t.Ride_Type = u.Subscription_Type THEN 'Same label'
              ELSE 'Different labels' END
ORDER BY trip_rows DESC;

-- Overall mismatch rate between the trip label and registered user's tier.
SELECT COUNT(*) AS joined_trip_rows,
       SUM(CASE WHEN t.Ride_Type <> u.Subscription_Type THEN 1 ELSE 0 END) AS mismatched_rows,
       ROUND(100.0 * SUM(CASE WHEN t.Ride_Type <> u.Subscription_Type THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0), 2) AS mismatch_pct
FROM final_trips_data t
JOIN final_users_data u ON t.User_ID = u.User_ID;

-- Q3. Which users recorded the most trips during the observed trip period?
-- This is not lifetime value or a retention measure.
SELECT User_ID,
       COUNT(*) AS trips_in_observed_period,
       ROUND(SUM(Distance_KM), 2) AS distance_km_in_observed_period,
       ROUND(AVG(Trip_Duration_Min), 2) AS avg_trip_duration_min
FROM final_trips_data
WHERE User_ID IS NOT NULL
GROUP BY User_ID
ORDER BY trips_in_observed_period DESC, distance_km_in_observed_period DESC
LIMIT 10;

-- Q4. How does trip volume by Ride_Type vary by hour?
SELECT HOUR(Start_Time) AS hour_of_day,
       Ride_Type,
       COUNT(*) AS trip_count
FROM final_trips_data
GROUP BY HOUR(Start_Time), Ride_Type
ORDER BY hour_of_day, Ride_Type;

-- Q5. How many registered users are in each user-level subscription tier?
SELECT Subscription_Type,
       COUNT(DISTINCT User_ID) AS registered_users
FROM final_users_data
GROUP BY Subscription_Type
ORDER BY registered_users DESC;
