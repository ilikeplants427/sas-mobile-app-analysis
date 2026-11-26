**Mobile App Data Analysis:**

**Inferring Home ZIP Codes and Amazon User Behavior in Texas**

STA 4133 / 6033

May 13, 2026

**By:**

Haniya Farhat

Samantha Morrow

Stephen Telfer

1\. Introduction

Mobile app usage data provides a detailed record of everyday consumer behavior, including when and where users engage with their devices. This project uses session-level mobile app data collected from panelists in Texas to address two related research questions.

The first goal is to determine whether it is possible to infer each user's home ZIP code from their app usage patterns. Since the dataset records the ZIP code at the start and end of each session, we can identify where users are most frequently located during typical at-home hours, such as late evenings, early mornings, and overnight periods. The ZIP code that appears most often during these hours serves as an estimate of the user's home location.

The second goal is to identify Amazon app users within the dataset and study their behavior. This includes examining session frequency, average session duration, and time-of-day usage patterns. By linking Amazon app usage to each user's estimated home location, we can better understand how online shopping behavior varies across different regions of Texas.

All analysis was conducted in SAS. The dataset contains 2,368,732 session-level records covering approximately one month of activity from 556 unique users across Texas. The following sections describe the data cleaning procedures, summary statistics, analytical methods, and conclusions drawn from the data.

2\. Data Cleaning

Before any analysis could be performed, the raw dataset required several cleaning steps to correct data type issues, fix timestamps, remove unreliable records, and handle missing values. Each step is described below. Table 1 summarizes how the number of observations changed through the cleaning process.

2.1 ZIP Code Standardization

The variables start_zip and end_zip were imported by SAS as numeric values, which created two problems. First, any ZIP code beginning with a zero would have that leading zero dropped, causing codes such as 07030 to appear as 7030. Second, missing ZIP values were stored as a numeric dot rather than a blank character, making them harder to filter correctly. To fix this, both variables were converted to 5-character strings using the z5. format in SAS, which pads values with leading zeros when necessary. Rows with no ZIP code were assigned a blank string to clearly distinguish them from rows with valid ZIPs.

2.2 Timestamp Adjustment and Variable Extraction

Session start and end timestamps were stored in Coordinated Universal Time (UTC). Because the data was collected in Texas during April 2022, when the state observes Central Daylight Time (CDT, which is UTC minus 5 hours), five hours were subtracted from each timestamp to convert to local time. Three new variables were then created: session_date, which captures the calendar date of the session; session_hour, which records the hour of the day on a 0 to 23 scale; and duration_min, which converts the session duration from seconds to minutes. Accurate local time was critical for the home ZIP inference because the at-home hour logic depends on correctly identifying overnight sessions.

2.3 Removal of Very Short Sessions

An initial review of session durations showed a large cluster of sessions lasting between 1 and 10 seconds. These very short sessions most likely represent accidental app activations, operating system background activity, or other non-intentional events rather than genuine user engagement. To avoid inflating session counts and distorting the home ZIP inference, all sessions shorter than 10 seconds (0.167 minutes) were removed. Sessions with missing duration values were also excluded. A 10-second threshold was chosen rather than a 1-minute cutoff because the median session duration in the raw dataset was only about 14 seconds, meaning a 1-minute cutoff would have eliminated the majority of legitimate sessions. After applying this filter, 1,307,666 observations remained.

2.4 Handling Missing ZIP Codes

As shown in Table 3 in the Summary Statistics section, approximately 83.2 percent of sessions were missing a start ZIP code and 81.6 percent were missing an end ZIP code. Missing location data is common in mobile app datasets because GPS is not always active or recorded during a session. Rather than dropping all rows with missing ZIPs, which would have eliminated most of the data, two separate datasets were created. The full cleaned dataset retained all 1,307,666 sessions and was used for the Amazon behavioral analysis. A second dataset containing only the 318,911 sessions that had at least one ZIP code recorded was created for the home ZIP inference. Within this second dataset, a variable called best_zip was created that uses start_zip when available and falls back to end_zip otherwise.

**Table 1. Data Cleaning Summary**

