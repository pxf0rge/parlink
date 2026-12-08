/* ماژول اعلان‌ها و پیام‌های سراسری در پنل ادمین */
(function (global) {
  'use strict';

  const state = {
    data: null,
    loading: false,
    error: null,
    sending: false,
    form: {
      title: '',
      body: '',
      category: 'system',
      target: 'all',
    },
  };

  async function load() {
    state.loading = true;
    state.error = null;
    if (global.rerender) global.rerender();
    try {
      const res = await AdminApi.get('/api/admin/notifications/recent?limit=40');
      state.data = res;
    } catch (e) {
      state.error = e.message || 'خطا در بارگذاری اعلان‌ها';
      state.data = null;
    } finally {
      state.loading = false;
      if (global.rerender) global.rerender();
    }
  }

  async function sendBroadcast() {
    const f = state.form;
    const title = (document.getElementById('notifTitle')?.value || '').trim();
    const body = (document.getElementById('notifBody')?.value || '').trim();
    const category = document.getElementById('notifCategory')?.value || 'system';
    const target = document.getElementById('notifTarget')?.value || 'all';

    if (!title || !body) {
      AdminUI.toast('لطفاً عنوان و متن پیام اعلان را وارد کنید.', 'error');
      return;
    }

    const targetLabel = target === 'all' ? 'همه کاربران فعال' : (target === 'citizens' ? 'تمامی شهروندان' : 'تمامی نمایندگان');
    if (!confirm(`آیا از ارسال این اعلان سراسری به «${targetLabel}» اطمینان دارید؟`)) {
      return;
    }

    state.sending = true;
    try {
      const res = await AdminApi.post('/api/admin/notifications/broadcast', {
        title,
        body,
        category,
        target,
      });
      AdminUI.toast(res.message || 'اعلان با موفقیت ارسال شد.');
      state.form = { title: '', body: '', category: 'system', target: 'all' };
      const tInput = document.getElementById('notifTitle');
      const bInput = document.getElementById('notifBody');
      if (tInput) tInput.value = '';
      if (bInput) bInput.value = '';
      load();
    } catch (e) {
      AdminUI.toast('خطا در ارسال اعلان: ' + (e.message || 'عملیات ناموفق بود'), 'error');
    } finally {
      state.sending = false;
      if (global.rerender) global.rerender();
    }
  }

  function render() {
    const items = state.data?.notifications || [];

    return `
      <div class="panel" style="margin-bottom:20px;">
        <div class="panel-head">
          <b>ارسال اعلان همگانی جدید (Broadcast Notification)</b>
          <span class="spacer"></span>
          <span class="chip chip-info">اطلاع‌رسانی فوری به کلاینت‌ها</span>
        </div>
        <div class="panel-body">
          <div class="form-grid" style="margin-bottom:12px;">
            <div class="field">
              <label for="notifTitle">عنوان اعلان <em>*</em></label>
              <input id="notifTitle" placeholder="مثال: برگزاری جلسه برخط حوزه انتخابیه" value="${AdminUI.esc(state.form.title)}">
            </div>
            <div class="field">
              <label for="notifTarget">مخاطبان هدف <em>*</em></label>
              <select id="notifTarget">
                <option value="all">همه کاربران فعال (شهروندان + نمایندگان)</option>
                <option value="citizens">فقط شهروندان</option>
                <option value="representatives">فقط نمایندگان مجلس</option>
              </select>
            </div>
            <div class="field">
              <label for="notifCategory">دسته‌بندی اعلان</label>
              <select id="notifCategory">
                <option value="system">پیام سیستمی و عمومی</option>
                <option value="sessions">جلسات مجازی و لایو</option>
                <option value="requests">پیشنهادها و مطالبات</option>
                <option value="laws">مصوبات و قوانین</option>
              </select>
            </div>
            <div class="field" style="grid-column: 1 / -1;">
              <label for="notifBody">متن اعلان <em>*</em></label>
              <textarea id="notifBody" rows="3" placeholder="متن پیام اعلان جهت نمایش در صندوق اعلان‌های کاربران...">${AdminUI.esc(state.form.body)}</textarea>
            </div>
          </div>
          <div style="display:flex; justify-content:flex-end;">
            <button class="btn btn-primary" onclick="AdminNotifications.sendBroadcast()" ${state.sending ? 'disabled' : ''}>
              ${state.sending ? 'در حال ارسال اعلان...' : '✉ ارسال همگانی اعلان'}
            </button>
          </div>
        </div>
      </div>

      <div class="panel">
        <div class="panel-head">
          <b>تاریخچه آخرین اعلان‌های سیستم</b>
          <span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminNotifications.reload()">⟳ بازنشانی</button>
        </div>
        <div class="panel-body">
          ${state.loading && !state.data ? AdminUI.loadingBlock() : ''}
          ${state.error && !state.data ? AdminUI.errorBlock(state.error, 'AdminNotifications.reload') : ''}
          ${!state.loading && items.length === 0 ? AdminUI.emptyBlock('اعلان ارسالی در سیستم ثبت نشده است') : ''}
          ${items.length > 0 ? `
            <table class="tbl">
              <thead>
                <tr>
                  <th>شناسه</th>
                  <th>کاربر دریافت‌کننده</th>
                  <th>نقش</th>
                  <th>عنوان اعلان</th>
                  <th>متن</th>
                  <th>دسته‌بندی</th>
                  <th>وضعیت مطالعه</th>
                  <th>زمان ثبت</th>
                </tr>
              </thead>
              <tbody>
                ${items.map(n => `
                  <tr>
                    <td>#${AdminUI.toFa(n.id)}</td>
                    <td>
                      <div><b>${AdminUI.esc(n.fullName || 'کاربر')}</b></div>
                      <div style="font-size:11px;color:var(--text-3)">${AdminUI.esc(n.phoneNumber || '—')}</div>
                    </td>
                    <td><span class="chip chip-neutral">${AdminUI.esc(n.role || '—')}</span></td>
                    <td style="font-weight:600">${AdminUI.esc(n.title)}</td>
                    <td style="max-width:260px;font-size:12px;color:var(--text-2);overflow:hidden;text-overflow:ellipsis;white-space:nowrap">
                      ${AdminUI.esc(n.body)}
                    </td>
                    <td><span class="chip chip-purple">${AdminUI.esc(n.category)}</span></td>
                    <td>${n.read ? '<span class="chip chip-success">خوانده شده</span>' : '<span class="chip chip-amber">جدید</span>'}</td>
                    <td style="font-size:12px;color:var(--text-3)">${AdminUI.esc(n.timeLabel || n.createdAt)}</td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
          ` : ''}
        </div>
      </div>
    `;
  }

  global.AdminNotifications = {
    render,
    onShown: () => load(),
    reload: () => load(),
    sendBroadcast,
  };
})(window);
