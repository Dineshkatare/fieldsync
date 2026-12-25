# ADR-0001: Use Drift (SQLite) as the local database

- **Status:** accepted
- **Date:** 2026-12-25
- **Issue:** [#5](https://github.com/Dineshkatare/fieldsync/issues/5), built in [#4](https://github.com/Dineshkatare/fieldsync/issues/4)

## Context

Inspectors work where there is no signal, so the database on the device is the source of truth. The server catches up later. The database has to handle:

1. **Related data.** An inspection has checklist items and photos. Deleting an inspection must not leave orphans.
2. **Several writes as one.** Each local change will be saved together with an outbox entry that says "send this to the server" ([#7](https://github.com/Dineshkatare/fieldsync/issues/7)). If only one of the two is saved, a change is lost or a phantom one is sent.
3. **Screens that update themselves.** Background sync changes data while a screen is open.
4. **IDs made on the device.** Records are created offline, so their ids are UUID strings, not numbers handed out by a server.
5. **Safe upgrades.** A bad migration can destroy inspections that were never synced.

The backend is planned on Postgres, which is also relational.

## Options

Versions checked on pub.dev on 2026-12-25.

| | Drift 2.36.0 | sqlite3 3.9.4 (or sqflite 2.4.8) | ObjectBox 5.3.2 | Key-value store (hive_ce 2.26.3) |
|---|---|---|---|---|
| Related data | Foreign keys and joins | Foreign keys and joins | Built-in object links | By hand |
| Transactions across record types | Yes | Yes | Yes | Not documented |
| Queries | Typed Dart, checked at compile time | SQL in strings | Typed Dart | Read by key |
| Self-updating queries | Built in | We would build them | Not evaluated | Not evaluated |
| UUID as the primary key | Yes | Yes | No, needs a 64-bit integer id | Yes |
| Schema changes | Explicit steps, with generated tests | Explicit steps, tests by hand | Automatic, but a type change does not carry data over | By hand |
| Code generation | Yes | No | Yes | Optional |

**Plain sqlite3 or sqflite** gives the same database engine with fewer dependencies. We would have to write the row mapping, change notifications and migration tests that Drift already has.

**ObjectBox** needs an integer id on every object, so each record would carry two identities: that id and our UUID. Most upgrades need no migration code, but for unsynced data we prefer explicit steps we can test.

**A key-value store** suits settings and caches. Here, relations and all-or-nothing writes would become our own code, in the part of the app where a bug loses data.

## Decision

Use **Drift**.

- Tables with foreign keys match the data, and are close to the planned Postgres tables.
- One transaction can cover a change and its outbox entry.
- `watch()` queries emit again when their tables change, so screens follow the database and don't need to know that sync exists.
- Each schema version is exported to `drift_schemas/`, so upgrades can be tested from every released version.

Drift stays in the data layer. The domain and the UI depend on the `InspectionRepository` interface, never on Drift types.

## Consequences

**Good**

- Repository tests run on an in-memory database, in plain `flutter test`, with no emulator.
- It is ordinary SQLite underneath, so standard tools can open the file and the data is not tied to Drift.

**Bad**

- There is a code generation step. We commit the output so a fresh clone runs, and CI fails if it is out of date.
- Every table change needs a version bump, a schema export and a migration step.
- Each model exists twice, as a database row and as a domain object, with mapping between them.
- Change notifications work per table, so a watched query can re-run for a change that doesn't affect it. We will measure this with 5,000 inspections in [#17](https://github.com/Dineshkatare/fieldsync/issues/17).

## When to reconsider

If profiling in #17 shows the database is the bottleneck after adding indexes and paging, or if Drift stops being maintained. The repository interface limits a switch to the data layer.

## Sources

- [Drift: setup](https://drift.simonbinder.eu/setup/), [migrations](https://drift.simonbinder.eu/migrations/), [testing](https://drift.simonbinder.eu/testing/)
- [ObjectBox: getting started](https://docs.objectbox.io/getting-started) (ids), [data model updates](https://docs.objectbox.io/advanced/data-model-updates)
- [sqflite](https://pub.dev/packages/sqflite), [hive_ce](https://pub.dev/packages/hive_ce)
