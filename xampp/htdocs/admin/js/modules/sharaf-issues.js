/* ماژول مدیریت مسائل راهبردی، کارگروه‌ها و پیشنهادهای مسئله پارلینک شرف در پنل ادمین */
(function (global) {
  'use strict';

  const state = {
    tab: 'issues', // 'issues' | 'proposals'
    overview: null,
    issues: [],
    loadingIssues: false,
    errorIssues: null,
    issueFilters: {
      q: '',
      is_active: '',
      priority_level: '',
    },
    proposals: [],
    loadingProposals: false,
    errorProposals: null,
    proposalFilters: {
      q: '',
      status: '',
    },
  };

  function priorityChip(p) {
    switch (String(p || 'high')) {
      case 'urgent':
        return '<span class="chip chip-red">فوری و اولویت‌دار</span>';
      case 'high':
        return '<span class="chip chip-amber">اولویت بالا</span>';
      default:
        return '<span class="chip chip-neutral">عادی</span>';
    }
  }

  function proposalStatusChip(st) {
    switch (String(st || '')) {
      case 'draft':
        return '<span class="chip chip-neutral">پیش‌نویس · ارسال‌نشده</span>';
      case 'submitted':
        return '<span class="chip chip-amber">در انتظار بررسی</span>';
      case 'reviewing':
        return '<span class="chip chip-blue">در حال بررسی</span>';
      case 'revise_requested':
        return '<span class="chip chip-red">نیازمند اصلاح</span>';
      case 'approved':
      case 'packet_ready':
        return '<span class="chip chip-green">تأیید و منتشرشده</span>';
      case 'archived':
        return '<span class="chip chip-neutral">بایگانی‌شده</span>';
      default:
        return `<span class="chip chip-neutral">${AdminUI.esc(st || '—')}</span>`;
    }
  }

  function collabChip(st) {
    switch (String(st || '')) {
      case 'accepted':
        return '<span class="chip chip-green">پذیرفته‌شده</span>';
      case 'pending':
        return '<span class="chip chip-amber">منتظر تأیید</span>';
      case 'declined':
        return '<span class="chip chip-red">رد شده</span>';
      default:
        return `<span class="chip chip-neutral">${AdminUI.esc(st || '—')}</span>`;
    }
  }

  function refreshIfVisible() {
    if (global.rerender) global.rerender();
  }

  async function loadIssues() {
    state.loadingIssues = true;
    state.errorIssues = null;
    refreshIfVisible();
    try {
      const data = await AdminApi.get('/api/admin/sharaf/issues', state.issueFilters);
      state.issues = data.issues || [];
      if (data.overview) state.overview = data.overview;
    } catch (e) {
      state.errorIssues = e.message || 'خطا در دریافت لیست مسائل راهبردی';
    } finally {
      state.loadingIssues = false;
      refreshIfVisible();
    }
  }

  async function loadProposals() {
    state.loadingProposals = true;
    state.errorProposals = null;
    refreshIfVisible();
    try {
      const data = await AdminApi.get('/api/admin/sharaf/issue-proposals', state.proposalFilters);
      state.proposals = data.items || [];
      if (data.overview) state.overview = data.overview;
    } catch (e) {
      state.errorProposals = e.message || 'خطا در دریافت پیشنهادهای مسئله';
    } finally {
      state.loadingProposals = false;
      refreshIfVisible();
    }
  }

  function renderOverview() {
    const ov = state.overview || {};
    const pendingCollab = Number(ov.pendingCollaborators ?? 0);
    const pendingProp = Number(ov.proposalsPending ?? 0);
    return `
      <div class="stats">
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--bg-accent);color:var(--primary-dark);">🎯</div>
          <div>
            <b>${AdminUI.toFa(ov.issuesTotal ?? 0)} <span style="font-size:13px;color:var(--text-3);font-weight:600">/ ${AdminUI.toFa(ov.issuesActive ?? 0)} فعال</span></b>
            <span>کل مسائل راهبردی</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:var(--info-bg);color:var(--info);">👥</div>
          <div>
            <b>${AdminUI.toFa(ov.workgroupsActive ?? 0)}</b>
            <span>کارگروه‌های تخصصی فعال</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:${pendingCollab > 0 ? 'var(--amber-bg)' : 'var(--bg)'};color:${pendingCollab > 0 ? 'var(--amber)' : 'var(--text-2)'};">⏳</div>
          <div>
            <b>${AdminUI.toFa(pendingCollab)}</b>
            <span>اعلام آمادگی‌های منتظر پذیرش</span>
          </div>
        </div>
        <div class="stat-card">
          <div class="stat-ico" style="background:${pendingProp > 0 ? 'var(--purple-bg)' : 'var(--bg)'};color:${pendingProp > 0 ? 'var(--purple)' : 'var(--text-2)'};">💡</div>
          <div>
            <b>${AdminUI.toFa(pendingProp)}</b>
            <span>پیشنهادهای مسئله کاربران</span>
          </div>
        </div>
      </div>
    `;
  }

  function renderIssuesTab() {
    const f = state.issueFilters;
    const rowsHtml = state.loadingIssues
      ? AdminUI.loadingBlock('در حال بارگذاری مسائل…')
      : state.errorIssues
      ? AdminUI.errorBlock(state.errorIssues, 'AdminSharafIssues.loadIssues')
      : !state.issues.length
      ? AdminUI.emptyBlock('مسئله‌ای یافت نشد', 'می‌توانید اولین مسئله مرتبط را با دکمه «+ افزودن مسئله جدید» ثبت کنید.')
      : `
        <div style="overflow-x:auto">
          <table class="tbl">
            <thead>
              <tr>
                <th>مسئله و دسته‌بندی</th>
                <th>برچسب‌های تخصصی</th>
                <th>اولویت</th>
                <th>کارگروه / درخواست همکاری</th>
                <th>وضعیت</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${state.issues.map((item) => {
                const skillsHtml = (item.skills || []).slice(0, 4).map(
                  (s) => `<span class="chip chip-neutral" style="margin:2px">${AdminUI.esc(s)}</span>`
                ).join('');
                const activeChip = item.is_active
                  ? '<span class="chip chip-green">فعال در اپ</span>'
                  : '<span class="chip chip-neutral">غیرفعال</span>';
                const pendingCnt = Number(item.pending_collaborators_count || 0);
                return `
                  <tr>
                    <td>
                      <div style="font-weight:800;color:var(--text)">${AdminUI.esc(item.title_fa)}</div>
                      <div style="font-size:11.5px;color:var(--primary-dark);margin-top:2px">${AdminUI.esc(item.commission_name || '—')} · <code dir="ltr">${AdminUI.esc(item.id)}</code></div>
                      <div style="font-size:11.5px;color:var(--text-3);margin-top:4px;max-width:340px">${AdminUI.esc(item.summary_fa || '')}</div>
                    </td>
                    <td>${skillsHtml || '<span style="color:var(--text-3);font-size:12px">—</span>'}</td>
                    <td>${priorityChip(item.priority_level)}</td>
                    <td>
                      <div style="font-size:12px;font-weight:700">${AdminUI.toFa(item.workgroups_count || 0)} کارگروه · ${AdminUI.toFa(item.records_count || 0)} مشارکت</div>
                      ${pendingCnt > 0 ? `<div style="margin-top:4px"><span class="chip chip-amber">${AdminUI.toFa(pendingCnt)} متقاضی منتظر تایید</span></div>` : ''}
                    </td>
                    <td>${activeChip}</td>
                    <td>
                      <div style="display:flex;gap:6px;flex-wrap:wrap">
                        <button type="button" class="btn btn-primary btn-sm" onclick="AdminSharafIssues.openManageModal('${AdminUI.esc(item.id)}')">کارگروه‌ها و متقاضیان</button>
                        <button type="button" class="btn btn-sm" onclick="AdminSharafIssues.openIssueModal('${AdminUI.esc(item.id)}')">ویرایش</button>
                        <button type="button" class="btn btn-sm" onclick="AdminSharafIssues.toggleIssue('${AdminUI.esc(item.id)}', ${item.is_active ? 0 : 1})">${item.is_active ? 'غیرفعال' : 'فعال'}</button>
                        <button type="button" class="btn btn-danger btn-sm" onclick="AdminSharafIssues.deleteIssue('${AdminUI.esc(item.id)}')">حذف</button>
                      </div>
                    </td>
                  </tr>
                `;
              }).join('')}
            </tbody>
          </table>
        </div>
      `;

    return `
      <div class="panel">
        <div class="panel-head">
          <b>فهرست مسائل مرتبط و کارگروه‌های شبکه شرف</b>
          <span class="spacer"></span>
          <button type="button" class="btn btn-sm" onclick="AdminSharafIssues.loadIssues()">⟳ بروزرسانی</button>
          <button type="button" class="btn btn-primary btn-sm" onclick="AdminSharafIssues.openIssueModal(null)">+ افزودن مسئله جدید</button>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            <div class="filter-field grow">
              <span class="filter-label">جستجو در مسائل</span>
              <div class="search">
                <input placeholder="عنوان، خلاصه، کمیسیون یا برچسب…" value="${AdminUI.esc(f.q)}"
                  oninput="AdminSharafIssues.setIssueFilter('q', this.value)">
              </div>
            </div>
            <div class="filter-field">
              <span class="filter-label">وضعیت انتشار</span>
              <select class="select" onchange="AdminSharafIssues.setIssueFilter('is_active', this.value)">
                <option value="" ${f.is_active === '' ? 'selected' : ''}>همه وضعیت‌ها</option>
                <option value="1" ${f.is_active === '1' ? 'selected' : ''}>فقط فعال</option>
                <option value="0" ${f.is_active === '0' ? 'selected' : ''}>فقط غیرفعال</option>
              </select>
            </div>
            <div class="filter-field">
              <span class="filter-label">اولویت</span>
              <select class="select" onchange="AdminSharafIssues.setIssueFilter('priority_level', this.value)">
                <option value="" ${f.priority_level === '' ? 'selected' : ''}>همه اولویت‌ها</option>
                <option value="urgent" ${f.priority_level === 'urgent' ? 'selected' : ''}>فوری</option>
                <option value="high" ${f.priority_level === 'high' ? 'selected' : ''}>بالا</option>
                <option value="normal" ${f.priority_level === 'normal' ? 'selected' : ''}>عادی</option>
              </select>
            </div>
          </div>
          ${rowsHtml}
        </div>
      </div>
    `;
  }

  function renderProposalsTab() {
    const f = state.proposalFilters;
    const rowsHtml = state.loadingProposals
      ? AdminUI.loadingBlock('در حال بارگذاری پیشنهادها…')
      : state.errorProposals
      ? AdminUI.errorBlock(state.errorProposals, 'AdminSharafIssues.loadProposals')
      : !state.proposals.length
      ? AdminUI.emptyBlock('پیشنهاد مسئله‌ای ثبت نشده است', 'پیشنهادهایی که کاربران از بخش «پیشنهاد یک مسئله» ثبت می‌کنند اینجا برای بررسی و انتشار نمایش داده می‌شوند.')
      : `
        <div style="overflow-x:auto">
          <table class="tbl">
            <thead>
              <tr>
                <th>عنوان مسئله پیشنهادی</th>
                <th>پیشنهاددهنده</th>
                <th>وضعیت</th>
                <th>تاریخ ثبت</th>
                <th>عملیات</th>
              </tr>
            </thead>
            <tbody>
              ${state.proposals.map((p) => `
                <tr>
                  <td>
                    <div style="font-weight:800">${AdminUI.esc(p.title)}</div>
                    ${p.category ? `<div style="font-size:11.5px;color:var(--primary-dark);margin-top:2px">حوزه: ${AdminUI.esc(p.category)}</div>` : ''}
                    <div style="font-size:11.5px;color:var(--text-3);margin-top:4px;max-width:340px">${AdminUI.esc((p.summary || '').slice(0, 140))}</div>
                  </td>
                  <td>
                    <div style="font-weight:700">${AdminUI.esc(p.author_name)}</div>
                    <div style="font-size:11.5px;color:var(--text-3)" dir="ltr">${AdminUI.esc(p.author_phone || '')}</div>
                  </td>
                  <td>
                    ${proposalStatusChip(p.status)}
                    ${p.published_issue_id ? `<div style="margin-top:4px;font-size:11px;color:var(--primary-dark)">منتشرشده: <code dir="ltr">${AdminUI.esc(p.published_issue_id)}</code></div>` : ''}
                  </td>
                  <td style="font-size:12px;color:var(--text-3)">${AdminUI.esc(p.updated_at || p.created_at || '')}</td>
                  <td>
                    <button type="button" class="btn btn-primary btn-sm" onclick="AdminSharafIssues.openProposalModal('${AdminUI.esc(p.id)}')">بررسی و انتشار</button>
                  </td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      `;

    return `
      <div class="panel">
        <div class="panel-head">
          <b>پیشنهادهای مسئله کاربران («پیشنهاد یک مسئله»)</b>
          <span class="spacer"></span>
          <button type="button" class="btn btn-sm" onclick="AdminSharafIssues.loadProposals()">⟳ بروزرسانی</button>
        </div>
        <div class="panel-body">
          <div class="toolbar">
            <div class="filter-field grow">
              <span class="filter-label">جستجو در پیشنهادها</span>
              <div class="search">
                <input placeholder="عنوان، متن یا نام پیشنهاددهنده…" value="${AdminUI.esc(f.q)}"
                  oninput="AdminSharafIssues.setProposalFilter('q', this.value)">
              </div>
            </div>
            <div class="filter-field">
              <span class="filter-label">وضعیت بررسی</span>
              <select class="select" onchange="AdminSharafIssues.setProposalFilter('status', this.value)">
                <option value="" ${f.status === '' ? 'selected' : ''}>همه وضعیت‌ها</option>
                <option value="submitted" ${f.status === 'submitted' ? 'selected' : ''}>در انتظار بررسی</option>
                <option value="reviewing" ${f.status === 'reviewing' ? 'selected' : ''}>در حال بررسی</option>
                <option value="revise_requested" ${f.status === 'revise_requested' ? 'selected' : ''}>نیازمند اصلاح</option>
                <option value="approved" ${f.status === 'approved' ? 'selected' : ''}>تأیید و منتشرشده</option>
                <option value="draft" ${f.status === 'draft' ? 'selected' : ''}>پیش‌نویس</option>
              </select>
            </div>
          </div>
          ${rowsHtml}
        </div>
      </div>
    `;
  }

  function render() {
    return `
      ${renderOverview()}
      <div class="sharaf-tabs">
        <button class="sharaf-tab ${state.tab === 'issues' ? 'active' : ''}" onclick="AdminSharafIssues.switchTab('issues')">
          <span>🎯</span><span>مسائل مرتبط (${AdminUI.toFa(state.issues.length)})</span>
        </button>
        <button class="sharaf-tab ${state.tab === 'proposals' ? 'active' : ''}" onclick="AdminSharafIssues.switchTab('proposals')">
          <span>💡</span><span>پیشنهادهای مسئله کاربران (${AdminUI.toFa(state.proposals.length)})</span>
        </button>
      </div>
      ${state.tab === 'issues' ? renderIssuesTab() : renderProposalsTab()}
    `;
  }

  function switchTab(t) {
    state.tab = t;
    refreshIfVisible();
    if (t === 'issues') loadIssues();
    else loadProposals();
  }

  let _issueTimer = null;
  function setIssueFilter(k, v) {
    state.issueFilters[k] = v;
    if (k === 'q') {
      clearTimeout(_issueTimer);
      _issueTimer = setTimeout(() => loadIssues(), 300);
    } else {
      loadIssues();
    }
  }

  let _propTimer = null;
  function setProposalFilter(k, v) {
    state.proposalFilters[k] = v;
    if (k === 'q') {
      clearTimeout(_propTimer);
      _propTimer = setTimeout(() => loadProposals(), 300);
    } else {
      loadProposals();
    }
  }

  async function openIssueModal(issueId) {
    let issue = null;
    if (issueId) {
      try {
        const res = await AdminApi.get('/api/admin/sharaf/issues/' + encodeURIComponent(issueId));
        issue = res.issue;
      } catch (e) {
        toast(e.message || 'خطا در بارگذاری مسئله');
        return;
      }
    }
    const isEdit = !!issue;
    const skillsStr = issue && Array.isArray(issue.skills) ? issue.skills.join('، ') : '';

    AdminUI.openModal(`
      <div class="modal-head">
        <h3>${isEdit ? 'ویرایش مسئله راهبردی' : 'افزودن مسئله مرتبط جدید'}</h3>
        <button class="modal-close" onclick="AdminUI.closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div class="form-grid">
          <div class="field">
            <label>شناسه یکتا (انگلیسی، مثلاً housing) ${isEdit ? '' : '(اختیاری)'}</label>
            <input id="issId" dir="ltr" value="${AdminUI.esc(issue?.id || '')}" ${isEdit ? 'disabled' : ''} placeholder="مثلاً access یا housing">
          </div>
          <div class="field">
            <label>برچسب حوزه / کمیسیون <em>*</em></label>
            <input id="issCommission" value="${AdminUI.esc(issue?.commission_name || '')}" placeholder="مثلاً اجتماعی و شهری یا کمیسیون انرژی">
          </div>
          <div class="field span-2">
            <label>عنوان مسئله <em>*</em></label>
            <input id="issTitle" value="${AdminUI.esc(issue?.title_fa || '')}" placeholder="مثلاً دسترسی بهتر به فضاهای عمومی">
          </div>
          <div class="field span-2">
            <label>خلاصه کارت مسئله (نمایش در فهرست مسائل مرتبط) <em>*</em></label>
            <textarea id="issSummary" placeholder="شناخت تجربهٔ استفاده از فضای عمومی و پیشنهاد اقدام‌های قابل‌ارزیابی…">${AdminUI.esc(issue?.summary_fa || '')}</textarea>
          </div>
          <div class="field span-2">
            <label>شرح تفصیلی مسئله (نمایش در صفحه جزئیات)</label>
            <textarea id="issDesc" placeholder="توضیح کامل‌تر درباره ابعاد فنی، حقوقی یا اجتماعی مسئله…">${AdminUI.esc(issue?.description_fa || '')}</textarea>
          </div>
          <div class="field span-2">
            <label>برچسب‌های مهارت و حوزه (با ویرگول یا «،» جدا کنید)</label>
            <input id="issSkills" value="${AdminUI.esc(skillsStr)}" placeholder="شهرسازی، حقوق، تجربهٔ میدانی">
          </div>
          <div class="field">
            <label>خروجی موردانتظار</label>
            <input id="issOutput" value="${AdminUI.esc(issue?.expected_output_fa || '')}" placeholder="یادداشت مشترک یا گزارش کوتاه">
          </div>
          <div class="field">
            <label>مسئول پیگیری</label>
            <input id="issOwner" value="${AdminUI.esc(issue?.owner_name_fa || '')}" placeholder="دبیر گروه موضوعی">
          </div>
          <div class="field">
            <label>بازه زمانی همکاری</label>
            <input id="issTimeframe" value="${AdminUI.esc(issue?.timeframe_fa || '')}" placeholder="دو هفته پس از تشکیل گروه">
          </div>
          <div class="field">
            <label>اولویت و ترتیب</label>
            <div style="display:flex;gap:8px">
              <select id="issPriority">
                <option value="urgent" ${(issue?.priority_level || '') === 'urgent' ? 'selected' : ''}>فوری</option>
                <option value="high" ${(issue?.priority_level || 'high') === 'high' ? 'selected' : ''}>بالا</option>
                <option value="normal" ${(issue?.priority_level || '') === 'normal' ? 'selected' : ''}>عادی</option>
              </select>
              <input id="issSort" type="number" value="${AdminUI.esc(issue?.sort_order ?? 50)}" style="width:90px" title="ترتیب نمایش">
            </div>
          </div>
          <div class="field span-2">
            <label>نکته حریم خصوصی / دیده شدن اطلاعات</label>
            <input id="issVisibility" value="${AdminUI.esc(issue?.visibility_note_fa || '')}" placeholder="اطلاعات عمومی مسئله؛ محتوای کارگروه مخصوص اعضاست.">
          </div>
          <div class="field span-2">
            <label class="check-label">
              <input type="checkbox" id="issActive" ${(issue ? issue.is_active : true) ? 'checked' : ''}>
              <span>مسئله فعال باشد و در بخش «مسائل مرتبط» اپلیکیشن نمایش داده شود</span>
            </label>
          </div>
        </div>
      </div>
      <div class="modal-foot">
        <button class="btn btn-ghost" onclick="AdminUI.closeModal()">انصراف</button>
        <button class="btn btn-primary" onclick="AdminSharafIssues.saveIssue(${isEdit ? "'" + AdminUI.esc(issue.id) + "'" : 'null'})">${isEdit ? 'ذخیره تغییرات' : 'ایجاد مسئله'}</button>
      </div>
    `);
  }

  async function saveIssue(editId) {
    const payload = {
      id: document.getElementById('issId')?.value?.trim() || '',
      commission_name: document.getElementById('issCommission')?.value?.trim() || '',
      title_fa: document.getElementById('issTitle')?.value?.trim() || '',
      summary_fa: document.getElementById('issSummary')?.value?.trim() || '',
      description_fa: document.getElementById('issDesc')?.value?.trim() || '',
      skills: document.getElementById('issSkills')?.value?.trim() || '',
      expected_output_fa: document.getElementById('issOutput')?.value?.trim() || '',
      owner_name_fa: document.getElementById('issOwner')?.value?.trim() || '',
      timeframe_fa: document.getElementById('issTimeframe')?.value?.trim() || '',
      visibility_note_fa: document.getElementById('issVisibility')?.value?.trim() || '',
      priority_level: document.getElementById('issPriority')?.value || 'high',
      sort_order: Number(document.getElementById('issSort')?.value || 50),
      is_active: !!document.getElementById('issActive')?.checked,
    };

    try {
      if (editId) {
        await AdminApi.put('/api/admin/sharaf/issues/' + encodeURIComponent(editId), payload);
        toast('مسئله با موفقیت ویرایش شد');
      } else {
        await AdminApi.post('/api/admin/sharaf/issues', payload);
        toast('مسئله جدید با موفقیت ایجاد شد');
      }
      AdminUI.closeModal();
      loadIssues();
    } catch (e) {
      toast(e.message || 'خطا در ذخیره مسئله');
    }
  }

  async function toggleIssue(id, nextState) {
    try {
      await AdminApi.patch('/api/admin/sharaf/issues/' + encodeURIComponent(id) + '/toggle', { is_active: nextState });
      toast('وضعیت مسئله به‌روزرسانی شد');
      loadIssues();
    } catch (e) {
      toast(e.message || 'خطا در تغییر وضعیت');
    }
  }

  async function deleteIssue(id) {
    if (!confirm('آیا از حذف این مسئله اطمینان دارید؟')) return;
    try {
      await AdminApi.del('/api/admin/sharaf/issues/' + encodeURIComponent(id));
      toast('مسئله حذف شد');
      loadIssues();
    } catch (e) {
      if (e.code === 'ISSUE_HAS_DATA' || e.statusCode === 409) {
        if (confirm((e.message || '') + '\n\nآیا حذف کامل همراه با سوابق مرتبط را تأیید می‌کنید؟')) {
          try {
            await AdminApi.del('/api/admin/sharaf/issues/' + encodeURIComponent(id) + '?force=1');
            toast('مسئله به‌صورت کامل حذف شد');
            loadIssues();
          } catch (e2) {
            toast(e2.message || 'خطا در حذف کامل');
          }
        }
      } else {
        toast(e.message || 'خطا در حذف مسئله');
      }
    }
  }

  async function openManageModal(issueId) {
    try {
      const detail = await AdminApi.get('/api/admin/sharaf/issues/' + encodeURIComponent(issueId));
      const issue = detail.issue || {};
      const workgroups = detail.workgroups || [];
      const collaborators = detail.collaborators || [];

      AdminUI.openModal(`
        <div class="modal-head">
          <h3>مدیریت کارگروه‌ها و متقاضیان: ${AdminUI.esc(issue.title_fa || issueId)}</h3>
          <button class="modal-close" onclick="AdminUI.closeModal()">×</button>
        </div>
        <div class="modal-body">
          <h4 style="margin:0 0 8px;font-size:14px">متقاضیان همکاری (اعلام آمادگی در اپ)</h4>
          ${collaborators.length ? `
            <div class="table-wrap" style="margin-bottom:18px">
              <table class="tbl">
                <thead><tr><th>نام عضو</th><th>نقش / سازمان</th><th>وضعیت</th><th>تصمیم</th></tr></thead>
                <tbody>
                  ${collaborators.map((c) => `
                    <tr>
                      <td><b>${AdminUI.esc(c.full_name || 'عضو شرف')}</b><div style="font-size:11px;color:var(--text-3)" dir="ltr">${AdminUI.esc(c.phone || '')}</div></td>
                      <td style="font-size:12px">${AdminUI.esc(c.role_id || '')}${c.organization ? ' · ' + AdminUI.esc(c.organization) : ''}</td>
                      <td>${collabChip(c.join_status)}</td>
                      <td>
                        <div style="display:flex;gap:6px">
                          <button class="btn btn-primary btn-sm" onclick="AdminSharafIssues.decideCollaborator(${c.id}, 'accepted', '${AdminUI.esc(issueId)}')">پذیرش در کارگروه</button>
                          <button class="btn btn-danger btn-sm" onclick="AdminSharafIssues.decideCollaborator(${c.id}, 'declined', '${AdminUI.esc(issueId)}')">رد</button>
                        </div>
                      </td>
                    </tr>
                  `).join('')}
                </tbody>
              </table>
            </div>
          ` : '<p style="font-size:12.5px;color:var(--text-3);margin-bottom:16px">هنوز متقاضی همکاری برای این مسئله ثبت نشده است.</p>'}

          <h4 style="margin:0 0 8px;font-size:14px">کارگروه‌های فعال (${AdminUI.toFa(workgroups.length)})</h4>
          ${workgroups.map((w) => `
            <div class="approach-card" style="display:flex;align-items:center;justify-content:space-between;gap:10px">
              <div>
                <div style="font-weight:700">${AdminUI.esc(w.name_fa)}</div>
                <div style="font-size:12px;color:var(--text-3)">مسئول کارگروه: ${AdminUI.esc(w.lead_name || '—')}</div>
              </div>
              <button class="btn btn-danger btn-sm" onclick="AdminSharafIssues.deleteWorkgroup(${w.id}, '${AdminUI.esc(issueId)}')">حذف</button>
            </div>
          `).join('') || '<p style="font-size:12.5px;color:var(--text-3)">کارگروهی ثبت نشده است.</p>'}

          <div style="margin-top:14px;padding-top:12px;border-top:1px solid var(--divider)">
            <b style="font-size:13px;display:block;margin-bottom:8px">افزودن کارگروه جدید برای این مسئله</b>
            <div class="form-grid">
              <div class="field">
                <label>نام کارگروه <em>*</em></label>
                <input id="wgName" placeholder="مثلاً کارگروه دسترسی‌پذیری شهری">
              </div>
              <div class="field">
                <label>نام دبیر / مسئول کارگروه <em>*</em></label>
                <input id="wgLead" placeholder="مثلاً دکتر رضایی">
              </div>
            </div>
            <button class="btn btn-primary btn-sm" onclick="AdminSharafIssues.createWorkgroup('${AdminUI.esc(issueId)}')">+ ثبت کارگروه</button>
          </div>
        </div>
        <div class="modal-foot">
          <button class="btn btn-ghost" onclick="AdminUI.closeModal()">بستن</button>
        </div>
      `);
    } catch (e) {
      toast(e.message || 'خطا در دریافت جزئیات');
    }
  }

  async function decideCollaborator(collabId, decision, issueId) {
    try {
      await AdminApi.post('/api/admin/sharaf/collaborations/' + collabId + '/decide', { decision });
      toast('وضعیت همکاری به‌روزرسانی شد');
      openManageModal(issueId);
      loadIssues();
    } catch (e) {
      toast(e.message || 'خطا در ثبت تصمیم');
    }
  }

  async function createWorkgroup(issueId) {
    const name_fa = document.getElementById('wgName')?.value?.trim() || '';
    const lead_name = document.getElementById('wgLead')?.value?.trim() || '';
    try {
      await AdminApi.post('/api/admin/sharaf/issues/' + encodeURIComponent(issueId) + '/workgroups', { name_fa, lead_name });
      toast('کارگروه ایجاد شد');
      openManageModal(issueId);
      loadIssues();
    } catch (e) {
      toast(e.message || 'خطا در ایجاد کارگروه');
    }
  }

  async function deleteWorkgroup(wgId, issueId) {
    if (!confirm('حذف کارگروه؟')) return;
    try {
      await AdminApi.del('/api/admin/sharaf/workgroups/' + wgId);
      toast('کارگروه حذف شد');
      openManageModal(issueId);
      loadIssues();
    } catch (e) {
      toast(e.message || 'خطا در حذف کارگروه');
    }
  }

  function openProposalModal(recordId) {
    const p = state.proposals.find((x) => x.id === recordId);
    if (!p) return;
    const isDraft = p.status === 'draft';
    AdminUI.openModal(`
      <div class="modal-head">
        <h3>بررسی پیشنهاد مسئله جدید</h3>
        <button class="modal-close" onclick="AdminUI.closeModal()">×</button>
      </div>
      <div class="modal-body">
        <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;margin-bottom:12px">
          <b>${AdminUI.esc(p.title)}</b>
          ${proposalStatusChip(p.status)}
        </div>
        <dl class="kv" style="margin-bottom:14px">
          <dt>پیشنهاددهنده</dt><dd>${AdminUI.esc(p.author_name)} (${AdminUI.esc(p.author_phone || '—')})</dd>
          <dt>حوزه / کمیسیون</dt><dd>${AdminUI.esc(p.category || 'تعیین‌نشده')}</dd>
        </dl>
        <div class="approach-card">
          <div class="approach-head">مسئله و مجموعه‌های درگیر</div>
          <div style="white-space:pre-wrap;font-size:13px">${AdminUI.esc(p.summary || '—')}</div>
        </div>
        ${p.evidence ? `<div class="approach-card"><div class="approach-head">شواهد اولیه و موارد نامعلوم</div><div style="white-space:pre-wrap;font-size:13px">${AdminUI.esc(p.evidence)}</div></div>` : ''}
        ${p.expected_output ? `<div class="approach-card"><div class="approach-head">خروجی مورد انتظار</div><div style="white-space:pre-wrap;font-size:13px">${AdminUI.esc(p.expected_output)}</div></div>` : ''}

        ${isDraft ? '<div class="empty"><p>این مورد هنوز «پیش‌نویس» است و برای بررسی ارسال نشده است.</p></div>' : `
          <div class="form-grid" style="margin-top:12px">
            <div class="field">
              <label>تصمیم دبیرخانه <em>*</em></label>
              <select id="propDecision">
                <option value="publish">تأیید و انتشار فوری در بخش «مسائل مرتبط»</option>
                <option value="approved">تأیید پیشنهاد (بدون انتشار عمومی)</option>
                <option value="revision_requested">درخواست اصلاح از پیشنهاددهنده</option>
                <option value="reviewing">تغییر وضعیت به «در حال بررسی»</option>
                <option value="archived">بایگانی / عدم انتشار</option>
              </select>
            </div>
            <div class="field">
              <label>نام دسته‌بندی / کمیسیون در اپ (هنگام انتشار)</label>
              <input id="propCommission" value="${AdminUI.esc(p.category || 'پیشنهادهای شبکه')}">
            </div>
            <div class="field span-2">
              <label>پیام و بازخورد برای کاربر</label>
              <textarea id="propFeedback" placeholder="بازخورد دبیرخانه درباره این پیشنهاد مسئله…"></textarea>
            </div>
          </div>
        `}
      </div>
      <div class="modal-foot">
        <button class="btn btn-ghost" onclick="AdminUI.closeModal()">بستن</button>
        ${isDraft ? '' : `<button class="btn btn-primary" onclick="AdminSharafIssues.submitProposalReview('${AdminUI.esc(p.id)}')">ثبت بررسی</button>`}
      </div>
    `);
  }

  async function submitProposalReview(recordId) {
    const decision = document.getElementById('propDecision')?.value || 'reviewing';
    const commission_name = document.getElementById('propCommission')?.value?.trim() || '';
    const feedback_text = document.getElementById('propFeedback')?.value?.trim() || '';
    try {
      await AdminApi.post('/api/admin/sharaf/issue-proposals/' + encodeURIComponent(recordId) + '/review', {
        decision,
        commission_name,
        feedback_text,
      });
      toast('تصمیم دبیرخانه با موفقیت ثبت شد');
      AdminUI.closeModal();
      loadProposals();
      loadIssues();
    } catch (e) {
      toast(e.message || 'خطا در ثبت بررسی');
    }
  }

  function onShown() {
    loadIssues();
    loadProposals();
  }

  global.AdminSharafIssues = {
    render,
    onShown,
    switchTab,
    loadIssues,
    loadProposals,
    setIssueFilter,
    setProposalFilter,
    openIssueModal,
    saveIssue,
    toggleIssue,
    deleteIssue,
    openManageModal,
    decideCollaborator,
    createWorkgroup,
    deleteWorkgroup,
    openProposalModal,
    submitProposalReview,
  };
})(window);
