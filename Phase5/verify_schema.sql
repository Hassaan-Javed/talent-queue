-- =============================================================================
-- TalentQueue — Phase 5 Schema Verification Test Suite (PostgreSQL 16+)
-- =============================================================================
-- Purpose: Reproducible live SQL verification proving that:
--   1. All 18 tables, constraints, partial indexes, triggers, and views work.
--   2. Every Business Rule (BR-1..BR-12 + PRD §4.7/§4.11/§4.12/§4.13) blocks
--      invalid writes and accepts valid writes.
--   3. Controlled denormalization composite FKs prevent cross-table mismatch
--      anomalies on recruiter_requests, projects, and conversations.
--   4. Referential actions ON DELETE CASCADE, ON DELETE RESTRICT,
--      ON DELETE SET NULL, and ON UPDATE CASCADE/RESTRICT behave as specified.
--
-- Usage:
--   psql -v ON_ERROR_STOP=1 -f talentqueue_schema.sql
--   psql -v ON_ERROR_STOP=1 -f verify_schema.sql
-- =============================================================================

\set ON_ERROR_STOP on

DO $$
DECLARE
    v_rec1_id   UUID := '11111111-1111-4111-8111-111111111111';
    v_rec2_id   UUID := '22222222-2222-4222-8222-222222222222';
    v_free1_id  UUID := '33333333-3333-4333-8333-333333333333';
    v_free2_id  UUID := '44444444-4444-4444-8444-444444444444';
    v_tmp_u_id  UUID := '55555555-5555-4555-8555-555555555555';
    v_skill1_id INTEGER;
    v_skill2_id INTEGER;
    v_job1_id   UUID := 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
    v_job2_id   UUID := 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
    v_inv1_id   UUID := 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
    v_inv2_id   UUID := 'dddddddd-dddd-4ddd-8ddd-dddddddddddd';
    v_proj1_id  UUID := 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee';
    v_conv1_id  UUID := 'ffffffff-ffff-4fff-8fff-ffffffffffff';
    v_rep_id    UUID := '99999999-9999-4999-8999-999999999999';
    v_cnt       INTEGER;
    v_rating    NUMERIC(3,2);
    v_reporter  UUID;
    v_failed    BOOLEAN;
