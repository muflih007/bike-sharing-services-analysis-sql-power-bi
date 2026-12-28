
use bike_sharing_analysis ;
drop table final_trips_data ;

alter table final_trips_data 
add column Start_Time_New datetime after End_Station_ID ,
add column End_Time_New datetime 
after End_Station_ID ;


set sql_safe_updates = 0 ;

    update final_trips_data
set
    Start_Time_New = STR_TO_DATE(Start_Time, '%Y-%m-%d %H:%i:%s'),
    End_Time_New   = STR_TO_DATE(End_Time,   '%Y-%m-%d %H:%i:%s');
    
    
    set sql_safe_updates = 1 ;
    
    alter table final_trips_data
    drop column Start_Time ,
    drop column End_Time ; 
    
    alter table final_trips_data 
    rename column Start_Time_New to Start_Time ,
    rename column End_Time_New to End_Time ;
    
    
    
select * from final_trips_data ;



# Data Exploration & Initial Assessment :

-- Q.1 How does the volume of records in each dataset compare to expected operational usage ? .

with table_counts as (
select 'Bikes' as table_name , count(*) as total_records from final_bikes_data
union all 
select 'Maintenance' as table_name , count(*) as total_records from final_maintenance_data
union all 
select 'Revenue' as table_name , count(*) as total_records from final_revenue_data
union all 
select 'Stations' as table_name , count(*) as total_records  from final_stations_data
union all 
select 'Trips' as table_name , count(*) as total_records from final_trips_data 
union all 
select 'Users' as table_name , count(*) as total_records from final_users_data
union all 
select 'Weather' as table_name , count(*) as total_records from final_weather_data)

select table_name , total_records , 
case 
when table_name='Bikes' and total_records >=1000 then 'Yes'
 when table_name='maintenance'and total_records >=10000 then 'Yes'
 when table_name='Revenue' and total_records >= 5000 then 'Yes'
 when table_name='Stations' and total_records >=200 then 'Yes'
 when table_name='Trips' and total_records >=50000 then 'Yes'
 when table_name='Users' and total_records >=5000 then 'Yes'
 when table_name='Weather' and total_records >=8760 then 'Yes'
 end as Expected_Volume_Verified from table_counts ;
 
 
 -- Q.2  How do missing values in key fields impact the reliability of trip analysis ?.

 with missing_ids as (
 select 'Start_Time' as column_name , count(*) - count(Start_Time) as missing_values ,
 round((count(*) - count(Start_Time)) * 100 /count(*),3) as missing_percentage from final_trips_data 
 union all 
 select 'End_Time' as column_name , count(*) - count(End_Time) as missing_values ,
 round((count(*) - count(End_Time)) * 100 / count(*),3) as missing_percentage from final_trips_data
 union all 
 select 'User_ID' as column_name , count(*) - count(User_ID) as missing_values , 
 round((count(*) - count(User_ID)) * 100 / count(*),3) as missing_percentage from final_trips_data
 ) 
 select column_name , missing_values , missing_percentage ,
 case 
 when missing_percentage >0 then 'High'
 else 'low'
 end as impact_lvl
 from missing_ids ;
 
 
  # Q.3 How are missing User IDs distributed across ride types, and what are the implications? 
  
  with missing_userids as (
  select Ride_Type , 
  count(case when User_ID is null then 1 end  ) as missing_user_id_count ,
  count(Trip_ID) as total_trips 
  from final_trips_data
  group by Ride_Type
  )
  select Ride_Type , missing_user_id_count , total_trips  , 
  round((missing_user_id_count * 100) / total_trips ,3) as percentage 
  from missing_userids ;
  
  
# Data Cleaning & Integrity Management :

-- Q.1  How should duplicate trip records be handled while ensuring a valid ride history ? . 

-- this temperorly disables safe update mode 
set sql_safe_updates = 0 ;

-- Identify and delete duplicate rows keeping only the first instance

with rankedtrips as (
select Trip_ID, 
row_number () over(
partition by Trip_ID ,User_ID ,Bike_ID, Start_Time
order by Trip_ID) as row__number from final_trips_data)

