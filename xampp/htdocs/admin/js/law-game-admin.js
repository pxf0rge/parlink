/* پارلینک — بخش مدیریت بازی قوانین (API واقعی) */
(function (global) {
  'use strict';

  const TYPE_FIELDS = {
    multiple_choice: 'options',
    true_false: 'true_false',
    dial: 'dial',
    slider: 'slider',
    ranking: 'items',
    matching: 'pairs',
    scenario: 'options',
    fill_blank: 'options',
    multi_select: 'options',
    ordering: 'items',
    find_mistake: 'find_mistake',
    memory_match: 'pairs',
  };

  const state = {
    tree: null,
    selectedCategoryId: null,
    selectedLevelId: null,
    levelDetail: null,
    loading: false,
    error: null,
  };

  function esc(s) {
    return String(s ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function typeLabel(key) {
    const list = state.tree?.questionTypes || [];
    const hit = list.find((t) => t.key === key);
    return hit ? hit.label : key;
  }

  async function loadTree() {
    state.loading = true;
    state.error = null;
    try {
      state.tree = await AdminApi.get('/api/admin/law-game/tree');
      if (!state.selectedCategoryId && state.tree.categories?.length) {
        state.selectedCategoryId = state.tree.categories[0].id;
      }
      const cat = (state.tree.categories || []).find((c) => c.id === state.selectedCategoryId);
      if (cat?.levels?.length && !state.selectedLevelId) {
        state.selectedLevelId = cat.levels[0].id;
      }
      if (state.selectedLevelId) {
        await loadLevel(state.selectedLevelId, false);
      }
    } catch (e) {
      state.error = e.message || 'خطا در بارگذاری';
      state.tree = null;
    } finally {
      state.loading = false;
    }
  }

  async function loadLevel(levelId, rerender = true) {
    state.selectedLevelId = levelId;
    state.levelDetail = await AdminApi.get(`/api/admin/law-game/levels/${levelId}/questions`);
    if (rerender) global.rerender();
  }

  function selectedCategory() {
    return (state.tree?.categories || []).find((c) => c.id === state.selectedCategoryId) || null;
  }

  function renderPage() {
    if (!AdminApi.getToken()) {
      return `<div class="empty"><b>ورود لازم است</b>برای مدیریت بازی قوانین ابتدا وارد شوید.</div>`;
    }
    if (state.loading && !state.tree) {
      return `<div class="empty"><b>در حال بارگذاری…</b></div>`;
    }
    if (state.error && !state.tree) {
      return `<div class="empty"><b>خطا</b>${esc(state.error)}
        <div style="margin-top:12px"><button class="btn btn-primary" onclick="LawGameAdmin.reload()">تلاش مجدد</button></div></div>`;
    }
    if (!state.tree) {
      return `<div class="empty"><b>آماده بارگذاری</b>
        <div style="margin-top:12px"><button class="btn btn-primary" onclick="LawGameAdmin.reload()">بارگذاری درخت محتوا</button></div></div>`;
    }

    const cat = selectedCategory();
    const levels = cat?.levels || [];
    const a = state.tree.analytics || {};
    const badges = state.tree.badges || [];
    const qs = state.levelDetail?.questions || [];

    return `
    <div class="stats">
      ${[
        ['▤', 'var(--purple-bg)', 'var(--purple)', toFa((state.tree.categories || []).length), 'دنیا / دسته'],
        ['◉', 'var(--bg-accent)', 'var(--primary-dark)', toFa(levels.length), 'مرحله در دسته'],
        ['✓', 'var(--success-bg)', '#2E7D4F', toFa(a.completed || 0), 'اتمام تلاش‌ها'],
        ['⚡', 'var(--amber-bg)', 'var(--amber)', toFa(a.avgCombo || 0), 'میانگین Combo'],
      ].map(([ico, bg, color, val, label]) => `
        <div class="stat-card">
          <span class="stat-ico" style="background:${bg};color:${color}">${ico}</span>
          <div><b>${val}</b><span>${label}</span></div>
        </div>`).join('')}
    </div>

    <div class="grid-2" style="align-items:start">
      <div>
        <div class="panel">
          <div class="panel-head">
            <b>درخت محتوا</b><span class="spacer"></span>
            <button class="btn btn-sm btn-primary" onclick="LawGameAdmin.categoryModal()">+ دنیا</button>
            <button class="btn btn-sm" onclick="LawGameAdmin.reload()">بازنشانی</button>
          </div>
          <div class="panel-body" style="padding-top:8px">
            <div class="toolbar" style="margin-bottom:10px">
              ${AdminUI.filterField('دنیا / دسته', `<select class="select" onchange="LawGameAdmin.selectCategory(+this.value)">
                ${(state.tree.categories || []).map((c) =>
                  `<option value="${c.id}" ${c.id === state.selectedCategoryId ? 'selected' : ''}>${esc(c.title)}</option>`
                ).join('')}
              </select>`)}
              <button class="btn btn-sm" onclick="LawGameAdmin.categoryModal(${state.selectedCategoryId || 0})">ویرایش دنیا</button>
            </div>
            ${!cat ? '<div class="empty"><b>دسته‌ای نیست</b></div>' : `
            <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px">
              <span style="color:var(--text-2);font-size:12.5px">${esc(cat.description || '')}</span>
              <button class="btn btn-sm btn-primary" onclick="LawGameAdmin.levelModal(0)">+ مرحله</button>
            </div>
            <table class="tbl">
              <thead><tr><th>مرحله</th><th>سؤال</th><th>XP</th><th>وضعیت</th><th></th></tr></thead>
              <tbody>
                ${levels.map((l) => `
                  <tr style="${l.id === state.selectedLevelId ? 'background:var(--bg-accent)' : ''}">
                    <td><b style="font-weight:700;cursor:pointer" onclick="LawGameAdmin.selectLevel(${l.id})">${esc(l.title)}</b></td>
                    <td style="color:var(--text-2)">${toFa(l.questionCount)}</td>
                    <td style="color:var(--text-2)">${toFa(l.xpReward)}</td>
                    <td>${chip(l.isActive ? 'فعال' : 'غیرفعال')}</td>
                    <td style="white-space:nowrap">
                      <button class="btn btn-sm" onclick="LawGameAdmin.selectLevel(${l.id})">سؤالات</button>
                      <button class="btn btn-sm" onclick="LawGameAdmin.levelModal(${l.id})">ویرایش</button>
                    </td>
                  </tr>`).join('')}
              </tbody>
            </table>`}
          </div>
        </div>

        <div class="panel">
          <div class="panel-head"><b>نشان‌ها</b><span class="spacer"></span>
            <button class="btn btn-sm btn-primary" onclick="LawGameAdmin.badgeModal()">+ نشان</button>
          </div>
          <div class="panel-body">
            ${badges.length === 0 ? '<div class="empty"><b>نشانی ثبت نشده</b></div>' : `
            <table class="tbl">
              <thead><tr><th>عنوان</th><th>XP</th><th>وضعیت</th><th></th></tr></thead>
              <tbody>
                ${badges.map((b) => `
                  <tr>
                    <td><b>${esc(b.title)}</b><div style="font-size:11.5px;color:var(--text-3)">${esc(b.slug)}</div></td>
                    <td>${toFa(b.xpBonus)}</td>
                    <td>${chip(b.isActive ? 'فعال' : 'غیرفعال')}</td>
                    <td><button class="btn btn-sm" onclick="LawGameAdmin.badgeModal(${b.id})">ویرایش</button></td>
                  </tr>`).join('')}
              </tbody>
            </table>`}
          </div>
        </div>
      </div>

      <div class="panel">
        <div class="panel-head">
          <b>سؤالات مرحله${state.levelDetail ? ' — ' + esc(state.levelDetail.level.title) : ''}</b>
          <span class="spacer"></span>
          ${state.selectedLevelId ? `<button class="btn btn-sm btn-primary" onclick="LawGameAdmin.questionModal(0)">+ سؤال</button>` : ''}
        </div>
        <div class="panel-body">
          ${!state.selectedLevelId ? '<div class="empty"><b>مرحله‌ای انتخاب نشده</b></div>' :
            qs.length === 0 ? '<div class="empty"><b>سؤالی نیست</b>اولین سؤال را اضافه کنید</div>' : `
          <table class="tbl" id="lg-q-table">
            <thead><tr><th>#</th><th>متن</th><th>نوع</th><th>XP</th><th></th></tr></thead>
            <tbody>
              ${qs.map((q, i) => `
                <tr data-qid="${q.id}">
                  <td style="color:var(--text-3);cursor:grab" title="برای تغییر ترتیب بکشید">⋮ ${toFa(i + 1)}</td>
                  <td><b style="font-weight:700">${esc((q.text || '').slice(0, 72))}${(q.text || '').length > 72 ? '…' : ''}</b></td>
                  <td><span class="chip chip-purple">${esc(typeLabel(q.type))}</span></td>
                  <td style="color:var(--text-2)">${toFa(q.baseXp)}×${toFa(q.difficulty)}</td>
                  <td style="white-space:nowrap">
                    <button class="btn btn-sm" onclick="LawGameAdmin.previewQuestion(${q.id})">پیش‌نمایش</button>
                    <button class="btn btn-sm" onclick="LawGameAdmin.questionModal(${q.id})">ویرایش</button>
                    <button class="btn btn-sm" onclick="LawGameAdmin.duplicateQuestion(${q.id})">کپی</button>
                    <button class="btn btn-sm btn-ghost-danger" onclick="LawGameAdmin.deleteQuestion(${q.id})">حذف</button>
                  </td>
                </tr>`).join('')}
            </tbody>
          </table>
          <div style="margin-top:10px;display:flex;gap:8px">
            <button class="btn btn-sm" onclick="LawGameAdmin.moveQuestion(-1)">بالا ▲</button>
            <button class="btn btn-sm" onclick="LawGameAdmin.moveQuestion(1)">پایین ▼</button>
            <button class="btn btn-sm btn-primary" onclick="LawGameAdmin.saveOrder()">ذخیره ترتیب</button>
            <span style="font-size:12px;color:var(--text-3);align-self:center">ردیف را انتخاب کنید سپس جابه‌جا کنید</span>
          </div>`}
        </div>
      </div>
    </div>`;
  }

  let selectedQid = null;

  function bindOrderClicks() {
    document.querySelectorAll('#lg-q-table tbody tr').forEach((tr) => {
      tr.addEventListener('click', (e) => {
        if (e.target.closest('button')) return;
        document.querySelectorAll('#lg-q-table tbody tr').forEach((r) => r.style.outline = '');
        tr.style.outline = '2px solid var(--primary)';
        selectedQid = +tr.dataset.qid;
      });
    });
  }

  async function selectCategory(id) {
    state.selectedCategoryId = id;
    state.selectedLevelId = null;
    state.levelDetail = null;
    const cat = selectedCategory();
    if (cat?.levels?.length) {
      await loadLevel(cat.levels[0].id, false);
    }
    global.rerender();
    setTimeout(bindOrderClicks, 0);
  }

  async function selectLevel(id) {
    await loadLevel(id, false);
    global.rerender();
    setTimeout(bindOrderClicks, 0);
  }

  async function reload() {
    await loadTree();
    global.rerender();
    setTimeout(bindOrderClicks, 0);
  }

  function categoryModal(id) {
    const c = id ? (state.tree.categories || []).find((x) => x.id === id) : null;
    openModal(`
      <div class="modal-head"><b>${c ? 'ویرایش دنیا' : 'دنیای جدید'}</b><button class="x" onclick="closeModal()">×</button></div>
      <div class="modal-body">
        <div class="field"><label>عنوان</label><input id="lgCatTitle" value="${esc(c?.title || '')}"></div>
        <div class="field"><label>Slug</label><input id="lgCatSlug" value="${esc(c?.slug || '')}" placeholder="اختیاری"></div>
        <div class="field"><label>توضیح</label><textarea id="lgCatDesc" rows="3">${esc(c?.description || '')}</textarea></div>
        <div class="field"><label>رنگ</label><input id="lgCatColor" value="${esc(c?.colorHex || '#8B5CF6')}"></div>
        <div class="field"><label>ترتیب</label><input id="lgCatSort" type="number" value="${c?.sortOrder ?? 0}"></div>
        <label style="display:flex;gap:8px;align-items:center"><input type="checkbox" id="lgCatActive" ${!c || c.isActive ? 'checked' : ''}> فعال</label>
      </div>
      <div class="modal-foot">
        <button class="btn btn-primary" onclick="LawGameAdmin.saveCategory(${c ? c.id : 0})">ذخیره</button>
        ${c ? `<button class="btn btn-ghost-danger" onclick="LawGameAdmin.deleteCategory(${c.id})">حذف</button>` : ''}
        <button class="btn" onclick="closeModal()">انصراف</button>
      </div>`);
  }

  async function saveCategory(id) {
    const body = {
      title: $('#lgCatTitle').value.trim(),
      slug: $('#lgCatSlug').value.trim(),
      description: $('#lgCatDesc').value,
      colorHex: $('#lgCatColor').value.trim() || '#8B5CF6',
      sortOrder: +$('#lgCatSort').value || 0,
      isActive: $('#lgCatActive').checked,
    };
    if (!body.title) { toast('عنوان لازم است'); return; }
    try {
      if (id) await AdminApi.put(`/api/admin/law-game/categories/${id}`, body);
      else {
        const r = await AdminApi.post('/api/admin/law-game/categories', body);
        state.selectedCategoryId = r.id;
      }
      closeModal();
      toast('ذخیره شد');
      await reload();
    } catch (e) { toast(e.message); }
  }

  async function deleteCategory(id) {
    if (!confirm('دنیا و مراحل/سؤالات وابسته حذف شود؟')) return;
    try {
      await AdminApi.del(`/api/admin/law-game/categories/${id}`);
      state.selectedCategoryId = null;
      state.selectedLevelId = null;
      closeModal();
      toast('حذف شد');
      await reload();
    } catch (e) { toast(e.message); }
  }

  function levelModal(id) {
    const levels = selectedCategory()?.levels || [];
    const l = id ? levels.find((x) => x.id === id) : null;
    const detail = (l && state.levelDetail?.level?.id === id) ? state.levelDetail.level : l;
    openModal(`
      <div class="modal-head"><b>${l ? 'ویرایش مرحله' : 'مرحله جدید'}</b><button class="x" onclick="closeModal()">×</button></div>
      <div class="modal-body">
        <div class="field"><label>عنوان</label><input id="lgLvTitle" value="${esc(detail?.title || '')}"></div>
        <div class="field"><label>متن درس</label><textarea id="lgLvLesson" rows="4">${esc(detail?.lessonText || '')}</textarea></div>
        <div class="field"><label>XP پاداش</label><input id="lgLvXp" type="number" value="${detail?.xpReward ?? 50}"></div>
        <div class="field"><label>ترتیب</label><input id="lgLvSort" type="number" value="${detail?.sortOrder ?? levels.length + 1}"></div>
        <label style="display:flex;gap:8px;align-items:center"><input type="checkbox" id="lgLvActive" ${!detail || detail.isActive !== false ? 'checked' : ''}> فعال</label>
      </div>
      <div class="modal-foot">
        <button class="btn btn-primary" onclick="LawGameAdmin.saveLevel(${l ? l.id : 0})">ذخیره</button>
        ${l ? `<button class="btn btn-ghost-danger" onclick="LawGameAdmin.deleteLevel(${l.id})">حذف</button>` : ''}
        <button class="btn" onclick="closeModal()">انصراف</button>
      </div>`);
  }

  async function saveLevel(id) {
    const body = {
      categoryId: state.selectedCategoryId,
      title: $('#lgLvTitle').value.trim(),
      lessonText: $('#lgLvLesson').value,
      xpReward: +$('#lgLvXp').value || 50,
      sortOrder: +$('#lgLvSort').value || 0,
      isActive: $('#lgLvActive').checked,
    };
    if (!body.title) { toast('عنوان لازم است'); return; }
    try {
      if (id) await AdminApi.put(`/api/admin/law-game/levels/${id}`, body);
      else {
        const r = await AdminApi.post('/api/admin/law-game/levels', body);
        state.selectedLevelId = r.id;
      }
      closeModal();
      toast('ذخیره شد');
      await reload();
    } catch (e) { toast(e.message); }
  }

  async function deleteLevel(id) {
    if (!confirm('مرحله و سؤالات آن حذف شود؟')) return;
    try {
      await AdminApi.del(`/api/admin/law-game/levels/${id}`);
      state.selectedLevelId = null;
      closeModal();
      toast('حذف شد');
      await reload();
    } catch (e) { toast(e.message); }
  }

  function questionModal(id) {
    const q = id ? (state.levelDetail?.questions || []).find((x) => x.id === id) : null;
    const types = state.tree?.questionTypes || [];
    const type = q?.type || 'multiple_choice';
    openModal(`
      <div class="modal-head"><b>${q ? 'ویرایش سؤال' : 'سؤال جدید'}</b><button class="x" onclick="closeModal()">×</button></div>
      <div class="modal-body" style="max-height:70vh;overflow:auto">
        <div class="field"><label>متن سؤال</label><textarea id="lgQText" rows="3">${esc(q?.text || '')}</textarea></div>
        <div class="field"><label>نوع</label>
          <select id="lgQType" onchange="LawGameAdmin.refreshTypeFields()">
            ${types.map((t) => `<option value="${t.key}" ${t.key === type ? 'selected' : ''}>${esc(t.label)}</option>`).join('')}
          </select>
        </div>
        <div id="lgTypeFields"></div>
        <div class="field"><label>توضیح پس از پاسخ</label><textarea id="lgQExpl" rows="2">${esc(q?.explanation || '')}</textarea></div>
        <div class="field"><label>راهنما</label><input id="lgQHelp" value="${esc(q?.help || '')}"></div>
        <div class="grid-2" style="gap:10px">
          <div class="field"><label>سختی (۱–۵)</label><input id="lgQDiff" type="number" min="1" max="5" value="${q?.difficulty ?? 1}"></div>
          <div class="field"><label>XP پایه</label><input id="lgQXp" type="number" value="${q?.baseXp ?? 10}"></div>
        </div>
        <div class="field"><label>نام قانون</label><input id="lgQLaw" value="${esc(q?.lawName || '')}"></div>
        <div class="field"><label>ماده</label><input id="lgQArt" value="${esc(q?.lawArticle || '')}"></div>
        <div class="field"><label>یادداشت منبع</label><input id="lgQNote" value="${esc(q?.sourceNote || '')}"></div>
        <div class="field"><label>لینک منبع</label><input id="lgQUrl" value="${esc(q?.sourceUrl || '')}"></div>
        <label style="display:flex;gap:8px;align-items:center"><input type="checkbox" id="lgQActive" ${!q || q.isActive ? 'checked' : ''}> فعال</label>
      </div>
      <div class="modal-foot">
        <button class="btn btn-primary" onclick="LawGameAdmin.saveQuestion(${q ? q.id : 0})">ذخیره</button>
        ${q ? `<button class="btn" onclick="LawGameAdmin.previewQuestion(${q.id})">پیش‌نمایش</button>` : ''}
        <button class="btn" onclick="closeModal()">انصراف</button>
      </div>`);
    fillTypeFields(q);
  }

  function fillTypeFields(q) {
    const type = $('#lgQType')?.value || 'multiple_choice';
    const box = $('#lgTypeFields');
    if (!box) return;
    const payload = q?.payload || {};
    const opts = q?.options || [];
    const kind = TYPE_FIELDS[type] || 'options';

    if (kind === 'true_false') {
      const correctId = q?.correctKey?.optionId;
      const trueOpt = opts.find((o) => o.label === 'درست') || opts[0];
      const isTrue = correctId ? trueOpt?.id === correctId : true;
      box.innerHTML = `
        <div class="field"><label>پاسخ درست</label>
          <select id="lgTF"><option value="true" ${isTrue ? 'selected' : ''}>درست</option>
          <option value="false" ${!isTrue ? 'selected' : ''}>غلط</option></select>
        </div>`;
      return;
    }
    if (kind === 'dial' || kind === 'slider') {
      box.innerHTML = `
        <div class="grid-2" style="gap:10px">
          <div class="field"><label>حداقل</label><input id="lgMin" type="number" value="${payload.min ?? 0}"></div>
          <div class="field"><label>حداکثر</label><input id="lgMax" type="number" value="${payload.max ?? 100}"></div>
          <div class="field"><label>گام</label><input id="lgStep" type="number" value="${payload.step ?? 1}"></div>
          <div class="field"><label>مقدار درست</label><input id="lgCorrect" type="number" value="${q?.correctKey?.value ?? payload.target ?? 50}"></div>
          <div class="field"><label>تلرانس</label><input id="lgTol" type="number" value="${q?.correctKey?.tolerance ?? payload.tolerance ?? 5}"></div>
          <div class="field"><label>برچسب واحد</label><input id="lgUnit" value="${esc(payload.unit || '')}"></div>
        </div>`;
      return;
    }
    if (kind === 'items') {
      const items = payload.items || payload.order || [];
      box.innerHTML = `
        <div class="field"><label>آیتم‌ها (هر خط یکی — ترتیب درست از بالا به پایین)</label>
          <textarea id="lgItems" rows="5">${esc(items.join('\n'))}</textarea>
        </div>`;
      return;
    }
    if (kind === 'pairs') {
      const pairs = payload.pairs || [];
      const lines = pairs.map((p) => `${p.left || p.a || ''} = ${p.right || p.b || ''}`);
      box.innerHTML = `
        <div class="field"><label>جفت‌ها (هر خط: چپ = راست)</label>
          <textarea id="lgPairs" rows="5">${esc(lines.join('\n'))}</textarea>
        </div>`;
      return;
    }
    if (kind === 'find_mistake') {
      box.innerHTML = `
        <div class="field"><label>متن دارای اشتباه</label><textarea id="lgMistakeText" rows="3">${esc(payload.text || '')}</textarea></div>
        <div class="field"><label>عبارت اشتباه (exact)</label><input id="lgMistake" value="${esc(q?.correctKey?.mistake || payload.mistake || '')}"></div>
        <div class="field"><label>اصلاح درست</label><input id="lgFix" value="${esc(payload.correction || '')}"></div>`;
      return;
    }
    // options
    const rows = (opts.length ? opts : [{ label: '', isCorrect: true }, { label: '', isCorrect: false }])
      .map((o, i) => `
        <div style="display:grid;grid-template-columns:88px 1fr;gap:8px;align-items:center;margin-bottom:8px">
          <label style="display:flex;align-items:center;gap:6px;font-size:12px;font-weight:700;color:var(--text-2);margin:0">
            <input type="${type === 'multi_select' ? 'checkbox' : 'radio'}" name="lgCorrect" ${o.isCorrect ? 'checked' : ''} data-i="${i}">
            درست
          </label>
          <input class="lg-opt" value="${esc(o.label)}" placeholder="متن گزینه ${i + 1}" aria-label="متن گزینه ${i + 1}">
        </div>`).join('');
    box.innerHTML = `
      <div class="field"><label>گزینه‌ها ${type === 'multi_select' ? '(چندتایی درست)' : '(یکی درست)'}</label>
        <div id="lgOpts">${rows}</div>
        <button type="button" class="btn btn-sm" onclick="LawGameAdmin.addOptionRow()">+ گزینه</button>
      </div>`;
  }

  function refreshTypeFields() {
    fillTypeFields(null);
  }

  function addOptionRow() {
    const box = $('#lgOpts');
    if (!box) return;
    const i = box.children.length;
    const type = $('#lgQType').value;
    const div = document.createElement('div');
    div.innerHTML = `<label style="display:flex;align-items:center;gap:6px;font-size:12px;font-weight:700;color:var(--text-2);margin:0">
        <input type="${type === 'multi_select' ? 'checkbox' : 'radio'}" name="lgCorrect" data-i="${i}"> درست
      </label>
      <input class="lg-opt" placeholder="متن گزینه ${i + 1}" aria-label="متن گزینه ${i + 1}">`;
    div.style.cssText = 'display:grid;grid-template-columns:88px 1fr;gap:8px;align-items:center;margin-bottom:8px';
    box.appendChild(div);
  }

  function collectQuestionBody(id) {
    const type = $('#lgQType').value;
    const body = {
      levelId: state.selectedLevelId,
      text: $('#lgQText').value.trim(),
      type,
      explanation: $('#lgQExpl').value,
      help: $('#lgQHelp').value || null,
      difficulty: +$('#lgQDiff').value || 1,
      baseXp: +$('#lgQXp').value || 10,
      lawName: $('#lgQLaw').value || null,
      lawArticle: $('#lgQArt').value || null,
      sourceNote: $('#lgQNote').value || null,
      sourceUrl: $('#lgQUrl').value || null,
      isActive: $('#lgQActive').checked,
      sortOrder: id ? undefined : ((state.levelDetail?.questions?.length || 0) + 1),
      payload: {},
      options: [],
      correctKey: null,
    };
    const kind = TYPE_FIELDS[type] || 'options';
    if (kind === 'true_false') {
      const isTrue = $('#lgTF').value === 'true';
      body.options = [
        { label: 'درست', isCorrect: isTrue },
        { label: 'غلط', isCorrect: !isTrue },
      ];
    } else if (kind === 'dial' || kind === 'slider') {
      body.payload = {
        min: +$('#lgMin').value,
        max: +$('#lgMax').value,
        step: +$('#lgStep').value || 1,
        unit: $('#lgUnit').value || '',
        target: +$('#lgCorrect').value,
        tolerance: +$('#lgTol').value || 0,
      };
      body.correctKey = { value: +$('#lgCorrect').value, tolerance: +$('#lgTol').value || 0 };
    } else if (kind === 'items') {
      const items = $('#lgItems').value.split('\n').map((s) => s.trim()).filter(Boolean);
      body.payload = { items };
      body.correctKey = { order: items };
    } else if (kind === 'pairs') {
      const pairs = $('#lgPairs').value.split('\n').map((line) => {
        const parts = line.split('=').map((s) => s.trim());
        return { left: parts[0] || '', right: parts[1] || '' };
      }).filter((p) => p.left && p.right);
      body.payload = { pairs };
      body.correctKey = { pairs };
    } else if (kind === 'find_mistake') {
      body.payload = {
        text: $('#lgMistakeText').value,
        mistake: $('#lgMistake').value,
        correction: $('#lgFix').value,
      };
      body.correctKey = { mistake: $('#lgMistake').value };
    } else {
      const opts = [];
      document.querySelectorAll('#lgOpts > div').forEach((row) => {
        const input = row.querySelector('.lg-opt');
        const mark = row.querySelector('input[name="lgCorrect"]');
        const label = input?.value.trim() || '';
        if (!label) return;
        opts.push({ label, isCorrect: !!mark?.checked });
      });
      body.options = opts;
    }
    return body;
  }

  async function saveQuestion(id) {
    const body = collectQuestionBody(id);
    if (!body.text) { toast('متن سؤال لازم است'); return; }
    try {
      if (id) await AdminApi.put(`/api/admin/law-game/questions/${id}`, body);
      else await AdminApi.post('/api/admin/law-game/questions', body);
      closeModal();
      toast('سؤال ذخیره شد');
      await loadLevel(state.selectedLevelId, false);
      global.rerender();
      setTimeout(bindOrderClicks, 0);
    } catch (e) { toast(e.message); }
  }

  async function duplicateQuestion(id) {
    try {
      await AdminApi.post(`/api/admin/law-game/questions/${id}/duplicate`, {});
      toast('کپی ساخته شد');
      await loadLevel(state.selectedLevelId, false);
      global.rerender();
      setTimeout(bindOrderClicks, 0);
    } catch (e) { toast(e.message); }
  }

  async function deleteQuestion(id) {
    if (!confirm('سؤال حذف شود؟')) return;
    try {
      await AdminApi.del(`/api/admin/law-game/questions/${id}`);
      toast('حذف شد');
      await loadLevel(state.selectedLevelId, false);
      global.rerender();
      setTimeout(bindOrderClicks, 0);
    } catch (e) { toast(e.message); }
  }

  function moveQuestion(dir) {
    if (!selectedQid || !state.levelDetail) return;
    const list = state.levelDetail.questions.slice();
    const i = list.findIndex((q) => q.id === selectedQid);
    const j = i + dir;
    if (i < 0 || j < 0 || j >= list.length) return;
    const tmp = list[i];
    list[i] = list[j];
    list[j] = tmp;
    state.levelDetail.questions = list;
    global.rerender();
    setTimeout(() => {
      bindOrderClicks();
      const tr = document.querySelector(`#lg-q-table tr[data-qid="${selectedQid}"]`);
      if (tr) { tr.style.outline = '2px solid var(--primary)'; }
    }, 0);
  }

  async function saveOrder() {
    if (!state.selectedLevelId || !state.levelDetail) return;
    const orderedIds = state.levelDetail.questions.map((q) => q.id);
    try {
      await AdminApi.put(`/api/admin/law-game/levels/${state.selectedLevelId}/questions/reorder`, { orderedIds });
      toast('ترتیب ذخیره شد');
      await loadLevel(state.selectedLevelId, false);
      global.rerender();
      setTimeout(bindOrderClicks, 0);
    } catch (e) { toast(e.message); }
  }

  function previewQuestion(id) {
    const q = (state.levelDetail?.questions || []).find((x) => x.id === id);
    if (!q) return;
    const url = `preview.html?q=${encodeURIComponent(JSON.stringify(q))}`;
    window.open(url, '_blank', 'width=420,height=780');
  }

  function badgeModal(id) {
    const b = id ? (state.tree.badges || []).find((x) => x.id === id) : null;
    const rule = b?.rule || { type: 'levels_completed', min: 1 };
    openModal(`
      <div class="modal-head"><b>${b ? 'ویرایش نشان' : 'نشان جدید'}</b><button class="x" onclick="closeModal()">×</button></div>
      <div class="modal-body">
        <div class="field"><label>عنوان</label><input id="lgBTitle" value="${esc(b?.title || '')}"></div>
        <div class="field"><label>Slug</label><input id="lgBSlug" value="${esc(b?.slug || '')}"></div>
        <div class="field"><label>توضیح</label><textarea id="lgBDesc" rows="2">${esc(b?.description || '')}</textarea></div>
        <div class="field"><label>آیکون</label><input id="lgBIcon" value="${esc(b?.icon || 'emoji_events')}"></div>
        <div class="field"><label>حداقل مراحل تکمیل‌شده</label><input id="lgBMin" type="number" value="${rule.min ?? 1}"></div>
        <div class="field"><label>XP پاداش</label><input id="lgBXp" type="number" value="${b?.xpBonus ?? 0}"></div>
        <label style="display:flex;gap:8px;align-items:center"><input type="checkbox" id="lgBActive" ${!b || b.isActive ? 'checked' : ''}> فعال</label>
      </div>
      <div class="modal-foot">
        <button class="btn btn-primary" onclick="LawGameAdmin.saveBadge(${b ? b.id : 0})">ذخیره</button>
        <button class="btn" onclick="closeModal()">انصراف</button>
      </div>`);
  }

  async function saveBadge(id) {
    const body = {
      title: $('#lgBTitle').value.trim(),
      slug: $('#lgBSlug').value.trim() || ('badge-' + Date.now()),
      description: $('#lgBDesc').value,
      icon: $('#lgBIcon').value || 'emoji_events',
      xpBonus: +$('#lgBXp').value || 0,
      isActive: $('#lgBActive').checked,
      rule: { type: 'levels_completed', min: +$('#lgBMin').value || 1 },
    };
    if (!body.title) { toast('عنوان لازم است'); return; }
    try {
      if (id) await AdminApi.put(`/api/admin/law-game/badges/${id}`, body);
      else await AdminApi.post('/api/admin/law-game/badges', body);
      closeModal();
      toast('نشان ذخیره شد');
      await reload();
    } catch (e) { toast(e.message); }
  }

  function onPageShown() {
    if (!state.tree && AdminApi.getToken()) reload();
    else setTimeout(bindOrderClicks, 0);
  }

  global.LawGameAdmin = {
    renderPage,
    reload,
    selectCategory,
    selectLevel,
    categoryModal,
    saveCategory,
    deleteCategory,
    levelModal,
    saveLevel,
    deleteLevel,
    questionModal,
    refreshTypeFields,
    addOptionRow,
    saveQuestion,
    duplicateQuestion,
    deleteQuestion,
    moveQuestion,
    saveOrder,
    previewQuestion,
    badgeModal,
    saveBadge,
    onPageShown,
  };
})(window);
