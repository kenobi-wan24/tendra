# Chapter-to-Decision Reconciliation Register

*Annex A to the review of TENDRA-DEC-001 v1.2*

## Document Control

| Field | Details |
|---|---|
| Title | Chapter-to-Decision Reconciliation Register |
| Relationship | Annex to the review of TENDRA-DEC-001 v1.2. No separate document ID assigned (Project Owner may assign one). |
| Version | 0.3 |
| Status | **Working Draft — pending Project Owner review.** Records the Project Owner's reconciliation decisions D1–D9 (6 Dec 2026) and O-1 to O-3 (7 Dec 2026). Changes nothing in the submitted chapters or the implementation. |
| Prepared by | Claude (documentation assistant), for Project Owner review |
| Date | 7 December 2026 |

## Revision History

| Version | Date | Description | Status |
|---|---|---|---|
| 0.1 | 6 Dec 2026 | First version: five differences (R-01 to R-05) between the submitted Chapters 1 and 2 and the approved decisions, with implementation evidence. | Superseded (file kept) |
| 0.2 | 6 Dec 2026 | Records decisions D1–D9. R-01 to R-05 marked resolved. R-03: exact implementation changes for optional confidence (C1–C12). R-04: final four-category session model and transitions, plus open items O-1 to O-3. Note that decision G4 applies to sessions, not proposals. | Superseded (file kept) |
| 0.3 | 7 Dec 2026 | O-1, O-2 and O-3 approved and incorporated into R-04 (DEC-001 M20). Remaining open items renumbered in §6. | Working Draft |

## 1. Purpose and Rules

The submitted academic document (*Tendra: An Adaptive Study Planner Mobile App for Senior High School and College Students*, Chapters 1 and 2, CCE106/L, November 2026) was written before the decisions of 4 and 6 December 2026. This register records where it differs from the approved decisions in DEC-001 v1.2, so that neither side is changed silently.

- Approved decisions are **not** changed to match the older chapters.
- The submitted chapters are **not** edited to match the implementation.
- Each difference is now resolved by a Project Owner decision (D1–D9, 6 Dec 2026), recorded in DEC-001 v1.2. Items still marked *proposed* or *open* need approval.
- The academic explanation of these differences is the **Design Evolution Note** (`docs/submission/`). The submitted PDF is not modified.

## 2. Sources Inspected

| Source | What was checked |
|---|---|
| Chapters 1 and 2 (PDF, 41 pages) | Full text. Page numbers below are the **printed** page numbers. |
| Figma exports | Rendered as images: **S17** Daily Availability (`Availability.pdf`), **S23** Progress Overview (`Progress.pdf`), **S05** Sign Up (`Sign-up.pdf`). Other screens: chapter descriptions only. |
| Implementation | `firestore.rules` (identical to the deployed rules, CHG-001 C-011), `lib/domain/models/` (topic, exam, app_user), `lib/ui/topics/`, `lib/ui/exams/widgets/exam_form_screen.dart`, `lib/ui/auth/widgets/sign_up_screen.dart`, `lib/data/services/user_firestore_service.dart`, `pubspec.yaml`, related tests. Read only; nothing changed. |
| Decisions | DEC-001 v1.2 Working Draft (PD-001–PD-010, M1–M22), PRD-001 v1.2 |
| Additional code checked for v0.2 | `lib/data/services/topic_firestore_service.dart`, `lib/domain/validation/validators.dart`, `lib/ui/topics/view_models/topic_form_view_model.dart`, `test/fakes/fake_repositories.dart`, `test/ui/topics/topic_view_models_test.dart` |

## 3. Classification Used

| Classification | Meaning |
|---|---|
| **Intentional product change** | An approved decision deliberately differs from the submitted chapters. |
| **Implementation defect** | The code does not match an approved decision or the submitted design, and nothing approved supports the difference. |
| **Implementation not yet done** | Approved, deliberately deferred, not built yet. Not a defect. |
| **Specification gap** | Neither the chapters nor the decisions define the behavior precisely enough to build or test it. |

## 4. Summary

| ID | Difference | Classification | Resolution (6 Dec 2026) | Implementation | Academic document |
|---|---|---|---|---|---|
| R-01 | Meaning of "preparation readiness" | Intentional product change, plus a specification gap | **Resolved:** M13 kept (D2 note); exam-level readiness as rating counts (D3) | Not built yet | Covered by the Design Evolution Note (item 1) |
| R-02 | "Minutes per day" input and daily limit | Intentional product change; S17 needs a design extension | **Resolved:** M15 kept (D2 note); multiple windows per day (D4) | Not built yet; S17 extension pending in UX-001 | Covered by the Design Evolution Note (item 2) |
| R-03 | Confidence required in code and rules | Specification gap that produced an **implementation defect** | **Resolved:** M12 clarified, field omitted when not rated (D1) | **Defect open:** changes C1–C12 to be scheduled | Covered by the Design Evolution Note (item 3) |
| R-04 | Session status set | Specification gap | **Resolved:** M20 (D5, D6; O-1 to O-3 approved 7 Dec) | Not built yet | Covered by the Design Evolution Note (item 4) |
| R-05 | `schoolLevel`, `examTime`, `settings`, target grade | Not yet built (`schoolLevel`, `examTime`); specification gap (`settings`); intentional change (target grade) | **Resolved:** M14 details, M22, M21; themes deferred (D7, D8) | Not built yet | Covered by the Design Evolution Note (item 5) |

