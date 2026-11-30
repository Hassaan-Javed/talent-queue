# Data Model Specification

## 1. Entities and Attributes

### `users`
**Description:** Core authentication and account table shared by both freelancers and recruiters.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `id` | `UUID` | PK | NO | YES |
| `email` | `VARCHAR(255)` | — | NO | YES |
| `password_hash` | `TEXT` | — | NO | NO |
| `role` | `VARCHAR(20)` | — | NO | NO |
| `is_suspended` | `BOOLEAN` | — | NO | NO |
| `created_at` | `TIMESTAMPTZ` | — | NO | NO |

---

### `freelancers`
**Description:** Profile and matching attributes for users with the freelancer role (subtype of `users`).

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `id` | `UUID` | PK, FK (`users.id`) | NO | YES |
| `name` | `VARCHAR(120)` | — | NO | NO |
| `headline` | `VARCHAR(160)` | — | YES | NO |
| `experience_years` | `SMALLINT` | — | NO | NO |
| `experience_level` | `VARCHAR(20)` | — | NO | NO |
| `hourly_rate` | `NUMERIC(10,2)` | — | YES | NO |
| `avg_project_price` | `NUMERIC(12,2)` | — | YES | NO |
| `availability_status` | `VARCHAR(20)` | — | NO | NO |
| `weekly_hours` | `SMALLINT` | — | YES | NO |
| `available_from` | `DATE` | — | YES | NO |
| `country_region` | `VARCHAR(80)` | — | NO | NO |
| `time_zone` | `VARCHAR(64)` | — | NO | NO |
| `rating` | `NUMERIC(3,2)` | — | NO | NO |
| `completed_projects` | `INTEGER` | — | NO | NO |
| `profile_completeness` | `SMALLINT` | — | NO | NO |

---

### `recruiters`
**Description:** Profile and organization details for users with the recruiter role (subtype of `users`). Contact details are only exposed to freelancers after a confirmed handshake.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `id` | `UUID` | PK, FK (`users.id`) | NO | YES |
| `name` | `VARCHAR(120)` | — | NO | NO |
| `company` | `VARCHAR(150)` | — | NO | NO |
| `job_title` | `VARCHAR(120)` | — | YES | NO |
| `contact_email` | `VARCHAR(255)` | — | YES | NO |
| `contact_phone` | `VARCHAR(30)` | — | YES | NO |

---

### `skills`
**Description:** Master taxonomy of standardized skills used for matching freelancers to job postings.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `id` | `SERIAL` | PK | NO | YES |
| `name` | `VARCHAR(80)` | — | NO | YES |
| `category` | `VARCHAR(60)` | — | NO | NO |

---

### `freelancer_skills`
**Description:** Associative entity linking freelancers to their skills along with proficiency level and years of experience.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `freelancer_id` | `UUID` | PK (comp), FK (`freelancers.id`) | NO | NO (comp) |
| `skill_id` | `INTEGER` | PK (comp), FK (`skills.id`) | NO | NO (comp) |
| `proficiency` | `SMALLINT` | — | NO | NO |
| `years` | `NUMERIC(4,1)` | — | NO | NO |

---

### `job_postings`
**Description:** Job opportunities published by recruiters, defining scope, budget, experience level, and matching criteria.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `id` | `UUID` | PK | NO | YES |
| `recruiter_id` | `UUID` | FK (`recruiters.id`) | NO | NO |
| `title` | `VARCHAR(160)` | — | NO | NO |
| `description` | `TEXT` | — | NO | NO |
| `duration_weeks` | `SMALLINT` | — | YES | NO |
| `budget_type` | `VARCHAR(20)` | — | NO | NO |
| `budget_min` | `NUMERIC(12,2)` | — | NO | NO |
| `budget_max` | `NUMERIC(12,2)` | — | NO | NO |
| `currency` | `CHAR(3)` | — | NO | NO |
| `experience_level` | `VARCHAR(20)` | — | NO | NO |
| `region_preference` | `VARCHAR(80)` | — | YES | NO |
| `start_date` | `DATE` | — | YES | NO |
| `status` | `VARCHAR(20)` | — | NO | NO |
| `created_at` | `TIMESTAMPTZ` | — | NO | NO |

---

