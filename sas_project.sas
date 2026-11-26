/* Set this to the folder where app_data.csv is saved */
%LET path = /home/your_user_id/STA6033/PROJECT;

/* Define the library where our data is stored */
LIBNAME mydata "&path";

/* Import the raw CSV file into a permanent SAS dataset */
PROC IMPORT DATAFILE="&path/app_data.csv"
    OUT=mydata.app_data
    DBMS=CSV
    REPLACE;
RUN;

/* Step 1: Convert ZIP codes from numeric to 5-digit character strings.*/
   
DATA mydata.app_clean;
    SET mydata.app_data;

    start_zip_c = PUT(start_zip, z5.);
    end_zip_c   = PUT(end_zip, z5.);

    IF start_zip = . THEN start_zip_c = "";
    IF end_zip   = . THEN end_zip_c   = "";

    DROP start_zip end_zip;
    RENAME start_zip_c = start_zip
           end_zip_c   = end_zip;
RUN;

/* Check that ZIP codes are now clean 5-digit strings
   and that missing values appear as blank rather than a dot */
PROC PRINT DATA=mydata.app_clean (OBS=10);
    VAR PANELISTID start_zip end_zip;
RUN;

/* Step 2: Fix timestamps and extract useful time variables. */
   
DATA mydata.app_clean;
    SET mydata.app_clean;

    /* Adjust from UTC to Central Daylight Time (UTC - 5 hours) */
    session_start_cdt = session_start - (5 * 3600);
    /* Extract date and hour from the adjusted timestamp */
    session_date = DATEPART(session_start_cdt);
    session_hour = HOUR(session_start_cdt);
    /* Convert session duration from seconds to minutes */
    duration_min = session_duration_seconds / 60;
    FORMAT session_date DATE9.;
    DROP session_start_cdt;
RUN;

/* Verify: check that dates and hours look correct */
PROC PRINT DATA=mydata.app_clean (OBS=10);
    VAR PANELISTID session_start session_date session_hour duration_min;
RUN;

/* Step 3: Remove sessions that are too short; any session under 10 seconds (0.167 minutes)
   We also remove rows where duration is missing entirely. */
DATA mydata.app_clean;
    SET mydata.app_clean;
    /* Keep only sessions that are 10 seconds or longer */
    IF duration_min >= 0.167;
    /* Also remove rows with missing duration */
    IF duration_min NE .;
RUN;

/* Verify: check how many rows remain after filtering */
PROC SQL;
    SELECT COUNT(*) AS rows_after_filter
    FROM mydata.app_clean;
QUIT;

/* Check the distribution of session durations to confirm
   the filter removed the very short sessions */
PROC MEANS DATA=mydata.app_clean N MEAN MEDIAN MIN MAX;
    VAR duration_min;
RUN;

/* Step 4: Handle missing ZIP codes.
   (1) Keep all sessions in app_clean for the Amazon behavior analysis.
   (2) Create a separate dataset containing only sessions that have
       at least one ZIP code recorded, for use in the home ZIP inference.
   We also create a best_zip variable that uses start_zip when available
   and end_zip when start_zip is missing. */
DATA mydata.app_zip;
    SET mydata.app_clean;
    /* Keep only rows where at least one ZIP is available */
    IF start_zip NE '' OR end_zip NE '';
    /* Use start_zip if available, otherwise use end_zip */
    IF start_zip NE '' THEN best_zip = start_zip;
    ELSE best_zip = end_zip;
RUN;

/* Verify: confirm row count and check best_zip looks correct */
PROC SQL;
    SELECT COUNT(*) AS zip_rows
    FROM mydata.app_zip;
QUIT;

PROC PRINT DATA=mydata.app_zip (OBS=10);
    VAR PANELISTID start_zip end_zip best_zip;
RUN;

/* Step 5: Flag at-home hours and infer each user's home ZIP code.
   We define at-home hours as 10pm to 6am (hours 22, 23, 0, 1, 2, 3, 4, 5)
   since people are most likely to be at home during these hours
   rather than commuting, working, or running errands.
   We then count how many times each ZIP code appears for each user
   during these hours, and assign the most frequent one as their
   estimated home ZIP code. */

/* Flag sessions that occurred during at-home hours */
DATA mydata.app_zip;
    SET mydata.app_zip;
    IF session_hour IN (22, 23, 0, 1, 2, 3, 4, 5) THEN at_home = 1;
    ELSE at_home = 0;
RUN;

/* Count how many times each user appears in each ZIP during home hours */
PROC SQL;
    CREATE TABLE home_zip_counts AS
    SELECT PANELISTID, best_zip, COUNT(*) AS zip_count
    FROM mydata.app_zip
    WHERE at_home = 1
    GROUP BY PANELISTID, best_zip;
