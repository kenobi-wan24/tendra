# TENDRA-DEC-001 — Product Decision Log

*Controlled record of approved, adopted, proposed, and deferred product decisions for the Tendra adaptive study planner.*

## Document Control

| Field | Details |
|---|---|
| Document ID | TENDRA-DEC-001 |
| Title | Product Decision Log |
| Version | 1.3 |
| Status | **Working Draft — pending Project Owner review.** Not an approved baseline. |
| Owner | Project Owner |
| Prepared by | Claude (documentation assistant), for Project Owner review |
| Revision date | 9 December 2026 |
| Supersedes (on approval) | TENDRA-DEC-001 v1.1 (19 Nov 2026). v1.1 remains the approved baseline until this version is approved. v1.2 (Working Draft, never approved) is kept unchanged and replaced by this draft. |
| Source of v1.1 content | `docs/governance/TENDRA-DEC-001_Product_Decision_Log_v1.1.pdf` (kept unchanged) |
| Source of new content | `CLAUDE.md` §4 and §6 (working decisions dated 24 Nov and 4 Dec 2026); Project Owner decisions given in the documentation session on 6 Dec 2026; Project Owner decision on the leaf rule, 9 Dec 2026 (M23) |

## Revision History

| Version | Date | Description | Status |
|---|---|---|---|
| 1.0 | 17 Nov 2026 | Initial decision register; only PD-001 recorded as approved. | Superseded |
| 1.1 | 19 Nov 2026 | Records approvals PD-002–PD-008 and associated MVP clarifications M1–M10; retains PD-009/010 as deferred. | Approved baseline (current) |
| 1.2 | 6–7 Dec 2026 | Adds approved MVP clarifications M11–M22 (4 Dec and 6 Dec 2026 owner decisions). Records the outcome of every product-behavior working decision: H6 → M18, H10 → M16, H11 → M19, H12 → M17 (approved); H7, H8 and H9 superseded. Adds the reconciliation decisions D1–D8 (Annex A): clarifications to M12, M13, M14 and M15, and new M20–M22. Incorporates O-1 to O-3 (7 Dec 2026) into M20, with matching notes in M17 and M19. Each affected decision notes how it differs from the submitted Chapters 1 and 2, without implying that the submitted document was revised. Lists technical/process working decisions that belong in ARCH-001 and CHG-001. PD-001–PD-010 and M1–M10 are carried over without wording changes. | Superseded by 1.3 (kept, never approved) |
| 1.3 | 9 Dec 2026 | Adds **M23 — Leaves** (Project Owner decision, 9 Dec 2026): one completed session with at least 15 confirmed focused minutes grows exactly one leaf. M23 replaces the earlier leaf rule ("one leaf per 30 credited focused minutes, leftovers carry over"), which was a design-stage rule recorded in `CLAUDE.md` and the design handoff (D4, 8 Dec 2026) and never entered this log. Everything else is carried over from v1.2 without wording changes, except §6's table, §12 and §13. Same-day update (still v1.3, not yet reviewed): adds **M24 — Recovery proposal lifecycle and review screen** (Project Owner decisions, 9 Dec 2026), which details M19 without changing its wording. | Working Draft |

---

## 1. Purpose

This document records product-level decisions that affect Tendra's scope, workflows, functional requirements, design, architecture, and implementation. It reduces ambiguity and prevents unapproved assumptions from becoming part of the project baseline.

## 2. Decision Control Rules

Version 1.2 uses four statuses. A decision's status changes only when the Project Owner explicitly says so; being listed in this document does not upgrade it.

| Status | Meaning |
|---|---|
| **Approved** | Explicitly accepted by the Project Owner. May be used as a baseline for downstream requirements and design. |
| **Adopted working decision** | Adopted by the Project Owner as a working basis for implementation (recorded in `CLAUDE.md`, 24 Nov 2026) but not yet confirmed as a formal product decision. May guide current work; must be confirmed before it is treated as an approved requirement. |
| **Proposed** | A recommendation awaiting Project Owner review. Must not be treated as a requirement. |
| **Deferred** | Intentionally postponed to a later planning stage or not needed for the current Academic MVP. |
| *Superseded* | *(History marker.)* Replaced by a later approved decision; kept for traceability only. |

The Project Owner is the final decision authority. AI assistants may analyze options and recommend choices but must not silently change an approved decision. Changes to approved decisions must be reviewed, accepted, and recorded with their impacts.

---

## 3. Decision Register (PD-001 – PD-010)

*Carried over from v1.1 without wording changes.*

| ID | Decision area | Status | Recorded outcome |
|---|---|---|---|
| PD-001 | Study-plan generation scope | Approved | Option C — Hybrid: generate a complete plan for all eligible upcoming exams by default; allow a specific exam or narrower scope when useful. |
| PD-002 | Topic completion semantics | Approved | Option C — sessions are tracked automatically; student explicitly marks a topic complete. Session activity, topic completion, and mastery remain separate. |
| PD-003 | Study-session duration | Approved | Option C — Tendra recommends duration based on the plan; students may adjust within reasonable limits to be specified in SRS-001. |
| PD-004 | Missed-session detection | Approved | Option C — automatically identify potentially missed sessions, then ask the student to confirm missed, partially completed, or actually completed. |
| PD-005 | Recovery confirmation | Approved | Option C — student reviews a proposal, may accept or modify it; rejection leaves the current plan unchanged until another proposal is accepted. |
| PD-006 | Progress and readiness | Approved | Option C — separate study activity, explicit topic completion, preparation progress, and a qualified preparation/readiness indicator that does not claim mastery. |
| PD-007 | Multiple upcoming exams | Approved | Option A — basic multiple-exam support is in the Academic MVP; advanced optimization and sophisticated workload balancing are deferred. |
| PD-008 | Availability model | Approved | Option C — flexible recurring weekly availability with date-specific exceptions; material changes trigger a schedule-impact review. |
| PD-009 | Learning Tools priority | Deferred | Select the first AI-assisted learning capability during future Learning Tools planning. Not required for the Academic MVP or course submission. |
| PD-010 | AI source/upload formats | Deferred | Define supported source and upload formats during future Learning Tools requirements planning. |

