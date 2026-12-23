# Contributing to `pubdev-mobile`

Thank you for your interest in contributing to `pubdev-mobile`!

## Prerequisites

- **Flutter SDK:** stable channel (`3.47+`)
- **Dart SDK:** `^3.11.0` (matching `pubspec.yaml`)
- Xcode (for iOS builds/simulators) and/or Android Studio (for Android emulators)

## Local development workflow

1. Fork the repository and create a branch from `main`.
2. Install dependencies from the repository root:
   ```bash
   flutter pub get
   ```
3. Follow the existing feature-first architecture under `lib/`:
   - `lib/core/` — shared networking (`Dio`), theming, routing (`GoRouter`), utilities, and reusable widgets.
   - `lib/features/<feature>/` — `domain/`, `data/`, and `presentation/` layers using modern Riverpod (`Notifier` / `AsyncNotifier` / `FutureProvider.family`).
4. Run all local checks before committing:
   ```bash
   dart format --output=none --set-exit-if-changed .
   flutter analyze --fatal-infos
   flutter test
   ```

## Branch naming

All changes should be submitted via a Pull Request from a branch named with the
same prefix as [Conventional Commits](https://www.conventionalcommits.org/):

- `feat/<short-description>`
- `fix/<short-description>`
- `perf/<short-description>`
- `docs/<short-description>`
- `chore/<short-description>`
- `ci/<short-description>`
- `refactor/<short-description>`
- `test/<short-description>`

## Commit conventions

This repository follows [Conventional Commits](https://www.conventionalcommits.org/):

- `feat:` — new feature or user-facing capability
- `fix:` — bug fix
- `perf:` — performance or caching improvement
- `docs:` — documentation or template updates
- `test:` — adding or updating unit/widget tests
- `refactor:` — code restructuring without behavior changes
- `ci:` — CI/workflow changes
- `chore:` — maintenance, assets, or tooling

## Pull request guidelines

- Keep pull requests focused on a single issue or concern.
- Reference the related issue (e.g., `Closes #1`).
- Add or update unit/widget tests for any behavior or layout change.
- Verify narrow screens and both light and dark themes when changing UI.
- Ensure `dart format`, `flutter analyze --fatal-infos`, and `flutter test` pass.
