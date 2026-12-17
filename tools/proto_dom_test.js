// 简易 DOM：能解析 innerHTML 里的子元素、支持 querySelector(All)、dataset、classList，
// 用来在 Node 里跑原型脚本，定位真实的运行时错误。
const fs = require('fs');

const file = process.argv[2];
const html = fs.readFileSync(file, 'utf8');
const scriptMatch = html.match(/<script>([\s\S]*)<\/script>/);
if (!scriptMatch) { console.log('未找到脚本'); process.exit(1); }

let nodeSeq = 0;
function createEl(tag = 'div', attrs = {}, parent = null) {
  const el = {
    tag, parent, _id: ++nodeSeq,
    _attrs: attrs,
    _cls: new Set((attrs.class || '').split(/\s+/).filter(Boolean)),
    _children: [],
    _html: '',
    style: {},
    dataset: {},
    value: attrs.value || '',
    type: attrs.type || 'text',
    _text: '',
    listeners: {},
  };
  Object.keys(attrs).forEach(k => {
    if (k.startsWith('data-')) {
      const key = k.slice(5).replace(/-([a-z])/g, (_, c) => c.toUpperCase());
      el.dataset[key] = attrs[k];
    }
  });
  el.classList = {
    add: (c) => el._cls.add(c),
    remove: (c) => el._cls.delete(c),
    toggle: (c, force) => {
      const on = force === undefined ? !el._cls.has(c) : force;
      on ? el._cls.add(c) : el._cls.delete(c);
      return on;
    },
    contains: (c) => el._cls.has(c),
  };
  Object.defineProperty(el, 'className', {
    get: () => [...el._cls].join(' '),
    set: (v) => { el._cls = new Set(String(v).split(/\s+/).filter(Boolean)); },
  });
  Object.defineProperty(el, 'textContent', {
    get: () => el._text,
    set: (v) => { el._text = String(v); },
  });
  Object.defineProperty(el, 'innerHTML', {
    get: () => el._html,
    set: (v) => { el._html = String(v); el._children = parseChildren(String(v), el); },
  });
  el.addEventListener = (t, fn) => { (el.listeners[t] ||= []).push(fn); };
  el.querySelector = (sel) => el.querySelectorAll(sel)[0] || null;
  el.querySelectorAll = (sel) => collect(el).filter(n => matches(n, sel));
  el.closest = (sel) => { let n = el; while (n) { if (matches(n, sel)) return n; n = n.parent; } return null; };
  el.getAttribute = (k) => el._attrs[k] ?? null;
  el.setAttribute = (k, v) => { el._attrs[k] = String(v); };
  el.focus = () => {};
  el.click = () => { if (typeof el.onclick === 'function') el.onclick({ target: el, stopPropagation() {}, preventDefault() {} }); };
  return el;
}