### `job_skills`
**Description:** Associative entity specifying which skills a job requires and whether each is must-have or nice-to-have.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `job_id` | `UUID` | PK (comp), FK (`job_postings.id`) | NO | NO (comp) |
| `skill_id` | `INTEGER` | PK (comp), FK (`skills.id`) | NO | NO (comp) |
| `importance` | `VARCHAR(20)` | — | NO | NO |

---

### `scoring_config`
**Description:** Versioned matching-algorithm weight configurations used to compute Talent Queue scores.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `version` | `INTEGER` | PK | NO | YES |
| `weights` | `JSONB` | — | NO | NO |
| `is_active` | `BOOLEAN` | — | NO | NO (partial unique where `TRUE`) |
| `created_at` | `TIMESTAMPTZ` | — | NO | NO |

---

### `job_matches`
**Description:** Materialized Talent Queue storing computed match scores and component breakdowns between jobs and freelancers.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `job_id` | `UUID` | PK (comp), FK (`job_postings.id`) | NO | NO (comp) |
| `freelancer_id` | `UUID` | PK (comp), FK (`freelancers.id`) | NO | NO (comp) |
| `score` | `NUMERIC(5,4)` | — | NO | NO |
| `component_scores` | `JSONB` | — | NO | NO |
| `formula_version` | `INTEGER` | FK (`scoring_config.version`) | NO | NO |
| `computed_at` | `TIMESTAMPTZ` | — | NO | NO |

---

### `recruiter_requests`
**Description:** Invitations sent by recruiters to freelancers and the state machine governing the hiring handshake.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `id` | `UUID` | PK | NO | YES |
| `job_id` | `UUID` | FK (`job_postings.id`) | NO | NO |
| `recruiter_id` | `UUID` | FK (`recruiters.id`) | NO | NO |
| `freelancer_id` | `UUID` | FK (`freelancers.id`) | NO | NO |
| `status` | `VARCHAR(20)` | — | NO | NO |
| `source` | `VARCHAR(20)` | — | NO | NO |
| `match_score` | `NUMERIC(5,4)` | — | YES | NO |
| `decline_reason` | `TEXT` | — | YES | NO |
| `share_contact` | `BOOLEAN` | — | NO | NO |
| `idempotency_key` | `VARCHAR(128)` | — | NO | YES |
| `created_at` | `TIMESTAMPTZ` | — | NO | NO |
| `responded_at` | `TIMESTAMPTZ` | — | YES | NO |
| `expires_at` | `TIMESTAMPTZ` | — | NO | NO |

---

### `job_briefs`
**Description:** Freelancer-initiated expressions of interest (proposals) submitted to open job postings.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `job_id` | `UUID` | PK (comp), FK (`job_postings.id`) | NO | NO (comp) |
| `freelancer_id` | `UUID` | PK (comp), FK (`freelancers.id`) | NO | NO (comp) |
| `brief_text` | `TEXT` | — | NO | NO |
| `proposed_rate` | `NUMERIC(10,2)` | — | NO | NO |
| `proposed_start_date` | `DATE` | — | YES | NO |
| `is_withdrawn` | `BOOLEAN` | — | NO | NO |
| `created_at` | `TIMESTAMPTZ` | — | NO | NO |

---

### `projects`
**Description:** Active or completed engagements created when a recruiter invitation handshake is confirmed.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `id` | `UUID` | PK | NO | YES |
| `invitation_id` | `UUID` | FK (`recruiter_requests.id`) | NO | YES |
| `job_id` | `UUID` | FK (`job_postings.id`) | NO | NO |
| `recruiter_id` | `UUID` | FK (`recruiters.id`) | NO | NO |
| `freelancer_id` | `UUID` | FK (`freelancers.id`) | NO | NO |
| `status` | `VARCHAR(20)` | — | NO | NO |
| `start_date` | `DATE` | — | NO | NO |
| `end_date` | `DATE` | — | YES | NO |

---

### `conversations`
**Description:** Chat metadata for an invitation; the `id` mirrors the Firestore document ID where individual messages are stored.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `id` | `UUID` | PK | NO | YES |
| `invitation_id` | `UUID` | FK (`recruiter_requests.id`) | NO | YES |
| `recruiter_id` | `UUID` | FK (`recruiters.id`) | NO | NO |
| `freelancer_id` | `UUID` | FK (`freelancers.id`) | NO | NO |
| `message_count` | `INTEGER` | — | NO | NO |
| `last_message_at` | `TIMESTAMPTZ` | — | YES | NO |

