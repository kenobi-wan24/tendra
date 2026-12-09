# Tendra — Documentation Index

This folder holds Tendra's controlled documents. A document's **ID, version and status** decide its authority, not its file name or format. Markdown files are the editable working copies; PDFs are exported or historical versions.

*Last updated: 7 December 2026.*

## Authority order (when sources conflict)

1. Approved product decisions (TENDRA-DEC-001)
2. Approved governance baseline (TENDRA-GOV-001)
3. Submitted academic project documents (Chapter 1 and 2)
4. Approved product requirements (TENDRA-PRD-001)
5. Reviewed software requirements (TENDRA-SRS-001)
6. Existing implementation, where it does not contradict approved requirements
7. Unapproved working drafts and suggestions

If two sources conflict, stop, record the conflict, and ask the Project Owner. Never silently choose one.

## Document register

| ID | Title | File | Version | Status |
|---|---|---|---|---|
| TENDRA-GOV-001 | Project Governance and Master Development Plan | `governance/TENDRA-GOV-001_Project_Governance_Master_Development_Plan_v1.1.pdf` | 1.1 | **Approved** baseline (19 Nov 2026) |
| TENDRA-DEC-001 | Product Decision Log | `governance/TENDRA-DEC-001_Product_Decision_Log_v1.1.pdf` | 1.1 | **Approved** baseline (19 Nov 2026) |
| TENDRA-DEC-001 | Product Decision Log | `governance/TENDRA-DEC-001_Product_Decision_Log_v1.3.md` | 1.3 | Working Draft — pending Project Owner review (records PD-001–010 and M1–M23; PDF not yet exported) |
| TENDRA-DEC-001 (earlier draft) | Product Decision Log | `governance/TENDRA-DEC-001_Product_Decision_Log_v1.2.md` | 1.2 | Superseded by v1.3 (kept, never approved) |
| (Annex A to DEC-001 review) | Chapter-to-Decision Reconciliation Register | `governance/TENDRA-DEC-001_Annex-A_Chapter_Reconciliation_Register_v0.3.md` | 0.3 | Working Draft — D1–D9 and O-1 to O-3 recorded; open items O-4 to O-10 |
| (Annex A, earlier version) | Chapter-to-Decision Reconciliation Register | `governance/TENDRA-DEC-001_Annex-A_Chapter_Reconciliation_Register_v0.2.md` | 0.2 | Superseded by v0.3 (kept) |
| (Annex A, earlier version) | Chapter-to-Decision Reconciliation Register | `governance/TENDRA-DEC-001_Annex-A_Chapter_Reconciliation_Register_v0.1.md` | 0.1 | Superseded by v0.2 (kept) |
| (Academic addendum) | Design Evolution Note to Chapters 1 and 2 | `submission/Tendra_Design_Evolution_Note_v0.2.md` | 0.2 | Working Draft — not yet submitted. The submitted academic PDF is not modified. |
| (Academic addendum, earlier version) | Design Evolution Note to Chapters 1 and 2 | `submission/Tendra_Design_Evolution_Note_v0.1.md` | 0.1 | Superseded by v0.2 (kept) |
| TENDRA-PRD-001 | Product Requirements Document | `governance/TENDRA-PRD-001_Product_Requirements_v1.2.pdf` | 1.2 | Working Draft — pending approval (kept unchanged) |
| TENDRA-PRD-001 | Product Requirements Document | — | 1.3 | Planned (Working Draft) |
| TENDRA-SRS-001 | Software Requirements Specification | — | 1.0 | Planned: Working Draft (Candidate Baseline) |
| TENDRA-UX-001 | UI/UX Specification | — | 0.1 | Planned |
| TENDRA-ARCH-001 | Technical Architecture | — | 0.1 | Planned |
| TENDRA-DBD-001 | Database Design and Data Dictionary | — | 0.1 | Planned |
| TENDRA-SEC-001 | Security and Access Control | — | 0.1 | Planned |
| TENDRA-TST-001 | Software Test Plan and Test Cases | — | 0.1 | Planned |
| TENDRA-RTM-001 | Requirements Traceability Matrix | — | 0.1 | Planned |
| TENDRA-TASK-001 | Development Task Register | — | 0.1 | Planned |
| TENDRA-CHG-001 | Change and Revision Log | `development/TENDRA-CHG-001_Change_and_Revision_Log_v0.2.md` | 0.2 | Working Draft |
| TENDRA-CHG-001 (earlier version) | Change and Revision Log | `development/TENDRA-CHG-001_Change_and_Revision_Log_v0.1.md` | 0.1 | Superseded by v0.2 (kept) |
| TENDRA-UM-001 | Student User Manual | — | — | Outline planned (later) |
| TENDRA-IMP-001 | Implementation and Technical Documentation | — | — | Outline planned (later) |

## Other references

| File | Purpose |
|---|---|
| `BRANCHING.md` | Git branching and commit workflow |
| `../design/figma/*.pdf` | 31 Figma screen exports — the visual source of truth (not all final) |
| `../firestore.rules` | Firestore Security Rules (deployed version verified identical on 6 Dec 2026) |
| `../CLAUDE.md` | Working instructions for Claude Code (to be aligned with these documents at the final integration stage) |

**Not yet in the repository:** the Chapter 1 and Chapter 2 academic document (*Tendra: An Adaptive Study Planner Mobile App*, CCE106/L, November 2026). A copy was supplied in the 6 Dec documentation session; adding it under `docs/submission/` is the Project Owner's choice. Its Table 6 defines the S01–S31 screen codes used for the Figma exports.

## Folder layout

| Folder | Contents |
|---|---|
| `governance/` | GOV-001, DEC-001, PRD-001 |
| `requirements/` | SRS-001 (planned) |
| `design/` | UX-001 (planned) |
| `architecture/` | ARCH-001 (planned) |
| `database/` | DBD-001 (planned) |
| `quality/` | SEC-001, TST-001, RTM-001 (planned) |
| `development/` | CHG-001, TASK-001 |
| `submission/` | Design Evolution Note (draft); UM-001, IMP-001 outlines (planned) |

Folders marked "planned" are created when their first document is written.

## Versioning (GOV-001 §8.3)

- `v0.x` — draft or internal working document.
- `v1.0` — first approved baseline.
- `v1.x` — controlled minor revision.
- `v2.0` — major structural or scope revision.

A document is labelled **Approved** only after the Project Owner explicitly approves it. Previous versions are kept, never overwritten.
