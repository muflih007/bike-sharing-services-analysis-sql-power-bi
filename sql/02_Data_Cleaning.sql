/*
Bike Sharing Services Analysis
02 - Data Cleaning and Integrity
MySQL 8.0+

Safety note: this reviewed script is intentionally diagnostic and read-only.
The supplied final trip file has no duplicate trip rows, no missing User_ID values,
and no negative trip durations. Therefore, no DELETE or UPDATE is required for
those checks in the supplied final tables.
*/
USE bike_sharing_analysis;

-- Q1. Identify duplicate Trip_ID values before considering any action.
SELECT Trip_ID, COUNT(*) AS rows_for_trip_id
FROM final_trips_data
GROUP BY Trip_ID
HAVING COUNT(*) > 1
ORDER BY rows_for_trip_id DESC, Trip_ID;

-- Q2. Inspect exact duplicate trip records without deleting anything.
SELECT Trip_ID, User_ID, Bike_ID, Start_Station_ID, End_Station_ID,
       Start_Time, End_Time, Trip_Duration_Min, Distance_KM, Ride_Type,
       COUNT(*) AS duplicate_rows
FROM final_trips_data
GROUP BY Trip_ID, User_ID, Bike_ID, Start_Station_ID, End_Station_ID,
         Start_Time, End_Time, Trip_Duration_Min, Distance_KM, Ride_Type
HAVING COUNT(*) > 1;

-- Q3. Confirm missing User_ID distribution. Preserve unknown values as NULL;
-- do not insert a text token into a numeric User_ID field.
SELECT Ride_Type,
       COUNT(*) AS total_trips,
       SUM(CASE WHEN User_ID IS NULL THEN 1 ELSE 0 END) AS missing_user_ids,
       ROUND(100.0 * SUM(CASE WHEN User_ID IS NULL THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0), 3) AS missing_user_id_pct
FROM final_trips_data
GROUP BY Ride_Type
ORDER BY Ride_Type;

-- Q4. Check duration and distance validation rules.
SELECT Trip_ID, Trip_Duration_Min, Distance_KM
FROM final_trips_data
WHERE Trip_Duration_Min < 0 OR Distance_KM < 0
   OR Trip_Duration_Min IS NULL OR Distance_KM IS NULL
ORDER BY Trip_ID;

-- Q5. Find station names that would change after trimming whitespace.
SELECT Station_ID, Station_Name
FROM final_stations_data
WHERE Station_Name <> TRIM(Station_Name);

-- Q6. Review repeated maintenance records. There is no supplied maintenance
-- event primary key, so exact repeats should be verified against source logs
-- before any deduplication decision.
SELECT Bike_ID, Maintenance_Date, Issue_Reported, Downtime_Hours,
       COUNT(*) AS rows_in_group,
       COUNT(*) - 1 AS excess_copies
FROM final_maintenance_data
GROUP BY Bike_ID, Maintenance_Date, Issue_Reported, Downtime_Hours
HAVING COUNT(*) > 1
ORDER BY Maintenance_Date, Bike_ID;

/*
Cleaning decisions for the supplied files:
- Trip records: no duplicates detected; retain all 50,000 rows.
- User_ID: no missing values detected; no placeholder assignment is needed.
- Trip duration and distance: no negative or null values detected.
- Station names: trim only if Q5 returns rows.
- Maintenance: two excess exact duplicate rows were identified in the supplied
  file. Do not remove them until the original maintenance logs confirm they are
  accidental duplicate entries rather than separate legitimate events.
*/
