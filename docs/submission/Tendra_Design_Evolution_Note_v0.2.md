# Design Evolution Note

*Addendum to Chapters 1 and 2 of "Tendra: An Adaptive Study Planner Mobile App for Senior High School and College Students" (CCE106/L – Mobile Development, November 2026)*

| Field | Details |
|---|---|
| Prepared by | Manos, Sherwin Kenneth S. |
| Version | 0.2 |
| Status | **Working Draft — not yet submitted.** For the author's review before use. |
| Date | 7 December 2026 (draft) |
| Internal references | TENDRA-DEC-001 v1.2 (Product Decision Log); Annex A, Chapter-to-Decision Reconciliation Register v0.3 |
| Revision | v0.2: reason statement replaced with the author's wording; item 4 updated for decisions of 7 Dec 2026. v0.1 kept. |

## 1. Purpose

Chapters 1 and 2 were submitted in November 2026. During detailed requirements work and the start of implementation, five parts of the design were refined. This note explains each refinement: what the chapters describe, what the application will do instead, and why.

**The submitted Chapters 1 and 2 have not been changed or replaced.** This note sits beside them, so the difference between the original proposal and the current design stays visible and traceable.

## 2. What Has Not Changed

- The purpose, target audience and value proposition (Chapter 1, §§I–III).
- The four core functionality groups (Chapter 1, §IV): Exam and Topic Management; Adaptive Study Plan Generation and Scheduling; Study Session Management and Progress Tracking; Missed-Session Recovery and Rescheduling.
- The main transaction, Generate Study Plan, and the scheduling rules: no session on or after the exam date, never more than the available time, completed sessions never moved, unfinished work never silently discarded.
- The 31-screen Figma prototype as the visual reference (Chapter 2, §VI).

## 3. Refinements

| # | Topic | What Chapters 1 and 2 describe | Current design |
|---|---|---|---|
| 1 | **Preparation readiness** | Readiness is "an estimate of how much of the planned work has been prepared" (Ch. 1 §II, §IV.3). The Progress screen (S23) shows a readiness percentage. | Two separate indicators. **Preparation progress** is shown as "X% of estimated study time completed", based on focused study time. **Readiness** is the student's own rating of each topic (Low, Medium, High). For an exam it is shown as counts, for example "3 of 5 topics rated High · 1 not rated". Readiness is never a percentage. |
| 2 | **Daily study time** | The student enters study days, **minutes per day**, and preferred time windows (Ch. 1 §IV.2; Ch. 2 Table 3, Table 8 step 5, UC4, Table 15). | The student sets one or more **time windows for each of the seven days**, plus date-specific exceptions. Daily study minutes are **calculated** from the windows. The daily limit still applies, as that calculated total. |
| 3 | **Topic confidence** | "Current confidence … an optional planning input" (Ch. 2 Table 2 item 11). Table 15 lists it as optional. | Confidence is **optional and informational**. A topic may be "Not rated". It never affects scheduling or workload. It is the source of the readiness indicator in item 1. |
| 4 | **Study-session statuses** | Status values: planned, completed, partial, missed, moved (Ch. 2 Table 15, which notes the structure "will be confirmed during Firebase setup"). | Stored statuses: planned, in progress, completed, partial, missed, **interrupted**, and **superseded** (a planned session replaced when the plan is generated again or by a recovery action). **"Needs confirmation"** is worked out by the app for a session that passed without being started, and is never stored. **"Moved"** is a label shown on the replacement session after a recovery, while the original session keeps its record. After an unexpected app closure, the student confirms whether the session was completed or partially completed, and the interruption stays in the session history. |
| 5 | **Profile and exam details** | School level and exam time (optional) appear in the sign-up and exam flows. Settings hold "notifications, character style, accent color" (Table 15). Chapter 1 §V suggests on-device storage for the accent color. Target grade is a design note outside the MVP (Ch. 2 §VI.D). | School level is optional (Senior High, College, University). Exam time is optional, used for display and reminders only, and never allows study on the exam date. Settings are saved in the student's account and hold two notification switches (Study reminders, Plan adjustments), the companion and the accent color. **Selectable themes are deferred**; Tendra Garden is the only appearance in the Academic MVP. Target grade is an optional, informational field built after the essential workflows. |

## 4. Reason for the Refinements

These changes refine the original academic proposal based on the detailed requirements established during development. They clarify how Tendra handles study availability, preparation progress, topic confidence, session tracking, recovery, and personalization. The refinements aim to improve consistency, usability, and reliability while preserving the original purpose of helping students organize and prepare for upcoming examinations. The submitted academic document remains unchanged; this note records the evolution of the design.

## 5. Effect on Chapter 2 Content

| Chapter 2 item | Effect |
|---|---|
| Table 3 (S17 Daily Availability), Table 8 step 5, UC4, UC5 precondition 4 | Read "minutes per day" as the total calculated from the time windows (item 2). The S17 screen will be extended for per-day windows and exceptions. |
| Table 2 item 11 (S16) | Confidence is optional and informational, not a planning input (item 3). |
| Table 6 (S12, S13, S22, S23) | "Readiness" is shown as rating counts, not a percentage (item 1). |
| Table 15 | Field and status details are as described in items 3–5. |
| Table 18 (TC-15, TC-16, TC-18, TC-25, TC-43) | These test cases will be updated in the project's test plan to match items 1 and 2. Their results remain Pending until testing is done. |
| §VI.D (S31 themes) | Themes stay outside the Academic MVP (item 5). |

*End of Design Evolution Note v0.2 — Working Draft*
