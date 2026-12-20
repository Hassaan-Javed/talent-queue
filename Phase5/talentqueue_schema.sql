-- =============================================================================
-- TalentQueue — Complete Relational Schema (PostgreSQL 16+)
-- =============================================================================
-- Project:     TalentQueue (Freelancer–Recruiter Matchmaking Platform)
-- Deliverable: Phase 5 — Relational Schema and Normalization (Week 5)
-- Sources:     Phase 1 (proposal.md), Phase 2 (TalentQueueprd.md v1.1),
--              Phase 3 (entity_list.md), Phase 4 (talent_matching_erd.drawio)
--
-- Scope:       18 PostgreSQL relations + 1 External Cloud Firestore store
--              (chat messages stored in Firestore; linked via conversations.id)
--
-- Key Engineering Highlights:
--   1. EER Disjoint Total Specialization (Option 8A): users -> freelancers /
--      recruiters enforced via role CHECK + BEFORE INSERT/UPDATE triggers (BR-2).
--   2. BCNF Normalization + Controlled Denormalization:
--      - device_tokens normalized to minimal PK (fcm_token) removing partial FD.
--      - Propagated FKs (FK*) in recruiter_requests, projects, and conversations
--        are guarded by composite FOREIGN KEY constraints so denormalized columns
--        can NEVER diverge from their source records (zero update anomalies).
--      - Derived/cached metrics (/rating, /completed_projects) are synchronized
--        automatically by AFTER triggers.
--   3. Complete Referential Integrity: Every FK specifies explicit ON DELETE
--      (CASCADE, RESTRICT, or SET NULL) and ON UPDATE actions aligned with
--      domain lifecycle and audit rules.
--   4. All Business Rules (BR-1 through BR-12 + PRD §4.7/§4.11/§4.12/§4.13)
--      enforced natively via CHECKs, UNIQUEs, partial indexes, triggers, & views.
-- =============================================================================

BEGIN;

-- pgcrypto provides gen_random_uuid() on PostgreSQL < 13 as well; built-in on 13+
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- =============================================================================
-- 1. CORE IDENTITY & EER SPECIALIZATION (Step 1 + Step 8A)
-- =============================================================================

-- 1.1 users (Superclass / Strong Entity)
CREATE TABLE users (
    id            UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    email         VARCHAR(255) NOT NULL,
    password_hash TEXT         NOT NULL,
    role          VARCHAR(20)  NOT NULL,
    is_suspended  BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_users_email         UNIQUE (email),
    CONSTRAINT chk_users_email_format CHECK  (length(trim(email)) > 3 AND position('@' IN email) > 1),
    CONSTRAINT chk_users_role         CHECK  (role IN ('freelancer', 'recruiter'))  -- BR-1
);

