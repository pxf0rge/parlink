/* ماژول مدیریت پژوهش‌ها، ارسال‌های تخصصی و درخواست‌های همکاری/شتاب‌دهی پارلینک شرف در پنل ادمین */
(function (global) {
  'use strict';

  const KIND_LABELS = {
    research: 'معرفی پژوهش',
    pilot: 'پیشنهاد اجرای آزمایشی',
    lesson: 'تجربه اجرایی',
    field: 'گزارش میدانی',
    question: 'پرسش رسانه‌ای',
    support: 'درخواست همکاری یا شتاب‌دهی',
    output: 'نتیجه همکاری',
    issue: 'پیشنهاد مسئله جدید',
    assignment: 'فعالیت دانشجویی',
    mission: 'مأموریت دانش‌آموزی',
  };

  const state = {
    items: [],
    issues: [],
    overview: null,
    page: 1,
    totalPages: 1,
    total: 0,
    loading: false,
    error: null,
    filters: {
      q: '',
      kind: '',
      status: '',
      issue_id: '',
      page: 1,
    },
  };

  function statusChip(st) {
    switch (String(st || '')) {
      case 'draft':
        return '<span class="chip chip-neutral">پیش‌نویس · ارسال‌نشده</span>';
      case 'submitted':
        return '<span class="chip chip-amber">ارسال‌شده (منتظر بررسی)</span>';
      case 'reviewing':
        return '<span class="chip chip-blue">در حال بررسی</span>';
      case 'revise_requested':
        return '<span class="chip chip-red">نیازمند اصلاح</span>';
      case 'approved':
        return '<span class="chip chip-green">تأیید‌شده</span>';
      case 'packet_ready':
        return '<span class="chip chip-teal">در بسته مجلس</span>';
      case 'archived':
        return '<span class="chip chip-neutral">بایگانی‌شده</span>';
      default:
        return `<span class="chip chip-neutral">${AdminUI.esc(st || '—')}</span>`;
    }
  }

  function resolveUrl(u) {
    const raw = String(u || '').trim();
    if (!raw) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    try {
      const origin = new URL(AdminApi.getApiBase(), window.location.origin).origin;
      return origin + (raw.startsWith('/') ? raw : '/' + raw);
    } catch {
      return raw;
    }
  }

  function refresh() {
    if (global.rerender) global.rerender();
  }

  async function load() {
    state.loading = true;
    state.error = null;
    refresh();
    try {
      const data = await AdminApi.get('/api/admin/sharaf/submissions', state.filters);
      state.items = data.items || [];
      state.issues = data.issues || [];
      state.overview = data.overview || null;
      state.page = data.page || 1;
      state.totalPages = data.totalPages || 1;
      state.total = data.total || 0;
    } catch (e) {
      state.error = e.message || 'خطا در دریافت ارسال‌های شبکه';
    } finally {
      state.loading = false;
      refresh();
    }
  }

  let _timer = null;
  function setFilter(k, v) {
    state.filters[k] = v;
    state.filters.page = 1;
    if (k === 'q') {
      clearTimeout(_timer);
      _timer = setTimeout(() => load(), 300);
    } else {
      load();
    }
  }

  function setPage(p) {
    state.filters.page = p;
    load();
  }

  function render() {
    const ov = state.overview || {};
    const f = state.filters;
    const issueOpts = state.issues.map((i) =>
      `<option value="${AdminUI.esc(i.id)}" ${f.issue_id === i.id ? 'selected' : ''}>${AdminUI.esc(i.title_fa)}</option>`
    ).join('');
    const kindOpts = Object.entries(KIND_LABELS).map(([k, lbl]) =>
      `<option value="${AdminUI.esc(k)}" ${f.kind === k ? 'selected' : ''}>${AdminUI.esc(lbl)}</option>`
    ).join('');

    const rowsHtml = state.loading
      ? AdminUI.loadingBlock('در حال بارگذاری ارسال‌ها…')
      : state.error
      ? AdminUI.errorBlock(state.error, 'AdminSharafSubmissions.load')
      : !state.items.length
      ? AdminUI.emptyBlock('ارسالی یافت نشد', 'مشارکت‌ها و درخواست‌های همکاری ثبت‌شده در اپ اینجا نمایش داده می‌شوند.')
      : `
        <div style="overflow-x:auto">
          <table class="tbl">
            <thead>
              <tr>
                <th>عنوان و نوع</th>
                <th>فرستنده</th>
                <th>مسئله مرتبط</th>
                <th>وضعیت</th>
                <th>تاریخ</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${state.items.map((it) => `
                <tr>
                  <td>
                    <div style="font-weight:800">${AdminUI.esc(it.title)}</div>
                    <div style="font-size:11.5px;color:var(--primary-dark);margin-top:2px">
                      ${AdminUI.esc(KIND_LABELS[it.kind] || it.kind)} · نسخه ${AdminUI.toFa(it.version)}
                      ${it.has_attachment ? ' · 📎 پیوست دارد' : ''}
                    </div>
                  </td>
                  <td>
                    <div style="font-weight:700">${AdminUI.esc(it.author_name)}</div>
                    <div style="font-size:11px;color:var(--text-3)" dir="ltr">${AdminUI.esc(it.author_phone || '')}</div>
                  </td>
                  <td>${AdminUI.esc(it.issue_title || it.issue_id)}</td>
                  <td>${statusChip(it.status)}</td>
                  <td style="font-size:12px;color:var(--text-3)">${AdminUI.esc(it.updated_at || it.created_at || '')}</td>
                  <td>
                    <div style="display:flex;gap:6px;flex-wrap:wrap">
                      <button type="button" class="btn btn-primary btn-sm" onclick="AdminSharafSubmissions.openDetail('${AdminUI.esc(it.id)}')">مشاهده و داوری</button>
                      <button type="button" class="btn btn-danger btn-sm" onclick="AdminSharafSubmissions.remove('${AdminUI.esc(it.id)}')">حذف</button>
                    </div>
                  </td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
        ${state.totalPages > 1 ? `
          <div class="toolbar" style="margin-top:14px;margin-bottom:0;justify-content:center">
            <div style="display:flex;gap:8px;align-items:center">
              <button type="button" class="btn btn-sm" ${state.page <= 1 ? 'disabled' : ''} onclick="AdminSharafSubmissions.setPage(${state.page - 1})">قبلی</button>
              <span class="chip chip-neutral">صفحه ${AdminUI.toFa(state.page)} از ${AdminUI.toFa(state.totalPages)} · ${AdminUI.toFa(state.total || 0)} ارسال</span>
              <button type="button" class="btn btn-sm" ${state.page >= state.totalPages ? 'disabled' : ''} onclick="AdminSharafSubmissions.setPage(${state.page + 1})">بعدی</button>
            </div>
          </div>
        ` : ''}
      `;

    const pendingCnt = Number(ov.pending ?? 0);
    return `
      <div class="stats">
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark);">📄</div>
          <div>
            <b>${AdminUI.toFa(ov.total ?? 0)}</b>
            <span>کل ارسال‌های شبکه</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:${pendingCnt > 0 ? 'var(--amber-bg)' : 'var(--bg)'};color:${pendingCnt > 0 ? 'var(--amber)' : 'var(--text-2)'};">⏳</div>
          <div>
            <b>${AdminUI.toFa(pendingCnt)}</b>
            <span>منتظر داوری</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--info-bg);color:var(--info);">🚀</div>
          <div>
            <b>${AdminUI.toFa(ov.support ?? 0)}</b>
            <span>درخواست همکاری / شتاب‌دهی</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--success-bg);color:var(--success);">✅</div>
          <div>
            <b>${AdminUI.toFa(ov.approved ?? 0)}</b>
            <span>تأیید‌شده / در بسته مجلس</span>
          </div>
        </div>
      </div>
      <div class="panel">
        <div class="panel-head">
          <b>پژوهش‌ها، گزارش‌ها و درخواست‌های همکاری شبکه</b>
          <span class="spacer"></span>
          <button type="button" class="btn btn-sm" onclick="AdminSharafSubmissions.load()">⟳ بروزرسانی</button>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            <div class="filter-field grow">
              <span class="filter-label">جستجو در ارسال‌ها</span>
              <div class="search">
                <input placeholder="عنوان، متن یا فرستنده…" value="${AdminUI.esc(f.q)}" oninput="AdminSharafSubmissions.setFilter('q', this.value)">
              </div>
            </div>
            <div class="filter-field">
              <span class="filter-label">نوع ارسال</span>
              <select class="select" onchange="AdminSharafSubmissions.setFilter('kind', this.value)"><option value="">همه انواع ارسال</option>${kindOpts}</select>
            </div>
            <div class="filter-field">
              <span class="filter-label">مسئله مرتبط</span>
              <select class="select" onchange="AdminSharafSubmissions.setFilter('issue_id', this.value)"><option value="">همه مسائل</option>${issueOpts}</select>
            </div>
            <div class="filter-field">
              <span class="filter-label">وضعیت داوری</span>
              <select class="select" onchange="AdminSharafSubmissions.setFilter('status', this.value)">
                <option value="" ${f.status === '' ? 'selected' : ''}>همه وضعیت‌ها</option>
                <option value="submitted" ${f.status === 'submitted' ? 'selected' : ''}>منتظر بررسی</option>
                <option value="reviewing" ${f.status === 'reviewing' ? 'selected' : ''}>در حال بررسی</option>
                <option value="revise_requested" ${f.status === 'revise_requested' ? 'selected' : ''}>نیازمند اصلاح</option>
                <option value="approved" ${f.status === 'approved' ? 'selected' : ''}>تأیید‌شده</option>
                <option value="draft" ${f.status === 'draft' ? 'selected' : ''}>پیش‌نویس</option>
              </select>
            </div>
          </div>
          ${rowsHtml}
        </div>
      </div>
    `;
  }

  async function openDetail(recordId) {
    try {
      const data = await AdminApi.get('/api/admin/sharaf/submissions/' + encodeURIComponent(recordId));
      const r = data.record || {};
      const fields = r.fields_data || {};
      const feedbacks = data.feedbacks || [];
      const attachUrl = resolveUrl(r.attachment_url);
      const isDraft = r.status === 'draft';

      const ignoreKeys = new Set(['attachment_url', 'attachment_name', 'attachment_size', 'student_task_id', 'proposal_mode']);
      const fieldsHtml = Object.entries(fields)
        .filter(([k, v]) => !ignoreKeys.has(k) && v !== null && String(v).trim() !== '')
        .map(([k, v]) => `
          <div class="approach-card">
            <div class="approach-head">${AdminUI.esc(k)}</div>
            <div style="white-space:pre-wrap;font-size:13px">${AdminUI.esc(String(v))}</div>
          </div>
        `).join('');

      AdminUI.openModal(`
        <div class="modal-head">
          <h3>بررسی ارسال: ${AdminUI.esc(KIND_LABELS[r.kind] || r.kind || '')}</h3>
          <button class="modal-close" onclick="AdminUI.closeModal()">×</button>
        </div>
        <div class="modal-body">
          <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;margin-bottom:10px">
            <b>${AdminUI.esc(r.title)}</b>
            ${statusChip(r.status)}
          </div>
          <dl class="kv" style="margin-bottom:14px">
            <dt>فرستنده</dt><dd>${AdminUI.esc(r.author_name || '')} (${AdminUI.esc(r.author_role || '')})</dd>
            <dt>مسئله</dt><dd>${AdminUI.esc(r.issue_title || r.issue_id || '')}</dd>
            <dt>نسخه</dt><dd>${AdminUI.toFa(r.version || 1)}</dd>
          </dl>
          ${fieldsHtml}
          ${attachUrl ? `
            <div class="approach-card">
              <div class="approach-head">فایل پیوست</div>
              <a href="${AdminUI.esc(attachUrl)}" target="_blank" rel="noopener">${AdminUI.esc(r.attachment_name || 'مشاهده / دانلود فایل پیوست')}</a>
            </div>
          ` : ''}
          ${feedbacks.length ? `
            <div style="margin-bottom:14px">
              <b style="font-size:13px;display:block;margin-bottom:6px">بازخوردهای قبلی</b>
              ${feedbacks.map((fb) => `
                <div class="approach-card">
                  <div class="approach-head">${AdminUI.esc(fb.author_name || fb.reviewer_role || 'مدیر')} · ${AdminUI.esc(fb.decision || '')}</div>
                  <div style="font-size:12.5px">${AdminUI.esc(fb.feedback_text || '')}</div>
                </div>
              `).join('')}
            </div>
          ` : ''}

          ${isDraft ? '<div class="empty"><p>این مورد هنوز «پیش‌نویس» است و ارسال نهایی نشده است.</p></div>' : `
            <div class="form-grid" style="margin-top:12px">
              <div class="field span-2">
                <label>نتیجه بررسی <em>*</em></label>
                <select id="subDecision">
                  <option value="approved">تأیید نهایی (+۲۰ امتیاز به مشارکت‌کننده)</option>
                  <option value="revision_requested">درخواست اصلاح و ارسال مجدد</option>
                  <option value="reviewing">در حال بررسی</option>
                  <option value="archived">بایگانی</option>
                </select>
              </div>
              <div class="field span-2">
                <label>متن بازخورد برای فرستنده</label>
                <textarea id="subFeedback" placeholder="توضیحات یا نکات اصلاحی خود را بنویسید…"></textarea>
              </div>
            </div>
          `}
        </div>
        <div class="modal-foot">
          <button class="btn btn-ghost" onclick="AdminUI.closeModal()">بستن</button>
          ${isDraft ? '' : `<button class="btn btn-primary" onclick="AdminSharafSubmissions.submitReview('${AdminUI.esc(r.id)}')">ثبت نتیجه بررسی</button>`}
        </div>
      `);
    } catch (e) {
      toast(e.message || 'خطا در دریافت جزئیات ارسال');
    }
  }

  async function submitReview(recordId) {
    const decision = document.getElementById('subDecision')?.value || 'reviewing';
    const feedback_text = document.getElementById('subFeedback')?.value?.trim() || '';
    try {
      await AdminApi.post('/api/admin/sharaf/submissions/' + encodeURIComponent(recordId) + '/review', {
        decision,
        feedback_text,
      });
      toast('نتیجه بررسی با موفقیت ثبت شد');
      AdminUI.closeModal();
      load();
    } catch (e) {
      toast(e.message || 'خطا در ثبت بررسی');
    }
  }

  async function remove(recordId) {
    if (!confirm('حذف این رکورد؟')) return;
    try {
      await AdminApi.del('/api/admin/sharaf/submissions/' + encodeURIComponent(recordId));
      toast('ارسال حذف شد');
      load();
    } catch (e) {
      toast(e.message || 'خطا در حذف ارسال');
    }
  }

  global.AdminSharafSubmissions = {
    render,
    onShown: load,
    load,
    setFilter,
    setPage,
    openDetail,
    submitReview,
    remove,
  };
})(window);
