# TalentQueue – Product Requirements Document (PRD)

**Tagline:** Find professionals who will get it done for you!
**Document version:** 1.1 (Draft)
**Date:** 29 November 2026
**Client:** Native Android app (Kotlin + XML layouts), two interfaces (Recruiter and Freelancer)
**Backend:** Express.js (Node.js) REST API, hosted locally
**Database:** PostgreSQL, hosted locally
**Real-time and push:** Firebase (Cloud Firestore and FCM data messages), no WebSockets
**Deployment:** Local network only; the demo is also given on the local network
**Related files:** `talentqueue_schema.sql` (PostgreSQL schema), `talentqueue_matching_query.sql` (matching query sketch)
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
4. Provide a simple three-way handshake before any contact details are shared.
5. Run the complete system on a local network for a live demo.

### 1.6 Non-Goals (v1.0)
- Cloud hosting, load balancing and scaling work (everything runs locally).
- WebSockets or any custom real-time server (Firebase handles all real-time communication).
- Security hardening beyond input validation and parameterised queries.
- Email-based flows (email verification, password reset emails).
- In-app payments, escrow and invoicing.
- iOS and web clients.
- Video interviews and calls.
- Automated contract generation.
- Machine-learning-based ranking (v1.0 uses a weighted formula; ML is a later phase).

### 1.7 Key Technical Decisions
| Area | Decision |
|---|---|
| Client | Native Android, Kotlin, XML layouts with ViewBinding |
| Dependency injection | Hilt |
| Networking | Retrofit and OkHttp |
| Image loading | Glide |
| Backend | Express.js on Node.js, hosted locally |
| Request/response communication | HTTP REST endpoints, hosted locally |
| Database | PostgreSQL, hosted locally |
| Real-time communication | Firebase only: FCM data messages for events, Cloud Firestore for chat. No WebSockets |
| Hosting and demo | A single machine on the local network runs the Express server and PostgreSQL; Android devices join the same network |

### 1.8 Scope Summary
| Area | In scope for v1.0 |
|---|---|
| Recruiter app interface | Job posting, ranked queue, invitations, interested-freelancer list, approval, chat |
| Freelancer app interface | Profile, job feed, invitations inbox, brief submission, accept/decline, chat |
| Matching | Weighted scoring formula (configurable, under construction) |
| Notifications | FCM data messages plus an in-app notification centre |
| Messaging | One-to-one in-app chat over Firestore after the handshake (or contact sharing, chosen by the recruiter at approval) |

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
- **Pain points:** Needs skills and availability aligned with his timeline; has department budgets to respect.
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
- **Role:** Operations team member (in the demo, the developer running the local server).
- **Goals:** Monitor matching quality, handle reports, tune scoring weights.
- **Success looks like:** Can adjust weights and review flagged accounts without a code release.

---

## 3. User Stories

Priority key: **P0** = must have for MVP, **P1** = should have, **P2** = nice to have.

### 3.1 Authentication and Onboarding
| ID | As a... | I want to... | So that... | Priority |
|---|---|---|---|---|
| US-01 | New user | Sign up with email and password and choose a role (Recruiter or Freelancer) | I get the correct interface | P0 |
| US-02 | User | Log in and stay logged in on my device | I don't re-enter credentials each time | P0 |
| US-03 | User | Log out | Another person can use the device | P1 |
| US-04 | Freelancer | Complete a profile with skills, experience, rate, availability and region | I can be matched accurately | P0 |
| US-05 | Recruiter | Create a profile with name, company and role | Freelancers know who is inviting them | P0 |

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
| US-17 | Freelancer | Receive a notification when invited | I can respond promptly | P0 |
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
| US-28 | User | Report or block another user | I can avoid unwanted contact | P1 |

### 3.5 Admin
| ID | As a... | I want to... | So that... | Priority |
|---|---|---|---|---|
| US-29 | Admin | Adjust scoring weights without an app release | I can tune match quality | P1 |
| US-30 | Admin | Review reports and suspend accounts | The platform stays usable | P1 |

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
| F9 | Notifications (FCM data messages) | Both | P0 |
| F10 | In-app messaging (Firestore) | Both | P0 |
| F11 | Project tracking (basic) | Both | P1 |
| F12 | Ratings and reviews | Both | P2 |
| F13 | Reports, blocking and admin tools | Both / Admin | P1 |

### 4.2 F1 – Authentication and Role Selection
- Email and password sign-up and login against the Express API; the API returns a session token that the app attaches to every request.
- Role chosen at sign-up (Recruiter or Freelancer); each role launches a separate interface (separate navigation graph and bottom navigation menu).
- On login the app registers its FCM token with the backend.
- Email verification and password-reset emails are out of scope (no mail server on the local network).