---

### `notifications`
**Description:** In-app notification history delivered to users.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `id` | `UUID` | PK | NO | YES |
| `user_id` | `UUID` | FK (`users.id`) | NO | NO |
| `type` | `VARCHAR(50)` | — | NO | NO |
| `payload` | `JSONB` | — | NO | NO |
| `is_read` | `BOOLEAN` | — | NO | NO |
| `created_at` | `TIMESTAMPTZ` | — | NO | NO |

---

### `device_tokens`
**Description:** Firebase Cloud Messaging (FCM) push notification tokens registered per user device.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `user_id` | `UUID` | PK (comp), FK (`users.id`) | NO | NO (comp) |
| `fcm_token` | `TEXT` | PK (comp) | NO | YES |
| `updated_at` | `TIMESTAMPTZ` | — | NO | NO |

---

### `reviews`
**Description:** Post-project ratings and written feedback exchanged between recruiters and freelancers (Phase 2).

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `project_id` | `UUID` | PK (comp), FK (`projects.id`) | NO | NO (comp) |
| `reviewer_id` | `UUID` | PK (comp), FK (`users.id`) | NO | NO (comp) |
| `reviewee_id` | `UUID` | FK (`users.id`) | NO | NO |
| `rating` | `SMALLINT` | — | NO | NO |
| `comment` | `TEXT` | — | YES | NO |
| `created_at` | `TIMESTAMPTZ` | — | NO | NO |

---

### `reports`
**Description:** Moderation reports filed by users against other users, job postings, or Firestore chat messages.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `id` | `UUID` | PK | NO | YES |
| `reporter_id` | `UUID` | FK (`users.id`) | NO | NO |
| `target_type` | `VARCHAR(20)` | — | NO | NO |
| `target_id` | `VARCHAR(128)` | — | NO | NO |
| `reason` | `TEXT` | — | NO | NO |
| `status` | `VARCHAR(20)` | — | NO | NO |
| `created_at` | `TIMESTAMPTZ` | — | NO | NO |

---

### `blocks`
**Description:** Directed pairs of users where one user has blocked another from interacting or matching.

| Attribute | Data Type | Key | Nullable | Unique |
|---|---|---|---|---|
| `blocker_id` | `UUID` | PK (comp), FK (`users.id`) | NO | NO (comp) |
| `blocked_id` | `UUID` | PK (comp), FK (`users.id`) | NO | NO (comp) |
| `created_at` | `TIMESTAMPTZ` | — | NO | NO |

---

## 2. Relationships (Plain English, Cardinality, and Participation)

1. **`users` — `freelancers` (1:1, Optional on `users`, Mandatory on `freelancers`)**
   One User may have at most one Freelancer profile (if their role is freelancer); every Freelancer profile belongs to exactly one User.
2. **`users` — `recruiters` (1:1, Optional on `users`, Mandatory on `recruiters`)**
   One User may have at most one Recruiter profile (if their role is recruiter); every Recruiter profile belongs to exactly one User.
3. **`freelancers` — `skills` via `freelancer_skills` (M:N, Optional on both)**
   One Freelancer may possess zero or many Skills; one Skill may be possessed by zero or many Freelancers.
4. **`job_postings` — `skills` via `job_skills` (M:N, Mandatory on `job_postings`, Optional on `skills`)**
   One Job Posting requires one or many Skills; one Skill may be required by zero or many Job Postings.
5. **`recruiters` — `job_postings` (1:N, Optional on `recruiters`, Mandatory on `job_postings`)**
   One Recruiter publishes zero or many Job Postings; every Job Posting is published by exactly one Recruiter.
6. **`job_postings` — `job_matches` (1:N, Optional on `job_postings`, Mandatory on `job_matches`)**
   One Job Posting generates zero or many Job Matches in its Talent Queue; every Job Match belongs to exactly one Job Posting.
7. **`freelancers` — `job_matches` (1:N, Optional on `freelancers`, Mandatory on `job_matches`)**
   One Freelancer appears in zero or many Job Matches; every Job Match references exactly one Freelancer.
