-- =============================================================================
-- TalentQueue — Phase 7: 3 Views & 2 Performance Indexes (PostgreSQL 18)
-- =============================================================================
-- Database:  talentqueue (db_lab_server, localhost:5432)
-- Execution: Open in pgAdmin 4 Query Tool on database "talentqueue" and press Execute (F5).
--            Highlight any individual statement to view its result grid or EXPLAIN output.
-- Contents:
--   Part A — 3 Views:
--     1. v_safe_recruiter_contacts  (Security / Access Restriction)
--     2. v_recruiter_hiring_summary (Reporting)
--     3. v_open_jobs_feed           (Operational App Feed)
--   Part B — 2 Indexes with EXPLAIN (ANALYZE, BUFFERS) Before & After:
--     1. idx_job_matches_high_score     (Partial covering B-Tree on job_matches)
--     2. idx_notifications_type_created (Composite B-Tree on notifications)
-- =============================================================================

-- =============================================================================
-- PART A: 3 VIEWS
-- =============================================================================

-- VIEW 1 [SECURITY / ACCESS RESTRICTION]: v_safe_recruiter_contacts
-- Purpose: Exposes a recruiter's direct email and phone ONLY when the invitation
-- has status = 'confirmed' AND share_contact = TRUE. Otherwise masks both as NULL.
-- Also omits users.password and internal fields.
CREATE OR REPLACE VIEW v_safe_recruiter_contacts AS
SELECT
    rr.id           AS invitation_id,
    jp.title        AS job_title,
    r.name          AS recruiter_name,
    r.company       AS recruiter_company,
    rr.freelancer_id,
    rr.status       AS invitation_status,
    rr.share_contact,
    CASE
        WHEN rr.status = 'confirmed' AND rr.share_contact = TRUE THEN r.contact_email
        ELSE NULL
    END             AS contact_email,
    CASE
        WHEN rr.status = 'confirmed' AND rr.share_contact = TRUE THEN r.contact_phone
        ELSE NULL
    END             AS contact_phone
FROM recruiter_requests rr
JOIN recruiters r    ON r.id  = rr.recruiter_id
JOIN job_postings jp ON jp.id = rr.job_id;

-- Sample showing both masked (pending / opt-out confirmed) and unmasked rows
(
    SELECT job_title, recruiter_name, invitation_status, share_contact, contact_email, contact_phone
    FROM v_safe_recruiter_contacts
    WHERE invitation_status = 'confirmed' AND share_contact = TRUE
    ORDER BY recruiter_name
    LIMIT 4
)
UNION ALL
(
    SELECT job_title, recruiter_name, invitation_status, share_contact, contact_email, contact_phone
    FROM v_safe_recruiter_contacts
    WHERE invitation_status = 'pending' OR (invitation_status = 'confirmed' AND share_contact = FALSE)
    ORDER BY invitation_status DESC, recruiter_name
    LIMIT 4
);
/* Sample Result (8 rows):
+---------------------------------------+----------------+-------------------+---------------+-------------------------------------+-----------------+
|               job_title               | recruiter_name | invitation_status | share_contact |            contact_email            |  contact_phone  |
+---------------------------------------+----------------+-------------------+---------------+-------------------------------------+-----------------+
| FastAPI Microservice for Risk Scoring | Adeel Mumtaz   | confirmed         | t             | hiring.adeel.mumtaz@dataloom.io     | +92-329-1371051 |
| Real-Time Notification Center UI      | Amina Okafor   | confirmed         | t             | hiring.amina.okafor@beacon.io       |                 |
| Node.js REST API for Marketplace      | Asadullah Baig | confirmed         | t             | hiring.asadullah.baig@saffronpay.io | +92-328-5847544 |
| Node.js REST API for Marketplace      | Asadullah Baig | confirmed         | t             | hiring.asadullah.baig@saffronpay.io | +92-328-5847544 |
| FastAPI Microservice for Risk Scoring | Adeel Mumtaz   | pending           | f             |                                     |                 |
| FastAPI Microservice for Risk Scoring | Adeel Mumtaz   | pending           | f             |                                     |                 |
| FastAPI Microservice for Risk Scoring | Adeel Mumtaz   | pending           | f             |                                     |                 |
| Real-Time Notification Center UI      | Amina Okafor   | pending           | f             |                                     |                 |
+---------------------------------------+----------------+-------------------+---------------+-------------------------------------+-----------------+
*/

