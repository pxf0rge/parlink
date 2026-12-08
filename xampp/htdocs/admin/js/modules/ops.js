/* ممیزی · امنیت — فاز ۵ */
(function (global) {
  'use strict';

  const SHARAF_ACTION_LABELS = {
    'sharaf.student_task.create': 'ایجاد فعالیت دانشجویی شرف',
    'sharaf.student_task.update': 'ویرایش فعالیت دانشجویی شرف',
    'sharaf.student_task.toggle': 'تغییر وضعیت فعالیت دانشجویی',
    'sharaf.student_task.delete': 'حذف فعالیت دانشجویی',
    'sharaf.student_submission.review': 'داوری ارسال دانشجویی شرف',
    'sharaf.student_submission.delete': 'حذف ارسال دانشجویی شرف',
    'sharaf.issue.create': 'ایجاد مسئله راهبردی شرف',
    'sharaf.issue.update': 'ویرایش مسئله راهبردی شرف',
    'sharaf.issue.toggle': 'تغییر وضعیت مسئله راهبردی',
    'sharaf.issue.delete': 'حذف مسئله راهبردی',
    'sharaf.workgroup.create': 'ایجاد کارگروه تخصصی شرف',
    'sharaf.workgroup.delete': 'حذف کارگروه تخصصی شرف',
    'sharaf.collaboration.decide': 'تعیین تکلیف درخواست همکاری کارگروه',
    'sharaf.invitation.create': 'ایجاد دعوت‌نامه همکاری شرف',
    'sharaf.invitation.update': 'ویرایش دعوت‌نامه همکاری شرف',
    'sharaf.invitation.toggle': 'تغییر وضعیت دعوت‌نامه همکاری',
    'sharaf.invitation.delete': 'حذف دعوت‌نامه همکاری',
    'sharaf.submission.review': 'داوری پژوهش / گزارش شبکه شرف',
    'sharaf.submission.delete': 'حذف پژوهش / گزارش شبکه شرف',
    'sharaf.member.update': 'ویرایش نقش / مشخصات عضو شرف',
    'sharaf.member.toggle': 'فعال / غیرفعال‌سازی عضو شرف',
    'sharaf.member.badge.award': 'اعطای نشان به عضو شرف',
    'sharaf.member.badge.revoke': 'لغو نشان عضو شرف',
    'sharaf.member.points.adjust': 'تنظیم دستی امتیاز عضو شرف',
    'sharaf.parliament.compile': 'تدوین بسته سیاستی مجلس',
    'sharaf.parliament.update': 'ویرایش بسته سیاستی مجلس',
    'sharaf.parliament.feedback': 'ثبت بازخورد رسمی کمیسیون روی بسته',
    'sharaf.parliament.delete': 'حذف بسته سیاستی مجلس',
    'sharaf.school_observation.create': 'ایجاد موقعیت کاوش دانش‌آموزی',
    'sharaf.school_observation.update': 'ویرایش موقعیت کاوش دانش‌آموزی',
    'sharaf.school_observation.toggle': 'تغییر وضعیت موقعیت کاوش',
    'sharaf.school_observation.delete': 'حذف موقعیت کاوش دانش‌آموزی',
    'sharaf.school_mission.review': 'ثبت بازخورد مربی / داوری مأموریت دانش‌آموزی',
    'sharaf.school_mission.delete': 'حذف مأموریت دانش‌آموزی',
    'sharaf.event.create': 'ایجاد رویداد / نشست خانه شرف',
    'sharaf.event.update': 'ویرایش رویداد / نشست خانه شرف',
    'sharaf.event.toggle': 'تغییر وضعیت رویداد خانه شرف',
    'sharaf.event.delete': 'حذف رویداد خانه شرف',
    'sharaf.presskit.save': 'ویرایش بسته رسانه‌ای و استماع مسئله',
    'sharaf.presskit.reset': 'بازگردانی بسته رسانه‌ای به حالت خودکار',
    'sharaf.workspace_message.post': 'انتشار اعلان دبیرخانه در میز کار',
    'sharaf.workspace_message.delete': 'حذف پیام میز کار مسئله',
  };

  function actionLabel(action) {
    return SHARAF_ACTION_LABELS[action] || '';
  }

  const audit = {
    page: 1, action: '', targetType: '', scope: '', q: '', from: '', to: '',
    data: null, loading: false, error: null, total: 0, totalPages: 1,
    async load(page) {
      if (page) this.page = page;
      this.loading = true; this.error = null; global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.page), perPage: '30' });
        if (this.action) qs.set('action', this.action);
        if (this.targetType) qs.set('targetType', this.targetType);
        if (this.scope) qs.set('scope', this.scope);
        if (this.q) qs.set('q', this.q);
        if (this.from) qs.set('from', this.from);
        if (this.to) qs.set('to', this.to);
        this.data = await AdminApi.get('/api/admin/audit-logs?' + qs.toString());
        this.page = this.data.page; this.total = this.data.total; this.totalPages = this.data.totalPages;
      } catch (e) { this.error = e.message; this.data = null; }
      finally { this.loading = false; global.rerender(); }
    },
    reload(p) { return this.load(p || this.page); },
    setScope(s) { this.scope = s || ''; this.load(1); },
    onShown() { if (!this.data && !this.loading) this.load(1); },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminAudit.reload');
      const items = this.data?.items || [];
      const actionOpts = this.data?.filters?.actions || [];
      const typeOpts = this.data?.filters?.targetTypes || [];
      const totalPages = this.totalPages || 1;
      return `
      <div class="panel">
        <div class="panel-head"><b>ردپای اقدامات حساس</b><span class="spacer"></span>
          <div style="display:flex;gap:6px;align-items:center">
            <button type="button" class="sharaf-tab ${this.scope === '' ? 'active' : ''}" style="padding:5px 10px;font-size:12px" onclick="AdminAudit.setScope('')">همه ماژول‌ها</button>
            <button type="button" class="sharaf-tab ${this.scope === 'sharaf' ? 'active' : ''}" style="padding:5px 10px;font-size:12px" onclick="AdminAudit.setScope('sharaf')">فقط اقدامات پارلینک شرف</button>
          </div>
          <span class="chip chip-neutral">${AdminUI.toFa(this.total)} رویداد</span>
          <button class="btn btn-sm" onclick="AdminAudit.reload()">بازنشانی</button>
        </div>
        <div class="panel-body">
          <div class="toolbar" style="flex-wrap:wrap">
            ${AdminUI.filterField('جستجو', `<div class="search"><span style="color:var(--text-3)">⌕</span>
              <input id="auditSearchInput" placeholder="جستجو در اکشن، هدف، مدیر…" value="${AdminUI.esc(this.q)}"
                oninput="AdminAudit.q=this.value"
                onkeydown="if(event.key==='Enter'){AdminAudit.q=this.value;AdminAudit.reload(1)}"></div>`)}
            <button class="btn btn-sm" style="align-self:flex-end" onclick="AdminAudit.reload(1)">جستجو</button>
            ${AdminUI.filterField('اکشن', `<select class="select" onchange="AdminAudit.action=this.value;AdminAudit.reload(1)">
              <option value="">همه اکشن‌ها</option>
              ${actionOpts.map((a) => `<option value="${AdminUI.esc(a)}" ${this.action===a?'selected':''}>${AdminUI.esc(a)}</option>`).join('')}
            </select>`)}
            ${AdminUI.filterField('هدف', `<select class="select" onchange="AdminAudit.targetType=this.value;AdminAudit.reload(1)">
              <option value="">همه اهداف</option>
              ${typeOpts.map((t) => `<option value="${AdminUI.esc(t)}" ${this.targetType===t?'selected':''}>${AdminUI.esc(t)}</option>`).join('')}
            </select>`)}
            ${AdminUI.filterField('از تاریخ', `<input class="input" type="date" value="${AdminUI.esc(this.from)}"
              onchange="AdminAudit.from=this.value;AdminAudit.reload(1)">`)}
            ${AdminUI.filterField('تا تاریخ', `<input class="input" type="date" value="${AdminUI.esc(this.to)}"
              onchange="AdminAudit.to=this.value;AdminAudit.reload(1)">`)}
          </div>
          ${items.length === 0 ? AdminUI.emptyBlock('رویدادی ثبت نشده') : `
          <table class="tbl">
            <thead><tr><th>زمان</th><th>مدیر</th><th>اکشن</th><th>هدف</th><th>IP</th><th></th></tr></thead>
            <tbody>
              ${items.map((row) => {
                const lbl = actionLabel(row.action);
                return `
                <tr>
                  <td style="white-space:nowrap;font-size:12px" dir="ltr">${AdminUI.esc(row.createdAt || '')}</td>
                  <td>
                    <b>${AdminUI.esc(row.actorName || '—')}</b>
                    <div style="font-size:11px;color:var(--text-3)" dir="ltr">${AdminUI.esc(row.actorPhone || '')}</div>
                  </td>
                  <td>
                    ${lbl ? `<div><b>${AdminUI.esc(lbl)}</b></div>` : ''}
                    <code style="font-size:11px;color:${String(row.action || '').startsWith('sharaf.') ? 'var(--primary-dark)' : 'var(--text-2)'}">${AdminUI.esc(row.action)}</code>
                  </td>
                  <td style="font-size:12px">${AdminUI.esc(row.targetType)}${row.targetId != null ? ' #' + AdminUI.toFa(row.targetId) : ''}</td>
                  <td dir="ltr" style="font-size:11px;color:var(--text-3)">${AdminUI.esc(row.ip || '—')}</td>
                  <td><button class="btn btn-sm" onclick="AdminAudit.detail(${row.id})">جزئیات</button></td>
                </tr>`;
              }).join('')}
            </tbody>
          </table>
          <div class="toolbar" style="margin-top:12px">
            <button class="btn btn-sm" ${this.page <= 1 ? 'disabled' : ''} onclick="AdminAudit.reload(${this.page - 1})">قبلی</button>
            <span class="chip chip-neutral">صفحه ${AdminUI.toFa(this.page)} از ${AdminUI.toFa(totalPages)}</span>
            <button class="btn btn-sm" ${this.page >= totalPages ? 'disabled' : ''} onclick="AdminAudit.reload(${this.page + 1})">بعدی</button>
          </div>`}
        </div>
      </div>`;
    },
    detail(id) {
      const row = (this.data?.items || []).find((r) => r.id === id);
      if (!row) return;
      const lbl = actionLabel(row.action);
      const meta = row.meta ? JSON.stringify(row.meta, null, 2) : '—';
      openModal(`
        <div class="modal-head"><b>جزئیات ممیزی</b><button class="x" onclick="closeModal()">×</button></div>
        <div class="modal-body">
          <dl class="kv">
            <dt>اکشن</dt><dd>${lbl ? `<b>${AdminUI.esc(lbl)}</b> · ` : ''}<code>${AdminUI.esc(row.action)}</code></dd>
            <dt>هدف</dt><dd>${AdminUI.esc(row.targetType)}${row.targetId != null ? ' #' + AdminUI.toFa(row.targetId) : ''}</dd>
            <dt>زمان</dt><dd dir="ltr">${AdminUI.esc(row.createdAt || '—')}</dd>
            <dt>مدیر</dt><dd>${AdminUI.esc(row.actorName || '—')}</dd>
            <dt>IP</dt><dd dir="ltr">${AdminUI.esc(row.ip || '—')}</dd>
            <dt>meta</dt><dd><pre style="white-space:pre-wrap;font-size:12px;background:var(--bg);padding:10px;border-radius:10px;border:1px solid var(--border)">${AdminUI.esc(meta)}</pre></dd>
          </dl>
        </div>
        <div class="modal-foot"><button class="btn" onclick="closeModal()">بستن</button></div>`);
    },
  };

  const security = {
    data: null, loading: false, error: null,
    async load() {
      this.loading = true; this.error = null; global.rerender();
      try { this.data = await AdminApi.get('/api/admin/security/overview'); }
      catch (e) { this.error = e.message; this.data = null; }
      finally { this.loading = false; global.rerender(); }
    },
    onShown() { if (!this.data && !this.loading) this.load(); },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminSecurity.reload');
      const s = this.data?.security || {};
      const checks = s.checks || [];
      return `
      <div class="grid-2">
        <div class="panel">
          <div class="panel-head"><b>وضعیت امنیت ادمین</b></div>
          <div class="panel-body">
            <dl class="kv" style="grid-template-columns:160px 1fr">
              <dt>ادمین فعال</dt><dd>${AdminUI.toFa(s.activeAdmins ?? 0)}</dd>
              <dt>ادمین غیرفعال</dt><dd>${AdminUI.toFa(s.inactiveAdmins ?? 0)}</dd>
              <dt>کل ممیزی</dt><dd>${AdminUI.toFa(s.auditTotal ?? 0)}</dd>
              <dt>۲۴ ساعت اخیر</dt><dd>${AdminUI.toFa(s.auditLast24h ?? 0)}</dd>
              <dt>سقف نرخ تغییر/دقیقه</dt><dd>${AdminUI.toFa(s.mutationRateLimitPerMinute ?? 0)}</dd>
            </dl>
            <button class="btn btn-sm" style="margin-top:12px" onclick="AdminSecurity.reload()">بروزرسانی</button>
          </div>
        </div>
        <div class="panel">
          <div class="panel-head"><b>چک‌لیست hardening</b></div>
          <div class="panel-body">
            <table class="tbl">
              <thead><tr><th>مورد</th><th>وضعیت</th></tr></thead>
              <tbody>
                ${checks.map((c) => `
                  <tr>
                    <td>${AdminUI.esc(c.label)}${c.note ? `<div style="font-size:11px;color:var(--text-3)">${AdminUI.esc(c.note)}</div>` : ''}</td>
                    <td>${c.ok ? AdminUI.chip('فعال') : AdminUI.chip('تعویق')}</td>
                  </tr>`).join('')}
              </tbody>
            </table>
          </div>
        </div>
      </div>`;
    },
    reload() { return this.load(); },
  };

  const page = {
    render() {
      return audit.render() + `<div style="height:14px"></div>` + security.render();
    },
    onShown() { audit.onShown(); security.onShown(); },
  };

  global.AdminAudit = audit;
  global.AdminSecurity = security;
  global.AdminOps = page;
})(window);
