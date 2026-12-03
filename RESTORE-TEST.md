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
