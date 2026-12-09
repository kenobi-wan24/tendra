# Tendra — Claude Code handoff (design → implementation)

Prepared 2026-12-08. Put this file in the repo root (or `docs/`), then paste the kickoff prompt at the bottom into Claude Code.

## 1. Project facts

- **App.** Tendra, an adaptive study planner. Tagline: "Grow at your own pace."
- **Users.** Senior high school, college and university students, mainly in the Philippines.
- **Repo.** `C:\Users\Kenneth\Documents\FlutterProjects\tendra_app`.
  - Last known branch: `feature/04-mvp-core`.
  - There may be uncommitted work. Preserve it.
- **Firebase.**
  - Project: `tendra-c950f`.
  - Android package: `com.kenneth.tendra`.
- **Code layout seen earlier.**
  - `lib/ui` has `auth`, `core`, `exams`, `home`, `plan`, `profile`, `progress`, `shell` and `topics`.
  - Riverpod view models.
  - GoRouter in `routing/router.dart`.
  - `data/repositories`, `data/services`, `domain/models`.
- **Context.** This is an academic MVP (BSIT CCE106/L). Monetization is out of scope.

## 2. Status of the design

- **Figma file.** "Tendra - Mobile Study Planner", file key `LbHOafs55uaXx5HGclDTZ3`.
- **New direction.** "The Growing Notebook". Page: **Visual Redesign Exploration – Tendra** (node `96:2`). It contains:
  - The diagnosis and art direction boards.
  - Component concepts, named `Tendra 2 / …`.
  - Redesigned Home, Plan (Day and Week), Progress and Profile.
  - Empty and loading concepts.
- **Content and states for every other screen.** Page **Screens – Academic MVP** (`52:4`). It has 83 frames: AUTH, HOME, EXAM, TOP, AVL, PLAN, SES, REC, PRG and SET, each with a spec frame.
  - Build these in code using the new components and house rules.
  - Do not start another Figma redesign pass.
- **Approval.** On 2026-12-08 Kenneth said "start implementing". The four decisions below were not answered explicitly. **Confirm them with Kenneth before the code depends on them.** Until then, use the default.

| # | Decision | Default until confirmed |
|---|---|---|
| D1 | Quick Create "+" moves from the middle of the nav to a separate square button at the right end | Yes, as drawn |
| D2 | Week bars are scaled to each day's own available time, or every day to the week's longest day | Each day's own available time |
| D3 | Pip lines state only facts from the plan (no praise, streaks or invented stats) | Yes. Kenneth approves the copy |
| D4 | Partly earned leaves | **Replaced 9 Dec 2026 by DEC-001 M23:** one completed session with 15+ confirmed focused minutes = one leaf, so there are no partly earned leaves |

These earlier product decisions are still open. Flag them; don't invent behavior for them:
- O-4, O-5, O-6, O-9 and O-10
- Move-session behavior
- Auto-archive
- Notification scope

**Dependencies that need Kenneth's OK before they are added:**
- DM Serif Display and Manrope, bundled as asset fonts (not downloaded at runtime, so the app works offline).
- `flutter_svg`, for Pip and the icons.

## 3. Design tokens (use these exact values)

### Colors (Figma variable collection "Tendra")

| Token | Hex | Job |
|---|---|---|
| background (Paper) | #F7F2E8 | page |
| surface | #FCF9F3 | nav bar, previews |
| mint | #E9EFE4 | Pip window, up-next panel, Profile stage |
| mint-soft | #F0F4EC | |
| forest | #173F35 | ink, canopy, primary button |
| forest-light | #285949 | secondary ink |
| sage (Leaf green) | #7C9A6D | growth only: done, studied minutes, leaves |
| sunlight | #E9BA52 | "today" or "needs you", at most once per screen |
| sunlight-soft | #F4E4B7 | |
| bark | #8B6250 | ground line, moved, interrupted |
| text/body | #3F4A44 | |
| text/muted | #5F6A62 | |
| text/on-dark | #F7F2E8 | |
| line | #DADDD4 | hairlines |
| error | #B3412F | |
| pip/cream #F8EBD0, pip/outline #7A5444, pip/hood-shade #5E8250, pip/hood-light #A9C29A, pip/blush #E8A38A | | Pip only |

