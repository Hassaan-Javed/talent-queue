-- =============================================================================
-- TalentQueue — Phase 7: 20 Domain Queries (PostgreSQL 18)
-- =============================================================================
-- Database:  talentqueue (db_lab_server, localhost:5432)
-- Execution: Open in pgAdmin 4 Query Tool on database "talentqueue" and press Execute (F5).
--            Highlight a single query to view its individual result grid.
-- Categories:
--   Q01–Q06 : Multi-table JOINs (6 queries, including 2 LEFT OUTER JOINs)
--   Q07–Q10 : GROUP BY and HAVING (4 queries)
--   Q11–Q14 : Subqueries (4 queries, including 2 correlated subqueries)
--   Q15–Q17 : Window Functions and CTEs (3 queries)
--   Q18–Q20 : Set Operations — UNION, INTERSECT, EXCEPT (3 queries)
-- =============================================================================

-- =============================================================================
-- CATEGORY 1: MULTI-TABLE JOINS (Q01–Q06)
-- =============================================================================

-- Q01 [INNER JOIN]: Top 10 ranked freelancers for the newest open job
-- Question: For the most recently posted open job, who are the top 10 ranked
-- freelancers in its Talent Queue, along with their level, hourly rate, rating, and score?
SELECT
    jp.title           AS job_title,
    f.name             AS freelancer_name,
    f.experience_level AS level,
    f.hourly_rate      AS hourly_usd,
    f.rating,
    jm.formula_version AS fv,
    jm.score
FROM job_postings jp
JOIN job_matches jm ON jm.job_id = jp.id
JOIN freelancers f  ON f.id = jm.freelancer_id
WHERE jp.id = (
    SELECT id FROM job_postings WHERE status = 'open' ORDER BY created_at DESC LIMIT 1
)
ORDER BY jm.score DESC, f.rating DESC
LIMIT 10;
/* Sample Result (10 rows):
+------------------------------------------+-----------------+--------+------------+--------+----+--------+
|                job_title                 | freelancer_name | level  | hourly_usd | rating | fv | score  |
+------------------------------------------+-----------------+--------+------------+--------+----+--------+
| Brand Refresh & Onboarding Illustrations | Lucas Weber     | junior |      18.98 |   0.00 |  4 | 0.8190 |
| Brand Refresh & Onboarding Illustrations | Nadia Benali    | junior |      19.31 |   0.00 |  4 | 0.8187 |
| Brand Refresh & Onboarding Illustrations | Fatima Noor     | junior |      18.96 |   0.00 |  4 | 0.8168 |
| Brand Refresh & Onboarding Illustrations | Rehan Haider    | junior |      21.95 |   0.00 |  4 | 0.7850 |
| Brand Refresh & Onboarding Illustrations | Chloe Bennett   | mid    |      25.24 |   0.00 |  4 | 0.7607 |
| Brand Refresh & Onboarding Illustrations | Usman Tariq     | mid    |      35.74 |   4.00 |  4 | 0.7591 |
| Brand Refresh & Onboarding Illustrations | Tomasz Nowak    | senior |      70.04 |   0.00 |  4 | 0.7536 |
| Brand Refresh & Onboarding Illustrations | Bilal Qureshi   | senior |      46.96 |   5.00 |  4 | 0.7511 |
| Brand Refresh & Onboarding Illustrations | Maham Zahid     | junior |      14.69 |   3.00 |  4 | 0.7464 |
| Brand Refresh & Onboarding Illustrations | Fawad Hussain   | senior |      77.19 |   0.00 |  4 | 0.7157 |
+------------------------------------------+-----------------+--------+------------+--------+----+--------+
*/

-- Q02 [INNER JOIN]: Active and completed projects with company, freelancer, and dates
-- Question: Which active or completed projects exist on the platform, which company
-- and recruiter hired which freelancer, and what are their start and end dates?
SELECT
    r.company  AS recruiter_company,
    r.name     AS recruiter_name,
    f.name     AS freelancer_name,
    jp.title   AS job_title,
    p.status   AS project_status,
    p.start_date,
    p.end_date
FROM projects p
JOIN job_postings jp ON jp.id = p.job_id
JOIN recruiters r    ON r.id  = p.recruiter_id
JOIN freelancers f   ON f.id  = p.freelancer_id
WHERE p.status IN ('active', 'completed')
ORDER BY p.start_date DESC
LIMIT 10;
/* Sample Result (10 rows):
+-------------------+----------------+-----------------+------------------------------------+----------------+------------+------------+
| recruiter_company | recruiter_name | freelancer_name |             job_title              | project_status | start_date |  end_date  |
+-------------------+----------------+-----------------+------------------------------------+----------------+------------+------------+
| PulseMetrics      | Rida Jamil     | Maya Lin        | Design QA & Responsive Audit       | completed      | 2027-02-22 | 2027-03-18 |
| Vertex Mobility   | Farah Naz      | Omar Farooq     | API & Database Integration QA Pass | completed      | 2027-02-22 | 2027-05-03 |
| PulseMetrics      | Rida Jamil     | Sana Riaz       | Design QA & Responsive Audit       | completed      | 2027-02-21 | 2027-04-25 |
| FinLedger AI      | Nadia Farooqi  | Hamza Raza      | SaaS Checkout Conversion Redesign  | active         | 2027-02-19 |            |
| CloudOps Labs     | Tariq Mahmood  | Daniel Brooks   | Churn Prediction Feature Pipeline  | completed      | 2027-02-16 | 2027-04-27 |
| CloudOps Labs     | Tariq Mahmood  | Talha Javed     | Churn Prediction Feature Pipeline  | active         | 2027-02-15 |            |
| ZestFood Delivery | Sofia Morales  | Mehwish Saleem  | E-Commerce Storefront Speed Sprint | active         | 2027-02-09 |            |
| Beacon LegalTech  | Amina Okafor   | Usman Tariq     | Real-Time Notification Center UI   | completed      | 2027-02-08 | 2027-04-24 |
| LumenData         | Jason Park     | Nimra Yousaf    | Accessible Form & Table Refactor   | completed      | 2027-02-08 | 2027-03-07 |
| ZestFood Delivery | Sofia Morales  | Noman Aslam     | E-Commerce Storefront Speed Sprint | completed      | 2027-02-07 | 2027-04-09 |
+-------------------+----------------+-----------------+------------------------------------+----------------+------------+------------+
*/

