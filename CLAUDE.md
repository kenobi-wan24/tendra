# Tendra — Claude Code Project Instructions

Tendra is an adaptive study planner (tagline: "Grow at your own pace."). It is the Project Owner's (Ken's) solo BSIT one-term course final project.
- Stack: Flutter + Dart, Firebase (Auth + Cloud Firestore). Android first.
- Deadline: a working, demonstrable **Academic MVP** by about **7 Dec 2026**.
- The Project Owner makes all final decisions.

## 1. Document authority (read before feature work)

| Path | Document | Status |
|---|---|---|
| `docs/governance/TENDRA-GOV-001_*.pdf` | Governance, roadmap, AI rules | Approved v1.1 |
| `docs/governance/TENDRA-DEC-001_*.pdf` | Product decisions PD-001–PD-008 and M1–M10 | Approved v1.1 (authoritative for decisions) |
| `docs/governance/TENDRA-PRD-001_*.pdf` | Product requirements | v1.2 **working draft**, not fully approved |
| `design/figma/*.pdf` | 31 Figma screen exports (the look before the redesign) | Content reference only. Superseded visually by the Growing Notebook |
| `docs/design/TENDRA_CLAUDE_CODE_HANDOFF.md` | "The Growing Notebook" design handoff: tokens, components, house rules, build order | Approved 8 Dec 2026 ("start implementing"; D1–D4 defaults approved) |

- DEC-001 governs decision outcomes.
- Deferred items (PD-009/PD-010, Learning Tools, AI) are NOT in scope.
- If documents, designs or code conflict, **stop and ask**. Never silently choose.

## 2. Academic MVP workflow (priority order)

1. Register and log in.
2. Create an exam.
3. Add topics with estimated minutes.
4. Set availability.
5. Generate a plan.
6. View the daily and weekly schedule.
7. Start, pause, resume and finish a session.
8. Record actual activity.
9. Confirm potentially missed sessions.
10. Review a recovery proposal.
11. Accept the recovery.
12. View progress and history.

Not priorities: AI learning tools, theme marketplace, advanced analytics.

## 3. Non-negotiable scheduling constraints

Keep these in a pure-Dart engine under `lib/domain/scheduling/` (no Flutter or Firebase imports) and unit-test every one.
- Never schedule a topic on or after its exam date. Exam date is a calendar-day deadline; exam time is optional.
- Never exceed available study time. Never create overlapping sessions.
- Preserve completed sessions and history. Never move or remove completed sessions.
- Never silently discard unfinished work. Keep it linked to its original exam and topic. Never transfer it to another exam.
- Explain changes during recovery. Warn when work cannot fit.
- Keep session activity, explicit topic completion and mastery separate. A topic is complete only when the student marks it complete. No indicator may claim mastery.
- Missed sessions are only *potentially* missed until the student confirms one of: missed / partially completed / completed.
- Recovery is a proposal: review, then accept or modify. Rejecting it leaves the plan unchanged.
- Availability changes show a schedule-impact review first. Never silently change sessions.

## 4. Architecture — MVVM (owner decision, 24 Nov 2026)

Follows Flutter's official app architecture guide (MVVM; Compass sample layout).
- **Views** (`lib/ui/<feature>/widgets/`) draw UI state and forward taps. No business logic.
- **ViewModels** (`lib/ui/<feature>/view_models/`) are Riverpod `Notifier` / `AsyncNotifier` / `StreamNotifier` classes (no code generation; `StreamNotifier` for live Firestore lists). They hold immutable UI state and expose commands (methods) the View calls. One ViewModel per screen that has logic.
- **Repositories** (`lib/data/repositories/`) are the single source of truth per data type; **Services** (`lib/data/services/`) wrap Firebase. ViewModels use repositories only.
- **Domain** (`lib/domain/models/`, `lib/domain/scheduling/`) is pure Dart: models with hand-written `fromMap`/`toMap` (no freezed/json_serializable) and the scheduling engine.
- **Navigation:** GoRouter (`lib/routing/`), shell route for the bottom nav: Home / Plan / Progress / Profile. Quick Create ("+") is not a tab: it is a separate square button in the centre of the bar, between Plan and Progress (D1, changed by the owner on 8 Dec 2026; it was at the right end).
- **Time:** read "now" through `clockProvider` (`lib/utils/clock.dart`) so tests can fix the time.
- **Imports:** always `package:tendra/...` (lint `always_use_package_imports`).
- **Packages:** `flutter_riverpod`, `go_router`, `intl` now; from Day 2 `firebase_core`, `firebase_auth`, `google_sign_in`, `cloud_firestore`. `flutter_svg` (approved 8 Dec 2026) draws Pip, the status marks and the icons. Later, only if time allows: `flutter_local_notifications`. Ask before adding any other package.
- **Fonts:** DM Serif Display and Manrope, bundled as assets.

