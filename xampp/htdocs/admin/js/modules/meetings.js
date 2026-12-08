/* ماژول مدیریت ملاقات‌های حضوری و آنلاین در پنل ادمین */
(function (global) {
  'use strict';

  const state = {
    page: 1,
    status: '',
    data: null,
    loading: false,
    error: null,
  };

  async function load(page) {
    if (page) state.page = page;
    state.loading = true;
    state.error = null;
    if (global.rerender) global.rerender();
    try {
      const qs = new URLSearchParams({
        page: String(state.page),
        limit: '20',
      });
      if (state.status) qs.set('status', state.status);
      const res = await AdminApi.get('/api/admin/meetings?' + qs.toString());
      state.data = res;
    } catch (e) {
      state.error = e.message || 'خطا در بارگذاری ملاقات‌ها';
      state.data = null;
    } finally {
      state.loading = false;
      if (global.rerender) global.rerender();
    }
  }

  function getStatusBadge(status) {
    switch (status) {
      case 'confirmed':
        return '<span class="chip chip-success">تأیید شده</span>';
      case 'offered':
        return '<span class="chip chip-info">پیشنهاد زمان</span>';
      case 'completed':
        return '<span class="chip chip-purple">انجام شد</span>';
      case 'cancelled':
        return '<span class="chip chip-error">لغو شده</span>';
      case 'pending':
      default:
        return '<span class="chip chip-amber">در انتظار بررسی</span>';
    }
  }

  function render() {
    if (state.loading && !state.data) return AdminUI.loadingBlock();
    if (state.error && !state.data) return AdminUI.errorBlock(state.error, 'AdminMeetings.reload');

    const items = state.data?.meetings || [];
    const pagination = state.data?.pagination || { page: 1, totalPages: 1, total: 0 };

    return `
      <div class="panel">
        <div class="panel-head">
          <b>مدیریت ملاقات‌های حضوری و برخط</b>
          <span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminMeetings.reload()">⟳ بازنشانی</button>
        </div>
        <div class="panel-body">
          <div class="toolbar" style="margin-bottom:16px;">
            ${AdminUI.filterField('فیلتر وضعیت', `
              <select class="select" onchange="AdminMeetings.onStatusChange(this.value)">
                <option value="" ${state.status === '' ? 'selected' : ''}>همه وضعیت‌ها</option>
                <option value="pending" ${state.status === 'pending' ? 'selected' : ''}>در انتظار بررسی</option>
                <option value="offered" ${state.status === 'offered' ? 'selected' : ''}>پیشنهاد زمان شده</option>
                <option value="confirmed" ${state.status === 'confirmed' ? 'selected' : ''}>قطعی شده</option>
                <option value="completed" ${state.status === 'completed' ? 'selected' : ''}>تکمیل شده</option>
                <option value="cancelled" ${state.status === 'cancelled' ? 'selected' : ''}>لغو شده</option>
              </select>
            `)}
            <span class="spacer"></span>
            <span class="chip chip-neutral">مجموع: ${AdminUI.toFa(pagination.total || items.length)} ملاقات</span>
          </div>

          ${items.length === 0 ? AdminUI.emptyBlock('ملاقاتی در این وضعیت یافت نشد') : `
            <table class="tbl">
              <thead>
                <tr>
                  <th>شناسه</th>
                  <th>شهروند متقاضی</th>
                  <th>نماینده مخاطب</th>
                  <th>موضوع و شرح</th>
                  <th>زمان پیشنهادی</th>
                  <th>نوع و لینک</th>
                  <th>وضعیت</th>
                  <th>اقدام</th>
                </tr>
              </thead>
              <tbody>
                ${items.map(m => `
                  <tr>
                    <td><b>#${AdminUI.toFa(m.id)}</b></td>
                    <td>
                      <div><b>${AdminUI.esc(m.citizen_name || 'شهروند ناشناس')}</b></div>
                      <div style="font-size:11px;color:var(--text-3)">کاربر #${AdminUI.toFa(m.citizen_user_id)}</div>
                    </td>
                    <td>
                      <div><b>${AdminUI.esc(m.rep_name || 'نماینده')}</b></div>
                      <div style="font-size:11px;color:var(--text-3)">نماینده #${AdminUI.toFa(m.rep_user_id)}</div>
                    </td>
                    <td style="max-width:240px">
                      <div style="font-weight:600">${AdminUI.esc(m.subject || 'بدون موضوع')}</div>
                      <div style="font-size:12px;color:var(--text-2);overflow:hidden;text-overflow:ellipsis;white-space:nowrap">${AdminUI.esc(m.description || '—')}</div>
                    </td>
                    <td>
                      <div>${AdminUI.esc(m.preferred_date || '—')}</div>
                      <div style="font-size:11px;color:var(--text-3)">ساعت: ${AdminUI.esc(m.preferred_time || '—')}</div>
                    </td>
                    <td>
                      <span class="chip ${m.meeting_type === 'online' ? 'chip-info' : 'chip-neutral'}">
                        ${m.meeting_type === 'online' ? 'برخط' : 'حضوری'}
                      </span>
                      ${m.meeting_link ? `<div style="font-size:11px;margin-top:4px"><a href="${AdminUI.esc(m.meeting_link)}" target="_blank" rel="noopener">لینک ورود</a></div>` : ''}
                    </td>
                    <td>${getStatusBadge(m.status)}</td>
                    <td style="white-space:nowrap">
                      <button class="btn btn-sm" onclick="AdminMeetings.editMeeting(${m.id}, '${m.status}', '${AdminUI.esc(m.meeting_link || '')}')">تغییر وضعیت</button>
                    </td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
          `}
        </div>
      </div>
    `;
  }

  async function view(id) {
    try {
      let m = null;
      if (state.data && Array.isArray(state.data.meetings)) {
        m = state.data.meetings.find(x => Number(x.id) === Number(id));
      }
      if (!m) {
        const res = await AdminApi.get('/api/admin/meetings?limit=100');
        m = (res.meetings || []).find(x => Number(x.id) === Number(id));
      }
      if (!m) {
        AdminUI.toast('ملاقات پیدا نشد', 'error');
        return;
      }

      openModal(`
        <div class="modal-head"><b>مدیریت ملاقات #${AdminUI.toFa(m.id)}</b><button class="x" onclick="closeModal()">×</button></div>
        <div class="modal-body">
          <h3 style="margin:0 0 10px;font-size:16px">${AdminUI.esc(m.subject || 'بدون موضوع')}</h3>
          <dl class="kv">
            <dt>شهروند</dt><dd>${AdminUI.esc(m.citizen_name || 'شهروند ناشناس')} <span style="font-size:11px;color:var(--text-3)">(#${AdminUI.toFa(m.citizen_user_id)})</span></dd>
            <dt>نماینده</dt><dd>${AdminUI.esc(m.rep_name || 'نماینده')} <span style="font-size:11px;color:var(--text-3)">(#${AdminUI.toFa(m.rep_user_id)})</span></dd>
            <dt>نوع ملاقات</dt><dd>${m.meeting_type === 'online' ? '<span class="chip chip-info">برخط</span>' : '<span class="chip chip-neutral">حضوری</span>'}</dd>
            <dt>زمان پیشنهادی</dt><dd>${AdminUI.esc(m.preferred_date || '—')} ساعت ${AdminUI.esc(m.preferred_time || '—')}</dd>
            <dt>وضعیت فعلی</dt><dd>${getStatusBadge(m.status)}</dd>
            ${m.meeting_link ? `<dt>لینک جلسه</dt><dd><a href="${AdminUI.esc(m.meeting_link)}" target="_blank" rel="noopener">${AdminUI.esc(m.meeting_link)}</a></dd>` : ''}
            <dt>تاریخ ثبت</dt><dd>${AdminUI.esc(m.created_at || '—')}</dd>
          </dl>
          <div style="margin-top:12px">
            <b style="display:block;margin-bottom:6px">شرح درخواست</b>
            <div style="white-space:pre-wrap;background:var(--bg-2,#f6f7f9);padding:10px 12px;border-radius:10px;border:1px solid var(--border,#e5e7eb);line-height:1.7">${AdminUI.esc(m.description || '—')}</div>
          </div>
        </div>
        <div class="modal-foot">
          <button class="btn btn-primary" onclick="closeModal();AdminMeetings.editMeeting(${m.id}, '${m.status}', '${AdminUI.esc(m.meeting_link || '')}')">تغییر وضعیت و تنظیمات</button>
          <button class="btn" onclick="closeModal()">بستن</button>
        </div>
      `);
    } catch (e) {
      AdminUI.toast('خطا: ' + (e.message || 'ناموفق'), 'error');
    }
  }

  async function editMeeting(id, currentStatus, currentLink) {
    const data = await AdminUI.formModal({
      title: 'مدیریت و تغییر وضعیت ملاقات',
      submitLabel: 'ذخیره تغییرات',
      fields: [
        {
          name: 'status',
          label: 'وضعیت ملاقات',
          type: 'select',
          required: true,
          value: currentStatus || 'pending',
          options: [
            { value: 'pending', label: 'در انتظار بررسی' },
            { value: 'offered', label: 'پیشنهاد زمان جدید' },
            { value: 'confirmed', label: 'تأیید شده' },
            { value: 'completed', label: 'انجام شده' },
            { value: 'cancelled', label: 'لغو شده' },
          ],
        },
        {
          name: 'meeting_link',
          label: 'لینک جلسه مجازی (اختیاری)',
          type: 'text',
          value: currentLink || '',
          placeholder: 'https://...',
        },
      ],
    });
    if (!data) return;

    try {
      await AdminApi.patch('/api/admin/meetings/' + id, {
        status: data.status,
        meeting_link: data.meeting_link || '',
      });
      AdminUI.toast('وضعیت ملاقات با موفقیت به‌روزرسانی شد');
      load();
    } catch (e) {
      AdminUI.toast('خطا: ' + (e.message || 'عملیات ناموفق بود'), 'error');
    }
  }

  global.AdminMeetings = {
    render,
    onShown: () => load(),
    reload: () => load(),
    onStatusChange: (val) => {
      state.status = val;
      load(1);
    },
    editMeeting,
    view,
  };
})(window);