### 4.3 F2 – Freelancer Profile
Fields: full name, headline, bio, skills (each with proficiency and years), total years of experience, hourly rate, average project price, availability status and hours per week, available-from date, region/country, time zone, languages, portfolio links, profile photo.
- Profile photos are uploaded to the Express server (stored on its local disk) and loaded in the app with Glide.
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
**Trigger:** run on job creation, on job edit (skills, budget, duration changed), and on a scheduled refresh (node-cron on the Express server) so scores stay fresh when freelancer profiles change.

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
| budget_fit | Freelancer average project price (fixed jobs) or hourly rate (hourly jobs) versus the job budget | 0.15 |
| rate_fit | Hourly rate versus the job budget (hourly equivalent) | 0.10 |
| region_fit | Region and time-zone compatibility (if applicable) | 0.05 |
| reputation | Average rating and completed-project count | 0.05 |
| **Total** | | **1.00** |

**Rules:**
- **Hard filters** (exclude before scoring): availability status "unavailable", blocked users, suspended accounts, incomplete profiles, and zero overlap on must-have skills.
- Weights are stored in a `scoring_config` table so they can be tuned without an app release.
- The formula is versioned; each stored match records the `formula_version`.
- Ties are broken by higher reputation.
- The query returns the top 100 results, served to the app 20 at a time.
- The matching query itself is a parameterised PostgreSQL query; a sketch is in `talentqueue_matching_query.sql`.

**Open items:** final weights, whether to add a cold-start boost for new freelancers, handling of missing data, and normalisation curves for budget and rate.

### 4.7 F6 – Invitations and Three-Way Handshake
**Flow:**
1. **Recruiter invites** a freelancer from the queue (or from the interested list) through an HTTP endpoint. Status: `PENDING`.
2. **Freelancer is notified** by an FCM data message, reads the project description, duration and budget, then **accepts** or **declines** through an HTTP endpoint.
3. **Recruiter is notified** (FCM data message) that the offer was accepted and **approves** (final confirmation).
4. **Handshake completes.** Depending on the recruiter's chosen option at approval, either the recruiter's contact details are shared with the freelancer **or** in-app chat is enabled (the default in v1.0 is in-app chat, with optional contact sharing).

**Invitation state machine:**
```
PENDING ──accept──► ACCEPTED ──recruiter approves──► CONFIRMED
   │                    │
   │                    └──recruiter rescinds──► CANCELLED
   ├──decline──► DECLINED
   ├──recruiter withdraws──► CANCELLED
   └──no response in 72h──► EXPIRED
```
ACCEPTED also expires to EXPIRED if the recruiter does not approve within 72 hours. A scheduled job (node-cron) on the Express server performs the expiry and sends the notifications.

**Rules:**
- A recruiter can send at most 20 pending invitations per job at a time (configurable).
- A freelancer cannot hold more than one live invitation (pending, accepted or confirmed) for the same job, and a freelancer who declined a job cannot be re-invited to it. An expired or cancelled invitation may be re-sent.
- Freelancers who decline can optionally pick a reason (budget, schedule, skills, other); this feeds back into matching analytics.
- Contact details are never returned by the API before status `CONFIRMED`.
- Invitation creation is idempotent (see 6.8).

### 4.8 F7 – Job Feed (Freelancer)
- Reverse-chronological feed of open jobs; cards show title, skills, budget, duration and posted time.
- Filters: skills, budget range, duration, region.
- Infinite scroll with pagination (20 per page); pull-to-refresh.
- Jobs the freelancer already sent a brief on are marked.

### 4.9 F8 – Briefs
- A freelancer can send one brief per job: a short text (50–500 characters), optionally a proposed rate or price and a proposed start date.
- The recruiter sees a list of interested freelancers with their briefs and match scores, and can invite any of them.
- A freelancer can withdraw a brief before the recruiter invites them.

### 4.10 F9 – Notifications
- Delivered as **FCM data messages** (not notification messages), so the app always controls how they are shown. The app's `FirebaseMessagingService` receives the message, shows a local Android notification and refreshes the relevant data over HTTP.
- Every event is also stored in the `notifications` table, so the in-app notification centre is loaded over HTTP.
- Events: new invitation, invitation accepted or declined, approval, new brief, new message, invitation expiring soon, job closed.
- User-level preferences to mute categories.
- Payload format is in section 7.4.

### 4.11 F10 – In-App Messaging (Firestore)
- One-to-one text chat between a recruiter and a freelancer, enabled only after `CONFIRMED`.
- When an invitation is confirmed, the Express server creates the conversation document in Cloud Firestore. The app opens the conversation only through the conversation ID returned by the API.
- **Sending:** the app calls `POST /conversations/{id}/messages` over HTTP; the server writes the message to Firestore and sends an FCM data message to the recipient.
- **Receiving:** the app attaches a Firestore snapshot listener to the conversation's messages, so new messages appear in real time without WebSockets or polling.
- Delivery and read receipts are stored as fields on each message document and updated through the API.
- Message history is loaded from Firestore (paged).
- The server also keeps `message_count` and `last_message_at` on the PostgreSQL `conversations` row for metrics and the chat list.
- Out of scope for v1.0: attachments and group chats.

### 4.12 F11 – Project Tracking (Basic)
- On confirmation, a project record is created with status `ACTIVE`; either party can mark it `COMPLETED` or `CANCELLED`.
- Used for reputation calculations and metrics.

