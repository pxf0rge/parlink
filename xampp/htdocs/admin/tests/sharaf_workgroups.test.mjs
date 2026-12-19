import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const adminRoot = path.resolve('c:/Parlink/xampp/htdocs/admin');

function setupGlobals(mockFetch) {
  let logoutCalled = false;
  globalThis.AdminUI = {
    esc: (s) => String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;'),
    toFa: (n) => String(n ?? ''),
    toast: () => {},
    confirmAction: () => true,
    openModal: () => {},
    loadingBlock: (l) => `<div class="loading">${l}</div>`,
    errorBlock: (m) => `<div class="error">${m}</div>`,
    emptyBlock: (t, s) => `<div class="empty">${t} ${s}</div>`,
  };
  globalThis.AdminApi = {
    getApiBase: () => 'http://localhost/parlink_backend',
    getToken: () => 'test-admin-jwt',
    logout: () => { logoutCalled = true; },
    get: async () => ({ issues: [] }),
  };
  globalThis.rerender = () => {};
  if (mockFetch) globalThis.fetch = mockFetch;
  return { wasLogoutCalled: () => logoutCalled };
}

setupGlobals();
const mod = require(path.join(adminRoot, 'js/modules/sharaf-workgroups.js'));

test('SUPPORTED_NON_LEAD_ROLES excludes lead and global roles', () => {
  assert.deepEqual(mod._helpers.SUPPORTED_NON_LEAD_ROLES, ['reviewer', 'member', 'observer']);
  assert.equal(mod._helpers.SUPPORTED_NON_LEAD_ROLES.includes('lead'), false);
});

test('mergeWorkgroupsFromSources merges active workgroups and admin issue nested workgroups including archived', () => {
  const active = [
    { id: 1, issue_id: 10, name_fa: 'کارگروه اول', status: 'active', lead_user_id: 5, active_members_count: 3 },
  ];
  const issues = [
    {
      id: 10,
      title_fa: 'مسئله آب',
      commission_name: 'کمیسیون کشاورزی',
      workgroups: [
        { id: 1, name_fa: 'کارگروه اول', status: 'active', lead_name: 'علی' },
        { id: 2, name_fa: 'کارگروه بایگانی', status: 'archived', lead_user_id: 6, lead_name: 'سارا' },
      ],
    },
  ];
  const merged = mod._helpers.mergeWorkgroupsFromSources(active, issues);
  assert.equal(merged.length, 2);
  assert.equal(merged[0].issue_title, 'مسئله آب');
  assert.equal(merged[0].active_members_count, 3);
  assert.equal(merged[1].status, 'archived');
  assert.equal(merged[1].commission_name, 'کمیسیون کشاورزی');
});

test('filterAndPaginateWorkgroups filters by query and status and paginates', () => {
  const items = [
    { id: 1, name_fa: 'انرژی پاک', issue_title: 'برق', status: 'active' },
    { id: 2, name_fa: 'آب منطقه‌ای', issue_title: 'خشکسالی', status: 'archived' },
    { id: 3, name_fa: 'انرژی هسته‌ای', issue_title: 'نیروگاه', status: 'active' },
  ];
  const res = mod._helpers.filterAndPaginateWorkgroups(items, { q: 'انرژی', status: 'active', page: 1, pageSize: 1 });
  assert.equal(res.total, 2);
  assert.equal(res.totalPages, 2);
  assert.equal(res.items.length, 1);
  assert.equal(res.items[0].id, 1);
});

test('getEligibleTransferTargets excludes current leader and non-active members', () => {
  const members = [
    { user_id: 5, status: 'active', workgroup_role: 'lead' },
    { user_id: 6, status: 'active', workgroup_role: 'member' },
    { user_id: 7, status: 'suspended', workgroup_role: 'reviewer' },
    { user_id: 8, status: 'removed', workgroup_role: 'member' },
  ];
  const targets = mod._helpers.getEligibleTransferTargets(members, 5);
  assert.deepEqual(targets.map((m) => m.user_id), [6]);
});

test('sharafRequest does not call AdminApi.logout() on 401/403 and marks isAuthBoundary', async () => {
  const tracker = setupGlobals(async (url, opts) => {
    assert.equal(url, 'http://localhost/parlink_backend/api/sharaf/workgroups/12/members?status=active');
    assert.equal(opts.headers.Authorization, 'Bearer test-admin-jwt');
    return {
      ok: false,
      status: 401,
      json: async () => ({ success: false, code: 'UNAUTHORIZED', message: 'کاربر شرف یافت نشد.' }),
    };
  });

  await assert.rejects(
    () => mod._helpers.sharafRequest('GET', '/api/sharaf/workgroups/12/members', undefined, { status: 'active' }),
    (err) => err.status === 401 && err.isAuthBoundary === true
  );
  assert.equal(tracker.wasLogoutCalled(), false);
});

