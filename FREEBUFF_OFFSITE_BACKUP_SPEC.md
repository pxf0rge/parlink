# FREEBUFF — Off-Site Backup Implementation Specification

| Field | Value |
|---|---|
| Date | 2026-12-19 |
| Status | **DESIGNED — NOT IMPLEMENTED** (no authorized destination or credentials exist) |
| Local backup state | `/usr/local/sbin/parlink_backup.sh`, `/etc/cron.d/parlink-backup`, `/var/backups/parlinkapp` |
| Local retention | 14 days; unchanged by this design |

---

## 1. Why This Is Not Implemented Yet

Infrastructure inspection on `parlinkapp.ir` found:

- Available tools: `rsync`, `scp`, `ssh`, `tar`, `openssl`, `gpg`, `curl`.
- Not installed: `rclone`, `aws`, `s3cmd`, `restic`, `borg`, `age`.
- No backup-related environment variables are set.
- No `/root/.config/rclone`, cloud credentials, or existing off-site backup integration exists.
- The backup script contains no `rsync`, `scp`, `s3`, `rclone`, `curl`, or `ssh`.
- No owner-controlled off-site host, bucket, endpoint, or credentials were provided.

Per the task rules, no destination or credential was invented. This document is the concrete implementation specification. `ops/parlink_backup_offsite.sh.template` is an uninstalled template; it was not deployed or run.

## 2. Required Properties

| Requirement | Design |
|---|---|
| Encrypted transfer | Two layers: SSH transport (`scp`/`ssh` with host-key checking) plus GPG encryption of the dump before transfer. The off-site copy is encrypted at rest. |
| Secure credential handling | Destination config and key paths live in `/etc/parlink-backup-offsite.env` (`root:root`, mode `600`). Dedicated SSH key `/etc/parlink-backup-offsite.key` (`root:root`, mode `600`). GPG public recipient key imported for root only; private key stays off the production host. No secrets in source code, Git, reports, or command output. |
| No secrets in source/Git | Script reads an env file outside the repository. Placeholders only in the template. `.gitignore` already excludes `config.local.php`, `.deploy-secrets`, `DEPLOY_INFO.md`, and deployment tooling. |
| Automatic verification after transfer | Compare local SHA-256 of the encrypted archive with `sha256sum` of the remote encrypted archive. Any mismatch exits non-zero and logs an error. Additionally, a scheduled or manual restore drill fetches one encrypted archive off-site and decrypts/verifies it where the private key is available. |
| SHA-256 comparison | `sha256sum` on local encrypted file and on remote file; automatic equality check before retention runs. |
| Retention policy | **Local: never deleted by the off-site job.** Existing local 14-day daily retention stays unchanged. **Off-site: keep 30 daily encrypted backups, then keep 12 monthly encrypted backups** (first day of month), deleting only older off-site copies. Existing local backups are never deleted after a successful transfer. |
| Failure logging and alerting | Every outcome is written to syslog tag `parlink-offsite` and appended to `/var/log/parlink_offsite_backup.log`. Non-zero exit on any failure. Cron line redirects output to the log. Alerting requires an owner-approved channel (mail alias or webhook URL stored only in the root env file); no alerting channel exists today. |
| Documented restore procedure | See §6. The procedure verifies the encrypted file, decrypts, verifies gzip and hash, and restores to a fresh database. |

## 3. Recommended Architecture

### Option A — Dedicated off-site Linux host over SSH (recommended)

- Use a separate host/location controlled by the owner, with a dedicated non-root user (for example `parlink-backup`).
- Authorize a dedicated SSH key only for that user and restrict it (example `authorized_keys` command restriction to an upload directory, or at minimum a chroot/restricted path).
- Generate GPG key pair for backups: public key on the production host, private key held off-site (not on `parlinkapp.ir`).
- Store config in `/etc/parlink-backup-offsite.env`:
  ```
  OFFSITE_HOST=<owner-provided host>
  OFFSITE_USER=parlink-backup
  OFFSITE_PATH=<owner-provided path>
  OFFSITE_SSH_KEY=/etc/parlink-backup-offsite.key
  OFFSITE_GPG_RECIPIENT=<key fingerprint or email>
  ```