### 4.13 F12 – Ratings and Reviews (P2)
- After completion, both parties can leave a 1–5 rating and a short review.

### 4.14 F13 – Reports, Blocking and Admin Tools
- Report a user, job or message with a reason; block a user (blocked pairs are excluded from matching and chat).
- Admin actions (weight tuning, suspending accounts, reviewing reports) are done through admin API endpoints or directly in PostgreSQL; there is no admin UI in v1.0.

### 4.15 Screen Inventory (Android)
**Shared:** Splash, Onboarding, Login, Sign-up with role selection, Notifications, Chat list, Chat, Settings (including server address for the demo).

**Recruiter interface:** Home (my jobs), Post job (multi-step form), Job detail, **Talent Queue** (ranked list), Freelancer profile view, Invitations tracker, Interested freelancers (briefs) list, Approval dialog, Recruiter profile.

**Freelancer interface:** Home (job feed), Job detail, Send brief, Invitations inbox, Invitation detail (accept/decline), My briefs, Profile editor, Availability settings, My projects.

---

## 5. Acceptance Criteria

Format: Given / When / Then.

### 5.1 Authentication (F1)
- **AC-1.1** Given a new user on the sign-up screen, when they enter a valid email, a password of at least 8 characters, and choose a role, then an account is created and they land on the matching interface (Recruiter or Freelancer).
- **AC-1.2** Given an email that already exists, when a user signs up, then an inline error is shown and no duplicate account is created.
- **AC-1.3** Given valid credentials, when a user logs in, then a session is created and persists across app restarts until logout.
- **AC-1.4** Given invalid credentials, when a user logs in, then an error message is shown and no session is created.
- **AC-1.5** Given a successful login, then the device's FCM token is registered with the backend so the user receives notifications.

### 5.2 Profiles (F2, F3)
- **AC-2.1** Given a freelancer profile, when they save, then required fields (name, at least 3 skills, hourly rate, availability, region) are validated and errors are shown inline.
- **AC-2.2** Given a freelancer with a profile completeness below 60%, when any matching runs, then they are excluded from queues and shown a prompt to complete their profile.
- **AC-2.3** Given a freelancer changes availability to "unavailable", when a new job is matched, then they do not appear in any queue.
- **AC-2.4** Given a profile photo, then it loads with Glide, with a placeholder while loading and a fallback image on failure.

### 5.3 Job Posting (F4)
- **AC-4.1** Given the post-job form, when any required field is missing or invalid (see 4.5), then submission is blocked and the specific field error is shown.
- **AC-4.2** Given a valid job, when the recruiter submits, then the job is saved with status `OPEN` and the user is taken to the Talent Queue for that job.
- **AC-4.3** Given a budget minimum greater than the maximum, when submitting, then an error is shown.
- **AC-4.4** Given a recruiter edits skills or budget on an open job, when they save, then the queue is recomputed and the new scores and the active `formula_version` are stored.

### 5.4 Matchmaking and Queue (F5)
- **AC-5.1** Given a posted job, when matching runs on the demo dataset (at least 1,000 seeded freelancers), then the queue is shown within 3 seconds.
- **AC-5.2** Given the queue, then freelancers are sorted by score descending, every score is between 0.0 and 1.0, and each card displays name, headline, score, hourly rate, availability and top matching skills.
- **AC-5.3** Given a freelancer with none of the must-have skills, then they never appear in the queue.
- **AC-5.4** Given two freelancers with identical scores, then the one with the higher reputation ranks first.
- **AC-5.5** Given more than 20 matches, when the recruiter scrolls to the bottom, then the next page loads without duplicates.
- **AC-5.6** Given an admin changes weights in `scoring_config`, when the next match runs, then the new weights are used and the new `formula_version` is recorded.
- **AC-5.7** Given no freelancers match, then an empty state suggests broadening skills or budget.

### 5.5 Invitations and Handshake (F6)
- **AC-6.1** Given a freelancer in the queue, when the recruiter taps Invite and confirms, then an invitation with status `PENDING` is created and the freelancer receives an FCM data message and a notification within 5 seconds on the local network.
- **AC-6.2** Given an invitation, when the freelancer opens it, then the project description, duration, budget and recruiter's name and company are displayed, and Accept and Decline actions are available.
- **AC-6.3** Given the freelancer accepts, then the status becomes `ACCEPTED` and the recruiter is notified and sees an Approve action.
- **AC-6.4** Given the recruiter approves, then the status becomes `CONFIRMED`, a project record and a Firestore conversation are created, in-app chat is enabled (and contact details are shared if the recruiter selected that option).
- **AC-6.5** Given the freelancer declines, then the status becomes `DECLINED` and the recruiter is notified; the freelancer is shown as declined in the queue.
- **AC-6.6** Given an invitation stays `PENDING` for 72 hours without a freelancer response, or stays `ACCEPTED` for 72 hours without recruiter approval, then the status becomes `EXPIRED` and both parties are notified.
- **AC-6.7** Given a status other than `CONFIRMED`, then the API returns no contact details and no conversation to either party.
- **AC-6.8** Given a recruiter already has 20 pending invitations for a job, when they try to invite another, then an explanatory message is shown and no invitation is created.
- **AC-6.9** Given two actions race (for example, accept and withdraw at the same time), then the server resolves them with a single consistent final state.
- **AC-6.10** Given the same invitation request is sent twice with the same idempotency key (for example, after a retry), then only one invitation exists and both responses return it.

