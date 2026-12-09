# Tendra — Handoff to Claude Code (7 Dec 2026)

Written by Claude (claude.ai session) for the next Claude Code session.
Read `CLAUDE.md`, `docs/README.md` and `docs/governance/TENDRA-DEC-001_Product_Decision_Log_v1.2.md` first.
This `handoff/` folder is temporary: never commit it.

## Project Owner rules for this work (all still apply)

- Preserve all existing work. No `git reset`, `git clean`, `git stash`, discarding or overwriting.
- Run Git commands **one at a time** and check each output before the next.
- **Do not deploy Firestore rules** and **do not modify production Firebase data** (project `tendra-c950f`) without explicit approval.
- Never claim tests passed unless you ran them and saw the result.
- Screens without a Figma design need the owner's approval before they are built (H13).
- Beginner-friendly explanations; one testing step at a time; list changed files.

## Current state (verified from the Git data, not by running git on this PC)

- Branch `feature/03-docs` = `feature/02-auth` = commit `b64af24` (Firebase setup). Nothing staged.
- All auth / exam / topic CRUD work is **uncommitted**.
- `flutter analyze` (via Dart tooling): no errors. **`flutter test` has never been run** on the current code.
- Topic confidence made optional (DEC-001 M12 / Annex A R-03, C1–C9) in: `firestore.rules`, `lib/domain/models/topic.dart`,
  `lib/data/services/topic_firestore_service.dart`, `lib/ui/topics/widgets/topic_form_screen.dart`,
  `lib/ui/topics/widgets/topics_screen.dart`, `test/domain/models/models_test.dart`, `test/ui/topics/topic_crud_flow_test.dart`.
- The live rules on `tendra-c950f` still require `confidence` (they match the previous local file). Until the new rules are
  deployed, saving an **unrated** topic on the phone will fail with "Firestore refused the change".
- `firestore_rules_test/` (approved, dev-only Node packages `@firebase/rules-unit-testing` and `firebase`): 23 emulator tests,
  **never run yet**. Uses project id `demo-tendra` (emulator only).
- `docs/development/TENDRA-CHG-001_…_v0.1.md` has new entries C-023 (temporary branching exception) and C-024 (rules change, not deployed).

## Task 1 — Save the work in two commits (owner-approved, 7 Dec)

Run one at a time; stop and show the owner anything unexpected.

```
git status --short --branch
```
Expect `## feature/03-docs`; exactly 10 ` M` lines: `CLAUDE.md`, `firebase.json`, `lib/routing/router.dart`, `lib/routing/routes.dart`,
`lib/ui/home/view_models/home_view_model.dart`, `lib/ui/home/widgets/home_screen.dart`, `lib/ui/profile/widgets/profile_screen.dart`,
`lib/ui/shell/widgets/quick_create_sheet.dart`, `test/app_smoke_test.dart`, `test/ui/home/home_view_model_test.dart`;
`??` only under `docs/`, `lib/`, `test/`, plus `firestore.rules`, `firestore_rules_test/`, `handoff/`. No ` D` lines.

**Commit A** (on `feature/03-docs`, documentation only):
```
git add docs
git status --short
git commit -m "docs(governance): DEC-001 v1.2 draft, Annex A, CHG-001, design evolution note"
```
Staged must be only the 8 untracked docs files: `docs/README.md`, CHG-001 v0.1, DEC-001 v1.2, Annex A v0.1/v0.2/v0.3, Design Evolution Note v0.1/v0.2.

**Commit B** (new branch; owner-approved exception: not from `develop`, see CHG-001 C-023):
```
git switch -c feature/04-mvp-core
git add firebase.json firestore.rules lib test
git status --short
git commit -m "feat(core): email auth, exams, topic CRUD, security rules and tests"
```
After `git add`, the only remaining ` M` must be `CLAUDE.md` (keep it **uncommitted** — owner decision).
`firestore_rules_test/` and `handoff/` stay uncommitted. CRLF→LF warnings are normal.

Report: current branch, both commit hashes, `git status --short`, remaining uncommitted files.

## Task 2 — Run the checks that have never run

1. `flutter analyze`, then `flutter test`. Fix any failures (the topic tests changed for optional confidence).
2. Rules tests: `cd firestore_rules_test`, `npm install`, `npm test` (needs Java 11+ and the Firebase CLI; first run downloads the emulator).
   Show the result. If all 23 pass, show the owner the exact command below and **wait for approval**:
   `firebase deploy --only firestore:rules --project tendra-c950f`
3. After the tests pass, commit `firestore_rules_test/` separately (its `.gitignore` keeps `node_modules/` out).

## Task 3 — Forgot password (drafted, NOT applied)

`handoff/forgot-password-draft.patch` (checked: `git apply --check` succeeds on the current files).
Adds: "Forgot password?" link on Sign In (passes the typed email in memory via `extra`, never in the URL);
`/forgot-password` route (signed-out page); `ForgotPasswordViewModel`; `ForgotPasswordScreen` (design-pending:
reuses the Sign In layout); `AuthRepository.sendPasswordReset` that treats `user-not-found` as success (no account
enumeration); fake repository support; 3 widget tests in `test/ui/auth/forgot_password_flow_test.dart`.

Before applying: get the owner's approval of the design-pending layout. Then
`git apply handoff/forgot-password-draft.patch`, `flutter analyze`, `flutter test`, phone test, commit on `feature/04-mvp-core`.

## After that (recommended order)

1. Google Sign-In — needs the debug SHA-1 registered in Firebase and the Google provider enabled: both are
   Firebase setting changes that need owner approval.
2. Exam management: details screen, edit, archive/restore, delete with confirmation (rules currently block exam delete),
   optional `examTime` stored as `HH:mm` (M22).
3. Availability (M15: multiple windows per day, exceptions; S17 design extension needs approval).
4. Pure-Dart scheduling engine in `lib/domain/scheduling/` with unit tests for every rule, then plan generation.
5. Schedule and timer, missed-session recovery (M16–M20), progress (M13), settings (M21).

Open items that will block later work (ask the owner): O-4 notification defaults, O-6 progress aggregation,
O-9 credited minutes for confirmed interrupted sessions, O-10 recovery-proposal statuses.