8. **`scoring_config` — `job_matches` (1:N, Optional on `scoring_config`, Mandatory on `job_matches`)**
   One Scoring Config version is used to compute zero or many Job Matches; every Job Match is computed using exactly one Scoring Config version.
9. **`job_postings` — `job_briefs` (1:N, Optional on `job_postings`, Mandatory on `job_briefs`)**
   One Job Posting receives zero or many Job Briefs; every Job Brief is submitted for exactly one Job Posting.
10. **`freelancers` — `job_briefs` (1:N, Optional on `freelancers`, Mandatory on `job_briefs`)**
    One Freelancer submits zero or many Job Briefs; every Job Brief is submitted by exactly one Freelancer.
11. **`job_postings` — `recruiter_requests` (1:N, Optional on `job_postings`, Mandatory on `recruiter_requests`)**
    One Job Posting is associated with zero or many Recruiter Requests; every Recruiter Request is tied to exactly one Job Posting.
12. **`recruiters` — `recruiter_requests` (1:N, Optional on `recruiters`, Mandatory on `recruiter_requests`)**
    One Recruiter sends zero or many Recruiter Requests; every Recruiter Request is sent by exactly one Recruiter.
13. **`freelancers` — `recruiter_requests` (1:N, Optional on `freelancers`, Mandatory on `recruiter_requests`)**
    One Freelancer receives zero or many Recruiter Requests; every Recruiter Request is addressed to exactly one Freelancer.
14. **`recruiter_requests` — `projects` (1:0..1, Optional on `recruiter_requests`, Mandatory on `projects`)**
    One Recruiter Request results in at most one Project (upon confirmation); every Project is created from exactly one Recruiter Request.
15. **`recruiter_requests` — `conversations` (1:0..1, Optional on `recruiter_requests`, Mandatory on `conversations`)**
    One Recruiter Request spawns at most one Conversation; every Conversation belongs to exactly one Recruiter Request (and links 1:1 to a Firestore message thread).
16. **`users` — `notifications` (1:N, Optional on `users`, Mandatory on `notifications`)**
    One User receives zero or many Notifications; every Notification is addressed to exactly one User.
17. **`users` — `device_tokens` (1:N, Optional on `users`, Mandatory on `device_tokens`)**
    One User registers zero or many Device Tokens; every Device Token belongs to exactly one User.
18. **`projects` — `reviews` (1:N, Optional on `projects`, Mandatory on `reviews`)**
    One Project may receive zero, one, or two Reviews (one from each party); every Review pertains to exactly one Project.
19. **`users` — `reviews` (1:N as Reviewer and 1:N as Reviewee, Optional on `users`, Mandatory on `reviews`)**
    One User authors zero or many Reviews and is the subject of zero or many Reviews; every Review has exactly one Reviewer and exactly one Reviewee.
20. **`users` — `reports` (1:N, Optional on `users`, Mandatory on `reports`)**
    One User submits zero or many Reports; every Report is filed by exactly one User (targeting a user, job, or Firestore message polymorphically).
21. **`users` — `blocks` (M:N Recursive, Optional on both sides)**
    One User may block zero or many other Users, and may be blocked by zero or many other Users.

---

## 3. Identification of Weak Entities and Special Attributes

### Weak Entities (Existence-Dependent on Parent Entities)
* **`freelancers` & `recruiters`**: Existence-dependent subtypes of `users`; their primary key (`id`) is directly borrowed from `users.id`.
* **`freelancer_skills` & `job_skills`**: Associative weak entities whose composite primary keys are composed entirely of parent foreign keys.
* **`job_matches` & `job_briefs`**: Existence-dependent on both `job_postings` and `freelancers`, identified by the composite key `(job_id, freelancer_id)`.
* **`device_tokens`**: Existence-dependent on `users`, identified by `(user_id, fcm_token)`.
* **`reviews`**: Existence-dependent on `projects` and `users`, identified by `(project_id, reviewer_id)`.
* **`blocks`**: Existence-dependent on `users`, identified by `(blocker_id, blocked_id)`.
* **`notifications`**: Existence-dependent on `users` (though given a surrogate UUID PK for efficient API addressing).