| **Cleaning Step**                                              | **Rows Remaining** |
|----------------------------------------------------------------|--------------------|
| Original raw dataset                                           | 2,368,732          |
| After removing sessions under 10 seconds and missing durations | 1,307,666          |
| Sessions with at least one ZIP code (app_zip dataset)          | 318,911            |
| Users with an inferred home ZIP code                           | 509 of 556         |
| Amazon app users identified                                    | 545                |

3\. Summary Statistics

3.1 Overall Dataset

Table 2 provides a high-level summary of the dataset before cleaning. The data covers 556 unique users using 6,465 distinct apps across approximately one month, from March 31 to April 30, 2022. The mean session duration was 88.97 seconds (1.48 minutes), while the median was only 13.89 seconds (0.23 minutes). The large gap between the mean and median indicates that session durations are right-skewed, with most sessions being brief but a small number of very long sessions pulling the average upward.

**Table 2. Overall Dataset Summary**

| **Metric**            | **Value**            | **Notes**                       |
|-----------------------|----------------------|---------------------------------|
| Total sessions (raw)  | 2,362,583            | Before cleaning                 |
| Unique users          | 556                  |                                 |
| Unique apps           | 6,465                |                                 |
| First session date    | 03/31/2022           | After UTC to CDT adjustment     |
| Last session date     | 04/30/2022           | Approximately one month of data |
| Mean session duration | 88.97 sec (1.48 min) | Median: 13.89 sec (0.23 min)    |

3.2 Missing ZIP Code Summary

Table 3 shows the extent of missing location data in the raw dataset. Over 83 percent of sessions had no start ZIP code recorded, and over 81 percent had no end ZIP code. This high rate of missingness was a major constraint on the home ZIP inference and is discussed further in the Analysis section.

**Table 3. Missing ZIP Code Summary**

| **Total Rows** | **Missing Start ZIP** | **% Missing Start ZIP** | **Missing End ZIP (%)** |
|----------------|-----------------------|-------------------------|-------------------------|
| 2,362,583      | 1,965,779             | 83.2%                   | 1,928,934 (81.6%)       |

3.3 Top 10 Most Used Apps

Table 4 shows the ten most frequently used apps in the dataset. Samsung One UI Home dominated with 559,443 sessions, accounting for nearly 24 percent of all activity. This is expected since it is the default home screen launcher on Samsung devices and is activated every time the user unlocks their phone. Facebook was second with 143,718 sessions (6.08 percent), followed by Chrome Browser at 107,106 sessions (4.53 percent). Social media and communication apps such as Facebook Messenger, Instagram, and Gmail also appeared in the top ten. The full distribution is shown visually in Figure 2 in the Appendix.

**Table 4. Top 10 Most Used Apps**

| **App Name**        | **Sessions** | **% of Total** |
|---------------------|--------------|----------------|
| Samsung One UI Home | 559,443      | 23.67%         |
| Facebook            | 143,718      | 6.08%          |
| Chrome Browser      | 107,106      | 4.53%          |
| Messaging (Samsung) | 93,155       | 3.94%          |
| Facebook Messenger  | 70,111       | 2.97%          |
| Moto App Launcher   | 62,993       | 2.67%          |
| Google Search       | 55,546       | 2.35%          |
| Call                | 42,459       | 1.80%          |
| Instagram           | 41,178       | 1.74%          |
| Gmail               | 38,339       | 1.62%          |

3.4 Amazon App Usage

A total of 545 users were identified as Amazon app users, meaning they had at least one session involving an app whose name contained the word Amazon. Across all Amazon-related apps, 20,298 sessions were recorded. Table 5 shows the breakdown by app name. Amazon Shopping was by far the most used Amazon app, accounting for 14,170 sessions, which is roughly 70 percent of all Amazon activity in the dataset. Amazon Kindle was second with 2,659 sessions, followed by Amazon Music with 1,448 sessions.

**Table 5. Amazon App Sessions by App Name**

