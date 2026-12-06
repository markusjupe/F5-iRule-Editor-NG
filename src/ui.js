/* ===================== UI ===================== */
const $ = id => document.getElementById(id);
const ed = $('src'), hl = $('hl'), gut = $('gutter'), scroller = $('scroller'), codeBox = $('code');
const LH = 20; // line height in px, must match the CSS
const SEV_RANK = { error: 3, warning: 2, info: 1 };
const SEV_LABEL = { error: 'Error', warning: 'Warning', info: 'Info' };
const DRAFT_KEY = 'irule-editor:draft';
const TEMPLATE = '# iRule: untitled\n# Purpose: describe what this rule does.\nwhen HTTP_REQUEST {\n    # your logic here\n}\n';

const S = { name: 'untitled.tcl', baseline: null, analysis: { diags: [], blocks: [], procs: [] },
            mode: 'edit', tab: 'ex', query: '', timer: null, saveTimer: null, cur: { line: 1, col: 1 } };

/* ---------- document handling ---------- */
function isModified() { return ed.value !== S.baseline; }

function setDoc(text, name, isBaseline) {
  ed.value = text.replace(/\r\n?/g, '\n');
  S.name = name;
  S.baseline = isBaseline ? ed.value : null;
  scroller.scrollTop = 0; scroller.scrollLeft = 0;
  refresh(true);
}

function confirmDiscard() {
  return !isModified() || confirm('Discard unsaved changes?');
}

function refresh(runFullCheck) {
  hl.innerHTML = highlightHTML(ed.value) + '\n';
  sizeCode();
  renderGutter();
  updateTitle();
  if (runFullCheck) runCheck(); else scheduleCheck();
  saveDraftSoon();
}

function highlightHTML(src) {
  let out = '';
  for (const [t, s] of tokenize(src)) {
    out += (t === 'ws' || t === 'w') ? esc(s) : '<span class="t-' + t + '">' + esc(s) + '</span>';
  }
  return out;
}

function sizeCode() {
  const lines = ed.value.split('\n');
  let longest = 0;
  for (const l of lines) { const len = l.replace(/\t/g, '    ').length; if (len > longest) longest = len; }
  codeBox.style.minWidth = (longest + 6) + 'ch';
  codeBox.style.height = (lines.length * LH + 16) + 'px';
}

function updateTitle() {
  const mod = isModified();
  $('fname').textContent = S.name + (mod ? ' •' : '');
  document.title = (mod ? '• ' : '') + S.name + ' – iRule Editor';
}

function toast(msg) {
  const hint = $('hint');
  hint.dataset.default = hint.dataset.default || hint.textContent;
  hint.textContent = msg;
  clearTimeout(toast.t);
  toast.t = setTimeout(() => { hint.textContent = hint.dataset.default; }, 2200);
}

/* ---------- checking ---------- */
function scheduleCheck() {
  clearTimeout(S.timer);
  S.timer = setTimeout(() => { if ($('autoCheck').checked) runCheck(); }, 250);
}

function runCheck() {
  S.analysis = analyze(ed.value);
  renderGutter();
  renderDiags();
  renderList();
  updateStatus();
}

function renderGutter() {
  const count = ed.value.split('\n').length;
  const sev = {};
  for (const d of S.analysis.diags) {
    if (!sev[d.line] || SEV_RANK[sev[d.line]] < SEV_RANK[d.sev]) sev[d.line] = d.sev;
  }
  let h = '';
  for (let k = 1; k <= count; k++) {
    h += '<div class="ln' + (sev[k] ? ' m-' + sev[k] : '') + '" data-line="' + k + '">' + k + '</div>';
  }
  gut.innerHTML = h;
}

function renderDiags() {
  const ds = S.analysis.diags;
  const c = { error: 0, warning: 0, info: 0 };
  ds.forEach(d => c[d.sev]++);
  const plural = (n, w) => n + ' ' + w + (n === 1 ? '' : 's');
  $('counts').innerHTML =
    '<span class="cnt error">' + plural(c.error, 'error') + '</span>' +
    '<span class="cnt warning">' + plural(c.warning, 'warning') + '</span>' +
    '<span class="cnt info">' + c.info + ' info</span>';
  const ul = $('diags');
  if (!ds.length) { ul.innerHTML = '<li class="ok">No problems found by the static checks.</li>'; return; }
  ul.innerHTML = ds.map(d =>
    '<li class="' + d.sev + '" data-line="' + d.line + '">' +
    '<div class="dl">Line ' + d.line + ' · ' + SEV_LABEL[d.sev] + ' · <span class="dc">' + esc(d.code) + '</span></div>' +
    '<div class="dm">' + esc(d.msg) + '</div></li>').join('');
}