-- 1.2 freelancers (Subtype of users — Disjoint, Total Specialization)
CREATE TABLE freelancers (
    id                   UUID          PRIMARY KEY,
    name                 VARCHAR(120)  NOT NULL,
    headline             VARCHAR(160)  NULL,
    experience_years     SMALLINT      NOT NULL DEFAULT 0,
    experience_level     VARCHAR(20)   NOT NULL,
    hourly_rate          NUMERIC(10,2) NULL,
    avg_project_price    NUMERIC(12,2) NULL,
    availability_status  VARCHAR(20)   NOT NULL DEFAULT 'available',
    weekly_hours         SMALLINT      NULL,
    available_from       DATE          NULL,
    country_region       VARCHAR(80)   NOT NULL,
    time_zone            VARCHAR(64)   NOT NULL,
    rating               NUMERIC(3,2)  NOT NULL DEFAULT 0.00,   -- Derived/cached AVG(reviews.rating)
    completed_projects   INTEGER       NOT NULL DEFAULT 0,      -- Derived/cached COUNT(completed projects)
    profile_completeness SMALLINT      NOT NULL DEFAULT 0,      -- Derived/cached 0..100

    CONSTRAINT fk_freelancers_user
        FOREIGN KEY (id) REFERENCES users (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT chk_freelancers_exp_years    CHECK (experience_years BETWEEN 0 AND 70),
    CONSTRAINT chk_freelancers_exp_level    CHECK (experience_level IN ('junior', 'mid', 'senior')),
    CONSTRAINT chk_freelancers_hourly_rate  CHECK (hourly_rate IS NULL OR hourly_rate >= 0),
    CONSTRAINT chk_freelancers_avg_price    CHECK (avg_project_price IS NULL OR avg_project_price >= 0),
    CONSTRAINT chk_freelancers_availability CHECK (availability_status IN ('available', 'partially_available', 'unavailable')),
    CONSTRAINT chk_freelancers_weekly_hours CHECK (weekly_hours IS NULL OR weekly_hours BETWEEN 0 AND 168),
    CONSTRAINT chk_freelancers_rating       CHECK (rating >= 0.00 AND rating <= 5.00),
    CONSTRAINT chk_freelancers_completed    CHECK (completed_projects >= 0),
    CONSTRAINT chk_freelancers_completeness CHECK (profile_completeness BETWEEN 0 AND 100)
);

-- 1.3 recruiters (Subtype of users — Disjoint, Total Specialization)
CREATE TABLE recruiters (
    id            UUID         PRIMARY KEY,
    name          VARCHAR(120) NOT NULL,
    company       VARCHAR(150) NOT NULL,
    job_title     VARCHAR(120) NULL,
    contact_email VARCHAR(255) NULL,
    contact_phone VARCHAR(30)  NULL,

    CONSTRAINT fk_recruiters_user
        FOREIGN KEY (id) REFERENCES users (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT chk_recruiters_contact_email
        CHECK (contact_email IS NULL OR (length(trim(contact_email)) > 3 AND position('@' IN contact_email) > 1))
);

-- =============================================================================
-- 2. SKILLS TAXONOMY & FREELANCER SKILLS (Step 1 + Step 5 + Step 6)
-- =============================================================================

-- 2.1 skills (Master Taxonomy — Strong Entity)
CREATE TABLE skills (
    id       SERIAL      PRIMARY KEY,
    name     VARCHAR(80) NOT NULL,
    category VARCHAR(60) NOT NULL,

    CONSTRAINT uq_skills_name UNIQUE (name)
);

-- 2.2 freelancer_skills (M:N Associative Weak Entity: freelancers <-> skills)
CREATE TABLE freelancer_skills (
    freelancer_id UUID         NOT NULL,
    skill_id      INTEGER      NOT NULL,
    proficiency   SMALLINT     NOT NULL,
    years         NUMERIC(4,1) NOT NULL,

    CONSTRAINT pk_freelancer_skills PRIMARY KEY (freelancer_id, skill_id),

    CONSTRAINT fk_freelancer_skills_freelancer
        FOREIGN KEY (freelancer_id) REFERENCES freelancers (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_freelancer_skills_skill
        FOREIGN KEY (skill_id) REFERENCES skills (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT chk_freelancer_skills_proficiency CHECK (proficiency BETWEEN 1 AND 5),  -- BR-3
    CONSTRAINT chk_freelancer_skills_years       CHECK (years >= 0)                    -- BR-3
);

-- =============================================================================
-- 3. JOB POSTINGS & REQUIRED SKILLS (Step 1 + Step 4 + Step 5)
-- =============================================================================

-- 3.1 job_postings (Strong Entity)
CREATE TABLE job_postings (
    id                UUID          PRIMARY KEY DEFAULT gen_random_uuid(),
    recruiter_id      UUID          NOT NULL,
    title             VARCHAR(160)  NOT NULL,
    description       TEXT          NOT NULL,
    duration_weeks    SMALLINT      NULL,
    budget_type       VARCHAR(20)   NOT NULL,
    budget_min        NUMERIC(12,2) NOT NULL,
    budget_max        NUMERIC(12,2) NOT NULL,
    currency          CHAR(3)       NOT NULL DEFAULT 'USD',
    experience_level  VARCHAR(20)   NULL,      -- Reconciled nullable per PRD §4.5
    region_preference VARCHAR(80)   NULL,
    start_date        DATE          NULL,
    status            VARCHAR(20)   NOT NULL DEFAULT 'open',
    created_at        TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    -- Supporting unique pair enabling composite FK guard in recruiter_requests
    CONSTRAINT uq_job_postings_id_recruiter UNIQUE (id, recruiter_id),

    CONSTRAINT fk_job_postings_recruiter
        FOREIGN KEY (recruiter_id) REFERENCES recruiters (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT chk_job_postings_title        CHECK (char_length(trim(title)) >= 5),
    CONSTRAINT chk_job_postings_description  CHECK (char_length(trim(description)) >= 20),
    CONSTRAINT chk_job_postings_duration     CHECK (duration_weeks IS NULL OR duration_weeks BETWEEN 1 AND 104),
    CONSTRAINT chk_job_postings_budget_type  CHECK (budget_type IN ('fixed', 'hourly')),
    CONSTRAINT chk_job_postings_budget_range CHECK (budget_min >= 0 AND budget_max >= budget_min),  -- BR-4
    CONSTRAINT chk_job_postings_currency     CHECK (currency ~ '^[A-Z]{3}$'),
    CONSTRAINT chk_job_postings_exp_level    CHECK (experience_level IS NULL OR experience_level IN ('junior', 'mid', 'senior')),
    CONSTRAINT chk_job_postings_status       CHECK (status IN ('open', 'paused', 'closed', 'filled'))
);

-- 3.2 job_skills (M:N Associative Weak Entity: job_postings <-> skills)
CREATE TABLE job_skills (
    job_id     UUID        NOT NULL,
    skill_id   INTEGER     NOT NULL,
    importance VARCHAR(20) NOT NULL,

    CONSTRAINT pk_job_skills PRIMARY KEY (job_id, skill_id),

    CONSTRAINT fk_job_skills_job
        FOREIGN KEY (job_id) REFERENCES job_postings (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_job_skills_skill
        FOREIGN KEY (skill_id) REFERENCES skills (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT chk_job_skills_importance CHECK (importance IN ('must_have', 'nice_to_have'))
);

-- =============================================================================
-- 4. MATCHMAKING ENGINE (Step 1 + Step 4 + Step 5)
-- =============================================================================

-- 4.1 scoring_config (Strong Entity — Versioned Scoring Weights)
CREATE TABLE scoring_config (
    version    INTEGER     PRIMARY KEY,
    weights    JSONB       NOT NULL,
    is_active  BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_scoring_config_version      CHECK (version > 0),
    CONSTRAINT chk_scoring_config_weights_obj  CHECK (jsonb_typeof(weights) = 'object')
);

-- BR-6: Strictly at most one active scoring configuration version at any time
CREATE UNIQUE INDEX uq_active_scoring_config
    ON scoring_config (is_active)
    WHERE is_active = TRUE;

-- 4.2 job_matches (M:N Associative Weak Entity — Materialized Talent Queue)
CREATE TABLE job_matches (
    job_id           UUID         NOT NULL,
    freelancer_id    UUID         NOT NULL,
    formula_version  INTEGER      NOT NULL,
    score            NUMERIC(5,4) NOT NULL,
    component_scores JSONB        NOT NULL,
    computed_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_job_matches PRIMARY KEY (job_id, freelancer_id),

    CONSTRAINT fk_job_matches_job
        FOREIGN KEY (job_id) REFERENCES job_postings (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_job_matches_freelancer
        FOREIGN KEY (freelancer_id) REFERENCES freelancers (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_job_matches_formula_version
        FOREIGN KEY (formula_version) REFERENCES scoring_config (version)
        ON DELETE RESTRICT ON UPDATE RESTRICT,

    CONSTRAINT chk_job_matches_score          CHECK (score >= 0.0000 AND score <= 1.0000),  -- BR-5
    CONSTRAINT chk_job_matches_components_obj CHECK (jsonb_typeof(component_scores) = 'object')
);

-- =============================================================================
-- 5. BRIEFS, INVITATIONS & THREE-WAY HANDSHAKE (Step 1 + Step 3 + Step 4 + Step 5)
-- =============================================================================

-- 5.1 job_briefs (M:N Associative Weak Entity: Freelancer Proposals)
CREATE TABLE job_briefs (
    job_id              UUID          NOT NULL,
    freelancer_id       UUID          NOT NULL,
    brief_text          TEXT          NOT NULL,
    proposed_rate       NUMERIC(12,2) NULL,       -- NUMERIC(12,2) per Phase 4; nullable per PRD §4.9
    proposed_start_date DATE          NULL,
    is_withdrawn        BOOLEAN       NOT NULL DEFAULT FALSE,
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_job_briefs PRIMARY KEY (job_id, freelancer_id),  -- BR-10

    CONSTRAINT fk_job_briefs_job
        FOREIGN KEY (job_id) REFERENCES job_postings (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_job_briefs_freelancer
        FOREIGN KEY (freelancer_id) REFERENCES freelancers (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT chk_job_briefs_text_len CHECK (char_length(brief_text) BETWEEN 50 AND 500),
    CONSTRAINT chk_job_briefs_rate     CHECK (proposed_rate IS NULL OR proposed_rate >= 0)
);

-- 5.2 recruiter_requests (Reified Strong Entity — Invitation State Machine)
CREATE TABLE recruiter_requests (
    id              UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    job_id          UUID         NOT NULL,
    recruiter_id    UUID         NOT NULL,  -- Controlled denormalization guarded by fk_req_job_recruiter
    freelancer_id   UUID         NOT NULL,
    status          VARCHAR(20)  NOT NULL DEFAULT 'pending',
    source          VARCHAR(20)  NOT NULL,
    match_score     NUMERIC(5,4) NULL,
    decline_reason  TEXT         NULL,
    share_contact   BOOLEAN      NOT NULL DEFAULT FALSE,
    idempotency_key VARCHAR(128) NOT NULL,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    responded_at    TIMESTAMPTZ  NULL,
    expires_at      TIMESTAMPTZ  NOT NULL,

    CONSTRAINT uq_recruiter_requests_idempotency UNIQUE (idempotency_key),  -- BR-7

    -- Supporting unique tuples enabling composite FK guards in projects & conversations
    CONSTRAINT uq_recruiter_requests_quad   UNIQUE (id, job_id, recruiter_id, freelancer_id),
    CONSTRAINT uq_recruiter_requests_triple UNIQUE (id, recruiter_id, freelancer_id),

    CONSTRAINT fk_recruiter_requests_job
        FOREIGN KEY (job_id) REFERENCES job_postings (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_recruiter_requests_recruiter
        FOREIGN KEY (recruiter_id) REFERENCES recruiters (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    -- Eliminates transitive FD (job_id -> recruiter_id) update anomaly:
    CONSTRAINT fk_recruiter_requests_job_recruiter
        FOREIGN KEY (job_id, recruiter_id) REFERENCES job_postings (id, recruiter_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_recruiter_requests_freelancer
        FOREIGN KEY (freelancer_id) REFERENCES freelancers (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT chk_recruiter_requests_status
        CHECK (status IN ('pending', 'accepted', 'confirmed', 'declined', 'cancelled', 'expired')),
    CONSTRAINT chk_recruiter_requests_source
        CHECK (source IN ('queue', 'brief')),
    CONSTRAINT chk_recruiter_requests_match_score
        CHECK (match_score IS NULL OR (match_score >= 0.0000 AND match_score <= 1.0000)),
    CONSTRAINT chk_recruiter_requests_responded_at
        CHECK (responded_at IS NULL OR responded_at >= created_at),
    CONSTRAINT chk_recruiter_requests_expires_at
        CHECK (expires_at > created_at)  -- BR-12
);

-- PRD §4.7: At most one live (pending/accepted/confirmed) or declined invitation per (job, freelancer).
-- Expired or cancelled invitations may be re-sent as new rows.
CREATE UNIQUE INDEX uq_live_or_declined_invitation
    ON recruiter_requests (job_id, freelancer_id)
    WHERE status IN ('pending', 'accepted', 'confirmed', 'declined');

-- =============================================================================
-- 6. PROJECTS & CONVERSATIONS (Step 1 + Step 3 — 1:0..1 Post-Handshake Entities)
-- =============================================================================

-- 6.1 projects (Strong Entity — Created upon CONFIRMED Handshake)
CREATE TABLE projects (
    id            UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    invitation_id UUID        NOT NULL,
    job_id        UUID        NOT NULL,  -- FK* propagated from recruiter_requests
    recruiter_id  UUID        NOT NULL,  -- FK* propagated from recruiter_requests
    freelancer_id UUID        NOT NULL,  -- FK* propagated from recruiter_requests
    status        VARCHAR(20) NOT NULL DEFAULT 'active',
    start_date    DATE        NOT NULL DEFAULT CURRENT_DATE,
    end_date      DATE        NULL,

    CONSTRAINT uq_projects_invitation UNIQUE (invitation_id),  -- BR-8 (1:0..1)

    CONSTRAINT fk_projects_invitation
        FOREIGN KEY (invitation_id) REFERENCES recruiter_requests (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_projects_job
        FOREIGN KEY (job_id) REFERENCES job_postings (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_projects_recruiter
        FOREIGN KEY (recruiter_id) REFERENCES recruiters (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_projects_freelancer
        FOREIGN KEY (freelancer_id) REFERENCES freelancers (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    -- Eliminates cross-table update anomaly on all propagated FK* columns:
    CONSTRAINT fk_projects_invitation_quad
        FOREIGN KEY (invitation_id, job_id, recruiter_id, freelancer_id)
        REFERENCES recruiter_requests (id, job_id, recruiter_id, freelancer_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT chk_projects_status CHECK (status IN ('active', 'completed', 'cancelled')),
    CONSTRAINT chk_projects_dates  CHECK (end_date IS NULL OR end_date >= start_date)
);

-- 6.2 conversations (Strong Entity — Mirrors Cloud Firestore conversations/{id})
CREATE TABLE conversations (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),  -- Shared with Firestore document ID
    invitation_id   UUID        NOT NULL,
    recruiter_id    UUID        NOT NULL,  -- FK* propagated from recruiter_requests
    freelancer_id   UUID        NOT NULL,  -- FK* propagated from recruiter_requests
    message_count   INTEGER     NOT NULL DEFAULT 0,   -- Derived/cached from Firestore subcollection
    last_message_at TIMESTAMPTZ NULL,                 -- Derived/cached from Firestore subcollection

    CONSTRAINT uq_conversations_invitation UNIQUE (invitation_id),  -- BR-8 (1:0..1)

    CONSTRAINT fk_conversations_invitation
        FOREIGN KEY (invitation_id) REFERENCES recruiter_requests (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_conversations_recruiter
        FOREIGN KEY (recruiter_id) REFERENCES recruiters (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_conversations_freelancer
        FOREIGN KEY (freelancer_id) REFERENCES freelancers (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    -- Eliminates cross-table update anomaly on propagated FK* columns:
    CONSTRAINT fk_conversations_invitation_triple
        FOREIGN KEY (invitation_id, recruiter_id, freelancer_id)
        REFERENCES recruiter_requests (id, recruiter_id, freelancer_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT chk_conversations_msg_count CHECK (message_count >= 0)
);

-- =============================================================================
-- 7. NOTIFICATIONS, PUSH TOKENS, REVIEWS, MODERATION & BLOCKING
-- =============================================================================

-- 7.1 notifications (Existence-Dependent Entity with Surrogate PK — Step 1 + Step 4)
CREATE TABLE notifications (
    id         UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    UUID        NOT NULL,
    type       VARCHAR(50) NOT NULL,  -- Reconciled VARCHAR(50) per Phase 3
    payload    JSONB       NOT NULL,
    is_read    BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_notifications_user
        FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT chk_notifications_type CHECK (
        type IN (
            'INVITATION_RECEIVED',
            'INVITATION_ACCEPTED',
            'INVITATION_DECLINED',
            'INVITATION_CONFIRMED',
            'INVITATION_EXPIRED',
            'BRIEF_RECEIVED',
            'NEW_MESSAGE',
            'JOB_CLOSED'
        )
    ),
    CONSTRAINT chk_notifications_payload_obj CHECK (jsonb_typeof(payload) = 'object')
);

-- 7.2 device_tokens (Normalized Weak Entity / Multivalued Attribute — Step 2 + Step 6 + 2NF Fix)
-- Note: Phase 3/4 modeled PK(user_id, fcm_token) with UNIQUE(fcm_token), creating a
-- non-minimal superkey and partial FD (fcm_token -> updated_at). Normalized in Phase 5
-- to minimal PK(fcm_token) for strict BCNF and seamless shared-device re-login (PRD US-03).
CREATE TABLE device_tokens (
    fcm_token  TEXT        PRIMARY KEY,
    user_id    UUID        NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_device_tokens_user
        FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT chk_device_tokens_nonempty CHECK (length(trim(fcm_token)) > 0)
);

-- 7.3 reviews (Weak / Associative Entity — Step 2 + Step 4 + Step 7)
CREATE TABLE reviews (
    project_id  UUID        NOT NULL,
    reviewer_id UUID        NOT NULL,
    reviewee_id UUID        NOT NULL,
    rating      SMALLINT    NOT NULL,
    comment     TEXT        NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_reviews PRIMARY KEY (project_id, reviewer_id),  -- BR-10

    -- Alternate candidate key: each party can be reviewed at most once per project
    CONSTRAINT uq_reviews_project_reviewee UNIQUE (project_id, reviewee_id),

    CONSTRAINT fk_reviews_project
        FOREIGN KEY (project_id) REFERENCES projects (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_reviews_reviewer
        FOREIGN KEY (reviewer_id) REFERENCES users (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_reviews_reviewee
        FOREIGN KEY (reviewee_id) REFERENCES users (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT chk_reviews_no_self_review CHECK (reviewer_id <> reviewee_id),  -- BR-9
    CONSTRAINT chk_reviews_rating         CHECK (rating BETWEEN 1 AND 5)
);

-- 7.4 reports (Strong Entity with Polymorphic Target — Step 1 + Step 4)
-- Note: reporter_id refined to NULLABLE in Phase 5 to enable ON DELETE SET NULL,
-- preserving moderation audit history if a reporting user deletes their account.
CREATE TABLE reports (
    id          UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    reporter_id UUID         NULL,
    target_type VARCHAR(20)  NOT NULL,
    target_id   VARCHAR(128) NOT NULL,  -- VARCHAR(128) per Phase 3 to support Firestore message IDs & UUIDs
    reason      TEXT         NOT NULL,
    status      VARCHAR(20)  NOT NULL DEFAULT 'open',
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_reports_reporter
        FOREIGN KEY (reporter_id) REFERENCES users (id)
        ON DELETE SET NULL ON UPDATE CASCADE,

    CONSTRAINT chk_reports_target_type CHECK (target_type IN ('user', 'job_posting', 'message')),
    CONSTRAINT chk_reports_target_id   CHECK (length(trim(target_id)) > 0),
    CONSTRAINT chk_reports_reason      CHECK (length(trim(reason)) > 0),
    CONSTRAINT chk_reports_status      CHECK (status IN ('open', 'under_review', 'resolved', 'dismissed'))
);

-- 7.5 blocks (Recursive M:N Associative Weak Entity: users <-> users — Step 5)
CREATE TABLE blocks (
    blocker_id UUID        NOT NULL,
    blocked_id UUID        NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_blocks PRIMARY KEY (blocker_id, blocked_id),

    CONSTRAINT fk_blocks_blocker
        FOREIGN KEY (blocker_id) REFERENCES users (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_blocks_blocked
        FOREIGN KEY (blocked_id) REFERENCES users (id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT chk_blocks_no_self_block CHECK (blocker_id <> blocked_id)  -- BR-9
);

-- =============================================================================
-- 8. DATABASE TRIGGERS & VIEWS (Business Rules BR-2, BR-11 & Derived Sync)
-- =============================================================================

-- 8.1 BR-2: Enforce Disjoint Total Specialization Role Alignment
CREATE OR REPLACE FUNCTION fn_enforce_subtype_role()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    expected_role VARCHAR(20) := TG_ARGV[0];
    actual_role   VARCHAR(20);
BEGIN
    SELECT role INTO actual_role FROM users WHERE id = NEW.id;
    IF actual_role IS NULL THEN
        RAISE EXCEPTION 'Parent user % does not exist', NEW.id;
    END IF;
    IF actual_role <> expected_role THEN
        RAISE EXCEPTION 'BR-2 violation: user % has role %, cannot insert into %',
            NEW.id, actual_role, TG_TABLE_NAME;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_freelancers_check_role
    BEFORE INSERT OR UPDATE OF id ON freelancers
    FOR EACH ROW EXECUTE FUNCTION fn_enforce_subtype_role('freelancer');

CREATE TRIGGER trg_recruiters_check_role
    BEFORE INSERT OR UPDATE OF id ON recruiters
    FOR EACH ROW EXECUTE FUNCTION fn_enforce_subtype_role('recruiter');

-- Prevent mutating users.role once a subtype profile exists
CREATE OR REPLACE FUNCTION fn_prevent_user_role_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.role <> OLD.role THEN
        IF EXISTS (SELECT 1 FROM freelancers WHERE id = OLD.id)
           OR EXISTS (SELECT 1 FROM recruiters WHERE id = OLD.id) THEN
            RAISE EXCEPTION 'BR-2 violation: cannot change role of user % while a subtype profile exists', OLD.id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_users_prevent_role_mutation
    BEFORE UPDATE OF role ON users
    FOR EACH ROW EXECUTE FUNCTION fn_prevent_user_role_mutation();

-- 8.2 PRD §4.11 / §4.12: Projects & Conversations require CONFIRMED invitation
CREATE OR REPLACE FUNCTION fn_require_confirmed_invitation()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    inv_status VARCHAR(20);
BEGIN
    SELECT status INTO inv_status FROM recruiter_requests WHERE id = NEW.invitation_id;
    IF inv_status <> 'confirmed' THEN
        RAISE EXCEPTION 'Handshake rule violation: cannot create % for invitation % with status % (must be confirmed)',
            TG_TABLE_NAME, NEW.invitation_id, inv_status;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_projects_require_confirmed_invite
    BEFORE INSERT ON projects
    FOR EACH ROW EXECUTE FUNCTION fn_require_confirmed_invitation();

CREATE TRIGGER trg_conversations_require_confirmed_invite
    BEFORE INSERT ON conversations
    FOR EACH ROW EXECUTE FUNCTION fn_require_confirmed_invitation();

-- 8.3 PRD §4.13: Validate Review Participants & Project Completion
CREATE OR REPLACE FUNCTION fn_validate_review_participants()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    proj RECORD;
BEGIN
    IF NEW.reviewer_id = NEW.reviewee_id THEN
        -- Let the declarative CHECK constraint chk_reviews_no_self_review (BR-9) raise SQLSTATE 23514
        RETURN NEW;
    END IF;

    SELECT recruiter_id, freelancer_id, status INTO proj
    FROM projects WHERE id = NEW.project_id;

    IF proj.status <> 'completed' THEN
        RAISE EXCEPTION 'Review rule violation: project % is %, must be completed before reviewing',
            NEW.project_id, proj.status;
    END IF;

    IF NOT (
        (NEW.reviewer_id = proj.recruiter_id AND NEW.reviewee_id = proj.freelancer_id)
        OR
        (NEW.reviewer_id = proj.freelancer_id AND NEW.reviewee_id = proj.recruiter_id)
    ) THEN
        RAISE EXCEPTION 'Review rule violation: reviewer % and reviewee % must be the two participants of project %',
            NEW.reviewer_id, NEW.reviewee_id, NEW.project_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_reviews_validate_participants
    BEFORE INSERT OR UPDATE ON reviews
    FOR EACH ROW EXECUTE FUNCTION fn_validate_review_participants();

-- 8.4 Derived Attribute Sync: Maintain freelancers.rating from reviews
CREATE OR REPLACE FUNCTION fn_sync_freelancer_rating()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    target_uid UUID := COALESCE(NEW.reviewee_id, OLD.reviewee_id);
BEGIN
    UPDATE freelancers
    SET rating = COALESCE(
        (SELECT ROUND(AVG(rating)::NUMERIC, 2) FROM reviews WHERE reviewee_id = target_uid),
        0.00
    )
    WHERE id = target_uid;
    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_reviews_sync_freelancer_rating
    AFTER INSERT OR UPDATE OR DELETE ON reviews
    FOR EACH ROW EXECUTE FUNCTION fn_sync_freelancer_rating();

-- 8.5 Derived Attribute Sync: Maintain freelancers.completed_projects from projects
CREATE OR REPLACE FUNCTION fn_sync_freelancer_completed_projects()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    target_fid UUID := COALESCE(NEW.freelancer_id, OLD.freelancer_id);
BEGIN
    UPDATE freelancers
    SET completed_projects = (
        SELECT COUNT(*)::INTEGER
        FROM projects
        WHERE freelancer_id = target_fid AND status = 'completed'
    )
    WHERE id = target_fid;
    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_projects_sync_completed_projects
    AFTER INSERT OR UPDATE OF status OR DELETE ON projects
    FOR EACH ROW EXECUTE FUNCTION fn_sync_freelancer_completed_projects();

-- 8.6 BR-11: Restricted View Exposing Recruiter Contact Details ONLY After Confirmed Handshake
CREATE OR REPLACE VIEW v_confirmed_recruiter_contacts AS
SELECT
    rr.id            AS invitation_id,
    rr.job_id,
    rr.freelancer_id,
    rr.recruiter_id,
    r.name           AS recruiter_name,
    r.company        AS recruiter_company,
    r.job_title      AS recruiter_job_title,
    r.contact_email,
    r.contact_phone
FROM recruiter_requests rr
JOIN recruiters r ON r.id = rr.recruiter_id
WHERE rr.status = 'confirmed'
  AND rr.share_contact = TRUE;

-- =============================================================================
-- 9. PERFORMANCE INDEXES (Matchmaking <3s SLA, Feeds, Pagination & Lookups)
-- =============================================================================

-- Hard-filter index for matchmaking query (PRD §4.6, §6.6)
CREATE INDEX idx_freelancers_match_eligible
    ON freelancers (availability_status, profile_completeness, rating DESC)
    WHERE availability_status <> 'unavailable' AND profile_completeness >= 60;

-- Skill-overlap joins
CREATE INDEX idx_freelancer_skills_skill_id ON freelancer_skills (skill_id, freelancer_id);
CREATE INDEX idx_job_skills_skill_id        ON job_skills (skill_id, job_id);

-- Reverse-chronological job feed (PRD §4.8) & recruiter job list
CREATE INDEX idx_job_postings_open_feed     ON job_postings (created_at DESC) WHERE status = 'open';
CREATE INDEX idx_job_postings_recruiter_id  ON job_postings (recruiter_id, created_at DESC);

-- Ranked Talent Queue pagination (PRD §4.6, AC-5.5)
CREATE INDEX idx_job_matches_queue_rank     ON job_matches (job_id, score DESC, freelancer_id);
CREATE INDEX idx_job_matches_freelancer     ON job_matches (freelancer_id);

-- Active briefs list for recruiter
CREATE INDEX idx_job_briefs_job_active      ON job_briefs (job_id, created_at DESC) WHERE is_withdrawn = FALSE;
CREATE INDEX idx_job_briefs_freelancer      ON job_briefs (freelancer_id, created_at DESC);

-- Invitation tracking, expiry cron job (node-cron), and 20-pending cap checks
CREATE INDEX idx_requests_recruiter_status  ON recruiter_requests (recruiter_id, status, created_at DESC);
CREATE INDEX idx_requests_freelancer_status ON recruiter_requests (freelancer_id, status, created_at DESC);
CREATE INDEX idx_requests_job_pending       ON recruiter_requests (job_id) WHERE status = 'pending';
CREATE INDEX idx_requests_expiry_scan       ON recruiter_requests (expires_at) WHERE status IN ('pending', 'accepted');

-- Projects & Conversations lookups
CREATE INDEX idx_projects_freelancer_status ON projects (freelancer_id, status);
CREATE INDEX idx_projects_recruiter_status  ON projects (recruiter_id, status);
CREATE INDEX idx_conversations_recruiter    ON conversations (recruiter_id, last_message_at DESC NULLS LAST);
CREATE INDEX idx_conversations_freelancer   ON conversations (freelancer_id, last_message_at DESC NULLS LAST);

-- Notifications inbox, device push tokens, reviews, reports, blocks
CREATE INDEX idx_notifications_user_inbox   ON notifications (user_id, is_read, created_at DESC);
CREATE INDEX idx_device_tokens_user_id      ON device_tokens (user_id);
CREATE INDEX idx_reviews_reviewee_id        ON reviews (reviewee_id);
CREATE INDEX idx_reports_status_created     ON reports (status, created_at DESC);
CREATE INDEX idx_blocks_blocked_id          ON blocks (blocked_id);

-- =============================================================================
-- 10. INITIAL SEED: SCORING CONFIGURATION v1 (PRD §4.6)
-- =============================================================================

INSERT INTO scoring_config (version, weights, is_active)
VALUES (
    1,
    '{
        "skills_match": 0.35,
        "experience_fit": 0.15,
        "availability_fit": 0.15,
        "budget_fit": 0.15,
        "rate_fit": 0.10,
        "region_fit": 0.05,
        "reputation": 0.05
    }'::JSONB,
    TRUE
);

COMMIT;
