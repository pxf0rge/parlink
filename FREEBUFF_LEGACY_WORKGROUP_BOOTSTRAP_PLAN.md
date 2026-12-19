# FREEBUFF — Legacy Workgroup Bootstrap Plan

| Field | Value |
|---|---|
| Date | 2026-12-19 (Asia/Tehran, +0330) |
| Scope | Read-only assessment of the 7 pre-existing production workgroups |
| Production DB | `parlink` (138 tables), MySQL 8.0.46 |
| Changes made to production | **None** (no membership, leadership, or status change) |

---

## 1. Read-Only Assessment

All seven workgroups were read from production `sharaf_workgroups` and related workgroup tables. No production data was modified.

Common facts:

- All seven rows have `status = 'active'`.
- All seven have `lead_user_id = NULL` and `lead_name` filled with seed text. The text is a display name only; it is not linked to any authenticated `sharaf_users` account.
- `sharaf_workgroup_members`: **0** rows for all seven.
- `sharaf_workgroup_applications`: **0** rows for all seven.
- `sharaf_workgroup_invitations`: **0** rows for all seven.
- `sharaf_workgroup_activity_log`: **0** rows for all seven.
- These are valid seed rows protected by the `fk_sharaf_wg_lead` foreign key and the single-active-lead unique key. They are not corrupt or orphaned.

| ID | Workgroup (Persian name) | Issue | Target role | Status | Leader reference | Members | Historical activity | Assessment |
|---|---|---|---|---|---|---|---|---|
| 1 | کارگروه بازچرخانی پساب و آب صنعتی | `water` (حکمرانی آب) | `innovation` | active | `lead_name` seed text only; `lead_user_id = NULL` | 0 | Created 2026-11-18; no members, applications, invitations, or activity | Never activated; effectively dormant seed record |
| 2 | کارگروه فرونشست دشت‌های بحرانی | `water` | `expert` | active | same | 0 | Created 2026-11-18; no activity | Never activated; effectively dormant |
| 3 | کارگروه اصلاح الگوی کشت و حقابه‌های تالابی | `water` | `academia` | active | same | 0 | Created 2026-11-18; no activity | Never activated; effectively dormant |
| 4 | کارگروه توسعه نیروگاه‌های تجدیدپذیر | `energy` (ناترازی انرژی و سوخت) | `innovation` | active | same | 0 | Created 2026-11-18; no activity | Never activated; effectively dormant |
| 5 | کارگروه بهینه‌سازی مصرف صنایع | `energy` | `expert` | active | same | 0 | Created 2026-11-18; no activity | Never activated; effectively dormant |
| 6 | کارگروه مناسب‌سازی معابر و فضای شهری | `access` (دسترسی بهتر به فضاهای عمومی) | `ngo` | active | same | 0 | Created 2026-11-25; no activity | Never activated; effectively dormant |
| 7 | کارگروه سندباکس و پایلوت فناوری‌های شهری | `innovation` (موانع اجرای راهکارهای نوآورانه) | `innovation` | active | same | 0 | Created 2026-11-25; no activity | Never activated; effectively dormant |

Personal data note: this report contains only public workgroup metadata. It does not reproduce the free-text seed `lead_name` values, phone numbers, or user identifiers.

## 2. Is There Enough Information to Identify a Legitimate Lead?

**No.**

- The only leader reference is free text from the seed data. It is not tied to a `sharaf_users` row (`lead_user_id` is `NULL`).
- There are no applications, invitations, members, or activity records that indicate an accepted or intended leader.
- Assigning any `sharaf_users` row without owner approval would be an invented business decision. This plan does not do that.
- Production has 32 `sharaf_users` records, including 1 `network_secretary` and 6 `workgroup_lead` users. Their existence alone does not prove which person, if any, owns these seven workgroups. Do not auto-assign them.

## 3. Recommendation for Each Workgroup

All seven rows receive the same recommendation:

