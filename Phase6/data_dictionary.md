# TalentQueue — Data Dictionary

**Database:** `talentqueue` (schema: `public`)  
**PostgreSQL Version:** 18.3  
**Scope:** 18 base tables, 120 columns, 7 triggers, 2 partial unique indexes, 22 performance indexes  
**Loaded Sample Data:** 3,201 total rows (`job_matches` = 1,096 rows; `notifications` = 607 rows)  
**Source:** Generated directly from live PostgreSQL system catalogs (`pg_catalog`) + `COMMENT ON` metadata in [`01_schema.sql`](01_schema.sql).

---

## Master Table Index

| # | Table | Purpose | Columns | Primary Key | Sample Rows |
|---:|---|---|---:|---|---:|
| 1 | [`users`](#users) | Core login and account table shared by both freelancers and recruiters (EER superclass). | 6 | `id` | 85 |
| 2 | [`freelancers`](#freelancers) | Freelancer profile and matchmaking attributes; disjoint subtype of users where role = 'freelancer'. | 15 | `id` | 50 |
| 3 | [`recruiters`](#recruiters) | Recruiter profile and organization details; disjoint subtype of users where role = 'recruiter'. | 6 | `id` | 35 |
| 4 | [`skills`](#skills) | Master taxonomy of standardized skills used for freelancer profiles, job requirements, and matching. | 3 | `id` | 40 |
| 5 | [`freelancer_skills`](#freelancer_skills) | Associative table linking freelancers to the skills they possess with proficiency and experience. | 4 | `(freelancer_id, skill_id)` | 424 |
| 6 | [`job_postings`](#job_postings) | Job opportunities published by recruiters defining project scope, budget, timeline, and matching criteria. | 14 | `id` | 45 |
| 7 | [`job_skills`](#job_skills) | Associative table listing the skills required by each job posting and their importance. | 3 | `(job_id, skill_id)` | 221 |
| 8 | [`scoring_config`](#scoring_config) | Versioned matchmaking weight configurations allowing formula tuning without app releases. | 4 | `version` | 4 |
| 9 | [`job_matches`](#job_matches) | Materialized Talent Queue storing computed compatibility scores and component breakdowns per job-freelancer pair. | 6 | `(job_id, freelancer_id)` | 1,096 |
| 10 | [`job_briefs`](#job_briefs) | Freelancer-initiated expressions of interest (short pitches) submitted to open job postings. | 7 | `(job_id, freelancer_id)` | 141 |
| 11 | [`recruiter_requests`](#recruiter_requests) | Recruiter-sent invitations governing the three-way handshake state machine and audit trail. | 13 | `id` | 160 |
| 12 | [`projects`](#projects) | Active, completed, or cancelled engagements created strictly from confirmed invitations (1:0..1). | 8 | `id` | 42 |
| 13 | [`conversations`](#conversations) | Chat metadata mirroring Cloud Firestore conversations/{id} documents where messages are stored. | 6 | `id` | 42 |
| 14 | [`notifications`](#notifications) | In-app notification history backing the notification centre alongside FCM data messages. | 6 | `id` | 607 |
| 15 | [`device_tokens`](#device_tokens) | Normalized FCM push notification token registry (minimal PK = fcm_token for BCNF and shared-device re-login). | 3 | `fcm_token` | 95 |
| 16 | [`reviews`](#reviews) | Post-project ratings and written feedback exchanged strictly between the two participants of a completed project. | 6 | `(project_id, reviewer_id)` | 50 |
| 17 | [`reports`](#reports) | Moderation and abuse reports filed against users, job postings, or Cloud Firestore chat messages. | 7 | `id` | 32 |
| 18 | [`blocks`](#blocks) | Directed pairs of users where one user has blocked another from matching, inviting, or messaging. | 3 | `(blocker_id, blocked_id)` | 32 |
| | **Total** | | **120** | | **3,201** |

### Legend
- **PK** — Primary Key; **PK (composite)** — part of a multi-column primary key.
- **FK** — Foreign Key referencing the target parent column(s), with explicit `ON UPDATE` and `ON DELETE` rules.
- **FK (composite guard)** — Multi-column foreign key ensuring controlled denormalized columns cannot diverge from their parent row.
- **UNIQUE** / **UNIQUE comp** — Uniqueness constraint (single-column or multi-column supporting key).
- **NOT NULL** / **NULL** — Column nullability.
- **DEFAULT** — Automatic default value assigned when omitted on insert.
- **CHECK** — Declarative domain validation rule enforced by PostgreSQL.

---

## Table & Column Definitions

### `users`
**Purpose:** Core login and account table shared by both freelancers and recruiters (EER superclass).  
**Sample Rows:** 85

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `users` | `id` | `uuid` | Unique surrogate identifier for the user account. | PK; NOT NULL; `DEFAULT gen_random_uuid()` |
| `users` | `email` | `character varying(255)` | Login email address; must be unique across all platform accounts. | UNIQUE; NOT NULL |
| `users` | `password` | `character varying(100)` | Plaintext demo password (minimum 8 characters); simplified for local lab demo use only. | NOT NULL; CHECK (char_length((password)) >= 8) |
| `users` | `role` | `character varying(20)` | Account role governing UI interface and subtype table membership (freelancer or recruiter). | NOT NULL; CHECK ((role) = ANY ((ARRAY['freelancer', 'recruiter'])[])) |
| `users` | `is_suspended` | `boolean` | Admin moderation flag that soft-suspends the account and excludes it from matching without deleting history. | NOT NULL; `DEFAULT false` |
| `users` | `created_at` | `timestamp with time zone` | Timestamp when the user account was created. | NOT NULL; `DEFAULT now()` |

### `freelancers`
**Purpose:** Freelancer profile and matchmaking attributes; disjoint subtype of users where role = 'freelancer'.  
**Sample Rows:** 50

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `freelancers` | `id` | `uuid` | Primary key borrowed from users.id (1:1 subtype relationship). | PK; FK → `users(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL |
| `freelancers` | `name` | `character varying(120)` | Freelancer full display name shown in the Talent Queue and profiles. | NOT NULL |
| `freelancers` | `headline` | `character varying(160)` | Short professional tagline summarizing the freelancer's specialty. | NULL |
| `freelancers` | `experience_years` | `smallint` | Total years of professional experience (0 to 70). | NOT NULL; `DEFAULT 0`; CHECK ((experience_years >= 0) AND (experience_years <= 70)) |
| `freelancers` | `experience_level` | `character varying(20)` | Self-classified seniority tier used for experience-fit scoring (junior, mid, or senior). | NOT NULL; CHECK ((experience_level) = ANY ((ARRAY['junior', 'mid', 'senior'])[])) |
| `freelancers` | `hourly_rate` | `numeric(10,2)` | Standard hourly billing rate in USD used for hourly-job budget and rate scoring. | NULL; CHECK ((hourly_rate IS NULL) OR (hourly_rate >= (0))) |
| `freelancers` | `avg_project_price` | `numeric(12,2)` | Typical fixed-price project fee in USD used for fixed-job budget scoring. | NULL; CHECK ((avg_project_price IS NULL) OR (avg_project_price >= (0))) |
| `freelancers` | `availability_status` | `character varying(20)` | Current hiring availability (available, partially_available, or unavailable; unavailable is excluded from queues). | NOT NULL; `DEFAULT 'available'`; CHECK ((availability_status) = ANY ((ARRAY['available', 'partially_available', 'unavailable'])[])) |
| `freelancers` | `weekly_hours` | `smallint` | Hours per week the freelancer can commit to new projects (0 to 168). | NULL; CHECK ((weekly_hours IS NULL) OR ((weekly_hours >= 0) AND (weekly_hours <= 168))) |
| `freelancers` | `available_from` | `date` | Earliest date the freelancer is available to start a new engagement. | NULL |
| `freelancers` | `country_region` | `character varying(80)` | Country or region of residence used for region-fit matching. | NOT NULL |
| `freelancers` | `time_zone` | `character varying(64)` | IANA time zone identifier (e.g., Asia/Karachi, Europe/London) for collaboration overlap. | NOT NULL |
| `freelancers` | `rating` | `numeric(3,2)` | Cached average rating (0.00–5.00) computed automatically by trigger from received reviews. | NOT NULL; `DEFAULT 0.00`; CHECK ((rating >= 0.00) AND (rating <= 5.00)) |
| `freelancers` | `completed_projects` | `integer` | Cached count of completed projects maintained automatically by trigger from projects. | NOT NULL; `DEFAULT 0`; CHECK (completed_projects >= 0) |
| `freelancers` | `profile_completeness` | `smallint` | Cached profile completeness percentage (0–100); profiles below 60 are excluded from matching. | NOT NULL; `DEFAULT 0`; CHECK ((profile_completeness >= 0) AND (profile_completeness <= 100)) |

### `recruiters`
**Purpose:** Recruiter profile and organization details; disjoint subtype of users where role = 'recruiter'.  
**Sample Rows:** 35

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `recruiters` | `id` | `uuid` | Primary key borrowed from users.id (1:1 subtype relationship). | PK; FK → `users(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL |
| `recruiters` | `name` | `character varying(120)` | Recruiter full display name shown on invitations and job postings. | NOT NULL |
| `recruiters` | `company` | `character varying(150)` | Name of the recruiter's company or startup. | NOT NULL |
| `recruiters` | `job_title` | `character varying(120)` | Recruiter's role within the organization (e.g., Founder, Engineering Manager). | NULL |
| `recruiters` | `contact_email` | `character varying(255)` | Direct contact email shown to a freelancer when share_contact is enabled on a confirmed invitation. | NULL |
| `recruiters` | `contact_phone` | `character varying(30)` | Direct contact phone number shown to a freelancer when share_contact is enabled on a confirmed invitation. | NULL |

### `skills`
**Purpose:** Master taxonomy of standardized skills used for freelancer profiles, job requirements, and matching.  
**Sample Rows:** 40

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `skills` | `id` | `integer` | Auto-incrementing integer identifier for the skill. | PK; NOT NULL; `DEFAULT nextval(skills_id_seq)` |
| `skills` | `name` | `character varying(80)` | Unique standardized skill name (e.g., Kotlin, PostgreSQL, Figma). | UNIQUE; NOT NULL |
| `skills` | `category` | `character varying(60)` | Broad discipline grouping (e.g., Mobile, Backend, Frontend, Database, Cloud/DevOps, Design, Data/AI, QA). | NOT NULL |

### `freelancer_skills`
**Purpose:** Associative table linking freelancers to the skills they possess with proficiency and experience.  
**Sample Rows:** 424

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `freelancer_skills` | `freelancer_id` | `uuid` | Freelancer possessing the skill. | PK (composite); FK → `freelancers(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL |
| `freelancer_skills` | `skill_id` | `integer` | Standardized skill from the master skills table. | PK (composite); FK → `skills(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; NOT NULL |
| `freelancer_skills` | `proficiency` | `smallint` | Self-rated skill proficiency level on a 1 (beginner) to 5 (expert) scale. | NOT NULL; CHECK ((proficiency >= 1) AND (proficiency <= 5)) |
| `freelancer_skills` | `years` | `numeric(4,1)` | Years of hands-on experience using this specific skill (non-negative). | NOT NULL; CHECK (years >= (0)) |

### `job_postings`
**Purpose:** Job opportunities published by recruiters defining project scope, budget, timeline, and matching criteria.  
**Sample Rows:** 45

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `job_postings` | `id` | `uuid` | Unique identifier for the job posting. | PK; UNIQUE comp `uq_job_postings_id_recruiter` ((id, recruiter_id)); NOT NULL; `DEFAULT gen_random_uuid()` |
| `job_postings` | `recruiter_id` | `uuid` | Recruiter who created and owns the job posting. | FK → `recruiters(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; UNIQUE comp `uq_job_postings_id_recruiter` ((id, recruiter_id)); NOT NULL |
| `job_postings` | `title` | `character varying(160)` | Concise job headline. | NOT NULL |
| `job_postings` | `description` | `text` | Detailed project scope and deliverables description. | NOT NULL |
| `job_postings` | `duration_weeks` | `smallint` | Expected project duration in weeks (1 to 104). | NULL; CHECK ((duration_weeks IS NULL) OR ((duration_weeks >= 1) AND (duration_weeks <= 104))) |
| `job_postings` | `budget_type` | `character varying(20)` | Pricing model for the job (fixed or hourly). | NOT NULL; CHECK ((budget_type) = ANY ((ARRAY['fixed', 'hourly'])[])) |
| `job_postings` | `budget_min` | `numeric(12,2)` | Minimum budget amount in the specified currency (non-negative). | NOT NULL; CHECK ((budget_min >= (0)) AND (budget_max >= budget_min)) |
| `job_postings` | `budget_max` | `numeric(12,2)` | Maximum budget amount; must be greater than or equal to budget_min. | NOT NULL; CHECK ((budget_min >= (0)) AND (budget_max >= budget_min)) |
| `job_postings` | `currency` | `character(3)` | ISO 4217 three-letter uppercase currency code (e.g., USD). | NOT NULL; `DEFAULT 'USD'::bpchar` |
| `job_postings` | `experience_level` | `character varying(20)` | Optional preferred freelancer seniority level (junior, mid, or senior). | NULL; CHECK ((experience_level IS NULL) OR ((experience_level) = ANY ((ARRAY['junior', 'mid', 'senior'])[]))) |
| `job_postings` | `region_preference` | `character varying(80)` | Optional preferred country/region or remote scope (e.g., Anywhere, Pakistan). | NULL |
| `job_postings` | `start_date` | `date` | Optional target project kickoff date. | NULL |
| `job_postings` | `status` | `character varying(20)` | Lifecycle state of the job posting (open, paused, closed, or filled). | NOT NULL; `DEFAULT 'open'`; CHECK ((status) = ANY ((ARRAY['open', 'paused', 'closed', 'filled'])[])) |
| `job_postings` | `created_at` | `timestamp with time zone` | Timestamp when the job posting was published. | NOT NULL; `DEFAULT now()` |

### `job_skills`
**Purpose:** Associative table listing the skills required by each job posting and their importance.  
**Sample Rows:** 221

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `job_skills` | `job_id` | `uuid` | Job posting requiring the skill. | PK (composite); FK → `job_postings(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL |
| `job_skills` | `skill_id` | `integer` | Required skill from the master skills table. | PK (composite); FK → `skills(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; NOT NULL |
| `job_skills` | `importance` | `character varying(20)` | Priority level for matching (must_have weighs double and hard-filters candidates; nice_to_have boosts rank). | NOT NULL; CHECK ((importance) = ANY ((ARRAY['must_have', 'nice_to_have'])[])) |

### `scoring_config`
**Purpose:** Versioned matchmaking weight configurations allowing formula tuning without app releases.  
**Sample Rows:** 4

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `scoring_config` | `version` | `integer` | Strictly positive integer version number identifying a scoring formula configuration. | PK; NOT NULL; CHECK (version > 0) |
| `scoring_config` | `weights` | `jsonb` | JSON object mapping each scoring component (skills_match, experience_fit, etc.) to its numeric weight. | NOT NULL |
| `scoring_config` | `is_active` | `boolean` | Indicates the single currently active configuration (enforced by partial unique index). | NOT NULL; `DEFAULT false` |
| `scoring_config` | `created_at` | `timestamp with time zone` | Timestamp when this scoring configuration version was registered. | NOT NULL; `DEFAULT now()` |

### `job_matches`
**Purpose:** Materialized Talent Queue storing computed compatibility scores and component breakdowns per job-freelancer pair.  
**Sample Rows:** 1,096

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `job_matches` | `job_id` | `uuid` | Job posting for which the match score was computed. | PK (composite); FK → `job_postings(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL |
| `job_matches` | `freelancer_id` | `uuid` | Eligible freelancer ranked in the job's Talent Queue. | PK (composite); FK → `freelancers(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL |
| `job_matches` | `formula_version` | `integer` | Immutable reference to the scoring_config version used to compute this score. | FK → `scoring_config(version)` [ON UPDATE RESTRICT ON DELETE RESTRICT]; NOT NULL |
| `job_matches` | `score` | `numeric(5,4)` | Weighted overall compatibility score normalized to [0.0000, 1.0000]. | NOT NULL; CHECK ((score >= 0.0000) AND (score <= 1.0000)) |
| `job_matches` | `component_scores` | `jsonb` | JSON object storing individual normalized sub-scores for explainability ("Why this match"). | NOT NULL |
| `job_matches` | `computed_at` | `timestamp with time zone` | Timestamp when this match row was last calculated. | NOT NULL; `DEFAULT now()` |

### `job_briefs`
**Purpose:** Freelancer-initiated expressions of interest (short pitches) submitted to open job postings.  
**Sample Rows:** 141

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `job_briefs` | `job_id` | `uuid` | Target job posting the freelancer is pitching for. | PK (composite); FK → `job_postings(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL |
| `job_briefs` | `freelancer_id` | `uuid` | Freelancer submitting the brief (at most one brief per job). | PK (composite); FK → `freelancers(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL |
| `job_briefs` | `brief_text` | `text` | Short pitch message to the recruiter (strictly 50 to 500 characters). | NOT NULL; CHECK ((char_length(brief_text) >= 50) AND (char_length(brief_text) <= 500)) |
| `job_briefs` | `proposed_rate` | `numeric(12,2)` | Optional proposed fixed price or hourly rate offered by the freelancer. | NULL; CHECK ((proposed_rate IS NULL) OR (proposed_rate >= (0))) |
| `job_briefs` | `proposed_start_date` | `date` | Optional date the freelancer proposes to begin work. | NULL |
| `job_briefs` | `is_withdrawn` | `boolean` | Flag indicating the freelancer withdrew their brief before receiving an invitation. | NOT NULL; `DEFAULT false` |
| `job_briefs` | `created_at` | `timestamp with time zone` | Timestamp when the brief was submitted. | NOT NULL; `DEFAULT now()` |

### `recruiter_requests`
**Purpose:** Recruiter-sent invitations governing the three-way handshake state machine and audit trail.  
**Sample Rows:** 160

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `recruiter_requests` | `id` | `uuid` | Unique surrogate identifier for the invitation record. | PK; UNIQUE comp `uq_recruiter_requests_quad` ((id, job_id, recruiter_id, freelancer_id)); UNIQUE comp `uq_recruiter_requests_triple` ((id, recruiter_id, freelancer_id)); NOT NULL; `DEFAULT gen_random_uuid()` |
| `recruiter_requests` | `job_id` | `uuid` | Job posting associated with this invitation. | FK → `job_postings(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; FK (composite guard) → `job_postings(id, recruiter_id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; UNIQUE comp `uq_recruiter_requests_quad` ((id, job_id, recruiter_id, freelancer_id)); NOT NULL |
| `recruiter_requests` | `recruiter_id` | `uuid` | Denormalized FK matching job_postings.recruiter_id, guarded by composite FK fk_recruiter_requests_job_recruiter. | FK (composite guard) → `job_postings(id, recruiter_id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; FK → `recruiters(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; UNIQUE comp `uq_recruiter_requests_quad` ((id, job_id, recruiter_id, freelancer_id)); UNIQUE comp `uq_recruiter_requests_triple` ((id, recruiter_id, freelancer_id)); NOT NULL |
| `recruiter_requests` | `freelancer_id` | `uuid` | Freelancer receiving the invitation. | FK → `freelancers(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; UNIQUE comp `uq_recruiter_requests_quad` ((id, job_id, recruiter_id, freelancer_id)); UNIQUE comp `uq_recruiter_requests_triple` ((id, recruiter_id, freelancer_id)); NOT NULL |
| `recruiter_requests` | `status` | `character varying(20)` | Handshake state (pending, accepted, confirmed, declined, cancelled, or expired). | NOT NULL; `DEFAULT 'pending'`; CHECK ((status) = ANY ((ARRAY['pending', 'accepted', 'confirmed', 'declined', 'cancelled', 'expired'])[])) |
| `recruiter_requests` | `source` | `character varying(20)` | Origin of the invitation (queue = Talent Queue, brief = interested freelancers list). | NOT NULL; CHECK ((source) = ANY ((ARRAY['queue', 'brief'])[])) |
| `recruiter_requests` | `match_score` | `numeric(5,4)` | Snapshot of the freelancer's match score at the time the invitation was sent. | NULL; CHECK ((match_score IS NULL) OR ((match_score >= 0.0000) AND (match_score <= 1.0000))) |
| `recruiter_requests` | `decline_reason` | `text` | Optional feedback explaining why the freelancer declined (used for matching analytics). | NULL |
| `recruiter_requests` | `share_contact` | `boolean` | Whether the recruiter opted to share direct contact details upon final confirmation. | NOT NULL; `DEFAULT false` |
| `recruiter_requests` | `idempotency_key` | `character varying(128)` | Client-generated unique key preventing duplicate invitations during network retries (BR-7). | UNIQUE; NOT NULL |
| `recruiter_requests` | `created_at` | `timestamp with time zone` | Timestamp when the recruiter sent the invitation. | NOT NULL; `DEFAULT now()`; CHECK (expires_at > created_at); CHECK ((responded_at IS NULL) OR (responded_at >= created_at)) |
| `recruiter_requests` | `responded_at` | `timestamp with time zone` | Timestamp when the freelancer accepted or declined (must be >= created_at). | NULL; CHECK ((responded_at IS NULL) OR (responded_at >= created_at)) |
| `recruiter_requests` | `expires_at` | `timestamp with time zone` | Deadline for response or approval (72 hours after creation; must be > created_at). | NOT NULL; CHECK (expires_at > created_at) |

### `projects`
**Purpose:** Active, completed, or cancelled engagements created strictly from confirmed invitations (1:0..1).  
**Sample Rows:** 42

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `projects` | `id` | `uuid` | Unique identifier for the project engagement. | PK; NOT NULL; `DEFAULT gen_random_uuid()` |
| `projects` | `invitation_id` | `uuid` | Unique reference to the confirmed recruiter_requests row that spawned this project (BR-8). | FK → `recruiter_requests(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; FK (composite guard) → `recruiter_requests(id, job_id, recruiter_id, freelancer_id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; UNIQUE; NOT NULL |
| `projects` | `job_id` | `uuid` | Denormalized job ID guaranteed to match the parent invitation via composite FK guard. | FK (composite guard) → `recruiter_requests(id, job_id, recruiter_id, freelancer_id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; FK → `job_postings(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; NOT NULL |
| `projects` | `recruiter_id` | `uuid` | Denormalized recruiter ID guaranteed to match the parent invitation via composite FK guard. | FK (composite guard) → `recruiter_requests(id, job_id, recruiter_id, freelancer_id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; FK → `recruiters(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; NOT NULL |
| `projects` | `freelancer_id` | `uuid` | Denormalized freelancer ID guaranteed to match the parent invitation via composite FK guard. | FK → `freelancers(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; FK (composite guard) → `recruiter_requests(id, job_id, recruiter_id, freelancer_id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; NOT NULL |
| `projects` | `status` | `character varying(20)` | Current engagement status (active, completed, or cancelled). | NOT NULL; `DEFAULT 'active'`; CHECK ((status) = ANY ((ARRAY['active', 'completed', 'cancelled'])[])) |
| `projects` | `start_date` | `date` | Date the project started (defaults to creation date). | NOT NULL; `DEFAULT CURRENT_DATE`; CHECK ((end_date IS NULL) OR (end_date >= start_date)) |
| `projects` | `end_date` | `date` | Optional completion or cancellation date (must be >= start_date). | NULL; CHECK ((end_date IS NULL) OR (end_date >= start_date)) |

### `conversations`
**Purpose:** Chat metadata mirroring Cloud Firestore conversations/{id} documents where messages are stored.  
**Sample Rows:** 42

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `conversations` | `id` | `uuid` | Primary key UUID shared directly as the Cloud Firestore conversation document ID. | PK; NOT NULL; `DEFAULT gen_random_uuid()` |
| `conversations` | `invitation_id` | `uuid` | Unique reference to the confirmed recruiter_requests row that unlocked chat (BR-8). | FK → `recruiter_requests(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; FK (composite guard) → `recruiter_requests(id, recruiter_id, freelancer_id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; UNIQUE; NOT NULL |
| `conversations` | `recruiter_id` | `uuid` | Denormalized recruiter participant ID guarded by composite FK. | FK (composite guard) → `recruiter_requests(id, recruiter_id, freelancer_id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; FK → `recruiters(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; NOT NULL |
| `conversations` | `freelancer_id` | `uuid` | Denormalized freelancer participant ID guarded by composite FK. | FK → `freelancers(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; FK (composite guard) → `recruiter_requests(id, recruiter_id, freelancer_id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; NOT NULL |
| `conversations` | `message_count` | `integer` | Cached count of messages stored in the Firestore messages subcollection. | NOT NULL; `DEFAULT 0`; CHECK (message_count >= 0) |
| `conversations` | `last_message_at` | `timestamp with time zone` | Cached timestamp of the most recent message in Firestore for sorting the chat list. | NULL |

### `notifications`
**Purpose:** In-app notification history backing the notification centre alongside FCM data messages.  
**Sample Rows:** 607

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `notifications` | `id` | `uuid` | Unique identifier for the notification entry. | PK; NOT NULL; `DEFAULT gen_random_uuid()` |
| `notifications` | `user_id` | `uuid` | Recipient user account. | FK → `users(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL |
| `notifications` | `type` | `character varying(50)` | Notification event code (one of the 8 PRD §7.4 event types). | NOT NULL; CHECK ((type) = ANY ((ARRAY['INVITATION_RECEIVED', 'INVITATION_ACCEPTED', 'INVITATION_DECLINED', 'INVITATION_CONFIRMED', 'INVITATION_EXPIRED', 'BRIEF_RECEIVED', 'NEW_MESSAGE', 'JOB_CLOSED'])[])) |
| `notifications` | `payload` | `jsonb` | JSON object carrying event metadata (entityId, jobId, title, body, etc.) for deep linking. | NOT NULL |
| `notifications` | `is_read` | `boolean` | Whether the user has viewed/dismissed this notification. | NOT NULL; `DEFAULT false` |
| `notifications` | `created_at` | `timestamp with time zone` | Timestamp when the notification event was recorded. | NOT NULL; `DEFAULT now()` |

### `device_tokens`
**Purpose:** Normalized FCM push notification token registry (minimal PK = fcm_token for BCNF and shared-device re-login).  
**Sample Rows:** 95

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `device_tokens` | `fcm_token` | `text` | Unique Firebase Cloud Messaging registration token identifying one app installation. | PK; NOT NULL |
| `device_tokens` | `user_id` | `uuid` | User account currently signed in on the device holding this token. | FK → `users(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL |
| `device_tokens` | `updated_at` | `timestamp with time zone` | Timestamp when this token was registered or reassigned. | NOT NULL; `DEFAULT now()` |

### `reviews`
**Purpose:** Post-project ratings and written feedback exchanged strictly between the two participants of a completed project.  
**Sample Rows:** 50

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `reviews` | `project_id` | `uuid` | Completed project being reviewed. | PK (composite); FK → `projects(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; UNIQUE comp `uq_reviews_project_reviewee` ((project_id, reviewee_id)); NOT NULL |
| `reviews` | `reviewer_id` | `uuid` | User submitting the review (recruiter or freelancer of the project). | PK (composite); FK → `users(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; NOT NULL; CHECK (reviewer_id <> reviewee_id) |
| `reviews` | `reviewee_id` | `uuid` | Other participant of the project receiving the review (cannot equal reviewer_id). | FK → `users(id)` [ON UPDATE CASCADE ON DELETE RESTRICT]; UNIQUE comp `uq_reviews_project_reviewee` ((project_id, reviewee_id)); NOT NULL; CHECK (reviewer_id <> reviewee_id) |
| `reviews` | `rating` | `smallint` | Numeric star rating from 1 (lowest) to 5 (highest). | NOT NULL; CHECK ((rating >= 1) AND (rating <= 5)) |
| `reviews` | `comment` | `text` | Optional written review feedback. | NULL |
| `reviews` | `created_at` | `timestamp with time zone` | Timestamp when the review was submitted. | NOT NULL; `DEFAULT now()` |

### `reports`
**Purpose:** Moderation and abuse reports filed against users, job postings, or Cloud Firestore chat messages.  
**Sample Rows:** 32

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `reports` | `id` | `uuid` | Unique identifier for the moderation report. | PK; NOT NULL; `DEFAULT gen_random_uuid()` |
| `reports` | `reporter_id` | `uuid` | User who filed the report; nullable and SET NULL on delete to preserve audit trails. | FK → `users(id)` [ON UPDATE CASCADE ON DELETE SET NULL]; NULL |
| `reports` | `target_type` | `character varying(20)` | Kind of reported resource (user, job_posting, or message). | NOT NULL; CHECK ((target_type) = ANY ((ARRAY['user', 'job_posting', 'message'])[])) |
| `reports` | `target_id` | `character varying(128)` | Identifier of the reported resource (UUID string or Firestore message document ID). | NOT NULL |
| `reports` | `reason` | `text` | Explanation provided by the reporter describing the violation. | NOT NULL |
| `reports` | `status` | `character varying(20)` | Admin triage status (open, under_review, resolved, or dismissed). | NOT NULL; `DEFAULT 'open'`; CHECK ((status) = ANY ((ARRAY['open', 'under_review', 'resolved', 'dismissed'])[])) |
| `reports` | `created_at` | `timestamp with time zone` | Timestamp when the report was submitted. | NOT NULL; `DEFAULT now()` |

### `blocks`
**Purpose:** Directed pairs of users where one user has blocked another from matching, inviting, or messaging.  
**Sample Rows:** 32

| Table | Column | Type | Meaning | Constraints |
|---|---|---|---|---|
| `blocks` | `blocker_id` | `uuid` | User who initiated the block. | PK (composite); FK → `users(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL; CHECK (blocker_id <> blocked_id) |
| `blocks` | `blocked_id` | `uuid` | User being blocked (cannot equal blocker_id). | PK (composite); FK → `users(id)` [ON UPDATE CASCADE ON DELETE CASCADE]; NOT NULL; CHECK (blocker_id <> blocked_id) |
| `blocks` | `created_at` | `timestamp with time zone` | Timestamp when the block was created. | NOT NULL; `DEFAULT now()` |

---

## Additional Database Objects

### Partial Unique Indexes

| Table | Index Name | Definition |
|---|---|---|
| `recruiter_requests` | `uq_live_or_declined_invitation` | `CREATE UNIQUE INDEX uq_live_or_declined_invitation ON public.recruiter_requests USING btree (job_id, freelancer_id) WHERE ((status)::text = ANY ((ARRAY['pending'::character varying, 'accepted'::character varying, 'confirmed'::character varying, 'declined'::character varying])::text[]))` |
| `scoring_config` | `uq_active_scoring_config` | `CREATE UNIQUE INDEX uq_active_scoring_config ON public.scoring_config USING btree (is_active) WHERE (is_active = true)` |

### Triggers

| Table | Trigger Name | Timing / Event / Function |
|---|---|---|
| `conversations` | `trg_conversations_require_confirmed_invite` | BEFORE INSERT → `fn_require_confirmed_invitation()` |
| `freelancers` | `trg_freelancers_check_role` | BEFORE INSERT OR UPDATE OF id → `fn_enforce_subtype_role('freelancer')` |
| `projects` | `trg_projects_require_confirmed_invite` | BEFORE INSERT → `fn_require_confirmed_invitation()` |
| `projects` | `trg_projects_sync_completed_projects` | AFTER INSERT OR DELETE OR UPDATE OF status → `fn_sync_freelancer_completed_projects()` |
| `recruiters` | `trg_recruiters_check_role` | BEFORE INSERT OR UPDATE OF id → `fn_enforce_subtype_role('recruiter')` |
| `reviews` | `trg_reviews_sync_freelancer_rating` | AFTER INSERT OR DELETE OR UPDATE → `fn_sync_freelancer_rating()` |
| `reviews` | `trg_reviews_validate_participants` | BEFORE INSERT OR UPDATE → `fn_validate_review_participants()` |

### Performance Indexes (Non-Unique)

| Table | Index Name | Definition |
|---|---|---|
| `blocks` | `idx_blocks_blocked_id` | `CREATE INDEX idx_blocks_blocked_id ON public.blocks USING btree (blocked_id)` |
| `conversations` | `idx_conversations_freelancer` | `CREATE INDEX idx_conversations_freelancer ON public.conversations USING btree (freelancer_id, last_message_at DESC NULLS LAST)` |
| `conversations` | `idx_conversations_recruiter` | `CREATE INDEX idx_conversations_recruiter ON public.conversations USING btree (recruiter_id, last_message_at DESC NULLS LAST)` |
| `device_tokens` | `idx_device_tokens_user_id` | `CREATE INDEX idx_device_tokens_user_id ON public.device_tokens USING btree (user_id)` |
| `freelancer_skills` | `idx_freelancer_skills_skill_id` | `CREATE INDEX idx_freelancer_skills_skill_id ON public.freelancer_skills USING btree (skill_id, freelancer_id)` |
| `freelancers` | `idx_freelancers_match_eligible` | `CREATE INDEX idx_freelancers_match_eligible ON public.freelancers USING btree (availability_status, profile_completeness, rating DESC) WHERE (((availability_status)::text <> 'unavailable'::text) AND (profile_completeness >= 60))` |
| `job_briefs` | `idx_job_briefs_freelancer` | `CREATE INDEX idx_job_briefs_freelancer ON public.job_briefs USING btree (freelancer_id, created_at DESC)` |
| `job_briefs` | `idx_job_briefs_job_active` | `CREATE INDEX idx_job_briefs_job_active ON public.job_briefs USING btree (job_id, created_at DESC) WHERE (is_withdrawn = false)` |
| `job_matches` | `idx_job_matches_freelancer` | `CREATE INDEX idx_job_matches_freelancer ON public.job_matches USING btree (freelancer_id)` |
| `job_matches` | `idx_job_matches_queue_rank` | `CREATE INDEX idx_job_matches_queue_rank ON public.job_matches USING btree (job_id, score DESC, freelancer_id)` |
| `job_postings` | `idx_job_postings_open_feed` | `CREATE INDEX idx_job_postings_open_feed ON public.job_postings USING btree (created_at DESC) WHERE ((status)::text = 'open'::text)` |
| `job_postings` | `idx_job_postings_recruiter_id` | `CREATE INDEX idx_job_postings_recruiter_id ON public.job_postings USING btree (recruiter_id, created_at DESC)` |
| `job_skills` | `idx_job_skills_skill_id` | `CREATE INDEX idx_job_skills_skill_id ON public.job_skills USING btree (skill_id, job_id)` |
| `notifications` | `idx_notifications_user_inbox` | `CREATE INDEX idx_notifications_user_inbox ON public.notifications USING btree (user_id, is_read, created_at DESC)` |
| `projects` | `idx_projects_freelancer_status` | `CREATE INDEX idx_projects_freelancer_status ON public.projects USING btree (freelancer_id, status)` |
| `projects` | `idx_projects_recruiter_status` | `CREATE INDEX idx_projects_recruiter_status ON public.projects USING btree (recruiter_id, status)` |
| `recruiter_requests` | `idx_requests_expiry_scan` | `CREATE INDEX idx_requests_expiry_scan ON public.recruiter_requests USING btree (expires_at) WHERE ((status)::text = ANY ((ARRAY['pending'::character varying, 'accepted'::character varying])::text[]))` |
| `recruiter_requests` | `idx_requests_freelancer_status` | `CREATE INDEX idx_requests_freelancer_status ON public.recruiter_requests USING btree (freelancer_id, status, created_at DESC)` |
| `recruiter_requests` | `idx_requests_job_pending` | `CREATE INDEX idx_requests_job_pending ON public.recruiter_requests USING btree (job_id) WHERE ((status)::text = 'pending'::text)` |
| `recruiter_requests` | `idx_requests_recruiter_status` | `CREATE INDEX idx_requests_recruiter_status ON public.recruiter_requests USING btree (recruiter_id, status, created_at DESC)` |
| `reports` | `idx_reports_status_created` | `CREATE INDEX idx_reports_status_created ON public.reports USING btree (status, created_at DESC)` |
| `reviews` | `idx_reviews_reviewee_id` | `CREATE INDEX idx_reviews_reviewee_id ON public.reviews USING btree (reviewee_id)` |
