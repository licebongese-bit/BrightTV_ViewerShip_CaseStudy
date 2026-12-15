/* BrightTV case study: SQL script (Databricks)
   Author: Cebo Ngese, December 2026
   Run top to bottom. The column rename on viewership runs once only.
   Assumptions: dates converted from UTC to SA time (+2 hours);
   'Break in transmission' removed; blank/None demographics labelled Unknown;
   ages under 5 or over 90 treated as Unknown; content categories are my own grouping.
   The viewership and user_profiles tables were uploaded through the Databricks
   upload page from the two Excel files provided with the case study. */

--This is to create the catalog on which we are going to work on
CREATE CATALOG IF NOT EXISTS brighttv_analytics;

--This is to create the schema on which we are going to upload the tables on
CREATE SCHEMA IF NOT EXISTS brighttv_analytics.case_study;

--This is to view the user_profiles table in details to see how it was created
DESCRIBE brighttv_analytics.case_study.user_profiles;

--This is to view the viewership table in details to see how it was created
DESCRIBE brighttv_analytics.case_study.viewership;

--This is to rename the column names on the viewership table (run once only)
CREATE OR REPLACE TABLE brighttv_analytics.case_study.viewership AS
SELECT
userID      AS user_id,
Channel2    AS channel,
RecordDate2 AS record_date,
`Duration 2`  AS duration
FROM brighttv_analytics.case_study.viewership;

--Checking record_date, converts to timestamp
SELECT record_date, to_timestamp(record_date, 'M/d/yyyy H:mm') AS parsed
FROM brighttv_analytics.case_study.viewership
LIMIT 10;

-- Checking that all record_date values convert to timestamp (expecting 0 failed rows)
SELECT COUNT(*) AS total_rows,
SUM(CASE WHEN try_to_timestamp(record_date, 'M/d/yyyy H:mm') IS NULL THEN 1 ELSE 0 END) AS  failed_rows,
MIN(try_to_timestamp(record_date, 'M/d/yyyy H:mm')) AS earliest,
MAX(try_to_timestamp(record_date, 'M/d/yyyy H:mm')) AS latest
FROM brighttv_analytics.case_study.viewership;

-- Converting UTC to SA time and cleaning viewership data
CREATE OR REPLACE TABLE brighttv_analytics.case_study.viewership_prepared AS
SELECT
  user_id,
  CASE
    WHEN lower(trim(channel)) = 'supersport live events' THEN 'SuperSport Live Events'
    WHEN lower(trim(channel)) = 'sawsee'                 THEN 'SawSee'
    ELSE trim(channel)
  END AS channel,
  from_utc_timestamp(to_timestamp(record_date, 'M/d/yyyy H:mm'), 'Africa/Johannesburg') AS sa_timestamp,
  CAST(split(substr(CAST(duration AS STRING), 1, 8), ':')[0] AS INT) * 3600
    + CAST(split(substr(CAST(duration AS STRING), 1, 8), ':')[1] AS INT) * 60
    + CAST(split(substr(CAST(duration AS STRING), 1, 8), ':')[2] AS INT) AS duration_sec
FROM brighttv_analytics.case_study.viewership
WHERE lower(trim(channel)) <> 'break in transmission';

-- Checking viewership_prepared
SELECT
  COUNT(*) AS row_count,
  SUM(CASE WHEN sa_timestamp IS NULL THEN 1 ELSE 0 END) AS null_time,
  SUM(CASE WHEN duration_sec IS NULL THEN 1 ELSE 0 END) AS null_duration,
  COUNT(DISTINCT channel) AS channels,
  MIN(sa_timestamp) AS earliest_sa,
  MAX(sa_timestamp) AS latest_sa
FROM brighttv_analytics.case_study.viewership_prepared;

-- Joining viewership to user profiles
CREATE OR REPLACE TABLE brighttv_analytics.case_study.viewership_joined AS
SELECT
  v.user_id,
  v.channel,
  v.sa_timestamp,
  v.duration_sec,
  CASE WHEN p.Gender   IS NULL OR lower(trim(p.Gender))   IN ('', 'none', 'null', 'nan') THEN 'Unknown' ELSE trim(p.Gender)   END AS gender_group,
  CASE WHEN p.Race     IS NULL OR lower(trim(p.Race))     IN ('', 'none', 'null', 'nan') THEN 'Unknown' ELSE trim(p.Race)     END AS race_group,
  CASE WHEN p.Province IS NULL OR lower(trim(p.Province)) IN ('', 'none', 'null', 'nan') THEN 'Unknown' ELSE trim(p.Province) END AS province_name,
  p.Age AS age_years
FROM brighttv_analytics.case_study.viewership_prepared AS v
LEFT JOIN brighttv_analytics.case_study.user_profiles AS p
  ON v.user_id = p.UserID;

  -- Checking viewership_joined
SELECT
  COUNT(*) AS row_count,
  COUNT(DISTINCT user_id) AS active_users,
  SUM(CASE WHEN gender_group = 'Unknown' THEN 1 ELSE 0 END) AS unknown_gender_rows
FROM brighttv_analytics.case_study.viewership_joined;

