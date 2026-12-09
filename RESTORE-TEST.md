# ClientoraHQ Self-Hosting – Restore & Rollback Test

**Date:** 3 December 2026

## 1. Backup Verification

Backup: `backups/appdb_2026-12-02_20-54-40.sql.gz`

- Size: 1.6 KB
- gzip integrity: PASS

## 2. Database Restore

Command: `./restore.sh backups/appdb_2026-12-02_20-54-40.sql.gz`

Target database: `appdb_restore_test`

Result: SUCCESS

Production database was not deleted or modified by this test.

## 3. Restored Data Verification

| Table | Recovered Records |
|---|---:|
| todos | 6 |
| volume_test | 2 |
| Total | 8 |

Both tables and their records were verified successfully.

## 4. Restore Log

File: `backups/logs/restore.log`

Latest result: SUCCESS: Restore completed in appdb_restore_test

## 5. Docker Images

| Version | Image | Image ID |
|---|---|---|
| V1 | clientorahq-app:v1 | 9aa08a40bef0 |
| V2 | clientorahq-app:v2 | ece5987bfa52 |

Older image preserved: `clientorahq-app:legacy-2026-11-23`

## 6. Update Test

V1 to V2:
- V2 image deployed successfully.
- HTTPS returned HTTP 200.
- Version 2 marker verified.

Result: PASS

## 7. Rollback Test

V2 to V1:
- V1 image restored successfully.
- Container status: running.
- Health: healthy.
- HTTPS returned HTTP 200.
- Version 2 marker absent.
- Previous page title verified: Todo List.

Result: PASS

## 8. Git Evidence

V2 commit: `10c00c7`

Previous commit: `8dd3265`

## 9. Final Summary

| Test | Status |
|---|---|
| Backup integrity | PASS |
| Database restore | PASS |
| Tables verification | PASS |
| Records verification | PASS |
| V1 to V2 update | PASS |
| V2 to V1 rollback | PASS |
| HTTPS verification | PASS |

**Conclusion:** Database backup recovery and application update/rollback procedures were successfully tested. The production database remained separate from the destructive restore test.

---

# Task 2 – Day 1: Live App Database Recovery Test

**Date:** 9 December 2026

## 1. Backup Creation

Backup file: `~/clientorahq-backups/appdb_day1_restore_test.dump`

- Format: PostgreSQL custom format
- Source database: `appdb`
- Backup integrity and contents: VERIFIED

## 2. Staging Restore Verification

Restored the backup into a separate local database:

Target database: `appdb_restore_day1`

| Table | Restored Rows |
|---|---:|
| todos | 6 |
| volume_test | 2 |
| Total | 8 |

Result: PASS

## 3. Record Recovery Test

Test record: `testing78`

- Record ID: `11ffe4ec-212f-4cb2-a4f1-e80d6ee8356d`
- Recovery source: verified staging restore
- Recovery CSV: `~/clientorahq-backups/testing78_recovery.csv`

Test procedure:

1. Exported the selected record from `appdb_restore_day1`.
2. Verified the recovery CSV contained its header and one data row.
3. Deleted the selected record from the local `appdb`.
4. Verified that the record was missing (0 rows).
5. Imported the record from the recovery CSV.
6. Verified the original ID, text and timestamps were restored.

Result: PASS

## 4. Final Database Verification

| Table | Before Test | After Recovery |
|---|---:|---:|
| todos | 6 | 6 |
| volume_test | 2 | 2 |

Result: PASS

## 5. Final Summary

- PostgreSQL backup created successfully.
- Backup restored successfully into a separate staging database.
- Selected record deletion and recovery tested in the local `appdb`.
- Original record ID and timestamps verified.
- Final database row counts matched the initial counts.

**Conclusion:** Local database backup verification and record-level recovery were successfully tested. This test was performed on the local development environment, not on ClientoraHQ's production server.
