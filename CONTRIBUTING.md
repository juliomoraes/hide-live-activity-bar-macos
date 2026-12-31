# Contributing

Thank you for your interest in contributing to **Hide Live Activity Bar for macOS**!

## Git Flow Branching Model

This repository uses **Git Flow**:

- `main` — Production-ready releases only. Every merge into `main` is tagged with a Semantic Version (`vX.Y.Z`).
- `develop` — Main integration branch for upcoming releases. All feature branches are branched from and merged back into `develop`.
- `feature/<name>` — New features or enhancements (branch from `develop`, open PR targeting `develop`).
- `release/<version>` — Release preparation: version bumps (`VERSION`, `CHANGELOG.md`) and final fixes (branch from `develop`, merge into `main` and `develop`).
- `hotfix/<name>` — Urgent fixes for production releases (branch from `main`, merge into `main` and `develop`).

### Example Workflow

```bash
# Start a new feature
git checkout develop
git pull origin develop
git checkout -b feature/my-improvement

# Make changes, commit with Conventional Commits, and push
git push -u origin feature/my-improvement
```

## Commit Messages

We follow [Conventional Commits](https://www.conventionalcommits.org/):

- `feat:` — A new feature
- `fix:` — A bug fix
- `docs:` — Documentation changes
- `refactor:` — Code restructuring without behavior changes
- `chore:` — Maintenance, build scripts, or tooling updates

## Testing Before Opening a PR

Run the unit tests, release build, and shell script syntax checks locally:

```bash
swift test
swift build -c release
bash -n install.sh
bash -n uninstall.sh
```

## Code of Conduct

Please review and follow our [Code of Conduct](CODE_OF_CONDUCT.md).