-- VIEW 2 [REPORTING]: v_recruiter_hiring_summary
-- Purpose: Executive per-recruiter KPI report aggregating jobs posted, open jobs,
-- active briefs received, invitations sent, confirmed hires, completed projects,
-- and active chat conversations.
CREATE OR REPLACE VIEW v_recruiter_hiring_summary AS
SELECT
    r.id                                                                                AS recruiter_id,
    r.name                                                                              AS recruiter_name,
    r.company,
    COUNT(DISTINCT jp.id)                                                               AS jobs_posted,
    COUNT(DISTINCT jp.id) FILTER (WHERE jp.status = 'open')                             AS open_jobs,
    COUNT(DISTINCT (jb.job_id, jb.freelancer_id)) FILTER (WHERE jb.is_withdrawn = FALSE) AS briefs_received,
    COUNT(DISTINCT rr.id)                                                               AS invitations_sent,
    COUNT(DISTINCT rr.id) FILTER (WHERE rr.status = 'confirmed')                        AS confirmed_hires,
    COUNT(DISTINCT p.id)  FILTER (WHERE p.status = 'completed')                         AS completed_projects,
    COUNT(DISTINCT c.id)  FILTER (WHERE c.message_count > 0)                            AS active_chats
FROM recruiters r
LEFT JOIN job_postings jp       ON jp.recruiter_id = r.id
LEFT JOIN job_briefs jb         ON jb.job_id = jp.id
LEFT JOIN recruiter_requests rr ON rr.recruiter_id = r.id
LEFT JOIN projects p            ON p.recruiter_id = r.id
LEFT JOIN conversations c       ON c.recruiter_id = r.id
GROUP BY r.id, r.name, r.company;

SELECT
    recruiter_name,
    company,
    jobs_posted,
    open_jobs,
    briefs_received,
    invitations_sent,
    confirmed_hires,
    completed_projects,
    active_chats
FROM v_recruiter_hiring_summary
ORDER BY confirmed_hires DESC, jobs_posted DESC, recruiter_name
LIMIT 8;
/* Sample Result (8 rows):
+----------------+-------------------+-------------+-----------+-----------------+------------------+-----------------+--------------------+--------------+
| recruiter_name |      company      | jobs_posted | open_jobs | briefs_received | invitations_sent | confirmed_hires | completed_projects | active_chats |
+----------------+-------------------+-------------+-----------+-----------------+------------------+-----------------+--------------------+--------------+
| Rida Jamil     | PulseMetrics      |           2 |         2 |               5 |                6 |               4 |                  3 |            4 |
| Asadullah Baig | SaffronPay        |           2 |         2 |               6 |                9 |               3 |                  3 |            3 |
| Nadia Farooqi  | FinLedger AI      |           2 |         1 |               7 |               10 |               3 |                  2 |            3 |
| Shazia Perveen | OrbitStack Cloud  |           1 |         1 |               4 |                5 |               3 |                  2 |            3 |
| Sofia Morales  | ZestFood Delivery |           1 |         1 |               3 |                4 |               3 |                  1 |            3 |
| Zoya Kamal     | QuickKart Retail  |           1 |         0 |               3 |                5 |               3 |                  2 |            3 |
| Imran Qadir    | MedSync Health    |           2 |         2 |               5 |                7 |               2 |                  1 |            2 |
| Tariq Mahmood  | CloudOps Labs     |           2 |         1 |               7 |                8 |               2 |                  1 |            2 |
+----------------+-------------------+-------------+-----------+-----------------+------------------+-----------------+--------------------+--------------+
*/