## 4. Approved Decision Details (PD-001 – PD-008)

*Carried over from v1.1 without wording changes.*

**PD-001 — Study-Plan Generation Scope.** Decision: Option C — Hybrid. Tendra generates a complete plan for all eligible upcoming exams by default while allowing the student to choose a specific exam or narrower scope when useful. SRS implications: Define exam eligibility, scope selection, insufficient preparation time, regeneration effects on existing plans/sessions, and cross-exam conflict handling.

**PD-002 — Topic Completion Semantics.** Decision: Option C — Hybrid. Tendra automatically tracks completed study sessions, but the student must explicitly mark a topic as completed. Session activity and topic completion remain separate; neither should be presented as proof of mastery.

**PD-003 — Study-Session Duration.** Official option structure: Option A: fixed duration; Option B: student-adjustable duration; Option C: Tendra-generated recommended duration, adjustable by the student within defined limits. Approved outcome: Option C. Exact minimum/maximum limits and schedule effects remain for SRS-001.

**PD-004 — Missed-Session Detection.** Decision: Option C — Hybrid. Tendra automatically identifies potentially missed sessions, then asks the student to confirm whether each was missed, partially completed, or actually completed. An automatic detection is not a final classification.

**PD-005 — Recovery Confirmation.** Decision: Option C — Review, accept, or modify. The proposal shows affected sessions, original dates, proposed dates, and changes. The student may accept or make reasonable adjustments before acceptance. If rejected, the existing plan remains unchanged until another proposal is generated and accepted. Completed sessions are never moved or removed.

**PD-006 — Progress and Readiness.** Decision: Option C — Separate indicators: actual study activity; explicit topic completion; preparation progress measured against estimated workload; and a clearly qualified preparation/readiness indicator. The latter is not proof of mastery or guaranteed exam performance.

**PD-007 — Multiple Upcoming Exams.** Decision: Option A — Basic multiple-exam support is included in the Academic MVP. Students can manage multiple upcoming exams, each with its own topics and exam date, and Tendra can generate plans for eligible exams. Advanced multi-exam optimization, sophisticated prioritization, and workload balancing are deferred.

**PD-008 — Availability Model.** Decision: Option C — Flexible weekly availability with date-specific exceptions. Students set usual available days/hours, may define different weekday/weekend patterns, and can mark a specific date unavailable or adjust its hours. Availability changes trigger a schedule-impact review and must not silently alter existing sessions.

---

## 5. MVP Clarifications M1 – M10

*Carried over from v1.1 without wording changes. These clarifications resolve gaps identified during requirements review. They are not replacements for the PD-001–PD-010 register. Detailed conditions, data rules, and acceptance criteria must be specified in SRS-001.*

| ID | Area | Status | Approved outcome / project clarification |
|---|---|---|---|
| M1 | Authentication | Approved | Email/password and Google Sign-In using Firebase Authentication; include registration, login, logout, password reset, validation, loading, and error handling. No phone-number or additional social providers in MVP. |
| M2 | Exam lifecycle | Approved | Archive by default; preserve topics, completed sessions, and history; allow restore. Permanent deletion requires explicit confirmation and disclosure of affected records. |
| M3 | Topic workload | Approved | Estimated study duration in minutes; Tendra distributes it into sessions; completed focused time reduces remaining estimate; topic completion remains a separate student action. |
| M4 | Exam date/time | Approved | Exam date required; exact exam time optional. Without a time, exam date is a calendar-day deadline. Schedule only before the exam date; display in student's local time zone and handle timestamp conversion consistently. |
| M5 | Notifications | Approved | Basic session reminders, exam reminders, missed-session confirmation prompts, and recovery/schedule-change alerts; student can enable/disable. Advanced schedules and personalization deferred. |
| M6 | Character customization | Approved | Small predefined companion collection and limited accent colors saved to profile; basic themes separate. Progression, unlocks, advanced animations, and paid customization excluded from MVP. |
| M7 | Offline behavior | Approved | View cached exams, topics, schedules, and session details; record session activity locally and sync after reconnecting. Exam/availability/plan changes require internet. Clearly show offline and sync status. |
| M8 | Timer behavior | Approved | Pause/resume; early end; actual focused time separate from planned duration; unexpected closure records interruption; completion requires finish or explicit confirmation; partial time reduces workload but does not complete topic. |
| M9 | Academic context | Approved | One-term course final project. Professor issues deliverables during the term. Follow actual templates/instructions; do not assume a separate institution-wide capstone standard. Current Chapter 1 template sections are listed in GOV-001 and PRD-001. |
| M10 | Cross-exam recovery | Approved | Unfinished work remains linked to its original exam/topic. Tendra may reorganize sessions across remaining availability, prioritizing earlier deadlines appropriately; never discard or transfer work; warn if it cannot fit; student reviews and accepts proposal. |