### Composite Attributes
* **Budget Range** (in `job_postings`): Decomposed into `budget_type`, `budget_min`, `budget_max`, and `currency`.
* **Recruiter Contact Details** (in `recruiters`): Decomposed into `contact_email` and `contact_phone`.
* **Availability** (in `freelancers`): Decomposed into `availability_status`, `weekly_hours`, and `available_from`.
* **Polymorphic Report Target** (in `reports`): Composed of `target_type` + `target_id`.

### Multivalued Attributes
* **Freelancer Skills**: Normalized out of `freelancers` into `freelancer_skills`.
* **Job Required Skills**: Normalized out of `job_postings` into `job_skills`.
* **User Device Tokens**: Normalized out of `users` into `device_tokens`.
* **Scoring Weights & Component Scores**: Stored as structured `JSONB` key-value maps in `scoring_config.weights` and `job_matches.component_scores`.

### Derived Attributes (Stored / Cached for Performance)
* **`freelancers.rating`**: Derived from `AVG(reviews.rating)` where `reviewee_id = freelancers.id`.
* **`freelancers.completed_projects`**: Derived from `COUNT(*)` of `projects` where `freelancer_id = freelancers.id` and `status = 'completed'`.
* **`freelancers.profile_completeness`**: Derived percentage calculated from the number of populated profile fields and skills.
* **`conversations.message_count`**: Derived count of messages in the corresponding Firestore document.
* **`conversations.last_message_at`**: Derived `MAX(timestamp)` of messages in the corresponding Firestore document.

---

## 4. Business Rules and Database Enforcement

| # | Business Rule | Database Enforcement Mechanism |
|---|---|---|
| **BR-1** | Every user account must have a unique email address and a valid role (`freelancer` or `recruiter`). | `UNIQUE (email)` constraint and `CHECK (role IN ('freelancer', 'recruiter'))` on `users`. |
| **BR-2** | A user cannot simultaneously hold both a `freelancers` profile and a `recruiters` profile; profile type must match `users.role`. | `BEFORE INSERT` trigger on `freelancers` and `recruiters` verifying `users.role` matches the target table. |
| **BR-3** | Freelancer skill proficiency must be between 1 and 5, and years of experience cannot be negative. | `CHECK (proficiency BETWEEN 1 AND 5)` and `CHECK (years >= 0)` on `freelancer_skills`. |
| **BR-4** | A job posting's maximum budget must be greater than or equal to its minimum budget, and both must be non-negative. | `CHECK (budget_min >= 0 AND budget_max >= budget_min)` on `job_postings`. |
| **BR-5** | Match scores in the Talent Queue must fall strictly within the normalized range `0.0` to `1.0`. | `CHECK (score >= 0.0 AND score <= 1.0)` on `job_matches`. |
| **BR-6** | Only one `scoring_config` version may be active at any given time. | Partial unique index: `CREATE UNIQUE INDEX uq_active_scoring_config ON scoring_config (is_active) WHERE is_active = TRUE;`. |
| **BR-7** | Duplicate recruiter invitations caused by network retries must be prevented. | `UNIQUE (idempotency_key)` constraint on `recruiter_requests`. |
| **BR-8** | Each confirmed invitation can spawn at most one `project` and at most one `conversation`. | `UNIQUE (invitation_id)` constraint on both `projects` and `conversations`. |
| **BR-9** | A user cannot block themselves, and a user cannot review themselves on a project. | `CHECK (blocker_id <> blocked_id)` on `blocks` and `CHECK (reviewer_id <> reviewee_id)` on `reviews`. |
| **BR-10** | A freelancer can submit at most one `job_brief` per job posting, and a user can submit at most one `review` per project. | Composite Primary Keys: `PRIMARY KEY (job_id, freelancer_id)` on `job_briefs` and `PRIMARY KEY (project_id, reviewer_id)` on `reviews`. |
| **BR-11** | Recruiter contact details must only be accessible to a freelancer after a confirmed handshake (`share_contact = TRUE` and accepted status). | Row-Level Security (RLS) policy / restricted SQL View joining `recruiters` with `recruiter_requests` (enforced alongside API authorization). |
| **BR-12** | An invitation's expiration timestamp must be strictly after its creation timestamp. | `CHECK (expires_at > created_at)` on `recruiter_requests`. |