---

## R-01 — Preparation Readiness

**References in the submitted chapters**

| Location | Exact text |
|---|---|
| Ch. 1 §II Purpose and Value Proposition, p. 1 | "Tendra keeps four measures separate: actual study activity, explicit topic completion, workload preparation, and preparation readiness. Preparation readiness is an estimate of how much of the planned work has been prepared; it is not proof of mastery." |
| Ch. 1 §IV.3 Study Session Management and Progress Tracking, p. 3 | "workload preparation (planned minutes already studied), and preparation readiness (an indicator, not proof of mastery)" |
| Ch. 1 §IV.1 Exam and Topic Management, p. 2 | "an exam list that shows the days remaining and preparation readiness" |
| Ch. 2 Table 6, pp. 16–17 | S12 Exams: "readiness"; S13 Exam Details: "readiness"; S22 Session Complete: "readiness"; S23 Progress Overview: "Exam readiness, a tree illustration with branches and percentages" |
| Ch. 2 §VI.D Table 7 item 16, p. 21 | "Separate presentation of the four progress measures … A clear separate display of workload preparation is design-pending." |
| Ch. 2 §VI.D note, p. 21 | "The sample data shown on the screens (for example, the readiness percentages) is illustrative only" |
| Ch. 2 Table 18 TC-43, p. 39 | "Study activity, topic completion, workload preparation, and preparation readiness are shown separately. Readiness is not described as mastery." |
| Figma S23 (image) | Large "64% ready" figure; per-branch percentages (Cell Structure 100%, Cell Division 58%, Genetics 20%) |

**Relevant approved decisions:** PD-006 (four separate indicators; a qualified readiness indicator that is not proof of mastery). **M13** (6 Dec 2026): preparation progress = credited focused minutes ÷ estimated workload, capped at 100% per topic, shown as "X% of estimated study time completed"; readiness = the student's self-rated confidence, shown as a descriptive label, **never a calculated percentage**.

**Current implementation:** none. No progress or readiness calculation exists. The Progress tab is a placeholder.

**Analysis**

- The chapters define "preparation readiness" as an estimate of planned work prepared. That is almost the same quantity as their "workload preparation" (planned minutes already studied), so two of the chapters' four measures overlap.
- M13 keeps four separate measures but gives readiness a distinct meaning: the student's own rating.
- Terminology map: chapter "**workload preparation**" ≈ M13 "**preparation progress**". Chapter "**preparation readiness**" → M13 "**readiness** (self-rated label)".
- Small calculation difference: the chapter uses "planned minutes already studied"; M13 uses credited focused minutes (including partial and interrupted sessions) against the topic's **estimated** workload.
- Figma S23's "64% ready" is a calculated readiness percentage, which M13 does not allow. It must not be built as drawn.

**Classification:** Intentional product change (M13, approved 6 Dec 2026, after submission). Also a **specification gap**: M13 defines readiness per topic, but the chapters and Figma show readiness for a whole **exam** (S12, S13, S23). How to summarize several topic labels, or show an unrated topic, is not defined (see R-03).

**Resolution — RESOLVED 6 Dec 2026:** M13 kept as the intended behavior, with a note that it differs from Ch. 1 §II and §IV.3 (D2). Exam-level readiness is shown as counts of topic ratings, for example "3 of 5 topics rated High · 1 not rated"; no readiness percentage (D3). Recorded in DEC-001 M13. Steps 2–4 below are now carried into SRS-001, UX-001 and TST-001.

**Proposed resolution (v0.1, kept for history)**

1. Keep M13 unchanged. Add a note to M13 in DEC-001 v1.2 that it intentionally differs from Ch. 1 §II and §IV.3.
2. SRS-001: define the exam-level readiness display without inventing a number, for example a count such as "3 of 5 topics rated High · 1 not rated". Needs approval.
3. UX-001: propose a replacement for the S23 "% ready" element and for "readiness" on S12, S13 and S22, in the existing visual system (H13). Needs approval.
4. TST-001: rewrite TC-43 to test M13's labels and calculation.

**Affected documents:** DEC-001 (note), PRD-001 v1.3 §6.10, SRS-001 (FR-PROG), UX-001 (S12, S13, S22, S23, S24), DBD-001 (readiness is computed, not stored), TST-001 (TC-43 and new cases), RTM-001.

**Affected implementation files (future):** `lib/ui/progress/`, `lib/ui/exams/widgets/exams_screen.dart` and the exam details screen if they show readiness, `lib/ui/home/` (S06 progress bar). No existing file is wrong today.

**Academic document:** **explanatory note recommended.** It should state that "preparation readiness" now means the student's self-rated readiness label, and that "workload preparation" is shown as "X% of estimated study time completed".

---

## R-02 — Daily Minutes and the Daily Limit

**References in the submitted chapters**

