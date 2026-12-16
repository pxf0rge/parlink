/* پارلینک ادمین — اپ شِل فاز ۳ + منوی پارلینک شرف */
(function (global) {
  'use strict';

  const SHARAF_PLACEHOLDERS = {};

  const NAV = [
    { section: 'نمای کلی' },
    { id: 'dashboard', label: 'داشبورد', ico: '📊' },
    { id: 'audit', label: 'ممیزی و امنیت', ico: '🛡️' },
    {
      id: 'sharaf',
      label: 'پارلینک شرف',
      ico: '🏅',
      children: [
        { id: 'sharaf-student-tasks', label: 'فعالیت دانشجویی', ico: '🎓' },
        { id: 'sharaf-school-missions', label: 'مأموریت دانش‌آموزی', ico: '🌱' },
        { id: 'sharaf-issues', label: 'مسائل راهبردی و کارگروه‌ها', ico: '🎯' },
        { id: 'sharaf-workgroups', label: 'مدیریت کارگروه‌ها', ico: '👥' },
        { id: 'sharaf-invitations', label: 'دعوت‌نامه‌های همکاری', ico: '✉️' },
        { id: 'sharaf-submissions', label: 'پژوهش‌ها و ارسال‌های شبکه', ico: '📄' },
        { id: 'sharaf-parliament', label: 'بسته‌های سیاستی مجلس', ico: '⚖️' },
        { id: 'sharaf-members', label: 'اعضا و نقش‌های شرف', ico: '🧑‍🎓' },
        { id: 'sharaf-content', label: 'رویدادها، رسانه و میز کار', ico: '📅' },
      ],
    },
    { section: 'کاربران و نهادها' },
    { id: 'citizens', label: 'کاربران', ico: '👥' },
    { id: 'representatives', label: 'نمایندگان', ico: '👔' },
    { id: 'parliament', label: 'مجلس و آرا', ico: '🗳️' },
    { id: 'virtual-sessions', label: 'جلسات مجازی', ico: '🎥' },
    { id: 'meetings', label: 'ملاقات‌ها', ico: '📅' },
    { id: 'city-council', label: 'شورای شهر', ico: '🏢' },
    { section: 'محتوا و مشارکت' },
    { id: 'suggestions', label: 'پیشنهادها', ico: '💡' },
    { id: 'laws', label: 'قوانین', ico: '⚖️' },
    { id: 'law-game', label: 'بازی قوانین', ico: '🎮' },
    { id: 'civic-topics', label: 'مدیریت تگ‌ها', ico: '🏷️' },
    { id: 'civic-news', label: 'انتشار اخبار و موضوعات', ico: '🗞️' },
    { id: 'home-cms', label: 'CMS خانه', ico: '🏠' },
    { id: 'network', label: 'شبکه', ico: '🌐' },
    { section: 'عملیات و ارتباطات' },
    { id: 'rep-activity', label: 'فعالیت نمایندگان', ico: '📌' },
    { id: 'media', label: 'رسانه', ico: '📰' },
    { id: 'interviews', label: 'مصاحبه‌ها', ico: '🎙️' },
    { id: 'research-feedback', label: 'مرکز پژوهش', ico: '🔬' },
    { id: 'support', label: 'حمایتی', ico: '🤝' },
    { id: 'notifications', label: 'اعلان‌ها', ico: '🔔' },
    { id: 'rewards', label: 'پاداش و امتیاز', ico: '🎁' },
    { section: 'سیستم' },
    { id: 'settings', label: 'تنظیمات', ico: '⚙️' },
  ];

  const TITLES = {
    dashboard: ['داشبورد مدیریت', 'آمار واقعی از پایگاه داده پارلینک'],
    'sharaf-student-tasks': ['پارلینک شرف · فعالیت دانشجویی', 'مدیریت کامل کاتالوگ فعالیت‌های دانشجویی، ارسال‌ها، پیوست‌ها و بازخوردها'],
    'sharaf-school-missions': ['پارلینک شرف · مأموریت دانش‌آموزی و مدارس همکار', 'مدیریت کاتالوگ موقعیت‌های کاوش دانش‌آموزی، ایده‌های ارسالی و بازخورد مربی کارگروه'],
    'sharaf-issues': ['پارلینک شرف · مسائل مرتبط و کارگروه‌ها', 'مدیریت مسائل راهبردی، کارگروه‌ها، پذیرش متقاضیان و پیشنهادهای مسئله کاربران'],
    'sharaf-workgroups': ['پارلینک شرف · مدیریت کارگروه‌ها', 'نظارت و مدیریت کارگروه‌ها، درخواست‌های عضویت، دعوت‌نامه‌ها، اعضا و سرگروهی'],
    'sharaf-invitations': ['پارلینک شرف · دعوت‌نامه‌های همکاری', 'ایجاد و مدیریت فراخوان‌های نقش‌محور برای مسائل راهبردی'],
    'sharaf-submissions': ['پارلینک شرف · پژوهش‌ها و ارسال‌های شبکه', 'بررسی و داوری پژوهش‌ها، گزارش‌های میدانی، طرح‌های آزمایشی و درخواست‌های همکاری/شتاب‌دهی'],
    'sharaf-members': ['پارلینک شرف · اعضا، نقش‌ها و نشان‌ها', 'مدیریت اعضای شبکه شرف، تغییر نقش‌ها، سرگروه‌ها و اعطای نشان و امتیاز'],
    'sharaf-parliament': ['پارلینک شرف · بسته‌های سیاستی مجلس و پل مجلس', 'تدوین بسته‌های سیاستی از مشارکت‌های تأییدشده، ارسال به کمیسیون‌ها و ثبت پرسش و بازخورد نماینده'],
    'sharaf-content': ['پارلینک شرف · رویدادها، بسته رسانه‌ای و میز کار', 'مدیریت نشست‌ها و تقویم خانه شرف، ویرایش بسته‌های رسانه‌ای و نظارت بر گفت‌وگوهای میز کار'],
    citizens: ['کاربران', 'مدیریت شهروندان و نقش‌ها'],
    representatives: ['نمایندگان', 'ساخت اکانت ورود و کاتالوگ مجلس'],
    parliament: ['مجلس و آرا', 'کاتالوگ نمایندگان دوره دوازدهم، وضعیت همگام‌سازی و آرا و مواضع ثبت‌شده'],
    'virtual-sessions': ['جلسات مجازی و پخش زنده', 'نظارت بر پخش جلسات نمایندگان مجلس، بینندگان و ضبط‌ها'],
    meetings: ['ملاقات‌های مردمی', 'نظارت و مدیریت درخواست‌های ملاقات حضوری و برخط'],
    'city-council': ['شورای اسلامی شهر و مصوبات', 'مدیریت شوراها، اعضای شورا و مصوبات شهری'],
    suggestions: ['پیشنهادها', 'نظارت و تغییر وضعیت پیشنهادهای مردمی'],
    notifications: ['اعلان‌ها و اطلاع‌رسانی', 'ارسال پیام همگانی و سوابق اعلان‌های سیستمی'],
    rewards: ['امتیازها و پاداش‌ها', 'تعریف آفرها و جوایز مشارکت مدنی و اعطای امتیاز'],
    network: ['شبکه مردم', 'اتاق‌ها و نظارت پیام‌ها'],
    support: ['حمایتی', 'درخواست‌های اسکان، وام و حمایت‌های مردمی'],
    'rep-activity': ['فعالیت نمایندگان', 'پست‌ها و موضوعات داغ'],
    media: ['رسانه', 'صف تأیید سازمان‌های رسانه‌ای و محتوا'],
    interviews: ['مصاحبه‌ها', 'نظارت درخواست‌های مصاحبه رسانه با نماینده'],
    'research-feedback': ['مرکز پژوهش', 'پیشنهاد و انتقاد نمایندگان به مرکز پژوهش‌ها'],
    laws: ['قوانین', 'جستجو، ویرایش خلاصه و همگام‌سازی'],
    'civic-topics': ['مدیریت تگ‌های حوزه و علاقه‌مندی‌ها', 'افزودن، ویرایش و حذف تگ‌های بخش نبض موضوعات (حذف تگ، اخبار مرتبط را نیز حذف می‌کند)'],
    'civic-news': ['انتشار اخبار و موضوعات', 'انتشار خبر یا موضوع جدید با انتخاب تگ برای نمایش در نبض موضوعات اپلیکیشن'],
    'home-cms': ['CMS خانه', 'بنر، دسترسی سریع و به‌روزرسانی مدنی'],
    'law-game': ['بازی قوانین', 'مدیریت دنیا، مرحله، سؤال و نشان + آنالیتیکس'],
    audit: ['ممیزی و امنیت', 'ردپای اقدامات حساس و وضعیت hardening'],
    settings: ['تنظیمات', 'نشست مدیر و وضعیت پنل'],
  };

  function renderSharafPlaceholder(meta) {
    return `
      <div class="panel">
        <div class="panel-head">
          <b>${AdminUI.esc(meta.title)}</b>
          <span class="spacer"></span>
          <span class="chip chip-teal">پارلینک شرف</span>
        </div>
        <div class="panel-body">
          ${AdminUI.emptyBlock('این صفحه فعلاً خالی است', meta.sub)}
        </div>
      </div>
    `;
  }

  const PAGES = {
    dashboard: () => AdminDashboard.renderPage(),
    'sharaf-student-tasks': () => AdminSharafStudentTasks.render(),
    'sharaf-school-missions': () => AdminSharafSchoolMissions.render(),
    'sharaf-issues': () => AdminSharafIssues.render(),
    'sharaf-workgroups': () => AdminSharafWorkgroups.render(),
    'sharaf-invitations': () => AdminSharafInvitations.render(),
    'sharaf-submissions': () => AdminSharafSubmissions.render(),
    'sharaf-members': () => AdminSharafMembers.render(),
    'sharaf-parliament': () => AdminSharafParliament.render(),
    'sharaf-content': () => AdminSharafContent.render(),
    citizens: () => AdminCitizens.render(),
    representatives: () => AdminReps.render(),
    parliament: () => AdminParliament.render(),
    'virtual-sessions': () => AdminVirtualSessions.render(),
    meetings: () => AdminMeetings.render(),
    'city-council': () => AdminCityCouncil.render(),
    suggestions: () => AdminSuggestions.render(),
    notifications: () => AdminNotifications.render(),
    rewards: () => AdminRewards.render(),
    network: () => AdminNetwork.render(),
    support: () => AdminSupport.render(),
    'rep-activity': () => AdminRepActivity.render(),
    media: () => AdminMedia.render(),
    interviews: () => AdminInterviews.render(),
    'research-feedback': () => AdminResearchFeedback.render(),
    laws: () => AdminLaws.render(),
    'civic-topics': () => AdminCivicTopics.render(),
    'civic-news': () => AdminCivicNews.render(),
    'home-cms': () => AdminHomeCms.render(),
    'law-game': () => LawGameAdmin.renderPage(),
    audit: () => AdminOps.render(),
    settings: () => AdminSettings.renderPage(),
  };

  Object.entries(SHARAF_PLACEHOLDERS).forEach(([id, meta]) => {
    TITLES[id] = [meta.title, meta.sub];
    PAGES[id] = () => renderSharafPlaceholder(meta);
  });

  const ON_SHOWN = {
    dashboard: () => AdminDashboard.onPageShown(),
    'sharaf-student-tasks': () => AdminSharafStudentTasks.onShown(),
    'sharaf-school-missions': () => AdminSharafSchoolMissions.onShown(),
    'sharaf-issues': () => AdminSharafIssues.onShown(),
    'sharaf-workgroups': () => AdminSharafWorkgroups.onShown(),
    'sharaf-invitations': () => AdminSharafInvitations.onShown(),
    'sharaf-submissions': () => AdminSharafSubmissions.onShown(),
    'sharaf-members': () => AdminSharafMembers.onShown(),
    'sharaf-parliament': () => AdminSharafParliament.onShown(),
    'sharaf-content': () => AdminSharafContent.onShown(),
    citizens: () => AdminCitizens.onShown(),
    representatives: () => AdminReps.onShown(),
    parliament: () => AdminParliament.onShown && AdminParliament.onShown(),
    'virtual-sessions': () => AdminVirtualSessions.onShown(),
    meetings: () => AdminMeetings.onShown(),
    'city-council': () => AdminCityCouncil.onShown && AdminCityCouncil.onShown(),
    suggestions: () => AdminSuggestions.onShown(),
    notifications: () => AdminNotifications.onShown(),
    rewards: () => AdminRewards.onShown(),
    network: () => AdminNetwork.onShown(),
    support: () => AdminSupport.onShown(),
    'rep-activity': () => AdminRepActivity.onShown(),
    media: () => AdminMedia.onShown(),
    interviews: () => AdminInterviews.onShown(),
    'research-feedback': () => AdminResearchFeedback.onShown(),
    laws: () => AdminLaws.onShown(),
    'home-cms': () => AdminHomeCms.onShown(),
    'law-game': () => LawGameAdmin.onPageShown && LawGameAdmin.onPageShown(),
    audit: () => AdminOps.onShown(),
  };

  function toggleNavGroup(groupId) {
    const grp = document.querySelector(`.nav-group[data-group="${groupId}"]`);
    if (!grp) return;
    grp.classList.toggle('open');
  }

  function renderNav() {
    AdminUI.$('#sideNav').innerHTML = NAV.map((n) => {
      if (n.section) {
        return `<div class="nav-section-label">${n.section}</div>`;
      }
      if (Array.isArray(n.children)) {
        const subHtml = n.children.map((c) => `
          <button class="nav-subitem" data-page="${c.id}" onclick="go('${c.id}')">
            <span class="sub-ico">${c.ico}</span><span class="lbl">${c.label}</span>
          </button>
        `).join('');
        return `
          <div class="nav-group" data-group="${n.id}">
            <button type="button" class="nav-group-btn" data-group-btn="${n.id}" onclick="toggleNavGroup('${n.id}')">
              <span class="ico">${n.ico}</span><span class="lbl">${n.label}</span><span class="arrow">▾</span>
            </button>
            <div class="nav-sublist">${subHtml}</div>
          </div>
        `;
      }
      return `<button class="nav-item" data-page="${n.id}" onclick="go('${n.id}')">
         <span class="ico">${n.ico}</span><span class="lbl">${n.label}</span>
       </button>`;
    }).join('');
  }

  function refreshAuthChrome() {
    const user = AdminApi.getUser();
    const footer = AdminUI.$('#footerAuthHint');
    const name = AdminUI.$('#adminName');
    const meta = AdminUI.$('#adminMeta');
    if (!user) return;
    const full = [user.firstName, user.lastName].filter(Boolean).join(' ') || 'مدیر';
    if (name) name.textContent = full;
    if (meta) meta.textContent = user.phoneNumber || 'admin';
    if (footer) footer.textContent = 'وارد شده · ' + (user.phoneNumber || '');
  }

  function unlockApp() {
    AdminUI.$('#loginGate').classList.remove('open');
    AdminUI.$('#appRoot').classList.remove('locked');
    refreshAuthChrome();
    refreshAuditBadge();
  }

  function lockApp() {
    AdminUI.$('#loginGate').classList.add('open');
    AdminUI.$('#appRoot').classList.add('locked');
  }

  async function refreshAuditBadge() {
    try {
      const res = await AdminApi.get('/api/admin/security/overview', undefined, { cacheTtlMs: 30000 });
      const count = res?.security?.auditLast24h;
      const badge = document.getElementById('topbarAuditCount');
      if (badge && typeof count === 'number') {
        badge.textContent = AdminUI.toFa(count);
        badge.style.display = 'inline-flex';
      }
    } catch { /* ignore */ }
  }

  function getInitialPage() {
    const hash = (window.location.hash || '').replace(/^#/, '').trim();
    return PAGES[hash] ? hash : 'dashboard';
  }

  function go(page, opts) {
    if (!PAGES[page]) page = 'dashboard';
    if (!opts?.skipHash && window.location.hash !== '#' + page) {
      history.replaceState(null, '', '#' + page);
    }
    document.querySelectorAll('.nav-item, .nav-subitem').forEach((b) =>
      b.classList.toggle('active', b.dataset.page === page)
    );
    document.querySelectorAll('.nav-group').forEach((grp) => {
      const hasChild = !!grp.querySelector(`.nav-subitem[data-page="${page}"]`);
      const btn = grp.querySelector('.nav-group-btn');
      if (btn) btn.classList.toggle('has-active', hasChild);
      if (hasChild) grp.classList.add('open');
    });
    const auditBtn = document.getElementById('topbarAuditBtn');
    if (auditBtn) auditBtn.classList.toggle('active', page === 'audit');

    document.querySelectorAll('.page').forEach((p) => p.classList.remove('active'));
    const el = document.getElementById('page-' + page);
    if (el) {
      el.classList.add('active');
      el.innerHTML = PAGES[page]();
    }
    const [t, s] = TITLES[page] || ['مدیریت', ''];
    AdminUI.$('#pageTitle').textContent = t;
    AdminUI.$('#pageSub').textContent = s;
    AdminUI.$('#content').scrollTop = 0;
    if (ON_SHOWN[page]) ON_SHOWN[page]();
  }

  function rerender() {
    const active = document.querySelector('.nav-item.active, .nav-subitem.active');
    const page = active ? active.dataset.page : 'dashboard';
    const el = document.getElementById('page-' + page);
    if (el && PAGES[page]) el.innerHTML = PAGES[page]();
  }

  async function adminLogin() {
    const username = AdminUI.$('#loginUsername')?.value.trim() || '';
    const password = AdminUI.$('#loginPassword')?.value || '';
    if (!username) { toast('نام کاربری را وارد کنید'); return; }
    if (!password) { toast('رمز عبور را وارد کنید'); return; }
    const btn = AdminUI.$('#loginVerifyBtn');
    if (btn) { btn.disabled = true; btn.textContent = '…'; }
    try {
      await AdminApi.loginWithPassword(username, password);
      unlockApp();
      toast('ورود موفق');
      go(getInitialPage());
    } catch (e) {
      toast(e.message || 'ورود ناموفق');
    } finally {
      if (btn) { btn.disabled = false; btn.textContent = 'ورود'; }
    }
  }

  function adminLogout() {
    AdminApi.logout();
    location.reload();
  }

  async function init() {
    renderNav();
    Object.keys(PAGES).forEach((id) => {
      const section = document.createElement('section');
      section.id = 'page-' + id;
      section.className = 'page';
      AdminUI.$('#content').appendChild(section);
    });

    window.addEventListener('parlink:auth-expired', (ev) => {
      lockApp();
      toast(ev?.detail?.reason || 'نشست منقضی شده — دوباره وارد شوید');
    });

    window.addEventListener('hashchange', () => {
      if (AdminApi.getToken() && AdminApi.getUser()?.role === 'admin') {
        go(getInitialPage(), { skipHash: true });
      }
    });

    if (AdminApi.getToken() && AdminApi.getUser()?.role === 'admin') {
      unlockApp();
      go(getInitialPage(), { skipHash: true });
      // Verify session in background; AdminApi automatically refreshes expired accessToken via refreshToken.
      try {
        const me = await AdminApi.get('/api/admin/me');
        if (me.user) {
          AdminApi.setUser(me.user);
          refreshAuthChrome();
        }
      } catch (e) {
        if (e.status === 401 || e.status === 403) {
          AdminApi.logout();
          lockApp();
          toast(e.message || 'نشست منقضی شده — دوباره وارد شوید');
        }
      }
    } else {
      lockApp();
    }
  }

  global.go = go;
  global.rerender = rerender;
  global.toggleNavGroup = toggleNavGroup;
  global.adminLogin = adminLogin;
  global.adminLogout = adminLogout;

  document.addEventListener('DOMContentLoaded', init);
})(window);