-- Q03 [INNER JOIN]: Available freelancers holding must-have skills at proficiency >= 4
-- Question: Which currently available freelancers possess must-have skills required by
-- open job postings at proficiency level 4 or 5?
SELECT
    jp.title           AS open_job,
    s.name             AS must_have_skill,
    f.name             AS freelancer_name,
    f.experience_level AS level,
    fs.proficiency,
    fs.years           AS skill_years
FROM job_postings jp
JOIN job_skills js        ON js.job_id = jp.id AND js.importance = 'must_have'
JOIN skills s             ON s.id = js.skill_id
JOIN freelancer_skills fs ON fs.skill_id = s.id AND fs.proficiency >= 4
JOIN freelancers f        ON f.id = fs.freelancer_id
WHERE jp.status = 'open'
  AND f.availability_status = 'available'
ORDER BY fs.proficiency DESC, fs.years DESC, jp.title
LIMIT 10;
/* Sample Result (10 rows):
+---------------------------------------+-----------------+-----------------+--------+-------------+-------------+
|               open_job                | must_have_skill | freelancer_name | level  | proficiency | skill_years |
+---------------------------------------+-----------------+-----------------+--------+-------------+-------------+
| E-Commerce Storefront Speed Sprint    | React           | Ethan Wright    | senior |           5 |        14.7 |
| Next.js B2B Marketing & Pricing Site  | React           | Ethan Wright    | senior |           5 |        14.7 |
| Recruiter Talent Queue Web Console    | React           | Ethan Wright    | senior |           5 |        14.7 |
| SaaS Analytics Dashboard in React     | React           | Ethan Wright    | senior |           5 |        14.7 |
| Android Offline-First Field App       | REST APIs       | Ethan Wright    | senior |           5 |        13.7 |
| FastAPI Microservice for Risk Scoring | REST APIs       | Ethan Wright    | senior |           5 |        13.7 |
| Flutter Courier Tracking App          | REST APIs       | Ethan Wright    | senior |           5 |        13.7 |
| Go Order Matching Engine Service      | REST APIs       | Ethan Wright    | senior |           5 |        13.7 |
| GraphQL Gateway Over REST Services    | REST APIs       | Ethan Wright    | senior |           5 |        13.7 |
| High-Throughput Webhook Dispatcher    | REST APIs       | Ethan Wright    | senior |           5 |        13.7 |
+---------------------------------------+-----------------+-----------------+--------+-------------+-------------+
*/

-- Q04 [LEFT OUTER JOIN]: Open jobs with any confirmed project (including zero-project jobs)
-- Question: List open job postings alongside their recruiter company and any confirmed
-- project / hired freelancer, including open jobs that have not resulted in a project yet.
SELECT
    jp.title  AS job_title,
    r.company AS company,
    jp.budget_type,
    jp.budget_max,
    p.status  AS project_status,
    f.name    AS hired_freelancer
FROM job_postings jp
JOIN recruiters r       ON r.id = jp.recruiter_id
LEFT JOIN projects p    ON p.job_id = jp.id
LEFT JOIN freelancers f ON f.id = p.freelancer_id
WHERE jp.status = 'open'
ORDER BY p.id NULLS FIRST, jp.created_at DESC
LIMIT 10;
/* Sample Result (10 rows):
+------------------------------------------+--------------------+-------------+------------+----------------+------------------+
|                job_title                 |      company       | budget_type | budget_max | project_status | hired_freelancer |
+------------------------------------------+--------------------+-------------+------------+----------------+------------------+
| Brand Refresh & Onboarding Illustrations | SaffronPay         | fixed       |    2600.00 |                |                  |
| Component Handoff & Accessibility Kit    | HarborGrid Systems | fixed       |    2900.00 |                |                  |
| Mobile Marketplace UX & Figma Kit        | KiteLogistics      | fixed       |    4400.00 |                |                  |
| Database Backup & Disaster Recovery      | PaySpark Fintech   | fixed       |    3900.00 |                |                  |
| Resume & Brief NLP Triage Model          | Cinder AI          | hourly      |      75.00 |                |                  |
| AWS EKS & Terraform Platform Setup       | Anchor Property    | hourly      |      85.00 |                |                  |
| Recruiter Talent Queue Web Console       | StratosDev         | fixed       |    6800.00 |                |                  |
| Multi-Tenant SaaS Auth Hardening         | BrightCart         | hourly      |      80.00 |                |                  |
| Go Order Matching Engine Service         | Meridian Security  | fixed       |   12000.00 |                |                  |
| GraphQL Gateway Over REST Services       | SwiftRoute         | hourly      |      68.00 |                |                  |
+------------------------------------------+--------------------+-------------+------------+----------------+------------------+
*/

-- Q05 [LEFT OUTER JOIN]: Senior freelancers with completed projects and average review score
-- Question: What is every senior freelancer's completed project count and average
-- received review rating, including senior freelancers who have not been reviewed yet?
SELECT
    f.name                                                                                   AS freelancer_name,
    f.availability_status                                                                    AS availability,
    COUNT(DISTINCT p.id)                                                                     AS completed_projects,
    COUNT(DISTINCT (rv.project_id, rv.reviewer_id)) FILTER (WHERE rv.project_id IS NOT NULL) AS review_count,
    ROUND(AVG(rv.rating)::NUMERIC, 2)                                                        AS avg_review_score
