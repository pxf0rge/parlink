/* ماژول مدیریت شورای اسلامی شهر، اعضا و مصوبات در پنل ادمین */
(function (global) {
  'use strict';

  const state = {
    selectedCityId: 1230001001576, // پیش‌فرض: تهران
    selectedCouncil: null,
    commissions: [],
    members: [],
    resolutions: [],
    stats: [],
    activeCouncils: [],
    searchResults: [],
    searchQuery: '',
    provinces: [],
    cachedProvinceCities: {},
    tab: 'current', // current | all_councils
    loading: false,
    error: null,
    loaded: false,
  };

  async function loadProvinces() {
    if (state.provinces && state.provinces.length > 0) return state.provinces;
    try {
      const res = await AdminApi.get('/api/admin/councils/provinces');
      state.provinces = res.data || [];
      return state.provinces;
    } catch (_) {
      return [];
    }
  }

  async function loadCitiesForProvince(provinceId) {
    if (state.cachedProvinceCities[provinceId]) {
      return state.cachedProvinceCities[provinceId];
    }
    try {
      const res = await AdminApi.get(`/api/admin/councils/provinces/${provinceId}/cities`);
      state.cachedProvinceCities[provinceId] = res.data || [];
      return state.cachedProvinceCities[provinceId];
    } catch (_) {
      return [];
    }
  }

  async function loadCityCouncil(cityId) {
    state.selectedCityId = cityId;
    state.loading = true;
    state.error = null;
    if (global.rerender) global.rerender();

    try {
      const res = await AdminApi.get(`/api/admin/councils/city/${cityId}`);
      if (res.data) {
        state.selectedCouncil = res.data.council;
        state.commissions = res.data.commissions || [];
        state.members = res.data.members || [];
        state.resolutions = res.data.resolutions || [];
        state.stats = res.data.stats || [];
      }
      state.loaded = true;
    } catch (e) {
      state.error = e.message || 'خطا در بارگذاری شورای شهر';
      if (e.status === 401) {
        state.error = 'نشست شما منقضی شده است. لطفاً مجدداً وارد پنل شوید.';
      }
    } finally {
      state.loading = false;
      if (global.rerender) global.rerender();
    }
  }

  async function loadActiveCouncils() {
    try {
      const res = await AdminApi.get('/api/admin/councils');
      state.activeCouncils = res.data || [];
    } catch (_) {}
  }

  async function searchCities(q) {
    state.searchQuery = q;
    try {
      const res = await AdminApi.get(`/api/admin/councils/search-cities?q=${encodeURIComponent(q)}`);
      state.searchResults = res.data || [];
      if (global.rerender) global.rerender();
    } catch (_) {}
  }

  function setTab(tab) {
    state.tab = tab;
    if (global.rerender) global.rerender();
  }

  function render() {
    if (state.loading && !state.loaded) {
      return AdminUI.loadingBlock('در حال دریافت اطلاعات شورای شهر و حوزه انتخابی…');
    }
    if (state.error && !state.loaded) {
      return AdminUI.errorBlock(state.error, 'AdminCityCouncil.reload');
    }

    const currentCityName = state.selectedCouncil?.city_name || 'انتخاب شهر';

    const header = `
      <div class="toolbar" style="margin-bottom:16px; display:flex; flex-wrap:wrap; gap:10px; align-items:center;">
        <button class="btn btn-sm ${state.tab === 'current' ? 'btn-primary' : ''}" onclick="AdminCityCouncil.setTab('current')">
          🏛 شورای شهر: ${AdminUI.esc(currentCityName)}
        </button>
        <button class="btn btn-sm ${state.tab === 'all_councils' ? 'btn-primary' : ''}" onclick="AdminCityCouncil.setTab('all_councils')">
          📋 لیست شهرهای فعال (${AdminUI.toFa(state.activeCouncils.length)})
        </button>
        <button class="btn btn-sm btn-primary" onclick="AdminCityCouncil.openAddMemberModal()" style="font-weight:bold;">
          + افزودن عضو جدید شورا
        </button>
        <span class="spacer"></span>
        <div class="search" style="min-width:260px;">
          <span style="color:var(--text-3)">⌕</span>
          <input id="citySearchInput" placeholder="جستجو و تغییر شهر (مثلاً اصفهان، مشهد، تبریز...)"
                 value="${AdminUI.esc(state.searchQuery)}"
                 oninput="AdminCityCouncil.onSearchInput(this.value)">
        </div>
        <button class="btn btn-sm" onclick="AdminCityCouncil.reload()">⟳ تازه‌سازی</button>
      </div>
      ${renderSearchResultsDropdown()}
    `;

    if (state.tab === 'all_councils') {
      return header + renderAllCouncilsTable();
    }

    return header + renderCurrentCouncilView();
  }

  function renderSearchResultsDropdown() {
    if (!state.searchQuery.trim() || !state.searchResults.length) return '';
    return `
      <div class="panel" style="margin-top:-8px; margin-bottom:16px; padding:10px; background:var(--surface); border:1px solid var(--primary);">
        <div style="font-size:12px; font-weight:bold; margin-bottom:6px; color:var(--text-2);">نتایج جستجوی شهر:</div>
        <div style="display:flex; flex-wrap:wrap; gap:6px;">
          ${state.searchResults.map((c) => `
            <button class="btn btn-sm ${c.city_id === state.selectedCityId ? 'btn-primary' : 'btn-outline'}"
                    onclick="AdminCityCouncil.selectCity(${c.city_id})">
              ${AdminUI.esc(c.city_name)} (${AdminUI.esc(c.province_name)})
              ${c.members_count > 0 ? `· <span style="color:var(--success); font-weight:bold;">${AdminUI.toFa(c.members_count)} عضو</span>` : ''}
            </button>
          `).join('')}
        </div>
      </div>
    `;
  }

  function renderCurrentCouncilView() {
    const c = state.selectedCouncil;
    if (!c) {
      return AdminUI.emptyBlock('شورای شهری برای این انتخاب یافت نشد.');
    }

    return `
      <!-- کارت اطلاعات شورا -->
      <div class="panel" style="margin-bottom:18px;">
        <div class="panel-head" style="align-items:flex-start;">
          <div>
            <b style="font-size:16px;">شورای اسلامی شهر ${AdminUI.esc(c.city_name)}</b>
            <div style="font-size:12px; color:var(--text-2); margin-top:4px;">
              ${AdminUI.esc(c.term_subtitle || 'شورای اسلامی شهر و مدیریت شهری')}
            </div>
          </div>
          <span class="spacer"></span>
          <div style="display:flex; gap:8px;">
            <button class="btn btn-sm btn-primary" onclick="AdminCityCouncil.openAddMemberModal()">
              + افزودن عضو شورا
            </button>
            <button class="btn btn-sm btn-outline" onclick="AdminCityCouncil.openAddResolutionModal()">
              + ثبت مصوبه شهر
            </button>
          </div>
        </div>
        <div class="panel-body">
          <p style="margin:0 0 12px 0; font-size:13px; line-height:1.6; color:var(--text-2);">
            ${AdminUI.esc(c.overview || 'شورای اسلامی شهر نهاد محلی منتخب مردم است که بر مدیریت شهری نظارت می‌کند و برای خدمات شهری مصوبه می‌دهد.')}
          </p>
          <div style="display:flex; flex-wrap:wrap; gap:8px;">
            <span class="chip chip-blue">👥 ${AdminUI.toFa(state.members.length)} عضو شورا</span>
            <span class="chip chip-purple">⚖ ${AdminUI.toFa(state.resolutions.length)} مصوبه شهری</span>
            <span class="chip chip-neutral">🏛 ۵ کمیسیون تخصصی</span>
          </div>
        </div>
      </div>

      <!-- تب‌های اعضا و مصوبات -->
      <div style="display:grid; grid-template-columns: 1fr 1fr; gap:16px;">
        <!-- لیست اعضا -->
        <div class="panel">
          <div class="panel-head">
            <b>اعضای شورای شهر ${AdminUI.esc(c.city_name)}</b>
            <span class="spacer"></span>
            <button class="btn btn-sm btn-primary" onclick="AdminCityCouncil.openAddMemberModal()">+ عضو جدید</button>
          </div>
          <div class="panel-body">
            ${!state.members.length ? AdminUI.emptyBlock('هنوز عضوی برای این شورا ثبت نشده است.') : `
              <table class="tbl">
                <thead>
                  <tr>
                    <th>نام و سمت</th>
                    <th>کمیسیون</th>
                    <th>حوزه / منطقه</th>
                    <th>عملیات</th>
                  </tr>
                </thead>
                <tbody>
                  ${state.members.map((m) => `
                    <tr>
                      <td>
                        <div style="display:flex; align-items:center; gap:10px;">
                          ${m.photo_url
                            ? `<img src="${AdminUI.esc(m.photo_url)}" alt="" style="width:36px;height:36px;border-radius:50%;object-fit:cover;border:1px solid var(--border);">`
                            : `<div style="width:36px;height:36px;border-radius:50%;background:var(--bg-accent);color:var(--primary);display:flex;align-items:center;justify-content:center;font-weight:bold;font-size:13px;border:1px solid var(--border);">${AdminUI.esc((m.full_name||'').substring(0,1))}</div>`
                          }
                          <div>
                            <b>${AdminUI.esc(m.full_name)}</b>
                            <div style="font-size:11px; color:var(--text-3);">${AdminUI.esc(m.role || 'عضو شورا')}</div>
                            ${m.username ? `<div style="font-size:11px; color:var(--primary); font-family:monospace; direction:ltr; text-align:right;">@${AdminUI.esc(m.username)}</div>` : ''}
                          </div>
                        </div>
                      </td>
                      <td><span class="chip chip-neutral" style="font-size:11px;">${AdminUI.esc(m.commission || '—')}</span></td>
                      <td style="font-size:12px; color:var(--text-2);">${AdminUI.esc(m.district || '—')}</td>
                      <td style="white-space:nowrap;display:flex;gap:6px;align-items:center">
                        <button class="btn btn-sm btn-primary" onclick="AdminCityCouncil.viewAndEditMember(${m.id})" style="font-weight:600">مشاهده و مدیریت</button>
                        <button class="btn btn-sm btn-danger" onclick="AdminCityCouncil.deleteMember(${m.id})">حذف</button>
                      </td>
                    </tr>
                  `).join('')}
                </tbody>
              </table>
            `}
          </div>
        </div>

        <!-- لیست مصوبات -->
        <div class="panel">
          <div class="panel-head">
            <b>مصوبات شورای شهر ${AdminUI.esc(c.city_name)}</b>
            <span class="spacer"></span>
            <button class="btn btn-sm btn-primary" onclick="AdminCityCouncil.openAddResolutionModal()">+ مصوبه جدید</button>
          </div>
          <div class="panel-body">
            ${!state.resolutions.length ? AdminUI.emptyBlock('مصوبه‌ای برای این شهر ثبت نشده است.') : `
              <table class="tbl">
                <thead>
                  <tr>
                    <th>عنوان مصوبه</th>
                    <th>دسته‌بندی</th>
                    <th>وضعیت و پیشرفت</th>
                    <th>دستگاه مجری / بودجه</th>
                    <th>عملیات</th>
                  </tr>
                </thead>
                <tbody>
                  ${state.resolutions.map((r) => {
                    const p = Math.max(0, Math.min(100, parseInt(r.progress_percent || 0)));
                    return `
                    <tr>
                      <td>
                        <b>${AdminUI.esc(r.title)}</b>
                        <div style="font-size:11px; color:var(--text-3); max-width:240px; overflow:hidden; text-overflow:ellipsis; white-space:nowrap;">
                          ${AdminUI.esc(r.summary)}
                        </div>
                      </td>
                      <td><span class="chip chip-neutral" style="font-size:11px;">${AdminUI.esc(r.category || 'عمومی')}</span></td>
                      <td>
                        <div style="display:flex; align-items:center; gap:6px;">
                          <span class="chip chip-success" style="font-size:11px;">${AdminUI.esc(r.status || 'تصویب‌شده')}</span>
                          <span style="font-size:11px; font-weight:bold; color:var(--primary);">${AdminUI.toFa(p)}٪</span>
                        </div>
                        <div style="background:var(--border); border-radius:4px; height:5px; width:90px; overflow:hidden; margin-top:4px;">
                          <div style="background:var(--primary); height:100%; width:${p}%;"></div>
                        </div>
                      </td>
                      <td style="font-size:12px; color:var(--text-2);">
                        <div>${AdminUI.esc(r.executive_body || '—')}</div>
                        ${r.budget ? `<div style="font-size:11px; color:var(--text-3);">${AdminUI.esc(r.budget)}</div>` : ''}
                      </td>
                      <td>
                        <div style="display:flex; gap:6px; flex-wrap:wrap;">
                          <button class="btn btn-sm btn-primary" onclick="AdminCityCouncil.openResolutionTrackingModal(${r.id})">📊 روند کار و گزارش‌ها</button>
                          <button class="btn btn-sm btn-danger" onclick="AdminCityCouncil.deleteResolution(${r.id})">حذف</button>
                        </div>
                      </td>
                    </tr>
                  `}).join('')}
                </tbody>
              </table>
            `}
          </div>
        </div>
      </div>
    `;
  }

  function renderAllCouncilsTable() {
    return `
      <div class="panel">
        <div class="panel-head">
          <b>شهرهای دارای شورا، اعضا یا مصوبات در سامانه</b>
          <span class="spacer"></span>
        </div>
        <div class="panel-body">
          ${!state.activeCouncils.length ? AdminUI.emptyBlock('هیچ شهر فعالی یافت نشد.') : `
            <table class="tbl">
              <thead>
                <tr>
                  <th>شناسه</th>
                  <th>نام شهر</th>
                  <th>استان</th>
                  <th>تعداد اعضا</th>
                  <th>مصوبات</th>
                  <th>انتخاب</th>
                </tr>
              </thead>
              <tbody>
                ${state.activeCouncils.map((c) => `
                  <tr>
                    <td><b>#${AdminUI.toFa(c.id)}</b></td>
                    <td><strong>${AdminUI.esc(c.city_name)}</strong></td>
                    <td style="color:var(--text-2);">${AdminUI.esc(c.province_name || '—')}</td>
                    <td><span class="chip chip-blue">${AdminUI.toFa(c.members_count || 0)} عضو</span></td>
                    <td><span class="chip chip-purple">${AdminUI.toFa(c.resolutions_count || 0)} مصوبه</span></td>
                    <td>
                      <button class="btn btn-sm btn-primary" onclick="AdminCityCouncil.selectCity(${c.city_id})">
                        مشاهده و مدیریت
                      </button>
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

  function onSearchInput(val) {
    state.searchQuery = val;
    if (val.trim().length >= 2) {
      searchCities(val.trim());
    } else {
      state.searchResults = [];
      if (global.rerender) global.rerender();
    }
  }

  function selectCity(cityId) {
    state.searchResults = [];
    state.searchQuery = '';
    state.tab = 'current';
    loadCityCouncil(cityId);
  }

  async function openAddMemberModal(prefillCityId = null) {
    await loadProvinces();

    const selectedCityId = prefillCityId || state.selectedCityId || null;
    const selectedProvinceId = state.selectedCouncil?.province_id || null;

    let initialCitiesHtml = '<option value="">— ابتدا استان را انتخاب کنید —</option>';
    if (selectedProvinceId) {
      const cities = await loadCitiesForProvince(selectedProvinceId);
      if (cities && cities.length) {
        initialCitiesHtml = '<option value="">— انتخاب شهر —</option>' +
          cities.map((city) => `
            <option value="${city.id}" ${city.id == selectedCityId ? 'selected' : ''}>
              ${AdminUI.esc(city.name)}
            </option>
          `).join('');
      }
    }

    const provinceOptions = [
      '<option value="">— انتخاب استان —</option>',
      ...state.provinces.map((p) => `
        <option value="${p.id}" ${p.id == selectedProvinceId ? 'selected' : ''}>
          ${AdminUI.esc(p.name)}
        </option>
      `)
    ].join('');

    const html = `
      <div class="panel" style="margin:0; max-width:620px; width:100%;">
        <div class="panel-head">
          <b>افزودن عضو جدید شورای اسلامی شهر</b>
          <span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminUI.closeModal()">✕</button>
        </div>
        <div class="panel-body">
          <form onsubmit="AdminCityCouncil.submitAddMember(event)">
            <!-- بخش انتخاب استان و شهر عضو (مستقل از شورای فعال) -->
            <div style="background:var(--surface); border:1px solid var(--border); padding:12px; border-radius:8px; margin-bottom:14px;">
              <div style="font-size:12px; font-weight:bold; color:var(--text-2); margin-bottom:8px;">
                📍 استان و شهر شورا:
              </div>
              <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px;">
                <div class="form-group">
                  <label style="font-size:12px;">استان:</label>
                  <select class="select" id="m_province_id" onchange="AdminCityCouncil.onProvinceSelect(this.value)" required>
                    ${provinceOptions}
                  </select>
                </div>
                <div class="form-group">
                  <label style="font-size:12px;">شهر:</label>
                  <select class="select" id="m_city_id" required>
                    ${initialCitiesHtml}
                  </select>
                </div>
              </div>
              <div style="font-size:11px; color:var(--text-3); margin-top:6px;">
                * پس از ثبت عضو، شورای شهر مربوطه در صورت نبود به شکل خودکار ایجاد و مدیریت خواهد شد.
              </div>
            </div>

            <!-- بخش تصویر پروفایل عضو شورا -->
            <div style="background:var(--surface); border:1px solid var(--border); border-radius:8px; padding:12px; margin-bottom:14px;">
              <div style="display:flex; align-items:center; gap:14px;">
                <div id="m_avatar_preview_box" style="width:58px; height:58px; min-width:58px; border-radius:50%; background:var(--bg-accent); border:2px dashed var(--primary); display:flex; align-items:center; justify-content:center; overflow:hidden;">
                  <span style="font-size:22px; color:var(--primary);">📷</span>
                </div>
                <div style="flex:1;">
                  <label style="font-size:12px; font-weight:bold; display:block; margin-bottom:4px;">تصویر پروفایل عضو شورا:</label>
                  <input type="file" id="m_avatar" accept="image/jpeg,image/png,image/webp" style="font-size:12px; width:100%;" onchange="AdminCityCouncil.onAvatarFileChange(event)">
                  <div style="font-size:11px; color:var(--text-3); margin-top:3px;">فرمت‌های مجاز: JPG، PNG، WEBP (حداکثر ۵ مگابایت)</div>
                </div>
              </div>
              ${AdminUI.progressBarHtml('m_avatar_progress', { hint: 'آماده آپلود تصویر' })}
              <div style="margin-top:10px;">
                <label style="font-size:11px; color:var(--text-2);">یا آدرس اینترنتی تصویر (اختیاری):</label>
                <input class="input" id="m_photo_url" type="url" placeholder="https://... یا انتخاب فایل در بالا" style="font-size:12px; padding:5px 8px; width:100%;" oninput="AdminCityCouncil.onAvatarUrlInput(this.value)">
              </div>
            </div>

            <div class="form-group" style="margin-bottom:12px;">
              <label>نام و نام خانوادگی:</label>
              <input class="input" id="m_full_name" type="text" required placeholder="مثلاً: علی رضایی">
            </div>

            <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px; margin-bottom:12px;">
              <div class="form-group">
                <label>سمت / نقش در شورا:</label>
                <select class="select" id="m_role">
                  <option value="رئیس شورا">رئیس شورا</option>
                  <option value="نایب‌رئیس">نایب‌رئیس</option>
                  <option value="سخنگو">سخنگو</option>
                  <option value="منشی هیئت رئیسه">منشی هیئت رئیسه</option>
                  <option value="عضو شورا" selected>عضو شورا</option>
                </select>
              </div>
              <div class="form-group">
                <label>کمیسیون تخصصی:</label>
                <select class="select" id="m_commission">
                  <option value="برنامه و بودجه">برنامه و بودجه</option>
                  <option value="عمران و حمل‌ونقل" selected>عمران و حمل‌ونقل</option>
                  <option value="خدمات و سلامت شهری">خدمات و سلامت شهری</option>
                  <option value="فرهنگی و امور اجتماعی">فرهنگی و امور اجتماعی</option>
                  <option value="نظارت و حقوقی">نظارت و حقوقی</option>
                  <option value="سایر">سایر کمیسیون‌ها</option>
                </select>
              </div>
            </div>

            <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px; margin-bottom:12px;">
              <div class="form-group">
                <label>حوزه یا منطقه شهری (اختیاری):</label>
                <input class="input" id="m_district" type="text" placeholder="مثلاً: منطقه ۱ و ۳ یا کلیه مناطق">
              </div>
              <div class="form-group">
                <label>گرایش سیاسی / حزبی (اختیاری):</label>
                <input class="input" id="m_party" type="text" placeholder="مستقل">
              </div>
            </div>

            <div class="form-group" style="margin-bottom:12px;">
              <label>راه ارتباطی یا تلفن دفتر (اختیاری):</label>
              <input class="input" id="m_phone_hint" type="text" placeholder="مثلاً: دفتر شورا / شماره تماس">
            </div>

            <!-- بخش حساب کاربری عضو شورا جهت ورود به پارلینک نمایندگان -->
            <div style="background:var(--surface); border:1px solid var(--border); border-radius:8px; padding:12px; margin-bottom:14px;">
              <div style="font-size:12px; font-weight:bold; color:var(--primary); margin-bottom:8px; display:flex; align-items:center; gap:6px;">
                <span>🔐</span>
                <span>حساب کاربری عضو در سامانه نمایندگان:</span>
              </div>
              
              <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px; margin-bottom:10px;">
                <div class="form-group">
                  <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:4px;">
                    <label style="font-size:12px; margin:0;">نام کاربری (انگلیسی):</label>
                    <button type="button" class="btn btn-xs" onclick="AdminCityCouncil.genUsername()" style="padding:1px 6px; font-size:10px;">تولید خودکار</button>
                  </div>
                  <input class="input" id="m_username" type="text" placeholder="مثلاً: shora_tehran1" dir="ltr" style="font-family:monospace; font-size:12px;">
                </div>
                <div class="form-group">
                  <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:4px;">
                    <label style="font-size:12px; margin:0;">رمز عبور ورود:</label>
                    <button type="button" class="btn btn-xs" onclick="AdminCityCouncil.genPassword()" style="padding:1px 6px; font-size:10px;">تولید رمز تصادفی</button>
                  </div>
                  <input class="input" id="m_password" type="text" placeholder="حداقل ۶ نویسه یا خودکار" dir="ltr" style="font-family:monospace; font-size:12px;">
                </div>
              </div>

              <div class="form-group">
                <label style="font-size:12px;">شماره همراه عضو (جهت ورود، پیامک و دریافت کد تأیید):</label>
                <input class="input" id="m_phone" type="tel" placeholder="۰۹۱۲۳۴۵۶۷۸۹ (در صورت خالی بودن شماره پیش‌فرض تولید می‌شود)" dir="ltr" style="font-size:12px;">
              </div>
              <div style="font-size:11px; color:var(--text-3); margin-top:4px;">
                * عضو شورا می‌تواند با این نام کاربری و رمز در برنامه «پارلینک نمایندگان» لاگین کرده و پیام‌های مستقیم و پیشنهادات شهروندان را مدیریت کند.
              </div>
            </div>

            <div class="form-group" style="margin-bottom:16px;">
              <label>بیوگرافی یا سوابق (اختیاری):</label>
              <textarea class="textarea" id="m_bio" rows="2" placeholder="سوابق تحصیلی، اجرایی یا اهداف عضو در شورا..."></textarea>
            </div>

            <div style="display:flex; justify-content:flex-end; gap:8px;">
              <button class="btn btn-sm" type="button" onclick="AdminUI.closeModal()">انصراف</button>
              <button class="btn btn-sm btn-primary" type="submit">ثبت عضو در شورا</button>
            </div>
          </form>
        </div>
      </div>
    `;
    AdminUI.openModal(html);
  }

  function genUsername() {
    const input = document.getElementById('m_username');
    if (!input) return;
    const rand = Math.floor(1000 + Math.random() * 9000);
    input.value = `shora_${rand}`;
  }

  function genPassword() {
    const input = document.getElementById('m_password');
    if (!input) return;
    const chars = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    let pwd = '';
    for (let i = 0; i < 8; i++) {
      pwd += chars.charAt(Math.floor(Math.random() * chars.length));
    }
    input.value = pwd;
  }

  function showCredentialsModal(creds, fullName) {
    const credsText = `اطلاعات ورود عضو شورای اسلامی شهر:
نام و نام خانوادگی: ${fullName || creds.full_name || ''}
سمت: ${creds.role || 'عضو شورای اسلامی شهر'}
نام کاربری: ${creds.username || ''}
رمز عبور: ${creds.password || ''}
شماره همراه: ${creds.phone || ''}
آدرس ورود: برنامه پارلینک نمایندگان`;

    const html = `
      <div class="panel" style="margin:0; max-width:480px; width:100%;">
        <div class="panel-head" style="background:var(--surface);">
          <b style="color:var(--success);">✅ حساب کاربری عضو شورا ایجاد شد</b>
          <span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminUI.closeModal()">✕</button>
        </div>
        <div class="panel-body" style="padding:16px;">
          <p style="font-size:13px; color:var(--text-2); margin-bottom:12px;">
            عضو با موفقیت ثبت شد. اطلاعات ورود زیر را کپی کرده و در اختیار عضو محترم شورا قرار دهید:
          </p>

          <div style="background:var(--bg-accent); border:1px dashed var(--primary); border-radius:8px; padding:12px; margin-bottom:14px; font-family:monospace; font-size:13px; line-height:1.8;">
            <div><b style="font-family:sans-serif; color:var(--text-1);">نام و نام خانوادگی:</b> ${AdminUI.esc(fullName)}</div>
            <div><b style="font-family:sans-serif; color:var(--text-1);">سمت:</b> ${AdminUI.esc(creds.role || 'عضو شورای اسلامی شهر')}</div>
            <div style="margin-top:6px;"><b style="font-family:sans-serif; color:var(--text-1);">نام کاربری:</b> <span style="color:var(--primary); font-weight:bold;">${AdminUI.esc(creds.username)}</span></div>
            <div><b style="font-family:sans-serif; color:var(--text-1);">رمز عبور:</b> <span style="color:var(--primary); font-weight:bold;">${AdminUI.esc(creds.password)}</span></div>
            <div><b style="font-family:sans-serif; color:var(--text-1);">شماره همراه:</b> <span dir="ltr">${AdminUI.esc(creds.phone || '—')}</span></div>
          </div>

          <div style="display:flex; justify-content:space-between; gap:8px;">
            <button class="btn btn-sm btn-primary" onclick="AdminCityCouncil.copyText(${JSON.stringify(credsText)})">📋 کپی کل اطلاعات ورود</button>
            <button class="btn btn-sm" onclick="AdminUI.closeModal()">بستن</button>
          </div>
        </div>
      </div>
    `;
    AdminUI.openModal(html);
  }

  function copyText(text) {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).then(() => {
        AdminUI.toast('اطلاعات ورود در کلیپ‌بورد کپی شد.');
      }).catch(() => {
        prompt('اطلاعات ورود (برای کپی Ctrl+C را بزنید):', text);
      });
    } else {
      prompt('اطلاعات ورود (برای کپی Ctrl+C را بزنید):', text);
    }
  }

  function onAvatarFileChange(e) {
    const file = e.target.files?.[0];
    const previewBox = document.getElementById('m_avatar_preview_box');
    const photoUrlInput = document.getElementById('m_photo_url');
    if (!previewBox) return;
    if (file) {
      const reader = new FileReader();
      reader.onload = function(evt) {
        previewBox.innerHTML = `<img src="${evt.target.result}" style="width:100%; height:100%; object-fit:cover;">`;
      };
      reader.readAsDataURL(file);
      if (photoUrlInput) photoUrlInput.value = '';
      const kb = Math.round(file.size / 1024);
      AdminUI.setUploadProgress('m_avatar_progress', 0, `فایل «${file.name}» (${AdminUI.toFa(kb)} کیلوبایت) — آماده ارسال`);
    } else {
      previewBox.innerHTML = '<span style="font-size:22px; color:var(--primary);">📷</span>';
      AdminUI.setUploadProgress('m_avatar_progress', null);
    }
  }

  function onAvatarUrlInput(val) {
    const previewBox = document.getElementById('m_avatar_preview_box');
    const fileInput = document.getElementById('m_avatar');
    if (!previewBox) return;
    if (fileInput?.files?.[0]) return;
    if (val && val.trim().startsWith('http')) {
      previewBox.innerHTML = `<img src="${AdminUI.esc(val.trim())}" style="width:100%; height:100%; object-fit:cover;" onerror="this.onerror=null; this.parentElement.innerHTML='<span style=\\'font-size:22px; color:var(--error);\\'>⚠️</span>'">`;
    } else {
      previewBox.innerHTML = '<span style="font-size:22px; color:var(--primary);">📷</span>';
    }
  }

  async function onProvinceSelect(provinceId) {
    const citySelect = document.getElementById('m_city_id');
    if (!citySelect) return;
    if (!provinceId) {
      citySelect.innerHTML = '<option value="">— ابتدا استان را انتخاب کنید —</option>';
      return;
    }
    citySelect.innerHTML = '<option value="">در حال دریافت شهرهای استان...</option>';
    const cities = await loadCitiesForProvince(parseInt(provinceId));
    if (!cities || !cities.length) {
      citySelect.innerHTML = '<option value="">شهری برای این استان یافت نشد</option>';
      return;
    }
    citySelect.innerHTML = '<option value="">— انتخاب شهر —</option>' +
      cities.map((c) => `<option value="${c.id}">${AdminUI.esc(c.name)}</option>`).join('');
  }

  async function submitAddMember(e) {
    e.preventDefault();
    const cityId = parseInt(document.getElementById('m_city_id')?.value || '0');
    const fullName = document.getElementById('m_full_name')?.value.trim() || '';
    const role = document.getElementById('m_role')?.value || 'عضو شورا';
    const commission = document.getElementById('m_commission')?.value.trim() || '';
    const district = document.getElementById('m_district')?.value.trim() || '';
    const party = document.getElementById('m_party')?.value.trim() || 'مستقل';
    const phoneHint = document.getElementById('m_phone_hint')?.value.trim() || '';
    const bio = document.getElementById('m_bio')?.value.trim() || '';
    const photoUrl = document.getElementById('m_photo_url')?.value.trim() || '';
    const username = document.getElementById('m_username')?.value.trim() || '';
    const password = document.getElementById('m_password')?.value.trim() || '';
    const phone = document.getElementById('m_phone')?.value.trim() || '';
    const avatarFile = document.getElementById('m_avatar')?.files?.[0];

    if (!cityId) {
      AdminUI.toast('لطفاً استان و شهر عضو را مشخص کنید.');
      return;
    }
    if (!fullName) {
      AdminUI.toast('نام و نام خانوادگی عضو الزامی است.');
      return;
    }

    const submitBtn = document.querySelector('#modal form button[type="submit"]') || document.querySelector('#modal button.btn-primary');
    if (submitBtn) {
      submitBtn.disabled = true;
      submitBtn.textContent = avatarFile ? 'در حال آپلود تصویر و ثبت…' : 'در حال ثبت…';
    }
    if (avatarFile) {
      AdminUI.setUploadProgress('m_avatar_progress', 0, 'در حال شروع آپلود تصویر…');
    }

    try {
      let res;
      if (avatarFile) {
        const fd = new FormData();
        fd.append('city_id', cityId);
        fd.append('full_name', fullName);
        fd.append('role', role);
        fd.append('commission', commission);
        fd.append('district', district);
        fd.append('party', party);
        fd.append('phone_hint', phoneHint);
        fd.append('bio', bio);
        fd.append('avatar', avatarFile);
        if (photoUrl) fd.append('photo_url', photoUrl);
        if (username) fd.append('username', username);
        if (password) fd.append('password', password);
        if (phone) fd.append('phone', phone);
        res = await AdminApi.postForm('/api/admin/council-members', fd, (percent) => {
          if (percent < 100) {
            AdminUI.setUploadProgress('m_avatar_progress', percent, `در حال آپلود تصویر (${AdminUI.toFa(percent)}٪)…`);
          } else {
            AdminUI.setUploadProgress('m_avatar_progress', 100, 'فایل ارسال شد، در حال ثبت اطلاعات در سرور…');
          }
        });
      } else {
        res = await AdminApi.post('/api/admin/council-members', {
          city_id: cityId,
          full_name: fullName,
          role: role,
          commission: commission,
          district: district,
          party: party,
          phone_hint: phoneHint,
          bio: bio,
          photo_url: photoUrl || null,
          username: username || null,
          password: password || null,
          phone: phone || null,
        });
      }
      AdminUI.setUploadProgress('m_avatar_progress', null);

      state.tab = 'current';
      await loadCityCouncil(cityId);
      loadActiveCouncils();

      if (res && res.credentials) {
        showCredentialsModal(res.credentials, fullName);
      } else {
        AdminUI.closeModal();
        AdminUI.toast('عضو شورا با موفقیت ثبت شد.');
      }
    } catch (err) {
      AdminUI.setUploadProgress('m_avatar_progress', null);
      AdminUI.toast(err.message || 'خطا در افزودن عضو');
    } finally {
      if (submitBtn) {
        submitBtn.disabled = false;
        submitBtn.textContent = 'ذخیره عضو';
      }
    }
  }

  async function viewAndEditMember(id) {
    let m = state.members.find(x => x.id === id);
    if (!m) {
      try {
        const res = await AdminApi.get('/api/council-members/' + id);
        m = res.data || res.member || res;
      } catch (e) {
        AdminUI.toast('خطا در دریافت مشخصات عضو شورا: ' + e.message);
        return;
      }
    }

    const photoUrl = m.photo_url || '';
    window._pendingEditMemberAvatar = null;

    const commissions = [
      'عمران، توسعه و خدمات شهری',
      'فرهنگی، اجتماعی و ورزشی',
      'برنامه، بودجه و امور حقوقی',
      'حمل و نقل و ترافیک',
      'سلامت، محیط زیست و خدمات شهری',
      'نظارت و بازرسی',
      'معماری و شهرسازی',
      'امور اقتصادی و سرمایه‌گذاری',
    ];

    const roles = [
      'رئیس شورا',
      'نایب رئیس شورا',
      'سخنگوی شورا',
      'خزانه‌دار شورا',
      'دبیر اول',
      'دبیر دوم',
      'رئیس کمیسیون',
      'عضو شورا',
    ];

    const html = `
      <div class="panel" style="margin:0; max-width:640px; width:100%;">
        <div class="panel-head">
          <b>مشاهده و مدیریت عضو شورا #${AdminUI.toFa(m.id)}</b>
          <span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminUI.closeModal()">✕</button>
        </div>
        <div class="panel-body" style="max-height:calc(85vh - 120px); overflow-y:auto; padding-top:14px;">
          <!-- کارت بالا: تصویر و آمار -->
          <div style="display:flex; align-items:center; gap:16px; padding:12px 16px; border-radius:12px; background:var(--bg); border:1px solid var(--border); margin-bottom:16px;">
            <div style="position:relative; flex-shrink:0; text-align:center;">
              <div id="m_edit_avatar_preview" style="width:72px; height:72px; border-radius:50%; overflow:hidden; border:2.5px solid var(--primary); background:#fff; display:flex; align-items:center; justify-content:center; box-shadow:0 2px 6px rgba(0,0,0,0.1);">
                ${photoUrl
                  ? `<img src="${AdminUI.esc(photoUrl)}" alt="" style="width:100%;height:100%;object-fit:cover;">`
                  : `<span style="font-size:28px; color:var(--text-3);">👤</span>`
                }
              </div>
              <input type="file" id="m_edit_avatar_file" accept="image/*" style="display:none;" onchange="AdminCityCouncil.onEditAvatarFileChange(event)">
              <button type="button" class="btn btn-sm btn-outline" style="margin-top:6px; font-size:11px; padding:2px 8px;" onclick="document.getElementById('m_edit_avatar_file').click()">
                📷 تغییر عکس
              </button>
            </div>
            <div style="flex:1; min-width:0;">
              <h3 style="margin:0 0 4px; font-size:16px; font-weight:800;">${AdminUI.esc(m.full_name || 'عضو بدون نام')}</h3>
              <div style="display:flex; gap:6px; flex-wrap:wrap; margin-bottom:6px;">
                <span class="chip chip-purple">${AdminUI.esc(m.role || 'عضو شورا')}</span>
                <span class="chip chip-blue">${AdminUI.esc(m.commission || 'بدون کمیسیون')}</span>
                ${m.district ? `<span class="chip chip-neutral">حوزه: ${AdminUI.esc(m.district)}</span>` : ''}
              </div>
              <div style="font-size:12px; color:var(--text-3); display:flex; gap:12px; flex-wrap:wrap;">
                ${m.username ? `<span>👤 یوزرنیم: <b dir="ltr">@${AdminUI.esc(m.username)}</b></span>` : ''}
                ${m.user_phone ? `<span>📱 همراه: <span dir="ltr">${AdminUI.esc(m.user_phone)}</span></span>` : ''}
                <span>👥 دنبال‌کنندگان: ${AdminUI.toFa(m.followers_count || 0)}</span>
              </div>
            </div>
          </div>

          <!-- فرم مشخصات عضو -->
          <form onsubmit="AdminCityCouncil.submitEditMember(${m.id}, event)">
            <div class="grid-2" style="gap:12px; margin-bottom:12px;">
              <div>
                <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">نام و نام خانوادگی:*</label>
                <input class="input" id="edit_m_full_name" type="text" required value="${AdminUI.esc(m.full_name || '')}">
              </div>
              <div>
                <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">سمت در شورا:*</label>
                <select class="select" id="edit_m_role" style="width:100%;">
                  ${roles.map(r => `<option value="${r}" ${m.role === r ? 'selected' : ''}>${r}</option>`).join('')}
                  ${!roles.includes(m.role) && m.role ? `<option value="${AdminUI.esc(m.role)}" selected>${AdminUI.esc(m.role)}</option>` : ''}
                </select>
              </div>
            </div>

            <div class="grid-2" style="gap:12px; margin-bottom:12px;">
              <div>
                <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">کمیسیون تخصصی:</label>
                <select class="select" id="edit_m_commission" style="width:100%;">
                  <option value="">— انتخاب کمیسیون —</option>
                  ${commissions.map(c => `<option value="${c}" ${m.commission === c ? 'selected' : ''}>${c}</option>`).join('')}
                  ${!commissions.includes(m.commission) && m.commission ? `<option value="${AdminUI.esc(m.commission)}" selected>${AdminUI.esc(m.commission)}</option>` : ''}
                </select>
              </div>
              <div>
                <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">حوزه یا منطقه فعالیت:</label>
                <input class="input" id="edit_m_district" type="text" value="${AdminUI.esc(m.district || '')}" placeholder="مثلاً: منطقه ۱، ۲ یا سراسر شهر">
              </div>
            </div>

            <div class="grid-2" style="gap:12px; margin-bottom:12px;">
              <div>
                <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">گرایش یا ائتلاف سیاسی/حزبی:</label>
                <input class="input" id="edit_m_party" type="text" value="${AdminUI.esc(m.party || 'مستقل')}" placeholder="مثلاً: مستقل، ائتلاف شهروند...">
              </div>
              <div>
                <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">شماره یا نشانی ارتباط مردمی:</label>
                <input class="input" id="edit_m_phone_hint" type="text" value="${AdminUI.esc(m.phone_hint || '')}" placeholder="شماره دفتر یا ساعات پاسخگویی">
              </div>
            </div>

            <div style="background:var(--bg); border:1px dashed var(--border); border-radius:10px; padding:12px; margin-bottom:14px;">
              <div style="font-size:12px; font-weight:700; margin-bottom:8px;">🔐 حساب کاربری ورود به سامانه:</div>
              <div class="grid-2" style="gap:12px;">
                <div>
                  <label style="display:block; font-size:11px; margin-bottom:3px;">نام کاربری (Username):</label>
                  <input class="input" id="edit_m_username" dir="ltr" value="${AdminUI.esc(m.username || '')}" placeholder="نام کاربری لاگین">
                </div>
                <div>
                  <label style="display:block; font-size:11px; margin-bottom:3px;">رمز عبور جدید (اختیاری):</label>
                  <input class="input" id="edit_m_password" type="password" dir="ltr" placeholder="جهت تغییر رمز وارد کنید">
                </div>
              </div>
              <div style="margin-top:8px;">
                <label style="display:block; font-size:11px; margin-bottom:3px;">شماره همراه متصل به حساب:</label>
                <input class="input" id="edit_m_phone" type="tel" dir="ltr" value="${AdminUI.esc(m.user_phone || '')}" placeholder="09xxxxxxxxx">
              </div>
            </div>

            <div style="margin-bottom:14px;">
              <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">بیوگرافی یا سوابق:</label>
              <textarea class="textarea" id="edit_m_bio" rows="3" style="width:100%; resize:vertical;" placeholder="سوابق تحصیلی، اجرایی یا برنامه‌ها...">${AdminUI.esc(m.bio || '')}</textarea>
            </div>

            <div style="margin-bottom:16px;">
              <label style="display:block; font-size:11px; color:var(--text-3); margin-bottom:3px;">آدرس مستقیم تصویر (اختیاری):</label>
              <input class="input input-sm" id="edit_m_photo_url" type="text" dir="ltr" style="font-size:12px; width:100%;" value="${AdminUI.esc(m.photo_url || '')}">
            </div>

            <div class="modal-foot" style="display:flex; justify-content:space-between; align-items:center; padding:12px 0 0;">
              <button type="button" class="btn btn-ghost-danger" onclick="AdminCityCouncil.deleteMember(${m.id})">🗑️ حذف این عضو</button>
              <div style="display:flex; gap:8px;">
                <button type="button" class="btn btn-outline" onclick="AdminUI.closeModal()">انصراف</button>
                <button type="submit" id="btnSaveEditMember" class="btn btn-primary">💾 ذخیره تغییرات</button>
              </div>
            </div>
          </form>
        </div>
      </div>
    `;
    AdminUI.openModal(html);
  }

  function onEditAvatarFileChange(e) {
    const file = e.target.files?.[0];
    if (!file) return;
    window._pendingEditMemberAvatar = file;
    const reader = new FileReader();
    reader.onload = (ev) => {
      const box = document.getElementById('m_edit_avatar_preview');
      if (box) {
        box.innerHTML = `<img src="${ev.target.result}" alt="پیش‌نمایش" style="width:100%;height:100%;object-fit:cover;">`;
      }
    };
    reader.readAsDataURL(file);
  }

  async function submitEditMember(id, e) {
    if (e && e.preventDefault) e.preventDefault();
    const btn = document.getElementById('btnSaveEditMember');
    if (btn) { btn.disabled = true; btn.textContent = 'در حال ذخیره‌سازی…'; }

    try {
      const fd = new FormData();
      fd.append('full_name', (document.getElementById('edit_m_full_name')?.value || '').trim());
      fd.append('role', document.getElementById('edit_m_role')?.value || 'عضو شورا');
      fd.append('commission', (document.getElementById('edit_m_commission')?.value || '').trim());
      fd.append('district', (document.getElementById('edit_m_district')?.value || '').trim());
      fd.append('party', (document.getElementById('edit_m_party')?.value || '').trim());
      fd.append('phone_hint', (document.getElementById('edit_m_phone_hint')?.value || '').trim());
      fd.append('bio', (document.getElementById('edit_m_bio')?.value || '').trim());
      
      const photoUrl = (document.getElementById('edit_m_photo_url')?.value || '').trim();
      if (photoUrl) fd.append('photo_url', photoUrl);

      const username = (document.getElementById('edit_m_username')?.value || '').trim();
      if (username) fd.append('username', username);

      const password = (document.getElementById('edit_m_password')?.value || '').trim();
      if (password) fd.append('password', password);

      const phone = (document.getElementById('edit_m_phone')?.value || '').trim();
      if (phone) fd.append('phone', phone);

      if (window._pendingEditMemberAvatar) {
        fd.append('avatar', window._pendingEditMemberAvatar);
      }

      await AdminApi.postForm('/api/admin/council-members/' + id, fd);
      AdminUI.toast('اطلاعات عضو شورا با موفقیت به‌روزرسانی شد.', 'success');
      AdminUI.closeModal();

      if (state.selectedCityId) {
        await loadCityCouncil(state.selectedCityId);
      }
    } catch (err) {
      AdminUI.toast(err.message || 'خطا در ویرایش عضو شورا', 'error');
      if (btn) { btn.disabled = false; btn.textContent = '💾 ذخیره تغییرات'; }
    }
  }

  function openAddResolutionModal() {
    const c = state.selectedCouncil;
    if (!c) return;

    const html = `
      <div class="panel" style="margin:0;">
        <div class="panel-head">
          <b>ثبت مصوبه جدید برای شورای شهر ${AdminUI.esc(c.city_name)}</b>
          <span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminUI.closeModal()">✕</button>
        </div>
        <div class="panel-body">
          <form onsubmit="AdminCityCouncil.submitAddResolution(event)">
            <input type="hidden" id="r_council_id" value="${c.id}">
            <div class="form-group" style="margin-bottom:12px;">
              <label>عنوان مصوبه:</label>
              <input class="input" id="r_title" type="text" required placeholder="عنوان مصوبه شهری">
            </div>
            <div class="form-group" style="margin-bottom:12px;">
              <label>خلاصه مصوبه:</label>
              <textarea class="textarea" id="r_summary" rows="2" required placeholder="شرح مختصر تصمیم و مصوبه شورا..."></textarea>
            </div>
            <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px; margin-bottom:12px;">
              <div class="form-group">
                <label>دستگاه مجری (اختیاری):</label>
                <input class="input" id="r_executive_body" type="text" placeholder="مثلاً: شهرداری منطقه ۲، سازمان عمران">
              </div>
              <div class="form-group">
                <label>بودجه مصوب (اختیاری):</label>
                <input class="input" id="r_budget" type="text" placeholder="مثلاً: ۱۰ میلیارد ریال">
              </div>
            </div>
            <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px; margin-bottom:16px;">
              <div class="form-group">
                <label>دسته‌بندی:</label>
                <select class="select" id="r_category">
                  <option value="عمران">عمران</option>
                  <option value="حمل‌ونقل">حمل‌ونقل</option>
                  <option value="محیط زیست">محیط زیست</option>
                  <option value="فرهنگی">فرهنگی</option>
                  <option value="سلامت">سلامت</option>
                  <option value="نظارت">نظارت</option>
                  <option value="بودجه">بودجه</option>
                </select>
              </div>
              <div class="form-group">
                <label>وضعیت اولیه مصوبه:</label>
                <select class="select" id="r_status">
                  <option value="تصویب‌شده" selected>تصویب‌شده</option>
                  <option value="ابلاغ به شهرداری">ابلاغ به شهرداری</option>
                  <option value="در حال اجرا">در حال اجرا</option>
                  <option value="در دست بررسی">در دست بررسی</option>
                </select>
              </div>
            </div>
            <div style="display:flex; justify-content:flex-end; gap:8px;">
              <button class="btn btn-sm" type="button" onclick="AdminUI.closeModal()">انصراف</button>
              <button class="btn btn-sm btn-primary" type="submit">ثبت مصوبه</button>
            </div>
          </form>
        </div>
      </div>
    `;
    AdminUI.openModal(html);
  }

  async function submitAddResolution(e) {
    e.preventDefault();
    const councilId = parseInt(document.getElementById('r_council_id')?.value || '0');
    const title = document.getElementById('r_title')?.value.trim() || '';
    const summary = document.getElementById('r_summary')?.value.trim() || '';
    const category = document.getElementById('r_category')?.value || 'عمران';
    const status = document.getElementById('r_status')?.value || 'تصویب‌شده';
    const executiveBody = document.getElementById('r_executive_body')?.value.trim() || '';
    const budget = document.getElementById('r_budget')?.value.trim() || '';

    if (!title || !summary || !councilId) {
      AdminUI.toast('عنوان و خلاصه مصوبه الزامی است.');
      return;
    }

    try {
      await AdminApi.post('/api/admin/city-resolutions', {
        council_id: councilId,
        title: title,
        summary: summary,
        category: category,
        status: status,
        executive_body: executiveBody,
        budget: budget,
        progress_percent: 0,
      });
      AdminUI.closeModal();
      AdminUI.toast('مصوبه با موفقیت ثبت شد.');
      loadCityCouncil(state.selectedCityId);
      loadActiveCouncils();
    } catch (err) {
      AdminUI.toast(err.message || 'خطا در ثبت مصوبه');
    }
  }

  async function openResolutionTrackingModal(resolutionId) {
    try {
      const res = await AdminApi.get(`/api/admin/city-resolutions/${resolutionId}`);
      const r = res.data;
      if (!r) {
        AdminUI.toast('اطلاعات مصوبه یافت نشد.');
        return;
      }
      renderResolutionTrackingModal(r);
    } catch (err) {
      AdminUI.toast(err.message || 'خطا در بارگذاری اطلاعات مصوبه');
    }
  }

  function renderResolutionTrackingModal(r) {
    const p = Math.max(0, Math.min(100, parseInt(r.progress_percent || 0)));
    const timeline = r.timeline || [];
    const reports = r.reports || [];

    const timelineHtml = !timeline.length
      ? '<div style="font-size:12px; color:var(--text-3); padding:10px 0;">هنوز مرحله‌ای برای روند کار این مصوبه ثبت نشده است.</div>'
      : `<div style="display:flex; flex-direction:column; gap:8px; margin-bottom:12px;">
          ${timeline.map((step) => {
            const statusLabel = step.status === 'completed' ? 'تکمیل‌شده' : (step.status === 'in_progress' ? 'در حال انجام' : 'در انتظار');
            const statusChip = step.status === 'completed' ? 'chip-green' : (step.status === 'in_progress' ? 'chip-blue' : 'chip-neutral');
            return `
              <div style="background:var(--bg); border:1px solid var(--border); border-radius:8px; padding:8px 12px; display:flex; justify-content:space-between; align-items:flex-start; gap:10px;">
                <div style="flex:1;">
                  <div style="display:flex; align-items:center; gap:8px; margin-bottom:4px;">
                    <span class="chip ${statusChip}" style="font-size:10px;">${statusLabel}</span>
                    <b style="font-size:13px;">${AdminUI.esc(step.step_title)}</b>
                    ${step.step_date ? `<span style="font-size:11px; color:var(--text-3);">(${AdminUI.toFa(step.step_date)})</span>` : ''}
                  </div>
                  ${step.description ? `<div style="font-size:12px; color:var(--text-2); line-height:1.5;">${AdminUI.esc(step.description)}</div>` : ''}
                </div>
                <button class="btn btn-sm btn-danger" style="padding:2px 8px; font-size:11px;" onclick="AdminCityCouncil.deleteTimelineStep(${r.id}, ${step.id})">حذف</button>
              </div>
            `;
          }).join('')}
        </div>`;

    const reportsHtml = !reports.length
      ? '<div style="font-size:12px; color:var(--text-3); padding:10px 0;">هنوز گزارش نظارتی برای این مصوبه ثبت نشده است.</div>'
      : `<div style="display:flex; flex-direction:column; gap:8px; margin-bottom:12px;">
          ${reports.map((rep) => `
            <div style="background:var(--bg); border:1px solid var(--border); border-radius:8px; padding:10px 12px; display:flex; justify-content:space-between; align-items:flex-start; gap:10px;">
              <div style="flex:1;">
                <div style="display:flex; align-items:center; gap:8px; margin-bottom:4px;">
                  <b style="font-size:13px;">${AdminUI.esc(rep.title)}</b>
                  ${rep.reporter_name ? `<span class="chip chip-blue" style="font-size:10px;">ناظر: ${AdminUI.esc(rep.reporter_name)}</span>` : ''}
                  ${rep.progress_percent !== null && rep.progress_percent !== undefined ? `<span class="chip chip-green" style="font-size:10px;">پیشرفت: ${AdminUI.toFa(rep.progress_percent)}٪</span>` : ''}
                  ${rep.created_at ? `<span style="font-size:10px; color:var(--text-3);">${AdminUI.toFa(rep.created_at.substring(0, 10))}</span>` : ''}
                </div>
                <div style="font-size:12px; color:var(--text-2); line-height:1.5; margin-bottom:4px; white-space:pre-line;">
                  ${AdminUI.esc(rep.report_text)}
                </div>
                ${rep.attachment_url ? `
                  <a href="${AdminUI.esc(rep.attachment_url)}" target="_blank" style="font-size:11px; color:var(--primary); text-decoration:underline;">
                    📎 مشاهده پیوست یا مستندات
                  </a>
                ` : ''}
              </div>
              <button class="btn btn-sm btn-danger" style="padding:2px 8px; font-size:11px;" onclick="AdminCityCouncil.deleteReport(${r.id}, ${rep.id})">حذف</button>
            </div>
          `).join('')}
        </div>`;

    const html = `
      <div class="panel" style="margin:0; width:100%; max-width:760px;">
        <div class="panel-head" style="align-items:flex-start;">
          <div>
            <b>روند کار، نظارت و گزارش‌های مصوبه</b>
            <div style="font-size:12px; color:var(--text-2); margin-top:2px;">«${AdminUI.esc(r.title)}»</div>
          </div>
          <span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminUI.closeModal()">✕</button>
        </div>
        <div class="modal-body" style="padding:16px; max-height:76vh; overflow-y:auto;">
          
          <!-- بخش اول: بروزرسانی وضعیت و درصد پیشرفت کلی -->
          <div style="background:var(--surface); border:1px solid var(--border); border-radius:10px; padding:12px 14px; margin-bottom:16px;">
            <div style="font-size:13px; font-weight:bold; margin-bottom:10px; color:var(--primary);">
              ⚡ وضعیت و پیشرفت اجرایی پروژه
            </div>
            <form onsubmit="AdminCityCouncil.submitUpdateResolutionStatus(event, ${r.id})">
              <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px; margin-bottom:10px;">
                <div class="form-group">
                  <label style="font-size:12px;">وضعیت اجرایی:</label>
                  <select class="select" id="trk_status" style="width:100%; padding:6px 8px;">
                    <option value="تصویب‌شده" ${r.status === 'تصویب‌شده' ? 'selected' : ''}>تصویب‌شده در شورا</option>
                    <option value="ابلاغ به شهرداری" ${r.status === 'ابلاغ به شهرداری' ? 'selected' : ''}>ابلاغ به شهرداری</option>
                    <option value="مناقصه و تعیین پیمانکار" ${r.status === 'مناقصه و تعیین پیمانکار' ? 'selected' : ''}>مناقصه و تعیین پیمانکار</option>
                    <option value="در حال اجرا" ${r.status === 'در حال اجرا' ? 'selected' : ''}>در حال اجرا (عملیاتی)</option>
                    <option value="بهره‌برداری آزمایشی" ${r.status === 'بهره‌برداری آزمایشی' ? 'selected' : ''}>بهره‌برداری آزمایشی</option>
                    <option value="تکمیل و خاتمه‌یافته" ${r.status === 'تکمیل و خاتمه‌یافته' ? 'selected' : ''}>تکمیل و خاتمه‌یافته</option>
                    <option value="متوقف / معلق" ${r.status === 'متوقف / معلق' ? 'selected' : ''}>متوقف / معلق</option>
                  </select>
                </div>
                <div class="form-group">
                  <label style="font-size:12px;">درصد پیشرفت کلی (۰ تا ۱۰۰٪):</label>
                  <input class="input" id="trk_progress" type="number" min="0" max="100" value="${p}" style="width:100%; padding:6px 8px;">
                </div>
              </div>
              <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px; margin-bottom:10px;">
                <div class="form-group">
                  <label style="font-size:12px;">دستگاه مجری:</label>
                  <input class="input" id="trk_executive_body" type="text" value="${AdminUI.esc(r.executive_body || '')}" placeholder="مثلاً: شهرداری منطقه ۲، سازمان نوسازی" style="width:100%; padding:6px 8px;">
                </div>
                <div class="form-group">
                  <label style="font-size:12px;">بودجه مصوب:</label>
                  <input class="input" id="trk_budget" type="text" value="${AdminUI.esc(r.budget || '')}" placeholder="مثلاً: ۱۲ میلیارد ریال" style="width:100%; padding:6px 8px;">
                </div>
              </div>
              <div style="display:flex; justify-content:flex-end;">
                <button class="btn btn-sm btn-primary" type="submit">ذخیره مشخصات و وضعیت پیشرفت</button>
              </div>
            </form>
          </div>

          <!-- بخش دوم: مراحل تایم‌لاین و روند کار -->
          <div style="background:var(--surface); border:1px solid var(--border); border-radius:10px; padding:12px 14px; margin-bottom:16px;">
            <div style="font-size:13px; font-weight:bold; margin-bottom:10px; color:var(--primary); display:flex; align-items:center; justify-content:space-between;">
              <span>🗓 تایم‌لاین و گام‌های روند کار (${AdminUI.toFa(timeline.length)})</span>
            </div>
            ${timelineHtml}
            <details style="margin-top:10px; border-top:1px dashed var(--border); padding-top:10px;">
              <summary style="font-size:12px; font-weight:bold; cursor:pointer; color:var(--primary);">+ افزودن مرحله جدید به روند کار</summary>
              <form onsubmit="AdminCityCouncil.submitAddTimelineStep(event, ${r.id})" style="margin-top:10px;">
                <div style="display:grid; grid-template-columns: 2fr 1fr 1fr; gap:8px; margin-bottom:8px;">
                  <div class="form-group">
                    <label style="font-size:11px;">عنوان مرحله:</label>
                    <input class="input" id="step_title" type="text" required placeholder="مثلاً: ابلاغ به شهرداری / مناقصه" style="width:100%; padding:5px 8px; font-size:12px;">
                  </div>
                  <div class="form-group">
                    <label style="font-size:11px;">تاریخ (اختیاری):</label>
                    <input class="input" id="step_date" type="text" placeholder="مثلاً: ۱۴۰۳/۰۴/۱۵" style="width:100%; padding:5px 8px; font-size:12px;">
                  </div>
                  <div class="form-group">
                    <label style="font-size:11px;">وضعیت مرحله:</label>
                    <select class="select" id="step_status" style="width:100%; padding:5px 8px; font-size:12px;">
                      <option value="completed">تکمیل‌شده</option>
                      <option value="in_progress" selected>در حال انجام</option>
                      <option value="pending">در انتظار اقدام</option>
                    </select>
                  </div>
                </div>
                <div class="form-group" style="margin-bottom:8px;">
                  <label style="font-size:11px;">شرح یا توضیحات مرحله:</label>
                  <textarea class="textarea" id="step_desc" rows="2" placeholder="توضیح اقدامات صورت گرفته یا نتایج این مرحله..." style="width:100%; padding:5px 8px; font-size:12px;"></textarea>
                </div>
                <div style="display:flex; justify-content:flex-end;">
                  <button class="btn btn-sm btn-primary" type="submit">+ افزودن مرحله به تایم‌لاین</button>
                </div>
              </form>
            </details>
          </div>

          <!-- بخش سوم: گزارش‌های نظارتی و بازرسی -->
          <div style="background:var(--surface); border:1px solid var(--border); border-radius:10px; padding:12px 14px;">
            <div style="font-size:13px; font-weight:bold; margin-bottom:10px; color:var(--primary); display:flex; align-items:center; justify-content:space-between;">
              <span>📋 گزارش‌های نظارتی و بازرسی (${AdminUI.toFa(reports.length)})</span>
            </div>
            ${reportsHtml}
            <details style="margin-top:10px; border-top:1px dashed var(--border); padding-top:10px;">
              <summary style="font-size:12px; font-weight:bold; cursor:pointer; color:var(--primary);">+ ثبت گزارش نظارتی جدید</summary>
              <form onsubmit="AdminCityCouncil.submitAddReport(event, ${r.id})" style="margin-top:10px;">
                <div style="display:grid; grid-template-columns: 2fr 1fr 1fr; gap:8px; margin-bottom:8px;">
                  <div class="form-group">
                    <label style="font-size:11px;">عنوان گزارش:</label>
                    <input class="input" id="rep_title" type="text" required placeholder="مثلاً: گزارش بازرسی میدانی کمیسیون عمران" style="width:100%; padding:5px 8px; font-size:12px;">
                  </div>
                  <div class="form-group">
                    <label style="font-size:11px;">نام ناظر / گزارشگر:</label>
                    <input class="input" id="rep_name" type="text" placeholder="مثلاً: کمیسیون عمران / مهندس رضایی" style="width:100%; padding:5px 8px; font-size:12px;">
                  </div>
                  <div class="form-group">
                    <label style="font-size:11px;">درصد پیشرفت ثبت‌شده:</label>
                    <input class="input" id="rep_progress" type="number" min="0" max="100" placeholder="مثلاً: ۵۰" style="width:100%; padding:5px 8px; font-size:12px;">
                  </div>
                </div>
                <div class="form-group" style="margin-bottom:8px;">
                  <label style="font-size:11px;">متن و شرح گزارش:</label>
                  <textarea class="textarea" id="rep_text" rows="3" required placeholder="نتایج بررسی، موانع اجرایی یا دستاوردهای پروژه..." style="width:100%; padding:5px 8px; font-size:12px;"></textarea>
                </div>
                <div class="form-group" style="margin-bottom:8px;">
                  <label style="font-size:11px;">لینک سند / پیوست (اختیاری):</label>
                  <input class="input" id="rep_url" type="url" placeholder="https://..." style="width:100%; padding:5px 8px; font-size:12px;">
                </div>
                <div style="display:flex; justify-content:flex-end;">
                  <button class="btn btn-sm btn-primary" type="submit">+ ثبت گزارش نظارتی</button>
                </div>
              </form>
            </details>
          </div>

        </div>
        <div style="display:flex; justify-content:flex-end; padding:10px 16px; border-top:1px solid var(--border);">
          <button class="btn btn-sm" onclick="AdminUI.closeModal()">بستن</button>
        </div>
      </div>
    `;

    const modal = document.getElementById('modal');
    if (modal) {
      modal.classList.add('wide');
    }
    AdminUI.openModal(html);
  }

  async function submitUpdateResolutionStatus(e, resId) {
    e.preventDefault();
    const status = document.getElementById('trk_status')?.value || 'تصویب‌شده';
    const progress = parseInt(document.getElementById('trk_progress')?.value || '0');
    const executiveBody = document.getElementById('trk_executive_body')?.value.trim() || '';
    const budget = document.getElementById('trk_budget')?.value.trim() || '';

    try {
      await AdminApi.patch(`/api/admin/city-resolutions/${resId}`, {
        status,
        progress_percent: progress,
        executive_body: executiveBody,
        budget,
      });
      AdminUI.toast('مشخصات و وضعیت مصوبه به‌روزرسانی شد.');
      await openResolutionTrackingModal(resId);
      loadCityCouncil(state.selectedCityId);
    } catch (err) {
      AdminUI.toast(err.message || 'خطا در به‌روزرسانی مصوبه');
    }
  }

  async function submitAddTimelineStep(e, resId) {
    e.preventDefault();
    const title = document.getElementById('step_title')?.value.trim() || '';
    const date = document.getElementById('step_date')?.value.trim() || '';
    const status = document.getElementById('step_status')?.value || 'in_progress';
    const desc = document.getElementById('step_desc')?.value.trim() || '';

    if (!title) {
      AdminUI.toast('عنوان مرحله الزامی است.');
      return;
    }

    try {
      await AdminApi.post(`/api/admin/city-resolutions/${resId}/timeline`, {
        step_title: title,
        step_date: date,
        status: status,
        description: desc,
      });
      AdminUI.toast('مرحله جدید به روند کار اضافه شد.');
      await openResolutionTrackingModal(resId);
      loadCityCouncil(state.selectedCityId);
    } catch (err) {
      AdminUI.toast(err.message || 'خطا در افزودن مرحله');
    }
  }

  async function deleteTimelineStep(resId, stepId) {
    if (!AdminUI.confirmAction('آیا از حذف این مرحله از روند کار اطمینان دارید؟')) return;
    try {
      await AdminApi.del(`/api/admin/city-resolutions/timeline/${stepId}`);
      AdminUI.toast('مرحله حذف شد.');
      await openResolutionTrackingModal(resId);
      loadCityCouncil(state.selectedCityId);
    } catch (err) {
      AdminUI.toast(err.message || 'خطا در حذف مرحله');
    }
  }

  async function submitAddReport(e, resId) {
    e.preventDefault();
    const title = document.getElementById('rep_title')?.value.trim() || '';
    const reporterName = document.getElementById('rep_name')?.value.trim() || '';
    const progressVal = document.getElementById('rep_progress')?.value;
    const progress = progressVal !== '' && progressVal !== undefined ? parseInt(progressVal) : null;
    const text = document.getElementById('rep_text')?.value.trim() || '';
    const url = document.getElementById('rep_url')?.value.trim() || '';

    if (!title || !text) {
      AdminUI.toast('عنوان و متن گزارش الزامی است.');
      return;
    }

    try {
      await AdminApi.post(`/api/admin/city-resolutions/${resId}/reports`, {
        title,
        reporter_name: reporterName,
        progress_percent: progress,
        report_text: text,
        attachment_url: url,
      });
      AdminUI.toast('گزارش نظارتی با موفقیت ثبت شد.');
      await openResolutionTrackingModal(resId);
      loadCityCouncil(state.selectedCityId);
    } catch (err) {
      AdminUI.toast(err.message || 'خطا در ثبت گزارش');
    }
  }

  async function deleteReport(resId, reportId) {
    if (!AdminUI.confirmAction('آیا از حذف این گزارش نظارتی اطمینان دارید؟')) return;
    try {
      await AdminApi.del(`/api/admin/city-resolutions/reports/${reportId}`);
      AdminUI.toast('گزارش حذف شد.');
      await openResolutionTrackingModal(resId);
      loadCityCouncil(state.selectedCityId);
    } catch (err) {
      AdminUI.toast(err.message || 'خطا در حذف گزارش');
    }
  }

  async function deleteMember(id) {
    if (!AdminUI.confirmAction(`آیا از حذف عضو شورا #${id} اطمینان دارید؟`)) return;
    try {
      await AdminApi.del(`/api/admin/council-members/${id}`);
      AdminUI.toast('عضو شورا حذف شد.');
      loadCityCouncil(state.selectedCityId);
      loadActiveCouncils();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در حذف عضو');
    }
  }

  async function deleteResolution(id) {
    if (!AdminUI.confirmAction(`آیا از حذف مصوبه #${id} اطمینان دارید؟`)) return;
    try {
      await AdminApi.del(`/api/admin/city-resolutions/${id}`);
      AdminUI.toast('مصوبه حذف شد.');
      loadCityCouncil(state.selectedCityId);
      loadActiveCouncils();
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در حذف مصوبه');
    }
  }

  function onShown() {
    loadProvinces();
    if (!state.loaded && !state.loading) {
      loadCityCouncil(state.selectedCityId);
      loadActiveCouncils();
    }
  }

  function reload() {
    loadProvinces();
    loadCityCouncil(state.selectedCityId);
    loadActiveCouncils();
  }

  global.AdminCityCouncil = {
    render,
    onShown,
    reload,
    setTab,
    onSearchInput,
    selectCity,
    openAddMemberModal,
    onAvatarFileChange,
    onAvatarUrlInput,
    onProvinceSelect,
    submitAddMember,
    genUsername,
    genPassword,
    showCredentialsModal,
    copyText,
    openAddResolutionModal,
    submitAddResolution,
    openResolutionTrackingModal,
    submitUpdateResolutionStatus,
    submitAddTimelineStep,
    deleteTimelineStep,
    submitAddReport,
    deleteReport,
    deleteMember,
    deleteResolution,
    viewAndEditMember,
    onEditAvatarFileChange,
    submitEditMember,
  };
})(window);