delete from final_trips_data
where Trip_ID in (
select Trip_ID 
from rankedtrips 
where row__number > 1) ;

-- re-enable safe mode update 
set sql_safe_updates = 1 ;



-- Q.2 What is the best approach to handle missing User IDs in the dataset?

-- Investigation Step: Check Clustering by Station or Hour

select Start_Station_ID , 
extract(hour from Start_Time) as departed_hour , 
count(*) as missing_user_count 
from  final_trips_data 
where User_ID is null 
group by Start_Station_ID , 
extract(hour from Start_Time)
order by missing_user_count desc ; 

-- verification query 
select Ride_Type , 
count(*) as total_rides , 
count(*) - count(User_ID) as missing_user_ids 
from final_trips_data 
group by Ride_Type ;

--  Assign "CASUAL_UNKNOWN" only to casual rides to maintain data clarity and consistency .
set sql_safe_updates = 0 ;

update final_trips_data 
set User_ID='CASUAL_UNKNOWN'
where User_ID is null 
and 
ride_type = 'Casual' ; 

set sql_safe_updates = 1 ;


-- Q.3  What adjustments should be made to correct negative trip durations?

select Trip_ID , Trip_Duration_Min , count(*) as negative_trip_duration 
from final_trips_data 
where Trip_Duration_Min < 0 
group by Trip_ID , Trip_Duration_Min ;

-- "Data validation performed on Trip_Duration_Min. 
-- Zero negative trip duration records were detected, 
-- confirming timestamp integrity for all logged rides.
-- No data cleaning or deletion was required for this metric."



-- Q.4  How should station names be standardized to avoid inconsistencies in trip aggregation? 


-- Check for any names that don't match the standard "Station X" pattern :
select * from final_stations_data 
where Station_Name not like 'Station %' ;

-- Ensure no hidden leading/trailing spaces exist :
set sql_safe_updates = 0 ;

update final_stations_data
set Station_Name = trim(Station_Name) ;

set sql_safe_updates = 1 ;



# Demand Insights & Peak Usage Analysis : 


-- Q.1 How does bike usage fluctuate throughout the day, and how does peak-hour
-- demand vary across users?


with hourly_stats as (
select hour(Start_Time) as hours , 
count(*) as total_trips 
from  final_trips_data 
group by hour(Start_Time)
)

select hours , 
total_trips , 
case 
when total_trips >= avg(total_trips) over() then 'Peak'
else 'Off-peak'
end as Peak_Off_Peak 
from hourly_stats 
order by hours  asc ;

-- Total trip counts across all 24 hours are exceptionally uniform, 
-- ranging narrowly between 2,030 (lowest) and 2,145 (highest) trips per hour.

#Peak Demand Hours:
-- Absolute Peak: 8 AM (2,145 trips) 
-- Mid-Day Sustained Usage: Hours 9 AM to 12 PM
-- Lowest Demand: Midnight (0) and 6 PM (18) . 



-- Q.2 How do weekday and weekend ride patterns differ across different locations?

select * from final_trips_data ;

with ride_patterns as (
select case 
when weekday(Start_Time) between 0 and 4 then 'Weekday'
else 'Weekend' 
end as Day_Type , Trip_Duration_Min
from final_trips_data
)
select day_type , 
count(*) as Total_Rides , 
round(avg(Trip_Duration_Min),4) as Avg_Trip_Duration ,
case 
when day_type='Weekday' then 'Work Commute'
else 'Leisure trips' 
end as Main_Ride_Purpose 
from ride_patterns 
group by day_type 
order by field(day_type , 'Weekday' , 'Weekend') ;


-- Q.3 How does net bike usage vary across stations based on arrivals and departures? :

with departures as (
select Start_Station_ID as Station_ID , 
count(*) as Total_Departures 
from final_trips_data
group by Start_Station_ID),

Arrivals as (
select End_Station_ID  as Station_ID, 
count(*) as Total_Arrivals 
from final_trips_data
group by End_Station_ID ) 

