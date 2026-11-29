# TalentQueue – Product Requirements Document (PRD)

**Tagline:** Find professionals who will get it done for you!
**Document version:** 1.0 (Draft)
**Date:** 29 November 2026
**Platform:** Native Android (Kotlin + XML layouts)
**Status:** Draft for review

---

## 1. Executive Summary

### 1.1 Overview
TalentQueue is a recruiter-centric, mobile-first freelance matchmaking platform. Recruiters (founders and tech managers) post a requirement by entering the skills they need, project duration, a short project description and a budget. The platform instantly runs a scoring query over its freelancer database and returns a **queue** of freelancers ranked from most to least suitable. The recruiter invites the best fits; freelancers accept or decline; and once both sides confirm, contact details are shared or in-app chat is enabled.

Freelancers can also browse a feed of job postings and send a short brief (a pitch) to the recruiter, who sees all interested freelancers alongside their briefs.

### 1.2 Problem Statement
Founders and tech managers waste days sifting through bids on open marketplaces. Quality freelancers are buried under noise, and recruiters have no quick way to know who is both qualified and actually available at their budget.

### 1.3 Solution
Instant, score-based matching. Every freelancer receives a score between 0.0 and 1.0 for each job, computed from skills, experience, availability, pricing, rate, region and more. The recruiter sees a ranked queue, not a haystack.

### 1.4 Why "TalentQueue"
The core recruiter experience is a ranked queue of freelancers. The app is deliberately recruiter-centric.

### 1.5 Goals
1. Reduce the time from posting a job to sending the first invitation to under 2 minutes.
2. Deliver a ranked queue of matches within 3 seconds of job posting.
3. Achieve a high invitation acceptance rate through relevance-based matching.
4. Provide a simple, trusted three-way handshake before any contact details are shared.

### 1.6 Non-Goals (v1.0)
- In-app payments, escrow and invoicing.
- iOS and web clients.
- Video interviews and calls.
- Automated contract generation.
- Machine-learning-based ranking (v1.0 uses a weighted formula; ML is a later phase).

### 1.7 Scope Summary
| Area | In scope for v1.0 |
|---|---|
| Recruiter app interface | Job posting, ranked queue, invitations, interested-freelancer list, approval, chat |
| Freelancer app interface | Profile, job feed, invitations inbox, brief submission, accept/decline, chat |
| Matching | Weighted scoring formula (configurable, under construction) |
| Notifications | Push (FCM) and in-app notification centre |
| Messaging | One-to-one in-app chat after handshake (or contact sharing, configurable per recruiter approval) |

---

## 2. User Personas

### 2.1 Persona A – Ayesha, the Startup Founder (Recruiter)
- **Age / Role:** 32, founder of a 4-person SaaS startup.
- **Goals:** Find a reliable Android developer for a 3-month build without a lengthy hiring process.
- **Pain points:** Open marketplaces return hundreds of unsuitable bids; no time to screen; fixed budget.
- **Behaviour:** Uses her phone between meetings; wants decisions in minutes.
- **Success looks like:** Posts a job, sees the top 5 matches immediately, invites two, and starts chatting the same day.

### 2.2 Persona B – Tariq, the Tech Manager (Recruiter)
- **Age / Role:** 41, engineering manager at a mid-size company.
- **Goals:** Augment his team with specialists for short sprints (2–8 weeks).
- **Pain points:** Needs verified skills and availability alignment; compliance with department budgets.
- **Behaviour:** Posts multiple jobs; compares freelancers by score, rate and availability.
- **Success looks like:** Fills a sprint gap within a week with a freelancer whose availability matches his timeline.

### 2.3 Persona C – Hamza, the Specialist Freelancer
- **Age / Role:** 27, full-time freelance backend developer.
- **Goals:** Receive relevant, well-paying offers without cold bidding.
- **Pain points:** Wastes time on proposals to jobs that were never a fit; unclear budgets.
- **Behaviour:** Checks phone for notifications; wants to see budget and duration up front before accepting.
- **Success looks like:** Receives invitations that match his skills, reads the details, accepts in one tap.

### 2.4 Persona D – Sara, the Emerging Freelancer
- **Age / Role:** 23, junior UI/UX designer building her portfolio.
- **Goals:** Get first projects, grow her rating.
- **Pain points:** Lower visibility than senior freelancers; ranked below experienced candidates.
- **Behaviour:** Actively browses the job feed and sends short briefs to stand out.
- **Success looks like:** Her brief gets noticed and she is shortlisted despite a lower match score.

### 2.5 Persona E – Platform Admin (internal)
- **Role:** Operations team member.
- **Goals:** Monitor matching quality, manage reports and abuse, tune scoring weights.
- **Success looks like:** Can adjust weights and review flagged accounts without a code release.

---

## 3. User Stories

Priority key: **P0** = must have for MVP, **P1** = should have, **P2** = nice to have.

### 3.1 Authentication and Onboarding
| ID | As a... | I want to... | So that... | Priority |
|---|---|---|---|---|
| US-01 | New user | Sign up with email and password and choose a role (Recruiter or Freelancer) | I get the correct interface | P0 |
| US-02 | User | Log in and stay signed in securely | I don't re-enter credentials each time | P0 |
| US-03 | User | Reset my password via email | I can recover access | P0 |
| US-04 | Freelancer | Complete a profile with skills, experience, rate, availability and region | I can be matched accurately | P0 |
| US-05 | Recruiter | Create a profile with name, company and role | Freelancers can trust who is inviting them | P0 |

### 3.2 Recruiter Flow
| ID | As a... | I want to... | So that... | Priority |
|---|---|---|---|---|
| US-06 | Recruiter | Post a job by entering required skills, duration, short description and budget | The system can match freelancers | P0 |
| US-07 | Recruiter | See a queue of freelancers ranked from most to least suitable with their match score | I can pick the best fit quickly | P0 |
| US-08 | Recruiter | Open a freelancer's profile from the queue | I can review their details before inviting | P0 |
| US-09 | Recruiter | Send an invitation to a freelancer | They can consider my project | P0 |
| US-10 | Recruiter | See the status of each invitation (pending, accepted, declined, expired) | I know where each stands | P0 |
| US-11 | Recruiter | Approve a freelancer who accepted | The handshake completes and contact is enabled | P0 |
| US-12 | Recruiter | See the list of freelancers who sent a brief on my job | I can consider self-selected candidates | P0 |
| US-13 | Recruiter | Invite a freelancer from the interested list | I can convert interest into an offer | P1 |
| US-14 | Recruiter | Edit, pause, close or repost a job | I can manage my postings | P1 |
| US-15 | Recruiter | Filter and re-sort the queue (rate, availability, region) | I can refine the results | P1 |
| US-16 | Recruiter | Rate a freelancer after a project | Future matching improves | P2 |

