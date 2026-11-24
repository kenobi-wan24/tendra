# Data layer (the "Model" in MVVM)

- `services/` — thin wrappers around outside systems (Firebase Auth, Cloud Firestore). No app logic. Added from Day 2.
- `repositories/` — the single source of truth for each kind of data (exams, topics, availability, sessions). They use services, convert Firestore maps into domain models, and handle errors. ViewModels talk to repositories, never to services or Firestore directly.