select s.station_name , 
coalesce(d.Total_departures , 0) as Total_Departures ,
coalesce(a.Total_Arrivals , 0) as Total_Arrivals ,
coalesce(a.Total_Arrivals , 0) -coalesce(d.Total_departures , 0)   as Net_Usage
from final_stations_data as s 
left join departures as d on s.Station_ID=d.Station_ID
left join arrivals as a on s.Station_ID=a.Station_ID
order by Net_Usage desc ;


-- Q.4 How do peak-hour trips compare to off-peak trips in terms of duration and distance ? 

with categoriestrips as (
select case 
when  hour(Start_Time) in (7, 8, 9, 16, 17, 18) then 'Peak Hours'
else 'Off-Peak Hours'
end as Time_Period ,
 Trip_Duration_Min , Distance_KM 
 from final_trips_data )
 select Time_Period , 
 round(avg(Trip_Duration_Min),2) as Avg_Trip_Duration ,
 round(avg(Distance_KM),2) as Avg_Distance_Km ,
 case 
 when Time_period='Peak Hours' then 'Commute'
 else 'Leisure'
 end as Primary_Ride_Type 
 from categoriestrips 
 group by Time_period 
 order by field(Time_period , 'Peak Hours' , 'Off-Peak Hours ') ;
 
 #Analytical Takeaways : 
 -- Velocity & Efficiency: Minimal variance in trip distance alongside similar or higher peak
 --  durations typically points to traffic congestion or higher dock-search  delays during
 -- peak hours.
 
 
 
 -- Q.5 Which stations experience peak-hour demand patterns that differ from
--      standard commuter trends?
 
 with StationHourlyTrips as (
 select s.Station_Name , 
 hour(t.Start_Time) as Usage_hours , 
 count(*) as Total_Rides , 
 row_number() over(partition by s.Station_Name 
 order by count(*) desc ) as Rank_num 
 from final_trips_data as t 
 join final_stations_data as s 
 on t.Start_Station_ID=s.Station_ID
 group by s.Station_Name , hour(t.Start_Time)
 )
 select station_name , usage_hours as Peak_Usage_Hours , 
 total_rides as Total_Rides_During_Peak , 
 case 
 when usage_hours not in(7, 8, 9, 17, 18, 19) then 'Yes'
 else 'No'
 end as Unusual_Peak_Pattern 
 from StationHourlyTrips
 where rank_num=1 
 and usage_hours not in (7, 8, 9, 17, 18, 19) 
 order by Total_Rides_During_Peak desc  ; 
 
 #Strategic & Operations Takeaways :
  -- Targeted Nightlife / Afternoon Rebalancing: Stations peaking late at night
  -- (e.g., 10 PM – 2 AM) require evening dock clearance rather than morning stocking, 
 --   preventing midnight dock saturation near entertainment venues.
 
--  Non-Commuter Operations: Midday peak stations (10 AM – 2 PM) often align with shopping -
--  centers, parks, or university hubs and benefit from midday micro-rebalancing runs.
 
 
 
 # User Behavior & Segmentation : 
 
 
 -- Q.1 How does ride behavior differ across user types? 
 
 select Ride_Type , round(avg(Trip_Duration_Min),2) as Avg_Trip_Duration ,
 round(avg(Distance_KM),2) as Avg_Distance , 
 count(*) Total_Rides 
 from final_trips_data 
 group by Ride_Type 
 order by Total_Rides desc ;
 
 
 -- Q.2 Which user segments ride most frequently, and how does this relate to
 --     lifetime engagement ?
 
 select User_ID , Ride_Type ,
 count(*) as Total_Trips , 
 round(sum(Distance_KM),2) as Total_Km 
 from final_trips_data 
 group by User_ID , Ride_Type 
 order by Total_Trips desc 
 limit 10 ;
 
 -- User (4647) takes most Rides 14 and distance covered Above 80 Km's .
 
 
 -- Q.3 How do users vary in their preference for time-of-day travel?
 
 select hour(Start_Time) as Hour_Of_The_Day ,
 Ride_Type , 
 count(*) as Trip_Count 
 from final_trips_data 
 group by hour(Start_Time)  , Ride_Type 
 order by  Hour_Of_The_Day asc , Ride_Type asc  ;
 
 
 #key insights and takeaways from  User Behavior & Segmentation: 
 
 
 -- Commute vs. Leisure Split: Subscribers heavily concentrate trips around peak morning and evening commute windows, 
 -- whereas casual users dominate afternoon and weekend leisure hours.

