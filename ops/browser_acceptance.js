/* Browser acceptance: isolated staging (authenticated) + production read-only smoke. */
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright-core');

const CHROME = 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';
const OUT = path.resolve(__dirname, 'evidence_operational_closure');
const STAGE = 'http://127.0.0.1:18899';
const PROD = 'https://parlinkapp.ir';

const results = [];
function report(name, ok, detail = '') {
  results.push({ name, ok: !!ok, detail: String(detail || '').slice(0, 500) });
  console.log(`[${ok ? 'PASS' : 'FAIL'}] ${name}${detail ? ' :: ' + String(detail).slice(0, 300) : ''}`);
}

async function newPage(browser, errors) {
  const ctx = await browser.newContext({ viewport: { width: 1440, height: 1000 }, locale: 'fa-IR' });
  const page = await ctx.newPage();
  page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
  page.on('console', (m) => {
    if (m.type() !== 'error') return;
    const t = m.text();
    // Expected HTTP 401/404 responses from negative tests are not JS errors.
    if (/Failed to load resource: the server responded with a status of (401|404)/.test(t)) return;
    errors.push('console: ' + t);
  });
  page.on('requestfailed', (r) => errors.push('requestfailed: ' + r.url() + ' ' + (r.failure()?.errorText || '')));
  return { ctx, page };
}