| Location | Exact text |
|---|---|
| Ch. 1 §IV.2 Adaptive Study Plan Generation, p. 2 | "The student sets flexible weekly availability (study days, minutes per day, and preferred time windows)"; Flutter elements: "a stepper or Slider for minutes" |
| Ch. 1 §IV.4 Missed-Session Recovery, p. 3 | "the daily limit is respected" |
| Ch. 2 Table 3 (S17), p. 12 | #2 "Seven day chips (M to S)"; #3 "Daily study time — Stepper with the minutes available per day (for example, 60)"; #4 "Preferred windows — Time ranges for weekdays and Saturday" |
| Ch. 2 Table 8 step 5, p. 22 | "Selects the days available, the minutes per day, and the preferred windows … Validates that at least one day and a positive number of minutes are set." |
| Ch. 2 Table 8 step 8, p. 23; UC5 main flow 8, p. 28 | "places them within the daily limit without overlaps" |
| Ch. 2 UC5 precondition 4, p. 28 | "Availability is saved (at least one study day with a positive number of minutes)." |
| Ch. 2 Tables 11 and 12, UC4, pp. 26, 30 | "Set weekly study days, minutes per day, and preferred windows, and add date-specific exceptions." |
| Ch. 2 Table 15, p. 33 | `users/{uid}/availability`: "weekly days, minutes per day, preferred windows, date exceptions" |
| Ch. 2 Table 18, pp. 37–38 | TC-15 "60 minutes per day"; TC-16 "set 0 minutes"; TC-18 "Change the minutes per day"; TC-25 "Daily limit respected … Set 60 minutes per day" |
| Figma S17 (image) | Day chips M–S, with Sunday off. "Daily study time" stepper: **60 minutes per day**. Preferred windows: **Weekdays 4:00 PM–6:00 PM** and **Saturday 9:00 AM–12:00 PM** only. No Sunday window. No exceptions. |

**Relevant approved decisions:** PD-008 (flexible weekly availability, date exceptions, schedule-impact review). **M15** (6 Dec 2026): time windows are the scheduling input; individual windows for each of the seven days; daily minutes are **calculated** from the windows; no separate daily cap; guided, simple setup.

**Current implementation:** none. No availability feature, model, service, or Firestore rule exists, so availability writes are currently denied by default.

**Analysis**

- The chapters and S17 use two inputs (minutes per day **and** windows). The S17 sample shows why they clash: the weekday window is 120 minutes long, but the stepper says 60.
- M15 removes the minutes input. A daily limit still exists as a **calculated** value: the sum of that day's windows (minus exceptions). So "never exceed the available time" still holds, and TC-25 stays valid if its setup is changed to windows.
- S17 offers one weekday window and one Saturday window. M15 requires a window for each of the seven days, so S17 needs a design extension (H13).

**Classification:** Intentional product change (M15). The resulting change to S17 is a **design extension** that needs approval.

**Gaps left for SRS-001**

- Can a day have **one window or several**? M15 says "individual windows for each of the seven days" but not how many.
- Overlap rules, minimum window length, and an exception that ends a window early.

**Resolution — RESOLVED 6 Dec 2026:** M15 kept as the intended behavior, with a note on how it differs from the chapters (D2). Each of the seven days may have **multiple** windows; setup stays guided; exceptions supported (D4). Recorded in DEC-001 M15. The S17 design extension remains to be proposed in UX-001 (open item O-7).

**Proposed resolution (v0.1, kept for history)**

1. Keep M15 unchanged. Add a note to M15 that it intentionally differs from the Ch. 2 S17 description, Table 8 step 5, UC4, UC5 precondition 4, Table 15 and TC-15/16/18/25.
2. UX-001: propose an S17 extension with a guided per-day setup (for example, "Same as Monday" copy actions), a **calculated** "X minutes on Mondays" display instead of the stepper, and an entry point for date exceptions (Table 7 item 7). Needs approval.
3. SRS-001: replace "positive number of minutes" validation with "at least one valid window".
4. DBD-001: define the availability structure (Table 15 shows one `availability` document; `CLAUDE.md` §4 proposes `availability/weekly` plus `exceptions/`).

