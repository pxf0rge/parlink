/* پارلینک ادمین — لایه API + احراز هویت یوزرنیم/رمز */
(function (global) {
  'use strict';

  const STORAGE_KEY = 'parlink_admin_session';
  const DEFAULT_API = (() => {
    const { protocol, hostname } = window.location;
    return `${protocol}//${hostname}/parlink_backend`;
  })();

  function loadSession() {
    try {
      return JSON.parse(localStorage.getItem(STORAGE_KEY) || 'null');
    } catch {
      return null;
    }
  }

  function saveSession(session) {
    if (!session) localStorage.removeItem(STORAGE_KEY);
    else localStorage.setItem(STORAGE_KEY, JSON.stringify(session));
  }

  let session = loadSession();
  let apiBase = (session && session.apiBase) || localStorage.getItem('parlink_admin_api') || DEFAULT_API;
  let refreshPromise = null;
  const getCache = new Map();

  function clearCache(prefix) {
    if (!prefix) {
      getCache.clear();
      return;
    }
    for (const key of getCache.keys()) {
      if (key.startsWith(prefix)) getCache.delete(key);
    }
  }

  function emitAuthExpired(reason) {
    try {
      window.dispatchEvent(new CustomEvent('parlink:auth-expired', { detail: { reason } }));
    } catch { /* ignore */ }
  }

  async function tryRefreshToken() {
    if (!session?.refreshToken) return false;
    if (refreshPromise) return refreshPromise;

    refreshPromise = (async () => {
      try {
        const res = await fetch(apiBase.replace(/\/$/, '') + '/api/auth/refresh', {
          method: 'POST',
          headers: { Accept: 'application/json', 'Content-Type': 'application/json' },
          body: JSON.stringify({ refreshToken: session.refreshToken }),
        });
        let data = null;
        try { data = await res.json(); } catch { data = null; }
        if (!res.ok || data?.success === false || !data?.accessToken) {
          return false;
        }
        session = {
          ...session,
          accessToken: data.accessToken,
          refreshToken: data.refreshToken || session.refreshToken,
          user: data.user || session.user,
          apiBase,
        };
        saveSession(session);
        return true;
      } catch {
        return false;
      } finally {
        refreshPromise = null;
      }
    })();

    return refreshPromise;
  }

  async function request(method, path, body, opts) {
    const headers = { Accept: 'application/json' };
    if (body !== undefined) headers['Content-Type'] = 'application/json';
    const skipAuth = !!(opts && opts.skipAuth);
    if (!skipAuth && session?.accessToken) headers.Authorization = `Bearer ${session.accessToken}`;
    let res;
    try {
      res = await fetch(apiBase.replace(/\/$/, '') + path, {
        method,
        headers,
        body: body !== undefined ? JSON.stringify(body) : undefined,
      });
    } catch {
      const err = new Error('ارتباط با سرور برقرار نشد.');
      err.code = 'NETWORK_ERROR';
      err.status = 0;
      throw err;
    }
    let data = null;
    try { data = await res.json(); } catch { data = null; }
    if (!res.ok || data?.success === false) {
      // Don't wipe session on failed login/credential checks.
      const isAuthLogin = path.indexOf('/api/auth/') === 0 && method === 'POST';
      if (res.status === 401 && !isAuthLogin && !skipAuth) {
        if (!opts?._retried && session?.refreshToken) {
          const refreshed = await tryRefreshToken();
          if (refreshed) {
            return request(method, path, body, { ...(opts || {}), _retried: true });
          }
        }
        logout();
        emitAuthExpired(data?.message || 'نشست منقضی شده است.');
      }
      const err = new Error(data?.message || `HTTP ${res.status}`);
      err.code = data?.code;
      err.status = res.status;
      throw err;
    }
    if (method !== 'GET') {
      clearCache();
    }
    const { success, ...rest } = data || {};
    return rest;
  }

  function sendForm(method, path, formData, onProgress) {
    return new Promise((resolve, reject) => {
      const xhr = new XMLHttpRequest();
      xhr.open(method, apiBase.replace(/\/$/, '') + path);
      xhr.setRequestHeader('Accept', 'application/json');
      if (session?.accessToken) {
        xhr.setRequestHeader('Authorization', `Bearer ${session.accessToken}`);
      }

      if (xhr.upload && typeof onProgress === 'function') {
        xhr.upload.onprogress = function (e) {
          if (e.lengthComputable && e.total > 0) {
            const percent = Math.min(100, Math.max(0, Math.round((e.loaded / e.total) * 100)));
            try {
              onProgress(percent, e.loaded, e.total);
            } catch (err) {
              console.error('Upload progress callback error:', err);
            }
          }
        };
      }

      xhr.onload = function () {
        let data = null;
        try {
          data = JSON.parse(xhr.responseText);
        } catch {
          data = null;
        }

        if (xhr.status < 200 || xhr.status >= 300 || data?.success === false) {
          if (xhr.status === 401) {
            logout();
          }
          const err = new Error(data?.message || `HTTP ${xhr.status}`);
          err.code = data?.code;
          err.status = xhr.status;
          return reject(err);
        }

        const { success, ...rest } = data || {};
        resolve(rest);
      };

      xhr.onerror = function () {
        const err = new Error('ارتباط با سرور برقرار نشد.');
        err.code = 'NETWORK_ERROR';
        err.status = 0;
        reject(err);
      };

      xhr.onabort = function () {
        const err = new Error('آپلود لغو شد.');
        err.code = 'ABORTED';
        reject(err);
      };

      xhr.send(formData);
    });
  }

  function postForm(path, formData, onProgress) {
    return sendForm('POST', path, formData, onProgress);
  }

  function putForm(path, formData, onProgress) {
    return sendForm('PUT', path, formData, onProgress);
  }

  async function loginWithPassword(username, password) {
    const data = await request('POST', '/api/auth/admin/login', {
      username: String(username || '').trim(),
      password: String(password || ''),
    }, { skipAuth: true });
    if ((data.user?.role || '') !== 'admin') {
      throw new Error('این حساب نقش admin ندارد.');
    }
    session = {
      accessToken: data.accessToken,
      refreshToken: data.refreshToken,
      user: data.user,
      apiBase,
    };
    saveSession(session);
    return session;
  }

  function logout() {
    session = null;
    saveSession(null);
  }

  function setApiBase(url) {
    apiBase = (url || DEFAULT_API).replace(/\/$/, '');
    localStorage.setItem('parlink_admin_api', apiBase);
    if (session) {
      session.apiBase = apiBase;
      saveSession(session);
    }
  }

  function setUser(user) {
    if (!session) return;
    session.user = user;
    saveSession(session);
  }

  function buildUrl(path, params) {
    if (params && typeof params === 'object') {
      const qs = new URLSearchParams();
      Object.entries(params).forEach(([k, v]) => {
        if (v !== undefined && v !== null && String(v) !== '') qs.set(k, String(v));
      });
      const q = qs.toString();
      if (q) path += (path.includes('?') ? '&' : '?') + q;
    }
    return path;
  }

  async function get(path, params, opts) {
    const fullPath = buildUrl(path, params);
    const ttlMs = opts && typeof opts.cacheTtlMs === 'number' ? opts.cacheTtlMs : 0;
    if (ttlMs > 0 && !opts?.force) {
      const hit = getCache.get(fullPath);
      if (hit && (Date.now() - hit.ts) < ttlMs) {
        return hit.data;
      }
    }
    const data = await request('GET', fullPath, undefined, opts);
    if (ttlMs > 0) {
      getCache.set(fullPath, { ts: Date.now(), data });
    }
    return data;
  }

  global.AdminApi = {
    get apiBase() { return apiBase; },
    getToken: () => session?.accessToken || null,
    getRefreshToken: () => session?.refreshToken || null,
    getUser: () => session?.user || null,
    getApiBase: () => apiBase,
    setApiBase,
    setUser,
    logout,
    tryRefreshToken,
    clearCache,
    loginWithPassword,
    get,
    post: (path, body) => request('POST', path, body || {}),
    postForm: (path, formData, onProgress) => postForm(path, formData, onProgress),
    putForm: (path, formData, onProgress) => putForm(path, formData, onProgress),
    put: (path, body) => request('PUT', path, body || {}),
    patch: (path, body) => request('PATCH', path, body || {}),
    del: (path) => request('DELETE', path),
    delete: (path) => request('DELETE', path),
  };
})(window);
