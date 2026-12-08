/* پارلینک ادمین — جلسات مجازی و پخش زنده (فاز ۵) */
(function (global) {
  'use strict';

  const virtualSessions = {
    status: '',
    scope: '',
    q: '',
    data: null,
    loading: false,
    error: null,
    autoPollTimer: null,

    async load() {
      this.loading = true;
      this.error = null;
      global.rerender();
      try {
        const qs = new URLSearchParams({ limit: '100' });
        if (this.status) qs.set('status', this.status);
        if (this.scope) qs.set('scope', this.scope);
        const res = await AdminApi.get('/api/admin/virtual-sessions?' + qs.toString());
        this.data = res.sessions || [];
      } catch (e) {
        this.error = e.message || 'خطا در بارگذاری جلسات مجازی';
        this.data = null;
      } finally {
        this.loading = false;
        global.rerender();
      }
    },

    onShown() {
      this.load();
    },

    reload() {
      this.load();
    },

    filteredItems() {
      if (!this.data) return [];
      const query = (this.q || '').trim().toLowerCase();
      if (!query) return this.data;
      return this.data.filter((item) => {
        const title = (item.title || '').toLowerCase();
        const repName = (item.repName || '').toLowerCase();
        const district = (item.electoralDistrict || '').toLowerCase();
        return title.includes(query) || repName.includes(query) || district.includes(query);
      });
    },

    statusBadge(status) {
      switch (status) {
        case 'live':
          return '<span class="chip" style="background:#FDECEC;color:#E53935;font-weight:700">● در حال پخش زنده</span>';
        case 'scheduled':
          return '<span class="chip" style="background:#E6F5F3;color:#00A898">زمان‌بندی‌شده</span>';
        case 'ended':
          return '<span class="chip chip-neutral">پایان‌یافته</span>';
        case 'cancelled':
          return '<span class="chip" style="background:#FDECEC;color:#E53935">لغو‌شده</span>';
        default:
          return `<span class="chip chip-neutral">${AdminUI.esc(status)}</span>`;
      }
    },

    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminVirtualSessions.reload');

      const all = this.data || [];
      const items = this.filteredItems();

      const liveCount = all.filter((s) => s.status === 'live').length;
      const scheduledCount = all.filter((s) => s.status === 'scheduled').length;
      const endedCount = all.filter((s) => s.status === 'ended').length;
      const totalParticipants = all.reduce((sum, s) => sum + (s.totalParticipants || 0), 0);

      return `
      <div class="kpi-grid" style="display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:14px;margin-bottom:16px;">
        <div class="kpi-card" style="border-right:4px solid #E53935;background:var(--surface);padding:14px 18px;border-radius:var(--radius-md);box-shadow:var(--shadow-card);">
          <div style="font-size:12px;color:var(--text-2)">جلسات در حال پخش زنده</div>
          <div style="font-size:24px;font-weight:800;color:#E53935;margin-top:4px;">${AdminUI.toFa(liveCount)}</div>
        </div>
        <div class="kpi-card" style="border-right:4px solid var(--primary);background:var(--surface);padding:14px 18px;border-radius:var(--radius-md);box-shadow:var(--shadow-card);">
          <div style="font-size:12px;color:var(--text-2)">جلسات زمان‌بندی‌شده</div>
          <div style="font-size:24px;font-weight:800;color:var(--primary);margin-top:4px;">${AdminUI.toFa(scheduledCount)}</div>
        </div>
        <div class="kpi-card" style="border-right:4px solid var(--text-3);background:var(--surface);padding:14px 18px;border-radius:var(--radius-md);box-shadow:var(--shadow-card);">
          <div style="font-size:12px;color:var(--text-2)">جلسات پایان‌یافته</div>
          <div style="font-size:24px;font-weight:800;color:var(--text);margin-top:4px;">${AdminUI.toFa(endedCount)}</div>
        </div>
        <div class="kpi-card" style="border-right:4px solid var(--secondary);background:var(--surface);padding:14px 18px;border-radius:var(--radius-md);box-shadow:var(--shadow-card);">
          <div style="font-size:12px;color:var(--text-2)">مجموع کل شرکت‌کنندگان</div>
          <div style="font-size:24px;font-weight:800;color:var(--secondary);margin-top:4px;">${AdminUI.toFa(totalParticipants)}</div>
        </div>
      </div>

      <div class="panel">
        <div class="panel-head">
          <b>فهرست جلسات مجازی (مجلس و شورای شهر)</b>
          <span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminVirtualSessions.reload()">بروزرسانی ↻</button>
        </div>
        <div class="panel-body">
          <div class="toolbar" style="display:flex;gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:14px;">
            ${AdminUI.filterField('جستجو', `<div class="search"><span style="color:var(--text-3)">⌕</span>
              <input id="vsQ" placeholder="عنوان، نماینده، شورا یا شهر…" value="${AdminUI.esc(this.q)}"
                oninput="AdminVirtualSessions.q=this.value;global.rerender()"></div>`)}
            ${AdminUI.filterField('بخش', `<select class="select" onchange="AdminVirtualSessions.scope=this.value;AdminVirtualSessions.reload()">
              <option value="" ${this.scope===''?'selected':''}>همه بخش‌ها (مجلس و شورا)</option>
              <option value="parliament" ${this.scope==='parliament'?'selected':''}>مجلس شورای اسلامی</option>
              <option value="council" ${this.scope==='council'?'selected':''}>شورای اسلامی شهر</option>
            </select>`)}
            ${AdminUI.filterField('وضعیت', `<select class="select" onchange="AdminVirtualSessions.status=this.value;AdminVirtualSessions.reload()">
              <option value="" ${this.status===''?'selected':''}>همه وضعیت‌ها</option>
              <option value="live" ${this.status==='live'?'selected':''}>در حال پخش زنده (Live)</option>
              <option value="scheduled" ${this.status==='scheduled'?'selected':''}>زمان‌بندی‌شده (Scheduled)</option>
              <option value="ended" ${this.status==='ended'?'selected':''}>پایان‌یافته (Ended)</option>
              <option value="cancelled" ${this.status==='cancelled'?'selected':''}>لغو‌شده (Cancelled)</option>
            </select>`)}
          </div>

          ${items.length === 0 ? AdminUI.emptyBlock('جلسه‌ای یافت نشد.') : `
          <div style="overflow-x:auto;">
          <table class="tbl">
            <thead>
              <tr>
                <th>شناسه</th>
                <th>بخش</th>
                <th>جلسه</th>
                <th>میزبان / حوزه یا شهر</th>
                <th>زمان برگزاری</th>
                <th>وضعیت</th>
                <th>حاضرین / سقف</th>
                <th>ضبط</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${items.map((s) => `
                <tr>
                  <td><code style="font-size:12px;">#${s.id}</code></td>
                  <td>
                    ${s.scope === 'council'
                      ? '<span class="chip" style="background:#E8F8F5;color:#117A65;font-weight:700;">شورای شهر</span>'
                      : '<span class="chip" style="background:#F4ECF7;color:#8E44AD;font-weight:700;">مجلس</span>'}
                  </td>
                  <td>
                    <b>${AdminUI.esc(s.title)}</b>
                    ${s.description ? `<div style="font-size:11px;color:var(--text-2);max-width:260px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${AdminUI.esc(s.description)}</div>` : ''}
                  </td>
                  <td>
                    <div><b>${AdminUI.esc(s.repName)}</b></div>
                    <div style="font-size:11px;color:var(--text-3);">${AdminUI.esc(s.cityName || s.electoralDistrict || 'نامشخص')} ${s.hostRole ? `(${AdminUI.esc(s.hostRole)})` : ''}</div>
                  </td>
                  <td style="font-size:12px;direction:ltr;text-align:right;">
                    ${s.scheduledAt ? AdminUI.esc(s.scheduledAt) : (s.startedAt ? AdminUI.esc(s.startedAt) : '—')}
                  </td>
                  <td>${this.statusBadge(s.status)}</td>
                  <td>
                    ${s.status === 'live'
                      ? `<span style="color:#E53935;font-weight:700;">${AdminUI.toFa(s.liveParticipants)} زنده</span>`
                      : (s.status === 'ended'
                        ? `<span style="color:var(--text-2);">${AdminUI.toFa(s.totalParticipants || s.peakParticipants || 0)} نفر</span>`
                        : `<span>ظرفیت: ${s.maxParticipants ? AdminUI.toFa(s.maxParticipants) : 'نامحدود'}</span>`)}
                  </td>
                  <td>
                    ${s.recordingUrl
                      ? `<a href="${AdminUI.esc(s.recordingUrl)}" target="_blank" class="btn btn-sm" style="color:var(--primary);text-decoration:none;" title="مشاهده ضبط">▶ لینک</a>`
                      : '<span style="color:var(--text-3);font-size:11px;">ندارد</span>'}
                  </td>
                  <td>
                    <div style="display:flex;gap:6px;align-items:center;flex-wrap:wrap;">
                      <button class="btn btn-sm" onclick="AdminVirtualSessions.openInspect(${s.id})" title="مشاهده چت و پرسش‌ها">نظارت</button>
                      <button class="btn btn-sm" onclick="AdminVirtualSessions.openRecordingModal(${s.id}, '${AdminUI.esc(s.recordingUrl || '')}')" title="ثبت یا ویرایش لینک ضبط">ضبط</button>
                      ${s.status === 'live' ? `
                        <button class="btn btn-sm" style="color:#E53935;border-color:#E53935;" onclick="AdminVirtualSessions.confirmEnd(${s.id})">پایان اجباری</button>
                      ` : ''}
                      ${s.status === 'scheduled' ? `
                        <button class="btn btn-sm" style="color:#E53935;" onclick="AdminVirtualSessions.confirmCancel(${s.id})">لغو جلسه</button>
                      ` : ''}
                    </div>
                  </td>
                </tr>
              `).join('')}
            </tbody>
          </table>
          </div>
          `}
        </div>
      </div>
      `;
    },

    async confirmEnd(id) {
      if (!confirm(`آیا از پایان دادن اجباری به جلسه شماره #${id} اطمینان دارید؟`)) return;
      try {
        await AdminApi.post(`/api/virtual-sessions/${id}/end`, {});
        AdminUI.toast('جلسه با موفقیت به پایان رسید.', 'success');
        this.load();
      } catch (e) {
        AdminUI.toast(e.message || 'خطا در پایان جلسه', 'error');
      }
    },

    async confirmCancel(id) {
      if (!confirm(`آیا از لغو جلسه شماره #${id} اطمینان دارید؟`)) return;
      try {
        await AdminApi.post(`/api/virtual-sessions/${id}/cancel`, {});
        AdminUI.toast('جلسه لغو شد.', 'success');
        this.load();
      } catch (e) {
        AdminUI.toast(e.message || 'خطا در لغو جلسه', 'error');
      }
    },

    openRecordingModal(id, currentUrl) {
      const html = `
        <div style="padding:16px;">
          <h3 style="margin-bottom:12px;font-size:16px;">ثبت یا ویرایش لینک ضبط جلسه #${id}</h3>
          <p style="font-size:12px;color:var(--text-2);margin-bottom:14px;">
            لینک فایل ویدیویی یا استریم بازپخش جلسه (MP4 یا HLS یا هاست ویدیویی) را وارد کنید.
          </p>
          <div class="field">
            <label>لینک بازپخش ویدیویی (URL)</label>
            <input id="recUrlInput" type="url" dir="ltr" placeholder="https://example.com/recordings/session.mp4" value="${AdminUI.esc(currentUrl)}" style="width:100%;">
          </div>
          <div style="display:flex;gap:8px;justify-content:flex-end;margin-top:16px;">
            <button class="btn" onclick="AdminUI.closeModal()">انصراف</button>
            <button class="btn btn-primary" onclick="AdminVirtualSessions.saveRecording(${id})">ذخیره لینک</button>
          </div>
        </div>
      `;
      AdminUI.openModal(html);
    },

    async saveRecording(id) {
      const input = AdminUI.$('#recUrlInput');
      const url = input ? input.value.trim() : '';
      try {
        await AdminApi.patch(`/api/admin/virtual-sessions/${id}/recording`, { recordingUrl: url });
        AdminUI.closeModal();
        AdminUI.toast('لینک ضبط جلسه با موفقیت ثبت شد.', 'success');
        this.load();
      } catch (e) {
        AdminUI.toast(e.message || 'خطا در ذخیره لینک ضبط', 'error');
      }
    },

    async openInspect(id) {
      AdminUI.openModal(`
        <div style="padding:20px;text-align:center;">
          <div>در حال دریافت اطلاعات نظارتی جلسه #${id}…</div>
        </div>
      `);
      try {
        const [messagesRes, questionsRes] = await Promise.all([
          AdminApi.get(`/api/virtual-sessions/${id}/messages?limit=50`).catch(() => ({ messages: [] })),
          AdminApi.get(`/api/virtual-sessions/${id}/questions`).catch(() => ({ questions: [] })),
        ]);
        const messages = messagesRes.messages || [];
        const questions = questionsRes.questions || [];

        const html = `
          <div style="padding:16px;max-height:80vh;overflow-y:auto;">
            <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:16px;border-bottom:1px solid var(--divider);padding-bottom:10px;">
              <h3 style="font-size:16px;">نظارت بر تعاملات زنده جلسه #${id}</h3>
              <button class="btn btn-sm" onclick="AdminUI.closeModal()">بستن ✕</button>
            </div>

            <div style="display:grid;grid-template-columns:1fr 1fr;gap:16px;">
              <div>
                <h4 style="margin-bottom:10px;font-size:14px;color:var(--primary-dark);">پیام‌های چت زنده (${AdminUI.toFa(messages.length)})</h4>
                <div style="background:var(--bg);padding:10px;border-radius:var(--radius-md);max-height:360px;overflow-y:auto;display:flex;flex-direction:column;gap:8px;">
                  ${messages.length === 0 ? '<div style="color:var(--text-3);font-size:12px;text-align:center;padding:20px;">هیچ پیامی ثبت نشده است.</div>' : messages.map((m) => `
                    <div style="background:var(--surface);padding:8px 10px;border-radius:8px;border:1px solid var(--border);">
                      <div style="display:flex;justify-content:space-between;font-size:11px;color:var(--text-3);margin-bottom:4px;">
                        <b>${AdminUI.esc(m.authorName || 'کاربر')}</b>
                        <span>${AdminUI.esc(m.createdAt || '')}</span>
                      </div>
                      <div style="font-size:13px;color:var(--text);">${AdminUI.esc(m.body)}</div>
                    </div>
                  `).join('')}
                </div>
              </div>

              <div>
                <h4 style="margin-bottom:10px;font-size:14px;color:var(--secondary);">پرسش‌های مردمی Q&A (${AdminUI.toFa(questions.length)})</h4>
                <div style="background:var(--bg);padding:10px;border-radius:var(--radius-md);max-height:360px;overflow-y:auto;display:flex;flex-direction:column;gap:8px;">
                  ${questions.length === 0 ? '<div style="color:var(--text-3);font-size:12px;text-align:center;padding:20px;">هیچ پرسشی ثبت نشده است.</div>' : questions.map((q) => `
                    <div style="background:var(--surface);padding:8px 10px;border-radius:8px;border:1px solid var(--border);">
                      <div style="display:flex;justify-content:space-between;font-size:11px;color:var(--text-3);margin-bottom:4px;">
                        <b>${AdminUI.esc(q.authorName || 'شهروند')}</b>
                        <span>${AdminUI.toFa(q.likesCount || 0)} پسند</span>
                      </div>
                      <div style="font-size:13px;color:var(--text);margin-bottom:6px;">${AdminUI.esc(q.body)}</div>
                      ${q.isAnswered ? `
                        <div style="background:#E6F5F3;padding:6px 8px;border-radius:6px;font-size:12px;color:var(--primary-dark);">
                          <b>پاسخ:</b> ${AdminUI.esc(q.answerText || '')}
                        </div>
                      ` : '<div style="font-size:11px;color:var(--text-3);">هنوز پاسخ داده نشده</div>'}
                    </div>
                  `).join('')}
                </div>
              </div>
            </div>
          </div>
        `;
        AdminUI.openModal(html);
      } catch (e) {
        AdminUI.openModal(`
          <div style="padding:16px;">
            <p style="color:var(--error);">${AdminUI.esc(e.message || 'خطا در دریافت اطلاعات')}</p>
            <button class="btn" onclick="AdminUI.closeModal()">بستن</button>
          </div>
        `);
      }
    },
  };

  global.AdminVirtualSessions = virtualSessions;
})(window);