**Affected documents:** DEC-001 (note), PRD-001 v1.3 §6.5, SRS-001 (FR-AVAIL, FR-PLAN), UX-001 (S17, S09 row 6, S18 #5 daily pace card), DBD-001, SEC-001 (new rule block), TST-001 (TC-15, TC-16, TC-18, TC-25), RTM-001.

**Affected implementation files (future):** `lib/ui/availability/` (new), `lib/domain/models/` (availability model), `lib/domain/scheduling/`, `lib/data/`, `firestore.rules` (new match block, deployment needs approval).

**Academic document:** **explanatory note recommended.** It should state that daily study time is now calculated from per-day windows rather than entered.

---

## R-03 — Topic Confidence: Optional and Informational

**References in the submitted chapters**

| Location | Exact text |
|---|---|
| Ch. 1 §IV.1, p. 2 | "a segmented control for the optional confidence level" |
| Ch. 2 Table 2 item 11 (S16), p. 11 | "Current confidence — Low, Medium, or High. Shown in the design as an optional planning input." |
| Ch. 2 Table 6, p. 16 | S15: "Topic list for an exam with confidence…"; S16: "Form for topic name, what needs attention, confidence, and estimated study time" |
| Ch. 2 Table 15, p. 33 | topics: "name, note, estimatedMinutes, confidence (optional), completionConfirmed" |
| Figma S15 (per the code comment in `topics_screen.dart`) | Text saying topic "size and confidence shape how many sessions are planned" |

**Relevant approved decisions:** **M12** (4 Dec, confirmed 6 Dec): confidence Low/Medium/High; informational only; never influences scheduling or workload. M12 as written in DEC-001 v1.2 does **not** state whether confidence is optional. **M13:** readiness **is** the self-rated confidence.

**Current implementation: why confidence is required**

| Layer | File | Behavior |
|---|---|---|
| Deployed rules | `firestore.rules`, `validTopic` | `confidence` is listed in `keys().hasAll([...])` and must be `in ['low', 'medium', 'high']`. A topic **without** confidence is rejected on create and update. |
| Model | `lib/domain/models/topic.dart` | `TopicInput.confidence` defaults to `TopicConfidence.medium`, and `toMap()` always writes it. `TopicConfidence.fromName()` turns a missing or unknown value into **Medium**. |
| Form | `lib/ui/topics/widgets/topic_form_screen.dart` | `_confidence = topic?.confidence ?? TopicConfidence.medium`: a new topic starts with **Medium pre-selected**. The picker has no "not set" option and cannot be cleared. |
| List | `lib/ui/topics/widgets/topics_screen.dart` | Always shows "`<Low/Medium/High>` confidence · N min". The S15 Figma text about confidence shaping sessions was already replaced to respect M12. |
| Tests | `test/domain/models/models_test.dart`; `test/ui/topics/topic_crud_flow_test.dart` | Test "unknown or missing confidence falls back to medium". The CRUD flow expects "Medium confidence · 90 min" for a topic saved without choosing. |

**Root cause:** when topic CRUD was built (4 Dec), `CLAUDE.md` §4 listed the field as `confidence (low|medium|high)` with no "optional" marker, and M12 did not say optional. The implementation followed that. Chapter 2 Table 15 and Ch. 1 §IV.1 said optional.

**Why it matters now:** under M13, readiness is the student's self-rating. A pre-selected or defaulted "Medium" would show a readiness the student **never gave**. That breaks "never invent scores" (project rules) and PD-006. Topics already saved cannot be told apart: a chosen Medium and a defaulted Medium look the same.

**Classification**

- **Specification gap:** M12 omits "optional".
- **Implementation defect** against Chapter 2 Table 15, and against your 6 Dec position that confidence must be optional. It becomes a defect against an approved decision once M12 is clarified.
- Chapter wording "**optional planning input**" (Table 2 #11) conflicts with M12's "informational only". That is an intentional product change.

**Resolution — RESOLVED 6 Dec 2026 (D1)**

M12 clarified: "Confidence is optional. A topic may have no confidence rating ('Not rated'). When set, it is Low, Medium or High." When no rating is selected, the `confidence` field is **omitted**; no default is stored. Validation and Firestore rules must be updated accordingly.

**Required implementation changes** (specification only; **nothing changed during this review**; to be scheduled in TASK-001)

| # | File | Current behavior | Required change |
|---|---|---|---|
| C1 | `firestore.rules`, `validTopic()` | `'confidence'` is in `keys().hasAll([...])`; `data.confidence in ['low','medium','high']` is unconditional | Remove `'confidence'` from `hasAll` (keep it in `hasOnly`). Replace the check with `(!('confidence' in data) \|\| data.confidence in ['low', 'medium', 'high'])`. Applies to create and update. Deploying the change needs separate Project Owner approval. |
| C2 | `lib/domain/models/topic.dart`, `TopicConfidence.fromName()` | Missing or unknown value → `TopicConfidence.medium` | Return `null` for a missing value, so the topic is "Not rated". An unknown stored value should also be treated as not rated, not silently turned into Medium. |
| C3 | `lib/domain/models/topic.dart`, `Topic.confidence` and `TopicInput.confidence` | Non-nullable; `TopicInput` defaults to `medium` | Make both nullable (`TopicConfidence?`) with no default. |
| C4 | `lib/domain/models/topic.dart`, `TopicInput.toMap()` | Always writes `'confidence'` | Omit the `'confidence'` key when it is `null`. |
| C5 | `lib/data/services/topic_firestore_service.dart`, `updateTopic()` | Uses `update({...input.toMap(), ...})`. With C4 alone, **clearing** a rating on edit would leave the old value in Firestore, because `update()` only changes the keys it is given. | When `input.confidence == null`, add `'confidence': FieldValue.delete()` to the update map. `FieldValue` belongs in the service, not in the pure-Dart model. `createTopic()` needs no extra change: an omitted key is simply not written. |
| C6 | `lib/ui/topics/widgets/topic_form_screen.dart` | `_confidence = topic?.confidence ?? TopicConfidence.medium`: Medium pre-selected; `_ConfidencePicker` cannot be cleared | Start as `topic?.confidence` (null for a new topic). Let the picker be cleared (for example, tap the selected option again, or add a "Not rated" option, to be confirmed in UX-001). Keep the Semantics labels. |
| C7 | `lib/ui/topics/widgets/topics_screen.dart` | Always shows "`<label>` confidence · N min" | Show "Not rated · N min" when confidence is null. Wording to be confirmed in UX-001. |
| C8 | `test/domain/models/models_test.dart` | Test "unknown or missing confidence falls back to medium" | Replace with tests that a missing value gives null (not rated), and that `toMap()` omits the key when null. |
| C9 | `test/ui/topics/topic_crud_flow_test.dart` | Expects "Medium confidence · 90 min" for a topic saved without choosing | Expect "Not rated · 90 min". Add a test for clearing a rating on edit. |
| C10 | `test/fakes/fake_repositories.dart` | Copies `input.confidence` into `Topic` | Works once the types are nullable; check that the fake models the field being removed on update. |
| C11 | `lib/domain/validation/validators.dart` | No confidence validation | No change needed. |
| C12 | Firestore rules tests | None exist | SEC-001 to define a rules test for "topic without confidence is accepted" and "invalid confidence value is rejected". |

**Existing records:** topics already saved keep their stored value. A chosen Medium cannot be told apart from a defaulted one, but these are development and test records, so no migration is proposed.

**Figma S15 copy:** UX-001 records that the "confidence shapes sessions" text is not used (M12).

**Affected documents:** DEC-001 (M12 clarification), SRS-001 (FR-TOPIC, FR-PROG), DBD-001, SEC-001, UX-001 (S15, S16), TST-001, RTM-001, TASK-001 (fix task).

**Affected implementation files:** `firestore.rules`, `lib/domain/models/topic.dart`, `lib/ui/topics/widgets/topic_form_screen.dart`, `lib/ui/topics/widgets/topics_screen.dart`, `test/domain/models/models_test.dart`, `test/ui/topics/topic_crud_flow_test.dart`; possibly `test/fakes/fake_repositories.dart`.

**Academic document:** **explanatory note recommended** for Table 2 item 11: confidence is optional and informational, not a planning input. Table 15 already says "optional" and is consistent.

---

## R-04 — Session Status Set

**References in the submitted chapters**

| Location | Exact text |
|---|---|
| Ch. 2 Table 15, p. 33 | sessions: "status (planned, completed, partial, missed, moved), actualMinutes"; proposals: "status (pending, accepted, modified, rejected)"; heading note: "The final structure will be confirmed during Firebase setup." |
| Ch. 1 §II, p. 1 | "each session is labeled with both an icon and a word (for example, Done, Missed, or Moved)" |
| Ch. 2 UC9/UC10 specification, p. 29 | Precondition: "a planned session has passed without recorded completion"; step 1: "The system automatically identifies the potentially missed session and asks the student to confirm its status." |
| Ch. 2 Table 18, pp. 38–39 | TC-31 "End a session early … Actual minutes are recorded"; TC-33 "Detect a potentially missed session"; TC-35 "Partially completed … Enter the minutes studied" |

The chapters never use the words "interrupted" or "Needs confirmation".

**Relevant approved decisions:** PD-002, PD-004, PD-005; **M8** (unexpected closure records an interruption; partial time reduces workload); **M13** (credited minutes include completed, partial and interrupted); **M16** ("Needs confirmation" for never-started sessions; interrupted sessions follow M8); **M17** (regeneration keeps completed, partial and interrupted sessions; "Needs confirmation" minutes not credited); **M19** (recovery uses confirmed missed and partial sessions).

**Current implementation:** none. No session model, service, screen, or Firestore rule exists, so session writes are denied by default.

**Classification:** Specification gap. Table 15 is explicitly conceptual, and the approved decisions add states it does not list.

**Resolution — RESOLVED 6 Dec 2026 (D5 in principle; D6) and 7 Dec 2026 (O-1 to O-3), recorded as DEC-001 M20**

This section is the **reference model**. SRS-001 and DBD-001 must reproduce it without change, unless the Project Owner approves a change. Field names marked *(proposed)* are DBD-001 proposals, not yet approved.

**1. Stored statuses** (`users/{uid}/sessions/{sessionId}.status`)

| Status | Meaning | Credited minutes (M13) | Final? |
|---|---|---|---|
| `planned` | Scheduled; not started | None | No |
| `in_progress` | Timer started; not ended | None until it ends | No |
| `completed` | Finished, or completion explicitly confirmed | Recorded focused minutes, or student-entered minutes (G1) | **Yes**: never moved, edited by recovery, or removed |
| `partial` | Ended early (G2), or confirmed as partially completed | Recorded or student-entered focused minutes | Yes (record); unfinished minutes may enter recovery (M19) |
| `missed` | Confirmed as missed | None | Yes (record); full planned minutes may enter recovery (M19) |
| `interrupted` | App closed unexpectedly while `in_progress` (M8) | Focused minutes recorded before the interruption | No: on reopen the student confirms `completed` or `partial` (G3, O-1) |
| `superseded` | A **planned** session replaced by plan regeneration (G4) or by a recovery action (O-2) | None | Yes (historical record); never deleted |

**2. Locally derived states** (never stored)

| State | Rule | Why derived |
|---|---|---|
| **Needs confirmation** | `status == planned` **and** planned end time < now **and** never started (M16) | No Cloud Functions (H5): nothing can write a status at the moment an end time passes while the app is closed. Calculating it on the device is always correct. Its minutes are not credited (M17). |

**3. Display-only labels** (never stored as a status)

| Label | Shown on | Based on |
|---|---|---|
| **Moved** | A replacement session created by a recovery action (O-2) | `status == planned` with a link to the session it replaces *(field name proposed for DBD-001: `recoveredFromSessionId`)* |
| **Needs confirmation** | A session in that derived state | Derived state above |
| Status words and icons (for example "Done", "Missed", "Partly done", "Interrupted") | Any session | Stored status. Exact words and icons in UX-001; never color alone |

**4. Historical and superseded records**

| Record | What is preserved |
|---|---|
| `completed`, `partial`, `missed` sessions | Kept permanently; never moved or removed by regeneration or recovery |
| Interrupted sessions | The **interruption event is preserved** even after the student confirms `completed` or `partial` (O-1) *(field name proposed for DBD-001: `interruptedAt`)* |
| `superseded` sessions | Kept and **distinguishable** from deleted, `completed` and `interrupted` sessions. Linked to the regeneration (G4) or the replacement session (O-2) where appropriate *(field names proposed for DBD-001: `supersededAt`, `supersededByGenerationId`, `supersededBySessionId`)* |
| Original session after recovery | Keeps its `missed` or `partial` status. The replacement links back to it. |
| Recovery proposals | Kept with their status. A pending proposal replaced by a newly generated plan becomes `superseded` and is preserved (O-3). Other proposal statuses: SRS-001/DBD-001. |

**Transitions**

| From | Event | To | Rule |
|---|---|---|---|
| (none) | Plan generation, or accepted recovery | `planned` | Recovery replacements carry the link that produces the "Moved" label |
| `planned` | Student starts the timer | `in_progress` | |
| `planned` | Regeneration replaces future planned sessions (M17) | `superseded` | Never deleted (G4) |
| `planned` | Replaced by a recovery action | `superseded` | Replacement labeled "Moved" (O-2) |
| `planned` (derived: Needs confirmation) | Student confirms **missed** | `missed` | M16 |
| `planned` (derived: Needs confirmation) | Student confirms **partially completed** and enters minutes | `partial` | M16 |
| `planned` (derived: Needs confirmation) | Student confirms **completed** and enters actual focused minutes | `completed` | M16, G1 |
| `in_progress` | Student finishes, or explicitly confirms completion | `completed` | M8 |
| `in_progress` | Student ends the session early | `partial` | G2 |
| `in_progress` | App closed unexpectedly; detected on next launch | `interrupted` | M8 |
| `interrupted` | App reopens | (stays `interrupted`) and is presented for confirmation | G3 |
| `interrupted` | Student confirms completed | `completed`; interruption event kept | O-1 |
| `interrupted` | Student confirms partially completed | `partial`; interruption event kept | O-1 |
| `missed` / `partial` | Recovery proposal accepted | (unchanged); new `planned` replacement created | M19; no minutes duplicated |

**Note on G4:** in v0.1, G4 asked about a `superseded` status for **recovery proposals**. Decision D6-G4 applies `superseded` to **planned sessions replaced by regeneration**. The proposal question was then decided separately as O-3 (7 Dec 2026).

**Former open items — approved 7 Dec 2026**

- **O-1:** on reopen, the student confirms an interrupted session as completed or partially completed. The interruption event is preserved after confirmation.
- **O-2:** a planned session replaced by a recovery action becomes `superseded`. The replacement gets the "Moved" label, and the relationship is preserved.
- **O-3:** a pending recovery proposal replaced by a newly generated plan becomes `superseded`, with its history preserved.

**Affected documents:** SRS-001 (FR-SESSION, FR-REC; state diagram), DBD-001 (sessions, proposals), SEC-001 (rules for sessions and proposals), UX-001 (status tags with text and icon; Table 7 items 9–12), TST-001 (TC-29 to TC-41 plus new cases for interrupted and "Needs confirmation"), PRD-001 v1.3 §6.8–6.9, RTM-001.

**Affected implementation files (future):** `lib/domain/models/` (session, proposal), `lib/domain/scheduling/`, `lib/data/services/` and `lib/data/repositories/` (sessions), `lib/ui/session/`, `lib/ui/recovery/`, `firestore.rules`.

**Academic document:** a short note is optional. Table 15 already says the structure will be confirmed later. If a note is added, it should mention the two extra states and that "Moved" is a label on the new session.

---

## R-05 — Fields in Table 15 and the Figma Design Not Yet Implemented

### R-05a — `schoolLevel`

| Item | Detail |
|---|---|
| Chapter references | Ch. 1 §II p. 1 ("collects only what it needs (name, email, school level, …)"); Ch. 1 §IV.1 p. 2 (sign-up fields "full name, email, password, and school level"); Ch. 2 Table 6 S05 p. 15; Tables 11 and 12 UC1, pp. 26, 29; TC-01 p. 36; Table 15 `users/{uid}`: `schoolLevel` |
| Figma S05 (image) | "School level" drop-down with sample value "Senior high school". No "optional" marker. Subtitle: "You can adjust these later." |
| Decision | **M14**: optional, informational, never mandatory, no effect on scheduling, workload, progress or readiness |
| Implementation | Not built. `sign_up_screen.dart` comment says the field is left out for now. `UserFirestoreService.createProfile()` writes only `fullName`, `email`, `createdAt`. Rules: `users/{uid}` uses `keys().hasOnly(['fullName', 'email', 'createdAt'])`, so a `schoolLevel` write is **rejected**. |
| Classification | Implementation not yet done (deferred, `CLAUDE.md` §9). Not a defect. Chapters never say it is required, so they are consistent with M14. |
| Gaps | Allowed values: S05 shows only "Senior high school"; the full list isn't visible. Where the student edits it later ("adjust these later"). |
| Resolution | **RESOLVED (D8):** optional; values Senior High, College, University (DEC-001 M14). Stored values to be set in DBD-001 (O-5). *v0.1 proposal:* DBD-001: optional `schoolLevel` with a fixed value list (for example `senior_high`, `college`, `university`). Sign-up: optional field. Rules: allow the key when present and valid. |
| Affected | SRS-001 (FR-AUTH), DBD-001, SEC-001, UX-001 (S05, S28), TST-001 (TC-01 plus an "optional" case). Files: `sign_up_screen.dart`, `sign_up_view_model.dart`, `auth_repository.dart`, `user_firestore_service.dart`, `firestore.rules`. |
| Academic document | No amendment needed. Optionally mark it "(optional)" in a note. |

### R-05b — `examTime`

| Item | Detail |
|---|---|
| Chapter references | Ch. 1 §IV.1 p. 2 ("The exam date is required; the exact exam time is optional"); Ch. 2 Table 7 item 2 p. 20 (design-pending); Table 8 step 3 p. 22; Tables 11 and 12 UC2; Table 13 p. 31; Table 15 `examTime (optional)`; TC-10 p. 36 |
| Decision | **M4** (approved in v1.1): exam date required, exact time optional; without a time, the date is a calendar-day deadline |
| Implementation | Not built. `exam.dart` has no time field. `exam_form_screen.dart` comment says the optional exam time is left out (design-pending). Rules: `validExam` uses `keys().hasOnly([... no examTime ...])`, so an `examTime` write is **rejected**. |
| Classification | Implementation not yet done; design pending. Not a defect. |
| Gaps | Storage format (for example local `"HH:mm"` alongside `examDate`). Whether a time ever allows study sessions on the exam day: the scheduling rule "never on or after the exam date" says no, so the time would be informational, used for display and reminders. Needs confirmation. |
| Resolution | **RESOLVED (D8):** optional `HH:mm`, display and reminders only; never allows sessions on the exam date (DEC-001 M22). *v0.1 proposal:* DBD-001: optional `examTime` as `"HH:mm"` (24-hour, the student's local time). SRS-001: the time does not change the "before the exam date" rule. Rules: optional key, validated when present. |
| Affected | SRS-001 (FR-EXAM), DBD-001, SEC-001, UX-001 (S14 design extension), TST-001 (TC-10). Files: `exam.dart`, `exam_form_screen.dart`, `exam_form_view_model.dart`, `exam_firestore_service.dart`, `firestore.rules`. |
| Academic document | No amendment needed. |

### R-05c — `settings`

**Exact Table 15 definition (Ch. 2, p. 33):** `users/{uid}` — "fullName, email, schoolLevel, settings (notifications, character style, accent color), createdAt".

That is the whole definition. Table 15 gives **no structure, types, allowed values or defaults** for `settings`.

| Item | Detail |
|---|---|
| Other chapter references | Ch. 1 §IV Supporting capabilities, pp. 3–4 (reminders switch "on or off in Settings"; "a study character style and an accent color"); Ch. 1 §V p. 4 ("**shared_preferences** for small local settings such as the chosen accent color"); Ch. 2 Table 6: S29 Settings "Toggles for Study reminders and Plan adjustments", S30 "three character styles and an accent color", S31 three appearance themes; §VI.D note p. 21 (the S31 themes "go beyond the approved requirements … optional design notes"); UC13, UC14; TC-51, TC-52 ("saved and shown after restarting the app") |
| Decisions | **M5** (four reminder types: session reminders, exam reminders, missed-session prompts, recovery/schedule-change alerts; student can enable or disable). **M6** (companions and accent colors "saved to profile"; "basic themes separate"). PRD-001 v1.2 §6.11 ("basic free theme selection"; customization never changes scheduling) |
| Implementation | Not built. Rules reject any `settings` key on `users/{uid}`. `pubspec.yaml` has no `shared_preferences`, `connectivity_plus` or `flutter_local_notifications`. `CLAUDE.md` §4 requires approval before adding packages. |
| Classification | **Specification gap**, with three internal conflicts (below) |

**Conflicts found**

1. **Storage location:** Ch. 1 §V puts the accent color in `shared_preferences` (on the device). Table 15 and M6 put settings in the Firestore profile.
2. **Themes:** Ch. 2 §VI.D treats S31 themes as optional, not MVP. M6 ("basic themes separate") and PRD §6.11 include basic theme selection.
3. **Notification granularity:** M5 names four reminder types; S29 has two toggles ("Study reminders", "Plan adjustments").

**Resolution — RESOLVED 6 Dec 2026 (D7):** settings in Firestore under `users/{uid}`; the two S29 notification switches; companion and accent color in scope; **no selectable themes in the Academic MVP**, Tendra Garden default, other themes deferred. Recorded in DEC-001 M21. Defaults and the M5 mapping stay open (O-4). The `theme` key in the proposal below is **dropped**.

**Proposed resolution (v0.1, kept for history)**

- Store `settings` in Firestore under `users/{uid}`, consistent with Table 15 and M6. No `shared_preferences` package is needed.
- Proposed map, matching S29 and S30:
  - `notifications.studyReminders` (bool): M5 session and exam reminders.
  - `notifications.planAdjustments` (bool): M5 missed-session prompts and recovery/schedule alerts.
  - `characterStyle`: one of the predefined IDs.
  - `accentColor`: one of the predefined IDs.
  - `theme`: **only** if basic themes are confirmed for the Academic MVP.
- Defaults to be decided.
- Rules: optional map with allowed keys and values.

**Affected:** SRS-001 (FR-PREF, FR-NOTIF), DBD-001, SEC-001, UX-001 (S29–S31), TST-001 (TC-51, TC-52), PRD-001 v1.3 §6.11–6.12. Files (future): `lib/ui/profile/`, `user_firestore_service.dart`, `firestore.rules`.

**Academic document:** **explanatory note recommended** if storage moves from `shared_preferences` (Ch. 1 §V) to the Firestore profile, and if themes are confirmed in scope.

### R-05d — Target Grade (related finding)

| Item | Detail |
|---|---|
| Chapter references | Ch. 2 Table 2 item 4 (S14), p. 10: "Target grade is not an approved requirement (see Section D)"; §VI.D note, p. 21: an optional design note, "not Academic MVP requirements"; not in Table 15 |
| Decision | **M14** (6 Dec): kept as an optional, informational field |
| Implementation | Not built. `exam_form_screen.dart` comment: left out because it is "not in the approved requirements". That comment is now out of date relative to M14. Rules reject the key. |
| Classification | Intentional product change. M14 keeps a field the chapters excluded from the MVP. |
| Gap | Whether target grade is **built in the Academic MVP** or only allowed in the data model for later. Recommendation: allow it in the data model; build it last (cut-order candidate). |
| Resolution | **RESOLVED (D8):** optional, stored, informational; screen built after the essential Academic MVP workflows; no effect on scheduling, workload, progress or readiness (DEC-001 M14). Value format open (O-5). |
| Academic document | Explanatory note only if it is built for the MVP. |

---

## 5. Decisions Recorded (6 December 2026)

| # | Decision | Outcome | Recorded in |
|---|---|---|---|
| D1 | Confidence | **Approved:** "Confidence is optional. A topic may have no confidence rating ('Not rated'). When set, it is Low, Medium or High." No rating → `confidence` field omitted; no default stored. Validation and rules to be updated (R-03, C1–C12). | DEC-001 M12 |
| D2 | Academic reconciliation notes | **Approved:** "Refines Chapter …, see Annex A" notes on M12, M13 and M15 (and M14, M20–M22 where relevant), stating that the submitted document has not been revised. | DEC-001 M12–M15, M20–M22 |
| D3 | Exam-level readiness | **Approved:** counts of topic confidence ratings, for example "3 of 5 topics rated High · 1 not rated". No readiness percentage, ever. Preparation progress stays separate. | DEC-001 M13 |
| D4 | Availability | **Approved:** multiple windows for each of the seven days; guided, simple setup; date exceptions supported. | DEC-001 M15 |
| D5 | Session status model | **Approved in principle:** R-04 model; "Needs confirmation" derived locally, not stored; "Moved" a label on the replacement session. Stored statuses, derived states, display labels and historical records kept distinct. | DEC-001 M20; R-04 |
| D6 | Gaps G1–G4 | **Approved:** G1 ask for actual focused minutes; G2 early end → `partial`; G3 interrupted presented for confirmation on reopen; G4 `superseded` for a **planned session** replaced by regeneration, distinguishable and preserved. | DEC-001 M20; R-04 |
| D7 | Settings | **Approved with exception:** Firestore under `users/{uid}`; the two S29 notification switches; companion and accent color in scope; **no selectable themes in the MVP**, Tendra Garden default, other themes deferred. | DEC-001 M21 |
| D8 | Field details | **Approved:** `schoolLevel` optional (Senior High, College, University); `examTime` optional `HH:mm`, display and reminders only, never allows sessions on the exam date; target grade optional, informational, screen built after essential MVP workflows. | DEC-001 M14, M22 |
| D9 | Academic handling | **Approved:** one Design Evolution Note addendum; the submitted PDF is not modified or replaced. | CHG-001; `docs/submission/` |

## 6. Remaining Open Items

| ID | Item | Where |
|---|---|---|
| O-4 | Default values of the two notification switches; mapping to M5's reminder types | M21 → SRS-001 / DBD-001 |
| O-5 | Stored values for school level; target-grade format | M14 → DBD-001 |
| O-6 | Exam-level and overall preparation-progress aggregation | M13 → SRS-001 |
| O-7 | S17 design extension (per-day windows, calculated minutes, exceptions) | M15 → UX-001 (H13 approval) |
| O-8 | Deploying the confidence rule change (C1) | SEC-001 / TASK-001; separate approval |
| O-9 | Credited minutes when an interrupted session is confirmed as completed: recorded minutes only, or student-entered as in G1 | M20 → SRS-001 |
| O-10 | Recovery-proposal statuses other than `superseded` | M20 → SRS-001 / DBD-001 |

O-1 to O-3 were approved on 7 Dec 2026 (see R-04).

*End of Annex A v0.3 — Working Draft*