### 3.3 Freelancer Flow
| ID | As a... | I want to... | So that... | Priority |
|---|---|---|---|---|
| US-17 | Freelancer | Receive a push notification when invited | I can respond promptly | P0 |
| US-18 | Freelancer | Read the project description, duration and budget of an invitation | I can make an informed decision | P0 |
| US-19 | Freelancer | Accept or decline an invitation | The recruiter knows my decision | P0 |
| US-20 | Freelancer | Scroll a feed of job postings | I can find work proactively | P0 |
| US-21 | Freelancer | Send a short brief on a job posting | I can pitch myself to the recruiter | P0 |
| US-22 | Freelancer | Withdraw a brief I sent | I can change my mind | P1 |
| US-23 | Freelancer | Filter the feed by skills, budget and duration | I see relevant jobs first | P1 |
| US-24 | Freelancer | Update my availability status | I only receive relevant invitations | P0 |
| US-25 | Freelancer | See a match indicator on jobs in my feed | I know which jobs suit me best | P2 |

### 3.4 Messaging and Notifications
| ID | As a... | I want to... | So that... | Priority |
|---|---|---|---|---|
| US-26 | Matched user | Chat in-app with the other party after the handshake | We can discuss details | P0 |
| US-27 | User | Receive notifications for invites, responses, approvals and messages | I never miss an update | P0 |
| US-28 | User | Report or block another user | I can stay safe | P1 |

### 3.5 Admin
| ID | As a... | I want to... | So that... | Priority |
|---|---|---|---|---|
| US-29 | Admin | Adjust scoring weights without an app release | I can tune match quality | P1 |
| US-30 | Admin | Review reports and suspend accounts | The platform stays trustworthy | P1 |

---

## 4. Feature Breakdown

### 4.1 Feature Map
| # | Feature | Interface | Priority |
|---|---|---|---|
| F1 | Authentication and role selection | Both | P0 |
| F2 | Freelancer profile management | Freelancer | P0 |
| F3 | Recruiter profile management | Recruiter | P0 |
| F4 | Job posting | Recruiter | P0 |
| F5 | Matchmaking engine and ranked queue | Recruiter | P0 |
| F6 | Invitations and three-way handshake | Both | P0 |
| F7 | Job feed | Freelancer | P0 |
| F8 | Briefs (expressions of interest) | Both | P0 |
| F9 | Notifications | Both | P0 |
| F10 | In-app messaging | Both | P0 |
| F11 | Project tracking (basic) | Both | P1 |
| F12 | Ratings and reviews | Both | P2 |
| F13 | Reports, blocking and admin tools | Both / Admin | P1 |

### 4.2 F1 – Authentication and Role Selection
- Email and password sign-up and login; JWT access token plus refresh token.
- Role chosen at sign-up (Recruiter or Freelancer); each role launches a separate interface (separate navigation graph and bottom navigation menu).
- Password reset by email link.
- Email verification before posting a job or accepting an invitation.

### 4.3 F2 – Freelancer Profile
Fields: full name, headline, bio, skills (each with proficiency and years), total years of experience, hourly rate, average project price, availability status and hours per week, available-from date, region/country, time zone, languages, portfolio links, profile photo.
- Profile completeness indicator; incomplete profiles (below 60%) are excluded from the queue.
- Availability can be toggled quickly from the home screen.

### 4.4 F3 – Recruiter Profile
Fields: full name, company name, role (founder / tech manager / other), company website, short bio, region, profile photo.

### 4.5 F4 – Job Posting
Inputs:
| Field | Rules |
|---|---|
| Title | Required, 5–100 characters |
| Required skills | Required, 1–10 skills chosen from the skills table; each may be marked "must-have" or "nice-to-have" |
| Project duration | Required, number of weeks (1–104) |
| Project description | Required, 20–1000 characters |
| Budget | Required, currency plus a minimum and maximum (or a fixed amount) |
| Budget type | Fixed price or hourly |
| Region preference | Optional (specific region or "anywhere") |
| Experience level | Optional (junior / mid / senior) |
| Start date | Optional |

On submit, the job is stored and the matching query runs immediately.

### 4.6 F5 – Matchmaking Engine and Ranked Queue
**Trigger:** run on job creation, on job edit (skills, budget, duration changed), and when a freelancer profile changes materially (a scheduled refresh keeps scores fresh).

**Output:** an ordered list of freelancers with a score from 0.0 to 1.0, stored in `job_matches` and shown to the recruiter in descending order.

**Scoring formula (v1.0, under construction):**

```
score = Σ (weight_i × component_i)      where each component_i ∈ [0.0, 1.0]
                                         and Σ weight_i = 1.0
```

| Component | Description | Initial weight |
|---|---|---|
| skills_match | Weighted overlap of required skills; must-have skills weigh double; proficiency considered | 0.35 |
| experience_fit | Years of experience and level versus the requested level | 0.15 |
| availability_fit | Availability status, hours per week and available-from date versus the project start and duration | 0.15 |
| budget_fit | Freelancer average project price versus the job budget | 0.15 |
| rate_fit | Hourly rate versus the job budget (hourly equivalent) | 0.10 |
| region_fit | Region and time-zone compatibility (if applicable) | 0.05 |
| reputation | Average rating and completed-project count | 0.05 |
| **Total** | | **1.00** |

**Rules:**
- **Hard filters** (exclude before scoring): availability status "unavailable", blocked users, suspended accounts, incomplete profiles, and zero overlap on must-have skills.
- Weights are stored in a `scoring_config` table so they can be tuned without an app release.
- The formula is versioned; each stored match records the `formula_version`.
- Ties are broken by higher reputation, then earlier profile activity.
- The database query should use indexes on skills and availability and return the top 100 results, paginated 20 at a time.

**Open items:** final weights, whether to add a cold-start boost for new freelancers, handling of missing data, and normalisation curves for budget and rate.

### 4.7 F6 – Invitations and Three-Way Handshake
**Flow:**
1. **Recruiter invites** a freelancer from the queue (or from the interested list). Status: `PENDING`.
2. **Freelancer is notified**, reads the project description, duration and budget, then **accepts** or **declines**.
3. **Recruiter sees** that the offer was accepted and **approves** (final confirmation).
4. **Handshake completes.** Depending on the recruiter's chosen option at approval, either the recruiter's contact details are shared with the freelancer **or** in-app messaging is enabled (the default in v1.0 is in-app messaging, with optional contact sharing).

**Invitation state machine:**
```
PENDING ──accept──► ACCEPTED ──recruiter approves──► CONFIRMED
   │                    │
   │                    └──recruiter rescinds──► CANCELLED
   ├──decline──► DECLINED
   ├──recruiter withdraws──► CANCELLED
   └──no response in 72h──► EXPIRED
```
ACCEPTED also expires to EXPIRED if the recruiter does not approve within 72 hours.

**Rules:**
- A recruiter can send at most 20 pending invitations per job at a time (configurable).
- A freelancer cannot hold more than one live invitation (pending, accepted or confirmed) for the same job, and a freelancer who declined a job cannot be re-invited to it. An expired or cancelled invitation may be re-sent.
- Freelancers who decline can optionally pick a reason (budget, schedule, skills, other); this feeds back into matching analytics.
- Contact details are never visible before status `CONFIRMED`.