QUIT;

/* Sort so the most frequent ZIP per user appears first */
PROC SORT DATA=home_zip_counts;
    BY PANELISTID DESCENDING zip_count;
RUN;

/* Keep only the top ZIP for each user as their estimated home ZIP */
DATA mydata.home_zip;
    SET home_zip_counts;
    BY PANELISTID;
    IF FIRST.PANELISTID;
    RENAME best_zip = home_zip
           zip_count = home_zip_count;
RUN;

/* Verify: check how many users received a home ZIP estimate */
PROC SQL;
    SELECT COUNT(*) AS users_with_home_zip
    FROM mydata.home_zip;
QUIT;

PROC PRINT DATA=mydata.home_zip (OBS=10);
RUN;

/* Step 6: Identify Amazon app users and flag Amazon sessions. */

/* Flag any session where the app name contains "Amazon" */
DATA mydata.app_clean;
    SET mydata.app_clean;

    IF INDEX(UPCASE(APPDESCRIPTION), 'AMAZON') > 0 THEN amazon_flag = 1;
    ELSE amazon_flag = 0;
RUN;

/* Check which Amazon apps appear in the data and how often */
PROC SQL;
    SELECT APPDESCRIPTION, COUNT(*) AS sessions
    FROM mydata.app_clean
    WHERE amazon_flag = 1
    GROUP BY APPDESCRIPTION
    ORDER BY sessions DESC;
QUIT;

/* Create a dataset of all sessions by Amazon users,
   joined with their estimated home ZIP code */
PROC SQL;
    CREATE TABLE mydata.amazon_analysis AS
    SELECT a.*, h.home_zip, h.home_zip_count
    FROM mydata.app_clean a
    LEFT JOIN mydata.home_zip h
        ON a.PANELISTID = h.PANELISTID
    WHERE a.PANELISTID IN (SELECT DISTINCT PANELISTID
                           FROM mydata.app_clean
                           WHERE amazon_flag = 1);
QUIT;

/* Verify: check how many Amazon users and sessions we have */
PROC SQL;
    SELECT COUNT(DISTINCT PANELISTID) AS amazon_users,
           COUNT(*) AS total_sessions
    FROM mydata.amazon_analysis;
QUIT;

/* Step 7: Generate summary statistics for the report.
   We produce four sets of results:
   (1) Overall dataset summary after cleaning
   (2) Amazon user behavioral metrics
   (3) Amazon Shopping usage by time of day
   (4) Amazon Shopping activity by home ZIP code region */

/* Summary 1: Overall cleaned dataset */
PROC SQL;
    SELECT COUNT(DISTINCT PANELISTID) AS total_users,
           COUNT(*) AS total_sessions,
           MEAN(duration_min) AS avg_duration_min,
           MEDIAN(duration_min) AS median_duration_min
    FROM mydata.app_clean;
QUIT;

/* Summary 2: Amazon user session behavior */
PROC MEANS DATA=mydata.amazon_analysis N MEAN MEDIAN MIN MAX;
    VAR duration_min;
    WHERE amazon_flag = 1;
RUN;

/* Summary 3: Amazon Shopping sessions by time of day.
   We group hours into four periods to make results easier
   to interpret in the report. */
PROC SQL;
    SELECT 
        CASE 
            WHEN session_hour BETWEEN 6 AND 11  THEN 'Morning (6am-12pm)'
            WHEN session_hour BETWEEN 12 AND 17 THEN 'Afternoon (12pm-6pm)'
            WHEN session_hour BETWEEN 18 AND 21 THEN 'Evening (6pm-10pm)'
            ELSE 'Night (10pm-6am)'
        END AS time_period,
        COUNT(*) AS sessions,
        MEAN(duration_min) AS avg_duration
    FROM mydata.amazon_analysis
    WHERE APPDESCRIPTION = 'Amazon Shopping'
    GROUP BY time_period
    ORDER BY sessions DESC;
QUIT;

/* Summary 4: Amazon Shopping activity by home ZIP code.
   This connects shopping behavior to estimated home location,
   allowing us to compare engagement across regions of Texas. */
PROC SQL;
    SELECT home_zip,
           COUNT(DISTINCT PANELISTID) AS amazon_users,
           COUNT(*) AS total_sessions,
           MEAN(duration_min) AS avg_duration,
           COUNT(*) / COUNT(DISTINCT PANELISTID) AS sessions_per_user
    FROM mydata.amazon_analysis
    WHERE APPDESCRIPTION = 'Amazon Shopping'
      AND home_zip NE ''
    GROUP BY home_zip
    ORDER BY total_sessions DESC;
QUIT;