test('sharafRequest propagates 409 and 422 backend errors', async () => {
  setupGlobals(async () => ({
    ok: false,
    status: 409,
    json: async () => ({ success: false, code: 'CONFLICT', message: 'دعوت‌نامه تکراری است.' }),
  }));

  await assert.rejects(
    () => mod._helpers.sharafRequest('POST', '/api/sharaf/workgroups/1/invitations', { target_user_id: 9 }),
    (err) => err.status === 409 && err.code === 'CONFLICT'
  );
});

test('detail view loads and renders workgroup stats from /stats endpoint', async () => {
  setupGlobals(async (url) => {
    if (url.includes('/workgroups/7/stats')) {
      return {
        ok: true,
        status: 200,
        json: async () => ({
          success: true,
          data: { memberCount: 5, activeCount: 3, pendingApplications: 1, pendingInvitations: 2 },
        }),
      };
    }
    if (url.includes('/workgroups/7') && !url.includes('/stats')) {
      return {
        ok: true,
        status: 200,
        json: async () => ({
          success: true,
          data: {
            id: 7,
            name_fa: 'کارگروه تست',
            status: 'active',
            lead_user_id: 1,
            lead_name: 'نوید',
            active_members_count: 3,
            issue_title: 'تست',
            commission_name: 'کمیسیون',
          },
        }),
      };
    }
    return { ok: true, status: 200, json: async () => ({ success: true, data: [] }) };
  });

  await mod.openDetail(7);
  const html = mod.render();
  assert.match(html, /آمار کارگروه/);
  assert.match(html, /اعضای کل/);
  assert.match(html, /5/);
  assert.match(html, /اعضای فعال/);
  assert.match(html, /3/);
  assert.match(html, /درخواست‌های در انتظار/);
  assert.match(html, /1/);
  assert.match(html, /دعوت‌نامه‌های در انتظار/);
  assert.match(html, /2/);
});

test('detail rendering respects owner protection, pending-only application actions, and activity log notice', () => {
  setupGlobals();
  const s = mod._helpers.state;
  s.view = 'detail';
  s.selectedId = 1;
  s.detail = { id: 1, name_fa: 'کارگروه آزمایشی', status: 'active', lead_user_id: 10, lead_name: 'مدیر', active_members_count: 2 };
  s.authBoundaryWarning = 'حساب شرف یافت نشد';

  s.detailTab = 'members';
  s.members = [
    { user_id: 10, display_name: 'مدیر', workgroup_role: 'lead', status: 'active' },
    { user_id: 11, display_name: 'عضو عادی', workgroup_role: 'member', status: 'active' },
  ];
  const membersHtml = mod.render();
  assert.match(membersHtml, /Authorization Boundary/);
  assert.doesNotMatch(membersHtml, /changeMemberRole\(10,/);
  assert.match(membersHtml, /changeMemberRole\(11,/);

  s.detailTab = 'applications';
  s.applications = [
    { id: 101, user_id: 20, full_name: 'متقاضی ۱', status: 'pending' },
    { id: 102, user_id: 21, full_name: 'متقاضی ۲', status: 'approved' },
  ];
  const appsHtml = mod.render();
  assert.match(appsHtml, /approveApplication\(101\)/);
  assert.doesNotMatch(appsHtml, /approveApplication\(102\)/);

  s.detailTab = 'leadership';
  s.activity = [
    { id: 1, event_type: 'leadership_transferred', actor_name: 'مدیر سیستم', target_name: 'عضو عادی', created_at: '2026-12-16 12:00:00' },
  ];
  const leadershipHtml = mod.render();
  assert.match(leadershipHtml, /تاریخچه فعالیت کارگروه/);
  assert.match(leadershipHtml, /انتقال سرگروهی/);
  assert.match(leadershipHtml, /expires_in_days|leadership_transferred/);
});

test('admin index.html and app.js wire sharaf-workgroups properly', () => {
  const html = fs.readFileSync(path.join(adminRoot, 'index.html'), 'utf8');
  const appJs = fs.readFileSync(path.join(adminRoot, 'js/app.js'), 'utf8');
  assert.match(html, /js\/modules\/sharaf-workgroups\.js/);
  assert.match(appJs, /id:\s*'sharaf-workgroups'/);
  assert.match(appJs, /'sharaf-workgroups':\s*\(\)\s*=>\s*AdminSharafWorkgroups\.render\(\)/);
  assert.match(appJs, /'sharaf-workgroups':\s*\(\)\s*=>\s*AdminSharafWorkgroups\.onShown\(\)/);
});