FROM freelancers f
LEFT JOIN projects p ON p.freelancer_id = f.id AND p.status = 'completed'
LEFT JOIN reviews rv ON rv.reviewee_id  = f.id
WHERE f.experience_level = 'senior'
GROUP BY f.id, f.name, f.availability_status
ORDER BY completed_projects DESC, f.name
LIMIT 10;
/* Sample Result (10 rows):
+-----------------+---------------------+--------------------+--------------+------------------+
| freelancer_name |    availability     | completed_projects | review_count | avg_review_score |
+-----------------+---------------------+--------------------+--------------+------------------+
| Arjun Mehta     | partially_available |                  2 |            2 |             4.50 |
| Hassan Raza     | partially_available |                  2 |            2 |             4.00 |
| Bilal Qureshi   | available           |                  1 |            1 |             5.00 |
| Ethan Wright    | available           |                  1 |            1 |             4.00 |
| Mehwish Saleem  | available           |                  1 |            1 |             4.00 |
| Noah Kim        | available           |                  1 |            1 |             4.00 |
| Anum Shah       | available           |                  0 |            0 |                  |
| Arslan Sheikh   | available           |                  0 |            0 |                  |
| Fawad Hussain   | available           |                  0 |            0 |                  |
| Kiran Aftab     | partially_available |                  0 |            0 |                  |
+-----------------+---------------------+--------------------+--------------+------------------+
*/

-- Q06 [INNER JOIN]: Active job briefs on open jobs alongside match scores
-- Question: For active freelancer briefs submitted on open jobs, how does each
-- freelancer's proposed rate compare to the job budget and precomputed match score?
SELECT
    jp.title AS job_title,
    f.name   AS freelancer_name,
    jm.score AS match_score,
    jb.proposed_rate,
    jp.budget_min,
    jp.budget_max,
    jb.proposed_start_date
FROM job_briefs jb
JOIN job_postings jp ON jp.id = jb.job_id
JOIN freelancers f   ON f.id  = jb.freelancer_id
JOIN job_matches jm  ON jm.job_id = jb.job_id AND jm.freelancer_id = jb.freelancer_id
WHERE jp.status = 'open'
  AND jb.is_withdrawn = FALSE
ORDER BY jm.score DESC
LIMIT 10;
/* Sample Result (10 rows):
+-------------------------------------------+-----------------+-------------+---------------+------------+------------+---------------------+
|                 job_title                 | freelancer_name | match_score | proposed_rate | budget_min | budget_max | proposed_start_date |
+-------------------------------------------+-----------------+-------------+---------------+------------+------------+---------------------+
| Fintech Wallet Mobile App MVP             | Nimra Yousaf    |      0.9049 |       5913.63 |    5000.00 |    8500.00 | 2027-01-13          |
| Android Push Notification Refactor        | Rabia Anwar     |      0.8863 |         27.69 |      30.00 |      55.00 | 2027-01-19          |
| Multi-Tenant SaaS Auth Hardening          | Noah Kim        |      0.8797 |               |      45.00 |      80.00 |                     |
| PostgreSQL Matchmaking Query Optimization | Anum Shah       |      0.8678 |         52.14 |      40.00 |      75.00 | 2027-01-26          |
| E-Commerce Storefront Speed Sprint        | Mehwish Saleem  |      0.8561 |         57.37 |      35.00 |      60.00 | 2027-02-06          |
| FastAPI Microservice for Risk Scoring     | Hafsa Iqbal     |      0.8557 |               |      35.00 |      65.00 | 2027-02-07          |
| Multi-Tenant SaaS Auth Hardening          | Kamran Butt     |      0.8404 |         82.07 |      45.00 |      80.00 | 2027-01-27          |
| Flutter Courier Tracking App              | Nimra Yousaf    |      0.8360 |         33.78 |      25.00 |      45.00 | 2027-01-14          |
| PostgreSQL Matchmaking Query Optimization | Amira Hassan    |      0.8342 |               |      40.00 |      75.00 | 2027-01-18          |
| Design QA & Responsive Audit              | Usman Tariq     |      0.8289 |               |      18.00 |      34.00 | 2027-02-25          |
+-------------------------------------------+-----------------+-------------+---------------+------------+------------+---------------------+
*/

-- =============================================================================
-- CATEGORY 2: GROUP BY AND HAVING (Q07–Q10)
-- =============================================================================

-- Q07 [GROUP BY / HAVING]: Skills demanded by at least 6 job postings
-- Question: Which skills appear in at least 6 job postings, split into must-have
-- vs. nice-to-have requirements?
SELECT
    s.name                                                 AS skill_name,
    s.category,
    COUNT(*)                                               AS total_job_mentions,
    COUNT(*) FILTER (WHERE js.importance = 'must_have')    AS must_have_count,
    COUNT(*) FILTER (WHERE js.importance = 'nice_to_have') AS nice_to_have_count
FROM skills s
JOIN job_skills js ON js.skill_id = s.id
GROUP BY s.id, s.name, s.category
HAVING COUNT(*) >= 6
ORDER BY total_job_mentions DESC, must_have_count DESC;
/* Sample Result (17 rows):
+-------------------+--------------+--------------------+-----------------+--------------------+
|    skill_name     |   category   | total_job_mentions | must_have_count | nice_to_have_count |
+-------------------+--------------+--------------------+-----------------+--------------------+
| Git               | Cloud/DevOps |                 23 |              10 |                 13 |
| REST APIs         | Backend      |                 21 |              13 |                  8 |
| PostgreSQL        | Database     |                 17 |               8 |                  9 |
| Docker            | Cloud/DevOps |                 14 |               6 |                  8 |
| HTML/CSS          | Frontend     |                 13 |               4 |                  9 |
| SQL               | Database     |                 12 |               9 |                  3 |
| TypeScript        | Frontend     |                 12 |               7 |                  5 |
| Automated Testing | QA           |                 10 |               3 |                  7 |
| Python            | Backend      |                  9 |               5 |                  4 |
| Figma             | Design       |                  8 |               5 |                  3 |
| React             | Frontend     |                  8 |               4 |                  4 |
| Firebase          | Mobile       |                  8 |               3 |                  5 |
| UI/UX Design      | Design       |                  7 |               4 |                  3 |
| Kotlin            | Mobile       |                  7 |               3 |                  4 |
| AWS               | Cloud/DevOps |                  6 |               2 |                  4 |
| Node.js           | Backend      |                  6 |               1 |                  5 |
| Android SDK       | Mobile       |                  6 |               1 |                  5 |
+-------------------+--------------+--------------------+-----------------+--------------------+
*/