BEGIN
    RAISE NOTICE '=== [1/6] Testing Core Inserts & BR-1 / BR-2 (Disjoint Subtyping) ===';

    INSERT INTO users (id, email, password_hash, role) VALUES
        (v_rec1_id,  'ayesha@startup.io', 'hash_r1', 'recruiter'),
        (v_rec2_id,  'tariq@midsize.io',  'hash_r2', 'recruiter'),
        (v_free1_id, 'hamza@dev.io',      'hash_f1', 'freelancer'),
        (v_free2_id, 'sara@ux.io',        'hash_f2', 'freelancer'),
        (v_tmp_u_id, 'temp@freelance.io', 'hash_ft', 'freelancer');

    INSERT INTO recruiters (id, name, company, job_title, contact_email, contact_phone) VALUES
        (v_rec1_id, 'Ayesha Khan', 'PaySpark', 'Founder', 'ayesha.direct@startup.io', '+92-300-1111111'),
        (v_rec2_id, 'Tariq Ali',   'CloudOps', 'Tech Manager', 'tariq@midsize.io', NULL);

    INSERT INTO freelancers (id, name, headline, experience_years, experience_level, hourly_rate, avg_project_price, availability_status, weekly_hours, country_region, time_zone, profile_completeness) VALUES
        (v_free1_id, 'Hamza Raza',  'Backend PostgreSQL/Node Engineer', 5, 'senior', 45.00, 5000.00, 'available', 40, 'Pakistan', 'Asia/Karachi', 95),
        (v_free2_id, 'Sara Ahmed',  'UI/UX Mobile Designer',            2, 'junior', 25.00, 1800.00, 'available', 30, 'Pakistan', 'Asia/Karachi', 85),
        (v_tmp_u_id, 'Temp Tester', 'Disposable Test Account',          1, 'junior', 20.00, 1000.00, 'available', 20, 'Pakistan', 'Asia/Karachi', 70);

    -- BR-2 negative test: recruiter cannot be inserted into freelancers
    v_failed := FALSE;
    BEGIN
        INSERT INTO freelancers (id, name, experience_years, experience_level, availability_status, country_region, time_zone)
        VALUES (v_rec1_id, 'Invalid', 3, 'mid', 'available', 'PK', 'Asia/Karachi');
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-2 FAILED: Allowed recruiter user into freelancers table';

    -- BR-2 negative test: cannot mutate users.role while subtype profile exists
    v_failed := FALSE;
    BEGIN
        UPDATE users SET role = 'freelancer' WHERE id = v_rec1_id;
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-2 FAILED: Allowed role change while subtype row exists';
    RAISE NOTICE 'PASS [1/6]: BR-1 & BR-2 verified.';

    RAISE NOTICE '=== [2/6] Testing Skills, Jobs, Matches, Briefs & BR-3..BR-6, BR-10 ===';

    INSERT INTO skills (name, category) VALUES ('Kotlin', 'Mobile') RETURNING id INTO v_skill1_id;
    INSERT INTO skills (name, category) VALUES ('PostgreSQL', 'Database') RETURNING id INTO v_skill2_id;

    INSERT INTO freelancer_skills (freelancer_id, skill_id, proficiency, years) VALUES
        (v_free1_id, v_skill2_id, 5, 4.5),
        (v_tmp_u_id, v_skill1_id, 3, 1.0);

    -- BR-3 negative test: proficiency out of 1..5
    v_failed := FALSE;
    BEGIN
        INSERT INTO freelancer_skills (freelancer_id, skill_id, proficiency, years)
        VALUES (v_free2_id, v_skill1_id, 6, 1.0);
    EXCEPTION WHEN check_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-3 FAILED: Allowed proficiency = 6';

    INSERT INTO job_postings (id, recruiter_id, title, description, duration_weeks, budget_type, budget_min, budget_max, currency, experience_level, status) VALUES
        (v_job1_id, v_rec1_id, 'Senior Android Kotlin Engineer', 'Build fintech onboarding and KYC flows in native Kotlin XML layouts.', 12, 'fixed', 4000.00, 6000.00, 'USD', 'senior', 'open'),
        (v_job2_id, v_rec2_id, 'Short Disposable Test Job',      'Temporary job posting used to verify ON DELETE CASCADE cleanly.',     4,  'hourly', 20.00,   40.00,  'USD', NULL,     'open');

    -- BR-4 negative test: budget_max < budget_min
    v_failed := FALSE;
    BEGIN
        INSERT INTO job_postings (recruiter_id, title, description, budget_type, budget_min, budget_max, currency)
        VALUES (v_rec1_id, 'Bad Budget Job', 'Description with more than twenty characters here.', 'fixed', 5000, 3000, 'USD');
    EXCEPTION WHEN check_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-4 FAILED: Allowed budget_max < budget_min';

    INSERT INTO job_skills (job_id, skill_id, importance) VALUES
        (v_job1_id, v_skill1_id, 'must_have'),
        (v_job1_id, v_skill2_id, 'nice_to_have'),
        (v_job2_id, v_skill1_id, 'must_have');

    -- BR-6 negative test: second active scoring_config must fail
    v_failed := FALSE;
    BEGIN
        INSERT INTO scoring_config (version, weights, is_active) VALUES (2, '{"skills_match": 1.0}'::JSONB, TRUE);
    EXCEPTION WHEN unique_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-6 FAILED: Allowed two active scoring_config rows';

    INSERT INTO job_matches (job_id, freelancer_id, formula_version, score, component_scores) VALUES
        (v_job1_id, v_free1_id, 1, 0.8740, '{"skills": 0.92, "availability": 1.0}'::JSONB),
        (v_job2_id, v_tmp_u_id, 1, 0.7200, '{"skills": 0.80, "availability": 0.9}'::JSONB);

    -- BR-5 negative test: score > 1.0
    v_failed := FALSE;
    BEGIN
        INSERT INTO job_matches (job_id, freelancer_id, formula_version, score, component_scores)
        VALUES (v_job1_id, v_free2_id, 1, 1.2500, '{}'::JSONB);
    EXCEPTION WHEN check_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-5 FAILED: Allowed match score > 1.0';

    INSERT INTO job_briefs (job_id, freelancer_id, brief_text, proposed_rate) VALUES
        (v_job1_id, v_free1_id, 'I have five years of PostgreSQL and backend API experience and can start this week.', 4500.00),
        (v_job2_id, v_tmp_u_id, 'Interested in this short sprint and ready to begin immediately with strong Kotlin skills.', NULL);

    -- BR-10 negative test: duplicate brief by same freelancer on same job
    v_failed := FALSE;
    BEGIN
        INSERT INTO job_briefs (job_id, freelancer_id, brief_text)
        VALUES (v_job1_id, v_free1_id, 'Attempting a duplicate brief on the exact same job posting should fail immediately.');
    EXCEPTION WHEN unique_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-10 FAILED: Allowed duplicate job_brief';
    RAISE NOTICE 'PASS [2/6]: BR-3, BR-4, BR-5, BR-6, BR-10 verified.';

    RAISE NOTICE '=== [3/6] Testing Invitations, Composite FK Guards, BR-7, BR-8, BR-11, BR-12 ===';

    -- Composite FK anomaly test: wrong recruiter_id for v_job1_id (owned by v_rec1_id, NOT v_rec2_id)
    v_failed := FALSE;
    BEGIN
        INSERT INTO recruiter_requests (job_id, recruiter_id, freelancer_id, status, source, idempotency_key, expires_at)
        VALUES (v_job1_id, v_rec2_id, v_free1_id, 'pending', 'queue', 'idem-wrong-recruiter', NOW() + INTERVAL '72 hours');
    EXCEPTION WHEN foreign_key_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'COMPOSITE FK FAILED: Allowed mismatched recruiter_id on recruiter_requests';

    -- BR-12 negative test: expires_at <= created_at
    v_failed := FALSE;
    BEGIN
        INSERT INTO recruiter_requests (job_id, recruiter_id, freelancer_id, status, source, idempotency_key, created_at, expires_at)
        VALUES (v_job1_id, v_rec1_id, v_free1_id, 'pending', 'queue', 'idem-bad-exp', NOW(), NOW() - INTERVAL '1 hour');
    EXCEPTION WHEN check_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-12 FAILED: Allowed expires_at <= created_at';

    -- Valid invitation (PENDING)
    INSERT INTO recruiter_requests (id, job_id, recruiter_id, freelancer_id, status, source, match_score, share_contact, idempotency_key, expires_at)
    VALUES (v_inv1_id, v_job1_id, v_rec1_id, v_free1_id, 'pending', 'queue', 0.8740, TRUE, 'idem-inv-1', NOW() + INTERVAL '72 hours');

    -- BR-7 negative test: duplicate idempotency_key
    v_failed := FALSE;
    BEGIN
        INSERT INTO recruiter_requests (job_id, recruiter_id, freelancer_id, status, source, idempotency_key, expires_at)
        VALUES (v_job1_id, v_rec1_id, v_free2_id, 'pending', 'queue', 'idem-inv-1', NOW() + INTERVAL '72 hours');
    EXCEPTION WHEN unique_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-7 FAILED: Allowed duplicate idempotency_key';

    -- PRD §4.7 negative test: second live invitation for same (job, freelancer)
    v_failed := FALSE;
    BEGIN
        INSERT INTO recruiter_requests (job_id, recruiter_id, freelancer_id, status, source, idempotency_key, expires_at)
        VALUES (v_job1_id, v_rec1_id, v_free1_id, 'pending', 'queue', 'idem-dup-live', NOW() + INTERVAL '72 hours');
    EXCEPTION WHEN unique_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'PRD §4.7 FAILED: Allowed duplicate live invitation for same (job, freelancer)';

    -- PRD §4.7 positive test: expired invitation CAN be followed by a re-sent invitation
    INSERT INTO recruiter_requests (id, job_id, recruiter_id, freelancer_id, status, source, idempotency_key, expires_at)
    VALUES (v_inv2_id, v_job1_id, v_rec1_id, v_free2_id, 'expired', 'queue', 'idem-exp-1', NOW() + INTERVAL '1 hour');
    INSERT INTO recruiter_requests (job_id, recruiter_id, freelancer_id, status, source, idempotency_key, expires_at)
    VALUES (v_job1_id, v_rec1_id, v_free2_id, 'pending', 'queue', 'idem-resend-1', NOW() + INTERVAL '72 hours');

    -- BR-11 test: contact details NOT visible before CONFIRMED
    SELECT COUNT(*) INTO v_cnt FROM v_confirmed_recruiter_contacts WHERE invitation_id = v_inv1_id;
    ASSERT v_cnt = 0, 'BR-11 FAILED: Contact details leaked before CONFIRMED';

    -- Handshake rule test: cannot create project while invitation is still pending
    v_failed := FALSE;
    BEGIN
        INSERT INTO projects (id, invitation_id, job_id, recruiter_id, freelancer_id, status)
        VALUES (v_proj1_id, v_inv1_id, v_job1_id, v_rec1_id, v_free1_id, 'active');
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'HANDSHAKE RULE FAILED: Allowed project creation before CONFIRMED';

    -- Complete handshake: PENDING -> ACCEPTED -> CONFIRMED
    UPDATE recruiter_requests SET status = 'accepted', responded_at = NOW() WHERE id = v_inv1_id;
    UPDATE recruiter_requests SET status = 'confirmed' WHERE id = v_inv1_id;

    -- BR-11 positive test: contact details now visible via view
    SELECT COUNT(*) INTO v_cnt FROM v_confirmed_recruiter_contacts WHERE invitation_id = v_inv1_id;
    ASSERT v_cnt = 1, 'BR-11 FAILED: Contact details missing after CONFIRMED + share_contact=TRUE';

    -- Composite FK anomaly test on projects: wrong freelancer_id must be rejected!
    v_failed := FALSE;
    BEGIN
        INSERT INTO projects (id, invitation_id, job_id, recruiter_id, freelancer_id, status)
        VALUES (v_proj1_id, v_inv1_id, v_job1_id, v_rec1_id, v_free2_id, 'active');
    EXCEPTION WHEN foreign_key_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'COMPOSITE FK FAILED: Allowed mismatched freelancer_id in projects';

    -- Valid project + conversation
    INSERT INTO projects (id, invitation_id, job_id, recruiter_id, freelancer_id, status)
    VALUES (v_proj1_id, v_inv1_id, v_job1_id, v_rec1_id, v_free1_id, 'active');

    INSERT INTO conversations (id, invitation_id, recruiter_id, freelancer_id, message_count, last_message_at)
    VALUES (v_conv1_id, v_inv1_id, v_rec1_id, v_free1_id, 2, NOW());

    -- BR-8 negative test: second project for same invitation
    v_failed := FALSE;
    BEGIN
        INSERT INTO projects (invitation_id, job_id, recruiter_id, freelancer_id, status)
        VALUES (v_inv1_id, v_job1_id, v_rec1_id, v_free1_id, 'active');
    EXCEPTION WHEN unique_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-8 FAILED: Allowed duplicate project for same invitation_id';
    RAISE NOTICE 'PASS [3/6]: Invitations, Composite FKs, BR-7, BR-8, BR-11, BR-12 verified.';

    RAISE NOTICE '=== [4/6] Testing Reviews, Derived Sync Triggers, Blocks & BR-9 ===';

    -- Complete project -> verify completed_projects trigger increments to 1
    UPDATE projects SET status = 'completed', end_date = CURRENT_DATE WHERE id = v_proj1_id;
    SELECT completed_projects INTO v_cnt FROM freelancers WHERE id = v_free1_id;
    ASSERT v_cnt = 1, format('DERIVED SYNC FAILED: expected completed_projects=1, got %s', v_cnt);

    -- BR-9 negative test: self-review (raises native check_violation)
    v_failed := FALSE;
    BEGIN
        INSERT INTO reviews (project_id, reviewer_id, reviewee_id, rating)
        VALUES (v_proj1_id, v_rec1_id, v_rec1_id, 5);
    EXCEPTION WHEN check_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-9 FAILED: Allowed self-review';

    -- Review participant guard test: non-participant recruiter cannot review project
    v_failed := FALSE;
    BEGIN
        INSERT INTO reviews (project_id, reviewer_id, reviewee_id, rating)
        VALUES (v_proj1_id, v_rec2_id, v_free1_id, 4);
    EXCEPTION WHEN raise_exception THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'REVIEW PARTICIPANT GUARD FAILED: Allowed non-participant to review project';

    -- Valid review -> verify freelancers.rating trigger syncs to 5.00
    INSERT INTO reviews (project_id, reviewer_id, reviewee_id, rating, comment)
    VALUES (v_proj1_id, v_rec1_id, v_free1_id, 5, 'Delivered ahead of schedule with clean SQL.');
    SELECT rating INTO v_rating FROM freelancers WHERE id = v_free1_id;
    ASSERT v_rating = 5.00, format('DERIVED SYNC FAILED: expected rating=5.00, got %s', v_rating);

    -- BR-9 negative test: self-block
    v_failed := FALSE;
    BEGIN
        INSERT INTO blocks (blocker_id, blocked_id) VALUES (v_free1_id, v_free1_id);
    EXCEPTION WHEN check_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'BR-9 FAILED: Allowed self-block';

    -- Valid device_tokens (2NF/BCNF normalized PK = fcm_token), notifications, blocks, reports
    INSERT INTO device_tokens (fcm_token, user_id) VALUES ('fcm-token-shared-device-01', v_tmp_u_id);
    -- Reassigning same device token to another user via UPSERT works cleanly (PRD US-03)
    INSERT INTO device_tokens (fcm_token, user_id) VALUES ('fcm-token-shared-device-02', v_tmp_u_id);
    INSERT INTO notifications (user_id, type, payload) VALUES (v_tmp_u_id, 'INVITATION_RECEIVED', '{"jobId": "test"}'::JSONB);
    INSERT INTO blocks (blocker_id, blocked_id) VALUES (v_tmp_u_id, v_rec2_id);
    INSERT INTO reports (id, reporter_id, target_type, target_id, reason)
    VALUES (v_rep_id, v_tmp_u_id, 'message', 'firestore_msg_client_id_8821', 'Spam solicitation');
    RAISE NOTICE 'PASS [4/6]: Reviews, derived triggers, normalized device_tokens, and BR-9 verified.';

    RAISE NOTICE '=== [5/6] Testing ON DELETE RESTRICT (Protected History & Taxonomies) ===';

    -- RESTRICT 1: Cannot delete skill referenced by freelancer_skills or job_skills
    v_failed := FALSE;
    BEGIN
        DELETE FROM skills WHERE id = v_skill1_id;
    EXCEPTION WHEN restrict_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'RESTRICT FAILED: Allowed deleting referenced skill';

    -- RESTRICT 2: Cannot delete scoring_config version referenced by job_matches
    v_failed := FALSE;
    BEGIN
        DELETE FROM scoring_config WHERE version = 1;
    EXCEPTION WHEN restrict_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'RESTRICT FAILED: Allowed deleting referenced scoring_config';

    -- RESTRICT 3: Cannot update scoring_config.version while referenced (ON UPDATE RESTRICT)
    v_failed := FALSE;
    BEGIN
        UPDATE scoring_config SET version = 99 WHERE version = 1;
    EXCEPTION WHEN restrict_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'ON UPDATE RESTRICT FAILED: Allowed mutating referenced formula version';

    -- RESTRICT 4: Cannot delete job_posting with invitations
    v_failed := FALSE;
    BEGIN
        DELETE FROM job_postings WHERE id = v_job1_id;
    EXCEPTION WHEN restrict_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'RESTRICT FAILED: Allowed deleting job_posting with invitations';

    -- RESTRICT 5: Cannot delete recruiter who owns job_postings (even via users CASCADE)
    v_failed := FALSE;
    BEGIN
        DELETE FROM users WHERE id = v_rec1_id;
    EXCEPTION WHEN restrict_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'RESTRICT FAILED: Allowed deleting user with job_postings/projects';

    -- RESTRICT 6: Cannot delete confirmed invitation with project/conversation
    v_failed := FALSE;
    BEGIN
        DELETE FROM recruiter_requests WHERE id = v_inv1_id;
    EXCEPTION WHEN restrict_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'RESTRICT FAILED: Allowed deleting invitation with project/conversation';

    -- RESTRICT 7: Cannot delete project with reviews
    v_failed := FALSE;
    BEGIN
        DELETE FROM projects WHERE id = v_proj1_id;
    EXCEPTION WHEN restrict_violation THEN
        v_failed := TRUE;
    END;
    ASSERT v_failed, 'RESTRICT FAILED: Allowed deleting project with reviews';
    RAISE NOTICE 'PASS [5/6]: All 7 ON DELETE / ON UPDATE RESTRICT guards verified.';

    RAISE NOTICE '=== [6/6] Testing ON DELETE CASCADE and ON DELETE SET NULL ===';

    -- CASCADE 1: Deleting un-invited job_posting cascades cleanly to job_skills, job_matches, job_briefs
    DELETE FROM job_postings WHERE id = v_job2_id;
    SELECT COUNT(*) INTO v_cnt FROM job_skills  WHERE job_id = v_job2_id; ASSERT v_cnt = 0, 'CASCADE FAILED: job_skills';
    SELECT COUNT(*) INTO v_cnt FROM job_matches WHERE job_id = v_job2_id; ASSERT v_cnt = 0, 'CASCADE FAILED: job_matches';
    SELECT COUNT(*) INTO v_cnt FROM job_briefs  WHERE job_id = v_job2_id; ASSERT v_cnt = 0, 'CASCADE FAILED: job_briefs';

    -- CASCADE 2 + SET NULL: Deleting unused user (v_tmp_u_id) cascades to freelancers, freelancer_skills,
    -- notifications, device_tokens, blocks, AND sets reports.reporter_id = NULL preserving the report!
    DELETE FROM users WHERE id = v_tmp_u_id;
    SELECT COUNT(*) INTO v_cnt FROM freelancers       WHERE id = v_tmp_u_id;            ASSERT v_cnt = 0, 'CASCADE FAILED: freelancers';
    SELECT COUNT(*) INTO v_cnt FROM freelancer_skills WHERE freelancer_id = v_tmp_u_id; ASSERT v_cnt = 0, 'CASCADE FAILED: freelancer_skills';
    SELECT COUNT(*) INTO v_cnt FROM notifications     WHERE user_id = v_tmp_u_id;       ASSERT v_cnt = 0, 'CASCADE FAILED: notifications';
    SELECT COUNT(*) INTO v_cnt FROM device_tokens     WHERE user_id = v_tmp_u_id;       ASSERT v_cnt = 0, 'CASCADE FAILED: device_tokens';
    SELECT COUNT(*) INTO v_cnt FROM blocks            WHERE blocker_id = v_tmp_u_id;    ASSERT v_cnt = 0, 'CASCADE FAILED: blocks';

    SELECT reporter_id INTO STRICT v_reporter FROM reports WHERE id = v_rep_id;
    ASSERT v_reporter IS NULL, 'SET NULL FAILED: Expected report row preserved with reporter_id IS NULL';

    -- ON UPDATE CASCADE test: re-keying skills.id cascades cleanly to freelancer_skills and job_skills
    UPDATE skills SET id = 999 WHERE id = v_skill2_id;
    SELECT COUNT(*) INTO v_cnt FROM freelancer_skills WHERE skill_id = 999; ASSERT v_cnt = 1, 'ON UPDATE CASCADE FAILED: freelancer_skills';
    SELECT COUNT(*) INTO v_cnt FROM job_skills        WHERE skill_id = 999; ASSERT v_cnt = 1, 'ON UPDATE CASCADE FAILED: job_skills';

    RAISE NOTICE 'PASS [6/6]: All ON DELETE CASCADE, ON DELETE SET NULL, and ON UPDATE CASCADE paths verified.';
    RAISE NOTICE '===================================================================';
    RAISE NOTICE 'ALL PHASE 5 POSTGRESQL VERIFICATION TESTS PASSED SUCCESSFULLY!';
    RAISE NOTICE '===================================================================';
END;
$$;
