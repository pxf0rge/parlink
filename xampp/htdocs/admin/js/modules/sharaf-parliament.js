/* ماژول مدیریت بسته‌های سیاستی مجلس و پل مجلس پارلینک شرف در پنل ادمین */
(function (global) {
  'use strict';

  const STATUS_META = {
    prepared: { label: 'آماده تدوین شده', cls: 'chip-neutral' },
    submitted_to_commission: { label: 'ارسال به کمیسیون', cls: 'chip-blue' },
    question_received: { label: 'پرسش کمیسیون دریافت شد', cls: 'chip-amber' },
    reviewed_by_mp: { label: 'بررسی توسط نماینده', cls: 'chip-purple' },
    incorporated: { label: 'لحاظ‌شده در مصوبه', cls: 'chip-green' },
  };

  const KIND_LABELS = {
    research: 'معرفی پژوهش',
    pilot: 'پیشنهاد آزمایشی',
    lesson: 'تجربه اجرایی',
    field: 'گزارش میدانی',
    question: 'پرسش رسانه‌ای',
    support: 'درخواست همکاری/شتاب‌دهی',
    output: 'نتیجه همکاری',
    issue: 'پیشنهاد مسئله جدید',
    assignment: 'فعالیت دانشجویی',
    mission: 'مأموریت دانش‌آموزی',
  };

  const state = {
    items: [],
    overview: null,
    page: 1,
    totalPages: 1,
    total: 0,
    loading: false,
    error: null,
    filters: {
      q: '',
      issue_id: '',
      status: '',
      page: 1,
    },
    compile: {
      issueId: '',
      candidates: [],
      loading: false,
      error: null,
    },
  };

  function statusChip(status) {
    const meta = STATUS_META[status] || { label: status || 'نامشخص', cls: 'chip-neutral' };
    return `<span class="chip ${meta.cls}">${AdminUI.esc(meta.label)}</span>`;
  }

  function resolveBackendUrl(path) {
    const raw = String(path || '').trim();
    if (!raw) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    const base = String(AdminApi.getApiBase ? AdminApi.getApiBase() : '').replace(/\/+$/, '');
    try {
      const origin = new URL(base || '/', window.location.origin).origin;
      if (raw.startsWith('/parlink_backend/')) return origin + raw;
      return (base || origin) + (raw.startsWith('/') ? raw : '/' + raw);
    } catch {
      return raw;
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
    const keepFocus = active && active.id === 'spSearchInput';
    const selStart = keepFocus ? active.selectionStart : null;
    const selEnd = keepFocus ? active.selectionEnd : null;
    if (global.rerender) global.rerender();
    if (keepFocus) {
      const next = document.getElementById('spSearchInput');
      if (next) {
        next.focus();
        if (selStart !== null && selEnd !== null && typeof next.setSelectionRange === 'function') {
          next.setSelectionRange(selStart, selEnd);
        }
      }
    }
  }

  async function load(page) {
    if (page) state.filters.page = page;
    state.loading = true;
    state.error = null;
    refreshIfVisible();
    try {
      const data = await AdminApi.get('/api/admin/sharaf/parliament/packets', {
        q: state.filters.q,
        issue_id: state.filters.issue_id,
        status: state.filters.status,
        page: state.filters.page,
        perPage: 20,
      });
      state.items = data.items || [];
      state.overview = data.overview || state.overview;
      state.page = data.page || 1;
      state.totalPages = data.totalPages || 1;
      state.total = data.total || 0;
    } catch (e) {
      state.error = e.message || 'خطا در دریافت بسته‌های سیاستی مجلس';
    } finally {
      state.loading = false;
      refreshIfVisible();
    }
  }

  let _qTimer = null;
  function setFilter(k, v) {
    state.filters[k] = v;
    state.filters.page = 1;
    if (k === 'q') {
      clearTimeout(_qTimer);
      _qTimer = setTimeout(() => load(1), 300);
    } else {
      load(1);
    }
  }

  function resetFilters() {
    state.filters = { q: '', issue_id: '', status: '', page: 1 };
    load(1);
  }

  function renderStats() {
    const ov = state.overview || {};
    return `
      <div class="stats">
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark);">⚖️</div>
          <div>
            <b>${AdminUI.toFa(ov.totalPackets ?? 0)}</b>
            <span>کل بسته‌های سیاستی</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--info-bg);color:var(--info);">📤</div>
          <div>
            <b>${AdminUI.toFa(ov.preparedCount ?? 0)}</b>
            <span>تدوین / ارسال به کمیسیون</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--warning-bg);color:var(--warning);">🏛️</div>
          <div>
            <b>${AdminUI.toFa(ov.inReviewCount ?? 0)}</b>
            <span>در جریان بررسی نماینده</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--success-bg);color:var(--success);">📜</div>
          <div>
            <b>${AdminUI.toFa(ov.incorporatedCount ?? 0)}</b>
            <span>لحاظ‌شده در مصوبه</span>
          </div>
        </div>
      </div>
    `;
  }

  function renderStatusTabs() {
    const ov = state.overview || {};
    return `
      <div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:14px">
        <button type="button" class="sharaf-tab ${state.filters.status === '' ? 'active' : ''}" style="padding:7px 12px;font-size:12px"
          onclick="AdminSharafParliament.setFilter('status', '')">
          همه وضعیت‌ها (${AdminUI.toFa(ov.totalPackets ?? 0)})
        </button>
        ${Object.entries(STATUS_META).map(([key, meta]) => `
          <button type="button" class="sharaf-tab ${state.filters.status === key ? 'active' : ''}" style="padding:7px 12px;font-size:12px"
            onclick="AdminSharafParliament.setFilter('status', '${AdminUI.esc(key)}')">
            ${AdminUI.esc(meta.label)}
          </button>
        `).join('')}
        <span class="spacer"></span>
        <span class="chip chip-amber">آماده تلفیق: ${AdminUI.toFa(ov.readyApprovedCount ?? 0)} رکورد</span>
        <span class="chip chip-teal">بسته‌شده: ${AdminUI.toFa(ov.packetReadyCount ?? 0)} رکورد</span>
      </div>
    `;
  }

  function renderPager() {
    const totalPages = state.totalPages || 1;
    return `
      <div class="toolbar" style="margin-top:14px;justify-content:space-between">
        <div style="display:flex;gap:8px;align-items:center">
          <button type="button" class="btn btn-sm" ${state.page <= 1 ? 'disabled' : ''} onclick="AdminSharafParliament.load(${state.page - 1})">قبلی</button>
          <span class="chip chip-neutral">صفحه ${AdminUI.toFa(state.page)} از ${AdminUI.toFa(totalPages)} · ${AdminUI.toFa(state.total || 0)} بسته</span>
          <button type="button" class="btn btn-sm" ${state.page >= totalPages ? 'disabled' : ''} onclick="AdminSharafParliament.load(${state.page + 1})">بعدی</button>
        </div>
      </div>
    `;
  }

  function render() {
    const f = state.filters;
    const issues = state.overview?.issues || [];
    const issueOpts = issues.map((iss) =>
      `<option value="${AdminUI.esc(iss.id)}" ${f.issue_id === iss.id ? 'selected' : ''}>${AdminUI.esc(iss.title_fa || iss.title || iss.id)}</option>`
    ).join('');
    const statusOpts = Object.entries(STATUS_META).map(([key, meta]) =>
      `<option value="${AdminUI.esc(key)}" ${f.status === key ? 'selected' : ''}>${AdminUI.esc(meta.label)}</option>`
    ).join('');

    let bodyHtml = '';
    if (state.loading && state.items.length === 0) {
      bodyHtml = AdminUI.loadingBlock('در حال بارگذاری بسته‌های سیاستی مجلس…');
    } else if (state.error) {
      bodyHtml = AdminUI.errorBlock(state.error, 'AdminSharafParliament.load');
    } else if (state.items.length === 0) {
      bodyHtml = AdminUI.emptyBlock(
        'بسته سیاستی با این مشخصات یافت نشد',
        'برای تدوین بسته جدید از مشارکت‌های تأییدشده، دکمه «تدوین بسته سیاستی جدید» را بزنید.'
      );
    } else {
      bodyHtml = `
        <div style="overflow-x:auto">
          <table class="tbl">
            <thead>
              <tr>
                <th>بسته سیاستی و کد مرجع</th>
                <th>مسئله و کمیسیون تخصصی</th>
                <th>مشارکت‌ها</th>
                <th>وضعیت پرونده</th>
                <th>پرسش / بازخورد مجلس</th>
                <th>آخرین بروزرسانی</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${state.items.map((item) => {
                const digestUrl = resolveBackendUrl('/api/sharaf/parliament/digest/' + encodeURIComponent(item.issue_id) + '.pdf');
                return `
                  <tr>
                    <td>
                      <div style="display:flex;align-items:center;gap:6px;flex-wrap:wrap;margin-bottom:4px">
                        <span class="chip chip-blue" dir="ltr">${AdminUI.esc(item.packet_ref)}</span>
                      </div>
                      <b>${AdminUI.esc(item.title_fa)}</b>
                      <div style="font-size:11.5px;color:var(--text-3);margin-top:2px">${AdminUI.esc(truncate(item.summary_fa, 90))}</div>
                    </td>
                    <td>
                      <b>${AdminUI.esc(item.issue_title || item.issue_id)}</b>
                      <div style="font-size:11.5px;color:var(--text-2)">${AdminUI.esc(item.commission_name || '—')}</div>
                    </td>
                    <td>
                      <span class="chip chip-teal">${AdminUI.toFa(item.included_count || 0)} مشارکت</span>
                    </td>
                    <td>${statusChip(item.status)}</td>
                    <td>
                      <div style="display:flex;gap:4px;flex-wrap:wrap;margin-bottom:4px">
                        ${item.mp_question_text ? '<span class="chip chip-amber">پرسش دارد</span>' : '<span class="chip chip-neutral">بدون پرسش</span>'}
                        ${item.mp_feedback_text ? '<span class="chip chip-green">بازخورد دارد</span>' : '<span class="chip chip-neutral">بدون بازخورد</span>'}
                      </div>
                      ${(item.mp_feedback_text || item.mp_question_text)
                        ? `<div style="font-size:11px;color:var(--text-3)">${AdminUI.esc(truncate(item.mp_feedback_text || item.mp_question_text, 60))}</div>`
                        : ''}
                    </td>
                    <td>${formatDate(item.updated_at || item.created_at)}</td>
                    <td>
                      <div style="display:flex;gap:6px;flex-wrap:wrap">
                        <button type="button" class="btn btn-sm btn-primary" onclick="AdminSharafParliament.openDetail('${AdminUI.esc(item.id)}')">مدیریت بسته</button>
                        <a class="btn btn-sm" href="${AdminUI.esc(digestUrl)}" target="_blank" rel="noopener">PDF</a>
                        <button type="button" class="btn btn-sm btn-ghost-danger"
                          onclick="AdminSharafParliament.confirmDelete('${AdminUI.esc(item.id)}', '${AdminUI.esc(item.packet_ref)}')">حذف</button>
                      </div>
                    </td>
                  </tr>
                `;
              }).join('')}
            </tbody>
          </table>
        </div>
        ${renderPager()}
      `;
    }

    return `
      ${renderStats()}
      <div class="panel">
        <div class="panel-head">
          <b>بسته‌های سیاستی و پل مجلس پارلینک شرف</b>
          <span class="spacer"></span>
          <button type="button" class="btn btn-primary" onclick="AdminSharafParliament.openCompileModal()">+ تدوین بسته سیاستی جدید</button>
        </div>
        <div class="panel-body">
          ${renderStatusTabs()}
          <div class="toolbar" style="margin-bottom:14px">
            <div class="filter-field grow">
              <span class="filter-label">جستجو</span>
              <div class="search">
                <input id="spSearchInput" value="${AdminUI.esc(f.q)}" placeholder="کد مرجع، عنوان بسته، خلاصه، پرسش یا بازخورد…"
                  oninput="AdminSharafParliament.setFilter('q', this.value)">
              </div>
            </div>
            ${AdminUI.filterField('مسئله راهبردی', `
              <select class="select" onchange="AdminSharafParliament.setFilter('issue_id', this.value)">
                <option value="">همه مسائل (${AdminUI.toFa(issues.length)})</option>
                ${issueOpts}
              </select>
            `)}
            ${AdminUI.filterField('وضعیت بسته', `
              <select class="select" onchange="AdminSharafParliament.setFilter('status', this.value)">
                <option value="">همه وضعیت‌ها</option>
                ${statusOpts}
              </select>
            `)}
            <button type="button" class="btn btn-sm" style="align-self:flex-end" onclick="AdminSharafParliament.resetFilters()">بازنشانی</button>
          </div>
          ${bodyHtml}
        </div>
      </div>
    `;
  }

  function renderCandidatesList() {
    const wrap = document.getElementById('spCandidatesWrap');
    if (!wrap) return;
    if (state.compile.loading) {
      wrap.innerHTML = AdminUI.loadingBlock('در حال دریافت مشارکت‌های تأییدشده این مسئله…');
      return;
    }
    if (state.compile.error) {
      wrap.innerHTML = `<div class="empty"><b>خطا</b>${AdminUI.esc(state.compile.error)}</div>`;
      return;
    }
    const rows = state.compile.candidates || [];
    if (!rows.length) {
      wrap.innerHTML = AdminUI.emptyBlock(
        'مشارکت تأییدشده‌ای برای این مسئله نیست',
        'ابتدا در بخش «پژوهش‌ها و ارسال‌های شبکه»، گزارش‌ها و پژوهش‌های مرتبط را تأیید (approved) کنید.'
      );
      return;
    }

    wrap.innerHTML = `
      <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:8px">
        <span class="chip chip-teal" id="spSelectedBadge">انتخاب‌شده: ${AdminUI.toFa(rows.filter((r) => r.status === 'approved').length)}</span>
        <span class="spacer"></span>
        <button type="button" class="btn btn-sm" onclick="AdminSharafParliament.toggleAllCandidates('approved')">فقط تأییدشده‌های جدید</button>
        <button type="button" class="btn btn-sm" onclick="AdminSharafParliament.toggleAllCandidates('all')">انتخاب همه</button>
        <button type="button" class="btn btn-sm" onclick="AdminSharafParliament.toggleAllCandidates('none')">لغو همه</button>
      </div>
      <div style="max-height:260px;overflow-y:auto;border:1px solid var(--border);border-radius:12px;padding:8px;display:flex;flex-direction:column;gap:8px;background:var(--bg)">
        ${rows.map((c) => {
          const checked = c.status === 'approved' ? 'checked' : '';
          return `
            <label style="display:flex;align-items:flex-start;gap:10px;padding:8px 10px;border-radius:10px;background:#fff;border:1px solid var(--border);cursor:pointer">
              <input type="checkbox" name="spCandidate" value="${AdminUI.esc(c.id)}" ${checked}
                onchange="AdminSharafParliament.updateSelectedCount()" style="margin-top:4px">
              <div style="flex:1;min-width:0">
                <div style="display:flex;align-items:center;gap:6px;flex-wrap:wrap">
                  <b>${AdminUI.esc(c.title)}</b>
                  <span class="chip chip-neutral">${AdminUI.esc(KIND_LABELS[c.kind] || c.kind)}</span>
                  ${c.status === 'approved'
                    ? '<span class="chip chip-green">آماده بسته (approved)</span>'
                    : '<span class="chip chip-blue">در بسته قبلی (packet_ready)</span>'}
                </div>
                <div style="font-size:11.5px;color:var(--text-2);margin-top:3px">
                  نویسنده: ${AdminUI.esc(c.author_name || '—')} (${AdminUI.esc(c.author_org || '—')}) · نسخه ${AdminUI.toFa(c.version || 1)}
                </div>
              </div>
            </label>
          `;
        }).join('')}
      </div>
    `;
    updateSelectedCount();
  }

  function updateSelectedCount() {
    const count = document.querySelectorAll('input[name="spCandidate"]:checked').length;
    const badge = document.getElementById('spSelectedBadge');
    if (badge) badge.textContent = `انتخاب‌شده: ${AdminUI.toFa(count)}`;
  }

  function toggleAllCandidates(mode) {
    const boxes = document.querySelectorAll('input[name="spCandidate"]');
    const byId = {};
    (state.compile.candidates || []).forEach((c) => {
      byId[c.id] = c.status;
    });
    boxes.forEach((box) => {
      if (mode === 'all') box.checked = true;
      else if (mode === 'none') box.checked = false;
      else if (mode === 'approved') box.checked = byId[box.value] === 'approved';
    });
    updateSelectedCount();
  }

  async function loadCandidatesForIssue(issueId) {
    state.compile.issueId = issueId;
    state.compile.loading = true;
    state.compile.error = null;
    renderCandidatesList();
    try {
      const data = await AdminApi.get('/api/admin/sharaf/parliament/candidates', { issue_id: issueId });
      state.compile.candidates = data.candidates || [];
    } catch (e) {
      state.compile.error = e.message || 'خطا در دریافت کاندیدها';
      state.compile.candidates = [];
    } finally {
      state.compile.loading = false;
      renderCandidatesList();
    }
  }

  function onCompileIssueChange(issueId) {
    if (!issueId) {
      state.compile.candidates = [];
      state.compile.issueId = '';
      renderCandidatesList();
      return;
    }
    loadCandidatesForIssue(issueId);
  }

  async function openCompileModal() {
    if (!state.overview?.issues?.length) {
      await load(state.page);
    }
    const issues = state.overview?.issues || [];
    if (!issues.length) {
      AdminUI.toast('هیچ مسئله راهبردی برای تدوین بسته یافت نشد.');
      return;
    }
    const defaultIssueId = state.filters.issue_id || issues[0].id;
    const issueOpts = issues.map((iss) =>
      `<option value="${AdminUI.esc(iss.id)}" ${iss.id === defaultIssueId ? 'selected' : ''}>${AdminUI.esc(iss.title_fa || iss.title || iss.id)} (${AdminUI.esc(iss.commission_name || 'کمیسیون')})</option>`
    ).join('');

    AdminUI.openModal(`
      <div class="modal-head">
        <b>تدوین بسته سیاستی جدید و ارسال به مجلس</b>
        <button type="button" class="x" onclick="AdminUI.closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div class="form-grid">
          <div class="field">
            <label>مسئله راهبردی هدف</label>
            <select id="spCompileIssue" onchange="AdminSharafParliament.onCompileIssueChange(this.value)">
              ${issueOpts}
            </select>
          </div>
          <div class="field">
            <label>وضعیت اولیه بسته</label>
            <select id="spCompileStatus">
              <option value="prepared">آماده تدوین شده (پیش‌نویس رسمی)</option>
              <option value="submitted_to_commission">ارسال مستقیم به کمیسیون مجلس</option>
            </select>
          </div>
          <div class="field span-2">
            <label>عنوان بسته سیاستی</label>
            <input id="spCompileTitle" placeholder="مثلاً: بسته سیاستی اصلاح نظام بهره‌برداری و قیمت‌گذاری آب کشاورزی">
          </div>
          <div class="field span-2">
            <label>خلاصه اجرایی و جمع‌بندی شواهد</label>
            <textarea id="spCompileSummary" rows="3" placeholder="جمع‌بندی راهکارهای پیشنهادی، برآورد اثر و محورهای قابل پیگیری کمیسیون…"></textarea>
          </div>
        </div>
        <div class="approach-card" style="margin-top:14px">
          <div class="approach-head">انتخاب مشارکت‌های تأییدشده برای گنجاندن در بسته</div>
          <div id="spCandidatesWrap"></div>
        </div>
        <div style="font-size:11.5px;color:var(--text-3);margin-top:8px">
          با تدوین بسته، وضعیت رکوردهای انتخاب‌شده به <b>packet_ready</b> تغییر یافته و نشان «پل مجلس» و امتیاز بسته سیاستی برای نویسندگانی که رکوردشان تازه وارد بسته شده ثبت می‌شود.
        </div>
      </div>
      <div class="modal-foot">
        <button type="button" class="btn" onclick="AdminUI.closeModal()">انصراف</button>
        <button type="button" id="spCompileBtn" class="btn btn-primary" onclick="AdminSharafParliament.submitCompile()">تدوین و ثبت بسته سیاستی</button>
      </div>
    `);
    const modalEl = document.getElementById('modal');
    if (modalEl) modalEl.classList.add('wide');

    loadCandidatesForIssue(defaultIssueId);
  }

  async function submitCompile() {
    const issueId = document.getElementById('spCompileIssue')?.value || '';
    const status = document.getElementById('spCompileStatus')?.value || 'prepared';
    const titleFa = (document.getElementById('spCompileTitle')?.value || '').trim();
    const summaryFa = (document.getElementById('spCompileSummary')?.value || '').trim();
    const recordIds = Array.from(document.querySelectorAll('input[name="spCandidate"]:checked')).map((el) => el.value);

    if (!issueId || !titleFa || !summaryFa) {
      AdminUI.toast('مسئله، عنوان و خلاصه بسته سیاستی را کامل کنید.');
      return;
    }
    if (!recordIds.length) {
      AdminUI.toast('حداقل یک مشارکت تأییدشده را برای گنجاندن در بسته انتخاب کنید.');
      return;
    }

    const btn = document.getElementById('spCompileBtn');
    if (btn) btn.disabled = true;
    try {
      const res = await AdminApi.post('/api/admin/sharaf/parliament/packets/compile', {
        issue_id: issueId,
        title_fa: titleFa,
        summary_fa: summaryFa,
        status,
        record_ids: recordIds,
      });
      AdminUI.closeModal();
      AdminUI.toast(`بسته سیاستی ${res.packet?.packet_ref || ''} با موفقیت تدوین شد.`);
      await load(1);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در تدوین بسته سیاستی');
    } finally {
      if (btn) btn.disabled = false;
    }
  }

  async function openDetail(packetId) {
    AdminUI.openModal(`
      <div class="modal-head">
        <b>پرونده بسته سیاستی مجلس</b>
        <button type="button" class="x" onclick="AdminUI.closeModal()">×</button>
      </div>
      <div class="modal-body">${AdminUI.loadingBlock('در حال دریافت جزئیات بسته…')}</div>
    `);
    const modalEl = document.getElementById('modal');
    if (modalEl) modalEl.classList.add('wide');

    try {
      const data = await AdminApi.get(`/api/admin/sharaf/parliament/packets/${encodeURIComponent(packetId)}`);
      const p = data.packet || {};
      const records = data.included_records || [];
      const digestUrl = resolveBackendUrl(data.digest_pdf_url || (`/api/sharaf/parliament/digest/${encodeURIComponent(p.issue_id)}.pdf`));

      const statusOpts = Object.entries(STATUS_META).map(([key, meta]) =>
        `<option value="${AdminUI.esc(key)}" ${p.status === key ? 'selected' : ''}>${AdminUI.esc(meta.label)}</option>`
      ).join('');

      const recordsHtml = records.length
        ? `
          <div style="overflow-x:auto">
            <table class="tbl">
              <thead><tr><th>عنوان مشارکت</th><th>نوع</th><th>نویسنده / نهاد</th><th>نسخه</th><th>وضعیت</th></tr></thead>
              <tbody>
                ${records.map((r) => `
                  <tr>
                    <td><b>${AdminUI.esc(r.title)}</b></td>
                    <td><span class="chip chip-neutral">${AdminUI.esc(KIND_LABELS[r.kind] || r.kind)}</span></td>
                    <td>${AdminUI.esc(r.author_name || '—')} <span style="font-size:11px;color:var(--text-3)">(${AdminUI.esc(r.author_org || '—')})</span></td>
                    <td>v${AdminUI.toFa(r.version || 1)}</td>
                    <td>${AdminUI.chip(r.status)}</td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
          </div>
        `
        : AdminUI.emptyBlock('رکوردی در این بسته ثبت نشده است');

      AdminUI.openModal(`
        <div class="modal-head">
          <b>مدیریت بسته سیاستی · <span dir="ltr">${AdminUI.esc(p.packet_ref)}</span></b>
          <button type="button" class="x" onclick="AdminUI.closeModal()">×</button>
        </div>
        <div class="modal-body">
          <div class="kv" style="margin-bottom:14px">
            <div><span>کد مرجع رسمی</span><b dir="ltr">${AdminUI.esc(p.packet_ref)}</b></div>
            <div><span>وضعیت فعلی</span><b>${statusChip(p.status)}</b></div>
            <div><span>مسئله راهبردی</span><b>${AdminUI.esc(p.issue_title || p.issue_id)}</b></div>
            <div><span>کمیسیون تخصصی</span><b>${AdminUI.esc(p.commission_name || '—')}</b></div>
            <div><span>مشارکت‌های بسته</span><b>${AdminUI.toFa(p.included_count || records.length)} رکورد</b></div>
            <div>
              <span>گزیده سیاستی PDF</span>
              <a class="btn btn-sm" href="${AdminUI.esc(digestUrl)}" target="_blank" rel="noopener">مشاهده و دانلود PDF</a>
            </div>
          </div>

          <div class="approach-card" style="margin-bottom:14px">
            <div class="approach-head">مشارکت‌های گنجاندشده در بسته (${AdminUI.toFa(records.length)})</div>
            ${recordsHtml}
          </div>

          <div class="approach-card">
            <div class="approach-head">چرخه کمیسیون، ویرایش و پرسش و بازخورد مجلس</div>
            <div class="form-grid">
              <div class="field">
                <label>عنوان بسته سیاستی</label>
                <input id="spEditTitle" value="${AdminUI.esc(p.title_fa || '')}">
              </div>
              <div class="field">
                <label>وضعیت فعلی در چرخه مجلس</label>
                <select id="spEditStatus">${statusOpts}</select>
              </div>
              <div class="field span-2">
                <label>خلاصه سیاستی بسته</label>
                <textarea id="spEditSummary" rows="3">${AdminUI.esc(p.summary_fa || '')}</textarea>
              </div>
              <div class="field span-2">
                <label>پرسش / درخواست استعلام از دفتر نماینده یا کمیسیون</label>
                <textarea id="spEditQuestion" rows="2" placeholder="اگر نماینده یا کمیسیون پرسش یا ابهامی درباره این بسته ثبت کرده، اینجا بنویسید…">${AdminUI.esc(p.mp_question_text || '')}</textarea>
              </div>
              <div class="field span-2">
                <label>بازخورد رسمی کمیسیون و نتیجه بررسی (قابل نمایش در اپلیکیشن)</label>
                <textarea id="spEditFeedback" rows="3" placeholder="جمع‌بندی رسمی کمیسیون، بندهای مورد پذیرش یا ارجاعات بعدی…">${AdminUI.esc(p.mp_feedback_text || '')}</textarea>
                <label style="display:inline-flex;align-items:center;gap:6px;font-size:12px;margin-top:8px;cursor:pointer">
                  <input type="checkbox" id="spFeedbackIncorporate" ${p.status === 'incorporated' ? 'checked' : ''}>
                  هنگام «ثبت رسمی بازخورد کمیسیون»، وضعیت به «لحاظ‌شده در مصوبه» ارتقا یابد
                </label>
              </div>
            </div>
          </div>
        </div>
        <div class="modal-foot" style="justify-content:space-between;flex-wrap:wrap;gap:8px">
          <button type="button" class="btn btn-ghost-danger"
            onclick="AdminSharafParliament.confirmDelete('${AdminUI.esc(p.id)}', '${AdminUI.esc(p.packet_ref)}')">حذف بسته</button>
          <div style="display:flex;gap:8px;flex-wrap:wrap">
            <button type="button" class="btn" onclick="AdminUI.closeModal()">بستن</button>
            <button type="button" class="btn" onclick="AdminSharafParliament.submitFeedback('${AdminUI.esc(p.id)}')">ثبت رسمی بازخورد کمیسیون</button>
            <button type="button" class="btn btn-primary" onclick="AdminSharafParliament.savePacket('${AdminUI.esc(p.id)}')">ذخیره تغییرات</button>
          </div>
        </div>
      `);
      const modalEl2 = document.getElementById('modal');
      if (modalEl2) modalEl2.classList.add('wide');
    } catch (e) {
      AdminUI.openModal(`
        <div class="modal-head"><b>خطا</b><button type="button" class="x" onclick="AdminUI.closeModal()">×</button></div>
        <div class="modal-body">${AdminUI.errorBlock(e.message || 'خطا در دریافت اطلاعات بسته')}</div>
      `);
    }
  }

  async function savePacket(packetId) {
    const titleFa = (document.getElementById('spEditTitle')?.value || '').trim();
    const summaryFa = (document.getElementById('spEditSummary')?.value || '').trim();
    const status = document.getElementById('spEditStatus')?.value || 'prepared';
    const mpQuestionText = (document.getElementById('spEditQuestion')?.value || '').trim();
    const mpFeedbackText = (document.getElementById('spEditFeedback')?.value || '').trim();

    if (!titleFa || !summaryFa) {
      AdminUI.toast('عنوان و خلاصه بسته سیاستی نمی‌تواند خالی باشد.');
      return;
    }

    try {
      await AdminApi.put(`/api/admin/sharaf/parliament/packets/${encodeURIComponent(packetId)}`, {
        title_fa: titleFa,
        summary_fa: summaryFa,
        status,
        mp_question_text: mpQuestionText,
        mp_feedback_text: mpFeedbackText,
      });
      AdminUI.toast('تغییرات بسته سیاستی ذخیره شد.');
      AdminUI.closeModal();
      await load(state.page);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در ذخیره تغییرات بسته');
    }
  }

  async function submitFeedback(packetId) {
    const mpFeedbackText = (document.getElementById('spEditFeedback')?.value || '').trim();
    const incorporate = Boolean(document.getElementById('spFeedbackIncorporate')?.checked);

    if (!mpFeedbackText) {
      AdminUI.toast('ابتدا متن بازخورد کمیسیون را وارد کنید.');
      return;
    }

    try {
      await AdminApi.post(`/api/admin/sharaf/parliament/packets/${encodeURIComponent(packetId)}/feedback`, {
        mp_feedback_text: mpFeedbackText,
        status: incorporate ? 'incorporated' : '',
      });
      AdminUI.toast(incorporate ? 'بازخورد ثبت و وضعیت به «لحاظ‌شده در مصوبه» تغییر کرد.' : 'بازخورد رسمی کمیسیون ثبت شد.');
      AdminUI.closeModal();
      await load(state.page);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در ثبت بازخورد کمیسیون');
    }
  }

  async function confirmDelete(packetId, packetRef) {
    const ok = AdminUI.confirmAction(`بسته سیاستی ${packetRef || packetId} حذف شود؟ مشارکت‌های منحصربه‌فرد این بسته به وضعیت «تأییدشده (approved)» برگردانده می‌شوند.`);
    if (!ok) return;
    try {
      await AdminApi.del(`/api/admin/sharaf/parliament/packets/${encodeURIComponent(packetId)}`);
      AdminUI.closeModal();
      AdminUI.toast('بسته سیاستی حذف شد.');
      await load(state.page);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در حذف بسته سیاستی');
    }
  }

  function onShown() {
    load(1);
  }

  global.AdminSharafParliament = {
    render,
    onShown,
    load,
    setFilter,
    resetFilters,
    openCompileModal,
    onCompileIssueChange,
    toggleAllCandidates,
    updateSelectedCount,
    submitCompile,
    openDetail,
    savePacket,
    submitFeedback,
    confirmDelete,
  };
})(window);