```
lib/
  main.dart, app.dart
  routing/                    routes.dart, router.dart
  ui/core/themes/             colours, tokens (spacing, radius), theme and type styles
  ui/core/ui/                 shared widgets
  ui/shell/widgets/           bottom nav, app shell, quick-create sheet
  ui/dev/widgets/             component gallery (debug builds only)
  ui/<feature>/view_models/   <feature>_view_model.dart
  ui/<feature>/widgets/       <feature>_screen.dart (+ widgets)
    features: auth onboarding home exams topics availability plan session recovery progress profile
  data/services/  data/repositories/
  domain/models/  domain/scheduling/
  utils/
test/  (mirrors lib/; test/domain/scheduling/ for engine tests)
```

### Firestore layout (user-owned)

- `users/{uid}`
- `users/{uid}/exams/{id}`
- `users/{uid}/exams/{examId}/topics/{topicId}` (also stores `examId`). **Owner decision, 4 Dec 2026**: topics are nested under their exam, matching Chapter 2 (Table 15). Replaces the earlier flat `users/{uid}/topics/{id}`.
- `users/{uid}/availability/weekly` plus `exceptions/`
- `users/{uid}/sessions/{id}` (has `examId` and `topicId`)

Field names (match Chapter 2): exam `title, subject, examDate (yyyy-MM-dd), notes, status (active|archived), createdAt, updatedAt`; topic `name, note ("What needs attention?"), confidence (low|medium|high), estimatedMinutes (1–6000), examId, completionConfirmed, createdAt, updatedAt`; user `fullName, email, createdAt`.

Rules and data handling:
- Security rules live in `firestore.rules` (registered in `firebase.json`). A user can access only their own documents (`request.auth.uid == uid`), and writes are field- and type-checked. Deploy with `firebase deploy --only firestore:rules --project tendra-c950f`.
- Topic confidence is information only (owner decision, 4 Dec 2026): it never affects scheduling or workload. A topic's subject comes from its parent exam.
- Plan and recovery writes use one batched write.
- Exam date is stored as `yyyy-MM-dd`; timestamps are stored as UTC and displayed in local time.
- Scheduling runs on the device. No Cloud Functions (stay on the free Spark plan).
- Offline: rely on Firestore's offline cache. Block exam, availability and plan edits while offline.

## 5. Visual system — "The Growing Notebook" (approved 8 Dec 2026)

The full specification is `docs/design/TENDRA_CLAUDE_CODE_HANDOFF.md` (§3 tokens, §4 components, §5 house rules). Figma: file `LbHOafs55uaXx5HGclDTZ3`, page "Visual Redesign Exploration – Tendra" for the look, page "Screens – Academic MVP" for each screen's content and states. This replaces the earlier pill-button and rounded-card look.

**Where it lives in code:**
- Colours and accents: `lib/ui/core/themes/tendra_colors.dart`. Spacing, radius and sizes: `tendra_tokens.dart`. Type styles and the Material theme: `tendra_theme.dart`. Never hard-code a hex value, size or font in a screen.
- Shared components: `lib/ui/core/ui/` (`TendraStatusMark` / `TendraStatusLabel`, `SessionRow`, `DateDay`, `WeekDayRow`, `LoadSegment`, `PrepBranch`, `ExamCountdown`, `PipNiche`, `TendraIcon`, the three buttons) and `lib/ui/shell/widgets/tendra_bottom_nav.dart`.
- SVGs exported from Figma: `assets/pip/`, `assets/status/`, `assets/icons/`.
- Every component with sample data: the debug-only gallery at `/dev/components` (Profile → "Component gallery (debug)").

**Each colour has one job:**

| Token | Hex | Job |
|---|---|---|
| Paper (`ivory`) | `#F7F2E8` | page |
| Surface | `#FCF9F3` | nav bar, previews |
| Mint | `#E9EFE4` | Pip window, up-next panel |
| Forest | `#173F35` | ink, primary button |
| Sage | `#7C9A6D` | growth only: done, studied minutes, leaves |
| Sunlight | `#E9BA52` | "today" or "needs you", at most once per screen |
| Bark | `#8B6250` | ground line, moved, interrupted |
| Muted text | `#5F6A62` | captions |