-- Duration & Distance Alignment: Average trip duration and distance remain strikingly similar across both user types, 
-- indicating that both segments utilize bikes for comparable travel lengths despite differing trip intentions.

-- Core Volume Drivers: Casual riders account for the higher proportion of total volume, making targeted conversion campaigns 
-- (turning high-frequency casuals into subscribers) a prime revenue opportunity.

-- Lifetime Engagement Anchor: A small subset of high-frequency users drives a disproportionate amount of total mileage,
--  representing the core user base with the highest Customer Lifetime Value (LTV).

-- Targeted Retention Priority: Power users identified by total trips and cumulative kilometers should be prioritized for loyalty rewards, 
-- corporate discounts, and churn-prevention programs.

-- Time-Based Fleet Optimization: Morning fleet deployment must prioritize high-capacity docking near business districts and transit hubs 
-- for subscribers, shifting toward parks, venues, and commercial centers for afternoon casual users.
 
 
 # Predictive Maintenance & Bike Longevity : 
 
--  Q.1  What are the most common types of bike issues, and do they vary by season
--    or location?
 
 with issuestats as (
select issue_reported , station_name ,
case 
when month(Maintenance_Date) in (12,1,2) then 'Winter' 
when month(Maintenance_Date) in (3,4,5) then 'Spring'
when month(Maintenance_Date) in (6,7,8) then 'Summer' 
else 'Fall'
end as season ,
count(*) as Incident_Count 
from  final_maintenance_data as m 
join final_trips_data as t 
on m.Bike_ID=t.Bike_ID 
join final_stations_data as s 
on t.Start_Station_ID=s.Station_ID
where Issue_Reported is not null 
group by issue_reported , station_name ,season
),
Top_station as (
select issue_reported , station_name as most_affected_station, 
row_number() over(partition by issue_reported 
order by sum(Incident_Count) desc) as station_rank
from issuestats
group by issue_reported , station_name 
), 
Top_season as (
select issue_reported , season as Peak_Season ,
row_number() over(partition by issue_reported 
order by sum(Incident_Count) desc) as seanson_rank
from issuestats
group by issue_reported , season
), 
overall_count as (
select issue_reported , 
count(*) as Total_Occurances 
from final_maintenance_data
where issue_reported is not null 
group by issue_reported 
 )

select o.issue_reported , 
o.Total_Occurances , 
st. most_affected_station ,
se.Peak_Season 
from overall_count as o 
join Top_station as st 
on o.issue_reported=st.issue_reported and st.station_rank=1
join Top_Season as se 
on o.issue_reported=se.issue_reported and se.seanson_rank=1 
order by o.Total_Occurances desc ;

#Analytical Takeaways :

-- Most Frequent Failure Mode: Flat Tires represent the highest overall maintenance volume (2,586 occurrences), 
-- peaking in Spring—likely driven by post-winter road debris, thaw conditions, and increased spring usage.

-- Component-Specific Seasonality: Brake Wear in Summer: Brake Issues (2,527 occurrences) peak during Summer, 
-- aligning with maximum seasonal rider volume, higher speeds, and increased heat wear.

-- Battery Failures in Fall: Battery Issues (2,440 occurrences) peak in Fall, 
-- signaling capacity loss after heavy summer exposure and cooler temperatures affecting charge efficiency.

-- Chain Wear in Winter: Chain Issues (2,447 occurrences) peak during Winter due to road salt,
--  mud, moisture, and rust accumulation.





