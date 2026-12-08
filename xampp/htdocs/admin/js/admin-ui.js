/* پارلینک ادمین — helpers مشترک UI */
(function (global) {
  'use strict';

  const $ = (sel) => document.querySelector(sel);
  const toFa = (n) => String(n ?? '').replace(/\d/g, (d) => '۰۱۲۳۴۵۶۷۸۹'[d]);

  function esc(s) {
    return String(s ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function toast(msg) {
    const t = $('#toast');
    if (!t) return;
    t.textContent = msg;
    t.classList.add('show');
    clearTimeout(t._tm);
    t._tm = setTimeout(() => t.classList.remove('show'), 2400);
  }

  function openModal(html) {
    const modal = $('#modal');
    if (!modal) return;
    modal.classList.remove('wide');
    modal.innerHTML = html;
    $('#overlay')?.classList.add('open');
  }

  function closeModal() {
    $('#overlay')?.classList.remove('open');
    const modal = $('#modal');
    if (modal) {
      modal.classList.remove('wide');
      modal.innerHTML = '';
    }
  }

  function confirmAction(message) {
    return window.confirm(message);
  }

  function chip(status, label) {
    const map = {
      'فعال': 'chip-green',
      'approved': 'chip-green',
      'published': 'chip-green',
      'completed': 'chip-green',
      'accepted': 'chip-green',
      'pending': 'chip-amber',
      'submitted': 'chip-amber',
      'under_review': 'chip-blue',
      'in_review': 'chip-blue',
      'needs_changes': 'chip-amber',
      'scheduled': 'chip-blue',
      'open': 'chip-amber',
      'escalated': 'chip-purple',
      'rejected': 'chip-red',
      'declined': 'chip-red',
      'suspended': 'chip-red',
      'closed': 'chip-neutral',
      'archived': 'chip-neutral',
      'expired': 'chip-neutral',
      'cancelled': 'chip-neutral',
      'غیرفعال': 'chip-neutral',
    };
    const faLabels = {
      'pending': 'در انتظار بررسی و تأیید',
      'approved': 'تأیید شده / فعال',
      'needs_changes': 'نیازمند اصلاح مدارک',
      'rejected': 'رد شده',
      'declined': 'رد شده',
      'accepted': 'پذیرفته شده',
      'completed': 'انجام شده',
      'cancelled': 'لغو شده',
      'expired': 'منقضی شده',
      'suspended': 'تعلیق شده',
      'published': 'منتشر شده',
      'scheduled': 'زمان‌بندی شده',
      'open': 'باز / در جریان',
      'closed': 'بسته شده',
      'archived': 'بایگانی شده',
      'under_review': 'در دست بررسی',
      'in_review': 'در حال بررسی',
      'submitted': 'ارسال شده',
    };
    const key = String(status || '');
    const text = label != null ? String(label) : (faLabels[key] || key);
    return `<span class="chip ${map[key] || 'chip-neutral'}">${esc(text)}</span>`;
  }

  function loadingBlock(label) {
    return `<div class="empty"><b>${esc(label || 'در حال بارگذاری…')}</b></div>`;
  }

  function errorBlock(message, retryFnName) {
    return `<div class="empty"><b>خطا</b>${esc(message)}
      ${retryFnName ? `<div style="margin-top:12px"><button class="btn btn-primary" onclick="${retryFnName}()">تلاش مجدد</button></div>` : ''}
    </div>`;
  }

  function emptyBlock(title, subtitle) {
    return `<div class="empty"><b>${esc(title)}</b>${subtitle ? esc(subtitle) : ''}</div>`;
  }

  function logoFallback() {
    const img = $('#logoImg');
    if (!img) return;
    const mark = document.createElement('span');
    mark.style.cssText = 'width:44px;height:44px;min-width:44px;border-radius:12px;background:linear-gradient(135deg,var(--primary-light),var(--primary-dark));color:#fff;display:grid;place-items:center;font-weight:800;font-size:20px';
    mark.textContent = 'پ';
    img.replaceWith(mark);
  }

  /** فیلتر نوار ابزار با عنوان مشخص */
  function filterField(label, controlHtml) {
    return `<div class="filter-field">
      <span class="filter-label">${esc(label)}</span>
      ${controlHtml}
    </div>`;
  }

  /** نوار پیشرفت آپلود فایل */
  function progressBarHtml(id, opts = {}) {
    const hint = opts.hint || 'آماده آپلود';
    return `<div id="${esc(id)}" class="upload-progress-wrap" style="display:none;">
      <div style="display:flex; justify-content:space-between; align-items:center; font-size:11.5px; margin-bottom:5px;">
        <span class="upload-prog-text" style="color:var(--text-2); display:inline-flex; align-items:center; gap:6px;">
          <span class="upload-prog-icon">⏳</span>
          <span class="upload-prog-label">${esc(hint)}</span>
        </span>
        <span class="upload-prog-percent" style="font-weight:700; color:var(--primary); font-family:monospace; direction:ltr;">0%</span>
      </div>
      <div class="progress" style="height:8px;">
        <i class="upload-prog-bar" style="width:0%;"></i>
      </div>
    </div>`;
  }

  function setUploadProgress(target, percent, label) {
    const el = typeof target === 'string' ? document.getElementById(target) : target;
    if (!el) return;
    if (percent === null || percent === undefined) {
      el.style.display = 'none';
      return;
    }
    el.style.display = 'block';
    const bar = el.querySelector('.upload-prog-bar');
    const pct = el.querySelector('.upload-prog-percent');
    const lbl = el.querySelector('.upload-prog-label');
    const icon = el.querySelector('.upload-prog-icon');

    const p = Math.max(0, Math.min(100, Math.round(percent)));
    if (bar) {
      bar.style.width = p + '%';
      if (p >= 100) {
        bar.classList.add('done');
      } else {
        bar.classList.remove('done');
      }
    }
    if (pct) {
      pct.textContent = toFa(p) + '٪';
    }
    if (lbl && label) {
      lbl.textContent = label;
    }
    if (icon) {
      icon.textContent = p >= 100 ? '✅' : '⏳';
    }
  }

  function renderField(f) {
    const id = 'af_' + f.name;
    const required = f.required ? ' required' : '';
    const dir = f.dir ? ` dir="${esc(f.dir)}"` : '';
    const ph = f.placeholder != null ? ` placeholder="${esc(f.placeholder)}"` : '';
    const span = f.span === 2 || f.type === 'textarea' ? ' span-2' : '';
    const hint = f.hint ? `<div class="field-hint">${esc(f.hint)}</div>` : '';
    let control = '';

    if (f.type === 'select') {
      const opts = (f.options || []).map((o) => {
        const val = typeof o === 'string' ? o : o.value;
        const lab = typeof o === 'string' ? o : (o.label ?? o.value);
        const sel = String(f.value ?? '') === String(val) ? ' selected' : '';
        return `<option value="${esc(val)}"${sel}>${esc(lab)}</option>`;
      }).join('');
      control = `<select id="${id}" name="${esc(f.name)}"${required}>${opts}</select>`;
    } else if (f.type === 'textarea') {
      const rows = f.rows || 4;
      control = `<textarea id="${id}" name="${esc(f.name)}" rows="${rows}"${required}${ph}${dir}>${esc(f.value ?? '')}</textarea>`;
    } else if (f.type === 'checkbox') {
      const checked = f.value ? ' checked' : '';
      return `<div class="field${span}">
        <label class="check-label"><input type="checkbox" id="${id}" name="${esc(f.name)}"${checked}> ${esc(f.label || f.name)}</label>
        ${hint}
      </div>`;
    } else if (f.type === 'file') {
      const accept = f.accept ? ` accept="${esc(f.accept)}"` : '';
      control = `<input type="file" id="${id}" name="${esc(f.name)}"${accept}${required}>
        ${progressBarHtml(id + '_progress')}`;
    } else {
      const type = f.type || 'text';
      control = `<input type="${esc(type)}" id="${id}" name="${esc(f.name)}" value="${esc(f.value ?? '')}"${required}${ph}${dir}>`;
    }

    return `<div class="field${span}">
      <label for="${id}">${esc(f.label || f.name)}${f.required ? ' <em>*</em>' : ''}</label>
      ${control}
      ${hint}
    </div>`;
  }

  /**
   * مودال فرم با فیلدهای دارای عنوان.
   * @returns {Promise<object|null>}
   */
  function formModal(opts) {
    const {
      title,
      fields = [],
      submitLabel = 'ذخیره',
      cancelLabel = 'انصراف',
      wide = false,
    } = opts || {};

    return new Promise((resolve) => {
      const grid = fields.map(renderField).join('');
      openModal(`
        <div class="modal-head">
          <b>${esc(title || 'فرم')}</b>
          <button type="button" class="x" id="afClose" aria-label="بستن">×</button>
        </div>
        <form id="adminForm" class="modal-body" novalidate>
          <div class="form-grid">${grid}</div>
        </form>
        <div class="modal-foot">
          <button type="submit" form="adminForm" class="btn btn-primary">${esc(submitLabel)}</button>
          <button type="button" class="btn" id="afCancel">${esc(cancelLabel)}</button>
        </div>
      `);

      const modal = $('#modal');
      if (wide) modal?.classList.add('wide');

      let settled = false;
      const finish = (val) => {
        if (settled) return;
        settled = true;
        modal?.classList.remove('wide');
        closeModal();
        resolve(val);
      };

      $('#afClose')?.addEventListener('click', () => finish(null));
      $('#afCancel')?.addEventListener('click', () => finish(null));

      const form = $('#adminForm');
      form?.addEventListener('submit', (e) => {
        e.preventDefault();
        const data = {};
        for (const f of fields) {
          const el = document.getElementById('af_' + f.name);
          if (!el) continue;
          let v;
          if (f.type === 'checkbox') v = !!el.checked;
          else v = el.value;
          if (f.required && (f.type === 'checkbox' ? !v : String(v).trim() === '')) {
            toast((f.label || f.name) + ' الزامی است');
            el.focus();
            return;
          }
          data[f.name] = typeof v === 'string' ? v.trim() : v;
        }
        finish(data);
      });

      // فوکوس اولین فیلد
      setTimeout(() => {
        const first = form?.querySelector('input, select, textarea');
        first?.focus();
      }, 30);
    });
  }

  const ROLE_OPTIONS = [
    { value: 'citizen', label: 'شهروند' },
    { value: 'representative', label: 'نماینده مجلس' },
    { value: 'council_member', label: 'عضو شورای شهر' },
    { value: 'office_chief', label: 'مسئول دفتر نماینده' },
    { value: 'admin', label: 'مدیر سامانه' },
  ];

  function getRoleLabel(role) {
    const found = ROLE_OPTIONS.find((r) => r.value === role);
    return found ? found.label : (role || 'نامشخص');
  }

  function getRoleBadge(role) {
    const label = getRoleLabel(role);
    const colorMap = {
      admin: 'chip-purple',
      representative: 'chip-blue',
      council_member: 'chip-teal',
      office_chief: 'chip-amber',
      citizen: 'chip-neutral',
    };
    const cls = colorMap[role] || 'chip-neutral';
    return `<span class="chip ${cls}">${esc(label)}</span>`;
  }

  global.AdminUI = {
    $,
    toFa,
    esc,
    toast,
    openModal,
    closeModal,
    confirmAction,
    chip,
    loadingBlock,
    errorBlock,
    emptyBlock,
    logoFallback,
    filterField,
    formModal,
    renderField,
    progressBarHtml,
    setUploadProgress,
    ROLE_OPTIONS,
    getRoleLabel,
    getRoleBadge,
  };

  // سازگاری با ماژول‌های قبلی
  global.$ = $;
  global.toFa = toFa;
  global.toast = toast;
  global.openModal = openModal;
  global.closeModal = closeModal;
  global.chip = chip;
  global.logoFallback = logoFallback;
  global.progressBarHtml = progressBarHtml;
  global.setUploadProgress = setUploadProgress;
})(window);