### 4.8 F7 – Job Feed (Freelancer)
- Reverse-chronological feed of open jobs; cards show title, skills, budget, duration and posted time.
- Filters: skills, budget range, duration, region.
- Infinite scroll with pagination (20 per page); pull-to-refresh.
- Jobs the freelancer already applied to are marked.

### 4.9 F8 – Briefs
- A freelancer can send one brief per job: a short text (50–500 characters), optionally a proposed rate or price and a proposed start date.
- The recruiter sees a list of interested freelancers with their briefs and match scores, and can invite any of them.
- A freelancer can withdraw a brief before the recruiter invites them.

### 4.10 F9 – Notifications
- Push notifications through Firebase Cloud Messaging plus an in-app notification centre.
- Events: new invitation, invitation accepted or declined, approval, new brief, new message, invitation expiring soon, job closed.
- User-level preferences to mute categories.

### 4.11 F10 – In-App Messaging
- One-to-one text chat between a recruiter and a freelancer, enabled only after `CONFIRMED`.
- Real-time delivery over WebSocket with REST fallback; delivery and read receipts; message history.
- Basic abuse controls: report and block.
- Out of scope for v1.0: attachments and group chats.

### 4.12 F11 – Project Tracking (Basic)
- On confirmation, a project record is created with status `ACTIVE`; either party can mark it `COMPLETED` or `CANCELLED`.
- Used for reputation calculations and metrics.

### 4.13 F12 – Ratings and Reviews (P2)
- After completion, both parties can leave a 1–5 rating and a short review.

### 4.14 F13 – Reports, Blocking and Admin Tools
- Report a user, job or message with a reason.
- Admin dashboard (web, internal, post-MVP) for report review and weight tuning; in the MVP, these are done through secured admin API endpoints.

### 4.15 Screen Inventory (Android)
**Shared:** Splash, Onboarding, Login, Sign-up with role selection, Forgot password, Notifications, Chat list, Chat, Settings.

**Recruiter interface:** Home (my jobs), Post job (multi-step form), Job detail, **Talent Queue** (ranked list), Freelancer profile view, Invitations tracker, Interested freelancers (briefs) list, Approval dialog, Recruiter profile.

**Freelancer interface:** Home (job feed), Job detail, Send brief, Invitations inbox, Invitation detail (accept/decline), My briefs, Profile editor, Availability settings, My projects.

---

## 5. Acceptance Criteria

Format: Given / When / Then.

### 5.1 Authentication (F1)
- **AC-1.1** Given a new user on the sign-up screen, when they enter a valid email, a password of at least 8 characters containing a letter and a number, and choose a role, then an account is created and they land on the matching interface (Recruiter or Freelancer).
- **AC-1.2** Given an email that already exists, when a user signs up, then an inline error is shown and no duplicate account is created.
- **AC-1.3** Given valid credentials, when a user logs in, then a session is created and persists across app restarts until logout or token revocation.
- **AC-1.4** Given an unverified email, when the user tries to post a job or accept an invitation, then they are prompted to verify first.

### 5.2 Profiles (F2, F3)
- **AC-2.1** Given a freelancer profile, when they save, then required fields (name, at least 3 skills, hourly rate, availability, region) are validated and errors are shown inline.
- **AC-2.2** Given a freelancer with a profile completeness below 60%, when any matching runs, then they are excluded from queues and shown a prompt to complete their profile.
- **AC-2.3** Given a freelancer changes availability to "unavailable", when a new job is matched, then they do not appear in any queue.

### 5.3 Job Posting (F4)
- **AC-4.1** Given the post-job form, when any required field is missing or invalid (see 4.5), then submission is blocked and the specific field error is shown.
- **AC-4.2** Given a valid job, when the recruiter submits, then the job is saved with status `OPEN` and the user is taken to the Talent Queue for that job.
- **AC-4.3** Given a budget minimum greater than the maximum, when submitting, then an error is shown.
- **AC-4.4** Given a recruiter edits skills or budget on an open job, when they save, then the queue is recomputed and the new scores and the active `formula_version` are stored.

### 5.4 Matchmaking and Queue (F5)
- **AC-5.1** Given a posted job, when matching runs, then the queue is shown within 3 seconds for a database of up to 50,000 freelancers (95th percentile).
- **AC-5.2** Given the queue, then freelancers are sorted by score descending, every score is between 0.0 and 1.0, and each card displays name, headline, score, hourly rate, availability and top matching skills.
- **AC-5.3** Given a freelancer with none of the must-have skills, then they never appear in the queue.
- **AC-5.4** Given two freelancers with identical scores, then the one with the higher reputation ranks first.
- **AC-5.5** Given more than 20 matches, when the recruiter scrolls to the bottom, then the next page loads without duplicates.
- **AC-5.6** Given an admin changes weights in `scoring_config`, when the next match runs, then the new weights are used and the new `formula_version` is recorded.
- **AC-5.7** Given no freelancers match, then an empty state suggests broadening skills or budget.

### 5.5 Invitations and Handshake (F6)
- **AC-6.1** Given a freelancer in the queue, when the recruiter taps Invite and confirms, then an invitation with status `PENDING` is created and the freelancer receives a push notification within 10 seconds.
- **AC-6.2** Given an invitation, when the freelancer opens it, then the project description, duration, budget and recruiter's name and company are displayed, and Accept and Decline actions are available.
- **AC-6.3** Given the freelancer accepts, then the status becomes `ACCEPTED` and the recruiter is notified and sees an Approve action.
- **AC-6.4** Given the recruiter approves, then the status becomes `CONFIRMED`, a project record is created, and in-app chat is enabled (and contact details are shared if the recruiter selected that option).
- **AC-6.5** Given the freelancer declines, then the status becomes `DECLINED` and the recruiter is notified; the freelancer is shown as declined in the queue.
- **AC-6.6** Given an invitation stays `PENDING` for 72 hours without a freelancer response, or stays `ACCEPTED` for 72 hours without recruiter approval, then the status becomes `EXPIRED` and both parties are notified.
- **AC-6.7** Given a status other than `CONFIRMED`, then no contact details or chat are accessible to either party.
- **AC-6.8** Given a recruiter already has 20 pending invitations for a job, when they try to invite another, then an explanatory message is shown and no invitation is created.
- **AC-6.9** Given two actions race (for example, accept and withdraw at the same time), then the server resolves them with a single consistent final state.

### 5.6 Job Feed and Briefs (F7, F8)
- **AC-7.1** Given the feed, then only `OPEN` jobs are shown, newest first, 20 per page, and filters apply correctly.
- **AC-8.1** Given a job, when a freelancer submits a brief of 50–500 characters, then it is saved, the recruiter is notified, and the freelancer cannot submit a second brief for the same job.
- **AC-8.2** Given briefs on a job, when the recruiter opens the interested list, then each entry shows the freelancer, the brief text and the match score, sorted by score by default.
- **AC-8.3** Given a withdrawn brief, then it disappears from the recruiter's list.
- **AC-8.4** Given a job that is closed, then briefs can no longer be submitted.