| **App Name**          | **Sessions** |
|-----------------------|--------------|
| Amazon Shopping       | 14,170       |
| Amazon Kindle         | 2,659        |
| Amazon Music          | 1,448        |
| Amazon Prime Video    | 574          |
| Amazon Alexa          | 337          |
| com.amazon.kindle     | 275          |
| Amazon A to Z         | 206          |
| Amazon Prime Photos   | 206          |
| Amazon Shopper Panel  | 147          |
| All other Amazon apps | 276          |

3.5 Amazon Shopping Session Duration

Table 6 presents descriptive statistics for Amazon Shopping session durations. The mean session was 143.13 seconds (2.39 minutes), while the median was 52.28 seconds (0.87 minutes). The mean is considerably higher than the median, driven by a small number of very long sessions with a maximum of 15,645 seconds (260.76 minutes). The standard deviation of 303 seconds also reflects this wide spread. For most users, Amazon Shopping sessions are brief, suggesting quick product checks or price comparisons rather than extended browsing.

**Table 6. Amazon Shopping Session Duration Statistics**

| **Variable**           | **N**  | **Mean** | **Median** | **Std Dev** | **Min** | **Max** |
|------------------------|--------|----------|------------|-------------|---------|---------|
| session_duration (sec) | 17,165 | 143.13   | 52.28      | 303.39      | 1.01    | 15,645  |
| duration_minutes (min) | 17,165 | 2.39     | 0.87       | 5.06        | 0.02    | 260.76  |

4\. Analysis

4.1 Home ZIP Code Inference

To estimate each user's home ZIP code, sessions were filtered to those occurring during typical at-home hours, defined as 10pm to 6am (hours 22, 23, and 0 through 5 in 24-hour time). These hours were chosen because people are most likely to be at home during overnight and early morning periods rather than commuting, working, or running errands. For each user, the ZIP code that appeared most frequently during these hours was assigned as their estimated home ZIP.

This method successfully produced a home ZIP estimate for 509 out of 556 users, a success rate of approximately 91.5 percent. The remaining users either had no ZIP-available sessions or had no sessions falling within the at-home window. The full table of estimated home ZIP codes with confidence percentages is provided in the Appendix. Confidence was calculated as the proportion of a user's at-home ZIP records that matched their assigned home ZIP. Several users achieved 100 percent confidence, meaning every at-home session recorded the same ZIP code. Others had lower confidence scores, which may reflect travel, irregular schedules, or GPS recording inconsistencies.

The reliability of individual estimates varies based on the number of qualifying sessions. One user, who had 4,062 matching records out of 4,072 total home ZIP records, provides a very strong estimate at 99.8 percent confidence. A user with only 16 qualifying records at 66.7 percent confidence is a much weaker estimate. A minimum threshold on at-home sessions would improve estimate quality in future work.

4.2 Amazon Shopping by Time of Day

To understand when users engage with Amazon Shopping, sessions were grouped into four time periods. Table 7 presents the results. The Night and Overnight period had the highest number of Amazon Shopping sessions, accounting for 7,299 sessions or 42.52 percent of all Amazon Shopping activity. Evening was second with 4,519 sessions (26.33 percent), followed by Afternoon with 3,703 sessions (21.57 percent). Morning had the fewest sessions at 1,644 (9.58 percent).

**Table 7. Amazon Shopping Sessions by Time of Day**

| **Time Period**   | **Sessions** | **% of Total** | **Notes**          |
|-------------------|--------------|----------------|--------------------|
| Night / Overnight | 7,299        | 42.52%         | Highest engagement |
| Evening           | 4,519        | 26.33%         |                    |
| Afternoon         | 3,703        | 21.57%         |                    |
| Morning           | 1,644        | 9.58%          | Lowest engagement  |

These results show that Amazon Shopping in this dataset is largely a nighttime and evening activity, with nearly 69 percent of sessions occurring after 6pm. This likely reflects users browsing or making purchases after work and before sleep, when they have more uninterrupted time. The bar chart in Figure 1 in the Appendix visually confirms this pattern, showing Night and Overnight as the dominant time period by a clear margin.

4.3 Regional Amazon Shopping Behavior by Home ZIP Code

