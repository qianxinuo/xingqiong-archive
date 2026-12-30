/* ==========================================================================
   星穹纪事 · 剧情档案馆
   离线单页应用：原生 JavaScript，无第三方运行时依赖。
   数据来自 window.STORY_DATA（由 scripts/extract_story.py 生成）。
   ========================================================================== */
(function () {
  'use strict';

  var DB = window.STORY_DATA;
  var view = document.getElementById('view');
  var els = {
    view: view,
    navList: document.getElementById('navList'),
    shelf: document.getElementById('shelf'),
    searchForm: document.getElementById('searchForm'),
    searchInput: document.getElementById('searchInput'),
    identityBtn: document.getElementById('identityBtn'),
    identityBtnText: document.getElementById('identityBtnText'),
    themeBtn: document.getElementById('themeBtn'),
    themeIcon: document.getElementById('themeIcon'),
    topbarContext: document.getElementById('topbarContext'),
    menuBtn: document.getElementById('menuBtn'),
    sideClose: document.getElementById('sideClose'),
    sidebarScrim: document.getElementById('sidebarScrim'),
    sidebar: document.getElementById('sidebar'),
    toast: document.getElementById('toast'),
    sideVersion: document.getElementById('sideVersion')
  };

  if (!DB || !Array.isArray(DB.tasks) || !Array.isArray(DB.categories) || !DB.topics) {
    view.innerHTML = '<div class="fatal-card"><h1>剧情数据未能载入</h1><p>请确认 <code>app/data/story-data.js</code> 与当前页面位于同一目录结构下，然后重新打开页面。数据可以通过项目中的提取脚本重新生成。</p></div>';
    return;
  }

  /* ------------------------------------------------------------------------
     Constants & indexes
     ------------------------------------------------------------------------ */
  var ESC_MAP = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' };
  var ESC_RE = /[&<>"']/g;
  var RICH_RE = /\{RUBY_B#([^{}]*)\}([\s\S]*?)\{RUBY_E#\}|\{F#([^{}]*)\}|\{M#([^{}]*)\}|\{NICKNAME\}|\n/g;
  var PLAIN_RE = /\{RUBY_B#([^{}]*)\}([\s\S]*?)\{RUBY_E#\}|\{F#([^{}]*)\}|\{M#([^{}]*)\}|\{NICKNAME\}/g;
  var LS = {
    theme: 'xq.theme',
    gender: 'xq.gender',
    scale: 'xq.readerScale',
    favorites: 'xq.favorites',
    history: 'xq.history'
  };
  var MIN_SCALE = 0.9;
  var MAX_SCALE = 1.25;
  var STEP_SCALE = 0.05;
  var HOT_TERMS = ['星核', '三月七', '丹恒', '匹诺康尼', '垃圾桶', '翁法罗斯', '开拓者', '流萤', '姬子', '星期日'];

  var CATS = DB.categories;
  var CAT_MAP = {};
  var CAT_IDS = [];
  CATS.forEach(function (c) { CAT_MAP[c.id] = c; CAT_IDS.push(c.id); });

  var TOPICS = {};
  var GROUP_MAP = {};
  CAT_IDS.forEach(function (cid) {
    var list = Array.isArray(DB.topics[cid]) ? DB.topics[cid] : [];
    TOPICS[cid] = list;
    list.forEach(function (g) {
      GROUP_MAP[g.id] = Object.assign({}, g, { cat: cid });
    });
  });

  var TASK_MAP = {};
  DB.tasks.forEach(function (t) { TASK_MAP[t.id] = t; });

  var CAT_TASKS = {};
  var TASK_POS = {};
  CAT_IDS.forEach(function (cid) {
    var list = [];
    var seen = {};
    TOPICS[cid].forEach(function (g) {
      (g.taskIds || []).forEach(function (id) {
        var t = TASK_MAP[id];
        if (t && !seen[id]) { seen[id] = true; list.push(t); }
      });
    });
    DB.tasks.forEach(function (t) {
      if (t.cat === cid && !seen[t.id]) { seen[t.id] = true; list.push(t); }
    });
    CAT_TASKS[cid] = list;
    list.forEach(function (t, i) {
      TASK_POS[t.id] = {
        cat: cid,
        list: list,
        index: i,
        prev: list[i - 1] || null,
        next: list[i + 1] || null
      };
    });
  });

  var ICONS = {
    home: '<path d="M4 11.5 12 4l8 7.5M6.5 10v9.5h11V10M10 19.5v-5h4v5"/>',
    trailblaze: '<circle cx="12" cy="12" r="8.2"/><path d="M15.7 8.3 13.4 13.4 8.3 15.7l2.3-5.1 5.1-2.3Z"/>',
    continuation: '<path d="M10 14a4 4 0 0 1 0-5.7l1.8-1.8a4 4 0 0 1 5.7 5.7L16 13.7M14 10a4 4 0 0 1 0 5.7l-1.8 1.8a4 4 0 0 1-5.7-5.7L8 10.3"/>',
    companion: '<circle cx="8.5" cy="8" r="3"/><path d="M2.8 19c.4-3 2.2-5 5.7-5s5.3 2 5.7 5"/><circle cx="16.5" cy="9" r="2.4"/><path d="M15.5 14.2c2.7.1 4.3 1.8 4.8 4.3"/>',
    adventure: '<path d="M6 21V4M6 5h11l-2.2 3.4L17 12H6"/>',
    daily: '<path d="M5 8h11v5.5a4.5 4.5 0 0 1-4.5 4.5h-2A4.5 4.5 0 0 1 5 13.5V8ZM16 9.5h1.6a2.5 2.5 0 0 1 0 5H16M8.5 3.5v2M12 3.5v2"/>',
    event: '<path d="M4 7.5h16v3a1.8 1.8 0 0 0 0 3.6v2.4H4v-2.4a1.8 1.8 0 0 0 0-3.6v-3ZM9 7.5v9"/>',
    search: '<circle cx="11" cy="11" r="6.5"/><path d="m16 16 4.3 4.3"/>',
    compass: '<circle cx="12" cy="12" r="9"/><path d="m15.5 8.5-2 5-5 2 2-5 5-2Z"/>',
    arrowRight: '<path d="M5 12h14M13 6l6 6-6 6"/>',
    arrowLeft: '<path d="M19 12H5M11 6l-6 6 6 6"/>',
    arrowUpRight: '<path d="M7 17 17 7M9 7h8v8"/>',
    chevronLeft: '<path d="m14 6-6 6 6 6"/>',
    chevronRight: '<path d="m10 6 6 6-6 6"/>',
    star: '<path d="m12 3.6 2.6 5.3 5.8.9-4.2 4.1 1 5.8L12 17l-5.2 2.7 1-5.8L3.6 9.8l5.8-.9L12 3.6Z"/>',
    starFill: '<path d="m12 3.6 2.6 5.3 5.8.9-4.2 4.1 1 5.8L12 17l-5.2 2.7 1-5.8L3.6 9.8l5.8-.9L12 3.6Z" fill="currentColor" stroke="none"/>',
    copy: '<rect x="8" y="8" width="11" height="11" rx="2"/><path d="M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"/>',
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.93 4.93l1.42 1.42M17.65 17.65l1.42 1.42M2 12h2M20 12h2M4.93 19.07l1.42-1.42M17.65 6.35l1.42-1.42"/>',
    moon: '<path d="M20.2 14.2A8.4 8.4 0 0 1 9.8 3.8a8.5 8.5 0 1 0 10.4 10.4Z"/>',
    info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 7.5v.2"/>'
  };

  function icon(name, size, cls) {
    var s = size || 18;
    return '<svg' + (cls ? ' class="' + cls + '"' : '') + ' viewBox="0 0 24 24" width="' + s + '" height="' + s + '" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + (ICONS[name] || '') + '</svg>';
  }

  /* ------------------------------------------------------------------------
     Small utilities
     ------------------------------------------------------------------------ */
  function esc(value) {
    return String(value == null ? '' : value).replace(ESC_RE, function (ch) { return ESC_MAP[ch]; });
  }

  function formatNum(n) {
    var x = Number(n);
    if (!isFinite(x)) x = 0;
    return x.toLocaleString('zh-CN');
  }

  function pad2(n) { return n < 10 ? '0' + n : String(n); }

  function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }

  function storageGet(key) {
    try { return window.localStorage.getItem(key); } catch (e) { return null; }
  }
  function storageSet(key, value) {
    try { window.localStorage.setItem(key, value); return true; } catch (e) { return false; }
  }
  function readJson(key, fallback) {
    var raw = storageGet(key);
    if (!raw) return fallback;
    try {
      var value = JSON.parse(raw);
      return value == null ? fallback : value;
    } catch (e) { return fallback; }
  }

  function catStat(cid) {
    var s = DB.stats && DB.stats.categories && DB.stats.categories[cid];
    return s || { tasks: 0, lines: 0, groups: 0, missions: 0 };
  }

  function normalizeNewlines(raw) {
    return String(raw == null ? '' : raw).replace(/\r\n?/g, '\n');
  }

  /* Resolve game text markup to safe HTML. Only ruby / gender / nickname / newline survive. */
  function renderRich(raw, gender) {
    var text = normalizeNewlines(raw);
    var g = gender || state.gender;
    var out = '';
    var last = 0;
    var m;
    RICH_RE.lastIndex = 0;
    while ((m = RICH_RE.exec(text))) {
      out += esc(text.slice(last, m.index));
      if (m[1] !== undefined) {
        out += '<ruby>' + esc(m[2]) + '<rt>' + esc(m[1]) + '</rt></ruby>';
      } else if (m[3] !== undefined) {
        if (g === 'f') out += esc(m[3]);
      } else if (m[4] !== undefined) {
        if (g === 'm') out += esc(m[4]);
      } else if (m[0] === '{NICKNAME}') {
        out += '开拓者';
      } else if (m[0] === '\n') {
        out += '<br>';
      }
      last = RICH_RE.lastIndex;
    }
    out += esc(text.slice(last));
    return out;
  }

  /* Resolve the same markup to plain text for search, snippets and clipboard. */
  function plainText(raw, gender, keepBreaks) {
    var text = normalizeNewlines(raw);
    var g = gender || state.gender;
    var out = '';
    var last = 0;
    var m;
    PLAIN_RE.lastIndex = 0;
    while ((m = PLAIN_RE.exec(text))) {
      out += text.slice(last, m.index);
      if (m[1] !== undefined) out += m[2];
      else if (m[3] !== undefined) { if (g === 'f') out += m[3]; }
      else if (m[4] !== undefined) { if (g === 'm') out += m[4]; }
      else if (m[0] === '{NICKNAME}') out += '开拓者';
      last = PLAIN_RE.lastIndex;
    }
    out += text.slice(last);
    return keepBreaks ? out : out.replace(/\n+/g, ' ');
  }

  function avatarChar(name) {
    var chars = Array.from(String(name || '').trim());
    return chars[0] || '·';
  }

  function hueFor(name) {
    var h = 0;
    var s = String(name || '');
    for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0;
    return h % 360;
  }

  function categoryHref(cid, gid) {
    return '#/category/' + encodeURIComponent(cid) + (gid ? '/' + encodeURIComponent(gid) : '');
  }
  function taskHref(tid, line) {
    var l = Math.floor(Number(line) || 0);
    return '#/task/' + encodeURIComponent(tid) + (l > 0 ? '?line=' + l : '');
  }
  function searchHref(q) {
    var s = String(q || '').trim();
    return '#/search' + (s ? '?q=' + encodeURIComponent(s) : '');
  }

  function groupNameOf(task) {
    var g = GROUP_MAP[task.group];
    return g && g.name ? g.name : (task.worldName || '');
  }

  function readPercent(entry, task) {
    if (!entry || !task) return 0;
    if (task.lines.length <= 1) return entry.line > 0 ? 100 : 0;
    return clamp(Math.round((entry.line / (task.lines.length - 1)) * 100), 0, 100);
  }

  function readLabel(entry, task) {
    if (!entry) return '';
    if (entry.line <= 0) return '刚刚启封';
    return '读至 ' + readPercent(entry, task) + '%';
  }

  /* ------------------------------------------------------------------------
     State
     ------------------------------------------------------------------------ */
  var savedFavs = readJson(LS.favorites, []);
  var favorites = new Set();
  if (Array.isArray(savedFavs)) savedFavs.forEach(function (id) { if (TASK_MAP[id]) favorites.add(id); });

  var savedHistory = readJson(LS.history, []);
  var historyList = [];
  if (Array.isArray(savedHistory)) {
    savedHistory.forEach(function (h) {
      if (!h || !TASK_MAP[h.taskId]) return;
      var task = TASK_MAP[h.taskId];
      var line = Math.floor(Number(h.line) || 0);
      line = clamp(line, 0, Math.max(0, task.lines.length - 1));
      historyList.push({ taskId: h.taskId, line: line, updatedAt: Number(h.updatedAt) || 0 });
    });
  }

  var savedScale = parseFloat(storageGet(LS.scale));
  if (!isFinite(savedScale)) savedScale = 1;

  var state = {
    route: { view: 'home' },
    gender: storageGet(LS.gender) === 'm' ? 'm' : 'f',
    theme: document.documentElement.dataset.theme === 'light' ? 'light' : 'dark',
    readerScale: clamp(Math.round(savedScale * 100) / 100, MIN_SCALE, MAX_SCALE),
    favorites: favorites,
    history: historyList,
    searchLimit: 60,
    titleLimit: 12,
    searchCache: { gender: null, items: [] }
  };

  var lastHash = location.hash;
  var searchTimer = null;
  var isComposing = false;
  var historySaveTimer = null;
  var toastTimer = null;
  var scrollRaf = 0;
  var lastScrollCalc = 0;

  /* ------------------------------------------------------------------------
     Routing
     ------------------------------------------------------------------------ */
  function parseRoute() {
    var raw = location.hash.replace(/^#\/?/, '');
    var qi = raw.indexOf('?');
    var path = qi >= 0 ? raw.slice(0, qi) : raw;
    var queryString = qi >= 0 ? raw.slice(qi + 1) : '';
    var params = new URLSearchParams(queryString);
    var parts = path.split('/').filter(Boolean).map(function (p) {
      try { return decodeURIComponent(p); } catch (e) { return p; }
    });

    if (parts[0] === 'category' && CAT_MAP[parts[1]]) {
      var cid = parts[1];
      var list = TOPICS[cid] || [];
      var wanted = parts[2];
      var group = null;
      if (wanted) group = list.filter(function (g) { return g.id === wanted; })[0] || null;
      if (!group) group = list[0] || null;
      if (!group) return { view: 'home' };
      return { view: 'category', cat: cid, groupId: group.id };
    }

    if (parts[0] === 'task' && TASK_MAP[parts[1]]) {
      var task = TASK_MAP[parts[1]];
      var line = parseInt(params.get('line') || '0', 10);
      if (!isFinite(line)) line = 0;
      line = clamp(line, 0, Math.max(0, task.lines.length - 1));
      return { view: 'task', taskId: task.id, line: line };
    }

    if (parts[0] === 'search') {
      return { view: 'search', query: String(params.get('q') || '').trim() };
    }

    return { view: 'home' };
  }

  function writeUrl(href, replace) {
    try {
      if (replace) window.history.replaceState(null, '', href);
      else window.history.pushState(null, '', href);
      lastHash = location.hash;
    } catch (e) {
      lastHash = href;
      try {
        if (replace) location.replace(href);
        else location.hash = href;
      } catch (e2) { /* noop */ }
    }
  }

  function syncFromLocation() {
    if (location.hash === lastHash) return;
    lastHash = location.hash;
    handleRoute();
  }

  function handleRoute() {
    var route = parseRoute();
    state.route = route;
    state.searchLimit = 60;
    state.titleLimit = 12;
    syncSearchField();
    updateNavActive();
    updateTopbarContext();
    renderView();
    renderShelf();
    if (document.body.classList.contains('nav-open')) closeNav(false);
  }

  function syncSearchField() {
    if (document.activeElement === els.searchInput) return;
    var target = state.route.view === 'search' ? state.route.query : '';
    if (els.searchInput.value !== target) els.searchInput.value = target;
  }

  /* ------------------------------------------------------------------------
     Sidebar & shelf
     ------------------------------------------------------------------------ */
  function renderNav() {
    var html = '<a class="nav-item home-item" href="#/" data-nav="home">' +
      '<span class="nav-icon">' + icon('home', 18) + '</span>' +
      '<span class="nav-name">档案馆首页</span>' +
      '</a>';
    CATS.forEach(function (cat) {
      var st = catStat(cat.id);
      html += '<a class="nav-item" href="' + esc(categoryHref(cat.id)) + '" data-nav="' + esc(cat.id) + '" title="' + esc(cat.name) + ' · ' + esc(formatNum(st.tasks)) + ' 篇">' +
        '<span class="nav-icon">' + icon(cat.id, 18) + '</span>' +
        '<span class="nav-name">' + esc(cat.name) + '</span>' +
        '<span class="nav-count">' + formatNum(st.tasks) + '</span>' +
        '</a>';
    });
    els.navList.innerHTML = html;
  }

  function updateNavActive() {
    var activeKey = null;
    if (state.route.view === 'category') activeKey = state.route.cat;
    else if (state.route.view === 'task') {
      var t = TASK_MAP[state.route.taskId];
      if (t) activeKey = t.cat;
    } else if (state.route.view === 'home') activeKey = 'home';

    Array.prototype.forEach.call(els.navList.querySelectorAll('[data-nav]'), function (a) {
      var on = a.getAttribute('data-nav') === activeKey;
      a.classList.toggle('active', on);
      if (on) a.setAttribute('aria-current', 'page');
      else a.removeAttribute('aria-current');
    });
  }

  function updateTopbarContext() {
    var text = '档案馆';
    if (state.route.view === 'category') text = CAT_MAP[state.route.cat] ? CAT_MAP[state.route.cat].name : '典藏';
    else if (state.route.view === 'task') {
      var t = TASK_MAP[state.route.taskId];
      text = t && CAT_MAP[t.cat] ? CAT_MAP[t.cat].name : '阅读';
    } else if (state.route.view === 'search') text = '文本检索';
    els.topbarContext.textContent = text;
  }

  function renderShelf() {
    var favs = Array.from(state.favorites).reverse().map(function (id) { return TASK_MAP[id]; }).filter(Boolean);
    var recents = state.history.map(function (h) { return { entry: h, task: TASK_MAP[h.taskId] }; }).filter(function (x) { return !!x.task; });

    if (!favs.length && !recents.length) {
      els.shelf.innerHTML = '<p class="shelf-empty">收藏与最近阅读会留在这里。<br>点开一段故事，星轨便有迹可循。</p>';
      return;
    }

    var html = '';
    if (favs.length) {
      html += '<div class="shelf-group"><div class="shelf-head">收藏篇章<span>' + favs.length + '</span></div>';
      favs.slice(0, 3).forEach(function (t) {
        var c = CAT_MAP[t.cat];
        html += '<a class="shelf-item" href="' + esc(taskHref(t.id)) + '"><strong>' + esc(t.title) + '</strong><span>' + esc(c ? c.name : '故事') + ' · ' + formatNum(t.count) + ' 段对白</span></a>';
      });
      html += '</div>';
    }
    if (recents.length) {
      html += '<div class="shelf-group"><div class="shelf-head">最近阅读<span>' + recents.length + '</span></div>';
      recents.slice(0, 3).forEach(function (item) {
        var t = item.task;
        html += '<a class="shelf-item" href="' + esc(taskHref(t.id, item.entry.line)) + '"><strong>' + esc(t.title) + '</strong><span>' + esc(readLabel(item.entry, t)) + '</span></a>';
      });
      html += '</div>';
    }
    els.shelf.innerHTML = html;
  }

  /* ------------------------------------------------------------------------
     History & favorites
     ------------------------------------------------------------------------ */
  function persistHistoryNow() {
    if (historySaveTimer) { clearTimeout(historySaveTimer); historySaveTimer = null; }
    storageSet(LS.history, JSON.stringify(state.history));
  }

  function schedulePersistHistory() {
    if (historySaveTimer) return;
    historySaveTimer = setTimeout(function () {
      historySaveTimer = null;
      storageSet(LS.history, JSON.stringify(state.history));
    }, 350);
  }

  function updateHistory(taskId, line, silent) {
    var task = TASK_MAP[taskId];
    if (!task) return;
    var safeLine = clamp(Math.floor(Number(line) || 0), 0, Math.max(0, task.lines.length - 1));
    var first = state.history[0];
    if (first && first.taskId === taskId) {
      if (first.line === safeLine) {
        if (!silent && historySaveTimer) persistHistoryNow();
        return;
      }
      first.line = safeLine;
      first.updatedAt = Date.now();
    } else {
      state.history = state.history.filter(function (h) { return h.taskId !== taskId; });
      state.history.unshift({ taskId: taskId, line: safeLine, updatedAt: Date.now() });
      if (state.history.length > 12) state.history.length = 12;
    }
    schedulePersistHistory();
    if (!silent) renderShelf();
  }

  function toggleFavorite(taskId) {
    if (!TASK_MAP[taskId]) return;
    var active;
    if (state.favorites.has(taskId)) {
      state.favorites.delete(taskId);
      active = false;
    } else {
      state.favorites.add(taskId);
      active = true;
    }
    storageSet(LS.favorites, JSON.stringify(Array.from(state.favorites)));
    renderShelf();
    var btn = view.querySelector('[data-fav-toggle]');
    if (btn) {
      btn.classList.toggle('is-active', active);
      btn.setAttribute('aria-pressed', active ? 'true' : 'false');
      btn.innerHTML = icon(active ? 'starFill' : 'star', 15) + '<span>' + (active ? '已收藏' : '收藏') + '</span>';
    }
    showToast(active ? '已加入我的书架' : '已从我的书架移除');
  }

  /* ------------------------------------------------------------------------
     Preferences
     ------------------------------------------------------------------------ */
  function updateThemeUI() {
    var dark = state.theme === 'dark';
    document.documentElement.dataset.theme = state.theme;
    els.themeIcon.innerHTML = icon(dark ? 'sun' : 'moon', 18);
    els.themeBtn.setAttribute('aria-label', dark ? '切换到浅色主题' : '切换到深色主题');
    els.themeBtn.title = dark ? '切换到浅色主题' : '切换到深色主题';
    var meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.setAttribute('content', dark ? '#070c17' : '#f3eee4');
  }

  function applyReaderScale() {
    document.documentElement.style.setProperty('--reader-scale', String(state.readerScale));
    var value = Math.round(state.readerScale * 100) + '%';
    var label = document.getElementById('fontValue');
    if (label) label.textContent = value;
    var minus = view.querySelector('[data-font="-1"]');
    var plus = view.querySelector('[data-font="1"]');
    if (minus) minus.disabled = state.readerScale <= MIN_SCALE + 0.0001;
    if (plus) plus.disabled = state.readerScale >= MAX_SCALE - 0.0001;
  }

  function updateIdentityUI() {
    var isF = state.gender === 'f';
    els.identityBtnText.textContent = isF ? '身份 · 她' : '身份 · 他';
    els.identityBtn.title = '当前以「' + (isF ? '她' : '他') + '」显示故事中的称谓，点击切换';
    Array.prototype.forEach.call(view.querySelectorAll('[data-gender]'), function (btn) {
      var on = btn.getAttribute('data-gender') === state.gender;
      btn.classList.toggle('active', on);
      btn.setAttribute('aria-pressed', on ? 'true' : 'false');
    });
  }

  function changeFont(delta) {
    var next = Math.round(clamp(state.readerScale + delta * STEP_SCALE, MIN_SCALE, MAX_SCALE) * 100) / 100;
    if (next === state.readerScale) return;
    state.readerScale = next;
    storageSet(LS.scale, String(next));
    applyReaderScale();
  }

  function setGender(gender, preserveScroll) {
    if (gender !== 'f' && gender !== 'm') return;
    if (gender === state.gender) return;
    state.gender = gender;
    storageSet(LS.gender, gender);
    updateIdentityUI();
    renderView({ keepScroll: preserveScroll !== false });
  }

  /* ------------------------------------------------------------------------
     Home
     ------------------------------------------------------------------------ */
  function renderHome() {
    var st = DB.stats;
    var totalGroups = st.groups || Object.keys(GROUP_MAP).length;
    var meta = DB.meta || {};
    var firstTrail = TOPICS.trailblaze && TOPICS.trailblaze[0];
    var firstTask = firstTrail && firstTrail.taskIds && TASK_MAP[firstTrail.taskIds[0]];
    var startHref = firstTask ? taskHref(firstTask.id) : categoryHref('trailblaze');

    var recentEntry = state.history[0] || null;
    var recentTask = recentEntry ? TASK_MAP[recentEntry.taskId] : null;
    var continueHtml = '';
    if (recentTask) {
      var p = readPercent(recentEntry, recentTask);
      var rc = CAT_MAP[recentTask.cat];
      continueHtml = '<section class="continue-card" aria-label="继续阅读">' +
        '<div class="continue-copy">' +
          '<p class="eyebrow">继续上次的旅程</p>' +
          '<h2 class="continue-title">' + esc(recentTask.title) + '</h2>' +
          '<div class="continue-meta"><span>' + esc(rc ? rc.name : '故事') + '</span><span>·</span><span>' + esc(groupNameOf(recentTask)) + '</span><span>·</span><span>' + esc(readLabel(recentEntry, recentTask)) + '</span><span class="continue-bar" aria-hidden="true"><span style="width:' + p + '%"></span></span></div>' +
        '</div>' +
        '<a class="btn btn-primary continue-btn" href="' + esc(taskHref(recentTask.id, recentEntry.line)) + '">继续阅读' + icon('arrowRight', 15) + '</a>' +
      '</section>';
    }

    var catCards = CATS.map(function (cat, i) {
      var cst = catStat(cat.id);
      return '<a class="cat-card tone-' + esc(cat.id) + '" href="' + esc(categoryHref(cat.id)) + '">' +
        '<div class="cat-top"><span class="cat-icon">' + icon(cat.id, 21) + '</span><span class="cat-index" aria-hidden="true">' + pad2(i + 1) + '</span></div>' +
        '<span class="cat-en">' + esc(cat.en) + '</span>' +
        '<h3 class="cat-name">' + esc(cat.name) + '</h3>' +
        '<p class="cat-desc">' + esc(cat.desc) + '</p>' +
        '<div class="cat-foot"><span><strong>' + formatNum(cst.tasks) + '</strong> 篇故事</span><span>·</span><span>' + formatNum(cst.lines) + ' 段对白</span><span class="cat-arrow">' + icon('arrowUpRight', 16) + '</span></div>' +
      '</a>';
    }).join('');

    var topTasks = DB.tasks.slice().sort(function (a, b) { return b.count - a.count; }).slice(0, 6);
    var longRows = topTasks.map(function (t, i) {
      var c = CAT_MAP[t.cat];
      return '<a class="long-row" href="' + esc(taskHref(t.id)) + '">' +
        '<span class="long-rank">' + pad2(i + 1) + '</span>' +
        '<div class="long-body"><h3 class="long-title">' + esc(t.title) + '</h3>' +
        '<div class="long-meta"><span class="long-cat">' + esc(c ? c.name : '故事') + '</span><span>' + esc(groupNameOf(t)) + '</span><span class="long-lines">' + formatNum(t.count) + ' 段对白</span></div></div>' +
        '<span class="long-arrow">' + icon('arrowRight', 17) + '</span>' +
      '</a>';
    }).join('');

    var trailCount = (TOPICS.trailblaze || []).length;
    var companionCount = catStat('companion').tasks;
    var eventCount = (TOPICS.event || []).length;

    return '<div class="page home-view">' +
      (continueHtml ? continueHtml : '') +
      '<section class="hero">' +
        '<div class="hero-copy">' +
          '<p class="eyebrow">' + esc(meta.version || '4.8.0') + ' · 离线剧情档案馆</p>' +
          '<h1 class="hero-title">把群星的篇章，<em>装订成册。</em></h1>' +
          '<p class="hero-lead">从空间站的第一缕回声，到二相乐园的荒诞舞台——这里收着每一次相遇、每一句告别，以及所有未被旅人遗忘的对白。</p>' +
          '<div class="hero-actions"><a class="btn btn-primary" href="' + esc(startHref) + '">开始阅读' + icon('arrowRight', 16) + '</a><a class="btn btn-ghost" href="' + esc(categoryHref('event')) + '">浏览活动档案</a></div>' +
          '<div class="hero-stats">' +
            '<div class="stat-item"><strong>' + formatNum(DB.tasks.length) + '</strong><span>篇故事</span></div>' +
            '<div class="stat-item"><strong>' + formatNum(st.lines) + '</strong><span>段对白</span></div>' +
            '<div class="stat-item"><strong>' + formatNum(st.speakers) + '</strong><span>位叙述者</span></div>' +
            '<div class="stat-item"><strong>' + formatNum(totalGroups) + '</strong><span>个篇章</span></div>' +
          '</div>' +
        '</div>' +
        '<div class="orrery" aria-hidden="true">' +
          '<div class="orbit orbit-a"><span class="orb"></span></div>' +
          '<div class="orbit orbit-b"><span class="orb"></span></div>' +
          '<div class="orbit orbit-c"><span class="orb"></span></div>' +
          '<div class="orrery-core">' + icon('starFill', 46) + '</div>' +
          '<span class="orrery-tag tag-a">开拓 · ' + formatNum(trailCount) + ' 卷</span>' +
          '<span class="orrery-tag tag-b">同行 · ' + formatNum(companionCount) + ' 篇</span>' +
          '<span class="orrery-tag tag-c">活动 · ' + formatNum(eventCount) + ' 幕</span>' +
          '<div class="orrery-label"><span>ASTRAL ATLAS</span><strong>星轨 · 第 ' + esc(meta.version || '4.8.0') + ' 卷</strong></div>' +
        '</div>' +
      '</section>' +

      '<section aria-labelledby="categoriesTitle">' +
        '<div class="section-head"><div><span class="section-kicker">SIX COLLECTIONS</span><h2 class="section-title" id="categoriesTitle">六卷典藏，各有归处</h2><p class="section-note">按剧情类型归档，常驻活动与限时活动统一收入活动档案。</p></div></div>' +
        '<div class="cat-grid">' + catCards + '</div>' +
      '</section>' +

      '<section aria-labelledby="longTitle">' +
        '<div class="section-head"><div><span class="section-kicker">LONG READS</span><h2 class="section-title" id="longTitle">长卷拾光</h2><p class="section-note">从对白最丰沛的六篇故事开始，慢慢走进群星的夜色。</p></div></div>' +
        '<div class="home-lower">' +
          '<div class="panel-card long-list">' + longRows + '</div>' +
          '<aside class="panel-card note-card">' +
            '<p class="eyebrow">ARCHIVE NOTES</p>' +
            '<h3 class="note-title">一份关于对白的档案</h3>' +
            '<p class="note-text">故事正文收自任务脚本、演出脚本与探索对话，并按篇章去重。日常委托另有对白索引，直接落回相应篇章。</p>' +
            '<ul class="note-list">' +
              '<li><span>对白底本</span><strong>' + esc(meta.version || '4.8.0') + '</strong></li>' +
              '<li><span>已收录故事</span><strong>' + formatNum(DB.tasks.length) + '</strong></li>' +
              '<li><span>对白原文</span><strong>' + formatNum(st.lines) + '</strong></li>' +
              '<li><span>对白索引库</span><strong>' + formatNum(st.tscRows) + '</strong></li>' +
            '</ul>' +
          '</aside>' +
        '</div>' +
      '</section>' +

      '<div class="source-note">' + icon('info', 16) +
        '<p><strong>版本说明</strong>　本馆的数据与内容由使用者在本机自行准备并导入，仅供个人离线阅览；界面程序为独立制作，不代表官方版本。</p>' +
      '</div>' +
    '</div>';
  }

  /* ------------------------------------------------------------------------
     Category
     ------------------------------------------------------------------------ */
  function firstTaskQuote(task) {
    if (!task || !task.lines || !task.lines.length) return '本篇章暂无对白记录';
    var chosen = null;
    for (var i = 0; i < task.lines.length; i++) {
      if (task.lines[i][0] !== '旁白' && plainText(task.lines[i][1], state.gender, false).trim()) { chosen = task.lines[i]; break; }
    }
    if (!chosen) chosen = task.lines[0];
    var text = plainText(chosen[1], state.gender, false).trim().replace(/\s+/g, ' ');
    if (!text) return '本篇章暂无对白记录';
    if (text.length > 54) text = text.slice(0, 54) + '…';
    return '「' + text + '」';
  }

  function renderCategory(catId, groupId) {
    var cat = CAT_MAP[catId];
    if (!cat) return renderHome();
    var topics = TOPICS[catId] || [];
    if (!topics.length) {
      return '<div class="page"><div class="no-results"><h2>本卷尚待收录</h2><p>当前数据版本中还没有这个分类的故事。</p><a class="btn btn-ghost" href="#/">回到首页</a></div></div>';
    }
    var topic = GROUP_MAP[groupId] || topics[0];
    var idx = 0;
    for (var i = 0; i < topics.length; i++) { if (topics[i].id === topic.id) { idx = i; break; } }
    var list = (topic.taskIds || []).map(function (id) { return TASK_MAP[id]; }).filter(Boolean);
    var st = catStat(catId);
    var sub = topic.subtitle || '';
    if (sub.indexOf('活动篇章') === 0) sub = '活动篇章 · ' + (topic.worldName || '群星舞台');

    var railHtml = '';
    if (topics.length > 1) {
      var pills = topics.map(function (g) {
        var active = g.id === topic.id;
        return '<a class="topic-pill' + (active ? ' active' : '') + '" href="' + esc(categoryHref(catId, g.id)) + '" title="' + esc(g.name + ' · ' + g.count + ' 篇 / ' + g.lineCount + ' 段对白') + '"' + (active ? ' aria-current="page"' : '') + '><span>' + esc(g.name) + '</span><span class="pill-count">' + formatNum(g.count) + '</span></a>';
      }).join('');
      railHtml = '<div class="topic-rail-wrap"><button class="rail-btn prev" type="button" data-rail-dir="-1" aria-label="向左浏览篇章">' + icon('chevronLeft', 17) + '</button><div class="topic-rail" aria-label="篇章列表">' + pills + '</div><button class="rail-btn next" type="button" data-rail-dir="1" aria-label="向右浏览篇章">' + icon('chevronRight', 17) + '</button></div>';
    }

    var cards = list.map(function (t, j) {
      return '<a class="task-card" href="' + esc(taskHref(t.id)) + '">' +
        '<span class="task-no" aria-hidden="true">' + pad2(j + 1) + '</span>' +
        '<div class="task-main"><h3 class="task-title">' + esc(t.title) + '</h3><p class="task-quote">' + esc(firstTaskQuote(t)) + '</p>' +
        '<div class="task-meta"><span><strong class="meta-strong">' + formatNum(t.count) + '</strong> 段对白</span><span>' + formatNum(t.missions.length) + ' 个任务</span></div></div>' +
        '<span class="task-arrow" aria-hidden="true">' + icon('arrowUpRight', 17) + '</span>' +
      '</a>';
    }).join('');

    if (!cards) {
      cards = '<div class="no-results" style="grid-column:1/-1"><h3>这一篇还在等待开场</h3><p>当前数据版本中，这个篇章暂时没有可阅读的对白。</p></div>';
    }

    return '<div class="page category-view tone-' + esc(catId) + '">' +
      '<header class="view-head">' +
        '<div class="crumb"><a href="#/">档案馆</a><span class="sep">/</span><span>剧情典藏</span><span class="sep">/</span><span class="current">' + esc(cat.name) + '</span></div>' +
        '<h1 class="page-title">' + esc(cat.name) + '</h1>' +
        '<p class="page-lead">' + esc(cat.desc) + '</p>' +
        '<div class="head-stats"><span class="head-chip"><strong>' + formatNum(st.tasks) + '</strong> 篇故事</span><span class="head-chip"><strong>' + formatNum(st.lines) + '</strong> 段对白</span><span class="head-chip"><strong>' + formatNum(topics.length) + '</strong> 个篇章分组</span></div>' +
      '</header>' +
      railHtml +
      '<section aria-labelledby="groupTitle">' +
        '<div class="group-intro">' +
          '<div><div class="group-kicker"><span class="dot"></span><span>第 ' + pad2(idx + 1) + ' / ' + pad2(topics.length) + ' 篇章</span>' + (sub ? '<span>·</span><span>' + esc(sub) + '</span>' : '') + '</div>' +
          '<h2 class="group-title" id="groupTitle">' + esc(topic.name) + '</h2>' +
          '<p class="group-sub">' + esc(cat.tagline) + '</p></div>' +
          '<div class="group-count"><strong>' + formatNum(topic.count) + ' 篇</strong><span>' + formatNum(topic.lineCount) + ' 段对白</span></div>' +
        '</div>' +
        '<div class="task-grid">' + cards + '</div>' +
      '</section>' +
    '</div>';
  }

  /* ------------------------------------------------------------------------
     Reader
     ------------------------------------------------------------------------ */
  function renderReader(task) {
    var cat = CAT_MAP[task.cat] || { name: '故事', id: task.cat };
    var topic = GROUP_MAP[task.group];
    var pos = TASK_POS[task.id] || { index: 0, list: [task], prev: null, next: null };
    var isFav = state.favorites.has(task.id);
    var catName = cat.name;

    var linesHtml = task.lines.map(function (line, i) {
      var speaker = line[0] || '旁白';
      var isNarration = speaker === '旁白';
      var hue = hueFor(speaker);
      var head = '';
      if (!isNarration) {
        head = '<div class="line-head"><span class="avatar" style="--h:' + hue + '" aria-hidden="true">' + esc(avatarChar(speaker)) + '</span><span class="speaker">' + esc(speaker) + '</span></div>';
      }
      return '<div class="line' + (isNarration ? ' narration' : '') + '" id="line-' + i + '" data-index="' + i + '">' +
        '<span class="line-no" aria-hidden="true">' + pad2(i + 1) + '</span>' +
        '<div class="line-main">' + head + '<p class="line-text">' + renderRich(line[1], state.gender) + '</p></div>' +
        '<button class="copy-btn" type="button" data-copy="' + i + '" title="复制这一段" aria-label="复制第 ' + (i + 1) + ' 段对白">' + icon('copy', 14) + '</button>' +
      '</div>';
    }).join('');
    if (!linesHtml) linesHtml = '<div class="no-results" style="margin:12px"><h3>这一篇暂时没有对白</h3><p>当前数据中此篇章没有可显示的对白文本。</p></div>';

    var objectivesHtml = '';
    if (task.objectives && task.objectives.length) {
      objectivesHtml = '<details class="objectives"><summary>任务目标<span class="obj-count">' + task.objectives.length + ' 项</span></summary><div class="objectives-body"><ol class="objectives-list">' +
        task.objectives.map(function (o) { return '<li>' + esc(o) + '</li>'; }).join('') +
        '</ol></div></details>';
    }

    var prev = pos.prev;
    var next = pos.next;
    var footHtml = '';
    if (!prev && !next) {
      footHtml = '<div class="reader-end">已是全卷终章。愿星轨常明，故事仍有余音。</div>';
    } else {
      if (prev) {
        footHtml += '<a class="nav-card prev" href="' + esc(taskHref(prev.id)) + '"><span class="nav-arrow">' + icon('arrowLeft', 17) + '</span><span class="nav-inner"><span class="nav-label">上一篇</span><span class="nav-title">' + esc(prev.title) + '</span></span></a>';
      } else {
        footHtml += '<span class="nav-card disabled" aria-hidden="true"></span>';
      }
      if (next) {
        footHtml += '<a class="nav-card next" href="' + esc(taskHref(next.id)) + '"><span class="nav-inner"><span class="nav-label">下一篇</span><span class="nav-title">' + esc(next.title) + '</span></span><span class="nav-arrow">' + icon('arrowRight', 17) + '</span></a>';
      } else {
        footHtml += '<div class="reader-end">已是本卷终章。愿星轨常明，故事仍有余音。</div>';
      }
    }

    var metaHtml = '<div class="reader-meta">' +
      '<span><strong>' + formatNum(task.count) + '</strong> 段对白</span><span class="meta-sep"></span>' +
      '<span><strong>' + formatNum(task.missions.length) + '</strong> 个任务</span><span class="meta-sep"></span>' +
      '<span>第 <strong>' + (pos.index + 1) + '</strong> / ' + pos.list.length + ' 篇</span>' +
      (task.worldName ? '<span class="meta-sep meta-hide-xs"></span><span class="meta-hide-xs">' + esc(task.worldName) + '</span>' : '') +
    '</div>';

    return '<article class="reader tone-' + esc(task.cat) + '" data-task="' + esc(task.id) + '">' +
      '<div class="reader-toolbar">' +
        '<div class="toolbar-inner">' +
          '<a class="back-link" href="' + esc(categoryHref(task.cat, task.group)) + '">' + icon('arrowLeft', 15) + '<span>返回' + esc(catName) + '</span></a>' +
          '<span class="toolbar-spacer"></span>' +
          '<div class="tool-group" role="group" aria-label="文本中的身份称谓"><span class="tool-label">称谓</span><div class="segmented">' +
            '<button class="seg-btn' + (state.gender === 'f' ? ' active' : '') + '" type="button" data-gender="f" aria-pressed="' + (state.gender === 'f' ? 'true' : 'false') + '">她</button>' +
            '<button class="seg-btn' + (state.gender === 'm' ? ' active' : '') + '" type="button" data-gender="m" aria-pressed="' + (state.gender === 'm' ? 'true' : 'false') + '">他</button>' +
          '</div></div>' +
          '<div class="tool-group" role="group" aria-label="阅读字号"><span class="tool-label">字号</span><div class="font-controls">' +
            '<button class="font-btn" type="button" data-font="-1" aria-label="缩小字号"' + (state.readerScale <= MIN_SCALE + 0.0001 ? ' disabled' : '') + '>A−</button>' +
            '<span class="font-value" id="fontValue">' + Math.round(state.readerScale * 100) + '%</span>' +
            '<button class="font-btn" type="button" data-font="1" aria-label="放大字号"' + (state.readerScale >= MAX_SCALE - 0.0001 ? ' disabled' : '') + '>A+</button>' +
          '</div></div>' +
        '</div>' +
        '<div class="reader-progress" aria-hidden="true"><span class="reader-progress-fill" id="readerProgressFill"></span></div>' +
      '</div>' +

      '<header class="reader-head">' +
        '<div class="crumb"><a href="#/">档案馆</a><span class="sep">/</span><a href="' + esc(categoryHref(task.cat)) + '">' + esc(catName) + '</a><span class="sep">/</span><span class="current">' + esc(topic ? topic.name : groupNameOf(task)) + '</span></div>' +
        '<div class="reader-tags"><span class="reader-tag cat-tag">' + icon(task.cat, 13) + esc(catName) + '</span>' +
          (topic ? '<span class="reader-tag"><span class="tag-star">✦</span>' + esc(topic.name) + '</span>' : '') +
          (task.worldName ? '<span class="reader-tag">' + esc(task.worldName) + '</span>' : '') +
        '</div>' +
        '<div class="reader-topline">' +
          '<h1 class="reader-title">' + esc(task.title) + '</h1>' +
          '<button class="fav-btn' + (isFav ? ' is-active' : '') + '" type="button" data-fav-toggle="' + esc(task.id) + '" aria-pressed="' + (isFav ? 'true' : 'false') + '" title="收藏本篇">' + icon(isFav ? 'starFill' : 'star', 15) + '<span>' + (isFav ? '已收藏' : '收藏') + '</span></button>' +
        '</div>' +
        metaHtml +
      '</header>' +
      objectivesHtml +
      '<div class="manuscript" aria-label="' + esc(task.title) + ' 正文">' +
        '<div class="page-mark" aria-hidden="true">✦</div>' +
        linesHtml +
      '</div>' +
      '<footer class="reader-foot">' + footHtml + '</footer>' +
    '</article>';
  }

  function scrollToReaderLine(lineIndex) {
    var target = document.getElementById('line-' + lineIndex);
    if (!target) return;
    var viewRect = view.getBoundingClientRect();
    var targetRect = target.getBoundingClientRect();
    var top = view.scrollTop + (targetRect.top - viewRect.top) - 112;
    view.scrollTop = Math.max(0, top);
    target.classList.remove('flash');
    void target.offsetWidth;
    target.classList.add('flash');
    window.setTimeout(function () { target.classList.remove('flash'); }, 2300);
  }

  function updateReaderScroll() {
    if (state.route.view !== 'task') return;
    var task = TASK_MAP[state.route.taskId];
    if (!task) return;
    var max = view.scrollHeight - view.clientHeight;
    var pct = max > 0 ? clamp((view.scrollTop / max) * 100, 0, 100) : 100;
    var fill = document.getElementById('readerProgressFill');
    if (fill) fill.style.width = pct.toFixed(1) + '%';

    var nodes = view.querySelectorAll('.line');
    var current = 0;
    if (nodes.length) {
      var vRect = view.getBoundingClientRect();
      var anchor = vRect.top + view.clientHeight * 0.34;
      var lo = 0, hi = nodes.length - 1, ans = nodes.length - 1;
      while (lo <= hi) {
        var mid = (lo + hi) >> 1;
        var r = nodes[mid].getBoundingClientRect();
        if (r.bottom >= anchor) { ans = mid; hi = mid - 1; }
        else lo = mid + 1;
      }
      current = ans;
    }
    updateHistory(task.id, current, true);
  }

  /* ------------------------------------------------------------------------
     Search
     ------------------------------------------------------------------------ */
  function getSearchIndex() {
    if (state.searchCache.gender === state.gender) return state.searchCache.items;
    var items = [];
    DB.tasks.forEach(function (task) {
      for (var i = 0; i < task.lines.length; i++) {
        var line = task.lines[i];
        items.push({
          task: task,
          idx: i,
          speaker: line[0],
          lower: plainText(line[1], state.gender, false).toLowerCase()
        });
      }
    });
    state.searchCache = { gender: state.gender, items: items };
    return items;
  }

  function highlight(text, query) {
    if (!query) return esc(text);
    var lower = text.toLowerCase();
    var needle = query.toLowerCase();
    var out = '';
    var pos = 0;
    var idx = lower.indexOf(needle, pos);
    while (idx !== -1) {
      out += esc(text.slice(pos, idx)) + '<mark>' + esc(text.slice(idx, idx + needle.length)) + '</mark>';
      pos = idx + needle.length;
      idx = lower.indexOf(needle, pos);
    }
    out += esc(text.slice(pos));
    return out;
  }

  function snippetOf(text, query) {
    var idx = text.toLowerCase().indexOf(query.toLowerCase());
    if (idx < 0) return text.slice(0, 110);
    var start = Math.max(0, idx - 30);
    var end = Math.min(text.length, idx + query.length + 52);
    return (start > 0 ? '…' : '') + text.slice(start, end) + (end < text.length ? '…' : '');
  }

  function hotTermsHtml() {
    return '<div class="hot-block"><p class="hot-title">不妨从这里开始</p><div class="hot-terms">' +
      HOT_TERMS.map(function (q) { return '<button class="hot-term" type="button" data-search-term="' + esc(q) + '">' + esc(q) + '</button>'; }).join('') +
      '</div></div>';
  }

  function searchEmptyHtml() {
    return '<div class="search-empty">' +
      '<span class="empty-emblem">' + icon('compass', 32) + '</span>' +
      '<h3>打捞遗落在星海中的字句</h3>' +
      '<p>输入篇章名、角色名，或一句仍记得的对白。<br>检索会在 ' + formatNum(DB.tasks.length) + ' 篇故事与 ' + formatNum(DB.stats.lines) + ' 段对白中即时展开。</p>' +
      hotTermsHtml() +
    '</div>';
  }

  function renderSearchResults(query) {
    var box = document.getElementById('searchResults');
    var metaEl = document.getElementById('searchMeta');
    if (!box) return;
    var q = String(query || '').trim();

    if (!q) {
      if (metaEl) metaEl.innerHTML = '输入关键词，寻找篇章标题与对白正文。';
      box.innerHTML = searchEmptyHtml();
      return;
    }

    var ql = q.toLowerCase();
    var titleHits = DB.tasks.filter(function (t) { return String(t.title).toLowerCase().indexOf(ql) !== -1; });
    var index = getSearchIndex();
    var lineHits = [];
    for (var i = 0; i < index.length; i++) {
      if (index[i].lower.indexOf(ql) !== -1) lineHits.push(index[i]);
    }
    var totalLines = lineHits.length;

    if (metaEl) {
      metaEl.innerHTML = '关于「<em>' + esc(q) + '</em>」找到 <strong>' + formatNum(titleHits.length) + '</strong> 篇标题匹配、<strong>' + formatNum(totalLines) + '</strong> 条对白匹配';
    }

    if (!titleHits.length && !totalLines) {
      box.innerHTML = '<div class="no-results">' +
        '<span class="no-results-icon">' + icon('compass', 40) + '</span>' +
        '<h3>没有找到「' + esc(q) + '」的回声</h3>' +
        '<p>换一个更短的关键词，或试试角色名字。当前对白会按「' + (state.gender === 'f' ? '她' : '他') + '」的称谓检索；切换阅读身份后，部分含性别称谓的句子也会随之改变。</p>' +
        hotTermsHtml() +
      '</div>';
      return;
    }

    var html = '';

    if (titleHits.length) {
      var shownTitles = titleHits.slice(0, state.titleLimit);
      var titleCards = shownTitles.map(function (t) {
        var c = CAT_MAP[t.cat];
        return '<a class="result-row" href="' + esc(taskHref(t.id)) + '">' +
          '<span class="result-bullet" aria-hidden="true">' + icon(t.cat, 14) + '</span>' +
          '<div class="result-body"><div class="result-top"><span class="result-cat">' + esc(c ? c.name : '故事') + '</span><span>' + esc(groupNameOf(t)) + '</span></div>' +
          '<h3 class="result-card-title">' + highlight(t.title, q) + '</h3>' +
          '<p class="result-card-desc">' + formatNum(t.count) + ' 段对白 · ' + formatNum(t.missions.length) + ' 个任务</p></div>' +
          '<span class="result-arrow">' + icon('arrowUpRight', 15) + '</span>' +
        '</a>';
      }).join('');
      html += '<section class="result-section"><h2 class="result-section-title">篇章标题<span>' + formatNum(titleHits.length) + '</span></h2><div class="result-rows">' + titleCards + '</div>' +
        (titleHits.length > shownTitles.length ? '<div class="more-row"><button class="more-btn" type="button" data-more-titles>展开更多标题 · 还有 ' + formatNum(titleHits.length - shownTitles.length) + ' 篇</button></div>' : '') +
      '</section>';
    }

    if (totalLines) {
      var slice = lineHits.slice(0, state.searchLimit);
      var rows = slice.map(function (item) {
        var t = item.task;
        var c = CAT_MAP[t.cat];
        var display = plainText(t.lines[item.idx][1], state.gender, false);
        var snippet = snippetOf(display, q);
        var speaker = item.speaker && item.speaker !== '旁白' ? '<span class="result-speaker">' + esc(item.speaker) + '</span>' : '';
        return '<a class="result-row" href="' + esc(taskHref(t.id, item.idx)) + '">' +
          '<span class="result-bullet" aria-hidden="true">' + icon(t.cat, 14) + '</span>' +
          '<div class="result-body"><div class="result-top"><span class="result-task">' + esc(t.title) + '</span><span class="result-cat">' + esc(c ? c.name : '故事') + '</span>' + speaker + '</div>' +
          '<p class="result-snippet">' + highlight(snippet, q) + '</p></div>' +
          '<span class="result-arrow">' + icon('arrowUpRight', 15) + '</span>' +
        '</a>';
      }).join('');
      html += '<section class="result-section"><h2 class="result-section-title">对白正文<span>' + formatNum(totalLines) + ' 条</span></h2><div class="result-rows">' + rows + '</div>';
      if (totalLines > slice.length) {
        html += '<div class="more-row"><button class="more-btn" type="button" data-more-results>继续展开 · 还有 ' + formatNum(totalLines - slice.length) + ' 条</button></div>';
      }
      html += '</section>';
    }

    box.innerHTML = html;
  }

  function renderSearchView(query) {
    return '<div class="page search-page">' +
      '<header class="view-head search-head">' +
        '<div class="crumb"><a href="#/">档案馆</a><span class="sep">/</span><span class="current">文本检索</span></div>' +
        '<h1 class="page-title">在星海中搜索</h1>' +
        '<p class="page-lead">以篇章名、角色或一句仍记得的对白为线索，穿过对白与旁白，找回那一幕。</p>' +
        '<div class="search-meta" id="searchMeta" role="status" aria-live="polite"></div>' +
      '</header>' +
      '<div class="search-results" id="searchResults"></div>' +
    '</div>';
  }

  /* ------------------------------------------------------------------------
     View orchestration
     ------------------------------------------------------------------------ */
  function renderView(options) {
    var opts = options || {};
    var route = state.route;
    var prevScroll = view.scrollTop;
    var html = '';

    if (route.view === 'home') html = renderHome();
    else if (route.view === 'category') html = renderCategory(route.cat, route.groupId);
    else if (route.view === 'task') {
      var task = TASK_MAP[route.taskId];
      html = task ? renderReader(task) : renderHome();
    } else if (route.view === 'search') html = renderSearchView(route.query);
    else html = renderHome();

    view.innerHTML = html;
    if (!opts.keepScroll) view.scrollTop = 0;
    afterRenderView(route, opts);
    if (opts.keepScroll) view.scrollTop = prevScroll;
    updateIdentityUI();
  }

  function afterRenderView(route, opts) {
    view.scrollTop = opts.keepScroll ? view.scrollTop : 0;

    if (route.view === 'category') {
      var rail = view.querySelector('.topic-rail');
      var active = view.querySelector('.topic-pill.active');
      var wrap = view.querySelector('.topic-rail-wrap');
      if (rail && active && wrap) {
        var ar = active.getBoundingClientRect();
        var rr = rail.getBoundingClientRect();
        var targetLeft = rail.scrollLeft + (ar.left - rr.left) - (rail.clientWidth - ar.width) / 2;
        rail.scrollLeft = Math.max(0, targetLeft);
        wrap.classList.toggle('is-scrollable', rail.scrollWidth > rail.clientWidth + 2);
      }
    } else if (route.view === 'task') {
      if (!opts.keepScroll) {
        if (route.line > 0) {
          requestAnimationFrame(function () { scrollToReaderLine(route.line); });
        }
        updateHistory(route.taskId, route.line, false);
      }
      requestAnimationFrame(function () { updateReaderScroll(); });
    } else if (route.view === 'search') {
      renderSearchResults(route.query);
    }
  }

  /* ------------------------------------------------------------------------
     Search triggers
     ------------------------------------------------------------------------ */
  function startSearch(q, opts) {
    var options = opts || {};
    var target = String(q || '').trim();
    state.searchLimit = 60;
    state.titleLimit = 12;
    var href = searchHref(target);

    if (options.replace && state.route.view === 'search') {
      state.route = { view: 'search', query: target };
      writeUrl(href, true);
      if (document.activeElement !== els.searchInput) els.searchInput.value = target;
      updateNavActive();
      updateTopbarContext();
      renderView();
      return;
    }

    if (location.hash === href) {
      lastHash = href;
      handleRoute();
      return;
    }

    writeUrl(href, false);
    handleRoute();
  }

  function runSearchInput() {
    var q = els.searchInput.value.trim();
    if (state.route.view === 'search') {
      startSearch(q, { replace: true });
    } else if (q) {
      startSearch(q, {});
    }
  }

  function scheduleSearchInput(delay) {
    if (searchTimer) clearTimeout(searchTimer);
    searchTimer = setTimeout(function () {
      searchTimer = null;
      if (!isComposing) runSearchInput();
    }, delay == null ? 240 : delay);
  }

  function submitSearchFromForm() {
    if (searchTimer) { clearTimeout(searchTimer); searchTimer = null; }
    var q = els.searchInput.value.trim();
    els.searchInput.value = q;
    startSearch(q, {});
  }

  function runHotTerm(term) {
    els.searchInput.value = term;
    if (searchTimer) { clearTimeout(searchTimer); searchTimer = null; }
    startSearch(term, {});
  }

  /* ------------------------------------------------------------------------
     Toast & clipboard
     ------------------------------------------------------------------------ */
  function showToast(message) {
    els.toast.textContent = message;
    els.toast.classList.add('show');
    if (toastTimer) clearTimeout(toastTimer);
    toastTimer = setTimeout(function () {
      els.toast.classList.remove('show');
    }, 2300);
  }

  function copyToClipboard(text) {
    var fallback = function () {
      var ta = document.createElement('textarea');
      ta.value = text;
      ta.setAttribute('readonly', '');
      ta.style.cssText = 'position:fixed;left:-9999px;top:0;opacity:0';
      document.body.appendChild(ta);
      ta.select();
      var ok = false;
      try { ok = document.execCommand('copy'); } catch (e) { ok = false; }
      document.body.removeChild(ta);
      showToast(ok ? '已复制这一段对白' : '复制失败，请手动选择文字');
    };
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).then(function () { showToast('已复制这一段对白'); }, fallback);
    } else {
      fallback();
    }
  }

  /* ------------------------------------------------------------------------
     Mobile navigation
     ------------------------------------------------------------------------ */
  function openNav() {
    document.body.classList.add('nav-open');
    els.menuBtn.setAttribute('aria-expanded', 'true');
    if (els.sideClose) els.sideClose.focus();
  }
  function closeNav(returnFocus) {
    if (!document.body.classList.contains('nav-open')) return;
    document.body.classList.remove('nav-open');
    els.menuBtn.setAttribute('aria-expanded', 'false');
    if (returnFocus) els.menuBtn.focus();
  }

  /* ------------------------------------------------------------------------
     Events
     ------------------------------------------------------------------------ */
  function bindEvents() {
    window.addEventListener('hashchange', syncFromLocation);
    window.addEventListener('popstate', syncFromLocation);

    els.searchForm.addEventListener('submit', function (e) {
      e.preventDefault();
      submitSearchFromForm();
    });
    els.searchInput.addEventListener('input', function () {
      if (isComposing) return;
      scheduleSearchInput(240);
    });
    els.searchInput.addEventListener('compositionstart', function () { isComposing = true; });
    els.searchInput.addEventListener('compositionend', function () {
      isComposing = false;
      scheduleSearchInput(120);
    });

    els.themeBtn.addEventListener('click', function () {
      state.theme = state.theme === 'dark' ? 'light' : 'dark';
      storageSet(LS.theme, state.theme);
      updateThemeUI();
    });
    els.identityBtn.addEventListener('click', function () {
      setGender(state.gender === 'f' ? 'm' : 'f', true);
    });

    els.menuBtn.addEventListener('click', openNav);
    els.sideClose.addEventListener('click', function () { closeNav(true); });
    els.sidebarScrim.addEventListener('click', function () { closeNav(true); });
    els.sidebar.addEventListener('click', function (e) {
      if (e.target.closest && e.target.closest('a')) closeNav(false);
    });
    window.addEventListener('resize', function () {
      if (window.innerWidth > 1024 && document.body.classList.contains('nav-open')) closeNav(false);
    });

    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape') {
        if (document.body.classList.contains('nav-open')) { closeNav(true); return; }
        if (document.activeElement === els.searchInput) { els.searchInput.blur(); return; }
      }
      var t = e.target;
      var typing = t && (t.tagName === 'INPUT' || t.tagName === 'TEXTAREA' || t.tagName === 'SELECT' || t.isContentEditable);
      if (!typing && e.key === '/' && !e.ctrlKey && !e.metaKey && !e.altKey) {
        e.preventDefault();
        els.searchInput.focus();
        if (els.searchInput.select && els.searchInput.value) els.searchInput.select();
      }
    });

    view.addEventListener('click', function (e) {
      var target = e.target;
      if (!target || !target.closest) return;

      var fontBtn = target.closest('[data-font]');
      if (fontBtn) {
        changeFont(Number(fontBtn.getAttribute('data-font')));
        return;
      }

      var genderBtn = target.closest('[data-gender]');
      if (genderBtn) {
        setGender(genderBtn.getAttribute('data-gender'), true);
        return;
      }

      var favBtn = target.closest('[data-fav-toggle]');
      if (favBtn) {
        var fid = favBtn.getAttribute('data-fav-toggle');
        if (fid) toggleFavorite(fid);
        return;
      }

      var copyBtn = target.closest('[data-copy]');
      if (copyBtn) {
        if (state.route.view !== 'task') return;
        var task = TASK_MAP[state.route.taskId];
        var idx = Number(copyBtn.getAttribute('data-copy'));
        if (task && task.lines[idx]) copyToClipboard(plainText(task.lines[idx][1], state.gender, true));
        return;
      }

      var railBtn = target.closest('[data-rail-dir]');
      if (railBtn) {
        var rail = view.querySelector('.topic-rail');
        if (rail) {
          var dir = Number(railBtn.getAttribute('data-rail-dir')) || 1;
          rail.scrollBy({ left: dir * Math.max(rail.clientWidth * 0.72, 280), behavior: 'smooth' });
        }
        return;
      }

      var hotBtn = target.closest('[data-search-term]');
      if (hotBtn) {
        var term = hotBtn.getAttribute('data-search-term') || '';
        runHotTerm(term);
        return;
      }

      var moreTitles = target.closest('[data-more-titles]');
      if (moreTitles) {
        state.titleLimit += 24;
        renderSearchResults(state.route.query);
        return;
      }

      var moreBtn = target.closest('[data-more-results]');
      if (moreBtn) {
        state.searchLimit += 60;
        renderSearchResults(state.route.query);
        return;
      }
    });

    view.addEventListener('scroll', function () {
      if (state.route.view !== 'task') return;
      if (scrollRaf) return;
      scrollRaf = requestAnimationFrame(function () {
        scrollRaf = 0;
        var now = (window.performance && performance.now) ? performance.now() : Date.now();
        if (now - lastScrollCalc < 80) return;
        lastScrollCalc = now;
        updateReaderScroll();
      });
    }, { passive: true });

    window.addEventListener('pagehide', persistHistoryNow);
    document.addEventListener('visibilitychange', function () {
      if (document.hidden) persistHistoryNow();
    });
  }

  /* ------------------------------------------------------------------------
     Init
     ------------------------------------------------------------------------ */
  function init() {
    if (els.sideVersion) els.sideVersion.textContent = '数据版本 ' + ((DB.meta && DB.meta.version) || '4.8.0');
    bindEvents();
    renderNav();
    renderShelf();
    updateThemeUI();
    updateIdentityUI();
    applyReaderScale();
    lastHash = location.hash;
    handleRoute();
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
  else init();
})();
