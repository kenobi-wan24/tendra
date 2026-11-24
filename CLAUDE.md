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
| `design/figma/*.pdf` | 31 Figma screen exports | Visual reference only, not all final |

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
- **ViewModels** (`lib/ui/<feature>/view_models/`) are Riverpod `Notifier` / `AsyncNotifier` classes (no code generation). They hold immutable UI state and expose commands (methods) the View calls. One ViewModel per screen that has logic.
- **Repositories** (`lib/data/repositories/`) are the single source of truth per data type; **Services** (`lib/data/services/`) wrap Firebase. ViewModels use repositories only.
- **Domain** (`lib/domain/models/`, `lib/domain/scheduling/`) is pure Dart: models with hand-written `fromMap`/`toMap` (no freezed/json_serializable) and the scheduling engine.
- **Navigation:** GoRouter (`lib/routing/`), shell route for the bottom nav: Home / Plan / + (Create) / Progress / Profile.
- **Time:** read "now" through `clockProvider` (`lib/utils/clock.dart`) so tests can fix the time.
- **Imports:** always `package:tendra/...` (lint `always_use_package_imports`).
- **Packages:** `flutter_riverpod`, `go_router`, `intl` now; from Day 2 `firebase_core`, `firebase_auth`, `google_sign_in`, `cloud_firestore`. Later, only if time allows: `flutter_local_notifications`. Ask before adding any other package.
- **Fonts:** DM Serif Display and Manrope, bundled as assets.

```
lib/
  main.dart, app.dart
  routing/                    routes.dart, router.dart
  ui/core/themes/             colours, theme
  ui/core/ui/                 shared widgets
  ui/shell/widgets/           bottom nav, app shell, quick-create sheet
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
- `users/{uid}/topics/{id}` (has `examId`)
- `users/{uid}/availability/weekly` plus `exceptions/`
- `users/{uid}/sessions/{id}` (has `examId` and `topicId`)

Rules and data handling:
- Security rules: a user can access only their own documents (`request.auth.uid == uid`).
- Plan and recovery writes use one batched write.
- Exam date is stored as `yyyy-MM-dd`; timestamps are stored as UTC and displayed in local time.
- Scheduling runs on the device. No Cloud Functions (stay on the free Spark plan).
- Offline: rely on Firestore's offline cache. Block exam, availability and plan edits while offline.

## 5. Visual system (from Figma)

**Colours:**

| Token | Hex |
|---|---|
| Background (ivory) | `#F7F2E8` |
| Primary (forest) | `#173F35` |
| Surface | `#FCF9F3` |
| Sage | `#7C9A6D` |
| Sunlight (pale) | `#F4E4B7` |
| Mint tint | `#F0F4EC` |
| Warm brown / bark accent | `#8B6250` |
| Gold leaf accent | `#E9BA52` |

**Typography and components:**
- Headings: serif (DM Serif Display), with italic brown emphasis words. Interface text: sans (Manrope).
- Small uppercase letter-spaced "eyebrow" labels above titles.
- Rounded cards and full-width dark pill buttons.

**Rules:**
- Do not redesign or substitute generic dashboard UI.
- For screens without a Figma reference, propose a design in this visual system and get approval first.

**Missing designs:** login, forgot password, Google Sign-In, archive/restore/delete exam, exam time, availability exceptions, schedule-impact review, plan scope selection, "can't fit" warning, missed/partial/completed confirmation, recovery proposal with original vs. proposed dates and reject, timer paused/interrupted, mark-topic-complete, multi-exam views, and empty/loading/error/offline/sync states.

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
| H7 | Availability | Time windows per weekday / Sat / Sun plus date exceptions; no separate daily cap |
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

## 8. 14-day plan (about 24 Nov – 7 Dec 2026)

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
- **Next task:** Day 2 — `feature/02-auth`: Firebase project + authentication.
