# Phase 5: Relational Schema and Normalization

**Project:** TalentQueue — Freelancer–Recruiter Matchmaking Platform  
**Database:** PostgreSQL (18 tables) + Cloud Firestore (external chat message store)  
**Based On:** Phase 1 Proposal, Phase 2 PRD (v1.1), Phase 3 Entity List, and Phase 4 Logical ERD

---

## 1. Overview of Phase 5 Files

To keep this report clear and readable, technical SQL syntax and visual column layouts live in their own dedicated files:

| File | What It Contains |
|---|---|
| `relational_schema_and_normalization.md` *(this file)* | Plain-English ERD-to-relational mapping steps, normalization analysis, high-level relational schema, and the reasoning behind every `CASCADE`, `RESTRICT`, and `SET NULL` choice. |
| `talentqueue_relational_schema.drawio` & `.png` | Visual relational schema diagram showing all 18 tables, data types, keys, and color-coded FK → PK arrows. |
| `talentqueue_schema.sql` | Full executable PostgreSQL DDL (column types, `CHECK` constraints, indexes, triggers, views, and initial scoring weights). |
| `verify_schema.sql` | Automated PostgreSQL test script verifying constraints and referential actions. |

### Small Refinements Made from Phases 2–4
While translating Phases 2–4 into the relational schema, a few minor inconsistencies were cleaned up:
- **Restored timestamps:** Included the audit timestamps (`created_at`, `responded_at`, `computed_at`, `updated_at`) from Phase 3 and the PRD that were left out of the Phase 4 diagram for space.
- **Simplified `device_tokens` key:** Changed the primary key from `(user_id, fcm_token)` to just `fcm_token` (explained in Section 3.2).
- **Nullable `reports.reporter_id`:** Allowed `reporter_id` to become `NULL` if a user deletes their account, so moderation reports are not lost (`ON DELETE SET NULL`).
- **Text `reports.target_id`:** Kept `target_id` as text rather than UUID (matching Phase 3) because reports can reference Firestore chat message IDs.
- **Optional job/brief fields:** Made `job_postings.experience_level` and `job_briefs.proposed_rate` optional to match the PRD, and aligned `proposed_rate` precision with job budgets.

---

## 2. Step-by-Step ERD-to-Relational Mapping

The Phase 4 ERD was converted into relational tables using the standard **8-step ER/EER-to-relational mapping process**.

### Step 1: Map Strong (Regular) Entities & Flatten Composite Attributes
Each standalone entity becomes its own table with its primary key and unique keys. Any composite attributes from Phase 3 are broken into simple, single-value columns:

- **`users`** — Primary Key: `id`; Unique: `email`.
- **`skills`** — Primary Key: `id`; Unique: `name`.
- **`job_postings`** — Primary Key: `id`. The composite *Budget Range* attribute is flattened into `budget_type`, `budget_min`, `budget_max`, and `currency`.
- **`scoring_config`** — Primary Key: `version`. Only one row can have `is_active = TRUE` at a time.
- **`recruiter_requests`** — Primary Key: `id`; Unique: `idempotency_key` (prevents duplicate invites on retry).
- **`projects`** — Primary Key: `id`.
- **`conversations`** — Primary Key: `id` (shared with the matching Cloud Firestore document ID).
- **`notifications`** — Primary Key: `id` (given a surrogate ID so the mobile API can fetch and mark individual notifications as read).
- **`reports`** — Primary Key: `id`. The composite *Report Target* is flattened into `target_type` and `target_id`.

### Step 2: Map Weak Entities
Weak entities depend on a parent entity to exist, so they borrow their parent's primary key as part of their own key:

- **`device_tokens`** *(owned by `users`)*: Initially mapped with composite key `(user_id, fcm_token)` and then simplified to `fcm_token` during 2NF normalization (see Section 3.2).
- **`reviews`** *(owned by `projects` and `users`)*: Mapped with composite primary key `(project_id, reviewer_id)`. This ensures each participant can leave at most one review per project.

### Step 3: Map Binary 1:1 Relationships
When a relationship is optional on one side (`0..1`) and mandatory on the other (`1..1`), the foreign key is placed on the **mandatory side** with a `UNIQUE` constraint (avoiding empty `NULL` columns on the optional side):

- **`recruiter_requests` (0..1) — `projects` (1..1):** Placed unique foreign key `invitation_id` inside `projects`. Most invitations are never confirmed, so merging projects into `recruiter_requests` would create mostly empty columns.
- **`recruiter_requests` (0..1) — `conversations` (1..1):** Placed unique foreign key `invitation_id` inside `conversations` for the same reason, and to keep Firestore chat metadata separate.