### 5.7 Notifications and Messaging (F9, F10)
- **AC-9.1** Given a notification event, then a push is delivered and an entry is added to the notification centre; tapping the push deep-links to the relevant screen.
- **AC-10.1** Given a `CONFIRMED` match, when either user sends a message, then it is delivered in real time (under 2 seconds on a stable connection) and persisted.
- **AC-10.2** Given a blocked user, then messages from them are not delivered.
- **AC-10.3** Given the device is offline, when the user sends a message, then it is queued locally and sent on reconnection with correct ordering.

### 5.8 Non-Functional Acceptance
- **AC-NF1** Cold start under 2.5 seconds on a mid-range Android device.
- **AC-NF2** Supports Android 8.0 (API 26) and above.
- **AC-NF3** All network traffic uses TLS 1.2+; passwords are hashed with bcrypt or Argon2.
- **AC-NF4** Crash-free sessions are at least 99.5%.
- **AC-NF5** Screens support TalkBack, minimum touch targets of 48dp, and text scaling to 200%.
- **AC-NF6** Backend API p95 latency under 500 ms for non-matching endpoints.

---

## 6. Technical Architecture

### 6.1 Overview
```
┌──────────────────────────┐        HTTPS / WebSocket        ┌───────────────────────────┐
│  Android App (Kotlin)    │ ──────────────────────────────► │  API Gateway / Backend    │
│  - Recruiter interface   │ ◄────────────────────────────── │  (REST + WebSocket)       │
│  - Freelancer interface  │                                  │                           │
└────────────┬─────────────┘                                  │  - Auth service           │
             │ FCM push                                       │  - Job service            │
             ▼                                                │  - Matching service       │
   Firebase Cloud Messaging ◄──────────────────────────────── │  - Invitation service     │
                                                              │  - Chat service           │
                                                              │  - Notification service   │
                                                              └─────────────┬─────────────┘
                                                                            │
                                         ┌──────────────────┬───────────────┴───┐
                                         ▼                  ▼                   ▼
                                  PostgreSQL          Redis (cache,        Object storage
                                  (primary DB)        queues, presence)    (profile photos)
```

### 6.2 Android Client
| Concern | Choice |
|---|---|
| Language | Kotlin |
| UI | XML layouts with ViewBinding (no Jetpack Compose in v1.0) |
| Architecture | MVVM with Repository pattern and clean layering (UI → ViewModel → UseCase → Repository → Data source) |
| Navigation | Jetpack Navigation Component with two separate nav graphs (recruiter and freelancer) selected after login |
| Async | Kotlin Coroutines and Flow |
| Dependency injection | Hilt |
| Networking | Retrofit + OkHttp (with interceptors for auth and logging), Moshi or kotlinx.serialization |
| Real-time | OkHttp WebSocket for chat |
| Local storage | Room (cache of feed, queue, chats), DataStore (preferences, tokens in EncryptedSharedPreferences) |
| Pagination | Paging 3 |
| Images | Coil or Glide |
| Push | Firebase Cloud Messaging |
| Background work | WorkManager (retry of queued messages, token refresh) |
| Testing | JUnit, MockK, Turbine, Espresso, Robolectric |
| Min / target SDK | Min SDK 26 (Android 8.0); target the latest stable SDK |
| Build | Gradle (Kotlin DSL), multi-module optional: `app`, `core`, `feature-recruiter`, `feature-freelancer`, `feature-chat` |

**Role-based interfaces:** a single APK with two entry flows. After login, the user's role decides which navigation graph and bottom navigation menu to inflate. Shared modules (auth, chat, notifications, profile components) are reused.

### 6.3 Backend
| Concern | Choice (proposed; open to team preference) |
|---|---|
| Language / framework | Kotlin with Ktor or Spring Boot (keeps the stack consistent for an Android team) |
| API style | REST/JSON (versioned `/api/v1`), WebSocket for chat |
| Primary database | PostgreSQL 15+ |
| Cache / queues | Redis (rate limiting, presence, notification queue) |
| Auth | JWT access tokens (15 min) and rotating refresh tokens (30 days) |
| File storage | S3-compatible object storage |
| Push | FCM Admin SDK |
| Hosting | Containerised (Docker) on a managed cloud platform |
| CI/CD | GitHub Actions: build, test, lint, deploy to staging, manual promotion to production |
| Observability | Structured logging, Prometheus-compatible metrics, Sentry or Firebase Crashlytics (client) |

### 6.4 Matching Engine Design
- **Approach:** a specialised SQL query (or stored function) in PostgreSQL that applies hard filters first, then computes each component score and the weighted sum, and returns the top N.
- **Pipeline:**
  1. Hard-filter candidates using indexed columns (availability status, must-have skill overlap, blocked and suspended flags).
  2. Compute components in SQL: skill overlap using the `freelancer_skills` join with `job_skills`; experience, availability, budget, rate and region through scoring expressions.
  3. Apply weights read from `scoring_config`.
  4. Persist results to `job_matches (job_id, freelancer_id, score, component_scores JSONB, formula_version)`.
  5. Return paginated results sorted by `score DESC`.
- **Performance:** composite indexes, a GIN index on a skills array or the join table, optional materialised view of freelancer features, and a Redis cache for the top-N of hot jobs. Re-computation is event-driven plus a nightly refresh.
- **Explainability:** `component_scores` are stored so the app can show "Why this match" (for example, skills 92%, availability 100%).
- **Future:** move from a weighted formula to a learned ranking model using invitation-acceptance data; consider a dedicated search engine (such as OpenSearch) if scale demands.

### 6.5 API Endpoints (summary)
| Area | Endpoints |
|---|---|
| Auth | `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh`, `POST /auth/forgot-password` |
| Profiles | `GET/PUT /freelancers/me`, `GET /freelancers/{id}`, `GET/PUT /recruiters/me` |
| Skills | `GET /skills?query=` |
| Jobs | `POST /jobs`, `GET /jobs/{id}`, `PUT /jobs/{id}`, `POST /jobs/{id}/close`, `GET /jobs/mine` |
| Queue | `GET /jobs/{id}/matches?page=` |
| Feed | `GET /feed/jobs?filters=&page=` |
| Briefs | `POST /jobs/{id}/briefs`, `GET /jobs/{id}/briefs`, `DELETE /briefs/{id}` |
| Invitations | `POST /jobs/{id}/invitations`, `GET /invitations?role=`, `POST /invitations/{id}/accept`, `POST /invitations/{id}/decline`, `POST /invitations/{id}/approve`, `POST /invitations/{id}/cancel` |
| Chat | `GET /conversations`, `GET /conversations/{id}/messages`, `WS /ws/chat` |
| Notifications | `GET /notifications`, `POST /devices` (register FCM token), `PUT /notifications/preferences` |
| Reports | `POST /reports`, `POST /blocks` |