### Accent options

| Accent | Hex |
|---|---|
| Forest (default) | #173F35 |
| Lake | #1F4E5F |
| Plum | #4A3352 |
| Clay | #7A4A2E |

The accent changes buttons and progress fills only. Status colors never change, and the theme never touches scheduling or data.

### Spacing and radius

- **Spacing:** 4, 8, 12, 16, 24, 32 and 48.
- **Radius:** chip 8, input 12, card 16, sheet 28.
- **Buttons:** radius 14. They are not pills.

### Type

| Style | Font | Size / line height |
|---|---|---|
| Numeral XL | DM Serif Display | 64/64, −2% |
| Numeral L | DM Serif Display | 44/48, −1% |
| Headline | DM Serif Display | 36/42, −1% |
| Section | DM Serif Display | 24/30 |
| Pip voice | DM Serif Display Italic | 18/26 |
| Title S | Manrope Bold | 17/24 |
| Body | Manrope Regular | 16/24 |
| Body S | Manrope Medium | 14/20 |
| Label | Manrope SemiBold | 13/18 |
| Caption | Manrope Medium | 12.5/18 (the floor) |
| Nav label | Manrope SemiBold | 12.5/16 |

## 4. Components to build first (Figma names → Flutter widgets)

- **Status node** (`TendraStatusMark`). A 24-px mark.

  | State | Mark |
  |---|---|
  | Done | sage leaf |
  | Planned | forest ring |
  | Partly done | half-filled ring |
  | Interrupted | bark broken ring with pause bars |
  | Moved | bark disc with an arrow |
  | Needs confirmation | sunlight disc with "?" |

- **Status label.** The mark plus words, for example "Moved here from Tue, 4:00 PM". Color never carries meaning alone.
- **Session row.**
  - Layout: a 68-px time gutter, a 30-px stem column (a 2-px line plus the status mark), then the content (topic in Title S, exam in Body S muted, status words).
  - Partly done adds a 4-px minutes track.
  - "Up next" wraps the content in a mint panel (radius 16, top-left 4) holding the only primary button.
  - Done topics drop to muted.
- **Date day.**
  - A 48-wide cell: weekday caption, a 40-px date disc, and an 18×4 load bar.
  - Today: outlined disc and a sunlight bar.
  - Selected: forest disc.
  - Unavailable: muted, struck through, no bar.
- **Week day row.** Day label, a track, and minutes plus words on the right. The track is the day's available minutes, and the segments are sessions. Unavailable days get a dashed track and the word "Unavailable".
- **Load segment.** One color per state: done sage, partly done sage 50%, planned mint with a forest-light outline, moved bark 75%, to confirm sunlight.
- **Prep branch.** One segment per topic, filled by studied ÷ estimated minutes. Build it as a value-driven widget.
- **Exam countdown.** Numeral L days plus "days to go", then the exam name, the date, a Prep branch and a "57% of planned study time done" caption. It sits on a hairline, not a card.
- **Button.**

  | Style | Look | Height |
  |---|---|---|
  | Primary | forest fill | 52 |
  | Secondary | 1.5 px forest outline | 52 |
  | Quiet | underlined text | 44 |

- **Bottom nav.**
  - Four tabs: Home, Plan, Progress and Profile.
  - The active tab gets a sunlight dot plus a bold forest label. Inactive tabs are muted.
  - Quick Create is a 56-px forest rounded square (radius 18) at the right end (D1).
  - Height 84 plus the safe area.