-- Q08 [GROUP BY / HAVING]: Recruiters with >= 4 invitations and >= 25% confirm rate
-- Question: Which recruiters have sent at least 4 invitations and converted at least
-- 25% of them into confirmed handshakes?
SELECT
    r.name                                              AS recruiter_name,
    r.company,
    COUNT(rr.id)                                        AS invitations_sent,
    COUNT(rr.id) FILTER (WHERE rr.status = 'confirmed') AS confirmed_count,
    ROUND(
        100.0 * COUNT(rr.id) FILTER (WHERE rr.status = 'confirmed') / COUNT(rr.id),
        1
    )                                                   AS confirm_rate_pct
FROM recruiters r
JOIN recruiter_requests rr ON rr.recruiter_id = r.id
GROUP BY r.id, r.name, r.company
HAVING COUNT(rr.id) >= 4
   AND (COUNT(rr.id) FILTER (WHERE rr.status = 'confirmed'))::NUMERIC / COUNT(rr.id) >= 0.25
ORDER BY confirm_rate_pct DESC, invitations_sent DESC
LIMIT 10;
/* Sample Result (10 rows):
+----------------+--------------------+------------------+-----------------+------------------+
| recruiter_name |      company       | invitations_sent | confirmed_count | confirm_rate_pct |
+----------------+--------------------+------------------+-----------------+------------------+
| Sofia Morales  | ZestFood Delivery  |                4 |               3 |             75.0 |
| Rida Jamil     | PulseMetrics       |                6 |               4 |             66.7 |
| Zoya Kamal     | QuickKart Retail   |                5 |               3 |             60.0 |
| Shazia Perveen | OrbitStack Cloud   |                5 |               3 |             60.0 |
| Olivia Hart    | Kestrel Robotics   |                5 |               2 |             40.0 |
| Asadullah Baig | SaffronPay         |                9 |               3 |             33.3 |
| Adeel Mumtaz   | DataLoom Analytics |                6 |               2 |             33.3 |
| Nadia Farooqi  | FinLedger AI       |               10 |               3 |             30.0 |
| Imran Qadir    | MedSync Health     |                7 |               2 |             28.6 |
| Tariq Mahmood  | CloudOps Labs      |                8 |               2 |             25.0 |
+----------------+--------------------+------------------+-----------------+------------------+
*/

-- Q09 [GROUP BY / HAVING]: Multi-skilled freelancers (>= 6 skills, avg proficiency >= 4.0)
-- Question: Which freelancers list at least 6 skills on their profile while maintaining
-- an average self-rated proficiency of 4.0 or higher?
SELECT
    f.name                                 AS freelancer_name,
    f.experience_level                     AS level,
    f.hourly_rate                          AS hourly_usd,
    COUNT(fs.skill_id)                     AS skill_count,
    ROUND(AVG(fs.proficiency)::NUMERIC, 2) AS avg_proficiency
FROM freelancers f
JOIN freelancer_skills fs ON fs.freelancer_id = f.id
GROUP BY f.id, f.name, f.experience_level, f.hourly_rate
HAVING COUNT(fs.skill_id) >= 6
   AND AVG(fs.proficiency) >= 4.0
ORDER BY avg_proficiency DESC, skill_count DESC
LIMIT 10;
/* Sample Result (10 rows):
+-----------------+--------+------------+-------------+-----------------+
| freelancer_name | level  | hourly_usd | skill_count | avg_proficiency |
+-----------------+--------+------------+-------------+-----------------+
| Ethan Wright    | senior |      88.90 |           8 |            4.63 |
| Youssef Haddad  | senior |      74.47 |           8 |            4.50 |
| Sara Ahmed      | senior |      70.72 |           8 |            4.50 |
| Arslan Sheikh   | senior |      69.93 |           8 |            4.25 |
| Zeeshan Mirza   | senior |      89.74 |           8 |            4.25 |
| Sophia Patel    | senior |      82.03 |           8 |            4.25 |
| Mehwish Saleem  | senior |      74.22 |           9 |            4.22 |
| Anum Shah       | senior |      46.10 |           9 |            4.22 |
| Bilal Qureshi   | senior |      46.96 |           7 |            4.14 |
| Fawad Hussain   | senior |      77.19 |           9 |            4.11 |
+-----------------+--------+------------+-------------+-----------------+
*/

-- Q10 [GROUP BY / HAVING]: Open jobs with >= 23 matches and avg score >= 0.72
-- Question: Which open job postings have deep, high-scoring Talent Queues (at least
-- 23 matched freelancers and an average match score of 0.72 or higher)?
SELECT
    jp.title                         AS job_title,
    jp.budget_type,
    COUNT(jm.freelancer_id)          AS queue_depth,
    ROUND(AVG(jm.score)::NUMERIC, 4) AS avg_score,
    MAX(jm.score)                    AS top_score
FROM job_postings jp
JOIN job_matches jm ON jm.job_id = jp.id
WHERE jp.status = 'open'
GROUP BY jp.id, jp.title, jp.budget_type
HAVING COUNT(jm.freelancer_id) >= 23
   AND AVG(jm.score) >= 0.72