Amazon Shopping sessions were linked to each user's estimated home ZIP code to explore whether shopping behavior varies by region across Texas. A total of 105 distinct ZIP codes appeared in the Amazon Shopping data. Table 8 shows the top 10 ZIP codes by total Amazon Shopping sessions, and the full top 20 list is provided in the Appendix.

**Table 8. Top 10 ZIP Codes by Amazon Shopping Sessions**

| **Home ZIP** | **Amazon Sessions** | **Amazon Users** | **Avg Duration (sec)** | **Avg Duration (min)** |
|--------------|---------------------|------------------|------------------------|------------------------|
| 78245        | 1,764               | 19               | 115.0                  | 1.92                   |
| 78253        | 721                 | 20               | 104.3                  | 1.74                   |
| 77095        | 601                 | 6                | 76.5                   | 1.28                   |
| 78641        | 600                 | 13               | 177.1                  | 2.95                   |
| 78542        | 565                 | 12               | 125.0                  | 2.08                   |
| 75165        | 513                 | 5                | 211.3                  | 3.52                   |
| 77373        | 502                 | 9                | 175.1                  | 2.92                   |
| 75149        | 480                 | 10               | 160.8                  | 2.68                   |
| 78109        | 421                 | 15               | 137.2                  | 2.29                   |
| 75104        | 417                 | 5                | 123.4                  | 2.06                   |

ZIP code 78245 in the San Antonio area had the highest total Amazon Shopping sessions at 1,764, contributed by 19 users. ZIP code 78253, also in San Antonio, ranked second with 721 sessions from 20 users. ZIP code 77095 in the Houston area ranked third with 601 sessions from only 6 users, meaning those users were individually very active Amazon shoppers averaging about 100 sessions each during the observation period.

Average session duration also varied across ZIP codes. ZIP code 75165 in the Waxahachie area south of Dallas had the longest average session at 211.3 seconds (3.52 minutes), while ZIP code 77095 had the shortest at 76.5 seconds (1.28 minutes). These differences may reflect variation in how users interact with the app, whether browsing product listings, comparing prices, reading reviews, or simply checking order status. Without purchase data it is not possible to determine which sessions led to transactions, so session duration serves as the primary proxy for engagement depth.

5\. Conclusions

This project used session-level mobile app data from 556 Texas users to address two research questions: whether home ZIP codes can be inferred from app usage patterns, and how Amazon app users behave across different regions of Texas.

The home ZIP inference method worked well overall, successfully estimating a home location for 509 of 556 users (91.5 percent). The approach of identifying the most frequently recorded ZIP code during nighttime at-home hours proved effective, and many users showed high or perfect confidence scores. The main limitation of this method is the large proportion of sessions with missing ZIP codes, which reduced the usable pool from over 1.3 million sessions to approximately 319,000. Users with very few qualifying at-home sessions received less reliable estimates, and a minimum session threshold could improve accuracy in future applications.

For Amazon app usage, Amazon Shopping dominated with over 70 percent of all Amazon sessions. Contrary to what might be expected, Amazon Shopping was most active during night and overnight hours, accounting for over 42 percent of sessions, with evening adding another 26 percent. Together, after-hours sessions made up nearly 69 percent of all Amazon Shopping activity. This suggests that Texas users in this dataset tend to shop on Amazon after work and before sleep rather than during daytime hours. Regional analysis across 105 Texas ZIP codes showed that the San Antonio area had the highest total Amazon Shopping activity, while some Houston-area ZIP codes showed very high per-user session rates despite having fewer total users.

The primary limitation of this analysis is the high rate of missing ZIP codes. Future work could explore strategies to improve location coverage, such as using GPS coordinates when available or combining data across longer observation periods. The one-month window also limits generalizability, as shopping behavior may vary significantly by season or around major retail events. Additionally, because the dataset does not indicate whether sessions led to purchases, all engagement metrics are based on session counts and durations rather than conversion outcomes.

Overall, this project demonstrates that mobile app usage data can be used to infer home locations and study regional consumer behavior, while also illustrating the data quality challenges that must be addressed for such methods to be applied reliably at scale.

*The original report's appendix (charts and the per-user home ZIP table) is not included here, to protect panelist privacy. The SAS code is in `sas_project.sas`.*
