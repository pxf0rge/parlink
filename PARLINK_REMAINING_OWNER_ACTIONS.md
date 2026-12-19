# Parlink — Remaining Owner Actions

**Release:** `1.0.1+2` — branch `worca-cc/worca-final-project-closure-handover-retirement-45f06a34`
**Date:** 2026-12-19
**Source:** plan §3 gap classification rows 6, 9, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 24 (and deferred-by-design rows).
**Secrets:** none in this document.

---

## Priority definitions

- **P0** — do before any further release or production exposure.
- **P1** — do soon; blocks production confidence or data safety.
- **P2** — planned work; do at owner's convenience.
- **P3** — hardening; deferrable.

---

## P0

| # | Action | Why | Notes |
|---|---|---|---|
| 21 | **Rotate the server root credential** disclosed in the audit chat (not in repo, not used) | Credential exposure; never invent or modify credentials | Owner performs rotation out of band |

## P1

| # | Action | Why | Notes |
|---|---|---|---|
| 13 | **Configure off-site/off-host backup** | Current backups are same-disk only; single point of failure | Add off-site copy of backup script + cron |
| 12 | **Observe the first scheduled backup run** | Backup script + cron installed; first scheduled run not yet observed | Confirm `sha256sum -c` / `gzip -t` pass on schedule |
| 19 | **Rotate AI / SMS credentials** (`AI_UPSTREAM_KEY`, LiveKit secrets, SMS.ir) | Requires provider access; never rotate without owner | Read from `config/config.local.php`, `.deploy-secrets`, env |
| 20 | **Confirm legacy AI credential revocation** | Issuer confirmation still open | Contact AI upstream issuer |
| 5 | **APK distribution + device smoke test** | Release APK rebuilt from this release's source (new SHA-256; old hash `1eb2cb8f…` applies only to the pre-change build) | Install/startup on an authorized physical device; no authorized device here |
| 6 | **Admin / Web browser acceptance** | No authorized device or browser automation here | Manual browser acceptance of Admin panel and Flutter Web build |

## P2

| # | Action | Why | Notes |
|---|---|---|---|
| 14 | **Legacy workgroup bootstrap** | Seven seed workgroups have `lead_user_id = NULL`, 0 members each; valid seed data, no arbitrary assignment | Global Admin selects a lead via invitation → `transferLeadership`; never assign arbitrary leaders/members |
| 15 | **Workgroup notifications / Sharaf user inbox** | Not implemented; no Sharaf-user inbox | Deferred by design; product decision |
| 16 | **`parlink_web`/representatives Sharaf integration** | 0 Sharaf references in `parlink_web`; out of product scope | Owner decides whether in scope |
| 17 | **Performance / rate-limit hardening (P3)** | Not implemented | Deferred by design |
| 18 | **Orphaned screens / demo data cleanup** | E.g. unreachable `SharafSchoolMissionScreen`; no cleanup per scope discipline | Documented; owner decides |

## Owner actions already covered / verified (no action needed here)

| # | Item | Status |
|---|---|---|
| 1–2, 4 | Sharaf stale-error defect + regression tests | Fixed in this release (cubit `loadWorkgroupDetail` clearing; tests T2a/T2b/T2c) |
| 3 | Flutter analysis info/deprecation cleanup | Left untouched — clear defects only; baseline ~339 notices package-wide |
| 7, 8 | APK rebuild + web build | APK rebuilt (exit 0); web build not runnable here (pub.dev unreachable, no pre-fetched `parlink_web` packages) |
| 9 | PHP backend lint + 20 backend tests | Not executable in this sandbox (no PHP/MySQL) — exact commands below |
| 10 | DB invariants 13/13 | Previously verified read-only; not re-runnable here |
| 11 | Real HTTP E2E 52/52 | Previously verified against real PHP router + isolated MySQL 8; not re-runnable |

## Exact commands for owner environment

**PHP backend (PHP 8.2.12 / XAMPP, MySQL `127.0.0.1:3306`):**
```
cd /c/Parlink/xampp/htdocs/parlink_backend
php -l api/*.php services/*.php models/*.php   # lint all tracked PHP (expect 0 errors)
# 20 backend tests: run per the project's PHP test runner (suite not portable to this sandbox)
```

**Database invariants (MySQL 8, isolated DB):**
```
mysql -u root -h 127.0.0.1 parlink -e "SHOW TABLES;"   # expect 138 tables
# run the 13 invariant queries (previously 13/13)
```

**Real HTTP E2E:**
```
# 52/52 against the real PHP router + isolated MySQL 8 (previously verified)
```

**Device / browser:**
```
# Install release APK on authorized device; startup smoke
# Open Admin panel and Flutter Web in a browser; acceptance
```

## Legacy workgroup bootstrap recommendation (row 14)

The seven legacy seed workgroups (`lead_user_id = NULL`, 0 members each) are valid seed data. Do **not** assign arbitrary leaders or members. Recommended flow: a Global Admin invites a lead user to each workgroup via the invitation flow, the lead accepts, then `transferLeadership(workgroupId, leadUserId)` transfers leadership. Membership grows only through invitations and applications.