---

## 6. MVP Clarifications M11 – M24 (M11–M22 new in v1.2; M23–M24 new in v1.3)

Each entry below was explicitly approved by the Project Owner on the date shown. The approval itself is recorded in this draft; the document version that contains them is still a Working Draft until v1.2 is approved as a whole.

| ID | Area | Status | Approved on | Origin |
|---|---|---|---|---|
| M11 | Topic storage location | Approved | 4 Dec 2026; confirmed 6 Dec 2026 | `CLAUDE.md` §4 owner decision |
| M12 | Topic fields and confidence | Approved | 4 Dec 2026; confirmed 6 Dec 2026 | `CLAUDE.md` §4 owner decision |
| M13 | Preparation progress vs readiness | Approved | 6 Dec 2026 | Replaces working decision H9 |
| M14 | Target grade and school level | Approved | 6 Dec 2026 | Resolves Figma-only fields |
| M15 | Availability input | Approved | 6 Dec 2026 | Replaces working decision H7 |
| M16 | Potentially missed sessions | Approved | 6 Dec 2026 | Confirms working decision H10 with revised wording |
| M17 | Plan regeneration | Approved | 6 Dec 2026 | Confirms working decision H12 with revised behavior |
| M18 | Session duration limits | Approved | 6 Dec 2026 | Confirms working decision H6 with reviewed wording |
| M19 | Recovery proposal | Approved | 6 Dec 2026 | Confirms working decision H11 with reviewed wording and SRS clarifications |
| M20 | Study session status model | Approved | 6 Dec 2026 (D5 in principle, D6); 7 Dec 2026 (O-1 to O-3) | Reconciliation decisions D5, D6; open items O-1 to O-3 (Annex A, R-04) |
| M21 | Settings and appearance | Approved | 6 Dec 2026 | Reconciliation decision D7 (Annex A, R-05c) |
| M22 | Exam time | Approved | 6 Dec 2026 | Reconciliation decision D8 (Annex A, R-05b) |
| M23 | Leaves (study-tree growth) | Approved | 9 Dec 2026 | Replaces the 30-minute leaf rule and design decision D4 (new in v1.3) |
| M24 | Recovery proposal lifecycle and review screen | Approved | 9 Dec 2026 | Details M19, O-2 and O-3; M19's wording unchanged (new in v1.3) |

*Clarifications added on 6 Dec 2026 from the reconciliation review (Annex A):* M12 (D1, optional confidence), M13 (D3, exam-level readiness), M14 (D8, field details), M15 (D4, multiple windows per day). Each also carries a note on how it differs from the submitted Chapters 1 and 2 (D2).

### M11 — Topic Storage Location

Topics are stored under their parent exam and owning user:

`users/{uid}/exams/{examId}/topics/{topicId}`

Each topic document also stores its `examId`. This replaces the earlier flat path `users/{uid}/topics/{topicId}`. A topic is never moved to another exam.

*Relates to:* M10 (work stays linked to its original exam/topic). *Downstream:* DBD-001, SEC-001, ARCH-001.

### M12 — Topic Fields and Confidence

The topic form preserves the Figma topic fields:

- Topic name.
- "What needs attention?" (optional note).
- Current confidence: **Low, Medium, or High**.
- Estimated study time in minutes.

Confidence is **informational only**. It never influences scheduling, workload calculations, or session distribution. A topic's subject comes from its parent exam and is not entered separately.

**Clarification approved 6 Dec 2026 (reconciliation decision D1):**

> "Confidence is optional. A topic may have no confidence rating ('Not rated'). When set, it is Low, Medium or High."

- When no rating is selected, the `confidence` field is **omitted**. No default value (such as Medium) is stored or assumed.
- Validation and Firestore Security Rules must accept a topic without `confidence`, and must accept only Low, Medium or High when it is present.
- *Current implementation does not yet meet this clarification.* The deployed rules require the field, and the form pre-selects Medium. The required changes are listed in Annex A, R-03.

**Relationship to the submitted academic document:** refines Chapter 2, Table 2 item 11, which describes confidence as "an optional planning input". Under M12 it is optional and informational, not a planning input. Chapter 2, Table 15 ("confidence (optional)") is consistent. The submitted document has not been revised; the difference is explained in the Design Evolution Note. *See Annex A, R-03.*

*Relates to:* M3, M13, PD-006. *Supersedes (together with M14):* working decision H8. *Downstream:* SRS-001 (FR-TOPIC), DBD-001, SEC-001, UX-001.

### M13 — Preparation Progress and Readiness

Preparation progress and readiness are **separate indicators**, consistent with PD-006.

**Preparation progress**

- Display: "**X% of estimated study time completed.**"
- Supporting line: "**Based on focused study time, not a mastery score.**"
- Calculation per topic: credited focused minutes ÷ the topic's estimated workload, **capped at 100% for each topic**.
- Credited focused minutes include actual focused time from **completed, partially completed, and interrupted** sessions.
- Minutes from sessions still marked "Needs confirmation" are not credited (see M17).

**Readiness**

- The student's self-rated confidence, shown as a **descriptive label**, never a calculated percentage.

Preparation progress must not be presented as proof of mastery or readiness.

**Exam-level readiness — approved 6 Dec 2026 (reconciliation decision D3)**