### Step 4: Map Binary 1:N Relationships
For every one-to-many relationship, the primary key of the **1-side** is added as a foreign key on the **N-side**:

| 1-Side (Parent) | N-Side (Child) | Relationship | Foreign Key Added |
|---|---|---|---|
| `recruiters` | `job_postings` | Recruiter posts jobs | `job_postings.recruiter_id` |
| `scoring_config` | `job_matches` | Config weights matches | `job_matches.formula_version` |
| `users` | `notifications` | User receives notifications | `notifications.user_id` |
| `users` | `reports` | User files reports | `reports.reporter_id` |
| `users` | `reviews` | User is reviewed | `reviews.reviewee_id` |
| `job_postings` | `recruiter_requests` | Job initiates invitations | `recruiter_requests.job_id` |
| `recruiters` | `recruiter_requests` | Recruiter sends invitations | `recruiter_requests.recruiter_id` |
| `freelancers` | `recruiter_requests` | Freelancer receives invitations | `recruiter_requests.freelancer_id` |

- **External NoSQL boundary (`conversations` 1:N `Firestore: messages`):** Chat messages are stored in Cloud Firestore rather than PostgreSQL, so there is no SQL foreign key. Instead, `conversations.id` matches the Firestore document ID.

### Step 5: Map Binary M:N Relationships (Junction Tables)
Each many-to-many relationship becomes a new associative table whose composite primary key combines both parent keys, along with any attributes belonging to the relationship:

- **`freelancer_skills`** — PK: `(freelancer_id, skill_id)` + `proficiency`, `years`.
- **`job_skills`** — PK: `(job_id, skill_id)` + `importance` (`must_have` or `nice_to_have`).
- **`job_matches`** — PK: `(job_id, freelancer_id)` + `formula_version`, `score`, `component_scores`, `computed_at`.
- **`job_briefs`** — PK: `(job_id, freelancer_id)` + `brief_text`, `proposed_rate`, `proposed_start_date`, `is_withdrawn`, `created_at`.
- **`blocks`** *(recursive `users` M:N `users`)* — PK: `(blocker_id, blocked_id)` + `created_at`.

### Step 6: Map Multivalued Attributes
Multivalued attributes cannot sit in a single column, so they are moved into separate tables:

- **Freelancer skills** → `freelancer_skills` (from Step 5).
- **Required job skills** → `job_skills` (from Step 5).
- **User push tokens** → `device_tokens` (from Step 2).
- **Dynamic maps (`weights`, `component_scores`, `payload`):** Intentionally kept as JSON objects in PostgreSQL rather than split into extra key-value tables, because scoring weights and notification payloads are always read as complete objects and evolve without schema changes.

### Step 7: Map N-ary Relationships
No un-reified 3-way diamonds remain in the ERD because both 3-way interactions were modeled as explicit tables:

- **`recruiter_requests`** connects a job, a recruiter, and a freelancer. It uses a surrogate key `id` instead of `(job_id, freelancer_id)` because an expired or cancelled invitation can be re-sent later while keeping the old record for analytics.
- **`reviews`** connects a project, a reviewer, and a reviewee, identified by `(project_id, reviewer_id)`.

### Step 8: Map Superclass / Subclass Specialization (`users → freelancers / recruiters`)
In the Phase 4 ERD, every `user` is **either** a `freelancer` **or** a `recruiter`, never both (*Disjoint, Total specialization* based on `role`).

There are four standard ways to map inheritance in relational databases:
1. **Option 8A (Superclass + Subclass tables) — Chosen:** Keep `users` for shared login fields, plus separate `freelancers` and `recruiters` tables that reuse `users.id` as both their primary key and foreign key.
2. *Option 8B (Subclasses only) — Rejected:* Shared tables like `notifications`, `reports`, `blocks`, `device_tokens`, and `reviews` could not point to a single `users` table.
3. *Option 8C (One giant `users` table) — Rejected:* Would leave 14+ freelancer columns `NULL` on every recruiter row and 5 recruiter columns `NULL` on every freelancer row.
4. *Option 8D (One table with boolean flags) — Rejected:* Meant for overlapping roles, whereas TalentQueue roles are strictly disjoint.

Composite attributes on subtypes were also flattened here: *Availability* → `availability_status`, `weekly_hours`, `available_from` on `freelancers`, and *Contact Details* → `contact_email`, `contact_phone` on `recruiters`. Role alignment (preventing a recruiter from having a freelancer profile or vice versa) is enforced by database triggers in `talentqueue_schema.sql`.

---