Accent options (buttons and progress fills only; never status, scheduling or data): Forest (default), Lake `#1F4E5F`, Plum `#4A3352`, Clay `#7A4A2E`.

**Type:** DM Serif Display for numerals and headings, Manrope for interface text. The smallest text is 12.5 px.

**House rules:**
- Lists sit on the page with hairlines. Boxes are only for things the student acts on.
- Write sentences, not dot-joined fragments.
- One primary button per screen. Buttons have a 14 px radius; they are not pills.
- Status is always a mark plus words. Colour never carries meaning alone.
- Pip appears only inside a `PipNiche`, at most once per screen, never in lists, the nav or charts. Pip lines state only facts from the plan: no praise, streaks or invented stats (D3).
- Touch targets are at least 44 px. Support system text scaling.
- No gradients, glassmorphism, heavy shadows or decorative leaves or blobs.
- Do not start another redesign pass. For a screen or state with no design, propose one in this system and get approval first (H13).

**Decisions approved 8 Dec 2026:** D1 Quick Create is a square button in the centre of the nav (owner changed this from the right end on 8 Dec 2026). D2 week tracks are scaled to each day's own available time. D3 Pip states facts only. D4 (partly earned leaves hidden) is **replaced by M23** (9 Dec 2026): one completed session with at least 15 confirmed focused minutes = one leaf, so there are no partly earned leaves.