### 6.6 Security and Privacy
- TLS everywhere; certificate pinning on the Android client (optional, post-MVP).
- Tokens stored in EncryptedSharedPreferences; no secrets in the APK.
- Role-based authorisation enforced server-side on every endpoint.
- Contact details exposed only at invitation status `CONFIRMED`.
- Rate limiting on auth, invitation and messaging endpoints.
- Input validation and parameterised queries throughout.
- Compliance with applicable data protection laws; account deletion and data export on request.
- Audit log for admin actions.

### 6.7 Scalability and Reliability
- Stateless API instances behind a load balancer; horizontal scaling.
- PostgreSQL with a read replica for the feed and queue reads; daily backups with point-in-time recovery.
- Idempotency keys on invitation creation to prevent duplicates from retries.
- Graceful degradation: if the WebSocket is unavailable, chat falls back to polling.

---

## 7. Data Models and Schemas

### 7.1 Entity List
Core tables: `users`, `freelancers`, `recruiters`, `skills`, `freelancer_skills`, `job_postings`, `job_skills`, `job_matches`, `recruiter_requests` (invitations), `job_briefs`, `projects`, `conversations`, `messages`, `notifications`, `device_tokens`, `reviews`, `reports`, `blocks`, `scoring_config`.

### 7.2 Entity Relationships
```
users 1──1 freelancers          users 1──1 recruiters
freelancers M──N skills          (via freelancer_skills)
job_postings M──N skills         (via job_skills)
recruiters 1──N job_postings
job_postings 1──N job_matches N──1 freelancers
job_postings 1──N job_briefs N──1 freelancers
job_postings 1──N recruiter_requests N──1 freelancers
recruiter_requests 1──0..1 projects
recruiter_requests 1──0..1 conversations 1──N messages
```

### 7.3 PostgreSQL Schema (DDL)