## 3. Functional Dependencies & Normalization (0NF/1NF → 2NF → 3NF → BCNF)

### 3.1 Functional Dependencies for Every Table (All 18 Relations)

Every table's candidate keys and non-trivial functional dependencies (`X → Y`) are listed below:

| # | Table | Candidate Key(s) | Functional Dependencies (`X → Y`) |
|---|---|---|---|
| 1 | `users` | `{id}`, `{email}` | `id → email, password_hash, role, is_suspended, created_at`; `email → id, password_hash, role, is_suspended, created_at` |
| 2 | `freelancers` | `{id}` | `id → name, headline, experience_years, experience_level, hourly_rate, avg_project_price, availability_status, weekly_hours, available_from, country_region, time_zone, rating, completed_projects, profile_completeness` |
| 3 | `recruiters` | `{id}` | `id → name, company, job_title, contact_email, contact_phone` |
| 4 | `skills` | `{id}`, `{name}` | `id → name, category`; `name → id, category` |
| 5 | `freelancer_skills` | `{freelancer_id, skill_id}` | `(freelancer_id, skill_id) → proficiency, years` |
| 6 | `job_postings` | `{id}` | `id → recruiter_id, title, description, duration_weeks, budget_type, budget_min, budget_max, currency, experience_level, region_preference, start_date, status, created_at` |
| 7 | `job_skills` | `{job_id, skill_id}` | `(job_id, skill_id) → importance` |
| 8 | `scoring_config` | `{version}` | `version → weights, is_active, created_at` |
| 9 | `job_matches` | `{job_id, freelancer_id}` | `(job_id, freelancer_id) → formula_version, score, component_scores, computed_at` |
| 10 | `job_briefs` | `{job_id, freelancer_id}` | `(job_id, freelancer_id) → brief_text, proposed_rate, proposed_start_date, is_withdrawn, created_at` |
| 11 | `recruiter_requests` | `{id}`, `{idempotency_key}` | `id → all other attributes`; `idempotency_key → all other attributes`; *Intentional transitive FD (via `job_postings`): `job_id → recruiter_id`* |
| 12 | `projects` | `{id}`, `{invitation_id}` | `id → all other attributes`; `invitation_id → all other attributes`; *Intentional propagated FDs (via `recruiter_requests`): `invitation_id → job_id, recruiter_id, freelancer_id` and `job_id → recruiter_id`* |
| 13 | `conversations` | `{id}`, `{invitation_id}` | `id → all other attributes`; `invitation_id → all other attributes`; *Intentional propagated FDs (via `recruiter_requests`): `invitation_id → recruiter_id, freelancer_id`* |
| 14 | `notifications` | `{id}` | `id → user_id, type, payload, is_read, created_at` |
| 15 | `device_tokens` | `{fcm_token}` | `fcm_token → user_id, updated_at` |
| 16 | `reviews` | `{project_id, reviewer_id}`, `{project_id, reviewee_id}` | `(project_id, reviewer_id) → reviewee_id, rating, comment, created_at`; `(project_id, reviewee_id) → reviewer_id, rating, comment, created_at` |
| 17 | `reports` | `{id}` | `id → reporter_id, target_type, target_id, reason, status, created_at` |
| 18 | `blocks` | `{blocker_id, blocked_id}` | `(blocker_id, blocked_id) → created_at` |

---

### 3.2 Normalization Proofs (Worked Step-by-Step Decompositions to 3NF / BCNF)

Below are two complete normalization proofs showing how unnormalized (0NF) and 1NF designs from TalentQueue decompose step-by-step into **3NF / BCNF**, eliminating insertion, update, and deletion anomalies.

#### Proof 1: `Freelancer_Account_Sheet` (0NF → 1NF → 2NF → 3NF → BCNF)

**Starting Point — Unnormalized Form (0NF):**  
Imagine storing a freelancer's entire onboarding record, skills, and registered phones in a single flat sheet:
> `Freelancer_Account_Sheet(user_id, email, password_hash, role, name, headline, experience_years, experience_level, hourly_rate, availability, country_region, time_zone, {skill_id, skill_name, skill_category, proficiency, years}, {fcm_token, token_updated_at})`

- **Problems in 0NF:** `availability` is a composite field, and both `{skills...}` and `{fcm_token...}` are repeating groups (multiple skills and multiple phones per user).

