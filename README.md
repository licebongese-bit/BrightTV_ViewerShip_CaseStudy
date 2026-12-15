# BrightTV Viewership Analytics: Growing the Subscriber Base

A data analytics case study that uses BrightTV viewing data to give the Customer Value Management (CVM) team insights for growing the company's subscription base this financial year.

Author: Cebo Ngese | Course: Data Analytics | Submitted: 30/11/2026

# 1. The brief

BrightTV's CEO wants to grow the subscription base. The case study asks for a 20-minute presentation that answers four questions:

What are the user and usage trends?
What factors influence consumption?
What content would increase consumption on low-consumption days?
What initiatives would grow the user base?

All timestamps in the data are UTC and were converted to South African time (SAST, UTC+2), as the brief requires.

# 2. What is in this repository

Read the deliverables in this order:

# Deliverable	What it is
1	Gantt chart	Project plan, 18 to 30 November 2026, with task status and due-date check

2	Methodology	How the analysis was built: data, cleaning steps, definitions, validation, limitations

3	SQL query	Databricks SQL that cleans, joins and enriches the data written and submitted via Notepad++

4	Excel workbook	The cleaned raw data, pivot tables and charts

5	PowerPoint presentation	The 20-minute presentation with speaker notes

-	Source data	The two source datasets: Viewership and User Profiles

# 3. Data
Dataset	Content	Size
Viewership	One record per viewing session: user ID, channel, date and time (UTC), duration	10,000 rows, 1 Jan to 1 Apr 2016
User_Profiles	One record per registered user: gender, race, age, province	5,375 users

# 4. Approach
Load: both datasets were uploaded to Databricks as tables.
Clean (SQL): columns renamed, timestamps parsed and converted from UTC to SA time, channel names standardised, "Break in transmission" rows removed (66 rows, leaving 9,934 sessions), durations converted to seconds.
Join and enrich (SQL): viewership joined to user profiles on UserID (left join, blanks labelled Unknown), then day, hour, time bucket, age group and content category added.
Export: the final clean table was exported to Excel (Raw Data sheet).
Analyse: pivot tables and charts in Excel answer each case study question, with a few extra cuts calculated from the raw files (for example, registered users who never watched).
Present: findings and recommendations were built into the 20-minute presentation.

Full detail, definitions and the channel-to-category mapping are in the methodology document.

# 5. Key findings
Scale: 4,375 active users, 9,934 sessions and about 1,522 hours watched.
Growth: active users and sessions both grew about 2.2 times from January to March 2016. Hours watched almost tripled (291 to 838 hours). April has only one day of data and is not treated as a decline.
Audience: 85% of users are male, 67% are aged 25 to 44, and 54% are in Gauteng and the Western Cape.
Content: Sport is 42% of sessions and 54% of hours watched.
Low days: Monday is the weakest day (949 sessions against 1,675 on Friday), and Sport accounts for 71% of Monday's gap to the average day.
Registered but never watched: 1,000 of 5,375 registered users (19%) never watched, and about three-quarters of them have incomplete profiles.
6. Recommendations
Add Sport highlights, replays and week-ahead previews on Mondays, scheduled between 12:00 and 20:00.
Re-activate the 1,000 registered non-viewers with a welcome offer and a prompt to complete their profile.
Create content and campaigns that appeal to women (11% of users).
Target under-25s and the KwaZulu-Natal, Mpumalanga and Limpopo provinces.
Promote at peak times and add replays in the quiet hours.

Group sizes are small in places, so each initiative should be tested before it is scaled.

# 7. How to reproduce
Upload the Viewership and User Profiles datasets to Databricks as tables in a catalog and schema of your choice.
Run the SQL query from top to bottom. The column-rename step overwrites the source table, so run it only once.
Run the final SELECT at the end of the script and export the result to Excel.
Paste the result into a Raw Data sheet and build the pivot tables from it.
8. Limitations
Short period: the data covers three months.
No subscription data: there is no billing, subscription start date or churn information, so findings describe viewers, not paying subscribers.
Second user ID column: the viewership file has an extra user ID column that differs from UserID on 485 rows. The join uses UserID.
Zero-second sessions: about 8.6% of sessions record 0 seconds and were kept.
Content categories: these are an analyst grouping of channels, so category results depend on that grouping.
Recommendations: these are hypotheses supported by the data, not proven effects.
9. Tools used

Databricks (SQL), Excel (pivot tables and charts), PowerPoint, and an Excel Gantt chart for planning.