async function main() {
  fs.mkdirSync(OUT, { recursive: true });
  const browser = await chromium.launch({ executablePath: CHROME, headless: true, args: ['--no-sandbox'] });

  // ================= STAGING AUTHENTICATED UI =================
  {
    const errors = [];
    const { ctx, page } = await newPage(browser, errors);
    // Staging admin API base (port differs from default).
    await page.addInitScript((api) => {
      if (!localStorage.getItem('parlink_admin_api')) localStorage.setItem('parlink_admin_api', api);
    }, STAGE + '/parlink_backend');

    const resp = await page.goto(STAGE + '/admin/', { waitUntil: 'networkidle', timeout: 45000 });
    report('STG admin page loads 200', resp && resp.status() === 200, 'status=' + (resp && resp.status()));
    await page.waitForSelector('#loginGate.open', { timeout: 15000 });
    report('STG login gate visible', await page.isVisible('#loginGate.open'));
    report('STG admin modules loaded', await page.evaluate(() => !!(window.AdminSharafWorkgroups && window.AdminApi && window.AdminUI)));
    await page.screenshot({ path: path.join(OUT, 'staging_01_login_gate.png') });

    // Invalid login (error state)
    await page.fill('#loginUsername', 'admin');
    await page.fill('#loginPassword', 'definitely-wrong-password');
    await page.click('#loginVerifyBtn');
    await page.waitForTimeout(2500);
    const gateOpenAfterBad = await page.evaluate(() => document.getElementById('loginGate').classList.contains('open'));
    const toastBad = await page.locator('#toast').innerText().catch(() => '');
    report('STG invalid login stays locked and shows error', gateOpenAfterBad && !!(toastBad && toastBad.trim()), 'toast=' + toastBad.trim());
    await page.screenshot({ path: path.join(OUT, 'staging_02_invalid_login.png') });

    // Valid login
    await page.fill('#loginPassword', 'StageAccept2026!');
    await page.click('#loginVerifyBtn');
    await page.waitForFunction(() => !document.getElementById('loginGate').classList.contains('open') && !document.getElementById('appRoot').classList.contains('locked'), null, { timeout: 15000 });
    report('STG valid admin login unlocks app', true, 'token stored=' + (await page.evaluate(() => !!localStorage.getItem('parlink_admin_session'))));
    await page.waitForTimeout(1500);
    await page.screenshot({ path: path.join(OUT, 'staging_03_dashboard.png') });

    // Navigate to Sharaf workgroups
    await page.click('[data-group-btn="sharaf"]');
    await page.click('[data-page="sharaf-workgroups"]');
    await page.waitForFunction(() => {
      const el = document.getElementById('page-sharaf-workgroups');
      return el && /کارگروه|مشاهده با شناسه/.test(el.innerText);
    }, null, { timeout: 20000 });
    await page.waitForTimeout(2000);
    const listText = await page.locator('#page-sharaf-workgroups').innerText();
    const rowCount = await page.locator('#page-sharaf-workgroups table tbody tr').count();
    report('STG workgroup list renders rows', rowCount >= 7 && listText.includes('کارگروه'), 'rows=' + rowCount);
    report('STG workgroup list content has seed workgroup names', listText.includes('بازچرخانی پساب') || listText.includes('فرونشست'), '');
    await page.screenshot({ path: path.join(OUT, 'staging_04_workgroup_list.png'), fullPage: true });

    // Open detail of first workgroup
    const firstManage = page.locator('#page-sharaf-workgroups table tbody tr button', { hasText: 'مدیریت' }).first();
    await firstManage.click();
    await page.waitForFunction(() => {
      const el = document.getElementById('page-sharaf-workgroups');
      return el && /آمار|اعضا و نقش‌ها|بازگشت به فهرست/.test(el.innerText);
    }, null, { timeout: 20000 });
    await page.waitForTimeout(2000);
    const detailText = await page.locator('#page-sharaf-workgroups').innerText();
    report('STG workgroup detail renders', detailText.includes('بازگشت به فهرست') && detailText.includes('اعضا و نقش‌ها'), '');
    report('STG stats panel renders counts', detailText.includes('آمار') || detailText.includes('آماری') || detailText.includes('درخواست'), detailTextslice(detailText));
    report('STG members empty state', detailText.includes('عضوی در این وضعیت یافت نشد'), '');
    await page.screenshot({ path: path.join(OUT, 'staging_05_workgroup_detail_stats.png'), fullPage: true });

    // Detail tabs (empty states and activity)
    for (const [label, expect] of [
      ['درخواست‌های عضویت', 'درخواستی یافت نشد'],
      ['دعوت‌نامه‌ها', 'دعوت‌نامه‌ای یافت نشد'],
      ['سرگروهی و تاریخچه', 'رویدادی ثبت نشده است'],
    ]) {
      await page.locator('#page-sharaf-workgroups button', { hasText: label }).first().click();
      await page.waitForTimeout(1600);
      const txt = await page.locator('#page-sharaf-workgroups').innerText();
      report(`STG tab ${label} renders empty state`, txt.includes(expect), '');
      await page.screenshot({ path: path.join(OUT, `staging_06_tab_${encodeURIComponent(label)}.png`.replace(/%/g, '_')), fullPage: true });
    }

    // Invalid workgroup ID error state
    await page.locator('#page-sharaf-workgroups button', { hasText: 'بازگشت به فهرست' }).first().click();
    await page.waitForTimeout(800);
    await page.locator('#page-sharaf-workgroups input[type="number"]').fill('999999999');
    await page.locator('#page-sharaf-workgroups button', { hasText: 'مشاهده با شناسه' }).click();
    await page.waitForTimeout(2000);
    const errText = await page.locator('#page-sharaf-workgroups').innerText();
    report('STG missing workgroup shows error state', /یافت نشد|404|خطا/.test(errText), '');
    await page.screenshot({ path: path.join(OUT, 'staging_07_workgroup_error_state.png'), fullPage: true });

    // Admin members page (user/role data)
    await page.click('[data-page="sharaf-members"]');
    await page.waitForTimeout(2500);
    const membersText = await page.locator('#page-sharaf-members').innerText();
    const memberRows = await page.locator('#page-sharaf-members table tbody tr').count();
    report('STG sharaf members page renders users', memberRows >= 10 && membersText.includes('اعضا'), 'rows=' + memberRows);
    await page.screenshot({ path: path.join(OUT, 'staging_08_sharaf_members.png'), fullPage: true });

    // Legacy invitations page
    await page.click('[data-page="sharaf-invitations"]');
    await page.waitForTimeout(2000);
    const invText = await page.locator('#page-sharaf-invitations').innerText();
    report('STG sharaf invitations page renders', invText.length > 20, invText.slice(0, 80).replace(/\s+/g, ' '));
    await page.screenshot({ path: path.join(OUT, 'staging_09_sharaf_invitations.png'), fullPage: true });

    // Logout and session behavior
    await page.click('[data-page="settings"]');
    await page.waitForTimeout(1200);
    await page.locator('button', { hasText: 'خروج از حساب' }).first().click();
    await page.waitForTimeout(2500);
    const gateAfterLogout = await page.evaluate(() => document.getElementById('loginGate').classList.contains('open'));
    const sessionAfterLogout = await page.evaluate(() => localStorage.getItem('parlink_admin_session'));
    report('STG logout returns to login gate and clears session', gateAfterLogout && !sessionAfterLogout, 'gate=' + gateAfterLogout + ' session=' + sessionAfterLogout);

    // Invalid stored session -> auth boundary returns to login
    await page.evaluate(() => {
      localStorage.setItem('parlink_admin_session', JSON.stringify({
        accessToken: 'invalid.token.value', refreshToken: 'invalid-refresh',
        user: { role: 'admin', firstName: 'Test', phoneNumber: '09000000000' },
        apiBase: 'http://127.0.0.1:18899/parlink_backend',
      }));
    });
    await page.reload({ waitUntil: 'domcontentloaded' });
    await page.waitForTimeout(3500);
    const gateAfterBadSession = await page.evaluate(() => document.getElementById('loginGate').classList.contains('open'));
    const sessionCleared = await page.evaluate(() => localStorage.getItem('parlink_admin_session'));
    report('STG invalid stored token hits auth boundary and re-locks', gateAfterBadSession && !sessionCleared, 'gate=' + gateAfterBadSession + ' session=' + sessionCleared);
    await page.screenshot({ path: path.join(OUT, 'staging_10_session_expired.png') });

    const relevantErrors = errors.filter((e) => !/favicon|ERR_ABORTED/.test(e));
    report('STG no unexpected browser JS/page errors in flow (expected 401/404 excluded)', relevantErrors.length === 0, relevantErrors.slice(0, 5).join(' | '));
    await ctx.close();
  }

  // ================= PRODUCTION READ-ONLY SMOKE =================
  {
    const errors = [];
    const { ctx, page } = await newPage(browser, errors);
    const resp = await page.goto(PROD + '/admin/', { waitUntil: 'networkidle', timeout: 45000 });
    report('PROD admin page loads 200', resp && resp.status() === 200, 'status=' + (resp && resp.status()));
    await page.waitForSelector('#loginGate.open', { timeout: 15000 });
    report('PROD admin login gate visible', await page.isVisible('#loginGate.open'));
    const prodModules = await page.evaluate(() => ({
      workgroups: typeof window.AdminSharafWorkgroups,
      api: typeof window.AdminApi,
      ui: typeof window.AdminUI,
      moduleRef: !!document.querySelector('script[src*="sharaf-workgroups.js"]'),
    }));
    report('PROD admin modules loaded', prodModules.workgroups === 'object' && prodModules.api === 'object' && prodModules.moduleRef, JSON.stringify(prodModules));
    await page.screenshot({ path: path.join(OUT, 'prod_01_admin_login_gate.png') });

    // Production invalid login (non-mutating) -> error message, stays locked
    await page.fill('#loginUsername', 'admin');
    await page.fill('#loginPassword', 'invalid-acceptance-check');
    await page.click('#loginVerifyBtn');
    await page.waitForTimeout(3000);
    const prodGate = await page.evaluate(() => document.getElementById('loginGate').classList.contains('open'));
    const prodToast = await page.locator('#toast').innerText().catch(() => '');
    report('PROD invalid login rejected and stays locked', prodGate && /نادرست|ناموفق|خطا/.test(prodToast), 'toast=' + prodToast.trim());
    await page.screenshot({ path: path.join(OUT, 'prod_02_admin_invalid_login.png') });

    const prodErrors = errors.filter((e) => !/favicon/.test(e));
    report('PROD admin no unexpected browser JS/page errors (expected 401 excluded)', prodErrors.length === 0, prodErrors.slice(0, 5).join(' | '));
    await ctx.close();

    // Public web and reps rendered check (read-only)
    for (const [name, url] of [['app', PROD + '/app/'], ['reps', PROD + '/reps/']]) {
      const e2 = [];
      const c2 = await browser.newContext({ viewport: { width: 1280, height: 900 } });
      const p2 = await c2.newPage();
      p2.on('pageerror', (e) => e2.push('pageerror: ' + e.message));
      const r = await p2.goto(url, { waitUntil: 'domcontentloaded', timeout: 45000 });
      await p2.waitForTimeout(4000);
      const info = await p2.evaluate(() => ({
        title: document.title,
        hasFlutter: !!document.querySelector('flutter-view, flt-glass-pane') || document.body.innerHTML.includes('flutter'),
        textLen: (document.body.innerText || '').length,
        htmlLen: document.body.innerHTML.length,
      }));
      report(`PROD ${name} ${url} responds 200 and renders`, r && r.status() === 200 && info.htmlLen > 100, JSON.stringify(info) + ' errs=' + e2.length);
      await p2.screenshot({ path: path.join(OUT, `prod_03_${name}_web.png`) });
      await c2.close();
    }
  }

  await browser.close();
  const passed = results.filter((r) => r.ok).length;
  const failed = results.filter((r) => !r.ok).length;
  fs.writeFileSync(path.join(OUT, 'browser_acceptance_results.json'), JSON.stringify({ results, passed, failed }, null, 2));
  console.log(`\nSummary: ${passed} passed, ${failed} failed`);
  process.exit(failed > 0 ? 1 : 0);
}

function detailTextslice(t) { return t.replace(/\s+/g, ' ').slice(0, 120); }

main().catch((e) => { console.error('FATAL', e); process.exit(2); });