**Step 1: 0NF → 1NF (Make Every Field Atomic & Remove Repeating Groups)**
- Flatten composite `availability` into three atomic columns: `availability_status`, `weekly_hours`, `available_from`.
- Separate the independent repeating group of push tokens into `device_tokens` and flatten the skill repeating group into one row per `(user_id, skill_id)`:
  1. `Freelancer_Skill_1NF`(<u>`user_id`</u>, <u>`skill_id`</u>, `email`, `password_hash`, `role`, `name`, `headline`, `experience_years`, `experience_level`, `hourly_rate`, `availability_status`, `weekly_hours`, `available_from`, `country_region`, `time_zone`, `skill_name`, `skill_category`, `proficiency`, `years`)
  2. `Device_Tokens_1NF`(<u>`user_id`</u>, <u>`fcm_token`</u>, `updated_at`) *(with `fcm_token` unique per device)*

**Step 2: 1NF → 2NF (Remove Partial Dependencies)**  
Check every non-key attribute against the composite keys:
- In `Freelancer_Skill_1NF`, three FDs exist:
  - `FD1` *(partial)*: `user_id → email, password_hash, role, name, headline, experience_years, experience_level, hourly_rate, availability_status, weekly_hours, available_from, country_region, time_zone`
  - `FD2` *(partial)*: `skill_id → skill_name, skill_category`
  - `FD3` *(full)*: `(user_id, skill_id) → proficiency, years`
  - *Anomaly fixed:* Without splitting, changing a freelancer's hourly rate requires updating every skill row they own, and a brand-new skill cannot be added until a freelancer picks it.
  - **Decompose on `FD1` and `FD2`:**
    - `Freelancer_User_2NF`(<u>`user_id`</u>, `email`, `password_hash`, `role`, `name`, `headline`, `experience_years`, `experience_level`, `hourly_rate`, `availability_status`, `weekly_hours`, `available_from`, `country_region`, `time_zone`)
    - `skills`(<u>`id`</u>, `name`, `category`)
    - `freelancer_skills`(<u>`freelancer_id`</u>, <u>`skill_id`</u>, `proficiency`, `years`)
- In `Device_Tokens_1NF`, because one FCM token uniquely identifies one phone installation (`fcm_token → user_id, updated_at`), `updated_at` partially depends on `fcm_token` alone and `(user_id, fcm_token)` is not minimal:
  - **Normalize key to:** `device_tokens`(<u>`fcm_token`</u>, `user_id`, `updated_at`) — removes the partial dependency and allows another user to log in on the same shared phone cleanly (PRD US-03).

**Step 3: 2NF → 3NF & BCNF (Check Transitive Dependencies & Determinants)**
- In `Freelancer_User_2NF`, separate shared authentication fields from freelancer-only fields under EER Option 8A (`users` + `freelancers`) so recruiters and freelancers share one login table with zero NULL clutter.
- Check every non-trivial FD across all resulting tables:
  - `users`: determinants are `id` and `email` — both are candidate keys (superkeys) → **3NF & BCNF**.
  - `freelancers`: only determinant is `id` (`country_region` does not determine `time_zone` since countries span multiple time zones, and `experience_years` does not strictly determine `experience_level`) → **3NF & BCNF**.
  - `skills`: determinants are `id` and `name` — both are candidate keys → **3NF & BCNF**.
  - `freelancer_skills`: only determinant is `(freelancer_id, skill_id)` → **3NF & BCNF**.
  - `device_tokens`: only determinant is `fcm_token` → **3NF & BCNF**.

---

#### Proof 2: `Job_Talent_Queue_1NF` (1NF → 2NF → 3NF → BCNF)

**Starting Point — First Normal Form (1NF):**  
Imagine a single 1NF table storing every Talent Queue match alongside its job details, recruiter details, and scoring formula weights (all attributes are atomic, no repeating groups):
> `Job_Talent_Queue_1NF`(<u>`job_id`</u>, <u>`freelancer_id`</u>, `title`, `budget_type`, `budget_min`, `budget_max`, `job_status`, `recruiter_id`, `recruiter_name`, `company`, `formula_version`, `weights`, `is_active`, `score`, `component_scores`, `computed_at`)

**Functional Dependencies Identified in 1NF:**
- `FD1` *(full)*: `(job_id, freelancer_id) → formula_version, weights, is_active, score, component_scores, computed_at`
- `FD2` *(partial on `job_id`)*: `job_id → title, budget_type, budget_min, budget_max, job_status, recruiter_id, recruiter_name, company`
- `FD3` *(transitive via `recruiter_id`)*: `recruiter_id → recruiter_name, company`
- `FD4` *(transitive via `formula_version`)*: `formula_version → weights, is_active`