### 5.6 Job Feed and Briefs (F7, F8)
- **AC-7.1** Given the feed, then only `OPEN` jobs are shown, newest first, 20 per page, and filters apply correctly.
- **AC-8.1** Given a job, when a freelancer submits a brief of 50–500 characters, then it is saved, the recruiter is notified, and the freelancer cannot submit a second brief for the same job.
- **AC-8.2** Given briefs on a job, when the recruiter opens the interested list, then each entry shows the freelancer, the brief text and the match score, sorted by score by default.
- **AC-8.3** Given a withdrawn brief, then it disappears from the recruiter's list.
- **AC-8.4** Given a job that is closed, then briefs can no longer be submitted.

### 5.7 Notifications and Messaging (F9, F10)
- **AC-9.1** Given a notification event, then an FCM data message is delivered, a local notification is shown and an entry is added to the notification centre; tapping the notification deep-links to the relevant screen.
- **AC-9.2** Given the app is in the foreground when a data message arrives, then the relevant screen refreshes without showing a duplicate notification.
- **AC-10.1** Given a `CONFIRMED` match, when either user sends a message, then it appears on the other user's screen within 2 seconds through the Firestore listener and is persisted.
- **AC-10.2** Given a blocked user, then messages between the pair are rejected by the API.
- **AC-10.3** Given a message send fails (for example, the device briefly loses the network), then the message is shown as failed with a Retry action, and retrying with the same client message ID never creates a duplicate.
- **AC-10.4** Given a conversation that does not exist because the invitation is not `CONFIRMED`, then no chat screen can be opened.

### 5.8 Non-Functional Acceptance
- **AC-NF1** Cold start under 2.5 seconds on a mid-range Android device.
- **AC-NF2** Supports Android 8.0 (API 26) and above.
- **AC-NF3** Every API endpoint validates its input on the server and rejects invalid input with a clear 400 response; every database query uses parameterised statements (no string-built SQL).
- **AC-NF4** No crashes while running through every P0 flow on at least two devices during the pre-demo test pass.
- **AC-NF5** Screens support TalkBack, minimum touch targets of 48dp, and text scaling to 200%.
- **AC-NF6** Express API response time under 500 ms for non-matching endpoints on the local network.
- **AC-NF7** The server address is configurable in the app, so the demo works when the host machine's local IP changes.

---

## 6. Technical Architecture

### 6.1 Overview
Everything except Firebase runs on the local network. A single host machine runs the Express server and PostgreSQL; Android phones join the same network.

```
                    LOCAL NETWORK (demo)
 ┌────────────────────────────────────────────────────────────┐
 │                                                            │
 │  Android app (Kotlin + XML)                                │
 │   Recruiter UI / Freelancer UI                             │
 │        │  HTTP (Retrofit + OkHttp)                         │
 │        ▼                                                   │
 │  Express.js server (host machine) ──► PostgreSQL (local)   │
 │        │  firebase-admin                                   │
 └────────┼───────────────────────────────────────────────────┘
          ▼
  Firebase:  Cloud Firestore (chat)   FCM (data messages)
          │                               │
          ▼                               ▼
  Android app: Firestore snapshot     FirebaseMessagingService
  listeners (chat only)               (notification events)
```

### 6.2 Android Client
| Concern | Choice |
|---|---|
| Language | Kotlin |
| UI | XML layouts with ViewBinding (no Jetpack Compose in v1.0) |
| Architecture | MVVM with Repository pattern (UI → ViewModel → Repository → data source) |
| Dependency injection | **Hilt** |
| Networking | **Retrofit + OkHttp** (OkHttp interceptors add the session token and logging), Moshi (or Gson) for JSON |
| Image loading | **Glide** (profile photos, with placeholders and error images) |
| Real-time and push | Firebase Cloud Messaging (data messages) and Cloud Firestore (chat listeners). No WebSocket client |
| Navigation | Jetpack Navigation Component with two nav graphs (recruiter and freelancer) selected after login |
| Async | Kotlin Coroutines and Flow |
| Local storage | Room (cache of feed, queue, notifications), DataStore (session token, server address, preferences) |
| Pagination | Paging 3 |
| Min / target SDK | Min SDK 26 (Android 8.0); target the latest stable SDK |
| Testing | JUnit, MockK, Espresso |

**Local network setup:** the server base URL (for example `http://192.168.1.20:3000/api/v1/`) is configurable in app settings and defaults from a build config value. Because the local server uses plain HTTP, the app's network configuration allows cleartext traffic to local addresses.

**Role-based interfaces:** a single APK with two entry flows. After login, the user's role decides which navigation graph and bottom navigation menu to inflate. Shared code (auth, chat, notifications, profile components) is reused.

