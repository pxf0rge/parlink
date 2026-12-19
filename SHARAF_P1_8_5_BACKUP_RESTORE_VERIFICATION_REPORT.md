# Phase P1.8.5 — Production Database Backup & Isolated Restore Verification Report

**Date:** 2026-12-16  
**Production Host:** `parlinkapp.ir` (`srv5856293126`)  
**Final Classification:** **VERIFIED BACKUP & RESTORE**

---

## 1. Executive Summary

A full transactional backup of the production `parlink` database (`MySQL 8.0.46-0ubuntu0.24.04.6`, 134/134 InnoDB tables) was executed via `mysqldump --single-transaction`, verified with `gzip -t` and `sha256sum`, and restored into an isolated non-production database (`parlink_restore_p185_20261216_133435Z`). Schema metadata (`134` tables, `155` foreign keys, `52` unique constraints) and exact `COUNT(*)` row counts across all **134/134** base tables matched 100% with zero errors. Production was never modified.

---

## 2. Production Server Identity (**VERIFIED**)

- **Hostname:** `srv5856293126` (`parlinkapp.ir`)
- **MySQL Version:** `8.0.46-0ubuntu0.24.04.6`
- **Production Database:** `parlink` (`134` base tables, `134` InnoDB, `0` views/routines/triggers/events)
- **Disk Space Before Backup:** `32G` free (`33%` used on `/`)
- **Available RAM:** `1037 MB` free/available (`1967 MB` total) + `1529 MB` free swap

---

## 3. Backup Prerequisites (**VERIFIED**)

- Backup directory `/var/backups/parlinkapp` verified (`drwx------`, `root:root`); existing 24 backup subdirectories preserved untouched.
- Auth mechanism: local `root` `auth_socket` (zero plaintext passwords used or exposed).
- Confirmed 134/134 base tables use `InnoDB`, making `--single-transaction` consistent without global locks.

---

## 4. Backup Execution Details (**VERIFIED**)

- **Backup File:** `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz`
- **Checksum File:** `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz.sha256`
- **Start (UTC):** `2026-12-16T13:34:35+00:00`
- **End (UTC):** `2026-12-16T13:35:32+00:00` (57 seconds)
- **Exit Codes:** `mysqldump = 0`, `gzip = 0`, `stderr = 0 bytes`
- **Size & Permissions:** `146,101,346` bytes (~139.3 MB), `-rw-------` (`0600`), `root:root`

---

## 5. Backup File Integrity (**VERIFIED**)

- `gzip -t`: **PASS**
- SQL stream verification:
  - `CREATE TABLE` count: `134`
  - `INSERT INTO` count: `796`
  - `FOREIGN KEY` constraints: `155`
  - `CREATE DATABASE` / `USE` statements: `0` (safe for isolated DB restore)
  - `DEFINER=` clauses: `0`
  - Dump footer: `-- Dump completed on 2026-12-16 17:05:32`

---

## 6. SHA-256 Verification (**VERIFIED**)

- **SHA-256:** `917705fe34b6bc248e4b9f1b3838ee845f2120cab3bd8ff024f3079f84302411`
- Saved to `/var/backups/parlinkapp/parlink_full_p185_20261216_133435Z.sql.gz.sha256` (`chmod 600`).

---

## 7. Isolated Restore Procedure (**VERIFIED**)

- **Isolated Target DB:** `parlink_restore_p185_20261216_133435Z`
- Verified target did not exist (`TARGET_EXISTS_BEFORE = 0`) and target != `parlink`.
- Created with `CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci` (`CREATE_DB_EXIT = 0`).
- Executed: `zcat <BK> | mysql --default-character-set=utf8mb4 parlink_restore_p185_20261216_133435Z`.

---

## 8. Restore Results (**VERIFIED**)

- **Start (UTC):** `2026-12-16T13:36:45+00:00`
- **End (UTC):** `2026-12-16T13:37:54+00:00` (69 seconds)
- **Exit Codes:** `zcat = 0`, `mysql = 0`, `stderr = 0 bytes`

---

## 9. Schema Comparison (**VERIFIED**)

| Metric | `parlink` (Prod) | `parlink_restore_p185_20261216_133435Z` | Match |
|---|---|---|---|
| Base Tables | `134` | `134` | **VERIFIED** |
| InnoDB Tables | `134` | `134` | **VERIFIED** |
| Views / Routines / Triggers / Events | `0 / 0 / 0 / 0` | `0 / 0 / 0 / 0` | **VERIFIED** |
| Foreign Keys | `155` | `155` | **VERIFIED** |
| Unique Constraints | `52` | `52` | **VERIFIED** |
| Identical Table Name List | `YES` | `YES` | **VERIFIED** |

---

## 10. Data Comparison (**VERIFIED**)

- Exact `COUNT(*)` executed across all 134 base tables in both databases: **`134/134` exact match**, **`MISMATCHES = NONE`**.

---

## 11. Sharaf-Specific Verification (**VERIFIED**)

| Table | `parlink` Rows | Restored Rows | PK Range (`MIN:MAX`) | Status |
|---|---|---|---|---|
| `sharaf_workgroups` | `7` | `7` | `1:7` | **VERIFIED** |
| `sharaf_users` | `32` | `32` | `6:133` | **VERIFIED** |
| `sharaf_roles` | `16` | `16` | `academia:young_innovator` | **VERIFIED** |
| `sharaf_issues` | `4` | `4` | `access:water` | **VERIFIED** |

Confirmed absent in both `parlink` and `parlink_restore_p185_20261216_133435Z`: `sharaf_workgroup_members`, `sharaf_workgroup_activity_log`, `sharaf_workgroup_applications`, `sharaf_workgroup_invitations`.

---

## 12. Storage Consumption (**VERIFIED**)

- Backup file: `146,101,346` bytes (`~139.3 MB`)
- Restored isolated database: `995.11 MB` (`parlink` = `987.03 MB`)
- Remaining disk space on `/`: **`30G` free** (`37%` used)
- Both backup and isolated database remain preserved on the server for operator inspection/cleanup.

---

## 13. Recovery Instructions

See [`SHARAF_P1_8_5_RECOVERY_INSTRUCTIONS.md`](file:///c:/Parlink/SHARAF_P1_8_5_RECOVERY_INSTRUCTIONS.md).

---

## 14. Remaining Risks

- Live production traffic written *after* `2026-12-16T13:34:35Z` is not included in this snapshot; take a fresh delta/pre-cutover snapshot immediately before running P1.1–P1.4 migrations if significant time elapses.

---

## 15. Final Classification: **VERIFIED BACKUP & RESTORE**

All backup, integrity, SHA-256, isolated restore, schema, and 134/134 exact row-count checks passed with zero errors and zero production modifications.