**Step 1: 1NF → 2NF (Remove Partial Dependency `FD2`)**  
Job and recruiter fields depend only on `job_id`, not on `freelancer_id`. Keeping them in the match table repeats the entire job description and company name across all 100 matched freelancers (update anomaly) and makes it impossible to save a job before running matches (insertion anomaly).
- **Decompose into:**
  1. `Job_With_Recruiter_2NF`(<u>`job_id`</u>, `title`, `budget_type`, `budget_min`, `budget_max`, `job_status`, `recruiter_id`, `recruiter_name`, `company`)
  2. `Match_With_Config_2NF`(<u>`job_id`</u>, <u>`freelancer_id`</u>, `formula_version`, `weights`, `is_active`, `score`, `component_scores`, `computed_at`)

**Step 2: 2NF → 3NF (Remove Transitive Dependencies `FD3` and `FD4`)**  
Both 2NF tables still have non-key attributes determining other non-key attributes:
- In `Job_With_Recruiter_2NF`, `job_id → recruiter_id → recruiter_name, company` (`FD3`): if a recruiter updates their company name, every job they ever posted would need updating.
  - **Decompose on `FD3`:**
    - `job_postings`(<u>`id`</u>, `recruiter_id` `[FK]`, `title`, `budget_type`, `budget_min`, `budget_max`, `status`, ...)
    - `recruiters`(<u>`id`</u>, `name`, `company`, ...)
- In `Match_With_Config_2NF`, `(job_id, freelancer_id) → formula_version → weights, is_active` (`FD4`): scoring weights repeat on every match row, and an admin cannot create a new formula version before matches are computed.
  - **Decompose on `FD4`:**
    - `job_matches`(<u>`job_id`</u> `[FK]`, <u>`freelancer_id`</u> `[FK]`, `formula_version` `[FK]`, `score`, `component_scores`, `computed_at`)
    - `scoring_config`(<u>`version`</u>, `weights`, `is_active`, ...)

**Step 3: 3NF → BCNF Verification**  
Verify that every determinant on the left-hand side of a non-trivial FD is a superkey:
- `job_postings`: only determinant is `id` (superkey) → **BCNF**.
- `recruiters`: only determinant is `id` (superkey) → **BCNF**.
- `scoring_config`: only determinant is `version` (superkey) → **BCNF**.
- `job_matches`: only determinant is `(job_id, freelancer_id)` (superkey) → **BCNF**.

---

### 3.3 Remaining Tables & Intentional (Controlled) Denormalization

Applying the same checks to the remaining tables (`job_skills`, `job_briefs`, `notifications`, `reviews`, `reports`, `blocks`) confirms they are all in **BCNF** (for example, in `reviews`, both `(project_id, reviewer_id)` and `(project_id, reviewee_id)` are candidate keys, so every determinant is a superkey).

Where the physical schema intentionally steps back from pure textbook normalization, each decision is deliberate and documented below:

1. **Propagated Foreign Keys (`FK*`) in `recruiter_requests`, `projects`, and `conversations`:**
   - *Violation:* `recruiter_requests` stores `recruiter_id` (even though `job_id → recruiter_id` via `job_postings`); `projects` repeats `job_id`, `recruiter_id`, and `freelancer_id` from `recruiter_requests`; `conversations` repeats `recruiter_id` and `freelancer_id` from `recruiter_requests`.
   - *Pure BCNF alternative:* Remove all 6 repeated columns and join back through `invitation_id` and `job_postings`.
   - *Justification:* Allows the mobile app to load recruiter invitation lists, "My Projects", and chat lists directly with a single fast query instead of multi-table joins (matching Phases 2–4).
   - *How anomalies are prevented:* **Composite foreign keys** in `talentqueue_schema.sql` enforce that the repeated columns always match their parent `job_postings` or `recruiter_requests` row, making inconsistent updates impossible.
2. **Cached Aggregate Metrics (`freelancers` & `conversations`):**
   - *Columns:* `freelancers.rating`, `freelancers.completed_projects`, `freelancers.profile_completeness`, `conversations.message_count`, and `conversations.last_message_at`.
   - *Justification:* Meets the PRD's <3-second Talent Queue target and <500 ms chat-list target without running live `AVG`/`COUNT` queries across `reviews`, `projects`, or Cloud Firestore on every screen load. Database triggers keep `rating` and `completed_projects` in sync automatically.
3. **Structured JSON Columns (`scoring_config.weights`, `job_matches.component_scores`, `notifications.payload`):**
   - *Justification:* Under strict classical 1NF these could be vertical key-value tables, but the scoring weights are actively being tuned (PRD §4.6) and each JSON object is always read and written as a single unit.

### 3.4 Normalization Summary