function updateStatus() {
  const a = S.analysis;
  const e = a.diags.filter(d => d.sev === 'error').length;
  const w = a.diags.filter(d => d.sev === 'warning').length;
  const i = a.diags.length - e - w;
  const events = a.blocks.filter(b => b.type === 'when').length;
  $('pos').textContent = 'Ln ' + S.cur.line + ', Col ' + S.cur.col;
  $('stats').textContent = ed.value.split('\n').length + ' lines · ' + events + ' event(s)';
  const sum = $('sum');
  sum.textContent = e ? e + ' error(s): fix before deploying' : 'No syntax errors detected';
  sum.className = e ? 'bad' : 'good';
  $('counts2').textContent = '✖ ' + e + '  ⚠ ' + w + '  ℹ ' + i;
}

/* ---------- navigation ---------- */
function goToLine(line) {
  const lines = ed.value.split('\n');
  const l = Math.min(Math.max(1, line), lines.length);
  let pos = 0;
  for (let k = 0; k < l - 1; k++) pos += lines[k].length + 1;
  const end = pos + lines[l - 1].length;
  if (S.mode === 'edit') { ed.focus(); ed.setSelectionRange(pos, end); }
  scroller.scrollTop = Math.max(0, (l - 1) * LH + 8 - scroller.clientHeight / 3);
  updateCursor();
  const el = gut.children[l - 1];
  if (el) { el.classList.add('flash'); setTimeout(() => el.classList.remove('flash'), 900); }
}

function updateCursor() {
  const before = ed.value.slice(0, ed.selectionStart).split('\n');
  S.cur = { line: before.length, col: before[before.length - 1].length + 1 };
  updateStatus();
}

function setMode(m) {
  S.mode = m;
  document.body.classList.toggle('view', m === 'view');
  $('modeEdit').classList.toggle('on', m === 'edit');
  $('modeView').classList.toggle('on', m === 'view');
  if (m === 'edit') ed.focus();
}

/* ---------- side panel: examples / outline ---------- */
function renderList() {
  const list = $('list');
  if (S.tab === 'ex') {
    const q = S.query.toLowerCase();
    const items = EXAMPLES.map((x, i) => ({ x, i }))
      .filter(({ x }) => !q || (x.file + ' ' + x.desc + ' ' + x.events).toLowerCase().includes(q));
    list.innerHTML = items.length
      ? items.map(({ x, i }) =>
          '<div class="item' + (x.file === S.name ? ' active' : '') + '" data-i="' + i + '">' +
          '<div class="n">' + esc(x.file) + '</div>' +
          '<div class="d">' + esc(x.desc) + '</div>' +
          '<div class="e">' + esc(x.events) + '</div></div>').join('')
      : '<div class="item d">No matching examples.</div>';
  } else {
    const bl = S.analysis.blocks.filter(b => b.type !== 'other');
    list.innerHTML = bl.length
      ? bl.map(b => {
          const title = b.type === 'when'
            ? 'when ' + esc(b.event) + (b.priority != null ? ' priority ' + esc(b.priority) : '')
            : 'proc ' + esc(b.name);
          return '<div class="item" data-line="' + b.line + '"><div class="n">' + title + '</div>' +
                 '<div class="d">Line ' + b.line + (b.type === 'proc' ? ' · procedure' : '') + '</div></div>';
        }).join('')
      : '<div class="item d">No when or proc blocks found.</div>';
  }
}

function setTab(t) {
  S.tab = t;
  $('tabEx').classList.toggle('on', t === 'ex');
  $('tabOl').classList.toggle('on', t === 'ol');
  $('search').style.display = t === 'ex' ? '' : 'none';
  renderList();
}

function loadExample(i) {
  const x = EXAMPLES[i];
  if (!x || !confirmDiscard()) return;
  setDoc(x.code, x.file, true);
  renderList();
  setMode('edit');
}

/* ---------- file operations ---------- */
function newDoc() {
  if (!confirmDiscard()) return;
  setDoc(TEMPLATE, 'untitled.tcl', false);
  setMode('edit');
}

async function openFile(file) {
  if (!file || !confirmDiscard()) return;
  const text = await file.text();
  setDoc(text, file.name, true);
  renderList();
}

function saveFile() {
  const name = /\.(tcl|irul|txt)$/i.test(S.name) ? S.name : S.name + '.tcl';
  const url = URL.createObjectURL(new Blob([ed.value], { type: 'text/plain' }));
  const a = document.createElement('a');
  a.href = url; a.download = name;
  document.body.appendChild(a); a.click(); a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
  S.name = name;
  S.baseline = ed.value;
  updateTitle();
  renderList();
  toast('Saved ' + name);
}

function copySource() {
  if (!navigator.clipboard) { toast('Clipboard not available'); return; }
  navigator.clipboard.writeText(ed.value).then(() => toast('Copied to clipboard'), () => toast('Copy failed'));
}

