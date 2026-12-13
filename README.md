# fieldsync

Offline-first field inspection app built with Flutter. Inspectors capture checklists and photos with no signal; the app syncs and resolves conflicts when they're back online.

**Status:** early development. The project skeleton is in place; see the [roadmap board](https://github.com/users/Dineshkatare/projects/3) for what's next.

## How to run

Requires Flutter **3.50.3** (stable, Dart 3.14.3) and an Android emulator or device.

```bash
flutter pub get
flutter run
```

Checks run before every commit:

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test --coverage
```

## Project structure

```
lib/
  app.dart                 # MaterialApp: theme and home screen
  core/                    # code shared by all features (theme, later: errors, utils)
  features/
    inspections/
      domain/              # pure Dart models and rules, no Flutter imports
      data/                # local database and sync with the backend
      presentation/        # screens and widgets
test/                      # mirrors lib/
```

Code is grouped by feature first, then by layer. Each feature keeps its own `domain`, `data` and `presentation`, so a feature can be understood, tested or removed in one place.

## License

MIT. See [LICENSE](LICENSE).
