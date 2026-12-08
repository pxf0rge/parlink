/* ماژول مدیریت مأموریت‌های کاوش دانش‌آموزی و ایده‌های مدارس در پنل ادمین شرف */
(function (global) {
  'use strict';

  const state = {
    tab: 'observations', // 'observations' | 'submissions'
    overview: null,
    observations: [],
    loadingObs: false,
    errorObs: null,
    obsFilters: {
      q: '',
      issue_id: '',
      is_active: '',
    },
    subData: null,
    loadingSubs: false,
    errorSubs: null,
    subFilters: {
      q: '',
      issue_id: '',
      observation: '',
      status: '',
      page: 1,
    },
  };

  function statusBadge(status) {
    switch (String(status || '')) {
      case 'draft':
        return '<span class="chip chip-neutral">گام ۲ · در انتظار ایده (پیش‌نویس)</span>';
      case 'submitted':
        return '<span class="chip chip-amber">ارسال‌شده · منتظر مربی</span>';
      case 'reviewing':
        return '<span class="chip chip-blue">در حال بررسی کارگروه</span>';
      case 'revise_requested':
        return '<span class="chip chip-red">نیازمند تکمیل ایده</span>';
      case 'approved':
        return '<span class="chip chip-green">تأییدشده کارگروه</span>';
      case 'packet_ready':
        return '<span class="chip chip-teal">گنجاندشده در بسته مجلس</span>';
      case 'archived':
        return '<span class="chip chip-neutral">بایگانی‌شده</span>';
      default:
        return `<span class="chip chip-neutral">${AdminUI.esc(status || '—')}</span>`;
    }
  }

  function formatDate(val) {
    const s = String(val || '').trim();
    if (!s) return '—';
    return `<span dir="ltr">${AdminUI.esc(s.slice(0, 16).replace('T', ' '))}</span>`;
  }

  function truncate(text, max) {
    const s = String(text || '').trim();
    if (!s) return '';
    return s.length > max ? s.slice(0, max) + '…' : s;
  }

  function refreshIfVisible() {
    const active = document.activeElement;
    const focusId = active && (active.id === 'ssmObsSearch' || active.id === 'ssmSubSearch') ? active.id : null;
    const selStart = focusId ? active.selectionStart : null;
    const selEnd = focusId ? active.selectionEnd : null;
    if (global.rerender) global.rerender();
    if (focusId) {
      const next = document.getElementById(focusId);
      if (next) {
        next.focus();
        if (selStart !== null && selEnd !== null && typeof next.setSelectionRange === 'function') {
          next.setSelectionRange(selStart, selEnd);
        }
      }
    }
  }

  async function loadObservations() {
    state.loadingObs = true;
    state.errorObs = null;
    refreshIfVisible();
    try {
      const res = await AdminApi.get('/api/admin/sharaf/school-observations', {
        q: state.obsFilters.q,
        issue_id: state.obsFilters.issue_id,
        is_active: state.obsFilters.is_active,
      });
      state.observations = res.observations || [];
      if (res.overview) state.overview = res.overview;
    } catch (e) {
      state.errorObs = e.message || 'خطا در دریافت کاتالوگ موقعیت‌های کاوش دانش‌آموزی';
    } finally {
      state.loadingObs = false;
      refreshIfVisible();
    }
  }

  async function loadSubmissions(page) {
    if (page) state.subFilters.page = page;
    state.loadingSubs = true;
    state.errorSubs = null;
    refreshIfVisible();
    try {
      const res = await AdminApi.get('/api/admin/sharaf/school-missions', {
        q: state.subFilters.q,
        issue_id: state.subFilters.issue_id,
        observation: state.subFilters.observation,
        status: state.subFilters.status,
        page: state.subFilters.page || 1,
        perPage: 20,
      });
      state.subData = res;
      if (res.overview) state.overview = res.overview;
    } catch (e) {
      state.errorSubs = e.message || 'خطا در دریافت مأموریت‌های ارسالی دانش‌آموزان';
    } finally {
      state.loadingSubs = false;
      refreshIfVisible();
    }
  }

  let _obsTimer = null;
  function setObsFilter(k, v) {
    state.obsFilters[k] = v;
    if (k === 'q') {
      clearTimeout(_obsTimer);
      _obsTimer = setTimeout(() => loadObservations(), 300);
    } else {
      loadObservations();
    }
  }

  function resetObsFilters() {
    state.obsFilters = { q: '', issue_id: '', is_active: '' };
    loadObservations();
  }

  let _subTimer = null;
  function setSubFilter(k, v) {
    state.subFilters[k] = v;
    state.subFilters.page = 1;
    if (k === 'q') {
      clearTimeout(_subTimer);
      _subTimer = setTimeout(() => loadSubmissions(1), 300);
    } else {
      loadSubmissions(1);
    }
  }

  function resetSubFilters() {
    state.subFilters = { q: '', issue_id: '', observation: '', status: '', page: 1 };
    loadSubmissions(1);
  }

  function switchTab(tab) {
    state.tab = tab;
    if (tab === 'observations' && state.observations.length === 0 && !state.loadingObs) {
      loadObservations();
    } else if (tab === 'submissions' && !state.subData && !state.loadingSubs) {
      loadSubmissions(1);
    } else {
      refreshIfVisible();
    }
  }

  function filterByObservation(obsTitle) {
    state.tab = 'submissions';
    state.subFilters.observation = String(obsTitle || '');
    state.subFilters.page = 1;
    loadSubmissions(1);
  }

  function renderStats() {
    const ov = state.overview || {};
    const pending = Number(ov.pendingReviewCount || 0);
    return `
      <div class="stats">
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark);">🌱</div>
          <div>
            <b>${AdminUI.toFa(ov.observationsActive ?? 0)} <span style="font-size:13px;color:var(--text-3);font-weight:600">/ ${AdminUI.toFa(ov.observationsTotal ?? 0)}</span></b>
            <span>موقعیت‌های کاوش فعال دانش‌آموزی</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--info-bg);color:var(--info);">💡</div>
          <div>
            <b>${AdminUI.toFa(ov.submissionsTotal ?? 0)}</b>
            <span>ایده‌های ارسال‌شده دانش‌آموزان</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:${pending > 0 ? 'var(--amber-bg)' : 'var(--bg)'};color:${pending > 0 ? 'var(--amber)' : 'var(--text-2)'};">⏳</div>
          <div>
            <b>${AdminUI.toFa(pending)}</b>
            <span>منتظر بررسی و بازخورد مربی</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--success-bg);color:var(--success);">✅</div>
          <div>
            <b>${AdminUI.toFa(ov.approvedCount ?? 0)}</b>
            <span>تأییدشده (${AdminUI.toFa(ov.draftCount ?? 0)} در گام ۲ · ${AdminUI.toFa(ov.feedbacksCount ?? 0)} بازخورد)</span>
          </div>
        </div>
      </div>
    `;
  }

  function renderObservationsTab() {
    const issues = state.overview?.issues || [];
    const issueOpts = issues.map((iss) =>
      `<option value="${AdminUI.esc(iss.id)}" ${state.obsFilters.issue_id === iss.id ? 'selected' : ''}>${AdminUI.esc(iss.title_fa || iss.title || iss.id)}</option>`
    ).join('');

    let bodyHtml = '';
    if (state.loadingObs && state.observations.length === 0) {
      bodyHtml = AdminUI.loadingBlock('در حال دریافت کاتالوگ موقعیت‌های کاوش…');
    } else if (state.errorObs) {
      bodyHtml = AdminUI.errorBlock(state.errorObs, 'AdminSharafSchoolMissions.loadObservations');
    } else if (state.observations.length === 0) {
      bodyHtml = AdminUI.emptyBlock(
        'موقعیت کاوشی با این فیلتر یافت نشد',
        'برای تعریف موقعیت مشاهده جدید در مدرسه و محله، روی «افزودن موقعیت کاوش» بزنید.'
      );
    } else {
      bodyHtml = `
        <div style="overflow-x:auto">
          <table class="tbl">
            <thead>
              <tr>
                <th>موقعیت کاوش میدانی (گام ۱ اپ)</th>
                <th>مسئله راهبردی</th>
                <th>امتیاز و ترتیب</th>
                <th>مشارکت دانش‌آموزان</th>
                <th>وضعیت</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${state.observations.map((o) => `
                <tr>
                  <td>
                    <div style="display:flex;align-items:center;gap:6px;flex-wrap:wrap;margin-bottom:3px">
                      <span class="chip chip-neutral" dir="ltr">${AdminUI.esc(o.id)}</span>
                    </div>
                    <b>${AdminUI.esc(o.title_fa)}</b>
                    <div style="font-size:11.5px;color:var(--text-3);margin-top:2px">${AdminUI.esc(truncate(o.description_fa, 100))}</div>
                  </td>
                  <td>
                    <b>${AdminUI.esc(o.issue_title || o.issue_id)}</b>
                    <div style="font-size:11.5px;color:var(--text-2)">${AdminUI.esc(o.commission_name || '—')}</div>
                  </td>
                  <td>
                    <span class="chip chip-amber">+${AdminUI.toFa(o.points_reward)} امتیاز</span>
                    <div style="font-size:11px;color:var(--text-3);margin-top:3px">ترتیب: ${AdminUI.toFa(o.sort_order)}</div>
                  </td>
                  <td>
                    <div style="font-size:12px">
                      کل انتخاب‌ها: <b>${AdminUI.toFa(o.usage_count)}</b>
                    </div>
                    <div style="font-size:11px;color:var(--text-3)">
                      ارسال ایده: ${AdminUI.toFa(o.submitted_count)} · تأیید: ${AdminUI.toFa(o.approved_count)}
                    </div>
                  </td>
                  <td>${o.is_active ? AdminUI.chip('فعال') : AdminUI.chip('غیرفعال')}</td>
                  <td>
                    <div style="display:flex;gap:6px;flex-wrap:wrap">
                      <button type="button" class="btn btn-sm" onclick="AdminSharafSchoolMissions.filterByObservation('${AdminUI.esc(o.title_fa)}')">ایده‌ها (${AdminUI.toFa(o.usage_count)})</button>
                      <button type="button" class="btn btn-sm btn-primary" onclick="AdminSharafSchoolMissions.openObsModal('${AdminUI.esc(o.id)}')">ویرایش</button>
                      <button type="button" class="btn btn-sm" onclick="AdminSharafSchoolMissions.toggleObservation('${AdminUI.esc(o.id)}', ${o.is_active ? 1 : 0})">
                        ${o.is_active ? 'غیرفعال' : 'فعال'}
                      </button>
                      <button type="button" class="btn btn-sm btn-ghost-danger" onclick="AdminSharafSchoolMissions.deleteObservation('${AdminUI.esc(o.id)}')">حذف</button>
                    </div>
                  </td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      `;
    }

    return `
      <div class="toolbar" style="margin-bottom:14px">
        <div class="filter-field grow">
          <span class="filter-label">جستجو در موقعیت‌های کاوش</span>
          <div class="search">
            <input id="ssmObsSearch" value="${AdminUI.esc(state.obsFilters.q)}" placeholder="شناسه، عنوان یا توضیح موقعیت کاوش…"
              oninput="AdminSharafSchoolMissions.setObsFilter('q', this.value)">
          </div>
        </div>
        ${AdminUI.filterField('مسئله راهبردی', `
          <select class="select" onchange="AdminSharafSchoolMissions.setObsFilter('issue_id', this.value)">
            <option value="">همه مسائل</option>
            ${issueOpts}
          </select>
        `)}
        ${AdminUI.filterField('وضعیت نمایش', `
          <select class="select" onchange="AdminSharafSchoolMissions.setObsFilter('is_active', this.value)">
            <option value="" ${state.obsFilters.is_active === '' ? 'selected' : ''}>همه</option>
            <option value="1" ${state.obsFilters.is_active === '1' ? 'selected' : ''}>فقط فعال</option>
            <option value="0" ${state.obsFilters.is_active === '0' ? 'selected' : ''}>فقط غیرفعال</option>
          </select>
        `)}
        <button type="button" class="btn btn-sm" style="align-self:flex-end" onclick="AdminSharafSchoolMissions.resetObsFilters()">بازنشانی</button>
      </div>
      ${bodyHtml}
    `;
  }

  function renderSubmissionsTab() {
    const f = state.subFilters;
    const issues = state.overview?.issues || [];
    const obsList = state.observations || [];
    const issueOpts = issues.map((iss) =>
      `<option value="${AdminUI.esc(iss.id)}" ${f.issue_id === iss.id ? 'selected' : ''}>${AdminUI.esc(iss.title_fa || iss.title || iss.id)}</option>`
    ).join('');
    const obsOpts = obsList.map((o) =>
      `<option value="${AdminUI.esc(o.title_fa)}" ${f.observation === o.title_fa ? 'selected' : ''}>${AdminUI.esc(truncate(o.title_fa, 45))}</option>`
    ).join('');

    const items = state.subData?.items || [];
    const page = state.subData?.page || 1;
    const totalPages = state.subData?.totalPages || 1;
    const total = state.subData?.total || 0;

    let bodyHtml = '';
    if (state.loadingSubs && items.length === 0) {
      bodyHtml = AdminUI.loadingBlock('در حال بارگذاری ایده‌ها و ارسال‌های دانش‌آموزی…');
    } else if (state.errorSubs) {
      bodyHtml = AdminUI.errorBlock(state.errorSubs, 'AdminSharafSchoolMissions.loadSubmissions');
    } else if (items.length === 0) {
      bodyHtml = AdminUI.emptyBlock('مأموریت دانش‌آموزی با این فیلتر یافت نشد', 'فیلترها را تغییر دهید یا بازنشانی کنید.');
    } else {
      bodyHtml = `
        <div style="overflow-x:auto">
          <table class="tbl">
            <thead>
              <tr>
                <th>ایده و راهکار دانش‌آموز</th>
                <th>موقعیت مشاهده و مسئله</th>
                <th>دانش‌آموز و حریم خصوصی</th>
                <th>مرحله و وضعیت</th>
                <th>بازخورد مربی</th>
                <th>آخرین بروزرسانی</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${items.map((item) => `
                <tr>
                  <td>
                    <b>${AdminUI.esc(item.title)}</b>
                    <div style="font-size:11.5px;color:var(--text-3);margin-top:3px">
                      ${item.idea_text ? AdminUI.esc(truncate(item.idea_text, 95)) : '<i>هنوز ایده گام ۲ را ثبت نکرده است.</i>'}
                    </div>
                  </td>
                  <td>
                    <b>${AdminUI.esc(truncate(item.observation_choice || '—', 55))}</b>
                    <div style="font-size:11.5px;color:var(--text-2)">${AdminUI.esc(item.issue_title || item.issue_id)}</div>
                  </td>
                  <td>
                    <b>${AdminUI.esc(item.student_name)}</b>
                    <div style="font-size:11px;color:var(--text-3)">${AdminUI.esc(item.student_org || 'مدرسه')} · <span dir="ltr">${AdminUI.esc(item.student_phone)}</span></div>
                    ${item.is_school_privacy_protected ? '<span class="chip chip-amber" style="margin-top:3px">سپر حریم خصوصی عمومی</span>' : ''}
                  </td>
                  <td>
                    <div style="margin-bottom:4px"><span class="chip chip-purple">گام ${AdminUI.toFa(item.stage)}</span></div>
                    ${statusBadge(item.status)}
                  </td>
                  <td>
                    <span class="chip ${item.feedbacks_count > 0 ? 'chip-green' : 'chip-neutral'}">${AdminUI.toFa(item.feedbacks_count)} بازخورد</span>
                  </td>
                  <td>${formatDate(item.updated_at || item.created_at)}</td>
                  <td>
                    <div style="display:flex;gap:6px;flex-wrap:wrap">
                      <button type="button" class="btn btn-sm btn-primary" onclick="AdminSharafSchoolMissions.openSubmissionModal('${AdminUI.esc(item.id)}')">بازبینی و بازخورد</button>
                      <button type="button" class="btn btn-sm btn-ghost-danger" onclick="AdminSharafSchoolMissions.deleteSubmission('${AdminUI.esc(item.id)}')">حذف</button>
                    </div>
                  </td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
        <div class="toolbar" style="margin-top:14px;justify-content:space-between">
          <div style="display:flex;gap:8px;align-items:center">
            <button type="button" class="btn btn-sm" ${page <= 1 ? 'disabled' : ''} onclick="AdminSharafSchoolMissions.loadSubmissions(${page - 1})">قبلی</button>
            <span class="chip chip-neutral">صفحه ${AdminUI.toFa(page)} از ${AdminUI.toFa(totalPages)} · ${AdminUI.toFa(total)} مأموریت</span>
            <button type="button" class="btn btn-sm" ${page >= totalPages ? 'disabled' : ''} onclick="AdminSharafSchoolMissions.loadSubmissions(${page + 1})">بعدی</button>
          </div>
        </div>
      `;
    }

    return `
      <div class="toolbar" style="margin-bottom:14px">
        <div class="filter-field grow">
          <span class="filter-label">جستجو در ایده‌ها و دانش‌آموزان</span>
          <div class="search">
            <input id="ssmSubSearch" value="${AdminUI.esc(f.q)}" placeholder="متن ایده، موقعیت، نام دانش‌آموز، موبایل یا مدرسه…"
              oninput="AdminSharafSchoolMissions.setSubFilter('q', this.value)">
          </div>
        </div>
        ${AdminUI.filterField('مسئله راهبردی', `
          <select class="select" onchange="AdminSharafSchoolMissions.setSubFilter('issue_id', this.value)">
            <option value="">همه مسائل</option>
            ${issueOpts}
          </select>
        `)}
        ${AdminUI.filterField('موقعیت کاوش', `
          <select class="select" onchange="AdminSharafSchoolMissions.setSubFilter('observation', this.value)">
            <option value="">همه موقعیت‌ها</option>
            ${obsOpts}
          </select>
        `)}
        ${AdminUI.filterField('وضعیت', `
          <select class="select" onchange="AdminSharafSchoolMissions.setSubFilter('status', this.value)">
            <option value="" ${f.status === '' ? 'selected' : ''}>همه وضعیت‌ها</option>
            <option value="submitted" ${f.status === 'submitted' ? 'selected' : ''}>ارسال‌شده (منتظر مربی)</option>
            <option value="reviewing" ${f.status === 'reviewing' ? 'selected' : ''}>در حال بررسی</option>
            <option value="revise_requested" ${f.status === 'revise_requested' ? 'selected' : ''}>نیازمند تکمیل ایده</option>
            <option value="approved" ${f.status === 'approved' ? 'selected' : ''}>تأییدشده کارگروه</option>
            <option value="packet_ready" ${f.status === 'packet_ready' ? 'selected' : ''}>در بسته مجلس</option>
            <option value="draft" ${f.status === 'draft' ? 'selected' : ''}>پیش‌نویس (گام ۲)</option>
          </select>
        `)}
        <button type="button" class="btn btn-sm" style="align-self:flex-end" onclick="AdminSharafSchoolMissions.resetSubFilters()">بازنشانی</button>
      </div>
      ${bodyHtml}
    `;
  }

  function render() {
    return `
      ${renderStats()}
      <div class="panel">
        <div class="panel-head">
          <b>مأموریت‌های کاوش دانش‌آموزی و مدارس همکار شرف</b>
          <span class="spacer"></span>
          <button type="button" class="btn btn-primary" onclick="AdminSharafSchoolMissions.openObsModal()">+ افزودن موقعیت کاوش</button>
        </div>
        <div class="panel-body">
          <div class="sharaf-tabs" style="margin-bottom:14px">
            <button type="button" class="sharaf-tab ${state.tab === 'observations' ? 'active' : ''}"
              onclick="AdminSharafSchoolMissions.switchTab('observations')">
              موقعیت‌های کاوش میدانی (${AdminUI.toFa(state.overview?.observationsTotal ?? state.observations.length)})
            </button>
            <button type="button" class="sharaf-tab ${state.tab === 'submissions' ? 'active' : ''}"
              onclick="AdminSharafSchoolMissions.switchTab('submissions')">
              ایده‌ها و بازخورد مربی (${AdminUI.toFa(state.overview?.submissionsTotal ?? 0)})
            </button>
          </div>
          ${state.tab === 'observations' ? renderObservationsTab() : renderSubmissionsTab()}
        </div>
      </div>
    `;
  }

  async function openObsModal(id) {
    if (!state.overview?.issues?.length) {
      await loadObservations();
    }
    let editing = null;
    if (id) {
      editing = state.observations.find((o) => o.id === id);
      if (!editing) {
        try {
          const res = await AdminApi.get('/api/admin/sharaf/school-observations/' + encodeURIComponent(id));
          editing = res.observation || null;
        } catch (e) {
          AdminUI.toast(e.message || 'خطا در دریافت اطلاعات موقعیت');
          return;
        }
      }
    }

    const issues = state.overview?.issues || [];
    const defaultIssue = editing?.issue_id || state.obsFilters.issue_id || (issues[0]?.id || 'water');
    const issueOpts = issues.map((iss) =>
      `<option value="${AdminUI.esc(iss.id)}" ${iss.id === defaultIssue ? 'selected' : ''}>${AdminUI.esc(iss.title_fa || iss.title || iss.id)}</option>`
    ).join('');

    AdminUI.openModal(`
      <div class="modal-head">
        <b>${editing ? 'ویرایش موقعیت کاوش دانش‌آموزی' : 'افزودن موقعیت کاوش دانش‌آموزی جدید'}</b>
        <button type="button" class="x" onclick="AdminUI.closeModal()">×</button>
      </div>
      <div class="modal-body">
        <form id="ssmObsForm">
          <div class="form-grid">
            <div class="field">
              <label>مسئله راهبردی مرتبط *</label>
              <select id="ssm_issue_id">${issueOpts}</select>
            </div>
            <div class="field">
              <label>${editing ? 'شناسه موقعیت (ثابت)' : 'شناسه یکتا (اختیاری، حروف انگلیسی)'}</label>
              <input id="ssm_id" value="${AdminUI.esc(editing?.id || '')}" ${editing ? 'disabled' : ''} placeholder="مثلاً: obs_solar_school" dir="ltr">
            </div>
            <div class="field span-2">
              <label>عنوان موقعیت کاوش (نمایش در گام ۱ اپلیکیشن) *</label>
              <input id="ssm_title_fa" value="${AdminUI.esc(editing?.title_fa || '')}" placeholder="مثلاً: شناسایی هدررفت انرژی در کلاس‌های خالی مدرسه">
            </div>
            <div class="field span-2">
              <label>توضیح کوتاه برای دانش‌آموز *</label>
              <textarea id="ssm_description_fa" rows="3" placeholder="توضیح روشن و قابل‌درک درباره اینکه دانش‌آموز دقیقاً چه چیزی را مشاهده و گزارش کند…">${AdminUI.esc(editing?.description_fa || '')}</textarea>
            </div>
            <div class="field">
              <label>پاداش امتیاز مأموریت</label>
              <input id="ssm_points_reward" type="number" min="0" max="500" value="${AdminUI.esc(editing?.points_reward ?? 10)}">
            </div>
            <div class="field">
              <label>ترتیب نمایش (کوچک‌تر بالاتر)</label>
              <input id="ssm_sort_order" type="number" value="${AdminUI.esc(editing?.sort_order ?? (state.observations.length + 1))}">
            </div>
            <div class="field span-2">
              <label style="display:inline-flex;align-items:center;gap:8px;cursor:pointer">
                <input type="checkbox" id="ssm_is_active" ${editing ? (editing.is_active ? 'checked' : '') : 'checked'}>
                این موقعیت کاوش در اپلیکیشن دانش‌آموزان فعال باشد
              </label>
            </div>
          </div>
        </form>
      </div>
      <div class="modal-foot">
        <button type="button" class="btn" onclick="AdminUI.closeModal()">انصراف</button>
        <button type="button" id="ssmObsSaveBtn" class="btn btn-primary" onclick="AdminSharafSchoolMissions.saveObsModal('${AdminUI.esc(editing?.id || '')}')">
          ${editing ? 'ذخیره تغییرات' : 'ایجاد موقعیت کاوش'}
        </button>
      </div>
    `);
    const modalEl = document.getElementById('modal');
    if (modalEl) modalEl.classList.add('wide');
  }

  async function saveObsModal(editingId) {
    const payload = {
      id: editingId || (document.getElementById('ssm_id')?.value || '').trim(),
      issue_id: document.getElementById('ssm_issue_id')?.value || '',
      title_fa: (document.getElementById('ssm_title_fa')?.value || '').trim(),
      description_fa: (document.getElementById('ssm_description_fa')?.value || '').trim(),
      points_reward: parseInt(document.getElementById('ssm_points_reward')?.value || '10', 10) || 0,
      sort_order: parseInt(document.getElementById('ssm_sort_order')?.value || '0', 10) || 0,
      is_active: !!document.getElementById('ssm_is_active')?.checked,
    };

    if (!payload.issue_id || !payload.title_fa || !payload.description_fa) {
      AdminUI.toast('مسئله، عنوان و توضیح موقعیت کاوش الزامی است.');
      return;
    }

    const btn = document.getElementById('ssmObsSaveBtn');
    if (btn) btn.disabled = true;
    try {
      if (editingId) {
        await AdminApi.put('/api/admin/sharaf/school-observations/' + encodeURIComponent(editingId), payload);
        AdminUI.toast('موقعیت کاوش به‌روزرسانی شد.');
      } else {
        await AdminApi.post('/api/admin/sharaf/school-observations', payload);
        AdminUI.toast('موقعیت کاوش جدید ایجاد شد.');
      }
      AdminUI.closeModal();
      await loadObservations();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در ذخیره موقعیت کاوش');
    } finally {
      if (btn) btn.disabled = false;
    }
  }

  async function toggleObservation(id, currentActive) {
    try {
      await AdminApi.patch('/api/admin/sharaf/school-observations/' + encodeURIComponent(id) + '/toggle', {
        is_active: currentActive ? 0 : 1,
      });
      AdminUI.toast(currentActive ? 'موقعیت کاوش غیرفعال شد.' : 'موقعیت کاوش فعال شد.');
      await loadObservations();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در تغییر وضعیت');
    }
  }

  async function deleteObservation(id) {
    const obs = state.observations.find((x) => x.id === id);
    if (!AdminUI.confirmAction(`آیا موقعیت کاوش «${obs?.title_fa || id}» حذف شود؟`)) return;
    try {
      await AdminApi.del('/api/admin/sharaf/school-observations/' + encodeURIComponent(id));
      AdminUI.toast('موقعیت کاوش حذف شد.');
      await loadObservations();
    } catch (e) {
      if (e.status === 409) {
        if (AdminUI.confirmAction((e.message || 'این موقعیت مشارکت ثبت‌شده دارد.') + '\n\nآیا حذف قطعی را تأیید می‌کنید؟')) {
          try {
            await AdminApi.del('/api/admin/sharaf/school-observations/' + encodeURIComponent(id) + '?force=1');
            AdminUI.toast('موقعیت کاوش با تأیید قطعی حذف شد.');
            await loadObservations();
          } catch (e2) {
            AdminUI.toast(e2.message || 'حذف ناموفق بود.');
          }
        }
        return;
      }
      AdminUI.toast(e.message || 'حذف ناموفق بود.');
    }
  }

  async function openSubmissionModal(recordId) {
    AdminUI.openModal(`
      <div class="modal-head"><b>بررسی مأموریت دانش‌آموزی</b><button type="button" class="x" onclick="AdminUI.closeModal()">×</button></div>
      <div class="modal-body">${AdminUI.loadingBlock('در حال دریافت جزئیات مأموریت و بازخوردها…')}</div>
    `);
    const modalEl = document.getElementById('modal');
    if (modalEl) modalEl.classList.add('wide');

    try {
      const res = await AdminApi.get('/api/admin/sharaf/school-missions/' + encodeURIComponent(recordId));
      const rec = res.record || {};
      const feedbacks = res.feedbacks || [];
      const versions = res.versions || [];
      const isDraft = rec.status === 'draft';

      const feedbacksHtml = feedbacks.length
        ? feedbacks.map((fb) => `
            <div style="padding:10px 12px;border:1px solid var(--border);border-radius:10px;margin-bottom:8px;background:#fff">
              <div style="display:flex;align-items:center;justify-content:space-between;font-size:12px;margin-bottom:4px">
                <b>${AdminUI.esc(fb.reviewer_name || 'مربی کارگروه / ادمین')}</b>
                <span class="chip ${fb.decision === 'approved' ? 'chip-green' : (fb.decision === 'revision_requested' ? 'chip-red' : 'chip-blue')}">
                  ${fb.decision === 'approved' ? 'تأیید کارگروه' : (fb.decision === 'revision_requested' ? 'نیازمند تکمیل' : 'یادداشت مربی')}
                </span>
              </div>
              <div style="font-size:12.5px;line-height:1.6;white-space:pre-wrap">${AdminUI.esc(fb.feedback_text)}</div>
              <div style="font-size:11px;color:var(--text-3);margin-top:4px">${formatDate(fb.created_at)}</div>
            </div>
          `).join('')
        : '<div style="font-size:12px;color:var(--text-3)">هنوز بازخوردی ثبت نشده است. با ثبت یادداشت یا تأیید، متن آن مستقیماً در صفحه گام ۳ دانش‌آموز نمایش داده می‌شود.</div>';

      const versionsHtml = versions.length
        ? versions.map((v) => `
            <div style="padding:8px 10px;border:1px solid var(--border);border-radius:10px;margin-bottom:6px;background:var(--bg)">
              <div style="display:flex;justify-content:space-between;font-size:12px">
                <b>نگارش ${AdminUI.toFa(v.version_number)}: ${AdminUI.esc(v.title)}</b>
                <span style="color:var(--text-3)">${formatDate(v.created_at)}</span>
              </div>
              ${v.change_summary ? `<div style="font-size:11.5px;color:var(--text-2);margin-top:3px">${AdminUI.esc(v.change_summary)}</div>` : ''}
            </div>
          `).join('')
        : '';

      AdminUI.openModal(`
        <div class="modal-head">
          <b>بررسی مأموریت دانش‌آموزی · <span dir="ltr">${AdminUI.esc(rec.id)}</span></b>
          <button type="button" class="x" onclick="AdminUI.closeModal()">×</button>
        </div>
        <div class="modal-body">
          ${rec.is_school_privacy_protected ? `
            <div style="padding:10px 12px;border-radius:12px;background:var(--warning-bg);border:1px solid var(--border);margin-bottom:14px;font-size:12px">
              <b>🛡️ سپر حریم خصوصی دانش‌آموز فعال است:</b> اطلاعات هویتی دانش‌آموز صرفاً برای مدیریت و تسهیلگری ادمین قابل مشاهده است و در خط‌سیر مجلس، میز کار عمومی و بسته‌های سیاستی با عنوان ناشناس «دانش‌آموز پژوهشگر» نمایش داده می‌شود.
            </div>
          ` : ''}

          <div class="kv" style="margin-bottom:14px">
            <div><span>دانش‌آموز / مدرسه</span><b>${AdminUI.esc(rec.student_name)} (${AdminUI.esc(rec.student_org || 'مدرسه')})</b></div>
            <div><span>شماره تماس / امتیاز</span><b><span dir="ltr">${AdminUI.esc(rec.student_phone || '—')}</span> · امتیاز: ${AdminUI.toFa(rec.student_impact_score ?? 0)}</b></div>
            <div><span>مسئله و کمیسیون</span><b>${AdminUI.esc(rec.issue_title || rec.issue_id)} (${AdminUI.esc(rec.commission_name || '—')})</b></div>
            <div><span>مرحله و وضعیت</span><div><span class="chip chip-purple" style="margin-left:6px">گام ${AdminUI.toFa(rec.stage)}</span>${statusBadge(rec.status)}</div></div>
          </div>

          <div class="approach-card" style="margin-bottom:12px">
            <div class="approach-head">گزارش مشاهده و ایده دانش‌آموز</div>
            <div style="margin-bottom:8px">
              <div style="font-size:11.5px;color:var(--text-3);margin-bottom:2px">موقعیت انتخاب‌شده (گام ۱):</div>
              <b>${AdminUI.esc(rec.observation_choice || '—')}</b>
            </div>
            <div>
              <div style="font-size:11.5px;color:var(--text-3);margin-bottom:4px">راه‌حل ابتکاری دانش‌آموز (گام ۲):</div>
              <div style="padding:10px 12px;border-radius:10px;background:#fff;border:1px solid var(--border);white-space:pre-wrap;line-height:1.7">
                ${rec.idea_text ? AdminUI.esc(rec.idea_text) : '<i>دانش‌آموز هنوز ایده خود را ثبت نکرده است (در حال انجام گام ۲).</i>'}
              </div>
            </div>
          </div>

          <div class="approach-card" style="margin-bottom:12px">
            <div class="approach-head">بازخوردهای مربی (نمایش در اپلیکیشن دانش‌آموز)</div>
            ${feedbacksHtml}
          </div>

          ${versionsHtml ? `
            <div class="approach-card" style="margin-bottom:12px">
              <div class="approach-head">تاریخچه ویرایش‌ها (${AdminUI.toFa(versions.length)})</div>
              ${versionsHtml}
            </div>
          ` : ''}

          <div class="approach-card">
            <div class="approach-head">ثبت بازخورد مربی یا تصمیم داوری</div>
            <div class="field">
              <label>متن بازخورد، راهنمایی یا تشویق مربی کارگروه</label>
              <textarea id="ssmFeedbackText" rows="3" placeholder="مثلاً: مشاهده دقیق و ایده بسیار خوبی درباره پرلاتور شیرآلات است؛ پیشنهاد می‌شود برآورد تعداد شیرآلات مدرسه را هم اضافه کنی…"></textarea>
            </div>
            <div style="display:flex;gap:8px;flex-wrap:wrap;margin-top:10px">
              <button type="button" class="btn btn-sm" onclick="AdminSharafSchoolMissions.submitReview('${AdminUI.esc(rec.id)}', 'comment')">ارسال یادداشت تشویقی مربی</button>
              <button type="button" class="btn btn-sm" ${isDraft ? 'disabled' : ''} onclick="AdminSharafSchoolMissions.submitReview('${AdminUI.esc(rec.id)}', 'reviewing')">در حال بررسی کارگروه</button>
              <button type="button" class="btn btn-sm" ${isDraft ? 'disabled' : ''} onclick="AdminSharafSchoolMissions.submitReview('${AdminUI.esc(rec.id)}', 'revision_requested')">درخواست تکمیل ایده</button>
              <button type="button" class="btn btn-sm btn-primary" ${isDraft ? 'disabled' : ''} onclick="AdminSharafSchoolMissions.submitReview('${AdminUI.esc(rec.id)}', 'approved')">تأیید نهایی کارگروه (+۲۰ امتیاز و نشان)</button>
            </div>
          </div>
        </div>
        <div class="modal-foot" style="justify-content:space-between">
          <button type="button" class="btn btn-ghost-danger" onclick="AdminSharafSchoolMissions.deleteSubmission('${AdminUI.esc(rec.id)}')">حذف مأموریت</button>
          <button type="button" class="btn" onclick="AdminUI.closeModal()">بستن</button>
        </div>
      `);
      const modalEl2 = document.getElementById('modal');
      if (modalEl2) modalEl2.classList.add('wide');
    } catch (e) {
      AdminUI.openModal(`
        <div class="modal-head"><b>خطا</b><button type="button" class="x" onclick="AdminUI.closeModal()">×</button></div>
        <div class="modal-body">${AdminUI.errorBlock(e.message || 'خطا در دریافت مأموریت')}</div>
      `);
    }
  }

  async function submitReview(recordId, decision) {
    const feedbackText = (document.getElementById('ssmFeedbackText')?.value || '').trim();
    if (decision !== 'reviewing' && !feedbackText) {
      AdminUI.toast('لطفاً متن بازخورد یا راهنمایی مربی را بنویسید.');
      return;
    }

    try {
      const res = await AdminApi.post('/api/admin/sharaf/school-missions/' + encodeURIComponent(recordId) + '/review', {
        decision,
        feedback_text: feedbackText,
      });
      AdminUI.toast(res.message || 'بازخورد ثبت شد.');
      await loadSubmissions(state.subFilters.page);
      await openSubmissionModal(recordId);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در ثبت بازخورد مربی');
    }
  }

  async function deleteSubmission(recordId) {
    if (!AdminUI.confirmAction('آیا این مأموریت دانش‌آموزی به‌طور کامل حذف شود؟')) return;
    try {
      await AdminApi.del('/api/admin/sharaf/school-missions/' + encodeURIComponent(recordId));
      AdminUI.closeModal();
      AdminUI.toast('مأموریت دانش‌آموزی حذف شد.');
      await loadSubmissions(state.subFilters.page);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در حذف مأموریت');
    }
  }

  function onShown() {
    loadObservations();
    if (!state.subData) {
      loadSubmissions(1);
    }
  }

  global.AdminSharafSchoolMissions = {
    render,
    onShown,
    switchTab,
    loadObservations,
    loadSubmissions,
    setObsFilter,
    resetObsFilters,
    setSubFilter,
    resetSubFilters,
    filterByObservation,
    openObsModal,
    saveObsModal,
    toggleObservation,
    deleteObservation,
    openSubmissionModal,
    submitReview,
    deleteSubmission,
  };
})(window);