-- VIEW 3 [OPERATIONAL FEED]: v_open_jobs_feed
-- Purpose: Ready-to-serve freelancer job feed combining open job postings with
-- recruiter company details, aggregated must-have skill tags, and active brief count.
CREATE OR REPLACE VIEW v_open_jobs_feed AS
SELECT
    jp.id,
    jp.title,
    r.company,
    r.name                                                                                       AS recruiter_name,
    jp.budget_type,
    jp.budget_min,
    jp.budget_max,
    jp.currency,
    jp.duration_weeks,
    jp.experience_level,
    jp.region_preference,
    jp.created_at,
    STRING_AGG(DISTINCT s.name, ', ' ORDER BY s.name) FILTER (WHERE js.importance = 'must_have') AS must_have_skills,
    COUNT(DISTINCT jb.freelancer_id) FILTER (WHERE jb.is_withdrawn = FALSE)                      AS active_brief_count
FROM job_postings jp
JOIN recruiters r       ON r.id = jp.recruiter_id
LEFT JOIN job_skills js ON js.job_id = jp.id
LEFT JOIN skills s      ON s.id = js.skill_id
LEFT JOIN job_briefs jb ON jb.job_id = jp.id
WHERE jp.status = 'open'
GROUP BY
    jp.id, jp.title, r.company, r.name, jp.budget_type, jp.budget_min, jp.budget_max,
    jp.currency, jp.duration_weeks, jp.experience_level, jp.region_preference, jp.created_at;

SELECT
    title,
    company,
    budget_type,
    budget_max,
    must_have_skills,
    active_brief_count
FROM v_open_jobs_feed
ORDER BY created_at DESC
LIMIT 8;
/* Sample Result (8 rows):
+------------------------------------------+--------------------+-------------+------------+---------------------+--------------------+
|                  title                   |      company       | budget_type | budget_max |  must_have_skills   | active_brief_count |
+------------------------------------------+--------------------+-------------+------------+---------------------+--------------------+
| Brand Refresh & Onboarding Illustrations | SaffronPay         | fixed       |    2600.00 | Figma, UI/UX Design |                  3 |
| Component Handoff & Accessibility Kit    | HarborGrid Systems | fixed       |    2900.00 | Figma, UI/UX Design |                  3 |
| Design QA & Responsive Audit             | PulseMetrics       | hourly      |      34.00 | Figma, HTML/CSS     |                  3 |
| Mobile Marketplace UX & Figma Kit        | KiteLogistics      | fixed       |    4400.00 | Figma, UI/UX Design |                  2 |
| Clickstream Event Warehouse Schema       | MedSync Health     | fixed       |    5600.00 | PostgreSQL, SQL     |                  1 |
| Database Backup & Disaster Recovery      | PaySpark Fintech   | fixed       |    3900.00 | Docker, PostgreSQL  |                  3 |
| Resume & Brief NLP Triage Model          | Cinder AI          | hourly      |      75.00 | Git, Python         |                  3 |
| AWS EKS & Terraform Platform Setup       | Anchor Property    | hourly      |      85.00 | AWS, Docker         |                  2 |
+------------------------------------------+--------------------+-------------+------------+---------------------+--------------------+
*/

-- =============================================================================
-- PART B: 2 PERFORMANCE INDEXES WITH EXPLAIN (ANALYZE, BUFFERS) BEFORE & AFTER
-- =============================================================================

-- Reset both Phase 7 indexes so this script is fully repeatable from scratch
DROP INDEX IF EXISTS idx_job_matches_high_score;
DROP INDEX IF EXISTS idx_notifications_type_created;
ANALYZE job_matches, notifications;

-- INDEX 1 BEFORE [NO idx_job_matches_high_score]: Cross-job top matches (v4, score >= 0.80)
EXPLAIN (ANALYZE, BUFFERS)
SELECT job_id, freelancer_id, score
FROM job_matches
WHERE formula_version = 4
  AND score >= 0.80
