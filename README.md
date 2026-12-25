# fieldsync

[![CI](https://github.com/Dineshkatare/fieldsync/actions/workflows/ci.yaml/badge.svg)](https://github.com/Dineshkatare/fieldsync/actions/workflows/ci.yaml)

Offline-first field inspection app built with Flutter. Inspectors capture checklists and photos with no signal; the app syncs and resolves conflicts when they're back online.

**Status:** early development. The project skeleton is in place; see the [roadmap board](https://github.com/users/Dineshkatare/projects/3) for what's next.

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

## Project structure

```
lib/
  app.dart                 # MaterialApp: theme and home screen
  core/                    # code shared by all features (theme, database, Result type)
  features/
    inspections/
      domain/              # pure Dart models and rules, no Flutter imports
      data/                # local database and sync with the backend
      presentation/        # screens and widgets
drift_schemas/             # exported database schema, one file per version
test/                      # mirrors lib/
```

Code is grouped by feature first, then by layer. Each feature keeps its own `domain`, `data` and `presentation`, so a feature can be understood, tested or removed in one place.

## License

MIT. See [LICENSE](LICENSE).
