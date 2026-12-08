/* پارلینک ادمین — ماژول مجلس و آرا */
(function (global) {
  'use strict';

  function pager(state, reloadFn) {
    const totalPages = state.totalPages || 1;
    return `<div class="toolbar" style="margin-top:12px">
      <button class="btn btn-sm" ${state.page <= 1 ? 'disabled' : ''} onclick="${reloadFn}(${state.page - 1})">قبلی</button>
      <span class="chip chip-neutral">صفحه ${AdminUI.toFa(state.page)} از ${AdminUI.toFa(totalPages)} · ${AdminUI.toFa(state.total || 0)} مورد</span>
      <button class="btn btn-sm" ${state.page >= totalPages ? 'disabled' : ''} onclick="${reloadFn}(${state.page + 1})">بعدی</button>
    </div>`;
  }

  function resultBadge(result) {
    switch (result) {
      case 'for':
        return '<span class="chip chip-success">موافق</span>';
      case 'against':
        return '<span class="chip chip-danger">مخالف</span>';
      case 'abstain':
        return '<span class="chip chip-amber">ممتنع</span>';
      case 'unavailable':
        return '<span class="chip chip-neutral">غایب / بدون رای</span>';
      default:
        return result ? `<span class="chip chip-neutral">${AdminUI.esc(result)}</span>` : '—';
    }
  }

  function syncStatusBadge(status) {
    switch (status) {
      case 'success':
        return '<span class="chip chip-success">موفق</span>';
      case 'running':
        return '<span class="chip chip-blue">در حال اجرا...</span>';
      case 'failed':
        return '<span class="chip chip-danger">خطا</span>';
      default:
        return `<span class="chip chip-neutral">${AdminUI.esc(status)}</span>`;
    }
  }

  const parliament = {
    tab: 'catalog', // catalog | sync | votes

    // Catalog state
    catalog: {
      page: 1,
      q: '',
      data: null,
      loading: false,
      error: null,
      total: 0,
      totalPages: 1,
    },

    // Sync runs state
    sync: {
      data: null,
      loading: false,
      error: null,
      syncing: false,
    },

    // Votes & stances state
    votes: {
      page: 1,
      q: '',
      type: '',
      data: null,
      loading: false,
      error: null,
      total: 0,
      totalPages: 1,
    },

    setTab(t) {
      this.tab = t;
      global.rerender();
      if (t === 'catalog' && !this.catalog.data) this.loadCatalog(1);
      if (t === 'sync' && !this.sync.data) this.loadSyncRuns();
      if (t === 'votes' && !this.votes.data) this.loadVotes(1);
    },

    onShown() {
      if (this.tab === 'catalog') this.loadCatalog(1);
      else if (this.tab === 'sync') this.loadSyncRuns();
      else if (this.tab === 'votes') this.loadVotes(1);
    },

    async loadCatalog(page) {
      if (page) this.catalog.page = page;
      this.catalog.loading = true;
      this.catalog.error = null;
      global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.catalog.page), perPage: '20' });
        if (this.catalog.q) qs.set('q', this.catalog.q);
        this.catalog.data = await AdminApi.get('/api/admin/representatives?' + qs.toString());
        this.catalog.page = this.catalog.data.page || 1;
        this.catalog.total = this.catalog.data.total || 0;
        this.catalog.totalPages = this.catalog.data.totalPages || 1;
      } catch (e) {
        this.catalog.error = e.message || 'خطا در بارگذاری کاتالوگ نمایندگان';
        this.catalog.data = null;
      } finally {
        this.catalog.loading = false;
        global.rerender();
      }
    },

    async loadSyncRuns() {
      this.sync.loading = true;
      this.sync.error = null;
      global.rerender();
      try {
        const res = await AdminApi.get('/api/admin/representatives/sync-runs');
        this.sync.data = res.items || [];
      } catch (e) {
        this.sync.error = e.message || 'خطا در بارگذاری تاریخچه همگام‌سازی';
        this.sync.data = null;
      } finally {
        this.sync.loading = false;
        global.rerender();
      }
    },

    async triggerSync() {
      if (!confirm('آیا مایل به شروع فرایند همگام‌سازی کاتالوگ با پرتال مجلس شورای اسلامی هستید؟ این فرایند ممکن است چند لحظه طول بکشد.')) return;
      this.sync.syncing = true;
      global.rerender();
      try {
        const res = await AdminApi.post('/api/admin/representatives/sync');
        toast('همگام‌سازی نمایندگان مجلس آغاز/انجام شد');
        await this.loadSyncRuns();
        if (this.catalog.data) await this.loadCatalog(1);
      } catch (e) {
        toast('خطا در همگام‌سازی: ' + (e.message || 'ناموفق'));
      } finally {
        this.sync.syncing = false;
        global.rerender();
      }
    },

    async loadVotes(page) {
      if (page) this.votes.page = page;
      this.votes.loading = true;
      this.votes.error = null;
      global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.votes.page), perPage: '20' });
        if (this.votes.q) qs.set('q', this.votes.q);
        if (this.votes.type) qs.set('type', this.votes.type);
        this.votes.data = await AdminApi.get('/api/admin/rep-votes?' + qs.toString());
        this.votes.page = this.votes.data.page || 1;
        this.votes.total = this.votes.data.total || 0;
        this.votes.totalPages = this.votes.data.totalPages || 1;
      } catch (e) {
        this.votes.error = e.message || 'خطا در بارگذاری آرا و مواضع';
        this.votes.data = null;
      } finally {
        this.votes.loading = false;
        global.rerender();
      }
    },

    render() {
      const tabs = `
        <div class="toolbar" style="margin-bottom:16px">
          <button class="btn btn-sm ${this.tab === 'catalog' ? 'btn-primary' : ''}" onclick="AdminParliament.setTab('catalog')">🏛 کاتالوگ مجلس</button>
          <button class="btn btn-sm ${this.tab === 'sync' ? 'btn-primary' : ''}" onclick="AdminParliament.setTab('sync')">⟳ وضعیت همگام‌سازی با مجلس</button>
          <button class="btn btn-sm ${this.tab === 'votes' ? 'btn-primary' : ''}" onclick="AdminParliament.setTab('votes')">🗳 آرا و مواضع ثبت‌شده</button>
        </div>`;

      if (this.tab === 'catalog') return tabs + this.renderCatalog();
      if (this.tab === 'sync') return tabs + this.renderSync();
      return tabs + this.renderVotes();
    },

    renderCatalog() {
      if (this.catalog.loading && !this.catalog.data) return AdminUI.loadingBlock();
      if (this.catalog.error && !this.catalog.data) return AdminUI.errorBlock(this.catalog.error, 'AdminParliament.loadCatalog');
      const items = this.catalog.data?.items || [];
      return `
        <div class="panel">
          <div class="panel-head">
            <b>کاتالوگ نمایندگان مجلس شورای اسلامی</b>
            <span class="spacer"></span>
            <span class="chip chip-blue">${AdminUI.toFa(this.catalog.total)} نماینده</span>
            <button class="btn btn-sm btn-outline" onclick="AdminParliament.triggerSync()" ${this.sync.syncing ? 'disabled' : ''}>
              ${this.sync.syncing ? 'در حال همگام‌سازی...' : '⟳ همگام‌سازی با مجلس'}
            </button>
          </div>
          <div class="panel-body">
            <div class="toolbar">
              ${AdminUI.filterField('جستجو', `<div class="search"><span style="color:var(--text-3)">⌕</span>
                <input id="parlCatalogSearch" placeholder="نام نماینده یا حوزه انتخابیه…" value="${AdminUI.esc(this.catalog.q)}"
                  onkeydown="if(event.key==='Enter'){AdminParliament.catalog.q=this.value;AdminParliament.loadCatalog(1)}"></div>`)}
              <button class="btn btn-sm" onclick="AdminParliament.catalog.q=document.getElementById('parlCatalogSearch')?.value||'';AdminParliament.loadCatalog(1)">جستجو</button>
            </div>
            ${items.length === 0 ? AdminUI.emptyBlock('نماینده‌ای در کاتالوگ یافت نشد') : `
            <table class="tbl">
              <thead>
                <tr>
                  <th>تصویر</th>
                  <th>نام و نام خانوادگی</th>
                  <th>استان</th>
                  <th>حوزه انتخابیه</th>
                  <th>کمیسیون‌ها</th>
                </tr>
              </thead>
              <tbody>
                ${items.map((r) => `
                  <tr>
                    <td>
                      ${r.photoUrl || r.avatarUrl ? `<img src="${AdminUI.esc(r.photoUrl || r.avatarUrl)}" alt="" style="width:38px;height:38px;border-radius:50%;object-fit:cover;border:1px solid var(--border)">` : `<span class="chip chip-neutral" style="width:38px;height:38px;border-radius:50%;display:inline-flex;align-items:center;justify-content:center;font-weight:700">🏛</span>`}
                    </td>
                    <td><b>${AdminUI.esc(r.fullName || '—')}</b><div style="font-size:11px;color:var(--text-3)">#${AdminUI.toFa(r.id)}</div></td>
                    <td style="color:var(--text-2)">${AdminUI.esc(r.province || '—')}</td>
                    <td style="color:var(--text-2)">${AdminUI.esc(r.district || r.constituency || '—')}</td>
                    <td style="max-width:240px;color:var(--text-3);font-size:12px">${AdminUI.esc(Array.isArray(r.commissions) ? r.commissions.join('، ') : (r.commissions || '—'))}</td>
                  </tr>`).join('')}
              </tbody>
            </table>
            ${pager(this.catalog, 'AdminParliament.loadCatalog')}`}
          </div>
        </div>`;
    },

    renderSync() {
      if (this.sync.loading && !this.sync.data) return AdminUI.loadingBlock();
      if (this.sync.error && !this.sync.data) return AdminUI.errorBlock(this.sync.error, 'AdminParliament.loadSyncRuns');
      const items = this.sync.data || [];
      return `
        <div class="panel">
          <div class="panel-head">
            <b>سوابق همگام‌سازی دوره‌ای با پایگاه مجلس</b>
            <span class="spacer"></span>
            <button class="btn btn-sm btn-primary" onclick="AdminParliament.triggerSync()" ${this.sync.syncing ? 'disabled' : ''}>
              ${this.sync.syncing ? 'در حال فراخوانی...' : '⟳ اجرای همگام‌سازی اسکرپر'}
            </button>
            <button class="btn btn-sm" onclick="AdminParliament.loadSyncRuns()">بازنشانی</button>
          </div>
          <div class="panel-body">
            <p style="margin-bottom:16px;color:var(--text-2);font-size:13px">
              اسکرپر اختصاصی پارلینک کاتالوگ نمایندگان، حوزه‌های انتخابیه و تصاویر رسمی را از پورتال مجلس واکشی و به‌روزرسانی می‌کند.
            </p>
            ${items.length === 0 ? AdminUI.emptyBlock('هنوز سابقه همگام‌سازی برای نمایندگان ثبت نشده است') : `
            <table class="tbl">
              <thead>
                <tr>
                  <th>شناسه</th>
                  <th>زمان شروع</th>
                  <th>زمان پایان</th>
                  <th>وضعیت</th>
                  <th>صفحات اسکن</th>
                  <th>یافت‌شده</th>
                  <th>ذخیره‌شده</th>
                  <th>تصاویر</th>
                  <th>پیام / خطا</th>
                </tr>
              </thead>
              <tbody>
                ${items.map((run) => `
                  <tr>
                    <td><b>#${AdminUI.toFa(run.id)}</b></td>
                    <td dir="ltr" style="font-size:12px">${AdminUI.esc(run.startedAt || '—')}</td>
                    <td dir="ltr" style="font-size:12px">${AdminUI.esc(run.finishedAt || '—')}</td>
                    <td>${syncStatusBadge(run.status)}</td>
                    <td>${AdminUI.toFa(run.pagesScanned || 0)}</td>
                    <td><b style="color:var(--primary-dark)">${AdminUI.toFa(run.repsFound || 0)}</b></td>
                    <td><b style="color:var(--success)">${AdminUI.toFa(run.repsSaved || 0)}</b></td>
                    <td>${AdminUI.toFa(run.photosSaved || 0)}</td>
                    <td style="font-size:12px;color:${run.errorMessage ? 'var(--error)' : 'var(--text-3)'}">${AdminUI.esc(run.errorMessage || 'بدون خطا')}</td>
                  </tr>`).join('')}
              </tbody>
            </table>`}
          </div>
        </div>`;
    },

    renderVotes() {
      if (this.votes.loading && !this.votes.data) return AdminUI.loadingBlock();
      if (this.votes.error && !this.votes.data) return AdminUI.errorBlock(this.votes.error, 'AdminParliament.loadVotes');
      const items = this.votes.data?.items || [];
      return `
        <div class="panel">
          <div class="panel-head">
            <b>آرا و مواضع ثبت‌شده نمایندگان مجلس</b>
            <span class="spacer"></span>
            <span class="chip chip-purple">${AdminUI.toFa(this.votes.total)} مورد</span>
            <button class="btn btn-sm" onclick="AdminParliament.loadVotes(1)">بازنشانی</button>
          </div>
          <div class="panel-body">
            <div class="toolbar">
              ${AdminUI.filterField('جستجو', `<div class="search"><span style="color:var(--text-3)">⌕</span>
                <input id="parlVotesSearch" placeholder="عنوان طرح، لایحه، موضع یا نام نماینده…" value="${AdminUI.esc(this.votes.q)}"
                  onkeydown="if(event.key==='Enter'){AdminParliament.votes.q=this.value;AdminParliament.loadVotes(1)}"></div>`)}
              ${AdminUI.filterField('نوع ثبت', `<select class="select" onchange="AdminParliament.votes.type=this.value;AdminParliament.loadVotes(1)">
                <option value="" ${this.votes.type === '' ? 'selected' : ''}>همه انواع</option>
                <option value="vote" ${this.votes.type === 'vote' ? 'selected' : ''}>رای رسمی به طرح/لایحه</option>
                <option value="stance" ${this.votes.type === 'stance' ? 'selected' : ''}>موضع‌گیری و اعلام نظر</option>
              </select>`)}
              <button class="btn btn-sm" onclick="AdminParliament.votes.q=document.getElementById('parlVotesSearch')?.value||'';AdminParliament.loadVotes(1)">جستجو</button>
            </div>
            ${items.length === 0 ? AdminUI.emptyBlock('هیچ رای یا موضعی یافت نشد') : `
            <table class="tbl">
              <thead>
                <tr>
                  <th>نماینده</th>
                  <th>نوع</th>
                  <th>عنوان طرح / موضوع</th>
                  <th>نتیجه رای</th>
                  <th>مرحله</th>
                  <th>منبع / استناد</th>
                  <th>تاریخ</th>
                </tr>
              </thead>
              <tbody>
                ${items.map((v) => `
                  <tr>
                    <td>
                      <b>${AdminUI.esc(v.repName)}</b>
                      <div style="font-size:11px;color:var(--text-3)">حوزه: ${AdminUI.esc(v.district)}</div>
                    </td>
                    <td>
                      <span class="chip ${v.entryType === 'vote' ? 'chip-blue' : 'chip-purple'}">
                        ${v.entryType === 'vote' ? 'رای رسمی' : 'اعلام موضع'}
                      </span>
                    </td>
                    <td>
                      <b style="color:var(--text)">${AdminUI.esc(v.title)}</b>
                      ${v.body ? `<div style="font-size:12px;color:var(--text-2);margin-top:4px;max-width:320px">${AdminUI.esc(v.body)}</div>` : ''}
                    </td>
                    <td>${v.entryType === 'vote' ? resultBadge(v.voteResult) : '<span style="color:var(--text-3)">—</span>'}</td>
                    <td style="color:var(--text-2);font-size:12px">${AdminUI.esc(v.stageLabel || '—')}</td>
                    <td style="font-size:12px">
                      ${v.sourceUrl ? `<a href="${AdminUI.esc(v.sourceUrl)}" target="_blank" rel="noopener" style="color:var(--primary);text-decoration:none">${AdminUI.esc(v.sourceLabel || 'مشاهده منبع')} ↗</a>` : AdminUI.esc(v.sourceLabel || '—')}
                    </td>
                    <td dir="ltr" style="font-size:12px;color:var(--text-3)">${AdminUI.esc(v.publishedAt ? v.publishedAt.slice(0, 10) : '—')}</td>
                  </tr>`).join('')}
              </tbody>
            </table>
            ${pager(this.votes, 'AdminParliament.loadVotes')}`}
          </div>
        </div>`;
    },
  };

  global.AdminParliament = parliament;
})(window);