### 6.3 Backend (Express.js, local)
| Concern | Choice |
|---|---|
| Runtime and framework | Node.js (current LTS) with Express.js |
| API style | REST/JSON over HTTP, versioned under `/api/v1`, bound to all network interfaces so phones on the LAN can reach it |
| Database access | `pg` (node-postgres) with parameterised queries |
| Input validation | express-validator (or Zod) middleware on every route |
| Firebase | `firebase-admin` (create Firestore conversations and messages, send FCM data messages) |
| Scheduled jobs | node-cron: invitation expiry, matching refresh |
| Auth | Simple token-based login (session token returned by `/auth/login`) |
| File storage | Profile photos saved to a local folder and served statically by Express |
| Config | `.env` file (database connection, port, Firebase service account path) |
| Dev tooling | nodemon, ESLint |

**Suggested project structure**
```
backend/
  src/
    app.js              # Express setup, routes, error handler
    config/             # env, pg pool, firebase-admin init
    routes/             # auth, profiles, jobs, matches, invitations, briefs, feed, conversations, notifications
    controllers/
    services/           # matching, invitations, notifications (FCM), chat (Firestore)
    validators/         # request validation schemas
    jobs/               # node-cron tasks
  db/
    talentqueue_schema.sql
    talentqueue_matching_query.sql
  uploads/              # profile photos
```

### 6.4 Database (PostgreSQL, local)
- PostgreSQL runs on the same host machine as the Express server.
- The schema is maintained as a separate file, `talentqueue_schema.sql`, which creates all tables, indexes and the initial scoring configuration. It is loaded once with `psql` when setting up the demo machine.
- A seed script (to be written in Phase 1) fills the skills table and creates at least 1,000 demo freelancers and some recruiters.

### 6.5 Communication Design
All request/response traffic is HTTP. Firebase is used only for real-time delivery and push.

| Need | Channel | Details |
|---|---|---|
| Sign-up, login, profiles, jobs, feed, queue, invitations, briefs, reports | HTTP (Express) | Retrofit calls to local endpoints |
| Event notifications (invited, accepted, approved, new brief, new message) | FCM data message | Sent by Express through `firebase-admin`; app refreshes data over HTTP |
| Chat messages (send) | HTTP (Express) | `POST /conversations/{id}/messages`; server writes to Firestore and sends an FCM data message |
| Chat messages (receive) | Firestore snapshot listener | App listens to the conversation's messages subcollection |
| Contact details after handshake | HTTP (Express) | Returned only when status is `CONFIRMED` |
| Anything requiring WebSockets | Not used | Replaced by the rows above |

### 6.6 Matching Engine Design
- **Approach:** a specialised, parameterised SQL query in PostgreSQL that applies hard filters first, then computes each component score and the weighted sum, and returns the top 100 (sketch in `talentqueue_matching_query.sql`).
- **Pipeline:**
  1. Hard-filter candidates using indexed columns (availability status, must-have skill overlap, blocked and suspended flags).
  2. Compute components in SQL: skill overlap using the `freelancer_skills` join with `job_skills`; experience, availability, budget, rate and region through scoring expressions.
  3. Apply weights read from the active `scoring_config` row.
  4. Persist results to `job_matches` with the `formula_version` and component scores.
  5. Return results sorted by score descending, 20 per page.
- **Explainability:** component scores are stored so the app can show "Why this match" (for example, skills 92%, availability 100%).
- **Refresh:** re-run on job creation or edit, and by a scheduled node-cron task.

### 6.7 API Endpoints (summary)
| Area | Endpoints |
|---|---|
| Auth | `POST /auth/register`, `POST /auth/login`, `POST /auth/logout` |
| Profiles | `GET/PUT /freelancers/me`, `GET /freelancers/{id}`, `GET/PUT /recruiters/me`, `POST /profile/photo` |
| Skills | `GET /skills?query=` |
| Jobs | `POST /jobs`, `GET /jobs/{id}`, `PUT /jobs/{id}`, `POST /jobs/{id}/close`, `GET /jobs/mine` |
| Queue | `GET /jobs/{id}/matches?page=` |
| Feed | `GET /feed/jobs?filters=&page=` |
| Briefs | `POST /jobs/{id}/briefs`, `GET /jobs/{id}/briefs`, `DELETE /briefs/{id}` |
| Invitations | `POST /jobs/{id}/invitations`, `GET /invitations?role=`, `POST /invitations/{id}/accept`, `POST /invitations/{id}/decline`, `POST /invitations/{id}/approve`, `POST /invitations/{id}/cancel` |
| Chat | `GET /conversations`, `POST /conversations/{id}/messages`, `POST /conversations/{id}/read` |
| Notifications | `GET /notifications`, `POST /devices` (register FCM token), `PUT /notifications/preferences` |
| Reports | `POST /reports`, `POST /blocks` |
| Admin | `GET/PUT /admin/scoring-config`, `GET /admin/reports` |