- **Pip niche.**
  - An arch window: top radius = width / 2, mint fill, a 2-px bark ground line. Sizes are L 168×184, M 112×124 and S 64×72.
  - Pip sits inside. It is the only way Pip appears, at most once per screen.

## 5. House rules

- Lists sit on the page with hairlines. Boxes are only for things the user acts on.
- Write sentences, not dot-joined fragments.
- One primary button per screen.
- Status is always a mark plus words.
- Pip never appears in lists, the nav or charts.
- Touch targets are 44 px or more. Text is 12.5 px or more. Support system text scaling.
- No gradients, glassmorphism, heavy shadows or decorative leaves or blobs.

## 6. Scheduling rules (never break these)

- Never schedule a topic on or after its exam date.
- Never exceed the student's daily available study time.
- Preserve completed sessions.
- Show what changed when a plan is reorganized.
- Warn when the remaining workload can't fit.
- Never silently remove topics or sessions. Pause or flag them and offer to restore.
- Theme choice never affects scheduling, data or progress.
- Plan progress (planned minutes done) is separate from confidence (self-rated). Never invent scores, streaks or stats.
- Leaves (DEC-001 M23, 9 Dec 2026; replaces "one leaf per 30 focused minutes"): one completed session with at least 15 confirmed focused minutes grows exactly one leaf. Partly done, missed, moved and unconfirmed sessions grow none. Planned minutes and completed topics never add leaves. Leaves never feed progress or readiness. Wording: "Finish a session, grow a leaf." / "Your Biology tree grew a leaf."

## 7. Working rules

- **Before coding**, do a read-only audit:
  1. Git branch and status.
  2. Implemented features and reusable code.
  3. A map from each screen to its route, widget, ViewModel, repository and data source.
  4. Missing functionality and dependencies.
  5. Firebase: Auth, Firestore models, repositories and the current security rules.
  6. Open decisions.
- **Then** write the implementation plan. Stop for Kenneth's OK.
- **Build order, one feature group at a time:**
  1. Foundation: tokens, components, navigation.
  2. Auth and onboarding.
  3. Home.
  4. Exams and topics.
  5. Availability.
  6. Plan generation and scheduling.
  7. Sessions and timer.
  8. Missed-session recovery.
  9. Progress, history and leaves.
  10. Profile, settings and personalization.
  11. Loading states, animation and polish.
- **Don't replace working code unnecessarily.** Reuse the existing business logic and CRUD.
- **Keep it beginner-readable.** Use small widgets, keep the UI separate from the scheduling logic, and keep tokens in one place.
- **Git.** Commit at a safe checkpoint before and after each group. Never run `reset --hard`, `clean`, `stash` or other destructive commands.
- **Ask first** before adding any package. Don't deploy Firestore rules or change Firebase or production configuration without explicit approval.
- **Never claim tests passed** without running them. Prefer a physical Android device.
- **Definition of done:** the approved UI, working interactions, correct data handling, validation and error handling, loading and empty states, tests that pass, and on-device verification.
- **After each group, report:** what was implemented, the files changed, the tests run (with output) and the remaining issues.

## 8. Kickoff prompt (paste into Claude Code)

> Read TENDRA_CLAUDE_CODE_HANDOFF.md fully. We are starting Flutter implementation of Tendra from the approved "Growing Notebook" direction.
>
> 1. Confirm decisions D1–D4 and the two dependencies with me first, in one short question.
> 2. Do the read-only audit in section 7. Report it as a table: each screen group mapped to its route, widget, ViewModel, repository, data source and status (exists / partial / missing). Include the Firebase and security-rules findings and the open decisions.
> 3. Propose the implementation plan for Feature Group 1 (foundation: tokens, components, navigation), with the files you will add or change. Stop for my approval before writing code.
>
> If the Figma MCP is connected, use file `LbHOafs55uaXx5HGclDTZ3`, page "Visual Redesign Exploration – Tendra", to check the components and screens.
