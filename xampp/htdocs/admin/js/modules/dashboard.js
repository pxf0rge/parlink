/* داشبورد ادمین — داده واقعی و مدیریت سریع رویدادها */
(function (global) {
  'use strict';

  const state = { data: null, loading: false, error: null };
  let clockTimer = null;

  function resolveUrl(path) {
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

  function isImg(path) {
    return path && /\.(jpe?g|png|webp|gif|bmp)$/i.test(path);
  }

  function getTehranParts() {
    try {
      const formatter = new Intl.DateTimeFormat('en-US', {
        timeZone: 'Asia/Tehran',
        hour12: false,
        hour: 'numeric',
        minute: 'numeric',
        second: 'numeric',
      });
      const parts = formatter.formatToParts(new Date());
      let h = 0, m = 0, s = 0;
      for (const p of parts) {
        if (p.type === 'hour') h = parseInt(p.value, 10);
        if (p.type === 'minute') m = parseInt(p.value, 10);
        if (p.type === 'second') s = parseInt(p.value, 10);
      }
      return { h, m, s };
    } catch (_) {
      const d = new Date();
      return { h: d.getHours(), m: d.getMinutes(), s: d.getSeconds() };
    }
  }

  function getTehranDateString() {
    try {
      return new Intl.DateTimeFormat('fa-IR', {
        timeZone: 'Asia/Tehran',
        weekday: 'long',
        year: 'numeric',
        month: 'long',
        day: 'numeric',
      }).format(new Date());
    } catch (_) {
      return 'امروز';
    }
  }

  function getTehranDigitalTime(h, m, s) {
    const pad = (n) => String(n).padStart(2, '0');
    const str = `${pad(h)}:${pad(m)}:${pad(s)}`;
    return AdminUI.toFa ? AdminUI.toFa(str) : str;
  }

  function getGreeting(h) {
    if (h >= 5 && h < 12) return 'صبح بخیر';
    if (h >= 12 && h < 15) return 'ظهر بخیر';
    if (h >= 15 && h < 19) return 'عصر بخیر';
    return 'شب بخیر';
  }

  function formatUptime(sec) {
    if (!sec || sec <= 0) return 'آنلاین و پایدار';
    const days = Math.floor(sec / 86400);
    const hours = Math.floor((sec % 86400) / 3600);
    const mins = Math.floor((sec % 3600) / 60);
    const parts = [];
    if (days > 0) parts.push(`${AdminUI.toFa(days)} روز`);
    if (hours > 0) parts.push(`${AdminUI.toFa(hours)} ساعت`);
    if (parts.length === 0 && mins > 0) parts.push(`${AdminUI.toFa(mins)} دقیقه`);
    return parts.join(' و ') || 'کمتر از ۱ ساعت';
  }

  function startClockTimer() {
    if (clockTimer) clearInterval(clockTimer);
    updateClockHands();
    clockTimer = setInterval(updateClockHands, 1000);
  }

  function updateClockHands() {
    const hourHand = document.getElementById('clockHourHand');
    const minHand = document.getElementById('clockMinHand');
    const secHand = document.getElementById('clockSecHand');
    const digitalEl = document.getElementById('tehranDigitalClock');
    if (!hourHand || !minHand || !secHand) return;

    const { h, m, s } = getTehranParts();
    const secDeg = s * 6;
    const minDeg = (m + s / 60) * 6;
    const hourDeg = ((h % 12) + m / 60 + s / 3600) * 30;

    secHand.setAttribute('transform', `rotate(${secDeg} 50 50)`);
    minHand.setAttribute('transform', `rotate(${minDeg} 50 50)`);
    hourHand.setAttribute('transform', `rotate(${hourDeg} 50 50)`);

    if (digitalEl) {
      digitalEl.textContent = getTehranDigitalTime(h, m, s);
    }
  }

  let inFlightLoad = null;

  async function load(rerender, force) {
    if (inFlightLoad && !force) return inFlightLoad;
    state.loading = true;
    state.error = null;
    if (rerender && !state.data) global.rerender();
    inFlightLoad = (async () => {
      try {
        state.data = await AdminApi.get('/api/admin/dashboard/summary', undefined, {
          cacheTtlMs: 30000,
          force: !!force,
        });
      } catch (e) {
        state.error = e.message || 'بارگذاری داشبورد ناموفق بود';
        if (!state.data) state.data = null;
      } finally {
        state.loading = false;
        inFlightLoad = null;
      }
      if (rerender !== false) global.rerender();
    })();
    return inFlightLoad;
  }

  function metricCard(ico, bg, color, value, label) {
    return `<div class="stat-card">
      <span class="stat-ico" style="background:${bg};color:${color}">${ico}</span>
      <div><b>${AdminUI.toFa(value)}</b><span>${label}</span></div>
    </div>`;
  }

  function typeIcon(type) {
    return ({
      suggestion: '💡',
      media: '📰',
      support: '🎧',
      law_game: '🎮',
      interview: '🎙️',
      meeting: '📅',
      rep_post: '📌',
      virtual_session: '🎥',
      sharaf_record: '🏅',
      sharaf_packet: '⚖️',
      sharaf_workspace: '💬',
    })[type] || '•';
  }

  function sharafQueuePill(label, count, route, cls) {
    return `
      <button type="button" class="btn btn-sm" style="display:inline-flex;align-items:center;gap:6px"
        onclick="go('${AdminUI.esc(route)}')">
        <span>${AdminUI.esc(label)}</span>
        <span class="chip ${count > 0 ? cls : 'chip-neutral'}" style="padding:2px 8px;font-size:11px">${AdminUI.toFa(count)}</span>
      </button>
    `;
  }

  function renderPage() {
    if (!AdminApi.getToken()) {
      return AdminUI.emptyBlock('ورود لازم است', 'برای مشاهده داشبورد وارد شوید.');
    }
    if (state.loading && !state.data) {
      return AdminUI.loadingBlock('در حال دریافت آمار واقعی…');
    }
    if (state.error && !state.data) {
      return AdminUI.errorBlock(state.error, 'AdminDashboard.reload');
    }
    if (!state.data) {
      return `<div class="empty"><b>آماده بارگذاری</b>
        <div style="margin-top:12px"><button class="btn btn-primary" onclick="AdminDashboard.reload()">بارگذاری داشبورد</button></div></div>`;
    }

    const c = state.data.counts || {};
    const q = state.data.queues || {};
    const lg = state.data.lawGame || {};
    const sh = state.data.sharaf || {};
    const recent = state.data.recent || [];
    const roadmap = state.data.roadmap || [];
    const srv = state.data.server || {};

    // System Metrics
    const ram = srv.ram || { percent: 0, usedMb: 0, totalMb: 0 };
    const cpu = srv.cpu || { percent: 0, cores: 1, load1: 0 };
    const uptimeText = formatUptime(srv.uptimeSec || 0);

    const ramColor = ram.percent > 85 ? 'var(--error, #E53935)' : (ram.percent > 70 ? 'var(--amber, #E8A317)' : 'var(--success, #2E9E5B)');
    const cpuColor = cpu.percent > 85 ? 'var(--error, #E53935)' : (cpu.percent > 65 ? 'var(--amber, #E8A317)' : 'var(--primary, #00A898)');
    
    const ramUsedText = ram.totalMb >= 1024 ? `${(ram.usedMb / 1024).toFixed(1)} GB` : `${ram.usedMb} MB`;
    const ramTotalText = ram.totalMb >= 1024 ? `${(ram.totalMb / 1024).toFixed(1)} GB` : `${ram.totalMb} MB`;

    // Time & Greeting
    const { h, m, s } = getTehranParts();
    const greeting = getGreeting(h);
    const dateStr = getTehranDateString();
    const adminUser = AdminApi.getUser ? AdminApi.getUser() : null;
    const adminName = (adminUser?.fullName || adminUser?.name || document.getElementById('adminName')?.textContent || 'مدیر گرامی').trim();

    const secDeg = s * 6;
    const minDeg = (m + s / 60) * 6;
    const hourDeg = ((h % 12) + m / 60 + s / 3600) * 30;

    // Trigger timer after DOM paints
    setTimeout(startClockTimer, 60);

    return `
    <div class="toolbar" style="margin-bottom:14px">
      <span class="chip chip-teal">داده‌های زنده از پایگاه</span>
      <span class="spacer" style="flex:1"></span>
      <button class="btn btn-sm" onclick="AdminDashboard.reload()">بازنشانی</button>
    </div>

    <div class="stats">
      ${metricCard('👥', 'var(--bg-accent)', 'var(--primary-dark)', c.citizens ?? 0, 'شهروندان')}
      ${metricCard('👔', 'var(--info-bg)', 'var(--info)', c.representativesCatalog ?? 0, 'کاتالوگ نمایندگان')}
      ${metricCard('💡', 'var(--amber-bg)', 'var(--amber)', c.suggestions ?? 0, 'پیشنهادها')}
      ${metricCard('📰', 'var(--purple-bg)', 'var(--purple)', q.mediaPending ?? 0, 'رسانه در انتظار تأیید')}
    </div>

    <div class="stats" style="margin-top:12px">
      ${metricCard('🎧', 'var(--success-bg)', '#2E7D4F', q.supportOpen ?? 0, 'پشتیبانی باز')}
      ${metricCard('⚖️', 'var(--info-bg)', 'var(--info)', c.laws ?? 0, 'قوانین')}
      ${metricCard('🎯', 'var(--purple-bg)', 'var(--purple)', c.lawGameQuestions ?? 0, 'سؤالات بازی')}
      ${metricCard('⚡', 'var(--amber-bg)', 'var(--amber)', lg.attempts ?? 0, 'تلاش‌های بازی')}
    </div>

    <div class="panel" style="margin-top:16px">
      <div class="panel-head">
        <b>🏅 نبض شبکه پارلینک شرف و صف‌های داوری</b>
        <span class="spacer"></span>
        <span class="chip chip-teal">${AdminUI.toFa(sh.activeIssues ?? 0)} مسئله فعال · ${AdminUI.toFa(sh.openInvitations ?? 0)} فراخوان باز</span>
      </div>
      <div class="panel-body">
        <div class="stats" style="margin-bottom:12px">
          <div class="stat-card" style="cursor:pointer" onclick="go('sharaf-members')">
            <span class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark)">🧑‍🎓</span>
            <div><b>${AdminUI.toFa(sh.membersTotal ?? 0)}</b><span>اعضای شبکه شرف</span></div>
          </div>
          <div class="stat-card" style="cursor:pointer" onclick="go('sharaf-submissions')">
            <span class="stat-ico" style="background:${(sh.pendingReviewTotal ?? 0) > 0 ? 'var(--amber-bg)' : 'var(--bg)'};color:${(sh.pendingReviewTotal ?? 0) > 0 ? 'var(--amber)' : 'var(--text-2)'}">📄</span>
            <div><b>${AdminUI.toFa(sh.pendingReviewTotal ?? 0)}</b><span>ارسال‌های منتظر داوری</span></div>
          </div>
          <div class="stat-card" style="cursor:pointer" onclick="go('sharaf-parliament')">
            <span class="stat-ico" style="background:var(--info-bg);color:var(--info)">⚖️</span>
            <div><b>${AdminUI.toFa(sh.parliamentPackets ?? 0)}</b><span>بسته‌های مجلس (${AdminUI.toFa(sh.incorporatedPackets ?? 0)} لحاظ‌شده)</span></div>
          </div>
          <div class="stat-card" style="cursor:pointer" onclick="go('sharaf-content')">
            <span class="stat-ico" style="background:var(--success-bg);color:var(--success)">💬</span>
            <div><b>${AdminUI.toFa(sh.workspaceMessages ?? 0)}</b><span>پیام‌های میز کار (${AdminUI.toFa(sh.activeEvents ?? 0)} نشست فعال)</span></div>
          </div>
        </div>
        <div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center">
          ${sharafQueuePill('پژوهش‌ها و گزارش‌های منتظر داوری', q.sharafRecordsPending ?? 0, 'sharaf-submissions', 'chip-amber')}
          ${sharafQueuePill('پاسخ دانشجو / دانش‌آموز منتظر بررسی', q.sharafStudentPending ?? 0, 'sharaf-student-tasks', 'chip-amber')}
          ${sharafQueuePill('درخواست همکاری کارگروه', q.sharafCollabsPending ?? 0, 'sharaf-issues', 'chip-blue')}
          ${sharafQueuePill('تأییدشده / آماده بسته مجلس', sh.approvedRecords ?? 0, 'sharaf-parliament', 'chip-teal')}
        </div>
      </div>
    </div>

    <div class="grid-2" style="margin-top:16px;align-items:start">
      <!-- باکس اختصاصی وضعیت سامانه، ساعت آنالوگ و مشخصات سرور -->
      <div class="panel" style="overflow:hidden">
        <div class="panel-head">
          <div style="display:flex;align-items:center;gap:8px">
            <span style="font-size:18px">🕒</span>
            <b>میزکار و سلامت سامانه</b>
          </div>
          <span class="spacer"></span>
          <span class="chip chip-teal" style="font-size:11.5px;padding:3px 10px;display:inline-flex;align-items:center;gap:6px">
            <span style="width:7px;height:7px;border-radius:50%;background:#10B981;display:inline-block"></span>
            تهران +03:30
          </span>
        </div>
        <div class="panel-body" style="padding:16px 18px">
          <!-- ردیف بالا: خوش‌آمدگویی + ساعت آنالوگ عقربه‌ای زنده -->
          <div style="display:flex;align-items:center;justify-content:space-between;gap:16px;padding-bottom:16px;border-bottom:1px solid var(--border)">
            <div style="flex:1;min-width:0">
              <div style="font-size:12px;font-weight:700;color:var(--primary-dark);margin-bottom:4px;display:flex;align-items:center;gap:6px">
                <span>🗓️</span>
                <span>${AdminUI.esc(dateStr)}</span>
              </div>
              <h3 style="margin:0 0 6px;font-size:16px;color:var(--text);font-weight:800;line-height:1.4">
                ${AdminUI.esc(greeting)}، ${AdminUI.esc(adminName)} 👋
              </h3>
              <p style="margin:0;font-size:12px;color:var(--text-2);line-height:1.6">
                به پنل مدیریت پارلینک خوش آمدید · سرویس‌های سامانه آنلاین و پایدار است.
              </p>
              <div style="margin-top:8px;display:inline-flex;align-items:center;gap:6px;background:var(--bg);padding:4px 10px;border-radius:8px;border:1px solid var(--border)">
                <span style="font-size:11px;color:var(--text-3)">ساعت زنده:</span>
                <b id="tehranDigitalClock" dir="ltr" style="font-size:13px;color:var(--text);letter-spacing:0.5px">${getTehranDigitalTime(h, m, s)}</b>
              </div>
            </div>

            <!-- ساعت عقربه‌ای زنده تهران (SVG Analog Clock) -->
            <div style="flex-shrink:0;text-align:center" title="ساعت عقربه‌ای زنده به وقت تهران">
              <svg id="tehranAnalogClock" viewBox="0 0 100 100" style="width:96px;height:96px;display:block;filter:drop-shadow(0 2px 5px rgba(0,0,0,0.06))">
                <circle cx="50" cy="50" r="47" fill="var(--surface,#fff)" stroke="var(--border,#dde3e6)" stroke-width="2.5" />
                <circle cx="50" cy="50" r="43" fill="var(--bg,#f5f8f8)" />
                <!-- 12 Ticks -->
                <line x1="50" y1="9" x2="50" y2="15" stroke="var(--text,#1a1a1a)" stroke-width="2.5" stroke-linecap="round"/>
                <line x1="91" y1="50" x2="85" y2="50" stroke="var(--text,#1a1a1a)" stroke-width="2.5" stroke-linecap="round"/>
                <line x1="50" y1="91" x2="50" y2="85" stroke="var(--text,#1a1a1a)" stroke-width="2.5" stroke-linecap="round"/>
                <line x1="9" y1="50" x2="15" y2="50" stroke="var(--text,#1a1a1a)" stroke-width="2.5" stroke-linecap="round"/>
                <line x1="71.5" y1="12.7" x2="68.5" y2="17.9" stroke="var(--text-3,#8a939c)" stroke-width="1.2" stroke-linecap="round"/>
                <line x1="87.3" y1="28.5" x2="82.1" y2="31.5" stroke="var(--text-3,#8a939c)" stroke-width="1.2" stroke-linecap="round"/>
                <line x1="87.3" y1="71.5" x2="82.1" y2="68.5" stroke="var(--text-3,#8a939c)" stroke-width="1.2" stroke-linecap="round"/>
                <line x1="71.5" y1="87.3" x2="68.5" y2="82.1" stroke="var(--text-3,#8a939c)" stroke-width="1.2" stroke-linecap="round"/>
                <line x1="28.5" y1="87.3" x2="31.5" y2="82.1" stroke="var(--text-3,#8a939c)" stroke-width="1.2" stroke-linecap="round"/>
                <line x1="12.7" y1="71.5" x2="17.9" y2="68.5" stroke="var(--text-3,#8a939c)" stroke-width="1.2" stroke-linecap="round"/>
                <line x1="12.7" y1="28.5" x2="17.9" y2="31.5" stroke="var(--text-3,#8a939c)" stroke-width="1.2" stroke-linecap="round"/>
                <line x1="28.5" y1="12.7" x2="31.5" y2="17.9" stroke="var(--text-3,#8a939c)" stroke-width="1.2" stroke-linecap="round"/>
                <!-- Hands -->
                <line id="clockHourHand" x1="50" y1="50" x2="50" y2="28" stroke="var(--text,#1a1a1a)" stroke-width="3" stroke-linecap="round" transform="rotate(${hourDeg} 50 50)" />
                <line id="clockMinHand" x1="50" y1="50" x2="50" y2="19" stroke="var(--primary-dark,#008f82)" stroke-width="2.2" stroke-linecap="round" transform="rotate(${minDeg} 50 50)" />
                <line id="clockSecHand" x1="50" y1="56" x2="50" y2="15" stroke="#E53935" stroke-width="1.2" stroke-linecap="round" transform="rotate(${secDeg} 50 50)" />
                <circle cx="50" cy="50" r="3.2" fill="#E53935" />
                <circle cx="50" cy="50" r="1.3" fill="#fff" />
              </svg>
            </div>
          </div>

          <!-- ردیف پایین: وضعیت سخت‌افزاری سرور (رم و سی‌پی‌یو) -->
          <div style="display:grid;grid-template-columns:1fr 1fr;gap:12px;margin-top:14px">
            <!-- کارت حافظه رم -->
            <div style="background:var(--bg);border-radius:12px;padding:12px 14px;border:1px solid var(--border)">
              <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:6px">
                <span style="font-size:12px;font-weight:700;color:var(--text);display:inline-flex;align-items:center;gap:5px">
                  <span>🧠</span>
                  <span>حافظه رم (RAM)</span>
                </span>
                <b style="font-size:13px;color:${ramColor}">${AdminUI.toFa(Math.round(ram.percent))}%</b>
              </div>
              <div style="height:7px;background:var(--border);border-radius:4px;overflow:hidden;margin-bottom:6px">
                <div style="width:${Math.min(100, Math.max(3, ram.percent))}%;height:100%;background:${ramColor};border-radius:4px;transition:width .4s ease"></div>
              </div>
              <div style="display:flex;justify-content:space-between;font-size:11px;color:var(--text-3)">
                <span>مصرف: ${AdminUI.toFa(ramUsedText)}</span>
                <span>کل: ${AdminUI.toFa(ramTotalText)}</span>
              </div>
            </div>

            <!-- کارت پردازنده سی‌پی‌یو -->
            <div style="background:var(--bg);border-radius:12px;padding:12px 14px;border:1px solid var(--border)">
              <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:6px">
                <span style="font-size:12px;font-weight:700;color:var(--text);display:inline-flex;align-items:center;gap:5px">
                  <span>⚙️</span>
                  <span>پردازنده (CPU)</span>
                </span>
                <b style="font-size:13px;color:${cpuColor}">${AdminUI.toFa(Math.round(cpu.percent))}%</b>
              </div>
              <div style="height:7px;background:var(--border);border-radius:4px;overflow:hidden;margin-bottom:6px">
                <div style="width:${Math.min(100, Math.max(3, cpu.percent))}%;height:100%;background:${cpuColor};border-radius:4px;transition:width .4s ease"></div>
              </div>
              <div style="display:flex;justify-content:space-between;font-size:11px;color:var(--text-3)">
                <span>بار ۱ دقیقه: ${AdminUI.toFa(cpu.load1)}</span>
                <span>${AdminUI.toFa(cpu.cores)} هسته</span>
              </div>
            </div>
          </div>

          <!-- نوار اطلاعات زیرین سرور -->
          <div style="margin-top:12px;padding-top:10px;border-top:1px dashed var(--border);display:flex;align-items:center;justify-content:space-between;font-size:11.5px;color:var(--text-3)">
            <span style="display:inline-flex;align-items:center;gap:5px">
              <span style="width:6px;height:6px;border-radius:50%;background:#10B981;display:inline-block"></span>
              آپتایم سرور: ${AdminUI.esc(uptimeText)}
            </span>
            <span>موتور PHP ${AdminUI.esc(srv.phpVersion || '8.2')}</span>
          </div>
        </div>
      </div>

      <div class="panel">
        <div class="panel-head"><b>بازی قوانین</b><span class="spacer"></span>
          <button class="btn btn-sm btn-primary" onclick="go('law-game')">مدیریت</button>
        </div>
        <div class="panel-body">
          <div style="display:grid;grid-template-columns:repeat(2,1fr);gap:12px">
            <div style="background:var(--bg);border-radius:12px;padding:12px;text-align:center">
              <b style="display:block;font-size:20px;color:var(--primary-dark)">${AdminUI.toFa(lg.categories ?? 0)}</b>
              <span style="font-size:12px;color:var(--text-3)">دنیا</span>
            </div>
            <div style="background:var(--bg);border-radius:12px;padding:12px;text-align:center">
              <b style="display:block;font-size:20px;color:var(--primary-dark)">${AdminUI.toFa(lg.completed ?? 0)}</b>
              <span style="font-size:12px;color:var(--text-3)">اتمام تلاش</span>
            </div>
            <div style="background:var(--bg);border-radius:12px;padding:12px;text-align:center">
              <b style="display:block;font-size:20px;color:var(--amber)">${AdminUI.toFa(lg.avgCombo ?? 0)}</b>
              <span style="font-size:12px;color:var(--text-3)">میانگین Combo</span>
            </div>
            <div style="background:var(--bg);border-radius:12px;padding:12px;text-align:center">
              <b style="display:block;font-size:20px;color:var(--purple)">${AdminUI.toFa(c.lawGameQuestions ?? 0)}</b>
              <span style="font-size:12px;color:var(--text-3)">سؤال</span>
            </div>
          </div>
        </div>
      </div>
    </div>

    <div class="grid-2" style="margin-top:16px;align-items:start">
      <div class="panel">
        <div class="panel-head"><b>فعالیت اخیر</b><span class="spacer"></span>
          <span class="chip chip-blue">زنده</span>
        </div>
        <div class="panel-body" style="padding-top:8px">
          ${recent.length === 0
            ? AdminUI.emptyBlock('فعلاً رویدادی نیست', 'با استفاده کاربران اینجا پر می‌شود.')
            : `<ul class="feed" style="list-style:none;padding:0;margin:0">${recent.map((r) => `
                <li class="feed-item-actionable" style="padding:10px 14px;border-radius:12px;margin-bottom:8px;background:var(--bg);border:1px solid var(--border);transition:all 0.18s ease;display:flex;align-items:center;justify-content:space-between;gap:12px" onmouseover="this.style.borderColor='var(--primary)';this.style.background='var(--bg-accent)'" onmouseout="this.style.borderColor='var(--border)';this.style.background='var(--bg)'">
                  <div style="display:flex;align-items:center;gap:12px;min-width:0;flex:1;cursor:pointer" onclick="AdminDashboard.openActivityDetail('${AdminUI.esc(r.type)}', '${AdminUI.esc(String(r.id ?? ''))}', '${AdminUI.esc(r.route || '')}')" title="مشاهده و مدیریت درخواست">
                    <span class="dot" style="background:var(--bg-accent);color:var(--primary-dark);flex-shrink:0;width:36px;height:36px;display:inline-flex;align-items:center;justify-content:center;border-radius:10px;font-size:16px">${typeIcon(r.type)}</span>
                    <div style="min-width:0;flex:1">
                      <b style="font-size:13.5px;color:var(--text);display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${AdminUI.esc(r.title)}</b>
                      <span style="font-size:11.5px;color:var(--text-3);display:block;margin-top:3px">${AdminUI.esc(r.meta)} · ${AdminUI.esc(r.at)}</span>
                    </div>
                  </div>
                  <button type="button" class="btn btn-sm btn-outline activity-view-btn" onclick="event.stopPropagation(); AdminDashboard.openActivityDetail('${AdminUI.esc(r.type)}', '${AdminUI.esc(String(r.id ?? ''))}', '${AdminUI.esc(r.route || '')}')" style="flex-shrink:0;font-weight:600;font-size:12px;padding:6px 14px;border-radius:8px;background:var(--surface,#fff);border:1.5px solid var(--border,#dde3e6);color:var(--text,#1a1a1a);cursor:pointer;display:inline-flex;align-items:center;gap:5px" onmouseover="this.style.borderColor='var(--primary)';this.style.color='var(--primary)'" onmouseout="this.style.borderColor='var(--border,#dde3e6)';this.style.color='var(--text,#1a1a1a)'">
                    <span>👁️</span>
                    <span>مشاهده</span>
                  </button>
                </li>`).join('')}</ul>`}
        </div>
      </div>

      <div class="panel">
        <div class="panel-head"><b>نقشه ماژول‌های ادمین</b></div>
        <div class="panel-body">
          <table class="tbl">
            <thead><tr><th>ماژول</th><th>فاز</th><th>وضعیت</th></tr></thead>
            <tbody>
              ${roadmap.map((m) => `
                <tr style="cursor:pointer" onclick="go('${AdminUI.esc(m.id)}')">
                  <td><b>${AdminUI.esc(m.label)}</b></td>
                  <td style="color:var(--text-2)">${AdminUI.toFa(m.phase)}</td>
                  <td>${m.ready
                    ? '<span class="chip chip-green">فعال</span>'
                    : '<span class="chip chip-neutral">به‌زودی</span>'}</td>
                </tr>`).join('')}
            </tbody>
          </table>
        </div>
      </div>
    </div>`;
  }

  // -------------------------------------------------------------
  // باز کردن جزئیات کامل و عملیات سریع تأیید/رد بر اساس نوع فعالیت
  // -------------------------------------------------------------
  async function openActivityDetail(type, id, routeHint) {
    if (type === 'sharaf_record' || type === 'sharaf_packet' || type === 'sharaf_workspace') {
      const targetRoute = routeHint || (type === 'sharaf_packet' ? 'sharaf-parliament' : (type === 'sharaf_workspace' ? 'sharaf-content' : 'sharaf-submissions'));
      if (typeof global.go === 'function') global.go(targetRoute);
      return;
    }
    if (!id || id === '0') {
      handleActivityClick(type, 0);
      return;
    }
    document.getElementById('modal')?.classList.add('wide');
    openModal(AdminUI.loadingBlock('در حال دریافت مشخصات کامل و مدارک درخواست…'));

    try {
      if (type === 'media') {
        await openMediaDetail(id);
      } else if (type === 'suggestion') {
        await openSuggestionDetail(id);
      } else if (type === 'support') {
        await openSupportDetail(id);
      } else if (type === 'meeting') {
        await openMeetingDetail(id);
      } else if (type === 'interview') {
        await openInterviewDetail(id);
      } else if (type === 'virtual_session') {
        await openVirtualSessionDetail(id);
      } else if (type === 'rep_post') {
        await openRepPostDetail(id);
      } else if (type === 'law_game') {
        await openLawGameDetail(id);
      } else {
        handleActivityClick(type, id);
      }
    } catch (err) {
      openModal(`
        <div class="modal-head"><b>خطا در دریافت مشخصات</b><button class="x" onclick="closeModal()">×</button></div>
        <div class="modal-body">
          <div style="color:var(--error);line-height:1.7">${AdminUI.esc(err.message || 'دریافت مشخصات ناموفق بود')}</div>
        </div>
        <div class="modal-foot">
          <button class="btn" onclick="closeModal()">بستن</button>
        </div>
      `);
    }
  }

  // 1. نوع رسانه
  async function openMediaDetail(id) {
    const res = await AdminApi.get('/api/admin/media/' + id);
    const m = res.media;
    const logoUrl = resolveUrl(m.logoPath);
    const licUrl = resolveUrl(m.licensePath);
    const isLicImg = isImg(m.licensePath);

    openModal(`
      <div class="modal-head">
        <b>بررسی درخواست ثبت‌نام رسانه: ${AdminUI.esc(m.name)}</b>
        <button class="x" onclick="closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div style="display:flex;align-items:center;justify-content:space-between;gap:12px;margin-bottom:14px;padding:10px 14px;border-radius:10px;background:var(--bg)">
          <div style="display:flex;align-items:center;gap:10px">
            ${logoUrl ? `<img src="${AdminUI.esc(logoUrl)}" alt="لوگو" style="width:48px;height:48px;border-radius:10px;object-fit:cover;border:1px solid var(--border)">` : `<span style="width:48px;height:48px;border-radius:10px;background:var(--bg-accent);display:inline-flex;align-items:center;justify-content:center;font-size:22px">📰</span>`}
            <div>
              <b style="font-size:15px;display:block">${AdminUI.esc(m.name)}</b>
              <span style="font-size:12px;color:var(--text-3)">تاریخ ثبت درخواست: ${AdminUI.esc(m.createdAt || '—')}</span>
            </div>
          </div>
          <div>${AdminUI.chip(m.verificationStatus)}</div>
        </div>

        ${m.statusNote ? `
          <div style="margin-bottom:14px;padding:10px 14px;border-radius:10px;background:${m.verificationStatus === 'rejected' ? 'rgba(239,68,68,0.1)' : 'var(--bg-accent)'};border:1px solid ${m.verificationStatus === 'rejected' ? 'rgba(239,68,68,0.3)' : 'var(--border)'};color:${m.verificationStatus === 'rejected' ? '#dc2626' : 'var(--text)'}">
            <b style="font-size:12px;display:block;margin-bottom:4px">${m.verificationStatus === 'rejected' ? 'علت رد درخواست:' : 'یادداشت وضعیت / موارد اصلاحی:'}</b>
            <div style="font-size:13px;line-height:1.6">${AdminUI.esc(m.statusNote)}</div>
          </div>
        ` : ''}

        <dl class="kv">
          <dt>نوع رسانه</dt><dd>${AdminUI.esc(m.mediaType || '—')}</dd>
          <dt>مدیر مسئول</dt><dd>${AdminUI.esc(m.responsibleName || '—')}</dd>
          <dt>صاحب امتیاز / نماینده</dt><dd>${AdminUI.esc(m.ownerName || '—')} ${m.ownerPhone ? `<span dir="ltr">(${AdminUI.esc(m.ownerPhone)})</span>` : ''}</dd>
          <dt>استان و شهر</dt><dd>${AdminUI.esc([m.province, m.city].filter(Boolean).join(' · ') || '—')}</dd>
          <dt>شماره پروانه</dt><dd>${AdminUI.esc(m.licenseNumber || '—')}</dd>
          <dt>مرجع صادرکننده</dt><dd>${AdminUI.esc(m.licenseIssuer || '—')}</dd>
          <dt>تاریخ اعتبار پروانه</dt><dd>${AdminUI.esc(m.licenseExpiry || '—')}</dd>
          <dt>توضیحات و معرفی رسانه</dt><dd>${AdminUI.esc(m.description || '—')}</dd>
        </dl>

        <div style="margin-top:16px">
          <b style="display:block;margin-bottom:8px;font-size:13px">مدارک و تصویر پروانه بارگذاری‌شده:</b>
          ${licUrl ? `
            <div style="background:var(--bg);padding:12px;border-radius:12px;border:1px solid var(--border)">
              ${isLicImg ? `
                <div style="text-align:center;margin-bottom:10px">
                  <a href="${AdminUI.esc(licUrl)}" target="_blank" rel="noopener" title="کلیک جهت مشاهده در اندازه واقعی">
                    <img src="${AdminUI.esc(licUrl)}" alt="تصویر پروانه" style="max-height:220px;max-width:100%;border-radius:8px;border:1px solid var(--border);object-fit:contain;background:#fff;cursor:zoom-in">
                  </a>
                </div>
              ` : ''}
              <div style="display:flex;gap:8px;flex-wrap:wrap">
                <a href="${AdminUI.esc(licUrl)}" target="_blank" rel="noopener" class="btn btn-sm btn-outline">
                  🔍 ${isLicImg ? 'مشاهده تصویر در اندازه واقعی' : 'مشاهده فایل پروانه'}
                </a>
                <a href="${AdminUI.esc(licUrl)}" download target="_blank" class="btn btn-sm">
                  ⬇️ دانلود فایل پروانه
                </a>
              </div>
            </div>
          ` : `<div style="color:var(--text-3);font-size:12px;padding:8px 12px;background:var(--bg);border-radius:8px">مدرکی بارگذاری نشده است.</div>`}
        </div>
      </div>
      <div class="modal-foot" style="flex-wrap:wrap;gap:8px">
        ${m.verificationStatus !== 'approved' ? `<button class="btn btn-primary" onclick="AdminDashboard.approveMedia(${m.id})">✅ تأیید رسانه</button>` : ''}
        <button class="btn btn-ghost-danger" onclick="AdminDashboard.rejectMedia(${m.id})">❌ رد درخواست</button>
        <button class="btn btn-outline" onclick="AdminDashboard.requestMediaChanges(${m.id})">⚠️ اعلام نیاز به اصلاح</button>
        <button class="btn" onclick="closeModal()">بستن</button>
        <button class="btn btn-sm btn-ghost" style="margin-right:auto" onclick="closeModal();go('media')">مشاهده در بخش رسانه‌ها ›</button>
      </div>
    `);
  }

  // 2. نوع پیشنهاد
  async function openSuggestionDetail(id) {
    const res = await AdminApi.get('/api/admin/suggestions/' + id);
    const s = res.suggestion || res;
    const domains = (s.relatedDomains || []).map(d => AdminUI.esc(d)).join('، ') || '—';

    openModal(`
      <div class="modal-head">
        <b>بررسی پیشنهاد #${AdminUI.toFa(s.id)}</b>
        <button class="x" onclick="closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:12px;padding:8px 12px;border-radius:8px;background:var(--bg)">
          <h3 style="margin:0;font-size:15px;line-height:1.5">${AdminUI.esc(s.title)}</h3>
          <div>${AdminUI.chip(s.status)}</div>
        </div>
        <dl class="kv">
          <dt>نویسنده پیشنهاد</dt><dd>${AdminUI.esc(s.authorName || '—')} ${s.authorPhone ? `<span dir="ltr">(${AdminUI.esc(s.authorPhone)})</span>` : ''}</dd>
          <dt>نوع پیشنهاد</dt><dd>${AdminUI.esc(s.type || '—')}</dd>
          <dt>محدوده مکانی</dt><dd>${AdminUI.esc(s.scope || '—')}${s.cityName ? ' · ' + AdminUI.esc(s.cityName) : ''}</dd>
          <dt>حوزه‌های مرتبط</dt><dd>${domains}</dd>
          <dt>حمایت / بازخورد</dt><dd><b>${AdminUI.toFa(s.supportCount || 0)}</b> حمایت · <b>${AdminUI.toFa(s.notUsefulCount || 0)}</b> غیرمفید</dd>
          <dt>انتشار در شبکه مردم</dt><dd>${s.publishToPeopleNetwork ? 'بله' : 'خیر'}</dd>
          <dt>تاریخ ثبت</dt><dd>${AdminUI.esc(s.createdAt || '—')}</dd>
        </dl>
        <div style="margin-top:14px">
          <b style="display:block;margin-bottom:6px;font-size:13px">متن کامل پیشنهاد:</b>
          <div style="white-space:pre-wrap;line-height:1.75;background:var(--bg);padding:12px 14px;border-radius:10px;border:1px solid var(--border);font-size:13px">
            ${AdminUI.esc(s.description || '—')}
          </div>
        </div>
      </div>
      <div class="modal-foot" style="flex-wrap:wrap;gap:8px">
        ${s.status !== 'published' && s.status !== 'approved' ? `<button class="btn btn-primary" onclick="AdminDashboard.approveSuggestion(${s.id})">✅ تأیید و انتشار عمومی</button>` : ''}
        ${s.status !== 'under_review' ? `<button class="btn btn-outline" onclick="AdminDashboard.setSuggestionUnderReview(${s.id})">🔍 در حال بررسی</button>` : ''}
        ${s.status !== 'rejected' ? `<button class="btn btn-ghost-danger" onclick="AdminDashboard.rejectSuggestion(${s.id})">❌ رد پیشنهاد</button>` : ''}
        <button class="btn" onclick="closeModal()">بستن</button>
        <button class="btn btn-sm btn-ghost" style="margin-right:auto" onclick="closeModal();go('suggestions')">مشاهده در بخش پیشنهادها ›</button>
      </div>
    `);
  }

  // 3. نوع پشتیبانی
  async function openSupportDetail(id) {
    const res = await AdminApi.get('/api/admin/support/requests/' + id);
    const r = res.request;
    const fd = r.formData || {};
    const fdKeys = Object.keys(fd);

    openModal(`
      <div class="modal-head">
        <b>درخواست پشتیبانی و اسکان #${AdminUI.esc(r.trackingCode || r.id)}</b>
        <button class="x" onclick="closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:12px;padding:8px 12px;border-radius:8px;background:var(--bg)">
          <div><b>کد پیگیری:</b> <span dir="ltr">${AdminUI.esc(r.trackingCode || '—')}</span></div>
          <div>${AdminUI.chip(r.status)}</div>
        </div>
        <dl class="kv">
          <dt>نام متقاضی</dt><dd>${AdminUI.esc(r.userName || '—')} ${r.phone ? `<span dir="ltr">(${AdminUI.esc(r.phone)})</span>` : ''}</dd>
          <dt>دسته درخواست</dt><dd><b>${AdminUI.esc(r.category || '—')}</b></dd>
          <dt>تعداد نفرات</dt><dd>${AdminUI.toFa(r.peopleCount || 1)} نفر</dd>
          <dt>منبع درخواستی</dt><dd>${AdminUI.esc(r.resourceTitle || '—')}${r.resourceCity ? ' · ' + AdminUI.esc(r.resourceCity) : ''}</dd>
          <dt>تاریخ ثبت</dt><dd>${AdminUI.esc(r.createdAt || '—')}</dd>
          ${r.adminNote ? `<dt>دستور / یادداشت ادمین</dt><dd style="color:var(--primary-dark)">${AdminUI.esc(r.adminNote)}</dd>` : ''}
          ${r.repNote ? `<dt>پاسخ دفتر نماینده</dt><dd style="color:var(--info)">${AdminUI.esc(r.repNote)}</dd>` : ''}
        </dl>

        ${fdKeys.length > 0 ? `
          <div style="margin-top:16px">
            <b style="display:block;margin-bottom:8px;font-size:13px">مشخصات و مدارک ارسالی متقاضی:</b>
            <div style="background:var(--bg);padding:12px;border-radius:10px;border:1px solid var(--border)">
              <dl class="kv" style="margin:0">
                ${fdKeys.map(k => {
                  const val = fd[k];
                  const strVal = typeof val === 'object' ? JSON.stringify(val) : String(val ?? '');
                  const isMediaFile = isImg(strVal) || strVal.includes('/uploads/') || strVal.startsWith('http');
                  const fileUrl = isMediaFile ? resolveUrl(strVal) : '';
                  return `
                    <dt>${AdminUI.esc(k)}</dt>
                    <dd>
                      ${isMediaFile ? `
                        <div>
                          ${isImg(strVal) ? `
                            <a href="${AdminUI.esc(fileUrl)}" target="_blank" rel="noopener">
                              <img src="${AdminUI.esc(fileUrl)}" alt="مدرک" style="max-height:160px;max-width:100%;border-radius:6px;border:1px solid var(--border);margin-bottom:4px;display:block">
                            </a>
                          ` : ''}
                          <a href="${AdminUI.esc(fileUrl)}" target="_blank" rel="noopener" class="btn btn-sm btn-outline">مشاهده فایل مدرک</a>
                        </div>
                      ` : AdminUI.esc(strVal || '—')}
                    </dd>
                  `;
                }).join('')}
              </dl>
            </div>
          </div>
        ` : ''}
      </div>
      <div class="modal-foot" style="flex-wrap:wrap;gap:8px">
        ${r.status === 'submitted' || r.status === 'under_review' ? `
          <button class="btn btn-primary" onclick="AdminDashboard.approveSupport(${r.id})">✅ تأیید و ارسال به صف نماینده</button>
        ` : ''}
        ${r.status !== 'rejected' ? `
          <button class="btn btn-ghost-danger" onclick="AdminDashboard.rejectSupport(${r.id})">❌ رد درخواست با دلیل</button>
        ` : ''}
        <button class="btn" onclick="closeModal()">بستن</button>
        <button class="btn btn-sm btn-ghost" style="margin-right:auto" onclick="closeModal();go('support')">مشاهده در بخش پشتیبانی ›</button>
      </div>
    `);
  }

  // 4. نوع ملاقات
  async function openMeetingDetail(id) {
    let m = null;
    try {
      const res = await AdminApi.get('/api/admin/meetings/' + id);
      m = res.meeting || res.data?.meeting || res.data;
    } catch (_) {
      if (global.AdminMeetings?.data?.meetings) {
        m = global.AdminMeetings.data.meetings.find(x => Number(x.id) === Number(id));
      }
    }
    if (!m) {
      AdminUI.toast('اطلاعات ملاقات دریافت نشد', 'error');
      return;
    }
    const citizenName = [m.citizen_first_name, m.citizen_last_name].filter(Boolean).join(' ') || m.citizen_name || 'شهروند';
    const repName = [m.rep_first_name, m.rep_last_name].filter(Boolean).join(' ') || m.rep_name || 'نماینده';
    const attUrl = resolveUrl(m.attachment_url);
    const isAttImg = isImg(m.attachment_url);

    openModal(`
      <div class="modal-head">
        <b>بررسی درخواست ملاقات #${AdminUI.toFa(m.id)}</b>
        <button class="x" onclick="closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:12px;padding:8px 12px;border-radius:8px;background:var(--bg)">
          <b style="font-size:15px">${AdminUI.esc(m.subject || 'بدون موضوع')}</b>
          <div>${AdminUI.chip(m.status)}</div>
        </div>
        <dl class="kv">
          <dt>شهروند متقاضی</dt><dd>${AdminUI.esc(citizenName)} ${m.citizen_phone ? `<span dir="ltr">(${AdminUI.esc(m.citizen_phone)})</span>` : ''}</dd>
          <dt>نماینده مخاطب</dt><dd><b>${AdminUI.esc(repName)}</b></dd>
          <dt>نوع ملاقات</dt><dd>${m.method === 'online' || m.meeting_type === 'online' ? '<span class="chip chip-info">برخط</span>' : '<span class="chip chip-neutral">حضوری</span>'}</dd>
          <dt>زمان درخواستی / تعیین‌شده</dt><dd>${AdminUI.esc(m.meeting_day || m.preferred_date || '—')} ${m.meeting_slot || m.preferred_time ? 'ساعت ' + AdminUI.esc(m.meeting_slot || m.preferred_time) : ''}</dd>
          ${m.location_address ? `<dt>محل جلسه</dt><dd>${AdminUI.esc(m.location_address)}</dd>` : ''}
          ${m.online_lobby_room || m.meeting_link ? `<dt>لینک جلسه</dt><dd><a href="${AdminUI.esc(m.online_lobby_room || m.meeting_link)}" target="_blank" rel="noopener">${AdminUI.esc(m.online_lobby_room || m.meeting_link)}</a></dd>` : ''}
          ${m.coordinator_name ? `<dt>هماهنگ‌کننده</dt><dd>${AdminUI.esc(m.coordinator_name)} (${AdminUI.esc(m.coordinator_phone || '—')})</dd>` : ''}
          ${m.cancel_reason ? `<dt>علت لغو</dt><dd style="color:#dc2626">${AdminUI.esc(m.cancel_reason)}</dd>` : ''}
          <dt>تاریخ ثبت</dt><dd>${AdminUI.esc(m.created_at || '—')}</dd>
        </dl>

        <div style="margin-top:14px">
          <b style="display:block;margin-bottom:6px;font-size:13px">شرح درخواست ملاقات:</b>
          <div style="white-space:pre-wrap;line-height:1.7;background:var(--bg);padding:12px;border-radius:10px;border:1px solid var(--border);font-size:13px">
            ${AdminUI.esc(m.note || m.description || '—')}
          </div>
        </div>

        ${attUrl ? `
          <div style="margin-top:14px">
            <b style="display:block;margin-bottom:6px;font-size:13px">تصویر یا مدارک پیوست ارسالی شهروند:</b>
            <div style="background:var(--bg);padding:10px;border-radius:10px;border:1px solid var(--border)">
              ${isAttImg ? `
                <div style="text-align:center;margin-bottom:8px">
                  <a href="${AdminUI.esc(attUrl)}" target="_blank" rel="noopener">
                    <img src="${AdminUI.esc(attUrl)}" alt="پیوست" style="max-height:180px;max-width:100%;border-radius:6px;object-fit:contain;background:#fff;border:1px solid var(--border)">
                  </a>
                </div>
              ` : ''}
              <div style="display:flex;gap:8px">
                <a href="${AdminUI.esc(attUrl)}" target="_blank" rel="noopener" class="btn btn-sm btn-outline">مشاهده پیوست</a>
                <a href="${AdminUI.esc(attUrl)}" download target="_blank" class="btn btn-sm">دانلود فایل</a>
              </div>
            </div>
          </div>
        ` : ''}
      </div>
      <div class="modal-foot" style="flex-wrap:wrap;gap:8px">
        ${m.status !== 'confirmed' && m.status !== 'completed' ? `<button class="btn btn-primary" onclick="AdminDashboard.confirmMeeting(${m.id})">✅ تأیید و قطعی کردن</button>` : ''}
        <button class="btn btn-ghost-danger" onclick="AdminDashboard.cancelMeeting(${m.id})">❌ لغو / رد ملاقات</button>
        ${m.status === 'confirmed' ? `<button class="btn btn-outline" onclick="AdminDashboard.completeMeeting(${m.id})">🏁 ثبت اتمام جلسه</button>` : ''}
        <button class="btn" onclick="closeModal()">بستن</button>
        <button class="btn btn-sm btn-ghost" style="margin-right:auto" onclick="closeModal();go('meetings')">مشاهده در بخش ملاقات‌ها ›</button>
      </div>
    `);
  }

  // 5. نوع مصاحبه
  async function openInterviewDetail(id) {
    let item = null;
    try {
      const res = await AdminApi.get('/api/admin/media-interviews/' + id);
      item = res.interview || res;
    } catch (_) {
      const res = await AdminApi.get('/api/admin/media-interviews?page=1&perPage=100');
      item = (res.items || []).find(x => Number(x.id) === Number(id));
    }
    if (!item) {
      AdminUI.toast('درخواست مصاحبه یافت نشد', 'error');
      return;
    }

    openModal(`
      <div class="modal-head">
        <b>درخواست مصاحبه رسانه #${AdminUI.toFa(item.id)}</b>
        <button class="x" onclick="closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:12px;padding:8px 12px;border-radius:8px;background:var(--bg)">
          <b style="font-size:15px">${AdminUI.esc(item.subject)}</b>
          <div>${AdminUI.chip(item.status)}</div>
        </div>
        <dl class="kv">
          <dt>رسانه متقاضی</dt><dd><b>${AdminUI.esc(item.mediaName || '—')}</b></dd>
          <dt>نماینده مخاطب</dt><dd><b>${AdminUI.esc(item.repName || '—')}</b></dd>
          <dt>نوع مصاحبه</dt><dd>${AdminUI.esc(item.type || '—')}</dd>
          <dt>زمان هماهنگ‌شده</dt><dd>${AdminUI.esc(item.appointmentLabel || '—')}</dd>
          <dt>یادداشت نماینده</dt><dd>${AdminUI.esc(item.repNote || '—')}</dd>
          <dt>تاریخ ثبت</dt><dd>${AdminUI.esc(item.createdAt || '—')}</dd>
        </dl>
      </div>
      <div class="modal-foot" style="flex-wrap:wrap;gap:8px">
        ${item.status !== 'approved' ? `<button class="btn btn-primary" onclick="AdminDashboard.approveInterview(${item.id})">✅ تأیید مصاحبه</button>` : ''}
        ${item.status !== 'rejected' ? `<button class="btn btn-ghost-danger" onclick="AdminDashboard.rejectInterview(${item.id})">❌ رد مصاحبه</button>` : ''}
        <button class="btn" onclick="closeModal()">بستن</button>
        <button class="btn btn-sm btn-ghost" style="margin-right:auto" onclick="closeModal();go('interviews')">مشاهده در بخش مصاحبه‌ها ›</button>
      </div>
    `);
  }

  // 6. جلسه مجازی
  async function openVirtualSessionDetail(id) {
    try {
      const res = await AdminApi.get('/api/virtual-sessions/' + id);
      const s = res.session || res;
      openModal(`
        <div class="modal-head">
          <b>جلسه مجازی #${AdminUI.toFa(s.id)}</b>
          <button class="x" onclick="closeModal()">×</button>
        </div>
        <div class="modal-body">
          <h3 style="margin:0 0 10px;font-size:15px">${AdminUI.esc(s.title)}</h3>
          <dl class="kv">
            <dt>وضعیت</dt><dd>${AdminUI.chip(s.status)}</dd>
            <dt>نماینده</dt><dd>${AdminUI.esc(s.repName || s.hostName || '—')}</dd>
            <dt>زمان زمان‌بندی</dt><dd>${AdminUI.esc(s.scheduledAt || s.startedAt || '—')}</dd>
            <dt>تعداد بینندگان</dt><dd>${AdminUI.toFa(s.viewerCount || 0)}</dd>
            ${s.recordingUrl ? `<dt>لینک ضبط</dt><dd><a href="${AdminUI.esc(s.recordingUrl)}" target="_blank" rel="noopener">مشاهده ضبط</a></dd>` : ''}
          </dl>
        </div>
        <div class="modal-foot">
          <button class="btn btn-primary" onclick="closeModal();go('virtual-sessions');setTimeout(()=>AdminVirtualSessions.openInspect(${s.id}),200)">نظارت بر چت و سؤالات</button>
          <button class="btn" onclick="closeModal()">بستن</button>
        </div>
      `);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در دریافت اطلاعات جلسه', 'error');
    }
  }

  // 7. فعالیت نماینده
  async function openRepPostDetail(id) {
    openModal(`
      <div class="modal-head"><b>فعالیت نماینده #${AdminUI.toFa(id)}</b><button class="x" onclick="closeModal()">×</button></div>
      <div class="modal-body">
        <p style="font-size:14px;line-height:1.7">برای مدیریت کامل پست، حذف یا نظارت بر نظرات شهروندان به بخش فعالیت نمایندگان بروید.</p>
      </div>
      <div class="modal-foot">
        <button class="btn btn-primary" onclick="closeModal();go('rep-activity')">رفتن به بخش فعالیت نمایندگان</button>
        <button class="btn" onclick="closeModal()">بستن</button>
      </div>
    `);
  }

  // 8. بازی قوانین
  async function openLawGameDetail(id) {
    openModal(`
      <div class="modal-head"><b>تلاش بازی قوانین #${AdminUI.toFa(id)}</b><button class="x" onclick="closeModal()">×</button></div>
      <div class="modal-body">
        <p style="font-size:14px;line-height:1.7">سوابق تلاش‌ها، آمار پاسخ‌ها و مراحل بازی در ماژول اختصاصی بازی قوانین در دسترس است.</p>
      </div>
      <div class="modal-foot">
        <button class="btn btn-primary" onclick="closeModal();go('law-game')">رفتن به مدیریت بازی قوانین</button>
        <button class="btn" onclick="closeModal()">بستن</button>
      </div>
    `);
  }

  // -------------------------------------------------------------
  // عملیات تأیید و رد سریع
  // -------------------------------------------------------------
  async function approveMedia(id) {
    if (!confirm('آیا از تأیید این رسانه و اعطای دسترسی انتشار محتوا اطمینان دارید؟')) return;
    try {
      await AdminApi.post(`/api/admin/media/${id}/review`, { status: 'approved' });
      AdminUI.toast('رسانه با موفقیت تأیید شد', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در تأیید رسانه', 'error');
    }
  }

  async function rejectMedia(id) {
    const data = await AdminUI.formModal({
      title: 'رد درخواست ثبت‌نام رسانه',
      submitLabel: 'ثبت و رد درخواست',
      fields: [{
        name: 'note',
        label: 'علت رد درخواست (الزامی برای اطلاع متقاضی)',
        type: 'textarea',
        rows: 4,
        required: true,
        placeholder: 'مثلاً: عدم تطابق مشخصات با پروانه، نقص مدارک...'
      }]
    });
    if (!data) return;
    const note = (data.note || '').trim();
    if (!note) {
      AdminUI.toast('ثبت توضیح جهت رد درخواست الزامی است', 'error');
      return;
    }
    try {
      await AdminApi.post(`/api/admin/media/${id}/review`, { status: 'rejected', note });
      AdminUI.toast('درخواست رسانه رد شد', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در ثبت وضعیت', 'error');
    }
  }

  async function requestMediaChanges(id) {
    const data = await AdminUI.formModal({
      title: 'اعلام نیاز به اصلاح مدارک رسانه',
      submitLabel: 'ارسال برای اصلاح',
      fields: [{
        name: 'note',
        label: 'موارد نیازمند اصلاح و تکمیل (الزامی)',
        type: 'textarea',
        rows: 4,
        required: true,
        placeholder: 'موارد نقص یا نیاز به بارگذاری مجدد...'
      }]
    });
    if (!data) return;
    const note = (data.note || '').trim();
    if (!note) {
      AdminUI.toast('ثبت موارد اصلاحی الزامی است', 'error');
      return;
    }
    try {
      await AdminApi.post(`/api/admin/media/${id}/review`, { status: 'needs_changes', note });
      AdminUI.toast('پیام اعلام نقص برای متقاضی ارسال شد', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در ثبت وضعیت', 'error');
    }
  }

  async function approveSuggestion(id) {
    if (!confirm('آیا از تأیید و انتشار عمومی این پیشنهاد اطمینان دارید؟')) return;
    try {
      await AdminApi.patch(`/api/admin/suggestions/${id}`, { status: 'approved' });
      AdminUI.toast('پیشنهاد با موفقیت تأیید و منتشر شد', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در تأیید پیشنهاد', 'error');
    }
  }

  async function rejectSuggestion(id) {
    if (!confirm('آیا از رد این پیشنهاد اطمینان دارید؟')) return;
    try {
      await AdminApi.patch(`/api/admin/suggestions/${id}`, { status: 'rejected' });
      AdminUI.toast('پیشنهاد رد شد', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در رد پیشنهاد', 'error');
    }
  }

  async function setSuggestionUnderReview(id) {
    try {
      await AdminApi.patch(`/api/admin/suggestions/${id}`, { status: 'under_review' });
      AdminUI.toast('وضعیت پیشنهاد به «در حال بررسی» تغییر یافت', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در تغییر وضعیت', 'error');
    }
  }

  async function approveSupport(id) {
    const data = await AdminUI.formModal({
      title: 'تأیید درخواست پشتیبانی و ارجاع به نماینده',
      submitLabel: 'تأیید و ارسال به صف نماینده',
      fields: [{
        name: 'adminNote',
        label: 'یادداشت یا دستور ادمین (اختیاری)',
        type: 'textarea',
        rows: 3,
        placeholder: 'دستور یا توضیحات تکمیلی برای دفتر نماینده...'
      }]
    });
    if (data === null) return;
    try {
      await AdminApi.patch(`/api/admin/support/requests/${id}`, {
        action: 'approve',
        adminNote: (data.adminNote || '').trim()
      });
      AdminUI.toast('درخواست تأیید شد و به صف نماینده ارسال گردید', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در تأیید درخواست', 'error');
    }
  }

  async function rejectSupport(id) {
    const data = await AdminUI.formModal({
      title: 'رد درخواست پشتیبانی',
      submitLabel: 'ثبت و رد درخواست',
      fields: [{
        name: 'adminNote',
        label: 'دلیل رد درخواست (الزامی برای اطلاع متقاضی)',
        type: 'textarea',
        rows: 3,
        required: true,
        placeholder: 'علت عدم پذیرش یا نقص شرایط...'
      }]
    });
    if (!data) return;
    const note = (data.adminNote || '').trim();
    if (!note) {
      AdminUI.toast('ثبت دلیل رد الزامی است', 'error');
      return;
    }
    try {
      await AdminApi.patch(`/api/admin/support/requests/${id}`, {
        action: 'reject',
        adminNote: note
      });
      AdminUI.toast('درخواست رد شد', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در رد درخواست', 'error');
    }
  }

  async function confirmMeeting(id) {
    if (!confirm('آیا از تأیید و قطعی کردن این وقت ملاقات اطمینان دارید؟')) return;
    try {
      await AdminApi.patch(`/api/admin/meetings/${id}`, { status: 'confirmed' });
      AdminUI.toast('ملاقات با موفقیت قطعی و تأیید شد', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در تأیید ملاقات', 'error');
    }
  }

  async function cancelMeeting(id) {
    const data = await AdminUI.formModal({
      title: 'لغو / رد درخواست ملاقات',
      submitLabel: 'ثبت لغو ملاقات',
      fields: [{
        name: 'cancel_reason',
        label: 'علت لغو ملاقات (الزامی)',
        type: 'textarea',
        rows: 3,
        required: true,
        placeholder: 'علت عدم امکان ملاقات یا رد درخواست...'
      }]
    });
    if (!data) return;
    const reason = (data.cancel_reason || '').trim();
    if (!reason) {
      AdminUI.toast('ثبت دلیل لغو الزامی است', 'error');
      return;
    }
    try {
      await AdminApi.patch(`/api/admin/meetings/${id}`, {
        status: 'cancelled',
        cancel_reason: reason
      });
      AdminUI.toast('ملاقات لغو شد', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در لغو ملاقات', 'error');
    }
  }

  async function completeMeeting(id) {
    if (!confirm('آیا این جلسه برگزار و تکمیل شده است؟')) return;
    try {
      await AdminApi.patch(`/api/admin/meetings/${id}`, { status: 'completed' });
      AdminUI.toast('وضعیت جلسه به «انجام شده» تغییر یافت', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در به‌روزرسانی', 'error');
    }
  }

  async function approveInterview(id) {
    if (!confirm('آیا از تأیید درخواست این مصاحبه اطمینان دارید؟')) return;
    try {
      await AdminApi.patch(`/api/admin/media-interviews/${id}`, { status: 'approved' });
      AdminUI.toast('درخواست مصاحبه با موفقیت تأیید شد', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در تأیید مصاحبه', 'error');
    }
  }

  async function rejectInterview(id) {
    const data = await AdminUI.formModal({
      title: 'رد درخواست مصاحبه',
      submitLabel: 'ثبت و رد',
      fields: [{
        name: 'repNote',
        label: 'توضیحات یا دلیل رد مصاحبه (اختیاری)',
        type: 'textarea',
        rows: 3,
        placeholder: 'علت عدم امکان انجام مصاحبه...'
      }]
    });
    if (data === null) return;
    try {
      await AdminApi.patch(`/api/admin/media-interviews/${id}`, {
        status: 'rejected',
        note: (data.repNote || '').trim()
      });
      AdminUI.toast('درخواست مصاحبه رد شد', 'success');
      closeModal();
      load(true);
    } catch (e) {
      AdminUI.toast(e.message || 'خطا در رد مصاحبه', 'error');
    }
  }

  function handleActivityClick(type, id) {
    if (type === 'suggestion') {
      if (typeof global.go === 'function') global.go('suggestions');
      if (id && global.AdminSuggestions && typeof AdminSuggestions.view === 'function') {
        setTimeout(() => AdminSuggestions.view(id), 200);
      }
    } else if (type === 'media') {
      if (typeof global.go === 'function') global.go('media');
      if (id && global.AdminMedia && typeof AdminMedia.view === 'function') {
        setTimeout(() => AdminMedia.view(id), 200);
      }
    } else if (type === 'support') {
      if (typeof global.go === 'function') global.go('support');
      if (id && global.AdminSupport && typeof AdminSupport.view === 'function') {
        setTimeout(() => AdminSupport.view(id), 200);
      }
    } else if (type === 'interview') {
      if (typeof global.go === 'function') global.go('interviews');
      if (id && global.AdminInterviews && typeof AdminInterviews.view === 'function') {
        setTimeout(() => AdminInterviews.view(id), 200);
      } else if (id && global.AdminInterviews && typeof AdminInterviews.setStatus === 'function') {
        setTimeout(() => AdminInterviews.setStatus(id), 200);
      }
    } else if (type === 'meeting') {
      if (typeof global.go === 'function') global.go('meetings');
      if (id && global.AdminMeetings && typeof AdminMeetings.view === 'function') {
        setTimeout(() => AdminMeetings.view(id), 200);
      }
    } else if (type === 'virtual_session') {
      if (typeof global.go === 'function') global.go('virtual-sessions');
      if (id && global.AdminVirtualSessions && typeof AdminVirtualSessions.openInspect === 'function') {
        setTimeout(() => AdminVirtualSessions.openInspect(id), 200);
      }
    } else if (type === 'rep_post') {
      if (typeof global.go === 'function') global.go('rep-activity');
    } else if (type === 'law_game') {
      if (typeof global.go === 'function') global.go('law-game');
    } else {
      if (typeof global.go === 'function') global.go('dashboard');
    }
  }

  function onPageShown() {
    if (!state.data && AdminApi.getToken()) load(true);
    startClockTimer();
  }

  global.AdminDashboard = {
    renderPage,
    reload: () => load(true, true),
    getServerInfo: () => state.data?.server || null,
    getSummary: () => state.data || null,
    handleActivityClick,
    openActivityDetail,
    approveMedia,
    rejectMedia,
    requestMediaChanges,
    approveSuggestion,
    rejectSuggestion,
    setSuggestionUnderReview,
    approveSupport,
    rejectSupport,
    confirmMeeting,
    cancelMeeting,
    completeMeeting,
    approveInterview,
    rejectInterview,
    onPageShown,
  };
})(window);