### 6.8 Input Validation and Parameterised Queries
- Every route validates its body, query and path parameters on the server (types, lengths, ranges and enumerations from section 4) and responds with HTTP 400 and a field-level error list when validation fails.
- All SQL is written with parameter placeholders (`$1`, `$2`, ...) through `pg`; user input is never concatenated into SQL.

### 6.9 Idempotency
- Creating an invitation (and creating a brief) accepts an `Idempotency-Key` header sent by the app, generated once per user action and reused on retries.
- The server stores the key with the created record and returns the existing record if the same key arrives again.
- Chat messages use a client-generated message ID as the Firestore document ID, so retrying a send cannot create a duplicate.

---

## 7. Data Models and Schemas

The PostgreSQL schema is **not** included in this document. It is exported as a separate file, `talentqueue_schema.sql`, so it can be loaded directly into a local PostgreSQL instance. This section describes the data model at the level needed for the product.

### 7.1 PostgreSQL Tables (overview)
| Table | Purpose | Key fields |
|---|---|---|
| `users` | Login account for both roles | id, email, password hash, role, suspended flag |
| `freelancers` | Freelancer profile and matching attributes | id (= user id), name, headline, experience years and level, hourly rate, average project price, availability, weekly hours, available-from, country/region, time zone, rating, completed projects, profile completeness |
| `recruiters` | Recruiter profile | id (= user id), name, company, job title, contact details shared only after handshake |
| `skills` | Master list of skills | id, name, category |
| `freelancer_skills` | Skills of a freelancer | freelancer, skill, proficiency (1–5), years |
| `job_postings` | Jobs posted by recruiters | id, recruiter, title, description, duration (weeks), budget type/min/max/currency, experience level, region preference, start date, status |
| `job_skills` | Skills required by a job | job, skill, importance (must-have / nice-to-have) |
| `job_matches` | The Talent Queue: stored match results | job, freelancer, score (0.0–1.0), component scores, formula version |
| `scoring_config` | Versioned matching weights | version, weights, active flag |
| `recruiter_requests` | Invitations and the handshake | id, job, recruiter, freelancer, status, source (queue or brief), match score, decline reason, share-contact flag, idempotency key, timestamps and expiry |
| `job_briefs` | Freelancer-initiated interest | job, freelancer, brief text, proposed rate and start date, withdrawn flag |
| `projects` | Created when an invitation is confirmed | id, invitation, job, recruiter, freelancer, status, start and end |
| `conversations` | Chat metadata (messages live in Firestore) | id (also the Firestore document ID), invitation, recruiter, freelancer, message count, last message time |
| `notifications` | Notification history for the in-app centre | id, user, type, payload, read flag |
| `device_tokens` | FCM tokens per user and device | user, FCM token |
| `reviews` | Ratings after a project (P2) | project, reviewer, reviewee, rating, comment |
| `reports` | User, job or message reports | reporter, target type and id, reason, status |
| `blocks` | Blocked pairs | blocker, blocked |

There is no `messages` table in PostgreSQL; chat messages are stored in Firestore (section 7.3).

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
recruiter_requests 1──0..1 conversations ──► Firestore messages
users 1──N device_tokens, notifications
```

### 7.3 Firestore Data Model (chat)
```
conversations/{conversationId}                  (conversationId = conversations.id in PostgreSQL)
    requestId        string     (invitation ID)
    recruiterId      string
    freelancerId     string
    participants     array      [recruiterId, freelancerId]
    createdAt        timestamp
    lastMessage      string
    lastMessageAt    timestamp

conversations/{conversationId}/messages/{clientMessageId}
    senderId         string
    body             string     (max 4000 characters)
    sentAt           timestamp  (server timestamp)
    deliveredAt      timestamp  (optional)
    readAt           timestamp  (optional)