-- Checking race and province values after the fix
SELECT race_group, 
COUNT(*) AS rows 
FROM brighttv_analytics.case_study.viewership_joined 
GROUP BY race_group 
ORDER BY rows DESC;

SELECT province_name, 
COUNT(*) AS rows 
FROM brighttv_analytics.case_study.viewership_joined 
GROUP BY province_name 
ORDER BY rows DESC;

-- Adding day, hour, age group and content category columns
CREATE OR REPLACE TABLE brighttv_analytics.case_study.viewership_clean AS
SELECT
  *,
  CAST(sa_timestamp AS DATE)            AS sa_date,
  date_format(sa_timestamp, 'MMMM')     AS month_name,
  date_format(sa_timestamp, 'EEEE')     AS day_name,
  dayofweek(sa_timestamp)               AS day_num,
  hour(sa_timestamp)                    AS hour_of_day,
  ROUND(duration_sec / 60.0, 2)         AS duration_min,
  CASE
    WHEN hour(sa_timestamp) BETWEEN 5  AND 11 THEN '1 Morning'
    WHEN hour(sa_timestamp) BETWEEN 12 AND 16 THEN '2 Afternoon'
    WHEN hour(sa_timestamp) BETWEEN 17 AND 21 THEN '3 Evening'
    ELSE '4 Late night'
  END AS time_bucket,
  CASE
    WHEN age_years IS NULL OR age_years < 5 OR age_years > 90 THEN 'Unknown'
    WHEN age_years < 18 THEN 'Under 18'
    WHEN age_years <= 24 THEN '18-24'
    WHEN age_years <= 34 THEN '25-34'
    WHEN age_years <= 44 THEN '35-44'
    WHEN age_years <= 54 THEN '45-54'
    ELSE '55+'
  END AS age_group,
  CASE
    WHEN channel IN ('SuperSport Live Events','SuperSport Blitz','ICC Cricket World Cup 2011',
                     'Wimbledon','Live on SuperSport','DStv Events 1') THEN 'Sport'
    WHEN channel IN ('Cartoon Network','Boomerang') THEN 'Kids'
    WHEN channel IN ('Channel O','Trace TV','Vuzu','MK') THEN 'Music & Youth'
    WHEN channel IN ('Africa Magic','M-Net','E! Entertainment','SawSee','kykNET') THEN 'Entertainment'
    WHEN channel = 'CNN' THEN 'News'
    ELSE 'Other'
  END AS content_category
FROM brighttv_analytics.case_study.viewership_joined;

-- Checking viewership_clean
SELECT
  COUNT(*) AS row_count,
  COUNT(DISTINCT user_id) AS active_users,
  ROUND(SUM(duration_min)/60, 1) AS total_hours,
  MIN(sa_date) AS first_date,
  MAX(sa_date) AS last_date
FROM brighttv_analytics.case_study.viewership_clean;

-- Final query: clean viewership data with user details, exported to Excel for analysis
SELECT
  user_id,
  sa_timestamp,
  sa_date,
  month_name,
  day_name,
  day_num,
  CASE WHEN day_num IN (1, 7) THEN 'Weekend' ELSE 'Weekday' END AS day_type,
  hour_of_day,
  time_bucket,
  channel,
  content_category,
  duration_sec,
  duration_min,
  gender_group,
  race_group,
  province_name,
  age_years,
  age_group,
  1 AS session_count
FROM brighttv_analytics.case_study.viewership_clean;

-- Topic 4: registered users and whether they ever watched
CREATE OR REPLACE TABLE brighttv_analytics.case_study.registered_users_status AS
SELECT
  p.UserID AS user_id,
  CASE WHEN p.Gender   IS NULL OR lower(trim(p.Gender))   IN ('', 'none', 'null', 'nan') THEN 'Unknown' ELSE trim(p.Gender)   END AS gender_group,
  CASE WHEN p.Race     IS NULL OR lower(trim(p.Race))     IN ('', 'none', 'null', 'nan') THEN 'Unknown' ELSE trim(p.Race)     END AS race_group,
  CASE WHEN p.Province IS NULL OR lower(trim(p.Province)) IN ('', 'none', 'null', 'nan') THEN 'Unknown' ELSE trim(p.Province) END AS province_name,
  CASE
    WHEN p.Age IS NULL OR p.Age < 5 OR p.Age > 90 THEN 'Unknown'
    WHEN p.Age < 18 THEN 'Under 18'
    WHEN p.Age <= 24 THEN '18-24'
    WHEN p.Age <= 34 THEN '25-34'
    WHEN p.Age <= 44 THEN '35-44'
    WHEN p.Age <= 54 THEN '45-54'
    ELSE '55+'
  END AS age_group,
  CASE WHEN w.user_id IS NULL THEN 'Never watched' ELSE 'Watched' END AS status
FROM brighttv_analytics.case_study.user_profiles AS p
LEFT JOIN (SELECT DISTINCT user_id FROM brighttv_analytics.case_study.viewership_clean) AS w
  ON p.UserID = w.user_id;

-- Checking watched vs never watched (expecting 4,375 and 1,000)
SELECT status, COUNT(*) AS users
FROM brighttv_analytics.case_study.registered_users_status
GROUP BY status;