/* ---------- draft autosave ---------- */
function saveDraftSoon() {
  clearTimeout(S.saveTimer);
  S.saveTimer = setTimeout(() => {
    try { localStorage.setItem(DRAFT_KEY, JSON.stringify({ name: S.name, text: ed.value })); } catch (_) {}
  }, 400);
}
function loadDraft() {
  try {
    const d = JSON.parse(localStorage.getItem(DRAFT_KEY) || 'null');
    return d && typeof d.text === 'string' ? d : null;
  } catch (_) { return null; }
}

/* ---------- editing helpers ---------- */
function insertText(t) {
  ed.focus();
  if (!document.execCommand('insertText', false, t)) {
    const s = ed.selectionStart, e = ed.selectionEnd;
    ed.setRangeText(t, s, e, 'end');
    ed.dispatchEvent(new Event('input'));
  }
}

// Apply fn to the full lines covered by the selection
function editLines(fn) {
  const v = ed.value, s = ed.selectionStart, e = ed.selectionEnd;
  const ls = v.lastIndexOf('\n', s - 1) + 1;
  let le = v.indexOf('\n', e); if (le < 0) le = v.length;
  const out = fn(v.slice(ls, le).split('\n')).join('\n');
  ed.setRangeText(out, ls, le, 'select');
  ed.dispatchEvent(new Event('input'));
}

function toggleComment() {
  editLines(lines => {
    const allCommented = lines.filter(l => l.trim()).every(l => /^\s*#/.test(l));
    return lines.map(l => {
      if (allCommented) return l.replace(/^(\s*)# ?/, '$1');
      return l.trim() ? l.replace(/^(\s*)/, '$1# ') : l;
    });
  });
}

ed.addEventListener('keydown', e => {
  const mod = e.ctrlKey || e.metaKey;
  if (e.key === 'Tab') {
    e.preventDefault();
    const multi = ed.value.slice(ed.selectionStart, ed.selectionEnd).includes('\n');
    if (multi || e.shiftKey) {
      editLines(lines => lines.map(l => e.shiftKey ? l.replace(/^( {1,4}|\t)/, '') : '    ' + l));
    } else {
      insertText('    ');
    }
  } else if (e.key === 'Enter' && !mod) {
    e.preventDefault();
    const s = ed.selectionStart;
    const ls = ed.value.lastIndexOf('\n', s - 1) + 1;
    const before = ed.value.slice(ls, s);
    const indent = /^\s*/.exec(before)[0];
    const extra = /\{\s*$/.test(before) ? '    ' : '';
    insertText('\n' + indent + extra);
  } else if (mod && e.key.toLowerCase() === 's') {
    e.preventDefault(); saveFile();
  } else if (mod && e.key === '/') {
    e.preventDefault(); toggleComment();
  }
});

/* ---------- wiring ---------- */
ed.addEventListener('input', () => refresh(false));
['keyup', 'click', 'select'].forEach(ev => ed.addEventListener(ev, updateCursor));

gut.addEventListener('click', e => {
  const d = e.target.closest('.ln');
  if (d) goToLine(+d.dataset.line);
});
$('diags').addEventListener('click', e => {
  const li = e.target.closest('li[data-line]');
  if (li) goToLine(+li.dataset.line);
});
$('list').addEventListener('click', e => {
  const item = e.target.closest('.item');
  if (!item) return;
  if (item.dataset.i != null) loadExample(+item.dataset.i);
  else if (item.dataset.line) goToLine(+item.dataset.line);
});
$('search').addEventListener('input', e => { S.query = e.target.value; renderList(); });
$('tabEx').addEventListener('click', () => setTab('ex'));
$('tabOl').addEventListener('click', () => setTab('ol'));
$('btnNew').addEventListener('click', newDoc);
$('btnOpen').addEventListener('click', () => $('fileInput').click());
$('fileInput').addEventListener('change', e => { openFile(e.target.files[0]); e.target.value = ''; });
$('btnSave').addEventListener('click', saveFile);
$('btnCopy').addEventListener('click', copySource);
$('modeEdit').addEventListener('click', () => setMode('edit'));
$('modeView').addEventListener('click', () => setMode('view'));
$('btnCheck').addEventListener('click', runCheck);

window.addEventListener('dragover', e => e.preventDefault());
window.addEventListener('drop', e => {
  e.preventDefault();
  const f = e.dataTransfer && e.dataTransfer.files[0];
  if (f) openFile(f);
});
window.addEventListener('beforeunload', e => { if (isModified()) { e.preventDefault(); e.returnValue = ''; } });

/* ---------- start ---------- */
(function init() {
  const draft = loadDraft();
  if (draft) {
    setDoc(draft.text, draft.name, false);
  } else {
    const ex = EXAMPLES.find(x => x.file === 'http_extension_filter.tcl') || EXAMPLES[0];
    if (ex) setDoc(ex.code, ex.file, true); else setDoc(TEMPLATE, 'untitled.tcl', false);
  }
  setTab('ex');
  setMode('edit');
})();