ORDER BY score DESC
LIMIT 10;
/* EXPLAIN Output BEFORE Index 1:
Limit  (cost=59.77..59.79 rows=10 width=37) (actual time=0.215..0.217 rows=10.00 loops=1)
  Buffers: shared hit=40
  ->  Sort  (cost=59.77..60.15 rows=154 width=37) (actual time=0.214..0.215 rows=10.00 loops=1)
        Sort Key: score DESC
        Sort Method: top-N heapsort  Memory: 26kB
        Buffers: shared hit=40
        ->  Seq Scan on job_matches  (cost=0.00..56.44 rows=154 width=37) (actual time=0.053..0.171 rows=125.00 loops=1)
              Filter: ((score >= 0.80) AND (formula_version = 4))
              Rows Removed by Filter: 971
              Buffers: shared hit=40
Planning Time: 0.174 ms
Execution Time: 0.261 ms
*/

-- Creating partial covering index idx_job_matches_high_score
CREATE INDEX idx_job_matches_high_score
    ON job_matches (score DESC, job_id, freelancer_id)
    WHERE formula_version = 4 AND score >= 0.80;
ANALYZE job_matches;

-- INDEX 1 AFTER [WITH idx_job_matches_high_score]: Cross-job top matches (v4, score >= 0.80)
EXPLAIN (ANALYZE, BUFFERS)
SELECT job_id, freelancer_id, score
FROM job_matches
WHERE formula_version = 4
  AND score >= 0.80
ORDER BY score DESC
LIMIT 10;
/* EXPLAIN Output AFTER Index 1:
Limit  (cost=0.14..0.80 rows=10 width=37) (actual time=0.049..0.054 rows=10.00 loops=1)
  Buffers: shared hit=1 read=1
  ->  Index Only Scan using idx_job_matches_high_score on job_matches  (cost=0.14..10.31 rows=154 width=37) (actual time=0.048..0.051 rows=10.00 loops=1)
        Heap Fetches: 0
        Index Searches: 1
        Buffers: shared hit=1 read=1
Planning Time: 0.784 ms
Execution Time: 0.073 ms
*/

-- INDEX 2 BEFORE [NO idx_notifications_type_created]: Recent INVITATION_DECLINED alerts
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, user_id, type, created_at
FROM notifications
WHERE type = 'INVITATION_DECLINED'
ORDER BY created_at DESC
LIMIT 10;
/* EXPLAIN Output BEFORE Index 2:
Limit  (cost=30.19..30.22 rows=10 width=56) (actual time=0.178..0.181 rows=10.00 loops=1)
  Buffers: shared hit=22
  ->  Sort  (cost=30.19..30.26 rows=28 width=56) (actual time=0.177..0.178 rows=10.00 loops=1)
        Sort Key: created_at DESC
        Sort Method: top-N heapsort  Memory: 27kB
        Buffers: shared hit=22
        ->  Seq Scan on notifications  (cost=0.00..29.59 rows=28 width=56) (actual time=0.046..0.159 rows=28.00 loops=1)
              Filter: ((type)::text = 'INVITATION_DECLINED'::text)
              Rows Removed by Filter: 579
              Buffers: shared hit=22
Planning Time: 0.254 ms
Execution Time: 0.199 ms
*/

-- Creating composite index idx_notifications_type_created
CREATE INDEX idx_notifications_type_created
    ON notifications (type, created_at DESC);
ANALYZE notifications;

-- INDEX 2 AFTER [WITH idx_notifications_type_created]: Recent INVITATION_DECLINED alerts
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, user_id, type, created_at
FROM notifications
WHERE type = 'INVITATION_DECLINED'
ORDER BY created_at DESC
LIMIT 10;
/* EXPLAIN Output AFTER Index 2:
Limit  (cost=0.28..26.02 rows=10 width=56) (actual time=0.052..0.064 rows=10.00 loops=1)
  Buffers: shared hit=10 read=2
  ->  Index Scan using idx_notifications_type_created on notifications  (cost=0.28..72.36 rows=28 width=56) (actual time=0.051..0.061 rows=10.00 loops=1)
        Index Cond: ((type)::text = 'INVITATION_DECLINED'::text)
        Index Searches: 1
        Buffers: shared hit=10 read=2
Planning Time: 0.473 ms
Execution Time: 0.081 ms
*/
