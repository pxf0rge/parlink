/* ماژول مدیریت اعضا، نقش‌ها، هماهنگ‌کنندگان و نشان‌های پارلینک شرف در پنل ادمین */
(function (global) {
  'use strict';

  const KIND_LABELS = {
    research: 'معرفی پژوهش',
    pilot: 'پیشنهاد آزمایشی',
    lesson: 'تجربه اجرایی',
    field: 'گزارش میدانی',
    question: 'پرسش رسانه‌ای',
    support: 'درخواست همکاری/شتاب‌دهی',
    output: 'نتیجه همکاری',
    issue: 'پیشنهاد مسئله جدید',
    assignment: 'فعالیت دانشجویی',
    mission: 'مأموریت دانش‌آموزی',
  };

  const state = {
    items: [],
    overview: null,
    page: 1,
    totalPages: 1,
    total: 0,
    loading: false,
    error: null,
    filters: {
      q: '',
      role_id: '',
      is_active: '',
      is_coordinator: '',
      page: 1,
    },
    modalTab: 'records',
  };

  function resolveAvatarUrl(path) {
    const raw = String(path || '').trim();
    if (!raw) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    try {
      const origin = new URL(AdminApi.getApiBase(), window.location.origin).origin;
      return origin + (raw.startsWith('/') ? raw : '/' + raw);
    } catch {
      return raw;
    }
  }

  function refreshIfVisible() {
    const active = document.activeElement;
    const keepFocus = active && active.id === 'smSearchInput';
    const selStart = keepFocus ? active.selectionStart : null;
    const selEnd = keepFocus ? active.selectionEnd : null;
    if (global.rerender) global.rerender();
    if (keepFocus) {
      const next = document.getElementById('smSearchInput');
      if (next) {
        next.focus();
        if (selStart !== null && selEnd !== null && typeof next.setSelectionRange === 'function') {
          next.setSelectionRange(selStart, selEnd);
        }
      }
    }
  }

  async function load(page) {
    if (page) state.filters.page = page;
    state.loading = true;
    state.error = null;
    refreshIfVisible();
    try {
      const data = await AdminApi.get('/api/admin/sharaf/members', {
        q: state.filters.q,
        role_id: state.filters.role_id,
        is_active: state.filters.is_active,
        is_coordinator: state.filters.is_coordinator,
        page: state.filters.page,
        perPage: 20,
      });
      state.items = data.items || [];
      state.overview = data.overview || state.overview;
      state.page = data.page || 1;
      state.totalPages = data.totalPages || 1;
      state.total = data.total || 0;
    } catch (e) {
      state.error = e.message || 'خطا در دریافت فهرست اعضای شرف';
    } finally {
      state.loading = false;
      refreshIfVisible();
    }
  }

  let _qTimer = null;
  function setFilter(k, v) {
    state.filters[k] = v;
    state.filters.page = 1;
    if (k === 'q') {
      clearTimeout(_qTimer);
      _qTimer = setTimeout(() => load(1), 300);
    } else {
      load(1);
    }
  }

  function resetFilters() {
    state.filters = { q: '', role_id: '', is_active: '', is_coordinator: '', page: 1 };
    load(1);
  }

  function renderStats() {
    const ov = state.overview || {};
    return `
      <div class="stats">
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark);">🧑‍🎓</div>
          <div>
            <b>${AdminUI.toFa(ov.totalMembers ?? 0)}</b>
            <span>کل اعضای شبکه شرف</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--success-bg);color:var(--success);">✅</div>
          <div>
            <b>${AdminUI.toFa(ov.activeMembers ?? 0)}</b>
            <span>اعضای فعال</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--info-bg);color:var(--info);">🌟</div>
          <div>
            <b>${AdminUI.toFa(ov.coordinatorsCount ?? 0)}</b>
            <span>هماهنگ‌کنندگان و دفاتر نماینده</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:${(ov.inactiveMembers ?? 0) > 0 ? 'var(--error-bg)' : 'var(--bg)'};color:${(ov.inactiveMembers ?? 0) > 0 ? 'var(--error)' : 'var(--text-2)'};">🚫</div>
          <div>
            <b>${AdminUI.toFa(ov.inactiveMembers ?? 0)}</b>
            <span>حساب‌های غیرفعال</span>
          </div>
        </div>
      </div>
    `;
  }

  function renderRoleDistribution() {
    const roles = state.overview?.roles || [];
    if (!roles.length) return '';
    return `
      <div style="display:flex;gap:8px;flex-wrap:wrap;margin-bottom:14px">
        <button type="button" class="sharaf-tab ${state.filters.role_id === '' ? 'active' : ''}" style="padding:7px 12px;font-size:12px"
          onclick="AdminSharafMembers.setFilter('role_id', '')">
          همه نقش‌ها (${AdminUI.toFa(state.overview?.totalMembers ?? 0)})
        </button>
        ${roles.map((r) => `
          <button type="button" class="sharaf-tab ${state.filters.role_id === r.id ? 'active' : ''}" style="padding:7px 12px;font-size:12px"
            onclick="AdminSharafMembers.setFilter('role_id', '${AdminUI.esc(r.id)}')">
            ${AdminUI.esc(r.title_fa || r.id)} · ${AdminUI.toFa(r.members_count ?? 0)}
          </button>
        `).join('')}
      </div>
    `;
  }

  function renderPager() {
    const totalPages = state.totalPages || 1;
    return `
      <div class="toolbar" style="margin-top:14px;justify-content:space-between">
        <div style="display:flex;gap:8px;align-items:center">
          <button type="button" class="btn btn-sm" ${state.page <= 1 ? 'disabled' : ''} onclick="AdminSharafMembers.load(${state.page - 1})">قبلی</button>
          <span class="chip chip-neutral">صفحه ${AdminUI.toFa(state.page)} از ${AdminUI.toFa(totalPages)} · ${AdminUI.toFa(state.total || 0)} عضو</span>
          <button type="button" class="btn btn-sm" ${state.page >= totalPages ? 'disabled' : ''} onclick="AdminSharafMembers.load(${state.page + 1})">بعدی</button>
        </div>
      </div>
    `;
  }

  function render() {
    const f = state.filters;
    const roles = state.overview?.roles || [];
    const roleOpts = roles.map((r) =>
      `<option value="${AdminUI.esc(r.id)}" ${f.role_id === r.id ? 'selected' : ''}>${AdminUI.esc(r.title_fa || r.id)} (${AdminUI.toFa(r.members_count ?? 0)})</option>`
    ).join('');

    let bodyHtml = '';
    if (state.loading && state.items.length === 0) {
      bodyHtml = AdminUI.loadingBlock('در حال بارگذاری اعضای شبکه شرف…');
    } else if (state.error) {
      bodyHtml = AdminUI.errorBlock(state.error, 'AdminSharafMembers.load');
    } else if (state.items.length === 0) {
      bodyHtml = AdminUI.emptyBlock('عضوی با این مشخصات یافت نشد', 'فیلترها را تغییر دهید یا بازنشانی کنید.');
    } else {
      bodyHtml = `
        <div style="overflow-x:auto">
          <table class="tbl">
            <thead>
              <tr>
                <th>عضو شرف</th>
                <th>موبایل و سازمان</th>
                <th>نقش و دسترسی</th>
                <th>فعالیت و امتیاز</th>
                <th>وضعیت</th>
                <th>اقدامات</th>
              </tr>
            </thead>
            <tbody>
              ${state.items.map((m) => {
                const avatar = resolveAvatarUrl(m.avatar_url);
                const fullName = m.full_name || 'عضو بدون نام';
                const initial = (fullName || 'ش')[0];
                return `
                  <tr>
                    <td>
                      <div class="cell-user">
                        ${avatar
                          ? `<img src="${AdminUI.esc(avatar)}" alt="" style="width:36px;height:36px;border-radius:50%;object-fit:cover;border:1px solid var(--border)">`
                          : `<span class="av" style="background:var(--primary)">${AdminUI.esc(initial)}</span>`}
                        <div>
                          <b>${AdminUI.esc(fullName)}</b>
                          <span>#${AdminUI.toFa(m.id)}${m.focus_area ? ' · ' + AdminUI.esc(m.focus_area) : ''}</span>
                        </div>
                      </div>
                    </td>
                    <td>
                      <div dir="ltr" style="font-weight:700;text-align:right">${AdminUI.esc(m.phone || '—')}</div>
                      <div style="font-size:11.5px;color:var(--text-3)">${AdminUI.esc(m.organization || m.job_title || '—')}</div>
                    </td>
                    <td>
                      <div style="display:flex;gap:6px;flex-wrap:wrap;align-items:center">
                        <span class="chip chip-blue">${AdminUI.esc(m.role_title || m.role_id || '—')}</span>
                        ${m.is_coordinator ? '<span class="chip chip-purple">هماهنگ‌کننده</span>' : ''}
                        ${m.role_id === 'school' ? '<span class="chip chip-amber">حریم خصوصی دانش‌آموز</span>' : ''}
                      </div>
                    </td>
                    <td>
                      <div style="font-weight:800;color:var(--primary-dark)">${AdminUI.toFa(m.impact_score ?? 0)} امتیاز</div>
                      <div style="font-size:11.5px;color:var(--text-3)">
                        ${AdminUI.toFa(m.records_count ?? 0)} ارسال · ${AdminUI.toFa(m.collaborations_count ?? 0)} کارگروه · ${AdminUI.toFa(m.badges_count ?? 0)} نشان
                      </div>
                    </td>
                    <td>${m.is_active ? AdminUI.chip('فعال') : AdminUI.chip('غیرفعال')}</td>
                    <td style="white-space:nowrap">
                      <div style="display:flex;gap:6px;flex-wrap:wrap">
                        <button type="button" class="btn btn-primary btn-sm" onclick="AdminSharafMembers.openModal(${m.id})">مدیریت و جزئیات</button>
                        <button type="button" class="btn btn-sm ${m.is_active ? 'btn-ghost-danger' : ''}"
                          onclick="AdminSharafMembers.toggleActive(${m.id}, ${m.is_active ? 0 : 1})">${m.is_active ? 'غیرفعال' : 'فعال‌سازی'}</button>
                      </div>
                    </td>
                  </tr>
                `;
              }).join('')}
            </tbody>
          </table>
        </div>
        ${renderPager()}
      `;
    }

    return `
      ${renderStats()}
      <div class="panel">
        <div class="panel-head">
          <b>اعضا، نقش‌ها و نشان‌های شبکه شرف</b>
          <span class="spacer"></span>
          <button type="button" class="btn btn-sm" onclick="AdminSharafMembers.resetFilters()">بازنشانی فیلترها</button>
          <button type="button" class="btn btn-primary btn-sm" onclick="AdminSharafMembers.load()">⟳ بروزرسانی</button>
        </div>
        <div class="panel-body">
          ${renderRoleDistribution()}
          <div class="toolbar">
            <div class="filter-field grow">
              <span class="filter-label">جستجو</span>
              <div class="search">
                <input id="smSearchInput" value="${AdminUI.esc(f.q)}" placeholder="نام، موبایل، سازمان یا حوزه…"
                  oninput="AdminSharafMembers.setFilter('q', this.value)"
                  onkeydown="if(event.key==='Enter')AdminSharafMembers.load(1)">
              </div>
            </div>
            ${AdminUI.filterField('نقش در شرف', `
              <select class="select" onchange="AdminSharafMembers.setFilter('role_id', this.value)">
                <option value="">همه نقش‌ها</option>
                ${roleOpts}
              </select>
            `)}
            ${AdminUI.filterField('هماهنگ‌کننده / دبیر', `
              <select class="select" onchange="AdminSharafMembers.setFilter('is_coordinator', this.value)">
                <option value="" ${f.is_coordinator === '' ? 'selected' : ''}>همه</option>
                <option value="1" ${f.is_coordinator === '1' ? 'selected' : ''}>فقط هماهنگ‌کنندگان</option>
                <option value="0" ${f.is_coordinator === '0' ? 'selected' : ''}>اعضای عادی</option>
              </select>
            `)}
            ${AdminUI.filterField('وضعیت حساب', `
              <select class="select" onchange="AdminSharafMembers.setFilter('is_active', this.value)">
                <option value="" ${f.is_active === '' ? 'selected' : ''}>همه</option>
                <option value="1" ${f.is_active === '1' ? 'selected' : ''}>فقط فعال</option>
                <option value="0" ${f.is_active === '0' ? 'selected' : ''}>غیرفعال</option>
              </select>
            `)}
          </div>
          ${bodyHtml}
        </div>
      </div>
    `;
  }

  async function toggleActive(memberId, nextVal) {
    const label = nextVal ? 'فعال‌سازی' : 'غیرفعال‌سازی';
    if (!AdminUI.confirmAction(`آیا از ${label} این عضو شرف اطمینان دارید؟`)) return;
    try {
      await AdminApi.patch('/api/admin/sharaf/members/' + memberId + '/toggle', { is_active: !!nextVal });
      AdminUI.toast(`عضو با موفقیت ${nextVal ? 'فعال' : 'غیرفعال'} شد`);
      load();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در تغییر وضعیت عضو');
    }
  }

  async function openModal(memberId, preferredTab) {
    if (preferredTab) state.modalTab = preferredTab;
    AdminUI.openModal(AdminUI.loadingBlock('در حال دریافت پرونده عضو…'));
    document.getElementById('modal')?.classList.add('wide');

    try {
      const data = await AdminApi.get('/api/admin/sharaf/members/' + memberId);
      renderMemberModal(data);
    } catch (e) {
      AdminUI.closeModal();
      AdminUI.toast(e.message || 'خطا در دریافت اطلاعات عضو');
    }
  }

  function renderMemberModal(data) {
    const m = data.member || {};
    const badges = data.badges || [];
    const availableBadges = data.available_badges || [];
    const roles = data.roles || [];
    const records = data.records || [];
    const collaborations = data.collaborations || [];
    const earnedIds = new Set(badges.map((b) => String(b.id)));
    const grantableBadges = availableBadges.filter((b) => !earnedIds.has(String(b.id)));
    const avatar = resolveAvatarUrl(m.avatar_url);

    const modalEl = document.getElementById('modal');
    if (modalEl) modalEl.classList.add('wide');

    const roleOptionsHtml = roles.map((r) =>
      `<option value="${AdminUI.esc(r.id)}" ${m.role_id === r.id ? 'selected' : ''}>${AdminUI.esc(r.title_fa || r.id)} (${AdminUI.esc(r.id)})</option>`
    ).join('');

    const badgesHtml = badges.length
      ? badges.map((b) => `
          <span class="chip chip-amber" style="gap:8px">
            🏅 ${AdminUI.esc(b.title_fa || b.id)} (+${AdminUI.toFa(b.points || 0)})
            <button type="button" style="border:0;background:none;color:var(--error);cursor:pointer;font-weight:800;font-size:13px"
              title="حذف نشان" onclick="AdminSharafMembers.revokeBadge(${m.id}, '${AdminUI.esc(b.id)}')">×</button>
          </span>
        `).join('')
      : '<span style="font-size:12px;color:var(--text-3)">هنوز نشانی کسب نشده است.</span>';

    const recordsTabHtml = records.length
      ? `
        <div class="table-wrap" style="overflow-x:auto">
          <table class="tbl">
            <thead><tr><th>عنوان</th><th>نوع</th><th>مسئله</th><th>وضعیت</th></tr></thead>
            <tbody>
              ${records.map((r) => `
                <tr>
                  <td><b>${AdminUI.esc(r.title)}</b><div style="font-size:11px;color:var(--text-3)">نسخه ${AdminUI.toFa(r.version || 1)}</div></td>
                  <td><span class="chip chip-neutral">${AdminUI.esc(KIND_LABELS[r.kind] || r.kind)}</span></td>
                  <td>${AdminUI.esc(r.issue_title || r.issue_id || '—')}</td>
                  <td>${AdminUI.chip(r.status)}</td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      `
      : AdminUI.emptyBlock('مشارکتی ثبت نشده است');

    const collabsTabHtml = collaborations.length
      ? `
        <div class="table-wrap" style="overflow-x:auto">
          <table class="tbl">
            <thead><tr><th>مسئله</th><th>کمیسیون</th><th>وضعیت عضویت</th><th>مشارکت‌های این مسئله</th></tr></thead>
            <tbody>
              ${collaborations.map((c) => `
                <tr>
                  <td><b>${AdminUI.esc(c.issue_title || c.issue_id)}</b></td>
                  <td>${AdminUI.esc(c.commission_name || '—')}</td>
                  <td>${AdminUI.chip(c.join_status)}</td>
                  <td>${AdminUI.toFa(c.user_records_count || 0)}</td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      `
      : AdminUI.emptyBlock('همکاری فعالی ثبت نشده است');

    AdminUI.openModal(`
      <div class="modal-head">
        <b>پرونده و مدیریت عضو شرف #${AdminUI.toFa(m.id)}</b>
        <button type="button" class="x" onclick="AdminUI.closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div style="display:flex;align-items:center;gap:14px;padding:12px 14px;border-radius:14px;background:var(--bg);border:1px solid var(--border);margin-bottom:14px">
          ${avatar
            ? `<img src="${AdminUI.esc(avatar)}" alt="" style="width:54px;height:54px;border-radius:50%;object-fit:cover;border:2px solid var(--primary)">`
            : `<span class="av" style="width:54px;height:54px;background:var(--primary);font-size:18px">${AdminUI.esc((m.full_name || 'ش')[0])}</span>`}
          <div style="flex:1;min-width:0">
            <b style="font-size:15.5px">${AdminUI.esc(m.full_name || 'عضو بدون نام')}</b>
            <div style="font-size:12px;color:var(--text-2)">
              موبایل: <span dir="ltr">${AdminUI.esc(m.phone || '—')}</span> · امتیاز مسیر: <b>${AdminUI.toFa(m.impact_score ?? 0)}</b>
            </div>
            <div style="display:flex;gap:6px;flex-wrap:wrap;margin-top:6px">
              <span class="chip chip-blue">${AdminUI.esc(m.role_title || m.role_id)}</span>
              ${m.is_coordinator ? '<span class="chip chip-purple">هماهنگ‌کننده / دبیر</span>' : ''}
              ${m.is_active ? AdminUI.chip('فعال') : AdminUI.chip('غیرفعال')}
              ${m.role_id === 'school' ? '<span class="chip chip-amber">سپر حریم خصوصی دانش‌آموز فعال</span>' : ''}
            </div>
          </div>
        </div>

        <div class="approach-card">
          <div class="approach-head">ویرایش نقش، دسترسی و مشخصات عضو</div>
          <div class="form-grid">
            <div class="field">
              <label>نقش در شبکه شرف</label>
              <select id="smRoleId">${roleOptionsHtml}</select>
            </div>
            <div class="field">
              <label>نام و نام خانوادگی</label>
              <input id="smFullName" value="${AdminUI.esc(m.full_name || '')}">
            </div>
            <div class="field">
              <label>سازمان / دانشگاه / تشکل</label>
              <input id="smOrg" value="${AdminUI.esc(m.organization || '')}">
            </div>
            <div class="field">
              <label>سمت / عنوان شغلی</label>
              <input id="smJob" value="${AdminUI.esc(m.job_title || '')}">
            </div>
            <div class="field span-2">
              <label>حوزه تخصصی و تمرکز</label>
              <input id="smFocus" value="${AdminUI.esc(m.focus_area || '')}">
            </div>
            <div class="field">
              <label class="check-label">
                <input type="checkbox" id="smIsCoord" ${m.is_coordinator ? 'checked' : ''}>
                هماهنگ‌کننده / مجوز داوری و بسته‌های مجلس
              </label>
            </div>
            <div class="field">
              <label class="check-label">
                <input type="checkbox" id="smIsActive" ${m.is_active ? 'checked' : ''}>
                حساب کاربری فعال باشد
              </label>
            </div>
          </div>
          <div style="display:flex;justify-content:flex-end">
            <button type="button" class="btn btn-primary btn-sm" onclick="AdminSharafMembers.saveMember(${m.id})">ذخیره تغییرات عضو</button>
          </div>
        </div>

        <div class="approach-card">
          <div class="approach-head">نشان‌ها و تنظیم امتیاز اثرگذاری (امتیاز فعلی: ${AdminUI.toFa(m.impact_score ?? 0)})</div>
          <div style="display:flex;gap:8px;flex-wrap:wrap;margin-bottom:12px">${badgesHtml}</div>
          <div class="form-grid">
            <div class="field">
              <label>اعطای نشان جدید</label>
              <div style="display:flex;gap:6px">
                <select id="smAwardBadgeId" ${grantableBadges.length ? '' : 'disabled'}>
                  ${grantableBadges.length
                    ? grantableBadges.map((b) => `<option value="${AdminUI.esc(b.id)}">${AdminUI.esc(b.title_fa)} (+${AdminUI.toFa(b.points)} امتیاز)</option>`).join('')
                    : '<option value="">تمام نشان‌ها اعطا شده است</option>'}
                </select>
                <button type="button" class="btn btn-primary btn-sm" ${grantableBadges.length ? '' : 'disabled'}
                  onclick="AdminSharafMembers.awardBadge(${m.id})">اعطا</button>
              </div>
            </div>
            <div class="field">
              <label>تغییر دستی امتیاز (+/-)</label>
              <div style="display:flex;gap:6px">
                <input id="smPointsDelta" type="number" placeholder="مثلاً 20 یا -10" style="max-width:130px" dir="ltr">
                <input id="smPointsReason" placeholder="علت (اختیاری)">
                <button type="button" class="btn btn-sm" onclick="AdminSharafMembers.adjustPoints(${m.id})">اعمال</button>
              </div>
            </div>
          </div>
        </div>

        <div class="sharaf-tabs" style="margin-top:8px">
          <button type="button" class="sharaf-tab ${state.modalTab === 'records' ? 'active' : ''}"
            onclick="AdminSharafMembers.switchModalTab(${m.id}, 'records')">مشارکت‌ها (${AdminUI.toFa(records.length)})</button>
          <button type="button" class="sharaf-tab ${state.modalTab === 'collabs' ? 'active' : ''}"
            onclick="AdminSharafMembers.switchModalTab(${m.id}, 'collabs')">کارگروه‌ها (${AdminUI.toFa(collaborations.length)})</button>
        </div>
        <div id="smModalTabBody">
          ${state.modalTab === 'collabs' ? collabsTabHtml : recordsTabHtml}
        </div>
      </div>
      <div class="modal-foot">
        <button type="button" class="btn" onclick="AdminUI.closeModal()">بستن</button>
      </div>
    `);
    document.getElementById('modal')?.classList.add('wide');
  }

  function switchModalTab(memberId, tab) {
    state.modalTab = tab;
    openModal(memberId, tab);
  }

  async function saveMember(memberId) {
    const payload = {
      role_id: document.getElementById('smRoleId')?.value || '',
      full_name: document.getElementById('smFullName')?.value?.trim() || '',
      organization: document.getElementById('smOrg')?.value?.trim() || '',
      job_title: document.getElementById('smJob')?.value?.trim() || '',
      focus_area: document.getElementById('smFocus')?.value?.trim() || '',
      is_coordinator: !!document.getElementById('smIsCoord')?.checked,
      is_active: !!document.getElementById('smIsActive')?.checked,
    };
    try {
      await AdminApi.put('/api/admin/sharaf/members/' + memberId, payload);
      AdminUI.toast('اطلاعات و نقش عضو با موفقیت ذخیره شد');
      await openModal(memberId);
      load();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در ذخیره اطلاعات عضو');
    }
  }

  async function awardBadge(memberId) {
    const badgeId = document.getElementById('smAwardBadgeId')?.value || '';
    if (!badgeId) return;
    try {
      const res = await AdminApi.post('/api/admin/sharaf/members/' + memberId + '/badges', { badge_id: badgeId });
      AdminUI.toast(res.awarded ? 'نشان با موفقیت اعطا شد' : 'این نشان پیش‌تر ثبت شده است');
      await openModal(memberId);
      load();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در اعطای نشان');
    }
  }

  async function revokeBadge(memberId, badgeId) {
    if (!AdminUI.confirmAction('آیا این نشان از پرونده عضو حذف و امتیاز متناظر آن کسر شود؟')) return;
    try {
      await AdminApi.del('/api/admin/sharaf/members/' + memberId + '/badges/' + encodeURIComponent(badgeId));
      AdminUI.toast('نشان از پرونده عضو حذف شد');
      await openModal(memberId);
      load();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در حذف نشان');
    }
  }

  async function adjustPoints(memberId) {
    const rawDelta = document.getElementById('smPointsDelta')?.value || '';
    const delta = parseInt(rawDelta, 10);
    if (!delta || Number.isNaN(delta)) {
      AdminUI.toast('مقدار عددی غیرصفر برای تغییر امتیاز وارد کنید');
      return;
    }
    const reason = document.getElementById('smPointsReason')?.value?.trim() || '';
    try {
      await AdminApi.post('/api/admin/sharaf/members/' + memberId + '/points', { delta, reason });
      AdminUI.toast('امتیاز اثرگذاری به‌روزرسانی شد');
      await openModal(memberId);
      load();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در تنظیم امتیاز');
    }
  }

  global.AdminSharafMembers = {
    render,
    onShown: () => load(1),
    load,
    setFilter,
    resetFilters,
    toggleActive,
    openModal,
    switchModalTab,
    saveMember,
    awardBadge,
    revokeBadge,
    adjustPoints,
  };
})(window);