```
- The document ID of a message is the client-generated message ID, which makes sends idempotent.
- Only the Express server creates conversations and writes messages; the app only reads them through snapshot listeners.

### 7.4 FCM Data Message Format
All notifications are **data-only** messages. Example for a new invitation:
```json
{
  "type": "INVITATION_RECEIVED",
  "entityId": "d4a1c7e2-0000-4000-8000-000000000010",
  "jobId": "a9b8c7d6-0000-4000-8000-000000000020",
  "title": "New invitation",
  "body": "Ayesha invited you to: Android developer for fintech app",
  "createdAt": "2026-12-14T10:15:00Z"
}
```
| `type` | Sent to | Meaning |
|---|---|---|
| `INVITATION_RECEIVED` | Freelancer | A recruiter sent an invitation |
| `INVITATION_ACCEPTED` / `INVITATION_DECLINED` | Recruiter | The freelancer responded |
| `INVITATION_CONFIRMED` | Freelancer | The recruiter approved; chat is open |
| `INVITATION_EXPIRED` | Both | The invitation expired |
| `BRIEF_RECEIVED` | Recruiter | A freelancer sent a brief |
| `NEW_MESSAGE` | Recipient | A chat message arrived |
| `JOB_CLOSED` | Freelancers with a brief or invitation | The job was closed |

### 7.5 Android Local Models (Room, summary)
| Entity | Key fields |
|---|---|
| `JobEntity` | id, title, description, durationWeeks, budgetMin, budgetMax, status, cachedAt |
| `MatchEntity` | jobId, freelancerId, name, headline, photoUrl, score, componentScoresJson, position |
| `InvitationEntity` | id, jobId, status, expiresAt, updatedAt |
| `NotificationEntity` | id, type, payloadJson, isRead, createdAt |

Chat messages are not stored in Room; Firestore's own local cache serves the chat screen.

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

**Create invitation (request headers and body)**
```
POST /api/v1/jobs/{jobId}/invitations
Idempotency-Key: 6f1d2c9e-5b7a-4e0c-9d63-2f4a8b1c7e90
```
```json
{ "freelancerId": "b1f2c0de-0000-4000-8000-000000000001", "message": "Hi, your profile looks like a great fit." }
```

**Queue item (response)**
```json
{
  "freelancerId": "b1f2c0de-0000-4000-8000-000000000001",
  "name": "Bilal R.",
  "headline": "Senior Kotlin / Android engineer",
  "photoUrl": "http://192.168.1.20:3000/uploads/b1f2c0de.jpg",
  "score": 0.874,
  "componentScores": { "skills": 0.92, "experience": 0.85, "availability": 1.0, "budget": 0.9, "rate": 0.7, "region": 1.0, "reputation": 0.96 },
  "hourlyRate": 35.0,
  "availability": "AVAILABLE",
  "formulaVersion": 1
}
```

---

## 8. Timelines and Milestones

**Assumptions:** a team of 2 Android engineers, 1 backend engineer, 1 UI/UX designer (part-time), 1 QA (from Phase 3) and 1 product owner. Kickoff on Monday, 7 December 2026. The final demo runs on a local network that has internet access (needed for Firebase). Dates are targets and will be revisited after Phase 0.

| Phase | Dates (2026–2027) | Duration | Key deliverables | Milestone / exit criteria |
|---|---|---|---|---|
| **Phase 0 – Discovery and Design** | 7 Dec – 25 Dec 2026 | 3 weeks | Finalised PRD, user flows, wireframes and UI kit (XML-ready), API contract draft, Firebase project (Firestore and FCM) set up, local environment guide (Node.js, PostgreSQL), **first draft of scoring formula with sample data** | M0: PRD and designs signed off; local environment runs on the demo machine |
| **Phase 1 – Foundations** | 28 Dec 2026 – 22 Jan 2027 | 4 weeks | Android project setup (Hilt, Retrofit/OkHttp, Glide, navigation, Firebase), Express skeleton with validation middleware, database created from `talentqueue_schema.sql`, seed scripts (skills and 1,000+ demo freelancers), login, role-based navigation, profile creation for both roles, FCM token registration | M1: Users can register, log in over the LAN and complete profiles |
| **Phase 2 – Recruiter Core and Matching** | 25 Jan – 19 Feb 2027 | 4 weeks | Job posting, matching query v1, `job_matches`, Talent Queue screen with pagination, freelancer profile view, timing test of the query on the demo dataset | M2: Posted job returns a ranked queue in under 3 s |
| **Phase 3 – Invitations and Handshake** | 22 Feb – 19 Mar 2027 | 4 weeks | Invitation lifecycle and state machine, idempotency keys, expiry job (node-cron), FCM data messages, freelancer invitations inbox with accept/decline, recruiter approval, notification centre | M3: End-to-end three-way handshake works across two phones |
| **Phase 4 – Freelancer Feed, Briefs and Chat** | 22 Mar – 16 Apr 2027 | 4 weeks | Job feed with filters, briefs and interested-freelancers list, Firestore chat (send via HTTP, receive via listener), project record creation | M4: Feature-complete MVP (internal alpha) |
| **Phase 5 – Hardening and QA** | 19 Apr – 7 May 2027 | 3 weeks | Bug fixing, input validation review of every endpoint, accessibility pass, full P0 test pass on two or more devices, scoring weight tuning on demo data | M5: Release candidate, zero open P0/P1 bugs |
| **Phase 6 – Demo Preparation** | 10 May – 4 Jun 2027 | 4 weeks | Demo script and demo data (recruiter and freelancer accounts), rehearsals on the demo network, network and firewall checklist, backup plan (screen recording), feedback and formula revision | M6: Two successful full rehearsals on the demo network |
| **Phase 7 – Final Demo** | 7 Jun – 18 Jun 2027 | 2 weeks | Final fixes, demo-day setup (server machine, phones, network), live demo | M7: Live demo delivered on the local network |
| **Post-demo (v1.1+)** | From Jul 2027 | Ongoing | Ratings and reviews, admin UI, saved searches, ML-assisted ranking, hosting beyond the local network, payments evaluation, iOS evaluation | Roadmap review |

### 8.1 Key Risks and Mitigations
| Risk | Impact | Mitigation |
|---|---|---|
| Scoring formula remains unsettled | Poor match quality | Weights in `scoring_config`; version every change; test on seeded datasets |
| Firebase needs internet access, but the demo is on a local network | Chat and notifications fail on demo day | Confirm that the demo network has internet access; test early; keep a recorded backup demo |
| Host machine's local IP changes or firewall blocks port | Phones cannot reach the server | Configurable server address in the app; reserve a fixed IP for the host; allow the Express port through the firewall; pre-demo checklist |
| FCM data messages delayed by Android battery optimisation | Notifications feel slow in demo | Use high-priority data messages; keep demo phones unrestricted; app refreshes data on open |
| Empty queues in a small demo dataset | Weak demo | Seed 1,000+ realistic freelancers covering the demo skills |
| Low invitation acceptance (in testing) | Weak core loop | Show budget, duration and details up front; use decline reasons to refine matching |
| Scope creep | Delays | Strict P0/P1/P2 prioritisation; change control through the product owner |

### 8.2 Open Questions
1. Final scoring formula, normalisation curves and handling of missing data.
2. Will freelancers see the match score for themselves on jobs in the feed (US-25)?
3. Is contact sharing at approval opt-in per recruiter (current assumption) or controlled by the freelancer?
4. Primary demo regions and currencies (affects region and rate scoring).
5. Which machine will host the Express server and PostgreSQL on demo day?
6. Should profile photos be optional for the demo (simplifies the upload flow)?

---

## 9. Success Metrics

All targets are measured on the demo and test data running on the local network. Funnel metrics are computed with SQL over the PostgreSQL tables (invitation and job timestamps), so no separate analytics service is needed.

### 9.1 North Star Metric
**Confirmed matches per test session** (invitations reaching `CONFIRMED`), because it reflects the full recruiter-to-freelancer handshake working end to end.

### 9.2 Metrics Framework
| Category | Metric | Definition | Target |
|---|---|---|---|
| **Matching quality** | Time to first invitation | Median time from job posted to first invitation sent in test sessions | Under 2 minutes |
| | Queue relevance (top-5 precision) | Share of invitations sent to the top 5 ranked freelancers | At least 60% |
| | Match-to-invite rate | Jobs with at least one invitation sent / jobs posted | At least 75% |
| **Conversion** | Invitation acceptance rate | ACCEPTED / invitations sent | At least 35% in test sessions |
| | Handshake completion | CONFIRMED / ACCEPTED | At least 70% |
| | Job fill rate | Jobs with at least one CONFIRMED match / jobs posted | At least 40% |
| **Engagement** | Brief rate | Freelancers sending a brief / freelancers viewing a job | At least 8% |
| | Chat activation | Confirmed matches with at least one chat message (`message_count` above 0) | At least 80% |
| **Supply health** | Active freelancer ratio | Freelancers with availability set and profile at least 60% complete | At least 70% of seeded freelancers |
| | Queue depth | Median matches per job | At least 20 |
| **Performance** | Queue latency | Time from job post to queue rendered, demo dataset | Under 3 s |
| | API response time (non-matching) | Express endpoints on the local network | Under 500 ms |
| | Notification delivery | Time from action to FCM data message shown on the other phone | Under 5 s |
| | Chat delivery | Time from send to appearing on the other phone through Firestore | Under 2 s |
| **Reliability** | Crash-free demo run | P0 flows completed without a crash on two or more devices | 100% |
| | Input validation coverage | Endpoints with server-side validation / total endpoints | 100% |

### 9.3 Measurement Notes
- Each match and invitation records `formula_version` and `match_score`, so formula versions can be compared by acceptance rate.
- Funnel (post → queue → invite → accept → confirm) is computed from `job_postings`, `job_matches` and `recruiter_requests` timestamps.
- Chat activity is tracked through `message_count` and `last_message_at` on `conversations`, updated by the server on each send.

### 9.4 Review Cadence
- Weekly: funnel and performance review against the demo dataset.
- Demo gate (M6): invitation flow completes end to end on the demo network twice in a row, queue under 3 s, zero crashes in the P0 flows.

---

## Appendix A – Glossary
| Term | Meaning |
|---|---|
| Talent Queue | Ranked list of freelancers shown to the recruiter for a job |
| Invitation (recruiter request) | Offer from a recruiter to a freelancer for a specific job |
| Brief | Short pitch a freelancer sends on a job posting |
| Three-way handshake | Recruiter invites, freelancer accepts, recruiter approves |
| Formula version | Identifier of the scoring weights and logic used for a match |
| FCM data message | A Firebase Cloud Messaging message that carries only data and is always handled by the app's own code |
| Firestore | Firebase's real-time document database, used here only for chat |
| Idempotency key | A client-generated ID that makes a repeated request create only one record |

## Appendix B – Document History
| Version | Date | Author | Notes |
|---|---|---|---|
| 1.0 | 29 Nov 2026 | Product | Initial draft |
| 1.1 | 29 Nov 2026 | Product | Local-network deployment; Express.js and local PostgreSQL; Firebase for real-time (no WebSockets); Hilt, Retrofit/OkHttp and Glide; security and scalability sections reduced to input validation, parameterised queries and idempotency; SQL moved to separate files |