**Still open (flag, don't invent):** O-4, O-5, O-6, O-9, O-10; move-session behaviour; auto-archive; notification scope; how `superseded` sessions (M20) and interrupted sessions in the week track are shown. (Missed has its own mark since 9 Dec 2026.)

**Designs missing from the older Figma exports** (check the "Screens – Academic MVP" page first; many now have a spec frame): login, forgot password, Google Sign-In, archive/restore/delete exam, exam time, availability exceptions, schedule-impact review, plan scope selection, "can't fit" warning, missed/partial/completed confirmation, recovery proposal with original vs. proposed dates and reject, timer paused/interrupted, mark-topic-complete, multi-exam views, and empty/loading/error/offline/sync states.

**Design-vs-decision conflicts to resolve:**
- "% ready" wording vs. PD-006.
- Topic confidence affecting scheduling (unapproved).
- Exam target grade and sign-up school level (not in PRD).
- Daily-minutes setting vs. time windows in Availability.

## 6. Working decisions (approved by the owner on 24 Nov 2026: "we can start now")

All H1–H13 proposals below are adopted as working decisions. H3 app ID: `com.kenneth.tendra`. Roadmap doc: https://claude.ai/artifact/6py2b9ovJ1ZY6rGyA5A4UG

| # | Item | Proposed |
|---|---|---|
| H1 | Proceed with implementation before SRS/UX/ARCH exist | Yes; confirm per-feature rules before building |
| H2 | Project location | `Documents\FlutterProjects\tendra_app` (fresh project, 24 Nov). The earlier `tendra` folder and the `flutter_application` practice app stay untouched. |
| H3 | Android app ID (permanent once Firebase is registered) | `com.kenneth.tendra` |
| H4 | Riverpod + GoRouter | Yes — Riverpod Notifiers are the MVVM ViewModels |
| H5 | Scheduling on device, no Cloud Functions | Yes |
| H6 | Session duration (PD-003) | Default 30, min 15, max 90, step 5 minutes |
| H7 | Availability | **Superseded by DEC-001 M15 (6 Dec 2026):** several time windows for each of the seven days, daily minutes calculated from them, date exceptions supported, no separate daily cap |
| H8 | Confidence, target grade, school level | Information only, no scheduling effect (or drop) |
| H9 | Readiness label | "X% prepared" = focused min ÷ estimated min (capped), with a note that it is not a mastery score |
| H10 | Missed-session rule | Planned end passed and never started → "needs confirmation" |
| H11 | Recovery | Move only unfinished minutes of confirmed missed/partial sessions into free slots, earliest deadline first. Modify = choose an alternative slot. Applied only on accept. |
| H12 | Plan regeneration | Replace only future *planned* sessions; keep completed/partial/interrupted |
| H13 | Missing screens | Claude proposes designs in this system before building |

When the owner confirms or changes an item, update this table (Status: Approved) and keep a short note of the change.

## 7. Working rules

- Work in small, reviewable stages. Never generate the whole app at once.
- Before each feature, state:
  - the requirements it covers
  - the plan
  - the affected files, screens and data
  - assumptions
  - open questions
- Wait for approval if a feature changes scope or behaviour.
- Preserve working code. No unrelated rewrites. List changed and created files after each task.
- Write readable, beginner-friendly Dart and explain important choices.
- Include validation and error handling. Write unit tests for all scheduling and business rules.
- Run `flutter analyze` and `flutter test` after changes. Report each result as passed, failed or not run. Never claim something works without running it.
- Never commit secrets. Keep `.env` and any keystore files out of Git.
- Follow docs/BRANCHING.md: never commit directly to `main` or `develop`. Work on `feature/<dd>-<name>` branched from `develop`; merge by pull request. Commit messages use `type(scope): summary`.

## 8. Roadmap

**Updated module order (approved by the owner, 8 Dec 2026).** The 7 Dec target has passed. The daily study loop (MVP steps 6–12) comes first, because without it a saved plan leads nowhere. Each module is one `feature/NN-name` branch, created before any code is written.

| Order | Module | MVP steps | Status |
|---|---|---|---|
| — | Foundation, auth and onboarding, first-time Home | 1 | Done |
| — | Exams (create, list) and Study Topic CRUD | 2–3 | Done (basic) |
| — | Study times (availability, M15) and plan generation (engine, review, save) | 4–5 | Done (`feature/08-availability-plan`) |
| 1 | Schedule views: Today's focus on Home, Plan tab day and week, session details; exams move to "Your exams" | 6 | Done (`feature/09-schedule-views`) |
| 2 | Focus session: timer, pause/resume, end early, finish, interrupted, mark topic complete, leaves; credited minutes reduce re-planning | 7–8 | Built (`feature/10-focus-session`); full test run and rules deploy to confirm |
| 3 | Missed sessions: "needs confirmation", then missed / partly done / done | 9 | Done (`feature/11-missed-sessions`, with M23) |
| 4 | Recovery: proposal, accept / choose another slot / reject | 10–11 | Next (`feature/12-recovery`); decisions in DEC-001 M24 |
| 5 | Progress and history | 12 | |
| 6+ | Exam edit/archive/restore/delete and exam time; settings (M21); notifications (M5); offline and sync states; QA; APK and demo | — | |

Working decisions for the schedule views (8 Dec 2026): the Plan tab is the schedule, with exams and topics behind "Your exams"; any of **today's** sessions may start early, sessions on future days may not.

### Original 14-day plan (about 24 Nov – 7 Dec 2026, kept for history)

| Day | Work |
|---|---|
| 1 | Foundation: `flutter create`, Git, theme, shared widgets, nav shell, router, smoke test |
| 2 | Firebase setup and auth: email/password, reset, logout, Google |
| 3 | Models, repositories, security rules; exams (with archive/restore/delete) |
| 4 | Topics; availability (with exceptions) |
| 5–6 | Plan generator, its tests and the Generate Plan flow |
| 7 | Daily and weekly schedule; Home |
| 8 | Focus timer, completion, mark topic complete |
| 9–10 | Missed-session confirmation; recovery engine, tests and review UI |
| 11 | Progress and history |
| 12 | Onboarding, profile, themes, character |
| 13 | QA |
| 14 | Buffer, APK, demo |

**Cut order if behind** (owner decides): notifications, then extra themes and characters, then a simplified impact review.

## 9. Current status

- 23 Nov 2026: audit done.
- 24 Nov 2026: owner approved H1–H13; chose MVVM (Riverpod Notifiers as ViewModels), a fresh project in `tendra_app`, a private GitHub repo, and main + develop + feature/* branching.
- Day 1 (`feature/01-foundation`): MVVM folder structure, theme tokens, bundled fonts, shared widgets, bottom-nav shell, router, quick-create sheet, HomeViewModel + tests, smoke tests, BRANCHING.md.
- 4 Dec 2026: Phase 1 audit. Owner priorities: (1) the professor's lab activity — Study Topic CRUD with Cloud Firestore — then (2) Figma UI accuracy, (3) full auth, (4) remaining MVP.
- 4 Dec 2026 (`feature/02-auth`): Firebase setup committed. Minimal email/password sign-up/sign-in/sign-out with a router guard; minimal exam create + list (S12, S14; Plan tab shows the exam list until the S10 hub exists); Study Topic CRUD (S15 list, S16 form) under `users/{uid}/exams/{examId}/topics`; `firestore.rules`; fake-repository tests.
- Left out on purpose for now: onboarding (S02–S04), forgot password, Google Sign-In, School level and Target grade fields, exam time, exam edit/archive/delete.
- 8 Dec 2026 (`feature/05-notebook-foundation`): owner approved the Growing Notebook handoff, D1–D4 and `flutter_svg`. Feature Group 1 (foundation) built: tokens, type styles, the three buttons, the new bottom nav, the shared components, Pip and status SVGs, the debug component gallery, and widget tests. Existing auth, exam and topic screens keep their old layout until their own group; they already pick up the new colours and button shape.
- Still not done from before: `firestore.rules` has not been confirmed as deployed, and topic CRUD has not been checked on a phone.
- 8 Dec 2026: component gallery checked on the owner's phone (TECNO POVA 7 Ultra 5G, Android 16, 388 dp wide, system text at 1.0×). Fonts, SVGs, the nav, the saving spinner and the Quick Create sheet all work; no Flutter errors in the log. Larger system text was not checked on the phone (widget tests cover 2×).
- 8 Dec 2026 (`feature/06-auth-onboarding`): owner approved the Feature Group 2 plan and its seven decisions. Built: Welcome (AUTH-01), three onboarding pages (AUTH-02a–c, shown each time "Create account" is tapped; nothing is stored), Sign in (AUTH-04/05/10), Sign up (AUTH-08/09), Forgot password and "Check your email" (AUTH-06/07), the shared `AuthPage` layout, the new text-field look, the "spinner plus words" button state, and Figma error wording in `authExceptionFor`.
  - Decisions: name limit stays 80; "School level" left out (O-5 open); offline banner deferred to Group 11; Welcome uses the large Pip niche; no `shared_preferences`.
  - Google Sign-In is coded but switched off by `FeatureFlags.googleSignIn` (`lib/utils/feature_flags.dart`). Turn it on only after the owner enables the Google provider in Firebase, adds the debug SHA-1 and replaces `android/app/google-services.json`. The "G" mark is a placeholder; Google's official asset is needed before a public release.
  - No Firestore field or security-rules change.
- 8 Dec 2026 (`feature/07-home`): Welcome restored to the owner's earlier design (wordmark, sprout emblem, two-tone tagline; this replaces the large Pip niche on Welcome), new sign-in and onboarding look, motion tokens. Google Sign-In switched on: Google provider enabled, debug SHA-1 registered, `google-services.json` refreshed. First-time Home (HOME-02): next step panel, exam tree (`ExamTree`: brown branches per topic, green leaves, yellow for today's), empty week. D1 changed: Quick Create sits in the centre of the nav.
- 8 Dec 2026 (`feature/08-availability-plan`): Study times (M15; screen proposed for O-7) and plan generation (pure-Dart engine in `lib/domain/scheduling/plan_generator.dart`, review before save, one batched write, superseded instead of deleted, M17). New Firestore paths `availability/weekly` (+ `exceptions/`), `sessions`, `plans` with security rules and emulator tests (passing). Settled here: at most 4 study times a day, 15 minutes minimum, date changes within a year; 30-minute sessions, a remainder under 15 minutes joins the previous session, topics take turns, at most 2 sessions of one topic a day, earliest exam first, today's remaining study time is used.
  - The security rules for the new paths must be deployed (with the owner's OK) before saving works on a phone.
  - Re-planning used each topic's full estimate until the focus timer existed; since module 2 it plans estimate minus credited minutes.
- 8 Dec 2026 (`feature/09-schedule-views`): roadmap reordered around the daily loop (§8). Module 1 built: Today's focus on Home, the Plan tab as the schedule (day and week views, session details), exams behind "Your exams". Week navigation keeps the week view.
- 8–9 Dec 2026 (`feature/10-focus-session`): module 2 built (M8). Owner decisions:
  - Timer behaviour is a student setting (`users/{uid}/settings/preferences`, field `timerMode`: `stop` | `continue`, default `stop`). "Stop and ask" pauses at the planned time and offers Finish or Keep going; "Keep going" counts past it. A session is completed only by Finish.
  - Leaf remainder rule (D4 closed): leaves = an exam's credited minutes ÷ 30, rounded down; leftovers carry over. Credited minutes = focused minutes of completed and partly done sessions only. **Replaced on 9 Dec 2026 by M23** (see below).
  - "Mark topic complete?" is offered once a topic's credited minutes reach its estimate; never automatic (PD-002).
  - Interrupted: a session still `in_progress` that was not opened in this app run is marked `interrupted` at app start; the student confirms "I finished it" or "I did part of it" with their focused minutes (5-minute steps, at most 600).
  - Session fields added: `startedAt, pausedAt, pausedSeconds, focusedMinutes, endedAt, interruptedAt`. Security rules allow only the timer transitions; completed sessions never change.
  - To confirm: full `flutter test` run, `npm test` for the rules, and deploying `firestore.rules` (owner's OK).
- 9 Dec 2026: module 2 committed on `feature/10-focus-session` (189 tests passed). `feature/11-missed-sessions` created from it.
- 9 Dec 2026 (`feature/11-missed-sessions`): module 3 decisions approved by the owner:
  - Missed has its own mark: a Bark ring with a small diagonal slash (`assets/status/missed.svg`), never the interrupted mark, always with its words. In week tracks a missed session is an empty block outlined in Bark.
  - A passed session can be confirmed Done or Partly done without the timer. The planned length is shown only as a suggestion; the student confirms or edits the focused minutes (the number is on the save button). Only confirmed minutes are credited.
  - "Mark all as missed" is a quiet action shown when 2 or more sessions need confirmation. It asks first, changes only sessions that still need confirmation, in one batch, and keeps their history.
  - Stored: `status` (missed | partial | completed), `focusedMinutes` (0 for missed, 1–600 otherwise) and `confirmedAt`. Rules allow this only from `planned` after the planned end.
- 9 Dec 2026: **leaf rule changed (M23, DEC-001 v1.3, CHG-001 C-025), replacing the 30-minute rule and D4.** The owner found the 30-minute rule too hard for students to follow.
  - A completed session with at least 15 confirmed focused minutes grows exactly one leaf, whatever its planned or actual length. Under 15 minutes: no leaf.
  - Partly done (ended early) sessions grow no leaf, but their focused minutes still count towards study time and preparation progress. Missed sessions grow no leaf and credit no minutes. Moved (superseded) sessions grow none; their replacement can. Interrupted sessions grow none until confirmed: confirmed completed follows the 15-minute rule, confirmed partly done grows none. Sessions that need confirmation grow none until confirmed. Done without the timer follows the 15-minute rule on the confirmed minutes.
  - A session never grows more than one leaf, including after retries, reopening, sync or duplicate saves (leaves are counted per session id; only a running session can be finished; completed sessions never change in the rules).
  - Measures stay separate: leaves = qualifying completed sessions; focused minutes = confirmed study time; preparation progress = credited minutes ÷ estimate; confidence = self-rating. Leaves never feed progress or readiness.
  - Wording: "Finish a session, grow a leaf.", "Your Biology tree grew a leaf.", "12 sessions completed.", "95 of 240 minutes studied." No "next leaf in X minutes" and no leftover minutes.
- 9 Dec 2026: module 3 and M23 committed on `feature/11-missed-sessions` (203 tests passed); `feature/12-recovery` created from it.
- 9 Dec 2026: **recovery decisions approved (DEC-001 M24, CHG-001 C-027/C-028).**
  - Design: Concept A "The bend" (Figma page "Recovery Redesign Exploration – Tendra", frames A1–A5) approved under H13. Keep schedule changes the main focus; the path drawing supports, never overpowers; old vs new times easy to compare; waiting work has its own state; counts easy to read; no extra decoration. Copy as approved ("Your week, gently rearranged.", minutes summary, "Don't move these sessions"); sample numbers are illustrative, computed in the app.
  - Storage: `users/{uid}/recoveries/{id}`, stored the first time the review is opened (Home may show a calculated reminder before that). Status `pending` → `accepted` | `modified` | `rejected` | `superseded`; never deleted.
  - Accept rechecks every time and conflict; if any is invalid, supersede, generate a fresh pending proposal, explain why, ask again. Never apply invalid times.
  - "Not now" is not rejection: proposal stays pending, plan unchanged, Home entry stays.
  - Reject = quiet link "Don't move these sessions" + dialog "Keep your current plan?" (Keep current plan / Go back). Afterwards: status rejected, kept in history, nothing moved or deleted, the same sessions are not offered again automatically, their minutes stay in the topic's remaining work for the next plan.
  - A new plan supersedes a pending proposal (O-3). Leftovers: same-topic first; under 15 combined may be planned as 15; only focused minutes are credited.
  - No other recovery behaviour without the owner's approval.
- **Next task:** module 4 (recovery): engine and tests first, then data and rules, then the A1–A5 screens.
