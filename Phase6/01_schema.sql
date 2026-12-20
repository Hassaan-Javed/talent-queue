-- =============================================================================
-- TalentQueue — Phase 6 Complete DDL Script (PostgreSQL 16+ / Verified on 18.3)
-- =============================================================================
-- Project:     TalentQueue (Freelancer–Recruiter Matchmaking Platform)
-- Deliverable: Phase 6 — Physical Database (Week 6)
-- Server:      db_lab_server (localhost:5432), database: talentqueue, schema: public
--
-- Features:
--   • 18 tables with explicit PRIMARY KEY, FOREIGN KEY (33 total, including 3
--     composite anomaly-guard FKs), UNIQUE (9 + 2 partial unique indexes),
--     NOT NULL, domain CHECK (37), and DEFAULT constraints.
--   • Plaintext demo passwords (users.password) — local lab/demo project only.
--   • 7 triggers enforcing EER role matching (BR-2), confirmed-handshake
--     preconditions, review participant checks, and derived-metric syncing.
--   • 22 performance indexes supporting matchmaking (<3 s) and feeds (<500 ms).
--   • Structure-only DDL (seed rows live in 02_sample_data.sql).
--   • Full COMMENT ON TABLE / COLUMN metadata driving data_dictionary.md.
--
-- Usage:
--   psql -v ON_ERROR_STOP=1 -d talentqueue -f Phase6/01_schema.sql
-- =============================================================================

BEGIN;

-- Ensure idempotent clean re-runs inside the target database
DROP TABLE IF EXISTS
    blocks,
    reports,
    reviews,
    device_tokens,
    notifications,
    conversations,
    projects,
    recruiter_requests,
    job_briefs,
    job_matches,
    scoring_config,
    job_skills,
    job_postings,
    freelancer_skills,
    skills,
    recruiters,
    freelancers,
    users
CASCADE;

DROP FUNCTION IF EXISTS fn_enforce_subtype_role() CASCADE;
DROP FUNCTION IF EXISTS fn_require_confirmed_invitation() CASCADE;
DROP FUNCTION IF EXISTS fn_validate_review_participants() CASCADE;
DROP FUNCTION IF EXISTS fn_sync_freelancer_rating() CASCADE;
DROP FUNCTION IF EXISTS fn_sync_freelancer_completed_projects() CASCADE;

-- =============================================================================
-- 1. CORE IDENTITY & EER SPECIALIZATION
-- =============================================================================

