# Domain layer (pure Dart — no Flutter or Firebase imports)

- `models/` — immutable app models: Exam, Topic, Availability, StudySession… (hand-written `fromMap` / `toMap`, no code generation).
- `scheduling/` — the scheduling engine: plan generator, missed-session detector, recovery planner, progress calculator. Every scheduling rule in CLAUDE.md §3 has a unit test in `test/domain/scheduling/`.