| Normal Form Status | Count | Tables |
|---|---:|---|
| **Strict BCNF** | 11 | `users`, `recruiters`, `skills`, `freelancer_skills`, `job_postings`, `job_skills`, `job_briefs`, `device_tokens` *(2NF fixed)*, `reviews`, `reports`, `blocks` |
| **BCNF\* (JSON / Auto-Synced Cached Fields)** | 4 | `freelancers`, `scoring_config`, `job_matches`, `notifications` |
| **Controlled Denormalization (Guarded by Composite FKs)** | 3 | `recruiter_requests`, `projects`, `conversations` |

---

## 4. Complete Relational Schema

### 4.1 Visual Relational Schema Diagram

Every table, column data type, nullability indicator, key badge, and color-coded `FK → PK` referential action arrow is shown below (editable file: [`talentqueue_relational_schema.drawio`](talentqueue_relational_schema.drawio)):

![TalentQueue Phase 5 Relational Schema Diagram](talentqueue_relational_schema.png)

### 4.2 Relational Schema Notation (All 18 Tables)

*Legend: **<u>underlined</u>** = Primary Key | `[FK]` = Foreign Key | `[FK*]` = Controlled denormalized FK | `[UK]` = Unique Key | Full SQL types, `CHECK` constraints, triggers, and indexes are in [`talentqueue_schema.sql`](talentqueue_schema.sql).*

1. **`users`** (<u>`id`</u>, `email` `[UK]`, `password_hash`, `role`, `is_suspended`, `created_at`)
2. **`freelancers`** (<u>`id`</u> `[FK → users]`, `name`, `headline`, `experience_years`, `experience_level`, `hourly_rate`, `avg_project_price`, `availability_status`, `weekly_hours`, `available_from`, `country_region`, `time_zone`, `rating`, `completed_projects`, `profile_completeness`)
3. **`recruiters`** (<u>`id`</u> `[FK → users]`, `name`, `company`, `job_title`, `contact_email`, `contact_phone`)
4. **`skills`** (<u>`id`</u>, `name` `[UK]`, `category`)
5. **`freelancer_skills`** (<u>`freelancer_id`</u> `[FK → freelancers]`, <u>`skill_id`</u> `[FK → skills]`, `proficiency`, `years`)
6. **`job_postings`** (<u>`id`</u>, `recruiter_id` `[FK → recruiters]`, `title`, `description`, `duration_weeks`, `budget_type`, `budget_min`, `budget_max`, `currency`, `experience_level`, `region_preference`, `start_date`, `status`, `created_at`)
7. **`job_skills`** (<u>`job_id`</u> `[FK → job_postings]`, <u>`skill_id`</u> `[FK → skills]`, `importance`)
8. **`scoring_config`** (<u>`version`</u>, `weights`, `is_active` `[Unique when TRUE]`, `created_at`)
9. **`job_matches`** (<u>`job_id`</u> `[FK → job_postings]`, <u>`freelancer_id`</u> `[FK → freelancers]`, `formula_version` `[FK → scoring_config]`, `score`, `component_scores`, `computed_at`)
10. **`job_briefs`** (<u>`job_id`</u> `[FK → job_postings]`, <u>`freelancer_id`</u> `[FK → freelancers]`, `brief_text`, `proposed_rate`, `proposed_start_date`, `is_withdrawn`, `created_at`)
11. **`recruiter_requests`** (<u>`id`</u>, `job_id` `[FK → job_postings]`, `recruiter_id` `[FK* → recruiters]`, `freelancer_id` `[FK → freelancers]`, `status`, `source`, `match_score`, `decline_reason`, `share_contact`, `idempotency_key` `[UK]`, `created_at`, `responded_at`, `expires_at`)
12. **`projects`** (<u>`id`</u>, `invitation_id` `[UK, FK → recruiter_requests]`, `job_id` `[FK* → job_postings]`, `recruiter_id` `[FK* → recruiters]`, `freelancer_id` `[FK* → freelancers]`, `status`, `start_date`, `end_date`)
13. **`conversations`** (<u>`id`</u>, `invitation_id` `[UK, FK → recruiter_requests]`, `recruiter_id` `[FK* → recruiters]`, `freelancer_id` `[FK* → freelancers]`, `message_count`, `last_message_at`) *(links 1:N to Cloud Firestore messages via `id`)*
14. **`notifications`** (<u>`id`</u>, `user_id` `[FK → users]`, `type`, `payload`, `is_read`, `created_at`)
15. **`device_tokens`** (<u>`fcm_token`</u>, `user_id` `[FK → users]`, `updated_at`)
16. **`reviews`** (<u>`project_id`</u> `[FK → projects]`, <u>`reviewer_id`</u> `[FK → users]`, `reviewee_id` `[FK → users]`, `rating`, `comment`, `created_at`) *(also `UK(project_id, reviewee_id)`)*
17. **`reports`** (<u>`id`</u>, `reporter_id` `[FK → users, nullable]`, `target_type`, `target_id`, `reason`, `status`, `created_at`)
18. **`blocks`** (<u>`blocker_id`</u> `[FK → users]`, <u>`blocked_id`</u> `[FK → users]`, `created_at`)

