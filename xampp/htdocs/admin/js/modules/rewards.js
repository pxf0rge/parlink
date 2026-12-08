/* ماژول امتیازها و پاداش‌های شهروندی در پنل ادمین */
(function (global) {
  'use strict';

  const state = {
    data: null,
    loading: false,
    error: null,
  };

  async function load() {
    state.loading = true;
    state.error = null;
    if (global.rerender) global.rerender();
    try {
      const res = await AdminApi.get('/api/admin/rewards/offers');
      state.data = res;
    } catch (e) {
      state.error = e.message || 'خطا در بارگذاری لیست پاداش‌ها';
      state.data = null;
    } finally {
      state.loading = false;
      if (global.rerender) global.rerender();
    }
  }

  async function toggleOffer(id, currentStatus) {
    const nextStatus = currentStatus ? 0 : 1;
    try {
      await AdminApi.post('/api/admin/rewards/offers/' + id + '/toggle', { available: nextStatus });
      AdminUI.toast('وضعیت آفر پاداش با موفقیت تغییر یافت.');
      load();
    } catch (e) {
      AdminUI.toast('خطا: ' + (e.message || 'عملیات ناموفق بود'), 'error');
    }
  }

  async function newOfferModal() {
    const id = prompt('شناسه یکتا آفر (انگلیسی، مثلا net_package_10g):');
    if (!id) return;
    const title = prompt('عنوان پاداش (مثلا: بسته ۱۰ گیگ اینترنت رایگان):');
    if (!title) return;
    const partner = prompt('نام شریک / حامی (مثلا: همراه اول):', 'پارلینک');
    const points = prompt('امتیاز لازم:', '100');
    if (!points) return;

    try {
      await AdminApi.post('/api/admin/rewards/offers', {
        id,
        title,
        partner_label: partner,
        points_cost: parseInt(points, 10),
        available: 1,
        featured: 0,
        sort_order: 10,
      });
      AdminUI.toast('پاداش جدید اضافه شد.');
      load();
    } catch (e) {
      AdminUI.toast('خطا در ثبت پاداش: ' + (e.message || 'عملیات ناموفق بود'), 'error');
    }
  }

  async function creditUserModal() {
    const userId = prompt('شناسه کاربری (User ID):');
    if (!userId) return;
    const amount = prompt('میزان امتیاز (مثبت یا منفی):', '50');
    if (!amount) return;
    const reason = prompt('علت اعطای امتیاز:', 'تشویق مشارکت مدنی');

    try {
      const res = await AdminApi.post('/api/admin/points/credit', {
        user_id: parseInt(userId, 10),
        amount: parseInt(amount, 10),
        reason: reason || 'admin_bonus',
      });
      AdminUI.toast(`امتیاز با موفقیت اعمال شد. موجودی جدید کاربر: ${res.balance || '—'}`);
    } catch (e) {
      AdminUI.toast('خطا در اعطای امتیاز: ' + (e.message || 'عملیات ناموفق بود'), 'error');
    }
  }

  function render() {
    const items = state.data?.offers || [];

    return `
      <div class="panel" style="margin-bottom:20px;">
        <div class="panel-head">
          <b>مدیریت امتیازها و پاداش‌های مشارکت شهروندی</b>
          <span class="spacer"></span>
          <button class="btn btn-primary" onclick="AdminRewards.newOfferModal()">+ پاداش جدید</button>
          <button class="btn btn-secondary" style="margin-right:8px;" onclick="AdminRewards.creditUserModal()">★ اعطای امتیاز دستی به کاربر</button>
        </div>
        <div class="panel-body">
          ${state.loading && !state.data ? AdminUI.loadingBlock() : ''}
          ${state.error && !state.data ? AdminUI.errorBlock(state.error, 'AdminRewards.reload') : ''}
          ${!state.loading && items.length === 0 ? AdminUI.emptyBlock('پاداشی در سامانه ثبت نشده است') : ''}
          ${items.length > 0 ? `
            <table class="tbl">
              <thead>
                <tr>
                  <th>شناسه آفر</th>
                  <th>عنوان پاداش</th>
                  <th>تأمین‌کننده / شریک</th>
                  <th>هزینه امتیاز</th>
                  <th>ویژه</th>
                  <th>وضعیت</th>
                  <th>اقدام</th>
                </tr>
              </thead>
              <tbody>
                ${items.map(o => `
                  <tr>
                    <td><code>${AdminUI.esc(o.id)}</code></td>
                    <td><b>${AdminUI.esc(o.title)}</b></td>
                    <td>${AdminUI.esc(o.partnerLabel || '—')}</td>
                    <td><span class="chip chip-purple">${AdminUI.toFa(o.pointsCost)} امتیاز</span></td>
                    <td>${o.featured ? '<span class="chip chip-info">ویژه</span>' : '—'}</td>
                    <td>${o.available ? '<span class="chip chip-success">فعال و موجود</span>' : '<span class="chip chip-error">ناموجود / غیرفعال</span>'}</td>
                    <td>
                      <button class="btn btn-sm ${o.available ? 'btn-outline' : 'btn-primary'}" onclick="AdminRewards.toggleOffer('${o.id}', ${o.available ? 1 : 0})">
                        ${o.available ? 'غیرفعال‌سازی' : 'فعال‌سازی'}
                      </button>
                    </td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
          ` : ''}
        </div>
      </div>
    `;
  }

  global.AdminRewards = {
    render,
    onShown: () => load(),
    reload: () => load(),
    toggleOffer,
    newOfferModal,
    creditUserModal,
  };
})(window);