ORDER BY avg_score DESC
LIMIT 10;
/* Sample Result (10 rows):
+-------------------------------------------+-------------+-------------+-----------+-----------+
|                 job_title                 | budget_type | queue_depth | avg_score | top_score |
+-------------------------------------------+-------------+-------------+-----------+-----------+
| PostgreSQL Matchmaking Query Optimization | hourly      |          23 |    0.8249 |    0.9515 |
| GraphQL Gateway Over REST Services        | hourly      |          23 |    0.7939 |    0.8846 |
| Android Push Notification Refactor        | hourly      |          25 |    0.7926 |    0.9252 |
| Inventory Sync API Integration            | fixed       |          26 |    0.7919 |    0.9219 |
| FastAPI Microservice for Risk Scoring     | hourly      |          25 |    0.7905 |    0.8682 |
| Multi-Tenant SaaS Auth Hardening          | hourly      |          24 |    0.7857 |    0.9049 |
| Legacy SQL Migration to PostgreSQL 18     | fixed       |          26 |    0.7832 |    0.8816 |
| Resume & Brief NLP Triage Model           | hourly      |          25 |    0.7780 |    0.8537 |
| Flutter Courier Tracking App              | hourly      |          25 |    0.7663 |    0.9450 |
| E-Commerce Storefront Speed Sprint        | hourly      |          24 |    0.7641 |    0.8978 |
+-------------------------------------------+-------------+-------------+-----------+-----------+
*/

-- =============================================================================
-- CATEGORY 3: SUBQUERIES (Q11–Q14)
-- =============================================================================

-- Q11 [SCALAR SUBQUERY]: Available mid/senior freelancers priced below platform avg rate
-- Question: Which available mid-level or senior freelancers charge less than the
-- overall platform average hourly rate?
SELECT
    f.name                                                        AS freelancer_name,
    f.experience_level                                            AS level,
    f.hourly_rate                                                 AS hourly_usd,
    (SELECT ROUND(AVG(hourly_rate)::NUMERIC, 2) FROM freelancers) AS platform_avg_usd,
    f.rating
FROM freelancers f
WHERE f.availability_status = 'available'
  AND f.experience_level IN ('mid', 'senior')
  AND f.hourly_rate < (SELECT AVG(hourly_rate) FROM freelancers)
ORDER BY f.hourly_rate ASC
LIMIT 10;
/* Sample Result (6 rows):
+-----------------+-------+------------+------------------+--------+
| freelancer_name | level | hourly_usd | platform_avg_usd | rating |
+-----------------+-------+------------+------------------+--------+
| Maya Lin        | mid   |      27.86 |            38.95 |   4.00 |
| Hamza Raza      | mid   |      31.67 |            38.95 |   0.00 |
| David Chen      | mid   |      32.11 |            38.95 |   0.00 |
| Kamran Butt     | mid   |      32.33 |            38.95 |   0.00 |
| Hafsa Iqbal     | mid   |      33.06 |            38.95 |   0.00 |
| Rabia Anwar     | mid   |      35.62 |            38.95 |   0.00 |
+-----------------+-------+------------+------------------+--------+
*/

-- Q12 [NOT IN SUBQUERY]: Match-eligible freelancers not yet hired on any project
-- Question: Which match-eligible, non-suspended freelancers have never been hired
-- onto any project yet?
SELECT
    f.name                 AS freelancer_name,
    f.experience_level     AS level,
    f.hourly_rate          AS hourly_usd,
    f.availability_status  AS availability,
    f.profile_completeness AS completeness_pct
FROM freelancers f
JOIN users u ON u.id = f.id
WHERE u.is_suspended = FALSE
  AND f.availability_status <> 'unavailable'
  AND f.profile_completeness >= 60
  AND f.id NOT IN (
      SELECT p.freelancer_id FROM projects p
  )
ORDER BY f.profile_completeness DESC, f.hourly_rate ASC
LIMIT 10;
/* Sample Result (10 rows):
+-----------------+--------+------------+--------------+------------------+
| freelancer_name | level  | hourly_usd | availability | completeness_pct |
+-----------------+--------+------------+--------------+------------------+
| Lucas Weber     | junior |      18.98 | available    |               97 |
| Saad Mahmood    | junior |      22.05 | available    |               97 |
| Zainab Malik    | junior |      18.61 | available    |               96 |
| Priya Nair      | mid    |      44.92 | available    |               95 |
| Rehan Haider    | junior |      21.95 | available    |               90 |
| Hafsa Iqbal     | mid    |      33.06 | available    |               87 |
| Rabia Anwar     | mid    |      35.62 | available    |               85 |
| Zeeshan Mirza   | senior |      89.74 | available    |               84 |
| Ayesha Siddiqui | junior |      13.78 | available    |               80 |
| Iqra Bashir     | junior |      17.08 | available    |               79 |
+-----------------+--------+------------+--------------+------------------+
*/