- Readiness for an exam is shown as **counts of its topics' confidence ratings**, for example: "**3 of 5 topics rated High · 1 not rated**".
- Topics without a rating are counted as "not rated" (M12). They are never treated as Low, Medium or High.
- A readiness **percentage is never calculated or displayed**, at topic or exam level.
- Preparation progress stays a separate indicator.

*Open for SRS-001:* how per-topic **progress** is combined into exam-level and overall progress (for example, whether each topic's capped minutes are summed and divided by total estimated minutes). Not yet decided.

**Relationship to the submitted academic document:** refines Chapter 1, §II and §IV.3, which describe preparation readiness as "an estimate of how much of the planned work has been prepared". Under M13, that quantity is preparation progress, and readiness is the student's self-rating. It also differs from the Figma Progress screen (S23), which shows a "64% ready" figure that will not be built. The submitted document has not been revised; the difference is explained in the Design Evolution Note. *See Annex A, R-01.*

*Supersedes:* working decision H9. *Relates to:* PD-002, PD-006, M3, M8, M12.

### M14 — Target Grade and School Level

The exam **target grade** (shown on the Figma exam form) and the sign-up **school level** (shown on the Figma sign-up screen) are kept as **optional, informational fields**.

- Neither field is mandatory.
- Neither field influences scheduling, workload calculations, preparation progress, or readiness unless a separate product decision is approved.

*Note:* neither field is currently implemented in the app or allowed by the deployed Firestore rules. Adding them is an implementation task, not part of this decision.

**Field details — approved 6 Dec 2026 (reconciliation decision D8)**

- **School level:** optional. Allowed values: **Senior High, College, University**. Stored values are defined in DBD-001.
- **Target grade:** optional and stored as an informational field. Its screen is built **after the essential Academic MVP workflows**. It never affects scheduling, workload, preparation progress, or readiness. Its value format is defined in DBD-001.

**Relationship to the submitted academic document:** Chapter 2, Table 2 item 4 and §VI.D describe target grade as "not an approved requirement" and an optional design note. M14 keeps it as an optional informational field, built late. School level is consistent with the chapters, which never describe it as required. The submitted document has not been revised. *See Annex A, R-05a and R-05d.*

*Resolves:* the "Figma-only fields" item for these two fields. *Supersedes (together with M12):* working decision H8 (see §7).

### M15 — Availability Input

- Weekly availability **time windows** are the scheduling input.
- Students can set **individual windows for each of the seven days**, Monday through Sunday, so each day can have a different schedule.
- Setup must stay **guided and simple**, not an overwhelming calendar form.
- **Date-specific exceptions** remain supported, as required by PD-008.
- The daily available minutes shown on the Figma Availability screen are **calculated from the selected windows**. They are not a separate daily study cap, and no separate daily cap is introduced at this stage.

**Clarification approved 6 Dec 2026 (reconciliation decision D4):** each of the seven days may have **multiple** availability time windows. Setup stays guided and simple, and date-specific exceptions remain supported.

*Figma check (6 Dec 2026):* the Figma Availability screen (S17) was inspected as an image. It shows a "Daily study time" stepper (60 minutes per day) and only two windows, one for weekdays and one for Saturday. M15 therefore needs a design extension of S17 in UX-001: per-day windows, calculated daily minutes, and an entry point for exceptions. The extension needs approval under H13.

**Relationship to the submitted academic document:** refines Chapter 1, §IV.2 and Chapter 2, Table 3, Table 8 step 5, UC4, UC5 precondition 4, Table 15 and TC-15, TC-16, TC-18 and TC-25. Those describe "minutes per day" as something the student enters. Under M15, daily minutes are calculated from the windows. A daily limit still applies as that calculated total. The submitted document has not been revised; the difference is explained in the Design Evolution Note. *See Annex A, R-02.*

*Supersedes:* working decision H7. *Relates to:* PD-008.

### M16 — Potentially Missed Sessions

"A planned session whose end time has passed and that was never started is 'Needs confirmation' until the student marks it missed, partially completed, or completed. Interrupted sessions follow M8, not this rule."

Sessions that were never started and sessions interrupted after starting are handled differently and must stay distinct.

*Confirms:* working decision H10 (with this wording). *Relates to:* PD-004, M8.

### M17 — Plan Regeneration

Regeneration is **not blocked** by past sessions that are still marked "Needs confirmation".

- Regeneration replaces **only future planned sessions**.
- **Completed, partial, and interrupted** sessions are preserved.
- Past sessions marked "Needs confirmation" **remain in the student's history** until confirmed.
- Their minutes are **excluded** from credited study time and from the new plan's completed-work calculation until confirmation.
- If the student later confirms one of these sessions, Tendra updates the credited study time and **presents any necessary schedule impact for review**.
- Tendra never silently deletes or discards unresolved sessions, and never counts their minutes as completed.
- *Added 7 Dec 2026, see M20:* the future planned sessions that regeneration replaces become **`superseded`**, not deleted (G4). A **pending** recovery proposal replaced by the new plan also becomes **`superseded`**, with its history preserved (O-3).

*Confirms:* working decision H12 (with this behavior). *Relates to:* PD-001, PD-004, PD-005, M13, M16.

### M18 — Session Duration Limits

"Tendra recommends a session length of 30 minutes. The student may adjust a session's length between 15 and 90 minutes, in steps of 5 minutes."

These are the limits that PD-003 left for SRS-001.

*Confirms:* working decision H6 (with this wording). *Relates to:* PD-003.

### M19 — Recovery Proposal

"A recovery proposal moves only the unfinished minutes of sessions the student has confirmed as missed or partially completed. They are placed into free available time before each topic's exam date, earliest exam deadline first. The student may accept the proposal, modify it by choosing an alternative available slot for a proposed session, or reject it. Changes are applied only when the student accepts. Rejecting leaves the current plan unchanged. If the unfinished minutes cannot all fit, Tendra warns the student and shows what does not fit."

**Clarifications for SRS-001**

- A **missed** session has its **full planned duration** remaining.
- A **partially completed** session has **only its unfinished duration** remaining.
- Recovery must **not duplicate minutes already credited** as focused study time (see M13).
- **Interrupted** sessions follow **M8** and are **not automatically classified as missed** (see M16). Once the student confirms an interrupted session as partially completed (M20, O-1), its unfinished duration can be recovered like any other partial session.

**Added 7 Dec 2026, see M20:** a planned session replaced by a recovery action becomes **`superseded`**. Its replacement is stored as `planned` and shows the display-only label **"Moved"**. The relationship between the original and the replacement is preserved (O-2).

**Scope note:** "Modify" means choosing an alternative available slot for a proposed session. This is the Academic MVP meaning of PD-005's "reasonable adjustments", accepted with this decision.

*Confirms:* working decision H11 (with this wording). *Relates to:* PD-005, M8, M10, M13, M16.

### M20 — Study Session Status Model

**Status:** Approved. Reconciliation decision D5 (approved in principle, 6 Dec 2026), D6 (6 Dec 2026), and open items O-1, O-2 and O-3 (7 Dec 2026). The same model appears in Annex A, R-04. SRS-001 and DBD-001 must reproduce it unchanged unless the Project Owner approves a change.

Session information falls into **four separate categories**, which must stay distinct in DBD-001, SRS-001 and the implementation.

**1. Stored statuses** (the session's `status` field in Firestore)

| Status | Meaning |
|---|---|
| `planned` | Scheduled; not started |
| `in_progress` | Timer started; not yet ended |
| `completed` | Finished, or completion confirmed by the student (M8, G1, O-1) |
| `partial` | Ended early (G2), or confirmed by the student as partially completed (M16, O-1) |
| `missed` | Confirmed by the student as missed (M16) |
| `interrupted` | The app closed unexpectedly while the session was `in_progress` (M8). Waiting for the student's confirmation (G3, O-1). |
| `superseded` | A **planned** session replaced by plan regeneration (G4) or by a recovery action (O-2) |

Recovery proposals have their own status. In addition to the proposal statuses defined in SRS-001 and DBD-001, a **pending** proposal replaced by a newly generated plan becomes **`superseded`** (O-3).

**2. Locally derived states** (calculated on the device, **never stored**)

- **Needs confirmation:** a `planned` session whose planned end time has passed and that was never started (M16). Because scheduling runs on the device with no Cloud Functions (H5), nothing could reliably write this state at the moment a session's end time passes.

**3. Display-only labels** (shown in the interface; **never stored as a status**)

- **"Moved":** shown on a replacement session created by a recovery action. The replacement is stored as `planned` and records which session it replaces (O-2).
- **"Needs confirmation":** shown for the derived state above.
- The words and icons for each stored status (for example "Done" for `completed`) are defined in UX-001. Status is never shown by color alone.

**4. Historical and superseded records**

- Sessions are **never deleted** by regeneration or recovery. `completed`, `partial`, `missed`, `interrupted` and `superseded` sessions remain in the student's history.
- A `superseded` session stays **distinguishable** from a deleted, `completed` or `interrupted` session. Its history is preserved, and so is its relationship to what replaced it where appropriate: the regeneration (G4), or the replacement session (O-2).
- The **interruption event is preserved** after the student confirms the outcome of an interrupted session. The session's status changes to `completed` or `partial`, but its history still shows that it was interrupted (O-1).
- After a recovery action, an original `missed` or `partial` session keeps its status. Each replacement session links back to the session it replaces.
- A `superseded` recovery proposal is preserved with its history, not deleted (O-3).

**Transitions**

| From | Event | To | Source |
|---|---|---|---|
| (none) | Plan generation | `planned` | PD-001 |
| (none) | Recovery action creates a replacement session | `planned`, labeled "Moved" | M19, O-2 |
| `planned` | Student starts the timer | `in_progress` | M8 |
| `planned` (future) | Plan regeneration | `superseded` | M17, G4 |
| `planned` | Replaced by a recovery action | `superseded` | O-2 |
| `planned` + derived "Needs confirmation" | Student confirms missed | `missed` | M16 |
| `planned` + derived "Needs confirmation" | Student confirms partially completed and enters the minutes | `partial` | M16 |
| `planned` + derived "Needs confirmation" | Student confirms completed and enters the actual focused minutes | `completed` | M16, G1 |
| `in_progress` | Student finishes, or explicitly confirms completion | `completed` | M8 |
| `in_progress` | Student ends the session early | `partial` | G2 |
| `in_progress` | App closed unexpectedly (detected on the next launch) | `interrupted` | M8 |
| `interrupted` | App reopens | Student is asked to confirm the outcome | G3, O-1 |
| `interrupted` | Student confirms completed | `completed`; interruption event kept | O-1 |
| `interrupted` | Student confirms partially completed | `partial`; interruption event kept | O-1 |
| `missed`, `partial` | Recovery proposal accepted | Unchanged; replacement session(s) created | M19 |
| `completed` | (any) | No further transition. Never moved, edited by recovery, or removed. | PD-005 |

**Rules for gaps G1–G3**

- **G1:** when the student confirms a session as completed without timer data, Tendra **asks for the actual focused minutes**. It does not assume the planned minutes.
- **G2:** ending a session early results in a **`partial`** session.
- **G3 / O-1:** when the app reopens after an interruption, Tendra asks the student whether the session was **completed or partially completed**.

**Credited minutes (with M13):** credited focused minutes come only from recorded or student-entered focused time on `completed`, `partial` and `interrupted` sessions. "Needs confirmation" and `superseded` sessions contribute no credited minutes. A replacement session never duplicates minutes already credited (M19).

**Relationship to the submitted academic document:** refines Chapter 2, Table 15 (session status "planned, completed, partial, missed, moved"). `in_progress`, `interrupted` and `superseded` are added; "Needs confirmation" is derived; "Moved" becomes a display label instead of a stored status. Table 15 is described in the chapter as conceptual ("The final structure will be confirmed during Firebase setup"). The submitted document has not been revised. *See Annex A, R-04.*

*Relates to:* PD-002, PD-004, PD-005, M7, M8, M13, M16, M17, M19.

### M21 — Settings and Appearance

Approved 6 Dec 2026 (reconciliation decision D7).

- Settings are stored in **Cloud Firestore under `users/{uid}`**, not in on-device storage.
- Settings include the **two notification switches shown in the Figma Settings screen (S29): Study reminders and Plan adjustments**.
- **Basic companion selection and accent color** customization remain in the Academic MVP (M6).
- **Selectable themes are not in the Academic MVP.** Tendra Garden is the default and only appearance. Additional themes (the Figma Appearance screen, S31) are **deferred**.
- Settings never change scheduling logic, student data, or progress.

**Relationship to other documents:**

- Narrows PRD-001 v1.2 §6.11 ("basic free theme selection"). PRD-001 v1.3 must reflect this.
- Clarifies M6 ("basic themes separate"): no selectable themes in the MVP.
- Refines Chapter 1, §V, which proposes `shared_preferences` for "small local settings such as the chosen accent color".
- Consistent with Chapter 2, Table 15 (`settings (notifications, character style, accent color)`) and §VI.D (S31 themes as an optional design note).
- The submitted document has not been revised. *See Annex A, R-05c.*

*Open for SRS-001 / DBD-001:* default values of the two notification switches; which of M5's four reminder types each switch controls.

*Relates to:* M5, M6.

### M22 — Exam Time

Approved 6 Dec 2026 (reconciliation decision D8). Clarifies M4; M4 is unchanged.

- `examTime` is **optional** and stored as **`HH:mm`** (24-hour, the student's local time).
- It is used for **display and reminders only**.
- **No study session may be scheduled on the exam date, regardless of the exam time.**

**Relationship to the submitted academic document:** consistent with Chapter 1, §IV.1 and Chapter 2, Table 15 (`examTime (optional)`). The exam-time input on S14 remains design-pending (Chapter 2, Table 7 item 2). *See Annex A, R-05b.*

*Relates to:* M4.

### M23 — Leaves (study-tree growth)

Approved by the Project Owner on 9 December 2026. New in v1.3.

**Reason for the change.** The earlier rule (one leaf per 30 credited focused minutes, leftover minutes carrying over, partly earned leaves hidden) asked students to add up minutes across topics to understand their own tree. The Project Owner judged it too complicated for students and replaced it with a rule they can understand at once.

**Final leaf rules**

1. A completed session earns exactly **one leaf** if it has at least **15 confirmed focused minutes**.
2. A session earns **no more than one leaf**, regardless of its planned or actual duration.
3. A completed session with **fewer than 15** focused minutes earns no leaf.
4. **Partial** (ended-early) sessions earn no leaf, but their actual focused minutes still count toward study time and preparation progress.
5. **Missed** sessions earn no leaf and contribute no focused minutes.
6. **Moved** sessions earn no leaf. The replacement session may earn one if it is eventually completed and meets the minimum.
7. **Interrupted** sessions earn no leaf while awaiting confirmation. If later confirmed completed, the 15-minute rule applies to the confirmed actual focused minutes. If confirmed partial, no leaf.
8. Sessions shown as **Needs confirmation** earn no leaf until they are confirmed.
9. Completing a session **without the timer** is allowed, but the student must confirm the actual focused minutes. The 15-minute minimum still applies.
10. A session must **never award more than one leaf**, including after retries, reopening, synchronization or duplicate submissions.

**Measures stay separate**

- **Leaves** represent qualifying completed study sessions.
- **Focused minutes** represent actual confirmed study time.
- **Preparation progress** represents credited focused minutes against estimated workload (M13).
- **Topic confidence** remains a separate self-assessment (M12, M13).

Leaf count is **never** used to calculate preparation progress or exam readiness.

**Wording.** Simple sentences, for example: "Finish a session, grow a leaf.", "Your Biology tree grew a leaf.", "12 sessions completed.", "95 of 240 minutes studied." There is no "next leaf in X minutes" message and no leftover-minute calculation.

**Implementation notes (for SRS-001 and ARCH-001).** 15 minutes is the shortest session Tendra plans (M18). Leaves are counted once per session record, so duplicate copies of the same session count once; only a running session can be finished; the security rules do not allow a completed session to change again (PD-005). A leaf counts as grown on the day the session was finished or confirmed.

**Relationship to the submitted academic document and the design.** The submitted Chapters 1 and 2 do not define a leaf rule. The design handoff (`docs/design/TENDRA_CLAUDE_CODE_HANDOFF.md`) and `CLAUDE.md` recorded "one leaf per 30 focused minutes" and D4 ("partly earned leaves stay hidden until the leaf remainder rule is decided"); both are replaced by M23. Figma labels that state the 30-minute rule are to be updated to M23 wording.

*Supersedes:* the 30-minute leaf rule (`CLAUDE.md`, 8 Dec 2026) and design decision D4. *Relates to:* PD-002, PD-005, M8, M12, M13, M16, M18, M20.

### M24 — Recovery proposal lifecycle and review screen

Approved by the Project Owner on 9 December 2026. New in v1.3. M24 details how M19 works; M19's approved wording is unchanged.

**1. When a proposal is stored.** A recovery proposal is stored the **first time the student opens the recovery review**. Before that, Home may show a reminder of the unfinished minutes worked out on the device, without storing anything.

**2. Statuses.** A stored proposal is `pending` until it becomes `accepted`, `modified` (accepted after the student changed at least one proposed time), `rejected` or `superseded`. Proposals are never deleted; the outcome is kept in recovery history.

**3. What moves.** Only the unfinished minutes of sessions the student confirmed as missed (full planned duration) or partly done (planned minus focused minutes), as M19 states. Same-topic leftovers are combined first; if the combined remainder is still under 15 minutes, Tendra may plan a 15-minute session when a valid time exists. The 15 minutes is only the planned length; only confirmed focused minutes are credited (M13, M23), and no minutes are ever invented. Work that cannot fit before its exam stays waiting and is shown as such; it is never dropped.

**4. Accept.** Accept applies the proposed times. Before applying, Tendra **rechecks every proposed time and conflict**. If any time is no longer valid (for example study times changed or a slot is now taken), the old proposal is marked `superseded`, a fresh proposal is generated and stored as `pending`, the student is told why it changed and is asked to review again. Invalid times are never applied. New sessions are stored as `planned`, linked to the proposal and to the sessions they recover, and show the display label "Moved" (O-2). The missed and partly done sessions stay in history unchanged.

**5. Not now.** "Not now, keep my plan" is **not** a rejection. The plan stays unchanged, the proposal stays `pending`, and Home keeps a visible entry so the student can review it later. Unfinished work never silently disappears.

**6. Reject.** Rejection is a separate, quiet action, **"Don't move these sessions"**, shown under "Not now". It always asks for confirmation:
- Title: *Keep your current plan?*
- Message: *Tendra won't move these sessions. Your current schedule will stay as it is, and the unfinished work will remain in your plan.*
- Actions: **Keep current plan** (confirms the rejection) and **Go back** (closes the dialog, changes nothing).

After confirmation the proposal is marked `rejected` and kept in history. The schedule is unchanged; no session is deleted, discarded or silently rescheduled. Tendra does **not** automatically offer the same recovery again for those exact sessions; their unfinished minutes stay in each topic's remaining workload, so the next plan generation (M17) includes them. Tendra avoids repeatedly prompting the student.

**7. New plan.** Generating a new plan supersedes a pending proposal (O-3).

**8. Review screen (H13 design approval).** Concept A, "The bend", from the Figma page "Recovery Redesign Exploration – Tendra", with these refinements: schedule changes stay the main focus; the path drawing supports the story without overpowering it; original and proposed times are easy to compare; work that cannot fit has its own visual state; the number of affected sessions and minutes is easy to read; no decorative elements are added. Approved copy includes "Your week, gently rearranged.", the minutes summary and "Don't move these sessions". The sample figures (63 and 30 minutes) are illustrative; the app computes them from the student's data.

**No further recovery behaviour** is added without the Project Owner's approval.

*Details:* M19. *Relates to:* PD-005, M13, M17, M18, M20 (O-2, O-3), M23.

---

## 7. Reviewed Working Decisions (product behavior)

These were adopted as working decisions in `CLAUDE.md` §6 (24 Nov 2026) and reviewed by the Project Owner on 6 Dec 2026. The exact original wording is kept for traceability.

| ID | Exact wording in `CLAUDE.md` §6 | Status before review | Outcome (6 Dec 2026) | Replaced by |
|---|---|---|---|---|
| H6 | "Session duration (PD-003) — Default 30, min 15, max 90, step 5 minutes" | Adopted working decision | **Approved** with reviewed wording | M18 |
| H8 | "Confidence, target grade, school level — Information only, no scheduling effect (or drop)" | Adopted working decision | **Superseded.** Confidence is covered by M12; target grade and school level by M14. The "(or drop)" alternative was not selected. | M12, M14 |
| H11 | "Recovery — Move only unfinished minutes of confirmed missed/partial sessions into free slots, earliest deadline first. Modify = choose an alternative slot. Applied only on accept." | Adopted working decision | **Approved** with reviewed wording and SRS clarifications | M19 |

## 8. Other Superseded or Confirmed Working Decisions

| ID | Exact wording in `CLAUDE.md` §6 | Status | Replaced by |
|---|---|---|---|
| H7 | "Availability — Time windows per weekday / Sat / Sun plus date exceptions; no separate daily cap" | Superseded (6 Dec 2026) | M15 — individual windows for each of the seven days |
| H9 | "Readiness label — 'X% prepared' = focused min ÷ estimated min (capped), with a note that it is not a mastery score" | Superseded (6 Dec 2026) | M13 — progress and readiness are separate; new label wording |
| H10 | "Missed-session rule — Planned end passed and never started → 'needs confirmation'" | Confirmed with revised wording (6 Dec 2026) | M16 |
| H12 | "Plan regeneration — Replace only future *planned* sessions; keep completed/partial/interrupted" | Confirmed with revised behavior (6 Dec 2026) | M17 |

## 9. Technical and Process Working Decisions (recorded elsewhere)

The following items from `CLAUDE.md` §4 and §6 are **implementation and process choices, not product decisions**. They are listed here only so the full H-list is traceable. They are recorded in TENDRA-CHG-001 and will be documented in TENDRA-ARCH-001.

| ID | Item (as in `CLAUDE.md`) | Status | Recorded in |
|---|---|---|---|
| H1 | Proceed with implementation before SRS/UX/ARCH exist | Adopted working decision (24 Nov 2026); exception to GOV-001 §10 | CHG-001 |
| H2 | Project location `Documents\FlutterProjects\tendra_app` | Adopted working decision (24 Nov 2026); implemented | CHG-001 |
| H3 | Android app ID `com.kenneth.tendra` | Adopted working decision (24 Nov 2026); implemented | CHG-001, ARCH-001 |
| H4 | Riverpod + GoRouter; Riverpod Notifiers are the MVVM ViewModels | Adopted working decision (24 Nov 2026); implemented | CHG-001, ARCH-001 |
| H5 | Scheduling on device, no Cloud Functions | Adopted working decision (24 Nov 2026) | CHG-001, ARCH-001 |
| H13 | Missing screens: Claude proposes designs in the Figma visual system before building | Adopted working decision (24 Nov 2026) | CHG-001, UX-001 |
| — | MVVM architecture following Flutter's app architecture guide | Owner decision (24 Nov 2026, `CLAUDE.md` §4) | CHG-001, ARCH-001 |

---

## 10. Unresolved Items

| Item | Where it must be resolved |
|---|---|
| How per-topic preparation progress is combined into exam-level and overall progress (M13) | SRS-001, then Project Owner approval |
| Exam eligibility, scope selection, and cross-exam conflict handling (PD-001 SRS implications) | SRS-001 |
| S17 design extension for M15 (per-day multiple windows, calculated minutes, exceptions entry). S17 has been inspected; see M15. | UX-001, then Project Owner approval (H13) |
| Default values of the two notification switches and their mapping to M5's reminder types (M21) | SRS-001 / DBD-001 |
| Stored values for school level and the target-grade format (M14) | DBD-001 |
| Credited minutes when an `interrupted` session is confirmed as completed: only the minutes recorded before the interruption, or may the student enter the actual minutes (as in G1)? Not decided. (M20) | SRS-001, then Project Owner approval |
| The full set of recovery-proposal statuses other than `superseded` (Chapter 2, Table 15 lists pending, accepted, modified, rejected) (M20) | SRS-001 / DBD-001 |

## 11. Cross-Document Authority and Dependencies

*Carried over from v1.1 without wording changes.*

- TENDRA-GOV-001 defines governance, approval controls, and the master roadmap.
- TENDRA-PRD-001 describes product scope and product-level expectations; v1.2 remains pending overall approval.
- TENDRA-DEC-001 is the authoritative record of product decision status.
- TENDRA-SRS-001 must translate approved outcomes into detailed, testable requirements and define unresolved edge cases.
- TENDRA-UX-001 and TENDRA-ARCH-001 must reflect approved product behavior; unresolved design/technical choices remain subject to separate approval.
- TENDRA-RTM-001 should link SRS requirements to design, implementation, and verification tests.

*Note added in v1.2:* PRD-001's next revision will be v1.3 (Working Draft); v1.2 is kept unchanged. Differences between these decisions and the submitted Chapters 1 and 2 are recorded in Annex A (Chapter-to-Decision Reconciliation Register) and explained for academic readers in the Design Evolution Note (`docs/submission/`). The submitted academic PDF is not modified. `CLAUDE.md` §6 still lists H1–H13 with their 24 Nov status; it will be aligned with this document only at the final documentation-integration stage, with Project Owner approval.

## 12. Revision and Change Control

Any change to an approved decision requires a clear proposal, impact assessment, and explicit Project Owner approval. The decision log must record the changed outcome, reason, date, and downstream documents affected. Changes are also logged in TENDRA-CHG-001.

**Current decision status (v1.3 draft):** PD-001 through PD-008 are approved. PD-009 and PD-010 are deferred. M1–M24 are approved, including the complete session status model in M20 (O-1 to O-3 approved 7 Dec 2026) the leaf rule in M23 and the recovery proposal lifecycle in M24 (9 Dec 2026). The reconciliation with the submitted Chapters 1 and 2 is recorded in Annex A. No product-behavior working decision remains pending: H6, H10, H11 and H12 are confirmed as M18, M16, M19 and M17; H7, H8 and H9 are superseded. H1–H5 and H13 are technical/process working decisions recorded in CHG-001 (§9). This document as a whole remains a Working Draft until the Project Owner approves it (now v1.3).

## 13. Project Owner Review

| Review field | Entry |
|---|---|
| Decision on DEC-001 v1.3 | Pending |
| Name / signature | |
| Date | |
| Notes / required changes | |

*End of TENDRA-DEC-001 v1.3 — Working Draft*
