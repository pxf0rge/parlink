/* ماژول مدیریت دعوت‌نامه‌های همکاری پارلینک شرف در پنل ادمین */
(function (global) {
  'use strict';

  const state = {
    invitations: [],
    issues: [],
    roles: [],
    overview: null,
    loading: false,
    error: null,
    filters: {
      q: '',
      issue_id: '',
      target_role_id: '',
      status: '',
    },
  };

  function refresh() {
    if (global.rerender) global.rerender();
  }

  async function load() {
    state.loading = true;
    state.error = null;
    refresh();
    try {
      const data = await AdminApi.get('/api/admin/sharaf/invitations', state.filters);
      state.invitations = data.invitations || [];
      state.issues = data.issues || [];
      state.roles = data.roles || [];
      state.overview = data.overview || null;
    } catch (e) {
      state.error = e.message || 'خطا در دریافت دعوت‌نامه‌ها';
    } finally {
      state.loading = false;
      refresh();
    }
  }

  let _timer = null;
  function setFilter(k, v) {
    state.filters[k] = v;
    if (k === 'q') {
      clearTimeout(_timer);
      _timer = setTimeout(() => load(), 300);
    } else {
      load();
    }
  }

  function render() {
    const ov = state.overview || {};
    const f = state.filters;

    const issueOpts = state.issues.map((i) =>
      `<option value="${AdminUI.esc(i.id)}" ${f.issue_id === i.id ? 'selected' : ''}>${AdminUI.esc(i.title_fa)}</option>`
    ).join('');
    const roleOpts = state.roles.map((r) =>
      `<option value="${AdminUI.esc(r.id)}" ${f.target_role_id === r.id ? 'selected' : ''}>${AdminUI.esc(r.title_fa)}</option>`
    ).join('');

    const rowsHtml = state.loading
      ? AdminUI.loadingBlock('در حال بارگذاری دعوت‌نامه‌ها…')
      : state.error
      ? AdminUI.errorBlock(state.error, 'AdminSharafInvitations.load')
      : !state.invitations.length
      ? AdminUI.emptyBlock('دعوت‌نامه‌ای یافت نشد', 'برای فراخوان نقش‌های مختلف در مسائل مرتبط روی «+ افزودن دعوت‌نامه» کلیک کنید.')
      : `
        <div style="overflow-x:auto">
          <table class="tbl">
            <thead>
              <tr>
                <th>عنوان فراخوان</th>
                <th>مسئله مرتبط</th>
                <th>نقش هدف</th>
                <th>همکاری‌ها</th>
                <th>وضعیت</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${state.invitations.map((inv) => `
                <tr>
                  <td>
                    <div style="font-weight:800">${AdminUI.esc(inv.title_fa)}</div>
                    <div style="font-size:11.5px;color:var(--text-3);max-width:340px">${AdminUI.esc(inv.task_description_fa || '')}</div>
                  </td>
                  <td>${AdminUI.esc(inv.issue_title || inv.issue_id)}</td>
                  <td><span class="chip chip-blue">${AdminUI.esc(inv.role_title_fa || inv.target_role_id)}</span></td>
                  <td style="font-size:12px">${AdminUI.toFa(inv.accepted_count || 0)} پذیرفته‌شده · ${AdminUI.toFa(inv.pending_count || 0)} منتظر</td>
                  <td>${inv.status === 'open' ? '<span class="chip chip-green">باز</span>' : '<span class="chip chip-neutral">بسته</span>'}</td>
                  <td>
                    <div style="display:flex;gap:6px;flex-wrap:wrap">
                      <button type="button" class="btn btn-sm" onclick="AdminSharafInvitations.openModal(${inv.id})">ویرایش</button>
                      <button type="button" class="btn btn-sm" onclick="AdminSharafInvitations.toggle(${inv.id}, '${inv.status === 'open' ? 'closed' : 'open'}')">${inv.status === 'open' ? 'بستن' : 'بازگشایی'}</button>
                      <button type="button" class="btn btn-danger btn-sm" onclick="AdminSharafInvitations.remove(${inv.id})">حذف</button>
                    </div>
                  </td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      `;

    return `
      <div class="stats">
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark);">✉️</div>
          <div>
            <b>${AdminUI.toFa(ov.total ?? 0)}</b>
            <span>کل دعوت‌نامه‌ها</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--success-bg);color:var(--success);">🟢</div>
          <div>
            <b>${AdminUI.toFa(ov.open ?? 0)}</b>
            <span>فراخوان‌های باز</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg);color:var(--text-2);">🔒</div>
          <div>
            <b>${AdminUI.toFa(ov.closed ?? 0)}</b>
            <span>بسته‌شده</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--info-bg);color:var(--info);">🤝</div>
          <div>
            <b>${AdminUI.toFa(ov.acceptedTotal ?? 0)}</b>
            <span>پذیرش همکاری در کل مسائل</span>
          </div>
        </div>
      </div>
      <div class="panel">
        <div class="panel-head">
          <b>فراخوان‌ها و دعوت‌نامه‌های نقش‌ها</b>
          <span class="spacer"></span>
          <button type="button" class="btn btn-sm" onclick="AdminSharafInvitations.load()">⟳ بروزرسانی</button>
          <button type="button" class="btn btn-primary btn-sm" onclick="AdminSharafInvitations.openModal(null)">+ افزودن دعوت‌نامه</button>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            <div class="filter-field grow">
              <span class="filter-label">جستجو در عنوان یا شرح</span>
              <div class="search">
                <input placeholder="عنوان فراخوان یا توضیحات…" value="${AdminUI.esc(f.q)}" oninput="AdminSharafInvitations.setFilter('q', this.value)">
              </div>
            </div>
            <div class="filter-field">
              <span class="filter-label">مسئله مرتبط</span>
              <select class="select" onchange="AdminSharafInvitations.setFilter('issue_id', this.value)"><option value="">همه مسائل</option>${issueOpts}</select>
            </div>
            <div class="filter-field">
              <span class="filter-label">نقش هدف</span>
              <select class="select" onchange="AdminSharafInvitations.setFilter('target_role_id', this.value)"><option value="">همه نقش‌ها</option>${roleOpts}</select>
            </div>
            <div class="filter-field">
              <span class="filter-label">وضعیت</span>
              <select class="select" onchange="AdminSharafInvitations.setFilter('status', this.value)">
                <option value="" ${f.status === '' ? 'selected' : ''}>همه وضعیت‌ها</option>
                <option value="open" ${f.status === 'open' ? 'selected' : ''}>فقط باز</option>
                <option value="closed" ${f.status === 'closed' ? 'selected' : ''}>بسته</option>
              </select>
            </div>
          </div>
          ${rowsHtml}
        </div>
      </div>
    `;
  }

  function openModal(id) {
    const inv = id ? state.invitations.find((x) => x.id === id) : null;
    const isEdit = !!inv;
    const issueOpts = state.issues.map((i) =>
      `<option value="${AdminUI.esc(i.id)}" ${(inv?.issue_id || '') === i.id ? 'selected' : ''}>${AdminUI.esc(i.title_fa)}</option>`
    ).join('');
    const roleOpts = state.roles.map((r) =>
      `<option value="${AdminUI.esc(r.id)}" ${(inv?.target_role_id || '') === r.id ? 'selected' : ''}>${AdminUI.esc(r.title_fa)}</option>`
    ).join('');

    AdminUI.openModal(`
      <div class="modal-head">
        <h3>${isEdit ? 'ویرایش دعوت‌نامه' : 'ایجاد دعوت‌نامه همکاری جدید'}</h3>
        <button class="modal-close" onclick="AdminUI.closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div class="form-grid">
          <div class="field"><label>مسئله مرتبط <em>*</em></label><select id="invIssue">${issueOpts}</select></div>
          <div class="field"><label>نقش مخاطب <em>*</em></label><select id="invRole">${roleOpts}</select></div>
          <div class="field span-2"><label>عنوان دعوت‌نامه <em>*</em></label><input id="invTitle" value="${AdminUI.esc(inv?.title_fa || '')}"></div>
          <div class="field span-2"><label>شرح نقش پیشنهادی و مأموریت <em>*</em></label><textarea id="invDesc">${AdminUI.esc(inv?.task_description_fa || '')}</textarea></div>
          <div class="field span-2"><label>مهارت‌های مرتبط (با ویرگول جدا کنید)</label><input id="invSkills" value="${AdminUI.esc(inv?.required_skills || '')}"></div>
          <div class="field">
            <label>وضعیت</label>
            <select id="invStatus">
              <option value="open" ${(inv?.status || 'open') === 'open' ? 'selected' : ''}>باز</option>
              <option value="closed" ${inv?.status === 'closed' ? 'selected' : ''}>بسته</option>
            </select>
          </div>
        </div>
      </div>
      <div class="modal-foot">
        <button class="btn btn-ghost" onclick="AdminUI.closeModal()">انصراف</button>
        <button class="btn btn-primary" onclick="AdminSharafInvitations.save(${isEdit ? inv.id : 'null'})">${isEdit ? 'ذخیره تغییرات' : 'ایجاد دعوت‌نامه'}</button>
      </div>
    `);
  }

  async function save(id) {
    const payload = {
      issue_id: document.getElementById('invIssue')?.value || '',
      target_role_id: document.getElementById('invRole')?.value || '',
      title_fa: document.getElementById('invTitle')?.value?.trim() || '',
      task_description_fa: document.getElementById('invDesc')?.value?.trim() || '',
      required_skills: document.getElementById('invSkills')?.value?.trim() || '',
      status: document.getElementById('invStatus')?.value || 'open',
    };
    try {
      if (id) {
        await AdminApi.put('/api/admin/sharaf/invitations/' + id, payload);
        toast('دعوت‌نامه ویرایش شد');
      } else {
        await AdminApi.post('/api/admin/sharaf/invitations', payload);
        toast('دعوت‌نامه ایجاد شد');
      }
      AdminUI.closeModal();
      load();
    } catch (e) {
      toast(e.message || 'خطا در ذخیره دعوت‌نامه');
    }
  }

  async function toggle(id, next) {
    try {
      await AdminApi.patch('/api/admin/sharaf/invitations/' + id + '/toggle', { status: next });
      toast('وضعیت دعوت‌نامه تغییر کرد');
      load();
    } catch (e) {
      toast(e.message || 'خطا در تغییر وضعیت');
    }
  }

  async function remove(id) {
    if (!confirm('حذف دعوت‌نامه؟')) return;
    try {
      await AdminApi.del('/api/admin/sharaf/invitations/' + id);
      toast('دعوت‌نامه حذف شد');
      load();
    } catch (e) {
      toast(e.message || 'خطا در حذف دعوت‌نامه');
    }
  }

  global.AdminSharafInvitations = {
    render,
    onShown: load,
    load,
    setFilter,
    openModal,
    save,
    toggle,
    remove,
  };
})(window);
