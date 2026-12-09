/* تنظیمات و پیکربندی جامع ادمین پنل پارلینک — نسخه پیشرفته */
(function (global) {
  'use strict';

  const state = {
    activeTab: 'profile', // profile | appearance | server | tools
    healthStatus: null,
    healthLoading: false,
    pingTime: null,
  };

  function getTheme() {
    return localStorage.getItem('parlink_admin_theme') || 'auto';
  }

  function setTheme(theme) {
    localStorage.setItem('parlink_admin_theme', theme);
    applyTheme(theme);
    global.rerender();
  }

  function applyTheme(theme) {
    const root = document.documentElement;
    let isDark = false;
    if (theme === 'dark') {
      root.setAttribute('data-theme', 'dark');
      root.classList.add('dark-theme');
      isDark = true;
    } else if (theme === 'light') {
      root.setAttribute('data-theme', 'light');
      root.classList.remove('dark-theme');
      isDark = false;
    } else {
      root.removeAttribute('data-theme');
      isDark = !!(window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches);
      root.classList.toggle('dark-theme', isDark);
    }
    const ico = document.getElementById('topbarThemeIco');
    if (ico) ico.textContent = isDark ? '☀️' : '🌙';
  }

  function toggleQuickTheme() {
    const isDark = document.documentElement.classList.contains('dark-theme');
    setTheme(isDark ? 'light' : 'dark');
  }

  function getFontSize() {
    return localStorage.getItem('parlink_admin_font_size') || 'normal';
  }

  function setFontSize(size) {
    localStorage.setItem('parlink_admin_font_size', size);
    const root = document.documentElement;
    if (size === 'compact') {
      root.style.fontSize = '13px';
    } else if (size === 'large') {
      root.style.fontSize = '15.5px';
    } else {
      root.style.fontSize = '';
    }
    global.rerender();
  }

  function getTableDensity() {
    return localStorage.getItem('parlink_admin_table_density') || 'normal';
  }

  function applyTableDensity(density) {
    if (document.body) {
      document.body.classList.toggle('density-compact', density === 'compact');
    }
  }

  function setTableDensity(density) {
    localStorage.setItem('parlink_admin_table_density', density);
    applyTableDensity(density);
    global.rerender();
  }

  function getSoundEnabled() {
    return localStorage.getItem('parlink_admin_sound') !== 'false';
  }

  function playChime() {
    try {
      const Ctx = window.AudioContext || window.webkitAudioContext;
      if (!Ctx) return;
      const ctx = new Ctx();
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(660, ctx.currentTime);
      osc.frequency.exponentialRampToValueAtTime(880, ctx.currentTime + 0.12);
      gain.gain.setValueAtTime(0.08, ctx.currentTime);
      gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + 0.22);
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start();
      osc.stop(ctx.currentTime + 0.23);
    } catch { /* ignore */ }
  }

  function setSoundEnabled(enabled) {
    localStorage.setItem('parlink_admin_sound', enabled ? 'true' : 'false');
    if (enabled) playChime();
    global.rerender();
  }

  function getDefaultPerPage() {
    return localStorage.getItem('parlink_admin_per_page') || '20';
  }

  function setDefaultPerPage(num) {
    localStorage.setItem('parlink_admin_per_page', num);
    toast('تعداد ردیف پیش‌فرض روی ' + AdminUI.toFa(num) + ' تنظیم شد.');
    global.rerender();
  }

  function setTab(tab) {
    state.activeTab = tab;
    global.rerender();
    if (tab === 'server' && state.healthStatus === null && !state.healthLoading) {
      checkServerHealth();
    }
  }

  function renderPage() {
    const user = AdminApi.getUser() || {};
    const fullName = [user.firstName, user.lastName].filter(Boolean).join(' ') || 'مدیر سامانه';
    const currentTheme = getTheme();
    const currentFontSize = getFontSize();
    const currentDensity = getTableDensity();
    const soundEnabled = getSoundEnabled();
    const perPage = getDefaultPerPage();

    return `
    <div style="max-width:1100px; margin:0 auto;">
      <!-- هدر صفحه تنظیمات -->
      <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:18px; flex-wrap:wrap; gap:12px;">
        <div>
          <h2 style="margin:0 0 4px; font-size:20px; font-weight:800; display:flex; align-items:center; gap:8px;">
            <span>⚙️</span> تنظیمات و سفارشی‌سازی پنل مدیریت
          </h2>
          <div style="font-size:12px; color:var(--text-2);">
            مدیریت حساب کاربری، ظاهر و ترجیحات پنل، سلامت ارتباط با سرور و ابزارهای نگهداری
          </div>
        </div>
        <div style="display:flex; gap:8px;">
          <button class="btn btn-sm btn-outline" onclick="AdminSettings.clearClientCache()">
            🧹 پاکسازی کش پنل
          </button>
          <button class="btn btn-sm btn-primary" onclick="AdminSettings.refreshMe()">
            🔄 بازخوانی مشخصات
          </button>
        </div>
      </div>

      <!-- تب‌های تنظیمات -->
      <div class="toolbar" style="margin-bottom:18px; border-bottom:1px solid var(--border); padding-bottom:12px;">
        <button class="btn btn-sm ${state.activeTab === 'profile' ? 'btn-primary' : ''}" onclick="AdminSettings.setTab('profile')">
          👤 مشخصات و امنیت مدیر
        </button>
        <button class="btn btn-sm ${state.activeTab === 'appearance' ? 'btn-primary' : ''}" onclick="AdminSettings.setTab('appearance')">
          🎨 ظاهر و ترجیحات کاربری
        </button>
        <button class="btn btn-sm ${state.activeTab === 'server' ? 'btn-primary' : ''}" onclick="AdminSettings.setTab('server')">
          🩺 سلامت سرور و ارتباط
        </button>
        <button class="btn btn-sm ${state.activeTab === 'tools' ? 'btn-primary' : ''}" onclick="AdminSettings.setTab('tools')">
          🛠️ ابزارهای نگهداری و لاگ‌ها
        </button>
      </div>

      ${state.activeTab === 'profile' ? renderProfileTab(user, fullName) : ''}
      ${state.activeTab === 'appearance' ? renderAppearanceTab(currentTheme, currentFontSize, currentDensity, soundEnabled, perPage) : ''}
      ${state.activeTab === 'server' ? renderServerTab() : ''}
      ${state.activeTab === 'tools' ? renderToolsTab() : ''}
    </div>
    `;
  }

  function renderProfileTab(user, fullName) {
    return `
    <div class="grid-2" style="align-items:start; gap:18px;">
      <!-- کارت مشخصات فعلی -->
      <div class="panel">
        <div class="panel-head">
          <b>اطلاعات حساب کاربری مدیر</b>
          <span class="spacer"></span>
          <span class="chip chip-green">نشست فعال</span>
        </div>
        <div class="panel-body">
          <div style="display:flex; align-items:center; gap:16px; padding:12px; background:var(--bg); border:1px solid var(--border); border-radius:12px; margin-bottom:16px;">
            <div style="width:68px; height:68px; border-radius:50%; background:var(--bg-accent); border:2.5px solid var(--primary); display:flex; align-items:center; justify-content:center; font-size:28px; color:var(--primary); flex-shrink:0;">
              🛡️
            </div>
            <div>
              <h3 style="margin:0 0 4px; font-size:16px; font-weight:800;">${AdminUI.esc(fullName)}</h3>
              <div style="display:flex; gap:6px; flex-wrap:wrap; margin-bottom:6px;">
                ${AdminUI.getRoleBadge ? AdminUI.getRoleBadge(user.role || 'admin') : `<span class="chip chip-purple">${AdminUI.esc(user.role || 'مدیر')}</span>`}
                <span class="chip chip-neutral" dir="ltr">#${AdminUI.toFa(user.id || 0)}</span>
              </div>
              <div style="font-size:12px; color:var(--text-3); display:flex; gap:12px; flex-wrap:wrap;">
                <span>📱 ${AdminUI.esc(user.phoneNumber || '—')}</span>
                <span>📧 ${AdminUI.esc(user.email || '—')}</span>
              </div>
            </div>
          </div>

          <form onsubmit="AdminSettings.saveProfile(event)">
            <div class="grid-2" style="gap:12px; margin-bottom:12px;">
              <div>
                <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">نام:</label>
                <input class="input" id="set_first_name" value="${AdminUI.esc(user.firstName || '')}" placeholder="نام">
              </div>
              <div>
                <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">نام خانوادگی:</label>
                <input class="input" id="set_last_name" value="${AdminUI.esc(user.lastName || '')}" placeholder="نام خانوادگی">
              </div>
            </div>

            <div class="grid-2" style="gap:12px; margin-bottom:16px;">
              <div>
                <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">شماره همراه:</label>
                <input class="input" id="set_phone" dir="ltr" value="${AdminUI.esc(user.phoneNumber || '')}" placeholder="09xxxxxxxxx">
              </div>
              <div>
                <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">پست الکترونیکی (ایمیل):</label>
                <input class="input" id="set_email" type="email" dir="ltr" value="${AdminUI.esc(user.email || '')}" placeholder="admin@parlink.ir">
              </div>
            </div>

            <div style="display:flex; justify-content:flex-end;">
              <button type="submit" id="btnSaveProfile" class="btn btn-primary">💾 ذخیره مشخصات مدیر</button>
            </div>
          </form>
        </div>
      </div>

      <!-- کارت تغییر کلمه عبور و امنیت -->
      <div class="panel">
        <div class="panel-head">
          <b>امنیت و تغییر کلمه عبور</b>
          <span class="spacer"></span>
          <span>🔐</span>
        </div>
        <div class="panel-body">
          <p style="font-size:12px; color:var(--text-2); margin-top:0; margin-bottom:14px; line-height:1.6;">
            جهت حفظ امنیت سامانه، توصیه می‌شود کلمه عبور را به صورت دوره‌ای تغییر دهید. کلمه عبور باید حداقل ۶ نویسه و شامل حروف و اعداد باشد.
          </p>

          <form onsubmit="AdminSettings.changePassword(event)">
            <div style="margin-bottom:12px;">
              <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">کلمه عبور جدید:</label>
              <input class="input" id="set_new_password" type="password" dir="ltr" placeholder="کلمه عبور جدید">
            </div>

            <div style="margin-bottom:16px;">
              <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">تکرار کلمه عبور جدید:</label>
              <input class="input" id="set_confirm_password" type="password" dir="ltr" placeholder="تکرار کلمه عبور جدید">
            </div>

            <div style="display:flex; justify-content:flex-end; gap:8px;">
              <button type="submit" id="btnChangePassword" class="btn btn-primary">🔑 به‌روزرسانی کلمه عبور</button>
            </div>
          </form>

          <hr style="border:none; border-top:1px solid var(--border); margin:18px 0 14px;">

          <div style="display:flex; align-items:center; justify-content:space-between; flex-wrap:wrap; gap:8px;">
            <div>
              <div style="font-weight:700; font-size:13px;">خروج امن از سیستم</div>
              <div style="font-size:11px; color:var(--text-3);">ابطال نشست فعلی و بازگشت به صفحه ورود</div>
            </div>
            <button class="btn btn-ghost-danger" onclick="adminLogout()">خروج از حساب</button>
          </div>
        </div>
      </div>
    </div>
    `;
  }

  function renderAppearanceTab(currentTheme, currentFontSize, currentDensity, soundEnabled, perPage) {
    return `
    <div class="grid-2" style="align-items:start; gap:18px;">
      <!-- انتخاب تم و رنگ بندی -->
      <div class="panel">
        <div class="panel-head">
          <b>طرح و تم رنگی پنل</b>
          <span class="spacer"></span>
          <span>🎨</span>
        </div>
        <div class="panel-body">
          <div style="display:grid; grid-template-columns: repeat(3, 1fr); gap:12px; margin-bottom:16px;">
            <div onclick="AdminSettings.setTheme('light')" style="cursor:pointer; padding:14px 10px; border-radius:12px; text-align:center; border:2px solid ${currentTheme === 'light' ? 'var(--primary)' : 'var(--border)'}; background:${currentTheme === 'light' ? 'var(--bg-accent)' : 'var(--bg)'}; transition:all 0.2s;">
              <div style="font-size:24px; margin-bottom:6px;">☀️</div>
              <div style="font-weight:700; font-size:13px;">تم روشن</div>
              <div style="font-size:11px; color:var(--text-3); margin-top:2px;">کنتراست مناسب روز</div>
            </div>

            <div onclick="AdminSettings.setTheme('dark')" style="cursor:pointer; padding:14px 10px; border-radius:12px; text-align:center; border:2px solid ${currentTheme === 'dark' ? 'var(--primary)' : 'var(--border)'}; background:${currentTheme === 'dark' ? 'var(--bg-accent)' : 'var(--bg)'}; transition:all 0.2s;">
              <div style="font-size:24px; margin-bottom:6px;">🌙</div>
              <div style="font-weight:700; font-size:13px;">تم تیره</div>
              <div style="font-size:11px; color:var(--text-3); margin-top:2px;">مناسب محیط تاریک</div>
            </div>

            <div onclick="AdminSettings.setTheme('auto')" style="cursor:pointer; padding:14px 10px; border-radius:12px; text-align:center; border:2px solid ${currentTheme === 'auto' ? 'var(--primary)' : 'var(--border)'}; background:${currentTheme === 'auto' ? 'var(--bg-accent)' : 'var(--bg)'}; transition:all 0.2s;">
              <div style="font-size:24px; margin-bottom:6px;">💻</div>
              <div style="font-weight:700; font-size:13px;">خودکار</div>
              <div style="font-size:11px; color:var(--text-3); margin-top:2px;">هماهنگ با ویندوز/سیستم</div>
            </div>
          </div>

          <div style="margin-bottom:16px;">
            <label style="display:block; font-size:12px; font-weight:700; margin-bottom:6px;">اندازه قلم پنل (Font Size):</label>
            <div style="display:flex; gap:8px;">
              <button class="btn btn-sm ${currentFontSize === 'compact' ? 'btn-primary' : ''}" onclick="AdminSettings.setFontSize('compact')">ریز و فشرده</button>
              <button class="btn btn-sm ${currentFontSize === 'normal' ? 'btn-primary' : ''}" onclick="AdminSettings.setFontSize('normal')">استاندارد (پیش‌فرض)</button>
              <button class="btn btn-sm ${currentFontSize === 'large' ? 'btn-primary' : ''}" onclick="AdminSettings.setFontSize('large')">درشت و خوانا</button>
            </div>
          </div>
        </div>
      </div>

      <!-- تنظیمات نمایش داده‌ها و اعلان‌ها -->
      <div class="panel">
        <div class="panel-head">
          <b>ترجیحات نمایش داده‌ها و اعلان‌ها</b>
          <span class="spacer"></span>
          <span>📊</span>
        </div>
        <div class="panel-body">
          <div style="margin-bottom:16px;">
            <label style="display:block; font-size:12px; font-weight:700; margin-bottom:4px;">تعداد ردیف‌های پیش‌فرض در جداول:</label>
            <select class="select" style="width:100%;" onchange="AdminSettings.setDefaultPerPage(this.value)">
              <option value="15" ${perPage === '15' ? 'selected' : ''}>۱۵ ردیف در هر صفحه</option>
              <option value="20" ${perPage === '20' ? 'selected' : ''}>۲۰ ردیف در هر صفحه (پیش‌فرض)</option>
              <option value="30" ${perPage === '30' ? 'selected' : ''}>۳۰ ردیف در هر صفحه</option>
              <option value="50" ${perPage === '50' ? 'selected' : ''}>۵۰ ردیف در هر صفحه</option>
              <option value="100" ${perPage === '100' ? 'selected' : ''}>۱۰۰ ردیف در هر صفحه</option>
            </select>
            <div style="font-size:11px; color:var(--text-3); margin-top:4px;">تعداد رکوردهایی که در هر صفحه از جداول کاربران، لاگ‌ها و درخواست‌ها لود می‌شود.</div>
          </div>

          <div style="padding:12px; background:var(--bg); border:1px solid var(--border); border-radius:10px; margin-bottom:12px;">
            <label style="display:flex; align-items:center; justify-content:space-between; cursor:pointer;">
              <div>
                <div style="font-size:13px; font-weight:700;">🔔 صدای اعلان‌های پیام و رویدادها</div>
                <div style="font-size:11px; color:var(--text-3); margin-top:2px;">پخش صدای کوتاه هنگام رسیدن پیام جدید یا خطای سیستمی</div>
              </div>
              <input type="checkbox" ${soundEnabled ? 'checked' : ''} onchange="AdminSettings.setSoundEnabled(this.checked)" style="width:18px; height:18px;">
            </label>
          </div>

          <div style="padding:12px; background:var(--bg); border:1px solid var(--border); border-radius:10px;">
            <label style="display:flex; align-items:center; justify-content:space-between; cursor:pointer;">
              <div>
                <div style="font-size:13px; font-weight:700;">📋 حالت فشرده‌سازی جداول (Compact Mode)</div>
                <div style="font-size:11px; color:var(--text-3); margin-top:2px;">کاهش ارتفاع ردیف‌های جداول برای مشاهده داده‌های بیشتر</div>
              </div>
              <input type="checkbox" ${currentDensity === 'compact' ? 'checked' : ''} onchange="AdminSettings.setTableDensity(this.checked ? 'compact' : 'normal')" style="width:18px; height:18px;">
            </label>
          </div>
        </div>
      </div>
    </div>
    `;
  }

  function renderServerTab() {
    const srv = state.serverInfo || (global.AdminDashboard && AdminDashboard.getServerInfo ? AdminDashboard.getServerInfo() : null);
    const ram = srv?.ram || {};
    const cpu = srv?.cpu || {};
    return `
    <div class="grid-2" style="align-items:start; gap:18px;">
      <!-- سلامت زنده ارتباط سرور -->
      <div class="panel">
        <div class="panel-head">
          <b>وضعیت زنده سلامت و اتصال به سرور</b>
          <span class="spacer"></span>
          <button class="btn btn-sm btn-primary" ${state.healthLoading ? 'disabled' : ''} onclick="AdminSettings.checkServerHealth()">
            ${state.healthLoading ? 'در حال بررسی…' : '🩺 تست زنده اتصال'}
          </button>
        </div>
        <div class="panel-body">
          <div id="serverHealthBox" style="padding:16px; border-radius:12px; background:var(--bg); border:1px solid var(--border); text-align:center;">
            ${state.healthStatus === true ? `
              <div style="display:flex; align-items:center; justify-content:center; gap:8px; color:var(--success); font-weight:800; font-size:16px; margin-bottom:6px;">
                <span style="font-size:22px;">🟢</span> سرور فعال و در دسترس است
              </div>
              <div style="font-size:13px; color:var(--text-2); margin-bottom:8px;">
                زمان پاسخ‌دهی (Latency): <b>${AdminUI.toFa(state.pingTime || 0)} میلی‌ثانیه</b>
              </div>
            ` : state.healthStatus === false ? `
              <div style="display:flex; align-items:center; justify-content:center; gap:8px; color:var(--error); font-weight:800; font-size:16px; margin-bottom:6px;">
                <span style="font-size:22px;">🔴</span> خطا در اتصال به سرور
              </div>
              <div style="font-size:12.5px; color:var(--text-2); margin-bottom:8px;">${AdminUI.esc(state.healthError || 'پاسخی دریافت نشد')}</div>
            ` : `
              <div style="font-size:14px; font-weight:700; margin-bottom:6px;">
                در حال بررسی یا آماده تست اتصال به سرور API
              </div>
            `}
            <div style="font-size:11px; font-family:monospace; color:var(--text-3); background:var(--surface); padding:6px 12px; border-radius:6px; display:inline-block; border:1px solid var(--border);" dir="ltr">
              API Base: ${AdminUI.esc(AdminApi.getApiBase())}
            </div>
          </div>

          <div style="margin-top:16px;">
            <label style="display:block; font-size:12px; font-weight:700; margin-bottom:6px;">تنظیم آدرس API سرور (اختیاری):</label>
            <div style="display:flex; gap:8px;">
              <input class="input" id="set_api_base" dir="ltr" style="flex:1" value="${AdminUI.esc(AdminApi.getApiBase())}">
              <button type="button" class="btn btn-sm btn-primary" onclick="AdminSettings.saveApiBase()">ذخیره آدرس</button>
              <button type="button" class="btn btn-sm" onclick="AdminSettings.resetApiBase()">پیش‌فرض</button>
            </div>
          </div>
        </div>
      </div>

      <!-- مشخصات زنده محیط اجرا و سرور -->
      <div class="panel">
        <div class="panel-head">
          <b>مشخصات زنده محیط اجرا و سرور</b>
          <span class="spacer"></span>
          <span>🖥️</span>
        </div>
        <div class="panel-body">
          <dl class="kv" style="grid-template-columns:140px 1fr;">
            <dt>نسخه PHP</dt><dd dir="ltr"><b>${AdminUI.esc(srv?.phpVersion || '—')}</b></dd>
            <dt>سیستم‌عامل سرور</dt><dd dir="ltr">${AdminUI.esc(srv?.os || '—')}</dd>
            <dt>مصرف حافظه (RAM)</dt><dd>${ram.totalMb ? `${AdminUI.toFa(ram.usedMb)} / ${AdminUI.toFa(ram.totalMb)} MB (${AdminUI.toFa(ram.percent)}٪)` : '—'}</dd>
            <dt>پردازنده (CPU)</dt><dd>${cpu.cores ? `${AdminUI.toFa(cpu.cores)} هسته · بار ${AdminUI.toFa(cpu.percent ?? 0)}٪` : '—'}</dd>
            <dt>آپتایم سرور</dt><dd>${srv?.uptimeSec ? `${AdminUI.toFa(Math.floor(srv.uptimeSec / 3600))} ساعت` : '—'}</dd>
            <dt>زمان سرور</dt><dd dir="ltr">${AdminUI.esc(srv?.serverTime || '—')}</dd>
            <dt>ساعت محلی پنل</dt><dd>${AdminUI.esc(new Date().toLocaleTimeString('fa-IR'))}</dd>
          </dl>
        </div>
      </div>
    </div>
    `;
  }

  function renderToolsTab() {
    return `
    <div class="grid-2" style="align-items:start; gap:18px;">
      <!-- ابزارهای سریع کش و مرورگر -->
      <div class="panel">
        <div class="panel-head">
          <b>حافظه محلی و نگهداری کلاینت</b>
          <span class="spacer"></span>
          <span>🧹</span>
        </div>
        <div class="panel-body">
          <p style="font-size:12px; color:var(--text-2); margin-top:0; margin-bottom:14px; line-height:1.6;">
            در صورتی که تغییراتی در پنل یا دسترسی‌ها اعمال شده ولی روی مرورگر شما فوراً دیده نمی‌شود، می‌توانید از ابزارهای زیر برای بازنشانی کامل استفاده کنید:
          </p>

          <div style="display:flex; flex-direction:column; gap:10px;">
            <button class="btn btn-outline" style="justify-content:flex-start; text-align:right;" onclick="AdminSettings.clearClientCache()">
              🧹 <b>پاکسازی کامل کش و حافظه موقت مرورگر</b>
              <span style="font-size:11px; color:var(--text-3); display:block; margin-top:2px;">ریست داده‌های کش‌شده محلی بدون خارج شدن از حساب</span>
            </button>

            <button class="btn btn-outline" style="justify-content:flex-start; text-align:right;" onclick="AdminSettings.refreshMe()">
              🔄 <b>بازخوانی و احراز مجدد توکن نشست</b>
              <span style="font-size:11px; color:var(--text-3); display:block; margin-top:2px;">دریافت تازه‌ترین مجوزها و اطلاعات مدیر از سرور</span>
            </button>

            <button class="btn btn-ghost-danger" style="justify-content:flex-start; text-align:right;" onclick="AdminSettings.hardReset()">
              ⚠️ <b>خروج کامل و پاکسازی کل نشست‌ها</b>
              <span style="font-size:11px; color:var(--text-3); display:block; margin-top:2px;">خروج کامل و رفرش بدون کش صفحه لاگین</span>
            </button>
          </div>
        </div>
      </div>

      <!-- لینک‌های سریع به بخش‌های نظارتی -->
      <div class="panel">
        <div class="panel-head">
          <b>میانبرهای ممیزی و نظارت سیستمی</b>
          <span class="spacer"></span>
          <span>🔍</span>
        </div>
        <div class="panel-body">
          <p style="font-size:12px; color:var(--text-2); margin-top:0; margin-bottom:14px; line-height:1.6;">
            دسترسی سریع به بخش‌های امنیتی و وظایف خودکار سرور:
          </p>

          <div style="display:flex; flex-direction:column; gap:10px;">
            <button class="btn" style="justify-content:flex-start; text-align:right;" onclick="go('audit')">
              🛡️ <b>گزارش ممیزی و امنیت (Audit Logs)</b>
              <span style="font-size:11px; color:var(--text-3); display:block; margin-top:2px;">مشاهده تمام تغییرات ثبت‌شده توسط مدیران و چک‌لیست امنیت</span>
            </button>

            <button class="btn" style="justify-content:flex-start; text-align:right;" onclick="go('citizens')">
              👥 <b>مدیریت کاربران و نقش‌ها</b>
              <span style="font-size:11px; color:var(--text-3); display:block; margin-top:2px;">جستجو، فعال/غیرفعال‌سازی و مدیریت دسترسی کاربران</span>
            </button>

            <button class="btn" style="justify-content:flex-start; text-align:right;" onclick="go('dashboard')">
              📊 <b>داشبورد آماری و شاخص‌های کلیدی سامانه</b>
              <span style="font-size:11px; color:var(--text-3); display:block; margin-top:2px;">خلاصه آمار کاربران، صف‌های بررسی و وضعیت سرور</span>
            </button>
          </div>
        </div>
      </div>
    </div>
    `;
  }

  async function saveProfile(e) {
    if (e && e.preventDefault) e.preventDefault();
    const btn = document.getElementById('btnSaveProfile');
    const user = AdminApi.getUser() || {};
    if (!user.id) {
      toast('اطلاعات کاربری یافت نشد.');
      return;
    }
    if (btn) { btn.disabled = true; btn.textContent = 'در حال ذخیره‌سازی…'; }

    try {
      const payload = {
        firstName: (document.getElementById('set_first_name')?.value || '').trim(),
        lastName: (document.getElementById('set_last_name')?.value || '').trim(),
        phoneNumber: (document.getElementById('set_phone')?.value || '').trim(),
        email: (document.getElementById('set_email')?.value || '').trim(),
      };

      await AdminApi.patch('/api/admin/users/' + user.id, payload);
      await refreshMe();
      toast('مشخصات مدیر با موفقیت ذخیره شد.');
    } catch (err) {
      toast('خطا: ' + (err.message || 'خطا در ذخیره‌سازی'));
    } finally {
      if (btn) { btn.disabled = false; btn.textContent = '💾 ذخیره مشخصات مدیر'; }
    }
  }

  async function changePassword(e) {
    if (e && e.preventDefault) e.preventDefault();
    const btn = document.getElementById('btnChangePassword');
    const user = AdminApi.getUser() || {};
    const p1 = (document.getElementById('set_new_password')?.value || '').trim();
    const p2 = (document.getElementById('set_confirm_password')?.value || '').trim();

    if (!p1) {
      toast('لطفاً کلمه عبور جدید را وارد کنید.');
      return;
    }
    if (p1.length < 6) {
      toast('کلمه عبور باید حداقل ۶ نویسه باشد.');
      return;
    }
    if (p1 !== p2) {
      toast('کلمه عبور جدید با تکرار آن همخوانی ندارد.');
      return;
    }

    if (btn) { btn.disabled = true; btn.textContent = 'در حال تغییر رمز…'; }

    try {
      await AdminApi.patch('/api/admin/users/' + user.id, { password: p1 });
      toast('کلمه عبور با موفقیت به‌روزرسانی شد.');
      document.getElementById('set_new_password').value = '';
      document.getElementById('set_confirm_password').value = '';
    } catch (err) {
      toast('خطا: ' + (err.message || 'خطا در تغییر کلمه عبور'));
    } finally {
      if (btn) { btn.disabled = false; btn.textContent = '🔑 به‌روزرسانی کلمه عبور'; }
    }
  }

  async function checkServerHealth() {
    state.healthLoading = true;
    state.healthError = null;
    global.rerender();
    const t0 = performance.now();
    try {
      const [, summary] = await Promise.all([
        AdminApi.get('/api/health'),
        AdminApi.get('/api/admin/dashboard/summary', undefined, { cacheTtlMs: 15000 }).catch(() => null),
      ]);
      const t1 = performance.now();
      state.pingTime = Math.round(t1 - t0);
      state.healthStatus = true;
      if (summary?.server) state.serverInfo = summary.server;
      toast('سرور فعال و زمان پاسخ ' + state.pingTime + ' میلی‌ثانیه است.');
    } catch (e) {
      state.healthStatus = false;
      state.healthError = e.message || 'خطا در اتصال';
      toast('خطا در ارتباط با سرور: ' + state.healthError);
    } finally {
      state.healthLoading = false;
    }
    global.rerender();
  }

  function saveApiBase() {
    const val = (document.getElementById('set_api_base')?.value || '').trim();
    if (!val) {
      toast('آدرس API معتبر وارد کنید.');
      return;
    }
    AdminApi.setApiBase(val);
    AdminApi.clearCache();
    toast('آدرس API ذخیره شد.');
    checkServerHealth();
  }

  function resetApiBase() {
    localStorage.removeItem('parlink_admin_api');
    const { protocol, hostname } = window.location;
    AdminApi.setApiBase(`${protocol}//${hostname}/parlink_backend`);
    AdminApi.clearCache();
    toast('آدرس API به مقدار پیش‌فرض بازگشت.');
    checkServerHealth();
  }

  function clearClientCache() {
    if (AdminApi.clearCache) AdminApi.clearCache();
    sessionStorage.clear();
    toast('حافظه موقت و کش با موفقیت پاکسازی شد.');
    global.rerender();
  }

  function hardReset() {
    if (!confirm('آیا از خروج کامل و پاکسازی حافظه مرورگر اطمینان دارید؟')) return;
    localStorage.clear();
    sessionStorage.clear();
    window.location.reload();
  }

  async function refreshMe() {
    try {
      const data = await AdminApi.get('/api/admin/me');
      if (data.user) {
        AdminApi.setUser(data.user);
        toast('مشخصات مدیر به‌روز شد.');
        global.rerender();
        const user = data.user;
        const nameEl = document.getElementById('adminName');
        const metaEl = document.getElementById('adminMeta');
        const full = [user.firstName, user.lastName].filter(Boolean).join(' ') || 'مدیر';
        if (nameEl) nameEl.textContent = full;
        if (metaEl) metaEl.textContent = user.phoneNumber || 'admin';
      }
    } catch (e) {
      toast(e.message);
    }
  }

  // Initialize theme & density on script load
  applyTheme(getTheme());
  applyTableDensity(getTableDensity());
  if (getFontSize() === 'compact') document.documentElement.style.fontSize = '13px';
  if (getFontSize() === 'large') document.documentElement.style.fontSize = '15.5px';

  global.AdminSettings = {
    renderPage,
    refreshMe,
    setTab,
    setTheme,
    toggleQuickTheme,
    setFontSize,
    setTableDensity,
    setSoundEnabled,
    playChime,
    setDefaultPerPage,
    getPerPage: () => parseInt(getDefaultPerPage(), 10) || 20,
    saveProfile,
    changePassword,
    checkServerHealth,
    saveApiBase,
    resetApiBase,
    clearClientCache,
    hardReset,
  };
})(window);