**Ask a Global Admin to select an authorized lead. Leave the workgroup unchanged until the owner makes and approves that decision.**

| ID | Recommendation | Owner decision needed |
|---|---|---|
| 1 | Ask Global Admin to select an authorized lead; leave unchanged for now | Which existing `sharaf_users` account should lead this workgroup, or should it be archived? |
| 2 | Same | Same |
| 3 | Same | Same |
| 4 | Same | Same |
| 5 | Same | Same |
| 6 | Same | Same |
| 7 | Same | Same |

Why "ask Global Admin to select a lead" instead of the other options:

- **Assign an existing authorized lead automatically:** not supported, because there is no reliable existing lead reference.
- **Archive or deactivate:** possible in the product lifecycle (`archive`/`reactivate` exist), but these workgroups are currently listed publicly and may be intended for launch. Archiving is a product-policy decision for the owner, not an engineering cleanup. If the owner confirms they are not needed, a Global Admin can archive them through the normal workflow.
- **Leave unchanged pending owner decision:** this is the current safe state and remains in effect until an explicit owner decision.

## 4. Safe Owner-Approved Bootstrap Workflow

The deployed workflows already support lead bootstrap; no database edit or new code is needed. Perform this only after the owner names the workgroup and the chosen `sharaf_users` user.

### Prerequisite

The acting administrator must be a real `sharaf_users` account with a global admin role:

- `admin`, `network_secretary`, or `coordinator`

This matters because an Admin Panel account without a Sharaf profile is a "virtual admin" (`id = 0`) and cannot create invitations (returns `422` by design, no synthetic user is created). Use an existing authorized Sharaf user with one of these roles. Production currently has at least one `network_secretary` Sharaf user.

### Option A — Invitation workflow (preferred)

1. Global Admin opens **Admin Panel → پارلینک شرف → مدیریت کارگروه‌ها**, opens the workgroup by ID, and selects the **دعوت‌نامه‌ها** tab.
2. Creates an invitation for the chosen `sharaf_users.id` with target role `member`, `reviewer`, or `observer`. `lead` is intentionally not an allowed invitation role.
   - API: `POST /api/sharaf/workgroups/{workgroup_id}/invitations`
3. The chosen user accepts the invitation in the Sharaf app (or API `POST /api/sharaf/workgroups/invitations/{invitation_id}/accept`). This creates one active membership and logs `invitation_accepted`.
4. Global Admin opens the **سرگروهی و تاریخچه** tab, selects that active member, and transfers leadership.
   - API: `POST /api/sharaf/workgroups/{workgroup_id}/transfer-leadership` with `{"target_user_id": <user_id>}`
   - This runs in one transaction: promotes the target membership to `lead`, sets `sharaf_workgroups.lead_user_id` and `lead_name`, and logs `leadership_transferred`.

### Option B — Application workflow

1. The chosen user submits an application from the Sharaf app for the workgroup.
   - API: `POST /api/sharaf/workgroups/{workgroup_id}/apply`
2. A global admin approves the pending application.
   - API: `POST /api/sharaf/workgroups/applications/{application_id}/approve`
   - The service allows global admin roles (`admin`, `network_secretary`, `coordinator`), so approval works even while `lead_user_id` is `NULL`.
3. Global Admin transfers leadership to that now-active member using `transfer-leadership` as in Option A step 4.

### Safety rules

- Do this for one workgroup at a time and verify the activity log and membership after each step.
- Do not assign more than one active lead; the DB unique key `uk_sharaf_wg_single_active_lead` enforces this.
- Do not create synthetic Sharaf users for administrators.
- The owner's explicit decision is required before any production write.

## 5. Current Status

- Plan created.
- Production memberships, leadership, and workgroup status were **not changed**.
- Production counts after this assessment: 7 workgroups, 32 Sharaf users, 0 members, 0 applications, 0 invitations, 0 activity rows.
