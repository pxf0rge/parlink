/* ماژول مدیریت فعالیت‌های دانشجویی پارلینک شرف در پنل ادمین */
(function (global) {
  'use strict';

  const state = {
    tab: 'tasks', // 'tasks' | 'submissions'
    overview: null,
    tasks: [],
    loadingTasks: false,
    errorTasks: null,
    taskFilters: {
      q: '',
      issue_id: '',
      is_active: '',
    },
    subData: null,
    loadingSubs: false,
    errorSubs: null,
    subFilters: {
      q: '',
      task_id: '',
      issue_id: '',
      status: '',
      page: 1,
    },
  };

  function statusBadge(status) {
    switch (String(status || '')) {
      case 'draft':
        return '<span class="chip chip-neutral">پیش‌نویس · ارسال‌نشده</span>';
      case 'submitted':
        return '<span class="chip chip-amber">ارسال‌شده (منتظر بررسی)</span>';
      case 'reviewing':
        return '<span class="chip chip-blue">در حال بررسی کارگروه</span>';
      case 'revise_requested':
        return '<span class="chip chip-red">نیازمند اصلاح</span>';
      case 'approved':
        return '<span class="chip chip-green">تأیید نهایی کارگروه</span>';
      case 'packet_ready':
        return '<span class="chip chip-teal">تلفیق در بسته مجلس</span>';
      case 'archived':
        return '<span class="chip chip-neutral">بایگانی‌شده</span>';
      default:
        return `<span class="chip chip-neutral">${AdminUI.esc(status || '—')}</span>`;
    }
  }

  function visibilityLabel(vis, status) {
    if (status === 'draft') return 'ذخیره پیش‌نویس (ارسال‌نشده)';
    if (vis === 'public_summary') return 'انتشار خلاصه پس از تأیید';
    if (vis === 'parliament_only') return 'ارسال به مجلس';
    return 'فقط مسئول بررسی و گروه مربوط';
  }

  function formKindLabel(kind) {
    const map = {
      assignment: 'فعالیت دانشجویی (assignment)',
      research: 'معرفی پژوهش (research)',
      field: 'گزارش میدانی (field)',
      pilot: 'پیشنهاد اجرای آزمایشی (pilot)',
      lesson: 'تجربه اجرایی (lesson)',
    };
    return map[kind] || kind || 'assignment';
  }

  function resolveAttachmentUrl(rawUrl) {
    const u = String(rawUrl || '').trim();
    if (!u) return '';
    if (u.startsWith('http://') || u.startsWith('https://')) return u;
    try {
      const origin = new URL(AdminApi.getApiBase(), window.location.origin).origin;
      return origin + (u.startsWith('/') ? u : '/' + u);
    } catch {
      return u;
    }
  }

  function isImageAttachment(url, name) {
    const target = String(name || url || '').split('?').shift().toLowerCase();
    return /\.(png|jpe?g|webp|gif)$/.test(target);
  }

  function formatSize(bytes) {
    const b = Number(bytes || 0);
    if (!b || b <= 0) return '';
    if (b < 1024) return AdminUI.toFa(b) + ' بایت';
    if (b < 1024 * 1024) return AdminUI.toFa(Math.round(b / 1024)) + ' کیلوبایت';
    return AdminUI.toFa((b / (1024 * 1024)).toFixed(1)) + ' مگابایت';
  }

  function refreshIfVisible() {
    if (global.rerender) global.rerender();
  }

  async function loadTasks() {
    state.loadingTasks = true;
    state.errorTasks = null;
    refreshIfVisible();
    try {
      const qs = new URLSearchParams();
      if (state.taskFilters.q) qs.set('q', state.taskFilters.q);
      if (state.taskFilters.issue_id) qs.set('issue_id', state.taskFilters.issue_id);
      if (state.taskFilters.is_active !== '') qs.set('is_active', state.taskFilters.is_active);
      const res = await AdminApi.get('/api/admin/sharaf/student-tasks' + (qs.toString() ? '?' + qs.toString() : ''));
      state.tasks = res.tasks || [];
      if (res.overview) state.overview = res.overview;
    } catch (e) {
      state.errorTasks = e.message || 'خطا در دریافت لیست فعالیت‌های دانشجویی';
    } finally {
      state.loadingTasks = false;
      refreshIfVisible();
    }
  }

  async function loadSubmissions(page) {
    if (page) state.subFilters.page = page;
    state.loadingSubs = true;
    state.errorSubs = null;
    refreshIfVisible();
    try {
      const qs = new URLSearchParams({
        page: String(state.subFilters.page || 1),
        perPage: '20',
      });
      if (state.subFilters.q) qs.set('q', state.subFilters.q);
      if (state.subFilters.task_id) qs.set('task_id', state.subFilters.task_id);
      if (state.subFilters.issue_id) qs.set('issue_id', state.subFilters.issue_id);
      if (state.subFilters.status) qs.set('status', state.subFilters.status);
      const res = await AdminApi.get('/api/admin/sharaf/student-submissions?' + qs.toString());
      state.subData = res;
    } catch (e) {
      state.errorSubs = e.message || 'خطا در دریافت لیست ارسال‌های دانشجویی';
    } finally {
      state.loadingSubs = false;
      refreshIfVisible();
    }
  }

  function switchTab(tab) {
    state.tab = tab;
    if (tab === 'tasks' && state.tasks.length === 0 && !state.loadingTasks) {
      loadTasks();
    } else if (tab === 'submissions' && !state.subData && !state.loadingSubs) {
      loadSubmissions(1);
    } else {
      refreshIfVisible();
    }
  }

  function openTaskSubmissions(taskId) {
    state.tab = 'submissions';
    state.subFilters.task_id = String(taskId);
    state.subFilters.page = 1;
    loadSubmissions(1);
  }

  function renderStats() {
    const ov = state.overview || {};
    const pending = Number(ov.pendingReviewCount || 0);
    return `
      <div class="stats">
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark);">🎓</div>
          <div>
            <b>${AdminUI.toFa(ov.tasksActive ?? 0)} <span style="font-size:13px;color:var(--text-3);font-weight:600">/ ${AdminUI.toFa(ov.tasksTotal ?? 0)}</span></b>
            <span>فعالیت‌های فعال از کل کاتالوگ</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--info-bg);color:var(--info);">🙋</div>
          <div>
            <b>${AdminUI.toFa(ov.claimsTotal ?? 0)}</b>
            <span>شروع فعالیت توسط دانشجویان</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:${pending > 0 ? 'var(--amber-bg)' : 'var(--bg)'};color:${pending > 0 ? 'var(--amber)' : 'var(--text-2)'};">⏳</div>
          <div>
            <b>${AdminUI.toFa(pending)}</b>
            <span>پاسخ ارسال‌شده منتظر داوری</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--success-bg);color:var(--success);">✅</div>
          <div>
            <b>${AdminUI.toFa(ov.approvedCount ?? 0)}</b>
            <span>تأییدشده (${AdminUI.toFa(ov.reviseRequestedCount ?? 0)} اصلاح · ${AdminUI.toFa(ov.draftCount ?? 0)} پیش‌نویس)</span>
          </div>
        </div>
      </div>
    `;
  }

  function renderTasksTab() {
    const issues = state.overview?.issues || [];
    const issueOpts = issues.map((i) =>
      `<option value="${AdminUI.esc(i.id)}" ${state.taskFilters.issue_id === i.id ? 'selected' : ''}>${AdminUI.esc(i.title_fa || i.title)}</option>`
    ).join('');

    return `
      <div class="panel">
        <div class="panel-head">
          <b>فهرست فعالیت‌های دانشجویی (متصل به اپلیکیشن)</b>
          <span class="spacer"></span>
          <button type="button" class="btn btn-sm" onclick="AdminSharafStudentTasks.reloadTasks()">⟳ بازنشانی</button>
          <button type="button" class="btn btn-primary btn-sm" onclick="AdminSharafStudentTasks.openTaskModal()">+ افزودن فعالیت جدید</button>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            <div class="filter-field grow">
              <span class="filter-label">جستجو در فعالیت‌ها</span>
              <div class="search">
                <input id="sharafTaskSearch" value="${AdminUI.esc(state.taskFilters.q)}" placeholder="عنوان، خلاصه یا نام راهنما..."
                  onkeydown="if(event.key==='Enter')AdminSharafStudentTasks.applyTaskFilters()">
              </div>
            </div>
            ${AdminUI.filterField('مسئله راهبردی', `
              <select id="sharafTaskIssue" class="select" onchange="AdminSharafStudentTasks.applyTaskFilters()">
                <option value="">همه مسائل</option>
                ${issueOpts}
              </select>
            `)}
            ${AdminUI.filterField('وضعیت انتشار', `
              <select id="sharafTaskActive" class="select" onchange="AdminSharafStudentTasks.applyTaskFilters()">
                <option value="" ${state.taskFilters.is_active === '' ? 'selected' : ''}>همه</option>
                <option value="1" ${state.taskFilters.is_active === '1' ? 'selected' : ''}>فقط فعال‌ها</option>
                <option value="0" ${state.taskFilters.is_active === '0' ? 'selected' : ''}>فقط غیرفعال‌ها</option>
              </select>
            `)}
            <button type="button" class="btn btn-primary" onclick="AdminSharafStudentTasks.applyTaskFilters()">اعمال فیلتر</button>
          </div>

          ${state.loadingTasks && state.tasks.length === 0 ? AdminUI.loadingBlock() : ''}
          ${state.errorTasks ? AdminUI.errorBlock(state.errorTasks, 'AdminSharafStudentTasks.reloadTasks') : ''}
          ${!state.loadingTasks && !state.errorTasks && state.tasks.length === 0
            ? AdminUI.emptyBlock('فعالیت دانشجویی با این فیلتر یافت نشد', 'می‌توانید یک فعالیت جدید ایجاد کنید یا فیلترها را بازنشانی کنید.')
            : ''}

          ${state.tasks.length > 0 ? `
            <div style="overflow-x:auto">
              <table class="tbl">
                <thead>
                  <tr>
                    <th>ترتیب / شناسه</th>
                    <th>عنوان و برچسب</th>
                    <th>مسئله و کمیسیون</th>
                    <th>راهنمای فعالیت</th>
                    <th>محورها و امتیاز</th>
                    <th>آمار مشارکت</th>
                    <th>وضعیت</th>
                    <th>اقدامات</th>
                  </tr>
                </thead>
                <tbody>
                  ${state.tasks.map((t) => {
                    const approachesCount = Array.isArray(t.approaches) ? t.approaches.length : 0;
                    const pendingCnt = Number(t.pending_review_count || 0);
                    return `
                      <tr>
                        <td style="white-space:nowrap">
                          <b>#${AdminUI.toFa(t.id)}</b>
                          <div style="font-size:11px;color:var(--text-3)">ترتیب: ${AdminUI.toFa(t.sort_order)}</div>
                        </td>
                        <td style="min-width:220px;max-width:300px">
                          <div style="font-weight:800">${AdminUI.esc(t.title_fa)}</div>
                          <div style="font-size:11.5px;color:var(--primary-dark);margin:2px 0">${AdminUI.esc(t.badge_label_fa)}</div>
                          <div style="font-size:12px;color:var(--text-2);display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden">${AdminUI.esc(t.summary_fa)}</div>
                        </td>
                        <td>
                          <div><b>${AdminUI.esc(t.issue_title)}</b></div>
                          <div style="font-size:11px;color:var(--text-3)">${AdminUI.esc(t.commission_name || '—')}</div>
                        </td>
                        <td>${AdminUI.esc(t.mentor_name_fa)}</td>
                        <td style="white-space:nowrap">
                          <span class="chip chip-teal">${AdminUI.toFa(t.points_reward)} امتیاز</span>
                          <div style="font-size:11px;color:var(--text-3);margin-top:4px">${AdminUI.toFa(approachesCount)} محور · ${AdminUI.esc(formKindLabel(t.form_kind))}</div>
                        </td>
                        <td style="white-space:nowrap;font-size:12px">
                          <div>شروع: <b>${AdminUI.toFa(t.claims_count || 0)}</b> · ارسال: <b>${AdminUI.toFa(t.submitted_count || 0)}</b></div>
                          <div style="margin-top:3px">
                            ${pendingCnt > 0 ? `<span class="chip chip-amber">${AdminUI.toFa(pendingCnt)} منتظر بررسی</span>` : '<span style="color:var(--text-3)">بدون صف انتظار</span>'}
                          </div>
                        </td>
                        <td>
                          ${t.is_active ? '<span class="chip chip-green">فعال در اپلیکیشن</span>' : '<span class="chip chip-neutral">غیرفعال</span>'}
                        </td>
                        <td style="white-space:nowrap">
                          <div style="display:flex;gap:6px;flex-wrap:wrap">
                            <button type="button" class="btn btn-sm" onclick="AdminSharafStudentTasks.openTaskSubmissions(${t.id})">ارسال‌ها (${AdminUI.toFa((t.submitted_count || 0) + (t.draft_count || 0))})</button>
                            <button type="button" class="btn btn-sm btn-primary" onclick="AdminSharafStudentTasks.openTaskModal(${t.id})">ویرایش</button>
                            <button type="button" class="btn btn-sm" onclick="AdminSharafStudentTasks.toggleTask(${t.id}, ${t.is_active ? 1 : 0})">${t.is_active ? 'غیرفعال' : 'فعال‌سازی'}</button>
                            <button type="button" class="btn btn-sm btn-ghost-danger" onclick="AdminSharafStudentTasks.deleteTask(${t.id})">حذف</button>
                          </div>
                        </td>
                      </tr>
                    `;
                  }).join('')}
                </tbody>
              </table>
            </div>
          ` : ''}
        </div>
      </div>
    `;
  }

  function renderSubmissionsTab() {
    const items = state.subData?.items || [];
    const tasksList = state.subData?.tasks || state.tasks || [];
    const issues = state.subData?.issues || state.overview?.issues || [];
    const page = Number(state.subData?.page || 1);
    const totalPages = Number(state.subData?.totalPages || 1);
    const total = Number(state.subData?.total || 0);

    const taskOpts = tasksList.map((t) =>
      `<option value="${t.id}" ${String(state.subFilters.task_id) === String(t.id) ? 'selected' : ''}>#${AdminUI.toFa(t.id)} · ${AdminUI.esc(t.title_fa)}</option>`
    ).join('');
    const issueOpts = issues.map((i) =>
      `<option value="${AdminUI.esc(i.id)}" ${state.subFilters.issue_id === i.id ? 'selected' : ''}>${AdminUI.esc(i.title_fa || i.title)}</option>`
    ).join('');

    return `
      <div class="panel">
        <div class="panel-head">
          <b>ارسال‌ها، پیش‌نویس‌ها و داوری پاسخ‌های دانشجویان</b>
          <span class="spacer"></span>
          <span class="chip chip-neutral">مجموع: ${AdminUI.toFa(total)} مورد</span>
          <button type="button" class="btn btn-sm" onclick="AdminSharafStudentTasks.loadSubmissions()">⟳ بازنشانی</button>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            <div class="filter-field grow">
              <span class="filter-label">جستجو در پاسخ‌ها</span>
              <div class="search">
                <input id="sharafSubSearch" value="${AdminUI.esc(state.subFilters.q)}" placeholder="عنوان پاسخ، نام دانشجو یا تلفن..."
                  onkeydown="if(event.key==='Enter')AdminSharafStudentTasks.applySubFilters()">
              </div>
            </div>
            ${AdminUI.filterField('فعالیت مرتبط', `
              <select id="sharafSubTask" class="select" onchange="AdminSharafStudentTasks.applySubFilters()">
                <option value="">همه فعالیت‌ها</option>
                ${taskOpts}
              </select>
            `)}
            ${AdminUI.filterField('مسئله', `
              <select id="sharafSubIssue" class="select" onchange="AdminSharafStudentTasks.applySubFilters()">
                <option value="">همه مسائل</option>
                ${issueOpts}
              </select>
            `)}
            ${AdminUI.filterField('وضعیت داوری', `
              <select id="sharafSubStatus" class="select" onchange="AdminSharafStudentTasks.applySubFilters()">
                <option value="" ${state.subFilters.status === '' ? 'selected' : ''}>همه وضعیت‌ها</option>
                <option value="submitted" ${state.subFilters.status === 'submitted' ? 'selected' : ''}>ارسال‌شده (منتظر بررسی)</option>
                <option value="reviewing" ${state.subFilters.status === 'reviewing' ? 'selected' : ''}>در حال بررسی</option>
                <option value="revise_requested" ${state.subFilters.status === 'revise_requested' ? 'selected' : ''}>نیازمند اصلاح</option>
                <option value="approved" ${state.subFilters.status === 'approved' ? 'selected' : ''}>تأیید نهایی</option>
                <option value="packet_ready" ${state.subFilters.status === 'packet_ready' ? 'selected' : ''}>تلفیق در بسته مجلس</option>
                <option value="draft" ${state.subFilters.status === 'draft' ? 'selected' : ''}>پیش‌نویس (ارسال‌نشده)</option>
              </select>
            `)}
            <button type="button" class="btn btn-primary" onclick="AdminSharafStudentTasks.applySubFilters()">جستجو</button>
          </div>

          ${state.loadingSubs && !state.subData ? AdminUI.loadingBlock() : ''}
          ${state.errorSubs ? AdminUI.errorBlock(state.errorSubs, 'AdminSharafStudentTasks.loadSubmissions') : ''}
          ${!state.loadingSubs && !state.errorSubs && items.length === 0
            ? AdminUI.emptyBlock('هنوز پاسخی با این فیلتر ثبت نشده است')
            : ''}

          ${items.length > 0 ? `
            <div style="overflow-x:auto">
              <table class="tbl">
                <thead>
                  <tr>
                    <th>پاسخ و نگارش</th>
                    <th>دانشجو</th>
                    <th>فعالیت و مسئله</th>
                    <th>پیوست</th>
                    <th>وضعیت</th>
                    <th>آخرین بازخورد</th>
                    <th>اقدامات</th>
                  </tr>
                </thead>
                <tbody>
                  ${items.map((s) => {
                    const attHref = resolveAttachmentUrl(s.attachment_url);
                    return `
                      <tr>
                        <td style="min-width:200px;max-width:270px">
                          <div style="font-weight:800">${AdminUI.esc(s.title)}</div>
                          <div style="font-size:11.5px;color:var(--text-3)">نگارش ${AdminUI.toFa(s.version)} · ${AdminUI.esc(visibilityLabel(s.visibility, s.status))}</div>
                        </td>
                        <td style="white-space:nowrap">
                          <div><b>${AdminUI.esc(s.student_name)}</b></div>
                          <div style="font-size:11.5px;color:var(--text-3)" dir="ltr">${AdminUI.esc(s.student_phone || '—')}</div>
                        </td>
                        <td style="max-width:210px">
                          <div style="font-weight:600">${AdminUI.esc(s.task_title)}</div>
                          <div style="font-size:11px;color:var(--text-3)">${AdminUI.esc(s.issue_title)}</div>
                        </td>
                        <td style="white-space:nowrap">
                          ${attHref
                            ? `<a class="chip chip-teal" style="text-decoration:none" href="${AdminUI.esc(attHref)}" target="_blank" rel="noopener">📎 ${AdminUI.esc(s.attachment_name || 'مشاهده پیوست')}</a>`
                            : '<span style="color:var(--text-3)">—</span>'}
                        </td>
                        <td>${statusBadge(s.status)}</td>
                        <td style="max-width:190px;font-size:12px;color:var(--text-2)">
                          ${s.last_feedback
                            ? `<div style="overflow:hidden;text-overflow:ellipsis;white-space:nowrap">${AdminUI.esc(s.last_feedback.feedback_text)}</div>`
                            : '<span style="color:var(--text-3)">بدون بازخورد</span>'}
                        </td>
                        <td style="white-space:nowrap">
                          <div style="display:flex;gap:6px">
                            <button type="button" class="btn btn-sm btn-primary" onclick="AdminSharafStudentTasks.openSubmissionModal('${AdminUI.esc(s.id)}')">مشاهده و داوری</button>
                            <button type="button" class="btn btn-sm btn-ghost-danger" onclick="AdminSharafStudentTasks.deleteSubmission('${AdminUI.esc(s.id)}')">حذف</button>
                          </div>
                        </td>
                      </tr>
                    `;
                  }).join('')}
                </tbody>
              </table>
            </div>

            ${totalPages > 1 ? `
              <div style="display:flex;align-items:center;justify-content:center;gap:10px;margin-top:16px">
                <button type="button" class="btn btn-sm" ${page <= 1 ? 'disabled' : ''} onclick="AdminSharafStudentTasks.loadSubmissions(${page - 1})">قبلی</button>
                <span style="font-size:12.5px;color:var(--text-2)">صفحه ${AdminUI.toFa(page)} از ${AdminUI.toFa(totalPages)}</span>
                <button type="button" class="btn btn-sm" ${page >= totalPages ? 'disabled' : ''} onclick="AdminSharafStudentTasks.loadSubmissions(${page + 1})">بعدی</button>
              </div>
            ` : ''}
          ` : ''}
        </div>
      </div>
    `;
  }

  function render() {
    const pendingCnt = Number(state.overview?.pendingReviewCount || 0);
    return `
      ${renderStats()}
      <div class="sharaf-tabs">
        <button type="button" class="sharaf-tab ${state.tab === 'tasks' ? 'active' : ''}" onclick="AdminSharafStudentTasks.switchTab('tasks')">
          🎓 مدیریت فعالیت‌های دانشجویی (${AdminUI.toFa(state.tasks.length)})
        </button>
        <button type="button" class="sharaf-tab ${state.tab === 'submissions' ? 'active' : ''}" onclick="AdminSharafStudentTasks.switchTab('submissions')">
          📥 ارسال‌ها و داوری دانشجویان
          ${pendingCnt > 0 ? `<span class="chip chip-amber" style="padding:2px 8px">${AdminUI.toFa(pendingCnt)} منتظر</span>` : ''}
        </button>
      </div>
      ${state.tab === 'tasks' ? renderTasksTab() : renderSubmissionsTab()}
    `;
  }

  function applyTaskFilters() {
    state.taskFilters.q = AdminUI.$('#sharafTaskSearch')?.value.trim() || '';
    state.taskFilters.issue_id = AdminUI.$('#sharafTaskIssue')?.value || '';
    state.taskFilters.is_active = AdminUI.$('#sharafTaskActive')?.value ?? '';
    loadTasks();
  }

  function applySubFilters() {
    state.subFilters.q = AdminUI.$('#sharafSubSearch')?.value.trim() || '';
    state.subFilters.task_id = AdminUI.$('#sharafSubTask')?.value || '';
    state.subFilters.issue_id = AdminUI.$('#sharafSubIssue')?.value || '';
    state.subFilters.status = AdminUI.$('#sharafSubStatus')?.value || '';
    loadSubmissions(1);
  }

  function approachRowHtml(idx, item) {
    return `
      <div class="approach-card" data-approach-row>
        <div class="approach-head">
          <span>رویکرد / محور #${AdminUI.toFa(idx + 1)}</span>
          <button type="button" class="btn btn-sm btn-ghost-danger" onclick="AdminSharafStudentTasks.removeApproachRow(this)">حذف محور</button>
        </div>
        <div class="field" style="margin-bottom:8px">
          <label>عنوان رویکرد / محور</label>
          <input type="text" data-ap-title value="${AdminUI.esc(item?.title || '')}" placeholder="مثلاً: رویکرد اول: پایش مصرف و تجهیزات کاهنده">
        </div>
        <div class="field" style="margin-bottom:0">
          <label>توضیح کوتاه رویکرد</label>
          <textarea data-ap-body rows="2" style="min-height:60px" placeholder="شرح و نکات کلیدی این محور...">${AdminUI.esc(item?.body || '')}</textarea>
        </div>
      </div>
    `;
  }

  function refreshApproachHeaders() {
    const container = document.getElementById('approachesContainer');
    if (!container) return;
    const cards = container.querySelectorAll('[data-approach-row]');
    cards.forEach((card, i) => {
      const lbl = card.querySelector('.approach-head span');
      if (lbl) lbl.textContent = 'رویکرد / محور #' + AdminUI.toFa(i + 1);
    });
  }

  function addApproachRow() {
    const container = document.getElementById('approachesContainer');
    if (!container) return;
    const count = container.querySelectorAll('[data-approach-row]').length;
    container.insertAdjacentHTML('beforeend', approachRowHtml(count, { title: '', body: '' }));
  }

  function removeApproachRow(btn) {
    const container = document.getElementById('approachesContainer');
    if (!container) return;
    const cards = container.querySelectorAll('[data-approach-row]');
    if (cards.length <= 1) {
      AdminUI.toast('حداقل یک رویکرد برای فعالیت لازم است');
      return;
    }
    btn.closest('[data-approach-row]')?.remove();
    refreshApproachHeaders();
  }

  async function openTaskModal(taskId) {
    let editing = null;
    if (taskId) {
      editing = state.tasks.find((x) => Number(x.id) === Number(taskId));
      if (!editing) {
        try {
          const res = await AdminApi.get('/api/admin/sharaf/student-tasks/' + taskId);
          editing = res.task;
        } catch (e) {
          AdminUI.toast(e.message || 'خطا در دریافت اطلاعات فعالیت');
          return;
        }
      }
    }

    const issues = state.overview?.issues || [];
    if (issues.length === 0) {
      AdminUI.toast('لیست مسائل راهبردی بارگذاری نشده است؛ لطفاً صفحه را بازنشانی کنید');
      return;
    }

    const approaches = (editing && Array.isArray(editing.approaches) && editing.approaches.length > 0)
      ? editing.approaches
      : [
          { title: 'رویکرد / محور اول', body: '' },
          { title: 'رویکرد / محور دوم', body: '' },
        ];

    const issueOptions = issues.map((i) =>
      `<option value="${AdminUI.esc(i.id)}" ${(editing?.issue_id || issues[0].id) === i.id ? 'selected' : ''}>${AdminUI.esc(i.title_fa || i.title)}</option>`
    ).join('');

    const kinds = [
      { v: 'assignment', l: 'فعالیت دانشجویی (assignment)' },
      { v: 'research', l: 'معرفی پژوهش (research)' },
      { v: 'field', l: 'گزارش میدانی (field)' },
      { v: 'pilot', l: 'پیشنهاد آزمایشی (pilot)' },
      { v: 'lesson', l: 'تجربه اجرایی (lesson)' },
    ];
    const kindOptions = kinds.map((k) =>
      `<option value="${k.v}" ${(editing?.form_kind || 'assignment') === k.v ? 'selected' : ''}>${AdminUI.esc(k.l)}</option>`
    ).join('');

    AdminUI.openModal(`
      <div class="modal-head">
        <b>${editing ? 'ویرایش فعالیت دانشجویی #' + AdminUI.toFa(editing.id) : 'تعریف فعالیت دانشجویی جدید'}</b>
        <button type="button" class="x" onclick="closeModal()">×</button>
      </div>
      <form id="studentTaskForm" class="modal-body" novalidate>
        <div class="form-grid">
          <div class="field">
            <label for="st_issue_id">مسئله راهبردی مرتبط <em>*</em></label>
            <select id="st_issue_id">${issueOptions}</select>
          </div>
          <div class="field">
            <label for="st_form_kind">فرم پاسخ دانشجو</label>
            <select id="st_form_kind">${kindOptions}</select>
          </div>
          <div class="field span-2">
            <label for="st_title_fa">عنوان فعالیت <em>*</em></label>
            <input id="st_title_fa" value="${AdminUI.esc(editing?.title_fa || '')}" placeholder="مثلاً: ارزیابی الگوی مصرف آب در مدارس">
          </div>
          <div class="field">
            <label for="st_badge_label_fa">برچسب بالای کارت</label>
            <input id="st_badge_label_fa" value="${AdminUI.esc(editing?.badge_label_fa || 'فعالیت مقدماتی · با بازخورد راهنما')}">
          </div>
          <div class="field">
            <label for="st_mentor_name_fa">نام راهنما و کارگروه <em>*</em></label>
            <input id="st_mentor_name_fa" value="${AdminUI.esc(editing?.mentor_name_fa || '')}" placeholder="مثلاً: دکتر زهرا اعتمادی · دبیر کارگروه آب">
          </div>
          <div class="field span-2">
            <label for="st_summary_fa">شرح و مأموریت فعالیت <em>*</em></label>
            <textarea id="st_summary_fa" rows="3" placeholder="توضیح دقیق کاری که دانشجو باید انجام دهد...">${AdminUI.esc(editing?.summary_fa || '')}</textarea>
          </div>
          <div class="field span-2">
            <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:8px">
              <label style="margin:0">رویکردها / محورهای مقایسه‌ای (نمایش در کارت فعالیت) <em>*</em></label>
              <button type="button" class="btn btn-sm" onclick="AdminSharafStudentTasks.addApproachRow()">+ افزودن رویکرد</button>
            </div>
            <div id="approachesContainer">
              ${approaches.map((a, idx) => approachRowHtml(idx, a)).join('')}
            </div>
          </div>
          <div class="field span-2">
            <label for="st_expected_output_fa">خروجی مورد انتظار <em>*</em></label>
            <textarea id="st_expected_output_fa" rows="2" placeholder="مثلاً: جمع‌بندی یافته‌ها و طرح یک پرسش کارشناسی">${AdminUI.esc(editing?.expected_output_fa || '')}</textarea>
          </div>
          <div class="field">
            <label for="st_points_reward">امتیاز اثرگذاری</label>
            <input id="st_points_reward" type="number" min="0" max="500" value="${AdminUI.esc(editing?.points_reward ?? 15)}">
          </div>
          <div class="field">
            <label for="st_sort_order">ترتیب نمایش (Sort Order)</label>
            <input id="st_sort_order" type="number" value="${AdminUI.esc(editing?.sort_order ?? (state.tasks.length + 1))}">
          </div>
          <div class="field span-2">
            <label class="check-label">
              <input id="st_is_active" type="checkbox" ${editing ? (editing.is_active ? 'checked' : '') : 'checked'}>
              فعال و قابل مشاهده در بخش فعالیت دانشجویی اپلیکیشن
            </label>
          </div>
        </div>
      </form>
      <div class="modal-foot">
        <button type="submit" form="studentTaskForm" id="stSaveBtn" class="btn btn-primary">${editing ? 'ذخیره تغییرات' : 'ایجاد فعالیت'}</button>
        <button type="button" class="btn" onclick="closeModal()">انصراف</button>
      </div>
    `);
    AdminUI.$('#modal')?.classList.add('wide');

    document.getElementById('studentTaskForm')?.addEventListener('submit', async (e) => {
      e.preventDefault();
      const approachCards = document.querySelectorAll('#approachesContainer [data-approach-row]');
      const collectedApproaches = [];
      approachCards.forEach((card) => {
        const title = card.querySelector('[data-ap-title]')?.value.trim() || '';
        const body = card.querySelector('[data-ap-body]')?.value.trim() || '';
        if (title || body) collectedApproaches.push({ title, body });
      });

      const payload = {
        issue_id: document.getElementById('st_issue_id')?.value || '',
        form_kind: document.getElementById('st_form_kind')?.value || 'assignment',
        title_fa: document.getElementById('st_title_fa')?.value.trim() || '',
        badge_label_fa: document.getElementById('st_badge_label_fa')?.value.trim() || '',
        mentor_name_fa: document.getElementById('st_mentor_name_fa')?.value.trim() || '',
        summary_fa: document.getElementById('st_summary_fa')?.value.trim() || '',
        expected_output_fa: document.getElementById('st_expected_output_fa')?.value.trim() || '',
        approaches: collectedApproaches,
        points_reward: parseInt(document.getElementById('st_points_reward')?.value || '10', 10) || 0,
        sort_order: parseInt(document.getElementById('st_sort_order')?.value || '0', 10) || 0,
        is_active: !!document.getElementById('st_is_active')?.checked,
      };

      if (!payload.title_fa || !payload.summary_fa || !payload.expected_output_fa || !payload.mentor_name_fa) {
        AdminUI.toast('عنوان، شرح، خروجی مورد انتظار و نام راهنما الزامی هستند');
        return;
      }
      if (collectedApproaches.length === 0) {
        AdminUI.toast('حداقل یک رویکرد یا محور برای فعالیت وارد کنید');
        return;
      }

      const btn = document.getElementById('stSaveBtn');
      if (btn) { btn.disabled = true; btn.textContent = 'در حال ذخیره…'; }
      try {
        if (editing) {
          await AdminApi.put('/api/admin/sharaf/student-tasks/' + editing.id, payload);
          AdminUI.toast('فعالیت دانشجویی به‌روزرسانی شد');
        } else {
          await AdminApi.post('/api/admin/sharaf/student-tasks', payload);
          AdminUI.toast('فعالیت دانشجویی جدید ایجاد شد');
        }
        closeModal();
        await loadTasks();
      } catch (err) {
        AdminUI.toast('خطا: ' + (err.message || 'ذخیره ناموفق بود'));
        if (btn) { btn.disabled = false; btn.textContent = editing ? 'ذخیره تغییرات' : 'ایجاد فعالیت'; }
      }
    });
  }

  async function toggleTask(id, currentActive) {
    try {
      await AdminApi.patch('/api/admin/sharaf/student-tasks/' + id + '/toggle', {
        is_active: currentActive ? 0 : 1,
      });
      AdminUI.toast(currentActive ? 'فعالیت غیرفعال شد' : 'فعالیت فعال شد');
      await loadTasks();
    } catch (e) {
      AdminUI.toast('خطا: ' + (e.message || 'عملیات ناموفق بود'));
    }
  }

  async function deleteTask(id) {
    const t = state.tasks.find((x) => Number(x.id) === Number(id));
    const title = t?.title_fa || ('#' + id);
    if (!AdminUI.confirmAction(`آیا از حذف فعالیت «${title}» مطمئن هستید؟`)) return;
    try {
      await AdminApi.del('/api/admin/sharaf/student-tasks/' + id);
      AdminUI.toast('فعالیت با موفقیت حذف شد');
      await loadTasks();
    } catch (e) {
      if (e.status === 409) {
        if (AdminUI.confirmAction(e.message + '\n\nآیا حذف قطعی را تأیید می‌کنید؟')) {
          try {
            await AdminApi.del('/api/admin/sharaf/student-tasks/' + id + '?force=1');
            AdminUI.toast('فعالیت و سوابق شروع مرتبط حذف شدند');
            await loadTasks();
          } catch (e2) {
            AdminUI.toast('خطا: ' + (e2.message || 'حذف ناموفق بود'));
          }
        }
        return;
      }
      AdminUI.toast('خطا: ' + (e.message || 'حذف ناموفق بود'));
    }
  }

  async function openSubmissionModal(recordId) {
    AdminUI.openModal(`
      <div class="modal-head"><b>بارگذاری جزئیات ارسال…</b><button type="button" class="x" onclick="closeModal()">×</button></div>
      <div class="modal-body">${AdminUI.loadingBlock()}</div>
    `);
    AdminUI.$('#modal')?.classList.add('wide');

    try {
      const res = await AdminApi.get('/api/admin/sharaf/student-submissions/' + encodeURIComponent(recordId));
      const rec = res.record || {};
      const versions = res.versions || [];
      const feedbacks = res.feedbacks || [];
      const fields = rec.fields_data || {};
      const summaryText = fields.summary || fields.approach_comparison || '—';
      const questionText = fields.question || fields.open_question || '';
      const attHref = resolveAttachmentUrl(rec.attachment_url);
      const isImg = isImageAttachment(attHref, rec.attachment_name);
      const isDraft = rec.status === 'draft';

      const versionsHtml = versions.length > 0 ? versions.map((v) => `
        <div style="padding:8px 10px;border:1px solid var(--border);border-radius:10px;margin-bottom:6px;background:var(--bg-2)">
          <div style="display:flex;justify-content:space-between;font-size:12px">
            <b>نگارش ${AdminUI.toFa(v.version_number)}: ${AdminUI.esc(v.title)}</b>
            <span style="color:var(--text-3)">${AdminUI.esc(v.created_at || '')}</span>
          </div>
          ${v.change_summary ? `<div style="font-size:11.5px;color:var(--text-2);margin-top:3px">${AdminUI.esc(v.change_summary)}</div>` : ''}
        </div>
      `).join('') : '<div style="font-size:12px;color:var(--text-3)">تاریخچه‌ای ثبت نشده است.</div>';

      const feedbacksHtml = feedbacks.length > 0 ? feedbacks.map((fb) => `
        <div style="padding:10px 12px;border:1px solid var(--border);border-radius:10px;margin-bottom:8px;background:var(--surface)">
          <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:4px;font-size:12px">
            <b>${AdminUI.esc(fb.reviewer_name || 'داور')} (${AdminUI.esc(fb.reviewer_role || '')})</b>
            <span class="chip ${fb.decision === 'approved' ? 'chip-green' : (fb.decision === 'revision_requested' ? 'chip-red' : 'chip-blue')}">
              ${fb.decision === 'approved' ? 'تأیید' : (fb.decision === 'revision_requested' ? 'درخواست اصلاح' : 'یادداشت بررسی')}
            </span>
          </div>
          <div style="font-size:12.5px;line-height:1.6;white-space:pre-wrap">${AdminUI.esc(fb.feedback_text)}</div>
          <div style="font-size:11px;color:var(--text-3);margin-top:4px">${AdminUI.esc(fb.created_at || '')}</div>
        </div>
      `).join('') : '<div style="font-size:12px;color:var(--text-3)">هنوز بازخوردی ثبت نشده است.</div>';

      AdminUI.openModal(`
        <div class="modal-head">
          <b>بررسی پاسخ دانشجویی · نگارش ${AdminUI.toFa(rec.version)}</b>
          <button type="button" class="x" onclick="closeModal()">×</button>
        </div>
        <div class="modal-body">
          <div style="display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap;margin-bottom:12px">
            <h3 style="margin:0;font-size:16px">${AdminUI.esc(rec.title)}</h3>
            ${statusBadge(rec.status)}
          </div>

          <dl class="kv" style="margin-bottom:14px">
            <dt>دانشجو</dt><dd>${AdminUI.esc(rec.student_name)} <span dir="ltr" style="color:var(--text-3)">(${AdminUI.esc(rec.student_phone || '')})</span></dd>
            <dt>مجموعه / دانشگاه</dt><dd>${AdminUI.esc(rec.student_org || '—')} ${rec.student_job ? '· ' + AdminUI.esc(rec.student_job) : ''}</dd>
            <dt>فعالیت مرتبط</dt><dd>${AdminUI.esc(rec.task_title)} (${AdminUI.esc(rec.issue_title)})</dd>
            <dt>سطح نمایش</dt><dd>${AdminUI.esc(visibilityLabel(rec.visibility, rec.status))}</dd>
            <dt>امتیاز فعلی دانشجو</dt><dd>${AdminUI.toFa(rec.student_impact_score || 0)} امتیاز</dd>
          </dl>

          <div style="margin-bottom:12px">
            <b style="display:block;font-size:12.5px;margin-bottom:6px">یافته و تحقیق دانشجو</b>
            <div style="background:var(--bg-2);border:1px solid var(--border);border-radius:10px;padding:10px 12px;white-space:pre-wrap;line-height:1.7">${AdminUI.esc(summaryText)}</div>
          </div>

          ${questionText ? `
            <div style="margin-bottom:12px">
              <b style="display:block;font-size:12.5px;margin-bottom:6px">پرسش یا نکتهٔ قابل بررسی</b>
              <div style="background:var(--bg-2);border:1px solid var(--border);border-radius:10px;padding:10px 12px;white-space:pre-wrap;line-height:1.7">${AdminUI.esc(questionText)}</div>
            </div>
          ` : ''}

          ${attHref ? `
            <div style="margin-bottom:14px;padding:10px 12px;border:1px solid var(--border);border-radius:12px;background:var(--bg-accent)">
              <div style="display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap">
                <div>
                  <b>📎 ${AdminUI.esc(rec.attachment_name || 'فایل پیوست')}</b>
                  ${rec.attachment_size ? `<span style="font-size:11.5px;color:var(--text-2);margin-right:6px">(${formatSize(rec.attachment_size)})</span>` : ''}
                </div>
                <a class="btn btn-sm btn-primary" href="${AdminUI.esc(attHref)}" target="_blank" rel="noopener" style="text-decoration:none">باز کردن / دریافت فایل</a>
              </div>
              ${isImg ? `<div style="margin-top:10px"><img src="${AdminUI.esc(attHref)}" alt="پیوست تصویر" style="max-width:100%;max-height:240px;border-radius:10px;border:1px solid var(--border)"></div>` : ''}
            </div>
          ` : ''}

          <div style="margin-bottom:14px">
            <b style="display:block;font-size:12.5px;margin-bottom:6px">سوابق بازخورد کارگروه / مدیر</b>
            ${feedbacksHtml}
          </div>

          <div style="margin-bottom:14px">
            <b style="display:block;font-size:12.5px;margin-bottom:6px">تاریخچه نگارش‌ها</b>
            ${versionsHtml}
          </div>

          ${isDraft ? `
            <div style="padding:12px;border-radius:12px;background:var(--bg);border:1px solid var(--border);font-size:12.5px;color:var(--text-2)">
              این مورد هم‌اکنون در وضعیت <b>«پیش‌نویس»</b> قرار دارد و هنوز از سوی دانشجو برای گروه ارسال نشده است؛ بنابراین تا زمان ارسال نهایی، داوری برای آن غیرفعال است.
            </div>
          ` : `
            <form id="sharafReviewForm" style="border-top:1px solid var(--divider);padding-top:14px">
              <b style="display:block;font-size:13.5px;margin-bottom:10px">ثبت تصمیم و بازخورد داوری برای دانشجو</b>
              <div class="field">
                <label for="rv_decision">تصمیم داوری</label>
                <select id="rv_decision">
                  <option value="approved">تأیید نهایی (+۲۰ امتیاز اثرگذاری و نشان پژوهشگر مؤثر)</option>
                  <option value="revision_requested">درخواست اصلاح (باز شدن امکان ویرایش مجدد برای دانشجو)</option>
                  <option value="reviewing">قراردادن در وضعیت «در حال بررسی»</option>
                </select>
              </div>
              <div class="field">
                <label for="rv_feedback">متن بازخورد قابل نمایش به دانشجو <em id="rv_req_star">*</em></label>
                <textarea id="rv_feedback" rows="3" placeholder="نکات علمی، تشویق یا موارد نیازمند اصلاح را بنویسید..."></textarea>
              </div>
              <div style="display:flex;gap:8px;justify-content:flex-start">
                <button type="submit" id="rvSubmitBtn" class="btn btn-primary">ثبت تصمیم و ارسال بازخورد</button>
                <button type="button" class="btn" onclick="closeModal()">بستن</button>
              </div>
            </form>
          `}
        </div>
        ${isDraft ? '<div class="modal-foot"><button type="button" class="btn" onclick="closeModal()">بستن</button></div>' : ''}
      `);
      AdminUI.$('#modal')?.classList.add('wide');

      document.getElementById('sharafReviewForm')?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const decision = document.getElementById('rv_decision')?.value || 'approved';
        const feedbackText = document.getElementById('rv_feedback')?.value.trim() || '';
        if (decision !== 'reviewing' && !feedbackText) {
          AdminUI.toast('برای تأیید یا درخواست اصلاح، نوشتن متن بازخورد الزامی است');
          document.getElementById('rv_feedback')?.focus();
          return;
        }
        const btn = document.getElementById('rvSubmitBtn');
        if (btn) { btn.disabled = true; btn.textContent = 'در حال ثبت…'; }
        try {
          await AdminApi.post('/api/admin/sharaf/student-submissions/' + encodeURIComponent(recordId) + '/review', {
            decision,
            feedback_text: feedbackText,
          });
          AdminUI.toast('بازخورد و وضعیت با موفقیت ثبت شد');
          closeModal();
          await Promise.all([loadSubmissions(), loadTasks()]);
        } catch (err) {
          AdminUI.toast('خطا: ' + (err.message || 'ثبت بازخورد ناموفق بود'));
          if (btn) { btn.disabled = false; btn.textContent = 'ثبت تصمیم و ارسال بازخورد'; }
        }
      });
    } catch (err) {
      AdminUI.openModal(`
        <div class="modal-head"><b>خطا</b><button type="button" class="x" onclick="closeModal()">×</button></div>
        <div class="modal-body">${AdminUI.errorBlock(err.message || 'خطا در بارگذاری جزئیات')}</div>
        <div class="modal-foot"><button type="button" class="btn" onclick="closeModal()">بستن</button></div>
      `);
    }
  }

  async function deleteSubmission(recordId) {
    if (!AdminUI.confirmAction('آیا از حذف کامل این ارسال دانشجویی مطمئن هستید؟')) return;
    try {
      await AdminApi.del('/api/admin/sharaf/student-submissions/' + encodeURIComponent(recordId));
      AdminUI.toast('ارسال مورد نظر حذف شد');
      await Promise.all([loadSubmissions(), loadTasks()]);
    } catch (e) {
      AdminUI.toast('خطا: ' + (e.message || 'حذف ناموفق بود'));
    }
  }

  global.AdminSharafStudentTasks = {
    render,
    onShown: () => {
      loadTasks();
      loadSubmissions(1);
    },
    reloadTasks: () => loadTasks(),
    loadSubmissions,
    switchTab,
    openTaskSubmissions,
    applyTaskFilters,
    applySubFilters,
    openTaskModal,
    addApproachRow,
    removeApproachRow,
    toggleTask,
    deleteTask,
    openSubmissionModal,
    deleteSubmission,
  };
})(window);
