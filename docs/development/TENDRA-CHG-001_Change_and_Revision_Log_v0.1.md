# TENDRA-CHG-001 — Change and Revision Log

## Document Control

| Field | Details |
|---|---|
| Document ID | TENDRA-CHG-001 |
| Title | Change and Revision Log |
| Version | 0.1 |
| Status | Working Draft |
| Owner | Project Owner |
| Prepared by | Claude (documentation assistant), for Project Owner review |
| Revision date | 7 December 2026 |

## Revision History

| Version | Date | Description | Status |
|---|---|---|---|
| 0.1 | 6 Dec 2026 | First version. Records only changes with a verifiable source (`CLAUDE.md`, the governance PDFs, the repository, or Project Owner decisions in the 6 Dec documentation session). Updated the same day, before first review, with C-017 and C-018 (H6, H8 and H11 outcomes) C-019 (reconciliation register), C-020–C-021 (reconciliation decisions D1–D9), C-022 (7 Dec: O-1 to O-3), C-023 (temporary branching exception) and C-024 (confidence rules change, not deployed). Earlier entries unchanged. | Working Draft |

## 1. Purpose and Scope

This log records changes to Tendra's controlled documents, product decisions, and project baseline, and important verification events. It is deliberately lightweight. It does not replace the revision history inside each document, and it does not list ordinary code commits (Git history covers those).

**Rule:** entries are added only when the change and its date can be traced to a source. Earlier history that cannot be verified is not reconstructed.

## 2. How to Read an Entry

| Column | Meaning |
|---|---|
| Change ID | `C-NNN`, in the order recorded |
| Date | Date of the change or decision, as given in the source. "Not recorded" if the source gives none. |
| Affected | Document, decision, or feature |
| Approval status | Approved · Adopted working decision · Proposed · Verification (no change) · Pending |
| Related | Decision, requirement, or document IDs |
| Source | Where the evidence is |

## 3. Change Register

