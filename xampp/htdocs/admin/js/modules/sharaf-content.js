/* ماژول مدیریت رویدادها، بسته‌های رسانه‌ای و نظارت میز کار پارلینک شرف در پنل ادمین */
(function (global) {
  'use strict';

  const state = {
    tab: 'events', // 'events' | 'presskits' | 'workspace'
    overview: null,
    events: [],
    loadingEvents: false,
    errorEvents: null,
    eventFilters: {
      q: '',
      issue_id: '',
      target_role_id: '',
      is_active: '',
    },
    presskits: [],
    loadingPresskits: false,
    errorPresskits: null,
    presskitQ: '',
    messagesData: null,
    loadingMessages: false,
    errorMessages: null,
    msgFilters: {
      q: '',
      issue_id: '',
      page: 1,
    },
  };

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
    const focusId = active && ['scEventSearch', 'scPresskitSearch', 'scMsgSearch'].includes(active.id)
      ? active.id
      : null;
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

  async function loadEvents() {
    state.loadingEvents = true;
    state.errorEvents = null;
    refreshIfVisible();
    try {
      const res = await AdminApi.get('/api/admin/sharaf/events', state.eventFilters);
      state.events = res.events || [];
      if (res.overview) state.overview = res.overview;
    } catch (e) {
      state.errorEvents = e.message || 'خطا در دریافت رویدادها و نشست‌های شرف';
    } finally {
      state.loadingEvents = false;
      refreshIfVisible();
    }
  }

  async function loadPresskits() {
    state.loadingPresskits = true;
    state.errorPresskits = null;
    refreshIfVisible();
    try {
      const res = await AdminApi.get('/api/admin/sharaf/presskits', { q: state.presskitQ });
      state.presskits = res.items || [];
      if (res.overview) state.overview = res.overview;
    } catch (e) {
      state.errorPresskits = e.message || 'خطا در دریافت بسته‌های رسانه‌ای';
    } finally {
      state.loadingPresskits = false;
      refreshIfVisible();
    }
  }

  async function loadMessages(page) {
    if (page) state.msgFilters.page = page;
    state.loadingMessages = true;
    state.errorMessages = null;
    refreshIfVisible();
    try {
      const res = await AdminApi.get('/api/admin/sharaf/workspace-messages', {
        q: state.msgFilters.q,
        issue_id: state.msgFilters.issue_id,
        page: state.msgFilters.page || 1,
        perPage: 25,
      });
      state.messagesData = res;
      if (res.overview) state.overview = res.overview;
    } catch (e) {
      state.errorMessages = e.message || 'خطا در دریافت پیام‌های میز کار';
    } finally {
      state.loadingMessages = false;
      refreshIfVisible();
    }
  }

  let _evTimer = null;
  function setEventFilter(k, v) {
    state.eventFilters[k] = v;
    if (k === 'q') {
      clearTimeout(_evTimer);
      _evTimer = setTimeout(() => loadEvents(), 300);
    } else {
      loadEvents();
    }
  }

  function resetEventFilters() {
    state.eventFilters = { q: '', issue_id: '', target_role_id: '', is_active: '' };
    loadEvents();
  }

  let _pkTimer = null;
  function setPresskitSearch(v) {
    state.presskitQ = v;
    clearTimeout(_pkTimer);
    _pkTimer = setTimeout(() => loadPresskits(), 300);
  }

  let _msgTimer = null;
  function setMsgFilter(k, v) {
    state.msgFilters[k] = v;
    state.msgFilters.page = 1;
    if (k === 'q') {
      clearTimeout(_msgTimer);
      _msgTimer = setTimeout(() => loadMessages(1), 300);
    } else {
      loadMessages(1);
    }
  }

  function resetMsgFilters() {
    state.msgFilters = { q: '', issue_id: '', page: 1 };
    loadMessages(1);
  }

  function switchTab(tab) {
    state.tab = tab;
    if (tab === 'events' && state.events.length === 0 && !state.loadingEvents) {
      loadEvents();
    } else if (tab === 'presskits' && state.presskits.length === 0 && !state.loadingPresskits) {
      loadPresskits();
    } else if (tab === 'workspace' && !state.messagesData && !state.loadingMessages) {
      loadMessages(1);
    } else {
      refreshIfVisible();
    }
  }

  function renderStats() {
    const ov = state.overview || {};
    return `
      <div class="stats">
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark);">📅</div>
          <div>
            <b>${AdminUI.toFa(ov.eventsActive ?? 0)} <span style="font-size:13px;color:var(--text-3);font-weight:600">/ ${AdminUI.toFa(ov.eventsTotal ?? 0)}</span></b>
            <span>رویدادها و نشست‌های فعال</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--info-bg);color:var(--info);">📰</div>
          <div>
            <b>${AdminUI.toFa(ov.presskitCustomCount ?? 0)} <span style="font-size:13px;color:var(--text-3);font-weight:600">/ ${AdminUI.toFa(ov.issuesTotal ?? 0)}</span></b>
            <span>بسته‌های رسانه‌ای ویرایش‌شده</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--success-bg);color:var(--success);">💬</div>
          <div>
            <b>${AdminUI.toFa(ov.workspaceMessagesTotal ?? 0)}</b>
            <span>کل پیام‌های میز کار مسائل</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg);color:var(--text-2);">🗂️</div>
          <div>
            <b>${AdminUI.toFa(ov.workspaceIssuesCount ?? 0)}</b>
            <span>مسائل دارای گفت‌وگوی فعال</span>
          </div>
        </div>
      </div>
    `;
  }

  function renderEventsTab() {
    const issues = state.overview?.issues || [];
    const roles = state.overview?.roles || [];
    const issueOpts = issues.map((iss) =>
      `<option value="${AdminUI.esc(iss.id)}" ${state.eventFilters.issue_id === iss.id ? 'selected' : ''}>${AdminUI.esc(iss.title_fa || iss.title || iss.id)}</option>`
    ).join('');
    const roleOpts = roles.map((r) =>
      `<option value="${AdminUI.esc(r.id)}" ${state.eventFilters.target_role_id === r.id ? 'selected' : ''}>${AdminUI.esc(r.title_fa || r.id)}</option>`
    ).join('');

    let bodyHtml = '';
    if (state.loadingEvents && state.events.length === 0) {
      bodyHtml = AdminUI.loadingBlock('در حال دریافت فهرست رویدادها و نشست‌ها…');
    } else if (state.errorEvents) {
      bodyHtml = AdminUI.errorBlock(state.errorEvents, 'AdminSharafContent.loadEvents');
    } else if (state.events.length === 0) {
      bodyHtml = AdminUI.emptyBlock('رویدادی با این مشخصات یافت نشد', 'برای افزودن نشست یا جلسه استماع جدید روی دکمه «افزودن رویداد جدید» بزنید.');
    } else {
      bodyHtml = `
        <div style="overflow-x:auto">
          <table class="tbl">
            <thead>
              <tr>
                <th>عنوان و برچسب نشست</th>
                <th>مسئله و نقش مخاطب</th>
                <th>زمان‌بندی و مکان</th>
                <th>ترتیب و وضعیت</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${state.events.map((ev) => `
                <tr>
                  <td>
                    <span class="chip chip-blue" style="margin-bottom:4px">${AdminUI.esc(ev.badge_label_fa)}</span>
                    <div><b>${AdminUI.esc(ev.title_fa)}</b></div>
                    ${ev.summary_fa ? `<div style="font-size:11.5px;color:var(--text-3);margin-top:2px">${AdminUI.esc(truncate(ev.summary_fa, 85))}</div>` : ''}
                  </td>
                  <td>
                    <div><b>${AdminUI.esc(ev.issue_title || 'عمومی / همه مسائل')}</b></div>
                    <div style="margin-top:3px"><span class="chip chip-neutral">${AdminUI.esc(ev.role_title || 'همه نقش‌ها')}</span></div>
                  </td>
                  <td>
                    <b>${AdminUI.esc(ev.schedule_label_fa)}</b>
                    <div style="font-size:11.5px;color:var(--text-2);margin-top:2px">${AdminUI.esc(ev.location_fa || '—')}</div>
                  </td>
                  <td>
                    <div style="margin-bottom:4px">${ev.is_active ? AdminUI.chip('فعال') : AdminUI.chip('غیرفعال')}</div>
                    <span style="font-size:11px;color:var(--text-3)">ترتیب: ${AdminUI.toFa(ev.sort_order)}</span>
                  </td>
                  <td>
                    <div style="display:flex;gap:6px;flex-wrap:wrap">
                      <button type="button" class="btn btn-sm btn-primary" onclick="AdminSharafContent.openEventModal(${ev.id})">ویرایش</button>
                      <button type="button" class="btn btn-sm" onclick="AdminSharafContent.toggleEvent(${ev.id}, ${ev.is_active ? 1 : 0})">${ev.is_active ? 'غیرفعال' : 'فعال'}</button>
                      <button type="button" class="btn btn-sm btn-ghost-danger" onclick="AdminSharafContent.deleteEvent(${ev.id})">حذف</button>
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
          <span class="filter-label">جستجو در رویدادها</span>
          <div class="search">
            <input id="scEventSearch" value="${AdminUI.esc(state.eventFilters.q)}" placeholder="عنوان نشست، برچسب، مکان یا توضیح…"
              oninput="AdminSharafContent.setEventFilter('q', this.value)">
          </div>
        </div>
        ${AdminUI.filterField('مسئله', `
          <select class="select" onchange="AdminSharafContent.setEventFilter('issue_id', this.value)">
            <option value="">همه مسائل</option>
            ${issueOpts}
          </select>
        `)}
        ${AdminUI.filterField('نقش هدف', `
          <select class="select" onchange="AdminSharafContent.setEventFilter('target_role_id', this.value)">
            <option value="">همه</option>
            <option value="__all__" ${state.eventFilters.target_role_id === '__all__' ? 'selected' : ''}>فقط رویدادهای عمومی (همه نقش‌ها)</option>
            ${roleOpts}
          </select>
        `)}
        ${AdminUI.filterField('وضعیت', `
          <select class="select" onchange="AdminSharafContent.setEventFilter('is_active', this.value)">
            <option value="" ${state.eventFilters.is_active === '' ? 'selected' : ''}>همه</option>
            <option value="1" ${state.eventFilters.is_active === '1' ? 'selected' : ''}>فعال</option>
            <option value="0" ${state.eventFilters.is_active === '0' ? 'selected' : ''}>غیرفعال</option>
          </select>
        `)}
        <button type="button" class="btn btn-sm" style="align-self:flex-end" onclick="AdminSharafContent.resetEventFilters()">بازنشانی</button>
      </div>
      ${bodyHtml}
    `;
  }

  function renderPresskitsTab() {
    let bodyHtml = '';
    if (state.loadingPresskits && state.presskits.length === 0) {
      bodyHtml = AdminUI.loadingBlock('در حال بارگذاری بسته‌های رسانه‌ای مسائل…');
    } else if (state.errorPresskits) {
      bodyHtml = AdminUI.errorBlock(state.errorPresskits, 'AdminSharafContent.loadPresskits');
    } else if (state.presskits.length === 0) {
      bodyHtml = AdminUI.emptyBlock('مسئله‌ای یافت نشد');
    } else {
      bodyHtml = `
        <div style="overflow-x:auto">
          <table class="tbl">
            <thead>
              <tr>
                <th>مسئله راهبردی و کمیسیون</th>
                <th>منبع بسته رسانه‌ای</th>
                <th>محتوای استنادی و جلسه استماع</th>
                <th>آخرین ویرایش</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${state.presskits.map((pk) => `
                <tr>
                  <td>
                    <span class="chip chip-neutral" dir="ltr">${AdminUI.esc(pk.issue_id)}</span>
                    <div style="margin-top:4px"><b>${AdminUI.esc(pk.issue_title)}</b></div>
                    <div style="font-size:11.5px;color:var(--text-2)">${AdminUI.esc(pk.commission_name || '—')}</div>
                  </td>
                  <td>
                    ${pk.has_saved_brief
                      ? '<span class="chip chip-green">بسته ویراستاری‌شده اختصاصی</span>'
                      : '<span class="chip chip-amber">حالت خودکار (متکی بر آمار زنده شبکه)</span>'}
                    <div style="font-size:11.5px;color:var(--text-3);margin-top:4px">${AdminUI.esc(truncate(pk.background_summary, 70) || 'خلاصه پیش‌فرض از عنوان مسئله ساخته می‌شود.')}</div>
                  </td>
                  <td>
                    <div style="display:flex;gap:5px;flex-wrap:wrap">
                      <span class="chip chip-blue">${AdminUI.toFa(pk.stats_count)} شاخص آماری</span>
                      <span class="chip ${pk.has_hearing ? 'chip-teal' : 'chip-neutral'}">${pk.has_hearing ? 'جلسه استماع دارد' : 'بدون جلسه استماع'}</span>
                      <span class="chip chip-purple">${AdminUI.toFa(pk.controversies_count)} محور اختلافی</span>
                    </div>
                  </td>
                  <td>${formatDate(pk.updated_at)}</td>
                  <td>
                    <div style="display:flex;gap:6px;flex-wrap:wrap">
                      <button type="button" class="btn btn-sm btn-primary" onclick="AdminSharafContent.openPresskitModal('${AdminUI.esc(pk.issue_id)}')">ویرایش بسته رسانه‌ای</button>
                      ${pk.has_saved_brief
                        ? `<button type="button" class="btn btn-sm btn-ghost-danger" onclick="AdminSharafContent.resetPresskit('${AdminUI.esc(pk.issue_id)}')">حذف نسخه سفارشی</button>`
                        : ''}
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
          <span class="filter-label">جستجو در مسائل</span>
          <div class="search">
            <input id="scPresskitSearch" value="${AdminUI.esc(state.presskitQ)}" placeholder="نام مسئله، کمیسیون یا شناسه…"
              oninput="AdminSharafContent.setPresskitSearch(this.value)">
          </div>
        </div>
      </div>
      ${bodyHtml}
    `;
  }

  function renderWorkspaceTab() {
    const f = state.msgFilters;
    const issues = state.overview?.issues || [];
    const issueOpts = issues.map((iss) =>
      `<option value="${AdminUI.esc(iss.id)}" ${f.issue_id === iss.id ? 'selected' : ''}>${AdminUI.esc(iss.title_fa || iss.title || iss.id)}</option>`
    ).join('');

    const items = state.messagesData?.items || [];
    const page = state.messagesData?.page || 1;
    const totalPages = state.messagesData?.totalPages || 1;
    const total = state.messagesData?.total || 0;

    let bodyHtml = '';
    if (state.loadingMessages && items.length === 0) {
      bodyHtml = AdminUI.loadingBlock('در حال دریافت پیام‌های میز کار مسائل…');
    } else if (state.errorMessages) {
      bodyHtml = AdminUI.errorBlock(state.errorMessages, 'AdminSharafContent.loadMessages');
    } else if (items.length === 0) {
      bodyHtml = AdminUI.emptyBlock('پیامی در میز کار یافت نشد', 'اعضا هنوز پیامی ارسال نکرده‌اند یا فیلتر انتخابی نتیجه‌ای ندارد.');
    } else {
      bodyHtml = `
        <div style="overflow-x:auto">
          <table class="tbl">
            <thead>
              <tr>
                <th>نویسنده و نقش نمایشی</th>
                <th>مسئله / میز کار</th>
                <th>متن پیام</th>
                <th>تاریخ ثبت</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${items.map((m) => `
                <tr>
                  <td>
                    <b>${AdminUI.esc(m.author_name)}</b>
                    <div style="font-size:11px;color:var(--text-2);margin-top:2px">${AdminUI.esc(m.author_role)}</div>
                    <div style="display:flex;gap:4px;flex-wrap:wrap;margin-top:3px">
                      ${m.is_official ? '<span class="chip chip-blue">اعلان رسمی دبیرخانه</span>' : ''}
                      ${m.is_school_masked ? '<span class="chip chip-amber">سپر حریم خصوصی دانش‌آموز</span>' : ''}
                    </div>
                  </td>
                  <td><b>${AdminUI.esc(m.issue_title || m.issue_id)}</b></td>
                  <td style="max-width:420px;white-space:pre-wrap;line-height:1.6">${AdminUI.esc(m.message_text)}</td>
                  <td>${formatDate(m.created_at)}</td>
                  <td>
                    <button type="button" class="btn btn-sm btn-ghost-danger" onclick="AdminSharafContent.deleteMessage(${m.id})">حذف پیام</button>
                  </td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
        <div class="toolbar" style="margin-top:14px;justify-content:space-between">
          <div style="display:flex;gap:8px;align-items:center">
            <button type="button" class="btn btn-sm" ${page <= 1 ? 'disabled' : ''} onclick="AdminSharafContent.loadMessages(${page - 1})">قبلی</button>
            <span class="chip chip-neutral">صفحه ${AdminUI.toFa(page)} از ${AdminUI.toFa(totalPages)} · ${AdminUI.toFa(total)} پیام</span>
            <button type="button" class="btn btn-sm" ${page >= totalPages ? 'disabled' : ''} onclick="AdminSharafContent.loadMessages(${page + 1})">بعدی</button>
          </div>
        </div>
      `;
    }

    return `
      <div class="toolbar" style="margin-bottom:14px">
        <div class="filter-field grow">
          <span class="filter-label">جستجو در پیام‌های کارگروه</span>
          <div class="search">
            <input id="scMsgSearch" value="${AdminUI.esc(f.q)}" placeholder="متن پیام، نام نویسنده یا نقش…"
              oninput="AdminSharafContent.setMsgFilter('q', this.value)">
          </div>
        </div>
        ${AdminUI.filterField('میز کار مسئله', `
          <select class="select" onchange="AdminSharafContent.setMsgFilter('issue_id', this.value)">
            <option value="">همه مسائل</option>
            ${issueOpts}
          </select>
        `)}
        <button type="button" class="btn btn-sm" style="align-self:flex-end" onclick="AdminSharafContent.resetMsgFilters()">بازنشانی</button>
        <button type="button" class="btn btn-primary" style="align-self:flex-end" onclick="AdminSharafContent.openPostMessageModal()">+ ارسال اعلان در میز کار</button>
      </div>
      ${bodyHtml}
    `;
  }

  function render() {
    let headerCta = '';
    if (state.tab === 'events') {
      headerCta = `<button type="button" class="btn btn-primary" onclick="AdminSharafContent.openEventModal()">+ افزودن رویداد جدید</button>`;
    } else if (state.tab === 'workspace') {
      headerCta = `<button type="button" class="btn btn-primary" onclick="AdminSharafContent.openPostMessageModal()">+ ارسال پیام دبیرخانه</button>`;
    }

    return `
      ${renderStats()}
      <div class="panel">
        <div class="panel-head">
          <b>محتوای خانه، بسته‌های رسانه‌ای و نظارت میز کار پارلینک شرف</b>
          <span class="spacer"></span>
          ${headerCta}
        </div>
        <div class="panel-body">
          <div class="sharaf-tabs" style="margin-bottom:14px">
            <button type="button" class="sharaf-tab ${state.tab === 'events' ? 'active' : ''}"
              onclick="AdminSharafContent.switchTab('events')">
              رویدادها و نشست‌ها (${AdminUI.toFa(state.overview?.eventsTotal ?? state.events.length)})
            </button>
            <button type="button" class="sharaf-tab ${state.tab === 'presskits' ? 'active' : ''}"
              onclick="AdminSharafContent.switchTab('presskits')">
              بسته‌های رسانه‌ای (${AdminUI.toFa(state.overview?.presskitCustomCount ?? 0)} سفارشی)
            </button>
            <button type="button" class="sharaf-tab ${state.tab === 'workspace' ? 'active' : ''}"
              onclick="AdminSharafContent.switchTab('workspace')">
              نظارت پیام‌های میز کار (${AdminUI.toFa(state.overview?.workspaceMessagesTotal ?? 0)})
            </button>
          </div>
          ${state.tab === 'events' ? renderEventsTab() : (state.tab === 'presskits' ? renderPresskitsTab() : renderWorkspaceTab())}
        </div>
      </div>
    `;
  }

  // ---- Event Modal CRUD ----

  async function openEventModal(id) {
    if (!state.overview) await loadEvents();
    let editing = id ? state.events.find((x) => Number(x.id) === Number(id)) : null;
    if (id && !editing) {
      try {
        const res = await AdminApi.get('/api/admin/sharaf/events/' + id);
        editing = res.event || null;
      } catch (e) {
        AdminUI.toast(e.message || 'خطا در دریافت رویداد');
        return;
      }
    }

    const issues = state.overview?.issues || [];
    const roles = state.overview?.roles || [];
    const issueOpts = issues.map((iss) =>
      `<option value="${AdminUI.esc(iss.id)}" ${(editing?.issue_id || '') === iss.id ? 'selected' : ''}>${AdminUI.esc(iss.title_fa || iss.title || iss.id)}</option>`
    ).join('');
    const roleOpts = roles.map((r) =>
      `<option value="${AdminUI.esc(r.id)}" ${(editing?.target_role_id || '') === r.id ? 'selected' : ''}>${AdminUI.esc(r.title_fa || r.id)}</option>`
    ).join('');

    AdminUI.openModal(`
      <div class="modal-head">
        <b>${editing ? 'ویرایش رویداد / نشست تخصصی' : 'افزودن رویداد جدید به خانه شرف'}</b>
        <button type="button" class="x" onclick="AdminUI.closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div class="form-grid">
          <div class="field">
            <label>برچسب دسته‌بندی رویداد *</label>
            <input id="scEvBadge" value="${AdminUI.esc(editing?.badge_label_fa || '')}" placeholder="مثلاً: جلسه استماع کمیسیون انرژی">
          </div>
          <div class="field">
            <label>زمان‌بندی نمایشی *</label>
            <input id="scEvSchedule" value="${AdminUI.esc(editing?.schedule_label_fa || '')}" placeholder="مثلاً: چهارشنبه‌ها · ساعت ۱۷:۰۰">
          </div>
          <div class="field span-2">
            <label>عنوان رویداد / نشست *</label>
            <input id="scEvTitle" value="${AdminUI.esc(editing?.title_fa || '')}" placeholder="عنوان روشن نشست یا جلسه استماع…">
          </div>
          <div class="field">
            <label>مسئله مرتبط (یا عمومی)</label>
            <select id="scEvIssue">
              <option value="">عمومی / همه مسائل</option>
              ${issueOpts}
            </select>
          </div>
          <div class="field">
            <label>نقش مخاطب (یا همه نقش‌ها)</label>
            <select id="scEvRole">
              <option value="">همه نقش‌های شبکه شرف</option>
              ${roleOpts}
            </select>
          </div>
          <div class="field">
            <label>محل برگزاری / لینک نشست</label>
            <input id="scEvLocation" value="${AdminUI.esc(editing?.location_fa || '')}" placeholder="مثلاً: دبیرخانه شرف / نشست برخط">
          </div>
          <div class="field">
            <label>ترتیب نمایش</label>
            <input id="scEvOrder" type="number" value="${AdminUI.esc(editing?.sort_order ?? 10)}">
          </div>
          <div class="field span-2">
            <label>شرح کوتاه نشست</label>
            <textarea id="scEvSummary" rows="2">${AdminUI.esc(editing?.summary_fa || '')}</textarea>
          </div>
          <div class="field span-2">
            <label style="display:inline-flex;align-items:center;gap:8px;cursor:pointer">
              <input type="checkbox" id="scEvActive" ${editing ? (editing.is_active ? 'checked' : '') : 'checked'}>
              در صفحه خانه اپلیکیشن فعال و قابل مشاهده باشد
            </label>
          </div>
        </div>
      </div>
      <div class="modal-foot">
        <button type="button" class="btn" onclick="AdminUI.closeModal()">انصراف</button>
        <button type="button" id="scEvSaveBtn" class="btn btn-primary" onclick="AdminSharafContent.saveEvent(${editing ? editing.id : 0})">
          ${editing ? 'ذخیره تغییرات' : 'ایجاد رویداد'}
        </button>
      </div>
    `);
    const modalEl = document.getElementById('modal');
    if (modalEl) modalEl.classList.add('wide');
  }

  async function saveEvent(id) {
    const payload = {
      badge_label_fa: (document.getElementById('scEvBadge')?.value || '').trim(),
      schedule_label_fa: (document.getElementById('scEvSchedule')?.value || '').trim(),
      title_fa: (document.getElementById('scEvTitle')?.value || '').trim(),
      issue_id: document.getElementById('scEvIssue')?.value || '',
      target_role_id: document.getElementById('scEvRole')?.value || '',
      location_fa: (document.getElementById('scEvLocation')?.value || '').trim(),
      sort_order: parseInt(document.getElementById('scEvOrder')?.value || '0', 10) || 0,
      summary_fa: (document.getElementById('scEvSummary')?.value || '').trim(),
      is_active: !!document.getElementById('scEvActive')?.checked,
    };
    if (!payload.badge_label_fa || !payload.title_fa || !payload.schedule_label_fa) {
      AdminUI.toast('برچسب، عنوان و زمان‌بندی رویداد الزامی است.');
      return;
    }

    const btn = document.getElementById('scEvSaveBtn');
    if (btn) btn.disabled = true;
    try {
      if (id > 0) {
        await AdminApi.put('/api/admin/sharaf/events/' + id, payload);
        AdminUI.toast('رویداد به‌روزرسانی شد.');
      } else {
        await AdminApi.post('/api/admin/sharaf/events', payload);
        AdminUI.toast('رویداد جدید ایجاد شد.');
      }
      AdminUI.closeModal();
      await loadEvents();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در ذخیره رویداد');
    } finally {
      if (btn) btn.disabled = false;
    }
  }

  async function toggleEvent(id, currentActive) {
    try {
      await AdminApi.patch('/api/admin/sharaf/events/' + id + '/toggle', { is_active: currentActive ? 0 : 1 });
      AdminUI.toast(currentActive ? 'رویداد غیرفعال شد.' : 'رویداد فعال شد.');
      await loadEvents();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در تغییر وضعیت');
    }
  }

  async function deleteEvent(id) {
    if (!AdminUI.confirmAction('آیا این رویداد حذف شود؟')) return;
    try {
      await AdminApi.del('/api/admin/sharaf/events/' + id);
      AdminUI.toast('رویداد حذف شد.');
      await loadEvents();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در حذف رویداد');
    }
  }

  // ---- Presskit Brief Editor ----

  function statRowHtml(label, value) {
    return `
      <div class="sc-stat-row" style="display:grid;grid-template-columns:1fr 1fr auto;gap:8px;align-items:center;margin-bottom:8px">
        <input class="input sc-st-label" value="${AdminUI.esc(label || '')}" placeholder="عنوان شاخص (مثلاً: کسری مخزن آبخوان‌ها)">
        <input class="input sc-st-value" value="${AdminUI.esc(value || '')}" placeholder="مقدار / عدد (مثلاً: ۱۴۳ میلیارد مترمکعب)">
        <button type="button" class="btn btn-sm btn-ghost-danger" onclick="this.closest('.sc-stat-row').remove()">حذف</button>
      </div>
    `;
  }

  function controversyRowHtml(text) {
    return `
      <div class="sc-cont-row" style="display:grid;grid-template-columns:1fr auto;gap:8px;align-items:center;margin-bottom:8px">
        <input class="input sc-ct-text" value="${AdminUI.esc(text || '')}" placeholder="شرح یکی از محورهای بحث کارشناسی یا اختلاف نظر کمیسیون…">
        <button type="button" class="btn btn-sm btn-ghost-danger" onclick="this.closest('.sc-cont-row').remove()">حذف</button>
      </div>
    `;
  }

  function addStatRow() {
    const c = document.getElementById('scPkStatsContainer');
    if (c) c.insertAdjacentHTML('beforeend', statRowHtml('', ''));
  }

  function addControversyRow() {
    const c = document.getElementById('scPkControversiesContainer');
    if (c) c.insertAdjacentHTML('beforeend', controversyRowHtml(''));
  }

  async function openPresskitModal(issueId) {
    AdminUI.openModal(`
      <div class="modal-head"><b>بارگذاری بسته رسانه‌ای…</b><button type="button" class="x" onclick="AdminUI.closeModal()">×</button></div>
      <div class="modal-body">${AdminUI.loadingBlock()}</div>
    `);
    const modalEl = document.getElementById('modal');
    if (modalEl) modalEl.classList.add('wide');

    try {
      const res = await AdminApi.get('/api/admin/sharaf/presskits/' + encodeURIComponent(issueId));
      const issue = res.issue || {};
      const brief = res.brief || {};
      const stats = brief.verified_statistics || [];
      const hearing = brief.parliament_hearing || {};
      const controversies = brief.controversy_points || [];

      AdminUI.openModal(`
        <div class="modal-head">
          <b>ویرایش بسته رسانه‌ای و استماع · ${AdminUI.esc(issue.title_fa || issueId)}</b>
          <button type="button" class="x" onclick="AdminUI.closeModal()">×</button>
        </div>
        <div class="modal-body">
          <div class="field" style="margin-bottom:14px">
            <label>چکیده پیش‌زمینه و روایت سیاستی برای خبرنگاران و مخاطبان</label>
            <textarea id="scPkSummary" rows="3" placeholder="اگر خالی بماند، سیستم به‌صورت خودکار چکیده را بر اساس عنوان مسئله می‌سازد…">${AdminUI.esc(brief.background_summary || '')}</textarea>
          </div>

          <div class="approach-card" style="margin-bottom:14px">
            <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:10px">
              <div class="approach-head" style="margin:0">شاخص‌ها و آمار استنادی تاییدشده (در صورت خالی بودن، آمار زنده کارگروه نمایش داده می‌شود)</div>
              <button type="button" class="btn btn-sm" onclick="AdminSharafContent.addStatRow()">+ افزودن شاخص</button>
            </div>
            <div id="scPkStatsContainer">
              ${(stats.length ? stats : [{ label: '', value: '' }]).map((st) => statRowHtml(st.label, st.value)).join('')}
            </div>
          </div>

          <div class="approach-card" style="margin-bottom:14px">
            <div class="approach-head">جزئیات جلسه استماع کمیسیون مجلس</div>
            <div class="form-grid">
              <div class="field">
                <label>تاریخ جلسه استماع</label>
                <input id="scPkHDate" value="${AdminUI.esc(hearing.session_date || '')}" placeholder="مثلاً: ۱۴۰۴/۰۱/۲۵">
              </div>
              <div class="field">
                <label>دعوت‌شدگان / نهادهای مدعو</label>
                <input id="scPkHInvited" value="${AdminUI.esc(hearing.invited || '')}" placeholder="مثلاً: وزیر نیرو، مرکز پژوهش‌ها، اساتید…">
              </div>
              <div class="field span-2">
                <label>موضوع جلسه استماع</label>
                <input id="scPkHTopic" value="${AdminUI.esc(hearing.topic || '')}" placeholder="موضوع اصلی دستور کار جلسه استماع کمیسیون…">
              </div>
            </div>
          </div>

          <div class="approach-card">
            <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:10px">
              <div class="approach-head" style="margin:0">محورهای چالشی و اختلاف‌نظر کارشناسی</div>
              <button type="button" class="btn btn-sm" onclick="AdminSharafContent.addControversyRow()">+ افزودن محور</button>
            </div>
            <div id="scPkControversiesContainer">
              ${(controversies.length ? controversies : ['']).map((c) => controversyRowHtml(c)).join('')}
            </div>
          </div>
        </div>
        <div class="modal-foot" style="justify-content:space-between">
          ${brief.has_saved_brief
            ? `<button type="button" class="btn btn-ghost-danger" onclick="AdminSharafContent.resetPresskit('${AdminUI.esc(issueId)}')">حذف نسخه سفارشی</button>`
            : '<span></span>'}
          <div style="display:flex;gap:8px">
            <button type="button" class="btn" onclick="AdminUI.closeModal()">انصراف</button>
            <button type="button" id="scPkSaveBtn" class="btn btn-primary" onclick="AdminSharafContent.savePresskit('${AdminUI.esc(issueId)}')">ذخیره بسته رسانه‌ای</button>
          </div>
        </div>
      `);
      const modalEl2 = document.getElementById('modal');
      if (modalEl2) modalEl2.classList.add('wide');
    } catch (e) {
      AdminUI.openModal(`
        <div class="modal-head"><b>خطا</b><button type="button" class="x" onclick="AdminUI.closeModal()">×</button></div>
        <div class="modal-body">${AdminUI.errorBlock(e.message || 'خطا در بارگذاری بسته رسانه‌ای')}</div>
      `);
    }
  }

  async function savePresskit(issueId) {
    const stats = [];
    document.querySelectorAll('#scPkStatsContainer .sc-stat-row').forEach((row) => {
      const label = row.querySelector('.sc-st-label')?.value.trim() || '';
      const value = row.querySelector('.sc-st-value')?.value.trim() || '';
      if (label && value) stats.push({ label, value });
    });

    const controversies = [];
    document.querySelectorAll('#scPkControversiesContainer .sc-cont-row').forEach((row) => {
      const text = row.querySelector('.sc-ct-text')?.value.trim() || '';
      if (text) controversies.push(text);
    });

    const hDate = (document.getElementById('scPkHDate')?.value || '').trim();
    const hTopic = (document.getElementById('scPkHTopic')?.value || '').trim();
    const hInvited = (document.getElementById('scPkHInvited')?.value || '').trim();

    const btn = document.getElementById('scPkSaveBtn');
    if (btn) btn.disabled = true;
    try {
      await AdminApi.put('/api/admin/sharaf/presskits/' + encodeURIComponent(issueId), {
        background_summary: (document.getElementById('scPkSummary')?.value || '').trim(),
        verified_statistics: stats,
        parliament_hearing: (hDate || hTopic || hInvited) ? { session_date: hDate, topic: hTopic, invited: hInvited } : null,
        controversy_points: controversies,
      });
      AdminUI.closeModal();
      AdminUI.toast('بسته رسانه‌ای ذخیره شد.');
      await loadPresskits();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در ذخیره بسته رسانه‌ای');
    } finally {
      if (btn) btn.disabled = false;
    }
  }

  async function resetPresskit(issueId) {
    if (!AdminUI.confirmAction('نسخه سفارشی بسته رسانه‌ای حذف شود تا به حالت پیش‌فرض و آمار زنده بازگردد؟')) return;
    try {
      await AdminApi.del('/api/admin/sharaf/presskits/' + encodeURIComponent(issueId));
      AdminUI.closeModal();
      AdminUI.toast('نسخه سفارشی حذف و به حالت پیش‌فرض بازگشت.');
      await loadPresskits();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در بازگردانی بسته رسانه‌ای');
    }
  }

  // ---- Workspace Moderation ----

  async function openPostMessageModal() {
    if (!state.overview) await loadMessages(1);
    const issues = state.overview?.issues || [];
    const defaultIssue = state.msgFilters.issue_id || (issues[0]?.id || 'water');
    const issueOpts = issues.map((iss) =>
      `<option value="${AdminUI.esc(iss.id)}" ${iss.id === defaultIssue ? 'selected' : ''}>${AdminUI.esc(iss.title_fa || iss.title || iss.id)}</option>`
    ).join('');

    AdminUI.openModal(`
      <div class="modal-head">
        <b>ارسال اعلان یا پاسخ رسمی در میز کار مسئله</b>
        <button type="button" class="x" onclick="AdminUI.closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div class="form-grid">
          <div class="field span-2">
            <label>میز کار مسئله هدف *</label>
            <select id="scMsgIssue">${issueOpts}</select>
          </div>
          <div class="field">
            <label>نام نمایشی فرستنده</label>
            <input id="scMsgAuthor" value="دبیرخانه پارلینک شرف">
          </div>
          <div class="field">
            <label>نقش / سمت نمایشی</label>
            <input id="scMsgRole" value="دبیرخانه و راهبری شبکه">
          </div>
          <div class="field span-2">
            <label>متن پیام برای نمایش در گفت‌وگوی میز کار *</label>
            <textarea id="scMsgText" rows="3" placeholder="اعلان زمان جمع‌بندی، راهنمایی کارگروه یا پاسخ به پرسش اعضای کارگروه…"></textarea>
          </div>
        </div>
      </div>
      <div class="modal-foot">
        <button type="button" class="btn" onclick="AdminUI.closeModal()">انصراف</button>
        <button type="button" id="scMsgSaveBtn" class="btn btn-primary" onclick="AdminSharafContent.submitWorkspaceMessage()">ارسال در میز کار</button>
      </div>
    `);
  }

  async function submitWorkspaceMessage() {
    const payload = {
      issue_id: document.getElementById('scMsgIssue')?.value || '',
      author_name: (document.getElementById('scMsgAuthor')?.value || '').trim(),
      author_role: (document.getElementById('scMsgRole')?.value || '').trim(),
      message_text: (document.getElementById('scMsgText')?.value || '').trim(),
    };
    if (!payload.issue_id || !payload.message_text) {
      AdminUI.toast('انتخاب مسئله و نوشتن متن پیام الزامی است.');
      return;
    }

    const btn = document.getElementById('scMsgSaveBtn');
    if (btn) btn.disabled = true;
    try {
      await AdminApi.post('/api/admin/sharaf/workspace-messages', payload);
      AdminUI.closeModal();
      AdminUI.toast('پیام دبیرخانه در میز کار منتشر شد.');
      await loadMessages(1);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در ارسال پیام');
    } finally {
      if (btn) btn.disabled = false;
    }
  }

  async function deleteMessage(id) {
    if (!AdminUI.confirmAction('آیا این پیام از تالار گفت‌وگوی میز کار حذف شود؟')) return;
    try {
      await AdminApi.del('/api/admin/sharaf/workspace-messages/' + id);
      AdminUI.toast('پیام حذف شد.');
      await loadMessages(state.msgFilters.page);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در حذف پیام');
    }
  }

  function onShown() {
    loadEvents();
    loadPresskits();
  }

  global.AdminSharafContent = {
    render,
    onShown,
    switchTab,
    loadEvents,
    setEventFilter,
    resetEventFilters,
    openEventModal,
    saveEvent,
    toggleEvent,
    deleteEvent,
    loadPresskits,
    setPresskitSearch,
    openPresskitModal,
    addStatRow,
    addControversyRow,
    savePresskit,
    resetPresskit,
    loadMessages,
    setMsgFilter,
    resetMsgFilters,
    openPostMessageModal,
    submitWorkspaceMessage,
    deleteMessage,
  };
})(window);
