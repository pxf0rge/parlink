/* ماژول‌های مدیریت هسته — فاز ۳ */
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

  // -------------------- Citizens --------------------
  function resolveAvatarUrl(path) {
    if (!path) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    const base = ((AdminApi.getApiBase ? AdminApi.getApiBase() : AdminApi.apiBase) || '').replace(/\/+$/, '');
    const cleanPath = path.startsWith('/') ? path : '/' + path;
    if (cleanPath.startsWith('/parlink_backend/')) {
      const origin = base.replace(/\/parlink_backend$/, '');
      return origin + cleanPath;
    }
    return base + cleanPath;
  }

  const citizens = {
    page: 1, q: '', role: '', data: null, loading: false, error: null,
    provinces: null,
    citiesCache: {},
    async load(page) {
      if (page) this.page = page;
      this.loading = true; this.error = null; global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.page), perPage: '20' });
        if (this.q) qs.set('q', this.q);
        if (this.role) qs.set('role', this.role);
        this.data = await AdminApi.get('/api/admin/users?' + qs.toString());
        this.page = this.data.page; this.total = this.data.total; this.totalPages = this.data.totalPages;
      } catch (e) { this.error = e.message; this.data = null; }
      finally { this.loading = false; global.rerender(); }
    },
    async ensureProvinces() {
      if (this.provinces) return this.provinces;
      try {
        const data = await AdminApi.get('/api/provinces');
        this.provinces = data.provinces || [];
      } catch (_) {
        this.provinces = [];
      }
      return this.provinces;
    },
    async getCities(provId) {
      if (!provId) return [];
      if (this.citiesCache[provId]) return this.citiesCache[provId];
      try {
        const data = await AdminApi.get('/api/cities?provinceId=' + provId);
        this.citiesCache[provId] = data.cities || [];
      } catch (_) {
        this.citiesCache[provId] = [];
      }
      return this.citiesCache[provId];
    },
    async onProvinceChange(provId, selectedCityId) {
      const select = document.getElementById('u_city_id');
      if (!select) return;
      if (!provId) {
        select.innerHTML = '<option value="">انتخاب شهر…</option>';
        return;
      }
      select.innerHTML = '<option value="">در حال دریافت شهرها…</option>';
      const cities = await this.getCities(provId);
      select.innerHTML = '<option value="">انتخاب شهر…</option>' +
        cities.map(c => `<option value="${c.id}" ${Number(selectedCityId) === Number(c.id) ? 'selected' : ''}>${AdminUI.esc(c.name)}</option>`).join('');
    },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminCitizens.reload');
      const items = this.data?.items || [];
      return `
      <div class="panel">
        <div class="panel-head"><b>شهروندان و کاربران</b><span class="spacer"></span>
          <button class="btn btn-sm" onclick="AdminCitizens.reload()">بازنشانی</button>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            ${AdminUI.filterField('جستجو', `<div class="search"><span style="color:var(--text-3)">⌕</span>
              <input placeholder="نام، موبایل، ایمیل…" value="${AdminUI.esc(this.q)}"
                onkeydown="if(event.key==='Enter'){AdminCitizens.q=this.value;AdminCitizens.reload(1)}"></div>`)}
            ${AdminUI.filterField('نقش', `<select class="select" onchange="AdminCitizens.role=this.value;AdminCitizens.reload(1)">
              <option value="">همه نقش‌ها</option>
              ${AdminUI.ROLE_OPTIONS.map((r) =>
                `<option value="${r.value}" ${this.role===r.value?'selected':''}>${AdminUI.esc(r.label)}</option>`).join('')}
            </select>`)}
          </div>
          ${items.length === 0 ? AdminUI.emptyBlock('کاربری یافت نشد') : `
          <table class="tbl">
            <thead><tr><th>کاربر</th><th>موبایل</th><th>نقش</th><th>وضعیت</th><th>اقدامات</th></tr></thead>
            <tbody>
              ${items.map((u) => {
                const avatar = resolveAvatarUrl(u.avatarUrl);
                return `
                <tr>
                  <td>
                    <div style="display:flex;align-items:center;gap:10px">
                      ${avatar ? `<img src="${AdminUI.esc(avatar)}" alt="آواتار" style="width:34px;height:34px;border-radius:50%;object-fit:cover;border:1px solid var(--border)">` : `<span style="width:34px;height:34px;border-radius:50%;background:var(--bg-accent);color:var(--primary-dark);display:inline-flex;align-items:center;justify-content:center;font-weight:700;font-size:13px">${AdminUI.esc((u.fullName || 'ک')[0])}</span>`}
                      <div>
                        <b>${AdminUI.esc(u.fullName || '—')}</b>
                        <div style="font-size:11px;color:var(--text-3)">#${AdminUI.toFa(u.id)}</div>
                      </div>
                    </div>
                  </td>
                  <td dir="ltr">${AdminUI.esc(u.phoneNumber || '—')}</td>
                  <td>${AdminUI.getRoleBadge ? AdminUI.getRoleBadge(u.role) : `<span class="chip chip-purple">${AdminUI.esc(u.role)}</span>`}</td>
                  <td>${u.isActive ? AdminUI.chip('فعال') : AdminUI.chip('غیرفعال')}</td>
                  <td style="white-space:nowrap;display:flex;gap:6px;align-items:center">
                    <button class="btn btn-sm btn-primary" onclick="AdminCitizens.viewAndEdit(${u.id})" style="font-weight:600">مشاهده و مدیریت</button>
                    <button class="btn btn-sm" onclick="AdminCitizens.toggleActive(${u.id},${u.isActive?0:1})">${u.isActive?'تعلیق':'فعال‌سازی'}</button>
                  </td>
                </tr>`;
              }).join('')}
            </tbody>
          </table>
          ${pager(this, 'AdminCitizens.reload')}`}
        </div>
      </div>`;
    },
    async viewAndEdit(id) {
      document.getElementById('modal')?.classList.add('wide');
      openModal(AdminUI.loadingBlock('در حال دریافت اطلاعات کامل کاربر…'));
      window._pendingAvatarFile = null;

      try {
        const [userData, provinces, repOptionsData] = await Promise.all([
          AdminApi.get('/api/admin/users/' + id),
          this.ensureProvinces(),
          AdminApi.get('/api/admin/representative-accounts?role=representative&perPage=100').catch(() => ({ items: [] })),
        ]);
        const repsList = repOptionsData.items || [];
        const u = userData.user || userData;
        const avatarUrl = resolveAvatarUrl(u.avatarUrl);

        let userCities = [];
        let provId = u.cityProvinceId || '';
        if (provId) {
          userCities = await this.getCities(provId);
        } else if (u.cityId) {
          userCities = await this.getCities(1);
        }

        openModal(`
          <div class="modal-head">
            <b>مشاهده و مدیریت کاربر #${AdminUI.toFa(u.id)}</b>
            <button class="x" onclick="closeModal()">×</button>
          </div>
          <div class="modal-body" style="padding-top:14px">
            <!-- پروفایل و تصویر کاربر -->
            <div style="display:flex;align-items:center;gap:16px;padding:14px 16px;border-radius:14px;background:var(--bg);margin-bottom:16px;border:1px solid var(--border)">
              <div style="position:relative;flex-shrink:0;text-align:center">
                <div id="u_avatar_preview_wrap" style="width:80px;height:80px;border-radius:50%;overflow:hidden;border:2.5px solid var(--primary);box-shadow:0 2px 8px rgba(0,0,0,0.1);background:#fff;display:flex;align-items:center;justify-content:center">
                  ${avatarUrl ? `
                    <img id="u_avatar_img" src="${AdminUI.esc(avatarUrl)}" alt="آواتار" style="width:100%;height:100%;object-fit:cover">
                  ` : `
                    <span id="u_avatar_fallback" style="font-size:32px;color:var(--text-3)">👤</span>
                  `}
                </div>
                <input type="file" id="u_avatar_file" accept="image/*" style="display:none" onchange="AdminCitizens.onAvatarFilePicked(this)">
                <button type="button" class="btn btn-sm btn-outline" style="margin-top:8px;font-size:11px;padding:3px 8px" onclick="document.getElementById('u_avatar_file').click()">
                  📷 تغییر عکس
                </button>
              </div>
              <div style="flex:1;min-width:0">
                <h3 style="margin:0 0 4px;font-size:17px;font-weight:800">${AdminUI.esc(u.fullName || 'کاربر بدون نام')}</h3>
                <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:6px">
                  ${AdminUI.getRoleBadge ? AdminUI.getRoleBadge(u.role) : `<span class="chip chip-purple">${AdminUI.esc(u.role)}</span>`}
                  <span class="chip ${u.isActive ? 'chip-green' : 'chip-error'}">${u.isActive ? 'حساب فعال' : 'حساب تعلیق شده'}</span>
                  ${u.profileCompleted ? '<span class="chip chip-teal">پروفایل تکمیل</span>' : '<span class="chip chip-neutral">پروفایل ناقص</span>'}
                </div>
                <div style="font-size:12px;color:var(--text-3);display:flex;gap:12px;flex-wrap:wrap">
                  <span>📱 ${AdminUI.esc(u.phoneNumber || 'بدون شماره')}</span>
                  <span>📅 عضویت: ${AdminUI.esc(u.createdAt || '—')}</span>
                </div>
              </div>
            </div>

            <!-- فرم ویرایش کامل مشخصات -->
            <div style="display:grid;grid-template-columns:1fr 1fr;gap:12px">
              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">نام</label>
                <input class="input" id="u_first_name" value="${AdminUI.esc(u.firstName || '')}" placeholder="نام">
              </div>
              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">نام خانوادگی</label>
                <input class="input" id="u_last_name" value="${AdminUI.esc(u.lastName || '')}" placeholder="نام خانوادگی">
              </div>

              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">شماره همراه</label>
                <input class="input" id="u_phone_number" dir="ltr" value="${AdminUI.esc(u.phoneNumber || '')}" placeholder="09xxxxxxxxx">
              </div>
              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">کد ملی یا نام کاربری</label>
                <input class="input" id="u_username" dir="ltr" value="${AdminUI.esc(u.username || '')}" placeholder="کد ملی یا username">
              </div>

              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">آدرس ایمیل</label>
                <input class="input" id="u_email" type="email" dir="ltr" value="${AdminUI.esc(u.email || '')}" placeholder="name@example.com">
              </div>
              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">نقش در سامانه</label>
                <select class="select" id="u_role" onchange="const wrap=document.getElementById('u_supervisor_wrap');if(wrap)wrap.style.display=this.value==='office_chief'?'block':'none'">
                  ${AdminUI.ROLE_OPTIONS.map(r => `<option value="${r.value}" ${u.role === r.value ? 'selected' : ''}>${AdminUI.esc(r.label)}</option>`).join('')}
                </select>
              </div>

              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">استان</label>
                <select class="select" id="u_province_id" onchange="AdminCitizens.onProvinceChange(this.value, '')">
                  <option value="">انتخاب استان…</option>
                  ${provinces.map(p => `<option value="${p.id}" ${Number(provId) === Number(p.id) ? 'selected' : ''}>${AdminUI.esc(p.name)}</option>`).join('')}
                </select>
              </div>
              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">شهر</label>
                <select class="select" id="u_city_id">
                  <option value="">انتخاب شهر…</option>
                  ${userCities.map(c => `<option value="${c.id}" ${Number(u.cityId) === Number(c.id) ? 'selected' : ''}>${AdminUI.esc(c.name)}</option>`).join('')}
                </select>
              </div>

              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">حوزه انتخابیه (نماینده/شورا)</label>
                <input class="input" id="u_electoral_district" value="${AdminUI.esc(u.electoralDistrict || '')}" placeholder="مثلاً: تهران، ری، شمیرانات">
              </div>
              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">دوره فعالیت</label>
                <input class="input" id="u_representation_period" value="${AdminUI.esc(u.representationPeriod || '')}" placeholder="مثلاً: دوره دوازدهم">
              </div>

              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">وضعیت حساب کاربری</label>
                <select class="select" id="u_is_active">
                  <option value="1" ${u.isActive ? 'selected' : ''}>فعال (دسترسی دارد)</option>
                  <option value="0" ${!u.isActive ? 'selected' : ''}>تعلیق‌شده (مسدود)</option>
                </select>
              </div>
              <div>
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">جنسیت</label>
                <select class="select" id="u_gender">
                  <option value="" ${!u.gender ? 'selected' : ''}>نامشخص</option>
                  <option value="male" ${u.gender === 'male' ? 'selected' : ''}>آقا</option>
                  <option value="female" ${u.gender === 'female' ? 'selected' : ''}>خانم</option>
                </select>
              </div>

              <div id="u_supervisor_wrap" style="${u.role === 'office_chief' ? '' : 'display:none'}">
                <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">نماینده مافوق (دفتر کدام نماینده)</label>
                <select class="select" id="u_supervisor_id">
                  <option value="">انتخاب نماینده…</option>
                  ${repsList.map(r => `<option value="${r.id}" ${Number(u.supervisorUserId) === Number(r.id) ? 'selected' : ''}>${AdminUI.esc(r.fullName)} (${AdminUI.esc(r.electoralDistrict || 'نماینده')})</option>`).join('')}
                </select>
              </div>
            </div>

            <div style="margin-top:12px">
              <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">بیوگرافی یا توضیحات</label>
              <textarea class="input" id="u_bio" rows="2" placeholder="معرفی یا توضیحات">${AdminUI.esc(u.bio || '')}</textarea>
            </div>

            <div style="margin-top:12px;background:var(--bg);padding:10px 14px;border-radius:10px;border:1px dashed var(--border)">
              <label style="display:block;font-size:12px;font-weight:700;margin-bottom:4px">تعیین یا تغییر کلمه عبور (اختیاری)</label>
              <input class="input" id="u_password" type="password" dir="ltr" placeholder="تنها در صورتی که می‌خواهید رمز جدید تعیین کنید این فیلد را پر کنید">
            </div>
          </div>
          <div class="modal-foot">
            <button class="btn btn-primary" id="btnSaveUser" onclick="AdminCitizens.saveUser(${u.id})">💾 ذخیره تغییرات کاربر</button>
            <button class="btn" onclick="closeModal()">انصراف و بستن</button>
          </div>
        `);
      } catch (err) {
        openModal(`
          <div class="modal-head"><b>خطا در دریافت اطلاعات</b><button class="x" onclick="closeModal()">×</button></div>
          <div class="modal-body"><p style="color:var(--error)">${AdminUI.esc(err.message || 'خطا')}</p></div>
          <div class="modal-foot"><button class="btn" onclick="closeModal()">بستن</button></div>
        `);
      }
    },
    onAvatarFilePicked(input) {
      if (!input.files || !input.files[0]) return;
      const file = input.files[0];
      window._pendingAvatarFile = file;

      const reader = new FileReader();
      reader.onload = (e) => {
        const wrap = document.getElementById('u_avatar_preview_wrap');
        if (wrap) {
          wrap.innerHTML = `<img src="${e.target.result}" alt="پیش‌نمایش" style="width:100%;height:100%;object-fit:cover">`;
        }
      };
      reader.readAsDataURL(file);
    },
    async saveUser(id) {
      const btn = document.getElementById('btnSaveUser');
      if (btn) { btn.disabled = true; btn.textContent = 'در حال ذخیره‌سازی…'; }

      try {
        if (window._pendingAvatarFile) {
          const fd = new FormData();
          fd.append('avatar', window._pendingAvatarFile);
          await AdminApi.postForm('/api/admin/users/' + id + '/avatar', fd);
        }

        const payload = {
          firstName: (document.getElementById('u_first_name')?.value ?? '').trim(),
          lastName: (document.getElementById('u_last_name')?.value ?? '').trim(),
          phoneNumber: (document.getElementById('u_phone_number')?.value ?? '').trim(),
          username: (document.getElementById('u_username')?.value ?? '').trim(),
          email: (document.getElementById('u_email')?.value ?? '').trim(),
          role: document.getElementById('u_role')?.value,
          isActive: document.getElementById('u_is_active')?.value === '1',
          cityId: document.getElementById('u_city_id')?.value ? Number(document.getElementById('u_city_id').value) : null,
          electoralDistrict: (document.getElementById('u_electoral_district')?.value ?? '').trim(),
          representationPeriod: (document.getElementById('u_representation_period')?.value ?? '').trim(),
          gender: document.getElementById('u_gender')?.value || null,
          bio: (document.getElementById('u_bio')?.value ?? '').trim(),
        };

        const pass = (document.getElementById('u_password')?.value ?? '').trim();
        if (pass) {
          payload.password = pass;
        }

        const supervisorId = document.getElementById('u_supervisor_id')?.value;
        if (supervisorId !== undefined) {
          payload.supervisorUserId = supervisorId ? Number(supervisorId) : null;
        }

        await AdminApi.patch('/api/admin/users/' + id, payload);

        AdminUI.toast('اطلاعات کاربر با موفقیت ذخیره شد', 'success');
        closeModal();
        this.load();
        if (typeof global.AdminReps?.reloadAccounts === 'function') {
          global.AdminReps.reloadAccounts();
        }
      } catch (err) {
        if (btn) { btn.disabled = false; btn.textContent = '💾 ذخیره تغییرات کاربر'; }
        AdminUI.toast(err.message || 'خطا در ذخیره تغییرات', 'error');
      }
    },
    async toggleActive(id, next) {
      if (!AdminUI.confirmAction(next ? 'فعال شود؟' : 'تعلیق شود؟')) return;
      try {
        await AdminApi.patch('/api/admin/users/' + id, { isActive: !!next });
        toast('ذخیره شد'); this.load();
      } catch (e) { toast(e.message); }
    },
    async changeRole(id, current) {
      const data = await AdminUI.formModal({
        title: 'تغییر نقش کاربر',
        submitLabel: 'ذخیره نقش',
        fields: [{
          name: 'role',
          label: 'نقش',
          type: 'select',
          value: current || 'citizen',
          required: true,
          options: AdminUI.ROLE_OPTIONS,
          hint: 'نقش دسترسی کاربر در سامانه را مشخص می‌کند.',
        }],
      });
      if (!data) return;
      try {
        await AdminApi.patch('/api/admin/users/' + id, { role: data.role });
        toast('نقش به‌روز شد'); this.load();
      } catch (e) { toast(e.message); }
    },
    viewAndEditAccount(id) {
      if (typeof global.AdminCitizens?.viewAndEdit === 'function') {
        return global.AdminCitizens.viewAndEdit(id);
      }
      return citizens.viewAndEdit(id);
    },
    reload(page) { this.q = document.querySelector('.search input')?.value ?? this.q; return this.load(page); },
    onShown() { if (!this.data) this.load(1); },
  };

  // -------------------- Representatives --------------------
  const reps = {
    page: 1, q: '', data: null, loading: false, error: null, total: 0, totalPages: 1,
    tab: 'accounts', // accounts | catalog
    accounts: { page: 1, q: '', data: null, loading: false, error: null, total: 0, totalPages: 1 },
    provinces: null,
    cities: [],
    form: {
      firstName: '', lastName: '', phoneNumber: '', username: '', password: '',
      provinceId: '', cityId: '', electoralDistrict: '', representationPeriod: '',
      role: 'representative', supervisorUserId: '',
    },
    autoPassword: true,
    representativeOptions: [],
    representativesLoading: false,
    async load(page) {
      if (page) this.page = page;
      this.loading = true; this.error = null; global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.page), perPage: '20' });
        if (this.q) qs.set('q', this.q);
        this.data = await AdminApi.get('/api/admin/representatives?' + qs.toString());
        this.page = this.data.page; this.total = this.data.total; this.totalPages = this.data.totalPages;
      } catch (e) { this.error = e.message; this.data = null; }
      finally { this.loading = false; global.rerender(); }
    },
    async loadAccounts(page) {
      if (page) this.accounts.page = page;
      this.accounts.loading = true; this.accounts.error = null; global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.accounts.page), perPage: '20', role: 'all' });
        if (this.accounts.q) qs.set('q', this.accounts.q);
        this.accounts.data = await AdminApi.get('/api/admin/representative-accounts?' + qs.toString());
        this.accounts.page = this.accounts.data.page;
        this.accounts.total = this.accounts.data.total;
        this.accounts.totalPages = this.accounts.data.totalPages;
      } catch (e) { this.accounts.error = e.message; this.accounts.data = null; }
      finally { this.accounts.loading = false; global.rerender(); }
    },
    async ensureProvinces() {
      if (this.provinces) return;
      try {
        const data = await AdminApi.get('/api/provinces');
        this.provinces = data.provinces || [];
      } catch (e) {
        this.provinces = [];
        toast(e.message || 'بارگذاری استان‌ها ناموفق بود');
      }
    },
    syncFormFromDOM() {
      const f = this.form;
      const el = (id) => document.getElementById(id);
      if (el('repAccFirst')) f.firstName = el('repAccFirst').value;
      if (el('repAccLast')) f.lastName = el('repAccLast').value;
      if (el('repAccPhone')) f.phoneNumber = el('repAccPhone').value;
      if (el('repAccUser')) f.username = el('repAccUser').value;
      if (el('repAccPassword')) f.password = el('repAccPassword').value;
      if (el('repAccRole')) f.role = el('repAccRole').value;
      if (el('repAccSupervisor')) f.supervisorUserId = el('repAccSupervisor').value;
      if (el('repAccProvince')) f.provinceId = el('repAccProvince').value;
      if (el('repAccCity')) f.cityId = el('repAccCity').value;
      if (el('repAccDistrict')) f.electoralDistrict = el('repAccDistrict').value;
      if (el('repAccPeriod')) f.representationPeriod = el('repAccPeriod').value;
    },
    async onProvinceChange(provinceId) {
      this.syncFormFromDOM();
      this.form.provinceId = provinceId;
      this.form.cityId = '';
      this.cities = [];
      const citySelect = document.getElementById('repAccCity');
      if (citySelect) {
        citySelect.innerHTML = '<option value="">در حال دریافت شهرها...</option>';
      }
      if (!provinceId) {
        if (citySelect) citySelect.innerHTML = '<option value="">انتخاب شهر</option>';
        return;
      }
      try {
        const data = await AdminApi.get('/api/cities?provinceId=' + encodeURIComponent(provinceId));
        this.cities = data.cities || [];
        if (citySelect) {
          citySelect.innerHTML = '<option value="">انتخاب شهر</option>' +
            this.cities.map((c) => `<option value="${c.id}">${AdminUI.esc(c.name)}</option>`).join('');
        }
      } catch (e) {
        toast(e.message || 'خطا در دریافت شهرها');
        this.cities = [];
        if (citySelect) citySelect.innerHTML = '<option value="">خطا در دریافت شهرها</option>';
      }
    },
    async ensureRepresentativeOptions() {
      if (this.representativeOptions.length > 0 || this.representativesLoading) return;
      this.representativesLoading = true;
      try {
        const qs = new URLSearchParams({ page: '1', perPage: '100', role: 'representative' });
        const data = await AdminApi.get('/api/admin/representative-accounts?' + qs.toString());
        this.representativeOptions = data.items || [];
      } catch (e) {
        this.representativeOptions = [];
        toast(e.message || 'بارگذاری نمایندگان ناموفق بود');
      } finally {
        this.representativesLoading = false;
      }
    },
    async onRoleChange(role) {
      this.syncFormFromDOM();
      this.form.role = role;
      if (role === 'office_chief') {
        await this.ensureRepresentativeOptions();
      } else {
        this.form.supervisorUserId = '';
      }
      global.rerender();
    },
    genPassword() {
      const alphabet = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      let out = '';
      for (let i = 0; i < 8; i++) out += alphabet[Math.floor(Math.random() * alphabet.length)];
      this.form.password = out;
      this.autoPassword = true;
      const input = document.getElementById('repAccPassword');
      if (input) input.value = out;
      toast('رمز تولید شد');
    },
    setTab(tab) {
      this.tab = tab;
      global.rerender();
      if (tab === 'catalog' && !this.data) this.load(1);
      if (tab === 'accounts' && !this.accounts.data) this.loadAccounts(1);
    },
    render() {
      const tabs = `
        <div class="toolbar" style="margin-bottom:12px">
          <button class="btn btn-sm ${this.tab==='accounts'?'btn-primary':''}" onclick="AdminReps.setTab('accounts')">اکانت‌های ورود</button>
          <button class="btn btn-sm ${this.tab==='catalog'?'btn-primary':''}" onclick="AdminReps.setTab('catalog')">کاتالوگ مجلس</button>
        </div>`;
      if (this.tab === 'accounts') return tabs + this.renderAccounts();
      return tabs + this.renderCatalog();
    },
    renderAccounts() {
      if (this.accounts.loading && !this.accounts.data) return AdminUI.loadingBlock();
      if (this.accounts.error && !this.accounts.data) return AdminUI.errorBlock(this.accounts.error, 'AdminReps.reloadAccounts');
      const items = this.accounts.data?.items || [];
      const f = this.form;
      const provinces = this.provinces || [];
      return `
      <div class="panel" style="margin-bottom:16px">
        <div class="panel-head"><b>ساخت اکانت نماینده</b>
          <span class="spacer"></span>
          <span class="chip chip-neutral">پروفایل آماده + تحویل یوزرنیم/رمز</span>
        </div>
        <div class="panel-body">
          <div class="form-grid" style="margin-bottom:8px">
            <div class="field">
              <label for="repAccFirst">نام <em>*</em></label>
              <input id="repAccFirst" value="${AdminUI.esc(f.firstName)}" oninput="AdminReps.form.firstName=this.value">
            </div>
            <div class="field">
              <label for="repAccLast">نام خانوادگی <em>*</em></label>
              <input id="repAccLast" value="${AdminUI.esc(f.lastName)}" oninput="AdminReps.form.lastName=this.value">
            </div>
            <div class="field">
              <label for="repAccPhone">شماره تلفن <em>*</em></label>
              <input id="repAccPhone" dir="ltr" placeholder="09xxxxxxxxx" value="${AdminUI.esc(f.phoneNumber)}" oninput="AdminReps.form.phoneNumber=this.value">
            </div>
            <div class="field">
              <label for="repAccUser">یوزرنیم (پارلینک آیدی) <em>*</em></label>
              <input id="repAccUser" dir="ltr" placeholder="mp_tehran01" value="${AdminUI.esc(f.username)}" oninput="AdminReps.form.username=this.value">
            </div>
            <div class="field">
              <label for="repAccPassword">رمز عبور <em>*</em></label>
              <div style="display:flex;gap:8px">
                <input id="repAccPassword" dir="ltr" value="${AdminUI.esc(f.password)}" style="flex:1"
                  oninput="AdminReps.form.password=this.value; AdminReps.autoPassword=false">
                <button type="button" class="btn btn-sm" onclick="AdminReps.genPassword()">ساخت خودکار</button>
              </div>
              <div class="field-hint">برای تحویل به نماینده نگه دارید.</div>
            </div>
            <div class="field">
              <label for="repAccRole">نقش <em>*</em></label>
              <select id="repAccRole" onchange="AdminReps.onRoleChange(this.value)">
                <option value="representative" ${f.role==='representative'?'selected':''}>نماینده</option>
                <option value="office_chief" ${f.role==='office_chief'?'selected':''}>مسئول دفتر</option>
              </select>
            </div>
            ${f.role === 'office_chief' ? `
            <div class="field span-2">
              <label for="repAccSupervisor">نمایندهٔ بالادست <em>*</em></label>
              <select id="repAccSupervisor">
                <option value="">انتخاب نماینده</option>
                ${(this.representativeOptions || []).map((u) => `
                  <option value="${u.id}" ${String(f.supervisorUserId)===String(u.id)?'selected':''}>
                    ${AdminUI.esc(u.fullName || '—')}${u.electoralDistrict ? ' — ' + AdminUI.esc(u.electoralDistrict) : ''}${u.username ? ' (@' + AdminUI.esc(u.username) + ')' : ''}
                  </option>`).join('')}
              </select>
              <div class="field-hint">مسئول دفتر باید به یک نماینده اختصاص داده شود.</div>
            </div>` : ''}
            <div class="field">
              <label for="repAccProvince">استان</label>
              <select id="repAccProvince" onchange="AdminReps.onProvinceChange(this.value)">
                <option value="">انتخاب استان</option>
                ${provinces.map((p) => `<option value="${p.id}" ${String(f.provinceId)===String(p.id)?'selected':''}>${AdminUI.esc(p.name)}</option>`).join('')}
              </select>
            </div>
            <div class="field">
              <label for="repAccCity">شهر</label>
              <select id="repAccCity" onchange="AdminReps.form.cityId=this.value">
                <option value="">انتخاب شهر</option>
                ${this.cities.map((c) => `<option value="${c.id}" ${String(f.cityId)===String(c.id)?'selected':''}>${AdminUI.esc(c.name)}</option>`).join('')}
              </select>
            </div>
            <div class="field span-2">
              <label for="repAccDistrict">حوزه فعالیت</label>
              <input id="repAccDistrict" value="${AdminUI.esc(f.electoralDistrict)}" placeholder="مثلاً تهران، ری و شمیرانات" oninput="AdminReps.form.electoralDistrict=this.value">
            </div>
            <div class="field span-2">
              <label for="repAccPeriod">دوره نمایندگی</label>
              <input id="repAccPeriod" value="${AdminUI.esc(f.representationPeriod || '')}" placeholder="مثلاً دوازدهمین دوره مجلس شورای اسلامی" oninput="AdminReps.form.representationPeriod=this.value">
              <div class="field-hint">در پروفایل نماینده نمایش داده می‌شود.</div>
            </div>
            <div class="field span-2">
              <label for="repAccAvatar">تصویر پروفایل</label>
              <input type="file" id="repAccAvatar" accept="image/jpeg,image/png,image/webp" onchange="AdminReps.onAvatarFileChange(event)">
              <div class="field-hint">اختیاری — JPG / PNG / WEBP</div>
              ${AdminUI.progressBarHtml('repAccAvatarProgress', { hint: 'آماده آپلود تصویر' })}
            </div>
          </div>
          <button class="btn btn-primary" onclick="AdminReps.submitCreate()">ساخت اکانت</button>
          <p style="margin:12px 0 0;font-size:12px;color:var(--text-3)">پس از ساخت، یوزرنیم و رمز برای تحویل به نماینده نمایش داده می‌شود. ورود اپ: یوزرنیم + رمز → OTP روی موبایل (فعلاً ۱۲۳۴۵).</p>
        </div>
      </div>
      <div class="panel">
        <div class="panel-head"><b>اکانت‌های نماینده / مسئول دفتر</b><span class="spacer"></span>
          <span class="chip chip-blue">${AdminUI.toFa(this.accounts.total || 0)} نفر</span>
          <button class="btn btn-sm" onclick="AdminReps.reloadAccounts()">بازنشانی</button>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            ${AdminUI.filterField('جستجو', `<div class="search"><span style="color:var(--text-3)">⌕</span>
              <input id="repAccSearch" placeholder="نام، یوزرنیم، موبایل…" value="${AdminUI.esc(this.accounts.q)}"
                onkeydown="if(event.key==='Enter'){AdminReps.accounts.q=this.value;AdminReps.reloadAccounts(1)}"></div>`)}
            <button class="btn btn-sm" onclick="AdminReps.accounts.q=document.getElementById('repAccSearch')?.value||'';AdminReps.reloadAccounts(1)">جستجو</button>
          </div>
          ${items.length === 0 ? AdminUI.emptyBlock('اکانتی ثبت نشده') : `
          <table class="tbl">
            <thead><tr><th></th><th>نام</th><th>یوزرنیم</th><th>موبایل</th><th>استان/شهر</th><th>حوزه</th><th>دوره</th><th>نقش</th><th>نماینده</th><th>وضعیت</th><th>اقدامات</th></tr></thead>
            <tbody>
              ${items.map((u) => {
                const avatar = resolveAvatarUrl(u.avatarUrl);
                return `
                <tr>
                  <td>
                    ${avatar ? `<img src="${AdminUI.esc(avatar)}" alt="" style="width:36px;height:36px;border-radius:50%;object-fit:cover;border:1px solid var(--border)">` : `<span style="width:36px;height:36px;border-radius:50%;background:var(--bg-accent);color:var(--primary-dark);display:inline-flex;align-items:center;justify-content:center;font-weight:700;font-size:13px">${AdminUI.esc((u.fullName || 'ن')[0])}</span>`}
                  </td>
                  <td><b>${AdminUI.esc(u.fullName || '—')}</b><div style="font-size:11px;color:var(--text-3)">#${AdminUI.toFa(u.id)}</div></td>
                  <td dir="ltr">${AdminUI.esc(u.username || '—')}</td>
                  <td dir="ltr">${AdminUI.esc(u.phoneNumber || '—')}</td>
                  <td style="color:var(--text-2)">${AdminUI.esc([u.province, u.cityName].filter(Boolean).join(' / ') || '—')}</td>
                  <td style="color:var(--text-2)">${AdminUI.esc(u.electoralDistrict || '—')}</td>
                  <td style="color:var(--text-2)">${AdminUI.esc(u.representationPeriod || '—')}</td>
                  <td>${AdminUI.getRoleBadge ? AdminUI.getRoleBadge(u.role) : `<span class="chip chip-purple">${AdminUI.esc(u.role)}</span>`}</td>
                  <td style="color:var(--text-2)">${AdminUI.esc(u.supervisorFullName || (u.role === 'office_chief' ? '—' : '—'))}</td>
                  <td>${u.isActive ? AdminUI.chip('فعال') : AdminUI.chip('غیرفعال')}</td>
                  <td style="white-space:nowrap">
                    <button class="btn btn-sm btn-primary" onclick="AdminReps.viewAndEditAccount(${u.id})" style="font-weight:600">مشاهده و مدیریت</button>
                  </td>
                </tr>`;
              }).join('')}
            </tbody>
          </table>
          ${pager(this.accounts, 'AdminReps.reloadAccounts')}`}
        </div>
      </div>`;
    },
    renderCatalog() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminReps.reload');
      const items = this.data?.items || [];
      return `
      <div class="panel">
        <div class="panel-head"><b>کاتالوگ نمایندگان</b><span class="spacer"></span>
          <span class="chip chip-blue">${AdminUI.toFa(this.total)} نفر</span>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            ${AdminUI.filterField('جستجو', `<div class="search"><span style="color:var(--text-3)">⌕</span>
              <input placeholder="نام یا حوزه…" value="${AdminUI.esc(this.q)}"
                onkeydown="if(event.key==='Enter'){AdminReps.q=this.value;AdminReps.reload(1)}"></div>`)}
            <button class="btn btn-sm" onclick="AdminReps.reload()">جستجو</button>
          </div>
          ${items.length === 0 ? AdminUI.emptyBlock('نماینده‌ای نیست') : `
          <table class="tbl">
            <thead><tr><th>نام</th><th>استان</th><th>حوزه</th><th>دوره</th><th></th></tr></thead>
            <tbody>
              ${items.map((r) => `
                <tr>
                  <td><b>${AdminUI.esc(r.fullName)}</b></td>
                  <td style="color:var(--text-2)">${AdminUI.esc(r.province)}</td>
                  <td style="color:var(--text-2)">${AdminUI.esc(r.district || r.constituency)}</td>
                  <td>${AdminUI.toFa(r.periodNo)}</td>
                  <td><button class="btn btn-sm" onclick="AdminReps.view(${r.id})">جزئیات</button></td>
                </tr>`).join('')}
            </tbody>
          </table>
          ${pager(this, 'AdminReps.reload')}`}
        </div>
      </div>`;
    },
    onAvatarFileChange(e) {
      const file = e.target.files?.[0];
      if (file) {
        const kb = Math.round(file.size / 1024);
        AdminUI.setUploadProgress('repAccAvatarProgress', 0, `فایل «${file.name}» (${AdminUI.toFa(kb)} کیلوبایت) — آماده ارسال`);
      } else {
        AdminUI.setUploadProgress('repAccAvatarProgress', null);
      }
    },
    async submitCreate() {
      const firstName = document.getElementById('repAccFirst')?.value?.trim() || '';
      const lastName = document.getElementById('repAccLast')?.value?.trim() || '';
      const phoneNumber = document.getElementById('repAccPhone')?.value?.trim() || '';
      const username = document.getElementById('repAccUser')?.value?.trim() || '';
      let password = document.getElementById('repAccPassword')?.value || '';
      const role = document.getElementById('repAccRole')?.value || 'representative';
      const cityId = document.getElementById('repAccCity')?.value || '';
      const electoralDistrict = document.getElementById('repAccDistrict')?.value?.trim() || '';
      const representationPeriod = document.getElementById('repAccPeriod')?.value?.trim() || '';
      const supervisorUserId = document.getElementById('repAccSupervisor')?.value || '';
      const avatarInput = document.getElementById('repAccAvatar');
      if (!firstName || !lastName || !phoneNumber || !username || !cityId) {
        toast('نام، نام خانوادگی، موبایل، یوزرنیم و شهر الزامی است');
        return;
      }
      if (role === 'office_chief' && !supervisorUserId) {
        toast('برای مسئول دفتر، انتخاب نماینده الزامی است');
        return;
      }
      if (!password) {
        this.genPassword();
        password = document.getElementById('repAccPassword')?.value || '';
      }
      const fd = new FormData();
      fd.append('firstName', firstName);
      fd.append('lastName', lastName);
      fd.append('phoneNumber', phoneNumber);
      fd.append('username', username);
      fd.append('password', password);
      fd.append('role', role);
      fd.append('cityId', cityId);
      fd.append('electoralDistrict', electoralDistrict);
      if (representationPeriod) fd.append('representationPeriod', representationPeriod);
      if (role === 'office_chief' && supervisorUserId) {
        fd.append('supervisorUserId', supervisorUserId);
      }
      const hasAvatar = !!avatarInput?.files?.[0];
      if (hasAvatar) fd.append('avatar', avatarInput.files[0]);

      const submitBtn = document.querySelector('button[onclick*="AdminReps.submitCreate()"]');
      if (submitBtn) {
        submitBtn.disabled = true;
        submitBtn.textContent = hasAvatar ? 'در حال آپلود تصویر و ثبت…' : 'در حال ثبت…';
      }
      if (hasAvatar) {
        AdminUI.setUploadProgress('repAccAvatarProgress', 0, 'در حال شروع آپلود تصویر…');
      }

      try {
        const data = await AdminApi.postForm('/api/admin/representative-accounts', fd, (percent) => {
          if (hasAvatar) {
            if (percent < 100) {
              AdminUI.setUploadProgress('repAccAvatarProgress', percent, `در حال آپلود تصویر (${AdminUI.toFa(percent)}٪)…`);
            } else {
              AdminUI.setUploadProgress('repAccAvatarProgress', 100, 'فایل ارسال شد، در حال ثبت اطلاعات در سرور…');
            }
          }
        });
        AdminUI.setUploadProgress('repAccAvatarProgress', null);
        const cred = data.credentials || {};
        openModal(`
          <div class="modal-head"><b>اکانت ساخته شد</b><button class="x" onclick="closeModal()">×</button></div>
          <div class="modal-body">
            <p>مشخصات ورود را تحویل دهید:</p>
            <dl class="kv">
              <dt>نام</dt><dd>${AdminUI.esc((data.user?.fullName) || '')}</dd>
              <dt>نقش</dt><dd>${AdminUI.esc(role === 'office_chief' ? 'مسئول دفتر' : 'نماینده')}</dd>
              ${role === 'office_chief' && data.user?.supervisorFullName ? `<dt>نماینده</dt><dd>${AdminUI.esc(data.user.supervisorFullName)}</dd>` : ''}
              ${data.user?.representationPeriod ? `<dt>دوره</dt><dd>${AdminUI.esc(data.user.representationPeriod)}</dd>` : ''}
              <dt>یوزرنیم</dt><dd dir="ltr"><b>${AdminUI.esc(cred.username || '')}</b></dd>
              <dt>رمز عبور</dt><dd dir="ltr"><b>${AdminUI.esc(cred.password || data.plainPassword || '')}</b></dd>
              <dt>موبایل</dt><dd dir="ltr">${AdminUI.esc(cred.phoneNumber || '')}</dd>
            </dl>
            <p style="font-size:12px;color:var(--text-3);margin-top:8px">OTP ورود فعلاً همیشه ۱۲۳۴۵ است.</p>
          </div>
          <div class="modal-foot"><button class="btn btn-primary" onclick="closeModal()">باشه</button></div>`);
        this.form = {
          firstName: '', lastName: '', phoneNumber: '', username: '', password: '',
          provinceId: this.form.provinceId, cityId: '', electoralDistrict: '',
          representationPeriod: '', role: 'representative', supervisorUserId: '',
        };
        this.representativeOptions = [];
        if (avatarInput) avatarInput.value = '';
        this.loadAccounts(1);
      } catch (e) {
        AdminUI.setUploadProgress('repAccAvatarProgress', null);
        toast(e.message);
      } finally {
        if (submitBtn) {
          submitBtn.disabled = false;
          submitBtn.textContent = 'ساخت اکانت';
        }
      }
    },
    async view(id) {
      try {
        const data = await AdminApi.get('/api/admin/representatives/' + id);
        const r = data.representative;
        openModal(`
          <div class="modal-head"><b>${AdminUI.esc(r.fullName)}</b><button class="x" onclick="closeModal()">×</button></div>
          <div class="modal-body">
            <dl class="kv">
              <dt>استان</dt><dd>${AdminUI.esc(r.province)}</dd>
              <dt>حوزه</dt><dd>${AdminUI.esc(r.district)}</dd>
              <dt>برچسب</dt><dd>${AdminUI.esc(r.constituency)}</dd>
              <dt>دوره</dt><dd>${AdminUI.toFa(r.periodNo)}</dd>
              <dt>منبع</dt><dd dir="ltr" style="font-size:12px">${AdminUI.esc(r.sourceUrl || '—')}</dd>
            </dl>
          </div>
          <div class="modal-foot"><button class="btn" onclick="closeModal()">بستن</button></div>`);
      } catch (e) { toast(e.message); }
    },
    viewAndEditAccount(id) {
      if (typeof global.AdminCitizens?.viewAndEdit === 'function') {
        return global.AdminCitizens.viewAndEdit(id);
      }
      return citizens.viewAndEdit(id);
    },
    reload(page) { this.q = document.querySelector('.search input')?.value ?? this.q; return this.load(page); },
    reloadAccounts(page) {
      const el = document.getElementById('repAccSearch');
      if (el) this.accounts.q = el.value;
      return this.loadAccounts(page);
    },
    async onShown() {
      await this.ensureProvinces();
      if (this.tab === 'accounts') {
        if (!this.accounts.data) this.loadAccounts(1);
        else global.rerender();
      } else if (!this.data) {
        this.load(1);
      }
    },
  };

  // -------------------- Suggestions --------------------
  const SUGGESTION_STATUS_LABELS = {
    pending: 'در انتظار تأیید',
    under_review: 'در حال بررسی',
    published: 'تأیید و منتشرشده',
    rejected: 'رد شده',
    closed: 'بسته',
    archived: 'بایگانی',
  };
  const SUGGESTION_TYPE_LABELS = {
    newLaw: 'قانون جدید',
    amendLaw: 'اصلاح قانون',
    repealLaw: 'لغو قانون',
    publicServiceImprovement: 'بهبود خدمات عمومی',
    problemAndSolution: 'مسئله و راه‌حل',
  };
  const SUGGESTION_SCOPE_LABELS = {
    country: 'کشوری',
    city: 'شهری',
    region: 'منطقه‌ای',
    neighborhood: 'محله',
  };

  const suggestions = {
    page: 1, q: '', status: 'pending', hot: false, selected: {}, data: null, loading: false, error: null, total: 0, totalPages: 1,
    async load(page) {
      if (page) this.page = page;
      this.loading = true; this.error = null; global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.page), perPage: '20' });
        if (this.q) qs.set('q', this.q);
        if (this.status) qs.set('status', this.status);
        if (this.hot) qs.set('hot', '1');
        this.data = await AdminApi.get('/api/admin/suggestions?' + qs.toString());
        this.page = this.data.page; this.total = this.data.total; this.totalPages = this.data.totalPages;
      } catch (e) { this.error = e.message; this.data = null; }
      finally { this.loading = false; global.rerender(); }
    },
    selectedIds() {
      return Object.keys(this.selected).filter((id) => this.selected[id]).map((id) => Number(id));
    },
    toggle(id, checked) {
      this.selected[id] = !!checked;
      global.rerender();
    },
    statusLabel(status) {
      return SUGGESTION_STATUS_LABELS[status] || status || '—';
    },
    typeLabel(type) {
      return SUGGESTION_TYPE_LABELS[type] || type || '—';
    },
    scopeLabel(scope) {
      return SUGGESTION_SCOPE_LABELS[scope] || scope || '—';
    },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminSuggestions.reload');
      const items = this.data?.items || [];
      const statuses = this.data?.statuses || Object.keys(SUGGESTION_STATUS_LABELS);
      const picked = this.selectedIds().length;
      return `
      <div class="panel">
        <div class="panel-head"><b>پیشنهادهای مردمی</b><span class="spacer"></span>
          <label style="display:flex;align-items:center;gap:6px;font-size:12.5px">
            <input type="checkbox" ${this.hot?'checked':''} onchange="AdminSuggestions.hot=this.checked;AdminSuggestions.reload(1)"> فقط داغ (≥۱۰)
          </label>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            ${AdminUI.filterField('جستجو', `<div class="search"><span style="color:var(--text-3)">⌕</span>
              <input placeholder="عنوان یا متن…" value="${AdminUI.esc(this.q)}"
                onkeydown="if(event.key==='Enter'){AdminSuggestions.q=this.value;AdminSuggestions.reload(1)}"></div>`)}
            ${AdminUI.filterField('وضعیت', `<select class="select" onchange="AdminSuggestions.status=this.value;AdminSuggestions.reload(1)">
              <option value="">همه وضعیت‌ها</option>
              ${statuses.map((s) => `<option value="${s}" ${this.status===s?'selected':''}>${AdminUI.esc(SUGGESTION_STATUS_LABELS[s] || s)}</option>`).join('')}
            </select>`)}
            ${picked ? `<button class="btn btn-sm btn-primary" onclick="AdminSuggestions.bulkApprove()">تأیید گروهی (${AdminUI.toFa(picked)})</button>` : ''}
            ${picked ? `<button class="btn btn-sm" onclick="AdminSuggestions.bulkStatus()">وضعیت گروهی</button>` : ''}
          </div>
          ${items.length === 0 ? AdminUI.emptyBlock(this.status === 'pending' ? 'پیشنهاد در انتظار تأیید نیست' : 'پیشنهادی نیست') : `
          <table class="tbl">
            <thead><tr><th></th><th>عنوان</th><th>نوع</th><th>نویسنده</th><th>حمایت</th><th>وضعیت</th><th></th></tr></thead>
            <tbody>
              ${items.map((s) => `
                <tr>
                  <td><input type="checkbox" ${this.selected[s.id]?'checked':''}
                    onchange="AdminSuggestions.toggle(${s.id}, this.checked)"></td>
                  <td>
                    <b style="cursor:pointer" onclick="AdminSuggestions.view(${s.id})">${AdminUI.esc(s.title)}</b>
                    ${s.hot?' <span class="chip chip-amber">داغ</span>':''}
                    ${s.publishToPeopleNetwork?' <span class="chip chip-blue">شبکه افراد</span>':''}
                  </td>
                  <td style="color:var(--text-2);font-size:12.5px">${AdminUI.esc(this.typeLabel(s.type))}</td>
                  <td style="color:var(--text-2)">${AdminUI.esc(s.authorName || '—')}</td>
                  <td>${AdminUI.toFa(s.supportCount)}</td>
                  <td>${AdminUI.chip(s.status, this.statusLabel(s.status))}</td>
                  <td style="white-space:nowrap">
                    <button class="btn btn-sm" onclick="AdminSuggestions.view(${s.id})">جزئیات</button>
                    ${s.status === 'pending' || s.status === 'under_review' ? `
                      <button class="btn btn-sm btn-primary" onclick="AdminSuggestions.approve(${s.id})">تأیید</button>
                      <button class="btn btn-sm btn-ghost-danger" onclick="AdminSuggestions.reject(${s.id})">رد</button>
                    ` : ''}
                  </td>
                </tr>`).join('')}
            </tbody>
          </table>
          ${pager(this, 'AdminSuggestions.reload')}`}
        </div>
      </div>`;
    },
    async view(id) {
      try {
        const data = await AdminApi.get('/api/admin/suggestions/' + id);
        const s = data.suggestion || data;
        const domains = (s.relatedDomains || []).map((d) => AdminUI.esc(d)).join('، ') || '—';
        const supporters = (s.supporters || []).slice(0, 12).map((p) =>
          `<li>${AdminUI.esc(p.fullName || '—')}${p.city ? ' · ' + AdminUI.esc(p.city) : ''}</li>`
        ).join('') || '<li style="color:var(--text-3)">هنوز حمایتی ثبت نشده</li>';
        const canModerate = s.status === 'pending' || s.status === 'under_review';
        openModal(`
          <div class="modal-head"><b>جزئیات پیشنهاد #${AdminUI.toFa(s.id)}</b><button class="x" onclick="closeModal()">×</button></div>
          <div class="modal-body">
            <h3 style="margin:0 0 10px;font-size:17px;line-height:1.5">${AdminUI.esc(s.title)}</h3>
            <dl class="kv">
              <dt>وضعیت</dt><dd>${AdminUI.chip(s.status, this.statusLabel(s.status))}</dd>
              <dt>نوع پیشنهاد</dt><dd>${AdminUI.esc(this.typeLabel(s.type))}</dd>
              <dt>محدوده مکانی</dt><dd>${AdminUI.esc(this.scopeLabel(s.scope))}${s.cityName ? ' · ' + AdminUI.esc(s.cityName) : ''}</dd>
              <dt>نویسنده</dt><dd>${AdminUI.esc(s.authorName || '—')}${s.authorPhone ? ' · ' + AdminUI.esc(s.authorPhone) : ''}</dd>
              <dt>حمایت / غیرمفید</dt><dd>${AdminUI.toFa(s.supportCount || 0)} / ${AdminUI.toFa(s.notUsefulCount || 0)}</dd>
              <dt>انتشار در شبکه افراد</dt><dd>${s.publishToPeopleNetwork ? 'بله (پس از تأیید)' : 'خیر'}</dd>
              <dt>حوزه‌های مرتبط</dt><dd>${domains}</dd>
              <dt>تاریخ ثبت</dt><dd>${AdminUI.esc(s.createdAt || '—')}</dd>
            </dl>
            <div style="margin-top:14px">
              <b style="display:block;margin-bottom:6px">متن کامل پیشنهاد</b>
              <div style="white-space:pre-wrap;line-height:1.75;background:var(--bg-2,#f6f7f9);padding:12px 14px;border-radius:12px;border:1px solid var(--border,#e5e7eb)">${AdminUI.esc(s.description || '—')}</div>
            </div>
            <div style="margin-top:14px">
              <b style="display:block;margin-bottom:6px">حامیان</b>
              <ul style="margin:0;padding-right:18px;line-height:1.7">${supporters}</ul>
            </div>
          </div>
          <div class="modal-foot">
            ${canModerate ? `
              <button class="btn btn-primary" onclick="AdminSuggestions.approve(${s.id});closeModal()">تأیید و ارسال به نماینده</button>
              <button class="btn" onclick="AdminSuggestions.setUnderReview(${s.id});closeModal()">در حال بررسی</button>
              <button class="btn btn-ghost-danger" onclick="AdminSuggestions.reject(${s.id});closeModal()">رد پیشنهاد</button>
            ` : `
              <button class="btn" onclick="AdminSuggestions.setStatusPrompt(${s.id})">تغییر وضعیت</button>
            `}
            <button class="btn" onclick="closeModal()">بستن</button>
          </div>`);
      } catch (e) { toast(e.message); }
    },
    async approve(id) {
      if (!confirm('تأیید این پیشنهاد و ارسال آن برای نمایندگان؟')) return;
      try {
        await AdminApi.patch('/api/admin/suggestions/' + id, { status: 'published' });
        toast('پیشنهاد تأیید و برای نمایندگان منتشر شد');
        this.load();
      } catch (e) { toast(e.message); }
    },
    async reject(id) {
      if (!confirm('رد این پیشنهاد؟')) return;
      try {
        await AdminApi.patch('/api/admin/suggestions/' + id, { status: 'rejected' });
        toast('پیشنهاد رد شد');
        this.load();
      } catch (e) { toast(e.message); }
    },
    async setUnderReview(id) {
      try {
        await AdminApi.patch('/api/admin/suggestions/' + id, { status: 'under_review' });
        toast('وضعیت: در حال بررسی');
        this.load();
      } catch (e) { toast(e.message); }
    },
    async setStatusPrompt(id) {
      const data = await AdminUI.formModal({
        title: 'تغییر وضعیت پیشنهاد',
        submitLabel: 'ذخیره وضعیت',
        fields: [{
          name: 'status',
          label: 'وضعیت',
          type: 'select',
          required: true,
          options: Object.keys(SUGGESTION_STATUS_LABELS).map((k) => ({
            value: k,
            label: SUGGESTION_STATUS_LABELS[k],
          })),
        }],
      });
      if (!data) return;
      try {
        await AdminApi.patch('/api/admin/suggestions/' + id, { status: data.status });
        toast('وضعیت ذخیره شد'); this.load();
      } catch (e) { toast(e.message); }
    },
    async setStatus(id) { return this.setStatusPrompt(id); },
    async bulkApprove() {
      const ids = this.selectedIds();
      if (!ids.length) return;
      if (!confirm('تأیید گروهی ' + ids.length + ' پیشنهاد و ارسال برای نمایندگان؟')) return;
      try {
        const res = await AdminApi.post('/api/admin/suggestions/bulk-status', { ids, status: 'published' });
        toast('تأیید شد: ' + (res.count || ids.length));
        this.selected = {};
        this.load();
      } catch (e) { toast(e.message); }
    },
    async bulkStatus() {
      const ids = this.selectedIds();
      if (!ids.length) return;
      if (ids.length > 50) { toast('حداکثر ۵۰ مورد'); return; }
      const data = await AdminUI.formModal({
        title: 'وضعیت گروهی پیشنهادها',
        submitLabel: 'اعمال روی ' + ids.length + ' مورد',
        fields: [{
          name: 'status',
          label: 'وضعیت',
          type: 'select',
          required: true,
          options: Object.keys(SUGGESTION_STATUS_LABELS).map((k) => ({
            value: k,
            label: SUGGESTION_STATUS_LABELS[k],
          })),
          hint: 'این وضعیت روی همه پیشنهادهای انتخاب‌شده اعمال می‌شود.',
        }],
      });
      if (!data) return;
      if (!confirm('اعمال وضعیت «' + (SUGGESTION_STATUS_LABELS[data.status] || data.status) + '» روی ' + ids.length + ' پیشنهاد؟')) return;
      try {
        const res = await AdminApi.post('/api/admin/suggestions/bulk-status', { ids, status: data.status });
        toast('به‌روز شد: ' + (res.count || ids.length));
        this.selected = {};
        this.load();
      } catch (e) { toast(e.message); }
    },
    reload(page) { this.q = document.querySelector('#page-suggestions .search input')?.value ?? this.q; return this.load(page); },
    onShown() { if (!this.data) this.load(1); },
  };

  // -------------------- Network --------------------
  const network = {
    rooms: null, messages: null, roomId: 0, page: 1, loading: false, error: null, total: 0, totalPages: 1,
    async load() {
      this.loading = true; this.error = null; global.rerender();
      try {
        this.rooms = await AdminApi.get('/api/admin/network/rooms');
        await this.loadMessages(1);
      } catch (e) { this.error = e.message; }
      finally { this.loading = false; global.rerender(); }
    },
    async loadMessages(page) {
      if (page) this.page = page;
      const qs = new URLSearchParams({ page: String(this.page), perPage: '30' });
      if (this.roomId) qs.set('roomId', String(this.roomId));
      this.messages = await AdminApi.get('/api/admin/network/messages?' + qs.toString());
      this.total = this.messages.total; this.totalPages = this.messages.totalPages;
      global.rerender();
    },
    render() {
      if (this.loading && !this.rooms) return AdminUI.loadingBlock();
      if (this.error && !this.rooms) return AdminUI.errorBlock(this.error, 'AdminNetwork.reload');
      const rooms = this.rooms?.items || [];
      const msgs = this.messages?.items || [];
      return `
      <div class="grid-2" style="align-items:start">
        <div class="panel">
          <div class="panel-head"><b>اتاق‌ها</b></div>
          <div class="panel-body">
            <table class="tbl">
              <thead><tr><th>اتاق</th><th>پیام</th><th></th></tr></thead>
              <tbody>
                <tr><td colspan="3"><button class="btn btn-sm" onclick="AdminNetwork.selectRoom(0)">همه اتاق‌ها</button></td></tr>
                ${rooms.map((r) => `
                  <tr style="${r.id===this.roomId?'background:var(--bg-accent)':''}">
                    <td><b>${AdminUI.esc(r.title)}</b><div style="font-size:11px;color:var(--text-3)">${AdminUI.esc(r.provinceName)}</div></td>
                    <td>${AdminUI.toFa(r.messageCount)}</td>
                    <td><button class="btn btn-sm" onclick="AdminNetwork.selectRoom(${r.id})">پیام‌ها</button></td>
                  </tr>`).join('')}
              </tbody>
            </table>
          </div>
        </div>
        <div class="panel">
          <div class="panel-head"><b>پیام‌ها</b></div>
          <div class="panel-body">
            ${msgs.length === 0 ? AdminUI.emptyBlock('پیامی نیست') : `
            <table class="tbl">
              <thead><tr><th>نویسنده</th><th>متن</th><th>اتاق</th><th></th></tr></thead>
              <tbody>
                ${msgs.map((m) => `
                  <tr>
                    <td>${AdminUI.esc(m.authorName || '—')}</td>
                    <td style="max-width:220px">${AdminUI.esc(m.body || m.type)}${m.deletedAt?' <span class="chip chip-red">حذف‌شده</span>':''}</td>
                    <td style="color:var(--text-3);font-size:12px">${AdminUI.esc(m.roomTitle)}</td>
                    <td>${m.deletedAt ? '' : `<button class="btn btn-sm btn-ghost-danger" onclick="AdminNetwork.del(${m.id})">حذف</button>`}</td>
                  </tr>`).join('')}
              </tbody>
            </table>
            ${pager(this, 'AdminNetwork.reloadMessages')}`}
          </div>
        </div>
      </div>`;
    },
    selectRoom(id) { this.roomId = id; this.loadMessages(1); },
    async del(id) {
      if (!AdminUI.confirmAction('پیام حذف نرم شود؟')) return;
      try { await AdminApi.del('/api/admin/network/messages/' + id); toast('حذف شد'); this.loadMessages(); }
      catch (e) { toast(e.message); }
    },
    reload() { return this.load(); },
    reloadMessages(page) { return this.loadMessages(page); },
    onShown() { if (!this.rooms) this.load(); },
  };

  // -------------------- Support --------------------
  const SUPPORT_STATUS_LABELS = {
    submitted: 'در انتظار ادمین',
    under_review: 'تأیید ادمین · صف نماینده',
    approved: 'تأیید نماینده',
    rejected: 'رد شده',
    completed: 'انجام شده',
  };
  const SUPPORT_CATEGORY_LABELS = {
    accommodation: 'اسکان',
    financial: 'مالی / وام',
  };

  const support = {
    page: 1, status: 'submitted', category: '', data: null, loading: false, error: null, total: 0, totalPages: 1,
    async load(page) {
      if (page) this.page = page;
      this.loading = true; this.error = null; global.rerender();
      try {
        const qs = new URLSearchParams({ page: String(this.page), perPage: '20' });
        if (this.status) qs.set('status', this.status);
        if (this.category) qs.set('category', this.category);
        this.data = await AdminApi.get('/api/admin/support/requests?' + qs.toString());
        this.page = this.data.page; this.total = this.data.total; this.totalPages = this.data.totalPages;
      } catch (e) { this.error = e.message; this.data = null; }
      finally { this.loading = false; global.rerender(); }
    },
    statusLabel(s) { return SUPPORT_STATUS_LABELS[s] || s || '—'; },
    categoryLabel(c) { return SUPPORT_CATEGORY_LABELS[c] || c || '—'; },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminSupport.reload');
      const items = this.data?.items || [];
      const statuses = this.data?.statuses || Object.keys(SUPPORT_STATUS_LABELS);
      return `
      <div class="panel">
        <div class="panel-head"><b>درخواست‌های اسکان و حمایتی</b>
          <span class="spacer"></span>
          <span class="chip chip-amber">در انتظار ادمین اولویت دارد</span>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            ${AdminUI.filterField('وضعیت', `<select class="select" onchange="AdminSupport.status=this.value;AdminSupport.reload(1)">
              <option value="">همه وضعیت‌ها</option>
              ${statuses.map((s) => `<option value="${s}" ${this.status===s?'selected':''}>${AdminUI.esc(SUPPORT_STATUS_LABELS[s] || s)}</option>`).join('')}
            </select>`)}
            ${AdminUI.filterField('دسته', `<select class="select" onchange="AdminSupport.category=this.value;AdminSupport.reload(1)">
              <option value="">همه دسته‌ها</option>
              <option value="accommodation" ${this.category==='accommodation'?'selected':''}>اسکان</option>
              <option value="financial" ${this.category==='financial'?'selected':''}>مالی</option>
            </select>`)}
          </div>
          ${items.length === 0 ? AdminUI.emptyBlock(this.status === 'submitted' ? 'درخواست در انتظار بررسی ادمین نیست' : 'درخواستی نیست') : `
          <table class="tbl">
            <thead><tr><th>کد</th><th>شهروند</th><th>منبع</th><th>دسته</th><th>نفرات</th><th>وضعیت</th><th></th></tr></thead>
            <tbody>
              ${items.map((r) => `
                <tr>
                  <td dir="ltr"><b style="cursor:pointer" onclick="AdminSupport.view(${r.id})">${AdminUI.esc(r.trackingCode)}</b></td>
                  <td>${AdminUI.esc(r.userName || '—')}<div style="font-size:11px;color:var(--text-3)" dir="ltr">${AdminUI.esc(r.phone||'')}</div></td>
                  <td style="font-size:12.5px;color:var(--text-2)">${AdminUI.esc(r.resourceTitle || '—')}</td>
                  <td>${AdminUI.esc(this.categoryLabel(r.category))}</td>
                  <td>${AdminUI.toFa(r.peopleCount || 1)}</td>
                  <td>${AdminUI.chip(r.status, this.statusLabel(r.status))}</td>
                  <td style="white-space:nowrap">
                    <button class="btn btn-sm" onclick="AdminSupport.view(${r.id})">جزئیات</button>
                    ${r.status === 'submitted' ? `
                      <button class="btn btn-sm btn-primary" onclick="AdminSupport.approve(${r.id})">تأیید</button>
                      <button class="btn btn-sm btn-ghost-danger" onclick="AdminSupport.reject(${r.id})">رد</button>
                    ` : ''}
                  </td>
                </tr>`).join('')}
            </tbody>
          </table>
          ${pager(this, 'AdminSupport.reload')}`}
        </div>
      </div>`;
    },
    async view(id) {
      try {
        let r = null;
        try {
          const res = await AdminApi.get('/api/admin/support/requests/' + id);
          r = res.request || res;
        } catch (_) {
          const data = await AdminApi.get('/api/admin/support/requests?' + new URLSearchParams({ id: String(id), perPage: '1' }));
          r = (data.items || []).find((x) => Number(x.id) === Number(id)) || (data.items || [])[0];
        }
        if (!r) { toast('درخواست پیدا نشد'); return; }
        const canModerate = r.status === 'submitted' || r.status === 'under_review';
        openModal(`
          <div class="modal-head"><b>جزئیات و مدیریت درخواست ${AdminUI.esc(r.trackingCode)}</b><button class="x" onclick="closeModal()">×</button></div>
          <div class="modal-body">
            <dl class="kv">
              <dt>وضعیت</dt><dd>${AdminUI.chip(r.status, this.statusLabel(r.status))}</dd>
              <dt>دسته</dt><dd>${AdminUI.esc(this.categoryLabel(r.category))}</dd>
              <dt>شهروند</dt><dd>${AdminUI.esc(r.userName || '—')}${r.phone ? ' · ' + AdminUI.esc(r.phone) : ''}</dd>
              <dt>منبع</dt><dd>${AdminUI.esc(r.resourceTitle || '—')}${r.resourceCapacity != null ? ' · ظرفیت ' + AdminUI.toFa(r.resourceCapacity) : ''}</dd>
              <dt>محل</dt><dd>${AdminUI.esc([r.resourceProvince, r.resourceCity].filter(Boolean).join(' · ') || '—')}</dd>
              <dt>تعداد نفرات</dt><dd>${AdminUI.toFa(r.peopleCount || 1)}</dd>
              <dt>تاریخ ثبت</dt><dd>${AdminUI.esc(r.createdAt || '—')}</dd>
              <dt>یادداشت ادمین</dt><dd>${AdminUI.esc(r.adminNote || '—')}</dd>
              <dt>پاسخ نماینده</dt><dd>${AdminUI.esc(r.repNote || '—')}</dd>
            </dl>
            <p style="margin-top:12px;font-size:12.5px;color:var(--text-3);line-height:1.6">
              پس از تأیید ادمین، درخواست به صف نماینده می‌رود. ظرفیت اسکان فقط با تأیید نماینده کم می‌شود.
            </p>
          </div>
          <div class="modal-foot">
            ${r.status === 'submitted' ? `
              <button class="btn btn-primary" onclick="AdminSupport.approve(${r.id});closeModal()">تأیید و ارسال به نماینده</button>
            ` : ''}
            ${canModerate ? `
              <button class="btn btn-ghost-danger" onclick="AdminSupport.reject(${r.id});closeModal()">رد با دلیل</button>
            ` : ''}
            <button class="btn" onclick="closeModal()">بستن</button>
          </div>`);
      } catch (e) { toast(e.message); }
    },
    async approve(id) {
      if (!confirm('تأیید این درخواست و ارسال به صف نماینده؟')) return;
      const data = await AdminUI.formModal({
        title: 'تأیید درخواست حمایتی',
        submitLabel: 'تأیید و ارسال',
        fields: [{
          name: 'adminNote',
          label: 'یادداشت ادمین',
          type: 'textarea',
          rows: 3,
          placeholder: 'اختیاری — توضیح برای نماینده',
        }],
      });
      if (!data) return;
      try {
        await AdminApi.patch('/api/admin/support/requests/' + id, { action: 'approve', adminNote: data.adminNote || '' });
        toast('تأیید شد و برای نماینده ارسال شد');
        this.load();
      } catch (e) { toast(e.message); }
    },
    async reject(id) {
      const data = await AdminUI.formModal({
        title: 'رد درخواست حمایتی',
        submitLabel: 'رد درخواست',
        fields: [{
          name: 'adminNote',
          label: 'دلیل رد',
          type: 'textarea',
          rows: 4,
          required: true,
          placeholder: 'دلیل رد را بنویسید…',
          hint: 'ذکر دلیل رد برای کاربر الزامی است.',
        }],
      });
      if (!data) return;
      try {
        await AdminApi.patch('/api/admin/support/requests/' + id, { action: 'reject', adminNote: data.adminNote });
        toast('درخواست رد شد');
        this.load();
      } catch (e) { toast(e.message); }
    },
    reload(page) { return this.load(page); },
    onShown() { if (!this.data) this.load(1); },
  };

  // -------------------- Rep activity --------------------
  const repActivity = {
    posts: null, topics: null, loading: false, error: null,
    page: 1, totalPages: 1, total: 0,
    async load(page = 1) {
      this.page = page;
      this.loading = true; this.error = null; global.rerender();
      try {
        this.posts = await AdminApi.get('/api/admin/rep-posts?page=' + page + '&perPage=20');
        this.totalPages = this.posts?.totalPages || 1;
        this.total = this.posts?.total || 0;
        this.topics = await AdminApi.get('/api/admin/hot-topics');
      } catch (e) { this.error = e.message; }
      finally { this.loading = false; global.rerender(); }
    },
    render() {
      if (this.loading && !this.posts) return AdminUI.loadingBlock();
      if (this.error && !this.posts) return AdminUI.errorBlock(this.error, 'AdminRepActivity.reload');
      const posts = this.posts?.items || [];
      const topics = this.topics?.items || [];
      return `
      <div class="grid-2" style="align-items:start">
        <div class="panel">
          <div class="panel-head" style="display:flex;align-items:center;justify-content:space-between">
            <b>پست‌های نمایندگان</b>
            <span class="chip chip-neutral" style="font-size:11px">${AdminUI.toFa(this.total || posts.length)} پست</span>
          </div>
          <div class="panel-body">
            ${posts.length === 0 ? AdminUI.emptyBlock('پستی نیست') : `
            <table class="tbl">
              <thead>
                <tr>
                  <th>نماینده</th>
                  <th>عنوان و نوع</th>
                  <th>حوزه</th>
                  <th style="text-align:left">عملیات</th>
                </tr>
              </thead>
              <tbody>
                ${posts.map((p) => `
                  <tr>
                    <td>
                      <b style="font-size:13px">${AdminUI.esc(p.repName || 'نامشخص')}</b>
                      <div style="font-size:11px;color:var(--text-3);margin-top:2px">شناسه: #${AdminUI.toFa(p.repUserId)}</div>
                    </td>
                    <td>
                      <div style="font-weight:600;max-width:180px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap" title="${AdminUI.esc(p.title || p.kind || '')}">${AdminUI.esc(p.title || p.kind || 'بدون عنوان')}</div>
                      <div style="display:flex;gap:4px;margin-top:3px;align-items:center;flex-wrap:wrap">
                        <span class="chip chip-neutral" style="font-size:10px;padding:1px 6px">${{text:'متن',image:'تصویر',video:'ویدیو',voice:'صوت',live:'لایو'}[p.kind] || AdminUI.esc(p.kind || 'متن')}</span>
                        ${p.activityCategory ? `<span class="chip chip-blue" style="font-size:10px;padding:1px 6px">${{legislation:'قانون‌گذاری',oversight:'نظارت میدانی',meeting:'جلسات رسمی',followup:'پیگیری مطالبات',visit:'بازدید میدانی',speech:'نطق و تذکر',report:'گزارش عملکرد',civic:'دیدار مردمی'}[p.activityCategory] || AdminUI.esc(p.activityCategory)}</span>` : ''}
                        ${p.channel ? `<span class="chip chip-neutral" style="font-size:10px;padding:1px 6px">${{feed:'فید اصلی',activity:'فعالیت‌ها',report:'گزارش عملکرد'}[p.channel] || AdminUI.esc(p.channel)}</span>` : ''}
                      </div>
                    </td>
                    <td>
                      ${p.scope === 'public'
                        ? '<span class="chip chip-green" style="font-size:11px">عمومی</span>'
                        : '<span class="chip chip-purple" style="font-size:11px">همکاران</span>'}
                    </td>
                    <td style="white-space:nowrap;display:flex;gap:6px;justify-content:flex-end;align-items:center">
                      <button class="btn btn-sm btn-primary" onclick="AdminRepActivity.viewAndEditPost(${p.id})">مشاهده و ویرایش</button>
                      <button class="btn btn-sm btn-ghost-danger" onclick="AdminRepActivity.delPost(${p.id})">حذف</button>
                    </td>
                  </tr>`).join('')}
              </tbody>
            </table>
            ${pager(this, 'AdminRepActivity.reload')}`}
          </div>
        </div>
        <div class="panel">
          <div class="panel-head"><b>موضوعات داغ</b></div>
          <div class="panel-body">
            ${topics.length === 0 ? AdminUI.emptyBlock('موضوعی نیست') : `
            <table class="tbl">
              <thead><tr><th>عنوان</th><th>وضعیت</th><th></th></tr></thead>
              <tbody>
                ${topics.map((t) => `
                  <tr>
                    <td><b>${AdminUI.esc(t.title)}</b><div style="font-size:11px;color:var(--text-3)">${AdminUI.esc(t.raisedBy)}</div></td>
                    <td>${AdminUI.chip(t.status)}</td>
                    <td><button class="btn btn-sm" onclick="AdminRepActivity.setTopic(${t.id})">وضعیت</button></td>
                  </tr>`).join('')}
              </tbody>
            </table>`}
          </div>
        </div>
      </div>`;
    },
    async viewAndEditPost(id) {
      document.getElementById('modal')?.classList.add('wide');
      openModal(AdminUI.loadingBlock('در حال دریافت اطلاعات کامل پست…'));
      window._pendingPostMediaFile = null;

      try {
        const res = await AdminApi.get('/api/admin/rep-posts/' + id);
        const p = res.post || res;
        const mediaUrl = resolveAvatarUrl(p.mediaUrl);
        const isVideo = p.kind === 'video' || (mediaUrl && mediaUrl.match(/\.(mp4|mov|webm)$/i));
        const isAudio = p.kind === 'voice' || (mediaUrl && mediaUrl.match(/\.(mp3|wav|ogg)$/i));

        openModal(`
          <div class="modal-head">
            <b>مشاهده و ویرایش پست نماینده #${AdminUI.toFa(p.id)}</b>
            <button class="x" onclick="closeModal()">×</button>
          </div>
          <div class="modal-body" style="padding-top:14px;max-height:calc(85vh - 120px);overflow-y:auto">
            <!-- کارت اطلاعات نماینده و آمار پست -->
            <div style="display:flex;align-items:center;justify-content:space-between;gap:12px;padding:12px 16px;border-radius:12px;background:var(--bg);margin-bottom:16px;border:1px solid var(--border);flex-wrap:wrap">
              <div style="display:flex;align-items:center;gap:10px">
                <div style="width:42px;height:42px;border-radius:50%;background:rgba(99,102,241,0.15);color:var(--primary);display:flex;align-items:center;justify-content:center;font-size:20px">👤</div>
                <div>
                  <div style="font-weight:700;font-size:15px">${AdminUI.esc(p.repName || 'نماینده')}</div>
                  <div style="font-size:12px;color:var(--text-3)">شناسه کاربر: #${AdminUI.toFa(p.repUserId)} ${p.repPhone ? '· همراه: ' + AdminUI.toFa(p.repPhone) : ''}</div>
                </div>
              </div>
              <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap">
                <span class="chip chip-neutral">❤️ ${AdminUI.toFa(p.likeCount || 0)} لایک</span>
                <span class="chip chip-neutral">👁️ ${AdminUI.toFa(p.viewCount || 0)} بازدید</span>
                <span class="chip ${p.scope === 'public' ? 'chip-green' : 'chip-purple'}">${p.scope === 'public' ? 'عمومی' : 'همکاران'}</span>
                ${p.isPinned ? '<span class="chip chip-amber">📌 سنجاق شده</span>' : ''}
                <span style="font-size:11px;color:var(--text-3)">📅 ${AdminUI.esc(p.createdAt || '')}</span>
              </div>
            </div>

            <!-- بخش رسانه / تصویر / ویدیو -->
            <div style="margin-bottom:16px;padding:12px 16px;border-radius:12px;background:var(--card-bg, #fff);border:1px dashed var(--border)">
              <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:8px">
                <span style="font-weight:600;font-size:13px">🖼️ تصویر یا فایل رسانه پست:</span>
                <div style="display:flex;gap:8px">
                  <input type="file" id="post_media_file" accept="image/*,video/*,audio/*" style="display:none" onchange="AdminRepActivity.onMediaFilePicked(this)">
                  <button type="button" class="btn btn-sm btn-outline" onclick="document.getElementById('post_media_file').click()">
                    📷 آپلود / انتخاب فایل
                  </button>
                  ${mediaUrl ? `<button type="button" class="btn btn-sm btn-ghost-danger" onclick="AdminRepActivity.removeMedia()">حذف رسانه</button>` : ''}
                </div>
              </div>
              <div id="post_media_preview_box" style="text-align:center;background:var(--bg);border-radius:8px;padding:10px;min-height:70px;display:flex;align-items:center;justify-content:center">
                ${mediaUrl ? (
                  isVideo ? `
                    <video src="${AdminUI.esc(mediaUrl)}" controls style="max-height:220px;max-width:100%;border-radius:8px"></video>
                  ` : isAudio ? `
                    <audio src="${AdminUI.esc(mediaUrl)}" controls style="width:100%"></audio>
                  ` : `
                    <a href="${AdminUI.esc(mediaUrl)}" target="_blank" title="مشاهده تصویر در اندازه اصلی">
                      <img src="${AdminUI.esc(mediaUrl)}" alt="رسانه پست" style="max-height:220px;max-width:100%;object-fit:contain;border-radius:8px;box-shadow:0 2px 6px rgba(0,0,0,0.1)">
                    </a>
                  `
                ) : `
                  <div style="font-size:12px;color:var(--text-3)">این پست فایل رسانه‌ای (تصویر یا ویدیو) ندارد. با دکمه بالا می‌توانید اضافه کنید.</div>
                `}
              </div>
              <div style="margin-top:8px">
                <label style="font-size:11px;color:var(--text-3);display:block;margin-bottom:3px">آدرس مستقیم رسانه (Media URL):</label>
                <input type="text" id="post_media_url_input" class="input input-sm" style="width:100%;font-size:12px;direction:ltr;text-align:left" value="${AdminUI.esc(p.mediaUrl || '')}" placeholder="https://...">
              </div>
            </div>

            <!-- فرم ویرایش فیلدها -->
            <div class="grid-2" style="gap:12px;margin-bottom:12px">
              <div>
                <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">عنوان پست:</label>
                <input type="text" id="post_title" class="input" style="width:100%" value="${AdminUI.esc(p.title || '')}" placeholder="عنوان مطلب...">
              </div>
              <div>
                <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">موضوع (تگ):</label>
                <input type="text" id="post_topic" class="input" style="width:100%" value="${AdminUI.esc(p.topic || '')}" placeholder="مثلاً: اقتصادی، آموزش، بهداشت...">
              </div>
            </div>

            <div class="grid-3" style="gap:12px;margin-bottom:12px">
              <div>
                <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">نوع پست (Kind):</label>
                <select id="post_kind" class="select" style="width:100%">
                  <option value="text" ${p.kind === 'text' ? 'selected' : ''}>متن (Text)</option>
                  <option value="image" ${p.kind === 'image' ? 'selected' : ''}>تصویر (Image)</option>
                  <option value="video" ${p.kind === 'video' ? 'selected' : ''}>ویدیو (Video)</option>
                  <option value="voice" ${p.kind === 'voice' ? 'selected' : ''}>صوت (Voice)</option>
                  <option value="live" ${p.kind === 'live' ? 'selected' : ''}>لایو (Live)</option>
                </select>
              </div>
              <div>
                <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">حوزه انتشار (Scope):</label>
                <select id="post_scope" class="select" style="width:100%">
                  <option value="public" ${p.scope === 'public' ? 'selected' : ''}>عمومی (صفحه نماینده و فید مردم)</option>
                  <option value="colleagues" ${p.scope === 'colleagues' ? 'selected' : ''}>همکاران (فقط نمایندگان)</option>
                </select>
              </div>
              <div>
                <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">کانال (Channel):</label>
                <select id="post_channel" class="select" style="width:100%">
                  <option value="feed" ${p.channel === 'feed' ? 'selected' : ''}>فید اصلی (Feed)</option>
                  <option value="activity" ${p.channel === 'activity' ? 'selected' : ''}>فعالیت‌ها (Activity)</option>
                  <option value="report" ${p.channel === 'report' ? 'selected' : ''}>گزارش عملکرد (Report)</option>
                </select>
              </div>
            </div>

            <div class="grid-2" style="gap:12px;margin-bottom:12px">
              <div>
                <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">دسته‌بندی فعالیت:</label>
                <select id="post_activity_category" class="select" style="width:100%">
                  <option value="" ${!p.activityCategory ? 'selected' : ''}>— بدون دسته‌بندی خاص —</option>
                  <option value="legislation" ${p.activityCategory === 'legislation' ? 'selected' : ''}>قانون‌گذاری و بررسی طرح‌ها</option>
                  <option value="oversight" ${p.activityCategory === 'oversight' ? 'selected' : ''}>نظارت میدانی و بازرسی</option>
                  <option value="meeting" ${p.activityCategory === 'meeting' ? 'selected' : ''}>نشست‌ها و جلسات رسمی</option>
                  <option value="followup" ${p.activityCategory === 'followup' ? 'selected' : ''}>پیگیری مطالبات مردمی</option>
                  <option value="visit" ${p.activityCategory === 'visit' ? 'selected' : ''}>بازدید از حوزه انتخابیه</option>
                  <option value="speech" ${p.activityCategory === 'speech' ? 'selected' : ''}>نطق، تذکر و سوال از مسئولان</option>
                  <option value="report" ${p.activityCategory === 'report' ? 'selected' : ''}>گزارش عملکرد دوره‌ای</option>
                  <option value="civic" ${p.activityCategory === 'civic' ? 'selected' : ''}>دیدارهای مردمی و مراجعات</option>
                  ${p.activityCategory && !['legislation','oversight','meeting','followup','visit','speech','report','civic'].includes(p.activityCategory) ? `<option value="${AdminUI.esc(p.activityCategory)}" selected>${AdminUI.esc(p.activityCategory)}</option>` : ''}
                </select>
              </div>
              <div>
                <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">وضعیت فعالیت:</label>
                <select id="post_activity_status" class="select" style="width:100%">
                  <option value="" ${!p.activityStatus ? 'selected' : ''}>بدون وضعیت</option>
                  <option value="in_progress" ${p.activityStatus === 'in_progress' ? 'selected' : ''}>در حال پیگیری</option>
                  <option value="completed" ${p.activityStatus === 'completed' ? 'selected' : ''}>انجام شد / تکمیل</option>
                  <option value="stalled" ${p.activityStatus === 'stalled' ? 'selected' : ''}>متوقف شده</option>
                </select>
              </div>
            </div>

            <div style="margin-bottom:14px">
              <label style="font-weight:600;font-size:12px;display:flex;align-items:center;gap:8px;cursor:pointer">
                <input type="checkbox" id="post_is_pinned" ${p.isPinned ? 'checked' : ''} style="width:16px;height:16px">
                <span>سنجاق کردن در بالای صفحه نماینده (پست ویژه / Pinned)</span>
              </label>
            </div>

            <div style="margin-bottom:16px">
              <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">متن کامل پست:</label>
              <textarea id="post_body" class="input" rows="7" style="width:100%;line-height:1.7;resize:vertical" placeholder="متن کامل پست را اینجا وارد یا ویرایش کنید...">${AdminUI.esc(p.body || '')}</textarea>
            </div>
          </div>

          <div class="modal-foot" style="display:flex;justify-content:space-between;align-items:center">
            <button class="btn btn-ghost-danger" onclick="AdminRepActivity.delPostFromModal(${p.id})">🗑️ حذف این پست</button>
            <div style="display:flex;gap:8px">
              <button class="btn btn-outline" onclick="closeModal()">انصراف</button>
              <button id="btnSavePost" class="btn btn-primary" onclick="AdminRepActivity.savePost(${p.id})">💾 ذخیره تغییرات</button>
            </div>
          </div>
        `);
      } catch (e) {
        openModal(`
          <div class="modal-head"><b>خطا</b><button class="x" onclick="closeModal()">×</button></div>
          <div class="modal-body">${AdminUI.errorBlock(e.message)}</div>
          <div class="modal-foot"><button class="btn" onclick="closeModal()">بستن</button></div>
        `);
      }
    },
    onMediaFilePicked(input) {
      if (!input.files || !input.files[0]) return;
      const file = input.files[0];
      window._pendingPostMediaFile = file;

      const reader = new FileReader();
      reader.onload = (e) => {
        const box = document.getElementById('post_media_preview_box');
        if (box) {
          if (file.type.startsWith('video/')) {
            box.innerHTML = `<video src="${e.target.result}" controls style="max-height:220px;max-width:100%;border-radius:8px"></video>`;
          } else if (file.type.startsWith('audio/')) {
            box.innerHTML = `<audio src="${e.target.result}" controls style="width:100%"></audio>`;
          } else {
            box.innerHTML = `<img src="${e.target.result}" alt="پیش‌نمایش جدید" style="max-height:220px;max-width:100%;object-fit:contain;border-radius:8px;box-shadow:0 2px 6px rgba(0,0,0,0.1)">`;
          }
        }
      };
      reader.readAsDataURL(file);
    },
    removeMedia() {
      window._pendingPostMediaFile = null;
      const urlInput = document.getElementById('post_media_url_input');
      if (urlInput) urlInput.value = '';
      const box = document.getElementById('post_media_preview_box');
      if (box) {
        box.innerHTML = `<div style="font-size:12px;color:var(--text-3)">رسانه پس از ذخیره تغییرات حذف خواهد شد.</div>`;
      }
    },
    async savePost(id) {
      const btn = document.getElementById('btnSavePost');
      if (btn) { btn.disabled = true; btn.textContent = 'در حال ذخیره‌سازی…'; }

      try {
        if (window._pendingPostMediaFile) {
          const fd = new FormData();
          fd.append('media', window._pendingPostMediaFile);
          await AdminApi.postForm('/api/admin/rep-posts/' + id + '/media', fd);
        }

        const payload = {
          title: (document.getElementById('post_title')?.value ?? '').trim(),
          topic: (document.getElementById('post_topic')?.value ?? '').trim(),
          kind: document.getElementById('post_kind')?.value || 'text',
          scope: document.getElementById('post_scope')?.value || 'public',
          channel: document.getElementById('post_channel')?.value || 'feed',
          activityCategory: (document.getElementById('post_activity_category')?.value ?? '').trim(),
          activityStatus: document.getElementById('post_activity_status')?.value || null,
          isPinned: document.getElementById('post_is_pinned')?.checked ? 1 : 0,
          body: (document.getElementById('post_body')?.value ?? '').trim(),
        };

        if (!window._pendingPostMediaFile) {
          payload.mediaUrl = (document.getElementById('post_media_url_input')?.value ?? '').trim();
        }

        await AdminApi.patch('/api/admin/rep-posts/' + id, payload);
        toast('تغییرات پست با موفقیت ذخیره شد');
        closeModal();
        this.load(this.page || 1);
      } catch (e) {
        toast('خطا در ذخیره‌سازی: ' + e.message);
        if (btn) { btn.disabled = false; btn.textContent = '💾 ذخیره تغییرات'; }
      }
    },
    async delPostFromModal(id) {
      if (!AdminUI.confirmAction('آیا از حذف این پست اطمینان دارید؟ این عملیات غیرقابل بازگشت است.')) return;
      try {
        await AdminApi.del('/api/admin/rep-posts/' + id);
        toast('پست با موفقیت حذف شد');
        closeModal();
        this.load(this.page || 1);
      } catch (e) {
        toast('خطا در حذف: ' + e.message);
      }
    },
    async delPost(id) {
      if (!AdminUI.confirmAction('پست حذف شود؟')) return;
      try { await AdminApi.del('/api/admin/rep-posts/' + id); toast('حذف شد'); this.load(this.page || 1); }
      catch (e) { toast(e.message); }
    },
    async setTopic(id) {
      const data = await AdminUI.formModal({
        title: 'وضعیت موضوع داغ',
        submitLabel: 'ذخیره',
        fields: [{
          name: 'status',
          label: 'وضعیت',
          type: 'select',
          required: true,
          options: [
            { value: 'open', label: 'باز' },
            { value: 'in_review', label: 'در حال بررسی' },
            { value: 'escalated', label: 'ارجاع‌شده / تشدید' },
          ],
        }],
      });
      if (!data) return;
      try {
        await AdminApi.patch('/api/admin/hot-topics/' + id, { status: data.status });
        toast('ذخیره شد'); this.load(this.page || 1);
      } catch (e) { toast(e.message); }
    },
    reload(page) { return this.load(page || this.page || 1); },
    onShown() { if (!this.posts) this.load(1); },
  };

  // -------------------- Home CMS --------------------
  const homeCms = {
    data: null, loading: false, error: null,
    async load() {
      this.loading = true; this.error = null; global.rerender();
      try { this.data = await AdminApi.get('/api/admin/home-cms'); }
      catch (e) { this.error = e.message; this.data = null; }
      finally { this.loading = false; global.rerender(); }
    },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock();
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminHomeCms.reload');
      const banners = this.data?.banners || [];
      const qa = this.data?.quickAccess || [];
      const civic = this.data?.civicUpdates || [];
      return `
      <div class="panel">
        <div class="panel-head" style="display:flex;align-items:center;justify-content:space-between">
          <div>
            <b>بنرهای اسلایدر خانه (اپ شهروند)</b>
            <span class="chip chip-neutral" style="font-size:11px;margin-right:8px">${AdminUI.toFa(banners.length)} بنر</span>
          </div>
          <button class="btn btn-sm btn-primary" onclick="AdminHomeCms.openBannerModal()">+ بنر جدید</button>
        </div>
        <div class="panel-body">
          ${banners.length === 0 ? AdminUI.emptyBlock('بنری نیست') : `
          <table class="tbl">
            <thead>
              <tr>
                <th style="width:75px">تصویر</th>
                <th>عنوان و توضیح</th>
                <th>مسیر در اپ شهروند</th>
                <th>ترتیب</th>
                <th>وضعیت</th>
                <th style="text-align:left">عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${banners.map((b) => {
                const img = resolveAvatarUrl(b.imageUrl);
                return `
                <tr>
                  <td>
                    ${img ? `
                      <img src="${AdminUI.esc(img)}" style="width:64px;height:38px;object-fit:cover;border-radius:6px;border:1px solid var(--border);box-shadow:0 1px 3px rgba(0,0,0,0.1)">
                    ` : `
                      <span class="chip chip-neutral" style="font-size:10px;padding:2px 6px">تصویر تم</span>
                    `}
                  </td>
                  <td>
                    <b style="font-size:13px">${AdminUI.esc(b.title)}</b>
                    ${b.description ? `<div style="font-size:11px;color:var(--text-3);max-width:260px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;margin-top:2px">${AdminUI.esc(b.description)}</div>` : ''}
                  </td>
                  <td>
                    <code style="font-size:11px;background:var(--bg);padding:2px 6px;border-radius:4px">${AdminUI.esc(b.linkRoute || '—')}</code>
                  </td>
                  <td>${AdminUI.toFa(b.sortOrder ?? 0)}</td>
                  <td>
                    ${b.isActive ? '<span class="chip chip-green" style="font-size:11px">فعال در اسلایدر</span>' : '<span class="chip chip-neutral" style="font-size:11px">غیرفعال</span>'}
                  </td>
                  <td style="white-space:nowrap;display:flex;gap:6px;justify-content:flex-end">
                    <button class="btn btn-sm btn-primary" onclick="AdminHomeCms.openBannerModal(${b.id})">مشاهده و ویرایش</button>
                    <button class="btn btn-sm btn-ghost-danger" onclick="AdminHomeCms.delBanner(${b.id})">حذف</button>
                  </td>
                </tr>`;
              }).join('')}
            </tbody>
          </table>`}
        </div>
      </div>
      <div class="panel" style="margin-top:14px">
        <div class="panel-head"><b>دسترسی سریع</b><span class="spacer"></span>
          <button class="btn btn-sm btn-primary" onclick="AdminHomeCms.addQa()">+ آیتم</button>
        </div>
        <div class="panel-body">
          <table class="tbl">
            <thead><tr><th>کلید</th><th>عنوان</th><th>وضعیت</th><th></th></tr></thead>
            <tbody>
              ${qa.map((i) => `
                <tr>
                  <td dir="ltr">${AdminUI.esc(i.itemKey)}</td>
                  <td><b>${AdminUI.esc(i.title)}</b></td>
                  <td>${i.isActive ? AdminUI.chip('فعال') : AdminUI.chip('غیرفعال')}</td>
                  <td>
                    <button class="btn btn-sm" onclick="AdminHomeCms.toggleQa(${i.id},${i.isActive?0:1},'${AdminUI.esc(i.itemKey)}','${AdminUI.esc(i.title)}','${AdminUI.esc(i.route)}','${AdminUI.esc(i.icon)}',${i.sortOrder})">${i.isActive?'خاموش':'روشن'}</button>
                    <button class="btn btn-sm btn-ghost-danger" onclick="AdminHomeCms.delQa(${i.id})">حذف</button>
                  </td>
                </tr>`).join('')}
            </tbody>
          </table>
        </div>
      </div>
      <div class="panel" style="margin-top:14px">
        <div class="panel-head"><b>به‌روزرسانی‌های مدنی</b><span class="spacer"></span>
          <button class="btn btn-sm btn-primary" onclick="AdminHomeCms.addCivic()">+ مورد</button>
        </div>
        <div class="panel-body">
          ${civic.length === 0 ? AdminUI.emptyBlock('موردی نیست') : `
          <table class="tbl">
            <thead><tr><th>عنوان</th><th>نوع</th><th>وضعیت</th><th></th></tr></thead>
            <tbody>
              ${civic.map((c) => `
                <tr>
                  <td><b>${AdminUI.esc(c.title)}</b></td>
                  <td>${AdminUI.chip(c.updateType)}</td>
                  <td>${c.isActive ? AdminUI.chip('فعال') : AdminUI.chip('غیرفعال')}</td>
                  <td><button class="btn btn-sm btn-ghost-danger" onclick="AdminHomeCms.delCivic(${c.id})">حذف</button></td>
                </tr>`).join('')}
            </tbody>
          </table>`}
        </div>
      </div>`;
    },
    addBanner() {
      this.openBannerModal(null);
    },
    editBanner(b) {
      this.openBannerModal(b.id || b);
    },
    openBannerModal(id = null) {
      document.getElementById('modal')?.classList.add('wide');
      window._pendingBannerFile = null;

      const banners = this.data?.banners || [];
      const b = (id !== null && typeof id === 'object') ? id : (banners.find((x) => x.id === id) || null);
      const isEdit = b !== null;
      const mediaUrl = isEdit ? resolveAvatarUrl(b.imageUrl) : '';

      openModal(`
        <div class="modal-head">
          <b>${isEdit ? `ویرایش بنر اسلایدر #${AdminUI.toFa(b.id)}` : 'افزودن بنر جدید به اسلایدر خانه'}</b>
          <button class="x" onclick="closeModal()">×</button>
        </div>
        <div class="modal-body" style="padding-top:14px;max-height:calc(85vh - 120px);overflow-y:auto">
          <!-- تصویر بنر -->
          <div style="margin-bottom:16px;padding:12px 16px;border-radius:12px;background:var(--card-bg, #fff);border:1px dashed var(--border)">
            <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:8px">
              <span style="font-weight:600;font-size:13px">🖼️ تصویر بنر اسلایدر:</span>
              <div style="display:flex;gap:8px">
                <input type="file" id="cms_banner_file" accept="image/*" style="display:none" onchange="AdminHomeCms.onFilePicked(this)">
                <button type="button" class="btn btn-sm btn-outline" onclick="document.getElementById('cms_banner_file').click()">
                  📷 آپلود / انتخاب تصویر
                </button>
                ${mediaUrl ? `<button type="button" class="btn btn-sm btn-ghost-danger" onclick="AdminHomeCms.removeMedia()">حذف تصویر</button>` : ''}
              </div>
            </div>
            <div id="cms_banner_preview_box" style="text-align:center;background:var(--bg);border-radius:8px;padding:10px;min-height:90px;display:flex;align-items:center;justify-content:center">
              ${mediaUrl ? `
                <img src="${AdminUI.esc(mediaUrl)}" alt="پیش‌نمایش بنر" style="max-height:160px;max-width:100%;object-fit:cover;border-radius:8px;box-shadow:0 2px 6px rgba(0,0,0,0.1)">
              ` : `
                <div style="font-size:12px;color:var(--text-3)">اگر تصویری بارگذاری نکنید، اپلیکیشن شهروند بر اساس مسیر انتخابی از تصویر شکیل پیش‌فرض استفاده خواهد کرد.</div>
              `}
            </div>
            <div style="margin-top:8px">
              <label style="font-size:11px;color:var(--text-3);display:block;margin-bottom:3px">یا آدرس مستقیم تصویر (Image URL):</label>
              <input type="text" id="b_image_url" class="input input-sm" style="width:100%;font-size:12px;direction:ltr;text-align:left" value="${AdminUI.esc(b?.imageUrl || '')}" placeholder="https://...">
            </div>
          </div>

          <!-- فیلدهای عنوان و دکمه -->
          <div class="grid-2" style="gap:12px;margin-bottom:12px">
            <div>
              <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">عنوان اصلی بنر:*</label>
              <input type="text" id="b_title" class="input" style="width:100%" value="${AdminUI.esc(b?.title || '')}" placeholder="مثلاً: بازی کن، مجلس را بشناس">
            </div>
            <div>
              <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">متن دکمه (CTA):</label>
              <input type="text" id="b_cta" class="input" style="width:100%" value="${AdminUI.esc(b?.ctaText || 'مشاهده')}" placeholder="مثلاً: شروع بازی، مشاهده قوانین">
            </div>
          </div>

          <div style="margin-bottom:12px">
            <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">توضیحات کوتاه زیر عنوان:</label>
            <textarea id="b_desc" class="input" rows="2" style="width:100%;resize:vertical" placeholder="توضیح مختصر درباره این بنر...">${AdminUI.esc(b?.description || '')}</textarea>
          </div>

          <!-- مسیر در اپ شهروند -->
          <div class="grid-2" style="gap:12px;margin-bottom:12px">
            <div>
              <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">صفحه مقصد در اپ (کلید مسیر):*</label>
              <div style="display:flex;gap:6px">
                <select id="b_route_preset" class="select" style="flex:1" onchange="AdminHomeCms.onPresetChange(this)">
                  <option value="">-- انتخاب از بخش‌های اصلی اپ --</option>
                  <option value="law_game" ${b?.linkRoute === 'law_game' ? 'selected' : ''}>بازی قوانین مجلس (law_game)</option>
                  <option value="laws" ${b?.linkRoute === 'laws' ? 'selected' : ''}>بانک قوانین مصوب (laws)</option>
                  <option value="my_representative" ${b?.linkRoute === 'my_representative' ? 'selected' : ''}>نماینده من (my_representative)</option>
                  <option value="representatives" ${b?.linkRoute === 'representatives' ? 'selected' : ''}>لیست نمایندگان (representatives)</option>
                  <option value="city_council" ${b?.linkRoute === 'city_council' ? 'selected' : ''}>شورای شهر (city_council)</option>
                  <option value="people_network" ${b?.linkRoute === 'people_network' ? 'selected' : ''}>شبکه گفت‌وگو و مطالبات (people_network)</option>
                  <option value="media" ${b?.linkRoute === 'media' ? 'selected' : ''}>رسانه‌ها (media)</option>
                  <option value="support" ${b?.linkRoute === 'support' ? 'selected' : ''}>پشتیبانی (support)</option>
                  <option value="custom" ${!['law_game','laws','my_representative','representatives','city_council','people_network','media','support'].includes(b?.linkRoute || '') && b?.linkRoute ? 'selected' : ''}>مسیر اختصاصی / سفارشی</option>
                </select>
              </div>
              <input type="text" id="b_route" class="input input-sm" style="width:100%;margin-top:6px;direction:ltr;font-size:12px" value="${AdminUI.esc(b?.linkRoute || '')}" placeholder="شناسه مسیر مثل law_game">
            </div>
            <div>
              <label style="font-weight:600;font-size:12px;display:block;margin-bottom:4px">آیکون و ترتیب نمایش:</label>
              <div class="grid-2" style="gap:8px">
                <input type="text" id="b_icon" class="input" value="${AdminUI.esc(b?.icon || 'campaign')}" placeholder="آیکون">
                <input type="number" id="b_order" class="input" value="${b?.sortOrder ?? 0}" placeholder="ترتیب (0, 1, 2...)">
              </div>
              <label style="font-weight:600;font-size:12px;display:flex;align-items:center;gap:8px;margin-top:10px;cursor:pointer">
                <input type="checkbox" id="b_is_active" ${(!b || b.isActive) ? 'checked' : ''} style="width:16px;height:16px">
                <span>نمایش در اسلایدر خانه اپلیکیشن شهروند</span>
              </label>
            </div>
          </div>
        </div>

        <div class="modal-foot" style="display:flex;justify-content:space-between;align-items:center">
          ${isEdit ? `<button class="btn btn-ghost-danger" onclick="AdminHomeCms.delBanner(${b.id})">🗑️ حذف این بنر</button>` : '<div></div>'}
          <div style="display:flex;gap:8px">
            <button class="btn btn-outline" onclick="closeModal()">انصراف</button>
            <button id="btnSaveBanner" class="btn btn-primary" onclick="AdminHomeCms.saveBannerModal(${b?.id ?? 'null'})">💾 ذخیره بنر</button>
          </div>
        </div>
      `);
    },
    onPresetChange(sel) {
      const val = sel.value;
      if (val && val !== 'custom') {
        const inp = document.getElementById('b_route');
        if (inp) inp.value = val;
      }
    },
    onFilePicked(input) {
      if (!input.files || !input.files[0]) return;
      const file = input.files[0];
      window._pendingBannerFile = file;

      const reader = new FileReader();
      reader.onload = (e) => {
        const box = document.getElementById('cms_banner_preview_box');
        if (box) {
          box.innerHTML = `<img src="${e.target.result}" alt="پیش‌نمایش جدید" style="max-height:160px;max-width:100%;object-fit:cover;border-radius:8px;box-shadow:0 2px 6px rgba(0,0,0,0.1)">`;
        }
      };
      reader.readAsDataURL(file);
    },
    removeMedia() {
      window._pendingBannerFile = null;
      const inp = document.getElementById('b_image_url');
      if (inp) inp.value = '';
      const box = document.getElementById('cms_banner_preview_box');
      if (box) {
        box.innerHTML = `<div style="font-size:12px;color:var(--text-3)">تصویر پس از ذخیره حذف خواهد شد و از تصویر پیش‌فرض تم استفاده می‌شود.</div>`;
      }
    },
    async saveBannerModal(id) {
      const btn = document.getElementById('btnSaveBanner');
      const title = (document.getElementById('b_title')?.value ?? '').trim();
      if (!title) {
        toast('لطفاً عنوان بنر را وارد کنید');
        return;
      }
      if (btn) { btn.disabled = true; btn.textContent = 'در حال ذخیره‌سازی…'; }

      try {
        let imageUrl = (document.getElementById('b_image_url')?.value ?? '').trim();
        if (window._pendingBannerFile) {
          const fd = new FormData();
          fd.append('image', window._pendingBannerFile);
          const upRes = await AdminApi.postForm('/api/admin/home-cms/banners/upload', fd);
          if (upRes && upRes.imageUrl) {
            imageUrl = upRes.imageUrl;
          }
        }

        const payload = {
          title: title,
          description: (document.getElementById('b_desc')?.value ?? '').trim(),
          ctaText: (document.getElementById('b_cta')?.value ?? '').trim() || 'مشاهده',
          linkRoute: (document.getElementById('b_route')?.value ?? '').trim(),
          icon: (document.getElementById('b_icon')?.value ?? '').trim() || 'campaign',
          imageUrl: imageUrl,
          sortOrder: Number(document.getElementById('b_order')?.value ?? 0),
          isActive: document.getElementById('b_is_active')?.checked ? 1 : 0,
        };

        if (id) {
          await AdminApi.put('/api/admin/home-cms/banners/' + id, payload);
          toast('بنر با موفقیت ویرایش شد');
        } else {
          await AdminApi.post('/api/admin/home-cms/banners', payload);
          toast('بنر جدید با موفقیت اضافه شد');
        }
        closeModal();
        this.load();
      } catch (e) {
        toast('خطا: ' + e.message);
        if (btn) { btn.disabled = false; btn.textContent = '💾 ذخیره بنر'; }
      }
    },
    delBanner(id) {
      if (!AdminUI.confirmAction('بنر حذف شود؟')) return;
      AdminApi.del('/api/admin/home-cms/banners/' + id).then(() => {
        toast('حذف شد');
        closeModal();
        this.load();
      }).catch((e) => toast(e.message));
    },
    addQa() {
      AdminUI.formModal({
        title: 'دسترسی سریع جدید',
        submitLabel: 'ثبت',
        fields: [
          { name: 'itemKey', label: 'کلید آیتم', required: true, placeholder: 'مثلاً support', hint: 'شناسه یکتا در اپ' },
          { name: 'title', label: 'عنوان', required: true },
          { name: 'route', label: 'مسیر (route)', placeholder: 'پیش‌فرض = کلید' },
          { name: 'icon', label: 'آیکون', value: 'apps' },
          { name: 'sortOrder', label: 'ترتیب', type: 'number', value: '99' },
          { name: 'isActive', label: 'فعال باشد', type: 'checkbox', value: true },
        ],
      }).then((data) => {
        if (!data) return;
        AdminApi.post('/api/admin/home-cms/quick-access', {
          itemKey: data.itemKey,
          title: data.title,
          route: data.route || data.itemKey,
          isActive: !!data.isActive,
          sortOrder: Number(data.sortOrder || 99),
          icon: data.icon || 'apps',
        }).then(() => { toast('ثبت شد'); this.load(); }).catch((e) => toast(e.message));
      });
    },
    toggleQa(id, next, itemKey, title, route, icon, sortOrder) {
      AdminApi.put('/api/admin/home-cms/quick-access/' + id, {
        itemKey, title, route, icon, sortOrder, isActive: !!next, subtitle: '',
      }).then(() => { toast('ذخیره شد'); this.load(); }).catch((e) => toast(e.message));
    },
    delQa(id) {
      if (!AdminUI.confirmAction('حذف؟')) return;
      AdminApi.del('/api/admin/home-cms/quick-access/' + id).then(() => { toast('حذف شد'); this.load(); }).catch((e) => toast(e.message));
    },
    addCivic() {
      const topics = this.data?.civicTopics || [];
      AdminUI.formModal({
        title: 'انتشار خبر / موضوع جدید',
        submitLabel: 'ثبت',
        wide: true,
        fields: [
          { name: 'title', label: 'عنوان', required: true },
          {
            name: 'topicKey',
            label: 'تگ حوزه / علاقه‌مندی',
            type: 'select',
            value: topics[0]?.topicKey || '',
            options: [
              { value: '', label: 'بدون تگ' },
              ...topics.map((t) => ({ value: t.topicKey, label: t.label })),
            ],
          },
          { name: 'description', label: 'توضیح', type: 'textarea', rows: 3 },
          {
            name: 'updateType',
            label: 'نوع',
            type: 'select',
            value: 'session',
            options: [
              { value: 'session', label: 'جلسه' },
              { value: 'law', label: 'مصوبه / قانون' },
              { value: 'rep_activity', label: 'فعالیت نماینده' },
              { value: 'hot_suggestion', label: 'موضوع داغ' },
            ],
          },
          { name: 'actionText', label: 'متن دکمه', value: 'مشاهده' },
          { name: 'externalUrl', label: 'لینک (اختیاری)', placeholder: 'https://...' },
          { name: 'isActive', label: 'فعال باشد', type: 'checkbox', value: true },
        ],
      }).then((data) => {
        if (!data) return;
        AdminApi.post('/api/admin/home-cms/civic-updates', {
          title: data.title,
          topicKey: data.topicKey || null,
          updateType: data.updateType || 'session',
          description: data.description || '',
          actionText: data.actionText || 'مشاهده',
          externalUrl: data.externalUrl || null,
          isActive: !!data.isActive,
          source: 'manual',
        }).then(() => { toast('ثبت شد'); this.load(); }).catch((e) => toast(e.message));
      });
    },
    delCivic(id) {
      if (!AdminUI.confirmAction('حذف؟')) return;
      AdminApi.del('/api/admin/home-cms/civic-updates/' + id).then(() => { toast('حذف شد'); this.load(); }).catch((e) => toast(e.message));
    },
    reload() { return this.load(); },
    onShown() { if (!this.data) this.load(); },
  };

  /* -------------------- 9) مدیریت تگ‌های حوزه و علاقه‌مندی‌ها -------------------- */
  const civicTopics = {
    topics: null,
    error: null,
    loading: false,
    load() {
      this.loading = true;
      this.error = null;
      rerender('civic-topics');
      return AdminApi.get('/api/admin/civic-topics')
        .then((d) => { this.topics = d.topics || []; })
        .catch((e) => { this.error = e.message; })
        .finally(() => { this.loading = false; rerender('civic-topics'); });
    },
    render() {
      if (this.loading && !this.topics) return AdminUI.loadingBlock('در حال بارگذاری تگ‌ها…');
      if (this.error && !this.topics) return AdminUI.errorBlock(this.error, 'AdminCivicTopics.load()');
      const list = this.topics || [];
      return `
        <div class="panel">
          <div class="panel-head">
            <b>تگ‌های بخش حوزه و علاقه‌مندی‌ها</b>
            <span class="spacer"></span>
            <button class="btn btn-sm btn-primary" onclick="AdminCivicTopics.openModal(null)">+ افزودن تگ</button>
          </div>
          <div class="panel-body">
            ${list.length === 0 ? AdminUI.emptyBlock('تگی تعریف نشده است') : `
            <table class="tbl">
              <thead><tr><th>عنوان تگ</th><th>کلید</th><th>تعداد اخبار/موضوعات</th><th>ترتیب</th><th>وضعیت</th><th>عملیات</th></tr></thead>
              <tbody>
                ${list.map((t) => `
                  <tr>
                    <td><b>${AdminUI.esc(t.label)}</b></td>
                    <td><code>${AdminUI.esc(t.topicKey)}</code></td>
                    <td>${AdminUI.toFa(t.updatesCount || 0)}</td>
                    <td>${AdminUI.toFa(t.sortOrder || 0)}</td>
                    <td>${t.isActive ? AdminUI.chip('فعال') : AdminUI.chip('غیرفعال')}</td>
                    <td style="white-space:nowrap">
                      <button class="btn btn-sm" onclick="AdminCivicTopics.edit(${t.id})">ویرایش</button>
                      <button class="btn btn-sm btn-ghost-danger" onclick="AdminCivicTopics.del(${t.id})">حذف</button>
                    </td>
                  </tr>`).join('')}
              </tbody>
            </table>`}
          </div>
        </div>`;
    },
    edit(id) {
      const t = (this.topics || []).find((x) => x.id === id);
      if (t) this.openModal(t);
    },
    openModal(t) {
      const isEdit = !!t;
      AdminUI.formModal({
        title: isEdit ? 'ویرایش تگ (اعمال روی همه موضوعات)' : 'افزودن تگ جدید',
        submitLabel: isEdit ? 'ذخیره تغییرات' : 'ایجاد تگ',
        fields: [
          { name: 'label', label: 'عنوان تگ', required: true, value: t?.label || '' },
          { name: 'topicKey', label: 'کلید یکتا (انگلیسی، اختیاری)', value: t?.topicKey || '', placeholder: 'مثلاً housing' },
          { name: 'sortOrder', label: 'ترتیب نمایش', type: 'number', value: String(t?.sortOrder ?? 0) },
          { name: 'isActive', label: 'فعال باشد', type: 'checkbox', value: t ? !!t.isActive : true },
        ],
      }).then((data) => {
        if (!data) return;
        const payload = {
          label: data.label,
          topicKey: data.topicKey || undefined,
          sortOrder: Number(data.sortOrder || 0),
          isActive: !!data.isActive,
        };
        const req = isEdit
          ? AdminApi.put('/api/admin/civic-topics/' + t.id, payload)
          : AdminApi.post('/api/admin/civic-topics', payload);
        req.then(() => {
          toast(isEdit ? 'تگ ویرایش شد' : 'تگ اضافه شد');
          this.load();
          if (global.AdminCivicNews) global.AdminCivicNews.data = null;
        }).catch((e) => toast(e.message));
      });
    },
    del(id) {
      if (!AdminUI.confirmAction('با حذف این تگ، تمام اخبار و موضوعات مرتبط با آن نیز حذف می‌شوند. ادامه می‌دهید؟')) return;
      AdminApi.del('/api/admin/civic-topics/' + id).then((res) => {
        const removed = res?.deletedUpdatesCount ?? 0;
        toast('تگ حذف شد' + (removed > 0 ? ` (${AdminUI.toFa(removed)} موضوع مرتبط نیز حذف شد)` : ''));
        this.load();
        if (global.AdminCivicNews) global.AdminCivicNews.data = null;
      }).catch((e) => toast(e.message));
    },
    reload() { return this.load(); },
    onShown() { if (!this.topics) this.load(); },
  };

  /* -------------------- 10) انتشار اخبار و موضوعات با انتخاب تگ -------------------- */
  const civicNews = {
    data: null,
    error: null,
    loading: false,
    load() {
      this.loading = true;
      this.error = null;
      rerender('civic-news');
      return AdminApi.get('/api/admin/home-cms')
        .then((d) => { this.data = d; })
        .catch((e) => { this.error = e.message; })
        .finally(() => { this.loading = false; rerender('civic-news'); });
    },
    render() {
      if (this.loading && !this.data) return AdminUI.loadingBlock('در حال بارگذاری اخبار و موضوعات…');
      if (this.error && !this.data) return AdminUI.errorBlock(this.error, 'AdminCivicNews.load()');
      const items = this.data?.civicUpdates || [];
      return `
        <div class="panel">
          <div class="panel-head">
            <b>اخبار و موضوعات منتشرشده</b>
            <span class="spacer"></span>
            <button class="btn btn-sm btn-primary" onclick="AdminCivicNews.openModal(null)">+ انتشار خبر / موضوع جدید</button>
          </div>
          <div class="panel-body">
            ${items.length === 0 ? AdminUI.emptyBlock('خبر یا موضوعی منتشر نشده است') : `
            <table class="tbl">
              <thead><tr><th>عنوان</th><th>تگ</th><th>نوع</th><th>وضعیت</th><th>تاریخ</th><th>عملیات</th></tr></thead>
              <tbody>
                ${items.map((c) => `
                  <tr>
                    <td><b>${AdminUI.esc(c.title)}</b></td>
                    <td>${c.topicLabel ? AdminUI.chip(c.topicLabel) : '<span style="color:var(--text-3)">بدون تگ</span>'}</td>
                    <td>${AdminUI.chip(c.updateType)}</td>
                    <td>${c.isActive ? AdminUI.chip('منتشرشده') : AdminUI.chip('پیش‌نویس')}</td>
                    <td>${AdminUI.esc(c.publishedAt || '')}</td>
                    <td style="white-space:nowrap">
                      <button class="btn btn-sm" onclick="AdminCivicNews.edit(${c.id})">ویرایش</button>
                      <button class="btn btn-sm btn-ghost-danger" onclick="AdminCivicNews.del(${c.id})">حذف</button>
                    </td>
                  </tr>`).join('')}
              </tbody>
            </table>`}
          </div>
        </div>`;
    },
    edit(id) {
      const item = (this.data?.civicUpdates || []).find((x) => x.id === id);
      if (item) this.openModal(item);
    },
    openModal(item) {
      const isEdit = !!item;
      const topics = this.data?.civicTopics || [];
      AdminUI.formModal({
        title: isEdit ? 'ویرایش خبر / موضوع' : 'انتشار خبر / موضوع جدید',
        submitLabel: isEdit ? 'ذخیره تغییرات' : 'انتشار',
        wide: true,
        fields: [
          { name: 'title', label: 'عنوان', required: true, value: item?.title || '' },
          {
            name: 'topicKey',
            label: 'تگ حوزه / علاقه‌مندی',
            type: 'select',
            value: item?.topicKey || (topics[0]?.topicKey || ''),
            options: [
              { value: '', label: 'بدون تگ' },
              ...topics.map((t) => ({ value: t.topicKey, label: t.label })),
            ],
          },
          {
            name: 'updateType',
            label: 'نوع محتوا',
            type: 'select',
            value: item?.updateType || 'session',
            options: [
              { value: 'session', label: 'جلسه' },
              { value: 'law', label: 'مصوبه / قانون' },
              { value: 'rep_activity', label: 'فعالیت نماینده' },
              { value: 'hot_suggestion', label: 'موضوع داغ' },
            ],
          },
          { name: 'description', label: 'متن / توضیحات', type: 'textarea', rows: 4, value: item?.description || '' },
          { name: 'actionText', label: 'متن دکمه', value: item?.actionText || 'مشاهده' },
          { name: 'externalUrl', label: 'لینک خارجی (اختیاری)', value: item?.externalUrl || '', placeholder: 'https://...' },
          { name: 'isActive', label: 'منتشر شود (فعال)', type: 'checkbox', value: item ? !!item.isActive : true },
        ],
      }).then((data) => {
        if (!data) return;
        const payload = {
          title: data.title,
          topicKey: data.topicKey || null,
          updateType: data.updateType || 'session',
          description: data.description || '',
          actionText: data.actionText || 'مشاهده',
          externalUrl: data.externalUrl || null,
          isActive: !!data.isActive,
          source: 'manual',
        };
        const req = isEdit
          ? AdminApi.put('/api/admin/home-cms/civic-updates/' + item.id, payload)
          : AdminApi.post('/api/admin/home-cms/civic-updates', payload);
        req.then(() => {
          toast(isEdit ? 'ویرایش شد' : 'منتشر شد');
          this.load();
        }).catch((e) => toast(e.message));
      });
    },
    del(id) {
      if (!AdminUI.confirmAction('این خبر/موضوع حذف شود؟')) return;
      AdminApi.del('/api/admin/home-cms/civic-updates/' + id).then(() => {
        toast('حذف شد');
        this.load();
      }).catch((e) => toast(e.message));
    },
    reload() { return this.load(); },
    onShown() { if (!this.data) this.load(); },
  };

  global.AdminCitizens = citizens;
  global.AdminReps = reps;
  global.AdminSuggestions = suggestions;
  global.AdminNetwork = network;
  global.AdminSupport = support;
  global.AdminRepActivity = repActivity;
  global.AdminHomeCms = homeCms;
  global.AdminCivicTopics = civicTopics;
  global.AdminCivicNews = civicNews;
})(window);