function parseChildren(htmlStr, parent) {
  const out = [];
  const tagRe = /<(\w+)((?:\s+[a-zA-Z-]+(?:="[^"]*")?)*)\s*\/?>/g;
  let m;
  while ((m = tagRe.exec(htmlStr))) {
    const tag = m[1];
    const attrStr = m[2] || '';
    const attrs = {};
    const attrRe = /([a-zA-Z-]+)(?:="([^"]*)")?/g;
    let a;
    while ((a = attrRe.exec(attrStr))) attrs[a[1]] = a[2] === undefined ? '' : a[2];
    out.push(createEl(tag, attrs, parent));
  }
  return out;
}

function collect(el) {
  const out = [];
  (function walk(n) { n._children.forEach(c => { out.push(c); walk(c); }); })(el);
  return out;
}

function matches(el, sel) {
  sel = String(sel).trim();
  if (sel.startsWith('[data-')) {
    const m = sel.match(/^\[data-([\w-]+)(?:="([^"]*)")?\]$/);
    if (!m) return false;
    const key = m[1].replace(/-([a-z])/g, (_, c) => c.toUpperCase());
    if (!(key in el.dataset)) return false;
    return m[2] === undefined ? true : el.dataset[key] === m[2];
  }
  if (sel.startsWith('.')) return el._cls.has(sel.slice(1));
  if (sel.startsWith('#')) return el._attrs.id === sel.slice(1) || el.id === sel.slice(1);
  return el.tag === sel;
}

// ---- document ----
const byId = new Map();
const htmlIds = [...html.matchAll(/id="([^"]+)"/g)].map(m => m[1]);
htmlIds.forEach(id => byId.set(id, createEl('div', { id }, null)));

const missing = new Set();
global.document = {
  getElementById(id) {
    if (!byId.has(id)) { missing.add(id); byId.set(id, createEl('div', { id }, null)); }
    return byId.get(id);
  },
  querySelector: (sel) => document.querySelectorAll(sel)[0] || null,
  querySelectorAll: (sel) => {
    const all = [];
    byId.forEach(el => { if (matches(el, sel)) all.push(el); all.push(...collect(el).filter(n => matches(n, sel))); });
    return all;
  },
  addEventListener: () => {},
  createElement: (t) => createEl(t),
  body: createEl('body'),
};
global.window = { addEventListener: () => {} };
global.navigator = { clipboard: { writeText: () => Promise.resolve() } };
global.confirm = () => true;
global.prompt = () => 'RESET';
global.setTimeout = () => 0;
global.clearTimeout = () => {};
global.alert = () => {};

const errors = [];
const code = scriptMatch[1];
try {
  const fn = new Function('document', 'window', 'navigator', code);
  fn(global.document, global.window, global.navigator);
  console.log('① 首屏脚本执行: 通过');
} catch (e) {
  console.log('① 首屏脚本执行失败:', e.message);
  console.log('   ' + (e.stack || '').split('\n')[1]);
  process.exit(1);
}

function step(name, fn) {
  try { fn(); console.log('✓ ' + name); }
  catch (e) { console.log('✗ ' + name + ' → ' + e.message); errors.push([name, e]); }
}

step('点击解锁 → 首页', () => {
  byId.get('pw').value = 'demo1234';
  byId.get('unlock').click();
  if (!byId.get('v-home')._cls.has('active')) throw new Error('首页没有激活');
  if (byId.get('v-lock')._cls.has('active')) throw new Error('锁屏没有隐藏');
});
step('密码列表渲染', () => {
  const n = (byId.get('itemList').innerHTML.match(/class="item"/g) || []).length;
  console.log('   列表条数 =', n);
  if (n !== 5) throw new Error('期望 5 条，实际 ' + n);
});
step('切到媒体库', () => {
  byId.get('tabMedia').click();
  if (byId.get('paneMedia').style.display !== 'flex') throw new Error('媒体面板没显示');
});
step('媒体筛选（视频）', () => {
  const btn = document.createElement('button');
  btn.dataset.f = 'video';
  byId.get('mediaFilter').onclick({ target: btn, closest: (s) => (s === '[data-f]' ? btn : null) });
});
step('打开一条记录详情', () => {
  const first = collect(byId.get('itemList')).find(n => n._cls.has('item'));
  if (!first) throw new Error('没有列表项');
  first.onclick({ target: first, closest: () => null });
  if (!byId.get('v-detail')._cls.has('active')) throw new Error('详情页没打开');
});
step('进入编辑器', () => {
  byId.get('detailEdit').click();
  if (!byId.get('v-editor')._cls.has('active')) throw new Error('编辑器没打开');
});
step('编辑器保存', () => {
  byId.get('eTitle').value = '测试条目';
  byId.get('eUser').value = 'tester';
  byId.get('ePw').value = 'pw123456';
  byId.get('editSave').click();
});
step('打开设置', () => {
  byId.get('openSettings').click();
  if (!byId.get('v-settings')._cls.has('active')) throw new Error('设置没打开');
});
step('分类弹层', () => {
  byId.get('stCats').click();
  if (!byId.get('sheet')._cls.has('show')) throw new Error('弹层没出现');
});

console.log('');
if (missing.size) console.log('⚠ 脚本引用了但 HTML 里没有的 id:', [...missing].join(', '));
console.log(errors.length ? `❌ 有 ${errors.length} 个失败步骤` : '✅ 全部步骤通过');
process.exit(errors.length ? 1 : 0);
