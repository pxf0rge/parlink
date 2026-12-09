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

  const CORE_ACTION_LABELS = {
    'users.patch': 'ویرایش اطلاعات/نقش کاربر',
    'representative_accounts.create': 'ایجاد حساب کاربری نماینده/رئیس دفتر',
    'suggestions.patch': 'تغییر وضعیت پیشنهاد مردمی',
    'suggestions.bulk_patch': 'تغییر وضعیت گروهی پیشنهادها',
    'support.patch': 'به‌روزرسانی درخواست پشتیبانی',
    'media.verify': 'تأیید/رد سازمان رسانه‌ای',
    'media.post.moderate': 'نظارت بر محتوای رسانه‌ای',
    'laws.update': 'ویرایش متن یا خلاصه قانون',
    'laws.sync': 'همگام‌سازی قوانین مجلس',
    'home_cms.create': 'ایجاد آیتم CMS خانه',
    'home_cms.update': 'ویرایش آیتم CMS خانه',
    'home_cms.delete': 'حذف آیتم CMS خانه',
    'civic_topics.create': 'ایجاد تگ موضوعی',
    'civic_topics.update': 'ویرایش تگ موضوعی',
    'civic_topics.delete': 'حذف تگ موضوعی',
    'civic_news.create': 'انتشار خبر/موضوع مدنی',
    'civic_news.delete': 'حذف خبر/موضوع مدنی',
    'law_game.create': 'ایجاد آیتم بازی قوانین',
    'law_game.update': 'ویرایش آیتم بازی قوانین',
    'law_game.delete': 'حذف آیتم بازی قوانین',
    'notifications.broadcast': 'ارسال اعلان همگانی',
    'rewards.create': 'ایجاد جایزه/آفر امتیاز',
    'rewards.adjust': 'تنظیم امتیاز کاربر',
    'meetings.patch': 'تغییر وضعیت ملاقات مردمی',
    'virtual_sessions.recording': 'تغییر وضعیت ضبط جلسه مجازی',
    'interviews.patch': 'به‌روزرسانی درخواست مصاحبه',
    'research_feedback.patch': 'پاسخ/تغییر وضعیت بازخورد مرکز پژوهش',
    'city_council.create': 'ایجاد مورد در شورای شهر',
    'city_council.update': 'ویرایش مورد در شورای شهر',
    'city_council.delete': 'حذف مورد در شورای شهر',
  };

  function actionLabel(action) {
    return SHARAF_ACTION_LABELS[action] || CORE_ACTION_LABELS[action] || '';
  }

  function actionBadge(action) {
    const a = String(action || '').toLowerCase();
    if (a.includes('delete') || a.includes('revoke')) return '<span class="chip chip-red">حذف/لغو</span>';
    if (a.includes('create') || a.includes('award') || a.includes('compile')) return '<span class="chip chip-green">ایجاد/اعطا</span>';
    if (a.includes('review') || a.includes('verify') || a.includes('decide')) return '<span class="chip chip-amber">بررسی/تأیید</span>';
    return '<span class="chip chip-teal">تغییر</span>';
  }

  const audit = {
    page: 1, action: '', targetType: '', scope: '', q: '', from: '', to: '',
    data: null, loading: false, error: null, total: 0, totalPages: 1,
    async load(page) {
      if (page) this.page = page;
      this.loading = true; this.error = null; global.rerender();
      try {
        const perPage = (global.AdminSettings && AdminSettings.getPerPage) ? AdminSettings.getPerPage() : 30;
        const qs = new URLSearchParams({ page: String(this.page), perPage: String(perPage) });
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
    exportCsv() {
      const items = this.data?.items || [];
      if (!items.length) { toast('رکوردی برای خروجی وجود ندارد'); return; }
      const escCsv = (v) => '"' + String(v ?? '').replace(/"/g, '""') + '"';
      const header = ['ID', 'زمان', 'مدیر', 'تلفن', 'اکشن', 'عنوان فارسی', 'هدف', 'شناسه هدف', 'IP'];
      const rows = items.map((r) => [
        r.id, r.createdAt || '', r.actorName || '', r.actorPhone || '',
        r.action || '', actionLabel(r.action), r.targetType || '', r.targetId ?? '', r.ip || ''
      ]);
      const csv = '\uFEFF' + [header, ...rows].map((row) => row.map(escCsv).join(',')).join('\r\n');
      const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `parlink-audit-page-${this.page}.csv`;
      a.click();
      URL.revokeObjectURL(url);
    },
    onShown() { if (!this.data && !this.loading) this.load(1); },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminAudit.reload');
      const items = this.data?.items || [];
      const actionOpts = this.data?.filters?.actions || [];
      const typeOpts = this.data?.filters?.targetTypes || [];
      const totalPages = this.totalPages || 1;
      const sec = security.data?.security || {};
      return `
      <div class="stats">
        <div class="stat-card">
          <span class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark)">🛡️</span>
          <div><b>${AdminUI.toFa(sec.auditTotal ?? this.total ?? 0)}</b><span>کل رویدادهای ممیزی</span></div>
        </div>
        <div class="stat-card">
          <span class="stat-ico" style="background:var(--info-bg);color:var(--info)">⏱️</span>
          <div><b>${AdminUI.toFa(sec.auditLast24h ?? 0)}</b><span>رویدادهای ۲۴ ساعت اخیر</span></div>
        </div>
        <div class="stat-card">
          <span class="stat-ico" style="background:var(--success-bg);color:var(--success)">👤</span>
          <div><b>${AdminUI.toFa(sec.activeAdmins ?? 0)}</b><span>مدیران فعال سامانه</span></div>
        </div>
        <div class="stat-card">
          <span class="stat-ico" style="background:var(--amber-bg);color:var(--amber)">⚡</span>
          <div><b>${AdminUI.toFa(sec.mutationRateLimitPerMinute ?? 90)}</b><span>سقف تغییر در دقیقه</span></div>
        </div>
      </div>

      <div class="panel">
        <div class="panel-head"><b>ردپای اقدامات حساس (Audit Log)</b><span class="spacer"></span>
          <div style="display:flex;gap:6px;align-items:center;flex-wrap:wrap">
            <button type="button" class="sharaf-tab ${this.scope === '' ? 'active' : ''}" style="padding:5px 10px;font-size:12px" onclick="AdminAudit.setScope('')">همه ماژول‌ها</button>
            <button type="button" class="sharaf-tab ${this.scope === 'users' ? 'active' : ''}" style="padding:5px 10px;font-size:12px" onclick="AdminAudit.setScope('users')">کاربران و نمایندگان</button>
            <button type="button" class="sharaf-tab ${this.scope === 'sharaf' ? 'active' : ''}" style="padding:5px 10px;font-size:12px" onclick="AdminAudit.setScope('sharaf')">پارلینک شرف</button>
            <button type="button" class="sharaf-tab ${this.scope === 'content' ? 'active' : ''}" style="padding:5px 10px;font-size:12px" onclick="AdminAudit.setScope('content')">محتوا و قوانین</button>
            <button type="button" class="sharaf-tab ${this.scope === 'ops' ? 'active' : ''}" style="padding:5px 10px;font-size:12px" onclick="AdminAudit.setScope('ops')">رسانه و پشتیبانی</button>
          </div>
          <span class="chip chip-neutral">${AdminUI.toFa(this.total)} رویداد</span>
          <button class="btn btn-sm" onclick="AdminAudit.exportCsv()">📥 خروجی CSV</button>
          <button class="btn btn-sm btn-primary" onclick="AdminAudit.reload()">🔄 بازخوانی</button>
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
              ${actionOpts.map((a) => `<option value="${AdminUI.esc(a)}" ${this.action===a?'selected':''}>${AdminUI.esc(actionLabel(a) ? actionLabel(a) + ' (' + a + ')' : a)}</option>`).join('')}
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
          <div class="table-wrap">
          <table class="tbl">
            <thead><tr><th>زمان</th><th>مدیر</th><th>نوع</th><th>اکشن</th><th>هدف</th><th>IP</th><th></th></tr></thead>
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
                  <td>${actionBadge(row.action)}</td>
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
          </div>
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