```sql
-- Enums
CREATE TYPE user_role           AS ENUM ('RECRUITER', 'FREELANCER', 'ADMIN');
CREATE TYPE availability_status AS ENUM ('AVAILABLE', 'PARTIALLY_AVAILABLE', 'UNAVAILABLE');
CREATE TYPE budget_type         AS ENUM ('FIXED', 'HOURLY');
CREATE TYPE experience_level    AS ENUM ('JUNIOR', 'MID', 'SENIOR');
CREATE TYPE job_status          AS ENUM ('DRAFT', 'OPEN', 'PAUSED', 'FILLED', 'CLOSED');
CREATE TYPE invitation_status   AS ENUM ('PENDING', 'ACCEPTED', 'CONFIRMED', 'DECLINED', 'EXPIRED', 'CANCELLED');
CREATE TYPE project_status      AS ENUM ('ACTIVE', 'COMPLETED', 'CANCELLED');
CREATE TYPE skill_importance    AS ENUM ('MUST_HAVE', 'NICE_TO_HAVE');

-- Users
CREATE TABLE users (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email            VARCHAR(255) NOT NULL UNIQUE,
    password_hash    TEXT         NOT NULL,
    role             user_role    NOT NULL,
    email_verified   BOOLEAN      NOT NULL DEFAULT FALSE,
    is_suspended     BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    last_login_at    TIMESTAMPTZ
);

-- Freelancers
CREATE TABLE freelancers (
    id                     UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    full_name              VARCHAR(120) NOT NULL,
    headline               VARCHAR(160),
    bio                    TEXT,
    total_experience_years NUMERIC(4,1) NOT NULL DEFAULT 0 CHECK (total_experience_years >= 0),
    experience_level       experience_level,
    hourly_rate            NUMERIC(10,2) CHECK (hourly_rate >= 0),
    avg_project_price      NUMERIC(12,2) CHECK (avg_project_price >= 0),
    currency               CHAR(3)      NOT NULL DEFAULT 'USD',
    availability           availability_status NOT NULL DEFAULT 'AVAILABLE',
    weekly_hours           SMALLINT     CHECK (weekly_hours BETWEEN 0 AND 80),
    available_from         DATE,
    country_code           CHAR(2),
    region                 VARCHAR(80),
    timezone               VARCHAR(50),
    languages              TEXT[],
    portfolio_urls         TEXT[],
    photo_url              TEXT,
    rating_avg             NUMERIC(3,2) NOT NULL DEFAULT 0 CHECK (rating_avg BETWEEN 0 AND 5),
    rating_count           INTEGER      NOT NULL DEFAULT 0,
    completed_projects     INTEGER      NOT NULL DEFAULT 0,
    profile_completeness   SMALLINT     NOT NULL DEFAULT 0 CHECK (profile_completeness BETWEEN 0 AND 100),
    created_at             TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at             TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_freelancers_availability ON freelancers (availability, profile_completeness);
CREATE INDEX idx_freelancers_region       ON freelancers (country_code);

-- Recruiters
CREATE TABLE recruiters (
    id            UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    full_name     VARCHAR(120) NOT NULL,
    company_name  VARCHAR(160),
    job_title     VARCHAR(80),          -- e.g., Founder, Tech Manager
    company_url   TEXT,
    bio           TEXT,
    country_code  CHAR(2),
    photo_url     TEXT,
    phone         VARCHAR(30),          -- shared only after CONFIRMED if the recruiter opts in
    contact_email VARCHAR(255),         -- same rule as phone
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Skills
CREATE TABLE skills (
    id        SERIAL PRIMARY KEY,
    name      VARCHAR(80) NOT NULL UNIQUE,
    category  VARCHAR(60),
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE freelancer_skills (
    freelancer_id    UUID     NOT NULL REFERENCES freelancers(id) ON DELETE CASCADE,
    skill_id         INTEGER  NOT NULL REFERENCES skills(id),
    proficiency      SMALLINT NOT NULL CHECK (proficiency BETWEEN 1 AND 5),
    years_experience NUMERIC(4,1) NOT NULL DEFAULT 0,
    PRIMARY KEY (freelancer_id, skill_id)
);
CREATE INDEX idx_freelancer_skills_skill ON freelancer_skills (skill_id, freelancer_id);

-- Job postings
CREATE TABLE job_postings (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recruiter_id     UUID NOT NULL REFERENCES recruiters(id) ON DELETE CASCADE,
    title            VARCHAR(100) NOT NULL,
    description      TEXT NOT NULL CHECK (char_length(description) BETWEEN 20 AND 1000),
    duration_weeks   SMALLINT NOT NULL CHECK (duration_weeks BETWEEN 1 AND 104),
    budget_type      budget_type NOT NULL,
    budget_min       NUMERIC(12,2) NOT NULL CHECK (budget_min >= 0),
    budget_max       NUMERIC(12,2) NOT NULL,
    currency         CHAR(3) NOT NULL DEFAULT 'USD',
    experience_level experience_level,
    region_pref      VARCHAR(80),
    start_date       DATE,
    status           job_status NOT NULL DEFAULT 'OPEN',
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT chk_budget_range CHECK (budget_max >= budget_min)
);
CREATE INDEX idx_jobs_recruiter ON job_postings (recruiter_id, status);
CREATE INDEX idx_jobs_feed      ON job_postings (status, created_at DESC);

CREATE TABLE job_skills (
    job_id     UUID    NOT NULL REFERENCES job_postings(id) ON DELETE CASCADE,
    skill_id   INTEGER NOT NULL REFERENCES skills(id),
    importance skill_importance NOT NULL DEFAULT 'MUST_HAVE',
    PRIMARY KEY (job_id, skill_id)
);
CREATE INDEX idx_job_skills_skill ON job_skills (skill_id);

-- Match results (the Talent Queue)
CREATE TABLE job_matches (
    job_id             UUID NOT NULL REFERENCES job_postings(id) ON DELETE CASCADE,
    freelancer_id      UUID NOT NULL REFERENCES freelancers(id) ON DELETE CASCADE,
    score              NUMERIC(4,3) NOT NULL CHECK (score BETWEEN 0 AND 1),
    component_scores   JSONB NOT NULL,       -- {"skills":0.92,"experience":0.8,...}
    formula_version    INTEGER NOT NULL,
    computed_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (job_id, freelancer_id)
);
CREATE INDEX idx_job_matches_rank ON job_matches (job_id, score DESC);

-- Scoring configuration (weights are tunable without an app release)
CREATE TABLE scoring_config (
    version     INTEGER PRIMARY KEY,
    weights     JSONB NOT NULL,
    is_active   BOOLEAN NOT NULL DEFAULT FALSE,
    notes       TEXT,
    created_by  UUID REFERENCES users(id),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
-- Example weights:
-- {"skills":0.35,"experience":0.15,"availability":0.15,"budget":0.15,"rate":0.10,"region":0.05,"reputation":0.05}
CREATE UNIQUE INDEX uq_scoring_config_active ON scoring_config (is_active) WHERE is_active;

-- Invitations (recruiter_requests) and handshake
CREATE TABLE recruiter_requests (
    id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    job_id            UUID NOT NULL REFERENCES job_postings(id) ON DELETE CASCADE,
    recruiter_id      UUID NOT NULL REFERENCES recruiters(id),
    freelancer_id     UUID NOT NULL REFERENCES freelancers(id),
    status            invitation_status NOT NULL DEFAULT 'PENDING',
    source            VARCHAR(10) NOT NULL DEFAULT 'QUEUE' CHECK (source IN ('QUEUE','BRIEF')),
    match_score       NUMERIC(4,3),
    message           TEXT,
    decline_reason    VARCHAR(30),
    share_contact     BOOLEAN NOT NULL DEFAULT FALSE,
    idempotency_key   VARCHAR(64),
    sent_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    responded_at      TIMESTAMPTZ,
    confirmed_at      TIMESTAMPTZ,
    expires_at        TIMESTAMPTZ NOT NULL,
    UNIQUE (idempotency_key)
);
-- One live (or declined) invitation per freelancer per job; EXPIRED and CANCELLED may be re-sent
CREATE UNIQUE INDEX uq_active_invitation
    ON recruiter_requests (job_id, freelancer_id)
    WHERE status IN ('PENDING','ACCEPTED','CONFIRMED','DECLINED');
CREATE INDEX idx_requests_freelancer ON recruiter_requests (freelancer_id, status);
CREATE INDEX idx_requests_recruiter  ON recruiter_requests (recruiter_id, status);
CREATE INDEX idx_requests_expiry     ON recruiter_requests (expires_at) WHERE status IN ('PENDING','ACCEPTED');

-- Briefs (freelancer-initiated interest)
CREATE TABLE job_briefs (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    job_id           UUID NOT NULL REFERENCES job_postings(id) ON DELETE CASCADE,
    freelancer_id    UUID NOT NULL REFERENCES freelancers(id) ON DELETE CASCADE,
    brief_text       TEXT NOT NULL CHECK (char_length(brief_text) BETWEEN 50 AND 500),
    proposed_rate    NUMERIC(10,2),
    proposed_start   DATE,
    is_withdrawn     BOOLEAN NOT NULL DEFAULT FALSE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (job_id, freelancer_id)
);
CREATE INDEX idx_briefs_job ON job_briefs (job_id) WHERE NOT is_withdrawn;

-- Projects (created on CONFIRMED)
CREATE TABLE projects (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    request_id       UUID NOT NULL UNIQUE REFERENCES recruiter_requests(id),
    job_id           UUID NOT NULL REFERENCES job_postings(id),
    recruiter_id     UUID NOT NULL REFERENCES recruiters(id),
    freelancer_id    UUID NOT NULL REFERENCES freelancers(id),
    status           project_status NOT NULL DEFAULT 'ACTIVE',
    started_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    ended_at         TIMESTAMPTZ
);

-- Messaging (enabled only after CONFIRMED)
CREATE TABLE conversations (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    request_id       UUID NOT NULL UNIQUE REFERENCES recruiter_requests(id),
    recruiter_id     UUID NOT NULL REFERENCES recruiters(id),
    freelancer_id    UUID NOT NULL REFERENCES freelancers(id),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE messages (
    id               BIGSERIAL PRIMARY KEY,
    conversation_id  UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    sender_id        UUID NOT NULL REFERENCES users(id),
    body             TEXT NOT NULL CHECK (char_length(body) <= 4000),
    client_msg_id    UUID NOT NULL,           -- for de-duplication on retry
    sent_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    delivered_at     TIMESTAMPTZ,
    read_at          TIMESTAMPTZ,
    UNIQUE (conversation_id, client_msg_id)
);
CREATE INDEX idx_messages_conv ON messages (conversation_id, sent_at DESC);

-- Notifications and devices
CREATE TABLE notifications (
    id          BIGSERIAL PRIMARY KEY,
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    type        VARCHAR(40) NOT NULL,
    payload     JSONB NOT NULL,
    is_read     BOOLEAN NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_notifications_user ON notifications (user_id, is_read, created_at DESC);

CREATE TABLE device_tokens (
    id          BIGSERIAL PRIMARY KEY,
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    fcm_token   TEXT NOT NULL UNIQUE,
    platform    VARCHAR(10) NOT NULL DEFAULT 'ANDROID',
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Reviews, reports, blocks
CREATE TABLE reviews (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id    UUID NOT NULL REFERENCES projects(id),
    reviewer_id   UUID NOT NULL REFERENCES users(id),
    reviewee_id   UUID NOT NULL REFERENCES users(id),
    rating        SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment       TEXT,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (project_id, reviewer_id)
);

CREATE TABLE reports (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reporter_id   UUID NOT NULL REFERENCES users(id),
    target_type   VARCHAR(20) NOT NULL CHECK (target_type IN ('USER','JOB','MESSAGE')),
    target_id     TEXT NOT NULL,
    reason        VARCHAR(40) NOT NULL,
    details       TEXT,
    status        VARCHAR(20) NOT NULL DEFAULT 'OPEN',
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE blocks (
    blocker_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    blocked_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (blocker_id, blocked_id)
);
```