-- 1.1 users (Superclass / Strong Entity)
CREATE TABLE users (
    id           UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    email        VARCHAR(255) NOT NULL,
    password     VARCHAR(100) NOT NULL,
    role         VARCHAR(20)  NOT NULL,
    is_suspended BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_users_email        UNIQUE (email),
    CONSTRAINT chk_users_password_len CHECK (char_length(password) >= 8),  -- PRD AC-1.1
    CONSTRAINT chk_users_role        CHECK  (role IN ('freelancer', 'recruiter'))  -- BR-1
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
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- =============================================================================
-- 2. SKILLS TAXONOMY & FREELANCER SKILLS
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
-- 3. JOB POSTINGS & REQUIRED SKILLS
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
    experience_level  VARCHAR(20)   NULL,
    region_preference VARCHAR(80)   NULL,
    start_date        DATE          NULL,
    status            VARCHAR(20)   NOT NULL DEFAULT 'open',
    created_at        TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_job_postings_id_recruiter UNIQUE (id, recruiter_id),

    CONSTRAINT fk_job_postings_recruiter
        FOREIGN KEY (recruiter_id) REFERENCES recruiters (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT chk_job_postings_duration     CHECK (duration_weeks IS NULL OR duration_weeks BETWEEN 1 AND 104),
    CONSTRAINT chk_job_postings_budget_type  CHECK (budget_type IN ('fixed', 'hourly')),
    CONSTRAINT chk_job_postings_budget_range CHECK (budget_min >= 0 AND budget_max >= budget_min),  -- BR-4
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
-- 4. MATCHMAKING ENGINE
-- =============================================================================

-- 4.1 scoring_config (Strong Entity — Versioned Scoring Weights)
CREATE TABLE scoring_config (
    version    INTEGER     PRIMARY KEY,
    weights    JSONB       NOT NULL,
    is_active  BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_scoring_config_version CHECK (version > 0)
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

    CONSTRAINT chk_job_matches_score CHECK (score >= 0.0000 AND score <= 1.0000)  -- BR-5
);

-- =============================================================================
-- 5. BRIEFS, INVITATIONS & THREE-WAY HANDSHAKE
-- =============================================================================

-- 5.1 job_briefs (M:N Associative Weak Entity: Freelancer Proposals)
CREATE TABLE job_briefs (
    job_id              UUID          NOT NULL,
    freelancer_id       UUID          NOT NULL,
    brief_text          TEXT          NOT NULL,
    proposed_rate       NUMERIC(12,2) NULL,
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
    recruiter_id    UUID         NOT NULL,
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
    CONSTRAINT uq_recruiter_requests_quad        UNIQUE (id, job_id, recruiter_id, freelancer_id),
    CONSTRAINT uq_recruiter_requests_triple      UNIQUE (id, recruiter_id, freelancer_id),

    CONSTRAINT fk_recruiter_requests_job
        FOREIGN KEY (job_id) REFERENCES job_postings (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_recruiter_requests_recruiter
        FOREIGN KEY (recruiter_id) REFERENCES recruiters (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    -- Eliminates transitive FD (job_id -> recruiter_id) update anomaly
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

-- PRD §4.7: At most one live (pending/accepted/confirmed) or declined invitation per (job, freelancer)
CREATE UNIQUE INDEX uq_live_or_declined_invitation
    ON recruiter_requests (job_id, freelancer_id)
    WHERE status IN ('pending', 'accepted', 'confirmed', 'declined');

-- =============================================================================
-- 6. PROJECTS & CONVERSATIONS
-- =============================================================================

-- 6.1 projects (Strong Entity — Created upon CONFIRMED Handshake)
CREATE TABLE projects (
    id            UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    invitation_id UUID        NOT NULL,
    job_id        UUID        NOT NULL,
    recruiter_id  UUID        NOT NULL,
    freelancer_id UUID        NOT NULL,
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

    -- Eliminates cross-table update anomaly on propagated FK* columns
    CONSTRAINT fk_projects_invitation_quad
        FOREIGN KEY (invitation_id, job_id, recruiter_id, freelancer_id)
        REFERENCES recruiter_requests (id, job_id, recruiter_id, freelancer_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT chk_projects_status CHECK (status IN ('active', 'completed', 'cancelled')),
    CONSTRAINT chk_projects_dates  CHECK (end_date IS NULL OR end_date >= start_date)
);

-- 6.2 conversations (Strong Entity — Mirrors Cloud Firestore conversations/{id})
CREATE TABLE conversations (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    invitation_id   UUID        NOT NULL,
    recruiter_id    UUID        NOT NULL,
    freelancer_id   UUID        NOT NULL,
    message_count   INTEGER     NOT NULL DEFAULT 0,
    last_message_at TIMESTAMPTZ NULL,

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

    -- Eliminates cross-table update anomaly on propagated FK* columns
    CONSTRAINT fk_conversations_invitation_triple
        FOREIGN KEY (invitation_id, recruiter_id, freelancer_id)
        REFERENCES recruiter_requests (id, recruiter_id, freelancer_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT chk_conversations_msg_count CHECK (message_count >= 0)
);

-- =============================================================================
-- 7. NOTIFICATIONS, PUSH TOKENS, REVIEWS, MODERATION & BLOCKING
-- =============================================================================

-- 7.1 notifications (Existence-Dependent Entity with Surrogate PK)
CREATE TABLE notifications (
    id         UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    UUID        NOT NULL,
    type       VARCHAR(50) NOT NULL,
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
    )
);

-- 7.2 device_tokens (Normalized BCNF Push Token Registry)
CREATE TABLE device_tokens (
    fcm_token  TEXT        PRIMARY KEY,
    user_id    UUID        NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_device_tokens_user
        FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- 7.3 reviews (Weak / Associative Entity — Post-Project Feedback)
CREATE TABLE reviews (
    project_id  UUID        NOT NULL,
    reviewer_id UUID        NOT NULL,
    reviewee_id UUID        NOT NULL,
    rating      SMALLINT    NOT NULL,
    comment     TEXT        NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_reviews PRIMARY KEY (project_id, reviewer_id),  -- BR-10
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

-- 7.4 reports (Strong Entity with Polymorphic Target)
CREATE TABLE reports (
    id          UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    reporter_id UUID         NULL,
    target_type VARCHAR(20)  NOT NULL,
    target_id   VARCHAR(128) NOT NULL,
    reason      TEXT         NOT NULL,
    status      VARCHAR(20)  NOT NULL DEFAULT 'open',
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_reports_reporter
        FOREIGN KEY (reporter_id) REFERENCES users (id)
        ON DELETE SET NULL ON UPDATE CASCADE,

    CONSTRAINT chk_reports_target_type CHECK (target_type IN ('user', 'job_posting', 'message')),
    CONSTRAINT chk_reports_status      CHECK (status IN ('open', 'under_review', 'resolved', 'dismissed'))
);

-- 7.5 blocks (Recursive M:N Associative Weak Entity: users <-> users)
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
-- 8. DATABASE TRIGGERS (Business Rules & Derived Metric Sync)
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
        RETURN NEW;  -- Delegate to chk_reviews_no_self_review (BR-9)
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

-- =============================================================================
-- 9. PERFORMANCE INDEXES
-- =============================================================================

CREATE INDEX idx_freelancers_match_eligible
    ON freelancers (availability_status, profile_completeness, rating DESC)
    WHERE availability_status <> 'unavailable' AND profile_completeness >= 60;

CREATE INDEX idx_freelancer_skills_skill_id ON freelancer_skills (skill_id, freelancer_id);
CREATE INDEX idx_job_skills_skill_id        ON job_skills (skill_id, job_id);

CREATE INDEX idx_job_postings_open_feed     ON job_postings (created_at DESC) WHERE status = 'open';
CREATE INDEX idx_job_postings_recruiter_id  ON job_postings (recruiter_id, created_at DESC);

CREATE INDEX idx_job_matches_queue_rank     ON job_matches (job_id, score DESC, freelancer_id);
CREATE INDEX idx_job_matches_freelancer     ON job_matches (freelancer_id);

CREATE INDEX idx_job_briefs_job_active      ON job_briefs (job_id, created_at DESC) WHERE is_withdrawn = FALSE;
CREATE INDEX idx_job_briefs_freelancer      ON job_briefs (freelancer_id, created_at DESC);

CREATE INDEX idx_requests_recruiter_status  ON recruiter_requests (recruiter_id, status, created_at DESC);
CREATE INDEX idx_requests_freelancer_status ON recruiter_requests (freelancer_id, status, created_at DESC);
CREATE INDEX idx_requests_job_pending       ON recruiter_requests (job_id) WHERE status = 'pending';
CREATE INDEX idx_requests_expiry_scan       ON recruiter_requests (expires_at) WHERE status IN ('pending', 'accepted');

CREATE INDEX idx_projects_freelancer_status ON projects (freelancer_id, status);
CREATE INDEX idx_projects_recruiter_status  ON projects (recruiter_id, status);
CREATE INDEX idx_conversations_recruiter    ON conversations (recruiter_id, last_message_at DESC NULLS LAST);
CREATE INDEX idx_conversations_freelancer   ON conversations (freelancer_id, last_message_at DESC NULLS LAST);

CREATE INDEX idx_notifications_user_inbox   ON notifications (user_id, is_read, created_at DESC);
CREATE INDEX idx_device_tokens_user_id      ON device_tokens (user_id);
CREATE INDEX idx_reviews_reviewee_id        ON reviews (reviewee_id);
CREATE INDEX idx_reports_status_created     ON reports (status, created_at DESC);
CREATE INDEX idx_blocks_blocked_id          ON blocks (blocked_id);

-- =============================================================================
-- 10. DATA DICTIONARY METADATA COMMENTS (18 Tables, 120 Columns)
-- =============================================================================

-- 10.1 users
COMMENT ON TABLE  users              IS 'Core login and account table shared by both freelancers and recruiters (EER superclass).';
COMMENT ON COLUMN users.id           IS 'Unique surrogate identifier for the user account.';
COMMENT ON COLUMN users.email        IS 'Login email address; must be unique across all platform accounts.';
COMMENT ON COLUMN users.password     IS 'Plaintext demo password (minimum 8 characters); simplified for local lab demo use only.';
COMMENT ON COLUMN users.role         IS 'Account role governing UI interface and subtype table membership (freelancer or recruiter).';
COMMENT ON COLUMN users.is_suspended IS 'Admin moderation flag that soft-suspends the account and excludes it from matching without deleting history.';
COMMENT ON COLUMN users.created_at   IS 'Timestamp when the user account was created.';

-- 10.2 freelancers
COMMENT ON TABLE  freelancers                      IS 'Freelancer profile and matchmaking attributes; disjoint subtype of users where role = ''freelancer''.';
COMMENT ON COLUMN freelancers.id                   IS 'Primary key borrowed from users.id (1:1 subtype relationship).';
COMMENT ON COLUMN freelancers.name                 IS 'Freelancer full display name shown in the Talent Queue and profiles.';
COMMENT ON COLUMN freelancers.headline             IS 'Short professional tagline summarizing the freelancer''s specialty.';
COMMENT ON COLUMN freelancers.experience_years     IS 'Total years of professional experience (0 to 70).';
COMMENT ON COLUMN freelancers.experience_level     IS 'Self-classified seniority tier used for experience-fit scoring (junior, mid, or senior).';
COMMENT ON COLUMN freelancers.hourly_rate          IS 'Standard hourly billing rate in USD used for hourly-job budget and rate scoring.';
COMMENT ON COLUMN freelancers.avg_project_price    IS 'Typical fixed-price project fee in USD used for fixed-job budget scoring.';
COMMENT ON COLUMN freelancers.availability_status  IS 'Current hiring availability (available, partially_available, or unavailable; unavailable is excluded from queues).';
COMMENT ON COLUMN freelancers.weekly_hours         IS 'Hours per week the freelancer can commit to new projects (0 to 168).';
COMMENT ON COLUMN freelancers.available_from       IS 'Earliest date the freelancer is available to start a new engagement.';
COMMENT ON COLUMN freelancers.country_region       IS 'Country or region of residence used for region-fit matching.';
COMMENT ON COLUMN freelancers.time_zone            IS 'IANA time zone identifier (e.g., Asia/Karachi, Europe/London) for collaboration overlap.';
COMMENT ON COLUMN freelancers.rating               IS 'Cached average rating (0.00–5.00) computed automatically by trigger from received reviews.';
COMMENT ON COLUMN freelancers.completed_projects   IS 'Cached count of completed projects maintained automatically by trigger from projects.';
COMMENT ON COLUMN freelancers.profile_completeness IS 'Cached profile completeness percentage (0–100); profiles below 60 are excluded from matching.';

-- 10.3 recruiters
COMMENT ON TABLE  recruiters               IS 'Recruiter profile and organization details; disjoint subtype of users where role = ''recruiter''.';
COMMENT ON COLUMN recruiters.id            IS 'Primary key borrowed from users.id (1:1 subtype relationship).';
COMMENT ON COLUMN recruiters.name          IS 'Recruiter full display name shown on invitations and job postings.';
COMMENT ON COLUMN recruiters.company       IS 'Name of the recruiter''s company or startup.';
COMMENT ON COLUMN recruiters.job_title     IS 'Recruiter''s role within the organization (e.g., Founder, Engineering Manager).';
COMMENT ON COLUMN recruiters.contact_email IS 'Direct contact email shown to a freelancer when share_contact is enabled on a confirmed invitation.';
COMMENT ON COLUMN recruiters.contact_phone IS 'Direct contact phone number shown to a freelancer when share_contact is enabled on a confirmed invitation.';

-- 10.4 skills
COMMENT ON TABLE  skills          IS 'Master taxonomy of standardized skills used for freelancer profiles, job requirements, and matching.';
COMMENT ON COLUMN skills.id       IS 'Auto-incrementing integer identifier for the skill.';
COMMENT ON COLUMN skills.name     IS 'Unique standardized skill name (e.g., Kotlin, PostgreSQL, Figma).';
COMMENT ON COLUMN skills.category IS 'Broad discipline grouping (e.g., Mobile, Backend, Frontend, Database, Cloud/DevOps, Design, Data/AI, QA).';

-- 10.5 freelancer_skills
COMMENT ON TABLE  freelancer_skills               IS 'Associative table linking freelancers to the skills they possess with proficiency and experience.';
COMMENT ON COLUMN freelancer_skills.freelancer_id IS 'Freelancer possessing the skill.';
COMMENT ON COLUMN freelancer_skills.skill_id      IS 'Standardized skill from the master skills table.';
COMMENT ON COLUMN freelancer_skills.proficiency   IS 'Self-rated skill proficiency level on a 1 (beginner) to 5 (expert) scale.';
COMMENT ON COLUMN freelancer_skills.years         IS 'Years of hands-on experience using this specific skill (non-negative).';

-- 10.6 job_postings
COMMENT ON TABLE  job_postings                   IS 'Job opportunities published by recruiters defining project scope, budget, timeline, and matching criteria.';
COMMENT ON COLUMN job_postings.id                IS 'Unique identifier for the job posting.';
COMMENT ON COLUMN job_postings.recruiter_id      IS 'Recruiter who created and owns the job posting.';
COMMENT ON COLUMN job_postings.title             IS 'Concise job headline.';
COMMENT ON COLUMN job_postings.description       IS 'Detailed project scope and deliverables description.';
COMMENT ON COLUMN job_postings.duration_weeks    IS 'Expected project duration in weeks (1 to 104).';
COMMENT ON COLUMN job_postings.budget_type       IS 'Pricing model for the job (fixed or hourly).';
COMMENT ON COLUMN job_postings.budget_min        IS 'Minimum budget amount in the specified currency (non-negative).';
COMMENT ON COLUMN job_postings.budget_max        IS 'Maximum budget amount; must be greater than or equal to budget_min.';
COMMENT ON COLUMN job_postings.currency          IS 'ISO 4217 three-letter uppercase currency code (e.g., USD).';
COMMENT ON COLUMN job_postings.experience_level  IS 'Optional preferred freelancer seniority level (junior, mid, or senior).';
COMMENT ON COLUMN job_postings.region_preference IS 'Optional preferred country/region or remote scope (e.g., Anywhere, Pakistan).';
COMMENT ON COLUMN job_postings.start_date        IS 'Optional target project kickoff date.';
COMMENT ON COLUMN job_postings.status            IS 'Lifecycle state of the job posting (open, paused, closed, or filled).';
COMMENT ON COLUMN job_postings.created_at        IS 'Timestamp when the job posting was published.';

-- 10.7 job_skills
COMMENT ON TABLE  job_skills            IS 'Associative table listing the skills required by each job posting and their importance.';
COMMENT ON COLUMN job_skills.job_id     IS 'Job posting requiring the skill.';
COMMENT ON COLUMN job_skills.skill_id   IS 'Required skill from the master skills table.';
COMMENT ON COLUMN job_skills.importance IS 'Priority level for matching (must_have weighs double and hard-filters candidates; nice_to_have boosts rank).';

-- 10.8 scoring_config
COMMENT ON TABLE  scoring_config            IS 'Versioned matchmaking weight configurations allowing formula tuning without app releases.';
COMMENT ON COLUMN scoring_config.version    IS 'Strictly positive integer version number identifying a scoring formula configuration.';
COMMENT ON COLUMN scoring_config.weights    IS 'JSON object mapping each scoring component (skills_match, experience_fit, etc.) to its numeric weight.';
COMMENT ON COLUMN scoring_config.is_active  IS 'Indicates the single currently active configuration (enforced by partial unique index).';
COMMENT ON COLUMN scoring_config.created_at IS 'Timestamp when this scoring configuration version was registered.';

-- 10.9 job_matches
COMMENT ON TABLE  job_matches                  IS 'Materialized Talent Queue storing computed compatibility scores and component breakdowns per job-freelancer pair.';
COMMENT ON COLUMN job_matches.job_id           IS 'Job posting for which the match score was computed.';
COMMENT ON COLUMN job_matches.freelancer_id    IS 'Eligible freelancer ranked in the job''s Talent Queue.';
COMMENT ON COLUMN job_matches.formula_version  IS 'Immutable reference to the scoring_config version used to compute this score.';
COMMENT ON COLUMN job_matches.score            IS 'Weighted overall compatibility score normalized to [0.0000, 1.0000].';
COMMENT ON COLUMN job_matches.component_scores IS 'JSON object storing individual normalized sub-scores for explainability ("Why this match").';
COMMENT ON COLUMN job_matches.computed_at      IS 'Timestamp when this match row was last calculated.';

-- 10.10 job_briefs
COMMENT ON TABLE  job_briefs                     IS 'Freelancer-initiated expressions of interest (short pitches) submitted to open job postings.';
COMMENT ON COLUMN job_briefs.job_id              IS 'Target job posting the freelancer is pitching for.';
COMMENT ON COLUMN job_briefs.freelancer_id       IS 'Freelancer submitting the brief (at most one brief per job).';
COMMENT ON COLUMN job_briefs.brief_text          IS 'Short pitch message to the recruiter (strictly 50 to 500 characters).';
COMMENT ON COLUMN job_briefs.proposed_rate       IS 'Optional proposed fixed price or hourly rate offered by the freelancer.';
COMMENT ON COLUMN job_briefs.proposed_start_date IS 'Optional date the freelancer proposes to begin work.';
COMMENT ON COLUMN job_briefs.is_withdrawn        IS 'Flag indicating the freelancer withdrew their brief before receiving an invitation.';
COMMENT ON COLUMN job_briefs.created_at          IS 'Timestamp when the brief was submitted.';

-- 10.11 recruiter_requests
COMMENT ON TABLE  recruiter_requests                 IS 'Recruiter-sent invitations governing the three-way handshake state machine and audit trail.';
COMMENT ON COLUMN recruiter_requests.id              IS 'Unique surrogate identifier for the invitation record.';
COMMENT ON COLUMN recruiter_requests.job_id          IS 'Job posting associated with this invitation.';
COMMENT ON COLUMN recruiter_requests.recruiter_id    IS 'Denormalized FK matching job_postings.recruiter_id, guarded by composite FK fk_recruiter_requests_job_recruiter.';
COMMENT ON COLUMN recruiter_requests.freelancer_id   IS 'Freelancer receiving the invitation.';
COMMENT ON COLUMN recruiter_requests.status          IS 'Handshake state (pending, accepted, confirmed, declined, cancelled, or expired).';
COMMENT ON COLUMN recruiter_requests.source          IS 'Origin of the invitation (queue = Talent Queue, brief = interested freelancers list).';
COMMENT ON COLUMN recruiter_requests.match_score     IS 'Snapshot of the freelancer''s match score at the time the invitation was sent.';
COMMENT ON COLUMN recruiter_requests.decline_reason  IS 'Optional feedback explaining why the freelancer declined (used for matching analytics).';
COMMENT ON COLUMN recruiter_requests.share_contact   IS 'Whether the recruiter opted to share direct contact details upon final confirmation.';
COMMENT ON COLUMN recruiter_requests.idempotency_key IS 'Client-generated unique key preventing duplicate invitations during network retries (BR-7).';
COMMENT ON COLUMN recruiter_requests.created_at      IS 'Timestamp when the recruiter sent the invitation.';
COMMENT ON COLUMN recruiter_requests.responded_at    IS 'Timestamp when the freelancer accepted or declined (must be >= created_at).';
COMMENT ON COLUMN recruiter_requests.expires_at      IS 'Deadline for response or approval (72 hours after creation; must be > created_at).';

-- 10.12 projects
COMMENT ON TABLE  projects               IS 'Active, completed, or cancelled engagements created strictly from confirmed invitations (1:0..1).';
COMMENT ON COLUMN projects.id            IS 'Unique identifier for the project engagement.';
COMMENT ON COLUMN projects.invitation_id IS 'Unique reference to the confirmed recruiter_requests row that spawned this project (BR-8).';
COMMENT ON COLUMN projects.job_id        IS 'Denormalized job ID guaranteed to match the parent invitation via composite FK guard.';
COMMENT ON COLUMN projects.recruiter_id  IS 'Denormalized recruiter ID guaranteed to match the parent invitation via composite FK guard.';
COMMENT ON COLUMN projects.freelancer_id IS 'Denormalized freelancer ID guaranteed to match the parent invitation via composite FK guard.';
COMMENT ON COLUMN projects.status        IS 'Current engagement status (active, completed, or cancelled).';
COMMENT ON COLUMN projects.start_date    IS 'Date the project started (defaults to creation date).';
COMMENT ON COLUMN projects.end_date      IS 'Optional completion or cancellation date (must be >= start_date).';

-- 10.13 conversations
COMMENT ON TABLE  conversations                 IS 'Chat metadata mirroring Cloud Firestore conversations/{id} documents where messages are stored.';
COMMENT ON COLUMN conversations.id              IS 'Primary key UUID shared directly as the Cloud Firestore conversation document ID.';
COMMENT ON COLUMN conversations.invitation_id   IS 'Unique reference to the confirmed recruiter_requests row that unlocked chat (BR-8).';
COMMENT ON COLUMN conversations.recruiter_id    IS 'Denormalized recruiter participant ID guarded by composite FK.';
COMMENT ON COLUMN conversations.freelancer_id   IS 'Denormalized freelancer participant ID guarded by composite FK.';
COMMENT ON COLUMN conversations.message_count   IS 'Cached count of messages stored in the Firestore messages subcollection.';
COMMENT ON COLUMN conversations.last_message_at IS 'Cached timestamp of the most recent message in Firestore for sorting the chat list.';

-- 10.14 notifications
COMMENT ON TABLE  notifications            IS 'In-app notification history backing the notification centre alongside FCM data messages.';
COMMENT ON COLUMN notifications.id         IS 'Unique identifier for the notification entry.';
COMMENT ON COLUMN notifications.user_id    IS 'Recipient user account.';
COMMENT ON COLUMN notifications.type       IS 'Notification event code (one of the 8 PRD §7.4 event types).';
COMMENT ON COLUMN notifications.payload    IS 'JSON object carrying event metadata (entityId, jobId, title, body, etc.) for deep linking.';
COMMENT ON COLUMN notifications.is_read    IS 'Whether the user has viewed/dismissed this notification.';
COMMENT ON COLUMN notifications.created_at IS 'Timestamp when the notification event was recorded.';

-- 10.15 device_tokens
COMMENT ON TABLE  device_tokens            IS 'Normalized FCM push notification token registry (minimal PK = fcm_token for BCNF and shared-device re-login).';
COMMENT ON COLUMN device_tokens.fcm_token  IS 'Unique Firebase Cloud Messaging registration token identifying one app installation.';
COMMENT ON COLUMN device_tokens.user_id    IS 'User account currently signed in on the device holding this token.';
COMMENT ON COLUMN device_tokens.updated_at IS 'Timestamp when this token was registered or reassigned.';

-- 10.16 reviews
COMMENT ON TABLE  reviews             IS 'Post-project ratings and written feedback exchanged strictly between the two participants of a completed project.';
COMMENT ON COLUMN reviews.project_id  IS 'Completed project being reviewed.';
COMMENT ON COLUMN reviews.reviewer_id IS 'User submitting the review (recruiter or freelancer of the project).';
COMMENT ON COLUMN reviews.reviewee_id IS 'Other participant of the project receiving the review (cannot equal reviewer_id).';
COMMENT ON COLUMN reviews.rating      IS 'Numeric star rating from 1 (lowest) to 5 (highest).';
COMMENT ON COLUMN reviews.comment     IS 'Optional written review feedback.';
COMMENT ON COLUMN reviews.created_at  IS 'Timestamp when the review was submitted.';

-- 10.17 reports
COMMENT ON TABLE  reports             IS 'Moderation and abuse reports filed against users, job postings, or Cloud Firestore chat messages.';
COMMENT ON COLUMN reports.id          IS 'Unique identifier for the moderation report.';
COMMENT ON COLUMN reports.reporter_id IS 'User who filed the report; nullable and SET NULL on delete to preserve audit trails.';
COMMENT ON COLUMN reports.target_type IS 'Kind of reported resource (user, job_posting, or message).';
COMMENT ON COLUMN reports.target_id   IS 'Identifier of the reported resource (UUID string or Firestore message document ID).';
COMMENT ON COLUMN reports.reason      IS 'Explanation provided by the reporter describing the violation.';
COMMENT ON COLUMN reports.status      IS 'Admin triage status (open, under_review, resolved, or dismissed).';
COMMENT ON COLUMN reports.created_at  IS 'Timestamp when the report was submitted.';

-- 10.18 blocks
COMMENT ON TABLE  blocks            IS 'Directed pairs of users where one user has blocked another from matching, inviting, or messaging.';
COMMENT ON COLUMN blocks.blocker_id IS 'User who initiated the block.';
COMMENT ON COLUMN blocks.blocked_id IS 'User being blocked (cannot equal blocker_id).';
COMMENT ON COLUMN blocks.created_at IS 'Timestamp when the block was created.';

COMMIT;
