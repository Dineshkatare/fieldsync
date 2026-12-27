# fieldsync

[![CI](https://github.com/Dineshkatare/fieldsync/actions/workflows/ci.yaml/badge.svg)](https://github.com/Dineshkatare/fieldsync/actions/workflows/ci.yaml)

Offline-first field inspection app built with Flutter. Inspectors capture checklists and photos with no signal; the app syncs and resolves conflicts when they're back online.

**Status:** early development. You can create, edit and complete inspections with no connection, and every change is queued for sync. Sending the queue and photos are next. See the [roadmap board](https://github.com/users/Dineshkatare/projects/3) for the plan.

## How to run

Requires Flutter **3.50.3** (stable, Dart 3.14.3) and an Android emulator or device.

```bash
flutter pub get
flutter run
```

Run the same checks as CI before pushing:

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test --coverage
```

After changing a database table or DAO, regenerate the Drift code (it is committed, and CI checks it is up to date):

```bash
dart run build_runner build
```

A table change also needs a higher `schemaVersion` in `app_database.dart` and a migration: `dart run drift_dev make-migrations`.

[CI](.github/workflows/ci.yaml) runs these on every pull request and every push to `main`, and builds a debug APK in parallel. The coverage report (`lcov.info`) is attached to each run.

## Architecture

The device's database is the source of truth. Screens read and write only that, and sync will run separately. Dashed parts are planned.

```mermaid
flowchart LR
  UI["Screens<br/>(Riverpod, go_router)"] --> Repo["InspectionRepository<br/>(domain interface)"]
  Repo --> Impl["DriftInspectionRepository"]
  Impl --> DB[("SQLite via Drift")]
  DB -.-> Sync["Sync engine<br/>(sends the outbox)"]
  Sync -.-> API["Supabase"]
```

Every change is saved together with an entry in the `outbox` table, in one transaction, so no edit can miss the sync queue. Editing the same record again updates its waiting entry instead of adding another. [`outbox_table.dart`](lib/core/database/outbox_table.dart) explains why that is safe.

Decisions and their trade-offs are recorded in [docs/adr](docs/adr):

- [ADR-0001: Use Drift (SQLite) as the local database](docs/adr/0001-local-database.md)

What I learned along the way is in the [devlog](docs/devlog.md).

## Project structure

```
lib/
  app.dart                 # MaterialApp: theme and router
  core/                    # code shared by all features (theme, router, database, Result type)
  features/
    inspections/
      inspection_providers.dart  # wires the layers together
      domain/              # pure Dart models and rules, no Flutter imports
      data/                # local database and sync with the backend
      presentation/        # screens and widgets
docs/                      # decision records (ADRs) and devlog
drift_schemas/             # exported database schema, one file per version
test/                      # mirrors lib/
```

Code is grouped by feature first, then by layer. Each feature keeps its own `domain`, `data` and `presentation`, so a feature can be understood, tested or removed in one place.

## License

MIT. See [LICENSE](LICENSE).
