# Devlog

Short notes on what I built and learned. Newest first.

## Week 1 (Dec 13 to 25, 2026): foundation

**Built:** the project skeleton, CI, the domain models, and the local database.

**Learned**

- **`INSERT OR REPLACE` can delete child rows.** SQLite removes the old row before inserting the new one. With `ON DELETE CASCADE`, updating an inspection that way would delete its checklist and photos. An upsert changes the row in place. There is a test for this.
- **How dates are stored matters.** Drift saves dates as unix seconds by default. That drops milliseconds, so a saved inspection would not equal the one read back. ISO text keeps them.
- **SQLite does not enforce foreign keys by default.** Each connection has to run `PRAGMA foreign_keys = ON`.
- **Windows has a 260-character path limit.** The Android build failed with "Could not write file" only because the project sat in a deep folder. A shorter path fixed it.

**Next:** the inspection list and edit screens, working fully offline.
