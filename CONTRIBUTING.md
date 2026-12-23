# Contributing

`main` is the only long-lived branch. Every change reaches it through a short-lived branch and a pull request, squash-merged.

## Why not push to main

Several sessions work on Fluide at the same time, each in its own git worktree, and every push to `main` deploys the PWA on Vercel. A branch per change keeps parallel work apart and leaves a review step before anything ships.

## One change, one branch

- Branch from an up-to-date `main`, in its own worktree. Never two writers in one checkout.
- One branch carries one goal: one story, one fix, one doc update.
- Name it `<type>/<ticket>-<slug>`, lowercase, words joined by hyphens:
  - `feat/e07-home-tabata`, `fix/e05-slow-tempo-load`, `docs/readme-app-v1`, `chore/sounds-source`
  - `<ticket>` is the BMad story ref when there is one (`bmad-build` reads it from the branch name); leave it out otherwise.
  - Types: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`.
- A session that starts on a generated `claude/<name>` branch renames it before its first push: `git branch -m feat/e07-home-tabata`.
- Keep the branch short-lived: open the pull request as soon as the change works, merge within the day when possible.

## Pull requests

- Title in [Conventional Commits](https://www.conventionalcommits.org/) form, it becomes the commit on `main`: `feat(app): Tabata or AMRAP at home`, `fix(pwa): neck flexion counts as mobility`. Scope `app` for the Flutter app, `pwa` for the PWA.
- The version bump goes in the same pull request as the change, not in a separate one: `app/pubspec.yaml` for the app, `js/version.js` and `CACHE` in `sw.js` for the PWA.
- Tests pass before review: `flutter analyze`, `flutter test` and `dart test` in `app/` (see [`app/README.md`](app/README.md)), `node --test test/*.test.js` for the PWA.
- Screenshots go in the pull request itself (drag and drop into the description or a comment), never in a branch.

## Merging

- **Squash and merge** only: one commit per pull request on `main`, linear history.
- The branch is deleted on GitHub at merge. Delete it locally too, with its worktree.
- After the merge, tag the release on the squash commit: `app-v<pubspec version>` for the app (pre-release for now), `v<version>` for the PWA, with release notes.

## Rules on main

A GitHub ruleset protects `main`: no direct push, no force push, no deletion, linear history required.
