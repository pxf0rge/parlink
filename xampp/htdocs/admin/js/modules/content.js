/* رسانه · قوانین · آنالیتیکس بازی — فاز ۴ */
(function (global) {
  'use strict';

  function pager(state, reloadFn) {
    const totalPages = state.totalPages || 1;
    return `<div class="toolbar" style="margin-top:12px">
      <button class="btn btn-sm" ${state.page <= 1 ? 'disabled' : ''} onclick="${reloadFn}(${state.page - 1})">قبلی</button>
      <span class="chip chip-neutral">صفحه ${AdminUI.toFa(state.page)} از ${AdminUI.toFa(totalPages)} · ${AdminUI.toFa(state.total || 0)}</span>
      <button class="btn btn-sm" ${state.page >= totalPages ? 'disabled' : ''} onclick="${reloadFn}(${state.page + 1})">بعدی</button>
    </div>`;
  }

  // -------------------- Media --------------------
  const media = {
    page: 1, status: 'pending', q: '', data: null, posts: null, loading: false, error: null, total: 0, totalPages: 1,
    async load(page) {
      if (page) this.page = page;
      this.loading = true; this.error = null; global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.page), perPage: '20' });
        if (this.status) qs.set('status', this.status);
        if (this.q) qs.set('q', this.q);
        this.data = await AdminApi.get('/api/admin/media?' + qs.toString());
        this.page = this.data.page; this.total = this.data.total; this.totalPages = this.data.totalPages;
        this.posts = await AdminApi.get('/api/admin/media-posts?perPage=10');
      } catch (e) { this.error = e.message; this.data = null; }
      finally { this.loading = false; global.rerender(); }
    },
    resolveUrl(path) {
      if (!path) return '';
      if (path.startsWith('http://') || path.startsWith('https://')) return path;
      const base = ((AdminApi.getApiBase ? AdminApi.getApiBase() : AdminApi.apiBase) || '').replace(/\/+$/, '');
      const cleanPath = path.startsWith('/') ? path : '/' + path;
      if (cleanPath.startsWith('/parlink_backend/')) {
        const origin = base.replace(/\/parlink_backend$/, '');
        return origin + cleanPath;
      }
      return base + cleanPath;
    },
    isImg(path) {
      return path && /\.(jpe?g|png|webp|gif|bmp)$/i.test(path);
    },
    statusLabel(s) {
      const map = {
        'pending': 'در انتظار بررسی و تأیید',
        'approved': 'تأیید شده / فعال',
        'needs_changes': 'نیازمند اصلاح مدارک',
        'rejected': 'رد شده',
        'expired': 'منقضی شده',
        'suspended': 'تعلیق شده',
      };
      return map[s] || s;
    },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminMedia.reload');
      const items = this.data?.items || [];
      const statuses = this.data?.statuses || [];
      const posts = this.posts?.items || [];
      return `
      <div class="panel">
        <div class="panel-head"><b>صف تأیید رسانه‌ها</b><span class="spacer"></span>
          <span class="chip chip-amber">${AdminUI.toFa(this.total)} مورد</span>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            ${AdminUI.filterField('جستجو', `<div class="search"><span style="color:var(--text-3)">⌕</span>
              <input id="mediaQ" placeholder="نام رسانه…" value="${AdminUI.esc(this.q)}"
                onkeydown="if(event.key==='Enter'){AdminMedia.q=this.value;AdminMedia.reload(1)}"></div>`)}
            ${AdminUI.filterField('وضعیت', `<select class="select" onchange="AdminMedia.status=this.value;AdminMedia.reload(1)">
              <option value="">همه وضعیت‌ها</option>
              <option value="pending" ${this.status==='pending'?'selected':''}>در انتظار بررسی و تأیید</option>
              <option value="approved" ${this.status==='approved'?'selected':''}>تأیید شده / فعال</option>
              <option value="needs_changes" ${this.status==='needs_changes'?'selected':''}>نیازمند اصلاح مدارک</option>
              <option value="rejected" ${this.status==='rejected'?'selected':''}>رد شده</option>
              <option value="expired" ${this.status==='expired'?'selected':''}>منقضی شده</option>
              <option value="suspended" ${this.status==='suspended'?'selected':''}>تعلیق شده</option>
            </select>`)}
          </div>
          ${items.length === 0 ? AdminUI.emptyBlock('رسانه‌ای در این فیلتر نیست') : `
          <table class="tbl">
            <thead><tr><th>رسانه</th><th>مسئول</th><th>شهر</th><th>پروانه</th><th>وضعیت</th><th></th></tr></thead>
            <tbody>
              ${items.map((m) => {
                const logoUrl = this.resolveUrl(m.logoPath);
                return `
                <tr>
                  <td>
                    <div style="display:flex;align-items:center;gap:8px">
                      ${logoUrl ? `<img src="${AdminUI.esc(logoUrl)}" alt="" style="width:34px;height:34px;border-radius:8px;object-fit:cover;border:1px solid var(--border)">` : `<div style="width:34px;height:34px;border-radius:8px;background:var(--bg-3);display:flex;align-items:center;justify-content:center;font-weight:700;color:var(--text-2);font-size:12px">${AdminUI.esc((m.name||'').slice(0, 2))}</div>`}
                      <div>
                        <b>${AdminUI.esc(m.name)}</b>
                        <div style="font-size:11px;color:var(--text-3)">${AdminUI.esc(m.mediaType)}</div>
                      </div>
                    </div>
                  </td>
                  <td>${AdminUI.esc(m.responsibleName)}<div style="font-size:11px;color:var(--text-3)" dir="ltr">${AdminUI.esc(m.ownerPhone||'')}</div></td>
                  <td style="color:var(--text-2)">${AdminUI.esc(m.city)} / ${AdminUI.esc(m.province)}</td>
                  <td>${m.licensePath ? `<span class="chip chip-green" style="cursor:pointer" onclick="AdminMedia.view(${m.id})">دارد ✓</span>` : `<span class="chip chip-amber">ندارد</span>`}</td>
                  <td>${AdminUI.chip(m.verificationStatus, this.statusLabel(m.verificationStatus))}</td>
                  <td style="white-space:nowrap">
                    <button class="btn btn-sm" onclick="AdminMedia.view(${m.id})">جزئیات</button>
                    ${m.verificationStatus==='pending' ? `
                      <button class="btn btn-sm btn-primary" onclick="AdminMedia.review(${m.id},'approved')">تأیید</button>
                      <button class="btn btn-sm btn-ghost-danger" onclick="AdminMedia.review(${m.id},'rejected')">رد</button>` : ''}
                  </td>
                </tr>`;
              }).join('')}
            </tbody>
          </table>
          ${pager(this, 'AdminMedia.reload')}`}
        </div>
      </div>
      <div class="panel" style="margin-top:14px">
        <div class="panel-head"><b>آخرین محتوای رسانه</b></div>
        <div class="panel-body">
          ${posts.length === 0 ? AdminUI.emptyBlock('پستی نیست') : `
          <table class="tbl">
            <thead><tr><th>رسانه</th><th>متن</th><th></th></tr></thead>
            <tbody>
              ${posts.map((p) => `
                <tr>
                  <td>${AdminUI.esc(p.mediaName)}</td>
                  <td>${AdminUI.esc(p.body)}</td>
                  <td><button class="btn btn-sm btn-ghost-danger" onclick="AdminMedia.delPost(${p.id})">حذف</button></td>
                </tr>`).join('')}
            </tbody>
          </table>`}
        </div>
      </div>`;
    },
    async view(id) {
      try {
        const data = await AdminApi.get('/api/admin/media/' + id);
        const m = data.media;
        const licenseUrl = this.resolveUrl(m.licensePath);
        const logoUrl = this.resolveUrl(m.logoPath);
        const isLicImg = this.isImg(m.licensePath);
        openModal(`
          <div class="modal-head"><b>${AdminUI.esc(m.name)}</b><button class="x" onclick="closeModal()">×</button></div>
          <div class="modal-body">
            <dl class="kv">
              <dt>لوگوی رسانه</dt>
              <dd>${logoUrl ? `<a href="${AdminUI.esc(logoUrl)}" target="_blank" rel="noopener"><img src="${AdminUI.esc(logoUrl)}" alt="لوگو" style="width:64px;height:64px;border-radius:10px;border:1px solid var(--border);object-fit:cover;box-shadow:0 1px 4px rgba(0,0,0,0.06)"></a>` : '—'}</dd>
              <dt>وضعیت</dt><dd>${AdminUI.chip(m.verificationStatus, this.statusLabel(m.verificationStatus))}</dd>
              <dt>مسئول</dt><dd>${AdminUI.esc(m.responsibleName)} ${m.ownerPhone ? `<span dir="ltr" style="font-size:12px;color:var(--text-3);margin-right:6px">(${AdminUI.esc(m.ownerPhone)})</span>` : ''}</dd>
              <dt>محل</dt><dd>${AdminUI.esc([m.province, m.city].filter(Boolean).join(' · ') || '—')}</dd>
              <dt>مجوز</dt><dd>${AdminUI.esc(m.licenseNumber || '—')} — ${AdminUI.esc(m.licenseIssuer || '—')}</dd>
              <dt>اعتبار مجوز</dt><dd>${AdminUI.esc(m.licenseExpiry || '—')}</dd>
              <dt>تصویر پروانه</dt>
              <dd>${licenseUrl ? `
                <div style="margin-top:4px">
                  ${isLicImg ? `
                    <div style="margin-bottom:8px">
                      <a href="${AdminUI.esc(licenseUrl)}" target="_blank" rel="noopener" title="کلیک جهت مشاهده در اندازه واقعی">
                        <img src="${AdminUI.esc(licenseUrl)}" alt="تصویر پروانه" style="max-height:240px;max-width:100%;border-radius:10px;border:1.5px solid var(--border);box-shadow:0 2px 8px rgba(0,0,0,0.08);object-fit:contain;background:#f8fafc;display:block;cursor:zoom-in">
                      </a>
                    </div>
                  ` : ''}
                  <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap">
                    <a href="${AdminUI.esc(licenseUrl)}" target="_blank" rel="noopener" class="btn btn-sm btn-outline">
                      🔍 ${isLicImg ? 'مشاهده تصویر در اندازه واقعی' : 'مشاهده فایل پروانه'}
                    </a>
                    <a href="${AdminUI.esc(licenseUrl)}" download target="_blank" class="btn btn-sm">
                      ⬇️ دانلود فایل پروانه
                    </a>
                  </div>
                </div>` : '<span style="color:var(--text-3)">مدرکی بارگذاری نشده است</span>'}</dd>
              <dt>${m.verificationStatus === 'rejected' ? 'علت رد درخواست' : (m.verificationStatus === 'needs_changes' ? 'موارد نیازمند اصلاح' : 'یادداشت ادمین')}</dt>
              <dd>${m.statusNote ? `<div style="padding:6px 10px;border-radius:8px;background:${m.verificationStatus==='rejected' ? 'rgba(239,68,68,0.1)' : 'var(--bg-3)'};border:1px solid ${m.verificationStatus==='rejected' ? 'rgba(239,68,68,0.3)' : 'var(--border)'};color:${m.verificationStatus==='rejected' ? '#dc2626' : 'var(--text-1)'};font-weight:600;font-size:12.5px;line-height:1.6">${AdminUI.esc(m.statusNote)}</div>` : '—'}</dd>
              <dt>توضیح رسانه</dt><dd>${AdminUI.esc(m.description || '—')}</dd>
              <dt>پست‌ها</dt><dd>${AdminUI.toFa(m.postsCount)}</dd>
            </dl>
          </div>
          <div class="modal-foot">
            <button class="btn btn-primary" onclick="AdminMedia.review(${m.id},'approved');closeModal()">تأیید</button>
            <button class="btn" onclick="AdminMedia.review(${m.id},'needs_changes');closeModal()">نیاز به اصلاح</button>
            <button class="btn btn-ghost-danger" onclick="AdminMedia.review(${m.id},'rejected');closeModal()">رد</button>
            <button class="btn" onclick="closeModal()">بستن</button>
          </div>`);
      } catch (e) { toast(e.message); }
    },
    async review(id, status) {
      let note = '';
      if (status !== 'approved') {
        const isReject = status === 'rejected';
        const data = await AdminUI.formModal({
          title: isReject ? 'رد درخواست ثبت‌نام رسانه' : 'اعلام نیاز به اصلاح مدارک',
          submitLabel: isReject ? 'ثبت و رد درخواست' : 'ارسال برای اصلاح',
          fields: [{
            name: 'note',
            label: isReject ? 'علت و توضیح رد درخواست (الزامی)' : 'موارد نیازمند اصلاح و تکمیل (الزامی)',
            type: 'textarea',
            rows: 4,
            required: true,
            placeholder: isReject 
              ? 'علت رد درخواست را به صورت شفاف برای مسئول رسانه بنویسید (مثلاً: عدم تطابق نام مسئول با پروانه، ناخوانا بودن مدارک و...)'
              : 'موارد نیازمند اصلاح و رفع نقص توسط مسئول رسانه…',
          }],
        });
        if (!data) return;
        const trimmed = (data.note || '').trim();
        if (!trimmed) {
          toast('ثبت توضیح برای ' + (isReject ? 'رد' : 'اصلاح') + ' درخواست الزامی است');
          return;
        }
        note = trimmed;
      }
      try {
        await AdminApi.post('/api/admin/media/' + id + '/review', { status, note });
        toast(status === 'rejected' ? 'درخواست رد شد و علت برای متقاضی ثبت گردید' : 'وضعیت ذخیره شد');
        this.load();
      } catch (e) { toast(e.message); }
    },
    async delPost(id) {
      if (!AdminUI.confirmAction('پست حذف شود؟')) return;
      try { await AdminApi.del('/api/admin/media-posts/' + id); toast('حذف شد'); this.load(); }
      catch (e) { toast(e.message); }
    },
    reload(page) { this.q = document.getElementById('mediaQ')?.value ?? this.q; return this.load(page); },
    onShown() { if (!this.data) this.load(1); },
  };

  // -------------------- Interviews --------------------
  const interviews = {
    page: 1, status: '', data: null, loading: false, error: null, total: 0, totalPages: 1,
    async load(page) {
      if (page) this.page = page;
      this.loading = true; this.error = null; global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.page), perPage: '20' });
        if (this.status) qs.set('status', this.status);
        this.data = await AdminApi.get('/api/admin/media-interviews?' + qs.toString());
        this.page = this.data.page; this.total = this.data.total; this.totalPages = this.data.totalPages;
      } catch (e) { this.error = e.message; this.data = null; }
      finally { this.loading = false; global.rerender(); }
    },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminInterviews.reload');
      const items = this.data?.items || [];
      const statuses = this.data?.statuses || [];
      return `
      <div class="panel">
        <div class="panel-head"><b>مصاحبه‌های رسانه‌ای</b></div>
        <div class="panel-body">
          <div class="toolbar">
            ${AdminUI.filterField('وضعیت', `<select class="select" onchange="AdminInterviews.status=this.value;AdminInterviews.reload(1)">
              <option value="">همه وضعیت‌ها</option>
              <option value="pending" ${this.status==='pending'?'selected':''}>در انتظار پاسخ</option>
              <option value="accepted" ${this.status==='accepted'?'selected':''}>پذیرفته شده</option>
              <option value="declined" ${this.status==='declined'?'selected':''}>رد شده</option>
              <option value="completed" ${this.status==='completed'?'selected':''}>انجام شده</option>
              <option value="cancelled" ${this.status==='cancelled'?'selected':''}>لغو شده</option>
            </select>`)}
          </div>
          ${items.length === 0 ? AdminUI.emptyBlock('مصاحبه‌ای نیست') : `
          <table class="tbl">
            <thead><tr><th>رسانه</th><th>نماینده</th><th>موضوع</th><th>وضعیت</th><th></th></tr></thead>
            <tbody>
              ${items.map((i) => `
                <tr>
                  <td>${AdminUI.esc(i.mediaName)}</td>
                  <td>${AdminUI.esc(i.repName)}</td>
                  <td><b>${AdminUI.esc(i.subject)}</b></td>
                  <td>${AdminUI.chip(i.status)}</td>
                  <td><button class="btn btn-sm" onclick="AdminInterviews.setStatus(${i.id})">تغییر</button></td>
                </tr>`).join('')}
            </tbody>
          </table>
          ${pager(this, 'AdminInterviews.reload')}`}
        </div>
      </div>`;
    },
    async view(id) {
      try {
        let item = null;
        if (this.data && Array.isArray(this.data.items)) {
          item = this.data.items.find((x) => Number(x.id) === Number(id));
        }
        if (!item) {
          const res = await AdminApi.get('/api/admin/media-interviews?page=1&perPage=100');
          item = (res.items || []).find((x) => Number(x.id) === Number(id));
        }
        if (!item) {
          return this.setStatus(id);
        }
        openModal(`
          <div class="modal-head"><b>مدیریت درخواست مصاحبه #${AdminUI.toFa(item.id)}</b><button class="x" onclick="closeModal()">×</button></div>
          <div class="modal-body">
            <h3 style="margin:0 0 10px;font-size:16px">${AdminUI.esc(item.subject)}</h3>
            <dl class="kv">
              <dt>رسانه</dt><dd>${AdminUI.esc(item.mediaName || '—')}</dd>
              <dt>نماینده</dt><dd>${AdminUI.esc(item.repName || '—')}</dd>
              <dt>نوع مصاحبه</dt><dd>${AdminUI.esc(item.type || '—')}</dd>
              <dt>وضعیت فعلی</dt><dd>${AdminUI.chip(item.status)}</dd>
              <dt>زمان هماهنگ‌شده</dt><dd>${AdminUI.esc(item.appointmentLabel || '—')}</dd>
              <dt>یادداشت نماینده</dt><dd>${AdminUI.esc(item.repNote || '—')}</dd>
              <dt>تاریخ درخواست</dt><dd>${AdminUI.esc(item.createdAt || '—')}</dd>
            </dl>
          </div>
          <div class="modal-foot">
            <button class="btn btn-primary" onclick="closeModal();AdminInterviews.setStatus(${item.id})">تغییر وضعیت مصاحبه</button>
            <button class="btn" onclick="closeModal()">بستن</button>
          </div>
        `);
      } catch (_) {
        this.setStatus(id);
      }
    },
    async setStatus(id) {
      const data = await AdminUI.formModal({
        title: 'وضعیت مصاحبه',
        submitLabel: 'ذخیره',
        fields: [{
          name: 'status',
          label: 'وضعیت',
          type: 'select',
          required: true,
          options: [
            { value: 'pending', label: 'در انتظار' },
            { value: 'approved', label: 'تأیید شده' },
            { value: 'scheduled', label: 'زمان‌بندی شده' },
            { value: 'rejected', label: 'رد شده' },
            { value: 'published', label: 'منتشر شده' },
          ],
        }],
      });
      if (!data) return;
      try {
        await AdminApi.patch('/api/admin/media-interviews/' + id, { status: data.status });
        toast('ذخیره شد'); this.load();
      } catch (e) { toast(e.message); }
    },
    reload(page) { return this.load(page); },
    onShown() { if (!this.data) this.load(1); },
  };

  // -------------------- Laws --------------------
  const laws = {
    page: 1, q: '', data: null, syncRuns: null, loading: false, error: null, total: 0, totalPages: 1, syncing: false,
    async load(page) {
      if (page) this.page = page;
      this.loading = true; this.error = null; global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.page), perPage: '20' });
        if (this.q) qs.set('q', this.q);
        this.data = await AdminApi.get('/api/admin/laws?' + qs.toString());
        this.page = this.data.page; this.total = this.data.total; this.totalPages = this.data.totalPages;
        this.syncRuns = await AdminApi.get('/api/admin/laws/sync-runs');
      } catch (e) { this.error = e.message; this.data = null; }
      finally { this.loading = false; global.rerender(); }
    },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminLaws.reload');
      const items = this.data?.items || [];
      const runs = this.syncRuns?.items || [];
      const sum = this.syncRuns?.summary || {};
      const lastRun = runs[0] || null;
      return `
      <div class="stats">
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark);">⚖️</div>
          <div>
            <b>${AdminUI.toFa(sum.totalLaws ?? this.total ?? 0)}</b>
            <span>کل قوانین ثبت‌شده</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--info-bg);color:var(--info);">🔢</div>
          <div>
            <b dir="ltr" style="text-align:right">${sum.maxSourceId ? AdminUI.toFa(sum.maxSourceId) : '—'}</b>
            <span>آخرین شماره قانون در دیتابیس</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:${(sum.pendingRewrite ?? 0) > 0 ? 'var(--amber-bg)' : 'var(--success-bg)'};color:${(sum.pendingRewrite ?? 0) > 0 ? 'var(--amber)' : 'var(--success)'};">✨</div>
          <div>
            <b>${AdminUI.toFa(sum.pendingRewrite ?? 0)}</b>
            <span>در انتظار بازنویسی هوش مصنوعی</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--purple-bg);color:var(--purple);">🕛</div>
          <div>
            <b style="font-size:15px">${AdminUI.esc(sum.cronSchedule || 'هر شب ساعت ۰۰:۰۰')}</b>
            <span>${lastRun ? 'آخرین اجرا: ' + AdminUI.esc(lastRun.startedAt) : 'هنوز اجرایی ثبت نشده'}</span>
          </div>
        </div>
      </div>
      <div class="panel">
        <div class="panel-head"><b>گزارش کار کرون شبانه و همگام‌سازی قوانین</b><span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminLaws.reload()">⟳ بروزرسانی</button>
          <button class="btn btn-sm btn-primary" ${this.syncing?'disabled':''} onclick="AdminLaws.sync()">${this.syncing?'در حال همگام‌سازی…':'+ اجرای دستی از آخرین شماره'}</button>
        </div>
        <div class="panel-body">
          ${runs.length === 0 ? AdminUI.emptyBlock('اجرایی ثبت نشده') : `
          <div style="overflow-x:auto">
            <table class="tbl">
              <thead><tr><th>#</th><th>نوع</th><th>بازه شماره قانون</th><th>بررسی / یافت / ذخیره / AI</th><th>وضعیت</th><th>مدت</th><th>زمان شروع</th><th>جزئیات</th></tr></thead>
              <tbody>
                ${runs.map((r, idx) => {
                  const range = r.startSourceId
                    ? (r.endSourceId && r.endSourceId >= r.startSourceId
                        ? `${AdminUI.toFa(r.startSourceId)} تا ${AdminUI.toFa(r.endSourceId)}`
                        : `از ${AdminUI.toFa(r.startSourceId)}`)
                    : '—';
                  const dur = r.durationSeconds !== null && r.durationSeconds !== undefined
                    ? `${AdminUI.toFa(r.durationSeconds)} ثانیه`
                    : '—';
                  const trig = r.triggerType === 'cron'
                    ? '<span class="chip chip-purple">کرون ۰۰:۰۰</span>'
                    : '<span class="chip chip-neutral">دستی</span>';
                  const stChip = r.status === 'success'
                    ? '<span class="chip chip-green">موفق</span>'
                    : r.status === 'failed'
                    ? '<span class="chip chip-red">خطا</span>'
                    : '<span class="chip chip-amber">در حال اجرا</span>';
                  const hasDetails = !!(r.errorMessage || (r.details && Array.isArray(r.details.savedLaws) && r.details.savedLaws.length));
                  return `
                  <tr>
                    <td>${AdminUI.toFa(r.id)}</td>
                    <td>${trig}</td>
                    <td style="font-size:12px">${range}</td>
                    <td style="font-size:12px">${AdminUI.toFa(r.pagesScanned)} صفحه · ${AdminUI.toFa(r.lawsFound)} یافت · <b>${AdminUI.toFa(r.lawsSaved)} ذخیره</b> · ${AdminUI.toFa(r.aiRewrittenCount ?? 0)} AI</td>
                    <td>${stChip}</td>
                    <td style="font-size:12px;color:var(--text-2)">${dur}</td>
                    <td style="font-size:12px;color:var(--text-3)">${AdminUI.esc(r.startedAt)}</td>
                    <td>
                      ${hasDetails
                        ? `<button class="btn btn-sm" onclick="AdminLaws.viewRun(${idx})">گزارش</button>`
                        : '<span style="font-size:11.5px;color:var(--text-3)">—</span>'}
                    </td>
                  </tr>`;
                }).join('')}
              </tbody>
            </table>
          </div>`}
        </div>
      </div>
      <div class="panel" style="margin-top:14px">
        <div class="panel-head"><b>فهرست قوانین</b></div>
        <div class="panel-body">
          <div class="toolbar">
            ${AdminUI.filterField('جستجو', `<div class="search"><span style="color:var(--text-3)">⌕</span>
              <input id="lawQ" placeholder="عنوان قانون…" value="${AdminUI.esc(this.q)}"
                onkeydown="if(event.key==='Enter'){AdminLaws.q=this.value;AdminLaws.reload(1)}"></div>`)}
            <button class="btn btn-sm" onclick="AdminLaws.reload(1)">جستجو</button>
          </div>
          ${items.length === 0 ? AdminUI.emptyBlock('قانونی نیست') : `
          <table class="tbl">
            <thead><tr><th>شماره</th><th>عنوان</th><th>تاریخ</th><th>وضعیت</th><th></th></tr></thead>
            <tbody>
              ${items.map((l) => `
                <tr>
                  <td style="font-size:12px;color:var(--text-3)"><code>${AdminUI.esc(l.sourceId || l.id)}</code></td>
                  <td><b>${AdminUI.esc(l.title)}</b></td>
                  <td style="color:var(--text-2)">${AdminUI.esc(l.approvalDateJalali || l.approval_date_jalali || '—')}</td>
                  <td>${l.isRewritten ? '<span class="chip chip-teal">بازنویسی AI</span>' : AdminUI.chip(l.status || '—')}</td>
                  <td>
                    <button class="btn btn-sm" onclick="AdminLaws.view(${l.id})">مشاهده</button>
                    <button class="btn btn-sm" onclick="AdminLaws.editSummary(${l.id})">ویرایش خلاصه</button>
                  </td>
                </tr>`).join('')}
            </tbody>
          </table>
          ${pager(this, 'AdminLaws.reload')}`}
        </div>
      </div>`;
    },
    viewRun(idx) {
      const r = (this.syncRuns?.items || [])[idx];
      if (!r) return;
      const saved = (r.details && Array.isArray(r.details.savedLaws)) ? r.details.savedLaws : [];
      const savedHtml = saved.length
        ? `<div style="margin-top:12px"><b>قوانین ثبت‌شده در این اجرا (${AdminUI.toFa(saved.length)}):</b>
            <ul style="margin:8px 0 0;padding-right:18px;font-size:12.5px;line-height:1.8">
              ${saved.map((s) => `<li><code>${AdminUI.esc(s.sourceId)}</code> — ${AdminUI.esc(s.title)} ${s.rewritten ? '<span class="chip chip-teal">AI</span>' : '<span class="chip chip-neutral">خام</span>'}</li>`).join('')}
            </ul>
          </div>`
        : '';
      const errHtml = r.errorMessage
        ? `<div style="margin-top:12px;padding:10px 12px;border-radius:10px;background:var(--error-bg);color:#C24E44;font-size:12.5px" dir="ltr">${AdminUI.esc(r.errorMessage)}</div>`
        : '';
      openModal(`
        <div class="modal-head"><b>گزارش اجرای کرون #${AdminUI.toFa(r.id)}</b><button class="x" onclick="closeModal()">×</button></div>
        <div class="modal-body">
          <dl class="kv">
            <dt>نوع اجرا</dt><dd>${r.triggerType === 'cron' ? 'کرون شبانه (۰۰:۰۰)' : 'دستی'}</dd>
            <dt>وضعیت</dt><dd>${AdminUI.esc(r.status)}</dd>
            <dt>زمان شروع</dt><dd>${AdminUI.esc(r.startedAt)}</dd>
            <dt>زمان پایان</dt><dd>${AdminUI.esc(r.finishedAt || '—')}</dd>
            <dt>بازه شماره</dt><dd>${r.startSourceId ? AdminUI.toFa(r.startSourceId) : '—'} ${r.endSourceId ? 'تا ' + AdminUI.toFa(r.endSourceId) : ''}</dd>
            <dt>آمار</dt><dd>${AdminUI.toFa(r.pagesScanned)} صفحه بررسی · ${AdminUI.toFa(r.lawsFound)} یافت · ${AdminUI.toFa(r.lawsSaved)} ذخیره · ${AdminUI.toFa(r.aiRewrittenCount ?? 0)} بازنویسی AI</dd>
          </dl>
          ${errHtml}
          ${savedHtml}
        </div>
        <div class="modal-foot"><button class="btn" onclick="closeModal()">بستن</button></div>
      `);
    },
    async view(id) {
      try {
        const data = await AdminApi.get('/api/admin/laws/' + id);
        const law = data.law || data;
        openModal(`
          <div class="modal-head"><b>${AdminUI.esc(law.title)}</b><button class="x" onclick="closeModal()">×</button></div>
          <div class="modal-body">
            <dl class="kv">
              <dt>وضعیت</dt><dd>${AdminUI.esc(law.status || '—')}</dd>
              <dt>تاریخ</dt><dd>${AdminUI.esc(law.approvalDateJalali || '—')}</dd>
              <dt>خلاصه</dt><dd>${AdminUI.esc(law.summary || '—')}</dd>
              <dt>منبع</dt><dd dir="ltr" style="font-size:12px">${AdminUI.esc(law.sourceUrl || '—')}</dd>
            </dl>
          </div>
          <div class="modal-foot"><button class="btn" onclick="closeModal()">بستن</button></div>`);
      } catch (e) { toast(e.message); }
    },
    async editSummary(id) {
      let current = '';
      try {
        const data = await AdminApi.get('/api/admin/laws/' + id);
        current = (data.law || data).summary || '';
      } catch (_) { /* empty */ }
      const data = await AdminUI.formModal({
        title: 'ویرایش خلاصه قانون',
        submitLabel: 'ذخیره خلاصه',
        wide: true,
        fields: [{
          name: 'summary',
          label: 'خلاصه',
          type: 'textarea',
          rows: 8,
          value: current,
          placeholder: 'خلاصه قانون را بنویسید…',
        }],
      });
      if (!data) return;
      try {
        await AdminApi.patch('/api/admin/laws/' + id, { summary: data.summary });
        toast('ذخیره شد'); this.load();
      } catch (e) { toast(e.message); }
    },
    async sync() {
      if (!AdminUI.confirmAction('همگام‌سازی از مجلس ممکن است طول بکشد. ادامه؟')) return;
      this.syncing = true; global.rerender();
      try {
        const res = await AdminApi.post('/api/admin/laws/sync', {});
        toast('همگام‌سازی: ' + (res.status || 'انجام شد'));
        await this.load();
      } catch (e) { toast(e.message); }
      finally { this.syncing = false; global.rerender(); }
    },
    reload(page) { this.q = document.getElementById('lawQ')?.value ?? this.q; return this.load(page); },
    onShown() { if (!this.data) this.load(1); },
  };

  // -------------------- Law game analytics (extra panel for law-game page) ----
  const analytics = {
    data: null,
    async load() {
      try { this.data = await AdminApi.get('/api/admin/law-game/analytics'); }
      catch (e) { this.data = { error: e.message }; }
      return this.data;
    },
    renderBlock() {
      const d = this.data;
      if (!d) return '';
      if (d.error) return `<div class="panel" style="margin-top:14px"><div class="panel-body">${AdminUI.errorBlock(d.error)}</div></div>`;
      return `
      <div class="panel" style="margin-top:14px">
        <div class="panel-head"><b>آنالیتیکس بازی قوانین</b></div>
        <div class="panel-body">
          <div class="stats">
            <div class="stat-card"><div><b>${AdminUI.toFa(d.attempts)}</b><span>تلاش</span></div></div>
            <div class="stat-card"><div><b>${AdminUI.toFa(d.completed)}</b><span>اتمام</span></div></div>
            <div class="stat-card"><div><b>${AdminUI.toFa(d.avgCombo)}</b><span>میانگین Combo</span></div></div>
            <div class="stat-card"><div><b>${AdminUI.toFa(d.avgXp)}</b><span>میانگین XP</span></div></div>
          </div>
          ${(d.byLevel||[]).length ? `
          <table class="tbl" style="margin-top:12px">
            <thead><tr><th>مرحله</th><th>تلاش</th><th>اتمام</th><th>Combo</th></tr></thead>
            <tbody>
              ${d.byLevel.map((l) => `
                <tr>
                  <td>${AdminUI.esc(l.title)}</td>
                  <td>${AdminUI.toFa(l.attempts)}</td>
                  <td>${AdminUI.toFa(l.completed)}</td>
                  <td>${AdminUI.toFa(l.avgCombo)}</td>
                </tr>`).join('')}
            </tbody>
          </table>` : ''}
        </div>
      </div>`;
    },
  };

  // Patch LawGameAdmin render to append analytics
  const prevRender = global.LawGameAdmin?.renderPage;
  if (prevRender) {
    const originalOnShown = global.LawGameAdmin.onPageShown;
    global.LawGameAdmin.renderPage = function () {
      return prevRender() + analytics.renderBlock();
    };
    global.LawGameAdmin.onPageShown = async function () {
      if (originalOnShown) originalOnShown();
      await analytics.load();
      global.rerender();
    };
  }

  // -------------------- Research Center Feedback --------------------
  const researchFeedback = {
    page: 1, status: '', kind: '', q: '', data: null, syncRuns: null, syncing: false, loading: false, error: null, total: 0, totalPages: 1,
    async load(page) {
      if (page) this.page = page;
      this.loading = true; this.error = null; global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.page), perPage: '20' });
        if (this.status) qs.set('status', this.status);
        if (this.kind) qs.set('kind', this.kind);
        if (this.q) qs.set('q', this.q);
        const [fbData, runsData] = await Promise.all([
          AdminApi.get('/api/admin/research-feedback?' + qs.toString()),
          AdminApi.get('/api/admin/reports/sync-runs').catch(() => null),
        ]);
        this.data = fbData;
        this.syncRuns = runsData;
        this.page = this.data.page; this.total = this.data.total; this.totalPages = this.data.totalPages;
      } catch (e) { this.error = e.message; this.data = null; }
      finally { this.loading = false; global.rerender(); }
    },
    async syncReports() {
      if (this.syncing) return;
      this.syncing = true; global.rerender();
      try {
        const res = await AdminApi.post('/api/admin/reports/sync?maxPages=3', {});
        toast(`همگام‌سازی گزارش‌ها انجام شد (${AdminUI.toFa(res.reportsSaved ?? 0)} گزارش جدید ذخیره شد)`);
        await this.load();
      } catch (e) { toast(e.message || 'خطا در همگام‌سازی گزارش‌ها'); }
      finally { this.syncing = false; global.rerender(); }
    },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminResearchFeedback.reload');
      const items = this.data?.items || [];
      const runs = this.syncRuns?.items || [];
      const sum = this.syncRuns?.summary || {};
      const lastRun = runs[0] || null;
      return `
      <div class="stats">
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark);">🔬</div>
          <div>
            <b>${AdminUI.toFa(sum.totalReports ?? 0)}</b>
            <span>کل گزارش‌های مرکز پژوهش‌ها</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--info-bg);color:var(--info);">🔢</div>
          <div>
            <b dir="ltr" style="text-align:right">${sum.maxSourceId ? AdminUI.toFa(sum.maxSourceId) : '—'}</b>
            <span>آخرین شناسه گزارش در دیتابیس</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--purple-bg);color:var(--purple);">🕐</div>
          <div>
            <b style="font-size:15px">${AdminUI.esc(sum.cronSchedule || 'هر شب ساعت ۰۱:۰۰')}</b>
            <span>${lastRun ? 'آخرین اجرا: ' + AdminUI.esc(lastRun.startedAt) : 'هنوز اجرایی ثبت نشده'}</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--success-bg);color:var(--success);">📩</div>
          <div>
            <b>${AdminUI.toFa(this.total ?? 0)}</b>
            <span>پیام‌های نمایندگان</span>
          </div>
        </div>
      </div>
      <div class="panel">
        <div class="panel-head"><b>گزارش کار کرون شبانه و جمع‌آوری گزارش‌های مرکز پژوهش‌ها</b><span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminResearchFeedback.reload()">⟳ بروزرسانی</button>
          <button class="btn btn-sm btn-primary" ${this.syncing ? 'disabled' : ''} onclick="AdminResearchFeedback.syncReports()">${this.syncing ? 'در حال جمع‌آوری…' : '+ اجرای دستی کرون گزارش‌ها'}</button>
        </div>
        <div class="panel-body">
          ${runs.length === 0 ? AdminUI.emptyBlock('هنوز اجرایی ثبت نشده است') : `
          <div style="overflow-x:auto">
            <table class="tbl">
              <thead><tr><th>#</th><th>صفحات بررسی</th><th>گزارش یافت‌شده</th><th>ذخیره‌شده</th><th>وضعیت</th><th>مدت</th><th>زمان شروع</th><th>توضیحات / خطا</th></tr></thead>
              <tbody>
                ${runs.map((r) => {
                  const dur = r.durationSeconds !== null && r.durationSeconds !== undefined
                    ? `${AdminUI.toFa(r.durationSeconds)} ثانیه`
                    : '—';
                  const stChip = r.status === 'success'
                    ? '<span class="chip chip-green">موفق</span>'
                    : r.status === 'failed'
                    ? '<span class="chip chip-red">خطا</span>'
                    : '<span class="chip chip-amber">در حال اجرا</span>';
                  return `
                  <tr>
                    <td>${AdminUI.toFa(r.id)}</td>
                    <td>${AdminUI.toFa(r.pagesScanned)} صفحه</td>
                    <td>${AdminUI.toFa(r.reportsFound)}</td>
                    <td><b>${AdminUI.toFa(r.reportsSaved)}</b></td>
                    <td>${stChip}</td>
                    <td style="font-size:12px;color:var(--text-2)">${dur}</td>
                    <td style="font-size:12px;color:var(--text-3)" dir="ltr">${AdminUI.esc(r.startedAt)}</td>
                    <td style="font-size:12px;color:${r.errorMessage ? 'var(--red)' : 'var(--text-3)'}">${AdminUI.esc(r.errorMessage || 'بدون خطا')}</td>
                  </tr>`;
                }).join('')}
              </tbody>
            </table>
          </div>`}
        </div>
      </div>
      <div class="panel" style="margin-top:14px">
        <div class="panel-head"><b>پیام‌های نمایندگان به مرکز پژوهش</b></div>
        <div class="panel-body">
          <div class="toolbar">
            ${AdminUI.filterField('جستجو', `<input class="input" id="rcfQ" value="${AdminUI.esc(this.q)}" placeholder="عنوان، متن، نماینده…" onkeydown="if(event.key==='Enter')AdminResearchFeedback.reload(1)">`)}
            ${AdminUI.filterField('نوع', `<select class="select" onchange="AdminResearchFeedback.kind=this.value;AdminResearchFeedback.reload(1)">
              <option value="">همه</option>
              <option value="suggestion" ${this.kind==='suggestion'?'selected':''}>پیشنهاد</option>
              <option value="criticism" ${this.kind==='criticism'?'selected':''}>انتقاد</option>
            </select>`)}
            ${AdminUI.filterField('وضعیت', `<select class="select" onchange="AdminResearchFeedback.status=this.value;AdminResearchFeedback.reload(1)">
              <option value="">همه</option>
              <option value="new" ${this.status==='new'?'selected':''}>جدید</option>
              <option value="seen" ${this.status==='seen'?'selected':''}>دیده‌شده</option>
              <option value="archived" ${this.status==='archived'?'selected':''}>بایگانی</option>
            </select>`)}
            <button class="btn btn-sm" onclick="AdminResearchFeedback.reload(1)">اعمال</button>
          </div>
          ${items.length === 0 ? AdminUI.emptyBlock('پیامی ثبت نشده') : `
          <table class="tbl">
            <thead><tr><th>نماینده</th><th>نوع</th><th>حوزه</th><th>عنوان</th><th>وضعیت</th><th>زمان</th><th></th></tr></thead>
            <tbody>
              ${items.map((i) => `
                <tr>
                  <td>
                    <b>${AdminUI.esc(i.authorName || '—')}</b>
                    <div class="muted" dir="ltr">${AdminUI.esc(i.authorPhone || '')}</div>
                  </td>
                  <td>${AdminUI.chip(i.kindLabel || i.kind)}</td>
                  <td>${AdminUI.esc(i.domainKey || '—')}</td>
                  <td><b style="cursor:pointer" onclick="AdminResearchFeedback.view(${i.id})">${AdminUI.esc(i.subject)}</b></td>
                  <td>${AdminUI.chip(i.statusLabel || i.status)}</td>
                  <td dir="ltr">${AdminUI.esc((i.createdAt || '').toString().slice(0, 16))}</td>
                  <td>
                    <button class="btn btn-sm" onclick="AdminResearchFeedback.view(${i.id})">جزئیات</button>
                    ${i.status === 'new' ? `<button class="btn btn-sm btn-primary" onclick="AdminResearchFeedback.setStatus(${i.id},'seen')">دیده‌شد</button>` : ''}
                  </td>
                </tr>`).join('')}
            </tbody>
          </table>
          ${pager(this, 'AdminResearchFeedback.reload')}`}
        </div>
      </div>`;
    },
    async view(id) {
      const item = (this.data?.items || []).find((x) => x.id === id);
      if (!item) return;
      openModal(`
        <div class="modal-head"><b>${AdminUI.esc(item.subject)}</b></div>
        <div class="modal-body">
          <dl class="kv">
            <dt>نماینده</dt><dd>${AdminUI.esc(item.authorName || '—')} <span dir="ltr">${AdminUI.esc(item.authorPhone || '')}</span></dd>
            <dt>نوع</dt><dd>${AdminUI.esc(item.kindLabel || item.kind)}</dd>
            <dt>حوزه</dt><dd>${AdminUI.esc(item.domainKey || '—')}</dd>
            <dt>وضعیت</dt><dd>${AdminUI.esc(item.statusLabel || item.status)}</dd>
            <dt>زمان</dt><dd dir="ltr">${AdminUI.esc(item.createdAt || '—')}</dd>
            <dt>متن</dt><dd style="white-space:pre-wrap">${AdminUI.esc(item.body || '')}</dd>
            <dt>یادداشت ادمین</dt><dd>${AdminUI.esc(item.adminNote || '—')}</dd>
          </dl>
        </div>
        <div class="modal-foot">
          <button class="btn btn-primary" onclick="AdminResearchFeedback.setStatus(${item.id},'seen');closeModal()">علامت دیده‌شده</button>
          <button class="btn" onclick="AdminResearchFeedback.setStatus(${item.id},'archived');closeModal()">بایگانی</button>
          <button class="btn" onclick="closeModal()">بستن</button>
        </div>`);
      if (item.status === 'new') {
        try { await AdminApi.patch('/api/admin/research-feedback/' + id, { status: 'seen' }); } catch (_) {}
      }
    },
    async setStatus(id, status) {
      try {
        await AdminApi.patch('/api/admin/research-feedback/' + id, { status });
        toast('وضعیت به‌روز شد');
        this.load();
      } catch (e) { toast(e.message); }
    },
    reload(page) {
      this.q = document.getElementById('rcfQ')?.value ?? this.q;
      return this.load(page);
    },
    onShown() { if (!this.data) this.load(1); },
  };

  global.AdminMedia = media;
  global.AdminInterviews = interviews;
  global.AdminLaws = laws;
  global.AdminLawGameAnalytics = analytics;
  global.AdminResearchFeedback = researchFeedback;
})(window);
