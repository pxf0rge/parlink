/* پارلینک ادمین — مدیریت کارگروه‌های پارلینک شرف (P1.6) */
(function (global) {
  'use strict';

  const SUPPORTED_NON_LEAD_ROLES = ['reviewer', 'member', 'observer'];
  const MEMBER_STATUSES = ['active', 'suspended', 'removed', 'left', 'all'];
  const APPLICATION_STATUSES = ['pending', 'approved', 'rejected', 'cancelled', 'all'];
  const INVITATION_STATUSES = ['pending', 'accepted', 'declined', 'expired', 'revoked', 'all'];

  const state = {
    view: 'list', // 'list' | 'detail'
    workgroups: [],
    loadingList: false,
    listError: null,
    authBoundaryWarning: null,
    filters: {
      q: '',
      status: 'all', // 'all' | 'active' | 'archived'
      page: 1,
      pageSize: 15,
    },
    lookupId: '',
    selectedId: null,
    detail: null,
    loadingDetail: false,
    detailError: null,
    detailTab: 'members', // 'members' | 'applications' | 'invitations' | 'leadership'
    members: [],
    membersMeta: { page: 1, limit: 20 },
    membersStatus: 'active',
    loadingMembers: false,
    membersError: null,
    applications: [],
    applicationsStatus: 'pending',
    loadingApplications: false,
    applicationsError: null,
    invitations: [],
    invitationsStatus: 'pending',
    loadingInvitations: false,
    invitationsError: null,
    activity: [],
    activityMeta: { page: 1, limit: 20, total: 0 },
    activityEventType: '',
    loadingActivity: false,
    activityError: null,
    stats: null,
    loadingStats: false,
    statsError: null,
    mutating: false,
  };

  function esc(v) {
    return global.AdminUI ? global.AdminUI.esc(v) : String(v ?? '');
  }

  function toFa(v) {
    return global.AdminUI ? global.AdminUI.toFa(v) : String(v ?? '');
  }

  function toast(msg) {
    if (global.AdminUI && global.AdminUI.toast) global.AdminUI.toast(msg);
  }

  function refreshIfVisible() {
    if (typeof global.rerender === 'function') global.rerender();
  }

  function roleLabel(role) {
    const map = {
      lead: 'سرگروه',
      reviewer: 'داور / ارزیاب',
      member: 'عضو',
      observer: 'ناظر',
    };
    return map[String(role || '')] || String(role || '—');
  }

  function workgroupStatusChip(status) {
    const st = String(status || '');
    if (st === 'active') return '<span class="chip chip-green">فعال</span>';
    if (st === 'archived') return '<span class="chip chip-neutral">بایگانی‌شده</span>';
    return `<span class="chip chip-neutral">${esc(st || '—')}</span>`;
  }

  function memberStatusChip(status) {
    const st = String(status || '');
    const map = {
      active: ['chip-green', 'فعال'],
      suspended: ['chip-red', 'تعلیق‌شده'],
      removed: ['chip-neutral', 'حذف‌شده'],
      left: ['chip-neutral', 'خارج‌شده'],
    };
    const [cls, label] = map[st] || ['chip-neutral', st || '—'];
    return `<span class="chip ${cls}">${esc(label)}</span>`;
  }

  function applicationStatusChip(status) {
    const st = String(status || '');
    const map = {
      pending: ['chip-amber', 'در انتظار بررسی'],
      approved: ['chip-green', 'تأییدشده'],
      rejected: ['chip-red', 'ردشده'],
      cancelled: ['chip-neutral', 'لغوشده'],
    };
    const [cls, label] = map[st] || ['chip-neutral', st || '—'];
    return `<span class="chip ${cls}">${esc(label)}</span>`;
  }

  function invitationStatusChip(status) {
    const st = String(status || '');
    const map = {
      pending: ['chip-amber', 'در انتظار پاسخ'],
      accepted: ['chip-green', 'پذیرفته‌شده'],
      declined: ['chip-red', 'ردشده'],
      expired: ['chip-neutral', 'منقضی‌شده'],
      revoked: ['chip-neutral', 'لغوشده توسط مدیر'],
    };
    const [cls, label] = map[st] || ['chip-neutral', st || '—'];
    return `<span class="chip ${cls}">${esc(label)}</span>`;
  }

  function buildUrl(path, params) {
    if (!params || typeof params !== 'object') return path;
    const qs = new URLSearchParams();
    Object.entries(params).forEach(([k, v]) => {
      if (v !== undefined && v !== null && String(v) !== '') qs.set(k, String(v));
    });
    const q = qs.toString();
    return q ? `${path}${path.includes('?') ? '&' : '?'}${q}` : path;
  }

  /**
   * Calls /api/sharaf/workgroups/* without calling AdminApi.logout() on 401.
   * Sharaf endpoints use SharafAuthMiddleware (sharaf_users lookup by main user_id),
   * whereas Admin Panel tokens authenticate against AdminMiddleware (users.role=admin).
   */
  async function sharafRequest(method, path, body, params) {
    const apiBase = (global.AdminApi && global.AdminApi.getApiBase ? global.AdminApi.getApiBase() : '').replace(/\/$/, '');
    const token = global.AdminApi && global.AdminApi.getToken ? global.AdminApi.getToken() : null;
    const url = apiBase + buildUrl(path, params);

    const headers = { Accept: 'application/json' };
    if (body !== undefined) headers['Content-Type'] = 'application/json';
    if (token) headers.Authorization = `Bearer ${token}`;

    let res;
    try {
      res = await fetch(url, {
        method,
        headers,
        body: body !== undefined ? JSON.stringify(body) : undefined,
      });
    } catch {
      const err = new Error('ارتباط با سرور برقرار نشد.');
      err.code = 'NETWORK_ERROR';
      err.status = 0;
      throw err;
    }

    let data = null;
    try {
      data = await res.json();
    } catch {
      data = null;
    }

    if (!res.ok || data?.success === false) {
      const err = new Error(data?.message || `HTTP ${res.status}`);
      err.code = data?.code || `HTTP_${res.status}`;
      err.status = res.status;
      err.isAuthBoundary = res.status === 401 || res.status === 403;
      throw err;
    }

    return data || {};
  }

  function mergeWorkgroupsFromSources(activeList, adminIssues) {
    const byId = new Map();

    (activeList || []).forEach((wg) => {
      if (!wg || wg.id == null) return;
      byId.set(Number(wg.id), {
        ...wg,
        id: Number(wg.id),
        issue_id: wg.issue_id != null ? Number(wg.issue_id) : null,
        lead_user_id: wg.lead_user_id != null ? Number(wg.lead_user_id) : null,
        active_members_count: Number(wg.active_members_count || 0),
        status: wg.status || 'active',
      });
    });

    (adminIssues || []).forEach((issue) => {
      const wgs = Array.isArray(issue?.workgroups) ? issue.workgroups : [];
      wgs.forEach((wg) => {
        if (!wg || wg.id == null) return;
        const id = Number(wg.id);
        const existing = byId.get(id) || {};
        byId.set(id, {
          ...existing,
          ...wg,
          id,
          issue_id: wg.issue_id != null ? Number(wg.issue_id) : (issue.id != null ? Number(issue.id) : existing.issue_id),
          issue_title: existing.issue_title || issue.title_fa || wg.issue_title || '',
          commission_name: existing.commission_name || issue.commission_name || wg.commission_name || '',
          lead_user_id: wg.lead_user_id != null ? Number(wg.lead_user_id) : existing.lead_user_id ?? null,
          active_members_count: existing.active_members_count ?? Number(wg.active_members_count || wg.members_count || 0),
          status: wg.status || existing.status || 'active',
        });
      });
    });

    return Array.from(byId.values()).sort((a, b) => a.id - b.id);
  }

  function filterAndPaginateWorkgroups(items, filters) {
    const q = String(filters?.q || '').trim().toLowerCase();
    const status = String(filters?.status || 'all');
    const pageSize = Math.max(1, Number(filters?.pageSize || 15));

    const filtered = (items || []).filter((wg) => {
      if (status !== 'all' && String(wg.status || '') !== status) return false;
      if (!q) return true;
      const hay = [
        wg.id,
        wg.name_fa,
        wg.issue_title,
        wg.commission_name,
        wg.lead_name,
        wg.target_role,
      ]
        .map((x) => String(x || '').toLowerCase())
        .join(' ');
      return hay.includes(q);
    });

    const total = filtered.length;
    const totalPages = Math.max(1, Math.ceil(total / pageSize));
    const page = Math.min(totalPages, Math.max(1, Number(filters?.page || 1)));
    const start = (page - 1) * pageSize;
    return {
      items: filtered.slice(start, start + pageSize),
      total,
      page,
      totalPages,
      pageSize,
    };
  }

  function getEligibleTransferTargets(members, currentLeadUserId) {
    return (members || []).filter(
      (m) => String(m.status || '') === 'active' && Number(m.user_id) !== Number(currentLeadUserId)
    );
  }

  function authBoundaryHtml(message) {
    return `
      <div class="card" style="border:1px solid #f59e0b;background:#fffbeb;padding:12px 14px;margin-bottom:14px;border-radius:10px;">
        <div style="font-weight:700;color:#92400e;margin-bottom:4px;">محدودیت احراز هویت شرف (Authorization Boundary)</div>
        <div style="font-size:13px;color:#78350f;line-height:1.7;">
          ${esc(message)}
          <br>
          مسیرهای <code>/api/sharaf/workgroups/*</code> از <code>SharafAuthMiddleware</code> استفاده می‌کنند و نیازمند حساب کاربری لینک‌شده در جدول <code>sharaf_users</code> با نقش مجاز (<code>admin</code>، <code>network_secretary</code> یا <code>coordinator</code>) هستند.
        </div>
      </div>
    `;
  }

  async function loadWorkgroups() {
    state.loadingList = true;
    state.listError = null;
    refreshIfVisible();

    try {
      const [wgRes, adminIssuesRes] = await Promise.allSettled([
        sharafRequest('GET', '/api/sharaf/workgroups'),
        global.AdminApi.get('/api/admin/sharaf/issues'),
      ]);

      const activeList = wgRes.status === 'fulfilled' ? (wgRes.value?.data || []) : [];
      const adminIssues = adminIssuesRes.status === 'fulfilled' ? (adminIssuesRes.value?.issues || []) : [];

      if (wgRes.status === 'rejected' && adminIssuesRes.status === 'rejected') {
        throw wgRes.reason;
      }

      state.workgroups = mergeWorkgroupsFromSources(activeList, adminIssues);
    } catch (e) {
      state.listError = e.message || 'خطا در دریافت فهرست کارگروه‌ها.';
    } finally {
      state.loadingList = false;
      refreshIfVisible();
    }
  }

  async function openDetail(workgroupId) {
    const id = Number(workgroupId || 0);
    if (!id) return;
    state.view = 'detail';
    state.selectedId = id;
    state.detail = null;
    state.detailError = null;
    state.authBoundaryWarning = null;
    state.loadingDetail = true;
    refreshIfVisible();

    try {
      const res = await sharafRequest('GET', `/api/sharaf/workgroups/${id}`);
      state.detail = res.data || null;
      state.loadingDetail = false;
      refreshIfVisible();
      await loadStats();
      await loadCurrentDetailTab();
    } catch (e) {
      state.loadingDetail = false;
      state.detailError = e.message || 'خطا در دریافت اطلاعات کارگروه.';
      if (e.isAuthBoundary) state.authBoundaryWarning = state.detailError;
      refreshIfVisible();
    }
  }

  async function loadCurrentDetailTab() {
    if (!state.selectedId) return;
    if (state.detailTab === 'members') return loadMembers();
    if (state.detailTab === 'applications') return loadApplications();
    if (state.detailTab === 'invitations') return loadInvitations();
    if (state.detailTab === 'leadership') {
      await loadMembersForLeadership();
      return loadActivity();
    }
  }

  function activityEventLabel(eventType) {
    const map = {
      workgroup_updated: 'ویرایش مشخصات کارگروه',
      workgroup_archived: 'بایگانی کارگروه',
      workgroup_reactivated: 'فعال‌سازی مجدد کارگروه',
      application_submitted: 'ثبت درخواست عضویت',
      application_approved: 'تأیید درخواست عضویت',
      application_rejected: 'رد درخواست عضویت',
      application_cancelled: 'لغو درخواست عضویت',
      invitation_created: 'ارسال دعوت‌نامه',
      invitation_accepted: 'پذیرش دعوت‌نامه',
      invitation_declined: 'رد دعوت‌نامه',
      invitation_expired: 'انقضای دعوت‌نامه',
      invitation_revoked: 'لغو دعوت‌نامه',
      member_role_changed: 'تغییر نقش عضو',
      member_suspended: 'تعلیق عضو',
      member_restored: 'رفع تعلیق عضو',
      member_removed: 'حذف عضو',
      member_left: 'خروج داوطلبانه عضو',
      leadership_transferred: 'انتقال سرگروهی',
    };
    return map[String(eventType || '')] || String(eventType || '—');
  }

  async function loadActivity() {
    if (!state.selectedId) return;
    state.loadingActivity = true;
    state.activityError = null;
    refreshIfVisible();
    try {
      const res = await sharafRequest(
        'GET',
        `/api/sharaf/workgroups/${state.selectedId}/activity`,
        undefined,
        {
          event_type: state.activityEventType,
          page: state.activityMeta.page,
          limit: state.activityMeta.limit,
        }
      );
      state.activity = res.data || [];
      if (res.meta) state.activityMeta = { ...state.activityMeta, ...res.meta };
      state.authBoundaryWarning = null;
    } catch (e) {
      state.activityError = e.message || 'خطا در دریافت تاریخچه فعالیت.';
      if (e.isAuthBoundary) state.authBoundaryWarning = state.activityError;
    } finally {
      state.loadingActivity = false;
      refreshIfVisible();
    }
  }

  async function loadStats() {
    if (!state.selectedId) return;
    state.loadingStats = true;
    state.statsError = null;
    state.stats = null;
    refreshIfVisible();
    try {
      const res = await sharafRequest(
        'GET',
        `/api/sharaf/workgroups/${state.selectedId}/stats`,
      );
      state.stats = res.data || null;
      state.authBoundaryWarning = null;
    } catch (e) {
      state.statsError = e.message || 'خطا در دریافت آمار کارگروه.';
      if (e.isAuthBoundary) state.authBoundaryWarning = state.statsError;
    } finally {
      state.loadingStats = false;
      refreshIfVisible();
    }
  }

  async function loadMembers() {
    if (!state.selectedId) return;
    state.loadingMembers = true;
    state.membersError = null;
    refreshIfVisible();
    try {
      const res = await sharafRequest(
        'GET',
        `/api/sharaf/workgroups/${state.selectedId}/members`,
        undefined,
        {
          status: state.membersStatus,
          page: state.membersMeta.page,
          limit: state.membersMeta.limit,
        }
      );
      state.members = res.data || [];
      if (res.meta) state.membersMeta = { ...state.membersMeta, ...res.meta };
      state.authBoundaryWarning = null;
    } catch (e) {
      state.membersError = e.message || 'خطا در دریافت فهرست اعضا.';
      if (e.isAuthBoundary) state.authBoundaryWarning = state.membersError;
    } finally {
      state.loadingMembers = false;
      refreshIfVisible();
    }
  }

  async function loadMembersForLeadership() {
    if (!state.selectedId) return;
    state.loadingMembers = true;
    state.membersError = null;
    refreshIfVisible();
    try {
      const res = await sharafRequest(
        'GET',
        `/api/sharaf/workgroups/${state.selectedId}/members`,
        undefined,
        { status: 'active', page: 1, limit: 100 }
      );
      state.members = res.data || [];
      state.authBoundaryWarning = null;
    } catch (e) {
      state.membersError = e.message || 'خطا در دریافت اعضای واجد شرایط.';
      if (e.isAuthBoundary) state.authBoundaryWarning = state.membersError;
    } finally {
      state.loadingMembers = false;
      refreshIfVisible();
    }
  }

  async function loadApplications() {
    if (!state.selectedId) return;
    state.loadingApplications = true;
    state.applicationsError = null;
    refreshIfVisible();
    try {
      const res = await sharafRequest(
        'GET',
        `/api/sharaf/workgroups/${state.selectedId}/applications`,
        undefined,
        { status: state.applicationsStatus }
      );
      state.applications = res.data || [];
      state.authBoundaryWarning = null;
    } catch (e) {
      state.applicationsError = e.message || 'خطا در دریافت درخواست‌های عضویت.';
      if (e.isAuthBoundary) state.authBoundaryWarning = state.applicationsError;
    } finally {
      state.loadingApplications = false;
      refreshIfVisible();
    }
  }

  async function loadInvitations() {
    if (!state.selectedId) return;
    state.loadingInvitations = true;
    state.invitationsError = null;
    refreshIfVisible();
    try {
      const res = await sharafRequest(
        'GET',
        `/api/sharaf/workgroups/${state.selectedId}/invitations`,
        undefined,
        { status: state.invitationsStatus }
      );
      state.invitations = res.data || [];
      state.authBoundaryWarning = null;
    } catch (e) {
      state.invitationsError = e.message || 'خطا در دریافت دعوت‌نامه‌ها.';
      if (e.isAuthBoundary) state.authBoundaryWarning = state.invitationsError;
    } finally {
      state.loadingInvitations = false;
      refreshIfVisible();
    }
  }

  async function runMutation(fn, successMsg, afterFn) {
    if (state.mutating) return;
    state.mutating = true;
    refreshIfVisible();
    try {
      await fn();
      if (successMsg) toast(successMsg);
      if (afterFn) await afterFn();
    } catch (e) {
      toast(e.message || 'عملیات ناموفق بود.');
      if (e.isAuthBoundary) state.authBoundaryWarning = e.message;
    } finally {
      state.mutating = false;
      refreshIfVisible();
    }
  }

  async function submitUpdateWorkgroup(formEl) {
    if (!state.selectedId || !formEl) return;
    const nameFa = String(formEl.querySelector('[name="name_fa"]')?.value || '').trim();
    const targetRole = String(formEl.querySelector('[name="target_role"]')?.value || '').trim();
    if (!nameFa) {
      toast('نام کارگروه الزامی است.');
      return;
    }
    await runMutation(
      async () => {
        const res = await sharafRequest('PUT', `/api/sharaf/workgroups/${state.selectedId}`, {
          name_fa: nameFa,
          target_role: targetRole || null,
        });
        state.detail = res.data || state.detail;
      },
      'مشخصات کارگروه به‌روزرسانی شد.',
      loadWorkgroups
    );
  }

  async function toggleArchive(archive) {
    if (!state.selectedId) return;
    const msg = archive
      ? 'آیا از بایگانی کردن این کارگروه مطمئن هستید؟'
      : 'آیا از فعال‌سازی مجدد این کارگروه مطمئن هستید؟';
    if (!global.AdminUI.confirmAction(msg)) return;
    const endpoint = archive ? 'archive' : 'reactivate';
    await runMutation(
      async () => {
        const res = await sharafRequest('POST', `/api/sharaf/workgroups/${state.selectedId}/${endpoint}`, {});
        state.detail = res.data || state.detail;
      },
      archive ? 'کارگروه بایگانی شد.' : 'کارگروه مجدداً فعال شد.',
      loadWorkgroups
    );
  }

  async function viewMemberDetail(userId) {
    if (!state.selectedId) return;
    try {
      const res = await sharafRequest('GET', `/api/sharaf/workgroups/${state.selectedId}/members/${userId}`);
      const m = res.data || {};
      global.AdminUI.openModal(`
        <div class="modal-head">
          <b>جزئیات عضو کارگروه</b>
          <button class="btn btn-ghost btn-sm" onclick="AdminUI.closeModal()">بستن</button>
        </div>
        <div class="modal-body" style="line-height:1.9;">
          <div><b>شناسه کاربر:</b> ${esc(m.user_id)}</div>
          <div><b>نام نمایشی:</b> ${esc(m.display_name || '—')}</div>
          <div><b>نقش در کارگروه:</b> ${esc(roleLabel(m.workgroup_role))}</div>
          <div><b>وضعیت عضویت:</b> ${memberStatusChip(m.status)}</div>
          <div><b>تاریخ عضویت:</b> ${esc(m.joined_at || '—')}</div>
          <div><b>سازمان:</b> ${esc(m.organization || '—')}</div>
          <div><b>عنوان شغلی:</b> ${esc(m.job_title || '—')}</div>
        </div>
      `);
    } catch (e) {
      toast(e.message || 'خطا در دریافت جزئیات عضو.');
    }
  }

  async function changeMemberRole(userId, currentRole) {
    if (!state.selectedId) return;
    const nextRole = window.prompt(
      'نقش جدید عضو در کارگروه را وارد کنید (reviewer, member, observer):',
      SUPPORTED_NON_LEAD_ROLES.includes(currentRole) ? currentRole : 'member'
    );
    if (nextRole === null) return;
    const cleaned = nextRole.trim();
    if (!SUPPORTED_NON_LEAD_ROLES.includes(cleaned)) {
      toast('فقط نقش‌های reviewer، member یا observer مجاز هستند. برای تغییر سرگروه از انتقال سرگروهی استفاده کنید.');
      return;
    }
    await runMutation(
      () => sharafRequest('PUT', `/api/sharaf/workgroups/${state.selectedId}/members/${userId}/role`, { role: cleaned }),
      'نقش عضو در کارگروه تغییر یافت.',
      loadMembers
    );
  }

  async function suspendMember(userId) {
    if (!state.selectedId) return;
    const reason = window.prompt('دلیل تعلیق عضو (اختیاری):', '');
    if (reason === null) return;
    if (!global.AdminUI.confirmAction('آیا از تعلیق این عضو مطمئن هستید؟')) return;
    await runMutation(
      () => sharafRequest('POST', `/api/sharaf/workgroups/${state.selectedId}/members/${userId}/suspend`, { reason: reason.trim() || null }),
      'عضو تعلیق شد.',
      loadMembers
    );
  }

  async function restoreMember(userId) {
    if (!state.selectedId) return;
    if (!global.AdminUI.confirmAction('آیا از رفع تعلیق و بازگردانی این عضو مطمئن هستید؟')) return;
    await runMutation(
      () => sharafRequest('POST', `/api/sharaf/workgroups/${state.selectedId}/members/${userId}/restore`, {}),
      'عضویت کاربر بازگردانی شد.',
      loadMembers
    );
  }

  async function removeMember(userId) {
    if (!state.selectedId) return;
    const reason = window.prompt('دلیل حذف عضو از کارگروه (اختیاری):', '');
    if (reason === null) return;
    if (!global.AdminUI.confirmAction('آیا از حذف این عضو از کارگروه مطمئن هستید؟ (سابقه عضویت حفظ می‌شود)')) return;
    await runMutation(
      () => sharafRequest('POST', `/api/sharaf/workgroups/${state.selectedId}/members/${userId}/remove`, { reason: reason.trim() || null }),
      'عضو از کارگروه حذف شد.',
      async () => {
        await loadMembers();
        await openDetail(state.selectedId);
      }
    );
  }

  async function viewApplicationDetail(appId) {
    try {
      const res = await sharafRequest('GET', `/api/sharaf/workgroups/applications/${appId}`);
      const a = res.data || {};
      global.AdminUI.openModal(`
        <div class="modal-head">
          <b>جزئیات درخواست عضویت #${esc(a.id)}</b>
          <button class="btn btn-ghost btn-sm" onclick="AdminUI.closeModal()">بستن</button>
        </div>
        <div class="modal-body" style="line-height:1.9;">
          <div><b>متقاضی:</b> ${esc(a.full_name || '—')} (شناسه: ${esc(a.user_id)})</div>
          <div><b>سازمان / عنوان شغلی:</b> ${esc(a.organization || '—')} / ${esc(a.job_title || '—')}</div>
          <div><b>وضعیت:</b> ${applicationStatusChip(a.status)}</div>
          <div><b>تاریخ ثبت:</b> ${esc(a.created_at || '—')}</div>
          <div><b>پیام متقاضی:</b><div style="margin-top:4px;padding:8px;background:#f8fafc;border-radius:6px;">${esc(a.message || 'بدون پیام')}</div></div>
          ${a.rejection_reason ? `<div><b>دلیل رد:</b> ${esc(a.rejection_reason)}</div>` : ''}
        </div>
      `);
    } catch (e) {
      toast(e.message || 'خطا در دریافت جزئیات درخواست.');
    }
  }

  async function approveApplication(appId) {
    if (!global.AdminUI.confirmAction('آیا با تأیید این درخواست و عضویت کاربر موافق هستید؟')) return;
    await runMutation(
      () => sharafRequest('POST', `/api/sharaf/workgroups/applications/${appId}/approve`, {}),
      'درخواست عضویت تأیید شد.',
      loadApplications
    );
  }

  async function rejectApplication(appId) {
    const reason = window.prompt('دلیل رد درخواست عضویت را وارد کنید (اختیاری):', '');
    if (reason === null) return;
    if (!global.AdminUI.confirmAction('آیا از رد این درخواست مطمئن هستید؟')) return;
    await runMutation(
      () => sharafRequest('POST', `/api/sharaf/workgroups/applications/${appId}/reject`, { rejection_reason: reason.trim() || null }),
      'درخواست عضویت رد شد.',
      loadApplications
    );
  }

  async function viewInvitationDetail(invId) {
    try {
      const res = await sharafRequest('GET', `/api/sharaf/workgroups/invitations/${invId}`);
      const inv = res.data || {};
      global.AdminUI.openModal(`
        <div class="modal-head">
          <b>جزئیات دعوت‌نامه #${esc(inv.id)}</b>
          <button class="btn btn-ghost btn-sm" onclick="AdminUI.closeModal()">بستن</button>
        </div>
        <div class="modal-body" style="line-height:1.9;">
          <div><b>گیرنده:</b> ${esc(inv.target_name || '—')} (شناسه: ${esc(inv.target_user_id)})</div>
          <div><b>دعوت‌کننده:</b> ${esc(inv.inviter_name || '—')} (شناسه: ${esc(inv.inviter_user_id)})</div>
          <div><b>نقش پیشنهادی:</b> ${esc(roleLabel(inv.target_role))}</div>
          <div><b>وضعیت:</b> ${invitationStatusChip(inv.status)}</div>
          <div><b>انقضا:</b> ${esc(inv.expires_at || '—')}</div>
          <div><b>تاریخ پاسخ:</b> ${esc(inv.responded_at || '—')}</div>
          <div><b>پیام دعوت:</b><div style="margin-top:4px;padding:8px;background:#f8fafc;border-radius:6px;">${esc(inv.message || 'بدون پیام')}</div></div>
        </div>
      `);
    } catch (e) {
      toast(e.message || 'خطا در دریافت جزئیات دعوت‌نامه.');
    }
  }

  async function createInvitation(formEl) {
    if (!state.selectedId || !formEl) return;
    const targetUserId = Number(formEl.querySelector('[name="target_user_id"]')?.value || 0);
    const targetRole = String(formEl.querySelector('[name="target_role"]')?.value || 'member');
    const message = String(formEl.querySelector('[name="message"]')?.value || '').trim();
    const expiresInDays = Number(formEl.querySelector('[name="expires_in_days"]')?.value || 7);

    if (!targetUserId || targetUserId <= 0) {
      toast('شناسه کاربر گیرنده معتبر نیست.');
      return;
    }
    if (!SUPPORTED_NON_LEAD_ROLES.includes(targetRole)) {
      toast('نقش هدف دعوت‌نامه نامعتبر است.');
      return;
    }

    await runMutation(
      () =>
        sharafRequest('POST', `/api/sharaf/workgroups/${state.selectedId}/invitations`, {
          target_user_id: targetUserId,
          target_role: targetRole,
          message: message || null,
          expires_in_days: expiresInDays,
        }),
      'دعوت‌نامه کارگروه ارسال شد.',
      () => {
        formEl.reset();
        return loadInvitations();
      }
    );
  }

  async function revokeInvitation(invId) {
    if (!global.AdminUI.confirmAction('آیا از لغو این دعوت‌نامه در انتظار پاسخ مطمئن هستید؟')) return;
    await runMutation(
      () => sharafRequest('POST', `/api/sharaf/workgroups/invitations/${invId}/revoke`, {}),
      'دعوت‌نامه لغو شد.',
      loadInvitations
    );
  }

  async function transferLeadership(targetUserId) {
    if (!state.selectedId || !targetUserId) return;
    if (!global.AdminUI.confirmAction('آیا از انتقال سرگروهی کارگروه به این عضو فعال مطمئن هستید؟ سرگروه قبلی به عضو عادی تبدیل می‌شود.')) {
      return;
    }
    await runMutation(
      async () => {
        const res = await sharafRequest('POST', `/api/sharaf/workgroups/${state.selectedId}/transfer-leadership`, {
          target_user_id: Number(targetUserId),
        });
        state.detail = res.data || state.detail;
      },
      'سرگروهی کارگروه با موفقیت منتقل شد.',
      async () => {
        await loadMembersForLeadership();
        await loadWorkgroups();
      }
    );
  }

  function renderListView() {
    const paged = filterAndPaginateWorkgroups(state.workgroups, state.filters);

    return `
      <div class="panel">
        <div class="panel-head">
          <b>فهرست کارگروه‌های پارلینک شرف</b>
          <span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminSharafWorkgroups.reload()" ${state.loadingList ? 'disabled' : ''}>بروزرسانی</button>
        </div>
        <div class="panel-body">
          <div style="display:flex;gap:8px;flex-wrap:wrap;margin-bottom:12px;align-items:center;">
            <input type="text" class="input" placeholder="جستجو در نام کارگروه، مسئله، کمیسیون، سرگروه..." value="${esc(state.filters.q)}"
              oninput="AdminSharafWorkgroups.setFilter('q', this.value)" style="min-width:240px;flex:1;">
            <select class="input" onchange="AdminSharafWorkgroups.setFilter('status', this.value)" style="width:160px;">
              <option value="all" ${state.filters.status === 'all' ? 'selected' : ''}>همه وضعیت‌ها</option>
              <option value="active" ${state.filters.status === 'active' ? 'selected' : ''}>فعال</option>
              <option value="archived" ${state.filters.status === 'archived' ? 'selected' : ''}>بایگانی‌شده</option>
            </select>
            <div style="display:flex;gap:6px;align-items:center;">
              <input type="number" class="input" placeholder="شناسه کارگروه..." value="${esc(state.lookupId)}"
                oninput="AdminSharafWorkgroups.setLookupId(this.value)" style="width:140px;">
              <button class="btn btn-sm btn-primary" onclick="AdminSharafWorkgroups.openByLookup()">مشاهده با شناسه</button>
            </div>
          </div>

          <div style="font-size:12px;color:#64748b;margin-bottom:10px;">
            نکته: سرویس <code>GET /api/sharaf/workgroups</code> فقط کارگروه‌های فعال را برمی‌گرداند. برای مشاهده کارگروه بایگانی‌شده می‌توانید شناسه آن را مستقیماً باز کنید.
          </div>

          ${state.loadingList ? global.AdminUI.loadingBlock('در حال دریافت کارگروه‌ها...') : ''}
          ${state.listError ? global.AdminUI.errorBlock(state.listError, 'AdminSharafWorkgroups.reload') : ''}
          ${!state.loadingList && !state.listError && paged.items.length === 0 ? global.AdminUI.emptyBlock('کارگروهی یافت نشد', 'فیلتر جستجو را تغییر دهید یا با شناسه کارگروه باز کنید.') : ''}

          ${!state.loadingList && !state.listError && paged.items.length > 0 ? `
            <div class="table-wrap">
              <table class="table">
                <thead>
                  <tr>
                    <th>#</th>
                    <th>نام کارگروه</th>
                    <th>مسئله / کمیسیون</th>
                    <th>سرگروه</th>
                    <th>نقش هدف</th>
                    <th>اعضای فعال</th>
                    <th>وضعیت</th>
                    <th>عملیات</th>
                  </tr>
                </thead>
                <tbody>
                  ${paged.items.map((wg) => `
                    <tr>
                      <td>${toFa(wg.id)}</td>
                      <td><b>${esc(wg.name_fa || '—')}</b></td>
                      <td>
                        <div>${esc(wg.issue_title || '—')}</div>
                        <small style="color:#64748b;">${esc(wg.commission_name || '')}</small>
                      </td>
                      <td>
                        <div>${esc(wg.lead_name || '—')}</div>
                        <small style="color:#64748b;">ID: ${wg.lead_user_id != null ? toFa(wg.lead_user_id) : '—'}</small>
                      </td>
                      <td>${esc(wg.target_role || 'همه')}</td>
                      <td>${toFa(wg.active_members_count ?? 0)}</td>
                      <td>${workgroupStatusChip(wg.status)}</td>
                      <td>
                        <button class="btn btn-sm btn-primary" onclick="AdminSharafWorkgroups.openDetail(${Number(wg.id)})">مدیریت</button>
                      </td>
                    </tr>
                  `).join('')}
                </tbody>
              </table>
            </div>
            <div style="display:flex;justify-content:space-between;align-items:center;margin-top:12px;font-size:13px;">
              <span>نمایش صفحه ${toFa(paged.page)} از ${toFa(paged.totalPages)} (مجموع ${toFa(paged.total)} مورد)</span>
              <div style="display:flex;gap:6px;">
                <button class="btn btn-sm" ${paged.page <= 1 ? 'disabled' : ''} onclick="AdminSharafWorkgroups.setPage(${paged.page - 1})">قبلی</button>
                <button class="btn btn-sm" ${paged.page >= paged.totalPages ? 'disabled' : ''} onclick="AdminSharafWorkgroups.setPage(${paged.page + 1})">بعدی</button>
              </div>
            </div>
          ` : ''}
        </div>
      </div>
    `;
  }

  function renderDetailTabs() {
    const tabs = [
      { id: 'members', label: 'اعضا و نقش‌ها' },
      { id: 'applications', label: 'درخواست‌های عضویت' },
      { id: 'invitations', label: 'دعوت‌نامه‌ها' },
      { id: 'leadership', label: 'سرگروهی و تاریخچه' },
    ];
    return `
      <div style="display:flex;gap:8px;flex-wrap:wrap;margin-bottom:14px;">
        ${tabs.map((t) => `
          <button class="btn btn-sm ${state.detailTab === t.id ? 'btn-primary' : ''}"
            onclick="AdminSharafWorkgroups.setDetailTab('${t.id}')">${esc(t.label)}</button>
        `).join('')}
      </div>
    `;
  }

  function renderMembersTab(wg) {
    return `
      <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin-bottom:12px;">
        <label style="font-size:13px;">فیلتر وضعیت:</label>
        <select class="input" style="width:160px;" onchange="AdminSharafWorkgroups.setMembersStatus(this.value)">
          ${MEMBER_STATUSES.map((st) => `<option value="${st}" ${state.membersStatus === st ? 'selected' : ''}>${st}</option>`).join('')}
        </select>
        <button class="btn btn-sm" onclick="AdminSharafWorkgroups.loadMembers()" ${state.loadingMembers ? 'disabled' : ''}>بروزرسانی</button>
      </div>

      ${state.loadingMembers ? global.AdminUI.loadingBlock('در حال دریافت اعضا...') : ''}
      ${state.membersError ? global.AdminUI.errorBlock(state.membersError, 'AdminSharafWorkgroups.loadMembers') : ''}
      ${!state.loadingMembers && !state.membersError && state.members.length === 0 ? global.AdminUI.emptyBlock('عضوی در این وضعیت یافت نشد', '') : ''}

      ${!state.loadingMembers && !state.membersError && state.members.length > 0 ? `
        <div class="table-wrap">
          <table class="table">
            <thead>
              <tr>
                <th>شناسه</th>
                <th>نام</th>
                <th>سازمان / سمت</th>
                <th>نقش کارگروه</th>
                <th>وضعیت</th>
                <th>تاریخ عضویت</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${state.members.map((m) => {
                const isOwner = Number(m.user_id) === Number(wg.lead_user_id);
                const isActive = String(m.status) === 'active';
                const isSuspended = String(m.status) === 'suspended';
                return `
                  <tr>
                    <td>${toFa(m.user_id)}</td>
                    <td><b>${esc(m.display_name || '—')}</b> ${isOwner ? '<span class="chip chip-blue">مالک / سرگروه</span>' : ''}</td>
                    <td>${esc(m.organization || '—')} · ${esc(m.job_title || '—')}</td>
                    <td>${esc(roleLabel(m.workgroup_role))}</td>
                    <td>${memberStatusChip(m.status)}</td>
                    <td>${esc(m.joined_at || '—')}</td>
                    <td style="display:flex;gap:4px;flex-wrap:wrap;">
                      <button class="btn btn-sm" onclick="AdminSharafWorkgroups.viewMemberDetail(${Number(m.user_id)})">جزئیات</button>
                      ${isActive && !isOwner ? `
                        <button class="btn btn-sm" onclick="AdminSharafWorkgroups.changeMemberRole(${Number(m.user_id)}, '${esc(m.workgroup_role)}')" ${state.mutating ? 'disabled' : ''}>تغییر نقش</button>
                        <button class="btn btn-sm" onclick="AdminSharafWorkgroups.suspendMember(${Number(m.user_id)})" ${state.mutating ? 'disabled' : ''}>تعلیق</button>
                        <button class="btn btn-sm btn-danger" onclick="AdminSharafWorkgroups.removeMember(${Number(m.user_id)})" ${state.mutating ? 'disabled' : ''}>حذف</button>
                      ` : ''}
                      ${isSuspended ? `
                        <button class="btn btn-sm btn-primary" onclick="AdminSharafWorkgroups.restoreMember(${Number(m.user_id)})" ${state.mutating ? 'disabled' : ''}>رفع تعلیق</button>
                        <button class="btn btn-sm btn-danger" onclick="AdminSharafWorkgroups.removeMember(${Number(m.user_id)})" ${state.mutating ? 'disabled' : ''}>حذف</button>
                      ` : ''}
                    </td>
                  </tr>
                `;
              }).join('')}
            </tbody>
          </table>
        </div>
        <div style="display:flex;justify-content:space-between;align-items:center;margin-top:10px;font-size:13px;">
          <span>صفحه ${toFa(state.membersMeta.page)}</span>
          <div style="display:flex;gap:6px;">
            <button class="btn btn-sm" ${state.membersMeta.page <= 1 ? 'disabled' : ''} onclick="AdminSharafWorkgroups.setMembersPage(${state.membersMeta.page - 1})">قبلی</button>
            <button class="btn btn-sm" ${state.members.length < state.membersMeta.limit ? 'disabled' : ''} onclick="AdminSharafWorkgroups.setMembersPage(${state.membersMeta.page + 1})">بعدی</button>
          </div>
        </div>
      ` : ''}
    `;
  }

  function renderApplicationsTab() {
    return `
      <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin-bottom:12px;">
        <label style="font-size:13px;">وضعیت درخواست:</label>
        <select class="input" style="width:160px;" onchange="AdminSharafWorkgroups.setApplicationsStatus(this.value)">
          ${APPLICATION_STATUSES.map((st) => `<option value="${st}" ${state.applicationsStatus === st ? 'selected' : ''}>${st}</option>`).join('')}
        </select>
        <button class="btn btn-sm" onclick="AdminSharafWorkgroups.loadApplications()" ${state.loadingApplications ? 'disabled' : ''}>بروزرسانی</button>
      </div>

      ${state.loadingApplications ? global.AdminUI.loadingBlock('در حال دریافت درخواست‌ها...') : ''}
      ${state.applicationsError ? global.AdminUI.errorBlock(state.applicationsError, 'AdminSharafWorkgroups.loadApplications') : ''}
      ${!state.loadingApplications && !state.applicationsError && state.applications.length === 0 ? global.AdminUI.emptyBlock('درخواستی یافت نشد', '') : ''}

      ${!state.loadingApplications && !state.applicationsError && state.applications.length > 0 ? `
        <div class="table-wrap">
          <table class="table">
            <thead>
              <tr>
                <th>#</th>
                <th>متقاضی</th>
                <th>سازمان / سمت</th>
                <th>پیام</th>
                <th>وضعیت</th>
                <th>تاریخ ثبت</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${state.applications.map((a) => `
                <tr>
                  <td>${toFa(a.id)}</td>
                  <td><b>${esc(a.full_name || '—')}</b><br><small>ID: ${toFa(a.user_id)}</small></td>
                  <td>${esc(a.organization || '—')} · ${esc(a.job_title || '—')}</td>
                  <td>${esc((a.message || '').slice(0, 80) || '—')}</td>
                  <td>${applicationStatusChip(a.status)}</td>
                  <td>${esc(a.created_at || '—')}</td>
                  <td style="display:flex;gap:4px;flex-wrap:wrap;">
                    <button class="btn btn-sm" onclick="AdminSharafWorkgroups.viewApplicationDetail(${Number(a.id)})">جزئیات</button>
                    ${String(a.status) === 'pending' ? `
                      <button class="btn btn-sm btn-primary" onclick="AdminSharafWorkgroups.approveApplication(${Number(a.id)})" ${state.mutating ? 'disabled' : ''}>تأیید</button>
                      <button class="btn btn-sm btn-danger" onclick="AdminSharafWorkgroups.rejectApplication(${Number(a.id)})" ${state.mutating ? 'disabled' : ''}>رد</button>
                    ` : ''}
                  </td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      ` : ''}
    `;
  }

  function renderInvitationsTab() {
    return `
      <form onsubmit="event.preventDefault(); AdminSharafWorkgroups.createInvitation(this);"
        style="display:flex;gap:8px;flex-wrap:wrap;align-items:flex-end;margin-bottom:14px;padding:12px;background:#f8fafc;border-radius:8px;">
        <div>
          <label style="display:block;font-size:12px;margin-bottom:4px;">شناسه کاربر شرف (Target ID)</label>
          <input type="number" name="target_user_id" class="input" required min="1" style="width:150px;">
        </div>
        <div>
          <label style="display:block;font-size:12px;margin-bottom:4px;">نقش پیشنهادی</label>
          <select name="target_role" class="input" style="width:140px;">
            ${SUPPORTED_NON_LEAD_ROLES.map((r) => `<option value="${r}">${esc(roleLabel(r))}</option>`).join('')}
          </select>
        </div>
        <div>
          <label style="display:block;font-size:12px;margin-bottom:4px;">اعتبار (روز)</label>
          <input type="number" name="expires_in_days" class="input" value="7" min="1" max="90" style="width:100px;">
        </div>
        <div style="flex:1;min-width:180px;">
          <label style="display:block;font-size:12px;margin-bottom:4px;">پیام دعوت (اختیاری)</label>
          <input type="text" name="message" class="input" style="width:100%;" maxlength="1000">
        </div>
        <button type="submit" class="btn btn-sm btn-primary" ${state.mutating ? 'disabled' : ''}>ارسال دعوت‌نامه</button>
      </form>

      <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin-bottom:12px;">
        <label style="font-size:13px;">وضعیت دعوت‌نامه:</label>
        <select class="input" style="width:160px;" onchange="AdminSharafWorkgroups.setInvitationsStatus(this.value)">
          ${INVITATION_STATUSES.map((st) => `<option value="${st}" ${state.invitationsStatus === st ? 'selected' : ''}>${st}</option>`).join('')}
        </select>
        <button class="btn btn-sm" onclick="AdminSharafWorkgroups.loadInvitations()" ${state.loadingInvitations ? 'disabled' : ''}>بروزرسانی</button>
      </div>

      ${state.loadingInvitations ? global.AdminUI.loadingBlock('در حال دریافت دعوت‌نامه‌ها...') : ''}
      ${state.invitationsError ? global.AdminUI.errorBlock(state.invitationsError, 'AdminSharafWorkgroups.loadInvitations') : ''}
      ${!state.loadingInvitations && !state.invitationsError && state.invitations.length === 0 ? global.AdminUI.emptyBlock('دعوت‌نامه‌ای یافت نشد', '') : ''}

      ${!state.loadingInvitations && !state.invitationsError && state.invitations.length > 0 ? `
        <div class="table-wrap">
          <table class="table">
            <thead>
              <tr>
                <th>#</th>
                <th>گیرنده</th>
                <th>دعوت‌کننده</th>
                <th>نقش</th>
                <th>وضعیت</th>
                <th>انقضا</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${state.invitations.map((inv) => `
                <tr>
                  <td>${toFa(inv.id)}</td>
                  <td><b>${esc(inv.target_name || '—')}</b><br><small>ID: ${toFa(inv.target_user_id)}</small></td>
                  <td>${esc(inv.inviter_name || '—')}</td>
                  <td>${esc(roleLabel(inv.target_role))}</td>
                  <td>${invitationStatusChip(inv.status)}</td>
                  <td>${esc(inv.expires_at || '—')}</td>
                  <td style="display:flex;gap:4px;flex-wrap:wrap;">
                    <button class="btn btn-sm" onclick="AdminSharafWorkgroups.viewInvitationDetail(${Number(inv.id)})">جزئیات</button>
                    ${String(inv.status) === 'pending' ? `
                      <button class="btn btn-sm btn-danger" onclick="AdminSharafWorkgroups.revokeInvitation(${Number(inv.id)})" ${state.mutating ? 'disabled' : ''}>لغو دعوت‌نامه</button>
                    ` : ''}
                  </td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      ` : ''}
    `;
  }

  function renderLeadershipTab(wg) {
    const eligible = getEligibleTransferTargets(state.members, wg.lead_user_id);

    return `
      <div style="margin-bottom:16px;">
        <h4 style="margin:0 0 8px 0;">سرگروه فعلی کارگروه</h4>
        <div style="padding:12px;background:#f8fafc;border-radius:8px;line-height:1.8;">
          <b>نام:</b> ${esc(wg.lead_name || '—')} · <b>شناسه کاربر:</b> ${wg.lead_user_id != null ? toFa(wg.lead_user_id) : '—'}
        </div>
      </div>

      <div style="margin-bottom:18px;">
        <h4 style="margin:0 0 8px 0;">انتقال سرگروهی به عضو فعال</h4>
        ${state.loadingMembers ? global.AdminUI.loadingBlock('در حال بارگذاری اعضای واجد شرایط...') : ''}
        ${!state.loadingMembers && eligible.length === 0 ? global.AdminUI.emptyBlock('عضو فعال واجد شرایطی یافت نشد', 'برای انتقال سرگروهی باید حداقل یک عضو فعال غیرسرگروه در کارگروه حضور داشته باشد.') : ''}
        ${!state.loadingMembers && eligible.length > 0 ? `
          <div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center;">
            <select id="wg-transfer-target" class="input" style="min-width:240px;">
              ${eligible.map((m) => `<option value="${Number(m.user_id)}">${esc(m.display_name || '—')} (${esc(roleLabel(m.workgroup_role))} · ID: ${toFa(m.user_id)})</option>`).join('')}
            </select>
            <button class="btn btn-sm btn-primary" ${state.mutating ? 'disabled' : ''}
              onclick="AdminSharafWorkgroups.transferLeadership(document.getElementById('wg-transfer-target').value)">انتقال سرگروهی</button>
          </div>
        ` : ''}
      </div>

      <div style="padding:12px;border:1px solid #e2e8f0;border-radius:8px;background:#f8fafc;">
        <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin-bottom:10px;">
          <h4 style="margin:0;">تاریخچه فعالیت کارگروه (Activity Log)</h4>
          <span class="spacer"></span>
          <select class="input" style="width:200px;" onchange="AdminSharafWorkgroups.setActivityEventType(this.value)">
            <option value="" ${state.activityEventType === '' ? 'selected' : ''}>همه رویدادها</option>
            ${[
              'workgroup_updated', 'workgroup_archived', 'workgroup_reactivated',
              'application_submitted', 'application_approved', 'application_rejected', 'application_cancelled',
              'invitation_created', 'invitation_accepted', 'invitation_declined', 'invitation_expired', 'invitation_revoked',
              'member_role_changed', 'member_suspended', 'member_restored', 'member_removed', 'member_left',
              'leadership_transferred',
            ].map((et) => `<option value="${et}" ${state.activityEventType === et ? 'selected' : ''}>${esc(activityEventLabel(et))}</option>`).join('')}
          </select>
          <button class="btn btn-sm" onclick="AdminSharafWorkgroups.loadActivity()" ${state.loadingActivity ? 'disabled' : ''}>بروزرسانی</button>
        </div>

        ${state.loadingActivity ? global.AdminUI.loadingBlock('در حال دریافت تاریخچه فعالیت...') : ''}
        ${state.activityError ? global.AdminUI.errorBlock(state.activityError, 'AdminSharafWorkgroups.loadActivity') : ''}
        ${!state.loadingActivity && !state.activityError && state.activity.length === 0 ? global.AdminUI.emptyBlock('رویدادی ثبت نشده است', '') : ''}
        ${!state.loadingActivity && !state.activityError && state.activity.length > 0 ? `
          <div class="table-wrap">
            <table class="table">
              <thead>
                <tr>
                  <th>#</th>
                  <th>رویداد</th>
                  <th>انجام‌دهنده</th>
                  <th>کاربر هدف</th>
                  <th>زمان</th>
                </tr>
              </thead>
              <tbody>
                ${state.activity.map((ev) => `
                  <tr>
                    <td>${toFa(ev.id)}</td>
                    <td><b>${esc(activityEventLabel(ev.event_type))}</b><br><small style="color:#64748b;">${esc(ev.event_type)}</small></td>
                    <td>${esc(ev.actor_name || (ev.actor_user_id ? `کاربر #${ev.actor_user_id}` : 'سیستم'))}</td>
                    <td>${esc(ev.target_name || (ev.target_user_id ? `کاربر #${ev.target_user_id}` : '—'))}</td>
                    <td>${esc(ev.created_at || '—')}</td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
          </div>
          <div style="display:flex;justify-content:space-between;align-items:center;margin-top:10px;font-size:13px;">
            <span>صفحه ${toFa(state.activityMeta.page)} (مجموع ${toFa(state.activityMeta.total)})</span>
            <div style="display:flex;gap:6px;">
              <button class="btn btn-sm" ${state.activityMeta.page <= 1 ? 'disabled' : ''} onclick="AdminSharafWorkgroups.setActivityPage(${state.activityMeta.page - 1})">قبلی</button>
              <button class="btn btn-sm" ${state.activity.length < state.activityMeta.limit ? 'disabled' : ''} onclick="AdminSharafWorkgroups.setActivityPage(${state.activityMeta.page + 1})">بعدی</button>
            </div>
          </div>
        ` : ''}
      </div>
    `;
  }

  function renderStatsPanel(wg) {
    const s = state;
    const stats = s.stats;
    const loading = s.loadingStats && stats == null;

    return `
      <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:10px;margin:14px 0 0 0;padding:12px;background:#f8fafc;border-radius:8px;">
        <div>
          <div style="font-size:12px;color:#64748b;">آمار کارگروه</div>
          ${loading
            ? '<div style="color:#0A6856;">در حال بارگذاری...</div>'
            : stats == null
            ? `<div style="color:#64748b;">آمار در دسترس نیست.</div><button class="btn btn-sm" style="margin-top:6px;" onclick="AdminSharafWorkgroups.loadStats()">بارگذاری مجدد</button>`
            : `
              <div style="font-size:15px;font-weight:700;color:#0A6856;">${toFa(stats.memberCount ?? 0)}</div>
              <div style="font-size:12px;color:#64748b;">اعضای کل</div>
            `}
        </div>
        <div>
          <div style="font-size:12px;color:#64748b;">اعضای فعال</div>
          ${loading ? '' : stats == null ? '' : `<div style="font-size:15px;font-weight:700;color:#0A6856;">${toFa(stats.activeCount ?? 0)}</div>`}
        </div>
        <div>
          <div style="font-size:12px;color:#64748b;">درخواست‌های در انتظار</div>
          ${loading ? '' : stats == null ? '' : `<div style="font-size:15px;font-weight:700;color:#0A6856;">${toFa(stats.pendingApplications ?? 0)}</div>`}
        </div>
        <div>
          <div style="font-size:12px;color:#64748b;">دعوت‌نامه‌های در انتظار</div>
          ${loading ? '' : stats == null ? '' : `<div style="font-size:15px;font-weight:700;color:#0A6856;">${toFa(stats.pendingInvitations ?? 0)}</div>`}
        </div>
      </div>
    `;
  }

  function renderDetailView() {
    const wg = state.detail;
    return `
      <div class="panel">
        <div class="panel-head">
          <button class="btn btn-sm" onclick="AdminSharafWorkgroups.backToList()">بازگشت به فهرست</button>
          <b style="margin-right:8px;">${wg ? esc(wg.name_fa) : `کارگروه #${toFa(state.selectedId)}`}</b>
          <span class="spacer"></span>
          ${wg ? workgroupStatusChip(wg.status) : ''}
        </div>
        <div class="panel-body">
          ${state.authBoundaryWarning ? authBoundaryHtml(state.authBoundaryWarning) : ''}
          ${state.loadingDetail ? global.AdminUI.loadingBlock('در حال دریافت اطلاعات کارگروه...') : ''}
          ${state.detailError ? global.AdminUI.errorBlock(state.detailError, 'AdminSharafWorkgroups.reloadDetail') : ''}

          ${!state.loadingDetail && wg ? `
            <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(180px,1fr));gap:10px;margin-bottom:14px;padding:12px;background:#f8fafc;border-radius:8px;">
              <div><small style="color:#64748b;">مسئله مرتبط</small><div><b>${esc(wg.issue_title || '—')}</b></div></div>
              <div><small style="color:#64748b;">کمیسیون</small><div><b>${esc(wg.commission_name || '—')}</b></div></div>
              <div><small style="color:#64748b;">سرگروه</small><div><b>${esc(wg.lead_name || '—')}</b> (ID: ${wg.lead_user_id != null ? toFa(wg.lead_user_id) : '—'})</div></div>
              <div><small style="color:#64748b;">اعضای فعال</small><div><b>${toFa(wg.active_members_count ?? 0)}</b></div></div>
            </div>

            ${renderStatsPanel(wg)}

            <form onsubmit="event.preventDefault(); AdminSharafWorkgroups.submitUpdateWorkgroup(this);"
              style="display:flex;gap:8px;flex-wrap:wrap;align-items:flex-end;margin-bottom:16px;padding-bottom:14px;border-bottom:1px solid #e2e8f0;">
              <div style="flex:1;min-width:220px;">
                <label style="display:block;font-size:12px;margin-bottom:4px;">نام کارگروه</label>
                <input type="text" name="name_fa" class="input" value="${esc(wg.name_fa || '')}" required maxlength="200" style="width:100%;">
              </div>
              <div style="width:180px;">
                <label style="display:block;font-size:12px;margin-bottom:4px;">نقش هدف</label>
                <input type="text" name="target_role" class="input" value="${esc(wg.target_role || '')}" maxlength="32" style="width:100%;">
              </div>
              <button type="submit" class="btn btn-sm btn-primary" ${state.mutating ? 'disabled' : ''}>ذخیره تغییرات</button>
              ${String(wg.status) === 'active'
                ? `<button type="button" class="btn btn-sm btn-danger" ${state.mutating ? 'disabled' : ''} onclick="AdminSharafWorkgroups.toggleArchive(true)">بایگانی کارگروه</button>`
                : `<button type="button" class="btn btn-sm btn-primary" ${state.mutating ? 'disabled' : ''} onclick="AdminSharafWorkgroups.toggleArchive(false)">فعال‌سازی مجدد</button>`}
            </form>

            ${renderDetailTabs()}
            ${state.detailTab === 'members' ? renderMembersTab(wg) : ''}
            ${state.detailTab === 'applications' ? renderApplicationsTab() : ''}
            ${state.detailTab === 'invitations' ? renderInvitationsTab() : ''}
            ${state.detailTab === 'leadership' ? renderLeadershipTab(wg) : ''}
          ` : ''}
        </div>
      </div>
    `;
  }

  function render() {
    return state.view === 'detail' ? renderDetailView() : renderListView();
  }

  function onShown() {
    if (state.view === 'list' && state.workgroups.length === 0 && !state.loadingList) {
      loadWorkgroups();
    }
  }

  const api = {
    render,
    onShown,
    reload: loadWorkgroups,
    reloadDetail: () => openDetail(state.selectedId),
    backToList: () => {
      state.view = 'list';
      state.selectedId = null;
      state.detail = null;
      refreshIfVisible();
    },
    openDetail,
    openByLookup: () => {
      const id = Number(state.lookupId || 0);
      if (!id || id <= 0) {
        toast('شناسه کارگروه معتبر وارد کنید.');
        return;
      }
      openDetail(id);
    },
    setLookupId: (val) => {
      state.lookupId = val;
    },
    setFilter: (key, val) => {
      state.filters[key] = val;
      state.filters.page = 1;
      refreshIfVisible();
    },
    setPage: (p) => {
      state.filters.page = Math.max(1, Number(p || 1));
      refreshIfVisible();
    },
    setDetailTab: (tab) => {
      state.detailTab = tab;
      refreshIfVisible();
      loadCurrentDetailTab();
    },
    setMembersStatus: (st) => {
      state.membersStatus = st;
      state.membersMeta.page = 1;
      loadMembers();
    },
    setMembersPage: (p) => {
      state.membersMeta.page = Math.max(1, Number(p || 1));
      loadMembers();
    },
    setApplicationsStatus: (st) => {
      state.applicationsStatus = st;
      loadApplications();
    },
    setInvitationsStatus: (st) => {
      state.invitationsStatus = st;
      loadInvitations();
    },
    loadMembers,
    loadApplications,
    loadInvitations,
    loadActivity,
    loadStats,
    setActivityEventType: (et) => {
      state.activityEventType = et;
      state.activityMeta.page = 1;
      loadActivity();
    },
    setActivityPage: (p) => {
      state.activityMeta.page = Math.max(1, Number(p || 1));
      loadActivity();
    },
    submitUpdateWorkgroup,
    toggleArchive,
    viewMemberDetail,
    changeMemberRole,
    suspendMember,
    restoreMember,
    removeMember,
    viewApplicationDetail,
    approveApplication,
    rejectApplication,
    viewInvitationDetail,
    createInvitation,
    revokeInvitation,
    transferLeadership,
    // Exported pure helpers for automated testing
    _helpers: {
      SUPPORTED_NON_LEAD_ROLES,
      mergeWorkgroupsFromSources,
      filterAndPaginateWorkgroups,
      getEligibleTransferTargets,
      sharafRequest,
      state,
    },
  };

  global.AdminSharafWorkgroups = api;
  if (typeof module !== 'undefined' && module.exports) {
    module.exports = api;
  }
})(typeof window !== 'undefined' ? window : globalThis);