### 7.4 Matching Query (illustrative sketch)
The final formula is under construction. This sketch shows the intended shape: hard filters, per-component scores, then a weighted sum.

```sql
-- :job_id is the posted job; weights come from the active scoring_config row
WITH cfg AS (
    SELECT version, weights FROM scoring_config WHERE is_active
),
job AS (
    SELECT * FROM job_postings WHERE id = :job_id
),
required AS (
    SELECT skill_id,
           CASE WHEN importance = 'MUST_HAVE' THEN 2.0 ELSE 1.0 END AS w
    FROM job_skills WHERE job_id = :job_id
),
candidates AS (
    SELECT f.*
    FROM freelancers f
    JOIN users u ON u.id = f.id
    WHERE f.availability <> 'UNAVAILABLE'
      AND f.profile_completeness >= 60
      AND NOT u.is_suspended
      -- must-have skill overlap (hard filter)
      AND EXISTS (
          SELECT 1 FROM freelancer_skills fs
          JOIN job_skills js ON js.skill_id = fs.skill_id AND js.job_id = :job_id
          WHERE fs.freelancer_id = f.id AND js.importance = 'MUST_HAVE'
      )
      -- blocked pairs excluded
      AND NOT EXISTS (
          SELECT 1 FROM blocks b
          WHERE (b.blocker_id = f.id AND b.blocked_id = (SELECT recruiter_id FROM job))
             OR (b.blocker_id = (SELECT recruiter_id FROM job) AND b.blocked_id = f.id)
      )
),
scored AS (
    SELECT
        c.id AS freelancer_id,
        -- skills_match: weighted share of required skills the freelancer has
        COALESCE((
            SELECT SUM(r.w * (fs.proficiency / 5.0))
            FROM required r
            JOIN freelancer_skills fs ON fs.skill_id = r.skill_id AND fs.freelancer_id = c.id
        ) / NULLIF((SELECT SUM(w) FROM required), 0), 0)                    AS skills,
        -- experience, availability, budget, rate, region, reputation: placeholder expressions
        LEAST(c.total_experience_years / 10.0, 1.0)                         AS experience,
        CASE c.availability WHEN 'AVAILABLE' THEN 1.0 ELSE 0.5 END          AS availability,
        CASE WHEN c.avg_project_price IS NULL THEN 0.5
             WHEN c.avg_project_price <= (SELECT budget_max FROM job) THEN 1.0
             ELSE GREATEST(0, 1 - (c.avg_project_price - (SELECT budget_max FROM job))
                                   / NULLIF((SELECT budget_max FROM job), 0)) END AS budget,
        0.5                                                                 AS rate,      -- TODO
        CASE WHEN (SELECT region_pref FROM job) IS NULL
               OR c.region = (SELECT region_pref FROM job) THEN 1.0 ELSE 0.3 END AS region,
        LEAST(c.rating_avg / 5.0, 1.0)                                      AS reputation
    FROM candidates c
)
SELECT s.freelancer_id,
       ROUND((
           s.skills       * (cfg.weights->>'skills')::numeric +
           s.experience   * (cfg.weights->>'experience')::numeric +
           s.availability * (cfg.weights->>'availability')::numeric +
           s.budget       * (cfg.weights->>'budget')::numeric +
           s.rate         * (cfg.weights->>'rate')::numeric +
           s.region       * (cfg.weights->>'region')::numeric +
           s.reputation   * (cfg.weights->>'reputation')::numeric
       ), 3) AS score,
       cfg.version AS formula_version
FROM scored s CROSS JOIN cfg
ORDER BY score DESC, s.reputation DESC   -- tie-break by reputation (see 4.6)
LIMIT 100;
-- Note: the budget component above compares avg_project_price to budget_max, which suits FIXED jobs;
-- HOURLY jobs should compare hourly_rate instead (to be finalised with the formula).
```

### 7.5 Android Local Models (Room, summary)
| Entity | Key fields |
|---|---|
| `JobEntity` | id, title, description, durationWeeks, budgetMin, budgetMax, status, cachedAt |
| `MatchEntity` | jobId, freelancerId, name, headline, score, componentScoresJson, position |
| `InvitationEntity` | id, jobId, status, expiresAt, updatedAt |
| `MessageEntity` | id, conversationId, senderId, body, clientMsgId, state (PENDING, SENT, DELIVERED, READ), sentAt |
| `NotificationEntity` | id, type, payloadJson, isRead, createdAt |

### 7.6 Sample API Payloads
**Create job (request)**
```json
{
  "title": "Android developer for fintech app",
  "description": "Build onboarding and KYC screens in Kotlin with XML layouts.",
  "durationWeeks": 12,
  "budgetType": "FIXED",
  "budgetMin": 4000,
  "budgetMax": 6000,
  "currency": "USD",
  "experienceLevel": "MID",
  "skills": [
    { "skillId": 12, "importance": "MUST_HAVE" },
    { "skillId": 31, "importance": "NICE_TO_HAVE" }
  ]
}
```

**Queue item (response)**
```json
{
  "freelancerId": "b1f2c0de-0000-4000-8000-000000000001",
  "name": "Bilal R.",
  "headline": "Senior Kotlin / Android engineer",
  "score": 0.874,
  "componentScores": { "skills": 0.92, "experience": 0.85, "availability": 1.0, "budget": 0.9, "rate": 0.7, "region": 1.0, "reputation": 0.96 },
  "hourlyRate": 35.0,
  "availability": "AVAILABLE",
  "formulaVersion": 1
}
```

---

## 8. Timelines and Milestones

**Assumptions:** a team of 2 Android engineers, 1 backend engineer, 1 UI/UX designer (part-time), 1 QA (from Phase 3) and 1 product owner. Kickoff on Monday, 7 December 2026. Dates are targets and will be revisited after Phase 0.