---

## 5. Foreign Keys & Referential Actions (`CASCADE`, `RESTRICT`, `SET NULL`)

### 5.1 Design Policy Behind Our Referential Actions

Every foreign key explicitly defines both an `ON DELETE` and `ON UPDATE` behavior based on business lifecycle rules:

- **When we chose `ON DELETE CASCADE` (12 FKs):** Used for child records that have **no independent meaning** without their parent — subtype profiles (`freelancers`, `recruiters`), profile/job skill tags, recomputable match caches, job briefs, personal notifications, push tokens, and user blocks.
  - *Built-in safety net:* Even though `users → freelancers/recruiters` cascades, any user who has posted a job, sent/received an invitation, joined a project, or been reviewed hits a downstream **`RESTRICT`** and cannot be accidentally hard-deleted. Admins use soft-suspension (`users.is_suspended = TRUE`) for active accounts instead.
- **When we chose `ON DELETE RESTRICT` (20 FKs):** Used to protect **shared reference data and historical/transactional records** — master skills, scoring formula versions, jobs with invitations, invitations with projects/chats, and reviewed projects. This prevents accidental wiping of hiring history, reputation data, or analytics.
- **When we chose `ON DELETE SET NULL` (1 FK):** Used specifically on `reports.reporter_id`. If a user reports abuse and later deletes their own account, `CASCADE` would erase the abuse report and `RESTRICT` would unfairly trap the victim from deleting their account. Setting `reporter_id` to `NULL` keeps the moderation record intact as *"Deleted User"*. No other FK uses `SET NULL` because every other reference is either part of a primary key or a mandatory ownership link.
- **`ON UPDATE` Policy:** Almost all FKs (32 of 33) use **`ON UPDATE CASCADE`** so key migrations stay synchronized if a parent key ever changes. The single exception is `job_matches.formula_version → scoring_config(version)`, which uses **`ON UPDATE RESTRICT`** because formula version numbers are immutable audit identifiers.

### 5.2 Complete Foreign Key & Referential Action Justification Table

