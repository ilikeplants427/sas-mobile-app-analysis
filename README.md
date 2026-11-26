# Mobile App Data Analysis: Home ZIP Inference and Amazon User Behavior (SAS)

Course project for STA 4133/6033 (UTSA, Spring 2026) by Haniya Farhat, Samantha Morrow and Stephen Telfer.

Using about 2.4 million session-level mobile app records from 556 panelists in Texas (April 2022), this project:
1. Infers each user's home ZIP code from where they use their phone during at-home hours (late evening, overnight, early morning). A home ZIP was inferred for 509 of 556 users.
2. Identifies Amazon app users and profiles their behavior: session counts, session length, time of day, and activity by home ZIP.

All analysis is in SAS (DATA steps, PROC SQL, PROC MEANS, PROC SORT).

## Files
- `sas_project.sas`: full cleaning and analysis code
- `REPORT.md`: final project report with methods and results

## Data
The panel data (`app_data.csv`) was provided for the course and is not included in this repo because it is not public. To run the code with a copy of the data, set the `path` macro variable at the top of `sas_project.sas` to the folder containing `app_data.csv`.

## Main steps
1. Convert ZIP codes to 5-digit text and convert timestamps from UTC to Central time.
2. Remove sessions under 10 seconds (likely accidental or background activity).
3. Infer home ZIP as the most frequent ZIP during at-home hours.
4. Summarize Amazon app usage by app, time of day and home ZIP.