| Change ID | Date | Affected | Description | Reason | Approval status | Related | Source |
|---|---|---|---|---|---|---|---|
| C-001 | 24 Nov 2026 | Development process; GOV-001 §10 | **Exception (H1):** implementation started before SRS-001, UX-001 and ARCH-001 existed. GOV-001 §10 states that Flutter implementation begins only after the relevant requirements, UI/UX baseline, and technical foundations are approved. Each feature's rules are to be confirmed before it is built. GOV-001 v1.1 is **not** revised; this entry records the exception. | Deadline for a working Academic MVP (about 7 Dec 2026). | Approved by Project Owner as a working decision | H1; GOV-001 §10 | `CLAUDE.md` §6 |
| C-002 | 24 Nov 2026 | Project setup | **H2:** fresh project created at `Documents\FlutterProjects\tendra_app`; the earlier `tendra` folder and the `flutter_application` practice app left untouched. | Clean start for the Academic MVP. | Adopted working decision; implemented | H2 | `CLAUDE.md` §6 |
| C-003 | 24 Nov 2026 | Android configuration; ARCH-001 | **H3:** Android application ID set to `com.kenneth.tendra` (permanent once registered with Firebase). | Required before Firebase registration. | Adopted working decision; implemented | H3 | `CLAUDE.md` §6; `firebase.json` |
| C-004 | 24 Nov 2026 | Architecture; ARCH-001 | **MVVM** chosen, following Flutter's official app architecture guide. **H4:** Riverpod Notifiers as ViewModels; GoRouter for navigation. GOV-001 §12 and PRD-001 §13 list Riverpod and GoRouter only as "candidates" with the final choice belonging in ARCH-001; ARCH-001 will record this choice. GOV-001 and PRD-001 v1.2 are not edited. | Owner architecture decision. | Approved (MVVM, owner decision); H4 adopted working decision; implemented | H4; GOV-001 §12; PRD-001 §13 | `CLAUDE.md` §4, §6 |
| C-005 | 24 Nov 2026 | Architecture; ARCH-001 | **H5:** scheduling runs on the device; no Cloud Functions (stay on the free Spark plan). GOV-001 §12 and PRD-001 §13 mention Cloud Functions "where privileged operations or secrets are required"; none are currently planned. To be confirmed in ARCH-001 and SEC-001. | Cost and simplicity for the Academic MVP. | Adopted working decision | H5; GOV-001 §12 | `CLAUDE.md` §4, §6 |
| C-006 | 24 Nov 2026 | Design process; UX-001 | **H13:** for screens without a Figma reference, Claude proposes a design in the existing visual system and gets approval before building. | Several required screens have no Figma design. | Adopted working decision | H13 | `CLAUDE.md` §5, §6 |
| C-007 | 24 Nov 2026 | Product behavior | Working decisions **H6–H12** adopted as the basis for implementation. Their formal status is recorded in DEC-001 v1.2 (see C-012, C-013). | Fill gaps left by DEC-001 v1.1 for SRS-001. | Adopted working decisions | H6–H12 | `CLAUDE.md` §6 |
| C-008 | 4 Dec 2026 | Firestore data structure; DBD-001; SEC-001 | Topic storage changed from the flat path `users/{uid}/topics/{id}` to `users/{uid}/exams/{examId}/topics/{topicId}` (topic also stores `examId`). | Match Chapter 2 (Table 15) and keep topics linked to their exam. | Approved (owner decision 4 Dec; confirmed 6 Dec) | M11 | `CLAUDE.md` §4 |
| C-009 | 4 Dec 2026 | Topic model; scheduling | Topic confidence (Low/Medium/High) is information only and never affects scheduling or workload. Topic subject comes from the parent exam. | Prevent an unapproved scheduling effect shown in the Figma design. | Approved (owner decision 4 Dec; confirmed 6 Dec) | M12 | `CLAUDE.md` §4 |
| C-010 | 4 Dec 2026 | Firestore Security Rules | `firestore.rules` created and registered in `firebase.json`: owner-only access under `users/{uid}`, field and type validation for users, exams and topics, deny by default. | Secure user-scoped CRUD. | Implementation (owner-directed) | SEC-001 | `CLAUDE.md` §9; `firestore.rules`; `firebase.json` |
| C-011 | 6 Dec 2026 | Firestore Security Rules (deployed) | **Verification:** the rules deployed to project `tendra-c950f` were read and compared with the local `firestore.rules`. They are **identical**. Deployment date: not recorded. No rules were deployed or changed during this check. | Outstanding verification task from the project audit. | Verification (no change) | SEC-001 | Firebase CLI read of deployed rules, 6 Dec 2026 |
| C-012 | 6 Dec 2026 | DEC-001; SRS-001; UX-001; DBD-001 | Project Owner approved: progress vs readiness (M13), target grade and school level as optional information-only fields (M14), seven-day availability windows with calculated daily minutes and no daily cap (M15), missed-session wording (M16), and non-blocking plan regeneration (M17). H7 and H9 superseded; H10 and H12 confirmed with revised wording. | Resolve open product decisions before documentation baseline. | Approved | M13–M17; H7, H9, H10, H12; PD-004, PD-006, PD-008 | Project Owner, documentation session 6 Dec 2026 |
| C-013 | 6 Dec 2026 | DEC-001 | H6 (session duration), H8 (informational fields) and H11 (recovery) kept **pending** until their exact wording is reviewed. | Owner asked not to approve them automatically. | Pending | H6, H8, H11 | Project Owner, 6 Dec 2026 |
| C-014 | 6 Dec 2026 | PRD-001; SRS-001; versioning | Next PRD revision will be **PRD-001 v1.3 Working Draft**; v1.2 (19 Nov) is kept unchanged. SRS-001 will be labelled **v1.0 – Working Draft (Candidate Baseline)** until approved. New technical specifications start at v0.1 Working Draft (GOV-001 §8.3). | Avoid reusing an existing version number. | Approved | GOV-001 §8.3 | Project Owner, 6 Dec 2026 |
| C-015 | 6 Dec 2026 | DEC-001 | **TENDRA-DEC-001 v1.2** created as a Working Draft (Markdown). Adds M11–M17, records H6/H8/H11 as pending, and lists technical working decisions. v1.1 PDF kept unchanged and remains the approved baseline. | Record decisions made since 19 Nov. | Pending Project Owner review | DEC-001 | `docs/governance/TENDRA-DEC-001_Product_Decision_Log_v1.2.md` |
| C-016 | 6 Dec 2026 | Documentation set | **TENDRA-CHG-001 v0.1** (this log) and the documentation index `docs/README.md` created. | Establish documentation baseline. | Working Draft | CHG-001 | This file; `docs/README.md` |
| C-017 | 6 Dec 2026 | DEC-001; SRS-001 | Project Owner review of the items left pending in C-013: **H6 approved as M18** (session length: recommended 30 min, adjustable 15–90 min in 5-min steps); **H11 approved as M19** (recovery proposal wording, plus SRS clarifications: missed sessions keep their full planned duration, partial sessions only their unfinished duration, no duplication of credited minutes, interrupted sessions follow M8); **H8 superseded** by M12 and M14 ("or drop" not selected). Closes C-013. | Complete the review of product-behavior working decisions. | Approved | M12, M14, M18, M19; H6, H8, H11; PD-003, PD-005, M8 | Project Owner, documentation session 6 Dec 2026 |
| C-018 | 6 Dec 2026 | DEC-001 v1.2 | DEC-001 v1.2 Working Draft revised before first review: M11–M17 expanded to M11–M19; §7 now records the outcome of H6, H8 and H11; H6/H8/H11 removed from unresolved items; revision history and current status updated. Still a Working Draft; PDF export not done. M13's open aggregation question unchanged. | Record C-017 consistently. | Pending Project Owner review | DEC-001 | `docs/governance/TENDRA-DEC-001_Product_Decision_Log_v1.2.md` |
| C-019 | 6 Dec 2026 | DEC-001 review; submitted Chapters 1 and 2 | **Chapter-to-Decision Reconciliation Register v0.1** (Annex A) created. Records five differences between the submitted chapters and DEC-001 v1.2 (readiness, daily minutes, confidence, session statuses, unimplemented fields), with implementation evidence. Finding: topic confidence is currently **required** by the deployed rules and pre-selected as Medium in the form, contrary to Chapter 2 Table 15. Nothing in the decisions, chapters, code or rules was changed. DEC-001 v1.2 approval held until the register is reviewed. | Project Owner asked for reconciliation before approving DEC-001 v1.2. | Pending Project Owner review | M12, M13, M14, M15, M4, M5, M6, M8, M16–M19 | `docs/governance/TENDRA-DEC-001_Annex-A_Chapter_Reconciliation_Register_v0.1.md` |
| C-020 | 6 Dec 2026 | Product decisions; submitted Chapters 1 and 2 | Project Owner reconciliation decisions **D1–D9**: confidence optional, field omitted when not rated (D1); "Refines Chapter …" notes (D2); exam-level readiness as rating counts, no percentage (D3); multiple availability windows per day (D4); session status model, stored vs derived vs label vs historical (D5, in principle); G1–G4 (D6; G4 applied to **planned sessions** replaced by regeneration); settings in Firestore, two notification switches, **selectable themes deferred** (D7); `schoolLevel` values, `examTime` `HH:mm`, target grade built late (D8); one Design Evolution Note, submitted PDF unchanged (D9). D7 narrows PRD-001 v1.2 §6.11 ("basic free theme selection"); to be reflected in PRD-001 v1.3. | Make the academic proposal and the working application consistent and traceable. | Approved | DEC-001 M12–M15, M20–M22; PRD-001 §6.11 | Project Owner, documentation session 6 Dec 2026 |
| C-021 | 6 Dec 2026 | DEC-001 v1.2; Annex A; Design Evolution Note | DEC-001 v1.2 revised (still Working Draft): M12–M15 clarified with chapter-difference notes; new **M20** (session status model), **M21** (settings and appearance), **M22** (exam time); unresolved items updated. Annex A **v0.2** created (v0.1 kept): all entries resolved; required confidence changes C1–C12 listed; final session model and transitions; open items O-1 to O-8. **Design Evolution Note v0.1** drafted in `docs/submission/` (not yet submitted). No application code, rules or configuration changed. | Record C-020. | Pending Project Owner review | DEC-001; Annex A | `docs/governance/`, `docs/submission/` |
| C-022 | 7 Dec 2026 | DEC-001 v1.2 (M17, M19, M20); Annex A; Design Evolution Note | Project Owner approved **O-1** (interrupted session: student confirms completed or partial on reopen; interruption event preserved), **O-2** (planned session replaced by a recovery action becomes `superseded`; replacement labeled "Moved"; relationship preserved) and **O-3** (pending recovery proposal replaced by a newly generated plan becomes `superseded`; history preserved). DEC-001 v1.2 updated (still Working Draft, pending final review); Annex A **v0.3** created (v0.2 kept); **Design Evolution Note v0.2** created with the author's reason statement (v0.1 kept). Two new SRS-level open items recorded: credited minutes for a confirmed interrupted session, and the remaining proposal statuses. | Complete the session model before DEC-001 approval. | Approved (O-1 to O-3); documents pending final review | M17, M19, M20 | Project Owner, 7 Dec 2026 |
| C-023 | 7 Dec 2026 | Git branching; `docs/BRANCHING.md` | **Temporary exception:** branch `feature/04-mvp-core` is created from the current working state of `feature/03-docs` (commit `b64af24`, identical to `feature/02-auth`), not from `develop`. Purpose: commit the uncommitted Academic MVP implementation (authentication, exams, topic CRUD, `firestore.rules`, tests) so it cannot be lost. Branch history to be reconciled with `develop` later. | Preserve existing uncommitted work. | Approved by Project Owner as a temporary exception | BRANCHING.md | Project Owner, 7 Dec 2026 |
| C-024 | 7 Dec 2026 | `firestore.rules`; topic model and form | Local implementation of M12 / D1 (Annex A R-03, C1–C9): `confidence` optional in rules, model, service and form. Rules change validated for syntax only; emulator rules tests (C12) written but **not yet run**. **Not deployed** (O-8): deployment needs explicit Project Owner approval after the tests pass. | Implement approved decision M12. | Implementation; deployment pending approval | M12, D1, O-8 | `firestore.rules`; `lib/domain/models/topic.dart` |

## 4. Known Gaps in This Log

- Changes before 24 Nov 2026 (GOV-001 v1.0→v1.1, DEC-001 v1.0→v1.1, PRD-001 v1.0→v1.2) are recorded in those documents' own revision histories and are not repeated here.
- The date the Firestore rules were deployed is not recorded anywhere available.
- `CLAUDE.md` §6 still shows H1–H13 with their 24 Nov status. It will be aligned only at the final documentation-integration stage, with Project Owner approval.

*End of TENDRA-CHG-001 v0.1 — Working Draft*