| Phase | Dates (2026–2027) | Duration | Key deliverables | Milestone / exit criteria |
|---|---|---|---|---|
| **Phase 0 – Discovery and Design** | 7 Dec – 25 Dec 2026 | 3 weeks | Finalised PRD, user flows, wireframes and UI kit (XML-ready), API contract draft, tech stack decisions, **first draft of scoring formula with sample data** | M0: PRD and designs signed off |
| **Phase 1 – Foundations** | 28 Dec 2026 – 22 Jan 2027 | 4 weeks | Project setup (CI/CD, modules, Hilt, navigation), backend skeleton, DB schema and migrations, authentication, role-based navigation, profile creation (both roles), skills seed data | M1: Users can register, log in and complete profiles |
| **Phase 2 – Recruiter Core and Matching** | 25 Jan – 19 Feb 2027 | 4 weeks | Job posting, matching query v1, `job_matches`, Talent Queue screen with pagination, freelancer profile view, performance tests of the query on seeded data (50k freelancers) | M2: Posted job returns a ranked queue in under 3 s |
| **Phase 3 – Invitations and Handshake** | 22 Feb – 19 Mar 2027 | 4 weeks | Invitation lifecycle and state machine, expiry job, push notifications (FCM), freelancer invitations inbox with accept/decline, recruiter approval, notification centre | M3: End-to-end three-way handshake works |
| **Phase 4 – Freelancer Feed, Briefs and Chat** | 22 Mar – 16 Apr 2027 | 4 weeks | Job feed with filters, briefs and interested-freelancers list, in-app chat (WebSocket), project record creation | M4: Feature-complete MVP (internal alpha) |
| **Phase 5 – Hardening and QA** | 19 Apr – 7 May 2027 | 3 weeks | Bug fixing, accessibility pass, security review, load tests, crash reporting, analytics events, scoring weight tuning with test cohort, Play Store assets | M5: Release candidate, zero open P0/P1 bugs |
| **Phase 6 – Closed Beta** | 10 May – 4 Jun 2027 | 4 weeks | Beta on Google Play internal/closed testing with about 50 recruiters and 500 freelancers (seeded supply), feedback loop, formula revision | M6: Beta exit review against success metrics |
| **Phase 7 – Public Launch (v1.0)** | 7 Jun – 18 Jun 2027 | 2 weeks | Production rollout (staged: 10% → 50% → 100%), monitoring, support playbook | M7: v1.0 live on Google Play |
| **Post-launch (v1.1+)** | From Jul 2027 | Ongoing | Ratings and reviews, admin web dashboard, saved searches, ML-assisted ranking, payments/escrow evaluation, iOS evaluation | Roadmap review |

### 8.1 Key Risks and Mitigations
| Risk | Impact | Mitigation |
|---|---|---|
| Scoring formula remains unsettled | Poor match quality | Weights in `scoring_config`; version every change; test on seeded datasets; A/B compare formula versions in beta |
| Cold-start supply (not enough freelancers) | Empty queues | Seed supply through invitations and partner communities before launch; launch in a narrow set of skill categories first |
| Matching query slows with scale | Queue exceeds 3 s | Indexing, materialised feature view, caching, top-N limits, read replica |
| Low invitation acceptance | Weak core loop | Show budget, duration and details up front; use decline reasons to refine matching; limit pending invitations |
| Off-platform leakage (contact sharing) | Lost trust and metrics | Share contact only after CONFIRMED; chat first by default |
| Spam and fake profiles | Trust erosion | Email verification, report/block, rate limits, admin review |
| Scope creep | Delays | Strict P0/P1/P2 prioritisation; change control through the product owner |

### 8.2 Open Questions
1. Final scoring formula, normalisation curves and handling of missing data.
2. Will freelancers see the match score for themselves on jobs in the feed (US-25)?
3. Is contact sharing at approval opt-in per recruiter (current assumption) or controlled by the freelancer?
4. Primary launch regions and currencies (affects region and rate scoring).
5. Monetisation (recruiter subscription, per-invitation fee, or success fee), out of scope for v1.0 but affects the data model later.
6. Identity or skill verification requirements.

---

## 9. Success Metrics

### 9.1 North Star Metric
**Confirmed matches per week** (invitations reaching `CONFIRMED`), because it reflects value delivered to both sides of the marketplace.

### 9.2 Metrics Framework
| Category | Metric | Definition | Target (3 months after launch) |
|---|---|---|---|
| **Matching quality** | Time to first invitation | Median time from job posted to first invitation sent | Under 2 minutes |
| | Queue relevance (top-5 precision) | Share of invitations sent to the top 5 ranked freelancers | At least 60% |
| | Match-to-invite rate | Jobs with at least one invitation sent / jobs posted | At least 75% |
| **Conversion** | Invitation acceptance rate | ACCEPTED / invitations sent | At least 35% |
| | Handshake completion | CONFIRMED / ACCEPTED | At least 70% |
| | Job fill rate | Jobs with at least one CONFIRMED match / jobs posted | At least 40% |
| | Time to confirm | Median time from posting to CONFIRMED | Under 48 hours |
| **Engagement** | Weekly active recruiters / freelancers | Users opening the app in a 7-day window | Defined after beta baseline |
| | Brief rate | Freelancers sending a brief / freelancers viewing a job | At least 8% |
| | Messages per confirmed match | Average messages in the first 7 days | At least 10 |
| **Supply health** | Active freelancer ratio | Freelancers with availability set and profile at least 60% complete | At least 70% of registered freelancers |
| | Queue depth | Median matches per job | At least 20 |
| | Invitation response time | Median time for a freelancer to respond | Under 12 hours |
| **Retention** | 30-day retention | Users active on day 30 / new users | Recruiters at least 30%, freelancers at least 40% |
| | Repeat recruiters | Recruiters posting a second job within 60 days | At least 35% |
| **Quality and trust** | Average project rating | Mean of reviews (once reviews ship) | At least 4.3 / 5 |
| | Report rate | Reports per 1,000 active users | Under 5 |
| **Technical** | Queue latency (p95) | Time from job post to queue rendered | Under 3 s |
| | API latency (p95, non-matching) | | Under 500 ms |
| | Crash-free sessions | | At least 99.5% |
| | ANR rate | | Under 0.3% |
| | Push delivery time | Median time to deliver an invitation push | Under 10 s |
| **Growth** | Registrations | Total new recruiters and freelancers | 500 recruiters / 5,000 freelancers |
| | Play Store rating | | At least 4.2 |

### 9.3 Instrumentation Requirements
- Analytics events (Firebase Analytics or equivalent): `job_posted`, `queue_viewed`, `freelancer_profile_opened`, `invitation_sent`, `invitation_accepted`, `invitation_declined`, `invitation_expired`, `handshake_confirmed`, `brief_sent`, `message_sent`, `feed_job_opened`.
- Each match and invitation records `formula_version` and `match_score`, so formula versions can be compared by acceptance rate.
- Dashboards: funnel (post → queue → invite → accept → confirm), match quality by formula version, supply and demand by skill and region.

### 9.4 Review Cadence
- Weekly: funnel and technical health review during beta.
- Monthly: product review against targets, with a formula tuning decision.
- Launch gate (M6): invitation acceptance at least 25%, crash-free sessions at least 99%, queue p95 under 3 s.

---

## Appendix A – Glossary
| Term | Meaning |
|---|---|
| Talent Queue | Ranked list of freelancers shown to the recruiter for a job |
| Invitation (recruiter request) | Offer from a recruiter to a freelancer for a specific job |
| Brief | Short pitch a freelancer sends on a job posting |
| Three-way handshake | Recruiter invites, freelancer accepts, recruiter approves |
| Formula version | Identifier of the scoring weights and logic used for a match |

## Appendix B – Document History
| Version | Date | Author | Notes |
|---|---|---|---|
| 1.0 | 29 Nov 2026 | Product | Initial draft |
