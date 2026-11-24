# Tendra — Git branching workflow

Model: **main + develop + feature branches** (a simplified Git Flow). Repository: private, on GitHub.

| Branch | Purpose | Rules |
|---|---|---|
| `main` | Stable, demo-ready releases only | Changes arrive **only** by pull request from `develop`. Each merge is tagged (`v0.1.0`, `v0.2.0`, …). |
| `develop` | Integration branch; default branch on GitHub | Changes arrive **only** by pull request from `feature/*` or `fix/*`. Must always build and pass tests. |
| `feature/<dd>-<short-name>` | One roadmap task | Branch from `develop`, e.g. `feature/01-foundation`, `feature/02-auth`. Deleted after merge. |
| `fix/<short-name>` | Bug fix | Branch from `develop`, merged back by pull request. |

## Daily routine

```
git switch develop
git pull
git switch -c feature/02-auth         # new branch for today's task
# ...work, then commit in small steps:
git add .
git commit -m "feat(auth): add email sign-up screen"
git push -u origin feature/02-auth
```

Then on GitHub: open a pull request **feature/02-auth → develop**, check the description lists what changed and how it was tested, and merge with **Squash and merge**. Delete the branch.

## Before every pull request

1. `flutter analyze` — no errors.
2. `flutter test` — all tests pass.
3. Run the app on a device or emulator and check the changed screens.

## Releases (milestones)

At a stable point (end of Day 7, Day 11, Day 14), open a pull request **develop → main**, merge with **Create a merge commit**, then tag:

```
git switch main
git pull
git tag -a v0.1.0 -m "Foundation + auth + exams"
git push origin v0.1.0
```

## Commit messages

`type(scope): summary` — types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`. Examples: `feat(plan): generate sessions from availability`, `test(scheduling): never schedule on exam day`.

## Never commit

Passwords, keystores (`*.jks`, `key.properties`), `.env` files, or `android/local.properties`. Firebase's `google-services.json` and `firebase_options.dart` identify the project but are not secrets; they may be committed to this private repository. Security comes from Firestore rules.

## Branch protection

GitHub enforces branch protection on **private** repositories only with GitHub Pro (free for students through the GitHub Student Developer Pack). With Pro, protect `main` and `develop`: require a pull request before merging and block force pushes. Without Pro, follow the rules above by habit.