-- Q.2 How does maintenance downtime affect bike availability at stations? :
 
with combinedstationbikes as (
    select start_station_id as station_id, bike_id from final_trips_data
    union 
    select end_station_id as station_id, bike_id from final_trips_data
),
stationtotalbikes as (
    select station_id, 
    count(distinct bike_id) as total_engaged_bikes 
    from combinedstationbikes
    group by station_id
), 
lastbikelocation as (
    select 
        t.start_station_id as station_id,
        m.bike_id,
        row_number() over (
            partition by m.bike_id 
            order by t.start_time desc
        ) as rn
    from final_maintenance_data m
    join final_trips_data t on m.bike_id = t.bike_id
),
stationmaintenancebikes as (
    select 
        station_id,
        count(distinct bike_id) as bikes_in_maintanance
    from lastbikelocation
    where rn = 1
    group by station_id 
)
select 
    s.station_name, 
    coalesce(m.bikes_in_maintanance, 0) as bikes_in_maintanance,
    concat(
        round(
            (coalesce(m.bikes_in_maintanance, 0) * 100.0) / nullif(t.total_engaged_bikes, 0), 2
        ), '%'
    ) as fleet_affected
from final_stations_data as s 
join stationtotalbikes as t on s.station_id = t.station_id
left join stationmaintenancebikes as m on s.station_id = m.station_id 
where coalesce(m.bikes_in_maintanance, 0) > 0
order by (coalesce(m.bikes_in_maintanance, 0) * 100.0 / nullif(t.total_engaged_bikes, 0)) desc;                                     



-- Q.3 How does maintenance history correlate with trip characteristics, and can
--     we identify problem trends?

with BikeInfos as (
select Bike_ID , round(avg(Distance_KM),2) as Avg_Trip_Distance , 
round(avg(Trip_Duration_Min),2) as Avg_Drive_Duration
from final_trips_data 
where Bike_ID is not null 
group by  Bike_ID  
), 
MaintananceCount as (
select Bike_ID , count(*) as Maintanance_Count 
from final_maintenance_data 
where Bike_ID is not null 
group by Bike_ID
)

select b.Bike_ID , b.Avg_Trip_Distance ,b.Avg_Drive_Duration ,
coalesce(Maintanance_Count , 0) as Maintanance_Count 
from BikeInfos  as b 
left join MaintananceCount as m 
on b.Bike_ID = m.Bike_ID 
where coalesce(Maintanance_Count , 0) > 0 
order by b.Avg_Trip_Distance desc ,b.Avg_Drive_Duration desc ;


#Overall Findings : 

-- Demand Dynamics: Peak hours (7–9 AM, 5–7 PM) are dominated by commuters prioritizing speed, 
-- while off-peak/weekend hours are driven by casual leisure riders.

-- Network Imbalance: High-volume stations split into net-surplus hubs (dock saturation risk) and 
-- net-deficit zones (inventory outage risk).

-- Component-Specific Wear: Punctures/chain issues peak in Spring/Winter (e.g., Station 16); brake/battery -
--  issues spike in Summer/Fall.

-- Downtime Bottlenecks: Top-affected stations lose 25%+ fleet capacity to concurrent repairs, creating peak-hour supply shortages.

# Core Insights :

-- Trip Intensity vs. Repairs: Average trip distance (~5.2 km) and duration (~31 min) are uniform across groups, 
-- but bikes averaging $\ge 5.5\text{ km}$ per ride trigger higher maintenance counts.

-- High LTV Anchor: A small subset of high-frequency subscribers accounts for the vast majority of total volume and distance.

-- Non-Traditional Peaks: University and nightlife hubs peak outside rush hours (e.g., 2 PM or 10 PM), requiring off-hour management.


# Conclusion : 
-- Balancing network profitability and rider satisfaction hinges on aligning operational efficiency with fleet longevity. 
-- Implementing predictive maintenance, dynamic van routing, and targeted pass marketing will reduce downtime, maximize
 -- bike availability, and protect long-term margins.    