- Schedule after the local backup: `/etc/cron.d/parlink-offsite-backup`, for example `45 2 * * * root /usr/local/sbin/parlink_backup_offsite.sh >> /var/log/parlink_offsite_backup.log 2>&1`.

### Option B — S3-compatible object storage

- Install `rclone` (not present today), configure a remote in `/root/.config/rclone/rclone.conf` (mode `600`) or a root env file, and upload the GPG-encrypted archive to a private bucket with server-side encryption and object versioning.
- Verify by comparing the remote object SHA-256 (`rclone sha1sum`/provider checksum or download-and-verify) with the local encrypted file hash. Prefer a provider that exposes SHA-256 metadata.
- Retention by object lifecycle policy (30 days, then monthly archive bucket), plus an explicit check before upload.

Both options keep the same properties: encrypt before transfer, verify hash after transfer, keep local backups, document restore.

## 4. Integration Point in the Existing Daily Backup

Current local script (installed, verified):

1. `mysqldump --single-transaction ... parlink | gzip -c > parlink_daily_<UTC>.sql.gz.tmp`
2. Move to final name, `chmod 600`, write `.sha256`, run `gzip -t`, `sha256sum -c`.
3. Local 14-day retention.
4. Log to syslog `parlink-backup`.

Recommended change once a destination exists: after local verification succeeds, call the off-site script with the same backup filename (not by editing the schema or migration flow). A failure of the off-site copy must not delete the local file and should leave the local backup valid.

## 5. Exact Owner Actions Required to Enable It

1. Choose Option A or Option B and provide the destination details:
   - Option A: destination hostname/IP, dedicated username, target path, and SSH host key fingerprint.
   - Option B: provider, endpoint/region, private bucket name, and access credentials stored only in root-only config on production.
2. Approve creation of the dedicated backup account/key (and GPG key pair if Option A).
3. Approve installation of the off-site script and second cron entry.
4. Provide/approve an alert destination (email or webhook) for failure notifications.
5. Approve running one real transfer and one restore drill from the off-site copy.

After these steps: install the script, test one transfer, verify remote SHA-256, verify restore from the off-site copy into a disposable database (expected 138 tables), and confirm retention behavior without deleting existing backups.

## 6. Restore Procedure from Off-Site Copy

1. On the off-site host (or a secure workstation holding the private key), verify the encrypted file:
   ```
   sha256sum parlink_daily_<stamp>.sql.gz.gpg
   ```
   Compare with the stored `.sha256` value from transfer.
2. Decrypt to a secure temporary location:
   ```
   gpg --output parlink_daily_<stamp>.sql.gz --decrypt parlink_daily_<stamp>.sql.gz.gpg
   ```
3. Verify integrity and hash:
   ```
   gzip -t parlink_daily_<stamp>.sql.gz
   sha256sum parlink_daily_<stamp>.sql.gz
   ```
   Compare the hash with the original local `.sha256` value (if retained in the off-site record).
4. Restore to a fresh disposable database first and count tables (expected 138):
   ```
   mysql -e "CREATE DATABASE parlink_restore_verify CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
   zcat parlink_daily_<stamp>.sql.gz | mysql parlink_restore_verify
   mysql -N -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='parlink_restore_verify';"
   ```
5. For a real production restore, follow the maintenance and rollback steps in `FREEBUFF_FINAL_RELEASE_VERIFICATION_REPORT.md` §5. Keep production `config.local.php`; the runtime DB user must keep only `SELECT, INSERT, UPDATE, DELETE` on `parlink.*`.

## 7. Current Status Summary

- **Implemented:** No (design and template only).
- **Locally tested:** Template syntax reviewed; not executed against any destination.
- **Deployed:** No.
- **Owner action required:** Destination, credentials/keys, alert channel, transfer test, restore drill.
- **Local backups deleted by this work:** None.