| Table | Foreign Key Column(s) | References | `ON DELETE` | `ON UPDATE` | Why This Action Was Chosen |
|---|---|---|---|---|---|
| `freelancers` | `id` | `users(id)` | **`CASCADE`** | `CASCADE` | Subtype profile cannot exist without its user account; unused accounts clean up neatly while active ones are stopped by downstream `RESTRICT` rules. |
| `recruiters` | `id` | `users(id)` | **`CASCADE`** | `CASCADE` | Same subtype lifecycle as `freelancers`. |
| `freelancer_skills` | `freelancer_id` | `freelancers(id)` | **`CASCADE`** | `CASCADE` | A freelancer's skill tags have no standalone purpose if their profile is removed. |
| `freelancer_skills` | `skill_id` | `skills(id)` | **`RESTRICT`** | `CASCADE` | Prevents deleting a skill from the master catalog while freelancers still rely on it for matching. |
| `job_postings` | `recruiter_id` | `recruiters(id)` | **`RESTRICT`** | `CASCADE` | Stops a recruiter with published jobs from being hard-deleted; accounts should be suspended instead. |
| `job_skills` | `job_id` | `job_postings(id)` | **`CASCADE`** | `CASCADE` | If an un-invited draft/test job is deleted, its required skill links should be removed with it. |
| `job_skills` | `skill_id` | `skills(id)` | **`RESTRICT`** | `CASCADE` | Prevents deleting a skill that active or historical jobs require, which would silently corrupt job requirements. |
| `job_matches` | `job_id` | `job_postings(id)` | **`CASCADE`** | `CASCADE` | Match rows are a recomputable cache for a job; deleting the job should clean up its queue. |
| `job_matches` | `freelancer_id` | `freelancers(id)` | **`CASCADE`** | `CASCADE` | Removes stale queue entries automatically if an unused freelancer profile is deleted. |
| `job_matches` | `formula_version` | `scoring_config(version)` | **`RESTRICT`** | **`RESTRICT`** | Protects immutable scoring versions so past match scores always keep their formula provenance for analytics. |
| `job_briefs` | `job_id` | `job_postings(id)` | **`CASCADE`** | `CASCADE` | Briefs belong solely to a job posting and have no meaning if an un-invited job is deleted. |
| `job_briefs` | `freelancer_id` | `freelancers(id)` | **`CASCADE`** | `CASCADE` | Cleans up submitted briefs automatically if an un-invited freelancer account is deleted. |
| `recruiter_requests` | `job_id` | `job_postings(id)` | **`RESTRICT`** | `CASCADE` | Once invitations exist for a job, it must be closed (`status = 'closed'`), not deleted, to preserve handshake history. |
| `recruiter_requests` | `recruiter_id` *(FK\*)* | `recruiters(id)` | **`RESTRICT`** | `CASCADE` | Preserves invitation audit trail and funnel analytics. |
| `recruiter_requests` | `(job_id, recruiter_id)` *(guard)* | `job_postings(id, recruiter_id)` | **`RESTRICT`** | `CASCADE` | Composite guard guaranteeing an invitation's recruiter always matches the owner of the job. |
| `recruiter_requests` | `freelancer_id` | `freelancers(id)` | **`RESTRICT`** | `CASCADE` | Preserves invitation history, decline-reason feedback, and idempotency records. |
| `projects` | `invitation_id` | `recruiter_requests(id)` | **`RESTRICT`** | `CASCADE` | A confirmed invitation that started a project cannot be deleted; protects engagement history. |
| `projects` | `job_id`, `recruiter_id`, `freelancer_id` *(FK\*)* | `job_postings`, `recruiters`, `freelancers` | **`RESTRICT`** | `CASCADE` | Active and completed projects are core engagement and reputation records; neither the job nor participants can be hard-deleted. |
| `projects` | `(invitation_id, job_id, recruiter_id, freelancer_id)` *(guard)* | `recruiter_requests(...)` | **`RESTRICT`** | `CASCADE` | Composite guard guaranteeing the project's job, recruiter, and freelancer can never disagree with its confirmed invitation. |
| `conversations` | `invitation_id` | `recruiter_requests(id)` | **`RESTRICT`** | `CASCADE` | Prevents deleting an invitation tied to a live Cloud Firestore chat thread, avoiding orphaned NoSQL chats. |
| `conversations` | `recruiter_id`, `freelancer_id` *(FK\*)* | `recruiters`, `freelancers` | **`RESTRICT`** | `CASCADE` | Keeps PostgreSQL chat participants aligned with the Firestore chat document. |
| `conversations` | `(invitation_id, recruiter_id, freelancer_id)` *(guard)* | `recruiter_requests(...)` | **`RESTRICT`** | `CASCADE` | Composite guard guaranteeing chat participants always match the confirmed invitation. |
| `notifications` | `user_id` | `users(id)` | **`CASCADE`** | `CASCADE` | Notifications are personal inbox history; deleting an unused user cleans up their inbox automatically. |
| `device_tokens` | `user_id` | `users(id)` | **`CASCADE`** | `CASCADE` | Removes push tokens immediately if a user is deleted so notifications are never sent to orphaned devices. |
| `reviews` | `project_id` | `projects(id)` | **`RESTRICT`** | `CASCADE` | A project that has published reviews cannot be deleted, protecting reputation integrity. |
| `reviews` | `reviewer_id` | `users(id)` | **`RESTRICT`** | `CASCADE` | Part of the primary key (cannot be `NULL`) and deleting a reviewer must not wipe another user's earned ratings. |
| `reviews` | `reviewee_id` | `users(id)` | **`RESTRICT`** | `CASCADE` | Preserves historical rating records; accounts are suspended instead of erased. |
| `reports` | `reporter_id` | `users(id)` | **`SET NULL`** | `CASCADE` | Preserves abuse/moderation reports for admins even if the person who filed the report deletes their account. |
| `blocks` | `blocker_id` | `users(id)` | **`CASCADE`** | `CASCADE` | Block relationships only matter while both accounts exist; clean up automatically if the blocker is deleted. |
| `blocks` | `blocked_id` | `users(id)` | **`CASCADE`** | `CASCADE` | Same — no reason to keep a block targeting a deleted user. |

---

## 6. Verification

The full DDL in [`talentqueue_schema.sql`](talentqueue_schema.sql) and test suite in [`verify_schema.sql`](verify_schema.sql) were executed directly on PostgreSQL (18.3) with zero errors, confirming that all 18 tables, business rules (`BR-1`–`BR-12`), composite-FK anomaly guards, triggers, and `CASCADE` / `RESTRICT` / `SET NULL` paths behave exactly as described above.