-- Q13 [CORRELATED SUBQUERY]: Top-scoring (#1) freelancer for each open job
-- Question: For each open job posting, which freelancer(s) hold the highest match
-- score in that specific job's Talent Queue?
SELECT
    jp.title           AS open_job,
    f.name             AS top_freelancer,
    f.experience_level AS level,
    f.hourly_rate      AS hourly_usd,
    jm.score           AS winning_score
FROM job_matches jm
JOIN job_postings jp ON jp.id = jm.job_id
JOIN freelancers f   ON f.id  = jm.freelancer_id
WHERE jp.status = 'open'
  AND jm.score = (
      SELECT MAX(jm2.score)
      FROM job_matches jm2
      WHERE jm2.job_id = jm.job_id
  )
ORDER BY jm.score DESC, jp.title
LIMIT 10;
/* Sample Result (10 rows):
+-------------------------------------------+----------------+--------+------------+---------------+
|                 open_job                  | top_freelancer | level  | hourly_usd | winning_score |
+-------------------------------------------+----------------+--------+------------+---------------+
| PostgreSQL Matchmaking Query Optimization | Sara Ahmed     | senior |      70.72 |        0.9515 |
| Flutter Courier Tracking App              | Hamza Raza     | mid    |      31.67 |        0.9450 |
| Android Push Notification Refactor        | Hamza Raza     | mid    |      31.67 |        0.9252 |
| Inventory Sync API Integration            | Hafsa Iqbal    | mid    |      33.06 |        0.9219 |
| Fintech Wallet Mobile App MVP             | Nimra Yousaf   | mid    |      39.13 |        0.9049 |
| Multi-Tenant SaaS Auth Hardening          | Sara Ahmed     | senior |      70.72 |        0.9049 |
| E-Commerce Storefront Speed Sprint        | Bilal Qureshi  | senior |      46.96 |        0.8978 |
| GraphQL Gateway Over REST Services        | Noah Kim       | senior |      52.65 |        0.8846 |
| Legacy SQL Migration to PostgreSQL 18     | Maya Lin       | mid    |      27.86 |        0.8816 |
| Node.js REST API for Marketplace          | Sara Ahmed     | senior |      70.72 |        0.8794 |
+-------------------------------------------+----------------+--------+------------+---------------+
*/

-- Q14 [CORRELATED SUBQUERY]: Briefs proposing a rate below that same job's average
-- Question: Which active freelancer briefs propose a rate strictly lower than the
-- average proposed rate submitted on that exact same job?
SELECT
    jp.title         AS job_title,
    f.name           AS freelancer_name,
    jb.proposed_rate AS candidate_rate,
    (
        SELECT ROUND(AVG(jb2.proposed_rate)::NUMERIC, 2)
        FROM job_briefs jb2
        WHERE jb2.job_id = jb.job_id
          AND jb2.proposed_rate IS NOT NULL
    )                AS job_avg_proposed_rate
FROM job_briefs jb
JOIN job_postings jp ON jp.id = jb.job_id
JOIN freelancers f   ON f.id  = jb.freelancer_id
WHERE jb.is_withdrawn = FALSE
  AND jb.proposed_rate IS NOT NULL
  AND jb.proposed_rate < (
      SELECT AVG(jb2.proposed_rate)
      FROM job_briefs jb2
      WHERE jb2.job_id = jb.job_id
        AND jb2.proposed_rate IS NOT NULL
  )
ORDER BY jp.title, jb.proposed_rate ASC
LIMIT 10;
/* Sample Result (10 rows):
+------------------------------------+-----------------+----------------+-----------------------+
|             job_title              | freelancer_name | candidate_rate | job_avg_proposed_rate |
+------------------------------------+-----------------+----------------+-----------------------+
| Accessible Form & Table Refactor   | Bilal Qureshi   |        1737.75 |               2101.94 |
| Airflow ETL Pipeline on PostgreSQL | Noah Kim        |        4763.02 |               6057.40 |
| Airflow ETL Pipeline on PostgreSQL | Waqas Akram     |        5616.22 |               6057.40 |
| Airflow ETL Pipeline on PostgreSQL | Mehwish Saleem  |        5805.41 |               6057.40 |
| Android Offline-First Field App    | Arjun Mehta     |        4183.79 |               4656.59 |
| Android Onboarding & KYC Flow      | Arslan Sheikh   |        3727.85 |               4746.75 |
| Android Onboarding & KYC Flow      | Elena Novak     |        3801.97 |               4746.75 |
| Android Push Notification Refactor | Rabia Anwar     |          27.69 |                 39.14 |
| API & Database Integration QA Pass | Usman Tariq     |        2216.68 |               2943.42 |
| API & Database Integration QA Pass | Noman Aslam     |        2915.10 |               2943.42 |
+------------------------------------+-----------------+----------------+-----------------------+
*/

-- =============================================================================
-- CATEGORY 4: WINDOW FUNCTIONS AND CTEs (Q15–Q17)
-- =============================================================================

-- Q15 [CTE + DENSE_RANK]: Top 3 ranked candidates per job for the 3 newest open jobs
-- Question: Using a window rank partitioned by job, who are the top 3 candidates in
-- the Talent Queue for each of the 3 most recently posted open jobs?
WITH latest_open_jobs AS (
    SELECT id, title
    FROM job_postings
    WHERE status = 'open'
    ORDER BY created_at DESC
    LIMIT 3
),
ranked_queue AS (
    SELECT
        loj.title                                                         AS job_title,
        f.name                                                            AS freelancer_name,
        f.experience_level                                                AS level,
        jm.score,
        DENSE_RANK() OVER (PARTITION BY jm.job_id ORDER BY jm.score DESC) AS queue_rank
    FROM latest_open_jobs loj
    JOIN job_matches jm ON jm.job_id = loj.id
    JOIN freelancers f  ON f.id = jm.freelancer_id
)
SELECT job_title, queue_rank, freelancer_name, level, score
FROM ranked_queue
WHERE queue_rank <= 3
ORDER BY job_title, queue_rank, freelancer_name;
/* Sample Result (9 rows):
+------------------------------------------+------------+-----------------+--------+--------+
|                job_title                 | queue_rank | freelancer_name | level  | score  |
+------------------------------------------+------------+-----------------+--------+--------+
| Brand Refresh & Onboarding Illustrations |          1 | Lucas Weber     | junior | 0.8190 |
| Brand Refresh & Onboarding Illustrations |          2 | Nadia Benali    | junior | 0.8187 |
| Brand Refresh & Onboarding Illustrations |          3 | Fatima Noor     | junior | 0.8168 |
| Component Handoff & Accessibility Kit    |          1 | Tomasz Nowak    | senior | 0.7954 |
| Component Handoff & Accessibility Kit    |          2 | Lucas Weber     | junior | 0.7919 |
| Component Handoff & Accessibility Kit    |          3 | Bilal Qureshi   | senior | 0.7802 |
| Design QA & Responsive Audit             |          1 | Nadia Benali    | junior | 0.8534 |
| Design QA & Responsive Audit             |          2 | Lucas Weber     | junior | 0.8434 |
| Design QA & Responsive Audit             |          3 | Usman Tariq     | mid    | 0.8289 |
+------------------------------------------+------------+-----------------+--------+--------+
*/

-- Q16 [CTE + WINDOW SUM]: Recruiter hiring funnel and % share of platform confirmations
-- Question: What is each recruiter's invitation-to-confirmation funnel, and what
-- percentage share of all confirmed platform handshakes did each recruiter produce?
WITH recruiter_funnel AS (
    SELECT
        r.name                                                             AS recruiter_name,
        r.company,
        COUNT(rr.id)                                                       AS invited,
        COUNT(rr.id) FILTER (WHERE rr.status IN ('accepted', 'confirmed')) AS accepted_or_confirmed,
        COUNT(rr.id) FILTER (WHERE rr.status = 'confirmed')                AS confirmed
    FROM recruiters r
    JOIN recruiter_requests rr ON rr.recruiter_id = r.id
    GROUP BY r.id, r.name, r.company
)
SELECT
    recruiter_name,
    company,
    invited,
    accepted_or_confirmed,
    confirmed,
    ROUND(100.0 * confirmed / NULLIF(SUM(confirmed) OVER (), 0), 2) AS pct_of_platform_confirmations
FROM recruiter_funnel
WHERE confirmed > 0
ORDER BY confirmed DESC, invited DESC
LIMIT 10;
/* Sample Result (10 rows):
+----------------+--------------------+---------+-----------------------+-----------+-------------------------------+
| recruiter_name |      company       | invited | accepted_or_confirmed | confirmed | pct_of_platform_confirmations |
+----------------+--------------------+---------+-----------------------+-----------+-------------------------------+
| Rida Jamil     | PulseMetrics       |       6 |                     4 |         4 |                          9.52 |
| Nadia Farooqi  | FinLedger AI       |      10 |                     4 |         3 |                          7.14 |
| Asadullah Baig | SaffronPay         |       9 |                     5 |         3 |                          7.14 |
| Zoya Kamal     | QuickKart Retail   |       5 |                     3 |         3 |                          7.14 |
| Shazia Perveen | OrbitStack Cloud   |       5 |                     3 |         3 |                          7.14 |
| Sofia Morales  | ZestFood Delivery  |       4 |                     4 |         3 |                          7.14 |
| Tariq Mahmood  | CloudOps Labs      |       8 |                     4 |         2 |                          4.76 |
| Imran Qadir    | MedSync Health     |       7 |                     2 |         2 |                          4.76 |
| Adeel Mumtaz   | DataLoom Analytics |       6 |                     2 |         2 |                          4.76 |
| Olivia Hart    | Kestrel Robotics   |       5 |                     3 |         2 |                          4.76 |
+----------------+--------------------+---------+-----------------------+-----------+-------------------------------+
*/

-- Q17 [CTE + WINDOW AVG/RANK]: Top 3 most affordable freelancers per experience tier
-- Question: How do the 3 most affordable available freelancers in each experience tier
-- (junior, mid, senior) compare against their own tier's average hourly rate?
WITH tier_comparison AS (
    SELECT
        f.name                                                                       AS freelancer_name,
        f.experience_level                                                           AS level,
        f.hourly_rate,
        ROUND(AVG(f.hourly_rate) OVER (PARTITION BY f.experience_level)::NUMERIC, 2) AS tier_avg_rate,
        RANK() OVER (PARTITION BY f.experience_level ORDER BY f.hourly_rate ASC)     AS affordability_rank
    FROM freelancers f
    WHERE f.availability_status = 'available'
)
SELECT
    freelancer_name,
    level,
    hourly_rate,
    tier_avg_rate,
    (hourly_rate - tier_avg_rate) AS diff_from_tier_avg,
    affordability_rank
FROM tier_comparison
WHERE affordability_rank <= 3
ORDER BY level, affordability_rank;
/* Sample Result (9 rows):
+-----------------+--------+-------------+---------------+--------------------+--------------------+
| freelancer_name | level  | hourly_rate | tier_avg_rate | diff_from_tier_avg | affordability_rank |
+-----------------+--------+-------------+---------------+--------------------+--------------------+
| Ayesha Siddiqui | junior |       13.78 |         18.92 |              -5.14 |                  1 |
| Maham Zahid     | junior |       14.69 |         18.92 |              -4.23 |                  2 |
| Mateo Silva     | junior |       15.28 |         18.92 |              -3.64 |                  3 |
| Maya Lin        | mid    |       27.86 |         34.59 |              -6.73 |                  1 |
| Hamza Raza      | mid    |       31.67 |         34.59 |              -2.92 |                  2 |
| David Chen      | mid    |       32.11 |         34.59 |              -2.48 |                  3 |
| Anum Shah       | senior |       46.10 |         71.62 |             -25.52 |                  1 |
| Bilal Qureshi   | senior |       46.96 |         71.62 |             -24.66 |                  2 |
| Noah Kim        | senior |       52.65 |         71.62 |             -18.97 |                  3 |
+-----------------+--------+-------------+---------------+--------------------+--------------------+
*/

-- =============================================================================
-- CATEGORY 5: SET OPERATIONS — UNION, INTERSECT, EXCEPT (Q18–Q20)
-- =============================================================================

-- Q18 [UNION]: Freelancers engaged on Kotlin Multi-Screen Checkout Redesign (invite OR brief)
-- Question: For the job "Kotlin Multi-Screen Checkout Redesign", produce a combined
-- deduplicated list of freelancers engaged via recruiter invitation OR submitted brief.
SELECT
    jp.title     AS job_title,
    f.name       AS freelancer_name,
    'invitation' AS channel
FROM recruiter_requests rr
JOIN job_postings jp ON jp.id = rr.job_id
JOIN freelancers f   ON f.id  = rr.freelancer_id
WHERE jp.title = 'Kotlin Multi-Screen Checkout Redesign'

UNION

SELECT
    jp.title    AS job_title,
    f.name      AS freelancer_name,
    'job_brief' AS channel
FROM job_briefs jb
JOIN job_postings jp ON jp.id = jb.job_id
JOIN freelancers f   ON f.id  = jb.freelancer_id
WHERE jp.title = 'Kotlin Multi-Screen Checkout Redesign'
  AND jb.is_withdrawn = FALSE
ORDER BY channel, freelancer_name;
/* Sample Result (10 rows):
+---------------------------------------+-----------------+------------+
|               job_title               | freelancer_name |  channel   |
+---------------------------------------+-----------------+------------+
| Kotlin Multi-Screen Checkout Redesign | Danish Ali      | invitation |
| Kotlin Multi-Screen Checkout Redesign | Hannah Fischer  | invitation |
| Kotlin Multi-Screen Checkout Redesign | Maham Zahid     | invitation |
| Kotlin Multi-Screen Checkout Redesign | Maya Lin        | invitation |
| Kotlin Multi-Screen Checkout Redesign | Nadia Benali    | invitation |
| Kotlin Multi-Screen Checkout Redesign | Noman Aslam     | invitation |
| Kotlin Multi-Screen Checkout Redesign | Danish Ali      | job_brief  |
| Kotlin Multi-Screen Checkout Redesign | Fatima Noor     | job_brief  |
| Kotlin Multi-Screen Checkout Redesign | Talha Javed     | job_brief  |
| Kotlin Multi-Screen Checkout Redesign | Usman Tariq     | job_brief  |
+---------------------------------------+-----------------+------------+
*/

-- Q19 [INTERSECT]: (Job, Freelancer) pairs with BOTH an active brief AND an invitation
-- Question: Which freelancers both submitted an active brief on a job AND received a
-- formal recruiter invitation for that exact same job?
WITH overlapping_pairs AS (
    SELECT job_id, freelancer_id
    FROM job_briefs
    WHERE is_withdrawn = FALSE

    INTERSECT

    SELECT job_id, freelancer_id
    FROM recruiter_requests
)
SELECT
    jp.title  AS job_title,
    f.name    AS freelancer_name,
    rr.status AS invitation_status,
    rr.source
FROM overlapping_pairs op
JOIN job_postings jp       ON jp.id = op.job_id
JOIN freelancers f         ON f.id  = op.freelancer_id
JOIN recruiter_requests rr ON rr.job_id = op.job_id AND rr.freelancer_id = op.freelancer_id
ORDER BY jp.title, f.name
LIMIT 10;
/* Sample Result (10 rows):
+------------------------------------------+-----------------+-------------------+--------+
|                job_title                 | freelancer_name | invitation_status | source |
+------------------------------------------+-----------------+-------------------+--------+
| Airflow ETL Pipeline on PostgreSQL       | Iqra Bashir     | expired           | brief  |
| AWS EKS & Terraform Platform Setup       | Priya Nair      | declined          | brief  |
| Brand Refresh & Onboarding Illustrations | Tomasz Nowak    | declined          | brief  |
| Churn Prediction Feature Pipeline        | Marium Khan     | accepted          | brief  |
| Churn Prediction Feature Pipeline        | Talha Javed     | confirmed         | brief  |
| E-Commerce Storefront Speed Sprint       | Liam O'Connor   | confirmed         | brief  |
| E-Commerce Storefront Speed Sprint       | Mehwish Saleem  | confirmed         | brief  |
| End-to-End Cypress Regression Suite      | Nadia Benali    | pending           | brief  |
| FastAPI Microservice for Risk Scoring    | Hafsa Iqbal     | pending           | brief  |
| FastAPI Microservice for Risk Scoring    | Marium Khan     | declined          | brief  |
+------------------------------------------+-----------------+-------------------+--------+
*/

-- Q20 [EXCEPT]: Catalog skills never marked must_have on any open job posting
-- Question: Which skills in the master catalog are NOT currently marked as must_have
-- on any open job posting?
SELECT s.id, s.name AS skill_name, s.category
FROM skills s

EXCEPT

SELECT s.id, s.name AS skill_name, s.category
FROM skills s
JOIN job_skills js   ON js.skill_id = s.id
JOIN job_postings jp ON jp.id = js.job_id
WHERE jp.status = 'open'
  AND js.importance = 'must_have'
ORDER BY category, skill_name;
/* Sample Result (21 rows):
+----+-----------------+--------------+
| id |   skill_name    |   category   |
+----+-----------------+--------------+
| 17 | Django          | Backend      |
| 16 | Express.js      | Backend      |
| 18 | FastAPI         | Backend      |
| 19 | Go              | Backend      |
| 21 | GraphQL         | Backend      |
| 20 | Java            | Backend      |
| 36 | CI/CD Pipelines | Cloud/DevOps |
| 34 | Kubernetes      | Cloud/DevOps |
| 35 | Terraform       | Cloud/DevOps |
| 29 | Apache Airflow  | Data/AI      |
| 31 | NLP             | Data/AI      |
| 32 | Power BI        | Data/AI      |
| 30 | TensorFlow      | Data/AI      |
| 28 | MongoDB         | Database     |
| 27 | Redis           | Database     |
| 23 | Next.js         | Frontend     |
| 25 | Tailwind CSS    | Frontend     |
| 24 | Vue.js          | Frontend     |
| 13 | iOS UIKit       | Mobile       |
| 11 | Jetpack Compose | Mobile       |
| 40 | Cypress         | QA           |
+----+-----------------+--------------+
*/
